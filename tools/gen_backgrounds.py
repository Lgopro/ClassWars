#!/usr/bin/env python3
"""Procedurally paints the battlefield and menu backgrounds (original art).
Run from the project root: python3 tools/gen_backgrounds.py"""
import math, os
import numpy as np
import cairocffi as cairo
from PIL import Image, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "bg")
W, H = 1920, 1080
rng = np.random.default_rng(7)


def noise_layer(scale, amp):
    small = rng.random((H // scale + 2, W // scale + 2)).astype(np.float32)
    im = Image.fromarray((small * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC)
    return (np.asarray(im, dtype=np.float32) / 255.0 - 0.5) * amp


def paint(top, bottom, accent, runes=True, name="bg"):
    y = np.linspace(0, 1, H, dtype=np.float32)[:, None]
    base = np.zeros((H, W, 3), np.float32)
    for i in range(3):
        base[:, :, i] = top[i] * (1 - y) + bottom[i] * y
    tex = noise_layer(160, 0.10) + noise_layer(40, 0.06) + noise_layer(6, 0.035) + noise_layer(2, 0.02)
    base += tex[:, :, None] * 255 * 0.35
    # vignette
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    d = np.sqrt(((xx - W / 2) / (W / 2)) ** 2 + ((yy - H / 2) / (H / 2)) ** 2)
    vig = np.clip(1.15 - 0.55 * d ** 1.6, 0.25, 1.0)
    base *= vig[:, :, None]
    img = np.clip(base, 0, 255).astype(np.uint8)

    # Vector overlay: rune circles, stars and table line.
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H)
    ctx = cairo.Context(surf)
    ctx.set_source_rgba(0, 0, 0, 0)
    ctx.paint()
    cx, cy = W / 2, H / 2
    a = (accent[0] / 255, accent[1] / 255, accent[2] / 255)
    if runes:
        for r, wdt, al in [(430, 2.0, 0.10), (400, 1.0, 0.08), (300, 1.5, 0.07), (180, 1.0, 0.06)]:
            ctx.set_source_rgba(*a, al)
            ctx.set_line_width(wdt)
            ctx.arc(cx, cy, r, 0, 2 * math.pi)
            ctx.stroke()
        ctx.set_line_width(1.5)
        for k in range(24):
            ang = k / 24 * 2 * math.pi
            x1, y1 = cx + math.cos(ang) * 405, cy + math.sin(ang) * 405
            ctx.set_source_rgba(*a, 0.09)
            ctx.save()
            ctx.translate(x1, y1)
            ctx.rotate(ang)
            ctx.move_to(-6, -10); ctx.line_to(0, 10); ctx.line_to(6, -10)
            if k % 2:
                ctx.move_to(-6, 0); ctx.line_to(6, 0)
            ctx.stroke()
            ctx.restore()
        # star polygon inside
        pts = [(cx + math.cos(i * 2 * math.pi / 7 - math.pi / 2) * 300, cy + math.sin(i * 2 * math.pi / 7 - math.pi / 2) * 300) for i in range(7)]
        ctx.set_source_rgba(*a, 0.05)
        ctx.set_line_width(1.5)
        for i in range(7):
            ctx.move_to(*pts[i]); ctx.line_to(*pts[(i + 3) % 7])
        ctx.stroke()
    # drifting motes
    for _ in range(140):
        x, yv = rng.uniform(0, W), rng.uniform(0, H)
        r = rng.uniform(0.6, 2.2)
        ctx.set_source_rgba(*a, rng.uniform(0.05, 0.25))
        ctx.arc(x, yv, r, 0, 2 * math.pi)
        ctx.fill()
    surf.flush()
    buf = np.frombuffer(surf.get_data(), np.uint8).reshape(H, W, 4).astype(np.float32)
    alpha = buf[:, :, 3:4] / 255.0
    over = buf[:, :, [2, 1, 0]]  # BGRA -> RGB (premultiplied)
    out = img.astype(np.float32) * (1 - alpha) + over
    glow = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))
    os.makedirs(OUT, exist_ok=True)
    glow.save(os.path.join(OUT, name + ".png"))


paint((40, 36, 60), (58, 42, 50), (230, 196, 120), True, "battle_bg")
paint((26, 28, 52), (62, 34, 60), (190, 160, 255), True, "menu_bg")
print("backgrounds written")
