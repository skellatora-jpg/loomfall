class_name Campaign
extends RefCounted
## Campaign progression: which missions are complete / unlocked, saved to user://, and the match
## config a mission runs on.

const SAVE := "user://campaign.json"

static var _done: Dictionary = {}
static var _loaded := false


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	if FileAccess.file_exists(SAVE):
		var f := FileAccess.open(SAVE, FileAccess.READ)
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			_done = d.get("done", {})


static func _save() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"done": _done}))


static func mark_complete(id: String) -> void:
	_load()
	_done[id] = true
	_save()


static func is_complete(id: String) -> bool:
	_load()
	return _done.get(id, false)


## Main missions unlock in order; secret missions unlock when their "unlock" mission is complete.
static func is_unlocked(id: String) -> bool:
	_load()
	var m := Missions.get_mission(id)
	if m.is_empty():
		return false
	if m.get("secret", false):
		return is_complete(m.unlock)
	var prev := ""
	for x in Missions.all():
		if x.get("secret", false):
			continue
		if x.id == id:
			return prev == "" or is_complete(prev)
		prev = x.id
	return false


## The next main mission after `id`, or "" at the end of the story.
static func next_of(id: String) -> String:
	var found := false
	for x in Missions.all():
		if x.get("secret", false):
			continue
		if found:
			return x.id
		if x.id == id:
			found = true
	return ""


static func build_config(id: String) -> Dictionary:
	var m := Missions.get_mission(id)
	if m.is_empty():
		return {}
	var four := false
	for sl in m.slots:
		if int(sl[3]) >= 2:
			four = true
	var mode: String = m.get("mode", "2v2" if four else "1v1")
	return {
		"mission": id, "mission_title": m.title, "script": m,
		"biome": m.get("biome", "sanctuary"), "seed": int(m.get("seed", 1234)),
		"player_faction": m.slots[0][1], "ai_faction": m.slots[1][1] if m.slots.size() > 1 else "abyss",
		"mode": mode, "slots": m.slots, "no_base": m.get("no_base", []), "no_ai": m.get("no_ai", []),
		"difficulty": m.get("difficulty", "knight"), "density": "normal",
	}
