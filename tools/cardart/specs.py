"""Per-card picture specs. Each spec: palette, biome, list of draw callables, extra settings."""
import math

from engine import mix, W, H
from humans import human, Fig, flame, blade, axe as axe_shape
from beasts import (quadruped, bird, dragon, serpent, gryphon, chimera, spider, slime, leech, treant, golem,
                    elemental, ghost, void_beast, egg, wisp, sprite, homunculus, gear_shape, bolt)
from fx import *  # noqa

TAU = math.tau


def G(sc):
    return sc.ground_y + 1


# ------------------------------------------------------------ shorthand builders
def hu(o, h=148, x=180, facing=None, dy=0):
    return lambda sc: human(sc, x, G(sc) + dy, h, o, facing)


def qd(kind, o=(), h=95, x=180, facing=None):
    return lambda sc: quadruped(sc, x, G(sc), h, kind, o, facing)


def imp(o=(), h=78, x=180, extra=()):
    return hu({"big_ears": 1, "horns": 1, "bat_wings": 1, "tail": 1, "hunched": 1, "slim": 1, **{k: 1 for k in o}}, h, x)


def demon(o=(), h=168, x=180):
    return hu({"bulky": 1, "horns": 1, "bat_wings": 1, "tail": 1, "small_head": 1, "spikes": 1, **{k: 1 for k in o}}, h, x)


def troop(n, h=60, x0=40, x1=320, o=("helmet", "spear"), skip=None, facing=None):
    def d(sc):
        for i in range(n):
            x = x0 + (x1 - x0) * i / max(1, n - 1)
            if skip and abs(x - skip[0]) < skip[1]:
                continue
            human(sc, x + sc.rng.uniform(-6, 6), G(sc), h * sc.rng.uniform(0.9, 1.05), set(o), facing)
    return d


def anvil(x=236, h=30):
    def d(sc):
        f = Fig(sc, x, G(sc), h, 1)
        f.poly([(-30, -30), (34, -30), (50, -40), (20, -42), (-34, -42)])
        f.poly([(-14, -30), (14, -30), (10, 0), (-10, 0)])
        f.done()
        for k in range(14):
            a = sc.rng.uniform(-2.6, -0.5)
            dd = sc.rng.uniform(8, 40)
            sc.E.set_source_rgba(1, 0.75, 0.3, 1)
            sc.E.arc(x - 10 + math.cos(a) * dd, G(sc) - h * 0.45 + math.sin(a) * dd * 0.6, sc.rng.uniform(0.6, 1.3), 0, TAU)
            sc.E.fill()
    return d


def moon(x=None, y=None, r=18, col=(1, 0.97, 0.85)):
    def d(sc):
        cx = x if x is not None else sc.light_pos[0]
        cy = y if y is not None else sc.light_pos[1] - 25
        sc.B.set_source_rgba(*col, 1)
        sc.B.arc(cx, cy, r, 0, TAU)
        sc.B.fill()
    return d


def sun(r=26, col=(1, 0.92, 0.6)):
    def d(sc):
        cx, cy = sc.light_pos
        sc.B.set_source_rgba(*col, 0.95)
        sc.B.arc(cx, cy - 10, r, 0, TAU)
        sc.B.fill()
    return d


def aura(x=180, y=110, r=50, col=None, a=0.4):
    def d(sc):
        c = col or sc.light
        sc.B.set_source_rgba(*c, a)
        sc.B.arc(x, y, r, 0, TAU)
        sc.B.fill()
    return d


def sparkles(n=20, col=None, x0=60, x1=300, y0=20, y1=170):
    def d(sc):
        c = col or mix(sc.light, (1, 1, 1), 0.5)
        for k in range(n):
            x, y = sc.rng.uniform(x0, x1), sc.rng.uniform(y0, y1)
            s = sc.rng.uniform(1.5, 4)
            sc.E.set_source_rgba(*c, 0.95)
            sc.E.move_to(x - s, y)
            sc.E.line_to(x, y - s * 0.25)
            sc.E.line_to(x + s, y)
            sc.E.line_to(x, y + s * 0.25)
            sc.E.close_path()
            sc.E.move_to(x, y - s)
            sc.E.line_to(x + s * 0.25, y)
            sc.E.line_to(x, y + s)
            sc.E.line_to(x - s * 0.25, y)
            sc.E.close_path()
            sc.E.fill()
    return d


def wind(n=4, col=None, cx=180, cy=100):
    def d(sc):
        c = col or mix(sc.light, (1, 1, 1), 0.5)
        E = sc.E
        for k in range(n):
            y = cy + sc.rng.uniform(-60, 50)
            x = cx + sc.rng.uniform(-120, 40)
            E.set_source_rgba(*c, 0.7)
            E.set_line_width(1.4)
            E.move_to(x, y)
            E.curve_to(x + 40, y - 10, x + 80, y + 10, x + 110, y - 4)
            E.arc_negative(x + 110, y - 12, 8, math.pi / 2, -math.pi * 0.9)
            E.stroke()
    return d


def wisps(n=5, col=(0.6, 0.9, 1), x0=60, x1=300, y0=40, y1=150, s=10):
    def d(sc):
        for k in range(n):
            wisp(sc, sc.rng.uniform(x0, x1), sc.rng.uniform(y0, y1), s * sc.rng.uniform(0.7, 1.2), (), sc.rng.choice([-1, 1]), col)
    return d


def flames_ground(col=(1, 0.5, 0.12), hmax=16):
    return lambda sc: fx_flames_ground(sc, -10, W + 10, G(sc), hmax, col)


def lightning_sky(n=2, col=(0.75, 0.85, 1)):
    def d(sc):
        for k in range(n):
            x = sc.rng.uniform(40, 320)
            fx_lightning(sc, x, -5, x + sc.rng.uniform(-40, 40), G(sc) - sc.rng.uniform(0, 30), col)
    return d


def target_board(x=290):
    def d(sc):
        f = Fig(sc, x, G(sc), 60, 1)
        f.line([(-14, 0), (0, -70)], 3)
        f.line([(14, 0), (0, -70)], 3)
        f.circle(0, -70, 26)
        for k, rr in enumerate((20, 13, 6)):
            f.E.set_source_rgba(*sc.light, 0.35 + k * 0.2)
            f.E.set_line_width(1.6)
            f.E.arc(0, -70, rr, 0, TAU)
            f.E.stroke()
        f.done()
    return d


def arrow_streak(x0, y0, x1, y1, col=None):
    def d(sc):
        c = col or mix(sc.light, (1, 1, 1), 0.4)
        fx_beam(sc, x0, y0, x1, y1, c, 1.6, 0)
        ang = math.atan2(y1 - y0, x1 - x0)
        fx_arrows_one(sc, x1, y1, ang)
    return d


def fx_arrows_one(sc, x, y, ang, L=30):
    S = sc.S
    ca, sa = math.cos(ang), math.sin(ang)
    S.set_line_width(1.8)
    S.move_to(x - ca * L, y - sa * L)
    S.line_to(x, y)
    S.stroke()
    S.move_to(x + ca * 8, y + sa * 8)
    S.line_to(x - sa * 3.5, y + ca * 3.5)
    S.line_to(x + sa * 3.5, y - ca * 3.5)
    S.close_path()
    S.fill()
    bx, by = x - ca * L, y - sa * L
    S.move_to(bx + ca * 6, by + sa * 6)
    S.line_to(bx - sa * 4 - ca * 2, by + ca * 4 - sa * 2)
    S.line_to(bx - ca * 2, by - sa * 2)
    S.line_to(bx + sa * 4 - ca * 2, by - ca * 4 - sa * 2)
    S.close_path()
    S.fill()


def skull_big(x=180, y=110, s=70, col=(0.6, 1, 0.4)):
    def d(sc):
        f = Fig(sc, x, y, s, 1)
        f.circle(0, -20, 34)
        f.poly([(-22, 0), (22, 0), (18, 26), (-18, 26)])
        for k in range(5):
            f.S.rectangle(-15 + k * 6.5, 22, 4, 8)
            f.S.fill()
        f.E.set_source_rgba(*col, 1)
        for ex in (-12, 12):
            f.E.arc(ex, -12, 7.5, 0, TAU)
            f.E.fill()
        f.glow_poly([(0, 0), (-4, 8), (4, 8)], col)
        f.done()
        fx_swirl(sc, x, y + 10, 90, col, 3)
    return d


def spring_pool(col=(0.6, 0.95, 1)):
    def d(sc):
        gy = G(sc)
        E = sc.E
        E.set_source_rgba(*col, 0.85)
        E.save()
        E.translate(180, gy - 2)
        E.scale(70, 10)
        E.arc(0, 0, 1, 0, TAU)
        E.restore()
        E.fill()
        f = Fig(sc, 180, gy, 40, 1)
        for k in range(14):
            a = k / 14 * TAU
            f.circle(math.cos(a) * 180, math.sin(a) * 22 - 4, 12)
        f.done()
        fx_pillar(sc, 180, gy - 2, 10, col, gy - 90)
        fx_drops(sc, 30, col, 120, 240, gy - 110, gy - 10, 1.8)
    return d


def soldiers_charge(n=6, h=56):
    def d(sc):
        for i in range(n):
            x = 30 + i * (300 / n) + sc.rng.uniform(-8, 8)
            human(sc, x, G(sc) + sc.rng.uniform(-2, 4), h * sc.rng.uniform(0.85, 1.1),
                  {"helmet": 1, sc.rng.choice(["sword", "spear", "axe"]): 1, "stride": 1, "shield": sc.rng.random() < 0.5}, 1)
    return d


def ship_deck():
    def d(sc):
        S = sc.S
        gy = G(sc)
        S.move_to(-10, gy - 8)
        S.line_to(W + 10, gy - 14)
        S.line_to(W + 10, H + 5)
        S.line_to(-10, H + 5)
        S.close_path()
        S.fill()
        S.set_line_width(3)
        S.move_to(60, gy - 8)
        S.line_to(64, 0)
        S.stroke()
        S.move_to(64, 20)
        S.curve_to(110, 30, 110, 90, 64, 100)
        S.close_path()
        S.fill()
        for k in range(6):
            S.rectangle(-10 + k * 70, gy - 22, 3, 14)
        S.rectangle(-10, gy - 24, W + 20, 2)
        S.fill()
    return d


def small_dragons(n=2):
    def d(sc):
        for k in range(n):
            x = sc.rng.choice([60, 300]) + sc.rng.uniform(-20, 20)
            dragon(sc, x, G(sc) - sc.rng.uniform(40, 90), 38, "wyvern", {"fire"}, sc.rng.choice([-1, 1]))
    return d


def burning_town():
    def d(sc):
        F = sc.S
        gy = G(sc)
        for k in range(7):
            x = 20 + k * 50 + sc.rng.uniform(-10, 10)
            w, h = sc.rng.uniform(18, 30), sc.rng.uniform(14, 30)
            F.rectangle(x - w / 2, gy - h, w, h)
            F.fill()
            F.move_to(x - w / 2 - 3, gy - h)
            F.line_to(x + w / 2 + 3, gy - h)
            F.line_to(x, gy - h - 14)
            F.close_path()
            F.fill()
            sc.E.set_source_rgba(1, 0.75, 0.35, 0.9)
            sc.E.rectangle(x - 2, gy - h / 2 - 3, 4, 5)
            sc.E.fill()
        fx_flames_ground(sc, -10, W + 10, gy - 10, 14)
    return d


def bushes(n=7):
    def d(sc):
        S = sc.S
        gy = G(sc)
        for k in range(n):
            x = sc.rng.uniform(0, W)
            for j in range(5):
                S.arc(x + sc.rng.uniform(-14, 14), gy - sc.rng.uniform(4, 22), sc.rng.uniform(8, 14), 0, TAU)
                S.fill()
    return d


def rune_ring(cx, cy, rad, col):
    def d(sc):
        E = sc.E
        E.set_source_rgba(*col, 0.85)
        E.set_line_width(1.4)
        E.save()
        E.translate(cx, cy)
        E.scale(1, 0.5)
        E.arc(0, 0, rad, 0, TAU)
        E.restore()
        E.stroke()
        for k in range(10):
            a = k / 10 * TAU
            x, y = cx + math.cos(a) * rad, cy + math.sin(a) * rad * 0.5
            pts = [(x + sc.rng.uniform(-5, 5), y + sc.rng.uniform(-5, 5)) for _ in range(3)]
            E.move_to(*pts[0])
            for p in pts[1:]:
                E.line_to(*p)
            E.stroke()
    return d


def shield_impact(x=240, y=110):
    def d(sc):
        fx_explosion(sc, x, y, 34, mix(sc.light, (1, 1, 1), 0.4))
    return d


# ------------------------------------------------------------ the specs
# spec = dict(p=palette, b=biome, d=[draw callables], parts=(kind, density) | None, rays=bool|None, ground=bool)
def S(p, b, *d, parts=None, rays=None, ground=True, light=None):
    return {"p": p, "b": b, "d": list(d), "parts": parts, "rays": rays, "ground": ground, "light": light}


GREEN = (0.45, 1, 0.45)
FEL = (0.55, 1, 0.3)
VOID = (0.75, 0.4, 1)
HOLY = (1, 0.93, 0.65)
ICE = (0.7, 0.93, 1)
FIRE = (1, 0.5, 0.15)
ARC = (0.6, 0.75, 1)
BLOOD = (1, 0.2, 0.25)

SPECS = {
    # ------------------------------------------------ ALCHEMIST
    "ALC_001": S("swamp", "swamp", lambda sc: homunculus(sc, 180, G(sc), 95), parts=("motes", 1)),
    "ALC_002": S("alchemy_lab", "lab", lambda sc: fx_explosion(sc, 180, 92, 55, (1, 0.55, 0.2)),
                 lambda sc: potion(sc, 180, G(sc), 80, (), 1, (1, 0.45, 0.2), "flat"), parts=("embers", 1)),
    "ALC_003": S("alchemy_lab", "lab", lambda sc: slime(sc, 180, G(sc), 110, (), None, GREEN), parts=("bubbles", 1.2)),
    "ALC_004": S("alchemy_lab", "lab", lambda sc: potion(sc, 180, G(sc), 120, ("extra",), 1, (0.4, 1, 0.45), "tall"), rays=True, parts=("motes", 1)),
    "ALC_005": S("alchemy_lab", "lab", hu({"robe": 1, "hood": 1, "flask": 1, "liquid": (0.3, 1, 0.85), "eyes_blue": 1}), parts=("bubbles", 0.8)),
    "ALC_006": S("alchemy_lab", "lab", lambda sc: golem(sc, 180, G(sc), 150, "mercury"), parts=("motes", 1)),
    "ALC_007": S("night_arcane", "plains", qd("sheep", (), 110), lambda sc: fx_swirl(sc, 180, 105, 110, (0.85, 0.5, 1), 3),
                 sparkles(24, (1, 0.7, 1))),
    "ALC_008": S("alchemy_lab", "lab", lambda sc: helix(sc, 180, 96, 90), sparkles(10, (0.7, 1, 0.6)), parts=("bubbles", 1)),
    "ALC_009": S("alchemy_lab", "lab", lambda sc: golem(sc, 180, G(sc), 150, "gear"), parts=("embers", 0.6)),
    "ALC_010": S("alchemy_lab", "lab", hu({"robe": 1, "hood": 1, "beard": 1, "flask": 1, "liquid": (1, 0.8, 0.3)}),
                 lambda sc: cauldron(sc, 268, G(sc), 40, (), 1, (0.4, 1, 0.6)), parts=("bubbles", 0.8)),
    "ALC_011": S("alchemy_lab", "lab", lambda sc: cauldron(sc, 180, G(sc), 120, ("chaos",)), parts=("bubbles", 1.4), rays=False),
    "ALC_012": S("swamp", "swamp", lambda sc: slime(sc, 180, G(sc), 130, (), None, (0.85, 1, 0.2)),
                 lambda sc: fx_drops(sc, 12, (0.85, 1, 0.2), 110, 250, 120, G(sc), 2.4), parts=("bubbles", 1)),
    "ALC_013": S("golden", "lab", lambda sc: golem(sc, 180, G(sc), 155, "gold"), parts=("motes", 1.2), rays=True),
    "ALC_014": S("alchemy_lab", "lab", lambda sc: chimera(sc, 180, G(sc), 110, {"eyes_fel"}), parts=("bubbles", 0.6)),
    "ALC_015": S("alchemy_lab", "lab", lambda sc: potion(sc, 180, G(sc), 120, (), 1, (0.45, 0.8, 1), "round"),
                 lambda sc: fx_drops(sc, 14, (0.6, 0.9, 1), 150, 210, 10, 80, 2.4)),
    "ALC_016": S("fire", "lab", lambda sc: cauldron(sc, 180, G(sc), 125, ("living",), 1, (1, 0.6, 0.2)), parts=("embers", 1.2)),
    "ALC_017": S("alchemy_lab", "cave", lambda sc: elemental(sc, 180, G(sc), 165, "mercury"), parts=("motes", 1)),
    "ALC_018": S("cave", "cave", qd("behemoth", ("gems", "eyes_blue"), 110), parts=("motes", 1)),
    "ALC_019": S("golden", "lab", lambda sc: ritual_circle(sc, 180, G(sc) - 2, 110, (1, 0.8, 0.3), ("candles",)),
                 hu({"robe": 1, "hood": 1, "pose_both_up": 1}, 120),
                 lambda sc: (sc.E.set_source_rgba(1, 0.2, 0.25, 1), sc.E.arc(180, 34, 14, 0, TAU), sc.E.fill()),
                 aura(180, 34, 34, (1, 0.5, 0.3), 0.35), sparkles(26, (1, 0.9, 0.5)), rays=True),
    "ALC_020": S("golden", "lab", lambda sc: potion(sc, 180, G(sc), 120, ("extra",), 1, (1, 0.85, 0.3), "round"), parts=("motes", 1.4), rays=True),
    # ------------------------------------------------ ARCHER
    "ARC_001": S("dusk_forest", "forest", hu({"hood": 1, "quiver": 1, "bow": 1, "satchel": 1, "cloak": 1, "slim": 1}, 140)),
    "ARC_002": S("dusk_forest", "forest", target_board(282), arrow_streak(40, 110, 272, 112)),
    "ARC_003": S("sky", "forest", lambda sc: bird(sc, 180, 92, 78, "hawk", ("eyes_gold",)), parts=("leaves", 0.6)),
    "ARC_004": S("dusk_forest", "forest", hu({"hood": 1, "cloak": 1, "bow": 1, "quiver": 1})),
    "ARC_005": S("dusk_forest", "forest", hu({"hat": 1, "cloak": 1, "bird_arm": 1, "pose_raise": 1}),
                 lambda sc: bird(sc, 270, 50, 30, "hawk")),
    "ARC_006": S("dusk_forest", "forest", lambda sc: fx_arrows(sc, 26, 40, 330, 20, 120, -0.35, 22),
                 troop(4, 56, 30, 110, ("hood", "bow"), facing=1)),
    "ARC_007": S("dusk_forest", "forest", hu({"hood": 1, "beard": 1, "net": 1, "cloak": 1, "satchel": 1})),
    "ARC_008": S("dusk_forest", "forest", lambda sc: shield_item(sc, 280, 104, 50), arrow_streak(30, 106, 286, 104)),
    "ARC_009": S("dusk_forest", "forest", hu({"hair": 1, "ears": 1, "bow": 1, "glow_arrow": 1, "slim": 1, "cloak": 1}), parts=("motes", 1)),
    "ARC_010": S("night_arcane", "forest", qd("wolf", ("howl", "eyes_gold"), 110), moon(r=20)),
    "ARC_011": S("dusk_forest", "forest", qd("boar", ("eyes_red",), 100), lambda sc: fx_reticle(sc, 220, 120, 26, (1, 0.25, 0.2))),
    "ARC_012": S("dusk_forest", "forest", hu({"hood": 1, "cloak": 1, "bow": 1, "quiver": 1, "glow_arrow": 1}),
                 lambda sc: fx_arrows(sc, 8, 60, 300, 30, 90, -1.57, 20, mix(sc.light, (1, 1, 1), 0.4))),
    "ARC_013": S("battle_sunset", "battlefield", lambda sc: fx_arrows(sc, 40, 20, 340, 10, 140, 1.15, 22),
                 troop(6, 50, 30, 330, ("helmet", "shield", "shield_round")), rays=False),
    "ARC_014": S("dusk_forest", "plains", hu({"hair": 1, "cloak": 1, "bow": 1, "stride": 1, "glow_arrow": 1}), wind(5)),
    "ARC_015": S("night_arcane", "forest", moon(r=24), qd("wolf", ("howl", "eyes_gold"), 90, 180),
                 qd("wolf", ("eyes_gold",), 70, 90, 1), qd("wolf", ("howl", "eyes_gold"), 72, 280, -1)),
    "ARC_016": S("dusk_forest", "forest", hu({"hood": 1, "cloak": 1, "bow": 1, "eyes": 1, "hunched": 1}, 130),
                 bushes()),
    "ARC_017": S("battle_sunset", "castle", lambda sc: ballista(sc, 180, G(sc), 110)),
    "ARC_018": S("dusk_forest", "forest", hu({"tricorn": 1, "cloak": 1, "crossbow": 1, "beard": 1}), parts=("motes", 1)),
    "ARC_019": S("storm", "plains", lambda sc: fx_arrows(sc, 60, 0, 360, 0, 150, 0.9, 20), lightning_sky(1, (0.7, 1, 0.6)), wind(4)),
    "ARC_020": S("dusk_forest", "forest", hu({"hair": 1, "ears": 1, "crown": 1, "cloak": 1, "bow": 1, "glow_arrow": 1, "eyes_gold": 1}, 156),
                 sparkles(22, (1, 0.9, 0.5)), rays=True, parts=("motes", 1.4)),
    # ------------------------------------------------ CLERIC
    "CLR_001": S("holy_dawn", "temple", hu({"robe": 1, "hood": 1, "candle": 1, "slim": 1}, 138), parts=("motes", 1)),
    "CLR_002": S("holy_dawn", "temple", hu({"robe": 1, "hood": 1, "pose_pray": 1}, 100), lambda sc: dome(sc, 180, G(sc), 120, HOLY)),
    "CLR_003": S("holy_dawn", "temple", hu({"armor": 1, "helmet": 1, "pike_up": 1, "shield": 1, "shield_tower": 1, "shield_emblem": 1})),
    "CLR_004": S("holy_dawn", "temple", lambda sc: fx_hands_pray(sc, 180, G(sc) - 10, 110, HOLY), sparkles(14), rays=True, ground=False),
    "CLR_005": S("holy_dawn", "temple", sun(30), hu({"armor": 1, "helmet": 1, "sword": 1, "shield": 1, "shield_round": 1, "cloak": 1})),
    "CLR_006": S("holy_dawn", "temple", lambda sc: well(sc, 180, G(sc), 100), parts=("motes", 1.2)),
    "CLR_007": S("holy_dawn", "hell", lambda sc: fx_rays_down(sc, 190, 36, HOLY, a=0.4), demon(("eyes_red",), 130, 190), rays=False),
    "CLR_008": S("holy_dawn", "plains", hu({"robe": 1, "hood": 1, "staff": 1, "crook": 1}),
                 wisps(5, (0.8, 0.95, 1), 220, 320, 60, 140, 8)),
    "CLR_009": S("holy_dawn", "temple", lambda sc: shield_item(sc, 180, 100, 90, ("glow",), 1, HOLY), sparkles(16), rays=True, ground=False),
    "CLR_010": S("holy_dawn", "castle", hu({"armor": 1, "helmet": 1, "visor": 1, "sword": 1, "shield": 1, "shield_emblem": 1, "cloak": 1})),
    "CLR_011": S("holy_dawn", "temple", hu({"robe": 1, "hair": 1, "wings": 1, "sword": 1, "glow_sword": 1, "halo": 1}, 140), parts=("motes", 1.2)),
    "CLR_012": S("holy_dawn", "temple", lambda sc: temple(sc, 180, G(sc), 120), rays=True),
    "CLR_013": S("holy_dawn", "temple", lambda sc: fx_nova(sc, 180, 100, 120, HOLY, True), hu({"robe": 1, "hood": 1, "pose_both_up": 1}, 120)),
    "CLR_014": S("holy_dawn", "mountains", lambda sc: tower(sc, 180, G(sc), 135, ("fire",)), parts=("embers", 0.7)),
    "CLR_015": S("holy_dawn", "plains", hu({"robe": 1, "hood": 1, "staff": 1, "crook": 1, "backpack": 1, "stride": 1}, 140)),
    "CLR_016": S("holy_dawn", "temple", hu({"robe": 1, "hair": 1, "pose_both_up": 1, "halo": 1}),
                 lambda sc: [bird(sc, x, y, 22, "dove", (), sc.rng.choice([-1, 1])) for x, y in ((90, 60), (270, 46), (240, 96))],
                 rays=True),
    "CLR_017": S("holy_dawn", "temple", lambda sc: scales_big(sc, 180, G(sc), 120), lambda sc: fx_rays_down(sc, 180, 30, HOLY, a=0.3), rays=False),
    "CLR_018": S("holy_dawn", "temple", hu({"robe": 1, "hair": 1, "mitre": 1, "staff": 1, "halo": 1}), parts=("motes", 1)),
    "CLR_019": S("holy_dawn", "sky", hu({"robe": 1, "hair": 1, "wings": 1, "halo": 1, "sword_up": 1, "glow_sword": 1}, 150, dy=-10),
                 sparkles(18), rays=True, ground=False),
    "CLR_020": S("golden", "temple", hu({"robe": 1, "hair": 1, "halo": 1, "staff": 1, "wings": 1, "eyes_gold": 1}, 158),
                 sparkles(28, (1, 0.95, 0.7)), rays=True, parts=("motes", 1.4)),
    # ------------------------------------------------ GENERAL (expansion)
    "GEN_001": S("cave", "plains", hu({"bulky": 1, "beard": 1, "pose_carry": 1}), lambda sc: fx_explosion(sc, 236, 70, 10, (1, 0.8, 0.4))),
    "GEN_002": S("dusk_forest", "forest", lambda sc: treant(sc, 180, G(sc), 85), parts=("leaves", 1)),
    "GEN_003": S("night_arcane", "forest", lambda sc: bird(sc, 180, 100, 70, "moth"), parts=("motes", 1.4)),
    "GEN_004": S("day_plains", "castle", qd("hound", ("eyes",), 100)),
    "GEN_005": S("storm", "plains", lambda sc: fx_lightning(sc, 60, 60, 300, 120, (0.8, 0.9, 1), 3), sparkles(14, (0.9, 0.95, 1))),
    "GEN_006": S("cave", "plains", lambda sc: feast(sc, 180, G(sc), 150)),
    "GEN_007": S("night_arcane", "arcane", hu({"robe": 1, "wizard_hat": 1, "cast": 1}, 140, 250, -1),
                 arrow_streak(20, 104, 214, 96, (0.6, 1, 0.6))),
    "GEN_008": S("holy_dawn", "castle", hu({"armor": 1, "helmet": 1, "sword_down": 1, "shield": 1, "shield_emblem": 1}), rays=True),
    "GEN_009": S("fire", "cave", lambda sc: egg(sc, 180, G(sc), 110), parts=("embers", 1)),
    "GEN_010": S("sky", "mountains", imp(("eyes_gold",), 82), wind(5)),
    "GEN_011": S("battle_sunset", "castle", hu({"hat": 1, "cloak": 1, "rapier": 1, "slim": 1, "stride": 1})),
    "GEN_012": S("day_plains", "plains", hu({"armor": 1, "helmet": 1, "plume": 1, "sword": 1, "shield": 1, "shield_round": 1})),
    "GEN_013": S("fel_night", "graveyard", lambda sc: bird(sc, 180, 90, 70, "crow", ("eyes_red",)), moon(r=16)),
    "GEN_014": S("battle_sunset", "cave", hu({"big_ears": 1, "snout": 1, "club": 1, "hunched": 1, "eyes_red": 1}, 100)),
    "GEN_015": S("swamp", "swamp", qd("toad", (), 120), parts=("bubbles", 0.8)),
    "GEN_016": S("fire", "plains", hu({"bulky": 1, "hammer_up": 1, "beard": 1}, 140, 150), anvil(232, 90)),
    "GEN_017": S("night_arcane", "arcane", lambda sc: mirror(sc, 180, G(sc), 120), sparkles(14)),
    "GEN_018": S("dusk_forest", "forest", qd("wolf", ("eyes_red",), 100), lambda sc: fx_net(sc, 180, 120, 80, 50)),
    "GEN_019": S("day_plains", "plains", hu({"hat": 1, "backpack": 1, "staff": 1, "crook": 1, "beard": 1, "stride": 1})),
    "GEN_020": S("fel_night", "graveyard", hu({"hood": 1, "shovel": 1, "hunched": 1, "cloak": 1}),
                 lambda sc: wisp(sc, 260, 110, 8, ("lantern",), 1, (1, 0.85, 0.5))),
    "GEN_021": S("battle_sunset", "battlefield", hu({"hair": 1, "armor": 1, "shield": 1, "shield_round": 1, "sword": 1})),
    "GEN_022": S("day_plains", "mountains", qd("mule", (), 105)),
    "GEN_023": S("night_arcane", "castle", lambda sc: fx_fireworks(sc, 110, 50, 34, (1, 0.6, 0.3)),
                 lambda sc: fx_fireworks(sc, 250, 40, 40, (0.6, 0.9, 1)), lambda sc: fx_fireworks(sc, 190, 80, 24, (1, 0.5, 0.9))),
    "GEN_024": S("sky", "plains", lambda sc: sprite(sc, 180, 120, 150, (), None, (0.7, 1, 0.9)), wind(6)),
    "GEN_025": S("battle_sunset", "castle", hu({"hat": 1, "cloak": 1, "sword": 1, "glow_sword": 1, "stride": 1})),
    "GEN_026": S("cave", "mountains", hu({"bulky": 1, "small_head": 1, "club": 1, "hunched": 1, "eyes": 1})),
    "GEN_027": S("fire", "hell", qd("hound", ("fire", "eyes_fire"), 100), parts=("embers", 1.2)),
    "GEN_028": S("day_plains", "battlefield", hu({"helmet": 1, "bow": 1, "quiver": 1})),
    "GEN_029": S("night_arcane", "arcane", hu({"robe": 1, "wizard_hat": 1, "cast": 1, "cast_col": (0.6, 0.9, 1)}), parts=("bubbles", 1.6)),
    "GEN_030": S("holy_dawn", "mountains", hu({"robe": 1, "staff": 1, "crook": 1, "halo": 1, "beard": 1})),
    "GEN_031": S("night_arcane", "castle", hu({"hood": 1, "mask": 1, "cloak": 1, "dagger": 1, "glow_dagger": 1})),
    "GEN_032": S("cave", "cave", hu({"hood": 1, "cloak": 1, "dagger": 1, "glow_dagger": 1, "eyes": 1, "hunched": 1}, 140)),
    "GEN_033": S("day_plains", "castle", troop(3, 90, 110, 250, ("helmet", "shield", "sword")), hu({"helmet": 1, "banner": 1, "banner_emblem": 1}, 110)),
    "GEN_034": S("dusk_forest", "forest", qd("behemoth", ("eyes_fel",), 100), parts=("leaves", 0.6)),
    "GEN_035": S("night_arcane", "castle", hu({"hood": 1, "cloak": 1, "dagger": 1, "eyes": 1, "hunched": 1})),
    "GEN_036": S("day_plains", "plains", lambda sc: golem(sc, 180, G(sc), 95, "gear")),
    "GEN_037": S("holy_dawn", "plains", lambda sc: fx_drops(sc, 60, (0.7, 1, 0.7), 0, W, 0, None, 2), rays=True, parts=("motes", 1)),
    "GEN_038": S("battle_sunset", "plains", hu({"hat": 1, "crossbow": 1, "cloak": 1, "beard": 1})),
    "GEN_039": S("battle_sunset", "temple", hu({"hat": 1, "sword": 1, "two_swords": 1, "cloak": 1, "stride": 1})),
    "GEN_040": S("void", "graveyard", hu({"hood": 1, "cloak": 1, "dagger": 1, "two_daggers": 1, "eyes_purple": 1, "hunched": 1})),
    "GEN_041": S("cave", "mountains", hu({"bulky": 1, "hunched": 1, "small_head": 1, "club": 1, "eyes_red": 1, "big_ears": 1}, 158)),
    "GEN_042": S("day_plains", "mountains", lambda sc: golem(sc, 180, G(sc), 140, "stone")),
    "GEN_043": S("night_arcane", "arcane", hu({"armor": 1, "helmet": 1, "sword_up": 1, "glow_sword": 1}),
                 lambda sc: fx_shards(sc, 180, 70, 16, 5, (0.7, 0.75, 1), 70)),
    "GEN_044": S("day_plains", "castle", lambda sc: tower(sc, 180, G(sc), 120, ("gate",))),
    "GEN_045": S("sky", "mountains", lambda sc: dragon(sc, 180, G(sc) - 10, 135, "wyvern", ("rider", "eyes"))),
    "GEN_046": S("fel_night", "graveyard", qd("rat", ("crown",), 110), qd("rat", (), 55, 80, 1), qd("rat", (), 50, 286, -1)),
    "GEN_047": S("night_arcane", "arcane", lambda sc: book_open(sc, 180, G(sc), 100), parts=("motes", 1)),
    "GEN_048": S("storm", "plains", troop(3, 70, 90, 290, ("helmet", "sword")),
                 lambda sc: [fx_lightning(sc, a, 90, b, 92, (0.7, 0.85, 1), 0) for a, b in ((90, 190), (190, 290))],
                 lambda sc: fx_lightning(sc, 40, 0, 90, 90, (0.7, 0.85, 1), 1)),
    "GEN_049": S("battle_sunset", "battlefield", hu({"bulky": 1, "drum": 1, "helmet": 1, "horns": 1})),
    "GEN_050": S("battle_sunset", "battlefield", hu({"helmet": 1, "satchel": 1, "cast": 1, "cast_col": (0.5, 1, 0.5)})),
    "GEN_051": S("dusk_forest", "forest", lambda sc: thorn_wall(sc, 180, G(sc), 110)),
    "GEN_052": S("storm", "mountains", hu({"cloak": 1, "sword": 1, "glow_sword": 1, "stride": 1, "hair": 1}), lightning_sky(2)),
    "GEN_053": S("golden", "castle", hu({"armor": 1, "helmet": 1, "plume": 1, "sword": 1, "shield": 1, "shield_emblem": 1}), rays=True),
    "GEN_054": S("void", "arcane", hu({"robe": 1, "hood": 1, "mask": 1, "cast": 1, "cast_col": (0.85, 0.5, 1)}),
                 lambda sc: fx_swirl(sc, 186, 42, 50, (0.85, 0.5, 1), 2)),
    "GEN_055": S("storm", "plains", qd("lizard", ("storm", "eyes_blue"), 110), lightning_sky(1)),
    "GEN_056": S("sky", "sky", ship_deck(), hu({"tricorn": 1, "cutlass": 1, "cloak": 1, "beard": 1}, 140, dy=-10), ground=False),
    "GEN_057": S("battle_sunset", "mountains", lambda sc: golem(sc, 180, G(sc), 168, "iron")),
    "GEN_058": S("frost", "frost", hu({"bulky": 1, "beard": 1, "helmet": 1, "horns": 1, "club": 1, "eyes_blue": 1}, 172), parts=("snow", 1.6)),
    "GEN_059": S("holy_dawn", "plains", lambda sc: fx_nova(sc, 180, 130, 80, (0.75, 0.88, 1)), hu({"robe": 1, "hood": 1, "pose_both_up": 1}, 110), sparkles(12), rays=False),
    "GEN_060": S("battle_sunset", "castle", hu({"bulky": 1, "hood": 1, "axe_up": 1, "eyes_red": 1}, 150)),
    "GEN_061": S("battle_sunset", "battlefield", troop(6, 70, 30, 330, ("helmet", "pike_up", "shield"), (180, 60)),
                 hu({"armor": 1, "helmet": 1, "plume": 1, "spear": 1, "shield": 1, "banner": 1})),
    "GEN_062": S("swamp", "swamp", hu({"hood": 1, "mask": 1, "dagger": 1, "two_daggers": 1, "glow_dagger": 1, "cloak": 1, "eyes_fel": 1}),
                 lambda sc: fx_drops(sc, 8, FEL, 150, 230, 60, 150, 1.6)),
    "GEN_063": S("day_plains", "forest", spring_pool(), parts=("motes", 1)),
    "GEN_064": S("battle_sunset", "battlefield", hu({"bulky": 1, "horns": 1, "axe": 1, "two_axes": 1, "eyes_red": 1, "hair": 1})),
    "GEN_065": S("dusk_forest", "mountains", lambda sc: golem(sc, 180, G(sc), 165, "stone")),
    "GEN_066": S("sky", "sky", lambda sc: serpent(sc, 180, 96, 92, ("whiskers", "cloud")), ground=False),
    "GEN_067": S("fel_night", "swamp", lambda sc: treant(sc, 180, G(sc), 150, ("dead", "corrupt"))),
    "GEN_068": S("battle_sunset", "battlefield", hu({"bulky": 1, "armor": 1, "helmet": 1, "horns": 1, "axe": 1, "banner": 1, "cloak": 1})),
    "GEN_069": S("fire", "mountains", lambda sc: fx_meteors(sc, 6)),
    "GEN_070": S("void", "graveyard", hu({"robe": 1, "hood": 1, "book": 1, "eyes_blue": 1}),
                 wisps(6, (0.6, 0.9, 1), 230, 330, 50, 150, 8)),
    "GEN_071": S("holy_dawn", "plains", lambda sc: fx_rays_down(sc, 180, 90, HOLY, a=0.22),
                 troop(4, 72, 80, 280, ("robe", "hood", "halo")), sparkles(14)),
    "GEN_072": S("battle_sunset", "battlefield", lambda sc: golem(sc, 180, G(sc), 120, "stone", ("siege",))),
    "GEN_073": S("storm", "mountains", hu({"robe": 1, "hood": 1, "horn": 1}), lightning_sky(2)),
    "GEN_074": S("fel_night", "hell", lambda sc: chimera(sc, 180, G(sc), 115, {"eyes_red"})),
    "GEN_075": S("cave", "mountains", qd("behemoth", ("eyes_red",), 120)),
    "GEN_076": S("fel_night", "graveyard", lambda sc: ghost(sc, 180, G(sc), 150, ("helmet", "sword"))),
    "GEN_077": S("holy_dawn", "temple", hu({"robe": 1, "mitre": 1, "scales": 1, "beard": 1}), lambda sc: fx_rays_down(sc, 180, 30, HOLY, a=0.25)),
    "GEN_078": S("fire", "mountains", lambda sc: fx_cracks(sc, 180, G(sc), (1, 0.5, 0.15), 7), rays=False),
    "GEN_079": S("day_plains", "coast", qd("tortoise", ("spikes", "eyes"), 130)),
    "GEN_080": S("cave", "plains", lambda sc: feast(sc, 180, G(sc), 155)),
    "GEN_081": S("void", "graveyard", lambda sc: ghost(sc, 180, G(sc), 150, (), None, (0.85, 0.6, 1)), moon(r=14)),
    "GEN_082": S("golden", "temple", sun(34), hu({"armor": 1, "helmet": 1, "plume": 1, "spear": 1, "shield": 1, "shield_emblem": 1, "cloak": 1})),
    "GEN_083": S("frost", "frost", qd("mammoth", (), 125), parts=("snow", 1.4)),
    "GEN_084": S("storm", "mountains", hu({"bulky": 1, "beard": 1, "crown": 1, "cast": 1, "cast_col": (0.8, 0.9, 1), "eyes_blue": 1}, 172),
                 lightning_sky(3)),
    "GEN_085": S("void", "coast", lambda sc: void_beast(sc, 180, 100, 95, "leviathan")),
    "GEN_086": S("battle_sunset", "plains", lambda sc: fortress(sc, 180, G(sc), 110)),
    "GEN_087": S("fire", "mountains", lambda sc: dragon(sc, 180, G(sc), 140, "dragon", ("fire", "eyes_fire")), small_dragons(2), parts=("embers", 1)),
    "GEN_088": S("fire", "plains", lambda sc: fx_meteors(sc, 5), burning_town(), parts=("ash", 1.4)),
    "GEN_089": S("night_arcane", "arcane", lambda sc: golem(sc, 180, G(sc), 170, "crystal")),
    "GEN_090": S("holy_dawn", "temple", hu({"robe": 1, "hair": 1, "staff": 1, "halo": 1, "cast": 1, "cast_col": (0.6, 1, 0.6)}), sparkles(14, (0.7, 1, 0.7))),
    "GEN_091": S("night_arcane", "mountains", lambda sc: dragon(sc, 180, G(sc), 150, "dragon", ("arcane", "crystal")), sparkles(20)),
    "GEN_092": S("day_plains", "mountains", hu({"bulky": 1, "beard": 1, "helmet": 1, "crown": 1, "hammer": 1, "cloak": 1}, 150)),
    "GEN_093": S("fire", "battlefield", hu({"bulky": 1, "armor": 1, "helmet": 1, "horns": 1, "axe_up": 1, "two_axes": 1, "eyes_fire": 1}, 172),
                 flames_ground(), parts=("embers", 1.4)),
    "GEN_094": S("void", "graveyard", hu({"hood": 1, "cloak": 1, "bulky": 1, "sword_up": 1, "eyes_red": 1}, 172), parts=("ash", 1)),
    "GEN_095": S("golden", "mountains", lambda sc: temple(sc, 180, G(sc), 135), sparkles(18), rays=True),
    "GEN_096": S("void", "arcane", hu({"robe": 1, "hat": 1, "mask": 1, "strings": 1, "pose_cast": 1}, 160, 160), parts=("motes", 1)),
    "GEN_097": S("void", "hell", lambda sc: dragon(sc, 180, G(sc), 165, "dragon", ("void", "breath", "eyes_purple"))),
    "GEN_098": S("fire", "sky", lambda sc: bird(sc, 180, 100, 95, "phoenix"), parts=("embers", 1.6), ground=False),
    "GEN_099": S("golden", "temple", hu({"armor": 1, "helmet": 1, "halo": 1, "scales": 1, "cloak": 1, "eyes_gold": 1}, 175), rays=True),
    "GEN_100": S("fire", "plains", lambda sc: fx_meteors(sc, 9), burning_town(), lambda sc: fx_explosion(sc, 230, 150, 40), parts=("ash", 1.6)),
    # ------------------------------------------------ MAGE
    "MAG_001": S("night_arcane", "arcane", hu({"robe": 1, "hood": 1, "book": 1, "slim": 1}, 130), parts=("motes", 1)),
    "MAG_002": S("night_arcane", "arcane", hu({"robe": 1, "wizard_hat": 1, "cast": 1}, 130, 90, 1),
                 lambda sc: fx_missiles(sc, 4, 130, 100, (0.75, 0.55, 1))),
    "MAG_003": S("frost", "frost", lambda sc: fx_fireball(sc, ICE, (1, 1, 1), size=18),
                 lambda sc: fx_shards(sc, 200, 90, 10, 5, ICE, 40), parts=("snow", 1)),
    "MAG_004": S("night_arcane", "arcane", lambda sc: serpent(sc, 180, 100, 72, ("arcane",))),
    "MAG_005": S("night_arcane", "arcane", rune_ring(180, 92, 70, ARC), hu({"robe": 1, "hood": 1, "cast": 1, "hair": 1}), sparkles(12, ARC)),
    "MAG_006": S("night_arcane", "arcane", lambda sc: scroll(sc, 180, G(sc) - 10, 110, (), 1, ARC), ground=True),
    "MAG_007": S("fire", "castle", lambda sc: fx_fireball(sc, FIRE, size=26), parts=("embers", 1.2)),
    "MAG_008": S("fire", "hell", lambda sc: elemental(sc, 180, G(sc), 150, "fire"), parts=("embers", 1.6)),
    "MAG_009": S("night_arcane", "arcane", aura(100, 110, 40, ARC, 0.3), aura(260, 110, 40, ARC, 0.3),
                 hu({"robe": 1, "wizard_hat": 1, "staff": 1}, 120, 100, 1), hu({"robe": 1, "wizard_hat": 1, "staff": 1}, 120, 260, -1),
                 hu({"robe": 1, "wizard_hat": 1, "staff": 1}, 140)),
    "MAG_010": S("night_arcane", "cave", lambda sc: elemental(sc, 180, G(sc), 150, "prism")),
    "MAG_011": S("frost", "frost", lambda sc: fx_ice_spikes(sc, 180, G(sc), 22, 80, ICE, 170),
                 lambda sc: fx_nova(sc, 180, G(sc) - 10, 110, ICE, True), hu({"robe": 1, "wizard_hat": 1, "pose_both_up": 1}, 110), parts=("snow", 1.4)),
    "MAG_012": S("fire", "battlefield", lambda sc: fx_pillar(sc, 180, G(sc), 30, FIRE, -10), flames_ground(FIRE, 20), parts=("embers", 1.6)),
    "MAG_013": S("night_arcane", "arcane", hu({"robe": 1, "wizard_hat": 1, "beard": 1, "staff": 1}, 150, 200),
                 hu({"robe": 1, "hood": 1, "book": 1}, 92, 110, 1)),
    "MAG_014": S("fire", "plains", lambda sc: fx_explosion(sc, 180, 110, 70), parts=("embers", 1.4)),
    "MAG_015": S("fire", "arcane", hu({"robe": 1, "hood": 1, "orb": 1, "orb_col": (1, 0.55, 0.2)}), lambda sc: fx_explosion(sc, 286, 70, 26)),
    "MAG_016": S("fire", "castle", lambda sc: fx_fireball(sc, FIRE, size=40), parts=("embers", 1.4)),
    "MAG_017": S("frost", "frost", hu({"robe": 1, "wizard_hat": 1, "cast": 1, "cast_col": ICE}, 130, 130, 1),
                 lambda sc: fx_ice_spikes(sc, 250, G(sc), 14, 120, ICE, 50), parts=("snow", 1)),
    "MAG_018": S("storm", "arcane", hu({"robe": 1, "wizard_hat": 1, "staff": 1, "orb_col": (0.8, 0.9, 1)}), lightning_sky(3)),
    "MAG_019": S("fire", "sky", lambda sc: bird(sc, 180, 100, 88, "phoenix"), parts=("embers", 1.4), ground=False),
    "MAG_020": S("night_arcane", "arcane", hu({"robe": 1, "hair": 1, "crown": 1, "staff": 1, "orb_col": (0.7, 0.8, 1), "cloak": 1}, 158),
                 lambda sc: fx_swirl(sc, 180, 80, 120, ARC, 3), sparkles(20, ARC), rays=True),
    # ------------------------------------------------ STANDARD (core)
    "STD_001": S("day_plains", "plains", hu({"helmet": 1, "pike_up": 1, "slim": 1})),
    "STD_002": S("day_plains", "plains", qd("wolf", (), 72)),
    "STD_003": S("night_arcane", "forest", lambda sc: wisp(sc, 180, 96, 40, ("lantern",), 1, (1, 0.85, 0.5)), parts=("motes", 1.2)),
    "STD_004": S("dusk_forest", "forest", hu({"beard": 1, "bulky": 1, "shield": 1, "shield_tower": 1})),
    "STD_005": S("cave", "plains", lambda sc: potion(sc, 180, G(sc), 110, (), 1, (1, 0.25, 0.3), "round")),
    "STD_006": S("cave", "cave", hu({"big_ears": 1, "snout": 1, "bomb": 1, "hunched": 1, "eyes_gold": 1}, 100)),
    "STD_007": S("day_plains", "forest", hu({"robe": 1, "hood": 1, "staff": 1, "crook": 1, "basket": 1})),
    "STD_008": S("day_plains", "plains", qd("horse", (), 110), wind(3)),
    "STD_009": S("cave", "cave", lambda sc: spider(sc, 180, G(sc), 110, ("venom",))),
    "STD_010": S("battle_sunset", "battlefield", hu({"hood": 1, "sling": 1, "slim": 1})),
    "STD_011": S("sky", "plains", lambda sc: sprite(sc, 180, 124, 140, (), None, (0.6, 0.9, 1)), parts=("bubbles", 1.6)),
    "STD_012": S("day_plains", "mountains", qd("tortoise", ("rocks",), 110)),
    "STD_013": S("battle_sunset", "forest", hu({"hood": 1, "mask": 1, "dagger": 1, "cloak": 1})),
    "STD_014": S("battle_sunset", "battlefield", hu({"armor": 1, "helmet": 1, "banner": 1, "banner_emblem": 1, "sword": 1})),
    "STD_015": S("dusk_forest", "plains", hu({"hat": 1, "lute": 1, "cloak": 1})),
    "STD_016": S("battle_sunset", "battlefield", lambda sc: fx_fist(sc, 180, G(sc) + 20, 110, (1, 0.7, 0.3)), ground=False),
    "STD_017": S("cave", "mountains", hu({"bulky": 1, "small_head": 1, "hunched": 1, "club": 1}, 160)),
    "STD_018": S("day_plains", "plains", lambda sc: tower(sc, 180, G(sc), 120, ("roof",))),
    "STD_019": S("fel_night", "graveyard", moon(r=26), lambda sc: bird(sc, 180, 96, 70, "bat")),
    "STD_020": S("battle_sunset", "battlefield", hu({"wrench": 1, "helmet": 1, "satchel": 1}, 140, 120),
                 lambda sc: ballista(sc, 262, G(sc), 64, (), -1, True)),
    "STD_021": S("storm", "plains", lambda sc: fx_lightning(sc, 180, -5, 176, G(sc), (0.8, 0.9, 1), 4, 3),
                 lambda sc: fx_nova(sc, 176, G(sc), 80, (0.8, 0.9, 1))),
    "STD_022": S("sky", "mountains", lambda sc: gryphon(sc, 180, G(sc), 125, ("rider",))),
    "STD_023": S("dusk_forest", "mountains", hu({"robe": 1, "hood": 1, "beard": 1, "staff": 1, "crook": 1, "hunched": 1})),
    "STD_024": S("night_arcane", "castle", hu({"hood": 1, "mask": 1, "dagger": 1, "two_daggers": 1, "cloak": 1, "hunched": 1})),
    "STD_025": S("swamp", "swamp", hu({"bulky": 1, "hunched": 1, "small_head": 1, "club": 1, "big_ears": 1, "eyes": 1}, 162)),
    "STD_026": S("frost", "frost", lambda sc: dragon(sc, 180, G(sc), 135, "wyvern", ("frost", "breath")), parts=("snow", 1.4)),
    "STD_027": S("day_plains", "plains", hu({"cloak": 1, "stride": 1, "hair": 1, "pose_both_up": 1}), wind(6, (0.7, 1, 0.8))),
    "STD_028": S("dusk_forest", "forest", lambda sc: treant(sc, 180, G(sc), 165), parts=("leaves", 1)),
    "STD_029": S("fel_night", "graveyard", hu({"skeleton": 1, "eyes_fel": 1, "sword": 1}, 175), parts=("fel", 0.8)),
    "STD_030": S("fire", "mountains", lambda sc: dragon(sc, 180, G(sc), 150, "dragon", ("fire", "breath", "eyes_fire")), parts=("embers", 1.4)),
    # ------------------------------------------------ TOKENS
    "TKN_SKELETON": S("fel_night", "graveyard", hu({"skeleton": 1, "eyes_fel": 1, "sword": 1, "shield": 1, "shield_round": 1}, 130)),
    "TKN_WOLF": S("dusk_forest", "forest", qd("wolf", ("eyes_gold",), 90)),
    "TKN_IMAGE": S("night_arcane", "arcane", aura(180, 110, 60, ARC, 0.35), hu({"robe": 1, "wizard_hat": 1, "staff": 1, "eyes_blue": 1}, 140)),
    "TKN_IMP": S("fel_night", "hell", imp(("eyes_fel",)), parts=("fel", 1)),
    "TKN_VOIDLING": S("void", "void_space", lambda sc: void_beast(sc, 180, 140, 90, "voidling"), ground=False),
    "TKN_SLIME": S("swamp", "swamp", lambda sc: slime(sc, 180, G(sc), 70, (), None, GREEN), parts=("bubbles", 0.8)),
    "TKN_DRAGONLING": S("fire", "cave", lambda sc: dragon(sc, 180, G(sc), 90, "dragon", ("fire", "eyes_fire")), parts=("embers", 1)),
    "TKN_SQUIRE": S("day_plains", "castle", hu({"helmet": 1, "shield": 1, "sword": 1, "slim": 1}, 125)),
    "TKN_GEARLING": S("alchemy_lab", "lab", lambda sc: golem(sc, 180, G(sc), 80, "gear")),
    "TKN_RAT": S("fel_night", "graveyard", qd("rat", ("eyes_fel",), 100)),
    "TKN_TREANT": S("dusk_forest", "forest", lambda sc: treant(sc, 180, G(sc), 100), parts=("leaves", 0.8)),
    "TKN_ASHLING": S("fire", "sky", lambda sc: bird(sc, 180, 100, 55, "phoenix"), parts=("embers", 1), ground=False),
    "TKN_QUICK_ARROW": S("dusk_forest", "forest", arrow_streak(20, 140, 340, 70)),
    "TKN_TONIC": S("alchemy_lab", "lab", lambda sc: potion(sc, 180, G(sc), 110, (), 1, (0.4, 1, 0.5), "tall")),
    # ------------------------------------------------ WARLOCK
    "WLK_001": S("fire", "hell", imp(("eyes_fire", "torch")), flames_ground(FIRE, 8), parts=("embers", 1.2)),
    "WLK_002": S("fel_night", "graveyard", hu({"robe": 1, "hood": 1, "pose_cast": 1, "eyes_fel": 1}, 140, 260, -1),
                 hu({"helmet": 1, "hunched": 1}, 110, 90, 1), lambda sc: fx_beam(sc, 96, 92, 222, 96, (0.6, 0.95, 1), 2.4, 8)),
    "WLK_003": S("void", "hell", hu({"robe": 1, "hood": 1, "cast": 1, "cast_col": VOID, "eyes_purple": 1}, 150, 150),
                 lambda sc: void_beast(sc, 268, 110, 40, "voidling")),
    "WLK_004": S("fel_night", "hell", lambda sc: scroll(sc, 180, G(sc) - 10, 110, (), 1, BLOOD),
                 lambda sc: [sc.E.set_source_rgba(1, 0.25, 0.2, 1) or sc.E.arc(x, 38, 4, 0, TAU) or sc.E.fill() for x in (160, 200)],
                 ground=True),
    "WLK_005": S("void", "graveyard", lambda sc: fx_fireball(sc, VOID, (0.95, 0.85, 1), size=22)),
    "WLK_006": S("fel_night", "hell", qd("hound", ("fire", "eyes_fel"), 100), parts=("fel", 1)),
    "WLK_007": S("fel_night", "hell", lambda sc: fx_meteors(sc, 6, FEL), flames_ground(FEL, 18), parts=("fel", 1.4)),
    "WLK_008": S("fel_night", "hell", demon(("eyes_fel", "sword"), 165), parts=("fel", 1)),
    "WLK_009": S("fel_night", "swamp", lambda sc: leech(sc, 170, G(sc), 110)),
    "WLK_010": S("fel_night", "graveyard", hu({"robe": 1, "hood": 1, "hunched": 1, "book": 1, "eyes_fel": 1})),
    "WLK_011": S("fel_night", "graveyard", hu({"robe": 1, "hood": 1, "pose_cast": 1, "eyes_red": 1}, 140, 90, 1),
                 hu({"armor": 1, "helmet": 1, "hunched": 1}, 110, 280, -1), lambda sc: fx_beam(sc, 274, 92, 130, 96, BLOOD, 2.6, 10)),
    "WLK_012": S("fel_night", "graveyard", lambda sc: ritual_circle(sc, 180, G(sc) - 2, 110, FEL),
                 hu({"robe": 1, "hood": 1, "skullstaff": 1, "eyes_fel": 1})),
    "WLK_013": S("void", "graveyard", lambda sc: ghost(sc, 200, G(sc) - 20, 110, (), 1, (0.6, 0.9, 1)),
                 hu({"robe": 1, "hood": 1, "pose_cast": 1, "eyes_purple": 1}, 140, 80, 1),
                 lambda sc: fx_beam(sc, 112, 86, 180, 100, VOID, 2, 6)),
    "WLK_014": S("void", "void_space", lambda sc: void_beast(sc, 180, G(sc) + 10, 120, "terror"), ground=False),
    "WLK_015": S("fel_night", "graveyard", lambda sc: fx_fireball(sc, (0.6, 1, 0.3), (1, 1, 0.8), size=24), parts=("fel", 1)),
    "WLK_016": S("fire", "hell", demon(("eyes_fire", "axe"), 160), flames_ground(FIRE, 10), parts=("embers", 1.4)),
    "WLK_017": S("fel_night", "hell", hu({"bulky": 1, "hunched": 1, "horns": 1, "spikes": 1, "tail": 1, "eyes_red": 1, "small_head": 1}, 140)),
    "WLK_018": S("fel_night", "hell", lambda sc: ritual_circle(sc, 180, G(sc) - 2, 140, FEL, ("candles",)), demon(("eyes_fel",), 90), parts=("fel", 1)),
    "WLK_019": S("fel_night", "graveyard", skull_big(180, 110, 70, FEL)),
    "WLK_020": S("void", "hell", demon(("eyes_purple", "crown", "sword_up", "glow_sword"), 160), flames_ground(VOID, 12),
                 sparkles(16, VOID), parts=("ash", 1.4)),
    # ------------------------------------------------ WARRIOR
    "WAR_001": S("day_plains", "castle", hu({"helmet": 1, "shield": 1, "sword": 1}, 128)),
    "WAR_002": S("battle_sunset", "battlefield", hu({"armor": 1, "helmet": 1, "shield": 1, "shield_round": 1, "pose_thrust": 1, "stride": 1}, 145, 160, 1),
                 shield_impact(222, 112)),
    "WAR_003": S("battle_sunset", "battlefield", hu({"helmet": 1, "spear": 1, "shield": 1})),
    "WAR_004": S("fire", "castle", hu({"bulky": 1, "hammer_up": 1, "beard": 1, "satchel": 1}, 140, 150), anvil(232, 90)),
    "WAR_005": S("battle_sunset", "castle", lambda sc: stone_wall(sc, 180, G(sc), 100, ("glow",))),
    "WAR_006": S("battle_sunset", "battlefield", troop(6, 62, 30, 330, ("helmet", "shield", "spear"), (180, 50)),
                 hu({"armor": 1, "helmet": 1, "plume": 1, "horn": 1})),
    "WAR_007": S("battle_sunset", "battlefield", hu({"armor": 1, "helmet": 1, "beard": 1, "sword": 1, "shield": 1})),
    "WAR_008": S("battle_sunset", "battlefield", troop(5, 70, 30, 330, ("helmet", "shield", "shield_tower"), (180, 50)),
                 hu({"armor": 1, "helmet": 1, "plume": 1, "shield": 1, "shield_tower": 1, "sword": 1})),
    "WAR_009": S("battle_sunset", "battlefield", hu({"cloak": 1, "sword_up": 1, "glow_sword": 1, "stride": 1, "hair": 1}), rays=True),
    "WAR_010": S("battle_sunset", "castle", hu({"armor": 1, "helmet": 1, "visor": 1, "bulky": 1, "sword": 1, "shield": 1, "shield_emblem": 1})),
    "WAR_011": S("battle_sunset", "castle", lambda sc: golem(sc, 180, G(sc), 150, "iron")),
    "WAR_012": S("battle_sunset", "battlefield", lambda sc: shield_item(sc, 180, 100, 90, ("glow",), 1), sparkles(10), rays=True, ground=False),
    "WAR_013": S("battle_sunset", "battlefield", soldiers_charge(6, 60),
                 hu({"armor": 1, "helmet": 1, "banner": 1, "banner_emblem": 1, "sword_up": 1, "stride": 1}, 130, 180, 1)),
    "WAR_014": S("battle_sunset", "battlefield", hu({"bulky": 1, "hair": 1, "beard": 1, "axe_up": 1, "eyes_red": 1})),
    "WAR_015": S("battle_sunset", "battlefield", lambda sc: golem(sc, 180, G(sc), 168, "iron")),
    "WAR_016": S("battle_sunset", "castle", hu({"armor": 1, "helmet": 1, "bulky": 1, "shield": 1, "shield_tower": 1, "shield_emblem": 1})),
    "WAR_017": S("fire", "battlefield", troop(3, 80, 30, 110, ("helmet", "spear", "bulky"), facing=1),
                 troop(3, 80, 250, 330, ("helmet", "axe", "bulky"), facing=-1),
                 hu({"armor": 1, "cloak": 1, "sword_up": 1, "glow_sword": 1, "shield": 1, "shield_round": 1}, 140), parts=("embers", 1)),
    "WAR_018": S("battle_sunset", "battlefield", lambda sc: golem(sc, 180, G(sc), 150, "stone", ("tower", "siege"))),
    "WAR_019": S("battle_sunset", "battlefield", hu({"armor": 1, "helmet": 1, "plume": 1, "banner": 1, "banner_emblem": 1, "sword_up": 1, "cloak": 1}, 140),
                 rays=True),
    "WAR_020": S("golden", "castle", hu({"bulky": 1, "armor": 1, "crown": 1, "beard": 1, "hammer": 1, "cloak": 1, "eyes_gold": 1}, 165),
                 sparkles(20, (1, 0.9, 0.5)), rays=True),
}
