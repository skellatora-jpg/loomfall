"""Loomfall unit library: reusable, stylised part builders (bodies, faces & helms, weapons, shields)
and the spec table for every biped in the game. A spec mirrors ModelFactory.biped_spec (same
model ids, bulk and gear) so the painted model drops onto the same rig.

All coordinates are rig (hip) space, Godot axes: y up, -z forward. Head centre is HY.
"""
from math import cos, pi, sin

HY = 0.86            # head centre height
HAND = -0.04         # hand height (forearm hangs from the elbow)

GLOW = {"cyan": (0.45, 0.95, 1.0), "red": (1.0, 0.32, 0.25), "verdant": (0.45, 1.0, 0.6),
        "toxic": (0.72, 1.0, 0.25), "ember": (1.0, 0.56, 0.16), "gold": (1.0, 0.86, 0.42),
        "unstable": (0.86, 0.5, 1.0)}


def c(r, g, b):
    return (r, g, b)


# ----------------------------------------------------------------------------- palettes
STEEL, STEEL_DK, GOLD = c(0.45, 0.5, 0.62), c(0.25, 0.27, 0.36), c(0.92, 0.6, 0.16)
OBSIDIAN, OBSIDIAN_HI, BLOOD = c(0.17, 0.14, 0.2), c(0.32, 0.26, 0.36), c(0.82, 0.12, 0.16)
BRONZE, RUSTY = c(0.8, 0.52, 0.24), c(0.55, 0.38, 0.28)
SKIN, ELF_SKIN, GOB_SKIN, DWARF_SKIN = c(0.96, 0.76, 0.62), c(0.97, 0.84, 0.74), c(0.5, 0.68, 0.32), c(0.93, 0.7, 0.55)
BARK, BARK_DK, MOSS = c(0.42, 0.29, 0.2), c(0.26, 0.18, 0.13), c(0.36, 0.56, 0.24)
GRANITE, STONE_DK = c(0.46, 0.43, 0.42), c(0.32, 0.3, 0.32)
LEATHER, LEATHER_DK, WOOD, WOOD_DK = c(0.44, 0.26, 0.14), c(0.24, 0.14, 0.09), c(0.5, 0.31, 0.16), c(0.3, 0.19, 0.11)

# ----------------------------------------------------------------------------- specs
# body: plate | leather | robe | brute | bark | stone      helm: see head()
# armor/armor_dk/trim: colours; cloth: None = team colour; tris/tex: budget
D = dict(armor=STEEL, armor_dk=STEEL_DK, trim=GOLD, cloth=None, skin=SKIN, hair=c(0.9, 0.5, 0.7),
         eye=c(0.15, 0.15, 0.22), glow="cyan", body="plate", helm="knight", weapon="sword", offhand="none",
         bulk=1.0, tris=2400, tex=512)


def S(**kw):
    d = dict(D)
    d.update(kw)
    return d


HERO = dict(tris=6000, tex=1024)
BIG = dict(tris=3600, tex=1024)

SPECS = {
    # ---- Sun-Crested Orders
    "human_worker": S(armor=c(0.82, 0.76, 0.66), armor_dk=c(0.55, 0.48, 0.4), body="robe", helm="hood_open", weapon="pick", short_robe=True, tris=1800),
    "human_ranger": S(armor=c(0.42, 0.52, 0.34), armor_dk=c(0.3, 0.36, 0.24), body="leather", helm="hood_open", weapon="none", offhand="bow", bulk=0.9, quiver=True),
    "human_spellblade": S(armor=c(0.8, 0.82, 0.92), helm="crest", weapon="crystal_sword", bulk=0.95),
    "human_mage": S(armor=c(0.22, 0.3, 0.62), armor_dk=c(0.14, 0.18, 0.4), body="robe", helm="mage_hat", weapon="staff", bulk=0.9, beard=c(0.9, 0.9, 0.92)),
    "hero_seraphine": S(armor=c(0.92, 0.9, 0.88), armor_dk=c(0.72, 0.68, 0.66), helm="hair", weapon="crystal_sword", offhand="shield",
                        hair=c(0.98, 0.6, 0.76), eye=c(0.3, 0.75, 1.0), skirt=True, **HERO),
    "merc": S(armor=c(0.55, 0.42, 0.3), armor_dk=c(0.35, 0.26, 0.2), trim=c(0.7, 0.6, 0.4), cloth=c(0.55, 0.2, 0.18), body="leather",
              helm="bandana", weapon="axe", offhand="shield", beard=c(0.42, 0.28, 0.18)),
    "brigand": S(armor=c(0.4, 0.38, 0.44), armor_dk=c(0.26, 0.24, 0.3), trim=c(0.5, 0.45, 0.5), cloth=c(0.34, 0.24, 0.4), body="leather",
                 helm="bandana", weapon="axe", beard=c(0.3, 0.24, 0.2)),
    "pilgrim": S(armor=c(0.94, 0.9, 0.82), armor_dk=c(0.78, 0.5, 0.56), trim=c(0.9, 0.7, 0.5), cloth=c(0.85, 0.55, 0.6), body="robe", helm="hood_open",
                 weapon="staff", glow="gold", bulk=0.85, tris=1800),
    # ---- Abyssal Host
    "demon_worker": S(armor=c(0.36, 0.24, 0.26), armor_dk=c(0.22, 0.14, 0.16), trim=c(0.55, 0.2, 0.2), skin=c(0.62, 0.22, 0.26), body="robe",
                      helm="horns", weapon="pick", short_robe=True, glow="red", tris=1800),
    "demon_guard": S(armor=OBSIDIAN, armor_dk=OBSIDIAN_HI, trim=BLOOD, skin=c(0.6, 0.2, 0.25), helm="horned_helm", weapon="axe",
                     offhand="spiked_shield", glow="red", spikes=True),
    "demon_caster": S(armor=c(0.3, 0.12, 0.2), armor_dk=c(0.18, 0.08, 0.14), trim=BLOOD, skin=c(0.55, 0.2, 0.3), body="robe", helm="horns",
                      weapon="staff", glow="red", bulk=0.9),
    "demon_brute": S(armor=OBSIDIAN, armor_dk=OBSIDIAN_HI, trim=BLOOD, skin=c(0.52, 0.16, 0.2), body="brute", helm="horns", weapon="club",
                     glow="red", bulk=1.5, **BIG),
    "hero_vharok": S(armor=OBSIDIAN, armor_dk=OBSIDIAN_HI, trim=c(0.9, 0.3, 0.2), skin=c(0.55, 0.15, 0.2), helm="horned_helm", weapon="greatsword",
                     glow="red", bulk=1.2, spikes=True, **HERO),
    # ---- Verdant Choir
    "elf_worker": S(armor=c(0.7, 0.78, 0.58), armor_dk=c(0.44, 0.54, 0.38), trim=c(0.82, 0.74, 0.5), skin=ELF_SKIN, body="robe", helm="elf",
                    hair=c(0.92, 0.86, 0.6), weapon="sickle", glow="verdant", bulk=0.85, short_robe=True, tris=1800),
    "elf_blade": S(armor=c(0.4, 0.6, 0.44), armor_dk=c(0.24, 0.38, 0.3), trim=c(0.86, 0.8, 0.56), skin=ELF_SKIN, body="leaf", helm="elf",
                   hair=c(0.82, 0.45, 0.24), weapon="sword", offhand="dagger", glow="verdant", bulk=0.85),
    "elf_archer": S(armor=c(0.48, 0.58, 0.36), armor_dk=c(0.3, 0.38, 0.24), trim=c(0.8, 0.7, 0.45), skin=ELF_SKIN, body="leather", helm="elf_hood",
                    hair=c(0.95, 0.8, 0.5), weapon="none", offhand="bow", glow="verdant", bulk=0.82, quiver=True),
    "elf_mage": S(armor=c(0.6, 0.54, 0.86), armor_dk=c(0.36, 0.32, 0.6), trim=c(0.86, 0.84, 0.96), skin=ELF_SKIN, body="robe", helm="elf",
                  hair=c(0.8, 0.74, 0.95), weapon="staff", glow="verdant", bulk=0.82),
    "hero_ilyrael": S(armor=c(0.86, 0.92, 0.84), armor_dk=c(0.4, 0.6, 0.5), trim=c(0.86, 0.9, 0.7), skin=ELF_SKIN, body="leaf", helm="elf_hair",
                      hair=c(0.78, 0.92, 0.86), eye=c(0.3, 0.95, 0.55), weapon="crystal_sword", glow="verdant", bulk=0.92, skirt=True, **HERO),
    "treant": S(armor=BARK, armor_dk=BARK_DK, trim=MOSS, skin=BARK, cloth=MOSS, body="bark", helm="treant", weapon="branch", glow="verdant",
                bulk=1.55, **BIG),
    # ---- Mirefang Clans
    "goblin_worker": S(armor=c(0.55, 0.44, 0.32), armor_dk=c(0.38, 0.3, 0.22), trim=RUSTY, skin=GOB_SKIN, body="leather", helm="goblin",
                       weapon="pick", glow="toxic", bulk=0.88, tris=1800),
    "goblin_cutthroat": S(armor=c(0.36, 0.32, 0.3), armor_dk=c(0.24, 0.2, 0.2), trim=RUSTY, skin=GOB_SKIN, body="leather", helm="goblin_hood",
                          weapon="dagger", offhand="dagger", glow="toxic", bulk=0.86),
    "goblin_bomber": S(armor=c(0.6, 0.46, 0.3), armor_dk=c(0.4, 0.3, 0.2), trim=BRONZE, skin=GOB_SKIN, body="leather", helm="goblin_goggles",
                       weapon="flask", glow="toxic", bulk=0.9, hair=c(0.36, 0.28, 0.24), bandolier=True),
    "goblin_shaman": S(armor=c(0.46, 0.36, 0.5), armor_dk=c(0.3, 0.24, 0.34), trim=c(0.8, 0.78, 0.66), skin=GOB_SKIN, body="robe",
                       helm="goblin_shroom", weapon="staff", glow="toxic", bulk=0.9),
    "hero_grizzleguts": S(armor=c(0.58, 0.46, 0.34), armor_dk=RUSTY, trim=BRONZE, skin=GOB_SKIN, body="leather", helm="goblin_goggles",
                          weapon="flask", offhand="flask", glow="toxic", bulk=1.05, hair=c(0.4, 0.3, 0.26), bandolier=True, **HERO),
    # ---- Runeforged Holds
    "dwarf_worker": S(armor=c(0.6, 0.48, 0.38), armor_dk=c(0.4, 0.32, 0.26), trim=BRONZE, skin=DWARF_SKIN, body="leather", helm="dwarf_cap",
                      hair=c(0.7, 0.4, 0.22), weapon="pick", glow="ember", bulk=1.3, tris=1800),
    "dwarf_shield": S(armor=c(0.64, 0.62, 0.6), armor_dk=c(0.42, 0.4, 0.4), trim=BRONZE, skin=DWARF_SKIN, helm="dwarf", hair=c(0.82, 0.5, 0.26),
                      weapon="axe", offhand="rune_shield", glow="ember", bulk=1.4),
    "dwarf_axe": S(armor=c(0.6, 0.48, 0.4), armor_dk=c(0.4, 0.3, 0.26), trim=BRONZE, skin=DWARF_SKIN, helm="dwarf_horned", hair=c(0.9, 0.86, 0.8),
                   weapon="axe", glow="ember", bulk=1.36, two_hand_axe=True),
    "dwarf_geomancer": S(armor=c(0.56, 0.34, 0.24), armor_dk=c(0.36, 0.22, 0.16), trim=BRONZE, skin=DWARF_SKIN, body="robe", helm="dwarf_cap",
                         hair=c(0.92, 0.9, 0.86), weapon="staff", glow="ember", bulk=1.3),
    "hero_brunhild": S(armor=c(0.7, 0.66, 0.62), armor_dk=c(0.46, 0.42, 0.4), trim=BRONZE, skin=DWARF_SKIN, helm="dwarf_braids",
                       hair=c(0.85, 0.36, 0.2), weapon="hammer", offhand="rune_shield", glow="ember", bulk=1.42, **HERO),
    "golem": S(armor=GRANITE, armor_dk=STONE_DK, trim=BRONZE, skin=GRANITE, cloth=c(0.5, 0.3, 0.2), body="stone", helm="golem", weapon="none",
               glow="ember", bulk=1.75, **BIG),
    # ---- Hollow Choir & neutral
    "hollow_knight": S(armor=c(0.3, 0.3, 0.36), armor_dk=c(0.16, 0.16, 0.2), trim=c(0.5, 0.5, 0.56), cloth=c(0.12, 0.12, 0.16), helm="knight",
                       weapon="greatsword", glow="unstable"),
    "hollow_singer": S(armor=c(0.22, 0.22, 0.28), armor_dk=c(0.12, 0.12, 0.16), trim=c(0.6, 0.6, 0.66), cloth=c(0.1, 0.1, 0.14), body="robe",
                       helm="hood", weapon="staff", glow="unstable"),
    "guardian": S(armor=c(0.55, 0.58, 0.52), armor_dk=c(0.38, 0.42, 0.36), trim=c(0.7, 0.4, 0.9), skin=c(0.5, 0.52, 0.48), cloth=c(0.4, 0.2, 0.5),
                  helm="oni", weapon="pillar", glow="unstable", bulk=1.6, body="stone", **BIG),
}


# ============================================================================= entry
def build_biped(u, spec):
    s = spec
    b = s["bulk"]
    look_armor = {"plate": "metal", "leather": "matte", "leaf": "matte", "robe": "cloth", "brute": "metal",
                  "bark": "wood", "stone": "stone"}[s["body"]]
    u.color("armor", s["armor"], look_armor)
    u.color("armor_dk", s["armor_dk"], look_armor if look_armor != "cloth" else "matte")
    u.color("trim", s["trim"], "metal" if s["body"] not in ("bark",) else "matte")
    u.color("skin", s["skin"], "skin" if s["body"] not in ("bark", "stone") else ("wood" if s["body"] == "bark" else "stone"))
    u.color("hair", s["hair"], "hair")
    u.color("eye", s["eye"], "matte")
    u.color("glow", GLOW[s["glow"]], "glow")
    if s["cloth"] is not None:
        u.color("cloth", s["cloth"], "cloth")
        cloth = "cloth"
    else:
        cloth = "team"
    if s.get("beard"):
        u.color("beard", s["beard"], "hair")
    s = dict(s, cloth_region=cloth)
    BODY[s["body"]](u, s, b)
    head(u, s, b)
    weapon(u, s, b)
    offhand(u, s, b)


# ============================================================================= bodies
def _arms(u, s, b, upper, fore, glove, cuff=None):
    for sx, n in ((-1, "l"), (1, "r")):
        x = sx * 0.33 * b
        P = u.part
        P("uarm_" + n, upper, "cyl", (0.17 * b, 0.32, 0.17 * b), (x, 0.41, 0), seg_n=10)
        P("uarm_" + n, upper, "sph", (0.19 * b, 0.17, 0.19 * b), (x, 0.27, 0), seg_n=10)
        P("arm_" + n, fore, "cyl", (0.17 * b, 0.26, 0.17 * b), (x, 0.13, 0), taper=1.2, bevel=0.012, seg_n=10)
        if cuff:
            P("arm_" + n, cuff, "cyl", (0.21 * b, 0.05, 0.21 * b), (x, 0.03, 0), bevel=0.01, seg_n=10)
        P("arm_" + n, glove, "box", (0.16 * b, 0.13, 0.17 * b), (x, HAND, -0.01), bevel=0.04)


def _legs(u, s, b, thigh, shin, boot, knee=None):
    for sx, n in ((-1, "l"), (1, "r")):
        x = sx * 0.13 * b
        P = u.part
        P("thigh_" + n, thigh, "cyl", (0.21 * b, 0.44, 0.22 * b), (x, -0.24, 0), taper=0.85, seg_n=10)
        if knee:
            P("shin_" + n, knee, "sph", (0.21 * b, 0.19, 0.22), (x, -0.48, -0.05), seg_n=10)
        P("shin_" + n, shin, "cyl", (0.2 * b, 0.36, 0.22 * b), (x, -0.68, 0), taper=1.15, bevel=0.015, seg_n=10)
        P("foot_" + n, boot, "box", (0.21 * b, 0.13, 0.32), (x, -0.91, -0.06), bevel=0.045)
        P("foot_" + n, boot, "cyl", (0.22 * b, 0.12, 0.22 * b), (x, -0.83, 0.0), seg_n=10)


def body_plate(u, s, b):
    P = u.part
    cl = s["cloth_region"]
    # pelvis
    P("pelvis", "chain" if s["glow"] != "red" else "armor_dk", "cyl", (0.46 * b, 0.24, 0.38 * b), (0, -0.16, 0), seg_n=12)
    for k, y in enumerate((0.02, -0.08, -0.17)):
        w = (0.56 + k * 0.05) * b
        P("pelvis", "armor", "cyl", (w, 0.11, w * 0.8), (0, y, 0), taper=0.9, bevel=0.015, seg_n=12)
    P("pelvis", "leather_dk", "cyl", (0.53 * b, 0.09, 0.43 * b), (0, 0.1, 0), bevel=0.012, seg_n=12)
    P("pelvis", "trim", "box", (0.14, 0.11, 0.05), (0, 0.1, -0.22 * b), bevel=0.015)
    if s.get("skirt"):
        P("pelvis", cl, "cone", (0.78 * b, 0.62, 0.66 * b), (0, -0.2, 0.0), (pi, 0, 0), seg_n=14)
    for z, rx in ((-0.25 * b, 0.1), (0.235 * b, -0.1)):
        P("pelvis", cl, "box", (0.3 * b, 0.52, 0.035), (0, -0.18, z), (rx, 0, 0), bevel=0.012)
        P("pelvis", "trim", "box", (0.32 * b, 0.04, 0.05), (0, -0.43, z + (0.025 if z < 0 else -0.025)), (rx, 0, 0), bevel=0.01)
    # torso
    P("torso", "armor_dk", "cyl", (0.48 * b, 0.16, 0.38 * b), (0, 0.17, 0), seg_n=12)
    for k, y in enumerate((0.22, 0.28)):
        P("torso", "armor", "cyl", ((0.5 + k * 0.04) * b, 0.07, (0.4 + k * 0.03) * b), (0, y, -0.01), bevel=0.012, seg_n=12)
    P("torso", "armor", "sph", (0.64 * b, 0.5, 0.5 * b), (0, 0.46, 0), seg_n=12)
    P("torso", "armor", "box", (0.46 * b, 0.3, 0.16), (0, 0.44, -0.14 * b), bevel=0.06)
    P("torso", cl, "box", (0.44 * b, 0.38, 0.06), (0, 0.41, -0.215 * b), (0.08, 0, 0), bevel=0.03)
    P("torso", "trim", "box", (0.46 * b, 0.04, 0.07), (0, 0.6, -0.235 * b), (0.08, 0, 0), bevel=0.012)
    P("torso", "trim", "box", (0.46 * b, 0.04, 0.07), (0, 0.23, -0.2 * b), (0.08, 0, 0), bevel=0.012)
    emblem(u, s, (0, 0.45, -0.25 * b))
    P("torso", "armor", "cyl", (0.36 * b, 0.11, 0.32 * b), (0, 0.67, 0), taper=0.85, bevel=0.02, seg_n=12)
    pauldrons(u, s, b, "armor", "armor_dk")
    _arms(u, s, b, "chain" if s["glow"] != "red" else "armor_dk", "armor", "armor_dk", "trim")
    _legs(u, s, b, "chain" if s["glow"] != "red" else "armor_dk", "armor", "armor_dk", knee="armor")
    for sx in (-1, 1):
        x = sx * 0.13 * b
        P("thigh_" + ("l" if sx < 0 else "r"), "armor", "box", (0.23 * b, 0.26, 0.1), (x, -0.22, -0.1 * b), (0.12, 0, 0), bevel=0.035)


def body_leather(u, s, b):
    P = u.part
    cl = s["cloth_region"]
    goblin = s["helm"].startswith("goblin")
    P("pelvis", "armor_dk", "cyl", (0.44 * b, 0.26, 0.36 * b), (0, -0.12, 0), seg_n=12)
    for a in range(5):                                                   # leather skirt flaps
        ang = -0.9 + a * 0.45
        P("pelvis", "armor", "box", (0.16 * b, 0.3, 0.05), (sin(ang) * 0.24 * b, -0.17, -cos(ang) * 0.2 * b), (0.12, -ang, 0), bevel=0.015)
    P("pelvis", "leather_dk", "cyl", (0.5 * b, 0.1, 0.42 * b), (0, 0.06, 0), bevel=0.012, seg_n=12)
    P("pelvis", "trim", "box", (0.12, 0.1, 0.05), (0, 0.06, -0.21 * b), bevel=0.015)
    P("pelvis", "leather", "box", (0.12, 0.13, 0.08), (0.25 * b, -0.02, -0.06), (0, 0.4, 0), bevel=0.025)
    # torso: jerkin, team sash across the chest, studded leather shoulders
    P("torso", "armor", "cyl", (0.52 * b, 0.48, 0.42 * b), (0, 0.4, 0), taper=1.12, bevel=0.04, seg_n=12)
    P("torso", "armor", "sph", (0.54 * b, 0.36, 0.44 * b), (0, 0.55, 0), seg_n=12)
    P("torso", cl, "box", (0.14, 0.62, 0.48 * b), (0, 0.42, 0.0), (0, 0, 0.75), bevel=0.02)
    P("torso", "leather_dk", "box", (0.44 * b, 0.05, 0.44 * b), (0, 0.22, 0), bevel=0.01)
    for k in range(3):
        P("torso", "trim", "sph", (0.04, 0.04, 0.04), (-0.12 + k * 0.12, 0.38, -0.215 * b), seg_n=6, detail=True)
    for sx in (-1, 1):
        P("torso", "leather", "hemi", (0.34 * b, 0.2, 0.32 * b), (sx * 0.32 * b, 0.6, 0), (0, 0, -sx * 0.4), seg_n=10)
        P("torso", "trim", "sph", (0.045, 0.045, 0.045), (sx * 0.36 * b, 0.67, -0.06), seg_n=6, detail=True)
    P("torso", cl, "torus", (0.42 * b, 0.12, 0.38 * b), (0, 0.68, 0), ring=0.3, seg_n=12)          # scarf / collar
    if s.get("quiver"):
        P("torso", "leather", "cyl", (0.16, 0.52, 0.16), (0.12, 0.55, 0.26 * b), (0.35, 0, -0.35), seg_n=8)
        for k in range(3):
            P("torso", "white", "cone", (0.07, 0.12, 0.03), (0.2 + k * 0.03, 0.86 - k * 0.02, 0.36 * b), (0.35, 0, -0.35), seg_n=4)
    if s.get("bandolier"):
        for k in range(4):
            P("torso", "glow", "sph", (0.08, 0.1, 0.08), (-0.16 + k * 0.1, 0.34 + k * 0.08, -0.22 * b), seg_n=6)
    up = "armor_dk"
    _arms(u, s, b, up, "leather", "leather_dk" if not goblin else "skin", "trim" if not goblin else None)
    _legs(u, s, b, "armor_dk", "leather", "leather_dk")


def body_leaf(u, s, b):
    """Elven leaf-silk armour: layered leaf plates over a fitted tunic."""
    body_leather(u, s, b)
    P = u.part
    for sx in (-1, 1):
        for k in range(3):
            P("torso", "armor_dk", "cone", (0.2, 0.32, 0.06), (sx * (0.34 + k * 0.03) * b, 0.58 - k * 0.07, -0.02 + k * 0.05), (0.2, 0, sx * (0.9 + k * 0.25)), seg_n=4)
    if s.get("skirt"):
        P("pelvis", s["cloth_region"], "cone", (0.72 * b, 0.6, 0.6 * b), (0, -0.22, 0.0), (pi, 0, 0), seg_n=14)


def body_robe(u, s, b):
    P = u.part
    cl = s["cloth_region"]
    short = s.get("short_robe", False)
    ln = 0.55 if short else 0.86
    P("pelvis", "armor", "cone", (0.78 * b, ln * 1.25, 0.66 * b), (0, 0.06 - ln * 0.62, 0), (pi, 0, 0), seg_n=14)
    P("pelvis", cl, "box", (0.2 * b, ln * 0.8, 0.04), (0, -ln * 0.4 + 0.02, -0.25 * b), (0.22 if not short else 0.15, 0, 0), bevel=0.012)
    P("pelvis", "trim", "cyl", (0.5 * b, 0.08, 0.42 * b), (0, 0.06, 0), bevel=0.012, seg_n=12)
    P("pelvis", "trim", "box", (0.08, 0.3, 0.04), (0.1, -0.1, -0.24 * b), (0.1, 0, 0.1), bevel=0.01)
    P("torso", "armor", "cyl", (0.5 * b, 0.5, 0.4 * b), (0, 0.4, 0), taper=1.1, bevel=0.04, seg_n=12)
    P("torso", "armor", "sph", (0.5 * b, 0.32, 0.42 * b), (0, 0.56, 0), seg_n=12)
    P("torso", cl, "box", (0.18 * b, 0.46, 0.05), (0, 0.42, -0.2 * b), bevel=0.012)
    P("torso", "trim", "box", (0.06, 0.46, 0.06), (0.1 * b, 0.42, -0.21 * b), bevel=0.01)
    P("torso", "trim", "box", (0.06, 0.46, 0.06), (-0.1 * b, 0.42, -0.21 * b), bevel=0.01)
    for sx in (-1, 1):                                                  # mantle
        P("torso", "armor_dk", "hemi", (0.38 * b, 0.22, 0.38 * b), (sx * 0.27 * b, 0.6, 0), (0, 0, -sx * 0.35), seg_n=10)
    P("torso", "trim", "torus", (0.44 * b, 0.1, 0.4 * b), (0, 0.66, 0), ring=0.22, seg_n=12)
    emblem(u, s, (0, 0.5, -0.215 * b), small=True)
    # wide bell sleeves, hands
    for sx, n in ((-1, "l"), (1, "r")):
        x = sx * 0.33 * b
        P("uarm_" + n, "armor", "cyl", (0.2 * b, 0.32, 0.2 * b), (x, 0.41, 0), taper=1.0, seg_n=10)
        P("arm_" + n, "armor", "cyl", (0.26 * b, 0.3, 0.26 * b), (x, 0.13, 0), taper=0.7, bevel=0.012, seg_n=10)
        P("arm_" + n, "trim", "cyl", (0.27 * b, 0.05, 0.27 * b), (x, 0.0, 0), seg_n=10)
        P("arm_" + n, "skin", "sph", (0.13, 0.14, 0.14), (x, HAND, -0.01), seg_n=8)
    for sx, n in ((-1, "l"), (1, "r")):
        x = sx * 0.13 * b
        P("thigh_" + n, "armor_dk", "cyl", (0.2 * b, 0.44, 0.21 * b), (x, -0.24, 0), seg_n=8)
        P("shin_" + n, "armor_dk", "cyl", (0.19 * b, 0.36, 0.2 * b), (x, -0.68, 0), seg_n=8)
        P("foot_" + n, "leather_dk", "box", (0.19 * b, 0.12, 0.3), (x, -0.91, -0.06), bevel=0.045)


def body_brute(u, s, b):
    """Hulking demon: bare red chest, obsidian shoulder plates and loincloth, huge forearms."""
    P = u.part
    P("pelvis", "armor", "cyl", (0.6 * b, 0.22, 0.46 * b), (0, 0.02, 0), bevel=0.02, seg_n=12)
    P("pelvis", "trim", "box", (0.3 * b, 0.5, 0.04), (0, -0.2, -0.24 * b), (0.1, 0, 0), bevel=0.01)
    P("pelvis", "armor_dk", "box", (0.3 * b, 0.4, 0.04), (0, -0.16, 0.23 * b), (-0.1, 0, 0), bevel=0.01)
    P("pelvis", "skin", "cyl", (0.5 * b, 0.2, 0.4 * b), (0, -0.12, 0), seg_n=12)
    P("torso", "skin", "sph", (0.72 * b, 0.6, 0.56 * b), (0, 0.44, 0.0), seg_n=14)
    P("torso", "skin", "sph", (0.36 * b, 0.22, 0.2), (-0.13 * b, 0.52, -0.2 * b), seg_n=10)
    P("torso", "skin", "sph", (0.36 * b, 0.22, 0.2), (0.13 * b, 0.52, -0.2 * b), seg_n=10)
    P("torso", "glow", "box", (0.04, 0.3, 0.03), (0, 0.42, -0.29 * b), (0, 0, 0.3), detail=True)
    P("torso", "glow", "box", (0.03, 0.22, 0.03), (0.12, 0.36, -0.27 * b), (0, 0, -0.5), detail=True)
    for sx in (-1, 1):
        P("torso", "armor", "hemi", (0.5 * b, 0.32, 0.48 * b), (sx * 0.35 * b, 0.64, 0), (0, 0, -sx * 0.3), seg_n=12)
        for k in range(3):
            P("torso", "armor_dk", "cone", (0.1, 0.24, 0.1), (sx * (0.32 + k * 0.08) * b, 0.84 - k * 0.03, -0.08 + k * 0.08), (0, 0, -sx * 0.4), seg_n=6)
    P("torso", "armor_dk", "torus", (0.5 * b, 0.1, 0.44 * b), (0, 0.7, 0), ring=0.3, seg_n=12)
    for sx, n in ((-1, "l"), (1, "r")):
        x = sx * 0.33 * b
        P("uarm_" + n, "skin", "cyl", (0.22 * b, 0.32, 0.22 * b), (x, 0.41, 0), seg_n=10)
        P("arm_" + n, "skin", "cyl", (0.24 * b, 0.28, 0.24 * b), (x, 0.12, 0), taper=1.3, seg_n=10)
        P("arm_" + n, "armor", "cyl", (0.28 * b, 0.12, 0.28 * b), (x, 0.08, 0), bevel=0.015, seg_n=10)
        P("arm_" + n, "skin", "box", (0.2 * b, 0.16, 0.2 * b), (x, HAND, -0.01), bevel=0.05)
    _legs(u, s, b, "skin", "armor", "armor_dk", knee="armor")


def body_bark(u, s, b):
    """Treant: twisting trunk, mossy shoulders, root feet. 'skin' = bark."""
    P = u.part
    u.color("moss", MOSS, "cloth")
    u.color("leaf", c(0.32, 0.62, 0.3), "cloth")
    P("pelvis", "skin", "cyl", (0.56 * b, 0.36, 0.46 * b), (0, -0.05, 0), taper=1.1, bevel=0.03, seg_n=9)
    P("torso", "skin", "cyl", (0.6 * b, 0.62, 0.5 * b), (0, 0.4, 0), taper=1.18, bevel=0.04, seg_n=9)
    P("torso", "armor_dk", "box", (0.06, 0.5, 0.06), (0.12, 0.4, -0.25 * b), (0, 0, 0.2), detail=True)
    P("torso", "armor_dk", "box", (0.05, 0.4, 0.06), (-0.14, 0.36, -0.25 * b), (0, 0, -0.25), detail=True)
    P("torso", "glow", "sph", (0.12, 0.16, 0.06), (0, 0.48, -0.26 * b), seg_n=8)
    for sx in (-1, 1):
        P("torso", "moss", "hemi", (0.46 * b, 0.28, 0.46 * b), (sx * 0.3 * b, 0.64, 0), (0, 0, -sx * 0.3), seg_n=10)
        P("torso", "leaf", "sph", (0.3, 0.22, 0.3), (sx * 0.36 * b, 0.78, 0.06), seg_n=8)
    for sx, n in ((-1, "l"), (1, "r")):
        x = sx * 0.33 * b
        P("uarm_" + n, "skin", "cyl", (0.2 * b, 0.34, 0.2 * b), (x, 0.41, 0), taper=0.85, seg_n=8)
        P("arm_" + n, "skin", "cyl", (0.2 * b, 0.3, 0.2 * b), (x, 0.12, 0), taper=1.25, seg_n=8)
        P("arm_" + n, "armor_dk", "box", (0.22 * b, 0.2, 0.24 * b), (x, HAND, -0.01), bevel=0.05)
        for k in range(3):
            P("arm_" + n, "armor_dk", "cone", (0.06, 0.18, 0.06), (x + (k - 1) * 0.07, HAND - 0.14, -0.05), (pi, 0, 0), seg_n=5)
    for sx, n in ((-1, "l"), (1, "r")):
        x = sx * 0.13 * b
        P("thigh_" + n, "skin", "cyl", (0.24 * b, 0.46, 0.25 * b), (x, -0.24, 0), seg_n=8)
        P("shin_" + n, "skin", "cyl", (0.24 * b, 0.4, 0.26 * b), (x, -0.68, 0), taper=1.25, seg_n=8)
        P("foot_" + n, "armor_dk", "box", (0.3 * b, 0.12, 0.36), (x, -0.91, -0.06), bevel=0.05)
        P("foot_" + n, "moss", "sph", (0.2, 0.08, 0.2), (x, -0.84, 0.02), seg_n=6)


def body_stone(u, s, b):
    """Rune golem / guardian: stacked stone blocks with glowing rune seams and bronze bands."""
    P = u.part
    P("pelvis", "armor_dk", "box", (0.58 * b, 0.3, 0.46 * b), (0, -0.04, 0), bevel=0.06)
    P("pelvis", "trim", "box", (0.62 * b, 0.07, 0.5 * b), (0, 0.06, 0), bevel=0.02)
    P("torso", "armor", "box", (0.7 * b, 0.56, 0.52 * b), (0, 0.42, 0), (0.05, 0, 0), bevel=0.08)
    P("torso", "armor", "box", (0.5 * b, 0.3, 0.4 * b), (0, 0.66, 0.02), bevel=0.06)
    P("torso", "glow", "box", (0.06, 0.34, 0.04), (0, 0.42, -0.27 * b), detail=True)
    P("torso", "glow", "box", (0.3, 0.05, 0.04), (0, 0.5, -0.27 * b), detail=True)
    P("torso", "glow", "sph", (0.16, 0.16, 0.08), (0, 0.42, -0.275 * b), seg_n=8)
    P("torso", "trim", "box", (0.74 * b, 0.07, 0.56 * b), (0, 0.22, 0), bevel=0.02)
    if s["cloth"] is not None:
        P("pelvis", "cloth", "box", (0.2 * b, 0.3, 0.035), (0, -0.16, -0.25 * b), (0.1, 0, 0), bevel=0.01)
    for sx in (-1, 1):
        P("torso", "armor_dk", "box", (0.4 * b, 0.32, 0.42 * b), (sx * 0.36 * b, 0.62, 0), (0, 0, -sx * 0.25), bevel=0.07)
        P("torso", "glow", "box", (0.04, 0.2, 0.04), (sx * 0.4 * b, 0.62, -0.22 * b), detail=True)
    for sx, n in ((-1, "l"), (1, "r")):
        x = sx * 0.33 * b
        P("uarm_" + n, "armor", "box", (0.22 * b, 0.32, 0.22 * b), (x, 0.41, 0), bevel=0.05)
        P("arm_" + n, "armor", "box", (0.26 * b, 0.3, 0.26 * b), (x, 0.12, 0), bevel=0.06)
        P("arm_" + n, "trim", "box", (0.28 * b, 0.06, 0.28 * b), (x, 0.2, 0), bevel=0.02)
        P("arm_" + n, "armor_dk", "box", (0.3 * b, 0.22, 0.3 * b), (x, HAND - 0.02, -0.01), bevel=0.07)
    for sx, n in ((-1, "l"), (1, "r")):
        x = sx * 0.13 * b
        P("thigh_" + n, "armor_dk", "box", (0.24 * b, 0.44, 0.26 * b), (x, -0.24, 0), bevel=0.05)
        P("shin_" + n, "armor", "box", (0.26 * b, 0.4, 0.28 * b), (x, -0.68, 0), bevel=0.06)
        P("foot_" + n, "armor_dk", "box", (0.3 * b, 0.14, 0.38), (x, -0.9, -0.05), bevel=0.05)


BODY = {"plate": body_plate, "leather": body_leather, "leaf": body_leaf, "robe": body_robe, "brute": body_brute,
        "bark": body_bark, "stone": body_stone}


def pauldrons(u, s, b, a, ad):
    P = u.part
    bw = b
    b = min(b, 1.15)          # stocky units keep sensible shoulder plates
    for k, (dy, dx, w, h, rz) in enumerate(((0.0, 0.0, 0.5, 0.26, -0.3), (-0.1, 0.05, 0.46, 0.2, -0.65))):
        P("torso", a if k == 0 else ad, "hemi", (w * b, h, w * 0.92 * b), ((0.34 + dx) * bw, 0.61 + dy, 0), (0, 0, rz), seg_n=12, mirror=True)
    P("torso", "trim", "torus", (0.5 * b, 0.06, 0.47 * b), (0.34 * bw, 0.61, 0), (0, 0, -0.3), ring=0.14, seg_n=14, mirror=True)
    for sx in (-1, 1):
        for ang in (-1.5, -0.8, 0.0, 0.8):
            r = 0.245 * b
            P("torso", "trim", "sph", (0.04, 0.04, 0.04),
              (sx * (0.34 * bw + r * cos(ang) * cos(0.3)), 0.62 - r * cos(ang) * sin(0.3), r * sin(ang)), seg_n=6, detail=True)
        if s.get("spikes"):
            for k in range(3):
                P("torso", "trim", "cone", (0.08, 0.26, 0.08), (sx * (0.3 + k * 0.08) * bw, 0.84 - k * 0.04, -0.08 + k * 0.08), (0, 0, -sx * 0.45), seg_n=6)


def emblem(u, s, pos, small=False):
    """Faction badge on the chest: sun (cyan), demon eye (red), leaf (verdant), skull (toxic), rune (ember)."""
    P = u.part
    x, y, z = pos
    k = 0.7 if small else 1.0
    g = s["glow"]
    P("torso", "trim", "cyl", (0.18 * k, 0.035, 0.18 * k), (x, y, z - 0.005), (pi / 2, 0, 0), bevel=0.01, seg_n=12)
    if g in ("cyan", "gold"):
        for ang in (0.0, pi / 4):
            P("torso", "trim", "box", (0.3 * k, 0.035, 0.02), (x, y, z), (0, 0, ang), bevel=0.008, detail=True)
            P("torso", "trim", "box", (0.035, 0.3 * k, 0.02), (x, y, z), (0, 0, ang), bevel=0.008, detail=True)
    elif g == "verdant":
        P("torso", "glow", "cone", (0.1 * k, 0.22 * k, 0.02), (x, y + 0.02, z - 0.03), seg_n=4, detail=True)
    elif g == "ember":
        P("torso", "glow", "box", (0.03, 0.18 * k, 0.02), (x, y, z - 0.03), detail=True)
        P("torso", "glow", "box", (0.12 * k, 0.03, 0.02), (x, y + 0.04, z - 0.03), (0, 0, 0.5), detail=True)
    P("torso", "glow", "sph", (0.07 * k, 0.07 * k, 0.04), (x, y, z - 0.03), seg_n=8, detail=g not in ("cyan", "red"))


# ============================================================================= heads
def face(u, s, b, eye_col="eye", glow_eyes=False, wide=1.0, ears=None, brows="hair"):
    """Stylised face on the head sphere: big eyes with glints, small nose, brows."""
    P = u.part
    P("head", "skin", "sph", (0.38 * wide, 0.4, 0.38), (0, HY, 0), seg_n=12)
    P("head", "skin", "sph", (0.07, 0.06, 0.06), (0, HY - 0.04, -0.19), seg_n=6, detail=True)   # nose
    for sx in (-1, 1):
        if glow_eyes:
            P("head", "glow", "sph", (0.09, 0.05, 0.04), (sx * 0.075, HY + 0.01, -0.17), seg_n=8)
        else:
            P("head", eye_col, "sph", (0.07, 0.09, 0.04), (sx * 0.075, HY + 0.01, -0.17), seg_n=8)
            P("head", "white", "sph", (0.025, 0.025, 0.02), (sx * 0.075 - 0.015, HY + 0.03, -0.19), seg_n=6, detail=True)
        if brows:
            P("head", brows, "box", (0.08, 0.02, 0.03), (sx * 0.08, HY + 0.08, -0.17), (0, 0, sx * 0.15), detail=True)
        if ears == "elf":
            P("head", "skin", "cone", (0.07, 0.3, 0.1), (sx * 0.21, HY + 0.06, 0.03), (0.25, 0, sx * -1.1), seg_n=5)
        elif ears == "goblin":
            P("head", "skin", "cone", (0.08, 0.42, 0.18), (sx * 0.26, HY + 0.04, 0.03), (0.15, 0, sx * -1.3), seg_n=5)
        elif ears == "round":
            P("head", "skin", "sph", (0.06, 0.1, 0.08), (sx * 0.19, HY, 0.0), seg_n=6)
    P("head", "ink", "box", (0.08, 0.015, 0.02), (0, HY - 0.1, -0.175), detail=True)               # mouth


def hair_mass(u, long=True, bangs=True, region="hair"):
    """Anime hair: a crown that sits above the skull (so the face stays visible), a fringe of pointed
    locks of varied length, flowing side locks framing the face and, if long, a back mass of strands."""
    P = u.part
    P("head", region, "sph", (0.44, 0.3, 0.44), (0, HY + 0.1, 0.03), seg_n=14)                 # crown
    P("head", region, "sph", (0.42, 0.34, 0.3), (0, HY + 0.02, 0.1), seg_n=12)                  # back of skull
    if bangs:
        for x, ln, rz in ((-0.15, 0.16, 0.45), (-0.08, 0.22, 0.22), (0.0, 0.18, 0.0), (0.08, 0.24, -0.2), (0.15, 0.15, -0.45)):
            P("head", region, "cone", (0.12, ln, 0.07), (x, HY + 0.17 - ln * 0.5, -0.17), (pi - 0.3, 0, rz), seg_n=4)
    for sx in (-1, 1):                                                                            # side locks
        P("head", region, "cone", (0.11, 0.36 if long else 0.24, 0.07), (sx * 0.19, HY - (0.08 if long else 0.02), -0.06),
          (pi - 0.08, 0, sx * -0.18), seg_n=4)
    if long:
        for k, (x, ln) in enumerate(((-0.14, 0.56), (-0.05, 0.66), (0.05, 0.62), (0.14, 0.52))):
            P("head", region, "cone", (0.17, ln, 0.1), (x, HY - ln * 0.32, 0.17), (pi + 0.18, 0, (k - 1.5) * -0.1), seg_n=5)


def head(u, s, b):
    P = u.part
    h = s["helm"]
    hy = HY
    if h == "knight":
        P("head", "armor", "cyl", (0.47, 0.38, 0.49), (0, hy - 0.02, 0), taper=0.95, bevel=0.05, seg_n=14)
        P("head", "armor", "hemi", (0.46, 0.2, 0.48), (0, hy + 0.16, 0), seg_n=12)
        P("head", "armor", "sph", (0.42, 0.42, 0.2), (0, hy - 0.02, -0.17), seg_n=12)
        P("head", "armor", "wedge", (0.09, 0.3, 0.08), (0, hy - 0.05, -0.255), bevel=0.008)
        P("head", "ink", "box", (0.34, 0.06, 0.06), (0, hy + 0.05, -0.255), (-0.1, 0, 0))
        P("head", "glow", "box", (0.08, 0.03, 0.03), (0.08, hy + 0.05, -0.285), mirror=True)
        P("head", "trim", "cyl", (0.5, 0.07, 0.52), (0, hy + 0.15, 0), bevel=0.015, seg_n=14)
        P("head", "trim", "cone", (0.05, 0.3, 0.36), (0, hy + 0.3, 0.02), (-0.25, 0, 0), seg_n=4)
        P("head", s["cloth_region"], "sph", (0.17, 0.3, 0.62), (0, hy + 0.36, 0.2), (0.45, 0, 0), seg_n=10)
    elif h == "crest":
        P("head", "armor", "sph", (0.46, 0.46, 0.48), (0, hy + 0.02, 0), seg_n=14)
        P("head", "armor_dk", "box", (0.36, 0.2, 0.1), (0, hy - 0.1, -0.19), bevel=0.04)
        P("head", "ink", "box", (0.32, 0.05, 0.05), (0, hy + 0.0, -0.225))
        P("head", "glow", "box", (0.07, 0.03, 0.03), (0.07, hy, -0.25), mirror=True)
        P("head", "trim", "cone", (0.06, 0.46, 0.44), (0, hy + 0.3, 0.06), (-0.35, 0, 0), seg_n=4)
        for sx in (-1, 1):
            P("head", "trim", "cone", (0.06, 0.28, 0.16), (sx * 0.25, hy + 0.1, 0.06), (-0.8, 0, -sx * 0.5), seg_n=4)
    elif h in ("hood", "hood_open"):
        if h == "hood_open":
            face(u, s, b)
        else:
            P("head", "ink", "sph", (0.36, 0.38, 0.3), (0, hy - 0.02, -0.04), seg_n=10)
            P("head", "glow", "sph", (0.07, 0.04, 0.03), (0.07, hy, -0.18), seg_n=6, mirror=True)
        P("head", "armor_dk", "sph", (0.48, 0.48, 0.48), (0, hy + 0.04, 0.05), seg_n=12)
        P("head", "armor_dk", "cone", (0.3, 0.3, 0.2), (0, hy + 0.22, 0.18), (-1.0, 0, 0), seg_n=8)
        P("head", "armor", "torus", (0.42, 0.1, 0.36), (0, hy - 0.02, -0.1), (pi / 2 - 0.3, 0, 0), ring=0.3, seg_n=12)
    elif h == "mage_hat":
        face(u, s, b, ears="round")
        if s.get("beard"):
            P("head", "beard", "cone", (0.3, 0.38, 0.2), (0, hy - 0.24, -0.1), (pi + 0.15, 0, 0), seg_n=8)
            P("head", "beard", "box", (0.22, 0.05, 0.05), (0, hy - 0.06, -0.19), bevel=0.02)
        P("head", "armor", "cyl", (0.74, 0.05, 0.74), (0, hy + 0.14, 0), bevel=0.015, seg_n=16)
        P("head", "armor", "cone", (0.4, 0.62, 0.4), (0, hy + 0.46, 0.06), (0.25, 0, 0), seg_n=12)
        P("head", "trim", "cyl", (0.42, 0.06, 0.42), (0, hy + 0.18, 0), seg_n=12)
        P("head", "glow", "sph", (0.09, 0.09, 0.06), (0, hy + 0.19, -0.2), seg_n=8)
    elif h == "hair":
        face(u, s, b, eye_col="eye")
        hair_mass(u)
        P("head", "trim", "torus", (0.42, 0.06, 0.42), (0, hy + 0.12, 0), ring=0.2, seg_n=14)
        P("head", "glow", "cone", (0.08, 0.14, 0.04), (0, hy + 0.17, -0.2), seg_n=4)
        P("head", "hair", "sph", (0.18, 0.3, 0.18), (0, hy + 0.12, 0.26), (0.9, 0, 0), seg_n=8)        # ponytail
    elif h == "bandana":
        face(u, s, b, ears="round")
        P("head", s["cloth_region"], "sph", (0.41, 0.24, 0.41), (0, hy + 0.1, 0.01), seg_n=12)
        P("head", s["cloth_region"], "cone", (0.1, 0.22, 0.05), (0.0, hy + 0.02, 0.22), (0.5, 0, 0.2), seg_n=4)
        if s.get("beard"):
            P("head", "beard", "sph", (0.32, 0.22, 0.2), (0, hy - 0.14, -0.08), seg_n=10)
            P("head", "beard", "box", (0.22, 0.05, 0.05), (0, hy - 0.06, -0.19), bevel=0.02)
        P("head", "ink", "box", (0.12, 0.08, 0.02), (0.075, hy + 0.01, -0.19), (0, 0, 0.3), detail=True)   # eye patch
    elif h in ("horns", "horned_helm"):
        if h == "horns":
            face(u, s, b, glow_eyes=True, brows=None)
            P("head", "skin", "box", (0.3, 0.06, 0.05), (0, hy + 0.06, -0.17), (0, 0, 0), bevel=0.02)  # heavy brow
            P("head", "white", "cone", (0.05, 0.08, 0.04), (0.06, hy - 0.12, -0.18), (pi, 0, 0), seg_n=4, mirror=True)
        else:
            P("head", "armor", "sph", (0.48, 0.46, 0.48), (0, hy + 0.02, 0), seg_n=14)
            P("head", "armor_dk", "cone", (0.36, 0.3, 0.12), (0, hy - 0.08, -0.2), (pi, 0, 0), seg_n=4)
            P("head", "ink", "box", (0.32, 0.05, 0.06), (0, hy + 0.02, -0.22), (0, 0, 0))
            P("head", "glow", "box", (0.08, 0.035, 0.03), (0.075, hy + 0.02, -0.25), (0, 0, 0.2), mirror=True)
            P("head", "trim", "box", (0.06, 0.24, 0.1), (0, hy + 0.15, -0.2), bevel=0.01)
        u.color("horn", c(0.9, 0.84, 0.72), "matte")
        big = 1.3 if h == "horned_helm" else 1.0
        for sx in (-1, 1):
            P("head", "horn", "cone", (0.13 * big, 0.36 * big, 0.13 * big), (sx * 0.24, hy + 0.2, 0.02), (0, 0, -sx * 0.9), seg_n=8)
            P("head", "horn", "cone", (0.1 * big, 0.26 * big, 0.1 * big), (sx * (0.34 + 0.08 * big), hy + 0.36 * big, 0.02), (0.3, 0, -sx * 0.1), seg_n=8)
    elif h in ("elf", "elf_hood", "elf_hair"):
        face(u, s, b, ears="elf", eye_col="eye" if h == "elf_hair" else "eye")
        if h == "elf_hood":
            hair_mass(u, long=False)
            P("head", "armor_dk", "sph", (0.46, 0.46, 0.46), (0, hy + 0.05, 0.06), seg_n=12)
            P("head", "armor_dk", "cone", (0.3, 0.44, 0.14), (0, hy + 0.3, 0.16), (-0.6, 0, 0), seg_n=6)
            P("head", "armor", "torus", (0.4, 0.1, 0.34), (0, hy - 0.02, -0.1), (pi / 2 - 0.3, 0, 0), ring=0.3, seg_n=12)
        else:
            hair_mass(u, long=True)
            P("head", "trim", "torus", (0.42, 0.05, 0.42), (0, hy + 0.11, 0), ring=0.2, seg_n=14)
            P("head", "leaf", "cone", (0.08, 0.16, 0.04), (0.1, hy + 0.17, -0.18), (0, 0, -0.4), seg_n=4) if "leaf" in u.palette else None
            if h == "elf_hair":
                P("head", "glow", "cone", (0.06, 0.16, 0.04), (0, hy + 0.18, -0.2), seg_n=4)
                for sx in (-1, 1):
                    P("head", "trim", "cone", (0.05, 0.26, 0.1), (sx * 0.14, hy + 0.24, 0.02), (1.0, 0, -sx * 0.5), seg_n=4)
    elif h == "treant":
        u.color("leaf", c(0.32, 0.62, 0.3), "cloth")
        P("head", "skin", "cyl", (0.42, 0.44, 0.4), (0, hy, 0), taper=0.85, bevel=0.03, seg_n=8)
        P("head", "ink", "sph", (0.12, 0.08, 0.06), (0.08, hy + 0.02, -0.19), seg_n=6, mirror=True)
        P("head", "glow", "sph", (0.07, 0.05, 0.04), (0.08, hy + 0.02, -0.21), seg_n=6, mirror=True)
        P("head", "armor_dk", "box", (0.3, 0.05, 0.05), (0, hy + 0.09, -0.2), bevel=0.02)
        P("head", "moss", "sph", (0.3, 0.18, 0.12), (0, hy - 0.16, -0.16), seg_n=8)       # mossy beard
        for k in range(5):
            a = k * 2 * pi / 5
            P("head", "leaf", "sph", (0.3, 0.24, 0.3), (cos(a) * 0.16, hy + 0.3 + (k % 2) * 0.06, sin(a) * 0.16), seg_n=8)
        for sx in (-1, 1):
            P("head", "skin", "cone", (0.06, 0.34, 0.06), (sx * 0.2, hy + 0.32, 0.04), (0, 0, -sx * 0.6), seg_n=5)
    elif h == "golem":
        P("head", "armor", "box", (0.4, 0.34, 0.38), (0, hy - 0.02, 0), bevel=0.07)
        P("head", "armor_dk", "box", (0.46, 0.1, 0.42), (0, hy + 0.12, 0), bevel=0.03)
        P("head", "ink", "box", (0.3, 0.06, 0.04), (0, hy, -0.19))
        P("head", "glow", "box", (0.08, 0.04, 0.03), (0.08, hy, -0.205), mirror=True)
        P("head", "glow", "box", (0.04, 0.1, 0.02), (0, hy + 0.14, -0.215), detail=True)
    elif h.startswith("goblin"):
        P("head", "skin", "sph", (0.5, 0.44, 0.46), (0, HY, -0.02), seg_n=12)
        P("head", "skin", "cone", (0.12, 0.16, 0.12), (0, HY - 0.03, -0.27), (-pi / 2, 0, 0), seg_n=6)    # long nose
        for sx in (-1, 1):
            P("head", "skin", "cone", (0.09, 0.46, 0.2), (sx * 0.3, HY + 0.04, 0.03), (0.15, 0, sx * -1.3), seg_n=5)
            P("head", "glow" if h == "goblin_hood" else "eye", "sph", (0.1, 0.08, 0.04), (sx * 0.1, HY + 0.04, -0.22), seg_n=8)
            P("head", "white", "cone", (0.035, 0.06, 0.03), (sx * 0.06, HY - 0.14, -0.2), (pi, 0, 0), seg_n=4)
        P("head", "ink", "box", (0.18, 0.02, 0.02), (0, HY - 0.12, -0.21), detail=True)
        if h == "goblin_hood":
            P("head", "armor_dk", "sph", (0.54, 0.46, 0.5), (0, HY + 0.08, 0.05), seg_n=12)
            P("head", "armor_dk", "cone", (0.3, 0.4, 0.2), (0, HY + 0.32, 0.18), (-0.9, 0, 0), seg_n=6)
            P("head", s["cloth_region"], "box", (0.4, 0.1, 0.06), (0, HY - 0.12, -0.2), bevel=0.02)   # face mask
        elif h == "goblin_goggles":
            P("head", "hair", "sph", (0.46, 0.2, 0.42), (0, HY + 0.15, 0.04), seg_n=10)
            P("head", "leather_dk", "box", (0.46, 0.06, 0.42), (0, HY + 0.08, 0.0), bevel=0.02)
            for sx in (-1, 1):
                P("head", "trim", "cyl", (0.14, 0.08, 0.14), (sx * 0.1, HY + 0.08, -0.2), (pi / 2, 0, 0), bevel=0.01, seg_n=10)
                P("head", "glow", "cyl", (0.1, 0.02, 0.1), (sx * 0.1, HY + 0.08, -0.24), (pi / 2, 0, 0), seg_n=10)
        elif h == "goblin_shroom":
            u.color("shroom", c(0.72, 0.24, 0.5), "cloth")
            P("head", "shroom", "hemi", (0.74, 0.34, 0.7), (0, HY + 0.16, 0.02), seg_n=14)
            for k in range(5):
                a = k * 2 * pi / 5 + 0.3
                P("head", "white", "sph", (0.1, 0.05, 0.1), (cos(a) * 0.22, HY + 0.3, sin(a) * 0.22), seg_n=6, detail=True)
        else:
            P("head", "armor_dk", "hemi", (0.46, 0.2, 0.44), (0, HY + 0.13, 0.0), seg_n=10)
    elif h.startswith("dwarf"):
        face(u, s, b, ears="round", brows="hair")
        P("head", "hair", "sph", (0.38, 0.4, 0.24), (0, HY - 0.16, -0.08), seg_n=10)                    # great beard
        P("head", "hair", "cone", (0.3, 0.32, 0.16), (0, HY - 0.4, -0.1), (pi, 0, 0), seg_n=6)
        P("head", "trim", "cyl", (0.08, 0.06, 0.08), (0, HY - 0.5, -0.1), seg_n=6)
        P("head", "hair", "box", (0.26, 0.05, 0.06), (0, HY - 0.06, -0.19), bevel=0.02)                 # moustache
        if h == "dwarf_braids":
            for sx in (-1, 1):
                for k in range(4):
                    P("head", "hair", "sph", (0.1, 0.11, 0.1), (sx * 0.17, HY - 0.08 - k * 0.1, 0.06), seg_n=6)
            P("head", "armor", "hemi", (0.42, 0.22, 0.42), (0, HY + 0.06, 0.01), seg_n=12)
            P("head", "trim", "cyl", (0.44, 0.06, 0.44), (0, HY + 0.07, 0.01), seg_n=12)
            for sx in (-1, 1):
                P("head", "trim", "cone", (0.04, 0.24, 0.14), (sx * 0.22, HY + 0.18, 0.04), (-0.4, 0, -sx * 0.5), seg_n=4)
        elif h == "dwarf_cap":
            P("head", "armor_dk", "sph", (0.42, 0.28, 0.42), (0, HY + 0.12, 0.01), seg_n=12)
            P("head", "trim", "cyl", (0.44, 0.06, 0.44), (0, HY + 0.07, 0.01), seg_n=12)
        else:
            P("head", "armor", "hemi", (0.44, 0.34, 0.44), (0, HY + 0.05, 0.01), seg_n=12)
            P("head", "trim", "cyl", (0.46, 0.07, 0.46), (0, HY + 0.06, 0.01), bevel=0.012, seg_n=12)
            P("head", "armor", "box", (0.06, 0.2, 0.06), (0, HY - 0.02, -0.21), bevel=0.01)              # nasal
            P("head", "trim", "box", (0.06, 0.22, 0.36), (0, HY + 0.2, 0.02), bevel=0.012)
            if h == "dwarf_horned":
                u.color("horn", c(0.9, 0.84, 0.72), "matte")
                for sx in (-1, 1):
                    P("head", "horn", "cone", (0.1, 0.34, 0.1), (sx * 0.28, HY + 0.18, 0.0), (0, 0, -sx * 1.0), seg_n=8)
    elif h == "oni":
        P("head", "armor", "sph", (0.5, 0.48, 0.46), (0, hy + 0.02, 0), seg_n=12)
        P("head", "cloth", "box", (0.4, 0.1, 0.06), (0, hy - 0.11, -0.21), bevel=0.02)
        P("head", "white", "cone", (0.06, 0.1, 0.04), (0.08, hy - 0.13, -0.24), (pi, 0, 0), seg_n=4, mirror=True)
        P("head", "glow", "box", (0.1, 0.05, 0.04), (0.1, hy + 0.05, -0.22), (0, 0, 0.25), mirror=True)
        u.color("horn", c(0.9, 0.85, 0.7), "matte")
        P("head", "horn", "cone", (0.12, 0.36, 0.12), (0, hy + 0.32, -0.04), (-0.3, 0, 0), seg_n=8)
        P("head", "trim", "box", (0.52, 0.06, 0.06), (0, hy + 0.12, -0.2), bevel=0.015)


# ============================================================================= weapons
def weapon(u, s, b):
    P = u.part
    w = s["weapon"]
    x, y = 0.33 * b, HAND
    tip = (x, y, -0.6)
    if w in ("sword", "crystal_sword"):
        P("arm_r", "leather", "cyl", (0.055, 0.24, 0.055), (x, y, 0.0), (pi / 2, 0, 0), seg_n=8)
        P("arm_r", "trim", "sph", (0.09, 0.09, 0.09), (x, y, 0.13), seg_n=8)
        P("arm_r", "trim", "box", (0.32, 0.06, 0.07), (x, y, -0.14), bevel=0.02)
        if w == "sword":
            P("arm_r", "steel_hi", "box", (0.1, 0.03, 0.78), (x, y, -0.56), bevel=0.012)
            P("arm_r", "steel_hi", "cone", (0.1, 0.16, 0.03), (x, y, -1.03), (-pi / 2, 0, 0), seg_n=4)
            P("arm_r", "steel_dk", "box", (0.026, 0.036, 0.56), (x, y, -0.48), detail=True)
            tip = (x, y, -1.1)
        else:
            P("arm_r", "glow", "box", (0.11, 0.05, 0.86), (x, y, -0.6), bevel=0.02)
            P("arm_r", "glow", "cone", (0.11, 0.2, 0.05), (x, y, -1.13), (-pi / 2, 0, 0), seg_n=4)
            P("arm_r", "trim", "sph", (0.1, 0.1, 0.08), (x, y, -0.15), seg_n=8)
            tip = (x, y, -1.2)
    elif w == "greatsword":
        P("arm_r", "leather", "cyl", (0.06, 0.34, 0.06), (x, y, 0.05), (pi / 2, 0, 0), seg_n=8)
        P("arm_r", "trim", "box", (0.4, 0.08, 0.09), (x, y, -0.15), bevel=0.02)
        P("arm_r", "armor", "box", (0.17, 0.045, 1.3), (x, y, -0.84), bevel=0.015)
        P("arm_r", "glow", "box", (0.04, 0.05, 1.15), (x, y, -0.8), detail=True)
        P("arm_r", "armor", "cone", (0.17, 0.24, 0.045), (x, y, -1.6), (-pi / 2, 0, 0), seg_n=4)
        tip = (x, y, -1.65)
    elif w == "axe":
        big = 1.35 if s.get("two_hand_axe") else 1.0
        P("arm_r", "wood", "cyl", (0.06, 0.9 * big, 0.06), (x, y, -0.3 * big), (pi / 2, 0, 0), seg_n=8)
        P("arm_r", "steel", "box", (0.06, 0.3 * big, 0.24 * big), (x, y + 0.15 * big, -0.66 * big), bevel=0.02)
        P("arm_r", "steel", "box", (0.05, 0.12 * big, 0.36 * big), (x, y + 0.3 * big, -0.66 * big), bevel=0.02)
        P("arm_r", "steel_hi", "box", (0.07, 0.04, 0.4 * big), (x, y + 0.37 * big, -0.66 * big), bevel=0.012)
        P("arm_r", "trim", "box", (0.08, 0.1, 0.12), (x, y, -0.66 * big), bevel=0.02)
        if s.get("two_hand_axe"):
            P("arm_r", "steel", "box", (0.06, 0.34, 0.26), (x, y - 0.18, -0.89), bevel=0.02)
            P("arm_r", "steel_hi", "box", (0.07, 0.04, 0.36), (x, y - 0.36, -0.89), bevel=0.012)
        tip = (x, y + 0.3, -0.7 * big)
    elif w == "club":
        P("arm_r", "armor", "cyl", (0.14, 1.0, 0.14), (x, y, -0.45), (-pi / 2, 0, 0), taper=2.0, seg_n=8)
        for k in range(4):
            a = k * pi / 2
            P("arm_r", "trim", "cone", (0.07, 0.16, 0.07), (x + cos(a) * 0.13, y + sin(a) * 0.13, -0.78), (0, 0, a - pi / 2), seg_n=5)
        P("arm_r", "glow", "box", (0.05, 0.05, 0.6), (x + 0.1, y, -0.66), detail=True)
        tip = (x, y, -0.95)
    elif w == "pillar":
        P("arm_r", "armor_dk", "cyl", (0.24, 1.3, 0.24), (x, y, -0.6), (-pi / 2, 0, 0), taper=1.4, seg_n=6)
        P("arm_r", "trim", "torus", (0.38, 0.1, 0.38), (x, y, -1.0), (pi / 2, 0, 0), ring=0.25, seg_n=10)
        P("arm_r", "glow", "cone", (0.12, 0.42, 0.12), (x, y, -1.4), (-pi / 2, 0, 0), seg_n=6)
        tip = (x, y, -1.3)
    elif w == "staff":
        P("arm_r", "wood", "cyl", (0.06, 1.7, 0.06), (x, y, -0.25), (pi / 2, 0, 0), seg_n=8)
        P("arm_r", "trim", "torus", (0.2, 0.2, 0.2), (x, y, -1.12), (0, 0, 0), ring=0.3, seg_n=10)
        P("arm_r", "glow", "cone", (0.12, 0.3, 0.12), (x, y, -1.02), (-pi / 2, 0, 0), seg_n=6)
        P("arm_r", "glow", "cone", (0.12, 0.12, 0.12), (x, y, -0.86), (pi / 2, 0, 0), seg_n=6)
        P("arm_r", "trim", "cyl", (0.08, 0.06, 0.08), (x, y, -0.8), (pi / 2, 0, 0), seg_n=8)
        tip = (x, y, -1.22)
    elif w == "sickle":
        P("arm_r", "wood", "cyl", (0.05, 0.4, 0.05), (x, y, -0.12), (pi / 2, 0, 0), seg_n=8)
        for k in range(5):
            a = 0.2 + k * 0.38
            P("arm_r", "steel_hi", "box", (0.03, 0.06, 0.14), (x, y + sin(a) * 0.2, -0.3 - cos(a) * 0.2 + 0.2), (-a, 0, 0), bevel=0.005)
        tip = (x, y + 0.2, -0.4)
    elif w == "dagger":
        P("arm_r", "leather", "cyl", (0.05, 0.14, 0.05), (x, y, 0.0), (pi / 2, 0, 0), seg_n=8)
        P("arm_r", "trim", "box", (0.16, 0.04, 0.05), (x, y, -0.08), bevel=0.01)
        P("arm_r", "steel_hi", "cone", (0.08, 0.42, 0.025), (x, y, -0.3), (-pi / 2, 0, 0), seg_n=4)
        tip = (x, y, -0.5)
    elif w == "flask":
        P("arm_r", "glass", "sph", (0.22, 0.24, 0.22), (x, y - 0.06, -0.06), seg_n=10) if _glass(u) else None
        P("arm_r", "glow", "sph", (0.15, 0.15, 0.15), (x, y - 0.07, -0.06), seg_n=8)
        P("arm_r", "wood", "cyl", (0.07, 0.1, 0.07), (x, y + 0.07, -0.06), seg_n=8)
        tip = (x, y - 0.06, -0.1)
    elif w == "hammer":
        P("arm_r", "wood", "cyl", (0.07, 1.05, 0.07), (x, y, -0.3), (pi / 2, 0, 0), seg_n=8)
        P("arm_r", "armor_dk", "box", (0.26, 0.26, 0.44), (x, y, -0.84), bevel=0.04)
        P("arm_r", "trim", "box", (0.28, 0.06, 0.46), (x, y, -0.84), bevel=0.015)
        P("arm_r", "glow", "box", (0.04, 0.12, 0.22), (x + 0.135, y, -0.84), mirror=False, detail=True)
        P("arm_r", "glow", "box", (0.04, 0.12, 0.22), (x - 0.135, y, -0.84), detail=True)
        tip = (x, y, -0.98)
    elif w == "branch":
        P("arm_r", "skin", "cyl", (0.15, 1.0, 0.15), (x, y, -0.42), (-pi / 2, 0, 0), taper=1.8, seg_n=7)
        P("arm_r", "armor_dk", "cyl", (0.06, 0.34, 0.06), (x + 0.08, y + 0.1, -0.62), (-pi / 2 + 0.6, 0, -0.5), seg_n=5)
        P("arm_r", "leaf", "sph", (0.28, 0.22, 0.28), (x + 0.12, y + 0.18, -0.78), seg_n=8)
        tip = (x, y, -0.92)
    elif w == "pick":
        P("arm_r", "wood", "cyl", (0.05, 0.72, 0.05), (x, y, -0.25), (pi / 2, 0, 0), seg_n=8)
        P("arm_r", "steel", "cone", (0.06, 0.28, 0.06), (x, y + 0.13, -0.58), seg_n=5)
        P("arm_r", "steel", "cone", (0.06, 0.28, 0.06), (x, y - 0.13, -0.58), (pi, 0, 0), seg_n=5)
        tip = (x, y + 0.2, -0.6)
    u.tip("arm_r", tip)


def _glass(u):
    u.color("glass", c(0.62, 0.8, 0.7), "metal")
    return True


def offhand(u, s, b):
    P = u.part
    o = s["offhand"]
    x, y = -0.33 * b, HAND
    cl = s["cloth_region"]
    if o == "tower_shield":
        sx, sz = x - 0.06, -0.21
        P("arm_l", "armor", "box", (0.64, 0.96, 0.08), (sx, 0.0, sz + 0.02), bevel=0.045)
        P("arm_l", cl, "box", (0.52, 0.84, 0.05), (sx, 0.0, sz - 0.025), bevel=0.03)
        P("arm_l", "trim", "box", (0.66, 0.06, 0.09), (sx, 0.45, sz), bevel=0.018)
        P("arm_l", "trim", "box", (0.66, 0.06, 0.09), (sx, -0.45, sz), bevel=0.018)
    elif o == "shield":
        P("arm_l", "armor", "cyl", (0.62, 0.07, 0.62), (x - 0.05, y + 0.04, -0.2), (pi / 2, 0, 0), bevel=0.02, seg_n=14)
        P("arm_l", cl, "cyl", (0.5, 0.04, 0.5), (x - 0.05, y + 0.04, -0.235), (pi / 2, 0, 0), seg_n=14)
        P("arm_l", "trim", "torus", (0.64, 0.08, 0.64), (x - 0.05, y + 0.04, -0.215), (pi / 2, 0, 0), ring=0.14, seg_n=16)
        P("arm_l", "trim", "sph", (0.16, 0.16, 0.1), (x - 0.05, y + 0.04, -0.26), seg_n=8)
        P("arm_l", "glow", "sph", (0.08, 0.08, 0.05), (x - 0.05, y + 0.04, -0.31), seg_n=6, detail=True)
    elif o == "spiked_shield":
        P("arm_l", "armor", "cyl", (0.66, 0.08, 0.66), (x - 0.05, y + 0.04, -0.2), (pi / 2, 0, 0), bevel=0.02, seg_n=6)
        P("arm_l", "trim", "torus", (0.68, 0.08, 0.68), (x - 0.05, y + 0.04, -0.21), (pi / 2, 0, pi / 6), ring=0.14, seg_n=6)
        u.color("horn", c(0.9, 0.84, 0.72), "matte")
        P("arm_l", "horn", "cone", (0.14, 0.3, 0.14), (x - 0.05, y + 0.04, -0.37), (-pi / 2, 0, 0), seg_n=6)
        P("arm_l", "glow", "box", (0.48, 0.05, 0.02), (x - 0.05, y + 0.04, -0.25), detail=True)
    elif o == "rune_shield":
        P("arm_l", "armor_dk", "cyl", (0.66, 0.09, 0.66), (x - 0.05, y + 0.04, -0.2), (pi / 2, 0, pi / 8), bevel=0.02, seg_n=8)
        P("arm_l", "trim", "torus", (0.68, 0.08, 0.68), (x - 0.05, y + 0.04, -0.21), (pi / 2, 0, pi / 8), ring=0.14, seg_n=8)
        P("arm_l", cl, "cyl", (0.4, 0.04, 0.4), (x - 0.05, y + 0.04, -0.245), (pi / 2, 0, pi / 8), seg_n=8)
        P("arm_l", "glow", "box", (0.05, 0.3, 0.02), (x - 0.05, y + 0.04, -0.27), detail=True)
        P("arm_l", "glow", "box", (0.18, 0.05, 0.02), (x - 0.05, y + 0.1, -0.27), (0, 0, 0.5), detail=True)
        P("arm_l", "glow", "box", (0.18, 0.05, 0.02), (x - 0.05, y - 0.02, -0.27), (0, 0, -0.5), detail=True)
    elif o == "dagger":
        P("arm_l", "leather", "cyl", (0.05, 0.14, 0.05), (x, y, 0.0), (pi / 2, 0, 0), seg_n=8)
        P("arm_l", "steel_hi", "cone", (0.08, 0.38, 0.025), (x, y, -0.27), (-pi / 2, 0, 0), seg_n=4)
    elif o == "flask":
        _glass(u)
        P("arm_l", "glass", "sph", (0.2, 0.22, 0.2), (x, y - 0.06, -0.06), seg_n=10)
        P("arm_l", "glow", "sph", (0.13, 0.13, 0.13), (x, y - 0.07, -0.06), seg_n=8)
        P("arm_l", "wood", "cyl", (0.07, 0.1, 0.07), (x, y + 0.07, -0.06), seg_n=8)
    elif o == "bow":
        # limbs run along the forearm z so the bow stands vertical when the arm is raised to aim
        P("arm_l", "wood", "cyl", (0.055, 0.62, 0.055), (x, y + 0.07, -0.3), (pi / 2 + 0.25, 0, 0), taper=0.6, seg_n=6)
        P("arm_l", "wood", "cyl", (0.055, 0.62, 0.055), (x, y + 0.07, 0.3), (pi / 2 - 0.25, 0, 0), taper=1.6, seg_n=6)
        P("arm_l", "trim", "cyl", (0.08, 0.16, 0.08), (x, y, 0), (pi / 2, 0, 0), seg_n=8)
        P("arm_l", "white", "box", (0.012, 0.012, 1.16), (x, y + 0.16, 0))
        P("arm_l", "glow", "cone", (0.06, 0.12, 0.06), (x, y - 0.08, 0), (pi, 0, 0), seg_n=5)
