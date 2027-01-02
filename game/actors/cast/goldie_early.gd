extends Persona
## GOLDIE again, long before BURN RATE: alone by the road, with a megaphone, a flip chart and forty seconds. She has more slides than anybody has time
## for, and when she has lost she has another appointment. Whoever caught up with her keeps what falls out of her pockets.

const GOLD := Color("ffc93d")
const SHARE := {"look": Barrage.PAGE, "c": 2, "c2": 8}
var chart: MeshInstance3D; var chart_t := 0.0
var bubble: Array = []         # [middle, seconds, age]
var shouted := false; var coin_t := 0.0; var left := 6      # host: coins still to be lost on the way

func _init() -> void: who = "goldie_early"; fast = 15.0; near_r = [7.0, 12.0]; cards = {"cards": "Business Cards", "slide": "Slide 1 of 60", "change": "Keep the Change", "shake": "Shake on It", "seed": "Seed Round", "bubble": "It's Not a Bubble", "offer": "Final Offer", "funnel": "The Funnel", "swot": "Strengths and Weaknesses", "demo": "Live Demo", "clock": "Forty Seconds", "round": "Second Round", "exit": "Exit Strategy"}
func _dress() -> void:
	_held(load("res://actors/cast/goldie.gd").horn(), -PI * 0.5).scale = Vector3.ONE * 0.75; var m := Mk.new(); for s in [-0.7, 0.7]: m.at(Vector3(s, 1.4, 0.2), Vector3(0.12, 0, -s * 0.12)); m.cyl(Vector3.ZERO, 0.06, 0.06, 3.0, Color("8a5f3c"), 5)
	m.at(Vector3(0, 2.2, 0), Vector3(0.1, 0, 0)); m.box(Vector3.ZERO, Vector3(2.2, 1.7, 0.08), Color.WHITE); for q in [[-0.7, -0.45, 0.5], [-0.35, -0.4, 0.6], [0.0, -0.3, 0.8], [0.35, -0.1, 1.2]]: m.box(Vector3(q[0], q[1], -0.06), Vector3(0.24, q[2] * 0.6, 0.05), Color("39d98a"))
	m.box(Vector3(0.75, 0.15, -0.06), Vector3(0.24, 1.2, 0.05), Color("ffc93d")); chart = MeshInstance3D.new(); chart.mesh = m.mesh(); chart.material_override = doll.mat; chart.top_level = true; chart.visible = false; add_child(chart)

func _a_gearly_cards() -> float:     # one for you, one for you, and one for you
	_named("cards"); _beat(0.58, 5.4, func(i): _act("flick"); _volley(5 + i % 3, 0.8, 10.0, SHARE); if i % 4 == 3: _wheel(20, 7.0, i * 0.3), 0.4); return SPELL
func _a_gearly_slide() -> float:     # her chart. There is a hole in it, and a hole in every number
	_named("slide"); var gap := lerpf(1.8, 1.4, rush); var n := int(5.6 / gap) + 1; for i in n: _then(0.5 + gap * i, func():
		var u := _flat(position); var q := _gnd(position + u * 3.0); _act("chart", [q, atan2(-u.x, -u.z)]); var w := 13; var l := _doors(w); _v({"f": "wall", "at": q + Vector3.UP * 0.2, "u": u, "n": w, "step": 1.8, "gaps": l, "h": 2, "up": 1.5, "s": 9.0 * _pace(), "life": 5.0, "wait": 0.35}.merged(SHARE, true)))
	_beat(1.1, gap * n, func(i): _wheel(12, 7.0, i * 0.4), 1.3); return 1.1 + gap * n
func _a_gearly_change() -> float:    # she throws money at the problem
	_named("change"); _beat(0.7, 5.2, func(i): var q := _place(i, 2.5, 7.0); _act("bag", [q, 1.05]); _bomb(q, 3.6, 1.05, 14, 16.0), 0.3); _beat(1.4, SPELL, func(i): _volley(4 + i % 2, 0.6, 10.0), 1.0); return SPELL + 0.6
func _a_gearly_shake() -> float:     # hand first, at full speed. Step aside, politely
	_named("shake"); for w in 3: _then(0.2 + 2.0 * w, func():
		var d := _flat(position); var s := d.cross(Vector3.UP); var far := 6.0; while far < 19.5 and not World.I.sea(position.x + d.x * (far + 1.5), position.z + d.z * (far + 1.5), arena.y): far += 1.5      # not into the sea, not even for a customer
		_act("hand"); _run(d, far / 30.0, far + 4.5, 0.95); _beat(0.13, 0.6, func(_i): for q in [-1.0, 1.0]: _v({"f": "ring", "at": _gnd(position) + Vector3.UP * 1.1, "u": s * q, "n": 2, "arc": 0.5, "s": 1.0, "a": 6.0, "r0": 1.0, "life": 3.4}), 1.0))
	return 6.5
func _a_gearly_seed() -> float:      # a small circle of friends comes closer. There is always one who has not decided yet
	_named("seed"); var a := randf() * TAU; var side := _side(); _beat(0.95, 5.4, func(i): _ring_in(30, 7.5, a + side * i * 1.1), 0.4); _beat(1.4, 5.4, func(_i): _bomb(_place(0, 0.0, 0.0), 3.2, 1.1, 8, 15.0), 1.2); return 6.6
func _a_gearly_bubble() -> float:    # it is not a bubble. Get away from it
	_named("bubble"); for w in 2: _then(0.2 + 3.2 * w, func():
		var q := _gnd(position); _act("bubble", [q, 2.3]); _tele(q, 13.0, 2.3, 26.0); _beat(0.6, 1.9, func(i): _v({"f": "ring", "at": q + Vector3.UP * 1.1, "u": _dir(i * 0.5), "n": _many(12), "s": 6.5 * _pace(), "r0": 2.5, "life": 5.0}), 0.3)
		sched(2.3, func(): _act("pop", [q]); _v({"f": "ring", "at": q + Vector3.UP * 1.1, "u": _dir(w), "n": _many(26), "s": 8.0 * _pace(), "r0": 11.0, "life": 4.5})))
	return 6.6
func _a_gearly_funnel() -> float:    # many go in at the top. Hardly anybody comes out at the bottom
	_named("funnel"); var gap := lerpf(2.9, 2.5, rush)
	for w in 2: _then(0.1 + gap * w, func():
		var c: Vector3 = target.global_position; var u := _flat(position).rotated(Vector3.UP, 1.3 * w * _side()); var n := 21; var off := randi_range(-3, 3); for r in 5: sched(0.32 * r, func(): var wide: int = [5, 4, 3, 2, 1][r] + int(heat < 0.4); _sheet(u, n, 1.8, 10.0, range(10 + off - wide, 11 + off + wide), {"to": c}.merged(SHARE, true))))
	_beat(0.9, gap * 2.0, func(i): _volley(3 + i % 2, 0.35, 11.5), 1.3); return gap * 2.0 + 1.8
func _a_gearly_swot() -> float:      # four boxes. She goes through all of them, and only the last one is about you
	_named("swot"); var gap := lerpf(0.75, 0.6, rush)
	for w in 2: _then(0.1 + (gap * 4.0 + 0.6) * w, func():
		var c: Vector3 = target.global_position; var u := _way(); var order := [0, 2, 1, 3]; if w: order = [1, 3, 0, 2]
		for i in 4: sched(gap * i, func(): var d := u.rotated(Vector3.UP, PI * 0.5 * order[i] + PI * 0.25); _act("word", [c + d * 8.0 + Vector3.UP * 3.0, ["Strengths", "Weaknesses", "Chances", "Threats"][order[i]], 1.0]); for q in [d * 7.2, d.rotated(Vector3.UP, 0.42) * 15.0, d.rotated(Vector3.UP, -0.42) * 15.0]: _tele(_gnd(c + q), 6.0, 1.05, 21.0))
		sched(gap * 4.0 + 0.2, func(): _tele(_gnd(target.global_position), 4.0, 1.0, 20.0)))
	_beat(0.7, 5.8, func(i): _wheel(15, 7.5, i * 0.31), 0.9); return (gap * 4.0 + 0.6) * 2.0 + 0.8
func _a_gearly_demo() -> float:      # it worked this morning. It does not work. It works
	_named("demo"); for w in 3: _then(0.2 + 2.1 * w, func():
		var c := _mouth(); var u := _flat(position); var n := 5 + _many(8); var l := []; for r in 3: for k in n: l.append(c + u.rotated(Vector3.UP, ((k + 0.5 * (r % 2)) / (n - 1.0) - 0.5) * 1.9) * (5.0 + 2.6 * r))
		for r in 3: var part := l.slice(r * n, (r + 1) * n); sched(0.15 * r, func(): _linger(part, 1.35 - 0.15 * r))
		_act("word", [center() + Vector3.UP * 2.6, ["Any second now!", "Wait, wait!", "Look! Look!"][w], 1.2]); sched(1.33, func(): _act("puff", [position]); _let_go(l, func(x, _k): return (x - c) * Vector3(1, 0, 1), 12.5 * _pace(), {"life": 3.6})))
	_beat(1.3, 5.8, func(i): _bomb(_place(i, 2.0, 5.0), 3.3, 1.05, 7, 16.0), 0.9); return 6.9
func _a_gearly_clock() -> float:     # she has forty seconds, and talks faster the fewer there are left. Keep moving
	_named("clock"); var t := 0.2; for i in 13: _then(t, func(): var q := _place(0 if i % 3 else 1, 2.0, 4.0); _tele(q, 2.9 + 0.1 * i, 1.0, 16.0); if i % 2: _v({"wait": 1.0, "f": "ring", "at": _hip(q), "u": _dir(i), "n": _many(9), "s": 7.5 * _pace(), "r0": 0.6, "life": 3.6})); t += lerpf(0.72, 0.28, i / 12.0) * lerpf(1.25, 1.0, rush)
	_then(t + 0.3, func(): _act("word", [center() + Vector3.UP * 2.8, "Time!", 1.2]); _ring(_gnd(position), 40.0, 15.0, 15.0)); _beat(1.0, t, func(i): _volley(4 + i % 2, 0.7, 10.0, SHARE), 0.7); return t + 1.6
func _a_gearly_round() -> float:     # eight empty chairs around you, and every one of them has a question
	_named("round"); var c := _hip(target.global_position); var a := randf() * TAU; var side := _side(); var gap := 0.34 * _slack(); var n := int(5.4 / gap)
	for i in n: _then(0.5 + gap * i, func():
		var k := i * 3 % 8; var q := c + _dir(a + side * k * TAU / 8.0) * 17.0; if i < 8: Fx.beam(q, q + Vector3.UP * 3.0, GOLD, 0.4, 0.5)
		var d: Vector3 = target.global_position - q; d.y = 0.0; _v({"f": "ring", "at": Vector3(q.x, _gnd(q).y + 1.1, q.z), "u": d, "n": maxi(_many(6), 2), "arc": 0.75, "s": 10.0 * _pace(), "r0": 0.5, "life": 3.8}))
	_beat(1.9, 5.0, func(_i): _tele(_place(0, 0.0, 0.0), 4.0, 1.1, 19.0), 1.2); return 0.9 + gap * n
func _a_gearly_exit() -> float:      # back, back, back, and each time she leaves something for you to trip over
	_named("exit"); var gap := lerpf(1.6, 1.35, rush)
	for w in 4: _then(0.2 + gap * w, func():
		var o := -_flat(position); var q := _fit(target.global_position + o.rotated(Vector3.UP, randf_range(-0.9, 0.9)) * 15.0); var from := position; _leap(q, 0.6, 4.0); _line(_gnd(from), _flat(from), 30.0, 2.0, 1.0, 20.0)
		for k in 3: var b := _gnd(from.lerp(target.global_position, 0.35 + 0.4 * k)); _bomb(b, 3.0, 1.0 + 0.15 * k, 8, 16.0)
		sched(0.7, func(): _volley(6 + w % 2, 1.0, 11.0)))
	return gap * 4.0 + 0.8
func _last() -> float: _named("offer"); var s := _a_gearly_bubble(); _act("card", ["offer"]); _beat(0.9, 5.0, func(i): _volley(5 + i % 2, 0.8, 11.0, SHARE), 0.7); return s

func host_tick(dt: float) -> void:
	super(dt); if dead or bow_t < bow_len - 1.05 or bow_t < 0.0 or left <= 0: return
	coin_t -= dt; if coin_t > 0.0: return
	coin_t = 0.15; left -= 1; var g := maxi(roundi(Loot.bounty(Floors.worth(Geo.boss_level(type))) * 0.08 * Loot.DARE), 1); var r := {}; for id in Game.nearby(position): r[id] = {"gold": g, "items": []}
	Game.prizes(_gnd(position) + Vector3.UP * 1.2, r)
func on_act(k: String, a: Array) -> void:
	match k:
		"flick": doll.arm.l = 1.0; Sfx.at("lady_page", position, -6.0, 1.3)
		"chart": chart.visible = true; chart.position = a[0]; chart.rotation.y = a[1]; chart_t = 1.0; Fx.smoke(a[0], Color(0.9, 0.9, 0.9), 4, 1.0); Sfx.at("slot", a[0], 0.0, 0.8)
		"bag": doll.arm.l = 1.0; var o: Vector3 = a[0] - center(); Fx.p(center(), Vector3(o.x, 0, o.z) / a[1] + Vector3.UP * (o.y / a[1] + 10.0 * a[1]), GOLD, a[1], 0.8, 0.8, 20.0, 0.0, 0.0, 0.0, 1.0, 5.0); Sfx.at("coin", position, -5.0, 0.7)
		"hand": doll.arm.l = 1.0; Sfx.at("chime", position, -4.0, 1.4)
		"bubble": bubble = [a[0], a[1], 0.0]; Sfx.at("wind", a[0], 0.0, 0.7)
		"pop": bubble.clear(); Fx.shell(a[0] + Vector3.UP, 14.0, GOLD, 0.4); Fx.debris(a[0] + Vector3.UP * 3.0, GOLD, 30, 16.0); Fx.I.add_shake(0.5); Sfx.at("boom", a[0], 2.0, 1.2); Sfx.at("coin", a[0], 0.0, 0.8); Fx.word(a[0] + Vector3.UP * 5.0, Loc.t("It was a bubble"), GOLD, true, 1.4)
		_: super(k, a)
	if k in ["bow", "phase"] or k == "mode" and a[0] == "": bubble.clear()
func _aside(dt: float) -> void:
	chart_t -= dt; if chart.visible and chart_t <= 0.0: chart.visible = false
	if doll.arm.r < 0.05: doll.rot("armr", Vector3(0.6 + 0.15 * sin(bt * 4.0), 0, 0.2)); doll.rot("forer", Vector3(0.6, 0, 0))
	if mode in ["brace", "charge"]: doll.rot("arml", Vector3(1.6, 0, 0)); doll.rot("forel", Vector3.ZERO)
	if not bubble.is_empty(): bubble[2] += dt; if bubble[2] < bubble[1] + 0.2 and fmod(bt, 0.12) < dt: Fx.shell(bubble[0] + Vector3.UP * 1.5, 2.0 + 10.0 * bubble[2] / bubble[1], Color(GOLD, 0.45), 0.25)
	if bow_t > bow_len - 1.05 and bow_t > 0.0:
		if not shouted: shouted = true; Fx.word(center() + Vector3.UP * 3.0, Loc.t("He's awake! Gotta run!") if Story.home("goldie") else Loc.t("Let's circle back!"), GOLD, true, 2.4); Sfx.at("dash", position, 2.0)
		if randf() < dt * 40.0: Fx.p(center(), Vector3(randf_range(-4, 4), randf_range(3, 7), randf_range(-4, 4)), GOLD, 1.0, 0.28, 0.2, 20.0, 0.3, 0.0, 0.0, 1.0, 9.0)
