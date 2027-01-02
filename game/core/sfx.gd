extends Node
## Pooled playback, positional falloff by hand, layered adaptive music and the sound of each place.
const DANGER := ["wind", "ring", "roar", "signal"]      # what warns you, and the call_ and roar_ of every boss: own voices, own bus, everything else steps back
const STEP_BACK := 900                                 # milliseconds that takes at most. What comes after is the echo of a roar, and the music may have that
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
var takes := {}; var took := {}      # a sound you hear all the time was recorded more than once: name -> [streams], and which one was last
var mus: Array[AudioStreamPlayer] = []      # two decks of [tune, fight layer], then the tune for a boss whose own has not arrived yet
var foe: Array[AudioStreamPlayer] = []; var foe_id := ""; var foe_gain := 0.0; var rage := 0.0      # every boss wrote a piece of its own: what always plays, and what comes on top when it is angry
var near_t := 0.0; var asked := {}
const LEAD := 6 * 4 * 60.0 / 174.0      # six bars, as long as LADY CLAUDE's piece takes to get to its theme. That comes when her entrance ends
var hers: AudioStreamPlayer; var her := 0.0; var her_on := false      # LADY CLAUDE has a piece of her own, and all of it plays from the start
var deck := 0; var tune: Array[int] = [-1, -1]; var gain := [0.0, 0.0]; var boss_gain := 0.0; var plain := 0.0; var stay := 0.0
const TUNES := ["plains", "forest", "snow", "desert", "toxic", "island", "city", "grave", "zen", "lava", "void", "cloud", "cave", "deep", "title", "terrace"]      # by biome, then the one for whoever has not started yet, and the one that has all of them in it
const TITLE := 14; const TERRACE := 15      # these two have no fight layer
var airs := {}; var duck := 0.0
var heat := 0.0; var clock := 0.0; var swell := 1.0
var started := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in ["Music", "Air", "Sfx", "Alert"]:
		if AudioServer.get_bus_index(b) < 0: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	if not OS.has_feature("web"):            # browsers play samples directly, without bus effects
		var lim := AudioEffectHardLimiter.new(); lim.ceiling_db = -0.5; AudioServer.add_bus_effect(0, lim)
	for f in ["bell", "thunder", "swing", "thwack", "thud", "crunch", "smack", "smash", "slice", "burst", "clang", "shoot", "heavy", "fire", "ice", "zap", "laser", "magic", "boom", "boom_big", "bounce", "splash", "break", "hit", "crit", "kill", "die", "hurt", "down", "jump", "land", "step", "dash", "blink", "pad", "coin", "pickup", "pickup_rare", "buy", "deny", "drink", "chest", "gacha", "rattle", "climb", "lid", "capsule", "loot", "loot_rare", "loot_epic", "loot_gold", "fizzle", "ecast", "wind", "ring", "roar", "signal", "ping", "pass", "victory", "ui", "slot", "train", "doors", "chime", "graze", "lady_shot", "lady_spell", "lady_wipe", "lady_bell", "lady_bloom", "lady_rise", "lady_page", "lady_think", "lady_voice"] + voices():
		lib[f] = load("res://audio/%s.wav" % f); var k := 2
		while ResourceLoader.exists("res://audio/%s_%d.wav" % [f, k]): takes.get_or_add(f, [lib[f]]).append(load("res://audio/%s_%d.wav" % [f, k])); k += 1
	for i in 14: var p := AudioStreamPlayer.new(); p.bus = "Sfx"; flat.append(_voice(p))
	for i in 20: space.append(_voice(_placed("Sfx")))
	for i in 8: alarm.append(_voice(_placed("Alert")))
	for i in 5: var p := AudioStreamPlayer.new(); p.volume_db = -80.0; p.bus = "Music"; add_child(p); mus.append(p)
	_stream(mus[4], "mus_boss")
	hers = AudioStreamPlayer.new(); hers.volume_db = -80.0; hers.bus = "Music"; add_child(hers)
	for i in 2: var p := AudioStreamPlayer.new(); p.volume_db = -80.0; p.bus = "Music"; add_child(p); foe.append(p)
	for m in AIRS: airs[m] = [_loop("amb_" + m, "Air"), 0.0]
	apply_volume()

static func voices() -> Array:      # what each boss sounds like: a call before something you should look at, and a roar
	var l := []; for b in Geo.BOSS_NAME: if b != Geo.DAIS.boss: l.append("call_" + b); l.append("roar_" + b)
	return l

static func warns(n: String) -> bool: return n in DANGER or n.begins_with("call_") or n.begins_with("roar_")

func _take(n: String) -> AudioStream:
	if not takes.has(n): return lib[n]
	var l: Array = takes[n]; var i: int = (took.get(n, 0) + randi_range(1, l.size() - 1)) % l.size(); took[n] = i; return l[i]      # never the same twice in a row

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

func apply_volume() -> void: AudioServer.set_bus_volume_db(0, linear_to_db(maxf(Game.settings.vol if Game else 0.6, 0.0001)))

func start_music() -> void:
	if started: return
	started = true
	_spin(0, TITLE); _fetch()

func prepare() -> void:
	## While the title is still opening, so that the first click finds its music ready.
	if started: return
	if _stream(mus[0], "mus_title"): _at_hand(mus[0].stream)
	_at_hand(mus[4].stream)

func play(n: String, db := 0.0, pitch := 1.0) -> void:
	if lib.has(n) and _fresh(n, db): _start(flat, n, db, pitch, Vector3.INF)

func at(n: String, pos: Vector3, db := 0.0, pitch := 1.0) -> void:
	if World.I == null or not lib.has(n): return
	var d := World.I.cam_pos.distance_to(pos)
	if d > 140.0: return
	db -= d * 0.16 + (6.0 if d > 40.0 else 0.0)
	var warn := warns(n)
	if not _fresh(n if not warn else "%s %s" % [n, (pos / 8.0).round()], db): return      # a warning from over there is not this one
	if not n.begins_with("call_"): pitch *= randf_range(0.95, 1.05) * (Daily.pitch() if not warn else 1.0)      # a call is in the key of the music
	if warn and _start(alarm, n, db, pitch, pos): return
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
		if w < least or w == least and v.t0 < pick.t0: least = w; pick = v      # of the silent ones the one that has been silent longest: what is still ringing out may finish
	if from == alarm and least > amp * amp: return false        # every warning still sounding matters more than this one
	if from != alarm:
		sum = 0.0
		for v in flat: sum += v.power(now)
		for v in space: sum += v.power(now)
	# full already: come in quieter, but never vanish
	amp = minf(amp, sqrt(maxf(ROOM - sum + least, minf(amp * amp, ROOM) * 0.25)))
	pick.amp = amp; pick.t0 = now; pick.name = n; pick.len = maxi(int(lib[n].get_length() / pitch * 1000.0), 1)
	var p: Node = pick.node; p.stream = _take(n); p.pitch_scale = pitch; p.volume_db = linear_to_db(maxf(amp, 0.0001))
	if pos.is_finite(): p.global_position = pos; p.volume_db += 3.0      # straight ahead the engine plays 3 dB under
	p.play()
	return true

func _stream(p: AudioStreamPlayer, n: String) -> bool:
	if _where(n) == "": return false
	p.stream = _piece(n); return true

func _piece(n: String) -> AudioStreamWAV:
	var s: AudioStreamWAV = load(_where(n))
	if s.loop_mode == AudioStreamWAV.LOOP_DISABLED: s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_begin = 0; s.loop_end = roundi(s.get_length() * s.mix_rate)      # a piece with an introduction says itself where it goes back to
	return s

func _together(l: Array, from := 0.0) -> void:
	## Layers of one piece, all on the same sample. In a browser all of them have to be at hand, because its clock does not wait; elsewhere the mixer must not
	## come by between two of them.
	AudioServer.lock(); for p in l: p.play(from)
	AudioServer.unlock()

# A browser plays nothing that has not been decoded in full. The engine does that between two pictures, and a piece of music takes it a tenth of a second.
# So the page has a worker for it, see pawaTunes in web/shell.html.
var _tunes: JavaScriptObject; var _sent := {}      # id -> the stream it is
func _at_hand(s: AudioStreamWAV) -> bool:
	## Whether it can start right now. If not, it is on its way: ask again.
	if not OS.has_feature("web") or AudioServer.is_stream_registered_as_sample(s): return true
	if _tunes == null: _tunes = JavaScriptBridge.get_interface("pawaTunes")
	var id := str(s.get_instance_id()); var known := _sent.has(id); _sent[id] = s
	if _tunes == null or _tunes.broken or s.format != AudioStreamWAV.FORMAT_QOA: AudioServer.register_stream_as_sample(s); return true
	if not known:
		var f := FileAccess.open("/tmp/tune", FileAccess.WRITE); f.store_buffer(s.data); f.close(); _tunes.make(id, "/tmp/tune", s.loop_begin, s.loop_end)      # bytes only get to the page as a file, and that one is in memory
	return false

func _let_go(near: Array) -> void:
	## Decoded, a minute of music is up to 15 MB. So whatever nobody plays or is about to play goes again.
	var used: Array = (mus + foe + [hers]).map(func(p): return p.stream) + airs.values().map(func(a): return a[0].stream) + near.reduce(func(l, b): return l + files(b), []).filter(func(n): return _where(n) != "").map(_piece)
	for id in _sent.keys(): if not _sent[id] in used: _sent.erase(id); if _tunes: _tunes.drop(id)

func _where(n: String) -> String:
	for f in ["res://audio/%s.wav" % n, "/tmp/%s.sample" % n]: if ResourceLoader.exists(f): return f
	return ""

# ---- the pieces of the bosses. On the web each is fetched when you come near the one who wrote it: a few megabytes that most visitors never need
static func files(b: String) -> Array: return ["mus_terrace"] if b == "terrace" else ["mus_lady"] if b == Geo.DAIS.boss else ["mus_boss_" + b, "fight_boss_" + b]      # everybody has one of their own, guests too. Only their calls are borrowed, and in the same key
func have(b: String) -> bool:
	if files(b).all(func(n): return _where(n) != ""): return not OS.has_feature("web") or files(b).map(func(n): return _at_hand(_piece(n))).all(func(x): return x)
	if OS.has_feature("web"): for n in files(b): if _where(n) == "": _ask_for(n)
	return false

func _ask_for(n: String) -> void:
	if asked.get(n, 0) >= 3 or asked.has(n + "?"): return      # three tries, one at a time
	asked[n] = asked.get(n, 0) + 1; asked[n + "?"] = true; var h := HTTPRequest.new(); h.process_mode = Node.PROCESS_MODE_ALWAYS; h.accept_gzip = false; add_child(h)
	h.request_completed.connect(func(res, code, _hd, body):
		h.queue_free(); asked.erase(n + "?"); var ok: bool = res == HTTPRequest.RESULT_SUCCESS and code == 200 and body.size() > 1000 and body.slice(0, 4).get_string_from_ascii() in ["RSRC", "RSCC"]
		if ok: var f := FileAccess.open("/tmp/%s.sample" % n, FileAccess.WRITE); if f: f.store_buffer(body); f.close()
		print("Music: %s %s" % [n, "is here" if ok and _where(n) != "" else "did not come"]))
	h.request(_url(n + ".sample"))

func _url(f: String) -> String: return str(JavaScriptBridge.eval("new URL('%s?v=%s',location.href).href" % [f, ProjectSettings.get_setting("application/config/version", "dev")], true))

func _ahead(dt: float) -> void:
	near_t -= dt; if near_t > 0.0 or not OS.has_feature("web") or not Game.playing or World.I == null: return
	near_t = 2.0; var c := World.I.cam_pos; var here := Geo.where(c); var near := []
	for a in Geo.ARENAS + Geo.HIDDEN + [Geo.DAIS]: if Geo.where(Vector3(a.p.x, c.y, a.p.y)) == here and Vector2(c.x, c.z).distance_to(a.p) < 260.0 and (Floors.endless() or not Game.bosses_down.has(a.boss)): near.append(a.boss); break
	var who: Dictionary = Story.page.get("near", {}); var best := 160.0; var duel := ""      # and whoever you might be about to challenge
	for w in who: var d := Vector3(who[w][0], who[w][1], who[w][2]).distance_to(c); if str(who[w][3]) != "" and d < best: best = d; duel = str(who[w][3])
	if duel != "": near.append(duel)
	if _above(c) and Terrace.called() and Vector2(c.x, c.z).length() < 260.0: near.append("terrace")      # four minutes long, so it is asked for on the way there
	for b in near: have(b)
	_let_go(near)

static func _above(c: Vector3) -> bool: return Geo.where(c) == Geo.where(Vector3(0, Terrace.Y, 0))      # and not in something far below the lake

func _foe(b: Boss, v: float, dt: float) -> bool:
	## True while a boss has its own piece on.
	var id: String = b.type if b else ""
	if id != "" and foe_gain <= 0.0 and id != foe_id and have(id):
		foe_id = id; rage = 0.0; var ok := true; for i in 2: ok = _stream(foe[i], files(id)[i]) and ok
		var s: AudioStreamWAV = foe[0].stream; var from := 0.0 if b.bt < 2.0 else float(s.loop_begin) / s.mix_rate if s else 0.0      # whoever joins later has missed the introduction
		if ok: _together(foe, from)
	var on := id != "" and id == foe_id; foe_gain = move_toward(foe_gain, 1.0 if on else 0.0, dt * (4.0 if on else 0.7)); rage = move_toward(rage, 1.0 if on and b.phase > 1 else 0.0, dt * 0.8)
	if foe_id != "" and not on and foe_gain <= 0.0: foe_id = ""; for p in foe: p.stop()
	foe[0].volume_db = linear_to_db(maxf(foe_gain * v * (1.0 - 0.15 * rage), 0.0001)); foe[1].volume_db = linear_to_db(maxf(foe_gain * rage * v * 0.9, 0.0001))
	return foe_id != ""

func _spin(d: int, b: int) -> bool:
	## Put a biome's record on deck d, tune and fight layer starting together.
	var l := [mus[d * 2]] if b >= TITLE else [mus[d * 2], mus[d * 2 + 1]]; mus[d * 2 + 1].stop()      # nobody shoots at the title, and what happens on the terrace has music of its own
	for i in l.size(): if not _stream(l[i], ["mus_", "fight_"][i] + TUNES[b]): return false
	if l.map(func(p): return _at_hand(p.stream)).has(false): return false
	tune[d] = b; _together(l); return true

func _fetch() -> void:
	## On the web only the tune of the title comes with the game. The rest follows in the background, so nobody waits for it.
	if not OS.has_feature("web") or ResourceLoader.exists("res://audio/mus_city.wav"): return
	var h := HTTPRequest.new(); h.process_mode = Node.PROCESS_MODE_ALWAYS; h.accept_gzip = false; add_child(h)      # the browser has already unpacked it
	h.request_completed.connect(func(res, code, _hd, body):
		h.queue_free()
		if res != HTTPRequest.RESULT_SUCCESS or code != 200: print("Music: no answer, staying with the title tune"); return
		var f := FileAccess.open("/tmp/music.pck", FileAccess.WRITE)      # memory, not the player's saved files
		if f: f.store_buffer(body); f.close()
		print("Music: ", "all tunes are here" if f and ProjectSettings.load_resource_pack("/tmp/music.pck", false) and ResourceLoader.exists("res://audio/mus_city.wav") else "could not open the pack"))
	h.request(_url("music.pck"))

func _process(dt: float) -> void:
	var now := Time.get_ticks_msec(); var loud := false
	for v in alarm: if v.amp > 0.25 and v.power(now) > 0.004 and now - v.t0 < STEP_BACK: loud = true
	duck = move_toward(duck, 1.0 if loud else 0.0, dt * (12.0 if loud else 2.5))
	var fx := linear_to_db(maxf(Game.settings.sfx, 0.0001)); _bus("Sfx", fx - 4.0 * duck); _bus("Air", fx - 6.0 * duck); _bus("Alert", fx); _bus("Music", -3.0 * duck)
	if not started: return
	var b := TITLE; var fight := 0.0; var boss := false
	if Game.playing and World.I:
		b = World.I.biome(World.I.cam_pos.x, World.I.cam_pos.z, World.I.cam_pos.y); boss = Game.boss != null; if Terrace.near(World.I.cam_pos) and _above(World.I.cam_pos) and (tune[deck] == TERRACE or have("terrace")): b = TERRACE      # until it is here, the land around goes on
		var hot := false
		for e in Enemies.I.units:
			if not e.is_dummy() and is_instance_valid(e.target) and e.global_position.distance_to(World.I.cam_pos) < 45.0: hot = true; break
		heat = move_toward(heat, 1.0 if hot else 0.0, dt * (0.7 if hot else 0.12)); fight = heat
	# change records once somebody has really settled in the next place, not on every step over the border
	stay = stay + dt if b != tune[deck] else 0.0
	if (stay > 1.6 or tune[deck] < 0) and gain[1 - deck] <= 0.0: stay = 1.4; if _spin(1 - deck, b): stay = 0.0; deck = 1 - deck
	if not mus[4].playing and _at_hand(mus[4].stream): mus[4].play()
	boss_gain = move_toward(boss_gain, 1.0 if boss else 0.0, dt * 0.8)
	clock += dt; var rest: float = lerpf(CALM[int(clock / PART) % CALM.size()] if Game.playing and tune[deck] != TERRACE else 1.0, 1.0, fight)
	swell = move_toward(swell, rest, dt * (0.8 if fight > 0.1 else 0.15))
	var v: float = Game.settings.music * 0.55
	for d in 2:
		var want := (1.0 if d == deck else 0.0) * (0.0 if boss else 1.0)
		if d == deck and gain[1 - d] > 0.35: want = 0.0      # let the last one leave first: they are in different keys
		gain[d] = move_toward(gain[d], want, dt * (1.4 if boss else 0.55))
		if gain[d] <= 0.0 and d != deck and mus[d * 2].playing: mus[d * 2].stop(); mus[d * 2 + 1].stop()
		mus[d * 2].volume_db = linear_to_db(maxf(gain[d] * (0.95 - fight * 0.3) * swell * v, 0.0001)); mus[d * 2 + 1].volume_db = linear_to_db(maxf(gain[d] * fight * 0.8 * v, 0.0001))
	var lady: Lady = Game.boss if Game.playing and is_instance_valid(Game.boss) and Game.boss is Lady else null; _hers(lady, v, dt); _ahead(dt)
	var own := _foe(Game.boss if Game.playing and lady == null and is_instance_valid(Game.boss) and Game.boss is Boss else null, v, dt); plain = move_toward(plain, 0.0 if own or her_on else 1.0, dt * 1.5); mus[4].volume_db = linear_to_db(maxf(boss_gain * v * plain, 0.0001))
	_airs(dt)

func _hers(l: Lady, v: float, dt: float) -> void:
	if l and not her_on and l.intro <= LEAD and have(l.type): her_on = true; her = 0.0; _stream(hers, files(l.type)[0]); hers.play(LEAD - l.intro)
	if not her_on: return
	var gone: bool = l == null or l.bow_t >= 0.0; var o: Opus = l.opus() if l else null; var want := 0.95
	if l == null or l.mock_t > 0.0 or o.still: want = 0.0
	elif o.singing: want *= clampf(o.swell / 5.0, 0.0, 1.0)      # before the last page it is quiet, then everybody brings a part of it back, and then it stops
	elif gone: want = 0.4
	elif l.rest_t > 1.2: want *= 0.25
	her = move_toward(her, want, dt * (0.35 if gone else 0.9)); hers.volume_db = linear_to_db(maxf(her * v * 1.15, 0.0001))
	if l == null and her <= 0.0: her_on = false; hers.stop()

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
		if a[1] > 0.0 and not p.playing:
			if _at_hand(p.stream): p.play()
		elif a[1] <= 0.0 and p.playing: p.stop()
		if m == "wind" and absf(p.pitch_scale - thin) > 0.004: p.pitch_scale = move_toward(p.pitch_scale, thin, dt * 0.1)
		if p.playing: p.volume_db = linear_to_db(maxf(a[1] * 0.16, 0.0001))
