#!/usr/bin/env python3
"""Synthesize every Loomfall SFX + music loop offline (numpy) -> OGG via ffmpeg.

Run from repo root:  python3 tools/gen_audio.py
"""
import os, subprocess, wave
import numpy as np

SR = 32000
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)


def t(d):
    return np.arange(int(SR * d)) / SR


def env(n, a=0.005, r=0.2, curve=4.0):
    x = np.arange(n) / SR
    e = np.minimum(1.0, x / max(a, 1e-4)) * np.exp(-curve * x / max(r, 1e-4))
    return e


def noise(d):
    return rng.uniform(-1, 1, int(SR * d))


def lowpass(x, cutoff):
    a = np.exp(-2 * np.pi * cutoff / SR)
    y = np.zeros_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc = (1 - a) * v + a * acc
        y[i] = acc
    return y


def highpass(x, cutoff):
    return x - lowpass(x, cutoff)


def bandnoise(d, lo, hi):
    return highpass(lowpass(noise(d), hi), lo)


def metal(d, freqs, decay=6.0):
    tt = t(d)
    s = sum(np.sin(2 * np.pi * f * tt + rng.uniform(0, 6)) * np.exp(-decay * tt * (1 + i * 0.3)) for i, f in enumerate(freqs))
    return s / len(freqs)


def reverb(x, amt=0.3, taps=((0.031, 0.5), (0.047, 0.4), (0.071, 0.3), (0.113, 0.22), (0.17, 0.15))):
    y = np.copy(x)
    pad = int(0.25 * SR)
    y = np.concatenate([y, np.zeros(pad)])
    for dly, g in taps:
        k = int(dly * SR)
        y[k:k + len(x)] += x * g * amt * 2
    return y


def norm(x, peak=0.85):
    m = np.max(np.abs(x)) + 1e-9
    return x / m * peak


def save(name, x, peak=0.85):
    x = norm(x, peak)
    wav = os.path.join(OUT, name + ".wav")
    with wave.open(wav, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())
    ogg = os.path.join(OUT, name + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "4", ogg], check=True)
    os.remove(wav)


def sfx():
    # sword swing whoosh
    d = 0.28
    w = bandnoise(d, 400, 3000) * np.sin(np.pi * np.linspace(0, 1, int(SR * d))) ** 2
    save("swing", w, 0.6)
    # heavy swing
    d = 0.4
    w = bandnoise(d, 150, 1500) * np.sin(np.pi * np.linspace(0, 1, int(SR * d))) ** 1.5
    save("swing_heavy", w, 0.7)
    # sword hit (flesh/armour): thump + clank
    d = 0.35
    x = lowpass(noise(d), 900) * env(int(SR * d), 0.001, 0.06) * 1.6 + metal(d, [820, 1370, 2150, 3100], 14) * 0.7
    save("hit", reverb(x, 0.2))
    # metal clash for blocks
    d = 0.6
    x = metal(d, [1250, 1874, 2640, 3490, 4720], 7) + bandnoise(d, 2000, 8000) * env(int(SR * d), 0.001, 0.02)
    save("block", reverb(x, 0.3))
    # parry: bright ring
    d = 1.0
    x = metal(d, [2093, 3136, 4186, 5274], 3.5) + bandnoise(d, 3000, 9000) * env(int(SR * d), 0.001, 0.015) * 0.6
    save("parry", reverb(x, 0.4))
    # bow twang
    d = 0.35
    tt = t(d)
    x = np.sin(2 * np.pi * (180 + 60 * np.exp(-30 * tt)) * tt) * np.exp(-9 * tt) + bandnoise(d, 800, 4000) * env(int(SR * d), 0.001, 0.03) * 0.5
    save("bow", x, 0.7)
    # arrow impact
    d = 0.2
    x = lowpass(noise(d), 1500) * env(int(SR * d), 0.0005, 0.03)
    save("arrow_hit", x, 0.6)
    # spell cast shimmer
    d = 0.9
    tt = t(d)
    x = sum(np.sin(2 * np.pi * f * tt * (1 + 0.2 * tt)) for f in (523, 659, 784, 1046)) * np.sin(np.pi * tt / d) ** 2
    x += bandnoise(d, 3000, 9000) * np.sin(np.pi * tt / d) * 0.4
    save("cast", reverb(x, 0.4), 0.6)
    # magic bolt impact
    d = 0.6
    tt = t(d)
    x = np.sin(2 * np.pi * (300 * np.exp(-6 * tt) + 60) * tt) * np.exp(-6 * tt) + lowpass(noise(d), 2500) * env(int(SR * d), 0.001, 0.08)
    save("magic_hit", reverb(x, 0.3), 0.8)
    # explosion
    d = 1.6
    tt = t(d)
    x = lowpass(noise(d), 600) * env(int(SR * d), 0.002, 0.5, 3.5) * 2 + np.sin(2 * np.pi * 50 * tt) * np.exp(-4 * tt)
    save("explosion", reverb(x, 0.3), 0.95)
    # death: falling armour clatter
    d = 0.7
    x = lowpass(noise(d), 500) * env(int(SR * d), 0.002, 0.1) + metal(d, [610, 940, 1410], 10) * 0.4
    x[int(0.18 * SR):] += (metal(d - 0.18, [700, 1150], 14) * 0.4)
    save("death", reverb(x, 0.2), 0.7)
    # monster roar
    d = 1.4
    tt = t(d)
    f0 = 90 + 40 * np.sin(2 * np.pi * 3 * tt)
    x = np.sign(np.sin(2 * np.pi * np.cumsum(f0) / SR)) * 0.5 + bandnoise(d, 100, 1200) * 0.8
    x = lowpass(x, 1100) * np.sin(np.pi * tt / d) ** 0.7
    save("roar", reverb(x, 0.4), 0.9)
    # chop wood
    d = 0.25
    x = lowpass(noise(d), 2000) * env(int(SR * d), 0.0005, 0.04) + np.sin(2 * np.pi * 220 * t(d)) * env(int(SR * d), 0.0005, 0.05)
    save("chop", x, 0.5)
    # pick on stone/gold
    d = 0.3
    x = metal(d, [1800, 2700, 4100], 20) + bandnoise(d, 1500, 6000) * env(int(SR * d), 0.0005, 0.01)
    save("pick", x, 0.45)
    # coin / resource drop
    d = 0.5
    x = metal(d, [2637, 3951], 9) + np.concatenate([np.zeros(int(0.07 * SR)), metal(d - 0.07, [3136, 4699], 9)])
    save("coins", x, 0.5)
    # building placed (stone thunk)
    d = 0.5
    tt = t(d)
    x = np.sin(2 * np.pi * 80 * tt) * np.exp(-10 * tt) + lowpass(noise(d), 400) * env(int(SR * d), 0.001, 0.08)
    save("build", x, 0.8)
    # construction complete: chime arpeggio
    notes = [523.25, 659.25, 783.99, 1046.5]
    x = np.zeros(int(SR * 1.4))
    for i, f in enumerate(notes):
        s = int(i * 0.09 * SR)
        n = len(x) - s
        tt = np.arange(n) / SR
        x[s:] += (np.sin(2 * np.pi * f * tt) + 0.3 * np.sin(2 * np.pi * f * 2 * tt)) * np.exp(-3 * tt)
    save("complete", reverb(x, 0.4), 0.6)
    # level up: rising glissando + sparkles
    d = 1.2
    tt = t(d)
    x = np.sin(2 * np.pi * (400 + 800 * tt) * tt) * np.sin(np.pi * tt / d) + metal(d, [2093, 2637, 3136, 4186], 3) * 0.5
    save("levelup", reverb(x, 0.4), 0.6)
    # UI click / hover
    d = 0.08
    x = metal(d, [1600, 2400], 60)
    save("click", x, 0.4)
    d = 0.05
    save("hover", metal(d, [3000], 90), 0.15)
    # error buzz
    d = 0.25
    tt = t(d)
    save("error", np.sign(np.sin(2 * np.pi * 140 * tt)) * env(int(SR * d), 0.005, 0.2, 2) * 0.3, 0.3)
    # possess: whoosh down + crystal bell
    d = 1.0
    tt = t(d)
    x = bandnoise(d, 200, 4000) * np.sin(np.pi * tt / d) ** 2 * 0.8 + np.sin(2 * np.pi * (1200 - 700 * tt) * tt) * np.exp(-2 * tt) * 0.4
    x += metal(d, [1568, 2349], 3) * (tt > 0.5) * 0.6
    save("possess", reverb(x, 0.4), 0.7)
    # release: whoosh up
    x = bandnoise(d, 300, 5000) * np.sin(np.pi * tt / d) ** 2 * 0.8 + np.sin(2 * np.pi * (500 + 700 * tt) * tt) * np.exp(-2 * tt) * 0.4
    save("release", reverb(x, 0.3), 0.6)
    # war horn (attack alert)
    d = 1.8
    tt = t(d)
    f = 146.8
    x = sum(np.sin(2 * np.pi * f * k * tt) / k ** 1.1 for k in range(1, 9)) * np.minimum(1, tt * 4) * np.exp(-0.8 * tt)
    save("horn", reverb(lowpass(x, 2500), 0.4), 0.8)
    # cage break (wood splinter + chains)
    d = 0.8
    x = lowpass(noise(d), 3000) * env(int(SR * d), 0.001, 0.1) + metal(d, [900, 1450, 2280], 6) * 0.5
    save("cage", reverb(x, 0.3), 0.8)
    # blessing (shrine)
    d = 2.0
    tt = t(d)
    x = sum(np.sin(2 * np.pi * f * tt) * np.exp(-1.5 * tt) for f in (392, 493.9, 587.3, 784)) + metal(d, [3136, 3951], 2) * 0.3
    save("bless", reverb(x, 0.5), 0.6)
    # jump / dodge
    d = 0.25
    save("dodge", bandnoise(d, 300, 2500) * np.sin(np.pi * np.linspace(0, 1, int(SR * d))), 0.5)
    # footstep
    d = 0.12
    save("step", lowpass(noise(d), 700) * env(int(SR * d), 0.001, 0.03), 0.3)


# ---------------- music ----------------
def pluck(f, d, bright=0.5):
    """Karplus-Strong koto-ish pluck."""
    n = int(SR * d)
    period = max(2, int(SR / f))
    buf = rng.uniform(-1, 1, period)
    out = np.zeros(n)
    decay = 0.996
    for i in range(n):
        v = buf[i % period]
        out[i] = v
        buf[i % period] = decay * (v * (1 - bright * 0.5) + buf[(i + 1) % period] * bright * 0.5 + v * 0.0)
    return out * np.exp(-1.2 * np.arange(n) / SR)


def pad(freqs, d):
    tt = t(d)
    s = np.zeros_like(tt)
    for f in freqs:
        for det in (-0.6, 0.0, 0.7):
            s += np.sin(2 * np.pi * (f + det) * tt + rng.uniform(0, 6)) + 0.25 * np.sin(2 * np.pi * 2 * (f + det) * tt)
    att = np.minimum(1, tt / 1.2) * np.minimum(1, (d - tt) / 1.2)
    return lowpass(s, 1800) * att / len(freqs)


def drum(d, f=60):
    tt = t(d)
    return np.sin(2 * np.pi * (f + 90 * np.exp(-25 * tt)) * tt) * np.exp(-9 * tt) + lowpass(noise(d), 300) * np.exp(-30 * tt) * 0.5


def music(name, bpm, prog, scale, mood="calm", bars=16):
    beat = 60 / bpm
    bar = beat * 4
    total = bar * bars
    N = int(SR * total)
    mix = np.zeros(N + SR * 3)
    # pads following progression (each chord lasts 2 bars)
    for i in range(bars // 2):
        chord = prog[i % len(prog)]
        p = pad([scale[c % len(scale)] * (2 ** (c // len(scale))) for c in chord], bar * 2 + 1.2)
        s = int(i * bar * 2 * SR)
        mix[s:s + len(p)] += p * 0.35
    # koto melody (pentatonic random walk, seeded)
    mrng = np.random.default_rng(42 if mood == "calm" else 99)
    idx = 7
    step = beat / 2
    for k in range(int(total / step)):
        if mrng.random() < (0.55 if mood == "calm" else 0.7):
            idx = int(np.clip(idx + mrng.choice([-2, -1, -1, 1, 1, 2, 3, -3]), 3, 12))
            f = scale[idx % len(scale)] * (2 ** (idx // len(scale))) * 2
            nlen = step * mrng.choice([1, 2, 2, 3])
            pl = pluck(f, min(nlen + 0.8, 2.0), 0.6)
            s = int(k * step * SR)
            mix[s:s + len(pl)] += pl * 0.32
    # bass + drums for battle
    if mood == "battle":
        for b in range(int(total / beat)):
            s = int(b * beat * SR)
            dr = drum(0.5, 55 if b % 2 == 0 else 80)
            mix[s:s + len(dr)] += dr * (0.9 if b % 4 == 0 else 0.55)
            if b % 2 == 1:
                tk = bandnoise(0.12, 2000, 8000) * np.exp(-40 * t(0.12))
                mix[s:s + len(tk)] += tk * 0.25
            chord = prog[(b // 8) % len(prog)]
            bf = scale[chord[0] % len(scale)] / 2
            tt = t(beat * 0.9)
            bs = (np.sin(2 * np.pi * bf * tt) + 0.4 * np.sign(np.sin(2 * np.pi * bf * tt))) * np.exp(-3 * tt)
            mix[s:s + len(bs)] += lowpass(bs, 600) * 0.4
    # wrap tail for seamless loop
    tail = mix[N:]
    mix = mix[:N]
    mix[:len(tail)] += tail
    mix = reverb(mix, 0.35)[:N]
    save(name, mix, 0.7)


if __name__ == "__main__":
    sfx()
    # D minor-pentatonic-ish (D F G A C) / in-scale (Japanese-flavoured) for menu
    insen = [293.66, 311.13, 392.0, 440.0, 523.25]
    yo = [293.66, 329.63, 392.0, 440.0, 493.88]
    music("music_menu", 72, [(0, 2, 4), (3, 5, 7), (1, 3, 5), (2, 4, 6)], yo, "calm", 16)
    music("music_battle", 112, [(0, 2, 4), (1, 3, 5), (3, 5, 7), (2, 4, 6)], insen, "battle", 16)
    print("audio written to", os.path.abspath(OUT))
