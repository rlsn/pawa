class_name Pois
extends Node3D
## Everything you press F on: chests, gacha machines, shops, drink machines, arcades, stations, beacons.

const CHEST := [["Lunchbox", Color("c98a4b")], ["Office Safe", Color("6f8fb8")]]
const RESPAWN := 540.0
var opened := {}               # poi id -> world time it was opened, for everybody: the free lootboxes of beaten camps
var mine := {}                 # lootboxes you had something from -> world time. They stay open for you, also when you leave and come back, see Game._state
var nodes := {}                # poi id -> {node, mat, d}
var near: Dictionary = {}      # interaction currently in reach
var pads: Array = []
var stock := {}                # shop id -> {list, rp, d, seed, luck, sold}: one stock for the whole room, kept by the host
var pend := {}                 # pulls that are paid and not out yet: key -> price
var anims: Array = []
var hold := 0.0
var clock := 0.0
var spawnp := Vector3(0, 10, 470)
var music_box := {}
var arcs := {}                 # arcade id -> running wave {left, t, ids, lv, fail}; shared so a new host can finish it
var wins := {}                 # arcade id -> how often it was beaten in this world, see harder
var _camp_of := {}
var toys := Toys.new()           # the ball, the bell and the benches

func _ready() -> void:
	for p in World.I.data.poi: if p.t != "blood": _make(p)      # there used to be blood banks. Their places stay in the map, because saves know all the others by number
	for c in Enemies.I.camps: if c.id >= Extras.CAMPS: _fire(c)
	_relabel(); Game.lang_changed.connect(_relabel); add_child(toys)
	Net.on("open", _on_open); Net.on("opened", _on_opened); Net.on("arcade", _on_arcade); Net.on("arcon", _on_arcon); Net.on("arcoff", _on_arcoff); Net.on("summon", _on_summon)
	Net.on("stock", func(_f, a): if stock.has(a[0]): _restock(a[0], a[1], a[2]))

func _mesh(m: Mk, p: Vector3, yaw := 0.0, far := 220.0, glow := Color.WHITE) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = m.mesh(); n.position = p; n.rotation.y = yaw; n.visibility_range_end = far
	var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/actor.gdshader"); mt.set_shader_parameter("glow_col", glow); n.material_override = mt
	add_child(n)
	return n

func _solid(p: Vector3, s: Vector3, yaw := 0.0) -> void:
	var b := StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0; var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = s; c.shape = x; c.position.y = s.y * 0.5; b.add_child(c); b.position = p; b.rotation.y = yaw; add_child(b)

var signs: Array = []          # [Label3D, English text, format args]
func _relabel() -> void:
	_lit = ""
	for s in signs: s[0].font = Kit.font("bold"); s[0].text = Loc.f(s[1], s[2].map(func(a): return place(a)))
	for id in stock: for e in stock[id].list: e.l.font = Kit.font("num"); e.name.font = Kit.font("bold"); e.name.text = ""
	for id in stock: stock[id].lock.font = Kit.font("bold"); if stock[id].list[0].it != null: _show(id)
	for id in stock: for e in stock[id].cans: e.l.font = Kit.font("num")

static func place(n: String) -> String:
	return Loc.f("{0} Outskirts", [Loc.t(n.trim_suffix(" Outskirts"))]) if n.ends_with(" Outskirts") else Loc.t(n)

var big: Array = []            # large signs that fade out when the camera is right under them
func _label(par: Node3D, t: String, y: float, size := 64, col := Color.WHITE, args := []) -> Label3D:
	var l := Label3D.new(); l.text = t; if t != "": signs.append([l, t, args])
	l.font = Kit.font("bold"); l.font_size = size; l.outline_size = 16; l.pixel_size = 0.006; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.position.y = y; l.modulate = col; l.visibility_range_end = 60.0; l.no_depth_test = false; par.add_child(l)
	if size >= 80: big.append(l)
	return l

const GL := Color(1, 1, 1, 0)
func _make(p: Dictionary) -> void:
	var m := Mk.new(); var id: int = p.id; var pos: Vector3 = p.p
	var yaw := fmod(id * 2.399, TAU)
	match p.t:
		"chest":
			var k := kind(p); var c: Color = CHEST[k][1]; var s := [0.9, 1.05][k] as float
			m.box(Vector3(0, 0.32, 0), Vector3(1.3, 0.64, 0.85) * s, c); m.box(Vector3(0, 0.7, 0), Vector3(1.36, 0.18, 0.9) * s, c.lightened(0.2)); m.box(Vector3(0, 0.55, -0.46 * s), Vector3(0.24, 0.24, 0.06), GL); m.box(Vector3(0, 0.98, 0), Vector3(0.5, 0.08, 0.12), Color("3a3f50"))
			for q in [-0.14, 0.14]: m.box(Vector3(q * 1.6, 0.9, 0), Vector3(0.08, 0.2, 0.12), Color("3a3f50"))
			var n := _mesh(m, pos, yaw, 200.0, Color("ffe07a"))
			nodes[id] = {"node": n, "d": p}; _solid(pos, Vector3(1.2, 0.9, 0.8) * s, yaw)
		"gacha":
			m.box(Vector3(0, 0.7, 0), Vector3(1.4, 1.4, 1.2), Color("ff3d81")); m.ball(Vector3(0, 2.0, 0), Vector3(0.78, 0.75, 0.7), Color("dff6ff"), 10, 7); m.box(Vector3(0, 2.85, 0), Vector3(1.2, 0.24, 1.0), Color("ff3d81")); m.box(Vector3(0, 0.45, -0.62), Vector3(0.5, 0.36, 0.06), Color("22162e")); m.box(Vector3(0.35, 0.95, -0.64), Vector3(0.24, 0.24, 0.1), GL)
			for k in 12: m.ball(Vector3(cos(k * 2.4) * 0.55, 1.65 + (k % 4) * 0.22, sin(k * 2.4) * 0.5 - 0.16), Vector3.ONE * 0.19, [Color("4ade80"), Color("38bdf8"), Color("c084fc"), Color("fbbf24")][k % 4], 6, 4)
			var n := _mesh(m, pos, yaw, 260.0, Color("ffe07a")); _label(n, "GACHA", 3.5, 90, Color("ff8ac0")); nodes[id] = {"node": n, "d": p}; _solid(pos, Vector3(1.4, 2.8, 1.2), yaw)
		"arcade":
			m.box(Vector3(0, 1.0, 0), Vector3(1.1, 2.0, 1.0), Color("2b2350")); m.box(Vector3(0, 1.45, -0.46), Vector3(0.86, 0.7, 0.1), GL); m.box(Vector3(0, 0.98, -0.62), Vector3(1.0, 0.1, 0.4), Color("ff3d81")); m.box(Vector3(0, 2.1, -0.1), Vector3(1.1, 0.3, 1.1), Color("ffd23f")); m.ball(Vector3(-0.25, 1.12, -0.64), Vector3.ONE * 0.08, Color("ff4040"), 6, 4)
			var n := _mesh(m, pos, yaw, 260.0, Color("5cf2ff")); _label(n, "FREE PLAY", 2.8, 70, Color("5cf2ff")); nodes[id] = {"node": n, "d": p}; _solid(pos, Vector3(1.1, 2.0, 1.0), yaw)
		"station":
			for s in [-1, 1]: m.box(Vector3(s * 1.7, 1.6, 0), Vector3(0.35, 3.2, 0.35), Color("3a4152"))
			m.box(Vector3(0, 3.4, 0), Vector3(4.2, 0.8, 0.6), Color("1f2a5a")); m.box(Vector3(0, 3.4, -0.32), Vector3(3.8, 0.5, 0.05), GL); m.box(Vector3(0, 3.4, 0.32), Vector3(3.8, 0.5, 0.05), GL); m.box(Vector3(0, 0.08, 0), Vector3(4.4, 0.16, 3.0), Color("8f97a8")); m.cyl(Vector3(0, 1.4, 0), 0.06, 0.06, 2.6, Color("b8bfcc"), 6); m.cyl(Vector3(0, 2.4, 0), 0.6, 0.6, 0.12, GL, 14)
			var n := _mesh(m, pos, yaw, 420.0, Color("5cf2ff")); _label(n, "METRO  {0}", 4.6, 80, Color("9ff4ff"), [p.n]); nodes[id] = {"node": n, "d": p}
			for s in [-1, 1]: _solid(pos + Vector3(s * 1.7, 0, 0).rotated(Vector3.UP, yaw), Vector3(0.4, 3.2, 0.4), yaw)
		"beacon":
			m.cyl(Vector3(0, 0.15, 0), 2.6, 2.2, 0.3, Color("2a2c3e"), 12); m.cyl(Vector3(0, 0.34, 0), 1.7, 1.7, 0.1, GL, 12); m.cyl(Vector3(0, 1.5, 0), 0.35, 0.2, 2.6, Color("4a5068"), 8); m.at(Vector3(0, 3.0, 0), Vector3(0.7, 0, 0)); m.cyl(Vector3.ZERO, 0.15, 1.3, 0.5, Color("e8ecf4"), 12); m.cyl(Vector3(0, 0.5, 0), 0.06, 0.06, 1.0, GL, 5)
			var n := _mesh(m, pos, yaw, 500.0, Color("ff3048")); nodes[id] = {"node": n, "d": p, "l": _label(n, Geo.BOSS_NAME[p.boss], 5.0, 110, Color("ff8a9a"))}
			_solid(pos, Vector3(0.7, 2.8, 0.7), 0)
			var b := MeshInstance3D.new(); var q := CylinderMesh.new(); q.top_radius = 1.4; q.bottom_radius = 1.4; q.height = 400 if Geo.where(pos) < 2 else 30; q.radial_segments = 10; q.cap_top = false; q.cap_bottom = false; b.mesh = q; b.position = pos + Vector3.UP * q.height * 0.5
			var bm := StandardMaterial3D.new(); bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; bm.albedo_color = Color(1, 0.2, 0.3, 0.13); bm.disable_fog = true; b.material_override = bm; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(b)
			nodes[id]["beam"] = b; nodes[id]["bm"] = bm
		"pad":
			m.cyl(Vector3(0, 0.12, 0), 1.5, 1.3, 0.24, Color("3a4152"), 12); m.cyl(Vector3(0, 0.26, 0), 1.0, 1.0, 0.06, GL, 12)
			for k in 3: m.at(Vector3(0, 0.3 + k * 0.02, 0), Vector3(0, k * TAU / 3, 0)); m.box(Vector3(0, 0, 0.5), Vector3(0.24, 0.05, 0.7), Color("e8ecf4"))
			var n := _mesh(m, pos, yaw, 260.0, Color("4dffd2")); pads.append({"p": pos, "v": p.v, "cd": 0.0})
			if p.has("sign"): _label(n, p.sign, 3.0, 76, Color("4dffd2"))
		"ledge":      # a platform bolted to a cliff
			m.box(Vector3(0, -0.4, 0), Vector3(8, 0.8, 8), Color("8a5f3c")); m.box(Vector3(0, -0.05, 3.9), Vector3(8, 0.12, 0.3), GL)
			for k in [-1, 1]: m.box(Vector3(k * 3.4, -3.2, 1.6), Vector3(0.5, 6.0, 0.5), Color("5a5f70")); m.box(Vector3(k * 3.9, 0.6, -0.6), Vector3(0.16, 1.2, 6.0), Color("d9483b"))
			_mesh(m, pos, 0.0, 420.0, Color("4dffd2")); _solid(pos - Vector3(0, 0.8, 0), Vector3(8, 0.8, 8))
		"shop":
			var y: float = p.yaw; var o := Transform3D(Basis(Vector3.UP, y), pos); var list := []
			for k in Loot.SHELF:
				var pm := Mk.new(); pm.cyl(Vector3(0, 0.45, 0), 0.5, 0.42, 0.9, Color("3a4152"), 10); pm.cyl(Vector3(0, 0.92, 0), 0.46, 0.46, 0.06, GL, 10)
				var pp := o * Vector3(-6.6 + k * 1.45, 0, 0.8 if k % 2 else -0.8); var n := _mesh(pm, pp, y, 120.0, Color("ffe9b0"))
				var s := Sprite3D.new(); s.pixel_size = 0.0085; s.billboard = BaseMaterial3D.BILLBOARD_ENABLED; s.shaded = false; s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD; s.position.y = 1.65; s.visibility_range_end = 70; n.add_child(s)
				var nl := _label(n, "", 2.55, 34); nl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM; nl.offset.y = 0.0; nl.width = 310.0; nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; nl.outline_size = 10; nl.visibility_range_end = 14.0      # what it is, in the colour of its rarity
				list.append({"p": pp, "s": s, "l": _label(n, "", 2.35, 56, Color("ffe07a")), "name": nl, "glow": n.material_override, "it": null, "price": 0})
			var rm := Mk.new(); rm.box(Vector3(0, 0.6, 0), Vector3(0.7, 1.2, 0.5), Color("ffd23f")); rm.box(Vector3(0, 0.9, -0.26), Vector3(0.5, 0.3, 0.04), GL)
			var rp := o * Vector3(8.0, 0, 1.6); _label(_mesh(rm, rp, y + PI, 120.0, Color("39d98a")), "RESTOCK", 1.6, 50)
			var km := Mk.new(); var kp := o * Vector3(-7.6, 0, -2.6)
			var keeper := Rig.new().build("tourist", Color("ff8a3d"), Color("343a52"), Color("e8c0a0"), Color("4dffb8")); keeper.position = kp; keeper.rotation.y = y + PI; add_child(keeper); anims.append(keeper); _label(keeper, p.n, 2.4, 60, Color("ffe07a"))
			var hung := Node3D.new(); hung.position = o * Vector3(-0.1, 0, 0); add_child(hung); var ll := _label(hung, "", 3.3, 72, Color("ff8a9a")); ll.visibility_range_end = 70.0
			stock[id] = {"list": list, "rp": rp, "d": p, "lock": ll, "cans": _drinks(o * Geo.CANS, y)}; _shelve(id, randi(), FIRST, 0)
		"spawn": spawnp = pos
		"hatch":      # nobody has used this lift in years
			var W := Color("6b4a33"); var R := Geo.PIT + 3.4; var top := 27.0
			for k in 4:
				var a := k * TAU / 4 + PI / 4; var f := Vector3(cos(a), 0, sin(a)) * R; var gy: float = World.I.ground(pos.x + f.x, pos.z + f.z) - pos.y; var to := Vector3(cos(a) * 3.0, top, sin(a) * 3.0); var foot := Vector3(f.x, gy - 1.0, f.z); var d := to - foot
				m.xf = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), (foot + to) * 0.5); m.box(Vector3.ZERO, Vector3(1.1, d.length(), 1.1), W); _solid(pos + Vector3(f.x, gy - 1.0, f.z), Vector3(1.8, 6.0, 1.8), -a)
				m.at(Vector3(f.x, gy + 5.6, f.z)); m.box(Vector3.ZERO, Vector3(0.9, 0.9, 0.9), GL)
			for q in 3: var u := (q + 1) / 4.0; var w := lerpf(R * 1.42, 6.0, u); m.at(Vector3(0, top * u, 0)); for s in [-1, 1]: m.box(Vector3(s * w * 0.5, 0, 0), Vector3(0.6, 0.6, w), Color("8a5a3c")); m.box(Vector3(0, 0, s * w * 0.5), Vector3(w, 0.6, 0.6), Color("8a5a3c"))
			m.at(Vector3.ZERO); m.box(Vector3(0, top, 0), Vector3(8.4, 1.0, 8.4), Color("4a3428")); m.box(Vector3(0, top + 6.6, 0), Vector3(8.8, 0.6, 7.0), Color("8a3a2a")); for s in [-1, 1]: m.box(Vector3(s * 3.8, top + 3.4, 0), Vector3(0.5, 6.2, 0.5), W); m.box(Vector3(0, top + 6.9, s * 3.4), Vector3(8.4, 0.35, 0.35), GL)
			for k in 12: var a := k * TAU / 12; m.at(Vector3(0, top + 3.4 + sin(a) * 2.4, cos(a) * 2.4), Vector3(a, 0, 0)); m.box(Vector3.ZERO, Vector3(0.5, 1.4, 0.5), Color("c9ced8"))
			m.at(Vector3.ZERO); m.cyl(Vector3(0, top - 24.0, 2.4), 0.09, 0.09, 54.0, Color("c9ced8"), 5); m.box(Vector3(0, top - 50.0, 2.4), Vector3(3.4, 0.4, 3.4), Color("4a4450")); m.box(Vector3(0, top - 46.4, 2.4), Vector3(3.4, 0.3, 3.4), Color("8a5a3c")); for s in [-1, 1]: m.box(Vector3(s * 1.5, top - 48.2, 2.4), Vector3(0.24, 3.6, 0.24), Color("8a5a3c"))      # the lift got stuck half way
			var n := _mesh(m, pos, 0.0, 900.0, Color("ffb84a")); var l := _label(n, "OUT OF ORDER", top + 9.0, 220, Color("ffb84a")); l.visibility_range_end = 420.0; l.pixel_size = 0.011; nodes[id] = {"node": n, "d": p}
			var b := MeshInstance3D.new(); var q := CylinderMesh.new(); q.top_radius = 9.0; q.bottom_radius = 5.5; q.height = 170.0; q.radial_segments = 18; q.cap_top = false; q.cap_bottom = false; b.mesh = q; b.position = pos + Vector3.UP * 84.0
			var bm := StandardMaterial3D.new(); bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; bm.albedo_color = Color(1.0, 0.45, 0.12, 0.10); bm.cull_mode = BaseMaterial3D.CULL_DISABLED; bm.disable_fog = true; b.material_override = bm; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(b)
		"vent":
			m.cyl(Vector3(0, 0.35, 0), 2.6, 1.5, 0.9, Color("4f6470"), 9); m.cyl(Vector3(0, 0.82, 0), 1.35, 1.35, 0.08, GL, 9); for k in 5: m.ball(Vector3(cos(k * 1.26) * 2.3, 0.2, sin(k * 1.26) * 2.3), Vector3(0.7, 0.5, 0.7), Color("3f525e"), 6, 4, 0.12)
			_mesh(m, pos, yaw, 200.0, Color("7ff0ff"))
		"exit":
			var e := Geo.where(pos + Vector3.UP); if e == 0: return
			m.cyl(Vector3(0, 0.12, 0), 2.0, 1.8, 0.24, [Color.WHITE, Color("eef1fb"), Color("6b4a33"), Color("8fa09c")][e], 12); m.cyl(Vector3(0, 0.26, 0), 1.4, 1.4, 0.06, GL, 12); for s in [-1, 1]: m.box(Vector3(s * 1.6, 1.6, 0), Vector3(0.2, 3.2, 0.2), [Color.WHITE, Color("c5cff0"), Color("8a5a3c"), Color("6f7f7a")][e])
			m.box(Vector3(0, 3.2, 0), Vector3(3.6, 0.36, 0.3), [Color.WHITE, Color("c5cff0"), Color("8a5a3c"), Color("6f7f7a")][e]); if e == 3: m.cyl(Vector3(0, -pos.y * 0.5 + 1.5, 0), 0.06, 0.06, -pos.y - 3.0, Color("e8dcc0"), 5)
			var n := _mesh(m, pos, 0.0, 260.0, Color("4dffd2")); _label(n, ["", "LOG OUT", "WAY UP", "WAY UP"][e], 3.9, 70, Color("8dffe0")); nodes[id] = {"node": n, "d": p}
		"ad":
			var ads := ["DRINK\nCOLD BREW", "LOST?\nSO ARE WE", "VOTE\nFOR RAIN", "HIRING:\nBOSS SLAYERS", "PAWA-MART\nIT'S PAWAFUL", "YOUR AD\nHERE (HELP)", "HAVE YOU TRIED\nTHE NUKE?", "11 BOSSES\n0 REFUNDS"]
			var l := Label3D.new(); l.text = ads[id % ads.size()]; signs.append([l, l.text, []]); l.font_size = 150; l.pixel_size = 0.0095; l.outline_size = 0; l.modulate = [Color("ffd23f"), Color("5cf2ff"), Color("ff8ac0"), Color("8dff9a")][id % 4]; l.position = pos; l.rotation.y = p.yaw; l.visibility_range_end = 240; l.line_spacing = -20; add_child(l)
			var l2 := l.duplicate(); l2.rotation.y += PI; l2.position -= Vector3(sin(p.yaw), 0, cos(p.yaw)) * 0.5; signs.append([l2, l.text, []]); add_child(l2)

var _lect := {}                # the book on the terrace. It stays with us once it is made, because the signs do
func lectern(on: bool) -> void:
	if _lect.is_empty():
		if not on: return
		var m := Mk.new(); var pos := Vector3(0, Terrace.Y + 0.05, 0); m.cyl(Vector3(0, 0.12, 0), 1.5, 1.4, 0.24, Terrace.STONE, 16); m.cyl(Vector3(0, 0.34, 0), 1.0, 0.9, 0.2, Terrace.SHADE, 16); m.cyl(Vector3(0, 0.95, 0), 0.30, 0.20, 1.1, Terrace.STONE, 10); m.at(Vector3(0, 1.55, 0), Vector3(0.45, 0, 0)); m.box(Vector3.ZERO, Vector3(1.7, 0.14, 1.2), Terrace.INLAY); m.at(); m.torus(Vector3(0, 0.26, 0), 1.25, 0.05, GL, 28, 4)
		var n := _mesh(m, pos, 0.0, 400.0, Color("ffb45a")); var bk := MeshInstance3D.new(); bk.mesh = (load("res://data/lady.res") as LadyData).parts.book; bk.material_override = Lady.skin(); bk.position = Vector3(0, 2.15, 0.05); bk.rotation = Vector3(-1.05, 0, 0); bk.scale = Vector3.ONE * 6.0; n.add_child(bk)
		var b := MeshInstance3D.new(); n.add_child(b); var bm := StandardMaterial3D.new()
		_lect = {"node": n, "d": {"t": "beacon", "id": Terrace.ID, "p": pos, "boss": Geo.DAIS.boss, "b": Geo.DAIS.b, "r": Geo.DAIS.r}, "l": _label(n, "?", 4.4, 110, Color("ffce8a")), "beam": b, "bm": bm, "book": bk}
	var up: bool = on and not (Game.boss and Game.boss.type == Geo.DAIS.boss); _lect.node.visible = up; _lit = ""; _scan = 0.0
	if up: nodes[Terrace.ID] = _lect
	else: nodes.erase(Terrace.ID); if near.get("id") == Terrace.ID: near = {}

func _drinks(at: Vector3, yaw: float) -> Array:
	## The drink machine beside every shop: a window for each drink, and it never runs out. The front is +z, like that of the shop.
	var m := Mk.new(); var o := Transform3D(Basis(Vector3.UP, yaw), at); var out := []
	m.box(Vector3(0, 1.1, 0), Vector3(4.3, 3.0, 1.0), Color("e23b57")); m.box(Vector3(0, 2.72, 0), Vector3(4.5, 0.28, 1.2), Color("ffd23f")); m.box(Vector3(0, 0.36, 0.5), Vector3(4.0, 0.36, 0.06), Color("22162e")); m.box(Vector3(0, 2.46, 0.5), Vector3(4.0, 0.08, 0.06), GL)
	for k in Game.DRINK_KEYS.size(): var x := (k - 1.5) * 1.02; m.box(Vector3(x, 1.52, 0.5), Vector3(0.92, 1.66, 0.04), Color("2b2350")); m.box(Vector3(x, 0.78, 0.53), Vector3(0.8, 0.06, 0.06), Game.DRINKS[Game.DRINK_KEYS[k]][2])
	var n := _mesh(m, at, yaw, 260.0, Color("bff4ff")); _label(n, "DRINKS", 3.4, 90, Color("9ff4ff")); _solid(at, Vector3(4.3, 2.8, 1.0), yaw)
	for k in Game.DRINK_KEYS.size():
		var it: String = Game.DRINK_KEYS[k]; var x := (k - 1.5) * 1.02; var s := Sprite3D.new(); s.texture = Icons.tex(it); s.pixel_size = 0.0078; s.shaded = false; s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD; s.position = Vector3(x, 1.68, 0.58); s.visibility_range_end = 70; n.add_child(s)
		var l := _label(n, "", 1.02, 44, Color("ffe07a")); l.billboard = BaseMaterial3D.BILLBOARD_DISABLED; l.position = Vector3(x, 1.02, 0.56); l.visibility_range_end = 30.0
		out.append({"it": it, "p": o * Vector3(x, 0.1, 0.6), "s": s, "l": l, "price": 0})
	return out

var _lit := ""
func _beacons() -> void:
	## Red burns, gold is done, grey and faint is still asleep.
	var sig := str([Game.bosses_down.keys(), Floors.endless(), Game.practice])
	if sig == _lit: return
	_lit = sig
	for id in stock: _show(id)
	for id in nodes:
		var n: Dictionary = nodes[id]
		if n.d.t != "beacon": continue
		var dn: bool = Game.bosses_down.has(n.d.boss); var lock := Game.boss_locked(n.d.boss)
		n.bm.albedo_color = Color(1, 0.8, 0.25, 0.10) if dn else (Color(0.55, 0.55, 0.7, 0.035) if lock else Color(1, 0.2, 0.3, 0.13)); n.node.material_override.set_shader_parameter("glow_col", Color("ffd23f") if dn else (Color("5a5870") if lock else Color("ff3048")))
		if id == Terrace.ID: n.l.text = Loc.t("LIFT") if dn else "?"      # once she is beaten, see Game.lift_open
		n.l.modulate = Color("ffd23f") if dn else (Color("a9a6bb") if lock else Color("ff8a9a"))

const NOTE := ["gacha", "arcade", "chest"]
func refresh() -> void:
	for id in nodes:
		if nodes[id].d.t == "chest": _show_open(id, is_open(id))

func loose() -> int:
	var n := 0
	for k in pend: n += pend[k]
	return n

func halt() -> void:
	## Play stops here: money under way comes back, a running arcade wave is off.
	refund_all(); near = {}; hold = 0.0
	arcs.clear(); relight()

func _stock_seed(sd: int) -> int:      # everybody has shelves of their own
	return hash([sd, Game.luck, Net.my_id]) if Net.online else sd

func reset() -> void:
	halt(); opened.clear(); mine.clear(); wins.clear(); refresh(); toys.reset()
	for id in stock: _shelve(id, _stock_seed(randi()), FIRST, 0)

const WINS := 2                # of these make the monsters of an arcade one level stronger, or people would play the same one for hours
func harder(id: int) -> int: return int(wins.get(id, 0)) / WINS
func apply_wins(d) -> void:
	wins = {}
	if d is Dictionary: for id in d: if nodes.has(id) and nodes[id].d.t == "arcade" and d[id] is int: wins[id] = maxi(d[id], 0)

func open_left() -> Dictionary:
	var d := {}
	for id in opened: d[id] = RESPAWN - (World.I.gt - opened[id])
	return d

func apply_open(d: Dictionary) -> void:
	opened = {}
	for id in d: opened[id] = World.I.gt - (RESPAWN - d[id])
	refresh()

static func kind(d: Dictionary) -> int: return mini(d.k, CHEST.size() - 1)      # maps still say where the briefcases were. There are safes now
func is_open(id: int) -> bool: return opened.has(id) or mine.has(id) or arcs.has(id)
func mine_sync() -> Dictionary:
	var d := {}
	for id in mine: d[id] = World.I.gt - mine[id]
	return d
func apply_mine(d) -> void:
	mine = {}
	if d is Dictionary: for id in d: if nodes.has(id): mine[id] = World.I.gt - maxf(float(d[id]), 0.0)
	refresh()

func guards(camp: int) -> bool: return nodes.keys().any(func(k): return nodes[k].d.t == "chest" and camp_of(k) == camp)      # is there a chest in this camp?
var _flames: ArrayMesh

func _fire_mesh() -> ArrayMesh:
	# Each tongue has its own phase (red) and height (green). Blue marks the rising embers.
	var m := Mk.new()
	for i in 6:
		var a := i * TAU / 5
		var h := 1.38 if i == 0 else 0.74 + 0.17 * sin(i * 4.0)
		var r := 0.39 if i == 0 else 0.19
		var col := Color(i / 6.0, h / 1.5, 0)
		var offset := Vector3.ZERO if i == 0 else Vector3(cos(a), 0, sin(a)) * 0.34
		m.at(offset + Vector3.UP * 0.29)
		m.cyl(Vector3.UP * h * 0.12, r * 0.64, r, h * 0.24, col, 7, false)
		m.cyl(Vector3.UP * h * 0.41, r, r * 0.54, h * 0.34, col, 7, false)
		m.cyl(Vector3.UP * h * 0.79, r * 0.54, 0.0, h * 0.42, col, 7, false)
	m.at()
	for i in 9: m.box(Vector3.ZERO, Vector3(0.036, 0.075, 0.036), Color(i / 9.0, 0, 1))
	var mesh := m.mesh()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/campfire.gdshader")
	mesh.surface_set_material(0, mat)
	mesh.custom_aabb = AABB(Vector3(-0.9, 0, -0.9), Vector3(1.8, 2.6, 1.8))
	return mesh

func _fire(c: Dictionary) -> void:
	## What marks a camp that was added after the map was made: a fire, something to sit on, and a flag you can see from afar.
	var m := Mk.new(); var a0 := fmod(c.id * 2.399, TAU)
	for k in 7: var a := k * TAU / 7; m.ball(Vector3(cos(a) * 0.95, 0.12, sin(a) * 0.95), Vector3(0.24, 0.2, 0.22), Color("7d8496"), 6, 4)
	m.cyl(Vector3(0, 0.35, 0), 0.6, 0.12, 0.6, Color("6b4a33"), 6)
	for k in 3: var a := k * TAU / 3 + 0.5; m.at(Vector3(cos(a) * 3.0, 0.25, sin(a) * 3.0), Vector3(0, PI * 0.5 - a, 0)); m.box(Vector3.ZERO, Vector3(1.7, 0.5, 0.55), Color("8a6242"))
	m.at(Vector3.ZERO, Vector3.ZERO); m.cyl(Vector3(4.4, 2.2, 0), 0.09, 0.07, 4.4, Color("4a4f60"), 6); m.box(Vector3(5.2, 3.8, 0), Vector3(1.5, 0.95, 0.06), Color("ff7a3d"))
	var camp := _mesh(m, c.p, a0, 240.0)
	if not _flames: _flames = _fire_mesh()
	var fire := MeshInstance3D.new()
	fire.mesh = _flames
	fire.visibility_range_end = camp.visibility_range_end
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	camp.add_child(fire)
	# A small pool of light on the stones and nearby grass, only at close range.
	var light := OmniLight3D.new()
	light.position.y = 1.06
	light.light_color = Color("ff6729")
	light.light_energy = 2.4
	light.light_specular = 0.0
	light.omni_range = 4.2
	light.distance_fade_enabled = true
	light.distance_fade_begin = 20.0
	light.distance_fade_length = 10.0
	camp.add_child(light)

func camp_of(id: int) -> int:
	## The monster camp a chest belongs to, or -1.
	if not _camp_of.has(id):
		_camp_of[id] = -1
		for c in Enemies.I.camps: if c.p.distance_to(nodes[id].d.p) < 26.0: _camp_of[id] = c.id
	return _camp_of[id]

func _show_open(id: int, o: bool) -> void:
	var n: MeshInstance3D = nodes[id].node
	n.material_override.set_shader_parameter("tint", Color(0.35, 0.35, 0.38) if o else Color.WHITE); n.material_override.set_shader_parameter("glow_col", Color("20222c") if o else Color("ffe07a"))
	n.scale = Vector3(1, 0.7, 1) if o else Vector3.ONE

const FIRST := -1.0      # the luck of goods nobody has paid for yet: whoever has a Loyalty Card gets them exchanged for free, once, see _card
func _shelve(id: int, sd: int, luck: float, sold: int) -> void:
	## The same seed puts the same goods at the same prices on everyone's shelves. Sold is one bit for each place.
	var s: Dictionary = stock[id]; var r := RandomNumberGenerator.new(); r.seed = sd; s.seed = sd; s.luck = luck; s.sold = sold
	var l := Loot.shelf(r, Floors.pay(s.d.b), maxf(luck, 0.0), s.d.b)
	for k in Loot.SHELF:
		var e: Dictionary = s.list[k]; var it = l[k]; e.it = it
		if it is Dictionary: e.price = int(Game.pot_price(it.pot) * r.randf_range(0.85, 1.2)); e.s.texture = Icons.tex(Icons.pot(it.pot) + ":world")
		elif it.begins_with("m:"): e.price = int(Game.price(it.substr(2)) * r.randf_range(0.85, 1.25)); e.s.texture = Icons.tex(it.substr(2))
		else: e.price = heart_price(it); e.s.texture = Icons.tex(it)
		if not Game.HEARTS.has(it): e.price = Asc.cost(e.price)
	_show(id)

func _show(id: int) -> void:
	## What is on the shelves, and as long as the shop is shut only its outline.
	var s: Dictionary = stock[id]; var n := shut(id); s.lock.text = "" if n == 0 else shut_text(n)
	for k in Loot.SHELF:
		var e: Dictionary = s.list[k]; if s.sold >> k & 1: _sell(e); continue
		var c := Drops.rarity(e.it); e.s.visible = true; e.s.modulate = Color("1d1830") if n else Color.WHITE; e.l.text = "" if n else Kit.num(e.price); e.name.text = "" if n else it_name(e.it); e.name.modulate = c.lightened(0.15); e.glow.set_shader_parameter("glow_col", Color("3a4152") if n else c)

func shut(id: int) -> int:
	## How many bosses still have to fall before this shop opens, 0 when it is open. Every one that falls opens the shop of the next level, whichever it was.
	return 0 if Game.practice or Floors.endless() else maxi(Geo.LEVEL[stock[id].d.b] - Game.tier(), 0)
static func shut_text(n: int) -> String: return Loc.t("Opens after one more boss") if n == 1 else Loc.f("Opens after {0} more bosses", [n])
func opening(lv: int) -> void:
	## The boss that just fell opens the shop of this level.
	for id in stock: if Geo.LEVEL[stock[id].d.b] == lv: var d: Dictionary = stock[id].d; Game.later(6.5, func(): Game.toast(Loc.f("Now open: {0}", [Loc.t(d.n)]), Color("ff8ac0"), "coin", Loc.f("The shop in {0} sells to you now.", [Loc.t(Geo.BIOME_NAME[d.b])])))

func _sell(e: Dictionary) -> void: e.s.visible = false; e.l.text = Loc.t("SOLD"); e.name.text = ""; e.glow.set_shader_parameter("glow_col", Color("3a4152"))

func shop_sync() -> Dictionary:
	var o := {}
	for id in stock: o[id] = [stock[id].seed, stock[id].luck, stock[id].sold]
	return o

func apply_shops(d: Dictionary) -> void:
	for id in d: if stock.has(id): _shelve(id, d[id][0], d[id][1], d[id][2])

func refund_all() -> void:
	if not pend.is_empty(): Game.gold += loose(); pend.clear(); Game.changed.emit()

func _buy(id: int, k: int) -> void:
	var s: Dictionary = stock[id]; var e: Dictionary = s.list[k]
	if shut(id) or s.sold >> k & 1 or not Game.spend(e.price,2): return
	s.sold |= 1 << k; _sell(e); Fx.shell(e.p + Vector3.UP * 1.6, 1.4, Color("ffe07a"), 0.3)
	Game.give(e.it); Game.did("loot"); Sfx.play("buy", -2.0)

func _card() -> void:
	## Shops are stocked before anybody has a Loyalty Card. So the first goods are exchanged for its owner, unless they have bought some of them.
	if Game.practice or Game.stat("luck") <= 0.0: return
	for id in stock:
		if stock[id].luck < 0.0 and stock[id].sold == 0: _shelve(id, _stock_seed(randi()), Game.stat("luck"), 0)

func _restock(id: int, sd: int, luck: float) -> void:
	_shelve(id, _stock_seed(sd), luck, 0); Sfx.at("buy", stock[id].rp, -2.0)
	for e in stock[id].list: Fx.shell(e.p + Vector3.UP * 1.6, 1.2, Color("39d98a"), 0.3)

func _restock_cost(id: int) -> int: return Asc.cost(40 + 10 * Floors.pay(stock[id].d.b))
static func heart_price(it := "heart2") -> int: return Asc.cost(int((Loot.HEART + 60.0 * maxf(Game.hearts - Game.gifts, 0.0)) * Game.HEART_HP[it] / 25.0))      # by the HP it gives, and every heart you own makes the next one dearer, except for those of the bosses
static func drink_base() -> int: return int(Loot.DRINK * Floors.more(Floors.n))      # what selling one goes by. Like that of modules it leaves out Inflation, which only makes buying dearer
static func drink_price() -> int: return Asc.cost(drink_base())      # grows with the waves like everything else, or healing would soon be free there
static func info(it: String) -> Array: return Game.HEARTS[it] if Game.HEARTS.has(it) else Game.DRINKS[it]

func it_name(it) -> String:
	if it is Dictionary: return Loc.pot(it.pot.name)
	return Loc.t(Mods.get_mod(it.substr(2)).name if it.begins_with("m:") else info(it)[0])

# ------------------------------------------------------------------ interaction
var _close: Array = []; var _scan := 0.0; var _scan_n := -1; var _scan_at := Vector3.INF      # ids of what is around you
func _process(dt: float) -> void:
	clock += dt; _beacons(); _pillars(dt)
	if Net.is_host and Game.playing: _run_arcades(dt)
	var pl := Game.player
	if pl == null or not Game.playing: return
	var c := pl.global_position; var eye := pl.cam.global_position
	for l in big:      # a big name right in your face only hides the view
		var a := smoothstep(6.0, 13.0, l.global_position.distance_to(eye))
		if l.modulate.a != a: l.modulate.a = a; l.outline_modulate.a = a
	for a in anims: if a.position.distance_to(c) < 60: a.animate(dt, 0.0); a.rotation.y = lerp_angle(a.rotation.y, atan2(a.position.x - c.x, a.position.z - c.z), dt * 3.0)
	for p in pads:
		p.cd -= dt
		if p.cd <= 0.0 and not pl.down and Vector2(p.p.x - c.x, p.p.z - c.z).length() < 1.6 and absf(c.y - p.p.y) < 1.2:
			p.cd = 0.8; pl.launch(p.v); Sfx.play("pad", -2.0); Fx.shell(p.p + Vector3.UP, 4.0, Color("4dffd2"), 0.4, true); Fx.sparks(p.p + Vector3.UP * 0.5, Color("4dffd2"), 18, 14.0, 0.5, 0.15, Vector3.UP * 2)
	near = {}; var bd := 3.6; _scan -= dt
	if _scan <= 0.0 or _scan_n != nodes.size() or c.distance_to(_scan_at) > 15.0:      # what is further away than this cannot matter before the next look around
		_scan = 1.0; _scan_n = nodes.size(); _scan_at = c; _close = nodes.keys().filter(func(id): return nodes[id].d.p.distance_to(c) < 50.0)
	for id in _close:
		var d: Dictionary = nodes[id].d; var dist: float = d.p.distance_to(c)
		if d.t == "station" and dist < 9.0 and not Game.stations.has(d.n) and not Floors.endless():
			Game.stations[d.n] = true; Game.toast(Loc.f("Metro unlocked: {0}", [place(d.n)]), Color("5cf2ff")); Sfx.play("pickup_rare", -4.0)
		if dist < 28.0 and d.t in NOTE and not Game.found.has(str(id)): Game.find(str(id))
		var reach := 4.6 if d.t in ["station", "beacon"] else 3.4
		if dist > reach or dist > bd + (1.0 if reach > 4 else 0.0): continue
		var pr := _prompt(id, d)
		if pr != "":
			bd = dist; near = {"id": id, "d": d, "text": pr}
			if d.t == "chest" and _cost(d) > 0: near["cost"] = _cost(d); near["sub"] = Loc.t("You pay for yourself only, and what is in it is only for you.") if Net.online else ""
			elif d.t == "gacha": near["cost"] = _gacha_cost(d.p)
			elif d.t == "beacon" and _opens(d.boss): near["sub"] = Boss.advice(d.boss)
	if fmod(clock, 1.0) < dt:
		_card()
		for q in Enemies.I.camps: if q.p.distance_to(c) < 45.0 and not Game.found.has(str(q.id)): Game.find(str(q.id))
	for id in stock:
		var s: Dictionary = stock[id]
		if s.d.p.distance_to(c) > 16.0: continue
		var n := shut(id)
		if n:
			for q in s.list.map(func(e): return e.p) + [s.rp]: if q.distance_to(c) < minf(bd, 2.5): bd = q.distance_to(c); near = {"shut": id, "text": shut_text(n)}
		else: for k in Loot.SHELF:
			var e: Dictionary = s.list[k]
			if e.s.visible and Game.HEARTS.has(e.it) and e.price != heart_price(e.it): e.price = heart_price(e.it); e.l.text = Kit.num(e.price)
			if e.s.visible and e.p.distance_to(c) < minf(bd, 2.5): bd = e.p.distance_to(c); near = {"buy": e, "shop": id, "k": k, "text": Loc.f("Buy {0}", [it_name(e.it)]), "cost": e.price, "it": e.it}      # ui/shop_ui.gd shows the rest
		for e in s.cans:
			if e.price != drink_price(): e.price = drink_price(); e.l.text = Kit.num(e.price)
			if e.p.distance_to(c) < minf(bd, 2.2): bd = e.p.distance_to(c); near = {"buy": e, "text": Loc.f("Buy {0}", [it_name(e.it)]), "cost": e.price, "it": e.it}      # no shop: nobody can take it away from you, so the host is not asked
		if n == 0 and s.rp.distance_to(c) < minf(bd, 2.4): bd = s.rp.distance_to(c); near = {"restock": id, "text": Loc.t("Restock the shelves"), "cost": _restock_cost(id), "sub": Loc.t("Only your shelves will change.") if Net.online else ""}
		for e in s.cans: e.s.scale = Vector3.ONE * lerpf(e.s.scale.x, 1.3 if is_same(near.get("buy"), e) else 1.0, minf(dt * 14.0, 1.0))      # the one you would get
	near = Story.offer(pl, bd, toys.offer(pl, bd, near))
	var pal := Rescue.target(pl)      # the nearest one, the same that everybody sees you dance for
	if pal and pal.global_position.distance_to(c) < Team.aid_r(pl): near = {"rev": pal.pid, "text": Loc.f("Hold to pick up {0}", [pal.pname])}
	if near.has("rev") and not Game.typing and pl._key("use") and not pl.down:
		hold += dt
		if hold > Team.aid_t(pl): hold = 0.0; Net.send_to(near.rev, "revive", []); pal.raise(); Awards.note("aid"); near = {}
	else: hold = 0.0
	pl.help_t = hold
	if fmod(clock, 5.0) < dt: for id in mine.keys(): if World.I.gt - mine[id] > RESPAWN: mine.erase(id); _show_open(id, is_open(id))
	if Net.is_host and fmod(clock, 5.0) < dt:
		for id in opened.keys(): if World.I.gt - opened[id] > RESPAWN: Net.cast_all("opened", [id, 0, [], 0, false])

func _opens(b: String) -> bool: return not Game.boss and not Game.boss_locked(b) and not Game.bosses_down.has(b) and not (b == Geo.DAIS.boss and Game.lift_open())      # can it be challenged right now?
func _prompt(id: int, d: Dictionary) -> String:
	if Floors.endless() and d.t in ["station", "beacon", "arcade"]: return ""      # you go where the wave goes
	match d.t:
		"chest": return "" if is_open(id) or Game._wait else (Loc.f("Open {0}", [Loc.t(CHEST[kind(d)][0])]) if _cost(d) > 0 else Loc.f("Open {0}: free, the camp is yours", [Loc.t(CHEST[kind(d)][0])]))      # until the host has spoken, we do not know which ones are ours
		"gacha": return Loc.t("Pull the gacha")
		"arcade": return "" if arcs.has(id) else Loc.t("Play for free: survive the wave, win the prize") + "   " + Loc.f("Level {0}", [Floors.wild(World.I.biome(d.p.x, d.p.z, d.p.y)) + harder(id) + 1])
		"station": return Loc.t("Ride the metro")
		"beacon":
			if d.boss == Geo.DAIS.boss and not Game.boss: return Loc.t("Take the lift to the next world") if Game.lift_open() else Loc.t("Open the book")
			if Game.boss: return Loc.f("{0} is being fought right now. One at a time.", [Game.boss.title()])
			if Game.boss_locked(d.boss): return Loc.f("THE ALGORITHM ignores you. Defeat other bosses first: {0} of {1}", [Game.tier(), Game.to_wake()])
			if Game.bosses_down.has(d.boss): return Loc.f("{0} is defeated and will not come back", [Loc.t(Geo.BOSS_NAME[d.boss])])
			return Loc.f("Challenge {0}", [Loc.t(Geo.BOSS_NAME[d.boss])])
	return ""

static func lvl(p: Vector3) -> int: return Floors.pay(World.I.biome(p.x, p.z, p.y))
func _cost(d: Dictionary) -> int: return 0 if Enemies.I.quiet(camp_of(d.id)) else Asc.cost(Loot.chest_cost(kind(d), lvl(d.p)))      # beat its guards and the chest is free
func _gacha_cost(p: Vector3) -> int: return Asc.cost(Loot.gacha_cost(lvl(p)))

func use() -> void:
	if near.has("rev"): return      # that is held, see _process
	if Story.skip() or toys.use(near) or Story.use(near): return
	if near.is_empty(): Waves.I.ready(); return
	if near.has("shut"): Sfx.play("deny", -4.0); return
	if near.has("buy"):
		if not Game.can_hold(near.buy.it): Game.bag_full(); return
		if not near.has("shop"):
			if Game.spend(near.buy.price,3): Game.give(near.it); Sfx.play("buy", -2.0); Fx.shell(near.buy.p + Vector3.UP * 1.6, 0.9, Game.DRINKS[near.it][2], 0.3)
			return
		_buy(near.shop, near.k); return
	if near.has("restock"):
		if Game.spend(_restock_cost(near.restock),4): _restock(near.restock, randi(), Game.stat("luck"))
		return
	if not near.has("id"): return
	var id: int = near.id; var d: Dictionary = near.d
	match d.t:
		"chest":
			if is_open(id) or Game._wait: return
			if _cost(d) == 0: Net.to_host("open", [id])      # everybody near it gets something
			elif Game.spend(_cost(d),5): _unpack(id, lvl(d.p)); Game.save()      # at once: whoever quits now has neither the coins back nor a box that is shut
		"gacha": if Game.spend(_gacha_cost(d.p),1): _gacha(d); Game.did("loot")
		"arcade": Net.to_host("arcade", [id])
		"station": Game.ui.open_map(true)
		"beacon":
			if d.boss == Geo.DAIS.boss and Game.lift_open() and not Game.boss: Game.ui.show_lift(); return
			if Game.boss or Game.boss_locked(d.boss) or Game.bosses_down.has(d.boss): Sfx.play("deny", -4.0); return
			Net.to_host("summon", [id])

func _gacha(d: Dictionary) -> void:
	var r := RandomNumberGenerator.new(); r.randomize(); var pos: Vector3 = d.p + Vector3.UP * 1.6
	Awards.note("gacha"); Sfx.play("gacha", 0.0); Fx.sparks(pos, Color("ff8ac0"), 20, 9.0)
	var key := "g%d" % r.randi(); pend[key] = _gacha_cost(d.p)
	Game.later(0.9, func(): pend.erase(key); _gacha_pay(Loot.gacha(r, lvl(d.p), Game.stat("luck"), World.I.biome(d.p.x, d.p.z, d.p.y)), pos))

func _gacha_pay(w: Dictionary, pos: Vector3) -> void:
	var rar := Drops.rank(w.items[0])
	if rar == 4: Game.toast(Loc.t("*** JACKPOT ***"), Color("fbbf24")); Sfx.play("victory", -2.0)
	elif rar == 3: Game.toast(Loc.t("SUPER RARE!"), Color("c084fc"))
	Fx.shell(pos, 3.0, Drops.rarity(w.items[0]), 0.4)
	var drop_id := Game.loot_id()
	if Net.lab.active and not w.items.is_empty(): Net.lab.roll(w.items[0],drop_id,_gacha_cost(pos),lvl(pos))
	Game.spawn_drop(pos, w.gold, w.items, drop_id, false, true)


func _on_open(from: int, a: Array) -> void:
	if not Net.is_host: return
	if opened.has(a[0]) or not nodes.has(a[0]) or nodes[a[0]].d.t != "chest" or _cost(nodes[a[0]].d) > 0: return
	Net.cast_all("opened", [a[0], from, Game.nearby(nodes[a[0]].d.p, from), 0, true])

func _unpack(id: int, level: float) -> void:
	## Your own share of a lootbox, whether you paid for it or a camp did. Once for each of them, until it is full again.
	var d: Dictionary = nodes[id].d; var r := RandomNumberGenerator.new(); r.randomize(); mine[id] = World.I.gt
	Game.spawn_drop(d.p + Vector3.UP, r.randi() % Loot.CHEST_COINS, Loot.chest(r, kind(d), level, Game.stat("luck")), Game.loot_id(), false, true, true)
	_pop(id); Game.did("loot")

func _pop(id: int) -> void:
	var p: Vector3 = nodes[id].d.p; _show_open(id, true)
	Fx.shell(p + Vector3.UP, 3.0, Color("ffe07a"), 0.35); Fx.sparks(p + Vector3.UP, Color("ffe07a"), 20, 10.0, 0.6, 0.15, Vector3.UP); Sfx.at("chest", p, 0.0)

func _on_opened(_f: int, a: Array) -> void:
	var id: int = a[0]
	if not a[4]:
		opened.erase(id)
		if nodes[id].d.t == "chest": _show_open(id, is_open(id))
		return
	opened[id] = World.I.gt
	var d: Dictionary = nodes[id].d
	if d.t != "chest": return
	if Net.my_id in a[2] and not mine.has(id): _unpack(id, Enemies.I.level_at(d.p))      # not twice, if you paid for it before the camp fell
	else: _pop(id)

func _on_arcade(_from: int, a: Array) -> void:
	## As often as you like: the machine is only taken while its wave is on. But it gets harder the more often it is beaten.
	if not Net.is_host or not nodes.has(a[0]) or arcs.has(a[0]): return
	var d: Dictionary = nodes[a[0]].d
	var n := _near(d.p); var lv := Enemies.I.level_at(d.p) + 0.5 + harder(a[0]); var tier := arcade_tier(lv, randf()); var at := PackedVector3Array(); at.resize(6 + n)
	for i in at.size(): var q := Enemies.I._spot(d.p, 7.0, 16.0); at[i] = q if q != Vector3.INF else d.p + Vector3(randf_range(-6, 6), 0.2, randf_range(-6, 6))
	arcs[a[0]] = {"left": 6 + n, "t": ALARM, "ids": [], "lv": lv, "fail": false, "tier": tier, "at": at}
	var k := Goals.pick(Enemies.I.rng) if Goals.due(Enemies.I.rng.randf() < ASKS) else ""; if k != "": arcs[a[0]]["goal"] = Goals.make(k, d.p, 6 + n, lv, Goals.HOLD_ARC)
	Net.cast_all("arcon", [a[0], tier, at, k])

# ------------------------------------------------------------------ the arcade is on
const ASKS := 0.6              # how often it wants something else than everybody dead, see Goals
const ALARM := 3.2             # seconds from pressing F to the first monster: enough to see what is going on, and to get your back to a wall
const HEADS := [0, 3, 2, 1]    # elites in its wave, by their tier. Nobody plays against a wave without one
const GLOW := [Color("5cf2ff"), Color("4ade80"), Color("38bdf8"), Color("c084fc")]      # the same colours as the names of those elites
static func arcade_tier(lv: float, roll: float) -> int:
	## Now and then it is a harder one, and more often far out. It pays more, too.
	var x := clampf(lv / 9.0, 0.0, 1.0); var top := lerpf(0.04, 0.18, x); return 3 if roll < top else (2 if roll < top + lerpf(0.16, 0.36, x) else 1)
var lit := {}                  # arcade id -> its pillar of light

func _on_arcon(_from: int, a: Array) -> void:
	## The machine wakes up. Everybody around has to notice that, also whoever did not press the button.
	if not nodes.has(a[0]): return
	var d: Dictionary = nodes[a[0]].d; var c: Color = GLOW[a[1]]; var top: Vector3 = d.p + Vector3.UP * 2.4; _light(a[0], a[1], ALARM)
	Fx.shell(top, 9.0, c, 0.6); Fx.shell(d.p + Vector3.UP * 0.3, 18.0, c, 1.0, true); Fx.sparks(top, c, 40, 16.0, 0.9, 0.2, Vector3.UP); Fx.light(top, c, 9.0, 26.0, 1.2); Sfx.at("signal", top, 1.0, 1.12); Sfx.at("chest", top, -2.0, 0.8)
	for q in a[2]: Combat.I._tele_visual(Combat.I._floor(q) + Vector3.UP * 0.1, 1.7, ALARM, c)
	var pl := Game.player; if pl == null or pl.global_position.distance_to(d.p) > 120.0: return
	var near_it := 1.0 - clampf(pl.global_position.distance_to(d.p) / 60.0, 0.0, 1.0); Fx.I.add_shake(0.5 * near_it); Sfx.play("roar", -9.0, 1.3)
	Game.toast(Loc.t("ARCADE: defeat the wave!") if a.size() < 4 or a[3] == "" else Loc.f("ARCADE: {0}", [Loc.t(Goals.TEXT[a[3]][0])]), c, "", Loc.f("Elites of tier {0} are coming out of it", [a[1]]) if a.size() < 4 or a[3] == "" else Loc.t(Goals.TEXT[a[3]][1]))

func _on_arcoff(_from: int, a: Array) -> void:
	if lit.has(a[0]) and a[1]: var p: Vector3 = nodes[a[0]].d.p + Vector3.UP * 2.4; Fx.shell(p, 7.0, Kit.SUN, 0.6); Fx.sparks(p, Kit.SUN, 40, 14.0, 0.9, 0.2, Vector3.UP); Sfx.at("chest", p, 0.0)
	if a[1]: wins[a[0]] = int(wins.get(a[0], 0)) + 1      # everybody counts, so that any of them can be the host later
	arcs.erase(a[0]); _dark(a[0])
func _light(id: int, tier: int, t := 0.0) -> void:
	_dark(id); var d: Dictionary = nodes[id].d; var c: Color = GLOW[tier]; var up := 160.0 if Geo.where(d.p) < 2 else 24.0
	var b := MeshInstance3D.new(); var q := CylinderMesh.new(); q.top_radius = 1.0; q.bottom_radius = 1.0; q.height = 1.0; q.radial_segments = 14; q.cap_top = false; q.cap_bottom = false; b.mesh = q
	var bm := StandardMaterial3D.new(); bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; bm.albedo_color = Color(c, 0.3); bm.disable_fog = true; bm.cull_mode = BaseMaterial3D.CULL_DISABLED; b.material_override = bm; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(b)
	lit[id] = {"b": b, "m": bm, "c": c, "t": t, "was": t, "up": up, "beat": ceili(t)}; nodes[id].node.material_override.set_shader_parameter("glow_col", c)
func _dark(id: int) -> void:
	if not lit.has(id): return
	lit[id].b.queue_free(); lit.erase(id); if nodes.has(id): nodes[id].node.material_override.set_shader_parameter("glow_col", Color("5cf2ff"))
func relight() -> void:
	## As the host says: also for somebody who came later, or who did not hear how it ended.
	for id in lit.keys(): if not arcs.has(id): _dark(id)
	for id in arcs: if not lit.has(id) and nodes.has(id): _light(id, arcs[id].get("tier", 1))
func _pillars(dt: float) -> void:
	for id in lit:
		var l: Dictionary = lit[id]; l.t = maxf(l.t - dt, 0.0); var p: Vector3 = nodes[id].d.p; var k: float = 1.0 - l.t / l.was if l.was > 0.0 else 1.0; var h: float = l.up * clampf(k * 5.0, 0.02, 1.0)
		var w: float = (0.55 + 0.12 * sin(clock * 5.0)) if l.t <= 0.0 else 1.3 + 0.7 * absf(sin(clock * 7.0)); l.b.scale = Vector3(w, h, w); l.b.position = p + Vector3.UP * h * 0.5; l.m.albedo_color = Color(l.c, 0.16 if l.t <= 0.0 else 0.3)
		if l.t > 0.0 and ceili(l.t) < l.beat: l.beat = ceili(l.t); Fx.shell(p + Vector3.UP * 0.3, 14.0, l.c, 0.7, true); Fx.word(p + Vector3.UP * 3.6, str(l.beat), l.c, true); Sfx.at("wind", p + Vector3.UP, 0.0, 1.5)
		if randf() < dt * 20.0: Fx.p(p + Vector3(randf_range(-0.6, 0.6), 2.2, randf_range(-0.6, 0.6)), Vector3(0, randf_range(3.0, 8.0), 0), l.c, 0.9, 0.18, 0.02)

func _near(p: Vector3) -> int: return Game.players().filter(func(q): return q.global_position.distance_to(p) < 120.0).size()

func wandered(eid: int) -> void:      # an arcade monster was left behind rather than beaten
	for id in arcs: if eid in arcs[id].ids: arcs[id].fail = true

func called(eid: int) -> bool: return arcs.values().any(func(w): return eid in w.ids)      # somebody started an arcade for it

func _run_arcades(dt: float) -> void:
	for id in arcs.keys():
		var w: Dictionary = arcs[id]; var d: Dictionary = nodes[id].d
		var g: Dictionary = w.get("goal", {}); w.t -= dt
		if not g.is_empty() and w.left < w.at.size():
			var how := Goals.I.run(g, dt); if w.fail: how = "lost"
			if how != "": _settle(id, how == "won"); continue
		if w.t > 0.0: continue
		if w.left > 0:
			w.t = 0.22
			var q: Vector3 = w.at[w.left - 1]      # where it said they would be
			var head: bool = w.at.size() - w.left < HEADS[w.tier]; var t := EnemyDB.pick(Enemies.I.rng, World.I.biome(q.x, q.z, q.y), head); var first: bool = g.get("k", "") == "hunt" and int(g.eid) <= 0
			if first: t = EnemyDB.runner(Enemies.I.rng, World.I.biome(q.x, q.z, q.y))
			t = Goals.fit(g, Enemies.I.rng, t, q, World.I.biome(q.x, q.z, q.y)); if EnemyDB.E[t].ai == "fly": q.y += 5
			w.ids.append(Enemies.I.spawn(t, q, w.lv, EnemyDB.elite(Enemies.I.rng, w.tier) if head else -1).eid); w.left -= 1
			if first: g.eid = w.ids[-1]
			continue
		w.t = 0.5
		w.ids = w.ids.filter(func(i): return Enemies.I.by_id.has(i))
		if g.get("k", "") == "hold":      # they keep coming until it is full, with empty pockets
			w.t = 1.6; if w.ids.size() < 4 + 2 * _near(d.p): var q := Enemies.I._spot(d.p, 14.0, 24.0); if q != Vector3.INF: var e := Enemies.I.spawn(EnemyDB.pick(Enemies.I.rng, World.I.biome(q.x, q.z, q.y)), q, w.lv); e.bare = true; w.ids.append(e.eid)
			continue
		if w.ids.is_empty(): _settle(id, not w.fail)

func _settle(id: int, won: bool) -> void:
	## The arcade is over. Whoever is left goes home when it was won, and stays when it was not, except for a runner.
	var w: Dictionary = arcs[id]; var d: Dictionary = nodes[id].d; var g: Dictionary = w.get("goal", {}); arcs.erase(id); Net.cast_all("arcoff", [id, won])
	for i in w.ids: if Enemies.I.by_id.has(i) and (won or i == g.get("eid", 0)): Enemies.I.despawn(Enemies.I.by_id[i])
	if not won:
		Net.cast_all("toastx", ["ARCADE: they broke the machine. Try again." if g.get("k", "") == "guard" and g.have <= 0.0 else "ARCADE: the wave got away. Try again."])
		return
	var rolls := {}
	for pid in Game.nearby(d.p): rolls[pid] = Loot.arcade(Enemies.I.rng, w.lv, w.tier, World.I.biome(d.p.x, d.p.z, d.p.y), not g.is_empty())
	Game.did("loot"); Net.cast_all("toastx", ["HIGH SCORE! Prize dispensed."]); Game.prizes(d.p + Vector3.UP * 2, rolls)

func _on_summon(_from: int, a: Array) -> void:
	if not Net.is_host or Enemies.I.boss: return
	if not nodes.has(a[0]): return
	var d: Dictionary = nodes[a[0]].d
	if Game.bosses_down.has(d.boss): return      # each one falls once in a world
	if d.boss == Geo.DAIS.boss: Enemies.I.spawn("boss:" + d.boss, Vector3(0, Terrace.Y + 0.05, -9.0), float(Geo.boss_level(d.boss))); return
	Enemies.I.spawn("boss:" + d.boss, d.p + Vector3(0, 0, 8 if d.boss != "gridlock" else 20), lvl(d.p))
