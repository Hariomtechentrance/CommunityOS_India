"""Records and assembles narrated tutorial videos of the NIKAT app.

    python3 studio.py list                  # show every chapter
    python3 studio.py record 03 [04 ...]    # drive the emulator + screen-record
    python3 studio.py compose 03 [04 ...]   # build the final MP4 from a recording
    python3 studio.py make 03 [04 ...]      # record + compose
    python3 studio.py full                  # join all chapters into one guide
    python3 studio.py voice [03 ...]        # synthesise + check all narration up front

TUT_LANG=hi (the default) narrates in Hindi with Gemini text-to-speech
(tts_gemini.py) and Hindi on-screen labels; TUT_LANG=en uses the Mac's
English voice and the original English chapters.

Each chapter is a list of Steps (see videos.py). A step's narration is
synthesised first, so while recording the runner knows how long the voice
will talk and holds the screen at least that long - the voice-over always
matches what is on screen.
"""

from __future__ import annotations

import hashlib
import json
import os
import shutil
import subprocess
import sys
import time
import traceback
import wave
from array import array
from dataclasses import dataclass, field
from typing import Callable

import driver as d

HERE = os.path.dirname(os.path.abspath(__file__))
# Work files and finished videos live outside the repo (the Desktop syncs to
# iCloud, which would upload gigabytes of intermediate footage).
LANG = os.environ.get("TUT_LANG", "hi")
BUILD = os.environ.get("TUT_BUILD", os.path.expanduser("~/Library/Caches/nikat-tutorials"))
OUT = os.environ.get("TUT_OUT", os.path.expanduser(
    "~/Movies/NIKAT Hindi Guide" if LANG == "hi" else "~/Movies/NIKAT How-to Guide"))
REC = os.path.join(BUILD, "rec" if LANG == "en" else f"rec-{LANG}")
TTS_DIR = os.path.join(BUILD, "tts")
ASSETS = os.path.join(BUILD, "assets")
LOGO = os.path.join(HERE, "..", "frontend", "assets", "images", "nikat_logo.jpg")

VOICE = os.environ.get("TUT_VOICE", "Rishi")
RATE = int(os.environ.get("TUT_RATE", "168"))
SR = 24000

W, H = 1920, 1080
PHONE_H = 960
PHONE_W = round(PHONE_H * 1280 / 2856 / 2) * 2  # keeps the device aspect ratio
BEZEL = 12
PHONE_X = 150
PHONE_Y = (H - PHONE_H) // 2
PANEL_X = 760
FPS = 30

ORANGE = "&H000A71E8&"  # #E8710A in ASS BGR
WHITE = "&H00FFFFFF&"
SOFT = "&H00E9DCCF&"

# Spoken forms for words the voice mispronounces (captions keep the original).
SPOKEN = {"NIKAT": "Nikat", "Niikat": "Nikat", "OTP": "O T P", "SOS": "S O S", "UPI": "U P I",
          "e.g.": "for example", "BBMP": "B B M P", "₹": "rupees "}
if LANG == "hi":
    # "Nikat" is the Hindi word for "near", so the voice says it naturally in Devanagari.
    SPOKEN = {"NIKAT": "निकट", "Niikat": "निकट"}

# On-screen wording around the captions.
LABELS = {
    "en": {"kicker": "CHAPTER {n} · HOW-TO GUIDE", "card_kicker": "CHAPTER {n} · NIKAT HOW-TO GUIDE",
           "step": "STEP {i} OF {n}", "outro_kicker": "NIKAT HOW-TO GUIDE", "outro_big": "You're all set!",
           "outro_sub": "{title} — done",
           "outro_say": "That's it for {title}. Find more chapters in the NIKAT how-to guide.",
           "guide_title": "NIKAT – Complete How-to Guide", "guide_file": "NIKAT_complete_guide.mp4"},
    "hi": {"kicker": "अध्याय {n} · NIKAT गाइड", "card_kicker": "अध्याय {n} · NIKAT कैसे इस्तेमाल करें",
           "step": "चरण {i} / {n}", "outro_kicker": "NIKAT कैसे इस्तेमाल करें", "outro_big": "बहुत बढ़िया!",
           "outro_sub": "{title} — पूरा हुआ",
           "outro_say": "तो यह था {title}। चलिए, अगले हिस्से पर चलते हैं।",
           "guide_title": "NIKAT – ऐप कैसे इस्तेमाल करें (हिंदी गाइड)", "guide_file": "NIKAT_Hindi_Guide.mp4"},
}[LANG]

# Avenir has no Devanagari; Kohinoor (built into macOS) has both scripts.
FONT = {"en": {"bold": "Avenir Next Bold", "demi": "Avenir Next Demi Bold", "medium": "Avenir Next Medium",
               "regular": "Avenir Next", "b": 0},
        "hi": {"bold": "Kohinoor Devanagari Bold", "demi": "Kohinoor Devanagari Semibold",
               "medium": "Kohinoor Devanagari Medium", "regular": "Kohinoor Devanagari", "b": 0}}[LANG]

# screenrecord starts a little after its process does; measured once with
# `python3 studio.py calibrate` and used to line narration up with video.
START_LATENCY = float(os.environ.get("TUT_START_LATENCY", "0.35"))
SEGMENT_LIMIT = 165  # screenrecord stops at 180 s; roll over before that


# --- script model -------------------------------------------------------------------

@dataclass
class Step:
    say: str
    actions: tuple[Callable[[], object], ...] = ()
    lead: float = 0.9          # seconds of narration before the first action
    gap: float = 0.5           # pause after the narration ends
    after: bool = False        # do the actions first, then narrate the result
    caption: str | None = None  # on-screen text (defaults to `say`)


def S(say: str, *actions: Callable[[], object], **kw) -> Step:
    return Step(say=say, actions=tuple(actions), **kw)


@dataclass
class Cut:
    """Stops recording, runs `fn` off-camera (e.g. switch accounts), resumes."""
    fn: Callable[[], None]


@dataclass
class Video:
    id: str
    number: int
    title: str
    summary: str
    intro: str
    steps: list[Step]
    setup: Callable[[], None]
    outro: str = ""
    teardown: Callable[[], None] | None = None
    extra: dict = field(default_factory=dict)

    @property
    def slug(self) -> str:
        return self.id


# --- narration ------------------------------------------------------------------------

def spoken(text: str) -> str:
    for k, v in SPOKEN.items():
        text = text.replace(k, v)
    return text


def tts(text: str) -> tuple[str, float]:
    if LANG == "hi":
        return tts_hindi(text)
    os.makedirs(TTS_DIR, exist_ok=True)
    words = spoken(text)
    key = hashlib.sha1(f"{VOICE}|{RATE}|{words}".encode()).hexdigest()[:16]
    path = os.path.join(TTS_DIR, f"{key}.wav")
    if not os.path.exists(path):
        tmp = path + ".tmp.wav"
        subprocess.run(["say", "-v", VOICE, "-r", str(RATE), "--file-format=WAVE",
                        f"--data-format=LEI16@{SR}", "-o", tmp, words], check=True)
        os.replace(tmp, path)
    with wave.open(path) as w:
        return path, w.getnframes() / w.getframerate()


def _hindi_cache(text: str) -> str:
    import tts_gemini as g

    words = spoken(text)
    key = hashlib.sha1(f"{g.TTS_MODEL}|{g.VOICE}|{g.STYLE}|{words}".encode()).hexdigest()[:16]
    return os.path.join(TTS_DIR, f"g_{key}.wav")


def tts_hindi(text: str) -> tuple[str, float]:
    """Gemini voice, cached. Run `voice` first: it makes the lines in batches
    (free-tier keys only get a few TTS requests a day); a line missing from the
    cache here costs one request of its own."""
    path = _hindi_cache(text)
    if not os.path.exists(path):
        synth_hindi([text])
    with wave.open(path) as w:
        return path, w.getnframes() / w.getframerate()


def synth_hindi(lines: list[str], max_chars: int = 2400) -> None:
    import tts_gemini as g

    os.makedirs(TTS_DIR, exist_ok=True)
    todo, seen = [], set()
    for line in lines:
        if line not in seen and not os.path.exists(_hindi_cache(line)):
            seen.add(line)
            todo.append(line)
    groups, cur = [], []
    for line in todo:
        if cur and sum(len(x) for x in cur) + len(line) > max_chars:
            groups.append(cur)
            cur = []
        cur.append(line)
    if cur:
        groups.append(cur)
    for n, group in enumerate(groups):
        print(f"  voice batch {n + 1}/{len(groups)}: {len(group)} lines")
        paths = [_hindi_cache(x) for x in group]
        keep = os.path.join(TTS_DIR, f"batch_{hashlib.sha1('|'.join(group).encode()).hexdigest()[:10]}.wav")
        durs = g.synthesize_batch([spoken(x) for x in group], [p + ".tmp.wav" for p in paths], keep=keep)
        for path, line, dur in zip(paths, group, durs):
            os.replace(path + ".tmp.wav", path)
            with open(path[:-4] + ".json", "w") as f:
                json.dump({"text": spoken(line), "batch": keep, "dur": dur}, f, ensure_ascii=False, indent=1)


def narration_lines(video: Video) -> list[str]:
    lines = [s.say for s in video.steps if isinstance(s, Step)] + [video.intro]
    lines.append(video.outro or LABELS["outro_say"].format(title=video.title))
    return lines


def voice(videos: list[Video], workers: int = 4) -> None:
    """Makes every narration line up front (in batches for Hindi)."""
    lines = [line for v in videos for line in narration_lines(v)]
    if LANG == "hi":
        synth_hindi(lines)
    results = [tts(line) for line in lines]
    total = sum(dur for _, dur in results)
    print(f"{len(lines)} lines, {total / 60:.1f} min of narration")
    for line, (_, dur) in zip(lines, results):
        print(f"  {dur:5.1f}s  {line[:70]}")


# --- recording ---------------------------------------------------------------------------

class Recorder:
    def __init__(self, workdir: str):
        self.workdir = workdir
        self.segments: list[dict] = []
        self.proc = None
        self.t0 = 0.0
        self.remote = ""

    def start(self) -> None:
        n = len(self.segments) + 1
        self.remote = f"/sdcard/tut_seg{n}.mp4"
        d.shell(f"rm -f {self.remote}", check=False)
        self.proc = subprocess.Popen(
            d.ADB + ["shell", "screenrecord", "--bit-rate", "16000000", self.remote],
            stdout=subprocess.DEVNULL, stderr=subprocess.PIPE,
        )
        self.t0 = time.time() + START_LATENCY
        time.sleep(1.0)
        if self.proc.poll() is not None:
            raise RuntimeError("screenrecord failed: " + self.proc.stderr.read().decode())

    def now(self) -> float:
        return time.time() - self.t0

    def stop(self) -> None:
        if not self.proc:
            return
        length = self.now()
        d.shell("pkill -2 screenrecord", check=False)
        try:
            self.proc.wait(timeout=20)
        except subprocess.TimeoutExpired:
            self.proc.kill()
        time.sleep(1.5)  # let the muxer finalise the file
        local = os.path.join(self.workdir, f"seg{len(self.segments) + 1}.mp4")
        d.adb("pull", self.remote, local)
        d.shell(f"rm -f {self.remote}", check=False)
        self.segments.append({"file": local, "length": length})
        self.proc = None


def record(video: Video) -> str:
    workdir = os.path.join(REC, video.slug)
    shutil.rmtree(workdir, ignore_errors=True)
    os.makedirs(workdir)
    steps = [s for s in video.steps if isinstance(s, Step)]
    audio = [tts(s.say) for s in steps]
    tts(video.intro)  # warm the cache
    print(f"[{video.slug}] {len(steps)} steps, ~{sum(a[1] for a in audio):.0f}s of narration")

    video.setup()
    rec = Recorder(workdir)
    timeline = []
    rec.start()
    audio_iter = iter(audio)
    try:
        for step in video.steps:
            if isinstance(step, Cut):
                time.sleep(0.4)
                rec.stop()
                step.fn()
                rec.start()
                continue
            wav, dur = next(audio_iter)
            i = len(timeline)
            if rec.now() > SEGMENT_LIMIT:
                rec.stop()
                rec.start()
            seg = len(rec.segments)
            print(f"  step {i + 1}/{len(steps)}: {step.say[:70]}")
            if step.after:
                for a in step.actions:
                    a()
                t = rec.now()
                time.sleep(dur + step.gap)
            else:
                t = rec.now()
                time.sleep(step.lead if step.actions else 0)
                for a in step.actions:
                    a()
                remain = dur + step.gap - (rec.now() - t)
                if remain > 0:
                    time.sleep(remain)
            timeline.append({"seg": seg, "t": round(t, 3), "dur": round(dur, 3), "wav": wav,
                             "say": step.say, "caption": step.caption or step.say})
        time.sleep(0.8)
    except Exception:
        shot = os.path.join(workdir, "failure.png")
        with open(shot, "wb") as f:
            f.write(subprocess.run(d.ADB + ["exec-out", "screencap", "-p"], capture_output=True).stdout)
        print(f"[{video.slug}] FAILED at step {len(timeline) + 1} - screenshot: {shot}")
        traceback.print_exc()
        rec.stop()
        raise
    rec.stop()
    if video.teardown:
        video.teardown()
    meta = {"video": video.slug, "segments": rec.segments, "timeline": timeline}
    with open(os.path.join(workdir, "timeline.json"), "w") as f:
        json.dump(meta, f, indent=2)
    print(f"[{video.slug}] recorded {sum(s['length'] for s in rec.segments):.1f}s")
    return workdir


# --- compositing --------------------------------------------------------------------------

def ff(*args: str) -> None:
    subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", *args], check=True)


def probe_duration(path: str) -> float:
    out = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration",
                          "-of", "csv=p=0", path], capture_output=True, text=True).stdout
    return float(out.strip() or 0)


def _sdf(cx: float, cy: float, hw: float, hh: float, r: float) -> str:
    """geq expression: signed distance (px) from a rounded rectangle's edge."""
    qx = f"(abs(X-{cx})-{hw - r})"
    qy = f"(abs(Y-{cy})-{hh - r})"
    return f"(hypot(max({qx},0),max({qy},0))+min(max({qx},{qy}),0)-{r})"


def asset(name: str) -> str:
    """Phone-frame images depend on the phone's on-screen width."""
    return os.path.join(ASSETS, f"{name}_{PHONE_W}x{PHONE_H}.png")


def set_device(width: int, height: int) -> None:
    """Sizes the on-screen phone to the recorded device's aspect ratio."""
    global PHONE_W
    PHONE_W = round(PHONE_H * width / height / 2) * 2


def build_assets() -> None:
    os.makedirs(ASSETS, exist_ok=True)
    bg = os.path.join(ASSETS, "bg.png")
    if not os.path.exists(bg):
        # Brand-navy diagonal gradient with a warm glow top-right; light noise
        # dithers away 8-bit banding.
        t = f"(X/{W}*0.65+Y/{H}*0.35)"
        glow = f"exp(-((X-1780)*(X-1780)+(Y-60)*(Y-60))/260000)"
        ff("-f", "lavfi", "-i", f"color=c=black:s={W}x{H}", "-vf",
           f"format=rgb24,geq=r='9+12*{t}+70*{glow}':g='30+46*{t}+28*{glow}':b='52+70*{t}-10*{glow}',"
           "noise=alls=3:allf=u",
           "-frames:v", "1", bg)
    r = 40
    mask = asset("mask")
    if not os.path.exists(mask):
        sd = _sdf(PHONE_W / 2, PHONE_H / 2, PHONE_W / 2, PHONE_H / 2, r)
        ff("-f", "lavfi", "-i", f"color=c=black:s={PHONE_W}x{PHONE_H}", "-vf",
           f"format=gray,geq=lum='255*clip(0.5-{sd},0,1)'", "-frames:v", "1", mask)
    bezel = asset("bezel")
    shadow = asset("shadow")
    if not os.path.exists(bezel) or not os.path.exists(shadow):
        pad = 40
        bw, bh, br = PHONE_W + 2 * BEZEL, PHONE_H + 2 * BEZEL, r + BEZEL
        cw, ch = bw + 2 * pad, bh + 2 * pad
        sd = _sdf(cw / 2, ch / 2, bw / 2, bh / 2, br)
        ff("-f", "lavfi", "-i", f"color=c=black:s={cw}x{ch}", "-vf",
           f"format=rgba,geq=r=14:g=18:b=24:a='255*clip(0.5-{sd},0,1)'", "-frames:v", "1", bezel)
        ff("-f", "lavfi", "-i", f"color=c=black:s={cw}x{ch}", "-vf",
           f"format=rgba,geq=r=0:g=0:b=0:a='130*exp(-pow(max({sd},0),2)/450)'", "-frames:v", "1", shadow)
    logo = os.path.join(ASSETS, "logo.png")
    if not os.path.exists(logo):
        ff("-i", LOGO, "-vf", "scale=84:84", logo)


def ass_header() -> str:
    return f"""[Script Info]
ScriptType: v4.00+
PlayResX: {W}
PlayResY: {H}
WrapStyle: 0
ScaledBorderAndShadow: yes

[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: Brand,{FONT['demi']},34,{WHITE},{WHITE},&H00000000&,&H00000000&,{FONT['b']},0,0,0,100,100,1,0,1,0,0,7,{PANEL_X + 104},80,92,1
Style: Kicker,{FONT['demi']},28,{ORANGE},{ORANGE},&H00000000&,&H00000000&,{FONT['b']},0,0,0,100,100,3,0,1,0,0,7,{PANEL_X},80,206,1
Style: Title,{FONT['bold']},66,{WHITE},{WHITE},&H00000000&,&H00000000&,{FONT['b']},0,0,0,100,100,0,0,1,0,0,7,{PANEL_X},90,250,1
Style: Counter,{FONT['demi']},28,{ORANGE},{ORANGE},&H00000000&,&H00000000&,{FONT['b']},0,0,0,100,100,3,0,1,0,0,7,{PANEL_X},80,440,1
Style: Caption,{FONT['medium']},46,{WHITE},{WHITE},&H00000000&,&H00000000&,{FONT['b']},0,0,0,100,100,0,0,1,0,0,7,{PANEL_X},100,490,1
Style: Bar,{FONT['regular']},20,&H40FFFFFF&,&H40FFFFFF&,&H00000000&,&H00000000&,{FONT['b']},0,0,0,100,100,0,0,1,0,0,7,0,0,0,1
Style: Fill,{FONT['regular']},20,{ORANGE},{ORANGE},&H00000000&,&H00000000&,{FONT['b']},0,0,0,100,100,0,0,1,0,0,7,0,0,0,1
Style: Big,{FONT['bold']},92,{WHITE},{WHITE},&H00000000&,&H00000000&,{FONT['b']},0,0,0,100,100,0,0,1,0,0,5,160,160,0,1
Style: Sub,{FONT['medium']},44,{SOFT},{SOFT},&H00000000&,&H00000000&,{FONT['b']},0,0,0,100,100,0,0,1,0,0,8,260,260,0,1
Style: KickerC,{FONT['demi']},32,{ORANGE},{ORANGE},&H00000000&,&H00000000&,{FONT['b']},0,0,0,100,100,4,0,1,0,0,8,160,160,0,1

[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
"""


if LANG != "en":
    _ass_header = ass_header

    def ass_header() -> str:  # noqa: F811 - letter spacing breaks Devanagari joins
        out = []
        for line in _ass_header().split("\n"):
            if line.startswith("Style: "):
                f = line.split(",")
                f[13] = "0"
                line = ",".join(f)
            out.append(line)
        return "\n".join(out)


def ts(t: float) -> str:
    t = max(0.0, t)
    h, rem = divmod(t, 3600)
    m, s = divmod(rem, 60)
    return f"{int(h)}:{int(m):02d}:{s:05.2f}"


def ass_escape(text: str) -> str:
    return text.replace("\\", "\\\\").replace("{", "(").replace("}", ")").replace("\n", "\\N")


def mix_narration(clips: list[tuple[float, str]], total: float, out: str) -> None:
    buf = array("h", bytes(int(total * SR) * 2))
    for start, path in clips:
        with wave.open(path) as w:
            assert w.getframerate() == SR and w.getsampwidth() == 2 and w.getnchannels() == 1
            pcm = array("h", w.readframes(w.getnframes()))
        o = int(start * SR)
        n = min(len(pcm), len(buf) - o)
        if n > 0:
            buf[o:o + n] = pcm[:n]
    with wave.open(out, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(buf.tobytes())


ENCODE = ["-c:v", "libx264", "-preset", "medium", "-crf", "19", "-pix_fmt", "yuv420p", "-r", str(FPS),
          "-af", "loudnorm=I=-16:TP=-1.5:LRA=11",  # even, phone-speaker-friendly loudness
          "-c:a", "aac", "-b:a", "160k", "-ar", "48000", "-ac", "2", "-movflags", "+faststart"]


def card(video: Video, kind: str, workdir: str) -> str:
    """Intro / outro title card with its own narration."""
    text = video.intro if kind == "intro" else (video.outro or LABELS["outro_say"].format(title=video.title))
    wav, dur = tts(text)
    length = dur + 1.6
    ass = os.path.join(workdir, f"{kind}.ass")
    with open(ass, "w") as f:
        f.write(ass_header())
        end = ts(length)
        if kind == "intro":
            f.write(f"Dialogue: 0,0:00:00.00,{end},KickerC,,0,0,330,,{{\\fad(300,0)}}{LABELS['card_kicker'].format(n=video.number)}\n")
            f.write(f"Dialogue: 0,0:00:00.20,{end},Big,,0,0,0,,{{\\fad(400,0)}}{ass_escape(video.title)}\n")
            f.write(f"Dialogue: 0,0:00:00.60,{end},Sub,,0,0,640,,{{\\fad(400,0)}}{ass_escape(video.summary)}\n")
        else:
            f.write(f"Dialogue: 0,0:00:00.00,{end},KickerC,,0,0,380,,{{\\fad(300,0)}}{LABELS['outro_kicker']}\n")
            f.write(f"Dialogue: 0,0:00:00.20,{end},Big,,0,0,0,,{{\\fad(400,0)}}{LABELS['outro_big']}\n")
            f.write(f"Dialogue: 0,0:00:00.40,{end},Sub,,0,0,640,,{{\\fad(400,0)}}{ass_escape(LABELS['outro_sub'].format(title=video.title))}\n")
    narr = os.path.join(workdir, f"{kind}.wav")
    mix_narration([(0.6, wav)], length, narr)
    out = os.path.join(workdir, f"{kind}.mp4")
    logo = os.path.join(ASSETS, "logo.png")
    ff("-loop", "1", "-t", f"{length:.2f}", "-i", os.path.join(ASSETS, "bg.png"),
       "-loop", "1", "-t", f"{length:.2f}", "-i", logo, "-i", narr,
       "-filter_complex",
       f"[1]scale=150:150[l];[0][l]overlay=(W-w)/2:150,ass='{ass}':shaping=complex,"
       f"fade=t=in:st=0:d=0.4,fade=t=out:st={length - 0.4:.2f}:d=0.4[v]",
       "-map", "[v]", "-map", "2:a", "-shortest", *ENCODE, out)
    return out


def compose(video: Video) -> str:
    build_assets()
    workdir = os.path.join(REC, video.slug)
    meta = json.load(open(os.path.join(workdir, "timeline.json")))
    segs, steps = meta["segments"], meta["timeline"]

    # 1. phone track - constant frame rate, each segment padded to the wall-clock
    #    time it covered (screenrecord only emits frames when the screen changes).
    parts, offsets, acc = [], [], 0.0
    for i, s in enumerate(segs):
        part = os.path.join(workdir, f"phone{i + 1}.mp4")
        ff("-i", s["file"], "-vf",
           f"scale={PHONE_W}:{PHONE_H}:flags=lanczos,fps={FPS},tpad=stop_mode=clone:stop_duration=30",
           "-t", f"{s['length']:.3f}", "-an", "-c:v", "libx264", "-preset", "veryfast", "-crf", "16",
           "-pix_fmt", "yuv420p", part)
        parts.append(part)
        offsets.append(acc)
        acc += s["length"]
    total = acc
    listing = os.path.join(workdir, "phone.txt")
    with open(listing, "w") as f:
        f.writelines(f"file '{p}'\n" for p in parts)
    phone = os.path.join(workdir, "phone.mp4")
    ff("-f", "concat", "-safe", "0", "-i", listing, "-c", "copy", phone)

    # 2. narration
    clips = [(offsets[st["seg"]] + st["t"], st["wav"]) for st in steps]
    narr = os.path.join(workdir, "narration.wav")
    mix_narration(clips, total, narr)

    # 3. captions, counter and progress bar
    ass = os.path.join(workdir, "main.ass")
    n = len(steps)
    bar_w, bar_y = W - PANEL_X - 90, 965
    with open(ass, "w") as f:
        f.write(ass_header())
        end = ts(total)
        f.write(f"Dialogue: 0,0:00:00.00,{end},Brand,,0,0,0,,NIKAT\n")
        f.write(f"Dialogue: 0,0:00:00.00,{end},Kicker,,0,0,0,,{LABELS['kicker'].format(n=video.number)}\n")
        f.write(f"Dialogue: 0,0:00:00.00,{end},Title,,0,0,0,,{ass_escape(video.title)}\n")
        f.write(f"Dialogue: 0,0:00:00.00,{end},Bar,,0,0,0,,{{\\pos({PANEL_X},{bar_y})\\p1}}m 0 0 l {bar_w} 0 l {bar_w} 8 l 0 8{{\\p0}}\n")
        for i, st in enumerate(steps):
            start = offsets[st["seg"]] + st["t"]
            stop = offsets[steps[i + 1]["seg"]] + steps[i + 1]["t"] if i + 1 < n else total
            a, b = ts(start), ts(stop)
            fill = max(8, round(bar_w * (i + 1) / n))
            f.write(f"Dialogue: 1,{a},{b},Counter,,0,0,0,,{LABELS['step'].format(i=i + 1, n=n)}\n")
            f.write(f"Dialogue: 1,{a},{b},Caption,,0,0,0,,{{\\fad(180,120)}}{ass_escape(st['caption'])}\n")
            f.write(f"Dialogue: 1,{a},{b},Fill,,0,0,0,,{{\\pos({PANEL_X},{bar_y})\\p1}}m 0 0 l {fill} 0 l {fill} 8 l 0 8{{\\p0}}\n")

    main = os.path.join(workdir, "main.mp4")
    bx, by = PHONE_X - BEZEL - 40, PHONE_Y - BEZEL - 40
    ff("-loop", "1", "-t", f"{total:.3f}", "-i", os.path.join(ASSETS, "bg.png"),
       "-i", phone,
       "-loop", "1", "-t", f"{total:.3f}", "-i", asset("bezel"),
       "-loop", "1", "-t", f"{total:.3f}", "-i", asset("mask"),
       "-loop", "1", "-t", f"{total:.3f}", "-i", asset("shadow"),
       "-loop", "1", "-t", f"{total:.3f}", "-i", os.path.join(ASSETS, "logo.png"),
       "-i", narr,
       "-filter_complex",
       f"[1]format=rgba[ph];[3]format=gray[m];[ph][m]alphamerge[phr];"
       f"[0][4]overlay={bx + 6}:{by + 18}[b0];[b0][2]overlay={bx}:{by}[b1];"
       f"[b1][phr]overlay={PHONE_X}:{PHONE_Y}[b2];[b2][5]overlay={PANEL_X}:76,"
       f"ass='{ass}':shaping=complex[v]",
       "-map", "[v]", "-map", "6:a", "-t", f"{total:.3f}", *ENCODE, main)

    intro = card(video, "intro", workdir)
    outro = card(video, "outro", workdir)
    os.makedirs(OUT, exist_ok=True)
    final = os.path.join(OUT, f"{video.slug}.mp4")
    listing = os.path.join(workdir, "final.txt")
    with open(listing, "w") as f:
        f.writelines(f"file '{p}'\n" for p in (intro, main, outro))
    ff("-f", "concat", "-safe", "0", "-i", listing, "-c", "copy", final)
    print(f"[{video.slug}] -> {final} ({probe_duration(final):.0f}s)")
    return final


def full_guide(videos: list[Video]) -> str:
    files = [os.path.join(OUT, f"{v.slug}.mp4") for v in videos if os.path.exists(os.path.join(OUT, f"{v.slug}.mp4"))]
    listing = os.path.join(BUILD, "full.txt")
    meta = os.path.join(BUILD, "chapters.txt")
    chapters, t = [], 0.0
    with open(listing, "w") as f, open(meta, "w") as m:
        m.write(f";FFMETADATA1\ntitle={LABELS['guide_title']}\n")
        for v, path in zip([v for v in videos if os.path.exists(os.path.join(OUT, f"{v.slug}.mp4"))], files):
            dur = probe_duration(path)
            f.write(f"file '{path}'\n")
            m.write(f"[CHAPTER]\nTIMEBASE=1/1000\nSTART={int(t * 1000)}\nEND={int((t + dur) * 1000)}\n"
                    f"title={v.number}. {v.title}\n")
            chapters.append((t, f"{v.number}. {v.title}"))
            t += dur
    final = os.path.join(OUT, LABELS["guide_file"])
    ff("-f", "concat", "-safe", "0", "-i", listing, "-i", meta, "-map_metadata", "1", "-c", "copy", final)
    with open(os.path.join(OUT, "chapters_youtube.txt"), "w") as f:
        for start, name in chapters:
            mm, ss = divmod(int(start), 60)
            hh, mm = divmod(mm, 60)
            f.write(f"{hh}:{mm:02d}:{ss:02d} {name}\n" if hh else f"{mm}:{ss:02d} {name}\n")
    print(f"full guide -> {final} ({t / 60:.1f} min)")
    return final


def main(argv: list[str]) -> None:
    if LANG == "hi":
        from videos_hi import VIDEOS  # noqa: WPS433 - scripts import this module
    else:
        from videos import VIDEOS  # noqa: WPS433
    cmd, ids = (argv[0] if argv else "list"), argv[1:]
    pick = [v for v in VIDEOS if not ids or any(v.id.startswith(i) for i in ids)]
    if cmd == "list":
        for v in VIDEOS:
            print(f"{v.id:28} {len(v.steps):3} steps  {v.title}")
    elif cmd == "record":
        for v in pick:
            record(v)
    elif cmd == "compose":
        for v in pick:
            compose(v)
    elif cmd == "make":
        for v in pick:
            record(v)
            compose(v)
    elif cmd == "full":
        full_guide(VIDEOS)
    elif cmd == "voice":
        voice(pick)
    else:
        print(__doc__)


if __name__ == "__main__":
    main(sys.argv[1:])
