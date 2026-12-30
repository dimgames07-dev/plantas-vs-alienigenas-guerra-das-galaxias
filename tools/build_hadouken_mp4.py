import os
import subprocess

FFMPEG = r"F:\AI-Studio\bin\ffmpeg.exe"
INTRO_DIR = r"f:\Dimgames-Projetos\Plantas VS Aliens\godot\assets\intro"
AUDIO_DIR = r"f:\Dimgames-Projetos\Plantas VS Aliens\godot\assets\audio"
OUT_MP4 = r"f:\Dimgames-Projetos\Plantas VS Aliens\Plantas-vs-Alienigenas-Origem-Super-Girassol-1080p.mp4"

a1 = os.path.join(INTRO_DIR, "pre_act1.png")
a2 = os.path.join(INTRO_DIR, "pre_act2.png")
a3 = os.path.join(INTRO_DIR, "pre_act3.png")
voice = os.path.join(AUDIO_DIR, "hadouken_intro_narration.wav")
bgm = os.path.join(AUDIO_DIR, "bgm_title.wav")

fc = (
    "[0:v]scale=2112:1188,zoompan=z='min(zoom+0.0007,1.12)':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=156:s=1920x1080:fps=30,settb=1/30,format=yuv420p[v0];"
    "[1:v]scale=2112:1188,zoompan=z='max(1.14-on*0.0008,1.0)':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=144:s=1920x1080:fps=30,settb=1/30,format=yuv420p[v1];"
    "[2:v]scale=2112:1188,zoompan=z='min(zoom+0.0006,1.10)':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=168:s=1920x1080:fps=30,settb=1/30,format=yuv420p[v2];"
    "[v0][v1]xfade=transition=fade:duration=0.5:offset=4.7[x01];"
    "[x01][v2]xfade=transition=fade:duration=0.7:offset=9.0,fade=t=in:st=0:d=0.4,fade=t=out:st=14.1:d=0.7[vout];"
    "[3:a]volume=1.35[va];"
    "[4:a]atrim=0:15.0,volume=0.30,afade=t=out:st=13.8:d=1.2[ba];"
    "[va][ba]amix=inputs=2:duration=longest:dropout_transition=2[aout]"
)

cmd = [
    FFMPEG, "-y",
    "-i", a1, "-i", a2, "-i", a3, "-i", voice, "-i", bgm,
    "-filter_complex", fc,
    "-map", "[vout]", "-map", "[aout]",
    "-c:v", "libx264", "-preset", "fast", "-crf", "20", "-pix_fmt", "yuv420p",
    "-c:a", "aac", "-b:a", "192k", "-t", "14.8",
    OUT_MP4,
]
print("Rendering Hadouken Super Sunflower 1080p MP4...")
subprocess.run(cmd, check=True)
print("MP4_HADOUKEN_READY:", OUT_MP4)
