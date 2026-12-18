#!/usr/bin/env python3
"""Synthesizes all sound effects and the ambient music loop (original audio).
Run from the project root: python3 tools/gen_sfx.py"""
import os, wave
import numpy as np

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "sfx")
rng = np.random.default_rng(3)


def t(d):
    return np.arange(int(SR * d)) / SR


def env(n, a=0.005, r=0.2, curve=4.0):
    e = np.ones(n)
    na = max(1, int(a * SR))
    e[:na] = np.linspace(0, 1, na)
    tail = np.linspace(0, 1, n - na)
    e[na:] = np.exp(-curve * tail) * (1 - tail) if r else 1
    return e


def sine(f, d, phase=0):
    tt = t(d)
    if callable(f):
        return np.sin(2 * np.pi * np.cumsum(f(tt)) / SR + phase)
    return np.sin(2 * np.pi * f * tt + phase)


def noise(d):
    return rng.uniform(-1, 1, int(SR * d))


def lowpass(x, k):
    k = max(1, int(k))
    return np.convolve(x, np.ones(k) / k, mode="same")


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[: len(p)] += p
    return out


def delay(x, secs, fb=0.35, taps=3):
    out = np.copy(x)
    pad = np.zeros(int(secs * SR * taps) + 1)
    out = np.concatenate([out, pad])
    for i in range(1, taps + 1):
        s = int(secs * SR * i)
        out[s : s + len(x)] += x * (fb ** i)
    return out


def save(name, x, gain=0.8):
    x = x / (np.max(np.abs(x)) + 1e-9) * gain
    data = (x * 32767).astype(np.int16)
    os.makedirs(OUT, exist_ok=True)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


def note(f, d, harm=(1, 0.5, 0.25), a=0.01, curve=3.0):
    x = sum(h * sine(f * (i + 1), d) for i, h in enumerate(harm))
    return x * env(len(x), a, 1, curve)


# UI
save("click", note(880, 0.06, (1, 0.3), 0.001, 8) + lowpass(noise(0.06), 3) * env(int(0.06 * SR), 0.001, 1, 20) * 0.3, 0.5)
save("error", mix(note(160, 0.12, (1, 0.6, 0.4), 0.002, 2), np.concatenate([np.zeros(int(0.13 * SR)), note(130, 0.16, (1, 0.6, 0.4), 0.002, 2)])), 0.5)
# Cards
sw = lowpass(noise(0.25), 6) * env(int(0.25 * SR), 0.06, 1, 3) * sine(lambda tt: 300 + 2000 * tt, 0.25) * 0.3 + lowpass(noise(0.25), 2) * env(int(0.25 * SR), 0.08, 1, 5)
save("card_draw", sw, 0.45)
save("card_play", mix(lowpass(noise(0.15), 10) * env(int(0.15 * SR), 0.002, 1, 12), note(523, 0.4, (1, 0.4), 0.005, 5) * 0.4, note(784, 0.5, (1, 0.3), 0.02, 5) * 0.25), 0.6)
save("summon", mix(sine(lambda tt: 90 - 40 * tt, 0.5) * env(int(0.5 * SR), 0.005, 1, 6), lowpass(noise(0.3), 30) * env(int(0.3 * SR), 0.002, 1, 10) * 0.8, delay(note(392, 0.3, (1, 0.5), 0.01, 6) * 0.3, 0.08)), 0.75)
save("spell", delay(mix(*[np.concatenate([np.zeros(int(i * 0.04 * SR)), note(f, 0.35, (1, 0.2), 0.003, 6)]) for i, f in enumerate([1047, 1319, 1568, 2093])]), 0.09), 0.5)
# Combat
save("attack", lowpass(noise(0.28), 4) * env(int(0.28 * SR), 0.12, 1, 6) * (0.5 + 0.5 * sine(lambda tt: 200 + 900 * tt, 0.28)), 0.55)
save("hit", mix(sine(lambda tt: 160 - 100 * tt, 0.3) * env(int(0.3 * SR), 0.001, 1, 9), lowpass(noise(0.18), 3) * env(int(0.18 * SR), 0.001, 1, 18)), 0.8)
save("death", mix(sine(lambda tt: 400 * np.exp(-3 * tt), 0.7) * env(int(0.7 * SR), 0.005, 1, 3) * 0.6, lowpass(noise(0.6), 25) * env(int(0.6 * SR), 0.01, 1, 4)), 0.7)
save("shield", mix(*[sine(f, 0.8) * env(int(0.8 * SR), 0.001, 1, 5 + i) * a for i, (f, a) in enumerate([(523, 1), (1307, 0.5), (2114, 0.35), (3021, 0.2)])], lowpass(noise(0.05), 2) * 0.5), 0.6)
save("heal", delay(mix(*[np.concatenate([np.zeros(int(i * 0.07 * SR)), note(f, 0.6, (1, 0.25), 0.02, 4)]) for i, f in enumerate([523, 659, 784, 1047, 1319])]), 0.12, 0.3), 0.55)
# Abilities
arrow = sine(lambda tt: 2600 - 1800 * tt / 0.35, 0.35) * env(int(0.35 * SR), 0.01, 1, 2) * 0.35
thunk = np.concatenate([np.zeros(int(0.33 * SR)), mix(sine(lambda tt: 220 - 150 * tt, 0.2) * env(int(0.2 * SR), 0.001, 1, 10), lowpass(noise(0.1), 4) * env(int(0.1 * SR), 0.001, 1, 25) * 0.7)])
save("arrow", mix(arrow, thunk, lowpass(noise(0.35), 3) * env(int(0.35 * SR), 0.2, 1, 3) * 0.2), 0.7)
arc = mix(*[sine(f, 1.0) * (0.6 + 0.4 * sine(7, 1.0)) * env(int(1.0 * SR), 0.15, 1, 3) for f in (330, 415, 494, 660)])
boom = np.concatenate([np.zeros(int(0.35 * SR)), mix(sine(lambda tt: 120 - 70 * tt, 0.7) * env(int(0.7 * SR), 0.002, 1, 5) * 1.5, lowpass(noise(0.6), 40) * env(int(0.6 * SR), 0.002, 1, 5))])
save("arcane", mix(arc * 0.5, boom), 0.8)
save("transform", mix(sine(lambda tt: 200 + 1600 * tt ** 2, 0.8) * (0.5 + 0.5 * sine(18, 0.8)) * env(int(0.8 * SR), 0.05, 1, 2), delay(note(1568, 0.3, (1,), 0.005, 5) * 0.3, 0.1)), 0.6)
save("dark", mix(sine(lambda tt: 110 - 40 * tt, 0.9) * (1 + 0.5 * sine(31, 0.9)) * env(int(0.9 * SR), 0.05, 1, 2), lowpass(noise(0.9), 60) * env(int(0.9 * SR), 0.1, 1, 2) * 1.2, sine(55, 0.9) * env(int(0.9 * SR), 0.1, 1, 2)), 0.7)
save("fatigue", mix(sine(lambda tt: 80 - 30 * tt, 0.5) * env(int(0.5 * SR), 0.002, 1, 6), lowpass(noise(0.4), 50) * env(int(0.4 * SR), 0.002, 1, 6)), 0.7)
# Flow
def horn(freqs, d, gap):
    parts = []
    for i, f in enumerate(freqs):
        x = sum(0.6 / (k + 1) * sine(f * (k + 1), d) for k in range(6)) * env(int(d * SR), 0.03, 1, 2.5)
        parts.append(np.concatenate([np.zeros(int(i * gap * SR)), lowpass(x, 3)]))
    return mix(*parts)
save("turn", horn([392, 523], 0.45, 0.14), 0.45)
save("victory", delay(horn([523, 659, 784, 1047], 0.7, 0.16), 0.15, 0.3), 0.6)
save("defeat", delay(horn([440, 415, 349, 294], 0.8, 0.28), 0.18, 0.3), 0.55)

# Ambient music loop: slow pad chords (Am - F - C - G), seamless 32 s.
def pad(freqs, d):
    x = np.zeros(int(d * SR))
    for f in freqs:
        for det in (-0.6, 0.6):
            x += sine(f + det, d) * 0.5 + sine((f + det) * 2, d) * 0.12
    e = np.ones_like(x)
    ramp = int(1.5 * SR)
    e[:ramp] = np.linspace(0, 1, ramp)
    e[-ramp:] = np.linspace(1, 0, ramp)
    return x * e
chords = [(110, 220, 261.6, 329.6), (87.3, 174.6, 220, 261.6), (130.8, 196, 261.6, 329.6), (98, 196, 246.9, 293.7)]
seg = 8.0
music = np.zeros(int(seg * 4 * SR) + int(1.5 * SR))
for i, ch in enumerate(chords):
    p = pad(ch, seg + 1.5)
    s = int(i * seg * SR)
    music[s : s + len(p)] += p
# wrap the tail onto the start for a seamless loop
tail = music[int(seg * 4 * SR):]
music = music[: int(seg * 4 * SR)]
music[: len(tail)] += tail
music = lowpass(music, 8)
# (music is now made by tools/gen_music.py; the old ambient loop is no longer used)
# save("music_loop", music, 0.35)
print("sfx written:", sorted(os.listdir(OUT)))
