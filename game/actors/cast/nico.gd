extends Persona
## NICO, once you have caught him. He hits and runs, and is never where you look. What he throws are parcels, and they have usually been delivered before
## you see them. He has two minutes for you, and that is more than anybody else gets. His story is in core/tales/nico.gd.

const PAD := 3.4               # where you sign
const COAT := "res://actors/guise/nico.gd"      # what he wears, and how a parcel of his looks
const TEAL := "3fe0c0"; const GOLD := "ffd23f"; const RED := "ff5a4a"      # the tape on a parcel
static var shapes := {}        # what he brings along, built once

var pad := []                  # [place, seconds left] of the parcel that has to be signed for
var pad_node: MeshInstance3D; var dust := 0.0
var crate: MeshInstance3D      # the one that does not fit through any door
var ticking := []                 # [who has to hold it, seconds left, the parcel over their head]

func _init() -> void:
	who = "nico"; split = 1.0; flees = true; fast = 23.0; near_r = [9.0, 15.0]
	cards = {"drive": "Drive-By Delivery", "behind": "Behind You", "sign": "Sign Here", "fragile": "This Side Up", "rounds": "The Scenic Route", "shortcut": "Short Cut", "early": "Arrived Yesterday", "map": "Six Stops", "door": "Ding Dong", "hold": "Hold This", "big": "Oversize", "wrap": "Gift Wrap", "over": "Overtime"}
func _share() -> float: return 0.42
func _say(k: String) -> void: _act("say", [k])
func spoils(rng: RandomNumberGenerator, lv: int, b: int) -> Dictionary: return {"gold": Loot.bounty(lv), "items": [Loot.module(rng, "goods", lv + 4.0, 0.0, -1, 0, b), Loot.heart(rng, lv) if rng.randf() < 0.4 else Loot.drink(rng)]}      # the big parcel
func _dress() -> void: var m := Mk.new(); m.at(Vector3(0, -0.1, -0.2), Vector3(-PI * 0.5, 0, 0)); load(COAT).parcel(m, Vector3.ZERO, Vector3(0.44, 0.44, 0.36)); _held(m, 0.0)
func _go() -> void: _pad([]); _hold([]); if is_instance_valid(crate): crate.queue_free()
func _exit_tree() -> void: super(); _pad([])

func _leap(q: Vector3, secs: float, high := 6.5) -> void: if not mode in ["brace", "charge"]: super(q, secs, high)      # one thing at a time
func _parcel(q: Vector3, r := 2.5, shots := 7, t := 1.0) -> void: _act("parcel", [q, t]); _bomb(q, r, t, shots, 16.0)
func _eyes(p: Node3D) -> Vector3: var y: float = p.yaw if p is Player else p.ty if p is Puppet else atan2(position.x - p.global_position.x, position.z - p.global_position.z); return Vector3(-sin(y), 0, -cos(y))      # which way somebody looks
func _in(q: Vector3) -> Vector3: return _fit(_gnd(q))

func _a_nico_drive() -> float:        # past you on one side, then on the other, and he does not even slow down to throw
	_named("drive"); var gap := lerpf(1.85, 1.6, rush); for w in 4: _then(0.15 + gap * w, func():
		var side := 1.0 if w % 2 else -1.0; var s := _flat(position).cross(Vector3.UP); var d := target.global_position + s * side * 4.6 - position; d.y = 0.0; d = d.normalized(); _run(d, 0.62, 24.0, 0.95)
		for i in 4: sched(1.01 + 0.15 * i, func(): _parcel(_gnd(position + s * -side * 3.0), 2.6, 7))
		sched(1.55, func(): _volley(5, 0.6, 11.0)))
	return gap * 4.0 + 0.5
func _a_nico_behind() -> float:       # always the one place you are not looking at. Turn round
	_named("behind"); var gap := lerpf(1.4, 1.1, rush); for i in 5: _then(0.2 + gap * i, func():
		var e := _eyes(target).rotated(Vector3.UP, randf_range(-0.4, 0.4)); var q := _in(target.global_position - e * 10.0); _act("blur", [position, q]); _leap(q, 0.3, 0.3); turn_t = gap
		if i % 2 == 0: _say("behind")
		_then(0.62, func(): _volley(8, 1.0, 11.0); _parcel(_place(0, 0.0, 0.0), 3.0, 5)); _then(0.84, func(): _volley(5 + i % 2, 0.5, 14.0)))
	return gap * 5.0 + 0.8
func _a_nico_sign() -> float:         # it wants a signature. Somebody has to stand there when the time is up. Then everything he has thrown is gone
	_named("sign"); _say("sign"); for w in 2: _then(0.2 + 3.15 * w, func():
		var q := _in(target.global_position + _way() * randf_range(6.0, 8.5)); _act("pad", [q, 2.5]); sched(2.5, func():
			if _alive().any(func(p): return Vector2(p.global_position.x - q.x, p.global_position.z - q.z).length() < PAD): _act("signed", [q]); _act("hush"); return
			_act("unsigned", [q]); _tele(q, 9.0, 0.95, 26.0); for k in 2: _v({"wait": 0.95 + 0.3 * k, "f": "ring", "at": q + Vector3.UP * 1.1, "u": _dir(k * 0.1), "n": _many(28), "s": 9.0 * _pace(), "r0": 1.0, "life": 5.0})))
	_beat(0.55, 5.4, func(i): _wheel(15, 8.0, i * 0.33)); _beat(1.0, 5.4, func(i): _volley(4 + i % 2, 0.6, 11.0), 0.9); return 6.7
func _a_nico_fragile() -> float:      # it bounces, always the same way and always harder. Let it come past
	_named("fragile"); _say("fragile"); for w in 4: _then(0.2 + 1.2 * w, func():
		var d := _flat(position).rotated(Vector3.UP, 0.22 * (w % 3 - 1)); var c: Vector3 = target.global_position - d * 9.0
		for i in 5: sched(0.32 * i, func(): var q := _gnd(c + d * i * 5.6); _act("parcel", [q, 1.0]); _tele(q, 2.2 + 0.42 * i, 1.0, 18.0); if i > 1: _v({"wait": 1.0, "f": "ring", "at": q + Vector3.UP * 0.8, "u": _dir(i), "n": _many(11), "s": 7.0 * _pace(), "r0": 0.8, "life": 4.0})))
	_beat(0.9, 5.4, func(i): _volley(4 + i % 2, 0.8, 11.0), 1.0); return 6.5
func _a_nico_rounds() -> float:       # round and round you, and all of it goes to the middle. Do not stay there
	_named("rounds"); var side := _side(); var hop_t := 0.26; var a0 := atan2(position.x - target.global_position.x, position.z - target.global_position.z); var c := [target.global_position]
	for i in 21: _then(0.2 + hop_t * i, func():
		if i % 7 == 0: c[0] = target.global_position; _tele(_gnd(c[0]), 5.0, 1.5, 24.0)
		_leap(_in(c[0] + _dir(a0 + side * 0.44 * i) * 12.5), hop_t, 0.0)
		if i % 2 == 0 or heat > 0.6: var u: Vector3 = c[0] - position; u.y = 0.0; _v({"f": "ring", "at": _mouth(), "u": u + Vector3(0.01, 0, 0), "n": maxi(_many(5), 2), "arc": 0.75, "s": 8.5 * _pace(), "r0": 0.8, "life": 4.5}))
	return 6.1
func _a_nico_shortcut() -> float:     # first he shows you the way he will take, all of it, and then he takes it
	_named("shortcut"); _say("short"); for w in 2: _then(0.2 + 3.0 * w, func():
		var d := _flat(position); var s := d.cross(Vector3.UP) * _side(); var c: Vector3 = target.global_position; var l := [position]; for i in 6: l.append(_in(c + d * (i * 5.6 - 14.0) + s * (8.0 if i % 2 else -8.0)))
		for i in 6: sched(0.14 * i, func(): var o: Vector3 = l[i + 1] - l[i]; o.y = 0.0; _line(l[i], o, o.length(), 1.7, 1.15, 20.0))
		for i in 6: sched(1.05 + 0.14 * i, func(): _act("blur", [l[i], l[i + 1]]); _leap(l[i + 1], 0.14, 0.0); _v({"wait": 0.15, "f": "ring", "at": l[i + 1] + Vector3.UP * 1.1, "u": _dir(i * 0.7), "n": _many(13), "s": 8.0 * _pace(), "r0": 0.8, "life": 5.0})))
	_beat(0.95, 5.4, func(i): _volley(4 + i % 2, 0.7, 11.0), 1.3); return 6.4
func _a_nico_early() -> float:        # it comes back before it has been sent: from outside, to his hand, and out again
	_named("early"); _say("early"); _beat(1.65, 4.6, func(i):
		var c := _mouth(); var v := 10.0 * _pace(); var r := 27.0; turn_t = 1.6; goal = Vector3(position.x, 0, position.z)
		_v({"f": "ring", "at": c, "u": _dir(i * 2.1), "arc": TAU * lerpf(0.7, 0.86, heat), "n": _many(34), "s": -v, "r0": r, "life": r / v - 0.1}); _parcel(_place(0, 0.0, 0.0), 3.6, 6)
		_then(r / v * 0.55, func(): _wheel(24, 9.0, i * 0.2, {"at": c, "c": 2, "c2": 2})), 0.3)
	_beat(0.8, 5.4, func(i): _volley(3 + i % 2, 0.5, 12.0), 0.8); return 6.4
func _a_nico_map() -> float:          # six addresses, all at once, and he goes from one to the next. The one he has just left is the best place to be
	_named("map"); var a0 := randf() * TAU; var c := target.global_position; var l := range(6).map(func(k): return _in(c + _dir(a0 + k * TAU / 6.0) * (7.5 + 2.0 * (k % 2)))); l.append(_in(c)); var order := range(7); order.shuffle(); var gap := 0.62 * _slack(); var t := 1.1
	for i in 7: var q: Vector3 = l[order[i]]; _then(0.2 + 0.05 * i, func(): _act("parcel", [q, t + gap * i]); _tele(q, 4.3, t + gap * i, 24.0)); _then(0.2 + t + gap * i - 0.16, func(): _act("blur", [position, q]); _leap(q, 0.16, 0.0); _v({"wait": 0.18, "f": "ring", "at": q + Vector3.UP * 1.1, "u": _dir(i), "n": _many(20), "s": 8.0 * _pace(), "r0": 1.0, "life": 5.0}))
	_beat(0.9, gap * 6.0, func(i): _volley(4 + i % 2, 0.7, 10.0), 1.0); return 1.6 + gap * 7.0
func _a_nico_door() -> float:         # four doors around you. The one that rings is the one it comes through
	_named("door"); _say("bell"); var a0 := randf() * TAU; var c := target.global_position; var gap := 0.86 * _slack(); var m := maxi(int(4.6 / gap), 3); var l := range(4).map(func(k): return _in(c + _dir(a0 + k * PI * 0.5) * 14.0)); var was := [-1]
	for q in l: _act("door", [q, atan2(c.x - q.x, c.z - q.z), 1.6 + gap * m])
	for i in m: _then(0.45 + gap * i, func():
		var k := randi() % 4; if k == was[0]: k = (k + 1 + randi() % 3) % 4
		was[0] = k; var q: Vector3 = l[k]; var d := _flat(q); _act("ding", [q]); _line(q, d, 36.0, 1.9, 1.0, 20.0)
		sched(0.82, func(): _act("blur", [position, q]); _leap(q, 0.16, 0.0))
		sched(1.0, func(): _volley(6, 1.5, 9.0, {"at": q + Vector3.UP * 1.1}); for j in 3: _v({"wait": 0.13 * j, "f": "wall", "at": q + Vector3.UP * 1.1, "u": d, "n": 2, "step": 2.6, "h": 2, "up": 1.1, "s": 17.0, "life": 2.4})))
	return 1.7 + gap * m
func _a_nico_hold() -> float:         # one of you gets it, and it ticks. Where it goes off the air stays full, so carry it away from here, let go and run
	_named("hold"); _say("hold"); for w in 2: _then(0.2 + 3.2 * w, func():
		var l := _alive(); var p: Node3D = target if w == 0 or l.is_empty() else l[randi() % l.size()]; var id: int = p.pid; _act("hold", [id, 2.0])
		sched(2.0, func():
			var o := Game.peer_node(id); if o == null or o.down: return
			var q := _gnd(o.global_position); _act("let_go", [q, 1.2]); _tele(q, 6.2, 1.2, 26.0); for j in 3: _v({"wait": 1.2, "f": "ring", "at": q + Vector3.UP * 1.1, "u": _dir(j * 0.4), "n": _many([20, 11, 8][j]), "s": [8.5, 2.4, 1.1][j] * _pace(), "r0": 1.2, "life": [5.0, 3.2, 3.2][j]})))
	_beat(1.2, 5.2, func(i): _volley(5 + i % 2, 0.7, 10.0), 0.7); _beat(1.5, 5.2, func(i): _wheel(12, 7.0, i * 0.4), 1.1); return 6.9
func _a_nico_big() -> float:          # it takes two to carry it, so he kicks it. Then he is at the other end before it is, and kicks it back
	_named("big"); _say("big"); var gap := lerpf(1.75, 1.45, rush); var at := [_in(position)]; _act("crate", [at[0], gap * 4.0 + 1.4])
	for i in 4: _then(0.3 + gap * i, func():
		var a: Vector3 = at[0]; var d := _flat(a); var b := _in(a + d * maxf(a.distance_to(target.global_position) + 12.0, 20.0)); var o := b - a; o.y = 0.0; d = o.normalized(); at[0] = b; _line(a, d, o.length(), 3.0, 1.0, 26.0); _leap(_in(a - d * 2.6), 0.3, 0.3); turn_t = 1.0
		sched(1.0, func(): _act("kick", [a, b, 0.42]); for j in 3: for q in [-1.0, 1.0]: _v({"wait": 0.12 * j, "f": "ring", "at": _gnd(a.lerp(b, 0.25 + 0.25 * j)) + Vector3.UP * 1.1, "u": d.cross(Vector3.UP) * q, "n": maxi(_many(5), 2), "arc": 1.0, "s": 7.5 * _pace(), "r0": 2.6, "life": 4.5}))
		sched(1.06, func(): _act("blur", [a, b]); _leap(_in(b + d * 2.6), 0.2, 0.0)))
	return gap * 4.0 + 1.2
func _a_nico_wrap() -> float:         # he puts you in a box, one side after the other, and never does the fourth. Out there, before the lid comes down
	_named("wrap"); _say("wrap"); var R := 6.6; for w in 2: _then(0.2 + 3.15 * w, func():
		var c := _gnd(target.global_position); var u := _way(); var side := _side(); _act("open", [_gnd(c + u * R), u, 2.3]); _act("parcel", [c, 2.3]); _tele(c, R - 0.5, 2.3, 28.0)
		for i in 3:
			var v := u.rotated(Vector3.UP, side * (i + 1) * PI * 0.5); var s := v.cross(Vector3.UP); var q := _gnd(c + v * R - s * R); var e := _gnd(q + s * R * 2.0)
			sched(0.22 * i, func(): _act("blur", [q, e]); _leap(e, 0.2, 0.0))
			for j in 2: sched(0.22 * i + 0.85 * j, func(): _line(q, s, R * 2.0, 1.2, 1.0, 18.0))
		sched(2.3, func(): _v({"f": "ring", "at": c + Vector3.UP * 1.1, "u": u, "n": _many(26), "s": 8.0 * _pace(), "r0": 1.2, "life": 5.0})))
	_beat(0.9, 5.4, func(i): _volley(4 + i % 2, 0.8, 10.0), 0.9); return 6.6
func _last() -> float:                # everything that was still in the bag, wherever you are going to be
	_named("over"); var t := 0.4
	for i in 14: _then(t, func(): var q := _place(i, 4.0, 11.0); _parcel(q, 3.0, 8)); t += lerpf(0.5, 0.3, i / 13.0)
	for i in 5: _then(0.5 + 1.1 * i, func(): var q := _in(target.global_position - _eyes(target).rotated(Vector3.UP, 0.9 * _side()) * 12.0); _act("blur", [position, q]); _leap(q, 0.3, 0.3); _then(0.5, func(): _volley(6 + i % 2, 0.9, 11.0)))
	return maxf(t + 0.8, 6.4)
func _a_nico_airmail() -> float:      # for whoever stays up there
	_say("air"); for k in 2 + phase: sched(0.65 * k, func(): for p in _high(): _flak(p, 4.2, 1.0); _spear(center(), p, 1.4, 1.05))
	return 3.2

# ------------------------------------------------------------------ what everybody sees
func on_act(k: String, a: Array) -> void:
	match k:
		"say": bark(a[0])
		"blur": Fx.beam(a[0] + Vector3.UP * 1.6, a[1] + Vector3.UP * 1.6, me().c, 1.1, 0.35); Fx.shell(a[1] + Vector3.UP * 0.3, 3.4, me().c, 0.5, true); Sfx.at("dash", a[1], 2.0)
		"parcel": _throw(a[0], a[1])
		"pad": _pad([a[0], a[1]]); _throw(a[0], a[1], true)
		"signed": _pad([]); Fx.shell(a[0] + Vector3.UP, 12.0, Color("ffd23f"), 0.7, true); Fx.word(a[0] + Vector3.UP * 2.4, Loc.t("Signed"), Color("ffd23f"), true, 1.4); Sfx.at("pickup_rare", a[0], 0.0); bark("signed")
		"door": _door(a[0], a[1], a[2])
		"ding": Sfx.at("bell", a[0], 3.0, 1.5); Fx.word(a[0] + Vector3.UP * 5.0, Loc.t("Ding dong"), Color("ffd23f"), true, 0.9); Fx.beam(a[0], a[0] + Vector3.UP * 9.0, Color("ffd23f"), 1.0, 1.0)
		"hold": _hold([a[0], a[1], _box(1.1, RED)])
		"let_go": _hold([]); _throw(a[0], a[1]); Sfx.at("deny", a[0], 0.0, 1.4)
		"crate": _crate(a[0], a[1])
		"kick": _kick(a[0], a[1], a[2])
		"open": var s: Vector3 = a[1].cross(Vector3.UP); for q in [-1.0, 1.0]: Fx.beam(a[0] + s * q * 5.4, a[0] + s * q * 5.4 + Vector3.UP * 6.0, Color("ffd23f"), 0.7, a[2]); if q > 0.0: Fx.word(a[0] + Vector3.UP * 3.0, Loc.t("Open here"), Color("ffd23f"), true, a[2])
		"unsigned": _pad([]); Sfx.at("deny", a[0], 2.0); bark("unsigned")
		"phase", "mode": super(k, a); if k == "phase" or a[0] == "": _pad([]); _hold([])      # it does not matter any more
		_: super(k, a)
func _pad(l: Array) -> void:
	pad = l; if is_instance_valid(pad_node): pad_node.queue_free()
	pad_node = Combat.I._tele_node(l[0], PAD, Color("ffd23f")) if not l.is_empty() else null; if not l.is_empty(): pad.append(l[1]); Sfx.at("chime", l[0], 0.0, 1.2)
func _throw(q: Vector3, t: float, still := false) -> void:
	## A parcel, from his hand to where it has to be, and it is there when the mark is full.
	var o := _box(1.0, GOLD if still else TEAL); var c := center(); o.global_position = c; doll.arm.r = 1.0; var fly := minf(t, 0.45) if still else t; var tw := o.create_tween()
	tw.tween_method(func(u: float): o.global_position = c.lerp(q + Vector3.UP * 0.5, u) + Vector3.UP * sin(u * PI) * 7.0; o.rotation = Vector3(u * 7.0 * (1.0 - u), u * TAU, 0.0), 0.0, 1.0, fly)
	if still: tw.tween_interval(t - fly)
	tw.tween_callback(func(): Fx.debris(q + Vector3.UP * 0.4, Color("c08a52"), 7, 8.0); Sfx.at("crunch" if not still else "pass", q, -6.0); o.queue_free())
static func shape(k: String) -> ArrayMesh:
	## "door", or a parcel with tape of this colour.
	if shapes.has(k): return shapes[k]
	var m := Mk.new()
	if k == "door":
		m.box(Vector3(0, 2.1, 0), Vector3(2.8, 4.2, 0.24), Color("2f9a8a")); for s in [-1.0, 1.0]: m.box(Vector3(s * 1.55, 2.2, 0), Vector3(0.3, 4.4, 0.4), Color("fffdf2"))
		m.box(Vector3(0, 4.5, 0), Vector3(3.4, 0.3, 0.4), Color("fffdf2")); m.box(Vector3(0, 2.6, 0.13), Vector3(0.9, 0.2, 0.06), Color("ffd23f")); m.box(Vector3(1.0, 2.0, 0.16), Vector3(0.18, 0.18, 0.14), Color("ffd23f"))
	else: load(COAT).parcel(m, Vector3.ZERO, Vector3(1.3, 1.0, 1.3), Color(k))
	shapes[k] = m.mesh(); return shapes[k]
func _box(size: float, tape: String) -> MeshInstance3D: var o := MeshInstance3D.new(); o.mesh = shape(tape); o.material_override = doll.mat; o.top_level = true; add_child(o); o.scale = Vector3.ONE * size; return o
func _door(q: Vector3, turn: float, secs: float) -> void:
	## Somebody's front door, and nothing behind it.
	var o := MeshInstance3D.new(); o.mesh = shape("door"); o.material_override = doll.mat; o.top_level = true; add_child(o); o.global_position = q; o.rotation.y = turn; Fx.smoke(q, Color(0.8, 0.77, 0.7), 4, 1.2); Sfx.at("doors", q, -4.0, 1.2)
	_later(secs, func(): if is_instance_valid(o): Fx.smoke(q + Vector3.UP * 2.0, Color(0.8, 0.77, 0.7), 5, 1.4); o.queue_free())
func _hold(l: Array) -> void:
	if ticking.size() > 2 and is_instance_valid(ticking[2]): ticking[2].queue_free()
	ticking = l
func _crate(q: Vector3, secs: float) -> void:
	if is_instance_valid(crate): crate.queue_free()
	var o := _box(4.2, TEAL); crate = o; o.global_position = q + Vector3.UP * 2.1; Fx.smoke(q, Color(0.7, 0.62, 0.5), 8, 2.0); Sfx.at("boom", q, 0.0, 0.8); var r: WeakRef = weakref(o)
	_later(secs, func(): var x = r.get_ref(); if x: Fx.debris(x.global_position, Color("c08a52"), 20, 10.0); x.queue_free())
func _kick(a: Vector3, b: Vector3, secs: float) -> void:
	Sfx.at("boom_big", a, -2.0, 1.4); Fx.I.add_shake(0.35); Fx.smoke(a, Color(0.7, 0.62, 0.5), 6, 1.8); if not is_instance_valid(crate): return
	var o := crate; var tw := o.create_tween(); tw.tween_method(func(u: float): var q := a.lerp(b, u); q.y = World.I.height(q.x, q.z, q.y) + 2.1; o.global_position = q; o.rotation.y = u * 1.2, 0.0, 1.0, secs).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
func _aside(dt: float) -> void:
	if not ticking.is_empty():
		var p := Game.peer_node(ticking[0]); ticking[1] -= dt; if p == null or ticking[1] < -0.5: _hold([])
		elif is_instance_valid(ticking[2]): ticking[2].global_position = p.global_position + Vector3.UP * (3.3 + 0.15 * sin(bt * 9.0)); ticking[2].rotation.y += dt * 2.0; ticking[2].scale = Vector3.ONE * 1.1 * (1.0 + 0.16 * absf(sin(bt * (4.0 + 9.0 * maxf(2.0 - ticking[1], 0.0))))); if fmod(bt, 0.3) < dt: Sfx.at("ui", p.global_position, -4.0, 1.6)
	if not pad.is_empty(): pad[1] -= dt; if is_instance_valid(pad_node): pad_node.material_override.set_shader_parameter("prog", clampf(1.0 - pad[1] / pad[2], 0.0, 1.0)); if fmod(bt, 0.5) < dt: Fx.beam(pad[0], pad[0] + Vector3.UP * 9.0, Color("ffd23f"), 0.4, 0.5)
	if not pad.is_empty() and pad[1] < -0.8: _pad([])      # nobody came back to say what became of it
	dust -= dt; if dust <= 0.0 and spd > 8.0: dust = 0.04; Fx.p(position + Vector3(randf_range(-0.6, 0.6), 0.3, randf_range(-0.6, 0.6)), Vector3.UP, me().c, 0.6, 0.5, 0.05)
