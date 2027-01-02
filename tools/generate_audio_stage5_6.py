import math
import os
import random
import struct
import wave

OUT = r"f:\Dimgames-Projetos\Plantas VS Aliens\godot\assets\audio"
SR = 22050


def save_wav(name: str, samples):
    path = os.path.join(OUT, name)
    with wave.open(path, "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        buf = bytearray()
        for s in samples:
            v = max(-1.0, min(1.0, s))
            buf.extend(struct.pack("<h", int(v * 32767)))
        wf.writeframes(bytes(buf))
    print("AUDIO_OK:", name)


def gen_bgm_stage5():
    # Epic Glacial Battle of Hoth march (16s) - crystalline chimes + heavy snow-walker bass march
    dur = 16.0
    n = int(SR * dur)
    out = [0.0] * n
    bass = [65.4, 65.4, 58.3, 65.4, 73.4, 65.4, 55.0, 61.7]  # C2 minor march
    chime = [523.3, 622.3, 784.0, 698.5, 622.3, 587.3, 523.3, 466.2]
    lp = 0.0
    for i in range(n):
        t = i / SR
        bi = int(t * 1.5) % len(bass)
        bf = bass[bi]
        bt = (t * 1.5) % 1.0
        march = math.exp(-bt * 4.5) * (math.sin(2 * math.pi * bf * t) * 0.65 + math.sin(4 * math.pi * bf * t) * 0.25)
        snare = math.exp(-((t * 3.0) % 1.0) * 22.0) * (random.random() * 2.0 - 1.0) * 0.14
        cf = chime[int(t * 2.0) % len(chime)]
        ct = (t * 2.0) % 1.0
        bell = math.exp(-ct * 4.8) * (math.sin(2 * math.pi * cf * t) * 0.22 + math.sin(6 * math.pi * cf * t) * 0.07)
        # Arctic wind pad
        lp = lp * 0.97 + (random.random() * 2.0 - 1.0) * 0.03
        wind = lp * 0.25 * (0.6 + 0.4 * math.sin(t * 0.9))
        fade = min(1.0, t / 0.3, (dur - t) / 0.3)
        out[i] = (march * 0.42 + snare + bell + wind) * fade * 0.74
    save_wav("bgm_stage5.wav", out)


def gen_bgm_stage6():
    # Grand Finale Dark Star Imperial Symphony (16s) - epic brass fifths + pulsing quantum synth
    dur = 16.0
    n = int(SR * dur)
    out = [0.0] * n
    roots = [55.0, 55.0, 49.0, 51.9, 55.0, 65.4, 61.7, 55.0]  # A1 imperial dark motif
    brass_mel = [220.0, 220.0, 220.0, 174.6, 261.6, 220.0, 174.6, 261.6, 220.0, 329.6, 329.6, 329.6, 349.2, 261.6, 207.7, 220.0]
    for i in range(n):
        t = i / SR
        rf = roots[int(t * 1.0) % len(roots)]
        bt = (t * 2.0) % 1.0
        sub = (math.sin(2 * math.pi * rf * t) * 0.50 + math.sin(3 * math.pi * rf * t) * 0.25 + math.sin(4 * math.pi * rf * t) * 0.15)
        kick = math.exp(-bt * 16.0) * math.sin(2 * math.pi * (92.0 - 52.0 * bt) * bt) * 0.45
        mf = brass_mel[int(t * 2.0) % len(brass_mel)]
        mt = (t * 2.0) % 1.0
        brass_env = min(1.0, mt / 0.06) * math.exp(-mt * 1.9)
        brass = brass_env * (math.sin(2 * math.pi * mf * t) * 0.26 + math.sin(4 * math.pi * mf * t) * 0.14 + math.sin(6 * math.pi * mf * t) * 0.07)
        arp = math.sin(2 * math.pi * (mf * 2.0) * t) * 0.06 * (0.5 + 0.5 * math.sin(t * 18.0))
        fade = min(1.0, t / 0.3, (dur - t) / 0.3)
        out[i] = (sub * 0.32 + kick * 0.38 + brass * 0.65 + arp) * fade * 0.78
    save_wav("bgm_stage6.wav", out)


def gen_sfx_blizzard():
    # Freezing arctic wind gust + crystal freeze chime (1.3s)
    dur = 1.3
    n = int(SR * dur)
    out = []
    lp = 0.0
    for i in range(n):
        t = i / SR
        env = math.sin(min(1.0, t / dur) * math.pi)
        lp = lp * 0.92 + (random.random() * 2.0 - 1.0) * 0.08
        crystal = math.sin(2 * math.pi * (1480.0 + 420.0 * t) * t) * math.exp(-t * 3.5) * 0.25
        out.append((lp * 1.6 + crystal) * env * 0.85)
    save_wav("sfx_blizzard.wav", out)


def gen_sfx_portal():
    # Sci-fi Quantum Portal warp whoosh (0.95s)
    dur = 0.95
    n = int(SR * dur)
    out = []
    for i in range(n):
        t = i / SR
        env = math.sin((t / dur) * math.pi)
        f = 190.0 + 520.0 * math.sin((t / dur) * math.pi)
        s = math.sin(2 * math.pi * f * t) * 0.45 + math.sin(2 * math.pi * f * 1.5 * t) * 0.30
        mod = 0.7 + 0.3 * math.sin(t * 55.0)
        out.append(s * mod * env * 0.82)
    save_wav("sfx_portal.wav", out)


if __name__ == "__main__":
    gen_bgm_stage5()
    gen_bgm_stage6()
    gen_sfx_blizzard()
    gen_sfx_portal()
