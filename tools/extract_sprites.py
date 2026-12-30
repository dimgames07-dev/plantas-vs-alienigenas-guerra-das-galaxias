import math
import os
from collections import deque
from PIL import Image, ImageFilter


def remove_white_bg_floodfill(im_rgb: Image.Image, canvas_size: int = 512, foot_pad: int = 16) -> Image.Image:
    im = im_rgb.convert("RGB")
    w, h = im.size
    px = im.load()

    # Estimate background color from corners
    samples = []
    for cy in range(min(8, h)):
        for cx in range(min(8, w)):
            samples.append(px[cx, cy])
            samples.append(px[w - 1 - cx, cy])
            samples.append(px[cx, h - 1 - cy])
            samples.append(px[w - 1 - cx, h - 1 - cy])
    rs = sorted(s[0] for s in samples)
    gs = sorted(s[1] for s in samples)
    bs = sorted(s[2] for s in samples)
    mid = len(samples) // 2
    bg_r, bg_g, bg_b = rs[mid], gs[mid], bs[mid]

    def is_bg_cand(r, g, b):
        dr = r - bg_r
        dg = g - bg_g
        db = b - bg_b
        dist = math.sqrt(dr * dr + dg * dg + db * db)
        cmin = min(r, g, b)
        sat = max(r, g, b) - cmin
        return dist < 50.0 and sat < 28 and cmin > 170

    visited = bytearray(w * h)
    q = deque()

    def try_seed(x, y):
        idx = y * w + x
        if not visited[idx]:
            r, g, b = px[x, y]
            if is_bg_cand(r, g, b):
                visited[idx] = 1
                q.append((x, y))

    for x in range(w):
        try_seed(x, 0)
        try_seed(x, h - 1)
    for y in range(h):
        try_seed(0, y)
        try_seed(w - 1, y)

    while q:
        cx, cy = q.popleft()
        if cx > 0:
            idx = cy * w + (cx - 1)
            if not visited[idx] and is_bg_cand(*px[cx - 1, cy]):
                visited[idx] = 1
                q.append((cx - 1, cy))
        if cx + 1 < w:
            idx = cy * w + (cx + 1)
            if not visited[idx] and is_bg_cand(*px[cx + 1, cy]):
                visited[idx] = 1
                q.append((cx + 1, cy))
        if cy > 0:
            idx = (cy - 1) * w + cx
            if not visited[idx] and is_bg_cand(*px[cx, cy - 1]):
                visited[idx] = 1
                q.append((cx, cy - 1))
        if cy + 1 < h:
            idx = (cy + 1) * w + cx
            if not visited[idx] and is_bg_cand(*px[cx, cy + 1]):
                visited[idx] = 1
                q.append((cx, cy + 1))

    alpha_data = bytearray(w * h)
    for i in range(w * h):
        alpha_data[i] = 0 if visited[i] else 255

    # Soften studio shadow fringe near background (2 passes)
    for _ in range(2):
        new_alpha = bytearray(alpha_data)
        for y in range(1, h - 1):
            row_off = y * w
            for x in range(1, w - 1):
                idx = row_off + x
                if alpha_data[idx] == 0:
                    continue
                if (
                    alpha_data[idx - 1] == 0
                    or alpha_data[idx + 1] == 0
                    or alpha_data[idx - w] == 0
                    or alpha_data[idx + w] == 0
                ):
                    r, g, b = px[x, y]
                    dr = r - bg_r
                    dg = g - bg_g
                    db = b - bg_b
                    dist = math.sqrt(dr * dr + dg * dg + db * db)
                    cmin = min(r, g, b)
                    sat = max(r, g, b) - cmin
                    if dist < 78.0 and sat < 26 and cmin > 148:
                        val = int(max(0.0, min(255.0, (dist - 32.0) / 46.0 * 255.0)))
                        new_alpha[idx] = min(alpha_data[idx], val)
        alpha_data = new_alpha

    alpha_im = Image.frombytes("L", (w, h), bytes(alpha_data)).filter(ImageFilter.GaussianBlur(0.6))
    rgba = im.convert("RGBA")
    rgba.putalpha(alpha_im)

    # Compute tight bbox ignoring ultra-faint shadow pixels (< 28 alpha)
    mask_thresh = alpha_im.point(lambda v: 255 if v > 28 else 0)
    bbox = mask_thresh.getbbox()
    if bbox:
        cropped = rgba.crop(bbox)
        cw, ch = cropped.size
        usable = canvas_size - foot_pad * 2
        scale = min(usable / max(cw, 1), usable / max(ch, 1))
        nw, nh = max(1, int(cw * scale)), max(1, int(ch * scale))
        cropped = cropped.resize((nw, nh), Image.Resampling.LANCZOS)
        canvas = Image.new("RGBA", (canvas_size, canvas_size), (0, 0, 0, 0))
        canvas.paste(cropped, ((canvas_size - nw) // 2, canvas_size - nh - foot_pad), cropped)
        return canvas
    return rgba.resize((canvas_size, canvas_size), Image.Resampling.LANCZOS)


def make_normal_map(rgba_im: Image.Image, strength: float = 2.6) -> Image.Image:
    w, h = rgba_im.size
    gray = rgba_im.convert("L").filter(ImageFilter.GaussianBlur(1.2))
    gpx = gray.load()
    apx = rgba_im.split()[3].load()
    out = Image.new("RGB", (w, h), (128, 128, 255))
    opx = out.load()

    for y in range(1, h - 1):
        for x in range(1, w - 1):
            if apx[x, y] < 16:
                continue
            gx = (gpx[x + 1, y] - gpx[x - 1, y]) / 255.0 * strength
            gy = (gpx[x, y + 1] - gpx[x, y - 1]) / 255.0 * strength
            nx = -gx
            ny = -gy
            nz = 1.0
            inv = 1.0 / math.sqrt(nx * nx + ny * ny + nz * nz)
            r = int(max(0, min(255, (nx * inv * 0.5 + 0.5) * 255.0)))
            g = int(max(0, min(255, (ny * inv * 0.5 + 0.5) * 255.0)))
            b = int(max(0, min(255, (nz * inv * 0.5 + 0.5) * 255.0)))
            opx[x, y] = (r, g, b)
    return out


def extract_quadrant(src_path: str, row: int, col: int, out_base: str, flip_h: bool = False, size: int = 512):
    im = Image.open(src_path).convert("RGB")
    w, h = im.size
    hw, hh = w // 2, h // 2
    box = (col * hw + 6, row * hh + 6, (col + 1) * hw - 6, (row + 1) * hh - 6)
    quad = im.crop(box)
    if flip_h:
        quad = quad.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    rgba = remove_white_bg_floodfill(quad, canvas_size=size)
    os.makedirs(os.path.dirname(out_base), exist_ok=True)
    rgba.save(out_base + ".png")
    nmap = make_normal_map(rgba)
    nmap.save(out_base + "_n.png")
    print("Exported:", out_base + ".png")


if __name__ == "__main__":
    src_dir = r"f:\Dimgames-Projetos\Plantas VS Aliens\raw_catalog"
    out_dir = r"f:\Dimgames-Projetos\Plantas VS Aliens\godot\assets\sprites\plants"
    picks = [
        ("Imagemgerada_1798639945609.jpg", 0, 0, "plant_solaris", False),
        ("Imagemgerada_1798639885583.jpg", 0, 0, "plant_disparadora", True),
        ("Imagemgerada_1798639942827.jpg", 0, 0, "plant_muralha", False),
        ("Imagemgerada_1798639950618.jpg", 0, 0, "plant_crioflor", False),
        ("Imagemgerada_1798639950618.jpg", 0, 1, "plant_carnivora", True),
        ("Imagemgerada_1798639948109.jpg", 1, 0, "plant_cereja_nova", False),
        ("Imagemgerada_1798639940507.jpg", 1, 0, "plant_canhao_plasma", False),
    ]
    for fname, row, col, name, flip in picks:
        extract_quadrant(os.path.join(src_dir, fname), row, col, os.path.join(out_dir, name), flip_h=flip, size=512)
