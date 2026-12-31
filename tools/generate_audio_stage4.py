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


def gen_bgm_stage4():
    # Intense volcanic forge cinematic loop (16s) - heavy dark brass bass + anvil hits + dramatic minor motif
    dur = 16.0
    n = int(SR * dur)
    out = [0.0] * n
    bass_notes = [55.0, 55.0, 65.4, 58.3, 55.0, 49.0, 65.4, 61.7]  # A1, C2, Bb1, G1 dramatic Phrygian!
    lead_notes = [220.0, 233.1, 293.7, 261.6, 233.1, 220.0, 196.0, 220.0]
    for i in range(n):
        t = i / SR
        beat = int(t * 2.0) % len(bass_notes)
        bf = bass_notes[beat]
        # Deep volcanic saw-like sub bass
        b_sig = (math.sin(2 * math.pi * bf * t) * 0.55 + math.sin(4 * math.pi * bf * t) * 0.25 + math.sin(6 * math.pi * bf * t) * 0.12)
        # Metallic forge anvil pulse on every beat
        bt = (t * 2.0) % 1.0
        anvil = math.exp(-bt * 16.0) * (math.sin(2 * math.pi * 520.0 * t) * 0.35 + math.sin(2 * math.pi * 1340.0 * t) * 0.22) if (int(t * 2.0) % 2 == 0) else 0.0
        # Kick drum thump
        kick = math.exp(-bt * 18.0) * math.sin(2 * math.pi * (95.0 - 55.0 * bt) * bt) * 0.45
        # Dramatic cinematic melody in second half
        lf = lead_notes[int(t * 1.0) % len(lead_notes)]
        lt = (t * 1.0) % 1.0
        lead_env = math.sin(min(1.0, lt / 0.15) * math.pi * 0.5) * math.exp(-lt * 1.6)
        lead = lead_env * (math.sin(2 * math.pi * lf * t) * 0.22 + math.sin(4 * math.pi * lf * t) * 0.09)
        # Subtle volcanic rumble
        rumble = (random.random() * 2.0 - 1.0) * 0.03 * (0.6 + 0.4 * math.sin(t * 1.7))
        fade = min(1.0, t / 0.25, (dur - t) / 0.25)
        out[i] = (b_sig * 0.30 + anvil * 0.24 + kick * 0.35 + lead * 0.38 + rumble) * fade * 0.72
    save_wav("bgm_stage4.wav", out)


def gen_sfx_plant_food():
    # Rising cosmic energy chord + sparkling power surge (1.1s)
    dur = 1.1
    n = int(SR * dur)
    out = []
    freqs = [330.0, 440.0, 554.4, 659.3, 880.0]
    for i in range(n):
        t = i / SR
        env = min(1.0, t / 0.06) * math.exp(-max(0.0, t - 0.35) * 3.8)
        sweep = 1.0 + 0.45 * (t / dur)
        s = sum(math.sin(2 * math.pi * f * sweep * t) for f in freqs) / len(freqs)
        shimmer = math.sin(2 * math.pi * 1760.0 * t) * 0.18 * (0.5 + 0.5 * math.sin(t * 48.0))
        out.append((s * 0.75 + shimmer) * env * 0.85)
    save_wav("sfx_plant_food.wav", out)


def gen_sfx_lava_rumble():
    # Deep volcanic eruption / meteor whoosh (1.4s)
    dur = 1.4
    n = int(SR * dur)
    out = []
    lp = 0.0
    for i in range(n):
        t = i / SR
        env = min(1.0, t / 0.12) * math.exp(-t * 1.9)
        noise = random.random() * 2.0 - 1.0
        lp = lp * 0.90 + noise * 0.10
        sub = math.sin(2 * math.pi * (68.0 - 26.0 * (t / dur)) * t) * 0.55
        out.append((lp * 1.8 + sub) * env * 0.85)
    save_wav("sfx_lava_rumble.wav", out)


def gen_sfx_coin():
    # Crisp galactic credit chime (0.38s)
    dur = 0.38
    n = int(SR * dur)
    out = []
    for i in range(n):
        t = i / SR
        f = 1046.5 if t < 0.10 else 1568.0
        env = math.exp(-t * 9.5)
        s = math.sin(2 * math.pi * f * t) * 0.65 + math.sin(4 * math.pi * f * t) * 0.25
        out.append(s * env * 0.82)
    save_wav("sfx_coin.wav", out)


def gen_sfx_boss_siren():
    # Dramatic Sci-Fi Star Wars Boss Alarm Horn (1.8s)
    dur = 1.8
    n = int(SR * dur)
    out = []
    for i in range(n):
        t = i / SR
        pulse = 0.65 + 0.35 * math.sin(2 * math.pi * 2.2 * t)
        env = min(1.0, t / 0.15) * min(1.0, (dur - t) / 0.35)
        f = 165.0 + 38.0 * math.sin(2 * math.pi * 2.2 * t)
        s = math.sin(2 * math.pi * f * t) * 0.55 + math.sin(3 * math.pi * f * t) * 0.28 + math.sin(5 * math.pi * f * t) * 0.14
        out.append(s * pulse * env * 0.78)
    save_wav("sfx_boss_siren.wav", out)


if __name__ == "__main__":
    gen_bgm_stage4()
    gen_sfx_plant_food()
    gen_sfx_lava_rumble()
    gen_sfx_coin()
    gen_sfx_boss_siren()
