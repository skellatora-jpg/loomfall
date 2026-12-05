"""Crystal Stag (wildlife): lean deer with a pale belly, white throat ruff and glowing crystal antlers."""
from math import pi
import quad

TRIS, TEX = 2000, 512


def build(u):
    P = u.part
    u.color("hide", (0.72, 0.5, 0.32), "hair")
    u.color("hide_lt", (0.95, 0.88, 0.76), "hair")
    u.color("hoof", (0.2, 0.16, 0.14), "matte")
    leg, half = quad.setup(u, 1.3, 1.05, 0.95, 0.19, 0.455, (0, 0.1, -0.585))
    # body
    P("body", "hide", "sph", (0.62, 0.66, 1.3), (0, 0.02, 0), seg_n=14)
    P("body", "hide", "sph", (0.56, 0.6, 0.6), (0, 0.06, -0.38), seg_n=12)                 # chest
    P("body", "hide", "sph", (0.58, 0.56, 0.56), (0, 0.06, 0.4), seg_n=12)                 # haunch
    P("body", "hide_lt", "sph", (0.46, 0.34, 1.0), (0, -0.16, 0.0), seg_n=12)              # belly
    for k in range(5):
        P("body", "hide_lt", "sph", (0.06, 0.06, 0.06), (0.2, 0.18 - k * 0.03, -0.3 + k * 0.17), seg_n=6, detail=True, mirror=True)
    # head: neck, muzzle, ears, antlers
    hx, hy, hz = 0, 0.1, -0.585
    P("head", "hide", "cyl", (0.24, 0.62, 0.28), (0, hy + 0.25, hz - 0.12), (-0.5, 0, 0), taper=0.8, seg_n=10)
    P("head", "hide_lt", "sph", (0.3, 0.36, 0.22), (0, hy + 0.12, hz - 0.18), seg_n=10)          # throat ruff
    P("head", "hide", "sph", (0.27, 0.28, 0.44), (0, hy + 0.55, hz - 0.36), seg_n=12)
    P("head", "hide_lt", "sph", (0.18, 0.16, 0.24), (0, hy + 0.49, hz - 0.54), seg_n=10)
    P("head", "ink", "sph", (0.07, 0.05, 0.05), (0, hy + 0.52, hz - 0.66), seg_n=6)
    P("head", "ink", "sph", (0.08, 0.09, 0.05), (0.11, hy + 0.6, hz - 0.46), seg_n=8, mirror=True)
    P("head", "white", "sph", (0.025, 0.025, 0.02), (0.12, hy + 0.62, hz - 0.485), seg_n=6, detail=True, mirror=True)
    P("head", "hide", "cone", (0.1, 0.24, 0.06), (0.17, hy + 0.66, hz - 0.26), (0, 0, -1.0), seg_n=6, mirror=True)
    for sx in (-1, 1):
        P("head", "glow", "cone", (0.07, 0.6, 0.07), (sx * 0.12, hy + 0.92, hz - 0.28), (-0.15, 0, sx * -0.45), seg_n=6)
        P("head", "glow", "cone", (0.05, 0.34, 0.05), (sx * 0.27, hy + 1.06, hz - 0.3), (0.2, 0, sx * -1.0), seg_n=5)
        P("head", "glow", "cone", (0.05, 0.3, 0.05), (sx * 0.16, hy + 1.1, hz - 0.18), (0.6, 0, sx * -0.2), seg_n=5)
        P("head", "glow", "cone", (0.04, 0.22, 0.04), (sx * 0.2, hy + 0.84, hz - 0.42), (-0.9, 0, sx * -0.3), seg_n=5)
    u.tip("head", (0, hy + 0.5, hz - 0.6))
    # tail
    P("tail", "hide_lt", "sph", (0.14, 0.22, 0.12), (0, 0.12, 0.7), (0.4, 0, 0), seg_n=8)
    # legs
    x, z = leg[0], leg[2]
    P("uleg", "hide", "cyl", (0.17, half + 0.1, 0.2), (x, -half * 0.5, z), taper=0.7, seg_n=10)
    P("uleg", "hide", "sph", (0.2, 0.26, 0.24), (x, -0.04, z), seg_n=8)
    P("lleg", "hide", "cyl", (0.09, half, 0.09), (x, -half * 1.5, z), taper=0.9, seg_n=8)
    P("lleg", "hide_lt", "sph", (0.1, 0.1, 0.1), (x, -half, z), seg_n=6)
    P("lleg", "hoof", "cyl", (0.11, 0.1, 0.13), (x, -0.9, z - 0.01), taper=0.8, bevel=0.01, seg_n=8)
