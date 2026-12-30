import os
import subprocess

FFMPEG = r"F:\AI-Studio\bin\ffmpeg.exe"
INTRO_DIR = r"f:\Dimgames-Projetos\Plantas VS Aliens\godot\assets\intro"
AUDIO_DIR = r"f:\Dimgames-Projetos\Plantas VS Aliens\godot\assets\audio"
OUT_MP4 = r"f:\Dimgames-Projetos\Plantas VS Aliens\Plantas-vs-Alienigenas-Abertura-Oficial-1080p.mp4"

act1 = os.path.join(INTRO_DIR, "intro_act1.png")
act2 = os.path.join(INTRO_DIR, "intro_act2.png")
act3 = os.path.join(INTRO_DIR, "intro_act3.png")
cover = r"f:\Dimgames-Projetos\Plantas VS Aliens\godot\assets\ui\cover_art_4k.png"
voice = os.path.join(AUDIO_DIR, "intro_narration.wav")
bgm = os.path.join(AUDIO_DIR, "bgm_title.wav")

# 3 acts (6.8s each) + 2.5s final reveal of cover art = ~22s cinematic 1080p30 H.264 + AAC
fc = (
    "[0:v]scale=2112:1188,zoompan=z='min(zoom+0.00055,1.10)':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=204:s=1920x1080:fps=30,settb=1/30,format=yuv420p[v0];"
    "[1:v]scale=2112:1188,zoompan=z='max(1.10-on*0.0005,1.0)':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=204:s=1920x1080:fps=30,settb=1/30,format=yuv420p[v1];"
    "[2:v]scale=2112:1188,zoompan=z='min(zoom+0.00060,1.12)':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=210:s=1920x1080:fps=30,settb=1/30,format=yuv420p[v2];"
    "[3:v]scale=1920:1080,zoompan=z='1.0':d=90:s=1920x1080:fps=30,settb=1/30,format=yuv420p[v3];"
    "[v0][v1]xfade=transition=fade:duration=0.7:offset=6.1[x01];"
    "[x01][v2]xfade=transition=fade:duration=0.7:offset=12.2[x012];"
    "[x012][v3]xfade=transition=fade:duration=0.8:offset=18.4,fade=t=in:st=0:d=0.6,fade=t=out:st=21.2:d=0.8[vout];"
    "[4:a]volume=1.35[va];"
    "[5:a]aloop=loop=2:size=705600,atrim=0:22.2,volume=0.32,afade=t=out:st=20.8:d=1.4[ba];"
    "[va][ba]amix=inputs=2:duration=longest:dropout_transition=2[aout]"
)

cmd = [
    FFMPEG, "-y",
    "-i", act1,
    "-i", act2,
    "-i", act3,
    "-i", cover,
    "-i", voice,
    "-i", bgm,
    "-filter_complex", fc,
    "-map", "[vout]",
    "-map", "[aout]",
    "-c:v", "libx264", "-preset", "fast", "-crf", "20", "-pix_fmt", "yuv420p",
    "-c:a", "aac", "-b:a", "192k",
    "-t", "22.2",
    OUT_MP4,
]
print("Rendering Official 1080p Intro MP4...")
subprocess.run(cmd, check=True)
print("MP4_READY:", OUT_MP4)
