class_name Rig
extends Node3D
## Procedural low-poly characters. Each body plan is a handful of merged meshes on pivots,
## animated with sines instead of clips. Forward is -Z. Vertex alpha 0 = glowing panel.

var parts := {}
var plan := "biped"
var mat: ShaderMaterial
var t := 0.0
var k := 1.0                 # scale
var atk := 0.0               # attack pose, decays
var arm := {"l": 0.0, "r": 0.0}
var land := 0.0
var spin := 0.0
var flap := 9.0
var glow := Color("ff4060")
var swim := false            # set by the owner: afloat
var busy := false            # casting, so stay upright and aim instead of doing the crawl
var float_k := 0.0           # 0 on land .. 1 afloat
var crawl := 0.0             # 0 treading water .. 1 flat on the water
var stroke := 0.0

static func G() -> Color: return Color(1, 1, 1, 0)

func _p(n: String, m: Mk, pos := Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = m.mesh(); mi.material_override = mat; mi.position = pos
	(parent if parent else self).add_child(mi); parts[n] = mi
	return mi

func build(kind: String, c1: Color, c2: Color, c3: Color, g: Color, scl := 1.0) -> Rig:
	mat = ShaderMaterial.new(); mat.shader = load("res://shaders/actor.gdshader")
	mat.set_shader_parameter("glow_col", g); glow = g; k = scl
	scale = Vector3.ONE * scl
	match kind:
		"hero", "thug", "suit", "raider", "skier", "tourist", "hazmat": plan = "biped"; _human(kind, c1, c2, c3)
		"riot", "yeti", "treant": plan = "brute"; _brute(kind, c1, c2, c3)
		"rat", "wolf": plan = "quad"; _quad(kind, c1, c2)
		"scorp", "crab": plan = "spider"; _spider(kind, c1, c2)
		"drone", "wasp", "gull": plan = "flyer"; _flyer(kind, c1, c2)
		"wisp": plan = "wisp"; _wisp(c1)
		"slime": plan = "blob"; _blob(c1)
		"roomba": plan = "wheel"; _roomba(c1)
		"spore": plan = "plant"; _spore(c1, c2)
		"dummy": plan = "dummy"; _dummy()
	return self

func _human(kind: String, top: Color, bot: Color, skin: Color) -> void:
	var m := Mk.new()
	m.box(Vector3(0, 0.30, 0), Vector3(0.56, 0.62, 0.34), top, 0.86); m.box(Vector3(0, -0.02, 0), Vector3(0.48, 0.16, 0.31), bot)
	match kind:
		"hero":
			m.box(Vector3(0, 0.30, 0.25), Vector3(0.42, 0.5, 0.2), Color("2b2f42"), 0.9); m.box(Vector3(0, 0.38, 0.36), Vector3(0.24, 0.14, 0.04), G())       # backpack with a glowing badge
			m.box(Vector3(0, 0.60, 0.05), Vector3(0.46, 0.14, 0.42), top.darkened(0.18)); m.box(Vector3(0, 0.36, -0.175), Vector3(0.05, 0.34, 0.02), Color.WHITE)
			m.box(Vector3(0, 0.13, -0.17), Vector3(0.34, 0.16, 0.03), top.darkened(0.12))
		"suit": m.box(Vector3(0, 0.36, -0.165), Vector3(0.2, 0.42, 0.02), Color.WHITE); m.box(Vector3(0, 0.32, -0.18), Vector3(0.07, 0.4, 0.02), Color("d8344a"))
		"raider": m.box(Vector3(0.2, 0.58, 0), Vector3(0.3, 0.16, 0.44), Color("6b6f78")); m.box(Vector3(0, 0.3, 0.22), Vector3(0.12, 0.6, 0.12), Color("8a5a3c"))
		"hazmat": m.cyl(Vector3(-0.13, 0.32, 0.28), 0.11, 0.11, 0.55, Color("d8d23a"), 8); m.cyl(Vector3(0.13, 0.32, 0.28), 0.11, 0.11, 0.55, Color("d8d23a"), 8)
		"tourist": m.box(Vector3(0.1, 0.4, -0.17), Vector3(0.14, 0.12, 0.03), Color("ffe05c")); m.box(Vector3(-0.12, 0.2, -0.17), Vector3(0.14, 0.12, 0.03), Color("ff6fa8")); m.box(Vector3(0, 0.28, -0.24), Vector3(0.2, 0.14, 0.12), Color("22242c"))
		"thug": m.box(Vector3(0, 0.60, 0.08), Vector3(0.44, 0.16, 0.38), top.darkened(0.2))
	var body := _p("body", m, Vector3(0, 0.88, 0))
	var h := Mk.new()
	h.box(Vector3(0, 0.22, 0), Vector3(0.40, 0.42, 0.40), skin, 0.94)
	match kind:
		"hero":
			h.box(Vector3(0, 0.41, 0.03), Vector3(0.46, 0.16, 0.46), Color("2a2238"), 0.86); h.box(Vector3(0, 0.27, 0.19), Vector3(0.45, 0.3, 0.1), Color("2a2238"))
			for q in [[-0.14, 0.52, -0.1, 0.3], [0.05, 0.55, -0.04, -0.2], [0.15, 0.5, 0.1, -0.5], [-0.05, 0.53, 0.14, 0.5]]:
				h.at(Vector3(q[0], q[1], q[2]), Vector3(-0.5, 0, q[3])); h.cyl(Vector3.ZERO, 0.1, 0.0, 0.26, Color("2a2238"), 4)
			h.at(); h.box(Vector3(-0.1, 0.22, -0.205), Vector3(0.08, 0.11, 0.02), G()); h.box(Vector3(0.1, 0.22, -0.205), Vector3(0.08, 0.11, 0.02), G())
			for s in [-1, 1]: h.box(Vector3(s * 0.235, 0.22, 0.02), Vector3(0.08, 0.2, 0.2), Color("f2f4fa")); h.box(Vector3(s * 0.28, 0.22, 0.02), Vector3(0.02, 0.1, 0.1), G())
			h.box(Vector3(0, 0.49, 0.02), Vector3(0.5, 0.05, 0.1), Color("f2f4fa"))
		"suit": h.box(Vector3(0, 0.43, 0.03), Vector3(0.43, 0.1, 0.42), Color("3b2c22")); h.box(Vector3(0, 0.25, -0.205), Vector3(0.36, 0.09, 0.03), G())
		"hazmat": h.box(Vector3(0, 0.22, 0), Vector3(0.5, 0.5, 0.48), top, 0.85); h.box(Vector3(0, 0.24, -0.25), Vector3(0.34, 0.2, 0.03), G())
		"skier": h.box(Vector3(0, 0.36, 0), Vector3(0.44, 0.22, 0.44), Color("e8463a"), 0.8); h.ball(Vector3(0, 0.52, 0), Vector3.ONE * 0.1, Color.WHITE, 6, 4); h.box(Vector3(0, 0.22, -0.2), Vector3(0.38, 0.13, 0.06), G())
		"raider": h.cyl(Vector3(0, 0.44, 0), 0.38, 0.36, 0.05, Color("7a5230"), 10); h.cyl(Vector3(0, 0.55, 0), 0.22, 0.17, 0.2, Color("7a5230"), 8); h.box(Vector3(0, 0.1, -0.03), Vector3(0.43, 0.2, 0.42), Color("b8443a")); h.box(Vector3(0, 0.27, -0.205), Vector3(0.26, 0.05, 0.02), G())
		"tourist": h.cyl(Vector3(0, 0.42, 0), 0.36, 0.33, 0.05, Color("f0dca0"), 10); h.cyl(Vector3(0, 0.5, 0), 0.22, 0.2, 0.16, Color("f0dca0"), 8); h.box(Vector3(0, 0.24, -0.205), Vector3(0.34, 0.1, 0.03), G())
		"thug": h.box(Vector3(0, 0.3, 0.05), Vector3(0.47, 0.42, 0.42), top.darkened(0.1), 0.85); h.box(Vector3(-0.09, 0.22, -0.205), Vector3(0.1, 0.05, 0.02), G()); h.box(Vector3(0.09, 0.22, -0.205), Vector3(0.1, 0.05, 0.02), G())
	_p("head", h, Vector3(0, 0.64, 0), body)
	for s in [-1, 1]:
		var a := Mk.new(); var n := "l" if s < 0 else "r"
		a.box(Vector3(0, -0.17, 0), Vector3(0.17, 0.36, 0.18), top, 1.1)
		var up := _p("arm" + n, a, Vector3(s * 0.365, 0.54, 0), body)
		var f := Mk.new(); f.box(Vector3(0, -0.13, 0), Vector3(0.15, 0.26, 0.16), top.darkened(0.08) if kind != "tourist" else skin); f.box(Vector3(0, -0.32, 0), Vector3(0.15, 0.14, 0.17), G() if kind == "hero" else skin)
		if kind == "hero": f.box(Vector3(0, -0.24, 0), Vector3(0.18, 0.05, 0.2), Color("f2f4fa"))
		_p("fore" + n, f, Vector3(0, -0.34, 0), up)
		var l := Mk.new(); l.box(Vector3(0, -0.2, 0), Vector3(0.21, 0.42, 0.23), bot)
		var th := _p("leg" + n, l, Vector3(s * 0.135, 0.88, 0))
		var sh := Mk.new(); sh.box(Vector3(0, -0.18, 0), Vector3(0.18, 0.36, 0.2), bot.darkened(0.08)); sh.box(Vector3(0, -0.40, -0.05), Vector3(0.21, 0.13, 0.35), Color("f4f4f8") if kind == "hero" else bot.darkened(0.4))
		if kind == "hero": sh.box(Vector3(0, -0.455, -0.05), Vector3(0.22, 0.04, 0.37), G())
		_p("shin" + n, sh, Vector3(0, -0.41, 0), th)

func _brute(kind: String, c1: Color, c2: Color, c3: Color) -> void:
	var m := Mk.new(); var h := Mk.new()
	match kind:
		"riot":
			m.box(Vector3(0, 0.45, 0), Vector3(1.1, 0.9, 0.7), c1, 0.9); m.box(Vector3(0, 0.5, -0.37), Vector3(0.7, 0.3, 0.06), c2); m.box(Vector3(0, 0.5, -0.41), Vector3(0.5, 0.08, 0.02), G()); m.box(Vector3(0, 0.6, 0.42), Vector3(0.7, 0.6, 0.25), c1.darkened(0.3))
			h.box(Vector3(0, 0.16, 0), Vector3(0.5, 0.34, 0.5), c2); h.box(Vector3(0, 0.17, -0.26), Vector3(0.4, 0.1, 0.03), G()); h.cyl(Vector3(0.2, 0.45, 0.1), 0.02, 0.02, 0.4, c2, 4)
		"yeti":
			m.ball(Vector3(0, 0.5, 0), Vector3(0.75, 0.75, 0.58), c1, 8, 6, 0.07); m.box(Vector3(0, 0.35, -0.5), Vector3(0.12, 0.5, 0.06), Color("d8344a")); m.box(Vector3(0, 0.7, -0.45), Vector3(0.4, 0.1, 0.1), Color.WHITE)
			h.ball(Vector3(0, 0.12, -0.12), Vector3(0.36, 0.34, 0.32), c1, 7, 5, 0.06); h.box(Vector3(0, 0.1, -0.4), Vector3(0.36, 0.26, 0.1), c2); h.box(Vector3(-0.1, 0.17, -0.455), Vector3(0.08, 0.07, 0.02), G()); h.box(Vector3(0.1, 0.17, -0.455), Vector3(0.08, 0.07, 0.02), G())
			for s in [-1, 1]: h.at(Vector3(s * 0.3, 0.4, -0.1), Vector3(0, 0, -s * 0.7)); h.cyl(Vector3.ZERO, 0.08, 0.0, 0.35, Color("e8dcc0"), 5)
		"treant":
			m.cyl(Vector3(0, 0.45, 0), 0.6, 0.5, 1.3, c1, 8); m.box(Vector3(-0.2, 0.7, -0.52), Vector3(0.16, 0.14, 0.05), G()); m.box(Vector3(0.2, 0.7, -0.52), Vector3(0.16, 0.14, 0.05), G()); m.box(Vector3(0, 0.38, -0.54), Vector3(0.5, 0.14, 0.05), Color("20140c"))
			h.cyl(Vector3(0, 0.02, 0), 0.52, 0.48, 0.08, Color("d8b080"), 8); h.ball(Vector3(0.1, 0.35, 0.1), Vector3(0.7, 0.42, 0.6), c2, 7, 5, 0.1); h.cyl(Vector3(-0.3, 0.3, 0), 0.05, 0.03, 0.6, c1, 4)
	var body := _p("body", m, Vector3(0, 0.75, 0))
	_p("head", h, Vector3(0, 0.98 if kind != "treant" else 1.1, -0.05), body)
	for s in [-1, 1]:
		var n := "l" if s < 0 else "r"
		var a := Mk.new()
		match kind:
			"riot": a.box(Vector3(0, -0.05, 0), Vector3(0.36, 0.36, 0.42), c2); a.box(Vector3(0, -0.5, 0), Vector3(0.28, 0.6, 0.32), c1); a.cyl(Vector3(0, -0.9, 0), 0.16, 0.2, 0.3, Color("20222c"), 8); a.cyl(Vector3(0, -1.04, 0), 0.1, 0.12, 0.06, G(), 8)
			"yeti": a.ball(Vector3(0, -0.4, 0), Vector3(0.26, 0.6, 0.28), c1, 7, 5, 0.06); a.ball(Vector3(0, -0.95, -0.03), Vector3(0.25, 0.22, 0.25), c2, 6, 4)
			"treant": a.cyl(Vector3(0, -0.45, 0), 0.24, 0.16, 1.1, c1, 6); a.cyl(Vector3(0.1 * s, -1.1, 0), 0.02, 0.2, 0.4, c1, 5); a.ball(Vector3(0, 0.05, 0), Vector3.ONE * 0.3, c2, 6, 4, 0.1)
		_p("arm" + n, a, Vector3(s * (0.78 if kind != "treant" else 0.68), 0.75, 0), body)
		var l := Mk.new()
		if kind == "riot": l.box(Vector3(0, -0.3, 0), Vector3(0.34, 0.6, 0.4), c1.darkened(0.15)); l.box(Vector3(0, -0.66, -0.06), Vector3(0.42, 0.18, 0.6), c2)
		elif kind == "yeti": l.ball(Vector3(0, -0.32, 0), Vector3(0.28, 0.45, 0.3), c1, 6, 4, 0.05); l.box(Vector3(0, -0.68, -0.1), Vector3(0.34, 0.14, 0.5), c2)
		else: l.cyl(Vector3(0, -0.35, 0), 0.32, 0.24, 0.8, c1.darkened(0.1), 6)
		_p("leg" + n, l, Vector3(s * 0.32, 0.75, 0))

func _quad(kind: String, c1: Color, c2: Color) -> void:
	var m := Mk.new(); var h := Mk.new()
	var L := 1.15 if kind == "wolf" else 0.85
	m.box(Vector3(0, 0, 0), Vector3(0.42, 0.42, L), c1, 0.85); m.box(Vector3(0, 0.06, -L * 0.35), Vector3(0.5, 0.48, 0.4), c1.lightened(0.06), 0.85)
	if kind == "wolf": for q in 4: m.at(Vector3(0, 0.3, -0.35 + q * 0.24), Vector3(0.4, 0, 0)); m.cyl(Vector3.ZERO, 0.09, 0.0, 0.3, G(), 4)
	else: for q in 3: m.box(Vector3(0, 0.02, -0.15 + q * 0.22), Vector3(0.46, 0.44, 0.08), c2)
	h.box(Vector3(0, 0.05, -0.1), Vector3(0.36, 0.34, 0.36), c1, 0.9); h.box(Vector3(0, -0.02, -0.36), Vector3(0.2, 0.17, 0.26), c2)
	h.box(Vector3(-0.1, 0.12, -0.285), Vector3(0.08, 0.07, 0.02), G()); h.box(Vector3(0.1, 0.12, -0.285), Vector3(0.08, 0.07, 0.02), G())
	for s in [-1, 1]: h.at(Vector3(s * 0.13, 0.28, 0)); h.cyl(Vector3.ZERO, 0.08, 0.0, 0.22, c1.darkened(0.2), 4)
	var body := _p("body", m, Vector3(0, 0.62, 0))
	_p("head", h, Vector3(0, 0.18, -L * 0.5 - 0.08), body)
	var tl := Mk.new()
	for q in 4: tl.box(Vector3(0, 0, 0.1 + q * 0.17), Vector3(0.16, 0.16, 0.17), c1 if q % 2 else c2)
	_p("tail", tl, Vector3(0, 0.1, L * 0.5), body)
	for q in 4:
		var l := Mk.new(); l.box(Vector3(0, -0.24, 0), Vector3(0.14, 0.5, 0.16), c1.darkened(0.12), 1.2); l.box(Vector3(0, -0.52, -0.04), Vector3(0.16, 0.08, 0.22), c2)
		_p("leg%d" % q, l, Vector3(0.17 if q % 2 else -0.17, -0.06, -L * 0.36 if q < 2 else L * 0.36), body)

func _spider(kind: String, c1: Color, c2: Color) -> void:
	var m := Mk.new()
	if kind == "crab":
		m.ball(Vector3(0, 0.1, 0), Vector3(0.95, 0.5, 0.7), c1, 9, 6); m.box(Vector3(0, 0.0, -0.6), Vector3(0.7, 0.2, 0.2), c2)
		for s in [-0.22, 0.22]: m.cyl(Vector3(s, 0.68, -0.45), 0.05, 0.05, 0.4, c1, 5); m.ball(Vector3(s, 0.92, -0.45), Vector3.ONE * 0.12, G(), 6, 4)
	else:
		m.ball(Vector3(0, 0, 0), Vector3(0.6, 0.38, 0.85), c1, 8, 5); m.box(Vector3(0, 0.12, -0.72), Vector3(0.5, 0.26, 0.4), c2, 0.8)
		for s in [-0.13, 0.13]: m.box(Vector3(s, 0.2, -0.93), Vector3(0.1, 0.08, 0.03), G())
	var body := _p("body", m, Vector3(0, 0.75, 0))
	for q in 6:
		var s := 1 if q % 2 else -1
		var l := Mk.new(); l.at(Vector3.ZERO, Vector3(0, 0, -s * 1.15)); l.box(Vector3(0, 0.35, 0), Vector3(0.12, 0.7, 0.14), c1.darkened(0.1)); l.at(Vector3(s * 0.64, 0.28, 0), Vector3(0, 0, s * 0.35)); l.box(Vector3(0, -0.5, 0), Vector3(0.1, 1.05, 0.12), c2, 1.6)
		_p("leg%d" % q, l, Vector3(s * 0.5, 0, -0.35 + (q / 2) * 0.38), body)
	for s in [-1, 1]:
		var c := Mk.new(); c.box(Vector3(0, 0, -0.3), Vector3(0.16, 0.16, 0.6), c1); c.box(Vector3(s * 0.1, 0, -0.82), Vector3(0.18, 0.3, 0.56), c2, 0.8); c.box(Vector3(-s * 0.16, 0, -0.78), Vector3(0.1, 0.22, 0.44), c2.lightened(0.1), 0.8)
		_p("arm" + ("l" if s < 0 else "r"), c, Vector3(s * 0.7, 0.05, -0.4), body)
	if kind == "scorp":
		var tl := Mk.new(); var p := Vector3.ZERO
		for q in 6:
			tl.box(p, Vector3.ONE * (0.36 - q * 0.03), c1 if q % 2 else c2); p += Vector3(0, 0.3 if q < 4 else 0.08, 0.24 - q * 0.11)
		tl.at(p + Vector3(0, 0, -0.1), Vector3(-1.9, 0, 0)); tl.cyl(Vector3.ZERO, 0.14, 0.0, 0.5, G(), 5)
		_p("tail", tl, Vector3(0, 0.1, 0.75), body)

func _flyer(kind: String, c1: Color, c2: Color) -> void:
	var m := Mk.new()
	match kind:
		"drone":
			m.box(Vector3.ZERO, Vector3(0.7, 0.3, 0.8), c1, 0.8); m.box(Vector3(0, -0.28, 0), Vector3(0.5, 0.3, 0.5), Color("b98a55")); m.box(Vector3(0, -0.28, -0.26), Vector3(0.12, 0.3, 0.02), Color("e8d8a0")); m.box(Vector3(0, 0.02, -0.41), Vector3(0.4, 0.12, 0.03), G())
		"wasp":
			flap = 46.0
			m.ball(Vector3(0, 0, -0.1), Vector3(0.3, 0.3, 0.36), c2, 7, 5); m.ball(Vector3(0, -0.12, 0.5), Vector3(0.32, 0.3, 0.55), c1, 8, 6)
			for q in 3: m.cyl(Vector3(0, -0.12, 0), 0, 0, 0, c2); m.box(Vector3(0, -0.12, 0.3 + q * 0.22), Vector3(0.6 - q * 0.09, 0.56 - q * 0.09, 0.08), c2)
			m.ball(Vector3(0, 0.05, -0.5), Vector3(0.25, 0.25, 0.22), c1, 7, 5); m.ball(Vector3(-0.17, 0.1, -0.58), Vector3(0.1, 0.14, 0.1), G(), 6, 4); m.ball(Vector3(0.17, 0.1, -0.58), Vector3(0.1, 0.14, 0.1), G(), 6, 4)
			m.at(Vector3(0, -0.2, 1.15), Vector3(PI / 2, 0, 0)); m.cyl(Vector3.ZERO, 0.08, 0.0, 0.4, G(), 5)
		"gull":
			m.ball(Vector3(0, 0, 0), Vector3(0.28, 0.26, 0.55), c1, 7, 5); m.ball(Vector3(0, 0.2, -0.48), Vector3.ONE * 0.2, c1, 7, 5); m.at(Vector3(0, 0.17, -0.74), Vector3(-PI / 2, 0, 0)); m.cyl(Vector3.ZERO, 0.08, 0.0, 0.3, Color("ffa62f"), 5); m.at()
			for s in [-1, 1]: m.box(Vector3(s * 0.13, 0.26, -0.6), Vector3(0.05, 0.08, 0.08), G())
			m.box(Vector3(0, 0.33, -0.46), Vector3(0.3, 0.1, 0.26), Color("2b3a6a"))
	_p("body", m, Vector3(0, 0, 0))
	if kind == "drone":
		for q in 4:
			var r := Mk.new(); r.cyl(Vector3.ZERO, 0.05, 0.05, 0.1, c2, 5); r.box(Vector3(0, 0.05, 0), Vector3(0.75, 0.02, 0.09), c2)
			_p("rot%d" % q, r, Vector3(0.52 if q % 2 else -0.52, 0.2, -0.45 if q < 2 else 0.45), parts.body)
	else:
		for s in [-1, 1]:
			var w := Mk.new(); var wc := Color("dcefff") if kind == "wasp" else c1.darkened(0.06)
			w.box(Vector3(s * 0.5, 0, 0), Vector3(1.0, 0.04, 0.4 if kind == "wasp" else 0.5), wc, 0.95)
			if kind == "gull": w.box(Vector3(s * 0.95, 0, 0.05), Vector3(0.3, 0.05, 0.36), Color("3a4152"))
			_p("wing" + ("l" if s < 0 else "r"), w, Vector3(s * 0.2, 0.18, 0), parts.body)

func _wisp(c: Color) -> void:
	var m := Mk.new()
	m.cyl(Vector3(0, 0.35, 0), 0.34, 0.0, 0.7, G(), 5); m.cyl(Vector3(0, -0.3, 0), 0.0, 0.34, 0.6, G(), 5)
	_p("body", m, Vector3(0, 0, 0))
	for q in 4:
		var s := Mk.new(); s.cyl(Vector3(0, 0.18, 0), 0.12, 0.0, 0.36, c, 4); s.cyl(Vector3(0, -0.18, 0), 0.0, 0.12, 0.36, c, 4)
		_p("rot%d" % q, s, Vector3.ZERO, self)

func _blob(c: Color) -> void:
	var m := Mk.new(); m.ball(Vector3(0, 0.62, 0), Vector3(0.95, 0.72, 0.95), c, 11, 8, 0.02)
	for s in [-0.28, 0.28]: m.ball(Vector3(s, 0.85, -0.74), Vector3(0.13, 0.17, 0.1), G(), 6, 4)
	m.box(Vector3(0.3, 0.5, -0.86), Vector3(0.18, 0.18, 0.1), Color("d8d23a")); m.cyl(Vector3(-0.35, 1.25, 0.1), 0.05, 0.05, 0.5, Color("8a8f7a"), 5)
	_p("body", m)

func _roomba(c: Color) -> void:
	var m := Mk.new(); m.cyl(Vector3(0, 0.2, 0), 0.55, 0.6, 0.26, c, 14); m.cyl(Vector3(0, 0.35, 0), 0.6, 0.45, 0.06, c.darkened(0.3), 14); m.cyl(Vector3(0, 0.42, 0), 0.14, 0.12, 0.1, G(), 8)
	m.box(Vector3(0, 0.2, -0.58), Vector3(0.6, 0.1, 0.06), G())
	m.at(Vector3(0.1, 0.6, 0.2), Vector3(0.2, 0, 0.1)); m.box(Vector3.ZERO, Vector3(0.05, 0.4, 0.14), Color("dfe5f0")); m.box(Vector3(0, -0.2, 0), Vector3(0.09, 0.12, 0.2), Color("2a2a35"))      # knife taped on
	_p("body", m)

func _spore(c1: Color, c2: Color) -> void:
	var m := Mk.new(); m.cyl(Vector3(0, 0.6, 0), 0.42, 0.3, 1.2, c1, 8)
	for s in [-0.13, 0.13]: m.box(Vector3(s, 0.75, -0.34), Vector3(0.1, 0.13, 0.05), G())
	_p("body", m)
	var h := Mk.new(); h.cyl(Vector3(0, 0.25, 0), 1.0, 0.35, 0.6, c2, 10); h.cyl(Vector3(0, -0.08, 0), 0.7, 0.98, 0.08, G(), 10)
	for q in 5: h.ball(Vector3(cos(q * 1.25) * 0.6, 0.38, sin(q * 1.25) * 0.6), Vector3.ONE * 0.13, c1, 5, 3)
	_p("head", h, Vector3(0, 1.2, 0), parts.body)

func _dummy() -> void:
	var m := Mk.new(); m.cyl(Vector3(0, 0.4, 0), 0.07, 0.07, 0.9, Color("8a6a45"), 6); m.cyl(Vector3(0, 0.05, 0), 0.5, 0.4, 0.12, Color("6b5236"), 8)
	m.cyl(Vector3(0, 1.15, 0), 0.32, 0.36, 0.8, Color("e8d3a0"), 9); m.ball(Vector3(0, 1.8, 0), Vector3.ONE * 0.27, Color("e8d3a0"), 8, 6); m.box(Vector3(0, 1.3, 0), Vector3(1.5, 0.14, 0.14), Color("8a6a45"))
	m.cyl(Vector3(0, 1.15, -0.32), 0.24, 0.24, 0.04, Color("d8344a"), 10); m.at(Vector3(0, 1.15, -0.36), Vector3(PI / 2, 0, 0)); m.cyl(Vector3.ZERO, 0.22, 0.22, 0.04, Color("d8344a"), 10); m.cyl(Vector3.ZERO, 0.12, 0.12, 0.06, Color.WHITE, 10)
	_p("body", m)

func rot(n: String, r: Vector3) -> void:
	if parts.has(n): parts[n].rotation = r

func animate(dt: float, speed: float, grounded := true, vy := 0.0, aim := 0.0, side := 0.0) -> void:
	## speed is in m/s; side in -1..1 leans the body into strafes.
	t += dt
	atk = move_toward(atk, 0.0, dt * 3.5)
	arm.l = move_toward(arm.l, 0.0, dt * 2.2); arm.r = move_toward(arm.r, 0.0, dt * 2.2)
	land = move_toward(land, 0.0, dt * 5.0)
	var g := clampf(speed / 6.0, 0.0, 1.0)
	match plan:
		"biped":
			spin += dt * (4.0 + speed * 0.95)
			var s := sin(spin); var c := cos(spin)
			var run := clampf(speed / 13.0, 0.0, 1.0)
			var bob := absf(c) * 0.07 * g
			parts.body.position.y = 0.88 + bob - land * 0.22 + sin(t * 2.2) * 0.012
			parts.body.rotation = Vector3(-0.10 * g - 0.26 * run * run + land * 0.3, s * 0.10 * g, -side * 0.12)
			parts.head.rotation = Vector3(aim * 0.55 + 0.10 * g + 0.2 * run * run, -s * 0.08 * g, side * 0.06)
			if grounded:
				var amp := 0.35 * g + 0.65 * run
				for q in [["l", 1.0], ["r", -1.0]]:
					var ph: float = s * q[1]; var cc: float = c * q[1]
					rot("leg" + q[0], Vector3(ph * amp * 1.05 + land * 0.7, 0, 0)); rot("shin" + q[0], Vector3(-maxf(cc, 0.0) * amp * 1.7 - 0.08 * g - land * 1.3, 0, 0))
				parts.legl.position.y = 0.88 + bob * 0.6 - land * 0.22; parts.legr.position.y = parts.legl.position.y
			else:
				var u := clampf(vy * 0.05, -1, 1)
				rot("legl", Vector3(0.75 + u * 0.3, 0, 0)); rot("shinl", Vector3(-1.2 + u * 0.4, 0, 0)); rot("legr", Vector3(-0.25 - u * 0.25, 0, 0)); rot("shinr", Vector3(-0.55, 0, 0))
			for q in [["l", -1.0], ["r", 1.0]]:
				var n: String = q[0]; var sg: float = q[1]
				var w: float = smoothstep(0.0, 0.35, maxf(arm[n], atk))
				var idle := Vector3(s * sg * (0.5 * g + 0.6 * run), 0, sg * (0.10 + (0.0 if grounded else 0.9)))
				var kick: float = pow(maxf(maxf(arm[n], atk) - 0.75, 0.0) * 4.0, 2.0) * 0.35
				rot("arm" + n, idle.lerp(Vector3(PI * 0.5 + aim - parts.body.rotation.x + kick, 0, -sg * 0.06), w)); rot("fore" + n, Vector3(lerpf(0.35 + 0.9 * run, 0.06, w), 0, 0))
			float_k = move_toward(float_k, 1.0 if swim else 0.0, dt * 5.0)
			if float_k > 0.0: _afloat(dt, speed, aim, side)
			else: crawl = 0.0
		"brute":
			spin += dt * (2.0 + speed * 1.1); var s := sin(spin)
			parts.body.position.y = 0.75 + absf(cos(spin)) * 0.08 * g; parts.body.rotation = Vector3(-0.08 * g - atk * 0.25, s * 0.12 * g, s * 0.05 * g)
			rot("legl", Vector3(s * 0.75 * g, 0, 0)); rot("legr", Vector3(-s * 0.75 * g, 0, 0))
			rot("arml", Vector3(lerpf(-s * 0.6 * g, 2.0 + aim, smoothstep(0, 0.4, atk)), 0, -0.12)); rot("armr", Vector3(lerpf(s * 0.6 * g, 2.0 + aim, smoothstep(0, 0.4, atk)), 0, 0.12))
			rot("head", Vector3(aim * 0.4, sin(t * 0.9) * 0.15 * (1 - g), 0))
		"quad":
			spin += dt * (3.0 + speed * 1.25); var s := sin(spin); var c := cos(spin)
			parts.body.position.y = 0.62 + absf(s) * 0.12 * g - atk * 0.1; parts.body.rotation.x = c * 0.10 * g + (0.35 if not grounded else 0.0)
			for q in 4: rot("leg%d" % q, Vector3((s if q in [0, 3] else -s) * 0.95 * g if grounded else (1.0 if q < 2 else -1.0), 0, 0))
			rot("tail", Vector3(-0.5 + sin(t * 3) * 0.12, sin(t * 5.0) * 0.35, 0)); rot("head", Vector3(-0.2 * g + atk * 0.4, 0, 0))
		"spider":
			spin += dt * (3.0 + speed * 2.2)
			parts.body.position.y = 0.75 + sin(t * 2.0) * 0.04
			for q in 6:
				var ph := spin + (0.0 if q in [0, 3, 4] else PI)
				rot("leg%d" % q, Vector3(0, sin(ph) * 0.35 * g, maxf(cos(ph), 0.0) * 0.28 * g * (1 if q % 2 else -1)))
			rot("arml", Vector3(sin(t * 2.0) * 0.08 + atk * 0.9, 0.2 - atk * 0.3, 0)); rot("armr", Vector3(cos(t * 2.0) * 0.08 + atk * 0.9, -0.2 + atk * 0.3, 0)); rot("tail", Vector3(sin(t * 1.6) * 0.1 - atk * 0.7, sin(t) * 0.12, 0))
		"flyer":
			parts.body.rotation = Vector3(-0.05 * speed, 0, -side * 0.35)
			if parts.has("rot0"): for q in 4: parts["rot%d" % q].rotation.y += dt * 34.0
			else:
				var f := sin(t * flap) * 0.7
				rot("wingl", Vector3(0, 0, f)); rot("wingr", Vector3(0, 0, -f))
		"wisp":
			parts.body.rotation.y = t * 1.4; parts.body.position.y = sin(t * 2.0) * 0.12
			for q in 4:
				var a := t * (1.8 + atk * 6.0) + q * TAU / 4
				parts["rot%d" % q].position = Vector3(cos(a) * 0.8, sin(t * 2.0 + q) * 0.25, sin(a) * 0.8); parts["rot%d" % q].rotation.y = -a
		"blob":
			spin += dt * (3.0 + speed); var q := sin(spin * 1.4) * (0.06 + 0.12 * g) - atk * 0.2 + (0.18 if not grounded else 0.0)
			parts.body.scale = Vector3(1 - q * 0.6, 1 + q, 1 - q * 0.6)
		"wheel": parts.body.rotation = Vector3(-0.04 * speed * 0.3, 0, sin(t * 25.0) * 0.02 * g)
		"plant":
			var q := sin(t * 1.8) * 0.04 + atk * 0.25; parts.body.scale = Vector3(1 - q * 0.4, 1 + q, 1 - q * 0.4); rot("head", Vector3(0, t * 0.3, sin(t * 1.3) * 0.06))
		"dummy": parts.body.rotation.x = sin(t * 18.0) * atk * 0.35

func _afloat(dt: float, speed: float, aim: float, side: float) -> void:
	## Front crawl when moving, treading water when not. Blends over the walking pose already set.
	crawl = move_toward(crawl, 1.0 if swim and speed > 1.6 and not busy else 0.0, dt * 3.2)
	var f := smoothstep(0.0, 1.0, float_k); var c := smoothstep(0.0, 1.0, crawl) * f; var was := stroke
	stroke += dt * lerpf(2.6, 4.2 + speed * 0.42, c); var s := sin(stroke)
	# lie forward around the hips, just under the surface
	rotation.x = -1.36 * c; position = Basis(Vector3.UP, rotation.y) * Vector3(0, 0.80, 0.86) * c
	parts.body.position.y = lerpf(parts.body.position.y, 0.88, f)
	parts.body.rotation = parts.body.rotation.lerp(Vector3(lerpf(-0.10, 0.05, c), s * 0.34 * c, -side * 0.15 + sin(stroke * 0.5) * 0.05 * (1.0 - c)), f)
	# face the way ahead, and roll out for air every other stroke
	var air := pow(maxf(sin(stroke * 0.5), 0.0), 6.0)
	parts.head.rotation = parts.head.rotation.lerp(Vector3(lerpf(aim * 0.55 + 0.08, 0.95 - air * 0.35, c), -s * 0.3 * c + air * 0.85 * c, 0), f)
	for q in [["l", -1.0], ["r", 1.0]]:
		var n: String = q[0]; var sg: float = q[1]; var ph := stroke + (0.0 if sg > 0.0 else PI); var cast := smoothstep(0.0, 0.35, maxf(arm[n], atk))
		# crawl: reach ahead, pull down past the hip, swing back over the water with a bent elbow
		var turn := fposmod(ph, TAU); var over := maxf(sin(turn + PI), 0.0)
		var pull := Vector3(PI - turn, 0, sg * (0.10 + 0.45 * over)); var bend := 0.25 + 1.15 * over
		# treading: arms out to the sides, sculling
		var scull := Vector3(0.55 + sin(ph * 1.3) * 0.28, sg * 0.3 * cos(ph * 1.3), sg * (1.05 + 0.18 * sin(ph * 1.3)))
		var a: Node3D = parts["arm" + n]; var e: Node3D = parts["fore" + n]
		if cast < 0.5:
			var k := f * (1.0 - cast * 2.0)
			a.quaternion = a.quaternion.slerp(Quaternion.from_euler(scull).slerp(Quaternion.from_euler(pull), c), k)
			e.rotation = e.rotation.lerp(Vector3(lerpf(0.7, bend, c), 0, 0), k)
		# flutter kick, or a slow eggbeater
		var fl := sin(stroke * 3.0 + (0.0 if sg > 0.0 else PI))
		parts["leg" + n].rotation = parts["leg" + n].rotation.lerp(Vector3(lerpf(0.45 + 0.45 * sin(ph * 1.6), fl * 0.32, c), 0, sg * 0.22 * (1.0 - c)), f)
		parts["shin" + n].rotation = parts["shin" + n].rotation.lerp(Vector3(lerpf(-0.75 - 0.5 * cos(ph * 1.6), -0.22 - 0.2 * fl, c), 0, 0), f)
	parts.legl.position.y = 0.88; parts.legr.position.y = 0.88
	if not is_inside_tree() or not is_visible_in_tree(): return
	var at := global_position; at.y = 0.06
	if int(stroke / PI) != int(was / PI):        # a hand goes in
		if crawl > 0.5:
			var hand := at + global_basis.orthonormalized() * Vector3(0.35 if int(stroke / PI) % 2 else -0.35, 1.9, 0) * Vector3(1, 0, 1)
			Fx.shell(hand, 0.55, Color(0.85, 0.96, 1.0, 0.5), 0.4, true)
			for i in 4: Fx.p(hand, Vector3(randf_range(-1.2, 1.2), randf_range(1.4, 2.6), randf_range(-1.2, 1.2)), Color(0.85, 0.96, 1.0, 0.8), 0.4, 0.09, 0.02, 9.0)
		else: Fx.shell(at, 1.1, Color(0.85, 0.96, 1.0, 0.35), 0.8, true)
	if crawl > 0.5 and randf() < dt * 26.0:      # wake from the kick
		Fx.p(at - global_basis.orthonormalized() * Vector3(0, 0.5, 0) * Vector3(1, 0, 1) + Fx.rv() * Vector3(0.25, 0, 0.25), Vector3(0, randf_range(0.8, 1.8), 0), Color(0.9, 0.98, 1.0, 0.7), 0.35, 0.12, 0.03, 7.0)

func splash(k: float) -> void:
	var at := global_position; at.y = 0.08; Fx.shell(at, 1.0 + k * 2.4, Color(0.85, 0.96, 1.0, 0.7), 0.5, true)
	for i in int(8 + k * 18): Fx.p(at + Fx.rv() * Vector3(0.4, 0, 0.4), Vector3(randf_range(-3, 3), randf_range(3, 7), randf_range(-3, 3)) * (0.5 + k * 0.6), Color(0.85, 0.96, 1.0, 0.85), 0.6, 0.14, 0.03, 14.0)

func fx(flash: float, aura: Color, tint := Color.WHITE) -> void:
	mat.set_shader_parameter("flash", flash * 0.85); mat.set_shader_parameter("aura", aura); mat.set_shader_parameter("tint", tint)
