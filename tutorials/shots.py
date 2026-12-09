"""Screenshot-based tutorial videos: drives the real app like studio.py, but
instead of screen-recording it takes a settled screenshot at every step and
before every tap (with the tapped button highlighted). The video is then
timed to the narration in post, so a slow emulator never shows on screen.

    python3 shots.py record 01 [02 ...]    # drive the app, capture screenshots
    python3 shots.py sheet 01              # contact sheet of the captured frames (for checking)
    python3 shots.py compose 01 [02 ...]   # build the chapter MP4s
    python3 shots.py make 01 [02 ...]      # record + compose
    python3 shots.py voice [01 ...]        # synthesise + check narration up front
    python3 shots.py full                  # join every chapter into one video
"""

from __future__ import annotations

import json
import os
import shutil
import subprocess
import sys
import time
import traceback

import driver as d
import studio as st
from studio import Cut, Step, Video

XF = 0.35          # crossfade between screenshots (s)
MIN_PRE = 1.3      # min time a "about to tap" frame stays up
MIN_FINAL = 1.2    # min time the result of a step stays up
LEAD_IN = 0.3      # narration starts this long after its step's first frame
GAP = 0.55         # silence after each line
DEV_W, DEV_H = 1280, 2856  # replaced by the recorded device's screen size
HL = "0xE8710A"    # brand orange


# --- capture ---------------------------------------------------------------------------

def _screencap() -> bytes:
    for _ in range(3):
        data = subprocess.run(d.ADB + ["exec-out", "screencap", "-p"], capture_output=True).stdout
        if data.startswith(b"\x89PNG"):
            return data
        time.sleep(1)
    raise RuntimeError("screencap failed")


class Shooter:
    def __init__(self, workdir: str):
        self.workdir = workdir
        self.frames: list[dict] = []
        self.last: bytes | None = None
        self.quiet = 0  # >0 while inside a helper that shouldn't add frames

    def settled(self, max_wait: float = 4.5) -> bytes:
        """A screenshot once the screen has stopped changing (images loaded,
        animations done), or the latest one after `max_wait`."""
        end = time.time() + max_wait
        prev = _screencap()
        while time.time() < end:
            time.sleep(0.5)
            cur = _screencap()
            if cur == prev:
                return cur
            prev = cur
        return prev

    def grab(self, hl: tuple | None = None, point: tuple | None = None) -> None:
        if self.quiet:
            return
        # Never capture a pulled-down notification shade (it shows the owner's notifications).
        d.shell("cmd statusbar collapse", check=False)
        data = self.settled()
        if hl is None and point is None and data == self.last:
            return  # nothing new to show
        self.last = data
        path = os.path.join(self.workdir, f"f{len(self.frames):03d}.png")
        with open(path, "wb") as f:
            f.write(data)
        self.frames.append({"png": path, "hl": list(hl) if hl else None, "pt": list(point) if point else None})


CURRENT: Shooter | None = None  # the shooter of the take in progress


def _find(*a, timeout: float = 45, **kw):
    """find(), but if the notification shade / quick settings got pulled down
    over the app (it happens on some phones), close it and look again."""
    try:
        return d.find(*a, timeout=min(timeout, 20), **kw)
    except LookupError:
        d.shell("cmd statusbar collapse", check=False)
        time.sleep(1.0)
        return d.find(*a, timeout=timeout, **kw)


def snap() -> None:
    """Captures the screen as it is now (e.g. a story or dialog before going back)."""
    if CURRENT:
        CURRENT.grab()


def mark(**kw) -> None:
    """Highlights a button without tapping it ("this button does X")."""
    if CURRENT:
        node = _find(timeout=45, **kw)
        CURRENT.grab(hl=node.bounds)


def _install_hooks(sh: Shooter) -> dict:
    """Wraps the driver so every tap/scroll first captures what's on screen."""
    orig = {k: getattr(d, k) for k in ("tap", "tap_xy", "long_press", "scroll", "scroll_to")}

    def tap(text=None, desc=None, contains=None, regex=None, cls=None, clickable=None,
            index=0, timeout=12.0, dx=0, dy=0):
        # generous timeout: on a loaded machine one UI dump can take many seconds
        node = _find(text, desc, contains, regex, cls, clickable, index=index, timeout=max(timeout, 45))
        sh.grab(hl=node.bounds)
        x, y = node.center
        orig["tap_xy"](x + dx, y + dy)
        return node

    def tap_xy(x, y):
        sh.grab(point=(x, y))
        orig["tap_xy"](x, y)

    def long_press(text=None, desc=None, contains=None, regex=None, index=0, ms=900):
        node = d.find(text, desc, contains, regex, index=index)
        sh.grab(hl=node.bounds)
        sh.quiet += 1
        try:
            return orig["long_press"](text, desc, contains, regex, index, ms)
        finally:
            sh.quiet -= 1

    def scroll(*a, **kw):
        sh.grab()
        return orig["scroll"](*a, **kw)

    def scroll_to(*a, **kw):
        node = d.find(timeout=0.1, required=False, **{k: v for k, v in kw.items()
                                                       if k not in ("max_swipes", "direction", "amount")})
        if node is None or not (DEV_H * 0.08 < node.bounds[1] and node.bounds[3] < DEV_H * 0.88):
            sh.grab()
        sh.quiet += 1
        try:
            return orig["scroll_to"](*a, **kw)
        finally:
            sh.quiet -= 1

    for k, fn in (("tap", tap), ("tap_xy", tap_xy), ("long_press", long_press),
                  ("scroll", scroll), ("scroll_to", scroll_to)):
        setattr(d, k, fn)
    return orig


def _statusbar_height() -> int:
    """Real phones often ignore the clean 'demo' status bar, so their status bar
    (clock, signal, notification icons) is painted over when composing."""
    import re

    out = d.shell("dumpsys window", check=False)
    m = re.search(r"ITYPE_STATUS_BAR frame=\[0,0\]\[\d+,(\d+)\]", out)
    return int(m.group(1)) if m else 0


def _pixel(png: str, x: int, y: int) -> str:
    raw = subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-i", png, "-vf", f"crop=1:1:{x}:{y}",
                          "-f", "rawvideo", "-pix_fmt", "rgb24", "pipe:1"], capture_output=True).stdout
    return "0x%02X%02X%02X" % tuple(raw[:3]) if len(raw) >= 3 else "0xFFFFFF"


def record(video: Video) -> str:
    workdir = os.path.join(st.REC, video.slug)
    shutil.rmtree(workdir, ignore_errors=True)
    os.makedirs(workdir)
    steps = [s for s in video.steps if isinstance(s, Step)]
    print(f"[{video.slug}] {len(steps)} steps")
    global DEV_W, DEV_H
    d.prepare_device()
    d.shell("settings put system show_touches 0")  # stills don't need the touch dot
    DEV_W, DEV_H = d.screen_size()
    statusbar = 0 if d.SERIAL.startswith("emulator-") else _statusbar_height()
    video.setup()
    global CURRENT
    sh = Shooter(workdir)
    CURRENT = sh
    sh.grab()
    timeline = []
    orig = _install_hooks(sh)
    try:
        for step in video.steps:
            if isinstance(step, Cut):
                sh.quiet += 1
                try:
                    step.fn()
                finally:
                    sh.quiet -= 1
                continue
            print(f"  step {len(timeline) + 1}/{len(steps)} [{time.strftime('%H:%M:%S')}]: {step.say[:60]}")
            first = len(sh.frames)
            for a in step.actions:
                a()
            sh.grab()
            timeline.append({"frames": list(range(first, len(sh.frames))), "say": step.say,
                             "caption": step.caption or step.say, "after": step.after})
    except Exception:
        for k, fn in orig.items():
            setattr(d, k, fn)
        path = os.path.join(workdir, "failure.png")
        with open(path, "wb") as f:
            f.write(_screencap())
        print(f"[{video.slug}] FAILED at step {len(timeline) + 1} - screenshot: {path}")
        traceback.print_exc()
        raise
    for k, fn in orig.items():
        setattr(d, k, fn)
    CURRENT = None
    if video.teardown:
        video.teardown()
    with open(os.path.join(workdir, "shots.json"), "w") as f:
        json.dump({"video": video.slug, "device": [DEV_W, DEV_H], "statusbar": statusbar,
                   "frames": sh.frames, "timeline": timeline},
                  f, ensure_ascii=False, indent=1)
    print(f"[{video.slug}] captured {len(sh.frames)} frames")
    return workdir


# --- composing -------------------------------------------------------------------------

def _frame_clip(frame: dict, out: str) -> None:
    """Scales a screenshot to the on-screen phone size and draws the highlight."""
    sx = st.PHONE_W / DEV_W
    sy = st.PHONE_H / DEV_H
    vf = []
    if STATUSBAR:  # paint the real status bar with the colour just below it
        color = _pixel(frame["png"], DEV_W // 2, STATUSBAR + 2)
        vf.append(f"drawbox=x=0:y=0:w={DEV_W}:h={STATUSBAR}:color={color}:t=fill")
    vf.append(f"scale={st.PHONE_W}:{st.PHONE_H}:flags=lanczos")
    box = None
    if frame.get("hl"):
        x1, y1, x2, y2 = frame["hl"]
        pad = 6
        box = (x1 * sx - pad, y1 * sy - pad, (x2 - x1) * sx + 2 * pad, (y2 - y1) * sy + 2 * pad)
    elif frame.get("pt"):
        x, y = frame["pt"]
        box = (x * sx - 22, y * sy - 22, 44, 44)
    if box:
        x, y, w, h = (round(v) for v in box)
        x, y = max(0, x), max(0, y)
        w, h = min(w, st.PHONE_W - x), min(h, st.PHONE_H - y)
        vf.append(f"drawbox=x={x}:y={y}:w={w}:h={h}:color={HL}@0.16:t=fill")
        vf.append(f"drawbox=x={x}:y={y}:w={w}:h={h}:color={HL}@0.95:t=4")
    st.ff("-i", frame["png"], "-vf", ",".join(vf), out)


def plan(meta: dict) -> tuple[list[dict], list[dict], float]:
    """Decides when each screenshot is shown and when each line is spoken."""
    frames = meta["frames"]
    shows: list[dict] = [{"i": 0, "start": 0.0}]
    cues = []
    t = 0.0
    for step in meta["timeline"]:
        wav, dur = st.tts(step["say"])
        idx = step["frames"]
        pre, final = idx[:-1], idx[-1:]
        need = LEAD_IN + dur + GAP
        floor = len(pre) * MIN_PRE + (MIN_FINAL if final else 0)
        length = max(need, floor)
        share = 0.25 if step.get("after") else 0.62
        pre_len = max(len(pre) * MIN_PRE, length * share) if pre else 0.0
        pre_len = min(pre_len, length - (MIN_FINAL if final else 0))
        for k, i in enumerate(pre):
            shows.append({"i": i, "start": t + pre_len * k / len(pre)})
        if final:
            shows.append({"i": final[0], "start": t + pre_len})
        cues.append({"start": t, "end": t + length, "wav": wav, "say_at": t + LEAD_IN,
                     "caption": step["caption"]})
        t += length
    total = t + 0.8
    # drop frames that would flash by (e.g. two grabs in the same instant)
    clean = []
    for s in shows:
        if clean and s["start"] - clean[-1]["start"] < 0.2:
            clean[-1] = dict(s, start=clean[-1]["start"])  # the later frame is the one to show
            continue
        clean.append(s)
    for a, b in zip(clean, clean[1:] + [{"start": total}]):
        a["len"] = b["start"] - a["start"]
    return [dict(frames[s["i"]], start=s["start"], len=s["len"]) for s in clean], cues, total


def phone_track(shows: list[dict], workdir: str, total: float) -> str:
    clips = []
    for n, s in enumerate(shows):
        png = os.path.join(workdir, f"p{n:03d}.png")
        _frame_clip(s, png)
        clips.append(png)
    out = os.path.join(workdir, "phone.mp4")
    # Chain crossfades in chunks so a long chapter doesn't open 60 inputs at once.
    chunk_files = []
    CH = 12
    for c0 in range(0, len(shows), CH):
        part = shows[c0:c0 + CH]
        args, filt = [], []
        for k, s in enumerate(part):
            last_overall = c0 + k == len(shows) - 1
            length = s["len"] + (0 if (k == len(part) - 1) else XF)
            if last_overall:
                length = s["len"]
            args += ["-loop", "1", "-framerate", str(st.FPS), "-t", f"{length:.3f}", "-i", clips[c0 + k]]
            filt.append(f"[{k}:v]format=yuv420p,setsar=1[v{k}]")
        prev, acc = "v0", 0.0
        for k in range(1, len(part)):
            acc += part[k - 1]["len"]
            filt.append(f"[{prev}][v{k}]xfade=transition=fade:duration={XF}:offset={acc:.3f}[x{k}]")
            prev = f"x{k}"
        cf = os.path.join(workdir, f"chunk{c0 // CH:02d}.mp4")
        st.ff(*args, "-filter_complex", ";".join(filt), "-map", f"[{prev}]", "-r", str(st.FPS),
              "-c:v", "libx264", "-preset", "veryfast", "-crf", "16", "-pix_fmt", "yuv420p", cf)
        chunk_files.append(cf)
    listing = os.path.join(workdir, "phone.txt")
    with open(listing, "w") as f:
        f.writelines(f"file '{p}'\n" for p in chunk_files)
    st.ff("-f", "concat", "-safe", "0", "-i", listing, "-c", "copy", out)
    return out


STATUSBAR = 0


def _use_device(meta: dict) -> None:
    global DEV_W, DEV_H, STATUSBAR
    DEV_W, DEV_H = meta.get("device", [DEV_W, DEV_H])
    STATUSBAR = meta.get("statusbar", 0)
    st.set_device(DEV_W, DEV_H)


def compose(video: Video) -> str:
    workdir = os.path.join(st.REC, video.slug)
    meta = json.load(open(os.path.join(workdir, "shots.json")))
    _use_device(meta)
    st.build_assets()
    shows, cues, total = plan(meta)
    phone = phone_track(shows, workdir, total)

    narr = os.path.join(workdir, "narration.wav")
    st.mix_narration([(c["say_at"], c["wav"]) for c in cues], total, narr)

    ass = os.path.join(workdir, "main.ass")
    n = len(cues)
    W, PX = st.W, st.PANEL_X
    bar_w, bar_y = W - PX - 90, 965
    with open(ass, "w") as f:
        f.write(st.ass_header())
        end = st.ts(total)
        f.write(f"Dialogue: 0,0:00:00.00,{end},Brand,,0,0,0,,NIKAT\n")
        f.write(f"Dialogue: 0,0:00:00.00,{end},Kicker,,0,0,0,,{st.LABELS['kicker'].format(n=video.number)}\n")
        f.write(f"Dialogue: 0,0:00:00.00,{end},Title,,0,0,0,,{st.ass_escape(video.title)}\n")
        f.write(f"Dialogue: 0,0:00:00.00,{end},Bar,,0,0,0,,{{\\pos({PX},{bar_y})\\p1}}m 0 0 l {bar_w} 0 l {bar_w} 8 l 0 8{{\\p0}}\n")
        for i, c in enumerate(cues):
            a, b = st.ts(c["start"]), st.ts(c["end"] if i + 1 < n else total)
            fill = max(8, round(bar_w * (i + 1) / n))
            f.write(f"Dialogue: 1,{a},{b},Counter,,0,0,0,,{st.LABELS['step'].format(i=i + 1, n=n)}\n")
            f.write(f"Dialogue: 1,{a},{b},Caption,,0,0,0,,{{\\fad(180,120)}}{st.ass_escape(c['caption'])}\n")
            f.write(f"Dialogue: 1,{a},{b},Fill,,0,0,0,,{{\\pos({PX},{bar_y})\\p1}}m 0 0 l {fill} 0 l {fill} 8 l 0 8{{\\p0}}\n")

    main = os.path.join(workdir, "main.mp4")
    A = st.ASSETS
    bx, by = st.PHONE_X - st.BEZEL - 40, st.PHONE_Y - st.BEZEL - 40
    T = f"{total:.3f}"
    st.ff("-loop", "1", "-t", T, "-i", os.path.join(A, "bg.png"),
          "-i", phone,
          "-loop", "1", "-t", T, "-i", st.asset("bezel"),
          "-loop", "1", "-t", T, "-i", st.asset("mask"),
          "-loop", "1", "-t", T, "-i", st.asset("shadow"),
          "-loop", "1", "-t", T, "-i", os.path.join(A, "logo.png"),
          "-i", narr,
          "-filter_complex",
          f"[1]format=rgba[ph];[3]format=gray[m];[ph][m]alphamerge[phr];"
          f"[0][4]overlay={bx + 6}:{by + 18}[b0];[b0][2]overlay={bx}:{by}[b1];"
          f"[b1][phr]overlay={st.PHONE_X}:{st.PHONE_Y}[b2];[b2][5]overlay={PX}:76,"
          f"ass='{ass}':shaping=complex[v]",
          "-map", "[v]", "-map", "6:a", "-t", T, *st.ENCODE, main)

    intro = st.card(video, "intro", workdir)
    outro = st.card(video, "outro", workdir)
    os.makedirs(st.OUT, exist_ok=True)
    final = os.path.join(st.OUT, f"{video.slug}.mp4")
    listing = os.path.join(workdir, "final.txt")
    with open(listing, "w") as f:
        f.writelines(f"file '{p}'\n" for p in (intro, main, outro))
    st.ff("-f", "concat", "-safe", "0", "-i", listing, "-c", "copy", final)
    print(f"[{video.slug}] -> {final} ({st.probe_duration(final):.0f}s)")
    return final


def sheet(video: Video) -> str:
    """One image with every captured frame (highlights drawn), to check a take."""
    workdir = os.path.join(st.REC, video.slug)
    meta = json.load(open(os.path.join(workdir, "shots.json")))
    _use_device(meta)
    tiles = []
    for n, fr in enumerate(meta["frames"]):
        p = os.path.join(workdir, f"s{n:03d}.png")
        _frame_clip(fr, p)
        tiles.append(p)
    cols = 8
    rows = (len(tiles) + cols - 1) // cols
    out = os.path.join(workdir, "sheet.png")
    inputs = []
    for p in tiles:
        inputs += ["-i", p]
    layout = "|".join(f"{(k % cols) * st.PHONE_W}_{(k // cols) * st.PHONE_H}" for k in range(len(tiles)))
    st.ff(*inputs, "-filter_complex",
          f"xstack=inputs={len(tiles)}:layout={layout}:fill=white,scale=iw/2:-1" if len(tiles) > 1
          else "scale=iw/2:-1", out)
    print(out)
    return out


def main(argv: list[str]) -> None:
    import faulthandler

    faulthandler.dump_traceback_later(300, repeat=True)  # shows where a slow take is stuck
    from videos_hi import VIDEOS

    cmd, ids = (argv[0] if argv else "help"), argv[1:]
    pick = [v for v in VIDEOS if not ids or any(v.id.startswith(i) for i in ids)]
    if cmd == "record":
        for v in pick:
            record(v)
    elif cmd == "sheet":
        for v in pick:
            sheet(v)
    elif cmd == "compose":
        for v in pick:
            compose(v)
    elif cmd == "make":
        for v in pick:
            record(v)
            compose(v)
    elif cmd == "voice":
        st.voice(pick)
    elif cmd == "full":
        st.full_guide(VIDEOS)
    elif cmd == "list":
        for v in VIDEOS:
            print(f"{v.id:28} {len(v.steps):3} steps  {v.title}")
    else:
        print(__doc__)


if __name__ == "__main__":
    # Chapter scripts `import shots` for mark()/snap(); make that this same module,
    # not a second copy with no take in progress.
    sys.modules["shots"] = sys.modules["__main__"]
    main(sys.argv[1:])
