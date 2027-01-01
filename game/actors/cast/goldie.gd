extends Persona
## BURN RATE is a dragon called Runway, and somebody sits on him: GOLDIE, THE FOUNDER, who throws coins, shares and slides from up there. Once he has had
## enough he is small enough to fit next to her, and then there is GOLDIE herself, for whoever wants to hear the rest of the pitch: she runs about, he stamps,
## breathes and flies where she points. He is only a picture then, like the house in margot.gd: what hurts are the marks and the volleys that go with him.
## Both of them are in this file, see human(). Her story is in core/tales/goldie.gd.

const CUB := 0.55              # so much smaller he is then
const FIRE := {"look": Barrage.FLAME, "c": 0, "c2": 3}
const SHARE := {"look": Barrage.PAGE, "c": 2, "c2": 8}
const GOLD := Color("ffc93d")
const HUG := 8.0               # so close she wants you

var rider: Rig; var wing := 0.0
var pet := Vector3.ZERO; var pet_yaw := 0.0; var trot := 0.0
var job: Dictionary = {}       # what he is doing: {k, t so far, all of it, and where}
var hug: Array = []; var hug_node: MeshInstance3D      # the golden circle: [middle, seconds left]
var stay := 0.0                # host: she stands still for so long

func _init() -> void:
	who = "goldie"; brings = "burnrate"; fast = 14.0; near_r = [8.0, 14.0]
	cards = {"flames": "Burning Through It", "spend": "Quarterly Spending", "deck": "The Pitch Deck", "takeoff": "Cleared for Takeoff", "elevator": "Elevator Pitch", "dividend": "Dividend Day", "huddle": "Bring It In!", "crash": "Market Crash", "hockey": "Hockey Stick Growth", "vest": "Vesting Schedule", "must": "Everything Must Go", "buyback": "Share Buyback", "thing": "One More Thing", "split": "Stock Split", "ladder": "Career Ladder", "bull": "Bull Market", "coin": "Heads or Tails", "pyramid": "Not a Pyramid", "parachute": "Golden Parachute"}
func _v(d: Dictionary) -> void: super({"look": Barrage.PEARL, "c": 1, "c2": 2}.merged(d, true) if out else d)

static func horn() -> Mk:
	## A megaphone made of gold, or painted like it. It has been to nine hundred meetings, and somebody has had a bite of it.
	var m := Mk.new(); var g := Color(1, 1, 1, 0); var ink := Color("43203a"); m.cyl(Vector3(0, 0.1, 0), 0.05, 0.05, 0.34, ink, 6); for i in 3: m.cyl(Vector3(0, 0.0 + i * 0.085, 0), 0.058, 0.058, 0.03, Color("1fa868"), 6)
	m.at(Vector3(0, 0.34, -0.1), Vector3(-PI * 0.5, 0, 0)); m.cyl(Vector3(0, -0.13, 0), 0.07, 0.1, 0.08, ink, 8); m.cyl(Vector3(0, 0.1, 0), 0.12, 0.17, 0.4, Color("e8a826"), 10); m.cyl(Vector3(0, 0.0, 0), 0.15, 0.155, 0.05, ink, 10); m.cyl(Vector3(0, 0.27, 0), 0.19, 0.2, 0.06, Color("d8402a"), 10); m.cyl(Vector3(0, 0.5, 0), 0.17, 0.46, 0.5, Color("f0b832"), 10, false); m.cyl(Vector3(0, 0.66, 0), 0.382, 0.42, 0.06, Color("d8402a"), 10, false)
	m.torus(Vector3(0, 0.76, 0), 0.47, 0.04, Color("efe2c0"), 10, 5); m.cyl(Vector3(0, 0.74, 0), 0.46, 0.46, 0.02, Color("4a2418"), 10); m.cyl(Vector3(0, 0.755, 0), 0.3, 0.3, 0.02, Color("7a3a1c"), 10); m.cyl(Vector3(0, 0.79, 0), 0.13, 0.08, 0.06, g, 8)
	for i in 4: var a := 0.5 + i * 0.16; m.at(Vector3(0, 0.34, -0.86) + Vector3(cos(a), sin(a), 0) * 0.478, Vector3(0, 0, a + PI * 0.5)); m.box(Vector3.ZERO, Vector3(0.075, 0.085, 0.095), Color("4a2418"), 0.2)      # teeth
	var l := [Vector3(-0.2, 0.42, -0.1), Vector3(-0.235, 0.5, -0.28), Vector3(-0.23, 0.4, -0.36), Vector3(-0.33, 0.52, -0.6)]; for i in 3: Guise.rod(m, l[i], l[i + 1], 0.02, Color("1fa868"), 4)
	m.at(); return m
func _model() -> void:
	super(); var B: Node3D = nodes.body
	for s in [-1.0, 1.0]:      # far too small for him. He does not know that
		var m := Mk.new(); m.at(Vector3(s * 0.9, 0.5, 0), Vector3(0, 0, s * 0.5)); m.box(Vector3.ZERO, Vector3(2.0, 0.2, 0.3), Color("2b2426")); m.at(Vector3(s * 1.0, 0.1, 0.5), Vector3(0.2, 0, s * 0.5)); m.box(Vector3.ZERO, Vector3(1.9, 0.08, 1.0), Color("ff8a3d"), 0.7); m.at(); _n("wing" + ("l" if s < 0 else "r"), m, Vector3(s * 2.1, 1.2, 1.5), B)
	if human(): return      # she stands next to him
	rider = Guise.of(who); rider.scale = Vector3.ONE * 2.1; rider.position = Vector3(0, 2.9, 0.15); rider.seated = true; rider.perch = 1.0; B.add_child(rider); for q in rider.loose: if q.part == "tail": q.rest = Basis(Vector3.UP, -0.8) * q.rest      # round her, not into his chart
	var n := MeshInstance3D.new(); n.mesh = horn().mesh(); n.material_override = rider.mat; n.position = Vector3(0, -0.34, 0); n.rotation.x = -PI * 0.5; rider.parts.forer.add_child(n)
func _dress() -> void: _held(horn(), -PI * 0.5).scale = Vector3.ONE * 0.75
func exhibit(t: String) -> void: super(t); if rider: rider.animate(0.02, 0.0)

func _come() -> void:
	pet = _gnd(position + Basis(Vector3.UP, yaw) * Vector3(-4.6, 0, 2.2)); pet_yaw = yaw; job.clear(); Sfx.at("roar_burnrate", position, 2.0, 1.25); for i in 16: Fx.p(position + Vector3.UP * 8.0, Vector3(randf_range(-7, 7), randf_range(4, 12), randf_range(-7, 7)), GOLD, 1.4, 0.3, 0.2, 20.0, 0.4, 0.0, 0.0, 1.0, 9.0)
func _go() -> void: job.clear(); _let_loose()
func raise_foot() -> void: if bow_t >= 0.0: job = {"k": "stamp", "t": 0.0, "T": 0.7, "q": pet, "high": 3.0}; Sfx.at("roar_burnrate", pet, -2.0, 1.5)      # he votes, too
func _exit_tree() -> void: super(); _let_loose()
func _let_loose() -> void: hug.clear(); if is_instance_valid(hug_node): hug_node.queue_free(); hug_node = null
func _stop() -> void: super(); stay = 0.0
func _greet() -> void: Story.bark(who, "noted" if Story.x("goldie_no", 0) and randf() < 0.7 else "grave" if Story.n.get(who + "_lost", 0) > 0 and randf() < 0.5 else "door")

func _move(dt: float) -> void:
	if not out and not leap.is_empty():      # he can jump as well, with her on top
		leap[2] = minf(leap[2] + dt / leap[3], 1.0); var u: float = leap[2]; position = (leap[0] as Vector3).lerp(leap[1], u) + Vector3.UP * sin(u * PI) * float(leap[4]); if u >= 1.0: leap.clear()
		return
	stay = maxf(stay - dt, 0.0); if stay > 0.0: var o := target.global_position - position; yaw = lerp_angle(yaw, atan2(-o.x, -o.z), 1.0 - exp(-dt * 7.0)); vel = Vector3.ZERO; goal = Vector3(position.x, 0, position.z); turn_t = 0.0; return
	super(dt)

# ------------------------------------------------------------------ on his back
func _a_flames() -> float: _named("flames"); return super()
func _a_spend() -> float: _named("spend"); return super()
func _a_goldie_deck() -> float:      # slide after slide, and on each of them one thing is missing
	_named("deck"); var gap := lerpf(1.9, 1.35, rush); var n := int(6.0 / gap) + 1; var u := _flat(position); var side := _side()
	for i in n: _then(0.4 + gap * i, func(): var d := u.rotated(Vector3.UP, side * (i % 3) * 0.55); _act("slide", [target.global_position - d * 20.0, [3, 7, 12, 19, 40, 59][i % 6]]); _sheet(d, 21, 1.8, 9.5, _doors(21), SHARE))
	_beat(1.0, gap * n, func(i): _volley(3 + i % 2, 0.5, 11.0), 1.2); return 1.0 + gap * n
func _a_goldie_takeoff() -> float:   # down the runway. It is hot on both sides, and calm where he has just been
	_named("takeoff"); for w in 3: _then(2.35 * w + 0.2, func():
		var d := _flat(position); var s := d.cross(Vector3.UP); _run(d, 0.85, 30.0, 1.05)
		_beat(0.19, 0.8, func(_i): for q in [-1.0, 1.0]: _v({"f": "ring", "at": _gnd(position) + s * q * 2.5 + Vector3.UP * 1.1, "u": s * q + d * 0.5, "n": maxi(_many(4), 2), "arc": 1.1, "s": 6.5 * _pace(), "r0": 1.0, "life": 5.0}.merged(FIRE, true)), 1.05))
	_beat(1.45, 6.6, func(i): _volley(3 + i % 2, 0.8, 9.0, {"look": Barrage.PEARL, "c": 1, "c2": 2}), 0.8); return 7.3
func _a_goldie_elevator() -> float:  # up. It takes a moment, and then it comes down where you were going
	_named("elevator"); var t := lerpf(1.6, 1.3, rush); var each := t + 0.95; for w in 3: _then(0.2 + each * w, func():
		var q := _gnd(_place(0, 0.0, 0.0) - _flat(position) * 4.5); _leap(q, t, 24.0); _act("jump"); _tele(q, 8.0, t, 22.0); sched(t, func():
			_act("land", [q]); _ring(q, 27.0, 14.0, 10.0); _v({"f": "ring", "at": q + Vector3.UP * 1.2, "u": _dir(w * 0.4), "n": _many(20), "s": 6.5 * _pace(), "r0": 5.0, "life": 5.0, "look": Barrage.PEARL, "c": 1, "c2": 2})))
	_beat(0.9, each * 3.0, func(_i): _shower(5, 14.0, 9.0, Vector3.DOWN, {"look": Barrage.PEARL, "c": 1, "c2": 2}), 1.0); return each * 3.0 + 0.4
func _a_goldie_dividend() -> float:  # she pays everybody. In bags, from up there
	_named("dividend"); _beat(0.62, 5.6, func(i):
		var q := _place(i, 3.0, 9.0); var t := 1.15; _act("bag", [q, t]); _tele(q, 3.6, t, 17.0); _v({"wait": t, "f": "ring", "at": q + Vector3.UP, "u": _dir(i * 0.5), "n": _many(20), "star": 5.0, "amp": 0.3, "s": 7.0 * _pace(), "r0": 0.8, "life": 4.5, "look": Barrage.PEARL, "c": 1, "c2": 2}), 0.3)
	_beat(1.3, SPELL, func(i): _volley(6 + i % 2, 1.4, 9.0, SHARE), 1.1); return SPELL + 0.9

# ------------------------------------------------------------------ side by side
func _a_goldie_huddle() -> float:    # everybody together, now! The only quiet place is next to her. Until she lets go
	_named("huddle"); var c := _gnd(position); stay = 7.2; _act("huddle", [c, 5.4]); _act("job", [{"k": "orbit", "T": 5.6, "q": c, "r": 16.0, "a": randf() * TAU, "w": 1.5 * _side()}]); var side := _side()
	_beat(0.29, 4.2, func(i): _v({"f": "ring", "at": c + Vector3.UP * 1.2, "u": _dir(i * 0.23 * side), "n": _many(20), "s": 7.0 * _pace(), "r0": HUG + 2.0, "life": 5.0}.merged(FIRE if i % 3 == 0 else {}, true)), 1.5)
	_beat(0.6, 4.0, func(i): if Vector2(target.global_position.x - c.x, target.global_position.z - c.z).length() > HUG: _bomb(_place(i, 2.0, 5.0), 3.2, 1.0, 6, 14.0), 1.6)
	sched(5.4, func(): _act("letgo"); _tele(c, HUG, 1.15, 24.0, 1)); sched(6.6, func(): _act("land", [c]); _v({"f": "ring", "at": c + Vector3.UP * 1.2, "u": Vector3.FORWARD, "n": _many(28), "s": 9.0 * _pace(), "r0": HUG, "life": 5.0})); return 7.3
func _a_goldie_crash() -> float:     # he stamps, and everything on the ground jumps. So do you. The last one comes in pairs
	_named("crash"); var t := 0.3; for w in 3: _then(t, func():
		var q := _place(1, 6.0, 10.0); _act("job", [{"k": "stamp", "T": 1.2, "q": q, "high": 13.0}]); _tele(q, 5.0, 1.2, 20.0, 1); for k in (2 if w == 2 else 1): sched(1.2 + 1.15 * k, func(): _ring(q, 24.0, 12.5, 10.0))); t += lerpf(2.1, 1.9, rush)
	_beat(1.8, t, func(i): _volley(4 + i % 2, 0.8, 9.0), 0.9); return t + 1.4
func _a_goldie_hockey() -> float:    # nothing, nothing, nothing, and then straight up. Read the curve before he flies along it
	_named("hockey"); for w in 3: _then(0.2 + 2.3 * w, func():
		var u := _way(); var v := u.cross(Vector3.UP) * _side(); var c: Vector3 = target.global_position - u * 13.0 - v * 1.5; var l := []; for q in [[-8, 0.0], [0, 0.4], [6, 0.8], [11, 2.0], [15, 5.0], [18, 11.0], [20, 20.0], [21, 31.0]]: l.append(_gnd(c + u * float(q[0]) + v * float(q[1])))
		for i in l.size() - 1: var a: Vector3 = l[i]; var d: Vector3 = l[i + 1] - a; sched(0.07 * i, func(): _line(a, d, d.length() + 1.0, 2.2, 1.15, 20.0, 1))
		_act("job", [{"k": "path", "T": 1.35, "l": l}]); for i in l.size() - 1: var a: Vector3 = l[i]; var b: Vector3 = l[i + 1]; sched(1.2 + 0.07 * i, func(): var o := (b - a).cross(Vector3.UP).normalized(); for s in [-1.0, 1.0]: _v({"f": "ring", "at": (a + b) * 0.5 + Vector3.UP * 1.1, "u": o * s, "n": maxi(_many(4), 2), "arc": 0.7, "s": 6.0 * _pace(), "r0": 1.5, "life": 4.0}.merged(FIRE, true))))
	_beat(1.15, 6.8, func(i): _volley(5 + i % 2, 0.9, 9.0), 1.2); return 7.6
func _a_goldie_vest() -> float:      # a quarter at a time. He goes round like the hand of a clock, and you go round in front of him, or over
	_named("vest"); var c: Vector3 = _gnd(target.global_position); var a := randf() * TAU; var side := _side(); var gap := 0.36 * _slack(); var n := int(6.0 / gap); _act("job", [{"k": "orbit", "T": gap * n + 1.0, "q": c, "r": 15.0, "a": a, "w": side * 0.42 / gap}]); _tele(c, 4.0, 1.2, 18.0, 1)
	for i in n: _then(0.5 + gap * i, func(): var u := _dir(a + side * 0.42 * i); _line(c + u * 2.5, u, 24.0, 1.9, 1.0, 16.0, 1); if i % 5 == 4: _tele(c, 4.0, 1.0, 18.0, 1))
	_beat(0.7, gap * n, func(i): _wheel(13, 7.5, i * 0.29), 1.0); return gap * n + 1.7
func _a_goldie_must() -> float:      # he takes a deep breath, and everything flies to him. Do not go with it. The further away the better
	_named("must"); for w in 2: _then(0.2 + 3.7 * w, func():
		var q := _place(1, 5.0, 8.0); _act("job", [{"k": "sit", "T": 2.9, "q": q}]); _tele(q, 13.5, 2.6, 30.0, 1); _beat(0.45, 2.0, func(i): _v({"f": "ring", "at": q + Vector3.UP * 1.2, "u": _dir(i * 0.4), "n": _many(14), "s": -8.0 * _pace(), "r0": 27.0, "life": 24.0 / (8.0 * _pace())}), 0.1)
		sched(2.6, func(): _act("land", [q]); for k in 2: _v({"wait": 0.2 * k, "f": "ring", "at": q + Vector3.UP * 1.2, "u": _dir(k * 0.1), "n": _many(24), "s": 9.0 - 2.0 * k, "r0": 13.0, "life": 4.0}.merged(FIRE, true))))
	return 7.4
func _a_goldie_buyback() -> float:   # shares go out, and she wants them back, wherever she is by then. Look behind you
	_named("buyback"); _beat(1.0, 5.0, func(i):
		_act("shares"); _pause(22, 21.0, 1.1, i * 0.21, func(l): _let_go(l, func(_x, _k): return Vector3.UP, 0.01, {"life": 0.5}.merged(SHARE, true)); sched(0.45, func(): var h := center() - Vector3.UP * 1.2; _let_go(l, func(x, _k): var o: Vector3 = h - x; o.y = 0.0; return o, 10.0 * _pace(), {"life": 2.6}.merged(SHARE, true))), SHARE), 0.3)
	_then(2.6, func(): var q := _place(0, 0.0, 0.0); _act("job", [{"k": "stamp", "T": 1.1, "q": q, "high": 12.0}]); _tele(q, 5.5, 1.1, 24.0, 1)); return 7.4
func _a_goldie_split() -> float:     # one becomes two becomes four. Each of them is worth half as much, and there are four times as many
	_named("split"); _beat(1.25, 5.0, func(i):
		_act("shares"); var c := _mouth(); var n := 4 + _many(6); var l := []; for k in n: l.append([c, _dir(i * 0.35 + k * TAU / n)])
		_parts(l, 0, 9.0 * _pace()), 0.3)
	_beat(1.9, 5.4, func(i): _bomb(_place(i, 2.0, 5.0), 3.8, 1.1, 8, 18.0), 0.9); return SPELL + 0.8
func _parts(l: Array, gen: int, v: float) -> void:
	var t := 0.75; _let_go(l.map(func(q): return q[0]), func(_x, k): return l[k][1], v, {"life": t if gen < 2 else 3.4, "size": [0.9, 0.7, 0.5][gen]}); if gen > 1: return
	var next := []; for q in l: for s in [0.3, -0.3]: next.append([q[0] + q[1] * v * t, (q[1] as Vector3).rotated(Vector3.UP, s)])
	sched(t - 0.03, func(): _parts(next, gen + 1, v))
func _a_goldie_ladder() -> float:    # up, one rung after the other, and every rung is open on the other side
	_named("ladder"); var gap := lerpf(3.3, 2.9, rush); var step := lerpf(0.36, 0.28, rush)
	for w in 2: _then(0.1 + gap * w, func():
		var c: Vector3 = target.global_position; var u := _flat(position) * (1.0 - 2.0 * w); var s := u.cross(Vector3.UP); for i in 8: sched(step * i, func(): var q := c + u * (i * 4.6 - 8.0) - s * (1.0 if i % 2 else -1.0) * 1.2; _line(_gnd(q), s * (1.0 if i % 2 else -1.0), 24.0, 2.2, 1.0, 20.0))
		sched(step * 8.0 + 0.4, func(): _tele(_place(0, 0.0, 0.0), 4.4, 1.0, 22.0)))
	_beat(0.8, gap * 2.0, func(i): _volley(5 + i % 2, 0.8, 9.5, SHARE), 0.9); return gap * 2.0 + 0.9
func _a_goldie_bull() -> float:      # he only knows one direction, and she has told him that it is this one
	_named("bull"); var gap := lerpf(1.7, 1.45, rush)
	for w in 4: _then(0.2 + gap * w, func():
		var c: Vector3 = target.global_position; var from := _gnd(pet if w == 0 and pet.distance_to(c) < 26.0 else c + _way() * 17.0); var d: Vector3 = c + target.velocity * 0.3 - from; d.y = 0.0; d = d.normalized() if d.length() > 0.5 else _way(); var to := _gnd(from + d * 34.0); _line(from, d, 34.0, 3.3, 1.1, 24.0, 1); _act("job", [{"k": "path", "T": 1.6, "l": [from, to]}])
		for k in 5: sched(1.15 + 0.07 * k, func(): var o := d.cross(Vector3.UP); for s in [-1.0, 1.0]: _v({"f": "ring", "at": _hip(from + d * (k + 0.5) * 6.8), "u": o * s, "n": maxi(_many(4), 2), "arc": 0.8, "s": 7.0 * _pace(), "r0": 1.5, "life": 3.8}.merged(FIRE, true))))
	_beat(0.9, gap * 4.0, func(i): _volley(3 + i % 2, 0.6, 10.0), 1.0); return gap * 4.0 + 1.0
func _a_goldie_coin() -> float:      # one half of the floor, or the other. And sometimes it lands on its edge
	_named("coin"); var gap := lerpf(1.9, 1.65, rush); var edge := randi_range(2, 3)
	for w in 4: _then(0.2 + gap * w, func():
		var c: Vector3 = target.global_position; var u := _flat(position); var s := u.cross(Vector3.UP) * _side(); var on_edge := w == edge; _act("word", [c + Vector3.UP * 4.5, "Edge!" if on_edge else "Heads!" if randf() < 0.5 else "Tails!", 1.1]); Sfx.at("coin", c, 0.0, 0.7)
		for k in 4: for q in ([1.0, -1.0] if on_edge else [1.0]): _line(_gnd(c + s * q * ((4.6 if on_edge else 1.2) + 4.6 * k) - u * 21.0), u, 42.0, 2.5, 1.15, 22.0)
		sched(1.15, func(): _v({"f": "ring", "at": _hip(c + s * 6.0), "u": -s, "n": _many(24), "s": 8.0 * _pace(), "r0": 1.0, "life": 4.5})))
	_beat(0.8, gap * 4.0, func(i): _wheel(13, 7.5, i * 0.35), 0.9); return gap * 4.0 + 0.8
func _a_goldie_pyramid() -> float:   # it is a triangle. With you at the bottom of it
	_named("pyramid"); var gap := lerpf(1.35, 1.1, rush)
	for w in 5: _then(0.2 + gap * w, func():
		var c: Vector3 = target.global_position + target.velocity * 0.3; var u := _flat(position).rotated(Vector3.UP, [0.0, 2.1, -2.1, 1.0, -1.0][w]); var s := u.cross(Vector3.UP); var rows := 4 + int(3.0 * heat); var l := []; for r in rows: for k in r + 1: l.append(_hip(c - u * (17.0 + r * 1.7) + s * (k - r * 0.5) * 2.0))
		_linger(l, 0.65); sched(0.63, func(): _let_go(l, func(_x, _k): return u, 13.0 * _pace(), {"life": 3.2})))
	_beat(1.5, gap * 5.0, func(i): _bomb(_place(i, 2.0, 5.0), 3.4, 1.05, 7, 17.0), 0.8); return gap * 5.0 + 1.1
func _a_goldie_parachute() -> float: # she leaves the company, slowly, and everything she still had in her pockets falls out
	_named("parachute"); var t := 3.0
	for w in 2: _then(0.1 + (t + 0.75) * w, func():
		var q := _place(0, 0.0, 0.0); _leap(q, t, 15.0); _tele(q, 7.5, t, 26.0); _act("job", [{"k": "orbit", "T": t, "q": q, "r": 14.0, "a": randf() * TAU, "w": 1.6 * _side()}])
		_beat(0.4, t - 0.7, func(_i): var c := center(); _let_go(range(_many(16)).map(func(_k): return c), func(_x, _k): var e: Vector3 = target.global_position + _way() * sqrt(randf()) * 11.0 - c; return e, 13.0 * _pace(), {"life": 1.9}), 0.3)
		sched(t, func(): _act("land", [q]); _ring(q, 26.0, 14.0, 13.0); _v({"f": "ring", "at": _hip(q), "u": _dir(w), "n": _many(28), "s": 8.0 * _pace(), "r0": 2.0, "life": 4.5})))
	return (t + 0.75) * 2.0 + 0.3
func _last() -> float:               # and another one, and another one
	_named("thing"); var s := _a_goldie_buyback(); _act("card", ["thing"]); var gap := lerpf(1.9, 1.5, rush)
	for i in 3: _then(0.8 + gap * i, func(): var q := _place(i, 3.0, 7.0); _act("job", [{"k": "stamp", "T": 1.05, "q": q, "high": 13.0}]); _tele(q, 6.0, 1.05, 24.0, 1); sched(1.05, func(): _ring(q, 28.0, 13.5, 15.0)))
	return maxf(s, 2.2 + gap * 3.0)

func on_act(k: String, a: Array) -> void:
	match k:
		"job": job = (a[0] as Dictionary).duplicate(); job["t"] = 0.0; job["from"] = pet; doll.arm.l = 1.0; Sfx.at("call_burnrate", pet, -5.0, 1.4)
		"slide": rider.arm.r = 1.0; Fx.word(a[0] + Vector3.UP * 7.0, Loc.f("Slide {0} of 60", [a[1]]), GOLD, true, 1.6); Sfx.at("lady_page", a[0], 0.0, 0.8)
		"jump": Sfx.at("roar_burnrate", position, 0.0, 1.1); Fx.smoke(position, Color(0.6, 0.55, 0.48), 12, 3.0)
		"land": Fx.smoke(a[0], Color(0.6, 0.55, 0.48), 12, 3.0); Fx.debris(a[0], Color("4a3a3a"), 14, 11.0); Fx.shell(a[0], 9.0, Color("ff8a2f"), 0.45, true); Fx.I.add_shake(0.55); Sfx.at("boom_big", a[0], -1.0, 1.1); Sfx.at("coin", a[0], -2.0, 0.8)
		"bag": rider.arm.l = 1.0; var from := center() + Vector3.UP * 6.0; var o: Vector3 = a[0] - from; Fx.p(from, Vector3(o.x, 0, o.z) / a[1] + Vector3.UP * (o.y / a[1] + 10.0 * a[1]), GOLD, a[1], 1.1, 1.1, 20.0, 0.0, 0.0, 0.0, 1.0, 5.0); Sfx.at("coin", from, -4.0, 0.7)
		"shares": doll.arm.l = 1.0; doll.arm.r = 1.0; Sfx.at("lady_page", position, -2.0, 1.2)
		"huddle": _let_loose(); hug = [a[0], a[1]]; hug_node = Combat.I._tele_node(a[0], HUG, Color("ffd23f")); Fx.word(center() + Vector3.UP * 3.0, Loc.t("Bring it in!"), GOLD, true, 1.6); doll.arm.l = 1.0; doll.arm.r = 1.0
		"letgo": _let_loose(); Fx.word(center() + Vector3.UP * 3.0, Loc.t("And... break!"), Color("ff8a3d"), true, 1.0); job = {"k": "stamp", "t": 0.0, "T": 1.15, "q": a[0] if not a.is_empty() else position, "high": 14.0, "from": pet}
	if not k in ["job", "slide", "jump", "land", "bag", "shares", "huddle", "letgo"]: super(k, a)
	if k == "mode" and a[0] == "": _let_loose()

# ------------------------------------------------------------------ what everybody sees
func _pose(dt: float, mv: Vector3) -> void:
	super(dt, mv); wing += dt * (26.0 if not job.is_empty() or not leap.is_empty() else 5.0); var f := sin(wing) * (0.8 if not job.is_empty() else 0.3); nodes.wingl.rotation.z = f; nodes.wingr.rotation.z = -f
	if rider == null: return
	if rig.atk > 0.95 and not shown_only: rider.arm.r = 1.0
	rider.animate(dt, 0.0); rider.rot("armr", Vector3(lerpf(1.45, 1.8, rider.arm.r), 0, 0.12)); rider.rot("forer", Vector3(0.15, 0, 0)); if rider.arm.l < 0.1: rider.rot("arml", Vector3(2.6 + sin(bt * 5.0) * 0.3, 0, -0.3))      # waving at everybody
func _aside(_dt: float) -> void:
	if hug.is_empty():
		if stay <= 0.0 and doll.arm.r < 0.05: doll.rot("armr", Vector3(0.6 + 0.15 * sin(bt * 4.0), 0, 0.2)); doll.rot("forer", Vector3(0.6, 0, 0))
	else:
		for s in [["r", 1.0], ["l", -1.0]]: doll.rot("arm" + s[0], Vector3(0.4, 0, s[1] * (1.35 + 0.15 * sin(bt * 9.0)))); doll.rot("fore" + s[0], Vector3.ZERO)
func _shell(dt: float) -> void:
	## RUNWAY. When nobody needs him he waddles along beside her.
	if not hug.is_empty(): hug[1] -= dt; if hug_node: hug_node.material_override.set_shader_parameter("prog", clampf(1.0 - hug[1] / 5.4, 0.0, 1.0)); if fmod(bt, 0.3) < dt: Fx.shell(hug[0] + Vector3.UP * 0.3, HUG, Color(GOLD, 0.5), 0.5, true); if hug[1] <= -0.5: _let_loose()
	if pet == Vector3.ZERO: pet = position; pet_yaw = yaw      # nor where he was
	var k := CUB; var was := pet; var up := 0.0; var fire := false
	if job.is_empty():
		var o := position + Basis(Vector3.UP, yaw) * Vector3(-4.6, 0, 2.2) - pet; o.y = 0.0; pet += o * (1.0 - exp(-dt * 2.6)); pet.y = World.I.height(pet.x, pet.z, pet.y); if o.length() > 0.8: pet_yaw = lerp_angle(pet_yaw, atan2(-o.x, -o.z), 1.0 - exp(-dt * 6.0))
		else: pet_yaw = lerp_angle(pet_yaw, yaw, 1.0 - exp(-dt * 3.0))
	else:
		job.t += dt; var u: float = clampf(job.t / job.T, 0.0, 1.0); var want := pet; var ease_in := clampf(job.t / 0.4, 0.0, 1.0)
		match job.k:
			"stamp": var e := smoothstep(0.0, 0.8, u); want = (job.get("from", pet) as Vector3).lerp(job.q, e); up = sin(minf(pow(u, 1.3), 1.0) * PI) * float(job.high); ease_in = 1.0
			"path": var l: Array = job.l; var g := maxf(u - 0.35, 0.0) / 0.65 * (l.size() - 1); var i := mini(int(g), l.size() - 2); want = (l[i] as Vector3).lerp(l[i + 1], g - i); up = 4.5; fire = u > 0.35
			"orbit": want = job.q + _dir(job.a + job.w * job.t) * float(job.r); up = 4.0 + sin(bt * 3.0); fire = true
			"sit": want = job.q; k *= 1.0 + 0.35 * u + 0.03 * sin(job.t * (20.0 + 40.0 * u)); if randf() < dt * 30.0: var a := randf() * TAU; Fx.p(job.q + Vector3(cos(a) * 14.0, 1.0, sin(a) * 14.0), Vector3(-cos(a), 0.1, -sin(a)) * 16.0, GOLD, 0.8, 0.3, 0.1, 0.0, 0.0, 0.0, 0.0, 1.0, 9.0)
		var o := want - pet; o.y = 0.0; pet = pet.lerp(want, ease_in * ease_in); pet.y = World.I.height(pet.x, pet.z, position.y); if o.length() > 0.05 and job.k != "sit": pet_yaw = lerp_angle(pet_yaw, atan2(-o.x, -o.z), 1.0 - exp(-dt * 12.0))
		if job.t >= job.T:
			if job.k == "stamp": _thump(pet)
			job.clear()
	var mv := Vector2(pet.x - was.x, pet.z - was.z).length() / maxf(dt, 0.001); trot += dt * (5.0 + mv * 0.7); var gait := clampf(mv / 7.0, 0.0, 1.0); if up < 0.3: up = absf(sin(trot)) * 0.35 * gait
	nodes.legl.rotation.x = sin(trot) * 0.7 * gait; nodes.legr.rotation.x = -sin(trot) * 0.7 * gait; root.top_level = true; root.global_transform = Transform3D(Basis(Vector3.UP, pet_yaw).scaled(Vector3.ONE * k), pet + Vector3.UP * up)
	if up > 1.0 and randf() < dt * 40.0: for s in [-0.8, 0.8]: Fx.p(pet + Vector3(s, up + 0.6, 0), Vector3(randf_range(-1, 1), -9.0, randf_range(-1, 1)), Color("ff9a3d"), 0.45, 0.7, 0.2)      # that is how he flies
	if fire and randf() < dt * 45.0:
		var d := Basis(Vector3.UP, pet_yaw) * Vector3(0, -0.7, -1.0); if job.get("k", "") == "orbit": d = (job.q - pet).normalized() + Vector3.DOWN * 0.35
		Fx.p(pet + Vector3.UP * (up + 4.4), d * randf_range(12.0, 18.0), Color("ff8a2f") if randf() < 0.6 else GOLD, 0.7, 0.5, 1.7, 0.0, 0.5)
func _thump(q: Vector3) -> void: Fx.smoke(q, Color(0.6, 0.55, 0.48), 9, 2.4); Fx.debris(q, Color("4a3a3a"), 12, 10.0); Fx.shell(q, 7.0, Color("ff8a2f"), 0.4, true); Fx.I.add_shake(0.45); Sfx.at("boom", q, 0.0, 0.8); Sfx.at("coin", q, -5.0, 0.8)
