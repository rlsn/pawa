extends Persona
## OLD GROWTH is a person: ASH, THE LAST LUMBERJACK, who is sorry. He swings an axe the size of a door, and every tree he ever cut follows him about: the
## small ones waddle behind him, the big ones come up out of the ground where they are needed, and where they are not. Doug, his sapling, is put down at the
## edge first, and whoever goes near Doug has Ash on top of them. His story is in core/tales/ash.gd.

const Tales := preload("res://core/tales/ash.gd")
const BARK := Color("7a5238"); const CUT := Color("e8c48a")
static var shapes := {}

var stuff := ShaderMaterial.new()      # what the forest is made of
var axe: MeshInstance3D; var flown: MeshInstance3D      # in his hand, and when it is not
var toss: Array = []           # the axe on its way: [from, to, seconds, until it leaves, how long it flies]
var cut := 0.0                 # he has just swung
var forest: Array = []         # what stands, falls and rolls around, for the eye only
var kids: Array = []           # the small ones: [node, where, its own beat]
var kid_to: Array = []; var kid_t := 0.0; var shook := [-9.0, -9.0, -9.0, -9.0]
var pot: MeshInstance3D; var pot_at := Vector3.INF; var planted := false; var handed := false      # Doug is in the ground, and somebody else holds the axe
var spin_t := 0.0; var dizzy_t := 0.0
# host
var route: Callable; var route_s := 0.0; var route_t := 0.0      # a way he runs
var still_t := 0.0             # he stands for so long
var doug_t := 4.0              # until he can run to Doug again

func _init() -> void:
	who = "ash"; split = 1.0
	cards = {"round": "They Follow Me", "timber": "Timber!", "fetch": "It Comes Back", "pile": "Winter Supplies", "shake": "Ticklish", "split": "Hold Still, Please", "top": "Can't Stop", "logs": "Downhill", "like": "Now They Like You", "stumps": "Stump to Stump", "lee": "Behind Her", "reach": "It's a Long Axe", "branch": "That Branch Won't Hold", "all": "Everybody at Once"}

func _dress() -> void:
	stuff.shader = load("res://shaders/actor.gdshader"); axe = _held(_axe()); flown = MeshInstance3D.new(); flown.mesh = axe.mesh; flown.material_override = stuff; flown.top_level = true; flown.visible = false; add_child(flown)
	if shown_only: return
	if doll.parts.has("doug"): doll.parts.doug.visible = false      # he is put down at the edge first
	pot = MeshInstance3D.new(); planted = Story.home("ash"); pot.mesh = Tales.doug(planted); pot.material_override = stuff; pot.top_level = true; add_child(pot); pot.visible = false
	for i in 4: var n := MeshInstance3D.new(); n.mesh = shape("kid%d" % i); n.material_override = stuff; n.top_level = true; add_child(n); n.visible = false; kids.append([n, Vector3.INF, i * 1.7])
func _axe() -> Mk:
	## As big as a door. Somebody has carved a word into it, and it is growing again.
	var m := Mk.new(); var wood := Color("a8703f"); var steel := Color("8fa0b4"); var red := Color("b8342c"); m.cyl(Vector3(0, 0.3, 0), 0.052, 0.045, 2.0, wood, 8); m.ball(Vector3(0, -0.68, 0), Vector3(0.085, 0.07, 0.085), Color("7a4a2a"), 7, 4)
	for i in 5: m.cyl(Vector3(0, -0.2 + i * 0.075, 0), 0.062, 0.062, 0.05, Color("3f9ccf") if i % 2 else Color("f0dcb8"), 8)
	Guise.slab(m, PackedVector2Array([Vector2(0.2, 0.2), Vector2(0.42, 0.36), Vector2(0.57, 0.48), Vector2(0.625, 0.24), Vector2(0.65, 0), Vector2(0.625, -0.24), Vector2(0.57, -0.48), Vector2(0.42, -0.34), Vector2(0.2, -0.2), Vector2(0.15, 0)]), Vector3(0, 1.12, 0), Vector3(0, PI * 0.5, 0), 0.1, steel)
	var e := [Vector2(0.62, 0.54), Vector2(0.685, 0.24), Vector2(0.71, 0), Vector2(0.685, -0.24), Vector2(0.62, -0.54)]; for i in 4: var a: Vector2 = e[i]; var b: Vector2 = e[i + 1]; for s in [-1.0, 1.0]: var h := Vector3(s * 0.056, 1.12, 0); Guise.four(m, h + Vector3(0, a.y, -a.x + 0.06), h + Vector3(0, b.y, -b.x + 0.06), Vector3(0, 1.12 + b.y, -b.x - 0.04), Vector3(0, 1.12 + a.y, -a.x - 0.04), Color("e4ecf6"), Vector3(s, 0, -0.4))
	m.box(Vector3(0, 1.12, 0), Vector3(0.17, 0.5, 0.34), red); for y in [0.88, 1.36]: m.box(Vector3(0, y, 0), Vector3(0.19, 0.05, 0.36), Color("ffc93d")); m.box(Vector3(0, 1.12, 0.22), Vector3(0.15, 0.34, 0.14), Color("6a7688")); m.box(Vector3(0, 1.12, 0.3), Vector3(0.17, 0.38, 0.05), steel)
	for s in [-1.0, 1.0]: Guise.word(m, "SORRY", Vector3(s * 0.053, 1.12, -0.42), 0.022, Color("4a5468"), Vector3(0, s * PI * 0.5, 0)); Guise.heart(m, Vector3(s * 0.088, 1.12, 0), 0.2, Color("f0dcb8"), Vector3(0, PI * 0.5, 0), 0.02)
	var twig := Vector3(0, 1.3, 0.02); m.cyl(Vector3(0, 1.43, 0), 0.05, 0.05, 0.13, wood, 8); Guise.rod(m, twig + Vector3(0, 0.15, 0), twig + Vector3(0, 0.3, 0.05), 0.013, Color("7a5a3c")); var leaf: GDScript = load("res://actors/guise/ash.gd"); for q in [[0.0, 0.16, -0.16], [0.0, 0.2, 0.2]]: leaf.leaf(m, [twig + Vector3(0, 0.28, 0.04), twig + Vector3(0.02, 0.4, 0.04 + q[2] * 0.6), twig + Vector3(0.0, 0.34, 0.05 + q[2] * 1.2)], 0.12, Color("6fb53a"), Vector3(0.9, 0.5, 0))
	return m
static func shape(k: String) -> ArrayMesh:
	## The forest, each kind of thing made once.
	if shapes.has(k): return shapes[k]
	var m := Mk.new()
	match k:
		"pine":
			m.cyl(Vector3(0, 1.0, 0), 0.34, 0.26, 2.4, BARK, 7); for i in 4: m.cyl(Vector3(0, 2.3 + i * 1.05, 0), 1.6 - i * 0.36, 0.1, 1.7, Color("3f8a4a").lightened(i * 0.06), 8)
		"round":
			m.cyl(Vector3(0, 1.3, 0), 0.32, 0.2, 2.8, Color("d8d2c4"), 7); m.ball(Vector3(0, 3.6, 0), Vector3(1.5, 1.5, 1.5), Color("d99a3a"), 8, 6, 0.08); m.ball(Vector3(0.9, 2.9, 0.3), Vector3(0.9, 0.8, 0.9), Color("e8b54a"), 7, 5, 0.08); m.ball(Vector3(-0.8, 3.1, -0.4), Vector3(1.0, 0.9, 0.9), Color("c9772e"), 7, 5, 0.08)
		"her":      # the one on the hill
			m.cyl(Vector3(0, 1.4, 0), 0.75, 0.42, 3.0, Color("8a7a6a"), 9); for i in 5: var a := i * TAU / 5.0; m.at(Vector3(sin(a) * 0.55, 0.1, cos(a) * 0.55), Vector3(0.9, a, 0)); m.cyl(Vector3.ZERO, 0.24, 0.08, 1.3, Color("7a6a5a"), 6)
			m.at(); for i in 7: var a := i * 2.4; m.ball(Vector3(sin(a) * 1.4, 3.7 + (i % 3) * 0.6, cos(a) * 1.4), Vector3(1.3, 1.0, 1.3), Color("c8443a").lightened((i % 3) * 0.09), 8, 5, 0.08)
			m.box(Vector3(0, 1.3, -0.62), Vector3(0.26, 0.22, 0.06), CUT)
		"stump": m.cyl(Vector3(0, 0.4, 0), 1.25, 1.0, 1.0, BARK, 10); m.cyl(Vector3(0, 0.93, 0), 0.98, 0.98, 0.08, CUT, 10); m.cyl(Vector3(0, 0.98, 0), 0.6, 0.6, 0.04, Color("d0a468"), 10); m.cyl(Vector3(0, 1.0, 0), 0.25, 0.25, 0.05, CUT, 8)
		"log": m.at(Vector3.ZERO, Vector3(PI * 0.5, 0, 0)); m.cyl(Vector3.ZERO, 0.8, 0.8, 1.0, BARK, 10); m.cyl(Vector3.ZERO, 0.62, 0.62, 1.01, CUT, 10); m.at(); m.box(Vector3(0, 0.78, 0), Vector3(0.3, 0.16, 0.9), Color("6aa84a"))      # a metre long, so it can be made as long as it has to be
		"half": m.at(Vector3.ZERO, Vector3(0, 0, PI * 0.5)); m.cyl(Vector3.ZERO, 0.5, 0.5, 1.6, BARK, 3); m.box(Vector3(0.1, 0, 0), Vector3(0.16, 1.5, 0.7), CUT); m.at()
		"ramp": m.tri(Vector3(-5, 0, 0), Vector3(5, 0, 0), Vector3(5, 0, 0.01), BARK); for i in 6: m.box(Vector3(0, 0.3 + i * 0.5, 4.5 - i * 1.6 + 1.0), Vector3(10.0, 0.5, 1.7), BARK.lightened(0.06 * (i % 2))); m.box(Vector3(0, 0.25 * (i + 0.5), 4.5 - i * 1.6 + 1.0), Vector3(9.0, 0.5 * (i + 0.5), 1.5), Color("6a5a44"))
		_:      # the small ones have feet, and look where they are going
			var i := int(k.right(1)); var c: Color = [Color("5fae4a"), Color("e8a53a"), Color("4a9a6a"), Color("d8643a")][i]; m.cyl(Vector3(0, 0.55, 0), 0.2, 0.15, 0.8, BARK if i != 1 else Color("d8d2c4"), 7)
			for s in [-1, 1]: m.box(Vector3(s * 0.14, 0.09, -0.08), Vector3(0.18, 0.16, 0.34), BARK.lightened(0.1)); m.box(Vector3(s * 0.08, 0.72, -0.17), Vector3(0.07, 0.1, 0.04), Color("1c1a20"))
			if i % 2: m.ball(Vector3(0, 1.4, 0), Vector3(0.62, 0.6, 0.62), c, 8, 5, 0.07)
			else: for q in 3: m.cyl(Vector3(0, 1.1 + q * 0.38, 0), 0.62 - q * 0.15, 0.04, 0.7, c.lightened(q * 0.06), 8)
	shapes[k] = m.mesh(); return shapes[k]

func _come() -> void: Sfx.at("roar", position, -4.0, 0.7); for i in 10: Fx.smoke(position + _dir(i * TAU / 10.0) * 3.0, Color(0.6, 0.5, 0.35), 2, 1.8)
func _go() -> void:
	toss.clear(); spin_t = 0.0; dizzy_t = 0.0; for f in forest: f.stay = minf(f.stay, 0.2); f.t = maxf(f.t, f.up)
func _stop() -> void: super(); route_s = 0.0; still_t = 0.0

# ------------------------------------------------------------------ how he moves
func _walk_to(s: float, f: Callable) -> void: route = f; route_s = s; route_t = 0.0
func _move(dt: float) -> void:
	var free: bool = leap.is_empty() and not mode in ["brace", "charge"]
	if free and route_s > 0.0: _go_there(dt); return
	if free and still_t > 0.0: still_t -= dt; vel = Vector3.ZERO; kbv = Vector3.ZERO; position = _gnd(position); var o := _flat(position); yaw = lerp_angle(yaw, atan2(-o.x, -o.z), 1.0 - exp(-dt * 8.0)); return
	super(dt)
func _go_there(dt: float) -> void:
	route_t += dt / route_s; var q := _fit(_gnd(route.call(minf(route_t, 1.0)))); var o := q - position; position = _gnd(position.move_toward(q, 34.0 * dt)); vel = o.limit_length(12.0); if o.length() > 0.05: yaw = lerp_angle(yaw, atan2(-o.x, -o.z), 1.0 - exp(-dt * 12.0))
	if route_t >= 1.0: route_s = 0.0; turn_t = 0.0
func _appear() -> void:
	## He comes over to say it to your face.
	super(); var al := _alive(); if al.is_empty(): return
	var p: Vector3 = al[0].global_position; var o := position - p; o.y = 0.0; var q := p + (o.normalized() if o.length() > 0.1 else Vector3.FORWARD) * 7.5; var from := position; _walk_to(1.6, func(u): return from.lerp(q, u))
func host_tick(dt: float) -> void:
	super(dt)
	if safe():
		if route_s > 0.0 and bow_t < 0.0: _go_there(dt); return
		var al := _alive(); if not al.is_empty(): var o: Vector3 = al[0].global_position - position; yaw = lerp_angle(yaw, atan2(-o.x, -o.z), 1.0 - exp(-dt * 6.0))
		return
	doug_t -= dt; if doug_t > 0.0 or safe() or not pot_at.is_finite() or mode != "" or not leap.is_empty(): return
	for p in _alive():
		var o: Vector3 = p.global_position - pot_at; o.y = 0.0; if o.length() > 6.5: continue
		var q := _gnd(pot_at + (o.normalized() if o.length() > 0.1 else Vector3.BACK) * 2.2); doug_t = 14.0; route_s = 0.0; _leap(q, 0.7, 4.0); _act("doug"); _tele(q, 4.6, 1.0, 20.0); still_t = 2.8
		_then(1.0, func(): _act("chop", [q]); _v({"f": "ring", "at": q + Vector3.UP * 1.1, "u": _flat(q), "arc": 2.4, "n": _many(14), "s": 9.0 * _pace(), "r0": 1.5, "life": 4.0})); return

# ------------------------------------------------------------------ what he does
func _put(kind: String, how: String, q: Vector3, d: Vector3, up: float, stay: float, k := 1.0, sp := 0.0) -> void: _act("prop", [kind, how, q, d, up, stay, k, sp])      # how: grow, fall, sky, roll. It is there after "up" seconds, for "stay" seconds
func _tree() -> String: return "pine" if randf() < 0.5 else "round"
func _low(q: Vector3) -> Vector3: return q + Vector3.UP * 1.1
func _chips(secs: float, at := 1.2) -> void: _beat(1.05, secs, func(i): _volley(7 + i % 2, 0.62, 13.0, {"look": Barrage.DART, "c": 12, "c2": 2}), at)      # what flies off while he works, quicker than the rest

func _a_ash_round() -> float:      # he runs once around you, and what follows him takes root. Get out before the ring is shut, there is one gap
	_named("round"); var c: Vector3 = _gnd(target.global_position + Vector3(target.velocity.x, 0, target.velocity.z) * 0.2); var R := 10.0; var n := 10 + int(4.0 * heat); var secs := lerpf(3.3, 2.5, rush); var a0 := atan2(position.x - c.x, position.z - c.z); var s := _side()
	_walk_to(secs + 0.3, func(u): return c + _dir(a0 + s * u * TAU) * (R + 1.6)); var l := []
	for i in n - 2:
		var q := _gnd(c + _dir(a0 + s * i * TAU / n) * R); l.append(_low(q)); _then(0.3 + secs * i / n, func(): _tele(q, 2.2, 1.0, 18.0); _put(_tree(), "grow", q, Vector3.ZERO, 1.0, secs + 3.0 - secs * i / n, 0.95))
	for w in 4: _then(secs + 0.9 + 0.6 * w, func(): _let_go(l.filter(func(_q): return randf() < lerpf(0.55, 1.0, heat)), func(x, k): return (_low(c) - x).normalized().rotated(Vector3.UP, 0.34 * (1.0 if (k + w) % 2 else -1.0) * (w % 3)), 7.5 * _pace(), {"life": 3.4}))
	_beat(1.1, secs + 2.0, func(i): _volley(5 + i % 2, 0.8, 9.5), 0.9); _chips(2.6, secs + 0.4); return secs + 3.6
func _a_ash_timber() -> float:      # the mark says which way. What comes off the trunk goes to both sides
	_named("timber"); var gap := lerpf(1.75, 1.3, rush); var n := 4
	for i in n: _then(0.2 + gap * i, func():
		var q := _place(1, 7.0, 10.0); var d: Vector3 = target.global_position + target.velocity * 0.4 - q; d.y = 0.0; d = d.normalized(); var s := d.cross(Vector3.UP); var t := 1.35
		_put(_tree(), "fall", q, d, t, 0.7, 3.0); _leap(_gnd(q - d * 2.6 + s * 1.5), 0.45, 3.0); _then(0.5, func(): _act("chop", [q])); _line(q, d, 19.0, 2.1, t, 25.0); still_t = 1.0
		_then(t, func(): for w in [-1.0, 1.0]: _v({"f": "wall", "at": _low(q + d * 10.5), "u": s * w, "n": _many(11), "step": 18.0 / _many(11), "s": 7.5 * _pace(), "life": 4.5, "bow": 1.5, "look": Barrage.DART, "c": 12, "c2": 1})))
	_beat(0.75, gap * n - 0.5, func(i): _wheel(12, 7.5, i * 0.4)); return gap * n + 0.9
func _a_ash_fetch() -> float:      # it is meant to come back. It sticks where you were, and somebody has to go and get it: that is where he lands
	_named("fetch"); var n := 2 + int(rush > 0.45); var gap := 2.75
	for w in n: _then(0.2 + gap * w, func():
		var d := _flat(position); var q := _fit(_gnd(target.global_position + Vector3(target.velocity.x, 0, target.velocity.z).limit_length(10.0) * 0.5 + d * 3.0)); var o := q - position; o.y = 0.0; still_t = 1.6
		_act("throw", [position, q]); _line(_gnd(position), o, o.length() + 1.5, 1.8, 1.0, 22.0)
		for i in 2: _then(1.25 + 0.4 * i, func(): _v({"f": "ring", "at": _low(q), "u": _dir(i * 0.39 * (1.0 if w % 2 else -1.0)), "n": _many(8), "s": 8.5 * _pace(), "r0": 1.8, "life": 5.0, "look": Barrage.MOON, "c": 11, "c2": 1}))
		_then(1.3, func(): _tele(q, 3.8, 0.95, 20.0)); _then(1.75, func(): _leap(q, 0.5, 5.0)); _then(2.25, func(): _act("grab", [q]); _ring(q, 14.0, 12.0, 13.0)))
	_beat(1.0, gap * n, func(i): _wheel(14, 7.0, i * 0.5, {"arc": TAU * 0.8}), 0.9); return 0.4 + gap * n
func _a_ash_pile() -> float:      # one log after the other, and then the next layer across. Step to where one already lies
	_named("pile"); var gap := lerpf(2.4, 1.85, rush); var a0 := randf() * TAU
	for w in 3: _then(0.2 + gap * w, func():
		var u := _dir(a0 + w * PI * 0.5); var s := u.cross(Vector3.UP) * _side(); var c: Vector3 = target.global_position + Vector3(target.velocity.x, 0, target.velocity.z).limit_length(8.0) * 0.4
		for i in 5: _then(0.2 * i, func():
			var q := _gnd(c + s * (i - 2) * 4.2); _line(_gnd(q - u * 8.5), u, 17.0, 1.5, 1.05, 20.0); _put("log", "sky", q, u, 1.05, 0.9, 17.0)
			_then(1.05, func(): for e in [-1.0, 1.0]: _v({"f": "ring", "at": _low(_gnd(q + u * e * 8.5)), "u": u * e, "arc": 2.0, "n": _many(5), "s": 7.0 * _pace(), "r0": 0.5, "life": 4.0, "look": Barrage.DART, "c": 12, "c2": 2}))))
	_beat(1.0, gap * 3.0, func(i): _volley(5 + i % 2, 0.9, 10.0), 0.9); return gap * 3.0 + 0.8
func _a_ash_shake() -> float:      # the small ones run around you and shake themselves, one after the other. Hop over what they sweep up
	_named("shake"); var gap := lerpf(3.5, 2.95, rush)
	for w in 2: _then(0.1 + gap * w, func():
		var a0 := randf() * TAU; var l := range(4).map(func(i): return _gnd(target.global_position + _dir(a0 + i * TAU / 4.0) * (7.5 + i % 2 * 3.0))); _act("kids", [l, 3.2])
		for i in 4: var q: Vector3 = l[i]; _then(0.95 + 0.58 * i, func():
			_act("shake", [i, q]); if i % 2 == 0: _ring(q, 11.0, 9.0, 12.0)
			for k in 3: _then(0.12 * k, func(): _v({"f": "ring", "at": _low(q), "u": _dir(k * 0.4), "n": _many(7), "s": 6.0 * _pace(), "w": 1.5 if i % 2 else -1.5, "r0": 0.6, "life": 4.5, "c": [8, 1, 13, 0][i], "c2": 1}))))
	return gap * 2.0 + 0.4
func _a_ash_split() -> float:      # a log on a stump, and both halves fly past you. Unless there is a knot in it
	_named("split"); var gap := lerpf(1.35, 1.08, rush); var n := 5; var knot := randi_range(1, 3)
	for i in n: _then(0.2 + gap * i, func():
		var o := -_flat(position); var q := _fit(_gnd(target.global_position + o.rotated(Vector3.UP, randf_range(-0.9, 0.9)) * 9.0)); _leap(q, 0.3, 2.0); still_t = gap; var u := _flat(q)
		if i == knot: _act("say", ["knot"]); _line(q, u, 27.0, 1.5, 1.0, 24.0); _then(1.0, func(): _act("chop", [q])); return
		for s in [-1.0, 1.0]: _line(q, u.rotated(Vector3.UP, s * 0.36), 25.0, 1.7, 0.95, 20.0)
		_then(0.95, func(): _act("halves", [q, u]); for s in [-1.0, 1.0]: _v({"f": "ring", "at": _low(q), "u": u.rotated(Vector3.UP, s * 0.95), "arc": 1.25, "n": _many(11), "s": 12.0 * _pace(), "r0": 1.0, "life": 3.6, "look": Barrage.DART, "c": 12, "c2": 2})))
	_beat(1.1, gap * n - 1.0, func(i): _wheel(16, 6.5, i * 0.5, {"arc": TAU * 0.8}), 1.5); return gap * n + 0.8

func _a_ash_top() -> float:      # he cannot stop, and then he falls over. That is your moment
	_named("top"); var gap := 1.72; var n := 3; _act("spin", [0.7 + gap * n])
	for i in n: _then(0.3 + gap * i, func(): var d := _flat(position); var far: float = clampf(target.global_position.distance_to(position) + 8.0, 14.0, 32.0); _run(d, far / 30.0, far, 0.95))
	_beat(0.12, gap * n, func(i): for q in 2: _v({"f": "ring", "at": _low(_gnd(position)), "u": _dir(i * 0.42 + q * PI), "n": _many(2), "arc": 0.4, "s": 7.5 * _pace(), "w": 0.6, "r0": 2.0, "life": 5.0}), 0.4)
	_then(0.6 + gap * n, func(): still_t = 1.9; _act("dizzy", [1.8])); return 2.4 + gap * n
func _a_ash_logs() -> float:      # he builds himself a slope. They are low: hop, or walk round
	_named("logs"); var d := _flat(position); var c: Vector3 = target.global_position; var from := _fit(_gnd(c - d * 24.0)); d = _flat(from); _leap(from + Vector3.UP * 0.1, 0.6, 7.0); still_t = 6.2; _put("ramp", "grow", from, d, 0.5, 5.6); var s := d.cross(Vector3.UP); var gap := 0.72 * lerpf(1.35, 1.0, rush); var sp := 12.0 * _pace(); var y := _gnd(c).y + 0.8
	for i in int(4.6 / gap): _then(0.6 + gap * i, func():
		var o: float = clampf((target.global_position - c).dot(s), -16.0, 16.0) + [-1.5, 3.2, -5.0, 1.0][i % 4]; var q := from + d * 5.0 + s * o; q.y = y; _line(_gnd(q), d, 40.0, 3.9, 0.95, 0.0); _put("log", "roll", q, d, 0.95, 40.0 / sp, 7.8, sp); if i % 2 == 0: _act("chop", [from])
		_v({"wait": 0.95, "f": "wall", "at": q, "u": d, "n": 6, "step": 1.35, "s": sp, "r0": 0.0, "life": 40.0 / sp, "size": 1.0, "look": Barrage.PEARL, "c": 12, "c2": 1, "dmg": 9.0}))
	_beat(0.8, 4.8, func(i): _volley(8 + i % 2, 1.3, 9.0), 1.0); _chips(4.4, 1.5); return 6.4
func _a_ash_like() -> float:      # they come up where you walk now. Keep going, and mind what you have planted: it sheds
	_named("like"); var l := []; var gap := 0.56 * _slack(); var n := int(4.4 / gap)
	for i in n: _then(0.4 + gap * i, func():
		var q := _gnd(target.global_position + Vector3(target.velocity.x, 0, target.velocity.z).limit_length(12.0) * (0.55 if i % 3 else 0.95)); l.append(_low(q)); _tele(q, 2.3, 1.0, 17.0); _put(_tree(), "grow", q, Vector3.ZERO, 1.0, 5.6 - gap * i, 0.9 + randf() * 0.3))
	for i in n: _then(5.3 + 0.09 * i, func(): if i < l.size(): _v({"f": "ring", "at": l[i], "u": _flat(l[i]), "n": _many(9), "s": 6.5 * _pace(), "r0": 0.6, "life": 4.0, "c": 1, "c2": 0}))
	_beat(0.8, 4.6, func(i): _wheel(16, 7.5, i * 0.5), 0.9); _chips(3.0, 1.6); return 6.6
func _a_ash_stumps() -> float:      # from one to the next, faster and faster, and the last jump is for you
	_named("stumps"); var c: Vector3 = target.global_position; var a0 := randf() * TAU; var s := _side(); var l := range(6).map(func(i): return _gnd(c + _dir(a0 + s * i * TAU * 2.0 / 5.0) * (8.5 + 1.5 * (i % 2)))); var t := 0.8
	for q in l: _put("stump", "grow", q, Vector3.ZERO, 0.6, 5.6)
	for i in l.size():
		var q: Vector3 = l[i]; t += lerpf(1.02, 0.62, i / 5.0) * lerpf(1.15, 1.0, rush); var hop_s := 0.42; var land := t
		_then(land - 0.95, func(): _tele(q, 3.7, 0.95, 17.0)); _then(land - hop_s, func(): _leap(q + Vector3.UP * 2.0, hop_s, 4.5))
		_then(land, func(): _act("land", [q]); still_t = 1.0; _v({"f": "ring", "at": _low(q), "u": _flat(q), "arc": 1.5, "n": _many(7), "s": 9.5 * _pace(), "r0": 1.0, "life": 4.5}))
	_then(t + 0.35, func(): var q := _fit(_place(0, 0.0, 0.0)); _leap(q, 1.05, 11.0); _tele(q, 6.2, 1.05, 27.0); _then(1.05, func(): _act("land", [q]); _ring(q, 24.0, 14.0, 14.0); _v({"f": "ring", "at": _low(q), "u": _dir(a0), "n": _many(26), "s": 8.0 * _pace(), "r0": 1.5, "life": 5.0})))
	_beat(1.3, t, func(i): _wheel(14, 7.5, i * 0.45), 0.9); return t + 1.9
func _a_ash_lee() -> float:      # the one from the hill. The wind turns, and she keeps it off you: stay on the far side
	_named("lee"); var o := arena - target.global_position; o.y = 0.0; var q := _gnd(target.global_position + (o.normalized() if o.length() > 6.0 else _way()) * 5.0); _put("her", "grow", q, Vector3.ZERO, 0.6, 7.4, 1.7); var u := _flat(q); var s := _side()
	_leap(_gnd(q - u * 15.0), 0.7, 5.0); _beat(1.4, 5.6, func(i): _volley(6 + i % 2, 0.7, 12.0), 1.6)
	for w in 3:
		var v := u.rotated(Vector3.UP, s * w * 1.15); var t := 0.5 + 2.3 * w
		_then(t, func(): _act("gust", [q, v]))
		for k in maxi(int(1.05 / (0.3 * _slack())), 2): _then(t + 0.6 + 0.3 * _slack() * k, func(): var n := 27; var mid := n / 2; _v({"f": "wall", "at": _low(q) - v * 13.0 + v.cross(Vector3.UP) * 0.65 * (k % 2), "u": v, "n": n, "step": 1.3, "gaps": range(mid - 2, mid + 3) + range(k % 3, n, 2 if heat < 0.35 else 4), "s": 14.0 * _pace(), "life": 34.0 / (14.0 * _pace()), "h": 1 + int(heat > 0.3), "up": 1.6, "c": [8, 1, 0][w], "c2": 1}))
	return 7.7
func _a_ash_reach() -> float:      # nothing happens to whoever stands right beside him. Then everything does
	_named("reach"); var gap := lerpf(2.2, 1.8, rush)
	for i in 3: _then(0.1 + gap * i, func():
		if i != 1: var u := -_flat(position); _leap(_gnd(target.global_position + u * 9.0), 0.45, 3.0)
		still_t = gap + 0.4; _then(0.5, func():
			var c := _gnd(position); if i == 1: _tele(c, 7.6, 1.05, 24.0)
			else: for k in 7: _tele(_gnd(c + _dir(k * TAU / 7.0) * 12.0), 5.7, 1.0 + 0.07 * k, 24.0)      # round it goes
			_then(1.05, func(): _act("sweep", [c, i != 1]); _v({"f": "ring", "at": _low(c), "u": _flat(c), "n": _many(32), "s": 8.0 * _pace(), "r0": 7.0 if i != 1 else 1.5, "life": 4.5, "w": 0.5}))))
	_beat(1.0, gap * 3.0 - 0.6, func(i): _wheel(16, 6.5, i * 0.5, {"arc": TAU * 0.75}), 0.9); return 0.6 + gap * 3.0
func _a_ash_branch() -> float:      # whoever sits up there too long
	_named("branch"); for k in 3: _then(0.6 * k, func(): for p in _high(): var q := _gnd(_ahead(p, 1.0)); _spout(q, 2.4, 1.0); _put("pine", "grow", q, Vector3.ZERO, 1.0, 1.5, 2.2))
	_then(1.1, func(): for p in _high(): _reel(p, 15.0)); _beat(0.5, 2.6, func(i): _volley(5 + i % 2, 0.6, 12.0)); return 3.4
func _last() -> float:      # everything he ever cut comes down again, round like the hand of a clock
	_named("all"); var c: Vector3 = target.global_position; var a0 := randf() * TAU; var s := _side(); var n := 10; var gap := lerpf(0.55, 0.44, rush); _leap(_gnd(c + _dir(a0) * 12.0), 0.6, 8.0)
	for i in n: _then(0.4 + gap * i, func():
		var a := a0 + s * i * TAU / n * 1.0; var q := _gnd(c + _dir(a) * 16.0); var d := -_dir(a + 0.22 * s); _put(_tree(), "fall", q, d, 1.35, 0.5, 3.3); _line(q, d, 21.0, 2.0, 1.35, 23.0)
		_then(1.35, func(): _v({"f": "ring", "at": _low(_gnd(q + d * 17.0)), "u": d, "n": _many(9), "s": 7.0 * _pace(), "r0": 0.8, "life": 4.0})))
	_beat(0.6, gap * n, func(i): _wheel(14, 7.0, i * 0.37)); _then(1.9 + gap * n, func(): still_t = 1.6; _act("dizzy", [1.5])); return 3.2 + gap * n

func on_act(k: String, a: Array) -> void:
	match k:
		"phase", "mode":      # nobody fetches the axe any more, so it is back in his hand
			toss.clear(); kid_t = 0.0; if k == "phase": route_s = 0.0; still_t = 0.0
			super(k, a)
		"card": super(k, a); bark("s_" + a[0])
		"say": bark(a[0])
		"prop": _plant(a)
		"chop": cut = 1.0; Fx.debris(a[0] + Vector3.UP * 1.5, CUT, 12, 9.0); Sfx.at("thwack", a[0], 2.0, 0.7); Fx.I.add_shake(0.12)
		"halves":
			cut = 1.0; Sfx.at("thwack", a[0], 3.0, 1.2); Fx.debris(a[0] + Vector3.UP, CUT, 10, 9.0)
			for s in [-1.0, 1.0]: _plant(["half", "roll", a[0] + Vector3.UP * 1.0, (a[1] as Vector3).rotated(Vector3.UP, s * 0.36), 0.0, 0.9, 1.3, 26.0])
		"land": Fx.debris(a[0], BARK, 10, 8.0); Fx.shell(a[0], 4.5, me().c, 0.35, true); Sfx.at("thud", a[0], 1.0, 0.8); Fx.I.add_shake(0.2)
		"sweep": cut = 1.0; Fx.shell(a[0] + Vector3.UP, 17.0 if a[1] else 7.6, Color("f2f6ff"), 0.4, true); Sfx.at("swing", a[0], 4.0, 0.5); Sfx.at("boom", a[0], -4.0); Fx.I.add_shake(0.3); for i in 24: var d := _dir(i * TAU / 24.0); Fx.p(a[0] + d * (7.0 if a[1] else 1.0) + Vector3.UP, d.cross(Vector3.UP) * 14.0 + d * 8.0, Color("f2f6ff"), 0.4, 0.3, 0.05, 0.0, 1.0, 1.0, 1.0)
		"throw": toss = [a[0] + Vector3.UP * 3.0, a[1], 0.0, 1.0, 0.16]; doll.arm.r = 1.0; Sfx.at("wind", position, 0.0, 0.8); _later(1.0, func(): Sfx.at("swing", position, 4.0, 0.6)); _later(1.6, func(): if randf() < 0.5: bark("open"))
		"grab": toss.clear(); cut = 0.5; Fx.debris(a[0], BARK, 14, 10.0); Fx.shell(a[0], 5.0, me().c, 0.35, true); Sfx.at("clang", a[0], 0.0, 0.8); Fx.I.add_shake(0.25)
		"kids": kid_to = a[0]; kid_t = a[1]; Sfx.at("call_oldgrowth", position, -6.0, 1.7)
		"shake":
			shook[a[0]] = bt; Sfx.at("break", a[1], -4.0, 1.5); for i in 16: Fx.p(a[1] + Vector3.UP * 2.0 + Fx.rv(), Fx.rv() * 6.0, [Color("8ae04a"), Color("ffc24a"), Color("3fe0c0"), Color("ff7a2e")][a[0]], 1.0, 0.3, 0.1, 4.0, 1.0, 0.0, 0.0, 1.0, 6.0)
		"spin": spin_t = a[0]; Sfx.at("wind", position, 3.0, 1.3)
		"dizzy": spin_t = 0.0; dizzy_t = a[0]; Sfx.at("thud", position, 0.0, 0.7); bark("dizzy")
		"doug": Sfx.at("signal" if randf() < 0.5 else "chime", pot_at, 0.0, 1.4); Game.ui.talk.hush(); bark("doug")
		"gust":
			for i in 3: Combat.I._tele_visual(_gnd(a[0] + a[1] * (3.2 + 3.4 * i)), 2.3, 2.5, Color("ffd23f"))      # gold is where it is safe
			Sfx.at("wind", a[0], 4.0, 0.7); for i in 26: Fx.p(a[0] - a[1] * 14.0 + Vector3(randf_range(-9, 9), randf_range(0.5, 5.0), randf_range(-9, 9)), a[1] * randf_range(14.0, 22.0), Color("ffc24a") if i % 2 else Color("8ae04a"), 1.4, 0.24, 0.12, 0.0, 0.0, 0.0, 0.0, 1.0, 5.0)
		_: super(k, a)

# ------------------------------------------------------------------ what everybody sees
func _plant(a: Array) -> void:
	var n := MeshInstance3D.new(); n.mesh = shape(a[0]); n.material_override = stuff; n.top_level = true; add_child(n); n.visible = false
	forest.append({"n": n, "kind": a[0], "how": a[1], "at": a[2], "d": a[3], "up": a[4], "stay": a[5], "k": a[6], "sp": a[7], "t": 0.0, "yaw": randf() * TAU, "done": false}); if a[1] == "grow" or a[1] == "fall": Sfx.at("crunch", a[2], -6.0, 0.8)
func _woods(dt: float) -> void:
	## Trees shoot up, fall over, come down in layers and roll away.
	var i := 0
	while i < forest.size():
		var f: Dictionary = forest[i]; var n: MeshInstance3D = f.n; f.t += dt; var t: float = f.t; var up: float = f.up; var d: Vector3 = f.d; var k: float = f.k; var over := t - up - float(f.stay)
		if over > 0.4: n.queue_free(); forest.remove_at(i); continue
		i += 1; var out_k := 1.0 - smoothstep(0.0, 0.4, over); var turn := atan2(-d.x, -d.z) if d != Vector3.ZERO else float(f.yaw)
		match f.how:
			"grow", "fall":
				var pop := up - 0.12 if f.how == "grow" else 0.2; n.visible = t > pop; if not n.visible: if randf() < dt * 14.0: Fx.debris(f.at, BARK, 1, 4.0)
				var u := clampf((t - pop) / 0.32, 0.0, 1.0); var s := (1.0 + 0.32 * sin(u * PI)) * u; var lean := 0.0; var thin := 0.4 if f.how == "fall" else 1.0      # tall, or it would be wider than its mark
				if f.how == "fall": lean = pow(clampf((t - up + 0.62) / 0.62, 0.0, 1.0), 2.4) * PI * 0.49
				if not f.done and t >= up: f.done = true; Fx.debris(f.at, Color("8a6a4a"), 6, 7.0); Sfx.at("thud", f.at, -3.0, 0.9); if f.how == "fall": Fx.I.add_shake(0.35); Sfx.at("boom", f.at + d * 8.0, 0.0, 0.7); for q in 6: Fx.smoke(f.at + d * (3.0 + q * 3.0), Color(0.55, 0.45, 0.3), 2, 2.2); Fx.debris(f.at + d * (3.0 + q * 3.0), Color("6aa84a"), 3, 8.0)
				var b := Basis(Vector3.UP, turn).scaled(Vector3(lerpf(0.6, 1.0, u) * thin, s, lerpf(0.6, 1.0, u) * thin) * k * out_k + Vector3.ONE * 0.001); if lean > 0.0: b = Basis(Vector3.UP.cross(d).normalized(), lean) * b
				n.global_transform = Transform3D(b, f.at - Vector3.UP * 0.15)
			"sky":
				n.visible = t > up - 0.55; var u := clampf((t - up + 0.55) / 0.55, 0.0, 1.0); if not f.done and t >= up: f.done = true; Sfx.at("thud", f.at, 0.0, 0.7); Fx.I.add_shake(0.14); for q in 4: Fx.smoke(f.at + d * (q - 1.5) * 4.0, Color(0.55, 0.45, 0.3), 1, 2.0)
				n.global_transform = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE) * Basis.from_scale(Vector3(1, 1, k) * maxf(out_k, 0.01)), f.at + Vector3.UP * (0.7 + 24.0 * (1.0 - u * u)))
			"roll":
				n.visible = true; var go := maxf(t - up, 0.0) * float(f.sp); var in_k := clampf(t / 0.2, 0.05, 1.0); var side := Basis(Vector3.UP, turn + PI * 0.5) if f.kind == "log" else Basis(Vector3.UP, turn)
				n.global_transform = Transform3D(Basis(d.cross(Vector3.UP).normalized(), -go / 0.8) * side * Basis.from_scale(Vector3(1, 1, k if f.kind == "log" else 1.0) * in_k * maxf(out_k, 0.01)), f.at + d * go); if f.kind == "log" and go > 0.0 and randf() < dt * 20.0: Fx.smoke(f.at + d * go, Color(0.55, 0.45, 0.3), 1, 1.4)
func _brood(dt: float) -> void:
	## They come along, in single file.
	kid_t -= dt; if kid_t <= 0.0: kid_to = []
	var ahead := position
	for i in kids.size():
		var q: Array = kids[i]; var n: MeshInstance3D = q[0]; if not (q[1] as Vector3).is_finite(): var back := position - Game.player.global_position if Game.player else Vector3.BACK; back.y = 0.0; q[1] = position + (back.normalized() if back.length() > 0.1 else Vector3.BACK) * (2.5 + i * 1.9)
		var to: Vector3 = kid_to[i] if i < kid_to.size() else position + _dir(yaw + 0.5) * 3.0 if i == 0 else ahead + ((q[1] as Vector3) - ahead).normalized() * 2.3; var o: Vector3 = to - q[1]; o.y = 0.0; var run := o.length(); q[1] = q[1] + o.limit_length(minf(run * 5.0, 21.0) * dt); q[1].y = World.I.height(q[1].x, q[1].z, position.y); q[2] += dt * (6.0 + minf(run, 3.0) * 4.0)
		if run > 0.4: n.rotation.y = lerp_angle(n.rotation.y, atan2(-o.x, -o.z), 1.0 - exp(-dt * 9.0))
		var sh := clampf(1.0 - (bt - float(shook[i])) / 0.7, 0.0, 1.0); var go := clampf(run, 0.0, 1.0); n.visible = true; n.rotation.z = sin(q[2]) * 0.2 * go + sin(bt * 55.0) * 0.28 * sh; n.global_position = q[1] + Vector3.UP * (absf(sin(q[2])) * 0.35 * go + 0.5 * sh); n.scale = Vector3.ONE * (1.0 + 0.12 * (i * 7 % 4)); ahead = q[1]
func _aside(dt: float) -> void:
	_woods(dt); _brood(dt); cut = move_toward(cut, 0.0, dt * 2.4); spin_t = maxf(spin_t - dt, 0.0); dizzy_t = maxf(dizzy_t - dt, 0.0); var up := position.y - World.I.height(position.x, position.z, position.y)
	if not pot_at.is_finite(): var u := _dir(fposmod(arena.x * 0.7 + arena.z, TAU)); pot_at = arena + u * 18.0; pot_at.y = World.I.height(pot_at.x, pot_at.z, arena.y)
	var k := smoothstep(0.7, 1.5, out_t) if bow_t < 0.0 else 1.0 - smoothstep(0.6, 1.6, bow_t); var hand := position + Basis(Vector3.UP, yaw) * Vector3(-1.6, 1.8, -0.8); pot.visible = true; var ends: bool = bow_t >= 0.0 and Story.page.get("said", {}).get("ash.bow", "") == Tales.END
	if ends and not handed and bow_t > 1.4 + Story.time_of(Loc.t(Tales.SCENES[Tales.END].say[0][1])): handed = true; planted = true; pot.mesh = Tales.doug(true); pot_at = _gnd(position + Basis(Vector3.UP, yaw) * Vector3(-1.9, 0, -1.2)); Fx.debris(pot_at, Color("5a4030"), 12, 6.0); Sfx.at("thud", pot_at, -4.0, 1.2)      # in you go
	pot.global_position = pot_at if planted else hand.lerp(pot_at, k) + Vector3.UP * sin(k * PI) * 3.0; pot.scale = Vector3.ONE * (2.2 if planted else lerpf(1.5, 2.2, k)); pot.rotation = Vector3.ZERO if planted else Vector3(sin(bt * 1.6) * 0.05, bt * 0.2, sin(bt * 2.1) * 0.05)
	doll.rotation.y = doll.rotation.y + dt * 17.0 if spin_t > 0.0 else lerp_angle(doll.rotation.y, 0.0, 1.0 - exp(-dt * 9.0)); doll.rotation.z = sin(bt * 5.0) * 0.22 * minf(dizzy_t, 1.0)
	if spin_t > 0.0: doll.rot("armr", Vector3(1.5, 0, 0.5)); doll.rot("arml", Vector3(1.5, 0, -0.5)); doll.rot("forer", Vector3(0.05, 0, 0)); doll.rot("legl", Vector3(0.1, 0, -0.12)); doll.rot("legr", Vector3(0.55, 0, 0.12)); doll.rot("shinl", Vector3.ZERO); doll.rot("shinr", Vector3(-1.1, 0, 0)); if fmod(bt, 0.12) < dt: Fx.shell(position + Vector3.UP * 2.2, 5.0, Color("f2f6ff", 0.5), 0.25, true)
	elif bow_t < 0.0 and (cut > 0.0 or up > 0.8): var w := lerpf(2.9, 0.4, 1.0 - cut * cut) if cut > 0.0 else 2.9; doll.rot("armr", Vector3(w, 0, 0)); doll.rot("arml", Vector3(w, 0, 0.35)); doll.rot("forer", Vector3(0.15, 0, 0))
	elif dizzy_t <= 0.0 and bow_t < 0.0: doll.rot("armr", Vector3(0.75, 0, 0.12)); doll.rot("forer", Vector3(1.5, 0, 0))      # over his shoulder
	if toss.is_empty(): axe.visible = not handed; flown.visible = false; return
	toss[2] += dt; var t: float = toss[2] - float(toss[3]); axe.visible = t < 0.0; flown.visible = t >= 0.0; if t < 0.0: return
	var v := clampf(t / float(toss[4]), 0.0, 1.0); var dv: Vector3 = toss[1] - toss[0]; dv.y = 0.0; var face_y := atan2(-dv.x, -dv.z)
	flown.global_transform = Transform3D((Basis(Vector3.UP, face_y) * Basis(Vector3.RIGHT, -PI * 0.75 if v >= 1.0 else -bt * 40.0)).scaled(Vector3.ONE * big), (toss[0] as Vector3).lerp(toss[1] + Vector3.UP * 2.6, v))
	if v >= 1.0 and t - dt < float(toss[4]): Fx.debris(toss[1], BARK, 14, 9.0); Sfx.at("thwack", toss[1], 4.0, 0.5); Fx.I.add_shake(0.3)
	if v >= 1.0 and fmod(bt, 0.13) < dt: Fx.shell(toss[1] + Vector3.UP * 0.4, 3.0, Color("f2f6ff", 0.5), 0.3, true)
