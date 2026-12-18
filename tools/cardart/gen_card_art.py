"""Generates assets/card_art/<CARD_ID>.webp for every card (see specs.py).
Usage: python3 tools/cardart/gen_card_art.py [ID ...] [--sheet out.png]"""
import glob
import json
import os
import sys
import zlib

sys.path.insert(0, os.path.dirname(__file__))
import cv2  # noqa: E402
import numpy as np  # noqa: E402

from engine import Scene, mix, W, H  # noqa: E402
from specs import SPECS, sparkles  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "card_art")


def cards():
    out = []
    for f in sorted(glob.glob(os.path.join(ROOT, "data", "cards", "*.json"))):
        out += json.load(open(f))
    return out


def render(card):
    cid = card["id"]
    spec = SPECS[cid]
    sc = Scene(zlib.crc32(cid.encode()), spec["p"], spec["b"], card.get("rarity", "common"))
    if spec["b"] in ("sky", "void_space") or not spec["ground"]:
        sc.has_ground = False
    if spec["parts"]:
        sc.particles = spec["parts"]
    rar = card.get("rarity")
    if spec["rays"] is not None:
        sc.rays = spec["rays"]
    elif rar in ("epic", "legendary"):
        sc.rays = True
    if rar in ("epic", "legendary") and not sc.particles:
        sc.particles = ("motes", 1.0)
    sc.ground()
    for d in spec["d"]:
        d(sc)
    if rar == "legendary":
        sparkles(10, (1, 0.88, 0.5))(sc)
    os.makedirs(OUT, exist_ok=True)
    return sc.render(os.path.join(OUT, cid + ".webp"))


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    sheet = None
    if "--sheet" in sys.argv:
        sheet = sys.argv[sys.argv.index("--sheet") + 1]
        args = [a for a in args if a != sheet]
    all_cards = cards()
    missing = [c["id"] for c in all_cards if c["id"] not in SPECS]
    if missing:
        print("MISSING SPECS:", missing)
    todo = [c for c in all_cards if (not args or c["id"] in args or any(c["id"].startswith(a) for a in args)) and c["id"] in SPECS]
    imgs = []
    for c in todo:
        img = render(c)
        lab = img.copy()
        cv2.putText(lab, c["id"] + " " + c["name"][:22], (4, 14), cv2.FONT_HERSHEY_SIMPLEX, 0.4, (255, 255, 255), 1, cv2.LINE_AA)
        imgs.append(lab)
    print("rendered", len(todo))
    if sheet and imgs:
        cols = 5
        while len(imgs) % cols:
            imgs.append(np.zeros_like(imgs[0]))
        rows = [np.hstack(imgs[i:i + cols]) for i in range(0, len(imgs), cols)]
        cv2.imwrite(sheet, np.vstack(rows))


if __name__ == "__main__":
    main()
