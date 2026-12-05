class_name Game
extends Node3D
## Root of a running match. Builds the world, runs the simulation loop, owns economy/fog/teams,
## and wires RTS controller, possession controller, AI and HUD together.

signal match_ended(victory: bool)

static var I: Game

var config := {}
var showcase := false
var map: MapGen
var nav: NavGrid
var fog: FogOfWar
var biome: Dictionary
var camera: Camera3D
var rts: RTSController
var possession: Possession
var hud: Hud
var player_teams: Array = [1, 2]
var ais: Array = []
var fx_root: Node3D
var units: Array = []
var buildings: Array = []
var projectiles: Array = []
var zones: Array = []
var merchants: Array = []
var director: MissionDirector = null          # lingering ability effects (Zones)
var resources: Array = []
var res_by_type := {"gold": [], "timber": [], "stone": [], "crystal": []}
var teams := {}
var camps: Array = []
var shrine := {}
var caches: Array = []
var platforms: Array = []
var fx_count := 0
var time := 0.0
var game_over := false
var terrain_mat: ShaderMaterial
var sun: DirectionalLight3D
var env: Environment
var particles: CPUParticles3D
var _hash := {}
const HASH := 6.0
var _fog_t := 0.0
var _win_t := 0.0
var _alert_t := -99.0
var _shake := 0.0
var _hitstop_active := false
var _ring_mats := {}
var _float_count := 0
var tree_mms: Array = []


func _ready() -> void:
	I = self


func start(cfg: Dictionary) -> void:
	I = self
	config = cfg
	showcase = cfg.get("showcase", false)
	ModelFactory.init()
	biome = Defs.BIOMES[cfg.get("biome", "sanctuary")]
	map = MapGen.new()
	map.generate(cfg.get("seed", 1234), biome, cfg.get("density", "normal"), 4 if cfg.get("mode", "1v1") != "1v1" else 2)
	nav = NavGrid.new()
	nav.setup(map)
	fog = FogOfWar.new()
	fog.setup(MapGen.SIZE)
	fx_root = Node3D.new()
	fx_root.name = "FX"
	add_child(fx_root)
	_setup_teams()
	_build_environment()
	_build_terrain()
	_build_world()
	_spawn_bases()
	camera = Camera3D.new()
	camera.fov = 45.0
	camera.far = 600.0
	add_child(camera)
	camera.current = true
	rts = RTSController.new()
	rts.name = "RTS"
	add_child(rts)
	rts.setup(self)
	possession = Possession.new()
	possession.name = "Possession"
	add_child(possession)
	possession.setup(self)
	if showcase:
		fog.reveal_all()
		fog.update([])
		for t in player_teams:
			var ai := AIPlayer.new()
			ai.setup(self, t, teams[t].faction, "warlord")
			ais.append(ai)
			add_res(t, "g", 1500)
			add_res(t, "t", 800)
			add_res(t, "s", 600)
	else:
		for t in player_teams:
			if t == Defs.TEAM_PLAYER or cfg.get("no_ai", []).has(t):
				continue
			var ai := AIPlayer.new()
			ai.setup(self, t, teams[t].faction, cfg.get("difficulty", "knight"))
			ais.append(ai)
		hud = Hud.new()
		hud.name = "HUD"
		add_child(hud)
		hud.setup(self)
		_update_fog()
		notify("%s — %s" % [biome.name, biome.subtitle], Color(1.0, 0.9, 0.6))
		if cfg.has("script"):
			director = MissionDirector.new()
			director.name = "Director"
			add_child(director)
			director.setup(self, cfg.script)
		else:
			notify("Gather, build, and destroy the enemy's buildings. Press F to possess a soldier.", Color(0.8, 0.95, 1.0))
	Audio.music("music_battle" if not showcase else "music_menu")


func _setup_teams() -> void:
	var pf: String = config.get("player_faction", "sun")
	var af: String = config.get("ai_faction", "abyss")
	var mode: String = config.get("mode", "1v1")
	var start_res: Dictionary = {"g": 500.0, "t": 300.0, "s": 200.0, "a": 50.0}
	if config.get("start_res", "standard") == "high":
		start_res = {"g": 2000.0, "t": 1200.0, "s": 800.0, "a": 300.0}
	# slots: team id -> faction / alliance / spawn index
	var slots := [[Defs.TEAM_PLAYER, pf, 1, 0], [Defs.TEAM_AI, af, 2, 1]]
	var extra: Array = config.get("extra_factions", [])
	var f3: String = extra[0] if extra.size() > 0 else _random_faction()
	var f4: String = extra[1] if extra.size() > 1 else _random_faction()
	if mode == "2v2":
		slots.append([Defs.TEAM_P3, f3, 1, 2])
		slots.append([Defs.TEAM_P4, f4, 2, 3])
	elif mode == "ffa":
		slots.append([Defs.TEAM_P3, f3, 3, 2])
		slots.append([Defs.TEAM_P4, f4, 4, 3])
	if config.has("slots"):      # campaign missions supply their own
		slots = config.slots
	player_teams = []
	for sl in slots:
		var t: int = sl[0]
		player_teams.append(t)
		teams[t] = {"faction": sl[1], "ally": sl[2], "spawn": sl[3], "res": start_res.duplicate(),
			"research": {}, "reserved": 0, "blessing": "", "blessing_t": 0.0, "heart": false,
			"hero": null, "hero_revive": -1.0, "eliminated": false,
			"stats": {"trained": 0, "lost": 0, "kills": 0, "gathered": 0}}
	teams[Defs.TEAM_CREEP] = {"faction": "neutral", "res": {}, "research": {}, "ally": 100}
	teams[Defs.TEAM_WILD] = {"faction": "neutral", "res": {}, "research": {}, "ally": 101}


func _random_faction() -> String:
	var opts := []
	for k in Defs.FACTIONS:
		if Defs.FACTIONS[k].get("playable", false):
			opts.append(k)
	return opts[randi() % opts.size()]


## Same side (same team or same alliance).
func allied(a: int, b: int) -> bool:
	if a == b:
		return true
	if not teams.has(a) or not teams.has(b):
		return false
	return teams[a].get("ally", a) == teams[b].get("ally", b)


func hostile(a: int, b: int) -> bool:
	return not allied(a, b)


func is_player_side(t: int) -> bool:
	return allied(t, Defs.TEAM_PLAYER)


func is_ai_team(t: int) -> bool:
	return t in player_teams and t != Defs.TEAM_PLAYER


# ====================================================================== world
func _build_environment() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = biome.sky_top
	sm.sky_horizon_color = biome.sky_horizon
	sm.ground_horizon_color = biome.sky_horizon
	sm.ground_bottom_color = biome.sky_top.darkened(0.5)
	sm.sun_angle_max = 20.0
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = biome.ambient
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.95
	env.tonemap_white = 3.2
	env.glow_enabled = true
	env.glow_intensity = 0.42
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.25
	env.fog_enabled = true
	env.fog_light_color = biome.fog
	env.fog_density = 0.0012
	env.fog_sky_affect = 0.25
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.1
	env.adjustment_contrast = 1.12
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = biome.sun
	sun.light_energy = biome.sun_energy
	sun.rotation_degrees = Vector3(-52, -38, 0)
	sun.shadow_enabled = config.get("shadows", true)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 110.0
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.5
	add_child(sun)


func _build_terrain() -> void:
	var n := MapGen.SIZE + 1
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	verts.resize(n * n)
	norms.resize(n * n)
	for z in n:
		for x in n:
			var h := map.heights[z * n + x]
			verts[z * n + x] = Vector3(x, h, z)
			var hl := map.heights[z * n + maxi(x - 1, 0)]
			var hr := map.heights[z * n + mini(x + 1, n - 1)]
			var hd := map.heights[maxi(z - 1, 0) * n + x]
			var hu := map.heights[mini(z + 1, n - 1) * n + x]
			norms[z * n + x] = Vector3(hl - hr, 2.0, hd - hu).normalized()
	for z in n - 1:
		for x in n - 1:
			var i := z * n + x
			idx.append_array([i, i + 1, i + n, i + 1, i + n + 1, i + n])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	terrain_mat = ShaderMaterial.new()
	terrain_mat.shader = load("res://shaders/terrain.gdshader")
	terrain_mat.set_shader_parameter("splat", ImageTexture.create_from_image(map.splat))
	terrain_mat.set_shader_parameter("fog_tex", fog.texture)
	terrain_mat.set_shader_parameter("map_size", float(MapGen.SIZE))
	terrain_mat.set_shader_parameter("grass_a", biome.grass_a)
	terrain_mat.set_shader_parameter("grass_b", biome.grass_b)
	terrain_mat.set_shader_parameter("dirt_col", biome.dirt)
	terrain_mat.set_shader_parameter("road_col", biome.road)
	terrain_mat.set_shader_parameter("rock_col", biome.rock)
	terrain_mat.set_shader_parameter("accent_col", biome.accent)
	terrain_mat.set_shader_parameter("snow", 1.0 if biome.particles == "snow" else 0.0)
	terrain_mat.set_shader_parameter("lava", 1.0 if biome.particles == "embers" else 0.0)
	terrain_mat.set_shader_parameter("use_fog", not showcase)
	terrain_mat.set_shader_parameter("flowers", biome.get("flowers", 0.0 if biome.particles == "embers" else (0.4 if biome.particles == "snow" else 1.0)))
	mesh.surface_set_material(0, terrain_mat)
	var t := MeshInstance3D.new()
	t.mesh = mesh
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(t)
	# skirt so the horizon isn't empty
	var skirt := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(900, 900)
	skirt.mesh = pm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = biome.grass_a.darkened(0.35)
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	skirt.material_override = sm
	skirt.position = Vector3(96, -1.5, 96)
	add_child(skirt)
	_build_horizon(sm)


## Biome-specific surroundings beyond the playable square: a cloud sea with floating isles
## (sky), a ring of titan bones (titan graveyard), cavern pillars and darkness (deep caverns).
func _build_horizon(skirt_mat: StandardMaterial3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = map.seed_val + 99
	var edge: String = biome.get("edge", "")
	var marks: Array = biome.get("landmarks", [])
	var ring_kind := ""
	if edge == "clouds":
		skirt_mat.albedo_color = Color(0.9, 0.94, 1.0)
		_cliff_underside()
		var clouds := [[], []]
		for i in 90:
			var a := rng.randf() * TAU
			var r := rng.randf_range(110.0, 260.0)
			var p := Vector3(96 + cos(a) * r, rng.randf_range(-16.0, -6.0), 96 + sin(a) * r)
			clouds[i % 2].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(1.2, 2.6)), p))
		for k in 2:
			_mm(ModelFactory.prop_mesh("cloud", k), clouds[k], false)
		ring_kind = "sky_isle"
	elif biome.has("ceiling"):
		skirt_mat.albedo_color = Color(0.03, 0.04, 0.07)
		ring_kind = "cave_pillar"
	elif not marks.is_empty():
		ring_kind = marks[0]
	if ring_kind == "":
		return
	for i in 26:
		var a := i * TAU / 26.0 + rng.randf() * 0.15
		var r := rng.randf_range(118.0, 170.0) if ring_kind != "cave_pillar" else rng.randf_range(104.0, 130.0)
		var m := ModelFactory.mi(ModelFactory.prop_mesh(ring_kind, i % 3), false)
		add_child(m)
		var y := 0.0
		var sc := rng.randf_range(2.0, 3.6)
		if ring_kind == "sky_isle":
			y = rng.randf_range(-4.0, 26.0)
			sc = rng.randf_range(1.0, 2.6)
		elif ring_kind == "cave_pillar":
			y = -2.0
			sc = rng.randf_range(2.6, 4.0)
		m.position = Vector3(96 + cos(a) * r, y, 96 + sin(a) * r)
		m.rotation.y = rng.randf() * TAU
		m.scale = Vector3.ONE * sc


## Rocky underside below the playable plateau so the island visibly floats over the cloud sea.
func _cliff_underside() -> void:
	var b := MeshBuilder.new()
	b.mat = MeshBuilder.M_ROCK
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for i in 64:
		var t := i / 64.0
		var side := i / 16
		var f := fmod(t * 4.0, 1.0)
		var p := Vector2(f * 192.0, 0.0)
		match side:
			1: p = Vector2(192.0, f * 192.0)
			2: p = Vector2(192.0 - f * 192.0, 192.0)
			3: p = Vector2(0.0, 192.0 - f * 192.0)
		var toward := (Vector2(96, 96) - p).normalized()
		for k in 3:
			var depth := 6.0 + k * 9.0
			var q := p + toward * (k * 9.0 + rng.randf() * 3.0)
			var w := 14.0 - k * 2.5
			b.cyl(Vector3(w, depth, w), Vector3(q.x, -depth * 0.5 - k * 6.0, q.y), Color(0.56, 0.52, 0.54).darkened(k * 0.08 + rng.randf() * 0.05), 0.55, Vector3(0, rng.randf() * TAU, 0), 7)
	b.cyl(Vector3(150, 40, 150), Vector3(96, -34, 96), Color(0.42, 0.4, 0.44), 0.2, Vector3.ZERO, 10)
	var m := ModelFactory.mi(b.build(ModelFactory.toon_mat_noline, ModelFactory.crystal_mats["cyan"]), false)
	add_child(m)


func _mm(mesh: Mesh, xforms: Array, shadows := true) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	return mmi


func _build_world() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = map.seed_val + 5
	# --- trees (timber) grouped per mesh variant
	var groups := {}
	for t in map.trees:
		var key := "%s_%d" % [t[1], t[2]]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(t)
	for key in groups.keys():
		var list: Array = groups[key]
		var xf := []
		for t in list:
			var p: Vector2 = t[0]
			xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * t[3]), Vector3(p.x, map.height_at(p.x, p.y) - 0.1, p.y)))
		var mmi := _mm(ModelFactory.tree_mesh(list[0][1], list[0][2]), xf)
		tree_mms.append(mmi)
		for i in list.size():
			var r := ResNode.new()
			r.type = "timber" if list[i][1] != "icecrystal" else "timber"
			r.pos = list[i][0]
			r.y = map.height_at(r.pos.x, r.pos.y)
			r.amount = 60.0
			r.radius = 0.9
			r.mm = mmi.multimesh
			r.mm_index = i
			_add_res(r)
			nav.block_circle(r.pos, 0.95)
	# --- gold, stone, crystals
	for p in map.gold:
		_res_node("gold", p, 12000.0, 2.2, ModelFactory.prop_mesh("gold", 0))
	for p in map.stone:
		_res_node("stone", p, 3000.0, 2.0, ModelFactory.prop_mesh("stone", 0))
	for p in map.crystals:
		_res_node("crystal", p, 99999.0, 1.3, ModelFactory.prop_mesh("crystal", 0))
	# --- rocks
	for r in map.rocks:
		var m := ModelFactory.mi(ModelFactory.prop_mesh("rock", randi() % 3))
		add_child(m)
		var p: Vector2 = r[0]
		m.position = Vector3(p.x, map.height_at(p.x, p.y) - 0.2, p.y)
		m.scale = Vector3.ONE * r[1]
		m.rotation.y = rng.randf() * TAU
		nav.block_circle(p, 1.6 * r[1])
	# --- decor props
	for d in map.decor:
		var m := ModelFactory.mi(ModelFactory.prop_mesh(d.kind, 0))
		add_child(m)
		var p: Vector2 = d.pos
		m.position = Vector3(p.x, map.height_at(p.x, p.y), p.y)
		m.rotation.y = d.rot
		if d.kind in ["torii", "sky_arch", "rib_gate", "stalag_gate"]:
			for sx in [-1.0, 1.0]:
				var off = Vector2(cos(d.rot), -sin(d.rot)) * 2.4 * sx
				nav.block_circle(p + off, 0.5)
		else:
			nav.block_circle(p, 0.5)
	for d in map.ruins:
		var m := ModelFactory.mi(ModelFactory.prop_mesh(d.kind, randi() % 3))
		add_child(m)
		var p: Vector2 = d.pos
		m.position = Vector3(p.x, map.height_at(p.x, p.y), p.y)
		m.rotation.y = d.rot
		nav.block_circle(p, 1.2 if d.kind == "ruin_pillar" else 2.0)
	# --- grass, flowers, ferns & bushes (grass/flowers/ferns: no outline, no shadows)
	var gx := [[], [], []]
	var fx := [[], []]
	var ferns := []
	var bushes := [[], []]
	var tries := 0 if biome.particles == "embers" else (3500 if biome.has("ceiling") else 9000)
	for i in tries:
		var p := Vector2(rng.randf_range(4, 188), rng.randf_range(4, 188))
		if nav.is_blocked(p) or map.slope_at(int(p.x), int(p.y)) > 0.35:
			continue
		var sp := map.splat.get_pixel(int(p.x / MapGen.SIZE * map.splat.get_width()), int(p.y / MapGen.SIZE * map.splat.get_height()))
		if sp.r > 0.45:
			continue
		# denser along road verges and dirt edges, sparser in open fields
		var verge := clampf(sp.r * 2.6 + sp.g * 1.2, 0.0, 1.0)
		if rng.randf() > 0.35 + verge * 0.65:
			continue
		var y := map.height_at(p.x, p.y)
		var x := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.5)), Vector3(p.x, y, p.y))
		var r := rng.randf()
		if r < 0.16:
			fx[i % 2].append(x)
		elif r < 0.22:
			ferns.append(x)
		elif r < 0.27 and not nav.is_blocked(p + Vector2(1, 1)):
			bushes[i % 2].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.4)), Vector3(p.x, y - 0.05, p.y)))
		else:
			gx[i % 3].append(x)
	if tries > 0:
		for k in 3:
			_mm(ModelFactory.prop_mesh("grass", k), gx[k], false)
		for k in 2:
			_mm(ModelFactory.prop_mesh("flowers", k), fx[k], false)
			_mm(ModelFactory.prop_mesh("bush", k), bushes[k], true)
		_mm(ModelFactory.prop_mesh("fern", 0), ferns, false)
	# --- ambient particles
	particles = CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.22, 0.16)
	particles.mesh = q
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	match biome.particles:
		"petals": pmat.albedo_color = Color(1.0, 0.75, 0.88, 0.9)
		"snow": pmat.albedo_color = Color(1, 1, 1, 0.9)
		"embers":
			pmat.albedo_color = Color(1.0, 0.55, 0.2, 1.0)
			pmat.emission_enabled = true
			pmat.emission = Color(1.0, 0.4, 0.1)
		"motes":
			pmat.albedo_color = Color(1.0, 1.0, 1.0, 0.55)
			q.size = Vector2(0.9, 0.06)
		"ash":
			pmat.albedo_color = Color(0.78, 0.74, 0.7, 0.8)
		"spores":
			pmat.albedo_color = Color(0.5, 1.0, 0.9, 1.0)
			pmat.emission_enabled = true
			pmat.emission = Color(0.3, 1.0, 0.85)
			q.size = Vector2(0.14, 0.14)
	particles.material_override = pmat
	particles.amount = 260
	particles.lifetime = 9.0
	particles.preprocess = 9.0
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = Vector3(45, 1, 45)
	var rising: bool = biome.particles in ["embers", "spores"]
	particles.direction = Vector3(0.6, -1, 0.3) if not rising else Vector3(0.2, 1, 0.1)
	if biome.particles == "motes":
		particles.direction = Vector3(1, -0.05, 0.4)
	particles.spread = 25.0
	particles.gravity = Vector3(0.4, -0.6, 0.2) if not rising else Vector3(0, 0.6 if biome.particles == "embers" else 0.15, 0)
	if biome.particles == "motes":
		particles.gravity = Vector3(1.5, 0, 0.6)
	elif biome.particles == "ash":
		particles.gravity = Vector3(0.2, -0.3, 0.1)
	particles.initial_velocity_min = 1.0
	particles.initial_velocity_max = 2.5
	if biome.particles == "motes":
		particles.initial_velocity_min = 6.0
		particles.initial_velocity_max = 10.0
	particles.angular_velocity_min = -180
	particles.angular_velocity_max = 180
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.local_coords = false
	add_child(particles)
	# --- world encounters
	_build_encounters()


func _res_node(type: String, p: Vector2, amount: float, rad: float, mesh: Mesh) -> void:
	var r := ResNode.new()
	r.type = type
	r.pos = p
	r.y = map.height_at(p.x, p.y)
	r.amount = amount
	r.radius = rad
	var m := ModelFactory.mi(mesh)
	add_child(m)
	m.position = r.pos3() - Vector3(0, 0.15, 0)
	m.rotation.y = randf() * TAU
	r.node = m
	_add_res(r)
	nav.block_circle(p, rad - 0.2)


func _add_res(r: ResNode) -> void:
	resources.append(r)
	res_by_type[r.type].append(r)


func _build_encounters() -> void:
	# creep camps
	var cid := 0
	for c in map.camps:
		var camp := {"pos": c.pos, "units": [], "id": cid}
		var k := 0
		for id in c.units:
			var a = k * TAU / c.units.size()
			var p: Vector2 = nav.nearest_free(c.pos + Vector2(cos(a), sin(a)) * 2.0, 6)
			var u := spawn_unit(id, Defs.TEAM_CREEP, p)
			u.leash = 18.0
			u.home = p
			u.camp_id = cid
			camp.units.append(u)
			k += 1
		camps.append(camp)
		cid += 1
	# side-boss
	var boss := spawn_unit("guardian", Defs.TEAM_CREEP, map.boss_pos)
	boss.leash = 20.0
	boss.camp_id = cid
	camps.append({"pos": map.boss_pos, "units": [boss], "id": cid, "boss": true})
	# captive cage
	var cage := place_building("cage", Defs.TEAM_CREEP, map.cage_pos, true)
	cage.rotation.y = PI * 0.25
	# wandering merchants, mirrored so both sides are equally far
	for mp in [Vector2(70, 70), Vector2(122, 122)]:
		var mb := place_building("merchant", Defs.TEAM_CREEP, nav.nearest_free(mp, 12), true)
		mb.rotation.y = PI * 0.25
		merchants.append(mb)
	# unstable crystals
	for p in map.unstable:
		place_building("unstable", Defs.TEAM_CREEP, p, true)
	# wayshrine
	var sm := ModelFactory.mi(ModelFactory.prop_mesh("wayshrine", 0))
	add_child(sm)
	sm.position = Vector3(map.shrine_pos.x, map.height_at(map.shrine_pos.x, map.shrine_pos.y), map.shrine_pos.y)
	sm.rotation.y = PI * 0.25
	shrine = {"pos": map.shrine_pos, "node": sm, "cd": 0.0, "team": 0, "t": 0.0}
	for sx in [-1.0, 1.0]:
		nav.block_circle(map.shrine_pos + Vector2(cos(PI * 0.25), -sin(PI * 0.25)) * 1.8 * sx, 0.5)
	# treasure caches on jump-only platforms
	for c in map.caches:
		for pl in c.platforms:
			var pp: Vector2 = pl[0]
			var hsteps: int = pl[1]
			var base_h := map.height_at(pp.x, pp.y)
			var m := ModelFactory.mi(ModelFactory.prop_mesh("platform", hsteps))
			add_child(m)
			m.position = Vector3(pp.x, base_h - 0.05, pp.y)
			platforms.append({"pos": pp, "r": 1.75, "top": base_h + hsteps * 0.5 - 0.1})
			nav.block_circle(pp, 1.9, 3)
		var cp: Vector2 = c.pos
		var top: float = platforms[platforms.size() - 2].top
		var chest := ModelFactory.mi(ModelFactory.prop_mesh("chest", 0))
		add_child(chest)
		chest.position = Vector3(cp.x, top, cp.y)
		caches.append({"pos": cp, "y": top, "node": chest, "taken": false})
	# wildlife
	for w in map.wildlife:
		for i in w.count:
			var p: Vector2 = nav.nearest_free(w.pos + Vector2(randf_range(-3, 3), randf_range(-3, 3)), 6)
			var u := spawn_unit(w.id, Defs.TEAM_WILD, p)
			u.home = w.pos


func _spawn_bases() -> void:
	for t in player_teams:
		if config.get("no_base", []).has(t):
			continue
		var f: Dictionary = Defs.FACTIONS[teams[t].faction]
		var sp: Vector2 = map.spawns[teams[t].spawn]
		place_building(f.hq, t, sp, true)
		var toward_center := (Vector2(96, 96) - sp).normalized()
		for i in 5:
			var p := nav.nearest_free(sp + toward_center.rotated(PI) * 8.0 + Vector2(i - 2, 0) * 1.4, 8)
			var w := spawn_unit(f.worker, t, p)
			var r := find_resource(sp, "gold", 40.0, w)
			if r:
				w.issue({"type": "gather", "target": r})
		var hero := spawn_unit(f.hero, t, nav.nearest_free(sp + toward_center * 9.0, 8))
		teams[t].hero = hero
		var k := 0
		for id in f.start_army:
			spawn_unit(id, t, nav.nearest_free(sp + toward_center * 11.0 + toward_center.orthogonal() * (k - 1) * 1.8, 8))
			k += 1


# ====================================================================== spawning
func spawn_unit(id: String, t: int, p: Vector2) -> Unit:
	var u := Unit.new()
	add_child(u)
	u.setup(self, id, t, p)
	units.append(u)
	if teams.has(t) and teams[t].has("stats") and Defs.unit(id).get("role", "") != "hero":
		teams[t].stats.trained += 1
	return u


func place_building(id: String, t: int, p: Vector2, done := false) -> Building:
	var b := Building.new()
	add_child(b)
	b.setup(self, id, t, p, done)
	buildings.append(b)
	if not done:
		spend(t, Defs.building(id).get("cost", {}))
		Audio.play("build", b.position, -4.0)
	return b


func remove_building(b: Building) -> void:
	buildings.erase(b)


func ring_material(t: int) -> Material:
	if _ring_mats.has(t):
		return _ring_mats[t]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ring.gdshader")
	m.set_shader_parameter("tex", load("res://assets/ui/ring.png"))
	var c := Color(0.4, 1.0, 0.5) if t == Defs.TEAM_PLAYER else (Color(0.4, 0.8, 1.0) if is_player_side(t) else (Color(1.0, 0.3, 0.3) if t != Defs.TEAM_WILD else Color(1.0, 0.95, 0.5)))
	m.set_shader_parameter("color", c)
	_ring_mats[t] = m
	return m


# ====================================================================== main loop
func _process(delta: float) -> void:
	if delta > 0.1:
		delta = 0.1
	time += delta
	_rebuild_hash()
	for u in units.duplicate():
		if is_instance_valid(u):
			u.update(delta)
		else:
			units.erase(u)
	for b in buildings.duplicate():
		if is_instance_valid(b):
			b.update(delta)
		else:
			buildings.erase(b)
	var i := 0
	while i < projectiles.size():
		var p: Projectile = projectiles[i]
		if not is_instance_valid(p) or not p.update(delta):
			if is_instance_valid(p):
				p.queue_free()
			projectiles.remove_at(i)
		else:
			i += 1
	Zones.update(self, delta)
	_update_binding(delta)
	for ai in ais:
		ai.update(delta)
	_update_encounters(delta)
	_update_teams(delta)
	_fog_t -= delta
	if _fog_t <= 0.0 and not showcase:
		_fog_t = 0.2
		_update_fog()
	if particles and camera:
		var fp := rts.focus if not possession.active else possession.unit_pos()
		particles.position = Vector3(fp.x, 18.0 if not (biome.particles in ["embers", "spores"]) else 0.0, fp.z)
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 2.5)
	_win_t -= delta
	if _win_t <= 0.0 and not showcase:
		_win_t = 1.0
		_check_victory()


func _rebuild_hash() -> void:
	_hash.clear()
	for u in units:
		if not is_instance_valid(u) or not u.alive:
			continue
		var k := int(u.position.x / HASH) + int(u.position.z / HASH) * 1000
		if _hash.has(k):
			_hash[k].append(u)
		else:
			_hash[k] = [u]


func query_units(p: Vector2, r: float) -> Array:
	var out := []
	var x0 := int((p.x - r) / HASH)
	var x1 := int((p.x + r) / HASH)
	var z0 := int((p.y - r) / HASH)
	var z1 := int((p.y + r) / HASH)
	var r2 := r * r
	for z in range(z0, z1 + 1):
		for x in range(x0, x1 + 1):
			var k := x + z * 1000
			if _hash.has(k):
				for u in _hash[k]:
					if u.alive and Vector2(u.position.x - p.x, u.position.z - p.y).length_squared() <= r2:
						out.append(u)
	return out


func query_entities(p: Vector2, r: float) -> Array:
	var out := query_units(p, r)
	for b in buildings:
		if b.alive and b.p2().distance_to(p) <= r + b.radius:
			out.append(b)
	return out


func find_enemy(e: Entity, r: float) -> Entity:
	var best: Entity = null
	var bd := INF
	var p := e.p2()
	for u in query_units(p, r):
		if u.team == Defs.TEAM_WILD or not u.alive or allied(u.team, e.team):
			continue
		if e.team == Defs.TEAM_CREEP and u.team == Defs.TEAM_CREEP:
			continue
		if e.team != Defs.TEAM_CREEP and u.team == Defs.TEAM_CREEP and u.returning:
			continue
		# creeps don't get auto-pulled by passers-by from far away
		if u.team == Defs.TEAM_CREEP and e.team != Defs.TEAM_CREEP and u.p2().distance_to(p) > 7.0 and not (e is Unit and (e as Unit).order.get("type", "") == "attack_move"):
			continue
		var d := p.distance_to(u.p2())
		if d < bd:
			bd = d
			best = u
	if best == null:
		for b in buildings:
			if not b.alive or allied(b.team, e.team) or b.def.get("object", false):
				continue
			if b.team == Defs.TEAM_CREEP and e.team == Defs.TEAM_CREEP:
				continue
			if b.team == Defs.TEAM_CREEP and not (e is Unit and (e as Unit).order.get("type", "") == "attack_move"):
				continue
			var d = p.distance_to(b.p2()) - b.radius
			if d < r and d < bd:
				bd = d
				best = b
	return best


func nearest_enemy_in_cone(u: Unit, aim: Vector2, r: float, min_dot: float) -> Entity:
	var best: Entity = null
	var bd := INF
	for e in query_entities(u.p2(), r):
		if allied(e.team, u.team) or e.team == Defs.TEAM_WILD or not e.alive or e.def.get("object", false):
			continue
		var rel: Vector2 = e.p2() - u.p2()
		if rel.normalized().dot(aim) < min_dot:
			continue
		if rel.length() < bd:
			bd = rel.length()
			best = e
	return best


func count_enemies_near(u: Entity, r: float) -> int:
	var c := 0
	for e in query_units(u.p2(), r):
		if hostile(e.team, u.team) and e.team != Defs.TEAM_WILD:
			c += 1
	return c


func battle_near(p: Vector2, r: float) -> bool:
	for u in query_units(p, r):
		if u.team != Defs.TEAM_WILD and (u.swing_t >= 0.0 or u.team != Defs.TEAM_CREEP):
			return true
	return false


func danger_point(p: Vector2) -> Vector2:
	var sum := Vector2.ZERO
	var n := 0
	for u in query_units(p, 12.0):
		if u.team != Defs.TEAM_WILD:
			sum += u.p2()
			n += 1
	return sum / n if n > 0 else p


func alert_camp(src: Unit, attacker: Entity) -> void:
	if src.camp_id < 0 or src.camp_id >= camps.size():
		return
	for u in camps[src.camp_id].units:
		if is_instance_valid(u) and u.alive and u.target == null and not u.returning and attacker and is_instance_valid(attacker):
			u.target = attacker


func is_on_screen(p: Vector3) -> bool:
	return camera != null and camera.is_position_in_frustum(p + Vector3(0, 1, 0))


func ground_height(p: Vector2) -> float:
	return map.height_at(p.x, p.y)


## Terrain height including jumpable platforms whose top is below `cur_y + step`.
func ground_height_ext(p: Vector2, cur_y: float, step := 0.45) -> float:
	var h := map.height_at(p.x, p.y)
	for pl in platforms:
		if p.distance_to(pl.pos) <= pl.r and pl.top <= cur_y + step:
			h = maxf(h, pl.top)
	return h


func platform_wall(p: Vector2, cur_y: float) -> bool:
	for pl in platforms:
		if p.distance_to(pl.pos) <= pl.r and pl.top > cur_y + 0.45:
			return true
	return false


# ====================================================================== economy
func faction_of(t: int) -> String:
	return teams[t].faction if teams.has(t) else "neutral"


func res(t: int, k: String) -> float:
	return teams[t].res.get(k, 0.0)


func add_res(t: int, k: String, v: float) -> void:
	if teams.has(t) and teams[t].has("res"):
		teams[t].res[k] = teams[t].res.get(k, 0.0) + v


func can_afford(t: int, cost: Dictionary) -> bool:
	for k in cost:
		if res(t, k) < cost[k]:
			return false
	return true


func spend(t: int, cost: Dictionary) -> void:
	for k in cost:
		add_res(t, k, -cost[k])


func refund(t: int, cost: Dictionary) -> void:
	for k in cost:
		add_res(t, k, cost[k])


func income_mult(t: int) -> float:
	if is_ai_team(t) and not showcase:
		return Defs.DIFFICULTY[config.get("difficulty", "knight")].income * (1.0 if hostile(t, Defs.TEAM_PLAYER) else 0.9)
	return 1.0


func deposit(t: int, type: String, amount: float, p: Vector3) -> void:
	var k: String = {"gold": "g", "timber": "t", "stone": "s"}.get(type, "g")
	var v := amount * income_mult(t)
	add_res(t, k, v)
	if teams[t].has("stats"):
		teams[t].stats.gathered += int(v)
	if t == Defs.TEAM_PLAYER and is_on_screen(p):
		var c: Color = {"g": Color(1.0, 0.85, 0.3), "t": Color(0.75, 0.55, 0.35), "s": Color(0.8, 0.8, 0.85)}[k]
		float_text(p + Vector3(0, 2.4, 0), "+%d" % int(v), c)


func supply_cap(t: int) -> int:
	var c := 0
	for b in buildings:
		if b.team == t and b.alive and b.complete:
			c += int(b.def.get("supply", 0))
	return mini(c, 150)


func supply_used(t: int) -> int:
	var s: int = teams[t].get("reserved", 0)
	for u in units:
		if u.alive and u.team == t and not u.is_summon:
			s += int(u.def.get("supply", 0))
	return s


func reserve_supply(t: int, n: int) -> void:
	teams[t].reserved = teams[t].get("reserved", 0) + n


func find_resource(p: Vector2, type: String, r: float, _who: Unit) -> ResNode:
	var best: ResNode = null
	var bd := INF
	var cap := {"gold": 6, "timber": 1, "stone": 4}.get(type, 3)
	for n in res_by_type.get(type, []):
		if not n.alive:
			continue
		var d := p.distance_to(n.pos)
		if d > r:
			continue
		d += n.workers * (6.0 if n.workers >= cap else 1.5)
		if d < bd:
			bd = d
			best = n
	return best


func find_dropoff(u: Unit) -> Building:
	var best: Building = null
	var bd := INF
	for b in buildings:
		if b.team == u.team and b.alive and b.complete and b.def.get("dropoff", false):
			var d := u.p2().distance_to(b.p2())
			if d < bd:
				bd = d
				best = b
	return best


func crystals_near(p: Vector2, r: float) -> int:
	var c := 0
	for n in res_by_type.crystal:
		if n.pos.distance_to(p) <= r:
			c += 1
	return c


func on_resource_depleted(r: ResNode) -> void:
	nav.clear_circle(r.pos, r.radius)


func has_research(t: int, id: String) -> bool:
	return teams[t].research.get(id, false)


func research_queued(t: int, id: String) -> bool:
	for b in buildings:
		if b.team == t:
			for q in b.queue:
				if q.kind == "research" and q.id == id:
					return true
	return false


## True when a research can no longer be started (done, queued, or excluded by a sibling rune).
func research_blocked(t: int, id: String) -> bool:
	if has_research(t, id) or research_queued(t, id):
		return true
	for x in Defs.RESEARCH[id].get("excludes", []):
		if has_research(t, x) or research_queued(t, x):
			return true
	return false


func complete_research(t: int, id: String) -> void:
	teams[t].research[id] = true
	if t == Defs.TEAM_PLAYER:
		notify("Research complete: %s" % Defs.RESEARCH[id].name, Color(0.6, 1.0, 1.0))
		Audio.play("complete")


func team_damage_bonus(t: int, role: String) -> float:
	if not teams.has(t):
		return 0.0
	var b := 0.0
	if teams[t].research.get("steel", false) and (role == "melee" or role == "hero"):
		b += 3.0
	return b


func team_damage_mult(t: int) -> float:
	if not teams.has(t) or not teams[t].has("heart"):
		return 1.0
	var m := 1.0
	if teams[t].heart:
		m *= 1.15
	if teams[t].blessing == "dawn" and teams[t].blessing_t > 0:
		m *= 1.1
	return m


func team_armor_bonus(t: int) -> float:
	if not teams.has(t):
		return 0.0
	var a := 2.0 if teams[t].research.get("plate", false) else 0.0
	if teams[t].research.get("rune_ward", false):
		a += 3.0
	if teams[t].get("blessing", "") == "ward" and teams[t].get("blessing_t", 0.0) > 0:
		a += 3.0
	return a


func team_attack_speed(t: int) -> float:
	return 1.2 if teams.has(t) and teams[t].research.get("rune_fury", false) else 1.0


func team_burn(t: int) -> float:
	return 12.0 if teams.has(t) and teams[t].research.get("rune_ember", false) else 0.0


func team_speed_mult(t: int) -> float:
	if teams.has(t) and teams[t].get("blessing", "") == "petal" and teams[t].get("blessing_t", 0.0) > 0:
		return 1.2
	return 1.0


func build_speed_mult(t: int) -> float:
	if is_ai_team(t) and not showcase and config.get("difficulty", "knight") == "warlord":
		return 1.15
	return 1.0


func presence_mult(u: Unit) -> float:
	var m := 1.0
	if u.role == "ranged" or u.role == "caster":
		if teams.has(u.team) and teams[u.team].research.get("ley_focus", false):
			m *= 1.25
	if possession and possession.active and possession.unit and possession.unit.team == u.team:
		if u == possession.unit:
			m *= 1.2
		elif u.p2().distance_to(possession.unit.p2()) < 12.0:
			m *= 1.2
	return m


## Binding: a hero who stands calmly beside a wild ley-beast for a few seconds sings its echo back
## to it, and the beast joins the hero's side (Ley-Stags, Stone-Shell Tortoises, Crystal Wyverns).
var _bind_t := 0.0
func _update_binding(delta: float) -> void:
	_bind_t -= delta
	if _bind_t > 0.0:
		return
	_bind_t = 0.25
	for t in player_teams:
		var h = teams[t].get("hero")
		if h == null or not is_instance_valid(h) or not h.alive or h.atk_timer > h.atk_cd * 0.5:
			continue
		for w in query_units(h.p2(), 4.5):
			if not w.alive or w.team != Defs.TEAM_WILD or not w.def.get("tameable", false):
				continue
			var b: float = w.get_meta("bind", 0.0) + 0.25
			w.set_meta("bind", b)
			if int(b * 4) % 4 == 0:
				Vfx.sparks(w.position + Vector3(0, 1.4 * w.scale.y, 0), Color(0.6, 1.0, 1.0), 4)
			if b >= 4.0:
				var nu := convert_unit(w, t)
				if t == Defs.TEAM_PLAYER:
					notify("%s sings its echo back — the %s is bound to you!" % [h.display_name(), nu.def.name], Color(0.6, 1.0, 1.0))
					Audio.play("bless", nu.position)
				if director:
					director.on_bound(nu)
			break


## Re-create a unit on another team (keeps health fraction, campaign tag and facing).
func convert_unit(u: Unit, t: int) -> Unit:
	var hp_frac := u.hp / maxf(u.max_hp, 1.0)
	var nu := spawn_unit(u.def_id, t, u.p2())
	nu.rotation = u.rotation
	nu.hp = nu.max_hp * hp_frac
	if u.has_meta("tag"):
		nu.set_meta("tag", u.get_meta("tag"))
	Vfx.pillar(nu.position, Color(0.7, 0.9, 1.0), 0.6, 1.0, 6.0)
	units.erase(u)
	if rts:
		rts.on_unit_removed(u)
	u.queue_free()
	return nu


func _update_teams(delta: float) -> void:
	for t in player_teams:
		var td: Dictionary = teams[t]
		if td.blessing_t > 0.0:
			td.blessing_t -= delta
			if td.blessing_t <= 0.0:
				td.blessing = ""
				if t == Defs.TEAM_PLAYER:
					notify("The wayshrine's blessing fades.", Color(0.8, 0.8, 0.9))
		# blessing regen
		if td.blessing == "surge":
			for u in units:
				if u.team == t and u.alive:
					u.heal(6.0 * delta)
		# hero revival
		if td.hero_revive > 0.0:
			td.hero_revive -= delta
			if td.hero_revive <= 0.0:
				td.hero_revive = -1.0
				var hq := hq_of(t)
				if hq:
					var old = td.get("hero_snapshot", null)
					var h := spawn_unit(Defs.FACTIONS[td.faction].hero, t, nav.nearest_free(hq.p2() + Vector2(0, hq.radius + 2), 8))
					if old is Dictionary:
						h.level = old.level
						h.max_hp = old.max_hp
						h.hp = h.max_hp
						h.dmg = old.dmg
						h.armor = old.armor
						h.max_mana = old.max_mana
						h.xp = old.xp
						h.inventory = old.inventory.duplicate()
						h.bonus_dmg = old.bonus_dmg
					td.hero = h
					Vfx.pillar(h.position, Color(1, 0.9, 0.5), 1.2)
					if t == Defs.TEAM_PLAYER:
						notify("%s has returned to the field!" % h.display_name(), Color(1.0, 0.85, 0.4))


func nearest_enemy_hq(t: int, from: Vector2) -> Building:
	var best: Building = null
	var bd := INF
	for o in player_teams:
		if not hostile(o, t) or teams[o].eliminated:
			continue
		var h := hq_of(o)
		if h and h.p2().distance_to(from) < bd:
			bd = h.p2().distance_to(from)
			best = h
	return best


func hq_of(t: int) -> Building:
	for b in buildings:
		if b.team == t and b.alive and b.def.get("hq", false):
			return b
	for b in buildings:
		if b.team == t and b.alive:
			return b
	return null


## The merchant within reach of `u`, or null.
func merchant_near(u: Unit, r := 9.0) -> Building:
	for b in merchants:
		if is_instance_valid(b) and b.alive and b.p2().distance_to(u.p2()) < r:
			return b
	return null


func buy_item(u: Unit, id: String) -> bool:
	var cost: Dictionary = Defs.ITEMS[id].get("cost", {})
	if not can_afford(u.team, cost) or u.inventory.size() >= 6:
		return false
	spend(u.team, cost)
	u.add_item(id)
	Audio.play("coins", u.position)
	Vfx.ring(u.position, 2.5, Color(1.0, 0.85, 0.4))
	return true


func units_of(t: int) -> Array:
	var out := []
	for u in units:
		if u.team == t and u.alive:
			out.append(u)
	return out


func find_build_spot(t: int, id: String, near: Vector2) -> Vector2:
	var d := Defs.building(id)
	var centers: Array = [near]
	var rmin := 9.0
	var rmax := 34.0
	if d.get("near_crystal", false):
		centers = []
		for n in res_by_type.crystal:
			if n.pos.distance_to(near) < 45.0:
				centers.append(n.pos)
		centers.sort_custom(func(a, b): return a.distance_to(near) < b.distance_to(near))
		rmin = 3.0
		rmax = 10.0
	var toward := (Vector2(96, 96) - near).normalized()
	for margin in [true, false]:
		for c in centers:
			var r := rmin
			while r <= rmax:
				var steps := int(TAU * r / 2.5)
				var off := randf() * TAU
				for i in steps:
					var ang := off + i * TAU / steps
					var p: Vector2 = (c + Vector2(cos(ang), sin(ang)) * r).snapped(Vector2.ONE)
					# towers prefer the side facing the map centre
					if id in ["spire", "blightspire"] and (p - near).normalized().dot(toward) < 0.3:
						continue
					if valid_placement(t, id, p, margin):
						return p
				r += 2.0
	return Vector2.INF


func _nearest_crystal(p: Vector2) -> Vector2:
	var best := Vector2.INF
	for n in res_by_type.crystal:
		if n.pos.distance_to(p) < best.distance_to(p):
			best = n.pos
	return best


func valid_placement(t: int, id: String, p: Vector2, ai_margin := false) -> bool:
	var d := Defs.building(id)
	var half: float = d.size * 0.5
	if not nav.is_area_free(p, half + (1.0 if ai_margin else 0.0)):
		return false
	if t == Defs.TEAM_PLAYER and not fog.is_explored(p):
		return false
	if d.get("near_crystal", false) and crystals_near(p, 12.0) == 0:
		return false
	# keep gold mines & dropoffs reachable
	for n in res_by_type.gold:
		if n.pos.distance_to(p) < half + 4.0:
			return false
	if map.slope_at(int(p.x), int(p.y)) > 0.4:
		return false
	return true


func enemy_near_base(t: int, r: float) -> Unit:
	for b in buildings:
		if b.team != t or not b.alive:
			continue
		for u in query_units(b.p2(), r * 0.6):
			if hostile(u.team, t) and u.team != Defs.TEAM_WILD and u.team != Defs.TEAM_CREEP:
				return u
	return null


func nearest_enemy_building(t: int, p: Vector2) -> Building:
	var best: Building = null
	var bd := INF
	for b in buildings:
		if b.alive and hostile(b.team, t) and b.team != Defs.TEAM_CREEP and b.team in player_teams:
			var d := p.distance_to(b.p2())
			if d < bd:
				bd = d
				best = b
	return best


func nearest_creep_camp(p: Vector2) -> Vector2:
	var best := Vector2.INF
	for c in camps:
		if c.get("boss", false):
			continue
		var alive_any := false
		for u in c.units:
			if is_instance_valid(u) and u.alive:
				alive_any = true
		if alive_any and c.pos.distance_to(p) < best.distance_to(p):
			best = c.pos
	return best


# ====================================================================== events
func on_unit_died(u: Unit, killer: Entity) -> void:
	if u.is_summon:
		u.death_t = 6.5   # illusions dissolve quickly
		if rts:
			rts.on_unit_removed(u)
		return
	if teams.has(u.team) and teams[u.team].has("stats"):
		teams[u.team].stats.lost += 1
	if killer and teams.has(killer.team) and teams[killer.team].has("stats"):
		teams[killer.team].stats.kills += 1
	# xp & bounty
	var xpv: int = u.def.get("xp", 25 * maxi(1, u.def.get("supply", 1)))
	if u.is_hero:
		xpv = 150 + u.level * 50
	for h in query_units(u.p2(), 25.0):
		if h.is_hero and h.alive and h.team != u.team and h.team != Defs.TEAM_CREEP:
			h.gain_xp(xpv)
	if killer and u.def.has("bounty") and teams.has(killer.team) and teams[killer.team].has("res"):
		add_res(killer.team, "g", u.def.bounty)
		if killer.team == Defs.TEAM_PLAYER:
			float_text(u.position + Vector3(0, 2.0, 0), "+%d" % u.def.bounty, Color(1.0, 0.85, 0.3))
			Audio.play("coins", u.position, -6.0)
	if u.is_hero and teams.has(u.team) and teams[u.team].has("hero_revive"):
		teams[u.team].hero_revive = 35.0
		teams[u.team].hero_snapshot = {"level": u.level, "max_hp": u.max_hp, "dmg": u.dmg, "armor": u.armor, "max_mana": u.max_mana, "xp": u.xp, "inventory": u.inventory.duplicate(), "bonus_dmg": u.bonus_dmg}
		if u.team == Defs.TEAM_PLAYER:
			notify("%s has fallen! %s will return in 35 seconds." % [u.display_name(), u.def.get("pronoun", "They")], Color(1, 0.5, 0.4))
	if u.def_id == "guardian":
		_boss_defeated(killer)
	_death_harvest(u)
	if possession and possession.active and possession.unit == u:
		possession.on_unit_died()
	if rts:
		rts.on_unit_removed(u)


## Faction twists fed by deaths: Mirefang scavenge gold from any corpse near their warbands,
## and Abyssal soul-wells drink nearby deaths as aether.
func _death_harvest(u: Unit) -> void:
	if u.is_summon:
		return
	var worth := 4.0 + 4.0 * float(u.def.get("supply", 1))
	var given := {}
	for e in query_units(u.p2(), 18.0):
		if e == u or not e.alive or given.has(e.team) or e.team == u.team:
			continue
		if not teams.has(e.team) or not teams[e.team].has("res") or faction_of(e.team) != "mire":
			continue
		given[e.team] = true
		add_res(e.team, "g", worth)
		if e.team == Defs.TEAM_PLAYER:
			float_text(u.position + Vector3(0, 1.6, 0), "+%d" % int(worth), Color(0.8, 0.95, 0.4))
	for b in buildings:
		if b.alive and b.complete and b.def_id == "soulwell" and not given.has(-b.team) and b.p2().distance_to(u.p2()) < 14.0:
			given[-b.team] = true
			add_res(b.team, "a", 2.0 + float(u.def.get("supply", 1)))
			Vfx.beam(u.position + Vector3(0, 1.0, 0), b.position + Vector3(0, 3.0, 0), Color(0.9, 0.3, 0.4))


func _boss_defeated(killer: Entity) -> void:
	var t := killer.team if killer and is_instance_valid(killer) else 0
	if not teams.has(t) or not teams[t].has("heart"):
		return
	teams[t].heart = true
	add_res(t, "g", 400)
	var h = teams[t].hero
	if h and is_instance_valid(h) and h.alive:
		h.add_item("starfall_scroll")
	Vfx.pillar(Vector3(map.boss_pos.x, ground_height(map.boss_pos), map.boss_pos.y), Color(0.85, 0.5, 1.0), 2.5, 4.0, 40.0)
	if t == Defs.TEAM_PLAYER:
		notify("SIDE-BOSS SLAIN: The Corrupted Shrine Guardian falls!", Color(0.9, 0.6, 1.0))
		notify("Artifact claimed: Heart of the Old Shrine — your army deals +15% damage.", Color(1.0, 0.85, 0.4))
		notify("Your hero received a Scroll of Starfall. +400 gold.", Color(0.6, 1.0, 1.0))
		Audio.play("levelup")
	else:
		notify("The enemy has slain the Shrine Guardian and claimed its Heart!", Color(1, 0.5, 0.4))


func on_building_complete(b: Building) -> void:
	if b.team == Defs.TEAM_PLAYER:
		notify("%s complete." % b.display_name(), Color(0.8, 1.0, 0.8))


func on_building_destroyed(b: Building, killer: Entity) -> void:
	buildings.erase(b)
	if b.def_id == "cage" and killer and is_instance_valid(killer) and killer.team in player_teams:
		Audio.play("cage", b.position)
		var captives: Array = b.get_meta("captives", ["sellsword", "sellsword", "sellsword", "sellsword", "sellsword"])
		for i in captives.size():
			var p := nav.nearest_free(b.p2() + Vector2(cos(i * 1.3), sin(i * 1.3)) * 3.0, 6)
			var u := spawn_unit(captives[i], killer.team, p)
			Vfx.pillar(u.position, Color(1.0, 0.9, 0.6), 0.8, 0.8, 6.0)
		if b.has_meta("campaign_cage"):
			if director:
				director.on_cage_freed(killer.team)
			if killer.team == Defs.TEAM_PLAYER:
				notify("CAPTIVES LIBERATED: %d soldiers rejoin your ranks!" % captives.size(), Color(1.0, 0.85, 0.4))
		elif killer.team == Defs.TEAM_PLAYER:
			notify("CAPTIVES LIBERATED: 5 Sellswords swear their blades to you!", Color(1.0, 0.85, 0.4))
		else:
			notify("The enemy freed the captive sellswords.", Color(1, 0.5, 0.4))
	if rts:
		rts.on_unit_removed(b)


func alert_under_attack(b: Building) -> void:
	if time - _alert_t < 12.0:
		return
	_alert_t = time
	notify("Our base is under attack!", Color(1.0, 0.4, 0.35))
	Audio.play("horn")
	if hud:
		hud.minimap.ping(b.p2())


func on_ai_attack(t: int) -> void:
	if is_ai_team(t) and hostile(t, Defs.TEAM_PLAYER) and not showcase:
		notify("War-horns sound across the vale... the enemy marches.", Color(1.0, 0.6, 0.5))


func _update_encounters(delta: float) -> void:
	# wayshrine: a lone team standing on it for 3s gains a blessing
	if not shrine.is_empty():
		shrine.cd = maxf(0.0, shrine.cd - delta)
		if shrine.cd <= 0.0:
			var present := {}
			for u in query_units(shrine.pos, 4.0):
				if u.team in player_teams:
					present[u.team] = true
			if present.size() == 1:
				var t: int = present.keys()[0]
				if shrine.team != t:
					shrine.team = t
					shrine.t = 0.0
				shrine.t += delta
				if shrine.t >= 3.0:
					var kinds := ["petal", "ward", "surge", "dawn"]
					var k: String = kinds[randi() % kinds.size()]
					teams[t].blessing = k
					teams[t].blessing_t = 60.0
					shrine.cd = 90.0
					shrine.t = 0.0
					shrine.team = 0
					var names := {"petal": "Petal Storm (+20% move speed)", "ward": "Dawn Ward (+3 armour)", "surge": "Ley Surge (health regeneration)", "dawn": "Radiant Dawn (+10% damage)"}
					Vfx.pillar(Vector3(shrine.pos.x, ground_height(shrine.pos), shrine.pos.y), Color(1.0, 0.8, 0.95), 2.0, 3.0, 30.0)
					Audio.play("bless", Vector3(shrine.pos.x, 2, shrine.pos.y))
					if t == Defs.TEAM_PLAYER:
						notify("Wayshrine blessing: %s for 60s!" % names[k], Color(1.0, 0.8, 0.95))
					else:
						notify("The enemy received a wayshrine blessing.", Color(1, 0.6, 0.5))
			else:
				shrine.t = maxf(0.0, shrine.t - delta)
	# caches: picked up by any unit standing on top (only reachable by jumping)
	for c in caches:
		if c.taken:
			continue
		c.node.rotation.y += delta
		for u in query_units(c.pos, 1.6):
			if u.alive and absf(u.position.y - c.y) < 0.8 and u.team in player_teams:
				c.taken = true
				Vfx.pillar(c.node.position, Color(1.0, 0.85, 0.4), 1.0, 1.0, 8.0)
				c.node.queue_free()
				add_res(u.team, "g", 250)
				add_res(u.team, "a", 120)
				var h = teams[u.team].hero
				var got_item := false
				if h and is_instance_valid(h) and h.alive:
					got_item = h.add_item("charm")
					h.add_item("draught")
				Audio.play("coins", u.position)
				Audio.play("levelup", u.position, -6.0)
				if u.team == Defs.TEAM_PLAYER:
					notify("HIDDEN CACHE FOUND: +250 gold, +120 aether%s" % (", Petal-Steel Charm & Ley Draught for your hero!" if got_item else "!"), Color(1.0, 0.85, 0.4))
				break


func _update_fog() -> void:
	var seers := []
	for u in units:
		if u.alive and is_player_side(u.team):
			seers.append(u)
	for b in buildings:
		if b.alive and is_player_side(b.team):
			seers.append(b)
	fog.update(seers)
	for u in units:
		if not is_player_side(u.team):
			u.visible = fog.is_visible(u.p2()) or not u.alive and u.visible
	for b in buildings:
		if not is_player_side(b.team):
			if fog.is_visible(b.p2()):
				b.seen_by_player = true
			b.visible = b.seen_by_player or fog.is_visible(b.p2())
			if not b.seen_by_player:
				b.visible = false
	if possession and possession.active:
		pass


func _check_victory() -> void:
	if game_over or config.get("scripted_victory", false):
		return
	var has_b := {}
	for b in buildings:
		if b.alive and b.team in player_teams:
			has_b[b.team] = true
	for t in player_teams:
		if not teams[t].eliminated and not has_b.has(t) and not config.get("no_base", []).has(t):
			teams[t].eliminated = true
			if t != Defs.TEAM_PLAYER:
				notify("%s has been destroyed!" % Defs.FACTIONS[teams[t].faction].name, Color(1.0, 0.8, 0.4))
				for u in units_of(t):
					u.take_damage(99999.0, null)
	if teams[Defs.TEAM_PLAYER].eliminated:
		end_match(false)
		return
	for t in player_teams:
		if hostile(t, Defs.TEAM_PLAYER) and not teams[t].eliminated:
			return
	end_match(true)


func end_match(win: bool, reason := "") -> void:
	if game_over:
		return
	game_over = true
	Audio.play("levelup" if win else "horn")
	if possession.active:
		possession.release()
	if hud:
		hud.show_end(win, reason)
	match_ended.emit(win)


# ====================================================================== feedback
func notify(text: String, c := Color.WHITE) -> void:
	if hud:
		hud.notify(text, c)


func float_text(p: Vector3, text: String, c: Color) -> void:
	if _float_count > 30 or showcase:
		return
	var l := Label3D.new()
	l.text = text
	l.modulate = c
	l.outline_modulate = Color(0.05, 0.04, 0.08)
	l.outline_size = 10
	l.font_size = 64
	l.pixel_size = 0.01
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.font = load("res://assets/fonts/Philosopher-Bold.ttf")
	fx_root.add_child(l)
	l.global_position = p
	_float_count += 1
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", p.y + 1.6, 1.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(l, "modulate:a", 0.0, 1.1).set_delay(0.3)
	tw.chain().tween_callback(func():
		_float_count -= 1
		l.queue_free())


func shake(amount: float, p: Vector3) -> void:
	if camera and camera.global_position.distance_to(p) < 70.0:
		_shake = maxf(_shake, amount)


func shake_offset() -> Vector3:
	if _shake <= 0.0:
		return Vector3.ZERO
	var s := _shake * _shake * 0.6
	return Vector3(randf_range(-s, s), randf_range(-s, s), randf_range(-s, s))


func hitstop(dur: float) -> void:
	if _hitstop_active or showcase:
		return
	_hitstop_active = true
	Engine.time_scale = 0.06
	get_tree().create_timer(dur, true, false, true).timeout.connect(func():
		Engine.time_scale = 1.0
		_hitstop_active = false)


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	if I == self:
		I = null
