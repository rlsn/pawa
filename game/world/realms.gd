class_name Realms
extends Node3D
## The three hidden places: their ground, the ways in and out, and what is different while you are there.
## Geo.REALMS says where they lie. Everything else in the game finds them by position, like any other country.

static var I: Realms
const N := Geo.RN
const C := 32                  # squares per chunk
const NAMES := ["", "sky", "cave", "sea"]
const FADE := [Color("bfe0ff"), Color("ffffff"), Color("08060c"), Color("0b2b45")]
const WHIRL := 30.0            # how far the whirlpool reaches
const BREATH := 55.0           # seconds of air

var data: RealmData
var lit: Array = []            # bytes of the light maps
var tex: Array = [null]        # for the map page
var ground: Array = []         # one material per realm
var jobs: Array = []           # chunks still to be built, [realm, x, z]
var here := 0                  # where the camera is
var going := -1; var go_t := 0.0; var calm := 0.0
var air := 1.0; var gasp := 0.0; var warned := false
var amb := Color.BLACK
var lamps: Array = []          # one for every player, then a few that ride on shots
var flares: Array = []         # [light, seconds left]
var whirl: MeshInstance3D; var isle: Node3D; var isle_mat := StandardMaterial3D.new(); var bed: MeshInstance3D; var top: MeshInstance3D
var veil := ColorRect.new()

func _init() -> void: I = self

func setup(world: WorldData) -> void:
	## Adds what stands here to the world's own lists, before anything is built from them.
	data = load("res://data/realms.res")
	for q in [[data.kit, world.kit], [data.props, world.props]]: for c in q[0]: q[1][c] = q[0][c]
	world.boxes.append_array(data.boxes)
	var all := data.poi + [{"t": "hatch", "p": Geo.REALMS[2].gate, "b": Geo.B.LAVA, "to": 2}]
	for p in all: var d: Dictionary = p.duplicate(); d.id = world.poi.size(); world.poi.append(d)
	for r in 3:
		lit.append((data.lit[r] as Image).get_data()); tex.append(ImageTexture.create_from_image(data.map[r]))
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/realm.gdshader"); m.set_shader_parameter("water", 1.0 if r == 2 else 0.0); ground.append(m)
		for j in 4: for i in 4: jobs.append([r + 1, i, j])

func _ready() -> void:
	bed = _sheet(0, Vector3(3200, Geo.BED, -2400), 2300.0, 90, Color("c3d8f2"), Color("ffffff")); top = _sheet(1, Vector3(3200, Geo.SURFACE, 2400), 900.0, 1, Color("3f9fc4"), Color("d8fbff"))
	whirl = _sheet(2, Geo.REALMS[3].gate + Vector3(0, 0.28, 0), WHIRL * 2.0, 1, Color("1f7fb0"), Color("e8fbff"))
	isle = Node3D.new(); isle.position = Geo.REALMS[1].gate; add_child(isle); var m := Mk.new(); var r := RandomNumberGenerator.new(); r.seed = 4      # what you can see of it from the ground
	m.cyl(Vector3(0, -16, 0), 4.0, 46.0, 34.0, Color("a79fc4"), 11); m.cyl(Vector3(0, 2, 0), 46.0, 43.0, 3.0, Color("8fd8b4"), 11); for k in 6: m.cyl(Vector3(r.randf_range(-26, 26), 9, r.randf_range(-26, 26)), 2.4, 1.6, r.randf_range(8, 20), Color("eef1fb"), 5)
	for k in 34: var a := r.randf() * TAU; var d := r.randf_range(38, 96); var s := r.randf_range(12, 26); m.ball(Vector3(cos(a) * d, r.randf_range(-24, -8), sin(a) * d), Vector3(s, s * 0.42, s), Color("fbfcff"), 8, 5, 0.05)
	for k in m.c.size(): m.c[k] = m.c[k] * (0.86 + 0.14 * m.n[k].y); m.c[k].a = 1.0
	isle_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; isle_mat.vertex_color_use_as_albedo = true; isle_mat.vertex_color_is_srgb = true
	var n := MeshInstance3D.new(); n.mesh = m.mesh(); n.material_override = isle_mat; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; isle.add_child(n)
	for k in 9: var l := OmniLight3D.new(); l.visible = false; l.light_specular = 0.0; l.omni_attenuation = 1.1; add_child(l); lamps.append(l)
	var cl := CanvasLayer.new(); cl.layer = 4; add_child(cl); cl.add_child(veil); veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); veil.mouse_filter = Control.MOUSE_FILTER_IGNORE; veil.color = Color(0, 0, 0, 0); veil.visible = false

func _sheet(mode: int, p: Vector3, size: float, sub: int, a: Color, b: Color) -> MeshInstance3D:
	var q := PlaneMesh.new(); q.size = Vector2(size, size); q.subdivide_width = sub; q.subdivide_depth = sub; var n := MeshInstance3D.new(); n.mesh = q; n.position = p; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/sheet.gdshader"); m.set_shader_parameter("mode", mode); m.set_shader_parameter("a", a); m.set_shader_parameter("b", b); n.material_override = m; add_child(n); return n

# ------------------------------------------------------------------ asking about the ground. x is always past Geo.realm
func height(x: float, z: float) -> float:
	var r := Geo.realm_at(x, z); var c: Vector2 = Geo.REALMS[r].c; var fx := (x - c.x + Geo.RHALF) * 0.25; var fz := (z - c.y + Geo.RHALF) * 0.25
	if fx < 0.0 or fz < 0.0 or fx >= N - 1.0 or fz >= N - 1.0: return [0.0, Geo.BED, 20.0, 98.0][r]
	var i := int(fx); var j := int(fz); if r == 1 and data.open[0][j * (N - 1) + i] == 0: return Geo.BED
	return _mix(data.floors[r - 1], j * N + i, fx - i, fz - j)
func _mix(H: PackedFloat32Array, k: int, fx: float, fz: float) -> float:
	var a := H[k]; var b := H[k + 1]; var c := H[k + N]; var d := H[k + N + 1]
	return a + (b - a) * fx + (c - a) * fz if fx + fz <= 1.0 else d + (c - d) * (1.0 - fx) + (b - d) * (1.0 - fz)
func blocked(x: float, z: float) -> bool:
	var r := Geo.realm_at(x, z); var c: Vector2 = Geo.REALMS[r].c; var i := int((x - c.x + Geo.RHALF) * 0.25); var j := int((z - c.y + Geo.RHALF) * 0.25)
	return i < 0 or j < 0 or i >= N - 1 or j >= N - 1 or data.open[r - 1][j * (N - 1) + i] != 1
static func inside(p: Vector3) -> bool:
	## Room for a whole body, and not in the rock around the caves.
	if Geo.realm_at(p.x, p.z) != 2: return true
	return not World.I.blocked(p.x, p.z) and maxf(p.y, World.I.height(p.x, p.z)) + 1.85 < World.I.roof(p.x, p.z)
func roof(x: float, z: float) -> float:
	## As high as anything can fly here.
	var r := Geo.realm_at(x, z); if r != 2: return Geo.SURFACE if r == 3 else 1e9
	var c: Vector2 = Geo.REALMS[2].c; var fx := clampf((x - c.x + Geo.RHALF) * 0.25, 0.0, N - 1.01); var fz := clampf((z - c.y + Geo.RHALF) * 0.25, 0.0, N - 1.01); return _mix(data.tops[1], int(fz) * N + int(fx), fx - int(fx), fz - int(fz))
func light_at(p: Vector3) -> Color:
	var r := Geo.realm_at(p.x, p.z); if r == 0: return Color.WHITE
	var c: Vector2 = Geo.REALMS[r].c; var k := (clampi(roundi((p.z - c.y + Geo.RHALF) * 0.25), 0, N - 1) * N + clampi(roundi((p.x - c.x + Geo.RHALF) * 0.25), 0, N - 1)) * 3; var b: PackedByteArray = lit[r - 1]
	return Color(b[k] / 127.5, b[k + 1] / 127.5, b[k + 2] / 127.5)
func dark(p: Vector3) -> bool: return p.x > 1900.0 and Geo.realm_at(p.x, p.z) > 1 and light_at(p).get_luminance() < 0.22 and Weather.I.at(p).get("lit", 0.0) == 0.0
static func spot(r: int, p: Vector3) -> Vector3: var c: Vector2 = Geo.REALMS[r].c; return Vector3(c.x + p.x, World.I.height(c.x + p.x, c.y + p.z) + p.y, c.y + p.z)
static func entry(r: int) -> Vector3: return spot(r, Geo.REALMS[r].in) + Vector3(0, 0.4 if r == 2 else 0.0, 0)

# ------------------------------------------------------------------ building it, a chunk at a time while nobody is looking
func ensure(r: int) -> void:
	for i in range(jobs.size() - 1, -1, -1): if jobs[i][0] == r: _chunk(jobs[i]); jobs.remove_at(i)

func _chunk(q: Array) -> void:
	var r: int = q[0]; var o := Vector3(Geo.REALMS[r].c.x - Geo.RHALF + q[1] * C * 4.0, 0, Geo.REALMS[r].c.y - Geo.RHALF + q[2] * C * 4.0); var H: PackedFloat32Array = data.floors[r - 1]; var T: PackedFloat32Array = data.tops[r - 1]; var O: PackedByteArray = data.open[r - 1]
	var cb: PackedByteArray = data.col[r - 1].get_data(); var lb: PackedByteArray = lit[r - 1]; var layers := 1 if r == 3 else 2; var W := C + 1
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var u := PackedVector2Array(); var w := PackedVector2Array(); var ix := PackedInt32Array()
	for l in layers:
		var A := H if l == 0 else T
		for j in W: for i in W:
			var x: int = q[1] * C + i; var z: int = q[2] * C + j; var k := z * N + x; v.append(Vector3(i * 4.0, A[k], j * 4.0))
			var d := Vector3(A[z * N + maxi(x - 1, 0)] - A[z * N + mini(x + 1, N - 1)], 8.0, A[maxi(z - 1, 0) * N + x] - A[mini(z + 1, N - 1) * N + x]).normalized(); n.append(d if l == 0 else -d)
			var s := 1.0 if l == 0 else (0.72 if r == 2 else 0.62); var t := Color(cb[k * 3] / 255.0 * s, cb[k * 3 + 1] / 255.0 * s, cb[k * 3 + 2] / 255.0 * s, 1.0 - l); c.append(t if r != 1 or l == 0 else Color(0.50, 0.46, 0.62, 0.0)); if l == 1 and cb[k * 3] > 240: c[-1] = Color(0.27, 0.21, 0.21, 0.0)
			u.append(Vector2(lb[k * 3] / 255.0, lb[k * 3 + 1] / 255.0)); w.append(Vector2(lb[k * 3 + 2] / 255.0, 0))
		var b := l * W * W
		for j in C: for i in C:
			if O[(q[2] * C + j) * (N - 1) + q[1] * C + i] == 0: continue
			var a := b + j * W + i; ix.append_array([a, a + 1, a + W, a + 1, a + W + 1, a + W] if l == 0 else [a, a + W, a + 1, a + 1, a + W, a + W + 1])
	if ix.is_empty(): return
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_COLOR] = c; arr[Mesh.ARRAY_TEX_UV] = u; arr[Mesh.ARRAY_TEX_UV2] = w; arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); var g := MeshInstance3D.new(); g.mesh = m; g.material_override = ground[r - 1]; g.position = o; add_child(g)
	if r == 2: g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var body := StaticBody3D.new(); body.collision_layer = 1; body.collision_mask = 0; body.set_meta("ground", true); body.position = o; var cs := CollisionShape3D.new(); var sh := m.create_trimesh_shape(); sh.backface_collision = true; cs.shape = sh; body.add_child(cs); add_child(body)

# ------------------------------------------------------------------ in and out
func go(to: int) -> void:
	if going >= 0 or Game.player == null or Game.player.down: return
	going = to; go_t = 0.0; veil.color = Color(FADE[to if to > 0 else here], 0.0); veil.visible = true; Sfx.play(["blink", "pad", "doors", "splash"][to if to > 0 else here], -3.0, 0.7)

func _arrive() -> void:
	var P := Game.player; var from := Geo.realm_at(P.global_position.x, P.global_position.z); var to := going; var v := P.velocity; calm = 4.0; air = 1.0
	if to > 0:
		ensure(to); P.global_position = entry(to); P.yaw = 0.0; P.velocity = [Vector3.ZERO, Vector3(0, 14, -6), Vector3.ZERO, Vector3(0, -7, -4)][to]; P.pitch = -0.1
		if not Game.tut.has("realm%d" % to): Game.did("realm%d" % to); Game.save(); Game.toast(Loc.t("You found a place that is on no map"), Geo.BIOME_COLOR[Geo.REALMS[to].b], "map", Loc.t(HINT[to]))
	else:
		var g: Vector3 = Geo.REALMS[from].gate
		match from:
			1: P.global_position = Vector3(g.x, Geo.SKY_GATE - 14.0, g.z); P.velocity = Vector3(v.x, minf(v.y, -4.0), v.z)
			2: P.global_position = g + Vector3(0, 0.5, 4.0); P.velocity = Vector3.ZERO
			3: var u := Vector3(-g.x, 0, -g.z).normalized(); P.global_position = Vector3(g.x, -0.9, g.z) + u * (WHIRL + 8.0); P.velocity = u * 8.0; Sfx.play("splash", -4.0)
	P.iframe = maxf(P.iframe, 2.0); P.swim = false; P.fall_v = 0.0; World.I.cam_pos = P.global_position; World.I.fog_tint = Color.WHITE; amb = light_at(P.global_position); Weather.I.at_biome = -1
	for _i in 9: World.I.stream_props(P.global_position)

const HINT := ["", "The clouds below throw you back up. Log out at the edge of the first island.", "Most of it is dark. Fire, light and anything that glows will show you the way.", "You swim where you look. Watch your air: bubbles fill it up again."]

func _physics_process(dt: float) -> void:
	if not Game.playing or Game.player == null: going = -1; veil.visible = false; return
	calm = maxf(calm - dt, 0.0)
	if going >= 0:
		go_t += dt; veil.color.a = clampf(go_t / 0.28, 0.0, 1.0) if go_t < 0.36 else clampf(1.0 - (go_t - 0.5) / 0.7, 0.0, 1.0)
		if go_t >= 0.32 and go_t - dt < 0.32: _arrive()
		if go_t > 1.2: going = -1; veil.visible = false
	for q in Game.puppets.values(): if q.position.x > 1900.0 and not jobs.is_empty(): ensure(Geo.realm_at(q.position.x, q.position.z))      # the host fights for everybody
	var P := Game.player; var p := P.global_position; var r := Geo.realm_at(p.x, p.z)
	if r == 0:
		if going >= 0 or calm > 0.0 or P.down: return
		var o := Vector2(p.x, p.z) - Vector2(Geo.REALMS[1].gate.x, Geo.REALMS[1].gate.z)
		if p.y > Geo.SKY_GATE and o.length() < 100.0: go(1); return
		var g: Vector3 = Geo.REALMS[3].gate - p; g.y = 0.0; var d := g.length()
		if P.swim and d < WHIRL:
			var i := g.normalized(); var k := 1.0 - d / WHIRL
			P.velocity += (i * 1.5 + i.cross(Vector3.UP) * 0.8) * (k + 0.35) * 16.0 * dt                      # at the edge you can still swim away
			if d < 18.0: var y := P.velocity.y; P.velocity = P.velocity.lerp(i * 9.0 + i.cross(Vector3.UP) * d * 0.9, 1.0 - exp(-dt * 7.0 * k)); P.velocity.y = y      # further in it has you, and the circles get smaller
			if d < 6.0: go(3)
		return
	if r == 1 and p.y < Geo.BED + 0.6 and P.velocity.y <= 0.0:
		if P.down: P.global_position.y = Geo.BED + 0.6; P.velocity.y = 0.0
		else: P.velocity.y = 0.0; P.launch(41.0); P.jumps = 1 + int(Game.stat("jumps")); Sfx.play("pad", -7.0, 0.6); Fx.smoke(p, Color(1, 1, 1, 0.9), 14, 2.6, 2.0); Fx.shell(p, 4.0, Color.WHITE, 0.4, true)
	if r == 3:
		if p.y > Geo.SURFACE - 1.0 and P.velocity.y > 0.0 and calm <= 0.0: go(0); return
		_breathe(dt, P)
	else: air = 1.0

func _breathe(dt: float, P: Player) -> void:
	var p := P.global_position; var fresh: bool = Weather.I.at(p).has("air") or vent_near(p)
	air = clampf(air + (dt * 0.55 if fresh else -dt / (BREATH * (1.0 + Game.stat("fins")))), 0.0, 1.0)
	if fresh and air < 1.0 and randf() < 0.3: Fx.p(P.center() + Fx.rv(), Vector3(0, 3, 0), Color("bff4ff"), 0.8, 0.16, 0.05)
	if air > 0.3: warned = false
	elif not warned: warned = true; Game.toast(Loc.t("Running out of air. Look for bubbles."), Color("8fe8ff")); Sfx.play("deny", -6.0)
	if air > 0.0 or P.down: gasp = 0.0; return
	gasp += dt; if gasp > 0.5: gasp = 0.0; P.hurt(P.max_hp * 0.045, 0, Vector3.ZERO, null, true); Fx.p(P.center(), Vector3(0, 4, 0), Color("bff4ff"), 0.9, 0.3, 0.1)

var vents: Array = []
func vent_near(p: Vector3) -> bool:
	if vents.is_empty(): vents = World.I.data.poi.filter(func(q): return q.t == "vent").map(func(q): return q.p)
	return vents.any(func(v): return absf(v.x - p.x) < 6.5 and absf(v.z - p.z) < 6.5 and p.y > v.y - 2.0 and p.y < v.y + 60.0)

# ------------------------------------------------------------------ light and air
func shade(W: World, dt: float, top_c: Color, hor_c: Color) -> void:
	## Called by World after it has painted the sky, with the camera in a hidden place.
	var L := Weather.I.look; var E := W.env; amb = amb.lerp(light_at(W.cam_pos), 1.0 - exp(-dt * 2.5)); var f := Weather.I.flash
	match here:
		1:
			var h := hor_c.lerp(Color.WHITE * (1.0 - W.night * 0.75), 0.35); E.fog_light_color = h; E.fog_depth_end = minf(620.0, L.far); W.sky_mat.set_shader_parameter("hor_col", h)
			bed.material_override.set_shader_parameter("a", Color("a9c3e6").lerp(Color("2a3560"), W.night)); bed.material_override.set_shader_parameter("b", Color("ffffff").lerp(Color("7f8cc0"), W.night).lerp(Weather.I.hor, L.t * 0.5))
		2:
			var on: float = L.lit; W.sun.visible = false; E.ambient_light_color = Color(0.075, 0.065, 0.10) + amb * 0.62 + Color(0.62, 0.60, 0.52) * on + Color(1, 1, 1) * f; E.ambient_light_energy = 1.0
			var k := (Color(0.020, 0.014, 0.028) + amb * 0.10).lerp(Color(0.34, 0.31, 0.27), on * 0.8).lerp(Weather.I.hor, L.t * 0.18); E.fog_light_color = k; E.fog_depth_begin = 12.0; E.fog_depth_end = lerpf(190.0, 330.0, on); ground[1].set_shader_parameter("glow", 1.0 + on)
			for q in ["top_col", "hor_col", "sun_col"]: W.sky_mat.set_shader_parameter(q, Color.BLACK)
		3:
			var k := smoothstep(6.0, 86.0, W.cam_pos.y) * (1.0 - W.night * 0.55); W.sun.light_energy *= 0.55 * k; W.sun.light_color = Color("8fdcff"); E.ambient_light_color = Color(0.10, 0.20, 0.32).lerp(Color(0.36, 0.62, 0.78), k) + amb * 0.42 + Color(0.25, 0.5, 0.45) * L.lit; E.ambient_light_energy = 1.0
			var h := Color("04182c").lerp(Color("2b86ac"), k).lerp(Weather.I.hor, L.t * 0.45); E.fog_light_color = h; E.fog_depth_begin = 3.0; E.fog_depth_end = minf(lerpf(70.0, 150.0, k) * (1.0 + 0.6 * L.lit), L.far); ground[2].set_shader_parameter("water", 0.4 + k)
			for q in ["top_col", "hor_col", "sun_col"]: W.sky_mat.set_shader_parameter(q, h)
	if here == 3 and ink > 0.0: var i := clampf(ink, 0.0, 1.0); E.fog_depth_end = lerpf(E.fog_depth_end, 24.0, i); E.fog_light_color = E.fog_light_color.lerp(Color("0a0416"), i * 0.9); E.fog_depth_begin = lerpf(E.fog_depth_begin, 1.0, i)
	if here > 1: RenderingServer.global_shader_parameter_set("night", 1.0); RenderingServer.global_shader_parameter_set("wet", 0.0)

func _process(dt: float) -> void:
	if not jobs.is_empty() and Engine.get_process_frames() % 3 == 0 and World.I.env: _chunk(jobs.pop_front())
	var c := World.I.cam_pos; here = Geo.realm_at(c.x, c.z); whirl.visible = here == 0 and c.distance_to(whirl.position) < 700.0; isle.visible = here == 0; bed.visible = here == 1; top.visible = here == 3
	isle.position.y = Geo.REALMS[1].gate.y + sin(World.I.gt * 0.3) * 1.5; isle.rotation.y = World.I.gt * 0.01; isle_mat.albedo_color = Color.WHITE.lerp(Color(0.30, 0.34, 0.55), World.I.night)
	Fx.gain = 1.0 if here < 2 else 2.2; ink = maxf(ink - dt, 0.0); _glow(dt)
	if not Game.playing: return
	if here == 0 and whirl.visible and randf() < 0.5: var a := randf() * TAU; var d := randf_range(6, 26); var o := Vector3(cos(a), 0, sin(a)); Fx.p(whirl.position + o * d, o.cross(Vector3.UP) * -12.0 - o * 4.0, Color(0.9, 1, 1, 0.8), 0.7, 0.25, 0.1)
	if here == 3:
		for v in vents:
			if Vector2(v.x - c.x, v.z - c.z).length() < 90.0 and randf() < 0.35: Fx.p(v + Vector3(randf_range(-2.5, 2.5), 0.5, randf_range(-2.5, 2.5)), Vector3(0, randf_range(7, 11), 0), Color(0.8, 0.97, 1.0, 0.75), 3.4, randf_range(0.12, 0.34), 0.3)
		if randf() < 0.5: Fx.p(c + Vector3(randf_range(-22, 22), randf_range(-10, 10), randf_range(-22, 22)), Vector3(0.2, 0.3, 0), Color(0.7, 0.9, 1.0, 0.35), 4.0, 0.05, 0.04)
	elif here == 2 and randf() < 0.25: Fx.p(c + Vector3(randf_range(-18, 18), randf_range(-4, 7), randf_range(-18, 18)), Vector3(0, 0.25, 0), Color(1.0, 0.8, 0.55, 0.3), 4.0, 0.05, 0.03)

func _glow(dt: float) -> void:
	## Everybody carries a little light in the dark places, and shots light up what they pass.
	for i in range(flares.size() - 1, -1, -1):
		var f: Array = flares[i]; f[1] -= dt; f[0].light_energy = 2.6 * clampf(f[1], 0.0, 1.0) * randf_range(0.88, 1.0); if f[1] <= 0.0: f[0].queue_free(); flares.remove_at(i)
	if here < 2 or not Game.playing or Game.player == null:
		for l in lamps: l.visible = false
		return
	var who := Game.players(); var i := 0
	for p in who:
		if i >= 6: break
		var g := glows(p); var l: OmniLight3D = lamps[i]; l.visible = true; l.position = p.global_position + Vector3(0, 2.3, 0); l.omni_range = 15.0 + 23.0 * g; l.light_energy = 0.8 + 1.9 * g; l.light_color = Color("ffe2b8"); i += 1
	while i < 6: lamps[i].visible = false; i += 1
	var pr := Combat.I.projs; var k := 0; var n := pr.size()
	for j in range(n - 1, maxi(n - 24, -1), -1):
		if k >= 3: break
		var q = pr[j]; if q.c.team != 0 or q.d.v == "none" or q.pos.distance_to(World.I.cam_pos) > 80.0: continue
		var l: OmniLight3D = lamps[6 + k]; l.visible = true; l.position = q.pos; l.light_color = q.col; l.omni_range = 9.0 + 3.0 * q.size; l.light_energy = 1.3; k += 1
	while k < 3: lamps[6 + k].visible = false; k += 1

static func glows(p: Node3D) -> float:
	if p == Game.player: return minf(Game.stat("glow"), 2.0) + (0.5 if Game.player.burn > 0.0 else 0.0)
	var n := 0.0; for w in Game.peer_powers.get(p.pid, []): n += w.slots.count("p_glow")
	return minf(n, 2.0)

var ink := 0.0                 # seconds of ink in the water
func flare(p: Vector3, col: Color, secs: float) -> void:
	if here < 2 and Geo.realm_at(p.x, p.z) < 2: return
	if flares.size() > 5: flares[0][0].queue_free(); flares.pop_front()
	var l := OmniLight3D.new(); l.position = p; l.light_color = col; l.omni_range = 30.0; l.light_energy = 2.6; l.light_specular = 0.0; add_child(l); flares.append([l, secs])
