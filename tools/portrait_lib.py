"""Painting primitives for Loomfall's anime portraits.

Everything is authored in a 512 x 512 coordinate space and rasterised at SS x supersampling, then
downsampled, so polygon edges come out anti-aliased. Layers are filled through masks; `ink()` draws an
outline around a mask (dilate - mask), which gives every shape the hand-inked anime line.
"""
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageChops

SS = 3
SIZE = 512
W = SIZE * SS
INK = (34, 22, 38)


# ------------------------------------------------------------------ colour helpers
def rgb(c):
    if isinstance(c, str):
        c = c.lstrip("#")
        return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))
    return tuple(int(v) for v in c)


def mix(a, b, t):
    a, b = rgb(a), rgb(b)
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def shade(c, f):
    c = rgb(c)
    return tuple(max(0, min(255, int(v * f))) for v in c)


def tint_shadow(c, amount=0.62, cool=(70, 60, 120)):
    """Anime shadow colour: darker, shifted toward a cool violet."""
    return mix(shade(c, amount), cool, 0.22)


# ------------------------------------------------------------------ geometry
def spline(pts, n=10, closed=False):
    """Catmull-Rom spline through points."""
    P = [np.array(p, float) for p in pts]
    if len(P) < 2:
        return [tuple(p) for p in P]
    if closed:
        P = [P[-1]] + P + [P[0], P[1]]
    else:
        P = [P[0] * 2 - P[1]] + P + [P[-1] * 2 - P[-2]]
    out = []
    for i in range(1, len(P) - 2):
        p0, p1, p2, p3 = P[i - 1], P[i], P[i + 1], P[i + 2]
        for k in range(n):
            t = k / n
            t2, t3 = t * t, t * t * t
            v = 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3)
            out.append((float(v[0]), float(v[1])))
    if not closed:
        out.append(tuple(P[-2]))
    return out


def ellipse_pts(cx, cy, rx, ry, rot=0.0, n=48):
    out = []
    c, s = math.cos(rot), math.sin(rot)
    for i in range(n):
        a = i / n * math.tau
        x, y = math.cos(a) * rx, math.sin(a) * ry
        out.append((cx + x * c - y * s, cy + x * s + y * c))
    return out


def ribbon(spine, w0, w1=0.0, bulge=0.15, power=1.0):
    """Tapered ribbon polygon along a polyline (hair locks, horns, brows, lashes)."""
    n = len(spine)
    left, right = [], []
    for i, p in enumerate(spine):
        a = spine[max(i - 1, 0)]
        b = spine[min(i + 1, n - 1)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        L = math.hypot(dx, dy) or 1.0
        nx, ny = -dy / L, dx / L
        t = i / max(n - 1, 1)
        w = (w0 + (w1 - w0) * (t ** power)) * (1.0 + bulge * math.sin(t * math.pi))
        left.append((p[0] + nx * w * 0.5, p[1] + ny * w * 0.5))
        right.append((p[0] - nx * w * 0.5, p[1] - ny * w * 0.5))
    return left + right[::-1]


def lock(pts, w0, w1=0.0, n=10, bulge=0.2, power=1.0):
    return ribbon(spline(pts, n), w0, w1, bulge, power)


def mirror(pts, cx=256.0):
    return [(2 * cx - x, y) for x, y in pts]


# ------------------------------------------------------------------ masks
def new_mask():
    return Image.new("L", (W, W), 0)


def _sc(pts):
    return [(x * SS, y * SS) for x, y in pts]


def poly(pts, mask=None):
    m = mask or new_mask()
    ImageDraw.Draw(m).polygon(_sc(pts), fill=255)
    return m


def polys(list_of_pts):
    m = new_mask()
    d = ImageDraw.Draw(m)
    for pts in list_of_pts:
        d.polygon(_sc(pts), fill=255)
    return m


def ell(cx, cy, rx, ry, rot=0.0):
    return poly(ellipse_pts(cx, cy, rx, ry, rot))


def m_and(a, b):
    return ImageChops.multiply(a, b)


def m_or(*ms):
    out = ms[0]
    for m in ms[1:]:
        out = ImageChops.lighter(out, m)
    return out


def m_sub(a, b):
    return ImageChops.subtract(a, b)


def m_shift(m, dx, dy):
    return ImageChops.offset(m, int(dx * SS), int(dy * SS)).copy() if False else _shift(m, dx, dy)


def _shift(m, dx, dy):
    out = new_mask()
    out.paste(m, (int(dx * SS), int(dy * SS)))
    return out


def m_blur(m, r):
    box = m.getbbox()
    if not box:
        return m
    pad = int(r * SS * 3) + 2
    bx = (max(box[0] - pad, 0), max(box[1] - pad, 0), min(box[2] + pad, W), min(box[3] + pad, W))
    out = new_mask()
    out.paste(m.crop(bx).filter(ImageFilter.GaussianBlur(r * SS)), bx[:2])
    return out


def m_grow(m, r):
    k = int(r * SS) * 2 + 1
    if k < 3:
        return m
    return m.filter(ImageFilter.MaxFilter(min(k, 15))) if k <= 15 else _grow_big(m, k)


def _grow_big(m, k):
    out = m
    while k > 1:
        step = min(k, 15)
        out = out.filter(ImageFilter.MaxFilter(step))
        k -= step - 1
    return out


def m_scale(m, f):
    return m.point(lambda v: int(v * f))


def m_hard(m, thr=128):
    return m.point(lambda v: 255 if v >= thr else 0)


# ------------------------------------------------------------------ fills
def solid(c):
    return Image.new("RGB", (W, W), rgb(c))


def vgrad(c0, c1, y0, y1):
    """Vertical gradient image (c0 at y0, c1 at y1) in 512-space."""
    ys = np.clip((np.arange(W) / SS - y0) / max(y1 - y0, 1e-3), 0, 1)
    a, b = np.array(rgb(c0), float), np.array(rgb(c1), float)
    col = a[None, :] + (b - a)[None, :] * ys[:, None]
    arr = np.repeat(col[:, None, :], W, axis=1)
    return Image.fromarray(arr.astype(np.uint8), "RGB")


def rgrad(c0, c1, cx, cy, r):
    yy, xx = np.mgrid[0:W, 0:W] / SS
    d = np.clip(np.hypot(xx - cx, yy - cy) / r, 0, 1)[..., None]
    a, b = np.array(rgb(c0), float), np.array(rgb(c1), float)
    arr = a + (b - a) * d
    return Image.fromarray(arr.astype(np.uint8), "RGB")


class Canvas:
    def __init__(self, bg=(20, 16, 30)):
        self.img = solid(bg)
        self.sil = None

    def fill(self, mask, fill, alpha=1.0):
        box = mask.getbbox()
        if not box:
            return
        mk = mask.crop(box)
        if alpha < 1.0:
            mk = m_scale(mk, alpha)
        if isinstance(fill, Image.Image):
            src = fill.crop(box)
        else:
            src = Image.new("RGB", mk.size, rgb(fill))
        region = self.img.crop(box)
        self.img.paste(Image.composite(src, region, mk), box[:2])

    def ink(self, mask, width=2.2, color=INK, alpha=1.0):
        box = mask.getbbox()
        if not box:
            return
        pad = int(width * SS) + 4
        bx = (max(box[0] - pad, 0), max(box[1] - pad, 0), min(box[2] + pad, W), min(box[3] + pad, W))
        mk = mask.crop(bx)
        edge = ImageChops.subtract(m_grow(mk, width), mk)
        if alpha < 1.0:
            edge = m_scale(edge, alpha)
        region = self.img.crop(bx)
        self.img.paste(Image.composite(Image.new("RGB", mk.size, rgb(color)), region, edge), bx[:2])

    def shape(self, mask, fill, width=2.2, color=INK):
        """Fill + outline in one go."""
        self.fill(mask, fill)
        if width > 0:
            self.ink(mask, width, color)

    def stroke(self, pts, w0, w1=None, color=INK, alpha=1.0, power=1.0):
        w1 = w0 if w1 is None else w1
        m = poly(ribbon(pts, w0, w1, 0.0, power))
        # round caps
        d = ImageDraw.Draw(m)
        for (x, y), w in ((pts[0], w0), (pts[-1], w1)):
            r = w * 0.5 * SS
            if r > 0.5:
                d.ellipse((x * SS - r, y * SS - r, x * SS + r, y * SS + r), fill=255)
        self.fill(m, color, alpha)

    def soft(self, mask, color, alpha=0.5, blur=6):
        self.fill(m_blur(mask, blur), color, alpha)

    def result(self, size=SIZE):
        return self.img.resize((size, size), Image.LANCZOS)
