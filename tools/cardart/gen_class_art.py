"""Generates assets/class_art/<class>.webp (720x424): an unnamed class figure in its own landscape,
in the same painted-silhouette style as the card pictures, with extra detail.
The figure stays inside the centre circle, because the battle portrait is round (centre-crop).
Usage: python3 tools/cardart/gen_class_art.py [--sheet out.png]"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import cv2  # noqa: E402
import numpy as np  # noqa: E402

import engine  # noqa: E402
from engine import Scene, mix, W, H  # noqa: E402
from humans import human, Fig, flame  # noqa: E402
from beasts import bird, wisp, void_beast, bolt  # noqa: E402
from fx import ritual_circle, fx_swirl, fx_rays_down, cauldron  # noqa: E402
from specs import sparkles, wind, moon, bushes, rune_ring, aura  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "class_art")
TAU = math.tau


def rock(sc, x0, x1, top, ground=None, jag=6):
    """A rocky outcrop/cliff (silhouette) whose flat-ish top is at `top`."""
    r = sc.rng
    S = sc.S
    gy = ground if ground is not None else sc.ground_y + 6
    S.move_to(x0 - 20, gy + 40)
    S.line_to(x0, gy)
    S.line_to(x0 + 10, top + 8)
    x = x0 + 10
    while x < x1 - 10:
        x += r.uniform(10, 22)
        S.line_to(min(x, x1 - 10), top + r.uniform(-2, 3))
    S.line_to(x1, top + 10)
    S.line_to(x1 + 14, gy)
    S.line_to(x1 + 30, gy + 40)
    S.close_path()
    S.fill()
    # rim light cracks
    E = sc.E
    for k in range(5):
        xx = r.uniform(x0 + 10, x1 - 10)
        E.set_source_rgba(*sc.light, 0.25)
        E.set_line_width(0.6)
        E.move_to(xx, top + 4)
        E.line_to(xx + r.uniform(-6, 6), top + r.uniform(12, 30))
        E.stroke()


def birds_far(sc, n=5, x0=40, x1=320, y0=25, y1=70):
    S = sc.S
    r = sc.rng
    for k in range(n):
        x, y = r.uniform(x0, x1), r.uniform(y0, y1)
        s = r.uniform(3, 5.5)
        S.set_line_width(1.0)
        S.move_to(x - s, y - s * 0.3)
        S.curve_to(x - s * 0.5, y - s * 0.8, x - s * 0.2, y - s * 0.4, x, y)
        S.curve_to(x + s * 0.2, y - s * 0.4, x + s * 0.5, y - s * 0.8, x + s, y - s * 0.3)
        S.stroke()


def archer(sc):
    sc.facing = 1
    birds_far(sc, 6)
    bushes(5)(sc)
    rock(sc, 120, 250, 168)
    human(sc, 182, 169, 128, {"hood": 1, "cloak": 1, "bow": 1, "glow_arrow": 1, "quiver": 1, "stride": 1}, 1)
    wind(3)(sc)


def mage(sc):
    sc.facing = -1
    rune_ring(180, 170, 74, (0.6, 0.75, 1))(sc)
    human(sc, 182, sc.ground_y + 1, 134, {"robe": 1, "robe_cloak": 1, "wizard_hat": 1, "beard": 1, "staff": 1,
                                          "orb_col": (0.65, 0.8, 1), "cast": 1, "cast_col": (0.7, 0.75, 1)}, -1)
    fx_swirl(sc, 160, 70, 70, (0.6, 0.75, 1), 2)
    sparkles(20, (0.75, 0.85, 1), 90, 270, 20, 150)(sc)


def warrior(sc):
    sc.facing = 1
    for x, hh in ((70, 96), (298, 104)):
        f = Fig(sc, x, sc.ground_y + 2, hh, 1)
        f.line([(0, 0), (0, -150)], 2.4)
        S = f.S
        S.move_to(0, -146)
        S.curve_to(16, -140, 28, -150, 44, -142)
        S.line_to(40, -104)
        S.curve_to(26, -110, 14, -100, 0, -106)
        S.close_path()
        S.fill()
        f.done()
    human(sc, 180, sc.ground_y + 1, 136, {"armor": 1, "helmet": 1, "plume": 1, "cloak": 1, "sword_up": 1,
                                          "glow_sword": 1, "shield": 1, "shield_round": 1, "shield_back": 1, "bulky": 1}, 1)
    sc.particles = ("embers", 1.2)


def cleric(sc):
    sc.facing = -1
    fx_rays_down(sc, 180, 60, (1, 0.93, 0.7), a=0.28)
    aura(180, 70, 40, (1, 0.95, 0.75), 0.45)(sc)
    human(sc, 180, sc.ground_y + 1, 136, {"robe": 1, "hair": 1, "halo": 1, "staff": 1, "orb_col": (1, 0.95, 0.75),
                                          "robe_cloak": 1}, -1)
    for x in (110, 252):
        f = Fig(sc, x, sc.ground_y, 40, 1)
        f.poly([(-4, 0), (4, 0), (3, -26), (-3, -26)])
        f.done()
        f = Fig(sc, x, sc.ground_y - 11, 40, 1)
        flame(f, 0, -2, 2.2, (1, 0.8, 0.4))
        f.done()
    sparkles(18, (1, 0.96, 0.8), 80, 280, 20, 160)(sc)


def warlock(sc):
    sc.facing = 1
    ritual_circle(sc, 180, sc.ground_y - 2, 120, (0.55, 1, 0.3), ("candles",))
    human(sc, 180, sc.ground_y + 1, 136, {"robe": 1, "hood": 1, "robe_cloak": 1, "skullstaff": 1, "eyes_fel": 1,
                                          "cast": 1, "cast_col": (0.55, 1, 0.3)}, 1)
    void_beast(sc, 280, 70, 22, "voidling", (), -1)
    sc.particles = ("fel", 1.2)


def alchemist(sc):
    sc.facing = -1
    cauldron(sc, 258, sc.ground_y, 40, (), 1, (0.4, 1, 0.75))
    f = Fig(sc, 100, sc.ground_y, 60, 1)
    # alembic apparatus: flask, tube, retort
    f.circle(0, -30, 18)
    f.line([(0, -48), (0, -66), (36, -90), (60, -60)], 3)
    f.circle(62, -40, 12)
    f.poly([(-30, 0), (30, 0), (24, -12), (-24, -12)])
    f.glow_circle(0, -28, 13, (1, 0.6, 0.25))
    f.glow_circle(62, -38, 8, (0.5, 1, 0.6))
    for k in range(5):
        flame(f, -10 + k * 5, -4, 2.5)
    f.done()
    human(sc, 182, sc.ground_y + 1, 134, {"robe": 1, "hood": 1, "flask": 1, "liquid": (0.4, 1, 0.75), "satchel": 1,
                                          "beard": 1}, -1)
    sc.particles = ("bubbles", 1.2)


CLASSES = {
    "archer": ("dusk_forest", "forest", archer, 3),
    "mage": ("night_arcane", "arcane", mage, 11),
    "warrior": ("battle_sunset", "battlefield", warrior, 5),
    "cleric": ("holy_dawn", "temple", cleric, 2),
    "warlock": ("fel_night", "graveyard", warlock, 7),
    "alchemist": ("alchemy_lab", "lab", alchemist, 4),
}


def render(cls):
    pal, biome, fn, seed = CLASSES[cls]
    engine.SS = 4
    sc = Scene(9000 + seed, pal, biome, "legendary")
    sc.out_k = 2
    sc.light_pos = (180, 74)
    sc.rays = True
    sc.particles = ("motes", 1.2)
    sc.ground()
    fn(sc)
    os.makedirs(OUT, exist_ok=True)
    return sc.render(os.path.join(OUT, cls + ".webp"))


def main():
    imgs = [render(c) for c in CLASSES]
    print("rendered", len(imgs))
    if "--sheet" in sys.argv:
        out = sys.argv[sys.argv.index("--sheet") + 1]
        rows = [np.hstack(imgs[i:i + 3]) for i in (0, 3)]
        cv2.imwrite(out, np.vstack(rows))


if __name__ == "__main__":
    main()
