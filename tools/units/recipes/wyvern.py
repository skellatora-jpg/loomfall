"""Ley Wyvern (flyer; also the Astral Dragon at scale): sleek scaled body, cream belly plates,
crystal dorsal spines, broad membrane wings with glowing veins."""
from math import pi
import quad


def strip(a, b, w):
    """Tapered strip outline from a to b (x, z), width w at a, w*0.4 at b."""
    dx, dz = b[0] - a[0], b[1] - a[1]
    n = (dx * dx + dz * dz) ** 0.5
    px, pz = -dz / n, dx / n
    return [(a[0] + px * w / 2, a[1] + pz * w / 2), (b[0] + px * w * 0.2, b[1] + pz * w * 0.2),
            (b[0] - px * w * 0.2, b[1] - pz * w * 0.2), (a[0] - px * w / 2, a[1] - pz * w / 2)]

TRIS, TEX = 3400, 1024


def build(u):
    P = u.part
    u.color("scale", (0.4, 0.55, 0.8), "metal")
    u.color("scale_dk", (0.22, 0.3, 0.5), "matte")
    u.color("belly", (0.9, 0.9, 0.95), "skin")
    u.color("membrane", (0.34, 0.54, 0.9), "cloth")
    u.color("horn", (0.92, 0.9, 0.82), "matte")
    leg, half = quad.setup(u, 1.6, 1.0, 0.8, 0.2475, 0.56, (0, 0.15, -0.75))
    P("body", "scale", "sph", (0.88, 0.62, 1.6), (0, 0, 0), seg_n=14)
    P("body", "belly", "sph", (0.66, 0.4, 1.2), (0, -0.12, 0.02), seg_n=12)
    for k in range(6):
        P("body", "scale_dk", "box", (0.5, 0.02, 0.04), (0, -0.3, -0.4 + k * 0.16), (0.1, 0, 0), detail=True)
    for i in range(5):
        P("body", "glow", "cone", (0.1, 0.32 - i * 0.03, 0.18), (0, 0.32, -0.5 + i * 0.25), (0.4, 0, 0), seg_n=4)
    # wings: bat-wing membrane outline (plate), arm and finger bones as tapered strips, painted veins.
    # Authored for the right wing (+x) in hips space; mirror=True makes the left.
    wing = [(0.25, -0.3), (1.4, -0.48), (2.85, -0.12), (2.3, 0.3), (2.05, 0.78), (1.62, 0.44),
            (1.15, 0.98), (0.82, 0.55), (0.3, 0.72)]
    tilt = (0, 0, -0.12)
    P("body", "membrane", "plate", (1, 0.04, 1), (0, 0.5, 0), tilt, pts=wing, mirror=True)
    for a, b2, w, reg in (((0.2, -0.3), (1.4, -0.48), 0.13, "scale_dk"), ((1.4, -0.48), (2.85, -0.12), 0.09, "scale_dk"),
                          ((1.4, -0.48), (2.05, 0.78), 0.05, "scale_dk"), ((1.4, -0.48), (1.15, 0.98), 0.05, "scale_dk")):
        P("body", reg, "plate", (1, 0.08, 1), (0, 0.52, 0), tilt, pts=strip(a, b2, w), mirror=True)
    for b2 in ((2.4, 0.2), (1.85, 0.6), (0.9, 0.7)):
        P("body", "glow", "plate", (1, 0.06, 1), (0, 0.53, 0), tilt, pts=strip((1.4, -0.48), b2, 0.025), detail=True, mirror=True)
    P("body", "horn", "cone", (0.08, 0.22, 0.08), (1.4, 0.4, -0.52), (-pi / 2, 0, 0), seg_n=6, mirror=True)
    hy, hz = 0.15, -0.75
    P("head", "scale", "cyl", (0.22, 0.82, 0.24), (0, hy + 0.3, hz - 0.15), (-0.6, 0, 0), taper=0.7, seg_n=10)
    P("head", "belly", "cyl", (0.14, 0.7, 0.14), (0, hy + 0.26, hz - 0.22), (-0.6, 0, 0), taper=0.7, seg_n=8)
    P("head", "scale", "sph", (0.32, 0.27, 0.58), (0, hy + 0.66, hz - 0.45), seg_n=12)
    P("head", "belly", "sph", (0.23, 0.12, 0.42), (0, hy + 0.56, hz - 0.55), seg_n=10)
    P("head", "glow", "sph", (0.08, 0.05, 0.04), (0.1, hy + 0.72, hz - 0.6), (0, 0, 0.3), seg_n=6, mirror=True)
    P("head", "ink", "sph", (0.03, 0.03, 0.03), (0.05, hy + 0.66, hz - 0.73), seg_n=5, detail=True, mirror=True)
    for sx in (-1, 1):
        P("head", "horn", "cone", (0.07, 0.4, 0.07), (sx * 0.1, hy + 0.82, hz - 0.28), (1.0, 0, sx * -0.3), seg_n=6)
        P("head", "glow", "cone", (0.04, 0.2, 0.04), (sx * 0.16, hy + 0.66, hz - 0.3), (1.3, 0, sx * -0.8), seg_n=4)
    u.tip("head", (0, hy + 0.6, hz - 0.7))
    P("tail", "scale", "cyl", (0.18, 1.6, 0.18), (0, 0.0, 1.6), (pi / 2 + 0.2, 0, 0), taper=0.2, seg_n=10)
    P("tail", "glow", "cone", (0.16, 0.42, 0.16), (0, -0.2, 2.5), (pi / 2 + 0.2, 0, 0), seg_n=4)
    P("tail", "membrane", "box", (0.4, 0.03, 0.3), (0, -0.15, 2.3), (0.2, 0, 0), bevel=0.01)
    x, z = leg[0], leg[2]
    P("uleg", "scale", "cyl", (0.26, half + 0.1, 0.3), (x, -half * 0.5, z), taper=0.75, seg_n=10)
    P("lleg", "scale_dk", "cyl", (0.15, half, 0.15), (x, -half * 1.5, z), taper=0.85, seg_n=8)
    for k in (-1, 0, 1):
        P("lleg", "horn", "cone", (0.04, 0.12, 0.04), (x + k * 0.05, -0.78, z - 0.08), (-1.4, 0, 0), seg_n=4)
