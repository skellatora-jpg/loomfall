#!/usr/bin/env python3
"""Loomfall dialogue portraits: painted anime busts generated locally with free, open models.

Models (download once, see README.md):
  Animagine XL 4.0 (cagliostrolab, OpenRAIL++), SDXL anime model, run on CPU in bfloat16.
  anime-seg isnetis (skytnt, Apache-2.0), background removal.

Stages (each writes into WORK, safe to re-run; finished outputs are skipped):
  base   <ids|all> [--n 3]   candidate neutral busts, seeds from cast.py
  sheet  <ids|all>           contact sheet of candidates for picking  -> WORK/sheet_<id>.png
  expr   <ids|all>           repaint the face for every expression (inpaint inside the face box)
  talk   <ids|all>           one open-mouth frame per character (talking)
  export <ids|all>           cut out, scale and write assets/portraits/<id>/ + index.json

Choices made by a person (or Claude, reviewing the sheets) live in picks.json:
  {"<id>": {"cand": 1, "facing": "left", "face": [x0, y0, x1, y1], "mouth": [x, y]}}
  facing = where the character looks in the picked image; the dialogue mirrors busts so both face inward.
  face  = box around eyes, brows and mouth in the 832x1024 base; mouth = centre of the mouth.
"""
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
import cast  # noqa: E402

WORK = os.environ.get("PORTRAIT_WORK", "/root/portrait_work")
MODEL = os.environ.get("ANIMAGINE", "/root/models/animagine4")
SEG = os.environ.get("ANIME_SEG", "/root/models/isnetis.onnx")
OUT = os.path.join(ROOT, "assets", "portraits")
W, H = 832, 1024
PICKS = os.path.join(HERE, "picks.json")
QUALITY = "masterpiece, high score, great score, absurdres"


def picks():
    return json.load(open(PICKS)) if os.path.exists(PICKS) else {}


def prompt(cid, expr):
    c = cast.CAST[cid]
    return "%s, original, %s, %s, upper body, simple background, white background, %s, %s" % (
        c["look"].split(",")[0], c["look"], cast.EXPR[expr], cast.STYLE, QUALITY)


NEG = cast.NEG + ", ornate background, patterned background, scenery, frame, halo"

_pipes = {}


def pipe(kind):
    import torch
    from diffusers import (EulerAncestralDiscreteScheduler, StableDiffusionXLInpaintPipeline,
                           StableDiffusionXLPipeline)
    torch.set_num_threads(os.cpu_count() or 4)
    if "t2i" not in _pipes:
        p = StableDiffusionXLPipeline.from_pretrained(MODEL, torch_dtype=torch.bfloat16)
        p.scheduler = EulerAncestralDiscreteScheduler.from_config(p.scheduler.config)
        _pipes["t2i"] = p
    if kind == "inpaint" and "inpaint" not in _pipes:
        _pipes["inpaint"] = StableDiffusionXLInpaintPipeline(**_pipes["t2i"].components)
    return _pipes[kind]


def gen(p, **kw):
    import torch
    seed = kw.pop("seed")
    return p(generator=torch.Generator().manual_seed(seed), **kw).images[0]


# ------------------------------------------------------------------------------------------- stages
def stage_base(cid, n=3):
    c = cast.CAST[cid]
    for k in range(n):
        f = os.path.join(WORK, cid, "cand%d.png" % k)
        if os.path.exists(f):
            continue
        im = gen(pipe("t2i"), prompt=prompt(cid, "neutral"), negative_prompt=NEG, width=W, height=H,
                 num_inference_steps=26, guidance_scale=5.0, seed=c["seed"] * 10 + k)
        os.makedirs(os.path.dirname(f), exist_ok=True)
        im.save(f)
        print("base", cid, k, flush=True)


def stage_sheet(cid):
    ims = []
    k = 0
    while os.path.exists(os.path.join(WORK, cid, "cand%d.png" % k)):
        ims.append(Image.open(os.path.join(WORK, cid, "cand%d.png" % k)).convert("RGB"))
        k += 1
    if not ims:
        return
    s = 0.5
    sheet = Image.new("RGB", (int(W * s) * len(ims), int(H * s)), "white")
    for i, im in enumerate(ims):
        im = im.resize((int(W * s), int(H * s)))
        d = ImageDraw.Draw(im)
        for g in range(0, W, 64):                       # grid every 64 px of the full image, for picking boxes
            d.line([(g * s, 0), (g * s, H * s)], fill=(255, 0, 0) if g % 256 == 0 else (255, 180, 180), width=1)
        for g in range(0, H, 64):
            d.line([(0, g * s), (W * s, g * s)], fill=(255, 0, 0) if g % 256 == 0 else (255, 180, 180), width=1)
        d.text((6, 6), "cand %d" % i, fill=(0, 0, 0))
        sheet.paste(im, (int(W * s) * i, 0))
    sheet.save(os.path.join(WORK, "sheet_%s.png" % cid))


def base_image(cid):
    pk = picks()[cid]
    return Image.open(os.path.join(WORK, cid, "cand%d.png" % pk["cand"])).convert("RGB")


def _inpaint(cid, img, box, mask_fn, text, seed, strength, size=1024):
    """Inpaint inside box (x0, y0, x1, y1) of img: crop, upscale to size, repaint, paste back feathered."""
    x0, y0, x1, y1 = box
    crop = img.crop(box).resize((size, size), Image.LANCZOS)
    m = Image.new("L", (size, size), 0)
    mask_fn(ImageDraw.Draw(m), size)
    m = m.filter(ImageFilter.GaussianBlur(size * 0.02))
    out = gen(pipe("inpaint"), prompt=text, negative_prompt=NEG, image=crop, mask_image=m, width=size, height=size,
              strength=strength, num_inference_steps=28, guidance_scale=5.5, seed=seed)
    out = out.resize((x1 - x0, y1 - y0), Image.LANCZOS)
    mm = m.resize((x1 - x0, y1 - y0)).filter(ImageFilter.GaussianBlur(3))
    res = img.copy()
    res.paste(out, (x0, y0), mm)
    return res


def _square(box, pad=0.0):
    x0, y0, x1, y1 = box
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    r = max(x1 - x0, y1 - y0) * (0.5 + pad)
    x0, y0 = int(max(0, cx - r)), int(max(0, cy - r))
    s = int(min(2 * r, W - x0, H - y0))
    return (x0, y0, x0 + s, y0 + s)


def face_mask(d, s):
    """Eyes, brows and mouth; leaves hair outline, ears and jaw alone."""
    d.ellipse((s * 0.16, s * 0.22, s * 0.84, s * 0.86), fill=255)


def stage_expr(cid):
    pk = picks()[cid]
    base = base_image(cid)
    box = _square(pk["face"], 0.15)
    c = cast.CAST[cid]
    for i, e in enumerate(cast.EXPR):
        f = os.path.join(WORK, cid, "e_%s.png" % e)
        if os.path.exists(f):
            continue
        if e == "neutral":
            base.save(f)
            continue
        strength = {"happy": 0.72, "shocked": 0.72, "scared": 0.72, "angry": 0.7}.get(e, 0.64)
        im = _inpaint(cid, base, box, face_mask, prompt(cid, e).replace("upper body", "portrait, face focus"),
                      c["seed"] * 100 + i, strength)
        im.save(f)
        print("expr", cid, e, flush=True)


def stage_talk(cid):
    """One open-mouth frame per character (painted from the neutral face). The dialogue alternates
    it with the current expression's closed mouth while a line types out."""
    pk = picks()[cid]
    mx, my = pk["mouth"]
    fx0, fy0, fx1, fy1 = pk["face"]
    r = int((fx1 - fx0) * 0.34)
    box = (int(mx - r), int(my - r), int(mx + r), int(my + r))
    c = cast.CAST[cid]
    f = os.path.join(WORK, cid, "talk.png")
    if os.path.exists(f):
        return
    src = Image.open(os.path.join(WORK, cid, "e_neutral.png")).convert("RGB")
    im = _inpaint(cid, src, box, lambda d, s: d.ellipse((s * 0.26, s * 0.3, s * 0.74, s * 0.72), fill=255),
                  "%s, mouth focus, open mouth, talking, %s" % (c["look"].split(",")[0], cast.STYLE), c["seed"] * 1000, 0.6,
                  size=768)
    im.save(f)
    print("talk", cid, flush=True)


# ------------------------------------------------------------------------------------------- export
_seg = None


def alpha_of(img):
    """Foreground alpha with anime-seg (isnetis)."""
    global _seg
    import onnxruntime as ort
    if _seg is None:
        _seg = ort.InferenceSession(SEG, providers=["CPUExecutionProvider"])
    s = 1024
    a = np.asarray(img.convert("RGB"), dtype=np.float32) / 255.0
    h, w = a.shape[:2]
    k = s / max(h, w)
    nh, nw = int(h * k), int(w * k)
    rs = np.asarray(Image.fromarray((a * 255).astype(np.uint8)).resize((nw, nh), Image.LANCZOS), dtype=np.float32) / 255.0
    pad = np.zeros((s, s, 3), np.float32)
    py, px = (s - nh) // 2, (s - nw) // 2
    pad[py:py + nh, px:px + nw] = rs
    m = _seg.run(None, {"img": pad.transpose(2, 0, 1)[None]})[0][0, 0]
    m = m[py:py + nh, px:px + nw]
    m = Image.fromarray((np.clip(m, 0, 1) * 255).astype(np.uint8)).resize((w, h), Image.LANCZOS)
    return m


FACE_H = 170     # exported height of the face box (brows to chin) in px; sets every bust's scale
REF_H = 720      # the dialogue shows a bust at viewport_height * 0.6 / REF_H scale


def stage_export(cid):
    """base.png (bust with alpha) + per-expression face patch + per-expression talking mouth patch.
    Every bust is framed the same way: crop to the cut-out (a little head-room, full width of the
    figure, down to the bottom edge), then scale so the face box is FACE_H px tall."""
    pk = picks()[cid]
    base = Image.open(os.path.join(WORK, cid, "e_neutral.png")).convert("RGB")
    alpha = alpha_of(base)
    # hair or cloak that runs off the painting's sides would end in a hard vertical cut: fade it out
    ramp = np.clip(np.minimum(np.arange(W), W - 1 - np.arange(W)) / 110.0, 0, 1) ** 1.5
    alpha = Image.fromarray((np.asarray(alpha, np.float32) * ramp[None, :]).astype(np.uint8))
    a = np.asarray(alpha) > 128
    ys, xs = np.nonzero(a)
    top = max(0, int(ys.min()) - 24)
    x0, x1 = int(xs.min()), int(xs.max())
    ch = H - top
    cw = max(x1 - x0 + 40, int(ch * 0.62))
    cx = (x0 + x1) // 2
    crop = (cx - cw // 2, top, cx - cw // 2 + cw, H)          # may extend past the edges: padded transparent
    fh = pk["face"][3] - pk["face"][1]
    k = FACE_H / fh                                            # same head size for everyone
    fw, fh_out = int(round(cw * k)), int(round(ch * k))

    def prep(im, mode="RGB"):
        c = Image.new(mode, (cw, ch), (0, 0, 0, 0) if mode == "RGBA" else 0 if mode == "L" else (255, 255, 255))
        c.paste(im, (-crop[0], -crop[1]))
        return c.resize((fw, fh_out), Image.LANCZOS)

    def fbox(bx):
        return (int((bx[0] - crop[0]) * k), int((bx[1] - crop[1]) * k), int((bx[2] - crop[0]) * k), int((bx[3] - crop[1]) * k))

    od = os.path.join(OUT, cid)
    os.makedirs(od, exist_ok=True)
    for f in os.listdir(od):                         # old portraits
        if f.endswith(".png") or f.endswith(".png.import"):
            os.remove(os.path.join(od, f))
    b = prep(base).convert("RGBA")
    b.putalpha(prep(alpha, "L"))
    b.save(os.path.join(od, "base.png"), optimize=True)
    face = fbox(_square(pk["face"], 0.15))
    mx, my = pk["mouth"]
    fx0, fy0, fx1, fy1 = pk["face"]
    r = int((fx1 - fx0) * 0.34)
    mouth = fbox((mx - r, my - r, mx + r, my + r))
    for e in list(cast.EXPR) + ["talk"]:
        for tag, src, box in ((("", "talk.png", mouth),) if e == "talk" else (("", "e_%s.png" % e, face),)):
            p = os.path.join(WORK, cid, src)
            if not os.path.exists(p):
                continue
            im = prep(Image.open(p).convert("RGB")).crop(box).convert("RGBA")
            # feathered edge so the patch melts into the base; keep the bust alpha (hair against the void)
            m = Image.new("L", im.size, 0)
            ImageDraw.Draw(m).ellipse((im.size[0] * 0.04, im.size[1] * 0.04, im.size[0] * 0.96, im.size[1] * 0.96), fill=255)
            m = m.filter(ImageFilter.GaussianBlur(im.size[0] * 0.05))
            am = np.minimum(np.asarray(m), np.asarray(b.crop(box).getchannel("A")))
            im.putalpha(Image.fromarray(am))
            im.save(os.path.join(od, "%s%s.png" % (e, tag)), optimize=True)
    return {"size": [fw, fh_out], "face": list(face), "mouth": list(mouth), "facing": pk.get("facing", "right")}


def write_index(entries):
    path = os.path.join(OUT, "index.json")
    idx = json.load(open(path)) if os.path.exists(path) else {}
    idx["format"] = 2
    idx["expressions"] = list(cast.EXPR)
    chars = idx.get("characters", {})
    for cid, e in entries.items():
        c = cast.CAST[cid]
        chars[cid] = {"name": c["name"], "title": c["title"], **e}
    idx["characters"] = chars
    for k in ("size", "mouth_box"):
        idx.pop(k, None)
    json.dump(idx, open(path, "w"), indent=1)


def main():
    a = sys.argv[1:]
    stage = a[0]
    n = 3
    if "--n" in a:
        n = int(a[a.index("--n") + 1])
        a = a[:a.index("--n")] + a[a.index("--n") + 2:]
    ids = list(cast.CAST) if a[1:] == ["all"] else a[1:]
    entries = {}
    for cid in ids:
        if stage == "base":
            stage_base(cid, n)
        elif stage == "sheet":
            stage_sheet(cid)
        elif stage == "expr":
            stage_expr(cid)
        elif stage == "talk":
            stage_talk(cid)
        elif stage == "export":
            entries[cid] = stage_export(cid)
    if entries:
        write_index(entries)


if __name__ == "__main__":
    main()
