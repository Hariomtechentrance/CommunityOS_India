"""Hindi chapter scripts for the NIKAT "how to use the app" guide.

The app stays in English on screen; the narration (and the captions) are in
Hindi and name buttons the way they appear, e.g. "Login पर टैप कीजिए".
Setups reuse the English chapters' helpers (videos.py / common.py).
"""

from __future__ import annotations

import time

import os
import subprocess

import driver as d
from common import RAHUL, launch_as, open_drawer, pick_first_photos, push_gallery, sql, tab, wait_for_screen
from studio import Cut, S, Video
from videos import _as_newbie, _reset_newbie, back, hide_kb, pause, scroll, scroll_to, tap, typ

def snap():
    """Capture the screen as it is now (screenshot mode only)."""
    def run():
        import shots
        shots.snap()
    return run


def mark(**kw):
    """Highlight a button without tapping it (screenshot mode only)."""
    def run():
        import shots
        shots.mark(**kw)
    return run


def back_unless(**kw):
    """Back, unless the screen showing `kw` is already there (e.g. a story that closed itself)."""
    return lambda: None if d.exists(timeout=3, **kw) else d.back()


def act(fn, *a, **kw):
    return lambda: fn(*a, **kw)


def clear_field(chars: int = 40):
    def run():
        d.shell("input keyevent KEYCODE_MOVE_END")
        d.shell("input keyevent " + " ".join(["KEYCODE_DEL"] * chars))
    return run


E2E_CHECK = os.path.expanduser("~/Library/Caches/nikat-tutorials/e2e_check")


def reply_from(user: str, text: str):
    """The other person answers (an encrypted message sent by a second 'phone')."""
    return lambda: subprocess.run([E2E_CHECK, "--as", user, "--with", RAHUL, "--send", text],
                                  capture_output=True, timeout=120)


def _as_rahul(society: bool = False):
    def run():
        sql(f"update \"User\" set phone='+91-demo-{RAHUL}' where id='{RAHUL}'")  # see _rahul_phone
        # The New post screen asks for the microphone (voice notes) the first time;
        # granting it up front keeps that prompt out of the video. (Test app only.)
        d.shell(f"pm grant {d.PACKAGE} android.permission.RECORD_AUDIO", check=False)
        launch_as(RAHUL, society=society)
    return run


def _guest_intro():
    """The signed-out feed either asks for location ("Allow") or already shows
    nearby posts (when the app remembers an area); the narration fits both."""
    import shots

    if d.exists(text="Allow", timeout=3):
        shots.mark(text="Allow")
    else:
        d.scroll("down", 0.5)
        time.sleep(1.2)
        d.scroll("up", 0.5)


def _setup_getting_started():
    """Fresh install state, signed out. No location permission (see common.launch_as)."""
    _reset_newbie()
    d.shell(f"pm clear {d.PACKAGE}", check=False)
    d.shell(f"pm grant {d.PACKAGE} android.permission.POST_NOTIFICATIONS", check=False)
    launch_as(None, wait_for="Login", language_prompt_seen=True)


# ---------------------------------------------------------------------------------------
# 1. शुरुआत
# ---------------------------------------------------------------------------------------

getting_started = Video(
    id="01_shuruaat", number=1, title="शुरुआत",
    summary="बिना अकाउंट के ऐप देखें, लॉगिन करें और अपना इलाका सेट करें",
    intro="नमस्ते! NIKAT में आपका स्वागत है। यह ऐप आपको आपके आस-पड़ोस से जोड़ता है। "
          "इस वीडियो में हम NIKAT का हर फ़ीचर एक-एक करके देखेंगे। "
          "पहले हिस्से में देखते हैं कि बिना अकाउंट के ऐप कैसे देखें, लॉगिन कैसे करें, "
          "और अपनी प्रोफ़ाइल कैसे सेट करें।",
    outro="शुरुआत हो गई! अब देखते हैं कि होम फ़ीड में आपके लिए क्या-क्या है।",
    setup=_setup_getting_started,
    teardown=_reset_newbie,
    steps=[
        S("NIKAT को आप लॉगिन किए बिना भी देख सकते हैं। "
          "लोकेशन की इजाज़त देते ही आपको अपने आस-पास की पोस्ट दिखने लगती हैं।",
          act(_guest_intro)),
        S("पोस्ट करने, चैट करने या प्रोफ़ाइल बनाने के लिए एक मुफ़्त अकाउंट चाहिए। "
          "ऊपर दाईं ओर Login पर टैप कीजिए।",
          tap(text="Login")),
        S("सबसे आसान तरीका है Continue with Google। "
          "आपके फ़ोन में जो Google अकाउंट है, उससे बस एक टैप में लॉगिन हो जाता है।",
          pause(0.3)),
        S("मोबाइल नंबर से लॉगिन करना है? तो Use phone number instead पर टैप कीजिए।",
          tap(text="Use phone number instead")),
        S("प्लस इक्यानवे पहले से लिखा होता है। बस अपना दस अंकों का मोबाइल नंबर डालिए और Send OTP दबाइए। "
          "SMS पर छह अंकों का कोड आएगा। उसे अगली स्क्रीन पर डालते ही आप लॉगिन हो जाएंगे।",
          tap(regex=r"^\+91"), pause(0.6), typ("9876543210"), hide_kb()),
        Cut(_as_newbie),
        S("पहली बार लॉगिन करने पर NIKAT आपसे कुछ जानकारी सिर्फ़ एक बार मांगता है। "
          "सबसे पहले अपना नाम लिखिए।",
          tap(cls="EditText", index=0), pause(0.5), typ("Neha Sharma"), hide_kb()),
        S("अब अपना शहर, राज्य, पिनकोड और इलाका भरिए। "
          "Use my current location दबाने पर NIKAT यह सब अपने आप भर देता है।",
          tap(cls="EditText", index=2), clear_field(30), typ("Bengaluru"),
          tap(cls="EditText", index=3), clear_field(30), typ("Karnataka"),
          tap(cls="EditText", index=4), clear_field(30), typ("560068"),
          tap(cls="EditText", index=5), clear_field(40), typ("Bommanahalli"), hide_kb(),
          mark(regex=r"Use my current location")),
        S("जानकारी एक बार जांच लीजिए, आप कोई भी चीज़ बदल सकते हैं। "
          "आपका इलाका ही तय करता है कि आपको किस मोहल्ले की फ़ीड दिखेगी।",
          scroll("down", 0.3), pause(1.0)),
        S("पूरा करने के लिए Continue पर टैप कीजिए।",
          scroll_to(text="Continue"), tap(text="Continue"), pause(3)),
        S("NIKAT हिंदी समेत सभी बाईस भारतीय भाषाओं और English में चलता है। "
          "अपनी पसंद की भाषा चुनिए। इसे आप कभी भी मेनू से बदल सकते हैं।",
          pause(1.0), scroll("down", 0.3), pause(1.0), scroll("up", 0.3)),
        S("इस वीडियो में हम English स्क्रीन के साथ आगे बढ़ेंगे।",
          tap(text="English"), pause(2.5)),
        S("और आप तैयार हैं! यह है आपकी होम फ़ीड, जहां आपके मोहल्ले की हर हलचल दिखती है। "
          "आगे के हिस्सों में हम ऐप का हर फ़ीचर देखेंगे।",
          pause(1.0), scroll("down", 0.35), pause(1.0)),
    ],
)


# ---------------------------------------------------------------------------------------
# 2. होम फ़ीड
# ---------------------------------------------------------------------------------------

home_feed = Video(
    id="02_home_feed", number=2, title="होम फ़ीड",
    summary="मोहल्ले की पोस्ट, स्टोरीज़, सर्च और फ़िल्टर",
    intro="इस हिस्से में देखेंगे होम फ़ीड। यहीं पर आपके मोहल्ले की हर पोस्ट, स्टोरी और खबर आती है।",
    outro="होम फ़ीड पूरी हुई। अब देखते हैं कि खुद पोस्ट और स्टोरी कैसे डालें।",
    setup=_as_rahul(),
    steps=[
        S("लॉगिन के बाद होम फ़ीड ऐसी दिखती है। सबसे ऊपर आपका इलाका है, और उसके नीचे पड़ोसियों की स्टोरीज़।",
          pause(1.0)),
        S("किसी की स्टोरी देखने के लिए उसकी फ़ोटो पर टैप कीजिए। अगली स्टोरी के लिए स्क्रीन पर टैप करते जाइए।",
          tap(text="Priya Nair"), pause(1.0), snap(), back_unless(text="Latest")),
        S("Latest में सबसे नई पोस्ट सबसे ऊपर आती हैं। For You में वो पोस्ट आती हैं जो आपकी पसंद से मेल खाती हैं।",
          tap(text="For You"), pause(2.0), snap(), tap(text="Latest")),
        S("इन बटनों से पोस्ट को उनकी किस्म के हिसाब से छांटिए, जैसे सिर्फ़ दुकानों के ऑफ़र।",
          tap(text="Shop"), pause(2.0), snap(), tap(text="All")),
        S("हर पोस्ट के नीचे चार बटन हैं। Interested से पोस्ट करने वाले को पता चलता है कि आप भी शामिल हैं। "
          "Comment से सवाल पूछिए, Share से दोस्तों को भेजिए, और Save से बाद के लिए रख लीजिए।",
          scroll("down", 0.3), mark(regex=r"^Interested"), mark(text="Comment"), mark(text="Share"),
          mark(text="Save")),
        S("पूरी पोस्ट खोलने के लिए उस पर टैप कीजिए।",
          tap(contains="Diwali get-together")),
        S("यहां पूरी जानकारी है। ऊपर Translate दबाकर पोस्ट को अपनी भाषा में पढ़ सकते हैं।",
          mark(desc="Translate")),
        S("नीचे देखिए कि कौन-कौन शामिल है, और कमेंट्स पढ़िए। पोस्ट करने वाले को सीधे मैसेज भी कर सकते हैं।",
          scroll("down", 0.45)),
        S("कमेंट करने के लिए Add a comment में लिखिए और भेजने का बटन दबाइए।",
          tap(cls="EditText"), typ("Count me in, see you there!"),
          hide_kb()),
        S("होम पर ऊपर दिए सर्च बॉक्स से पोस्ट, दुकानें और लोग खोजिए।",
          back(), tap(cls="EditText", index=0), typ("coffee"), hide_kb(), pause(1.5)),
        S("और मैप वाले बटन से अपने आस-पास की हलचल नक्शे पर देखिए।",
          tap(desc="View on map"), pause(4.0)),
    ],
)


# ---------------------------------------------------------------------------------------
# 3. पोस्ट और स्टोरी
# ---------------------------------------------------------------------------------------

POST_TITLE = "Water supply off tomorrow, 10 AM to 2 PM"


def _setup_posting():
    # The photo picker is never opened on a real phone: it would show the owner's photos.
    if d.SERIAL.startswith("emulator-"):
        push_gallery()
    _as_rahul()()


def _cleanup_posting():
    sql(f"delete from \"AreaPost\" where \"userId\"='{RAHUL}' and title='{POST_TITLE}'")
    sql(f"delete from \"Story\" where \"userId\"='{RAHUL}' and \"createdAt\" > now() - interval '3 hours'")


posting = Video(
    id="03_posting", number=3, title="पोस्ट और स्टोरी डालें",
    summary="पोस्ट की किस्म चुनें, किसे दिखे तय करें, फ़ोटो जोड़ें",
    intro="अब देखते हैं कि अपने मोहल्ले के साथ कुछ शेयर कैसे करें, पोस्ट के रूप में या चौबीस घंटे वाली स्टोरी के रूप में।",
    outro="पोस्ट और स्टोरी डालना बस इतना ही आसान है। अगले हिस्से में देखेंगे Reels।",
    setup=_setup_posting,
    teardown=_cleanup_posting,
    steps=[
        S("कुछ शेयर करना है? नीचे दाईं ओर New post पर टैप कीजिए।",
          tap(text="New post")),
        S("सबसे पहले चुनिए कि पोस्ट किस बारे में है: दुकान का ऑफ़र, खेल के साथी, मदद की ज़रूरत, कोई इवेंट, "
          "सुरक्षा की चेतावनी, लोकल सर्विस, या इलाके की कोई खबर।",
          mark(text="Shop"), mark(text="Help Request"), mark(text="Safety Alert"), tap(text="Area Update")),
        S("अब टाइटल और पूरी बात लिखिए।",
          tap(cls="EditText", index=0), typ(POST_TITLE), hide_kb(),
          tap(cls="EditText", index=1), typ("Pipeline work on 5th Cross. Please store water tonight."), hide_kb()),
        S("Visible to से तय कीजिए कि पोस्ट कौन देखेगा: आस-पास के लोग, सिर्फ़ आपका पिनकोड, या पूरा भारत।",
          scroll_to(text="All over India"), mark(text="Nearby"), mark(text="My pincode only"),
          mark(text="All over India")),
        S("चाहें तो फ़ोटो या वीडियो भी जोड़िए।",
          scroll_to(text="Add photos"), mark(text="Add photos"), mark(text="Add video")),
        S("सब तैयार होने पर Post दबाइए। आपकी पोस्ट तुरंत आपके पड़ोसियों तक पहुंच जाती है।",
          scroll_to(text="Post"), tap(text="Post"), pause(4.0)),
        S("स्टोरी चौबीस घंटे बाद अपने आप हट जाती है। अपनी स्टोरी डालने के लिए सबसे ऊपर Your story पर टैप कीजिए।",
          scroll("up", 0.6), tap(text="Your story")),
        S("फ़ोटो या वीडियो चुनिए। उस पर स्टिकर लगाइए या वॉइस नोट जोड़िए, और फिर Share दबाइए।",
          mark(text="Photo"), mark(text="Video"), mark(regex=r"^Share$")),
        S("और अगर आपके मोहल्ले में कुछ खास हो रहा है, तो नारंगी कैमरा बटन से Go live करके सबको लाइव दिखाइए।",
          back_unless(desc="Go live"), back_unless(desc="Go live"), mark(desc="Go live")),
    ],
)


# ---------------------------------------------------------------------------------------
# 4. रील्स
# ---------------------------------------------------------------------------------------

reels = Video(
    id="04_reels", number=4, title="रील्स",
    summary="इलाके के छोटे वीडियो देखें, लाइक करें और अपनी रील डालें",
    intro="अब बारी है Reels की। यहां आपके इलाके के लोगों के छोटे-छोटे वीडियो चलते हैं।",
    outro="रील्स बस इतनी ही। अब देखते हैं चैट और कॉल।",
    setup=_as_rahul(),
    steps=[
        S("नीचे Reels टैब पर टैप कीजिए। रील अपने आप चलने लगती है।",
          act(tab, "Reels"), pause(4.0)),
        S("अगली रील देखने के लिए ऊपर की ओर स्वाइप कीजिए।",
          scroll("down", 0.7), pause(4.0)),
        S("दाईं ओर के बटनों से रील को लाइक कीजिए, कमेंट पढ़िए-लिखिए, या शेयर कीजिए।",
          pause(1.0)),
        S("किसी दूसरे टैब पर जाते ही, या ऐप बंद करते ही, रील अपने आप रुक जाती है। इससे बैटरी और डेटा दोनों बचते हैं।",
          act(tab, "Home"), pause(1.5)),
        S("अपनी रील डालने के लिए Reels में ऊपर New reel पर टैप कीजिए, गैलरी से वीडियो चुनिए और पोस्ट कर दीजिए।",
          act(tab, "Reels"), pause(2.0), tap(desc="New reel"), pause(2.0), snap(), back()),
    ],
)


# ---------------------------------------------------------------------------------------
# 5. चैट और कॉल
# ---------------------------------------------------------------------------------------

def _setup_chat():
    # Messages from earlier takes would pile up in the thread; start from the seeded ones.
    sql(f"delete from \"Message\" where \"createdAt\" > now() - interval '6 hours' and "
        f"((\"senderId\"='{RAHUL}' and \"receiverId\"='tut_priya') or "
        f"(\"senderId\"='tut_priya' and \"receiverId\"='{RAHUL}'))")
    _as_rahul()()


chat = Video(
    id="05_chat", number=5, title="चैट और कॉल",
    summary="एंड-टू-एंड एन्क्रिप्टेड चैट, सिक्योरिटी कोड, कॉल और नए लोग",
    intro="इस हिस्से में देखेंगे चैट और कॉल। NIKAT की चैट पूरी तरह सुरक्षित है, और आपका फ़ोन नंबर किसी को नहीं दिखता।",
    outro="तो यह थी चैट। अब चलते हैं Explore की ओर।",
    setup=_setup_chat,
    steps=[
        S("नीचे Chats टैब में आपकी सारी बातचीत है।",
          act(tab, "Chats")),
        S("किसी भी चैट को खोलने के लिए उस पर टैप कीजिए।",
          tap(text="Priya Nair")),
        S("ऊपर लिखा है कि मैसेज end-to-end encrypted हैं। यानी इन्हें सिर्फ़ आप और प्रिया पढ़ सकते हैं, NIKAT भी नहीं।",
          mark(contains="end-to-end encrypted")),
        S("मैसेज लिखिए और भेजने का बटन दबाइए।",
          tap(cls="EditText"), typ("Hi Priya! Are you coming to the Diwali get-together?"), hide_kb(),
          tap(desc="Send"), pause(1.5)),
        S("जवाब आते ही चैट में अपने आप दिख जाता है।",
          reply_from("tut_priya", "Yes! I will bring sweets for everyone."), pause(4.0)),
        S("ताले वाला बटन दबाकर सिक्योरिटी कोड देखिए। प्रिया के फ़ोन पर भी यही कोड दिखना चाहिए। "
          "अगर दोनों कोड मिलते हैं, तो आपकी बातचीत पूरी तरह सुरक्षित है।",
          tap(desc="Verify encryption"), pause(2.0), snap(), back()),
        S("किसी से बात करनी हो तो उसकी प्रोफ़ाइल से मैसेज या कॉल कीजिए। कॉल ऐप के अंदर होती है, इसलिए किसी को आपका नंबर नहीं दिखता।",
          hide_kb(), back_unless(regex=r"Tab 5 of 5"), back_unless(regex=r"Tab 5 of 5"), act(tab, "Profile"),
          scroll_to(text="Priya Nair"), mark(desc="Call Priya Nair (no number shared)")),
        S("नए लोगों को ढूंढना है? होम पर Find people से नाम या यूज़रनेम से खोजिए।",
          act(tab, "Home"), tap(desc="Find people"), pause(1.0), typ("priya"), hide_kb(), pause(2.0)),
        S("और मेनू में Niikat Connect आपको आस-पास के ऐसे लोगों से मिलाता है, जिनकी पसंद आपसे मिलती है।",
          back(), act(open_drawer), pause(1.0), tap(text="Niikat Connect"), pause(2.0)),
    ],
)


# ---------------------------------------------------------------------------------------
# 6. एक्सप्लोर, इवेंट्स और गोल कम्युनिटीज़
# ---------------------------------------------------------------------------------------

explore = Video(
    id="06_explore", number=6, title="एक्सप्लोर और गोल्स",
    summary="आस-पास की दुकानें, इवेंट्स और साथ मिलकर लक्ष्य पूरे करना",
    intro="अब देखते हैं Explore, आस-पास के इवेंट्स, और Goal communities, जहां पड़ोसी साथ मिलकर कोई लक्ष्य पूरा करते हैं।",
    outro="एक्सप्लोर और गोल्स पूरे हुए। अगले हिस्से में चलते हैं आपकी सोसाइटी में।",
    setup=_as_rahul(),
    steps=[
        S("Explore टैब में आपके इलाके की नई दुकानें और बिज़नेस दिखते हैं।",
          act(tab, "Explore"), pause(1.5)),
        S("ऊपर कैटेगरी चुनकर छांटिए, जैसे कैफ़े, दुकानें, दवाखाने या सैलून।",
          mark(text="Cafes"), mark(text="Stores"), mark(text="Medical")),
        S("किसी दुकान पर View Details दबाकर उसका ऑफ़र, खुलने का समय और पता देखिए।",
          tap(text="View Details"), pause(2.0)),
        S("मेनू में Events around you खोलकर देखिए कि आस-पास कौन-से इवेंट हो रहे हैं।",
          back(), act(tab, "Home"), act(open_drawer), pause(1.0), tap(text="Events around you"), pause(4.0)),
        S("Goal communities में आप पड़ोसियों के साथ मिलकर कोई लक्ष्य पूरा कर सकते हैं, जैसे तीस दिन सुबह की सैर।",
          back(), act(open_drawer), pause(1.0), tap(text="Goal communities"), pause(1.5)),
        S("किसी ग्रुप को खोलिए, Join कीजिए, और रोज़ Check in करके अपनी स्ट्रीक बढ़ाइए। लीडरबोर्ड पर सबकी प्रगति दिखती है।",
          tap(contains="30-day morning walk"), pause(2.0), scroll("down", 0.35)),
        S("और Start a goal से अपना खुद का ग्रुप भी शुरू कर सकते हैं।",
          back(), mark(text="Start a goal")),
    ],
)


# ---------------------------------------------------------------------------------------
# 7. मेरी सोसाइटी
# ---------------------------------------------------------------------------------------

society = Video(
    id="07_society", number=7, title="मेरी सोसाइटी",
    summary="कम्युनिटी, मार्केटप्लेस, नोटिस, शिकायतें और सदस्य",
    intro="अगर आप किसी हाउसिंग सोसाइटी या अपार्टमेंट में रहते हैं, तो NIKAT पर उसका अपना अलग हिस्सा है। चलिए देखते हैं।",
    outro="तो यह थी आपकी सोसाइटी। अब देखते हैं नौकरियां और बिज़नेस।",
    setup=_as_rahul(society=True),
    steps=[
        S("मेनू खोलिए और My society पर टैप कीजिए। अगर आपने अभी तक कोई सोसाइटी जॉइन नहीं की है, तो यहीं से उसे ढूंढकर जॉइन कर सकते हैं।",
          act(open_drawer), pause(1.0), tap(text="My society")),
        S("यहां आपकी सोसाइटी की हर चीज़ एक जगह है: कम्युनिटी, मार्केटप्लेस, नोटिस, शिकायतें और सदस्य।",
          pause(1.0)),
        S("Community में सोसाइटी के लोगों की पोस्ट, पोल और इवेंट्स होते हैं।",
          tap(text="Community"), pause(2.0)),
        S("Polls में सोसाइटी के फ़ैसलों पर अपना वोट दीजिए, और Events में आने वाले कार्यक्रम देखिए।",
          tap(text="Polls"), pause(2.0), snap(), tap(text="Events"), pause(2.0)),
        S("Marketplace में पड़ोसी अपना सामान बेचते हैं, किराए पर देते हैं, या मुफ़्त में दे देते हैं।",
          back(), tap(text="Marketplace"), pause(2.0)),
        S("किसी चीज़ पर टैप करके पूरी जानकारी देखिए, और बेचने वाले को ऐप से ही मैसेज या कॉल कीजिए। आपका नंबर किसी को नहीं दिखता।",
          tap(contains="Kids bicycle"), pause(2.0)),
        S("Notices में कमेटी के ज़रूरी ऐलान आते हैं, जैसे लिफ़्ट की मरम्मत या मेंटेनेंस की आखिरी तारीख।",
          back(), back(), tap(text="Notices"), pause(2.0)),
        S("Complaints में पानी, बिजली या सफ़ाई जैसी शिकायत दर्ज कीजिए, और देखिए कि उस पर क्या कार्रवाई हुई।",
          back(), tap(text="Complaints"), pause(2.0)),
        S("और अगर आप कमेटी में हैं, तो Manage members से नए सदस्यों की रिक्वेस्ट मंज़ूर कर सकते हैं।",
          back(), tap(text="Manage members"), pause(2.0)),
    ],
)


# ---------------------------------------------------------------------------------------
# 8. नौकरियां और बिज़नेस
# ---------------------------------------------------------------------------------------

def _cleanup_jobs():
    sql(f"delete from \"JobApplication\" where \"applicantId\"='{RAHUL}' and \"createdAt\" > now() - interval '3 hours'")


work = Video(
    id="08_jobs_business", number=8, title="नौकरियां और बिज़नेस",
    summary="पास की नौकरियां, आवेदन, और अपने बिज़नेस का स्टोरफ़्रंट",
    intro="इस हिस्से में देखेंगे कि NIKAT पर पास में नौकरी कैसे ढूंढें, और दुकानदार अपना बिज़नेस कैसे चलाएं।",
    outro="नौकरियां और बिज़नेस पूरे हुए। आखिरी हिस्से में देखेंगे सुरक्षा, प्रोफ़ाइल और सेटिंग्स।",
    setup=_as_rahul(),
    teardown=_cleanup_jobs,
    steps=[
        S("मेनू में Jobs खोलिए। यहां आपके इलाके की नौकरियां हैं।",
          act(open_drawer), pause(1.0), tap(text="Jobs"), pause(1.5)),
        S("ऊपर से छांटिए: फ़ुल-टाइम, पार्ट-टाइम, इंटर्नशिप या फ़्रीलांस।",
          tap(text="Part-time"), pause(2.0), snap(), tap(text="All")),
        S("किसी नौकरी पर टैप करके तनख्वाह और पूरी जानकारी देखिए।",
          tap(contains="Barista"), pause(2.0)),
        S("पसंद आए तो Apply दबाइए, चाहें तो छोटा-सा मैसेज लिखिए, और भेज दीजिए।",
          tap(regex=r"^Apply"), pause(1.5), tap(cls="EditText"), typ("I have 2 years of cafe experience."),
          tap(text="Apply")),  # no hide_kb here: its Escape key would close the dialog
        S("आपके सारे आवेदन ऊपर My applications में दिखते हैं। और अगर आपको किसी को काम पर रखना है, तो Post a job दबाइए।",
          back(), mark(desc="My applications"), mark(text="Post a job")),
        Cut(lambda: launch_as("ss_cafe")),
        S("अब दुकानदार की नज़र से देखते हैं। मेनू में Niikat Business खोलिए।",
          act(open_drawer), pause(1.0), tap(text="Niikat Business"), pause(1.5)),
        S("यहां आपका मुफ़्त बिज़नेस प्रोफ़ाइल है। Catalog में अपने सामान और सेवाएं दाम के साथ डालिए।",
          tap(text="Catalog"), pause(2.0)),
        S("Broadcasts से अपने ग्राहकों को ऑफ़र भेजिए, और Analytics में देखिए कि कितने लोगों ने आपकी दुकान देखी।",
          back(), mark(text="Broadcasts"), tap(text="Analytics"), pause(2.0)),
        S("View public storefront से देखिए कि ग्राहकों को आपकी दुकान कैसी दिखती है।",
          back(), tap(text="View public storefront"), pause(2.5)),
    ],
)


# ---------------------------------------------------------------------------------------
# 9. सुरक्षा, प्रोफ़ाइल और सेटिंग्स
# ---------------------------------------------------------------------------------------

def _rahul_phone(nice: bool) -> None:
    # Demo login only works for "+91-demo-..." numbers, so a realistic number is
    # swapped in after signing in (Settings shows it) and swapped back after.
    phone = "+919876500021" if nice else f"+91-demo-{RAHUL}"
    sql(f"update \"User\" set phone='{phone}' where id='{RAHUL}'")


def _setup_settings():
    _rahul_phone(False)
    launch_as(RAHUL)
    _rahul_phone(True)
    d.stop_app()  # restart (same sign-in) so the app reloads the profile
    d.launch()
    wait_for_screen("Home")
    time.sleep(2)


settings = Video(
    id="09_safety_settings", number=9, title="सुरक्षा, प्रोफ़ाइल और सेटिंग्स",
    summary="इमरजेंसी SOS, यूज़रनेम, प्राइवेसी और सेटिंग्स",
    intro="आखिरी हिस्से में देखेंगे इमरजेंसी SOS, आपकी प्रोफ़ाइल, यूज़रनेम, और प्राइवेसी की सेटिंग्स।",
    outro="बस! अब आप NIKAT का हर फ़ीचर जानते हैं। अपने पड़ोसियों से जुड़िए, एक-दूसरे की मदद कीजिए, "
          "और अपने मोहल्ले को और बेहतर बनाइए। धन्यवाद!",
    setup=_setup_settings,
    teardown=lambda: _rahul_phone(False),
    steps=[
        S("मुसीबत के वक्त होम पर लाल SOS बटन दबाइए।",
          tap(desc="Emergency SOS"), pause(1.5)),
        S("इमरजेंसी की किस्म चुनिए, चाहें तो जानकारी लिखिए, और SEND EMERGENCY ALERT दबाइए। "
          "आपके पिनकोड के सभी लोगों को तुरंत सायरन के साथ अलर्ट मिलेगा। इसे सिर्फ़ असली इमरजेंसी में ही इस्तेमाल करें।",
          scroll_to(text="SEND EMERGENCY ALERT"), mark(text="SEND EMERGENCY ALERT"), back()),
        S("Profile टैब में आपकी प्रोफ़ाइल है: नाम, यूज़रनेम, भरोसे का स्कोर, बैज, स्किल्स और आपके पड़ोसी।",
          act(tab, "Profile"), pause(1.5)),
        S("अपना यूज़रनेम बदलने के लिए पेंसिल वाला बटन दबाइए।",
          tap(desc="Change username")),
        S("नया नाम लिखिए। NIKAT तुरंत बताता है कि नाम खाली है या नहीं, और अगर कोई और ले चुका हो, तो मिलते-जुलते नाम सुझाता है।",
          clear_field(), typ("priya.nair"), hide_kb(), pause(3.0)),
        S("यूज़रनेम में अंग्रेज़ी अक्षर, नंबर, अंडरस्कोर और डॉट चल सकते हैं। इसे चौदह दिन में एक बार बदला जा सकता है।",
          clear_field(), typ("rahul.bengaluru"), hide_kb(), pause(3.0)),
        S("अब Settings खोलते हैं।",
          back(), tap(desc="Settings")),
        S("यहां से भाषा, लोकेशन और प्रोफ़ाइल बदलिए। Privacy & safety में ब्लॉक और म्यूट किए गए लोग हैं।",
          mark(text="Language"), mark(text="Blocked accounts")),
        S("यहां तय कीजिए कि अनजान लोग आपको मैसेज कर सकें या नहीं। ब्लॉक किया हुआ व्यक्ति आपसे कभी संपर्क नहीं कर सकता।",
          mark(text="Allow messages from anyone")),
        S("Data saver चालू करने पर रील्स अपने आप नहीं चलतीं, जिससे मोबाइल डेटा बचता है।",
          scroll_to(text="Data saver"), mark(text="Data saver")),
        S("और सबसे नीचे से लॉग आउट कीजिए, या चाहें तो अपना अकाउंट हमेशा के लिए डिलीट कीजिए।",
          scroll("down", 0.8), scroll("down", 0.8), pause(1.0)),
    ],
)


VIDEOS = [
    getting_started,
    home_feed,
    posting,
    reels,
    chat,
    explore,
    society,
    work,
    settings,
]
