"""Card art engine: painted backgrounds + rim-lit silhouettes + emissive glows.

Every picture is drawn on a 360x212 logical canvas (rendered at SS x for antialiasing):
  * background (sky gradient, light source, clouds, stars, ridges, biome props, ground)
  * silhouette layer  S  (opaque shapes; colour is ignored, only alpha is used)
  * emissive layer    E  (glowing colours: eyes, fire, magic, windows)
Compositing: back-light halo -> dark silhouette -> rim light on the light side -> emissive + bloom
-> particles -> painterly filter -> vignette.
"""
import math
import random
import colorsys

import cairocffi as cairo
import cv2
import numpy as np

W, H = 360, 212
SS = 2  # supersampling


# ----------------------------------------------------------------- colour helpers
def hexc(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


def mix(a, b, t):
    return tuple(a[i] * (1 - t) + b[i] * t for i in range(3))


def hue_shift(c, dh=0.0, ds=1.0, dv=1.0):
    h, s, v = colorsys.rgb_to_hsv(*c)
    return colorsys.hsv_to_rgb((h + dh) % 1.0, max(0, min(1, s * ds)), max(0, min(1, v * dv)))


def clamp01(c):
    return tuple(max(0.0, min(1.0, x)) for x in c)


# ----------------------------------------------------------------- palettes
# Each palette: sky top, sky horizon, light colour, silhouette tint, particle colour, night?
PALETTES = {
    "dusk_forest": [("#1d2b3a", "#e8a25a", "#ffd58a", "#10140f", "#ffe7a8", False),
                    ("#24324a", "#f0c070", "#fff0b0", "#0f1510", "#fff4c4", False),
                    ("#1a2a2a", "#9fd07a", "#e8ffb0", "#0b120c", "#d8ff9a", False)],
    "night_arcane": [("#0b0f2e", "#3b4fb0", "#9fc4ff", "#070a1c", "#b8d4ff", True),
                     ("#120a2e", "#6b48c8", "#d0b0ff", "#0a0618", "#e0c8ff", True),
                     ("#071a2a", "#2f8fb8", "#a8f0ff", "#04101a", "#c8f8ff", True)],
    "battle_sunset": [("#2a0f12", "#e0602a", "#ffb060", "#140808", "#ffc070", False),
                      ("#331414", "#f08a3a", "#ffd090", "#180a08", "#ffd8a0", False),
                      ("#24161c", "#c84a3a", "#ff9a70", "#120a0c", "#ffb090", False)],
    "holy_dawn": [("#3a4a7a", "#ffe0a0", "#fff6d0", "#1a1a26", "#fff8e0", False),
                  ("#4a5a8a", "#ffd8b8", "#ffffff", "#1c1c2a", "#fffaf0", False),
                  ("#5a4a7a", "#ffcf80", "#fff0c0", "#1d1726", "#fff2d0", False)],
    "fel_night": [("#0c0612", "#5a1a6a", "#c070ff", "#08040c", "#d890ff", True),
                  ("#060c06", "#2f6a1a", "#9cff60", "#040804", "#b8ff80", True),
                  ("#140606", "#8a1a2a", "#ff5a6a", "#0a0406", "#ff8a7a", True)],
    "alchemy_lab": [("#0c1a1c", "#2f8a7a", "#9effd8", "#061010", "#c0ffe8", False),
                    ("#1c140a", "#b8782a", "#ffd88a", "#100a06", "#ffe8a8", False),
                    ("#14101c", "#7a5ab8", "#c8f0a0", "#0a0810", "#e0ffb0", False)],
    "day_plains": [("#3a6aa8", "#cfe4f0", "#fff8e0", "#1a2030", "#ffffff", False),
                   ("#4a78b0", "#f0e0c0", "#fff0c8", "#1c2030", "#fff8e8", False)],
    "storm": [("#10141c", "#4a5a6a", "#c8e8ff", "#080a10", "#e0f4ff", True),
              ("#141022", "#5a4a7a", "#e8d8ff", "#0a0812", "#f0e8ff", True)],
    "frost": [("#14243a", "#8ac8e8", "#e8fbff", "#0a1420", "#ffffff", False),
              ("#1a2040", "#a8b8f0", "#f0f4ff", "#0c1024", "#ffffff", True)],
    "fire": [("#1a0604", "#c8380c", "#ffb040", "#0c0402", "#ffc060", True),
             ("#200a04", "#e86a10", "#ffe080", "#100602", "#ffd070", True)],
    "swamp": [("#101a10", "#5a7a3a", "#d0e890", "#080c06", "#e0f8a0", False),
              ("#0e1418", "#4a6a6a", "#b0e8c8", "#060a0a", "#d0fff0", True)],
    "cave": [("#0a0a10", "#2a2430", "#ffb878", "#050508", "#ffd0a0", True),
             ("#06080c", "#1a2a3a", "#80d0ff", "#030406", "#b0e8ff", True)],
    "sky": [("#2a5a9a", "#f0d8b0", "#fff4d0", "#18202e", "#ffffff", False),
            ("#1a2a5a", "#e89a7a", "#ffd0a0", "#10141e", "#ffe8d0", False),
            ("#0e1a3a", "#5a7ac8", "#d0e0ff", "#080c1a", "#e8f0ff", True)],
    "void": [("#05030a", "#2a0a3a", "#b060ff", "#020104", "#d0a0ff", True),
             ("#020608", "#0a2a3a", "#40e0ff", "#010304", "#a0f8ff", True)],
    "golden": [("#3a240a", "#f0b040", "#fff0b0", "#1a1006", "#fff4c8", False)],
}


class Scene:
    def __init__(self, seed, palette, biome, rarity="common"):
        self.rng = random.Random(seed)
        r = self.rng
        opts = PALETTES[palette]
        top, hor, light, sil, part, night = r.choice(opts)
        dh = r.uniform(-0.025, 0.025)
        self.top = hue_shift(hexc(top), dh, r.uniform(0.85, 1.15), r.uniform(0.85, 1.15))
        self.hor = hue_shift(hexc(hor), dh, r.uniform(0.85, 1.1), r.uniform(0.9, 1.1))
        self.light = hexc(light)
        self.sil = hexc(sil)
        self.part = hexc(part)
        self.night = night
        self.biome = biome
        self.out_k = 1
        self.rarity = rarity
        self.horizon = r.uniform(118, 140)
        self.ground_y = r.uniform(176, 186)
        self.light_pos = (r.uniform(140, 220), r.uniform(70, 110))
        self.facing = r.choice([-1, 1])
        self.particles = None  # ("embers"|"motes"|"snow"|"sparks"|"leaves"|"bubbles"|"ash", density)
        self.rays = r.random() < 0.45
        self.has_ground = True
        self.extra_bg = []  # list of callables(ctx, scene) drawn into the background
        # Layers
        self.S_surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, W * SS, H * SS)
        self.E_surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, W * SS, H * SS)
        self.F_surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, W * SS, H * SS)  # far silhouettes (bg props)
        self.B_surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, W * SS, H * SS)  # glows BEHIND silhouettes
        self.S = cairo.Context(self.S_surf)
        self.E = cairo.Context(self.E_surf)
        self.F = cairo.Context(self.F_surf)
        self.B = cairo.Context(self.B_surf)
        for c in (self.S, self.E, self.F, self.B):
            c.scale(SS, SS)
            c.set_line_cap(cairo.LINE_CAP_ROUND)
            c.set_line_join(cairo.LINE_JOIN_ROUND)
        self.S.set_source_rgba(0, 0, 0, 1)
        self.F.set_source_rgba(0, 0, 0, 1)

    # ------------------------------------------------------------ background
    def _sky(self):
        y = np.linspace(0, 1, H * SS)[:, None]
        t = np.clip(y * H / self.horizon, 0, 1) ** 1.4
        top = np.array(self.top)
        hor = np.array(self.hor)
        sky = top[None, None, :] * (1 - t[..., None]) + hor[None, None, :] * t[..., None]
        sky = np.repeat(sky, W * SS, axis=1)
        # light source glow
        lx, ly = self.light_pos
        yy, xx = np.mgrid[0:H * SS, 0:W * SS] / SS
        d = np.sqrt((xx - lx) ** 2 + ((yy - ly) * 1.25) ** 2)
        glow = np.exp(-(d / 70.0) ** 2) * 0.85 + np.exp(-(d / 22.0) ** 2) * 0.6
        sky = sky + glow[..., None] * np.array(self.light)[None, None, :] * 0.8
        return np.clip(sky, 0, 1)

    def _stars(self, img):
        r = self.rng
        n = r.randint(40, 90)
        for _ in range(n):
            x, y = r.uniform(0, W), r.uniform(0, self.horizon * 0.8)
            b = r.uniform(0.3, 1.0)
            rad = r.choice([0.6, 0.6, 0.8, 1.1])
            cv2.circle(img, (int(x * SS), int(y * SS)), max(1, int(rad * SS * 0.6)), (b, b, b * 0.95), -1, cv2.LINE_AA)

    def _clouds(self, img):
        r = self.rng
        layer = np.zeros((H * SS, W * SS), np.float32)
        for _ in range(r.randint(4, 9)):
            cx, cy = r.uniform(-20, W + 20), r.uniform(15, self.horizon - 10)
            for _ in range(r.randint(3, 6)):
                ax, ay = r.uniform(25, 70), r.uniform(4, 9)
                cv2.ellipse(layer, (int((cx + r.uniform(-30, 30)) * SS), int((cy + r.uniform(-5, 5)) * SS)),
                            (int(ax * SS), int(ay * SS)), 0, 0, 360, r.uniform(0.25, 0.6), -1, cv2.LINE_AA)
        layer = cv2.GaussianBlur(layer, (0, 0), 6 * SS)
        # lit from the light source: bright near it, darker away
        lx, ly = self.light_pos
        yy, xx = np.mgrid[0:H * SS, 0:W * SS] / SS
        lit = np.clip(1.1 - np.sqrt((xx - lx) ** 2 + (yy - ly) ** 2) / 200.0, 0.15, 1.0)
        cl = mix(self.top, self.light, 0.55)
        dark = mix(self.top, (0, 0, 0), 0.2)
        col = np.array(dark)[None, None, :] * (1 - lit[..., None]) + np.array(cl)[None, None, :] * lit[..., None]
        a = layer[..., None] * 0.75
        return img * (1 - a) + col * a

    def ridge(self, base_y, amp, freq, rough=1.0):
        r = self.rng
        xs = np.linspace(0, W, W * SS // 2 + 1)
        y = np.full_like(xs, base_y)
        for k in range(1, 6):
            f = freq * (1.9 ** (k - 1))
            y -= amp / (k ** (1.1 / rough)) * np.sin(xs / W * math.tau * f + r.uniform(0, math.tau))
        return xs, y

    def _fill_poly_layer(self, img, xs, ys, color, alpha=1.0, blur=0):
        mask = np.zeros((H * SS, W * SS), np.float32)
        pts = np.stack([xs * SS, ys * SS], axis=1)
        pts = np.vstack([pts, [[W * SS, H * SS], [0, H * SS]]]).astype(np.int32)
        cv2.fillPoly(mask, [pts], 1.0, cv2.LINE_AA)
        if blur:
            mask = cv2.GaussianBlur(mask, (0, 0), blur * SS)
        a = mask[..., None] * alpha
        return img * (1 - a) + np.array(color)[None, None, :] * a

    def background(self):
        img = self._sky()
        if self.night:
            self._stars(img)
        if self.biome not in ("cave", "void_space"):
            img = self._clouds(img)
        hz = self.horizon
        far = mix(self.hor, self.sil, 0.35)
        mid = mix(self.hor, self.sil, 0.62)
        b = self.biome
        if b == "void_space":
            self.has_ground = False
            return img
        if b == "sky":
            # sea of clouds below
            xs, ys = self.ridge(hz + 30, 6, 3)
            img = self._fill_poly_layer(img, xs, ys, mix(self.hor, self.light, 0.35), 0.9, blur=3)
            xs, ys = self.ridge(hz + 55, 8, 2)
            img = self._fill_poly_layer(img, xs, ys, mix(self.hor, self.top, 0.4), 0.95, blur=2)
            self.has_ground = False
            return img
        if b == "cave":
            # cave mouth framing: dark rock arch top and sides
            xs, ys = self.ridge(hz + 8, 10, 2)
            img = self._fill_poly_layer(img, xs, ys, far, 1.0)
        elif b in ("mountains", "frost"):
            xs, ys = self.ridge(hz - 30, 26, 1.6, 1.6)
            img = self._fill_poly_layer(img, xs, ys, mix(far, self.hor, 0.35), 1.0)
            xs, ys = self.ridge(hz - 5, 18, 2.2, 1.5)
            img = self._fill_poly_layer(img, xs, ys, far, 1.0)
        else:
            xs, ys = self.ridge(hz - 8, 12, 1.5)
            img = self._fill_poly_layer(img, xs, ys, mix(far, self.hor, 0.25), 1.0)
            xs, ys = self.ridge(hz + 4, 8, 2.5)
            img = self._fill_poly_layer(img, xs, ys, far, 1.0)
        # mist band
        mist = np.zeros((H * SS, W * SS), np.float32)
        cv2.rectangle(mist, (0, int((hz + 2) * SS)), (W * SS, int((hz + 16) * SS)), 1.0, -1)
        mist = cv2.GaussianBlur(mist, (0, 0), 8 * SS)[..., None] * 0.35
        img = img * (1 - mist) + np.array(mix(self.hor, self.light, 0.3))[None, None, :] * mist
        self._midground()
        return img

    def _midground(self):
        """Biome props drawn into F (far silhouettes, composited with haze)."""
        r = self.rng
        F = self.F
        hz = self.horizon
        b = self.biome
        base = hz + 10
        if b in ("forest", "swamp"):
            for _ in range(r.randint(10, 18)):
                x = r.uniform(-10, W + 10)
                if abs(x - 180) < 50 and r.random() < 0.7:
                    continue
                h = r.uniform(25, 60)
                if b == "swamp" or r.random() < 0.35:
                    tree_round(F, x, base + r.uniform(0, 12), h, r)
                else:
                    tree_pine(F, x, base + r.uniform(0, 12), h, r)
        elif b == "castle":
            castle(F, r.uniform(40, 90) if r.random() < 0.5 else r.uniform(270, 320), base + 4, r.uniform(40, 60), r)
            for _ in range(r.randint(3, 6)):
                tree_pine(F, r.uniform(0, W), base + r.uniform(4, 14), r.uniform(15, 30), r)
        elif b == "battlefield":
            for _ in range(r.randint(5, 9)):
                x = r.uniform(0, W)
                if abs(x - 180) < 60:
                    continue
                banner_pole(F, x, base + r.uniform(6, 18), r.uniform(30, 55), r)
            for _ in range(r.randint(2, 4)):
                tree_dead(F, r.choice([r.uniform(0, 100), r.uniform(260, 360)]), base + 14, r.uniform(25, 40), r)
        elif b == "temple":
            x = r.choice([r.uniform(30, 90), r.uniform(270, 330)])
            temple_far(F, x, base + 6, r.uniform(35, 55), r)
            for _ in range(r.randint(2, 4)):
                x2 = r.uniform(0, W)
                if abs(x2 - 180) > 55:
                    pillar_broken(F, x2, base + r.uniform(8, 16), r.uniform(18, 34), r)
        elif b == "graveyard":
            for _ in range(r.randint(8, 14)):
                x = r.uniform(0, W)
                if abs(x - 180) < 40:
                    continue
                tombstone(F, x, base + r.uniform(14, 34), r.uniform(8, 16), r)
            for _ in range(r.randint(2, 3)):
                tree_dead(F, r.choice([r.uniform(0, 90), r.uniform(270, 360)]), base + 18, r.uniform(40, 70), r)
        elif b == "arcane":
            for _ in range(r.randint(1, 2)):
                x = r.choice([r.uniform(20, 90), r.uniform(270, 340)])
                wizard_tower(F, x, base + 8, r.uniform(60, 95), r, self)
            for _ in range(r.randint(3, 6)):
                floating_rock(F, r.uniform(0, W), r.uniform(25, hz - 25), r.uniform(5, 14), r)
        elif b == "hell":
            for _ in range(r.randint(4, 8)):
                x = r.uniform(0, W)
                if abs(x - 180) < 45:
                    continue
                spire(F, x, base + r.uniform(6, 20), r.uniform(25, 60), r)
        elif b == "lab":
            for _ in range(r.randint(3, 5)):
                x = r.choice([r.uniform(5, 110), r.uniform(250, 355)])
                flask_shape(F, x, base + r.uniform(30, 50), r.uniform(18, 34), r)
        elif b == "plains":
            for _ in range(r.randint(3, 7)):
                x = r.uniform(0, W)
                if abs(x - 180) < 60:
                    continue
                tree_round(F, x, base + r.uniform(2, 12), r.uniform(15, 30), r)
        elif b in ("mountains", "frost"):
            for _ in range(r.randint(4, 9)):
                x = r.uniform(0, W)
                if abs(x - 180) < 55:
                    continue
                tree_pine(F, x, base + r.uniform(6, 20), r.uniform(18, 38), r)
        elif b == "coast":
            # calm sea band with light reflection is drawn via emissive streaks
            for k in range(14):
                x = lx_ = self.light_pos[0] + r.uniform(-60, 60)
                y = base + r.uniform(-4, 30)
                self.emi(self.light, 0.35)
                self.E.rectangle(x - r.uniform(4, 16), y, r.uniform(8, 32), 0.9)
                self.E.fill()
        elif b == "cave":
            # stalactites
            for _ in range(r.randint(8, 14)):
                x = r.uniform(0, W)
                h = r.uniform(15, 55)
                w = r.uniform(5, 14)
                F.move_to(x - w, -2)
                F.line_to(x + w, -2)
                F.line_to(x + r.uniform(-2, 2), h)
                F.close_path()
                F.fill()
            F.rectangle(-5, -5, W + 10, 14)
            F.fill()

    def ground(self):
        """Foreground ground strip drawn into S so subjects stand on it."""
        if not self.has_ground:
            return
        r = self.rng
        S = self.S
        gy = self.ground_y
        S.move_to(-5, H + 5)
        S.line_to(-5, gy + r.uniform(-4, 4))
        x = -5
        while x < W + 5:
            x += r.uniform(14, 30)
            S.line_to(x, gy + r.uniform(-3, 4))
        S.line_to(W + 5, H + 5)
        S.close_path()
        S.fill()
        # tufts / rocks
        for _ in range(r.randint(6, 14)):
            x = r.uniform(0, W)
            if self.biome in ("forest", "plains", "swamp", "battlefield"):
                for k in range(r.randint(2, 5)):
                    S.set_line_width(r.uniform(0.8, 1.6))
                    S.move_to(x + k * 1.5, gy + 2)
                    S.line_to(x + k * 1.5 + r.uniform(-4, 4), gy - r.uniform(4, 10))
                    S.stroke()
            else:
                S.arc(x, gy + 2, r.uniform(2, 6), math.pi, 0)
                S.fill()

    # ------------------------------------------------------------ compositing
    def _mask(self, surf):
        a = np.ndarray((H * SS, W * SS, 4), np.uint8, surf.get_data())
        return a[..., 3].astype(np.float32) / 255.0

    def _rgba(self, surf):
        a = np.ndarray((H * SS, W * SS, 4), np.uint8, surf.get_data()).astype(np.float32) / 255.0
        # cairo is premultiplied BGRA
        return a[..., [2, 1, 0]], a[..., 3]

    def render(self, path):
        r = self.rng
        img = self.background()
        lx, ly = self.light_pos
        # far props with haze
        fm = self._mask(self.F_surf)
        if fm.any():
            fc = mix(self.hor, self.sil, 0.5)
            a = fm[..., None]
            img = img * (1 - a) + np.array(fc)[None, None, :] * a
        # God rays
        if self.rays:
            rays = np.zeros((H * SS, W * SS), np.float32)
            for _ in range(r.randint(5, 9)):
                ang = r.uniform(0.25, math.pi - 0.25)
                spread = r.uniform(0.02, 0.06)
                p0 = (lx * SS, ly * SS)
                L = 600 * SS
                pts = np.array([p0, (p0[0] + math.cos(ang - spread) * L, p0[1] + math.sin(ang - spread) * L),
                                (p0[0] + math.cos(ang + spread) * L, p0[1] + math.sin(ang + spread) * L)], np.int32)
                cv2.fillPoly(rays, [pts], r.uniform(0.25, 0.6), cv2.LINE_AA)
            rays = cv2.GaussianBlur(rays, (0, 0), 5 * SS)
            yy, xx = np.mgrid[0:H * SS, 0:W * SS] / SS
            fall = np.exp(-np.sqrt((xx - lx) ** 2 + (yy - ly) ** 2) / 150.0)
            img = img + (rays * fall)[..., None] * np.array(self.light)[None, None, :] * 0.35
        bc, ba = self._rgba(self.B_surf)
        if ba.any():
            img = img + cv2.GaussianBlur(bc, (0, 0), 6 * SS) * 1.2
            img = img * (1 - ba[..., None] * 0.6) + bc * 0.9
        m = self._mask(self.S_surf)
        # back-light halo around silhouettes
        halo = cv2.GaussianBlur(m, (0, 0), 10 * SS) - m * 0.6
        halo = np.clip(halo, 0, 1)
        img = img + halo[..., None] * np.array(self.light)[None, None, :] * 0.35
        # silhouette with a faint vertical gradient (lighter at top, picks up sky)
        yy = np.linspace(0, 1, H * SS)[:, None, None]
        silc = np.array(self.sil)[None, None, :] * (1 - yy * 0.3) + np.array(mix(self.sil, self.top, 0.35))[None, None, :] * 0.0
        silc = silc + (1 - yy) * np.array(mix(self.top, self.light, 0.3))[None, None, :] * 0.10
        a = m[..., None]
        img = img * (1 - a) + silc * a
        # rim light: edge facing the light source
        cx = (m * np.arange(W * SS)[None, :]).sum() / max(1, m.sum()) / SS
        cy = (m * np.arange(H * SS)[:, None]).sum() / max(1, m.sum()) / SS
        dx, dy = lx - cx, ly - cy
        n = math.hypot(dx, dy) or 1
        sx, sy = -dx / n * 1.6 * SS, -dy / n * 1.6 * SS
        M = np.float32([[1, 0, sx], [0, 1, sy]])
        shifted = cv2.warpAffine(m, M, (W * SS, H * SS))
        rim = np.clip(m - shifted, 0, 1)
        rim = cv2.GaussianBlur(rim, (0, 0), 0.6 * SS)
        # all-round thin edge (weaker)
        er = cv2.erode(m, np.ones((3, 3), np.uint8), iterations=1)
        edge = np.clip(m - er, 0, 1) * 0.25
        img = img + (rim * 0.85 + edge)[..., None] * np.array(self.light)[None, None, :]
        # emissive with bloom
        ec, ea = self._rgba(self.E_surf)
        if ea.any():
            bloom = cv2.GaussianBlur(ec, (0, 0), 6 * SS) * 1.4 + cv2.GaussianBlur(ec, (0, 0), 2 * SS) * 0.8
            img = img + bloom
            img = img * (1 - ea[..., None]) + ec  # premultiplied over
        img = np.clip(img, 0, 1)
        # particles
        self._particles(img)
        # to uint8, downsample, painterly, vignette, grain
        OW, OH = W * self.out_k, H * self.out_k
        out = (np.clip(img, 0, 1) * 255).astype(np.uint8)
        out = cv2.resize(out, (OW, OH), interpolation=cv2.INTER_AREA)
        bgr = out[..., ::-1].copy()
        f = bgr.astype(np.float32)
        nrng = np.random.default_rng(int(r.random() * 1e9))
        blot = cv2.GaussianBlur(nrng.normal(0, 1, (OH, OW, 1)).astype(np.float32), (0, 0), 6 * self.out_k)
        blot = blot / (np.abs(blot).max() + 1e-6)
        f *= (1 + blot[..., None] * 0.07) if blot.ndim == 2 else (1 + blot * 0.07)
        yy, xx = np.mgrid[0:OH, 0:OW]
        v = 1 - 0.38 * (((xx - OW / 2) / (OW / 2)) ** 2 * 0.6 + ((yy - OH / 2) / (OH / 2)) ** 2 * 0.8)
        f *= np.clip(v, 0.5, 1)[..., None]
        noise = nrng.normal(0, 2.2, (OH, OW, 1))
        f += noise
        bgr = np.clip(f, 0, 255).astype(np.uint8)
        cv2.imwrite(path, bgr, [cv2.IMWRITE_WEBP_QUALITY, 84])
        return bgr

    def _particles(self, img):
        if not self.particles:
            return
        kind, dens = self.particles
        r = self.rng
        col = np.array(self.part)
        if kind == "embers":
            col = np.array((1.0, 0.62, 0.25))
        elif kind == "snow":
            col = np.array((0.95, 0.97, 1.0))
        elif kind == "fel":
            col = np.array((0.6, 1.0, 0.4))
        layer = np.zeros((H * SS, W * SS), np.float32)
        n = int(dens * r.uniform(18, 32))
        lx, ly = self.light_pos
        for _ in range(n):
            x, y = r.gauss(lx, 90), r.gauss(ly + 20, 55)
            if kind in ("snow", "embers", "fel", "ash"):
                x, y = r.uniform(0, W), r.uniform(0, H)
            rad = r.uniform(0.4, 1.1)
            if kind in ("snow", "bubbles"):
                rad *= 1.4
            if kind == "bubbles":
                cv2.circle(layer, (int(x * SS), int(y * SS)), int(rad * 2 * SS), r.uniform(0.4, 0.8), max(1, SS // 2), cv2.LINE_AA)
            else:
                cv2.circle(layer, (int(x * SS), int(y * SS)), max(1, int(rad * SS)), r.uniform(0.5, 1.0), -1, cv2.LINE_AA)
        glow = cv2.GaussianBlur(layer, (0, 0), 2.5 * SS) * 1.2 + layer
        img += glow[..., None] * col[None, None, :]

    # convenience: emissive colour
    def emi(self, rgb, a=1.0):
        self.E.set_source_rgba(rgb[0], rgb[1], rgb[2], a)


# ----------------------------------------------------------------- background props (silhouettes)
def tree_pine(c, x, y, h, r):
    w = h * r.uniform(0.28, 0.4)
    c.rectangle(x - h * 0.03, y - h * 0.2, h * 0.06, h * 0.2)
    c.fill()
    tiers = r.randint(3, 5)
    for i in range(tiers):
        t0 = i / tiers
        yb = y - h * 0.12 - t0 * h * 0.75
        ww = w * (1 - t0 * 0.7)
        c.move_to(x - ww, yb)
        c.line_to(x + ww, yb)
        c.line_to(x, yb - h * 0.38)
        c.close_path()
        c.fill()


def tree_round(c, x, y, h, r):
    c.set_line_width(h * 0.07)
    c.move_to(x, y)
    c.line_to(x + r.uniform(-2, 2), y - h * 0.55)
    c.stroke()
    for _ in range(r.randint(4, 7)):
        c.arc(x + r.uniform(-h * 0.25, h * 0.25), y - h * r.uniform(0.6, 0.9), h * r.uniform(0.16, 0.26), 0, math.tau)
        c.fill()


def tree_dead(c, x, y, h, r):
    def branch(x0, y0, ang, L, wdt, depth):
        x1, y1 = x0 + math.cos(ang) * L, y0 + math.sin(ang) * L
        c.set_line_width(wdt)
        c.move_to(x0, y0)
        c.line_to(x1, y1)
        c.stroke()
        if depth > 0:
            for _ in range(2):
                branch(x1, y1, ang + r.uniform(-0.7, 0.7), L * r.uniform(0.55, 0.75), wdt * 0.6, depth - 1)
    branch(x, y, -math.pi / 2 + r.uniform(-0.15, 0.15), h * 0.45, h * 0.08, 4)


def castle(c, x, y, h, r):
    w = h * 1.4
    c.rectangle(x - w / 2, y - h * 0.45, w, h * 0.45)
    c.fill()
    for i in range(int(w / 6)):
        c.rectangle(x - w / 2 + i * 6, y - h * 0.45 - 3, 3.5, 3)
        c.fill()
    for tx in (x - w / 2, x + w / 2, x + r.uniform(-w * 0.2, w * 0.2)):
        th = h * r.uniform(0.7, 1.0)
        tw = h * 0.18
        c.rectangle(tx - tw / 2, y - th, tw, th)
        c.fill()
        c.move_to(tx - tw * 0.7, y - th)
        c.line_to(tx + tw * 0.7, y - th)
        c.line_to(tx, y - th - h * 0.3)
        c.close_path()
        c.fill()


def banner_pole(c, x, y, h, r):
    c.set_line_width(1.2)
    c.move_to(x, y)
    c.line_to(x + r.uniform(-4, 4), y - h)
    c.stroke()
    fx = x + r.uniform(-4, 4)
    c.move_to(fx, y - h)
    c.curve_to(fx + 6, y - h + 2, fx + 10, y - h - 2, fx + 16, y - h + 3)
    c.line_to(fx + 14, y - h + 10)
    c.curve_to(fx + 9, y - h + 7, fx + 5, y - h + 11, fx, y - h + 9)
    c.close_path()
    c.fill()


def temple_far(c, x, y, h, r):
    w = h * 1.3
    c.rectangle(x - w / 2, y - 4, w, 4)
    c.fill()
    n = 5
    for i in range(n):
        cx = x - w / 2 + 4 + i * (w - 8) / (n - 1)
        c.rectangle(cx - 2, y - h * 0.7, 4, h * 0.7)
        c.fill()
    c.move_to(x - w / 2 - 3, y - h * 0.7)
    c.line_to(x + w / 2 + 3, y - h * 0.7)
    c.line_to(x, y - h)
    c.close_path()
    c.fill()


def pillar_broken(c, x, y, h, r):
    w = h * 0.22
    c.move_to(x - w / 2, y)
    c.line_to(x - w / 2, y - h)
    c.line_to(x - w * 0.1, y - h + r.uniform(2, 6))
    c.line_to(x + w * 0.2, y - h - r.uniform(0, 4))
    c.line_to(x + w / 2, y - h + r.uniform(2, 7))
    c.line_to(x + w / 2, y)
    c.close_path()
    c.fill()


def tombstone(c, x, y, h, r):
    w = h * 0.6
    if r.random() < 0.35:
        c.rectangle(x - 1, y - h, 2, h)
        c.rectangle(x - w * 0.45, y - h * 0.7, w * 0.9, 2)
        c.fill()
        return
    c.move_to(x - w / 2, y)
    c.line_to(x - w / 2, y - h + w / 2)
    c.arc(x, y - h + w / 2, w / 2, math.pi, 0)
    c.line_to(x + w / 2, y)
    c.close_path()
    c.fill()


def wizard_tower(c, x, y, h, r, scene):
    w = h * 0.2
    c.move_to(x - w * 0.6, y)
    c.line_to(x - w * 0.45, y - h * 0.75)
    c.line_to(x + w * 0.45, y - h * 0.75)
    c.line_to(x + w * 0.6, y)
    c.close_path()
    c.fill()
    c.move_to(x - w * 0.8, y - h * 0.75)
    c.line_to(x + w * 0.8, y - h * 0.75)
    c.line_to(x + r.uniform(-3, 3), y - h)
    c.close_path()
    c.fill()
    # glowing windows
    E = scene.E
    scene.emi(mix(scene.light, (1, 0.9, 0.6), 0.5), 0.9)
    for k in range(r.randint(1, 3)):
        wy = y - h * r.uniform(0.25, 0.65)
        E.rectangle(x - 1.2, wy, 2.4, 3.5)
        E.fill()


def floating_rock(c, x, y, s, r):
    c.move_to(x - s, y)
    c.line_to(x + s, y - s * 0.1)
    c.line_to(x + s * 0.3, y + s * 0.9)
    c.line_to(x - s * 0.2, y + s * 0.6)
    c.close_path()
    c.fill()


def spire(c, x, y, h, r):
    w = h * r.uniform(0.12, 0.2)
    c.move_to(x - w, y)
    c.curve_to(x - w * 0.6, y - h * 0.5, x + r.uniform(-6, 6), y - h * 0.8, x + r.uniform(-4, 4), y - h)
    c.curve_to(x + w * 0.2, y - h * 0.6, x + w * 0.5, y - h * 0.3, x + w, y)
    c.close_path()
    c.fill()


def flask_shape(c, x, y, h, r):
    rb = h * 0.32
    c.arc(x, y - rb, rb, 0, math.tau)
    c.fill()
    c.rectangle(x - rb * 0.25, y - h, rb * 0.5, h - rb)
    c.fill()
