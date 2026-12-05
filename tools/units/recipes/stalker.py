"""Shade Stalker (wild predator): lean violet panther with ink-black mask, spectral back crests
and glowing eyes."""
import quad

TRIS, TEX = 2000, 512


def build(u):
    P = u.part
    u.color("fur", (0.28, 0.23, 0.38), "hair")
    u.color("fur_dk", (0.12, 0.1, 0.18), "hair")
    u.color("claw", (0.88, 0.84, 0.76), "matte")
    u.color("glow", (0.75, 0.45, 1.0), "glow")
    leg, half = quad.setup(u, 1.5, 0.75, 0.7, 0.225, 0.525, (0, 0.1, -0.675))
    P("body", "fur", "sph", (0.7, 0.5, 1.5), (0, 0.0, 0), seg_n=14)
    P("body", "fur", "sph", (0.66, 0.52, 0.6), (0, 0.04, -0.42), seg_n=12)
    P("body", "fur_dk", "sph", (0.5, 0.3, 1.1), (0, -0.12, 0.02), seg_n=12)
    P("body", "fur_dk", "box", (0.16, 0.05, 1.2), (0, 0.24, 0.0), bevel=0.02)
    for i in range(4):
        P("body", "glow", "cone", (0.06, 0.24, 0.16), (0, 0.33, -0.4 + i * 0.25), (0.35, 0, 0), seg_n=4)
    for k in range(4):
        P("body", "fur_dk", "box", (0.04, 0.24, 0.02), (0.33, 0.04, -0.3 + k * 0.2), (0, 0, 0.25), detail=True, mirror=True)
    hy, hz = 0.1, -0.675
    P("head", "fur", "sph", (0.42, 0.36, 0.48), (0, hy + 0.05, hz - 0.22), seg_n=12)
    P("head", "fur_dk", "sph", (0.28, 0.2, 0.3), (0, hy - 0.02, hz - 0.46), seg_n=10)
    P("head", "ink", "sph", (0.1, 0.06, 0.06), (0, hy + 0.02, hz - 0.61), seg_n=6)
    P("head", "glow", "sph", (0.1, 0.06, 0.05), (0.1, hy + 0.11, hz - 0.43), (0, 0, 0.25), seg_n=8, mirror=True)
    P("head", "fur", "cone", (0.13, 0.22, 0.07), (0.13, hy + 0.27, hz - 0.15), (0, 0, -0.3), seg_n=4, mirror=True)
    P("head", "claw", "cone", (0.04, 0.12, 0.04), (0.07, hy - 0.11, hz - 0.54), (3.14, 0, 0), seg_n=5, mirror=True)
    u.tip("head", (0, hy, hz - 0.6))
    P("tail", "fur", "cyl", (0.1, 0.9, 0.1), (0, 0.1, 0.75 + 0.45), (1.97, 0, 0), taper=0.4, seg_n=8)
    P("tail", "glow", "sph", (0.12, 0.2, 0.12), (0, -0.07, 1.6), (1.97, 0, 0), seg_n=8)
    x, z = leg[0], leg[2]
    P("uleg", "fur", "cyl", (0.2, half + 0.1, 0.22), (x, -half * 0.5, z), taper=0.75, seg_n=10)
    P("lleg", "fur_dk", "cyl", (0.11, half, 0.11), (x, -half * 1.5, z), taper=0.95, seg_n=8)
    P("lleg", "fur_dk", "sph", (0.16, 0.09, 0.2), (x, -0.67, z - 0.04), seg_n=8)
    for k in (-1, 0, 1):
        P("lleg", "claw", "cone", (0.03, 0.08, 0.03), (x + k * 0.045, -0.68, z - 0.15), (-1.5, 0, 0), seg_n=4)
