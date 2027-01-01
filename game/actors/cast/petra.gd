extends Persona
## PETRA, THE INSPECTOR. She is small, she glows, and she hardly ever stands still: she sprints, slides and vaults from one finding to the next, with three
## cockroaches behind her. Everything she does is an inspection, and while it lasts she fills in a report about you. What is in it you learn when it is
## over, everybody their own. Her story is in core/tales/petra.gd.

const CARE := 10.0             # metres that everybody has to keep, for their own safety
static func care() -> float: return 8.0 if Story.home("petra") else CARE      # she has become reckless
const LIME := Color("9dff5a"); const BAD := Color("ff4a55"); const TAPE := Color("ffd23f")

var still_t := 0.0             # host: how much longer she stands where she is
var marks: Array = []          # what she has put up: [node, seconds left, where, how high it hangs until it comes down]
var strips: Array = []         # tape: [node, from, which way, how long, seconds so far, when it shoots out, and how long it stays]
var pets: Array = []           # Gerald and the others: [rig, where, facing]
var way: PackedVector3Array = PackedVector3Array()      # where she ran, for them to follow
# the report
var hits := 0; var shook := 0.0; var tumbles := 0; var was_down := false
var idle_s := 0.0; var far_s := 0.0; var near_s := 0.0; var high_s := 0.0; var seen_s := 0.0

func _init() -> void:
	who = "petra"; split = 1.0; fast = 21.0; near_r = [5.0, 12.0]
	cards = {"petra_tape": "Measuring Up", "petra_ten": "The Ten Metre Rule", "petra_find": "Findings One to Seven", "petra_stamp": "Passed or Pending", "petra_spot": "Spot Check", "petra_roach": "They Are Harmless",
		"petra_fence": "Cordoned Off", "petra_drill": "Evacuation Drill", "petra_walk": "The Shortest Route", "petra_except": "Exception Granted", "petra_siren": "Testing the Alarm", "petra_press": "Pressure Test",
		"petra_permit": "No Permit for That", "petra_height": "Working at Height", "petra_last": "Overall Impression", "petra_eight": "The Eight Metre Rule"}

# ------------------------------------------------------------------ what she carries
static var _paint := {}
static func paint(c: Color) -> ShaderMaterial:
	if not _paint.has(c): var m := ShaderMaterial.new(); m.shader = load("res://shaders/actor.gdshader"); m.set_shader_parameter("glow_col", c); _paint[c] = m
	return _paint[c]
static var _forms := {}
static func shape(k: String) -> ArrayMesh:
	if _forms.has(k): return _forms[k]
	var m := Mk.new()
	match k:
		"arrow": m.box(Vector3(0, 0, 0.45), Vector3(0.5, 0.06, 1.5), GL); for s in [-1, 1]: m.at(Vector3(s * 0.42, 0, -0.45), Vector3(0, -s * 0.8, 0)); m.box(Vector3.ZERO, Vector3(0.44, 0.06, 1.5), GL)
		"strip": m.box(Vector3(0, 0, -0.5), Vector3(0.05, 0.42, 1.0), Color("ffd23f")); m.box(Vector3(0, 0.17, -0.5), Vector3(0.07, 0.06, 1.0), GL); m.box(Vector3(0, -0.17, -0.5), Vector3(0.07, 0.06, 1.0), Color("2a2a30"))
		"post": m.cyl(Vector3(0, 0.02, 0), 0.55, 0.45, 0.14, Color("2a2a30"), 8); m.cyl(Vector3(0, 0.75, 0), 0.3, 0.05, 1.4, Color("ff7a2e"), 9); m.cyl(Vector3(0, 0.7, 0), 0.235, 0.165, 0.3, Color("f4f6ff"), 9)
		"stamp": m.box(Vector3(0, 0.35, 0), Vector3(5.4, 0.5, 2.6), GL); m.box(Vector3(0, 0.95, 0), Vector3(5.8, 0.8, 3.0), Color("8a5a3c")); m.cyl(Vector3(0, 2.2, 0), 0.8, 0.5, 1.9, Color("a8703f"), 9); m.ball(Vector3(0, 3.5, 0), Vector3.ONE * 0.9, Color("a8703f"), 9, 6)
		"star": for i in 5: var a := i * TAU / 5.0; var o := [Vector3(sin(a) * 0.5, cos(a) * 0.5, 0), Vector3(sin(a + TAU / 10.0) * 0.21, cos(a + TAU / 10.0) * 0.21, 0), Vector3(sin(a - TAU / 10.0) * 0.21, cos(a - TAU / 10.0) * 0.21, 0)]; for z in [-0.09, 0.09]: var c := Vector3(0, 0, z); m.tri(c, o[0], o[1], GL); m.tri(c, o[1], o[0], GL); m.tri(c, o[2], o[0], GL); m.tri(c, o[0], o[2], GL)
	_forms[k] = m.mesh(); return _forms[k]
static func thing(k: String, c: Color) -> MeshInstance3D: var n := MeshInstance3D.new(); n.mesh = shape(k); n.material_override = paint(c); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return n

func _on(part: String, m: Mk, at := Vector3.ZERO, turn := Vector3.ZERO) -> void: var n := MeshInstance3D.new(); n.mesh = m.mesh(); n.material_override = doll.mat; n.position = at; n.rotation = turn; doll.parts[part].add_child(n)
func _dress() -> void:
	var board := Mk.new(); board.box(Vector3.ZERO, Vector3(0.4, 0.54, 0.03), Color("9a643c")); board.box(Vector3(0, -0.02, -0.02), Vector3(0.34, 0.44, 0.02), Color("f4ecd2")); board.at(Vector3(0.01, -0.03, -0.014), Vector3(0, 0, -0.05)); board.box(Vector3.ZERO, Vector3(0.34, 0.44, 0.02), Color("d8ceb0")); board.at(); board.box(Vector3(0, 0.25, -0.03), Vector3(0.18, 0.07, 0.04), Color("a8b2c0")); board.box(Vector3(0, 0.285, -0.03), Vector3(0.08, 0.04, 0.03), Color("32363f"))
	Guise.word(board, "4 PAGES", Vector3(0, 0.165, -0.032), 0.0095, Color("32363f")); for i in 5: var y := 0.1 - i * 0.055; board.box(Vector3(0.03 - 0.02 * (i % 2), y, -0.032), Vector3(0.2 - 0.04 * (i % 2), 0.014, 0.008), Color("6a7088") if i != 2 else BAD); board.box(Vector3(-0.125, y, -0.032), Vector3(0.028, 0.028, 0.008), Color("3f9a3a") if i != 2 else BAD)      # finding three is you
	Guise.heart(board, Vector3(0.11, -0.19, -0.032), 0.05, Color("f0a8a0"), Vector3(0, 0, 0.2), 0.008); board.box(Vector3(0, 0.02, 0.018), Vector3(0.3, 0.34, 0.008), Color("7c4c2c")); Guise.star(board, Vector3(-0.055, 0.02, 0.026), 0.055, Color("ffd23f"), Vector3.ZERO, 0.01); Guise.star(board, Vector3(0.055, 0.02, 0.026), 0.055, Color("ffd23f"), Vector3.ZERO, 0.01)      # two stars. Cramped
	_on("forel", board, Vector3(0.0, -0.43, -0.13), Vector3(-0.5, 0.3, 0))
	var case := Mk.new(); case.at(Vector3.ZERO, Vector3(0, 0, PI * 0.5)); case.cyl(Vector3.ZERO, 0.17, 0.17, 0.13, TAPE, 12); case.cyl(Vector3.ZERO, 0.178, 0.178, 0.05, Color("32363f"), 12); case.cyl(Vector3.ZERO, 0.11, 0.11, 0.15, Color("e8862a"), 10); case.cyl(Vector3.ZERO, 0.05, 0.05, 0.17, GL, 8); case.at(); case.box(Vector3(0, 0.16, -0.14), Vector3(0.05, 0.016, 0.38), Color("f4ecd2")); for i in 7: case.box(Vector3(0.008, 0.162, -0.02 - i * 0.045), Vector3(0.034 if i % 3 else 0.05, 0.016, 0.008), Color("32363f") if i % 3 else BAD)
	case.box(Vector3(0, 0.145, -0.33), Vector3(0.07, 0.05, 0.014), Color("c8d0d8")); _held(case)

func _come() -> void:
	if Story.home("petra"): cards.petra_ten = cards.petra_eight
	if pets.is_empty(): for i in 3: var r := Rig.new(); get_parent().add_child(r); r.build("roach", Color("7a4a2a").lightened(0.08 * i), Color("c98a4a"), Color("c98a4a"), LIME, [0.62, 0.5, 0.42][i]); pets.append([r, position, 0.0])
	Sfx.at("signal", position, 2.0)
func _exit_tree() -> void:
	super(); for q in pets: if is_instance_valid(q[0]): q[0].queue_free()
	pets.clear(); _tidy()
func _tidy() -> void:
	for q in marks + strips: if is_instance_valid(q[0]): q[0].queue_free()
	marks.clear(); strips.clear()

# ------------------------------------------------------------------ how she gets around
func _move(dt: float) -> void:
	if still_t > 0.0 and leap.is_empty() and not mode in ["brace", "charge"]:
		still_t -= dt; var o := target.global_position - position; yaw = lerp_angle(yaw, atan2(-o.x, -o.z), 1.0 - exp(-dt * 9.0)); vel = Vector3.ZERO; kbv = Vector3.ZERO; position = _gnd(position); return
	super(dt); position.y = maxf(position.y, _gnd(position).y)
func _wait_here(secs: float) -> void: still_t = secs; vel = Vector3.ZERO
func _in(p: Vector3, edge := 5.0) -> Vector3: var f := Vector2(p.x - arena.x, p.z - arena.z).limit_length(arena_r - edge); return _gnd(Vector3(arena.x + f.x, p.y, arena.z + f.y))
func _all_but(q: Vector3, keep: float, t: float, dmg: float) -> void:
	## Everything around goes off, one place does not.
	for k in 10: _tele(_gnd(q + _dir(k * TAU / 10.0) * (keep + 4.5)), 4.4, t, dmg, 8)
	for k in 49: var c := target.global_position + Vector3((k % 7 - 3) * 8.4, 0, (k / 7 - 3) * 8.4); if Vector2(c.x - q.x, c.z - q.z).length() > keep + 9.0 and c.distance_to(arena) < arena_r + 4.0 and Vector2(k % 7 - 3, k / 7 - 3).length() < 3.7: _tele(_gnd(c), 5.8, t, dmg, 8)

# ------------------------------------------------------------------ a routine inspection
func _a_petra_tape() -> float:     # out in a line, exactly as far as you are away, and back again. What it brings along flies off to both sides
	_named("petra_tape"); _beat(1.45, SPELL - 1.0, func(i):
		var c := _gnd(position); var d := _flat(position).rotated(Vector3.UP, [0.0, 0.16, -0.16][i % 3]); var l := 36.0; _wait_here(1.5); _act("p_strip", [c, d, l, 1.0, 0.45, true]); _line(c, d, l, 1.5, 1.0, 20.0)
		sched(1.45, func(): var s := d.cross(Vector3.UP); var n := _many(18); _let_go(range(n * 2).map(func(k): return c + d * (3.0 + (k / 2 + 0.5 * (k % 2)) * (l - 4.0) / n) + Vector3.UP * 1.1), func(_x, k): return s * (1.0 if k % 2 else -1.0), 6.5 * _pace(), {"life": 3.6})), 0.3)
	_beat(0.75, SPELL, func(i): _wheel(18, 7.0, i * 0.27), 0.9); return SPELL + 0.6
func _a_petra_ten() -> float:      # she comes to you, and wants you ten metres away from her
	_named("petra_ten"); _beat(1.75, SPELL - 1.4, func(i):
		var q := _in(target.global_position - _flat(position) * 5.0); _leap(q, 0.4, 2.4); _wait_here(1.5); _act("p_ten", [q, 1.55, care()]); _tele(q, care(), 1.55, 24.0, 8)
		sched(1.55, func(): for k in 2: _v({"wait": 0.3 * k, "f": "ring", "at": q + Vector3.UP * 1.1, "u": _dir(i * 0.7 + k * 0.1), "n": _many(30), "s": 7.0 * _pace(), "r0": care(), "life": 4.0})), 0.2)
	_beat(0.9, SPELL, func(i): _volley(5 + i % 2, 1.1, 9.0), 0.8); return SPELL + 0.8
func _a_petra_find() -> float:     # seven marks, and she reads out the numbers. Where one has been dealt with nothing is left to find
	_named("petra_find"); var gap := 0.5 * _slack(); var waves := 2 if gap < 0.62 else 1
	for w in waves: _then(0.2 + w * 3.9, func():
		var c: Vector3 = target.global_position; var a := randf() * TAU; var l := [c]; for k in 6: l.append(c + _dir(a + k * TAU / 6.0) * 6.8)
		l = l.map(func(q): return _gnd(q)); l.shuffle(); _act("p_find", [l, 1.3, gap]); for k in 7: _tele(l[k], 4.5, 1.3 + gap * k, 20.0, 8))
	_beat(0.8, waves * 3.9, func(i): _volley(6 + i % 2, 0.9, 9.0) if i % 2 else _wheel(24, 7.0, i * 0.3), 1.2); return 1.6 + gap * 7.0 + (waves - 1) * 3.9
func _a_petra_stamp() -> float:    # nine stamps at a time. It is written on them which ones to stand under
	_named("petra_stamp"); var t := 1.65; _beat(1.95, SPELL - 1.6, func(_i):
		var c: Vector3 = target.global_position; var g := randf() * TAU; var fine := [1, 3, 5, 7].pick_random() as int; var too := 8 - fine; var l := []
		for k in 9: var q := _gnd(c + Vector3((k % 3 - 1) * 8.2, 0, (k / 3 - 1) * 8.2).rotated(Vector3.UP, g)); var good := k == fine or k == too; l.append([q, good]); if not good: _tele(q, 4.9, t, 24.0)
		_act("p_stamp", [l, t]))
	_beat(0.75, SPELL, func(i): _wheel(22, 7.5, i * 0.3), 1.0); return SPELL + 0.8
func _a_petra_spot() -> float:     # right behind you, wherever you go. Do not stop
	_named("petra_spot"); _beat(0.31, SPELL - 0.8, func(i): var q := _gnd(target.global_position + Vector3(target.velocity.x, 0, target.velocity.z).limit_length(9.0) * 0.12); _tele(q, 2.9, 0.95, 16.0, 8); _act("p_spot", [q, i % 5 == 4]), 0.2)
	_beat(1.05, SPELL, func(i): _volley(6 + i % 2, 1.3, 9.0), 0.8); _beat(1.2, SPELL, func(i): _wheel(20, 7.0, i * 0.4), 1.1); return SPELL + 0.4
func _a_petra_roach() -> float:    # out of three holes, low and in curves. She is very sorry about it
	_named("petra_roach"); _act("p_say", ["roach"]); var a := randf() * TAU; var c: Vector3 = target.global_position; var holes := range(3).map(func(k): return _gnd(c + _dir(a + k * TAU / 3.0) * 14.0)); _act("p_holes", [holes, SPELL])
	_beat(0.27, SPELL - 0.4, func(i): var q: Vector3 = holes[i % 3]; var u: Vector3 = target.global_position - q; u.y = 0.0; _v({"f": "ring", "at": q + Vector3.UP * 0.55, "u": u.normalized() + Vector3(0.01, 0, 0), "arc": 1.7, "n": _many(9), "s": 6.5 * _pace(), "w": 0.55 if (i / 3) % 2 else -0.55, "r0": 0.6, "life": 4.6, "look": Barrage.DART, "c": 12, "c2": 0, "size": 0.72}), 1.0)
	return SPELL + 0.6

# ------------------------------------------------------------------ an unannounced one
func _a_petra_fence() -> float:    # once around you with the tape, very fast. Be out before the end meets the beginning
	_named("petra_fence"); var T := 2.3 * lerpf(1.25, 1.0, rush); for w in 2: _then(0.2 + w * (T + 1.5), func():
		var c := _gnd(target.global_position); var n := 9; var R := 8.8; var o := position - c; var a := atan2(o.x, o.z); var side := _side(); var at := func(k: int) -> Vector3: return _gnd(c + _dir(a + side * k * TAU / n) * R)
		_leap(at.call(0), 0.3, 1.5); _tele(c, R - 0.4, T + 0.75, 26.0, 8)
		for k in n: sched(0.3 + k * T / n, func(): var p: Vector3 = at.call(k); var q: Vector3 = at.call(k + 1); var left := T + 0.75 - k * T / n; _leap(q, T / n, 0.0); _act("p_strip", [p, (q - p).normalized(), p.distance_to(q), 0.0, left, false]); _line(p, q - p, p.distance_to(q), 0.45, left, 10.0))
		sched(T + 0.75, func(): _v({"f": "ring", "at": c + Vector3.UP * 1.1, "u": _dir(a), "n": _many(26), "s": 8.0 * _pace(), "r0": 2.0, "life": 4.0})))
	_beat(0.6, T * 2.0 + 1.6, func(i): _wheel(14, 7.0, i * 0.5), 1.0); return 1.6 + 2.0 * (T + 1.0)
func _a_petra_drill() -> float:    # to the assembly point, quickly and quietly. It is never where it was
	_named("petra_drill"); _act("p_say", ["drill"]); var t := 2.2 * lerpf(1.25, 1.0, rush); var from := [_gnd(target.global_position)]; var o := position - target.global_position; var a := [atan2(o.x, o.z) + 0.5 * _side()]; for w in 3: _then(0.2 + (t + 0.15) * w, func():
		if w == 0 or from[0].distance_to(target.global_position) > 9.0: from[0] = _gnd(target.global_position)
		var q := _in(from[0] + _dir(a[0]) * 12.5, 7.0); if q.distance_to(from[0]) < 9.0: a[0] += PI * 0.75; q = _in(from[0] + _dir(a[0]) * 12.5, 7.0)
		_act("p_drill", [from[0], q, t]); _all_but(q, 4.6, t, 17.0); from[0] = q; a[0] += randf_range(0.8, 1.6) * _side())
	_beat(0.7, t * 3.0, func(i): _wheel(15, 7.5, i * 0.35), 0.9); return 0.7 + (t + 0.15) * 3.0
func _a_petra_walk() -> float:     # her way through is drawn on the ground, with numbers. Then she walks it, so to speak
	_named("petra_walk"); var gap := 0.4 * _slack(); var n := 6; var R := 16.0; var waves := 2 if gap < 0.52 else 1
	for w in waves: _then(0.2 + w * 3.9, func():
		var c: Vector3 = target.global_position; var a := randf() * TAU; var side := _side(); var p := range(n + 1).map(func(k): return _gnd(c + _dir(a + side * (k * (PI - 0.3) - 0.12 * (k % 2))) * R)); _leap(p[0], 0.7, 3.0); sched(0.7, func(): _wait_here(0.4)); _act("p_route", [p, 1.1, gap])
		for k in n:
			var d: Vector3 = p[k + 1] - p[k]; _line(p[k], d, d.length(), 1.7, 1.1 + gap * k, 20.0); sched(1.1 + gap * k - 0.05, func(): _leap(p[k + 1], minf(gap, 0.36), 0.0))
			sched(1.3 + gap * k, func(): var s := d.normalized().cross(Vector3.UP); var m := _many(4); _let_go(range(m).map(func(j): return p[k] + d * ((j + 0.5) / m) + Vector3.UP * 1.1), func(_x, j): return s * (1.0 if j % 2 else -1.0), 5.0, {"life": 2.6})))
	_beat(0.75, waves * 3.9, func(i): _wheel(14, 7.0, i * 0.31), 1.0); return 1.6 + gap * n + (waves - 1) * 3.9
func _a_petra_except() -> float:   # for once it is out there that glows, and not where she is. So come here
	_named("petra_except"); _act("p_say", ["except"]); var t := 1.7 * lerpf(1.2, 1.0, rush); var a := randf() * TAU; for w in 3: _then(0.2 + (t + 0.35) * w, func():
		var q := _in(target.global_position + _dir(a + w * 2.1) * 9.0, 8.0); _leap(q, 0.45, 3.0); _wait_here(t + 0.2); _act("p_near", [q, 6.2, t]); _all_but(q, 6.2, t, 24.0))
	_beat(0.7, (t + 0.35) * 3.0, func(i): _wheel(12, 5.5, i * 0.33), 1.0); return 0.6 + (t + 0.35) * 3.0
func _a_petra_siren() -> float:    # two arms that go round. Close to her you hardly have to hurry
	_named("petra_siren"); var c := _in(target.global_position - _flat(position) * 6.5, 12.0); var way_ := _side(); var a := atan2(target.global_position.x - c.x, target.global_position.z - c.z) + PI * 0.5; _leap(c, 0.5, 3.0); _wait_here(SPELL + 0.6)
	_beat(0.3, SPELL - 1.0, func(i): var d := _dir(a + way_ * i * 0.25); for s in [1.0, -1.0]: _line(c, d * s, 44.0, 1.9, 1.05, 16.0, 8), 0.5)
	_beat(0.7, SPELL, func(i): _wheel(20, 6.5, i * 0.29), 1.0); return SPELL + 0.6
func _a_petra_press() -> float:    # three valves, one after the other. What comes out of them runs along the floor, so jump
	_named("petra_press"); var a := randf() * TAU; _beat(1.75, SPELL - 1.2, func(i): var q := _in(target.global_position + _dir(a + i * TAU / 3.0 + 0.3) * 9.0); _leap(q, 0.5, 5.0); _tele(q, 3.0, 0.95, 16.0, 8); sched(0.95, func(): _act("p_valve", [q]); _ring(q, 30.0, 13.0, 15.0, 8); _v({"f": "ring", "at": q + Vector3.UP * 1.1, "u": _dir(i * 0.5), "n": _many(13), "s": 6.0 * _pace(), "r0": 1.5, "life": 4.5})), 0.3)
	return SPELL + 0.8

# ------------------------------------------------------------------ answers, and the end
func _a_petra_permit() -> float:   # whatever somebody has put up around her
	_named("petra_permit"); _act("p_say", ["permit"]); var q := _gnd(position); _wait_here(1.8); _tele(q, 24.0, 1.6, 0.0); _tele(q, 8.0, 1.6, 24.0, 8); sched(1.6, func(): _act("purge", [q, 24.0])); return 2.6
func _a_petra_height() -> float:   # nobody up there wears a harness
	_named("petra_height"); for w in 3: sched(0.5 + 0.85 * w, func():
		for p in _high(): _flak(p, 4.6, 1.1, 8); if w > 0: _reel(p, 9.0))
	_beat(0.9, 3.0, func(i): _volley(5 + i % 2, 0.8, 11.0), 0.8); return 3.8
func _last() -> float:             # out of five
	_named("petra_last"); var gap := 1.35 * lerpf(1.2, 1.0, rush); for i in 5: _then(0.3 + gap * i, func():
		var q := _place(0, 0.0, 0.0); var at := _in(q + _way() * 7.0); _leap(at, 0.45, 4.0); _act("p_star", [q, i, 1.15]); _tele(q, 6.4, 1.15, 26.0, 8)
		sched(1.15, func(): _v({"f": "ring", "at": q + Vector3.UP * 1.1, "u": _dir(i * 0.4), "n": _many(40), "star": 5.0, "amp": 0.34, "s": 8.0 * _pace(), "r0": 1.5, "life": 4.5, "look": Barrage.STAR, "c": 1, "c2": 15}); if i % 2: _ring(q, 26.0, 14.0, 15.0, 8)))
	_beat(0.9, gap * 5.0, func(i): _wheel(12, 6.5, i * 0.3), 1.0); return 1.6 + gap * 5.0

# ------------------------------------------------------------------ what everybody sees
func _put(n: Node3D, q: Vector3, secs: float, hang := 0.0) -> void: get_parent().add_child(n); n.global_position = q + Vector3.UP * hang; marks.append([n, secs, q, hang])
func _word(q: Vector3, s: String, c: Color, secs: float, size := 1.0, high := 1.5) -> void:
	var l := Label3D.new(); l.font = Kit.font("head"); l.text = s; l.font_size = 110; l.outline_size = 34; l.pixel_size = 0.011 * size; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.modulate = c; l.outline_modulate = Color(0.05, 0.06, 0.1); l.visibility_range_begin = 5.6; _put(l, q + Vector3.UP * high, secs)
func on_act(k: String, a: Array) -> void:
	match k:
		"p_strip": var n := thing("strip", TAPE); get_parent().add_child(n); n.visible = false; n.global_position = a[0] + Vector3.UP * 1.0; n.basis = Combat._look(a[1]); strips.append([n, a[0], a[1], a[2], 0.0, a[3], a[4]]); if a[5]: _measure(a[0])
		"p_ten": if _mine(a[0], 22.0): _word(a[0], "%d m" % int(a[2]), BAD, a[1], 1.4, 4.6)
		"p_find":
			for i in 7: _word(a[0][i], str(i + 1), TAPE, a[1] + a[2] * i, 1.5)
			for i in 7: _later(a[1] + a[2] * i, func(): Sfx.at("slot", a[0][i], 0.0, 0.8 + 0.09 * i))
		"p_stamp":
			for q in a[0]:
				_word(q[0], Loc.t("PASSED") if q[1] else Loc.t("FAILED") if Story.home("petra") else Loc.t("PENDING"), LIME if q[1] else BAD, a[1] + 0.35, 0.95, 1.9); _put(thing("stamp", LIME if q[1] else BAD), q[0], a[1] + 0.35, 11.0); if q[1]: Combat.I._tele_visual(q[0], 3.3, a[1], LIME)
			_later(a[1], func(): Fx.I.add_shake(0.35); for q in a[0]: Fx.smoke(q[0], Color(0.8, 0.78, 0.7), 4, 1.8); if q[1]: Fx.shell(q[0], 4.0, LIME, 0.4, true))
			_later(a[1], func(): Sfx.at("thud", a[0][4][0], 3.0, 0.8))
		"p_spot": Sfx.at("slot", a[0], -9.0, 1.5); if a[1]: _word(a[0], "?", LIME, 0.9, 1.0)
		"p_holes": for q in a[0]: _put(thing("post", TAPE), q + Vector3.RIGHT * 1.3, a[1]); Fx.smoke(q, Color(0.3, 0.26, 0.2), 6, 2.0); Combat.I._tele_visual(q, 1.6, a[1], Color("b87a45"))
		"p_drill":
			var d: Vector3 = a[1] - a[0]; d.y = 0.0; var n := maxi(int(d.length() / 2.4), 1); for i in n: var m := thing("arrow", LIME); m.rotation.y = atan2(-d.x, -d.z); var q: Vector3 = a[0] + d * ((i + 0.5) / n); _put(m, World.I.height(q.x, q.z, q.y) * Vector3.UP + Vector3(q.x, 0.3, q.z), a[2])
			Combat.I._tele_visual(a[1], 4.6, a[2], LIME); _word(a[1], Loc.t("EXIT"), LIME, a[2], 1.2, 2.4); Sfx.at("signal", a[1], 0.0)
		"p_route":
			for i in a[0].size() - 1: _word((a[0][i] as Vector3).lerp(a[0][i + 1], 0.2), str(i + 1), TAPE, a[1] + a[2] * i, 1.2)
			for i in a[0].size() - 1: _later(a[1] + a[2] * i, func(): Sfx.at("dash", a[0][i], 0.0, 1.0 + 0.05 * i))
		"p_near": Combat.I._tele_visual(a[0], a[1], a[2], LIME); _word(a[0], "0 m", LIME, a[2], 1.1, 5.0)
		"p_valve": Fx.shell(a[0], 5.0, LIME, 0.4, true); Fx.debris(a[0], Color("8a9a5a"), 10, 9.0); Fx.I.add_shake(0.25); Sfx.at("boom", a[0], 0.0, 1.2)
		"p_star": for i in a[1] + 1: var m := thing("star", TAPE); m.scale = Vector3.ONE * 1.7; _put(m, a[0] + Vector3((i - a[1] * 0.5) * 1.9, 3.0, 0), a[2])
		"p_say": bark(a[0])
		"phase", "mode": _tidy(); still_t = 0.0; super(k, a)
		_: super(k, a)
func _mine(q: Vector3, r: float) -> bool: return Game.player and Game.player.global_position.distance_to(q) < r
func _measure(from: Vector3) -> void: if _mine(from, 45.0): Fx.word(Game.player.center() + Vector3.UP * 1.2, "%.1f m" % Game.player.global_position.distance_to(from), TAPE, false, 1.4); Sfx.at("slice", from, -2.0, 1.5)

func _aside(dt: float) -> void:
	_report(dt); _follow(dt)
	var up := position.y - World.I.height(position.x, position.z, position.y); var roll := smoothstep(0.6, 2.2, up); var slides := up < 0.6 and spd > 27.0
	doll.rotation.x = lerp_angle(doll.rotation.x, -roll * 0.9 if up > 0.6 else 1.0 if slides else 0.0, 1.0 - exp(-dt * 14.0)); doll.rotation.z = lerpf(doll.rotation.z, 0.3 if slides else 0.0, 1.0 - exp(-dt * 10.0))
	if spd > 9.0 and randf() < dt * 30.0: Fx.p(position + Vector3(randf_range(-0.5, 0.5), 0.3, randf_range(-0.5, 0.5)), Vector3.UP * 1.2, Color(LIME, 0.8), 0.9, 0.3, 0.05)
	for m in marks.duplicate():
		m[1] -= dt; if m[1] <= 0.0: m[0].queue_free(); marks.erase(m); continue
		if m[3] > 0.0: var y := clampf((m[1] - 0.35) / 0.2, 0.0, 1.0); m[0].global_position = m[2] + Vector3.UP * m[3] * y
	for s in strips.duplicate():
		s[4] += dt; var u := clampf((s[4] - s[5]) / 0.09, 0.0, 1.0) * (1.0 - clampf((s[4] - s[5] - s[6]) / 0.14, 0.0, 1.0)); s[0].visible = u > 0.01; s[0].scale = Vector3(1, 1, maxf(s[3] * u, 0.01)); if s[4] - dt < s[5] and s[4] >= s[5]: Sfx.at("swing", s[1], -4.0, 1.6)
		if s[4] > s[5] + s[6] + 0.15: s[0].queue_free(); strips.erase(s)
func _follow(dt: float) -> void:
	## They run where she ran, a little later each.
	if way.is_empty() or way[0].distance_to(position) > 0.8: way.insert(0, position); if way.size() > 24: way.resize(24)
	for i in pets.size():
		var q: Array = pets[i]; var to: Vector3 = way[mini(3 + i * 3, way.size() - 1)]; var o: Vector3 = to - q[1]; o.y = 0.0; var mv := o.limit_length(26.0 * dt) if o.length() > 0.6 else Vector3.ZERO; q[1] += mv; q[1].y = World.I.height(q[1].x, q[1].z, position.y); if mv.length() > 0.001: q[2] = lerp_angle(q[2], atan2(-mv.x, -mv.z), 1.0 - exp(-dt * 12.0))
		q[0].global_position = q[1]; q[0].rotation.y = q[2]; q[0].animate(dt, mv.length() / maxf(dt, 0.001))

# ------------------------------------------------------------------ the report. Yours is about you, and only you get to see it
func _report(dt: float) -> void:
	var p := Game.player; if p == null or safe(): return
	seen_s += dt; if p.shaken > shook + 0.02: hits += 1
	shook = p.shaken; if p.down and not was_down: tumbles += 1
	was_down = p.down; if p.down: return
	var d := p.global_position.distance_to(position); far_s += dt if d > 26.0 else 0.0; near_s = near_s + dt if d < 4.0 else 0.0; idle_s = idle_s + dt if p.velocity.length() < 1.0 else 0.0; high_s += dt if _up(p) > 4.0 else 0.0
func _more() -> String:
	if near_s > 1.2 and not barked.has("noted_near"): return "noted_near"
	if hits > 0 and not barked.has("noted_hit"): return "noted_hit"
	if idle_s > 3.0 and not barked.has("noted_still"): return "noted_still"
	if far_s > 12.0 and not barked.has("noted_far"): return "noted_far"
	if hits > 9 and not barked.has("noted_many"): return "noted_many"
	return "noted_clean" if hits == 0 and seen_s > 35.0 else ""
func stars() -> int: return clampi(5 - (hits + 3) / 5 - tumbles, 1, 5)
func finding() -> String:
	if tumbles > 0: return Loc.t("Lay down on the job. Twice, if you count getting up.")
	if hits == 0: return Loc.t("No findings. She has checked three times.")
	if high_s > seen_s * 0.35: return Loc.t("Works at height without a harness.")
	if far_s > seen_s * 0.4: return Loc.t("Too far away for a handshake. She tried.") if Story.home("petra") else Loc.t("Keeps the ten metres. Exemplary. A little sad.")
	return Loc.t("Gloves: none. Plan: none. Manners: pending.") if hits > 8 else Loc.t("Shoes: acceptable. Aim: acceptable. Attitude: loud.")
func _go() -> void:
	_tidy(); var last: bool = Story.page.get("said", {}).get("petra.bow", "") == "p_failed"; if last: _later(1.5 + Story.time_of(Loc.t(Story.SCENES.p_failed.say[0][1])), func(): _word(position + Basis(Vector3.UP, yaw) * Vector3(0, 0, -2.0), Loc.t("FAILED"), BAD, 6.0, 1.6, 1.2); Fx.I.add_shake(0.5); Sfx.at("thud", position, 4.0, 0.7); Sfx.at("chime", position, -2.0, 0.6))      # with the word
	var n := stars(); if not close_by(): return      # there is nothing to report about somebody who was not there
	_later(0.9, func():
		Game.toast(Loc.f("Inspection report: {0} out of 5 stars", [str(n)]), LIME, "", finding())
		for i in 5: var m := thing("star", TAPE if i < n else Color("3a4050")); m.scale = Vector3.ONE * 1.1; _put(m, position + Basis(Vector3.UP, yaw) * Vector3((2 - i) * 1.25, 6.6, 0), maxf(bow_len - 1.2, 1.5)); m.rotation.y = yaw)
