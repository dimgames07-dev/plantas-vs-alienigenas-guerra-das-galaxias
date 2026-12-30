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


# 1. Stage 2 BGM — High-energy Orbital Storm Combat (132 BPM)
dur = 14.545
n = int(SR * dur)
l = [0.0] * n
r = [0.0] * n
step = dur / 64.0
bass = [40, 40, 43, 40, 45, 43, 47, 45] * 8
lead = [64, 67, 71, 74, 71, 67, 64, 69, 62, 66, 69, 74, 71, 69, 67, 66] * 4
for s in range(64):
    i0 = int(s * step * SR)
    bf, lf = nf(bass[s]), nf(lead[s])
    for k in range(int(step * SR)):
        if i0 + k >= n:
            break
        t = k / SR
        be = math.exp(-t * 9.0) * min(1.0, t / 0.006)
        bv = (0.6 * math.sin(2 * math.pi * bf * t) + 0.4 * math.sin(4 * math.pi * bf * t)) * be * 0.42
        le = math.exp(-t * 10.0) * min(1.0, t / 0.004)
        lv = (0.65 * math.sin(2 * math.pi * lf * t) + 0.35 * math.sin(3 * math.pi * lf * t)) * le * 0.24
        l[i0 + k] += bv + lv * (0.75 if s % 2 == 0 else 1.25)
        r[i0 + k] += bv + lv * (1.25 if s % 2 == 0 else 0.75)
    if s % 4 == 0:
        for k in range(int(0.13 * SR)):
            if i0 + k >= n:
                break
            t = k / SR
            kv = math.sin(2 * math.pi * (125 * math.exp(-t * 26) + 40) * t) * math.exp(-t * 15) * 0.38
            l[i0 + k] += kv
            r[i0 + k] += kv
save_wav(os.path.join(OUT_DIR, "bgm_stage2.wav"), l, r)

# 2. Evolve level-up sci-fi arpeggio chime
n = int(SR * 0.65)
s = [0.0] * n
for idx, midi in enumerate([64, 68, 71, 76]):
    i0 = int(idx * 0.10 * SR)
    f = nf(midi)
    for k in range(int(0.35 * SR)):
        if i0 + k >= n:
            break
        t = k / SR
        s[i0 + k] += (math.sin(2 * math.pi * f * t) + 0.4 * math.sin(4 * math.pi * f * t)) * math.exp(-t * 7.5) * 0.5
save_wav(os.path.join(OUT_DIR, "sfx_evolve.wav"), s)

# 3. Helicopter rotor thump swoosh
n = int(SR * 1.1)
rng = random.Random(55)
s = []
lp = 0.0
for i in range(n):
    t = i / SR
    chop = 0.5 + 0.5 * math.sin(2 * math.pi * 14.0 * t)
    w = rng.random() * 2 - 1
    lp = lp * 0.82 + w * 0.18
    env = math.sin(math.pi * t / 1.1)
    s.append((lp * 0.7 + math.sin(2 * math.pi * 68 * t) * 0.3) * chop * env * 0.7)
save_wav(os.path.join(OUT_DIR, "sfx_heli_rotor.wav"), s)

# 4. Hadouken Comet striking enemy spaceship & fiery crash
n = int(SR * 1.55)
rng = random.Random(909)
s = []
lp = 0.0
for i in range(n):
    t = i / SR
    w = rng.random() * 2 - 1
    lp = lp * 0.88 + w * 0.12
    # Rising blue energy whoosh (0..0.35s) -> huge explosion & metallic crash (0.35..1.55s)
    if t < 0.35:
        f = 320 + 1400 * (t / 0.35)
        v = (math.sin(2 * math.pi * f * t) * 0.55 + lp * 0.35) * (t / 0.35)
    else:
        dt = t - 0.35
        boom = math.sin(2 * math.pi * (110 * math.exp(-dt * 5.0) + 30) * dt) * math.exp(-dt * 2.4)
        crackle = lp * math.exp(-dt * 1.9) * 0.9
        v = boom * 0.75 + crackle * 0.75
    s.append(v)
save_wav(os.path.join(OUT_DIR, "sfx_ship_crash.wav"), s)
print("STAGE2_AUDIO_DONE")
