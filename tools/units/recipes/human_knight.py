"""Crested Knight (Sun-Crested Orders): chunky plate, great helm with sun-crest and plume,
layered pauldrons, team tabard, tower shield, arming sword. Rank-and-file budget."""
from math import pi

TRIS = 2500
TEX = 512


def build(u):
    P = u.part
    # ---------------------------------------------------------------- pelvis (hip pivot)
    P("pelvis", "chain", "cyl", (0.46, 0.22, 0.38), (0, -0.15, 0), seg_n=12)
    P("pelvis", "steel", "cyl", (0.58, 0.24, 0.46), (0, -0.04, 0), taper=0.82, bevel=0.02, seg_n=11)
    P("pelvis", "leather_dk", "cyl", (0.52, 0.11, 0.42), (0, 0.08, 0), bevel=0.015, seg_n=11)
    P("pelvis", "gold", "box", (0.13, 0.1, 0.05), (0, 0.08, -0.215), bevel=0.012)
    for z, rx in ((-0.235, 0.1), (0.225, -0.1)):            # tabard front & back
        P("pelvis", "team", "box", (0.28, 0.5, 0.035), (0, -0.16, z), (rx, 0, 0), bevel=0.01)
        P("pelvis", "gold", "box", (0.3, 0.04, 0.045), (0, -0.4, z + (0.02 if z < 0 else -0.02)), (rx, 0, 0), bevel=0.01)
    # ---------------------------------------------------------------- torso (spine pivot)
    P("torso", "steel_dk", "cyl", (0.46, 0.2, 0.38), (0, 0.2, 0), bevel=0.02, seg_n=11)
    P("torso", "steel", "sph", (0.62, 0.5, 0.48), (0, 0.44, 0.0), seg_n=12)
    P("torso", "steel", "sph", (0.44, 0.34, 0.2), (0, 0.42, -0.16), seg_n=11)          # breastplate swell
    P("torso", "gold", "cyl", (0.17, 0.035, 0.17), (0, 0.45, -0.255), (pi / 2, 0, 0), bevel=0.01, seg_n=12)
    P("torso", "glow", "sph", (0.07, 0.07, 0.04), (0, 0.45, -0.275), seg_n=8)
    for ang in (0.0, pi / 4):                                                         # sun star
        P("torso", "gold", "box", (0.3, 0.035, 0.02), (0, 0.45, -0.25), (0, 0, ang), bevel=0.008)
        P("torso", "gold", "box", (0.035, 0.3, 0.02), (0, 0.45, -0.25), (0, 0, ang), bevel=0.008)
    P("torso", "steel", "cyl", (0.34, 0.1, 0.3), (0, 0.65, 0), bevel=0.02, seg_n=12)    # gorget
    P("torso", "gold", "torus", (0.36, 0.06, 0.32), (0, 0.62, 0), ring=0.22, seg_n=11)
    # pauldrons: three overlapping lames with gold rims
    P("torso", "steel", "hemi", (0.46, 0.34, 0.46), (0.33, 0.6, 0), (0, 0, -0.35), seg_n=11, mirror=True)
    P("torso", "gold", "torus", (0.47, 0.07, 0.47), (0.33, 0.6, 0), (0, 0, -0.35), ring=0.16, seg_n=12, mirror=True)
    P("torso", "steel_dk", "hemi", (0.44, 0.28, 0.44), (0.37, 0.51, 0), (0, 0, -0.62), seg_n=12, mirror=True)
    P("torso", "steel", "hemi", (0.4, 0.22, 0.4), (0.4, 0.43, 0), (0, 0, -0.85), seg_n=12, mirror=True)
    P("torso", "gold", "cone", (0.04, 0.14, 0.2), (0.37, 0.78, 0), (0, 0, -0.35), seg_n=4, mirror=True)   # pauldron fin
    # ---------------------------------------------------------------- head (neck pivot)
    hy = 0.86
    P("head", "steel", "sph", (0.46, 0.48, 0.48), (0, hy, 0.01), seg_n=12)
    P("head", "steel", "box", (0.36, 0.28, 0.12), (0, hy - 0.06, -0.17), bevel=0.035)
    P("head", "ink", "box", (0.32, 0.045, 0.05), (0, hy - 0.0, -0.225))
    P("head", "glow", "box", (0.075, 0.03, 0.03), (0.075, hy, -0.245), mirror=True)
    P("head", "steel_dk", "box", (0.045, 0.14, 0.05), (0, hy - 0.12, -0.235), bevel=0.01)
    for k in range(3):                                                              # breaths
        P("head", "ink", "box", (0.05, 0.012, 0.02), (0.09, hy - 0.09 - k * 0.035, -0.235), mirror=True)
    P("head", "gold", "torus", (0.5, 0.09, 0.5), (0, hy + 0.05, 0.01), ring=0.16, seg_n=12)
    P("head", "gold", "cone", (0.05, 0.3, 0.36), (0, hy + 0.28, 0.02), (-0.25, 0, 0), seg_n=4)  # sun crest fin
    P("head", "team", "sph", (0.13, 0.22, 0.48), (0, hy + 0.3, 0.14), (0.35, 0, 0), seg_n=10)  # plume
    P("head", "team", "sph", (0.11, 0.18, 0.34), (0, hy + 0.17, 0.38), (1.0, 0, 0), seg_n=10)
    P("head", "gold", "cone", (0.03, 0.2, 0.1), (0.24, hy + 0.12, 0.06), (-0.7, 0, -0.5), seg_n=4, mirror=True)  # swept wings
    # ---------------------------------------------------------------- arms
    for s, n in ((-1, "l"), (1, "r")):
        x = s * 0.33
        P("uarm_" + n, "chain", "cyl", (0.18, 0.3, 0.18), (x, 0.42, 0), seg_n=10)
        P("uarm_" + n, "steel", "sph", (0.2, 0.18, 0.2), (x, 0.27, 0.0), seg_n=10)          # couter
        P("arm_" + n, "steel", "cyl", (0.18, 0.26, 0.18), (x, 0.13, 0), taper=1.2, bevel=0.015, seg_n=10)
        P("arm_" + n, "gold", "cyl", (0.21, 0.05, 0.21), (x, 0.03, 0), bevel=0.01, seg_n=10)
        P("arm_" + n, "steel_dk", "box", (0.18, 0.15, 0.19), (x, -0.05, -0.01), bevel=0.04)  # gauntlet
    # sword (right hand at y -0.04)
    hx, hy2 = 0.33, -0.04
    P("arm_r", "leather", "cyl", (0.055, 0.24, 0.055), (hx, hy2, -0.0), (pi / 2, 0, 0), seg_n=8)
    P("arm_r", "gold", "sph", (0.09, 0.09, 0.09), (hx, hy2, 0.13), seg_n=8)
    P("arm_r", "gold", "box", (0.32, 0.06, 0.07), (hx, hy2, -0.14), bevel=0.02)
    P("arm_r", "steel", "box", (0.1, 0.03, 0.82), (hx, hy2, -0.58), bevel=0.012)
    P("arm_r", "steel_dk", "box", (0.026, 0.034, 0.58), (hx, hy2, -0.5))
    P("arm_r", "steel", "cone", (0.1, 0.18, 0.03), (hx, hy2, -1.08), (-pi / 2, 0, 0), seg_n=4)
    u.tip("arm_r", (hx, hy2, -1.15))
    # tower shield (left hand)
    sx, sz = -0.39, -0.21
    P("arm_l", "steel", "box", (0.62, 0.94, 0.07), (sx, 0.0, sz + 0.02), bevel=0.04)
    P("arm_l", "team", "box", (0.52, 0.82, 0.05), (sx, 0.0, sz - 0.02), bevel=0.03)
    P("arm_l", "gold", "box", (0.06, 0.8, 0.03), (sx, 0.0, sz - 0.05), bevel=0.01)
    P("arm_l", "gold", "box", (0.5, 0.06, 0.03), (sx, 0.12, sz - 0.05), bevel=0.01)
    P("arm_l", "gold", "cyl", (0.24, 0.04, 0.24), (sx, 0.12, sz - 0.06), (pi / 2, 0, 0), bevel=0.01, seg_n=12)
    P("arm_l", "glow", "sph", (0.1, 0.1, 0.05), (sx, 0.12, sz - 0.085), seg_n=8)
    for y in (0.44, -0.44):
        P("arm_l", "gold", "box", (0.64, 0.06, 0.08), (sx, y, sz), bevel=0.015)
    # ---------------------------------------------------------------- legs
    for s, n in ((-1, "l"), (1, "r")):
        x = s * 0.13
        P("thigh_" + n, "chain", "cyl", (0.21, 0.44, 0.22), (x, -0.24, 0), seg_n=10)
        P("thigh_" + n, "steel", "box", (0.22, 0.24, 0.09), (x, -0.2, -0.1), (0.12, 0, 0), bevel=0.03)
        P("shin_" + n, "steel", "sph", (0.21, 0.19, 0.22), (x, -0.48, -0.04), seg_n=10)
        P("shin_" + n, "steel", "cyl", (0.21, 0.36, 0.23), (x, -0.68, 0), taper=1.12, bevel=0.02, seg_n=10)
        P("shin_" + n, "gold", "cyl", (0.23, 0.04, 0.25), (x, -0.53, 0), seg_n=10)
        P("foot_" + n, "steel_dk", "box", (0.21, 0.13, 0.34), (x, -0.9, -0.07), bevel=0.04)
        P("foot_" + n, "steel", "sph", (0.19, 0.11, 0.16), (x, -0.86, -0.2), seg_n=8)
