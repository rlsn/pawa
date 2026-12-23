class_name Boss
extends Enemy
## World bosses. The host schedules attacks out of a few replicated primitives
## (telegraphed blasts, line eruptions, shock rings, real module casts, summons).

const INFO := {
	"oldgrowth": {"hp": 3000, "r": 3.0, "h": 4.2, "sp": 4.5}, "abszero": {"hp": 2900, "r": 3.0, "h": 6.5, "sp": 7.0},
	"gridlock": {"hp": 3400, "r": 2.2, "h": 0.5, "sp": 21.0}, "meltdown": {"hp": 3200, "r": 3.6, "h": 3.4, "sp": 0.0},
	"hermit": {"hp": 3400, "r": 3.6, "h": 3.6, "sp": 5.0}, "algorithm": {"hp": 5200, "r": 3.6, "h": 9.0, "sp": 6.0},
}

class Part extends Enemy:
	var own: Boss
	func _process(_d: float) -> void: pass
	func armor_at(p: Vector3) -> float: return own.armor_at(p)
	func reflects(p, at: Vector3) -> bool: return own.reflects(p, at)

var arena := Vector3.ZERO
var arena_r := 58.0
var bt := 0.0                  # time alive
var act_cd := 3.0
var queue: Array = []          # [time, Callable]
var last_act := ""
var phase := 1
var away := 0.0
var segs: Array = []           # gridlock cars
var trail: PackedVector3Array = PackedVector3Array()
var root := Node3D.new()
var nodes := {}
var shell_t := 0.0             # hermit hides, reflecting shots
var mode := ""
var mode_t := 0.0
var goal := Vector3.ZERO
var hop := 0.0
var parts_e: Array = []
var intro := 2.2
var casting := -1              # which of the three builds is being used
var cast_t := 0.0
var since_sig := 0
var rammed := false; var ram_t := 0.0      # the charge can hit you once
var bump_cd := 0.0
var cross := 0.0               # gridlock: seconds until the announced breach is over
var p2_t := 99.0               # how long ago the second phase began, by the host's own reports
var saved := {}                # what the old host knew about this fight
var crew_t := 0.0; var fewer := 0
var shown_only := false        # standing in the museum

static func make(_t: String) -> Boss: return Boss.new()

func setup(id: int, t: String, p: Vector3, lv: float, _el: int, _dk: Array) -> void:
	eid = id; type = t; level = lv; boss = true; deck = _dk
	var inf: Dictionary = INFO[t]
	def = {"n": Geo.BOSS_NAME[t], "ai": "boss", "sp": inf.sp, "rng": [0, 99], "gold": 0, "rig": ["", "8a8f9c"], "split": false}
	rad = inf.r; half = inf.h; flying = t in ["abszero", "algorithm", "gridlock"]
	party = Enemies.I.party_in; hr = rad
	maxhp = inf.hp * (1.0 + 0.7 * Game.tier()) * crowd(party); hp = maxhp
	dm = 0.85 * (1.0 + 0.14 * Game.tier())
	arena = p; home = p; position = p; net_pos = p; last_pos = p
	for a in Geo.ARENAS: if a.boss == t: arena_r = a.r
	power = Power.new({"name": "", "rar": 0, "shuffle": false, "casts": 1, "delay": 0.1, "rech": 0.1, "mana": 99999, "regen": 9999, "cap": 16, "spread": 2.0, "always": "", "affix": {}}, [])
	_model()
	if t != "gridlock": _hitbox(rad, half)
	Fx.shell(center(), 14.0, rig.glow, 0.8); Fx.shell(p + Vector3.UP, 40.0, rig.glow, 1.2, true)
	Sfx.at("roar", p, 6.0)
	Fx.I.add_shake(0.9)

func _model() -> void:
	rig = Rig.new(); rig.mat = ShaderMaterial.new(); rig.mat.shader = load("res://shaders/actor.gdshader"); rig.plan = "boss"
	add_child(rig); rig.add_child(root)
	call("_mk_" + type)
	rig.mat.set_shader_parameter("glow_col", rig.glow)

func exhibit(t: String) -> void:
	## Only the body, for the museum: no hitboxes, no roar, no fight.
	type = t; boss = true; shown_only = true; intro = 0.0; rad = INFO[t].r; half = INFO[t].h; _model()
	if t == "gridlock":           # the convoy chases its own tail
		nodes.body.position = Vector3(6.0, 0, 0)
		for i in segs.size(): var a := (i + 1) * 0.86; segs[i].visible = i < 6; segs[i].position = Vector3(cos(a), 0, sin(a)) * 6.0; segs[i].rotation.y = -a

func _n(n: String, m: Mk, pos := Vector3.ZERO, par: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = m.mesh(); mi.material_override = rig.mat; mi.position = pos
	(par if par else root).add_child(mi); nodes[n] = mi
	return mi

const GL := Color(1, 1, 1, 0)

# ------------------------------------------------------------------ bodies
func _mk_oldgrowth() -> void:
	rig.glow = Color("b8ff4a")
	var bark := Color("5f4433"); var leaf := Color("4fa04a")
	var m := Mk.new()
	m.ball(Vector3(0, 0, 0), Vector3(2.1, 2.0, 3.6), bark, 9, 7, 0.07); m.ball(Vector3(0, 1.3, 1.2), Vector3(1.9, 1.3, 2.2), leaf, 8, 6, 0.09); m.ball(Vector3(0, 1.5, -1.2), Vector3(1.6, 1.1, 1.6), leaf.lightened(0.1), 8, 6, 0.09)
	for k in 5: m.at(Vector3(sin(k * 2.0) * 1.9, 0.2, -2.0 + k * 0.9)); m.ball(Vector3.ZERO, Vector3.ONE * 0.28, GL, 5, 4)
	var b := _n("body", m, Vector3(0, 5.2, 0))
	var h := Mk.new()
	h.at(Vector3(0, 0.6, 0.6), Vector3(-0.7, 0, 0)); h.cyl(Vector3.ZERO, 1.0, 0.7, 2.6, bark, 8); h.at(); h.box(Vector3(0, 1.6, -0.9), Vector3(1.3, 1.2, 1.9), bark.lightened(0.06), 0.8); h.box(Vector3(0, 1.3, -2.0), Vector3(0.8, 0.8, 0.8), bark.darkened(0.2), 0.9)
	for s in [-1, 1]:
		h.at(); h.box(Vector3(s * 0.62, 1.85, -1.2), Vector3(0.16, 0.3, 0.42), GL)
		var p := Vector3(s * 0.5, 2.2, -0.5); var ang := 0.35
		for k in 4:
			h.at(p, Vector3(-0.25, 0, -s * ang)); h.cyl(Vector3(0, 0.9, 0), 0.26 - k * 0.05, 0.2 - k * 0.04, 1.9, bark.lightened(0.12), 5)
			h.at(p + Vector3(s * 0.2, 0.9, 0), Vector3(-0.5, 0, s * 0.8 - s * k * 0.4)); h.cyl(Vector3(0, 0.6, 0), 0.13, 0.03, 1.4, bark.lightened(0.12), 4)
			p += Vector3(sin(ang) * s * 1.8, cos(ang) * 1.8, 0.35); ang += 0.28
			h.at(p); h.ball(Vector3.ZERO, Vector3(0.9, 0.6, 0.9) * (0.7 + k * 0.18), leaf.lightened(k * 0.06), 6, 4, 0.1)
	_n("head", h, Vector3(0, 0.8, -2.8), b)
	for q in 4:
		var l := Mk.new(); l.cyl(Vector3(0, -1.2, 0), 0.5, 0.75, 2.6, bark, 7); l.cyl(Vector3(0, -3.4, 0), 0.42, 0.42, 2.2, bark.darkened(0.1), 7); l.cyl(Vector3(0, -4.7, 0), 0.9, 0.5, 0.7, bark.darkened(0.25), 7)
		_n("leg%d" % q, l, Vector3(1.3 if q % 2 else -1.3, -0.2, -2.0 if q < 2 else 2.0), b)

func _mk_abszero() -> void:
	rig.glow = Color("7fe8ff")
	var m := Mk.new()
	m.cyl(Vector3(0, 1.6, 0), 2.0, 0.0, 3.2, GL, 6); m.cyl(Vector3(0, -1.6, 0), 0.0, 2.0, 3.2, GL, 6)
	m.box(Vector3(0, 0, -1.9), Vector3(2.0, 1.2, 0.3), Color("f0f4fa")); m.box(Vector3(0, 0, -2.08), Vector3(1.6, 0.8, 0.06), Color("14202e")); m.box(Vector3(-0.4, 0, -2.13), Vector3(0.4, 0.1, 0.04), GL); m.box(Vector3(0.1, 0, -2.13), Vector3(0.1, 0.5, 0.04), GL); m.box(Vector3(0.45, 0, -2.13), Vector3(0.3, 0.5, 0.04), GL)
	_n("body", m, Vector3(0, half, 0))
	for r in 2:
		var g := Mk.new(); g.torus(Vector3.ZERO, 3.4 + r * 1.0, 0.16, Color("dfeaf5"), 28, 5)
		for k in 6: g.at(Vector3(cos(k * TAU / 6) * (3.4 + r), 0, sin(k * TAU / 6) * (3.4 + r)), Vector3(0, -k * TAU / 6, 0)); g.box(Vector3.ZERO, Vector3(0.5, 0.5, 0.8), Color("9db4cc"))
		_n("ring%d" % r, g, Vector3(0, half, 0))
	for k in 8:
		var s := Mk.new(); s.cyl(Vector3(0, 0.8, 0), 0.45, 0.0, 1.6, Color("c8f2ff"), 5); s.cyl(Vector3(0, -0.8, 0), 0.0, 0.45, 1.6, Color("a5dcf5"), 5)
		_n("sh%d" % k, s)

func _mk_gridlock() -> void:
	rig.glow = Color("ffdf5c")
	var m := Mk.new()          # the head is a semi truck with teeth
	m.box(Vector3(0, 1.4, 0), Vector3(3.4, 3.0, 4.2), Color("d8342e")); m.box(Vector3(0, 3.3, 0.6), Vector3(3.0, 1.4, 2.6), Color("20283a"), 0.85); m.box(Vector3(0, 0.6, -2.6), Vector3(3.6, 1.0, 1.4), Color("b8bfcc"))
	for k in 6: m.at(Vector3(-1.4 + k * 0.56, 0.2, -3.2), Vector3(PI, 0, 0)); m.cyl(Vector3.ZERO, 0.24, 0.0, 1.0, Color("f5f0e0"), 4); m.at(Vector3(-1.4 + k * 0.56, 1.35, -2.9), Vector3(-PI / 2, 0, 0)); m.cyl(Vector3.ZERO, 0.2, 0.0, 0.8, Color("f5f0e0"), 4)
	m.at()
	for s in [-1, 1]: m.box(Vector3(s * 1.15, 2.1, -2.15), Vector3(0.7, 0.6, 0.15), GL); m.cyl(Vector3(s * 1.5, 4.4, 1.6), 0.2, 0.2, 2.6, Color("c8ced8"), 8)
	_n("body", m)
	var cols := [Color("4a7de8"), Color("ffc93d"), Color("3fb58a"), Color("8a6ae0"), Color("f2f2f2"), Color("ff8a3d")]
	for i in 15:
		var s := Mk.new(); var c: Color = cols[i % 6]; var sc := 1.0 if i < 11 else 0.8
		if i % 5 == 3: s.box(Vector3(0, 1.4, 0), Vector3(2.6, 2.8, 5.0) * sc, Color("ffb52e")); s.box(Vector3(0, 2.0, 0), Vector3(2.7, 0.8, 4.4) * sc, Color("20283a"))
		else: s.box(Vector3(0, 0.7, 0), Vector3(2.5, 1.1, 4.6) * sc, c); s.box(Vector3(0, 1.6, 0.1), Vector3(2.2, 0.9, 2.6) * sc, Color("20283a"), 0.8)
		for q in [-1, 1]: s.box(Vector3(q * 0.9, 0.8, 2.35) * sc, Vector3(0.5, 0.3, 0.08), GL)
		for q in [[-1.2, -1.5], [1.2, -1.5], [-1.2, 1.5], [1.2, 1.5]]: s.at(Vector3(q[0], 0.3, q[1]) * sc, Vector3(0, 0, PI / 2)); s.cyl(Vector3.ZERO, 0.5, 0.5, 0.4, Color("1b1b22"), 8)
		var n := _n("seg%d" % i, s); n.top_level = not shown_only; segs.append(n)
	if shown_only: return
	for i in 16:
		var p := Part.new(); p.own = self; p.eid = eid; p.type = type; p.boss = true; p.rad = 1.9; p.half = 1.2; p.def = def; p.rig = rig
		add_child(p); p.top_level = true; p._hitbox(1.9, 1.2); parts_e.append(p)
		if i > 0: Enemies.I.list.append(p)
	trail.append(position)

func _mk_meltdown() -> void:
	rig.glow = Color("eaff3a")
	var m := Mk.new()
	m.ball(Vector3(0, 0, 0), Vector3(3.7, 3.3, 3.7), Color("7fcf2f"), 13, 9, 0.02)
	for s in [-1.1, 1.1]: m.ball(Vector3(s, 1.0, -3.15), Vector3(0.55, 0.75, 0.35), GL, 7, 5)
	m.box(Vector3(0, -0.4, -3.45), Vector3(2.0, 0.35, 0.3), Color("20300a"))
	m.at(Vector3(0.8, 3.1, 0.4), Vector3(0.15, 0, -0.2)); m.cyl(Vector3.ZERO, 1.7, 1.1, 1.8, Color("b9b6a8"), 12); m.cyl(Vector3(0, 0.95, 0), 1.0, 1.0, 0.1, GL, 12)
	m.at(Vector3(-1.9, 2.3, 0.6), Vector3(0.3, 0.4, 0.5)); m.cyl(Vector3.ZERO, 0.5, 0.5, 1.6, Color("e8c93a"), 9); m.cyl(Vector3.ZERO, 0.54, 0.54, 0.3, Color("22242c"), 9)
	m.at(Vector3(2.4, 0.4, -1.8), Vector3(0.5, 0.2, -0.6)); m.box(Vector3.ZERO, Vector3(1.1, 1.1, 0.12), Color("ffd23f")); m.ball(Vector3(0, 0, -0.1), Vector3(0.25, 0.25, 0.1), Color("22242c"), 6, 4)
	_n("body", m, Vector3(0, half, 0))

func _mk_hermit() -> void:
	rig.glow = Color("ffe27a")
	var c := Color("ff6a4a"); var c2 := Color("ffb08a")
	var m := Mk.new()
	m.ball(Vector3(0, 0, 0), Vector3(3.6, 1.7, 2.8), c, 10, 7, 0.03); m.box(Vector3(0, -0.4, -2.5), Vector3(2.4, 0.7, 0.8), c2)
	for s in [-0.8, 0.8]: m.cyl(Vector3(s, 1.9, -2.1), 0.16, 0.13, 1.6, c, 6); m.ball(Vector3(s, 2.9, -2.1), Vector3.ONE * 0.42, Color.WHITE, 8, 6); m.ball(Vector3(s, 2.9, -2.45), Vector3.ONE * 0.2, Color("1a1020"), 6, 4)
	var b := _n("body", m, Vector3(0, 2.8, 0))
	var s := Mk.new()          # the cruise ship
	s.box(Vector3(0, 1.0, 0.6), Vector3(4.4, 2.4, 11.0), Color("f7f9ff"), 1.15); s.box(Vector3(0, 0.15, 0.6), Vector3(4.2, 0.7, 10.6), Color("2b4a8a")); s.at(Vector3(0, 1.0, -5.4), Vector3(0, PI / 4, 0)); s.box(Vector3.ZERO, Vector3(3.2, 2.4, 3.2), Color("f7f9ff"), 1.1); s.at()
	for k in 3: s.box(Vector3(0, 2.9 + k * 1.1, 1.0 + k * 0.4), Vector3(4.0 - k * 0.5, 1.0, 8.0 - k * 1.4), Color("eef2fb")); s.box(Vector3(0, 2.95 + k * 1.1, 1.0 + k * 0.4), Vector3(4.1 - k * 0.5, 0.35, 7.6 - k * 1.4), GL)
	for k in 2: s.at(Vector3(0, 6.9, 0.8 + k * 2.2), Vector3(0.18, 0, 0)); s.cyl(Vector3.ZERO, 0.75, 0.65, 2.2, Color("e8463a"), 10); s.cyl(Vector3(0, 0.8, 0), 0.7, 0.68, 0.5, Color("22242c"), 10)
	for q in 4:
		for d in [-1, 1]: s.at(Vector3(d * 2.6, 2.3, -2.0 + q * 1.9)); s.box(Vector3.ZERO, Vector3(0.6, 0.5, 1.4), Color("ff9040"))
	_n("ship", s, Vector3(0, 1.0, 0.8), b)
	for q in 6:
		var d := 1 if q % 2 else -1
		var l := Mk.new(); l.at(Vector3.ZERO, Vector3(0, 0, -d * 1.0)); l.box(Vector3(0, 1.2, 0), Vector3(0.55, 2.6, 0.6), c); l.at(Vector3(d * 2.1, 1.3, 0), Vector3(0, 0, d * 0.25)); l.box(Vector3(0, -2.0, 0), Vector3(0.45, 4.2, 0.5), c2, 1.7)
		_n("leg%d" % q, l, Vector3(d * 2.4, 0.2, -1.2 + (q / 2) * 1.5), b)
	for d in [-1, 1]:
		var a := Mk.new(); a.box(Vector3(d * 0.4, 0, -1.4), Vector3(0.7, 0.7, 2.8), c); a.box(Vector3(d * 0.7, 0, -4.0), Vector3(1.1, 1.8, 3.0), c, 0.8); a.box(Vector3(-d * 0.5, 0, -3.9), Vector3(0.6, 1.2, 2.4), c2, 0.8)
		_n("claw" + ("l" if d < 0 else "r"), a, Vector3(d * 2.8, 0.2, -1.8), b)

func _mk_algorithm() -> void:
	rig.glow = Color("ff3d9a")
	var m := Mk.new()
	m.box(Vector3.ZERO, Vector3(4.6, 6.4, 4.6), Color("141626")); 
	for a in 4:
		m.at(Vector3.ZERO, Vector3(0, a * PI / 2, 0))
		for i in 3:
			for j in 4: 
				if a == 0 and j in [1, 2]: continue
				m.box(Vector3(-1.4 + i * 1.4, -2.3 + j * 1.55, -2.34), Vector3(1.22, 1.36, 0.1), GL if (i * 3 + j * 5 + a) % 3 == 0 else [Color("2ec8e8"), Color("ffd23f"), Color("7a5cff"), Color("39d98a")][(i + j * 2 + a) % 4])
	m.at(); m.ball(Vector3(0, 0, -2.2), Vector3(1.9, 1.3, 0.5), Color("f7f4ff"), 12, 8)
	_n("body", m, Vector3(0, half, 0))
	var e := Mk.new(); e.ball(Vector3.ZERO, Vector3(0.72, 0.9, 0.3), GL, 10, 7); e.ball(Vector3(0, 0, -0.22), Vector3(0.3, 0.42, 0.16), Color("10061a"), 8, 6)
	_n("eye", e, Vector3(0, 0, -2.6), nodes.body)
	for k in 10:
		var s := Mk.new(); s.box(Vector3.ZERO, Vector3(1.7, 1.1, 0.12), Color("1a1c2e")); s.box(Vector3(0, 0, -0.08), Vector3(1.5, 0.9, 0.04), GL if k % 2 else Color("2ec8e8"))
		_n("scr%d" % k, s)

# ------------------------------------------------------------------ visuals (all clients)
func visuals(dt: float) -> void:
	bt += dt
	intro = maxf(intro - dt, 0.0); cast_t = maxf(cast_t - dt, 0.0); if cast_t <= 0.0: casting = -1
	var mv := position - last_pos; last_pos = position
	spd = lerpf(spd, mv.length() / maxf(dt, 0.001), 1.0 - exp(-dt * 8.0))
	rig.rotation.y = yaw
	if Net.is_host and type != "gridlock" and not shown_only: rig.position = smooth.at(position) - position
	rig.atk = move_toward(rig.atk, 0.0, dt * 1.8)
	shell_t = maxf(shell_t - dt, 0.0)
	var a := Color(rig.glow, 0.25 if phase == 1 else 0.6)
	if winding or mode == "charge": a = Color(1, 0.2, 0.25, 0.9)
	elif st & 1: a = Color(1.0, 0.45, 0.1, 0.8)
	if not shown_only: _contact(dt, position - mv)
	rig.fx(flash * 0.16, a, Color(0.6, 0.85, 1.1) if frozen else Color.WHITE)
	root.scale = Vector3.ONE * maxf(1.0 - pow(intro / 2.2, 2.0), 0.02)
	var g := clampf(spd / 6.0, 0, 1); var t := bt; var B: Node3D = nodes.body
	match type:
		"oldgrowth":
			rig.spin += dt * (1.5 + spd * 0.45); var s := sin(rig.spin)
			B.position.y = 5.2 + absf(cos(rig.spin)) * 0.25 * g - rig.atk * 0.6
			for q in 4: nodes["leg%d" % q].rotation.x = (s if q in [0, 3] else -s) * 0.5 * g + (-0.5 * rig.atk if q < 2 else 0.0)
			nodes.head.rotation = Vector3(sin(t * 0.8) * 0.08 - rig.atk * 0.7, sin(t * 0.5) * 0.2, 0)
		"abszero":
			B.position.y = half + sin(t * 1.3) * 0.5; B.rotation.z = sin(t) * 0.06
			nodes.ring0.rotation = Vector3(t * 0.7, t * 0.4, 0); nodes.ring1.rotation = Vector3(0, -t * 0.5, t * 0.6); nodes.ring0.position.y = B.position.y; nodes.ring1.position.y = B.position.y
			for k in 8:
				var an := t * (0.9 + phase * 0.5) + k * TAU / 8; var rr := 6.0 + sin(t * 1.7 + k) * 0.8 + rig.atk * 3.0
				nodes["sh%d" % k].position = Vector3(cos(an) * rr, B.position.y + sin(t * 2 + k * 1.3) * 1.2, sin(an) * rr); nodes["sh%d" % k].rotation = Vector3(t, an, 0)
		"gridlock": if not shown_only: _snake()
		"meltdown":
			var q := sin(t * 3.0) * 0.05 + hop * 0.25 - rig.atk * 0.22; var sz := 1.0 if phase == 1 else 0.82
			B.scale = Vector3(1 - q * 0.6, 1 + q, 1 - q * 0.6) * sz; B.position.y = half * sz * (1 + q * 0.5)
			if randf() < 0.3 and not shown_only: Fx.p(center() + Vector3(randf_range(-2, 2), 3, randf_range(-2, 2)), Vector3(0, 4, 0), Color("c8ff4a"), 1.2, 0.5, 1.6, 0.0, 0.5, 0.2, 0.0, 2.0)
		"hermit":
			rig.spin += dt * (2.0 + spd * 1.2)
			var hide := smoothstep(0.0, 0.4, shell_t)
			B.position.y = lerpf(2.8 + sin(t * 1.5) * 0.12, 0.3, hide)
			for q in 6:
				var ph := rig.spin + (0.0 if q in [0, 3, 4] else PI)
				nodes["leg%d" % q].rotation = Vector3(0, sin(ph) * 0.3 * g, maxf(cos(ph), 0) * 0.25 * g * (1 if q % 2 else -1)); nodes["leg%d" % q].scale = Vector3.ONE * lerpf(1, 0.35, hide)
			nodes.clawl.rotation = Vector3(sin(t * 1.4) * 0.1 + rig.atk * 1.0, 0.35, 0); nodes.clawr.rotation = Vector3(cos(t * 1.4) * 0.1 + rig.atk * 1.0, -0.35, 0)
		"algorithm":
			B.position.y = half + sin(t * 0.9) * 0.6; B.rotation = Vector3(0, sin(t * 0.4) * 0.12, sin(t * 0.7) * 0.03)
			var pl: Node3D = Game.player
			if pl: var o := B.to_local(pl.center()).normalized(); nodes.eye.position = Vector3(o.x * 0.8, o.y * 0.5, -2.6)
			for k in 10:
				var an := t * 0.5 * (1 if k % 2 else -1) + k * TAU / 10; var rr := 5.2 + (k % 3) * 1.1 + rig.atk * 2.0
				var n: Node3D = nodes["scr%d" % k]; n.position = Vector3(cos(an) * rr, half + sin(t * 1.1 + k) * 2.4, sin(an) * rr); n.rotation = Vector3(0, -an - PI / 2, 0)

func _snake() -> void:
	# every client rebuilds the convoy from the head's path, so only the head is replicated
	var hp3 := global_position
	if trail[0].distance_to(hp3) > 0.6: trail.insert(0, hp3); if trail.size() > 260: trail.resize(260)
	var dirv := (trail[0] - trail[mini(3, trail.size() - 1)])
	if dirv.length() > 0.2: rig.basis = Combat._look(dirv)
	var want := 4.6; var acc := 0.0; var idx := 0; var prev := hp3
	for i in range(1, trail.size()):
		var q := trail[i]; var d := prev.distance_to(q)
		while acc + d >= want and idx < segs.size():
			var p := prev.lerp(q, (want - acc) / maxf(d, 0.001))
			var s: Node3D = segs[idx]
			var f: float = parts_e[idx + 1].flash; parts_e[idx + 1].flash = move_toward(f, 0.0, get_process_delta_time() * 7.0)
			s.global_position = p; s.global_basis = Combat._look(prev - q).scaled(Vector3.ONE * (1.0 + f * 0.13)); parts_e[idx + 1].global_position = p - Vector3.UP * 0.4
			idx += 1; want += 4.7 if idx < 11 else 3.8
		acc += d; prev = q
	while idx < segs.size(): segs[idx].global_position = trail[-1] + Vector3.DOWN * 9; parts_e[idx + 1].global_position = trail[-1] + Vector3.DOWN * 9; idx += 1
	parts_e[0].global_position = hp3

func _contact(dt: float, was: Vector3) -> void:
	## Being run over is judged by the one who is run over, like every other hit.
	bump_cd = maxf(bump_cd - dt, 0.0)
	var pl: Node3D = Game.player
	if pl == null or pl.down: return
	if type == "gridlock":
		if bump_cd > 0.0 or intro > 0.0: return
		for q in parts_e:
			var o: Vector3 = pl.center() - q.global_position
			if (o - Vector3.UP).length() < 2.7: bump_cd = 0.8; pl.hurt(14.0 * dm, 0, o.normalized() * 14.0 + Vector3.UP * 8.0, self); return
	elif ram_t > 0.0:
		if mode != "charge": ram_t -= dt
		var a := Vector2(was.x, was.z); var b := Vector2(position.x, position.z); var p := Vector2(pl.global_position.x, pl.global_position.z)
		if rammed or absf(pl.global_position.y - position.y) > half + 2.5 or Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) > ram_w(): return
		rammed = true
		pl.hurt(30.0 * dm, 0, Vector3(-sin(yaw), 0, -cos(yaw)) * 18.0 + Vector3.UP * 13.0, self)

func ram_w() -> float: return rad + 1.0      # what the red lane shows is what hits

func center() -> Vector3:
	return global_position + Vector3.UP * half

func reflects(p, at: Vector3) -> bool:
	if type == "hermit" and shell_t > 0.0:
		Fx.sparks(at, Color.WHITE, 8, 10.0); Sfx.at("bounce", at, -6.0)
		if bump_cd <= 0.0: bump_cd = 0.5; Fx.number(at, 0.0, Color("ffe27a"), false, Loc.t("REFLECTED"))
		return true
	return false

func armor_at(_p: Vector3) -> float:
	return 0.12 if shell_t > 0.0 else 1.0

func on_act(n: String, args: Array) -> void:
	rig.atk = 1.0
	match n:
		"build": casting = args[0]; cast_t = args[1]; Fx.shell(center(), rad * 3.4, Mods.RARITY_COLOR[5] if casting == 0 else rig.glow, 0.7); Sfx.at("wind", position, 0.0)
		"shell": shell_t = args[0]
		"mode":
			mode = args[0]
			if mode == "charge": rammed = false; ram_t = 0.25
		"burst": Fx.debris(args[0], Color("7a5a40"), 16, 11.0); Fx.shell(args[0], 4.5, rig.glow, 0.35, true); Fx.smoke(args[0], Color(0.5, 0.46, 0.42), 6, 1.6); Sfx.at("boom", args[0], -4.0)
		"phase":
			phase = args[0]; p2_t = 0.0; Fx.shell(center(), 24.0, rig.glow, 0.9); Fx.I.add_shake(1.0); Sfx.at("roar", position, 4.0); Game.toast(Loc.t(args[1]), rig.glow)
		"roar": Sfx.at("roar", position, 2.0)
		"horn": Sfx.at("horn", position, 4.0)

# ------------------------------------------------------------------ attacks (host)
func sched(delay: float, f: Callable) -> void: queue.append([bt + delay, f])
func _act(n: String, args := []) -> void: Net.cast_all("bact", [eid, n, args])
func _tele(p: Vector3, r: float, d: float, dmg: float, el := 0) -> void: Net.cast_all("tele", [eid, p, r, d, dmg, el])
func _line(p: Vector3, dir: Vector3, l: float, w: float, d: float, dmg: float, el := 0) -> void: Net.cast_all("line", [eid, p, dir.normalized(), l, w, d, dmg, el])
func _ring(p: Vector3, r: float, sp: float, dmg: float, el := 0) -> void: Net.cast_all("ring", [eid, p, r, sp, dmg, el])
func _zone(k: String, p: Vector3, r: float, ttl: float, dmg: float) -> void: Net.cast_all("ezone", [eid, k, p, r, ttl, dmg])
func _cast(slots: Array, from: Vector3, dir: Vector3) -> void:
	power.pot.cap = maxi(slots.size(), 1); power.set_slots(slots); power.mana = 99999
	var tree := power.cast()
	if not tree.is_empty(): Net.cast_all("ecast", [eid, tree, from, dir.normalized(), randi()])

func _gnd(p: Vector3) -> Vector3: return Vector3(p.x, World.I.height(p.x, p.z) + (0.15 if type == "algorithm" else 0.0), p.z)
func _alive() -> Array: return Game.players().filter(func(p): return not p.down and p.global_position.distance_to(arena) < arena_r + 60.0)

func host_tick(dt: float) -> void:
	for n in ["burn", "tox", "wet", "oil", "frz"]: set(n, maxf(get(n) - dt, 0.0))
	chill = maxf(chill - dt * 0.08, 0.0)
	if burn > 0.0: hp -= burn_dps * dt
	else: burn_dps = 0.0
	if tox > 0.0: hp -= tox_dps * dt
	else: tox_dps = 0.0
	st = (1 if burn > 0 else 0) | (2 if chill > 0.05 else 0) | (8 if tox > 0 else 0) | (16 if wet > 0 else 0)
	frozen = frz > 0.0; hpf = clampf(hp / maxhp, 0, 1)
	if hp <= 0.0: Enemies.I.kill(self, burn_by if burn > 0.0 else tox_by); return
	if intro > 0.0: return
	var al := _alive()
	crew_t -= dt
	if crew_t <= 0.0: crew_t = 1.0; _crew()
	away = 0.0 if not al.is_empty() else away + dt
	if away > (2.5 if Game.players().all(func(p): return p.down) else 7.0): Enemies.I.despawn(self); return      # a wipe ends it at once, so the rematch can start
	var i := 0
	while i < queue.size():
		if queue[i][0] <= bt: var f: Callable = queue[i][1]; queue.remove_at(i); f.call()
		else: i += 1
	if al.is_empty(): return
	target = al[0]
	for p in al: if p.global_position.distance_to(position) < target.global_position.distance_to(position): target = p
	if phase == 1 and hpf < 0.55:
		_act("phase", [2, {"oldgrowth": "OLD GROWTH calls the forest", "abszero": "ABSOLUTE ZERO opens every window", "gridlock": "THE GRIDLOCK: rush hour begins", "meltdown": "MELTDOWN is no longer contained", "hermit": "HERMIT CRUISE sounds the horn", "algorithm": "THE ALGORITHM has optimised itself"}[type]])
		act_cd = 2.0; _phase2()
	_move(dt * (0.4 if frozen else 1.0))
	act_cd -= dt * (0.5 if frozen else 1.0)
	if act_cd <= 0.0:
		var pool: Array = {"oldgrowth": ["roots", "stomp", "seeds", "charge"], "abszero": ["spiral", "pillars", "lances", "nova"], "gridlock": ["tires", "horn", "breach"], "meltdown": ["hop", "spew", "beams", "hop"],
			"hermit": ["slam", "boats", "spin", "hide", "scuttle"], "algorithm": ["mirror", "ads", "grid", "mark", "recommend", "mirror"]}[type]
		since_sig += 1
		if deck.size() == 3 and hop <= 0.0 and shell_t <= 0.0 and not last_act.begins_with("build") and randf() < 0.6:
			var k := 0 if since_sig >= 4 or randf() < 0.45 else 1 + randi() % 2
			if k == 0: since_sig = 0
			last_act = "build%d" % k; act_cd = _build(k) * (1.0 if phase == 1 else 0.8); return
		var a: String = pool[randi() % pool.size()]
		if a == last_act: a = pool[randi() % pool.size()]
		last_act = a
		act_cd = call("_a_" + a) * (1.0 if phase == 1 else 0.72)

func _crew() -> void:
	## Everyone who fights here shares the reward, and the health bar follows the number of fighters.
	var n := 0
	for p in Game.players():
		var d: float = p.global_position.distance_to(arena)
		if d < arena_r + 60.0: n += 1
		if d < arena_r + 8.0 and not p.down: credit.get_or_add(p.pid, 0.0)
	n = maxi(n, 1); fewer = fewer + 1 if n < party else 0
	if n > party or fewer >= 5: fewer = 0; Net.cast_all("escale", [eid, n])

func state() -> Dictionary: return {"phase": phase, "arena": arena, "sig": since_sig, "shell": shell_t, "credit": credit}

func take_over() -> void:
	## The old host left mid-fight: start the next attack from a clean slate instead of a stuck one.
	queue.clear(); winding = false; hop = 0.0; goal = Vector3.ZERO; cross = 0.0; act_cd = 2.0; away = 0.0; home = arena
	since_sig = saved.get("sig", 0); credit = saved.get("credit", {}).duplicate()
	if type != "gridlock": position = Vector3(position.x, World.I.height(position.x, position.z), position.z)
	_act("mode", [""])
	if phase == 2 and p2_t < 2.2: _phase2(p2_t)      # helpers the old host announced but never got to send

func _foresee(sp: float) -> void:
	## Where will the head break the surface within the next second? Mark the spot, then hit exactly there.
	var q := position; var v := vel; var side := signf(q.y - World.I.height(q.x, q.z))
	for k in 10:
		if q.distance_to(goal) < 7.0: return
		v = v.normalized().slerp((goal - q).normalized(), 0.17) * sp; q += v * 0.1
		if signf(q.y - World.I.height(q.x, q.z)) == side: continue
		if k >= 4: var t := (k + 1) * 0.1; cross = t + 0.4; _tele(_gnd(q), 4.5, t, 16.0)
		return

func _move(dt: float) -> void:
	var to := target.global_position - position; to.y = 0; var d := to.length(); var dir := to / maxf(d, 0.01)
	mode_t = maxf(mode_t - dt, 0.0)
	if type == "gridlock":
		# swim through the ground in lazy arcs, sometimes breaching right through a player
		if goal == Vector3.ZERO or position.distance_to(goal) < 7.0:
			var c := target.global_position if randf() < 0.55 else arena
			var a := randf() * TAU
			goal = c + Vector3(cos(a), 0, sin(a)) * randf_range(4, 30)
			goal.y = World.I.height(goal.x, goal.z) + (randf_range(3, 12) if hop <= 0.0 else -7.0); hop = 1.0 if hop <= 0.0 else 0.0
		var sp: float = def.sp * (1.25 if phase == 2 else 1.0) * (1.5 if mode_t > 0.0 else 1.0)
		vel = (vel.normalized() if vel.length() > 0.1 else dir).slerp((goal - position).normalized(), clampf(dt * 1.9, 0, 1)) * sp
		var was := position.y - World.I.height(position.x, position.z)
		position += vel * dt
		var now := position.y - World.I.height(position.x, position.z)
		cross = maxf(cross - dt, 0.0)
		if signf(was) != signf(now): _act("burst", [_gnd(position)])
		elif cross <= 0.0: _foresee(sp)
		return
	if type == "meltdown":
		if hop > 0.0:
			hop -= dt; var k := 1.0 - hop
			position = home.lerp(goal, k); position.y = lerpf(home.y, goal.y, k) + sin(k * PI) * 13.0
			if hop <= 0.0: position = goal; hop = 0.0; _ring(position, 34.0, 19.0, 22.0, 8); Net.cast_all("espl", [eid, position, 6.5, 26.0, 8]); _zone("tox", position, 6.5, 9.0, 12.0)
		yaw = lerp_angle(yaw, atan2(-dir.x, -dir.z), dt * 3.0); return
	if mode == "brace": return     # the lane is drawn from here, so stay here
	if mode == "charge":
		position += goal * 30.0 * dt; position.y = World.I.height(position.x, position.z)
		if mode_t <= 0.0 or position.distance_to(arena) > arena_r + 4.0: _act("mode", [""])
		return
	yaw = lerp_angle(yaw, atan2(-dir.x, -dir.z), dt * (2.2 if type != "algorithm" else 3.5))
	if shell_t > 0.0: return
	var keep := {"oldgrowth": 11.0, "abszero": 17.0, "hermit": 10.0, "algorithm": 20.0}[type] as float
	var w := dir * signf(d - keep) * (1.0 if absf(d - keep) > 2.5 else 0.0)
	if type in ["abszero", "algorithm"]: w = (w + dir.cross(Vector3.UP) * sin(bt * 0.35) * 0.9).limit_length(1.0)
	if type == "hermit": w = (w * 0.5 + dir.cross(Vector3.UP) * signf(sin(bt * 0.4))).limit_length(1.0)
	vel = vel.lerp(w * def.sp, 1.0 - exp(-dt * 2.0))
	var np := position + (vel + Vector3(kbv.x, 0, kbv.z) * 0.2) * dt; kbv *= exp(-dt * 6.0)
	if np.distance_to(arena) > arena_r - 4.0: np = np.lerp(arena, dt)
	np.y = lerpf(position.y, World.I.height(np.x, np.z), clampf(dt * 5.0, 0, 1)); position = np

func _aim(p: Node3D, from: Vector3) -> Vector3: return (p.center() - from).normalized()

func _phase2(done := 0.0) -> void:
	var lv := Enemies.I.level_at(arena)
	var kinds: Array = {"oldgrowth": ["treant", "wasp", "wasp"], "abszero": ["wisp", "wisp", "wisp"], "gridlock": ["raider", "raider", "scorp"], "meltdown": ["slime", "slime", "slime"], "hermit": ["crab", "gull", "gull"], "algorithm": ["suit", "drone", "drone", "riot"]}[type]
	for i in kinds.size():
		if 0.6 + i * 0.25 <= done: continue
		var a := i * TAU / kinds.size(); var q := _gnd(arena + Vector3(cos(a), 0, sin(a)) * 20.0)
		if EnemyDB.E[kinds[i]].ai == "fly": q.y += 6.0
		sched(0.6 + i * 0.25 - done, func(): Enemies.I.spawn(kinds[i], q, lv))

func _build(k: int) -> float:
	## Uses one of the three rolled powers: a visible wind-up, then a volley.
	var d: Array = deck[k]; var heavy := 0.0
	for m in d: heavy += Mods.get_mod(m).mana
	var n := clampi(int(260.0 / maxf(heavy, 26.0)), 2, 6) + phase; var gap := 0.62 if heavy > 70.0 else 0.4
	_act("build", [k, 0.8 + n * gap]); var low: bool = "rushhour" in d or "tire" in d
	for i in n: sched(0.8 + i * gap, func():
		if not is_instance_valid(target): return
		power.other = deck[1 + i % 2]; var c := center(); if low: c = _gnd(position) + Vector3.UP * 2.0
		var lead: Vector3 = target.center() + target.velocity * clampf(c.distance_to(target.center()) / 60.0, 0.0, 0.5); var dir := (lead - c).normalized()
		_cast(d, c + dir * rad * 0.9, dir))
	return 1.4 + n * gap
# --- Old Growth
func _a_roots() -> float:
	_act("roar")
	for k in 3 + phase:
		sched(0.35 * k, func():
			if not is_instance_valid(target): return
			var p := _gnd(position); var d := target.global_position - p; d.y = 0
			for s in ([0.0] if phase == 1 else [-0.5, 0.0, 0.5]): _line(p, d.normalized().rotated(Vector3.UP, s + randf_range(-0.12, 0.12)), 46.0, 2.4, 0.95, 26.0))
	return 3.6
func _a_stomp() -> float:
	_act("stomp"); _tele(_gnd(position), 9.0, 0.9, 30.0)
	for k in 1 + phase: sched(0.9 + k * 0.7, func(): _ring(_gnd(position), 48.0, 21.0, 20.0))
	return 3.8
func _a_seeds() -> float:
	for k in 4 + phase * 2: sched(0.25 * k, func(): _cast(["float", "s2", "bees", "cat"] if k % 3 == 0 else ["big", "s3", "spit", "spit", "spit"], center() + Vector3.UP * 4.0, _aim(target, center()) + Vector3.UP * 0.35))
	return 3.6
func _a_charge() -> float:
	var d := target.global_position - position; d.y = 0; d = d.normalized()
	_act("roar"); _act("mode", ["brace"]); vel = Vector3.ZERO; yaw = atan2(-d.x, -d.z); _line(_gnd(position), d, 52.0, ram_w(), 1.05, 0.0)
	sched(1.05, func(): goal = d; mode_t = 1.6; yaw = atan2(-d.x, -d.z); _act("mode", ["charge"]))
	return 4.2
# --- Absolute Zero
func _a_spiral() -> float:
	for k in 22 + phase * 8:
		sched(0.09 * k, func():
			var a := k * 0.42; _cast(["back", "icicle", "icicle"] if phase == 1 else ["penta", "icicle", "icicle", "icicle", "icicle", "icicle"], center() + Vector3.DOWN * 4.6, Vector3(cos(a), -0.02, sin(a))))
	return 4.6
func _a_pillars() -> float:
	for w in 3 + phase:
		sched(0.55 * w, func():
			for p in _alive():
				_tele(_gnd(p.global_position + p.velocity * 0.35), 4.6, 0.9, 26.0, 2)
				for k in 2 * phase: _tele(_gnd(p.global_position + Vector3(randf_range(-15, 15), 0, randf_range(-15, 15))), 4.0, 1.0, 22.0, 2))
	return 3.9
func _a_lances() -> float:
	for k in 3 + phase: sched(0.5 * k, func(): _cast(["big", "fast", "trident", "icicle", "icicle", "icicle"], center(), _aim(target, center())))
	return 3.0
func _a_nova() -> float:
	_act("roar"); winding = true
	sched(1.0, func(): winding = false; _ring(_gnd(position), 55.0, 17.0, 20.0, 2); _zone("ice", _gnd(position), 11.0, 8.0, 5.0))
	sched(1.7, func(): _ring(_gnd(position), 55.0, 24.0, 20.0, 2))
	return 3.8
# --- The Gridlock
func _a_tires() -> float:
	for k in 5 + phase * 3: sched(0.16 * k, func(): _cast(["tire"], position + Vector3.UP * 4.0, _aim(target, position) + Vector3(randf_range(-0.2, 0.2), 0.35, randf_range(-0.2, 0.2))))
	return 3.4
func _a_horn() -> float:
	_act("horn")
	for k in 2 + phase: sched(0.5 + 0.6 * k, func(): _ring(_gnd(position), 60.0, 26.0, 18.0))
	return 3.8
func _a_breach() -> float:
	for w in 3: sched(0.6 * w, func(): for p in _alive(): _tele(_gnd(p.global_position + p.velocity * 0.4), 5.5, 1.0, 26.0, 1))
	mode_t = 3.0; goal = _gnd(target.global_position) + Vector3.UP * 5.0
	return 3.6
# --- Meltdown
func _a_hop() -> float:
	if hop > 0.0: return 0.4
	var g := _gnd(target.global_position + target.velocity * 0.5)
	if g.distance_to(arena) > arena_r: g = _gnd(arena)
	_tele(g, 6.5, 1.35, 0.0, 8); _act("roar")
	sched(0.35, func(): home = position; goal = g; hop = 1.0)
	return 2.5
func _a_spew() -> float:
	for k in 7 + phase * 4: sched(0.12 * k, func(): _cast(["s2", "spit", "spit"], center() + Vector3.UP * 3.4, (_aim(target, center()) + Vector3(randf_range(-0.5, 0.5), 0.9, randf_range(-0.5, 0.5)))))
	return 3.0
func _a_beams() -> float:
	var n := 5 + phase * 2; var a0 := randf() * TAU
	for w in phase: sched(w * 0.9, func(): for k in n: _line(_gnd(position), Vector3.FORWARD.rotated(Vector3.UP, a0 + w * 0.25 + k * TAU / n), 50.0, 1.8, 1.15, 24.0, 8))
	return 3.2
# --- Hermit Cruise
func _a_slam() -> float:
	for k in 2 + phase: sched(0.75 * k, func():
		_act("slam"); var g := _gnd(position + (target.global_position - position).limit_length(15.0)); _tele(g, 6.0, 0.8, 30.0); sched(0.8, func(): _ring(g, 26.0, 20.0, 16.0)))
	return 3.4
func _a_boats() -> float:
	_act("horn")
	for k in 4 + phase * 2: sched(0.3 * k, func():
		for p in _alive(): _tele(_gnd(p.global_position + p.velocity * 0.6 + Vector3(randf_range(-7, 7), 0, randf_range(-7, 7))), 5.0, 1.5, 26.0, 16))
	for k in 3: sched(0.5 * k, func(): _cast(["lifeboat"], center() + Vector3.UP * 5.0, _aim(target, center()) + Vector3.UP * 0.8))
	return 3.8
func _a_spin() -> float:
	for k in 26: sched(0.1 * k, func(): var a := k * 0.5 * (1 if phase == 1 else -1); _cast(["back", "water", "saw"] if k % 4 == 0 else ["back", "water", "water"], center(), Vector3(cos(a), -0.05, sin(a))))
	return 4.2
func _a_hide() -> float:
	_act("shell", [3.6]); Net.cast_all("toastx", ["DO NOT DISTURB: it reflects shots"])
	for k in 3: sched(0.7 + k * 0.9, func(): _ring(_gnd(position), 50.0, 20.0, 18.0, 16))
	return 4.4
func _a_scuttle() -> float: return _a_charge()
# --- The Algorithm
func _a_mirror() -> float:
	## Casts the players' own builds back at them: their shots, their rhythm, its own damage.
	var al := _alive(); var p: Node3D = al[randi() % al.size()]
	var b: Array = Game.build_of(p.pid)
	if b.is_empty(): return 0.5
	var hand := randi() % b.size()
	var s: Array = b[hand].filter(func(x): return x != "" and not x in ["blink", "tele", "lift", "heal", "bubble", "stasis", "nuke", "p_heal", "drone", "dnd", "crosspromo"])
	if s.is_empty(): s = ["home", "spark"]
	Net.cast_all("toastx", ["THE ALGORITHM copies {0}'s right hand" if hand == 1 else "THE ALGORITHM copies {0}'s left hand", p.pname])
	var heavy := 0.0
	for m in s: heavy += Mods.get_mod(m).mana
	var n := clampi(int(260.0 / maxf(heavy, 26.0)), 2, 6) + phase; var gap := 0.62 if heavy > 70.0 else 0.4
	_act("roar"); winding = true
	for k in n: sched(1.0 + gap * k, func():
		winding = false
		power.pot.cap = maxi(s.size(), 1); power.set_slots(s); power.mana = 99999; var tree := power.cast()
		if not tree.is_empty() and is_instance_valid(p): Net.cast_all("ecast", [eid, tree, center() + _aim(p, center()) * 3.0, _aim(p, center()), randi(), minf(1.0, MIRROR[phase - 1] / maxf(peak(tree) * dm, 1.0))]))
	return 1.6 + gap * n

const MIRROR := [34.0, 40.0]   # the hardest single hit a copied build may land
static func peak(shot: Array) -> float:
	## Damage of the hardest hit in a cast, counting everything its payloads carry.
	var m: Dictionary = shot[0]; var v := 0.0; var k: float = m.get("dmul", 1.0)
	for e in shot[1]:
		var d := Mods.at(e[0])
		var a: float = (d.d + m.get("dmg", 0.0)) * k if d.d > 0.0 else 0.0
		var b: float = (d.xd + m.get("xdmg", 0.0) + (m.get("dmg", 0.0) if d.d <= 0.0 else 0.0)) * k if d.x + m.get("expl", 0.0) > 0.0 else 0.0
		v = maxf(v, maxf(a, b) + 0.2 * minf(a, b))
		if e[3] != null and not e[3].is_empty(): v = maxf(v, peak(e[3]))
	return v
func _a_ads() -> float:
	for k in 6 + phase * 3: sched(0.2 * k, func(): _cast(["ad"], center() + Vector3(randf_range(-4, 4), randf_range(-2, 4), randf_range(-4, 4)), Fx.rv() + Vector3.UP * 0.6))
	return 3.2
func _a_grid() -> float:
	var off := randf_range(-4, 4)
	for k in 7:
		var o := (k - 3) * 13.0 + off
		_line(_gnd(arena + Vector3(o, 0, -52)), Vector3(0, 0, 1), 104.0, 1.9, 1.3, 24.0, 4)
		if phase == 2: sched(0.9, func(): _line(_gnd(arena + Vector3(-52, 0, o)), Vector3(1, 0, 0), 104.0, 1.9, 1.2, 24.0, 4))
	return 3.4
func _a_mark() -> float:
	for w in 4 + phase * 2: sched(0.45 * w, func(): for p in _alive(): _tele(_gnd(p.global_position + p.velocity * 0.45), 5.0, 0.95, 28.0, 4))
	return 3.6
func _a_recommend() -> float:
	if Enemies.I.units.size() > 7: return 0.3
	Net.cast_all("toastx", ["Because you watched: ELITE MONSTERS"])
	var ks := EnemyDB.E.keys().filter(func(k): return k != "dummy" and k != "spore")
	for i in phase: sched(0.5 + i * 0.4, func(): Enemies.I.spawn(ks[randi() % ks.size()], _gnd(arena + Vector3(randf_range(-20, 20), 0, randf_range(-20, 20))), Enemies.I.level_at(arena) - 0.5, randi() % 4))
	return 3.0
