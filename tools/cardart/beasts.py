"""Beast and monster silhouettes. Fig local units: feet at y=0, facing +x, scale given by h."""
import math

from engine import mix
from humans import Fig, flame, bat_wings, angel_wings

TAU = math.tau


def eyes(f, x, y, col, r=1.5, two=True):
    f.glow_circle(x, y, r, col)
    if two:
        f.glow_circle(x - r * 2.4, y, r * 0.85, col, 0.8)


def leg(f, top, knee, foot, w):
    f.line([top, knee, foot], w)


def quadruped(sc, cx, gy, h, kind, o=(), facing=None):
    """kind: wolf, hound, horse, mule, rat, bear, mammoth, behemoth, lion, boar, toad, tortoise, lizard"""
    o = set(o)
    f = Fig(sc, cx, gy, h, facing)
    r = sc.rng
    howl = "howl" in o
    if kind in ("wolf", "hound", "lion", "boar"):
        by = {"wolf": -36, "hound": -38, "lion": -38, "boar": -26}[kind]
        bh = {"wolf": 15, "hound": 14, "lion": 16, "boar": 19}[kind]
        lw = 7 if kind != "boar" else 8
        # legs first (behind body)
        for (tx, kx, fx) in ((-28, -34, -32), (-20, -14, -8), (14, 18, 22), (22, 30, 36)):
            leg(f, (tx, by + 4), (kx, by * 0.45), (fx, 0), lw)
        f.ellipse(-4, by, 34, bh, -0.04)
        f.ellipse(16, by - 2, 19, bh + 4, 0.0)  # chest
        hy = by - 22
        if howl:
            f.line([(18, by - 6), (32, by - 34)], 13)
            f.ellipse(36, by - 42, 9, 8)
            f.poly([(36, by - 48), (48, by - 66), (52, by - 62), (44, by - 42)])
            f.poly([(30, by - 46), (26, by - 60), (36, by - 50)])
            ex, ey = 40, by - 47
        else:
            f.line([(20, by - 6), (36, by - 18)], 14)
            f.ellipse(40, hy + 2, 10, 9)
            if kind == "boar":
                f.poly([(44, hy - 2), (62, hy + 6), (60, hy + 14), (44, hy + 10)])
                f.poly([(56, hy + 10), (64, hy + 0), (60, hy + 12)])
                for k in range(8):
                    f.poly([(-30 + k * 7, by - bh + 2), (-28 + k * 7, by - bh - 8), (-24 + k * 7, by - bh + 2)])
            else:
                f.poly([(44, hy - 2), (62, hy + 4), (60, hy + 9), (44, hy + 8)])
            if kind == "lion":
                f.circle(36, hy + 4, 16)
            elif kind != "boar":
                f.poly([(36, hy - 4), (34, hy - 20), (42, hy - 6)])
                f.poly([(40, hy - 4), (45, hy - 18), (47, hy - 4)])
            ex, ey = 45, hy
        S = f.S
        if kind == "wolf":
            S.move_to(-34, by - 6)
            S.curve_to(-50, by - 8, -62, by + 4, -66, by + 16)
            S.curve_to(-56, by + 8, -48, by + 4, -32, by + 2)
            S.fill()
        elif kind == "lion":
            f.line([(-36, by - 4), (-56, by + 10), (-62, by - 6)], 2.4)
            f.circle(-62, by - 7, 3.5)
        elif kind == "boar":
            f.line([(-38, by - 4), (-46, by + 2)], 2.4)
        else:
            f.line([(-36, by - 6), (-52, by - 18)], 3.4)
        if "fire" in o:
            for k in range(8):
                flame(f, r.uniform(-30, 26), by - bh - r.uniform(0, 6), r.uniform(3, 6))
        ec = o_eye(o, sc)
        if ec:
            eyes(f, ex, ey, ec, 1.5, False)
    elif kind in ("horse", "mule"):
        f.ellipse(0, -56, 34, 14)
        for (tx, kx, fx) in ((-26, -30, -26), (-18, -12, -6), (18, 22, 20), (26, 34, 40)):
            leg(f, (tx, -54), (kx, -26), (fx, 0), 5.5)
        f.line([(24, -62), (36, -92)], 12)
        f.ellipse(44, -94, 14, 6.5, 0.45)
        if kind == "mule":
            f.poly([(34, -98), (30, -122), (38, -100)])
            f.poly([(38, -98), (40, -120), (42, -98)])
            # packs
            f.poly([(-18, -76), (10, -76), (14, -52), (-22, -52)])
        else:
            f.poly([(34, -100), (32, -110), (38, -102)])
            f.poly([(24, -66), (30, -96), (34, -98), (32, -86), (28, -64)])  # mane
        S = f.S
        S.move_to(-32, -60)
        S.curve_to(-46, -56, -48, -36, -44, -24)
        S.curve_to(-40, -36, -38, -48, -30, -52)
        S.fill()
    elif kind == "rat":
        f.S.scale(1.7, 1.7)
        f.E.scale(1.7, 1.7)
        f.B.scale(1.7, 1.7)
        f.ellipse(0, -16, 26, 12)
        f.ellipse(24, -18, 12, 8, 0.2)
        f.poly([(30, -22), (46, -14), (30, -12)])
        f.circle(22, -28, 5)
        for tx in (-14, -4, 10, 18):
            f.line([(tx, -10), (tx + 3, 0)], 3)
        S = f.S
        S.set_line_width(2)
        S.move_to(-24, -14)
        S.curve_to(-46, -10, -50, -34, -70, -28)
        S.stroke()
        if "crown" in o:
            f.poly([(14, -36), (16, -46), (20, -40), (24, -48), (28, -40), (32, -46), (30, -34)])
            f.glow_circle(23, -40, 1.4, (1, 0.85, 0.3))
        ec = o_eye(o, sc) or (1, 0.3, 0.2)
        eyes(f, 32, -21, ec, 1.3, False)
    elif kind in ("mammoth", "behemoth", "bear"):
        f.ellipse(-4, -58, 42, 32)
        for (tx, fx) in ((-30, -32), (-14, -12), (14, 16), (28, 32)):
            f.line([(tx, -50), (fx, 0)], 14)
        f.ellipse(36, -62, 16, 16)
        if kind == "mammoth":
            S = f.S
            S.set_line_width(7)
            S.move_to(44, -56)
            S.curve_to(52, -36, 46, -14, 54, -8)
            S.stroke()
            S.set_line_width(3.5)
            S.move_to(40, -50)
            S.curve_to(62, -44, 70, -60, 66, -72)
            S.stroke()
            # shaggy fur fringe
            for k in range(12):
                x = -44 + k * 7
                f.poly([(x, -34), (x + 4, -22 - r.uniform(0, 6)), (x + 7, -34)])
        elif kind == "behemoth":
            for k in range(6):
                x = -36 + k * 12
                f.poly([(x - 4, -86), (x + r.uniform(-2, 4), -102 - r.uniform(0, 10)), (x + 4, -86)])
            f.poly([(42, -74), (60, -90), (48, -68)])
            if "gems" in o:
                for k in range(6):
                    x = -36 + k * 12
                    f.glow_poly([(x - 3, -88), (x + 1, -100 - (k % 3) * 4), (x + 4, -88)], mix(sc.light, (0.6, 0.9, 1), 0.5))
        ec = o_eye(o, sc)
        if ec:
            eyes(f, 44, -66, ec, 1.6, False)
    elif kind == "tortoise":
        S = f.S
        S.move_to(-46, -14)
        S.curve_to(-40, -64, 34, -64, 40, -14)
        S.close_path()
        S.fill()
        f.ellipse(0, -12, 44, 6)
        for tx in (-30, -12, 14, 30):
            f.line([(tx, -10), (tx + 2, 0)], 10)
        f.line([(36, -18), (54, -26)], 9)
        f.ellipse(58, -28, 9, 7)
        # shell plates highlight
        for k in range(3):
            f.glow_line([(-24 + k * 18, -44 + (k == 1) * -6), (-16 + k * 18, -30)], 0.8, mix(sc.light, (1, 1, 1), 0.2), 0.45)
        if "spikes" in o or "rocks" in o:
            for k in range(5):
                x = -28 + k * 14
                f.poly([(x - 5, -50 + abs(k - 2) * 4), (x, -66 + abs(k - 2) * 5), (x + 5, -50 + abs(k - 2) * 4)])
        ec = o_eye(o, sc)
        if ec:
            eyes(f, 62, -30, ec, 1.2, False)
    elif kind == "toad":
        f.ellipse(0, -18, 30, 18)
        f.ellipse(18, -28, 16, 12)
        f.circle(14, -40, 5)
        f.circle(26, -40, 5)
        f.line([(-20, -12), (-34, -4), (-24, 0)], 7)
        f.line([(14, -8), (22, 0)], 5)
        f.glow_circle(15, -41, 1.6, (1, 0.9, 0.3))
        f.glow_circle(27, -41, 1.6, (1, 0.9, 0.3))
    elif kind == "lizard":
        S = f.S
        S.move_to(-80, -10)
        S.curve_to(-50, -30, -20, -40, 10, -38)
        S.curve_to(30, -36, 40, -40, 56, -40)
        S.line_to(70, -36)
        S.line_to(56, -30)
        S.curve_to(30, -20, 0, -18, -80, -10)
        S.fill()
        f.ellipse(-6, -30, 30, 11)
        for (tx, kx, fx) in ((-24, -32, -30), (-14, -8, -2), (18, 12, 14), (26, 34, 40)):
            leg(f, (tx, -28), (kx, -14), (fx, 0), 6)
        for k in range(9):
            x = -40 + k * 9
            f.poly([(x, -36 - (k > 3) * 4), (x + 3, -46 - (k > 3) * 6), (x + 6, -36 - (k > 3) * 4)])
        if "storm" in o:
            for k in range(9):
                x = -40 + k * 9
                f.glow_poly([(x + 1, -40 - (k > 3) * 4), (x + 3, -46 - (k > 3) * 6), (x + 5, -40 - (k > 3) * 4)], (0.7, 0.9, 1))
        ec = o_eye(o, sc)
        if ec:
            eyes(f, 58, -38, ec, 1.3, False)
    elif kind == "sheep":
        for k in range(9):
            f.circle(-18 + (k % 5) * 9, -40 + (k // 5) * 10 - (k % 2) * 4, 10)
        f.ellipse(28, -42, 8, 6, 0.4)
        for tx in (-14, -4, 8, 18):
            f.line([(tx, -26), (tx, 0)], 3.5)
    f.done()
    return f


def o_eye(o, sc):
    for k, v in (("eyes_red", (1, 0.25, 0.15)), ("eyes_fel", (0.5, 1, 0.3)), ("eyes_blue", (0.5, 0.85, 1)),
                 ("eyes_gold", (1, 0.85, 0.3)), ("eyes_purple", (0.85, 0.45, 1)), ("eyes", sc.light),
                 ("eyes_fire", (1, 0.6, 0.2))):
        if k in o:
            return v
    return None


def bird(sc, cx, cy, s, kind="hawk", o=(), facing=None):
    """Flying bird centred at (cx, cy); s = wingspan/2."""
    o = set(o)
    f = Fig(sc, cx, cy, s, facing)
    r = sc.rng
    up = r.uniform(-0.2, 0.5)
    S = f.S
    if kind in ("hawk", "crow", "dove", "phoenix", "gryphon_wings"):
        for side in (-1, 1):
            k = 1.0 if side < 0 else 0.85
            S.move_to(0, -4)
            tipx, tipy = side * 95 * k, -60 - up * 40
            S.curve_to(side * 30, -40, side * 70 * k, -70 - up * 30, tipx, tipy)
            n = 6
            for i in range(n):
                t = (i + 1) / n
                x = tipx * (1 - t) + side * 8 * t
                y = tipy * (1 - t) + 4 * t + math.sin(t * math.pi) * 22
                S.line_to(x + side * 4, y + 6)
                S.line_to(x, y)
            S.close_path()
            S.fill()
        f.ellipse(0, 0, 32, 14, 0.08)
        f.circle(30, -8, 11)
        f.poly([(38, -12), (54, -4), (38, -2)])
        # tail
        f.poly([(-24, -4), (-54, -14), (-56, 12), (-24, 8)])
        if kind == "phoenix":
            fc = (1.0, 0.55, 0.15)
            for side in (-1, 1):
                for i in range(9):
                    t = i / 8
                    x = side * (20 + 70 * t) * (1 if side < 0 else 0.85)
                    y = -30 - 34 * math.sin(t * math.pi * 0.9) - up * 30 * t
                    flame(f, x, y, 4 + 3 * (1 - abs(t - 0.5)), fc)
            for i in range(7):
                flame(f, -46 - i * 9, 4 + i * 5 + r.uniform(-3, 3), 4.5 - i * 0.4, fc)
            flame(f, 28, -14, 4, fc)
            f.glow_circle(33, -10, 1.8, (1, 1, 0.8))
        elif kind == "dove":
            f.back_circle(0, -20, 40, mix(sc.light, (1, 1, 1), 0.5), 0.35)
        ec = o_eye(o, sc)
        if ec:
            f.glow_circle(34, -10, 2, ec)
    elif kind == "bat":
        bat_wings(f, (0, 0), 70, r)
        f.ellipse(0, 4, 10, 14)
        f.circle(0, -12, 8)
        f.poly([(-6, -16), (-10, -30), (-2, -18)])
        f.poly([(6, -16), (10, -30), (2, -18)])
        f.glow_circle(3, -12, 1.6, (1, 0.25, 0.2))
        f.glow_circle(-3, -12, 1.6, (1, 0.25, 0.2))
    elif kind == "moth":
        col = mix(sc.light, (1, 1, 0.8), 0.4)
        for side in (-1, 1):
            f.ellipse(side * 30, -22, 34, 24, side * 0.5)
            f.ellipse(side * 22, 14, 22, 16, -side * 0.4)
            f.glow_circle(side * 34, -24, 7, col, 0.9)
            f.glow_circle(side * 22, 14, 4, col, 0.7)
        f.ellipse(0, 0, 5, 22)
        f.line([(0, -20), (-10, -40)], 1.2)
        f.line([(0, -20), (10, -40)], 1.2)
    f.done()
    return f


def dragon(sc, cx, gy, h, kind="dragon", o=(), facing=None):
    """kind: dragon (4 legs + wings), wyvern (2 legs + wings), hatchling."""
    o = set(o)
    f = Fig(sc, cx, gy, h, facing)
    r = sc.rng
    S = f.S
    # wings
    wing_y = -78
    for side, k in ((-1, 1.0), (1, 0.8)):
        S.move_to(-4, wing_y)
        tip = (-8 + side * 10 + side * 0 - 70 * k * (1 if side < 0 else -0.2), wing_y - 70 * k)
        if side > 0:
            tip = (28, wing_y - 78)
        S.line_to(*tip)
        if side < 0:
            pts = [(-92 * k, -64), (-74 * k, -60), (-68 * k, -40), (-48 * k, -46), (-36, -34)]
        else:
            pts = [(44, -100), (40, -84), (58, -82), (30, -66), (20, -62)]
        for p in pts:
            S.line_to(*p)
        S.close_path()
        S.fill()
        f.line([(-4, wing_y), tip], 3)
    # body
    f.ellipse(-4, -52, 34, 20, -0.15)
    # tail
    S.move_to(-34, -50)
    S.curve_to(-60, -40, -70, -10, -100, -14)
    S.line_to(-112, -22)
    S.line_to(-104, -8)
    S.curve_to(-70, -2, -56, -26, -28, -38)
    S.close_path()
    S.fill()
    # legs
    if kind == "wyvern":
        f.line([(-8, -40), (-2, -20), (-10, 0)], 8)
        f.line([(6, -40), (16, -20), (12, 0)], 8)
    else:
        for (tx, kx, fx) in ((-22, -28, -24), (-10, -4, 0), (16, 22, 20), (24, 34, 38)):
            leg(f, (tx, -42), (kx, -20), (fx, 0), 8)
    # neck + head
    S.set_line_width(13)
    S.move_to(18, -58)
    S.curve_to(30, -74, 30, -92, 42, -104)
    S.stroke()
    f.ellipse(50, -106, 13, 8, 0.25)
    f.poly([(54, -110), (70, -104), (68, -98), (52, -100)])
    f.poly([(40, -110), (26, -126), (44, -114)])
    f.poly([(44, -112), (36, -130), (48, -114)])
    # back spines
    for k in range(7):
        x = -26 + k * 8
        f.poly([(x, -68 + k * 0.5), (x + 3, -76), (x + 6, -68)])
    breath = None
    for k, v in (("fire", (1, 0.55, 0.15)), ("frost", (0.6, 0.9, 1)), ("storm", (0.75, 0.85, 1)), ("void", (0.7, 0.4, 1)), ("arcane", (0.6, 0.7, 1))):
        if k in o:
            breath = v
    ec = o_eye(o, sc) or (breath and mix(breath, (1, 1, 1), 0.3))
    if ec:
        f.glow_circle(52, -109, 1.8, ec)
    if breath and "breath" in o:
        E = f.E
        for i in range(14):
            t = i / 13
            x = 70 + t * 80
            y = -100 + t * 30 + r.uniform(-6, 6)
            E.set_source_rgba(*breath, 0.9 - t * 0.4)
            E.arc(x, y, 4 + t * 12, 0, TAU)
            E.fill()
        f.glow_circle(80, -98, 5, (1, 1, 0.9))
    if "rider" in o:
        # small rider on back
        f.circle(0, -94, 5)
        f.poly([(-6, -88), (6, -88), (8, -70), (-8, -70)])
        f.line([(4, -84), (22, -112)], 1.8)
        f.poly([(20, -112), (24, -124), (26, -110)])
    if "crystal" in o:
        for k in range(5):
            x = -24 + k * 10
            f.glow_poly([(x, -68), (x + 3, -82 - k % 2 * 6), (x + 6, -68)], mix(sc.light, (0.7, 0.9, 1), 0.5))
    f.done()
    return f


def serpent(sc, cx, cy, s, o=(), facing=None):
    """Sinuous flying serpent / wyrm centred at cx,cy; s ~ length/2."""
    o = set(o)
    f = Fig(sc, cx, cy, s, facing)
    r = sc.rng
    pts = []
    ph = r.uniform(0, TAU)
    for i in range(60):
        t = i / 59
        x = -100 + t * 190
        y = math.sin(t * TAU * 1.3 + ph) * 26 * (0.4 + t * 0.6)
        pts.append((x, y))
    for i, p in enumerate(pts):
        w = 3 + 9 * math.sin(min(1, i / 52) * math.pi * 0.9)
        f.circle(p[0], p[1], w)
    hx, hy = pts[-1]
    f.ellipse(hx + 8, hy - 2, 13, 8)
    f.poly([(hx + 14, hy - 6), (hx + 30, hy - 2), (hx + 14, hy + 4)])
    f.poly([(hx + 2, hy - 6), (hx - 10, hy - 22), (hx + 6, hy - 9)])
    if "whiskers" in o:
        S = f.S
        S.set_line_width(1.2)
        S.move_to(hx + 20, hy)
        S.curve_to(hx + 30, hy + 10, hx + 20, hy + 22, hx + 34, hy + 30)
        S.move_to(hx + 18, hy - 4)
        S.curve_to(hx + 30, hy - 18, hx + 20, hy - 26, hx + 36, hy - 34)
        S.stroke()
        for i in range(6, 52, 8):
            x, y = pts[i]
            f.poly([(x - 3, y - 6), (x, y - 16), (x + 3, y - 6)])
    col = None
    for k, v in (("arcane", (0.55, 0.7, 1)), ("void", (0.7, 0.35, 1)), ("cloud", mix(sc.light, (1, 1, 1), 0.5))):
        if k in o:
            col = v
    if col:
        for i in range(0, 56, 4):
            x, y = pts[i]
            f.glow_circle(x, y, 1.6, col, 0.9)
        f.glow_circle(hx + 12, hy - 3, 1.8, col)
    if "tentacles" in o:
        for k in range(5):
            S = f.S
            S.set_line_width(6 - k * 0.6)
            x0, y0 = pts[10 + k * 8]
            S.move_to(x0, y0)
            S.curve_to(x0 + r.uniform(-20, 20), y0 + 30, x0 + r.uniform(-30, 30), y0 + 50, x0 + r.uniform(-30, 30), y0 + 80)
            S.stroke()
    f.done()
    return f


def gryphon(sc, cx, gy, h, o=(), facing=None):
    o = set(o)
    f = Fig(sc, cx, gy, h, facing)
    r = sc.rng
    angel_wings(f, (-6, -60), 60, r)
    f.ellipse(-4, -44, 30, 15)
    for (tx, kx, fx) in ((-26, -30, -28), (-16, -12, -6), (14, 24, 30), (20, 28, 22)):
        leg(f, (tx, -40), (kx, -20), (fx, 0), 6)
    f.line([(-30, -46), (-50, -36), (-56, -50)], 2.4)
    f.circle(-57, -51, 3.5)
    f.ellipse(22, -58, 12, 15, 0.3)
    f.circle(30, -76, 8)
    f.poly([(36, -80), (46, -74), (36, -70)])
    f.poly([(26, -82), (22, -94), (30, -84)])
    if "rider" in o:
        f.circle(4, -86, 5)
        f.poly([(-4, -80), (10, -80), (10, -60), (-6, -60)])
        f.line([(8, -76), (30, -106)], 1.8)
        f.poly([(28, -106), (32, -118), (34, -104)])
    f.glow_circle(32, -77, 1.3, (1, 0.85, 0.4))
    f.done()


def chimera(sc, cx, gy, h, o=(), facing=None):
    f = Fig(sc, cx, gy, h, facing)
    r = sc.rng
    bat_wings(f, (-4, -60), 52, r)
    f.done()
    quadruped(sc, cx, gy, h, "lion", o, facing)
    f = Fig(sc, cx, gy, h, facing)
    # goat head + snake tail
    f.line([(-6, -58), (-2, -80)], 6)
    f.circle(0, -84, 6)
    f.poly([(-4, -88), (-14, -100), (-2, -92)])
    S = f.S
    S.set_line_width(3)
    S.move_to(-36, -46)
    S.curve_to(-60, -60, -52, -82, -72, -84)
    S.stroke()
    f.ellipse(-74, -86, 5, 3.5)
    f.glow_circle(-75, -87, 1, (0.5, 1, 0.3))
    f.done()


def spider(sc, cx, gy, h, o=(), facing=None):
    o = set(o)
    f = Fig(sc, cx, gy, h, facing)
    f.ellipse(-16, -30, 22, 17)
    f.ellipse(10, -24, 12, 10)
    for k in range(4):
        for side in (-1, 1):
            x0 = 2 + k * 3
            kx = x0 + side * 0 + (k - 1.5) * 18
            f.line([(x0, -26), (kx, -54 + abs(k - 1.5) * 6), (kx + (k - 1.5) * 14, 0)], 2.6 if side > 0 else 2.2)
    for k in range(4):
        f.glow_circle(18 + (k % 2) * 3, -27 - (k // 2) * 3, 1.0, (0.6, 1, 0.4) if "venom" in o else (1, 0.3, 0.2))
    f.done()


def slime(sc, cx, gy, h, o=(), facing=None, col=None):
    o = set(o)
    f = Fig(sc, cx, gy, h, facing)
    r = sc.rng
    col = col or (0.45, 1.0, 0.45)
    E = f.E
    # translucent glowing body
    E.set_source_rgba(*mix(col, (0, 0, 0), 0.45), 0.85)
    E.move_to(-50, 0)
    E.curve_to(-54, -40, -26, -70, 0, -70)
    E.curve_to(26, -70, 54, -40, 50, 0)
    E.close_path()
    E.fill()
    E.set_source_rgba(*col, 0.75)
    E.move_to(-40, -6)
    E.curve_to(-44, -36, -20, -60, 0, -60)
    E.curve_to(18, -60, 30, -46, 32, -36)
    E.curve_to(10, -48, -20, -40, -40, -6)
    E.fill()
    for k in range(6):
        E.set_source_rgba(1, 1, 1, 0.6)
        E.arc(r.uniform(-30, 30), r.uniform(-50, -10), r.uniform(1.5, 4), 0, TAU)
        E.fill()
    # drips and eyes (silhouette)
    f.circle(10, -40, 5)
    f.circle(26, -40, 5)
    f.glow_circle(11, -41, 1.5, (1, 1, 1))
    f.glow_circle(27, -41, 1.5, (1, 1, 1))
    if "small" in o:
        pass
    f.done()


def leech(sc, cx, gy, h, o=(), facing=None):
    f = Fig(sc, cx, gy, h, facing)
    for i in range(18):
        t = i / 17
        x = -50 + t * 90
        y = -10 - math.sin(t * math.pi * 1.2) * 50
        f.circle(x, y, 6 + 6 * math.sin(t * math.pi))
    f.circle(44, -16, 11)
    E = f.E
    E.set_source_rgba(0.9, 0.2, 0.3, 1)
    E.arc(50, -18, 6, 0, TAU)
    E.fill()
    for k in range(8):
        a = k / 8 * TAU
        f.glow_line([(50 + math.cos(a) * 3, -18 + math.sin(a) * 3), (50 + math.cos(a) * 6, -18 + math.sin(a) * 6)], 0.8, (1, 0.9, 0.9))
    # soul wisp being drained
    for k in range(5):
        f.glow_circle(60 + k * 8, -24 - k * 4, 2.5 - k * 0.3, (0.6, 0.9, 1), 0.9)
    f.done()


def treant(sc, cx, gy, h, o=(), facing=None):
    o = set(o)
    f = Fig(sc, cx, gy, h, facing)
    r = sc.rng
    # trunk body
    f.poly([(-16, 0), (-12, -40), (-14, -80), (14, -80), (12, -40), (18, 0)])
    # roots legs
    for s in (-1, 1):
        f.line([(s * 8, -16), (s * 22, -4), (s * 30, 0)], 6)
    # branch arms
    for s in (-1, 1):
        S = f.S
        S.set_line_width(7)
        S.move_to(s * 10, -70)
        S.curve_to(s * 30, -74, s * 38, -60, s * 44, -44)
        S.stroke()
        for k in range(3):
            f.line([(s * (30 + k * 5), -66 + k * 8), (s * (38 + k * 8), -78 + k * 6)], 2)
    # crown
    if "dead" in o:
        for k in range(6):
            a = -math.pi / 2 + r.uniform(-1.0, 1.0)
            f.line([(0, -80), (math.cos(a) * 40, -80 + math.sin(a) * 34)], 3)
    else:
        for k in range(9):
            f.circle(r.uniform(-34, 34), -92 - r.uniform(0, 30), r.uniform(12, 20))
    if "thorns" in o:
        for k in range(12):
            x, y = r.uniform(-14, 14), r.uniform(-76, -6)
            f.poly([(x - 2, y), (x + r.choice([-8, 8]), y - 3), (x + 2, y + 1)])
    col = (1, 0.8, 0.3) if "fire_eyes" in o else ((0.7, 0.4, 1) if "corrupt" in o else (0.7, 1, 0.5))
    f.glow_circle(4, -64, 2.2, col)
    f.glow_circle(-5, -64, 2.2, col)
    f.glow_line([(-4, -52), (5, -50)], 1.2, col, 0.7)
    f.done()


def golem(sc, cx, gy, h, kind="stone", o=(), facing=None):
    """kind: stone, iron, gear, crystal, mud, bone, gold, mercury"""
    o = set(o)
    f = Fig(sc, cx, gy, h, facing)
    r = sc.rng
    core = {"stone": (1, 0.6, 0.25), "iron": (1, 0.5, 0.2), "gear": (1, 0.75, 0.35), "crystal": (0.55, 0.85, 1),
            "mud": (0.8, 1, 0.4), "bone": (0.5, 1, 0.3), "gold": (1, 0.85, 0.4), "mercury": (0.8, 0.9, 1)}[kind]
    # legs
    f.poly([(-24, 0), (-26, -34), (-8, -36), (-8, 0)])
    f.poly([(8, 0), (8, -36), (26, -34), (26, 0)])
    # torso
    if kind == "mud" or kind == "mercury":
        f.ellipse(0, -58, 30, 28)
    elif kind in ("stone", "crystal"):
        pts = []
        for i in range(16):
            a = i / 16 * TAU
            rx, ry = 36, 26
            pts.append((math.cos(a) * rx * r.uniform(0.88, 1.08), -60 + math.sin(a) * ry * r.uniform(0.85, 1.1)))
        f.poly(pts)
        f.circle(-30, -80, 12)
        f.circle(30, -80, 12)
    else:
        f.poly([(-34, -84), (34, -84), (26, -36), (-26, -36)])
        f.ellipse(0, -84, 34, 8)
    # arms
    for s in (-1, 1):
        f.poly([(s * 30, -84), (s * 46, -80), (s * 50, -24), (s * 36, -22), (s * 34, -60)])
        f.ellipse(s * 43, -18, 10, 9)
    # head
    f.poly([(-12, -84), (12, -84), (10, -100), (-10, -100)])
    f.glow_line([(-6, -93), (6, -93)], 2.4, core)
    if kind == "gear":
        for (x, y, rr) in ((-14, -64, 11), (14, -54, 8), (40, -76, 7)):
            gear_shape(f, x, y, rr, glow=False)
        f.glow_circle(0, -66, 4, core)
    elif kind == "crystal":
        for k in range(7):
            x = r.uniform(-30, 30)
            y = r.uniform(-90, -40)
            f.glow_poly([(x - 3, y + 4), (x + r.uniform(-4, 4), y - r.uniform(10, 18)), (x + 3, y + 4)], core, 0.95)
    elif kind == "bone":
        for k in range(5):
            f.glow_line([(-18, -76 + k * 8), (18, -76 + k * 8)], 0.8, mix(core, (1, 1, 1), 0.3), 0.4)
    else:
        f.glow_circle(0, -62, 5, core)
        if kind in ("stone", "iron", "gold"):
            for k in range(4):
                x1, y1 = r.uniform(-24, 24), r.uniform(-80, -40)
                f.glow_line([(x1, y1), (x1 + r.uniform(-8, 8), y1 + r.uniform(4, 12))], 0.9, core, 0.7)
    if "siege" in o:
        # catapult arm on its back
        f.line([(-20, -84), (-50, -140)], 5)
        f.poly([(-58, -150), (-40, -150), (-44, -136), (-56, -136)])
    if "tower" in o:
        f.poly([(-22, -100), (22, -100), (20, -128), (-20, -128)])
        for k in range(4):
            f.S.rectangle(-20 + k * 11, -134, 6, 7)
            f.S.fill()
        f.glow_line([(0, -112), (0, -120)], 2, (1, 0.8, 0.4))
    f.done()


def gear_shape(f, x, y, rr, glow=False, col=None):
    S = f.S if not glow else f.E
    if glow:
        S.set_source_rgba(*col, 0.9)
    n = 8
    S.move_to(x + rr, y)
    for i in range(n * 2):
        a0 = i / (n * 2) * TAU
        a1 = (i + 1) / (n * 2) * TAU
        rad = rr * (1.25 if i % 2 == 0 else 1.0)
        S.line_to(x + math.cos(a0) * rad, y + math.sin(a0) * rad)
        S.line_to(x + math.cos(a1) * rad, y + math.sin(a1) * rad)
    S.close_path()
    S.fill()


def elemental(sc, cx, gy, h, kind="fire", o=(), facing=None):
    """Glowing body made of its element; kind: fire, storm, crystal, mercury, void, prism, frost, mud"""
    o = set(o)
    if kind == "mud":
        return golem(sc, cx, gy, h, "mud", o, facing)
    f = Fig(sc, cx, gy, h, facing)
    r = sc.rng
    if kind == "fire":
        for k in range(26):
            x = r.gauss(0, 14)
            y = -r.uniform(10, 95)
            flame(f, x, y, r.uniform(5, 10) * (1.1 - (-y) / 140), (1, 0.45 + r.uniform(0, 0.2), 0.12))
        f.glow_circle(5, -86, 2, (1, 1, 0.9))
        f.glow_circle(-4, -86, 2, (1, 1, 0.9))
    elif kind in ("storm",):
        E = f.E
        for k in range(10):
            E.set_source_rgba(0.35, 0.4, 0.55, 0.9)
            E.arc(r.gauss(0, 18), -60 + r.gauss(0, 20), r.uniform(10, 18), 0, TAU)
            E.fill()
        for k in range(4):
            bolt(f, r.uniform(-20, 20), -90, r.uniform(-30, 30), -10, (0.8, 0.9, 1), r)
        f.glow_circle(6, -80, 2, (1, 1, 1))
        f.glow_circle(-4, -80, 2, (1, 1, 1))
    elif kind in ("crystal", "prism", "frost"):
        cols = [(0.6, 0.85, 1), (1, 0.6, 0.9), (0.7, 1, 0.6), (1, 0.9, 0.5)] if kind == "prism" else [(0.6, 0.85, 1)]
        if kind == "frost":
            cols = [(0.75, 0.95, 1)]
        for k in range(18):
            x = r.gauss(0, 16)
            y = -r.uniform(8, 96)
            s = r.uniform(5, 12)
            c = r.choice(cols)
            ang = r.uniform(-0.5, 0.5)
            f.glow_poly([(x - s * 0.4, y + s * 0.6), (x + math.sin(ang) * s * 1.6, y - s * 1.6), (x + s * 0.4, y + s * 0.6)], c, 0.85)
        f.glow_circle(0, -60, 6, (1, 1, 1), 0.9)
    elif kind == "mercury":
        S = f.S
        S.move_to(-30, 0)
        S.curve_to(-40, -30, -20, -50, -22, -70)
        S.curve_to(-24, -96, 20, -100, 18, -72)
        S.curve_to(16, -50, 36, -30, 30, 0)
        S.close_path()
        S.fill()
        for s in (-1, 1):
            f.line([(s * 18, -66), (s * 36, -50), (s * 40, -30)], 8)
        E = f.E
        E.set_source_rgba(0.85, 0.9, 1, 0.55)
        E.move_to(-16, -10)
        E.curve_to(-24, -40, -10, -60, -12, -84)
        E.curve_to(-6, -60, -14, -40, -8, -10)
        E.fill()
        f.glow_circle(4, -80, 1.8, (0.8, 0.95, 1))
    elif kind == "void":
        E = f.E
        E.set_source_rgba(0.05, 0.0, 0.1, 1)
        f.circle(0, -50, 30)
        for k in range(7):
            ex, ey = r.uniform(-20, 20), -50 + r.uniform(-20, 20)
            f.glow_circle(ex, ey, r.uniform(1.5, 3.5), (0.85, 0.4, 1))
        for k in range(6):
            S = f.S
            S.set_line_width(4)
            a = r.uniform(0.2, math.pi - 0.2)
            S.move_to(0, -40)
            S.curve_to(math.cos(a) * 30, -20, math.cos(a) * 40, -10, math.cos(a) * 50 + r.uniform(-10, 10), 0)
            S.stroke()
    f.done()


def bolt(f, x0, y0, x1, y1, col, r, w=1.6, seg=8):
    pts = [(x0, y0)]
    for i in range(1, seg):
        t = i / seg
        pts.append((x0 + (x1 - x0) * t + r.uniform(-8, 8), y0 + (y1 - y0) * t + r.uniform(-3, 3)))
    pts.append((x1, y1))
    f.glow_line(pts, w * 3, col, 0.35)
    f.glow_line(pts, w, (1, 1, 1), 1)


def ghost(sc, cx, gy, h, o=(), facing=None, col=None):
    o = set(o)
    f = Fig(sc, cx, gy, h, facing)
    r = sc.rng
    col = col or mix(sc.light, (0.8, 0.95, 1), 0.5)
    E = f.E
    E.set_source_rgba(*col, 0.55)
    E.move_to(0, -100)
    E.curve_to(22, -100, 24, -70, 22, -50)
    E.curve_to(20, -30, 30, -10, 10, 4)
    E.curve_to(4, -8, -4, 6, -12, -6)
    E.curve_to(-20, 4, -28, -8, -24, -20)
    E.curve_to(-26, -50, -24, -100, 0, -100)
    E.fill()
    # arms flowing
    for s in (-1, 1):
        E.set_line_width(6)
        E.move_to(s * 18, -72)
        E.curve_to(s * 34, -64, s * 40, -80, s * 50, -90)
        E.stroke()
    # face
    f.ellipse(6, -86, 3, 4)
    f.ellipse(-4, -86, 3, 4)
    f.ellipse(2, -74, 4, 6)
    if "helmet" in o:
        E.set_source_rgba(*col, 0.8)
        E.arc(0, -90, 13, math.pi, TAU)
        E.fill()
        f.line([(-12, -88), (14, -88)], 2)
    if "sword" in o:
        f.glow_line([(30, -60), (52, -110)], 2.4, mix(col, (1, 1, 1), 0.5))
    f.done()


def void_beast(sc, cx, cy, s, kind="voidling", o=(), facing=None):
    o = set(o)
    if kind == "leviathan":
        return serpent(sc, cx, cy, s, {"void", "tentacles"} | o, facing)
    f = Fig(sc, cx, cy, s, facing)
    r = sc.rng
    col = (0.8, 0.4, 1) if "teal" not in o else (0.3, 0.95, 1)
    if kind == "voidling":
        f.circle(0, -30, 26)
        for k in range(8):
            a = k / 8 * TAU + r.uniform(-0.2, 0.2)
            S = f.S
            S.set_line_width(5)
            S.move_to(math.cos(a) * 20, -30 + math.sin(a) * 20)
            S.curve_to(math.cos(a) * 34, -30 + math.sin(a) * 40, math.cos(a + 0.4) * 40, -30 + math.sin(a + 0.3) * 30,
                       math.cos(a + 0.3) * 50, -30 + math.sin(a + 0.5) * 40)
            S.stroke()
        f.glow_circle(6, -34, 6, col)
        f.glow_circle(6, -34, 2.5, (1, 1, 1))
    elif kind == "terror":
        f.ellipse(0, -60, 50, 44)
        for k in range(9):
            a = r.uniform(0.1, math.pi - 0.1)
            S = f.S
            S.set_line_width(8 - k * 0.5)
            S.move_to(math.cos(a) * 30, -30)
            S.curve_to(math.cos(a) * 60, -10, math.cos(a) * 50 + 20, 10, math.cos(a) * 90, r.uniform(-30, 10))
            S.stroke()
        for k in range(9):
            x, y = r.uniform(-34, 34), -60 + r.uniform(-28, 26)
            rr = r.uniform(2, 6)
            f.glow_circle(x, y, rr, col)
            f.glow_circle(x, y, rr * 0.4, (1, 1, 1))
        # maw
        E = f.E
        E.set_source_rgba(*col, 0.9)
        E.move_to(-22, -40)
        for k in range(9):
            E.line_to(-22 + k * 5.5, -40 + (8 if k % 2 else 0))
        E.line_to(22, -40)
        E.curve_to(10, -24, -10, -24, -22, -40)
        E.fill()
    f.done()


def egg(sc, cx, gy, h, o=(), facing=None):
    f = Fig(sc, cx, gy, h, facing)
    r = sc.rng
    S = f.S
    # nest
    for k in range(14):
        a = r.uniform(math.pi * 0.05, math.pi * 0.95)
        f.line([(math.cos(a) * 46, -6 - math.sin(a) * 6), (-math.cos(a) * 40, -2)], 2.2)
    f.ellipse(0, -8, 46, 10)
    S.move_to(0, -96)
    S.curve_to(34, -96, 38, -40, 30, -20)
    S.curve_to(20, 0, -20, 0, -30, -20)
    S.curve_to(-38, -40, -34, -96, 0, -96)
    S.fill()
    col = (1, 0.6, 0.2)
    pts = [(-10, -86), (-2, -72), (-12, -60), (0, -48), (-6, -34)]
    f.glow_line(pts, 1.6, col)
    f.glow_line([(-2, -72), (10, -66), (8, -54)], 1.2, col)
    f.glow_circle(-4, -60, 8, col, 0.3)
    f.done()


def wisp(sc, cx, cy, s, o=(), facing=None, col=None):
    o = set(o)
    f = Fig(sc, cx, cy, s, facing)
    r = sc.rng
    col = col or mix(sc.light, (1, 0.95, 0.7), 0.4)
    E = f.E
    for i in range(14):
        t = i / 13
        x = -t * 70
        y = math.sin(t * 6) * 12 * t
        E.set_source_rgba(*col, 0.8 * (1 - t))
        E.arc(x, y, 14 * (1 - t) + 2, 0, TAU)
        E.fill()
    if "lantern" in o:
        f.line([(0, -34), (0, -22)], 1.4)
        f.poly([(-10, -22), (10, -22), (8, 14), (-8, 14)])
        f.glow_poly([(-7, -18), (7, -18), (6, 10), (-6, 10)], col)
        f.glow_circle(0, -4, 6, (1, 1, 1))
    else:
        f.glow_circle(0, 0, 14, col)
        f.glow_circle(0, 0, 7, (1, 1, 1))
    f.done()


def sprite(sc, cx, cy, s, o=(), facing=None, col=None):
    """Tiny winged fairy."""
    f = Fig(sc, cx, cy, s, facing)
    col = col or mix(sc.light, (0.8, 1, 1), 0.5)
    E = f.E
    for side in (-1, 1):
        E.set_source_rgba(*col, 0.55)
        E.save()
        E.translate(side * 8, -20)
        E.rotate(side * 0.5)
        E.scale(10, 22)
        E.arc(0, 0, 1, 0, TAU)
        E.restore()
        E.fill()
    f.circle(0, -38, 6)
    f.poly([(-5, -32), (5, -32), (3, -10), (-3, -10)])
    f.line([(-2, -10), (-4, 6)], 2.5)
    f.line([(2, -10), (4, 6)], 2.5)
    f.glow_circle(0, -20, 12, col, 0.25)
    f.done()


def homunculus(sc, cx, gy, h, o=(), facing=None):
    f = Fig(sc, cx, gy, h, facing)
    f.ellipse(0, -30, 20, 24)
    f.circle(6, -60, 13)
    f.line([(-14, -34), (-26, -14)], 6)
    f.line([(14, -34), (24, -14)], 6)
    f.line([(-8, -10), (-12, 0)], 7)
    f.line([(8, -10), (12, 0)], 7)
    for k in range(5):
        f.poly([(-18 + k * 9, -50), (-14 + k * 9, -42), (-22 + k * 9, -42)])
    f.glow_circle(11, -62, 2.2, (0.9, 1, 0.4))
    f.glow_circle(2, -62, 1.8, (0.9, 1, 0.4))
    f.done()
