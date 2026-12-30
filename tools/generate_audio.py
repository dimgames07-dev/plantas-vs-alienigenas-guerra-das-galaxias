import math
import os
import random
import struct
import wave

OUT_DIR = r"f:\Dimgames-Projetos\Plantas VS Aliens\godot\assets\audio"
os.makedirs(OUT_DIR, exist_ok=True)
SR = 44100


def save_wav(path: str, samples_l, samples_r=None):
    if samples_r is None:
        samples_r = samples_l
    n = min(len(samples_l), len(samples_r))
    # Normalize softly
    peak = 0.001
    for i in range(n):
        a = abs(samples_l[i])
        b = abs(samples_r[i])
        if a > peak:
            peak = a
        if b > peak:
            peak = b
    scale = min(1.0, 0.88 / peak)
    buf = bytearray(n * 4)
    for i in range(n):
        vl = max(-32767, min(32767, int(samples_l[i] * scale * 32767)))
        vr = max(-32767, min(32767, int(samples_r[i] * scale * 32767)))
        struct.pack_into("<hh", buf, i * 4, vl, vr)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(buf)
    print("Audio:", os.path.basename(path))


def note_freq(midi: int) -> float:
    return 440.0 * (2.0 ** ((midi - 69) / 12.0))


def brass_wave(phase: float) -> float:
    # Rich saw-brass harmonic stack
    return (
        0.55 * math.sin(phase)
        + 0.28 * math.sin(2 * phase)
        + 0.16 * math.sin(3 * phase)
        + 0.09 * math.sin(4 * phase)
        + 0.05 * math.sin(5 * phase)
    )


def pad_wave(phase: float) -> float:
    return 0.65 * math.sin(phase) + 0.25 * math.sin(2 * phase + 0.4) + 0.10 * math.sin(3 * phase)


def make_bgm_title():
    dur = 16.0
    n = int(SR * dur)
    l = [0.0] * n
    r = [0.0] * n
    # Heroic Space Opera progression (D minor -> Bb -> C -> A7 -> D minor)
    chords = [
        (0.0, 4.0, [50, 57, 62, 65]),
        (4.0, 8.0, [46, 53, 58, 62]),
        (8.0, 12.0, [48, 55, 60, 64]),
        (12.0, 16.0, [45, 52, 57, 61]),
    ]
    melody = [
        (0.5, 1.5, 69), (2.0, 0.5, 72), (2.5, 1.5, 74),
        (4.5, 1.5, 70), (6.0, 0.5, 69), (6.5, 1.5, 67),
        (8.5, 1.5, 72), (10.0, 0.5, 74), (10.5, 1.5, 76),
        (12.5, 1.5, 73), (14.0, 2.0, 69),
    ]
    for start, end, notes in chords:
        i0, i1 = int(start * SR), int(end * SR)
        freqs = [note_freq(m) for m in notes]
        for i in range(i0, min(i1, n)):
            t = (i - i0) / SR
            env = min(1.0, t / 0.35) * min(1.0, (end - start - t) / 0.35)
            v_l = 0.0
            v_r = 0.0
            for idx, f in enumerate(freqs):
                p1 = 2 * math.pi * f * t
                p2 = 2 * math.pi * (f * 1.003) * t
                v_l += pad_wave(p1) * (0.28 if idx == 0 else 0.16)
                v_r += pad_wave(p2) * (0.28 if idx == 0 else 0.16)
            l[i] += v_l * env * 0.48
            r[i] += v_r * env * 0.48

    for start, length, midi in melody:
        i0 = int(start * SR)
        i1 = int((start + length) * SR)
        f = note_freq(midi)
        for i in range(i0, min(i1, n)):
            t = (i - i0) / SR
            env = min(1.0, t / 0.08) * min(1.0, max(0.0, (length - t) / 0.18))
            vib = 1.0 + 0.004 * math.sin(2 * math.pi * 5.2 * t)
            v = brass_wave(2 * math.pi * f * vib * t) * env * 0.34
            l[i] += v * 0.95
            r[i] += v * 1.05

    # Soft epic timpani pulse every 1.0s
    for beat in range(16):
        i0 = int(beat * SR)
        accent = 1.0 if beat % 4 == 0 else 0.52
        for k in range(int(0.32 * SR)):
            if i0 + k >= n:
                break
            t = k / SR
            f = 72.0 * math.exp(-t * 4.5) + 46.0
            v = math.sin(2 * math.pi * f * t) * math.exp(-t * 9.0) * 0.36 * accent
            l[i0 + k] += v
            r[i0 + k] += v
    save_wav(os.path.join(OUT_DIR, "bgm_title.wav"), l, r)


def make_bgm_stage1():
    # Tactical groovy PvZ-meets-Space-Opera loop (120 BPM, 16 bars = 16.0s)
    dur = 16.0
    n = int(SR * dur)
    l = [0.0] * n
    r = [0.0] * n
    step_dur = 0.25  # 16th/8th feel at 120 BPM (64 steps)
    bass_seq = [45, 45, 48, 45, 50, 45, 52, 50] * 8
    arp_seq = [69, 72, 76, 72, 69, 74, 77, 74, 67, 71, 74, 71, 69, 72, 76, 79] * 4
    for s in range(64):
        i0 = int(s * step_dur * SR)
        # Plucky synth-bass
        bf = note_freq(bass_seq[s])
        af = note_freq(arp_seq[s])
        for k in range(int(step_dur * SR)):
            if i0 + k >= n:
                break
            t = k / SR
            b_env = math.exp(-t * 8.5) * min(1.0, t / 0.008)
            bv = (0.65 * math.sin(2 * math.pi * bf * t) + 0.35 * math.sin(4 * math.pi * bf * t)) * b_env * 0.38
            a_env = math.exp(-t * 11.0) * min(1.0, t / 0.005)
            av = (0.7 * math.sin(2 * math.pi * af * t) + 0.3 * math.sin(6 * math.pi * af * t)) * a_env * 0.20
            pan = 0.8 if (s % 2 == 0) else 1.2
            l[i0 + k] += bv + av * pan
            r[i0 + k] += bv + av * (2.0 - pan)
        # Light percussive kick on even beats, hi-hat on odd
        if s % 4 == 0:
            for k in range(int(0.14 * SR)):
                if i0 + k >= n:
                    break
                t = k / SR
                kf = 115.0 * math.exp(-t * 28.0) + 42.0
                kv = math.sin(2 * math.pi * kf * t) * math.exp(-t * 16.0) * 0.34
                l[i0 + k] += kv
                r[i0 + k] += kv
        elif s % 4 == 2:
            rng = random.Random(s + 99)
            for k in range(int(0.055 * SR)):
                if i0 + k >= n:
                    break
                t = k / SR
                hv = (rng.random() * 2 - 1) * math.exp(-t * 48.0) * 0.14
                l[i0 + k] += hv
                r[i0 + k] += hv
    save_wav(os.path.join(OUT_DIR, "bgm_stage1.wav"), l, r)


def make_bgm_boss():
    # Dramatic Imperial Final Wave March (8.0s tight loop)
    dur = 8.0
    n = int(SR * dur)
    l = [0.0] * n
    r = [0.0] * n
    # Heavy marching pattern (original dark space-opera motif)
    hits = [
        (0.0, 0.45, 43), (0.5, 0.45, 43), (1.0, 0.45, 43), (1.5, 0.35, 39), (1.875, 0.12, 46),
        (2.0, 0.45, 43), (2.5, 0.35, 39), (2.875, 0.12, 46), (3.0, 0.9, 43),
        (4.0, 0.45, 50), (4.5, 0.45, 50), (5.0, 0.45, 50), (5.5, 0.35, 51), (5.875, 0.12, 46),
        (6.0, 0.45, 42), (6.5, 0.35, 39), (6.875, 0.12, 46), (7.0, 0.9, 43),
    ]
    for st, ln, midi in hits:
        i0 = int(st * SR)
        i1 = int((st + ln) * SR)
        f = note_freq(midi)
        f2 = note_freq(midi + 12)
        for i in range(i0, min(i1, n)):
            t = (i - i0) / SR
            env = min(1.0, t / 0.03) * min(1.0, max(0.0, (ln - t) / 0.06))
            v = (0.58 * brass_wave(2 * math.pi * f * t) + 0.34 * brass_wave(2 * math.pi * f2 * t)) * env * 0.45
            l[i] += v
            r[i] += v
    for b in range(16):
        i0 = int(b * 0.5 * SR)
        rng = random.Random(b + 7)
        for k in range(int(0.18 * SR)):
            if i0 + k >= n:
                break
            t = k / SR
            drum = math.sin(2 * math.pi * (80 * math.exp(-t * 14) + 38) * t) * math.exp(-t * 13) * 0.42
            snare = (rng.random() * 2 - 1) * math.exp(-t * 28) * (0.20 if b % 2 == 1 else 0.06)
            l[i0 + k] += drum + snare
            r[i0 + k] += drum + snare
    save_wav(os.path.join(OUT_DIR, "bgm_boss.wav"), l, r)


def make_sfx():
    # 1. Plant placed (organic thump + sci-fi bloom)
    n = int(SR * 0.24)
    s = []
    for i in range(n):
        t = i / SR
        thump = math.sin(2 * math.pi * (140 * math.exp(-t * 18) + 55) * t) * math.exp(-t * 16) * 0.6
        chime = math.sin(2 * math.pi * (420 + 280 * t) * t) * math.exp(-t * 14) * 0.3
        s.append(thump + chime)
    save_wav(os.path.join(OUT_DIR, "sfx_plant.wav"), s)

    # 2. Sun collect (sparkling crystalline galactic chime)
    n = int(SR * 0.38)
    s = []
    for i in range(n):
        t = i / SR
        f1 = 880 if t < 0.09 else 1320
        v = (math.sin(2 * math.pi * f1 * t) + 0.4 * math.sin(4 * math.pi * f1 * t)) * math.exp(-t * 8.5) * 0.6
        s.append(v)
    save_wav(os.path.join(OUT_DIR, "sfx_sun_collect.wav"), s)

    # 3. Bio-plasma pea shot (classic sci-fi pew)
    n = int(SR * 0.16)
    s = []
    for i in range(n):
        t = i / SR
        f = 920 * math.exp(-t * 18) + 190
        v = math.sin(2 * math.pi * f * t) * math.exp(-t * 20) * 0.7
        s.append(v)
    save_wav(os.path.join(OUT_DIR, "sfx_pea_shot.wav"), s)

    # 4. Ice crystal shot
    n = int(SR * 0.20)
    s = []
    for i in range(n):
        t = i / SR
        f = 1550 * math.exp(-t * 10) + 640
        v = (math.sin(2 * math.pi * f * t) + 0.45 * math.sin(2 * math.pi * (f * 1.5) * t)) * math.exp(-t * 16) * 0.6
        s.append(v)
    save_wav(os.path.join(OUT_DIR, "sfx_ice_shot.wav"), s)

    # 5. Heavy plasma cannon shot
    n = int(SR * 0.24)
    s = []
    for i in range(n):
        t = i / SR
        f = 420 * math.exp(-t * 14) + 85
        v = (math.sin(2 * math.pi * f * t) + 0.35 * math.sin(3 * math.pi * f * t)) * math.exp(-t * 11) * 0.8
        s.append(v)
    save_wav(os.path.join(OUT_DIR, "sfx_cannon_shot.wav"), s)

    # 6. Hit alien armor
    n = int(SR * 0.11)
    rng = random.Random(42)
    s = []
    for i in range(n):
        t = i / SR
        v = (math.sin(2 * math.pi * 240 * t) * 0.5 + (rng.random() * 2 - 1) * 0.5) * math.exp(-t * 34)
        s.append(v)
    save_wav(os.path.join(OUT_DIR, "sfx_hit.wav"), s)

    # 7. Ice hit / freeze crackle
    n = int(SR * 0.18)
    rng = random.Random(77)
    s = []
    for i in range(n):
        t = i / SR
        v = (math.sin(2 * math.pi * 2100 * t) * 0.4 + (rng.random() * 2 - 1) * 0.45) * math.exp(-t * 20)
        s.append(v)
    save_wav(os.path.join(OUT_DIR, "sfx_ice_hit.wav"), s)

    # 8. Chomper devour
    n = int(SR * 0.34)
    rng = random.Random(101)
    s = []
    for i in range(n):
        t = i / SR
        snap = math.sin(2 * math.pi * (280 * math.exp(-t * 22) + 70) * t) * math.exp(-t * 10)
        crunch = (rng.random() * 2 - 1) * math.exp(-((t - 0.10) ** 2) / 0.002) * 0.7
        s.append(snap * 0.6 + crunch * 0.5)
    save_wav(os.path.join(OUT_DIR, "sfx_chomp.wav"), s)

    # 9. Supernova Cherry Explosion
    n = int(SR * 0.85)
    rng = random.Random(2026)
    s = []
    lp = 0.0
    for i in range(n):
        t = i / SR
        white = rng.random() * 2 - 1
        lp = lp * 0.86 + white * 0.14
        boom = math.sin(2 * math.pi * (95 * math.exp(-t * 6) + 32) * t) * math.exp(-t * 3.8)
        s.append((boom * 0.7 + lp * 0.8) * math.exp(-t * 2.6))
    save_wav(os.path.join(OUT_DIR, "sfx_explosion.wav"), s)

    # 10. Hover-Mower sweep
    n = int(SR * 0.90)
    s = []
    for i in range(n):
        t = i / SR
        f = 180 + 380 * t
        v = (0.5 * math.sin(2 * math.pi * f * t) + 0.3 * math.sin(2 * math.pi * f * 2.02 * t)) * math.sin(math.pi * t / 0.9) * 0.7
        s.append(v)
    save_wav(os.path.join(OUT_DIR, "sfx_mower.wav"), s)

    # 11. Wave horn (epic sci-fi brass horn)
    n = int(SR * 1.15)
    s = []
    for i in range(n):
        t = i / SR
        env = min(1.0, t / 0.15) * math.exp(-max(0.0, t - 0.55) * 3.2)
        v = (brass_wave(2 * math.pi * 116.54 * t) + 0.5 * brass_wave(2 * math.pi * 174.61 * t)) * env * 0.6
        s.append(v)
    save_wav(os.path.join(OUT_DIR, "sfx_wave_horn.wav"), s)

    # 12. Victory fanfare
    n = int(SR * 2.2)
    s = [0.0] * n
    fanfare = [(0.0, 0.25, 62), (0.25, 0.25, 69), (0.50, 0.25, 74), (0.75, 1.35, 78)]
    for st, ln, midi in fanfare:
        i0, i1 = int(st * SR), int((st + ln) * SR)
        f = note_freq(midi)
        for i in range(i0, min(i1, n)):
            t = (i - i0) / SR
            env = min(1.0, t / 0.03) * min(1.0, max(0.0, (ln - t) / 0.18))
            s[i] += brass_wave(2 * math.pi * f * t) * env * 0.5
    save_wav(os.path.join(OUT_DIR, "sfx_victory.wav"), s)

    # 13. Defeat dramatic alarm
    n = int(SR * 1.5)
    s = [0.0] * n
    notes = [(0.0, 0.45, 55), (0.48, 0.45, 51), (0.96, 0.52, 48)]
    for st, ln, midi in notes:
        i0, i1 = int(st * SR), int((st + ln) * SR)
        f = note_freq(midi)
        for i in range(i0, min(i1, n)):
            t = (i - i0) / SR
            env = min(1.0, t / 0.04) * min(1.0, max(0.0, (ln - t) / 0.12))
            s[i] += brass_wave(2 * math.pi * f * t) * env * 0.55
    save_wav(os.path.join(OUT_DIR, "sfx_defeat.wav"), s)

    # 14. UI click
    n = int(SR * 0.07)
    s = [math.sin(2 * math.pi * (900 + 600 * (i / SR)) * (i / SR)) * math.exp(-(i / SR) * 55) * 0.5 for i in range(n)]
    save_wav(os.path.join(OUT_DIR, "sfx_ui_click.wav"), s)


if __name__ == "__main__":
    make_bgm_title()
    make_bgm_stage1()
    make_bgm_boss()
    make_sfx()
    print("All audio generated successfully.")
