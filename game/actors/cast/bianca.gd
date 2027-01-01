extends Persona
## ABSOLUTE ZERO is a person: BIANCA, SIXTEEN DEGREES. She never walks, she skates, in long curves with a mug in her hand, and what she leaves behind breaks
## open. Her colleagues are still there from the evening she would not let end: they dance past in a line, they judge you, and they come closer when nobody
## is looking. She did not touch the thermostat. Her story is in core/tales/bianca.gd.

const Tales := preload("res://core/tales/bianca.gd")
const ICE := Color("bfeaff"); const WARM_R := 7.5      # so far does the blanket reach
const ARM := 4.2               # from one in the conga line to the next. You fit through
static var shapes := {}

var stuff := ShaderMaterial.new()      # what her props are made of
var mug: MeshInstance3D; var sent: Array = []      # and mugs on their way: [node, places, seconds they land, seconds]
var twirl_t := 0.0; var twirl := 0.0; var push := 0.0; var bank := 0.0; var trace := Vector3.INF; var shut_t := 0.0
var folk: Array = []           # colleagues: {n, how, at, d, sp, t, wait, stay}
var gate: Node3D; var leaf: Node3D; var gate_t := 0.0      # the door somebody left open
var over := {}                 # player -> the icicles above them: [node, seconds, where they fall, seconds until then]
var rug: MeshInstance3D; var rug_t := 0.0
var cold_t := 0.0; var froze := false      # as long as time goes differently
# host
var route: Callable; var route_s := 0.0; var route_t := 0.0      # a figure she skates
var still_t := 0.0; var way_a := 0.0
var gate_at := Vector3.INF; var asked := ""; var did := {}; var near_us: Array = []; var cross_t := 0.0

func _init() -> void:
	who = "bianca"; split = 1.0; fast = 17.0
	cards = {"thin": "Thin Ice", "twirl": "Pirouette", "eight": "Figure Eight", "door": "Close the Door", "argue": "Go On, Argue", "mug": "Careful, Hot", "dial": "It Wasn't Me", "conga": "Conga Line", "jury": "Compulsory Figures", "blanket": "Room for One More", "axel": "Single, Double, Triple", "statues": "When Nobody Looks", "draught": "Cold Air Sinks", "still": "Stay Like That"}

func _dress() -> void:
	stuff.shader = load("res://shaders/actor.gdshader"); mug = MeshInstance3D.new(); mug.mesh = Tales.mug().mesh(); mug.material_override = doll.mat; mug.position = Vector3(0, -0.4, -0.12); doll.parts.forel.add_child(mug)
static func shape(k: String) -> ArrayMesh:
	if shapes.has(k): return shapes[k]
	var m := Mk.new()
	match k:
		"frame": for s in [-1, 1]: m.box(Vector3(s * 1.75, 2.4, 0), Vector3(0.4, 4.8, 0.5), Color("8a5a38"))
		"leaf": m.box(Vector3(1.55, 2.3, 0), Vector3(3.1, 4.5, 0.18), Color("b87a45")); for q in 2: m.box(Vector3(1.55, 1.2 + q * 2.1, 0), Vector3(2.2, 1.6, 0.24), Color("a0683a")); m.ball(Vector3(2.8, 2.2, -0.2), Vector3.ONE * 0.16, Color("ffc93d"), 7, 5); m.box(Vector3(1.55, 4.0, -0.14), Vector3(1.5, 0.4, 0.04), Color("fff6e4"))
		"icicle": m.at(Vector3.ZERO, Vector3(PI, 0, 0)); m.cyl(Vector3(0, 1.0, 0), 0.42, 0.0, 2.2, Color("d6f4ff"), 6); m.cyl(Vector3(0.45, 0.6, 0.1), 0.24, 0.0, 1.3, ICE, 5); m.cyl(Vector3(-0.35, 0.5, -0.25), 0.2, 0.0, 1.1, ICE, 5); m.at()
		"desk": m.box(Vector3(0, 0.95, 0), Vector3(6.4, 0.2, 1.3), Color("e8eef6")); m.box(Vector3(0, 0.45, -0.55), Vector3(6.2, 0.9, 0.1), Color("9fc8dc")); m.box(Vector3(0, 0.45, -0.62), Vector3(2.4, 0.5, 0.05), Color("d8344a"))
		_:      # somebody at a party, in the middle of a laugh, and a good deal of frost
			var i := int(k.right(1)); var c: Color = [Color("ff8a5a"), Color("ffd23f"), Color("7fd08a"), Color("c48aff"), Color("ff7ab0"), Color("5aa9ff")][i].lerp(ICE, 0.38); var skin: Color = [Color("ffe0c8"), Color("b57a50"), Color("f0c8a4"), Color("8a5636"), Color("d9a27a"), Color("ffe0c8")][i].lerp(ICE, 0.4)
			m.cyl(Vector3(0, 0.12, 0), 0.75, 0.6, 0.24, ICE, 7); for s in [-1, 1]: m.box(Vector3(s * 0.14, 0.55, 0.12 * s), Vector3(0.21, 0.8, 0.24), Color("4a5a7a"))
			m.at(Vector3(0, 0.95, 0), Vector3(0.18, 0, 0.1 * (i % 3 - 1))); m.box(Vector3(0, 0.34, 0), Vector3(0.58, 0.7, 0.36), c, 0.88); m.box(Vector3(0, 0.92, 0.04), Vector3(0.4, 0.42, 0.4), skin); m.box(Vector3(0, 1.12, 0.07), Vector3(0.43, 0.12, 0.43), Color("4a2f20").lightened(0.12 * i).lerp(ICE, 0.3)); m.box(Vector3(0, 0.83, -0.17), Vector3(0.22, 0.1, 0.03), Color("7a2430")); for s in [-1, 1]: m.box(Vector3(s * 0.1, 0.99, -0.17), Vector3(0.1, 0.03, 0.02), Color("2a2238"))
			m.cyl(Vector3(0.02, 1.36, 0.05), 0.17, 0.0, 0.42, [Color("ffd23f"), Color("ff6ab0"), Color("5cf2ff")][i % 3], 7); m.box(Vector3(0.34, 0.75, -0.1), Vector3(0.16, 0.55, 0.16), c); m.cyl(Vector3(0.34, 1.12, -0.12), 0.1, 0.12, 0.22, Color("fff6e4"), 8); m.box(Vector3(-0.32, 0.5, -0.32), Vector3(0.16, 0.16, 0.6), c); m.at()
			for q in 4: m.at(Vector3(sin(q * 1.9 + i) * 0.38, 0.9 + q * 0.22, cos(q * 1.9 + i) * 0.26), Vector3(PI, 0, 0)); m.cyl(Vector3.ZERO, 0.07, 0.0, 0.34, Color("e8faff"), 5)
			m.at()
	shapes[k] = m.mesh(); return shapes[k]
func _thing(k: String) -> MeshInstance3D: var n := MeshInstance3D.new(); n.mesh = shape(k); n.material_override = stuff; n.top_level = true; add_child(n); return n

func _come() -> void: Sfx.at("ice", position, 0.0, 0.7); for i in 14: var d := _dir(i * TAU / 14.0); Fx.p(position + d * 2.0 + Vector3.UP * 0.4, d * 9.0 + Vector3.UP * 3.0, Color("e8faff"), 0.8, 0.3, 0.05, 8.0)
func _go() -> void:
	_warm(); _dark(); twirl_t = 0.0; gate_t = minf(gate_t, 0.3); for f in folk: f.stay = minf(f.stay, f.t + 0.3)
	for k in over: over[k][0].queue_free()
	over.clear()
func _stop() -> void: super(); route_s = 0.0; still_t = 0.0; gate_at = Vector3.INF; asked = ""; near_us.clear()
func _exit_tree() -> void: super(); _warm(); _dark()
func _warm() -> void:
	## Time goes as it always does again.
	cold_t = 0.0; if froze: froze = false; if Barrage.I: Barrage.I.rate_to = 1.0
func _dark() -> void:
	rug_t = 0.0; if Game.ui: Game.ui.talk.lamp = []
	if is_instance_valid(rug): rug.queue_free()
	rug = null

# ------------------------------------------------------------------ how she moves
func _figure(s: float, f: Callable) -> void: route = f; route_s = s; route_t = 0.0
func _move(dt: float) -> void:
	## In curves, always past you and round again, and never on foot.
	if not leap.is_empty() or mode in ["brace", "charge"]: super(dt); return
	kbv = Vector3.ZERO; var was := position
	if route_s > 0.0: _trace_it(dt); return
	if still_t > 0.0: still_t -= dt; vel = vel.lerp(Vector3.ZERO, 1.0 - exp(-dt * 3.5)); position = _gnd(position + vel * dt); return
	else:
		turn_t -= dt; var me_at := Vector3(position.x, 0, position.z); var hub := Vector3(arena.x, 0, arena.z); var to := hub + (Vector3(target.global_position.x, 0, target.global_position.z) - hub).limit_length(arena_r - 6.0)      # you may stand further out than she goes
		if turn_t <= 0.0 or me_at.distance_to(goal) < 4.0 or to.distance_to(goal) > 24.0:
			turn_t = randf_range(1.8, 2.8); var o := to - me_at; goal = to + _dir(atan2(o.x, o.z) + randf_range(0.5, 1.2) * _side()) * randf_range(9.0, 14.0); var f := Vector2(goal.x - arena.x, goal.z - arena.z).limit_length(arena_r - 6.0); goal = Vector3(arena.x + f.x, 0, arena.z + f.y)
		var w := goal - me_at; if w.length() > 0.1: way_a = rotate_toward(way_a, atan2(w.x, w.z), dt * 2.7)
		vel = vel.lerp(_dir(way_a) * fast * lerpf(0.72, 1.0, rush), 1.0 - exp(-dt * 4.0)); position = _gnd(position + vel * dt)
	_lead_with(position - was, dt)
func _trace_it(dt: float) -> void:
	var was := position; route_t += dt / route_s; position = _gnd(position.move_toward(_fit(_gnd(route.call(minf(route_t, 1.0)))), 42.0 * dt)); if route_t >= 1.0: route_s = 0.0
	_lead_with(position - was, dt); if (position - was).length() > 0.01: vel = ((position - was) / maxf(dt, 0.001)).limit_length(fast); way_a = atan2(vel.x, vel.z)
func _lead_with(go: Vector3, dt: float) -> void: if Vector2(go.x, go.z).length() > 0.01: yaw = lerp_angle(yaw, atan2(-go.x, -go.z), 1.0 - exp(-dt * 9.0))
func _appear() -> void:
	## She comes in with one long curve, and stops exactly where she meant to.
	super(); var al := _alive(); if al.is_empty(): return
	var p: Vector3 = al[0].global_position; var o := position - p; o.y = 0.0; o = o.normalized() if o.length() > 0.1 else Vector3.FORWARD; var q := p + o * 7.5; var from := position; var mid := (from + q) * 0.5 + o.cross(Vector3.UP) * 13.0; _figure(1.7, func(u): var v := 1.0 - pow(1.0 - u, 1.7); return from.lerp(mid, v).lerp(mid.lerp(q, v), v))
func host_tick(dt: float) -> void:
	super(dt); if not safe(): return
	if route_s > 0.0 and bow_t < 0.0: _trace_it(dt); return
	var al := _alive(); if not al.is_empty(): var o: Vector3 = al[0].global_position - position; yaw = lerp_angle(yaw, atan2(-o.x, -o.z), 1.0 - exp(-dt * 6.0))

static func fires(p: Node3D) -> bool: return p.fire_t < 0.35 if p is Player else p.get("firing") == true      # do they shoot right now?
static func facing(p: Node3D) -> Vector3: var a: float = p.yaw if p is Player else p.ty if p is Puppet else p.rig.rotation.y; return Vector3(-sin(a), 0, -cos(a))
func _low(q: Vector3) -> Vector3: return q + Vector3.UP * 1.1

# ------------------------------------------------------------------ what she does
func _a_bia_thin() -> float:      # round you in long curves, in and out. What she has skated on breaks a moment later
	_named("thin"); var c: Vector3 = target.global_position; var a0 := atan2(position.x - c.x, position.z - c.z); var s := _side(); var secs := 5.0; var step := 0.24; var ways := {"last": _gnd(position)}
	_figure(secs, func(u): return c + _dir(a0 + s * u * TAU * 1.3) * (9.0 + 5.5 * sin(u * TAU * 2.5)))
	for i in int(secs / step): sched(0.3 + step * i, func():
		var q := _gnd(position); var o: Vector3 = q - ways.last; o.y = 0.0; var from: Vector3 = ways.last; ways.last = q; if o.length() < 0.8: return
		_line(from - o.normalized() * 0.6, o, o.length() + 1.2, 1.5, 1.15, 17.0)
		sched(1.15, func(): _act("crack", [from + o * 0.5]); _v({"f": "ring", "at": _low(from + o * 0.5), "u": o.cross(Vector3.UP).rotated(Vector3.UP, i * 0.4), "n": maxi(_many(8), 2), "s": 6.5 * _pace(), "r0": 0.6, "life": 4.5})))
	_beat(1.0, secs, func(i): _volley(5 + i % 2, 0.7, 10.0), 1.2); return secs + 1.4
func _a_bia_twirl() -> float:      # she pulls her arms in, so it gets faster and faster. At the end she lets go: jump
	_named("twirl"); still_t = 6.3; _act("twirl", [5.6]); var t := 0.6; var i := 0
	while t < 5.2:
		var n := i; _then(t, func(): _wheel(28, 7.0 + n * 0.28, n * 1.25, {"arc": TAU * 0.8, "w": 0.55 if n % 2 else -0.55, "c": 10 if n % 2 else 5, "c2": 2}))
		t += lerpf(0.9, 0.46, minf(t / 5.0, 1.0)) * _slack(); i += 1
	_beat(1.3, 4.0, func(_i): _volley(5, 0.6, 12.5, {"look": Barrage.DART}), 1.4); _then(5.5, func(): _act("stomp", [_gnd(position)]); _ring(_gnd(position), 30.0, 15.0, 14.0)); return 6.3
func _a_bia_eight() -> float:      # an eight, with you where the lines cross. Get into one of the eyes, and out before it closes
	_named("eight"); var c := _fit(_gnd(target.global_position + Vector3(target.velocity.x, 0, target.velocity.z).limit_length(8.0) * 0.4)); var u := _way(); var R := 7.2; var draw := lerpf(4.4, 3.7, rush); var n := 24; var s := u.cross(Vector3.UP)
	var at := func(v: float) -> Vector3: var h := -1.0 if v >= 0.5 else 1.0; var a := fposmod(v * 2.0, 1.0) * TAU; return _fit(_gnd(c + u * h * R * (1.0 - cos(a)) + s * R * sin(a)))
	_leap(_gnd(c - s * 1.0), 0.9, 3.0); _then(1.0, func(): _figure(draw, at))
	for k in n: _then(0.1 + draw * k / n, func(): _tele(_gnd(at.call(float(k) / n)), 2.1, 1.0, 16.0)); _then(1.1 + draw * k / n, func(): _act("crack", [_gnd(at.call(float(k) / n))]); if k % 2 == 0: _v({"f": "ring", "at": _low(_gnd(at.call(float(k) / n))), "u": _dir(k * 0.7), "n": _many(8), "s": 6.0 * _pace(), "r0": 0.6, "life": 4.5}))
	for h in [1.0, -1.0]: _then(draw * (0.5 if h > 0.0 else 1.0) + 0.5, func(): _bomb(_gnd(c + u * h * R), 5.2, 1.15, 34, 20.0))
	_beat(0.9, draw, func(i): _volley(4 + i % 2, 0.6, 10.0), 1.4)
	return draw + 2.4
func _a_bia_door() -> float:      # lean into the wind, get there, and close it: then it is over at once, and she is nearly polite
	_named("door"); var o := arena - target.global_position; o.y = 0.0; var side := (o.normalized() if o.length() > 14.0 else _way()); var q := _gnd(target.global_position + side * 17.0); var u := _flat(q); var secs := 5.6; gate_at = q; _act("door", [q, u, secs + 1.0])
	for k in int(secs / 0.1): sched(0.9 + 0.1 * k, func():
		if not gate_at.is_finite(): return
		for p in _alive():
			var w: Vector3 = p.global_position - q; w.y = 0.0
			if w.length() < 4.4: _shut(); return
			if _up(p) < 12.0: Net.send_to(p.pid, "bump", [0.0, u * 0.72, eid]))
	_beat(0.86, secs - 0.8, func(i): if gate_at.is_finite(): var n := 15; _v({"f": "wall", "at": _low(q) - u * 1.0, "u": u, "n": n, "step": 2.0, "gaps": _doors(n) + ([] if heat > 0.4 else range(i % 2, n, 2)), "s": 12.0 * _pace(), "life": 4.0, "h": 1 + int(heat > 0.3), "up": 1.6}), 1.0)
	_beat(1.7, secs - 0.8, func(i): if gate_at.is_finite(): _volley(5 + i % 2, 0.8, 10.0), 1.6)
	_then(secs + 0.6, func(): if gate_at.is_finite(): gate_at = Vector3.INF; _act("shut", [false]); _ring(q, 34.0, 17.0, 14.0)); return secs + 1.2
func _shut() -> void:
	gate_at = Vector3.INF; _act("shut", [true]); _act("hush"); act_cd = 1.6; still_t = 1.6
func _a_bia_argue() -> float:      # as long as you shoot they hang over your head and grow. When you stop, they come down where you stood
	_named("argue"); var gap := lerpf(2.15, 1.85, rush)
	for w in 3: _then(0.2 + gap * w, func(): for p in _alive():
		var pid: int = p.pid; var st := {"t": 0.0, "n": 0, "gone": false}; _act("hang", [pid])
		for k in 14: sched(0.55 + 0.1 * k, func():
			if st.gone or not is_instance_valid(p) or p.down: return
			st.t += 0.1; if fires(p): st.n += 1
			if fires(p) and k < 13: return
			st.gone = true; var q := _gnd(p.global_position); var r: float = 3.2 + 0.13 * st.n; _act("fall", [pid, q, 0.95]); _tele(q, r, 0.95, 21.0, 2); if st.n > 8: _act("say", ["last_word"])
			sched(0.95, func(): _act("crack", [q]); _v({"f": "ring", "at": _low(q), "u": _dir(q.x), "n": _many(12 + st.n), "s": 8.0 * _pace(), "r0": 1.0, "life": 4.5, "look": Barrage.DART}))))
	_beat(0.85, gap * 3.0, func(i): _wheel(21, 7.5, i * 0.45, {"arc": TAU * 0.86}), 0.8); _beat(1.8, gap * 3.0 - 1.0, func(i): _volley(5 + i % 2, 0.5, 12.0, {"look": Barrage.DART}), 1.5); return gap * 3.0 + 1.0
func _a_bia_mug() -> float:      # it skips over the ice like a stone, and wherever it touches, it stays hot for a while
	_named("mug"); var gap := lerpf(2.05, 1.65, rush)
	for w in 3: _then(0.3 + gap * w, func():
		var d := _flat(position); var far: float = clampf(target.global_position.distance_to(position), 9.0, 26.0); var l := []; var ts := []; for j in 4: l.append(_gnd(position + d.rotated(Vector3.UP, 0.09 * (w - 1)) * (far + (j - 2) * 5.6))); ts.append(0.95 + 0.3 * j)
		_act("mug", [_low(position), l, ts])
		for j in 4: var q: Vector3 = l[j]; _tele(q, 2.9, ts[j], 18.0, 1); _then(ts[j], func(): _zone("fire", q, 2.7, 3.6, 5.0); _v({"f": "ring", "at": _low(q), "u": d, "n": _many(9), "s": 7.0 * _pace(), "r0": 0.8, "life": 4.0, "look": Barrage.FLAME, "c": 12, "c2": 2})))
	_beat(0.95, gap * 3.0, func(i): _wheel(17, 7.5, i * 0.4)); return gap * 3.0 + 1.6

func _a_bia_dial() -> float:      # everything gets slow and heavy, you as well. Find your gap while it lasts, because it does not
	_named("dial"); for w in 2: _then(0.2 + 3.1 * w, func(): _act("dial", [0.22, 1.9, 1.7]))
	_beat(0.6, 5.6, func(i): _wheel(16, 9.5, i * 0.41, {"c": 10 if i % 2 else 9})); _beat(1.7, 5.6, func(i): _volley(5 + i % 2, 0.8, 11.0, {"look": Barrage.DART}), 0.5); return 6.7
func _line_up(c: Vector3, u: Vector3, n: int, sp: float) -> void:
	## They slide past, hands on each other's shoulders.
	var from := _gnd(c - u * 24.0); _line(from, u, 48.0, 1.5, 1.05, 0.0); var secs := (52.0 + n * ARM) / sp; _act("folk", ["slide", range(n).map(func(i): return from - u * ARM * i), u, sp, 1.05, secs])
	for i in n: near_us.append([from - u * ARM * i, u, sp, bt + 1.05, secs]); _v({"wait": 1.05, "f": "wall", "at": Vector3(from.x, _gnd(c).y + 1.1, from.z) - u * ARM * i, "u": u, "n": 1, "h": 2, "up": 1.5, "s": sp, "r0": 0.0, "life": secs, "size": 1.25, "look": Barrage.PEARL, "c": 10, "c2": 6, "dmg": 13.0})
func _a_bia_conga() -> float:      # let them pass, or slip through between two of them. And do not hit them: whoever does hears from her
	_named("conga"); near_us.clear(); var u := _way(); var sp := 10.0 * _pace(); var gap := lerpf(2.1, 1.7, rush)
	for w in 3: _then(0.2 + gap * w, func(): var v := u.rotated(Vector3.UP, w * PI * 0.5 + randf_range(-0.2, 0.2)); _line_up(target.global_position + v.cross(Vector3.UP) * (0.0 if w == 0 else 3.2 * _side()), v, 3 + int(heat > 0.6), sp))
	for k in 30: sched(1.4 + 0.2 * k, _hands_off)
	_beat(1.4, 5.4, func(i): _volley(5 + i % 2, 1.2, 9.5), 1.2); return 2.2 + gap * 3.0
func _hands_off() -> void:
	near_us = near_us.filter(func(f): return bt < f[3] + f[4]); if bt < cross_t: return
	for p in _alive():
		if not fires(p): continue
		var d := facing(p)
		for f in near_us:
			var o: Vector3 = f[0] + f[1] * f[2] * maxf(bt - f[3], 0.0) - p.global_position; o.y = 0.0; var far := o.dot(d); if far < 2.0 or far > 24.0 or (o - d * far).length() > 0.9: continue
			cross_t = bt + 1.7; _act("say", ["hit_them"]); var q := _gnd(p.global_position); _act("fall", [p.pid, q, 0.95]); _tele(q, 3.6, 0.95, 20.0, 2); return
func _a_bia_jury() -> float:      # three small orders. Whoever does as they are told gets a good mark, the others get the icicle
	_named("jury"); var o := position - target.global_position; o.y = 0.0; var c := _gnd(target.global_position + (o.normalized() if o.length() > 1.0 else _way()) * 13.0); _act("folk", ["jury", [c], _flat(c), 0.0, 0.3, 7.6]); var l := ["jump", "glide", "freeze"]; l.shuffle(); var gap := lerpf(2.45, 2.15, rush)
	for w in 3: var k: String = l[w]; var t := 0.35 + gap * w; _then(t, func(): _act("order", [k]); asked = k; did = {}; if k != "freeze": _wheel(24, 9.0, w * 0.9))
	for w in 3:
		var t := 0.35 + gap * w
		for q in 10: sched(t + 0.75 + 0.08 * q, func(): for p in _alive(): _note(p))
		_then(t + 1.6, func():
			var out := []; for p in _alive(): var good: bool = did.get(p.pid, 0) >= {"jump": 1, "glide": 5, "freeze": 6}[asked]; out.append([p.pid, randf_range(8.6, 9.9) if good else randf_range(1.1, 3.9)]); if not good: var q := _gnd(p.global_position); _act("fall", [p.pid, q, 0.95]); _tele(q, 3.4, 0.95, 21.0, 2)
			_act("score", [_gnd(c), out]); asked = ""; _wheel(36, 8.5, w * 0.7, {"at": _low(c), "arc": TAU * 0.9}))
	return 0.9 + gap * 3.0
func _note(p: Node3D) -> void:
	## Did they?
	var v := Vector2(p.velocity.x, p.velocity.z).length(); var ok: bool = _up(p) > 0.7 if asked == "jump" else v > 4.5 if asked == "glide" else v < 1.2
	if ok: did[p.pid] = did.get(p.pid, 0) + 1
func _a_bia_blanket() -> float:      # snow comes down on everything but her, and she does not wait. Go with her
	_named("blanket"); var secs := 5.8; var c: Vector3 = target.global_position; var a0 := atan2(position.x - c.x, position.z - c.z); var s := _side(); var R := 9.0; var turn := s * TAU * 0.6
	_leap(_gnd(c + _dir(a0) * 4.0), 0.4, 1.0); _then(0.45, func(): _figure(secs, func(u): return c + _dir(a0 + turn * u) * lerpf(4.0, R, minf(u * 4.0, 1.0)))); _act("rug", [secs + 0.3])
	_beat(0.26, secs - 1.4, func(i):
		var t: float = 1.6 + 0.26 * _slack() * i; var at := _fit(_gnd(c + _dir(a0 + turn * clampf((t + 0.7) / secs, 0.0, 1.0)) * R)); var l := []; for k in _many(40): var q: Vector3 = at + _way() * (WARM_R + 1.8 + 21.0 * sqrt(randf())); l.append(_gnd(q) + Vector3.UP * 13.5)
		_let_go(l, func(_p, _k): return Vector3.DOWN, 11.0, {"life": 1.3, "c": 2, "c2": 10}), 1.6)
	_beat(0.9, secs - 1.0, func(i): _wheel(20, 7.0, i * 0.5, {"arc": TAU * 0.75}), 1.3); return secs + 0.8
func _a_bia_axel() -> float:      # one ring for the first, two for the second, three for the third. Count, or be far away
	_named("axel"); var t := 0.2
	for w in 3:
		_then(t, func():
			var q := _fit(_place(0, 0.0, 0.0) if w else _place(1, 5.0, 7.0)); var air := 0.95; _act("twirl", [air]); _leap(q, air, 6.0 + 2.5 * w); _tele(q, 4.4 + 0.5 * w, air, 24.0); still_t = air + 0.9 * w + 0.3
			_then(air, func(): _act("stomp", [q]); _v({"f": "ring", "at": _low(q), "u": _dir(w), "n": _many(14 + 3 * w), "s": 8.5 * _pace(), "r0": 1.0, "life": 5.0}); for k in w + 1: _then(0.9 * k, func(): _ring(q, 15.0, 13.0, 12.0))))
		t += 0.95 + 0.9 * w + lerpf(0.75, 0.55, rush)
	return t + 0.6
func _a_bia_statues() -> float:      # look at them and they stand still. They only want you to stay
	_named("statues"); var n := 3 + int(heat > 0.35) + int(heat > 0.8); var a0 := randf() * TAU; var l := []; var c: Vector3 = target.global_position; for i in n: l.append(_gnd(c + _dir(a0 + i * TAU / n) * 16.0))
	_act("folk", ["creep", l.duplicate(), Vector3.FORWARD, 0.0, 0.2, 6.8]); var here_i := range(n)
	for k in 52: sched(0.9 + 0.1 * k, func():
		if not is_instance_valid(target): return
		var d := facing(target); var eye_at: Vector3 = target.global_position
		for i in here_i.duplicate():
			var o: Vector3 = eye_at - l[i]; o.y = 0.0; var seen := d.angle_to(-o) < 0.85
			if not seen: l[i] = _gnd(l[i] + o.normalized() * 0.1 * lerpf(5.0, 7.0, rush))
			if o.length() < 3.0: here_i.erase(i); _act("gone", [i]); _bomb(l[i], 4.0, 1.15, 10, 20.0)
		if k % 2 == 0: _act("creep", [l.duplicate()]))
	_beat(0.9, 5.4, func(i): _wheel(15, 7.0, i * 0.42)); _beat(1.4, 5.0, func(i): _volley(4 + i % 2, 0.6, 11.0), 1.0); return 6.8
func _a_bia_draught() -> float:      # whoever thinks it is warmer up there
	_named("draught"); for k in 3: _then(0.65 * k, func(): for p in _high(): var q := _gnd(_ahead(p, 1.0)); _flak(p, 4.4, 1.0, 2); _act("fall", [p.pid, q, 1.0]))
	for k in 3: _then(0.9 + 0.5 * k, func(): for p in _high(): _reel(p, 10.0))
	_beat(0.5, 2.6, func(i): _volley(5 + i % 2, 0.6, 12.0)); return 3.4
func _last() -> float:      # the whole evening again, and twice she holds it. While it stands still, you can walk through it
	_named("still"); still_t = 7.4; for w in 2: _then(1.75 + 3.1 * w, func(): _act("dial", [0.0, 1.35, 1.3]))
	_beat(0.34, 1.5, func(i): _wheel(30, 9.5, i * 0.17, {"c": [10, 6, 1, 5][i % 4], "c2": 2})); _beat(0.34, 1.4, func(i): _wheel(30, 9.5, -i * 0.21, {"c": [6, 1, 5, 10][i % 4], "c2": 2}), 3.7); _beat(0.7, 5.0, func(i): _volley(5 + i % 2, 0.9, 11.0), 0.9)
	_then(6.6, func(): _act("stomp", [_gnd(position)]); _ring(_gnd(position), 34.0, 15.0, 14.0)); return 7.4

func on_act(k: String, a: Array) -> void:
	match k:
		"phase", "mode":      # whatever the wind was for, it is over: the door goes, or you would still walk to it
			gate_at = Vector3.INF; gate_t = minf(gate_t, 0.3); _dark()
			if k == "phase": route_s = 0.0; still_t = 0.0; twirl_t = minf(twirl_t, 0.3); for q in over.keys(): _unhang(q)
			super(k, a)
		"card": super(k, a); bark("s_" + a[0])
		"say": Game.ui.talk.hush(); bark(a[0])
		"crack": Fx.debris(a[0], Color("d6f4ff"), 7, 8.0); Fx.shell(a[0], 2.4, ICE, 0.3, true); Sfx.at("ice", a[0], -5.0, randf_range(0.9, 1.3))
		"stomp": Fx.debris(a[0], Color("d6f4ff"), 14, 11.0); Fx.shell(a[0], 6.0, ICE, 0.4, true); Fx.I.add_shake(0.35); Sfx.at("ice", a[0], 3.0, 0.7); Sfx.at("thud", a[0], 0.0)
		"twirl": twirl_t = a[0]; Sfx.at("wind", position, 0.0, 1.5)
		"door": _hang_door(a[0], a[1], a[2])
		"shut":
			shut_t = 0.01; gate_t = minf(gate_t, 1.1); if is_instance_valid(gate): Sfx.at("boom", gate.global_position, 4.0, 1.4); Sfx.at("doors", gate.global_position, 4.0); Fx.shell(gate.global_position + Vector3.UP * 2.0, 6.0, Color("ffd98a") if a[0] else ICE, 0.5, true)
			Fx.I.add_shake(0.4); if a[0]: Game.ui.talk.hush(); bark("shut")
		"hang":
			_unhang(a[0]); if Game.peer_node(a[0]) == null: return
			over[a[0]] = [_thing("icicle"), 0.0, Vector3.INF, 0.0]; if a[0] == Net.my_id: Sfx.play("ice", -10.0, 1.6)
		"fall":
			if not over.has(a[0]): over[a[0]] = [_thing("icicle"), 0.0, Vector3.INF, 0.0]
			over[a[0]][2] = a[1]; over[a[0]][3] = a[2]; over[a[0]][1] = 0.0
		"mug": mug.visible = false; _later(0.9, func(): mug.visible = true); doll.arm.l = 1.0; Sfx.at("swing", position, 0.0, 1.2); var n := MeshInstance3D.new(); n.mesh = mug.mesh; n.material_override = stuff; n.top_level = true; add_child(n); n.scale = Vector3.ONE * 5.0; n.global_position = a[0]; sent.append([n, [a[0]] + a[1], [0.0] + a[2], 0.0])
		"dial":
			froze = true; cold_t = a[1] + a[2]; Barrage.here().rate_to = a[0]; Sfx.play("lady_wipe", -6.0, 0.6); Fx.shell(center(), 40.0, ICE, 0.9); if Game.player: Game.player.chill = maxf(Game.player.chill, 1.0)
			_later(a[1], func(): if froze: Barrage.here().rate_to = 1.4; Sfx.play("lady_wipe", -5.0, 1.6); Fx.shell(center(), 40.0, Color("ffc89a"), 0.6); if Game.player: Game.player.chill = 0.0)
		"folk": _party(a)
		"creep": for f in folk: if f.how == "creep" and f.i < a[0].size(): f.at = a[0][f.i]
		"gone": for f in folk: if f.how == "creep" and f.i == a[0]: f.stay = minf(f.stay, f.t + 0.9); Sfx.at("chime", f.at, 0.0, 1.5)
		"order": Game.ui.talk.card(Loc.t({"jump": "Jump!", "glide": "Glide!", "freeze": "Freeze!"}[a[0]])); Sfx.play("lady_bell", -8.0, {"jump": 1.5, "glide": 1.2, "freeze": 0.9}[a[0]])
		"score": for q in a[1]: if q[0] == Net.my_id: for i in 3: Fx.word(a[0] + Vector3.UP * 4.6 + _flat_to(a[0]).cross(Vector3.UP) * (i - 1) * 2.0, "%.1f" % clampf(q[1] + (i - 1) * 0.2, 0.0, 10.0), Color("8dffb0") if q[1] > 5.0 else Color("ff8a8a"), true, 1.6); Sfx.play("chime" if q[1] > 5.0 else "deny", -6.0)
		"rug": _dark(); rug_t = a[0]; rug = Combat.I._tele_node(_gnd(position), WARM_R, Color("ffb04a")); Sfx.at("chime", position, 0.0, 0.8)
		_: super(k, a)
func _flat_to(q: Vector3) -> Vector3: var o: Vector3 = Game.player.global_position - q; o.y = 0.0; return o.normalized() if o.length() > 0.1 else Vector3.BACK

# ------------------------------------------------------------------ what everybody sees
func _hang_door(q: Vector3, u: Vector3, secs: float) -> void:
	if is_instance_valid(gate): gate.queue_free()
	gate = Node3D.new(); gate.top_level = true; add_child(gate); gate.global_position = q; gate.rotation.y = atan2(-u.x, -u.z); gate_t = secs; shut_t = 0.0
	var f := MeshInstance3D.new(); f.mesh = shape("frame"); f.material_override = stuff; gate.add_child(f); leaf = MeshInstance3D.new(); leaf.mesh = shape("leaf"); leaf.material_override = stuff; gate.add_child(leaf); leaf.position = Vector3(-1.55, 0, 0); leaf.rotation.y = 1.9; Sfx.at("doors", q, 3.0, 0.7); Sfx.at("wind", q, 4.0, 0.7)
func _party(a: Array) -> void:
	## Everybody is still here.
	var l: Array = a[1]; var u: Vector3 = a[2]
	if a[0] == "jury":
		var s := u.cross(Vector3.UP); var d := {"n": _thing("desk"), "how": "stand", "i": 9, "at": l[0] + u * 1.4, "d": u, "sp": 0.0, "t": 0.0, "wait": a[4], "stay": a[5], "k": 1.2}; folk.append(d)
		for i in 3: folk.append({"n": _thing("guest%d" % [0, 3, 4][i]), "how": "stand", "i": i, "at": l[0] + s * (i - 1) * 2.3, "d": u, "sp": 0.0, "t": 0.0, "wait": a[4] + 0.1 * i, "stay": a[5], "k": 1.7})
		return
	for i in l.size(): folk.append({"n": _thing("guest%d" % (i % 6)), "how": a[0], "i": i, "at": l[i], "d": u, "sp": a[3], "t": 0.0, "wait": a[4], "stay": a[5], "k": 1.75})
func _guests(dt: float) -> void:
	var i := 0
	while i < folk.size():
		var f: Dictionary = folk[i]; var n: MeshInstance3D = f.n; f.t += dt; if f.t > f.stay + 0.3: n.queue_free(); folk.remove_at(i); continue
		i += 1; var q: Vector3 = f.at; var d: Vector3 = f.d; var s: float = smoothstep(0.0, 0.3, f.t) * (1.0 - smoothstep(f.stay, f.stay + 0.3, f.t)) * f.k; var tilt := 0.0
		match f.how:
			"slide": q += d * float(f.sp) * maxf(f.t - f.wait, 0.0); q.y = World.I.height(q.x, q.z, q.y); tilt = sin(f.t * 7.0 + f.i * 1.4) * 0.16; q += d.cross(Vector3.UP) * sin(f.t * 3.5 + f.i * 0.7) * 0.25
			"creep":
				var p := Game.player.global_position if Game.player else position; d = p - q; d.y = 0.0; d = d.normalized() if d.length() > 0.1 else Vector3.FORWARD; if n.visible and f.t > 0.4: q = n.global_position.lerp(q, 1.0 - exp(-dt * 9.0))
				if n.global_position.distance_to(q) > 0.03: Fx.p(q + Vector3.UP * 0.2, Fx.rv() * 2.0, Color("e8faff"), 0.5, 0.16, 0.03); tilt = sin(f.t * 30.0) * 0.05
		n.global_transform = Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)) * Basis(Vector3.BACK, tilt) * Basis.from_scale(Vector3.ONE * maxf(s, 0.01)), q)
func _unhang(pid) -> void:
	if over.has(pid): over[pid][0].queue_free(); over.erase(pid)
func _icicles(dt: float) -> void:
	for pid in over.keys():
		var e: Array = over[pid]; var n: MeshInstance3D = e[0]; var p := Game.peer_node(pid); e[1] += dt; if p == null: _unhang(pid); continue
		if not (e[2] as Vector3).is_finite():
			n.global_position = n.global_position.lerp(p.global_position + Vector3.UP * (6.6 + sin(bt * 4.0) * 0.1), 1.0 if e[1] <= dt * 1.5 else 1.0 - exp(-dt * 14.0)); n.scale = Vector3.ONE * minf(0.5 + e[1] * (1.1 if fires(p) else 0.6), 2.4); n.rotation.z = sin(bt * 22.0) * (0.05 if fires(p) else 0.0)
			if e[1] > 3.0: _unhang(pid)
			continue
		var u := clampf(e[1] / maxf(e[3], 0.1), 0.0, 1.0); n.scale = Vector3.ONE * maxf(n.scale.x, 1.5); n.global_position = (e[2] as Vector3) + Vector3.UP * lerpf(9.0 if u < 0.5 else 9.0 * (1.0 - pow((u - 0.5) * 2.0, 2.0)) + 1.8, 1.8, 1.0 if u >= 1.0 else 0.0)
		if u >= 1.0: Fx.debris(e[2], Color("d6f4ff"), 14, 11.0); Fx.shell(e[2], 3.6, ICE, 0.35, true); Fx.I.add_shake(0.12); Sfx.at("ice", e[2], 1.0, 0.8); _unhang(pid)
func _mugs(dt: float) -> void:
	var i := 0
	while i < sent.size():
		var e: Array = sent[i]; e[3] += dt; var t: float = e[3]; var l: Array = e[1]; var ts: Array = e[2]; var k := 0; while k < ts.size() - 1 and t >= ts[k + 1]: k += 1
		if k >= ts.size() - 1: Fx.debris(l[-1], Color("fff6e4"), 10, 8.0); Sfx.at("break", l[-1], -2.0, 1.5); e[0].queue_free(); sent.remove_at(i); continue
		i += 1; var u: float = (t - ts[k]) / maxf(ts[k + 1] - ts[k], 0.01); e[0].global_position = (l[k] as Vector3).lerp(l[k + 1], u) + Vector3.UP * (0.7 + sin(u * PI) * (6.0 if k == 0 else 2.0)); e[0].rotation = Vector3(t * 9.0, 0, t * 5.0); Fx.smoke(e[0].global_position, Color(1, 1, 1), 1, 1.2)
		if t - dt < ts[k] and k > 0: Fx.debris(l[k], Color("7a4a2a"), 10, 8.0); Fx.smoke(l[k], Color(1, 1, 1), 4, 2.4); Sfx.at("splash", l[k], -2.0, 1.2)

func _walk(dt: float, up: float) -> void:
	## Nobody has ever seen her take a step.
	doll.animate(dt, 0.0, up < 0.6, 5.0, 0.0); if bow_t >= 0.0 or doll.act >= 0: return
	var g := clampf(spd / 9.0, 0.0, 1.0); push += dt * (1.6 + spd * 0.17); var s := sin(push); doll.parts.body.rotation.x = -0.42 * g; doll.parts.head.rotation.x = 0.3 * g
	if up < 0.6 and twirl_t <= 0.0: doll.rot("legl", Vector3(0.45 * g - maxf(-s, 0.0) * 1.15 * g, 0, -maxf(-s, 0.0) * 0.45 * g)); doll.rot("legr", Vector3(0.45 * g - maxf(s, 0.0) * 1.15 * g, 0, maxf(s, 0.0) * 0.45 * g)); doll.rot("shinl", Vector3(-0.6 * g, 0, 0)); doll.rot("shinr", Vector3(-0.6 * g, 0, 0))
	if doll.arm.r <= 0.0: doll.rot("armr", Vector3(-0.55, 0, 0.1)); doll.rot("forer", Vector3(0.5, 0, -0.9))      # one hand behind her back
	if doll.arm.l <= 0.0: doll.rot("arml", Vector3(0.75 + 0.42 * g, 0, -0.1)); doll.rot("forel", Vector3(1.0, 0, 0.3))      # and the mug in the other, never a drop
	if twirl_t > 0.0: for n in ["armr", "arml"]: doll.rot(n, Vector3(lerpf(1.2, 2.9, clampf(1.5 - twirl_t * 0.3, 0.0, 1.0)), 0, 0.0)); doll.parts.body.rotation.x = 0.0; doll.rot("legr", Vector3(1.0, 0, 0.3)); doll.rot("shinr", Vector3(-1.7, 0, 0))
func _aside(dt: float) -> void:
	_guests(dt); _icicles(dt); _mugs(dt); twirl_t = maxf(twirl_t - dt, 0.0); var up := position.y - World.I.height(position.x, position.z, position.y)
	if froze: cold_t -= dt; if froze and cold_t <= 0.0: _warm()
	twirl = lerpf(twirl, clampf(26.0 - twirl_t * 3.0, 12.0, 26.0) if twirl_t > 0.0 else 0.0, 1.0 - exp(-dt * 4.0)); doll.rotation.y = doll.rotation.y + dt * twirl if twirl > 2.0 else lerp_angle(doll.rotation.y, 0.0, 1.0 - exp(-dt * 8.0))
	bank = lerpf(bank, clampf(angle_difference(rig.rotation.y, yaw) * 3.0, -0.4, 0.4) if twirl <= 2.0 else 0.0, 1.0 - exp(-dt * 6.0)); doll.rotation.z = bank
	if fmod(bt, 0.16) < dt and mug.visible: Fx.smoke(mug.global_position + Vector3.UP * 0.4, Color(1, 1, 1), 1, 0.8)
	if up < 0.5:      # the line she draws
		if not trace.is_finite() or trace.distance_to(position) > 6.0: trace = position
		elif trace.distance_to(position) > 0.9: Fx.beam(trace + Vector3.UP * 0.14, position + Vector3.UP * 0.14, Color("d6f6ff", 0.75), 0.32, 1.5); if randf() < 0.4: Fx.p(position + Vector3.UP * 0.2, Fx.rv() * 3.0 + Vector3.UP * 2.0, Color("e8faff"), 0.5, 0.18, 0.03, 9.0)
		if trace.distance_to(position) > 0.9: trace = position
	else: trace = Vector3.INF
	if is_instance_valid(gate):
		gate_t -= dt; if shut_t > 0.0: shut_t += dt
		leaf.rotation.y = 1.9 + sin(bt * 9.0) * 0.12 if shut_t <= 0.0 else lerpf(1.9, 0.0, minf(shut_t / 0.12, 1.0)); gate.scale = Vector3.ONE * clampf(gate_t / 0.3, 0.02, 1.0)
		if shut_t <= 0.0: var u := -gate.global_basis.z.normalized(); var s := u.cross(Vector3.UP); for q in 2: Fx.p(gate.global_position + s * randf_range(-1.4, 1.4) + Vector3.UP * randf_range(0.4, 4.0), u * randf_range(16.0, 24.0) + s * randf_range(-3, 3), Color("e8faff"), 1.3, 0.2, 0.08, 0.0, 0.0, 1.0, 1.5)
		if gate_t <= 0.0: gate.queue_free(); gate = null
	if rug_t > 0.0:
		rug_t -= dt; if is_instance_valid(rug): rug.position = _gnd(position) + Vector3.UP * 0.1; rug.material_override.set_shader_parameter("prog", 0.6); Game.ui.talk.lamp = [position, WARM_R]
		if fmod(bt, 0.25) < dt: Fx.light(position + Vector3.UP * 3.0, Color("ffc88a"), 4.0, 13.0, 0.4)
		if rug_t <= 0.0: _dark()
