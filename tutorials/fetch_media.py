"""Downloads public-domain / CC0 photos (via the Openverse API) used as demo
content in the tutorial recordings, and normalises them to JPEGs.

Usage: python3 fetch_media.py            # fetch anything missing
       python3 fetch_media.py --sheet    # also build a contact sheet to review
"""

import json
import os
import subprocess
import sys
import urllib.parse
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "media", "img")
UA = {"User-Agent": "tutorial-media-fetch/1.0"}

# key -> (search query, result index to use)
WANTED = {
    "water": ("water tap bucket", 0),
    "idli": ("idli sambar", 0),
    "labrador": ("brown labrador dog", 0),
    "yoga": ("yoga mat", 0),
    "cricket": ("cricket bat ball", 0),
    "vegetables": ("fresh vegetables", 0),
    "coffee": ("south indian filter coffee", 0),
    "pharmacy": ("medicine tablets", 0),
    "salon": ("haircut scissors", 0),
    "tailor": ("sewing machine", 0),
    "pothole": ("pothole road", 0),
    "streetlight": ("street light night", 0),
    "badminton": ("badminton racket shuttlecock", 0),
    "diwali": ("diwali diya lamps", 0),
    "bicycle": ("bicycle parked", 0),
    "studytable": ("desk chair", 0),
    "books": ("stack of books", 0),
    "fridge": ("refrigerator kitchen", 0),
    "sofa": ("sofa living room", 0),
    "sunrise": ("sunrise city", 0),
    "chai": ("tea glass", 0),
    "plants": ("potted plants", 0),
    "puppy": ("puppy", 0),
    "rangoli": ("rangoli", 0),
    "streetfood": ("indian street food", 0),
    "rain": ("rain umbrella", 0),
    "temple": ("temple india", 0),
    "running": ("jogging", 0),
    "cafe": ("coffee shop counter", 0),
    "samosa": ("samosa", 0),
    "sandwich": ("sandwich plate", 0),
    "cake": ("chocolate cake", 0),
    "garden": ("terrace garden vegetables", 0),
    "delivery": ("delivery scooter", 0),
    "park": ("park bench", 0),
    "cleanup": ("tree planting", 0),
    "football": ("kids football", 0),
    "dosa": ("masala dosa", 0),
}


def search(query: str) -> list[dict]:
    url = "https://api.openverse.org/v1/images/?" + urllib.parse.urlencode(
        {"q": query, "license": "cc0,pdm", "page_size": 20, "mature": "false"}
    )
    with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=30) as r:
        return json.load(r).get("results", [])


def pick(results: list[dict], index: int) -> dict | None:
    good = [
        r for r in results
        if (r.get("width") or 0) >= 800 and (r.get("height") or 0) >= 500
        and (r.get("width") or 0) >= (r.get("height") or 0)
    ]
    return good[index] if len(good) > index else None


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    credits_path = os.path.join(HERE, "media", "credits.json")
    credits = json.load(open(credits_path)) if os.path.exists(credits_path) else {}
    only = [a for a in sys.argv[1:] if not a.startswith("--")]
    for key, (query, index) in WANTED.items():
        if only and key not in only:
            continue
        dest = os.path.join(OUT, f"{key}.jpg")
        if os.path.exists(dest) and not only:
            continue
        try:
            choice = pick(search(query), index)
        except Exception as e:  # network hiccup - skip, re-run later
            print(f"[{key}] search failed: {e}")
            continue
        if not choice:
            print(f"[{key}] no suitable result for {query!r}")
            continue
        raw = dest + ".download"
        try:
            req = urllib.request.Request(choice["url"], headers=UA)
            with urllib.request.urlopen(req, timeout=60) as r, open(raw, "wb") as f:
                f.write(r.read())
            subprocess.run(
                ["ffmpeg", "-loglevel", "error", "-y", "-i", raw,
                 "-vf", "scale='min(1280,iw)':-2", "-q:v", "3", dest],
                check=True,
            )
        except Exception as e:
            print(f"[{key}] download failed: {e}")
            continue
        finally:
            if os.path.exists(raw):
                os.remove(raw)
        credits[key] = {k: choice.get(k) for k in ("title", "creator", "license", "foreign_landing_url", "url")}
        print(f"[{key}] {choice['license']} {choice['title'][:60]!r}")
    json.dump(credits, open(credits_path, "w"), indent=2)

    if "--sheet" in sys.argv:
        files = sorted(f for f in os.listdir(OUT) if f.endswith(".jpg"))
        sheet = os.path.join(HERE, "media", "contact_sheet.jpg")
        inputs, filters = [], []
        for i, f in enumerate(files):
            inputs += ["-i", os.path.join(OUT, f)]
            filters.append(
                f"[{i}:v]scale=320:200:force_original_aspect_ratio=increase,crop=320:200,"
                f"drawtext=text='{f[:-4]}':x=6:y=6:fontsize=22:fontcolor=white:box=1:boxcolor=black@0.6[v{i}]"
            )
        cols = 6
        rows = (len(files) + cols - 1) // cols
        layout = "|".join(f"{(i % cols) * 320}_{(i // cols) * 200}" for i in range(len(files)))
        graph = ";".join(filters) + ";" + "".join(f"[v{i}]" for i in range(len(files))) + \
            f"xstack=inputs={len(files)}:layout={layout}:fill=black[out]"
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", *inputs, "-filter_complex", graph,
                        "-map", "[out]", "-frames:v", "1", sheet], check=True)
        print("contact sheet:", sheet, f"({rows} rows)")


if __name__ == "__main__":
    main()
