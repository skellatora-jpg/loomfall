extends Node
## Autoload "Audio": pooled 2D/3D SFX with per-sound throttling, plus crossfading music.

const SOUNDS := ["swing", "swing_heavy", "hit", "block", "parry", "bow", "arrow_hit", "cast", "magic_hit",
	"explosion", "death", "roar", "chop", "pick", "coins", "build", "complete", "levelup", "click", "hover",
	"error", "possess", "release", "horn", "cage", "bless", "dodge", "step"]

var streams := {}
var pool3d: Array[AudioStreamPlayer3D] = []
var pool2d: Array[AudioStreamPlayer] = []
var music_a: AudioStreamPlayer
var music_name := ""
var last_play := {}
var sfx_db := 0.0
var music_db := -8.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for s in SOUNDS:
		streams[s] = load("res://assets/audio/%s.ogg" % s)
	for i in 24:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 14.0
		p.max_distance = 110.0
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		add_child(p)
		pool3d.append(p)
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool2d.append(p)
	music_a = AudioStreamPlayer.new()
	music_a.volume_db = music_db
	add_child(music_a)


func play(name: String, pos = Vector3.INF, vol := 0.0) -> void:
	if not streams.has(name):
		return
	var now := Time.get_ticks_msec()
	var key := name
	if last_play.has(key) and now - last_play[key] < 45:
		return
	last_play[key] = now
	var pitch := randf_range(0.92, 1.08)
	if pos is Vector3 and pos != Vector3.INF:
		for p in pool3d:
			if not p.playing:
				p.stream = streams[name]
				p.global_position = pos
				p.volume_db = vol + sfx_db
				p.pitch_scale = pitch
				p.play()
				return
	else:
		for p in pool2d:
			if not p.playing:
				p.stream = streams[name]
				p.volume_db = vol + sfx_db
				p.pitch_scale = pitch
				p.play()
				return


func music(name: String) -> void:
	if name == music_name:
		return
	music_name = name
	var s: AudioStream = load("res://assets/audio/%s.ogg" % name)
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	music_a.stream = s
	music_a.volume_db = -40.0
	music_a.play()
	var tw := create_tween()
	tw.tween_property(music_a, "volume_db", music_db, 2.0)
