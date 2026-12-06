extends SceneTree
## Unit showcase: renders models in a 3/4 "hero shot" on a dark grid floor under the in-game sun,
## for judging painted units against art references. Alternates blue / red team colours.
## xvfb-run -a godot --path . --rendering-driver opengl3 -s tools/unit_showcase.gd -- out.png human_knight,human_spellblade [--rts]
## --rts frames the same units from the in-game RTS camera height instead.

var out := "/tmp/showcase.png"
var models: Array = ["human_knight"]
var rts := false
var ground: MeshInstance3D


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 1:
		models = Array(args[1].split(","))
	rts = args.has("--rts")
	ModelFactory.init()
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.2, 0.19, 0.2)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.52, 0.56, 0.78)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.95
	env.tonemap_white = 3.2
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.1
	env.adjustment_contrast = 1.12
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.95, 0.85)
	sun.light_energy = 1.35
	sun.rotation_degrees = Vector3(-52, -38, 0)
	sun.shadow_enabled = true
	root.add_child(sun)
	ground = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	ground.mesh = pm
	var gm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode specular_disabled;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 g = abs(fract(wp.xz) - 0.5);
	float l = 1.0 - smoothstep(0.47, 0.49, max(g.x, g.y));
	ALBEDO = mix(vec3(0.16, 0.15, 0.15), vec3(0.24, 0.23, 0.23), 1.0 - l);
}"""
	gm.shader = sh
	ground.material_override = gm
	root.add_child(ground)
	root.size = Vector2i(1600, 900)
	_run.call_deferred()


func _run() -> void:
	var n := models.size()
	var cols := mini(n, 4)
	var gap := 1.0
	for m in models:
		if str(m) in ["treant", "golem", "guardian", "demon_brute", "wartoad", "tortoise", "wyvern"]:
			gap = 1.6
	for i in n:
		var rig := ModelFactory.build_unit(models[i], Color(0.25, 0.45, 1.0) if i % 2 == 0 else Color(0.95, 0.25, 0.25))
		var piv := Node3D.new()
		var row := i / cols
		piv.position = Vector3((i % cols - (cols - 1) * 0.5) * 2.3 * gap + row * 1.1, 0, -row * 2.2 * gap)
		piv.rotation.y = PI + 0.5 - (i % cols) * 0.18     # face the camera, three-quarter
		root.add_child(piv)
		piv.add_child(rig)
		rig.set_anim("idle")
		for k in 40 + i * 17:
			rig.animate(1.0 / 60.0, 0.0)
	# frame everything: measure the tallest and widest unit
	var top := 2.0
	var span := 2.0
	for m in root.find_children("*", "MeshInstance3D", true, false):
		if m == ground or not (m is MeshInstance3D):
			continue
		var bb: AABB = (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
		top = maxf(top, bb.end.y)
		span = maxf(span, maxf(absf(bb.position.x), absf(bb.end.x)))
	var fit := maxf(top / 2.3, span / 4.5)
	var cam := Camera3D.new()
	root.add_child(cam)
	if rts:
		cam.fov = 40.0
		cam.position = Vector3(0, 13, 9)
	else:
		cam.fov = 30.0
		cam.position = Vector3(0, 3.6 * fit, (7.5 + n * 0.5) * fit)
	cam.look_at(Vector3(0, (1.0 * fit) if not rts else 0.6, -0.6))
	cam.current = true
	for k in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("saved ", out)
	quit()
