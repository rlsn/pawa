extends Persona
## MIRA AND NOOR, both at once. For the game they are one boss, and Mira is where it stands. Noor is a second body with a number of her own, so that a hit
## says whom it meant, whoever sent it. Each has half of the health. Whoever loses hers sits down and has opinions, and the other takes the place of the
## boss and is not the same any more. In what they do together there is always something of one that gets you past the other.
## The host sends where Noor is ten times a second, together with everything else somebody has to know who comes in the middle of it.

const MIRA := preload("res://actors/cast/mira.gd")
const NOOR := preload("res://actors/cast/noor.gd")
const TALE := preload("res://core/tales/sisters.gd")
const INKS := [{"look": Barrage.PIXEL, "c": 6, "c2": 1}, {"look": Barrage.DART, "c": 9, "c2": 7}]
const WHO := ["mira", "noor"]
const HELD := 0.1              # however hard the last blow for one of them was, this much is left of the other

class Twin extends Enemy:
	var own
	func _process(_dt: float) -> void: pass
	func title() -> String: return own.title()
	func armor_at(_p: Vector3) -> float: return 0.0 if own.safe() or own.bench >= 0 else 1.0
	func struck(_dmg: float, _fl: int) -> void: pass
	func take(dmg: float, el: int, kb: Vector3, from: int) -> void: _same(); super(dmg, el, kb, from)
	func _drain(d: float, by: int, el: int) -> void: _same(); super(d, by, el)
	func _left(h: float) -> float: return own._lose(1 - own.lead, hp - h)
	func _same() -> void: hp = own.hp; maxhp = own.maxhp; credit = own.credit; shares = own.shares; last_hit = own.last_hit

var twin: Twin
var lead := 0                  # who stands where the boss stands
var bench := -1; var bench_at := Vector3.ZERO      # who has had enough, and where she sits
var part := [0.5, 0.5]         # what is left of each, as a share of all of it
var still_t := 1.0; var slide: Array = []      # host, Noor: until she is somewhere else, and on the way there: [from, to, how far, seconds]
var tell_t := 0.0; var twin_was := Vector3.ZERO
var names: Array = []          # [Mira's, Noor's]
var rope_t := 0.0; var safe_n: Array = []      # the rope between them. Noor's circles: [node, seconds left]
var pile := 0

func _init() -> void:
	who = "sisters"; near_r = [8.0, 14.0]
	cards = {"duo_flood": "Room for Two", "duo_cut": "Talking Over You", "duo_between": "Stay Out of It", "duo_statues": "Musical Statues", "duo_rope": "Skipping Rope", "duo_inbox": "4,112 Unread",
		"solo_mira_fine": "I'm Fine!", "solo_mira_stay": "Nobody Leaves", "solo_mira_loud": "Louder", "solo_noor_enough": "Enough", "solo_noor_back": "Too Quiet", "solo_noor_new": "Message 4,113", "duo_last": "The Last Word", "solo_mira_look": "Look at Me!", "solo_mira_calls": "Four Calls at Once", "solo_mira_spin": "Dance With Me", "solo_noor_slow": "Slower", "solo_noor_door": "Close the Door", "solo_noor_wall": "Do Not Disturb"}
func acts() -> Array: return ACTS[type][0].duplicate() if bench < 0 else ACTS[type][1].filter(func(a): return a.begins_with("solo_" + WHO[lead]))
func _wave(_k: int, _done := 0.0) -> void: pass      # nobody comes. This is between the two of them

# ------------------------------------------------------------------ two bodies
func _dress() -> void:
	var m: Dictionary = Story.WHO.mira; var n: Dictionary = Story.WHO.noor; doll.queue_free(); doll = Guise.of("mira"); doll.scale = Vector3.ONE * big; rig.add_child(doll); _give(doll, MIRA.horn())
	twin = Twin.new(); twin.own = self; twin.rig = Guise.of("noor"); twin.rig.scale = Vector3.ONE * big; twin.add_child(twin.rig); _give(twin.rig, NOOR.staff()); names = [_name(doll, m), _name(twin.rig, n)]
func _give(r: Rig, m: Mk) -> void: var n := MeshInstance3D.new(); n.mesh = m.mesh(); n.material_override = r.mat; n.position = Vector3(0, -0.34, 0); n.rotation.x = -PI * 0.5; r.parts.forer.add_child(n)
func _name(r: Rig, w: Dictionary) -> Label3D: var l := Label3D.new(); l.font = Kit.font("bold"); l.font_size = 60; l.outline_size = 16; l.pixel_size = 0.0042; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.position.y = 2.85; l.modulate = (w.c as Color).lightened(0.3); r.add_child(l); return l
func setup(id: int, t: String, p: Vector3, lv: float, el: int, dk: Array) -> void:
	super(id, t, p, lv, el, dk); twin.eid = 60001 + id % 5000; twin.type = t; twin.def = def; twin.boss = true; twin.level = lv; twin.tough = tough; twin.dm = dm; twin.rad = rad; twin.half = half; twin.maxhp = maxhp; twin.hp = hp
	add_child(twin); twin.top_level = true; var q := _gnd(p + Vector3(5.0, 0, 0)); twin.global_position = q; twin.net_pos = q; twin.last_pos = q; twin_was = q; twin._hitbox(rad, half); Enemies.I.list.append(twin); Enemies.I.by_id[twin.eid] = twin
func _exit_tree() -> void:
	super(); for q in safe_n: if is_instance_valid(q[0]): q[0].queue_free()
	safe_n.clear(); if twin == null or Enemies.I == null: return
	Enemies.I.list.erase(twin); if Enemies.I.by_id.get(twin.eid) == twin: Enemies.I.by_id.erase(twin.eid)
	if is_instance_valid(Combat.I): Combat.I.strangers()

func _left(h: float) -> float: return _lose(lead, hp - h) if not shown_only else h
func _lose(i: int, d: float) -> float:
	## The host: one of them was hit.
	if safe() or i == bench or d <= 0.0 or ploy.on: return hp
	d = hp - ploy.stop(hp - d); if d <= 0.0: return hp
	var o := 1 - i; var f := d / maxhp; var over := f - float(part[i]); part[i] = maxf(part[i] - f, 0.0); hp = (part[0] + part[1]) * maxhp
	if part[i] > 0.0: return hp
	if part[o] <= 0.001: hp = maxhp * 0.0005; _farewell(); return hp
	if over > 0.0: part[o] = maxf(part[o] - over, minf(part[o], HELD))
	hp = (part[0] + part[1]) * maxhp; var q := arena; for k in 8: q = _gnd(arena + _way() * 21.0); if not World.I.blocked(q.x, q.z, q.y) and not World.I.sea(q.x, q.z, arena.y): break
	_stop(); slide.clear(); _act("hush"); _act("sat", [i, _here(q), part[o]]); act_cd = 2.8; still_t = 1.0; return hp

func _sat(i: int, at: Vector3) -> void:
	## Everybody: she sits down over there, and the other is the boss now.
	if bench >= 0: return
	if i == lead: _swap()
	bench = i; bench_at = at; phase = 2; part[i] = 0.0; twin.body.collision_layer = 0; Enemies.I.list.erase(twin); Combat.I.strangers()
func _swap() -> void:
	Feel.straighten(self); Feel.straighten(twin); lead = 1 - lead; var p := position; var y := yaw; var r := doll
	position = twin.global_position; yaw = twin.yaw; twin.global_position = p; twin.yaw = y; for e in [self, twin]: e.net_pos = e.global_position; e.last_pos = e.net_pos; e.net_yaw = e.yaw; e.size0 = Vector3.ZERO; e.off = Vector3.ZERO; e.smooth = Smooth.new()
	twin_was = p; vel = Vector3.ZERO; doll = twin.rig; r.reparent(twin, false); doll.reparent(rig, false); twin.rig = r; r.position = Vector3.ZERO; doll.position = Vector3.ZERO; doll.rotation = Vector3.ZERO; doll.scale = Vector3.ONE * big; r.scale = doll.scale
	for n in ["burn", "tox", "wet", "oil", "frz", "bleed_t"]: set(n, 0.0)

func host_tick(dt: float) -> void:
	super(dt); if dead or not is_instance_valid(twin): return
	twin._same(); if safe() or bench >= 0: for n in ["burn", "tox", "wet", "oil"]: twin.set(n, 0.0)
	elif intro <= 0.0:
		for n in ["burn", "tox", "wet", "oil", "bleed_t"]: twin.set(n, maxf(twin.get(n) - dt, 0.0))
		twin._soak(Weather.I.at(twin.global_position), dt); twin._smoulder(dt); if not safe() and bench < 0: twin._bleed(dt)
		if is_instance_valid(target) and bench < 0: twin.global_position = _still(twin.global_position, dt); var o := target.global_position - twin.global_position; twin.yaw = lerp_angle(twin.yaw, atan2(-o.x, -o.z), 1.0 - exp(-dt * 4.0))
	twin.st = (1 if twin.burn > 0 else 0) | (8 if twin.tox > 0 else 0) | (16 if twin.wet > 0 else 0) | (32 if twin.oil > 0 else 0); twin.hpf = hpf
	tell_t -= dt; if tell_t <= 0.0: tell_t = 0.1; if Net.online: Net.send_all("bact", [eid, "tw", [twin.global_position, twin.yaw, twin.st, part[0], part[1], bench, bench_at, lead]])
func take_over() -> void: super(); slide.clear(); still_t = 1.0; hp = (part[0] + part[1]) * maxhp

# ------------------------------------------------------------------ how they move: one never stops, the other never seems to begin
func _move(dt: float) -> void:
	if lead == 0 or not leap.is_empty(): super(dt); return
	var o := target.global_position - position; yaw = lerp_angle(yaw, atan2(-o.x, -o.z), 1.0 - exp(-dt * 5.0)); kbv = Vector3.ZERO; vel = Vector3.ZERO; position = _still(position, dt)
func _still(p: Vector3, dt: float) -> Vector3:
	if not slide.is_empty():
		slide[2] = minf(slide[2] + dt / slide[3], 1.0); var u: float = slide[2]; var q: Vector3 = (slide[0] as Vector3).lerp(slide[1], u); if u >= 1.0: slide.clear()
		return _gnd(q)
	still_t -= dt; if still_t > 0.0: return _gnd(p)
	still_t = randf_range(1.4, 2.6) * (0.6 if bench >= 0 else 1.0); var c := target.global_position; var a := randf() * TAU if lead == 1 else atan2(c.x - position.x, c.z - position.z) + randf_range(-0.8, 0.8); _to_n(c + _dir(a) * randf_range(9.0, 13.0)); return _gnd(p)
func _here(q: Vector3) -> Vector3: return _gnd(_fit(q, 5.0))      # where one of them can stand
func _to_n(q: Vector3, secs := 0.4, stay := 0.0) -> void:
	if bench == 1: return
	var from := _noor(); q = _here(q); slide = [from, q, 0.0, secs]; still_t = maxf(still_t, stay); if secs < 0.8: _act("glide", [from, q])
func _to_m(q: Vector3, secs := 0.5, high := 3.0, stay := 0.0) -> void: if bench != 0: _leap(_here(q), secs, high); turn_t = secs + stay
func _mira() -> Vector3: return position if lead == 0 else twin.global_position
func _noor() -> Vector3: return position if lead == 1 else twin.global_position
func _hip(p: Vector3) -> Vector3: return _gnd(p) + Vector3.UP * 1.1
func _by(i: int, d: Dictionary) -> void: _v(INKS[i].merged(d, true))
func _round(i: int, n: int, s: float, a: float, o := {}) -> void: _by(i, {"f": "ring", "at": _hip([_mira(), _noor()][i]), "u": _dir(a), "n": _many(n), "s": s * _pace(), "r0": 1.2, "life": minf(56.0 / s, 6.5)}.merged(o, true))

# ------------------------------------------------------------------ what they do together
func _a_duo_flood() -> float:       # Mira fills the whole place. Noor keeps two small ones free of it
	_named("duo_flood"); var gap := 2.35; var a0 := randf() * TAU; var m := 2 + mini(_alive().size() - 1, 2)
	for w in 3: _then(0.2 + gap * w, func():
		var c: Vector3 = target.global_position; var l := range(m).map(func(k): return _gnd(c + _dir(a0 + w * 1.9 + k * TAU / m) * randf_range(6.2, 8.2))); _act("quiet", [l, 4.6, 3.9])
		for k in 8: sched(1.1 + 0.2 * k, func():
			var p := []; for i in _many(36): var q := c + _way() * sqrt(randf()) * 21.0; if l.all(func(s): return Vector2(s.x - q.x, s.z - q.z).length() > 5.2): p.append(Vector3(q.x, _gnd(q).y + 13.0, q.z))
			for t in _alive(): for i in _many(2): var q: Vector3 = t.global_position + _way() * sqrt(randf()) * 2.4; if l.all(func(s): return Vector2(s.x - q.x, s.z - q.z).length() > 4.8): p.append(Vector3(q.x, _gnd(q).y + 13.0, q.z))      # some of it is meant for you
			_let_go(p, func(_x, _k): return Vector3.DOWN, 12.0, INKS[0].merged({"life": 1.3}))))
	_beat(1.2, gap * 3.0, func(i): _round(1, 9, 7.5, i * 0.5), 1.4); return gap * 3.0 + 1.0
func _a_duo_cut() -> float:         # Mira talks like a wall. Noor cuts one line through it: get out of its way, and then get into it
	_named("duo_cut"); var gap := lerpf(2.6, 2.2, rush)
	for w in 3: _then(0.2 + gap * w, func():
		var c: Vector3 = target.global_position; var u := _flat(_mira()).rotated(Vector3.UP, randf_range(-0.6, 0.6)); var s := u.cross(Vector3.UP); var o := _side() * randf_range(2.5, 6.0); var wide := 2.5 if heat > 0.4 else 3.4
		_to_n(c + s * o - u * 17.0, 0.35, 1.6); _line(_gnd(c + s * o - u * 27.0), u, 54.0, wide * 0.9, 1.0, 24.0); var shut := range(23).filter(func(i): return absf((i - 11) * 1.8 - o) < wide)
		for r in 2: sched(0.4 + 0.35 * r, func(): _sheet(u, 23, 1.8, 11.0, shut, INKS[0].merged({"to": c}))))
	_beat(1.25, gap * 3.0, func(i): _round(0, 14, 7.5, i * 0.4), 0.9); return gap * 3.0 + 0.9
func _a_duo_between() -> float:     # they have it out, right through you
	_named("duo_between"); var gap := lerpf(2.5, 2.15, rush)
	for w in 3: _then(0.1 + gap * w, func():
		var c: Vector3 = target.global_position; var d := _way(); var a := _here(c + d * 11.5); var b := _here(c - d * 11.5); _to_m(a, 0.5, 3.0, gap); _to_n(b, 0.4, gap); var e := (b - a).normalized(); var s := e.cross(Vector3.UP); var far := a.distance_to(b); _line(a, e, far, 3.2, 1.0, 0.0)
		for k in 5: sched(1.0 + 0.2 * k, func(): for i in 2: var from := _hip([a, b][i]); var l := range(2 + k % 2).map(func(j): return from + s * (j * 2.0 - 1.0 - k % 2)); _let_go(l, func(_x, _k): return e * (1.0 - 2.0 * i), 15.0, INKS[i].merged({"life": far / 15.0, "size": 0.7})))
		sched(1.5, func(): for i in 2: _round(i, 22, 8.0, w * 0.5)))
	return gap * 3.0 + 0.5
func _a_duo_statues() -> float:     # Mira's music, and Noor's idea of it. When it stops, so do you
	_named("duo_statues"); winding = false; var gap := 3.0; var way := _side()
	for w in 2: _then(0.2 + gap * w, func():
		_act("music", [true]); for p in _alive(): _tele(_gnd(p.global_position), 2.8, 1.3, 16.0)      # who does not dance gets their toes stepped on
		var stop := 1.5; for k in 10: sched(0.13 * k, func(): var left := stop - 0.13 * k; _by(0, {"f": "ring", "at": _hip(_mira()), "u": _dir(way * k * 0.26), "n": 2 + _many(4), "s": 13.0, "a": -13.0 / left * 0.96, "r0": 1.2, "life": left + 1.3}))
		sched(stop, func(): _act("music", [false]))
		var fined := {}; for k in 9: sched(stop + 0.9 + 0.07 * k, func():
			for p in _alive(): if not fined.has(p.pid) and Vector2(p.velocity.x, p.velocity.z).length() > 3.5: fined[p.pid] = true; _act("caught", [p.global_position]); Net.send_to(p.pid, "bump", [18.0 * dm, Vector3.UP * 9.0, eid]))
		sched(stop + 1.6, func(): _act("snap"); for i in 2: _round(i, 24, 9.0, w * 0.6 + i * 0.13)))
	return gap * 2.0 + 0.9
func _a_duo_rope() -> float:        # the oldest game they have. It needs three
	_named("duo_rope"); var c: Vector3 = target.global_position; var u := _flat(position); var s := u.cross(Vector3.UP); var T := lerpf(2.2, 1.7, rush); _to_m(c - u * 15.0 + s * 12.0, 0.6); _to_n(c - u * 15.0 - s * 12.0, 0.6, 9.0)
	for i in 4: _then(0.9 + (T + 0.25) * i, func():
		var d := u * (1.0 if i % 2 == 0 else -1.0); var from := c - d * 15.0; var to := c + d * 15.0; _to_m(to + s * 12.0, T, 0.5); _to_n(to - s * 12.0, T, 1.0); _act("rope", [T])
		_by(1 if i % 2 else 0, {"f": "wall", "at": Vector3(c.x, _gnd(c).y + 0.42, c.z) - d * 15.0, "u": d, "n": 25, "step": 0.95, "s": 30.0 / T, "life": T, "look": Barrage.PEARL, "size": 0.5, "dmg": 11.0}))
	return 1.2 + (T + 0.25) * 4.0
func _a_duo_inbox() -> float:       # Mira sends, Noor does not open. Be somewhere else when it is full
	_named("duo_inbox"); pile = 0; var T := 4.6; var c: Vector3 = target.global_position; var side := _flat(position).cross(Vector3.UP) * _side(); var from0 := bt; _to_n(c + side * 10.0, 0.4, 7.0); _to_m(c - side * 10.0, 0.5)
	for k in 9: _then(0.6 + 0.38 * k, func():
		var a := _mira(); var b := _noor(); var d := b - a; d.y = 0.0; var t := maxf(d.length() / 14.0, 0.1); var s := d.normalized().cross(Vector3.UP); _let_go(range(5 - k % 2).map(func(j): return _hip(a) + s * (j - 2.0 + 0.5 * (k % 2)) * 1.3), func(_x, _k): return d, 14.0, INKS[0].merged({"look": Barrage.PAGE, "life": t}, true))
		sched(t, func(): pile += 1; var left := T - (bt - from0); if left > 0.1: _by(0, {"f": "ring", "at": _hip(b), "u": _dir(pile * 0.7), "n": 5 + pile, "s": 0.02, "r0": 1.8 + 0.5 * pile, "life": left, "look": Barrage.PAGE})))
	_then(T - 1.2, func(): _tele(_gnd(_noor()), 8.0, 1.2, 24.0))
	_then(T, func():
		var b := _noor(); _act("snap"); _ring(_gnd(b), 46.0, 17.0, 15.0); var a := randf() * TAU
		for j in 4: _by(j % 2, {"f": "ring", "at": _hip(b), "u": _dir(a + j * 0.45), "arc": TAU * 0.78, "n": _many(26 + 4 * j), "s": (6.0 + 1.3 * j) * _pace(), "r0": 2.0 + j, "life": 5.0}))
	return T + 1.8

# ------------------------------------------------------------------ what is left of it
func _a_solo_mira_fine() -> float:      # she is not, and she cannot keep still
	_named("solo_mira_fine"); var gap := lerpf(1.25, 1.08, rush)
	for i in 6: _then(0.2 + gap * i, func(): var q := _here(_place(i, 3.0, 7.0)); _leap(q, 0.95, 6.0); _tele(q, 4.0, 0.95, 20.0); sched(0.95, func(): _act("pop", [q]); _by(0, {"f": "ring", "at": _hip(q), "u": _dir(i * 0.8), "n": _many(24), "s": 8.0 * _pace(), "r0": 1.2, "life": 5.0})))
	_beat(0.7, gap * 6.0, func(_i): _shower(9, 16.0, 7.0, Vector3.DOWN, INKS[0]), 0.8); return gap * 6.0 + 0.8
func _a_solo_mira_stay() -> float:      # there is one door, and it does not stay where it is. They close all the way, so go and look for it
	_named("solo_mira_stay"); var way := _side(); var a := randf() * TAU; var v := 7.5 * _pace(); _beat(0.95, SPELL, func(i): _ring_in(30, 7.5, a + way * i * 0.4, INKS[0].merged({"life": 24.0 / v + 0.12}))); _beat(1.5, SPELL, func(i): _volley(5 + i % 2, 0.8, 11.0, INKS[0]), 1.0); return SPELL + 0.6
func _a_solo_mira_loud() -> float:      # so that she can hear it over there. Jump
	_named("solo_mira_loud"); var t := 0.5
	for i in 4: _then(t, func(): turn_t = 0.6; goal = Vector3(position.x, 0, position.z); _act("boom"); _ring(_gnd(position), 50.0, 17.0, 15.0); _round(0, 10 + 2 * i, 7.0, i * 0.3, {"star": 5.0, "amp": 0.3})); t += lerpf(1.85, 1.65, rush) - 0.12 * i
	return t + 0.8
func _a_solo_noor_enough() -> float:        # all the lines she did not say
	_named("solo_noor_enough"); var gap := lerpf(1.7, 1.4, rush)
	for w in 4: _then(0.2 + gap * w, func():
		var c: Vector3 = target.global_position + Vector3(target.velocity.x, 0, target.velocity.z).limit_length(12.0) * 0.5; var a := randf() * TAU
		for k in 3: sched(0.12 * k, func(): var d := _dir(a + k * PI / 3.0); _line(_gnd(c - d * 21.0 + d.cross(Vector3.UP) * (k - 1) * 2.8), d, 42.0, 1.4, 1.0, 20.0))
		sched(1.3, func(): _act("snap"); _by(1, {"f": "ring", "at": _hip(c), "u": _dir(a), "n": _many(18), "s": 8.0 * _pace(), "r0": 1.0, "life": 4.5})))
	return gap * 4.0 + 1.0
func _a_solo_noor_back() -> float:      # everything that is still lying around goes back to whoever threw it
	_named("solo_noor_back"); var home_at := bench_at if bench == 0 else arena + _way() * 18.0
	_beat(0.75, SPELL - 0.8, func(_i):
		var al := _alive(); var l := []; for k in _many(34): var q := _gnd(target.global_position + _way() * sqrt(randf()) * 21.0); if al.all(func(p): return Vector2(p.global_position.x - q.x, p.global_position.z - q.z).length() > 3.6): l.append(q + Vector3.UP * 1.1)
		_let_go(l, func(_x, _k): return Vector3.UP, 0.02, INKS[0].merged({"life": 0.95})); sched(0.95, func(): _let_go(l, func(x, _k): return (home_at - x) * Vector3(1, 0, 1) + Vector3(0.01, 0, 0), 10.0 * _pace(), INKS[0].merged({"life": 2.6}))), 0.3)
	_beat(1.3, SPELL, func(i): _volley(3 + i % 2, 0.4, 12.0, INKS[1]), 1.0); return SPELL + 0.6
func _a_solo_noor_new() -> float:       # she writes one herself, line after line, from one side of the page to the other. Read along
	_named("solo_noor_new"); var c: Vector3 = target.global_position; var way := _side(); var u := _flat(position).cross(Vector3.UP) * way; var w := 2 if heat > 0.4 else 3
	_beat(0.72, SPELL, func(i): var g := 9 + roundi(4.4 * sin(way * i * 0.6 + 1.0)); _sheet(u, 21, 1.8, 9.5, range(g, g + w), INKS[1].merged({"to": c, "look": Barrage.PAGE}, true))); _beat(1.4, SPELL, func(i): _round(1, 12, 7.0, i * 0.4), 1.2); return SPELL + 1.6
func _a_solo_mira_look() -> float:      # she turns round and round, and if nobody looks she turns the other way
	_named("solo_mira_look"); var way := _side(); var a := [randf() * TAU]; var arms := 5
	_beat(0.14, SPELL, func(i): a[0] += way * 0.085 * (1.0 if int(i * 0.14 * _slack() / 2.1) % 2 == 0 else -1.0); _by(0, {"f": "ring", "at": _hip(_mira()), "u": _dir(a[0]), "n": arms, "s": 9.0 * _pace(), "r0": 1.2, "life": 5.0}), 0.5)
	_beat(1.1, SPELL, func(i): var q := _here(_place(i, 2.0, 5.0)); _tele(q, 3.8, 1.05, 19.0); sched(1.05, func(): _act("pop", [q])), 0.9); return SPELL + 1.0
func _a_solo_mira_calls() -> float:     # all of them want her at the same time, and she puts all of them through to you
	_named("solo_mira_calls"); var c: Vector3 = target.global_position; var a := randf() * TAU; var gap := 0.36 * _slack(); var n := int(5.4 / gap)
	for i in n: _then(0.4 + gap * i, func(): var q := _hip(c + _dir(a + (i * 3 % 4) * PI * 0.5 + i * 0.05) * 16.0); var d: Vector3 = target.global_position - q; d.y = 0.0; _act("ring", [q]); _by(0, {"f": "ring", "at": q, "u": d, "n": maxi(_many(8), 3), "arc": 1.0, "s": 9.5 * _pace(), "r0": 0.5, "life": 4.0}))
	_beat(1.6, 5.2, func(_i): _tele(_place(0, 0.0, 0.0), 4.2, 1.1, 20.0), 1.0); return 1.0 + gap * n
func _a_solo_mira_spin() -> float:      # a star around you, one corner after the other. You have not been asked
	_named("solo_mira_spin"); var gap := lerpf(0.78, 0.64, rush)
	for w in 2: _then(0.1 + (gap * 5.0 + 0.7) * w, func():
		var c: Vector3 = target.global_position; var a := randf() * TAU; var l := range(6).map(func(k): return _here(c + _dir(a + k * TAU * 0.4) * 11.0)); _leap(l[0], 0.45, 3.0)
		for k in 5: var p: Vector3 = l[k]; var q: Vector3 = l[k + 1]; sched(0.1 + gap * k * 0.6, func(): _stroke(p, q, 2.2, 1.0, 20.0)); sched(1.0 + gap * k, func(): _leap(q, gap * 0.85, 2.5); _by(0, {"f": "ring", "at": _hip(p), "u": _dir(k * 0.7), "n": _many(15), "s": 7.5 * _pace(), "r0": 1.0, "life": 4.2}))
		sched(0.6 + gap * 4.0, func(): _tele(_gnd(c), 4.6, 1.0, 22.0)))
	return (gap * 5.0 + 0.7) * 2.0 + 1.2
func _a_solo_noor_slow() -> float:      # they leave quickly and never quite arrive. It gets full in here
	_named("solo_noor_slow"); _beat(0.7, 5.2, func(i): _by(1, {"f": "ring", "at": _hip(_noor()), "u": _dir(i * 0.23), "n": _many(26), "s": 19.0 - 2.5 * (i % 3), "a": -7.4 + 1.0 * (i % 3), "r0": 1.0, "life": 2.5}); sched(2.4, func(): _act("snap")), 0.3)
	_beat(1.15, 5.8, func(i): var d := _dir(i * 1.3); _line(_gnd(target.global_position - d * 20.0), d, 40.0, 1.5, 1.05, 20.0), 0.9); _beat(1.3, 5.6, func(i): _volley(5 + i % 2, 0.7, 12.0, INKS[1]), 1.2); return SPELL + 0.8
func _a_solo_noor_door() -> float:      # one side of the room after the other. She leaves it open a little, because somebody might still come
	_named("solo_noor_door"); var u := _way(); var gap := lerpf(1.3, 1.08, rush)
	for w in 5: _then(0.2 + gap * w, func(): var g := randi_range(6, 11); _sheet(u.rotated(Vector3.UP, PI * 0.5 * w), 19, 1.8, 11.0, [g, g + 1] + ([g + 2] if heat < 0.5 else []), INKS[1]))
	_beat(1.45, gap * 5.0, func(i): _tele(_place(i, 2.0, 4.0), 3.6, 1.05, 19.0), 1.1); return gap * 5.0 + 2.0
func _a_solo_noor_wall() -> float:      # a ring around her, a ring around that, and nobody gets in. Or out
	_named("solo_noor_wall"); _to_n(target.global_position + _way() * 9.0, 0.4, 6.0); if lead == 1: slide = [position, _here(target.global_position + _way() * 9.0), 0.0, 0.4]; still_t = 6.0
	for w in 3: _then(0.7 + 1.9 * w, func():
		var c := _gnd(_noor()); var near: bool = w % 2 == 0; if near: _tele(c, 9.5, 1.2, 24.0)
		for k in 12: _tele(_gnd(c + _dir(k * TAU / 12.0) * (20.0 if near else 14.5)), 4.6, 1.2, 22.0)
		sched(1.2, func(): _act("snap"); _round(1, 28, 8.5, w * 0.4)))
	_beat(0.62, 5.8, func(i): _round(1, 14, 7.0, i * 0.35), 1.0); return 6.9
func _last() -> float:         # whoever is left has it
	_named("duo_last"); var way := _side(); var i0 := lead; _beat(1.05, 6.6, func(i): _ring_in(26, 8.0, way * i * 0.75, INKS[1 - i0])); _beat(0.2, 6.6, func(i): _round(i0, 6, 9.5, -way * i * 0.16))
	for i in 4: _then(1.2 + 1.5 * i, func(): var d := _dir(i * 1.2); for k in 2: _line(_gnd(target.global_position - d.rotated(Vector3.UP, k * PI * 0.5) * 21.0), d.rotated(Vector3.UP, k * PI * 0.5), 42.0, 1.4, 1.0, 20.0))
	return 7.4

func on_act(k: String, a: Array) -> void:
	if k in ["phase", "sat", "bow", "mode"] and _rig(0).act == 2: _rig(0).act = -1      # whatever ends the music early ends her dance
	match k:
		"tw":
			if Net.is_host: return
			if a[5] >= 0 and bench < 0: _sat(a[5], a[6])      # came in the middle of it, or missed something
			part = [a[3], a[4]]; twin.net_pos = a[0]; twin.net_yaw = a[1]; twin.st = a[2]; twin.hpf = hpf; if twin.global_position.distance_to(a[0]) > 20.0: twin.global_position = a[0]
		"sat":
			part[1 - a[0]] = a[2]; _sat(a[0], a[1]); Fx.shell(twin.global_position + Vector3.UP * 2.0, 14.0, Story.WHO[WHO[a[0]]].c, 0.8, true); Sfx.play("lady_wipe", -8.0); _tidy(); Game.later(0.4, func(): if is_instance_valid(self): Game.ui.talk.hush(); _both("sat_" + WHO[a[0]]))
			Game.later(3.2, func(): if is_instance_valid(self) and is_inside_tree(): Game.ui.talk.sign(Loc.t(Story.WHO[WHO[lead]].n), Loc.t(["She is fine. She says so", "She has stopped being patient"][lead]), Story.WHO[WHO[lead]].c))
		"wave": wave = WAVES
		"glide": Fx.beam(a[0] + Vector3.UP * 2.0, a[1] + Vector3.UP * 2.0, Color("dff2ff"), 0.5, 0.35); Fx.shell(a[1] + Vector3.UP * 0.3, 3.0, Story.WHO.noor.c, 0.5, true)
		"snap": Fx.shell(_noor() + Vector3.UP * 2.4, 5.0, Color("dff2ff"), 0.4, true); Sfx.at("lady_bell", _noor(), -4.0, 1.7); _rig(1).arm.r = 1.0
		"pop": _pop(a[0] + Vector3.UP * 1.5, 22, 11.0); Sfx.at("burst", a[0], 0.0, 1.1); Fx.I.add_shake(0.25)
		"boom": _pop(_mira() + Vector3.UP * 4.0, 14, 9.0); Fx.I.add_shake(0.3); _rig(0).act = 6; _rig(0).act_t = 0.0
		"quiet": Sfx.at("chime", a[0][0], -2.0, 0.8); _rig(1).arm.r = 1.0; for q in a[0]: safe_n.append([Combat.I._tele_node(q, a[1], Color("ffd23f")), a[2]]); Fx.beam(q, q + Vector3.UP * 14.0, Color("ffd23f"), 0.5, 1.4)
		"music":
			if close_by(): Game.ui.talk.card(Loc.t("Dance!") if a[0] else Loc.t("Freeze!"))
			_rig(0).act = 2 if a[0] else -1; _rig(0).act_t = 0.0
			if a[0]: Sfx.at("chime", _mira(), 0.0, 1.3)
			elif close_by(): Sfx.play("lady_bell", -2.0, 0.6)
			if not a[0]: Fx.shell(_noor() + Vector3.UP * 2.0, 45.0, Color("dff2ff"), 0.7); _rig(1).arm.r = 1.0
		"ring": Fx.beam(a[0], a[0] + Vector3.UP * 2.6, Color("ff9ad8"), 0.4, 0.4); Sfx.at("chime", a[0], -8.0, 1.5)
		"caught": Fx.beam(a[0] + Vector3.UP * 12.0, a[0], Color("dff2ff"), 0.9, 0.3); Fx.shell(a[0], 3.0, Color("ff5070"), 0.3, true); Sfx.at("thwack", a[0], 0.0)
		"rope": rope_t = a[0]; Sfx.at("swing", position, 0.0, 0.7)
		_: super(k, a)
func _tidy() -> void:
	rope_t = 0.0; for q in safe_n: if is_instance_valid(q[0]): q[0].queue_free()
	safe_n.clear()
func _go() -> void: _tidy(); _pop(center() + Vector3.UP * 2.0, 20, 8.0)
func _come() -> void:
	Sfx.at("chime", position, 2.0); if Net.is_host: Story.leave("mira"); Story.leave("noor")
func _pop(q: Vector3, n: int, sp: float) -> void: for i in Fx.many(n): Fx.p(q, (Fx.rv() + Vector3.UP * 0.9) * sp * randf_range(0.4, 1.0), Barrage.TINT[[6, 1, 5, 8, 14][i % 5]], randf_range(1.4, 2.6), 0.22, 0.16, 5.0, 2.2, 0.0, 0.0, 1.0, randf_range(-9, 9))

# ------------------------------------------------------------------ what they say
func _both(k: String) -> bool:
	## Short, and mostly about each other.
	if Story.home("sisters") and TALE.TWO.has("h_" + k): k = "h_" + k
	var l: Array = TALE.TWO.get(k, []); if l.is_empty() or Game.ui.talk.busy(): return false
	Game.ui.talk.scene(l.pick_random(), false); Story.quiet = 0.0; return true
func bark(k: String) -> void:
	if not k in SAID: return
	if bench < 0 and _both(k): return
	Story.bark(WHO[lead] if bench >= 0 else WHO[randi() % 2], k)
func bars() -> Array: return [1.0]
func pair() -> Array: return range(2).map(func(i): return [Loc.t(Story.WHO[WHO[i]].n), clampf(part[i] * 2.0, 0.0, 1.0), Story.WHO[WHO[i]].c])      # a bar for each of them, see Hud

# ------------------------------------------------------------------ what everybody sees
func _rig(i: int) -> Rig: return doll if i == lead else twin.rig
func _ends() -> bool: return Story.page.get("said", {}).get("sisters.bow", "") == TALE.END
func _aside(dt: float) -> void:
	if not is_instance_valid(twin): return
	Feel.straighten(twin); var r := twin.rig; twin.flash = move_toward(twin.flash, 0.0, dt * 9.0); var down := bench >= 0; var sits := false
	if bow_t >= 0.0: var q := _gnd(position + Basis(Vector3.UP, yaw) * Vector3(2.9, 0, 0)); twin.global_position = twin.global_position.move_toward(q, 12.0 * dt); twin.yaw = lerp_angle(twin.yaw, yaw + (PI * 0.5 if q.distance_to(twin.global_position) < 0.5 else 0.0), 1.0 - exp(-dt * 6.0)); rig.rotation.y = lerp_angle(rig.rotation.y, yaw - PI * 0.5, smoothstep(0.6, 1.4, bow_t))
	elif down:
		var o := bench_at - twin.global_position; o.y = 0.0; sits = o.length() < 0.3; if not sits: twin.global_position = _gnd(twin.global_position + o.limit_length(12.0 * dt)); twin.yaw = lerp_angle(twin.yaw, atan2(-o.x, -o.z), 1.0 - exp(-dt * 8.0))
		else: o = position - twin.global_position; twin.yaw = lerp_angle(twin.yaw, atan2(-o.x, -o.z), 1.0 - exp(-dt * 4.0))
	elif not Net.is_host: twin.global_position = twin.global_position.lerp(twin.net_pos, 1.0 - exp(-dt * 11.0)); twin.yaw = lerp_angle(twin.yaw, twin.net_yaw, 1.0 - exp(-dt * 12.0))
	var walks := Vector2(twin.global_position.x - twin_was.x, twin.global_position.z - twin_was.z).length() / maxf(dt, 0.001); twin_was = twin.global_position; twin.spd = lerpf(twin.spd, walks, 1.0 - exp(-dt * 8.0))
	r.position = (twin.smooth.at(twin.global_position) - twin.global_position) if Net.is_host and not down else Vector3.ZERO; r.rotation.y = twin.yaw; r.seated = sits; r.visible = true; r.animate(dt, twin.spd if down or bow_t >= 0.0 else 0.0, true, 0.0, 0.0); Feel.bend(twin, dt)
	r.fx(twin.flash * 0.3, Color(0.4, 1.0, 0.6, 0.5) if safe() else Color(Story.WHO[WHO[1 - lead]].c, 0.0 if down else 0.3), Color(0.72, 0.72, 0.8) if down and bow_t < 0.0 else Color.WHITE)
	for i in 2: names[i].text = "%s  %d%%" % [Loc.t(Story.WHO[WHO[i]].n), ceili(part[i] * 200.0)] if bow_t < 0.0 and i != bench else Loc.t(Story.WHO[WHO[i]].n)
	if bow_t >= 0.0 and _ends(): doll.act = -1; r.act = -1
	elif bow_t > bow_len - 1.8 and r.act < 0 and bow_t >= 0.0: r.act = 7; r.act_t = 0.0
	if lead == 1 and bench == 0 and bow_t < 0.0 and World.I.cam_pos.distance_to(position) < 80.0: Sfx.duck = maxf(Sfx.duck, 1.7)      # the party is over. Sfx lets go of it by itself
	rope_t -= dt; if rope_t > 0.0: Fx.beam(_gnd(_mira()) + Vector3.UP * 0.5, _gnd(_noor()) + Vector3.UP * 0.5, Color("ff6fc8", 0.7), 0.16, 0.05)
	for q in safe_n: q[1] -= dt; if q[1] <= 0.0 and is_instance_valid(q[0]): q[0].queue_free()
	safe_n = safe_n.filter(func(q): return q[1] > 0.0)
