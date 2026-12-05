class_name ModelFactory
## Procedural, fully code-built 3D models: units (biped/quadruped rigs), buildings, trees, props.
## All parts are merged per-limb into vertex-coloured ArrayMeshes using one cel-shader material + ink outline.

static var toon_mat: ShaderMaterial
static var toon_mat_noline: ShaderMaterial
static var outline_mat: ShaderMaterial
static var crystal_mats := {}
static var _mesh_cache := {}
static var _ready := false

# palette
const INK := Color(0.07, 0.06, 0.10)
const STEEL := Color(0.78, 0.82, 0.90)
const STEEL_DK := Color(0.42, 0.46, 0.58)
const GOLD := Color(0.95, 0.76, 0.32)
const WHITE := Color(0.95, 0.94, 0.90)
const SKIN := Color(0.98, 0.82, 0.70)
const LEATHER := Color(0.45, 0.30, 0.20)
const WOOD := Color(0.48, 0.32, 0.20)
const WOOD_DK := Color(0.30, 0.20, 0.13)
const STONE := Color(0.68, 0.66, 0.64)
const STONE_DK := Color(0.45, 0.44, 0.46)
const CREAM := Color(0.92, 0.86, 0.68)
const OBSIDIAN := Color(0.16, 0.13, 0.19)
const OBSIDIAN_HI := Color(0.30, 0.24, 0.34)
const BLOOD := Color(0.85, 0.12, 0.18)
const TORII := Color(0.85, 0.22, 0.16)
const SLATE_ROOF := Color(0.27, 0.30, 0.40)
const DOME := Color(0.36, 0.44, 0.62)
# emissive colours (alpha < 1 => glow)
const GLOW_CYAN := Color(0.35, 0.95, 1.0, 0.25)
const GLOW_RED := Color(1.0, 0.25, 0.2, 0.3)
const GLOW_GOLD := Color(1.0, 0.85, 0.4, 0.4)
const GLOW_PURPLE := Color(0.8, 0.4, 1.0, 0.25)


static func init() -> void:
	if _ready:
		return
	_ready = true
	outline_mat = ShaderMaterial.new()
	outline_mat.shader = load("res://shaders/outline.gdshader")
	toon_mat = ShaderMaterial.new()
	toon_mat.shader = load("res://shaders/toon.gdshader")
	toon_mat.next_pass = outline_mat
	toon_mat_noline = ShaderMaterial.new()
	toon_mat_noline.shader = toon_mat.shader
	var cshader: Shader = load("res://shaders/crystal.gdshader")
	for k in ["cyan", "red", "unstable", "gold", "ice", "ember"]:
		var m := ShaderMaterial.new()
		m.shader = cshader
		match k:
			"red":
				m.set_shader_parameter("base_color", Color(0.9, 0.12, 0.18))
				m.set_shader_parameter("core_color", Color(1.0, 0.6, 0.4))
			"unstable":
				m.set_shader_parameter("base_color", Color(0.95, 0.35, 0.85))
				m.set_shader_parameter("core_color", Color(0.6, 1.0, 1.0))
				m.set_shader_parameter("pulse_speed", 5.0)
				m.set_shader_parameter("glow", 2.4)
			"gold":
				m.set_shader_parameter("base_color", Color(1.0, 0.78, 0.25))
				m.set_shader_parameter("core_color", Color(1.0, 1.0, 0.8))
			"ice":
				m.set_shader_parameter("base_color", Color(0.6, 0.75, 1.0))
				m.set_shader_parameter("core_color", Color(0.95, 0.95, 1.0))
			"ember":
				m.set_shader_parameter("base_color", Color(1.0, 0.4, 0.08))
				m.set_shader_parameter("core_color", Color(1.0, 0.85, 0.4))
		m.next_pass = outline_mat
		crystal_mats[k] = m


static func mi(mesh: Mesh, shadows := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


static func _bake(key: String, mb: MeshBuilder, crystal := "cyan") -> ArrayMesh:
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var m := mb.build(toon_mat, crystal_mats.get(crystal, crystal_mats["cyan"]))
	_mesh_cache[key] = m
	return m


# =====================================================================================
#  BIPED SPECS
# =====================================================================================
static func biped_spec(model: String, team_col: Color) -> Dictionary:
	var s := {"armor": STEEL, "armor_dk": STEEL_DK, "trim": GOLD, "cloth": team_col, "skin": SKIN,
		"helm": "knight", "weapon": "sword", "offhand": "none", "cape": true, "robe": false,
		"scale": 1.15, "bulk": 1.0, "eye": Color(0.2, 0.2, 0.3), "crystal": "cyan", "hair": Color(0.9, 0.5, 0.7)}
	match model:
		"human_worker":
			s.merge({"armor": Color(0.86, 0.82, 0.74), "armor_dk": Color(0.6, 0.55, 0.48), "helm": "hood", "weapon": "pick", "cape": false, "robe": true, "scale": 1.05}, true)
		"human_knight":
			s.merge({"offhand": "tower_shield"}, true)
		"human_ranger":
			s.merge({"armor": Color(0.55, 0.62, 0.48), "armor_dk": Color(0.36, 0.40, 0.30), "helm": "hood", "weapon": "none", "offhand": "bow", "bulk": 0.9}, true)
		"human_spellblade":
			s.merge({"armor": Color(0.86, 0.88, 0.96), "helm": "crest", "weapon": "crystal_sword", "bulk": 0.95}, true)
		"human_mage":
			s.merge({"armor": Color(0.25, 0.32, 0.62), "armor_dk": Color(0.16, 0.2, 0.42), "helm": "mage_hat", "weapon": "staff", "robe": true, "bulk": 0.9}, true)
		"hero_seraphine":
			s.merge({"armor": WHITE, "armor_dk": Color(0.75, 0.72, 0.68), "helm": "hair", "weapon": "crystal_sword", "offhand": "shield", "scale": 1.38, "hair": Color(0.98, 0.62, 0.78), "eye": Color(0.3, 0.8, 1.0, 0.4)}, true)
		"merc":
			s.merge({"armor": Color(0.55, 0.45, 0.35), "armor_dk": Color(0.35, 0.28, 0.22), "trim": Color(0.7, 0.6, 0.4), "helm": "bandana", "weapon": "axe", "offhand": "shield", "cape": false}, true)
		"brigand":
			s.merge({"armor": Color(0.42, 0.40, 0.46), "armor_dk": Color(0.28, 0.26, 0.32), "trim": Color(0.5, 0.45, 0.5), "cloth": Color(0.35, 0.25, 0.4), "helm": "bandana", "weapon": "axe", "cape": true}, true)
		"demon_worker":
			s.merge({"armor": Color(0.36, 0.24, 0.26), "armor_dk": Color(0.22, 0.14, 0.16), "trim": Color(0.55, 0.2, 0.2), "skin": Color(0.62, 0.22, 0.26), "helm": "horns", "weapon": "pick", "cape": false, "robe": true, "eye": GLOW_RED}, true)
		"demon_guard":
			s.merge({"armor": OBSIDIAN, "armor_dk": OBSIDIAN_HI, "trim": BLOOD, "skin": Color(0.6, 0.2, 0.25), "helm": "horned_helm", "weapon": "axe", "offhand": "spiked_shield", "eye": GLOW_RED}, true)
		"demon_caster":
			s.merge({"armor": Color(0.3, 0.12, 0.2), "armor_dk": Color(0.18, 0.08, 0.14), "trim": BLOOD, "skin": Color(0.55, 0.2, 0.3), "helm": "horns", "weapon": "staff", "robe": true, "crystal": "red", "eye": GLOW_RED, "bulk": 0.9}, true)
		"demon_brute":
			s.merge({"armor": OBSIDIAN, "armor_dk": OBSIDIAN_HI, "trim": BLOOD, "skin": Color(0.5, 0.15, 0.2), "helm": "horns", "weapon": "club", "cape": false, "scale": 1.75, "bulk": 1.5, "eye": GLOW_RED}, true)
		"hero_vharok":
			s.merge({"armor": OBSIDIAN, "armor_dk": OBSIDIAN_HI, "trim": Color(0.9, 0.3, 0.2), "skin": Color(0.55, 0.15, 0.2), "helm": "horned_helm", "weapon": "greatsword", "scale": 1.5, "bulk": 1.2, "crystal": "red", "eye": GLOW_RED}, true)
		"guardian":
			s.merge({"armor": Color(0.55, 0.58, 0.52), "armor_dk": Color(0.38, 0.42, 0.36), "trim": Color(0.7, 0.4, 0.9), "skin": Color(0.5, 0.52, 0.48), "cloth": Color(0.4, 0.2, 0.5), "helm": "oni", "weapon": "pillar", "cape": true, "scale": 3.2, "bulk": 1.6, "crystal": "unstable", "eye": GLOW_PURPLE}, true)
	return s


static func build_unit(model: String, team_col: Color) -> UnitRig:
	init()
	match model:
		"stalker", "stag", "tortoise":
			return _build_quad(model)
	return _build_biped(model, team_col)


static func _build_biped(model: String, team_col: Color) -> UnitRig:
	var s := biped_spec(model, team_col)
	var key := model + str(team_col)
	var rig := UnitRig.new()
	rig.kind = "biped"
	rig.scale = Vector3.ONE * float(s.scale)
	rig.heavy = float(s.scale) > 1.6
	var bulk: float = s.bulk
	var A: Color = s.armor
	var AD: Color = s.armor_dk
	var T: Color = s.trim
	var C: Color = s.cloth
	var cr: String = s.crystal
	var glow := GLOW_CYAN if cr == "cyan" else (GLOW_RED if cr == "red" else GLOW_PURPLE)

	# ---- torso (incl. head) ----
	var pb := MeshBuilder.new()                       # pelvis: belt, skirt, tabard
	var tb := MeshBuilder.new()                       # chest: spine pivot
	tb.origin = Vector3(0, UnitRig.SPINE_Y, 0)
	var hb := MeshBuilder.new()                       # head: neck pivot
	hb.origin = Vector3(0, UnitRig.NECK_Y, 0)
	if s.robe:
		pb.cyl(Vector3(0.62 * bulk, 0.62, 0.5), Vector3(0, -0.05, 0), AD, 0.7)
		tb.cyl(Vector3(0.5 * bulk, 0.5, 0.4), Vector3(0, 0.45, 0), A, 0.85)
		pb.box(Vector3(0.12, 0.6, 0.02), Vector3(0, 0.0, -0.25), C)
	else:
		pb.cyl(Vector3(0.46 * bulk, 0.26, 0.36), Vector3(0, 0.05, 0), AD, 1.1)       # belt/hips
		pb.box(Vector3(0.48 * bulk, 0.22, 0.38), Vector3(0, 0.08, 0), T)                # belt
		tb.cyl(Vector3(0.52 * bulk, 0.42, 0.40), Vector3(0, 0.38, 0), A, 1.25)          # chest
		tb.sph(Vector3(0.36 * bulk, 0.28, 0.12), Vector3(0, 0.42, -0.17), A.lightened(0.15)) # breastplate
		tb.box(Vector3(0.1, 0.1, 0.04), Vector3(0, 0.45, -0.24), glow if cr != "unstable" else GLOW_PURPLE) # chest gem
		# tabard
		pb.box(Vector3(0.22 * bulk, 0.42, 0.03), Vector3(0, -0.08, -0.2), C)
		pb.box(Vector3(0.24 * bulk, 0.04, 0.035), Vector3(0, 0.12, -0.2), T)
	# pauldrons
	for sx in [-1.0, 1.0]:
		tb.sph(Vector3(0.3, 0.22, 0.3) * Vector3(bulk, 1, 1), Vector3(sx * 0.3 * bulk, 0.6, 0), A, Vector3(0, 0, sx * -0.3))
		tb.box(Vector3(0.22 * bulk, 0.04, 0.26), Vector3(sx * 0.32 * bulk, 0.56, 0), T, Vector3(0, 0, sx * -0.3))
	# neck & head
	tb.cyl(Vector3(0.14, 0.12, 0.14), Vector3(0, 0.64, 0), s.skin)
	var hy := 0.82
	hb.sph(Vector3(0.3, 0.32, 0.3), Vector3(0, hy, 0), s.skin)
	match s.helm:
		"knight":
			hb.sph(Vector3(0.36, 0.36, 0.36), Vector3(0, hy + 0.03, 0.01), A)
			hb.box(Vector3(0.3, 0.05, 0.05), Vector3(0, hy, -0.17), INK)            # visor slit
			hb.box(Vector3(0.05, 0.22, 0.34), Vector3(0, hy + 0.2, 0.02), T)        # crest ridge
			hb.box(Vector3(0.06, 0.16, 0.3), Vector3(0, hy + 0.3, 0.06), C)        # plume
		"crest":
			hb.sph(Vector3(0.34, 0.34, 0.34), Vector3(0, hy + 0.04, 0.01), A)
			hb.box(Vector3(0.28, 0.05, 0.05), Vector3(0, hy, -0.16), glow)
			hb.prism(Vector3(0.05, 0.3, 0.3), Vector3(0, hy + 0.25, 0.04), T)
			hb.prism(Vector3(0.22, 0.12, 0.03), Vector3(0.0, hy + 0.12, -0.17), T)
		"hood":
			hb.sph(Vector3(0.36, 0.38, 0.38), Vector3(0, hy + 0.04, 0.03), AD)
			hb.cyl(Vector3(0.36, 0.25, 0.3), Vector3(0, hy + 0.2, 0.06), AD, 0.0, Vector3(0.4, 0, 0))
			hb.sph(Vector3(0.05, 0.05, 0.03), Vector3(-0.07, hy + 0.01, -0.14), s.eye)
			hb.sph(Vector3(0.05, 0.05, 0.03), Vector3(0.07, hy + 0.01, -0.14), s.eye)
		"mage_hat":
			hb.sph(Vector3(0.05, 0.06, 0.03), Vector3(-0.07, hy + 0.01, -0.14), Color(0.2, 0.3, 0.5))
			hb.sph(Vector3(0.05, 0.06, 0.03), Vector3(0.07, hy + 0.01, -0.14), Color(0.2, 0.3, 0.5))
			hb.cyl(Vector3(0.62, 0.04, 0.62), Vector3(0, hy + 0.12, 0), A)
			hb.cyl(Vector3(0.3, 0.45, 0.3), Vector3(0, hy + 0.35, 0.04), A, 0.0, Vector3(0.25, 0, 0))
			hb.box(Vector3(0.32, 0.05, 0.32), Vector3(0, hy + 0.15, 0), T)
			hb.sph(Vector3(0.08, 0.08, 0.08), Vector3(0, hy + 0.17, -0.16), glow)
		"hair":
			# anime heroine: flowing hair, circlet, glowing eyes
			var H: Color = s.hair
			hb.sph(Vector3(0.36, 0.34, 0.36), Vector3(0, hy + 0.05, 0.03), H)
			hb.sph(Vector3(0.3, 0.5, 0.18), Vector3(0, hy - 0.14, 0.15), H, Vector3(0.2, 0, 0))
			hb.sph(Vector3(0.18, 0.4, 0.14), Vector3(-0.15, hy - 0.08, 0.02), H)
			hb.sph(Vector3(0.18, 0.4, 0.14), Vector3(0.15, hy - 0.08, 0.02), H)
			hb.prism(Vector3(0.3, 0.12, 0.08), Vector3(0, hy + 0.12, -0.14), H, Vector3(PI, 0, 0))   # bangs
			hb.torus(Vector3(0.36, 0.06, 0.36), Vector3(0, hy + 0.1, 0.0), T, 0.8)
			hb.sph(Vector3(0.06, 0.06, 0.04), Vector3(0, hy + 0.14, -0.17), GLOW_CYAN)
			hb.sph(Vector3(0.06, 0.07, 0.03), Vector3(-0.065, hy, -0.135), s.eye)
			hb.sph(Vector3(0.06, 0.07, 0.03), Vector3(0.065, hy, -0.135), s.eye)
		"bandana":
			hb.sph(Vector3(0.33, 0.2, 0.33), Vector3(0, hy + 0.08, 0.01), C)
			hb.box(Vector3(0.06, 0.18, 0.04), Vector3(0.0, hy + 0.0, 0.17), C, Vector3(0.4, 0, 0))
			hb.sph(Vector3(0.05, 0.05, 0.03), Vector3(-0.07, hy, -0.14), INK)
			hb.sph(Vector3(0.05, 0.05, 0.03), Vector3(0.07, hy, -0.14), INK)
			hb.sph(Vector3(0.2, 0.12, 0.12), Vector3(0, hy - 0.1, -0.08), Color(0.4, 0.3, 0.25)) # beard
		"horns", "horned_helm":
			if s.helm == "horned_helm":
				hb.sph(Vector3(0.37, 0.36, 0.37), Vector3(0, hy + 0.03, 0.01), A)
				hb.prism(Vector3(0.28, 0.12, 0.05), Vector3(0, hy - 0.02, -0.17), T, Vector3(PI, 0, 0))
			hb.sph(Vector3(0.06, 0.05, 0.03), Vector3(-0.08, hy + 0.0, -0.16), s.eye)
			hb.sph(Vector3(0.06, 0.05, 0.03), Vector3(0.08, hy + 0.0, -0.16), s.eye)
			for sx in [-1.0, 1.0]:
				hb.cyl(Vector3(0.1, 0.32, 0.1), Vector3(sx * 0.2, hy + 0.2, 0.02), Color(0.9, 0.85, 0.75), 0.0, Vector3(0, 0, sx * -0.7))
				hb.cyl(Vector3(0.07, 0.2, 0.07), Vector3(sx * 0.33, hy + 0.36, 0.02), Color(0.9, 0.85, 0.75), 0.0, Vector3(0.3, 0, sx * -0.1))
		"oni":
			hb.sph(Vector3(0.42, 0.4, 0.4), Vector3(0, hy + 0.02, 0.0), A)
			hb.box(Vector3(0.34, 0.08, 0.06), Vector3(0, hy - 0.1, -0.18), INK)
			hb.prism(Vector3(0.06, 0.08, 0.04), Vector3(-0.08, hy - 0.12, -0.2), WHITE, Vector3(PI, 0, 0))
			hb.prism(Vector3(0.06, 0.08, 0.04), Vector3(0.08, hy - 0.12, -0.2), WHITE, Vector3(PI, 0, 0))
			hb.sph(Vector3(0.08, 0.05, 0.03), Vector3(-0.09, hy + 0.04, -0.19), s.eye)
			hb.sph(Vector3(0.08, 0.05, 0.03), Vector3(0.09, hy + 0.04, -0.19), s.eye)
			hb.cyl(Vector3(0.1, 0.3, 0.1), Vector3(0, hy + 0.3, -0.04), Color(0.9, 0.85, 0.7), 0.0, Vector3(-0.3, 0, 0))
			hb.box(Vector3(0.5, 0.06, 0.06), Vector3(0, hy + 0.12, -0.18), T)
			tb.crystal(0.35, 0.08, Vector3(0, 0.2, 0.25), Vector3(0.5, 0, 0))
			tb.crystal(0.28, 0.07, Vector3(0.22, 0.35, 0.22), Vector3(0.4, 0, -0.4))
	rig.hips = Node3D.new()
	rig.hips.position.y = rig.hips_base
	rig.add_child(rig.hips)
	var pelvis := mi(_bake(key + "_pelvis", pb, cr))
	rig.hips.add_child(pelvis)
	rig.meshes.append(pelvis)
	rig.spine = Node3D.new()
	rig.spine.position.y = UnitRig.SPINE_Y
	rig.hips.add_child(rig.spine)
	var torso := mi(_bake(key + "_torso", tb, cr))
	rig.spine.add_child(torso)
	rig.meshes.append(torso)
	rig.neck = Node3D.new()
	rig.neck.position.y = UnitRig.NECK_Y - UnitRig.SPINE_Y
	rig.spine.add_child(rig.neck)
	var headm := mi(_bake(key + "_head", hb, cr))
	rig.neck.add_child(headm)
	rig.meshes.append(headm)

	# ---- cape ----
	if s.cape:
		var cb := MeshBuilder.new()
		cb.box(Vector3(0.56 * bulk, 0.04, 0.12), Vector3(0, 0, 0), T)
		cb.box(Vector3(0.54 * bulk, 0.95, 0.03), Vector3(0, -0.48, 0.02), C)
		cb.box(Vector3(0.6 * bulk, 0.08, 0.035), Vector3(0, -0.93, 0.02), C.darkened(0.2))
		rig.cape = Node3D.new()
		rig.cape.position = Vector3(0, 0.6 - UnitRig.SPINE_Y, 0.19)
		rig.spine.add_child(rig.cape)
		var cm := mi(_bake(key + "_cape", cb, cr))
		rig.cape.add_child(cm)
		rig.meshes.append(cm)

	# ---- arms ----
	for side in [-1, 1]:
		var ub := MeshBuilder.new()                   # upper arm (shoulder pivot)
		ub.cyl(Vector3(0.15, 0.3, 0.15) * Vector3(bulk, 1, bulk), Vector3(0, -0.15, 0), A)
		ub.sph(Vector3(0.15, 0.15, 0.15) * bulk, Vector3(0, -0.3, 0), AD)   # elbow cap
		var ab := MeshBuilder.new()                   # forearm + hand + held item (elbow pivot)
		ab.origin = Vector3(0, -UnitRig.ELBOW, 0)
		ab.cyl(Vector3(0.14, 0.26, 0.14) * Vector3(bulk, 1, bulk), Vector3(0, -0.42, 0), AD, 1.15)
		ab.box(Vector3(0.17, 0.08, 0.17) * Vector3(bulk, 1, bulk), Vector3(0, -0.32, 0), T)
		ab.sph(Vector3(0.14, 0.14, 0.14) * bulk, Vector3(0, -0.58, 0), AD)   # gauntlet
		var tip := Vector3(0, -0.6, 0)
		if side == 1:
			match s.weapon:
				"sword":
					ab.box(Vector3(0.05, 0.05, 0.22), Vector3(0, -0.6, -0.02), LEATHER)
					ab.box(Vector3(0.26, 0.05, 0.06), Vector3(0, -0.6, -0.14), T)
					ab.box(Vector3(0.08, 0.025, 0.85), Vector3(0, -0.6, -0.58), STEEL.lightened(0.2))
					ab.prism(Vector3(0.08, 0.12, 0.025), Vector3(0, -0.6, -1.06), STEEL.lightened(0.2), Vector3(-PI / 2, 0, 0))
					tip = Vector3(0, -0.6, -1.1)
				"crystal_sword":
					ab.box(Vector3(0.05, 0.05, 0.22), Vector3(0, -0.6, 0.0), LEATHER)
					ab.box(Vector3(0.3, 0.06, 0.07), Vector3(0, -0.6, -0.13), T)
					ab.crystal(1.05, 0.07, Vector3(0, -0.6, -0.15), Vector3(-PI / 2, 0, 0))
					tip = Vector3(0, -0.6, -1.2)
				"greatsword":
					ab.box(Vector3(0.06, 0.06, 0.35), Vector3(0, -0.6, 0.05), LEATHER)
					ab.box(Vector3(0.36, 0.07, 0.08), Vector3(0, -0.6, -0.15), T)
					ab.box(Vector3(0.16, 0.04, 1.3), Vector3(0, -0.6, -0.82), OBSIDIAN_HI)
					ab.box(Vector3(0.04, 0.045, 1.2), Vector3(0, -0.6, -0.8), GLOW_RED)
					ab.prism(Vector3(0.16, 0.2, 0.04), Vector3(0, -0.6, -1.56), OBSIDIAN_HI, Vector3(-PI / 2, 0, 0))
					tip = Vector3(0, -0.6, -1.6)
				"axe":
					ab.cyl(Vector3(0.05, 0.85, 0.05), Vector3(0, -0.6, -0.3), WOOD, 1.0, Vector3(PI / 2, 0, 0))
					ab.prism(Vector3(0.04, 0.3, 0.3), Vector3(0, -0.47, -0.66), STEEL, Vector3(0, 0, 0))
					ab.box(Vector3(0.05, 0.08, 0.1), Vector3(0, -0.6, -0.66), T)
					tip = Vector3(0, -0.4, -0.7)
				"club":
					ab.cyl(Vector3(0.12, 1.0, 0.12), Vector3(0, -0.6, -0.45), OBSIDIAN, 2.2, Vector3(-PI / 2, 0, 0))
					ab.box(Vector3(0.05, 0.05, 0.6), Vector3(0.08, -0.6, -0.7), GLOW_RED)
					tip = Vector3(0, -0.6, -0.95)
				"pillar":
					ab.cyl(Vector3(0.22, 1.3, 0.22), Vector3(0, -0.6, -0.6), STONE_DK, 1.4, Vector3(-PI / 2, 0, 0), 6)
					ab.torus(Vector3(0.36, 0.1, 0.36), Vector3(0, -0.6, -1.0), Color(0.6, 0.4, 0.8), 0.6, Vector3(PI / 2, 0, 0))
					ab.crystal(0.4, 0.09, Vector3(0, -0.6, -1.25), Vector3(-PI / 2, 0, 0))
					tip = Vector3(0, -0.6, -1.3)
				"staff":
					ab.cyl(Vector3(0.05, 1.7, 0.05), Vector3(0, -0.6, -0.25), WOOD_DK, 1.0, Vector3(PI / 2, 0, 0))
					ab.torus(Vector3(0.18, 0.18, 0.18), Vector3(0, -0.6, -1.12), T, 0.6)
					ab.crystal(0.3, 0.07, Vector3(0, -0.6, -1.0), Vector3(-PI / 2, 0, 0))
					tip = Vector3(0, -0.6, -1.22)
				"pick":
					ab.cyl(Vector3(0.05, 0.7, 0.05), Vector3(0, -0.6, -0.25), WOOD, 1.0, Vector3(PI / 2, 0, 0))
					ab.cyl(Vector3(0.06, 0.5, 0.06), Vector3(0, -0.6, -0.58), STEEL_DK, 0.2, Vector3(0, 0, 0))
					tip = Vector3(0, -0.4, -0.6)
		else:
			match s.offhand:
				"tower_shield":
					ab.box(Vector3(0.52, 0.85, 0.07), Vector3(-0.06, -0.55, -0.2), A)
					ab.box(Vector3(0.56, 0.06, 0.08), Vector3(-0.06, -0.14, -0.2), T)
					ab.box(Vector3(0.56, 0.06, 0.08), Vector3(-0.06, -0.96, -0.2), T)
					ab.box(Vector3(0.36, 0.55, 0.03), Vector3(-0.06, -0.55, -0.245), C)
					ab.sph(Vector3(0.14, 0.14, 0.06), Vector3(-0.06, -0.5, -0.27), GLOW_CYAN if cr == "cyan" else glow)
				"shield":
					ab.cyl(Vector3(0.55, 0.06, 0.55), Vector3(-0.05, -0.55, -0.18), A, 1.0, Vector3(PI / 2, 0, 0), 12)
					ab.torus(Vector3(0.56, 0.08, 0.56), Vector3(-0.05, -0.55, -0.2), T, 0.82, Vector3(PI / 2, 0, 0))
					ab.sph(Vector3(0.14, 0.14, 0.07), Vector3(-0.05, -0.55, -0.23), GLOW_CYAN if cr == "cyan" else glow)
				"spiked_shield":
					ab.cyl(Vector3(0.6, 0.07, 0.6), Vector3(-0.05, -0.55, -0.18), OBSIDIAN, 1.0, Vector3(PI / 2, 0, 0), 6)
					ab.cyl(Vector3(0.12, 0.28, 0.12), Vector3(-0.05, -0.55, -0.33), Color(0.85, 0.8, 0.7), 0.0, Vector3(-PI / 2, 0, 0))
					ab.box(Vector3(0.45, 0.05, 0.02), Vector3(-0.05, -0.55, -0.22), GLOW_RED)
				"bow":
					# limbs run along forearm z so the bow stands vertical when the arm is raised to aim
					ab.box(Vector3(0.05, 0.05, 0.6), Vector3(0, -0.53, -0.3), WOOD_DK, Vector3(0.2, 0, 0))
					ab.box(Vector3(0.05, 0.05, 0.6), Vector3(0, -0.53, 0.3), WOOD_DK, Vector3(-0.2, 0, 0))
					ab.box(Vector3(0.06, 0.07, 0.14), Vector3(0, -0.6, 0), T)
					ab.box(Vector3(0.012, 0.012, 1.16), Vector3(0, -0.44, 0), WHITE)
					ab.crystal(0.12, 0.03, Vector3(0, -0.66, 0), Vector3(PI, 0, 0))
		var pivot := Node3D.new()
		pivot.position = Vector3(side * 0.33 * bulk, 0.56 - UnitRig.SPINE_Y, 0)
		rig.spine.add_child(pivot)
		var um := mi(_bake("%s_uarm%d" % [key, side], ub, cr))
		pivot.add_child(um)
		rig.meshes.append(um)
		var elbow := Node3D.new()
		elbow.position = Vector3(0, -UnitRig.ELBOW, 0)
		pivot.add_child(elbow)
		var am := mi(_bake("%s_arm%d" % [key, side], ab, cr))
		elbow.add_child(am)
		rig.meshes.append(am)
		if side == 1:
			rig.arm_r = pivot
			rig.elbow_r = elbow
			var tipn := Node3D.new()
			tipn.position = tip + Vector3(0, UnitRig.ELBOW, 0)
			elbow.add_child(tipn)
			rig.weapon_tip = tipn
		else:
			rig.arm_l = pivot
			rig.elbow_l = elbow

	# ---- legs: thigh (hip pivot) -> shin (knee) -> boot (ankle) ----
	for side in [-1, 1]:
		var thb := MeshBuilder.new()
		var shb := MeshBuilder.new()
		shb.origin = Vector3(0, -UnitRig.THIGH, 0)
		var ftb := MeshBuilder.new()
		ftb.origin = Vector3(0, -UnitRig.THIGH - UnitRig.SHIN, 0)
		if s.robe:
			thb.cyl(Vector3(0.16, 0.46, 0.16), Vector3(0, -0.22, 0), AD)
			shb.cyl(Vector3(0.15, 0.44, 0.15), Vector3(0, -0.65, 0), AD, 0.85)
		else:
			thb.cyl(Vector3(0.19, 0.47, 0.2) * Vector3(bulk, 1, bulk), Vector3(0, -0.22, 0), AD)
			shb.sph(Vector3(0.18, 0.16, 0.18) * Vector3(bulk, 1, bulk), Vector3(0, -0.46, -0.03), A)  # knee
			shb.cyl(Vector3(0.18, 0.4, 0.2) * Vector3(bulk, 1, bulk), Vector3(0, -0.66, 0), A, 0.8)
		ftb.box(Vector3(0.18, 0.12, 0.32) * Vector3(bulk, 1, 1), Vector3(0, -0.9, -0.06), AD.darkened(0.25))
		var lp := Node3D.new()
		lp.position = Vector3(side * 0.13 * bulk, -0.02, 0)
		rig.hips.add_child(lp)
		var tm := mi(_bake("%s_thigh%d" % [key, side], thb, cr))
		lp.add_child(tm)
		rig.meshes.append(tm)
		var kn := Node3D.new()
		kn.position.y = -UnitRig.THIGH
		lp.add_child(kn)
		var sm := mi(_bake("%s_shin%d" % [key, side], shb, cr))
		kn.add_child(sm)
		rig.meshes.append(sm)
		var an := Node3D.new()
		an.position.y = -UnitRig.SHIN
		kn.add_child(an)
		var fm := mi(_bake("%s_foot%d" % [key, side], ftb, cr))
		an.add_child(fm)
		rig.meshes.append(fm)
		if side == -1:
			rig.leg_l = lp
			rig.knee_l = kn
			rig.foot_l = an
		else:
			rig.leg_r = lp
			rig.knee_r = kn
			rig.foot_r = an
	rig.weapon = s.weapon
	rig.offhand = s.offhand
	rig.model = model
	return rig


static func _build_quad(model: String) -> UnitRig:
	var rig := UnitRig.new()
	rig.kind = "quad"
	var body_col: Color
	var dk: Color
	var len := 1.4
	var hgt := 0.85
	var leg_len := 0.8
	var width := 0.5
	match model:
		"stag":
			body_col = Color(0.72, 0.52, 0.34); dk = Color(0.95, 0.9, 0.82); len = 1.3; hgt = 1.05; leg_len = 0.95; width = 0.42
		"stalker":
			body_col = Color(0.24, 0.2, 0.32); dk = Color(0.12, 0.1, 0.18); len = 1.5; hgt = 0.75; leg_len = 0.7; width = 0.5
		"tortoise":
			body_col = Color(0.42, 0.5, 0.36); dk = Color(0.48, 0.46, 0.44); len = 1.9; hgt = 0.7; leg_len = 0.55; width = 1.3
	rig.hips_base = hgt
	rig.hips = Node3D.new()
	rig.hips.position.y = hgt
	rig.add_child(rig.hips)
	var bb := MeshBuilder.new()
	var crystal := "cyan"
	match model:
		"tortoise":
			bb.hemi(Vector3(2.4, 1.6, 2.6), Vector3(0, -0.15, 0), dk)
			bb.cyl(Vector3(2.5, 0.18, 2.7), Vector3(0, -0.12, 0), body_col.darkened(0.2), 1.0, Vector3.ZERO, 14)
			for i in 7:
				var a := i * TAU / 7.0
				bb.crystal(0.6 + (i % 3) * 0.2, 0.12, Vector3(cos(a) * 0.5, 0.35, sin(a) * 0.55), Vector3(sin(a) * 0.4, 0, -cos(a) * 0.4))
			bb.crystal(1.0, 0.16, Vector3(0, 0.5, 0))
		_:
			bb.sph(Vector3(width * 1.5, hgt * 0.65, len), Vector3(0, 0, 0), body_col)
			bb.sph(Vector3(width * 1.2, hgt * 0.45, len * 0.7), Vector3(0, -0.12, 0.05), dk if model == "stag" else body_col)
			if model == "stalker":
				for i in 4:
					bb.prism(Vector3(0.08, 0.25, 0.15), Vector3(0, 0.3, -0.4 + i * 0.25), Color(0.5, 0.3, 0.8, 0.4))
	var body := mi(_bake(model + "_body", bb, crystal))
	rig.hips.add_child(body)
	rig.meshes.append(body)
	# head
	var hb := MeshBuilder.new()
	match model:
		"stag":
			hb.cyl(Vector3(0.22, 0.6, 0.26), Vector3(0, 0.25, -0.12), body_col, 0.8, Vector3(-0.5, 0, 0))
			hb.sph(Vector3(0.26, 0.28, 0.48), Vector3(0, 0.55, -0.38), body_col)
			hb.sph(Vector3(0.08, 0.08, 0.04), Vector3(-0.1, 0.6, -0.5), INK)
			hb.sph(Vector3(0.08, 0.08, 0.04), Vector3(0.1, 0.6, -0.5), INK)
			for sx in [-1.0, 1.0]:
				hb.crystal(0.6, 0.04, Vector3(sx * 0.1, 0.7, -0.3), Vector3(-0.2, 0, sx * -0.5))
				hb.crystal(0.35, 0.03, Vector3(sx * 0.22, 0.95, -0.3), Vector3(0.2, 0, sx * -1.0))
		"stalker":
			hb.sph(Vector3(0.42, 0.36, 0.5), Vector3(0, 0.05, -0.25), body_col)
			hb.sph(Vector3(0.26, 0.2, 0.3), Vector3(0, -0.02, -0.5), dk)
			hb.sph(Vector3(0.08, 0.06, 0.04), Vector3(-0.1, 0.1, -0.48), GLOW_PURPLE)
			hb.sph(Vector3(0.08, 0.06, 0.04), Vector3(0.1, 0.1, -0.48), GLOW_PURPLE)
			hb.prism(Vector3(0.12, 0.2, 0.06), Vector3(-0.13, 0.28, -0.2), body_col)
			hb.prism(Vector3(0.12, 0.2, 0.06), Vector3(0.13, 0.28, -0.2), body_col)
		"tortoise":
			hb.sph(Vector3(0.45, 0.4, 0.6), Vector3(0, 0.0, -0.3), body_col)
			hb.sph(Vector3(0.08, 0.08, 0.04), Vector3(-0.15, 0.08, -0.55), INK)
			hb.sph(Vector3(0.08, 0.08, 0.04), Vector3(0.15, 0.08, -0.55), INK)
	rig.head = Node3D.new()
	rig.head.position = Vector3(0, 0.1 if model != "tortoise" else -0.1, -len * 0.45 if model != "tortoise" else -1.2)
	rig.hips.add_child(rig.head)
	var hm := mi(_bake(model + "_head", hb, crystal))
	rig.head.add_child(hm)
	rig.meshes.append(hm)
	rig.weapon_tip = rig.head
	# tail
	if model != "tortoise":
		var tlb := MeshBuilder.new()
		if model == "stalker":
			tlb.cyl(Vector3(0.1, 0.9, 0.1), Vector3(0, 0, 0.45), body_col, 0.3, Vector3(PI / 2 + 0.4, 0, 0))
		else:
			tlb.sph(Vector3(0.14, 0.2, 0.12), Vector3(0, 0, 0.05), dk)
		rig.tail = Node3D.new()
		rig.tail.position = Vector3(0, 0.1, len * 0.5)
		rig.hips.add_child(rig.tail)
		var tm := mi(_bake(model + "_tail", tlb, crystal))
		rig.tail.add_child(tm)
		rig.meshes.append(tm)
	# legs: upper (hip/shoulder pivot) + lower (knee/hock pivot); front knees fold back, hind hocks fold forward
	var ub := MeshBuilder.new()
	var lb := MeshBuilder.new()
	var half := leg_len * 0.5
	lb.origin = Vector3(0, -half, 0)
	if model == "tortoise":
		ub.cyl(Vector3(0.34, half + 0.05, 0.34), Vector3(0, -half * 0.5, 0), body_col, 1.1)
		lb.cyl(Vector3(0.3, half, 0.3), Vector3(0, -half * 1.5, 0), body_col, 1.25)
		lb.sph(Vector3(0.36, 0.12, 0.4), Vector3(0, -leg_len, -0.04), body_col.darkened(0.2))
	else:
		ub.cyl(Vector3(0.14, half + 0.06, 0.16), Vector3(0, -half * 0.5, 0), body_col, 0.75)
		lb.cyl(Vector3(0.08, half, 0.08), Vector3(0, -half * 1.5, 0), dk if model == "stag" else body_col, 0.8)
		lb.sph(Vector3(0.1, 0.07, 0.13), Vector3(0, -leg_len, -0.02), INK.lightened(0.15))
	var up_mesh := _bake(model + "_uleg", ub, crystal)
	var lo_mesh := _bake(model + "_lleg", lb, crystal)
	var lx := width * 0.45 if model != "tortoise" else 0.85
	var lz := len * 0.35 if model != "tortoise" else 0.8
	for p in [Vector3(-lx, 0, -lz), Vector3(lx, 0, -lz), Vector3(-lx, 0, lz), Vector3(lx, 0, lz)]:
		var lp := Node3D.new()
		lp.position = p + Vector3(0, hgt, 0)
		rig.add_child(lp)
		var um := mi(up_mesh)
		lp.add_child(um)
		rig.meshes.append(um)
		var kn := Node3D.new()
		kn.position.y = -half
		lp.add_child(kn)
		var lm := mi(lo_mesh)
		kn.add_child(lm)
		rig.meshes.append(lm)
		rig.legs.append(lp)
		rig.knees.append(kn)
	rig.model = model
	rig.leg_len = leg_len
	return rig


# =====================================================================================
#  BUILDINGS
# =====================================================================================
static func build_building(model: String, team_col: Color) -> Node3D:
	init()
	var key := "b_" + model + str(team_col)
	var root := Node3D.new()
	if _mesh_cache.has(key):
		root.add_child(mi(_mesh_cache[key]))
		return root
	var b := MeshBuilder.new()
	var cr := "cyan"
	var C := team_col
	match model:
		"sanctum":
			b.cyl(Vector3(10.4, 0.8, 10.4), Vector3(0, 0.4, 0), STONE_DK, 1.0, Vector3.ZERO, 8)
			b.cyl(Vector3(9.6, 0.3, 9.6), Vector3(0, 0.9, 0), STONE, 1.0, Vector3.ZERO, 8)
			b.cyl(Vector3(8.4, 2.6, 8.4), Vector3(0, 2.3, 0), CREAM, 1.0, Vector3(0, PI / 8, 0), 8)
			b.cyl(Vector3(8.9, 0.35, 8.9), Vector3(0, 3.6, 0), GOLD, 1.0, Vector3(0, PI / 8, 0), 8)
			b.hemi(Vector3(8.2, 6.0, 8.2), Vector3(0, 3.7, 0), DOME, Vector3.ZERO, 8, 4)
			for i in 8:   # gold ribs
				var a := i * TAU / 8.0 + PI / 8
				for j in 4:
					var e := (j + 0.5) / 4.0 * PI / 2
					var r := 4.12 * cos(e)
					var y := 3.7 + 3.0 * sin(e)
					var tangent := Vector3(-sin(e) * cos(a), cos(e) * 0.75, -sin(e) * sin(a)).normalized()
					var outward := Vector3(cos(e) * cos(a), sin(e), cos(e) * sin(a))
					b._append("box", Transform3D(Basis.looking_at(tangent, outward) * Basis.from_scale(Vector3(0.28, 0.28, 1.6)), Vector3(cos(a) * r, y, sin(a) * r)), GOLD, 0)
			b.cyl(Vector3(2.2, 0.6, 2.2), Vector3(0, 6.75, 0), GOLD, 0.85, Vector3.ZERO, 6)
			b.crystal(2.2, 0.45, Vector3(0, 7.0, 0))
			# door arch facing +Z
			b.box(Vector3(2.4, 2.8, 0.8), Vector3(0, 2.3, 4.1), GOLD)
			b.box(Vector3(1.6, 2.2, 0.4), Vector3(0, 2.0, 4.4), Color(0.4, 0.95, 1.0, 0.3))
			b.prism(Vector3(2.8, 0.9, 1.0), Vector3(0, 4.1, 4.1), GOLD)
			b.box(Vector3(2.0, 0.3, 1.6), Vector3(0, 0.95, 5.2), STONE)
			# crystal spires on pedestals
			for i in 4:
				var a := i * TAU / 4.0 + PI / 4
				var p := Vector3(cos(a) * 4.9, 0, sin(a) * 4.9)
				b.cyl(Vector3(0.9, 1.2, 0.9), p + Vector3(0, 0.9, 0), STONE, 0.8, Vector3.ZERO, 6)
				b.cyl(Vector3(0.6, 3.4, 0.6), p + Vector3(0, 3.0, 0), CREAM, 0.0, Vector3.ZERO, 4)
				b.crystal(1.8, 0.28, p + Vector3(0, 1.5, 0))
			# team banners
			for sx in [-1.0, 1.0]:
				b.box(Vector3(0.9, 2.0, 0.08), Vector3(sx * 2.2, 2.5, 4.25), C)
				b.box(Vector3(1.0, 0.12, 0.12), Vector3(sx * 2.2, 3.55, 4.25), GOLD)
		"hearth":
			b.box(Vector3(5.0, 0.4, 5.0), Vector3(0, 0.2, 0), STONE_DK)
			b.box(Vector3(4.2, 2.2, 3.8), Vector3(0, 1.5, 0), CREAM)
			b.box(Vector3(4.3, 0.3, 3.9), Vector3(0, 0.55, 0), WOOD)
			for sx in [-1.0, 1.0]:
				b.box(Vector3(0.3, 2.4, 0.3), Vector3(sx * 2.05, 1.5, 1.85), WOOD_DK)
				b.box(Vector3(0.3, 2.4, 0.3), Vector3(sx * 2.05, 1.5, -1.85), WOOD_DK)
			b.prism(Vector3(5.0, 1.8, 4.6), Vector3(0, 3.5, 0), Color(0.62, 0.22, 0.28))
			b.box(Vector3(5.1, 0.18, 0.3), Vector3(0, 4.35, 0), GOLD)
			b.box(Vector3(1.0, 1.4, 0.2), Vector3(0, 1.1, 1.95), WOOD_DK)
			b.box(Vector3(0.7, 0.7, 0.2), Vector3(1.3, 1.7, 1.95), Color(1.0, 0.85, 0.5, 0.4))
			b.box(Vector3(0.6, 1.4, 0.6), Vector3(-1.4, 4.0, -0.8), STONE_DK)
			b.box(Vector3(0.6, 1.2, 0.06), Vector3(-1.0, 2.0, 1.98), C)
			# stone lantern
			b.cyl(Vector3(0.3, 0.8, 0.3), Vector3(2.0, 0.8, 2.3), STONE, 1.0, Vector3.ZERO, 6)
			b.box(Vector3(0.5, 0.4, 0.5), Vector3(2.0, 1.35, 2.3), Color(1.0, 0.85, 0.45, 0.35))
			b.prism(Vector3(0.7, 0.35, 0.7), Vector3(2.0, 1.72, 2.3), STONE)
		"barracks":
			b.box(Vector3(8.0, 0.6, 7.0), Vector3(0, 0.3, -0.3), STONE_DK)
			b.box(Vector3(7.0, 2.8, 5.2), Vector3(0, 2.0, -0.8), WOOD)
			b.box(Vector3(7.2, 0.3, 5.4), Vector3(0, 0.75, -0.8), STONE)
			for i in 5:
				b.box(Vector3(0.35, 3.0, 0.35), Vector3(-3.3 + i * 1.65, 2.0, 1.8), TORII)
			b.prism(Vector3(8.2, 1.8, 6.4), Vector3(0, 4.3, -0.8), SLATE_ROOF)
			b.box(Vector3(8.4, 0.22, 0.4), Vector3(0, 5.25, -0.8), GOLD)
			b.prism(Vector3(4.0, 1.2, 3.0), Vector3(0, 5.9, -0.8), SLATE_ROOF)
			b.box(Vector3(2.2, 2.2, 0.2), Vector3(0, 1.9, 1.75), WOOD_DK)
			b.box(Vector3(1.2, 0.8, 0.1), Vector3(0, 3.0, 1.86), Color(0.4, 0.95, 1.0, 0.35))
			# torii gate in front
			for sx in [-1.0, 1.0]:
				b.cyl(Vector3(0.38, 3.6, 0.38), Vector3(sx * 1.9, 1.8, 3.3), TORII)
				b.box(Vector3(0.5, 0.3, 0.5), Vector3(sx * 1.9, 0.15, 3.3), INK.lightened(0.1))
			b.box(Vector3(5.2, 0.35, 0.5), Vector3(0, 3.65, 3.3), INK.lightened(0.05))
			b.box(Vector3(4.6, 0.3, 0.4), Vector3(0, 3.2, 3.3), TORII)
			b.box(Vector3(0.6, 0.7, 0.1), Vector3(0, 3.4, 3.55), GOLD)
			for sx in [-1.0, 1.0]:
				b.box(Vector3(0.8, 2.4, 0.06), Vector3(sx * 3.0, 2.2, 1.95), C)
		"obelisk":
			b.cyl(Vector3(3.0, 0.5, 3.0), Vector3(0, 0.25, 0), STONE_DK, 1.0, Vector3.ZERO, 4)
			b.cyl(Vector3(1.6, 4.5, 1.6), Vector3(0, 2.7, 0), STONE, 0.45, Vector3(0, PI / 4, 0), 4)
			b.box(Vector3(1.2, 0.25, 1.2), Vector3(0, 2.0, 0), GOLD, Vector3(0, PI / 4, 0))
			b.box(Vector3(0.12, 3.5, 0.06), Vector3(0, 2.8, 0.62), GLOW_CYAN)
			b.crystal(1.6, 0.35, Vector3(0, 5.0, 0))
		"spire":
			b.cyl(Vector3(4.0, 0.6, 4.0), Vector3(0, 0.3, 0), STONE_DK, 1.0, Vector3.ZERO, 8)
			b.cyl(Vector3(2.8, 7.0, 2.8), Vector3(0, 4.0, 0), CREAM, 0.7, Vector3.ZERO, 8)
			for y in [2.0, 4.5, 7.2]:
				b.cyl(Vector3(2.9 - y * 0.08, 0.3, 2.9 - y * 0.08), Vector3(0, y, 0), GOLD, 1.0, Vector3.ZERO, 8)
			b.cyl(Vector3(3.2, 0.5, 3.2), Vector3(0, 7.6, 0), STONE, 1.0, Vector3.ZERO, 8)
			for i in 4:
				var a := i * TAU / 4.0
				b.prism(Vector3(0.5, 1.2, 0.5), Vector3(cos(a) * 1.4, 8.4, sin(a) * 1.4), GOLD)
			b.crystal(1.6, 0.55, Vector3(0, 7.9, 0))
			b.box(Vector3(0.7, 1.0, 0.1), Vector3(0, 3.0, 1.2), C)
		"sunshrine":
			b.cyl(Vector3(7.2, 0.6, 7.2), Vector3(0, 0.3, 0), STONE_DK, 1.0, Vector3.ZERO, 6)
			b.cyl(Vector3(6.4, 0.3, 6.4), Vector3(0, 0.75, 0), STONE, 1.0, Vector3.ZERO, 6)
			for i in 6:
				var a := i * TAU / 6.0
				b.cyl(Vector3(0.5, 3.2, 0.5), Vector3(cos(a) * 2.6, 2.5, sin(a) * 2.6), CREAM, 1.0, Vector3.ZERO, 6)
			b.cyl(Vector3(6.2, 0.4, 6.2), Vector3(0, 4.2, 0), GOLD, 1.0, Vector3.ZERO, 6)
			b.hemi(Vector3(4.6, 3.2, 4.6), Vector3(0, 4.3, 0), DOME, Vector3.ZERO, 6, 3)
			for i in 6:   # solar hex panels
				var a := i * TAU / 6.0 + PI / 6
				b.cyl(Vector3(1.5, 0.15, 1.5), Vector3(cos(a) * 2.1, 5.2, sin(a) * 2.1), Color(0.95, 0.8, 0.35, 0.55), 1.0, Vector3(cos(a + PI / 2) * 0.6, 0, sin(a + PI / 2) * 0.6), 6)
			b.crystal(2.4, 0.5, Vector3(0, 1.0, 0))
			b.crystal(1.2, 0.3, Vector3(0, 6.0, 0))
			for sx in [-1.0, 1.0]:
				b.cyl(Vector3(0.32, 2.8, 0.32), Vector3(sx * 1.3, 1.4, 3.6), TORII)
			b.box(Vector3(3.6, 0.3, 0.42), Vector3(0, 2.85, 3.6), INK.lightened(0.05))
			b.box(Vector3(3.0, 0.24, 0.32), Vector3(0, 2.5, 3.6), TORII)
		# ---------------- Abyssal ----------------
		"riftkeep":
			cr = "red"
			b.cyl(Vector3(10.4, 0.9, 10.4), Vector3(0, 0.45, 0), OBSIDIAN, 1.0, Vector3.ZERO, 7)
			b.cyl(Vector3(7.0, 5.5, 7.0), Vector3(0, 3.6, 0), OBSIDIAN_HI, 0.55, Vector3.ZERO, 7)
			b.cyl(Vector3(3.6, 3.5, 3.6), Vector3(0, 7.8, 0), OBSIDIAN, 0.0, Vector3.ZERO, 7)
			for i in 9:
				var a := i * TAU / 9.0
				var h := 3.0 + (i % 3) * 1.4
				b.cyl(Vector3(1.2, h, 1.2), Vector3(cos(a) * 4.6, h * 0.5 + 0.5, sin(a) * 4.6), OBSIDIAN, 0.0, Vector3(sin(a) * 0.25, 0, -cos(a) * 0.25), 5)
			b.torus(Vector3(4.0, 4.0, 1.0), Vector3(0, 3.2, 3.2), OBSIDIAN_HI, 0.75, Vector3(PI / 2, 0, 0), 14)
			b.cyl(Vector3(3.0, 0.1, 3.0), Vector3(0, 3.2, 3.25), Color(1.0, 0.15, 0.3, 0.15), 1.0, Vector3(PI / 2, 0, 0), 14)
			b.box(Vector3(0.25, 4.5, 0.1), Vector3(1.6, 4.0, 2.2), GLOW_RED, Vector3(0, 0, 0.2))
			b.box(Vector3(0.25, 4.0, 0.1), Vector3(-1.5, 4.5, 2.1), GLOW_RED, Vector3(0, 0, -0.25))
			b.crystal(2.6, 0.5, Vector3(0, 9.3, 0))
			for sx in [-1.0, 1.0]:
				b.box(Vector3(0.9, 2.2, 0.08), Vector3(sx * 3.0, 2.8, 3.9), C)
		"bloodpit":
			cr = "red"
			b.cyl(Vector3(5.0, 1.2, 5.0), Vector3(0, 0.6, 0), OBSIDIAN, 1.0, Vector3.ZERO, 7)
			b.cyl(Vector3(3.8, 0.15, 3.8), Vector3(0, 1.22, 0), Color(0.9, 0.1, 0.15, 0.35), 1.0, Vector3.ZERO, 12)
			for i in 7:
				var a := i * TAU / 7.0
				b.cyl(Vector3(0.6, 2.6, 0.6), Vector3(cos(a) * 2.3, 2.0, sin(a) * 2.3), Color(0.85, 0.8, 0.7), 0.0, Vector3(sin(a) * 0.4, 0, -cos(a) * 0.4), 5)
			b.box(Vector3(0.8, 1.6, 0.06), Vector3(0, 2.0, 2.4), C)
		"warpit":
			cr = "red"
			b.box(Vector3(8.0, 0.5, 8.0), Vector3(0, 0.25, 0), OBSIDIAN)
			for i in 4:
				var a := i * PI / 2
				var dir := Vector3(cos(a), 0, sin(a))
				var side := Vector3(-dir.z, 0, dir.x)
				if i != 1:
					b.box(Vector3(8.0, 2.2, 0.8) if i % 2 == 1 else Vector3(0.8, 2.2, 8.0), dir * 3.6 + Vector3(0, 1.4, 0), OBSIDIAN_HI)
				for k in 3:
					b.cyl(Vector3(0.6, 2.2, 0.6), dir * 3.9 + side * (k - 1) * 2.6 + Vector3(0, 3.2, 0), Color(0.85, 0.8, 0.7), 0.0, Vector3.ZERO, 5)
			b.cyl(Vector3(4.0, 0.1, 4.0), Vector3(0, 0.55, 0), Color(0.5, 0.1, 0.1), 1.0, Vector3.ZERO, 10)
			for sx in [-1.0, 1.0]:
				b.cyl(Vector3(0.2, 5.0, 0.2), Vector3(sx * 2.5, 2.5, 4.0), OBSIDIAN)
				b.box(Vector3(1.0, 2.0, 0.06), Vector3(sx * 2.5, 3.8, 4.05), C)
				b.box(Vector3(0.3, 0.3, 0.3), Vector3(sx * 2.5, 5.2, 4.0), GLOW_RED)
		"soulwell":
			cr = "red"
			b.cyl(Vector3(3.0, 0.8, 3.0), Vector3(0, 0.4, 0), OBSIDIAN, 1.0, Vector3.ZERO, 5)
			b.cyl(Vector3(1.4, 3.8, 1.4), Vector3(0, 2.7, 0), OBSIDIAN_HI, 0.3, Vector3.ZERO, 5)
			b.crystal(1.8, 0.4, Vector3(0, 4.4, 0))
			b.crystal(1.0, 0.25, Vector3(0.9, 0.6, 0.3), Vector3(0, 0, -0.5))
			b.crystal(0.8, 0.2, Vector3(-0.8, 0.6, -0.3), Vector3(0, 0, 0.5))
		"blightspire":
			cr = "red"
			b.cyl(Vector3(4.0, 0.8, 4.0), Vector3(0, 0.4, 0), OBSIDIAN, 1.0, Vector3.ZERO, 5)
			b.cyl(Vector3(2.4, 8.0, 2.4), Vector3(0, 4.6, 0), OBSIDIAN_HI, 0.25, Vector3.ZERO, 5)
			for i in 5:
				var a := i * TAU / 5.0
				b.cyl(Vector3(0.5, 3.0, 0.5), Vector3(cos(a) * 1.4, 3.0 + i * 0.8, sin(a) * 1.4), OBSIDIAN, 0.0, Vector3(sin(a) * 0.8, 0, -cos(a) * 0.8), 4)
			b.box(Vector3(0.15, 6.0, 0.1), Vector3(0, 4.5, 1.05), GLOW_RED)
			b.crystal(1.6, 0.5, Vector3(0, 8.5, 0))
			b.box(Vector3(0.7, 1.0, 0.1), Vector3(0, 2.0, 1.4), C)
		"hellforge":
			cr = "ember"
			b.box(Vector3(7.0, 0.6, 7.0), Vector3(0, 0.3, 0), OBSIDIAN)
			b.box(Vector3(5.2, 3.0, 4.6), Vector3(0, 2.1, -0.4), OBSIDIAN_HI)
			b.prism(Vector3(5.6, 1.6, 5.0), Vector3(0, 4.4, -0.4), OBSIDIAN)
			b.cyl(Vector3(1.4, 4.0, 1.4), Vector3(1.6, 5.5, -1.2), OBSIDIAN, 0.7, Vector3.ZERO, 6)
			b.cyl(Vector3(1.0, 0.2, 1.0), Vector3(1.6, 7.55, -1.2), Color(1.0, 0.5, 0.1, 0.2), 1.0, Vector3.ZERO, 6)
			b.box(Vector3(2.4, 1.6, 0.2), Vector3(0, 1.6, 1.9), Color(1.0, 0.45, 0.1, 0.2))
			b.box(Vector3(2.8, 0.3, 0.4), Vector3(0, 2.5, 1.9), OBSIDIAN)
			b.crystal(1.4, 0.4, Vector3(-2.2, 0.6, 2.2))
			b.box(Vector3(0.9, 2.0, 0.06), Vector3(-1.8, 2.4, 1.86), C)
		# ---------------- neutral ----------------
		"cage":
			b.box(Vector3(4.0, 0.4, 4.0), Vector3(0, 0.2, 0), WOOD_DK)
			for i in 6:
				for sz in [-1.0, 1.0]:
					b.cyl(Vector3(0.14, 3.0, 0.14), Vector3(-1.75 + i * 0.7, 1.8, sz * 1.8), STEEL_DK, 1.0, Vector3.ZERO, 5)
					b.cyl(Vector3(0.14, 3.0, 0.14), Vector3(sz * 1.8, 1.8, -1.75 + i * 0.7), STEEL_DK, 1.0, Vector3.ZERO, 5)
			b.box(Vector3(4.2, 0.4, 4.2), Vector3(0, 3.4, 0), WOOD)
			b.prism(Vector3(4.4, 1.0, 4.4), Vector3(0, 4.1, 0), WOOD_DK)
			b.box(Vector3(0.6, 0.6, 0.15), Vector3(0, 2.0, 1.95), Color(0.6, 0.55, 0.3))
			# kneeling captives
			for p in [Vector3(-0.8, 0, -0.5), Vector3(0.7, 0, 0.3), Vector3(-0.2, 0, 0.9)]:
				b.sph(Vector3(0.5, 0.6, 0.45), p + Vector3(0, 0.75, 0), Color(0.6, 0.5, 0.4))
				b.sph(Vector3(0.3, 0.3, 0.3), p + Vector3(0, 1.2, 0), SKIN)
		"unstable":
			cr = "unstable"
			b.cyl(Vector3(2.0, 0.4, 2.0), Vector3(0, 0.2, 0), STONE_DK, 0.8, Vector3.ZERO, 6)
			b.crystal(2.6, 0.45, Vector3(0, 0.2, 0))
			b.crystal(1.6, 0.3, Vector3(0.6, 0.2, 0.2), Vector3(0, 0, -0.5))
			b.crystal(1.4, 0.28, Vector3(-0.5, 0.2, -0.3), Vector3(0.3, 0, 0.5))
			b.crystal(1.1, 0.25, Vector3(0.1, 0.2, 0.7), Vector3(-0.5, 0, 0))
	var m := b.build(toon_mat, crystal_mats[cr])
	_mesh_cache[key] = m
	root.add_child(mi(m))
	return root


# =====================================================================================
#  ENVIRONMENT
# =====================================================================================
static func tree_mesh(kind: String, variant: int) -> ArrayMesh:
	init()
	var key := "tree_%s_%d" % [kind, variant]
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var b := MeshBuilder.new()
	var rnd := RandomNumberGenerator.new()
	rnd.seed = hash(key)
	var cr := "cyan"
	match kind:
		"cherry":
			var pinks := [Color(1.0, 0.72, 0.84), Color(0.98, 0.6, 0.78), Color(1.0, 0.82, 0.9)]
			b.cyl(Vector3(0.55, 3.2, 0.55), Vector3(0, 1.6, 0), Color(0.36, 0.24, 0.22), 0.6, Vector3(0, 0, 0.08))
			b.cyl(Vector3(0.25, 1.8, 0.25), Vector3(0.5, 3.0, 0.1), Color(0.36, 0.24, 0.22), 0.5, Vector3(0, 0, -0.7))
			b.cyl(Vector3(0.25, 1.6, 0.25), Vector3(-0.4, 3.1, -0.2), Color(0.36, 0.24, 0.22), 0.5, Vector3(0.3, 0, 0.6))
			for i in 6:
				var a := rnd.randf() * TAU
				var r := rnd.randf_range(0.4, 1.4)
				var s := rnd.randf_range(1.5, 2.3)
				b.sph(Vector3(s, s * 0.75, s), Vector3(cos(a) * r, 3.8 + rnd.randf_range(-0.3, 0.9), sin(a) * r), pinks[(i + variant) % 3], Vector3.ZERO, 8, 5)
		"maple":
			var reds := [Color(0.95, 0.45, 0.25), Color(0.98, 0.62, 0.25), Color(0.85, 0.3, 0.25)]
			b.cyl(Vector3(0.5, 3.0, 0.5), Vector3(0, 1.5, 0), Color(0.35, 0.25, 0.2), 0.6)
			for i in 5:
				var a := rnd.randf() * TAU
				var r := rnd.randf_range(0.3, 1.1)
				var s := rnd.randf_range(1.4, 2.0)
				b.sph(Vector3(s, s * 0.8, s), Vector3(cos(a) * r, 3.6 + rnd.randf_range(-0.2, 0.8), sin(a) * r), reds[(i + variant) % 3], Vector3.ZERO, 8, 5)
		"pine", "snowpine", "emberpine":
			var g := Color(0.18, 0.42, 0.28) if kind == "pine" else (Color(0.2, 0.36, 0.38) if kind == "snowpine" else Color(0.16, 0.12, 0.12))
			b.cyl(Vector3(0.45, 1.6, 0.45), Vector3(0, 0.8, 0), Color(0.35, 0.24, 0.18), 0.7)
			var h := 1.2
			for i in 4:
				var w := 3.2 - i * 0.65 + variant * 0.15
				b.cyl(Vector3(w, 1.8, w), Vector3(0, h + 0.9, 0), g.lightened(i * 0.04), 0.0, Vector3(0, i * 0.5, 0), 7)
				if kind == "snowpine":
					b.cyl(Vector3(w * 0.6, 0.7, w * 0.6), Vector3(0, h + 1.45, 0), Color(0.95, 0.97, 1.0), 0.0, Vector3(0, i * 0.5, 0), 7)
				elif kind == "emberpine":
					b.cyl(Vector3(w * 1.02, 0.12, w * 1.02), Vector3(0, h + 0.05, 0), Color(1.0, 0.45, 0.1, 0.3), 1.0, Vector3.ZERO, 7)
				h += 1.05
		"deadtree":
			var bk := Color(0.15, 0.12, 0.12)
			b.cyl(Vector3(0.5, 3.4, 0.5), Vector3(0, 1.7, 0), bk, 0.4, Vector3(0, 0, 0.1))
			for i in 4:
				var a := i * TAU / 4.0 + variant
				b.cyl(Vector3(0.18, 1.8, 0.18), Vector3(cos(a) * 0.6, 2.8 + i * 0.25, sin(a) * 0.6), bk, 0.2, Vector3(sin(a) * 0.9, 0, -cos(a) * 0.9))
			b.box(Vector3(0.12, 0.6, 0.06), Vector3(0.1, 1.2, 0.25), Color(1.0, 0.45, 0.1, 0.3))
		"icecrystal":
			cr = "ice"
			b.cyl(Vector3(1.6, 0.4, 1.6), Vector3(0, 0.2, 0), Color(0.55, 0.62, 0.75), 0.8, Vector3.ZERO, 6)
			b.crystal(3.4, 0.5, Vector3(0, 0.2, 0))
			b.crystal(2.0, 0.35, Vector3(0.6, 0.2, 0.3), Vector3(0, 0, -0.4))
			b.crystal(1.6, 0.3, Vector3(-0.5, 0.2, -0.2), Vector3(0.3, 0, 0.5))
	var m := b.build(toon_mat, crystal_mats[cr])
	_mesh_cache[key] = m
	return m


static func prop_mesh(kind: String, variant := 0) -> ArrayMesh:
	init()
	var key := "prop_%s_%d" % [kind, variant]
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var b := MeshBuilder.new()
	var rnd := RandomNumberGenerator.new()
	rnd.seed = hash(key)
	var cr := "cyan"
	var line := true
	match kind:
		"rock":
			for i in 3:
				var s := rnd.randf_range(0.8, 1.8)
				b.sph(Vector3(s * 1.2, s * 0.8, s), Vector3(rnd.randf_range(-0.6, 0.6), s * 0.25, rnd.randf_range(-0.6, 0.6)), STONE.darkened(rnd.randf_range(0.0, 0.25)), Vector3(0, rnd.randf() * 3, 0), 7, 4)
		"gold":
			for i in 4:
				var s := rnd.randf_range(1.2, 2.0)
				b.sph(Vector3(s * 1.2, s * 0.9, s), Vector3(rnd.randf_range(-0.9, 0.9), s * 0.3, rnd.randf_range(-0.9, 0.9)), STONE_DK.darkened(0.1), Vector3(0, rnd.randf() * 3, 0), 7, 4)
			cr = "gold"
			for i in 7:
				var a := rnd.randf() * TAU
				b.crystal(rnd.randf_range(0.5, 1.1), rnd.randf_range(0.15, 0.25), Vector3(cos(a) * 0.9, 0.5 + rnd.randf() * 0.6, sin(a) * 0.9), Vector3(rnd.randf_range(-0.6, 0.6), 0, rnd.randf_range(-0.6, 0.6)))
			b.box(Vector3(1.4, 1.2, 0.3), Vector3(0, 0.6, 1.4), WOOD_DK)
			b.box(Vector3(1.0, 0.9, 0.32), Vector3(0, 0.5, 1.42), Color(0.05, 0.04, 0.05))
		"stone":
			for i in 5:
				var s := Vector3(rnd.randf_range(0.8, 1.4), rnd.randf_range(0.6, 1.4), rnd.randf_range(0.8, 1.4))
				b.box(s, Vector3(rnd.randf_range(-1.0, 1.0), s.y * 0.5, rnd.randf_range(-1.0, 1.0)), Color(0.72, 0.72, 0.74).darkened(rnd.randf_range(0, 0.2)), Vector3(0, rnd.randf() * 3, rnd.randf_range(-0.15, 0.15)))
			b.box(Vector3(1.6, 0.3, 1.0), Vector3(1.2, 0.15, 1.2), Color(0.8, 0.8, 0.82), Vector3(0, 0.5, 0))
		"crystal":
			b.cyl(Vector3(2.2, 0.4, 2.2), Vector3(0, 0.15, 0), STONE_DK, 0.8, Vector3.ZERO, 6)
			b.crystal(2.6, 0.38, Vector3(0, 0.1, 0))
			for i in 4:
				var a := i * TAU / 4.0 + rnd.randf()
				b.crystal(rnd.randf_range(1.0, 1.8), rnd.randf_range(0.2, 0.3), Vector3(cos(a) * 0.6, 0.1, sin(a) * 0.6), Vector3(sin(a) * 0.5, 0, -cos(a) * 0.5))
		"grass":
			line = false
			var g := Color(0.3, 0.6, 0.25)
			for i in 6:
				var a := rnd.randf() * TAU
				b.prism(Vector3(0.12, rnd.randf_range(0.4, 0.8), 0.05), Vector3(cos(a) * 0.25, 0.25, sin(a) * 0.25), g.lightened(rnd.randf() * 0.2), Vector3(rnd.randf_range(-0.3, 0.3), a, rnd.randf_range(-0.3, 0.3)))
		"flowers":
			line = false
			var cols := [Color(1, 0.85, 0.95), Color(1, 0.95, 0.6), Color(0.7, 0.8, 1.0)]
			for i in 5:
				var a := rnd.randf() * TAU
				var p := Vector3(cos(a) * 0.4, 0.25, sin(a) * 0.4)
				b.cyl(Vector3(0.03, 0.4, 0.03), p - Vector3(0, 0.05, 0), Color(0.3, 0.55, 0.25))
				b.sph(Vector3(0.14, 0.08, 0.14), p + Vector3(0, 0.18, 0), cols[(i + variant) % 3])
		"lantern":
			b.cyl(Vector3(0.7, 0.2, 0.7), Vector3(0, 0.1, 0), STONE, 1.0, Vector3.ZERO, 6)
			b.cyl(Vector3(0.3, 1.0, 0.3), Vector3(0, 0.7, 0), STONE, 1.0, Vector3.ZERO, 6)
			b.cyl(Vector3(0.7, 0.15, 0.7), Vector3(0, 1.25, 0), STONE, 1.0, Vector3.ZERO, 6)
			b.box(Vector3(0.45, 0.45, 0.45), Vector3(0, 1.55, 0), Color(0.4, 0.95, 1.0, 0.3))
			b.cyl(Vector3(0.9, 0.4, 0.9), Vector3(0, 1.95, 0), STONE, 0.2, Vector3.ZERO, 6)
		"torii":
			for sx in [-1.0, 1.0]:
				b.cyl(Vector3(0.45, 4.6, 0.45), Vector3(sx * 2.4, 2.3, 0), TORII)
				b.cyl(Vector3(0.6, 0.4, 0.6), Vector3(sx * 2.4, 0.2, 0), INK.lightened(0.1))
			b.box(Vector3(6.6, 0.4, 0.6), Vector3(0, 4.65, 0), INK.lightened(0.05))
			b.box(Vector3(6.0, 0.35, 0.45), Vector3(0, 4.3, 0), TORII)
			b.box(Vector3(5.6, 0.3, 0.35), Vector3(0, 3.6, 0), TORII)
			b.box(Vector3(0.7, 0.8, 0.12), Vector3(0, 4.0, 0.2), GOLD)
		"ruin_pillar":
			var h := rnd.randf_range(2.5, 5.0)
			b.cyl(Vector3(1.4, 0.5, 1.4), Vector3(0, 0.25, 0), STONE_DK, 1.0, Vector3.ZERO, 8)
			b.cyl(Vector3(1.0, h, 1.0), Vector3(0, h * 0.5 + 0.5, 0), Color(0.62, 0.6, 0.66), 1.0, Vector3(0, 0, rnd.randf_range(-0.08, 0.08)), 8)
			b.box(Vector3(1.0, 0.3, 0.06), Vector3(0, h * 0.6, 0.5), Color(0.8, 0.4, 1.0, 0.3))
			b.sph(Vector3(1.2, 0.5, 1.0), Vector3(0, h + 0.4, 0), Color(0.35, 0.5, 0.3))
		"ruin_wall":
			b.box(Vector3(5.0, 2.2, 0.9), Vector3(0, 1.1, 0), Color(0.6, 0.58, 0.62))
			b.box(Vector3(2.2, 1.2, 0.9), Vector3(-1.2, 2.6, 0), Color(0.6, 0.58, 0.62))
			b.box(Vector3(5.2, 0.3, 1.0), Vector3(0, 2.3, 0), Color(0.5, 0.48, 0.52))
			b.sph(Vector3(2.0, 0.6, 1.2), Vector3(1.0, 2.4, 0), Color(0.35, 0.5, 0.3))
		"platform":
			# basalt pillar platform; variant = height in 0.5m steps
			var h := variant * 0.5
			b.cyl(Vector3(3.6, h, 3.6), Vector3(0, h * 0.5, 0), STONE_DK, 0.92, Vector3.ZERO, 7)
			b.cyl(Vector3(3.7, 0.3, 3.7), Vector3(0, h - 0.1, 0), Color(0.4, 0.62, 0.3), 1.0, Vector3.ZERO, 7)
		"chest":
			b.box(Vector3(1.2, 0.7, 0.8), Vector3(0, 0.35, 0), WOOD)
			b.cyl(Vector3(1.2, 0.8, 0.8), Vector3(0, 0.7, 0), WOOD_DK, 1.0, Vector3(0, 0, PI / 2), 8)
			b.box(Vector3(1.25, 0.12, 0.85), Vector3(0, 0.55, 0), GOLD)
			b.box(Vector3(0.2, 0.3, 0.1), Vector3(0, 0.6, -0.42), GOLD)
			b.crystal(0.5, 0.12, Vector3(0, 1.0, 0))
		"wayshrine":
			b.cyl(Vector3(5.0, 0.4, 5.0), Vector3(0, 0.2, 0), STONE_DK, 1.0, Vector3.ZERO, 8)
			b.cyl(Vector3(4.2, 0.3, 4.2), Vector3(0, 0.55, 0), STONE, 1.0, Vector3.ZERO, 8)
			for sx in [-1.0, 1.0]:
				b.cyl(Vector3(0.4, 3.8, 0.4), Vector3(sx * 1.8, 2.3, 0), TORII)
			b.box(Vector3(5.0, 0.35, 0.5), Vector3(0, 4.2, 0), INK.lightened(0.05))
			b.box(Vector3(4.4, 0.3, 0.4), Vector3(0, 3.8, 0), TORII)
			b.cyl(Vector3(1.0, 1.0, 1.0), Vector3(0, 1.2, 0), STONE, 0.8, Vector3.ZERO, 6)
			b.crystal(1.6, 0.35, Vector3(0, 1.7, 0))
			for sz in [-1.0, 1.0]:
				b.cyl(Vector3(0.3, 1.0, 0.3), Vector3(0, 1.0, sz * 1.6), STONE, 1.0, Vector3.ZERO, 6)
				b.box(Vector3(0.4, 0.4, 0.4), Vector3(0, 1.7, sz * 1.6), Color(1.0, 0.8, 0.5, 0.4))
	var m := b.build(toon_mat if line else toon_mat_noline, crystal_mats[cr])
	_mesh_cache[key] = m
	return m
