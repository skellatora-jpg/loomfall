"""Crystal Tortoise (neutral creep): mossy domed shell studded with ley crystals, leathery limbs."""
from math import cos, pi, sin
import quad

TRIS, TEX = 2400, 512


def build(u):
    P = u.part
    u.color("shell", (0.46, 0.42, 0.32), "stone")
    u.color("shell_dk", (0.34, 0.26, 0.18), "stone")
    u.color("moss", (0.38, 0.56, 0.26), "cloth")
    u.color("hide", (0.44, 0.52, 0.36), "skin")
    u.color("hide_dk", (0.3, 0.36, 0.26), "matte")
    leg, half = quad.setup(u, 1.9, 0.7, 0.55, 0.85, 0.8, (0, -0.1, -1.2), tail=False)
    P("body", "shell", "hemi", (2.4, 1.6, 2.6), (0, -0.15, 0), seg_n=16)
    P("body", "shell_dk", "cyl", (2.5, 0.18, 2.7), (0, -0.12, 0), bevel=0.04, seg_n=16)
    P("body", "hide_dk", "cyl", (2.2, 0.12, 2.4), (0, -0.25, 0), seg_n=14)
    for k in range(8):                                                   # scute plates (painted)
        a = k * 2 * pi / 8
        P("body", "shell_dk", "box", (0.04, 0.5, 0.04), (cos(a) * 0.9, 0.15, sin(a) * 1.0), (0, -a, 0.9), detail=True)
    for k in range(6):
        a = k * 2 * pi / 6 + 0.4
        P("body", "moss", "sph", (0.6, 0.18, 0.5), (cos(a) * 0.62, 0.42, sin(a) * 0.7), (0.3 * sin(a), 0, -0.3 * cos(a)), seg_n=8)
    for i in range(7):
        a = i * 2 * pi / 7
        h = 0.6 + (i % 3) * 0.2
        P("body", "glow", "cone", (0.22, h, 0.22), (cos(a) * 0.5, 0.35 + h * 0.4, sin(a) * 0.55), (sin(a) * 0.4, 0, -cos(a) * 0.4), seg_n=6)
    P("body", "glow", "cone", (0.34, 1.0, 0.34), (0, 0.95, 0), seg_n=6)
    hy, hz = -0.1, -1.2
    P("head", "hide", "cyl", (0.4, 0.5, 0.42), (0, hy + 0.0, hz + 0.18), (-1.3, 0, 0), seg_n=10)
    P("head", "hide", "sph", (0.48, 0.42, 0.62), (0, hy + 0.04, hz - 0.18), seg_n=12)
    P("head", "hide_dk", "box", (0.46, 0.04, 0.1), (0, hy - 0.06, hz - 0.44), bevel=0.02)
    P("head", "ink", "sph", (0.09, 0.09, 0.05), (0.15, hy + 0.12, hz - 0.43), seg_n=8, mirror=True)
    P("head", "white", "sph", (0.03, 0.03, 0.02), (0.16, hy + 0.14, hz - 0.455), seg_n=6, detail=True, mirror=True)
    P("head", "hide_dk", "sph", (0.04, 0.04, 0.04), (0.06, hy + 0.06, hz - 0.49), seg_n=6, detail=True, mirror=True)
    u.tip("head", (0, hy, hz - 0.45))
    x, z = leg[0], leg[2]
    P("uleg", "hide", "cyl", (0.36, half + 0.1, 0.36), (x, -half * 0.5, z), taper=1.1, seg_n=10)
    P("lleg", "hide", "cyl", (0.32, half, 0.32), (x, -half * 1.5, z), taper=1.25, seg_n=10)
    P("lleg", "hide_dk", "sph", (0.4, 0.14, 0.44), (x, -0.55, z - 0.04), seg_n=10)
    for k in (-1, 0, 1):
        P("lleg", "white", "cone", (0.05, 0.08, 0.05), (x + k * 0.11, -0.57, z - 0.24), (-1.5, 0, 0), seg_n=4)
