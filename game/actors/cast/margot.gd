extends Persona
## MARGOT, THE CHAIRWOMAN. THE HOMEOWNERS were her house. Once it has fallen it gets up again, the size of a dog, and she waits next to it for whoever has
## something to say: fast on her feet, with a gavel made of a mailbox, and the house trots along beside her. Her story is in core/tales/street.gd.

const DOG := 0.3               # so much smaller is the house then
const LAMP_R := 7.0            # the light it is safe to stand in

var gavel: MeshInstance3D; var swing := 0.0
var pet := Vector3.ZERO; var pet_yaw := 0.0; var trot := 0.0
var thrown: Array = []         # the house on its way down: [place, seconds, how far along]
var lamp: Array = []           # the light: [place, seconds left, seconds it has been there]
var lamp_node: MeshInstance3D

func _init() -> void: who = "margot"; brings = "hoa"; cards = {"margot_stamp": "Denied", "margot_tidy": "Everything in Its Place", "margot_croquet": "Croquet", "margot_vote": "All in Favour", "margot_chain": "Chain Letter", "margot_dinner": "Dinner Is at Six", "order": "Order! Order!", "porch": "The Porch Light", "watch": "Neighbourhood Watch", "moving": "Moving Day", "post": "Return to Sender", "margot_lawn": "Off the Lawn!", "aob": "Any Other Business"}

func _dress() -> void:
	var m := Mk.new(); m.cyl(Vector3.ZERO, 0.035, 0.035, 1.5, Color("8a5f3c"), 6); m.at(Vector3(0, 0.78, 0)); m.box(Vector3.ZERO, Vector3(0.34, 0.3, 0.72), Color("d8342e")); m.box(Vector3(0, 0.17, 0), Vector3(0.28, 0.1, 0.7), Color("b82a28")); m.box(Vector3(0, 0, -0.37), Vector3(0.26, 0.22, 0.03), Color("fffdf2")); m.box(Vector3(0.2, 0.16, 0.1), Vector3(0.03, 0.3, 0.05), Color("ffc93d")); m.box(Vector3(0.2, 0.3, 0.02), Vector3(0.03, 0.1, 0.2), Color("ffc93d")); gavel = _held(m)
func _come() -> void:
	pet = _gnd(position + Basis(Vector3.UP, yaw) * Vector3(-3.4, 0, 1.2)); pet_yaw = yaw; Sfx.at("roar_hoa", position, 2.0); _later(0.9, func(): Sfx.at("break", position, 2.0))
	for i in 14: Fx.smoke(position + _dir(i * TAU / 14.0) * 3.5 + Vector3.UP, Color(0.75, 0.7, 0.62), 3, 2.2)
func _go() -> void: _dark(); thrown.clear()
func _exit_tree() -> void: super(); _dark()

# ------------------------------------------------------------------ what she does
func _slam(q: Vector3, big: bool, t: float) -> void:
	_leap(q, t); _tele(q, 6.0 if big else 4.0, t, 26.0 if big else 18.0)
	sched(t, func(): _act("slam", [q, big]); _v({"f": "ring", "at": q + Vector3.UP * 1.1, "u": _dir(q.x * 2.7), "n": _many(20 if big else 11), "s": 8.5 * _pace(), "r0": 1.5, "life": 5.0}); if big: _ring(q, 24.0, 15.0, 15.0))
func _a_order() -> float:       # two short ones and a long one. The long one shakes the ground: jump
	_named("order"); var gap := lerpf(1.4, 1.1, rush); var t := 0.5
	for i in 6: var big := i % 3 == 2; _then(t, func(): _slam(_place(0 if big else i, 2.0, 6.0), big, gap * 0.85)); t += gap + (0.7 if big else 0.0)
	return t + 0.3
func _a_porch() -> float:       # it gets dark. Stay with the light, and go along when it moves
	_named("porch"); var q := _place(1, 5.0, 8.0); var to := arena - q; to.y = 0.0; var u := to.normalized() if to.length() > 3.0 else _way(); var stay := 3.7
	_act("lamp", [q, stay]); _then(stay, func(): _act("lamp", [_gnd(q + u.rotated(Vector3.UP, 0.7 * _side()) * 11.0), stay]))
	_beat(0.3, stay * 2.0 - 0.6, func(_i):
		if lamp.is_empty() or lamp[2] < 1.5: return
		var l := []; for k in _many(40): l.append(lamp[0] + _way() * (LAMP_R + 1.6 + 22.0 * randf()) + Vector3.UP * 13.0)
		_let_go(l, func(_p, _k): return Vector3.DOWN, 11.0, {"life": 1.3, "look": Barrage.STAR, "c": 9, "c2": 5}), 0.2)
	_beat(1.1, stay * 2.0 - 0.8, func(i): _volley(5 + i % 2, 0.7, 8.5), 1.4); return stay * 2.0
func _a_watch() -> float:       # behind every curtain, one after the other
	_named("watch"); var n := 6 + int(3.0 * heat); var gap := 0.62 * _slack(); var a0 := randf() * TAU; var side := _side()
	for i in n: _then(0.6 + gap * i, func():
		var c: Vector3 = target.global_position; var from := _gnd(c + _dir(a0 + side * i * TAU / 7.0) * 25.0); var d: Vector3 = c + target.velocity * 0.35 - from; d.y = 0.0
		_act("window", [from]); _line(from, d, 50.0, 1.5, 1.0, 21.0))
	_beat(0.8, gap * n, func(i): _wheel(14, 7.0, i * 0.27)); return 1.4 + gap * n
func _a_moving() -> float:      # she throws the house at you. It comes back by itself
	_named("moving"); var t := 1.2; for i in 3: _then(0.4 + 2.2 * i, func():
		var q := _place(i, 3.0, 9.0); _act("drop", [q, t]); _tele(q, 6.5, t, 28.0)
		sched(t, func(): _ring(q, 22.0, 14.0, 14.0); _v({"f": "ring", "at": q + Vector3.UP * 1.2, "u": _dir(i * 0.4), "n": _many(18), "s": 7.5 * _pace(), "r0": 3.0, "life": 5.0, "h": 2, "up": 1.6, "look": Barrage.HOUSE, "c": 1, "c2": 3})))
	_beat(0.9, 6.0, func(i): _volley(3 + i % 2, 0.8, 9.5), 1.1); return 7.0
func _a_post() -> float:        # through you, and what she leaves behind goes off to both sides
	_named("post"); for w in 3: _then(2.1 * w + 0.2, func():
		var d := _flat(position); var s := d.cross(Vector3.UP); _run(d, 0.8, 26.0, 1.0)
		_beat(0.17, 0.8, func(_i): for q in [-1.0, 1.0]: _v({"f": "ring", "at": _gnd(position) + Vector3.UP * 1.1, "u": s * q, "n": _many(4), "arc": 0.8, "s": 0.8, "a": 7.0, "r0": 1.0, "life": 3.2}), 1.05))
	return 6.6
func _a_margot_lawn() -> float:      # a fence goes up on all four sides and comes in. There is a gate in each of them, and she is waiting behind it
	_named("margot_lawn"); var u := _way(); _beat(1.9, SPELL - 1.2, func(i):
		var c: Vector3 = target.global_position; for k in 4: _sheet(u.rotated(Vector3.UP, k * PI * 0.5 + i * 0.4), 15, 1.5, 7.0, _doors(15), {"to": c, "look": Barrage.HOUSE, "c": 2, "c2": 3, "size": 0.5})
		_then(0.9, func(): _slam(_place(i, 2.0, 5.0), false, 0.95)))
	_beat(1.3, SPELL, func(i): _volley(3 + i % 2, 0.6, 9.0), 1.0); return SPELL + 0.4
func _a_margot_stamp() -> float:     # every other box on the form, and then the others. The stamp is always a little quicker than the answer
	_named("margot_stamp"); var gap := lerpf(2.0, 1.7, rush)
	for w in 4: _then(0.2 + gap * w, func():
		var c: Vector3 = target.global_position; var u := _way(); for k in range(-3, 4): _tele(_gnd(c + u * k * 6.2), 3.9, 1.0 + 0.65 * (absi(k + w) % 2), 20.0)
		for r in 2: sched(1.0 + 0.65 * r, func(): _act("puff", [_gnd(c)]); _let_go(range(-3, 4).filter(func(k): return absi(k + w) % 2 == r).map(func(k): return _hip(c + u * k * 6.2)), func(_x, k): return u.cross(Vector3.UP) * (1.0 if k % 2 else -1.0), 7.0 * _pace(), {"life": 4.0, "size": 0.9})))
	_beat(0.8, gap * 4.0, func(i): _wheel(16, 7.5, i * 0.3), 0.8); return gap * 4.0 + 0.9
func _a_margot_tidy() -> float:      # everything is put away in rows. Then every other row goes the other way. Stay in the aisle
	_named("margot_tidy"); var gap := lerpf(2.3, 2.0, rush)
	for w in 3: _then(0.2 + gap * w, func():
		var c: Vector3 = target.global_position; var u := _way(); var s := u.cross(Vector3.UP); var rows := 4 if heat > 0.4 else 3; var l := []; var at := []
		for r in range(-rows, rows + 1): for k in _many(13): l.append(_hip(c + s * (r + 0.5) * 3.4 + u * (k - _many(13) * 0.5) * 2.6)); at.append(r)
		_act("word", [c + Vector3.UP * 4.0, "Tidy up!"]); _linger(l, 1.1); sched(1.08, func(): _let_go(l, func(_x, k): return u * (1.0 if at[k] % 2 else -1.0), 9.5 * _pace(), {"life": 3.6})))
	_beat(1.0, gap * 3.0, func(i): _volley(5 + i % 2, 0.8, 10.0, {"look": Barrage.HOUSE, "c": 1, "c2": 3}), 1.2); return gap * 3.0 + 1.2
func _a_margot_croquet() -> float:   # lanes across the lawn, one ball down each of them, and she never misses a hoop
	_named("margot_croquet"); var gap := lerpf(1.45, 1.2, rush)
	for w in 5: _then(0.2 + gap * w, func():
		var c: Vector3 = target.global_position; var u := _way(); var s := u.cross(Vector3.UP); doll.arm.r = 1.0
		for k in range(-1, 2): var from := _gnd(c + s * k * 7.5 - u * 22.0); _line(from, u, 44.0, 2.3, 1.0, 20.0)
		sched(1.0, func(): for k in range(-1, 2): _v({"f": "ring", "at": _hip(c + s * k * 7.5 + u * 8.0), "u": _dir(w * 0.5), "n": _many(11), "s": 7.0 * _pace(), "r0": 0.6, "life": 4.0, "look": Barrage.PEARL, "c": 1 + w % 3, "c2": 1})))
	_beat(0.9, gap * 5.0, func(i): _wheel(12, 7.0, i * 0.4), 1.0); return gap * 5.0 + 1.0
func _a_margot_vote() -> float:      # hands go up all around you, for and against. Wait in the middle, until the chair decides
	_named("margot_vote"); var gap := lerpf(2.9, 2.6, rush)
	for w in 3: _then(0.2 + gap * w, func():
		var c := _gnd(target.global_position); var a := randf() * TAU; for k in 10: _tele(_gnd(c + _dir(a + k * TAU / 10.0) * 8.4), 3.7, 1.0 + 0.6 * (k % 2), 20.0)
		for k in 10: sched(1.0 + 0.6 * (k % 2), func(): var q := _hip(c + _dir(a + k * TAU / 10.0) * 8.4); _v({"f": "ring", "at": q, "u": q - _hip(c), "n": _many(6), "arc": 1.6, "s": 8.0 * _pace(), "r0": 0.6, "life": 3.6}))
		_tele(c, 5.2, 2.3, 26.0); sched(2.3, func(): _act("slam", [c, true]); _ring(c, 22.0, 15.0, 14.0)))
	_beat(0.7, gap * 3.0, func(i): _volley(3 + i % 2, 0.5, 10.0), 0.9); return gap * 3.0 + 0.3
func _a_margot_chain() -> float:     # forwarded to three people, who forward it to three people. It gets closer with each of them, and goes on behind you
	_named("margot_chain"); var gap := lerpf(2.4, 2.1, rush)
	for w in 3: _then(0.2 + gap * w, func():
		var c: Vector3 = target.global_position; var a := randf() * TAU
		for k in 3: var u := _dir(a + k * TAU / 3.0); for i in 7: sched(0.16 * i, func(): var q := _gnd(c + u * (20.0 - i * 5.0) + u.cross(Vector3.UP) * (1.4 if i % 2 else -1.4)); _bomb(q, 2.9, 1.0, 6, 16.0)))
	_beat(1.0, gap * 3.0, func(i): _wheel(18, 7.5, i * 0.27), 0.9); return gap * 3.0 + 1.0
func _a_margot_dinner() -> float:    # two plates. Be at the table when the bell rings, and get up before she clears it
	_named("margot_dinner"); var gap := lerpf(3.1, 2.8, rush)
	for w in 2 + int(heat > 0.3): _then(0.1 + gap * w, func():
		var c: Vector3 = target.global_position; var u := _way(); var seats := [_gnd(c + u * 5.6), _gnd(c - u * 5.6)]; var t := 1.6; _act("safe", [seats, 3.4, t])
		for x in range(-3, 4): for z in range(-3, 4):
			var q := _gnd(c + Vector3(x * 6.0, 0, z * 6.0)); if Vector2(x, z).length() < 3.3 and seats.all(func(s): return Vector2(s.x - q.x, s.z - q.z).length() > 6.6): _tele(q, 3.9, t, 24.0)
		_tele(_gnd(c), 2.2, t, 24.0); sched(t, func(): _act("word", [c + Vector3.UP * 4.5, "Six o'clock!"]); for q in seats: _tele(q, 3.6, 0.95, 22.0); _v({"wait": 0.95, "f": "ring", "at": _hip(q), "u": _dir(w * 0.4), "n": _many(18), "s": 8.0 * _pace(), "r0": 1.0, "life": 4.5})))
	_beat(1.0, gap * 2.6, func(i): _volley(4 + i % 2, 0.7, 9.0), 0.7); return gap * (2 + int(heat > 0.3)) + 0.4
func _last() -> float:         # everything that was still on the list
	_named("aob"); var gap := lerpf(1.7, 1.25, rush); _a_meeting()
	for i in 4: _then(0.8 + gap * i, func(): _slam(_place(i, 2.0, 5.0), i == 3, 0.95))
	return maxf(SPELL, 1.5 + gap * 4.0)

func on_act(k: String, a: Array) -> void:
	if hoa_visual and k in ["out", "drop", "lamp", "window", "bow"]: hoa_visual.cue(k, a)
	match k:
		"slam": swing = 1.0; Fx.debris(a[0], Color("8a7a5a"), 14 if a[1] else 7, 9.0); Fx.shell(a[0], 6.0 if a[1] else 4.0, Color("ffd98a"), 0.35, true); Fx.I.add_shake(0.45 if a[1] else 0.2); Sfx.at("thwack", a[0], 3.0, 0.7 if a[1] else 1.0); Sfx.at("boom" if a[1] else "thud", a[0], -2.0)
		"drop": thrown = [a[0], a[1], 0.0]; doll.arm.l = 1.0; Sfx.at("swing", position, 0.0, 0.5)
		"window": Fx.light(a[0] + Vector3.UP * 3.0, Color("ffd98a"), 5.0, 9.0, 1.0); Fx.beam(a[0], a[0] + Vector3.UP * 5.0, Color("ffd98a"), 0.9, 1.0); Sfx.at("slot", a[0], -6.0, 1.3)
		"lamp": _carry([a[0], a[1], 0.0]); Sfx.at("chime", a[0], 0.0, 0.8)
		_: super(k, a)
func _carry(data: Array) -> void:
	_dark()
	lamp = data
	lamp_node = Combat.I._tele_node(lamp[0], LAMP_R, Color("ffd23f"))
	Game.ui.talk.lamp = [lamp[0], LAMP_R]

func state() -> Dictionary:
	var d := super()
	if out and hoa_visual:
		d.pet = [pet, pet_yaw, out_t, thrown.duplicate(), lamp.duplicate(), bow_t, bow_len, rest_t]
	return d

func reseal(l: Array) -> void:
	super(l)
	if not hoa_visual or not saved.has("pet") or not saved.has("hoa"): return
	var p: Array = saved.pet
	pet = p[0]; pet_yaw = p[1]; out_t = p[2]; thrown = p[3].duplicate()
	bow_t = p[5]; bow_len = p[6]
	if p.size() > 7: rest_t = p[7]
	if p[4].is_empty():
		if not lamp.is_empty(): _dark()
	elif not lamp.is_empty() and lamp[0] == p[4][0]:
		lamp = p[4].duplicate()
	else:
		_carry(p[4].duplicate())

func _dark() -> void:
	lamp.clear(); if Game.ui: Game.ui.talk.lamp = []
	if is_instance_valid(lamp_node): lamp_node.queue_free()
	lamp_node = null

# ------------------------------------------------------------------ what everybody sees
func _aside(dt: float) -> void:
	var up := position.y - World.I.height(position.x, position.z, position.y); swing = move_toward(swing, 0.0, dt * 2.6)
	if swing > 0.0 or up > 0.6: doll.rot("armr", Vector3(lerpf(0.7, 2.9, 1.0 if up > 0.6 else swing * swing), 0, 0)); doll.rot("forer", Vector3(0.1, 0, 0))
func _shell(dt: float) -> void:
	## It trots along beside her, carries the light, and now and then it is thrown.
	var k := DOG; if pet == Vector3.ZERO: pet = position
	var to := position + Basis(Vector3.UP, yaw) * Vector3(-3.4, 0, 1.2); var was := pet
	if not thrown.is_empty():
		thrown[2] += dt; var u: float = thrown[2] / thrown[1]; var q: Vector3 = thrown[0]
		if u < 0.4: var v := u / 0.4; pet = was.lerp(q + Vector3.UP * 34.0, v * v); k = lerpf(DOG, 1.0, v)
		elif u < 1.0: var v := (u - 0.4) / 0.6; pet = q + Vector3.UP * 34.0 * (1.0 - v * v); k = 1.0
		else:
			if hoa_visual and thrown[2] - dt < thrown[1]: hoa_visual.cue("landing", [])
			if thrown[2] - dt < thrown[1]: Fx.smoke(q, Color(0.6, 0.55, 0.48), 12, 3.0); Fx.debris(q, Color("a8483e"), 18, 11.0); Fx.I.add_shake(0.6); Sfx.at("boom_big", q, 0.0, 1.1)
			pet = q; k = lerpf(1.0, DOG, smoothstep(0.35, 0.65, thrown[2] - thrown[1])); if thrown[2] > thrown[1] + 0.65: thrown.clear()
	elif not lamp.is_empty(): pet = pet.lerp(lamp[0], 1.0 - exp(-dt * 7.0)); k = 0.42
	else:
		var o := to - pet; o.y = 0.0; pet += o * (1.0 - exp(-dt * 4.0)); pet.y = World.I.height(pet.x, pet.z, pet.y)
		trot += dt * 14.0; if o.length() > 0.4: pet.y += absf(sin(trot)) * 0.25; pet_yaw = lerp_angle(pet_yaw, atan2(-o.x, -o.z), 1.0 - exp(-dt * 8.0))
		else: pet_yaw = lerp_angle(pet_yaw, yaw, 1.0 - exp(-dt * 3.0))
	if not lamp.is_empty():
		lamp[1] -= dt; lamp[2] += dt; if lamp_node: lamp_node.material_override.set_shader_parameter("prog", clampf(lamp[2] / 1.5, 0.0, 1.0))
		if not hoa_visual and fmod(bt, 0.25) < dt: Fx.light(lamp[0] + Vector3.UP * 3.5, Color("ffd98a"), 5.0, 15.0, 0.4)
		if lamp[1] <= 0.0: _dark()
	root.top_level = true; root.global_transform = Transform3D(Basis(Vector3.UP, pet_yaw).scaled(Vector3.ONE * k), pet)
	if hoa_visual:
		var step := pet - was if thrown.is_empty() and lamp.is_empty() else Vector3.ZERO
		hoa_visual.pose(dt, step / k, pet_yaw, 0.0, "", phase, 0.0, false)
		if not lamp.is_empty() and fmod(bt, 0.25) < dt: Fx.light(hoa_visual.at("FX_lamp"), Color("ffd98a"), 5.0, 15.0, 0.4)
		return
	for q in 4: nodes["leg%d" % q].rotation.x = sin(trot + (0.0 if q in [0, 3] else PI)) * 0.6 * clampf(Vector2(pet.x - was.x, pet.z - was.z).length() / maxf(dt, 0.001) * 0.3, 0.0, 1.0)
