extends Persona
## MIRA, REPLY ALL. Her party was on the back of HERMIT CRUISE. The ship is gone, the crab is the DJ now, and whoever turns up at what is left of it is
## hosted to death: everything she does is something people do at parties. Her story, and her sister's, is in core/tales/sisters.gd.

const CRAB := 0.26             # so much smaller is it then
const INKS := [[6, 1], [5, 6], [1, 13], [14, 5], [8, 6]]      # confetti comes in every colour, but each handful in two
const CLOSE := [8.5, 6.6, 4.9]      # how large the group photo is, one picture after the other

static var shapes := {}        # what a party needs, each thing made once
var popper: MeshInstance3D; var hue := 0
var dj := Vector3.ZERO; var dj_yaw := 0.0
var guests: Array = []; var guests_t := 0.0; var steps_m: PackedVector3Array = []      # the conga line, for how long, and where she has been
var props_m: Array = []        # what stands around for a while: [node, seconds left]
var candles: Array = []        # [place, still lit]
var candle_n: Array = []       # and their flames, on every screen: [node, the circle around it]

func _init() -> void: who = "mira"; brings = "hermit"; cards = {"mira_pinata": "Piñata", "mira_limbo": "Limbo", "mira_ball": "Mirror Ball", "mira_balloons": "Balloons", "mira_bottle": "Spin the Bottle", "mira_toast": "A Toast!", "mira_photo": "Group Photo", "mira_conga": "Conga Line", "mira_streamers": "Streamers", "mira_confetti": "Confetti Cannons", "mira_replyall": "Reply All", "mira_candles": "Blow Out the Candles", "mira_song": "One More Song"}
func _v(d: Dictionary) -> void: hue += 1; var k: Array = INKS[hue % INKS.size()]; super({"look": Barrage.PIXEL, "c": k[0], "c2": k[1]}.merged(d, true))

static func horn() -> Mk:
	## A party popper as long as an arm.
	var m := Mk.new(); m.cyl(Vector3(0, 0.05, 0), 0.05, 0.07, 0.5, Color("fff4f8"), 8); m.cyl(Vector3(0, 0.62, 0), 0.08, 0.32, 0.75, Color("ff6fc8"), 12); m.cyl(Vector3(0, 0.55, 0), 0.155, 0.2, 0.12, Color("ffc93d"), 12); m.cyl(Vector3(0, 0.8, 0), 0.245, 0.285, 0.12, Color("2ec8e8"), 12); m.cyl(Vector3(0, 1.0, 0), 0.28, 0.28, 0.03, Color(1, 1, 1, 0), 12)
	for i in 5: m.at(Vector3(sin(i * 1.3) * 0.2, 1.1, cos(i * 1.3) * 0.2), Vector3(0.5 * cos(i * 1.3), 0, -0.5 * sin(i * 1.3))); m.box(Vector3(0, 0.12, 0), Vector3(0.05, 0.36, 0.02), [Color("ffc93d"), Color("8dff7a"), Color("ff5a5f"), Color("2ec8e8"), Color("fffdf2")][i])
	Guise.bow(m, Vector3(0, 0.31, -0.1), 0.26, Color("ffc526"), Vector3.ZERO, Color("f0509e")); return m.at()
func _dress() -> void: popper = _held(horn())
func _come() -> void:
	dj = _gnd(position + Basis(Vector3.UP, yaw) * Vector3(3.6, 0, 1.4)); dj_yaw = yaw; Sfx.at("call_hermit", position, 2.0); _pop(position + Vector3.UP * 5.0, 40, 13.0); _later(1.0, func(): _pop(position + Vector3.UP * 5.0, 40, 13.0))
func _go() -> void: _tidy(); _pop(center() + Vector3.UP * 2.0, 24, 9.0)
func _exit_tree() -> void: super(); _tidy()
func _tidy() -> void:
	## The party is over.
	guests_t = 0.0; for l in [guests, props_m.map(func(q): return q[0])]: for n in l: if is_instance_valid(n): n.queue_free()
	guests.clear(); props_m.clear(); _snuff()
func _snuff() -> void:
	for l in candle_n: for n in l: if is_instance_valid(n): n.queue_free()
	candle_n.clear()

# ------------------------------------------------------------------ what she does
func _a_mira_photo() -> float:      # everybody has to be in the picture, and each time it is a smaller one. It is never taken where you stand
	_named("mira_photo"); var q := _place(1, 6.8, 8.0); var gap := lerpf(2.3, 2.0, rush); _leap(_gnd(q + _way() * 2.5), 0.6, 4.0)
	for i in CLOSE.size(): _then(0.4 + gap * i, func():
		var r: float = CLOSE[i]; var t := gap * 0.82; _act("frame", [q, r, t]); goal = Vector3(q.x, 0, q.z); turn_t = gap
		for k in 9: _tele(_gnd(q + _dir(k * TAU / 9.0 + i * 0.35) * (r + 4.7)), 4.5, t, 20.0)      # whoever is not in it has been cropped
		_v({"f": "ring", "at": q + Vector3.UP * 1.1, "u": _dir(i * 0.9), "n": _many(11), "s": -6.5, "r0": 19.0, "life": 2.9})
		sched(t, func(): _act("flash", [q, r]); _v({"f": "ring", "at": q + Vector3.UP * 1.1, "u": _dir(i * 0.5), "n": _many(44), "s": 10.0, "r0": r + 1.4, "life": 4.0})))
	return 0.6 + gap * 3.0
func _a_mira_conga() -> float:      # she leads, the guests follow, and they step where she stepped. Do not let the line close around you
	_named("mira_conga"); var mid := [target.global_position]; var a0 := atan2(position.x - target.global_position.x, position.z - target.global_position.z); var way := _side(); var T := 6.4; _act("conga", [T + 0.8])
	for i in int(T / 0.2): _then(0.2 * i, func(): mid[0] = mid[0].lerp(target.global_position, 0.07); var q: Vector3 = mid[0] + _dir(a0 + way * i * 0.24) * lerpf(13.0, 5.0, minf(i * 0.25 / T, 1.0)); goal = _fit(q); goal.y = 0.0; turn_t = 1.0)
	_beat(0.23, T, func(i): _tele(_gnd(position), 2.3 + 2.9 * smoothstep(0.4, 0.9, i * 0.23 / T), 1.05, 14.0), 0.4)      # they step harder and harder, and in the end nobody is left standing in the middle
	_beat(1.25, T, func(i): _act("kick"); _v({"f": "ring", "at": _gnd(position) + Vector3.UP * 1.1, "u": _dir(i * 0.3), "n": _many(26), "s": 8.5 * _pace(), "r0": 1.4, "life": 5.0}), 1.0); return T + 0.4
func _a_mira_streamers() -> float:      # long ribbons that curl. Walk along with them
	_named("mira_streamers"); var side := _side(); var gap := lerpf(2.3, 2.0, rush)
	for w in 3: _then(gap * w, func():
		var q := _place(1, 8.0, 12.0); var curl := side * (1.0 if w % 2 else -1.0); _leap(q, 0.65)
		sched(0.7, func():
			var d := _flat(q); var a := atan2(d.x, d.z); var n := 5 + _many(7); var k: Array = INKS[randi() % INKS.size()]; _act("pop", [q])
			for i in 13: sched(0.075 * i, func(): _v({"f": "ring", "at": q + Vector3.UP * 1.1, "u": _dir(a - curl * 0.35), "n": n, "s": 11.0 * _pace(), "w": curl * 1.1, "r0": 1.2, "life": 5.0, "c": k[0], "c2": k[1]}))))
	_beat(1.2, SPELL, func(i): _volley(6 + i % 2, 0.9, 9.5), 1.4); return gap * 3.0 + 0.5
func _a_mira_confetti() -> float:       # two of them, loaded to the brim. It slows down, hangs in the air, and somebody has to sweep it up later
	_named("mira_confetti"); var gap := lerpf(1.75, 1.45, rush)
	for w in 4: _then(gap * w, func():
		var c: Vector3 = target.global_position; var u := _way(); var l := [_gnd(c + u * 15.0), _gnd(c + u.rotated(Vector3.UP, 1.9) * 15.0)]; _act("guns", [l, c, 1.0])
		for q in l: var d: Vector3 = c - q; d.y = 0.0; _line(q, d, 25.0, 1.8, 1.0, 18.0); sched(1.0, func(): _act("pop", [q]); _v({"f": "ring", "at": q + Vector3.UP * 1.1, "u": d, "n": _many(10), "arc": 0.8, "h": 1 + int(heat > 0.5), "s": 23.0, "a": -8.0, "r0": 1.2, "life": 2.8})))
	_beat(0.4, SPELL, func(i): _shower(8, 17.0, 6.5, Vector3(0.4 * sin(i * 0.9), -1.0, 0.4 * cos(i * 0.7)))); return gap * 4.0 + 0.9
func _a_mira_replyall() -> float:       # one short question, and then everybody answers, to everybody. Every other answer is not even for you
	_named("mira_replyall"); _volley(7, 1.0, 16.0, {"a": -10.0, "life": 3.1})
	for k in 4: _then(1.0 + 1.3 * k, func():
		var c: Vector3 = target.global_position; var m := 3 + k + int(1.5 * heat); var a0 := randf() * TAU; var l := range(m).map(func(i): return _gnd(c + _dir(a0 + i * TAU / m) * 20.0) + Vector3.UP * 1.1); _act("re", [k + 1, l])
		for i in m: sched(0.5 + 0.09 * i, func(): if is_instance_valid(target): var d: Vector3 = target.global_position - l[i]; d.y = 0.0; _v({"f": "ring", "at": l[i], "u": d, "n": 2 + _many(3) - i % 2, "arc": 0.7, "s": 9.0 * _pace(), "r0": 0.4, "life": 4.6})))
	return SPELL + 0.6
func _a_mira_candles() -> float:        # it is somebody's birthday, it always is. Walk up to them before they burn down
	_named("mira_candles"); var T := 5.4; var m := 3 + mini(_alive().size() - 1, 3); var a0 := randf() * TAU; var c: Vector3 = target.global_position; candles = range(m).map(func(i): return [_gnd(c + _dir(a0 + i * TAU / m) * 8.5), true]); _act("candles", [candles.map(func(q): return q[0]), T])
	for k in int(T / 0.1): sched(0.1 * k, func():
		for i in candles.size(): if candles[i][1] and _alive().any(func(p): return Vector2(p.global_position.x - candles[i][0].x, p.global_position.z - candles[i][0].z).length() < 2.7): candles[i][1] = false; _act("puff", [i]); if candles.all(func(q): return not q[1]): _act("hush"))
	_beat(0.8, T - 0.6, func(i): _wheel(20, 7.5, i * 0.31)); _beat(1.3, T - 0.6, func(i): _volley(5 + i % 2, 0.7, 11.0), 1.2)
	sched(T, func():
		for q in candles: if q[1]: _act("bang", [q[0]]); _ring(q[0], 24.0, 15.0, 13.0); _v({"f": "ring", "at": q[0] + Vector3.UP * 1.1, "u": _dir(q[0].x), "n": _many(18), "s": 8.0, "r0": 1.0, "life": 4.0})
		candles.clear(); _act("candles", [[], 0.0]))
	return T + 1.4
func _a_mira_pinata() -> float:     # it is full, it is heavy, and everybody else has had a go already
	_named("mira_pinata"); var gap := lerpf(2.05, 1.75, rush)
	for w in 4: _then(0.2 + gap * w, func():
		var two := w == 3; for k in (2 if two else 1): var q := _place(k, 5.0, 8.0); _act("hangs", [q, 1.15]); _tele(q, 5.4, 1.15, 24.0); sched(1.15, func():
			_act("bang", [q]); for r in 3: _v({"wait": 0.16 * r, "f": "ring", "at": _hip(q), "u": _dir(r * 0.21 + w), "n": _many(20), "star": 5.0, "amp": 0.35, "s": (9.5 - 1.6 * r) * _pace(), "r0": 1.0, "life": 4.5})
			if two: _ring(q, 24.0, 14.0, 13.0)))
	_beat(0.9, gap * 4.0, func(i): _volley(4 + i % 2, 0.7, 10.0), 1.0); return gap * 4.0 + 0.7
func _a_mira_limbo() -> float:      # low ones you jump over. High ones you do not
	_named("mira_limbo"); var u := _flat(position); var gap := lerpf(1.2, 0.95, rush); var rows := [0, 1, 0, 0, 1, 1, 0]; if randf() < 0.5: rows = [1, 0, 0, 1, 0, 1, 0]
	for i in rows.size(): _then(0.3 + gap * i, func():
		var d := -u if i % 4 == 3 else u; _act("bar", [rows[i], center()]); if rows[i] == 0: _knee(d, 27, 1.25, 12.0, {"look": Barrage.PIXEL})
		else: var v := 12.0 * _pace(); var to := _gnd(target.global_position); var q := to - d * 27.0; _v({"f": "wall", "at": Vector3(q.x, to.y + 2.75, q.z), "u": d, "n": 27, "step": 1.25, "h": 2, "up": 1.3, "s": v, "life": 54.0 / v, "size": 0.7, "look": Barrage.STAR}))
	_beat(1.6, gap * rows.size(), func(i): _bomb(_place(1, 5.0, 9.0), 3.0, 1.1, 8, 16.0), 1.4); return gap * rows.size() + 2.2
func _a_mira_ball() -> float:       # it turns, and then it turns the other way. Walk along with the light
	_named("mira_ball"); var q := _place(1, 7.0, 9.0); var way := _side(); var arms := 5 if heat > 0.3 else 4; var a := [randf() * TAU]; _act("ball", [q, SPELL + 0.4])
	_beat(0.13, SPELL, func(i): a[0] += way * 0.075 * (1.0 if i * 0.13 * _slack() < SPELL * 0.5 else -1.0); _v({"f": "ring", "at": _hip(q), "u": _dir(a[0]), "n": arms, "s": 9.5 * _pace(), "r0": 1.6, "life": 5.0, "look": Barrage.STAR, "size": 0.62}), 0.8)
	_beat(1.15, SPELL, func(i): _volley(3 + i % 2, 0.6, 10.5), 1.0); _beat(1.9, SPELL, func(_i): _tele(_place(0, 0.0, 0.0), 3.4, 1.05, 18.0), 1.6); return SPELL + 1.0
func _a_mira_balloons() -> float:   # they hang about, and then somebody has a needle. From the outside to the inside
	_named("mira_balloons"); var gap := lerpf(2.5, 2.2, rush)
	for w in 3: _then(0.1 + gap * w, func():
		var c: Vector3 = target.global_position; var a := randf() * TAU; var n := 5 + _many(6)
		for k in n: var r := 15.0 - 9.5 * k / n; var q := _hip(c + _dir(a + k * 2.4) * r); var t := 1.1 + 1.1 * k / n; _v({"f": "list", "at": q, "p": PackedVector3Array([q]), "q": PackedVector3Array([Vector3.UP]), "s": 0.25, "r0": 0.0, "life": t, "size": 1.5, "look": Barrage.PEARL}); sched(t, func(): _act("pop", [q - Vector3.UP * 1.5]); _v({"f": "ring", "at": q, "u": _dir(k * 0.7), "n": _many(12), "s": 7.5 * _pace(), "r0": 0.5, "life": 3.6})))
	_beat(1.2, gap * 3.0, func(i): _volley(6 + i % 2, 1.0, 9.5), 1.2); return gap * 3.0 + 1.0
func _a_mira_bottle() -> float:     # whoever it points at. It always points at you, and at whoever stands behind it
	_named("mira_bottle"); var gap := lerpf(1.5, 1.25, rush); var q := _place(1, 4.0, 6.0); var side := _side()
	for w in 5: _then(0.3 + gap * w, func():
		var d: Vector3 = target.global_position + target.velocity * 0.3 - q; d.y = 0.0; d = d.normalized() if d.length() > 0.5 else _way(); _act("spin", [q]); for k in 2: _line(q, d * (1.0 - 2.0 * k), 34.0, 2.9, 1.05, 22.0)
		_line(q, d.rotated(Vector3.UP, side * (0.5 + 0.18 * (w % 3))), 34.0, 1.6, 1.05, 18.0)
		sched(1.05, func(): for k in range(1, 7): _v({"f": "ring", "at": _hip(q + d * k * 5.0), "u": d.cross(Vector3.UP), "n": 2, "s": 6.5 * _pace(), "r0": 0.6, "life": 4.0})))
	_beat(0.75, gap * 5.0, func(i): _wheel(15, 7.5, i * 0.33), 1.0); return gap * 5.0 + 0.9
func _a_mira_toast() -> float:      # two glasses, one from each side, and they meet exactly where you are. Mind the splash
	_named("mira_toast"); var gap := lerpf(2.2, 1.9, rush)
	for w in 3: _then(0.2 + gap * w, func():
		var c: Vector3 = target.global_position; var u := _way(); var doors := _doors(19); for k in 2: _sheet(u * (1.0 - 2.0 * k), 19, 1.9, 13.0, doors if k == 0 else doors.map(func(g): return 18 - g), {"to": c, "life": 27.0 / (13.0 * _pace())})
		var t := 27.0 / (13.0 * _pace()); _tele(_gnd(c), 4.2, t, 24.0); sched(t, func(): _act("word", [c + Vector3.UP * 3.0, "Cheers!"]); _act("pop", [_gnd(c)]); _ring(_gnd(c), 26.0, 14.0, 14.0); for s in [1.0, -1.0]: _v({"f": "ring", "at": _hip(c), "u": u.cross(Vector3.UP) * s, "n": _many(13), "arc": 2.0, "s": 8.5 * _pace(), "r0": 1.0, "life": 4.5})))
	_beat(0.9, gap * 3.0, func(i): _wheel(12, 7.0, i * 0.4), 1.2); return gap * 3.0 + 1.6
func _last() -> float:         # nobody leaves before the last song, and it is a long one
	_named("mira_song"); candles.clear(); _act("candles", [[], 0.0]); var way := _side(); _beat(1.0, 7.0, func(i): _ring_in(28, 8.0, way * i * 0.7)); _beat(0.17, 7.0, func(i): _wheel(3, 10.0, -way * i * 0.17, {"h": 2, "all": heat > 0.4}))
	for i in 3: _then(1.4 + 2.0 * i, func(): var q := _place(0, 0.0, 1.0); _leap(q, 1.0); _tele(q, 5.0, 1.0, 24.0); sched(1.0, func(): _act("pop", [q])))
	return 7.6

func on_act(k: String, a: Array) -> void:
	match k:
		"pop": _pop(a[0] + Vector3.UP * 1.5, 26, 12.0); Sfx.at("burst", a[0], 0.0, 1.1); Fx.I.add_shake(0.2); doll.arm.r = 1.0
		"kick": Sfx.at("thwack", position, -4.0, 1.3); for g in guests: if is_instance_valid(g): g.atk = 1.0; Fx.shell(g.global_position + Vector3.UP, 1.6, me().c, 0.3, true)
		"conga": guests_t = a[0]; steps_m = [position]; for i in 5: _later(0.05 * i, func(): var g := Rig.new().build("tourist", [Color("3fb8a8"), Color("ff8a3d"), Color("8a6ae0"), Color("ffc93d"), Color("ff6fc8")][i], Color("e8dcc0"), Color("e8a890"), Color("ff5ce1"), 1.25); g.top_level = true; add_child(g); g.global_position = position; guests.append(g))      # one a frame
		"hangs": var n := _prop("pinata", a[0] + Vector3.UP * 5.0); n.rotation.y = a[0].x; _stay(n, a[1]); Fx.beam(a[0] + Vector3.UP * 7.0, a[0] + Vector3.UP * 26.0, Color("fffdf2"), 0.12, a[1]); Sfx.at("swing", a[0], -4.0, 0.7)
		"bar": Fx.word(a[1] + Vector3.UP * 3.0, Loc.t("Down!") if a[0] else Loc.t("Jump!"), Color("ffe45c") if a[0] else Color("7df0ff"), true, 0.9); Sfx.at("chime", a[1], -4.0, 0.8 if a[0] else 1.3)
		"ball": _stay(_prop("ball", a[0] + Vector3.UP * 4.5), a[1]); Fx.beam(a[0] + Vector3.UP * 5.0, a[0] + Vector3.UP * 26.0, Color("c9d1e0"), 0.1, a[1]); Sfx.at("chime", a[0], 0.0, 1.2)
		"spin": Fx.shell(a[0] + Vector3.UP * 0.3, 3.0, Color("8dff7a"), 0.6, true); Sfx.at("swing", a[0], -2.0, 1.5)
		"frame": _stay(Combat.I._tele_node(a[0], a[1], Color("ffd23f")), a[2]); Sfx.at("chime", a[0], -2.0, 1.0 + 0.12 * (9.0 - a[1])); for i in 4: var q: Vector3 = a[0] + _dir(i * PI * 0.5 + PI * 0.25) * a[1]; Fx.beam(q, q + Vector3.UP * 4.0, Color("fffdf2"), 0.4, a[2])
		"flash": Fx.light(a[0] + Vector3.UP * 4.0, Color.WHITE, 9.0, 30.0, 0.35); Fx.shell(a[0], a[1], Color.WHITE, 0.3, true); Sfx.at("slot", a[0], 2.0, 0.7); Sfx.at("lady_wipe", a[0], -10.0, 1.6); doll.act = 6; doll.act_t = 0.0
		"guns":
			for q in a[0]:
				var n := _prop("gun", q); var o: Vector3 = a[1] - q; n.rotation.y = atan2(-o.x, -o.z); _stay(n, a[2] + 0.5)
		"mode":
			super(k, a); if a[0] == "": _snuff()
		"re":
			if close_by(): Game.ui.talk.card("RE: ".repeat(a[0]) + Loc.t("Reply All")); Sfx.play("pickup", -8.0, 1.0 + 0.1 * a[0])
			for q in a[1]: Fx.beam(q, q + Vector3.UP * 3.0, Color("ff9ad8"), 0.5, 0.6); Fx.light(q, Color("ff9ad8"), 2.0, 6.0, 0.5)
		"candles":
			_snuff(); for q in a[0]:
				candle_n.append([_prop("cake", q), Combat.I._tele_node(q, 2.7, Color("ffd23f"))])
		"puff": if a[0] < candle_n.size(): var l: Array = candle_n[a[0]]; if is_instance_valid(l[0]): Fx.smoke(l[0].global_position + Vector3.UP * 3.0, Color(0.9, 0.9, 0.95), 8, 1.2); Sfx.at("lady_bell", l[0].global_position, 0.0, 1.0 + 0.2 * a[0]); for n in l: if is_instance_valid(n): n.queue_free()
		"bang": _pop(a[0] + Vector3.UP * 2.0, 20, 11.0); Fx.shell(a[0], 5.0, Color("ffc93d"), 0.4, true); Sfx.at("boom", a[0], -2.0, 1.2)
		_: super(k, a)
static func shape(k: String) -> ArrayMesh:
	if shapes.has(k): return shapes[k]
	var m := Mk.new()
	match k:
		"gun": m.cyl(Vector3(0, 0.45, 0), 0.9, 0.7, 0.9, Color("8a6ae0"), 10); m.at(Vector3(0, 1.1, 0), Vector3(-1.05, 0, 0)); m.cyl(Vector3(0, 0.7, 0), 0.5, 0.75, 2.2, Color("ff6fc8"), 12); m.cyl(Vector3(0, 1.75, 0), 0.8, 0.8, 0.25, Color("ffc93d"), 12)
		"pinata": m.box(Vector3(0, 0, 0), Vector3(1.3, 1.3, 2.4), Color("ff6fc8")); m.box(Vector3(0, 0.3, 0), Vector3(1.34, 0.3, 2.44), Color("ffc93d")); m.box(Vector3(0, -0.3, 0), Vector3(1.34, 0.3, 2.44), Color("2ec8e8")); m.box(Vector3(0, 1.1, -1.1), Vector3(0.8, 1.5, 0.8), Color("8dff7a")); m.box(Vector3(0, 1.5, -1.6), Vector3(0.7, 0.6, 0.9), Color("ff5a5f")); for x in [-0.45, 0.45]: for z in [-0.8, 0.8]: m.box(Vector3(x, -1.1, z), Vector3(0.35, 1.1, 0.35), Color("ffc93d"))
		"ball": m.ball(Vector3.ZERO, Vector3.ONE * 1.5, Color("dfe6f2"), 12, 8); m.cyl(Vector3(0, 1.5, 0), 0.3, 0.3, 0.3, Color("8a6ae0"), 8); for i in 14: m.ball(Vector3(sin(i * 2.4) * 1.3, cos(i * 1.1) * 0.9, cos(i * 2.4) * 1.3), Vector3.ONE * 0.28, [Color("ff6fc8"), Color("ffc93d"), Color("2ec8e8")][i % 3], 6, 4)
		"cake": m.cyl(Vector3(0, 0.35, 0), 1.5, 1.4, 0.7, Color("fff4f8"), 14); m.cyl(Vector3(0, 0.75, 0), 1.42, 1.42, 0.12, Color("ff9ad8"), 14); m.cyl(Vector3(0, 1.7, 0), 0.22, 0.2, 1.9, Color("2ec8e8"), 8); m.ball(Vector3(0, 2.95, 0), Vector3(0.2, 0.42, 0.2), Color("ffc93d"), 7, 5)
	shapes[k] = m.mesh(); return shapes[k]
func _prop(k: String, q: Vector3) -> MeshInstance3D: var n := MeshInstance3D.new(); n.mesh = shape(k); n.material_override = Props.paint(); n.top_level = true; add_child(n); n.global_position = q; return n
func _stay(n: Node3D, secs: float) -> void: props_m.append([n, secs])
func _pop(q: Vector3, n: int, sp: float) -> void: for i in Fx.many(n): Fx.p(q, (Fx.rv() + Vector3.UP * 0.9) * sp * randf_range(0.4, 1.0), Barrage.TINT[[6, 1, 5, 8, 14][i % 5]], randf_range(1.4, 2.6), 0.22, 0.16, 5.0, 2.2, 0.0, 0.0, 1.0, randf_range(-9, 9))

# ------------------------------------------------------------------ what everybody sees
func _aside(dt: float) -> void:
	for i in range(props_m.size() - 1, -1, -1): props_m[i][1] -= dt; if props_m[i][1] <= 0.0: if is_instance_valid(props_m[i][0]): props_m[i][0].queue_free()
	props_m = props_m.filter(func(q): return q[1] > 0.0 and is_instance_valid(q[0]))
	if randf() < dt * 5.0: Fx.p(center() + Fx.rv() * 1.6 + Vector3.UP * 1.5, Vector3(0, -0.6, 0), Barrage.TINT[[6, 1, 5][randi() % 3]], 1.6, 0.16, 0.1, 1.0, 1.0, 0.0, 0.0, 1.0, 5.0)
	if guests.is_empty(): return
	guests_t -= dt; if steps_m.is_empty() or steps_m[-1].distance_to(position) > 0.3: steps_m.append(position); if steps_m.size() > 60: steps_m = steps_m.slice(-60)
	for i in guests.size():
		var g: Rig = guests[i]; var at: Vector3 = steps_m[maxi(steps_m.size() - 1 - (i + 1) * 7, 0)]; var o := at - g.global_position; var b := absf(sin(bt * 7.0 + i * 0.5)) * 0.5; o.y = 0.0
		g.global_position = Vector3(at.x, World.I.height(at.x, at.z, at.y) + b, at.z).lerp(g.global_position, exp(-dt * 10.0)); if o.length() > 0.02: g.rotation.y = lerp_angle(g.rotation.y, atan2(-o.x, -o.z), 1.0 - exp(-dt * 8.0))
		g.animate(dt, 7.0, true)
	if guests_t <= 0.0: for g in guests: Fx.smoke(g.global_position + Vector3.UP, Color(0.95, 0.85, 0.9), 4, 1.4); g.queue_free()
	if guests_t <= 0.0: guests.clear()
func _shell(dt: float) -> void:
	## The crab has always wanted to be a DJ. It hops from claw to claw at her side, and never misses a beat.
	var k := CRAB; var to := position + Basis(Vector3.UP, yaw) * Vector3(3.6, 0, 1.4); var was := dj
	if dj == Vector3.ZERO: dj = position
	var o := to - dj; o.y = 0.0; dj += o * (1.0 - exp(-dt * 3.0)); dj.y = World.I.height(dj.x, dj.z, dj.y)
	dj_yaw = lerp_angle(dj_yaw, yaw, 1.0 - exp(-dt * 3.0)); var s := sin(bt * 7.0); root.top_level = true; root.global_transform = Transform3D(Basis(Vector3.UP, dj_yaw) * Basis(Vector3.BACK, s * 0.12).scaled(Vector3.ONE * k), dj + Vector3.UP * absf(s) * 0.35)
	var run := clampf(Vector2(dj.x - was.x, dj.z - was.z).length() / maxf(dt, 0.001) * 0.12, 0.25, 1.0); for q in 6: nodes["leg%d" % q].rotation = Vector3(0, sin(bt * 14.0 + q * 2.1) * 0.35 * run, maxf(s, 0.0) * 0.3 * (1 if q % 2 else -1))
	nodes.clawl.rotation = Vector3(0.5 + 0.7 * maxf(s, 0.0), 0.35, 0); nodes.clawr.rotation = Vector3(0.5 + 0.7 * maxf(-s, 0.0), -0.35, 0)
