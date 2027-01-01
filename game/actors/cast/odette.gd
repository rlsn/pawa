extends Persona
## THE HEADHUNTER. ODETTE has perfect manners and a scythe, and the whole fight is an interview: first the easy round, then the other one. She asks, you
## answer with your feet, and she writes down a grade. Who she is looking for is in core/tales/odette.gd.

const ROOM_R := 4.4            # an answer has room for a whole team
const CHAIR_R := 2.7
## What she asks: the question, the right answer and two others. It takes people a while to notice what all the right ones have in common.
const ASKS := [
	["Where do you see yourself in five seconds?", "No idea", "In your chair", "On the floor"],
	["What is your greatest weakness?", "No comment", "I care too much", "Scythes"],
	["Would you work at weekends?", "No, never", "Gladly", "What is a weekend?"],
	["Somebody asks you for the impossible. You say?", "No can do", "At once", "How many?"],
	["May I call you in the middle of the night?", "No, I sleep", "Please do", "I never sleep"],
	["Would you do it for the experience?", "No, for money", "Of course", "I love experience"],
	["Your soul is a formality. Shall I hold it?", "No, thank you", "Careful, it's heavy", "Do take it"],
	["Everybody in the world wants something. Do they get it?", "No, luckily", "Everything", "Me first"],
	["What does one do on a Sunday?", "Nothing at all", "Overtime", "Ask for more work"],
	["Somebody offers me a position. I say?", "No, thank you", "When do I start?", "I made the chair"],
	["Must I answer every letter today?", "No, tomorrow", "Twice", "In triplicate"],
]
const WORK := 8                # so many of them are for the job. The others she asks for herself, once she has had a day off
const GOLD := Color("ffd27a"); const INK_C := Color("a58bff")

var scythe: MeshInstance3D; var gone_t := 0.0      # it is on its way out and back
var flung: Array = []          # [from, which way, how fast, how much slower, for how long]
var fly: MeshInstance3D
var whirl := 0.0
var others: Array = []         # the other applicants: {rig, from, to, t, stay}
var marks_l: Array = []        # [what lies there, seconds left]
var offer_t := 0.0             # she is holding out her hand
var asked := -1; var rude := {}      # host: who has already interrupted her
var raised := 0.0              # the scythe is up: a low sweep is about to come
var laid := 0.0                # when she puts it down for good, if this is that day

func _init() -> void:
	who = "odette"; split = 1.0; near_r = [8.0, 14.0]
	cards = {"odette_bar": "The Bar Is Low", "odette_ask": "The Interview", "odette_file": "We'll Keep You on File", "odette_seats": "Open Positions", "odette_heads": "Heads Will Roll", "odette_hand": "A Firm Handshake",
		"odette_noose": "Tight Deadline", "odette_behind": "Background Check", "odette_hush": "Please Don't Interrupt", "odette_exit": "Exit Interview", "odette_count": "Reduction in Headcount", "odette_shift": "Rotating Shift", "odette_review": "Annual Review"}

func _dress() -> void:
	var m := Mk.new(); var pole := Color("3a2f3a"); var steel := Color("dfe6f2")
	m.cyl(Vector3(0, 0.15, 0), 0.035, 0.035, 2.3, pole, 6); m.box(Vector3(0, 0.35, -0.07), Vector3(0.05, 0.05, 0.14), pole)
	var arc := func(u: float) -> Vector3: return Vector3(0, 1.26 + sin(u * PI * 0.75) * 0.26 - u * u * 0.62, 0.12 - u * 1.45)      # the blade, from the pole to its tip
	for k in 8: var a: Vector3 = arc.call(k / 8.0); var b: Vector3 = arc.call((k + 1) / 8.0); m.at((a + b) * 0.5, Vector3(atan2(b.y - a.y, a.z - b.z), 0, 0)); m.box(Vector3.ZERO, Vector3(0.04, 0.3 - k * 0.031, a.distance_to(b) * 1.12), steel); m.box(Vector3(0, -0.14 + k * 0.014, 0), Vector3(0.02, 0.05, a.distance_to(b)), Color(1, 1, 1, 0)); m.box(Vector3(0, 0.1 - k * 0.011, 0), Vector3(0.06, 0.07 - k * 0.006, a.distance_to(b) * 1.1), Color("7f86ad")); if k % 2 == 0 and k < 6: m.box(Vector3(0, 0.0, 0), Vector3(0.05, 0.05, 0.05), Color("7c5ae0"))
	# polished every evening. A violet ribbon where the blade begins, and a visiting card tied to it, in case somebody asks who it was
	m.at(); for y in [-0.98, -0.3, 0.28, 0.98]: m.cyl(Vector3(0, y, 0), 0.05, 0.05, 0.06, Color("b9bfdc"), 6)
	m.cyl(Vector3(0, -1.03, 0), 0.0, 0.05, 0.1, Color("b9bfdc"), 6); for i in 4: m.cyl(Vector3(0, 0.02 + i * 0.05, 0), 0.043, 0.043, 0.03, Color("7c5ae0"), 6)
	m.cyl(Vector3(0, 1.2, 0), 0.06, 0.05, 0.16, Color("7c5ae0"), 6); m.box(Vector3(0, 1.3, 0.1), Vector3(0.06, 0.16, 0.16), Color("7f86ad"), 0.6); Guise.bow(m, Vector3(0, 1.08, 0.03), 0.34, Color("7c5ae0"), Vector3(0, PI * 0.5, 0))
	m.at(Vector3(0.05, 0.84, 0.07), Vector3(0.18, 0, 0)); m.box(Vector3.ZERO, Vector3(0.014, 0.1, 0.17), Color("efe7fa")); m.box(Vector3(0.008, 0.015, 0), Vector3(0.01, 0.016, 0.1), Color("7c5ae0")); m.box(Vector3(0.008, -0.015, 0), Vector3(0.01, 0.01, 0.12), Color("4b3f72"))
	m.at(); scythe = _held(m); scythe.basis = Basis(Vector3.RIGHT, -PI * 0.5) * Basis(Vector3.UP, -PI * 0.5)      # the blade points away from her
	if shown_only: return
	fly = MeshInstance3D.new(); fly.mesh = scythe.mesh; fly.material_override = doll.mat; fly.scale = Vector3.ONE * big * 1.3; fly.visible = false; fly.top_level = true; add_child(fly)
	var c := Mk.new(); c.box(Vector3(0, 0.5, 0.05), Vector3(0.6, 0.07, 0.56), Color("4a3a5a")); c.box(Vector3(0, 0.95, 0.33), Vector3(0.6, 0.7, 0.06), Color("4a3a5a")); c.cyl(Vector3(0, 0.25, 0), 0.05, 0.05, 0.5, Color("2b2f42"), 6); c.cyl(Vector3(0, 0.03, 0), 0.3, 0.24, 0.06, Color("2b2f42"), 8)
	for k in 4:
		var r := Look.hero(7 if k < 3 else 1, [2, 10 if k % 2 else 1, 1, k % 3, 1, k, 2, 1, 1, 0]); r.top_level = true; r.visible = false; r.scale = Vector3.ONE * 1.5; add_child(r); var s := MeshInstance3D.new(); s.mesh = c.mesh(); s.material_override = r.mat; r.add_child(s); others.append({"rig": r, "from": Vector3.ZERO, "to": Vector3.ZERO, "t": 99.0, "stay": 0.0, "chair": s})
func _come() -> void:
	Sfx.at("wind", position, 0.0, 0.6); whirl = 1.0
	for i in 18: Fx.p(center() + Fx.rv() * 2.0, Fx.rv() * 5.0 + Vector3.UP * 3.0, Color("fffdf2"), 1.6, 0.3, 0.25, 4.0, 1.5, 0.0, 0.0, 2.0, 5.0)
func _go() -> void:
	_tidy(); offer_t = 0.0; flung.clear(); laid = 0.0; if Story.page.get("said", {}).get("odette.bow", "") != "od_end": return
	laid = 1.8; for l in Story.SCENES.od_end.say.slice(0, 2): laid += Story.time_of(Loc.t(l[1]))      # with "a day off"
	_later(laid, func(): _lay_down())
func _exit_tree() -> void: super(); _tidy()
func _tidy() -> void:
	for q in marks_l: if is_instance_valid(q[0]): q[0].queue_free()
	marks_l.clear(); for o in others: o.t = 99.0; o.rig.visible = false
func _lay_down() -> void:
	## The scythe stays where she puts it. She does not look back.
	scythe.visible = false; var n := MeshInstance3D.new(); n.mesh = scythe.mesh; n.material_override = MuseumUi.mat_of(INK_C); World.I.get_parent().add_child(n)
	n.global_position = _gnd(position + Basis(Vector3.UP, yaw) * Vector3(2.2, 0, -0.6)) + Vector3.UP * 0.12; n.global_basis = (Basis(Vector3.UP, randf() * TAU) * Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, PI * 0.5)) * Basis.from_scale(Vector3.ONE * big); Sfx.at("clang", n.global_position, 0.0, 0.8); Fx.smoke(n.global_position, Color(0.8, 0.78, 0.85), 8, 1.6); var t := n.create_tween(); t.tween_interval(40.0); t.tween_callback(n.queue_free)

# ------------------------------------------------------------------ what she does. The easy round
func _hold(secs: float) -> void: leap = [position, position, 0.0, secs, 0.0]; vel = Vector3.ZERO      # she stands perfectly still
func _sweep(r: float, dmg := 15.0, twice := false) -> void:
	## The scythe goes up first, so that whoever watches her knows when to jump.
	_act("raise"); _then(0.45, func(): _act("sweep"); _ring(_gnd(position), r, 18.0, dmg)); if twice: _then(0.6, func(): _act("sweep"); _ring(_gnd(position), r, 18.0, dmg))
func _there() -> Array: return Game.players().filter(func(p): return not p.down and p.global_position.distance_to(arena) < arena_r + 60.0)      # the candidates themselves, and not a copy one of them has made
func _a_odette_bar() -> float:       # low sweeps, single ones and close pairs. One jump is enough for a pair
	_named("odette_bar"); var t := 0.75; var gap := lerpf(1.8, 1.5, rush); _leap(target.global_position - _flat(position).rotated(Vector3.UP, 0.5 * _side()) * 13.0, 0.5, 3.0); _then(0.6, func(): _hold(gap * 4.0))      # from over there, or there would be no time to see it
	for k in 4: _then(t + gap * k, func(): _sweep(38.0, 13.0, k % 2 == 1))
	_beat(1.5, gap * 4.0 - 1.0, func(i): _volley(3 + i % 2, 1.1, 9.0), 1.5); return t + gap * 4.0 + 0.3
func _a_odette_ask() -> float:       # she asks, the answers lie on the ground, and it had better be the right one
	_named("odette_ask"); return _ask(lerpf(4.4, 3.5, rush))
func _ask(think: float) -> float:
	var c := _gnd(target.global_position); var a := randf() * TAU; var l := range(3).map(func(k): return _gnd(c + _dir(a + k * TAU / 3.0) * 8.2)); var right := randi() % 3; var own := Story.home("odette"); var nth := randi_range(WORK if own else 0, ASKS.size() - 1 if own else WORK - 1); if nth == asked: nth = nth + 1 if nth + 1 < (ASKS.size() if own else WORK) else nth - 1
	asked = nth; _act("ask", [nth, l, right, think + 1.25]); var early := {}
	_beat(0.3, think - 1.0, func(_i):      # nobody is paid for standing in between
		var rain := []; for k in _many(34): var q := c + _way() * 23.0 * sqrt(randf()) + Vector3.UP * 13.0; if l.all(func(o): return Vector2(q.x - o.x, q.z - o.z).length() > ROOM_R + 1.0): rain.append(q)
		for p in _alive(): if l.all(func(o): return not _in(p, o, ROOM_R)): for k in 2: rain.append(p.global_position + p.velocity * 0.5 * randf() + _way() * 2.2 * randf() + Vector3.UP * 13.0)
		_let_go(rain, func(_p, _k): return Vector3.DOWN, 10.0, {"life": 1.4, "look": Barrage.PAGE, "c": 2, "c2": 4}), 1.4)
	_then(think, func():
		for p in _there(): early[p.pid] = _in(p, l[right], ROOM_R)
		_act("answer", [right]); for k in 3: if k != right: _tele(l[k], ROOM_R, 1.2, 24.0); _v({"wait": 1.2, "f": "ring", "at": l[k] + Vector3.UP, "u": _dir(k), "n": _many(20), "s": 8.0 * _pace(), "r0": 1.0, "life": 2.6, "look": Barrage.PAGE, "c": 2, "c2": 4}))
	_then(think + 1.3, func():
		var best := "shy"
		for p in _there():
			var ok := _in(p, l[right], ROOM_R); var some := range(3).any(func(k): return _in(p, l[k], ROOM_R)); _act("grade", [p.pid, ("A" if early.get(p.pid, false) else "B") if ok else "D" if some else "F"])
			if ok: best = "right"
			elif some and best != "right": best = "wrong"
		_act("say", [best]))
	_beat(1.3, think, func(i): _volley(3 + i % 2, 0.9, 9.0), 1.6); return think + 2.0
func _in(p: Node3D, q: Vector3, r: float) -> bool: return Vector2(p.global_position.x - q.x, p.global_position.z - q.z).length() < r
func _a_odette_file() -> float:      # everything you did is written down, page after page, and then read out again all at once
	_named("odette_file"); var seen := []
	_beat(0.52, 3.6, func(_i): for p in _alive(): var q := _gnd(p.global_position); seen.append(q); _act("page", [q, 5.8]); _tele(q, 2.7, 1.25, 14.0), 0.3)
	_then(4.4, func(): _act("shut"); for q in seen.slice(-12): _tele(q, 3.1, 1.3, 20.0))
	_beat(0.95, 5.4, func(i): _volley(5 + i % 2, 0.9, 10.5)); return 6.2
func _a_odette_seats() -> float:     # four chairs and four people who are quicker than you. The second time even the last one is taken, until somebody gets up
	_named("odette_seats"); _then(0.1, func(): _round(false)); _then(3.7, func(): _round(true)); _beat(0.9, 6.0, func(i): _wheel(12, 6.5, i * 0.37)); return 7.2
func _round(full: bool) -> void:
	var c := _gnd(target.global_position); var a := randf() * TAU; var l := range(4).map(func(k): return _gnd(c + _dir(a + k * PI * 0.5) * 7.0)); var free := randi() % 4; var n := 0
	_act("seats", [l, 3.4])
	for k in 4: if k != free: var i := n; n += 1; _then(0.35 + 0.35 * i, func(): _act("sit", [i, l[k], 3.0 - 0.35 * i]))
	var seat: Vector3 = l[free]
	if full: seat = l[(free + 2) % 4]; _then(1.4, func(): _act("sit", [3, l[free], 2.0])); _then(1.85, func(): _act("rise", [l[(free + 2) % 4]]))
	_then(1.95 if full else 1.5, func():
		for i in range(-3, 4): for j in range(-3, 4):
			var q := c + Vector3((i + 0.5 * (absi(j) % 2)) * 5.6, 0.0, j * 4.9); var o := q - seat; o.y = 0.0
			if (q - c).length() < 15.0 and o.length() > 5.9: _tele(_gnd(q), 3.4, 1.4, 26.0)
		_then(1.45, func(): for p in _there(): _act("grade", [p.pid, "A" if _in(p, seat, CHAIR_R + 0.6) else "D"])))
func _a_odette_heads() -> float:     # out, and back to the place she threw it from
	_named("odette_heads"); for w in 3: _then(0.5 + 1.75 * w, func():
		var u := _flat(position); var s := 21.0; var a := -13.0; _act("throw", [center(), u, s, a, 3.1])
		_v({"f": "ring", "at": _mouth(), "u": u, "n": 3 + 2 * int(heat > 0.4), "arc": 0.9, "s": s, "a": a, "r0": 1.0, "life": 3.15, "size": 1.35, "dmg": HURT * 1.7}))
	_beat(0.62, 5.6, func(i): _wheel(15, 7.0, i * 0.29, {"look": Barrage.PEARL, "c": 2, "c2": 4})); return 6.4
func _a_odette_hand() -> float:      # come here. Whoever stays away gets the other hand. And do not hold on to it
	_named("odette_hand"); var reach := lerpf(2.1, 1.6, rush); for w in 2: _then(0.1 + (reach + 1.75) * w, func():
		var d := _flat(position); _leap(_gnd(target.global_position - d * 10.0), 0.55, 4.0)
		_then(0.6, func(): _hold(reach + 0.9); _act("hand", [position, reach]); _beat(0.5, reach - 0.4, func(i): _volley(3 + i % 2, 0.9, 9.0), 0.3))
		_then(0.6 + reach, func():
			_act("swing"); for p in _there(): _act("grade", [p.pid, "A" if _in(p, position, 5.0) else "C"])
			if _there().any(func(p): return _in(p, position, 5.0)): _act("say", ["shake"])
			for j in 3: _v({"wait": 0.2 * j, "f": "ring", "at": _mouth(), "u": _dir(j * 0.06), "n": _many(42), "s": 10.0 * _pace(), "r0": 5.2, "life": 4.5})
			_tele(_gnd(position), 5.0, 1.0, 22.0)))
	return (reach + 1.75) * 2.0 + 0.5

# ------------------------------------------------------------------ and the other one
func _a_odette_noose() -> float:     # a noose made of contracts. There is always one way out of a contract
	_named("odette_noose"); var pull := lerpf(2.3, 1.9, rush); for w in 3: _then(0.2 + (pull + 0.15) * w, func():
		var c: Vector3 = target.center(); var a := randf() * TAU; var arc := TAU * lerpf(0.72, 0.84, heat); _act("noose", [_gnd(c - _dir(a) * 7.5), pull])
		for j in 2: _v({"f": "ring", "at": c, "u": _dir(a), "arc": arc, "n": _many(44), "s": -13.0 / pull, "r0": 14.5 + j * 1.6, "life": pull + 0.1 * j, "look": Barrage.PAGE, "c": 2, "c2": 1})
		_tele(_gnd(c), 6.2, pull, 22.0))
	_beat(1.1, pull * 3.0, func(i): _volley(4 + i % 2, 0.7, 10.0), 1.0); return pull * 3.0 + 0.9
func _a_odette_behind() -> float:    # she always knows what you have behind you. It is her
	_named("odette_behind"); for w in 3: _then(0.2 + 1.95 * w, func():
		var p := target; var y: float = p.yaw if p is Player else p.ty if p is Puppet else p.rig.rotation.y; var q: Vector3 = p.global_position + Vector3(sin(y), 0, cos(y)) * 9.0; if Vector2(q.x - arena.x, q.z - arena.z).length() > arena_r: q = arena
		_act("whisper", [p.pid]); _leap(_gnd(q), 0.4, 8.0)
		_then(0.45, func(): _hold(1.1); var d := _flat(position); for k in 3: _line(_gnd(position), d.rotated(Vector3.UP, (k - 1) * 0.42), 34.0, 1.9, 0.95 + 0.12 * k, 22.0))
		_then(1.45, func(): _act("swing"); _volley(9 + w % 2, 1.7, 9.5)))
	return 6.2
func _shoots(p: Node3D) -> bool: return p.fire_t < 0.3 if p is Player else p.get("firing") == true
func _a_odette_hush() -> float:      # she is talking. You may dodge, but you may not shoot
	_named("odette_hush"); var says := 2.6; for w in 2: _then(0.3 + 3.3 * w, func():
		rude.clear(); _act("talk", [says]); var from := position
		for k in 19: _then(0.75 + 0.1 * k, func(): for p in _there(): if not rude.has(p.pid) and _shoots(p): _cut_in(p))
		_beat(0.62, 1.9, func(i): _row(_dir(from.x + i * 1.9), 7.5, _doors(19), {"look": Barrage.PAGE, "c": 2, "c2": 4}), 0.4)
		_then(says, func(): _sweep(34.0); if rude.is_empty(): _act("grade", [0, "A"]); if w == 1: _act("heard")))
	return 6.8
func _cut_in(p: Node3D) -> void: rude[p.pid] = 1; _act("cut", [p.pid]); _tele(_gnd(p.global_position), 4.0, 0.95, 26.0); _let_go(range(5).map(func(_i): return center()), func(x, i): return _aim(p, x).rotated(Vector3.UP, (i - 2) * 0.12), 15.0, {"size": 0.8})
func _a_odette_exit() -> float:      # she shows you the door. Take it
	_named("odette_exit"); var t := lerpf(3.0, 2.35, rush); for w in 2: _then(0.1 + (t + 0.9) * w, func():
		_leap(_gnd(target.global_position + _way() * 2.0), 0.5, 9.0); _then(0.55, func():
			_hold(t + 0.2); var r := 15.5 - 3.0 * w; _tele(_gnd(position), r, t, 30.0); _act("count", [t])
			_beat(0.7, t - 0.5, func(i): _v({"f": "ring", "at": _mouth(), "u": _dir(i * 2.4), "arc": TAU * 0.62, "n": _many(22), "s": -8.0 * _pace(), "r0": 27.0, "life": 2.6 / _pace()}), 0.2)
			_then(t, func(): _act("swing"); _v({"f": "ring", "at": _mouth(), "u": _dir(w), "n": _many(34), "s": 9.0 * _pace(), "r0": 12.0, "life": 4.0}))))
	return (t + 0.9) * 2.0 + 0.6
func _a_odette_count() -> float:     # row after row, and every row has one opening fewer
	_named("odette_count"); var u := _flat(position); var gap := 0.9 * _slack()
	for i in 6: _then(0.4 + gap * i, func():
		var g := []; var free := maxi(4 - i, 1); for k in free: var o := clampi(roundi(lerpf(4.0, 13.0, (k + randf()) / free)), 4, 13); g.append_array([o, o + 1] + ([o + 2] if heat < 0.5 else []))
		_row(u if i % 2 == 0 else -u, 10.0, g, {"size": 0.72}); _volley(3 + i, 0.9, 11.0))
	return 0.4 + gap * 6.0 + 0.8
func _row(u: Vector3, s: float, gaps: Array, o := {}) -> void:
	## A wall of them, just high enough to get over the bumps in this ground.
	var to: Vector3 = target.global_position; var y := to.y; for k in 7: y = maxf(y, _gnd(to - u * 3.4 * k).y)
	var at := to - u * 21.0; at.y = minf(y, to.y + 0.7) + 0.95; _v({"f": "wall", "at": at, "u": u, "n": 19, "step": 1.95, "gaps": gaps, "s": s * _pace(), "life": 46.0 / (s * _pace())}.merged(o, true))
func _a_odette_shift() -> float:     # long blades that turn around her. Walk with them, and jump when she sweeps. Then the shift turns the other way
	_named("odette_shift"); _hold(6.0); var way := _side(); var a0 := randf() * TAU; var gap := 0.12 * _slack(); var arms := 3 + int(heat > 0.6)
	_beat(0.12, 5.6, func(i): var u: float = i * gap; _wheel(arms, 13.0, a0 + way * 0.85 * (u if u < 2.9 else 5.8 - u), {"all": true, "size": 0.75}), 0.5)
	for t in [1.7, 3.3, 5.0]: _then(t, func(): _sweep(34.0, 13.0))
	return 6.2
func _last() -> float:               # everything on one form, and she has to fill it in as well
	_named("odette_review"); var s := _ask(lerpf(4.4, 3.6, rush)); for k in 3: _then(1.6 + 1.35 * k, func(): _sweep(38.0, 13.0))
	_beat(0.7, s, func(i): _wheel(13, 7.0, i * 0.31)); return s + 0.4

# ------------------------------------------------------------------ what everybody sees
func on_act(k: String, a: Array) -> void:
	match k:
		"raise": raised = 0.45; doll.arm.r = 1.0; Fx.shell(position + Vector3.UP * 0.6, 3.2, GOLD, 0.45, true); Sfx.at("slot", position, 0.0, 1.5)
		"sweep": whirl = 1.0; raised = 0.0; Fx.shell(position + Vector3.UP * 0.6, 9.0, INK_C, 0.4, true); Sfx.at("swing", position, 2.0, 0.8)
		"swing": whirl = 1.0; offer_t = 0.0; Sfx.at("slice", position, 2.0); Fx.I.add_shake(0.3)
		"ask":
			var q: Array = ASKS[a[0]]; var w := 2; if close_by(): Game.ui.talk.scene([["odette", q[0]]], false)
			Sfx.at("lady_page", position, 0.0)
			for i in 3:
				var s: String = q[1]
				if i != a[2]: s = q[w]; w += 1
				_sign(a[1][i], Loc.t(s), a[3]); Combat.I._tele_visual(a[1][i], ROOM_R, a[3], INK_C)
		"answer": Sfx.at("deny", position, -4.0, 0.8); doll.arm.r = 1.0
		"grade":
			if a[0] == 0 and not close_by(): return
			var good: bool = a[1] in ["A", "B"]; _over(a[0] if a[0] != 0 else Net.my_id, a[1], Color("8dffb0") if good else Color("ff7a7a"))
			if a[0] in [0, Net.my_id]: Sfx.play("chime" if good else "deny", -10.0)
		"say": bark(a[0])
		"page": _paper(a[0], a[1])
		"shut": Sfx.at("heavy", position, 0.0, 1.3); Fx.word(center() + Vector3.UP * 3.2, Loc.t("Filed"), GOLD, true, 1.6)
		"seats": Sfx.at("slot", a[0][0], 0.0, 0.8); for q in a[0]: Combat.I._tele_visual(q, CHAIR_R, a[1], GOLD); _sign(q, Loc.t("Open"), 0.9)
		"sit": var o: Dictionary = others[a[0]]; o.to = a[1]; o.from = a[1] + (a[1] - _gnd(Game.player.global_position)).normalized() * 9.0; o.from = _gnd(o.from); o.t = 0.0; o.stay = a[2]; o.rig.seated = false; o.rig.perch = 0.0; Sfx.at("dash", a[1], -6.0, 1.2)
		"rise":
			for o in others: if o.to.distance_to(a[0]) < 0.5 and o.t < o.stay: o.stay = o.t
			_sign(a[0], Loc.t("Open"), 1.6); Combat.I._tele_visual(a[0], CHAIR_R, 1.5, Color("8dffb0")); Sfx.at("chime", a[0], 2.0, 1.2)
		"throw": flung = a.duplicate(); gone_t = 0.0; whirl = 1.0; Sfx.at("swing", position, 3.0, 0.7)
		"hand": offer_t = a[1]; Combat.I._tele_visual(a[0], 5.0, a[1], GOLD); Fx.word(center() + Vector3.UP * 3.2, Loc.t("Your hand, please"), GOLD, true, 1.6); Sfx.at("bell", position, -4.0)
		"noose": _sign(a[0], Loc.t("Way out"), a[1]); Fx.beam(a[0], a[0] + Vector3.UP * 9.0, GOLD, 0.7, a[1]); Sfx.at("lady_page", a[0], 0.0, 0.7)
		"whisper": Sfx.at("blink", position, 0.0, 0.7); _over(a[0], Loc.t("Behind you"), INK_C)
		"talk":
			offer_t = 0.0; Sfx.at("bell", position, -2.0, 1.3); if not close_by(): return
			Game.toast(Loc.t("She is talking. Do not shoot"), INK_C); Game.ui.talk.hush(); bark("talk")
		"cut": _over(a[0], Loc.t("Rude"), Color("ff7a7a")); if close_by(): Game.ui.talk.hush(); bark("cut")
		"heard": _later(2.6, func(): if close_by() and not safe(): bark("heard"))
		"count": for i in 3: _later(a[0] - 0.75 * (3 - i), func(): Fx.word(center() + Vector3.UP * 3.2, str(3 - i), Color("ff7a7a"), true, 0.7); Sfx.at("ping", position, 0.0, 0.8 + 0.2 * i))
		_: super(k, a)
func _over(id: int, s: String, c: Color) -> void: var p := Game.peer_node(id); if p: Fx.word(p.center() + Vector3.UP * 1.6, s, c, true, 1.6)
func _sign(q: Vector3, s: String, secs: float) -> void:
	## Something written above a place. You can read it through everything, so only if you are part of this.
	if not close_by(): return
	var l := Label3D.new(); l.font = Kit.font("bold"); l.text = s; l.font_size = 88; l.outline_size = 24; l.fixed_size = true; l.pixel_size = 0.0008; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.modulate = Color("fffdf2"); l.top_level = true; l.position = q + Vector3.UP * 2.6; add_child(l); marks_l.append([l, secs])
static var _page: ArrayMesh
static func _sheet_of_paper() -> ArrayMesh:
	if _page: return _page
	var m := Mk.new(); m.box(Vector3.ZERO, Vector3(1.5, 0.04, 2.0), Color("fffdf2")); m.box(Vector3(0, 0.03, -0.7), Vector3(1.0, 0.02, 0.16), INK_C); for i in 3: m.box(Vector3(0, 0.03, -0.3 + i * 0.35), Vector3(1.1, 0.02, 0.07), Color("8a84a0"))
	_page = m.mesh(); return _page
func _paper(q: Vector3, secs: float) -> void:
	var n := MeshInstance3D.new(); n.mesh = _sheet_of_paper(); n.material_override = doll.mat; n.top_level = true; n.position = q + Vector3.UP * 0.2; n.rotation.y = randf() * TAU; add_child(n); marks_l.append([n, secs]); Sfx.at("lady_page", q, -6.0, randf_range(0.9, 1.2))

func _aside(dt: float) -> void:
	var up := position.y - World.I.height(position.x, position.z, position.y); whirl = move_toward(whirl, 0.0, dt * 1.7); offer_t = maxf(offer_t - dt, 0.0); raised = maxf(raised - dt, 0.0)
	doll.rotation.y = TAU * pow(whirl, 2.0)
	if whirl > 0.05: doll.rot("armr", Vector3(1.45, 0, 0.5)); doll.rot("forer", Vector3(0.05, 0, 0))
	elif raised > 0.0: doll.rot("armr", Vector3(2.9, 0, 0.35)); doll.rot("forer", Vector3(0.1, 0, 0))
	elif offer_t > 0.0: doll.rot("arml", Vector3(1.5 + 0.06 * sin(bt * 5.0), 0, 0.1)); doll.rot("forel", Vector3(0.1, 0, 0)); doll.rot("armr", Vector3(-0.35, 0, 0.35))
	elif up > 0.6: doll.rot("armr", Vector3(2.7, 0, 0.2))
	elif doll.arm.r < 0.1 and scythe.visible and spd < 3.0 and doll.act < 0: doll.rot("armr", Vector3(0.75, 0, 0.45)); doll.rot("forer", Vector3(0.7, 0, 0))      # the scythe over her arm, like an umbrella
	for i in range(marks_l.size() - 1, -1, -1):
		marks_l[i][1] -= dt; if marks_l[i][1] <= 0.0 or not is_instance_valid(marks_l[i][0]): if is_instance_valid(marks_l[i][0]): marks_l[i][0].queue_free()
		if not is_instance_valid(marks_l[i][0]) or marks_l[i][1] <= 0.0: marks_l.remove_at(i)
	if fly:
		if not flung.is_empty(): gone_t += dt; var r: float = 1.0 + flung[2] * gone_t + 0.5 * flung[3] * gone_t * gone_t; fly.global_transform = Transform3D(Basis(Vector3.UP, gone_t * 17.0) * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3.ONE * big * 1.3), flung[0] + flung[1] * r); if gone_t > flung[4]: flung.clear()
		fly.visible = not flung.is_empty(); scythe.visible = flung.is_empty() and not (laid > 0.0 and bow_t > laid)
	for o in others: _applicant(o, dt)
func _applicant(o: Dictionary, dt: float) -> void:
	## Somebody in a grey suit who wants that chair more than you do.
	var r: Rig = o.rig; if o.t > o.stay + 0.8: r.visible = false; return
	o.t += dt; var u := clampf(o.t / 0.42, 0.0, 1.0); var off := clampf((o.t - o.stay) / 0.7, 0.0, 1.0); r.visible = true; r.seated = u >= 1.0 and off <= 0.0; o.chair.visible = r.seated
	var d: Vector3 = o.to - o.from; d.y = 0.0; var q: Vector3 = (o.from as Vector3).lerp(o.to, u); if off > 0.0: q = (o.to as Vector3).lerp(o.to + d.normalized() * 11.0, off)
	r.global_position = _gnd(q); r.rotation.y = lerp_angle(r.rotation.y, atan2(-d.x, -d.z) + (PI if r.seated else 0.0), 1.0 - exp(-dt * 12.0)); r.animate(dt, 0.0 if r.seated else 14.0)
