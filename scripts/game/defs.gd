class_name Defs
## Data-driven definitions for factions, units, buildings, abilities, items and biomes.
## Mirrors FACTIONS.md. Everything gameplay-tunable lives here.

const TEAM_PLAYER := 1
const TEAM_AI := 2
const TEAM_CREEP := 3
const TEAM_WILD := 4
const TEAM_P3 := 5
const TEAM_P4 := 6
const PLAYER_TEAMS := [1, 2, 5, 6]

const TEAM_COLORS := {
	1: Color(0.93, 0.36, 0.62),
	2: Color(0.28, 0.58, 0.98),
	3: Color(0.45, 0.30, 0.55),
	4: Color(0.80, 0.70, 0.50),
	5: Color(1.0, 0.62, 0.22),
	6: Color(0.30, 0.85, 0.72),
}

const RES_NAMES := ["gold", "timber", "stone", "aether"]

const FACTIONS := {
	"sun": {
		"name": "Sun-Crested Orders", "short": "Humans",
		"desc": "Caped plate-knights, spellblades and shrine-priests sworn to the domed ley-sanctums.",
		"hq": "sanctum", "worker": "acolyte", "hero": "seraphine",
		"builds": ["hearth", "barracks", "obelisk", "spire", "sunshrine"],
		"start_army": ["knight", "knight", "ranger"],
		"playable": true,
	},
	"abyss": {
		"name": "Abyssal Host", "short": "Demonic",
		"desc": "Obsidian-born warbands that harvest the essence of the fallen through blood-rifts.",
		"hq": "riftkeep", "worker": "thrall", "hero": "vharok",
		"builds": ["bloodpit", "warpit", "soulwell", "blightspire", "hellforge"],
		"start_army": ["bloodguard", "bloodguard", "hexcaster"],
		"playable": true,
	},
	"verdant": {"name": "Verdant Choir", "short": "Elves", "desc": "Living tree-fortresses and spirit-weavers. (Milestone 2)", "playable": false},
	"mire": {"name": "Mirefang Clans", "short": "Goblins", "desc": "Hex-bombs, war-toads and tunnel networks. (Milestone 2)", "playable": false},
	"rune": {"name": "Runeforged Holds", "short": "Dwarves", "desc": "Relocatable rune-monoliths and bound golems. (Milestone 2)", "playable": false},
}

# role: worker / melee / ranged / caster / hero / creature / boss
# cost keys: g t s a ; proj: "" for melee
const UNITS := {
	# ---------------- Sun-Crested Orders ----------------
	"acolyte": {"name": "Acolyte", "faction": "sun", "role": "worker", "model": "human_worker",
		"hp": 220, "armor": 0, "dmg": 6, "range": 1.2, "cd": 1.3, "speed": 4.6, "sight": 14,
		"cost": {"g": 50}, "supply": 1, "time": 12.0, "radius": 0.45,
		"desc": "Robed shrine-acolyte. Gathers gold, timber and stone; raises and repairs structures."},
	"knight": {"name": "Crested Knight", "faction": "sun", "role": "melee", "model": "human_knight",
		"hp": 520, "armor": 3, "dmg": 18, "range": 1.4, "cd": 1.25, "speed": 4.4, "sight": 14,
		"cost": {"g": 110, "t": 30}, "supply": 2, "time": 16.0, "radius": 0.55, "shield": true,
		"abilities": ["shield_bash", "war_cry"],
		"desc": "Caped heavy plate-knight with sword and tower shield. Blocks frontal blows."},
	"ranger": {"name": "Ranger", "faction": "sun", "role": "ranged", "model": "human_ranger",
		"hp": 300, "armor": 1, "dmg": 16, "range": 13.0, "cd": 1.5, "speed": 4.7, "sight": 16,
		"cost": {"g": 80, "t": 40}, "supply": 2, "time": 15.0, "radius": 0.5, "proj": "arrow",
		"abilities": ["volley", "evade"],
		"desc": "Longbow sharpshooter loosing crystal-tipped, glowing arrows."},
	"spellblade": {"name": "Spellblade", "faction": "sun", "role": "melee", "model": "human_spellblade",
		"hp": 440, "armor": 2, "dmg": 26, "range": 1.5, "cd": 1.0, "speed": 5.3, "sight": 15,
		"cost": {"g": 120, "t": 20, "a": 20}, "supply": 2, "time": 18.0, "radius": 0.5, "tier": 2,
		"abilities": ["blink_strike", "resonant_burst"],
		"desc": "Crystal-imbued duelist. Fast, hard-hitting, blinks through enemy lines."},
	"mage": {"name": "Arcane Mage", "faction": "sun", "role": "caster", "model": "human_mage",
		"hp": 280, "armor": 0, "dmg": 28, "range": 12.0, "cd": 2.0, "speed": 4.3, "sight": 16,
		"cost": {"g": 100, "a": 50}, "supply": 2, "time": 20.0, "radius": 0.5, "proj": "orb", "splash": 2.2, "tier": 2,
		"abilities": ["ley_lance", "frost_nova"],
		"desc": "Ley-sorcerer hurling splashing orbs of condensed starlight."},
	"seraphine": {"name": "Seraphine Valcrest", "title": "Dawnblade Paladin", "faction": "sun", "role": "hero", "model": "hero_seraphine",
		"hp": 1100, "armor": 5, "dmg": 34, "range": 1.6, "cd": 1.05, "speed": 5.0, "sight": 18, "mana": 200,
		"cost": {"g": 0}, "supply": 0, "time": 30.0, "radius": 0.6, "shield": true,
		"abilities": ["radiant_slash", "dawn_aegis", "lightbound_charge", "sunfall"],
		"desc": "Knight-Commander of the Sun-Crest. Radiant blade, unbreakable will."},
	"sellsword": {"name": "Liberated Sellsword", "faction": "neutral", "role": "melee", "model": "merc",
		"hp": 480, "armor": 2, "dmg": 20, "range": 1.4, "cd": 1.1, "speed": 4.8, "sight": 14,
		"cost": {}, "supply": 0, "time": 1.0, "radius": 0.5, "abilities": ["war_cry"],
		"desc": "Freed captive mercenary, sworn to whoever broke their chains."},
	# ---------------- Abyssal Host ----------------
	"thrall": {"name": "Thrall", "faction": "abyss", "role": "worker", "model": "demon_worker",
		"hp": 240, "armor": 0, "dmg": 7, "range": 1.2, "cd": 1.3, "speed": 4.5, "sight": 14,
		"cost": {"g": 50}, "supply": 1, "time": 12.0, "radius": 0.45,
		"desc": "Horned laborer bound by blood-oath. Gathers and raises obsidian structures."},
	"bloodguard": {"name": "Bloodguard", "faction": "abyss", "role": "melee", "model": "demon_guard",
		"hp": 560, "armor": 2, "dmg": 20, "range": 1.4, "cd": 1.3, "speed": 4.4, "sight": 14,
		"cost": {"g": 110, "t": 30}, "supply": 2, "time": 16.0, "radius": 0.55, "shield": true,
		"abilities": ["shield_bash", "blood_frenzy"],
		"desc": "Obsidian-plated axe warrior with a spiked shield."},
	"hexcaster": {"name": "Hexcaster", "faction": "abyss", "role": "ranged", "model": "demon_caster",
		"hp": 290, "armor": 0, "dmg": 17, "range": 12.0, "cd": 1.5, "speed": 4.5, "sight": 15,
		"cost": {"g": 80, "t": 40}, "supply": 2, "time": 15.0, "radius": 0.5, "proj": "hellbolt",
		"abilities": ["hex_volley", "evade"],
		"desc": "Hurls hissing bolts of hellfire from a horned staff."},
	"brute": {"name": "Obsidian Brute", "faction": "abyss", "role": "melee", "model": "demon_brute",
		"hp": 980, "armor": 3, "dmg": 34, "range": 1.9, "cd": 1.7, "speed": 3.9, "sight": 13,
		"cost": {"g": 170, "t": 40, "a": 30}, "supply": 4, "time": 24.0, "radius": 0.9, "splash": 1.8, "tier": 2,
		"abilities": ["ground_slam", "blood_frenzy"],
		"desc": "Hulking obsidian juggernaut. Slams the earth to scatter infantry."},
	"vharok": {"name": "Vharok the Unbound", "title": "Obsidian Warlord", "faction": "abyss", "role": "hero", "model": "hero_vharok",
		"hp": 1250, "armor": 4, "dmg": 38, "range": 1.7, "cd": 1.15, "speed": 4.9, "sight": 18, "mana": 200,
		"cost": {"g": 0}, "supply": 0, "time": 30.0, "radius": 0.7,
		"abilities": ["cleave", "hellfire_roar", "rift_leap", "cataclysm"],
		"desc": "A demon who would rule, not devour. Wields a greatblade of living obsidian."},
	# ---------------- Neutrals ----------------
	"brigand": {"name": "Pale Brigand", "faction": "neutral", "role": "melee", "model": "brigand",
		"hp": 360, "armor": 1, "dmg": 15, "range": 1.4, "cd": 1.2, "speed": 4.4, "sight": 10,
		"radius": 0.5, "xp": 40, "bounty": 20, "desc": "Deserter turned slaver, guarding captives."},
	"stalker": {"name": "Shadow Stalker", "faction": "neutral", "role": "creature", "model": "stalker",
		"hp": 340, "armor": 1, "dmg": 16, "range": 1.5, "cd": 1.0, "speed": 6.0, "sight": 10,
		"radius": 0.6, "xp": 45, "bounty": 25, "desc": "Smoke-furred hunting cat. Packs guard ley-gold."},
	"tortoise": {"name": "Stone-Shell Tortoise", "faction": "neutral", "role": "creature", "model": "tortoise",
		"hp": 900, "armor": 6, "dmg": 26, "range": 1.8, "cd": 2.0, "speed": 2.6, "sight": 9,
		"radius": 1.2, "xp": 80, "bounty": 40, "desc": "Ancient crystal-backed tortoise. Slow, unbreakable."},
	"stag": {"name": "Ley-Stag", "faction": "neutral", "role": "creature", "model": "stag",
		"hp": 200, "armor": 0, "dmg": 8, "range": 1.4, "cd": 1.5, "speed": 7.0, "sight": 12,
		"radius": 0.6, "xp": 15, "bounty": 5, "passive": true, "desc": "Glowing-antlered stag. Flees from battle."},
	"guardian": {"name": "Corrupted Shrine Guardian", "faction": "neutral", "role": "boss", "model": "guardian",
		"hp": 4200, "armor": 6, "dmg": 70, "range": 3.2, "cd": 2.2, "speed": 3.6, "sight": 14,
		"radius": 2.0, "xp": 600, "bounty": 400, "splash": 3.5, "abilities": ["boss_slam", "boss_roar"],
		"desc": "A stone oni-warden twisted by Hollow-tone. Guards the Heart of the Old Shrine."},
}

# Buildings. size = footprint width in metres (square). trains = unit ids. res = research ids.
const BUILDINGS := {
	"sanctum": {"name": "Crystal Sanctum", "faction": "sun", "model": "sanctum", "hp": 2600, "armor": 5, "size": 10,
		"cost": {"g": 400, "t": 200, "s": 200}, "time": 90.0, "supply": 12, "dropoff": true, "sight": 18,
		"trains": ["acolyte"], "research": ["tier2"], "hq": true,
		"desc": "Domed ley-sanctum. Trains Acolytes, receives resources, ascends to Tier II."},
	"hearth": {"name": "Hearth Hall", "faction": "sun", "model": "hearth", "hp": 650, "armor": 2, "size": 5,
		"cost": {"g": 80, "t": 60}, "time": 25.0, "supply": 10, "sight": 10, "hotkey": "Q",
		"desc": "Pilgrim lodgings. Provides 10 supply."},
	"barracks": {"name": "Knight Barracks", "faction": "sun", "model": "barracks", "hp": 1300, "armor": 4, "size": 8,
		"cost": {"g": 160, "t": 100, "s": 40}, "time": 45.0, "sight": 12, "hotkey": "W",
		"trains": ["knight", "ranger", "spellblade"], "research": ["steel", "plate"],
		"desc": "Torii-gated hall. Trains Knights, Rangers and (Tier II) Spellblades."},
	"obelisk": {"name": "Ley Obelisk", "faction": "sun", "model": "obelisk", "hp": 500, "armor": 3, "size": 3,
		"cost": {"g": 60, "s": 60}, "time": 22.0, "aether": 1.2, "sight": 10, "hotkey": "E", "near_crystal": true,
		"desc": "Draws Aether from nearby Ley-Crystals (+Æ per second). Must be built within 12 m of crystals."},
	"spire": {"name": "Watch Spire", "faction": "sun", "model": "spire", "hp": 800, "armor": 5, "size": 4,
		"cost": {"g": 100, "t": 40, "s": 80}, "time": 35.0, "sight": 18, "hotkey": "R",
		"attack": {"dmg": 22, "range": 15.0, "cd": 1.4, "proj": "orb"},
		"desc": "Arcane watchtower firing ley-orbs at intruders."},
	"sunshrine": {"name": "Sun Shrine", "faction": "sun", "model": "sunshrine", "hp": 1000, "armor": 3, "size": 7,
		"cost": {"g": 180, "t": 120, "s": 80}, "time": 45.0, "sight": 12, "hotkey": "Z", "tier": 2,
		"trains": ["mage"], "research": ["ley_focus"],
		"desc": "Solar-mana observatory. Trains Arcane Mages."},
	# ---------------- Abyssal ----------------
	"riftkeep": {"name": "Rift-Keep", "faction": "abyss", "model": "riftkeep", "hp": 2700, "armor": 5, "size": 10,
		"cost": {"g": 400, "t": 200, "s": 200}, "time": 90.0, "supply": 12, "dropoff": true, "sight": 18,
		"trains": ["thrall"], "research": ["tier2"], "hq": true,
		"desc": "An obsidian citadel around a bleeding rift. Trains Thralls, receives resources."},
	"bloodpit": {"name": "Blood Pit", "faction": "abyss", "model": "bloodpit", "hp": 700, "armor": 2, "size": 5,
		"cost": {"g": 80, "t": 60}, "time": 25.0, "supply": 10, "sight": 10, "hotkey": "Q",
		"desc": "Spawning pool of the Host. Provides 10 supply."},
	"warpit": {"name": "War Pit", "faction": "abyss", "model": "warpit", "hp": 1350, "armor": 4, "size": 8,
		"cost": {"g": 160, "t": 100, "s": 40}, "time": 45.0, "sight": 12, "hotkey": "W",
		"trains": ["bloodguard", "hexcaster", "brute"], "research": ["steel", "plate"],
		"desc": "Spiked fighting pit. Trains Bloodguard, Hexcasters and (Tier II) Brutes."},
	"soulwell": {"name": "Soul-Well", "faction": "abyss", "model": "soulwell", "hp": 520, "armor": 3, "size": 3,
		"cost": {"g": 60, "s": 60}, "time": 22.0, "aether": 1.2, "sight": 10, "hotkey": "E", "near_crystal": true,
		"desc": "Siphons ley-crystals into Essence (Aether). Must be built within 12 m of crystals."},
	"blightspire": {"name": "Blight Spire", "faction": "abyss", "model": "blightspire", "hp": 820, "armor": 5, "size": 4,
		"cost": {"g": 100, "t": 40, "s": 80}, "time": 35.0, "sight": 18, "hotkey": "R",
		"attack": {"dmg": 22, "range": 15.0, "cd": 1.4, "proj": "hellbolt"},
		"desc": "Jagged spire spitting hellfire."},
	"hellforge": {"name": "Hellforge", "faction": "abyss", "model": "hellforge", "hp": 1050, "armor": 3, "size": 7,
		"cost": {"g": 180, "t": 120, "s": 80}, "time": 45.0, "sight": 12, "hotkey": "Z", "tier": 2,
		"trains": ["hexcaster"], "research": ["ley_focus"],
		"desc": "Magma-fed forge of the Host. Empowers casters."},
	# ---------------- Neutral world objects ----------------
	"cage": {"name": "Captive Cage", "faction": "neutral", "model": "cage", "hp": 600, "armor": 2, "size": 4, "sight": 0,
		"desc": "Captured mercenaries. Break the cage to free them — they will join you."},
	"unstable": {"name": "Unstable Mana-Crystal", "faction": "neutral", "model": "unstable", "hp": 60, "armor": 0, "size": 2, "sight": 0,
		"object": true, "desc": "Overcharged ley-crystal. Detonates violently when struck."},
}

const RESEARCH := {
	"tier2": {"name": "Ascend to Tier II", "cost": {"g": 300, "t": 200, "s": 150}, "time": 50.0,
		"desc": "Unlocks Spellblades/Brutes, Mages and Tier II structures."},
	"steel": {"name": "Ley-Forged Steel", "cost": {"g": 150, "t": 75, "a": 25}, "time": 35.0,
		"desc": "+3 damage for all melee units."},
	"plate": {"name": "Crystal Plate", "cost": {"g": 150, "s": 100}, "time": 35.0,
		"desc": "+2 armour for all units."},
	"ley_focus": {"name": "Ley Focus", "cost": {"g": 125, "a": 75}, "time": 35.0,
		"desc": "+25% damage for ranged units and casters."},
}

# kind: how it's cast. "self" (instant around caster), "dir" (direction / nearest enemy), "buff".
const ABILITIES := {
	"shield_bash": {"name": "Shield Bash", "cd": 9.0, "mana": 0, "desc": "Slam the shield forward: damage and stun enemies in front for 1.2s.", "glyph": "shield"},
	"war_cry": {"name": "War Cry", "cd": 20.0, "mana": 0, "desc": "Nearby allies gain +25% damage for 8s.", "glyph": "horn"},
	"volley": {"name": "Volley", "cd": 10.0, "mana": 0, "desc": "Loose a fan of five arrows.", "glyph": "arrows"},
	"evade": {"name": "Evasive Leap", "cd": 8.0, "mana": 0, "desc": "Leap backwards out of melee.", "glyph": "wing"},
	"blink_strike": {"name": "Blink Strike", "cd": 9.0, "mana": 0, "desc": "Blink to an enemy up to 10 m away and strike for double damage.", "glyph": "blink"},
	"resonant_burst": {"name": "Resonant Burst", "cd": 14.0, "mana": 0, "desc": "Release the blade's stored resonance in a 4 m burst.", "glyph": "burst"},
	"ley_lance": {"name": "Ley Lance", "cd": 9.0, "mana": 0, "desc": "A piercing beam of starlight through all enemies in a line.", "glyph": "lance"},
	"frost_nova": {"name": "Frost Nova", "cd": 16.0, "mana": 0, "desc": "Freeze nearby enemies: damage and slow.", "glyph": "snow"},
	"blood_frenzy": {"name": "Blood Frenzy", "cd": 18.0, "mana": 0, "desc": "+40% attack speed for 7s.", "glyph": "drop"},
	"hex_volley": {"name": "Hex Volley", "cd": 10.0, "mana": 0, "desc": "Three hellbolts that slow their targets.", "glyph": "arrows"},
	"ground_slam": {"name": "Ground Slam", "cd": 12.0, "mana": 0, "desc": "Smash the earth: damage and knockback around you.", "glyph": "burst"},
	# heroes
	"radiant_slash": {"name": "Radiant Slash", "cd": 6.0, "mana": 25, "desc": "A crescent of dawn-light hits all enemies in a wide cone.", "glyph": "crescent"},
	"dawn_aegis": {"name": "Dawn Aegis", "cd": 18.0, "mana": 60, "desc": "Shield allies within 10 m, absorbing 150 damage for 10s.", "glyph": "shield"},
	"lightbound_charge": {"name": "Lightbound Charge", "cd": 12.0, "mana": 50, "desc": "Dash 12 m forward, damaging and knocking aside enemies. (Lv 3)", "glyph": "blink", "level": 3},
	"sunfall": {"name": "Sunfall", "cd": 60.0, "mana": 120, "desc": "Call down the sun: massive damage around you and heal allies. (Lv 5)", "glyph": "sun", "level": 5},
	"cleave": {"name": "Obsidian Cleave", "cd": 6.0, "mana": 25, "desc": "A sweeping greatblade arc hitting all enemies in front.", "glyph": "crescent"},
	"hellfire_roar": {"name": "Hellfire Roar", "cd": 18.0, "mana": 60, "desc": "Allies within 10 m gain +30% damage; enemies are terrified (slowed).", "glyph": "horn"},
	"rift_leap": {"name": "Rift Leap", "cd": 12.0, "mana": 50, "desc": "Tear through a rift and land 12 m ahead, scorching the ground. (Lv 3)", "glyph": "blink", "level": 3},
	"cataclysm": {"name": "Obsidian Cataclysm", "cd": 60.0, "mana": 120, "desc": "Obsidian spikes erupt around Vharok, devastating nearby foes. (Lv 5)", "glyph": "sun", "level": 5},
	# boss
	"boss_slam": {"name": "Shrine-Breaker", "cd": 7.0, "mana": 0, "desc": "", "glyph": "burst"},
	"boss_roar": {"name": "Hollow Roar", "cd": 16.0, "mana": 0, "desc": "", "glyph": "horn"},
}

const ITEMS := {
	"heart": {"name": "Heart of the Old Shrine", "desc": "Artifact. Your entire army deals +15% damage (permanent aura).", "glyph": "heart", "consumable": false},
	"starfall_scroll": {"name": "Scroll of Starfall", "desc": "Consumable. Rains stars around the hero (300 damage).", "glyph": "scroll", "consumable": true},
	"charm": {"name": "Petal-Steel Charm", "desc": "+6 damage, +2 armour to the bearer.", "glyph": "flower", "consumable": false},
	"draught": {"name": "Ley Draught", "desc": "Consumable. Restores 400 health.", "glyph": "potion", "consumable": true},
}

const BIOMES := {
	"sanctuary": {"name": "Sakuramori Vale", "subtitle": "Cherry-Blossom Ley-Sanctuary",
		"grass_a": Color(0.22, 0.42, 0.17), "grass_b": Color(0.40, 0.56, 0.2), "dirt": Color(0.5, 0.36, 0.23),
		"road": Color(0.5, 0.52, 0.56), "rock": Color(0.48, 0.47, 0.50), "accent": Color(1.0, 0.70, 0.84),
		"sky_top": Color(0.32, 0.55, 0.88), "sky_horizon": Color(0.85, 0.88, 0.95), "sun": Color(1.0, 0.95, 0.85),
		"ambient": Color(0.52, 0.56, 0.78), "fog": Color(0.74, 0.82, 0.95), "trees": ["cherry", "cherry", "pine", "maple"],
		"particles": "petals", "sun_energy": 1.35},
	"tundra": {"name": "The Mirrorwaste", "subtitle": "Crystalline Tundra & Astral Mirror-Plains",
		"grass_a": Color(0.62, 0.70, 0.84), "grass_b": Color(0.82, 0.87, 0.96), "dirt": Color(0.55, 0.62, 0.74),
		"road": Color(0.58, 0.64, 0.74), "rock": Color(0.42, 0.48, 0.62), "accent": Color(0.70, 0.60, 1.0),
		"sky_top": Color(0.20, 0.24, 0.50), "sky_horizon": Color(0.70, 0.75, 0.95), "sun": Color(0.85, 0.90, 1.0),
		"ambient": Color(0.55, 0.60, 0.85), "fog": Color(0.78, 0.82, 0.95), "trees": ["snowpine", "snowpine", "icecrystal"],
		"particles": "snow", "sun_energy": 1.15},
	"volcanic": {"name": "Kharn-Drum", "subtitle": "Volcanic Rune-Forges",
		"grass_a": Color(0.24, 0.20, 0.20), "grass_b": Color(0.36, 0.28, 0.24), "dirt": Color(0.42, 0.24, 0.16),
		"road": Color(0.40, 0.36, 0.34), "rock": Color(0.20, 0.18, 0.20), "accent": Color(1.0, 0.45, 0.12),
		"sky_top": Color(0.18, 0.08, 0.10), "sky_horizon": Color(0.75, 0.32, 0.16), "sun": Color(1.0, 0.70, 0.50),
		"ambient": Color(0.60, 0.40, 0.40), "fog": Color(0.45, 0.22, 0.16), "trees": ["deadtree", "deadtree", "emberpine"],
		"particles": "embers", "sun_energy": 1.2},
}

const DIFFICULTY := {
	"squire": {"name": "Squire", "think": 2.5, "wave": 12, "income": 0.8, "workers": 10},
	"knight": {"name": "Knight", "think": 1.5, "wave": 10, "income": 1.0, "workers": 13},
	"warlord": {"name": "Warlord", "think": 0.8, "wave": 8, "income": 1.35, "workers": 16},
}

static func unit(id: String) -> Dictionary:
	return UNITS.get(id, {})

static func building(id: String) -> Dictionary:
	return BUILDINGS.get(id, {})

static func cost_text(cost: Dictionary) -> String:
	var parts := []
	if cost.get("g", 0) > 0: parts.append("%d Gold" % cost.g)
	if cost.get("t", 0) > 0: parts.append("%d Timber" % cost.t)
	if cost.get("s", 0) > 0: parts.append("%d Stone" % cost.s)
	if cost.get("a", 0) > 0: parts.append("%d Aether" % cost.a)
	return ", ".join(parts)
