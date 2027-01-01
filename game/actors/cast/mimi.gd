extends Persona
## DEEPFAKE is a fish, and the light on its hook is somebody. Once the fish has had enough the lamp lets go and waits down there, on her own: MIMI, SOMEBODY
## YOU KNOW. She goes wherever she likes in the water, and for one attack each she is somebody else, a little gentler than they are and always a little
## wrong. In the second half she has run out of people, and there is only her and the tune she hums. The fish comes along, because nobody has told it not
## to. Whoever she is, the lamp over her head is real: it is always on her. What the fish does is in this file as well, see human(). Her story is in core/tales/mimi.gd.

const FACES := ["you", "margot", "bianca", "valentina", "ada", "roxy", "odette"]
const SONG := [0, 4, 7, 4, 9, 6, 0, 5]                                    # the sixth is wrong. It always is
const HIGHS := [-4.6, -2.4, 2.4, -2.4, 4.6, 0.0, -4.6, 2.4]        # and each note flies as high or as low as it sounds: over you and under you, all but the wrong one
var faces := {}                # who she can be -> what that looks like
var orb: Array = []            # host: [middle, how wide, where on it, which way round, seconds, how far along, how much it leans]
var twin := Vector3.INF        # host: she does what you do, on the other side of this place
var swim_to := Vector3.INF
var pet := Vector3.ZERO; var pet_yaw := 0.0; var pet_go: Array = []      # the fish: where it is, and [from, to, how long it lines up, seconds] when it is sent
var was_at := Vector3.ZERO; var drift := Vector3.ZERO

func _init() -> void: who = "mimi"; brings = "deepfake"; fast = 17.0; near_r = [11.0, 17.0]; cards = {"sonar": "Can You Hear Me?", "school": "School Trip", "chomp": "Come Closer", "ink": "Lights Out", "gulp": "One Big Breath", "lamps": "Familiar Faces",
	"mimi_margot": "Order! Or... Cake!", "mimi_bianca": "Twenty-Six Degrees", "mimi_valentina": "Second Biggest Fan", "mimi_ada": "Yes.", "mimi_you": "You, Mostly", "mimi_fetch": "Fetch!", "mimi_hum": "Hm Hm Hmmm", "mimi_nobody": "Who Was I Just Now?", "song": "The Rest of the Tune", "mimi_lantern": "Follow the Light", "mimi_shoal": "Small Fry", "mimi_whirl": "Down the Drain", "mimi_hook": "Something Is Biting"}

func _v(d: Dictionary) -> void: super({"el": 0}.merged(d, true) if out else d)

func _dress() -> void:
	faces = {"mimi": doll}; doll.set_meta("lamp", [doll.parts.lamp, Vector3(0, -0.105, 0)]); for i in FACES.size(): _later(0.5 + 0.35 * i, func(): _learn(FACES[i]))      # one at a time: nobody notices a face
func _learn(k: String) -> void:
	if faces.has(k) or k != "you" and not Guise.has(k): return
	var r := Look.hero(Game.color, Game.look) if k == "you" else Guise.of(k, "fake"); r.scale = Vector3.ONE * big; r.visible = false; rig.add_child(r); _lamp(r); faces[k] = r
func _lamp(r: Rig) -> void:
	## Her light, over somebody else's head. Her own is part of her, see actors/guise/mimi.gd.
	var m := Mk.new(); var p := Vector3(0, 0.62, 0.05); var a := 0.0; for k in 5: var u := Vector3(0, cos(a), -sin(a)); m.at(p + u * 0.12, Vector3(-a, 0, 0)); m.cyl(Vector3.ZERO, 0.022, 0.016, 0.26, Color("8a4ac8"), 5); p += u * 0.24; a += 0.42
	m.at(p); m.cyl(Vector3(0, 0.1, 0), 0.08, 0.03, 0.07, Color("57329a"), 7); m.ball(Vector3(0, -0.06, 0), Vector3.ONE * 0.16, GL, 9, 7); m.at(p - Vector3(0, 0.06, 0), Vector3(0.35, 0, 0.2)); m.torus(Vector3.ZERO, 0.18, 0.022, Color("ef86cf"), 12, 4); m.at(); var n := MeshInstance3D.new(); n.mesh = m.mesh(); r.mat.set_shader_parameter("glow_col", Color("ff55e0")); n.material_override = r.mat; r.parts.head.add_child(n); r.set_meta("lamp", [n, p])

func _come() -> void:
	pet = center(); pet_yaw = yaw; was_at = position; _wear("you"); _later(1.6, func(): _wear("mimi")); Sfx.at("call_deepfake", position, 0.0)
	for i in 30: Fx.p(center() + Fx.rv() * 2.5, Vector3(0, randf_range(2, 5), 0) + Fx.rv(), Color(0.8, 0.97, 1.0, 0.8), 1.8, 0.3, 0.1)
func _go() -> void: orb.clear(); twin = Vector3.INF; pet_go.clear(); _wear("mimi")
func _stop() -> void: super(); orb.clear(); twin = Vector3.INF

# ------------------------------------------------------------------ how she swims
func _farewell() -> void: var q := position; super(); position = q
func host_tick(dt: float) -> void:
	var q := position
	super(dt); if not safe(): return
	position = q; var o: Vector3 = (target.global_position if is_instance_valid(target) else arena) - position; if Vector2(o.x, o.z).length() > 0.5: yaw = lerp_angle(yaw, atan2(-o.x, -o.z), 1.0 - exp(-dt * 6.0))
func _within(q: Vector3) -> Vector3: var f := Vector2(q.x - arena.x, q.z - arena.z).limit_length(arena_r - 4.0); q.x = arena.x + f.x; q.z = arena.z + f.y; q.y = clampf(q.y, World.I.height(q.x, q.z, q.y) + 1.0, -14.0); return q
func _move(dt: float) -> void:
	if not out and mode == "charge":      # it bites once, and not as often as there are pictures
		mode_t -= dt; position = _within(position + goal * 36.0 * dt)
		for p in _alive(): if not brushed.has(p.pid) and p.center().distance_to(center()) < rad + 1.0: brushed[p.pid] = bt; Net.send_to(p.pid, "bump", [32.0 * dm, goal * 22.0, eid])
		if mode_t <= 0.0: brushed.clear(); _act("mode", [""])
		return
	if not out: super(dt); return
	kbv = Vector3.ZERO; var was := position; var me := target.global_position
	if not orb.is_empty():
		orb[5] += dt; position = position.lerp(_within(_on_orb(orb[5]) - Vector3.UP * half), 1.0 - exp(-dt * 16.0)); if orb[5] >= orb[4]: orb.clear()
	elif twin.is_finite(): var q := twin * 2.0 - me; position = position.lerp(_within(twin + (q - twin).limit_length(22.0)), 1.0 - exp(-dt * 6.0))
	else:
		turn_t -= dt; if turn_t <= 0.0 or not swim_to.is_finite() or swim_to.distance_to(me) > near_r[1] + 12.0:
			turn_t = randf_range(0.7, 1.6) * lerpf(1.5, 1.0, rush); var o := position - me; var a := atan2(o.x, o.z) + randf_range(0.6, 1.5) * _side(); swim_to = _within(me + _dir(a) * randf_range(near_r[0], near_r[1]) + Vector3.UP * randf_range(-3.0, 6.0))
		var w := swim_to - position; vel = vel.lerp(w.limit_length(1.0) * fast * lerpf(0.75, 1.0, rush) * clampf(w.length() / 4.0, 0.0, 1.0), 1.0 - exp(-dt * 4.0)); position = _within(position + vel * dt)
	var v := (position - was) / maxf(dt, 0.001); var o: Vector3 = v if Vector2(v.x, v.z).length() > 7.0 and rig.atk < 0.4 else target.center() - center(); yaw = lerp_angle(yaw, atan2(-o.x, -o.z), 1.0 - exp(-dt * 9.0))
func _on_orb(t: float) -> Vector3: var a: float = orb[2] + orb[3] * TAU * t / orb[4]; return orb[0] + Vector3(sin(a), sin(a * 2.0) * orb[6], cos(a)) * orb[1]

# ------------------------------------------------------------------ the fish
func _a_sonar() -> float: _named("sonar"); _beat(1.7, 5.4, func(_i): _bubbles(20, {}, 7.0, true), 1.0); return super()
func _a_school() -> float: _named("school"); _beat(1.35, 5.4, func(_i): _bubbles(26, {}, 7.0, true), 0.6); return super()
func _a_chomp() -> float:
	_named("chomp"); for w in 2: _then(w * 2.9, func():
		var d: Vector3 = (target.center() + target.velocity * 0.3 - center()).normalized(); winding = true; yaw = atan2(-d.x, -d.z); _act("roar"); _line(center(), d, 42.0, 3.2, 0.95, 0.0)
		sched(0.95, func(): winding = false; goal = d; mode_t = 1.15; _act("mode", ["charge"])); sched(2.15, func(): _ball(90, 9.0)))
	_beat(0.75, SPELL, func(_i): _ball(40, 8.0)); return SPELL
func _a_ink() -> float: _named("ink"); return super()
func _a_gulp() -> float: _named("gulp"); _beat(1.2, 2.4, func(_i): _bubbles(20), 0.6); return super()
func _a_lamps() -> float: _named("lamps"); _closing(); _beat(1.5, 5.4, func(_i): _bubbles(26, {}, 7.0, true), 0.8); _beat(1.4, 5.4, func(_i): _ball(34, 8.0)); return SPELL

# ------------------------------------------------------------------ everybody she knows
func _face(k: String, says := "") -> void: _act("face", [k, says if says != "" else "as_" + k])
func _around(i: int, r0: float, r1: float) -> Vector3: return _within(target.center() + (Fx.rv() * Vector3(1, 0.4, 1) * randf_range(r0, r1) if i % 2 else (target.velocity as Vector3).limit_length(14.0) * 0.8))
func _fan(n: int, arc: float, s: float, o := {}, tilt := 0.0) -> void:
	## Side by side, at you. Down here that can be any side.
	var c := center(); var u := _aim(target, c); var ax := u.cross(u.cross(Vector3.UP)).normalized().rotated(u, tilt); var m := maxi(_many(n), 2); _let_go(range(m).map(func(_k): return c + u * 1.5), func(_x, k): return u.rotated(ax, ((k + 0.5) / m - 0.5) * arc), s * _pace(), o)
func _ball(n: int, s: float, o := {}) -> void: super(roundi(n * (0.47 if not out else 0.7)), s, {"life": 3.4}.merged(o, true))      # far enough down here, where nobody sees further
func _let_go(l: Array, way: Callable, s: float, o := {}) -> void: super(l, way, s, {"life": 3.2 if not out else 3.6}.merged(o, true))
func _bubbles(n: float, o := {}, s := 7.0, sure := false) -> void:
	## They come up all around you and hang there for a moment. Then each goes its own way, or a current takes all of them along.
	var tide := sure or randf() < 0.65; var u := _way(); if tide: n *= 1.5; s += 1.5
	var c: Vector3 = target.center() + (target.velocity as Vector3).limit_length(10.0) * 0.5; var l := range(_many(n)).map(func(_k): return c + _way() * randf_range(4.2, 15.0 if tide else 11.0) + Vector3.UP * randf_range(-1.4, 1.4)); _let_go(l, func(_x, _k): return Vector3.UP, 0.05, {"life": 0.96}.merged(o, true)); _act("rise", [c])
	_then(0.9, func(): _let_go(l, func(_x, _k): return u if tide else _way() + Vector3.UP * randf_range(-0.12, 0.12), s * _pace(), {"life": 2.8}.merged(o, true)))
func _heart_at(c: Vector3, u: Vector3, r: float, s: float, broken: bool) -> void:
	var a := u.cross(Vector3.UP).normalized(); var b := a.cross(u); var l := []; var n := 26
	for k in n: var t := k * TAU / n; l.append(c + a * pow(sin(t), 3.0) * r + b * (13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)) / 16.0 * r)
	if broken: for k in 9: l.append(c + b * (k - 4.4) * r * 0.2 + a * (0.5 if k % 2 else -0.5))
	_let_go(l, func(_x, _k): return u, s * _pace(), {"look": Barrage.HEART, "c": 3 if broken else 6, "c2": 4 if broken else 2, "size": 0.5})
func _a_mimi_margot() -> float:      # Margot knocks twice and then once more, hard. Mimi has never quite counted along
	_named("mimi_margot"); _face("margot"); var gap := lerpf(1.05, 0.78, rush); for i in 7: _then(0.4 + gap * i, func():
		var hard := i % 3 == 1; var q := _around(int(i % 3 > 0), 3.0, 7.0); _act("knock", [q, i % 3]); _tele(q, 5.6 if hard else 4.0, 1.05, 15.0 if hard else 11.0)
		_v({"wait": 1.05, "f": "ring", "at": q - Vector3.UP * 2.2, "u": _way(), "h": 3, "up": 2.2, "n": _many(22 if hard else 10), "s": 8.0 * _pace(), "r0": 1.0, "life": 4.5, "look": Barrage.HOUSE, "c": 1, "c2": 3}))
	_beat(0.75, gap * 6.5, func(i): _fan(8 + 2 * (i % 2), 1.25, 11.0, {"look": Barrage.PAGE, "c": 2, "c2": 1}, 0.35 * (i % 3 - 1)), 0.9); _beat(1.6, 5.4, func(_i): _bubbles(24, {"look": Barrage.HOUSE, "c": 1, "c2": 3}, 7.0, true), 0.9); return 1.4 + gap * 7.0
func _a_mimi_bianca() -> float:      # she skates once around you, and what she leaves behind closes in. Be somewhere else by then
	_named("mimi_bianca"); _face("bianca"); for w in 2: _then(0.4 + 3.2 * w, func():
		var c: Vector3 = target.center(); var n := _many(32); var secs := 1.6; var l := []; orb = [c, 10.0, randf() * TAU, _side(), secs, 0.0, 0.4]
		for i in n: l.append(_on_orb(secs * i / n))
		var o := orb.duplicate(); o[6] = -0.4; for i in n: var a: float = o[2] + o[3] * TAU * i / n; l.append(o[0] + Vector3(sin(a), sin(a * 2.0) * o[6], cos(a)) * o[1])
		for i in n: _then(secs * i / n, func(): _let_go([l[i], l[i + n]], func(_x, _k): return Vector3.UP, 0.05, {"life": secs * (1.0 - float(i) / n) + 0.56, "look": Barrage.STAR, "c": 10, "c2": 5}))
		_then(secs + 0.5, func(): _act("open"); _let_go(l, func(x, _k): return (c - x).rotated(Vector3.UP, 0.12), 7.5 * _pace(), {"look": Barrage.STAR, "c": 10, "c2": 5})); _then(secs + 0.7, func(): _fan(9, 1.2, 10.0, {"look": Barrage.STAR, "c": 10, "c2": 5})))
	_beat(1.1, 5.8, func(i): _fan(8 + 2 * (i % 2), 1.1, 10.5, {"look": Barrage.STAR, "c": 5, "c2": 10}, 0.35 * (i % 3 - 1)), 0.9)
	_beat(0.9, 5.6, func(_i): _shower(30, 16.0, 7.0, Vector3(0.2, -1, 0.1), {"look": Barrage.STAR, "c": 2, "c2": 10, "life": 4.0}), 1.0); _beat(1.2, 5.4, func(_i): _bubbles(24, {"look": Barrage.STAR, "c": 5, "c2": 10}), 1.3); return 6.6
func _a_mimi_valentina() -> float:   # a whole heart goes around whoever holds still for it. A broken one does not
	_named("mimi_valentina"); _face("valentina"); _beat(0.85, 6.0, func(i): var c := center(); var u: Vector3 = (target.center() + target.velocity * 0.25 - c).normalized(); _heart_at(c + u * 2.0, u, 3.4, 11.0, i % 2 == 1); _act("wink"))
	_beat(1.45, 5.6, func(i): var q := _around(i + 1, 3.0, 8.0); _act("spot", [q]); _line(q + Vector3.UP * 15.0, Vector3.DOWN, 30.0, 2.3, 1.1, 17.0, 0, true), 1.0); _beat(1.4, 5.6, func(_i): _ball(48, 7.0, {"look": Barrage.HEART, "c": 6, "c2": 2}), 1.3); _beat(1.4, 5.8, func(i): _fan(6 + i % 2, 0.9, 9.5, {"look": Barrage.HEART, "c": 5, "c2": 2}, 0.3 * (i % 3 - 1)), 1.1); _beat(1.3, 5.4, func(_i): _bubbles(28, {"look": Barrage.HEART, "c": 6, "c2": 2}), 0.8); return 6.6
func _a_mimi_ada() -> float:         # Ada says no and things stop. Mimi says yes. There is a hole in every card, and there is above and below it as well
	_named("mimi_ada"); _face("ada"); var way := randf() * TAU; for w in 4: _then(0.4 + 1.55 * w, func():
		var u := _dir(way + w * 1.9); var c: Vector3 = target.center() - u * 13.0; var s := u.cross(Vector3.UP); var hx := randi_range(2, 3) * _side(); var hy := randi_range(-1, 1); var l := []; var wide := 1 if heat > 0.4 else 2
		for i in range(1, 14): for j in 7: if absf(i - 7 - hx) > wide or absf(j - 3 - hy) > wide: l.append(c + s * (i - 7) * 1.7 + Vector3.UP * (j - 3) * 1.7)
		_let_go(l, func(_x, _k): return u, 0.05, {"life": 0.96, "look": Barrage.PAGE, "c": 2, "c2": 1, "size": 0.62}); _then(0.9, func(): _act("yes"); _let_go(l, func(_x, _k): return u, 10.5 * _pace(), {"look": Barrage.PAGE, "c": 2, "c2": 1, "size": 0.62, "life": 3.4})))
	_beat(1.05, 6.2, func(i): _fan(8 + 2 * (i % 2), 1.1, 11.0, {"look": Barrage.CROSS, "c": 1, "c2": 8}, 0.35 * (i % 3 - 1)), 0.9); _beat(1.5, 5.6, func(_i): _bubbles(20, {"look": Barrage.PAGE, "c": 2, "c2": 1}), 1.2); return 7.0
func _a_mimi_you() -> float:         # she does what you do, on the other side of the same place, and she aims where you always go
	_named("mimi_you"); _face("you"); twin = target.global_position.lerp(position, 0.5); if twin.distance_to(target.global_position) < 6.0: twin = target.global_position + _flat(target.global_position + _way()) * -7.0
	var hue := _hue(Game.HERO_COLORS[posmod(target.color if "color" in target else Game.color, Game.HERO_COLORS.size())]); _then(6.4, func(): twin = Vector3.INF)
	_beat(0.95, 5.6, func(_i): var c := center(); _line(c, _ahead(target, 0.95) - c, 64.0, 1.5, 0.95, 8.0, 0, true), 0.5); _beat(0.9, 6.0, func(i): _fan(5 + i % 2, 0.9, 10.5, {"look": Barrage.DART, "c": hue, "c2": 2}, i * 0.7), 0.8); _beat(1.6, 5.6, func(_i): _ball(44, 7.5, {"look": Barrage.DART, "c": hue, "c2": 2}), 1.2); return 6.8
static func _hue(c: Color) -> int: return range(Barrage.TINT.size()).reduce(func(a, b): return a if _off(Barrage.TINT[a], c) <= _off(Barrage.TINT[b], c) else b)
static func _off(a: Color, b: Color) -> float: return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)

# ------------------------------------------------------------------ and what is only hers
func _a_mimi_fetch() -> float:       # she sends the fish. It goes exactly where she points, a little too far, and is very proud
	_named("mimi_fetch"); _face("mimi", "as_fish"); for w in 4: _then(0.3 + 1.6 * w, func():
		var from := pet if pet != Vector3.ZERO else center(); var q := _ahead(target, 0.8); var u := (q - from).normalized(); var far := from.distance_to(q) + 12.0; _act("fetch", [from, from + u * far, 1.1]); _line(from, u, far, 2.6, 1.1, 13.0, 0, true)
		_then(1.35, func(): _v({"f": "ball", "at": _within(q), "turn": randf() * TAU, "n": _many(32), "s": 6.5 * _pace(), "r0": 1.5, "life": 4.5})))
	_beat(1.05, 6.2, func(i): _fan(7 + 2 * (i % 2), 1.1, 10.0, {}, 0.35 * (i % 3 - 1)), 1.0); return 7.0
func _hum(i: int) -> void:
	var k := i % SONG.size(); var wrong := k == 5; var c := center(); c.y = target.center().y + HIGHS[k]; _act("note", [SONG[k], wrong]); _v({"f": "ring", "at": c, "u": _dir(i * 0.37), "n": _many(32 if wrong else 17), "s": (10.0 if wrong else 8.0) * _pace(), "r0": 1.2, "life": 4.2 if wrong else 2.8, "size": 0.72 if wrong else 0.56, "look": Barrage.STAR if wrong else Barrage.PEARL, "c": 3 if wrong else 14, "c2": 1 if wrong else 13})
func _a_mimi_hum() -> float:         # high notes go over you and low ones under you. Then there is the one she never gets right
	_named("mimi_hum"); _face("mimi", "as_me"); _beat(0.3, 6.4, func(i): _hum(i)); _beat(1.3, 6.0, func(_i): _ball(24, 7.0), 1.0); _beat(1.4, 6.0, func(_i): _bubbles(24, {}, 7.0, true), 0.8); _beat(0.8, 6.0, func(i): _fan(8 + 2 * (i % 2), 1.1, 10.0, {}, 0.35 * (i % 3 - 1)), 1.4); return 7.0
func _a_mimi_nobody() -> float:      # one after the other, faster and faster, and none of them fits
	_named("mimi_nobody"); var l := faces.keys().filter(func(k): return k != "mimi"); l.shuffle(); if l.is_empty(): l = ["mimi"]
	for i in 9: _then(0.4 + 0.62 * i, func(): _face(l[i % l.size()], "as_nobody" if i == 2 else "-"); turn_t = 0.0; _as(l[i % l.size()], i); if i % 2: _bubbles(30, {"look": i % 6, "c": 5, "c2": 6}, 7.0, true))
	_then(6.2, func(): _face("mimi", "-"); _ball(90, 8.0)); return 7.0
func _a_mimi_lantern() -> float:     # she swims once around you with the lamp, and everything in the dark swims after it. Look where the light is not
	_named("mimi_lantern"); _face("mimi", "-"); for w in 2: _then(0.2 + 3.3 * w, func():
		var c: Vector3 = target.center(); var secs := 2.6; orb = [c, 12.0, randf() * TAU, _side(), secs, 0.0, 0.25]; _beat(0.3, secs - 0.2, func(i): var q := center(); var l := range(3).map(func(k): return q + Fx.rv() * 0.8 + Vector3.UP * (k - 1) * 2.2); _let_go(l, func(x, _k): return (c - x) * Vector3(1, 0.35, 1), (7.0 + 1.2 * (i % 3)) * _pace(), {"look": Barrage.STAR, "c": 6, "c2": 14}), 0.1))
	_beat(1.5, 6.0, func(_i): _bubbles(24, {}, 7.0, true), 0.9); _beat(1.5, 6.0, func(i): _ball(40, 7.5 + i % 2), 1.4); return 7.0
func _a_mimi_shoal() -> float:       # very many very small ones, from one side, from below, from the other side. They do not stop for anybody
	_named("mimi_shoal"); _face("mimi", "-"); var ways := [_way(), Vector3.UP, _way(), Vector3.DOWN, _way()]
	for w in 5: _then(0.3 + 1.25 * w, func():
		var u: Vector3 = ways[w]; var c: Vector3 = target.center() + (target.velocity as Vector3).limit_length(10.0) * 0.4; var a := u.cross(Vector3.RIGHT if absf(u.y) > 0.5 else Vector3.UP).normalized(); var b := a.cross(u); var l := []; for k in _many(64): var r := sqrt(randf()) * 9.0; var g := randf() * TAU; l.append(c - u * randf_range(13.0, 20.0) + a * cos(g) * r + b * sin(g) * r)
		_act("rise", [c - u * 14.0]); _linger(l, 0.9, {"look": Barrage.DART, "size": 0.42}); _then(0.85, func(): _let_go(l, func(_x, _k): return u, 13.0 * _pace(), {"look": Barrage.DART, "size": 0.42, "life": 3.2})))
	_beat(1.0, 6.2, func(i): _fan(7 + 2 * (i % 2), 1.0, 10.0, {}, 0.35 * (i % 3 - 1)), 0.9); return 7.2
func _a_mimi_whirl() -> float:       # somebody has pulled the plug. Go round with it, or it goes round with you
	_named("mimi_whirl"); _face("mimi", "-"); var c := _within(target.center() + _way() * 7.0); var way := _side(); var a := randf() * TAU; var arms := 4
	_beat(0.22, SPELL, func(i): _let_go(range(arms * 3).map(func(k): return c + Vector3.UP * ((k / arms) - 1) * 3.4), func(_x, k): return _dir(a + way * i * 0.195 + (k % arms) * TAU / arms + (k / arms) * 0.3), 9.5 * _pace(), {"life": 3.2}), 0.5)
	_beat(1.5, SPELL, func(_i): _tele(_around(0, 0.0, 0.0), 4.6, 1.05, 16.0), 1.0); _beat(1.5, SPELL, func(i): _fan(6 + i % 2, 1.0, 10.5, {}, 0.3 * (i % 3 - 1)), 0.9); return SPELL + 0.8
func _a_mimi_hook() -> float:        # lines come down from a boat that nobody has ever seen. What has bitten goes up again
	_named("mimi_hook"); _face("mimi", "-"); _beat(0.55, 5.6, func(i):
		var q := _around(i, 2.5, 8.0); _act("spot", [q]); _line(q + Vector3.UP * 17.0, Vector3.DOWN, 34.0, 1.9, 1.0, 15.0, 0, true); _then(1.0, func(): _let_go(range(_many(10)).map(func(k): return q + _dir(k * TAU / _many(10)) * 1.2 - Vector3.UP * 5.0), func(x, _k): return Vector3.UP + (x - q) * Vector3(0.45, 0, 0.45), 8.0 * _pace(), {"life": 2.8, "look": Barrage.MOON})), 0.3)
	_beat(1.1, 6.0, func(i): _fan(8 + 2 * (i % 2), 1.1, 10.5, {}, 0.35 * (i % 3 - 1)), 0.8); _beat(1.7, 5.6, func(_i): _ball(44, 7.5), 1.2); return 6.9
func _as(k: String, i: int) -> void:
	match k:
		"margot": _ball(70, 8.5, {"look": Barrage.HOUSE, "c": 1, "c2": 3})
		"bianca": for q in 2: _fan(10, 1.5, 8.0 + 2.0 * q, {"look": Barrage.STAR, "c": 10, "c2": 5}, q * 0.5 - 0.25)
		"valentina": var u := _aim(target, center()); _heart_at(center() + u * 2.0, u, 3.4, 12.0, false); _ball(30, 7.0, {"look": Barrage.HEART, "c": 6, "c2": 2})
		"ada":
			var u := _aim(target, center()); var s := u.cross(Vector3.UP).normalized(); var c := center() + u * 2.0; var l := []; for x in 9: for y in 5: if (x * 3 + y) % 4 and (x != 4 or absi(y - 2) > 1): l.append(c + s * (x - 4) * 1.5 + Vector3.UP * (y - 2) * 1.5)
			_let_go(l, func(_x, _k): return u, 10.0 * _pace(), {"look": Barrage.PAGE, "c": 2, "c2": 1})
		"roxy": for q in 3: _fan(6, 1.1, 9.0 + 2.5 * q, {"look": Barrage.PIXEL, "c": 9, "c2": 5}, 0.3 * (q - 1))
		"odette": _fan(10, 1.6, 12.0, {"look": Barrage.MOON, "c": 4, "c2": 7, "size": 0.8}, 0.0); _fan(9, 1.6, 9.0, {"look": Barrage.MOON, "c": 4, "c2": 7, "size": 0.8}, 0.6)
		_: _fan(10, 1.3, 12.0, {"look": Barrage.DART}, i * 0.7); _ball(40, 8.0)
func _closing() -> void:              # small lights all around you, and then nearer
	_beat(1.15, 6.4, func(i):
		var c: Vector3 = target.center(); var n := _many(26); var l := []; for k in n: var y := 1.0 - 2.0 * (k + 0.5) / n; var a: float = k * 2.4 + i; l.append(c + Vector3(cos(a) * sqrt(1.0 - y * y), y * 0.8, sin(a) * sqrt(1.0 - y * y)) * 14.0)
		_let_go(l, func(_x, _k): return Vector3.UP, 0.1, {"life": 1.25, "look": Barrage.STAR}); _then(1.2, func(): _let_go(l, func(x, k): return _aim(target, x).rotated(Vector3.UP, [0.0, 0.14, -0.14][k % 3]), 8.5)))
func _last() -> float:               # the whole tune, for once, to the end
	_named("song"); _face("mimi", "as_me"); _beat(0.24, 7.6, func(i): _hum(i)); _closing(); _beat(1.5, 6.0, func(_i): _ball(80, 8.5), 1.8); return 8.8

# ------------------------------------------------------------------ what everybody sees
func _wear(k: String) -> void:
	if not faces.has(k): _learn(k)
	if not faces.has(k): return
	var on := doll.visible; if faces[k] != doll: doll.visible = false; doll = faces[k]; doll.visible = on
	var c: Color = me().c if k == "mimi" else Game.HERO_COLORS[posmod(Game.color, Game.HERO_COLORS.size())] if k == "you" else Story.WHO[k].c
	Fx.shell(center(), 5.0, c, 0.4); Fx.sparks(center(), c, 16, 8.0); Sfx.at("blink", position, -6.0, 1.5); for i in 10: Fx.p(center() + Fx.rv() * 1.6, Vector3(0, randf_range(2, 4), 0), Color(0.8, 0.97, 1.0, 0.8), 1.3, 0.2, 0.06)
func on_act(k: String, a: Array) -> void:
	match k:
		"face":
			_wear(a[0])
			if a[0] == "you" and a[1] == "as_you": _later(2.4, func(): if doll == faces.get("you"): Fx.word(center() + Vector3.UP * 3.4, Loc.t(Emote.SAY[Story.tale("mimi").quote].pick_random()), Game.HERO_COLORS[posmod(Game.color, Game.HERO_COLORS.size())].lightened(0.3), true, 2.4); doll.arm.r = 1.0)
		"knock": doll.arm.r = 1.0; Fx.word(a[0], Loc.t(["One!", "Three!", "Two!"][a[1]]), Color("ffd98a"), true, 1.0); Sfx.at("thwack", center(), 0.0, 0.8 if a[1] == 1 else 1.1)
		"rise": for i in 8: Fx.p(a[0] + _way() * randf_range(4.0, 12.0) - Vector3.UP, Vector3(0, 3.0, 0), Color(0.8, 0.97, 1.0, 0.7), 0.9, 0.24, 0.08)
		"open": Sfx.at("ice", center(), 0.0); doll.arm.l = 1.0; doll.arm.r = 1.0
		"wink": Sfx.at("chime", center(), -8.0, 1.7); doll.arm.r = 0.8
		"spot": Fx.beam(a[0] + Vector3.UP * 26.0, a[0], Color("fff0d2"), 0.8, 1.0); Sfx.at("slot", a[0], -8.0, 1.4)
		"yes": Fx.word(center() + Vector3.UP * 3.2, Loc.t("Yes."), Color("fff0d2"), true, 1.0); Sfx.at("chime", center(), 0.0, 1.3); doll.arm.l = 1.0
		"fetch": pet_go = [a[0], a[1], a[2], 0.0]; Sfx.at("call_deepfake", a[0], -2.0, 1.25); doll.arm.r = 1.0
		"note":
			Sfx.at("chime", center(), 1.0 if a[1] else -4.0, 0.8 * pow(2.0, (a[0] + (0.45 if a[1] else 0.0)) / 12.0)); Fx.word(center() + Fx.rv() * 1.2 + Vector3.UP * 2.8, "♪", Color("ff3d3a") if a[1] else me().c, true, 1.1)
			if a[1]: Fx.shell(center(), 6.0, Color("ff3d3a"), 0.35, true)
		_: super(k, a)
func _walk(dt: float, _up: float) -> void:
	var v := (position - was_at) / maxf(dt, 0.001) if was_at != Vector3.ZERO else Vector3.ZERO; was_at = position; drift = drift.lerp(v.limit_length(40.0), 1.0 - exp(-dt * 7.0))
	doll.swim = true; doll.under = true; doll.busy = rig.atk > 0.35 or rest_t > 0.0 or bow_t >= 0.0; doll.tilt = atan2(drift.y, maxf(Vector2(drift.x, drift.z).length(), 1.0)); doll.animate(dt, drift.length() if not doll.busy else 0.0); doll.position *= big
func _aside(dt: float) -> void:
	var l: Array = doll.get_meta("lamp"); var n: Node3D = l[0]
	if fmod(bt, 0.3) < dt: Fx.light(n.global_transform * (l[1] as Vector3), Color("ff8af4"), 3.0, 14.0, 0.5)
	if randf() < dt * 14.0: Fx.p(n.global_transform * (l[1] as Vector3), Fx.rv() * 0.7, Color("ff9af6"), 0.9, 0.34, 0.02)
	if bow_t > bow_len - 1.3: doll.rotation.x += (bow_t - bow_len + 1.3) * TAU / 1.3      # nobody bows under water
func _shell(dt: float) -> void:
	## It comes along behind her, a little lower and a little late. When she points, it goes.
	if pet == Vector3.ZERO: pet = center(); pet_yaw = yaw
	lure.visible = false; var was := pet; var k := 0.42; var o := Vector3.ZERO; var fast_turn := 5.0
	if not pet_go.is_empty():
		pet_go[3] += dt; var u: float = pet_go[3] / pet_go[2]; o = pet_go[1] - pet_go[0]; fast_turn = 14.0; rig.atk = maxf(rig.atk, 0.0); k = lerpf(0.42, 0.8, smoothstep(0.0, 0.7, u))
		if u < 1.0: pet = pet.lerp((pet_go[0] as Vector3) - o.normalized() * 3.0 * smoothstep(0.3, 0.9, u), 1.0 - exp(-dt * 10.0))
		else:
			if pet_go[3] - dt < pet_go[2]: Sfx.at("roar_deepfake", pet, -2.0, 1.4); Fx.I.add_shake(0.3)
			var v: float = (pet_go[3] - pet_go[2]) / 0.45; pet = (pet_go[0] as Vector3).lerp(pet_go[1], smoothstep(0.0, 1.0, v)); for i in 3: Fx.p(pet + Fx.rv() * 2.0, Vector3(0, 2.4, 0), Color(0.8, 0.95, 1.0, 0.6), 1.2, 0.3, 0.1); if v >= 1.0: pet_go.clear()
		nodes.jaw.rotation.x = -0.8
	else:
		var to := position + Basis(Vector3.UP, yaw) * Vector3(3.0, -1.6, 7.5) if bow_t < 0.0 else position + Basis(Vector3.UP, yaw) * Vector3(2.6, -1.0, 0.0); o = to - pet; pet += (o * (1.0 - exp(-dt * 1.6))).limit_length(22.0 * dt); if o.length() < 3.0: o = position - pet
	pet_yaw = lerp_angle(pet_yaw, atan2(-o.x, -o.z), 1.0 - exp(-dt * fast_turn)); var up := clampf((pet.y - was.y) / maxf(dt, 0.001) * 0.04, -0.7, 0.7) - (0.22 if pet_go.is_empty() else 0.0)      # its head hangs
	root.top_level = true; root.global_transform = Transform3D(Basis.from_euler(Vector3(up, pet_yaw, 0)).scaled(Vector3.ONE * k), pet - Vector3.UP * half * k); rig.fx(0.0, Color(rig.glow, 0.12))
