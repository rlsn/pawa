class_name Rig
extends Node3D
## Procedural low-poly characters. Each body plan is a handful of merged meshes on pivots,
## animated with sines instead of clips. Forward is -Z. Vertex alpha 0 = glowing panel.

var parts := {}
var plan := "biped"
var look: Array = []         # players only: what they wear, see Look
var loose: Array = []        # people of the story only: what swings, floats and flaps on them, see Guise
var lids := {}               # and when they blink
var gown := false            # and take small steps, because their skirt ends at the floor
var who := ""                # somebody of the story: their mouth moves when it is their line
var mat: ShaderMaterial
var t := 0.0
var k := 1.0                 # scale
var atk := 0.0               # attack pose, decays
var arm := {"l": 0.0, "r": 0.0}
var tool := {}               # hand -> [mesh, id, seconds until it is put away, swing 1..0, kind, side to swing from]
var hold := 0.0              # a swing has landed: everything stands still for so long
var land := 0.0
var spin := 0.0
var flap := 9.0
var glow := Color("ff4060")
var swim := false            # set by the owner: afloat
var busy := false            # casting, so stay upright and aim instead of doing the crawl
var helping := false          # set by the owner: getting a friend back up
var groove := 0.0            # 0 .. 1 while they dance for it
const DANCES := 4
var dance := 0                # which one, see _dance
var dance_t := 0.0
var act := -1                 # what they do for the fun of it, see Emote
var act_t := 0.0
var act_k := 0.0              # 0 .. 1 how much of it shows
var posed := 0                # the last one, while it fades
var calm := 0.0               # 1 standing still: the whole body joins in. On the run only the arms do
var helped := 0.0             # lying down: how far along somebody is with getting this one up
var worn := ""; var stage: Node3D; var hat: MeshInstance3D      # today's silly rule, see Daily
var rise := 0.0               # 1 .. 0 while getting to your feet
var seated := false           # set by Toys: on a bench
var perch := 0.0              # 0 .. 1 while they sit down
var nap := 0.0                # 0 awake .. 1 asleep on it
var float_k := 0.0           # 0 on land .. 1 afloat
var crawl := 0.0             # 0 treading water .. 1 flat on the water
var stroke := 0.0

static func G() -> Color: return Color(1, 1, 1, 0)

# A body is modelled once; everyone else who looks like it shares the meshes.
static var molds := {}             # look -> {plan, flap, notes, parts: [[name, mesh, position, parent name]]}
var mold: Array = []

func _p(n: String, m: Mk, pos := Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var mesh := m.mesh(); mold.append([n, mesh, pos, parts.find_key(parent)])
	return _part(n, mesh, pos, parent)

func _part(n: String, mesh: Mesh, pos: Vector3, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = mat; mi.position = pos
	(parent if parent else self).add_child(mi); parts[n] = mi
	return mi

func build(kind: String, c1: Color, c2: Color, c3: Color, g: Color, scl := 1.0) -> Rig:
	mat = ShaderMaterial.new(); mat.shader = load("res://shaders/actor.gdshader")
	mat.set_shader_parameter("glow_col", g); glow = g; k = scl
	scale = Vector3.ONE * scl
	var id := "%s %s %s %s" % [kind, c1.to_html(), c2.to_html(), c3.to_html()]
	if not kind in ["hero", "fake"] and molds.has(id):      # heroes also differ in what they wear
		var o: Dictionary = molds[id]; plan = o.plan; flap = o.flap
		for q in o.parts: _part(q[0], q[1], q[2], parts.get(q[3]))
		for n in o.notes: parts.body.set_meta(n, o.notes[n])
		return self
	match kind:
		"hero": plan = "biped"; Look.dress(self, c1, c2, c3)
		"fake": plan = "biped"; look = Look.fix(Game.look); Look.dress(self, Game.HERO_COLORS[Game.color], Look.col(look, Look.LEGS), Look.col(look, Look.SKIN)); mat.set_shader_parameter("glow_col", Look.col(look, Look.GLOW)); glow = Look.col(look, Look.GLOW)
		"thug", "suit", "raider", "skier", "tourist", "hazmat", "pirate", "skel", "zombie", "monk", "imp", "glitch": plan = "biped"; _human(kind, c1, c2, c3)
		"riot", "yeti", "treant", "rock", "statue", "geode": plan = "brute"; _brute(kind, c1, c2, c3)
		"rat", "wolf", "bear", "salam", "mole": plan = "quad"; _quad(kind, c1, c2)
		"scorp", "crab", "roach", "bug": plan = "spider"; _spider(kind, c1, c2)
		"drone", "wasp", "gull", "owl", "vulture", "bat", "koi", "cursor", "cam", "plane", "angel", "canary", "shark", "phish": plan = "flyer"; _flyer(kind, c1, c2)
		"wisp": plan = "wisp"; _wisp(c1)
		"slime": plan = "blob"; _blob(c1)
		"roomba": plan = "wheel"; _roomba(c1)
		"spore": plan = "plant"; _spore(c1, c2)
		"goose", "penguin", "gnome", "mimic", "clock": plan = "walker"; _walker(kind, c1, c2, c3)
		"jelly", "ghost", "lantern", "cumulus", "balloon", "gaslight", "squid": plan = "float"; _float(kind, c1, c2)
		"tumble", "cube": plan = "roll"; _roll(kind, c1, c2)
		"cactus", "snowman", "cat", "captcha", "urchin": plan = "plant"; _rooted(kind, c1, c2)
		"jacko": plan = "blob"; _jacko(c1)
		"dummy": plan = "dummy"; _dummy()
	if kind in ["hero", "fake"]: return self
	var notes := {}; if parts.has("body"): for n in parts.body.get_meta_list(): notes[n] = parts.body.get_meta(n)
	molds[id] = {"plan": plan, "flap": flap, "notes": notes, "parts": mold}
	return self

func _human(kind: String, top: Color, bot: Color, skin: Color) -> void:
	var m := Mk.new()
	m.box(Vector3(0, 0.30, 0), Vector3(0.56, 0.62, 0.34), top, 0.86); m.box(Vector3(0, -0.02, 0), Vector3(0.48, 0.16, 0.31), bot)
	match kind:
		"suit": m.box(Vector3(0, 0.36, -0.165), Vector3(0.2, 0.42, 0.02), Color.WHITE); m.box(Vector3(0, 0.32, -0.18), Vector3(0.07, 0.4, 0.02), Color("d8344a"))
		"raider": m.box(Vector3(0.2, 0.58, 0), Vector3(0.3, 0.16, 0.44), Color("6b6f78")); m.box(Vector3(0, 0.3, 0.22), Vector3(0.12, 0.6, 0.12), Color("8a5a3c"))
		"hazmat": m.cyl(Vector3(-0.13, 0.32, 0.28), 0.11, 0.11, 0.55, Color("d8d23a"), 8); m.cyl(Vector3(0.13, 0.32, 0.28), 0.11, 0.11, 0.55, Color("d8d23a"), 8)
		"tourist": m.box(Vector3(0.1, 0.4, -0.17), Vector3(0.14, 0.12, 0.03), Color("ffe05c")); m.box(Vector3(-0.12, 0.2, -0.17), Vector3(0.14, 0.12, 0.03), Color("ff6fa8")); m.box(Vector3(0, 0.28, -0.24), Vector3(0.2, 0.14, 0.12), Color("22242c"))
		"pirate": m.box(Vector3(0, 0.05, 0), Vector3(0.54, 0.12, 0.36), Color("d9a83a")); m.box(Vector3(0, 0.32, -0.175), Vector3(0.16, 0.5, 0.02), Color("f4f1ea")); m.box(Vector3(0.12, 0.2, 0.2), Vector3(0.4, 0.4, 0.06), Color("22242c")); m.box(Vector3(0.12, 0.28, 0.235), Vector3(0.22, 0.14, 0.02), Color("c9d1e0"))
		"skel":
			for q in 4: m.box(Vector3(0, 0.12 + q * 0.13, -0.15), Vector3(0.5 - 0.02 * q, 0.05, 0.12), Color("2a2438"))
			m.box(Vector3(0, 0.36, -0.18), Vector3(0.06, 0.34, 0.03), Color("d8344a"))
		"zombie": m.box(Vector3(0.1, 0.36, -0.165), Vector3(0.22, 0.4, 0.02), Color("d9dcc8")); m.box(Vector3(0.14, 0.26, -0.18), Vector3(0.07, 0.42, 0.02), Color("4a5aa8")); m.box(Vector3(-0.2, 0.1, -0.16), Vector3(0.14, 0.18, 0.03), skin)
		"monk": m.box(Vector3(0.05, 0.3, 0), Vector3(0.2, 0.7, 0.37), Color("b8433a")); for q in 7: m.ball(Vector3(cos(q * PI / 6) * 0.2, 0.5 - sin(q * PI / 6) * 0.24, -0.19), Vector3.ONE * 0.045, Color("5a3a2a"), 5, 3)
		"imp":
			m.box(Vector3(0, 0.26, -0.17), Vector3(0.3, 0.3, 0.03), top.lightened(0.15))
			for q in 4: m.box(Vector3(0, -0.02 + q * 0.06, 0.2 + q * 0.13), Vector3(0.08, 0.08, 0.15), top.darkened(0.15))
			m.at(Vector3(0, 0.24, 0.72), Vector3(1.0, 0, 0)); m.cyl(Vector3.ZERO, 0.13, 0.0, 0.24, G(), 4); m.at()
		"glitch": m.box(Vector3(0.12, 0.5, 0.02), Vector3(0.5, 0.12, 0.36), Color("ff3d9a")); m.box(Vector3(-0.14, 0.24, 0), Vector3(0.5, 0.1, 0.36), Color("3dd8f5")); m.box(Vector3(0.44, 0.1, 0.1), Vector3(0.14, 0.14, 0.14), G()); m.box(Vector3(-0.42, 0.62, -0.1), Vector3(0.1, 0.1, 0.1), G())
		"thug": m.box(Vector3(0, 0.60, 0.08), Vector3(0.44, 0.16, 0.38), top.darkened(0.2))
	var body := _p("body", m, Vector3(0, 0.88, 0))
	var h := Mk.new()
	h.box(Vector3(0, 0.22, 0), Vector3(0.40, 0.42, 0.40), skin, 0.94)
	match kind:
		"suit": h.box(Vector3(0, 0.43, 0.03), Vector3(0.43, 0.1, 0.42), Color("3b2c22")); h.box(Vector3(0, 0.25, -0.205), Vector3(0.36, 0.09, 0.03), G())
		"hazmat": h.box(Vector3(0, 0.22, 0), Vector3(0.5, 0.5, 0.48), top, 0.85); h.box(Vector3(0, 0.24, -0.25), Vector3(0.34, 0.2, 0.03), G())
		"skier": h.box(Vector3(0, 0.36, 0), Vector3(0.44, 0.22, 0.44), Color("e8463a"), 0.8); h.ball(Vector3(0, 0.52, 0), Vector3.ONE * 0.1, Color.WHITE, 6, 4); h.box(Vector3(0, 0.22, -0.2), Vector3(0.38, 0.13, 0.06), G())
		"raider": h.cyl(Vector3(0, 0.44, 0), 0.38, 0.36, 0.05, Color("7a5230"), 10); h.cyl(Vector3(0, 0.55, 0), 0.22, 0.17, 0.2, Color("7a5230"), 8); h.box(Vector3(0, 0.1, -0.03), Vector3(0.43, 0.2, 0.42), Color("b8443a")); h.box(Vector3(0, 0.27, -0.205), Vector3(0.26, 0.05, 0.02), G())
		"tourist": h.cyl(Vector3(0, 0.42, 0), 0.36, 0.33, 0.05, Color("f0dca0"), 10); h.cyl(Vector3(0, 0.5, 0), 0.22, 0.2, 0.16, Color("f0dca0"), 8); h.box(Vector3(0, 0.24, -0.205), Vector3(0.34, 0.1, 0.03), G())
		"pirate": h.box(Vector3(0, 0.38, 0.0), Vector3(0.45, 0.16, 0.45), Color("d8344a"), 0.85); h.box(Vector3(0.24, 0.34, 0.14), Vector3(0.12, 0.2, 0.1), Color("d8344a")); h.box(Vector3(-0.09, 0.25, -0.21), Vector3(0.14, 0.12, 0.03), Color("22242c")); h.box(Vector3(0.09, 0.25, -0.205), Vector3(0.09, 0.07, 0.02), G()); h.box(Vector3(0, 0.08, -0.19), Vector3(0.3, 0.14, 0.08), Color("3b2c22"))
		"skel": h.box(Vector3(0, 0.04, -0.04), Vector3(0.3, 0.1, 0.32), skin.darkened(0.1)); for s in [-0.1, 0.1]: h.box(Vector3(s, 0.24, -0.2), Vector3(0.13, 0.13, 0.03), Color("1a1626")); h.box(Vector3(s, 0.24, -0.215), Vector3(0.06, 0.06, 0.02), G())
		"zombie": h.box(Vector3(0.06, 0.43, 0.03), Vector3(0.34, 0.1, 0.38), Color("3a3a34")); h.box(Vector3(-0.1, 0.24, -0.205), Vector3(0.11, 0.1, 0.02), G()); h.box(Vector3(0.1, 0.22, -0.205), Vector3(0.07, 0.05, 0.02), G()); h.box(Vector3(0.02, 0.08, -0.2), Vector3(0.2, 0.08, 0.03), Color("3a2424"))
		"monk": for s in [-0.1, 0.1]: h.box(Vector3(s, 0.22, -0.205), Vector3(0.1, 0.025, 0.02), G()); h.ball(Vector3(0, 0.38, 0), Vector3(0.2, 0.1, 0.2), skin, 7, 4)
		"imp":
			for s in [-1, 1]: h.at(Vector3(s * 0.15, 0.5, 0), Vector3(-0.2, 0, -s * 0.35)); h.cyl(Vector3.ZERO, 0.08, 0.0, 0.32, Color("2b2426"), 5); h.at(); h.box(Vector3(s * 0.1, 0.25, -0.205), Vector3(0.12, 0.08, 0.02), G()); h.box(Vector3(s * 0.26, 0.22, 0.02), Vector3(0.14, 0.16, 0.05), skin, 0.4)
			h.box(Vector3(0, 0.09, -0.205), Vector3(0.24, 0.06, 0.02), G())
		"glitch": h.box(Vector3(0, 0.26, 0), Vector3(0.56, 0.46, 0.34), Color("1c2148")); h.box(Vector3(0, 0.27, -0.175), Vector3(0.48, 0.36, 0.02), Color("2a5cff")); h.box(Vector3(-0.1, 0.33, -0.19), Vector3(0.07, 0.07, 0.02), G()); h.box(Vector3(0.1, 0.33, -0.19), Vector3(0.07, 0.07, 0.02), G()); h.box(Vector3(0, 0.17, -0.19), Vector3(0.24, 0.04, 0.02), G()); h.box(Vector3(0.24, 0.46, 0), Vector3(0.2, 0.08, 0.3), Color("ff3d9a"))
		"thug": h.box(Vector3(0, 0.3, 0.05), Vector3(0.47, 0.42, 0.42), top.darkened(0.1), 0.85); h.box(Vector3(-0.09, 0.22, -0.205), Vector3(0.1, 0.05, 0.02), G()); h.box(Vector3(0.09, 0.22, -0.205), Vector3(0.1, 0.05, 0.02), G())
	_p("head", h, Vector3(0, 0.64, 0), body)
	for s in [-1, 1]:
		var a := Mk.new(); var n := "l" if s < 0 else "r"
		a.box(Vector3(0, -0.17, 0), Vector3(0.17, 0.36, 0.18), top, 1.1)
		var up := _p("arm" + n, a, Vector3(s * 0.365, 0.54, 0), body)
		var f := Mk.new(); f.box(Vector3(0, -0.13, 0), Vector3(0.15, 0.26, 0.16), top.darkened(0.08) if kind != "tourist" else skin); f.box(Vector3(0, -0.32, 0), Vector3(0.15, 0.14, 0.17), skin)
		_p("fore" + n, f, Vector3(0, -0.34, 0), up)
		var l := Mk.new(); l.box(Vector3(0, -0.2, 0), Vector3(0.21, 0.42, 0.23), bot)
		var th := _p("leg" + n, l, Vector3(s * 0.135, 0.88, 0))
		var sh := Mk.new(); sh.box(Vector3(0, -0.18, 0), Vector3(0.18, 0.36, 0.2), bot.darkened(0.08)); sh.box(Vector3(0, -0.40, -0.05), Vector3(0.21, 0.13, 0.35), bot.darkened(0.4))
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
		"rock":
			m.ball(Vector3(0, 0.5, 0), Vector3(0.95, 0.8, 0.72), c1, 6, 5, 0.16); m.ball(Vector3(0.5, 0.95, 0.15), Vector3(0.5, 0.4, 0.45), c1.lightened(0.07), 5, 4, 0.16)
			for q in [[-0.3, 0.6, 0.3], [0.15, 0.35, 0.2], [0.4, 0.7, 0.24], [-0.1, 0.9, 0.2]]: m.box(Vector3(q[0], q[1], -0.66), Vector3(q[2], 0.08, 0.14), G())
			h.ball(Vector3(0, 0.1, -0.1), Vector3(0.34, 0.28, 0.32), c1.lightened(0.05), 5, 4, 0.12); h.box(Vector3(0, 0.12, -0.4), Vector3(0.36, 0.09, 0.05), G())
		"geode":      # it has a stage name
			m.ball(Vector3(0, 0.5, 0), Vector3(0.95, 0.85, 0.75), c1, 7, 6, 0.12); m.ball(Vector3(0, 0.5, -0.34), Vector3(0.62, 0.56, 0.44), c2.darkened(0.45), 8, 5)
			for q in 9: var a := q * 0.7; m.at(Vector3(cos(a) * 0.34 * (q % 3) * 0.6, 0.5 + sin(a) * 0.3 * (q % 3) * 0.6, -0.66), Vector3(-PI / 2 + sin(a) * 0.5, 0, cos(a) * 0.5)); m.cyl(Vector3(0, 0.12, 0), 0.1, 0.0, 0.42, G() if q % 2 else c2, 5)
			m.at(); h.ball(Vector3(0, 0.12, -0.05), Vector3(0.36, 0.34, 0.34), c1.lightened(0.08), 6, 5, 0.1); for s in [-1, 1]: h.box(Vector3(s * 0.16, 0.16, -0.36), Vector3(0.28, 0.18, 0.06), G()); h.box(Vector3(s * 0.16, 0.16, -0.38), Vector3(0.2, 0.1, 0.05), Color("11131c"))
			for q in 5: h.at(Vector3(0, 0.42, -0.24 + q * 0.13), Vector3(0.25 - q * 0.12, 0, 0)); h.cyl(Vector3(0, 0.12, 0), 0.08, 0.0, 0.5 - absf(q - 2) * 0.08, G() if q % 2 else c2, 5)
		"statue":
			m.box(Vector3(0, 0.45, 0), Vector3(1.0, 1.1, 0.7), c1, 0.86); m.box(Vector3(0, 0.0, 0), Vector3(1.1, 0.3, 0.8), c1.darkened(0.12)); m.box(Vector3(0, 0.62, -0.36), Vector3(0.6, 0.12, 0.05), c2); m.ball(Vector3(0.4, 1.0, 0.1), Vector3(0.24, 0.12, 0.24), Color("6f9a58"), 6, 4)
			h.box(Vector3(0, 0.2, 0), Vector3(0.52, 0.56, 0.5), c1.lightened(0.05), 0.85); h.ball(Vector3(0, 0.52, 0), Vector3(0.16, 0.14, 0.16), c1, 6, 4); h.box(Vector3(0, 0.08, -0.26), Vector3(0.24, 0.04, 0.03), c2)
			for s in [-0.12, 0.12]: h.box(Vector3(s, 0.24, -0.255), Vector3(0.14, 0.03, 0.03), G())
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
			"rock", "geode": a.ball(Vector3(0, -0.2, 0), Vector3(0.34, 0.34, 0.34), c1, 5, 4, 0.14); a.ball(Vector3(0, -0.8, 0), Vector3(0.36, 0.46, 0.38), c1.darkened(0.1), 5, 4, 0.14); a.box(Vector3(0, -0.48, 0), Vector3(0.24, 0.14, 0.24), G())
			"statue": a.box(Vector3(0, -0.4, 0), Vector3(0.32, 1.0, 0.36), c1, 0.9); a.box(Vector3(0, -0.98, 0), Vector3(0.36, 0.26, 0.4), c1.lightened(0.04))
			"treant": a.cyl(Vector3(0, -0.45, 0), 0.24, 0.16, 1.1, c1, 6); a.cyl(Vector3(0.1 * s, -1.1, 0), 0.02, 0.2, 0.4, c1, 5); a.ball(Vector3(0, 0.05, 0), Vector3.ONE * 0.3, c2, 6, 4, 0.1)
		_p("arm" + n, a, Vector3(s * (0.78 if kind != "treant" else 0.68), 0.75, 0), body)
		var l := Mk.new()
		if kind in ["rock", "geode"]: l.ball(Vector3(0, -0.4, 0), Vector3(0.36, 0.44, 0.38), c1.darkened(0.12), 5, 4, 0.14)
		elif kind == "statue": l.box(Vector3(0, -0.36, 0), Vector3(0.42, 0.8, 0.46), c1.darkened(0.08), 0.92)
		elif kind == "riot": l.box(Vector3(0, -0.3, 0), Vector3(0.34, 0.6, 0.4), c1.darkened(0.15)); l.box(Vector3(0, -0.66, -0.06), Vector3(0.42, 0.18, 0.6), c2)
		elif kind == "yeti": l.ball(Vector3(0, -0.32, 0), Vector3(0.28, 0.45, 0.3), c1, 6, 4, 0.05); l.box(Vector3(0, -0.68, -0.1), Vector3(0.34, 0.14, 0.5), c2)
		else: l.cyl(Vector3(0, -0.35, 0), 0.32, 0.24, 0.8, c1.darkened(0.1), 6)
		_p("leg" + n, l, Vector3(s * 0.32, 0.75, 0))

func _quad(kind: String, c1: Color, c2: Color) -> void:
	var m := Mk.new(); var h := Mk.new()
	var L := 0.85 if kind == "rat" else 1.15
	m.box(Vector3(0, 0, 0), Vector3(0.42, 0.42, L), c1, 0.85); m.box(Vector3(0, 0.06, -L * 0.35), Vector3(0.5, 0.48, 0.4), c1.lightened(0.06), 0.85)
	if kind == "wolf": for q in 4: m.at(Vector3(0, 0.3, -0.35 + q * 0.24), Vector3(0.4, 0, 0)); m.cyl(Vector3.ZERO, 0.09, 0.0, 0.3, G(), 4)
	elif kind == "bear": m.ball(Vector3(0, 0.12, 0.05), Vector3(0.36, 0.34, 0.6), c1, 7, 5, 0.05); m.box(Vector3(0, 0.02, -0.62), Vector3(0.09, 0.3, 0.05), Color("d8344a")); m.box(Vector3(0, 0.18, -0.6), Vector3(0.34, 0.08, 0.08), Color.WHITE)
	elif kind == "mole": m.ball(Vector3(0, 0.02, 0.08), Vector3(0.38, 0.34, 0.62), c1, 8, 6, 0.04); m.box(Vector3(0, -0.02, -0.56), Vector3(0.1, 0.34, 0.05), Color("d8344a")); m.box(Vector3(0, 0.16, -0.55), Vector3(0.36, 0.09, 0.08), Color.WHITE)
	elif kind == "salam": for q in 5: m.at(Vector3(0, 0.26, -0.42 + q * 0.22), Vector3(0.5, 0, 0)); m.cyl(Vector3.ZERO, 0.1, 0.0, 0.34 - absf(q - 2) * 0.04, G(), 4)
	else: for q in 3: m.box(Vector3(0, 0.02, -0.15 + q * 0.22), Vector3(0.46, 0.44, 0.08), c2)
	h.box(Vector3(0, 0.05, -0.1), Vector3(0.36, 0.34, 0.36), c1, 0.9); h.box(Vector3(0, -0.02, -0.36), Vector3(0.2, 0.17, 0.26), c2)
	h.box(Vector3(-0.1, 0.12, -0.285), Vector3(0.08, 0.07, 0.02), G()); h.box(Vector3(0.1, 0.12, -0.285), Vector3(0.08, 0.07, 0.02), G())
	if kind == "mole":      # a helmet with a lamp, dark glasses, and hands made for one thing
		h.ball(Vector3(0, 0.2, -0.06), Vector3(0.26, 0.16, 0.26), Color("ffc93d"), 9, 5); h.box(Vector3(0, 0.26, -0.31), Vector3(0.14, 0.12, 0.08), G()); h.ball(Vector3(0, 0.0, -0.52), Vector3.ONE * 0.09, Color("ff8aa8"), 6, 4)
		for s in [-1, 1]: h.box(Vector3(s * 0.1, 0.11, -0.3), Vector3(0.16, 0.1, 0.03), Color("11131c")); m.at(Vector3(s * 0.36, -0.2, -0.5), Vector3(0.2, -s * 0.3, 0)); m.box(Vector3.ZERO, Vector3(0.26, 0.09, 0.36), c2); m.at()
	else:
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
	if kind == "roach":
		m.ball(Vector3(0, 0.02, 0.1), Vector3(0.46, 0.24, 0.8), c1, 8, 5); m.box(Vector3(0, 0.22, 0.2), Vector3(0.04, 0.04, 1.0), c1.darkened(0.35)); m.ball(Vector3(0, 0.02, -0.75), Vector3(0.26, 0.18, 0.22), c2, 7, 4)
		for s in [-1, 1]: m.box(Vector3(s * 0.12, 0.1, -0.92), Vector3(0.08, 0.07, 0.04), G()); m.at(Vector3(s * 0.2, 0.25, -1.15), Vector3(0.6, -s * 0.4, 0)); m.box(Vector3.ZERO, Vector3(0.03, 0.03, 0.8), c2); m.at()
	elif kind == "bug":
		m.ball(Vector3(0, 0.08, 0), Vector3(0.62, 0.46, 0.7), c1, 9, 6); m.box(Vector3(0, 0.52, 0.05), Vector3(0.05, 0.05, 1.1), Color("11152e")); m.ball(Vector3(0, 0.04, -0.7), Vector3(0.32, 0.26, 0.24), Color("11152e"), 7, 5)
		for q in [[-0.28, -0.2], [0.3, -0.1], [-0.3, 0.3], [0.28, 0.36]]: m.box(Vector3(q[0], 0.44, q[1]), Vector3(0.2, 0.12, 0.2), c2)
		for s in [-0.13, 0.13]: m.box(Vector3(s, 0.1, -0.92), Vector3(0.11, 0.11, 0.04), G())
	elif kind == "crab":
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
		if kind in ["roach", "bug"]: break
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
		"owl":
			flap = 7.0; m.ball(Vector3(0, 0, 0), Vector3(0.4, 0.5, 0.38), c1, 8, 6); m.ball(Vector3(0, -0.04, -0.12), Vector3(0.3, 0.36, 0.3), c2, 7, 5); m.ball(Vector3(0, 0.5, -0.05), Vector3(0.42, 0.32, 0.36), c1, 8, 6)
			for s in [-1, 1]: m.ball(Vector3(s * 0.17, 0.52, -0.36), Vector3(0.16, 0.16, 0.07), Color("f4f1ea"), 8, 5); m.ball(Vector3(s * 0.17, 0.52, -0.42), Vector3(0.1, 0.1, 0.05), G(), 7, 5); m.at(Vector3(s * 0.26, 0.84, -0.05), Vector3(0, 0, -s * 0.4)); m.cyl(Vector3.ZERO, 0.1, 0.0, 0.26, c1.darkened(0.2), 4); m.at()
			m.at(Vector3(0, 0.42, -0.46), Vector3(-PI / 2 - 0.6, 0, 0)); m.cyl(Vector3.ZERO, 0.06, 0.0, 0.18, Color("ffa62f"), 4); m.at()
		"vulture":
			flap = 4.0; m.ball(Vector3(0, 0, 0.05), Vector3(0.36, 0.34, 0.62), c1, 8, 6); m.ball(Vector3(0, 0.14, -0.5), Vector3(0.3, 0.2, 0.2), Color("f4f1ea"), 7, 4); m.at(Vector3(0, 0.26, -0.72), Vector3(0.9, 0, 0)); m.cyl(Vector3.ZERO, 0.1, 0.1, 0.5, c2, 6); m.at()
			m.ball(Vector3(0, 0.42, -0.94), Vector3(0.17, 0.17, 0.2), c2, 7, 5); m.at(Vector3(0, 0.36, -1.18), Vector3(-PI / 2 - 0.5, 0, 0)); m.cyl(Vector3.ZERO, 0.08, 0.0, 0.3, Color("3a3230"), 5); m.at()
			for s in [-1, 1]: m.box(Vector3(s * 0.13, 0.47, -1.02), Vector3(0.07, 0.07, 0.07), G())
			m.cyl(Vector3(0, 0.6, -0.9), 0.24, 0.24, 0.04, Color("22242c"), 10); m.cyl(Vector3(0, 0.74, -0.9), 0.15, 0.15, 0.26, Color("22242c"), 10)
		"bat":
			flap = 20.0; m.ball(Vector3(0, 0, 0), Vector3(0.24, 0.26, 0.26), c1, 7, 5); for s in [-1, 1]: m.at(Vector3(s * 0.13, 0.3, -0.02), Vector3(0, 0, -s * 0.25)); m.cyl(Vector3.ZERO, 0.1, 0.0, 0.3, c1.lightened(0.1), 4); m.at(); m.box(Vector3(s * 0.1, 0.06, -0.24), Vector3(0.09, 0.07, 0.05), G()); m.box(Vector3(s * 0.05, -0.09, -0.25), Vector3(0.03, 0.09, 0.03), Color.WHITE)
		"koi":
			flap = 5.0; m.ball(Vector3(0, 0, 0), Vector3(0.36, 0.38, 0.95), c1, 9, 7); m.ball(Vector3(0.1, 0.2, -0.15), Vector3(0.26, 0.22, 0.4), c2, 7, 5); m.ball(Vector3(-0.08, 0.14, 0.5), Vector3(0.24, 0.2, 0.26), c2, 7, 5)
			for s in [-1, 1]: m.ball(Vector3(s * 0.26, 0.08, -0.68), Vector3(0.09, 0.1, 0.09), G(), 6, 4); m.at(Vector3(s * 0.16, 0.1, 1.15), Vector3(0, s * 0.35, 0)); m.box(Vector3.ZERO, Vector3(0.05, 0.6, 0.6), c2, 0.5); m.at()
			m.box(Vector3(0, 0.45, 0.1), Vector3(0.05, 0.3, 0.6), c2, 0.5)
		"cursor":
			for s in [-1, 1]: var z: float = s * 0.09; m.tri(Vector3(0, z, -1.1), Vector3(-0.62, z, 0.5), Vector3(0.62, z, 0.5), c1); m.tri(Vector3(0, z, -1.1), Vector3(0.62, z, 0.5), Vector3(-0.62, z, 0.5), c1)
			for e in [[Vector3(0, 0, -1.1), Vector3(-0.62, 0, 0.5)], [Vector3(0, 0, -1.1), Vector3(0.62, 0, 0.5)], [Vector3(-0.62, 0, 0.5), Vector3(0.62, 0, 0.5)]]: var u: Vector3 = e[1] - e[0]; m.at((e[0] + e[1]) * 0.5, Vector3(0, atan2(u.x, u.z), 0)); m.box(Vector3.ZERO, Vector3(0.1, 0.24, u.length()), c2); m.at()
			m.box(Vector3(0, 0, 0.8), Vector3(0.24, 0.2, 0.7), c1); m.box(Vector3(0, 0.12, -0.1), Vector3(0.18, 0.06, 0.5), G())
		"cam":
			m.box(Vector3(0, 0, 0.05), Vector3(0.5, 0.42, 1.0), c1); m.cyl(Vector3(0, 0.34, 0.1), 0.12, 0.12, 0.3, c2, 7); m.cyl(Vector3(0, 0.5, 0.1), 0.8, 0.8, 0.04, Color(0.85, 0.9, 1.0), 14); m.box(Vector3(0, 0.27, -0.2), Vector3(0.56, 0.08, 0.7), c1.darkened(0.25))
			m.at(Vector3(0, 0, -0.55), Vector3(PI / 2, 0, 0)); m.cyl(Vector3.ZERO, 0.22, 0.22, 0.24, c2, 12); m.cyl(Vector3(0, -0.13, 0), 0.16, 0.16, 0.04, G(), 12); m.at(); m.box(Vector3(0.18, 0.14, -0.47), Vector3(0.06, 0.06, 0.04), Color("ff2d2d"))
		"plane":      # folded from a resignation letter
			flap = 0.0; var pts := [Vector3(0, 0, -1.15), Vector3(-0.8, 0.14, 0.75), Vector3(-0.12, 0.1, 0.75), Vector3(0, -0.34, 0.7), Vector3(0.12, 0.1, 0.75), Vector3(0.8, 0.14, 0.75)]
			for q in [[0, 1, 2, c1], [0, 2, 3, c1.darkened(0.12)], [0, 3, 4, c1.darkened(0.2)], [0, 4, 5, c1.darkened(0.04)]]: m.tri(pts[q[0]], pts[q[1]], pts[q[2]], q[3]); m.tri(pts[q[0]], pts[q[2]], pts[q[1]], q[3])
			for q in 3: m.box(Vector3(0.36, 0.13, 0.1 + q * 0.18), Vector3(0.34 + q * 0.06, 0.02, 0.05), c2); m.box(Vector3(-0.36, 0.13, 0.1 + q * 0.18), Vector3(0.34 + q * 0.06, 0.02, 0.05), c2)
			for s in [-1, 1]: m.box(Vector3(s * 0.1, 0.03, -0.62), Vector3(0.1, 0.07, 0.12), G())
		"angel":
			flap = 6.0; m.box(Vector3(0, 0.0, 0), Vector3(0.5, 0.66, 0.34), c1, 0.86); m.cyl(Vector3(0, -0.52, 0), 0.34, 0.2, 0.6, c1.darkened(0.1), 7); m.box(Vector3(0, 0.08, -0.17), Vector3(0.18, 0.44, 0.03), Color.WHITE); m.box(Vector3(0, 0.04, -0.19), Vector3(0.07, 0.4, 0.02), Color("ffc93d"))
			m.box(Vector3(0, 0.55, 0), Vector3(0.36, 0.38, 0.36), Color("e8c0a0"), 0.94); m.box(Vector3(0, 0.74, 0.03), Vector3(0.4, 0.12, 0.38), Color("d8dce8")); m.torus(Vector3(0, 0.98, 0), 0.24, 0.04, G(), 14, 4); for s in [-1, 1]: m.box(Vector3(s * 0.09, 0.57, -0.185), Vector3(0.1, 0.06, 0.03), G()); m.box(Vector3(s * 0.34, -0.05, -0.08), Vector3(0.14, 0.5, 0.17), c1)
			m.box(Vector3(0.34, -0.45, -0.1), Vector3(0.12, 0.32, 0.46), Color("6b4a2e")); m.box(Vector3(0.34, -0.26, -0.1), Vector3(0.05, 0.08, 0.16), Color("ffc93d"))
		"canary":
			flap = 16.0; m.ball(Vector3(0, 0, 0), Vector3(0.3, 0.3, 0.4), c1, 8, 6); m.ball(Vector3(0, 0.26, -0.26), Vector3.ONE * 0.22, c1.lightened(0.08), 8, 6); m.at(Vector3(0, 0.22, -0.52), Vector3(-PI / 2, 0, 0)); m.cyl(Vector3.ZERO, 0.08, 0.0, 0.2, Color("ff8a2f"), 5); m.at()
			m.ball(Vector3(0, 0.38, -0.24), Vector3(0.23, 0.15, 0.24), c2, 8, 5); m.box(Vector3(0, 0.42, -0.46), Vector3(0.12, 0.1, 0.07), G()); m.box(Vector3(0, 0.02, 0.48), Vector3(0.2, 0.05, 0.34), c1.darkened(0.12)); for s in [-1, 1]: m.box(Vector3(s * 0.13, 0.28, -0.42), Vector3(0.05, 0.07, 0.07), Color("11131c"))
		"shark":
			flap = 2.4; m.ball(Vector3(0, 0, 0), Vector3(0.52, 0.48, 1.35), c1, 10, 8); m.ball(Vector3(0, -0.14, -0.1), Vector3(0.44, 0.38, 1.15), c2, 9, 6); m.at(Vector3(0, 0.6, 0.1), Vector3(0.5, 0, 0)); m.box(Vector3.ZERO, Vector3(0.08, 0.6, 0.5), c1.darkened(0.1), 0.35)
			for s in [-1, 1]: m.at(Vector3(0, s * 0.32, 1.5), Vector3(-s * 0.7, 0, 0)); m.box(Vector3.ZERO, Vector3(0.07, 0.8, 0.34), c1.darkened(0.1), 0.5 if s > 0 else 1.0); m.at(); m.ball(Vector3(s * 0.34, 0.14, -0.9), Vector3(0.08, 0.09, 0.09), G(), 6, 4)
			m.box(Vector3(0, -0.24, -1.02), Vector3(0.6, 0.16, 0.3), Color("2a1020")); for q in 6: m.box(Vector3(-0.25 + q * 0.1, -0.19, -1.16), Vector3(0.06, 0.11, 0.05), Color.WHITE, 0.3)
			m.box(Vector3(0, -0.46, -0.62), Vector3(0.12, 0.3, 0.4), Color("d8344a")); m.cyl(Vector3(0, 0.5, -0.72), 0.36, 0.36, 0.04, Color("22242c"), 10); m.cyl(Vector3(0, 0.66, -0.72), 0.22, 0.22, 0.3, Color("22242c"), 10)
		"phish":
			flap = 9.0; m.ball(Vector3(0, 0, 0), Vector3(0.24, 0.3, 0.56), c1, 8, 6); m.ball(Vector3(0, 0.02, -0.34), Vector3(0.2, 0.22, 0.24), c2, 7, 5); for s in [-1, 1]: m.ball(Vector3(s * 0.17, 0.08, -0.44), Vector3(0.08, 0.1, 0.08), G(), 6, 4)
			m.at(Vector3(0, 0, 0.68), Vector3.ZERO); m.box(Vector3.ZERO, Vector3(0.05, 0.5, 0.34), c2, 0.5); m.at(Vector3(0, 0.46, -0.6), Vector3(0.9, 0, 0)); m.cyl(Vector3.ZERO, 0.02, 0.03, 0.6, Color("c9ced8"), 4); m.at(); m.box(Vector3(0, 0.28, -0.9), Vector3(0.34, 0.24, 0.03), Color("fffdf2")); m.box(Vector3(0, 0.3, -0.92), Vector3(0.1, 0.1, 0.02), Color("ff3b4e"))
		"gull":
			m.ball(Vector3(0, 0, 0), Vector3(0.28, 0.26, 0.55), c1, 7, 5); m.ball(Vector3(0, 0.2, -0.48), Vector3.ONE * 0.2, c1, 7, 5); m.at(Vector3(0, 0.17, -0.74), Vector3(-PI / 2, 0, 0)); m.cyl(Vector3.ZERO, 0.08, 0.0, 0.3, Color("ffa62f"), 5); m.at()
			for s in [-1, 1]: m.box(Vector3(s * 0.13, 0.26, -0.6), Vector3(0.05, 0.08, 0.08), G())
			m.box(Vector3(0, 0.33, -0.46), Vector3(0.3, 0.1, 0.26), Color("2b3a6a"))
	_p("body", m, Vector3(0, 0, 0))
	if kind == "drone":
		for q in 4:
			var r := Mk.new(); r.cyl(Vector3.ZERO, 0.05, 0.05, 0.1, c2, 5); r.box(Vector3(0, 0.05, 0), Vector3(0.75, 0.02, 0.09), c2)
			_p("rot%d" % q, r, Vector3(0.52 if q % 2 else -0.52, 0.2, -0.45 if q < 2 else 0.45), parts.body)
	elif not kind in ["cursor", "cam", "plane"]:
		for s in [-1, 1]:
			var w := Mk.new(); var wc := Color("dcefff") if kind == "wasp" else c1.darkened(0.06)
			var span := {"vulture": 1.7, "owl": 1.1, "bat": 0.95, "koi": 0.5, "angel": 1.35, "canary": 0.6, "shark": 0.95, "phish": 0.34}.get(kind, 1.0) as float; if kind in ["bat", "koi", "phish"]: wc = c2
			if kind == "angel": wc = Color("fbfcff"); for q in 4: w.box(Vector3(s * (0.3 + q * 0.3), -0.02, 0.36), Vector3(0.24, 0.03, 0.3), wc.darkened(0.05 * q))
			w.box(Vector3(s * span * 0.5, 0, 0), Vector3(span, 0.04, {"wasp": 0.4, "vulture": 0.7, "owl": 0.6}.get(kind, 0.5)), wc, 0.95)
			if kind == "bat": for q in 3: w.box(Vector3(s * (0.25 + q * 0.3), 0, 0.3), Vector3(0.2, 0.03, 0.2), c2)
			if kind == "vulture": for q in 4: w.box(Vector3(s * (1.0 + q * 0.2), 0, 0.42), Vector3(0.14, 0.03, 0.34), c1.darkened(0.25))
			if kind == "gull": w.box(Vector3(s * 0.95, 0, 0.05), Vector3(0.3, 0.05, 0.36), Color("3a4152"))
			_p("wing" + ("l" if s < 0 else "r"), w, Vector3(s * 0.2, 0.18, 0), parts.body)

func _walker(kind: String, c1: Color, c2: Color, c3: Color) -> void:
	## Two short legs and a lot of opinion.
	var m := Mk.new(); var hip := 0.42; var wide := 0.16; var foot := Color("ffa62f")
	match kind:
		"goose":
			m.ball(Vector3(0, 0.28, 0.05), Vector3(0.36, 0.34, 0.58), c1, 8, 6); m.at(Vector3(0, 0.75, -0.42), Vector3(0.25, 0, 0)); m.cyl(Vector3.ZERO, 0.13, 0.1, 0.8, c1, 7); m.at(); m.ball(Vector3(0, 1.18, -0.5), Vector3(0.17, 0.16, 0.22), c1, 7, 5)
			m.box(Vector3(0, 1.14, -0.78), Vector3(0.15, 0.09, 0.24), foot); m.box(Vector3(0, 0.62, -0.36), Vector3(0.34, 0.1, 0.34), Color("2b3a6a")); m.box(Vector3(0, 0.3, 0.68), Vector3(0.2, 0.08, 0.24), c1.darkened(0.08))
			for s in [-1, 1]: m.box(Vector3(s * 0.13, 1.22, -0.6), Vector3(0.05, 0.08, 0.08), G()); m.box(Vector3(s * 0.36, 0.32, 0.1), Vector3(0.07, 0.36, 0.7), c1.darkened(0.06), 0.8)
		"penguin":
			m.ball(Vector3(0, 0.5, 0), Vector3(0.44, 0.64, 0.4), c1, 9, 7); m.ball(Vector3(0, 0.46, -0.1), Vector3(0.34, 0.54, 0.34), c2, 9, 7); m.ball(Vector3(0, 1.14, -0.02), Vector3(0.3, 0.27, 0.29), c1, 8, 6); m.at(Vector3(0, 1.1, -0.36), Vector3(-PI / 2, 0, 0)); m.cyl(Vector3.ZERO, 0.08, 0.0, 0.26, foot, 5); m.at()
			for s in [-1, 1]: m.box(Vector3(s * 0.12, 1.2, -0.27), Vector3(0.07, 0.08, 0.05), G()); m.at(Vector3(s * 0.47, 0.5, 0), Vector3(0, 0, s * 0.25)); m.box(Vector3.ZERO, Vector3(0.07, 0.6, 0.26), c1, 1.3); m.at(); m.box(Vector3(s * 0.1, 0.86, -0.36), Vector3(0.14, 0.1, 0.06), Color("d8344a"), 0.6)
		"gnome":
			wide = 0.13; foot = Color("4a3326"); m.cyl(Vector3(0, 0.3, 0), 0.36, 0.26, 0.6, c1, 9); m.box(Vector3(0, 0.2, 0), Vector3(0.66, 0.1, 0.62), Color("3b2c22")); m.ball(Vector3(0, 0.74, 0), Vector3(0.27, 0.25, 0.26), c3, 8, 6); m.at(Vector3(0, 0.6, -0.2), Vector3(PI, 0, 0)); m.cyl(Vector3.ZERO, 0.24, 0.02, 0.5, Color.WHITE, 7); m.at()
			m.cyl(Vector3(0, 1.22, 0), 0.32, 0.0, 0.8, c2, 9); m.ball(Vector3(0, 0.74, -0.27), Vector3.ONE * 0.08, c3.darkened(0.12), 6, 4); for s in [-1, 1]: m.box(Vector3(s * 0.11, 0.82, -0.24), Vector3(0.07, 0.07, 0.04), G())
		"mimic":
			hip = 0.5; wide = 0.32; foot = c1.darkened(0.3); m.box(Vector3(0, 1.0, 0), Vector3(1.2, 2.0, 0.9), c1); m.box(Vector3(-0.12, 1.5, -0.46), Vector3(0.75, 0.8, 0.05), Color("20283a")); for y in 2: for x in 3: m.box(Vector3(-0.36 + x * 0.24, 1.3 + y * 0.36, -0.49), Vector3(0.14, 0.24, 0.04), [Color("4dff9a"), Color("ffd23f"), Color("b06bff")][(x + y) % 3])
			m.box(Vector3(0, 0.62, -0.47), Vector3(1.0, 0.5, 0.06), Color("1a1020")); for x in 5: m.at(Vector3(-0.4 + x * 0.2, 0.8, -0.5), Vector3(PI, 0, 0)); m.cyl(Vector3.ZERO, 0.08, 0.0, 0.24, Color("f5f0e0"), 4); m.at(Vector3(-0.4 + x * 0.2, 0.44, -0.5)); m.cyl(Vector3.ZERO, 0.08, 0.0, 0.22, Color("f5f0e0"), 4)
			m.at(); for s in [-1, 1]: m.box(Vector3(s * 0.3, 1.06, -0.48), Vector3(0.2, 0.1, 0.05), G())
		"clock":
			hip = 0.46; foot = Color("2b2426"); m.at(Vector3(0, 0.66, 0), Vector3(PI / 2, 0, 0)); m.cyl(Vector3.ZERO, 0.66, 0.66, 0.4, c1, 16); m.cyl(Vector3(0, -0.21, 0), 0.54, 0.54, 0.04, Color("fff6e0"), 16); m.at()
			for s in [-1, 1]: m.ball(Vector3(s * 0.36, 1.36, 0), Vector3(0.26, 0.2, 0.26), c2, 7, 5); m.box(Vector3(s * 0.17, 0.78, -0.24), Vector3(0.12, 0.14, 0.04), G())
			m.box(Vector3(0.08, 0.74, -0.25), Vector3(0.05, 0.36, 0.03), Color("2b2426")); m.box(Vector3(-0.12, 0.6, -0.25), Vector3(0.28, 0.05, 0.03), Color("2b2426")); m.cyl(Vector3(0, 1.5, 0), 0.04, 0.04, 0.24, c2, 5)
			for k in 3: m.at(Vector3(-0.2 + k * 0.2, 0.62, 0.32), Vector3.ZERO); m.cyl(Vector3.ZERO, 0.11, 0.11, 0.7, Color("e8463a"), 8)
	_p("body", m, Vector3(0, hip, 0))
	for s in [-1, 1]:
		var l := Mk.new(); l.box(Vector3(0, -hip * 0.45, 0), Vector3(0.09 if kind != "mimic" else 0.24, hip, 0.09 if kind != "mimic" else 0.24), foot); l.box(Vector3(0, -hip + 0.04, -0.08), Vector3(0.2, 0.08, 0.3) * (1.0 if kind != "mimic" else 1.6), foot)
		_p("leg" + ("l" if s < 0 else "r"), l, Vector3(s * wide, hip, 0.05))
	parts.body.set_meta("hip", hip)

func _float(kind: String, c1: Color, c2: Color) -> void:
	var m := Mk.new()
	match kind:
		"jelly":
			m.ball(Vector3(0, 0.25, 0), Vector3(0.72, 0.5, 0.72), c1, 11, 6); m.cyl(Vector3(0, 0.12, 0), 0.74, 0.7, 0.12, c2, 12); m.ball(Vector3(0, 0.3, 0), Vector3(0.36, 0.4, 0.36), G(), 7, 5); for s in [-1, 1]: m.box(Vector3(s * 0.2, 0.22, -0.68), Vector3(0.1, 0.14, 0.05), Color("2a1a3a"))
		"ghost":
			m.ball(Vector3(0, 0.55, 0), Vector3(0.52, 0.5, 0.5), c1, 9, 7); m.cyl(Vector3(0, 0.1, 0), 0.62, 0.5, 0.95, c1, 10); for q in 6: m.at(Vector3(cos(q * TAU / 6) * 0.46, -0.42, sin(q * TAU / 6) * 0.46), Vector3(PI, 0, 0)); m.cyl(Vector3.ZERO, 0.24, 0.0, 0.44, c1, 5)
			m.at(); for s in [-1, 1]: m.ball(Vector3(s * 0.19, 0.6, -0.46), Vector3(0.1, 0.15, 0.06), G(), 6, 5)
			m.ball(Vector3(0, 0.3, -0.5), Vector3(0.09, 0.13, 0.05), Color("2a1a3a"), 6, 4); m.at(Vector3(0.5, 0.0, -0.4), Vector3(0.2, 0.3, 0.2)); m.box(Vector3.ZERO, Vector3(0.34, 0.44, 0.03), Color("fffdf2")); for q in 3: m.box(Vector3(0, 0.1 - q * 0.1, -0.02), Vector3(0.24, 0.03, 0.02), Color("6a6478"))
		"lantern":
			for q in 6: var w := [0.3, 0.5, 0.58, 0.58, 0.5, 0.3][q] as float; m.cyl(Vector3(0, -0.45 + q * 0.18, 0), w, w * 0.96, 0.17, c1 if q % 2 else G(), 10)
			m.cyl(Vector3(0, 0.6, 0), 0.3, 0.3, 0.1, Color("2a2a33"), 10); m.cyl(Vector3(0, -0.6, 0), 0.26, 0.26, 0.1, Color("2a2a33"), 10); m.torus(Vector3(0, 0.74, 0), 0.1, 0.03, Color("2a2a33"), 8, 4); for s in [-1, 1]: m.box(Vector3(s * 0.17, 0.06, -0.57), Vector3(0.1, 0.03, 0.05), Color("4a1a20"))
			m.box(Vector3(0, -0.08, -0.58), Vector3(0.16, 0.04, 0.04), Color("4a1a20"))
		"cumulus":
			for q in [[0, 0.1, 0, 0.72], [0.62, -0.02, 0.05, 0.5], [-0.62, 0.0, -0.02, 0.52], [0.25, 0.42, 0.1, 0.46], [-0.3, 0.36, 0.12, 0.42]]: m.ball(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[3] * 0.76, q[3]), c1, 9, 6)
			m.box(Vector3(0, -0.36, 0), Vector3(1.5, 0.1, 0.8), c2, 0.8); for s in [-1, 1]: m.box(Vector3(s * 0.24, 0.12, -0.7), Vector3(0.15, 0.13, 0.06), G()); m.at(Vector3(s * 0.25, 0.28, -0.72), Vector3(0, 0, s * 0.4)); m.box(Vector3.ZERO, Vector3(0.34, 0.09, 0.08), c2.darkened(0.45)); m.at()
			m.box(Vector3(0, -0.12, -0.7), Vector3(0.3, 0.06, 0.06), c2.darkened(0.45))
		"balloon":
			m.ball(Vector3(0, 0.75, 0), Vector3(0.92, 1.0, 0.92), c1, 12, 8); for q in 6: m.at(Vector3(0, 0.75, 0), Vector3(0, q * TAU / 6, 0)); m.ball(Vector3(0, 0, -0.5), Vector3(0.24, 0.98, 0.48), c2, 6, 8)
			m.at(); m.cyl(Vector3(0, -0.3, 0), 0.3, 0.5, 0.22, c2, 10); m.cyl(Vector3(0, -0.52, 0), 0.16, 0.2, 0.16, G(), 8); m.box(Vector3(0, -1.0, 0), Vector3(0.6, 0.44, 0.6), Color("a8784a"), 1.1); m.box(Vector3(0, -0.76, 0), Vector3(0.7, 0.08, 0.7), Color("7a5230"))
			for q in 4: m.cyl(Vector3(0.28 if q % 2 else -0.28, -0.6, 0.28 if q < 2 else -0.28), 0.02, 0.02, 0.5, Color("5a4030"), 4)
			for s in [-1, 1]: m.box(Vector3(s * 0.3, 0.85, -0.9), Vector3(0.22, 0.26, 0.08), G()); m.box(Vector3(s * 0.28, 0.83, -0.96), Vector3(0.1, 0.13, 0.05), Color("11131c"))
		"gaslight":      # the lamp was always this bright. You are imagining things
			m.cyl(Vector3(0, 0.0, 0), 0.26, 0.42, 0.66, G(), 6); for q in 6: m.at(Vector3.ZERO, Vector3(0, (q + 0.5) * TAU / 6, 0)); m.box(Vector3(0, 0, -0.34), Vector3(0.05, 0.7, 0.05), c1)
			m.at(); m.cyl(Vector3(0, 0.5, 0), 0.56, 0.12, 0.34, c1, 6); m.ball(Vector3(0, 0.74, 0), Vector3.ONE * 0.09, c2, 6, 4); m.cyl(Vector3(0, -0.4, 0), 0.2, 0.3, 0.14, c1, 6); m.cyl(Vector3(0, -1.0, 0), 0.05, 0.08, 1.1, c1, 6)
			for s in [-1, 1]: m.box(Vector3(s * 0.13, 0.08, -0.36), Vector3(0.11, 0.15, 0.06), Color("1a0f06")); m.box(Vector3(s * 0.3, -0.66, 0), Vector3(0.5, 0.07, 0.07), c1)
			m.box(Vector3(0, -0.14, -0.32), Vector3(0.26, 0.05, 0.06), Color("1a0f06"))
		"squid":
			m.ball(Vector3(0, 0.55, 0.1), Vector3(0.46, 0.8, 0.46), c1, 10, 8); m.box(Vector3(0, 0.95, 0.1), Vector3(1.1, 0.4, 0.1), c2, 0.3); m.box(Vector3(0, 0.45, -0.38), Vector3(0.44, 0.3, 0.06), Color("f4f1ea")); m.box(Vector3(0, 0.5, -0.42), Vector3(0.3, 0.05, 0.03), c2); m.box(Vector3(0, 0.4, -0.42), Vector3(0.3, 0.05, 0.03), Color("ff5ce1"))
			for s in [-1, 1]: m.ball(Vector3(s * 0.3, 0.12, -0.3), Vector3(0.13, 0.15, 0.11), G(), 7, 5); m.ball(Vector3(s * 0.31, 0.12, -0.39), Vector3(0.05, 0.09, 0.04), Color("11131c"), 5, 4)
	_p("body", m)
	for q in (6 if kind in ["jelly", "squid"] else (3 if kind == "lantern" else 0)):
		var t2 := Mk.new(); var n := 5 if kind in ["jelly", "squid"] else 2
		for i in n: t2.box(Vector3(sin(i * 0.9 + q) * 0.05, -0.12 - i * 0.22, 0), Vector3(0.09, 0.22, 0.09) * (1.0 - i * 0.12), c2 if (i + q) % 2 else c1.lightened(0.15))
		_p("t%d" % q, t2, Vector3(cos(q * TAU / 6) * 0.42, 0.05, sin(q * TAU / 6) * 0.42) * (1.0 if kind == "jelly" else 0.62) if kind in ["jelly", "squid"] else Vector3((q - 1) * 0.12, -0.62, 0), parts.body)

func _roll(kind: String, c1: Color, c2: Color) -> void:
	var m := Mk.new()
	if kind == "tumble":
		for q in 9: m.at(Vector3.ZERO, Vector3(q * 0.7, q * 1.1, q * 0.4)); m.torus(Vector3.ZERO, 0.56 + (q % 3) * 0.05, 0.035, c1 if q % 2 else c2, 10, 3)
		m.at(); m.ball(Vector3.ZERO, Vector3.ONE * 0.3, c2.darkened(0.3), 6, 4); for q in 4: m.ball(Vector3(cos(q * PI / 2) * 0.3, sin(q * PI / 2) * 0.3, 0), Vector3.ONE * 0.13, G(), 5, 4)
	else:
		m.box(Vector3.ZERO, Vector3.ONE * 1.7, c1); for a in 4: m.at(Vector3.ZERO, Vector3(a * PI / 2, 0, 0)); m.box(Vector3(0, 0, -0.86), Vector3(1.4, 1.4, 0.04), c2); for q in 8: m.box(Vector3(cos(q * TAU / 8) * 0.44, sin(q * TAU / 8) * 0.44, -0.9), Vector3.ONE * (0.08 + q * 0.02), G())
		for s in [-1, 1]: m.at(Vector3.ZERO, Vector3(0, s * PI / 2, 0)); m.box(Vector3(0, 0, -0.86), Vector3(1.4, 1.4, 0.04), c2)
	_p("body", m, Vector3(0, 0.62 if kind == "tumble" else 0.86, 0))

func _rooted(kind: String, c1: Color, c2: Color) -> void:
	var m := Mk.new(); var h := Mk.new(); var y := 1.1
	match kind:
		"cactus":
			m.cyl(Vector3(0, 0.75, 0), 0.5, 0.44, 1.5, c1, 9); for q in 9: m.at(Vector3(cos(q * 0.7) * 0.48, 0.3 + (q % 3) * 0.45, sin(q * 0.7) * 0.48), Vector3(0, -q * 0.7, -PI / 2)); m.cyl(Vector3.ZERO, 0.04, 0.0, 0.24, Color("f5f0e0"), 3)
			m.at(); for s in [-1, 1]: m.box(Vector3(s * 0.16, 1.1, -0.45), Vector3(0.12, 0.1, 0.05), G()); m.box(Vector3(s * 0.62, 0.8, 0), Vector3(0.42, 0.26, 0.26), c1.darkened(0.08)); m.cyl(Vector3(s * 0.8, 1.15, 0), 0.16, 0.14, 0.6, c1.darkened(0.08), 7)
			m.box(Vector3(0, 0.86, -0.46), Vector3(0.24, 0.05, 0.04), Color("1b3a20")); h.ball(Vector3(0, 0.1, 0), Vector3(0.44, 0.3, 0.44), c1, 9, 5); for q in 5: h.ball(Vector3(cos(q * TAU / 5) * 0.2, 0.42, sin(q * TAU / 5) * 0.2), Vector3(0.16, 0.1, 0.16), c2, 5, 3)
			y = 1.5
		"snowman":
			m.ball(Vector3(0, 0.5, 0), Vector3(0.75, 0.62, 0.75), c1, 10, 7); m.ball(Vector3(0, 1.3, 0), Vector3(0.54, 0.48, 0.54), c1, 10, 7); for q in 3: m.ball(Vector3(0, 1.08 + q * 0.2, -0.52), Vector3.ONE * 0.06, Color("22242c"), 5, 3)
			for s in [-1, 1]: m.at(Vector3(s * 0.8, 1.5, 0), Vector3(0, 0, -s * 1.0)); m.cyl(Vector3.ZERO, 0.04, 0.03, 0.9, Color("5a3f2e"), 4)
			m.at(); m.cyl(Vector3(0, 1.72, 0), 0.4, 0.36, 0.16, c2, 9); h.ball(Vector3(0, 0.3, 0), Vector3.ONE * 0.4, c1, 9, 7); h.at(Vector3(0, 0.3, -0.52), Vector3(-PI / 2, 0, 0)); h.cyl(Vector3.ZERO, 0.08, 0.0, 0.42, Color("ff8a2f"), 6); h.at(); for s in [-1, 1]: h.ball(Vector3(s * 0.15, 0.42, -0.36), Vector3.ONE * 0.07, G(), 5, 4)
			h.cyl(Vector3(0, 0.62, 0), 0.5, 0.5, 0.05, Color("22242c"), 12); h.cyl(Vector3(0, 0.86, 0), 0.32, 0.32, 0.44, Color("22242c"), 12); y = 1.72
		"cat":
			m.ball(Vector3(0, 0.6, 0), Vector3(0.7, 0.7, 0.6), c1, 10, 7); m.cyl(Vector3(0, 1.08, 0), 0.5, 0.5, 0.1, c2, 12); m.ball(Vector3(0, 0.98, -0.52), Vector3.ONE * 0.13, Color("ffd23f"), 7, 5); m.box(Vector3(0, 0.5, -0.58), Vector3(0.36, 0.52, 0.1), Color("ffd23f"))
			h.ball(Vector3(0, 0.34, 0), Vector3(0.58, 0.46, 0.5), c1, 10, 7); for s in [-1, 1]: h.at(Vector3(s * 0.34, 0.82, 0), Vector3(0, 0, -s * 0.25)); h.cyl(Vector3.ZERO, 0.17, 0.0, 0.32, c2, 4); h.at(); h.box(Vector3(s * 0.2, 0.4, -0.47), Vector3(0.18, 0.05, 0.05), G()); h.box(Vector3(s * 0.3, 0.24, -0.46), Vector3(0.22, 0.02, 0.03), Color("4a3a36"))
			h.ball(Vector3(0, 0.28, -0.5), Vector3(0.05, 0.04, 0.04), Color("ff6fa8"), 5, 3); y = 1.12
			var a := Mk.new(); a.cyl(Vector3(0, 0.3, 0), 0.17, 0.15, 0.7, c1, 8); a.ball(Vector3(0, 0.7, -0.04), Vector3(0.2, 0.2, 0.18), c1, 7, 5); _p("wave", a, Vector3(0.62, 0.9, 0))
		"urchin":
			m.ball(Vector3(0, 0.62, 0), Vector3(0.62, 0.56, 0.62), c1, 10, 7); y = 0.62
			for q in 34: var u := Vector3(sin(q * 2.4) * sqrt(1.0 - pow(1.0 - q / 17.0, 2.0)), maxf(1.0 - q / 17.0, -0.55), cos(q * 2.4) * sqrt(1.0 - pow(1.0 - q / 17.0, 2.0))).normalized(); m.xf = Transform3D(Basis(Quaternion(Vector3.UP, u)) if u.y < 0.999 else Basis(), Vector3(0, 0.62, 0) + u * 0.5); m.cyl(Vector3(0, 0.4, 0), 0.07, 0.0, 0.8 + 0.25 * (q % 3), c1.darkened(0.25) if q % 2 else c2, 4)
			m.at(); for s in [-1, 1]: h.ball(Vector3(s * 0.2, 0.06, -0.58), Vector3(0.13, 0.11, 0.09), G(), 7, 5); h.at(Vector3(s * 0.21, 0.22, -0.62), Vector3(0, 0, s * 0.45)); h.box(Vector3.ZERO, Vector3(0.3, 0.07, 0.08), Color("11131c")); h.at()
		"captcha":
			m.box(Vector3(0, 0.25, 0.1), Vector3(1.3, 0.5, 0.9), Color("1c2148")); m.box(Vector3(0, 1.5, 0), Vector3(2.0, 2.2, 0.3), c1); m.box(Vector3(0, 2.42, -0.17), Vector3(1.8, 0.26, 0.04), Color("3d7bff"))
			for q in 9: m.box(Vector3(-0.6 + (q % 3) * 0.6, 0.86 + int(q / 3) * 0.55, -0.17), Vector3(0.54, 0.49, 0.05), G() if q in [2, 3, 7] else c2.darkened(0.12 * (q % 4)))
			h.box(Vector3(0.62, 0.0, -0.18), Vector3(0.5, 0.2, 0.06), Color("39d98a")); y = 0.56
	_p("body", m); _p("head", h, Vector3(0, y, 0), parts.body); parts.body.set_meta("faces", true)

func _jacko(c: Color) -> void:
	var m := Mk.new(); for q in 8: m.ball(Vector3(cos(q * TAU / 8) * 0.34, 0.6, sin(q * TAU / 8) * 0.34), Vector3(0.44, 0.58, 0.44), c if q % 2 else c.darkened(0.1), 7, 6)
	m.cyl(Vector3(0, 1.24, 0), 0.1, 0.06, 0.34, Color("5a7a3a"), 5); m.ball(Vector3(0, 0.6, 0), Vector3(0.5, 0.45, 0.5), G(), 8, 5)
	for s in [-1, 1]: m.at(Vector3(s * 0.26, 0.76, -0.72), Vector3(0, 0, s * 0.3)); m.box(Vector3.ZERO, Vector3(0.24, 0.17, 0.12), G(), 0.4)
	m.at(); for q in 4: m.box(Vector3(-0.3 + q * 0.2, 0.42 + absf(q - 1.5) * 0.05, -0.75), Vector3(0.16, 0.13, 0.12), G(), 0.5)
	_p("body", m)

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

func wield(n: String, id: String, kind: String) -> void:
	## Hold something for a moment, and swing it.
	if not parts.has("fore" + n): return
	if not tool.has(n): var mi := MeshInstance3D.new(); mi.material_override = mat; mi.position = Vector3(0, -0.34, 0); mi.scale = Vector3.ONE * 1.25; parts["fore" + n].add_child(mi); tool[n] = [mi, "", 0.0, 0.0, "", 1.0]
	var q: Array = tool[n]
	if q[1] != id: q[1] = id; q[0].mesh = Melee.tool(id)
	q[2] = 0.7 if kind != "slam" else 1.2; q[3] = 1.0; q[4] = kind; q[5] = -q[5]; arm[n] = 1.0

func animate(dt: float, speed: float, grounded := true, vy := 0.0, aim := 0.0, side := 0.0) -> void:
	## speed is in m/s; side in -1..1 leans the body into strafes.
	if hold > 0.0: hold -= dt; dt = 0.0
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
				var amp := (0.35 * g + 0.65 * run) * (0.17 if gown else 1.0)
				for q in [["l", 1.0], ["r", -1.0]]:
					var ph: float = s * q[1]; var cc: float = c * q[1]
					rot("leg" + q[0], Vector3(ph * amp * 1.05 + land * 0.7, 0, 0)); rot("shin" + q[0], Vector3(-maxf(cc, 0.0) * amp * 1.7 - 0.08 * g - land * 1.3, 0, 0))
				parts.legl.position.y = 0.88 + bob * 0.6 - land * 0.22; parts.legr.position.y = parts.legl.position.y
			else:
				var u := clampf(vy * 0.05, -1, 1); parts.legl.position.y = 0.88; parts.legr.position.y = 0.88
				rot("legl", Vector3(0.75 + u * 0.3, 0, 0)); rot("shinl", Vector3(-1.2 + u * 0.4, 0, 0)); rot("legr", Vector3(-0.25 - u * 0.25, 0, 0)); rot("shinr", Vector3(-0.55, 0, 0))
			for q in [["l", -1.0], ["r", 1.0]]:
				var n: String = q[0]; var sg: float = q[1]
				var w: float = smoothstep(0.0, 0.35, maxf(arm[n], atk))
				var idle := Vector3(s * sg * (0.5 * g + 0.6 * run), 0, sg * (0.10 + (0.0 if grounded else 0.9)))
				var kick: float = pow(maxf(maxf(arm[n], atk) - 0.75, 0.0) * 4.0, 2.0) * 0.35
				rot("arm" + n, idle.lerp(Vector3(PI * 0.5 + aim - parts.body.rotation.x + kick, 0, -sg * 0.06), w)); rot("fore" + n, Vector3(lerpf(0.35 + 0.9 * run, 0.06, w), 0, 0))
			for n in tool:
				var q: Array = tool[n]; q[2] -= dt; q[3] = move_toward(q[3], 0.0, dt * 4.5); q[0].visible = q[2] > 0.0
				if q[2] <= 0.0 or not parts.has("arm" + n): continue
				var u: float = 1.0 - pow(q[3], 2.0); var lift: float = PI * 0.5 + aim - parts.body.rotation.x
				match q[4]:
					"slam": rot("arm" + n, Vector3(lerpf(PI * 1.05, PI * 0.28, u), 0, 0))
					"lunge": rot("arm" + n, Vector3(lift, 0, 0))
					"whirl": rot("arm" + n, Vector3(PI * 0.5, 0, 0)); parts.body.rotation.y += u * TAU * 2.0
					_: rot("arm" + n, Vector3(lift, lerpf(1.25, -1.25, u) * q[5], 0) if q[1] != "jab" else Vector3(lift, 0, 0)); parts.body.rotation.y += lerpf(0.35, -0.35, u) * q[5]
				rot("fore" + n, Vector3(0.05 if q[1] != "jab" else 1.2 * q[3], 0, 0))
			groove = move_toward(groove, 1.0 if helping and grounded and not swim and not busy and speed < 1.5 else 0.0, dt * 5.0)
			if groove > 0.0: dance_t += dt; _dance(smoothstep(0.0, 1.0, groove), dance, dance_t)
			else: dance_t = 0.0
			_play(dt, grounded and speed < 1.5)
			if rise > 0.0: rise = move_toward(rise, 0.0, dt * (1.15 + speed * 0.4)); _rise(1.0 - rise)
			perch = move_toward(perch, 1.0 if seated else 0.0, dt * 5.0); if perch > 0.0: _sit(smoothstep(0.0, 1.0, perch))
			if not look.is_empty(): _flutter(dt, run if not seated else 0.0, grounded or seated, vy)
			if gown and not grounded and not seated: for n in ["legl", "legr", "shinl", "shinr"]: rot(n, parts[n].rotation * 0.25)
			if not lids.is_empty(): _hang(minf(dt, 0.05), run if not seated else 0.0, grounded or seated, vy)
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
		"walker":
			spin += dt * (4.0 + speed * 1.5); var s := sin(spin); var hip: float = parts.body.get_meta("hip")
			parts.body.position.y = hip + absf(cos(spin)) * 0.07 * g + sin(t * 2.4) * 0.012; parts.body.rotation = Vector3(-0.10 * g - atk * 0.5 + (0.3 if not grounded else 0.0), 0, s * 0.16 * g)
			rot("legl", Vector3(s * 0.9 * g if grounded else 0.7, 0, 0)); rot("legr", Vector3(-s * 0.9 * g if grounded else -0.4, 0, 0))
		"float":
			parts.body.position.y = sin(t * 1.9) * 0.14; parts.body.rotation = Vector3(-0.04 * speed - atk * 0.3, sin(t * 0.7) * 0.15, side * -0.2)
			var sq := sin(t * 2.6) * 0.05; parts.body.scale = Vector3(1 - sq, 1 + sq, 1 - sq)
			for q in 6: rot("t%d" % q, Vector3(sin(t * 2.2 + q) * 0.3 + speed * 0.05, 0, cos(t * 1.8 + q * 1.4) * 0.25))
		"roll": spin += dt * speed * 1.5; parts.body.rotation = Vector3(-spin, 0, 0); parts.body.scale = Vector3.ONE * (1.0 - atk * 0.15)
		"plant":
			if parts.has("wave"): rot("wave", Vector3(-0.35 - 0.5 * (0.5 + 0.5 * sin(t * 4.0)), 0, 0))
			var q := sin(t * 1.8) * 0.04 + atk * 0.25; parts.body.scale = Vector3(1 - q * 0.4, 1 + q, 1 - q * 0.4); rot("head", Vector3(0, t * 0.3 if not parts.body.has_meta("faces") else sin(t * 0.8) * 0.2, sin(t * 1.3) * 0.06))
		"dummy": parts.body.rotation.x = sin(t * 18.0) * atk * 0.35

func _to(n: String, r: Vector3, k: float) -> void: parts[n].rotation = parts[n].rotation.lerp(r, k)
func _low(hip: float, k: float) -> void:
	parts.body.position.y = lerpf(parts.body.position.y, hip, k); parts.legl.position.y = lerpf(parts.legl.position.y, hip, k); parts.legr.position.y = parts.legl.position.y

func _play(dt: float, stands: bool) -> void:
	act_t += dt; if act >= 0: posed = act
	act_k = move_toward(act_k, 1.0 if act >= 0 and not swim and not busy and not helping and (stands or not Emote.dances(act)) else 0.0, dt * 6.0); calm = move_toward(calm, 1.0 if stands else 0.0, dt * 6.0)
	if act_k <= 0.0: return
	if Emote.dances(posed): _dance(smoothstep(0.0, 1.0, act_k), posed, Fx.I.now if Fx.I else act_t)      # one clock for all, so they keep time with each other
	else: _gesture(smoothstep(0.0, 1.0, act_k), smoothstep(0.0, 1.0, calm))

func _gesture(k: float, whole: float) -> void:
	var u := act_t; var w := k * whole
	match posed:
		4:      # come on then: beckoning with one hand, the other on the hip, and then both arms wide open
			var wide := smoothstep(1.3, 1.6, u); var c := 0.5 + 0.5 * sin(u * 14.0); _to("body", Vector3(0.12 + 0.1 * wide, 0.25 * (1.0 - wide), 0), w); _to("head", Vector3(0.12, 0, 0.12 * sin(u * 7.0)), k)
			_to("armr", Vector3(1.35, 0, 0.2).lerp(Vector3(0.9, 0, 1.25), wide), k); _to("forer", Vector3(lerpf(0.2, 1.7, c), 0, 0).lerp(Vector3(0.35 + 0.5 * c, 0, 0), wide), k)
			_to("arml", Vector3(-0.3, 0, -0.85).lerp(Vector3(0.9, 0, -1.25), wide), k); _to("forel", Vector3(0.3, 0, 1.5).lerp(Vector3(0.35 + 0.5 * c, 0, 0), wide), k)
			for i in 2: var n: String = "lr"[i]; _to("leg" + n, Vector3(0.1, 0, (i * 2 - 1) * 0.22), w)
		5:      # pointing at it and holding your belly
			var s := sin(u * 24.0); _low(0.8 + 0.03 * s, w); _to("body", Vector3(-0.32 + 0.08 * s, 0, 0.05 * s), w); _to("head", Vector3(0.45 + 0.2 * s, 0, 0), k)
			_to("armr", Vector3(1.75, 0, 0.05), k); _to("forer", Vector3(0.05, 0, 0), k); _to("arml", Vector3(0.55, 0, -0.25), k); _to("forel", Vector3(1.1, 0, 0.9), k)
			for n in ["l", "r"]: _to("leg" + n, Vector3(0.45, 0, 0), w); _to("shin" + n, Vector3(-0.65, 0, 0), w)
		6:      # the whole arm, so that it can be seen from far away
			var s := sin(u * 11.0); _to("armr", Vector3(PI * 0.95, 0, 0.35 + 0.35 * s), k); _to("forer", Vector3(0.05, 0, 0.3 * s), k); _to("head", Vector3(0.1, 0, 0.12 * s), k); _to("body", Vector3(0, 0, -0.06 * s), w)
		_:      # on your knees, up and down
			var d := 0.5 - 0.5 * cos(u * TAU / 1.2); _low(0.5, w); _to("body", Vector3(lerpf(0.1, -1.05, d), 0, 0), w); _to("head", Vector3(lerpf(0.25, -0.2, d), 0, 0), k)
			for i in 2: var n: String = "lr"[i]; var o := i * 2 - 1; _to("arm" + n, Vector3(lerpf(PI * 0.92, 2.5, d), 0, o * 0.22), k); _to("fore" + n, Vector3(0.1, 0, 0), k); _to("leg" + n, Vector3(0.1, 0, o * 0.12), w); _to("shin" + n, Vector3(-1.6, 0, 0), w)

func _dance(k: float, dance: int, dance_t: float) -> void:
	## The floss, Cossack kicks, disco or the chicken: for fun, and to get a friend back up.
	var s := sin(dance_t * 11.0); var b := absf(cos(dance_t * 11.0)); var arms := []; var legs := []      # [left, right]: upper, lower
	match dance:
		0:
			var c := 0.55 * signf(sin(dance_t * 5.5)); _low(0.82 + 0.05 * b, k); _to("body", Vector3(0, 0, -s * 0.2), k); _to("head", Vector3(0, 0, s * 0.2), k)
			for i in 2: arms.append([Vector3(c * (1 - 2 * i), 0, s * 1.0), Vector3(0.05, 0, 0)]); legs.append([Vector3(0.3, 0, s * 0.16), Vector3(-0.5, 0, 0)])
		1:
			var w := smoothstep(-0.5, 0.5, s); _low(0.42 + 0.14 * b, k); _to("body", Vector3(0.12, 0, 0), k); _to("head", Vector3(0.1, 0, s * 0.15), k)
			for i in 2: var o: float = w if i == 0 else 1.0 - w; arms.append([Vector3(1.35, 0, 0.55 - 1.1 * i), Vector3(0.2, 0, 1.2 - 2.4 * i)]); legs.append([Vector3(lerpf(2.0, 1.4, o), 0, (i * 2 - 1) * 0.2), Vector3(lerpf(-2.3, 0.0, o), 0, 0)])
		2:
			var w := smoothstep(-0.6, 0.6, sin(dance_t * 5.5)); _low(0.80 + 0.06 * b, k); _to("body", Vector3(0, lerpf(0.35, -0.3, w), lerpf(0.12, -0.14, w)), k); _to("head", Vector3(0.35 * w, -0.3 * w, 0), k)
			arms = [[Vector3(-0.3, 0, -0.85), Vector3(0.3, 0, 1.5)], [Vector3(lerpf(0.7, 2.95, w), 0, lerpf(-0.55, 0.55, w)), Vector3(0.05, 0, 0)]]
			legs = [[Vector3(0.35, 0, -0.22), Vector3(-0.6, 0, 0)], [Vector3(0.35 + 0.3 * w, 0, 0.3), Vector3(-0.6 - 0.4 * w, 0, 0)]]
		8:      # one joint at a time, and each one stops dead
			var u := dance_t / (Emote.STEP * 2.0); var i := floori(u); var e := smoothstep(0.0, 0.3, u - i); var at := func(l: Array) -> float: return lerpf(l[posmod(i - 1, l.size())], l[posmod(i, l.size())], e)
			_low(0.86 + 0.03 * e, k); _to("body", Vector3(0, at.call([0.0, 0.5, 0.5, 0.0, -0.5, -0.5]), 0), k); _to("head", Vector3(0, at.call([0.6, 0.6, -0.6, -0.6]), 0), k)
			arms = [[Vector3(at.call([1.57, 1.57, 0.0, 0.0]), 0, -0.1), Vector3(at.call([0.0, 1.57, 1.57, 1.57]), 0, 0)], [Vector3(at.call([0.0, 0.0, 1.57, 1.57]), 0, 0.1), Vector3(at.call([1.57, 1.57, 0.0, 1.57]), 0, 0)]]
			legs = [[Vector3(at.call([0.45, 0.0, 0.0, 0.0]), 0, -0.08), Vector3(at.call([-0.8, 0.0, 0.0, 0.0]), 0, 0)], [Vector3(at.call([0.0, 0.0, 0.45, 0.0]), 0, 0.08), Vector3(at.call([0.0, 0.0, -0.8, 0.0]), 0, 0)]]
		9:      # flat on the belly, and a wave goes through you from the head to the feet
			var p := dance_t * 5.5; var w := func(late: float) -> float: return sin(p - late)
			rotation.x = lerpf(rotation.x, -PI * 0.5, k)
			_low(0.88, k); _to("body", Vector3(0.05 + 0.42 * w.call(0.0), 0, 0), k); _to("head", Vector3(0.45 + 0.35 * w.call(-0.8), 0, 0), k)
			for i in 2: var o := i * 2 - 1; arms.append([Vector3(-0.3 - 0.2 * w.call(0.6), 0, o * 0.35), Vector3(0.1, 0, 0)]); legs.append([Vector3(-0.05 - 0.45 * w.call(1.0), 0, o * 0.06), Vector3(-0.35 - 0.4 * w.call(2.2), 0, 0)])
		10:      # knees apart, hair flying
			var f := sin(dance_t * 22.0); var up := smoothstep(0.7, 0.95, sin(dance_t * 1.375)); _low(0.74 + 0.05 * b, k); _to("body", Vector3(lerpf(-0.18 + 0.12 * s, 0.32, up), 0.25, 0.08 * s), k); _to("head", Vector3(lerpf(-0.15 + 0.45 * s, 0.4, up), 0, 0), k)
			arms = [[Vector3(lerpf(0.65, 1.25, up), 0, -0.95), Vector3(0.7 + 0.15 * sin(dance_t * 5.5), 0, 0.2)], [Vector3(0.25 + 0.08 * f, 0, 0.3), Vector3(1.0 + 0.35 * f, 0, -1.15)]]
			legs = [[Vector3(0.75, 0, -0.35), Vector3(-1.05, 0, 0)], [Vector3(0.2 + 0.1 * b, 0, 0.35), Vector3(-0.85, 0, 0)]]
		_:
			var f := sin(dance_t * 22.0); _low(0.68 + 0.08 * b, k); _to("body", Vector3(-0.5, s * 0.4, 0), k); _to("head", Vector3(0.45 + 0.3 * f, 0, 0), k)
			for i in 2: var o := i * 2 - 1; arms.append([Vector3(-0.2, 0, o * (1.05 + 0.5 * f)), Vector3(0, 0, -o * 2.1)]); legs.append([Vector3(1.0, 0, o * 0.25), Vector3(-1.45, 0, 0)])
	for i in 2: var n: String = "lr"[i]; _to("arm" + n, arms[i][0], k); _to("fore" + n, arms[i][1], k); _to("leg" + n, legs[i][0], k); _to("shin" + n, legs[i][1], k)
	if dance == 9: var was := position; rest(0.0, false); position = was.lerp(position, k)

func _sit(k: float) -> void:
	## On a bench, swinging your feet and looking around, until you fall asleep.
	var w := 1.0 - nap; _low(0.62 + sin(t * 1.6) * 0.01, k); _to("body", Vector3(0.06 - 0.16 * nap, 0, 0.1 * nap), k); _to("head", Vector3(-0.55 * nap + sin(t * 1.6) * 0.05, sin(t * 0.6) * 0.45 * w, 0.18 * nap), k)
	for q in [["l", 1.0], ["r", -1.0]]:
		_to("leg" + q[0], Vector3(1.35, 0, 0), k); _to("shin" + q[0], Vector3(-1.3 + sin(t * 2.6) * q[1] * 0.3 * w, 0, 0), k)
		_to("arm" + q[0], Vector3(0.6, 0, -q[1] * 0.08), k); _to("fore" + q[0], Vector3(0.5, 0, 0), k)

const MID := Vector3(0, 1.0, 0)      # you roll around your middle, not around your feet
const SOLID := ["body", "head", "arml", "armr", "forel", "forer", "legl", "legr", "shinl", "shinr"]
## A quarter of a somersault each: flat on the face, over the head, flat on the back, sitting up. Then on the face again.
##               body   head   leg    shin   arm   out   fore
const TUMBLE := [[0.0,  0.35,  0.0,  -0.15,  2.5,  0.7,  0.2],
				[-1.0, -0.6,   1.7,  -1.5,   1.5,  0.3,  0.9],
				[-0.35, -0.3,  1.5,  -0.3,   2.3,  1.0,  0.3],
				[-0.1,  0.3,   1.55, -0.35,  2.9,  0.5,  0.2]]
var tum := 0.0                # how far you have tipped over, on and on while you roll
var tumv := 0.0
var tuck := 0.0               # 0 lying still .. 1 rolling
var dizzy := 0.0              # seconds of stars around your head, once you stop

func tumble(dt: float, speed: float) -> int:
	## Down: head over heels, and never gracefully. When you stop you rock until you are flat on your face.
	## Returns 1 in the moment the face hits the ground, 2 for the back.
	dt = minf(dt, 0.05); var go := speed > 0.4; var was := floori(-(tum + PI * 0.5) / PI)
	if go:
		var a := -tum - PI * 0.5      # hard work until you are over your head, and from there it goes by itself
		tumv = lerpf(tumv, -minf(speed, 4.0) * 2.5 * (1.0 - 0.45 * cos(a - 0.9)), 1.0 - exp(-dt * 10.0)); dizzy = minf(dizzy + dt, 2.5)
	else:
		var flat := -PI * 0.5 + TAU * roundf((tum + PI * 0.5) / TAU); tumv = clampf(tumv + ((flat - tum) * 55.0 - tumv * 5.0) * dt, -9.0, 9.0); dizzy = maxf(dizzy - dt, 0.0)
	tum += tumv * dt; tuck = move_toward(tuck, 1.0 if go else 0.0, dt * 4.0); t += dt
	var ph := fposmod(-tum - PI * 0.5, TAU) / (PI * 0.5); var i := int(ph) % 4; var u := smoothstep(0.0, 1.0, ph - floorf(ph)); var q := []
	for n in 7: q.append(lerpf(TUMBLE[i][n], TUMBLE[(i + 1) % 4][n], u))
	var k := 1.0 - exp(-dt * 16.0); var w := tuck; var kick := sin(tum * 2.0) * 0.45 * w
	_to("body", Vector3(q[0] * w, 0, 0), k); _to("head", Vector3(q[1] * w, 0, sin(t * 7.0) * 0.12 * w), k)
	for e in [["l", 1.0], ["r", -1.0]]:
		_to("arm" + e[0], Vector3(lerpf(0.25, q[4] + kick * e[1], w), 0, -e[1] * lerpf(0.35, q[5], w)), k); _to("fore" + e[0], Vector3(lerpf(0.2, q[6], w), 0, 0), k)
		_to("leg" + e[0], Vector3((q[2] - kick * e[1]) * w, 0, -e[1] * 0.18 * w), k); _to("shin" + e[0], Vector3(lerpf(-0.1, q[3], w), 0, 0), k)
	if not look.is_empty(): _flutter(dt, 0.6 * w, true, 0.0)
	var now := floori(-(tum + PI * 0.5) / PI); return 0 if not go or now <= was else 1 if posmod(now, 2) == 0 else 2

func rest(lift := 0.0, heads := true) -> void:
	## Turned as far as the owner says: around the middle, and with whatever is lowest right on the ground.
	var b := basis; var o := b * MID; var low := INF
	for n in SOLID if heads else SOLID.filter(func(q): return q != "head"):
		var m: MeshInstance3D = parts[n]; var x := Transform3D.IDENTITY; var up: Node3D = m
		while up != self: x = up.transform * x; up = up.get_parent()
		var box := m.mesh.get_aabb(); for c in 8: low = minf(low, (b * (x * box.get_endpoint(c))).y)
	position += Vector3(-o.x, lift - low, -o.z)

func _rise(u: float) -> void:
	## From the back over a crouch to your feet, with a small hop and a fist in the air.
	var flat := 1.0 - smoothstep(0.0, 0.5, u); var low := 1.0 - smoothstep(0.35, 0.7, u); var hop := sin(clampf((u - 0.55) / 0.45, 0.0, 1.0) * PI)
	rotation.x = -PI * 0.5 * flat; rotation.z = 0.0; var o := basis * MID; position += Vector3(-o.x, 0.25 * flat + 0.22 * hop, -o.z)
	if low > 0.0:
		_low(0.5, low); _to("body", Vector3(-0.45 * (1.0 - flat), 0, 0), low)
		for q in ["l", "r"]: _to("leg" + q, Vector3(1.75, 0, 0), low); _to("shin" + q, Vector3(-1.95, 0, 0), low); _to("arm" + q, Vector3(1.5, 0, 0), low)
	if hop > 0.0: _to("armr", Vector3(PI * 0.96, 0, 0.12), smoothstep(0.0, 0.5, hop)); _to("forer", Vector3(0.1, 0, 0), hop)

var wind := 0.0
func _flutter(dt: float, run: float, grounded: bool, vy: float) -> void:
	## Whatever is on your back catches the air.
	wind = lerpf(wind, run if grounded else clampf(run + 0.35 - vy * 0.035, 0.0, 1.25), 1.0 - exp(-dt * 7.0))
	if parts.has("cape"):
		var w := sin(t * (5.0 + 6.0 * wind)) * (0.03 + 0.07 * wind)
		rot("cape", Vector3(-0.10 - 0.95 * wind + w - parts.body.rotation.x, 0, 0)); rot("cape2", Vector3(-0.05 - 0.25 * wind - w * 1.6, 0, 0))
	if parts.has("featherl"):
		var f := sin(t * (2.0 if grounded else 13.0)) * (0.07 if grounded else 0.55) + (0.0 if grounded else 0.35)
		rot("featherl", Vector3(0, -0.45 + 0.2 * f, -f)); rot("featherr", Vector3(0, 0.45 - 0.2 * f, f))
	if parts.has("rotor"): parts.rotor.rotation.y += dt * (3.0 + 9.0 * wind + (0.0 if grounded else 26.0))
	if parts.has("flame"): parts.flame.scale = Vector3(1.0, 1.0 + 0.16 * sin(t * 17.0) + 0.1 * sin(t * 29.0), 1.0); rot("flame", Vector3(0.5 * wind, 0, 0.08 * sin(t * 6.0)))
	if parts.has("balloon"): rot("balloon", Vector3(0.12 + 0.75 * wind + sin(t * 1.3) * 0.05 - parts.body.rotation.x, 0, sin(t * 1.7) * 0.07))

var yaw_was := 0.0; var twist := 0.0
func _hang(dt: float, run: float, grounded: bool, vy: float) -> void:
	## What the people of the story have on them: each piece is a little pendulum, a balloon or a wing. And they blink.
	if dt <= 0.0: return
	wind = lerpf(wind, run if grounded else clampf(run + 0.35 - vy * 0.035, 0.0, 1.25), 1.0 - exp(-dt * 7.0))
	var yaw := global_rotation.y if is_inside_tree() else rotation.y; twist = lerpf(twist, clampf(angle_difference(yaw_was, yaw) / dt, -8.0, 8.0), 1.0 - exp(-dt * 9.0)); yaw_was = yaw
	var lean: float = parts.body.rotation.x
	for q in loose:
		var n: Node3D = q.n
		match q.k:
			"hang":
				var to := Vector2(-wind * q.lift - lean + sin(t * (1.5 + 6.0 * wind) + q.ph) * q.free * (1.0 + 1.5 * wind), -twist * 0.07 * q.side + cos(t * (1.1 + 4.0 * wind) + q.ph * 1.3) * q.free * 0.7)
				if q.front: to.x = maxf(to.x * 0.35, -0.02) + wind * 0.1
				else: to.x = minf(to.x, 0.04)
				q.v += ((to - q.a) * 95.0 * q.soft - q.v * 11.0) * dt; q.a += q.v * dt; q.a.x = maxf(q.a.x, -0.03) if q.front else minf(q.a.x, 0.08)
				n.basis = Basis.from_euler(Vector3(q.a.x, 0, q.a.y)) * q.rest
			"knee": n.basis = Basis(Vector3.RIGHT, maxf((parts[q.leg].rotation.x - lean) * q.much, 0.0)) * q.rest
			"float": n.position = q.home + Vector3.UP * sin(t * q.hz + q.ph) * q.bob; if q.spin != 0.0: n.basis = Basis(Vector3.UP, t * q.spin) * q.rest
			"beat": n.basis = q.rest * Basis((q.axis as Vector3).normalized(), sin(t * q.hz * (1.0 + wind * q.run) + q.ph) * q.by * (1.0 + wind * q.run))
	lids.next -= dt; if lids.next <= 0.0: lids.shut = 0.15; lids.one = lids.winks and randf() < 0.4; lids.next = randf_range(1.8, 5.5); if lids.one: lids.shut = 0.45
	lids.shut -= dt; for s in ["eyel", "eyer"]: if parts.has(s): parts[s].scale.y = 0.14 if lids.shut > 0.0 and (s == "eyer" or not lids.one) else lids.open
	if parts.has("mouth"): parts.mouth.scale.y = lerpf(parts.mouth.scale.y, 1.0 + (1.6 * absf(sin(t * 11.0)) if who != "" and Game.ui != null and Game.ui.talk.says(who) else 0.0), 1.0 - exp(-dt * 22.0))

var under := false             # below the surface, with room above and below
var tilt := 0.0
func _afloat(dt: float, speed: float, aim: float, side: float) -> void:
	## Front crawl when moving, treading water when not. Blends over the walking pose already set.
	crawl = move_toward(crawl, 1.0 if swim and speed > 1.6 and not busy else 0.0, dt * 3.2)
	var f := smoothstep(0.0, 1.0, float_k); var c := smoothstep(0.0, 1.0, crawl) * f; var was := stroke
	stroke += dt * lerpf(2.6, 4.2 + speed * 0.42, c); var s := sin(stroke)
	# lie forward around the hips, just under the surface
	rotation.x = (-1.36 + tilt) * c; position = Basis(Vector3.UP, rotation.y) * Vector3(0, 0.80, 0.86) * c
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
	if under:
		if randf() < dt * (3.0 + speed): Fx.p(global_position + Vector3.UP * 1.2 + Fx.rv() * 0.5, Vector3(randf_range(-0.4, 0.4), randf_range(1.5, 3.0), randf_range(-0.4, 0.4)), Color(0.8, 0.97, 1.0, 0.8), 1.4, randf_range(0.06, 0.16), 0.05)
		return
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

func bulk() -> float:
	## How big it looks: between its height and its longest side, in metres. Standing still, whatever its limbs are doing.
	var all := AABB(); var first := true
	for n in parts:
		var q = parts[n]; if not q is MeshInstance3D or q.mesh == null: continue
		var at := Vector3.ZERO; var o: Node = q
		while o != null and o != self: at += o.position; o = o.get_parent()
		var b: AABB = q.mesh.get_aabb(); b.position += at; all = b if first else all.merge(b); first = false
	return sqrt(all.size.y * maxf(all.size.x, all.size.z)) * k

func fx(flash: float, aura: Color, tint := Color.WHITE) -> void:
	mat.set_shader_parameter("flash", flash * 0.85); mat.set_shader_parameter("aura", aura); mat.set_shader_parameter("tint", tint)
