extends SceneTree
## Renders animation contact sheets (rows = models, columns = time samples) for visual review.
## xvfb-run -a godot --path . --rendering-driver opengl3 -s tools/anim_gallery.gd -- <out_dir> [anim ...]

const BIPEDS := ["human_knight", "human_spellblade", "human_ranger", "human_mage", "human_worker", "hero_seraphine", "demon_guard", "demon_brute", "hero_vharok"]
const QUADS := ["stag", "stalker", "tortoise"]
const COLS := 7

var out_dir := "/tmp"
var only_models: Array = []   # --models=a,b,c (optional)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	var anims: Array = ["walk", "run", "idle", "attack", "shoot", "cast", "work", "block", "death", "roll", "stagger", "quad_walk", "quad_attack", "quad_death", "quad_run"]
	if args.size() > 1:
		anims = []
		for x in args.slice(1):
			if x.begins_with("--models="):
				only_models = x.trim_prefix("--models=").split(",")
			else:
				anims.append(x)
	ModelFactory.init()
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.55, 0.62, 0.7)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.7, 0.75)
	env.environment = e
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0)
	root.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.45, 0.6, 0.4)
	ground.material_override = gm
	root.add_child(ground)
	root.size = Vector2i(1800, 1500)
	_run.call_deferred(anims)


func _run(anims: Array) -> void:
	for a in anims:
		await _sheet(a)
	quit()


func _sheet(a: String) -> void:
	var models: Array = QUADS if a.begins_with("quad") else BIPEDS
	if not only_models.is_empty():
		models = only_models
	for m in models:
		var holder := Node3D.new()
		root.add_child(holder)
		var spacing_x := 2.1 if m != "demon_brute" and m != "tortoise" else 2.6
		for c in COLS:
			var rig := ModelFactory.build_unit(m, Color(0.3, 0.5, 1.0))
			var piv := Node3D.new()
			piv.position = Vector3(c * spacing_x, 0, 0)
			piv.rotation.y = -PI / 2 + (0.3 if not a.begins_with("quad") else 0.9)
			holder.add_child(piv)
			piv.add_child(rig)
			_simulate(rig, a, float(c) / float(COLS - 1))
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		var cx := (COLS - 1) * spacing_x * 0.5
		cam.size = 8.0 if spacing_x < 2.5 else 9.5
		cam.position = Vector3(cx, 2.2, 20)
		holder.add_child(cam)
		cam.look_at(Vector3(cx, 1.4, 0))
		cam.current = true
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png("%s/%s_%s.png" % [out_dir, a, m])
		holder.queue_free()
		await process_frame
	print("saved ", a)


func _simulate(rig: UnitRig, a: String, u: float) -> void:
	var dt := 1.0 / 60.0
	match a:
		"walk", "run", "quad_walk", "quad_run":
			var spd := 2.6 if a == "walk" else 5.2
			if a == "quad_walk":
				spd = 1.6
			if a == "quad_run":
				spd = 6.0
			rig.set_anim("walk")
			var steps := 60 + int(u * 36)     # columns sweep ~0.6 s of the cycle
			for i in steps:
				rig.animate(dt, spd)
		"idle":
			rig.set_anim("idle")
			for i in 30 + int(u * 240):
				rig.animate(dt, 0.0)
		"work", "block":
			rig.set_anim(a)
			for i in 40 + int(u * 50):
				rig.animate(dt, 0.0)
		"death", "quad_death":
			rig.set_anim("idle")
			for i in 20:
				rig.animate(dt, 0.0)
			rig.set_anim("death", 0.0)
			rig.begin_death(Vector2(-1, 0.25) if randf() < 0.5 else Vector2(1, 0.25), 0.4)
			for i in int(u * 110):
				rig.animate(dt, 0.0)
		_:
			var an := a
			if a == "quad_attack":
				an = "attack"
			for i in 20:
				rig.animate(dt, 0.0)
			rig.set_anim(an, 0.0)
			var n := int(u * 48)
			for i in n + 1:
				rig.set_anim(an, float(i) / 48.0)
				rig.animate(dt, 0.0)
