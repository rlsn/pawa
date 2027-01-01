class_name MuseumUi
extends Scr
## The museum: every monster, module and potential on a pedestal, with the same numbers the game plays by.
## Nothing here is written down twice. Stats, builds and odds come straight from the tables that run the fights.
const TABS := [["mon", "Monsters"], ["mod", "Modules"], ["pot", "Potentials"], ["perk", "Perks"], ["wx", "Weather"], ["use", "Consumables"], ["craft", "Crafting"], ["tale", "The Margins"]]

var tab := "mon"
var pick := {"mon": "thug", "mod": "spark", "pot": "0:1", "perk": "ads", "wx": "storm", "use": "cola", "craft": "row", "tale": ""}
var filter := -1                # module type
var seek := Seek.new()
var elite := -1
var scroll := 0.0; var smax := 0.0; var reveal := false
var rolled := {}; var roll_t := 9.0
var rng := RandomNumberGenerator.new()
var train := 0.0
var tip := ""; var tip_at := Vector2.ZERO
var look := []                 # the module or potential of a lesson under the mouse, for its card: see CardUi.find
var about: CardUi
var picked_t := 0.0             # since the exhibit changed
# the stage
var vp: SubViewport; var hall: Node3D; var cam: Camera3D; var base: MeshInstance3D; var model: Node3D
var spin := 0.0; var grab := -1.0; var walk := 0.0
# monster portraits, taken once with a second small stage
static var faces := {}
var booth: SubViewport; var bcam: Camera3D; var sitter: Node3D; var queue: Array = []; var sit := 0

func _ready() -> void:
	super(); rng.randomize(); add_child(seek); seek.text_changed.connect(func(_t): scroll = 0.0)
	vp = room(self, Vector2i(512, 512)); cam = vp.get_node("cam"); hall = vp.get_node("hall")
	about = CardUi.new(); about.find = _looked; add_child(about)
	base = MeshInstance3D.new(); var m := Mk.new(); m.cyl(Vector3(0, -0.12, 0), 1.0, 1.0, 0.24, Color("3a3163"), 40); m.cyl(Vector3(0, -0.34, 0), 1.12, 1.12, 0.22, Color("282148"), 40); m.torus(Vector3(0, -0.02, 0), 1.0, 0.03, Color(1, 1, 1, 0), 40, 5)
	base.mesh = m.mesh(); base.material_override = mat_of(Kit.HOT); hall.add_child(base)
	booth = room(self, Vector2i(144, 144)); bcam = booth.get_node("cam")

static func room(owner: Node, s: Vector2i) -> SubViewport:
	var v := SubViewport.new(); v.own_world_3d = true; v.transparent_bg = true; v.size = s; v.msaa_3d = Viewport.MSAA_4X; v.render_target_update_mode = SubViewport.UPDATE_DISABLED; owner.add_child(v)
	var we := WorldEnvironment.new(); var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0, 0, 0, 0); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("8d86c8"); env.ambient_light_energy = 0.75; we.environment = env; v.add_child(we)
	for q in [[Vector3(-0.7, -0.6, 0), Color("fff0d8"), 1.15], [Vector3(-0.25, 2.5, 0), Color("ff7fb0"), 0.5]]: var l := DirectionalLight3D.new(); l.rotation = q[0]; l.light_color = q[1]; l.light_energy = q[2]; v.add_child(l)
	var c := Camera3D.new(); c.name = "cam"; c.fov = 28.0; c.far = 300.0; v.add_child(c); c.make_current()
	var h := Node3D.new(); h.name = "hall"; v.add_child(h)
	return v

static func photo(v: SubViewport) -> Texture2D:
	## What a stage shows right now, kept as a picture. Null when the game runs without a renderer: nothing was drawn, so there is nothing to keep.
	return null if DisplayServer.get_name() == "headless" else ImageTexture.create_from_image(v.get_texture().get_image())

static func mat_of(glow: Color) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = load("res://shaders/actor.gdshader"); m.set_shader_parameter("glow_col", glow); return m

func open() -> void:
	show_up(); elite = -1; tip = ""; reveal = true; get_viewport().disable_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	queue = _monsters().filter(func(id): return not faces.has(id)); _show()

func close() -> void:
	if visible: get_viewport().disable_3d = false
	visible = false; seek.leave(); vp.render_target_update_mode = SubViewport.UPDATE_DISABLED

func _go(t: String, id := "") -> void:
	tab = t; elite = -1; scroll = 0.0; reveal = true; rolled = {}; seek.leave()
	if id != "": pick[t] = id
	if t == "mod" and filter >= 0 and Mods.get_mod(pick.mod).type != filter: filter = -1
	_show()

func _choose(id: String) -> void: pick[tab] = id; elite = -1; rolled = {}; _show()

static func _monsters() -> Array:
	## Bosses in the order you meet them, then monsters by the level of where they live.
	var l := EnemyDB.E.keys().filter(func(k): return k != "dummy"); var at := {}; for i in l.size(): at[l[i]] = Geo.LEVEL[EnemyDB.E[l[i]].b[0]] * 100 + i
	l.sort_custom(func(a, b): return at[a] < at[b])
	return (Geo.ARENAS + Geo.HIDDEN).map(func(a): return a.boss) + l + ["dummy"]
static func _mon_name(id: String) -> String: return Loc.t(Geo.BOSS_NAME[id]) if BossDB.B.has(id) else Loc.t(EnemyDB.E[id].n)
static func _biome(id: String) -> int:
	if not BossDB.B.has(id): return -1 if EnemyDB.E[id].b.is_empty() else EnemyDB.E[id].b[0]
	return Geo.arena(id).b

# ------------------------------------------------------------------ stage
func _build(t: String, id: String, el := -1) -> Node3D:
	var n := Node3D.new()
	match t:
		"mon":
			if BossDB.B.has(id): var b := Boss.make(id); b.name = "boss"; n.add_child(b); b.exhibit(id)
			else:
				var r: Array = EnemyDB.E[id].rig; var g := Rig.new().build(r[0], Color(r[1]), Color(r[2]), Color(r[3]), Color(r[4]) if el < 0 else EnemyDB.ELITE[el].c, (1.0 + (0.28 if el >= 0 else 0.0)) * EnemyDB.E[id].get("k", 1.0)); g.name = "rig"; n.add_child(g)
				if el >= 0: g.fx(0.0, Color(EnemyDB.ELITE[el].c, 0.9))
		"mod":
			var d := Mods.get_mod(id); var m := Mk.new(); var rc: Color = Mods.RARITY_COLOR[d.rar]; var tc: Color = Mods.TYPE_COLOR[d.type].darkened(0.62)
			m.box(Vector3(0, 1.5, 0), Vector3(2.0, 2.0, 0.16), rc); m.box(Vector3(0, 1.5, 0), Vector3(1.82, 1.82, 0.22), tc)
			var mi := MeshInstance3D.new(); mi.mesh = m.mesh(); mi.material_override = mat_of(rc); n.add_child(mi)
			for s in [1, -1]: var sp := Sprite3D.new(); sp.texture = Icons.tex(id); sp.pixel_size = 1.45 / 96.0; sp.position = Vector3(0, 1.5, 0.125 * s); sp.rotation.y = 0.0 if s > 0 else PI; sp.double_sided = false; sp.shaded = false; n.add_child(sp)
		"pot":
			var q := id.split(":"); var kind := Mods.POT_KINDS.size() if q[0] == "s" else int(q[0]); var rar := 0 if q[0] == "s" else int(q[1]); var c: Color = Mods.RARITY_COLOR[rar]; var m := Mk.new(); var sides: int = [3, 8, 6, 4, 9, 5, 7, 4, 10, 4, 6][kind]
			var w: float = [0.62, 0.85, 1.05, 0.7, 1.25, 0.6, 0.85, 0.95, 1.15, 1.0, 0.7][kind] * (0.85 + rar * 0.07); var h: float = [1.3, 1.25, 1.0, 1.05, 0.95, 1.55, 1.15, 1.1, 0.8, 0.8, 1.0][kind] * (0.85 + rar * 0.07)
			m.cyl(Vector3(0, 1.6 + h * 0.5, 0), w, 0.0, h, c.darkened(0.12), sides); m.cyl(Vector3(0, 1.6 - h * 0.5, 0), 0.0, w, h, c.darkened(0.4), sides); m.torus(Vector3(0, 1.6, 0), w * 1.02, 0.035, Color(1, 1, 1, 0), sides, 4)
			for k in rar: var a := k * TAU / rar; m.at(Vector3(cos(a) * (w + 0.45), 1.6, sin(a) * (w + 0.45)), Vector3(0, -a, 0.35 if kind == Mods.CHAOTIC else 0.0)); m.cyl(Vector3(0, 0.14, 0), 0.1, 0.0, 0.28, c, 4); m.cyl(Vector3(0, -0.14, 0), 0.0, 0.1, 0.28, c.darkened(0.3), 4)
			var mi := MeshInstance3D.new(); mi.mesh = m.mesh(); mi.material_override = mat_of(c.lightened(0.4)); n.add_child(mi)
		"perk":      # a medal you can walk around
			var m := Mk.new(); m.at(Vector3(0, 1.5, 0), Vector3(PI / 2, 0, 0)); m.cyl(Vector3.ZERO, 1.12, 1.12, 0.16, Color("ffd23f"), 36); m.cyl(Vector3.ZERO, 0.96, 0.96, 0.22, Color("241d3d"), 36)
			for k in 12: var a := k * TAU / 12; m.at(Vector3(cos(a) * 1.12, 1.5 + sin(a) * 1.12, 0), Vector3(0, 0, a + PI / 4)); m.box(Vector3.ZERO, Vector3(0.24, 0.24, 0.14), Color("e0a020"))
			var mi := MeshInstance3D.new(); mi.mesh = m.mesh(); mi.material_override = mat_of(Kit.SUN); n.add_child(mi)
			for s in [1, -1]: var sp := Sprite3D.new(); sp.texture = Icons.tex(OverUi.icon(id)); sp.pixel_size = 1.2 / 96.0; sp.position = Vector3(0, 1.5, 0.125 * s); sp.rotation.y = 0.0 if s > 0 else PI; sp.double_sided = false; sp.shaded = false; n.add_child(sp)
		"wx":      # a piece of country under a glass bell of its own
			var m := Mk.new(); var d: Dictionary = Weather.K[id]; var c: Color = d.c; var own := Weather.home(id); var land: Color = Geo.BIOME_COLOR[own] if own >= 0 else Color("7fc45a")
			m.cyl(Vector3(0, 0.42, 0), 1.25, 1.2, 0.2, land, 28); m.cyl(Vector3(0, 0.2, 0), 1.2, 0.8, 0.26, Color("7a5a40"), 28)
			var tc := Color("3f8a4f") if own < 0 or own < 2 else land.darkened(0.35)
			for q in [[-0.6, 0.25, 1.0], [0.72, -0.2, 0.8], [0.1, -0.75, 0.65]]: m.cyl(Vector3(q[0], 0.52 + 0.16 * q[2], q[1]), 0.05, 0.05, 0.32 * q[2], Color("6b4a33"), 6); m.cyl(Vector3(q[0], 0.52 + 0.55 * q[2], q[1]), 0.26 * q[2], 0.02, 0.6 * q[2], tc, 7)
			m.box(Vector3(0.12, 0.68, 0.3), Vector3(0.42, 0.32, 0.36), Color("f4e6d0")); m.box(Vector3(0.12, 0.88, 0.3), Vector3(0.52, 0.1, 0.46), Color("d8574a")); m.box(Vector3(0.12, 0.66, 0.49), Vector3(0.1, 0.14, 0.02), Color(1, 1, 1, 0))
			var puff := {"rain": "a8b4cc", "storm": "5a648c", "acid": "8a9a44", "blizzard": "e4f0fa", "gale": "f0f4f8", "ash": "4a3a3a", "fog": "d4dee8", "clock": "3a3f8f", "packet": "3a5ac8", "rainbow": "ffffff"}
			if puff.has(id):
				var pc := Color(puff[id]); var low := 0.75 if id == "fog" else 2.2
				for q in [[-0.6, 0, 0, 0.42], [0, 0.14, 0.1, 0.56], [0.6, 0, -0.05, 0.44], [0.15, -0.05, -0.4, 0.4]]: m.ball(Vector3(q[0], low + q[1], q[2]) * Vector3(1, 1, 1), Vector3(q[3], q[3] * 0.66, q[3]), pc, 9, 6)
			var r := RandomNumberGenerator.new(); r.seed = 4; var glow := Color(1, 1, 1, 0)
			match id:
				"clear", "heat": m.ball(Vector3(0.1, 2.2, 0), Vector3.ONE * (0.42 if id == "clear" else 0.56), glow, 12, 8); for k in 10: var a := k * TAU / 10; m.at(Vector3(0.1 + cos(a) * 0.82, 2.2 + sin(a) * 0.82, 0), Vector3(0, 0, a)); m.box(Vector3.ZERO, Vector3(0.24, 0.07, 0.07), glow)
				"rain", "acid", "blizzard", "ash":
					for k in 26: m.at(Vector3(r.randf_range(-0.9, 0.9), r.randf_range(0.8, 1.85), r.randf_range(-0.6, 0.6)), Vector3(0, 0, 0.12 if id != "blizzard" else 0.9)); m.box(Vector3.ZERO, Vector3(0.025, 0.2, 0.025) if id in ["rain", "acid"] else Vector3.ONE * 0.07, Color.WHITE if id == "blizzard" else glow)
				"storm": for q in [[-0.35, 0.2], [0.5, -0.25]]: m.at(Vector3(q[0], 1.62, q[1]), Vector3(0, 0, 0.35)); m.box(Vector3.ZERO, Vector3(0.09, 0.5, 0.05), glow); m.at(Vector3(q[0] + 0.02, 1.22, q[1]), Vector3(0, 0, -0.45)); m.box(Vector3.ZERO, Vector3(0.08, 0.42, 0.05), glow); m.at(Vector3(q[0] + 0.02, 0.84, q[1]), Vector3(0, 0, 0.35)); m.box(Vector3.ZERO, Vector3(0.05, 0.45, 0.04), glow)
				"gale": for k in 5: m.at(Vector3(r.randf_range(-0.3, 0.3), 1.0 + k * 0.2, r.randf_range(-0.7, 0.7)), Vector3.ZERO); m.box(Vector3.ZERO, Vector3(1.5, 0.03, 0.03), glow)
				"rainbow": for k in 5: for s in 16: var a := (s + 0.5) * PI / 16; var w := 1.32 - k * 0.09; m.at(Vector3(cos(a) * w, 0.55 + sin(a) * w * 1.2, -0.15), Vector3(0, 0, a)); m.box(Vector3.ZERO, Vector3(0.09, 0.32, 0.1), [Color("ff5a5f"), Color("ff9a3d"), Color("ffd23f"), Color("39d98a"), Color("4d9dff")][k])
				"spores": for k in 14: m.ball(Vector3(r.randf_range(-1, 1), r.randf_range(0.9, 2.4), r.randf_range(-0.8, 0.8)), Vector3.ONE * r.randf_range(0.05, 0.16), glow if k % 2 else c, 7, 5)
				"devils": for k in 11: m.torus(Vector3(sin(k * 0.8) * 0.08, 0.6 + k * 0.17, cos(k * 0.8) * 0.08), 0.1 + k * 0.062, 0.045, c.lightened(0.05 * (k % 3)), 18, 5)
				"happy": m.at(Vector3(0, 1.9, 0), Vector3(0, 0, 0.14)); m.cyl(Vector3.ZERO, 0.04, 0.62, 0.62, c, 20); m.cyl(Vector3(0, -0.55, 0), 0.04, 0.04, 0.6, Color("fff2f8"), 8); m.cyl(Vector3(0, -0.86, 0), 0.3, 0.3, 0.05, Color("fff2f8"), 18); m.ball(Vector3(0.3, 0.42, 0), Vector3.ONE * 0.15, glow, 8, 6)
				"clock", "packet": for k in 18: var s := r.randf_range(0.06, 0.2); m.at(Vector3(snappedf(r.randf_range(-1, 1), 0.2), r.randf_range(0.8, 1.9), snappedf(r.randf_range(-0.7, 0.7), 0.2)), Vector3.ZERO); m.box(Vector3.ZERO, Vector3(s, s, s) if id == "packet" else Vector3(0.04, s * 3.0, 0.04), glow if k % 3 else Color("ff3d9a"))
				"blood": m.ball(Vector3(0.1, 2.15, -0.1), Vector3.ONE * 0.62, glow, 16, 11); m.ball(Vector3(-0.1, 2.35, 0.42), Vector3(0.14, 0.14, 0.06), Color("8a1424"), 7, 5); m.ball(Vector3(0.32, 2.0, 0.42), Vector3(0.18, 0.18, 0.07), Color("8a1424"), 7, 5)
				"float": for k in 7: var p := Vector3(r.randf_range(-0.9, 0.9), 1.1 + k * 0.22, r.randf_range(-0.6, 0.6)); m.at(p, Vector3(r.randf(), r.randf(), r.randf())); m.box(Vector3.ZERO, Vector3.ONE * r.randf_range(0.1, 0.24), [c, Color("b8a0ff"), Color("7fc45a")][k % 3])
			var mi := MeshInstance3D.new(); mi.mesh = m.mesh(); mi.material_override = mat_of(c); n.add_child(mi)
		"use":
			var m := Mk.new(); var W := Color("f4f7ff"); var S := Color("c9d1e0")
			match id:
				"cola": m.cyl(Vector3(0, 1.4, 0), 0.62, 0.62, 1.7, Color("ff4d5e"), 20); m.cyl(Vector3(0, 1.35, 0), 0.63, 0.63, 0.34, W, 20); m.cyl(Vector3(0, 2.34, 0), 0.6, 0.48, 0.2, S, 20); m.cyl(Vector3(0, 0.48, 0), 0.5, 0.6, 0.16, S, 20); m.box(Vector3(0, 2.47, -0.1), Vector3(0.16, 0.05, 0.36), S)
				"brew": m.cyl(Vector3(0, 1.35, 0), 0.5, 0.7, 1.7, Color("4a2f20"), 20); m.cyl(Vector3(0, 1.4, 0), 0.575, 0.69, 0.8, Color("4d9dff"), 20); m.cyl(Vector3(0, 2.27, 0), 0.76, 0.72, 0.16, W, 20); m.at(Vector3(0.15, 2.7, 0), Vector3(0, 0, -0.16)); m.cyl(Vector3.ZERO, 0.06, 0.06, 1.1, Color("ff6fa8"), 8)
				"rage": m.cyl(Vector3(0, 1.5, 0), 0.46, 0.46, 2.0, Color("2a2440"), 20); m.cyl(Vector3(0, 2.6, 0), 0.45, 0.36, 0.2, S, 20); m.cyl(Vector3(0, 0.44, 0), 0.38, 0.45, 0.14, S, 20); m.box(Vector3(0.05, 1.8, -0.44), Vector3(0.3, 0.7, 0.1), Color("ffb02e"), 0.4); m.at(Vector3(-0.05, 1.2, -0.44), Vector3(PI, 0, 0)); m.box(Vector3.ZERO, Vector3(0.3, 0.7, 0.1), Color("ffb02e"), 0.4)
				"soup": m.cyl(Vector3(0, 1.0, 0), 0.5, 1.05, 0.9, Color("7d8798"), 16); m.cyl(Vector3(0, 1.46, 0), 0.95, 0.95, 0.06, Color("c98a4b"), 16); m.ball(Vector3(-0.3, 1.52, 0.1), Vector3(0.3, 0.2, 0.26), Color("9aa7b8"), 7, 5, 0.06); m.ball(Vector3(0.35, 1.5, -0.2), Vector3(0.24, 0.18, 0.22), Color("b8c2d0"), 7, 5, 0.06); m.at(Vector3(0.55, 1.95, 0.35), Vector3(0.2, 0, -0.6)); m.box(Vector3.ZERO, Vector3(0.1, 1.3, 0.06), S)
				_:
					for s in [-1, 1]: m.ball(Vector3(s * 0.44, 1.95, 0), Vector3(0.62, 0.6, 0.42), Color("ff5a7a"), 12, 8)
					m.at(Vector3(0, 1.22, 0), Vector3.ZERO); m.ball(Vector3(0, 0.3, 0), Vector3(0.8, 0.55, 0.4), Color("ff5a7a"), 12, 8); m.cyl(Vector3(0, -0.12, 0), 0.05, 0.62, 0.9, Color("ff5a7a"), 12)
			var mi := MeshInstance3D.new(); mi.mesh = m.mesh(); mi.material_override = mat_of(_item(id)[2]); n.add_child(mi)
	return n

static func _item(id: String) -> Array: return Pois.info(id)

static func _boxes(n: Node, x: Transform3D, out: Array) -> void:
	for c in n.get_children():
		if not c is Node3D or not c.visible: continue
		var y: Transform3D = x * c.transform
		if c is MeshInstance3D: out.append(y * c.get_aabb())
		_boxes(c, y, out)

static func _measure(n: Node3D) -> Dictionary:
	## Footprint radius, foot and head height, so everything from a vacuum to a cruise ship fits the frame.
	var b := []; _boxes(n, Transform3D.IDENTITY, b); var lo := 1e9; var hi := -1e9; var r := 0.3
	for q: AABB in b:
		lo = minf(lo, q.position.y); hi = maxf(hi, q.end.y)
		for i in 8: var p := q.get_endpoint(i); r = maxf(r, Vector2(p.x, p.z).length() * 0.92)
	return {"r": r, "lo": lo, "hi": hi}

func _show() -> void:
	picked_t = 0.0; walk = 0.0; spin = 0.0
	if model: model.queue_free(); model = null
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED if tab in ["craft", "tale"] else SubViewport.UPDATE_ALWAYS
	if tab == "tale": pick.tale = Margins.begin(pick.tale)
	if tab in ["craft", "tale"]: return      # nothing on the pedestal, the examples and the pages need the room
	model = _build(tab, pick[tab], elite); hall.add_child(model); _settle(model)
	var b := _measure(model); var fly: bool = tab == "mon" and not BossDB.B.has(pick.mon) and EnemyDB.E[pick.mon].ai == "fly"
	var foot: float = maxf(b.r * (0.72 if fly else 0.86), (b.hi - b.lo) * 0.32) if tab == "mon" else 1.15; base.scale = Vector3.ONE * foot
	model.position.y = -b.lo + (b.r * 0.35 if fly else 0.0) if tab == "mon" else 0.0
	model.set_meta("top", b.hi + model.position.y); model.set_meta("wide", maxf(b.r, foot * 1.12)); model.set_meta("foot", foot)

func _settle(n: Node3D) -> void:
	if n.has_node("rig"): (n.get_node("rig") as Rig).animate(0.016, 0.0)
	if n.has_node("boss"): (n.get_node("boss") as Boss).visuals(0.016)

func _process(d: float) -> void:
	super(d)
	if not visible: _portraits(); return      # the practice room uses them too
	picked_t += d; roll_t += d
	if held != "stage": grab = -1.0; spin += d * 0.35
	_portraits()
	if model == null: return
	model.rotation.y = PI - 0.6 + spin if tab == "mon" else (sin(spin * 1.6) * 0.7 if tab in ["mod", "perk"] else spin)
	if tab != "mon": model.position.y = sin(age * 1.7) * 0.06
	if model.has_node("rig"):
		walk += d; var e: Dictionary = EnemyDB.E[pick.mon]; var g: Rig = model.get_node("rig"); var beat := fmod(walk, 9.0)
		if beat > 7.6 and beat - d <= 7.6: g.atk = 1.0
		g.animate(d, e.sp * smoothstep(2.0, 2.5, beat) * smoothstep(6.6, 6.0, beat))

func _frame(r: Rect2) -> void:
	## Aim the camera so the exhibit and its pedestal fill r.
	var px := Vector2i((r.size * get_window().content_scale_factor * minf(get_window().size.x / 1536.0, get_window().size.y / 864.0)).clamp(Vector2(64, 64), Vector2(1400, 1400)))
	if vp.size != px: vp.size = px
	var top: float = model.get_meta("top"); var wide: float = model.get_meta("wide"); var foot: float = model.get_meta("foot"); var lo := -0.5 * foot
	var t := tan(deg_to_rad(cam.fov * 0.5)); var asp := r.size.x / r.size.y; var hh := (top - lo) * 0.5
	var dist := maxf(hh * 1.22 / t, wide * 1.12 / (t * asp)) + wide * 0.7; var c := Vector3(0, lo + hh, 0)
	cam.look_at_from_position(c + Vector3(0, dist * 0.2, dist), c); cam.near = maxf(dist * 0.02, 0.05)

func _portraits() -> void:
	if sit > 0:
		sit -= 1; if sit > 0: return
		var t := photo(booth); if t: faces[sitter.get_meta("id")] = t
		sitter.queue_free(); sitter = null; booth.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if queue.is_empty(): return
	var id: String = queue.pop_front(); sitter = _build("mon", id); sitter.set_meta("id", id); booth.get_node("hall").add_child(sitter); _settle(sitter); sitter.rotation.y = PI + 0.55
	var b := _measure(sitter); var c := Vector3(0, (b.lo + b.hi) * 0.5, 0); var dist: float = maxf((b.hi - b.lo) * 0.5, b.r * 0.82) * 1.12 / tan(deg_to_rad(14.0)) + b.r * 0.4
	bcam.look_at_from_position(c + Vector3(0, dist * 0.16, dist), c); booth.render_target_update_mode = SubViewport.UPDATE_ALWAYS; sit = 3

func _turn(v: float) -> void:
	if grab < 0.0:
		if model and model.has_node("rig"): (model.get_node("rig") as Rig).atk = 1.0
		if model and model.has_node("boss"): (model.get_node("boss") as Boss).rig.atk = 1.0
	else: spin += (v - grab) * 5.0
	grab = v

# ------------------------------------------------------------------ drawing
func _draw() -> void:
	hots.clear(); tip = ""; look = []; var S := size; var e := rise(0.0, 3.0); draw_rect(Rect2(Vector2.ZERO, S), Kit.INK); draw_rect(Rect2(0, S.y * 0.66, S.x, S.y * 0.34), Color("17122c"))
	var L := clampf(S.x * 0.34, 384.0, 540.0); var R := clampf(S.x * 0.31, 384.0, 480.0); var T := 104.0; var B := S.y - 26.0
	var left := Rect2(32 - (1.0 - e) * 60.0, T, L, B - T); var right := Rect2(S.x - 32 - R + (1.0 - e) * 60.0, T, R, B - T); var mid := Rect2(left.end.x + 22, T, S.x - 64 - L - R - 44, B - T)
	_header(S)
	var wide := Rect2(mid.position.x, T, S.x - 32 - mid.position.x + (1.0 - e) * 60.0, B - T)
	if tab == "craft": _craft(left, wide); reveal = false; _tips(S); return
	if tab == "tale": Margins.draw(self, left, wide); reveal = false; return
	_wall(mid)
	Kit.box(self, left, Color(Kit.PANEL, 0.96), Color(0, 0, 0, 0), 0, 14); Kit.box(self, right, Color(Kit.PANEL, 0.96), Color(0, 0, 0, 0), 0, 14)
	match tab:
		"mon": _mon_list(left.grow(-16)); _mon_facts(right.grow_individual(-24, -18, -24, -16))
		"mod": _mod_list(left.grow(-16)); _mod_facts(right.grow_individual(-24, -18, -24, -16))
		"use": _use_list(left.grow(-16)); _use_facts(right.grow_individual(-24, -18, -24, -16))
		"pot": _pot_list(left.grow(-16)); _pot_facts(right.grow_individual(-24, -18, -24, -16))
		"perk": _perk_list(left.grow(-16)); _perk_facts(right.grow_individual(-24, -18, -24, -16))
		"wx": _wx_list(left.grow(-16)); _wx_facts(right.grow_individual(-24, -18, -24, -16))
	reveal = false; _tips(S)

func _tips(S: Vector2) -> void:
	if tip != "": var tw := Kit.width(tip, 15, "bold") + 24; var p := Vector2(clampf(tip_at.x - tw * 0.5, 8, S.x - tw - 8), tip_at.y - 36); Kit.box(self, Rect2(p, Vector2(tw, 30)), Color.WHITE, Color(0, 0, 0, 0), 0, 8); Kit.text(self, p + Vector2(tw * 0.5, 21), tip, 15, Kit.INK, "bold", 1)

func _header(S: Vector2) -> void:
	var tight := S.x < 1200.0; var w := Kit.text(self, Vector2(34, 66), Loc.t("Museum"), 32 if tight else 44, Color.WHITE, "head"); var x0 := 34 + w + (46.0 if tight else 70.0); var y := 52.0
	var bt := Loc.t("Back"); var bx := S.x - 40.0 - Kit.width(bt, 17, "bold"); var bh := hot("back", Rect2(bx - 56, y - 22, S.x - bx + 40, 44), func(): ui_close()); var x1 := bx - (72.0 if tight else 90.0); var ind := 20.0 if tight else 30.0
	Kit.text(self, Vector2(bx, y + 6), bt, 17, Color.WHITE.lerp(Kit.SUN, bh), "bold"); Kit.key(self, Vector2(bx - 48, y), Pad.cap("Tab"))
	draw_line(Vector2(x0 - 30, y), Vector2(x1, y), Kit.HOT, 8.0, true); var on := 0; var fs := 22; var wide := func(f: int) -> Array: return TABS.map(func(t): return Kit.width(Loc.t(t[1]), f, "head"))
	while fs > 11 and wide.call(fs).reduce(func(n, w): return n + w, TABS.size() * (ind + (14.0 if tight else 28.0))) > x1 - x0: fs -= 1
	var ws: Array = wide.call(fs); var gap: float = (x1 - x0 - ws.reduce(func(n, w): return n + w, 0.0)) / TABS.size(); var px := x0; var to := x0      # every name has the room it needs
	for i in TABS.size():
		var t: Array = TABS[i]; var p := Vector2(px, y); var tw: float = ws[i]; px += tw + gap; var h := hot("tab" + t[0], Rect2(p.x - 20, y - 30, tw + gap - 10, 60), func(): _go(t[0])); if tab == t[0]: on = i; to = p.x
		draw_rect(Rect2(p.x + ind - 14, y - 8, tw + 28, 16), Kit.INK); Kit.stop(self, p, (6.0 if tight else 9.0) + 3.0 * h, Kit.HOT, 0.0); Kit.text(self, Vector2(p.x + ind, y + 8), Loc.t(t[1]), fs, Kit.SUN if tab == t[0] else Color.WHITE.lerp(Kit.SUN, h), "head")
	train = lerpf(train, (to - x0) / (x1 - x0), 1.0 - exp(-dt * 14.0)); var tx := x0 + train * (x1 - x0)
	var tl := 26.0 if tight else 36.0; Kit.box(self, Rect2(tx - tl * 0.55 - 4, y - 14, tl + 8, 28), Kit.INK, Color(0, 0, 0, 0), 0, 11); Kit.box(self, Rect2(tx - tl * 0.55, y - 10, tl, 20), Kit.SUN, Color(0, 0, 0, 0), 0, 7); Kit.box(self, Rect2(tx - tl * 0.55 + tl - 14, y - 6, 9, 12), Kit.INK, Color(0, 0, 0, 0), 0, 3)

func ui_close() -> void: Game.ui.close_museum()

func _wall(m: Rect2) -> void:
	## Spotlight, exhibit, plaque.
	var name := ""; var note := ""; var tags := []; var col := Kit.HOT
	match tab:
		"mon":
			name = _mon_name(pick.mon); col = Color("ff4060") if elite < 0 else EnemyDB.ELITE[elite].c
			if elite >= 0: name = Loc.f("{0} {1}", [Loc.t(EnemyDB.ELITE[elite].n), name])
			var b := _biome(pick.mon); note = Loc.t(BossDB.NOTES[pick.mon] if BossDB.B.has(pick.mon) else EnemyDB.NOTES[pick.mon])
			tags.append([Loc.t("World boss") if BossDB.B.has(pick.mon) else Loc.t("Monster"), Kit.HOT]); if b >= 0: tags.append([Loc.t(Geo.BIOME_NAME[b]), Geo.BIOME_COLOR[b]])
		"mod": var d := Mods.get_mod(pick.mod); name = Loc.t(d.name); col = Mods.RARITY_COLOR[d.rar]; note = BuildUi.card_text(d); tags = [[Loc.t(Mods.RARITY_NAME[d.rar]), col], [Loc.t(Mods.TYPE_NAME[d.type]), Mods.TYPE_COLOR[d.type]]] + ([[Loc.t("MELEE"), Kit.SUN]] if Mods.melee(d) else [])
		"perk": var pk: Array = Game.PERKS[pick.perk]; name = Loc.t(pk[0]); col = OverUi.tint(pick.perk); note = Loc.t(pk[1]); tags = [[OverUi.label(pick.perk), col]] + ([[Loc.t("Yours"), Kit.MINT]] if Game.has(pick.perk) else [])
		"wx": var wk: Dictionary = Weather.K[pick.wx]; var own := Weather.home(pick.wx); name = Loc.t(wk.n); col = wk.c; note = Loc.t(wk.d); tags = [[Loc.t("Weather"), col], [Loc.t(Geo.BIOME_NAME[own]), Geo.BIOME_COLOR[own]] if own >= 0 else [Loc.t("Shared"), Color.WHITE]]
		"use": var it := _item(pick.use); name = Loc.t(it[0]); col = it[2]; note = Loc.t(it[1]); tags = [[Loc.t("Consumable") if not Game.HEARTS.has(pick.use) else Loc.t(Mods.RARITY_NAME[Drops.rank(pick.use)]), col]]
		"pot":
			var p := _pot(); name = Loc.pot(p.name); col = Mods.RARITY_COLOR[p.rar]; tags = [[Loc.t(Mods.RARITY_NAME[p.rar]), col], [Loc.t("Potential"), Kit.VIO]]
			note = BuildUi.pot_note(p)
	var k := 1.0 - pow(1.0 - clampf(picked_t * 4.0, 0, 1), 3.0); var nh := Kit.wrap_h(note, m.size.x - 44, 17); var ph := 86.0 + nh; var plaque := Rect2(m.position.x, m.end.y - ph - 60, m.size.x, ph); var st := Rect2(m.position, Vector2(m.size.x, m.size.y - ph - 70)); var cx := m.get_center().x
	for i in 2: var a := m.size.x * (0.10 + i * 0.06); var bb := m.size.x * (0.44 + i * 0.06); draw_colored_polygon(PackedVector2Array([Vector2(cx - a, 84), Vector2(cx + a, 84), Vector2(cx + bb, st.end.y - 20), Vector2(cx - bb, st.end.y - 20)]), Color(col.lerp(Color.WHITE, 0.6), 0.045))
	hot("stage", st, Callable(), _turn)
	if model: _frame(st); draw_texture_rect(vp.get_texture(), Rect2(st.position + Vector2(0, (1.0 - k) * 14.0), st.size), false, Color(1, 1, 1, k))
	Kit.plate(self, plaque, col, Color("221b42"), 12); Kit.text(self, plaque.position + Vector2(26, 38), name, 28, Color.WHITE, "head", 0, m.size.x - 46); var tx := plaque.position.x + 27
	for t in tags: tx += Kit.text(self, Vector2(tx, plaque.position.y + 60), t[0], 14, t[1].lightened(0.3), "bold", 0, m.size.x * 0.5) + 14
	Kit.wrap(self, plaque.position + Vector2(26, 88), note, m.size.x - 44, 17, Color.WHITE)
	if tab != "perk" or Game.to_try(pick.perk): big("try", Rect2(m.position.x, m.end.y - 50, m.size.x, 46), Loc.t("Fight it in the practice room") if tab == "mon" else Loc.t("Try it in the practice room"), _try, Kit.SUN)

func _try() -> void: Game.ui.practice(tab, pick[tab], (rolled if not rolled.is_empty() else _pot()).duplicate() if tab == "pot" else {})

func _head(x: float, y: float, t: String, w := 0.0) -> float: Kit.text(self, Vector2(x, y + 15), t, 17, Kit.SUN, "head", 0, w); return y + 27.0
func _row(r: Rect2, y: float, a: String, b: String, col := Color.WHITE, icon := "") -> float:
	var dx := 27.0 if icon != "" else 0.0; if icon != "": draw_texture_rect(Icons.tex(icon), Rect2(r.position.x, y + 1, 19, 19), false)
	Kit.text(self, Vector2(r.position.x + dx, y + 16), a, 16, Kit.DIM, "body", 0, r.size.x * 0.5 - dx); Kit.text(self, Vector2(r.end.x, y + 16), b, 16, col, "bold", 2, r.size.x * 0.55); return y + 25.0

func _scrolled(r: Rect2, total: float) -> void:
	smax = maxf(total - r.size.y, 0.0); scroll = clampf(scroll, 0.0, smax)
	if smax > 0.0: var bh := maxf(r.size.y * r.size.y / total, 34.0); Kit.box(self, Rect2(r.end.x + 5, r.position.y + scroll / smax * (r.size.y - bh), 5, bh), Color(1, 1, 1, 0.35), Color(0, 0, 0, 0), 0, 3)

func _seen(r: Rect2, q: Rect2, on: bool) -> float:
	## 0..1 as a tile slides in or out of the list. The chosen one is brought into view once.
	if on and reveal and (q.position.y < r.position.y or q.end.y > r.end.y): scroll = clampf(scroll + q.get_center().y - r.get_center().y, 0.0, smax)
	return clampf(1.0 + minf(q.position.y - r.position.y, r.end.y - q.end.y) / (q.size.y * 0.5), 0.0, 1.0)

func _face(id: String, q: Rect2, key: String, on: bool, a := 1.0) -> void:
	## A monster's portrait, framed in the colour of where it lives.
	var h := hot(key, q, func(): _go("mon", id) if tab != "mon" else _choose(id)); var b := _biome(id); var c: Color = Geo.BIOME_COLOR[b] if b >= 0 else Kit.DIM; q = q.grow(h * 3.0)
	Kit.box(self, q, Kit.q(Color(c.darkened(0.72).lerp(c.darkened(0.45), maxf(h, 1.0 if on else 0.0)), a)), Kit.q(Color(Color.WHITE if on else c.lerp(Color.WHITE, h), a * (1.0 if on or h > 0.05 else 0.55))), 3 if on else 2, int(q.size.x * 0.17))
	if faces.has(id): draw_texture_rect(faces[id], q.grow(-3), false, Color(1, 1, 1, a))
	if hover == key: tip = _mon_name(id); tip_at = Vector2(q.get_center().x, q.position.y)

func _tile(id: String, q: Rect2, key: String, on := false, a := 1.0) -> void:
	var h := hot(key, q, func(): _go("mod", id) if tab != "mod" else _choose(id)); if on: Kit.box(self, q.grow(4), Color(0, 0, 0, 0), Kit.q(Color(1, 1, 1, a)), 3, int(q.size.x * 0.26))
	Kit.tile(self, q, id, h, a); if hover == key: tip = Loc.t(Mods.get_mod(id).name); tip_at = Vector2(q.get_center().x, q.position.y)

# ------------------------------------------------------------------ monsters
func _mon_list(r: Rect2) -> void:
	var per := maxi(int((r.size.x + 8) / 80.0), 4); var sz := (r.size.x + 8) / per - 8.0; var y := r.position.y - scroll; var all := _monsters()
	for g in [["World bosses", all.slice(0, BossDB.B.size())], ["Monsters", all.slice(BossDB.B.size())]]:
		if y > r.position.y - 8: Kit.text(self, Vector2(r.position.x, y + 16), Loc.t(g[0]), 17, Kit.SUN, "head")
		y += 28
		for i in g[1].size():
			var id: String = g[1][i]; var q := Rect2(r.position.x + (i % per) * (sz + 8), y + int(i / per) * (sz + 8), sz, sz); var a := _seen(r, q, id == pick.mon); if a > 0.05: _face(id, q, "m" + id, id == pick.mon, a)
		y += ceili(g[1].size() / float(per)) * (sz + 8) + 10
	_scrolled(r, y + scroll - r.position.y - 18)

func _mon_facts(r: Rect2) -> void:
	var id: String = pick.mon; var x := r.position.x; var y := r.position.y
	if BossDB.B.has(id): _boss_facts(r, id); return
	var d: Dictionary = EnemyDB.E[id]; var el := elite >= 0
	if id != "dummy":
		var names := [Loc.t("Normal")] + EnemyDB.ELITE.map(func(q): return Loc.t(q.n)); var ws := names.map(func(t): return Kit.width(t, 13, "bold") + 16.0); var total := 24.0; for v in ws: total += v
		for line in ([[0, 1, 2, 3, 4]] if total <= r.size.x else [[0, 1, 2], [3, 4]]):      # long names get a second row
			var used: float = (line.size() - 1) * 6.0; for i in line: used += ws[i]
			var px := x; var pad: float = (r.size.x - used) / line.size()
			for i in line: var pw: float = ws[i] + pad; pill("el%d" % i, Rect2(px, y, pw, 30), names[i], elite == i - 1, func(): elite = i - 1; _show(), Kit.SUN if i == 0 else EnemyDB.ELITE[i - 1].c); px += pw + 6
			y += 36
		y += 6
	y = _head(x, y, Loc.t("Attributes"))
	if id == "dummy": y = _row(r, y, Loc.t("Health"), Loc.t("Endless"))      # what depends on the level of the region or on how many play is not shown: it is different on every map
	else:
		if el: var up: Array = EnemyDB.TIER.slice(1); y = _row(r, y, Loc.t("Health, by tier"), " / ".join(up.map(func(q): return "×%.1f" % q.hp)), EnemyDB.ELITE[elite].c.lightened(0.3)); y = _row(r, y, Loc.t("Damage, by tier"), " / ".join(up.map(func(q): return "+%d%%" % roundi((q.dmg - 1.0) * 100.0))), EnemyDB.ELITE[elite].c.lightened(0.3))
		y = _row(r, y, Loc.t("Speed"), Loc.t("Does not move") if d.sp <= 0.0 else Loc.f("{0} m/s", ["%.1f" % d.sp]))
		y = _row(r, y, Loc.t("Attacks from"), Loc.f("{0} m away", [str(d.rng[1])])); y = _row(r, y, Loc.t("Warning before a hit"), "%.2f s" % d.wind)
		var c := [0.75, 1.25].map(func(m): return maxf(d.gold * EnemyDB.heft("gold", id, Geo.LEVEL[d.b[0]] * 0.85 + 0.2, Vector3.ZERO, true) * Loot.COIN * (EnemyDB.TIER[1 if m < 1.0 else 3].gold if el else 1.0) * m, Loot.LEAST)); c = [int(c[0]), ceili(c[1])]; y = _row(r, y, Loc.t("Coins"), Kit.num(c[0]) if c[0] == c[1] else "%s–%s" % c.map(func(n): return Kit.num(n)), Kit.SUN)
		y = _row(r, y, Loc.t("Seen in"), "")
		y -= 25; var bx := r.end.x
		for b in d.b.slice(0, 3): var w := minf(Kit.width(Loc.t(Geo.BIOME_NAME[b]), 14, "bold") + 16, r.size.x * 0.34); bx -= w; Kit.box(self, Rect2(bx, y, w, 22), Color(Geo.BIOME_COLOR[b], 0.24), Color(0, 0, 0, 0), 0, 7); Kit.text(self, Vector2(bx + w * 0.5, y + 16), Loc.t(Geo.BIOME_NAME[b]), 14, Geo.BIOME_COLOR[b].lightened(0.4), "bold", 1, w - 12); bx -= 5
		y += 32
	y = _head(x, y, Loc.t("Behaviour")); y += Kit.wrap(self, Vector2(x, y + 14), (" " if Loc.lang == "en" else "").join(EnemyDB.habits(id).map(func(h): return Loc.t(h))), r.size.x, 16) + 8
	if id == "dummy": return
	y = _head(x, y, Loc.t("Carries one of these powers")); var decks: Array = d.decks; var left := r.end.y - y - 52.0; var ts := clampf(left / decks.size() - 8.0, 26.0, 42.0)
	for i in decks.size():
		var deck: Array = ([EnemyDB.ELITE[elite].mod] if el else []) + decks[i]; var s := minf(ts, (r.size.x - 20) / deck.size() - 6.0); Kit.text(self, Vector2(x, y + ts * 0.5 + 5), str(i + 1), 14, Kit.DIM, "num")
		for k in deck.size(): _tile(deck[k], Rect2(x + 20 + k * (s + 6), y + (ts - s) * 0.5, s, s), "d%d_%d" % [i, k])
		y += ts + 8
	if y + 30 < r.end.y: Kit.wrap(self, Vector2(x, y + 16), Loc.t("Farther out they are tougher and add more modules. What they carry is what they can drop."), r.size.x, 14, Kit.DIM)

func _boss_facts(r: Rect2, id: String) -> void:
	var x := r.position.x; var y := _head(r.position.x, r.position.y, Loc.t("Attributes")); var d: Dictionary = BossDB.B[id]; var inf: Dictionary = Boss.INFO[id]
	y = _row(r, y, Loc.t("Speed"), Loc.t("Hops") if inf.sp <= 0.0 else Loc.f("{0} m/s", ["%.1f" % inf.sp])); y = _row(r, y, Loc.t("Waits in"), Loc.t(Geo.BIOME_NAME[_biome(id)]), Geo.BIOME_COLOR[_biome(id)].lightened(0.3)); y += 10
	y = _head(x, y, Loc.t("Signature module")); var m := Mods.get_mod(d.sig); _tile(d.sig, Rect2(x, y, 58, 58), "sig"); Kit.text(self, Vector2(x + 74, y + 18), Loc.t(m.name), 18, Mods.RARITY_COLOR[5], "bold", 0, r.size.x - 76); Kit.wrap(self, Vector2(x + 74, y + 39), Loc.t(m.desc), r.size.x - 76, 14, Color.WHITE); y += maxf(66.0, 32.0 + Kit.wrap_h(Loc.t(m.desc), r.size.x - 76, 14)) + 2
	Kit.text(self, Vector2(x, y + 14), Loc.t("Always dropped when it dies."), 15, Kit.MINT, "bold", 0, r.size.x); y += 32
	y = _head(x, y, Loc.t("Favourite shots")); var shots := []; for s in d.shots: if not s in shots: shots.append(s)
	for k in shots.size(): _tile(shots[k], Rect2(x + k * 50, y, 42, 42), "s%d" % k)
	y += 54; y = _head(x, y, Loc.t("How it fights")); Kit.wrap(self, Vector2(x, y + 14), Loc.t("Every summon rolls three powers: one built around the signature, two from its favourite shots. The higher the level of its region, the more goes into them. It also has eight attacks of its own: three to begin with, and five others once it is angry. The deeper you are, the denser they get and the less time there is between them."), r.size.x, 15)

# ------------------------------------------------------------------ modules
func _mods() -> Array:
	var a := []; Mods.get_mod("spark")
	for id in Mods.order: if filter < 0 or Mods.db[id].type == filter: a.append(id)
	a.sort_custom(func(p, q): var m := Mods.get_mod(p); var n := Mods.get_mod(q); return m.type * 10000 + (5000 if m.get("hidden", false) else 0) + m.rar * 500 + m.i < n.type * 10000 + (5000 if n.get("hidden", false) else 0) + n.rar * 500 + n.i)
	return a

func _mod_list(r: Rect2) -> void:
	var tw := (r.size.x - 69.0) / 7.0
	for k in 7: pill("f%d" % k, Rect2(r.position.x + k * (tw + 5), r.position.y, tw, 30), Loc.t(BuildUi.TABS[k]), filter == k - 1, func(): filter = k - 1; scroll = 0.0, Color.WHITE if k == 0 else Mods.TYPE_COLOR[k - 1])
	var lens := Rect2(r.end.x - 34, r.position.y, 34, 30); seek.button(self, lens, hot("lens", lens, func(): seek.toggle(); scroll = 0.0)); var low := 0.0
	if seek.on: seek.put(Rect2(r.position + Vector2(0, 40), Vector2(r.size.x, 30))); low = 40.0
	var g := Rect2(r.position + Vector2(4, 46 + low), r.size - Vector2(8, 50 + low)); var ids := seek.pick(_mods(), Seek.of_mod); if ids.is_empty(): Kit.text(self, g.position + Vector2(4, 22), Loc.t("Nothing matches."), 15, Kit.DIM, "bold")
	var per := maxi(int((g.size.x + 9) / 59.0), 5); var sz := (g.size.x + 9) / per - 9.0
	_scrolled(g, ceili(ids.size() / float(per)) * (sz + 9) - 5)
	for i in ids.size(): var q := Rect2(g.position + Vector2((i % per) * (sz + 9), int(i / per) * (sz + 9) - scroll), Vector2(sz, sz)); var a := _seen(g, q, ids[i] == pick.mod); if a > 0.05: _tile(ids[i], q, "i" + ids[i], ids[i] == pick.mod, a)

func _mod_facts(r: Rect2) -> void:
	var id: String = pick.mod; var m := Mods.get_mod(id); var x := r.position.x; var y := r.position.y; var rows := BuildUi.mod_rows(id); var hid: bool = m.get("hidden", false)
	if hid: rows.pop_front()      # monsters do not count mana
	if not rows.is_empty(): y = _head(x, y, Loc.t("Attributes"))
	for l in rows: y = _row(r, y, Loc.t(l[0]), l[1], BuildUi.row_color(l, Kit.RED), BuildUi.row_icon(l))
	if m.type == Mods.T.PROJ and m.s > 0.0: y = _row(r, y, Loc.t("Speed"), Loc.f("{0} m/s", [int(m.s)]), Color.WHITE, "a_speed")
	if not hid: y = _row(r, y, Loc.t("Scrap value"), Kit.num(int(Game.price(id) * 0.3)), Kit.SUN, "coin")
	y += 10; y = _head(x, y, Loc.t("How it works")); y += Kit.wrap(self, Vector2(x, y + 14), Loc.t(["Fires when the power reaches it.", "Happens right where it is cast. Put a trigger in front of it to choose the place.", "Changes every shot to its right in the same cast.", "Casts several of the groups after it at once. A group is a shot with the modifiers in front of it and whatever it sets off.", "Decides which modules play, and how often.", "Works as long as it sits in a slot. It is never cast."][m.type]), r.size.x, 15) + 10
	y = _head(x, y, Loc.t("Where to find it")); var bosses := BossDB.B.keys().filter(func(b): return BossDB.B[b].sig == id)
	y += Kit.wrap(self, Vector2(x, y + 14), Loc.t("Only monsters can use this one. It never drops.") if hid else (Loc.f("Dropped by {0}. There is only one in each world.", [_mon_name(bosses[0])]) if not bosses.is_empty() else Loc.t("Monsters, shops, chests and machines. Rarer modules show up farther out.")), r.size.x, 15) + 10
	var who := bosses + BossDB.B.keys().filter(func(b): return id in BossDB.B[b].shots) + EnemyDB.E.keys().filter(func(k): return EnemyDB.E[k].decks.any(func(q): return id in q)); var el := EnemyDB.ELITE.filter(func(q): return q.mod == id)
	if who.is_empty() and el.is_empty(): return
	y = _head(x, y, Loc.t("Used by"))
	if not el.is_empty(): Kit.text(self, Vector2(x, y + 14), Loc.f("Every {0} elite", [Loc.t(el[0].n)]), 15, el[0].c.lightened(0.3), "bold", 0, r.size.x); y += 26
	var sz := 58.0; var per := int((r.size.x + 8) / (sz + 8))
	for i in who.size(): var q := Rect2(x + (i % per) * (sz + 8), y + int(i / per) * (sz + 8), sz, sz); if q.end.y <= r.end.y + 8: _face(who[i], q, "w" + who[i], false)

# ------------------------------------------------------------------ potentials
func _starter() -> bool: return pick.pot.begins_with("s:")
func _pot() -> Dictionary: var q: PackedStringArray = pick.pot.split(":"); return Mods.starter_potential(int(q[1])) if q[0] == "s" else Mods.pot_base(int(q[0]), int(q[1]))

func _gem(key: String, q: Rect2, rar: int, cap: int, on: bool, cb: Callable, name: String) -> void:
	var h := hot(key, q, cb); var c: Color = Mods.RARITY_COLOR[rar]; if on: Kit.box(self, q.grow(4), Color(0, 0, 0, 0), Color.WHITE, 3, 14)
	Kit.box(self, q.grow(h * 2), Kit.q(c.darkened(0.78).lerp(c.darkened(0.5), h)), Kit.q(Color(c.lerp(Color.WHITE, h), 0.85)), 2, 11); var m := q.get_center(); Kit.core(self, q, {"name": name, "rar": rar, "cap": cap})
	if hover == key: tip = Loc.pot(name); tip_at = Vector2(m.x, q.position.y)

func kind_of() -> int: return -1 if _starter() else int(pick.pot.get_slice(":", 0))
func _pot_list(r: Rect2) -> void:
	smax = 0.0; scroll = 0.0; var lw := minf(118.0, r.size.x * 0.27); var cw := (r.size.x - lw - 3 * 8.0) / 4.0; var rh := minf(66.0, (r.size.y - 60.0) / (Mods.POT_KINDS.size() + 1.0) - 8.0)
	for g in 4: Kit.text(self, Vector2(r.position.x + lw + g * (cw + 8) + cw * 0.5, r.position.y + 14), Loc.t(Mods.POT_NOUN[g + 1]), 14, Mods.RARITY_COLOR[g + 1], "bold", 1, cw)
	var N := Mods.POT_KINDS.size()
	for k in N + 1:
		var y := r.position.y + 28 + k * (rh + 8); if k == N: y += 10
		Kit.text(self, Vector2(r.position.x, y + rh * 0.5 + 6), Loc.t("Starters") if k == N else Loc.t(Mods.POT_KINDS[k].n), 17, Color.WHITE, "head", 0, lw - 10)
		for g in Mods.STARTERS.size() if k == N else 4:
			var q := Rect2(r.position.x + lw + g * (cw + 8), y, cw, rh)
			if k == N: var p := Mods.starter_potential(g); var id := "s:%d" % g; _gem("p" + id, q, 0, p.cap, pick.pot == id, _choose.bind(id), p.name)
			else: var b := Mods.pot_base(k, g + 1); var id := "%d:%d" % [k, g + 1]; _gem("p" + id, q, g + 1, b.cap, pick.pot == id, _choose.bind(id), b.name)

func _pot_facts(r: Rect2) -> void:
	var pc := func(v: float) -> String: return "%d%%" % roundi(v * 100)
	var b := _pot(); var x := r.position.x; var y := r.position.y; var st := _starter(); var got := not rolled.is_empty(); var o := Mods.pot_odds(maxi(kind_of(), 0), b.rar); var c1 := x + r.size.x * (0.52 if got else 0.62); var c2 := x + r.size.x * 0.78
	Kit.text(self, Vector2(x, y + 15), Loc.t("Attributes"), 17, Kit.SUN, "head", 0, r.size.x * 0.34); Kit.text(self, Vector2(c1, y + 15), Loc.t("Base"), 14, Kit.DIM, "bold", 2, 80)
	Kit.text(self, Vector2(c2 if got else r.end.x, y + 15), Loc.t("Starts with") if st else Loc.t("Drops with"), 14, Kit.DIM, "bold", 2, 96)
	if got: Kit.text(self, Vector2(r.end.x, y + 15), Loc.t("This one"), 14, Mods.RARITY_COLOR[b.rar], "bold", 2, 84)
	y += 32; var pop := 1.0 - pow(1.0 - clampf(roll_t * 4.0, 0, 1), 3.0)
	for l in BuildUi.POT_ROWS:
		draw_texture_rect(Icons.tex("a_" + l[1]), Rect2(x, y + 1, 19, 19), false); Kit.text(self, Vector2(x + 27, y + 16), Loc.t(l[0]), 16, Kit.DIM, "body", 0, r.size.x * 0.34 - 27); Kit.text(self, Vector2(c1, y + 16), BuildUi.pot_word(l, b[l[1]]), 16, Color.WHITE, "bold", 2, 86)
		if l[1] in ["casts", "shuffle"]:
			if not st: Kit.text(self, Vector2(c2 if got else r.end.x, y + 16), ("%s: " % Loc.t("Yes") if l[1] == "shuffle" else "%d+: " % (b.casts + 1)) + pc.call(o[l[1]]), 15, Kit.DIM, "bold", 2, r.size.x * 0.25 if got else 130.0)
		elif not (st and l[1] == "cap"):
			var g := Mods.pot_range(b, l[1]); var f: String = l[2].get_slice(" ", 0).replace("/s", "").replace("°", "").replace("×", ""); Kit.text(self, Vector2(c2 if got else r.end.x, y + 16), "%s – %s" % [f % g[0], f % g[1]], 15, Kit.DIM, "bold", 2, r.size.x * 0.25 if got else 130.0)
		if got:
			var v = rolled[l[1]]; var d: float = (float(v) - float(b[l[1]])) * l[4]; Kit.text(self, Vector2(r.end.x + (1.0 - pop) * 16.0, y + 16), BuildUi.pot_word(l, v), 17, Color(Color.WHITE if absf(d) < 0.004 else (Kit.MINT if d > 0 else Kit.RED), pop), "bold", 2, r.size.x * 0.21)
		y += 27
	y += 6
	if st: return
	y = _head(x, y, Loc.t("It may also come with"))
	var ir := r.grow_individual(-27, 0, 0, 0); for k in 3: draw_texture_rect(Icons.tex(["a_always", "a_speed", "a_affix"][k]), Rect2(x, y + 1 + k * 25.0, 19, 19), false)
	y = _row(ir, y, Loc.t("A module it always casts"), pc.call(o.always)); y = _row(ir, y, Loc.t("Shots at half or double speed"), pc.call(o.speed))
	y = _row(ir, y, Loc.t("One of these bonuses"), pc.call(o.affix)); y += Kit.wrap(self, Vector2(x, y + 14), Loc.t(", ").join(Mods.AFFIX.map(func(a): return Loc.t(a.t))), r.size.x, 14, Kit.DIM) + 8
	if got:
		if rolled.always != "": Kit.text(self, Vector2(x, y + 14), Loc.f("Always casts {0}", [BuildUi._gifts(rolled)]), 16, Color(Kit.SUN, pop), "bold", 0, r.size.x); y += 24
		if not rolled.affix.is_empty(): Kit.text(self, Vector2(x, y + 14), Loc.t(rolled.affix.t), 16, Color(Kit.SUN, pop), "bold", 0, r.size.x)
	big("roll", Rect2(x, r.end.y - 54, r.size.x, 50), Loc.t("Roll another") if got else Loc.t("Roll an example"), func(): var q: PackedStringArray = pick.pot.split(":"); rolled = Mods.roll_type(rng, int(q[0]), int(q[1])); roll_t = 0.0, Mods.RARITY_COLOR[b.rar])

# ------------------------------------------------------------------ perks
func _perk_list(r: Rect2) -> void:
	var ids := Game.perks_by_kind(); var g := Rect2(r.position + Vector2(4, 4), r.size - Vector2(8, 8)); var h := 58.0; _scrolled(g, ids.size() * (h + 7) - 7)
	for i in ids.size():
		var id: String = ids[i]; var q := Rect2(g.position.x, g.position.y + i * (h + 7) - scroll, g.size.x, h); var on: bool = pick.perk == id; var a := _seen(g, q, on); if a < 0.05: continue
		var c := OverUi.tint(id); var v := hot("k" + id, q, _choose.bind(id)); Kit.box(self, q, Kit.q(Color(Color("241a52").lerp(c.darkened(0.6), maxf(v, 0.6 if on else 0.0)), a)), Kit.q(Color(Color.WHITE if on else c, a * (1.0 if on else 0.4 + 0.6 * v))), 3 if on else 2, 12)
		draw_texture_rect(Icons.tex(OverUi.icon(id)), Rect2(q.position + Vector2(14, h * 0.5 - 18), Vector2(36, 36)), false, Color(1, 1, 1, a)); Kit.text(self, q.position + Vector2(64, h * 0.5 + 7), Loc.t(Game.PERKS[id][0]), 19, Color(1, 1, 1, a), "head", 0, g.size.x - 112)
		if Game.has(id): var m := q.position + Vector2(g.size.x - 24, h * 0.5); draw_polyline(PackedVector2Array([m + Vector2(-7, 0), m + Vector2(-2, 6), m + Vector2(8, -6)]), Color(Kit.MINT, a), 4.0, true)

func _perk_facts(r: Rect2) -> void:
	var x := r.position.x; var y := _head(r.position.x, r.position.y, Loc.t("How it works")); y += Kit.wrap(self, Vector2(x, y + 14), Loc.t(Game.PERKS[pick.perk][1]), r.size.x, 17) + 14
	y = _head(x, y, Loc.t("Where to find it")); y += Kit.wrap(self, Vector2(x, y + 14), Loc.t("Every world boss lets you choose one of three. You can have each perk once, and you keep it for the whole run."), r.size.x, 15) + 14
	y = _head(x, y, Loc.t("In co-op")); y += Kit.wrap(self, Vector2(x, y + 14), Loc.t("It is only offered while somebody plays with you. In a room, one of your choices is often one of these." if pick.perk in Game.TEAM_PERKS else "Perks are your own. Everybody chooses for themselves."), r.size.x, 15) + 14
	y = _row(r, y, Loc.t("Perks you have"), "%d / %d" % [Game.perks.size(), Game.PERKS.size()], Kit.MINT)

# ------------------------------------------------------------------ weather
func _wx_list(r: Rect2) -> void:
	var g := Rect2(r.position + Vector2(4, 4), r.size - Vector2(8, 8)); var h := 50.0; var y := g.position.y - scroll
	for s in [["In many places", Weather.SHARED.keys()], ["Only in one place", Weather.OWN]]:
		if y > g.position.y - 12: Kit.text(self, Vector2(g.position.x, y + 16), Loc.t(s[0]), 17, Kit.SUN, "head")
		y += 27
		for id in s[1]:
			var q := Rect2(g.position.x, y, g.size.x, h); y += h + 6; var on: bool = pick.wx == id; var a := _seen(g, q, on); if a < 0.05: continue
			var c: Color = Weather.K[id].c; var v := hot("k" + id, q, _choose.bind(id)); Kit.box(self, q, Kit.q(Color(Color("241a52").lerp(c.darkened(0.6), maxf(v, 0.6 if on else 0.0)), a)), Kit.q(Color(Color.WHITE if on else c, a * (1.0 if on else 0.25 + 0.75 * v))), 3 if on else 2, 12)
			draw_texture_rect(Icons.tex("w_" + id), Rect2(q.position + Vector2(13, h * 0.5 - 16), Vector2(32, 32)), false, Color(1, 1, 1, a)); Kit.text(self, q.position + Vector2(58, h * 0.5 + 7), Loc.t(Weather.K[id].n), 18, Color(1, 1, 1, a), "head", 0, g.size.x - 74)
		y += 8
	_scrolled(g, y + scroll - g.position.y - 14)

static func wx_rows(id: String) -> Array:
	## What a kind of weather changes, in numbers: [label, value, colour]. The power editor shows them too.
	var k: Dictionary = Weather.K[id]; var a := []
	for b in k.get("el", {}): a.append([Loc.f("{0} damage", [Loc.t(Mods.ELEM_NAME[b])]), "%+d%%" % roundi((k.el[b] - 1.0) * 100.0), Mods.ELEM_COLOR[b].lightened(0.25)])
	for q in [["all", "All damage", 1.0], ["rate", "Rate of fire", 1.0], ["speed", "Speed", 0.0], ["mana", "Mana regen", 0.0], ["gold", "Coins", 1.0], ["see", "Monsters notice you from", 1.0], ["grav", "Gravity", 1.0]]: if k.has(q[0]): a.append([Loc.t(q[1]), "%+d%%" % roundi((k[q[0]] - q[2]) * 100.0), Kit.SUN])
	return a

func _wx_facts(r: Rect2) -> void:
	var id: String = pick.wx; var k: Dictionary = Weather.K[id]; var x := r.position.x; var y := _head(r.position.x, r.position.y, Loc.t("Attributes")); y = _row(r, y, Loc.t("Lasts"), Loc.f("{0} s", ["%d–%d" % Weather.SECS]))
	for q in wx_rows(id): y = _row(r, y, q[0], q[1], q[2])
	y = _head(x, y + 10, Loc.t("Where it happens")); var bx := x
	for b in Geo.BIOME_NAME.size():
		var o := Weather.odds(b); if not o.has(id): continue
		var sum := 0.0; for v in o.values(): sum += v
		var t := "%s %d%%" % [Loc.t(Geo.BIOME_NAME[b]), roundi(o[id] / sum * 100.0)]; var w := Kit.width(t, 14, "bold") + 18; if bx + w > r.end.x: bx = x; y += 28
		Kit.box(self, Rect2(bx, y, w, 23), Color(Geo.BIOME_COLOR[b], 0.24), Color(0, 0, 0, 0), 0, 7); Kit.text(self, Vector2(bx + w * 0.5, y + 16), t, 14, Geo.BIOME_COLOR[b].lightened(0.4), "bold", 1); bx += w + 5
	y += 40; if id == "clear": return
	y = _head(x, y, Loc.t("Perks that turn it around"))
	for pk in Weather.COUNTER.get(id, []) + ["chaser"]:
		var q := Rect2(x, y, r.size.x, 40); var v := hot("wp" + pk, q, func(): _go("perk", pk)); var c := OverUi.tint(pk); Kit.box(self, q, Color("241a52").lerp(c.darkened(0.6), v), Color(c, 0.4 + 0.6 * v), 2, 10); draw_texture_rect(Icons.tex(OverUi.icon(pk)), Rect2(x + 10, y + 7, 26, 26), false); Kit.text(self, Vector2(x + 48, y + 26), Loc.t(Game.PERKS[pk][0]), 16, Color.WHITE, "bold", 0, r.size.x - 60); y += 46
		if y + 40 > r.end.y: break

# ------------------------------------------------------------------ consumables
func _use_list(r: Rect2) -> void:
	smax = 0.0; scroll = 0.0; var ids: Array = Game.DRINK_KEYS + Game.HEARTS.keys(); var h := minf(92.0, (r.size.y - (ids.size() - 1) * 8.0) / ids.size()); var g := minf(52.0, h - 8.0)
	for i in ids.size():
		var id: String = ids[i]; var it := _item(id); var q := Rect2(r.position.x, r.position.y + i * (h + 8), r.size.x, h); var v := maxf(hot("u" + id, q, _choose.bind(id)), 0.0); var on: bool = pick.use == id; var c: Color = it[2]
		Kit.box(self, q, Kit.q(Color(c.darkened(0.74).lerp(c.darkened(0.5), v), 1.0)), Kit.q(Color.WHITE if on else Color(c, 0.4 + 0.6 * v)), 3 if on else 2, 12); draw_texture_rect(Icons.tex(id), Rect2(q.position + Vector2(42 - g * 0.5, h * 0.5 - g * 0.5), Vector2(g, g)), false)
		Kit.text(self, q.position + Vector2(86, h * 0.5 - 4), Loc.t(it[0]), 20, Color.WHITE, "head", 0, r.size.x - 104); Kit.text(self, q.position + Vector2(86, h * 0.5 + 20), Loc.t(it[1]), 15, Kit.DIM, "body", 0, r.size.x - 104)

func _use_facts(r: Rect2) -> void:
	var id: String = pick.use; var x := r.position.x; var y := _head(r.position.x, r.position.y, Loc.t("Attributes")); var i := Game.DRINK_KEYS.find(id)
	if i >= 0:
		y = _row(r, y, Loc.t("Key"), str(i + 1)); y = _row(r, y, Loc.t("Lasts"), Loc.t("Works at once") if id == "cola" else Loc.f("{0} s", [8 if id == "brew" else 12])); y = _row(r, y, Loc.t("Price"), Kit.num(Pois.drink_price()), Kit.SUN); y = _row(r, y, Loc.t("You have"), str(Game.drinks[id]))
	else:
		y = _row(r, y, Loc.t("Lasts"), Loc.t("Forever")); y = _row(r, y, Loc.t("Price in shops"), Kit.num(Pois.heart_price(id)), Kit.SUN); y = _row(r, y, Loc.t("Hearts"), Loc.f("+{0} max HP", [roundi(Game.hearts * 25.0)])); y = _row(r, y, Loc.t("Your max HP"), Kit.num(Game.max_hp()), Kit.MINT)
	y += 10; y = _head(x, y, Loc.t("How it works")); if i < 0: id = "heart"      # all of them work the same
	y += Kit.wrap(self, Vector2(x, y + 14), Loc.t({"cola": "Drink it when you are hurt. It is refused at full HP.", "brew": "Fills both powers at once and clears their recharge.", "rage": "Raises everything your powers do, including blasts and trails.", "soup": "Halves every hit, burns and poison included.", "heart": "Works the moment you touch it. The rarer it is, the more HP it gives. Every heart you own makes the next one dearer in shops."}[id]), r.size.x, 15) + 10
	y = _head(x, y, Loc.t("Where to find it")); Kit.wrap(self, Vector2(x, y + 14), Loc.t("Every shop has one. Chests sometimes hold one, and briefcases more often.") if i < 0 else Loc.t("The drink machine beside every shop never runs out. Monsters, chests and things that break drop them too."), r.size.x, 15)

# ------------------------------------------------------------------ power crafting
var low := 0.0                  # where the lesson on show ends, and where it should
var room_low := 0.0
func _craft(left: Rect2, r: Rect2) -> void:
	Kit.box(self, left, Color(Kit.PANEL, 0.96), Color(0, 0, 0, 0), 0, 14); Kit.box(self, r, Color(Kit.PANEL, 0.96), Color(0, 0, 0, 0), 0, 14); _craft_list(left.grow(-16)); _lesson(r.grow_individual(-28, -20, -28, -16))

func _craft_list(r: Rect2) -> void:
	var g := Rect2(r.position + Vector2(4, 4), r.size - Vector2(8, 8)); var h := 36.0; var y := g.position.y - scroll; var no := 0
	for lv in Guide.LEVELS.size():
		if y > g.position.y - 12 and y < g.end.y - 18: Kit.text(self, Vector2(g.position.x, y + 16), Loc.t(Guide.LEVELS[lv]), 17, Guide.LEVEL_COLOR[lv].lightened(0.25), "head")
		y += 27
		for l in Guide.LESSONS:
			if l.lv != lv: continue
			no += 1; var q := Rect2(g.position.x, y, g.size.x, h); y += h + 5; var on: bool = pick.craft == l.id; var a := _seen(g, q, on); if a < 0.05: continue
			var c: Color = Guide.LEVEL_COLOR[lv]; var v := hot("k" + l.id, q, _choose.bind(l.id)); Kit.box(self, q, Kit.q(Color(Color("241a52").lerp(c.darkened(0.6), maxf(v, 0.6 if on else 0.0)), a)), Kit.q(Color(Color.WHITE if on else c, a * (1.0 if on else 0.2 + 0.8 * v))), 3 if on else 2, 10)
			Kit.text(self, q.position + Vector2(26, h * 0.5 + 6), str(no), 15, Color(c.lightened(0.25), a), "num", 1); Kit.text(self, q.position + Vector2(50, h * 0.5 + 6), Loc.t(l.n), 17, Color(1, 1, 1, a), "bold", 0, g.size.x - 62)
		y += 8
	_scrolled(g, y + scroll - g.position.y - 13)

func _tall(l: Dictionary, w: float, k: float) -> float:
	## How much room a lesson takes at this size.
	return 82.0 * k + Kit.wrap_h(Loc.t(l.t), w, roundi(17 * k)) + l.ex.reduce(func(n, e): return n + _card_h(e, w, k) + 12.0 * k, -12.0 * k)
static func _card_w(w: float, k: float) -> float: return w - 230.0 * k
static func _card_h(e: Dictionary, w: float, k: float) -> float: return 106.0 * k + Kit.wrap_h(Loc.t(e.d), _card_w(w, k), roundi(16 * k))

func _lesson(r: Rect2) -> void:
	var l := Guide.lesson(pick.craft); var c: Color = Guide.LEVEL_COLOR[l.lv].lightened(0.25); var x := r.position.x; var y := r.position.y; var i := Guide.LESSONS.find(l)
	room_low = r.end.y - 38.0; var k := 1.0; while k > 0.6 and y + _tall(l, r.size.x, k) > room_low: k -= 0.05      # a small window gets a smaller page, not half of one
	Kit.text(self, Vector2(x, y + 14 * k), Loc.t(Guide.LEVELS[l.lv]), roundi(15 * k), c, "bold"); Kit.text(self, Vector2(x, y + 48 * k), Loc.t(l.n), roundi(31 * k), Color.WHITE, "head", 0, r.size.x); y += 80.0 * k
	y += Kit.wrap(self, Vector2(x, y), Loc.t(l.t), r.size.x, roundi(17 * k)) + 2.0 * k
	for n in l.ex.size(): y = _example("%s:%d" % [l.id, n], Vector2(x, y), r.size.x, k) + 12.0 * k
	low = y - 12.0 * k
	for q in [[-1, x], [1, r.end.x]]:      # on to the next one
		if i + q[0] < 0 or i + q[0] >= Guide.LESSONS.size(): continue
		var o: Dictionary = Guide.LESSONS[i + q[0]]; var t := Loc.t(o.n); var w := minf(Kit.width(t, 16, "bold"), r.size.x * 0.4); var b := Rect2(q[1] if q[0] < 0 else q[1] - w - 34.0, r.end.y - 28.0, w + 34.0, 32.0); var v := hot("turn%d" % q[0], b, func(): reveal = true; _choose(o.id)); var tc := Color.WHITE.lerp(Kit.SUN, v)
		Kit.tri(self, Vector2(b.position.x + 8 if q[0] < 0 else b.end.x - 8, b.get_center().y), 7.0, PI if q[0] < 0 else 0.0, tc); Kit.text(self, Vector2(b.position.x + (24.0 if q[0] < 0 else 8.0), b.get_center().y + 6), t, 16, tc, "bold", 0, w)

func _example(key: String, o: Vector2, w: float, k: float) -> float:
	## One example: what it is, its row, what it is good for in numbers, and the way to the practice room. Returns where it ends.
	var e := Guide.example(key); var ps := Guide.powers(key); var bad: bool = e.get("wrong", false); var bw := 168.0 * k; var tw := _card_w(w, k); var d := Loc.t(e.d); var ds := roundi(16 * k); var q := Rect2(o, Vector2(w, _card_h(e, w, k))); var x := o.x + 26.0 * k; var y := o.y; var nx := x
	Kit.plate(self, q, Kit.RED if bad else Kit.MINT, Color("221b42"), 12)
	if bad: WhyUi.mark(self, Vector2(x + 9 * k, y + 24 * k), Why.NOT, k); nx += 26.0 * k
	Kit.text(self, Vector2(nx, y + 31 * k), Loc.t(e.n), roundi(20 * k), Color.WHITE, "head", 0, tw - 26.0); Kit.wrap(self, Vector2(x, y + 55 * k), d, tw, ds); y += 46.0 * k + Kit.wrap_h(d, tw, ds)
	var n := 0; for p in ps: n += p.slots.filter(func(s): return s != "").size()
	var g := 46.0 * k; var s := minf(g, (tw - ps.size() * 108.0 * k) / n - 6.0 * k)
	for i in ps.size():
		if ps.size() > 1: Kit.key(self, Vector2(x, y + g * 0.5), "LMB" if i == 0 else "RMB"); x += 28.0
		_gem("gp%s_%d" % [key, i], Rect2(x, y, g, g), ps[i].pot.rar, ps[i].pot.cap, false, func(): _go("pot", "s:0" if e.pot is String else "%d:%d" % e.pot), ps[i].pot.name); _about("gp%s_%d" % [key, i], {"pot": ps[i].pot}, Rect2(x, y, g, g)); x += 58.0 * k
		for m in ps[i].slots.size(): if ps[i].slots[m] != "": _tile(ps[i].slots[m], Rect2(x, y + (g - s) * 0.5, s, s), "g%s_%d_%d" % [key, i, m]); _about("g%s_%d_%d" % [key, i, m], "m:" + ps[i].slots[m], Rect2(x, y + (g - s) * 0.5, s, s)); x += s + 6.0 * k
		x += 22.0 * k
	var bx := q.end.x - bw - 16.0 * k; var at: String = e.get("at", "one"); var mid := bx + bw * 0.5
	if at in ["one", "five", "near", "near5"]: Kit.text(self, Vector2(mid, o.y + 40 * k), Kit.num(roundf(Guide.worth(key))), roundi(32 * k), Kit.SUN, "num", 1, bw); Kit.text(self, Vector2(mid, o.y + 58 * k), Loc.t("a second, on all five") if Guide.many(e) else Loc.t("Damage per second"), maxi(roundi(13 * k), 10), Kit.DIM, "bold", 1, bw)
	big("try" + key, Rect2(bx, q.end.y - 57.0 * k, bw, 40.0 * k), Loc.t("Try it"), func(): Game.ui.practice("craft", key), Kit.SUN); return q.end.y

func _looked() -> Array: return look if visible else []
func _about(key: String, it, r: Rect2) -> void:
	## Nobody should have to leave a lesson to find out what is in it. The card says more than the name alone.
	if hover == key: look = [it, key.hash(), r]; tip = ""

# ------------------------------------------------------------------ input
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]: scroll = clampf(scroll + (70 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -70), 0.0, smax); accept_event(); return
	super(e)

func _input(e: InputEvent) -> void:
	if visible and seek.on and e is InputEventKey and e.pressed and e.physical_keycode in [KEY_ESCAPE, KEY_TAB]: seek.leave(); get_viewport().set_input_as_handled()

func _unhandled_key_input(e: InputEvent) -> void:
	if visible and tab == "mod" and not seek.on and e.pressed and not e.echo and e.physical_keycode == KEY_SLASH: seek.toggle(); get_viewport().set_input_as_handled(); return
	if visible and e.pressed and not e.echo and e.physical_keycode in [KEY_ESCAPE, KEY_TAB]: get_viewport().set_input_as_handled(); ui_close(); return
	if visible and tab == "tale" and e.pressed and e.physical_keycode in [KEY_PAGEDOWN, KEY_PAGEUP]: scroll = clampf(scroll + (300.0 if e.physical_keycode == KEY_PAGEDOWN else -300.0), 0.0, smax); get_viewport().set_input_as_handled(); return
	super(e)
	if visible and kb and e.pressed: reveal_hover()

func reveal_hover() -> void:
	## Arrow keys can walk past the edge of the list.
	var a := _hit(hover); if a.is_empty() or not hover[0] in ["i", "m", "k"]: return
	if a[0].end.y > size.y - 60: scroll = minf(scroll + 90, smax)
	elif a[0].position.y < 170: scroll = maxf(scroll - 90, 0.0)
