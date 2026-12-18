"""Humanoid silhouettes. Local units: figure 100 tall, feet at y=0, facing +x."""
import math

from engine import mix, hexc

TAU = math.tau


class Fig:
    """Context wrapper: draws silhouettes into S and glows into E with the same transform."""

    def __init__(self, sc, cx, gy, h, facing=None):
        self.sc = sc
        self.S = sc.S
        self.E = sc.E
        self.B = sc.B
        f = sc.facing if facing is None else facing
        for c in (self.S, self.E, self.B):
            c.save()
            c.translate(cx, gy)
            c.scale(f * h / 100.0, h / 100.0)

    def done(self):
        self.S.restore()
        self.E.restore()
        self.B.restore()

    def back_circle(self, x, y, r, col, a=1.0):
        self.B.set_source_rgba(*col, a)
        self.B.arc(x, y, r, 0, TAU)
        self.B.fill()

    def back_line(self, pts, w, col, a=1.0):
        B = self.B
        B.set_source_rgba(*col, a)
        B.set_line_width(w)
        B.move_to(*pts[0])
        for p in pts[1:]:
            B.line_to(*p)
        B.stroke()

    # silhouette helpers
    def poly(self, pts):
        S = self.S
        S.move_to(*pts[0])
        for p in pts[1:]:
            S.line_to(*p)
        S.close_path()
        S.fill()

    def line(self, pts, w):
        S = self.S
        S.set_line_width(w)
        S.move_to(*pts[0])
        for p in pts[1:]:
            S.line_to(*p)
        S.stroke()

    def circle(self, x, y, r):
        self.S.arc(x, y, r, 0, TAU)
        self.S.fill()

    def ellipse(self, x, y, rx, ry, ang=0.0, ctx=None):
        c = ctx or self.S
        c.save()
        c.translate(x, y)
        c.rotate(ang)
        c.scale(rx, ry)
        c.arc(0, 0, 1, 0, TAU)
        c.restore()
        c.fill()

    # emissive helpers
    def glow_circle(self, x, y, r, col, a=1.0):
        self.E.set_source_rgba(*col, a)
        self.E.arc(x, y, r, 0, TAU)
        self.E.fill()

    def glow_line(self, pts, w, col, a=1.0):
        E = self.E
        E.set_source_rgba(*col, a)
        E.set_line_width(w)
        E.move_to(*pts[0])
        for p in pts[1:]:
            E.line_to(*p)
        E.stroke()

    def glow_poly(self, pts, col, a=1.0):
        E = self.E
        E.set_source_rgba(*col, a)
        E.move_to(*pts[0])
        for p in pts[1:]:
            E.line_to(*p)
        E.close_path()
        E.fill()


def flame(f, x, y, s, col=(1.0, 0.6, 0.2), core=(1.0, 0.95, 0.7), rng=None):
    """Teardrop flame, emissive."""
    E = f.E
    for k, (c, sc) in enumerate(((col, 1.0), (core, 0.55))):
        E.set_source_rgba(*c, 1.0)
        ss = s * sc
        E.move_to(x, y - ss * 2.0)
        E.curve_to(x + ss * 0.9, y - ss * 0.8, x + ss, y + ss * 0.2, x, y + ss * 0.6)
        E.curve_to(x - ss, y + ss * 0.2, x - ss * 0.9, y - ss * 0.8, x, y - ss * 2.0)
        E.fill()


ARM_POSES = {
    # (front hand, back hand)
    "idle": ((15, -45), (-14, -45)),
    "raise": ((14, -104), (-14, -46)),
    "ready": ((24, -58), (-12, -48)),
    "thrust": ((34, -66), (-10, -50)),
    "bow": ((36, -70), (2, -72)),
    "staff": ((20, -62), (-12, -48)),
    "cast": ((32, -72), (24, -62)),
    "shield": ((20, -58), (-14, -50)),
    "chest": ((10, -62), (6, -60)),
    "pray": ((12, -70), (10, -68)),
    "both_up": ((18, -106), (-12, -104)),
    "carry": ((16, -64), (-16, -64)),
    "point": ((40, -78), (-12, -48)),
}


def human(sc, cx, gy, h, o, facing=None):
    """o: set/dict of options. Returns the Fig (already finished)."""
    f = Fig(sc, cx, gy, h, facing)
    r = sc.rng
    o = {k: True for k in o} if not isinstance(o, dict) else o
    bulk = 1.0
    if "bulky" in o:
        bulk = 1.45
    if "slim" in o:
        bulk = 0.82
    if "skeleton" in o:
        bulk = 0.75
    pose = next((p for p in ARM_POSES if "pose_" + p in o), None)
    if pose is None:
        pose = "idle"
        for w, p in (("bow", "bow"), ("crossbow", "thrust"), ("staff", "staff"), ("skullstaff", "staff"),
                     ("spear", "thrust"), ("sword_up", "raise"), ("axe_up", "raise"), ("hammer_up", "raise"),
                     ("sword", "ready"), ("rapier", "thrust"), ("axe", "ready"), ("club", "ready"),
                     ("hammer", "ready"), ("dagger", "ready"), ("cast", "cast"), ("book", "chest"),
                     ("candle", "pray"), ("lute", "chest"), ("lantern", "point"), ("orb", "cast"),
                     ("flask", "raise"), ("scales", "raise"), ("horn", "chest"), ("bomb", "raise"),
                     ("sling", "raise"), ("shovel", "staff"), ("strings", "cast"), ("drum", "chest"),
                     ("wrench", "ready"), ("cutlass", "ready"), ("net", "raise"), ("torch", "raise")):
            if w in o:
                pose = p
                break
        if pose == "idle" and "shield" in o:
            pose = "shield"
    fh, bh = ARM_POSES[pose]
    hunch = 6 if "hunched" in o else 0
    head = (3 + hunch, -89 + hunch * 1.2)
    hr = 7.0 if bulk < 1.3 else 6.0
    if "small_head" in o:
        hr *= 0.85
    sh_y = -75 + hunch
    sw = 12.5 * bulk
    hip_y = -45
    hw = 8.5 * bulk
    if "bulky" in o:
        hw = 11
    # ---- wings (behind)
    if "wings" in o:
        angel_wings(f, (-4, sh_y + 2), 62, r)
    if "bat_wings" in o:
        bat_wings(f, (-4, sh_y + 2), 58, r)
    # ---- cloak (behind)
    if "cloak" in o or "robe_cloak" in o:
        wv = r.uniform(-6, 6)
        f.poly([(-sw + 2, sh_y), (-sw - 10, -40), (-sw - 22 + wv, -4), (-sw - 10, 2), (-6, 0), (0, sh_y + 4)])
    # ---- tail
    if "tail" in o:
        f.S.set_line_width(3)
        f.S.move_to(-6, -44)
        f.S.curve_to(-26, -40, -30, -10, -44, -18)
        f.S.stroke()
        f.poly([(-44, -18), (-50, -24), (-48, -14)])
    # ---- legs / robe
    if "robe" in o or "ghost" in o:
        if "ghost" in o:
            # wispy tail
            f.poly([(-sw, sh_y + 2), (sw, sh_y + 2), (hw + 4, -40), (8, -18), (-2, -8), (-14, 4), (-10, -24), (-hw - 6, -40)])
        else:
            hem = [(-20 - r.uniform(0, 4), 0)]
            for k in range(1, 6):
                hem.append((-20 + k * 8, r.uniform(-2, 1)))
            f.poly([(-sw + 1, sh_y + 2), (sw - 1, sh_y + 2), (hw + 3, hip_y)] + [(22, 0)] + hem[::-1] + [(-hw - 3, hip_y)])
    else:
        stride = 10 if "stride" in o else 8
        lw = 7.5 * bulk if "skeleton" not in o else 3.2
        f.line([(-hw * 0.5, hip_y), (-stride * 0.6, -22), (-stride, -2)], lw)
        f.line([(hw * 0.5, hip_y), (stride * 0.7, -22), (stride + 2, -2)], lw)
        # feet
        f.ellipse(-stride + 2, -1.5, 4.5 * bulk, 2.2)
        f.ellipse(stride + 4, -1.5, 4.5 * bulk, 2.2)
    # ---- torso
    if "skeleton" in o:
        f.line([(0, sh_y), (0, hip_y)], 3)
        for k in range(4):
            y = sh_y + 4 + k * 6
            f.line([(-9 + k, y), (9 - k, y)], 2.2)
        f.ellipse(0, hip_y, 9, 3.5)
    else:
        f.poly([(-sw, sh_y), (sw, sh_y), (hw + 1, hip_y + 2), (-hw - 1, hip_y + 2)])
        if "bulky" in o:
            f.ellipse(0, sh_y + 6, sw + 2, 12)
            f.ellipse(2, hip_y - 8, hw + 4, 12)
    if "armor" in o or "pauldrons" in o:
        f.ellipse(sw - 1, sh_y + 1, 5.6 * bulk, 4.2 * bulk, 0.3)
        f.ellipse(-sw + 1, sh_y + 1, 5.6 * bulk, 4.2 * bulk, -0.3)
    if "skirt" in o and "robe" not in o:
        f.poly([(-hw - 1, hip_y), (hw + 1, hip_y), (hw + 6, hip_y + 18), (-hw - 6, hip_y + 18)])
    if "backpack" in o:
        f.poly([(-sw - 12, sh_y - 8), (-sw + 2, sh_y - 4), (-sw + 2, hip_y + 2), (-sw - 14, hip_y)])
        f.line([(-sw - 8, sh_y - 8), (-sw - 4, sh_y - 22)], 2.5)
        f.circle(-sw - 6, sh_y - 14, 4)
    if "satchel" in o:
        f.ellipse(-hw - 2, hip_y + 2, 6, 5)
    # ---- neck + head
    f.line([(1 + hunch * 0.5, sh_y), head], 6 * min(bulk, 1.2) if "skeleton" not in o else 2.5)
    hx, hy = head
    f.circle(hx, hy, hr)
    if "snout" in o:  # beastfolk / goblin nose
        f.poly([(hx + hr * 0.6, hy - 2), (hx + hr * 1.6, hy + 1), (hx + hr * 0.6, hy + 4)])
    if "beard" in o:
        f.poly([(hx - 2, hy + 2), (hx + hr, hy + 1), (hx + 6, hy + hr + 10), (hx - 2, hy + hr + 6)])
    if "hair" in o:
        f.poly([(hx - hr, hy - 2), (hx + 1, hy - hr - 1), (hx - 4, hy + 6), (-sw + 2, sh_y + 14), (-sw - 3, sh_y + 6)])
    if "ears" in o:
        f.poly([(hx - 2, hy - 1), (hx - 13, hy - 10), (hx - 3, hy - 4)])
    if "big_ears" in o:
        f.poly([(hx - 3, hy - 2), (hx - 18, hy - 12), (hx - 4, hy + 3)])
        f.poly([(hx + 3, hy - 2), (hx + 12, hy - 14), (hx + 5, hy + 2)])
    # ---- arms
    aw = (6 * bulk if "skeleton" not in o else 2.6)
    if "bulky" in o:
        aw = 9
    fs = (sw - 2, sh_y + 2)
    bs = (-sw + 2, sh_y + 2)

    def elbow(s, hnd, out):
        mx, my = (s[0] + hnd[0]) / 2, (s[1] + hnd[1]) / 2
        return (mx + out, my + 4)

    f.line([bs, elbow(bs, bh, -4), bh], aw)
    f.line([fs, elbow(fs, fh, 3), fh], aw)
    f.circle(*fh, aw * 0.6)
    f.circle(*bh, aw * 0.6)
    # ---- head gear
    headgear(f, o, hx, hy, hr, r, sc)
    # ---- eyes
    eye_col = None
    for k, v in (("eyes_red", (1, 0.25, 0.15)), ("eyes_fel", (0.5, 1, 0.3)), ("eyes_blue", (0.5, 0.85, 1)),
                 ("eyes_gold", (1, 0.85, 0.3)), ("eyes_purple", (0.85, 0.45, 1)), ("eyes", sc.light)):
        if k in o:
            eye_col = v
            break
    if eye_col:
        f.glow_circle(hx + hr * 0.45, hy - 0.5, 1.4, eye_col)
        f.glow_circle(hx + hr * 0.05, hy - 0.5, 1.2, eye_col, 0.8)
    if "halo" in o:
        E = f.E
        E.set_source_rgba(1.0, 0.92, 0.6, 1)
        E.set_line_width(1.8)
        E.save()
        E.translate(hx - 1, hy - hr - 6)
        E.scale(1, 0.32)
        E.arc(0, 0, hr * 1.2, 0, TAU)
        E.restore()
        E.stroke()
    # ---- held items
    held(f, o, fh, bh, sc, r, bulk)
    f.done()
    return f


def headgear(f, o, hx, hy, hr, r, sc):
    if "hood" in o:
        S = f.S
        S.move_to(hx + hr * 1.05, hy + hr * 0.4)
        S.curve_to(hx + hr * 1.35, hy - hr * 0.9, hx + hr * 0.4, hy - hr * 1.6, hx - hr * 0.5, hy - hr * 1.45)
        S.curve_to(hx - hr * 1.5, hy - hr * 1.3, hx - hr * 2.4, hy - hr * 0.6, hx - hr * 2.2, hy - hr * 0.1)
        S.curve_to(hx - hr * 1.8, hy + hr * 0.6, hx - hr * 1.8, hy + hr * 1.4, hx - hr * 1.2, hy + hr * 1.9)
        S.line_to(hx + hr * 0.5, hy + hr * 1.5)
        S.close_path()
        S.fill()
    if "helmet" in o:
        f.circle(hx, hy - 1, hr * 1.18)
        f.poly([(hx - hr * 1.2, hy), (hx + hr * 1.25, hy), (hx + hr * 1.2, hy + hr * 0.9), (hx - hr * 1.2, hy + hr * 0.9)])
        if "plume" in o:
            S = f.S
            S.move_to(hx - 2, hy - hr * 1.1)
            S.curve_to(hx - 10, hy - hr * 3.2, hx - 24, hy - hr * 2.0, hx - 26, hy - hr * 0.2)
            S.curve_to(hx - 18, hy - hr * 1.4, hx - 10, hy - hr * 1.6, hx + 2, hy - hr * 0.8)
            S.fill()
        if "visor" in o:
            f.glow_line([(hx + 1, hy - 1), (hx + hr * 1.1, hy - 1)], 1.0, sc.light, 0.9)
    if "horns" in o:
        for s in (-1, 1):
            S = f.S
            S.move_to(hx + s * hr * 0.5, hy - hr * 0.7)
            S.curve_to(hx + s * hr * 1.6, hy - hr * 1.4, hx + s * hr * 1.6, hy - hr * 2.6, hx + s * hr * 0.6, hy - hr * 3.0)
            S.curve_to(hx + s * hr * 1.0, hy - hr * 2.2, hx + s * hr * 0.8, hy - hr * 1.5, hx + s * hr * 0.0, hy - hr * 0.9)
            S.fill()
    if "crown" in o:
        y0 = hy - hr * 0.7
        pts = [(hx - hr, y0)]
        for k in range(5):
            x = hx - hr + k * hr * 0.5
            pts += [(x, y0 - hr * (0.9 if k % 2 == 0 else 0.5))]
        pts += [(hx + hr, y0 - hr * 0.9), (hx + hr, y0)]
        f.poly(pts)
        f.glow_circle(hx, y0 - hr * 0.3, 1.4, (1, 0.85, 0.35))
    if "wizard_hat" in o:
        f.ellipse(hx, hy - hr * 0.7, hr * 2.0, hr * 0.42, -0.08)
        f.poly([(hx - hr * 1.0, hy - hr * 0.7), (hx + hr * 1.0, hy - hr * 0.8), (hx - hr * 0.8, hy - hr * 3.0),
                (hx - hr * 2.6, hy - hr * 3.8), (hx - hr * 1.4, hy - hr * 2.6)])
    if "hat" in o:
        f.ellipse(hx, hy - hr * 0.6, hr * 2.2, hr * 0.38, -0.05)
        f.poly([(hx - hr * 0.9, hy - hr * 0.6), (hx + hr * 0.9, hy - hr * 0.6), (hx + hr * 0.7, hy - hr * 1.7), (hx - hr * 0.8, hy - hr * 1.6)])
    if "tricorn" in o:
        f.poly([(hx - hr * 2.0, hy - hr * 0.4), (hx, hy - hr * 1.0), (hx + hr * 2.0, hy - hr * 0.4), (hx + hr * 0.9, hy - hr * 1.8),
                (hx, hy - hr * 1.4), (hx - hr * 0.9, hy - hr * 1.8)])
    if "mitre" in o:
        f.poly([(hx - hr * 0.9, hy - hr * 0.5), (hx + hr * 0.9, hy - hr * 0.5), (hx + hr * 0.6, hy - hr * 2.2), (hx, hy - hr * 2.8),
                (hx - hr * 0.6, hy - hr * 2.2)])
    if "mask" in o:
        f.glow_line([(hx + 1, hy - 1), (hx + hr * 0.9, hy - 1.5)], 1.1, (0.95, 0.95, 1.0), 0.9)
    if "spikes" in o:
        for k in range(5):
            a = -math.pi * (0.2 + k * 0.15)
            f.poly([(hx + math.cos(a - 0.2) * hr, hy + math.sin(a - 0.2) * hr), (hx + math.cos(a) * hr * 2.0, hy + math.sin(a) * hr * 2.0),
                    (hx + math.cos(a + 0.2) * hr, hy + math.sin(a + 0.2) * hr)])


def angel_wings(f, root, span, r):
    S = f.S
    x0, y0 = root
    for side, k in ((-1, 1.0), (1, 0.72)):
        # arm of the wing
        S.move_to(x0, y0)
        S.curve_to(x0 + side * span * 0.35 * k, y0 - span * 0.75, x0 + side * span * 0.8 * k, y0 - span * 0.95,
                   x0 + side * span * 1.05 * k, y0 - span * 0.8)
        S.curve_to(x0 + side * span * 0.7 * k, y0 - span * 0.55, x0 + side * span * 0.3 * k, y0 - span * 0.2, x0, y0 + span * 0.1)
        S.close_path()
        S.fill()
        # primary + secondary feathers fanning down
        n = 9
        for i in range(n):
            t = i / (n - 1)
            bx = x0 + side * span * k * (1.0 - t * 0.82)
            by = y0 - span * (0.8 - t * 0.55) + math.sin(t * math.pi) * -span * 0.1
            L = span * (0.55 + 0.35 * math.sin(t * math.pi * 0.8)) * (1.0 if i < n - 1 else 0.7)
            ang = math.pi / 2 + side * (0.55 - t * 0.6)
            S.save()
            S.translate(bx, by)
            S.rotate(ang)
            S.scale(L * 0.5, span * 0.07)
            S.arc(1, 0, 1, 0, TAU)
            S.restore()
            S.fill()


def bat_wings(f, root, span, r):
    S = f.S
    x0, y0 = root
    for side, k in ((-1, 1.0), (1, 0.7)):
        tip = (x0 + side * span * k, y0 - span * 0.8)
        S.move_to(x0, y0)
        S.line_to(x0 + side * span * 0.4 * k, y0 - span * 0.55)
        S.line_to(*tip)
        pts = [(x0 + side * span * 0.95 * k, y0 - span * 0.15), (x0 + side * span * 0.7 * k, y0 - span * 0.25),
               (x0 + side * span * 0.62 * k, y0 + span * 0.15), (x0 + side * span * 0.38 * k, y0 + span * 0.0),
               (x0 + side * span * 0.25 * k, y0 + span * 0.3)]
        for p in pts:
            S.line_to(*p)
        S.close_path()
        S.fill()
        f.line([(x0, y0), (x0 + side * span * 0.4 * k, y0 - span * 0.55), tip], 2.4)


def held(f, o, fh, bh, sc, r, bulk):
    L = sc.light
    gl = o.get("glow") if isinstance(o, dict) else None
    mag = mix(L, (1, 1, 1), 0.3)
    if "sword" in o or "sword_up" in o:
        ang = -1.25 if "sword" in o else -1.75
        blade(f, fh, ang, 42, 3.2, guard=8, glow=("glow_sword" in o))
    if "sword_down" in o:
        blade(f, fh, 1.75, 40, 3.2, guard=8)
    if "rapier" in o:
        blade(f, fh, -0.25, 48, 1.6, guard=6, glow=("glow_sword" in o))
    if "cutlass" in o:
        S = f.S
        x, y = fh
        S.move_to(x, y)
        S.curve_to(x + 14, y - 18, x + 26, y - 26, x + 34, y - 26)
        S.curve_to(x + 24, y - 20, x + 14, y - 10, x + 3, y + 2)
        S.fill()
    if "two_swords" in o:
        blade(f, bh, -2.0, 38, 2.6, guard=6, glow=("glow_sword" in o))
    if "dagger" in o:
        blade(f, fh, -0.7, 16, 2.6, guard=5, glow=("glow_dagger" in o))
        if "two_daggers" in o:
            blade(f, bh, -2.2, 16, 2.6, guard=5)
    if "axe" in o or "axe_up" in o:
        ang = -1.15 if "axe" in o else -1.8
        axe(f, fh, ang, 40)
        if "two_axes" in o:
            axe(f, bh, -2.2, 34)
    if "hammer" in o or "hammer_up" in o:
        ang = -1.15 if "hammer" in o else -1.8
        x, y = fh
        ex, ey = x + math.cos(ang) * 38, y + math.sin(ang) * 38
        f.line([(x - math.cos(ang) * 6, y - math.sin(ang) * 6), (ex, ey)], 3)
        f.S.save()
        f.S.translate(ex, ey)
        f.S.rotate(ang)
        f.S.rectangle(-6, -9, 12, 18)
        f.S.restore()
        f.S.fill()
    if "club" in o:
        x, y = fh
        ang = -1.0
        ex, ey = x + math.cos(ang) * 40, y + math.sin(ang) * 40
        S = f.S
        S.move_to(x, y)
        S.line_to(ex + math.sin(ang) * 7, ey - math.cos(ang) * 7)
        S.line_to(ex - math.sin(ang) * 7, ey + math.cos(ang) * 7)
        S.close_path()
        S.fill()
        f.circle(ex, ey, 7)
    if "spear" in o:
        x, y = fh
        ang = -0.35
        sx, sy = x - math.cos(ang) * 40, y - math.sin(ang) * 40
        ex, ey = x + math.cos(ang) * 40, y + math.sin(ang) * 40
        f.line([(sx, sy), (ex, ey)], 2.6)
        f.S.save()
        f.S.translate(ex, ey)
        f.S.rotate(ang)
        f.poly([(0, -4), (14, 0), (0, 4)])
        f.S.restore()
    if "pike_up" in o:
        x, y = fh
        f.line([(x, 0), (x, -138)], 2.4)
        f.poly([(x - 3.5, -136), (x, -152), (x + 3.5, -136)])
    if "staff" in o or "skullstaff" in o or "shovel" in o:
        x, y = fh
        top = -122
        f.line([(x, -1), (x + 2, top)], 3)
        if "skullstaff" in o:
            f.circle(x + 2, top - 5, 6)
            f.glow_circle(x + 4, top - 6, 1.3, (0.6, 1, 0.4))
        elif "shovel" in o:
            f.poly([(x - 5, -4), (x + 6, -4), (x + 5, 12), (x - 4, 12)])
            f.line([(x + 2, top), (x - 4, top - 4), (x + 8, top - 4)], 2.5)
        else:
            orb = o.get("orb_col") if isinstance(o, dict) else None
            col = orb or mag
            if "crook" in o:
                S = f.S
                S.set_line_width(3)
                S.arc(x + 8, top, 6, math.pi, TAU)
                S.stroke()
            else:
                f.line([(x - 4, top + 4), (x + 2, top - 2), (x + 8, top + 4)], 2)
                f.glow_circle(x + 2, top - 7, 4.8, col)
                f.glow_circle(x + 2, top - 7, 2.4, (1, 1, 1))
    if "bow" in o:
        x, y = fh
        S = f.S
        S.set_line_width(2.6)
        S.move_to(x - 4, y - 34)
        S.curve_to(x + 12, y - 20, x + 12, y + 20, x - 4, y + 34)
        S.stroke()
        S.set_line_width(0.8)
        bx, by = bh
        S.move_to(x - 4, y - 34)
        S.line_to(bx, by)
        S.line_to(x - 4, y + 34)
        S.stroke()
        # arrow
        f.line([(bx, by), (x + 22, y)], 1.4)
        f.poly([(x + 22, y - 2.5), (x + 28, y), (x + 22, y + 2.5)])
        if "glow_arrow" in o:
            f.glow_line([(bx + 4, by), (x + 26, y)], 1.2, mag)
    if "crossbow" in o:
        x, y = fh
        f.line([(x - 18, y + 3), (x + 10, y)], 4)
        S = f.S
        S.set_line_width(2.4)
        S.move_to(x + 4, y - 16)
        S.curve_to(x + 12, y - 6, x + 12, y + 6, x + 4, y + 16)
        S.stroke()
    if "shield" in o:
        x, y = (bh[0] + 2, bh[1] - 4) if "shield_back" in o else fh
        kind = "round" if "shield_round" in o else ("tower" if "shield_tower" in o else "kite")
        sx = x + 5
        if kind == "round":
            f.circle(sx, y, 16)
            f.E.set_source_rgba(*mix(L, (1, 1, 1), 0.2), 0.9)
            f.E.set_line_width(1.0)
            f.E.arc(sx, y, 15.5, -2.2, -0.6)
            f.E.stroke()
        elif kind == "tower":
            f.poly([(sx - 13, y - 26), (sx + 13, y - 26), (sx + 13, y + 22), (sx, y + 30), (sx - 13, y + 22)])
        else:
            f.poly([(sx - 13, y - 20), (sx + 13, y - 20), (sx + 12, y + 2), (sx, y + 28), (sx - 12, y + 2)])
        if "shield_emblem" in o:
            f.glow_line([(sx, y - 14), (sx, y + 14)], 1.6, mix(L, (1, 1, 1), 0.3), 0.85)
            f.glow_line([(sx - 8, y - 4), (sx + 8, y - 4)], 1.6, mix(L, (1, 1, 1), 0.3), 0.85)
    if "banner" in o:
        x, y = bh
        f.line([(x, 2), (x, -150)], 2.6)
        f.circle(x, -152, 2.8)
        S = f.S
        wv = r.uniform(-3, 3)
        S.move_to(x, -146)
        S.curve_to(x - 14, -142 + wv, x - 26, -150, x - 40, -144 + wv)
        S.line_to(x - 36, -112)
        S.line_to(x - 44, -100 + wv)
        S.curve_to(x - 28, -106, x - 14, -100, x, -106)
        S.close_path()
        S.fill()
        if "banner_emblem" in o:
            f.glow_circle(x - 20, -126, 4, mix(L, (1, 0.9, 0.5), 0.5), 0.9)
    if "lute" in o:
        f.ellipse(8, -56, 10, 7, -0.5)
        f.line([(12, -60), (34, -80)], 2.4)
    if "drum" in o:
        S = f.S
        f.poly([(-4, -56), (24, -56), (24, -32), (-4, -32)])
        f.ellipse(10, -56, 14, 4)
        f.line([fh, (fh[0] + 8, fh[1] - 14)], 1.6)
        f.circle(fh[0] + 8, fh[1] - 14, 2)
    if "book" in o:
        x, y = fh
        f.poly([(x - 10, y - 2), (x + 2, y + 2), (x + 14, y - 2), (x + 14, y + 6), (x + 2, y + 10), (x - 10, y + 6)])
        f.glow_poly([(x - 8, y - 1), (x + 2, y + 2), (x + 12, y - 1), (x + 12, y + 1), (x + 2, y + 4), (x - 8, y + 1)], mag, 0.85)
        for k in range(4):
            f.glow_circle(x + 2 + r.uniform(-12, 12), y - 8 - r.uniform(2, 22), r.uniform(0.8, 1.6), mag, 0.9)
    if "lantern" in o:
        x, y = fh
        f.line([(x, y), (x, y + 8)], 1)
        f.poly([(x - 4, y + 8), (x + 4, y + 8), (x + 3, y + 18), (x - 3, y + 18)])
        f.glow_circle(x, y + 13, 3.2, (1, 0.85, 0.45))
    if "torch" in o:
        x, y = fh
        f.line([(x, y + 8), (x + 2, y - 14)], 2.6)
        flame(f, x + 2, y - 16, 4.5)
    if "candle" in o:
        x, y = fh
        f.poly([(x - 2, y), (x + 2, y), (x + 2, y - 9), (x - 2, y - 9)])
        flame(f, x, y - 11, 2.0)
    if "flask" in o:
        x, y = fh
        col = (0.45, 1.0, 0.6) if not isinstance(o, dict) else o.get("liquid", (0.45, 1.0, 0.6))
        f.circle(x, y - 8, 6.5)
        f.line([(x, y - 14), (x, y - 20)], 3.2)
        f.glow_circle(x, y - 7, 4.6, col)
    if "orb" in o:
        x, y = fh
        col = o.get("orb_col", mag) if isinstance(o, dict) else mag
        f.glow_circle(x + 6, y - 6, 7, col)
        f.glow_circle(x + 6, y - 6, 3.5, (1, 1, 1))
    if "cast" in o:
        x, y = fh
        col = o.get("cast_col", mag) if isinstance(o, dict) else mag
        f.glow_circle(x + 8, y - 2, 6, col, 0.9)
        for k in range(6):
            a = r.uniform(0, TAU)
            d = r.uniform(8, 18)
            f.glow_circle(x + 8 + math.cos(a) * d, y - 2 + math.sin(a) * d, r.uniform(0.7, 1.5), col)
    if "scales" in o:
        x, y = fh
        f.line([(x, y), (x, y - 16)], 1.8)
        f.line([(x - 16, y - 16), (x + 16, y - 16)], 1.8)
        for s in (-1, 1):
            f.line([(x + s * 16, y - 16), (x + s * 16 - 5, y - 4)], 0.8)
            f.line([(x + s * 16, y - 16), (x + s * 16 + 5, y - 4)], 0.8)
            f.ellipse(x + s * 16, y - 3, 6, 2)
        f.glow_circle(x, y - 17, 2, (1, 0.9, 0.5))
    if "horn" in o:
        x, y = fh
        S = f.S
        S.move_to(x - 4, y - 24)
        S.curve_to(x + 6, y - 16, x + 18, y - 22, x + 26, y - 34)
        S.line_to(x + 30, y - 26)
        S.curve_to(x + 18, y - 10, x + 4, y - 12, x - 4, y - 20)
        S.close_path()
        S.fill()
    if "bomb" in o:
        x, y = fh
        f.circle(x + 2, y - 8, 7)
        f.line([(x + 6, y - 14), (x + 10, y - 20)], 1.2)
        f.glow_circle(x + 10, y - 21, 2.6, (1, 0.8, 0.3))
    if "sling" in o:
        x, y = fh
        f.line([(x, y), (x + 10, y - 16), (x + 14, y - 10)], 1)
        f.circle(x + 14, y - 10, 3)
    if "wrench" in o:
        x, y = fh
        f.line([(x, y), (x + 20, y - 18)], 3)
        f.circle(x + 22, y - 20, 5)
    if "strings" in o:
        x, y = fh
        f.line([(x - 6, y - 4), (x + 16, y - 4)], 2)
        for k in range(3):
            f.glow_line([(x - 4 + k * 9, y - 4), (x - 4 + k * 9 + 4, y + 44)], 0.5, mix(L, (1, 1, 1), 0.4), 0.8)
        # small puppet
        px, py = x + 10, y + 46
        f.circle(px, py, 4)
        f.line([(px, py + 3), (px, py + 18)], 3)
        f.line([(px - 7, py + 8), (px + 7, py + 8)], 2)
        f.line([(px, py + 18), (px - 4, py + 30)], 2)
        f.line([(px, py + 18), (px + 4, py + 30)], 2)
    if "net" in o:
        x, y = fh
        S = f.S
        S.set_line_width(0.8)
        for k in range(6):
            S.move_to(x - 20 + k * 8, y - 30)
            S.line_to(x - 26 + k * 10, y + 10)
        for k in range(5):
            S.move_to(x - 24, y - 28 + k * 9)
            S.line_to(x + 24, y - 26 + k * 9)
        S.stroke()
    if "bird_arm" in o:
        x, y = fh
        bird_small(f, x + 4, y - 8, 14, r, perched=True)
    if "basket" in o:
        x, y = bh
        f.poly([(x - 8, y), (x + 8, y), (x + 6, y + 10), (x - 6, y + 10)])
        S = f.S
        S.set_line_width(1.4)
        S.arc(x, y, 7, math.pi, TAU)
        S.stroke()
    if "quiver" in o:
        f.poly([(-16, -82), (-10, -86), (2, -50), (-4, -48)])
        for k in range(3):
            f.line([(-14 + k * 2, -84), (-18 + k * 3, -96)], 1.2)


def blade(f, hand, ang, length, width, guard=8, glow=False):
    x, y = hand
    ca, sa = math.cos(ang), math.sin(ang)
    px, py = -sa, ca
    ex, ey = x + ca * length, y + sa * length
    # grip
    f.line([(x - ca * 6, y - sa * 6), (x, y)], 2.6)
    f.line([(x + px * guard / 2, y + py * guard / 2), (x - px * guard / 2, y - py * guard / 2)], 2.2)
    pts = [(x + px * width / 2, y + py * width / 2), (ex + px * width * 0.3, ey + py * width * 0.3),
           (ex + ca * 4, ey + sa * 4), (ex - px * width * 0.3, ey - py * width * 0.3), (x - px * width / 2, y - py * width / 2)]
    f.poly(pts)
    if glow:
        f.glow_poly(pts, (0.85, 0.95, 1.0), 0.85)


def axe(f, hand, ang, length):
    x, y = hand
    ca, sa = math.cos(ang), math.sin(ang)
    ex, ey = x + ca * length, y + sa * length
    f.line([(x - ca * 6, y - sa * 6), (ex, ey)], 2.8)
    S = f.S
    S.save()
    S.translate(ex, ey)
    S.rotate(ang)
    S.move_to(-2, 0)
    S.line_to(-8, 12)
    S.curve_to(-2, 16, 6, 16, 10, 12)
    S.line_to(2, 0)
    S.close_path()
    S.fill()
    S.restore()


def bird_small(f, x, y, s, r, perched=False):
    S = f.S
    f.ellipse(x, y, s * 0.45, s * 0.28, -0.4)
    f.circle(x + s * 0.35, y - s * 0.3, s * 0.18)
    f.poly([(x + s * 0.48, y - s * 0.32), (x + s * 0.68, y - s * 0.24), (x + s * 0.48, y - s * 0.2)])
    if perched:
        f.poly([(x - s * 0.1, y - s * 0.1), (x - s * 0.9, y - s * 0.9), (x - s * 0.5, y + s * 0.1)])
    else:
        f.poly([(x, y), (x - s * 0.3, y - s * 1.1), (x + s * 0.2, y - s * 0.1)])
    f.poly([(x - s * 0.35, y + s * 0.05), (x - s * 0.8, y + s * 0.25), (x - s * 0.3, y + s * 0.2)])
