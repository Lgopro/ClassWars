"""Composes and synthesizes the game's music (original, medieval-fantasy style) as seamless OGG loops.

  peace.ogg          menus / class select / deck builder / lobby   D major, 76 bpm, harp + flute + pads
  battle.ogg         normal battle                                  D minor, 112 bpm, war drums, strings, horns
  battle_intense.ogg a bearer at 10 HP or less                      D minor, 138 bpm, heavier drums, choir, horns
  victory.ogg        victory fanfare (one-shot)
  defeat.ogg         defeat lament (one-shot)

Everything is generated from numbers here (no samples). Needs numpy, scipy and ffmpeg (libvorbis).
Usage: python3 tools/gen_music.py [--wav]   (writes assets/music/*.ogg)
"""
import os
import subprocess
import sys

import numpy as np
from scipy import signal

SR = 44100
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "assets", "music")
rng = np.random.default_rng(1234)


def mf(m):
    return 440.0 * 2 ** ((m - 69) / 12.0)


def t_arr(dur):
    return np.arange(int(dur * SR)) / SR


def env_adsr(n, a, d, s, r, total):
    """Envelope with attack a, decay d to level s, release r (seconds); total length n samples."""
    t = np.arange(n) / SR
    e = np.ones(n) * s
    e = np.where(t < a, t / max(a, 1e-4), e)
    dm = (t >= a) & (t < a + d)
    e = np.where(dm, 1 - (1 - s) * (t - a) / max(d, 1e-4), e)
    rs = total - r
    e = np.where(t > rs, e * np.clip((total - t) / max(r, 1e-4), 0, 1), e)
    return e


def lowpass(x, fc, order=2):
    sos = signal.butter(order, min(fc, SR * 0.45), "low", fs=SR, output="sos")
    return signal.sosfilt(sos, x)


def highpass(x, fc, order=2):
    sos = signal.butter(order, fc, "high", fs=SR, output="sos")
    return signal.sosfilt(sos, x)


def bandpass(x, lo, hi, order=2):
    sos = signal.butter(order, [lo, hi], "band", fs=SR, output="sos")
    return signal.sosfilt(sos, x)


def saw(f, t, phase=0.0):
    return 2 * ((f * t + phase) % 1.0) - 1


# ------------------------------------------------------------------ instruments (mono arrays)
def harp(m, dur, vel=1.0):
    f = mf(m)
    n = int((dur + 1.6) * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for k in range(1, 11):
        if f * k > 9000:
            break
        out += np.sin(2 * np.pi * f * k * t + rng.uniform(0, 6)) * np.exp(-t * (1.6 + k * 0.9)) / k ** 1.3
    out *= np.minimum(1, t / 0.003)
    return out * 0.5 * vel


def flute(m, dur, vel=1.0):
    f = mf(m)
    n = int((dur + 0.25) * SR)
    t = np.arange(n) / SR
    vib = 1 + 0.004 * np.sin(2 * np.pi * 5.0 * t) * np.clip((t - 0.25) / 0.4, 0, 1)
    ph = 2 * np.pi * np.cumsum(f * vib) / SR
    tone = np.sin(ph) + 0.22 * np.sin(2 * ph) + 0.07 * np.sin(3 * ph)
    breath = bandpass(rng.normal(0, 1, n), f * 0.8, min(f * 3, 15000)) * 0.05
    e = env_adsr(n, 0.07, 0.15, 0.85, 0.18, dur + 0.25)
    return (tone + breath) * e * 0.32 * vel


def pad(ms, dur, vel=1.0, bright=1800):
    n = int((dur + 1.2) * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for m in ms:
        f = mf(m)
        for det in (-0.08, 0.0, 0.08):
            out += saw(f * 2 ** (det / 12), t, rng.uniform(0, 1))
    out = lowpass(out, bright)
    e = env_adsr(n, 0.8, 0.5, 0.8, 1.2, dur + 1.2)
    return out * e * 0.045 * vel / max(1, len(ms) / 3)


def bass(m, dur, vel=1.0):
    f = mf(m)
    n = int((dur + 0.2) * SR)
    t = np.arange(n) / SR
    x = np.sin(2 * np.pi * f * t) + 0.25 * lowpass(saw(f, t), 400)
    e = env_adsr(n, 0.02, 0.3, 0.7, 0.2, dur + 0.2)
    return x * e * 0.35 * vel


def horn(m, dur, vel=1.0):
    f = mf(m)
    n = int((dur + 0.3) * SR)
    t = np.arange(n) / SR
    vib = 1 + 0.003 * np.sin(2 * np.pi * 4.6 * t) * np.clip((t - 0.3) / 0.5, 0, 1)
    ph = np.cumsum(f * vib) / SR
    x = sum(2 * (((ph * (1 + d)) + o) % 1.0) - 1 for d, o in ((0, 0), (0.003, 0.3), (-0.003, 0.6)))
    # brightness swells with the attack ("brassy" filter envelope), done in 3 chunks
    e = env_adsr(n, 0.12, 0.25, 0.8, 0.25, dur + 0.3)
    dark = lowpass(x, f * 2.2)
    bright = lowpass(x, f * 6)
    mixb = np.clip(e * 1.2, 0, 1)
    y = dark * (1 - mixb * 0.6) + bright * mixb * 0.6
    return y * e * 0.15 * vel


def strings_stac(m, dur, vel=1.0):
    f = mf(m)
    n = int((dur + 0.12) * SR)
    t = np.arange(n) / SR
    x = saw(f, t) + saw(f * 1.004, t, 0.4)
    x = lowpass(x, 2600)
    e = env_adsr(n, 0.008, 0.08, 0.45, 0.06, dur + 0.12)
    return x * e * 0.14 * vel


def choir(ms, dur, vel=1.0):
    n = int((dur + 1.0) * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for m in ms:
        f = mf(m)
        vib = 1 + 0.005 * np.sin(2 * np.pi * 5.2 * t + rng.uniform(0, 6))
        ph = np.cumsum(f * vib) / SR
        out += 2 * (ph % 1.0) - 1
    voc = bandpass(out, 650, 950) * 1.0 + bandpass(out, 1000, 1300) * 0.6 + bandpass(out, 2600, 3100) * 0.25
    e = env_adsr(n, 0.5, 0.4, 0.85, 0.9, dur + 1.0)
    return voc * e * 0.22 * vel / max(1, len(ms) / 3)


def bell(m, dur, vel=1.0):
    f = mf(m)
    n = int((dur + 2.5) * SR)
    t = np.arange(n) / SR
    x = (np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 3)
         + 0.25 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 6))
    return x * np.exp(-t * 1.4) * np.minimum(1, t / 0.002) * 0.12 * vel


def war_drum(vel=1.0, low=55):
    n = int(1.2 * SR)
    t = np.arange(n) / SR
    f = low + (low * 1.9) * np.exp(-t * 18)
    body = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 4.2)
    hit = lowpass(rng.normal(0, 1, n), 900) * np.exp(-t * 35) * 0.6
    return (body + hit) * 0.55 * vel


def snare(vel=1.0):
    n = int(0.35 * SR)
    t = np.arange(n) / SR
    nz = bandpass(rng.normal(0, 1, n), 1200, 7000) * np.exp(-t * 18)
    tone = np.sin(2 * np.pi * 190 * t) * np.exp(-t * 25)
    return (nz * 0.55 + tone * 0.4) * 0.5 * vel


def cymbal_swell(dur, vel=1.0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    nz = highpass(rng.normal(0, 1, n), 5000)
    e = (t / dur) ** 2.2
    return nz * e * 0.12 * vel


def crash(vel=1.0):
    n = int(2.5 * SR)
    t = np.arange(n) / SR
    return highpass(rng.normal(0, 1, n), 4000) * np.exp(-t * 1.8) * 0.14 * vel


# ------------------------------------------------------------------ mixing helpers
class Track:
    def __init__(self, seconds, tail=4.0):
        self.L = int(seconds * SR)
        self.buf = np.zeros((self.L + int(tail * SR), 2))

    def add(self, x, at_sec, pan=0.0, gain=1.0):
        s = int(at_sec * SR)
        e = min(s + len(x), len(self.buf))
        if s >= e:
            return
        l = np.cos((pan + 1) * np.pi / 4)
        r = np.sin((pan + 1) * np.pi / 4)
        self.buf[s:e, 0] += x[: e - s] * l * gain * 1.414
        self.buf[s:e, 1] += x[: e - s] * r * gain * 1.414

    def reverb(self, wet=0.25, length=2.4, damp=3000):
        n = int(length * SR)
        t = np.arange(n) / SR
        irs = []
        for ch in range(2):
            ir = rng.normal(0, 1, n) * np.exp(-t * 6.9 / length)
            ir = lowpass(ir, damp)
            ir[: int(0.015 * SR)] = 0
            irs.append(ir / np.sqrt(np.sum(ir ** 2)))
        out = np.zeros_like(self.buf)
        for ch in range(2):
            out[:, ch] = signal.fftconvolve(self.buf[:, ch], irs[ch])[: len(self.buf)]
        self.buf = self.buf * (1 - wet * 0.5) + out * wet

    def finish_loop(self):
        """Fold the tail back onto the start so the loop is seamless."""
        tail = self.buf[self.L:]
        main = self.buf[: self.L].copy()
        k = min(len(tail), self.L)
        main[:k] += tail[:k]
        return main

    def finish_oneshot(self):
        x = self.buf
        nz = np.where(np.abs(x).max(axis=1) > 1e-4)[0]
        end = (nz[-1] + 1) if len(nz) else len(x)
        x = x[:end]
        fade = int(0.3 * SR)
        x[-fade:] *= np.linspace(1, 0, fade)[:, None]
        return x


def master(x, peak_db=-1.5):
    x = x - x.mean(axis=0)
    p = np.abs(x).max()
    return x / p * 10 ** (peak_db / 20)


def save(name, x, wav=False):
    os.makedirs(OUT, exist_ok=True)
    pcm = (np.clip(x, -1, 1) * 32767).astype("<i2")
    tmp = os.path.join("/tmp", name + ".raw")
    pcm.tofile(tmp)
    dst = os.path.join(OUT, name + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "2", "-i", tmp,
                    "-c:a", "libvorbis", "-q:a", "4", dst], check=True)
    if wav:
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "2", "-i", tmp,
                        "/tmp/%s.wav" % name], check=True)
    os.remove(tmp)
    print("%-16s %5.1f s  %4d KB" % (name, len(x) / SR, os.path.getsize(dst) // 1024))


# ------------------------------------------------------------------ peace: D major, 76 bpm
D, E, Fs, G, A, B, Cs = 62, 64, 66, 67, 69, 71, 73   # D4..C#5


def chord_tones(root, minor):
    return [root, root + (3 if minor else 4), root + 7]


def compose_peace():
    bpm = 76
    beat = 60 / bpm
    bar = beat * 4
    prog = [("D", 50, False), ("Bm", 47, True), ("G", 43, False), ("A", 45, False),
            ("D", 50, False), ("Bm", 47, True), ("Em", 52, True), ("A", 45, False),
            ("G", 43, False), ("D/F#", 50, False), ("Em", 52, True), ("D", 50, False),
            ("G", 43, False), ("A", 45, False), ("D", 50, False), ("D", 50, False)]
    melody = [
        [(78, 2), (81, 1), (86, 1)], [(85, 1.5), (83, .5), (81, 2)], [(83, 1), (81, 1), (79, 1), (78, 1)], [(76, 3), (None, 1)],
        [(78, 1), (81, 1), (83, 1), (81, 1)], [(86, 2), (85, 1), (83, 1)], [(79, 1.5), (81, .5), (83, 1), (76, 1)], [(81, 4)],
        [(83, 2), (86, 2)], [(81, 2), (78, 2)], [(79, 1), (81, 1), (83, 1), (79, 1)], [(78, 3), (None, 1)],
        [(86, 1), (83, 1), (79, 1), (83, 1)], [(85, 1), (88, 1), (85, 1), (81, 1)], [(86, 4)], [(None, 4)]]
    passes = 2
    tr = Track(bar * 16 * passes)
    for ps in range(passes):
        for i, (name, root, minor) in enumerate(prog):
            t0 = (ps * 16 + i) * bar
            ct = chord_tones(root, minor)
            if name == "D/F#":
                bass_note = 42
            else:
                bass_note = root - 12 if root > 45 else root
            # pad
            tr.add(pad([c + 12 for c in ct], bar, 1.0, 1500), t0, 0.0)
            # bass: half notes
            tr.add(bass(bass_note, beat * 1.9, 0.42), t0, 0.0)
            tr.add(bass(bass_note + 7 if i % 2 else bass_note, beat * 1.9, 0.32), t0 + beat * 2, 0.0)
            # harp arpeggio in 8ths (rolls up and down)
            arp = [ct[0] + 12, ct[1] + 12, ct[2] + 12, ct[0] + 24, ct[1] + 24, ct[0] + 24, ct[2] + 12, ct[1] + 12]
            for k, m in enumerate(arp):
                v = 0.85 if k % 2 == 0 else 0.6
                tr.add(harp(m, beat / 2, v * (0.8 if ps == 0 else 1.0)), t0 + k * beat / 2, -0.35 + k * 0.08)
            # flute melody (first pass starts at bar 5 so the harp sets the scene)
            if ps == 0 and i < 4:
                continue
            tt = t0
            for m, b in melody[i]:
                if m is not None:
                    mm = m - 12 if ps == 0 else m
                    tr.add(flute(mm, b * beat * 0.95, 0.9), tt, 0.2)
                    if ps == 1 and b >= 2:
                        tr.add(bell(m, b * beat, 0.5), tt, -0.2)
                tt += b * beat
    tr.reverb(0.35, 3.0, 4500)
    return master(tr.finish_loop(), -3.0)


# ------------------------------------------------------------------ battle: D minor
def compose_battle(intense=False):
    bpm = 138 if intense else 112
    beat = 60 / bpm
    bar = beat * 4
    # (root midi for strings around D3, minor?)
    prog = [(50, True), (46, False), (48, False), (50, True), (50, True), (46, False), (43, True), (45, False)]
    if intense:
        prog = [(50, True), (46, False), (43, True), (45, False), (50, True), (48, False), (46, False), (45, False)]
    horn_line = [[(62, 2), (65, 2)], [(65, 2), (62, 2)], [(64, 2), (67, 2)], [(69, 4)],
                 [(74, 2), (72, 1), (70, 1)], [(69, 2), (65, 2)], [(67, 2), (70, 2)], [(69, 3), (73, 1)]]
    passes = 2
    nbars = 8 * passes * (2 if intense else 2)
    tr = Track(bar * nbars)
    for bi in range(nbars):
        root, minor = prog[bi % 8]
        ct = chord_tones(root, minor)
        t0 = bi * bar
        section = bi // 8  # 0..3
        # strings ostinato
        step = beat / (4 if intense else 2)
        pat = [ct[0], ct[0], ct[2], ct[0], ct[0] + 12, ct[0], ct[2], ct[1]]
        steps = int(round(bar / step))
        for k in range(steps):
            m = pat[k % len(pat)]
            acc = 1.0 if k % (4 if intense else 2) == 0 else 0.7
            tr.add(strings_stac(m, step * 0.8, acc), t0 + k * step, 0.3 if k % 2 else -0.3)
        # low bass pulse
        for k in range(8):
            tr.add(bass(root - 12, beat / 2 * 0.85, 0.6 if k % 2 == 0 else 0.4), t0 + k * beat / 2, 0.0)
        # drums
        if intense:
            for k in range(4):
                tr.add(war_drum(1.0, 50), t0 + k * beat, 0.0)
            tr.add(war_drum(0.7, 70), t0 + 1.5 * beat, -0.3)
            tr.add(war_drum(0.7, 70), t0 + 3.5 * beat, 0.3)
            for k in range(16):
                if k % 4 in (1, 3) or (bi % 4 == 3 and k >= 8):
                    tr.add(snare(0.55 if k % 2 else 0.8), t0 + k * beat / 4, 0.15)
        else:
            tr.add(war_drum(1.0, 52), t0, 0.0)
            tr.add(war_drum(0.8, 52), t0 + 1.5 * beat, 0.0)
            tr.add(war_drum(0.9, 60), t0 + 2 * beat, -0.2)
            for k in (1, 3):
                tr.add(snare(0.6), t0 + k * beat, 0.15)
            if bi % 4 == 3:
                for k in range(8):
                    tr.add(snare(0.35 + k * 0.06), t0 + 2 * beat + k * beat / 4, 0.15)
        if bi % 8 == 7:
            tr.add(cymbal_swell(bar), t0, 0.0)
        if bi % 8 == 0:
            tr.add(crash(0.9), t0, 0.0)
        # horns: melody from the 2nd section; doubled an octave down in the 3rd+
        if section >= 1 or intense:
            tt = t0
            for m, b in horn_line[bi % 8]:
                mm = m + (5 if intense and section >= 2 else 0)
                tr.add(horn(mm, b * beat * 0.97, 1.0), tt, -0.15)
                if section >= 2:
                    tr.add(horn(mm - 12, b * beat * 0.97, 0.8), tt, 0.15)
                tt += b * beat
        # choir pad in the intense track (and the last section of the normal one)
        if intense or section == 3:
            tr.add(choir([c + 12 for c in ct], bar, 0.9 if intense else 0.6), t0, 0.0)
        else:
            tr.add(pad([c + 12 for c in ct], bar, 0.6, 1100), t0, 0.0)
    tr.reverb(0.22, 2.2, 3500)
    return master(tr.finish_loop(), -1.5)


# ------------------------------------------------------------------ stingers
def compose_victory():
    beat = 60 / 100
    tr = Track(7, 4)
    for k in range(6):
        tr.add(snare(0.3 + k * 0.08), k * beat / 6, 0.1)
    notes = [(62, 1 / 3), (66, 1 / 3), (69, 1 / 3), (74, 1.5), (73, .5), (74, 3)]
    t = beat
    for m, b in notes:
        tr.add(horn(m, b * beat * 0.97, 1.0), t, -0.1)
        tr.add(horn(m - 12, b * beat * 0.97, 0.7), t, 0.1)
        t += b * beat
    tr.add(war_drum(1.0, 50), beat * 2, 0)
    tr.add(crash(1.0), beat * 2, 0)
    tr.add(pad([62, 66, 69, 74], beat * 4, 1.2, 2200), beat * 2, 0)
    for k, m in enumerate([74, 78, 81, 86]):
        tr.add(harp(m, 0.3, 0.8), beat * 2 + k * 0.09, -0.3 + k * 0.2)
    tr.reverb(0.3, 2.6, 4000)
    return master(tr.finish_oneshot(), -2.0)


def compose_defeat():
    beat = 60 / 64
    tr = Track(8, 4)
    tr.add(war_drum(0.9, 45), 0, 0)
    notes = [(69, 1), (65, 1), (62, 1), (61, 1), (62, 3)]
    t = 0.3
    for m, b in notes:
        tr.add(flute(m, b * beat * 0.95, 0.9), t, 0.15)
        t += b * beat
    tr.add(pad([50, 53, 57], beat * 4, 1.1, 1200), 0.2, 0)
    tr.add(pad([46, 50, 53], beat * 3, 1.0, 1000), 0.2 + beat * 2, 0)
    tr.add(bass(38, beat * 6, 0.8), 0.2, 0)
    tr.add(war_drum(0.6, 42), beat * 4 + 0.3, 0)
    tr.reverb(0.4, 3.0, 3000)
    return master(tr.finish_oneshot(), -3.0)


def main():
    wav = "--wav" in sys.argv
    save("peace", compose_peace(), wav)
    save("battle", compose_battle(False), wav)
    save("battle_intense", compose_battle(True), wav)
    save("victory", compose_victory(), wav)
    save("defeat", compose_defeat(), wav)


if __name__ == "__main__":
    main()
