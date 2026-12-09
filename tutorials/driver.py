"""Drives the NIKAT Android app on an emulator for tutorial recordings.

Finds widgets through Android's accessibility tree (`uiautomator dump`), which
Flutter fills from its semantics, and taps/types/swipes with `adb shell input`
so the on-screen touch indicator shows every interaction in the recording.
"""

from __future__ import annotations

import os
import re
import shlex
import subprocess
import time
import xml.etree.ElementTree as ET
from dataclasses import dataclass

def _pick_serial() -> str:
    """TUT_SERIAL, else the connected phone (preferred over an emulator)."""
    if os.environ.get("TUT_SERIAL"):
        return os.environ["TUT_SERIAL"]
    bin_ = os.path.expanduser("~/Library/Android/sdk/platform-tools/adb")
    out = subprocess.run([bin_, "devices"], capture_output=True, text=True).stdout
    devs = [line.split()[0] for line in out.splitlines()[1:] if line.strip().endswith("device")]
    phones = [x for x in devs if not x.startswith("emulator-")]
    return (phones or devs or ["emulator-5554"])[0]


SERIAL = _pick_serial()
# On a real phone the tutorial uses a separate test install ("<id>.tutorial",
# built with applicationIdSuffix) so the owner's own NIKAT app and its data are
# never touched (pm clear, prefs writes...). Emulators use the normal id.
PACKAGE = os.environ.get("TUT_PACKAGE") or (
    "com.communityos.app" if SERIAL.startswith("emulator-") else "com.communityos.app.tutorial")
ACTIVITY = "com.communityos.app.MainActivity"
# Always the SDK's adb: a different-version adb (e.g. Homebrew's) restarts the
# adb server on every call, which knocks the emulator "offline".
ADB_BIN = os.path.expanduser("~/Library/Android/sdk/platform-tools/adb")
ADB = [ADB_BIN, "-s", SERIAL]


def adb(*args: str, check: bool = True, capture: bool = True) -> str:
    res = subprocess.run(ADB + list(args), capture_output=capture, text=True)
    if check and res.returncode != 0:
        raise RuntimeError(f"adb {' '.join(args)} failed: {res.stderr.strip()}")
    return res.stdout if capture else ""


def shell(cmd: str, check: bool = True) -> str:
    return adb("shell", cmd, check=check)


@dataclass
class Node:
    text: str
    desc: str
    cls: str
    rid: str
    clickable: bool
    scrollable: bool
    focused: bool
    checked: bool
    selected: bool
    bounds: tuple[int, int, int, int]

    @property
    def label(self) -> str:
        return " ".join(p for p in (self.text, self.desc) if p).strip()

    @property
    def center(self) -> tuple[int, int]:
        x1, y1, x2, y2 = self.bounds
        return (x1 + x2) // 2, (y1 + y2) // 2

    @property
    def area(self) -> int:
        x1, y1, x2, y2 = self.bounds
        return max(0, x2 - x1) * max(0, y2 - y1)

    def __repr__(self) -> str:  # compact, for debugging dumps
        return f"<{self.cls.split('.')[-1]} {self.label!r} {self.bounds}{' click' if self.clickable else ''}>"


_BOUNDS = re.compile(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]")


def dump() -> list[Node]:
    """Returns every node on screen. Retries because the first dump after a
    transition sometimes catches the tree mid-rebuild."""
    for attempt in range(4):
        out = adb("exec-out", "uiautomator", "dump", "/dev/tty", check=False)
        start = out.find("<?xml")
        end = out.rfind("</hierarchy>")
        if start >= 0 and end > start:
            root = ET.fromstring(out[start : end + len("</hierarchy>")])
            nodes = []
            for el in root.iter("node"):
                m = _BOUNDS.match(el.get("bounds", ""))
                if not m:
                    continue
                nodes.append(
                    Node(
                        text=el.get("text", ""),
                        desc=el.get("content-desc", ""),
                        cls=el.get("class", ""),
                        rid=el.get("resource-id", ""),
                        clickable=el.get("clickable") == "true",
                        scrollable=el.get("scrollable") == "true",
                        focused=el.get("focused") == "true",
                        checked=el.get("checked") == "true",
                        selected=el.get("selected") == "true",
                        bounds=tuple(int(g) for g in m.groups()),
                    )
                )
            if len(nodes) > 3:
                return nodes
        time.sleep(0.6)
    return nodes if "nodes" in locals() else []


def _matches(node: Node, text: str | None, desc: str | None, contains: str | None,
             regex: str | None, cls: str | None) -> bool:
    if text is not None and node.text != text and node.desc.split("\n")[0] != text:
        return False
    if desc is not None and node.desc != desc and not node.desc.startswith(desc + "\n"):
        return False
    if contains is not None and contains.lower() not in node.label.lower():
        return False
    if regex is not None and not re.search(regex, node.label, re.I | re.S):
        return False
    if cls is not None and not node.cls.endswith(cls):
        return False
    return True


def find_all(text=None, desc=None, contains=None, regex=None, cls=None, clickable=None,
             nodes: list[Node] | None = None) -> list[Node]:
    nodes = nodes if nodes is not None else dump()
    found = [
        n for n in nodes
        if _matches(n, text, desc, contains, regex, cls)
        and (clickable is None or n.clickable == clickable)
        and n.area > 0
    ]
    return found


def find(text=None, desc=None, contains=None, regex=None, cls=None, clickable=None,
         index: int = 0, timeout: float = 12.0, required: bool = True) -> Node | None:
    deadline = time.time() + timeout
    while True:
        found = find_all(text, desc, contains, regex, cls, clickable)
        if len(found) > index:
            return found[index]
        if time.time() > deadline:
            if required:
                labels = [n.label for n in dump() if n.label]
                raise LookupError(
                    f"Not found: text={text!r} desc={desc!r} contains={contains!r} regex={regex!r}. "
                    f"On screen: {labels[:60]}"
                )
            return None
        time.sleep(0.5)


def exists(**kw) -> bool:
    return find(timeout=kw.pop("timeout", 0.1), required=False, **kw) is not None


def tap_xy(x: int, y: int) -> None:
    shell(f"input tap {x} {y}")


def tap(text=None, desc=None, contains=None, regex=None, cls=None, clickable=None,
        index: int = 0, timeout: float = 12.0, dx: int = 0, dy: int = 0) -> Node:
    node = find(text, desc, contains, regex, cls, clickable, index=index, timeout=timeout)
    x, y = node.center
    tap_xy(x + dx, y + dy)
    return node


def long_press(text=None, desc=None, contains=None, regex=None, index=0, ms: int = 900) -> Node:
    node = find(text, desc, contains, regex, index=index)
    x, y = node.center
    shell(f"input swipe {x} {y} {x} {y} {ms}")
    return node


_SHELL_SPECIAL = re.compile(r"([\\'\"`$&|;<>()*?!#~\[\]{}])")


def _escape_input(word: str) -> str:
    return _SHELL_SPECIAL.sub(r"\\\1", word)


def type_text(text: str, word_delay: float = 0.12) -> None:
    """Types like a person - word by word - so the recording shows it."""
    words = text.split(" ")
    for i, word in enumerate(words):
        if word:
            shell(f"input text {_escape_input(word)}")
        if i < len(words) - 1:
            shell("input keyevent 62")  # space
        time.sleep(word_delay)


def keyboard_shown() -> bool:
    out = shell("dumpsys input_method | grep -E 'mInputShown|isInputViewShown'", check=False)
    return "mInputShown=true" in out or "isInputViewShown=true" in out


def hide_keyboard() -> None:
    if keyboard_shown():
        shell("input keyevent 111")  # ESCAPE closes the IME without navigating back
        time.sleep(0.4)
        if keyboard_shown():
            back()


def back() -> None:
    shell("input keyevent 4")


def enter() -> None:
    shell("input keyevent 66")


def screen_size() -> tuple[int, int]:
    out = shell("wm size")  # "Physical size: WxH" and, if set, "Override size: WxH"
    w, h = re.findall(r"(\d+)x(\d+)", out)[-1]
    return int(w), int(h)


def swipe(x1, y1, x2, y2, ms: int = 450) -> None:
    shell(f"input swipe {x1} {y1} {x2} {y2} {ms}")


def scroll(direction: str = "down", amount: float = 0.45, ms: int = 550, x_frac: float = 0.5) -> None:
    """direction='down' moves content up (reveals what's below)."""
    w, h = screen_size()
    x = int(w * x_frac)
    mid = int(h * 0.55)
    delta = int(h * amount / 2)
    if direction == "down":
        swipe(x, mid + delta, x, mid - delta, ms)
    elif direction == "up":
        swipe(x, mid - delta, x, mid + delta, ms)
    elif direction == "left":
        swipe(int(w * 0.85), mid, int(w * 0.15), mid, ms)
    elif direction == "right":
        swipe(int(w * 0.15), mid, int(w * 0.85), mid, ms)


def scroll_to(max_swipes: int = 8, direction: str = "down", amount: float = 0.35, **kw) -> Node:
    for _ in range(max_swipes):
        node = find(timeout=0.1, required=False, **kw)
        w, h = screen_size()
        if node and node.bounds[3] < h * 0.88 and node.bounds[1] > h * 0.08:
            return node
        scroll(direction, amount)
        time.sleep(0.7)
    return find(timeout=1.0, **kw)


def launch(clear_task: bool = True) -> None:
    flags = "-S " if clear_task else ""
    shell(f"am start {flags}-n {PACKAGE}/{ACTIVITY}")


def stop_app() -> None:
    shell(f"am force-stop {PACKAGE}")


def wait(seconds: float) -> None:
    time.sleep(seconds)


def dump_labels() -> list[str]:
    return [repr(n) for n in dump() if n.label or n.clickable]


# --- session injection --------------------------------------------------------

PREFS = f"/data/data/{PACKAGE}/shared_prefs/FlutterSharedPreferences.xml"


def _xml_escape(s: str) -> str:
    return (s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
             .replace('"', "&quot;"))


def write_prefs(strings: dict[str, str] | None = None, bools: dict[str, bool] | None = None,
                doubles: dict[str, float] | None = None) -> None:
    """Replaces the app's SharedPreferences (app must be stopped)."""
    lines = ["<?xml version='1.0' encoding='utf-8' standalone='yes' ?>", "<map>"]
    for k, v in (strings or {}).items():
        lines.append(f'    <string name="flutter.{k}">{_xml_escape(v)}</string>')
    for k, v in (bools or {}).items():
        lines.append(f'    <boolean name="flutter.{k}" value="{str(v).lower()}" />')
    for k, v in (doubles or {}).items():
        # shared_preferences stores doubles as prefixed strings on Android.
        lines.append(f'    <string name="flutter.{k}">VGhpcyBpcyB0aGUgcHJlZml4IGZvciBEb3VibGUu{v}</string>')
    lines.append("</map>")
    content = "\n".join(lines) + "\n"
    stop_app()
    shell(f"run-as {PACKAGE} mkdir -p /data/data/{PACKAGE}/shared_prefs")
    proc = subprocess.run(
        ADB + ["shell", f"run-as {PACKAGE} sh -c {shlex.quote('cat > ' + PREFS)}"],
        input=content, text=True, capture_output=True,
    )
    if proc.returncode != 0:
        raise RuntimeError(proc.stderr)


def clear_prefs() -> None:
    stop_app()
    shell(f"run-as {PACKAGE} rm -f {PREFS}", check=False)


# --- device setup ---------------------------------------------------------------

def prepare_device() -> None:
    shell("settings put system show_touches 1")
    shell("settings put global window_animation_scale 1")
    shell("settings put global transition_animation_scale 1")
    shell("settings put global animator_duration_scale 1")
    # Clean status bar for recordings (fixed time, full battery/signal).
    shell("settings put global sysui_demo_allowed 1")
    for cmd in (
        "enter",
        "clock -e hhmm 0941",
        "battery -e level 100 -e plugged false",
        "network -e mobile show -e level 4 -e datatype 4g",
        "network -e wifi show -e level 4",
        "notifications -e visible false",
    ):
        name, _, extra = cmd.partition(" ")
        shell(f"am broadcast -a com.android.systemui.demo -e command {name} {extra}", check=False)
    shell("cmd statusbar collapse", check=False)  # a pulled-down shade would cover the app
    adb("reverse", "tcp:3000", "tcp:3000")
    adb("reverse", "tcp:8099", "tcp:8099")
