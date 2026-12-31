"""Yerel ComfyUI ile piksel sanat görselleri üretir ve oyuna hazırlar.

Kullanım (ComfyUI sunucusu 127.0.0.1:8188'de açıkken, ComfyUI venv python'u ile):
    python tools/ai/gen.py tools/ai/pazar.json [isim ...]

Her öğe: {"name", "prompt", "w", "h", "seeds": [..], "pick": 0, "bg": true, "colors": 32, "holes": true}
("holes": false içteki beyaz alanları korur: çerçeve içi kağıt gibi; "key": 24 fonu köşe renginden bulur, gölgeyi de siler; beyaz nesnede renkli fon ve 70;
"flip": true aynalar: hareketli nesneler sağa bakmalı)
- Ham çıktı tools/ai/raw/<name>_<seed>.png
- İşlenmiş (8x küçültülmüş, arka planı silinmiş, renkleri azaltılmış) assets/ai/<name>.png (pick'teki seed)
- İnceleme için tools/ai/sheet_<json adı>.png
"""
import json
import os
import sys
import time
import urllib.request

import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
RAW = os.path.join(ROOT, "tools", "ai", "raw")
OUT = os.path.join(ROOT, "assets", "ai")
HOST = "http://127.0.0.1:8188"

NEG = ("blurry, smooth, gradient, photo, realistic, 3d render, text, watermark, signature, "
       "frame, border, multiple views, cropped, jpeg artifacts, noise, dithering")
STYLE = "pixel art, 16-bit modern pixel art, clean dark outlines, flat shading, vibrant colors, "


def workflow(prompt: str, w: int, h: int, seed: int, steps: int = 20) -> dict:
    return {
        "1": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": "sd_xl_base_1.0.safetensors"}},
        "2": {"class_type": "LoraLoader", "inputs": {"model": ["1", 0], "clip": ["1", 1],
              "lora_name": "pixel-art-xl.safetensors", "strength_model": 1.0, "strength_clip": 1.0}},
        "3": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["2", 1], "text": STYLE + prompt}},
        "4": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["2", 1], "text": NEG}},
        "5": {"class_type": "EmptyLatentImage", "inputs": {"width": w, "height": h, "batch_size": 1}},
        "6": {"class_type": "KSampler", "inputs": {"model": ["2", 0], "positive": ["3", 0], "negative": ["4", 0],
              "latent_image": ["5", 0], "seed": seed, "steps": steps, "cfg": 6.5,
              "sampler_name": "dpmpp_2m", "scheduler": "karras", "denoise": 1.0}},
        "7": {"class_type": "VAELoader", "inputs": {"vae_name": "sdxl_vae.safetensors"}},
        "8": {"class_type": "VAEDecode", "inputs": {"samples": ["6", 0], "vae": ["7", 0]}},
        "9": {"class_type": "SaveImage", "inputs": {"images": ["8", 0], "filename_prefix": "oyun"}},
    }


def _post(path: str, data: dict) -> dict:
    req = urllib.request.Request(HOST + path, json.dumps(data).encode(), {"Content-Type": "application/json"})
    return json.loads(urllib.request.urlopen(req).read())


def _get(path: str):
    return urllib.request.urlopen(HOST + path).read()


def render(prompt: str, w: int, h: int, seed: int, dest: str) -> None:
    pid = _post("/prompt", {"prompt": workflow(prompt, w, h, seed)})["prompt_id"]
    while True:
        hist = json.loads(_get("/history/" + pid))
        if pid in hist:
            break
        time.sleep(1.0)
    img = hist[pid]["outputs"]["9"]["images"][0]
    data = _get("/view?filename=%s&subfolder=%s&type=%s" % (img["filename"], img["subfolder"], img["type"]))
    with open(dest, "wb") as f:
        f.write(data)


def cutout(arr: np.ndarray, key: tuple, tol: int, holes: bool) -> np.ndarray:
    """Fonu üst kenarın renginden bulur; açık gri gölge ve zemini de siler, küçük kırıntıları atar."""
    from scipy import ndimage
    ref = np.median(np.concatenate([arr[:12].reshape(-1, 3), arr[:200, :12].reshape(-1, 3), arr[:200, -12:].reshape(-1, 3)]), axis=0)
    bg = np.abs(arr - ref).max(axis=2) < tol
    flat = bg.copy()
    if ref.max() - ref.min() < 30:
        bg |= (arr.max(axis=2) - arr.min(axis=2) < 20) & (arr.min(axis=2) > 105)
    lab, n = ndimage.label(bg)
    edge = np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))
    out = np.isin(lab, edge[edge > 0])
    if holes:
        lab2, n2 = ndimage.label(flat & ~out)
        size = ndimage.sum(flat, lab2, range(1, n2 + 1)) if n2 else []
        out |= np.isin(lab2, [i + 1 for i, s in enumerate(size) if s > arr.shape[0] * arr.shape[1] * 0.002])
    lab3, n3 = ndimage.label(~out)
    size3 = ndimage.sum(~out, lab3, range(1, n3 + 1))
    keep = [i + 1 for i, s in enumerate(size3) if s >= max(size3) * 0.1]
    res = arr.copy()
    res[~np.isin(lab3, keep)] = key
    return res.astype(np.uint8)


def process(src: str, dest: str, block: int, remove_bg: bool, colors: int, world_h: float = 0.0, holes: bool = True,
            key_tol: int = 0, flip: bool = False) -> Image.Image:
    im = Image.open(src).convert("RGB")
    if flip:
        im = im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    key = (255, 0, 255)
    if remove_bg and key_tol:
        im = Image.fromarray(cutout(np.asarray(im).astype(int), key, key_tol, holes))
    elif remove_bg:
        # arka plan: kenardan başlayan, neredeyse saf beyaz bölge (tam çözünürlükte, sıkı eşikle)
        w, h = im.size
        px = im.load()
        step = 16
        seeds = [(x, 0) for x in range(0, w, step)] + [(x, h - 1) for x in range(0, w, step)]
        seeds += [(0, y) for y in range(0, h, step)] + [(w - 1, y) for y in range(0, h, step)]
        for sx, sy in seeds:
            c = px[sx, sy]
            if c != key and min(c) >= 238:
                ImageDraw.floodfill(im, (sx, sy), key, thresh=14)
        # kapalı ama büyük saf beyaz boşluklar (tezgahın içi gibi) da arka plandır
        tmp = (1, 2, 3)
        for sy in range(0, h if holes else 0, 24):
            for sx in range(0, w, 24):
                c = px[sx, sy]
                if c == key or min(c) < 247:
                    continue
                ImageDraw.floodfill(im, (sx, sy), tmp, thresh=8)
                n = int((np.asarray(im) == np.array(tmp, dtype=np.uint8)).all(axis=2).sum())
                ImageDraw.floodfill(im, (sx, sy), key if n > w * h * 0.012 else (255, 255, 254), thresh=0)
    if world_h > 0.0:
        # hedef dünya yüksekliği: nesneyi kırp, küçültme oranını boyuna göre seç (1 piksel = 1280/640 dünya birimi)
        arr = np.asarray(im)
        ys, xs = np.where(~(arr == np.array(key, dtype=np.uint8)).all(axis=2))
        if len(ys):
            im = im.crop((int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1))
        block = max(2, round(im.height / (world_h / (1280.0 / 640.0))))
    small = im.resize((max(1, im.width // block), max(1, im.height // block)), Image.NEAREST)
    mask = [p == key for p in small.get_flattened_data()]
    q = small.quantize(colors=colors, method=Image.Quantize.MEDIANCUT).convert("RGBA")
    if remove_bg:
        q.putdata([(0, 0, 0, 0) if m else p for p, m in zip(q.get_flattened_data(), mask)])
        bbox = q.getbbox()
        if bbox:
            q = q.crop(bbox)
    q.save(dest)
    return q


def sheet(items: list, name: str) -> None:
    tiles = []
    for it in items:
        for s in it["seeds"]:
            p = os.path.join(RAW, "%s_%d.png" % (it["name"], s))
            if os.path.exists(p):
                tiles.append((it["name"], s, Image.open(p).convert("RGB")))
    if not tiles:
        return
    cell = 256
    cols = 6
    rows = (len(tiles) + cols - 1) // cols
    out = Image.new("RGB", (cols * cell, rows * (cell + 16)), (40, 40, 40))
    d = ImageDraw.Draw(out)
    for i, (n, s, im) in enumerate(tiles):
        im.thumbnail((cell, cell))
        x, y = (i % cols) * cell, (i // cols) * (cell + 16)
        out.paste(im, (x, y + 16))
        d.text((x + 4, y + 2), "%s #%d" % (n, s), fill=(255, 255, 255))
    out.save(os.path.join(ROOT, "tools", "ai", "sheet_%s.png" % name))


def main() -> None:
    cfg_path = sys.argv[1]
    only = set(sys.argv[2:])
    items = json.load(open(cfg_path, encoding="utf-8"))
    os.makedirs(RAW, exist_ok=True)
    os.makedirs(OUT, exist_ok=True)
    for it in items:
        if only and it["name"] not in only:
            continue
        for s in it["seeds"]:
            raw = os.path.join(RAW, "%s_%d.png" % (it["name"], s))
            if not os.path.exists(raw):
                t0 = time.time()
                render(it["prompt"], it.get("w", 1024), it.get("h", 1024), s, raw)
                print("üretildi", it["name"], s, "%.0fs" % (time.time() - t0), flush=True)
        pick = it["seeds"][it.get("pick", 0)]
        process(os.path.join(RAW, "%s_%d.png" % (it["name"], pick)), os.path.join(OUT, it["name"] + ".png"),
                it.get("block", 8), it.get("bg", True), it.get("colors", 32), it.get("world_h", 0.0), it.get("holes", True), it.get("key", 0), it.get("flip", False))
    sheet(items, os.path.splitext(os.path.basename(cfg_path))[0])


if __name__ == "__main__":
    main()
