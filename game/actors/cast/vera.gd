extends Persona
## VERA, THE FINE PRINT. She flies on paper wings, low over the island and in wide curves, and she fights with clauses: she reads out a rule, a moment
## later it is true, and it is true for her as well. When it is over she has to pay for it like everybody else, and that is the time to hit her.
## Her story is in core/tales/vera.gd.

const CLOSE := 13.0            # metres between the parties, when it is about that
const PAGE_R := 3.5            # of a page that somebody can stand on
const FEE := 20.0              # what it costs to break a clause
const GRACE := {"ground": 0.75, "still": 0.6, "face": 0.95, "close": 0.9}      # seconds in which you can still make up for it
const GOLD := Color("ffd98a"); const WAX := Color("ff4a55"); const BLUE := Color("5aa9ff")

var wing: Array = []           # left and right
var rise := 2.0; var high := 2.0; var side := 1.0; var still_t := 0.0; var circling := 0.0; var slow := 1.0      # host: how she flies
# a clause. It is read out for everybody at the same time, and everybody answers only for themselves, like for every other hit
var rule := ""; var rule_t := 0.0; var rule_end := 0.0; var rule_name := ""; var owed := 0.0; var told_off := false
var ground: Array = []         # pages to stand on: [node, where, until when]
var fence: MeshInstance3D      # the circle of what is between us
var marks: Array = []          # what she has put up: [node, seconds left]
var bound_t := 0.0             # the clause holds for her too

func _init() -> void:
	who = "vera"; split = 1.0; fast = 19.0; near_r = [8.0, 17.0]
	cards = {"vera_ground": "Clause four: nobody touches the ground", "vera_still": "Clause nine: whoever stands still agrees", "vera_print": "Page Forty, With the Typo", "vera_sign": "Sign Here, Here and Here", "vera_notes": "Footnotes", "vera_serve": "Served in Person",
		"vera_face": "Clause six: the parties face each other", "vera_star": "Everything Is Fine*", "vera_margin": "In the Margins", "vera_renew": "Renews Automatically", "vera_close": "Clause twelve: the parties stay close", "vera_attach": "Attachments A to Z",
		"vera_strike": "Struck Out", "vera_last": "The Last Clause"}

# ------------------------------------------------------------------ what she wears
static var _paint := {}
static func paint(c: Color) -> ShaderMaterial:
	if not _paint.has(c): var m := ShaderMaterial.new(); m.shader = load("res://shaders/actor.gdshader"); m.set_shader_parameter("glow_col", c); _paint[c] = m
	return _paint[c]
static var _cut := {}
static func cut(k: String) -> ArrayMesh:
	if _cut.has(k): return _cut[k]
	var m := Mk.new(); var white := Color("fffaf0"); var ink := Color("4a4a66")
	match k:
		"page":      # as large as a room, and written on
			m.box(Vector3.ZERO, Vector3(5.6, 0.08, 7.0), white); m.box(Vector3(0, 0.05, -2.8), Vector3(3.4, 0.03, 0.4), WAX); for i in 7: m.box(Vector3(-0.25 * (i % 3), 0.05, -1.9 + i * 0.66), Vector3(4.6 - 0.5 * (i % 3), 0.03, 0.18), ink)
			for q in [[Vector3(2.8, 0, 0), Vector3(0.3, 0.16, 7.3)], [Vector3(-2.8, 0, 0), Vector3(0.3, 0.16, 7.3)], [Vector3(0, 0, 3.5), Vector3(5.6, 0.16, 0.3)], [Vector3(0, 0, -3.5), Vector3(5.6, 0.16, 0.3)]]: m.box(q[0], q[1], GL)
		"line": for i in 14: m.box(Vector3(0, 0.55, -13.0 + i * 2.0), Vector3(0.12, 1.1, 1.3), GL)
		"arrow": m.box(Vector3(0, 0, 0.45), Vector3(0.45, 0.06, 1.5), GL); for s in [-1, 1]: m.at(Vector3(s * 0.4, 0, -0.45), Vector3(0, -s * 0.8, 0)); m.box(Vector3.ZERO, Vector3(0.4, 0.06, 1.5), GL)
	_cut[k] = m.mesh(); return _cut[k]
static func thing(k: String, c: Color) -> MeshInstance3D: var n := MeshInstance3D.new(); n.mesh = cut(k); n.material_override = paint(c); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return n

func _dress() -> void:
	wing = [doll.parts.paperl, doll.parts.paperr]
	# the quill everything is signed with, straight from a wing that looked rather like hers
	var pen := Mk.new(); pen.cyl(Vector3(0, -0.14, 0), 0.0, 0.026, 0.12, Color("ffc93d"), 6); pen.cyl(Vector3(0, -0.06, 0), 0.032, 0.032, 0.05, Color("d8353f"), 6); pen.cyl(Vector3(0, 0.35, 0), 0.02, 0.014, 0.8, Color("3c4273"), 6); var vane := [Vector3(0, 0.24, 0), Vector3(0.03, 0.42, 0), Vector3(0.07, 0.66, 0), Vector3(0.15, 0.86, 0), Vector3(0.27, 1.0, 0)]
	Guise.lock(pen, vane, [0.06, 0.2, 0.24, 0.19, 0.0], 0.02, Color("efe2c4")); Guise.lock(pen, [vane[2] + Vector3(0.0, 0.02, 0), vane[3], vane[4] + Vector3(0.006, 0.008, 0)], [0.0, 0.2, 0.0], 0.03, Color("3c4273")); for i in 3: pen.at(Vector3(0.05 + i * 0.012, 0.4 + i * 0.1, 0), Vector3(0, 0, 0.5)); pen.box(Vector3.ZERO, Vector3(0.13, 0.012, 0.03), Color("7a7294"))
	_held(pen, -0.6)
func _come() -> void:
	Sfx.at("lady_page", position, 2.0); for i in 26: _scrap(center() + Fx.rv() * 2.0, Fx.rv() * 9.0 + Vector3.UP * 4.0)
func _go() -> void: _clear(); for i in 30: _scrap(center() + Fx.rv() * 2.0, Fx.rv() * 7.0 + Vector3.UP * 5.0)
func _scrap(q: Vector3, v: Vector3) -> void: Fx.p(q, v, Color(1.0, 0.97, 0.88, 0.95), 1.5, 0.3, 0.2, 2.0, 1.6, 0.0)
func _exit_tree() -> void: super(); _clear()
func _clear() -> void:
	for q in marks + ground: if is_instance_valid(q[0]): q[0].queue_free()
	marks.clear(); ground.clear(); if is_instance_valid(fence): fence.queue_free()
	fence = null; rule = ""; owed = 0.0; bound_t = 0.0

# ------------------------------------------------------------------ how she flies
func _move(dt: float) -> void:
	var o := target.global_position - position; yaw = lerp_angle(yaw, atan2(-o.x, -o.z), 1.0 - exp(-dt * 8.0)); kbv = Vector3.ZERO; var floor_y := maxf(_gnd(position).y, arena.y - 6.0); circling = maxf(circling - dt, 0.0)
	if not leap.is_empty():
		leap[2] = minf(leap[2] + dt / leap[3], 1.0); var u: float = leap[2]; position = (leap[0] as Vector3).lerp(leap[1], u) + Vector3.UP * sin(u * PI) * float(leap[4]); position.y = maxf(position.y, floor_y + 0.3); rise = position.y - floor_y; if u >= 1.0: leap.clear()
		return
	if still_t > 0.0: still_t -= dt; vel = vel.lerp(Vector3.ZERO, 1.0 - exp(-dt * 6.0)); high = 0.0
	else:
		turn_t -= dt; var flat := Vector3(position.x, 0, position.z); var to := Vector3(target.global_position.x, 0, target.global_position.z); var a := atan2(flat.x - to.x, flat.z - to.z)
		if circling > 0.0: goal = to + _dir(a + side * 0.75) * 10.0; high = 2.2
		elif turn_t <= 0.0 or flat.distance_to(goal) < 4.0:      # once more around you, now and then the other way, and seldom out of reach
			turn_t = randf_range(1.4, 2.4); if randf() < 0.3: side = -side
			goal = to + _dir(a + side * randf_range(0.9, 1.7)) * randf_range(near_r[0], near_r[1]); high = 7.0 if randf() < 0.16 else randf_range(1.0, 2.8)
		var f := Vector2(goal.x - arena.x, goal.z - arena.z).limit_length(arena_r - 9.0); goal = Vector3(arena.x + f.x, 0, arena.z + f.y)
		var w := (goal - flat).normalized(); var sp := fast * slow * lerpf(0.75, 1.0, rush) * (1.35 if circling > 0.0 else 1.0); vel = vel.lerp(w * sp, 1.0 - exp(-dt * (3.4 if circling > 0.0 else 1.9)))
	position += vel * dt; var g := Vector2(position.x - arena.x, position.z - arena.z).limit_length(arena_r - 4.0); position.x = arena.x + g.x; position.z = arena.z + g.y
	rise = lerpf(rise, high + sin(bt * 1.7) * 0.35 * minf(high, 1.0), 1.0 - exp(-dt * 2.2)); position.y = lerpf(position.y, floor_y + maxf(rise, 0.0), 1.0 - exp(-dt * 9.0))
func _land(secs: float) -> void: still_t = secs; high = 0.0
func _in(p: Vector3, edge := 6.0) -> Vector3: var f := Vector2(p.x - arena.x, p.z - arena.z).limit_length(arena_r - edge); return _gnd(Vector3(arena.x + f.x, p.y, arena.z + f.y))
func _free() -> void: still_t = 0.0; slow = 1.0; circling = 0.0

# ------------------------------------------------------------------ clauses
func _clause(k: String, card: String, lead: float, secs: float) -> void:
	## Everybody reads it for so long, then it counts for so long. And in the end she has broken it herself.
	_act("v_rule", [k, card, lead, secs]); sched(lead + secs + 0.1, func(): slow = 1.0; leap.clear(); _land(2.3); _act("v_bound", [2.3]))
	for q in habits.values(): q.air = 0.0
func _broken(p: Player) -> bool:
	match rule:
		"ground": return _up(p) < 0.35 and p.is_on_floor() and not ground.any(func(q): return rule_t < q[2] and Vector2(p.global_position.x - q[1].x, p.global_position.z - q[1].z).length() < PAGE_R + 0.7)
		"still": return Vector2(p.velocity.x, p.velocity.z).length() < 2.0
		"face": var o := center() - p.center(); o.y = 0.0; return o.length() > 2.0 and p.aim_flat().dot(o.normalized()) < 0.2
		"close": return Vector2(p.global_position.x - position.x, p.global_position.z - position.z).length() > CLOSE
	return false
func _advice() -> String: return {"ground": Loc.t("Onto a page!"), "still": Loc.t("Move!"), "face": Loc.t("Look at her!"), "close": Loc.t("Closer!")}[rule]
func _judge(dt: float) -> void:
	rule_t += dt; var u: TalkUi = Game.ui.talk; if u.title == rule_name and u.title_t > 0.45 and rule_t < rule_end: u.title_t = 0.45      # it stays readable for as long as it counts
	if rule_t >= rule_end: rule = ""; owed = 0.0; if is_instance_valid(fence): fence.queue_free(); fence = null
	var p := Game.player; if rule == "" or p == null or p.down or safe(): return
	if p.global_position.distance_to(arena) > arena_r + 10.0 or absf(p.global_position.y - arena.y) > 40.0: owed = 0.0; told_off = false; return      # whoever is not here has not agreed to anything
	if rule_t < 0.0:      # what it is going to mean for you, while there is still time for it
		if rule_t >= -1.5 and rule_t - dt < -1.5: Fx.word(p.center() + Vector3.UP * 1.3, _advice(), GOLD, false, 0.9); Sfx.play("lady_bell", -14.0, 1.5)
		return
	if rule_t - dt < 0.0: Sfx.play("lady_bell", -8.0); Fx.shell(p.center(), 6.0, GOLD, 0.5, true)
	if not _broken(p): owed = maxf(owed - dt * 2.5, 0.0); told_off = false; return
	owed += dt / GRACE[rule]; if owed > 0.4 and not told_off: told_off = true; Fx.word(p.center() + Vector3.UP * 1.3, _advice(), WAX, false, 0.9)
	if owed < 1.0: return
	owed = -1.5; told_off = false; p.hurt(FEE * dm, 0, Vector3.UP * 7.0, self); Fx.shell(p.center(), 3.5, WAX, 0.4, true); Sfx.play("deny", -6.0); if not barked.has("broke"): barked["broke"] = 1; bark("broke")

# ------------------------------------------------------------------ the terms
func _a_vera_ground() -> float:    # pages do not count as ground. She never said that they would stay
	_named("vera_ground"); var lead := 2.5; var secs := 4.2; var l := []
	for p in _alive():
		var q: Vector3 = p.global_position; var a := randf() * TAU; var turn := _side(); q += _dir(a) * 3.5
		for i in 4: l.append([_in(q), secs * (0.3 + 0.27 * i)]); a = atan2(arena.x - q.x, arena.z - q.z) if q.distance_to(arena) > arena_r - 14.0 else a + turn * randf_range(0.3, 1.0); q += _dir(a) * 9.6
	_clause("ground", "vera_ground", lead, secs); _act("v_pages", [l]); _beat(1.45, lead + secs - 0.8, func(i): _volley(4 + i % 2, 0.7, 9.0), 1.0); return lead + secs + 1.4
func _a_vera_still() -> float:     # slowly through what is in the air, but never not at all
	_named("vera_still"); _clause("still", "vera_still", 2.3, 4.2); _beat(0.85, 5.8, func(i): _wheel(14, 5.5, i * 0.27, {"w": 0.4 if i % 2 else -0.4})); _beat(1.9, 5.0, func(i): _ring_in(14, 5.5, i * 2.1), 1.4); return 7.2
func _a_vera_print() -> float:     # line after line. The gaps between the words are above each other, more or less
	_named("vera_print"); var n := 26; var lines := 5; var gap := 0.56 * _slack(); var wide := 4 + int(heat < 0.5); var pages := maxi(roundi(6.4 / (gap * lines + 0.7)), 1); for w in pages:
		var g := [randi_range(4, 9), randi_range(15, 20)]; var u := [_way()]; _then(0.4 + w * (gap * lines + 0.7), func(): u[0] = _flat(position) if w % 2 == 0 else _flat(position).rotated(Vector3.UP, PI * 0.5 * _side()))
		for i in lines: _then(0.45 + w * (gap * lines + 0.7) + gap * i, func():
			var out_ := []; for s in g: out_.append_array(range(s, s + wide))
			_sheet(u[0], n, 1.32, 9.0, out_, {"size": 0.5, "look": Barrage.PIXEL, "c": 2 if i else 3, "c2": 11 if i else 3}); for k in 2: g[k] = clampi(g[k] + randi_range(-2, 2), 1 + k * 13, 11 + k * 13))
	_beat(1.6, SPELL, func(i): _volley(6 + i % 2, 0.8, 11.0), 1.2); return 1.0 + pages * (gap * lines + 0.7) + 0.8
func _a_vera_sign() -> float:      # everything on your side of the line is about to go. So cross it, and mind the next one
	_named("vera_sign"); var t := 1.75 * lerpf(1.2, 1.0, rush); _beat(1.95, SPELL - 1.2, func(_i):
		var c := _gnd(target.global_position); var d := -_flat(position).rotated(Vector3.UP, randf_range(0.2, 0.9) * _side()); if (c + d * 8.0).distance_to(arena) > arena_r - 4.0: d = -d
		var s := d.cross(Vector3.UP); var mid := c + d * 5.0; _act("v_line", [_gnd(mid), d, t]); _line(_gnd(mid - d * 8.0 - s * 26.0), s, 52.0, 7.8, t, 24.0), 0.3)
	_beat(0.75, SPELL, func(i): _wheel(26, 7.5, i * 0.3), 0.8); return SPELL + 0.8
func _a_vera_notes() -> float:     # first the large print. Then what the little star was about
	_named("vera_notes"); _beat(2.1, SPELL - 1.6, func(i):
		var q := _place(0, 0.0, 0.0); var a := randf() * TAU; var l := range(4).map(func(k): return _gnd(q + _dir(a + k * TAU / 4.0) * 9.2)); _act("v_stars", [l, 1.9]); _tele(q, 6.2, 1.1, 16.0)
		sched(1.1, func(): _v({"f": "ring", "at": q + Vector3.UP * 1.1, "u": _dir(a), "n": _many(18), "s": 6.5 * _pace(), "r0": 2.0, "life": 4.0}))
		for x in l: sched(0.85, func(): _tele(x, 3.6, 1.05, 11.0)); sched(1.9, func(): _v({"f": "ring", "at": x + Vector3.UP * 1.1, "u": _dir(a + i), "n": _many(10), "star": 5.0, "amp": 0.3, "s": 6.0 * _pace(), "r0": 0.6, "life": 3.4, "look": Barrage.STAR, "c": 3, "c2": 1})), 0.2)
	_beat(1.0, SPELL, func(i): _volley(8 + i % 2, 1.2, 9.5) if i % 2 else _wheel(26, 7.5, i * 0.3), 0.8); return SPELL + 1.0
func _a_vera_serve() -> float:     # up, and then straight through you, close to the ground
	_named("vera_serve"); _beat(1.95, SPELL - 1.0, func(_i):
		var d := _flat(position); var from := _gnd(target.global_position - d * 17.0); var to := _in(target.global_position + d * 17.0, 4.0); _leap(from + Vector3.UP * 8.5, 1.05, 1.5); _line(from, d, 36.0, 2.1, 1.3, 24.0)
		sched(1.1, func(): _leap(_gnd(from + d * 17.0) + Vector3.UP * 0.6, 0.28, 0.0)); sched(1.4, func(): _leap(to + Vector3.UP * 2.4, 0.34, 0.0))
		for k in 6: sched(1.3 + 0.07 * k, func(): var s := d.cross(Vector3.UP); for q in [-1.0, 1.0]: _v({"f": "ring", "at": from + d * (5.0 + k * 5.0) + Vector3.UP * 1.1, "u": s * q, "n": _many(5), "arc": 1.0, "s": 1.0, "a": 6.5, "r0": 1.0, "life": 3.2})), 0.2)
	_beat(0.75, SPELL, func(i): _wheel(24, 7.5, i * 0.29), 0.8); return SPELL + 1.2

# ------------------------------------------------------------------ the small print
func _a_vera_face() -> float:      # she flies around you, and you had better keep turning
	_named("vera_face"); _clause("face", "vera_face", 2.3, 4.6); circling = 6.8; if randf() < 0.5: side = -side
	_beat(0.72, 5.6, func(i): _volley(5 + i % 2, 0.75, 8.5), 1.2); _beat(1.5, 5.4, func(i): _bomb(_place(0, 0.0, 0.0), 4.0, 1.1, 8, 12.0) if i % 2 == 0 else _wheel(12, 6.5, i * 0.4), 1.6); return 7.8
func _a_vera_star() -> float:      # there is a tiny star somewhere at the beginning. It turns out to matter
	_named("vera_star"); var q := _in(target.global_position - _flat(position).rotated(Vector3.UP, randf_range(0.5, 1.0) * _side()) * 9.0, 8.0); var t := 1.9 * lerpf(1.2, 1.0, rush); var at := 3.4; _act("v_star", [q, at + t])
	_beat(0.75, at + 1.6, func(i): _wheel(26, 7.5, i * 0.25), 0.5); _beat(1.15, at + 1.0, func(i): _volley(8 + i % 2, 1.1, 10.0), 0.9)
	_then(at, func():
		_act("v_except", [q, t]); for k in 10: _tele(_gnd(q + _dir(k * TAU / 10.0) * 9.1), 4.5, t, 26.0)
		for k in 49: var c := target.global_position + Vector3((k % 7 - 3) * 8.4, 0, (k / 7 - 3) * 8.4); if Vector2(c.x - q.x, c.z - q.z).length() > 13.4 and c.distance_to(arena) < arena_r + 2.0 and Vector2(k % 7 - 3, k / 7 - 3).length() < 3.7: _tele(_gnd(c), 5.8, t, 26.0))
	return at + t + 0.6
func _a_vera_margin() -> float:    # the page is full of writing, and only beside it there is room
	_named("vera_margin"); var u := _way(); _beat(1.5, SPELL - 1.0, func(i):
		var d := u if i % 2 == 0 else u.cross(Vector3.UP); var s := d.cross(Vector3.UP); var c := _gnd(target.global_position + s * randf_range(-1.5, 1.5) + s * 3.1); for k in 8: _line(_gnd(c + s * (k - 4) * 6.2) - d * 24.0, d, 48.0, 2.15, 1.2, 18.0)
		sched(0.9, func(): _sheet(d, 15, 6.2, 11.0, [], {"size": 0.7, "to": c + s * 3.1 * (i % 2)})), 0.3)
	_beat(0.9, SPELL, func(i): _wheel(12, 6.5, i * 0.35), 1.0); return SPELL + 0.8
func _a_vera_renew() -> float:     # out, and back again, three times the same. Nobody remembers to cancel
	_named("vera_renew"); var a := randf() * TAU; var arc := TAU * lerpf(0.78, 0.87, heat); _land(SPELL + 0.8); _leap(_in(target.global_position - _flat(position) * 11.0) + Vector3.UP, 0.4, 2.0)
	_beat(0.8, SPELL - 1.0, func(i): _wheel(19, 15.0, a + 0.3 * sin(i * 0.9), {"arc": arc, "a": -8.6, "life": 3.45, "c": 2 if i % 3 else 3}), 0.6); _beat(1.45, SPELL, func(i): _volley(7 + i % 2, 1.4, 9.0), 0.9); return SPELL + 1.2
func _a_vera_close() -> float:     # nobody else has to hear this. So stay with her
	_named("vera_close"); slow = 0.42; _clause("close", "vera_close", 2.5, 4.7); _beat(0.75, 6.4, func(i): _wheel(13, 6.0, i * 0.24, {"w": 0.7 if i % 2 else -0.7}), 1.0)
	_beat(2.0, 5.6, func(_i): _bomb(_place(0, 0.0, 0.0), 3.6, 1.1, 8, 12.0), 1.2); return 8.2
func _a_vera_attach() -> float:    # she hangs them up all around you. Then all of them are for you
	_named("vera_attach"); var c: Vector3 = target.global_position; var R := 17.0; var m := maxi(_many(38), 14); var held := []; var a := randf() * TAU; var turn := _side(); var lay := 2.3
	for k in m: held.append(_gnd(c + _dir(a + turn * k * TAU / m) * R) + Vector3.UP * (1.0 + 0.9 * (k % 2)))
	for k in 8: sched(0.3 + k * lay / 8.0, func(): _leap(_in(c + _dir(a + turn * (k + 1) * TAU / 8.0) * R, 3.0) + Vector3.UP * 2.0, lay / 8.0, 0.0); var some := held.slice(k * m / 8, (k + 1) * m / 8); _let_go(some, func(x, _j): return c - x, 0.03, {"life": lay + 0.5 - k * lay / 8.0, "size": 0.8}))
	for g in 6: sched(lay + 0.8 + 0.7 * g, func(): if is_instance_valid(target): for w in [-1.0, 1.0] if g % 2 else [0.0]: _let_go(range(g, m, 6).map(func(k): return held[k]), func(x, _k): return (_aim(target, x) * Vector3(1, 0, 1)).rotated(Vector3.UP, 0.16 * w), 9.5 * _pace(), {"size": 0.8}))
	_beat(0.8, lay + 3.8, func(i): _wheel(26, 7.5, i * 0.3), 0.7); return lay + 5.0
func _a_vera_strike() -> float:    # what is written in the air is crossed out
	_named("vera_strike"); for w in 3: sched(0.4 + 0.85 * w, func(): for p in _high(): var q := _ahead(p, 1.05); var a := randf() * PI; for k in 2: var d := Vector3(cos(a + k * PI * 0.5), 0.25 * (1 - 2 * k), sin(a + k * PI * 0.5)).normalized(); _line(q - d * 28.0, d, 56.0, 1.5, 1.05, 22.0, 0, true))
	_beat(0.9, 3.2, func(i): _volley(5 + i % 2, 0.8, 11.0), 0.8); return 3.8
func _last() -> float:             # nobody has ever come this far, so she takes her time
	_named("vera_last"); var c := _in(target.global_position - _flat(position) * 12.0, 14.0); _leap(c + Vector3.UP * 2.0, 0.6, 5.0); _land(9.0); high = 1.0; var way := _side(); var long := 8.4
	_beat(0.15, long - 0.8, func(i): for q in 3: _wheel(1 + int(heat > 0.45), 8.0, way * i * 0.21 + q * TAU / 3.0, {"arc": 0.35, "w": 0.35 * way}), 0.8); _beat(1.7, long - 1.6, func(i): _sheet(_flat(position).rotated(Vector3.UP, PI * 0.5 * (i % 2)), 21, 1.9, 8.5, _doors(21), {"look": Barrage.PIXEL, "c": 2, "c2": 11}), 1.2)
	_beat(1.7, long - 2.0, func(i): var l := [_place(0, 0.0, 0.0)]; for k in 2: l.append(_gnd(l[0] + _dir(i * 1.3 + k * PI) * 8.0)); _act("v_stars", [l, 1.35]); for x in l: _tele(x, 4.0, 1.35, 22.0), 1.6)
	return long + 1.0

# ------------------------------------------------------------------ what everybody sees
func _put(n: Node3D, q: Vector3, secs: float) -> void: get_parent().add_child(n); n.global_position = q; marks.append([n, secs])
func _word(q: Vector3, s: String, c: Color, secs: float, size := 1.0) -> void:
	var l := Label3D.new(); l.font = Kit.font("head"); l.text = s; l.font_size = 110; l.outline_size = 34; l.pixel_size = 0.011 * size; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.modulate = c; l.outline_modulate = Color(0.05, 0.06, 0.1); l.visibility_range_begin = 5.6; _put(l, q, secs)
func on_act(k: String, a: Array) -> void:
	match k:
		"v_rule":
			rule = a[0]; rule_name = Loc.t(cards.get(a[1], a[1])); rule_t = -a[2]; rule_end = a[3]; owed = 0.0; told_off = false; Sfx.at("lady_page", position, 0.0)
			if rule == "close": if is_instance_valid(fence): fence.queue_free()
			if rule == "close": fence = Combat.I._tele_node(_gnd(position), CLOSE, GOLD)
		"v_bound": bound_t = a[0]; open_t = maxf(open_t, a[0]); Fx.shell(center(), 9.0, WAX, 0.6, true); Sfx.at("smack", center(), 0.0, 0.8); bark("bound")
		"v_pages":
			for q in ground: if is_instance_valid(q[0]): q[0].queue_free()
			ground.clear(); for q in a[0]: var n := thing("page", BLUE); get_parent().add_child(n); n.global_position = q[0] + Vector3.UP * 0.18; n.rotation.y = q[0].x * 1.7; n.scale = Vector3.ONE * 0.01; ground.append([n, q[0], q[1]]); Fx.shell(q[0], PAGE_R, BLUE, 0.5, true)
		"v_line":
			var n := thing("line", BLUE); n.rotation.y = atan2(a[1].x, a[1].z) + PI * 0.5; _put(n, a[0] + Vector3.UP * 0.35, a[2]); _word(a[0] + Vector3.UP * 1.5, "X", BLUE, a[2], 1.7); Sfx.at("lady_page", a[0], -2.0)
			for i in 9: var m := thing("arrow", BLUE); m.rotation.y = atan2(-a[1].x, -a[1].z); _put(m, a[0] - a[1] * (1.8 + (i / 3) * 2.4) + a[1].cross(Vector3.UP) * (i % 3 - 1) * 5.0 + Vector3.UP * 0.3, a[2])
			for s in [-9.0, 9.0]: _word(a[0] + a[1].cross(Vector3.UP) * s + Vector3.UP * 1.2, "X", BLUE, a[2], 1.0)
		"v_stars": for q in a[0]: _word(q + Vector3.UP * 1.0, "*", WAX, a[1], 1.3)
		"v_star": _word(a[0] + Vector3.UP * 1.0, "*", GOLD, a[1], 1.1); Sfx.at("chime", a[0], -4.0, 1.6)
		"v_except": Combat.I._tele_visual(a[0], 4.6, a[1], GOLD); _word(a[0] + Vector3.UP * 2.8, "*" + Loc.t("except here"), GOLD, a[1], 0.9); Sfx.at("lady_bell", a[0], 0.0); bark("star")
		"phase": _clear(); _free(); super(k, a)
		"mode": _clear(); _free(); super(k, a)
		_: super(k, a)

func _aside(dt: float) -> void:
	if rule != "": _judge(dt)
	bound_t = maxf(bound_t - dt, 0.0); var up := position.y - World.I.height(position.x, position.z, position.y); var air := smoothstep(0.3, 1.2, up)
	var v := Basis(Vector3.UP, -yaw) * (position - (get_meta("was", position) as Vector3)) / maxf(dt, 0.001); set_meta("was", position)      # how she flies, seen from herself
	doll.rotation.x = lerpf(doll.rotation.x, clampf(v.z * 0.032, -0.75, 0.5) * air, 1.0 - exp(-dt * 6.0)); doll.rotation.z = lerpf(doll.rotation.z, clampf(-v.x * 0.03, -0.6, 0.6) * air + (0.12 * sin(bt * 30.0) if bound_t > 0.0 else 0.0), 1.0 - exp(-dt * 5.0))
	var beat := sin(bt * lerpf(2.2, 7.5, air)); for i in 2: var s := -1.0 if i == 0 else 1.0; wing[i].rotation = Vector3(0, s * lerpf(-0.42, -0.15 + 0.25 * beat, air), s * lerpf(0.02 + 0.05 * beat, 0.3 * beat, air)); (doll.parts.quilll if i == 0 else doll.parts.quillr).rotation = Vector3(0, -s * 0.1, s * lerpf(0.07, 0.32, air) * sin(bt * lerpf(2.2, 7.5, air) - 0.9))
	if spd > 8.0 and randf() < dt * 14.0: _scrap(center() + Fx.rv(), Fx.rv() * 1.5)
	for m in marks.duplicate(): m[1] -= dt; if m[1] <= 0.0: m[0].queue_free(); marks.erase(m)
	if is_instance_valid(fence): fence.global_position = Vector3(position.x, World.I.height(position.x, position.z, position.y) + 0.12, position.z); fence.material_override.set_shader_parameter("prog", clampf(1.0 + rule_t / 2.5, 0.0, 1.0))
	for q in ground.duplicate():      # they come, and they go one after the other
		var left: float = q[2] - rule_t; q[0].scale = Vector3.ONE * clampf(minf((rule_t + 2.4) * 4.0, left / 0.25), 0.01, 1.0); if left < 0.9: q[0].material_override = paint(WAX); q[0].rotation.z = 0.05 * sin(bt * 40.0)
		if left <= 0.0: for i in 8: _scrap(q[1] + Fx.rv() * 2.0, Vector3.UP * 5.0 + Fx.rv() * 4.0)
		if left <= 0.0 or rule == "": q[0].queue_free(); ground.erase(q)
