import math
import os
import random
import struct
import wave

OUT_DIR = r"f:\Dimgames-Projetos\Plantas VS Aliens\godot\assets\audio"
SR = 44100


def save_wav(path, l, r=None):
    if r is None:
        r = l
    n = min(len(l), len(r))
    peak = max(0.001, max(max(abs(x) for x in l), max(abs(x) for x in r)))
    sc = min(1.0, 0.88 / peak)
    buf = bytearray(n * 4)
    for i in range(n):
        vl = max(-32767, min(32767, int(l[i] * sc * 32767)))
        vr = max(-32767, min(32767, int(r[i] * sc * 32767)))
        struct.pack_into("<hh", buf, i * 4, vl, vr)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(buf)
    print("Audio:", os.path.basename(path))


def nf(m):
    return 440.0 * (2.0 ** ((m - 69) / 12.0))


# 1. Cinematic Vine Growing & Neon Bloom sound (6.0s synced to 25-frame slow vine!)
dur = 6.0
n = int(SR * dur)
l = [0.0] * n
r = [0.0] * n
rng = random.Random(303)
lp = 0.0
for i in range(n):
    t = i / SR
    w = rng.random() * 2 - 1
    lp = lp * 0.90 + w * 0.10
    # Sand crackle & woody creak during 0..4.4s
    crackle = lp * (0.45 * math.exp(-((t - 0.5) ** 2) / 0.35) + 0.28 * (1.0 - min(1.0, t / 4.8)))
    # Rising organic harp/chime shimmer as letters bloom into neon green (3.8..6.0s)
    bloom = 0.0
    if t > 3.6:
        dt = t - 3.6
        env = min(1.0, dt / 0.6) * math.exp(-max(0.0, dt - 1.1) * 1.4)
        bloom = (
            0.35 * math.sin(2 * math.pi * nf(64) * t)
            + 0.30 * math.sin(2 * math.pi * nf(71) * t)
            + 0.25 * math.sin(2 * math.pi * nf(76) * t)
            + 0.20 * math.sin(2 * math.pi * nf(83) * t)
        ) * env * 0.65
    l[i] = crackle + bloom * 0.95
    r[i] = crackle + bloom * 1.05
save_wav(os.path.join(OUT_DIR, "sfx_vine_grow.wav"), l, r)

# 2. Mega Hadouken Special activation roar + electric discharge
n = int(SR * 1.35)
rng = random.Random(777)
s = []
lp = 0.0
for i in range(n):
    t = i / SR
    lp = lp * 0.85 + (rng.random() * 2 - 1) * 0.15
    f = 220 + 1650 * min(1.0, t / 0.45) * math.exp(-max(0.0, t - 0.45) * 2.2)
    beam = (0.6 * math.sin(2 * math.pi * f * t) + 0.4 * math.sin(2 * math.pi * f * 1.5 * t)) * math.exp(-t * 1.6)
    s.append((beam * 0.7 + lp * 0.55) * min(1.0, t / 0.04))
save_wav(os.path.join(OUT_DIR, "sfx_mega_hadouken.wav"), s)

# 3. Water splash SFX
n = int(SR * 0.42)
rng = random.Random(88)
s = []
lp = 0.0
for i in range(n):
    t = i / SR
    lp = lp * 0.76 + (rng.random() * 2 - 1) * 0.24
    bubble = math.sin(2 * math.pi * (340 + 520 * t) * t) * 0.28
    s.append((lp * 0.85 + bubble) * math.exp(-t * 7.5))
save_wav(os.path.join(OUT_DIR, "sfx_water_splash.wav"), s)

# 4. Stage 3 BGM — Aquatic Bioluminescent Space-Opera Groove (126 BPM)
dur = 15.238
n = int(SR * dur)
l = [0.0] * n
r = [0.0] * n
step = dur / 64.0
bass = [43, 43, 46, 43, 48, 46, 50, 48] * 8
mel = [74, 77, 81, 77, 74, 79, 82, 79, 72, 75, 79, 75, 74, 77, 81, 86] * 4
for s_i in range(64):
    i0 = int(s_i * step * SR)
    bf, mf = nf(bass[s_i]), nf(mel[s_i])
    for k in range(int(step * SR)):
        if i0 + k >= n: break
        t = k / SR
        be = math.exp(-t * 8.0) * min(1.0, t / 0.008)
        bv = (0.7 * math.sin(2 * math.pi * bf * t) + 0.3 * math.sin(4 * math.pi * bf * t)) * be * 0.38
        me = math.exp(-t * 7.0) * min(1.0, t / 0.006)
        mv = (0.6 * math.sin(2 * math.pi * mf * t) + 0.3 * math.sin(3 * math.pi * mf * t)) * me * 0.22
        l[i0 + k] += bv + mv * (0.8 if s_i % 2 == 0 else 1.2)
        r[i0 + k] += bv + mv * (1.2 if s_i % 2 == 0 else 0.8)
    if s_i % 4 == 0:
        for k in range(int(0.13 * SR)):
            if i0 + k >= n: break
            t = k / SR
            kv = math.sin(2 * math.pi * (110 * math.exp(-t * 25) + 42) * t) * math.exp(-t * 14) * 0.34
            l[i0 + k] += kv
            r[i0 + k] += kv
save_wav(os.path.join(OUT_DIR, "bgm_stage3.wav"), l, r)
print("STAGE3_AUDIO_READY")
