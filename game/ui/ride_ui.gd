class_name RideUi
extends Scr
## The metro ride: doors shut, the train crosses from the country you are in to the one you picked, doors open.
## The jump itself happens behind closed doors, so the new place is loaded by the time you see it.
const SHUT := 0.42; const CUT := 2.55; const LAST := 4.55; const END := 5.45      # seconds: doors closed, inside the carriage, doors closed again, over
const FLOOR := 6.7
const B := Geo.B
const SIGHTS := {B.PLAINS: ["oak", "birch", "bush", "lamp", "car"], B.FOREST: ["pine", "oak", "pine", "shroom", "bush"], B.SNOW: ["snowpine", "crystal", "snowpine", "rock"], B.DESERT: ["cactus", "rock", "drybush", "cactus"], B.TOXIC: ["barrel", "dead", "shroom", "barrel"],
	B.ISLAND: ["palm", "bush", "palm", "rock"], B.CITY: ["lamp", "vending", "car", "lamp"], B.GRAVE: ["grave", "maple", "dead", "jacko", "grave"], B.ZEN: ["cherry", "bamboo", "toro", "cherry"], B.LAVA: ["basalt", "ember", "dead", "basalt"], B.VOID: ["glitch", "window", "server", "glitch"]}
const FAR := {B.PLAINS: "hill", B.FOREST: "hill", B.SNOW: "peak", B.DESERT: "mesa", B.TOXIC: "stack", B.ISLAND: "isle", B.CITY: "tower", B.GRAVE: "hill", B.ZEN: "hill", B.LAVA: "volcano", B.VOID: "slab"}
const SKY := {B.PLAINS: ["3f9be8", "cfeeff"], B.FOREST: ["4aa3c8", "d8f0d8"], B.SNOW: ["7ab8f0", "f4f8ff"], B.DESERT: ["3f8fd8", "ffdca8"], B.TOXIC: ["6a8a3a", "d8e07a"], B.ISLAND: ["2a9df0", "d8fbff"],
	B.CITY: ["4a6ad8", "ffd0c0"], B.GRAVE: ["4a3a7a", "f0a878"], B.ZEN: ["8ab0f0", "ffd8e8"], B.LAVA: ["3a2030", "f07a4a"], B.VOID: ["0c0f2a", "4a5ad0"]}

var vp: SubViewport; var cam: Camera3D; var env: Environment; var train: Node3D; var near: Node3D; var land: Node3D; var hero: Rig; var guest: Rig
var from := {}; var to := {}; var t := 0.0; var stage := 0; var x := 0.0
func on() -> bool: return visible

func open(a: Dictionary, b: Dictionary) -> void:
	## a and b are stations: {n, p}
	from = {"n": a.n, "b": World.I.biome(a.p.x, a.p.z, a.p.y)}; to = {"n": b.n, "b": World.I.biome(b.p.x, b.p.z, b.p.y), "p": b.p}; t = 0.0; stage = 0; show_up(); Sfx.play("doors", -2.0)
	if vp == null: _set_up()
	_dress_up(); Game.player.iframe = END + 2.5

func close() -> void:
	if not visible: return
	if stage == 0: _go()
	visible = false; get_viewport().disable_3d = false; vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; land.queue_free(); land = null; hero.queue_free(); guest.queue_free()

func _go() -> void: stage = 1; Game.player.teleport(to.p + Vector3(0, 0.4, 2.6), true); Game.player.velocity = Vector3.ZERO

func _set_up() -> void:
	vp = MuseumUi.room(self, Vector2i(1280, 720)); vp.transparent_bg = false; cam = vp.get_node("cam"); cam.far = 900.0
	for c in vp.get_children(): if c is WorldEnvironment: env = c.environment
	env.ambient_light_color = Color("b8b8e0"); env.ambient_light_energy = 0.6; env.background_mode = Environment.BG_SKY; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.sky = Sky.new(); env.sky.radiance_size = Sky.RADIANCE_SIZE_32; env.sky.sky_material = ProceduralSkyMaterial.new()
	train = Node3D.new(); vp.add_child(train)
	for i in 3: _mesh(train, _car(i), Vector3((1 - i) * 13.6, FLOOR, 0), Color("fff3b0"))
	near = _mesh(train, _side(Mk.new(), 1.5), Vector3(0, FLOOR, 0), Color("fff3b0"))

func _mesh(p: Node3D, m: Mk, at: Vector3, glow: Color) -> MeshInstance3D: var mi := MeshInstance3D.new(); mi.mesh = m.mesh(); mi.material_override = MuseumUi.mat_of(glow); mi.position = at; p.add_child(mi); return mi

func _side(m: Mk, z: float) -> Mk:
	## One long wall with windows: yellow below, ink above, a pink line between.
	m.box(Vector3(0, 0.42, z), Vector3(13.2, 0.95, 0.12), Kit.SUN); m.box(Vector3(0, 0.82, z), Vector3(13.24, 0.16, 0.15), Kit.HOT); m.box(Vector3(0, 2.55, z), Vector3(13.2, 0.55, 0.12), Kit.SUN)
	for i in 7: m.box(Vector3(-6.45 + i * 2.15, 1.6, z), Vector3(0.32, 1.5, 0.12), Kit.SUN)
	for i in 6: m.box(Vector3(-5.375 + i * 2.15, 0.93, z), Vector3(1.85, 0.08, 0.16), Color("e8e4f4"))
	return m

func _car(i: int) -> Mk:
	var m := Mk.new(); _side(m, -1.5)
	if i != 1: _side(m, 1.5)
	m.box(Vector3(0, -0.1, 0), Vector3(13.2, 0.2, 3.1), Color("4a4468")); m.box(Vector3(0, 2.9, 0), Vector3(13.3, 0.2, 3.2), Kit.INK); m.box(Vector3(0, 3.08, 0), Vector3(9.0, 0.24, 1.8), Color("3a3163")); m.box(Vector3(0, 2.76, 0), Vector3(12.0, 0.05, 0.5), Color(1, 1, 1, 0))
	for s in [-1, 1]:
		m.box(Vector3(s * 6.6, 1.4, 0), Vector3(0.16, 3.0, 3.1), Color("e0a020")); m.box(Vector3(s * 4.3, -0.55, 0), Vector3(2.6, 0.6, 2.0), Color("1d1836")); m.box(Vector3(s * 3.4, 0.45, -1.1), Vector3(4.6, 0.12, 0.7), Color("3f7cc2")); m.box(Vector3(s * 3.4, 0.85, -1.38), Vector3(4.6, 0.6, 0.1), Color("3f7cc2"))
		m.cyl(Vector3(s * 1.15, 1.4, -0.75), 0.035, 0.035, 2.8, Color("d8dcea"), 6)
	m.at(Vector3(0, 2.32, -0.35), Vector3(0, 0, PI / 2)); m.cyl(Vector3.ZERO, 0.03, 0.03, 12.6, Color("d8dcea"), 6); m.at()
	for q in 9: m.box(Vector3(-5.6 + q * 1.4, 2.17, -0.35), Vector3(0.04, 0.28, 0.04), Color("ece8f8")); m.box(Vector3(-5.6 + q * 1.4, 2.0, -0.35), Vector3(0.17, 0.06, 0.06), Color("ece8f8"))
	if i == 0: m.box(Vector3(7.3, 0.75, 0), Vector3(1.4, 1.6, 3.0), Kit.SUN, 0.9); m.box(Vector3(7.15, 2.05, 0), Vector3(1.0, 1.3, 2.8), Kit.INK, 0.8); m.box(Vector3(8.02, 0.95, 0.95), Vector3(0.1, 0.3, 0.45), Color(1, 1, 1, 0)); m.box(Vector3(8.02, 0.95, -0.95), Vector3(0.1, 0.3, 0.45), Color(1, 1, 1, 0)); m.box(Vector3(7.98, 0.45, 0), Vector3(0.12, 0.18, 2.6), Kit.HOT)
	return m

func _dress_up() -> void:
	land = Node3D.new(); vp.add_child(land); var rng := RandomNumberGenerator.new(); rng.seed = hash(from.n + to.n); var same: bool = from.b == to.b
	var track := Mk.new(); track.box(Vector3(130, FLOOR - 1.35, 0), Vector3(520, 0.5, 4.6), Color("8f97a8")); for s in [-1, 1]: track.box(Vector3(130, FLOOR - 1.02, s * 0.75), Vector3(520, 0.16, 0.12), Color("d8dcea")); track.box(Vector3(130, FLOOR - 0.95, s * 2.25), Vector3(520, 0.5, 0.12), Color("b8bfcc"))
	for i in 34: track.box(Vector3(-120 + i * 15.0, 2.4, 0), Vector3(1.4, 6.0, 1.8), Color("a0a8b8"), 0.8); track.box(Vector3(-113 + i * 15.0, FLOOR + 1.0, -2.6), Vector3(0.16, 4.8, 0.16), Color("5a6078"))
	_mesh(land, track, Vector3.ZERO, Color.WHITE)
	for side in 2:                      # where we come from up to x = 60, where we are going after that
		var b: int = to.b if side == 1 or same else from.b; var x0 := -170.0 if side == 0 else 60.0; var x1 := 60.0 if side == 0 else 400.0; var c: Color = Geo.BIOME_COLOR[b]; var g := Mk.new()
		if b == B.ISLAND: g.box(Vector3((x0 + x1) * 0.5, -0.6, -170), Vector3(x1 - x0, 1.0, 270), Color("2fb8d8")); g.box(Vector3((x0 + x1) * 0.5, -0.5, 0), Vector3(x1 - x0, 1.0, 74), Color("f0dfa8"))
		else: g.box(Vector3((x0 + x1) * 0.5, -0.5, -110), Vector3(x1 - x0, 1.0, 400), c.lerp(Color("6a8a5a"), 0.15) if b != B.VOID else Color("1a2048"))
		for i in 26: var fx := rng.randf_range(x0, x1); g.cyl(Vector3(fx, 0.02, rng.randf_range(-60, 6)), 6.0, 5.6, 0.1, (c if b != B.ISLAND else Color("f0dfa8")).darkened(rng.randf_range(0.03, 0.12)) if b != B.VOID else Color("26307a"), 9)
		for i in int((x1 - x0) / 15.0): _far(g, FAR[b], Vector3(x0 + i * 15.0 + rng.randf_range(-6, 6), 0, rng.randf_range(-190, -95)), c, rng)
		_mesh(land, g, Vector3.ZERO, Color("ffcf6a") if b != B.VOID else Color("3dd8f5"))
		var kinds: Array = SIGHTS[b]; var per := {}
		for i in int((x1 - x0) * 0.62):
			var k: String = kinds[i % kinds.size()]; var z := -7.0 - pow(rng.randf(), 1.5) * 75.0; var s := rng.randf_range(0.8, 1.35) * (0.0 + 1.0 if z > -30.0 else 1.25)
			if not per.has(k): per[k] = []
			per[k].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(rng.randf_range(x0, x1), 0, z)))
		for k in per:
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = PropLib.build(k); mm.instance_count = per[k].size(); for i in per[k].size(): mm.set_instance_transform(i, per[k][i])
			var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = MuseumUi.mat_of(Color(PropLib.INFO[k].get("fx", Color.WHITE)).lightened(0.2)); land.add_child(mi)
	hero = Look.hero(Game.color, Game.look); train.add_child(hero); hero.position = Vector3(-0.75, FLOOR, -0.35); hero.rotation.y = PI - 0.35
	# somebody from there is on their way home
	var locals := EnemyDB.E.keys().filter(func(k): return EnemyDB.E[k].b.has(to.b) and EnemyDB.E[k].rig[0] in ["thug", "suit", "raider", "skier", "tourist", "hazmat", "pirate", "skel", "zombie", "monk", "imp", "glitch"])
	var r: Array = EnemyDB.E[locals[rng.randi() % locals.size()] if not locals.is_empty() else "suit"].rig; guest = Rig.new().build(r[0], Color(r[1]), Color(r[2]), Color(r[3]), Color(r[4])); train.add_child(guest); guest.position = Vector3(2.4, FLOOR - 0.22, -1.0); guest.rotation.y = PI + 0.25
	_sky(from.b); x = 0.0

func _sky(b: int) -> void:
	var m: ProceduralSkyMaterial = env.sky.sky_material; var top := Color(SKY[b][0]); var hor := Color(SKY[b][1]); m.sky_top_color = top; m.sky_horizon_color = hor; m.ground_horizon_color = hor; m.ground_bottom_color = hor.darkened(0.2); m.sky_curve = 0.18; m.sun_angle_max = 0.0
	env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_DEPTH; env.fog_light_color = hor; env.fog_depth_begin = 60.0; env.fog_depth_end = 330.0; env.fog_sky_affect = 0.0; env.fog_density = 1.0

func _far(m: Mk, kind: String, p: Vector3, c: Color, r: RandomNumberGenerator) -> void:
	var k := r.randf_range(0.7, 1.5); var d := c.darkened(r.randf_range(0.18, 0.34))
	match kind:
		"hill": m.ball(p, Vector3(34, 15 * k, 22), d, 10, 6, 0.05)
		"isle": if r.randf() < 0.4: m.ball(p, Vector3(20, 9 * k, 14), Color("5fae5a"), 9, 6, 0.06); m.ball(p, Vector3(24, 2.0, 18), Color("f0dfa8"), 9, 4)
		"peak": m.cyl(p + Vector3(0, 24 * k, 0), 30, 0.0, 48 * k, Color("8fa8c8"), 6); m.cyl(p + Vector3(0, 39.5 * k, 0), 11.2, 0.0, 18 * k, Color.WHITE, 6)
		"volcano": m.cyl(p + Vector3(0, 17 * k, 0), 30, 8, 34 * k, Color("3a2c30"), 7); m.cyl(p + Vector3(0, 34 * k, 0), 7.4, 7.0, 0.8, Color(1, 1, 1, 0), 7); m.ball(p + Vector3(5, 44 * k, 0), Vector3(13, 7, 8), Color("6a4a50"), 8, 5, 0.1); m.at(p + Vector3(4, 20 * k, 17.5), Vector3(-0.62, 0, 0.1)); m.box(Vector3.ZERO, Vector3(2.0, 26 * k, 0.4), Color(1, 1, 1, 0)); m.at()
		"mesa": m.cyl(p + Vector3(0, 10 * k, 0), 21, 15, 20 * k, Color("b8683f").darkened(r.randf() * 0.2), 8)
		"stack": m.cyl(p + Vector3(0, 15 * k, 0), 7, 4.5, 30 * k, Color("8a8f7a"), 9); m.cyl(p + Vector3(0, 27 * k, 0), 5.1, 4.9, 2.5, Color("d8402e"), 9); m.ball(p + Vector3(6, 38 * k, 0), Vector3(12, 6, 7), Color("b8c86a"), 8, 5, 0.1)
		"tower":
			var h := 40.0 * k; var col: Color = [Color("6f7fb8"), Color("c9a98a"), Color("5f9a9a"), Color("9a6fa0")][r.randi() % 4]; m.box(p + Vector3(0, h * 0.5, 20), Vector3(13, h, 13), col)
			for q in int(h / 4.0): m.box(p + Vector3(0, 3.0 + q * 4.0, 26.6), Vector3(10.5, 1.4, 0.1), Color("ffe9a8") if r.randf() < 0.3 else Color("2f4a80"))
		"slab": m.at(p + Vector3(0, r.randf_range(8, 46), 20), Vector3(0, r.randf(), r.randf_range(-0.2, 0.2))); m.box(Vector3.ZERO, Vector3(r.randf_range(8, 24), r.randf_range(3, 10), 6), Color("2a3478")); m.box(Vector3(0, 0, 3.1), Vector3(5, 0.6, 0.1), Color(1, 1, 1, 0)); m.at()

func _process(d: float) -> void:
	super(d)
	if not visible: return
	d = minf(d, 0.05); t += d
	if t >= SHUT and stage == 0: _go(); get_viewport().disable_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; Sfx.play("train", -3.0)
	if stage >= 1 and stage < 3:
		if t >= CUT and stage == 1: stage = 2; x = 150.0; _sky(to.b); Sfx.play("chime", -5.0)
		x += d * (62.0 if stage == 1 else 46.0 * smoothstep(LAST + 0.3, CUT + 0.6, t) + 5.0); train.position = Vector3(x, sin(t * 21.0) * 0.012, 0)
		for r in [hero, guest]: r.animate(d, 0.0)
		var sway := sin(t * 2.6) * 0.05; hero.rot("armr", Vector3(2.86, 0, -0.10 + sway)); hero.rot("forer", Vector3(0.12, 0, 0)); hero.parts.body.rotation.z = sway; hero.parts.head.rotation.y = 0.5 * smoothstep(CUT + 0.5, CUT + 1.0, t) - 0.25
		for s in ["l", "r"]: guest.rot("leg" + s, Vector3(1.5, 0, 0)); guest.rot("shin" + s, Vector3(-1.45, 0, 0)); guest.rot("arm" + s, Vector3(0.75, 0, 0)); guest.rot("fore" + s, Vector3(0.7, 0, 0))
		guest.parts.head.rotation = Vector3(-0.35 + 0.1 * sin(t * 1.4), 0, 0); guest.parts.body.rotation.z = sway * 0.6
		near.visible = stage == 1
		if stage == 1: var u := smoothstep(SHUT, CUT, t); cam.fov = 52.0; cam.look_at_from_position(Vector3(x + lerpf(22.0, 9.0, u), FLOOR + lerpf(0.4, 3.6, u), lerpf(13.0, 17.5, u)), Vector3(x + lerpf(6.0, 1.0, u), FLOOR + 1.5, 0))
		else: var u := smoothstep(CUT, LAST, t); cam.fov = 40.0; cam.look_at_from_position(Vector3(x + lerpf(-0.5, 0.9, u), FLOOR + 1.62, 4.7), Vector3(x + lerpf(-0.2, 0.55, u), FLOOR + 1.35, -1.0))
	if t >= LAST + SHUT * 0.8 and stage == 2: stage = 3; get_viewport().disable_3d = false; vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; Sfx.play("doors", -2.0); Game.player.rig.rotation.y = Game.player.yaw
	if t >= END: Game.ui.close_all()

func skip() -> void: if t > SHUT and t < LAST: t = LAST; Sfx.play("doors", -6.0)
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed: skip()
	accept_event()
func _unhandled_key_input(e: InputEvent) -> void:
	if visible and e.pressed and not e.echo and e.physical_keycode in [KEY_SPACE, KEY_F, KEY_ENTER, KEY_ESCAPE, KEY_TAB]: skip()

func shut() -> float:
	## How far the doors are closed, 0..1.
	if t < SHUT: return smoothstep(0.0, SHUT * 0.85, t)
	if t < LAST: return 1.0 - smoothstep(SHUT + 0.12, SHUT + 0.5, t)
	return smoothstep(LAST, LAST + SHUT * 0.75, t) * (1.0 - smoothstep(END - 0.42, END, t))

func _draw() -> void:
	hots.clear(); var S := size
	if stage in [1, 2]:
		var px := Vector2i(get_window().size).clamp(Vector2i(320, 180), Vector2i(1920, 1080)); if vp.size != px: vp.size = px
		draw_texture_rect(vp.get_texture(), Rect2(Vector2.ZERO, S), false)
		var bar := S.y * 0.105; draw_rect(Rect2(0, 0, S.x, bar), Kit.INK); draw_rect(Rect2(0, S.y - bar * 1.25, S.x, bar * 1.25), Kit.INK)
		# the line, and where on it we are
		var y := S.y - bar * 0.72; var a := Vector2(S.x * 0.24, y); var b := Vector2(S.x * 0.76, y); var u := smoothstep(SHUT, LAST, t); var ca: Color = Geo.BIOME_COLOR[from.b]; var cb: Color = Geo.BIOME_COLOR[to.b]
		draw_line(a, b, Color(1, 1, 1, 0.16), 9.0, true); draw_line(a, a.lerp(b, u), Kit.HOT, 9.0, true); Kit.stop(self, a, 9.0, ca, 1.0); Kit.stop(self, b, 9.0, cb, 1.0 if u > 0.98 else 0.0)
		var p := a.lerp(b, u); Kit.box(self, Rect2(p.x - 27, y - 14, 54, 28), Kit.INK, Color(0, 0, 0, 0), 0, 11); Kit.box(self, Rect2(p.x - 23, y - 10, 46, 20), Kit.SUN, Color(0, 0, 0, 0), 0, 7); Kit.box(self, Rect2(p.x + 6, y - 6, 9, 12), Kit.INK, Color(0, 0, 0, 0), 0, 3)
		for q in [[from, a, 2, -26.0], [to, b, 0, 26.0]]: Kit.text(self, q[1] + Vector2(q[3], 1), Pois.place(q[0].n), 19, Color.WHITE, "bold", q[2], S.x * 0.2); Kit.text(self, q[1] + Vector2(q[3], 21), Loc.f("Level {0}", [Floors.lv(q[0].b) + 1]) + "   " + Loc.t(Geo.BIOME_NAME[q[0].b]), 14, Geo.BIOME_COLOR[q[0].b].lightened(0.35), "bold", q[2], S.x * 0.2)
		if stage == 2: Kit.text(self, Vector2(S.x * 0.5, bar * 0.64), Loc.f("Next stop: {0}", [Pois.place(to.n)]), 26, Color(1, 1, 1, smoothstep(CUT, CUT + 0.3, t)), "head", 1, S.x * 0.6)
		Kit.keys(self, Vector2(S.x - 34, bar * 0.5), [["Space", Loc.t("Skip")]], 0.8, 2)
	var c := shut()
	if c > 0.001:
		for s in [-1, 1]:
			var w := S.x * 0.5; var r := Rect2(-w * (1.0 - c) if s < 0 else S.x - w * c, 0, w, S.y); draw_rect(r, Kit.SUN); draw_rect(Rect2(r.position.x, S.y * 0.70, w, 26), Kit.HOT); draw_rect(Rect2(r.position.x, S.y * 0.70 + 26, w, S.y), Color("e8b020"))
			Kit.box(self, Rect2(r.position + Vector2(w * 0.2, S.y * 0.13), Vector2(w * 0.6, S.y * 0.47)), Kit.INK, Color("e0a020"), 10, 46); var g := Rect2(r.position + Vector2(w * 0.2, S.y * 0.13), Vector2(w * 0.6, S.y * 0.47)); draw_colored_polygon(PackedVector2Array([g.position + Vector2(g.size.x * 0.55, 14), g.position + Vector2(g.size.x * 0.75, 14), g.position + Vector2(g.size.x * 0.42, g.size.y - 14), g.position + Vector2(g.size.x * 0.22, g.size.y - 14)]), Color(1, 1, 1, 0.07))
			var ex := r.end.x - 13 if s < 0 else r.position.x; draw_rect(Rect2(ex, 0, 13, S.y), Kit.INK)
