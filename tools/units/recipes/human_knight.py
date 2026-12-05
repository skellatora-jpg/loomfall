"""Crested Knight (Sun-Crested Orders): chunky plate, bucket great-helm with sun-crest and plume,
layered riveted pauldrons, ridged breastplate over banded faulds, team tabard, riveted tower
shield, arming sword in a scabbard-free hand. Rank-and-file budget."""
from math import cos, pi, sin

TRIS = 2600
TEX = 512


def rivets(P, seg, cx, cy, cz, r, n, size=0.035, region="gold", plane="xy", a0=0.0, a1=2 * pi, rot=(0, 0, 0)):
    for k in range(n):
        a = a0 + (a1 - a0) * (k + 0.5) / n
        if plane == "xy":
            p = (cx + cos(a) * r, cy + sin(a) * r, cz)
        else:   # xz ring
            p = (cx + cos(a) * r, cy, cz + sin(a) * r)
        P(seg, region, "sph", (size, size, size), p, rot, seg_n=8, detail=True)


def build(u):
    P = u.part
    # ================================================================ pelvis (hip pivot)
    P("pelvis", "chain", "cyl", (0.46, 0.24, 0.38), (0, -0.16, 0), seg_n=12)
    for k, y in enumerate((0.02, -0.08, -0.17)):                                   # banded faulds
        w = 0.56 + k * 0.05
        P("pelvis", "steel", "cyl", (w, 0.11, w * 0.8), (0, y, 0.0), taper=0.9, bevel=0.015, seg_n=12)
    P("pelvis", "leather_dk", "cyl", (0.53, 0.09, 0.43), (0, 0.1, 0), bevel=0.012, seg_n=12)
    P("pelvis", "gold", "box", (0.14, 0.11, 0.05), (0, 0.1, -0.22), bevel=0.015)
    P("pelvis", "steel_dk", "box", (0.06, 0.05, 0.03), (0, 0.1, -0.245), detail=True)
    P("pelvis", "leather", "box", (0.12, 0.13, 0.08), (0.24, 0.02, -0.08), (0, 0.4, 0), bevel=0.025)   # pouch
    P("pelvis", "gold", "sph", (0.035, 0.035, 0.035), (0.265, 0.05, -0.135), seg_n=6, detail=True)
    for z, rx in ((-0.25, 0.1), (0.235, -0.1)):                                    # tabard front & back
        P("pelvis", "team", "box", (0.3, 0.52, 0.035), (0, -0.18, z), (rx, 0, 0), bevel=0.012)
        P("pelvis", "gold", "box", (0.32, 0.04, 0.05), (0, -0.43, z + (0.025 if z < 0 else -0.025)), (rx, 0, 0), bevel=0.01)
        P("pelvis", "gold", "cone", (0.12, 0.1, 0.03), (0, -0.48, z + (0.03 if z < 0 else -0.03)), (pi + rx, 0, 0), seg_n=4)
    # ================================================================ torso (spine pivot)
    P("torso", "chain", "cyl", (0.48, 0.16, 0.38), (0, 0.17, 0), seg_n=12)
    for k, y in enumerate((0.22, 0.28)):                                           # abdomen lames
        P("torso", "steel", "cyl", (0.5 + k * 0.04, 0.07, 0.4 + k * 0.03), (0, y, -0.01), bevel=0.012, seg_n=12)
    P("torso", "steel", "sph", (0.64, 0.5, 0.5), (0, 0.46, 0.0), seg_n=12)          # cuirass
    P("torso", "steel", "box", (0.46, 0.3, 0.16), (0, 0.44, -0.14), bevel=0.06)     # flat breastplate
    P("torso", "steel", "wedge", (0.12, 0.3, 0.06), (0, 0.44, -0.225), (0, 0, 0), bevel=0.01, detail=True)   # ridge
    P("torso", "team", "box", (0.44, 0.38, 0.06), (0, 0.41, -0.215), (0.08, 0, 0), bevel=0.03)        # surcoat
    P("torso", "gold", "box", (0.46, 0.04, 0.07), (0, 0.6, -0.235), (0.08, 0, 0), bevel=0.012)
    P("torso", "gold", "box", (0.46, 0.04, 0.07), (0, 0.23, -0.2), (0.08, 0, 0), bevel=0.012)
    P("torso", "gold", "cyl", (0.18, 0.035, 0.18), (0, 0.45, -0.255), (pi / 2, 0, 0), bevel=0.01, seg_n=12)
    for ang in (0.0, pi / 4):                                                       # sun star
        P("torso", "gold", "box", (0.3, 0.035, 0.02), (0, 0.45, -0.25), (0, 0, ang), bevel=0.008, detail=True)
        P("torso", "gold", "box", (0.035, 0.3, 0.02), (0, 0.45, -0.25), (0, 0, ang), bevel=0.008, detail=True)
    P("torso", "glow", "sph", (0.08, 0.08, 0.04), (0, 0.45, -0.28), seg_n=8, detail=True)
    P("torso", "steel", "cyl", (0.36, 0.11, 0.32), (0, 0.67, 0), taper=0.85, bevel=0.02, seg_n=12)   # gorget
    P("torso", "gold", "torus", (0.38, 0.06, 0.34), (0, 0.63, 0), ring=0.22, seg_n=12)
    # pauldrons: three flared lames, gold-rimmed, riveted, with a sun fin
    for k, (dy, dx, w, h, rz) in enumerate(((0.0, 0.0, 0.5, 0.26, -0.3), (-0.1, 0.05, 0.46, 0.2, -0.65))):
        P("torso", "steel" if k != 1 else "steel_dk", "hemi", (w, h, w * 0.92), (0.34 + dx, 0.61 + dy, 0), (0, 0, rz), seg_n=12, mirror=True)
    P("torso", "gold", "torus", (0.5, 0.06, 0.47), (0.34, 0.61, 0), (0, 0, -0.3), ring=0.14, seg_n=14, mirror=True)
    for sx in (-1, 1):                                    # rivets along the tilted rim
        for a in (-1.5, -0.8, 0.0, 0.8):
            r = 0.245
            P("torso", "gold", "sph", (0.04, 0.04, 0.04),
              (sx * (0.34 + r * cos(a) * cos(0.3)), 0.62 - r * cos(a) * sin(0.3), r * sin(a)), seg_n=6, detail=True)
    # ================================================================ head (neck pivot)
    hy = 0.86
    P("head", "steel", "cyl", (0.47, 0.38, 0.49), (0, hy - 0.02, 0.0), taper=0.95, bevel=0.05, seg_n=14)   # barrel helm
    P("head", "steel", "hemi", (0.46, 0.2, 0.48), (0, hy + 0.16, 0.0), seg_n=12)                         # dome
    P("head", "steel", "sph", (0.42, 0.42, 0.2), (0, hy - 0.02, -0.17), seg_n=12)                        # curved face plate
    P("head", "steel", "wedge", (0.09, 0.3, 0.08), (0, hy - 0.05, -0.255), bevel=0.008)                  # nose ridge
    P("head", "ink", "box", (0.34, 0.06, 0.06), (0, hy + 0.05, -0.255), (-0.1, 0, 0))                   # eye slit
    P("head", "glow", "box", (0.08, 0.03, 0.03), (0.08, hy + 0.05, -0.285), mirror=True)
    P("head", "gold", "cyl", (0.5, 0.07, 0.52), (0, hy + 0.15, 0.0), bevel=0.015, seg_n=14)              # brow band
    rivets(P, "head", 0, hy + 0.14, 0, 0.255, 10, 0.03, plane="xz", a0=pi * 0.15, a1=pi * 0.85)
    P("head", "gold", "cone", (0.05, 0.3, 0.36), (0, hy + 0.3, 0.02), (-0.25, 0, 0), seg_n=4)            # sun crest fin
    P("head", "team", "sph", (0.17, 0.3, 0.62), (0, hy + 0.36, 0.2), (0.45, 0, 0), seg_n=10)             # plume
    P("head", "team", "sph", (0.14, 0.24, 0.48), (0, hy + 0.16, 0.5), (1.1, 0, 0), seg_n=10)
    # ================================================================ arms
    for s, n in ((-1, "l"), (1, "r")):
        x = s * 0.33
        P("uarm_" + n, "chain", "cyl", (0.18, 0.3, 0.18), (x, 0.42, 0), seg_n=10)
        P("uarm_" + n, "steel", "cyl", (0.2, 0.14, 0.2), (x, 0.4, 0), bevel=0.015, seg_n=10)       # rerebrace band
        P("uarm_" + n, "steel", "sph", (0.21, 0.19, 0.21), (x, 0.27, 0.0), seg_n=10)               # couter
        P("uarm_" + n, "steel_dk", "cone", (0.04, 0.12, 0.12), (x + s * 0.09, 0.27, 0.02), (0, 0, -s * pi / 2), seg_n=4)  # couter wing
        P("arm_" + n, "steel", "cyl", (0.18, 0.26, 0.18), (x, 0.13, 0), taper=1.22, bevel=0.015, seg_n=10)
        P("arm_" + n, "gold", "cyl", (0.23, 0.05, 0.23), (x, 0.03, 0), bevel=0.012, seg_n=10)
        P("arm_" + n, "steel_dk", "box", (0.18, 0.13, 0.19), (x, -0.04, -0.01), bevel=0.04)           # gauntlet
        P("arm_" + n, "steel", "box", (0.19, 0.05, 0.12), (x, -0.07, -0.08), bevel=0.015)            # knuckle plate
    # sword (right hand at y -0.04)
    hx, hy2 = 0.33, -0.04
    P("arm_r", "leather", "cyl", (0.055, 0.24, 0.055), (hx, hy2, 0.0), (pi / 2, 0, 0), seg_n=8)
    P("arm_r", "gold", "sph", (0.09, 0.09, 0.09), (hx, hy2, 0.13), seg_n=8)
    P("arm_r", "gold", "box", (0.34, 0.06, 0.07), (hx, hy2, -0.14), bevel=0.02)
    P("arm_r", "gold", "sph", (0.07, 0.07, 0.07), (hx + 0.17, hy2, -0.14), seg_n=6)
    P("arm_r", "gold", "sph", (0.07, 0.07, 0.07), (hx - 0.17, hy2, -0.14), seg_n=6)
    P("arm_r", "steel_hi", "box", (0.11, 0.03, 0.82), (hx, hy2, -0.58), bevel=0.012)
    P("arm_r", "steel_dk", "box", (0.026, 0.036, 0.6), (hx, hy2, -0.5), detail=True)
    P("arm_r", "steel_hi", "cone", (0.11, 0.18, 0.03), (hx, hy2, -1.08), (-pi / 2, 0, 0), seg_n=4)
    u.tip("arm_r", (hx, hy2, -1.15))
    # tower shield (left hand): steel frame, team field, gold sun cross, riveted rim, boss
    sx, sz = -0.39, -0.21
    P("arm_l", "steel", "box", (0.64, 0.96, 0.08), (sx, 0.0, sz + 0.02), bevel=0.045)
    P("arm_l", "team", "box", (0.52, 0.84, 0.05), (sx, 0.0, sz - 0.025), bevel=0.03)
    P("arm_l", "gold", "box", (0.07, 0.82, 0.035), (sx, 0.0, sz - 0.055), bevel=0.012, detail=True)
    P("arm_l", "gold", "box", (0.5, 0.07, 0.035), (sx, 0.12, sz - 0.055), bevel=0.012, detail=True)
    P("arm_l", "gold", "cyl", (0.26, 0.045, 0.26), (sx, 0.12, sz - 0.065), (pi / 2, 0, 0), bevel=0.012, seg_n=12)
    P("arm_l", "steel", "sph", (0.14, 0.14, 0.08), (sx, 0.12, sz - 0.09), seg_n=8)
    P("arm_l", "glow", "sph", (0.07, 0.07, 0.04), (sx, 0.12, sz - 0.125), seg_n=6, detail=True)
    for y in (0.45, -0.45):
        P("arm_l", "gold", "box", (0.66, 0.06, 0.09), (sx, y, sz), bevel=0.018)
    for k in range(5):
        for xs in (-1, 1):
            P("arm_l", "gold", "sph", (0.035, 0.035, 0.03), (sx + xs * 0.29, -0.36 + k * 0.18, sz - 0.03), seg_n=6, detail=True)
    # ================================================================ legs
    for s, n in ((-1, "l"), (1, "r")):
        x = s * 0.13
        P("thigh_" + n, "chain", "cyl", (0.21, 0.44, 0.22), (x, -0.24, 0), seg_n=10)
        P("thigh_" + n, "steel", "box", (0.23, 0.26, 0.1), (x, -0.22, -0.1), (0.12, 0, 0), bevel=0.035)   # cuisse
        P("thigh_" + n, "gold", "box", (0.24, 0.035, 0.11), (x, -0.1, -0.115), (0.12, 0, 0), bevel=0.01)
        P("shin_" + n, "steel", "sph", (0.22, 0.2, 0.23), (x, -0.48, -0.05), seg_n=10)                   # poleyn
        P("shin_" + n, "steel_dk", "cone", (0.14, 0.1, 0.04), (x, -0.5, -0.16), (pi / 2 + 0.3, 0, 0), seg_n=4)
        P("shin_" + n, "steel", "cyl", (0.21, 0.36, 0.23), (x, -0.68, 0), taper=1.14, bevel=0.02, seg_n=10)
        P("shin_" + n, "gold", "cyl", (0.24, 0.04, 0.26), (x, -0.55, 0), seg_n=10)
        P("foot_" + n, "steel_dk", "box", (0.22, 0.12, 0.3), (x, -0.91, -0.05), bevel=0.04)              # sabaton
        P("foot_" + n, "steel", "box", (0.2, 0.08, 0.14), (x, -0.88, -0.17), (0.25, 0, 0), bevel=0.03)
        P("foot_" + n, "steel", "box", (0.18, 0.07, 0.1), (x, -0.9, -0.25), (0.45, 0, 0), bevel=0.025)
