extends Persona
## BLUE SCREEN stands there and begins a speech. It never gets to the end of it: ROXY, IT SUPPORT comes out of the sky and fixes it. Then it is your turn.
## She is all over the place: she hits the floor and is somewhere else, and whatever she hits works again, for a moment, and at you. Her story, and what
## BLUE SCREEN would have liked to say, is in core/tales/roxy.gd.

const FALL := 0.34             # seconds from the sky to its head
const BLUE := Color("1f5cff")
const PINK := Color("ff6fb8")

static var SHAPES := {}        # what broken machines and pieces of BLUE SCREEN look like. Made once, one a frame while it talks, so that nothing stops when she lands

var old: Boss                  # what stands there first, and once more later on
var old_t := 0.0               # and at most for so long
var landed := false; var talk_from := -1.0; var ends_at := 2.0; var hurried := false
var bits: Array = []           # of BLUE SCREEN: [piece, speed, turning, age]
var gear: Array = []           # broken machines: [picture, kind, age, seconds it works for, how flat it is right now, place]
var hammer: MeshInstance3D; var spare: MeshInstance3D      # in her hand, and in the air
var thrown: Array = []         # [from, to, age, seconds]
var warm := 0                  # how many of the SHAPES are ready
var swing := 0.0; var twirl := 0.0; var dizzy := 0.0
var spot_plug: MeshInstance3D; var plug: Array = []      # the plug: [where, seconds left], and who pulls it
var zip_t := 3.0; var been: Array = []; var been_t := 0.0; var pulled := 0.0; var on_wall := false      # host

func _init() -> void:
	who = "roxy"; split = 1.0; fast = 19.0; near_r = [6.0, 12.0]
	cards = {"whack": "Percussive Maintenance", "gear": "Known Issues", "cable": "Cable Management", "number": "Take a Number", "throw": "Have You Tried Throwing It", "onoff": "Off and On Again", "update": "Update 1 of 99", "escalate": "Escalation", "plug": "Pull the Plug", "undo": "Undo, Undo, Undo", "cans": "Can Number Ten", "saved": "Have You Saved Your Work?", "reset": "Factory Reset"}

# ------------------------------------------------------------------ the entrance
func title() -> String: return super() if landed or shown_only else Daily.title(Loc.t(Geo.BOSS_NAME.bluescreen))      # nobody is told yet
func safe() -> bool: return not landed or super()
func setup(id: int, t: String, p: Vector3, lv: float, el: int, dk: Array) -> void:
	super(id, t, p, lv, el, dk); intro = 0.45; Game.ui.talk.sign(title(), Loc.t(Geo.BOSS_SUB.bluescreen), Color("4d7dff"))      # at the side: the big banner would hide it
func _model() -> void: super(); if not shown_only: _raise(Vector3.ZERO)
func _raise(q: Vector3) -> void:
	## The same one every time: it takes too long to build a second one in the middle of a fight.
	if not is_instance_valid(old): old = Boss.new(); add_child(old); old.exhibit("bluescreen"); old.set_process(false)
	old.visible = true; old.scale = Vector3.ONE * 0.02; if q != Vector3.ZERO: old.top_level = true; old.position = q
func _dress() -> void:
	var m := sledge(); hammer = _held(m); spare = MeshInstance3D.new(); spare.mesh = hammer.mesh; spare.material_override = doll.mat; spare.top_level = true; spare.visible = false; spare.scale = Vector3.ONE * 3.4; add_child(spare)
static func sledge() -> Mk:
	## It is a bit dented and very much loved, and it likes her too.
	var m := Mk.new(); var g := Color(1, 1, 1, 0); var ink := Color("2c1a38"); m.cyl(Vector3(0, 0.1, 0), 0.04, 0.04, 1.7, Color("f2b82e"), 6); for i in 3: m.cyl(Vector3(0, -0.66 + i * 0.1, 0), 0.05, 0.05, 0.055, ink, 6)
	m.cyl(Vector3(0, -0.77, 0), 0.06, 0.07, 0.06, PINK, 6); m.cyl(Vector3(0, 0.74, 0), 0.07, 0.085, 0.1, ink, 6); m.box(Vector3(0, 0.98, 0), Vector3(0.36, 0.38, 0.86), Color("8f99b0")); for s in [-1.0, 1.0]: m.box(Vector3(0, 0.98, s * 0.46), Vector3(0.44, 0.46, 0.12), Color("545d74")); m.box(Vector3(0, 0.98, s * 0.515), Vector3(0.34, 0.36, 0.03), Color("aab3c8")); m.box(Vector3(0, 0.98, s * 0.31), Vector3(0.38, 0.4, 0.07), Color("e84a9c"))
	for s in [-1.0, 1.0]:      # its face, on both sides
		for z in [-1.0, 1.0]: m.box(Vector3(s * 0.184, 1.02, z * 0.1), Vector3(0.014, 0.09, 0.05), ink); m.box(Vector3(s * 0.188, 1.04, z * 0.1 - 0.008), Vector3(0.014, 0.03, 0.02), Color.WHITE); m.box(Vector3(s * 0.184, 0.945, z * 0.175), Vector3(0.012, 0.035, 0.07), Color("ff7ab8")); m.at(Vector3(s * 0.184, 0.925, z * 0.026), Vector3(z * -0.5, 0, 0)); m.box(Vector3.ZERO, Vector3(0.014, 0.022, 0.065), ink); m.at()
	m.box(Vector3(0, 1.175, 0.1), Vector3(0.2, 0.02, 0.2), Color("f2c92e")); m.at(Vector3(0.05, 1.18, -0.12), Vector3(0.3, 0.5, 0.2)); m.box(Vector3.ZERO, Vector3(0.14, 0.1, 0.1), BLUE, 0.3); m.at(Vector3(0.05, 0.4, -0.06), Vector3(0, 0, 0.12)); m.box(Vector3.ZERO, Vector3(0.16, 0.16, 0.02), Color("f2c92e")); m.box(Vector3(0, 0.02, -0.008), Vector3(0.1, 0.016, 0.014), ink); m.box(Vector3(0.02, -0.025, -0.008), Vector3(0.07, 0.016, 0.014), ink); m.at(); m.box(Vector3(0, 1.18, -0.28), Vector3(0.1, 0.025, 0.05), g); return m      # and a note with its name, and a piece of somebody
static func device(k: int) -> Mk:
	## Something that does not work: a printer, a drinks machine, a fan.
	var m := Mk.new(); var g := Color(1, 1, 1, 0)
	match k % 3:
		0: m.box(Vector3(0, 0.9, 0), Vector3(2.0, 1.4, 1.5), Color("d9dee8"), 0.94); m.box(Vector3(0, 1.75, 0.2), Vector3(1.4, 0.3, 0.9), Color("8a93a8")); m.box(Vector3(0, 0.95, -0.85), Vector3(1.4, 0.12, 0.5), Color("5b6478")); m.at(Vector3(0, 1.15, -1.0), Vector3(0.35, 0, 0.12)); m.box(Vector3.ZERO, Vector3(1.0, 0.03, 0.9), Color.WHITE); m.at(); m.box(Vector3(0.7, 1.64, -0.62), Vector3(0.24, 0.1, 0.12), g)
		1: m.box(Vector3(0, 1.6, 0), Vector3(1.6, 3.2, 1.3), Color("e0405e")); m.box(Vector3(-0.2, 1.9, -0.67), Vector3(1.0, 1.9, 0.06), Color("22283c")); for i in 6: m.cyl(Vector3(-0.5 + (i % 3) * 0.3, 1.45 + (i / 3) * 0.75, -0.7), 0.1, 0.1, 0.4, [Color("39d98a"), Color("ffc93d"), Color("2ec8e8")][i % 3], 7)
	match k % 3:
		1: m.box(Vector3(0.58, 1.9, -0.67), Vector3(0.24, 0.6, 0.06), g); m.box(Vector3(0, 0.45, -0.67), Vector3(1.1, 0.36, 0.06), Color("22283c"))
		2: m.cyl(Vector3(0, 0.15, 0), 0.8, 0.7, 0.3, Color("5b6478"), 10); m.cyl(Vector3(0, 1.1, 0), 0.1, 0.1, 1.8, Color("9aa4b8"), 6); m.at(Vector3(0, 2.4, 0), Vector3(PI * 0.5, 0, 0)); m.torus(Vector3.ZERO, 1.05, 0.08, Color("9aa4b8"), 14, 4); m.cyl(Vector3(0, -0.1, 0), 0.24, 0.24, 0.34, g, 8); for i in 4: m.at(Vector3(0, 2.4, -0.05), Vector3(PI * 0.5, 0, 0) + Vector3(0, i * PI * 0.5, 0)); m.box(Vector3(0.55, 0, 0), Vector3(0.8, 0.05, 0.34), Color("2ec8e8"))
	return m
static func shape(k: int) -> Mesh: var id := "m%d" % (k % 3); return SHAPES[id] if SHAPES.has(id) else _keep(id, device(k))
static func chip(i: int) -> Mesh:
	## A piece of BLUE SCREEN: six from the front of it, and small ones of all colours, one metre wide.
	i = i if i < 6 else 6 + i % 6; var k := "c%d" % i; if SHAPES.has(k): return SHAPES[k]
	var m := Mk.new(); m.box(Vector3.ZERO, Vector3(2.6, 2.4, 0.7) if i < 6 else Vector3.ONE, [BLUE, Color("141834"), Color("ff3d9a"), BLUE, Color("3dd8f5"), Color(1, 1, 1, 0)][i % 6]); if i < 6: m.box(Vector3(0.4, 0.2, -0.4), Vector3(0.6, 0.6, 0.1), Color(1, 1, 1, 0))
	return _keep(k, m)
static func _keep(k: String, m: Mk) -> Mesh: SHAPES[k] = m.mesh(); return SHAPES[k]

func _appear() -> void:
	## BLUE SCREEN gets as far as somebody has written down for it. A different speech every time, in the order in which it grows suspicious.
	met = true; act_cd = 0.6; trick_t = maxf(trick_t, 6.0); var l: Array = Story.tale("roxy").COCKY; var k: int = Story.n.get(who, 0); var i := k if k < l.size() else randi() % l.size()
	var t: float = 0.36 + 0.034 * l[i][0].length(); var after := t + 0.65 + Story.time_of(Loc.t(Story.tale("roxy").FIXED)); var id := Story.cue(who + ".door", after + 0.4); _act("speech", [i, t]); _act("out", [after + (Story.secs(id) + 0.6 if id != "" else 0.0), false])
func _speak(dt: float) -> void:
	## Everybody: until she lands.
	if warm < 3: shape(warm)
	elif warm < 15: chip(warm - 3)
	warm += 1
	if talk_from < 0.0:
		if bt > 3.0: landed = true; _drop_old(); doll.visible = true; return      # joined in the middle of it: the joke is over
	else: talk_from += dt
	var left := ends_at - talk_from if talk_from >= 0.0 else 9.0; var o := Game.player.global_position - position; old.rotation.y = atan2(-o.x, -o.z); old.scale = Vector3.ONE * smoothstep(0.0, 0.4, bt) * (1.0 + 0.02 * sin(bt * 21.0)); old.visuals(dt); if talk_from >= 0.0 and fmod(bt, 0.31) < dt: old.rig.atk = 0.4
	doll.visible = left < FALL; doll.position.y = clampf(left / FALL, 0.0, 1.0) * 46.0 + 5.0; doll.rot("armr", Vector3(3.0, 0, 0)); doll.rot("arml", Vector3(2.7, 0, 0)); if left < FALL and left + dt >= FALL: Sfx.at("swing", position, 6.0, 0.6)
	if left <= 0.0: _smash(position)
func _drop_old() -> void: if is_instance_valid(old): old.visible = false
func _smash(q: Vector3, first := true) -> void:
	## Out of the sky, with everything she has.
	_drop_old(); swing = 1.0; doll.visible = true; doll.position = Vector3.ZERO; var c := q + Vector3.UP * 4.4; var T: TalkUi = Game.ui.talk
	Fx.shell(c, 16.0, Color("bfe0ff"), 0.4); Fx.shell(q + Vector3.UP * 0.4, 22.0, PINK, 0.7, true); Fx.I.add_shake(1.3); Fx.light(c, Color.WHITE, 7.0, 40.0, 0.35); Fx.debris(c, BLUE, 34, 18.0); Fx.debris(c, Color("20254a"), 20, 14.0); Fx.sparks(c, Color.WHITE, 26, 26.0, 0.7)
	for w in [["clang", 6.0, 0.7], ["break", 5.0, 0.8], ["boom_big", 3.0, 1.2]]: Sfx.at(w[0], q, w[1], w[2])
	for i in 18:
		var n := MeshInstance3D.new(); n.mesh = chip(i); n.material_override = rig.mat; n.top_level = true; add_child(n); n.position = q + Basis(Vector3.UP, yaw) * Vector3(((i % 3) - 1) * 2.7, 3.0 + (i / 3 % 2) * 2.8, 0) + Fx.rv(); bits.append([n, Vector3(randf_range(-13, 13), randf_range(5, 19), randf_range(-13, 13)), Fx.rv() * 9.0, 0.0, 1.0 if i < 6 else randf_range(0.5, 1.1)])
	if not first: return
	landed = true; if not T.line.is_empty() and T.line[0] == "bluescreen" or T.lines.any(func(l): return l[0] == "bluescreen"): T.hush()
	Game.boss_changed.emit(); _later(0.25, func(): T.sign(title(), sub(), me().c)); _later(0.65, func():
		if hurried or T.busy(): return
		var s: String = Story.tale("roxy").FIXED; T.scene([["roxy", s]], false); if not Story.said(who + ".door"): _later(Story.time_of(Loc.t(s)) + 0.6, _greet))      # where nobody tells a story there is still a word for you

class Sad extends RefCounted:
	## The portrait of BLUE SCREEN.
	var tex: ImageTexture
	func _init() -> void:
		var i := Image.create(48, 48, false, Image.FORMAT_RGBA8); i.fill(Color("1f5cff")); for q in [[12, 14, 5, 5], [12, 28, 5, 5], [30, 10, 4, 5], [27, 14, 4, 6], [25, 19, 4, 10], [27, 28, 4, 6], [30, 33, 4, 5], [8, 42, 22, 2]]: i.fill_rect(Rect2i(q[0], q[1], q[2], q[3]), Color.WHITE)
		tex = ImageTexture.create_from_image(i)
	func get_texture() -> Texture2D: return tex

# ------------------------------------------------------------------ what she does
func _spot_near(r0: float, r1: float) -> Vector3: var f: Vector3 = target.global_position + _way() * randf_range(r0, r1) - arena; f.y = 0.0; return _gnd(arena + f.limit_length(arena_r - 6.0))
func _zip(q: Vector3) -> void: leap.clear(); vel = Vector3.ZERO; goal = Vector3(q.x, 0, q.z); _act("zip", [q])
func _move(dt: float) -> void:
	## She hits the floor and is somewhere else.
	been_t -= dt; if been_t <= 0.0 and is_instance_valid(target): been_t = 0.2; been.push_front(target.global_position); if been.size() > 40: been.pop_back()
	if act_cd > 0.6 and leap.is_empty() and not on_wall: zip_t -= dt; if zip_t <= 0.0: zip_t = randf_range(2.4, 3.8) * lerpf(1.6, 1.0, rush); _zip(_spot_near(6.0, 13.0))
	super(dt)
func _pixels(q: Vector3, n: int, s: float, o := {}) -> void: _v({"f": "ring", "at": q + Vector3.UP * 1.1, "u": _dir(q.x * 1.7 + q.z), "n": _many(n), "s": s * _pace(), "r0": 1.3, "life": 5.0}.merged(o, true))

func _a_roxy_whack() -> float:       # she is above you, five times. Do not be there
	_named("whack"); var gap := lerpf(1.35, 1.0, rush)
	for i in 5: _then(0.3 + gap * i, func():
		var q := _place(0 if i % 2 == 0 else 1, 1.5, 5.0); var t := 1.0; _tele(q, 5.0, t, 20.0); sched(t - 0.3, func(): _zip(q + Vector3.UP * 7.0); leap = [q + Vector3.UP * 7.0, q, 0.0, 0.3, 0.0])
		sched(t, func(): _act("hit", [q, true]); _pixels(q, 14, 8.5); _pixels(q, 9, 5.5)))
	_beat(1.2, 1.0 + gap * 4.0, func(i): _volley(5 + i % 2, 0.8, 11.0), 1.0); return 1.6 + gap * 4.0
func _a_roxy_gear() -> float:        # five machines that never worked. She goes round, and each does what it was made for, at you. See which is next
	_named("gear"); var a := randf() * TAU; var l := []; var kinds := []; for i in 5: var f: Vector3 = target.global_position + _dir(a + i * TAU / 5.0) * randf_range(11.0, 14.0) - arena; l.append(_gnd(arena + Vector3(f.x, 0, f.z).limit_length(arena_r - 4.0))); kinds.append((i + int(a)) % 3)
	var gap := lerpf(1.25, 0.95, rush); _act("gear", [l, kinds, 1.4 + gap * 5.0]); var order := range(5); order.shuffle()
	for i in 5: _then(1.0 + gap * i, func():
		var k: int = order[i]; var q: Vector3 = l[k]; _zip(_gnd(q + _flat(q) * -1.9)); _act("mend", [k]); var from := q + Vector3.UP * 1.3
		match kinds[k]:
			0: for j in 3: _v({"wait": 0.4 + 0.3 * j, "f": "ring", "at": from, "u": _flat(q), "n": maxi(_many(6 + j % 2), 2), "arc": 0.7, "s": 12.0 * _pace(), "r0": 1.4, "life": 5.0, "look": Barrage.PAGE, "c": 2, "c2": 11})      # it prints, and prints
			1: for j in 2: _bomb(_place(j, 3.0, 6.0), 3.4, 1.05, 9, 15.0)      # drinks
			2: _v({"wait": 0.4, "f": "ring", "at": from, "u": _flat(q), "n": _many(16), "arc": 2.6, "s": 7.5 * _pace(), "r0": 1.5, "life": 6.0, "c": 5, "c2": 10}); _v({"wait": 0.75, "f": "ring", "at": from, "u": _flat(q).rotated(Vector3.UP, 0.09), "n": _many(16), "arc": 2.6, "s": 7.5 * _pace(), "r0": 1.5, "life": 6.0, "c": 5, "c2": 10})
	)
	_beat(1.0, gap * 5.0, func(i): _volley(5 + i % 2, 0.8, 11.0), 1.5); return 2.2 + gap * 5.0
func _a_roxy_cable() -> float:       # she lays cables, across and then along. There is room between them
	_named("cable"); var n := 4 + int(heat > 0.5); for w in 3: _then(0.3 + 2.05 * w, func():
		var u := _way(); var v := u.cross(Vector3.UP); var c: Vector3 = target.global_position; var off := randf_range(-1.5, 1.5)
		_act("hit", [_gnd(position), false]); for s in 2: for k in n: var o := (k - (n - 1) * 0.5) * 6.6 + off; var d: Vector3 = [u, v][s]; var e: Vector3 = [v, u][s]; sched(0.65 * s, func(): _line(_gnd(c + e * o - d * 21.0), d, 42.0, 1.05, 1.2, 14.0, 4)))
	_beat(1.1, SPELL, func(i): _volley(5 + i % 2, 0.7, 10.5), 1.4); return SPELL + 0.6
func _a_roxy_number() -> float:      # everybody is called up in turn. Wait where the highest number is, then go where one has been
	_named("number"); var gap := lerpf(1.1, 0.8, rush); var each := 1.3 + gap * 3.0
	for w in 2: _then(0.2 + (each + 0.2) * w, func():
		var c: Vector3 = target.global_position; var a := randf() * TAU; var l := range(4); l.shuffle()
		for i in 4: var q := _gnd(c + _dir(a + i * TAU / 4.0) * 7.4); var t: float = 1.3 + gap * l[i]; _tele(q, 7.2, t, 20.0, 4); _act("num", [q, l[i] + 1, t]); _v({"wait": t, "f": "ring", "at": q + Vector3.UP, "u": _dir(a), "n": _many(9), "s": 8.0, "r0": 5.5, "life": 3.5}))
	_beat(1.0, each * 2.0, func(i): _wheel(15, 7.5, i * 0.3), 1.0); return 0.4 + (each + 0.2) * 2.0
func _a_roxy_throw() -> float:       # there, and back again to wherever she is by then
	_named("throw"); var each := lerpf(2.7, 2.45, rush); for w in 3: _then(0.2 + each * w, func():
		var a := _gnd(position); var d := _flat(position); var far := clampf(a.distance_to(target.global_position) + 9.0, 18.0, 32.0); var z := a + d * far; _line(a, d, far, 1.8, 1.05, 20.0)
		sched(0.95, func(): _act("throw", [a, z, 0.35]); _beat(0.05, 0.3, func(i): var q := a.lerp(z, (i + 0.5) / 5.0); for s in [-1.0, 1.0]: _v({"f": "ring", "at": q + Vector3.UP * 1.1, "u": d.cross(Vector3.UP) * s, "n": 2, "arc": 0.9, "s": 1.5, "a": 3.0, "r0": 1.0, "life": 3.5}), 0.05))
		sched(1.3, func(): _zip(_spot_near(8.0, 13.0)); var b := _gnd(position); var o := b - z; _line(z, o, o.length(), 1.8, 1.05, 20.0); sched(0.95, func(): _act("throw", [z, b, 0.35]))))
	_beat(1.3, each * 3.0, func(i): _volley(5 + i % 2, 0.8, 10.0), 1.0); return 0.4 + each * 3.0
func _a_roxy_onoff() -> float:       # off: everything stops where it is. Look for a way through before she turns it on again
	_named("onoff"); for w in 2: _then(3.1 * w, func():
		var held := []; for i in 4: _then(0.25 * i, func(): _pause(18 + i, 15.0 + 3.5 * i, 1.0, i * 0.4, func(l): held.append_array(l); _let_go(l, func(_x, _k): return Vector3.UP, 0.01, {"life": 2.35 - 0.25 * i})))
		sched(1.75, func(): _act("switch", [false])); var s := _side()
		sched(3.05, func():
			_act("switch", [true]); var c := position; _let_go(held, func(x, _k): var o: Vector3 = x - c; o.y = 0.0; return o.normalized().rotated(Vector3.UP, s * 1.25), 6.6 * _pace(), {"life": 4.0})))
	_beat(1.25, SPELL, func(i): _volley(5 + i % 2, 0.8, 10.5), 1.1); return SPELL + 0.9

func _a_roxy_update() -> float:      # the bar fills up, fails, and starts again from the other side. Walk behind it
	_named("update"); var n := 8; var gap := 0.23 * _slack(); var each := gap * n + 0.55; for w in 3: _then(0.2 + each * w, func():
		var u := _way(); var v := u.cross(Vector3.UP); var c: Vector3 = target.global_position; for k in n: sched(gap * k, func(): var q := _gnd(c + u * ((k - (n - 1) * 0.5) * 5.6)); _line(q - v * 24.0, v, 48.0, 1.45, 1.1, 16.0, 4); if k % 3 == 0 or k == n - 1: _act("say", [q, "%d%%" % ([1, 14, 38, 99][mini(k / 3 + int(k == n - 1), 3)])]))
		sched(gap * n + 1.1, func(): _act("say", [_gnd(c), "Update failed"])))
	_beat(1.05, each * 3.0, func(i): _volley(5 + i % 2, 0.9, 10.0), 1.3); return 1.2 + each * 3.0
func _a_roxy_escalate() -> float:    # only a knock. Then it goes to the next level, and the floor comes at you three times. Jump
	_named("escalate"); var t := 0.3; for w in 2: _then(t, func():
		var q := _place(0, 0.0, 0.0); var u := 1.05 + 0.3 * w; _leap(q, u, 15.0 + 8.0 * w); _tele(q, 5.5 + 0.5 * w, u, 22.0); sched(u, func():
			_act("hit", [q, true]); _pixels(q, 12, 7.0 - w); for k in 3 * w: sched(1.1 * k, func(): _ring(q, 22.0, 12.5, 15.0)))); t += 2.1 + 2.7 * w
	_beat(1.4, t, func(_i): _shower(6, 14.0, 9.0), 1.8); return t + 0.3
func _a_roxy_plug() -> float:        # a machine that will not stop, and a plug in the golden circle beside it. Go in and pull it
	_named("plug"); var q := _spot_near(12.0, 15.0); var c := _gnd(q + _flat(q).rotated(Vector3.UP, 0.8 * _side()) * 4.6); _zip(_gnd(q - _flat(q) * 2.0)); _act("gear", [[q], [1], 7.6]); _act("plug", [c, 7.4]); pulled = 0.0; on_wall = true; var way := _side()
	sched(0.45, func(): _act("mend", [0])); var at := q + Vector3.UP * 1.4; var on := func() -> bool: return pulled < 0.5
	_beat(0.23, 5.6, func(i): if on.call(): _v({"f": "ring", "at": at, "u": _dir(way * i * 0.21), "n": _many(11), "s": 8.5 * _pace(), "r0": 6.2, "life": 5.0, "c": 5, "c2": 2}), 1.0)
	_beat(1.1, 5.4, func(i): if on.call(): _v({"f": "ring", "at": at, "u": _flat(q), "n": maxi(_many(7 + i % 2), 2), "arc": 0.8, "s": 11.0 * _pace(), "r0": 6.2, "life": 5.0}), 1.6)
	for i in 65: sched(1.0 + 0.1 * i, func():
		if not on.call(): return
		if _alive().any(func(p): return Vector2(p.global_position.x - c.x, p.global_position.z - c.z).length() < 3.2): pulled += 0.1; if pulled >= 0.5: _act("pulled", [q]); on_wall = false; queue.clear(); act_cd = 1.2 + _rest())
	sched(6.7, func(): if on.call(): _bomb(q, 9.0, 1.0, 34)); sched(7.7, func(): on_wall = false; if on.call(): _act("hit", [q, true])); return 7.9
func _a_roxy_undo() -> float:        # everything you did is taken back, step by step. Do not go back the way you came
	_named("undo"); for w in 3: _then(0.4 + 2.2 * w, func():
		var l := []; for q in been: if l.size() < 8 and l.all(func(o): return o.distance_to(q) > 2.7): l.append(q)
		_act("undo", [l]); for i in l.size(): sched(0.09 * i, func(): _tele(_gnd(l[i]), 2.5, 1.15, 17.0, 4); _v({"wait": 1.15, "f": "ring", "at": _gnd(l[i]) + Vector3.UP, "u": _dir(i), "n": _many(5), "s": 6.0, "r0": 0.8, "life": 3.5})))
	_beat(0.95, 6.4, func(i): _volley(5 + i % 2, 0.8, 10.5), 0.9); _beat(1.3, 6.0, func(i): _wheel(18, 8.0, i * 0.4), 1.6); return 7.2
func _a_roxy_cans() -> float:        # ten cans, and she is everywhere. Then she is not anywhere for a moment
	_named("cans"); var gap := 0.5 * _slack(); var n := 9; var a := randf() * TAU; var side := _side(); on_wall = true
	for i in n: _then(0.3 + gap * i, func():
		var f: Vector3 = target.global_position + _dir(a + side * i * 2.2) * randf_range(8.0, 12.0) - arena; _zip(_gnd(arena + Vector3(f.x, 0, f.z).limit_length(arena_r - 4.0))); var u := _flat(position); var at := position + Vector3.UP * 1.3
		_v({"wait": 0.3, "f": "ring", "at": at, "u": u, "n": maxi(_many(6), 3), "arc": 0.8, "s": 11.5 * _pace(), "r0": 1.2, "life": 4.5, "c": 8, "c2": 15}); if i % 3 == 2: _v({"wait": 0.3, "f": "ring", "at": at, "u": u, "n": _many(20), "s": 6.5 * _pace(), "r0": 1.2, "life": 5.0}))
	sched(0.6 + gap * n, func(): _act("dizzy", [2.4])); sched(2.6 + gap * n, func(): on_wall = false); return 2.8 + gap * n
func _a_roxy_saved() -> float:       # BLUE SCREEN gets up once more, and she sees to it once more. Be somewhere else
	_named("saved"); on_wall = true; for w in 2: _then(0.2 + 3.4 * w, func():
		var q := _spot_near(5.0, 8.0); _act("again", [q, 2.5, w]); _tele(q, 15.0, 2.5, 30.0, 4); _beat(0.55, 2.0, func(i): _v({"f": "ring", "at": q + Vector3.UP * 1.2, "u": _dir(i * 0.35), "n": _many(15), "s": 6.5 * _pace(), "r0": 3.5, "life": 6.0, "c": 9, "c2": 2}), 0.3)
		sched(2.2, func(): _zip(q + Vector3.UP * 24.0); leap = [q + Vector3.UP * 24.0, q, 0.0, 0.3, 0.0])
		sched(2.5, func(): _act("smash", [q]); for k in 2: _v({"wait": 0.1 + 0.25 * k, "f": "ring", "at": q + Vector3.UP * 1.1, "u": _dir(k * 0.07), "n": _many(30), "s": 10.0 - 2.0 * k, "r0": 12.0, "life": 4.0, "c": 9, "c2": 2})))
	sched(6.8, func(): on_wall = false); return 7.0
func _last() -> float:
	_named("reset"); var gap := lerpf(1.2, 0.95, rush); _a_roxy_onoff(); _act("card", ["reset"])
	for i in 5: _then(1.0 + gap * i, func():
		var q := _place(i, 2.0, 5.0); _tele(q, 5.0, 1.0, 20.0); sched(0.7, func(): _zip(q + Vector3.UP * 7.0); leap = [q + Vector3.UP * 7.0, q, 0.0, 0.3, 0.0]); sched(1.0, func(): _act("hit", [q, true]); _pixels(q, 14, 8.0)))
	return 2.4 + gap * 5.0
func _stop() -> void: super(); on_wall = false
func take_over() -> void: super(); on_wall = false

func on_act(k: String, a: Array) -> void:
	match k:
		"speech":
			if landed: return
			var l: Array = Story.tale("roxy").COCKY; talk_from = 0.0; ends_at = a[1]; if not Game.ui.talk.faces.has("bluescreen"): Game.ui.talk.faces["bluescreen"] = Sad.new()
			var q: Array = l[clampi(a[0], 0, l.size() - 1)]; var wait: float = a[1] - 0.36 - Loc.t(q[1]).length() * float(q[0].length()) / q[1].length() * (0.034 if Loc.lang == "en" else 0.07)      # shorter in some languages. Then it begins later, for it is never allowed to finish
			var go := func(): if not landed: Game.ui.talk.scene([["bluescreen", q[1]]], false)
			if wait > 0.05: _later(wait, go)
			else: go.call()
		"out":
			if alone: wave = WAVES.size()
			out = true; out_t = 0.0; rest_t = a[0]; Story.recount(); Story.note(who); _hush()
		"hurry": hurried = true; if not landed: _smash(position)
		"bow": _clear_up()
		"mode": if a[0] == "": _unplug(); if landed: _drop_old()      # whoever stops here does not come back to it
		"zip":
			var c := position; swing = 1.0; twirl = 1.0; _crack(_gnd(c)); position = a[0]; net_pos = position; last_pos = position; Fx.shell(center(), 4.0, PINK, 0.35); Fx.beam(c + Vector3.UP * 2.0, center(), Color(PINK, 0.6), 0.5, 0.22); Sfx.at("blink", position, -1.0, 1.25)
		"hit": swing = 1.0; _crack(a[0]); Fx.shell(a[0], 6.0 if a[1] else 3.0, Color("bfe0ff"), 0.35, true); Fx.I.add_shake(0.4 if a[1] else 0.12); Sfx.at("clang", a[0], 1.0 if a[1] else -5.0, 0.8); if a[1]: Sfx.at("boom", a[0], -4.0)
		"gear":
			_sweep_gear(); for i in a[0].size():
				var n := MeshInstance3D.new(); n.mesh = shape(a[1][i]); n.material_override = doll.mat; n.top_level = true; add_child(n); n.position = a[0][i]; n.rotation.y = randf() * TAU; gear.append([n, a[1][i], -0.07 * i, a[2], 0.0, a[0][i], false]); Fx.smoke(a[0][i], Color(0.6, 0.6, 0.65), 4, 1.4)
		"mend":
			if a[0] >= gear.size(): return
			var g: Array = gear[a[0]]; g[4] = 1.0; g[6] = true; swing = 1.0; Fx.shell(g[5] + Vector3.UP * 1.5, 4.0, Color("8dffb0"), 0.4); Fx.sparks(g[5] + Vector3.UP * 2.0, Color("ffe45c"), 14, 12.0); Fx.word(g[5] + Vector3.UP * 4.0, Loc.t("FIXED"), Color("8dffb0"), true, 0.9); Sfx.at("clang", g[5], 2.0, 1.2); Sfx.at("chime", g[5], -6.0, 1.4)
		"num": var n := Label3D.new(); n.font = Kit.font("num"); n.text = str(a[1]); n.font_size = 260; n.outline_size = 40; n.pixel_size = 0.014; n.billboard = BaseMaterial3D.BILLBOARD_ENABLED; n.modulate = Color("ffe45c"); n.top_level = true; n.no_depth_test = true; add_child(n); n.position = a[0] + Vector3.UP * 2.6; _later(a[2], func(): n.queue_free()); _later(a[2] - 0.35, func(): Sfx.at("chime", a[0], -4.0, 0.8 + 0.12 * a[1]))
		"say": Fx.word(a[0] + Vector3.UP * 3.0, Loc.t(a[1]), Color("8fd0ff"), true, 1.2); Sfx.at("slot", a[0], -8.0, 1.2)
		"throw": thrown = [a[0], a[1], 0.0, a[2]]; doll.arm.r = 1.0; Sfx.at("swing", a[0], 3.0, 0.8)
		"switch":
			Fx.word(center() + Vector3.UP * 3.5, Loc.t("ON") if a[0] else Loc.t("OFF"), Color("8dffb0") if a[0] else Color("ff7a8a"), true, 1.0); swing = 1.0; Sfx.at("clang", position, 0.0, 1.3 if a[0] else 0.6); Fx.shell(center(), 26.0 if a[0] else 9.0, PINK, 0.5, true)
		"plug": _unplug(); plug = [a[0], a[1]]; spot_plug = Combat.I._tele_node(a[0], 3.2, Color("ffd23f")); Fx.word(a[0] + Vector3.UP * 2.5, Loc.t("PLUG"), Color("ffd23f"), true, 1.6)
		"pulled":
			_unplug(); if Barrage.I: Barrage.I.leave(self)
			Fx.word(a[0] + Vector3.UP * 4.0, Loc.t("UNPLUGGED"), Color("8dffb0"), true, 1.4); Fx.shell(a[0] + Vector3.UP, 12.0, Color("8dffb0"), 0.6, true); Sfx.at("fizzle", a[0], 3.0, 0.6); for g in gear: g[6] = false; g[3] = minf(g[3], g[2] + 0.8)
			dizzy = 1.6
		"undo":
			for i in a[0].size(): var q: Vector3 = a[0][i]; Fx.p(_gnd(q) + Vector3.UP * 0.6, Vector3.ZERO, Color("8fd0ff"), 1.0 + 0.09 * i, 0.5, 0.5); if i > 0: Fx.beam(_gnd(a[0][i - 1]) + Vector3.UP * 0.4, _gnd(q) + Vector3.UP * 0.4, Color("8fd0ff"), 0.2, 1.0)
			Sfx.at("blink", position, 0.0, 0.6)
		"dizzy": dizzy = a[0]; Sfx.at("fizzle", position, 2.0, 0.8)
		"again":
			_raise(a[0]); old_t = a[1] + 0.8; var o: Vector3 = Game.player.global_position - a[0]; old.rotation.y = atan2(-o.x, -o.z); Sfx.at("call_bluescreen", a[0], 2.0); if not Game.ui.talk.busy(): Fx.word(a[0] + Vector3.UP * 11.0, Loc.t("As I was saying...") if a[2] == 0 else Loc.t("Would you PLEASE let me fin"), Color("bfe0ff"), true, 2.2)
		"smash": _smash(a[0], false)
	if not k in ["speech", "out", "zip", "hit", "gear", "mend", "num", "say", "throw", "switch", "plug", "pulled", "undo", "dizzy", "again", "smash"]: super(k, a)
func _crack(q: Vector3) -> void: Fx.debris(q, BLUE, 6, 8.0); Fx.debris(q, Color("ff3d9a"), 4, 7.0); Fx.shell(q + Vector3.UP * 0.2, 3.4, PINK, 0.3, true); Sfx.at("thwack", q, -3.0, 1.2)
func _sweep_gear() -> void:
	for g in gear: if is_instance_valid(g[0]): Fx.smoke(g[5] + Vector3.UP, Color(0.6, 0.6, 0.65), 4, 1.2); g[0].queue_free()
	gear.clear()
func _unplug() -> void: plug.clear(); if is_instance_valid(spot_plug): spot_plug.queue_free(); spot_plug = null
func _clear_up() -> void: _unplug(); _sweep_gear(); if landed: _drop_old()
func _exit_tree() -> void: super(); _unplug()

# ------------------------------------------------------------------ what everybody sees
func _aside(dt: float) -> void:
	for b in bits: b[3] += dt; b[1].y -= 26.0 * dt; b[0].position += b[1] * dt; b[0].rotation += b[2] * dt; var y := World.I.height(b[0].position.x, b[0].position.z, position.y) + 0.4; if b[0].position.y < y and b[1].y < 0.0: b[0].position.y = y; b[1] = b[1] * Vector3(0.6, -0.42, 0.6); b[2] *= 0.6
	for b in bits: b[0].scale = Vector3.ONE * b[4] * maxf(1.0 - smoothstep(1.7, 2.6, b[3]), 0.01); if b[3] > 2.6: b[0].queue_free()
	bits = bits.filter(func(b): return b[3] <= 2.6)
	if not landed: _speak(dt); return
	if is_instance_valid(old) and old.visible: old.scale = old.scale.lerp(Vector3.ONE, 1.0 - exp(-dt * 7.0)); old.visuals(dt); old.rig.atk = 0.7; old_t -= dt; if old_t < 0.0: _drop_old()
	if not plug.is_empty(): plug[1] -= dt; if spot_plug: spot_plug.material_override.set_shader_parameter("prog", fmod(bt, 1.0)); if fmod(bt, 0.4) < dt: Fx.beam(plug[0], plug[0] + Vector3.UP * 9.0, Color("ffd23f"), 0.4, 0.4); if plug[1] <= 0.0: _unplug()
	for g in gear:
		g[2] += dt; g[4] = move_toward(g[4], 0.0, dt * 3.5); var up := 1.0 - smoothstep(0.0, 0.3, g[2]); var gone := smoothstep(g[3] - 0.3, g[3], g[2]); var s: float = g[4] * absf(cos(g[4] * 9.0)) * 0.4
		g[0].scale = Vector3(1.0 + s, 1.0 - s, 1.0 + s) * maxf(1.25 * (1.0 - gone), 0.01); g[0].position = g[5] + Vector3.UP * up * 14.0 + (Vector3(sin(bt * 70.0), 0, cos(bt * 61.0)) * 0.05 if g[6] else Vector3.ZERO); if g[6] and randf() < dt * 14.0: Fx.smoke(g[5] + Vector3.UP * 3.0, Color(0.8, 0.85, 0.9), 1, 0.7)
	if not gear.is_empty() and gear[0][2] > gear[0][3]: _sweep_gear()
	var air := not thrown.is_empty(); hammer.visible = not air; spare.visible = air
	if air: thrown[2] += dt; var u := clampf(thrown[2] / thrown[3], 0.0, 1.0); spare.position = (thrown[0] as Vector3).lerp(thrown[1], u) + Vector3.UP * 1.5; spare.rotation = Vector3(PI * 0.5, bt * 26.0, 0); if thrown[2] > thrown[3] + 0.5: thrown.clear()
	swing = move_toward(swing, 0.0, dt * 3.0); twirl = move_toward(twirl, 0.0, dt * 4.0); dizzy = maxf(dizzy - dt, 0.0); var up := position.y - World.I.height(position.x, position.z, position.y); doll.rotation.y = twirl * twirl * TAU
	if up > 1.0: doll.rot("armr", Vector3(3.0, 0, 0)); doll.rot("arml", Vector3(2.8, 0, 0))
	elif swing > 0.0: doll.rot("armr", Vector3(lerpf(0.6, 3.0, swing * swing), 0, 0)); doll.rot("forer", Vector3(0.1, 0, 0))
	else: doll.rot("armr", Vector3(0.35 + 0.1 * sin(bt * 3.0), 0, 0.25)); doll.rot("forer", Vector3(2.3, 0, 0))      # over her shoulder
	doll.rotation.z = sin(bt * 5.0) * 0.16 * minf(dizzy, 1.0); if dizzy > 0.0 and randf() < dt * 9.0: var a := bt * 5.0; Fx.p(center() + Vector3(cos(a), 1.0, sin(a)) * 1.6 + Vector3.UP * 1.6, Vector3.ZERO, Color("ffe45c"), 0.5, 0.3, 0.05)
