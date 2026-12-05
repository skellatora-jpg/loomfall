"""Character sheets for the dialogue portraits (see gen_portraits.py)."""
import gen_portraits as G

SUN = {"bg": ((22, 20, 44), (64, 50, 96)), "frame": (196, 160, 92)}
VERDANT = {"bg": ((14, 30, 28), (40, 82, 66)), "frame": (150, 176, 120)}
ABYSS = {"bg": ((26, 10, 18), (78, 22, 36)), "frame": (120, 52, 70)}
MIRE = {"bg": ((18, 26, 16), (60, 76, 40)), "frame": (134, 120, 70)}
RUNE = {"bg": ((28, 20, 16), (86, 50, 30)), "frame": (176, 120, 70)}

FEM = {"eye_w": 31, "eye_h": 25, "lips": (236, 130, 150), "blush_base": 0.22, "lash": (54, 30, 50)}
MASC = {"eye_w": 29, "eye_h": 19, "lashes": 0.0, "wing": 0.2, "jaw": 1.12, "chin": 0.94, "brow_h": 1.35, "neck": 1.25, "brow_lift": -2}


def _c(base, *mods):
    out = dict(base)
    for m in mods:
        out.update(m)
    return out


CAST = [
    # ----------------------------------------------------------- Sun-Crested Orders
    _c({"id": "seraphine", "name": "Seraphine Valcrest", "title": "Dawnblade Paladin",
        "skin": (252, 226, 212), "hair": (246, 150, 190), "eye_col": (64, 170, 230), "accent": (110, 230, 255),
        "hair_style": G.style_long, "outfit": "armor", "metal": (226, 230, 240), "trim": (232, 190, 96),
        "cloth": (60, 60, 110), "cloth2": (240, 120, 170), "cape": (232, 96, 150), "acc": [G.circlet]}, SUN, FEM),
    _c({"id": "oren", "name": "Archmagister Oren Hale", "title": "Solar Astronomer",
        "skin": (238, 204, 180), "hair": (236, 236, 240), "eye_col": (200, 150, 60), "accent": (255, 210, 110),
        "hair_style": G.style_swept_back, "outfit": "robe", "cloth": (40, 54, 120), "cloth2": (230, 200, 120), "trim": (232, 190, 96),
        "inner": (30, 30, 60), "amulet": True, "glasses": True, "beard": "short", "beard_col": (236, 236, 240), "age": 1.0}, SUN, MASC),
    _c({"id": "tamsin", "name": "Tamsin Rook", "title": "Spellblade Vanguard",
        "skin": (246, 214, 190), "hair": (210, 100, 60), "eye_col": (90, 190, 120), "accent": (110, 230, 255),
        "hair_style": G.style_short_messy, "outfit": "leather", "cloth": (70, 64, 88), "cloth2": (40, 140, 170), "trim": (130, 90, 60),
        "pad": (110, 100, 120), "freckles": True, "comic": True, "earring": (110, 230, 255)}, SUN, FEM, {"blush_base": 0.1}),
    # ----------------------------------------------------------- Verdant Choir
    _c({"id": "ilyrael", "name": "Ilyrael Thornsong", "title": "Wind-Weaver",
        "skin": (246, 232, 220), "hair": (196, 226, 214), "eye_col": (80, 200, 150), "accent": (150, 255, 200),
        "hair_style": G.style_long, "outfit": "robe", "cloth": (40, 96, 80), "cloth2": (220, 230, 200), "trim": (200, 220, 170),
        "inner": (24, 50, 44), "ears": "elf", "mantle": (70, 130, 90), "amulet": True, "acc": [G.leaf_circlet]},
       VERDANT, MASC, {"jaw": 1.0, "chin": 1.02, "eye_h": 21, "eye_w": 30, "brow_h": 1.0}),
    _c({"id": "neve", "name": "Neve of the Mists", "title": "Illusionist",
        "skin": (244, 226, 222), "hair": (200, 186, 236), "eye_col": (150, 110, 220), "accent": (220, 170, 255),
        "hair_style": G.style_bob, "outfit": "robe", "cloth": (52, 44, 90), "cloth2": (180, 160, 230), "trim": (210, 200, 240),
        "inner": (30, 26, 56), "ears": "elf", "amulet": True, "earring": (170, 120, 220)}, VERDANT, FEM),
    {"id": "barkhollow", "name": "Old Barkhollow", "title": "Elder Treant", "kind": "treant", "accent": (170, 255, 150),
     **VERDANT},
    # ----------------------------------------------------------- Abyssal Host
    _c({"id": "vharok", "name": "Vharok the Unbound", "title": "Obsidian Warlord",
        "skin": (176, 104, 110), "hair": (40, 32, 44), "eye_col": (255, 80, 50), "accent": (255, 70, 60),
        "hair_style": G.style_spiky_long, "outfit": "demon_armor", "metal": (66, 56, 76), "trim": (190, 60, 60),
        "cloth": (40, 20, 30), "cloth2": (120, 30, 40), "horns": 1.15, "horn": (54, 44, 56), "glow_eyes": True, "pupil": "slit",
        "fangs": True, "brow_col": (30, 20, 30)}, ABYSS, MASC, {"jaw": 1.04, "chin": 1.1, "face_w": 0.95, "shoulders": 1.1, "eye_h": 16, "brow_rest": (-4, 3), "skin": (170, 120, 128)}),
    _c({"id": "sallow", "name": "Mother Sallow", "title": "Soul-Midwife",
        "skin": (206, 196, 204), "hair": (120, 110, 120), "eye_col": (200, 220, 230), "accent": (180, 255, 220),
        "hair_style": G.style_fringe_only, "outfit": "robe", "cloth": (40, 30, 44), "cloth2": (110, 90, 120), "trim": (150, 140, 150),
        "inner": (20, 14, 22), "hood": (66, 50, 70), "age": 1.4, "glow_eyes": True, "amulet": True, "mantle": (50, 40, 56),
        "lips": (120, 90, 110)}, ABYSS, FEM, {"blush_base": 0.0, "eye_h": 21, "brow_rest": (-2, 2)}),
    _c({"id": "kezrith", "name": "Kezrith", "title": "Rift-Herald",
        "skin": (150, 120, 190), "hair": (236, 232, 246), "eye_col": (255, 200, 60), "accent": (200, 120, 255),
        "hair_style": G.style_spiky_long, "outfit": "leather", "cloth": (40, 26, 60), "cloth2": (150, 60, 200), "trim": (90, 60, 110),
        "pad": (70, 50, 90), "horns": 0.6, "horn": (230, 220, 200), "horn_curl": 0.6, "pupil": "slit", "fangs": True, "comic": True,
        "earring": (200, 120, 255), "glow_eyes": True}, ABYSS, MASC, {"jaw": 1.02, "chin": 1.05, "brow_rest": (-2, 3)}),
    # ----------------------------------------------------------- Mirefang Clans
    _c({"id": "grizzleguts", "name": "Grizzleguts Pox", "title": "Hex-Bomb Chemist",
        "skin": (140, 186, 100), "hair": (90, 70, 60), "eye_col": (240, 180, 40), "accent": (255, 120, 220),
        "hair_style": G.style_bald_tufts, "outfit": "goblin", "cloth": (110, 84, 60), "cloth2": (150, 120, 80), "trim": (176, 128, 64),
        "ears": "goblin", "nose": 1.7, "fangs": True, "comic": True, "flasks": True, "acc": [G.goggles], "mouth_w": 1.35,
        "iris": 0.9}, MIRE, MASC, {"eye_w": 31, "eye_h": 24, "face_w": 1.04, "jaw": 1.0, "chin": 0.9}),
    _c({"id": "morra", "name": "Queen Morra Toadcrown", "title": "Beast Queen",
        "skin": (120, 170, 110), "hair": (40, 70, 50), "eye_col": (230, 120, 40), "accent": (110, 230, 140),
        "hair_style": G.style_braids_dwarf, "outfit": "goblin", "cloth": (70, 60, 50), "cloth2": (120, 90, 60), "trim": (196, 160, 70),
        "ears": "goblin", "nose": 1.45, "fangs": True, "bones": True, "mantle": (120, 96, 70), "acc": [G.toad_crown],
        "earring": (196, 160, 70)}, MIRE, FEM, {"lips": (90, 110, 80), "blush_base": 0.0}),
    _c({"id": "skint", "name": "Skint", "title": "Scavenger-Scout",
        "skin": (160, 190, 110), "hair": (60, 50, 44), "eye_col": (120, 220, 255), "accent": (255, 200, 90),
        "hair_style": G.style_fringe_only, "outfit": "leather", "cloth": (80, 70, 60), "cloth2": (160, 70, 50), "trim": (110, 80, 60),
        "pad": (100, 90, 80), "hood": (96, 84, 70), "ears": "goblin", "nose": 1.5, "fangs": True, "comic": True, "mouth_w": 1.2},
       MIRE, MASC, {"eye_w": 32, "eye_h": 25, "jaw": 1.0, "chin": 0.92}),
    # ----------------------------------------------------------- Runeforged Holds
    _c({"id": "brunhild", "name": "Thane Brunhild Ashanvil", "title": "Geomancer-Thane",
        "skin": (240, 200, 176), "hair": (200, 80, 50), "eye_col": (230, 140, 60), "accent": (255, 150, 60),
        "hair_style": G.style_braids_dwarf, "outfit": "dwarf_armor", "metal": (170, 160, 150), "trim": (200, 140, 70),
        "cloth": (90, 50, 40), "cloth2": (150, 80, 50), "freckles": True, "acc": [G.rune_band], "nose": 1.2},
       RUNE, FEM, {"face_w": 1.06, "jaw": 1.08, "shoulders": 1.1}),
    _c({"id": "dorrik", "name": "Dorrik Saltbeard", "title": "Rune-Shield Captain",
        "skin": (232, 190, 166), "hair": (230, 228, 224), "eye_col": (90, 140, 200), "accent": (255, 150, 60),
        "hair_style": G.style_none, "outfit": "dwarf_armor", "metal": (160, 156, 150), "trim": (200, 150, 80),
        "cloth": (60, 50, 60), "cloth2": (110, 90, 80), "beard": "full", "beard_col": (232, 230, 226), "acc": [G.dwarf_helm],
        "nose": 1.4, "age": 0.8}, RUNE, MASC, {"face_w": 1.08, "jaw": 1.2, "shoulders": 1.12}),
    {"id": "grandfather_stone", "name": "Grandfather Stone", "title": "Bound Ancestor", "kind": "golem", "accent": (255, 160, 70),
     **RUNE},
]
