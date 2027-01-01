extends Persona
## LUCIA, once somebody has said yes. She fights with what is on her desk: coffee, notes, a stapler. With every promotion there is more on it, she gets a
## little better at it and a little less sorry, and she still runs away when she has lost. What she is not saying is in core/tales/lucia.gd.

const SINCE := {"lucia_meeting": 2, "lucia_delegate": 2, "lucia_chart": 3, "lucia_deadline": 3, "lucia_personal": 4, "lucia_two": 4}      # what she learns with each promotion
const TABLE := 7.4             # who sits at it is safe
static var shapes := {}        # what stands around, built once

var n := 1                     # how far up she is
var relaxed := false              # it is all said, and this is only for fun
var pile: MeshInstance3D       # what she carries in the other hand

func _init() -> void:
	who = "lucia"; split = 1.0; flees = true; var t: Tale = Story.tale("lucia"); if t: n = t.rank(); relaxed = t.after()
	cards = {"coffee": "Everybody's Coffee", "notes": "Taking Notes", "papers": "Those Were in Order", "filing": "Alphabetical Order", "staple": "Copy, Copy, Copy", "sorry": "Sorry, Sorry, Sorry", "meeting": "Five Minutes, Everybody", "delegate": "Delegation", "chart": "This Box Is You", "deadline": "The Deadline Has Moved", "personal": "Nothing Personal", "two": "My Two O'Clock", "five": "Five O'Clock"}
func acts() -> Array:
	## Six at least. As long as a half holds fewer, she uses whatever she has learned so far.
	var knows := func(k): return SINCE.get(k, 1) <= (4 if relaxed else n)
	var l: Array = super().filter(knows)
	return l if l.size() >= 6 else (ACTS[type][0] + ACTS[type][1]).filter(knows)
func _share() -> float: return 0.32 + 0.04 * n
func _v(d: Dictionary) -> void: super({"c2": 6 if relaxed else [1, 13, 3, 9][n - 1]}.merged(d, true))
func bark(k: String) -> void: var s := k + ("h" if relaxed else str(n)); Story.bark(who, s if Story.BARKS.lucia.has(s) else k)
func _say(k: String) -> void: _act("say", [k])
func spoils(rng: RandomNumberGenerator, lv: int, b: int) -> Dictionary:
	## Whatever she was carrying.
	var out := {"gold": Loot.bounty(lv), "items": [Loot.module(rng, "goods", lv + 2.0 + n, 0.0, -1, 0, b)]}
	if n > 1 and rng.randf() < 0.5: out.items.append(Loot.heart(rng, lv) if n % 2 else Loot.core(rng, lv + 2.0))
	return out

func _dress() -> void:
	## Her clothes are in guise/lucia.gd. Here is what she takes into her hands: the same stapler all the way up, in better and better colours, and a pile.
	var me_ := 5 if relaxed else n; var top: Color = [Color("c8402f"), Color("c8402f"), Color("a83244"), Color("47506f"), Color("d9583a")][me_ - 1]; var low: Color = [Color("8c2a26"), Color("2c7260"), Color("571c34"), Color("262838"), Color("8e5826")][me_ - 1]; var shine: Color = [Color("aab4c8"), Color("aab4c8"), Color("e0a93a"), Color("c6cee2"), Color("ffd23f")][me_ - 1]
	var m := Mk.new(); m.box(Vector3(0, -0.06, -0.25), Vector3(0.13, 0.05, 0.64), low); m.box(Vector3(0, -0.032, -0.49), Vector3(0.08, 0.016, 0.1), shine); m.box(Vector3(0, -0.005, 0.02), Vector3(0.1, 0.11, 0.09), low.lightened(0.1)); m.at(Vector3(0, 0.025, 0.02), Vector3(0, 0, PI * 0.5)); m.cyl(Vector3.ZERO, 0.035, 0.035, 0.15, shine, 8)
	m.at(Vector3(0, 0.06, -0.24), Vector3(0.16, 0, 0)); m.box(Vector3(0, -0.02, 0), Vector3(0.085, 0.06, 0.6), shine); m.box(Vector3(0, 0.02, 0), Vector3(0.13, 0.07, 0.6), top, 0.86); m.box(Vector3(0, 0.03, -0.27), Vector3(0.14, 0.085, 0.09), top.darkened(0.15), 0.9); m.box(Vector3(0, -0.06, -0.28), Vector3(0.05, 0.05, 0.03), Color("dfe5f0")); m.box(Vector3(0, 0.06, 0.1), Vector3(0.08, 0.02, 0.24), low)
	if me_ in [1, 2, 5]: m.box(Vector3(0, 0.064, -0.1), Vector3(0.1, 0.014, 0.1), Color("ffd23f")); for i in 2: m.box(Vector3(0, 0.073, -0.115 + i * 0.03), Vector3(0.06, 0.004, 0.01), Color("5a4a6a"))
	m.at(); _held(m)
	var p := Mk.new(); var white := Color("f6ead4")
	match me_:      # the pile gets smaller and more expensive, and in the end it is biscuits
		1:
			for i in 9: p.at(Vector3(sin(i * 2.1) * 0.03, i * 0.035, cos(i * 1.7) * 0.03), Vector3(0, sin(i * 1.3) * 0.2, 0)); p.box(Vector3.ZERO, Vector3(0.36, 0.03, 0.46), [white, white.darkened(0.12), white, Color("6fc9a4"), white.darkened(0.06), white, Color("e8788c"), white.darkened(0.1), white][i])
			p.at(Vector3(-0.07, 0.3, -0.15)); p.cyl(Vector3(0, 0.07, 0), 0.06, 0.08, 0.14, white, 8); p.cyl(Vector3(0, 0.07, 0), 0.072, 0.08, 0.06, Color("c8402f"), 8); p.cyl(Vector3(0, 0.15, 0), 0.09, 0.08, 0.025, Color("7a4a2c"), 8)
			p.at(Vector3(0.1, 0.302, -0.13), Vector3(0, 0.3, 0)); p.box(Vector3.ZERO, Vector3(0.12, 0.012, 0.12), Color("ffd23f"))
		2:
			p.box(Vector3.ZERO, Vector3(0.36, 0.03, 0.5), Color("7a5a3c")); p.box(Vector3(0, 0.025, 0.02), Vector3(0.32, 0.02, 0.42), white); p.box(Vector3(0, 0.05, -0.22), Vector3(0.16, 0.04, 0.05), Color("9aa6ba"))
			for i in 4: p.box(Vector3(-0.1, 0.04, -0.12 + i * 0.09), Vector3(0.045, 0.01, 0.045), Color("58b48c") if i < 1 else Color("c9bda6")); p.box(Vector3(0.04, 0.038, -0.12 + i * 0.09), Vector3(0.18, 0.006, 0.02), Color("5b8fd0"))
		3: p.box(Vector3.ZERO, Vector3(0.36, 0.09, 0.48), Color("571c34")); p.box(Vector3(0.02, 0.0, 0.0), Vector3(0.36, 0.06, 0.46), white); p.box(Vector3(0, 0.05, 0), Vector3(0.14, 0.012, 0.09), Color("e0a93a")); for x in [-1.0, 1.0]: for z in [-1.0, 1.0]: p.box(Vector3(x * 0.155, 0.0, z * 0.215), Vector3(0.06, 0.1, 0.06), Color("e0a93a"))
		4: p.box(Vector3(0, -0.1, 0), Vector3(0.14, 0.4, 0.62), Color("262838")); p.box(Vector3(0, 0.13, 0), Vector3(0.06, 0.06, 0.2), Color("c6cee2")); p.box(Vector3(0, -0.02, 0), Vector3(0.15, 0.02, 0.63), Color("47506f")); for z in [-1.0, 1.0]: p.box(Vector3(0, 0.02, z * 0.18), Vector3(0.155, 0.07, 0.05), Color("c6cee2")); p.box(Vector3(0, -0.1, z * 0.29), Vector3(0.15, 0.41, 0.05), Color("47506f"))
		5:
			p.cyl(Vector3(0, 0.05, 0), 0.2, 0.22, 0.12, Color("58b48c"), 10); p.cyl(Vector3(0, 0.11, 0), 0.2, 0.2, 0.02, white, 10); for i in 6: var a := i * TAU / 5.0; p.at(Vector3(cos(a), 0, sin(a)) * (0.12 if i < 5 else 0.0) + Vector3.UP * (0.13 if i < 5 else 0.17), Vector3(0.25 * sin(a * 2.0), a, 0.2)); p.cyl(Vector3.ZERO, 0.075, 0.075, 0.03, Color("c8894a") if i % 2 else Color("8a5630"), 8); p.box(Vector3(0.02, 0.018, 0.01), Vector3(0.024, 0.014, 0.024), Color("5a3420")); p.box(Vector3(-0.025, 0.018, -0.02), Vector3(0.02, 0.014, 0.02), Color("5a3420"))
	p.at()
	pile = MeshInstance3D.new(); pile.mesh = p.mesh(); pile.material_override = doll.mat; pile.position = Vector3(0, -0.36, -0.08); doll.parts.forel.add_child(pile)
func _go() -> void:      # she drops all of it
	pile.visible = false; Sfx.at("lady_page", position, 2.0); for i in 26: Fx.p(center() + Fx.rv() * 0.8, Vector3(randf_range(-6, 6), randf_range(3, 10), randf_range(-6, 6)), Color("fffdf2"), 1.8, 0.42, 0.36, 7.0, 1.2, 0.0)

# ------------------------------------------------------------------ the intern
func _a_lucia_coffee() -> float:      # she runs past you with a full tray, and it does not stay full
	_named("coffee"); _say("coffee")
	for w in 3: _then(0.2 + 2.05 * w, func():
		var d := _flat(position).rotated(Vector3.UP, 0.32 * (1.0 if w % 2 else -1.0)); var s := d.cross(Vector3.UP); _run(d, 0.85, 26.0, 0.9)
		for i in 5: sched(0.95 + 0.17 * i, func(): var q := _gnd(position + s * (3.2 if i % 2 else -3.2)); _act("thing", ["cup", q, 1.0]); _bomb(q, 2.7, 1.0, 9, 16.0)))
	_beat(1.0, 5.4, func(i): _volley(4 + i % 2, 0.7, 9.0), 1.2); return 6.4
func _a_lucia_notes() -> float:      # she writes down where you go, and then reads it out. Do not cross your own steps
	_named("notes"); _say("notes"); var l := {}; var steps := []
	for i in 10: _then(0.35 + 0.3 * i, func():
		for p in _alive():
			var q := _gnd(p.global_position); if l.has(p.pid) and l[p.pid].distance_to(q) < 1.9: continue
			l[p.pid] = q; steps.append(q); _act("note", [q, steps.size()]))
	for i in 20: _then(3.7 + 0.13 * i, func(): if i < steps.size(): _tele(steps[i], 3.0, 0.95, 18.0))
	_beat(0.62, 3.0, func(i): _wheel(17, 7.0, i * 0.29), 3.6); _beat(1.1, 5.6, func(i): _volley(3 + i % 2, 0.6, 9.5), 0.8); return 6.7
func _a_lucia_papers() -> float:      # everything flies apart, hangs there, and she calls it back. Then it comes from behind you
	_named("papers"); _say("papers")
	_beat(1.75, 5.0, func(w):
		_act("oops"); for r in 2: _pause(16 + 8 * r, 17.0 + 9.0 * r, 0.9, w * 0.3 + r * 0.16, func(l):
			_let_go(l, func(x, _k): return x - position, 0.02, {"life": 0.75}); _then(0.72, func():
				var home_to := _mouth(); var v := 8.5 * _pace(); var far: float = l.reduce(func(m, x): return maxf(m, x.distance_to(home_to)), 0.0)
				for h in 2: _let_go(range(h, l.size(), 2).map(func(k): return l[k]), func(x, _k): return home_to - x, v, {"life": maxf((far - 6.5 * h) / v, 0.5), "size": 0.6}))), 0.3)      # every other one falls on the way, or there would be no room left between them
	_beat(0.95, 5.6, func(i): _volley(4 + i % 2, 0.8, 10.0), 0.9); return 6.5
func _a_lucia_filing() -> float:      # one drawer after the other, from A to F. Step into the one that has just been shut
	_named("filing"); _say("filing"); var gap := 0.46 * _slack(); var t := 0.3
	for w in 2:
		var u := _way(); var order := range(6); if w == 1: order.reverse()
		_then(t, func():
			var s := u.cross(Vector3.UP); var c: Vector3 = target.global_position
			for i in 6: var q := _gnd(c + s * (order[i] - 2.0) * 6.2 - u * 21.0); _act("letter", [_gnd(c + s * (order[i] - 2.0) * 6.2 + u * 5.0), "ABCDEF"[order[i]], 1.0 + gap * i]); _line(q, u, 42.0, 2.9, 1.0 + gap * i, 22.0))
		t += 1.35 + gap * 6.0
	_beat(0.75, t - 0.8, func(i): _wheel(13, 7.5, i * 0.31), 0.9); return t + 0.2
func _a_lucia_staple() -> float:      # three at a time, always from somewhere else. Change your mind at every click
	_named("staple"); _say("staple"); _beat(0.92, 5.6, func(i):
		_leap(_place(1, 8.0, 13.0), 0.42, 2.2); for j in 3: _then(0.5 + 0.12 * j, func(): _act("click"); _volley(3, 0.26, 16.0, {"u": _flat(position).rotated(Vector3.UP, 0.31 * j * (1.0 if i % 2 else -1.0)), "look": Barrage.DART, "c": 11, "c2": 2}))
		if i % 2: _then(0.6, func(): _wheel(14, 7.0, i * 0.4)), 0.2)
	return 6.3
func _a_lucia_sorry() -> float:       # she comes up to you and bows, and the floor feels every one of them. Jump
	_named("sorry"); var gap := lerpf(1.6, 1.25, rush); for i in 4: _then(0.3 + gap * i, func():
		var q := _fit(_place(1, 4.5, 7.5)); _leap(q, 0.9, 3.5); _tele(q, 3.2, 1.0, 20.0)
		sched(1.0, func(): _act("sorry", [q]); _ring(q, 14.0, 12.0, 13.0); _v({"f": "ring", "at": q + Vector3.UP * 1.1, "u": _dir(i * 0.9), "n": _many(9), "s": 6.5 * _pace(), "r0": 1.5, "life": 5.0})))
	_beat(2.0, gap * 4.0, func(i): _volley(3 + i % 2, 0.6, 9.0), 1.4); return 0.9 + gap * 4.0

# ------------------------------------------------------------------ the team lead
func _a_lucia_meeting() -> float:     # everything but her table is hit. Come and sit down, and leave when it is over
	_named("meeting"); _say("meeting")
	for w in 2: _then(0.1 + 3.2 * w, func():
		var q := _fit(_place(1, 5.0, 8.0)); _leap(q, 0.35, 2.0); turn_t = 3.0; _act("table", [q, 1.75])
		for r in [12.6, 20.4]: var m := int(TAU * r / 7.6); for k in m: _tele(_gnd(q + _dir((k + 0.5 * int(r > 15.0)) * TAU / m) * r), 4.6, 1.75, 24.0)
		sched(1.8, func(): _act("thanks", [q]); _tele(q, TABLE - 0.6, 1.0, 22.0); _v({"wait": 1.0, "f": "ring", "at": q + Vector3.UP * 1.1, "u": _dir(w * 0.2), "n": _many(26), "s": 8.0 * _pace(), "r0": 1.0, "life": 5.0})))
	_beat(0.9, 5.4, func(i): _wheel(9, 6.5, i * 0.45, {"r0": TABLE + 0.6}), 0.9); return 6.4
func _a_lucia_delegate() -> float:    # a pile for you, a pile for you and a pile for you, and each of them has something to say
	_named("delegate"); _say("delegate"); var a0 := randf() * TAU; var from := _gnd(target.global_position)
	for i in 4 + int(heat > 0.6): _then(0.2 + 0.35 * i, func():
		var q := _gnd(from + _dir(a0 + i * 2.4) * (10.0 + i % 2 * 3.0)); _tele(q, 2.2, 1.0, 16.0); sched(0.75, func(): _act("thing", ["pile", q, 4.8]))
		for j in 3: _then(1.3 + 1.3 * j + 0.1 * i, func(): var o := q + Vector3.UP * 1.1; var m := maxi(_many(5), 2); _v({"f": "ring", "at": o, "u": (_aim(target, o) * Vector3(1, 0, 1) + Vector3(0.01, 0, 0)).rotated(Vector3.UP, (j - 1) * 1.4 / (m - 1)), "n": m, "arc": 0.93, "s": 9.0 * _pace(), "r0": 0.6, "life": 5.0})))
	_beat(1.3, 5.6, func(i): _wheel(16, 7.0, i * 0.35), 1.0); return 6.2

# ------------------------------------------------------------------ the director
func _a_lucia_chart() -> float:       # it is drawn from the top down, and at the bottom there is you
	_named("chart"); _say("chart")
	for w in 2: _then(0.2 + 3.1 * w, func():
		var c: Vector3 = target.global_position; var u := _way(); var s := u.cross(Vector3.UP); var o := c - u * 19.0; var rows := [[0.0], [-8.0, 8.0], [-13.0, -4.6, 4.6, 13.0]]
		for r in 3: for k in rows[r].size():
			var q := _gnd(o + u * r * 9.5 + s * rows[r][k]); sched(0.5 * r, func(): _act("box", [q]); _bomb(q, 3.1, 1.0, 9, 18.0))
			if r > 0: var up := _gnd(o + u * (r - 1) * 9.5 + s * rows[r - 1][k / 2]); sched(0.5 * r - 0.2, func(): _line(up, q - up, up.distance_to(q), 1.0, 1.1, 16.0))
		_then(1.45, func(): var q := _gnd(target.global_position); _act("box", [q]); _tele(q, 4.4, 1.0, 26.0)))
	_beat(0.7, 5.8, func(i): _wheel(15, 7.5, -i * 0.27), 0.8); return 6.5
func _a_lucia_deadline() -> float:    # it comes across the whole floor. Go through it, and it is moved forward
	_named("deadline"); _say("deadline"); var step := lerpf(0.42, 0.33, rush); var t := 0.2
	for w in 3:
		_then(t, func():
			var u := _flat(position) * (1.0 if w % 2 else -1.0); var s := u.cross(Vector3.UP); var c: Vector3 = target.global_position; if w == 0: _act("bell")
			for i in 7: sched(step * i, func(): _line(_gnd(c + u * (i * 6.3 - 19.0) - s * 24.0), s, 48.0, 2.3, 1.0, 20.0)))
		t += step * 7.0 - 0.3 * w + 0.15
	_beat(0.85, t, func(i): _volley(5 + i % 2, 0.8, 10.0), 0.9); return t + 0.6

# ------------------------------------------------------------------ the vice president
func _a_lucia_personal() -> float:    # she says nothing at all. A straight line through where you are, and three more from where she stops
	_named("personal"); for w in 3: _then(0.1 + 2.05 * w, func():
		var d := _flat(position); var s := d.cross(Vector3.UP); _run(d, 0.55, 20.0, 0.9)
		sched(1.5, func(): for q in [-1.0, 1.0]: _v({"f": "wall", "at": _gnd(position) - d * 8.0 + Vector3.UP * 1.1, "u": s * q, "n": maxi(_many(9), 3), "step": 1.7, "s": 1.0, "a": 6.0, "life": 3.6}))
		for j in 3: _then(1.45 + 0.2 * j, func(): _line(_gnd(position), _flat(position).rotated(Vector3.UP, (j - 1) * 0.34), 40.0, 1.1, 0.95, 16.0)))
	_beat(0.95, 5.6, func(i): _wheel(14, 8.0, i * 0.4), 1.0); return 6.4
func _a_lucia_two() -> float:         # the big hand goes round. Go with it, and mind the small one
	_named("two"); _say("two"); var c: Vector3 = target.global_position; var a0 := randf() * TAU; var side := _side(); var gap := 0.42 * _slack(); var m := maxi(int(5.6 / gap), 8)
	_act("clock", [_gnd(c), gap * m + 1.0])
	for i in m: _then(0.35 + gap * i, func():
		var a := a0 + side * i * TAU / 12.0; _line(_gnd(c + _dir(a) * 3.4), _dir(a), 22.0, 1.9, 0.95, 18.0); if i % 2 == 0: _line(_gnd(c - _dir(a0 + side * i * TAU / 30.0) * 4.5), -_dir(a0 + side * i * TAU / 30.0), 13.0, 1.5, 0.95, 14.0)
		var q := _gnd(c + _dir(a) * 21.0) + Vector3.UP * 1.1; var k := maxi(_many(7), 2); _v({"f": "ring", "at": q, "u": -_dir(a + (0.5 / (k - 1) if i % 2 else 0.0)), "n": k, "arc": 1.0, "s": 8.0 * _pace(), "r0": 0.4, "life": 5.0}))
	return gap * m + 1.3
func _last() -> float:                # everything she has written today hangs in the air. Then it is five
	_named("five"); var held := []; var five := 3.9; var c: Vector3 = target.global_position
	_beat(0.34, 3.0, func(i):
		var r: float = 5.0 + (i * 3.7 if i < 4 else fmod(i * 3.7, 15.0)); var k := maxi(_many(10 + i), 5); var l := range(k).map(func(q): return c + _dir(i * 0.7 + q * TAU / k) * r + Vector3.UP * 1.1)
		held.append_array(l); _let_go(l, func(_x, _k): return Vector3.UP, 0.02, {"life": maxf(five - 0.4 - i * 0.34 * _slack(), 0.4)}), 0.4)
	_then(five, func(): _act("bell"); _act("oops"))
	for g in 4: _then(five + 0.3 * g, func(): _let_go(range(g, held.size(), 4).map(func(k): return held[k]), func(x, k): return _aim(target, x).rotated(Vector3.UP, 0.25 * (k % 3 - 1)), 8.5 * _pace()))
	_beat(0.9, 5.6, func(i): _volley(3 + i % 2, 0.6, 10.0), 1.4); return 6.6
func _a_lucia_down() -> float:        # for whoever stays up there: a paper plane each, with a note on it
	_say("air"); for k in 2 + phase: sched(0.7 * k, func(): for p in _high(): _flak(p, 4.4, 1.0); _spear(center(), p, 1.3, 1.1))
	return 3.4

# ------------------------------------------------------------------ what everybody sees
func on_act(k: String, a: Array) -> void:
	match k:
		"say": bark(a[0])
		"oops": doll.arm.l = 1.0; doll.arm.r = 1.0; Sfx.at("lady_page", position, 3.0, 0.9); Fx.shell(center(), 6.0, me().c, 0.4)
		"click": doll.arm.r = 1.0; Sfx.at("slot", position, 0.0, 1.5)
		"bell": Sfx.at("bell", position, 2.0, 1.2); Fx.shell(center(), 16.0, me().c, 0.7, true)
		"sorry": Sfx.at("thud", a[0], 0.0, 1.3); Fx.word(a[0] + Vector3.UP * 4.6, Loc.t("Sorry!") if n < 3 or relaxed else Loc.t("Noted."), me().c, true, 0.9); doll.act = 7; doll.act_t = 0.0; Fx.I.add_shake(0.2)
		"note": Fx.word(a[0] + Vector3.UP * 0.9, str(a[1]), Color("ffe45c"), true, 3.2); Fx.shell(a[0] + Vector3.UP * 0.15, 1.5, Color("ffe45c"), 0.5, true); Sfx.at("ui", a[0], -6.0, 1.4)
		"letter": Fx.word(a[0] + Vector3.UP * 2.2, a[1], Color("ffe45c"), true, a[2])
		"box": Fx.beam(a[0], a[0] + Vector3.UP * 3.0, me().c, 0.5, 0.9); Sfx.at("slot", a[0], -4.0, 1.1)
		"table": _thing("table", a[0], a[1]); Combat.I._tele_visual(a[0], TABLE, a[1], Color("ffd23f")); Sfx.at("chime", a[0], 0.0, 0.9)      # full when it is time to get up
		"thanks": Fx.word(a[0] + Vector3.UP * 4.6, Loc.t("Thank you, everybody!"), me().c, true, 1.0); Sfx.at("bell", a[0], -2.0, 1.5)
		"clock": for i in 12: var q: Vector3 = a[0] + _dir(i * TAU / 12.0) * 19.0; q.y = World.I.height(q.x, q.z, q.y); Fx.beam(q, q + Vector3.UP * (8.0 if i % 3 == 0 else 4.0), Color("ffe45c"), 1.0, a[1]); if i == 11: Sfx.at("bell", a[0], 0.0, 0.8)
		"thing": _thing(a[0], a[1], a[2])
		_: super(k, a)
static func shape(k: String) -> ArrayMesh:
	if shapes.has(k): return shapes[k]
	var m := Mk.new(); var white := Color("fffdf2")
	match k:
		"cup": m.cyl(Vector3(0, 0.45, 0), 0.34, 0.44, 0.9, white, 10); m.cyl(Vector3(0, 0.95, 0), 0.47, 0.44, 0.12, Color("6b4a34"), 10); m.cyl(Vector3(0, 0.45, 0), 0.41, 0.43, 0.34, Color("a8764a"), 10)
		"pile": for i in 14: m.at(Vector3(sin(i * 2.1) * 0.12, 0.08 + i * 0.13, cos(i * 1.7) * 0.12), Vector3(0, sin(i * 1.3) * 0.3, 0)); m.box(Vector3.ZERO, Vector3(1.2, 0.12, 1.5), white.darkened(0.05 * (i % 3)))
		"table": m.cyl(Vector3(0, 1.0, 0), 1.9, 1.9, 0.14, Color("8a5f3c"), 16); m.cyl(Vector3(0, 0.5, 0), 0.24, 0.5, 1.0, Color("3a4152"), 8); for i in 6: m.at(Vector3(sin(i * 1.05) * 3.1, 0.5, cos(i * 1.05) * 3.1)); m.box(Vector3.ZERO, Vector3(0.8, 0.12, 0.8), Color("4a7de8"))
	shapes[k] = m.mesh(); return shapes[k]
func _thing(k: String, q: Vector3, secs: float) -> void:
	## A cup, a pile or a table that stands there for a while.
	var o := MeshInstance3D.new(); o.mesh = shape(k); o.material_override = doll.mat; o.top_level = true; add_child(o); o.global_position = q; if k == "cup": Fx.smoke(q + Vector3.UP, Color(1, 1, 1, 0.5), 2, 0.7)
	_later(secs, func(): if is_instance_valid(o): Fx.debris(o.global_position + Vector3.UP * 0.5, Color("a8764a") if k == "cup" else Color("fffdf2"), 8, 6.0); o.queue_free())
