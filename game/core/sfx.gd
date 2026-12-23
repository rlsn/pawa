extends Node
## Pooled playback, positional falloff by hand, layered adaptive music and the sound of each place.
const DANGER := ["wind", "ring", "roar", "horn"]      # what warns you: own voices, own bus, everything else steps back
const ROOM := 0.7                                     # how much power each side may add up to before new sounds are turned down
const PART := 18.4615                                 # eight bars at 104 bpm
const CALM := [1.0, 0.7, 1.0, 0.5, 0.85, 1.0, 0.0]    # the theme comes and goes, and once in a while it rests
const DRUM := [1.0, 0.8, 1.0, 0.65]
const UNDER := [0.55, 0.15, 0.4, 0.7]
const KEYS := {Geo.B.FOREST: 0.944, Geo.B.SNOW: 0.891, Geo.B.DESERT: 1.059, Geo.B.TOXIC: 0.841, Geo.B.ISLAND: 1.122}
const AIRS := ["wind", "birds", "night", "city", "tox", "rain"]

class Voice:
	var node: Node; var amp := 0.0; var t0 := 0; var len := 1; var name := ""
	func power(now: int) -> float:           # what is left of it: these sounds all fade out
		var u := 1.0 - float(now - t0) / len
		return amp * amp * u * u if u > 0.0 else 0.0

var lib := {}
var flat: Array[Voice] = []; var space: Array[Voice] = []; var alarm: Array[Voice] = []
var last := {}
var mus := {}; var airs := {}
var heat := 0.0; var clock := 0.0; var tune := 1.0; var moved := 0.0
var duck := 0.0
var started := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in ["Music", "Air", "Sfx", "Alert"]:
		if AudioServer.get_bus_index(b) < 0: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	if not OS.has_feature("web"):            # browsers play samples directly, without bus effects
		var lim := AudioEffectHardLimiter.new(); lim.ceiling_db = -0.5; AudioServer.add_bus_effect(0, lim)
	for f in ["shoot", "heavy", "fire", "ice", "zap", "laser", "magic", "boom", "boom_big", "bounce", "splash", "break", "hit", "crit", "kill", "die", "hurt", "down", "jump", "land", "step", "dash", "blink", "pad", "coin", "pickup", "pickup_rare", "buy", "deny", "drink", "chest", "gacha", "fizzle", "ecast", "wind", "ring", "roar", "horn", "victory", "ui", "slot"]:
		lib[f] = load("res://audio/%s.wav" % f)
	for i in 14: var p := AudioStreamPlayer.new(); p.bus = "Sfx"; flat.append(_voice(p))
	for i in 20: space.append(_voice(_placed("Sfx")))
	for i in 8: alarm.append(_voice(_placed("Alert")))
	for m in ["calm", "combat", "boss"]: mus[m] = [_loop("mus_" + m, "Music"), 0.0]
	for m in AIRS: airs[m] = [_loop("amb_" + m, "Air"), 0.0]
	apply_volume()

func _voice(n: Node) -> Voice: add_child(n); var v := Voice.new(); v.node = n; return v

func _placed(bus: String) -> AudioStreamPlayer3D:
	## The engine only places it left or right; loudness over distance stays ours.
	var p := AudioStreamPlayer3D.new(); p.bus = bus
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED; p.attenuation_filter_db = 0.0; p.attenuation_filter_cutoff_hz = 20500.0
	p.max_db = 6.0; p.area_mask = 0; p.panning_strength = 1.4
	return p

func _loop(f: String, bus: String) -> AudioStreamPlayer:
	var s: AudioStreamWAV = load("res://audio/%s.wav" % f)
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_begin = 0; s.loop_end = int(s.get_length() * s.mix_rate)
	var p := AudioStreamPlayer.new(); p.stream = s; p.volume_db = -80.0; p.bus = bus; add_child(p)
	return p

func apply_volume() -> void: AudioServer.set_bus_volume_db(0, linear_to_db(maxf(Game.settings.vol if Game else 0.8, 0.0001)))

func start_music() -> void:
	if started: return
	started = true
	for m in mus: mus[m][0].play()

func play(n: String, db := 0.0, pitch := 1.0) -> void:
	if lib.has(n) and _fresh(n, db): _start(flat, n, db, pitch, Vector3.INF)

func at(n: String, pos: Vector3, db := 0.0, pitch := 1.0) -> void:
	if World.I == null or not lib.has(n): return
	var d := World.I.cam_pos.distance_to(pos)
	if d > 140.0: return
	db -= d * 0.16 + (6.0 if d > 40.0 else 0.0)
	if not _fresh(n, db): return
	pitch *= randf_range(0.95, 1.05)
	if n in DANGER and _start(alarm, n, db, pitch, pos): return
	_start(space, n, db, pitch, pos)

func _fresh(n: String, db: float) -> bool:
	## Identical sounds in one frame just clip. A clearly louder one still gets through.
	var now := Time.get_ticks_msec(); var was: Array = last.get(n, [-999, 0.0])
	if now - was[0] < (30 if n == "coin" else 45) and db < was[1] + 3.0: return false
	last[n] = [now, db]
	return true

func _start(from: Array[Voice], n: String, db: float, pitch: float, pos: Vector3) -> bool:
	var now := Time.get_ticks_msec(); var amp := db_to_linear(db); var sum := 0.0
	var pick: Voice; var least := INF
	for v in from:
		var w := v.power(now); sum += w
		if w < least: least = w; pick = v
	if from == alarm and least > amp * amp: return false        # every warning still sounding matters more than this one
	if from != alarm:
		sum = 0.0
		for v in flat: sum += v.power(now)
		for v in space: sum += v.power(now)
	# full already: come in quieter, but never vanish
	amp = minf(amp, sqrt(maxf(ROOM - sum + least, minf(amp * amp, ROOM) * 0.25)))
	pick.amp = amp; pick.t0 = now; pick.name = n; pick.len = maxi(int(lib[n].get_length() / pitch * 1000.0), 1)
	var p: Node = pick.node; p.stream = lib[n]; p.pitch_scale = pitch; p.volume_db = linear_to_db(maxf(amp, 0.0001))
	if pos.is_finite(): p.global_position = pos; p.volume_db += 3.0      # straight ahead the engine plays 3 dB under
	p.play()
	return true

func _process(dt: float) -> void:
	var now := Time.get_ticks_msec(); var loud := false
	for v in alarm: if v.amp > 0.25 and v.power(now) > 0.004: loud = true
	duck = move_toward(duck, 1.0 if loud else 0.0, dt * (12.0 if loud else 2.5))
	_bus("Sfx", -4.0 * duck); _bus("Music", -3.0 * duck); _bus("Air", -6.0 * duck)
	if not started: return
	clock += dt * tune
	var want := {"calm": 0.0, "combat": 0.0, "boss": 0.0}
	var part := int(clock / PART); var key := tune; var hot := false
	if not Game.playing: want.calm = 0.9 * maxf(CALM[part % CALM.size()], 0.4); key = 1.0
	elif Game.boss: want.boss = 1.0
	else:
		for e in Enemies.I.units:
			if is_instance_valid(e.target) and e.global_position.distance_to(World.I.cam_pos) < 45.0: hot = true; break
		heat = move_toward(heat, 1.0 if hot else 0.0, dt * (0.7 if hot else 0.12))
		want.calm = lerpf(0.85 * CALM[part % CALM.size()], 0.85 * UNDER[part % UNDER.size()], heat); want.combat = heat * 0.8 * DRUM[part % DRUM.size()]
		if World.I and World.I.env: key = KEYS.get(World.I.biome(World.I.cam_pos.x, World.I.cam_pos.z), 1.0)
	# Another land, another key: once you have settled there, the music breathes out and returns transposed.
	moved = moved + dt if not is_equal_approx(key, tune) and not hot and not Game.boss else 0.0
	if moved > 7.0: want.calm = 0.0; want.combat = 0.0
	var v: float = Game.settings.music; var top := 0.0
	for m in mus:
		mus[m][1] = move_toward(mus[m][1], want[m], dt * (0.8 if want[m] > mus[m][1] or Game.boss or hot else 0.3)); top = maxf(top, mus[m][1])
		mus[m][0].volume_db = linear_to_db(maxf(mus[m][1] * v * 0.55, 0.0001))
	if moved > 0.0 and top < 0.02:
		tune = key; moved = 0.0
		for m in mus: mus[m][0].pitch_scale = tune
	_airs(dt)

func _bus(b: String, db: float) -> void: AudioServer.set_bus_volume_db(AudioServer.get_bus_index(b), db)

func _airs(dt: float) -> void:
	var want := {}; var W := World.I; var thin := 1.0
	if W and W.env:
		var b := W.biome(W.cam_pos.x, W.cam_pos.z); var dark: float = clampf(W.night, 0.0, 1.0); var dry: float = 1.0 - clampf(W.rain * 1.5, 0.0, 1.0)
		want.wind = {Geo.B.SNOW: 0.9, Geo.B.DESERT: 0.7, Geo.B.ISLAND: 0.45}.get(b, 0.15); thin = {Geo.B.SNOW: 0.9, Geo.B.DESERT: 1.15}.get(b, 1.0)
		want.birds = {Geo.B.FOREST: 0.8, Geo.B.PLAINS: 0.55, Geo.B.ISLAND: 0.3}.get(b, 0.0) * (1.0 - dark) * dry
		want.night = {Geo.B.FOREST: 0.8, Geo.B.PLAINS: 0.7, Geo.B.ISLAND: 0.5, Geo.B.TOXIC: 0.3}.get(b, 0.0) * dark * dry
		want.city = 0.7 if b == Geo.B.CITY else 0.0
		want.tox = 0.8 if b == Geo.B.TOXIC else 0.0
		want.rain = clampf(W.rain, 0.0, 1.0) if b != Geo.B.SNOW else 0.0
	for m in airs:
		var a: Array = airs[m]; var p: AudioStreamPlayer = a[0]
		a[1] = move_toward(a[1], want.get(m, 0.0), dt * 0.4)
		if a[1] > 0.0 and not p.playing: p.play()
		elif a[1] <= 0.0 and p.playing: p.stop()
		if m == "wind" and absf(p.pitch_scale - thin) > 0.004: p.pitch_scale = move_toward(p.pitch_scale, thin, dt * 0.1)
		if p.playing: p.volume_db = linear_to_db(maxf(a[1] * 0.16, 0.0001))
