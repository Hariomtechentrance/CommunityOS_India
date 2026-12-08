"""Chapter scripts for the NIKAT how-to guide.

Each chapter is a Video: a setup that puts the app in the right state
(off-camera), then Steps - a line of narration plus the taps that go with it.
"""

from __future__ import annotations

import time

import driver as d
from common import (RAHUL, demo_login, dismiss_system_dialogs, drawer_item, launch_as, open_drawer,
                    pick_first_photos, push_gallery, sql, tab, tap_back_arrow)
from studio import Cut, S, Video

w = d.wait


def tap(**kw):
    return lambda: d.tap(**kw)


def typ(text):
    return lambda: d.type_text(text)


def pause(s):
    return lambda: time.sleep(s)


def scroll(direction="down", amount=0.45):
    return lambda: d.scroll(direction, amount)


def back():
    return lambda: d.back()


def hide_kb():
    return lambda: d.hide_keyboard()


def scroll_to(**kw):
    return lambda: d.scroll_to(**kw)


# ---------------------------------------------------------------------------------------
# 1. Getting started
# ---------------------------------------------------------------------------------------

def _reset_newbie():
    sql("update \"User\" set name=null, area=null, city=null, state=null, pincode=null, "
        "\"addressLine\"=null, latitude=null, longitude=null where id='tut_newbie'")


def _setup_getting_started():
    _reset_newbie()
    d.shell("pm clear com.communityos.app", check=False)
    d.shell("pm grant com.communityos.app android.permission.ACCESS_FINE_LOCATION", check=False)
    d.shell("pm grant com.communityos.app android.permission.ACCESS_COARSE_LOCATION", check=False)
    d.shell("pm grant com.communityos.app android.permission.POST_NOTIFICATIONS", check=False)
    launch_as(None, wait_for="Login", language_prompt_seen=True)


def _as_newbie():
    launch_as("tut_newbie", wait_for="Complete your profile", language_prompt_seen=False, locale=None)


getting_started = Video(
    id="01_getting_started", number=1, title="Getting Started",
    summary="Browse as a guest, sign in, and set up your neighbourhood",
    intro="Welcome to NIKAT, the app that connects you with your neighbourhood. "
          "In this first chapter, you'll see how to browse without an account, sign in, "
          "and set up your profile so NIKAT can show you what's happening near you.",
    setup=_setup_getting_started,
    teardown=_reset_newbie,
    steps=[
        S("When you open NIKAT for the first time, you land straight on posts from around you. "
          "You can scroll and read them without signing in.",
          scroll("down", 0.5), pause(1.2), scroll("up", 0.5)),
        S("To post, chat, or set up your profile, you'll need a free account. Tap Login at the top right.",
          tap(text="Login")),
        S("The quickest way in is Continue with Google — one tap, using the Google account already on your phone.",
          pause(0.3)),
        S("Prefer your mobile number? Tap Use phone number instead.",
          tap(text="Use phone number instead")),
        S("Type your number with the country code, then tap Send OTP. "
          "You'll get a six-digit code by SMS — enter it on the next screen and you're signed in.",
          tap(regex=r"Phone number"), pause(0.6), typ("+919876543210"), hide_kb()),
        Cut(_as_newbie),
        S("The first time you sign in, NIKAT asks a few details, just once. Start with your name.",
          tap(regex=r"^Your name"), pause(0.5), typ("Neha Sharma"), hide_kb()),
        S("Now tap Use my current location. NIKAT fills in your address, city, pincode and locality for you.",
          scroll_to(regex=r"Use my current location"), tap(regex=r"Use my current location"), pause(4)),
        S("Check the details — you can edit any field. Your locality decides which neighbourhood feed you see.",
          scroll("down", 0.3), pause(1.0)),
        S("Tap Continue to finish.", scroll_to(text="Continue"), tap(text="Continue"), pause(3)),
        S("NIKAT speaks more than twenty Indian languages. Pick the one you're most comfortable with — "
          "you can change it any time from the menu.",
          pause(1.0), scroll("down", 0.3), pause(1.0), scroll("up", 0.3)),
        S("We'll continue in English.", tap(text="English"), pause(2.5)),
        S("And you're in! This is your home feed, showing everything happening in your neighbourhood. "
          "The next chapters walk through each part of the app.",
          pause(1.0), scroll("down", 0.35), pause(1.0)),
    ],
)


VIDEOS = [
    getting_started,
]
