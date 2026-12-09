"""Natural-sounding narration with Gemini text-to-speech, plus a check that
transcribes each clip back so a garbled or wrong take is caught before it
ends up in a video.

Uses GEMINI_API_KEY from the environment, or from ../backend/.env (the same
key the app's translation tool uses). Only the narration text is sent.

    python3 tts_gemini.py "नमस्ते! ..."        # synthesise one line, print path + check
"""

from __future__ import annotations

import base64
import difflib
import json
import os
import re
import subprocess
import sys
import time
import urllib.error
import urllib.request
import wave
from array import array

HERE = os.path.dirname(os.path.abspath(__file__))
BACKEND_ENV = os.path.join(HERE, "..", "backend", ".env")
API = "https://generativelanguage.googleapis.com/v1beta/models"

# Free-tier keys get ~10 requests a day per TTS model, so narration is made
# in batches (one request for many lines) - see synthesize_batch().
TTS_MODEL = os.environ.get("TUT_TTS_MODEL", "gemini-3.1-flash-tts-preview")
CHECK_MODELS = os.environ.get("TUT_CHECK_MODELS", "gemini-3.5-flash,gemini-2.5-flash,gemini-flash-latest").split(",")
VOICE = os.environ.get("TUT_GEMINI_VOICE", "Sulafat")
# Newer TTS models read any instructions in the text aloud, so none are sent.
STYLE = ""
SR = 24000


def _key() -> str:
    key = os.environ.get("GEMINI_API_KEY")
    if key:
        return key
    for line in open(BACKEND_ENV):
        m = re.match(r'^GEMINI_API_KEY="?([^"\s]+)"?', line)
        if m:
            return m.group(1)
    raise RuntimeError("GEMINI_API_KEY not set (and not in backend/.env)")


def _post(model: str, body: dict, timeout: int = 120, tries: int = 6) -> dict:
    req = urllib.request.Request(
        f"{API}/{model}:generateContent",
        data=json.dumps(body).encode(),
        headers={"Content-Type": "application/json", "x-goog-api-key": _key()},
        method="POST",
    )
    for attempt in range(tries):
        try:
            with urllib.request.urlopen(req, timeout=timeout) as r:
                return json.load(r)
        except urllib.error.HTTPError as e:
            detail = e.read().decode(errors="replace")[:300]
            if e.code in (429, 500, 502, 503, 504) and attempt < tries - 1:
                time.sleep(4 * (attempt + 1))
                continue
            raise RuntimeError(f"{model}: HTTP {e.code}: {detail}") from None
        except (urllib.error.URLError, TimeoutError):
            if attempt < tries - 1:
                time.sleep(4 * (attempt + 1))
                continue
            raise
    raise RuntimeError("unreachable")


def _trim(pcm: array, rate: int, pad: float = 0.12, floor: int = 350) -> array:
    """Drops leading/trailing silence, keeping a little breathing room."""
    loud = [i for i in range(0, len(pcm), rate // 100) if abs(pcm[i]) > floor]
    if not loud:
        return pcm
    a = max(0, loud[0] - int(pad * rate))
    b = min(len(pcm), loud[-1] + int(pad * rate))
    return pcm[a:b]


def _tts_pcm(text: str) -> tuple[array, int]:
    body = {
        "contents": [{"parts": [{"text": text}]}],
        "generationConfig": {
            "responseModalities": ["AUDIO"],
            "speechConfig": {"voiceConfig": {"prebuiltVoiceConfig": {"voiceName": VOICE}}},
        },
    }
    res = _post(TTS_MODEL, body, timeout=300)
    try:
        part = res["candidates"][0]["content"]["parts"][0]["inlineData"]
    except (KeyError, IndexError):
        raise RuntimeError(f"no audio in TTS response: {json.dumps(res)[:300]}") from None
    raw = base64.b64decode(part["data"])
    mime = part.get("mimeType", "")
    if "wav" in mime:  # newer models wrap the PCM in a WAV container
        import io

        with wave.open(io.BytesIO(raw)) as w:
            if w.getsampwidth() != 2:
                raise RuntimeError(f"unexpected sample width {w.getsampwidth()}")
            rate, channels, raw = w.getframerate(), w.getnchannels(), w.readframes(w.getnframes())
    else:  # audio/L16;codec=pcm;rate=24000
        m = re.search(r"rate=(\d+)", mime)
        rate, channels = (int(m.group(1)) if m else SR), 1
    pcm = array("h", raw[: len(raw) // 2 * 2])
    if sys.byteorder == "big":
        pcm.byteswap()
    if channels > 1:
        pcm = array("h", pcm[::channels])
    return pcm, rate


def _write(pcm: array, rate: int, out_path: str) -> float:
    tmp = out_path + ".raw.wav"
    with wave.open(tmp, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes(pcm.tobytes())
    if rate != SR:
        subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", tmp,
                        "-ar", str(SR), "-ac", "1", "-sample_fmt", "s16", out_path], check=True)
        os.remove(tmp)
    else:
        os.replace(tmp, out_path)
    with wave.open(out_path) as w:
        return w.getnframes() / w.getframerate()


def synthesize(text: str, out_path: str) -> float:
    """Writes `text` as a mono 16-bit 24 kHz WAV; returns its length in seconds."""
    pcm, rate = _tts_pcm(text)
    return _write(_trim(pcm, rate), rate, out_path)


# --- batches ------------------------------------------------------------------------------

def _silences(pcm: array, rate: int, floor_db: float = -42.0, min_len: float = 0.18) -> list[tuple[float, float]]:
    """(start, end) of quiet stretches, from 10 ms RMS frames."""
    import math

    hop = rate // 100
    quiet = []
    for i in range(0, len(pcm) - hop, hop):
        chunk = pcm[i:i + hop]
        rms = math.sqrt(sum(x * x for x in chunk) / hop) / 32768
        quiet.append(20 * math.log10(rms + 1e-9) < floor_db)
    out, start = [], None
    for k, q in enumerate(quiet + [False]):
        if q and start is None:
            start = k
        elif not q and start is not None:
            if (k - start) / 100 >= min_len:
                out.append((start / 100, k / 100))
            start = None
    return out


def _line_starts(wav_path: str, lines: list[str]) -> list[float] | None:
    """Asks a fast model when each line starts. None if it can't say."""
    data = base64.b64encode(open(wav_path, "rb").read()).decode()
    numbered = "\n".join(f"{i + 1}. {line}" for i, line in enumerate(lines))
    body = {
        "contents": [{"parts": [
            {"inlineData": {"mimeType": "audio/wav", "data": data}},
            {"text": "This audio is a Hindi narration of these numbered lines, read in order:\n\n"
                     f"{numbered}\n\nFor each line, give the time in seconds (one decimal) at which "
                     "that line starts being spoken. Reply with only a JSON array of "
                     f"{len(lines)} numbers."},
        ]}],
        "generationConfig": {"temperature": 0, "responseMimeType": "application/json"},
    }
    for model in CHECK_MODELS:
        try:
            res = _post(model, body, timeout=300, tries=2)
            text = "".join(p.get("text", "") for p in res["candidates"][0]["content"]["parts"])
            starts = [float(x) for x in json.loads(text)]
            if len(starts) == len(lines) and all(b > a for a, b in zip(starts, starts[1:])):
                return starts
        except (RuntimeError, ValueError, KeyError, IndexError, TypeError):
            continue
    return None


def synthesize_batch(lines: list[str], out_paths: list[str], keep: str | None = None) -> list[float]:
    """One TTS request for many lines (paragraph breaks between them), then
    cut into one clip per line (see split_batch)."""
    pcm, rate = _tts_pcm("\n\n".join(lines))
    full = keep or (out_paths[0] + ".batch.wav")
    _write(pcm, rate, full)
    durs = split_batch(full, lines, out_paths)
    if not keep:
        os.remove(full)
    return durs


def split_batch(full: str, lines: list[str], out_paths: list[str], ask_model: bool = True) -> list[float]:
    """Cuts a batch recording at the pauses that best fit both where a fast model
    hears each line start and how long each line's text should take."""
    with wave.open(full) as w:
        pcm, rate = array("h", w.readframes(w.getnframes())), w.getframerate()
    total = len(pcm) / rate
    gaps = _silences(pcm, rate)
    speech_from = gaps[0][1] if gaps and gaps[0][0] == 0 else 0.0
    speech_to = gaps[-1][0] if gaps and gaps[-1][1] >= total - 0.05 else total
    chars = [len(_norm(line)) for line in lines]
    cps = sum(chars) / max(0.1, speech_to - speech_from)
    if not 7 <= cps <= 22:
        raise RuntimeError(f"batch audio length looks wrong ({cps:.1f} chars/s)")
    expect = [c / cps for c in chars]  # seconds each line should take at the batch's pace

    cands = [((a + b) / 2, b - a) for a, b in gaps if a > speech_from + 0.3 and b < speech_to - 0.3]

    def seg_pen(i: int, length: float) -> float:
        return ((length - expect[i]) / (0.3 * expect[i] + 0.8)) ** 2

    def dp(est: list[float], sigma: float) -> list[float]:
        def gain(i: int, j: int) -> float:  # cut j as the start of line i+1
            t, length = cands[j]
            return 3 * min(length, 1.2) - ((t - est[i + 1]) / sigma) ** 2

        n, m = len(lines) - 1, len(cands)
        if n == 0:
            return []
        if m < n:
            raise RuntimeError("not enough pauses to split the batch")
        NEG = float("-inf")
        best = [[NEG] * m for _ in range(n)]
        back = [[-1] * m for _ in range(n)]
        for j in range(m):
            best[0][j] = gain(0, j) - seg_pen(0, cands[j][0] - speech_from)
        for i in range(1, n):
            for j in range(i, m):
                for k in range(i - 1, j):
                    if best[i - 1][k] == NEG:
                        continue
                    v = best[i - 1][k] + gain(i, j) - seg_pen(i, cands[j][0] - cands[k][0])
                    if v > best[i][j]:
                        best[i][j], back[i][j] = v, k
        last = max(range(m), key=lambda j: best[n - 1][j] - seg_pen(n, speech_to - cands[j][0])
                   if best[n - 1][j] > NEG else NEG)
        cuts, j = [], last
        for i in range(n - 1, -1, -1):
            cuts.append(cands[j][0])
            j = back[i][j]
        return cuts[::-1]

    def misfit(cuts: list[float]) -> float:
        edges = [speech_from] + cuts + [speech_to]
        return sum(seg_pen(i, b - a) for i, (a, b) in enumerate(zip(edges, edges[1:])))

    # Several guesses at where lines start; keep the split that fits best.
    guesses = []
    acc, prop = 0.0, []
    for e in expect:
        prop.append(speech_from + acc)
        acc += e
    guesses.append((prop, 3.0))
    if ask_model:
        for _ in range(2):
            est = _line_starts(full, lines)
            if est:
                guesses.append((est, 1.2))
    options = [dp(est, sigma) for est, sigma in guesses]
    cuts = min(options, key=misfit)
    bounds = [0.0] + cuts + [total]
    durs = []
    for line, path, a, b, e in zip(lines, out_paths, bounds, bounds[1:], expect):
        seg = _trim(pcm[int(a * rate):int(b * rate)], rate)
        durs.append(_write(seg, rate, path))
        if not 0.6 * e - 0.5 <= durs[-1] <= 1.5 * e + 1.0:
            print(f"    check timing ({durs[-1]:.1f}s, expected ~{e:.1f}s): {line[:50]}")
    return durs


def transcribe(wav_path: str) -> str:
    data = base64.b64encode(open(wav_path, "rb").read()).decode()
    body = {
        "contents": [{"parts": [
            {"inlineData": {"mimeType": "audio/wav", "data": data}},
            {"text": "Transcribe this Hindi speech exactly, word for word. Write Hindi words in "
                     "Devanagari and English words in Latin letters. Output only the transcript."},
        ]}],
        "generationConfig": {"temperature": 0},
    }
    last = None
    for model in CHECK_MODELS:  # any model that understands audio will do
        try:
            res = _post(model, body, tries=2)
            break
        except RuntimeError as e:
            last = e
    else:
        raise last
    return "".join(p.get("text", "") for p in res["candidates"][0]["content"]["parts"]).strip()


def _norm(text: str) -> str:
    text = text.lower()
    text = re.sub(r"[^\wऀ-ॿ]+", " ", text)
    return re.sub(r"\s+", " ", text).strip()


def similarity(expected: str, heard: str) -> float:
    """Rough match between the script and what was heard (0..1). English words
    may come back in either script, so this is a loose sanity check."""
    # autojunk would ignore common characters in anything over 200 chars
    return difflib.SequenceMatcher(None, _norm(expected), _norm(heard), autojunk=False).ratio()


if __name__ == "__main__":
    line = " ".join(sys.argv[1:]) or "नमस्ते! निकट में आपका स्वागत है। आइए देखें कि यह ऐप कैसे काम करता है।"
    out = os.path.join("/tmp" if not os.environ.get("TMPDIR") else os.environ["TMPDIR"], "tts_sample.wav")
    dur = synthesize(line, out)
    heard = transcribe(out)
    print(f"{out}  {dur:.2f}s\nheard: {heard}\nmatch: {similarity(line, heard):.2f}")
