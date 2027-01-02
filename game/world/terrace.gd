class_name Terrace
extends Node3D
## What lies under the lake in the middle of every map. When the three hidden bosses have fallen it comes up, with a bridge of pages from the shore to its
## stairs, and in its middle waits a book. Whoever opens it meets LADY CLAUDE (actors/lady.gd). While she is here, the sky and the light are hers.
## It lifts the ground of World itself, so everything that asks for the height of a place, on the graphics card too, finds a floor there.

static var I: Terrace
const Y := 2.4                 # the floor, above the water
const R := 126.0
const RISE := 9.5              # seconds
const KEYS := ["terms", "legacy", "deepfake"]
const ID := 90001              # of the book, among the things you press F on

var up := 0.0                  # 0: at the bottom of the lake, 1: here
var there := false             # solid ground
var was := {}                  # the lake bed it stands on
var body := StaticBody3D.new()
var deck := Node3D.new()
var pages: Array = []          # the bridge, from the terrace to the shore
var pillars: Array = []
var mat := ShaderMaterial.new(); var flowers := ShaderMaterial.new()
var dome := MeshInstance3D.new(); var dome_mat := ShaderMaterial.new()
var beam := MeshInstance3D.new(); var beam_mat := StandardMaterial3D.new()
var act := 0.0; var act_to := 0; var k := 0.0; var surge := 0.0; var lit := 0.0
var gloom := 0.0; var still := 0.0      # everything but the light around you is forgotten, and: nothing moves any more
var now := 0.0; var known := 0.0; var float_t := 0.0

static func called() -> bool:
	## Is it time? Every client works it out from what has fallen in this world.
	return Game.playing and not Game.practice and not Floors.endless() and KEYS.all(func(b): return Game.bosses_down.has(b))
static func on(p: Vector3) -> bool: return I != null and I.there and Vector2(p.x, p.z).length() < R + 12.0

static func near(p: Vector3) -> bool: return I != null and I.up > 0.0 and Vector2(p.x, p.z).length() < R + 70.0      # close enough for its light and its music, from the moment it starts to rise

func _init() -> void: I = self
func _exit_tree() -> void: if I == self: I = null

func _ready() -> void:
	mat.shader = load("res://shaders/terrace.gdshader"); add_child(deck); deck.visible = false; body.collision_layer = 0; body.collision_mask = 0; add_child(body)
	dome_mat.shader = load("res://shaders/lady_sky.gdshader"); dome_mat.render_priority = -99; var s := SphereMesh.new(); s.radius = 860.0; s.height = 1720.0; s.radial_segments = 32; s.rings = 16
	dome.mesh = s; dome.material_override = dome_mat; dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; dome.custom_aabb = AABB(Vector3.ONE * -860, Vector3.ONE * 1720); dome.visible = false; add_child(dome)
	var q := CylinderMesh.new(); q.top_radius = 9.0; q.bottom_radius = 5.0; q.height = 460.0; q.radial_segments = 20; q.cap_top = false; q.cap_bottom = false; beam.mesh = q; beam.position = Vector3(0, 230, 0)
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; beam_mat.albedo_color = Color(1, 0.62, 0.25, 0.0); beam_mat.disable_fog = true; beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam.material_override = beam_mat; beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; beam.visible = false; add_child(beam)

# ------------------------------------------------------------------ building it, only when somebody gets to see it
const STONE := Color("f1e8da"); const SHADE := Color("d9cbb8"); const INLAY := Color("e0a850"); const GL := Color(1, 1, 1, 0)
func _put(m: Mesh, at: Transform3D, par: Node3D, mt: Material = null) -> MeshInstance3D: var n := MeshInstance3D.new(); n.mesh = m; n.material_override = mt if mt else mat; n.transform = at; par.add_child(n); return n
func _many(m: Mesh, l: Array, mt: Material, far := 0.0, shade := true) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = m; mm.instance_count = l.size(); for i in l.size(): mm.set_instance_transform(i, l[i])
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = mt; if far > 0.0: n.visibility_range_end = far
	if not shade: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	deck.add_child(n)
func _flower() -> ArrayMesh:
	## The one she wears has 1300 triangles. There are 800 here.
	var k := Mk.new()
	for q in 2: for i in 9:
		var a := (i + q * 0.5) * TAU / 9; var d := Vector3(cos(a), sin(a), 0); var s := Vector3(-d.y, d.x, 0); var l := 0.05 - q * 0.011; var z := 0.008 + q * 0.009; var o := [[Color("d9572b"), Color("f08a4a")], [Color("ee8038"), Color("ffc07a")]][q] as Array
		var u := d * 0.008 + Vector3(0, 0, z); var e := d * l + Vector3(0, 0, z + 0.002); var m := d * l * 0.58 + Vector3(0, 0, z + 0.007); k.tri(u, e, m + s * l * 0.24, o[0]); k.tri(u, m - s * l * 0.24, e, o[1])
	for i in 7: k.tri(Vector3(0, 0, 0.026), Vector3(cos((i + 1) * TAU / 7), sin((i + 1) * TAU / 7), 0) * 0.015 + Vector3(0, 0, 0.016), Vector3(cos(i * TAU / 7), sin(i * TAU / 7), 0) * 0.015 + Vector3(0, 0, 0.016), Color(0.88, 0.66, 0.31, 0.25))
	return k.mesh()
func _solid(sh: Shape3D, at: Transform3D) -> void: var c := CollisionShape3D.new(); c.shape = sh; c.transform = at; body.add_child(c)
static func gate(a: float) -> bool: return absf(angle_difference(roundf(a / (PI * 0.5)) * PI * 0.5, a)) < 0.052      # four ways in

func _build() -> void:
	if deck.get_child_count() > 0: return
	var m := Mk.new(); var N := 152
	for i in N:      # the floor and its rim
		var a := i * TAU / N; var b := (i + 1) * TAU / N; var u := Vector3(sin(a), 0, cos(a)); var w := Vector3(sin(b), 0, cos(b)); var f := Color(1, 1, 1, 0.5); var y := Vector3(0, Y + 0.05, 0)
		m.tri(y, y + w * R * 0.25, y + u * R * 0.25, f)
		for q in range(1, 4): var r0 := R * q / 4.0; var r1 := R * (q + 1) / 4.0; m.quad(y + u * r0, y + w * r0, y + w * r1, y + u * r1, f)
		for q in [[R, 0.05, R + 0.7, -0.35, STONE], [R + 0.7, -0.35, R + 0.7, -1.0, SHADE], [R + 0.7, -1.0, R + 1.6, -1.2, STONE], [R + 1.6, -1.2, R + 1.6, -30.0, SHADE]]: m.quad(u * q[0] + Vector3(0, Y + q[1], 0), w * q[0] + Vector3(0, Y + q[1], 0), w * q[2] + Vector3(0, Y + q[3], 0), u * q[2] + Vector3(0, Y + q[3], 0), q[4])
		if not gate((a + b) * 0.5):
			m.at(Vector3(sin((a + b) * 0.5), 0, cos((a + b) * 0.5)) * (R - 2.6) + Vector3(0, Y, 0), Vector3(0, (a + b) * 0.5, 0)); m.box(Vector3(0, 0.16, 0), Vector3(5.32, 0.26, 0.9), SHADE); m.box(Vector3(0, 1.36, 0), Vector3(5.32, 0.22, 0.8), STONE); m.box(Vector3(0, 1.50, 0), Vector3(5.2, 0.07, 0.5), INLAY)
			m.box(Vector3(2.6, 0.85, 0), Vector3(0.8, 1.5, 0.95), STONE); m.box(Vector3(2.6, 1.68, 0), Vector3(1.0, 0.18, 1.15), SHADE); m.ball(Vector3(2.6, 2.05, 0), Vector3.ONE * 0.36, STONE, 9, 7); m.at()
	for g in 4:      # stairs down into the water
		m.at(Vector3.ZERO, Vector3(0, g * PI * 0.5, 0))
		for i in 11: m.box(Vector3(0, Y - 0.17 - i * 0.36 - 1.5, R + 0.6 + i * 1.05), Vector3(11.0 + i * 0.16, 3.2, 1.10), STONE if i % 2 else SHADE); m.box(Vector3(0, Y - 0.07 - i * 0.36 + 0.17 - 0.09, R + 0.10 + i * 1.05), Vector3(11.0 + i * 0.16, 0.04, 0.10), INLAY)
		for d in [-1, 1]: m.box(Vector3(d * 6.6, Y - 1.1, R + 2.0), Vector3(1.5, 5.6, 6.0), STONE); m.box(Vector3(d * 6.6, Y + 1.78, R + 2.0), Vector3(1.9, 0.24, 6.4), SHADE); m.ball(Vector3(d * 6.6, Y + 2.9, R + 3.4), Vector3.ONE * 1.0, GL, 12, 9)
	m.at(); _put(m.mesh(), Transform3D(), deck)
	var u := Mk.new(); for q in [[0.10, 0.20, 0.30, 0.0], [0.30, 0.13, 0.20, 0.0], [0.55, 0.24, 0.13, 0.0], [0.80, 0.11, 0.24, 0.0], [1.0, 0.18, 0.12, 0.0]]: u.cyl(Vector3(0, q[0] + 0.14, 0), q[2], q[1], 0.24, STONE, 7, false)
	var l := []; for i in 760: var a := (i + 0.5) * TAU / 760.0; if not gate(a) and absf(fposmod(a * N / TAU, 1.0) - 0.5) < 0.42: l.append(Transform3D(Basis(), Vector3(sin(a) * (R - 2.6), Y, cos(a) * (R - 2.6))))
	_many(u.mesh(), l, mat, 300.0)
	# columns around it, some of them broken, with arches where they still hold
	for i in 28:
		var a := (i + 0.5) * TAU / 28.0; var c := Mk.new(); var h := [15.0, 15.0, 9.5, 15.0, 6.5, 15.0, 15.0, 12.0][i % 8] as float; if i in [13, 14]: h = 17.0
		c.box(Vector3(0, 0.5, 0), Vector3(3.2, 1.0, 3.2), SHADE); c.cyl(Vector3(0, 1.25, 0), 1.5, 1.2, 0.5, STONE, 16); c.cyl(Vector3(0, 1.5 + (h - 1.5) * 0.5, 0), 1.08, 0.92, h - 1.5, STONE, 12)
		for q in 12: var b := q * TAU / 12; c.box(Vector3(cos(b) * 1.0, 1.6 + (h - 2.4) * 0.5, sin(b) * 1.0), Vector3(0.12, h - 2.4, 0.12), SHADE)
		if h > 13.0: c.cyl(Vector3(0, h + 0.3, 0), 0.95, 1.5, 0.7, INLAY, 16); c.box(Vector3(0, h + 0.95, 0), Vector3(3.3, 0.6, 3.3), STONE); c.ball(Vector3(0, h + 2.3, 0), Vector3.ONE * 0.9, GL, 12, 9); c.torus(Vector3(0, h + 2.3, 0), 1.35, 0.09, INLAY, 20, 5)
		else: c.at(Vector3(0.2, h, 0.1), Vector3(0.25, 0.4, 0.2)); c.cyl(Vector3.ZERO, 0.92, 0.5, 1.0, SHADE, 9); c.at()
		var n := _put(c.mesh(), Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * 1.35), Vector3(sin(a) * (R - 6.4), Y, cos(a) * (R - 6.4))), deck); n.set_meta("a", a); n.set_meta("h", h); pillars.append(n)
	var t := Mk.new();      # where she takes her tea
	t.at(); t.cyl(Vector3(0, 1.05, 0), 1.35, 1.35, 0.1, Color("fffaf2"), 20); t.cyl(Vector3(0, 0.55, 0), 0.45, 0.12, 1.0, INLAY, 10); t.cyl(Vector3(0, 0.95, 0), 1.45, 1.36, 0.22, Color("fff6ea"), 20, false)
	for s in [-1, 1]: t.box(Vector3(s * 2.1, 0.62, 0), Vector3(0.95, 0.1, 0.95), Color("e0622a")); t.box(Vector3(s * 2.55, 1.3, 0), Vector3(0.1, 1.4, 0.95), STONE, 0.8); for q in [[-0.4, -0.4], [0.4, -0.4], [-0.4, 0.4], [0.4, 0.4]]: t.box(Vector3(s * 2.1 + q[0], 0.3, q[1]), Vector3(0.08, 0.6, 0.08), INLAY)
	for s in [-1, 1]: t.cyl(Vector3(s * 0.75, 1.13, 0.2), 0.24, 0.27, 0.04, Color.WHITE, 12); t.cyl(Vector3(s * 0.75, 1.24, 0.2), 0.09, 0.17, 0.17, Color("fff6ea"), 12); t.cyl(Vector3(s * 0.75, 1.325, 0.2), 0.145, 0.145, 0.01, Color("b5561e"), 12)
	t.ball(Vector3(0, 1.36, -0.45), Vector3(0.30, 0.26, 0.30), Color.WHITE, 12, 8); t.ball(Vector3(0, 1.63, -0.45), Vector3.ONE * 0.06, INLAY, 7, 5); t.at(Vector3(0.36, 1.42, -0.45), Vector3(0, 0, -0.9)); t.cyl(Vector3.ZERO, 0.06, 0.03, 0.3, Color.WHITE, 7); t.at(Vector3(-0.33, 1.38, -0.45), Vector3(PI / 2, 0, 0)); t.torus(Vector3.ZERO, 0.13, 0.025, INLAY, 10, 5); t.at()
	for q in 3: t.cyl(Vector3(0.0, 1.14 + q * 0.26, 0.55), 0.36 - q * 0.09, 0.36 - q * 0.09, 0.03, Color.WHITE, 14); for z in 6 - q: var b := z * TAU / (6 - q); t.ball(Vector3(cos(b) * (0.25 - q * 0.07), 1.20 + q * 0.26, 0.55 + sin(b) * (0.25 - q * 0.07)), Vector3.ONE * 0.065, [Color("ff9a52"), Color("fff0d2"), Color("8a4a2a")][(q + z) % 3], 7, 5)
	t.cyl(Vector3(0, 1.45, 0.55), 0.02, 0.02, 0.75, INLAY, 5); _put(t.mesh(), Transform3D(Basis(Vector3.UP, 0.5), Vector3(-46.0, Y + 0.05, -60.0)), deck)
	# her flowers, in rows along the rail and around every column
	var data: LadyData = load("res://data/lady.res"); flowers.shader = load("res://shaders/lady.gdshader"); var fl := []; var rng := RandomNumberGenerator.new(); rng.seed = 5
	for i in 900:
		var a := rng.randf() * TAU; if gate(a): continue
		var r := R - 4.3 - absf(rng.randfn(0.0, 0.7)); var q := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, -PI * 0.5 + rng.randf_range(0.1, 0.9)); fl.append(Transform3D(q.scaled(Vector3.ONE * rng.randf_range(5.0, 11.0)), Vector3(sin(a) * r, Y + rng.randf_range(0.25, 0.8), cos(a) * r)))
	_many(_flower(), fl, flowers, 300.0, false); var lf := Mk.new(); for q in 5: lf.at(Vector3.ZERO, Vector3(0, q * TAU / 5, 0)); lf.tri(Vector3(-0.12, 0, 0), Vector3(0.12, 0, 0), Vector3(0, 0.55, 0.45), Color("5c7a3a")); lf.tri(Vector3(-0.12, 0, 0), Vector3(0, 0.55, 0.45), Vector3(0.12, 0, 0), Color("6f8f45"))
	_many(lf.mesh(), fl.map(func(q): return Transform3D(Basis(Vector3.UP, q.origin.x).scaled(Vector3.ONE * q.origin.y * 0.45), Vector3(q.origin.x, Y, q.origin.z))), mat, 260.0, false)
	# solid
	var cy := CylinderShape3D.new(); cy.radius = R; cy.height = 12.0; _solid(cy, Transform3D(Basis(), Vector3(0, Y - 6.0 + 0.05, 0)))
	var rail := BoxShape3D.new(); rail.size = Vector3(5.3, 1.7, 0.9)
	for i in N: var a := (i + 0.5) * TAU / N; if not gate(a): _solid(rail, Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * (R - 2.6), Y + 0.85, cos(a) * (R - 2.6))))
	var ramp := BoxShape3D.new(); ramp.size = Vector3(11.4, 1.0, 13.2); var tilt := atan(0.36 / 1.05)
	for g in 4: var b := Basis(Vector3.UP, g * PI * 0.5); _solid(ramp, Transform3D(b * Basis(Vector3.RIGHT, tilt), b * Vector3(0, Y - 2.05 - 0.42, R + 5.9)))
	_bridge(data)

func _bridge(data: LadyData) -> void:
	## Pages laid out on the water from the southern stairs to the nearest dry ground there, wherever that is on this map.
	var z := R + 13.0; var sh := BoxShape3D.new(); sh.size = Vector3(5.4, 0.5, 6.4); var i := 0
	while z < 420.0 and World.I.ground(sin(z * 0.045) * 5.0, z) < 0.5:
		var at := Transform3D(Basis(Vector3.UP, sin(i * 2.4) * 0.10), Vector3(sin(z * 0.045) * 5.0, 0.55, z)); _solid(sh, at.translated(Vector3(0, -0.2, 0)))
		var n := _put(data.parts.page, Transform3D(at.basis * Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3(38, 34, 9)), at.origin), self, flowers); n.visible = false; n.set_meta("at", n.position); pages.append(n); z += 6.9; i += 1

# ------------------------------------------------------------------ coming and going
func raise(at_once := false) -> void:
	_build(); deck.visible = true; beam.visible = true; up = 1.0 if at_once else maxf(up, 0.001); if at_once: _arrive()

func _arrive() -> void:
	up = 1.0; there = true; deck.position.y = 0.0; body.collision_layer = 1; _ground(true); Game.poi.lectern(true)
	for i in pages.size(): pages[i].visible = true; pages[i].position = pages[i].get_meta("at")
	var p := Game.player; if p and Vector2(p.global_position.x, p.global_position.z).length() < R and p.global_position.y < Y: p.global_position.y = Y + 0.3; p.velocity = Vector3.ZERO

func sink() -> void:
	if there: _ground(false)
	there = false; up = 0.0; body.collision_layer = 0; deck.visible = false; beam.visible = false; k = 0.0; act = 0.0; act_to = 0; dome.visible = false; Game.poi.lectern(false); for n in pages: n.visible = false
	_restore()

func _ground(on_: bool) -> void:
	var W := World.I; var half := int((R + 4.0) / GroundGrid.STEP); var c := (GroundGrid.N - 1) / 2
	for j in range(-half, half + 1):
		for i in range(-half, half + 1):
			if Vector2(i, j).length() * GroundGrid.STEP > R - 1.0: continue
			var q := (c + j) * GroundGrid.N + c + i
			if on_: was.get_or_add(q, W.H[q]); W.H[q] = Y
			elif was.has(q): W.H[q] = was[q]
	W.high.update(GroundGrid.height_image(W.H))

func _process(dt: float) -> void:
	now += dt; if not Game.playing: known = 0.0; if up > 0.0: sink()
	if not Game.playing: return
	known += dt; var want := called()
	if want and up <= 0.0: raise(known < 2.5)      # it was here before you were
	elif not want and up > 0.0: sink()
	if up <= 0.0: return
	if up < 1.0: _rising(dt)
	if act_to == 4: after -= dt; if after <= 0.0: act_to = 0      # the morning passes into whatever day it is
	mat.set_shader_parameter("now", now); mat.set_shader_parameter("lit", lit); mat.set_shader_parameter("dusk", _w(2) * k)
	beam_mat.albedo_color.a = lerpf(beam_mat.albedo_color.a, 0.0 if Game.boss and Game.boss.type == "claude" or Game.bosses_down.has("claude") else 0.13 + 0.04 * sin(now * 1.7), 1.0 - exp(-dt * 1.5))
	lit = move_toward(lit, [0.35, 0.7, 1.0, 1.7, 0.5, 0.9][clampi(act_to, 0, 5)], dt * 0.5)
	for i in pages.size(): if there: var q: Vector3 = pages[i].get_meta("at"); pages[i].position.y = q.y + 0.05 * sin(now * 1.3 + i * 0.8)
	float_t = move_toward(float_t, 1.0 if act_to in [3, 5] else 0.0, dt * 0.22)      # in the end nothing holds the columns down any more
	if float_t > 0.0 or pillars.size() > 0 and pillars[0].position.y != Y:
		var f := smoothstep(0.0, 1.0, float_t)
		for i in pillars.size(): var a: float = pillars[i].get_meta("a") + f * (now - _from) * 0.05; pillars[i].position = Vector3(sin(a) * (R - 6.4 + 12.0 * f), Y + f * (9.0 + 5.0 * sin(i * 2.1) + 1.4 * sin(now * 0.8 + i)), cos(a) * (R - 6.4 + 12.0 * f)); pillars[i].basis = Basis.from_euler(Vector3(0.22 * f * sin(now * 0.4 + i), a, 0.22 * f * cos(now * 0.33 + i * 1.7))).scaled(Vector3.ONE * 1.35)
	_fence()
	if there and Game.player and near(World.I.cam_pos): _air(dt)

var inside := false; var after := 0.0
func _fence() -> void:
	## While she fights, nobody is thrown into the lake: whoever is in is caught at the rail by a curtain of light. Everybody else can still come up the stairs.
	var p := Game.player; if p == null or act_to < 1 or act_to == 4 and not (is_instance_valid(Game.boss) and Game.boss is Lady) or not there: inside = false; return
	var o := Vector2(p.global_position.x, p.global_position.z); var r := o.length(); if r < R - 6.0 and p.global_position.y > Y - 1.0: inside = true
	if r > R + 14.0: inside = false      # she was elsewhere, or came back to life elsewhere
	if not inside or r < R - 3.6: return
	var u := o / r; var n := Vector3(u.x, 0, u.y); p.global_position = Vector3(u.x * (R - 3.7), maxf(p.global_position.y, Y + 0.1), u.y * (R - 3.7)); var out := p.velocity.dot(n)
	if out > 0.0: p.velocity -= n * out * 1.4
	if out > 6.0: Fx.shell(p.center() + n * 1.2, 4.0, Color("ffc870"), 0.45); Fx.sparks(p.center() + n, Color("ffe0a0"), 8, 7.0); Sfx.play("ring", -12.0, 1.5)

var _from := 0.0; var _said := 0
func _rising(dt: float) -> void:
	var t0 := up * RISE; up = minf(up + dt / RISE, 1.0); var t := up * RISE; var here := World.I.cam_pos; var far := Vector2(here.x, here.z).length()
	if _said == 0: _said = 1; Game.banner.emit(Loc.t("The lake opens"), Loc.t("All three secrets are out, and somebody has been expecting you"), Color("ff9a4a")); Sfx.play("lady_rise", 0.0)
	var h := smoothstep(0.12, 0.93, up); deck.position.y = lerpf(-34.0, 0.0, 1.0 - pow(1.0 - h, 2.2)); beam_mat.albedo_color.a = 0.32 * smoothstep(0.0, 0.2, up)
	if far < 520.0:
		Fx.I.add_shake(0.22 * sin(PI * clampf(up, 0.0, 1.0)) * smoothstep(420.0, 60.0, far))
		for i in 10: var a := randf() * TAU; var o := Vector3(sin(a), 0, cos(a)); Fx.p(o * randf_range(R - 4.0, R + 8.0), o * randf_range(2, 9) + Vector3(0, randf_range(9, 24), 0), Color(0.92, 0.99, 1.0, 0.8), randf_range(1.0, 1.9), randf_range(0.6, 1.4), randf_range(2.0, 4.5), 15.0, 0.4)
		if int(t * 1.6) != int(t0 * 1.6): Fx.shell(Vector3(0, 0.5, 0), R * (0.5 + up), Color("ffca7a"), 1.1, true); Sfx.at("ring", Vector3(here.x * 0.5, 1, here.z * 0.5), -4.0, 0.7)
	if up >= 1.0: _said = 0; _arrive(); Fx.shell(Vector3(0, Y, 0), R * 1.5, Color("ffd890"), 1.2, true); Fx.I.add_shake(0.7 if far < 300.0 else 0.0); Sfx.play("lady_bell", -3.0 if far < 400.0 else -9.0)

# ------------------------------------------------------------------ her weather
func set_act(n: int) -> void:
	## 0: the sky everybody knows. 1 to 3: her first three movements. 4: the morning after. 5: the page behind the last one.
	if n == act_to: return
	if act_to == 0: act = float(n)
	if n == 3: _from = now
	after = 45.0
	act_to = n
func flash(v: float) -> void: surge = maxf(surge, v)
func pulse(v := 1.0) -> void: mat.set_shader_parameter("beat", Vector3(v, now, 0.0))
func _w(n: int) -> float: return clampf(1.0 - absf(act - n), 0.0, 1.0)

const LIGHT := [[], [Color("ff9a5c"), 1.15, Color("a878a0"), 0.62, Color("f0946a"), Vector3(-0.35, 0.34, -1.0)], [Color("ffb27a"), 0.62, Color("5a4c9a"), 0.72, Color("2c1638"), Vector3(-0.25, 0.75, -0.8)], [Color("ffc47a"), 1.45, Color("b0584a"), 0.70, Color("d8532a"), Vector3(0.0, 0.75, -0.9)], [Color("fff0d8"), 1.10, Color("a9c4e4"), 0.62, Color("e4e8f0"), Vector3(-0.35, 0.55, -1.0)], [Color("ffeedd"), 0.95, Color("8f8aa8"), 0.66, Color("b9b0b4"), Vector3(0.1, 0.9, -0.5)]]
func shade(W: World, dt: float) -> void:
	## Called by World after it has painted the sky: whoever is near sees hers instead.
	surge = move_toward(surge, 0.0, dt * 0.55); var near := smoothstep(R + 190.0, R + 100.0, Vector2(W.cam_pos.x, W.cam_pos.z).length()) * (1.0 if W.cam_pos.y < Geo.SKY_Y - 90.0 and W.realms.here == 0 else 0.0)
	k = move_toward(k, near if act_to > 0 else 0.0, dt * (0.45 if act_to != 4 else 0.3)); dome.visible = k > 0.002; W.water.material_override.set_shader_parameter("spell", Vector4(0, 0, 0, 0))
	if k <= 0.002: return
	act = move_toward(act, float(maxi(act_to, 1)), dt * 0.42); dome.global_position = W.cam_pos; dome_mat.set_shader_parameter("k", k); dome_mat.set_shader_parameter("act", act); dome_mat.set_shader_parameter("now", now); dome_mat.set_shader_parameter("surge", surge); dome_mat.set_shader_parameter("gloom", gloom); dome_mat.set_shader_parameter("still", still)
	var i := clampi(int(act), 1, 5); var j := mini(i + 1, 5); var f := act - i; var a: Array = LIGHT[i]; var b: Array = LIGHT[j]; var E := W.env
	W.sun.light_color = W.sun.light_color.lerp(a[0].lerp(b[0], f), k); W.sun.light_energy = lerpf(W.sun.light_energy, lerpf(a[1], b[1], f) + surge * 0.8, k); W.sun.visible = true
	E.ambient_light_color = E.ambient_light_color.lerp(a[2].lerp(b[2], f), k); E.ambient_light_energy = lerpf(E.ambient_light_energy, lerpf(a[3], b[3], f), k); var h: Color = a[4].lerp(b[4], f); E.fog_light_color = E.fog_light_color.lerp(h, k); E.fog_depth_begin = lerpf(E.fog_depth_begin, 90.0, k); E.fog_depth_end = lerpf(E.fog_depth_end, 620.0, k)
	var d: Vector3 = (-W.sun.global_basis.z * -1.0).lerp((a[5] as Vector3).lerp(b[5], f).normalized(), k); if d.length() > 0.05: W.sun.look_at_from_position(d.normalized() * 100.0, Vector3.ZERO, Vector3.UP)
	RenderingServer.global_shader_parameter_set("night", lerpf(W.night, _w(2) * 0.85, k)); W.water.material_override.set_shader_parameter("spell", Vector4(h.r, h.g, h.b, k))

func _restore() -> void: if World.I and World.I.water: World.I.water.material_override.set_shader_parameter("spell", Vector4(0, 0, 0, 0))

func _air(dt: float) -> void:
	## Petals and pages on the wind. More of them the further it gets.
	var n: float = (0.0 if still > 0.0 else [3.0, 14.0, 20.0, 46.0, 26.0, 40.0][clampi(act_to, 0, 5)]) * dt * Fx.I.detail; var c := World.I.cam_pos
	while n > 0.0:
		if randf() < n:
			var at := c + Vector3(randf_range(-34, 34), randf_range(-3, 17), randf_range(-34, 34)); var up_ := 1.6 if act_to in [3, 5] else -1.5; var paper := randf() < (0.22 if act_to < 5 else 0.85); var col: Color = Color("fff4de") if paper else [Color("ff8a3c"), Color("ffb866"), Color("ffe2b0")][randi() % 3]
			Fx.air(at, Vector3(randf_range(1.5, 4.0), up_ + randf_range(-0.7, 0.7), randf_range(-1.5, 1.5)), col, randf_range(4.0, 7.0), 0.20 if paper else 0.12, 0.17 if paper else 0.10, 0.0 if act_to != 3 else 0.6, 0.0, 1.0, randf_range(-3.0, 3.0))
		n -= 1.0
