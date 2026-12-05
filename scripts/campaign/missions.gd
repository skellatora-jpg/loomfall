class_name Missions
extends RefCounted
## The Loomfall campaign as data: Prologue, Acts I-V (22 missions) and three secret missions.
## Each mission runs on a normal match (map, factions, AI) plus MissionDirector scripting.
## See director.gd for objective types, trigger conditions and actions.

const P := 1      # player
const E := 2      # main enemy
const A := 5      # ally / third party
const H := 6      # Hollow Choir / fourth party

static var _list: Array = []


static func all() -> Array:
	if _list.is_empty():
		_list = _build()
	return _list


static func get_mission(id: String) -> Dictionary:
	for m in all():
		if m.id == id:
			return m
	return {}


static func L(who: String, expr: String, text: String) -> Dictionary:
	return {"who": who, "expr": expr, "text": text}


static func N(text: String) -> Dictionary:
	return {"who": "", "expr": "", "text": text, "name": "Chronicle"}


static func say(lines: Array) -> Dictionary:
	return {"do": "say", "lines": lines}


static func wave(team: int, ids: Array, from, to = "home", text := "") -> Dictionary:
	var w := {"do": "wave", "team": team, "ids": ids, "at": from, "to": to}
	if text != "":
		w.text = text
	return w


static func obj(id: String, text: String, type: String, extra := {}) -> Dictionary:
	var o := {"id": id, "text": text, "type": type}
	o.merge(extra)
	return o


static func _build() -> Array:
	var out: Array = []
	# ===================================================================== PROLOGUE
	out.append({"id": "p1", "act": "Prologue — Petals on Steel", "title": "The Pilgrim Road", "biome": "sanctuary", "seed": 101,
		"faction": "sun", "slots": [[P, "sun", 1, 0], [E, "abyss", 2, 1]], "no_base": [P, E], "no_ai": [E],
		"brief": "Escort the pilgrims along the cherry road to the Sakuramori shrine. Learn to command, then take up your blade in person.",
		"setup": [
			{"do": "spawn", "team": P, "ids": ["seraphine"], "at": "spawn0", "hero": true},
			{"do": "spawn", "team": P, "ids": ["knight", "knight", "knight", "ranger", "ranger"], "at": "spawn0"},
			{"do": "spawn", "team": P, "ids": ["pilgrim", "pilgrim", "pilgrim", "pilgrim"], "at": [40, 154], "tag": "pilgrims", "order": "move", "to": [66, 128]},
			{"do": "spawn", "team": E, "ids": ["brigand", "brigand", "brigand"], "at": [70, 118], "tag": "ambush", "order": "hold"},
		],
		"intro": [
			N("Sakuramori Vale. The Loomfall, year 400. The petals have never fallen so early."),
			L("oren", "happy", "Knight-Commander! Your first command, and on pilgrim-day no less. Escort them to the shrine. Gently."),
			L("seraphine", "scared", "Of course, Archmagister. Gently. I can do gently."),
			L("seraphine", "determined", "Left-click to choose soldiers, right-click to march. Stay close to the pilgrims!"),
		],
		"objectives": [
			obj("road", "Clear the brigands on the road", "kill", {"tag": "ambush"}),
			obj("pil", "Keep the pilgrims alive", "protect", {"tag": "pilgrims", "fail": "The pilgrims have fallen."}),
		],
		"triggers": [
			{"near": "hero", "at": [70, 118], "r": 16, "do": [say([
				L("tamsin", "smirk", "Brigands on the pilgrim road. Pale ones, too: look at their eyes."),
				L("seraphine", "determined", "Then we answer them in person. Press F to take up my blade, Q to block, and strike as they swing!"),
			])]},
			{"dead": "ambush", "do": [
				say([L("oren", "neutral", "Well fought. Now, the shrine: walk them the rest of the way.")]),
				{"do": "spawn", "team": E, "ids": ["brigand", "brigand", "stalker", "stalker"], "at": [92, 104], "tag": "shrine_raiders", "order": "hold"},
				{"do": "objective", "obj": obj("shrine", "Bring the pilgrims to the shrine", "escort", {"tag": "pilgrims", "at": "center", "r": 12})},
				{"do": "objective", "obj": obj("raid", "Drive off the raiders at the shrine", "kill", {"tag": "shrine_raiders"})},
			]},
			{"t": 30, "unless": "x", "do": [{"do": "notify", "text": "Tip: possessed heroes parry with Q just before a blow lands."}]},
		],
		"outro": [
			L("seraphine", "happy", "The shrine bells are ringing. They made it. We made it!"),
			L("oren", "sad", "...Did you see the grass by the road, Seraphine? Grey. Pale. In the heart of the Vale."),
			L("seraphine", "neutral", "Pale? Here? That's not possible."),
		]})
	# ===================================================================== ACT I
	var act1 := "Act I — The Dawn Wavers"
	out.append({"id": "m1", "act": act1, "title": "Ashes in the Vale", "biome": "sanctuary", "seed": 111,
		"faction": "sun", "slots": [[P, "sun", 1, 0], [E, "abyss", 2, 1]], "no_base": [P], "no_ai": [E],
		"brief": "Demons raided the outer villages and caged four regiments. There is no town hall. Free the prisoners and raise an army from nothing.",
		"setup": [
			{"do": "spawn", "team": P, "ids": ["seraphine"], "at": "spawn0", "hero": true},
			{"do": "spawn", "team": P, "ids": ["knight", "knight", "ranger"], "at": "spawn0"},
			{"do": "cage", "at": [34, 104], "units": ["knight", "knight", "knight", "knight"], "guards": ["bloodguard", "bloodguard"]},
			{"do": "cage", "at": [100, 150], "units": ["ranger", "ranger", "ranger", "ranger"], "guards": ["bloodguard", "hexcaster", "hexcaster"]},
			{"do": "cage", "at": [86, 70], "units": ["spellblade", "spellblade", "knight", "knight"], "guards": ["bloodguard", "brute"]},
			{"do": "cage", "at": [130, 100], "units": ["mage", "mage", "acolyte", "acolyte", "acolyte"], "guards": ["bloodguard", "bloodguard", "hexcaster", "brute"]},
		],
		"intro": [
			L("seraphine", "shocked", "The villages... the smoke reaches the clouds."),
			L("tamsin", "angry", "They've taken whole regiments alive. Caged like geese. Four camps, by the tracks."),
			L("seraphine", "determined", "Then we break the cages. Every one of them."),
		],
		"objectives": [
			obj("free", "Liberate the captured regiments", "liberate", {"count": 4}),
			obj("rift", "Destroy the demon war-camp", "destroy_team", {"team": E}),
		],
		"triggers": [
			{"t": 240, "do": [wave(E, ["bloodguard", "bloodguard", "hexcaster"], "spawn1", "hero")]},
			{"t": 420, "do": [wave(E, ["bloodguard", "brute", "hexcaster", "hexcaster"], "spawn1", "hero")]},
			{"t": 4, "do": [{"do": "notify", "text": "Break a cage (attack it) to free the soldiers inside."}]},
		],
		"outro": [L("seraphine", "happy", "Every regiment free. The Order stands!"), L("tamsin", "smirk", "Stands, limps... close enough.")]})
	out.append({"id": "m2", "act": act1, "title": "The Observatory Must Stand", "biome": "sanctuary", "seed": 112,
		"faction": "sun", "slots": [[P, "sun", 1, 0], [E, "abyss", 2, 1]], "no_ai": [E],
		"brief": "Build a full base under the Sun-Dome and hold for 15 minutes while Oren completes the solar ritual.",
		"intro": [
			L("oren", "determined", "The solar ritual will seal the Vale's ley against the Host. Fifteen minutes, Commander. Give me fifteen minutes."),
			L("seraphine", "determined", "Barracks, spires, workers on the gold. We dig in."),
		],
		"objectives": [
			obj("hold", "Protect the Sun-Dome while the ritual completes", "survive", {"time": 900}),
			obj("dome", "The Sun-Dome", "protect", {"tag": "dome", "fail": "The Sun-Dome has fallen."}),
			obj("spires", "Raise 3 Watch Spires", "build", {"id": "spire", "count": 3, "optional": true}),
		],
		"setup": [{"do": "flag", "flag": "x"}],
		"triggers": [
			{"t": 0.5, "do": [{"do": "tag_hq"}]},
			{"t": 150, "do": [wave(E, ["bloodguard", "bloodguard", "bloodguard", "hexcaster"], "spawn1", "home", "First wave: the Host marches!")]},
			{"t": 330, "do": [wave(E, ["bloodguard", "bloodguard", "brute", "hexcaster", "hexcaster", "hexcaster"], "spawn1"), wave(E, ["bloodguard", "bloodguard"], [34, 60])]},
			{"t": 360, "do": [say([L("oren", "scared", "They know what the ritual means. They're throwing everything at us!")])]},
			{"t": 540, "do": [wave(E, ["brute", "brute", "bloodguard", "bloodguard", "bloodguard", "hexcaster", "hexcaster", "hexcaster"], "spawn1"), wave(E, ["bloodguard", "bloodguard", "hexcaster"], [150, 150])]},
			{"t": 720, "do": [wave(E, ["vharok", "brute", "brute", "bloodguard", "bloodguard", "bloodguard", "bloodguard", "hexcaster", "hexcaster", "hexcaster"], "spawn1", "home", "VHAROK THE UNBOUND leads the final assault!"),
				say([L("vharok", "smirk", "Little sun. Your dome hums so prettily. Let me hear it crack."), L("seraphine", "angry", "Not while I stand!")])]},
		],
		"outro": [L("oren", "happy", "The ritual holds! The Vale's ley is sealed."), L("seraphine", "sad", "...Oren. Why did the ritual make the grass around the dome go grey?"), L("oren", "sad", "...")]})
	out.append({"id": "m3", "act": act1, "title": "One Blade in the Dark", "biome": "volcanic", "seed": 113,
		"faction": "sun", "slots": [[P, "sun", 1, 0], [E, "abyss", 2, 1]], "no_base": [P], "no_ai": [E],
		"brief": "Tamsin slips into the Abyssal fortress alone. Light the three signal braziers so the army can storm the walls.",
		"setup": [
			{"do": "spawn", "team": P, "ids": ["spellblade"], "at": [40, 150], "tag": "tamsin", "level": 3},
			{"do": "building", "id": "obelisk", "team": P, "at": [70, 60], "tag": "b1", "hp": 60},
			{"do": "building", "id": "obelisk", "team": P, "at": [130, 70], "tag": "b2", "hp": 60},
			{"do": "building", "id": "obelisk", "team": P, "at": [120, 120], "tag": "b3", "hp": 60},
			{"do": "spawn", "team": E, "ids": ["bloodguard", "bloodguard", "hexcaster"], "at": [70, 64], "order": "hold"},
			{"do": "spawn", "team": E, "ids": ["bloodguard", "hexcaster", "hexcaster"], "at": [126, 74], "order": "hold"},
			{"do": "spawn", "team": E, "ids": ["bloodguard", "bloodguard", "brute"], "at": [116, 116], "order": "hold"},
		],
		"intro": [
			L("tamsin", "smirk", "One spellblade, one fortress, three braziers. I've robbed worse."),
			L("seraphine", "scared", "Tamsin. Please come back."),
			L("tamsin", "happy", "Always do. Possess me (F) and stay out of their sight lines."),
		],
		"objectives": [
			obj("t1", "Reach the west brazier", "reach", {"who": "tamsin", "at": [70, 60], "r": 5}),
			obj("t2", "Reach the north brazier", "reach", {"who": "tamsin", "at": [130, 70], "r": 5}),
			obj("t3", "Reach the inner brazier", "reach", {"who": "tamsin", "at": [120, 120], "r": 5}),
			obj("tam", "Tamsin must survive", "protect", {"tag": "tamsin", "fail": "Tamsin has fallen."}),
		],
		"triggers": [
			{"t": 1, "do": [{"do": "possess", "tag": "tamsin"}]},
			{"near": "tamsin", "at": [70, 60], "r": 5, "do": [{"do": "notify", "text": "Brazier lit!"}, {"do": "reveal", "at": [70, 60], "r": 30}]},
			{"near": "tamsin", "at": [130, 70], "r": 5, "do": [{"do": "notify", "text": "Brazier lit!"}]},
			{"near": "tamsin", "at": [120, 120], "r": 5, "do": [
				say([L("tamsin", "happy", "Three for three! Seraphine, the walls are yours!"), L("seraphine", "determined", "Knights of the Dawn: over the walls!")]),
				{"do": "spawn", "team": P, "ids": ["seraphine"], "at": [40, 150], "hero": true},
				{"do": "spawn", "team": P, "ids": ["knight", "knight", "knight", "knight", "knight", "spellblade", "spellblade", "ranger", "ranger", "ranger", "mage", "mage"], "at": [44, 146]},
				{"do": "objective", "obj": obj("keep", "Destroy the Abyssal fortress", "destroy_team", {"team": E})},
			]},
		],
		"outro": [L("tamsin", "smirk", "And they say I never finish what I start.")]})
	out.append({"id": "m4", "act": act1, "title": "The Last Bridge of Sakura", "biome": "sanctuary", "seed": 114,
		"faction": "sun", "slots": [[P, "sun", 1, 0], [E, "abyss", 2, 1], [A, "rune", 1, 2]], "no_base": [P, E, A], "no_ai": [E, A],
		"brief": "Hold the crossing with the knights you have for 8 minutes, then bring the bridge down on the demon host.",
		"setup": [
			{"do": "spawn", "team": P, "ids": ["seraphine"], "at": [70, 124], "hero": true},
			{"do": "spawn", "team": P, "ids": ["knight", "knight", "knight", "knight", "knight", "knight", "knight", "knight", "spellblade", "spellblade", "ranger", "ranger", "ranger", "ranger", "mage", "mage"], "at": [68, 128]},
			{"do": "spawn", "team": P, "ids": ["runeshield", "runeshield", "runeshield"], "at": [74, 120], "tag": "dorrik"},
			{"do": "camera", "at": [76, 118]},
		],
		"intro": [
			L("dorrik", "determined", "Saltbeard's shields, at your service, paladin. My thane says your bridge is worth holding."),
			L("seraphine", "determined", "Eight minutes. Then the sappers drop it into the gorge, with the Host on it."),
			L("dorrik", "smirk", "Ha! Dwarven engineering. My favourite kind of argument."),
		],
		"objectives": [
			obj("hold", "Hold the bridge", "survive", {"time": 480}),
			obj("cross", "Do not let the Host take the crossing", "protect", {"tag": "hero", "fail": "Seraphine has fallen at the bridge."}),
		],
		"triggers": [
			{"every": 40, "t": 20, "times": 11, "do": [wave(E, ["bloodguard", "bloodguard", "bloodguard", "hexcaster", "hexcaster"], [118, 76], [78, 116], "The Host surges at the bridge!")]},
			{"t": 200, "do": [wave(E, ["brute", "brute", "bloodguard", "bloodguard"], [118, 76], [78, 116])]},
			{"t": 470, "do": [say([L("dorrik", "happy", "Sappers ready! Pull back, paladin. NOW!")])]},
			{"t": 482, "do": [{"do": "collapse", "at": [86, 106], "r": 16, "dmg": 3000}, say([L("seraphine", "shocked", "...The whole bridge. Into the gorge."), L("dorrik", "happy", "Told you. Engineering.")])]},
		],
		"outro": [L("seraphine", "sad", "So many shields lost to buy eight minutes."), L("dorrik", "neutral", "Shields are what they're for, lass.")]})
	out.append({"id": "m5", "act": act1, "title": "The Warlord at the Gate", "biome": "volcanic", "seed": 115,
		"faction": "sun", "slots": [[P, "sun", 1, 0], [E, "abyss", 2, 1]],
		"brief": "A full assault on Vharok's forward rift-keep. Raze it to the ground.",
		"intro": [L("seraphine", "determined", "This ends at his gate."), L("vharok", "smirk", "Come then, little sun. I have something to show you.")],
		"objectives": [obj("keep", "Destroy Vharok's rift-keep and every building", "destroy_team", {"team": E}),
			obj("boss", "Slay the Corrupted Shrine Guardian", "flag", {"flag": "boss", "optional": true})],
		"outro": [
			L("vharok", "angry", "Enough! Look at your Vale, paladin, from my mountain. LOOK at it."),
			L("seraphine", "shocked", "It's... grey. All around the sanctums. Pale."),
			L("vharok", "smirk", "Your Order drank it dry long before I came. I only came for what was left."),
			L("seraphine", "sad", "Oren... what have we done?"),
		]})
	# ===================================================================== ACT II
	var act2 := "Act II — The Choir Remembers"
	out.append({"id": "m6", "act": act2, "title": "Seedfall", "biome": "sanctuary", "seed": 121,
		"faction": "verdant", "slots": [[P, "verdant", 1, 0], [E, "abyss", 2, 1]], "no_ai": [E],
		"brief": "Grow the last tree-fortress from a single seed while the Pale creeps in. Groves grow on their own; wisps speed them.",
		"intro": [L("ilyrael", "sad", "The wind smells of ash, Barkhollow. The Pale is walking."), L("barkhollow", "neutral", "Then we plant, little leaf. Plant faster than it walks."),
			L("ilyrael", "determined", "Seed the groves. A grove left alone still grows; a tended grove sings.")],
		"objectives": [obj("grove", "Grow 3 Bloom-Groves", "build", {"id": "bloomgrove", "count": 3}),
			obj("hall", "Grow a Song-Hall", "build", {"id": "songhall"}),
			obj("well", "Raise a Moonwell", "build", {"id": "moonwell"}),
			obj("rid", "Cleanse the Pale war-band", "destroy_team", {"team": E})],
		"triggers": [{"t": 300, "do": [wave(E, ["bloodguard", "bloodguard", "hexcaster"], "spawn1")]}, {"t": 480, "do": [{"do": "ai", "team": E}]}],
		"outro": [L("barkhollow", "happy", "Roots deep. Good. The forest remembers you, little leaf.")]})
	out.append({"id": "m7", "act": act2, "title": "Glimmerdeep Tides", "biome": "caverns", "seed": 122,
		"faction": "verdant", "slots": [[P, "verdant", 1, 0], [E, "abyss", 2, 1]],
		"brief": "Crystal tides seal and open the cavern passages every 90 seconds. Strike when the way is clear.",
		"intro": [L("neve", "happy", "The tides sing in the deep! Every ninety heartbeats the crystal walls rise, and fall."), L("ilyrael", "neutral", "Then we march between heartbeats, Neve.")],
		"objectives": [obj("base", "Destroy the Host's cavern hold", "destroy_team", {"team": E})],
		"triggers": [
			{"every": 90, "t": 60, "do": [{"do": "wall", "kind": "earth", "at": [82, 110], "aim": [1, -1], "n": 7, "dur": 45}, {"do": "wall", "kind": "earth", "at": [110, 82], "aim": [1, -1], "n": 7, "dur": 45}, {"do": "notify", "text": "The crystal tide rises: the central passages are sealed for 45 seconds."}]},
		],
		"outro": [L("neve", "smirk", "Did you feel it, Ilyrael? All that power, rising and falling. Imagine holding it.")]})
	out.append({"id": "m8", "act": act2, "title": "The Wyvern Accord", "biome": "skyreach", "seed": 123,
		"faction": "verdant", "slots": [[P, "verdant", 1, 0], [E, "abyss", 2, 1]], "no_ai": [E],
		"brief": "Bind three Crystal Wyverns in the Shattered Reach. Stand your hero calmly beside a wild wyvern to sing its echo back.",
		"setup": [
			{"do": "spawn", "team": 4, "ids": ["wyvern"], "at": [40, 96]},
			{"do": "spawn", "team": 4, "ids": ["wyvern"], "at": [96, 150]},
			{"do": "spawn", "team": 4, "ids": ["wyvern"], "at": [150, 96]},
			{"do": "spawn", "team": 4, "ids": ["wyvern"], "at": [96, 40]},
		],
		"intro": [L("ilyrael", "neutral", "The wyverns remember the first song. Walk beside them, do not strike, and sing."), L("barkhollow", "smirk", "And try not to fall off the sky, little leaf.")],
		"objectives": [obj("bind", "Bind 3 Crystal Wyverns", "own", {"id": "wyvern", "count": 3}),
			obj("raid", "Destroy the Host's sky-camp", "destroy_team", {"team": E})],
		"triggers": [{"t": 360, "do": [{"do": "ai", "team": E}]}],
		"outro": [L("ilyrael", "happy", "The Accord is sung. The sky is ours to walk.")]})
	out.append({"id": "m9", "act": act2, "title": "Neve's Choice", "biome": "sanctuary", "seed": 124,
		"faction": "verdant", "mode": "ffa", "slots": [[P, "verdant", 1, 0], [E, "abyss", 2, 1], [A, "sun", 3, 2]],
		"brief": "A three-way war: the Choir, the Sun-Crested Orders and the Abyssal Host. Trust no banner.",
		"setup": [{"do": "spawn", "team": P, "ids": ["mist_weaver", "mist_weaver", "mist_weaver", "thornblade", "thornblade"], "at": "spawn0", "tag": "neve_band"}],
		"intro": [L("seraphine", "angry", "Elves on Order land? Withdraw, Wind-Weaver."), L("ilyrael", "angry", "Your Order bled this land Pale, paladin. Our roots will not wait."),
			L("vharok", "smirk", "Oh, please, keep arguing. I'll take whichever of you is left.")],
		"objectives": [obj("w1", "Defeat the Abyssal Host", "destroy_team", {"team": E}), obj("w2", "Defeat the Sun-Crested Orders", "destroy_team", {"team": A})],
		"triggers": [{"t": 300, "do": [
			say([L("neve", "smirk", "Vharok offers power that doesn't wait four hundred years to grow, Ilyrael."), L("ilyrael", "shocked", "Neve... no."), L("neve", "angry", "Goodbye, teacher.")]),
			{"do": "switch", "tag": "neve_band", "team": E}]}],
		"outro": [L("ilyrael", "sad", "We won, and I have never felt so much like losing.")]})
	out.append({"id": "m10", "act": act2, "title": "Barkhollow Walks", "biome": "titan", "seed": 125,
		"faction": "verdant", "slots": [[P, "verdant", 1, 0], [E, "abyss", 2, 1]], "no_base": [P, E], "no_ai": [E],
		"brief": "Escort the Elder Treant, a walking fortress, across the bone-fields to the far grove.",
		"setup": [
			{"do": "spawn", "team": P, "ids": ["ilyrael"], "at": "spawn0", "hero": true},
			{"do": "spawn", "team": P, "ids": ["treant_walker"], "at": "spawn0", "tag": "barkhollow", "scale": 1.6},
			{"do": "spawn", "team": P, "ids": ["thornblade", "thornblade", "thornblade", "glade_archer", "glade_archer", "glade_archer", "mist_weaver"], "at": "spawn0"},
		],
		"intro": [L("barkhollow", "determined", "I have not walked in two hundred years. My knees will complain. Do not listen to them."), L("ilyrael", "happy", "We will clear the road, old friend.")],
		"objectives": [obj("go", "Bring Barkhollow to the far grove", "escort", {"tag": "barkhollow", "at": "spawn1", "r": 12}),
			obj("bh", "Barkhollow must survive", "protect", {"tag": "barkhollow", "fail": "Old Barkhollow has fallen."})],
		"triggers": [
			{"every": 55, "t": 45, "times": 8, "do": [wave(E, ["bloodguard", "bloodguard", "hexcaster", "hexcaster"], [150, 100], "hero", "The Host ambushes the column!")]},
			{"t": 240, "do": [wave(E, ["brute", "brute", "bloodguard"], [100, 60], "hero")]},
		],
		"outro": [L("barkhollow", "sad", "The ribs of giants, all around us. I knew some of them, when they walked."), L("ilyrael", "neutral", "What killed them, Barkhollow?"), L("barkhollow", "scared", "Something that did not sing.")]})
	# ===================================================================== ACT III
	var act3 := "Act III — Blood Has a Price"
	out.append({"id": "m11", "act": act3, "title": "The Hunger Tithe", "biome": "volcanic", "seed": 131,
		"faction": "abyss", "slots": [[P, "abyss", 1, 0], [E, "sun", 2, 1]],
		"brief": "Play Vharok. Soul-wells drink nearby deaths as aether. Harvest essence and fuel the rifts.",
		"intro": [L("vharok", "smirk", "Mother Sallow wants a tithe of souls. She will have it, and I will keep the change."), L("sallow", "neutral", "Every death near a well, Warlord. Every one.")],
		"objectives": [obj("wells", "Raise 3 Soul-Wells", "build", {"id": "soulwell", "count": 3}),
			obj("ess", "Store 1500 aether", "gather", {"res": "a", "amount": 1500}),
			obj("crush", "Crush the Order's outpost", "destroy_team", {"team": E})],
		"outro": [L("sallow", "happy", "Such a generous tithe. The Choir beneath us thanks you."), L("vharok", "angry", "...The choir beneath us?")]})
	out.append({"id": "m12", "act": act3, "title": "Kezrith's Gambit", "biome": "sanctuary", "seed": 132,
		"faction": "abyss", "slots": [[P, "abyss", 1, 0], [E, "sun", 2, 1]], "no_base": [P],
		"brief": "No base: Kezrith tears rifts behind enemy lines and your warbands pour through in waves. Raze the sanctum fast.",
		"setup": [{"do": "spawn", "team": P, "ids": ["vharok"], "at": [120, 80], "hero": true}, {"do": "spawn", "team": P, "ids": ["bloodguard", "bloodguard", "bloodguard", "bloodguard", "hexcaster", "hexcaster"], "at": [120, 80]}],
		"intro": [L("kezrith", "smirk", "Rifts! Rifts everywhere! Behind their walls, under their beds, in their soup."), L("vharok", "neutral", "Just behind the walls will do, Kezrith.")],
		"objectives": [obj("raze", "Destroy the Sun-Crested base", "destroy_team", {"team": E})],
		"triggers": [{"every": 50, "t": 50, "times": 10, "do": [{"do": "spawn", "team": P, "ids": ["bloodguard", "bloodguard", "hexcaster", "brute"], "at": [128, 72]}, {"do": "notify", "text": "A rift opens: reinforcements pour through!"}]}],
		"outro": [L("kezrith", "happy", "Ha! Did you see their faces?")]})
	out.append({"id": "m13", "act": act3, "title": "Mother Sallow's Garden", "biome": "caverns", "seed": 133,
		"faction": "abyss", "slots": [[P, "abyss", 1, 0], [E, "abyss", 1, 1], [A, "verdant", 2, 2]], "no_ai": [E],
		"brief": "Sallow serves the Unsung. Sabotage her soul-wells while she believes you loyal, and keep the Choir off you.",
		"setup": [
			{"do": "building", "id": "soulwell", "team": E, "at": [130, 50], "tag": "sallow_wells"},
			{"do": "building", "id": "soulwell", "team": E, "at": [150, 70], "tag": "sallow_wells"},
			{"do": "building", "id": "soulwell", "team": E, "at": [110, 30], "tag": "sallow_wells"},
		],
		"intro": [L("sallow", "smirk", "My garden grows so well, Warlord. Each well sings down to the Throat."), L("vharok", "scared", "...The Throat."), L("vharok", "determined", "(Quietly, Kezrith. Her wells. All of them. Make it look like an accident.)")],
		"objectives": [obj("sab", "Destroy Mother Sallow's soul-wells", "destroy", {"tag": "sallow_wells"}),
			obj("choir", "Defeat the Verdant war-host", "destroy_team", {"team": A})],
		"triggers": [{"dead": "sallow_wells", "do": [say([L("sallow", "angry", "WARLORD. You will be un-sung for this.")])]}],
		"outro": [L("vharok", "determined", "Let her hunt me. I rule; I do not kneel to a mouth.")]})
	out.append({"id": "m14", "act": act3, "title": "Breaking the Chain", "biome": "titan", "seed": 134,
		"faction": "abyss", "slots": [[P, "abyss", 1, 0], [E, "abyss", 2, 1]], "no_base": [P, E], "no_ai": [E],
		"brief": "Vharok defects. Defend a caravan of freed souls to the Ossuary while Sallow's loyalists hunt you.",
		"setup": [
			{"do": "spawn", "team": P, "ids": ["vharok"], "at": "spawn0", "hero": true, "level": 4},
			{"do": "spawn", "team": P, "ids": ["bloodguard", "bloodguard", "bloodguard", "brute", "hexcaster", "hexcaster"], "at": "spawn0"},
			{"do": "spawn", "team": P, "ids": ["pilgrim", "pilgrim", "pilgrim", "pilgrim", "pilgrim", "pilgrim"], "at": [40, 150], "tag": "souls"},
		],
		"intro": [L("vharok", "determined", "These souls were tithe. Now they are free. Anyone who disagrees can discuss it with my blade."), L("kezrith", "happy", "I always liked you, boss.")],
		"objectives": [obj("go", "Bring the freed souls to the Ossuary", "escort", {"tag": "souls", "at": "spawn1", "r": 14}),
			obj("keep", "At least the souls must live", "protect", {"tag": "souls", "fail": "The freed souls were devoured."})],
		"triggers": [{"every": 45, "t": 40, "times": 9, "do": [wave(E, ["bloodguard", "bloodguard", "hexcaster"], [150, 120], "souls", "Sallow's hounds are on the caravan!")]}],
		"outro": [L("vharok", "neutral", "The goblins will hate us. Good. Hate keeps you warm.")]})
	# ===================================================================== ACT IV
	var act4 := "Act IV — Under the Ribs of Giants"
	out.append({"id": "m15", "act": act4, "title": "Scrapper's Delight", "biome": "titan", "seed": 141,
		"faction": "mire", "slots": [[P, "mire", 1, 0], [E, "abyss", 2, 1], [A, "sun", 3, 2]], "mode": "ffa",
		"brief": "A human and demon battle rages through the Ossuary. Scavengers earn gold from every corpse near your warbands.",
		"intro": [L("grizzleguts", "happy", "Two armies killing each other in OUR bones? Christmas! ...Whatever that is."), L("skint", "smirk", "Every body near us is a purse, boss.")],
		"objectives": [obj("gold", "Hoard 3000 gold", "gather", {"res": "g", "amount": 3000}), obj("left", "Finish off whoever is left", "destroy_team", {"team": E}),
			obj("left2", "And the other ones", "destroy_team", {"team": A})],
		"outro": [L("grizzleguts", "smirk", "Rich! Filthy, smelly, gloriously rich!")]})
	out.append({"id": "m16", "act": act4, "title": "Tunnel Rats", "biome": "caverns", "seed": 142,
		"faction": "mire", "slots": [[P, "mire", 1, 0], [E, "rune", 2, 1]], "no_ai": [E],
		"brief": "Strike three dwarven outposts. Once the first falls, the others raise the alarm: take all three within six minutes.",
		"setup": [
			{"do": "building", "id": "runetower", "team": E, "at": [100, 60], "tag": "o1"}, {"do": "building", "id": "runetower", "team": E, "at": [140, 110], "tag": "o2"}, {"do": "building", "id": "runetower", "team": E, "at": [60, 40], "tag": "o3"},
		],
		"intro": [L("morra", "determined", "Three stone-heads' towers. Dig under, pop up, bang. Quick-quick."), L("skint", "scared", "And if we're slow, Queenie?"), L("morra", "angry", "Then Bogmaw eats you.")],
		"objectives": [obj("a", "Destroy the west outpost", "destroy", {"tag": "o3"}), obj("b", "Destroy the central outpost", "destroy", {"tag": "o1"}), obj("c", "Destroy the east outpost", "destroy", {"tag": "o2"})],
		"triggers": [{"dead": "o3", "do": [{"do": "objective", "obj": obj("clock", "Before the alarm spreads", "survive", {"time": 360})}, {"do": "ai", "team": E}]}],
		"outro": [L("morra", "happy", "Bang, bang, bang! Good rats.")]})
	out.append({"id": "m17", "act": act4, "title": "Bogmaw's Rampage", "biome": "titan", "seed": 143,
		"faction": "mire", "slots": [[P, "mire", 1, 0], [E, "rune", 2, 1]], "no_base": [P],
		"brief": "Possess Bogmaw, the house-sized war-toad, and stomp a dwarven siege-camp flat.",
		"setup": [{"do": "spawn", "team": P, "ids": ["bogmaw"], "at": "spawn0", "hero": true, "tag": "bogmaw"}, {"do": "spawn", "team": P, "ids": ["cutthroat", "cutthroat", "hexbomber", "hexbomber"], "at": "spawn0"}],
		"intro": [L("morra", "happy", "Up, Bogmaw, up! Mama wants a dwarf-camp flattened."), L("grizzleguts", "smirk", "Possess him (F). Tongue them in, then SQUISH.")],
		"objectives": [obj("flat", "Flatten the dwarven siege-camp", "destroy_team", {"team": E}), obj("bm", "Bogmaw", "protect", {"tag": "bogmaw", "fail": "Bogmaw has fallen. Morra will never forgive this."})],
		"triggers": [{"t": 1.5, "do": [{"do": "possess", "tag": "bogmaw"}]}],
		"outro": [L("morra", "happy", "Who's a good boy? WHO'S A GOOD BOY?")]})
	out.append({"id": "m18", "act": act4, "title": "The Moving Mountain", "biome": "volcanic", "seed": 144,
		"faction": "rune", "slots": [[P, "rune", 1, 0], [E, "mire", 2, 1]], "no_base": [P],
		"brief": "The forge-hold is moving. Escort Grandfather Stone, who carries the monolith's heart-rune, across the magma fields and plant the hold anew.",
		"setup": [
			{"do": "spawn", "team": P, "ids": ["brunhild"], "at": "spawn0", "hero": true},
			{"do": "spawn", "team": P, "ids": ["golem"], "at": "spawn0", "tag": "stone", "scale": 1.3},
			{"do": "spawn", "team": P, "ids": ["runeshield", "runeshield", "runeshield", "thunderaxe", "thunderaxe", "geomancer", "delver", "delver", "delver", "delver"], "at": "spawn0"},
		],
		"intro": [L("brunhild", "determined", "The old hold's sinking into the magma. So we pick it up and walk."), L("grandfather_stone", "neutral", "We carry the heart-rune. We have carried heavier things. We carried our own graves.")],
		"objectives": [obj("go", "Bring Grandfather Stone to the new site", "escort", {"tag": "stone", "at": [100, 70], "r": 10}),
			obj("gs", "Grandfather Stone", "protect", {"tag": "stone", "fail": "The heart-rune is shattered."})],
		"triggers": [
			{"near": "stone", "at": [100, 70], "r": 10, "do": [{"do": "hq", "at": [100, 70]}, {"do": "res", "res": {"g": 600, "s": 500}},
				say([L("brunhild", "happy", "Set her down! The Holds stand again!")]),
				{"do": "objective", "obj": obj("goblins", "Drive the goblins from the forge-fields", "destroy_team", {"team": E})}]},
			{"every": 60, "t": 90, "do": [{"do": "wall", "kind": "thicket", "at": [70, 120], "aim": [1, 1], "n": 5, "dur": 20}, {"do": "notify", "text": "A magma channel shifts across the rune-road!"}]},
		],
		"outro": [L("grandfather_stone", "sad", "We remember the Loom whole. We remember the hand that opened it. It was not a hand.")]})
	out.append({"id": "m19", "act": act4, "title": "Ancestor's Oath", "biome": "titan", "seed": 145,
		"faction": "rune", "slots": [[P, "rune", 1, 0], [E, "abyss", 2, 1]], "no_ai": [E],
		"brief": "A corrupted Elder Astral Dragon, fused to a titan's fossil, rises from the Ossuary. Wake the golems and bring it down.",
		"setup": [{"do": "spawn", "team": E, "ids": ["astral_dragon"], "at": [140, 52], "tag": "dragon", "order": "hold"}],
		"intro": [L("grandfather_stone", "determined", "Wake, children of stone. We swore an oath on the Loom. Today we keep it."), L("brunhild", "scared", "Grandfather... it's an Astral Dragon. Fused into the bones."), L("grandfather_stone", "angry", "Then we break the bones.")],
		"objectives": [obj("golems", "Forge 3 Stone Golems", "own", {"id": "golem", "count": 3}), obj("dragon", "Slay the Corrupted Astral Dragon", "kill", {"tag": "dragon"})],
		"triggers": [{"t": 420, "do": [say([L("brunhild", "shocked", "It's waking! Shields up!")]), {"do": "spawn", "team": E, "ids": ["astral_dragon"], "at": [140, 52], "tag": "x", "order": "attack", "to": "home"}, {"do": "remove", "tag": "dragon"}, {"do": "flag", "flag": "woke"}]},
			{"after": "woke", "t": 421, "do": [{"do": "objective", "obj": obj("dragon2", "Slay the wakened dragon", "kill", {"tag": "x"})}, {"do": "complete", "id": "dragon"}]}],
		"outro": [L("grandfather_stone", "sad", "Sleep, old star. The thing that fused you here will answer for it.")]})
	# ===================================================================== ACT V
	var act5 := "Act V — The Unsung"
	out.append({"id": "m20", "act": act5, "title": "The Gathering of Banners", "biome": "tundra", "seed": 151,
		"faction": "sun", "mode": "2v2", "slots": [[P, "sun", 1, 0], [A, "verdant", 1, 2], [E, "abyss", 2, 1], [H, "abyss", 2, 3]],
		"brief": "The Choir and the Order fight side by side for the first time in four hundred years, against the Hollow Choir.",
		"setup": [{"do": "spawn", "team": H, "ids": ["hollow_knight", "hollow_knight", "hollow_knight", "hollow_singer", "hollow_singer"], "at": "spawn3", "order": "hold"}],
		"intro": [L("seraphine", "determined", "Wind-Weaver. I was wrong about the Choir."), L("ilyrael", "neutral", "And we about the Order. Let us be wrong together, against something worse."),
			L("vharok", "smirk", "Room for one more banner? ...No? Fine. I'll fight from the flank and you can pretend I'm not there.")],
		"objectives": [obj("h1", "Break the Hollow host", "destroy_team", {"team": E}), obj("h2", "Break the second Hollow host", "destroy_team", {"team": H})],
		"triggers": [{"every": 90, "t": 120, "do": [wave(H, ["hollow_knight", "hollow_knight", "hollow_singer"], "spawn3")]}],
		"outro": [L("seraphine", "happy", "Five banners on one field. Oren would have wept to see it.")]})
	out.append({"id": "m21", "act": act5, "title": "Mirror-Plains", "biome": "tundra", "seed": 152,
		"faction": "verdant", "slots": [[P, "verdant", 1, 0], [E, "abyss", 2, 1]],
		"brief": "The Mirrorwaste reflects everything, even armies that are not there. Blizzards hide and reveal. Find the true Hollow hold.",
		"setup": [{"do": "spawn", "team": E, "ids": ["hollow_knight", "hollow_knight", "hollow_knight", "hollow_singer", "hollow_singer", "hollow_singer"], "at": "center", "order": "hold"}],
		"intro": [L("neve", "sad", "Teacher... I followed the wrong song. Let me guide you through the mirrors. I know where the true hold is."), L("ilyrael", "sad", "...Walk beside me, Neve.")],
		"objectives": [obj("hold", "Destroy the true Hollow hold", "destroy_team", {"team": E}), obj("ctr", "Take the Mirror at the center", "hold", {"at": "center", "r": 12, "time": 60, "optional": true})],
		"triggers": [{"every": 75, "t": 60, "do": [{"do": "spawn", "team": E, "ids": ["hollow_knight", "hollow_knight", "hollow_singer"], "at": [100, 100], "order": "attack", "to": "home"}, {"do": "notify", "text": "The mirrors shiver: a reflected host steps out of the ice!"}]}],
		"outro": [L("neve", "scared", "Under the ice, Teacher. Can you hear it? Something swallowing."), L("ilyrael", "determined", "Then we go down.")]})
	out.append({"id": "m22", "act": act5, "title": "The Unsung Throat", "biome": "tundra", "seed": 153,
		"faction": "sun", "mode": "2v2", "slots": [[P, "sun", 1, 0], [A, "rune", 1, 2], [E, "abyss", 2, 1]], "no_base": [E], "no_ai": [E],
		"brief": "The Throat beneath the Mirrorwaste. Break its four seals, then land the final blow on the Throat in possession, with your hero.",
		"setup": [
			{"do": "building", "id": "throat", "team": E, "at": [140, 52], "tag": "throat", "hp": 14000},
			{"do": "building", "id": "hollow_seal", "team": E, "at": [118, 40], "tag": "seals"},
			{"do": "building", "id": "hollow_seal", "team": E, "at": [150, 76], "tag": "seals"},
			{"do": "building", "id": "hollow_seal", "team": E, "at": [100, 70], "tag": "seals"},
			{"do": "building", "id": "hollow_seal", "team": E, "at": [126, 92], "tag": "seals"},
			{"do": "spawn", "team": E, "ids": ["hollow_knight", "hollow_knight", "hollow_knight", "hollow_knight", "hollow_singer", "hollow_singer"], "at": [120, 66], "order": "hold"},
		],
		"intro": [N("Beneath the Mirrorwaste. The Loom's empty socket, and something breathing in it."),
			L("seraphine", "scared", "It's... a mouth. The Loom wasn't broken. It was bitten open."),
			L("brunhild", "determined", "Four seals shield the thing. Rune-hammers on the seals, paladin, you take the throat."),
			L("vharok", "determined", "And I'll keep its choir busy. Don't take all night, little sun.")],
		"objectives": [obj("seals", "Break the four Hollow Seals", "destroy", {"tag": "seals"}),
			obj("throat", "Silence the Unsung Throat", "destroy", {"tag": "throat"})],
		"triggers": [
			{"every": 60, "t": 45, "do": [wave(E, ["hollow_knight", "hollow_knight", "hollow_knight", "hollow_singer", "hollow_singer"], [130, 60], "home", "The Hollow Choir pours from the Throat!")]},
			{"dead": "seals", "do": [say([L("grandfather_stone", "angry", "The seals are broken! Now, child of the Dawn! NOW!"), L("seraphine", "determined", "Take up my blade. One more time.")]), {"do": "possess", "tag": "hero"}]},
		],
		"outro": [N("The Throat closes with a sound like a held breath let go. The ley-lines brighten, one by one, under the snow."),
			L("seraphine", "sad", "It's quiet."), L("ilyrael", "happy", "No, Seraphine. Listen. It's singing again."),
			L("vharok", "smirk", "Hm. I suppose I'll have to rule something else now.")],
		"win_text": "The Unsung is silenced. Ysmaren sings again."})
	# ===================================================================== SECRET
	var sec := "Secret Missions"
	out.append({"id": "s1", "act": sec, "title": "The Shrine Guardian's Lament", "biome": "sanctuary", "seed": 161, "secret": true, "unlock": "m5",
		"faction": "sun", "slots": [[P, "sun", 1, 0], [E, "abyss", 2, 1]], "no_base": [P, E], "no_ai": [E],
		"brief": "Before it was corrupted, the Guardian kept the shrine for a thousand years. Grant it rest.",
		"setup": [{"do": "spawn", "team": P, "ids": ["seraphine"], "at": "center", "hero": true, "level": 5}, {"do": "spawn", "team": P, "ids": ["knight", "knight", "spellblade", "spellblade", "mage"], "at": "center"},
			{"do": "spawn", "team": E, "ids": ["guardian"], "at": "boss", "tag": "g1", "order": "hold"}, {"do": "spawn", "team": E, "ids": ["guardian"], "at": [158, 158], "tag": "g2", "order": "hold"}],
		"intro": [L("seraphine", "sad", "Two of them. Brothers, the shrine-monks say. Both drank the Hollow."), L("tamsin", "determined", "Then we put them both to bed.")],
		"objectives": [obj("a", "Lay the elder Guardian to rest", "kill", {"tag": "g1"}), obj("b", "Lay the younger Guardian to rest", "kill", {"tag": "g2"})],
		"outro": [L("seraphine", "sad", "Rest now. We'll keep the shrine.")]})
	out.append({"id": "s2", "act": sec, "title": "Goblin Kart Derby of the Ossuary", "biome": "titan", "seed": 162, "secret": true, "unlock": "m17",
		"faction": "mire", "slots": [[P, "mire", 1, 0], [E, "mire", 2, 1]], "no_base": [P, E], "no_ai": [E],
		"brief": "War-toad race through the bone-canyon! Reach every checkpoint before the rival riders.",
		"setup": [{"do": "spawn", "team": P, "ids": ["wartoad"], "at": "spawn0", "tag": "racer"}, {"do": "spawn", "team": E, "ids": ["wartoad", "wartoad", "wartoad"], "at": [44, 160], "tag": "rivals", "order": "hold", "speed": 0.92}],
		"intro": [L("skint", "happy", "DERBY DAY! Three checkpoints, no rules, pointy bones everywhere."), L("grizzleguts", "smirk", "I may have put bombs on the course. For excitement.")],
		"objectives": [obj("c1", "Checkpoint: the Rib Arch", "reach", {"who": "racer", "at": [66, 128], "r": 6}),
			obj("c2", "Checkpoint: the Skull", "reach", {"who": "racer", "at": "center", "r": 7}),
			obj("c3", "Finish line", "reach", {"who": "racer", "at": "spawn1", "r": 10}),
			obj("tr", "Before the rivals finish", "protect", {"tag": "racer", "fail": "Your racer was knocked out."})],
		"triggers": [{"t": 1, "do": [{"do": "possess", "tag": "racer"}]},
			{"t": 4, "do": [{"do": "notify", "text": "GO!"}, {"do": "order", "tag": "rivals", "to": [66, 128]}]},
			{"near": "rivals", "at": [66, 128], "r": 7, "do": [{"do": "order", "tag": "rivals", "to": "center"}]},
			{"near": "rivals", "at": "center", "r": 8, "do": [{"do": "order", "tag": "rivals", "to": "spawn1"}]},
			{"near": "rivals", "at": "spawn1", "r": 8, "do": [{"do": "lose", "text": "A rival crossed the line first!"}]}],
		"outro": [L("skint", "happy", "WINNER! Bones for everyone!")]})
	out.append({"id": "s3", "act": sec, "title": "The Night of Falling Lanterns", "biome": "tundra", "seed": 163, "secret": true, "unlock": "m22",
		"faction": "rune", "slots": [[P, "rune", 1, 0], [A, "verdant", 1, 2], [E, "abyss", 2, 1]], "no_base": [E], "no_ai": [E],
		"brief": "Four hundred years ago. The night the Loom was opened. Hold the Loom-hall for as long as anyone ever did.",
		"setup": [{"do": "building", "id": "throat", "team": E, "at": [140, 52], "tag": "maw", "hp": 30000}],
		"intro": [N("The Loomfall, year zero. The lanterns of five peoples hang over the great Loom."),
			L("grandfather_stone", "scared", "We were young then. We were only one. We saw the floor of the world open like a mouth."),
			L("barkhollow", "sad", "Hold, little ones. Hold as long as you can. It will not be long enough. It never is.")],
		"objectives": [obj("hold", "Hold the Loom-hall", "survive", {"time": 600})],
		"triggers": [{"every": 30, "t": 20, "do": [wave(E, ["hollow_knight", "hollow_knight", "hollow_singer", "hollow_singer"], [130, 60], "home", "The Hollow pours up through the floor of the world.")]}],
		"outro": [L("grandfather_stone", "sad", "And then the lanterns fell. And then we forgot. Now you remember for us.")]})
	return out
