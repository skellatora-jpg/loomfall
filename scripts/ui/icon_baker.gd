class_name IconBaker
extends Node
## Renders every unit/building model (with the real cel shader) into icon textures at runtime,
## plus a live animated portrait viewport for the selection panel (Warcraft III-style).

static var icons := {}
var vp: SubViewport
var cam: Camera3D
var holder: Node3D
var pending: Array = []
var busy := false


func _ready() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(128, 128)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.72, 0.9)
	e.ambient_light_energy = 0.6
	env.environment = e
	vp.add_child(env)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-40, -30, 0)
	l.light_energy = 1.4
	vp.add_child(l)
	cam = Camera3D.new()
	cam.fov = 30
	vp.add_child(cam)
	holder = Node3D.new()
	vp.add_child(holder)


func request(key: String) -> void:
	if icons.has(key) or pending.has(key):
		return
	pending.append(key)
	if not busy:
		_run()


func _run() -> void:
	busy = true
	while not pending.is_empty():
		var key: String = pending.pop_front()
		for c in holder.get_children():
			c.queue_free()
		var node: Node3D
		var h := 2.2
		var team_col: Color = Defs.TEAM_COLORS[Defs.TEAM_PLAYER]
		if key.begins_with("u:"):
			var d := Defs.unit(key.substr(2))
			node = ModelFactory.build_unit(d.get("model", "human_knight"), team_col)
			h = 2.2 * node.scale.y
			if node is UnitRig and (node as UnitRig).kind == "quad":
				h = 1.8
			node.rotation.y = 0.5
			if node is UnitRig:
				for i in 30:
					(node as UnitRig).animate(0.05, 0.0)
			cam.position = Vector3(0, h * 0.62, h * 1.55)
			cam.look_at(Vector3(0, h * 0.62, 0))
		else:
			var d := Defs.building(key.substr(2))
			node = ModelFactory.build_building(d.get("model", ""), team_col)
			var s: float = d.get("size", 4)
			node.rotation.y = 0.6
			cam.position = Vector3(0, s * 0.9, s * 1.7)
			cam.look_at(Vector3(0, s * 0.35, 0))
		holder.add_child(node)
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		if img:
			icons[key] = ImageTexture.create_from_image(img)
	busy = false
