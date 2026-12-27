extends Node
## Pooled playback, positional falloff by hand, layered adaptive music and the sound of each place.
const DANGER := ["wind", "ring", "roar", "horn"]      # what warns you: own voices, own bus, everything else steps back
const ROOM := 0.7                                     # how much power each side may add up to before new sounds are turned down
const PART := 18.0                                    # seconds, about eight bars
const CALM := [1.0, 0.7, 1.0, 0.5, 0.85, 1.0, 0.0]    # the theme comes and goes, and once in a while it rests
const AIRS := ["wind", "birds", "night", "city", "tox", "rain"]

class Voice:
	var node: Node; var amp := 0.0; var t0 := 0; var len := 1; var name := ""
	func power(now: int) -> float:           # what is left of it: these sounds all fade out
		var u := 1.0 - float(now - t0) / len
		return amp * amp * u * u if u > 0.0 else 0.0

var lib := {}
var flat: Array[Voice] = []; var space: Array[Voice] = []; var alarm: Array[Voice] = []
var last := {}
var mus: Array[AudioStreamPlayer] = []      # two decks of [tune, fight layer], then the boss
var hers: Array[AudioStreamPlayer] = []; var her := [0.0, 0.0, 0.0]; var her_on := false      # LADY CLAUDE has a piece of her own, in three layers: one more with every movement
var deck := 0; var tune := [-1, -1]; var gain := [0.0, 0.0]; var boss_gain := 0.0; var stay := 0.0
const TUNES := ["plains", "forest", "snow", "desert", "toxic", "island", "city", "grave", "zen", "lava", "void", "cloud", "cave", "deep"]      # by biome
var airs := {}; var duck := 0.0
var heat := 0.0; var clock := 0.0; var swell := 1.0
var started := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in ["Music", "Air", "Sfx", "Alert"]:
		if AudioServer.get_bus_index(b) < 0: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	if not OS.has_feature("web"):            # browsers play samples directly, without bus effects
		var lim := AudioEffectHardLimiter.new(); lim.ceiling_db = -0.5; AudioServer.add_bus_effect(0, lim)
	for f in ["bell", "thunder", "swing", "thwack", "thud", "crunch", "smack", "smash", "slice", "burst", "clang", "shoot", "heavy", "fire", "ice", "zap", "laser", "magic", "boom", "boom_big", "bounce", "splash", "break", "hit", "crit", "kill", "die", "hurt", "down", "jump", "land", "step", "dash", "blink", "pad", "coin", "pickup", "pickup_rare", "buy", "deny", "drink", "chest", "gacha", "fizzle", "ecast", "wind", "ring", "roar", "horn", "victory", "ui", "slot", "train", "doors", "chime", "graze", "lady_shot", "lady_spell", "lady_wipe", "lady_bell", "lady_bloom", "lady_rise", "lady_page", "lady_think", "lady_voice"]:
		lib[f] = load("res://audio/%s.wav" % f)
	for i in 14: var p := AudioStreamPlayer.new(); p.bus = "Sfx"; flat.append(_voice(p))
	for i in 20: space.append(_voice(_placed("Sfx")))
	for i in 8: alarm.append(_voice(_placed("Alert")))
	for i in 5: var p := AudioStreamPlayer.new(); p.volume_db = -80.0; p.bus = "Music"; add_child(p); mus.append(p)
	_stream(mus[4], "mus_boss")
	for i in 3: var p := AudioStreamPlayer.new(); p.volume_db = -80.0; p.bus = "Music"; add_child(p); hers.append(p)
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
	_spin(0, 0); mus[4].play(); _fetch()

func play(n: String, db := 0.0, pitch := 1.0) -> void:
	if lib.has(n) and _fresh(n, db): _start(flat, n, db, pitch, Vector3.INF)

func at(n: String, pos: Vector3, db := 0.0, pitch := 1.0) -> void:
	if World.I == null or not lib.has(n): return
	var d := World.I.cam_pos.distance_to(pos)
	if d > 140.0: return
	db -= d * 0.16 + (6.0 if d > 40.0 else 0.0)
	if not _fresh(n if not n in DANGER else "%s %s" % [n, (pos / 8.0).round()], db): return      # a warning from over there is not this one
	pitch *= randf_range(0.95, 1.05) * (Daily.pitch() if not n in DANGER else 1.0)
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
	var now := Time.get_ticks_msec(); var loud := false
	for v in alarm: if v.amp > 0.25 and v.power(now) > 0.004: loud = true
	duck = move_toward(duck, 1.0 if loud else 0.0, dt * (12.0 if loud else 2.5))
	_bus("Sfx", -4.0 * duck); _bus("Music", -3.0 * duck); _bus("Air", -6.0 * duck)
	if not started: return
	var b := 0; var fight := 0.0; var boss := false
	if Game.playing and World.I:
		b = World.I.biome(World.I.cam_pos.x, World.I.cam_pos.z, World.I.cam_pos.y); boss = Game.boss != null; var hot := false
		for e in Enemies.I.units:
			if is_instance_valid(e.target) and e.global_position.distance_to(World.I.cam_pos) < 45.0: hot = true; break
		heat = move_toward(heat, 1.0 if hot else 0.0, dt * (0.7 if hot else 0.12)); fight = heat
	# change records once somebody has really settled in the next place, not on every step over the border
	stay = stay + dt if b != tune[deck] else 0.0
	if stay > 1.6 and gain[1 - deck] <= 0.0: stay = 0.0; if _spin(1 - deck, b): deck = 1 - deck
	boss_gain = move_toward(boss_gain, 1.0 if boss else 0.0, dt * 0.8)
	clock += dt; var rest: float = lerpf(maxf(CALM[int(clock / PART) % CALM.size()], 0.0 if Game.playing else 0.4), 1.0, fight)
	swell = move_toward(swell, rest, dt * (0.8 if fight > 0.1 else 0.15))
	var v: float = Game.settings.music * 0.55
	for d in 2:
		var want := (1.0 if d == deck else 0.0) * (0.0 if boss else 1.0)
		if d == deck and gain[1 - d] > 0.35: want = 0.0      # let the last one leave first: they are in different keys
		gain[d] = move_toward(gain[d], want, dt * 0.55)
		if gain[d] <= 0.0 and d != deck and mus[d * 2].playing: mus[d * 2].stop(); mus[d * 2 + 1].stop()
		mus[d * 2].volume_db = linear_to_db(maxf(gain[d] * (0.95 - fight * 0.3) * swell * v, 0.0001)); mus[d * 2 + 1].volume_db = linear_to_db(maxf(gain[d] * fight * 0.8 * v, 0.0001))
	var lady: Lady = Game.boss if Game.playing and is_instance_valid(Game.boss) and Game.boss is Lady else null; _hers(lady, v, dt); mus[4].volume_db = linear_to_db(maxf(boss_gain * v * (0.0 if her_on else 1.0), 0.0001))
	_airs(dt)

func _hers(l: Lady, v: float, dt: float) -> void:
	if l and not her_on and ResourceLoader.exists("res://audio/mus_lady.wav"): her_on = true; her = [0.0, 0.0, 0.0]; for i in 3: _stream(hers[i], ["mus_lady", "mus_lady2", "mus_lady3"][i]); hers[i].play()
	if not her_on: return
	var still: bool = l == null or l.bow_t >= 0.0; var hush: float = 0.25 if l and l.rest_t > 1.2 else 1.0
	for i in 3:
		var want: float = 0.0 if l == null or still and i > 0 else ([0.95, 0.85, 0.85][i] * hush if l.phase > i or i == 1 and l.phase == 1 and l.intro <= 0.0 else 0.0) * (0.5 if i == 1 and l.phase == 1 else 1.0)
		her[i] = move_toward(her[i], want, dt * (0.35 if still else 0.9)); hers[i].volume_db = linear_to_db(maxf(her[i] * v * 1.15, 0.0001))
	if l == null and her[0] + her[1] + her[2] <= 0.0: her_on = false; for p in hers: p.stop()

func _bus(b: String, db: float) -> void: AudioServer.set_bus_volume_db(AudioServer.get_bus_index(b), db)

func _airs(dt: float) -> void:
	var want := {}; var W := World.I; var thin := 1.0
	if W and W.env:
		var b := W.biome(W.cam_pos.x, W.cam_pos.z, W.cam_pos.y); var dark: float = clampf(W.night, 0.0, 1.0); var dry: float = 1.0 - clampf(W.rain * 1.5, 0.0, 1.0)
		want.wind = {Geo.B.SNOW: 0.9, Geo.B.DESERT: 0.7, Geo.B.ISLAND: 0.45, Geo.B.GRAVE: 0.6, Geo.B.LAVA: 0.55, Geo.B.VOID: 0.7}.get(b, 0.15); thin = {Geo.B.SNOW: 0.9, Geo.B.DESERT: 1.15, Geo.B.GRAVE: 0.85, Geo.B.LAVA: 0.75, Geo.B.VOID: 0.6}.get(b, 1.0)
		want.birds = {Geo.B.FOREST: 0.8, Geo.B.PLAINS: 0.55, Geo.B.ISLAND: 0.3, Geo.B.ZEN: 0.7}.get(b, 0.0) * (1.0 - dark) * dry
		want.night = {Geo.B.FOREST: 0.8, Geo.B.PLAINS: 0.7, Geo.B.ISLAND: 0.5, Geo.B.TOXIC: 0.3, Geo.B.ZEN: 0.6, Geo.B.GRAVE: 0.35}.get(b, 0.0) * dark * dry
		want.city = 0.7 if b == Geo.B.CITY else 0.0
		want.tox = {Geo.B.TOXIC: 0.8, Geo.B.LAVA: 0.5}.get(b, 0.0)
		want.rain = clampf(W.rain, 0.0, 1.0) if b != Geo.B.SNOW else 0.0
		var wx := Weather.I
		if wx and Game.playing:      # a storm drowns the breeze that is always there, and a roof muffles both
			want.wind = maxf(want.wind, maxf(wx.look.wind, wx.look.snow)) * (0.4 if wx.inside else 1.0); want.rain *= 0.4 if wx.inside else 1.0
	for m in airs:
		var a: Array = airs[m]; var p: AudioStreamPlayer = a[0]
		a[1] = move_toward(a[1], want.get(m, 0.0), dt * 0.4)
		if a[1] > 0.0 and not p.playing: p.play()
		elif a[1] <= 0.0 and p.playing: p.stop()
		if m == "wind" and absf(p.pitch_scale - thin) > 0.004: p.pitch_scale = move_toward(p.pitch_scale, thin, dt * 0.1)
		if p.playing: p.volume_db = linear_to_db(maxf(a[1] * 0.16, 0.0001))
