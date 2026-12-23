extends Node
## Pooled playback, positional falloff by hand, and layered adaptive music.
var lib := {}
var pool: Array[AudioStreamPlayer] = []
var pi := 0
var last := {}
var mus := {}
var heat := 0.0
var started := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for f in ["shoot", "heavy", "fire", "ice", "zap", "laser", "magic", "boom", "boom_big", "bounce", "splash", "break", "hit", "crit", "kill", "die", "hurt", "down", "jump", "land", "step", "dash", "blink", "pad", "coin", "pickup", "pickup_rare", "buy", "deny", "drink", "chest", "gacha", "fizzle", "ecast", "wind", "ring", "roar", "horn", "victory", "ui", "slot"]:
		lib[f] = load("res://audio/%s.wav" % f)
	for i in 28:
		var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)
	for m in ["calm", "combat", "boss"]:
		var s: AudioStreamWAV = load("res://audio/mus_%s.wav" % m)
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_begin = 0; s.loop_end = int(s.get_length() * s.mix_rate)
		var p := AudioStreamPlayer.new(); p.stream = s; p.volume_db = -80.0; add_child(p); mus[m] = [p, 0.0]
	apply_volume()

func apply_volume() -> void: AudioServer.set_bus_volume_db(0, linear_to_db(maxf(Game.settings.vol if Game else 0.8, 0.0001)))

func start_music() -> void:
	if started: return
	started = true
	for m in mus: mus[m][0].play()

func play(n: String, db := 0.0, pitch := 1.0) -> void:
	if not lib.has(n): return
	var now := Time.get_ticks_msec()
	if now - last.get(n, -999) < (45 if n != "coin" else 30): return      # identical sounds in one frame just clip
	last[n] = now
	pi = (pi + 1) % pool.size()
	var p := pool[pi]; p.stream = lib[n]; p.volume_db = db; p.pitch_scale = pitch; p.play()

func at(n: String, pos: Vector3, db := 0.0, pitch := 1.0) -> void:
	if World.I == null: return
	var d := World.I.cam_pos.distance_to(pos)
	if d > 140.0: return
	play(n, db - d * 0.16 - (6.0 if d > 40.0 else 0.0), pitch * randf_range(0.95, 1.05))

func _process(dt: float) -> void:
	if not started: return
	var want := {"calm": 0.0, "combat": 0.0, "boss": 0.0}
	if not Game.playing: want.calm = 0.9
	elif Game.boss: want.boss = 1.0
	else:
		var hot := false
		for e in Enemies.I.units:
			if is_instance_valid(e.target) and e.global_position.distance_to(World.I.cam_pos) < 45.0: hot = true; break
		heat = move_toward(heat, 1.0 if hot else 0.0, dt * (0.7 if hot else 0.12))
		want.calm = 0.85 - heat * 0.35; want.combat = heat * 0.8
	var v: float = Game.settings.music
	for m in mus:
		mus[m][1] = move_toward(mus[m][1], want[m], dt * 0.8)
		mus[m][0].volume_db = linear_to_db(maxf(mus[m][1] * v * 0.55, 0.0001))
