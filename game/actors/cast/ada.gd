extends Persona
## ADA, THE NIGHT SHIFT. She has one word for everything, and everything does as it is told: what flies stops, turns round, or was never there. The rest she
## does with what lies about down there: punch cards, tape, a bell, a stack that was fine yesterday. She is quick when she wants to be. She mostly does not.
## Her story is in core/tales/ada.gd.

var hold_t := 0.0              # for so long her word counts, see "time"
var nap_t := 0.0               # asleep. Everything hurts her more
var bits: Array = []           # what stands around: [node, what it is, seconds, how long, what else there is to know]
var wide := 0.0                # both arms up
static var SHAPES := {}

func _init() -> void: who = "ada"; split = 1.0; fast = 8.0; near_r = [8.0, 14.0]; cards = {"ada_no": "No.", "ada_fold": "Do Not Fold", "ada_reels": "Forty Years of Tape", "ada_hour": "Five Past Four", "ada_temp": "TEMPORARY", "ada_stack": "That Stack Was Fine",
	"ada_lull": "Lullaby for One", "ada_undo": "That Never Happened", "ada_punch": "Punch In", "ada_coffee": "Black, No Sugar", "ada_fine": "No. No. No. Fine.", "ada_mail": "Unanswered Mail", "more": "One More Hour"}

func _dress() -> void:
	var m := Mk.new(); var blue := Color("3f97c6"); m.cyl(Vector3(0, -0.005, 0), 0.094, 0.1, 0.19, blue, 10); m.cyl(Vector3(0, 0.095, 0), 0.106, 0.106, 0.02, Color("bfe4f2"), 10); m.cyl(Vector3(0, 0.104, 0), 0.086, 0.086, 0.008, Color("2a1c14"), 10); m.cyl(Vector3(0, -0.095, 0), 0.1, 0.1, 0.014, blue.darkened(0.25), 10)
	m.at(Vector3(0.115, 0, 0), Vector3(PI * 0.5, 0, 0)); m.torus(Vector3.ZERO, 0.055, 0.017, blue, 10, 4); m.at(); for z in [-1.0, 1.0]: Guise.word(m, "NO", Vector3(0, -0.005, z * 0.092), 0.02, Color("fff3df"), Vector3(0, PI if z < 0.0 else 0.0, 0), 0.02)
	var n := _held(m, 0.0); n.position = Vector3(0, -0.36, -0.12)
	var p := Mk.new(); for k in 4: p.at(Vector3((k - 1.5) * 0.05, 0, 0.012 * k), Vector3(0, 0, (1.5 - k) * 0.22)); p.box(Vector3(0, 0.16, 0), Vector3(0.24, 0.42, 0.01), Color("efe0b4") if k % 2 else Color("f7ecc9")); for q in 4: p.box(Vector3(-0.06 + 0.04 * ((q * 3 + k) % 4), 0.05 + q * 0.08, -0.008), Vector3(0.02, 0.04, 0.006), Color("3a3020"))
	var c := MeshInstance3D.new(); c.mesh = p.mesh(); c.material_override = doll.mat; c.position = Vector3(0, -0.36, -0.05); doll.parts.forel.add_child(c)
func _come() -> void: Sfx.at("bell", position, -2.0, 0.6); for i in 10: Fx.p(center() + Fx.rv() * 2.5, Vector3(randf_range(-2, 2), 3.0, randf_range(-2, 2)), Color("efe0b4"), 1.6, 0.35, 0.2, 5.0, 1.0, 0.0, 0.0, 1.0, randf_range(-5, 5))
func _go() -> void: _let_be()
func _exit_tree() -> void: super(); _let_be(); if Barrage.I: Barrage.I.rate = 1.0
func _let_be() -> void:
	## Whatever she has said does not count any more.
	hold_t = 0.0; nap_t = 0.0; if Barrage.I: Barrage.I.rate_to = 1.0
	for b in bits: if is_instance_valid(b[0]): b[0].queue_free()
	bits.clear()
func armor_at(p: Vector3) -> float: return super(p) * (1.7 if nap_t > 0.0 else 1.0)
func _move(dt: float) -> void:
	if nap_t > 0.0 and leap.is_empty() and not mode in ["brace", "charge"]: vel = Vector3.ZERO; return
	fast = 8.0 if phase == 1 else 16.0; super(dt)
func _no(k := "") -> void: _act("no", [k])
func _time(rate: float, secs: float) -> void: _act("time", [rate, secs])      # how fast everything flies from now on. 0 it hangs there, below that it goes home

# ------------------------------------------------------------------ while she would rather not
func _a_ada_no() -> float:      # everything stops on her word, and goes on on her word. In between you can walk, and one place is not to be stood on
	_named("ada_no")
	for w in 2:
		var t0 := 3.5 * w; for i in 5: _then(t0 + 0.4 + 0.35 * i, func(): _wheel(12, 8.0 - 1.4 * (i % 2), i * 0.21 + w, {"life": 4.2, "look": Barrage.PEARL if i % 2 else Barrage.CROSS}))
		for q in 3: _then(t0 + 0.8 + 0.5 * q, func(): _volley(7 + q % 2, 1.15, 10.0)); _then(t0 + 2.1, func():
			_no(); _time(0.0, 1.15); _tele(_place(0, 0, 0), 4.2, 1.15, 14.0)
			var l := []; for k in _many(14): l.append(target.center() + _way() * randf_range(7.0, 14.0))      # and she sticks a few more in between while nothing moves
			_let_go(l, func(_x, _k): return _way(), 6.5, {"look": Barrage.PAGE, "c": 2, "c2": 1})); _then(t0 + 3.4, func(): _volley(8, 1.2, 10.5))
	return 7.2
func _a_ada_fold() -> float:    # card after card, and the hole is always a little further along. Go with it
	_named("ada_fold"); var c: Vector3 = target.global_position; var u := _flat(position); var n := 24; var g := [n / 2 - 1.0 + 3.0 * _side(), _side()]; var w := 2 if heat > 0.7 else 3 if heat > 0.4 else 5
	_beat(0.85, 6.4, func(i):
		if g[0] < 4.0 or g[0] > n - 8.0: g[1] = -g[1]
		if i > 0: g[0] += g[1] * randi_range(2, 3)
		_act("flick"); _sheet(u, n, 1.5, 9.5, range(int(g[0]), int(g[0]) + w), {"h": 2, "up": 1.5, "look": Barrage.PAGE, "c": 2, "c2": 1, "to": c}))
	_beat(0.55, 6.0, func(i): _volley(10 + 2 * (i % 2), 1.15, 11.0), 0.9); _beat(1.5, 6.0, func(i): _sheet(u.cross(Vector3.UP) * (1.0 if i % 2 else -1.0), 15, 3.4, 8.5, [], {"h": 1, "look": Barrage.PEARL}), 0.8); return 6.8
func _a_ada_reels() -> float:   # two reels with the tape between them, right through where you stand. Walk round with it
	_named("ada_reels"); var c := _gnd(target.global_position - _flat(position) * 4.0); var a0 := randf() * TAU; var way := _side(); var turn := 0.62 * way; var r := 11.0; _act("reels", [c, a0, turn, r, 6.6])
	_beat(0.5, 5.6, func(i): var a: float = a0 + turn * (0.6 + 0.5 * _slack() * i + 0.95); _line(_gnd(c + _dir(a) * r * 1.5), -_dir(a), r * 3.0, 1.6, 1.0, 10.0), 0.6)
	_beat(0.16, 5.8, func(i): var a: float = a0 + turn * (0.8 + 0.16 * _slack() * i); for q in [-1.0, 1.0]: _v({"f": "ring", "at": c + _dir(a) * r * q + Vector3.UP * 1.1, "u": _dir(way * -i * 0.33), "n": _many(6), "s": 7.5 * _pace(), "r0": 1.6, "life": 3.6, "c": 1 if q > 0.0 else 12}), 0.8); _beat(1.1, 5.4, func(i): _volley(10 + 2 * (i % 2), 1.15, 10.5), 1.3); _beat(0.95, 5.8, func(i): _wheel(18, 7.5, i * 0.3, {"look": Barrage.PEARL}), 1.0); return 6.8
func _a_ada_hour() -> float:    # the hand goes round and you go in front of it. When it is full the bell rings: jump
	_named("ada_hour"); var c := _gnd(target.global_position - _flat(position) * 6.5); var a0 := atan2(target.global_position.x - position.x, target.global_position.z - position.z) + PI * 0.5; var gap := 0.44; var way := _side(); _act("clock", [c, a0, way, 0.95 + gap * 12.0])
	for i in 13: _then(gap * i, func():
		var a: float = a0 + way * i * TAU / 12.0; for q in 2: _line(c, _dir(a + q * PI), 30.0, 1.8, 1.0, 16.0)
		_wheel(8, 7.0, i * 0.31, {"look": Barrage.PEARL}); var q := c + _dir(a + way * 0.9) * 21.0; q.y = _mouth().y; _v({"f": "ring", "at": q, "u": (c - q) * Vector3(1, 0, 1), "arc": 1.4, "n": _many(4), "s": 7.5 * _pace(), "r0": 0.4, "life": 5.0}))
	_then(1.0 + gap * 12.0, func(): _act("bell"); _ring(c, 40.0, 16.0, 15.0); _v({"f": "ring", "at": c + Vector3.UP * 1.1, "u": _way(), "n": _many(34), "s": 7.5 * _pace(), "r0": 1.0, "life": 5.0})); return 2.0 + gap * 12.0
func _a_ada_temp() -> float:    # wherever you have stood she puts up a label, and then it holds nothing. Never turn round
	_named("ada_temp"); _beat(0.5, 5.8, func(i):
		var q := _place(i * 2, 0, 0) if i % 3 == 2 else _gnd(target.global_position); var t := 1.2; _act("label", [q, t]); _tele(q, 3.4, t, 16.0); _v({"wait": t, "f": "ring", "at": q + Vector3.UP * 1.1, "u": _way(), "n": _many(6), "s": 6.5 * _pace(), "r0": 0.8, "life": 4.0, "look": Barrage.PIXEL, "c": 12, "c2": 1}), 0.5)
	_beat(1.0, 5.6, func(i): _wheel(22, 7.0, i * 0.31), 1.0); _beat(1.2, 5.4, func(i): _volley(10 + 2 * (i % 2), 1.15, 10.5), 1.3); return 6.8
func _a_ada_stack() -> float:   # a stack higher than a house, and it falls your way. Out to the side, and mind what slides out of it
	_named("ada_stack"); var a0 := randf() * TAU; for w in 4: _then(0.3 + 1.6 * w, func():
		var p := _gnd(target.global_position + _dir(a0 + w * 1.9) * 13.0); var d := _flat(p); var s := d.cross(Vector3.UP); var t := 1.25; _act("stack", [p, d, t]); _line(p, d, 27.0, 3.0, t, 24.0)
		for k in 5: for q in [-1.0, 1.0]: _then(t + 0.05 * k, func(): _v({"f": "ring", "at": _gnd(p + d * (3.0 + 5.0 * k)) + Vector3.UP * 1.1, "u": s * q + d * 0.3, "n": _many(5), "arc": 1.7, "s": 6.0 * _pace(), "r0": 1.2, "life": 5.0, "look": Barrage.PAGE, "c": 2, "c2": 1})))
	_beat(0.95, 5.8, func(i): _wheel(20, 7.5, i * 0.3), 1.2); _beat(1.3, 5.6, func(i): _volley(10 + 2 * (i % 2), 1.15, 10.5), 1.5); return 7.4

# ------------------------------------------------------------------ once she is awake
func _a_ada_lull() -> float:    # she plays it for herself, and it works. Now is your chance, but the alarm is set
	_named("ada_lull"); _beat(0.5, 2.5, func(i):
		_act("note", [[0, 4, 7, 12, 7][i % 5]]); if i % 4 == 1: _volley(12, 1.2, 9.5)
		_wheel(24, 5.2, i * 0.29, {"size": 0.7, "look": Barrage.PEARL if i % 2 else Barrage.MOON, "life": 7.0}), 0.4)
	_then(2.9, func(): _act("nap", [2.7]); _time(0.7, 2.6)); _then(4.2, func(): _tele(_gnd(position), 13.0, 1.4, 30.0)); _beat(0.8, 2.6, func(_i): var q: Vector3 = target.center() + _way() * 14.0; _v({"f": "ring", "at": q, "u": _aim(target, q), "arc": 1.5, "n": _many(6), "s": 13.0, "r0": 0.4, "life": 5.0, "look": Barrage.MOON}), 3.1)
	_then(5.6, func(): _act("alarm"); _ring(_gnd(position), 46.0, 17.0, 16.0); for q in 3: _wheel(36, 12.0 - 2.4 * q, q * 0.08)); return 7.6
func _a_ada_undo() -> float:    # it goes off here, here and here. Then she takes it back, and it all happens again the other way round. Right beside her nothing comes home
	_named("ada_undo"); var l := []; var gap := 0.42 * _slack(); var n := 6; for i in n: _then(0.4 + gap * i, func(): var q := _place(i, 4.0, 8.0); l.append(q); _act("step", [q, i, 0.95 + 2.0 * (gap * (n - i) + 0.4)]); _tele(q, 4.3, 0.95, 10.0))
	_beat(0.36, gap * n, func(i): _wheel(16, 8.5 - 1.5 * (i % 2), i * 0.23, {"r0": 4.5}), 0.5); _beat(0.7, gap * n, func(i): _volley(7 + 2 * (i % 2), 1.15, 10.5, {"r0": 4.5}), 0.9); var t := 0.6 + gap * n
	_then(t + 0.4, func(): _no("back"); _time(-0.7, gap * n + 0.4)); for i in n: _then(t + 0.8 + gap * i, func(): if i < l.size(): _tele(l[-1 - i], 4.0, 1.0, 10.0))
	_then(t + 1.0 + gap * n, func(): _volley(12, 1.2, 11.0)); return t + 2.0 + gap * n
func _a_ada_punch() -> float:   # the floor is a card and she punches it. Stand in one of the holes
	_named("ada_punch"); var c := _gnd(target.global_position); var way := randi_range(1, 3); for w in 3: _then(0.2 + 2.1 * w, func():
		var free := []; var t := 1.7; for i in 7: for j in 7:
			var q := _gnd(c + Vector3((i - 3) * 8.0, 0, (j - 3) * 8.0)); if Vector2(q.x - arena.x, q.z - arena.z).length() > arena_r: continue
			if posmod(i + j * 2 + w * way, 4) == 0: free.append(q)
			else:
				_tele(q, 4.75, t, 17.0); if randf() < 0.12: _v({"wait": t, "f": "ring", "at": q + Vector3.UP * 1.1, "u": _way(), "n": _many(8), "s": 7.0 * _pace(), "r0": 0.6, "life": 4.0, "look": Barrage.PAGE, "c": 2, "c2": 1})      # what was punched out has to go somewhere
		_act("holes", [free, t]); _then(t, func(): _act("punch"); _wheel(26, 8.0, w * 0.3)))
	_beat(1.2, 6.0, func(i): _volley(10 + 2 * (i % 2), 1.15, 10.0), 1.0); _beat(1.3, 5.6, func(i): _wheel(18, 7.0, i * 0.27, {"look": Barrage.PEARL}), 0.8); return 6.6
func _a_ada_coffee() -> float:  # she can be this quick. She just does not see the point. What she spills stays hot for a while
	_named("ada_coffee"); _act("sip"); var gap := 1.75; for w in 4: _then(0.6 + gap * w, func():
		var d := _flat(position); _run(d, 0.75, 24.0, 0.9)
		_beat(0.07, 0.72, func(_i): var s := d.cross(Vector3.UP); _let_go([-1.0, 1.0].map(func(q): return _gnd(position) + s * q * 1.1 + Vector3.UP * 1.1), func(_x, k): return s * (k * 2.0 - 1.0), 0.7, {"life": 3.2, "c": 12, "c2": 0, "look": 0, "size": 0.75}), 0.92)
		_then(1.68, func(): _wheel(24, 8.5, w * 0.4); _volley(9, 1.2, 10.0)))
	return 0.6 + gap * 4.0
func _a_ada_fine() -> float:    # she goes through the places one by one. Only one of them is all right
	_named("ada_fine"); for w in 2: _then(3.5 * w, func():
		var c := _gnd(target.global_position); var a0 := randf() * TAU; var l := []; for k in 4: l.append(_gnd(c + _dir(a0 + k * TAU / 4.0) * 7.0))
		for k in 3: _then(0.1 + 0.38 * k, func(): _act("no", ["", l[k]]); _tele(l[k], 4.6, 2.9 - 0.38 * k, 0.0))
		_then(1.25, func():
			var f: Vector3 = l[3]; _act("fine", [f, 1.9]); for i in 7: for j in 7: var q := _gnd(c + Vector3((i - 3) * 6.4 + 3.2 * (j % 2), 0, (j - 3) * 6.0)); if q.distance_to(f) > 8.4: _tele(q, 4.3, 1.9, 24.0)))
	_beat(0.75, 6.4, func(i): _volley(10 + 2 * (i % 2), 1.15, 9.5), 0.6); _beat(0.95, 6.2, func(i): _wheel(22, 7.0, i * 0.3, {"look": Barrage.PEARL}), 0.8); return 7.0
func _a_ada_mail() -> float:    # she has never opened them. They pile up in the air around you, until she clears the desk
	_named("ada_mail"); _beat(1.45, 6.0, func(i):
		var c: Vector3 = target.center(); var l := []; var n := _many(34); for k in n: var a: float = k * 2.4 + i; l.append(c + _dir(a) * lerpf(3.8, 19.0, float(k) / n) + Vector3.UP * randf_range(-0.2, 0.2))
		var u := _way(); _let_go(l, func(_x, _k): return Vector3.UP, 0.05, {"life": 1.46, "look": Barrage.PAGE, "c": 2, "c2": 0, "size": 0.62}); _then(1.4, func(): _act("no" if i % 2 else "flick", [""]); _let_go(l, func(_x, _k): return u, 8.0 * _pace(), {"look": Barrage.PAGE, "c": 2, "c2": 0, "size": 0.62})), 0.4)
	_beat(1.15, 6.2, func(i): _volley(10 + 2 * (i % 2), 1.15, 10.0), 1.0); _beat(1.15, 6.0, func(i): _wheel(20, 7.5, i * 0.3), 1.2); return 7.2
func _last() -> float:          # everything she knows, on one word: stop, back, go. And then she is out of coffee
	_named("more"); _beat(0.24, 2.2, func(i): _wheel(12, 8.0, i * 0.2); _wheel(8, 6.0, -i * 0.17, {"look": 0, "c": 0})); _then(2.6, func(): _no(); _time(0.0, 1.1); _tele(_place(0, 0, 0), 5.0, 1.1, 20.0)); _then(3.7, func(): _no("back"); _time(-1.0, 1.3)); _then(5.0, func(): _no("go"); _time(1.5, 2.2))
	_beat(0.5, 1.8, func(i): var q := _place(i, 2.0, 6.0); _act("label", [q, 1.0]); _tele(q, 4.0, 1.0, 18.0), 5.0); _then(7.2, func(): _act("bell"); _ring(_gnd(position), 50.0, 16.0, 16.0)); _then(7.6, func(): _act("nap", [2.6])); return 9.8

# ------------------------------------------------------------------ what everybody sees
func on_act(k: String, a: Array) -> void:
	match k:
		"no":
			var at: Vector3 = center() + Vector3.UP * 3.2 if a.size() < 2 else a[1] + Vector3.UP * 2.0; Fx.word(at, Loc.t({"back": "No. Back.", "go": "NO."}.get(a[0], "No.")), Color("fff0d2"), true, 1.3); wide = 1.0
			Sfx.at("deny", center(), 2.0, 0.7); if a.size() < 2: Sfx.at("thud", center(), 2.0, 0.5); Fx.shell(center(), 26.0, Color("fff0d2", 0.7), 0.5, true); Fx.shell(center(), 9.0, me().c, 0.3)
		"time": hold_t = a[1]; Barrage.here().rate_to = clampf(a[0], -1.5, 1.5)
		"flick": doll.arm.l = 1.0; Sfx.at("lady_page", position, -4.0)
		"note": doll.arm.l = 0.6; Sfx.at("chime", center(), -2.0, 0.6 * pow(2.0, a[0] / 12.0)); Fx.word(center() + Vector3(randf_range(-1.5, 1.5), 2.6, 0), "♪", me().c, true, 1.2)
		"nap": nap_t = a[0]; vel = Vector3.ZERO; _bit("bed", position + Basis(Vector3.UP, yaw) * Vector3(0, 0, 0.5), a[0] + 0.3, yaw); _bit("alarm", position + Basis(Vector3.UP, yaw) * Vector3(2.6, 0, -0.6), a[0] + 0.4, yaw)
		"alarm": nap_t = 0.0; Sfx.at("bell", position, 4.0, 1.7); _later(0.15, func(): Sfx.at("bell", position, 2.0, 1.7)); Fx.word(center() + Vector3.UP * 3.0, Loc.t("I'm up!"), Color("fff0d2"), true, 1.0); Fx.I.add_shake(0.5)
		"bell": Sfx.at("bell", position, 4.0, 0.7); Fx.I.add_shake(0.3)
		"sip": doll.arm.r = 1.0; Sfx.at("drink", position, 0.0); wide = 0.6; Fx.shell(center(), 6.0, Color("b87a45"), 0.4)
		"label": _bit("label", a[0] + _dir(a[0].x * 3.1) * 2.3, a[1]); Sfx.at("slot", a[0], -6.0)
		"stack": _bit("stack", a[0], a[2], a[1]); Sfx.at("crunch", a[0], -2.0, 0.7)
		"reels": for q in [-1.0, 1.0]: _bit("reel", a[0], a[4], [a[0], a[1], a[2], a[3] * q])
		"clock": _bit("clock", a[0], a[3], [a[1], a[2]]); Sfx.at("chime", a[0], -4.0, 0.5)
		"step": _bit("step", a[0], a[2], a[1])
		"fine": Fx.word(a[0] + Vector3.UP * 2.0, Loc.t("...Fine."), Color("8ae04a"), true, 1.5); Sfx.at("chime", a[0], 0.0, 1.2); _mark(a[0], 5.0, a[1])
		"holes": for q in a[0]: _mark(q, 3.0, a[1])
		"punch": Sfx.at("clang", position, 0.0, 0.8); Fx.I.add_shake(0.4)
		"phase": super(k, a); _let_be()
		"mode": super(k, a); if a[0] == "": _let_be()      # she has stopped, so nothing of hers is still to be obeyed
		_: super(k, a)
func _mark(q: Vector3, r: float, t: float) -> void: bits.append([Combat.I._tele_node(q, r, Color("6dff8a")), "mark", 0.0, t, null])
func _bit(k: String, q: Vector3, t: float, more = null) -> void:
	var n := MeshInstance3D.new(); n.mesh = _build_bit(k); n.material_override = rig.mat; n.top_level = true; add_child(n); n.global_position = q; bits.append([n, k, 0.0, t, more])
	if k == "label": var l := Label3D.new(); l.font = Kit.font("bold"); l.text = Loc.t("TEMPORARY"); l.font_size = 60; l.outline_size = 0; l.pixel_size = 0.006; l.modulate = Color("2a1c14"); l.position = Vector3(0, 2.62, -0.09); l.rotation = Vector3(0, PI, 0); n.add_child(l)
static func _build_bit(k: String) -> Mesh:
	if SHAPES.has(k): return SHAPES[k]
	var m := Mk.new(); var beige := Color("cfc3a2"); var dark := Color("3a3a34")
	match k:
		"label": m.box(Vector3(0, 1.4, 0), Vector3(0.5, 2.8, 0.5), Color("8d8a80")); m.box(Vector3(0, 0.1, 0), Vector3(1.2, 0.2, 1.2), dark); m.box(Vector3(0, 2.6, -0.02), Vector3(2.5, 0.62, 0.1), Color("ffb03a")); m.box(Vector3(0, 2.95, 0), Vector3(1.6, 0.16, 1.6), dark)
		"stack": for i in 9: m.at(Vector3(sin(i * 2.3) * 0.16, 0.55 + i * 1.1, cos(i * 1.7) * 0.16), Vector3(0, sin(i * 5.1) * 0.12, 0)); m.box(Vector3.ZERO, Vector3(3.4, 1.04, 2.2), [beige, Color("b8a67e"), Color("d8cdb0")][i % 3]); m.box(Vector3(0, 0.1, 1.12), Vector3(1.6, 0.36, 0.05), Color("f7ecc9")); m.box(Vector3(0, 0.1, -1.12), Vector3(1.6, 0.36, 0.05), Color("f7ecc9"))
		"reel": m.at(Vector3(0, 2.4, 0), Vector3(PI / 2, 0, 0)); m.cyl(Vector3.ZERO, 2.0, 2.0, 0.3, Color("8a5a3c"), 20); m.cyl(Vector3(0, -0.06, 0), 1.2, 1.2, 0.4, Color("d8d2c0"), 16); m.cyl(Vector3(0, -0.12, 0), 0.4, 0.4, 0.5, dark, 8); m.at(Vector3(0, 2.4, 0)); for q in 3: var a := q * TAU / 3; m.box(Vector3(cos(a) * 0.8, sin(a) * 0.8, 0.0), Vector3(0.44, 0.44, 0.5), dark)
		"clock": m.cyl(Vector3(0, 0.1, 0), 1.6, 1.6, 0.2, beige, 20); for q in 12: var a := q * TAU / 12; m.at(Vector3(sin(a) * 11.0, 0.14, cos(a) * 11.0), Vector3(0, a, 0)); m.box(Vector3.ZERO, Vector3(0.4 if q % 3 else 0.8, 0.24, 1.6), Color("f7ecc9"))
		"bed": for q in 2: m.box(Vector3((q * 2 - 1) * 1.0, 0.55, 0), Vector3(0.12, 1.1, 1.9), dark)
		"alarm": m.box(Vector3(0, 0.45, 0), Vector3(0.9, 0.9, 0.9), beige); m.at(Vector3(0, 1.5, 0), Vector3(PI / 2, 0, 0)); m.cyl(Vector3.ZERO, 0.6, 0.6, 0.4, Color("d8342e"), 16); m.cyl(Vector3(0, -0.02, 0), 0.5, 0.5, 0.42, Color("fffdf2"), 16); m.at(); for q in [-1, 1]: m.ball(Vector3(q * 0.42, 2.1, 0), Vector3.ONE * 0.26, Color("ffc93d"), 8, 5)
		"step": m.box(Vector3(0, 0.05, 0), Vector3(2.0, 0.06, 3.2), Color("efe0b4")); for q in 10: m.box(Vector3(-0.6 + 0.4 * (q * 3 % 4), 0.09, -1.2 + q * 0.27), Vector3(0.18, 0.03, 0.16), Color("3a3020"))
	if k == "bed": m.box(Vector3(0, 1.05, 0), Vector3(2.0, 0.16, 1.9), Color("6a7a4a"))
	SHAPES[k] = m.mesh(); return SHAPES[k]

func _aside(dt: float) -> void:
	if hold_t > 0.0: hold_t -= dt; if hold_t <= 0.0 and Barrage.I: Barrage.I.rate_to = 1.0
	wide = move_toward(wide, 0.0, dt * 1.6); if wide > 0.0: doll.rot("armr", Vector3(1.5 * minf(wide * 2.0, 1.0), 0, 0.2)); doll.rot("forer", Vector3(0.1, 0, 0))
	var was := nap_t; nap_t = maxf(nap_t - dt, 0.0); doll.seated = nap_t > 0.0; doll.nap = move_toward(doll.nap, 1.0 if nap_t > 0.0 else 0.0, dt * 2.5)
	if nap_t > 0.0 and int(nap_t * 1.8) != int(was * 1.8): Fx.word(center() + Vector3(0.8, 1.6, 0), "z", Color("bff4ff"), true, 1.4)
	if randf() < dt * 5.0 and is_instance_valid(doll.parts.forer): Fx.p(doll.parts.forer.global_position - Vector3.UP * 0.4, Vector3(0, 1.2, 0), Color(1, 1, 1, 0.35), 1.1, 0.12, 0.4)
	var i := 0
	while i < bits.size():
		var b: Array = bits[i]; b[2] += dt; var n: MeshInstance3D = b[0]; var u: float = b[2] / b[3]
		if b[2] > b[3] + (0.12 if b[1] == "stack" else 0.0): _end(b); n.queue_free(); bits.remove_at(i); continue
		match b[1]:
			"mark": n.material_override.set_shader_parameter("prog", u)
			"label": n.scale = Vector3.ONE * smoothstep(0.0, 0.12, u) * 1.1; n.rotation = Vector3(0, atan2(n.position.x - World.I.cam_pos.x, n.position.z - World.I.cam_pos.z), sin(b[2] * 40.0) * 0.06 * smoothstep(0.5, 1.0, u)); if u - dt / b[3] <= 0.0: n.rotation.y = 0.0
			"stack": var d: Vector3 = b[4]; var f := smoothstep(0.35, 1.0, u) if u < 1.0 else 1.0; n.basis = Basis(d.cross(Vector3.DOWN).normalized(), f * f * PI * 0.5) * Basis(Vector3.UP, atan2(-d.x, -d.z)); n.scale = Vector3.ONE * smoothstep(0.0, 0.12, u)
			"reel": var q: Array = b[4]; var a: float = q[1] + q[2] * b[2]; n.position = q[0] + _dir(a) * q[3]; n.position.y = World.I.height(n.position.x, n.position.z, n.position.y); n.rotation = Vector3(0, a, 0); n.scale = Vector3.ONE * smoothstep(0.0, 0.06, u); if q[3] > 0.0: Fx.beam(n.position + Vector3.UP * 2.4, q[0] * 2.0 - n.position + Vector3.UP * 2.4, Color("8a5a3c"), 0.25, 0.06)
			"clock": n.rotation.y = b[4][0]; n.scale = Vector3(1, 1, 1) * smoothstep(0.0, 0.08, u)
			"alarm": n.rotation = Vector3(0, float(b[4]), sin(b[2] * 60.0) * 0.2 if u > 0.85 else 0.0)
			"bed": n.rotation.y = float(b[4])
			"step": n.rotation.y = b[4] * 1.3; n.scale = Vector3.ONE * smoothstep(0.0, 0.06, u)
		n.visible = World.I.cam_pos.distance_to(n.global_position + Vector3.UP * 2.0) > (4.5 if b[1] in ["reel", "stack", "label"] else 0.0)      # nobody wants a reel in their face
		i += 1
func _end(b: Array) -> void:
	var q: Vector3 = b[0].global_position
	match b[1]:
		"label": Fx.debris(q + Vector3.UP * 2.0, Color("8d8a80"), 10, 8.0); Sfx.at("break", q, -8.0)
		"stack": var d: Vector3 = b[4]; Fx.I.add_shake(0.4); Sfx.at("boom_big", q, -4.0, 1.2); for k in 5: Fx.debris(q + d * (2.0 + k * 2.4), Color("efe0b4"), 7, 9.0); Fx.smoke(q + d * (2.0 + k * 2.4), Color(0.7, 0.65, 0.55), 2, 1.8)
