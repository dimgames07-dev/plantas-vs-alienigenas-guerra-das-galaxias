import json
import os
import time
import urllib.request
import urllib.parse
from PIL import Image, ImageEnhance, ImageFilter

COMFY_URL = "http://127.0.0.1:8188"
CKPT = "Juggernaut-XL_v9_RunDiffusionPhoto_v2.safetensors"
OUT_RAW = r"f:\Dimgames-Projetos\Plantas VS Aliens\assets\concepts\raw"
os.makedirs(OUT_RAW, exist_ok=True)


def check_checkpoints():
    with urllib.request.urlopen(f"{COMFY_URL}/object_info/CheckpointLoaderSimple", timeout=15) as r:
        data = json.loads(r.read().decode("utf-8"))
    ckpts = data["CheckpointLoaderSimple"]["input"]["required"]["ckpt_name"][0]
    print("Available checkpoints:", ckpts)
    for pref in [CKPT, "DreamShaperXL_Turbo_v2_1.safetensors", "sd_xl_base_1.0.safetensors"]:
        if pref in ckpts:
            return pref
    return ckpts[0]


def queue_and_wait(prompt_text, neg_text, width, height, seed, ckpt, steps=16, cfg=5.5, filename_prefix="pva"):
    is_turbo = "turbo" in ckpt.lower()
    use_steps = 8 if is_turbo else steps
    use_cfg = 2.2 if is_turbo else cfg
    sampler = "dpmpp_sde" if is_turbo else "dpmpp_2m_sde"

    workflow = {
        "3": {
            "class_type": "KSampler",
            "inputs": {
                "seed": seed,
                "steps": use_steps,
                "cfg": use_cfg,
                "sampler_name": sampler,
                "scheduler": "karras",
                "denoise": 1.0,
                "model": ["4", 0],
                "positive": ["6", 0],
                "negative": ["7", 0],
                "latent_image": ["5", 0],
            },
        },
        "4": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": ckpt}},
        "5": {
            "class_type": "EmptyLatentImage",
            "inputs": {"width": width, "height": height, "batch_size": 1},
        },
        "6": {"class_type": "CLIPTextEncode", "inputs": {"text": prompt_text, "clip": ["4", 1]}},
        "7": {"class_type": "CLIPTextEncode", "inputs": {"text": neg_text, "clip": ["4", 1]}},
        "8": {"class_type": "VAEDecode", "inputs": {"samples": ["3", 0], "vae": ["4", 2]}},
        "9": {"class_type": "SaveImage", "inputs": {"filename_prefix": filename_prefix, "images": ["8", 0]}},
    }

    req = urllib.request.Request(
        f"{COMFY_URL}/prompt",
        data=json.dumps({"prompt": workflow}).encode("utf-8"),
        headers={"Content-Type": "application/json"},
    )
    with urllib.request.urlopen(req, timeout=30) as r:
        resp = json.loads(r.read().decode("utf-8"))
    pid = resp["prompt_id"]

    # Poll history safely
    for _ in range(240):
        time.sleep(1.5)
        with urllib.request.urlopen(f"{COMFY_URL}/history/{pid}", timeout=15) as r:
            hist = json.loads(r.read().decode("utf-8"))
        if pid in hist:
            outputs = hist[pid].get("outputs", {})
            for node_id, node_out in outputs.items():
                if "images" in node_out and node_out["images"]:
                    img_info = node_out["images"][0]
                    qs = urllib.parse.urlencode(
                        {
                            "filename": img_info["filename"],
                            "subfolder": img_info.get("subfolder", ""),
                            "type": img_info.get("type", "output"),
                        }
                    )
                    with urllib.request.urlopen(f"{COMFY_URL}/view?{qs}", timeout=30) as ir:
                        return ir.read()
    raise TimeoutError(f"Timeout waiting for ComfyUI prompt {pid}")


def wait_for_comfy(timeout_s=180):
    t0 = time.time()
    while time.time() - t0 < timeout_s:
        try:
            with urllib.request.urlopen(f"{COMFY_URL}/system_stats", timeout=5) as r:
                if r.status == 200:
                    print("ComfyUI is READY on 8188!")
                    return True
        except Exception:
            pass
        time.sleep(3)
    raise RuntimeError("ComfyUI did not become ready in time")


def main():
    wait_for_comfy(180)
    ckpt = check_checkpoints()
    print("Using checkpoint:", ckpt)

    neg_scene = (
        "text, watermark, logo, signature, ui, hud, buttons, cartoon, anime, cel shaded, low poly, "
        "blurry, bad composition, people standing in center, characters in foreground, cropped, frame, border"
    )
    neg_sprite = (
        "text, watermark, logo, signature, multiple characters, grid, collage, busy background, scenery, "
        "landscape, dark background, colored background, cropped head, cut off feet, cartoon, anime, 2d flat, blurry"
    )

    jobs = [
        (
            "cover_bg_raw.png",
            832,
            480,
            10142,
            "Epic 4K photorealistic space opera cinema movie poster artwork without any text, dramatic twin suns golden sunset desert planet sky with spacious clear upper sky for title, left side bioluminescent alien garden battle plants with glowing purple petals and plasma buds defending a futuristic desert greenhouse outpost, right side advancing legion of weathered white ceramic armor space troopers and a towering dark cloaked galactic warlord holding a glowing crimson laser blade, distant orbiting giant metal battle sphere moon in the upper sky, volumetric dust, anamorphic lens flare, Unreal Engine 5 cinematic VFX still, ultra detailed PBR materials, dramatic rim lighting",
            "text, letters, words, title, logo, watermark, cartoon, anime, lowres, blurry, ugly, deformed",
        ),
        (
            "stage1_arena_raw.png",
            832,
            480,
            20261,
            "Photorealistic 4K cinematic sci-fi video game battlefield background seen from elevated three-quarter front-side view, completely empty battlefield with NO characters and NO monsters, far left edge shows the weathered steel and glowing glass wall of a desert space-opera botanical outpost biodome house, wide flat center terrace of lush dark emerald alien oasis garden lawn subtly arranged in neat rectangular cultivated turf rows framed by desert stone border, far right edge shows dusty ochre sandstone desert canyon and a distant landed angular alien transport ship ramp, upper sky shows twin orange suns setting over desert mesas, Unreal Engine 5 photorealism, crisp lighting, movie set quality",
            neg_scene,
        ),
        (
            "alien_trooper_raw.png",
            768,
            768,
            30111,
            "Single full-body 3D photorealistic cinema VFX studio render of one sci-fi galactic desert scout trooper soldier walking to the left in three-quarter left profile view, weathered white composite ceramic armor plates over black tactical undersuit, sleek angular helmet with dark visor, holding a compact blaster carbine, feet fully visible, isolated centered on a pure solid plain white #FFFFFF studio background, crisp neutral studio lighting, ultra detailed PBR worn armor",
            neg_sprite,
        ),
        (
            "alien_heavy_raw.png",
            768,
            768,
            30222,
            "Single full-body 3D photorealistic cinema VFX studio render of one bulky heavy-armored space siege trooper marching to the left in three-quarter left profile view, thick weathered orange and gunmetal steel shoulder armor plates and tall conical tactical blast helmet, heavy armored boots fully visible, isolated centered on a pure solid plain white #FFFFFF studio background, crisp neutral studio lighting, ultra detailed PBR metal",
            neg_sprite,
        ),
        (
            "alien_bounty_raw.png",
            768,
            768,
            30333,
            "Single full-body 3D photorealistic cinema VFX studio render of one elite chrome-armored galactic bounty hunter mercenary striding to the left in three-quarter left profile view, battle-scarred brushed silver titanium armor, sleek angular T-visor metallic helmet, short olive tactical cape and thruster pack, boots fully visible, isolated centered on a pure solid plain white #FFFFFF studio background, studio lighting, ultra detailed PBR",
            neg_sprite,
        ),
        (
            "alien_droid_raw.png",
            768,
            768,
            30444,
            "Single full-body 3D photorealistic cinema VFX studio render of one sleek agile bronze-and-gunmetal skeletal humanoid recon battle droid running fast to the left in left profile view, glowing amber optic eye, holding a glowing electric baton, mechanical legs fully visible, isolated centered on a pure solid plain white #FFFFFF studio background, crisp studio lighting, movie VFX quality",
            neg_sprite,
        ),
        (
            "alien_overlord_raw.png",
            768,
            768,
            30555,
            "Single full-body 3D photorealistic cinema VFX studio render of one towering intimidating dark galactic warlord boss marching to the left in three-quarter left profile view, glossy obsidian-black segmented armor, sculpted menacing metallic breathing helmet, flowing dark tattered cloak, wielding a bright glowing crimson red plasma energy sword, boots fully visible, isolated centered on a pure solid plain white #FFFFFF studio background, dramatic studio rim light, ultra detailed PBR",
            neg_sprite,
        ),
        (
            "prop_hover_mower_raw.png",
            768,
            768,
            30666,
            "Single 3D photorealistic cinema VFX studio render of one compact rugged sci-fi agricultural defense hover-speeder drone facing to the right in side three-quarter view, brushed titanium and emerald green armored chassis, glowing cyan plasma bumper blade at the front right, hovering slightly with thrusters, isolated centered on a pure solid plain white #FFFFFF studio background, crisp studio lighting, ultra detailed PBR",
            neg_sprite,
        ),
    ]

    for idx, (fname, w, h, seed, pos, neg) in enumerate(jobs):
        out_path = os.path.join(OUT_RAW, fname)
        if os.path.exists(out_path) and os.path.getsize(out_path) > 10000:
            print(f"[{idx+1}/{len(jobs)}] Skipping existing {fname}")
            continue
        print(f"[{idx+1}/{len(jobs)}] Generating {fname} ({w}x{h})...")
        t0 = time.time()
        img_bytes = queue_and_wait(pos, neg, w, h, seed, ckpt, steps=16, cfg=5.5, filename_prefix=fname[:-4])
        with open(out_path, "wb") as f:
            f.write(img_bytes)
        print(f"  -> Saved {fname} in {time.time() - t0:.1f}s")
        # MANDATORY RX 9070 XT Safe-Mode cooldown between images!
        if idx < len(jobs) - 1:
            print("  -> GPU cooldown 15s (RX 9070 XT Safe Mode)...")
            time.sleep(15)

    print("DONE_ALL_COMFY_ART")


if __name__ == "__main__":
    main()
