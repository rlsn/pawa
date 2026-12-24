extends Node
## Pooled playback, positional falloff by hand, and layered adaptive music.
var lib := {}
var pool: Array[AudioStreamPlayer] = []
var pi := 0
var last := {}
var mus: Array[AudioStreamPlayer] = []      # two decks of [tune, fight layer], then the boss
var deck := 0; var tune := [-1, -1]; var gain := [0.0, 0.0]; var boss_gain := 0.0; var stay := 0.0
const TUNES := ["plains", "forest", "snow", "desert", "toxic", "island", "city", "grave", "zen", "lava", "void", "cloud", "cave", "deep"]      # by biome
var heat := 0.0
var started := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for f in ["thunder", "swing", "thwack", "clang", "shoot", "heavy", "fire", "ice", "zap", "laser", "magic", "boom", "boom_big", "bounce", "splash", "break", "hit", "crit", "kill", "die", "hurt", "down", "jump", "land", "step", "dash", "blink", "pad", "coin", "pickup", "pickup_rare", "buy", "deny", "drink", "chest", "gacha", "fizzle", "ecast", "wind", "ring", "roar", "horn", "victory", "ui", "slot", "train", "doors", "chime"]:
		lib[f] = load("res://audio/%s.wav" % f)
	for i in 28:
		var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)
	for i in 5: var p := AudioStreamPlayer.new(); p.volume_db = -80.0; add_child(p); mus.append(p)
	_stream(mus[4], "mus_boss")
	apply_volume()

func apply_volume() -> void: AudioServer.set_bus_volume_db(0, linear_to_db(maxf(Game.settings.vol if Game else 0.8, 0.0001)))

func start_music() -> void:
	if started: return
	started = true
	_spin(0, 0); mus[4].play(); _fetch()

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

func _stream(p: AudioStreamPlayer, n: String) -> bool:
	var f := "res://audio/%s.wav" % n; if not ResourceLoader.exists(f): return false
	var s: AudioStreamWAV = load(f); s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_begin = 0; s.loop_end = roundi(s.get_length() * s.mix_rate); p.stream = s; return true

func _spin(d: int, b: int) -> bool:
	## Put a biome's record on deck d, tune and fight layer starting together.
	if not _stream(mus[d * 2], "mus_" + TUNES[b]) or not _stream(mus[d * 2 + 1], "fight_" + TUNES[b]): return false
	tune[d] = b; mus[d * 2].play(); mus[d * 2 + 1].play(); return true

func _fetch() -> void:
	## On the web only the first tune comes with the game. The rest follows in the background, so nobody waits for it.
	if not OS.has_feature("web") or ResourceLoader.exists("res://audio/mus_city.wav"): return
	var h := HTTPRequest.new(); h.process_mode = Node.PROCESS_MODE_ALWAYS; h.accept_gzip = false; add_child(h)      # the browser has already unpacked it
	h.request_completed.connect(func(res, code, _hd, body):
		h.queue_free()
		if res != HTTPRequest.RESULT_SUCCESS or code != 200: print("Music: no answer, staying with the first tune"); return
		var f := FileAccess.open("/tmp/music.pck", FileAccess.WRITE)      # memory, not the player's saved files
		if f: f.store_buffer(body); f.close()
		print("Music: ", "all tunes are here" if f and ProjectSettings.load_resource_pack("/tmp/music.pck", false) and ResourceLoader.exists("res://audio/mus_city.wav") else "could not open the pack"))
	h.request(str(JavaScriptBridge.eval("new URL('music.pck?v=%s',location.href).href" % ProjectSettings.get_setting("application/config/version", "dev"), true)))

func _process(dt: float) -> void:
	if not started: return
	var b := 0; var fight := 0.0; var boss := false
	if Game.playing and World.I:
		b = World.I.biome(World.I.cam_pos.x, World.I.cam_pos.z); boss = Game.boss != null; var hot := false
		for e in Enemies.I.units:
			if is_instance_valid(e.target) and e.global_position.distance_to(World.I.cam_pos) < 45.0: hot = true; break
		heat = move_toward(heat, 1.0 if hot else 0.0, dt * (0.7 if hot else 0.12)); fight = heat
	# change records once somebody has really settled in the next place, not on every step over the border
	stay = stay + dt if b != tune[deck] else 0.0
	if stay > 1.6 and gain[1 - deck] <= 0.0: stay = 0.0; if _spin(1 - deck, b): deck = 1 - deck
	boss_gain = move_toward(boss_gain, 1.0 if boss else 0.0, dt * 0.8)
	var v: float = Game.settings.music * 0.55
	for d in 2:
		var want := (1.0 if d == deck else 0.0) * (0.0 if boss else 1.0)
		if d == deck and gain[1 - d] > 0.35: want = 0.0      # let the last one leave first: they are in different keys
		gain[d] = move_toward(gain[d], want, dt * 0.55)
		if gain[d] <= 0.0 and d != deck and mus[d * 2].playing: mus[d * 2].stop(); mus[d * 2 + 1].stop()
		mus[d * 2].volume_db = linear_to_db(maxf(gain[d] * (0.95 - fight * 0.3) * v, 0.0001)); mus[d * 2 + 1].volume_db = linear_to_db(maxf(gain[d] * fight * 0.8 * v, 0.0001))
	mus[4].volume_db = linear_to_db(maxf(boss_gain * v, 0.0001))
