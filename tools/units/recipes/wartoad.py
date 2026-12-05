"""Mirefang War-Toad: squat warty toad with saddle, team banner and a goblin rider holding the reins."""
from math import cos, pi, sin
import random
import quad

TRIS, TEX = 3200, 1024


def build(u):
    P = u.part
    u.color("toad", (0.46, 0.62, 0.3), "skin")
    u.color("belly", (0.9, 0.84, 0.6), "skin")
    u.color("wart", (0.86, 0.46, 0.2), "skin")
    u.color("gob", (0.5, 0.68, 0.32), "skin")
    u.color("rusty", (0.55, 0.38, 0.28), "metal")
    u.color("wood_dk", (0.3, 0.19, 0.11), "wood")
    u.color("eye_y", (1.0, 0.82, 0.22), "glow")
    leg, half = quad.setup(u, 1.6, 0.8, 0.65, 0.7, 0.56, (0, 0.05, -0.75), tail=False)
    P("body", "toad", "sph", (1.75, 1.05, 1.8), (0, 0.05, 0.05), seg_n=16)
    P("body", "belly", "sph", (1.4, 0.6, 1.5), (0, -0.25, -0.05), seg_n=14)
    rnd = random.Random(7)
    for i in range(16):
        a = rnd.random() * 2 * pi
        P("body", "toad", "sph", (0.14, 0.09, 0.14), (cos(a) * 0.64, 0.33 + rnd.random() * 0.12, sin(a) * 0.72), seg_n=6, detail=i % 2 == 0)
    for k in range(3):
        P("body", "wart", "sph", (0.2, 0.09, 0.2), (-0.3 + k * 0.3, 0.42, 0.48), seg_n=8)
    # saddle + team cloth
    P("body", "leather", "box", (0.9, 0.14, 0.8), (0, 0.56, 0.05), bevel=0.05)
    P("body", "team", "box", (1.06, 0.06, 0.34), (0, 0.5, 0.05), (0, 0, 0), bevel=0.02)
    P("body", "team", "box", (0.04, 0.4, 0.34), (0.53, 0.32, 0.05), bevel=0.015, mirror=True)
    P("body", "wood_dk", "box", (0.7, 0.3, 0.08), (0, 0.7, 0.42), bevel=0.03)
    P("body", "rusty", "torus", (0.16, 0.16, 0.04), (0.38, 0.55, -0.32), (pi / 2, 0, 0), ring=0.3, seg_n=8, mirror=True)
    # goblin rider
    P("body", "leather_dk", "cyl", (0.4, 0.44, 0.32), (0, 0.9, 0.05), taper=0.85, bevel=0.03, seg_n=10)
    P("body", "rusty", "box", (0.44, 0.1, 0.34), (0, 0.74, 0.05), bevel=0.03)
    P("body", "team", "torus", (0.36, 0.08, 0.3), (0, 1.1, 0.05), ring=0.3, seg_n=10)
    P("body", "gob", "sph", (0.34, 0.3, 0.32), (0, 1.25, 0.02), seg_n=12)
    P("body", "gob", "cone", (0.07, 0.12, 0.07), (0, 1.22, -0.17), (-pi / 2, 0, 0), seg_n=6)
    for sx in (-1, 1):
        P("body", "gob", "cone", (0.06, 0.32, 0.14), (sx * 0.24, 1.27, 0.03), (0.15, 0, sx * -1.35), seg_n=5)
        P("body", "eye_y", "sph", (0.07, 0.07, 0.03), (sx * 0.07, 1.28, -0.14), seg_n=6)
        P("body", "gob", "cyl", (0.1, 0.34, 0.1), (sx * 0.22, 0.92, -0.12), (-0.9, 0, 0), seg_n=8)
    P("body", "rusty", "hemi", (0.36, 0.18, 0.36), (0, 1.36, 0.02), seg_n=12)
    P("body", "leather_dk", "cyl", (0.02, 0.6, 0.02), (0.18, 0.78, -0.42), (1.1, 0, 0), seg_n=4, mirror=True)  # reins
    # banner
    P("body", "wood_dk", "cyl", (0.06, 1.6, 0.06), (0.28, 1.25, 0.32), seg_n=8)
    P("body", "team", "box", (0.04, 0.56, 0.46), (0.28, 1.72, 0.55), bevel=0.01)
    P("body", "white", "sph", (0.05, 0.16, 0.16), (0.25, 1.74, 0.55), seg_n=8, detail=True)
    P("body", "gold", "cone", (0.08, 0.2, 0.08), (0.28, 2.1, 0.32), seg_n=6)
    # head: wide mouth, bulging eyes
    hy, hz = 0.05, -0.75
    P("head", "toad", "sph", (1.2, 0.55, 0.8), (0, hy + 0.02, hz - 0.2), seg_n=14)
    P("head", "belly", "sph", (1.1, 0.3, 0.6), (0, hy - 0.16, hz - 0.26), seg_n=12)
    P("head", "ink", "box", (0.9, 0.035, 0.06), (0, hy - 0.05, hz - 0.58), (0, 0, 0))
    P("head", "toad", "sph", (0.28, 0.28, 0.28), (0.36, hy + 0.24, hz - 0.3), seg_n=10, mirror=True)
    P("head", "eye_y", "sph", (0.2, 0.2, 0.12), (0.37, hy + 0.27, hz - 0.41), seg_n=10, mirror=True)
    P("head", "ink", "sph", (0.06, 0.14, 0.04), (0.37, hy + 0.27, hz - 0.47), seg_n=6, mirror=True)
    u.tip("head", (0, hy, hz - 0.55))
    x, z = leg[0], leg[2]
    P("uleg", "toad", "cyl", (0.32, half + 0.08, 0.32), (x, -half * 0.5, z), taper=0.9, seg_n=10)
    P("lleg", "toad", "cyl", (0.22, half, 0.22), (x, -half * 1.5, z), taper=1.1, seg_n=10)
    P("lleg", "toad", "sph", (0.44, 0.1, 0.46), (x, -0.64, z - 0.12), seg_n=10)
    for k in (-1, 0, 1):
        P("lleg", "belly", "sph", (0.09, 0.07, 0.09), (x + k * 0.14, -0.64, z - 0.34), seg_n=6)
