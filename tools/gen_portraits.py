#!/usr/bin/env python3
"""Paints Loomfall's anime dialogue portraits: every main character x every expression, plus mouth
frames for talking. Output: assets/portraits/<id>/<expr>.png (full 384px portrait) and
<expr>_m1.png / _m2.png (mouth crops for the talking animation) + assets/portraits/index.json.

    python3 tools/gen_portraits.py [character ...] [--preview out.png]
"""
import json
import math
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from portrait_lib import (Canvas, INK, SS, W, ell, ellipse_pts, lock, m_and, m_blur, m_grow, m_hard, m_or,
                          m_shift, m_sub, mirror, mix, new_mask, poly, polys, rgrad, rgb, ribbon, shade,
                          spline, tint_shadow, vgrad)

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "portraits")
FINAL = 384
CX, CY = 256.0, 222.0          # head centre

# ======================================================================================= expressions
# brow: (raise_inner, raise_outer, height)   eye: openness   tilt: +inner lid lowered (anger) / - sad
# mouth: closed shape; talk: [mid, open] shapes
EXPR = {
    "neutral":    {"brow": (0, 0, 0), "eye": 1.0, "tilt": 0.0, "pupil": 1.0, "mouth": "line", "talk": ["open_s", "open_m"]},
    "happy":      {"brow": (3, 2, 3), "eye": 0.0, "tilt": 0.0, "pupil": 1.0, "mouth": "smile", "talk": ["smile_open_s", "smile_open"], "blush": 0.55},
    "angry":      {"brow": (-9, 5, -4), "eye": 0.72, "tilt": 0.55, "pupil": 0.85, "mouth": "frown", "talk": ["grit", "shout"], "vein": True},
    "sad":        {"brow": (8, -3, 2), "eye": 0.78, "tilt": -0.45, "pupil": 1.0, "mouth": "frown_s", "talk": ["open_s", "open_m"], "tear": True},
    "scared":     {"brow": (9, 0, 6), "eye": 1.18, "tilt": -0.3, "pupil": 0.62, "mouth": "wobble", "talk": ["o_s", "o_m"], "sweat": True, "gloom": True},
    "shocked":    {"brow": (6, 6, 9), "eye": 1.28, "tilt": 0.0, "pupil": 0.55, "mouth": "o_s", "talk": ["o_m", "o_l"], "sweat": True},
    "determined": {"brow": (-5, 2, -2), "eye": 0.86, "tilt": 0.25, "pupil": 1.0, "mouth": "firm", "talk": ["open_s", "grit"]},
    "smirk":      {"brow": (-2, 4, 0), "eye": 0.8, "tilt": 0.1, "pupil": 1.0, "mouth": "smirk", "talk": ["smirk_open", "open_m"]},
}
EXPR_ORDER = ["neutral", "happy", "angry", "sad", "scared", "shocked", "determined", "smirk"]


# ======================================================================================= background & frame
def background(cv, ch):
    a, b = ch["bg"]
    cv.fill(new_mask().point(lambda v: 255), rgrad(b, a, CX, 200, 380))
    # soft faction motif: a large faint sigil ring behind the head
    ring = m_sub(ell(CX, 210, 190, 190), ell(CX, 210, 178, 178))
    cv.fill(ring, mix(b, ch["accent"], 0.35), 0.35)
    for i in range(12):
        ang = i / 12 * math.tau
        x, y = CX + math.cos(ang) * 184, 210 + math.sin(ang) * 184
        cv.fill(ell(x, y, 7, 7), mix(b, ch["accent"], 0.5), 0.35)
    # drifting motes
    import random
    r = random.Random(hash(ch["id"]) & 0xFFFF)
    for i in range(26):
        x, y, s = r.uniform(20, 492), r.uniform(20, 420), r.uniform(1.5, 4.5)
        cv.soft(ell(x, y, s, s), mix(ch["accent"], (255, 255, 255), 0.4), 0.55, 1.5)


def frame(cv, ch):
    c = ch["frame"]
    dark, mid, hi = shade(c, 0.45), c, mix(c, (255, 255, 255), 0.35)
    outer = poly([(0, 0), (512, 0), (512, 512), (0, 512)])
    inner = poly([(22, 22), (490, 22), (490, 490), (22, 490)])
    band = m_sub(outer, inner)
    cv.fill(band, dark)
    # twisting vine knotwork along the band
    for side in range(4):
        pts = []
        for i in range(0, 61):
            t = i / 60
            along = 11 + t * 490
            wave = math.sin(t * math.pi * 14) * 5.5
            if side == 0:
                pts.append((along, 11 + wave))
            elif side == 1:
                pts.append((501 - wave, along))
            elif side == 2:
                pts.append((501 - along, 501 - wave))
            else:
                pts.append((11 + wave, 501 - along))
        cv.stroke(pts, 4.2, 4.2, mid)
        cv.stroke([(x - 0.8, y - 0.8) for x, y in pts], 1.4, 1.4, hi, 0.8)
    # corner rosettes
    for (x, y) in ((16, 16), (496, 16), (16, 496), (496, 496)):
        m = ell(x, y, 15, 15)
        cv.shape(m, mid, 1.6, INK)
        cv.fill(ell(x, y, 8, 8), dark)
        cv.fill(ell(x - 2, y - 2, 4, 4), hi)
        gem = ell(x, y, 4.5, 4.5)
        cv.fill(gem, ch["accent"])
    cv.ink(inner, 1.6, INK)
    cv.fill(m_sub(m_grow(inner, 1.2), inner), mix(dark, hi, 0.3))


# ======================================================================================= body / outfits
def neck_and_shoulders(cv, ch):
    skin = ch["skin"]
    sk_sh = tint_shadow(skin, 0.74)
    nw = 30 * ch.get("neck", 1.0)
    neck = poly(spline([(CX - nw, 300), (CX - nw - 2, 352), (CX - nw - 14, 392), (CX + nw + 14, 392), (CX + nw + 2, 352), (CX + nw, 300)], 6))
    cv.shape(neck, skin, 2.0)
    # chin shadow on the neck
    sh = m_and(neck, poly(spline([(CX - 60, 280), (CX - 40, 336), (CX, 348), (CX + 40, 336), (CX + 60, 280)], 6)))
    cv.fill(sh, sk_sh)
    return neck


def outfit(cv, ch, e):
    kind = ch["outfit"]
    c1, c2, trim = ch["cloth"], ch["cloth2"], ch["trim"]
    sw = ch.get("shoulders", 1.0)
    # base torso/shirt silhouette
    torso_pts = spline([(CX - 250 * sw, 520), (CX - 210 * sw, 420), (CX - 120 * sw, 368), (CX - 40, 356), (CX, 362),
                        (CX + 40, 356), (CX + 120 * sw, 368), (CX + 210 * sw, 420), (CX + 250 * sw, 520)], 8)
    torso = poly(torso_pts + [(CX + 260, 530), (CX - 260, 530)])
    cv.torso = torso
    if kind in ("armor", "dwarf_armor", "demon_armor"):
        metal = ch["metal"]
        if ch.get("cape"):
            for side in (-1, 1):
                cp = poly(spline([(CX + side * 100 * sw, 372), (CX + side * 214 * sw, 396), (CX + side * 270 * sw, 530), (CX + side * 120, 530)], 6))
                cv.shape(cp, ch["cape"], 2.0)
                cv.fill(m_and(cp, m_shift(cp, side * 18, 0)), tint_shadow(ch["cape"], 0.7))
        # under-suit
        cv.shape(torso, c1, 2.2)
        cv.fill(m_and(torso, poly([(CX + 30, 350), (CX + 260, 400), (CX + 260, 530), (CX + 60, 530)])), tint_shadow(c1))
        # breastplate: sculpted, with a trimmed neckline
        chest = poly(spline([(CX - 150 * sw, 530), (CX - 140 * sw, 448), (CX - 96, 404), (CX - 44, 392), (CX, 404), (CX + 44, 392),
                             (CX + 96, 404), (CX + 140 * sw, 448), (CX + 150 * sw, 530)], 8))
        metal_shape(cv, chest, metal, trim, ridge=True)
        neckline = spline([(CX - 96, 404), (CX - 44, 392), (CX, 404), (CX + 44, 392), (CX + 96, 404)], 8)
        cv.stroke(neckline, 7.0, 7.0, INK)
        cv.stroke(neckline, 4.5, 4.5, trim)
        for side in (-1, 1):   # engraved filigree
            cv.stroke(spline([(CX + side * 20, 430), (CX + side * 60, 440), (CX + side * 96, 470), (CX + side * 104, 510)], 6), 2.2, 0.6, shade(trim, 0.8), 0.9)
            cv.stroke(spline([(CX + side * 40, 470), (CX + side * 64, 486), (CX + side * 70, 512)], 6), 1.8, 0.5, shade(trim, 0.8), 0.8)
        if kind == "demon_armor":
            cv.stroke(spline([(CX - 70, 470), (CX - 30, 440), (CX, 470), (CX + 30, 440), (CX + 70, 470)], 6), 3.5, 3.5, ch["accent"])
            cv.soft(poly(ribbon(spline([(CX - 70, 470), (CX - 30, 440), (CX, 470), (CX + 30, 440), (CX + 70, 470)], 6), 8, 8, 0)), ch["accent"], 0.5, 5)
        else:
            gem = poly(spline([(CX, 426), (CX + 14, 446), (CX, 470), (CX - 14, 446)], 4, True))
            cv.soft(ell(CX, 448, 22, 26), ch["accent"], 0.45, 6)
            cv.shape(gem, ch["accent"], 2.0)
            cv.fill(m_and(gem, poly([(CX - 20, 420), (CX, 420), (CX, 480), (CX - 20, 480)])), mix(ch["accent"], (255, 255, 255), 0.45))
            cv.fill(ell(CX - 4, 440, 2.5, 5), (255, 255, 255))
        # standing collar plates around the neck
        for side in (-1, 1):
            cp = poly(spline([(CX + side * 30, 400), (CX + side * 36, 344), (CX + side * 66, 334), (CX + side * 92, 352), (CX + side * 88, 396)], 6, True))
            metal_shape(cv, cp, metal, trim, light_side=-side)
            cv.stroke(spline([(CX + side * 38, 346), (CX + side * 66, 338), (CX + side * 90, 354)], 5), 3.0, 3.0, trim)
        # layered pauldrons (three lames each)
        for side in (-1, 1):
            for k, (yo, sc) in enumerate(((44, 0.86), (22, 0.93), (0, 1.0))):
                p = []
                for (x, y) in [(118, 384), (168, 360), (228, 372), (262, 420), (262, 470), (200, 474), (140, 440)]:
                    p.append((CX + side * (118 + (x - 118) * sc) * sw, y + yo))
                pm = poly(spline(p, 8, True))
                metal_shape(cv, pm, shade(metal, 1.0 - k * 0.0 - (2 - k) * 0.05), trim, light_side=-side)
                edge = spline([(CX + side * (128 + 0) * sw, 434 + yo), (CX + side * 200 * sc * sw, 468 + yo * 0.2 + (2 - k) * 0), (CX + side * 262 * sw, 468 + yo * 0.6)], 6)
                cv.stroke(edge, 4.0, 4.0, trim)
            # rivets
            for k in range(3):
                cv.shape(ell(CX + side * (170 + k * 30) * sw, 402 + k * 6, 4, 4), mix(trim, (255, 255, 255), 0.3), 1.2)
            if kind == "demon_armor":
                for k in range(3):
                    bx = CX + side * (170 + k * 28) * sw
                    spike = poly([(bx - 9, 372 + k * 4), (bx + side * 34, 318 + k * 6), (bx + 9, 368 + k * 4)])
                    cv.shape(spike, shade(metal, 0.8), 1.8)
                    cv.fill(m_and(spike, poly([(bx, 300), (bx + side * 60, 300), (bx + 9, 380)])), mix(metal, (255, 255, 255), 0.3))
    elif kind in ("robe", "mage"):
        cv.shape(torso, c1, 2.2)
        cv.fill(m_and(torso, poly([(CX + 20, 350), (CX + 270, 400), (CX + 270, 530), (CX + 40, 530)])), tint_shadow(c1))
        # layered collar (V-neck) and trim
        v1 = poly([(CX - 72, 352), (CX, 470), (CX + 72, 352), (CX + 92, 362), (CX, 500), (CX - 92, 362)])
        cv.shape(v1, c2, 2.0)
        v2 = poly([(CX - 92, 362), (CX, 500), (CX + 92, 362), (CX + 100, 370), (CX, 512), (CX - 100, 370)])
        cv.shape(v2, trim, 1.6)
        inner = poly([(CX - 72, 352), (CX, 470), (CX + 72, 352)])
        cv.shape(m_sub(inner, m_shift(inner, 0, 400)), ch.get("inner", shade(c2, 0.6)), 1.6)
        # folds
        for side in (-1, 1):
            cv.stroke(spline([(CX + side * 150, 420), (CX + side * 165, 470), (CX + side * 172, 520)], 6), 2.2, 0.6, shade(c1, 0.55))
            cv.stroke(spline([(CX + side * 200, 430), (CX + side * 212, 480), (CX + side * 214, 520)], 6), 2.0, 0.6, shade(c1, 0.55))
        if ch.get("amulet"):
            cv.stroke(spline([(CX - 52, 362), (CX - 20, 420), (CX, 430), (CX + 20, 420), (CX + 52, 362)], 6), 2.0, 2.0, trim)
            am = ell(CX, 440, 12, 14)
            cv.shape(am, ch["accent"], 2.0)
            cv.fill(ell(CX - 3, 435, 3.5, 5), (255, 255, 255))
        if ch.get("mantle"):
            for side in (-1, 1):
                mp = poly(spline([(CX + side * 60, 345), (CX + side * 150, 352), (CX + side * 238, 400), (CX + side * 250, 455),
                                  (CX + side * 200, 470), (CX + side * 120, 440), (CX + side * 70, 395)], 7, True))
                cv.shape(mp, ch["mantle"], 2.0)
                for k in range(5):
                    x0 = CX + side * (90 + k * 32)
                    cv.stroke([(x0, 380 + k * 10), (x0 + side * 10, 420 + k * 9)], 2.0, 0.5, shade(ch["mantle"], 0.6))
    elif kind == "leather":
        cv.shape(torso, c1, 2.2)
        cv.fill(m_and(torso, poly([(CX + 30, 350), (CX + 270, 400), (CX + 270, 530), (CX + 50, 530)])), tint_shadow(c1))
        # scarf wrapped around the neck
        sc = poly(spline([(CX - 80, 360), (CX - 74, 330), (CX, 318), (CX + 74, 330), (CX + 84, 362), (CX + 40, 392), (CX, 398), (CX - 40, 392)], 6, True))
        cv.shape(sc, c2, 2.0)
        cv.stroke(spline([(CX - 60, 350), (CX, 372), (CX + 60, 350)], 6), 2.0, 2.0, shade(c2, 0.6))
        tail = poly(spline([(CX + 30, 380), (CX + 70, 440), (CX + 60, 520), (CX + 20, 520), (CX + 30, 440), (CX + 10, 392)], 6, True))
        cv.shape(tail, c2, 2.0)
        # straps & buckle
        strap = poly(ribbon(spline([(CX - 150, 378), (CX - 40, 460), (CX + 60, 530)], 6), 22, 22, 0))
        cv.shape(strap, trim, 1.8)
        cv.shape(ell(CX - 70, 438, 13, 11), shade(trim, 1.3), 1.6)
        # shoulder pads
        for side in (-1, 1):
            pm = poly(spline([(CX + side * 140, 380), (CX + side * 210, 388), (CX + side * 240, 440), (CX + side * 190, 452), (CX + side * 140, 420)], 6, True))
            cv.shape(pm, ch.get("pad", shade(c1, 1.2)), 1.8)
            cv.stroke(spline([(CX + side * 150, 400), (CX + side * 200, 412), (CX + side * 226, 438)], 5), 1.4, 1.4, shade(c1, 0.6))
    elif kind == "goblin":
        cv.shape(torso, c1, 2.2)
        cv.fill(m_and(torso, poly([(CX + 30, 350), (CX + 270, 400), (CX + 270, 530), (CX + 50, 530)])), tint_shadow(c1))
        # rope-and-bone necklace, patched collar
        col = poly(spline([(CX - 90, 368), (CX - 70, 340), (CX, 334), (CX + 70, 340), (CX + 90, 368), (CX, 392)], 6, True))
        cv.shape(col, c2, 2.0)
        for k in range(-3, 4):
            x = CX + k * 26
            y = 400 + abs(k) * -4 + 10
            if ch.get("bones"):
                b = poly([(x - 4, y - 10), (x + 4, y - 10), (x + 3, y + 16), (x - 3, y + 16)])
                cv.shape(b, (236, 228, 205), 1.4)
            else:
                cv.shape(ell(x, y, 7, 8), [ch["accent"], (120, 200, 90), (230, 150, 60)][k % 3], 1.4)
        cv.stroke(spline([(CX - 90, 392), (CX, 412), (CX + 90, 392)], 6), 1.8, 1.8, (130, 100, 70))
        if ch.get("flasks"):
            for side in (-1, 1):
                fx = CX + side * 170
                bottle = poly(spline([(fx - 16, 470), (fx - 18, 440), (fx - 6, 426), (fx - 6, 410), (fx + 6, 410), (fx + 6, 426), (fx + 18, 440), (fx + 16, 470)], 5, True))
                cv.shape(bottle, ch["accent"] if side < 0 else (120, 220, 120), 1.6)
                cv.fill(ell(fx - 6, 448, 4, 7), (255, 255, 255), 0.8)
                cv.shape(poly([(fx - 7, 404), (fx + 7, 404), (fx + 7, 412), (fx - 7, 412)]), (140, 100, 60), 1.2)
        if ch.get("mantle"):
            for side in (-1, 1):
                mp = poly(spline([(CX + side * 60, 350), (CX + side * 150, 356), (CX + side * 240, 410), (CX + side * 250, 470),
                                  (CX + side * 190, 480), (CX + side * 110, 440)], 7, True))
                cv.shape(mp, ch["mantle"], 2.0)
                for k in range(6):
                    x0 = CX + side * (80 + k * 28)
                    cv.stroke([(x0, 372 + k * 12), (x0 + side * 8, 412 + k * 11)], 2.0, 0.5, shade(ch["mantle"], 0.62))


def metal_shape(cv, mask, metal, trim, ridge=False, light_side=-1):
    """Anime-polished metal: base, cool shadow half, bright band, hard glint, inked."""
    cv.fill(mask, metal)
    box = mask.getbbox()
    if not box:
        return
    x0, y0, x1, y1 = [v / SS for v in box]
    mx = (x0 + x1) * 0.5
    # shadow on the side away from the light
    if light_side < 0:
        sh = poly([(mx + (x1 - x0) * 0.08, y0 - 5), (x1 + 5, y0 - 5), (x1 + 5, y1 + 5), (mx - (x1 - x0) * 0.1, y1 + 5)])
    else:
        sh = poly([(x0 - 5, y0 - 5), (mx - (x1 - x0) * 0.08, y0 - 5), (mx + (x1 - x0) * 0.1, y1 + 5), (x0 - 5, y1 + 5)])
    cv.fill(m_and(mask, sh), tint_shadow(metal, 0.62))
    # reflected sky band + glint
    band = poly(spline([(x0, y0 + (y1 - y0) * 0.32), (mx, y0 + (y1 - y0) * 0.22), (x1, y0 + (y1 - y0) * 0.34),
                        (x1, y0 + (y1 - y0) * 0.44), (mx, y0 + (y1 - y0) * 0.33), (x0, y0 + (y1 - y0) * 0.42)], 5, True))
    cv.fill(m_and(mask, band), mix(metal, (255, 255, 255), 0.45))
    gx = x0 + (x1 - x0) * (0.3 if light_side < 0 else 0.7)
    gl = ell(gx, y0 + (y1 - y0) * 0.27, (x1 - x0) * 0.08, (y1 - y0) * 0.05)
    cv.fill(m_and(mask, gl), (255, 255, 255))
    if ridge:
        cv.stroke([(mx, y0 + 12), (mx, y1)], 2.0, 2.0, shade(metal, 0.55))
    cv.ink(mask, 2.2)


# ======================================================================================= head
def face_shape(ch):
    jaw = ch.get("jaw", 1.0)        # 1 = soft feminine, >1 broader
    chin = ch.get("chin", 1.0)
    fw = ch.get("face_w", 1.0)
    pts = [(-96 * fw, -40), (-97 * fw, 10), (-90 * fw * jaw, 50), (-72 * jaw * fw, 84), (-40 * jaw, 112 * chin), (0, 126 * chin),
           (40 * jaw, 112 * chin), (72 * jaw * fw, 84), (90 * fw * jaw, 50), (97 * fw, 10), (96 * fw, -40),
           (80 * fw, -92), (40, -116), (0, -122), (-40, -116), (-80 * fw, -92)]
    return [(CX + x, CY + y) for x, y in pts]


def head(cv, ch, e):
    skin = ch["skin"]
    sk_sh = tint_shadow(skin, 0.78)
    fpts = spline(face_shape(ch), 6, True)
    face = poly(fpts)
    # ears
    if ch.get("ears") != "none":
        for side in (-1, 1):
            ex = CX + side * 92 * ch.get("face_w", 1.0)
            if ch.get("ears") == "elf":
                ep = [(ex, CY - 10), (ex + side * 70, CY - 58), (ex + side * 30, CY + 6), (ex + side * 6, CY + 44)]
            elif ch.get("ears") == "goblin":
                ep = [(ex, CY - 20), (ex + side * 120, CY - 40), (ex + side * 80, CY + 8), (ex + side * 6, CY + 40)]
            else:
                ep = [(ex - side * 4, CY - 6), (ex + side * 20, CY - 4), (ex + side * 18, CY + 34), (ex - side * 2, CY + 42)]
            em = poly(spline(ep, 8, True))
            cv.shape(em, skin, 2.0)
            inner = poly(spline([(ex + side * 4, CY + 2), (ex + side * (40 if ch.get("ears") in ("elf", "goblin") else 10), CY - 14),
                                 (ex + side * 8, CY + 28)], 6, True))
            cv.fill(m_and(em, inner), sk_sh)
            if ch.get("earring"):
                cv.shape(ell(ex + side * 6, CY + 52, 5, 9), ch["earring"], 1.4)
    cv.fill(face, skin)
    # cel shadow on the far side of the face + under the cheekbone
    shadow = m_sub(face, m_shift(face, -22, 0))
    cv.fill(shadow, sk_sh)
    cheek = poly(spline([(CX + 60, CY + 40), (CX + 92, CY + 30), (CX + 74, CY + 92), (CX + 40, CY + 112)], 6, True))
    cv.fill(m_and(face, cheek), sk_sh, 0.5)
    if ch.get("age", 0) > 0:
        a = ch["age"]
        for side in (-1, 1):
            cv.stroke(spline([(CX + side * 30, CY + 70), (CX + side * 44, CY + 92), (CX + side * 40, CY + 110)], 5), 1.6 * a, 0.4, shade(skin, 0.6), 0.7)
            cv.stroke([(CX + side * 58, CY + 18), (CX + side * 70, CY + 26)], 1.4 * a, 0.4, shade(skin, 0.6), 0.6)
        cv.stroke([(CX - 22, CY - 40), (CX + 22, CY - 40)], 1.2 * a, 1.2 * a, shade(skin, 0.7), 0.4)
    if ch.get("skin_marks"):
        ch["skin_marks"](cv, face)
    cv.ink(face, 2.4)
    return face


def nose(cv, ch):
    skin = ch["skin"]
    big = ch.get("nose", 1.0)
    nx, ny = CX + 3, CY + 70
    if big > 1.3:   # goblin / dwarf nose
        nm = poly(spline([(nx - 12 * big, ny - 4), (nx, ny - 30), (nx + 14 * big, ny - 2), (nx + 6, ny + 10 * big), (nx - 8, ny + 10 * big)], 6, True))
        cv.shape(nm, skin, 2.0)
        cv.fill(m_and(nm, poly([(nx, ny - 40), (nx + 40, ny - 40), (nx + 40, ny + 30), (nx, ny + 30)])), tint_shadow(skin, 0.78))
        cv.fill(ell(nx - 6, ny - 6, 4, 3), (255, 255, 255), 0.6)
        return
    sh = poly([(nx + 1, ny - 26), (nx + 9, ny + 2), (nx - 1, ny + 4)])
    cv.fill(sh, tint_shadow(skin, 0.8), 0.8)
    cv.stroke([(nx - 5, ny + 3), (nx + 4, ny + 4)], 1.8, 1.2, shade(skin, 0.5))


def blush(cv, ch, amount):
    if amount <= 0:
        return
    for side in (-1, 1):
        m = ell(CX + side * 50, CY + 66, 22, 9)
        cv.soft(m, ch.get("blush", (240, 110, 120)), 0.45 * amount, 5)
        for k in range(3):
            x = CX + side * (40 + k * 8)
            cv.stroke([(x, CY + 62), (x - 4, CY + 70)], 1.4, 0.4, (215, 80, 100), 0.6 * amount)


# ======================================================================================= eyes
def eye(cv, ch, e, side, look=(0.0, 0.0)):
    ex = CX + side * ch.get("eye_x", 44)
    ey = CY + ch.get("eye_y", 34)
    hw = ch.get("eye_w", 30)
    hh = ch.get("eye_h", 22)
    o = e["eye"]
    tilt = e["tilt"]
    lash = ch.get("lash", INK)
    if o <= 0.05:
        # happy closed eye: upward arc ^
        arc = spline([(ex - side * hw * 0.95, ey + 6), (ex - side * hw * 0.1, ey - hh * 0.55), (ex + side * hw * 0.95, ey + 4)], 6)
        cv.stroke(arc, 4.0, 3.0, lash)
        cv.stroke([arc[-1], (arc[-1][0] + side * 7, arc[-1][1] - 5)], 3.0, 1.0, lash)
        return
    outer = (ex + side * hw, ey + 2 + hh * 0.08)
    inner = (ex - side * hw * 0.95, ey + 6 + tilt * hh * 0.5)
    top_h = hh * o
    peak_x = ex - side * hw * 0.1
    up_pts = spline([inner, (ex - side * hw * 0.55, ey - top_h * 0.85 + tilt * hh * 0.6),
                     (peak_x, ey - top_h + tilt * hh * 0.15), (ex + side * hw * 0.6, ey - top_h * 0.88 - tilt * hh * 0.2), outer], 8)
    lo_y = ey + hh * 0.95 * min(o, 1.0) + (hh * 0.1 if o > 1.05 else 0)
    lo_pts = spline([outer, (ex + side * hw * 0.5, lo_y - 2), (ex - side * hw * 0.2, lo_y + 1), inner], 8)
    sclera = poly(up_pts + lo_pts)
    cv.fill(sclera, (250, 248, 252))
    # lid shadow on the white
    cv.fill(m_and(sclera, poly(ribbon(up_pts, 16, 16, 0))), (196, 194, 222))
    # iris
    ic = ch["eye_col"]
    ir_x = hw * 0.5 * e["pupil"] ** 0.25 * ch.get("iris", 1.0)
    ir_y = hh * 0.9 * e["pupil"] ** 0.25 * ch.get("iris", 1.0)
    ix, iy = ex + side * 1 + look[0], ey + hh * 0.12 + look[1]
    iris = m_and(sclera, ell(ix, iy, ir_x, ir_y))
    cv.fill(iris, vgrad(shade(ic, 0.35), mix(ic, (255, 255, 255), 0.35), iy - ir_y, iy + ir_y))
    cv.fill(m_and(iris, ell(ix, iy + ir_y * 0.45, ir_x * 0.75, ir_y * 0.4)), mix(ic, (255, 255, 255), 0.5), 0.6)
    for k in range(14):
        a = k / 14 * math.tau
        cv.stroke([(ix + math.cos(a) * ir_x * 0.35, iy + math.sin(a) * ir_y * 0.35), (ix + math.cos(a) * ir_x * 0.92, iy + math.sin(a) * ir_y * 0.92)],
                  1.0, 0.4, shade(ic, 0.45), 0.35)
    cv.fill(m_and(iris, m_sub(ell(ix, iy + 2, ir_x * 0.62, ir_y * 0.62), ell(ix, iy + 2, ir_x * 0.5, ir_y * 0.5))), mix(ic, (255, 255, 255), 0.25), 0.5)
    cv.ink(m_and(sclera, ell(ix, iy, ir_x, ir_y)), 1.6, shade(ic, 0.25))
    pr = 0.42 * e["pupil"]
    if ch.get("pupil") == "slit":
        pm = m_and(iris, ell(ix, iy, ir_x * 0.18, ir_y * 0.8))
    else:
        pm = m_and(iris, ell(ix, iy + 1, ir_x * pr * 1.25, ir_y * pr * 1.2))
    cv.fill(pm, shade(ic, 0.18))
    if ch.get("glow_eyes"):
        cv.soft(ell(ix, iy, ir_x * 1.6, ir_y * 1.3), ic, 0.35, 6)
    # lid shadow over the iris top
    cv.fill(m_and(iris, poly(ribbon(up_pts, 14, 14, 0))), shade(ic, 0.25), 0.55)
    # highlights
    cv.fill(m_and(sclera, ell(ix - side * ir_x * 0.35 - ir_x * 0.15, iy - ir_y * 0.42, ir_x * 0.32, ir_y * 0.24, -0.4)), (255, 255, 255))
    cv.fill(m_and(sclera, ell(ix + ir_x * 0.35, iy + ir_y * 0.38, ir_x * 0.14, ir_y * 0.1)), (255, 255, 255), 0.9)
    cv.fill(m_and(sclera, ell(ix + side * ir_x * 0.45, iy - ir_y * 0.1, ir_x * 0.07, ir_y * 0.06)), (255, 255, 255), 0.8)
    # lashes: thick upper line with a winged outer flick, thin lower line
    cv.stroke(up_pts, 3.0, 6.5, lash, power=1.6)
    wing = [outer, (outer[0] + side * 9, outer[1] - 7 - ch.get("wing", 1.0) * 4)]
    cv.stroke(wing, 4.5, 0.8, lash)
    if ch.get("lashes", 1.0) > 0.5:
        for k, t in enumerate((0.55, 0.75, 0.9)):
            p = up_pts[int(t * (len(up_pts) - 1))]
            cv.stroke([p, (p[0] + side * (5 + k * 2), p[1] - 6 - k)], 2.2, 0.5, lash)
    cv.stroke(lo_pts[: int(len(lo_pts) * 0.62)], 2.0, 0.6, shade(lash, 1.4) if lash != INK else (80, 50, 70))
    if ch.get("lashes", 1.0) > 0.5:
        p = lo_pts[2]
        cv.stroke([p, (p[0] + side * 4, p[1] + 5)], 1.6, 0.4, lash)
    # double-eyelid crease
    crease = [(p[0], p[1] - 7 - top_h * 0.12) for p in up_pts[len(up_pts) // 4: -len(up_pts) // 5]]
    cv.stroke(crease, 1.0, 1.4, shade(ch["skin"], 0.55), 0.7)
    if e.get("tear"):
        t0 = (ex + side * hw * 0.2, lo_y + 2)
        tm = poly(spline([(t0[0], t0[1]), (t0[0] + 5, t0[1] + 14), (t0[0], t0[1] + 20), (t0[0] - 5, t0[1] + 14)], 5, True))
        cv.shape(tm, (170, 220, 255), 1.4, (60, 90, 150))
        cv.fill(ell(t0[0] - 1.5, t0[1] + 12, 1.6, 3), (255, 255, 255))


def brow(cv, ch, e, side):
    ex = CX + side * ch.get("eye_x", 44)
    ey = CY + ch.get("eye_y", 34)
    ri, ro, h = e["brow"]
    bri, bro = ch.get("brow_rest", (0, 0))
    ri, ro = ri + bri, ro + bro
    bh = ch.get("brow_h", 1.0)
    y = ey - 36 - h - ch.get("brow_lift", 0)
    inner = (ex - side * 26, y + 4 - ri * 1.5)
    mid = (ex + side * 2, y - 5 - (ri + ro) * 0.5)
    outer = (ex + side * 30, y + 2 - ro * 1.3)
    col = ch.get("brow_col", shade(ch["hair"], 0.55))
    cv.stroke(spline([inner, mid, outer], 6), 6.0 * bh, 1.5 * bh, col)


# ======================================================================================= mouth
def mouth(cv, ch, shape):
    mx, my = CX + 2, CY + 100
    lip = shade(ch["skin"], 0.48)
    inside = (110, 32, 48)
    tongue = (226, 112, 120)
    teeth = (252, 250, 245)
    w = ch.get("mouth_w", 1.0)

    def open_shape(top, bot, half_w, smile=0.0, teeth_top=False, teeth_bot=False, fang=False):
        pts = spline([(mx - half_w, my - smile), (mx - half_w * 0.5, my - top), (mx + half_w * 0.5, my - top),
                      (mx + half_w, my - smile), (mx + half_w * 0.45, my + bot), (mx - half_w * 0.45, my + bot)], 6, True)
        m = poly(pts)
        cv.fill(m, inside)
        cv.fill(m_and(m, ell(mx, my + bot * 0.9, half_w * 0.6, bot * 0.55)), tongue)
        if teeth_top:
            cv.fill(m_and(m, poly([(mx - 40, my - top - 10), (mx + 40, my - top - 10), (mx + 40, my - top + 5), (mx - 40, my - top + 5)])), teeth)
        if teeth_bot:
            cv.fill(m_and(m, poly([(mx - 40, my + bot - 5), (mx + 40, my + bot - 5), (mx + 40, my + bot + 10), (mx - 40, my + bot + 10)])), teeth)
        if fang:
            for sx in (-1, 1):
                cv.fill(m_and(m, poly([(mx + sx * half_w * 0.5 - 3, my - top), (mx + sx * half_w * 0.5 + 3, my - top), (mx + sx * half_w * 0.5, my - top + 8)])), teeth)
        cv.ink(m, 1.8, (70, 24, 34))

    fang = ch.get("fangs", False)
    if ch.get("lips"):
        cv.soft(ell(mx, my + 8, 9 * w, 3.5), ch["lips"], 0.45, 2)
    if shape == "line":
        cv.stroke(spline([(mx - 13 * w, my), (mx, my + 1.5), (mx + 13 * w, my - 0.5)], 5), 2.2, 2.0, lip)
    elif shape == "firm":
        cv.stroke(spline([(mx - 14 * w, my + 1), (mx, my), (mx + 14 * w, my + 1)], 5), 2.6, 2.6, lip)
    elif shape == "smile":
        cv.stroke(spline([(mx - 16 * w, my - 4), (mx - 6, my + 3), (mx + 6, my + 3), (mx + 16 * w, my - 4)], 5), 2.4, 2.2, lip)
    elif shape == "frown":
        cv.stroke(spline([(mx - 14 * w, my + 4), (mx, my - 1), (mx + 14 * w, my + 4)], 5), 2.4, 2.2, lip)
    elif shape == "frown_s":
        cv.stroke(spline([(mx - 10 * w, my + 3), (mx, my), (mx + 10 * w, my + 3)], 5), 2.0, 1.8, lip)
    elif shape == "smirk":
        cv.stroke(spline([(mx - 12 * w, my + 2), (mx + 2, my + 1), (mx + 13 * w, my - 6)], 5), 2.4, 2.4, lip)
        cv.stroke([(mx + 13 * w, my - 6), (mx + 16 * w, my - 4)], 1.6, 0.6, lip)
    elif shape == "wobble":
        pts = [(mx - 12 * w + i * 3 * w, my + (2 if i % 2 else -1)) for i in range(9)]
        cv.stroke(pts, 2.0, 2.0, lip)
    elif shape == "open_s":
        open_shape(2, 6, 9 * w, fang=fang)
    elif shape == "open_m":
        open_shape(4, 12, 12 * w, teeth_top=True, fang=fang)
    elif shape == "smile_open_s":
        open_shape(-2, 8, 14 * w, smile=4, teeth_top=True, fang=fang)
    elif shape == "smile_open":
        open_shape(-3, 15, 17 * w, smile=6, teeth_top=True, fang=fang)
    elif shape == "smirk_open":
        pts = spline([(mx - 10 * w, my + 1), (mx + 2, my - 1), (mx + 14 * w, my - 7), (mx + 8, my + 6), (mx - 4, my + 5)], 6, True)
        m = poly(pts)
        cv.fill(m, inside)
        cv.fill(m_and(m, poly([(mx - 20, my - 12), (mx + 20, my - 12), (mx + 20, my + 1), (mx - 20, my + 1)])), teeth)
        cv.ink(m, 1.8, (70, 24, 34))
    elif shape == "grit":
        m = poly(spline([(mx - 17 * w, my - 2), (mx, my - 5), (mx + 17 * w, my - 2), (mx + 15 * w, my + 7), (mx, my + 8), (mx - 15 * w, my + 7)], 5, True))
        cv.fill(m, teeth)
        cv.stroke([(mx - 16 * w, my + 2), (mx + 16 * w, my + 2)], 1.2, 1.2, (150, 140, 150))
        for k in range(-2, 3):
            cv.stroke([(mx + k * 6.5 * w, my - 4), (mx + k * 6.5 * w, my + 7)], 0.9, 0.9, (170, 160, 170))
        cv.ink(m, 1.8, (70, 24, 34))
    elif shape == "shout":
        open_shape(8, 20, 18 * w, smile=-3, teeth_top=True, teeth_bot=True, fang=True)
    elif shape == "o_s":
        m = ell(mx, my + 3, 6 * w, 7)
        cv.fill(m, inside)
        cv.ink(m, 1.8, (70, 24, 34))
    elif shape == "o_m":
        m = ell(mx, my + 5, 9 * w, 12)
        cv.fill(m, inside)
        cv.fill(m_and(m, ell(mx, my + 14, 7, 5)), tongue)
        cv.ink(m, 1.8, (70, 24, 34))
    elif shape == "o_l":
        m = ell(mx, my + 8, 12 * w, 17)
        cv.fill(m, inside)
        cv.fill(m_and(m, ell(mx, my + 20, 9, 7)), tongue)
        cv.ink(m, 1.8, (70, 24, 34))
    else:
        raise ValueError(shape)


def effects(cv, ch, e):
    if e.get("sweat"):
        sx, sy = CX + 88, CY - 20
        d = poly(spline([(sx, sy), (sx + 9, sy + 18), (sx, sy + 26), (sx - 9, sy + 18)], 5, True))
        cv.shape(d, (190, 230, 255), 1.6, (60, 100, 160))
        cv.fill(ell(sx - 2, sy + 16, 2, 4), (255, 255, 255))
    if e.get("gloom"):
        for k in range(6):
            x = CX - 40 + k * 16
            cv.stroke([(x, CY - 58), (x, CY - 10 - (k % 2) * 8)], 2.0, 0.4, (80, 90, 170), 0.55)
    if e.get("vein") and ch.get("comic"):
        vx, vy = CX + 62, CY - 62
        for ang in (0.3, 1.87, 3.44, 5.0):
            a = ang
            cv.stroke(spline([(vx + math.cos(a) * 3, vy + math.sin(a) * 3), (vx + math.cos(a + 0.4) * 10, vy + math.sin(a + 0.4) * 10),
                              (vx + math.cos(a) * 15, vy + math.sin(a) * 15)], 4), 3.2, 1.2, (220, 40, 50))


# ======================================================================================= hair
def hair_layers(ch):
    """Returns (back_locks, front_locks, cap) as polygon lists for the character's style."""
    return ch["hair_style"](ch)


def paint_hair(cv, ch, locks, under_mask=None, cast_shadow_on=None, back=False):
    if not locks:
        return None
    h = ch["hair"] if not back else tint_shadow(ch["hair"], 0.8)
    hs = tint_shadow(h, 0.62)
    hd = tint_shadow(h, 0.42)
    hl = mix(h, (255, 255, 255), 0.42)
    m = polys(locks)
    if cast_shadow_on is not None:
        # hair casts a hard cel shadow onto the face below it + soft occlusion
        cv.fill(m_and(cast_shadow_on, m_blur(m_shift(m, 2, 16), 6)), tint_shadow(ch["skin"], 0.8), 0.5)
        sh = m_and(cast_shadow_on, m_shift(m, 4, 11))
        cv.fill(sh, tint_shadow(ch["skin"], 0.76))
    cv.fill(m, vgrad(mix(h, (255, 255, 255), 0.22), h, CY - 150, CY + 40))
    cv.fill(m_and(m, poly([(0, CY + 60), (512, CY + 60), (512, 512), (0, 512)])), vgrad(h, tint_shadow(h, 0.78), CY + 60, CY + 300), 0.8)
    # per-lock shading: darker valley along one edge of every lock
    for pts in locks:
        lm = poly(pts)
        cv.fill(m_and(lm, m_sub(lm, m_shift(lm, -7, -2))), hs)
    # angel-ring shine: zigzag band across the crown
    if not back:
        ring_pts = []
        for i in range(41):
            t = i / 40
            a = math.pi * (1.1 + 0.8 * t)
            ring_pts.append((CX + math.cos(a) * 112, CY - 52 + math.sin(a) * 66 + (5 if i % 2 else -4)))
        ring = poly(ribbon(ring_pts, 12, 12, 0))
        cv.soft(m_and(m, m_grow(ring, 5)), hl, 0.45, 4)
        cv.fill(m_and(m, ring), mix(hl, (255, 255, 255), 0.35), 0.95)
        # crown parting strands
        for k in range(-4, 5):
            cv.stroke(spline([(CX + k * 6, CY - 140), (CX + k * 22, CY - 112), (CX + k * 30, CY - 84)], 5), 1.6, 0.4, hs, 0.7)
    # strand lines
    for pts in locks:
        n = len(pts) // 2
        spine = [((pts[i][0] + pts[-1 - i][0]) / 2, (pts[i][1] + pts[-1 - i][1]) / 2) for i in range(n)]
        if len(spine) > 6:
            cv.stroke(spine[2: int(len(spine) * 0.8)], 1.2, 0.3, hd, 0.6)
    cv.ink(m, 2.2)
    return m


# ======================================================================================= hair styles
def _crown_cap(ch, top=-128, width=106):
    return spline([(CX - width, CY - 10), (CX - width * 1.02, CY - 70), (CX - width * 0.7, CY + top * 0.88),
                   (CX, CY + top), (CX + width * 0.7, CY + top * 0.88), (CX + width * 1.02, CY - 70), (CX + width, CY - 10),
                   (CX + width * 0.6, CY - 60), (CX, CY - 72), (CX - width * 0.6, CY - 60)], 8, True)


def _bangs(widths, ys, spread=1.0, curl=0.0, tip_y=None):
    """Front fringe: locks from the crown fanning down over the brow."""
    out = []
    n = len(widths)
    for i, (w, y) in enumerate(zip(widths, ys)):
        t = i / (n - 1) * 2 - 1
        x0 = CX + t * 50 * spread
        root = (x0 - t * 10, CY - 110)
        midp = (x0 + t * 14 * spread + curl * 8, CY - 40)
        tip = (x0 + t * 34 * spread + curl * 14, CY + y)
        out.append(lock([root, midp, tip], w, 0, 8, 0.25, 1.4))
    return out


def _volume_cap(width=118, top=-146):
    return spline([(CX - width, CY + 24), (CX - width * 1.06, CY - 50), (CX - width * 0.84, CY - 112), (CX - width * 0.4, CY + top * 0.97),
                   (CX, CY + top), (CX + width * 0.4, CY + top * 0.97), (CX + width * 0.84, CY - 112), (CX + width * 1.06, CY - 50),
                   (CX + width, CY + 24), (CX + 84, CY - 50), (CX + 50, CY - 84), (CX, CY - 92), (CX - 50, CY - 84), (CX - 84, CY - 50)], 8, True)


def style_long(ch):
    """Long flowing hair: voluminous crown, layered back locks, wavy face-framing strands, side-swept fringe."""
    back = []
    specs = [(-1, 0.0, 300, 96), (-1, 0.5, 290, 84), (-1, 1.0, 250, 70), (1, 0.0, 300, 96), (1, 0.5, 296, 84), (1, 1.0, 256, 70)]
    for side, k, length, w in specs:
        x0 = CX + side * (40 + k * 20)
        pts = [(x0, CY - 118), (CX + side * (118 + k * 26), CY - 30), (CX + side * (132 + k * 26), CY + 10), (CX + side * (126 + k * 40), CY + 140),
               (CX + side * (150 + k * 46), CY + length * 0.8), (CX + side * (172 + k * 40), CY + length)]
        back.append(lock(pts, w * 0.55, 6, 10, 0.9, 1.3))
    back.append(lock([(CX, CY - 40), (CX, CY + 60), (CX, CY + 260)], 210, 170, 6, 0.0))
    cap = [_volume_cap()]
    front = []
    # side-swept fringe: locks lean toward the viewer's left
    fr = [(-62, -14, 42), (-40, -4, 50), (-16, 2, 54), (8, -2, 52), (30, -8, 48), (52, -16, 44), (72, -26, 38)]
    for i, (x, tip, w) in enumerate(fr):
        root = (CX + x * 0.6 + 14, CY - 124)
        midp = (CX + x * 0.9 + 4, CY - 60)
        end = (CX + x * 1.15 - 10, CY + tip)
        front.append(lock([root, midp, end], w, 0, 8, 0.3, 1.4))
    # wavy face-framing strands
    for side in (-1, 1):
        front.append(lock([(CX + side * 84, CY - 90), (CX + side * 108, CY + 10), (CX + side * 96, CY + 100), (CX + side * 112, CY + 190),
                           (CX + side * 100, CY + 260)], 42, 4, 12, 0.3))
        front.append(lock([(CX + side * 76, CY - 80), (CX + side * 92, CY - 6), (CX + side * 84, CY + 70)], 28, 2, 8, 0.25))
    return back, cap + front


def style_bob(ch):
    """Chin-length bob with blunt fringe and a single braid (Neve)."""
    back = [lock([(CX, CY - 40), (CX, CY + 20), (CX, CY + 110)], 220, 236, 6, 0.0)]
    cap = [_crown_cap(ch)]
    front = []
    for i in range(7):
        t = i / 6 * 2 - 1
        x = CX + t * 70
        front.append(lock([(x - t * 6, CY - 110), (x + t * 2, CY - 50), (x + t * 4, CY - 4 + abs(t) * 8)], 40, 22, 6, 0.1))
    for side in (-1, 1):
        front.append(lock([(CX + side * 80, CY - 90), (CX + side * 112, CY + 10), (CX + side * 118, CY + 96), (CX + side * 138, CY + 110)], 62, 10, 8, 0.2))
    braid = []
    for k in range(7):
        y = CY + 70 + k * 30
        braid.append(ellipse_pts(CX - 104 + (k % 2) * 6, y, 14 - k * 0.8, 18))
    return back, cap + front + braid


def style_short_messy(ch):
    """Short tousled hair (Tamsin, Skint-like)."""
    cap = [_volume_cap(116, -142)]
    front = []
    import random
    r = random.Random(7)
    for i in range(9):
        t = i / 8 * 2 - 1
        x = CX + t * 80
        front.append(lock([(x - t * 10, CY - 120), (x + t * 10, CY - 70), (x + t * 26 + r.uniform(-8, 8), CY - 20 + abs(t) * 30 + r.uniform(-10, 6))], 40, 0, 6, 0.3, 1.2))
    for side in (-1, 1):
        for k in range(3):
            front.append(lock([(CX + side * 70, CY - 100 + k * 20), (CX + side * (110 + k * 6), CY - 80 + k * 26), (CX + side * (128 + k * 8), CY - 70 + k * 40)], 30, 0, 6, 0.3))
        front.append(lock([(CX + side * 94, CY - 50), (CX + side * 104, CY + 20), (CX + side * 96, CY + 62)], 24, 0, 6, 0.2))
    return [], cap + front


def style_swept_back(ch):
    """Swept-back hair, older men (Oren)."""
    back = [lock([(CX, CY - 40), (CX, CY + 0), (CX, CY + 70)], 210, 200, 6, 0.0)]
    cap = [spline([(CX - 100, CY - 10), (CX - 104, CY - 80), (CX - 60, CY - 124), (CX, CY - 132), (CX + 60, CY - 124), (CX + 104, CY - 80),
                   (CX + 100, CY - 10), (CX + 86, CY - 60), (CX + 40, CY - 88), (CX, CY - 92), (CX - 40, CY - 88), (CX - 86, CY - 60)], 8, True)]
    strands = []
    for i in range(7):
        t = i / 6 * 2 - 1
        strands.append(lock([(CX + t * 40, CY - 96), (CX + t * 70, CY - 120), (CX + t * 110, CY - 70)], 26, 6, 6, 0.1))
    return back, cap + strands


def style_spiky_long(ch):
    """Wild long spikes (Vharok, Kezrith)."""
    back = []
    for i in range(9):
        t = i / 8 * 2 - 1
        back.append(lock([(CX + t * 60, CY - 100), (CX + t * 130, CY + 40), (CX + t * 160 + (10 if t > 0 else -10), CY + 170 + abs(t) * 30)], 60, 0, 8, 0.2))
    cap = [_crown_cap(ch, -138, 108)]
    front = []
    for i in range(7):
        t = i / 6 * 2 - 1
        x = CX + t * 70
        front.append(lock([(x, CY - 120), (x + t * 30, CY - 60), (x + t * 50 + 6, CY - 10 + abs(t) * 24)], 38, 0, 6, 0.3, 1.3))
    return back, cap + front


def style_bald_tufts(ch):
    """Goblin: bald pate with a few wiry tufts."""
    tufts = []
    for i, (x, y, dx, dy) in enumerate([(-40, -116, -30, -40), (0, -124, 6, -52), (36, -116, 34, -36), (-82, -70, -48, -16), (82, -70, 48, -12)]):
        tufts.append(lock([(CX + x, CY + y + 10), (CX + x + dx * 0.5, CY + y + dy * 0.6), (CX + x + dx, CY + y + dy)], 20, 0, 6, 0.3))
    return [], tufts


def style_braids_dwarf(ch):
    """Thick braids and a fringe (Brunhild, Morra)."""
    back = [lock([(CX, CY - 40), (CX, CY + 10), (CX, CY + 120)], 220, 230, 6, 0.0)]
    cap = [_crown_cap(ch, -130, 110)]
    front = _bangs([40, 48, 52, 48, 40], [-20, -12, -8, -12, -20], 1.15, 0)
    for side in (-1, 1):
        for k in range(8):
            y = CY + 30 + k * 30
            front.append(ellipse_pts(CX + side * (118 - k * 2) + (k % 2) * 6 * side, y, 20 - k * 0.8, 20))
        front.append(ellipse_pts(CX + side * 106, CY + 280, 10, 14))
    return back, cap + front


def style_hood(ch):
    return [], []


def style_none(ch):
    return [], []


# ======================================================================================= accessories
def circlet(cv, ch):
    pts = spline([(CX - 100, CY - 56), (CX - 50, CY - 78), (CX, CY - 84), (CX + 50, CY - 78), (CX + 100, CY - 56)], 8)
    cv.stroke(pts, 6.0, 6.0, INK)
    cv.stroke(pts, 4.0, 4.0, ch["trim"])
    gem = poly(spline([(CX, CY - 100), (CX + 12, CY - 84), (CX, CY - 66), (CX - 12, CY - 84)], 4, True))
    cv.shape(gem, ch["accent"], 1.8)
    cv.fill(ell(CX - 3, CY - 88, 3, 5), (255, 255, 255))


def style_fringe_only(ch):
    return [], _bangs([34, 40, 44, 40, 34], [-30, -22, -16, -22, -30], 0.9)


def goggles(cv, ch):
    strap = poly(ribbon(spline([(CX - 112, CY - 64), (CX, CY - 92), (CX + 112, CY - 64)], 8), 14, 14, 0))
    cv.shape(strap, (90, 62, 44), 1.8)
    for side in (-1, 1):
        x, y = CX + side * 40, CY - 86
        rim = ell(x, y, 30, 24)
        cv.shape(rim, (176, 128, 64), 2.0)
        lens = ell(x, y, 22, 17)
        cv.fill(lens, vgrad((120, 220, 160), (40, 110, 90), y - 17, y + 17))
        cv.fill(ell(x - 8, y - 6, 7, 4, -0.4), (255, 255, 255), 0.85)
        cv.ink(lens, 1.4)


def toad_crown(cv, ch):
    base = poly(spline([(CX - 90, CY - 70), (CX - 80, CY - 120), (CX, CY - 136), (CX + 80, CY - 120), (CX + 90, CY - 70), (CX, CY - 88)], 6, True))
    cv.shape(base, (196, 160, 70), 2.0)
    for k in range(-2, 3):
        x = CX + k * 34
        pk = poly([(x - 14, CY - 112 + abs(k) * 6), (x, CY - 160 + abs(k) * 12), (x + 14, CY - 112 + abs(k) * 6)])
        cv.shape(pk, (210, 176, 80), 1.8)
        cv.shape(ell(x, CY - 116 + abs(k) * 6, 6, 6), [(120, 220, 120), ch["accent"], (230, 90, 70)][k % 3], 1.2)
    # little toad on top
    cv.shape(ell(CX, CY - 150, 26, 16), (112, 170, 80), 1.8)
    for side in (-1, 1):
        cv.shape(ell(CX + side * 14, CY - 164, 8, 8), (130, 190, 90), 1.6)
        cv.fill(ell(CX + side * 14, CY - 164, 3.5, 3.5), INK)


def dwarf_helm(cv, ch):
    dome = poly(spline([(CX - 116, CY - 30), (CX - 112, CY - 100), (CX - 60, CY - 146), (CX, CY - 154), (CX + 60, CY - 146), (CX + 112, CY - 100),
                        (CX + 116, CY - 30), (CX + 90, CY - 50), (CX, CY - 66), (CX - 90, CY - 50)], 8, True))
    metal_shape(cv, dome, (176, 170, 160), ch["trim"])
    band = poly(ribbon(spline([(CX - 116, CY - 36), (CX, CY - 64), (CX + 116, CY - 36)], 8), 18, 18, 0))
    cv.shape(band, ch["trim"], 1.8)
    for k in range(-3, 4):
        cv.shape(ell(CX + k * 30, CY - 54 + abs(k) * 3, 4, 4), mix(ch["trim"], (255, 255, 255), 0.4), 1.0)
    nose_guard = poly([(CX - 9, CY - 60), (CX + 9, CY - 60), (CX + 6, CY + 30), (CX - 6, CY + 30)])
    metal_shape(cv, nose_guard, (176, 170, 160), ch["trim"])
    rune = [(CX - 12, CY - 120), (CX, CY - 136), (CX + 12, CY - 120), (CX, CY - 104), (CX - 12, CY - 120)]
    cv.stroke(rune, 3.0, 3.0, ch["accent"])
    cv.soft(ell(CX, CY - 120, 18, 18), ch["accent"], 0.4, 5)


def rune_band(cv, ch):
    band = poly(ribbon(spline([(CX - 110, CY - 50), (CX, CY - 84), (CX + 110, CY - 50)], 8), 14, 14, 0))
    cv.shape(band, (70, 60, 64), 1.8)
    for k in range(-3, 4):
        x = CX + k * 28
        y = CY - 78 + abs(k) * 4
        cv.stroke([(x - 5, y - 4), (x + 5, y + 4)], 2.2, 2.2, ch["accent"])
        cv.stroke([(x + 5, y - 4), (x - 5, y + 4)], 2.2, 2.2, ch["accent"])
    cv.soft(band, ch["accent"], 0.25, 4)


def leaf_circlet(cv, ch):
    pts = spline([(CX - 104, CY - 60), (CX - 50, CY - 86), (CX, CY - 92), (CX + 50, CY - 86), (CX + 104, CY - 60)], 8)
    cv.stroke(pts, 5.0, 5.0, INK)
    cv.stroke(pts, 3.0, 3.0, (200, 220, 170))
    for i in range(1, 12):
        p = pts[int(i / 12 * (len(pts) - 1))]
        a = -0.8 + i / 12 * 1.6
        lm = ell(p[0] + math.sin(a) * 8, p[1] - 10, 6, 13, a)
        cv.shape(lm, (110, 196, 120) if i % 2 else (150, 220, 140), 1.4)
    cv.shape(ell(CX, CY - 100, 9, 9), ch["accent"], 1.6)
    cv.fill(ell(CX - 2.5, CY - 103, 2.5, 2.5), (255, 255, 255))


def horns(cv, ch, size=1.0, curl=1.0):
    for side in (-1, 1):
        base = (CX + side * 62, CY - 92)
        pts = spline([base, (base[0] + side * 40 * size, base[1] - 60 * size), (base[0] + side * 90 * size * curl, base[1] - 90 * size),
                      (base[0] + side * 128 * size * curl, base[1] - 70 * size)], 8)
        hm = poly(ribbon(pts, 34 * size, 2, 0.0, 0.8))
        cv.fill(hm, vgrad(ch.get("horn", (60, 50, 60)), mix(ch.get("horn", (60, 50, 60)), (255, 240, 220), 0.55), CY - 200, CY - 90))
        for k in range(1, 5):
            p = pts[int(k / 5 * (len(pts) - 1))]
            cv.stroke([(p[0] - 10, p[1] + 6), (p[0] + 8, p[1] - 6)], 1.6, 1.6, shade(ch.get("horn", (60, 50, 60)), 0.5), 0.8)
        cv.ink(hm, 2.2)


def hood(cv, ch, behind=True):
    c = ch["hood"]
    if behind:
        m = poly(spline([(CX - 170, CY + 160), (CX - 150, CY - 60), (CX - 90, CY - 150), (CX, CY - 170), (CX + 90, CY - 150),
                         (CX + 150, CY - 60), (CX + 170, CY + 160), (CX + 120, CY + 180), (CX - 120, CY + 180)], 8, True))
        cv.shape(m, tint_shadow(c, 0.55), 2.2)
    else:
        rim = poly(spline([(CX - 150, CY + 120), (CX - 140, CY - 50), (CX - 84, CY - 140), (CX, CY - 160), (CX + 84, CY - 140),
                           (CX + 140, CY - 50), (CX + 150, CY + 120), (CX + 112, CY + 110), (CX + 112, CY - 30), (CX + 60, CY - 106),
                           (CX, CY - 118), (CX - 60, CY - 106), (CX - 112, CY - 30), (CX - 112, CY + 110)], 8, True))
        cv.shape(rim, c, 2.2)
        cv.fill(m_and(rim, poly([(CX + 20, CY - 200), (CX + 200, CY - 200), (CX + 200, CY + 200), (CX + 60, CY + 200)])), tint_shadow(c))
        cv.stroke(spline([(CX - 126, CY + 80), (CX - 118, CY - 40), (CX - 70, CY - 124), (CX, CY - 140)], 6), 1.6, 0.4, shade(c, 0.55))


def beard(cv, ch, kind="full"):
    c = ch.get("beard_col", ch["hair"])
    if kind == "full":
        pts = spline([(CX - 96, CY + 10), (CX - 92, CY + 90), (CX - 60, CY + 170), (CX - 20, CY + 230), (CX, CY + 250), (CX + 20, CY + 230),
                      (CX + 60, CY + 170), (CX + 92, CY + 90), (CX + 96, CY + 10), (CX + 70, CY + 60), (CX + 34, CY + 84), (CX, CY + 88),
                      (CX - 34, CY + 84), (CX - 70, CY + 60)], 8, True)
    else:
        pts = spline([(CX - 70, CY + 60), (CX - 60, CY + 110), (CX - 30, CY + 140), (CX, CY + 150), (CX + 30, CY + 140), (CX + 60, CY + 110),
                      (CX + 70, CY + 60), (CX + 40, CY + 96), (CX, CY + 104), (CX - 40, CY + 96)], 8, True)
    m = poly(pts)
    cv.fill(m, vgrad(c, tint_shadow(c, 0.7), CY + 40, CY + 250))
    for k in range(-4, 5):
        cv.stroke(spline([(CX + k * 16, CY + 100), (CX + k * 18, CY + 160), (CX + k * 12, CY + 220)], 5), 1.4, 0.4, tint_shadow(c, 0.5), 0.6)
    cv.fill(m_and(m, poly(ribbon(spline([(CX - 80, CY + 80), (CX, CY + 120), (CX + 80, CY + 80)], 6), 10, 10, 0))), mix(c, (255, 255, 255), 0.4), 0.6)
    cv.ink(m, 2.2)
    if kind == "full":
        # mustache over the mouth line
        for side in (-1, 1):
            mm = poly(lock([(CX + side * 4, CY + 88), (CX + side * 30, CY + 92), (CX + side * 54, CY + 110)], 16, 2, 6, 0.3))
            cv.shape(mm, c, 1.8)
        # braided tip beads
        for side in (-1, 1):
            cv.shape(ell(CX + side * 26, CY + 246, 9, 7), ch["trim"], 1.6)


# ======================================================================================= non-human portraits
def treant(cv, ch, e, mouth_shape):
    bark, bark_d = (112, 84, 60), (70, 50, 38)
    bm = poly(spline([(CX - 150, 520), (CX - 140, CY + 80), (CX - 120, CY - 60), (CX - 70, CY - 140), (CX, CY - 160), (CX + 70, CY - 140),
                      (CX + 120, CY - 60), (CX + 140, CY + 80), (CX + 150, 520)], 8))
    cv.fill(bm, vgrad(bark, bark_d, CY - 160, 520))
    for k in range(-5, 6):
        x = CX + k * 26
        cv.stroke(spline([(x, CY - 140 + abs(k) * 10), (x + (k % 3 - 1) * 10, CY), (x - (k % 2) * 8, CY + 140), (x + 4, 520)], 6), 3.0, 1.0, bark_d, 0.8)
    cv.fill(m_and(bm, poly([(CX + 40, 0), (CX + 200, 0), (CX + 200, 520), (CX + 60, 520)])), tint_shadow(bark, 0.7), 0.7)
    cv.ink(bm, 2.4)
    # crown of leaves & blossoms
    import random
    r = random.Random(3)
    for i in range(34):
        a = math.pi * (1.0 + r.random())
        rr = r.uniform(110, 175)
        x, y = CX + math.cos(a) * rr, CY - 80 + math.sin(a) * rr * 0.7
        lm = ell(x, y, r.uniform(20, 34), r.uniform(14, 22), r.uniform(0, 3))
        col = mix((70, 150, 70), (130, 190, 80), r.random())
        cv.shape(lm, col, 1.6)
        cv.fill(m_and(lm, m_shift(lm, 6, 6)), tint_shadow(col, 0.72))
    for i in range(10):
        x, y = CX + r.uniform(-150, 150), CY - 150 + r.uniform(-30, 50)
        cv.shape(ell(x, y, 7, 7), (255, 205, 225), 1.2)
    # moss beard
    for k in range(-4, 5):
        x = CX + k * 18
        strand = lock([(x, CY + 150), (x + k * 2, CY + 200), (x - k, CY + 250 + abs(k) * -6)], 16, 2, 6, 0.3)
        cv.shape(poly(strand), (76, 112, 62) if k % 2 else (96, 134, 74), 1.4)
    # knot-hole eyes with spirit glow
    o = e["eye"]
    for side in (-1, 1):
        ex, ey = CX + side * 46, CY + 10
        if o <= 0.05:
            cv.stroke(spline([(ex - 20, ey + 4), (ex, ey - 8), (ex + 20, ey + 4)], 5), 4.0, 4.0, (40, 26, 20))
            continue
        hole = ell(ex, ey, 26, 18 * max(o, 0.4), side * -e["tilt"] * 0.4)
        cv.shape(hole, (36, 24, 18), 2.0)
        cv.soft(ell(ex, ey, 12 * e["pupil"], 10 * e["pupil"]), (190, 255, 160), 0.9, 5)
        cv.fill(ell(ex, ey, 6 * e["pupil"], 5 * e["pupil"]), (235, 255, 210))
        ri, ro, h = e["brow"]
        cv.stroke(spline([(ex - side * 30, ey - 26 - ri), (ex, ey - 36 - (ri + ro) * 0.4 - h), (ex + side * 34, ey - 28 - ro)], 5), 12, 6, bark_d)
    # mouth: a crack in the bark
    my = CY + 110
    sh = mouth_shape
    gap = {"line": 2, "firm": 2, "smile": 3, "frown": 3, "frown_s": 2, "smirk": 3, "wobble": 3}.get(sh, 10)
    if "o_" in sh or "shout" in sh or "open" in sh or "grit" in sh:
        gap = 14 if sh in ("o_l", "shout", "smile_open") else 9
    curve = 6 if "smile" in sh else (-6 if "frown" in sh else 0)
    top = spline([(CX - 40, my), (CX, my - curve - gap * 0.5), (CX + 40, my)], 6)
    bot = spline([(CX + 40, my), (CX, my - curve + gap * 0.5), (CX - 40, my)], 6)
    m = poly(top + bot)
    cv.fill(m, (30, 18, 14))
    if gap > 6:
        cv.fill(m_and(m, ell(CX, my, 26, gap * 0.4)), (120, 200, 110), 0.5)
    cv.ink(m, 1.8)


def golem(cv, ch, e, mouth_shape):
    st, st_d = (150, 146, 150), (92, 88, 98)
    body = poly(spline([(CX - 250, 520), (CX - 220, 400), (CX - 120, 350), (CX + 120, 350), (CX + 220, 400), (CX + 250, 520)], 6))
    cv.fill(body, vgrad(st, st_d, 350, 520))
    cv.ink(body, 2.4)
    # boulder shoulders with rune glow
    for side in (-1, 1):
        sm = poly(spline([(CX + side * 120, 360), (CX + side * 200, 330), (CX + side * 250, 380), (CX + side * 240, 450), (CX + side * 160, 440)], 6, True))
        cv.shape(sm, st, 2.2)
        cv.fill(m_and(sm, m_shift(sm, side * -12, 10)), tint_shadow(st, 0.7))
        cv.stroke(spline([(CX + side * 170, 360), (CX + side * 200, 390), (CX + side * 180, 420)], 4), 4, 4, ch["accent"])
    hm = poly(spline([(CX - 110, CY + 110), (CX - 120, CY - 40), (CX - 90, CY - 120), (CX, CY - 140), (CX + 90, CY - 120),
                      (CX + 120, CY - 40), (CX + 110, CY + 110), (CX, CY + 150)], 6, True))
    cv.fill(hm, vgrad(mix(st, (255, 255, 255), 0.12), st_d, CY - 140, CY + 150))
    # carved planes and cracks
    cv.fill(m_and(hm, poly([(CX + 30, CY - 160), (CX + 160, CY - 160), (CX + 160, CY + 160), (CX + 50, CY + 160)])), tint_shadow(st, 0.74))
    for pts in ([(CX - 80, CY - 100), (CX - 60, CY - 70), (CX - 70, CY - 40)], [(CX + 60, CY + 60), (CX + 80, CY + 90)], [(CX - 20, CY - 130), (CX - 6, CY - 100)]):
        cv.stroke(pts, 2.2, 0.6, (60, 56, 66))
    # moss and lichen
    cv.shape(ell(CX - 70, CY - 112, 30, 12, -0.4), (110, 150, 80), 1.6)
    cv.shape(ell(CX + 80, CY - 104, 20, 9, 0.5), (110, 150, 80), 1.6)
    cv.ink(hm, 2.4)
    # brow ridge + rune eyes
    ri, ro, hgt = e["brow"]
    o = e["eye"]
    for side in (-1, 1):
        ex, ey = CX + side * 46, CY + 4
        ridge = poly(ribbon(spline([(ex - side * 34, ey - 22 - ri), (ex, ey - 30 - (ri + ro) * 0.4 - hgt), (ex + side * 38, ey - 22 - ro)], 5), 16, 12, 0))
        cv.shape(ridge, mix(st, (255, 255, 255), 0.1), 2.0)
        if o <= 0.05:
            cv.stroke(spline([(ex - 18, ey + 4), (ex, ey - 4), (ex + 18, ey + 4)], 4), 4.0, 4.0, ch["accent"])
            continue
        slot = poly(spline([(ex - 22, ey), (ex - 8, ey - 9 * o + e["tilt"] * side * 6), (ex + 22, ey - 2), (ex + 8, ey + 9 * min(o, 1))], 4, True))
        cv.shape(slot, (40, 30, 30), 1.8)
        cv.soft(slot, ch["accent"], 0.9, 4)
        cv.fill(ell(ex, ey, 6 * e["pupil"], 4 * e["pupil"]), (255, 235, 190))
    # rune on the forehead
    cv.stroke([(CX, CY - 92), (CX, CY - 56)], 3.2, 3.2, ch["accent"])
    cv.stroke([(CX - 14, CY - 84), (CX, CY - 72), (CX + 14, CY - 84)], 3.2, 3.2, ch["accent"])
    cv.soft(ell(CX, CY - 74, 20, 26), ch["accent"], 0.35, 6)
    # mouth slab
    sh = mouth_shape
    gap = 3
    if any(k in sh for k in ("open", "o_", "shout", "grit")):
        gap = 16 if sh in ("o_l", "shout", "smile_open") else 9
    my = CY + 96
    mm = poly([(CX - 36, my - gap * 0.4), (CX + 36, my - gap * 0.4 + (4 if "smirk" in sh else 0)), (CX + 32, my + gap * 0.6), (CX - 32, my + gap * 0.6)])
    cv.shape(mm, (40, 30, 30), 2.0)
    if gap > 6:
        cv.soft(mm, ch["accent"], 0.6, 3)


# ======================================================================================= portrait
def paint(ch, expr, mouth_shape, preview_box=False):
    e = EXPR[expr]
    cv = Canvas()
    cv.sil = None
    background(cv, ch)
    bg_img = cv.img.copy()
    if ch.get("kind") == "treant":
        treant(cv, ch, e, mouth_shape)
        frame(cv, ch)
        return cv.result(FINAL)
    if ch.get("kind") == "golem":
        golem(cv, ch, e, mouth_shape)
        frame(cv, ch)
        return cv.result(FINAL)
    if ch.get("hood"):
        hood(cv, ch, True)
    back, front = hair_layers(ch)
    back_m = paint_hair(cv, ch, back, back=True)
    neck_and_shoulders(cv, ch)
    outfit(cv, ch, e)
    face = head(cv, ch, e)
    sil = [face]
    if ch.get("beard"):
        beard(cv, ch, ch["beard"])
    nose(cv, ch)
    blush(cv, ch, e.get("blush", 0.0) + ch.get("blush_base", 0.0))
    look = ch.get("look", (0.0, 0.0))
    for side in (-1, 1):
        eye(cv, ch, e, side, look)
    if ch.get("freckles"):
        import random
        r = random.Random(11)
        for i in range(14):
            side = -1 if i % 2 else 1
            cv.fill(ell(CX + side * r.uniform(28, 70), CY + r.uniform(52, 74), 1.8, 1.6), shade(ch["skin"], 0.72), 0.8)
    if ch.get("marks"):
        ch["marks"](cv, ch)
    if ch.get("glasses"):
        for side in (-1, 1):
            gm = m_sub(ell(CX + side * 44, CY + 40, 34, 26), ell(CX + side * 44, CY + 40, 30, 22))
            cv.fill(gm, ch["trim"])
            cv.fill(ell(CX + side * 44 - 12, CY + 30, 6, 4), (255, 255, 255), 0.5)
        cv.stroke([(CX - 12, CY + 34), (CX + 12, CY + 34)], 3.0, 3.0, ch["trim"])
    if ch.get("beard") != "full":
        mouth(cv, ch, mouth_shape)
    else:
        mouth(cv, ch, mouth_shape) if mouth_shape not in ("line", "firm", "frown", "frown_s", "smile", "smirk", "wobble") else None
    effects(cv, ch, e)
    front_m = paint_hair(cv, ch, front, cast_shadow_on=face)
    for side in (-1, 1):
        brow(cv, ch, e, side)        # anime convention: brows read through the fringe
    from PIL import ImageChops as IC
    diff = IC.difference(cv.img, bg_img).convert("L")
    cv.sil = m_hard(diff, 6).filter(__import__("PIL.ImageFilter", fromlist=["x"]).MinFilter(5))
    if ch.get("hood"):
        hood(cv, ch, False)
    if ch.get("horns"):
        horns(cv, ch, ch["horns"], ch.get("horn_curl", 1.0))
    for acc in ch.get("acc", []):
        acc(cv, ch)
    light_pass(cv, ch)
    frame(cv, ch)
    return cv.result(FINAL)


def light_pass(cv, ch):
    """Painterly finish: back rim light in the faction accent, warm key light from the upper left,
    cool falloff toward the lower right and a vignette."""
    import numpy as np
    arr = np.asarray(cv.img).astype(np.float32) / 255.0
    bg = np.array(ch["bg"][0], np.float32) / 255.0
    # silhouette = anything that differs strongly from the backdrop luminance
    yy, xx = np.mgrid[0:W, 0:W] / SS
    key = np.clip(1.0 - np.hypot(xx - 140, yy - 90) / 520.0, 0, 1)[..., None]
    warm = np.array([1.06, 1.02, 0.96], np.float32)
    cool = np.array([0.9, 0.9, 1.0], np.float32)
    arr = arr * (cool + (warm - cool) * key)
    vig = np.clip(1.0 - (np.hypot(xx - 256, yy - 236) / 420.0) ** 2.4, 0.66, 1.0)[..., None]
    arr = arr * vig
    cv.img = Image.fromarray((np.clip(arr, 0, 1) * 255).astype(np.uint8), "RGB")
    if cv.sil is not None:
        rim = m_sub(cv.sil, m_shift(cv.sil, -7, 5))
        cv.fill(m_blur(rim, 1.2), mix(ch["accent"], (255, 255, 255), 0.35), 0.55)


MOUTH_BOX = (CX - 48, CY + 66, CX + 48, CY + 140)    # crop region for talking frames (512-space)


def render_character(ch, exprs=None):
    d = os.path.join(OUT, ch["id"])
    os.makedirs(d, exist_ok=True)
    k = FINAL / 512
    box = tuple(int(v * k) for v in MOUTH_BOX)
    for ex in exprs or EXPR_ORDER:
        e = EXPR[ex]
        base = paint(ch, ex, e["mouth"])
        base.save(os.path.join(d, f"{ex}.png"), optimize=True)
        for i, ms in enumerate(e["talk"]):
            img = paint(ch, ex, ms)
            img.crop(box).save(os.path.join(d, f"{ex}_m{i + 1}.png"), optimize=True)
        print(" ", ch["id"], ex, flush=True)
    return box


if __name__ == "__main__":
    from portrait_cast import CAST
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if "--preview" in sys.argv:
        out = sys.argv[sys.argv.index("--preview") + 1]
        chars = [c for c in CAST if not args or c["id"] in args]
        exprs = EXPR_ORDER
        sheet = Image.new("RGB", (len(exprs) * 192, len(chars) * 192))
        for r, ch in enumerate(chars):
            for c, ex in enumerate(exprs):
                sheet.paste(paint(ch, ex, EXPR[ex]["mouth"]).resize((192, 192), Image.LANCZOS), (c * 192, r * 192))
        sheet.save(out)
        sys.exit(0)
    if "--one" in sys.argv:
        cid, ex, out = args[0], args[1], args[2]
        ch = [c for c in CAST if c["id"] == cid][0]
        mouth_s = EXPR[ex]["mouth"] if len(args) < 4 else args[3]
        paint(ch, ex, mouth_s).save(out)
        sys.exit(0)
    index = {"size": FINAL, "mouth_box": None, "expressions": EXPR_ORDER, "characters": {}}
    for ch in CAST:
        if args and ch["id"] not in args:
            continue
        box = render_character(ch)
        index["mouth_box"] = list(box)
        index["characters"][ch["id"]] = {"name": ch["name"], "title": ch.get("title", "")}
    if not args:
        with open(os.path.join(OUT, "index.json"), "w") as f:
            json.dump(index, f, indent=1)
    # import as lossy WebP (keeps the web build small); Godot fills in the rest on import
    for root, _, files in os.walk(OUT):
        for fn in files:
            if fn.endswith(".png"):
                ip = os.path.join(root, fn + ".import")
                if not os.path.exists(ip):
                    with open(ip, "w") as f:
                        f.write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=1\ncompress/lossy_quality=0.85\nmipmaps/generate=false\n')
