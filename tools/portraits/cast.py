"""Loomfall dialogue cast for the AI-painted portraits (tools/portraits/make.py).

Each character is an original Loomfall design. `look` is the tag prompt for the base bust; the
expression variants repaint only the face (eyes, brows, mouth) so the character stays identical.
"""

STYLE = ("solo, single character, anime fantasy game character portrait, official art, upper body, waist up, three-quarter view, "
         "clean thin lineart, cel shading with soft painted gradients, detailed eyes, high fantasy, "
         "simple background, white background, masterpiece, best quality, very aesthetic")
NEG = ("multiple girls, multiple boys, 2girls, 2boys, character sheet, grid, collage, lowres, worst quality, low quality, bad anatomy, bad hands, extra fingers, missing fingers, text, logo, "
       "watermark, signature, username, frame, border, multiple views, photo, realistic, 3d, blurry, jpeg artifacts, "
       "cropped head, out of frame, nsfw, cleavage, gun, sci-fi, modern clothes")

# facing: "left" = the character looks toward the left edge of the image (placed on the right of the screen)
CAST = {
    "seraphine": dict(name="Seraphine Valcrest", title="Dawnblade Paladin", facing="right", seed=101,
        look="1girl, young woman paladin, long flowing pink hair, side locks, gold circlet with a small blue gem, "
             "bright blue eyes, ornate white and silver plate armor with gold filigree trim, pauldrons, "
             "white high collar, deep blue tabard with gold sun emblem, white cape"),
    "oren": dict(name="Archmagister Oren Hale", title="Solar Astronomer", facing="left", seed=202,
        look="1boy, old man, wise elderly archmage, swept back white hair, short neat white beard, round spectacles, "
             "warm amber eyes, deep blue scholar robes with gold star embroidery, high collar, brass astrolabe amulet, "
             "gentle kind grandfatherly smile, soft relaxed eyebrows, closed mouth, friendly, laugh lines, looking at viewer"),
    "tamsin": dict(name="Tamsin Rook", title="Spellblade Vanguard", facing="right", seed=303,
        look="1girl, young woman spellblade, short messy copper red hair, freckles, green eyes, confident, "
             "dark purple leather armor with teal sash, leather shoulder guard, small cyan crystal earring, "
             "sword hilt over shoulder"),
    "ilyrael": dict(name="Ilyrael Thornsong", title="Wind-Weaver", facing="left", seed=404,
        look="1boy, elf, long pointy ears, beautiful young elven man, long straight pale mint silver hair, "
             "green eyes, circlet of silver leaves, flowing forest green and cream robes with leaf embroidery, "
             "moss green mantle, crystal leaf pendant, serene"),
    "neve": dict(name="Neve of the Mists", title="Illusionist", facing="right", seed=505,
        look="1girl, elf, long pointy ears, young elven woman, lavender bob cut hair, violet eyes, mysterious smile, "
             "dark indigo hooded mage robes lowered hood, lilac silk trim, amethyst earrings, misty magic"),
    "barkhollow": dict(name="Old Barkhollow", title="Elder Treant", facing="left", seed=606,
        look="treant, no humans, upper body portrait of a wise old tree spirit, wooden humanoid, face carved from oak bark, "
             "large kind glowing green eyes, big bark nose, long hanging moss beard, leaf eyebrows, small crown of leafy twigs, "
             "bark shoulders and chest, isolated character, plain white background, no forest, no scenery"),
    "vharok": dict(name="Vharok the Unbound", title="Obsidian Warlord", facing="left", seed=707,
        look="1boy, demon warlord, mature man, ashen red-grey skin, long spiky black hair, large curved black horns, "
             "glowing red eyes with slit pupils, small fangs, menacing, black obsidian spiked plate armor with "
             "crimson trim, fur collar, villain"),
    "sallow": dict(name="Mother Sallow", title="Soul-Midwife", facing="left", seed=808,
        look="1girl, old woman, eerie elderly witch, pale grey skin, long thin grey hair, pale glowing eyes, "
             "dark tattered purple hooded robes, glowing pale blue soul crystal pendant on a chain, bone charms, creepy calm smile, villain, upper body"),
    "kezrith": dict(name="Kezrith", title="Rift-Herald", facing="left", seed=909,
        look="1boy, young demon, lavender skin, spiky white hair, small curled ivory horns, golden eyes with slit pupils, "
             "fang, smug grin, dark violet leather coat with purple rune glow, earring, trickster"),
    "grizzleguts": dict(name="Grizzleguts Pox", title="Hex-Bomb Chemist", facing="right", seed=1010,
        look="goblin, green skin, long pointed goblin ears, big crooked nose, yellow eyes, sharp grin with fangs, "
             "brass goggles on forehead, messy brown tufts of hair, patched leather apron, bandolier of glowing potion flasks, "
             "mad alchemist, solo, one goblin"),
    "morra": dict(name="Queen Morra Toadcrown", title="Beast Queen", facing="left", seed=1111,
        look="female goblin queen, green skin, long pointed goblin ears, dark green braided hair, orange eyes, "
             "proud fierce smile, small tusks, crown shaped like a toad made of gold, bone necklace, "
             "fur and leather mantle, tribal jewelry"),
    "skint": dict(name="Skint", title="Scavenger-Scout", facing="right", seed=1212,
        look="young goblin, green skin, long pointed goblin ears, big nose, bright blue eyes, nervous grin, "
             "worn brown hood, patched scavenger leather gear, scarf, satchel strap"),
    "brunhild": dict(name="Thane Brunhild Ashanvil", title="Geomancer-Thane", facing="right", seed=1313,
        look="1girl, dwarf woman, sturdy, fiery red hair in thick braids, freckles, amber eyes, determined, "
             "bronze rune headband, heavy dwarven plate armor with bronze trim and glowing orange runes, fur mantle"),
    "dorrik": dict(name="Dorrik Saltbeard", title="Rune-Shield Captain", facing="left", seed=1414,
        look="1boy, old dwarf, stout, huge braided white beard, bushy white eyebrows, blue eyes, big nose, "
             "steel dwarven helmet with bronze trim, heavy plate armor with glowing orange runes, gruff smile"),
    "grandfather_stone": dict(name="Grandfather Stone", title="Bound Ancestor", facing="left", seed=1515,
        look="stone golem, no humans, ancient carved granite face, glowing orange rune eyes, moss and cracks, "
             "bronze bands, glowing runes carved on stone chest, massive stone shoulders, fantasy construct"),
}

EXPR = {
    "neutral": "calm, neutral expression, closed mouth",
    "happy": "happy, smile, closed eyes, open mouth, ^_^",
    "angry": "angry, furrowed brow, glaring, clenched teeth, v-shaped eyebrows",
    "sad": "sad, downcast eyes, frown, worried eyebrows, teary eyes",
    "scared": "scared, frightened, wide eyes, sweat, trembling, open mouth",
    "shocked": "surprised, shocked, wide open eyes, small pupils, open mouth",
    "determined": "determined, serious, confident, slight frown, closed mouth",
    "smirk": "smirk, smug, half-closed eyes, one corner of mouth raised",
}
