"""Shared helpers for chapter scripts: signing in as demo users, navigation,
and resetting local test data between takes."""

from __future__ import annotations

import json
import os
import subprocess
import time
import urllib.request

import driver as d

API = "http://localhost:3000"
BACKEND_ENV = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "backend", ".env")

RAHUL = "cmx1vfwc1000z6wkuhsrt7bz0"
SOCIETY = "cmx1pfepf0000iv7dhsavnwd4"


def demo_login(user_id: str) -> dict:
    req = urllib.request.Request(f"{API}/auth/demo-login/{user_id}", method="POST")
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.load(r)


def db_url() -> str:
    for line in open(BACKEND_ENV):
        if line.startswith("DATABASE_URL="):
            return line.split("=", 1)[1].strip().strip('"').split("?")[0]
    raise RuntimeError("DATABASE_URL not found")


def sql(statement: str) -> str:
    return subprocess.run(["psql", db_url(), "-tAc", statement], capture_output=True, text=True, check=True).stdout


def wait_until(pred, timeout=20.0, every=0.5) -> bool:
    end = time.time() + timeout
    while time.time() < end:
        if pred():
            return True
        time.sleep(every)
    return False


def wait_for_screen(text: str, timeout: float = 60) -> None:
    """Waits for `text`, answering any permission prompt that pops up first."""
    end = time.time() + timeout
    while time.time() < end:
        if d.exists(text=text, timeout=2):
            return
        dismiss_system_dialogs()
    d.find(text=text, timeout=1)  # raises with what's on screen


def dismiss_system_dialogs() -> None:
    """Location-accuracy / permission prompts that can pop over the app. Location
    is always refused: on a real phone it would put the owner's address on screen."""
    if d.exists(contains="location", timeout=0.2) and d.exists(regex=r"^Don.t allow", timeout=0.2):
        d.tap(regex=r"^Don.t allow")
        time.sleep(0.8)
    for label in ("No thanks", "Allow", "Wait"):
        if d.exists(text=label, timeout=0.2):
            d.tap(text=label)
            time.sleep(0.8)


def launch_as(user_id: str | None, society: bool = False, language_prompt_seen: bool = True,
              wait_for: str | None = "Home", extra_bools: dict | None = None, locale: str | None = "en") -> None:
    """Fresh app start, signed in as `user_id` (or signed out when None)."""
    strings = {"app_locale": locale} if locale else {}
    if user_id:
        r = demo_login(user_id)
        strings["auth_token"] = r["accessToken"]
        strings["auth_user"] = json.dumps(r["user"])
        if society:
            strings["current_society_id"] = SOCIETY
    for perm in ("ACCESS_FINE_LOCATION", "ACCESS_COARSE_LOCATION"):  # never the real location
        d.shell(f"pm revoke {d.PACKAGE} android.permission.{perm}", check=False)
    bools = {"language_prompt_seen": language_prompt_seen, **(extra_bools or {})}
    d.write_prefs(strings=strings, bools=bools)
    d.launch()
    time.sleep(4)
    if wait_for:
        wait_for_screen(wait_for)
    time.sleep(1.5)
    dismiss_system_dialogs()


def tab(name: str) -> None:
    d.tap(regex=rf"^{name}(\n|$)")


def open_drawer() -> None:
    d.tap(desc="Open navigation menu")


def drawer_item(name: str) -> None:
    open_drawer()
    time.sleep(1.0)
    d.tap(text=name)


def tap_back_arrow() -> None:
    d.tap(desc="Back")


def push_gallery() -> None:
    """Puts a few demo photos and a short clip into the emulator's gallery so the
    system photo picker has something to choose from."""
    here = os.path.dirname(os.path.abspath(__file__))
    d.shell("mkdir -p /sdcard/Pictures/NIKAT /sdcard/Movies", check=False)
    for k in ("diwali", "coffee", "plants", "puppy", "rangoli", "bicycle", "cake", "sunrise"):
        d.adb("push", os.path.join(here, "media", "img", f"{k}.jpg"), f"/sdcard/Pictures/NIKAT/{k}.jpg")
    d.adb("push", os.path.join(here, "media", "reels", "diya.mp4"), "/sdcard/Movies/diwali_lane.mp4")
    d.shell("content call --method scan_volume --uri content://media --arg external_primary", check=False)


def pick_first_photos(count: int = 1) -> None:
    """In the Android photo picker: select `count` photos, then confirm."""
    d.find(regex=r"Photo taken|Photos|Albums", timeout=15)
    time.sleep(1.0)
    photos = d.find_all(regex=r"^Photo taken")
    for node in photos[:count]:
        d.tap_xy(*node.center)
        time.sleep(0.6)
    if count > 1 or d.exists(regex=r"^(Add|Done)", timeout=1):
        d.tap(regex=r"^(Add|Done)")
