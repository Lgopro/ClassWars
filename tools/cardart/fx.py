"""Structures, objects and spell effects."""
import math

from engine import mix, W, H
from humans import Fig, flame, human, blade, axe
from beasts import bolt, gear_shape

TAU = math.tau


# ------------------------------------------------------------------ structures (Fig units, ground at 0)
def tower(sc, cx, gy, h, o=(), facing=1):
    o = set(o)
    f = Fig(sc, cx, gy, h, facing)
    r = sc.rng
    f.poly([(-22, 0), (-18, -90), (18, -90), (22, 0)])
    f.poly([(-26, -90), (26, -90), (26, -100), (-26, -100)])
    for k in range(5):
        f.S.rectangle(-26 + k * 11, -108, 7, 9)
        f.S.fill()
    if "roof" in o:
        f.poly([(-28, -100), (28, -100), (0, -140)])
    if "fire" in o:
        for k in range(9):
            flame(f, r.uniform(-16, 16), -106 - r.uniform(0, 10), r.uniform(5, 10))
        f.glow_circle(0, -118, 22, (1, 0.7, 0.3), 0.25)
    col = (1, 0.8, 0.45)
    for k in range(r.randint(2, 4)):
        wy = -r.uniform(20, 80)
        wx = r.uniform(-10, 10)
        f.glow_poly([(wx - 2.5, wy), (wx + 2.5, wy), (wx + 2.5, wy - 7), (wx, wy - 9), (wx - 2.5, wy - 7)], col)
    if "gate" in o:
        f.glow_poly([(-8, 0), (8, 0), (8, -18), (0, -26), (-8, -18)], col, 0.8)
    f.done()


def fortress(sc, cx, gy, h, o=(), facing=1):
    f = Fig(sc, cx, gy, h, facing)
    r = sc.rng
    f.poly([(-80, 0), (-80, -46), (80, -46), (80, 0)])
    for k in range(16):
        f.S.rectangle(-80 + k * 10, -52, 6, 6)
        f.S.fill()
    for x in (-80, -30, 30, 80):
        th = 80 if abs(x) == 80 else 96
        f.poly([(x - 14, 0), (x - 12, -th), (x + 12, -th), (x + 14, 0)])
        f.poly([(x - 16, -th), (x + 16, -th), (x, -th - 30)])
        f.line([(x, -th - 30), (x, -th - 44)], 1.4)
        f.poly([(x, -th - 44), (x + 12, -th - 40), (x, -th - 36)])
    col = (1, 0.8, 0.45)
    f.glow_poly([(-12, 0), (12, 0), (12, -26), (0, -34), (-12, -26)], col, 0.85)
    for k in range(6):
        x = r.choice([-80, -30, 30, 80]) + r.uniform(-4, 4)
        y = -r.uniform(40, 80)
        f.glow_poly([(x - 2, y), (x + 2, y), (x + 2, y - 6), (x - 2, y - 6)], col)
    f.done()


def temple(sc, cx, gy, h, o=(), facing=1):
    f = Fig(sc, cx, gy, h, facing)
    f.poly([(-70, 0), (70, 0), (66, -8), (-66, -8)])
    f.poly([(-62, -8), (62, -8), (58, -14), (-58, -14)])
    for k in range(6):
        x = -50 + k * 20
        f.poly([(x - 5, -14), (x + 5, -14), (x + 4, -70), (x - 4, -70)])
    f.poly([(-62, -70), (62, -70), (62, -78), (-62, -78)])
    f.poly([(-66, -78), (66, -78), (0, -104)])
    col = mix(sc.light, (1, 0.95, 0.7), 0.5)
    E = f.B
    for k in range(5):
        x = -40 + k * 20
        E.set_source_rgba(*col, 0.65)
        E.rectangle(x - 5, -68, 10, 54)
        E.fill()
    f.back_circle(0, -40, 10, (1, 1, 0.95), 0.9)
    # beam upwards
    E.set_source_rgba(*col, 0.35)
    E.move_to(-10, -100)
    E.line_to(10, -100)
    E.line_to(30, -260)
    E.line_to(-30, -260)
    E.close_path()
    E.fill()
    f.done()


def stone_wall(sc, cx, gy, h, o=(), facing=1):
    o = set(o)
    f = Fig(sc, cx, gy, h, facing)
    r = sc.rng
    f.poly([(-120, 0), (-120, -60), (120, -60), (120, 0)])
    for k in range(20):
        f.S.rectangle(-120 + k * 12, -68, 7, 8)
        f.S.fill()
    L = mix(sc.light, (1, 1, 1), 0.2)
    for row in range(4):
        y = -14 - row * 14
        f.glow_line([(-118, y), (118, y)], 0.6, L, 0.35)
        for k in range(10):
            x = -118 + (k + 0.5 * (row % 2)) * 24
            f.glow_line([(x, y), (x, y + 14)], 0.6, L, 0.3)
    if "glow" in o:
        f.glow_line([(-120, -60), (120, -60)], 2, L, 0.9)
    f.done()


def thorn_wall(sc, cx, gy, h, o=(), facing=1):
    f = Fig(sc, cx, gy, h, facing)
    r = sc.rng
    S = f.S
    for k in range(14):
        S.set_line_width(r.uniform(3, 6))
        x0 = r.uniform(-130, 130)
        S.move_to(x0, 0)
        S.curve_to(x0 + r.uniform(-40, 40), -30, x0 + r.uniform(-50, 50), -50, x0 + r.uniform(-60, 60), -r.uniform(50, 80))
        S.stroke()
    for k in range(70):
        x, y = r.uniform(-130, 130), -r.uniform(0, 75)
        a = r.uniform(0, TAU)
        f.poly([(x - 1.5, y), (x + math.cos(a) * 7, y + math.sin(a) * 7), (x + 1.5, y + 1)])
    for k in range(6):
        f.glow_circle(r.uniform(-100, 100), -r.uniform(20, 70), 2.2, (1, 0.4, 0.6))
    f.done()


def well(sc, cx, gy, h, o=(), facing=1):
    f = Fig(sc, cx, gy, h, facing)
    f.poly([(-36, 0), (-36, -30), (36, -30), (36, 0)])
    f.ellipse(0, -30, 38, 8)
    for s in (-1, 1):
        f.line([(s * 30, -30), (s * 30, -80)], 4)
    f.poly([(-42, -78), (42, -78), (0, -100)])
    f.line([(0, -78), (0, -50)], 1)
    col = mix(sc.light, (1, 1, 0.9), 0.5)
    f.glow_circle(0, -32, 26, col, 0.85)
    E = f.B
    E.set_source_rgba(*col, 0.4)
    E.move_to(-24, -34)
    E.line_to(24, -34)
    E.line_to(40, -220)
    E.line_to(-40, -220)
    E.close_path()
    E.fill()
    for k in range(10):
        f.glow_circle(sc.rng.uniform(-24, 24), -40 - sc.rng.uniform(0, 100), sc.rng.uniform(1, 2.5), (1, 1, 1))
    f.done()


def ballista(sc, cx, gy, h, o=(), facing=1, catapult=False):
    f = Fig(sc, cx, gy, h, facing)
    for s in (-1, 1):
        f.S.arc(s * 30, -12, 12, 0, TAU)
        f.S.fill()
    f.poly([(-44, -12), (44, -12), (40, -24), (-40, -24)])
    if catapult:
        f.line([(-10, -24), (-30, -90)], 6)
        f.poly([(-44, -100), (-20, -100), (-24, -84), (-40, -84)])
        f.circle(-32, -104, 8)
        f.line([(0, -24), (-10, -60)], 5)
    else:
        f.line([(-10, -24), (0, -44)], 5)
        f.line([(-40, -44), (44, -54)], 4)
        S = f.S
        S.set_line_width(3)
        S.move_to(30, -80)
        S.curve_to(46, -64, 46, -40, 30, -24)
        S.stroke()
        S.set_line_width(0.8)
        S.move_to(30, -80)
        S.line_to(-20, -50)
        S.line_to(30, -24)
        S.stroke()
        f.poly([(44, -57), (56, -54), (44, -50)])
    f.done()


def cauldron(sc, cx, gy, h, o=(), facing=1, col=(0.5, 1, 0.4)):
    o = set(o)
    f = Fig(sc, cx, gy, h, facing)
    r = sc.rng
    for k in range(9):
        flame(f, r.uniform(-30, 30), -4, r.uniform(4, 8))
    for s in (-1, 1):
        f.line([(s * 30, -14), (s * 36, 0)], 4)
    S = f.S
    S.move_to(-46, -64)
    S.curve_to(-56, -20, -30, -10, 0, -10)
    S.curve_to(30, -10, 56, -20, 46, -64)
    S.close_path()
    S.fill()
    f.ellipse(0, -64, 48, 9)
    E = f.E
    cols = [col] if "chaos" not in o else [(1, 0.4, 0.6), (0.4, 0.8, 1), (0.6, 1, 0.4), (1, 0.85, 0.3)]
    f.glow_circle(0, -66, 40, cols[0], 0.3)
    E.set_source_rgba(*cols[0], 1)
    E.save()
    E.translate(0, -66)
    E.scale(42, 6.5)
    E.arc(0, 0, 1, 0, TAU)
    E.restore()
    E.fill()
    for k in range(14):
        c = r.choice(cols)
        f.glow_circle(r.uniform(-30, 30), -70 - r.uniform(0, 60) ** 1.1, r.uniform(1.5, 5), c, 0.85)
    if "living" in o:
        f.glow_circle(-14, -40, 3.5, (1, 0.9, 0.3))
        f.glow_circle(14, -40, 3.5, (1, 0.9, 0.3))
        for s in (-1, 1):
            f.line([(s * 46, -50), (s * 70, -70), (s * 76, -90)], 7)
    f.done()


def potion(sc, cx, gy, h, o=(), facing=1, col=(1, 0.3, 0.4), shape="round"):
    f = Fig(sc, cx, gy, h, facing)
    r = sc.rng
    # table
    f.poly([(-120, 0), (120, 0), (120, -6), (-120, -6)])
    if shape == "round":
        f.circle(0, -40, 34)
        f.poly([(-9, -70), (9, -70), (9, -96), (-9, -96)])
        f.poly([(-13, -96), (13, -96), (11, -106), (-11, -106)])
        E = f.E
        E.set_source_rgba(*col, 0.95)
        E.move_to(-30, -40)
        E.arc_negative(0, -40, 30, math.pi, 0)
        E.close_path()
        E.fill()
        E.set_source_rgba(*mix(col, (1, 1, 1), 0.4), 0.8)
        E.save()
        E.translate(0, -40)
        E.scale(30, 5)
        E.arc(0, 0, 1, 0, TAU)
        E.restore()
        E.fill()
        f.glow_line([(-20, -62), (-26, -46)], 2, (1, 1, 1), 0.6)
    elif shape == "tall":
        f.poly([(-20, -6), (20, -6), (20, -70), (8, -84), (8, -104), (-8, -104), (-8, -84), (-20, -70)])
        f.glow_poly([(-16, -8), (16, -8), (16, -56), (-16, -56)], col)
        f.glow_line([(-13, -60), (-13, -20)], 1.6, (1, 1, 1), 0.5)
    else:  # flat triangle flask
        f.poly([(-36, -6), (36, -6), (8, -70), (8, -100), (-8, -100), (-8, -70)])
        f.glow_poly([(-30, -9), (30, -9), (16, -40), (-16, -40)], col)
    for k in range(10):
        f.glow_circle(r.uniform(-14, 14), -60 - r.uniform(0, 60), r.uniform(1, 3), mix(col, (1, 1, 1), 0.3), 0.8)
    # extra smaller bottles
    if "extra" in set(o):
        for s in (-1, 1):
            x = s * 70
            f.circle(x, -16, 12)
            f.poly([(x - 3, -26), (x + 3, -26), (x + 3, -40), (x - 3, -40)])
            f.glow_circle(x, -13, 8, mix(col, (0.5, 0.8, 1), 0.5 + s * 0.3), 0.9)
    f.done()


def book_open(sc, cx, gy, h, o=(), facing=1, col=None):
    f = Fig(sc, cx, gy, h, facing)
    r = sc.rng
    col = col or mix(sc.light, (0.7, 0.85, 1), 0.5)
    f.poly([(-120, 0), (120, 0), (120, -6), (-120, -6)])  # lectern/table
    f.poly([(-60, -10), (0, -2), (60, -10), (60, -20), (0, -12), (-60, -20)])
    f.glow_poly([(-56, -20), (0, -12), (56, -20), (52, -42), (0, -34), (-52, -42)], col, 0.9)
    for k in range(5):
        f.glow_line([(-46, -26 - k * 3), (-8, -21 - k * 3)], 0.6, (0.2, 0.2, 0.4), 0.6)
    for k in range(16):
        x = r.uniform(-50, 50)
        y = -44 - r.uniform(0, 80)
        f.glow_circle(x, y, r.uniform(1, 2.6), col)
    # floating runes
    for k in range(5):
        x, y = r.uniform(-50, 50), -60 - r.uniform(0, 60)
        rune(f, x, y, 5, col, r)
    f.done()


def rune(f, x, y, s, col, r):
    pts = [(x + r.uniform(-s, s), y + r.uniform(-s, s)) for _ in range(3)]
    f.glow_line(pts, 1.1, col)


def scroll(sc, cx, gy, h, o=(), facing=1, col=None):
    f = Fig(sc, cx, gy, h, facing)
    r = sc.rng
    col = col or mix(sc.light, (1, 0.9, 0.6), 0.5)
    f.ellipse(-50, -60, 6, 34)
    f.ellipse(50, -60, 6, 34)
    f.glow_poly([(-48, -92), (48, -92), (48, -28), (-48, -28)], mix(col, (0.9, 0.8, 0.6), 0.5), 0.75)
    for k in range(6):
        y = -84 + k * 10
        x = -38
        while x < 34:
            w = r.uniform(4, 10)
            f.glow_line([(x, y), (x + w, y)], 1.0, (0.25, 0.15, 0.1), 0.8)
            x += w + 3
    for k in range(8):
        f.glow_circle(r.uniform(-50, 50), -100 - r.uniform(0, 50), r.uniform(1, 2.5), col)
    f.done()


def scales_big(sc, cx, gy, h, o=(), facing=1):
    f = Fig(sc, cx, gy, h, facing)
    f.poly([(-20, 0), (20, 0), (8, -8), (-8, -8)])
    f.line([(0, -8), (0, -110)], 4)
    f.line([(-60, -100), (60, -112)], 3)
    for s, dy in ((-1, 0), (1, -12)):
        x = s * 60
        f.line([(x, -100 + dy), (x - 14, -56 + dy)], 1)
        f.line([(x, -100 + dy), (x + 14, -56 + dy)], 1)
        f.ellipse(x, -54 + dy, 20, 5)
    col = (1, 0.92, 0.6)
    f.glow_circle(0, -114, 6, col)
    f.glow_circle(-60, -60, 5, (1, 0.9, 0.5), 0.7)
    f.done()


def mirror(sc, cx, gy, h, o=(), facing=1):
    f = Fig(sc, cx, gy, h, facing)
    S = f.S
    f.ellipse(0, -66, 30, 46)
    f.line([(-14, -20), (-24, 0)], 3)
    f.line([(14, -20), (24, 0)], 3)
    col = mix(sc.light, (0.8, 0.9, 1), 0.5)
    E = f.E
    E.set_source_rgba(*col, 0.85)
    E.save()
    E.translate(0, -66)
    E.scale(24, 39)
    E.arc(0, 0, 1, 0, TAU)
    E.restore()
    E.fill()
    f.glow_line([(-12, -90), (6, -40)], 2.4, (1, 1, 1), 0.7)
    f.glow_line([(-4, -98), (12, -60)], 1.2, (1, 1, 1), 0.6)
    f.done()


def helix(sc, cx, cy, s, o=(), facing=1):
    f = Fig(sc, cx, cy, s, facing)
    c1, c2 = (0.5, 1, 0.5), (0.9, 0.5, 1)
    for i in range(40):
        t = i / 39
        y = -90 + t * 180
        a = t * TAU * 1.6
        x1, x2 = math.sin(a) * 28, -math.sin(a) * 28
        if i % 3 == 0:
            f.glow_line([(x1, y), (x2, y)], 1.2, (1, 1, 1), 0.5)
        f.glow_circle(x1, y, 3.4, c1)
        f.glow_circle(x2, y, 3.4, c2)
    f.done()


def ritual_circle(sc, cx, gy, w, col, o=(), facing=1):
    f = Fig(sc, cx, gy, w, facing)
    r = sc.rng
    E = f.E
    for k, rr in enumerate((1.0, 0.82)):
        E.set_source_rgba(*col, 0.95)
        E.set_line_width(2.2 - k * 0.8)
        E.save()
        E.scale(1, 0.28)
        E.arc(0, -10, 60 * rr, 0, TAU)
        E.restore()
        E.stroke()
    # pentagram
    pts = []
    for k in range(5):
        a = -math.pi / 2 + k * 2 * TAU / 5
        pts.append((math.cos(a) * 48, -2.8 + math.sin(a) * 48 * 0.28))
    f.glow_line(pts + [pts[0]], 1.4, col, 0.9)
    for k in range(10):
        a = k / 10 * TAU
        rune(f, math.cos(a) * 54, -2.8 + math.sin(a) * 54 * 0.28, 2.5, col, r)
    # light column
    E = f.B
    E.set_source_rgba(*col, 0.35)
    E.move_to(-56, -2)
    E.line_to(56, -2)
    E.line_to(40, -200)
    E.line_to(-40, -200)
    E.close_path()
    E.fill()
    if "candles" in set(o):
        for k in range(6):
            a = k / 6 * TAU + 0.3
            x, y = math.cos(a) * 66, -2.8 + math.sin(a) * 66 * 0.28
            f.poly([(x - 1.6, y), (x + 1.6, y), (x + 1.6, y - 8), (x - 1.6, y - 8)])
            flame(f, x, y - 10, 1.8)
    f.done()


def dome(sc, cx, gy, w, col, facing=1):
    f = Fig(sc, cx, gy, w, facing)
    E = f.E
    E.set_source_rgba(*col, 0.22)
    E.arc(0, 0, 70, math.pi, TAU)
    E.fill()
    E.set_source_rgba(*col, 0.95)
    E.set_line_width(2.4)
    E.arc(0, 0, 70, math.pi, TAU)
    E.stroke()
    E.set_line_width(0.8)
    for k in range(1, 6):
        a = math.pi + k * math.pi / 6
        E.move_to(0, -70)
        E.curve_to(math.cos(a) * 40, -60, math.cos(a) * 64, -30, math.cos(a) * 70, 0)
        E.stroke()
    E.save()
    E.scale(1, 0.4)
    for k in (25, 50):
        E.arc(0, -k * 1.6, math.sqrt(70 ** 2 - k ** 2), 0, math.pi)
    E.restore()
    E.stroke()
    f.done()


def feast(sc, cx, gy, h, o=(), facing=1):
    f = Fig(sc, cx, gy, h, facing)
    r = sc.rng
    f.poly([(-110, -30), (110, -30), (110, -38), (-110, -38)])
    for x in (-100, 100):
        f.line([(x, -30), (x, 0)], 4)
    # food: roast, loaves, goblets, fruit bowl
    f.ellipse(-50, -48, 22, 12)
    f.line([(-70, -44), (-78, -54)], 3)
    f.ellipse(10, -44, 14, 7)
    f.ellipse(30, -44, 12, 6)
    for x in (-10, 60):
        f.poly([(x - 4, -38), (x + 4, -38), (x + 1, -48), (x + 6, -60), (x - 6, -60), (x - 1, -48)])
    for k in range(6):
        f.circle(84 + r.uniform(-10, 10), -46 - r.uniform(0, 8), 5)
    for k in range(4):
        x = -90 + k * 52
        f.poly([(x - 2, -38), (x + 2, -38), (x + 2, -52), (x - 2, -52)])
        flame(f, x, -54, 2.2)
    f.back_circle(0, -50, 70, (1, 0.75, 0.4), 0.3)
    f.done()


def shield_item(sc, cx, cy, s, o=(), facing=1, col=None):
    o = set(o)
    f = Fig(sc, cx, cy, s, facing)
    col = col or mix(sc.light, (1, 1, 1), 0.3)
    f.poly([(-40, -50), (40, -50), (38, 0), (0, 50), (-38, 0)])
    f.glow_line([(-40, -50), (40, -50), (38, 0), (0, 50), (-38, 0), (-40, -50)], 2.2, col, 0.85)
    f.glow_line([(0, -42), (0, 36)], 3, col, 0.8)
    f.glow_line([(-30, -14), (30, -14)], 3, col, 0.8)
    if "glow" in o:
        f.glow_circle(0, 0, 60, col, 0.2)
    f.done()


# ------------------------------------------------------------------ spell effects (absolute canvas coords)
def fx_fireball(sc, col=(1, 0.5, 0.15), core=(1, 0.95, 0.7), target=None, size=24):
    r = sc.rng
    E = sc.E
    x1, y1 = r.uniform(150, 210), r.uniform(80, 110)
    ang = math.atan2(1, r.choice([-1.2, 1.2]))
    dx, dy = -math.cos(ang), -math.sin(ang)
    for i in range(60):
        t = i / 59
        x = x1 + dx * t * 200
        y = y1 + dy * t * 200
        rad = size * (1 - t) * 0.9 + 2
        E.set_source_rgba(*mix(col, (0.3, 0.05, 0), t), 0.35 * (1 - t))
        E.arc(x + r.uniform(-1.5, 1.5), y + r.uniform(-1.5, 1.5), rad, 0, TAU)
        E.fill()
    E.set_source_rgba(*col, 1)
    E.arc(x1, y1, size, 0, TAU)
    E.fill()
    E.set_source_rgba(*core, 1)
    E.arc(x1, y1, size * 0.55, 0, TAU)
    E.fill()
    return x1, y1


def fx_meteors(sc, n=4, col=(1, 0.55, 0.15)):
    r = sc.rng
    E = sc.E
    S = sc.S
    for k in range(n):
        x1, y1 = r.uniform(40, 330), r.uniform(30, 150)
        s = r.uniform(5, 12)
        for i in range(44):
            t = i / 43
            E.set_source_rgba(*mix(col, (0.4, 0.1, 0), t), 0.32 * (1 - t))
            E.arc(x1 - t * 90, y1 - t * 70, s * (1 - t * 0.6), 0, TAU)
            E.fill()
        S.arc(x1, y1, s * 0.8, 0, TAU)
        S.fill()
        E.set_source_rgba(1, 0.9, 0.6, 1)
        E.set_line_width(1.6)
        E.arc(x1, y1, s * 0.8, math.pi * 0.9, math.pi * 1.7)
        E.stroke()


def fx_explosion(sc, x, y, s, col=(1, 0.55, 0.15)):
    r = sc.rng
    E = sc.E
    for k in range(18):
        a = r.uniform(0, TAU)
        d = r.uniform(0.2, 1.0) * s
        E.set_source_rgba(*mix(col, (1, 1, 0.8), r.random() * 0.5), 0.85)
        E.arc(x + math.cos(a) * d * 0.6, y + math.sin(a) * d * 0.5, s * r.uniform(0.2, 0.45), 0, TAU)
        E.fill()
    E.set_source_rgba(1, 1, 0.9, 1)
    E.arc(x, y, s * 0.3, 0, TAU)
    E.fill()
    for k in range(16):
        a = r.uniform(0, TAU)
        E.set_source_rgba(*col, 0.9)
        E.set_line_width(1.2)
        E.move_to(x + math.cos(a) * s * 0.4, y + math.sin(a) * s * 0.4)
        E.line_to(x + math.cos(a) * s * r.uniform(1.0, 1.6), y + math.sin(a) * s * r.uniform(1.0, 1.6))
        E.stroke()


def fx_pillar(sc, x, gy, w, col, top=0, behind=False):
    E = sc.B if behind else sc.E
    r = sc.rng
    E.set_source_rgba(*col, 0.5)
    E.move_to(x - w, gy)
    E.line_to(x + w, gy)
    E.line_to(x + w * 0.7, top)
    E.line_to(x - w * 0.7, top)
    E.close_path()
    E.fill()
    E.set_source_rgba(1, 1, 0.95, 0.9)
    E.move_to(x - w * 0.35, gy)
    E.line_to(x + w * 0.35, gy)
    E.line_to(x + w * 0.2, top)
    E.line_to(x - w * 0.2, top)
    E.close_path()
    E.fill()
    E.set_source_rgba(*col, 0.8)
    E.save()
    E.translate(x, gy)
    E.scale(w * 2.4, w * 0.5)
    E.arc(0, 0, 1, 0, TAU)
    E.restore()
    E.fill()


def fx_flames_ground(sc, x0, x1, gy, hmax, col=(1, 0.5, 0.12)):
    r = sc.rng

    class _F:
        E = sc.E
    f = _F()
    n = int((x1 - x0) / 5)
    for k in range(n):
        x = r.uniform(x0, x1)
        mid = 1 - abs((x - (x0 + x1) / 2) / ((x1 - x0) / 2 + 1))
        flame(f, x, gy - r.uniform(0, 6), r.uniform(4, 6 + hmax * mid), col)


def fx_lightning(sc, x0, y0, x1, y1, col=(0.75, 0.85, 1), branches=2, w=1.8):
    r = sc.rng
    pts = [(x0, y0)]
    seg = 12
    for i in range(1, seg):
        t = i / seg
        pts.append((x0 + (x1 - x0) * t + r.uniform(-14, 14), y0 + (y1 - y0) * t + r.uniform(-4, 4)))
    pts.append((x1, y1))
    E = sc.E
    for ww, a, c in ((w * 5, 0.25, col), (w * 2.2, 0.6, col), (w, 1.0, (1, 1, 1))):
        E.set_source_rgba(*c, a)
        E.set_line_width(ww)
        E.move_to(*pts[0])
        for p in pts[1:]:
            E.line_to(*p)
        E.stroke()
    for b in range(branches):
        i = r.randint(2, seg - 3)
        bx, by = pts[i]
        fx_lightning(sc, bx, by, bx + r.uniform(-50, 50), by + r.uniform(20, 50), col, 0, w * 0.6)
    return pts


def fx_shards(sc, cx, cy, n, s, col=(0.7, 0.93, 1), spread=60):
    r = sc.rng
    E = sc.E
    for k in range(n):
        a = r.uniform(0, TAU)
        d = r.uniform(0, spread)
        x, y = cx + math.cos(a) * d, cy + math.sin(a) * d * 0.6
        ss = s * r.uniform(0.5, 1.2)
        ang = r.uniform(0, TAU)
        ca, sa = math.cos(ang), math.sin(ang)
        pts = [(x + ca * ss * 1.8, y + sa * ss * 1.8), (x - sa * ss * 0.4, y + ca * ss * 0.4), (x - ca * ss * 0.8, y - sa * ss * 0.8), (x + sa * ss * 0.4, y - ca * ss * 0.4)]
        E.set_source_rgba(*col, 0.9)
        E.move_to(*pts[0])
        for p in pts[1:]:
            E.line_to(*p)
        E.close_path()
        E.fill()


def fx_ice_spikes(sc, cx, gy, n, hmax, col=(0.7, 0.93, 1), spread=150):
    r = sc.rng
    E = sc.E
    for k in range(n):
        x = cx + r.uniform(-spread, spread)
        hh = hmax * r.uniform(0.3, 1.0) * (1 - abs(x - cx) / (spread * 1.3))
        w = hh * r.uniform(0.15, 0.25)
        lean = r.uniform(-0.3, 0.3) * hh
        E.set_source_rgba(*col, 0.85)
        E.move_to(x - w, gy)
        E.line_to(x + lean, gy - hh)
        E.line_to(x + w, gy)
        E.close_path()
        E.fill()
        E.set_source_rgba(1, 1, 1, 0.6)
        E.move_to(x - w * 0.2, gy)
        E.line_to(x + lean, gy - hh)
        E.line_to(x + w * 0.2, gy)
        E.close_path()
        E.fill()


def fx_arrows(sc, n, x0, x1, y0, y1, ang, length=22, glow=None):
    r = sc.rng
    S = sc.S
    for k in range(n):
        x, y = r.uniform(x0, x1), r.uniform(y0, y1)
        a = ang + r.uniform(-0.08, 0.08)
        ca, sa = math.cos(a), math.sin(a)
        L = length * r.uniform(0.85, 1.15)
        S.set_line_width(1.1)
        S.move_to(x, y)
        S.line_to(x + ca * L, y + sa * L)
        S.stroke()
        tx, ty = x + ca * L, y + sa * L
        S.move_to(tx + ca * 5, ty + sa * 5)
        S.line_to(tx - sa * 2.2, ty + ca * 2.2)
        S.line_to(tx + sa * 2.2, ty - ca * 2.2)
        S.close_path()
        S.fill()
        S.move_to(x, y)
        S.line_to(x - sa * 2.5 - ca * 4, y + ca * 2.5 - sa * 4)
        S.line_to(x + ca * 4, y + sa * 4)
        S.line_to(x + sa * 2.5 - ca * 4, y - ca * 2.5 - sa * 4)
        S.close_path()
        S.fill()
        if glow:
            E = sc.E
            E.set_source_rgba(*glow, 0.7)
            E.set_line_width(1.2)
            E.move_to(x - ca * 30, y - sa * 30)
            E.line_to(x, y)
            E.stroke()


def fx_rays_down(sc, cx, w, col, gy=None, a=0.45):
    gy = gy or sc.ground_y
    E = sc.B
    E.set_source_rgba(*col, a)
    E.move_to(cx - w * 0.4, -10)
    E.line_to(cx + w * 0.4, -10)
    E.line_to(cx + w, gy)
    E.line_to(cx - w, gy)
    E.close_path()
    E.fill()
    E.set_source_rgba(*mix(col, (1, 1, 1), 0.6), a * 1.2)
    E.move_to(cx - w * 0.12, -10)
    E.line_to(cx + w * 0.12, -10)
    E.line_to(cx + w * 0.3, gy)
    E.line_to(cx - w * 0.3, gy)
    E.close_path()
    E.fill()


def fx_drops(sc, n, col, x0=0, x1=W, y0=0, y1=None, s=2.2):
    r = sc.rng
    y1 = y1 or sc.ground_y
    E = sc.E
    for k in range(n):
        x, y = r.uniform(x0, x1), r.uniform(y0, y1)
        ss = s * r.uniform(0.6, 1.2)
        E.set_source_rgba(*col, 0.9)
        E.move_to(x, y - ss * 2.6)
        E.curve_to(x + ss, y - ss * 0.6, x + ss, y + ss, x, y + ss)
        E.curve_to(x - ss, y + ss, x - ss, y - ss * 0.6, x, y - ss * 2.6)
        E.fill()


def fx_nova(sc, cx, cy, rad, col, behind=False):
    E = sc.B if behind else sc.E
    r = sc.rng
    for k in range(3):
        E.set_source_rgba(*col, 0.9 - k * 0.25)
        E.set_line_width(4 - k)
        E.save()
        E.translate(cx, cy)
        E.scale(1, 0.45)
        E.arc(0, 0, rad * (1 - k * 0.18), 0, TAU)
        E.restore()
        E.stroke()
    E.set_source_rgba(*col, 0.25)
    E.arc(cx, cy, rad * 0.55, 0, TAU)
    E.fill()
    E.set_source_rgba(1, 1, 1, 0.95)
    E.arc(cx, cy, rad * 0.16, 0, TAU)
    E.fill()
    for k in range(24):
        a = k / 24 * TAU + r.uniform(-0.05, 0.05)
        E.set_source_rgba(*col, 0.8)
        E.set_line_width(1.2)
        E.move_to(cx + math.cos(a) * rad * 0.2, cy + math.sin(a) * rad * 0.2)
        E.line_to(cx + math.cos(a) * rad * r.uniform(0.6, 1.2), cy + math.sin(a) * rad * r.uniform(0.35, 0.6))
        E.stroke()


def fx_beam(sc, x0, y0, x1, y1, col, w=3, wobble=6):
    r = sc.rng
    E = sc.E
    pts = []
    for i in range(20):
        t = i / 19
        pts.append((x0 + (x1 - x0) * t, y0 + (y1 - y0) * t + math.sin(t * 9 + r.uniform(0, 1)) * wobble * math.sin(t * math.pi)))
    for ww, a, c in ((w * 4, 0.25, col), (w * 1.8, 0.6, col), (w * 0.7, 1.0, (1, 1, 1))):
        E.set_source_rgba(*c, a)
        E.set_line_width(ww)
        E.move_to(*pts[0])
        for p in pts[1:]:
            E.line_to(*p)
        E.stroke()


def fx_swirl(sc, cx, cy, rad, col, n=3):
    E = sc.E
    r = sc.rng
    for k in range(n):
        E.set_source_rgba(*col, 0.85 - k * 0.2)
        E.set_line_width(2.2 - k * 0.5)
        a0 = r.uniform(0, TAU)
        for i in range(60):
            t = i / 59
            a = a0 + t * TAU * 1.4
            rr = rad * (0.2 + t * 0.8) * (1 - k * 0.15)
            x, y = cx + math.cos(a) * rr, cy + math.sin(a) * rr * 0.55
            if i == 0:
                E.move_to(x, y)
            else:
                E.line_to(x, y)
        E.stroke()


def fx_fireworks(sc, cx, cy, rad, col):
    E = sc.E
    r = sc.rng
    for k in range(26):
        a = k / 26 * TAU
        L = rad * r.uniform(0.7, 1.0)
        E.set_source_rgba(*col, 0.9)
        E.set_line_width(1.2)
        E.move_to(cx + math.cos(a) * L * 0.3, cy + math.sin(a) * L * 0.3)
        E.line_to(cx + math.cos(a) * L, cy + math.sin(a) * L)
        E.stroke()
        E.arc(cx + math.cos(a) * L, cy + math.sin(a) * L + 2, 1.4, 0, TAU)
        E.fill()
    E.set_source_rgba(1, 1, 0.9, 1)
    E.arc(cx, cy, 3, 0, TAU)
    E.fill()


def fx_cracks(sc, cx, gy, col=(1, 0.5, 0.15), n=6):
    r = sc.rng
    E = sc.E
    S = sc.S
    for k in range(n):
        x = cx + r.uniform(-30, 30)
        y = gy + 4
        pts = [(x, y)]
        a = r.uniform(-math.pi, 0) if r.random() < 0.3 else r.choice([0.1, math.pi - 0.1])
        for i in range(6):
            x += math.cos(a) * r.uniform(10, 26)
            y += r.uniform(0, 5)
            a += r.uniform(-0.5, 0.5)
            pts.append((x, y))
        for ww, aa in ((5, 0.4), (2, 1.0)):
            E.set_source_rgba(*col, aa)
            E.set_line_width(ww)
            E.move_to(*pts[0])
            for p in pts[1:]:
                E.line_to(*p)
            E.stroke()
    # flying rocks
    for k in range(9):
        x, y = cx + r.uniform(-120, 120), gy - r.uniform(10, 90)
        s = r.uniform(2, 7)
        S.move_to(x - s, y)
        S.line_to(x, y - s)
        S.line_to(x + s, y + s * 0.3)
        S.line_to(x - s * 0.2, y + s)
        S.close_path()
        S.fill()


def fx_reticle(sc, cx, cy, rad, col):
    E = sc.E
    E.set_source_rgba(*col, 0.95)
    E.set_line_width(1.8)
    E.arc(cx, cy, rad, 0, TAU)
    E.stroke()
    E.set_line_width(1.2)
    E.arc(cx, cy, rad * 0.5, 0, TAU)
    E.stroke()
    for a in (0, math.pi / 2, math.pi, math.pi * 1.5):
        E.move_to(cx + math.cos(a) * rad * 0.65, cy + math.sin(a) * rad * 0.65)
        E.line_to(cx + math.cos(a) * rad * 1.35, cy + math.sin(a) * rad * 1.35)
    E.stroke()
    E.arc(cx, cy, 1.8, 0, TAU)
    E.fill()


def fx_missiles(sc, n, x0, y0, col):
    r = sc.rng
    E = sc.E
    for k in range(n):
        tx, ty = r.uniform(230, 340), r.uniform(50, 150)
        cx1, cy1 = (x0 + tx) / 2 + r.uniform(-40, 40), min(y0, ty) - r.uniform(30, 70)
        pts = []
        for i in range(30):
            t = i / 29
            x = (1 - t) ** 2 * x0 + 2 * (1 - t) * t * cx1 + t ** 2 * tx
            y = (1 - t) ** 2 * y0 + 2 * (1 - t) * t * cy1 + t ** 2 * ty
            pts.append((x, y))
        for i in range(len(pts) - 1):
            t = i / len(pts)
            E.set_source_rgba(*col, 0.15 + 0.6 * t)
            E.set_line_width(1 + t * 3)
            E.move_to(*pts[i])
            E.line_to(*pts[i + 1])
            E.stroke()
        E.set_source_rgba(1, 1, 1, 1)
        E.arc(tx, ty, 3.4, 0, TAU)
        E.fill()
        E.set_source_rgba(*col, 0.8)
        E.arc(tx, ty, 6, 0, TAU)
        E.fill()


def fx_hands_pray(sc, cx, gy, h, col):
    f = Fig(sc, cx, gy, h, 1)
    for s in (-1, 1):
        S = f.S
        S.move_to(0, 0)
        S.curve_to(s * 22, -6, s * 24, -36, s * 14, -58)
        S.line_to(s * 4, -104)
        S.curve_to(s * 2, -108, 0, -106, 0, -100)
        S.close_path()
        S.fill()
        # thumb
        S.move_to(s * 14, -40)
        S.curve_to(s * 26, -52, s * 24, -66, s * 16, -70)
        S.line_to(s * 10, -54)
        S.close_path()
        S.fill()
    f.glow_line([(0, -6), (0, -100)], 0.9, col, 0.8)
    for s in (-1, 1):
        for k in range(3):
            f.glow_line([(s * (6 + k * 3), -60 - k * 8), (s * (10 + k * 3), -46 - k * 8)], 0.5, col, 0.5)
    # sleeves
    f.poly([(-34, 4), (-4, -4), (-8, 40), (-40, 40)])
    f.poly([(34, 4), (4, -4), (8, 40), (40, 40)])
    f.back_circle(0, -60, 50, col, 0.45)
    for k in range(10):
        a = -math.pi / 2 + (k - 4.5) * 0.25
        f.back_line([(math.cos(a) * 50, -60 + math.sin(a) * 50), (math.cos(a) * 110, -60 + math.sin(a) * 110)], 1.4, col, 0.6)
    f.done()


def fx_fist(sc, cx, gy, h, col):
    f = Fig(sc, cx, gy, h, 1)
    f.poly([(-16, 10), (16, 10), (14, -50), (-14, -50)])
    f.poly([(-22, -50), (22, -50), (24, -86), (-20, -92)])
    for k in range(4):
        f.ellipse(-14 + k * 10, -90, 5.5, 7)
    f.ellipse(22, -66, 6, 12, 0.3)
    E = f.E
    for k in range(14):
        a = -math.pi / 2 + (k - 6.5) * 0.22
        f.back_line([(math.cos(a) * 46, -68 + math.sin(a) * 46), (math.cos(a) * 90, -68 + math.sin(a) * 90)], 2, col, 0.8)
    f.back_circle(0, -70, 40, col, 0.5)
    f.done()


def fx_net(sc, cx, cy, w, hgt):
    S = sc.S
    r = sc.rng
    S.set_line_width(1.1)
    n = 9
    for i in range(n + 1):
        t = i / n
        S.move_to(cx - w + t * 2 * w, cy - hgt)
        S.curve_to(cx - w + t * 2 * w + r.uniform(-6, 6), cy, cx - w * 1.1 + t * 2.2 * w, cy + hgt * 0.6, cx - w * 1.2 + t * 2.4 * w, cy + hgt)
        S.move_to(cx - w * (1 + t * 0.2), cy - hgt + t * 2 * hgt)
        S.curve_to(cx - w * 0.3, cy - hgt + t * 2 * hgt + 8, cx + w * 0.3, cy - hgt + t * 2 * hgt + 8, cx + w * (1 + t * 0.2), cy - hgt + t * 2 * hgt)
    S.stroke()
