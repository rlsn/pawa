extends Persona
## NOOR, UNSUBSCRIBE. She sat inside of INNER PEACE, and now that it is open she may as well get up. She hardly moves, and neither do her shots until she
## wants them to: whatever she does, you have to wait for it. It is very quiet around her. Her story, and her sister's, is in core/tales/sisters.gd.

const IDOL := 0.15             # so much smaller is the statue then
const CLOSE := 10.5            # metres. Nearer than that is too close

var bell: MeshInstance3D
var still_t := 0.6             # host: until she is somewhere else
var spots: Array = []          # host: what hangs in the air and waits for her
var idol := Vector3.ZERO; var idol_yaw := 0.0

func _init() -> void: who = "noor"; brings = "innerpeace"; near_r = [8.0, 13.0]; cards = {"noor_ripple": "Ripples", "noor_mirror": "The Other Side", "noor_thread": "Loose Thread", "noor_blink": "Don't Blink", "noor_fold": "Origami", "noor_pause": "Hold, and Carry On", "noor_still": "Hold It", "noor_notyet": "Not Yet", "noor_line": "One Line at a Time", "noor_steps": "I Can Feel You Walking", "noor_space": "Personal Space", "noor_unread": "Voicemail", "noor_last": "Nothing Further"}

static func staff() -> Mk:
	## Her temple bell on a stick. She took the clapper out. Her sister wears it.
	var m := Mk.new(); var g := Color("d9a83a"); m.cyl(Vector3(0, 0.35, 0), 0.03, 0.03, 2.1, Color("4a3a5a"), 6); m.at(Vector3(0, 1.4, -0.14), Vector3(PI * 0.5, 0, 0)); m.cyl(Vector3.ZERO, 0.025, 0.025, 0.34, Color("4a3a5a"), 5); m.at()
	m.cyl(Vector3(0, 1.14, -0.3), 0.2, 0.12, 0.34, g, 12); m.cyl(Vector3(0, 0.96, -0.3), 0.23, 0.2, 0.06, g.lightened(0.2), 12); m.ball(Vector3(0, 1.32, -0.3), Vector3(0.12, 0.07, 0.12), g, 9, 5); m.box(Vector3(0, 1.62, 0), Vector3(0.05, 0.4, 0.03), Color(1, 1, 1, 0))
	for y in [-0.68, -0.14, 0.16, 1.38]: m.cyl(Vector3(0, y, 0), 0.042, 0.042, 0.035, Color("ffd873"), 8)
	m.cyl(Vector3(0, 1.05, -0.3), 0.18, 0.165, 0.045, Color("4c55a6"), 12); m.cyl(Vector3(0, 0.933, -0.3), 0.17, 0.17, 0.004, Color("4a3018"), 12); Guise.moon(m, Vector3(0, 1.64, 0), 0.2, Color("ffd873"), Vector3(0, 0, 0.6), 0.05); Guise.bow(m, Vector3(0, 1.28, -0.05), 0.2, Color("f0609e")); return m.at()
func _dress() -> void: bell = _held(staff())
func _come() -> void: idol = position + Basis(Vector3.UP, yaw) * Vector3(-2.6, 3.4, 1.6); idol_yaw = yaw; Sfx.at("lady_bell", position, 2.0, 0.5); for i in 12: Fx.p(position + _dir(i * TAU / 12.0) * 2.5 + Vector3.UP * 2.0, Vector3.UP * 0.6, Color("dff2ff"), 2.0, 0.2, 0.02)
func _go() -> void: spots.clear()

# ------------------------------------------------------------------ how she moves: not at all, and then all at once
func _move(dt: float) -> void:
	if not out or not leap.is_empty() or mode in ["brace", "charge"]: super(dt); return
	var o := target.global_position - position; yaw = lerp_angle(yaw, atan2(-o.x, -o.z), 1.0 - exp(-dt * 4.0)); kbv = Vector3.ZERO; vel = Vector3.ZERO; position = _gnd(position); still_t -= dt
	if still_t <= 0.0: still_t = randf_range(1.5, 2.6) * lerpf(1.3, 1.0, rush); _glide(randf_range(near_r[0], near_r[1]))
func _glide(r: float) -> void:
	var c := target.global_position; var a := atan2(position.x - c.x, position.z - c.z); var q := position
	for i in 8:
		q = c + _dir(a + randf_range(0.6, 1.7) * _side()) * r; var f := Vector2(q.x - arena.x, q.z - arena.z).limit_length(arena_r - 6.0); q = _gnd(Vector3(arena.x + f.x, q.y, arena.z + f.y)); if not World.I.blocked(q.x, q.z, q.y): break
	_act("glide", [position, q]); _leap(q, 0.38, 0.4)
func _sit(secs: float, r := 10.0) -> void: _glide(r); still_t = secs      # she picks a place and stays there

# ------------------------------------------------------------------ what she does
func _hover(l: Array, secs: float, o := {}) -> void: _let_go(l, func(_x, _k): return Vector3.UP, 0.02, {"life": secs, "look": 0}.merged(o, true))
func _ring_of(c: Vector3, r: float, n: int, a: float) -> Array: return range(n).map(func(k): return c + _dir(a + k * TAU / n) * r)
func _a_noor_still() -> float:      # they fly out, they stop, and nothing happens. And then they all remember you
	_named("noor_still"); _sit(6.4, 9.0); var T := 3.4
	for i in 4: _then(0.5 + 0.5 * i, func():
		var c := _mouth(); var n := maxi(_many(24), 7); var s := 11.0 + 4.0 * i; var a := randf() * TAU; _v({"f": "ring", "at": c, "u": _dir(a), "n": n, "s": s, "a": -s, "r0": 1.0, "life": 1.05}); var l := _ring_of(c, 1.0 + s * 0.5, n, a); var go := T + 0.62 * i - 1.5 - 0.5 * i
		sched(1.0, func(): _hover(l, go))
		sched(1.0 + go, func(): if is_instance_valid(target): _act("snap"); _let_go(l, func(x, k): return (_aim(target, x) + (target.velocity * 0.05 if k % 2 else Vector3.ZERO)).rotated(Vector3.UP, 0.2 * (k % 4 - 1.5)) * Vector3(1, 0, 1), 11.5 * _pace())))
	_beat(0.6, 6.0, func(i): _wheel(17, 7.0, i * 0.33), 0.9); return T + 3.0
func _a_noor_notyet() -> float:     # the big one under you comes last. Wait for it, wait for it, and out
	_named("noor_notyet"); var gap := lerpf(3.3, 2.9, rush)
	for w in 2: _then(0.3 + gap * w, func():
		var q := _place(0, 0.0, 0.0); var a := randf() * TAU; _tele(q, 5.6, 2.5, 26.0); for k in 7: _tele(_gnd(q + _dir(a + k * TAU / 7.0) * 9.6), 4.6, 1.25, 20.0)
		for k in 9: _tele(_gnd(q + _dir(a + k * TAU / 9.0) * 17.0), 4.6, 1.9, 20.0)
		sched(2.5, func(): _act("snap"); _v({"f": "ring", "at": q + Vector3.UP * 1.1, "u": _dir(a), "n": _many(30), "s": 9.0, "r0": 1.0, "life": 4.0})))
	_beat(0.5, gap * 2.0, func(i): _wheel(22, 7.5, i * 0.27), 1.0); return gap * 2.0 + 0.4
func _a_noor_line() -> float:       # one at a time, each exactly where you were going. What she has drawn stays, until the picture is done
	_named("noor_line"); spots.clear(); var T := 6.0; var a0 := randf() * TAU; var gap := lerpf(1.0, 0.82, rush)
	for i in int((T - 1.0) / gap): _then(0.2 + gap * i, func():
		var c: Vector3 = target.global_position + Vector3(target.velocity.x, 0, target.velocity.z).limit_length(12.0) * 0.8; var d := _dir(a0 + i * 1.15); var from := _gnd(c - d * 24.0); _line(from, d, 48.0, 1.4, 1.0, 11.0); var m := 5 + _many(9); var left := T - 1.2 - gap * i
		var l := range(m).map(func(k): return _gnd(from + d * (k + 0.5) * 48.0 / m) + Vector3.UP * 1.1); sched(1.05, func(): if left > 0.2: _hover(l, left); spots.append([l, d.cross(Vector3.UP) * (1.0 if i % 2 else -1.0)])))
	sched(T + 0.05, func():
		_act("snap"); for q in spots: _let_go(q[0], func(_x, _k): return q[1], 7.5 * _pace(), {"life": 4.5})
		spots.clear())
	_beat(0.55, T, func(i): _wheel(17, 7.0, -i * 0.3), 1.0); return T + 1.6
func _a_noor_steps() -> float:      # she cannot hear you, but the floor tells her everything. Where you have walked, you do not walk again
	_named("noor_steps"); _beat(0.26, SPELL - 0.8, func(_i): for p in _alive(): var v := Vector3(p.velocity.x, 0, p.velocity.z); if v.length() > 2.5: _tele(_gnd(p.global_position), 2.3, 1.1, 16.0))
	_beat(1.0, SPELL, func(i): _volley(8 + i % 2, 0.9, 11.0), 0.5); _beat(0.5, SPELL, func(i): _wheel(24, 7.5, i * 0.23), 0.8); return SPELL + 0.4
func _a_noor_space() -> float:      # too close. Too far. Too close
	_named("noor_space"); _sit(7.0, 9.5); var gap := lerpf(1.95, 1.65, rush)
	for i in 4: _then(0.6 + gap * i, func():
		var c := _gnd(position); _act("space", [i % 2]); if i % 2 == 0: _tele(c, CLOSE, 1.3, 26.0)
		else: for k in 11: _tele(_gnd(c + _dir(k * TAU / 11.0) * (CLOSE + 6.5)), 5.6, 1.3, 22.0)
		if i % 2: for k in 18: _tele(_gnd(c + _dir(k * TAU / 18.0) * (CLOSE + 16.0)), 5.6, 1.3, 22.0)      # and no, you cannot just go home
		sched(1.3, func(): _v({"f": "ring", "at": _mouth(), "u": _dir(i * 0.7), "n": _many(26), "s": 8.0 * _pace(), "r0": 1.0 if i % 2 else CLOSE, "life": 5.0})))
	_beat(0.6, gap * 4.0, func(i): _wheel(18, 7.0, i * 0.31), 1.0)
	return 0.6 + gap * 4.0
func _a_noor_unread() -> float:     # they pile up, and nobody plays them. Mind where you walk
	_named("noor_unread"); spots.clear(); var T := 5.2; var u := _way()
	_beat(0.62, T - 1.2, func(_i):
		var l := []; var al := _alive().map(func(p): return p.global_position + p.velocity * 0.3); for k in _many(40): var q := _gnd(target.global_position + _way() * sqrt(randf()) * 18.0); if al.all(func(p): return Vector2(p.x - q.x, p.z - q.z).length() > 4.0): l.append(q + Vector3.UP * 1.1)
		_hover(l, maxf(T - (bt - spots_t), 0.2), {"c": 6, "c2": 9}); spots.append_array(l), 0.4)
	spots_t = bt; _beat(1.1, T, func(i): _volley(8 + i % 2, 1.0, 11.0), 0.9)
	sched(T, func(): _act("snap"); _let_go(spots, func(_x, _k): return u, 6.0 * _pace(), {"life": 5.0, "look": 0, "c": 6, "c2": 9}); spots.clear()); return T + 2.0
var spots_t := 0.0
func _a_noor_ripple() -> float:     # three stones into still water. The rings run through each other, and where two of them cross there is room
	_named("noor_ripple"); var gap := lerpf(2.2, 1.9, rush)
	for w in 3: _then(0.1 + gap * w, func():
		var c: Vector3 = target.global_position; var a := randf() * TAU; for k in 3:
			var q := _gnd(c + _dir(a + k * TAU / 3.0) * 11.0); _tele(q, 3.0, 1.0 + 0.2 * k, 18.0); sched(1.0 + 0.2 * k, func(): _act("drop", [q]); for r in 2: _v({"wait": 0.55 * r, "f": "ring", "at": _hip(q), "u": _dir(k + r * 0.12), "n": _many(18), "s": 6.0 * _pace(), "r0": 1.2, "life": 5.0, "look": Barrage.PEARL}))
		if w % 2: sched(1.6, func(): _ring(_gnd(c), 26.0, 12.0, 13.0)))
	_beat(1.8, gap * 3.0, func(i): _volley(5 + i % 2, 0.7, 11.5), 1.4); return gap * 3.0 + 1.5
func _a_noor_mirror() -> float:     # there is another one of her, exactly behind you. Whatever comes from one side comes from the other
	_named("noor_mirror"); _sit(6.6, 11.0); _beat(0.95, 5.6, func(i):
		var c: Vector3 = target.global_position; var o: Vector3 = position - c; o.y = 0.0; var far := clampf(o.length(), 9.0, 14.0); o = o.normalized() * far if o.length() > 0.5 else _way() * far; var turn := o.rotated(Vector3.UP, PI * 0.5 * float(i % 4 == 3))
		_act("twin", [_gnd(c - turn)]); for s in [1.0, -1.0]: _v({"f": "ring", "at": _hip(c + turn * s), "u": -turn * s, "n": maxi(_many(11), 3), "arc": 1.5, "s": 9.0 * _pace(), "r0": 0.8, "life": 4.2}), 0.5)
	_beat(1.7, 5.4, func(_i): var d := _flat(position).cross(Vector3.UP); _line(_gnd(target.global_position - d * 22.0), d, 44.0, 1.6, 1.05, 20.0), 1.1); return 6.8
func _a_noor_thread() -> float:     # somebody pulls at it, and then all of it is pulled. It is open at one end only
	_named("noor_thread"); var gap := 3.3
	for w in 2: _then(0.1 + gap * w, func():
		var c := _hip(target.global_position); var a := randf() * TAU; var side := _side(); var n := 20 + _many(44); var l := range(n).map(func(k): return c + _dir(a + side * k * TAU * 1.55 / n) * (6.0 + 9.0 * k / n)); var T := 2.1
		for g in 8: var part := l.slice(g * n / 8, (g + 1) * n / 8); sched(0.16 * g, func(): _linger(part, T - 0.16 * g))
		sched(T, func(): _act("snap"); for g in 4: var part := l.slice(g * n / 4, (g + 1) * n / 4); sched(0.14 * g, func(): _let_go(part, func(x, _k): return (c - x).rotated(Vector3.UP, side * 0.35) * Vector3(1, 0, 1) + Vector3(0.01, 0, 0), 8.5 * _pace(), {"life": 3.2}))))
	_beat(1.2, gap * 2.0, func(i): _volley(4 + i % 2, 0.6, 11.0), 1.2); return gap * 2.0 + 0.9
func _a_noor_blink() -> float:      # every time you look she is somewhere else, and has left something there. All of it is for you
	_named("noor_blink"); spots.clear(); var n := 6; var gap := lerpf(0.72, 0.6, rush); var T := 0.4 + gap * n + 0.5
	for i in n: _then(0.3 + gap * i, func():
		_glide(randf_range(9.0, 14.0)); still_t = 2.0; sched(0.42, func(): var c := _hip(position); var l := _ring_of(c, 1.9, maxi(_many(11), 4), i); _linger(l, maxf(T - 0.72 - gap * i, 0.2)); spots.append(l); _tele(_gnd(position), 3.2, 0.95, 16.0)))
	sched(T, func():
		_act("snap"); for q in spots: _let_go(q, func(x, k): return _aim(target, x).rotated(Vector3.UP, 0.16 * (k % 5 - 2)) * Vector3(1, 0, 1), 12.0 * _pace(), {"life": 4.0})
		spots.clear())
	_beat(0.9, T, func(i): _volley(5 + i % 2, 0.9, 10.0), 0.8); return T + 1.5
func _a_noor_fold() -> float:       # once this way, once that way, and then across the middle. Stay inside of the folds, and leave for the last one
	_named("noor_fold"); var gap := lerpf(2.5, 2.2, rush)
	for w in 3: _then(0.1 + gap * w, func():
		var c: Vector3 = target.global_position; var u := _way(); var s := u.cross(Vector3.UP); _act("snap")
		for k in 2: var o := 4.4 * (1.0 - 2.0 * k); _line(_gnd(c + s * o - u * 21.0), u, 42.0, 2.0, 1.0, 20.0); _line(_gnd(c + u * o - s * 21.0), s, 42.0, 2.0, 1.4, 20.0)
		for k in 2: var d := (u + s * (1.0 - 2.0 * k)).normalized(); _line(_gnd(c - d * 21.0), d, 42.0, 2.0, 2.05, 24.0)
		sched(2.05, func(): _v({"f": "ring", "at": _hip(c), "u": u, "n": _many(28), "s": 9.0 * _pace(), "r0": 1.0, "life": 4.0})))
	_beat(0.65, gap * 3.0, func(i): _wheel(15, 7.0, i * 0.29), 0.9); return gap * 3.0 + 0.7
func _a_noor_pause() -> float:      # they set off, they think better of it, and then they go on
	_named("noor_pause"); _sit(7.0, 10.0); _beat(1.05, 5.4, func(i):
		_pause(26, 15.0 + 5.0 * (i % 2), 0.9, i * 0.19, func(l): var h := _heart(l); _linger(l, 0.75); sched(0.74, func(): _act("snap"); _let_go(l, func(x, k): return ((x - h) * Vector3(1, 0, 1)).rotated(Vector3.UP, 0.5 if k % 2 else -0.5), 8.0 * _pace(), {"life": 4.5}))), 0.3)
	_beat(1.5, 5.6, func(i): _bomb(_place(i, 3.0, 6.0), 3.6, 1.1, 8, 18.0), 1.0); return 7.0
func _last() -> float:         # rings that wait around you, each with a door. She closes them one by one
	_named("noor_last"); _sit(8.0, 8.0); spots.clear(); var c: Vector3 = target.global_position; c.y = _gnd(c).y + 1.1; var way := _side(); var N := 6
	for i in N: var r := 9.0 + 3.0 * i; var a := randf() * TAU; var go := 2.4 + 0.75 * i; var ring := {"f": "ring", "at": c, "u": _dir(a), "arc": TAU * lerpf(0.72, 0.82, heat), "n": _many(20.0 + 5.0 * i), "r0": r, "look": 0}; _then(0.15 * i, func(): _v(ring.merged({"s": 0.02, "life": go - 0.15 * i}))); _then(go, func(): _act("snap"); _v(ring.merged({"s": -8.0, "life": r / 8.0})))
	for i in 5: _then(1.6 + 1.1 * i, func(): var d := _dir(way * i * 0.9); _line(_gnd(target.global_position - d * 22.0), d, 44.0, 1.5, 1.0, 22.0))
	return 7.8

func on_act(k: String, a: Array) -> void:
	match k:
		"glide": Fx.beam(a[0] + Vector3.UP * 2.0, a[1] + Vector3.UP * 2.0, Color("dff2ff"), 0.5, 0.35); Fx.shell(a[1] + Vector3.UP * 0.3, 3.0, me().c, 0.5, true)
		"drop": Fx.shell(a[0] + Vector3.UP * 0.2, 6.0, Color("a9c4ff"), 0.9, true); Sfx.at("lady_bell", a[0], -8.0, 1.3)
		"twin": Fx.beam(a[0], a[0] + Vector3.UP * 4.5, Color("dff2ff"), 0.9, 0.5); Fx.shell(a[0] + Vector3.UP * 2.0, 2.6, Color("dff2ff"), 0.45)
		"snap": Fx.shell(center(), 5.0, Color("dff2ff"), 0.4, true); Sfx.at("lady_bell", position, -4.0, 1.7); doll.arm.r = 1.0
		"space": Fx.word(center() + Vector3.UP * 3.6, Loc.t("Too far.") if a[0] else Loc.t("Too close."), Color("dff2ff"), true); Sfx.at("chime", position, 0.0, 0.7 if a[0] else 0.9)
		_: super(k, a)

# ------------------------------------------------------------------ what everybody sees, and hears
func _hush_all() -> void:
	## Everything but what warns you steps back as long as she is near. Sfx lets go of it by itself.
	if World.I.cam_pos.distance_to(position) < 80.0: Sfx.duck = maxf(Sfx.duck, 1.7)
func _aside(dt: float) -> void:
	_hush_all(); if randf() < dt * 3.0: Fx.p(center() + Fx.rv() * 2.2, Vector3.ZERO, Color("dff2ff"), 2.4, 0.1, 0.02)
func _walk(dt: float, _up_: float) -> void: doll.animate(dt, 0.0, true, 0.0, 0.0)      # she does not take steps
func _shell(dt: float) -> void:
	## The statue comes along, the size of a cat, a little behind her. It has not said a word either.
	var k := IDOL; var to := position + Basis(Vector3.UP, yaw) * Vector3(-2.6, 3.4, 1.6); if idol == Vector3.ZERO: idol = to
	idol = idol.lerp(to, 1.0 - exp(-dt * 2.2))
	idol_yaw = lerp_angle(idol_yaw, yaw, 1.0 - exp(-dt * 2.0)); root.top_level = true; root.global_transform = Transform3D(Basis(Vector3.UP, idol_yaw).scaled(Vector3.ONE * k), idol + Vector3.UP * sin(bt * 1.1) * 0.15)
