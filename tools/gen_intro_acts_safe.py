import json
import os
import subprocess
import time
import urllib.parse
import urllib.request
from PIL import Image, ImageFilter

COMFY_URL = "http://127.0.0.1:8188"
CKPT = "Juggernaut-XL_v9_RunDiffusionPhoto_v2.safetensors"
INTRO_DIR = r"f:\Dimgames-Projetos\Plantas VS Aliens\godot\assets\intro"
ART_DIR = r"C:\Users\DIM\.gemini\antigravity\brain\cac90f99-dda1-4e63-af63-d93d63252e3c"
os.makedirs(INTRO_DIR, exist_ok=True)


def wait_comfy(timeout=210):
    t0 = time.time()
    while time.time() - t0 < timeout:
        try:
            with urllib.request.urlopen(f"{COMFY_URL}/system_stats", timeout=4) as r:
                if r.status == 200:
                    print("ComfyUI READY!")
                    return
        except Exception:
            pass
        time.sleep(3)
    raise RuntimeError("ComfyUI timeout")


def gen(prompt, neg, seed, prefix):
    wf = {
        "3": {
            "class_type": "KSampler",
            "inputs": {
                "seed": seed,
                "steps": 16,
                "cfg": 5.5,
                "sampler_name": "dpmpp_2m_sde",
                "scheduler": "karras",
                "denoise": 1.0,
                "model": ["4", 0],
                "positive": ["6", 0],
                "negative": ["7", 0],
                "latent_image": ["5", 0],
            },
        },
        "4": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": CKPT}},
        "5": {"class_type": "EmptyLatentImage", "inputs": {"width": 832, "height": 480, "batch_size": 1}},
        "6": {"class_type": "CLIPTextEncode", "inputs": {"text": prompt, "clip": ["4", 1]}},
        "7": {"class_type": "CLIPTextEncode", "inputs": {"text": neg, "clip": ["4", 1]}},
        "8": {"class_type": "VAEDecode", "inputs": {"samples": ["3", 0], "vae": ["4", 2]}},
        "9": {"class_type": "SaveImage", "inputs": {"filename_prefix": prefix, "images": ["8", 0]}},
    }
    req = urllib.request.Request(
        f"{COMFY_URL}/prompt",
        data=json.dumps({"prompt": wf}).encode("utf-8"),
        headers={"Content-Type": "application/json"},
    )
    with urllib.request.urlopen(req, timeout=30) as r:
        pid = json.loads(r.read().decode("utf-8"))["prompt_id"]
    for _ in range(180):
        time.sleep(1.5)
        with urllib.request.urlopen(f"{COMFY_URL}/history/{pid}", timeout=15) as r:
            hist = json.loads(r.read().decode("utf-8"))
        if pid in hist:
            for _, node_out in hist[pid].get("outputs", {}).items():
                if node_out.get("images"):
                    info = node_out["images"][0]
                    qs = urllib.parse.urlencode(
                        {"filename": info["filename"], "subfolder": info.get("subfolder", ""), "type": info.get("type", "output")}
                    )
                    with urllib.request.urlopen(f"{COMFY_URL}/view?{qs}", timeout=30) as ir:
                        return ir.read()
    raise TimeoutError("ComfyUI gen timeout")


def main():
    try:
        wait_comfy(210)
        neg = "text, watermark, logo, ui, hud, subtitles, cartoon, anime, blurry, deformed, ugly, lowres"
        jobs = [
            (
                "intro_act2.png",
                40211,
                "Epic 4K photorealistic sci-fi space opera cinema film still, dramatic low-angle sky view over ochre desert sandstone mesas and twin glowing golden sunset suns, FOUR huge angular dark-steel alien invasion dropships descending steeply through glowing orange and indigo storm clouds toward the desert planet surface, bright atmospheric re-entry fire smoke trails, cyan engine thrusters and white searchlight beams sweeping down, faint ringed giant moon in upper sky, Unreal Engine 5 movie VFX, anamorphic lens flare, ultra detailed",
            ),
            (
                "intro_act3.png",
                40322,
                "Epic 4K photorealistic sci-fi space opera cinema film still, wide dramatic dusk shot on a dusty ochre desert canyon landing zone, THREE weathered angular steel alien transport dropships landed amid billowing golden dust clouds with glowing rear boarding ramps open, diverse legion of armored sci-fi alien invaders marching down the ramps toward the left in backlit fog — white desert armor alien troopers, bulky orange armored siege juggernauts, silver armored bounty mercenary, bronze battle droids and a towering obsidian armored dark warlord raising a glowing crimson red plasma sword, movie VFX photorealism, cinematic lighting",
            ),
        ]
        for idx, (fname, seed, prompt) in enumerate(jobs):
            raw_p = os.path.join(INTRO_DIR, "_raw_" + fname)
            print(f"[{idx+1}/2] Generating {fname} (Safe Mode 832x480 -> CPU 1920x1080)...")
            b = gen(prompt, neg, seed, fname[:-4])
            with open(raw_p, "wb") as f:
                f.write(b)
            # CPU upscale + cinematic crisp sharpen (never GPU ESRGAN!)
            im = Image.open(raw_p).convert("RGB").resize((1920, 1080), Image.Resampling.LANCZOS)
            im = im.filter(ImageFilter.UnsharpMask(radius=1.1, percent=110, threshold=2))
            im.save(os.path.join(INTRO_DIR, fname))
            im.save(os.path.join(ART_DIR, fname[:-4] + ".jpg"), quality=92)
            os.remove(raw_p)
            print("Saved:", fname)
            if idx == 0:
                print("RX 9070 XT Safe Mode cooldown 15s...")
                time.sleep(15)
    finally:
        print("Shutting down ComfyUI immediately to keep RX 9070 XT cool...")
        subprocess.run(
            ["powershell.exe", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", r"F:\AI-Studio\stop-ai-studio.ps1", "-Tool", "comfyui"],
            check=False,
        )
    print("INTRO_ACTS_2_3_DONE")


if __name__ == "__main__":
    main()
