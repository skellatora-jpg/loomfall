#!/usr/bin/env python3
"""Generate Loomfall's ornate UI skin (nine-patch PNGs) procedurally with PIL.

Style: carved dark ley-slate panels, double gold filigree borders, cyan ley-crystal gems in corners.
Run from repo root:  python3 tools/gen_ui.py
"""
import math, os, random
from PIL import Image, ImageDraw, ImageFilter, ImageChops

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "ui")
os.makedirs(OUT, exist_ok=True)
SS = 4  # supersampling

GOLD_HI = (255, 228, 150)
GOLD = (214, 168, 80)
GOLD_DK = (120, 82, 34)
INK = (16, 14, 22)
SLATE = (22, 30, 48)
SLATE_HI = (40, 54, 84)
CYAN = (90, 240, 255)
CYAN_DK = (20, 120, 160)
ROSE = (240, 120, 170)


def noise_layer(w, h, scale, seed, amp):
    rnd = random.Random(seed)
    small = Image.new("L", (max(2, w // scale), max(2, h // scale)))
    small.putdata([rnd.randint(0, 255) for _ in range(small.width * small.height)])
    big = small.resize((w, h), Image.BICUBIC).filter(ImageFilter.GaussianBlur(scale / 3))
    return big.point(lambda v: int(128 + (v - 128) * amp))


def stone_fill(w, h, base, hi, seed=1):
    img = Image.new("RGB", (w, h), base)
    n1 = noise_layer(w, h, 24 * SS // 4, seed, 1.0)
    n2 = noise_layer(w, h, 6 * SS // 4, seed + 7, 0.6)
    n = ImageChops.add(n1, n2, scale=2.0)
    top = Image.new("RGB", (w, h), hi)
    img = Image.composite(top, img, n.point(lambda v: int(v * 0.55)))
    # vertical sheen gradient
    grad = Image.linear_gradient("L").resize((w, h)).point(lambda v: 255 - v)
    lite = Image.new("RGB", (w, h), tuple(min(255, c + 18) for c in hi))
    img = Image.composite(lite, img, grad.point(lambda v: int(v * 0.35)))
    return img


def gem(d, cx, cy, r, col=CYAN, dk=CYAN_DK):
    pts = [(cx, cy - r), (cx + r * 0.8, cy), (cx, cy + r), (cx - r * 0.8, cy)]
    d.polygon(pts, fill=dk, outline=INK)
    d.polygon([(cx, cy - r * 0.8), (cx + r * 0.55, cy), (cx, cy + r * 0.15), (cx - r * 0.55, cy)], fill=col)
    d.polygon([(cx - r * 0.25, cy - r * 0.45), (cx, cy - r * 0.7), (cx + r * 0.1, cy - r * 0.35)], fill=(235, 255, 255))
    d.line(pts + [pts[0]], fill=INK, width=max(1, int(r * 0.12)))


def filigree_corner(d, x, y, sx, sy, s):
    """Gold scroll ornament in a corner. sx/sy = direction (+1/-1)."""
    w = max(2, s // 10)
    for i, rr in enumerate((s * 0.55, s * 0.38)):
        bbox = [x + sx * s * 0.1 - rr, y + sy * s * 0.1 - rr, x + sx * s * 0.1 + rr, y + sy * s * 0.1 + rr]
        bbox = [min(bbox[0], bbox[2]), min(bbox[1], bbox[3]), max(bbox[0], bbox[2]), max(bbox[1], bbox[3])]
        start = {(1, 1): 0, (-1, 1): 90, (-1, -1): 180, (1, -1): 270}[(sx, sy)]
        d.arc(bbox, start, start + 90, fill=GOLD_DK, width=w + 2)
        d.arc(bbox, start, start + 90, fill=GOLD if i == 0 else GOLD_HI, width=w)


def make_panel(name, size=256, margin=40, base=SLATE, hi=SLATE_HI, gem_col=CYAN, seed=3, alpha=236):
    S = size * SS
    m = margin * SS
    img = stone_fill(S, S, base, hi, seed).convert("RGBA")
    img.putalpha(alpha)
    d = ImageDraw.Draw(img)
    # outer ink, gold bevel, inner ink, inner thin gold
    b = int(3.0 * SS)
    d.rectangle([0, 0, S - 1, S - 1], outline=INK + (255,), width=b)
    d.rectangle([b, b, S - 1 - b, S - 1 - b], outline=GOLD_DK + (255,), width=int(4 * SS))
    d.rectangle([b + SS, b + SS, S - 1 - b - SS, S - 1 - b - SS], outline=GOLD + (255,), width=int(2.4 * SS))
    d.line([(b + SS * 2, b + SS * 2), (S - b - SS * 2, b + SS * 2)], fill=GOLD_HI + (255,), width=SS)
    ib = b + int(7 * SS)
    d.rectangle([ib, ib, S - 1 - ib, S - 1 - ib], outline=INK + (255,), width=int(1.5 * SS))
    ib2 = ib + int(3 * SS)
    d.rectangle([ib2, ib2, S - 1 - ib2, S - 1 - ib2], outline=GOLD_DK + (200,), width=int(1 * SS))
    # corner ornaments + gems
    for (cx, sx) in ((0, 1), (S, -1)):
        for (cy, sy) in ((0, 1), (S, -1)):
            filigree_corner(d, cx + sx * m * 0.15, cy + sy * m * 0.15, sx, sy, int(m * 0.95))
            gem(d, cx + sx * m * 0.32, cy + sy * m * 0.32, m * 0.2, gem_col, tuple(int(c * 0.45) for c in gem_col))
    # top centre crest
    cx = S // 2
    d.polygon([(cx - m * 0.6, b), (cx + m * 0.6, b), (cx, b + m * 0.38)], fill=GOLD_DK + (255,), outline=INK + (255,))
    d.polygon([(cx - m * 0.4, b + SS), (cx + m * 0.4, b + SS), (cx, b + m * 0.28)], fill=GOLD + (255,))
    gem(d, cx, b + m * 0.14, m * 0.1, gem_col, tuple(int(c * 0.45) for c in gem_col))
    img = img.resize((size, size), Image.LANCZOS)
    img.save(os.path.join(OUT, name))


def make_button(name, state, w=192, h=56):
    S = SS
    W, H = w * S, h * S
    if state == "normal":
        base, hi, border, glow = (30, 40, 66), (58, 76, 118), GOLD, None
    elif state == "hover":
        base, hi, border, glow = (40, 58, 96), (80, 120, 170), GOLD_HI, CYAN
    elif state == "pressed":
        base, hi, border, glow = (18, 24, 40), (34, 46, 72), GOLD_DK, CYAN
    else:
        base, hi, border, glow = (36, 36, 40), (52, 52, 58), (110, 100, 80), None
    img = stone_fill(W, H, base, hi, seed=11 + len(state)).convert("RGBA")
    mask = Image.new("L", (W, H), 0)
    md = ImageDraw.Draw(mask)
    c = int(10 * S)  # carved (chamfered) corners
    poly = [(c, 0), (W - c, 0), (W, c), (W, H - c), (W - c, H), (c, H), (0, H - c), (0, c)]
    md.polygon(poly, fill=255)
    img.putalpha(mask)
    d = ImageDraw.Draw(img)
    d.line(poly + [poly[0]], fill=INK + (255,), width=int(3 * S))
    inset = int(3 * S)
    poly2 = [(c, inset), (W - c, inset), (W - inset, c), (W - inset, H - c), (W - c, H - inset), (c, H - inset), (inset, H - c), (inset, c)]
    d.line(poly2 + [poly2[0]], fill=border + (255,), width=int(2.5 * S))
    inset = int(6 * S)
    poly3 = [(c, inset), (W - c, inset), (W - inset, c + S), (W - inset, H - c - S), (W - c, H - inset), (c, H - inset), (inset, H - c - S), (inset, c + S)]
    d.line(poly3 + [poly3[0]], fill=INK + (180,), width=int(1 * S))
    # top highlight
    d.line([(c + S * 4, int(8 * S)), (W - c - S * 4, int(8 * S))], fill=(255, 255, 255, 40), width=int(2 * S))
    if glow:
        gl = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        gd = ImageDraw.Draw(gl)
        gd.rectangle([c, H - int(14 * S), W - c, H - int(8 * S)], fill=glow + (120,))
        gl = gl.filter(ImageFilter.GaussianBlur(4 * S))
        img = Image.alpha_composite(img, gl)
        d = ImageDraw.Draw(img)
    # side gems
    gcol = CYAN if state != "disabled" else (120, 130, 140)
    gem(d, int(9 * S), H // 2, 5 * S, gcol, tuple(int(x * 0.45) for x in gcol))
    gem(d, W - int(9 * S), H // 2, 5 * S, gcol, tuple(int(x * 0.45) for x in gcol))
    img.resize((w, h), Image.LANCZOS).save(os.path.join(OUT, name))


def make_slot(name, state, size=72):
    S = SS
    W = size * S
    base = (14, 20, 34) if state != "hover" else (26, 40, 66)
    img = stone_fill(W, W, base, (36, 48, 76), seed=21).convert("RGBA")
    d = ImageDraw.Draw(img)
    b = int(2 * S)
    d.rectangle([0, 0, W - 1, W - 1], outline=INK + (255,), width=b)
    col = GOLD if state == "normal" else (GOLD_HI if state == "hover" else CYAN)
    d.rectangle([b, b, W - 1 - b, W - 1 - b], outline=col + (255,), width=int(2 * S))
    d.rectangle([b * 3, b * 3, W - 1 - b * 3, W - 1 - b * 3], outline=INK + (200,), width=S)
    for (x, y) in ((b * 2, b * 2), (W - b * 2, b * 2), (b * 2, W - b * 2), (W - b * 2, W - b * 2)):
        d.ellipse([x - 3 * S, y - 3 * S, x + 3 * S, y + 3 * S], fill=col + (255,), outline=INK + (255,))
    img.resize((size, size), Image.LANCZOS).save(os.path.join(OUT, name))


def make_portrait_frame(name, size=160):
    S = SS
    W = size * S
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    r_out = W // 2 - S * 2
    d.ellipse([W // 2 - r_out, W // 2 - r_out, W // 2 + r_out, W // 2 + r_out], outline=INK + (255,), width=int(14 * S))
    d.ellipse([W // 2 - r_out + 2 * S, W // 2 - r_out + 2 * S, W // 2 + r_out - 2 * S, W // 2 + r_out - 2 * S], outline=GOLD_DK + (255,), width=int(10 * S))
    d.ellipse([W // 2 - r_out + 4 * S, W // 2 - r_out + 4 * S, W // 2 + r_out - 4 * S, W // 2 + r_out - 4 * S], outline=GOLD + (255,), width=int(5 * S))
    d.ellipse([W // 2 - r_out + 12 * S, W // 2 - r_out + 12 * S, W // 2 + r_out - 12 * S, W // 2 + r_out - 12 * S], outline=INK + (255,), width=int(2 * S))
    for a in range(0, 360, 45):
        x = W // 2 + math.cos(math.radians(a)) * (r_out - 7 * S)
        y = W // 2 + math.sin(math.radians(a)) * (r_out - 7 * S)
        if a % 90 == 0:
            gem(d, x, y, 7 * S)
        else:
            d.ellipse([x - 3 * S, y - 3 * S, x + 3 * S, y + 3 * S], fill=GOLD_HI + (255,), outline=INK + (255,))
    img.resize((size, size), Image.LANCZOS).save(os.path.join(OUT, name))


def make_bar(name, w=256, h=24):
    S = SS
    W, H = w * S, h * S
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([0, 0, W - 1, H - 1], radius=H // 2, fill=(10, 10, 16, 230), outline=INK + (255,), width=2 * S)
    d.rounded_rectangle([2 * S, 2 * S, W - 1 - 2 * S, H - 1 - 2 * S], radius=H // 2, outline=GOLD + (255,), width=int(1.5 * S))
    img.resize((w, h), Image.LANCZOS).save(os.path.join(OUT, name))


def make_banner(name, w=512, h=96, col=(150, 30, 70)):
    S = SS
    W, H = w * S, h * S
    img = stone_fill(W, H, col, tuple(min(255, c + 50) for c in col), seed=5).convert("RGBA")
    mask = Image.new("L", (W, H), 0)
    md = ImageDraw.Draw(mask)
    notch = int(24 * S)
    poly = [(0, 0), (W, 0), (W - notch, H // 2), (W, H), (0, H), (notch, H // 2)]
    md.polygon(poly, fill=255)
    img.putalpha(mask)
    d = ImageDraw.Draw(img)
    d.line(poly + [poly[0]], fill=INK + (255,), width=int(4 * S))
    d.line([(notch + 10 * S, 8 * S), (W - notch - 10 * S, 8 * S)], fill=GOLD + (255,), width=int(2 * S))
    d.line([(notch + 10 * S, H - 8 * S), (W - notch - 10 * S, H - 8 * S)], fill=GOLD + (255,), width=int(2 * S))
    img.resize((w, h), Image.LANCZOS).save(os.path.join(OUT, name))


def make_divider(name, w=512, h=24):
    S = SS
    W, H = w * S, h * S
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.line([(10 * S, H // 2), (W - 10 * S, H // 2)], fill=INK + (255,), width=int(5 * S))
    d.line([(10 * S, H // 2), (W - 10 * S, H // 2)], fill=GOLD + (255,), width=int(2 * S))
    gem(d, W // 2, H // 2, 9 * S)
    gem(d, 10 * S, H // 2, 4 * S, GOLD_HI, GOLD_DK)
    gem(d, W - 10 * S, H // 2, 4 * S, GOLD_HI, GOLD_DK)
    img.resize((w, h), Image.LANCZOS).save(os.path.join(OUT, name))


def make_cursor(name, col=GOLD, size=32):
    S = SS
    W = size * S
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    pts = [(1 * S, 1 * S), (22 * S, 10 * S), (13 * S, 13 * S), (10 * S, 22 * S)]
    d.polygon(pts, fill=col + (255,), outline=INK + (255,))
    d.line(pts + [pts[0]], fill=INK + (255,), width=int(2 * S))
    d.line([(13 * S, 13 * S), (26 * S, 26 * S)], fill=INK + (255,), width=int(5 * S))
    d.line([(13 * S, 13 * S), (26 * S, 26 * S)], fill=col + (255,), width=int(2.5 * S))
    gem(d, 8 * S, 8 * S, 3 * S)
    img.resize((size, size), Image.LANCZOS).save(os.path.join(OUT, name))


def make_ring(name, size=128):
    S = SS
    W = size * S
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    r = W // 2 - 6 * S
    d.ellipse([W // 2 - r, W // 2 - r, W // 2 + r, W // 2 + r], outline=(255, 255, 255, 255), width=int(7 * S))
    for a in range(0, 360, 90):
        x = W // 2 + math.cos(math.radians(a + 45)) * r
        y = W // 2 + math.sin(math.radians(a + 45)) * r
        d.ellipse([x - 6 * S, y - 6 * S, x + 6 * S, y + 6 * S], fill=(255, 255, 255, 255))
    img = img.filter(ImageFilter.GaussianBlur(S * 0.8))
    img.resize((size, size), Image.LANCZOS).save(os.path.join(OUT, name))


if __name__ == "__main__":
    make_panel("panel.png")
    make_panel("panel_dark.png", base=(12, 14, 24), hi=(26, 30, 46), seed=9, alpha=246)
    make_panel("panel_rose.png", base=(46, 20, 40), hi=(86, 40, 70), gem_col=ROSE, seed=4)
    make_panel("parchment.png", base=(196, 170, 120), hi=(236, 218, 172), gem_col=CYAN, seed=8, alpha=250)
    for st in ("normal", "hover", "pressed", "disabled"):
        make_button(f"button_{st}.png", st)
    for st in ("normal", "hover", "active"):
        make_slot(f"slot_{st}.png", st)
    make_portrait_frame("portrait_frame.png")
    make_bar("bar_frame.png")
    make_banner("banner_rose.png")
    make_banner("banner_blue.png", col=(30, 60, 120))
    make_divider("divider.png")
    make_cursor("cursor.png")
    make_cursor("cursor_attack.png", col=(240, 70, 70))
    make_ring("ring.png")
    print("UI skin written to", os.path.abspath(OUT))
