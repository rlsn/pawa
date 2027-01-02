class_name Boss
extends Enemy
## World bosses. What the cast (core/tales) changes in the tables below is put in by Story.wake. The host schedules attacks out of a few replicated primitives
## (telegraphed blasts, line eruptions, shock rings, real module casts, summons).

static var INFO := {
	"hoa": {"r": 3.4, "h": 3.6, "sp": 5.0},
	"oldgrowth": {"r": 3.0, "h": 4.2, "sp": 4.5}, "abszero": {"r": 3.0, "h": 6.5, "sp": 7.0},
	"gridlock": {"r": 2.2, "h": 0.5, "sp": 21.0}, "meltdown": {"r": 3.6, "h": 3.4, "sp": 0.0},
	"headhunter": {"r": 2.4, "h": 4.4, "sp": 8.0}, "innerpeace": {"r": 3.6, "h": 5.0, "sp": 3.4},
	"burnrate": {"r": 3.4, "h": 4.6, "sp": 4.4}, "bluescreen": {"r": 3.8, "h": 4.6, "sp": 7.0},
	"hermit": {"r": 3.6, "h": 3.6, "sp": 5.0}, "algorithm": {"r": 3.6, "h": 9.0, "sp": 6.0},
	# nobody has to find these three. Whoever does gets a fight at least as hard as the last one
	"legacy": {"r": 3.8, "h": 6.0, "sp": 4.6}, "deepfake": {"r": 4.2, "h": 3.6, "sp": 9.0}, "terms": {"r": 2.4, "h": 0.6, "sp": 20.0},
	# and one behind them, with two levels further up. See lady.gd
	"claude": {"r": 2.0, "h": 3.9, "sp": 16.0},
}
const SNAKES := ["gridlock", "terms"]      # a head, and a body that follows it

class Part extends Enemy:
	var own: Boss
	func _process(_d: float) -> void: pass
	func armor_at(p: Vector3) -> float: return own.armor_at(p)
	func reflects(p, at: Vector3) -> bool: return own.reflects(p, at)
	func sealed() -> bool: return own.sealed()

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
const HoaVisual = preload("res://actors/hoa_visual.gd")
var hoa_visual: HoaVisual
var _hoa_last_sweep := false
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
var brushed := {}              # TERMS: player id -> when its body last hit them
var cross := 0.0               # gridlock: seconds until the announced breach is over
var wave := 0; var wave_t := 99.0      # helpers called so far, and how long ago the last of them were, by the host's own reports
var my_part: Array = []         # of what it lost, once it is down: [damage, seconds], see Enemy.shares
var saved := {}                # what the old host knew about this fight
var crew_t := 0.0; var fewer := 0
var mate := ""                 # the boss it brought along, see BossDB.bring
var might := 1.0               # see Floors.vigor
var shown_only := false        # standing in the museum

static func health(id: String, lv := -1.0) -> float:
	## For one player. The level decides, not the name, so on a random map a boss has as much as whoever lives at that level: Floors.BOSS seconds of a good build there.
	return roundf(Floors.lasts(Floors.BOSS) * ramp(lv if lv >= 0.0 else float(Geo.boss_level(id))))
const FIGHT := [300.0, 200.0]   # seconds a fight takes whoever brings the least and the most of what is recommended
static func wants(t: String, lv := -1.0) -> Array:
	## Damage a second to bring, from and to. For each player: everybody who comes along brings the boss as much health again, see crowd().
	var hp := health(t, lv) * Asc.hp(true); return FIGHT.map(func(s): return hp / s)
static func advice(t: String, lv := -1.0) -> String:
	var l := wants(t, lv).map(func(v): var p := pow(10.0, floorf(log(v) / log(10.0)) - 1.0); return Kit.num(roundf(roundf(v / p) * p)))      # two digits are as much as anybody can aim for
	return Loc.f("Recommended DPS per player: {0} to {1}", l) if Net.online and Net.peers.size() > 0 else Loc.f("Recommended DPS: {0} to {1}", l)
static func make(t: String) -> Boss:
	Story.wake(); var f: String = Story.CAST.get(t, ""); return Lady.new() if t == Geo.DAIS.boss else load("res://actors/cast/%s.gd" % f).new() if f != "" else Boss.new()
static var TUNE := {}          # boss -> whose music and voice it borrows
static func tune(t: String) -> String: return TUNE.get(t, t)
static var ANGER := {"hoa": "THE HOMEOWNERS call an emergency meeting", "oldgrowth": "OLD GROWTH calls the forest", "abszero": "ABSOLUTE ZERO opens every window", "gridlock": "THE GRIDLOCK: rush hour begins", "meltdown": "MELTDOWN is no longer contained", "hermit": "HERMIT CRUISE sounds the horn", "headhunter": "THE HEADHUNTER opens every position", "innerpeace": "INNER PEACE has lost its patience", "burnrate": "BURN RATE: the runway is on fire", "bluescreen": "BLUE SCREEN is not responding", "algorithm": "THE ALGORITHM has optimised itself", "terms": "TERMS OF SERVICE have been updated", "legacy": "LEGACY SYSTEM switches to manual override", "deepfake": "DEEPFAKE stops pretending"}      # what everybody is told when its second half begins

func setup(id: int, t: String, p: Vector3, lv: float, _el: int, _dk: Array) -> void:
	eid = id; type = t; level = lv; boss = true; deck = _dk
	var inf: Dictionary = INFO[t]
	def = {"n": Geo.BOSS_NAME.get(t, t), "ai": "boss", "sp": inf.sp, "rng": [0, 99], "gold": 0, "rig": ["", "8a8f9c"], "split": false}
	rad = inf.r; half = inf.h; flying = t in ["abszero", "algorithm", "gridlock", "headhunter", "innerpeace", "bluescreen", "terms", "legacy", "deepfake"]
	party = Enemies.I.party_in; hr = rad
	var bl := float(Geo.boss_level(t)) if not Floors.endless() else Floors.level(); tough = ramp(bl); mate = deck[3] if deck.size() > 3 and deck[3] is String and INFO.has(deck[3]) else ""
	maxhp = health(t, bl) * crowd(party) * Asc.hp(true); hp = maxhp
	dm = Floors.blow(bl) * Asc.dmg(); might = Floors.vigor(bl)
	edge = Tricks.press(bl); heat = Tricks.heat(bl); rush = Floors.rush(bl); ammo = AMMO[t]; trick_t = 7.0
	arena = p; home = p; position = p; net_pos = p; last_pos = p
	arena_r = Geo.arena(t).r
	power = Power.new({"name": "", "rar": 0, "shuffle": false, "casts": 1, "delay": 0.1, "rech": 0.1, "mana": 99999, "regen": 9999, "cap": 16, "spread": 2.0, "always": "", "affix": {}}, [])
	_model()
	if not t in SNAKES: _hitbox(rad, half)
	Fx.shell(center(), 14.0, rig.glow, 0.8); Fx.shell(p + Vector3.UP, 40.0, rig.glow, 1.2, true)
	Sfx.at("roar_" + tune(t), p, 5.0)
	Fx.I.add_shake(0.9)

func title() -> String: return Daily.title(Loc.t(Geo.BOSS_NAME.get(type, type))) + ("" if mate == "" else " × " + Daily.title(Loc.t(Geo.BOSS_NAME[mate])))

func _model() -> void:
	rig = Rig.new(); rig.mat = ShaderMaterial.new(); rig.mat.shader = load("res://shaders/actor.gdshader"); rig.plan = "boss"
	add_child(rig); rig.add_child(root)
	call("_mk_" + type)
	rig.mat.set_shader_parameter("glow_col", rig.glow)

func exhibit(t: String) -> void:
	## Only the body, for the museum: no hitboxes, no roar, no fight.
	type = t; boss = true; shown_only = true; intro = 0.0; rad = INFO[t].r; half = INFO[t].h; _model()
	if t in SNAKES:               # it chases its own tail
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
	_n("body", truck(Mk.new()))
	for i in 15: var n := _n("seg%d" % i, car(Mk.new(), i)); n.top_level = not shown_only; segs.append(n)
	_tail()

static func truck(m: Mk) -> Mk:      # its head is a semi truck with teeth
	m.box(Vector3(0, 1.4, 0), Vector3(3.4, 3.0, 4.2), Color("d8342e")); m.box(Vector3(0, 3.3, 0.6), Vector3(3.0, 1.4, 2.6), Color("20283a"), 0.85); m.box(Vector3(0, 0.6, -2.6), Vector3(3.6, 1.0, 1.4), Color("b8bfcc"))
	for k in 6: m.at(Vector3(-1.4 + k * 0.56, 0.2, -3.2), Vector3(PI, 0, 0)); m.cyl(Vector3.ZERO, 0.24, 0.0, 1.0, Color("f5f0e0"), 4); m.at(Vector3(-1.4 + k * 0.56, 1.35, -2.9), Vector3(-PI / 2, 0, 0)); m.cyl(Vector3.ZERO, 0.2, 0.0, 0.8, Color("f5f0e0"), 4)
	m.at()
	for s in [-1, 1]: m.box(Vector3(s * 1.15, 2.1, -2.15), Vector3(0.7, 0.6, 0.15), GL); m.cyl(Vector3(s * 1.5, 4.4, 1.6), 0.2, 0.2, 2.6, Color("c8ced8"), 8)
	return m
static func car(s: Mk, i: int) -> Mk:
	var cols := [Color("4a7de8"), Color("ffc93d"), Color("3fb58a"), Color("8a6ae0"), Color("f2f2f2"), Color("ff8a3d")]
	var c: Color = cols[i % 6]; var sc := 1.0 if i < 11 else 0.8
	if i % 5 == 3: s.box(Vector3(0, 1.4, 0), Vector3(2.6, 2.8, 5.0) * sc, Color("ffb52e")); s.box(Vector3(0, 2.0, 0), Vector3(2.7, 0.8, 4.4) * sc, Color("20283a"))
	else: s.box(Vector3(0, 0.7, 0), Vector3(2.5, 1.1, 4.6) * sc, c); s.box(Vector3(0, 1.6, 0.1), Vector3(2.2, 0.9, 2.6) * sc, Color("20283a"), 0.8)
	for q in [-1, 1]: s.box(Vector3(q * 0.9, 0.8, 2.35) * sc, Vector3(0.5, 0.3, 0.08), GL)
	for q in [[-1.2, -1.5], [1.2, -1.5], [-1.2, 1.5], [1.2, 1.5]]: s.at(Vector3(q[0], 0.3, q[1]) * sc, Vector3(0, 0, PI / 2)); s.cyl(Vector3.ZERO, 0.5, 0.5, 0.4, Color("1b1b22"), 8)
	return s

func _tail() -> void:
	## Every piece of a snake can be hit.
	if shown_only: return
	for i in segs.size() + 1:
		var p := Part.new(); p.own = self; p.eid = eid; p.type = type; p.boss = true; p.tough = tough; p.rad = 1.9; p.half = 1.2; p.def = def; p.rig = rig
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

static func liner(s: Mk) -> Mk:      # the cruise ship
	s.box(Vector3(0, 1.0, 0.6), Vector3(4.4, 2.4, 11.0), Color("f7f9ff"), 1.15); s.box(Vector3(0, 0.15, 0.6), Vector3(4.2, 0.7, 10.6), Color("2b4a8a")); s.at(Vector3(0, 1.0, -5.4), Vector3(0, PI / 4, 0)); s.box(Vector3.ZERO, Vector3(3.2, 2.4, 3.2), Color("f7f9ff"), 1.1); s.at()
	for k in 3: s.box(Vector3(0, 2.9 + k * 1.1, 1.0 + k * 0.4), Vector3(4.0 - k * 0.5, 1.0, 8.0 - k * 1.4), Color("eef2fb")); s.box(Vector3(0, 2.95 + k * 1.1, 1.0 + k * 0.4), Vector3(4.1 - k * 0.5, 0.35, 7.6 - k * 1.4), GL)
	for k in 2: s.at(Vector3(0, 6.9, 0.8 + k * 2.2), Vector3(0.18, 0, 0)); s.cyl(Vector3.ZERO, 0.75, 0.65, 2.2, Color("e8463a"), 10); s.cyl(Vector3(0, 0.8, 0), 0.7, 0.68, 0.5, Color("22242c"), 10)
	for q in 4:
		for d in [-1, 1]: s.at(Vector3(d * 2.6, 2.3, -2.0 + q * 1.9)); s.box(Vector3.ZERO, Vector3(0.6, 0.5, 1.4), Color("ff9040"))
	return s
func _mk_hermit() -> void:
	rig.glow = Color("ffe27a")
	var c := Color("ff6a4a"); var c2 := Color("ffb08a")
	var m := Mk.new()
	m.ball(Vector3(0, 0, 0), Vector3(3.6, 1.7, 2.8), c, 10, 7, 0.03); m.box(Vector3(0, -0.4, -2.5), Vector3(2.4, 0.7, 0.8), c2)
	for s in [-0.8, 0.8]: m.cyl(Vector3(s, 1.9, -2.1), 0.16, 0.13, 1.6, c, 6); m.ball(Vector3(s, 2.9, -2.1), Vector3.ONE * 0.42, Color.WHITE, 8, 6); m.ball(Vector3(s, 2.9, -2.45), Vector3.ONE * 0.2, Color("1a1020"), 6, 4)
	var b := _n("body", m, Vector3(0, 2.8, 0))
	_n("ship", liner(Mk.new()), Vector3(0, 1.0, 0.8), b)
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

func _mk_hoa() -> void:
	rig.glow = Color("ffd98a")
	if OS.get_environment("PAWA_OLD_HOA") != "1" and ResourceLoader.exists(HoaVisual.MODEL):
		var model := HoaVisual.new()
		root.add_child(model)
		if model.bind(load(HoaVisual.MODEL), rig.mat, type == "margot"):
			hoa_visual = model
			nodes.body = model
			if type == "hoa" and not shown_only: hoa_skeleton = model.skeleton
			return
		model.free()
		push_warning("Could not bind the mechanical house. Using the procedural HOA.")
	# Keep the procedural house available for comparisons and asset-free builds.
	var wall := Color("f3e2c7"); var roof := Color("a8483e"); var m := Mk.new()          # a family home that has had enough
	m.box(Vector3(0, 0, 0), Vector3(6.2, 4.0, 5.0), wall); m.box(Vector3(0, -2.1, 0), Vector3(6.6, 0.5, 5.4), Color("8f8c88"))
	var a := Vector3(-3.7, 2.0, -3.1); var b2 := Vector3(3.7, 2.0, -3.1); var c := Vector3(0, 4.7, -3.1); var z := Vector3(0, 0, 6.2)
	m.tri(a, b2, c, wall.darkened(0.08)); m.tri(b2 + z, a + z, c + z, wall.darkened(0.08)); m.quad(b2, b2 + z, c + z, c, roof); m.quad(a + z, a, c, c + z, roof.darkened(0.1)); m.quad(a, a + z, b2 + z, b2, roof.darkened(0.3))
	m.box(Vector3(1.9, 4.1, 0.9), Vector3(0.9, 2.2, 0.9), Color("9b5a4a")); m.cyl(Vector3(0, 3.1, -3.12), 0.42, 0.42, 0.1, GL, 10)
	for s in [-1, 1]: m.box(Vector3(s * 1.55, 0.75, -2.55), Vector3(1.5, 1.15, 0.12), Color.WHITE); m.box(Vector3(s * 1.55, 0.75, -2.6), Vector3(1.26, 0.92, 0.12), GL); m.box(Vector3(s * 1.45, 0.72, -2.68), Vector3(0.4, 0.55, 0.06), Color("2a2238")); m.at(Vector3(s * 1.55, 1.56, -2.66), Vector3(0, 0, s * 0.32)); m.box(Vector3.ZERO, Vector3(1.8, 0.26, 0.24), roof.darkened(0.25)); m.at()
	m.box(Vector3(0, -1.05, -2.56), Vector3(4.6, 1.3, 0.14), Color("2a1a20")); for k in 8: m.box(Vector3(-1.95 + k * 0.557, -0.78, -2.68), Vector3(0.4, 0.62, 0.1), Color.WHITE, 0.7); m.at(Vector3(-1.95 + k * 0.557, -1.38, -2.68)); m.box(Vector3.ZERO, Vector3(0.4, 0.5, 0.1), Color.WHITE, 0.8); m.at()
	var b := _n("body", m, Vector3(0, 5.0, 0))
	for s in [-1, 1]:
		var w := Mk.new(); w.box(Vector3(s * 0.9, -0.3, -0.5), Vector3(1.8, 0.5, 0.5), Color("8f97a8")); w.at(Vector3(s * 1.8, -0.8, -2.2), Vector3(0.5, 0, 0)); w.box(Vector3.ZERO, Vector3(0.22, 0.22, 3.4), Color("4a5068")); w.at(); w.box(Vector3(s * 1.8, -1.7, -4.0), Vector3(1.8, 0.7, 2.1), Color("d8342e")); w.box(Vector3(s * 1.8, -1.25, -4.1), Vector3(0.9, 0.5, 0.9), Color("2b2b33")); w.cyl(Vector3(s * 1.8, -2.1, -4.0), 1.3, 1.3, 0.08, Color("dfe6f2"), 14)
		for q in [[-0.9, -3.2], [0.9, -3.2], [-0.9, -4.8], [0.9, -4.8]]: w.at(Vector3(s * 1.8 + q[0], -1.95, q[1]), Vector3(0, 0, PI / 2)); w.cyl(Vector3.ZERO, 0.4, 0.4, 0.26, Color("1b1b22"), 8)
		_n("arm" + ("l" if s < 0 else "r"), w, Vector3(s * 3.1, -0.4, -0.6), b)
	for q in 4: var l := Mk.new(); l.box(Vector3(0, -0.8, 0), Vector3(0.55, 1.8, 0.55), Color("ffb052"), 0.8); l.box(Vector3(0, -2.2, 0.1), Vector3(0.42, 1.4, 0.42), Color("ffa62f")); l.box(Vector3(0, -2.85, -0.4), Vector3(1.3, 0.3, 1.5), Color("e8862f"), 0.8); _n("leg%d" % q, l, Vector3(2.1 if q % 2 else -2.1, 3.0, -1.5 if q < 2 else 1.5))
	for k in 5: var s := Mk.new(); s.box(Vector3.ZERO, Vector3(1.1, 0.75, 0.05), Color("fffdf2")); s.box(Vector3(0, 0, -0.04), Vector3(0.5, 0.2, 0.03), Color("d8342e")); _n("sh%d" % k, s)

func _mk_headhunter() -> void:
	rig.glow = Color("a58bff")
	var robe := Color("2a2238"); var m := Mk.new()
	m.cyl(Vector3(0, -0.4, 0), 2.1, 0.95, 4.6, robe, 11); m.cyl(Vector3(0, 2.3, 0), 1.5, 0.9, 1.1, robe.lightened(0.06), 9)
	for k in 9: m.at(Vector3(cos(k * TAU / 9) * 1.75, -2.9, sin(k * TAU / 9) * 1.75), Vector3(PI, 0, 0)); m.cyl(Vector3.ZERO, 0.62, 0.0, 1.5, robe, 5)
	m.at(); m.box(Vector3(0, 1.5, -1.0), Vector3(0.9, 1.9, 0.2), Color("f4f1ea"), 0.7); m.box(Vector3(0, 1.1, -1.14), Vector3(0.28, 1.8, 0.1), Color("d8344a"), 1.5); m.box(Vector3(0.75, 1.2, -1.0), Vector3(0.5, 0.36, 0.08), GL)
	var b := _n("body", m, Vector3(0, half, 0))
	var h := Mk.new(); h.ball(Vector3(0, 0.3, 0.12), Vector3(0.95, 1.1, 0.95), robe, 9, 7); h.ball(Vector3(0, 0.22, -0.28), Vector3(0.68, 0.8, 0.66), Color("0e0a18"), 8, 6); h.ball(Vector3(0, 0.12, -0.46), Vector3(0.48, 0.56, 0.44), Color("efe7d2"), 8, 6)
	for s in [-1, 1]: h.ball(Vector3(s * 0.19, 0.22, -0.84), Vector3(0.13, 0.15, 0.1), Color("0e0a18"), 6, 4); h.ball(Vector3(s * 0.19, 0.22, -0.9), Vector3(0.07, 0.08, 0.06), GL, 6, 4)
	for k in 4: h.box(Vector3(-0.15 + k * 0.1, -0.2, -0.84), Vector3(0.07, 0.14, 0.05), Color.WHITE)
	_n("head", h, Vector3(0, 3.1, -0.1), b)
	var a := Mk.new(); a.at(Vector3(0, -0.2, -0.9), Vector3(1.2, 0, 0)); a.cyl(Vector3.ZERO, 0.52, 0.3, 2.2, robe.lightened(0.05), 7); a.at(); a.ball(Vector3(0, -0.55, -2.0), Vector3.ONE * 0.3, Color("efe7d2"), 6, 5)
	a.at(Vector3(0, 0.4, -2.0), Vector3.ZERO); a.cyl(Vector3.ZERO, 0.11, 0.11, 7.6, Color("5a3f2e"), 6)
	for k in 8: var q := k * 0.21; a.at(Vector3(0, 3.9 + sin(q) * 0.7 - q * q * 0.55, -2.1 - q * 2.3), Vector3(-0.25 + q * 0.75, 0, 0)); a.box(Vector3.ZERO, Vector3(0.1, 0.95 - k * 0.1, 0.62), GL if k % 2 else Color("dfe6f2"))
	_n("armr", a, Vector3(1.4, 2.0, -0.2), b)
	var c := Mk.new(); c.at(Vector3(0, -0.3, -0.7), Vector3(1.0, 0, 0)); c.cyl(Vector3.ZERO, 0.52, 0.3, 2.0, robe.lightened(0.05), 7); c.at(); c.box(Vector3(0, -1.5, -1.6), Vector3(0.4, 1.3, 1.9), Color("6b4a2e")); c.box(Vector3(0, -0.8, -1.6), Vector3(0.12, 0.2, 0.7), Color("d9a83a")); c.box(Vector3(-0.22, -1.3, -1.6), Vector3(0.05, 0.3, 0.3), GL)
	_n("arml", c, Vector3(-1.4, 2.0, -0.2), b)
	for k in 6:
		var s := Mk.new(); s.box(Vector3.ZERO, Vector3(1.0, 1.35, 0.05), Color("fffdf2")); s.box(Vector3(0, 0.45, -0.04), Vector3(0.7, 0.14, 0.03), GL)
		for q in 3: s.box(Vector3(0, 0.12 - q * 0.22, -0.04), Vector3(0.74, 0.06, 0.03), Color("8a84a0"))
		_n("sh%d" % k, s)

func _mk_innerpeace() -> void:
	rig.glow = Color("ffd86a")
	var gold := Color("d9a83a"); var m := Mk.new()
	m.ball(Vector3(0, -1.3, 0), Vector3(3.0, 1.1, 2.4), gold.darkened(0.12), 11, 7); for s in [-1, 1]: m.at(Vector3(s * 1.7, -1.5, -1.3), Vector3(0, s * 0.7, 0)); m.ball(Vector3.ZERO, Vector3(1.7, 0.7, 0.9), gold, 9, 6)
	m.at(); m.cyl(Vector3(0, 0.9, 0), 1.7, 1.25, 3.4, gold, 11); m.box(Vector3(0.1, 1.0, -0.1), Vector3(1.0, 3.6, 3.1), Color("c9492f"), 0.75); m.ball(Vector3(0, 2.6, 0), Vector3(1.6, 0.7, 1.1), gold, 10, 6)
	var b := _n("body", m, Vector3(0, half, 0))
	var h := Mk.new(); h.ball(Vector3(0, 0.3, 0), Vector3(0.95, 1.1, 0.95), gold.lightened(0.08), 11, 8); h.ball(Vector3(0, 1.4, 0.05), Vector3(0.4, 0.4, 0.4), Color("2a2a4a"), 8, 6); h.ball(Vector3(0, 0.85, 0.08), Vector3(0.96, 0.62, 0.95), Color("2a2a4a"), 11, 6); h.ball(Vector3(0, 0.62, -0.9), Vector3.ONE * 0.13, GL, 6, 5)
	for s in [-1, 1]: h.box(Vector3(s * 0.36, 0.28, -0.88), Vector3(0.42, 0.07, 0.1), GL); h.box(Vector3(s * 1.0, 0.0, 0), Vector3(0.2, 0.95, 0.36), gold, 0.7)
	h.box(Vector3(0, -0.28, -0.86), Vector3(0.4, 0.07, 0.1), Color("8a3a2a")); _n("head", h, Vector3(0, 3.6, 0), b)
	for k in 6:
		var s := 1 if k % 2 else -1; var a := Mk.new(); a.at(Vector3(s * 0.95, 0, 0), Vector3(0, 0, -s * PI / 2)); a.cyl(Vector3.ZERO, 0.42, 0.34, 2.0, gold.darkened(0.05 * int(k / 2)), 8); a.at(Vector3(s * 2.1, 0.75, -0.2), Vector3(-0.2, 0, -s * 0.15)); a.cyl(Vector3.ZERO, 0.34, 0.26, 1.8, gold.lightened(0.05), 8); a.at(); a.ball(Vector3(s * 2.2, 1.8, -0.4), Vector3(0.34, 0.42, 0.24), gold.lightened(0.1), 7, 5)
		if int(k / 2) == 1: a.ball(Vector3(s * 2.2, 2.7, -0.4), Vector3.ONE * 0.42, GL, 8, 6)
		_n("arm%d" % k, a, Vector3(s * 1.1, 2.4 - int(k / 2) * 0.75, 0.1 + int(k / 2) * 0.3), b)
	var r := Mk.new(); r.torus(Vector3.ZERO, 3.2, 0.16, GL, 30, 5); for k in 16: r.at(Vector3(cos(k * TAU / 16) * 3.7, sin(k * TAU / 16) * 3.7, 0), Vector3(0, 0, k * TAU / 16)); r.box(Vector3.ZERO, Vector3(0.7, 0.16, 0.12), gold)
	_n("halo", r, Vector3(0, 3.4, 1.0), b)
	for q in 2:
		var l := Mk.new()
		for k in 9: l.at(Vector3.ZERO, Vector3(0, k * TAU / 9, 0)); l.xf = l.xf * Transform3D(Basis(Vector3.RIGHT, 0.35 + q * 0.4), Vector3.ZERO); l.ball(Vector3(0, 0, -3.0 + q * 0.5), Vector3(0.95, 0.16, 1.5), Color("ff9ec4").lightened(q * 0.35), 7, 4)
		_n("ring%d" % q, l, Vector3(0, half - 2.4 + q * 0.25, 0))

func _mk_burnrate() -> void:
	rig.glow = Color("ff8a2f")
	var rock := Color("4a3a3a"); var m := Mk.new()
	m.ball(Vector3(0, 0, 0), Vector3(3.1, 2.7, 2.4), rock, 8, 6, 0.12); m.ball(Vector3(0, 1.7, 0.2), Vector3(2.7, 1.5, 2.0), rock.lightened(0.05), 7, 5, 0.14)
	m.box(Vector3(0, -0.1, -2.3), Vector3(2.5, 1.7, 0.7), Color("1b1416")); m.box(Vector3(0, -0.2, -2.5), Vector3(2.0, 1.1, 0.5), GL); for k in 5: m.box(Vector3(-0.95 + k * 0.475, -0.1, -2.72), Vector3(0.14, 1.7, 0.14), Color("8f97a8"))
	for q in [[-1.8, 0.8, -1.7, 0.9, 0.5], [1.9, 0.2, -1.6, 0.6, -0.6], [1.3, 1.6, -1.7, 1.0, 0.3], [-1.2, 2.1, -1.5, 0.7, -0.4], [2.4, -0.8, -1.1, 0.8, 0.9], [-2.5, -0.7, -1.0, 0.8, -0.8]]: m.at(Vector3(q[0], q[1], q[2]), Vector3(0, 0, q[4])); m.box(Vector3.ZERO, Vector3(q[3], 0.16, 0.5), GL)
	for s in [-1, 1]: m.at(Vector3(s * 1.9, 2.9, 0.5), Vector3(0.15, 0, -s * 0.25)); m.cyl(Vector3.ZERO, 1.05, 0.6, 1.8, rock.darkened(0.15), 8); m.cyl(Vector3(0, 0.92, 0), 0.5, 0.5, 0.08, GL, 8)
	m.at(); for k in 6: m.box(Vector3(-1.5 + k * 0.6, 3.1 + [1.2, 0.9, 1.0, 0.55, 0.4, 0.12][k] * 0.8, 1.3), Vector3(0.42, [1.2, 0.9, 1.0, 0.55, 0.4, 0.12][k] * 2.2, 0.42), Color("d8344a"))      # the chart it carries only goes down
	var b := _n("body", m, Vector3(0, 5.0, 0))
	var h := Mk.new(); h.ball(Vector3(0, 0.2, -0.2), Vector3(1.0, 0.85, 0.9), rock.lightened(0.08), 7, 5, 0.1); h.box(Vector3(0, -0.25, -0.95), Vector3(1.0, 0.22, 0.3), GL); for s in [-1, 1]: h.box(Vector3(s * 0.42, 0.3, -1.0), Vector3(0.4, 0.2, 0.2), GL); h.at(Vector3(s * 0.7, 1.0, 0), Vector3(-0.3, 0, -s * 0.5)); h.cyl(Vector3.ZERO, 0.28, 0.0, 1.3, Color("2b2426"), 5); h.at()
	_n("head", h, Vector3(0, 2.7, -1.5), b)
	for s in [-1, 1]:
		var a := Mk.new(); a.ball(Vector3(s * 0.4, -0.6, 0), Vector3(1.1, 1.2, 1.1), rock, 6, 5, 0.12); a.cyl(Vector3(s * 0.6, -1.8, -0.2), 0.62, 0.62, 0.5, GL, 8); a.ball(Vector3(s * 0.7, -3.2, -0.4), Vector3(1.3, 1.6, 1.3), rock.darkened(0.08), 7, 5, 0.12)
		_n("arm" + ("l" if s < 0 else "r"), a, Vector3(s * 3.0, 1.6, 0), b)
		var l := Mk.new(); l.ball(Vector3(0, -0.9, 0), Vector3(1.05, 1.5, 1.1), rock.darkened(0.1), 6, 5, 0.12); l.box(Vector3(0, -2.4, -0.3), Vector3(1.9, 0.9, 2.4), rock.darkened(0.2), 0.8)
		_n("leg" + ("l" if s < 0 else "r"), l, Vector3(s * 1.5, 2.8, 0))

func _mk_bluescreen() -> void:
	rig.glow = Color("e8f4ff")
	var blue := Color("1f5cff"); var m := Mk.new()
	m.box(Vector3.ZERO, Vector3(8.6, 6.0, 0.9), Color("141834")); m.box(Vector3(0, 0, -0.5), Vector3(8.0, 5.4, 0.12), blue); m.box(Vector3(0, 0, 0.7), Vector3(5.0, 3.4, 0.7), Color("20254a"))
	for y in [0.9, -0.5]: m.box(Vector3(2.4, 0.4 + y, -0.6), Vector3(0.62, 0.62, 0.1), GL)          # :(
	for q in [[-0.55, 1.5, 0.5], [-1.0, 0.85, 0.2], [-1.12, 0.2, 0.0], [-1.0, -0.45, -0.2], [-0.55, -1.1, -0.5]]: m.at(Vector3(-q[0] - 0.5, q[1] + 0.4, -0.6), Vector3(0, 0, q[2])); m.box(Vector3.ZERO, Vector3(0.46, 0.8, 0.1), GL)
	m.at(); for k in 4: m.box(Vector3(-1.9 - (k % 2) * 0.2, 1.4 - k * 0.45, -0.6), Vector3(3.2 - (k % 3) * 0.7, 0.16, 0.06), GL)
	for i in 6: for j in 6: if (i * 7 + j * 5 + i * j) % 3 != 0 or (i in [0, 5] and j in [0, 5]): m.box(Vector3(-2.0 - i * 0.26, -1.9 + j * 0.26, -0.6), Vector3(0.24, 0.24, 0.06), GL)
	m.box(Vector3(2.0, -2.0, -0.6), Vector3(3.2, 0.2, 0.06), Color("0e2a7a")); m.box(Vector3(2.9, -2.0, -0.63), Vector3(1.3, 0.2, 0.06), GL)
	_n("body", m, Vector3(0, half, 0))
	for k in 3: var g := Mk.new(); g.box(Vector3.ZERO, Vector3(8.6, 0.7 + k * 0.3, 0.3), [Color("ff3d9a"), Color("3dd8f5"), Color("1f5cff")][k]); _n("tear%d" % k, g)
	for k in 9: var s := Mk.new(); s.box(Vector3.ZERO, Vector3.ONE * (0.5 + (k % 3) * 0.35), [Color("1f5cff"), Color("ff3d9a"), GL][k % 3]); _n("sh%d" % k, s)
	for k in 4:
		var c := Mk.new()
		for q in 5: c.at(Vector3(sin(q * 0.9 + k) * 0.25, -0.5 - q * 0.8, 0), Vector3(0, 0, cos(q * 0.9 + k) * 0.3)); c.cyl(Vector3.ZERO, 0.16, 0.16, 0.95, Color("20254a"), 6)
		c.at(Vector3(sin(4.5 + k) * 0.25, -4.7, 0)); c.box(Vector3.ZERO, Vector3(0.4, 0.5, 0.3), GL); _n("leg%d" % k, c, Vector3(-2.7 + k * 1.8, -2.8, 0.4), nodes.body)

func _mk_terms() -> void:
	rig.glow = Color("ffd86a")
	var paper := Color("d8c698"); var wood := Color("8a5a3c"); var gold := Color("d9a83a"); var m := Mk.new()          # a contract, unrolled, ninety-seven paragraphs long
	for s in [-1, 1]:
		m.at(Vector3(0, 1.35 if s > 0 else -0.75, -0.6 if s > 0 else -0.9), Vector3(0, 0, PI / 2)); m.cyl(Vector3.ZERO, 0.75 if s > 0 else 0.55, 0.75 if s > 0 else 0.55, 4.4, paper.darkened(0.06), 12); m.cyl(Vector3.ZERO, 0.24, 0.24, 6.0, wood, 8)
		for q in [-1, 1]: m.ball(Vector3(0, q * 3.1, 0), Vector3.ONE * 0.42, gold, 8, 6)
	m.at(Vector3(0, 0.35, 0.6), Vector3.ZERO); m.box(Vector3.ZERO, Vector3(4.2, 1.7, 2.6), paper); m.at(); m.box(Vector3(0, 0.3, -0.85), Vector3(3.6, 1.0, 0.3), Color("3a1420"))
	for k in 7: m.at(Vector3(-1.5 + k * 0.5, 0.62, -1.12), Vector3(PI, 0, 0)); m.cyl(Vector3.ZERO, 0.19, 0.0, 0.62, Color.WHITE, 4); m.at(Vector3(-1.5 + k * 0.5, -0.05, -1.12)); m.cyl(Vector3.ZERO, 0.17, 0.0, 0.5, Color.WHITE, 4)
	for s in [-1, 1]:
		m.at(); m.ball(Vector3(s * 1.05, 1.65, -1.2), Vector3(0.5, 0.42, 0.3), GL, 9, 6); m.box(Vector3(s * 1.05, 1.62, -1.52), Vector3(0.14, 0.5, 0.1), Color("2a1018")); m.at(Vector3(s * 1.05, 2.2, -1.25), Vector3(0, 0, -s * 0.4)); m.box(Vector3.ZERO, Vector3(1.3, 0.24, 0.5), wood)
		m.at(Vector3(s * 1.5, 2.9, 0.4), Vector3(0.75, 0, -s * 0.35)); m.cyl(Vector3(0, 0.5, 0), 0.1, 0.02, 3.0, Color("f7f9ff"), 5); m.box(Vector3(0, 1.0, 0.18), Vector3(0.08, 1.7, 0.5), Color("dfe6f8"), 0.4)      # quills for horns
	m.at(Vector3(0, 2.05, -1.0), Vector3(PI / 2 - 0.3, 0, 0)); m.cyl(Vector3.ZERO, 0.6, 0.6, 0.2, Color("c8283c"), 11); m.cyl(Vector3(0, -0.12, 0), 0.38, 0.38, 0.1, Color("e84a5a"), 9)
	_n("body", m)
	for i in 14:
		var s := Mk.new(); var w := 4.0 - maxf(i - 9, 0) * 0.45; var c := paper.darkened(0.05 * (i % 2))
		if i < 13:
			for k in 4: s.at(Vector3(0, sin(k * 1.4) * 0.22, -1.65 + k * 1.1), Vector3(cos(k * 1.4) * -0.28, 0, 0)); s.box(Vector3.ZERO, Vector3(w, 0.16, 1.2), c); s.box(Vector3(-w * 0.04, 0.1, -0.2), Vector3(w * (0.72 - 0.16 * ((k + i) % 3)), 0.04, 0.12), Color("5a4a52")); s.box(Vector3(w * 0.03, 0.1, 0.16), Vector3(w * 0.7, 0.04, 0.12), Color("5a4a52") if (k + i) % 4 else GL)
			if i % 4 == 2: s.at(Vector3(0, 0.3, 0.9)); s.box(Vector3.ZERO, Vector3(w * 0.7, 0.05, 0.08), Color("2a2a44")); s.at(Vector3(-w * 0.24, 0.34, 0.6), Vector3(0, 0.5, 0)); s.box(Vector3.ZERO, Vector3(0.7, 0.05, 0.12), Color("d8344a")); s.at(Vector3(-w * 0.24, 0.34, 0.6), Vector3(0, -0.9, 0)); s.box(Vector3.ZERO, Vector3(0.7, 0.05, 0.12), Color("d8344a"))      # sign here
		else: s.cyl(Vector3(0, 0, 0), 0.8, 0.8, 0.3, Color("c8283c"), 11); for q in [-1, 1]: s.at(Vector3(q * 0.4, 0, 1.6), Vector3(0, -q * 0.2, 0)); s.box(Vector3.ZERO, Vector3(0.5, 0.1, 2.6), Color("c8283c"))
		var n := _n("seg%d" % i, s); n.top_level = not shown_only; segs.append(n)
	_tail()

func _mk_legacy() -> void:
	rig.glow = Color("7dff9a")
	var beige := Color("cfc3a2"); var dark := Color("3a3a34"); var m := Mk.new()          # it has run the payroll since 1974
	m.box(Vector3(0, 0, 0), Vector3(5.6, 6.4, 3.4), beige); m.box(Vector3(0, -3.4, 0), Vector3(6.0, 0.6, 3.8), dark); m.box(Vector3(0, 3.35, 0), Vector3(5.9, 0.4, 3.7), beige.darkened(0.18))
	m.box(Vector3(0, 1.6, -1.72), Vector3(5.0, 2.4, 0.16), dark); m.box(Vector3(0, -0.55, -1.75), Vector3(3.4, 1.5, 0.2), Color("10261a")); for s in [-1, 1]: m.box(Vector3(s * 0.8, -0.35, -1.88), Vector3(0.62, 0.5, 0.06), GL); m.at(Vector3(s * 0.8, 0.02, -1.9), Vector3(0, 0, s * 0.35)); m.box(Vector3.ZERO, Vector3(0.95, 0.14, 0.08), GL); m.at()
	for k in 5: m.box(Vector3(-0.9 + k * 0.45, -1.02 + 0.08 * (k % 2), -1.88), Vector3(0.3, 0.14, 0.06), GL)
	m.box(Vector3(0, -1.9, -1.78), Vector3(4.4, 0.7, 0.24), dark); for k in 9: m.box(Vector3(-1.9 + k * 0.475, -1.9, -1.93), Vector3(0.3, 0.3, 0.08), [Color("ff5a4a"), Color("ffc93d"), GL][k % 3])
	m.box(Vector3(0, -2.75, -1.78), Vector3(3.0, 0.22, 0.2), Color("11130f")); for s in [-1, 1]: for k in 6: m.box(Vector3(s * 2.84, 2.2 - k * 0.8, 0), Vector3(0.1, 0.3, 2.6), dark)
	m.at(Vector3(1.6, 4.1, 0.4), Vector3(0, 0, -0.14)); m.cyl(Vector3.ZERO, 0.1, 0.1, 1.6, dark, 5); m.ball(Vector3(0, 0.9, 0), Vector3.ONE * 0.3, GL, 7, 5)
	var b := _n("body", m, Vector3(0, half, 0))
	for s in [-1, 1]:
		var r := Mk.new(); r.at(Vector3.ZERO, Vector3(PI / 2, 0, 0)); r.cyl(Vector3.ZERO, 1.0, 1.0, 0.2, Color("8a5a3c"), 18); r.cyl(Vector3(0, -0.06, 0), 0.62, 0.62, 0.26, Color("d8d2c0"), 14); r.cyl(Vector3(0, -0.12, 0), 0.22, 0.22, 0.3, dark, 8); r.at(); for k in 3: var a := k * TAU / 3; r.box(Vector3(cos(a) * 0.42, sin(a) * 0.42, -0.2), Vector3(0.24, 0.24, 0.12), dark)
		_n("reel" + ("l" if s < 0 else "r"), r, Vector3(s * 1.25, 1.6, -1.9), b)
		var a := Mk.new(); a.cyl(Vector3(s * 0.5, -0.2, 0), 0.5, 0.5, 1.0, dark, 9); for k in 4: a.cyl(Vector3(s * 0.9, -1.2 - k * 0.55, -0.1 * k), 0.95, 0.95, 0.2, Color("b8bfcc"), 14); a.cyl(Vector3(s * 0.9, -1.45 - k * 0.55, -0.1 * k), 0.4, 0.4, 0.4, dark, 8)
		a.at(Vector3(s * 0.9, -4.0, -0.8), Vector3(0.3, 0, 0)); a.box(Vector3.ZERO, Vector3(1.9, 1.9, 0.45), Color("2b3a6a")); a.box(Vector3(0, 0.5, -0.24), Vector3(1.3, 0.8, 0.08), Color("f4f1ea")); a.box(Vector3(0, -0.6, -0.24), Vector3(0.9, 0.6, 0.08), Color("b8bfcc"))      # floppy fists
		_n("arm" + ("l" if s < 0 else "r"), a, Vector3(s * 2.9, 1.8, 0), b)
	for q in 5: var c := Mk.new(); for k in 5: c.at(Vector3(sin(k * 0.9 + q) * 0.24, -0.45 - k * 0.7, 0), Vector3(0, 0, cos(k * 0.9 + q) * 0.3)); c.cyl(Vector3.ZERO, 0.17, 0.17, 0.85, [Color("2a2a30"), Color("c8483a"), Color("3a5aa8")][q % 3], 6); _n("leg%d" % q, c, Vector3(-2.0 + q, -3.5, 0.3 * (q % 2)), b)
	for k in 7:
		var s := Mk.new(); s.box(Vector3.ZERO, Vector3(1.5, 0.7, 0.05), Color("efe0b4")); for q in 12: if (q * 7 + k * 3) % 5 < 2: s.box(Vector3(-0.6 + (q % 6) * 0.24, 0.14 - int(q / 6) * 0.26, -0.03), Vector3(0.09, 0.17, 0.04), Color("3a3020"))
		_n("sh%d" % k, s)

var lure: Rig
func _mk_deepfake() -> void:
	rig.glow = Color("ff6af0")
	var skin := Color("2b2350"); var m := Mk.new()
	m.ball(Vector3(0, 0.3, 0.6), Vector3(3.3, 2.9, 3.9), skin, 12, 9, 0.05); m.ball(Vector3(0, 0.9, -1.6), Vector3(2.7, 1.9, 2.3), skin.lightened(0.05), 11, 8, 0.05); m.ball(Vector3(0, -0.5, -2.6), Vector3(2.0, 0.9, 1.4), Color("7a1f4a"), 9, 6)
	for k in 9: var a := (k - 4) * 0.3; m.at(Vector3(sin(a) * 2.2, 0.35, -1.7 - cos(a) * 1.9), Vector3(PI - 0.1, 0, a * 0.4)); m.cyl(Vector3(0, 0.6, 0), 0.24, 0.0, 1.5 + 0.4 * ((k + 1) % 2), Color("e8f4ff"), 5)
	for s in [-1, 1]: m.at(); m.ball(Vector3(s * 1.6, 1.9, -2.5), Vector3.ONE * 0.52, Color("d8e8f4"), 9, 7); m.ball(Vector3(s * 1.72, 1.95, -2.92), Vector3.ONE * 0.24, GL, 7, 5); for k in 5: m.ball(Vector3(s * (3.15 - k * 0.12), 0.5 - 0.1 * k, -0.8 + k * 0.9), Vector3.ONE * (0.24 - k * 0.02), GL, 6, 4)
	for k in 5: m.at(Vector3(0, 3.0 - 0.18 * k * k * 0.5, 0.2 + k * 0.8), Vector3(0.5 + k * 0.1, 0, 0)); m.cyl(Vector3(0, 0.5, 0), 0.2, 0.02, 2.0 - k * 0.24, Color("8a4ac8"), 4)
	var p := Vector3(0, 2.6, -1.8); var a0 := 0.0; m.at()
	for k in 7: var u := Vector3(0, cos(a0), -sin(a0)); m.at(p + u * 0.55, Vector3(-a0, 0, 0)); m.cyl(Vector3.ZERO, 0.2 - k * 0.018, 0.18 - k * 0.018, 1.2, skin.lightened(0.16), 6); p += u * 1.08; a0 += 0.36
	var b := _n("body", m, Vector3(0, half, 0)); b.set_meta("tip", p)
	var j := Mk.new(); j.ball(Vector3(0, -0.7, -1.4), Vector3(2.5, 0.9, 2.4), skin.darkened(0.12), 11, 6, 0.04); for k in 9: var a := (k - 4) * 0.3; j.at(Vector3(sin(a) * 2.1, -0.35, -1.5 - cos(a) * 1.9), Vector3(0.1, 0, -a * 0.4)); j.cyl(Vector3(0, 0.5, 0), 0.24, 0.0, 1.3 + 0.5 * (k % 2), Color("e8f4ff"), 5)
	_n("jaw", j, Vector3(0, -0.9, -0.6), b)
	var t := Mk.new(); t.ball(Vector3(0, 0, 0.8), Vector3(0.8, 1.1, 1.6), skin, 8, 6); for s in [-1, 1]: t.at(Vector3(0, s * 1.0, 2.6), Vector3(s * 0.6, 0, 0)); t.box(Vector3.ZERO, Vector3(0.16, 2.0, 1.5), Color("8a4ac8"), 0.5 if s < 0 else 1.0)
	_n("tail", t, Vector3(0, 0.3, 4.0), b)
	for s in [-1, 1]: var f := Mk.new(); for k in 4: f.at(Vector3(s * (0.8 + k * 0.1), 0, k * 0.5), Vector3(0, s * (-0.2 - k * 0.22), 0)); f.box(Vector3(s * 0.7, 0, 0), Vector3(2.2 - k * 0.3, 0.12, 0.44), Color("8a4ac8") if k % 2 else Color("6a3aa8")); _n("fin" + ("l" if s < 0 else "r"), f, Vector3(s * 2.8, -0.1, 0.4), b)
	lure = Look.of(null); lure.scale = Vector3.ONE * 1.15; lure.swim = true; b.add_child(lure); lure.position = p - Vector3(0, 2.2, 0)          # you, waving

# ------------------------------------------------------------------ visuals (all clients)
func visuals(dt: float) -> void:
	if not shown_only: _spring_palette()
	bt += dt
	intro = maxf(intro - dt, 0.0); cast_t = maxf(cast_t - dt, 0.0); if cast_t <= 0.0: casting = -1
	var mv := position - last_pos; last_pos = position; Feel.straighten(self)
	spd = lerpf(spd, mv.length() / maxf(dt, 0.001), 1.0 - exp(-dt * 8.0))
	rig.rotation.y = yaw
	if not shown_only: rig.position = smooth.at(position) - position if Net.is_host and type != "gridlock" else Vector3.ZERO      # every frame anew: what is left over from a hit would grow with the next one
	rig.atk = move_toward(rig.atk, 0.0, dt * 1.8)
	shell_t = maxf(shell_t - dt, 0.0)
	var a := Color(rig.glow, 0.25 if phase == 1 else 0.6)
	if winding or mode == "charge": a = Color(1, 0.2, 0.25, 0.9)
	elif seal != "": a = Color(1.0, 0.82, 0.3, 1.0)
	elif ploy.on: a = Color(0.5, 0.89, 1.0, 1.0)
	elif open_t > 0.0: a = Color(1.0, 1.0, 1.0, 0.5 + 0.4 * sin(bt * 20.0))
	elif st & 1: a = Color(1.0, 0.45, 0.1, 0.8)
	if not shown_only:
		if hoa_hit == null: _contact(dt, position - mv)
		_show_seal(dt); ploy.show(dt)
	rig.fx(flash * 0.16, a, Color(0.6, 0.85, 1.1) if frozen else Color.WHITE)
	root.scale = Vector3.ONE * maxf(1.0 - pow(intro / 2.2, 2.0), 0.02)
	_pose(dt, mv)
	if not shown_only and not type in SNAKES: Feel.bend(self, dt)
	if hoa_hit != null and not shown_only:
		hoa_hit.sync()
		_contact(dt, position - mv)
		_hoa_last_sweep = false

func _pose(dt: float, mv: Vector3) -> void:
	## How the body holds itself.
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
		"gridlock", "terms": if not shown_only: _snake()
		"legacy":
			B.position.y = half + sin(t * 1.1) * 0.35; B.rotation = Vector3(-rig.atk * 0.12, 0, sin(t * 0.8) * 0.03); var back := -9.0 if mode == "tape" else 2.0 + rig.atk * 8.0; nodes.reell.rotation.z += dt * back; nodes.reelr.rotation.z += dt * back * 0.8
			nodes.arml.rotation = Vector3(sin(t * 1.1) * 0.08 + rig.atk * 1.5, 0, -0.06); nodes.armr.rotation = Vector3(cos(t * 1.1) * 0.08 + rig.atk * 1.5, 0, 0.06)
			for k in 5: nodes["leg%d" % k].rotation = Vector3(sin(t * 1.4 + k) * 0.18 + spd * 0.03, 0, cos(t * 1.2 + k * 1.3) * 0.12)
			for k in 7: var an := t * 0.6 + k * TAU / 7; var rr := 5.6 + rig.atk * 2.5; nodes["sh%d" % k].position = Vector3(cos(an) * rr, half - 0.5 + sin(t * 1.4 + k * 1.9) * 2.2, sin(an) * rr); nodes["sh%d" % k].rotation = Vector3(sin(t + k) * 0.2, -an - PI / 2, 0.1)
			if mode == "tape" and randf() < 0.6 and not shown_only: var an := randf() * TAU; Fx.p(center() + Vector3(cos(an) * 8.0, randf_range(-5, 5), sin(an) * 8.0), Vector3(-cos(an), 0, -sin(an)) * 9.0, Color("7dff9a"), 0.8, 0.26, 0.05)
		"deepfake":
			var rush := 1.0 if mode == "charge" else 0.0; B.position.y = half + sin(t * 1.2) * 0.3; B.rotation = Vector3(clampf(mv.y / maxf(dt, 0.001) * 0.05, -0.7, 0.7) if not shown_only else 0.0, sin(t * (2.0 + spd * 0.3)) * 0.06, sin(t * 0.7) * 0.05)
			nodes.jaw.rotation.x = -(0.12 + 0.08 * sin(t * 1.7) + rig.atk * 0.5 + rush * 0.35 + (0.4 if winding else 0.0)); nodes.tail.rotation.y = sin(t * (2.4 + spd * 0.5)) * 0.45; nodes.finl.rotation = Vector3(0, 0, -0.2 + sin(t * 2.2) * 0.35); nodes.finr.rotation = Vector3(0, 0, 0.2 - sin(t * 2.2) * 0.35)
			lure.animate(dt, 0.0); lure.rotation = Vector3(0, PI * 0.12 * sin(t * 0.7), sin(t * 1.3) * 0.12); lure.position = B.get_meta("tip") - Vector3(0, 2.2 - sin(t * 1.6) * 0.15, 0); lure.fx(0.0, Color("ff6af0", 0.9 if fmod(t, 3.1) < 0.12 else 0.4)); if randf() < 0.004: lure.arm.r = 1.0
			if randf() < 0.25 and not shown_only: Fx.p(center() + Fx.rv() * 3.4, Vector3(0, 2.4, 0), Color(0.8, 0.95, 1.0, 0.6), 1.6, 0.22, 0.08)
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
		"hoa":
			if hoa_visual:
				var focus: Node3D = target if Net.is_host else Game.peer_node(hoa_visual.focus_pid)
				var aim := 0.0
				if is_instance_valid(focus) and not shown_only:
					var lead := focus.global_position - global_position
					if "velocity" in focus: lead += focus.velocity * 0.22
					aim = clampf(wrapf(atan2(-lead.x, -lead.z) - yaw, -PI, PI), -1.3, 1.3)
				hoa_visual.pose(dt, mv, yaw, aim, "charge" if _hoa_last_sweep else mode, phase, rig.atk, shown_only)
				return
			rig.spin += dt * (2.0 + spd * 0.75); var s := sin(rig.spin); B.position.y = 5.0 + absf(cos(rig.spin)) * 0.3 * g + sin(t * 1.6) * 0.06 - rig.atk * 0.7; B.rotation = Vector3(-0.05 * g - rig.atk * 0.12, 0, s * 0.07 * g)
			for q in 4: nodes["leg%d" % q].rotation.x = (s if q in [0, 3] else -s) * 0.6 * g
			nodes.arml.rotation = Vector3(sin(t * 1.2) * 0.07 + rig.atk * 0.8, 0.15, 0); nodes.armr.rotation = Vector3(cos(t * 1.2) * 0.07 + rig.atk * 0.8, -0.15, 0)
			for k in 5: var an := -t * 0.7 + k * TAU / 5; nodes["sh%d" % k].position = Vector3(cos(an) * 5.4, 6.4 + sin(t * 1.5 + k * 2.0) * 1.2, sin(an) * 5.4); nodes["sh%d" % k].rotation = Vector3(0.2, -an - PI / 2, sin(t + k) * 0.2)
			if randf() < 0.2 and not shown_only: Fx.p(center() + Basis(Vector3.UP, yaw) * Vector3(1.9, 7.0, 0.9), Vector3(0.6, 2.4, 0), Color(0.6, 0.6, 0.65, 0.6), 1.6, 0.4, 1.4, 0.0, 0.4, 0.2)
		"headhunter":
			B.position.y = half + sin(t * 1.4) * 0.35; B.rotation = Vector3(-0.12 * g, sin(t * 0.7) * 0.06, 0)
			nodes.armr.rotation = Vector3(sin(t * 1.1) * 0.08 + rig.atk * 1.5, 0.1 - rig.atk * 0.9, -0.1); nodes.arml.rotation = Vector3(sin(t * 1.3 + 1.0) * 0.1 + rig.atk * 0.3, 0, 0.08); nodes.head.rotation = Vector3(sin(t * 0.9) * 0.06, sin(t * 0.6) * 0.18, 0)
			for k in 6: var an := t * 0.8 + k * TAU / 6; var rr := 3.8 + rig.atk * 3.0; nodes["sh%d" % k].position = Vector3(cos(an) * rr, half - 0.8 + sin(t * 1.6 + k * 1.7) * 1.4, sin(an) * rr); nodes["sh%d" % k].rotation = Vector3(sin(t + k) * 0.3, -an - PI / 2, 0.1)
		"innerpeace":
			B.position.y = half + sin(t * 0.9) * 0.4; nodes.head.rotation = Vector3(0.06 + sin(t * 0.8) * 0.05, 0, 0); nodes.halo.rotation.z = t * (0.35 + phase * 0.3)
			for q in 2: nodes["ring%d" % q].rotation.y = t * (0.3 if q else -0.22); nodes["ring%d" % q].position.y = B.position.y - 2.5 + q * 0.3; nodes["ring%d" % q].scale = Vector3.ONE * (1.0 + rig.atk * 0.25)
			for k in 6: var s := 1 if k % 2 else -1; var lift := [0.15, -0.25, 0.75][int(k / 2)] as float; nodes["arm%d" % k].rotation = Vector3(-rig.atk * 0.4, s * 0.25, s * (lift + sin(t * 1.1 + int(k / 2)) * 0.1 + rig.atk * 0.45))
		"burnrate":
			rig.spin += dt * (1.6 + spd * 0.55); var s := sin(rig.spin); B.position.y = 5.0 + absf(cos(rig.spin)) * 0.25 * g - rig.atk * 0.5; B.rotation = Vector3(-0.06 * g - rig.atk * 0.25, s * 0.08 * g, 0)
			nodes.legl.rotation.x = s * 0.5 * g; nodes.legr.rotation.x = -s * 0.5 * g; nodes.arml.rotation = Vector3(-s * 0.4 * g + rig.atk * 1.9, 0, -0.12); nodes.armr.rotation = Vector3(s * 0.4 * g + rig.atk * 1.9, 0, 0.12); nodes.head.rotation = Vector3(sin(t) * 0.05, sin(t * 0.6) * 0.2, 0)
			if randf() < 0.5 and not shown_only: Fx.p(center() + Basis(Vector3.UP, yaw) * Vector3(1.9 if randf() < 0.5 else -1.9, 4.6, 0.5), Vector3(0, 4.5, 0), Color("ff9a3d") if randf() < 0.6 else Color(0.2, 0.17, 0.17, 0.7), 1.3, 0.5, 1.5, -1.0, 0.4, 0.2)
		"bluescreen":
			B.position.y = half + sin(t * 1.1) * 0.4; var j := 1.0 if fmod(t, 2.3) < 0.14 or rig.atk > 0.6 else 0.0; B.position.x = j * sin(t * 90.0) * 0.4; B.rotation = Vector3(0, sin(t * 0.5) * 0.12, j * 0.06)
			for k in 3: var n: Node3D = nodes["tear%d" % k]; n.visible = j > 0.0 or fmod(t + k * 0.7, 1.9) < 0.1; n.position = Vector3(sin(t * 40.0 + k * 9.0) * 0.8, B.position.y + sin(t * 13.0 + k * 2.0) * 2.4, -0.2)
			for k in 9: var an := snappedf(t * 0.7, 0.12) + k * TAU / 9; var n: Node3D = nodes["sh%d" % k]; n.position = (Vector3(cos(an) * 6.2, half + sin(t * 1.3 + k * 2.1) * 3.0, sin(an) * 3.4 + 0.6) * 2.0).round() * 0.5; n.rotation = Vector3.ZERO
			for k in 4: nodes["leg%d" % k].rotation = Vector3(sin(t * 1.5 + k) * 0.2 + spd * 0.03, 0, cos(t * 1.2 + k * 1.3) * 0.12)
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
	var step := 4.6 if type == "gridlock" else 3.9; var want := step; var acc := 0.0; var idx := 0; var prev := hp3
	for i in range(1, trail.size()):
		var q := trail[i]; var d := prev.distance_to(q)
		while acc + d >= want and idx < segs.size():
			var p := prev.lerp(q, (want - acc) / maxf(d, 0.001))
			var s: Node3D = segs[idx]
			var f: float = parts_e[idx + 1].flash; parts_e[idx + 1].flash = move_toward(f, 0.0, get_process_delta_time() * 7.0)
			s.global_position = p; s.global_basis = Combat._look(prev - q).scaled(Vector3.ONE * (1.0 + f * 0.13)); parts_e[idx + 1].global_position = p - Vector3.UP * 0.4
			idx += 1; want += (4.7 if idx < 11 else 3.8) if type == "gridlock" else step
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
	elif hoa_hit != null:
		if not rammed and (mode == "charge" or _hoa_last_sweep) and hoa_hit.ram(was, position, yaw, ram_w(), pl.global_position):
			rammed = true
			pl.hurt(30.0 * dm, 0, Vector3(-sin(yaw), 0, -cos(yaw)) * 18.0 + Vector3.UP * 13.0, self)
	elif ram_t > 0.0:
		if mode != "charge": ram_t -= dt
		var a := Vector2(was.x, was.z); var b := Vector2(position.x, position.z); var p := Vector2(pl.global_position.x, pl.global_position.z)
		if rammed or absf(pl.global_position.y - position.y) > half + 2.5 or Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) > ram_w(): return
		rammed = true
		pl.hurt(30.0 * dm, 0, Vector3(-sin(yaw), 0, -cos(yaw)) * 18.0 + Vector3.UP * 13.0, self)

func center() -> Vector3:
	return global_position + Vector3.UP * half

func reflects(p, at: Vector3) -> bool:
	if type == "hermit" and shell_t > 0.0:
		Fx.sparks(at, Color.WHITE, 8, 10.0); Sfx.at("bounce", at, -6.0)
		if bump_cd <= 0.0: bump_cd = 0.5; Fx.word(at, Loc.t("DEFLECTED") if p else Loc.t("SHELL"), Color("ffe27a"))      # what is instant only loses its force
		return true
	return false

func armor_at(_p: Vector3) -> float:
	return (0.12 if shell_t > 0.0 else 1.0) * (open_k if open_t > 0.0 else 1.0)

# ------------------------------------------------------------------ seals, see Floors.SEALS
const OPENED := 1.5            # how much more it takes for a moment after a seal broke
const OPEN_T := 5.0
const PATIENCE := 20.0         # after that a seal gives up by itself: nobody is ever stuck
const SPOT_R := 5.0            # the golden circle
const SPOT_T := 3.0            # seconds in it until it moves
var broken := 0                # seals behind you
var seal := ""                 # the one that is closed right now
var seal_have := 0.0; var seal_goal := 1.0
var open_t := 0.0; var open_k := OPENED
var jinx_t := 14.0              # seconds until it sends out something that does not hurt, see Jinx
var ploy := Ploy.new(self)     # what it does now and then that asks for more than damage
var reel_t := 0.0              # host: too dazed to move, after somebody has dealt with that
var ties: Array = []           # who holds it
var spot := Vector3.INF; var spot_node: MeshInstance3D
# host only
var seal_t := 0.0; var hush := 0.0; var sign_t := 0.0; var told := 0.0; var told_t := 0.0

func sealed() -> bool: return seal != "" or ploy.on
func guard_word() -> String: return Loc.t("SEALED") if seal != "" else Loc.t("INVINCIBLE")
func close_by() -> bool: return Game.player != null and Game.player.global_position.distance_to(arena) < arena_r + 60.0      # what is done to a screen is not for a friend on the other side of the map
func _left(h: float) -> float:
	## Damage stops where a seal closes. What a blow has left over does not go through it.
	if sealed(): return hp
	if not shown_only and line() > 0.0: h = maxf(h, minf(line() * maxhp, hp))
	h = ploy.stop(h)
	var all := Floors.seals(type); if broken >= all.size() or shown_only or Game.practice: return h
	var line := Floors.seal_at(broken, all.size()) * maxhp; if h > line: return h
	_close(all[broken]); return minf(hp, line)

func _close(k: String) -> void:
	_act("seal", [k, Floors.seal_goal(k, party), broken]); seal_t = 0.0; hush = 0.0; told = 0.0
	if k == "staff": _hold_on(int(seal_goal))
	elif k == "visit": _move_spot()

func _hold_on(n: int) -> void:
	var l: Array = (CREW[type][0] + CREW[type][1]).map(func(q): return q.trim_suffix("!")); var lv := Enemies.I.level_at(arena, true); var turn := randf() * TAU; var no := broken
	for i in n:
		var t: String = l[(i + broken) % l.size()]; var a := turn + i * TAU / n; var q := _gnd(arena + Vector3(cos(a), 0, sin(a)) * 21.0); _tele(q, 2.4, 0.9, 0.0)
		if type == "deepfake": q.y += randf_range(3.0, 9.0)
		elif EnemyDB.E[t].ai == "fly": q.y += 6.0
		sched(0.9, func(): if seal == "staff" and broken == no: _act("tie", [Enemies.I.spawn(t, q, lv).eid]))

func _move_spot() -> void:
	var from := spot if spot.is_finite() else position; var q := from
	for i in 12:      # far enough to walk, and never under the boss
		var a := randf() * TAU; q = _gnd(arena + Vector3(cos(a), 0, sin(a)) * randf_range(8.0, 22.0))
		if q.distance_to(from) > 9.0 and q.distance_to(position) > 9.0 and not World.I.blocked(q.x, q.z, q.y): break
	_act("spot", [q])
func in_spot(p: Vector3) -> bool: return spot.is_finite() and Vector2(p.x - spot.x, p.z - spot.z).length() < SPOT_R and absf(p.y - spot.y) < 6.0

func struck(dmg: float, fl: int) -> void:
	## Host only: somebody hit it, however little of that got through.
	hush = 0.0
	if seal == "stamp": seal_have += 3.0 if dmg > maxhp * 0.01 else 1.0
	elif seal == "turns":      # a signature takes a moment. Who has only one module gets there as well, the long way
		if fl & 4 and bt - sign_t > 0.2: seal_have += 1.0; sign_t = bt
		elif fl & 12: seal_have += 0.05
func _drain(d: float, by: int, el: int) -> void:
	if by != 0: hush = 0.0
	super(d, by, el)

func _tend(dt: float) -> void:
	hush += dt; if seal == "": return
	seal_t += dt; var was := seal_have
	match seal:
		"staff": seal_have = ties.filter(func(i): return not Enemies.I.by_id.has(i)).size()
		"air": seal_have = maxf(seal_have + (dt if hush < 1.0 else -dt), 0.0)
		"visit":
			if _alive().any(func(p): return in_spot(p.global_position)): seal_have += dt
			if int(seal_have / SPOT_T) != int(was / SPOT_T) and seal_have < seal_goal: _move_spot()
	if seal_have >= seal_goal or seal_t > PATIENCE: act_cd = maxf(act_cd, 2.5); _act("open", [broken + 1]); return
	told_t -= dt; if told_t <= 0.0 and seal_have != told: told = seal_have; told_t = 0.2; if Net.online: _act("have", [seal_have])

func seal_state() -> Array: return [broken, seal, seal_have, seal_goal, ties, spot]
func reseal(l: Array) -> void:      # joined in the middle of it
	if hoa_visual and saved.has("hoa"):
		var h: Dictionary = saved.hoa
		intro = h.intro
		if type == "hoa":
			# Periodic world snapshots must not rearm a charge that already hit.
			if mode != h.mode and hoa_hit != null:
				if h.mode == "charge": rammed = false
				hoa_hit.reset_run(Game.player.global_position if Game.player else Vector3.INF)
			mode = h.mode
		hoa_visual.restore(h)
	if l.size() < 6: return
	broken = l[0]; seal = l[1]; seal_have = l[2]; seal_goal = l[3]; ties = l[4].duplicate(); _put_spot(l[5])
func _put_spot(q: Vector3) -> void:
	if is_instance_valid(spot_node): spot_node.queue_free()
	spot_node = null; spot = q
	if q.is_finite(): spot_node = Combat.I._tele_node(q, SPOT_R, Color("ffd23f"))
func _exit_tree() -> void: _put_spot(Vector3.INF); ploy._close(-1)

func _show_seal(dt: float) -> void:
	open_t = maxf(open_t - dt, 0.0)
	if seal == "": return
	if spot_node: spot_node.material_override.set_shader_parameter("prog", fmod(seal_have, SPOT_T) / SPOT_T)
	if fmod(bt, 0.5) >= dt: return
	Fx.shell(center(), rad * 1.7, Color("ffd86a"), 0.5)
	if spot_node: Fx.beam(spot, spot + Vector3.UP * 14.0, Color("ffd23f"), 0.5, 0.5)
	for i in ties: var e = Enemies.I.by_id.get(i); if e: Fx.beam(center(), e.center(), Color("ffd86a"), 0.22, 0.5); e.shown = 1.0

func on_act(n: String, args: Array) -> void:
	if n == "hoa_move":
		if type == "hoa" and hoa_visual: hoa_visual.begin(args[0], args[1], args[2], args[3])
		return
	if n == "jinx": Jinx.come(self, args); return
	if ploy.heard(n, args): return
	if type == "hoa" and hoa_visual: hoa_visual.cue(n, args)
	rig.atk = 1.0
	match n:
		"build": casting = args[0]; cast_t = args[1]; Fx.shell(center(), rad * 3.4, Mods.RARITY_COLOR[5] if casting == 0 else rig.glow, 0.7); Sfx.at("wind", position, 0.0)
		"shell": shell_t = args[0]
		"seal": seal = args[0]; seal_goal = args[1]; broken = args[2]; seal_have = 0.0; ties = []; Fx.shell(center(), rad * 4.0, Color("ffd86a"), 0.8); Sfx.at("clang", position, 2.0); Game.toast(Loc.t(Floors.SEALS[seal][0]), Color("ffd86a"), Floors.SEALS[seal][2], Loc.t(Floors.SEALS[seal][1]))
		"have": seal_have = args[0]
		"tie": ties.append(args[0])
		"spot": _put_spot(args[0]); Sfx.at("ring", args[0], -4.0)
		"open": broken = args[0]; seal = ""; ties = []; _put_spot(Vector3.INF); open_t = OPEN_T; open_k = OPENED; Fx.shell(center(), rad * 5.0, Color("ffd86a"), 0.5); Fx.debris(center(), Color("ffd86a"), 30, 12.0); Fx.I.add_shake(0.5); Sfx.at("boom_big", position, 0.0); Feel.opened(self)
		"mode":
			# The host moves before visuals. Sample the last segment with the
			# folded arms once, then let the brake animation unfold them.
			_hoa_last_sweep = hoa_hit != null and mode == "charge" and args[0] == "" and position != last_pos
			mode = args[0]
			if mode == "charge": rammed = false; ram_t = 0.25
			if hoa_hit != null:
				if not _hoa_last_sweep: hoa_hit.reset_run(Game.player.global_position if Game.player else Vector3.INF)
				ram_t = 0.0
		"burst": Fx.debris(args[0], Color("7a5a40"), 16, 11.0); Fx.shell(args[0], 4.5, rig.glow, 0.35, true); Fx.smoke(args[0], Color(0.5, 0.46, 0.42), 6, 1.6); Sfx.at("boom", args[0], -4.0)
		"phase":
			phase = args[0]; if Barrage.I: Barrage.I.leave(self)      # a moment of quiet, and then the other five
			Fx.shell(center(), 24.0, rig.glow, 0.9); Fx.I.add_shake(1.0); Sfx.at("roar_" + tune(type), position, 4.0); if args[1] != "": Game.toast(Loc.t(args[1]), rig.glow)
		"wave": wave = args[0]; wave_t = 0.0; Fx.shell(center(), rad * 5.0, rig.glow, 0.6); Sfx.at("call_" + tune(type), position, 0.0)
		"purge": Fx.shell(args[0], args[1], rig.glow, 0.6); Combat.I.sweep(args[0], args[1]); Sfx.at("boom_big", args[0], -2.0)
		"warp": var c := center(); Fx.shell(c, rad * 2.0, rig.glow, 0.4); position = args[0]; net_pos = position; last_pos = position; Fx.shell(center(), rad * 2.6, rig.glow, 0.4); Fx.beam(c, center(), rig.glow, 0.8, 0.3); Sfx.at("blink", position, 2.0)
		"hush": if Barrage.I: Barrage.I.leave(self)
		"roar": Sfx.at("roar_" + tune(type), position, 2.0)
		"call": Sfx.at("call_" + tune(type), position, 2.0)
		"ink": Realms.I.ink = args[0]; for i in 26: Fx.p(center() + Fx.rv() * 4.0, Fx.rv() * 9.0, Color(0.05, 0.01, 0.1, 0.9), 4.0, 1.5, 5.0, 0.0, 1.2, 0.0, 0.0, 2.0)
		"healed": Fx.shell(center(), 9.0, Color("7dff9a"), 0.7); Fx.number(center() + Vector3.UP * 5.0, 0, Color("7dff9a"), true, Loc.t("RESTORED")); Sfx.at("drink", position, 2.0)

# ------------------------------------------------------------------ attacks (host)
func sched(delay: float, f: Callable) -> void: queue.append([bt + delay, f])
func later(s: float, f: Callable) -> void: sched(s, f)
func _act(n: String, args := []) -> void: Net.cast_all("bact", [eid, n, args])
func _tele(p: Vector3, r: float, d: float, dmg: float, el := 0) -> void: Net.cast_all("tele", [eid, p, r, d, dmg, el])
func _line(p: Vector3, dir: Vector3, l: float, w: float, d: float, dmg: float, el := 0, sky := false) -> void: Net.cast_all("line", [eid, p, dir.normalized(), l, w, d, dmg, el, sky])
func _ring(p: Vector3, r: float, sp: float, dmg: float, el := 0) -> void: Net.cast_all("ring", [eid, p, r, sp, dmg, el])
func _zone(k: String, p: Vector3, r: float, ttl: float, dmg: float) -> void: Net.cast_all("ezone", [eid, k, p, r, ttl, dmg])
func _cast(slots: Array, from: Vector3, dir: Vector3, nth := 0, soft := 1.0) -> void:      # nth: a row with several attacks in it goes on with the next one. soft: part of the damage
	power.grow = Floors.arm(slots, eid, false, Floors.force_of(Geo.boss_level(type))); power.pot.cap = maxi(slots.size(), 1); power.set_slots(slots); power.mana = 99999
	for _i in nth: power.cast(); power.mana = 99999
	var tree := power.cast()
	soft *= Floors.hit(peak(tree) * Floors.BLOW)
	if not tree.is_empty(): Net.cast_all("ecast", [eid, tree, from, dir.normalized(), randi()] + ([soft, true] if soft != 1.0 else []))

func _gnd(p: Vector3) -> Vector3: return Vector3(p.x, World.I.height(p.x, p.z, p.y) + (0.15 if type == "algorithm" else 0.0), p.z)
func _reach() -> float: return 60.0      # metres outside of its circle where you are still in the fight
func _alive() -> Array: return Sigs.I.prey().filter(func(p): return not p.down and not p is Gags.Bait and not p is Goals.Relic and p.global_position.distance_to(arena) < arena_r + _reach())

func host_tick(dt: float) -> void:
	for n in ["burn", "tox", "wet", "oil", "frz"]: set(n, maxf(get(n) - dt, 0.0))
	chill = maxf(chill - dt * 0.08, 0.0); _soak(Weather.I.at(position), dt)
	_smoulder(dt); _bleed(dt); bleed_t = maxf(bleed_t - dt, 0.0); var drag: float = Combat.I.slow_at(position, true)
	st = (1 if burn > 0 else 0) | (2 if chill > 0.05 else 0) | (8 if tox > 0 else 0) | (16 if wet > 0 else 0) | (32 if oil > 0 else 0)
	frozen = frz > 0.0; hpf = clampf(hp / maxhp, 0, 1)
	if hp <= 0.0: Enemies.I.kill(self, top_hand()); return
	_clock(dt)
	if intro > 0.0: return
	var al := _alive()
	crew_t -= dt
	if crew_t <= 0.0: crew_t = 1.0; _crew()
	away = 0.0 if not al.is_empty() or Floors.endless() else away + dt      # there the wave is lost, not the boss gone
	if away > ((2.5 if Game.unlimited() else maxf(Game.LOST, Story.lament()) + 1.0) if Game.players().all(func(p): return p.down) else _patience()): Enemies.I.despawn(self); return      # a wipe ends it at once, so the rematch can start
	var i := 0
	while i < queue.size():
		if queue[i][0] <= bt: var f: Callable = queue[i][1]; queue.remove_at(i); f.call()
		else: i += 1
	if queue.is_empty():      # a new host has the state but not what was to end it
		winding = false
		if mode == "tape": _act("mode", [""])
	if al.is_empty(): return
	target = al[0]
	for p in al: if p.global_position.distance_to(position) < target.global_position.distance_to(position): target = p
	eyed -= dt; if eyed > 0.0 and is_instance_valid(eye) and eye in al: target = eye
	var brat := Game.peer_node(Emote.dared(self)); if brat and brat in al: target = brat
	_watch(al, dt); _tend(dt)
	if wave < WAVES and wave != 1 and phase < 3 and hpf < waves()[wave]: var k := wave; _act("wave", [k + 1]); _wave(k)
	if phase == 1 and hpf <= line() + 0.0005:
		if ploy.on: ploy.finish(-1)
		_act("phase", [2, ANGER.get(type, "")])
		queue.clear(); todo.clear(); winding = false; if mode in ["brace", "tape"]: _act("mode", [""])
		act_cd = 2.6; trick_t = maxf(trick_t, 5.0)
		if wave < WAVES: _act("wave", [2]); _wave(1)      # nobody helps in a duel
	_move(dt * (0.4 if frozen else 1.0) * drag); ploy.tick(dt)
	act_cd -= dt * drag * (0.5 if frozen else 1.0) * (1.25 if Asc.on(7) else 1.0) * ploy.rate()
	trick_t -= dt * (0.4 if frozen else 1.0) * ploy.rate()
	if trick_t <= 0.0 and not winding and shell_t <= 0.0 and not mode in ["tape", "charge", "brace"]: trick_t = Tricks.wait(self); _cast_build()
	Jinx.tick(self, dt)
	if act_cd <= 0.0 and ploy.ready(): queue.clear(); ploy.begin(ploy.choose()); act_cd = 1.5; trick_t = maxf(trick_t, 4.0)      # instead of an attack
	elif act_cd <= 0.0:
		if al.size() > 1 and brat == null and randf() < 0.4: eye = al[randi() % al.size()]; eyed = 5.0; target = eye      # nobody in a team is safe because somebody else stands closer
		var a := _counter() if hop <= 0.0 and shell_t <= 0.0 else ""
		if a == "" and mate != "" and randf() < 0.35: a = SHARED[mate][randi() % SHARED[mate].size()]
		if a == "":      # each once, in any order, and then all of them again
			if todo.is_empty(): todo = acts(); todo.shuffle(); if todo[0] == last_act: todo.push_back(todo.pop_front())
			a = todo.pop_front()
		last_act = a
		var span: float = call("_a_" + a)
		if type == "hoa": _act("hoa_move", [a, span, _slack(), target.pid])
		act_cd = span + _rest()

func _patience() -> float: return 7.0      # seconds without anybody near before it gives up
func _crew() -> void:
	## Health follows the crowd. Only positive damage earns a roll, not standing in the arena.
	var n := 0
	for p in Game.players():
		var d: float = p.global_position.distance_to(arena)
		if d < arena_r + _reach(): n += 1
		if d < arena_r + 8.0 and not p.down: credit.get_or_add(p.pid, 0.0)
	n = maxi(n, 1); fewer = fewer + 1 if n < party else 0
	if n > party or fewer >= 5: fewer = 0; Net.cast_all("escale", [eid, n])

func state() -> Dictionary:
	var d := {"phase": phase, "wave": wave, "arena": arena, "sig": since_sig, "shell": shell_t, "credit": credit, "shares": shares, "seal": seal_state(), "ploy": ploy.state()}
	if hoa_visual: d.hoa = hoa_visual.snapshot(mode if type == "hoa" else "", intro)
	return d

func take_over() -> void:
	## The old host left mid-fight: start the next attack from a clean slate instead of a stuck one.
	queue.clear(); winding = false; hop = 0.0; goal = Vector3.ZERO; cross = 0.0; act_cd = 2.0; away = 0.0; home = arena; if ploy.on: ploy.finish(-1)      # only the old one knew how far it was
	since_sig = saved.get("sig", 0); credit = saved.get("credit", {}).duplicate(); shares = saved.get("shares", {}).duplicate(true)
	if type != "gridlock": position = Vector3(position.x, World.I.height(position.x, position.z, position.y), position.z)
	_act("mode", [""])
	if seal == "staff" and ties.size() < int(seal_goal): _hold_on(int(seal_goal) - ties.size())
	elif seal == "visit" and not spot.is_finite(): _move_spot()
	if wave > 0 and wave_t < 2.2: _wave(wave - 1, wave_t)      # helpers the old host announced but never got to send

func _foresee(sp: float) -> void:
	## Where will the head break the surface within the next second? Mark the spot, then hit exactly there.
	var q := position; var v := vel; var side := signf(q.y - World.I.height(q.x, q.z, q.y))
	for k in 10:
		if q.distance_to(goal) < 7.0: return
		v = v.normalized().slerp((goal - q).normalized(), 0.17) * sp; q += v * 0.1
		if signf(q.y - World.I.height(q.x, q.z, q.y)) == side: continue
		if k >= 4: var t := (k + 1) * 0.1; cross = t + 0.4; _tele(_gnd(q), 4.5, t, 16.0)
		return

func _move(dt: float) -> void:
	var to := target.global_position - position; to.y = 0; var d := to.length(); var dir := to / maxf(d, 0.01)
	var travel := minf(dt, mode_t) if hoa_hit != null and mode == "charge" else dt
	mode_t = maxf(mode_t - dt, 0.0); reel_t = maxf(reel_t - dt, 0.0)
	if reel_t > 0.0 and not type in SNAKES: return
	if reel_t > 0.0: dt *= 0.15
	if ploy.drives(dt): return
	if type == "terms":      # loops and dives above the island
		if goal == Vector3.ZERO or position.distance_to(goal) < 7.0:
			var c: Vector3 = target.global_position if randf() < 0.6 else arena; var a := randf() * TAU; goal = c + Vector3(cos(a), 0, sin(a)) * randf_range(4, 32); goal.y = arena.y + randf_range(1.5, 15.0)
		var sp: float = def.sp * (1.2 if phase == 2 else 1.0) * (1.45 if mode_t > 0.0 else 1.0); vel = (vel.normalized() if vel.length() > 0.1 else dir).slerp((goal - position).normalized(), clampf(dt * 2.0, 0, 1)) * sp; position += vel * dt; position.y = maxf(position.y, arena.y + 1.2)
		for p in _alive():
			if Fx.I.now - brushed.get(p.pid, -9.0) < 1.2: continue      # it is long, and would hit again with every part that passes
			for s in range(0, segs.size(), 2):
				if p.center().distance_to(parts_e[s].global_position + Vector3.UP * 0.4) < 2.5: brushed[p.pid] = Fx.I.now; Net.send_to(p.pid, "bump", [15.0 * dm, (p.center() - parts_e[s].global_position).normalized() * 14.0 + Vector3.UP * 8.0, eid]); break
		return
	if type == "deepfake": _prowl(dt); return
	if mode == "tape": yaw = lerp_angle(yaw, atan2(-dir.x, -dir.z), dt); return
	if type == "gridlock":
		# swim through the ground in lazy arcs, sometimes breaching right through a player
		if goal == Vector3.ZERO or position.distance_to(goal) < 7.0:
			var c: Vector3 = target.global_position if randf() < 0.55 else arena
			var a := randf() * TAU
			goal = c + Vector3(cos(a), 0, sin(a)) * randf_range(4, 30)
			goal.y = World.I.height(goal.x, goal.z, goal.y) + (randf_range(3, 12) if hop <= 0.0 else -7.0); hop = 1.0 if hop <= 0.0 else 0.0
		var sp: float = def.sp * (1.25 if phase == 2 else 1.0) * (1.5 if mode_t > 0.0 else 1.0)
		vel = (vel.normalized() if vel.length() > 0.1 else dir).slerp((goal - position).normalized(), clampf(dt * 1.9, 0, 1)) * sp
		var was := position.y - World.I.height(position.x, position.z, position.y)
		position += vel * dt
		var now := position.y - World.I.height(position.x, position.z, position.y)
		cross = maxf(cross - dt, 0.0)
		if signf(was) != signf(now): _act("burst", [_gnd(position)])
		elif cross <= 0.0: _foresee(sp)
		return
	if type == "meltdown":
		if hop > 0.0:
			hop -= dt; var k := 1.0 - hop
			position = home.lerp(goal, k); position.y = lerpf(home.y, goal.y, k) + sin(k * PI) * 13.0
			if hop <= 0.0: position = goal; hop = 0.0; _ring(position, 34.0, 19.0, 14.0, 8); Net.cast_all("espl", [eid, position, 6.5, 22.0, 8]); _zone("tox", position, 6.5, 6.0, 8.0); for q in 2: _then(0.25 * q, func(): _v({"f": "ring", "at": _gnd(position) + Vector3.UP * 1.1, "u": _dir(q * 0.1), "n": _many(34), "s": 9.0 - q, "r0": rad, "life": 6.0}))
		yaw = lerp_angle(yaw, atan2(-dir.x, -dir.z), dt * 3.0); return
	if mode == "brace": return     # the lane is drawn from here, so stay here
	if mode == "charge":
		position += goal * 30.0 * travel; position.y = World.I.height(position.x, position.z, position.y)
		if mode_t <= 0.0 or position.distance_to(arena) > arena_r + 4.0: _act("mode", [""])
		return
	yaw = lerp_angle(yaw, atan2(-dir.x, -dir.z), dt * (2.2 if type != "algorithm" else 3.5))
	if shell_t > 0.0: return
	var keep := {"hoa": 10.0, "oldgrowth": 11.0, "abszero": 17.0, "hermit": 10.0, "algorithm": 20.0, "headhunter": 9.0, "innerpeace": 16.0, "burnrate": 9.0, "bluescreen": 19.0, "legacy": 13.0}[type] as float
	if ploy.on and type == "abszero": keep = 2.5; dt *= 1.25      # it comes after you, and that is how it is led
	if ploy.gaze > 0.0: return
	var w := dir * signf(d - keep) * (1.0 if absf(d - keep) > 2.5 else 0.0)
	if type in ["abszero", "algorithm", "headhunter", "bluescreen"]: w = (w + dir.cross(Vector3.UP) * sin(bt * 0.35) * 0.9).limit_length(1.0)
	if type == "hermit": w = (w * 0.5 + dir.cross(Vector3.UP) * signf(sin(bt * 0.4))).limit_length(1.0)
	vel = vel.lerp(w * def.sp, 1.0 - exp(-dt * 2.0))
	var np := position + (vel + Vector3(kbv.x, 0, kbv.z) * 0.2) * dt; kbv *= exp(-dt * 6.0)
	if np.distance_to(arena) > arena_r - 4.0: np = np.lerp(arena, dt)
	np.y = lerpf(position.y, World.I.height(np.x, np.z, np.y), clampf(dt * 5.0, 0, 1)); position = np

func _prowl(dt: float) -> void:
	## It swims, so it comes from above and below as well.
	var o: Vector3 = target.center() - center(); var d := o.length(); var u := o / maxf(d, 0.01); var np := position
	if mode == "charge":
		np += goal * 36.0 * dt
		for p in _alive(): if p.center().distance_to(center()) < rad + 1.0: Net.send_to(p.pid, "bump", [32.0 * dm, goal * 22.0, eid])
		if mode_t <= 0.0: _act("mode", [""])
	else:
		yaw = lerp_angle(yaw, atan2(-u.x, -u.z), dt * 2.6); var w := u * signf(d - 17.0) * (1.0 if absf(d - 17.0) > 2.5 else 0.0) + Vector3(u.z, 0, -u.x) * sin(bt * 0.35) * 0.8 + Vector3.UP * sin(bt * 0.6) * 0.35
		if winding: w = Vector3.ZERO
		vel = vel.lerp(w.limit_length(1.0) * def.sp, 1.0 - exp(-dt * 1.8)); np += (vel + kbv * 0.2) * dt; kbv *= exp(-dt * 6.0)
	var f := Vector2(np.x - arena.x, np.z - arena.z).limit_length(arena_r - 2.0); np.x = arena.x + f.x; np.z = arena.z + f.y; np.y = clampf(np.y, World.I.height(np.x, np.z, np.y) + 0.6, -14.0); position = np

func _aim(p: Node3D, from: Vector3) -> Vector3: return (p.center() - from).normalized()

# ---- spells. Every attack is about SPELL seconds of a bullet hell (Barrage), often on top of marks on the ground. They are written for the city, where
# heat is 1. Closer to home there are fewer shots in each volley, see Tricks.heat, and more time between two of them, see Floors.rush
const SPELL := 6.0
const HURT := 6.5              # of one shot. What a mark on the ground does is about three times that, and less where many of them come one after another
static var INK := {      # what they fire: its look and its two colours, see Barrage
	"hoa": [Barrage.HOUSE, 1, 3], "hermit": [Barrage.PEARL, 9, 5], "oldgrowth": [Barrage.PETAL, 8, 1], "headhunter": [Barrage.MOON, 4, 7], "gridlock": [Barrage.TIRE, 1, 3],
	"innerpeace": [Barrage.PETAL, 6, 1], "meltdown": [Barrage.FLAME, 15, 8], "abszero": [Barrage.STAR, 10, 5], "burnrate": [Barrage.FLAME, 0, 3], "bluescreen": [Barrage.PIXEL, 9, 2],
	"algorithm": [Barrage.HEART, 6, 5], "terms": [Barrage.PAGE, 2, 1], "legacy": [Barrage.CROSS, 8, 2], "deepfake": [Barrage.PEARL, 14, 13], "claude": [0, 0, 1],
}
var heat := 0.0
var todo: Array = []           # attacks still to come before any is repeated
func acts() -> Array: return ACTS[type][phase - 1].duplicate()      # what it does now
func _many(n: float) -> int: return maxi(roundi(n * lerpf(0.42, 1.0, heat)), 1)
func _slack() -> float: return lerpf(1.7, 1.0, rush)
func _pace() -> float: return lerpf(0.85, 1.0, heat)
func _rest() -> float: return lerpf(1.8, 0.7, rush) * (1.0 if phase == 1 else 0.75)      # from one spell to the next
func _then(s: float, f: Callable) -> void: sched(s, func(): if is_instance_valid(target): f.call())      # there is still somebody to do it to
func _beat(step: float, secs: float, f: Callable, at := 0.6) -> void:
	## f again and again for so many seconds, and it is told how often it has been called.
	var gap := step * _slack(); for i in maxi(ceili(secs / gap), 1): _then(at + gap * i, func(): f.call(i))
func _v(d: Dictionary) -> void: var k: Array = INK[type]; Net.cast_all("espray", [eid, {"look": k[0], "c": k[1], "c2": k[2], "size": 0.56, "dmg": HURT, "el": ammo[1]}.merged(d, true)])
func _mouth() -> Vector3: return Tricks.mouth(self)
func _dir(a: float) -> Vector3: return Vector3(sin(a), 0, cos(a))
func _way() -> Vector3: return _dir(randf() * TAU)
func _side() -> float: return 1.0 if randf() < 0.5 else -1.0
func _flat(from: Vector3) -> Vector3: var d: Vector3 = target.global_position - from; d.y = 0.0; return d.normalized() if d.length() > 0.1 else Vector3.FORWARD
func _wheel(n: int, s: float, a: float, o := {}) -> void:
	## Shots all around it. all: as many at home as in the city. What speeds up or slows down keeps its pace, or it would not come back to where it should.
	var v := s if o.has("a") else s * _pace(); _v({"f": "ring", "at": _mouth(), "u": _dir(a), "n": n if o.has("all") and o.all else _many(n), "s": v, "r0": rad * 0.6, "life": minf(62.0 / v, 7.5)}.merged(o, true))
func _volley(n: int, arc: float, s: float, o := {}) -> void:
	## Side by side, at you.
	var v := s if o.has("a") else s * _pace(); var c := _mouth(); var u: Vector3 = target.center() + target.velocity * 0.2 - c; u.y = 0.0; _v({"f": "ring", "at": c, "u": u + Vector3(0.01, 0, 0), "n": maxi(_many(n), 2), "arc": arc, "s": v, "r0": rad * 0.6, "life": 60.0 / v}.merged(o, true))
func _ring_in(n: int, s: float, a: float, o := {}) -> void:
	## Closes in on where you are, all but one side.
	var v := s * _pace(); var r := 24.0; _v({"f": "ring", "at": target.center(), "u": _dir(a), "arc": TAU * lerpf(0.68, 0.84, heat), "n": _many(n), "s": -v, "r0": r, "life": r / v}.merged(o, true))
func _sheet(u: Vector3, n: int, step: float, s: float, gaps: Array, o := {}) -> void:
	## A wall that comes from the side, as high as you are. to: the place it is for.
	var v := s * _pace(); var to: Vector3 = o.get("to", target.global_position); var q := to - u * 27.0; q.y = maxf(_gnd(q).y + 0.9, to.y + 0.95) if type != "deepfake" else to.y + 0.95; _v({"f": "wall", "at": q, "u": u, "n": n, "step": step, "gaps": gaps, "h": 1 + int(heat > 0.3), "up": 1.6, "s": v, "life": 56.0 / v}.merged(o, true))
func _knee(u: Vector3, n: int, step: float, s: float, o := {}) -> void:
	## A row without a gap, as high as your knees. Jump.
	var v := s * _pace(); var to: Vector3 = target.global_position; var q := to - u * 27.0; q.y = _gnd(to).y + 0.5; _v({"f": "wall", "at": q, "u": u, "n": n, "step": step, "h": 1, "s": v, "life": 54.0 / v, "size": 0.7}.merged(o, true))
func _doors(n: int) -> Array:
	## The way through a wall, near the middle, where you are. Two of them, and wider ones, close to home.
	var w := 2 + int(heat < 0.4); var g := randi_range(n / 2 - 5, n / 2 - 1); var out := range(g, g + w); if heat < 0.7: g += randi_range(4, 6); out += range(g, g + w)
	return out
func _shower(n: int, r: float, s: float, u := Vector3.DOWN, o := {}) -> void:
	## Out of the sky, all around you.
	_v({"f": "rain", "at": target.global_position + Vector3.UP * 15.0 - u * Vector3(12, 0, 12), "u": u, "n": _many(n), "r": r, "deep": 5.0, "sd": randi(), "s": s * _pace(), "life": 26.0 / (s * _pace())}.merged(o, true))
func _bomb(q: Vector3, r: float, t: float, n: int, dmg := 24.0) -> void: _tele(q, r, t, dmg, ammo[1]); _v({"wait": t, "f": "ring", "at": q + Vector3.UP, "u": _dir(q.x * 3.1), "n": _many(n), "s": 8.5 * _pace(), "r0": 0.8, "life": 4.5})      # and what flies out of it
func _place(i: int, r0: float, r1: float) -> Vector3:      # where you will be, and every other time somewhere near it
	var q: Vector3 = target.global_position + (_way() * randf_range(r0, r1) if i % 2 else Vector3(target.velocity.x, 0, target.velocity.z).limit_length(16.0) * 0.8); var f := Vector2(q.x - arena.x, q.z - arena.z).limit_length(arena_r); return _gnd(Vector3(arena.x + f.x, q.y, arena.z + f.y))
func _pause(n: int, s: float, t: float, a: float, then: Callable, o := {}) -> void:
	## A ring that flies out and has stopped after t seconds. What becomes of it is up to then(), which gets the places.
	var c := _mouth(); var m := maxi(_many(n), 4); var r := rad * 0.6; _v({"f": "ring", "at": c, "u": _dir(a), "n": m, "s": s, "a": -s / t, "r0": r, "life": t + 0.06}.merged(o, true))
	_then(t, func(): then.call(range(m).map(func(k): return c + _dir(a + k * TAU / m) * (r + s * t * 0.5))))
func _let_go(l: Array, way: Callable, s: float, o := {}) -> void:
	## One shot from each of these places. way: which way each of them goes, by its place and its number.
	if l.is_empty(): return
	var p := PackedVector3Array(); var q := PackedVector3Array(); for k in l.size(): p.append(l[k]); q.append(way.call(l[k], k))
	_v({"f": "list", "at": l[0], "p": p, "q": q, "s": s, "r0": 0.0, "life": minf(58.0 / s, 6.5)}.merged(o, true))
func _linger_at(l: Array, secs: float, o := {}) -> void: _let_go(l, func(_x, _k): return Vector3.UP, 0.02, {"life": secs}.merged(o, true))      # stays where it is
func _heart(l: Array) -> Vector3: return l.reduce(func(a, b): return a + b, Vector3.ZERO) / l.size()      # the middle of these places

func _cast_build() -> void:
	## One of its three powers, on top of everything else: mostly the one with its signature.
	if deck.size() < 3 or shell_t > 0.0: return
	since_sig += 1; var k := 0 if since_sig >= 4 or randf() < 0.45 else 1 + randi() % 2; if k == 0: since_sig = 0
	_build(k)

# ------------------------------------------------------------------ helpers
func _run(d: Vector3, secs: float, far: float, t := 1.05) -> void:
	## Lines up in a red lane, then runs down it.
	# Reach includes the deployed arms, the full cutter radius and the nose.
	if hoa_hit != null: far = secs * 30.0 + 7.2
	_act("mode", ["brace"]); vel = Vector3.ZERO; yaw = atan2(-d.x, -d.z); _line(_gnd(position), d, far, ram_w(), t, 0.0)
	sched(t, func(): goal = d; mode_t = secs; yaw = atan2(-d.x, -d.z); _act("mode", ["charge"]))
## A new phase is a new bar: the share of health at which each of them begins. What is left of a blow that ends one does not touch the next.
func bars() -> Array: return [1.0, 0.5]
func line() -> float: return bars()[phase] if phase < bars().size() else 0.0      # where the one you see ends
func bar(h := hpf) -> float: var top: float = bars()[mini(phase, bars().size()) - 1]; return clampf((h - line()) / (top - line()), 0.0, 1.0)
func waves() -> Array: var l := bars(); return [(1.0 + l[1]) * 0.5, l[1], (l[1] + (l[2] if l.size() > 2 else 0.0)) * 0.5]
const WAVES := 3               # health at which help comes, see waves(). Three times, and never again: nobody has to fight for ever
## Who comes, and what for: something fast at your heels first, then what shoots or flies, then something heavy or a healer. "!" is an elite.
static var CREW := {
	"hoa": [["goose", "goose", "gnome"], ["gnome", "gnome", "goose", "goose"], ["roomba", "roomba", "thug!"]],
	"oldgrowth": [["wolf", "wolf", "owl"], ["treant", "wasp", "wasp"], ["bear", "owl", "gnome!"]],
	"abszero": [["penguin", "penguin", "skier"], ["wisp", "wisp", "wisp"], ["yeti", "wisp", "skier!"]],
	"gridlock": [["tumble", "tumble", "raider"], ["raider", "raider", "scorp"], ["vulture", "vulture", "scorp!"]],
	"meltdown": [["roach", "roach", "hazmat"], ["slime", "slime", "slime"], ["barrel", "barrel", "hazmat!"]],
	"hermit": [["gull", "gull", "tourist"], ["crab", "gull", "gull"], ["jelly", "pirate", "pirate!"]],
	"headhunter": [["zombie", "zombie", "skel"], ["skel", "skel", "ghost", "zombie", "zombie"], ["jacko", "jacko", "ghost!"]],
	"innerpeace": [["monk", "koi"], ["lantern", "monk", "monk"], ["lantern", "koi", "statue"]],
	"burnrate": [["imp", "imp", "salam"], ["imp", "imp", "clock", "salam"], ["rock", "clock", "hottake!"]],
	"bluescreen": [["bug", "bug", "cursor"], ["bug", "bug", "bug", "bug", "cursor"], ["captcha", "cursor", "glitch!"]],
	"algorithm": [["drone", "drone", "suit"], ["suit", "drone", "drone", "riot"], ["lantern", "cam", "riot!"]],
	"terms": [["plane", "plane"], ["plane", "plane", "plane", "angel"], ["cumulus", "angel"]],
	"legacy": [["mole", "canary", "canary"], ["canary", "canary", "canary", "geode", "mole"], ["gaslight", "geode"]],
	"deepfake": [["phish", "phish", "phish"], ["fake", "fake", "shark", "squid"], ["shark", "phish!"]],
}
## Everything a boss does by itself: six attacks until it gets angry, and six others from then on. No two bosses share one, and each asks for something
## else of you: a way of moving, and not only a way out.
static var ACTS := {
	"hoa": [["mow", "hedge", "sprinkle", "bins", "patrol", "parking"], ["fines", "gnomes", "mail", "garage", "meeting", "bylaw"]], "hermit": [["tide", "pearls", "scuttle", "shuffle", "deckchairs", "crumbs"], ["cannons", "boats", "hide", "whirl", "foghorn", "bingo"]],
	"oldgrowth": [["roots", "canopy", "charge", "owls", "fairyring", "furrows"], ["acorns", "seeds", "pollen", "ages", "bramble", "topple"]], "headhunter": [["reap", "souls", "scythes", "graves", "pendulum", "crows"], ["chairs", "ambush", "offers", "contract", "funnel", "severance"]],
	"gridlock": [["traffic", "tires", "pileup", "horns", "slalom", "zipper"], ["redlight", "breach", "roundabout", "exhaust", "fastlane", "detour"]], "innerpeace": [["breathing", "mandala", "gong", "incense", "rake", "stones"], ["inhale", "lotus", "beads", "palms", "koans", "bell"]],
	"meltdown": [["hop", "leak", "spew", "pipes", "dose", "boil"], ["criticality", "halflife", "fallout", "rods", "siren", "scram"]], "abszero": [["flake", "stalactites", "spiral", "snowball", "louver", "blackice"], ["whiteout", "hailstorm", "thermostat", "shatter", "draught", "igloo"]],
	"burnrate": [["flames", "spend", "vent", "goldie_deck", "goldie_takeoff", "goldie_elevator"], ["runway", "margin", "meteors", "burnout", "chart", "goldie_dividend"]], "bluescreen": [["lag", "popups", "crash", "cursor", "recycle", "typing"], ["scan", "tiles", "stackdump", "freeze", "loading", "virus"]],
	"algorithm": [["feed", "ads", "grid", "likes", "gaze", "captcha"], ["mirror", "predict", "recommend", "trending", "echo", "bubble"]], "terms": [["clauses", "print", "sign", "staple", "redact", "flutter"], ["renewal", "dive", "fineprint", "amend", "initials", "tear"]],
	"legacy": [["cards", "stack", "batch", "braid", "panel", "jam"], ["dump", "rollback", "punch", "spool", "cron", "y2k"]], "deepfake": [["sonar", "school", "chomp", "net", "jelly", "undertow"], ["ink", "gulp", "fakes", "lamps", "chorus", "depth"]],
}
## What a boss can do for a partner: attacks that ask for nothing but a place to stand.
static var SHARED := {
	"hoa": ["sprinkle", "gnomes", "mail"], "hermit": ["pearls", "cannons", "foghorn"], "oldgrowth": ["roots", "canopy", "pollen"], "headhunter": ["souls", "scythes", "funnel"], "gridlock": ["pileup"], "innerpeace": ["breathing", "mandala", "koans"], "meltdown": ["leak", "spew", "criticality"],
	"abszero": ["flake", "stalactites", "spiral"], "burnrate": ["spend", "flames", "meteors"], "bluescreen": ["popups", "scan", "loading"], "algorithm": ["feed", "grid", "trending"], "terms": ["clauses", "print", "fineprint"], "legacy": ["cards", "stack", "cron"], "deepfake": ["sonar"],
}
## What their patterns are made of: a module and an element.
static var AMMO := {
	"hoa": ["card", 0], "hermit": ["ball", 0], "oldgrowth": ["nail", 0], "headhunter": ["saw", 0], "gridlock": ["tire", 0], "innerpeace": ["pulse", 0], "meltdown": ["spit", 0], "abszero": ["icicle", 0], "burnrate": ["spark", 1], "bluescreen": ["pulse", 4],
	"algorithm": ["card", 4], "terms": ["card", 0], "legacy": ["spark", 0], "deepfake": ["pulse", 2], "claude": ["card", 0],
}
const ROOM := 6                      # helpers on their feet at once, and one more for every extra player
static func crew_for(t: String, k: int, players: int, there: int, hurt: bool) -> Array:
	## Whoever fights in a team meets more of them. Whoever is nearly beaten meets half.
	var l: Array = CREW[t][k].duplicate(); var own := l.size()
	for i in (players - 1 if own > 0 else 0): l.append(l[i % own].trim_suffix("!"))      # some of them fight alone, whoever you bring
	if hurt: l = l.slice(0, ceili(l.size() * 0.5))
	return l.slice(0, maxi(ROOM + players - 1 - there, 0))

func _wave(k: int, done := 0.0) -> void:
	var lv := Enemies.I.level_at(arena, true); var al := _alive(); var there := Enemies.I.units.filter(func(e): return not e.boss and e.position.distance_to(arena) < arena_r + 20.0).size()
	var hurt: bool = al.is_empty() or al.reduce(func(n, p): return n + (p.hp / maxf(p.max_hp, 1.0) if "max_hp" in p else 1.0), 0.0) / al.size() < 0.35
	var who := crew_for(mate if mate != "" and k == 1 and type != "deepfake" else type, k, maxi(party, 1), there, hurt); var turn := randf() * TAU
	for i in who.size():
		if 0.9 + i * 0.25 <= done: continue
		var t: String = who[i].trim_suffix("!"); var elite := randi() % 4 if who[i].ends_with("!") else -1
		var a := turn + i * TAU / who.size(); var q := _gnd(arena + Vector3(cos(a), 0, sin(a)) * 22.0)
		_tele(q, 2.4, 0.9 + i * 0.25 - done, 0.0)      # a mark where each of them is about to stand
		if type == "deepfake": q.y += randf_range(3.0, 9.0)
		elif EnemyDB.E[t].ai == "fly": q.y += 6.0
		sched(0.9 + i * 0.25 - done, func(): Enemies.I.spawn(t, q, lv, elite))

# ------------------------------------------------------------------ answers to how you fight
## What each boss does about players who stay in the air, keep far away, or let things they have put up do the work.
static var COUNTER := {
	"hoa": {"air": "leaves", "far": "mow", "built": "inspect"}, "oldgrowth": {"air": "vines", "far": "charge"}, "abszero": {"air": "hail", "far": "stalactites"},
	"gridlock": {"air": "leap", "far": "breach"}, "meltdown": {"air": "geyser", "far": "hop"}, "hermit": {"air": "broadside", "far": "scuttle"},
	"headhunter": {"air": "hook", "far": "ambush"}, "innerpeace": {"air": "gravity", "far": "inhale"}, "burnrate": {"air": "eruption", "far": "fissure"},
	"bluescreen": {"air": "firewall", "far": "crash", "built": "inspect"}, "algorithm": {"air": "nofly", "far": "snipe", "built": "inspect"},
	"terms": {"air": "beams", "far": "dive"}, "legacy": {"air": "tape_up", "far": "stack", "built": "inspect"}, "deepfake": {"far": "chomp"},
}
const HIGH := 3.5                    # metres above the ground from which you count as airborne. A plain jump stays below
var habits := {}                     # pid -> {air, far}: seconds, and they fade when you stop
var answered := -9.0; var eye: Node3D; var eyed := 0.0
func _up(p: Node3D) -> float: return p.global_position.y - _gnd(p.global_position).y
func _watch(al: Array, dt: float) -> void:
	for p in al:
		var h: Dictionary = habits.get_or_add(p.pid, {"air": 0.0, "far": 0.0}); var o: Vector3 = p.global_position - position; o.y = 0.0
		h.air = clampf(h.air + (dt if _up(p) > HIGH else -dt * 1.2), 0.0, 6.0); h.far = clampf(h.far + (dt if o.length() > 36.0 else -dt), 0.0, 8.0)
func _counter() -> String:
	## Not every time, never twice in a row, and only against a habit: whoever just jumps away from something is left alone.
	if bt - answered < 6.0 or randf() < 0.25: return ""
	var c: Dictionary = COUNTER[type]; var h: Dictionary = habits.get(target.pid, {}); var act := ""
	if h.get("air", 0.0) > 1.8 and c.has("air"): act = c.air; h.air = 0.9
	elif h.get("far", 0.0) > 4.0 and c.has("far"): act = c.far; h.far = 0.0
	elif c.has("built") and Combat.I.projs.filter(func(p): return Combat.built(p) and p.pos.distance_to(position) < 30.0).size() >= 5: act = c.built
	if act != "": answered = bt
	return act

# what they are made of. Every one of them shows for at least 0.9 s, and none follows you once it does
func _ahead(p: Node3D, t: float) -> Vector3:
	## Where somebody will be if they go on just like this. Whoever turns, stops, dashes or lets go in time is missed.
	var v: Vector3 = p.velocity; v.y *= 0.5; var q: Vector3 = p.center() + v.limit_length(26.0) * t; q.y = maxf(q.y, _gnd(q).y + 1.0); return q
func _flak(p: Node3D, r: float, d: float, el := 0, off := Vector3.ZERO) -> void: _tele(_ahead(p, d) + off, r, d, 24.0, el)
func _spear(from: Vector3, p: Node3D, w: float, d: float, el := 0) -> void: _line(from, _ahead(p, d) - from, 80.0, w, d, 24.0, el, true)
func _spout(at: Vector3, w: float, d: float, el := 0) -> void: _line(_gnd(at), Vector3.UP, 45.0, w, d, 24.0, el, true); _tele(_gnd(at), w, d, 0.0, el)
func _reel(p: Node3D, k: float) -> void: if is_instance_valid(p) and not p.down and _up(p) > 2.5: Net.send_to(p.pid, "bump", [0.0, Vector3.DOWN * k, eid])
func _high() -> Array: return _alive().filter(func(p): return _up(p) > 2.0)

func _a_leaves() -> float:      # a leaf blower, and a fine for whoever hangs over the lawn
	Net.cast_all("toastx", ["No flying over the lawn"])
	for k in 2 + phase: sched(0.75 * k, func():
		for p in _high(): _flak(p, 4.6, 1.0)
		if is_instance_valid(target): _cast(["s3", "card", "card", "card"], center() + Vector3.UP * 2.0, (_ahead(target, 0.4) - center()).normalized()))
	return 3.4
func _a_vines() -> float:       # roots shoot up and drag you down to them
	_act("roar")
	for k in 2 + phase: sched(0.7 * k, func(): for p in _high(): _spout(_ahead(p, 1.0), 2.6, 1.0))
	sched(1.0, func(): for p in _high(): _reel(p, 16.0))
	return 3.4
func _a_hail() -> float:        # icicles out of the sky: the way out is sideways
	for k in 3 + phase: sched(0.55 * k, func():
		for p in _high():
			var q := _ahead(p, 1.0); _tele(q, 3.8, 1.0, 22.0, 2)
			for i in 3: var a := i * TAU / 3 + k; _cast(["icicle"], q + Vector3(cos(a) * 2.2, 26.0, sin(a) * 2.2), Vector3.DOWN))
	return 3.8
func _a_leap() -> float:        # the whole convoy jumps for you
	for k in phase: sched(1.9 * k, func():
		if not is_instance_valid(target): return
		var q := _ahead(target, 0.9); _act("call"); _line(position + Vector3.UP, q - position, position.distance_to(q) + 10.0, 2.6, 1.0, 0.0, 0, true)
		sched(1.0, func(): var u := (q - position).normalized(); vel = u * def.sp; goal = q + u * 9.0; mode_t = 1.4; hop = 1.0))      # right through the place, not up to it
	return 1.8 + phase * 1.6
func _a_geyser() -> float:      # columns of waste, one under you and more around it
	for k in 2 + phase: sched(0.7 * k, func():
		for p in _high():
			var q := _ahead(p, 1.05); _spout(q, 2.8, 1.05, 8)
			for i in phase: var a := randf() * TAU; _spout(q + Vector3(cos(a), 0, sin(a)) * 8.5, 2.6, 1.15, 8))
	return 3.4
func _a_broadside() -> float:   # the ship's guns: airbursts in a row, each where you were going
	_act("call")
	for k in 3 + phase * 2: sched(0.42 * k, func(): for p in _high(): _flak(p, 4.4, 1.05, 0, Vector3(randf_range(-2.0, 2.0), randf_range(-1.5, 1.5), randf_range(-2.0, 2.0))))
	return 3.4
func _a_hook() -> float:        # a scythe on a chain
	for k in phase: sched(1.5 * k, func():
		if not is_instance_valid(target): return
		var p := target; _act("roar"); _spear(center(), p, 2.0, 1.0); sched(1.05, func(): _reel(p, 22.0)))
	return 1.6 + phase * 1.4
func _a_gravity() -> float:     # everybody becomes heavy, and then the ground rings
	Net.cast_all("toastx", ["Come back down to earth"]); winding = true
	for k in 14: sched(0.4 + 0.1 * k, func(): for p in _high(): _reel(p, 5.0))
	for k in 1 + phase: sched(0.5 + 0.7 * k, func(): for p in _high(): _flak(p, 4.8, 1.05))      # what is let go up there comes back as well
	sched(2.2, func(): winding = false; _ring(_gnd(position), 50.0, 19.0, 20.0))
	if phase == 2: sched(2.9, func(): _ring(_gnd(position), 50.0, 19.0, 20.0))
	return 3.8
func _a_eruption() -> float:    # burning rocks all around where you hang, with gaps between them
	_act("stomp")
	for w in 1 + phase: sched(1.1 * w, func():
		for p in _high():
			_flak(p, 4.4, 1.1, 1)
			for i in 4: var a := i * TAU / 4 + w * 0.8; _flak(p, 3.6, 1.25, 1, Vector3(cos(a) * 9.5, randf_range(-4.0, 3.0), sin(a) * 9.5)))
	return 3.4
func _a_firewall() -> float:    # one storey of the air is closed, half of it at a time. Go up, go down or find a free tile
	Net.cast_all("toastx", ["This altitude is blocked by your firewall"])
	for w in 1 + phase: sched(1.35 * w, func():
		if not is_instance_valid(target): return
		var c := _ahead(target, 0.8)
		for i in 5: for j in 5: if (i + j + w) % 2 == 0: _tele(c + Vector3((i - 2) * 8.5, 0, (j - 2) * 8.5), 4.6, 1.25, 23.0, 4))
	return 2.4 + phase * 1.3
func _a_nofly() -> float:       # three beams that cross where you are heading
	Net.cast_all("toastx", ["You are leaving your recommended area"])
	for w in 1 + phase: sched(1.1 * w, func():
		for p in _high():
			var q := _ahead(p, 1.05); var a0 := randf() * TAU
			for i in 3: var d := Vector3(cos(a0 + i * PI / 3), randf_range(-0.25, 0.25), sin(a0 + i * PI / 3)).normalized(); _line(q - d * 30.0, d, 60.0, 1.5, 1.05, 24.0, 4, true))
	return 3.2
func _a_snipe() -> float:       # for whoever watches from the far end
	for k in 1 + phase: sched(0.95 * k, func(): if is_instance_valid(target): _line(center(), _ahead(target, 0.9) - center(), 130.0, 1.5, 1.1, 26.0, 4, true))
	return 2.0 + phase * 0.9
func _a_beams() -> float:
	for k in 3 + phase: sched(0.6 * k, func(): if is_instance_valid(target): _spear(segs[(k * 3) % segs.size()].global_position + Vector3.UP, target, 1.5, 1.0))      # every page has something to say
	return 3.6
func _a_tape_up() -> float:     # a fence of tape across the way you fly
	for w in 1 + phase: sched(1.1 * w, func():
		for p in _high():
			var v: Vector3 = p.velocity; v.y = 0.0; v = v.normalized() if v.length() > 2.0 else (p.global_position - position).normalized(); var s := v.cross(Vector3.UP).normalized(); var gap := randi() % 5
			for i in 5: if i != gap: _spout(p.global_position + v * 6.0 + s * (i - 2) * 5.6, 2.3, 1.1, 4))
	return 3.2
func _a_inspect() -> float:     # clears away what stands around it
	Net.cast_all("toastx", [{"hoa": "Unapproved structures will be removed", "bluescreen": "Ending background tasks", "algorithm": "Ad blocker detected", "legacy": "Cleaning up temporary files"}.get(type, "Unapproved structures will be removed")])
	var q := _gnd(position); _tele(q, 24.0, 1.6, 0.0); _tele(q, 8.0, 1.6, 24.0); sched(1.6, func(): _act("purge", [q, 24.0]))
	return 2.6

const SOFT := {"algorithm": 0.5}      # it fires twice as many shots as anybody else, so each of them does less
func _build(k: int) -> float:
	## Uses one of the three rolled powers: a visible wind-up, then a few volleys. A deep boss brings bigger ones (BossDB.budget), and once it
	## is angry every third shot comes from another of the three.
	var d: Array = deck[k]; var heavy := 0.0
	for m in d: heavy += Mods.get_mod(m).mana
	var n := clampi(int(260.0 * (1.0 + 2.0 * edge) / maxf(heavy, 26.0)), 2, 4) + int(phase > 1); var gap := (0.62 if heavy > 70.0 else 0.4) * lerpf(1.0, 0.85, minf(edge, 1.0)); var weave := phase > 1 and edge > 0.5
	_act("build", [k, 0.8 + n * gap])
	for i in n: sched(0.8 + i * gap, func():
		if not is_instance_valid(target) or Combat.I.foes > Combat.FOES: return      # there is always a way through
		var row: Array = deck[(k + 1) % 3] if weave and i % 3 == 2 else d; var low: bool = "rushhour" in row or "tire" in row
		power.other = deck[1 + i % 2]; var c := center(); if low: c = _gnd(position) + Vector3.UP * 2.0
		var lead: Vector3 = target.center() + target.velocity * clampf(c.distance_to(target.center()) / 60.0, 0.0, 0.5); var dir := (lead - c).normalized()
		_cast(row, c + dir * rad * 0.9, dir, i / 3 if row != d else i, SOFT.get(type, 1.0)))
	return 1.4 + n * gap
# --- Old Growth
func _a_roots() -> float:       # they fork as they grow towards you: stand between two branches, not in front of the tip
	for w in 2: _then(2.7 * w, func(): _act("roar"); var n := 3 + int(heat > 0.5); var a := _flat(position); for i in n: _root(_gnd(position), a.rotated(Vector3.UP, (i - (n - 1) * 0.5) * 0.75), 0))
	_beat(0.5, SPELL, func(i): _wheel(17, 8.5, i * 0.23)); return SPELL
func _root(p: Vector3, d: Vector3, gen: int) -> void:
	_line(p, d, 11.0, 1.6, 0.95, 24.0)
	if gen < 2 + int(heat > 0.75): sched(0.42, func(): for s in [-1.0, 1.0]: _root(_gnd(p + d * 11.0), d.rotated(Vector3.UP, s * randf_range(0.3, 0.6)), gen + 1))
func _a_canopy() -> float:      # leaves, swaying down all around you
	_beat(0.24, SPELL, func(i): _shower(21, 17.0, 8.5, Vector3(sin(i * 0.5) * 0.6, -1.0, cos(i * 0.5) * 0.6))); _beat(1.0, SPELL, func(i): _wheel(36, 8.0, i * 0.3, {"star": 5.0, "amp": 0.3})); return SPELL
func _a_charge() -> float:      # and roots come up on both sides of where it ran, but not in the lane: whoever it threw down there has had enough
	for w in 2: _then(3.1 * w, func():
		var d := _flat(position); var p := position; var s := d.cross(Vector3.UP); _act("roar"); _run(d, 1.6, 52.0)
		for i in 4 + _many(2): sched(1.3 + 0.2 * i, func(): for q in [-1.0, 1.0]: _line(_gnd(p + d * (6.0 + 7.0 * i) + s * q * (ram_w() + 2.5)), s * q, 10.0, 1.4, 0.95, 20.0))
		for i in 2: sched(2.75 + 0.3 * i, func(): _wheel(38, 9.0 - i, 0.08 * i)))
	return SPELL + 0.6
func _a_acorns() -> float:      # each one sprouts into a thicket that grows, and then it sheds
	_beat(0.55, SPELL - 1.0, func(i):
		var q := _place(i, 4.0, 14.0); for g in 3: _tele(q, 2.4 + g * 1.7, 0.95 + g * 0.7, 22.0)
		_v({"wait": 2.4, "f": "ring", "at": q + Vector3.UP, "u": _dir(i), "n": _many(18), "s": 7.0, "r0": 3.0, "life": 4.0}))
	_beat(0.8, SPELL, func(i): _volley(7 + i % 2, 0.8, 13.0)); return SPELL
func _a_seeds() -> float:       # a ring of them hangs in the air and sprouts
	_beat(1.45, SPELL - 0.8, func(i): _pause(15, 14.0, 1.1, i * 0.4, func(l): for s in [-0.55, 0.0, 0.55]: _let_go(l, func(x, k): return _aim(target, x).rotated(Vector3.UP, s + (0.22 if k % 3 else 0.0)), 11.0)))
	_beat(0.16, SPELL, func(i): _wheel(4, 9.0, i * 0.19, {"c": 1})); return SPELL
func _a_pollen() -> float:      # flower after flower
	_beat(0.62, SPELL, func(i): _wheel(60, 8.2, i * PI / 10.0, {"star": 5.0, "amp": 0.34})); _beat(0.5, SPELL, func(i): _wheel(14, 6.0, -i * 0.3, {"w": 1.4 if i % 2 else -1.4, "look": 0, "c": 1})); return SPELL
func _a_ages() -> float:        # its rings, one for every year. Each has a gap, and no two in the same place
	_beat(1.25, SPELL, func(i): for r in 4: _wheel(24 + 4 * r, 6.0 + 2.0 * r, i * 1.3 + r * 0.55, {"arc": TAU * 0.84})); _beat(1.0, SPELL, func(i): _volley(4 + i % 2, 0.5, 14.0)); return SPELL
func _a_bramble() -> float:     # it grows shut around you
	_beat(1.2, SPELL - 0.6, func(i): var g := _gnd(_ahead(target, 0.6)); var u := _dir(i * 0.5); var s := u.cross(Vector3.UP); for q in [-1.0, 1.0]: _line(_gnd(g + s * q * 4.6 - u * 15.0), u, 30.0, 1.5, 1.0, 22.0); _line(_gnd(g + u * q * 4.6 - s * 15.0), s, 30.0, 1.5, 1.2, 22.0))
	_beat(0.42, SPELL, func(i): _volley(9 + i % 2, 1.2, 11.0)); _beat(1.1, SPELL, func(i): _wheel(22, 7.0, i * 0.3)); return SPELL
func _a_owls() -> float:        # three pairs of eyes open around you. Each looks at where you stand right now, one after the other
	_beat(1.25, SPELL - 1.0, func(i):
		var c: Vector3 = _gnd(target.global_position); var a0: float = i * 0.9
		for k in 3: sched(0.28 * k, func(): var u := _dir(a0 + k * TAU / 3.0); for q in [-0.9, 0.9]: _line(_gnd(c - u * 20.0 + u.cross(Vector3.UP) * q), u, 40.0, 0.9, 1.0, 14.0)))
	_beat(0.5, SPELL, func(i): _wheel(15, 8.0, i * 0.37)); return SPELL
func _a_fairyring() -> float:   # it grows around you. Stay in it while it bursts, and then get out of it
	for w in 2: _then(2.9 * w, func():
		var c := _gnd(target.global_position); for k in 12: _tele(_gnd(c + _dir(k * TAU / 12.0) * 11.2), 3.5, 1.15, 22.0)
		_tele(c, 7.2, 2.35, 24.0); sched(2.35, func(): _v({"f": "ring", "at": c + Vector3.UP, "u": _dir(w), "n": _many(26), "s": 8.5, "r0": 1.0, "life": 5.0})))
	_beat(0.85, SPELL, func(i): _volley(5 + i % 2, 0.7, 11.0)); return SPELL
func _a_furrows() -> float:     # ploughed, and ploughed again just beside it. It has never struck the same place twice in a row
	var u := _way(); var s := u.cross(Vector3.UP); var c: Vector3 = target.global_position
	_beat(0.95, SPELL - 1.0, func(i):
		var v := u if i % 4 < 2 else s; var x := v.cross(Vector3.UP); for k in 9: _line(_gnd(c - v * 26.0 + x * ((k - 4) * 6.4 + 3.2 * (i % 2))), v, 52.0, 1.9, 1.05, 18.0))
	_beat(0.7, SPELL, func(i): _wheel(20, 7.5, i * 0.29)); return SPELL
func _a_topple() -> float:      # trees come down from all around, and what was sitting in them flies off to both sides
	_act("roar"); _beat(1.15, SPELL - 1.2, func(i):
		var u := _dir(i * 2.1 + randf() * 0.6); var s := u.cross(Vector3.UP); var c: Vector3 = target.global_position + target.velocity * 0.4; _line(_gnd(c - u * 20.0), u, 40.0, 3.4, 1.15, 24.0)
		sched(1.15, func(): var l := []; for k in _many(13): l.append(_gnd(c - u * 20.0) + u * (40.0 * (k + 0.5) / _many(13)) + Vector3.UP); for q in [-1.0, 1.0]: _let_go(l, func(_x, k): return s * q + u * 0.25 * (k % 3 - 1), 8.5)))
	_beat(0.5, SPELL, func(i): _wheel(13, 8.0, i * 0.41)); return SPELL
# --- Absolute Zero
func _a_flake() -> float:       # six arms, and a star around them
	_beat(1.0, SPELL, func(i):
		for r in 4: _wheel(6, 7.0 + 3.0 * r, i * PI / 6.0, {"size": 0.85, "look": 3, "all": true})
		_v({"wait": 0.45, "f": "ring", "at": _mouth(), "u": _dir(i * 0.26 + 0.5), "n": _many(54), "star": 6.0, "amp": 0.4, "s": 8.5, "r0": rad * 0.6, "life": 6.5}))
	return SPELL
func _a_stalactites() -> float: # they form above you, and drop
	_beat(0.55, SPELL, func(i):
		var p := PackedVector3Array(); var q := PackedVector3Array(); var c: Vector3 = target.center(); var n := _many(19)
		for k in n: var a: float = k * 2.399 + i; var r := 3.0 + 12.0 * sqrt(float(k) / n); var x := c + _dir(a) * r + Vector3.UP * (10.0 + 2.0 * sin(k * 1.7)); p.append(x); q.append(c + _dir(a) * r * 0.45 - x)
		_v({"f": "list", "at": c, "p": p, "q": q, "s": 0.0, "a": 22.0, "r0": 0.0, "life": 1.7, "size": 0.72})); _beat(0.85, SPELL, func(i): _wheel(20, 8.0, i * 0.27)); return SPELL
func _a_spiral() -> float:
	var a0 := randf() * TAU; var way := _side(); _beat(0.11, SPELL, func(i): _wheel(5, 10.0, a0 + way * i * 0.15)); _beat(0.27, SPELL, func(i): _wheel(6, 7.0, a0 - way * i * 0.21, {"look": 3, "size": 0.66})); return SPELL
func _a_whiteout() -> float:    # the wind pushes one way and brings snow from there. Lean into it
	Net.cast_all("toastx", ["Air flow: maximum"]); var u := _way(); winding = true
	for k in 50: sched(0.6 + 0.1 * k, func(): for p in _alive(): if _up(p) < 12.0: Net.send_to(p.pid, "bump", [0.0, u * 0.9, eid]))
	_beat(0.46, SPELL - 0.6, func(_i): _sheet(u, 21, 2.0, 13.0, _doors(21))); _beat(1.2, SPELL, func(_i): _volley(7, 0.8, 12.0)); sched(5.6, func(): winding = false); return SPELL
func _a_hailstorm() -> float:
	_beat(0.2, SPELL, func(i): _shower(18, 18.0, 13.0, Vector3(sin(i * 0.3) * 0.35, -1.0, 0.2))); _beat(0.75, SPELL - 0.8, func(i): _bomb(_place(i, 5.0, 14.0), 3.6, 1.05, 16, 11.0)); return SPELL
func _a_thermostat() -> float:  # off. On again
	_beat(1.0, SPELL, func(i): _pause(28, 13.0, 1.0, i * 0.2, func(l): var c := _heart(l); _let_go(l, func(x, _k): return (x - c).rotated(Vector3.UP, 0.7 if i % 2 else -0.7), 3.0, {"a": 7.0}))); _beat(0.7, SPELL, func(i): _volley(7 + i % 2, 0.9, 12.0)); return SPELL
func _a_shatter() -> float:     # every piece breaks into six more
	_beat(1.35, SPELL - 0.6, func(i): _pause(8, 13.0, 1.1, i * 0.35, func(l): for x in l: _v({"f": "ring", "at": x, "u": _aim(target, x) * Vector3(1, 0, 1) + Vector3(0.01, 0, 0), "n": _many(10), "s": 8.0, "r0": 0.3, "life": 5.0}), {"size": 1.3, "look": 3}))
	_beat(0.5, SPELL, func(i): _wheel(12, 9.0, -i * 0.31, {"w": 0.8})); return SPELL
func _a_draught() -> float:     # somebody left two windows open
	var u := _way(); var v := u.cross(Vector3.UP); _beat(0.85, SPELL, func(i): _sheet(u if i % 2 else -u, 19, 2.1, 9.5, _doors(19)); _sheet(v if i % 4 < 2 else -v, 19, 2.1, 9.5, _doors(19), {"wait": 0.42, "c": 5})); return SPELL
func _a_snowball() -> float:    # it gets bigger the further it rolls. Be out of its way early
	_act("call"); _beat(1.5, SPELL - 1.2, func(i):
		for q in ([0.0] if heat < 0.4 else [-0.34, 0.34]): var d := _flat(position).rotated(Vector3.UP, q * (1.0 if i % 2 else 0.4)); var p := position; for k in 7: var far := rad + 3.0 + k * (3.4 + k * 0.8); var r := 1.8 + k * 0.62; sched(0.13 * k, func(): _tele(_gnd(p + d * far), r, 1.0, 20.0, 2)))
	_beat(0.5, SPELL, func(i): _wheel(18, 8.0, i * 0.26)); return SPELL
func _a_louver() -> float:      # the air comes out everywhere but in one place, and that place swings from side to side
	var side := _side(); _beat(0.26, SPELL, func(i):
		var u := _flat(position).rotated(Vector3.UP, side * 0.5 * sin(i * 0.17)); var open := lerpf(0.2, 0.13, heat); for q in [-1.0, 1.0]: _volley(8, 0.95, 10.0, {"u": u.rotated(Vector3.UP, q * (open + 0.475))}))
	_beat(1.3, SPELL, func(i): _wheel(22, 7.0, i * 0.3, {"look": 3})); return SPELL
func _a_blackice() -> float:    # the floor is a mirror: whichever way you go, you go further. Brake early
	Net.cast_all("toastx", ["Caution: wet floor. Was"])
	for k in 50: sched(0.5 + 0.1 * k, func(): for p in _alive(): var v := Vector3(p.velocity.x, 0, p.velocity.z); if _up(p) < 1.0 and v.length() > 2.5: Net.send_to(p.pid, "bump", [0.0, v.limit_length(16.0) * 0.11, eid]))
	_beat(0.75, SPELL - 1.0, func(i): _bomb(_place(i, 5.0, 12.0), 4.0, 1.1, 12, 18.0)); _beat(0.6, SPELL, func(i): _wheel(16, 7.5, i * 0.33)); return SPELL
func _a_igloo() -> float:       # somebody builds one around you, and leaves the door open only until it is done
	_beat(2.0, SPELL - 1.8, func(i):
		var c: Vector3 = target.global_position; var n := 22; var a0 := randf() * TAU; var l := []; for h in 2: for k in n - 4: l.append(Vector3(c.x, _gnd(c).y + 0.9 + h * 1.5, c.z) + _dir(a0 + (k + 2) * TAU / n) * 7.5)
		_let_go(l, func(_x, _k): return Vector3.UP, 0.02, {"life": 1.75, "look": 3}); _tele(_gnd(c), 6.2, 1.7, 26.0, 2); _then(1.7, func(): _let_go(l, func(x, _k): return (x - c) * Vector3(1, 0, 1), 9.0)))
	_beat(0.8, SPELL, func(i): _volley(4 + i % 2, 0.5, 12.0)); return SPELL
# --- The Gridlock
func _car(i: int) -> Vector3: var q: Vector3 = segs[posmod(i, segs.size())].global_position; q.y = maxf(q.y, _gnd(q).y + 1.0); return q      # somewhere along its body, and never under the road
func _a_traffic() -> float:     # a road with lanes in both directions. Cross it, or find a gap and stay in it
	_act("call"); var u := _way(); var s := u.cross(Vector3.UP); var at: Vector3 = target.global_position; var n := 4 + _many(4)
	for i in n:
		var way := 1.0 if i % 2 else -1.0; var o := at + s * (i - (n - 1) * 0.5) * 4.0; var speed := randf_range(13.0, 17.0); _line(_gnd(o - u * 27.0), u, 54.0, 1.7, 1.0, 0.0)
		_beat(randf_range(0.42, 0.6), SPELL - 0.8, func(_k): _sheet(u * way, 1, 1.0, speed, [], {"to": o, "size": 1.2}), 0.8 + randf() * 0.4)
	_beat(0.8, SPELL, func(i): _volley(5 + i % 2, 0.7, 12.0), 1.2); return SPELL
func _a_redlight() -> float:    # whoever moves on red pays for it. Nothing else flies meanwhile
	Net.cast_all("toastx", ["RED LIGHT: do not move"]); _act("call"); winding = true; queue.clear(); _act("hush"); trick_t = maxf(trick_t, 6.0); goal = arena + Vector3.UP * 17.0; hop = 1.0; var fined := {}
	for k in 11 + 3 * phase: sched(1.3 + 0.1 * k, func():
		for p in _alive():
			if fined.has(p.pid) or Vector2(p.velocity.x, p.velocity.z).length() < 2.5: continue
			fined[p.pid] = true; _tele(_gnd(p.global_position), 2.0, 0.1, 0.0); Net.send_to(p.pid, "bump", [24.0 * dm, Vector3.UP * 11.0, eid]))
	sched(3.1, func(): winding = false; _act("call"); Net.cast_all("toastx", ["GREEN LIGHT"]))
	_beat(0.3, 2.6, func(i): for k in 2: var c := _car(i * 2 + k * 7); _v({"f": "ring", "at": c, "u": _dir(i * 0.3), "n": _many(15), "s": 9.0, "r0": 1.6, "life": 5.0}), 3.3); return SPELL
func _a_pileup() -> float:      # one crash after the other, all the way to you and a little further
	_beat(0.95, SPELL - 1.0, func(_i): var u := _way(); var c: Vector3 = target.global_position + target.velocity * 0.5; for j in 7: sched(0.12 * j, func(): _bomb(_gnd(c + u * (j - 4) * 4.8), 2.6 + j * 0.2, 1.0, 7, 14.0)))
	_beat(0.9, SPELL, func(i): _wheel(26, 8.0, i * 0.3)); return SPELL
func _a_tires() -> float:       # they come off all along it
	_beat(0.32, SPELL, func(i): _v({"f": "ring", "at": _car(i * 4), "u": _dir(i * 0.7), "n": _many(16), "s": 9.5, "r0": 1.6, "life": 5.0})); _beat(1.0, SPELL, func(i): _volley(5 + i % 2, 0.5, 15.0, {"size": 0.9})); return SPELL
func _a_breach() -> float:
	mode_t = 4.0; goal = _gnd(target.global_position) + Vector3.UP * 5.0; hop = 1.0
	_beat(0.3, SPELL - 0.8, func(i): var c := _car(i * 3); _v({"f": "ring", "at": c, "u": _dir(i * 0.4), "n": _many(17), "s": 10.0, "r0": 1.6, "life": 5.0, "h": 2, "up": 1.8} if i % 3 == 0 else {"f": "ring", "at": c, "u": _aim(target, c) * Vector3(1, 0, 1), "n": _many(9), "arc": 1.2, "s": 12.0, "r0": 1.6, "life": 5.0})); return SPELL
func _a_roundabout() -> float:  # give way to everybody
	var c := arena; _beat(0.13, SPELL, func(i): for q in [-1.0, 1.0]: _wheel(4, 9.5, q * i * 0.13, {"at": Vector3(c.x, _mouth().y, c.z), "w": 0.9 * q, "c": 1 if q > 0.0 else 3})); _beat(0.9, SPELL, func(i): _volley(7 + i % 2, 0.9, 13.0)); return SPELL
func _a_exhaust() -> float:     # it hangs in the air behind it
	_beat(0.17, SPELL, func(i): _v({"f": "ring", "at": _car(i * 2 + 1), "u": _dir(i * 1.1), "n": _many(6), "s": 2.4, "r0": 1.4, "life": 6.0, "size": 0.95, "look": 0, "c": 0})); _beat(0.55, SPELL, func(i): _volley(9 + i % 2, 0.9, 13.0)); return SPELL
func _a_fastlane() -> float:    # three lanes, and whatever drives in them
	_beat(1.6, SPELL - 1.0, func(_i):
		var u := _way(); var s := u.cross(Vector3.UP); var c: Vector3 = target.global_position; for q in [-1.0, 0.0, 1.0]: _line(_gnd(c + s * q * 8.0 - u * 27.0), u, 54.0, 2.1, 1.1, 13.0)
		sched(0.7, func(): _sheet(u, 21, 2.0, 13.0, _doors(21)); _sheet(-u, 21, 2.0, 11.0, _doors(21), {"wait": 0.5})))
	_beat(0.7, SPELL, func(i): _wheel(16, 8.5, i * 0.33)); return SPELL
func _a_horns() -> float:       # everybody honks, one after the other, from the front to the back. It runs along the whole convoy
	_act("call"); _beat(0.24, SPELL, func(i): var c := _car(i); _v({"f": "ring", "at": c, "u": _dir(i * 0.5), "n": _many(12), "s": 7.5, "r0": 1.4, "life": 5.0, "c": 1 if i % 2 else 3}))
	_beat(1.5, SPELL - 1.0, func(_i): var u := _flat(_car(0)); _sheet(u, 13, 2.2, 10.0, _doors(13)), 1.0); return SPELL
func _a_slalom() -> float:      # cones on both sides of the way you are going, left, right, left
	var u := _flat(position) if target.velocity.length() < 2.0 else Vector3(target.velocity.x, 0, target.velocity.z).normalized(); var s := u.cross(Vector3.UP); var from := [target.global_position]; var gap := 0.62 * _slack()
	for i in 9: _then(0.3 + gap * i, func():
		var c: Vector3 = from[0] + u * (i * 4.0 - 3.0); var q := 1.0 if i % 2 else -1.0; _bomb(_gnd(c + s * q * 3.4), 3.2, 1.0, 9, 18.0)
		if i % 2: var t: Vector3 = target.global_position; from[0] = from[0].lerp(t - u * (i * 4.0 - 3.0), 0.5))      # whoever leaves the road finds more cones
	_beat(1.0, SPELL, func(i): _volley(4 + i % 2, 0.6, 11.0), 1.0); return 0.6 + gap * 9
func _a_zipper() -> float:      # two lanes become one. From both sides, and every other one lets you in
	var n := 15; _beat(1.7, SPELL - 1.0, func(i):
		var u := _way(); var odd := range(n).filter(func(k): return k % 4 < 2); var even := range(n).filter(func(k): return k % 4 >= 2)
		_sheet(u, n, 1.9, 9.5, odd); _sheet(-u, n, 1.9, 9.5, even, {"wait": 0.35 + 0.1 * (i % 2)}))
	_beat(1.1, SPELL, func(i): _wheel(12, 8.0, i * 0.4), 1.2); return SPELL
func _a_detour() -> float:      # the road is closed behind you, piece by piece. Follow the signs
	Net.cast_all("toastx", ["DETOUR: this way"]); var a0 := randf() * TAU; var side := _side(); var gap := 0.85 * _slack(); var n := 7
	for i in n: _then(0.3 + gap * i, func():
		var c: Vector3 = target.global_position; var open := a0 + side * i * 0.7
		for k in 5: _line(_gnd(c + _dir(open + PI + (k - 2) * 0.62) * 3.4), _dir(open + PI + (k - 2) * 0.62), 24.0, 1.7, 1.05, 14.0))
	_beat(0.8, gap * n, func(i): var c := _car(i * 4); _v({"f": "ring", "at": c, "u": _aim(target, c) * Vector3(1, 0, 1), "n": _many(7), "arc": 1.0, "s": 9.5, "r0": 1.6, "life": 5.0}), 0.9); return 1.4 + gap * n
# --- Meltdown
func _a_hop() -> float:         # three of them, and everything splashes. See _move
	_jump(); for w in range(1, 3): _then(2.3 * w, _jump)
	_beat(0.8, SPELL, func(i): _volley(7 + i % 2, 1.0, 11.0)); return SPELL + 0.8
func _jump() -> void:
	if hop > 0.0: return
	var g := _gnd(target.global_position + target.velocity * 0.5)
	if g.distance_to(arena) > arena_r: g = _gnd(arena)
	_tele(g, 6.5, 1.35, 0.0, 8); _act("roar"); sched(0.35, func(): home = position; goal = g; hop = 1.0)
func _a_spew() -> float:        # nobody knows what comes next, least of all the reactor
	_beat(0.1, SPELL, func(_i): _wheel(7, randf_range(6.0, 13.0), randf() * TAU, {"size": randf_range(0.45, 0.8), "look": [0, 3][randi() % 2]})); _beat(0.6, SPELL, func(_i): _shower(14, 14.0, 9.0)); return SPELL
func _a_criticality() -> float: # one becomes three becomes nine. The further away you are, the more there are
	_beat(1.7, SPELL - 0.8, func(i):
		var c := _mouth(); var l := []; var n := _many(6); for k in n: var u := _dir(i * 0.4 + k * TAU / n); l.append([c + u * rad, u])
		_fission(l, 0))
	_beat(0.6, SPELL, func(i): _wheel(16, 7.0, i * 0.3, {"look": 0})); return SPELL
func _fission(l: Array, gen: int) -> void:
	var p := PackedVector3Array(); var q := PackedVector3Array(); for x in l: p.append(x[0]); q.append(x[1])
	if gen == 2: _v({"f": "list", "at": p[0], "p": p, "q": q, "s": 10.0, "r0": 0.0, "life": 4.0}); return
	_v({"f": "list", "at": p[0], "p": p, "q": q, "s": 13.0, "a": -14.0, "r0": 0.0, "life": 0.85, "size": 1.0 - gen * 0.2})
	sched(0.8, func():
		var out := []; for x in l: for s in [-0.7, 0.0, 0.7]: var u: Vector3 = x[1]; out.append([x[0] + u * 5.9, u.rotated(Vector3.UP, s)])
		_fission(out, gen + 1))
func _a_halflife() -> float:    # a big one, then a smaller one sooner, then a smaller one sooner
	for w in 2:
		var t := 3.0 * w; var gap := 1.0; var r := 8.0
		for i in 4 + _many(3): var size := maxf(r, 3.2); _then(t, func(): _bomb(_gnd(target.global_position + target.velocity * (0.12 * i)), size, 1.2 - minf(i, 3.0) * 0.08, 20, 14.0)); t += maxf(gap, 0.26); gap *= 0.62; r *= 0.8
	_beat(0.65, SPELL, func(i): _wheel(24, 8.0, i * 0.21)); return SPELL
func _a_leak() -> float:        # puddles, and what is in them boils over
	_beat(0.5, SPELL - 1.0, func(i):
		var q := _place(i, 3.0, 15.0); _tele(q, 3.0, 0.95, 0.0, 8); sched(0.95, func(): _zone("tox", q, 3.0, 4.0, 9.0))
		for j in 2: _v({"wait": 1.8 + 0.7 * j, "f": "ring", "at": q + Vector3.UP, "u": _dir(i + j * 0.2), "n": _many(16), "s": 8.0, "r0": 0.5, "life": 5.0})); return SPELL
func _a_fallout() -> float:     # it comes down, and some of it stays
	_beat(0.25, SPELL, func(i): _shower(22, 18.0, 7.5, Vector3(sin(i * 0.2) * 0.3, -1.0, cos(i * 0.2) * 0.3))); _beat(0.5, SPELL, func(i): _v({"f": "ring", "at": _place(i * 2 + 1, 6.0, 15.0) + Vector3.UP, "u": _dir(i), "n": _many(9), "s": 2.6, "r0": 0.5, "life": 5.0, "size": 0.9, "look": 0, "c": 1})); return SPELL
func _a_rods() -> float:        # they turn, and what is between them glows
	var way := _side(); _beat(0.55, SPELL - 0.5, func(i): for k in 3: var u := _dir(way * i * 0.24 + k * PI / 3.0); _line(_gnd(position - u * 52.0), u, 104.0, 1.5, 1.0, 24.0, 8)); _beat(0.55, SPELL, func(i): _wheel(24, 8.0, -way * i * 0.17)); return SPELL
func _a_siren() -> float:       # two long arms, and the walls come closer
	var way := _side(); _beat(0.1, SPELL, func(i): _wheel(3, 13.0, way * i * 0.1, {"size": 0.85, "h": 2, "all": true})); _beat(0.9, SPELL, func(i): _ring_in(30, 8.0, i * 2.2)); return SPELL
func _a_pipes() -> float:       # one bursts after the other, always around the next corner and always nearer
	_beat(2.1, SPELL - 1.8, func(w):
		var q := [position, _flat(position)]; var way := 1.0 if w % 2 else -1.0
		for k in 7: _then(0.26 * k, func():
			var o: Vector3 = target.global_position - q[0]; o.y = 0.0; var d: Vector3 = q[1]; var s := d.cross(Vector3.UP); var n: Vector3 = d if k == 0 else s * (signf(o.dot(s)) if absf(o.dot(s)) > 2.0 else way); _line(_gnd(q[0]), n, 9.0, 1.9, 1.0, 20.0, 8); q[0] = q[0] + n * 9.0; q[1] = n))
	_beat(0.5, SPELL, func(i): _wheel(17, 8.0, i * 0.24)); return SPELL
func _a_dose() -> float:        # it is measured how long you have been standing about here. So do not
	Net.cast_all("toastx", ["Please keep moving"]); var was := {}
	_beat(0.62, SPELL - 1.0, func(_i):
		for p in _alive():
			var h: Array = was.get(p.pid, [Vector3.INF, 2.4]); var r: float = 2.4 if not h[0].is_finite() or h[0].distance_to(p.global_position) > 4.2 else minf(h[1] + 1.5, 9.0); was[p.pid] = [p.global_position, r]; _tele(_gnd(p.global_position), r, 1.0, 20.0, 8))
	_beat(0.55, SPELL, func(i): _wheel(20, 7.5, -i * 0.27)); return SPELL
func _a_boil() -> float:        # large ones drift about, and when they pop it goes off in all directions
	_beat(0.5, SPELL - 1.0, func(i):
		var c := _mouth(); var u := _flat(position).rotated(Vector3.UP, randf_range(-1.1, 1.1)); var t := randf_range(1.0, 2.0); var s := randf_range(6.0, 10.0); _let_go([c + u * rad], func(_x, _k): return u, s, {"life": t, "size": 1.7, "look": 0})
		sched(t, func(): _v({"f": "ring", "at": c + u * (rad + s * t), "u": _dir(i * 0.7), "n": _many(15), "s": 8.0, "r0": 0.6, "life": 5.0})))
	_beat(1.0, SPELL, func(i): _volley(5 + i % 2, 0.7, 12.0)); return SPELL
func _a_scram() -> float:       # emergency shutdown, from the outside in. Run to it, and then away from it
	Net.cast_all("toastx", ["Shutdown in progress. It is safest next to the reactor"]); var c := position
	for k in 5: var r := 31.0 - k * 5.6; sched(0.4 + 0.42 * k, func(): var n := int(TAU * r / 6.0); for q in n: _tele(_gnd(c + _dir(q * TAU / n) * r), 3.4, 1.25, 20.0, 8))
	sched(2.9, func(): _tele(_gnd(c), 11.5, 1.5, 28.0, 8)); _beat(0.45, 1.8, func(i): _wheel(34, 9.0, i * 0.1), 4.4); _beat(0.7, 3.6, func(i): _wheel(14, 7.0, i * 0.3)); return SPELL
# --- Hermit Cruise
func _a_tide() -> float:        # it comes in, and it goes out again, and each time the way through is somewhere else
	Net.cast_all("toastx", ["High tide"]); var u := _way()
	_beat(1.15, SPELL, func(i): var v := u if i % 2 == 0 else -u; _sheet(v, 21, 2.1, 12.0, _doors(21), {"h": 3, "size": 0.72}); for k in 9: sched(1.1 + 0.1 * k, func(): for p in _alive(): if _up(p) < 3.0: Net.send_to(p.pid, "bump", [0.0, v * 0.7, eid])))
	_beat(0.8, SPELL, func(i): _volley(5 + i % 2, 0.6, 13.0)); return SPELL
func _a_cannons() -> float:     # a row of guns, fired one after the other from bow to stern
	_act("call"); var n := 3 + _many(5)
	for w in 3: for i in n: _then(0.5 + w * 1.8 + i * 0.12, func():
		var d := _flat(position); var s := d.cross(Vector3.UP); var j := i if w % 2 else n - 1 - i; var m := _mouth() + s * (j - (n - 1) * 0.5) * 3.2 + d * rad; _v({"f": "list", "at": m, "p": PackedVector3Array([m]), "q": PackedVector3Array([_aim(target, m if (i + w) % 2 else _mouth() + d * rad)]), "s": 17.0, "r0": 0.0, "size": 1.5, "life": 4.0}))
	_beat(0.42, SPELL, func(i): _wheel(22, 8.0, i * 0.2)); return SPELL
func _a_pearls() -> float:      # one ring low, one ring high. Under them is as safe as between them
	_beat(0.34, SPELL, func(i): _wheel(21, 9.0, i * 0.24, {"at": Vector3(position.x, _gnd(position).y + (0.7 if i % 2 else 2.7), position.z), "c": 5 if i % 2 else 2})); _beat(1.2, SPELL, func(i): _volley(4 + i % 2, 0.7, 11.0, {"size": 1.1})); return SPELL
func _a_boats() -> float:       # women, children and lawyers first
	_act("call"); _beat(0.8, SPELL - 1.0, func(_i): _cast(["lifeboat"], center() + Vector3.UP * 5.0, _aim(target, center()).rotated(Vector3.UP, randf_range(-0.7, 0.7)) + Vector3.UP * 0.8))
	_beat(0.25, SPELL, func(i): _shower(17, 17.0, 11.0, Vector3(0.5 * sin(i * 0.4), -1.0, 0.0))); _beat(0.9, SPELL, func(i): _wheel(24, 8.0, i * 0.3)); return SPELL
func _a_hide() -> float:
	_act("shell", [4.6]); Net.cast_all("toastx", ["DO NOT DISTURB: the shell turns shots away and takes little damage"]); var way := _side()
	_beat(0.12, SPELL - 0.8, func(i): _wheel(6, 9.5, way * i * 0.14)); _beat(0.8, SPELL - 0.8, func(i): _wheel(30, 7.0, i * 0.3, {"c": 2})); return SPELL
func _a_scuttle() -> float:     # never straight at you: it runs past, sideways, and turns
	_act("call"); var side := _side()
	for k in 3: _then(2.0 * k, func(): _run(_flat(position).rotated(Vector3.UP, side * (0.75 if k % 2 else -0.75) if k < 2 else 0.0), 0.7, 26.0, 0.8); _beat(0.2, 1.0, func(i): _v({"f": "ring", "at": _gnd(position) + Vector3.UP * 1.1, "u": _dir(i * 0.4), "n": _many(20), "s": 7.5, "r0": rad * 0.6, "life": 6.0}), 0.8))
	return SPELL + 0.4
func _a_whirl() -> float:       # round and round, and always a little closer
	var way := _side(); _beat(0.55, SPELL, func(i): _ring_in(26, 9.0, way * i * 0.9, {"w": 1.1 * way})); _beat(0.45, SPELL, func(i): _wheel(12, 10.0, -way * i * 0.3, {"h": 2})); _beat(1.1, SPELL, func(i): _volley(4 + i % 2, 0.6, 12.0))
	for k in 40: sched(0.8 + 0.12 * k, func(): for p in _alive(): var o: Vector3 = position - p.global_position; o.y = 0.0; if o.length() > 9.0 and o.length() < 50.0: Net.send_to(p.pid, "bump", [0.0, (o.normalized() + o.normalized().cross(Vector3.UP) * way) * 0.45, eid]))
	return SPELL
func _a_foghorn() -> float:
	_beat(1.6, SPELL - 0.8, func(_i): _act("call"); _ring(_gnd(position), 58.0, 19.0, 20.0)); _beat(0.55, SPELL, func(i): _wheel(48, 8.8, i * 0.26, {"star": 6.0, "amp": 0.3})); return SPELL
func _a_shuffle() -> float:     # discs slide over the deck and come to rest in front of you. Then they go off
	_beat(1.25, SPELL - 1.2, func(i):
		var u := _way(); var s := u.cross(Vector3.UP); var c: Vector3 = target.global_position; var l := []; var e := []
		for k in 3 + _many(3): var x := s * (k - (2 + _many(3)) * 0.5) * 4.2; var far: float = 15.0 + 3.0 * ((k + i) % 3); l.append([c - u * 24.0 + x, far]); e.append(_gnd(c - u * (24.0 - far) + x))
		for q in l: var v: float = 2.0 * q[1] / 1.1; _v({"f": "list", "at": q[0] + Vector3.UP * 1.0, "p": PackedVector3Array([q[0] + Vector3.UP]), "q": PackedVector3Array([u]), "s": v, "a": -v / 1.1, "r0": 0.0, "size": 1.6, "life": 1.15, "c": 3})
		sched(1.1, func(): for q in e: _v({"wait": 0.35, "f": "ring", "at": q + Vector3.UP, "u": u, "n": _many(14), "s": 8.0, "r0": 0.6, "life": 5.0})))
	_beat(0.9, SPELL, func(i): _wheel(22, 7.5, i * 0.3)); return SPELL
func _a_deckchairs() -> float:  # they fall over, row after row, all down the deck. There is one aisle, and it is not straight
	var u := _way(); var v := u.cross(Vector3.UP); var c: Vector3 = target.global_position; var aisle := [4]
	for w in 10: sched(0.42 * w, func():
		aisle[0] = clampi(aisle[0] + randi_range(-1, 1), 1, 7); for k in 9: if k != aisle[0]: _tele(_gnd(c + u * (w - 4.5) * 5.4 + v * (k - 4) * 5.4), 2.9, 1.1, 20.0))
	_beat(0.65, SPELL, func(i): _wheel(20, 8.0, i * 0.23)); return SPELL
func _a_crumbs() -> float:      # the gulls take whatever you have dropped on the way. Never go back the way you came
	_act("call"); var gone := {}; _beat(0.24, SPELL - 1.0, func(_i):
		for p in _alive(): var l: Array = gone.get_or_add(p.pid, []); l.append(p.global_position); if l.size() > 3: _tele(_gnd(l.pop_front()), 2.9, 0.9, 15.0))
	_beat(0.42, SPELL, func(i): _shower(12, 15.0, 11.0, Vector3(0.5 * sin(i * 0.5), -1.0, 0.3))); _beat(0.85, SPELL, func(i): _volley(5 + i % 2, 0.8, 11.0)); return SPELL
func _a_bingo() -> float:       # five by five, and every number that is called takes a whole row with it
	Net.cast_all("toastx", ["Bingo on deck 4"]); var c: Vector3 = target.global_position; var lines := range(12); lines.shuffle()
	for w in 7: sched(0.68 * w, func():
		for i in 5: for j in 5: if [i, j + 5, 10 if i == j else -1, 11 if i + j == 4 else -1].has(lines[w]) : _tele(_gnd(c + Vector3((i - 2) * 6.6, 0, (j - 2) * 6.6)), 3.6, 1.15, 22.0))
	_beat(0.5, SPELL, func(i): _wheel(22, 8.5, i * 0.21)); return SPELL + 0.3
# --- The Homeowners
func _a_mow() -> float:         # up and down in stripes, and the clippings fly out on both sides
	for w in 2: _then(3.0 * w, func():
		var d := _flat(position); var s := d.cross(Vector3.UP); _run(d, 1.3, 42.0); _beat(0.14, 1.3, func(i): for q in [-1.0, 1.0]: _v({"f": "ring", "at": _gnd(position) + Vector3.UP * 1.1, "u": s * q + d * 0.5 * sin(i * 1.3), "n": _many(6), "arc": 1.1, "s": 9.5, "r0": rad, "life": 5.0}), 1.1))
	_beat(0.85, SPELL, func(i): _volley(6 + i % 2, 0.9, 12.0), 0.4); return SPELL + 0.2
func _a_fines() -> float:       # your plot is measured, and then what is on it is removed. Do not cross the line while it is drawn
	Net.cast_all("toastx", ["Your hedge is 2 cm too tall"])
	_beat(2.1, SPELL - 1.4, func(_i):
		for p in _alive():
			var c: Vector3 = p.global_position + p.velocity * 0.3; var u := _way()
			for i in 4: var v := u.rotated(Vector3.UP, i * PI / 2); _line(_gnd(c + v * 6.5 - v.cross(Vector3.UP) * 6.5), v.cross(Vector3.UP), 13.0, 0.9, 0.95, 20.0)
			_tele(_gnd(c), 5.6, 2.1, 26.0))
	_beat(0.42, SPELL, func(i): _wheel(24, 8.0, i * 0.21)); return SPELL
func _a_sprinkle() -> float:    # round, and round, and back in one go
	var a0 := randf() * TAU; _beat(0.12, SPELL, func(i): _wheel(6, 10.0, a0 + 2.8 * sin(i * 0.06), {"look": 0, "c": 5})); _beat(0.85, SPELL, func(i): _wheel(26, 7.0, i * 0.3)); return SPELL
func _a_gnomes() -> float:      # new ornaments. They turn on their own
	_beat(0.62, SPELL - 1.6, func(i): var q := _place(i, 4.0, 14.0); _tele(q, 1.7, 1.0, 18.0); for j in 3: _v({"wait": 1.0 + 0.65 * j, "f": "ring", "at": q + Vector3.UP * 0.95, "u": _dir(i + j * 0.22), "n": _many(14), "s": 7.5, "r0": 0.5, "life": 4.0}))
	_beat(0.9, SPELL, func(i): _volley(5 + i % 2, 0.6, 13.0)); return SPELL
func _a_hedge() -> float:       # rows of hedge, each with a gate
	_beat(0.75, SPELL, func(_i): var d := _flat(position); _sheet(d, 17, 1.9, 10.0, _doors(17), {"at": _mouth() + d * rad, "c": 8})); _beat(1.5, SPELL, func(i): _sheet(_flat(position).cross(Vector3.UP) * (1.0 if i % 2 else -1.0), 17, 2.1, 8.5, _doors(17)), 1.3); return SPELL
func _a_mail() -> float:        # reminders. All of them final
	_beat(0.24, SPELL, func(i): _shower(20, 17.0, 10.5, Vector3(sin(i * 0.4) * 0.5, -1.0, cos(i * 0.3) * 0.5))); _beat(0.6, SPELL, func(i): _volley(8 + i % 2, 1.0, 12.0, {"c": 3})); return SPELL
func _a_garage() -> float:      # everything in it comes down the drive
	_beat(1.25, SPELL - 1.2, func(_i): var u := _way(); var c: Vector3 = target.global_position; for j in 5: sched(0.16 * j, func(): _bomb(_gnd(c + u * (j - 2) * 5.0), 3.3, 1.05, 12))); _beat(0.5, SPELL, func(i): _wheel(24, 8.5, -i * 0.17, {"w": 0.6})); return SPELL
func _a_meeting() -> float:     # everybody around the table talks at once, and nobody leaves
	_beat(0.8, SPELL, func(i): _ring_in(34, 8.0, i * 2.3)); _beat(0.42, SPELL, func(i): _wheel(14, 10.0, i * 0.33, {"h": 2})); return SPELL
func _a_bins() -> float:        # it is bin day. They come rolling down the street, all of them, so jump
	Net.cast_all("toastx", ["Bin day"]); var u := _flat(position)
	_beat(1.2, SPELL - 1.0, func(i): _knee(u.rotated(Vector3.UP, [0.0, 0.5, -0.5][i % 3]), 21, 1.5, 13.0)); _beat(0.75, SPELL, func(i): _wheel(18, 8.0, i * 0.31)); return SPELL
func _a_patrol() -> float:      # two torches, looking for you. Walk behind them and not in front of them
	_beat(2.6, SPELL - 2.4, func(w):
		var c: Vector3 = target.global_position; for q in 2: var u := _dir(w * 0.8 + q * PI * 0.5); var s := u.cross(Vector3.UP); for k in 11: sched(0.17 * k, func(): _tele(_gnd(c + u * (k - 5) * 4.4 + s * sin(k * 0.8 + q) * 5.0), 4.0, 1.0, 20.0)))
	_beat(0.5, SPELL, func(i): _wheel(17, 8.5, i * 0.25)); return SPELL
func _a_parking() -> float:     # residents only. There is one free space, and it is somewhere else each time
	_beat(1.6, SPELL - 1.2, func(i):
		var u := _way(); var s := u.cross(Vector3.UP); var c: Vector3 = target.global_position; var free: int = [1, 5, 2, 4][(i + randi() % 2) % 4]; for k in 7: if k != free: _line(_gnd(c - u * 13.0 + s * (k - 3) * 5.0), u, 26.0, 2.3, 1.25, 20.0)
		sched(1.25, func(): _volley(13, 1.6, 10.0)))
	_beat(0.6, SPELL, func(i): _wheel(15, 7.0, i * 0.35, {"look": 0})); return SPELL
func _a_bylaw() -> float:       # the left side of the lawn is closed. Now the right one
	Net.cast_all("toastx", ["New rule: this side is closed"]); var u := _way(); var s := u.cross(Vector3.UP); var c: Vector3 = target.global_position; var side := _side()
	_beat(1.3, SPELL - 1.0, func(i): var q := side if i % 2 else -side; for k in 4: _line(_gnd(c - u * 27.0 + s * q * (4.6 + k * 8.0)), u, 54.0, 4.2, 1.15, 22.0))
	_beat(0.55, SPELL, func(i): _sheet(u if i % 2 else -u, 15, 1.9, 10.0, _doors(15), {"to": c})); return SPELL
# --- The Headhunter
func _a_reap() -> float:
	_act("roar")
	_beat(1.35, SPELL - 0.9, func(w):          # wide swings, one way and then the other
		for k in 7: sched(k * 0.07, func(): if is_instance_valid(target): _line(_gnd(position), _flat(position).rotated(Vector3.UP, (k - 3) * 0.24 * (1 if w % 2 else -1)), 30.0, 2.4, 0.9, 26.0)))
	_beat(0.5, SPELL, func(i): _volley(10, 2.0, 9.0, {"w": 1.7 if i % 2 else -1.7})); return SPELL
func _a_chairs() -> float:      # everything is reaped but one place
	for w in 2: _then(2.9 * w, func():
		Net.cast_all("toastx", ["One position left. Take it"]); var c: Vector3 = target.global_position; var seat := c + _way() * randf_range(5.0, 8.0)
		for i in range(-3, 4): for j in range(-3, 4):
			var q := c + Vector3((i + 0.5 * (absi(j) % 2)) * 5.6, 0.0, j * 4.9); var o := q - seat; o.y = 0.0
			if (q - c).length() < 17.0 and o.length() > 5.6: _tele(_gnd(q), 3.4, 1.8, 28.0)
		for k in 3: sched(1.9 + 0.3 * k, func(): _wheel(38, 9.0, k * 0.09)))
	_beat(0.7, SPELL, func(i): _wheel(14, 6.5, i * 0.4)); return SPELL + 0.4
func _a_scythes() -> float:     # out, and back to the hand that threw them
	_beat(0.6, SPELL - 0.6, func(i): _volley(11 + i % 2, 2.3, 18.0, {"a": -11.5, "life": 3.0, "size": 0.8})); _beat(0.75, SPELL, func(i): _wheel(26, 7.0, i * 0.3, {"look": 0})); return SPELL
func _a_ambush() -> float:
	for w in 3: _then(w * 1.9, func():
		var d := _flat(position); var q := _gnd(target.global_position + d * 8.0); if q.distance_to(arena) > arena_r: q = _gnd(arena)
		for j in 2: _v({"wait": 0.25 * j, "f": "ring", "at": _mouth(), "u": _dir(j * 0.1), "n": _many(26), "s": 9.0, "r0": rad, "life": 6.0})
		_act("warp", [q]); _tele(q, 9.0, 0.95, 30.0); sched(1.0, func(): _wheel(26, 9.0, w * 0.3)))
	_beat(1.15, SPELL, func(i): _volley(6 + i % 2, 0.8, 12.0)); return SPELL + 0.2
func _a_souls() -> float:       # they stop, look at you, and come
	_beat(1.0, SPELL - 0.6, func(i): _pause(13, 12.0, 1.1, i * 0.3, func(l): for g in 3: _then(0.16 * g, func(): _let_go(range(g, l.size(), 3).map(func(k): return l[k]), func(x, k): return _aim(target, x).rotated(Vector3.UP, 0.2 * (k % 3 - 1)), 12.0)), {"look": 3}))
	_beat(0.16, SPELL, func(i): _wheel(4, 8.0, -i * 0.17)); return SPELL
func _a_offers() -> float:      # exciting ones, from all four sides
	var u := _way(); _beat(0.9, SPELL, func(i): _sheet(u.rotated(Vector3.UP, i * PI * 0.5), 19, 1.95, 10.0, _doors(19), {"look": 2, "c": 2})); _beat(1.05, SPELL, func(i): _volley(6 + i % 2, 0.7, 13.0)); return SPELL
func _a_contract() -> float:    # sign, and go
	_beat(0.9, SPELL - 0.8, func(i): for p in _alive(): var g := _gnd(_ahead(p, 0.5)); for k in 2: var d := _dir(i * 0.4 + k * PI * 0.5); _line(g - d * 12.0, d, 24.0, 1.6, 0.95, 9.0))
	var way := _side(); _beat(0.13, SPELL, func(i): _wheel(6, 9.5, way * i * 0.14)); return SPELL
func _a_funnel() -> float:      # many apply
	_beat(0.62, SPELL, func(i): _ring_in(22, 8.0, i * 1.7, {"w": 1.0 if i % 2 else -1.0})); _beat(0.75, SPELL, func(i): _wheel(18, 8.0, i * 0.2)); return SPELL
func _a_graves() -> float:      # they open all around you, and somebody gets up
	_beat(0.95, SPELL - 1.0, func(i):
		for k in 5 + _many(4): var q := _place(0 if k == 0 else 1, 4.0, 15.0); var u := _dir(i * 0.4); _line(_gnd(q - u * 2.6), u, 5.2, 1.5, 1.0, 20.0); sched(1.0, func(): _let_go(range(3).map(func(_k): return q + Vector3.UP), func(x, j): return _aim(target, x).rotated(Vector3.UP, (j - 1) * 0.4), 8.5)))
	_beat(0.6, SPELL, func(i): _wheel(16, 7.5, i * 0.3)); return SPELL
func _a_pendulum() -> float:    # past you, and back again through you. The way through is in the same place both times
	_beat(1.5, SPELL - 1.4, func(i): var u := _way(); _sheet(u, 21, 1.9, 0.0, _doors(21), {"at": _gnd(target.global_position) - u * 15.0 + Vector3.UP, "s": 24.0, "a": -16.0, "life": 3.0, "r0": 0.0, "h": 2, "c": 7 if i % 2 else 4}))
	_beat(0.6, SPELL, func(i): _wheel(16, 8.0, i * 0.28)); return SPELL
func _a_crows() -> float:       # they sit around you, and one after the other they come. Go where the first of them has left
	_beat(1.9, SPELL - 1.8, func(i):
		var c: Vector3 = target.center(); var n := _many(26); var way := 1.0 if i % 2 else -1.0; var l := []; for k in n: l.append(c + _dir(i + way * k * TAU / n) * 12.0)
		for k in n: _let_go([l[k]], func(_x, _k): return Vector3.UP, 0.02, {"life": 0.8 + k * 1.5 / n}); _then(0.8 + k * 1.5 / n, func(): _let_go([l[k]], func(x, _k): return c - x, 15.0)))
	_beat(0.8, SPELL, func(i): _volley(5 + i % 2, 0.7, 11.0)); return SPELL
func _a_severance() -> float:   # a cake with twelve pieces. First every other one, then the rest
	_act("roar"); var a0 := randf() * TAU; _beat(1.05, SPELL - 1.0, func(i):
		var p := _gnd(position); for k in 6: for s in [-0.13, 0.13]: _line(p, _dir(a0 + k * TAU / 6.0 + (PI / 6.0 if i % 2 else 0.0) + s), 46.0, 2.5, 1.1, 15.0))
	_beat(0.5, SPELL, func(i): _wheel(24, 8.5, i * 0.19)); return SPELL
# --- Inner Peace
func _a_breathing() -> float:   # out, a pause, and back in through where they came from
	_beat(0.95, SPELL - 0.6, func(i): _wheel(36, 16.0, i * 0.1, {"a": -9.6, "life": 3.3})); _beat(0.5, SPELL, func(i): _wheel(9, 8.0, i * 0.35, {"c": 1})); _beat(1.2, SPELL, func(i): _volley(4 + i % 2, 0.6, 11.0, {"c": 1})); return SPELL
func _a_mandala() -> float:     # two flowers, one turning each way, drawn on top of each other
	_beat(0.19, SPELL, func(i): for q in [-1.0, 1.0]: _wheel(6, 9.0, q * i * 0.12, {"w": 0.9 * q, "c": 6 if q > 0.0 else 1})); _beat(1.1, SPELL, func(i): _wheel(30, 7.0, i * 0.2, {"look": 3, "c": 2})); return SPELL
func _a_gong() -> float:
	_beat(1.3, SPELL - 0.6, func(i): _act("call"); _act("stomp"); _ring(_gnd(position), 58.0, 23.0 if i % 2 else 16.0, 9.0)); _beat(0.55, SPELL, func(i): _wheel(36, 9.0, i * 0.7, {"arc": TAU * 0.88})); return SPELL
func _a_inhale() -> float:
	## Pulls everybody in, then lets go. Walk against it, or dash.
	Net.cast_all("toastx", ["Breathe in"]); winding = true; _tele(_gnd(position), 15.0, 2.5, 38.0)
	for k in 22: sched(0.1 * k, func():
		for p in _alive():
			var o: Vector3 = position - p.global_position; o.y = 0
			if o.length() > 5.0 and o.length() < 50.0: Net.send_to(p.pid, "bump", [0.0, o.normalized() * (1.5 if phase == 1 else 1.8), eid]))
	_beat(0.55, 2.0, func(i): _ring_in(20, 9.0, i * 1.9), 0.3)
	sched(2.5, func(): winding = false; Net.cast_all("toastx", ["And out"]); _ring(_gnd(position), 50.0, 26.0, 18.0)); _beat(0.4, 3.0, func(i): _wheel(46, 9.5, i * 0.068), 2.7); return SPELL
func _a_lotus() -> float:       # it opens from the middle, one ring of petals after the other
	var a0 := randf() * TAU; var c := position
	for w in 2: for r in 4 + int(heat > 0.5): sched(w * 2.8 + r * 0.4, func(): var n := 5 + r * 2; for k in n: _tele(_gnd(c + _dir(a0 + w * 0.4 + (k + 0.5 * (r % 2)) * TAU / n) * (6.0 + r * 6.2)), 3.0 + r * 0.35, 1.05, 25.0))
	_beat(0.7, SPELL, func(i): _wheel(48, 8.0, i * PI / 8.0, {"star": 8.0, "amp": 0.3})); return SPELL
func _a_beads() -> float:       # a hundred and eight. They hang there, and then the string breaks
	_beat(1.15, SPELL - 0.6, func(i): _pause(27, 13.0, 1.1, i * 0.2, func(l): var c := _heart(l); _let_go(l, func(x, k): return (c - x).rotated(Vector3.UP, 0.8 if (k + i) % 2 else -0.8), 8.0), {"look": 0, "c": 1})); _beat(0.6, SPELL, func(i): _volley(7 + i % 2, 0.9, 12.0)); return SPELL
func _a_palms() -> float:       # one for every breath
	_beat(0.8, SPELL - 1.0, func(i): _bomb(_place(i, 7.0, 15.0), 6.0, 1.15, 28, 14.0)); _beat(0.17, SPELL, func(i): for q in [-1.0, 1.0]: _wheel(3, 9.0, q * i * 0.14, {"all": heat > 0.4})); return SPELL
func _a_koans() -> float:       # what is the sound of one hand? It comes from four sides
	var a0 := randf() * TAU; var c: Vector3 = target.global_position; _beat(0.3, SPELL, func(i): var o := c + _dir(a0 + i * PI * 0.5) * 24.0; o.y = _mouth().y; _v({"f": "ring", "at": o, "u": _aim(target, o) * Vector3(1, 0, 1), "n": _many(15) + i % 2, "arc": 1.7, "s": 9.0, "r0": 0.5, "life": 5.5, "c": [6, 1, 2, 4][i % 4]})); _beat(0.9, SPELL, func(i): _wheel(24, 7.5, i * 0.3)); return SPELL
func _a_incense() -> float:     # four sticks burn down around you, and the smoke curls
	var c: Vector3 = target.global_position; var a0 := randf() * TAU
	_beat(0.16, SPELL, func(i): for q in 4: var o := c + _dir(a0 + q * PI * 0.5) * 17.0; o.y = _gnd(c).y + 1.0; _v({"f": "ring", "at": o, "u": _dir(a0 + q * PI * 0.5 + PI + 0.9 * sin(i * 0.13 + q)), "n": 1 + int(heat > 0.6), "arc": 0.5, "s": 7.0, "r0": 0.3, "life": 6.0, "w": 1.6 if q % 2 else -1.6, "c": 2}))
	_beat(0.95, SPELL, func(i): _wheel(30, 8.0, i * 0.3)); return SPELL
func _a_rake() -> float:        # somebody is drawing lines into the sand. Stay between them, and when the rake turns, turn with it
	var u := _way(); for w in 2: for q in 2: var v := u if (w + q) % 2 == 0 else u.cross(Vector3.UP); if q == 0: _beat(0.3, 2.3, func(_i): _sheet(v, 13, 3.4, 11.0, [], {"to": arena + (target.global_position - arena).snapped(Vector3(3.4, 0.1, 3.4)), "h": 2}), 0.6 + 3.0 * w)
	_beat(1.0, SPELL, func(i): _volley(3 + i % 2, 0.5, 9.0, {"c": 2})); return SPELL
func _a_stones() -> float:      # from one stone to the next. Only the one you are going to is dry
	var c := _gnd(target.global_position); var at := [2, 2]
	_beat(1.15, SPELL - 1.2, func(_i):
		var l := [[1, 0], [-1, 0], [0, 1], [0, -1]].filter(func(d): return at[0] + d[0] in range(5) and at[1] + d[1] in range(5)); var d: Array = l.pick_random(); at[0] += d[0]; at[1] += d[1]
		for i in 5: for j in 5: if i != at[0] or j != at[1]: _tele(_gnd(c + Vector3((i - 2) * 6.0, 0, (j - 2) * 6.0)), 3.1, 1.1, 20.0))
	_beat(0.9, SPELL, func(i): _wheel(20, 6.5, i * 0.3)); return SPELL
func _a_bell() -> float:        # low, then high: jump over the one and stay on the ground for the other
	_beat(0.95, SPELL - 0.6, func(i):
		if i % 3 < 2: _act("call"); _ring(_gnd(position), 58.0, 20.0, 16.0)
		else: _wheel(64, 15.0, i * 0.1, {"at": Vector3(position.x, _gnd(target.global_position).y + 3.1, position.z), "h": 3, "up": 1.3, "c": 1, "size": 0.8}))
	_beat(0.5, SPELL, func(i): _wheel(14, 8.0, i * 0.35)); return SPELL
# --- Burn Rate
func _a_fissure() -> float:     # for whoever stays far away, see COUNTER
	for w in 2 + phase: _then(0.8 * w, func():
		var g := _gnd(position); var d := _flat(position)
		for s in ([-0.35, 0.35] if w % 2 else [-0.7, 0.0, 0.7]): _line(g, d.rotated(Vector3.UP, s), 48.0, 2.8, 1.0, 26.0, 1)
		sched(1.0, func(): _zone("fire", _gnd(g + d * 14.0), 4.5, 6.0, 8.0)))
	return 3.8
func _a_runway() -> float:      # it burns on both sides of you, then closer, and then something takes off
	Net.cast_all("toastx", ["Your runway is getting shorter"])
	for w in 2: _then(3.0 * w, func():
		var d := _way(); var s := d.cross(Vector3.UP); var c: Vector3 = target.global_position - d * 26.0
		for i in 2 + _many(2): for q in [-1.0, 1.0]: _line(_gnd(c + s * q * (6.4 + i * 4.0)), d, 52.0, 2.0, 1.1, 10.0, 1)
		for q in [-1.0, 1.0]: sched(0.8, func(): _line(_gnd(c + s * q * 3.6), d, 52.0, 1.7, 1.0, 10.0, 1))
		sched(1.7, func(): _line(_gnd(c), d, 52.0, 2.4, 1.0, 13.0, 1); _sheet(d, 21, 2.0, 15.0, _doors(21))))
	_beat(0.55, SPELL, func(i): _wheel(20, 8.5, i * 0.24)); return SPELL + 0.4
func _a_margin() -> float:      # a circle of fire closes in on where you stood. Step out over what has burnt already
	Net.cast_all("toastx", ["Margin call"])
	for w in 2: _then(3.0 * w, func():
		var c: Vector3 = target.global_position; for i in 3: var r := (3 - i) * 5.8; var m := int(TAU * r / 6.0); sched(0.55 * i, func(): for k in m: _tele(_gnd(c + _dir(k * TAU / m) * r), 3.2, 1.0, 15.0, 1))
		sched(1.65, func(): _bomb(_gnd(c), 4.4, 1.2, 26)))
	_beat(0.6, SPELL, func(i): _wheel(30, 8.0, i * 0.17, {"arc": TAU * 0.9})); return SPELL
func _a_flames() -> float:      # one long breath from side to side. Go with it, or over it
	_act("roar"); var way := _side(); _beat(0.085, SPELL, func(i): _volley(5, 0.4, 16.0, {"u": _flat(position).rotated(Vector3.UP, way * 1.25 * sin(i * 0.075)), "size": 0.72, "life": 3.2})); _beat(0.8, SPELL, func(i): _wheel(24, 7.5, i * 0.3, {"c": 1})); return SPELL
func _a_spend() -> float:       # the floor goes, piece by piece, and stays gone for a while
	_beat(0.5, SPELL - 1.0, func(i): var q := _place(int(i % 5 > 0), 5.5, 17.0); _bomb(q, 3.0, 1.0, 12, 12.0); sched(1.0, func(): _zone("fire", q, 3.0, 3.0, 3.0))); _beat(1.5, SPELL, func(i): _volley(6 + i % 2, 1.0, 12.0)); _beat(1.0, SPELL, func(i): _wheel(18, 7.5, i * 0.3)); return SPELL
func _a_vent() -> float:
	_beat(0.5, SPELL - 1.0, func(_i): _cast(["m_fire", "s2", "spit", "nade"], center() + Vector3.UP * 4.0, _aim(target, center()) + Vector3(randf_range(-0.6, 0.6), 1.0, randf_range(-0.6, 0.6)))); _beat(0.26, SPELL, func(i): _shower(17, 17.0, 9.5, Vector3(cos(i * 0.4) * 0.4, -1.0, 0.0))); _beat(0.9, SPELL, func(i): _wheel(24, 8.0, i * 0.3)); return SPELL
func _a_meteors() -> float:     # cleared for landing, all of them
	_beat(0.27, SPELL - 1.0, func(i): _bomb(_place(int(i % 4 > 0), 6.0, 22.0), 5.4 if i % 5 == 0 else 3.3, 1.15, 18 if i % 5 == 0 else 8)); _beat(0.9, SPELL, func(i): _wheel(24, 8.0, i * 0.3)); return SPELL
func _a_burnout() -> float:     # starts slowly. Does not stay slow
	var way := _side(); _beat(0.13, SPELL, func(i): _wheel(7, 4.0, way * i * 0.19, {"a": 5.0, "life": 4.8})); _beat(0.65, SPELL, func(i): _volley(6 + i % 2, 0.8, 12.0)); return SPELL
func _a_chart() -> float:       # it only goes down, step by step. Go with it
	var u := _way(); var g := [3]; _beat(0.48, SPELL, func(_i): _sheet(u, 20, 1.95, 11.0, [g[0], g[0] + 1] + ([g[0] + 2] if heat < 0.5 else [])); g[0] = g[0] + 1 if g[0] < 15 else 3); _beat(1.0, SPELL, func(i): _wheel(22, 7.5, i * 0.3)); return SPELL
# --- Blue Screen
func _a_crash() -> float:       # it is somewhere else, and where it was something is left
	for w in 4: _then(1.45 * w, func():
		var q := _gnd(arena + _way() * randf_range(8.0, arena_r * 0.6)); for j in 2: _v({"wait": 0.3 * j, "f": "ring", "at": _mouth(), "u": _dir(w + j * 0.1), "n": _many(32), "s": 9.5, "r0": rad, "life": 6.0})
		_act("warp", [q]); _tele(q, 7.0, 0.95, 26.0, 4))
	_beat(0.7, SPELL, func(i): _volley(7 + i % 2, 0.8, 13.0)); return SPELL
func _a_lag() -> float:         # the connection is unstable: goes, hangs, goes
	Net.cast_all("toastx", ["Connection unstable"])
	_beat(0.95, SPELL, func(i): _pause(30, 16.0, 0.75, i * 0.2, func(l): var c := _heart(l); _let_go(l, func(x, _k): return x - c, 0.4, {"life": 0.5}); sched(0.45, func(): _let_go(l, func(x, _k): return x - c, 13.0)))); _beat(0.6, SPELL, func(i): _volley(8 + i % 2, 1.1, 12.0)); return SPELL
func _window(o := {}) -> void:
	## A small square one, from any side, straight at you.
	var u := _way(); var q: Vector3 = target.center() - u * 25.0; q.y = maxf(_gnd(q).y + 0.7, target.center().y - 1.6); _v({"f": "wall", "at": q, "u": u, "n": maxi(_many(7), 4), "step": 1.0, "h": 4, "up": 1.0, "s": 11.0, "life": 5.0, "size": 0.5}.merged(o, true))
func _a_popups() -> float:
	_beat(0.5, SPELL, func(_i): _cast(["ad"], center() + Vector3(randf_range(-4, 4), randf_range(-2, 3), randf_range(-2, 2)), Fx.rv() + Vector3.UP * 0.6)); _beat(0.42, SPELL, func(_i): _window()); _beat(0.9, SPELL, func(i): _wheel(24, 8.0, i * 0.3)); return SPELL
func _a_scan() -> float:
	## Bars roll across the whole floor, a step apart.
	var u := _way(); var v := u.cross(Vector3.UP); for w in 2: for k in 10: sched(w * 2.9 + k * 0.28, func(): _line(_gnd(arena + u * ((k - 4.5) * 11.5 * (1 if w == 0 else -1)) - v * 54.0), v, 108.0, 2.4, 1.0, 26.0, 4))
	_beat(0.5, SPELL, func(i): _wheel(26, 8.5, i * 0.21)); return SPELL + 0.3
func _a_tiles() -> float:
	## Half the floor is valid. Then the other half.
	Net.cast_all("toastx", ["Checking the floor for errors"])
	for w in 4: sched(w * 1.5, func():
		for i in 7: for j in 7:
			var q := Vector3((i - 3) * 14.0, 0, (j - 3) * 14.0)
			if (i + j) % 2 == w % 2 and q.length() < arena_r - 4.0: _tele(_gnd(arena + q), 7.0, 1.25, 26.0, 4))
	_beat(0.75, SPELL, func(i): _wheel(22, 7.5, i * 0.3)); _beat(1.2, SPELL, func(i): _volley(4 + i % 2, 0.6, 12.0)); return SPELL + 0.4
func _a_stackdump() -> float:   # everything it knew, in no order
	_beat(0.21, SPELL, func(i): _shower(18, 16.0, 12.0, Vector3(0.0, -1.0, 0.35 * sin(i * 0.5)))); _beat(0.55, SPELL, func(i): _volley(9 + i % 2, 1.3, 11.0)); return SPELL
func _a_freeze() -> float:      # everything stops in the air. You do not have long
	var held := []; _beat(0.42, 3.0, func(i): _pause(20, 11.0 + 3.0 * (i % 3), 0.9, i * 0.35, func(l): held.append_array(l); _let_go(l, func(x, _k): return x - position, 0.02, {"life": maxf(4.6 - i * 0.42 * _slack(), 0.4)})), 0.3)
	for g in 4: sched(5.0 + 0.22 * g, func(): if is_instance_valid(target): _let_go(range(g, held.size(), 4).map(func(k): return held[k]), func(x, _k): return _aim(target, x), 10.0));
	return SPELL + 0.6
func _a_loading() -> float:     # one piece of the circle is always missing. It is somewhere else each time
	_beat(0.27, SPELL, func(i): _wheel(24, 9.5, i * PI * 0.25, {"arc": TAU * lerpf(0.72, 0.86, heat)})); _beat(1.2, SPELL, func(_i): _volley(6, 0.7, 14.0)); return SPELL
func _a_cursor() -> float:      # it points at you, and then it clicks
	_beat(0.95, SPELL - 0.8, func(_i):
		var u := _way(); var s := u.cross(Vector3.UP); var c: Vector3 = target.center() - u * 15.0; var l := []; for k in 6: for q in ([0.0] if k == 0 else [-1.0, 1.0]): l.append(c - u * k * 1.1 + s * q * k * 0.75)
		for k in 4: l.append(c - u * (5.6 + k * 1.1))
		_let_go(l, func(_x, _k): return Vector3.UP, 0.02, {"life": 0.85}); sched(0.85, func(): _let_go(l, func(_x, _k): return u, 21.0)))
	_beat(0.5, SPELL, func(i): _wheel(18, 8.0, i * 0.25)); return SPELL
func _a_recycle() -> float:     # everything goes back to where it came from, from behind you
	_beat(0.72, SPELL - 0.8, func(i): var v := 10.0 * _pace(); _v({"f": "ring", "at": _mouth(), "u": _dir(i * 2.1), "arc": TAU * 0.86, "n": _many(54), "s": -v, "r0": 44.0, "life": 42.0 / v})); _beat(0.6, SPELL, func(i): _volley(6 + i % 2, 0.9, 11.0)); return SPELL
func _a_typing() -> float:      # letter by letter, and every line begins again on the left
	for w in 3: _then(1.9 * w, func():
		var u := _way(); var s := u.cross(Vector3.UP); var c: Vector3 = target.center() - u * 17.0; var n := 16 + _many(12); var out := _holes(n)
		for k in n: if not k in out: sched(0.06 * k, func(): _let_go(range(1 + int(heat > 0.3)).map(func(h): return c + s * (k - n * 0.5) * 1.35 + Vector3.UP * h * 1.3), func(_x, _k): return u, 10.0, {"size": 0.66})))
	_beat(0.7, SPELL, func(i): _wheel(19, 7.5, i * 0.31)); return SPELL
func _a_virus() -> float:       # one, two, four, eight. It always grows away from where it was
	Net.cast_all("toastx", ["1 threat found. 2 threats found"]); _beat(2.3, SPELL - 2.0, func(i): _infect(_gnd(target.global_position), _dir(i), 0)); _beat(0.55, SPELL, func(i): _wheel(20, 8.0, i * 0.23)); return SPELL
func _infect(q: Vector3, u: Vector3, gen: int) -> void:
	_bomb(q, 3.6, 1.0, 8, 18.0); if gen < 3: sched(0.45, func(): for s in [-0.75, 0.75]: var d := u.rotated(Vector3.UP, s * (1.0 if gen else 2.0)); _infect(_gnd(q + d * 6.6), d, gen + 1))
# --- Terms of Service
func _a_clauses() -> float:
	## Row after row of paragraphs. Each row has two gaps, and nobody reads far enough to find them.
	Net.cast_all("toastx", ["Please read paragraphs 1 to 97"]); var a := randf() * TAU; var u := Vector3(cos(a), 0, sin(a)); var v := u.cross(Vector3.UP)
	for w in 12: sched(0.45 * w, func():
		var gap := randi() % 8; var row := (w % 9 - 4) * 12.0
		for k in 9: if k != gap and k != gap + 1: var q := arena + u * row + v * (k - 4) * 12.5; if q.distance_to(arena) < arena_r: _tele(_gnd(q), 6.0, 1.1, 26.0))
	_beat(0.6, SPELL, func(i): _wheel(24, 8.5, i * 0.23)); return SPELL
func _a_sign() -> float:
	Net.cast_all("toastx", ["Sign here, here and here"])
	_beat(0.7, SPELL - 0.8, func(w): for p in _alive(): var g := _gnd(p.global_position + p.velocity * 0.4); for k in 2: var d := _dir(PI / 4 + w * 0.3 + k * PI / 2); _line(g - d * 10.0, d, 20.0, 2.0, 0.95, 7.0))
	var way := _side(); _beat(0.13, SPELL, func(i): _wheel(5, 9.5, way * i * 0.15)); return SPELL
func _holes(n: int) -> Array:      # room between the words
	var out := []; var g := randi_range(1, 4); var w := 2 + int(heat < 0.4)
	while g < n - w:
		for k in w: out.append(g + k)
		g += randi_range(6, 9)
	return out
func _a_print() -> float:       # line after line of small letters. There is room between the words
	var u := _way(); _beat(0.58, SPELL, func(_i): _sheet(u, 28, 1.3, 9.0, _holes(28), {"size": 0.44})); _beat(1.0, SPELL, func(i): _volley(6 + i % 2, 0.7, 13.0)); return SPELL
func _a_renewal() -> float:     # the same again, and again, without anybody having asked for it
	Net.cast_all("toastx", ["This attack renews automatically"]); var u := _way(); var n := 20
	for w in 3: var g := _doors(n); _beat(0.75, 2.0, func(i): _sheet(u.rotated(Vector3.UP, w * PI / 3.0), n, 1.9, 10.0, g if i % 2 else _doors(n)); _wheel(26, 8.0, i * 0.15), 0.6 + 2.0 * w)
	return SPELL + 0.3
func _a_dive() -> float:
	mode_t = 4.0; goal = target.global_position + Vector3.UP * 1.5; _tele(_gnd(target.global_position), 6.0, 1.0, 26.0)
	_beat(0.2, SPELL, func(i): var c: Vector3 = segs[(i * 3) % segs.size()].global_position + Vector3.UP; var u := _aim(target, c); _let_go(range(3).map(func(_k): return c), func(_x, k): return u.rotated(Vector3.UP, (k - 1) * 0.28), 11.0)); _beat(0.8, SPELL, func(i): _wheel(26, 8.0, i * 0.3)); return SPELL
func _a_fineprint() -> float:   # both sides of the paper
	_beat(0.5, SPELL, func(i): _sheet(_dir(PI * 0.5 * (i % 2)), 26, 1.4, 9.0, _holes(26), {"size": 0.42})); _beat(1.0, SPELL, func(_i): _volley(5, 0.6, 14.0)); return SPELL
func _a_amend() -> float:       # three parts of it stay, the rest was struck out
	_beat(0.46, SPELL, func(i): for q in 3: _wheel(10, 9.0, i * 0.3 + q * TAU / 3.0, {"arc": 1.45, "w": 0.7 if i % 2 else -0.7})); _beat(1.0, SPELL, func(i): _ring_in(18, 8.0, i * 1.9)); return SPELL
func _a_initials() -> float:    # on every page
	_beat(0.5, SPELL, func(i): var l := range(i % 2, segs.size(), 2).map(func(k): return segs[k].global_position + Vector3.UP); for s in ([0.0] if heat < 0.4 else [-0.2, 0.2]): _let_go(l, func(x, _k): return _aim(target, x).rotated(Vector3.UP, s), 10.0)); _beat(0.55, SPELL, func(i): _wheel(24, 8.0, i * 0.25)); return SPELL
func _a_staple() -> float:      # left and right of you, and then exactly where you were safe
	_beat(1.15, SPELL - 1.0, func(_i): for p in _alive(): var c := _gnd(p.global_position + p.velocity * 0.3); var s := _way(); for q in [-1.0, 1.0]: _tele(_gnd(c + s * q * 6.4), 4.4, 1.0, 20.0); _tele(c, 3.4, 1.6, 20.0))
	_beat(0.5, SPELL, func(i): _wheel(20, 8.5, i * 0.27)); return SPELL
func _a_redact() -> float:      # black bars over everything. One line can still be read
	_beat(1.7, SPELL - 1.4, func(i):
		var u := _dir(i * PI * 0.5 + 0.3); var s := u.cross(Vector3.UP); var c: Vector3 = target.global_position; var free: int = [3, 5][randi() % 2]; for k in 9: if k != free: sched(0.07 * k, func(): _line(_gnd(c - u * 27.0 + s * (k - 4) * 5.2), u, 54.0, 2.4, 1.25, 20.0)))
	_beat(0.55, SPELL, func(i): _wheel(18, 7.5, i * 0.33)); return SPELL
func _a_flutter() -> float:     # it is losing pages, all along itself. They come down slowly and not where you think
	_beat(0.34, SPELL, func(i): _let_go(range(i % 3, segs.size(), 3).map(func(k): return segs[k].global_position), func(_x, k): return Vector3(sin(i * 0.7 + k), -0.9, cos(i * 0.7 + k)), 7.0, {"w": 1.5 if i % 2 else -1.5})); _beat(0.3, SPELL, func(i): _shower(9, 14.0, 7.0, Vector3(sin(i * 0.3) * 0.7, -1.0, cos(i * 0.3) * 0.7))); _beat(0.9, SPELL, func(i): _volley(6 + i % 2, 0.9, 11.0)); return SPELL
func _a_tear() -> float:        # the page is torn in two, right where you stand, and both halves fly apart
	_act("roar"); _beat(1.45, SPELL - 1.3, func(i):
		var u := _dir(i * 1.3 + randf() * 0.5); var s := u.cross(Vector3.UP); var q: Vector3 = target.global_position - u * 24.0; var l := []
		for k in 8: var e := target.global_position + u * (-24.0 + (k + 1) * 6.0) + s * (2.6 if k % 2 else -2.6); _line(_gnd(q), e - q, q.distance_to(e), 2.3, 1.05, 22.0); l.append(_gnd((q + e) * 0.5) + Vector3.UP); q = e
		sched(1.05, func(): for x in l: for w in [-1.0, 1.0]: _v({"f": "ring", "at": x, "u": s * w, "n": _many(5), "arc": 0.7, "s": 9.0, "r0": 0.6, "life": 5.0})))
	_beat(0.6, SPELL, func(i): _wheel(16, 8.0, i * 0.3)); return SPELL
# --- Legacy System
func _a_cards() -> float:       # stack after stack, and every other one fits into the gaps of the last
	_beat(0.3, SPELL, func(i): _volley(13 + i % 2, 1.5, 10.0 + 2.0 * (i % 3))); _beat(0.9, SPELL, func(i): _wheel(26, 7.5, i * 0.3, {"look": 0})); return SPELL
func _a_dump() -> float:        # what it lets go of is hardly ever cleared away. Mind how much room is left
	Net.cast_all("toastx", ["Memory leak"]); _act("stomp"); _tele(_gnd(position), 11.0, 1.25, 20.0, 1)
	_beat(0.2, SPELL, func(i): _v({"f": "ring", "at": _mouth() + _way() * randf_range(rad, 22.0), "u": _way(), "n": _many(6), "s": randf_range(1.6, 3.4), "r0": 0.4, "life": 7.5, "size": 0.9, "look": 0 if i % 2 else 2}), 1.2); _beat(0.8, SPELL, func(i): _volley(6 + i % 2, 0.7, 13.0)); return SPELL + 0.4
func _a_batch() -> float:
	## Two thirds of the floor, three times. The free third moves along.
	for w in 3: sched(w * 1.8, func():
		Net.cast_all("toastx", ["Batch job {0} of 3", str(w + 1)])
		for i in 8: for j in 8:
			var q := Vector3((i - 3.5) * 13.0, 0, (j - 3.5) * 13.0)
			if (i + j + w) % 3 != 0 and q.length() < arena_r - 2.0: _tele(_gnd(arena + q), 6.6, 1.35, 26.0))
	_beat(0.65, SPELL, func(i): _wheel(24, 7.5, i * 0.25)); return SPELL + 0.3
func _a_stack() -> float:
	var a0 := randf() * TAU; var way := _side(); _beat(0.42, SPELL - 0.6, func(i): for q in 4: _line(_gnd(position), _dir(a0 + way * i * 0.2 + q * PI * 0.5), 52.0, 1.6, 0.95, 11.0, 4)); _beat(0.5, SPELL, func(i): _wheel(24, 8.0, -way * i * 0.19)); return SPELL
func _a_rollback() -> float:
	## Back to the last version that worked, unless somebody breaks the tape first. What it fires meanwhile comes back as well.
	if hpf > 0.93: return _a_punch()
	var h0 := hp; _act("mode", ["tape"]); Net.cast_all("toastx", ["Restoring an earlier version. Break the tape!"]); mode_t = 4.0
	_beat(0.5, 3.6, func(i): _wheel(34, 16.0, i * 0.13, {"a": -9.6, "life": 3.3})); _beat(0.9, 3.6, func(i): _volley(4 + i % 2, 0.6, 12.0))
	sched(4.0, func():
		_act("mode", [""])
		if h0 - hp > maxhp * 0.01: Net.cast_all("toastx", ["The tape snapped"]); act_cd = 2.6; frz = 0.0; stun = 1.0
		else: hp = minf(hp + maxhp * 0.07, maxhp); _act("healed"))
	return 4.8
func _a_punch() -> float:       # cards as large as a house, with holes just large enough
	var u := _way(); _beat(0.85, SPELL, func(i): _sheet(u.rotated(Vector3.UP, (i % 3) * PI / 3.0), 24, 1.5, 9.5, _holes(24), {"h": 4, "up": 1.5, "size": 0.5, "c": 2})); _beat(0.7, SPELL, func(i): _volley(6 + i % 2, 0.8, 13.0)); return SPELL
func _a_spool() -> float:       # both reels at once, and they do not turn the same way
	_beat(0.14, SPELL, func(i): var s := _flat(position).cross(Vector3.UP); for q in [-1.0, 1.0]: _wheel(5, 9.0, q * i * 0.17, {"at": _mouth() + s * q * 9.0, "r0": 0.5, "c": 8 if q > 0.0 else 2})); _beat(1.0, SPELL, func(i): _wheel(28, 7.0, i * 0.3, {"look": 0})); return SPELL
func _a_cron() -> float:        # twelve, one, two: always on time, always from the next hour
	var c: Vector3 = target.global_position; _beat(0.38, SPELL, func(i): var q := c + _dir(-i * TAU / 12.0) * 19.0; q.y = _mouth().y; _v({"f": "ring", "at": q, "u": _aim(target, q) * Vector3(1, 0, 1), "n": _many(24), "s": 8.5, "r0": 0.4, "life": 6.0})); _beat(1.5, SPELL - 1.0, func(i): _bomb(_place(i, 4.0, 8.0), 3.4, 1.05, 14)); return SPELL
func _a_braid() -> float:       # two tapes, over and under each other. There is room in every loop
	var u := _flat(position); var s := u.cross(Vector3.UP); var c := _mouth(); _beat(0.085, SPELL, func(i): for q in [-1.0, 1.0]: for k in 1 + int(heat > 0.5): var o: Vector3 = s * (q * sin(i * 0.23) * 5.0 + (k * 2 - 1) * 10.0 * int(heat > 0.5)); _let_go([c + u * rad + o], func(_x, _k): return u, 10.0, {"c": 8 if q > 0.0 else 2, "life": 6.0}))
	_beat(0.75, SPELL, func(i): _wheel(20, 7.5, i * 0.3, {"look": 0})); return SPELL
func _a_panel() -> float:       # four large lamps, one after the other. You are always standing between them
	_beat(2.6, SPELL - 2.2, func(_w):
		var c: Vector3 = target.global_position; var l := range(4); l.shuffle(); l.append_array(l.slice(0, 2)); var a0 := randf() * TAU
		for k in l.size(): sched(0.42 * k, func(): _tele(_gnd(c + _dir(a0 + l[k] * PI * 0.5) * 7.4), 7.2, 1.05, 22.0, 4)))
	_beat(0.55, SPELL, func(i): _wheel(18, 8.0, i * 0.25)); return SPELL
func _a_jam() -> float:         # the paper stops right in front of you. And then somebody opens the flap
	_beat(1.95, SPELL - 1.9, func(_i):
		var u := _way(); var s := u.cross(Vector3.UP); var c: Vector3 = target.center(); var rows := 2 + int(heat > 0.5); var n := 19
		for r in rows: var g := _doors(n); var far := 20.0 - r * 3.0; var t := 0.9; var l := []; for k in n: if not k in g: l.append(c - u * 27.0 + s * (k - 9) * 1.9); _let_go(l, func(_x, _k): return u, 2.0 * far / t, {"a": -2.0 * far / (t * t), "life": t}); _then(t, func(): _let_go(l.map(func(x): return x + u * far), func(_x, _k): return Vector3.UP, 0.02, {"life": 0.45}); sched(0.45 + 0.12 * r, func(): _let_go(l.map(func(x): return x + u * far), func(_x, _k): return u, 14.0))))
	_beat(0.6, SPELL, func(i): _wheel(19, 7.5, i * 0.28)); return SPELL
func _a_y2k() -> float:         # everything stops at midnight. Then it is 1900 again, and all of it goes back
	Net.cast_all("toastx", ["31.12.99, 23:59:56"]); var held := []
	for i in 5: _then(0.3 + 0.62 * i, func(): _pause(26, 15.0 + 4.5 * i, 0.9, i * 0.21, func(l): held.append_array(l); _let_go(l, func(_x, _k): return Vector3.UP, 0.02, {"life": 3.6 - 0.62 * i})))
	sched(4.8, func(): Net.cast_all("toastx", ["01.01.00"]); var c := _mouth(); _let_go(held, func(x, _k): return (c - x) * Vector3(1, 0, 1), 12.0, {"c": 2, "life": 5.0})); _beat(0.7, 4.2, func(i): _volley(5 + i % 2, 0.7, 11.0)); return SPELL + 0.8
# --- Deepfake
func _ball(n: int, s: float, o := {}) -> void: _v({"f": "ball", "at": center(), "turn": randf() * TAU, "n": _many(n), "s": s * _pace(), "r0": rad * 0.8, "life": 6.0}.merged(o, true))
func _a_school() -> float:      # a shoal comes through, all of them turning together
	_beat(0.62, SPELL, func(i):
		var d := (_way() + Vector3.UP * randf_range(-0.4, 0.4)).normalized(); var s := d.cross(Vector3.UP).normalized(); var u := s.cross(d); var c: Vector3 = target.center() - d * 22.0; var l := []; for a in 3 + _many(4): for b in 5: l.append(c + s * (a - 3) * 2.0 + u * (b - 2) * 2.0 + d * randf_range(-2.5, 2.5))
		_let_go(l, func(_x, _k): return d, 11.0, {"w": 0.35 if i % 2 else -0.35, "look": 1})); _beat(1.1, SPELL, func(_i): _ball(60, 8.0); _let_go(range(3).map(func(_k): return center()), func(x, k): return _aim(target, x).rotated(Vector3.UP, (k - 1) * 0.25), 12.0)); return SPELL
func _a_chomp() -> float:
	for w in 2: _then(w * 2.9, func():
		var d: Vector3 = (target.center() + target.velocity * 0.3 - center()).normalized(); winding = true; yaw = atan2(-d.x, -d.z); _act("roar"); _line(center(), d, 42.0, 3.2, 0.95, 0.0)
		sched(0.95, func(): winding = false; goal = d; mode_t = 1.15; _act("mode", ["charge"])); sched(2.15, func(): _ball(120, 9.0)))
	_beat(0.75, SPELL, func(_i): _ball(46, 8.0)); return SPELL
func _a_fakes() -> float:       # which one of them do you know?
	Net.cast_all("toastx", ["Is that you?"]); var there := Enemies.I.units.filter(func(e): return e.type == "fake").size()
	for k in mini(2, 4 - there): _then(0.3 * k, func(): Enemies.I.spawn("fake", target.global_position + _way() * 12.0 + Vector3.UP * randf_range(0, 5), Enemies.I.level_at(arena, true) - 1.0))
	var a0 := randf() * TAU; var c: Vector3 = target.center(); _beat(0.36, SPELL, func(i): var o := c + _dir(a0 + i * TAU / 3.0) * 22.0; _let_go(range(_many(9)).map(func(_k): return o), func(x, k): return _aim(target, x).rotated(Vector3.UP, (k - _many(9) * 0.5) * 0.16), 10.5)); _beat(1.2, SPELL, func(_i): _ball(70, 8.0)); return SPELL
func _a_ink() -> float:
	_act("ink", [6.0]); _beat(0.55, SPELL - 0.8, func(_i): for p in _alive(): for k in 2: _tele(p.center() + p.velocity * 0.45 + (Fx.rv() * randf_range(5, 12) if k else Vector3.ZERO), 5.0, 1.0, 8.0, 8)); _beat(0.7, SPELL, func(_i): _ball(56, 8.0)); return SPELL
func _a_gulp() -> float:
	winding = true; _tele(center(), 14.0, 2.4, 40.0)
	for k in 22: sched(0.1 * k, func(): for p in _alive(): var o: Vector3 = center() - p.center(); if o.length() > 4.0 and o.length() < 48.0: Net.send_to(p.pid, "bump", [0.0, o.normalized() * (1.9 if phase == 1 else 2.3), eid]))
	sched(2.4, func(): winding = false); _beat(0.55, 2.9, func(_i): _ball(140, 10.0), 2.6); return SPELL
func _a_sonar() -> float:
	## Whole balls of shots. Slip through between two of them.
	_beat(0.8, SPELL, func(i):
		if i % 2 == 0: _act("call")
		_ball(110, 9.0))
	_beat(0.8, SPELL, func(_i): _let_go(range(3).map(func(_k): return center()), func(x, k): return _aim(target, x).rotated(Vector3.UP, (k - 1) * 0.2), 14.0)); return SPELL
func _a_lamps() -> float:       # small lights all around you. Then they come closer
	_beat(0.85, SPELL - 1.2, func(i):
		var c: Vector3 = target.center(); var n := _many(26); var l := []; for k in n: var y := 1.0 - 2.0 * (k + 0.5) / n; var a: float = k * 2.4 + i; l.append(c + Vector3(cos(a) * sqrt(1.0 - y * y), y * 0.8, sin(a) * sqrt(1.0 - y * y)) * 14.0)
		_let_go(l, func(_x, _k): return Vector3.UP, 0.1, {"life": 1.25, "look": 3}); _then(1.2, func(): _let_go(l, func(x, _k): return _aim(target, x), 8.5)))
	_beat(0.9, SPELL, func(_i): _ball(50, 8.0)); return SPELL
func _a_chorus() -> float:      # one voice, many mouths
	var way := _side(); _beat(0.2, SPELL, func(i): _wheel(5, 9.5, way * i * 0.17, {"h": 3, "up": 2.4, "at": _mouth() - Vector3.UP * 2.4})); _beat(1.0, SPELL, func(_i): _ball(70, 7.5, {"c": 5})); return SPELL
func _a_net() -> float:         # with a hole in it. Nobody has mended it
	_beat(1.35, SPELL - 0.8, func(_i):
		var d := (_way() + Vector3.UP * randf_range(-0.25, 0.25)).normalized(); var s := d.cross(Vector3.UP).normalized(); var u := s.cross(d); var c: Vector3 = target.center() - d * 22.0; var x := randi_range(-3, 2); var y := randi_range(-2, 1); var l := []
		for a in range(-6, 7): for b in range(-4, 5): if not (a in [x, x + 1] and b in [y, y + 1]) and (a + b) % 2 == 0 or (heat > 0.5 and not (a in range(x - 1, x + 3) and b in range(y - 1, y + 3))): l.append(c + s * a * 1.8 + u * b * 1.8)
		_let_go(l, func(_x, _k): return d, 12.0))
	_beat(1.0, SPELL, func(_i): _ball(50, 8.0)); return SPELL
func _a_jelly() -> float:       # they rise from the bottom, one breath at a time. Swim between them
	_beat(0.4, SPELL, func(i): var c: Vector3 = target.center() + (_way() * randf_range(3.0, 15.0) if i % 3 else Vector3.ZERO) + Vector3.DOWN * 13.0; var n := 4 + _many(6); for r in 2: _let_go(range(n).map(func(k): return c + _dir(k * TAU / n) * (1.2 + r * 1.3) - Vector3.UP * r), func(_x, k): return Vector3.UP + _dir(k * TAU / n) * 0.1, 8.0, {"look": 3 if r else 0, "c": 5}))
	_beat(0.9, SPELL, func(_i): _let_go(range(5).map(func(_k): return center()), func(x, k): return _aim(target, x).rotated(Vector3.UP, (k - 2) * 0.2), 12.0)); return SPELL
func _a_undertow() -> float:    # the water goes this way. Now it goes that way
	var u := [_way()]; for w in 3: sched(0.4 + 1.9 * w, func(): u[0] = (u[0] as Vector3).rotated(Vector3.UP, PI * 0.7) + Vector3.UP * randf_range(-0.3, 0.3); _act("call"))
	for k in 54: sched(0.6 + 0.1 * k, func(): for p in _alive(): Net.send_to(p.pid, "bump", [0.0, u[0] * 1.0, eid]))
	_beat(0.5, SPELL, func(_i): var d: Vector3 = (u[0] as Vector3).normalized(); var s := d.cross(Vector3.UP).normalized(); var c: Vector3 = target.center() - d * 20.0; _let_go(range(_many(16)).map(func(_k): return c + s * randf_range(-13.0, 13.0) + Vector3.UP * randf_range(-6.0, 6.0)), func(_x, _k): return d, 12.0)); _beat(1.1, SPELL, func(_i): _ball(54, 8.0)); return SPELL
func _a_depth() -> float:       # they sink, and go off at exactly your depth
	_beat(0.55, SPELL - 1.0, func(i): var q: Vector3 = target.center() + target.velocity * 0.6 + (Fx.rv() * randf_range(5.0, 13.0) if i % 2 else Vector3.ZERO); _let_go([q + Vector3.UP * 9.0], func(_x, _k): return Vector3.DOWN, 9.0, {"life": 1.0, "size": 1.5, "c": 3}); _tele(q, 4.6, 1.0, 22.0, 2); _v({"wait": 1.0, "f": "ball", "at": q, "turn": i, "n": _many(22), "s": 7.5, "r0": 0.6, "life": 4.0})); _beat(0.9, SPELL, func(_i): _ball(46, 8.0)); return SPELL
# --- The Algorithm
func _a_mirror() -> float:
	## Casts the players' own builds back at them: their shots, their rhythm, its own damage.
	_beat(0.75, SPELL, func(i): _wheel(24, 8.0, i * 0.23), 1.0)
	var al := _alive(); var p: Node3D = al[randi() % al.size()]
	var b: Array = Game.build_of(p.pid)
	if b.is_empty(): return SPELL
	var hand := randi() % b.size()
	var s: Array = b[hand].filter(func(x): return x != "" and (Mods.get_mod(x).type != Mods.T.STATIC or x in ["boom", "cryo", "short"]) and not x in ["blink", "tele", "nuke", "p_heal", "drone", "dnd", "crosspromo"])
	s = s.map(func(x): return "slash" if Melee.swings(Mods.get_mod(x)) else Gags.plain(x))      # it keeps its distance
	if s.is_empty(): s = ["home", "spark"]
	Net.cast_all("toastx", ["THE ALGORITHM copies {0}'s right hand" if hand == 1 else "THE ALGORITHM copies {0}'s left hand", p.pname])
	var heavy := 0.0
	for m in s: heavy += Mods.get_mod(m).mana
	var n := clampi(int(260.0 / maxf(heavy, 26.0)), 2, 6) + phase; var gap := 0.62 if heavy > 70.0 else 0.4
	_act("roar"); winding = true
	for k in n: sched(1.0 + gap * k, func():
		winding = false
		power.pot.cap = maxi(s.size(), 1); power.set_slots(s); power.mana = 99999; var tree := power.cast()
		if not tree.is_empty() and is_instance_valid(p): Net.cast_all("ecast", [eid, tree, center() + _aim(p, center()) * 3.0, _aim(p, center()), randi(), minf(1.0, MIRROR[mini(phase, 2) - 1] * might / maxf(peak(tree) * dm, 1.0))]))
	return maxf(1.6 + gap * n, SPELL)

const MIRROR := [50.0, 60.0]   # the hardest single hit a copied build may land, on somebody with 100 HP
static func peak(shot: Array) -> float:
	## Damage of the hardest hit in a cast, counting everything its payloads carry.
	var v := 0.0
	for e in shot[1]:
		var d := Mods.at(e[0]); var m := Power.mods_of(shot, e); var k: float = m.get("dmul", 1.0) * (e[4] * e[5] if e.size() > 5 else 1.0)
		var a: float = (d.d + m.get("dmg", 0.0)) * k if d.d > 0.0 else 0.0
		var b: float = (d.xd + m.get("xdmg", 0.0) + (m.get("dmg", 0.0) if d.d <= 0.0 else 0.0)) * k if d.x + m.get("expl", 0.0) > 0.0 else 0.0
		v = maxf(v, maxf(a, b) + 0.2 * minf(a, b))
		if e[3] != null and not e[3].is_empty(): v = maxf(v, peak(e[3]))
	return v
func _a_ads() -> float:
	_beat(0.45, SPELL, func(_i): _cast(["ad"], center() + Vector3(randf_range(-4, 4), randf_range(-2, 4), randf_range(-4, 4)), Fx.rv() + Vector3.UP * 0.6)); _beat(0.3, SPELL, func(i): _wheel(18, 9.0, i * 0.27, {"h": 1 + i % 2})); return SPELL
func _a_grid() -> float:
	for w in 2: sched(2.8 * w, func():
		var off := randf_range(-4, 4)
		for k in 7:
			var o := (k - 3) * 13.0 + off; _line(_gnd(arena + Vector3(o, 0, -52)), Vector3(0, 0, 1), 104.0, 1.9, 1.3, 24.0, 4)
			if heat > 0.3: sched(0.9, func(): _line(_gnd(arena + Vector3(-52, 0, o)), Vector3(1, 0, 0), 104.0, 1.9, 1.2, 24.0, 4)))
	_beat(0.45, SPELL, func(i): _wheel(24, 8.0, i * 0.22)); return SPELL
func _a_predict() -> float:     # it marks the way you are going, all of it, each place for the moment you would be there. So do not
	_beat(1.05, SPELL - 0.8, func(_i):
		for p in _alive():
			var v: Vector3 = p.velocity; v.y = 0.0; v = v.limit_length(16.0)
			for i in (6 if v.length() > 2.0 else 1): _tele(_gnd(p.global_position + v * (0.9 + i * 0.28)), 3.2, 0.95 + i * 0.28, 10.0, 4))
	_beat(0.7, SPELL, func(i): _volley(7 + i % 2, 1.4, 10.0)); return SPELL
func _a_feed() -> float:        # it never ends. The gap wanders, so go along with it
	var u := _way(); var n := 19; var g := [n / 2 - 1]; _beat(0.5, SPELL, func(_i): _sheet(u, n, 1.95, 12.0, [g[0], g[0] + 1] + ([g[0] + 2] if heat < 0.4 else [])); g[0] = clampi(g[0] + [-1, 1, 1, -1, 2, -2][randi() % 6], 3, n - 6)); _beat(1.1, SPELL, func(_i): _volley(6, 0.7, 13.0)); return SPELL
func _a_recommend() -> float:   # and something to watch in the meantime
	if Enemies.I.units.size() < 7:
		Net.cast_all("toastx", ["Because you watched: ELITE MONSTERS"]); var ks := EnemyDB.E.keys().filter(func(k): return k != "dummy" and EnemyDB.E[k].ai != "bomb")
		sched(0.5, func(): Enemies.I.spawn(ks[randi() % ks.size()], _gnd(arena + Vector3(randf_range(-20, 20), 0, randf_range(-20, 20))), Enemies.I.level_at(arena, true) - 0.5, randi() % 4))
	_beat(0.75, SPELL, func(i): _wheel(40, 8.5, i * 0.31, {"star": 4.0, "amp": 0.32})); return SPELL
func _a_trending() -> float:    # faster and faster, and then from the top again
	var way := _side(); _beat(0.15, SPELL, func(i): _wheel(8, 7.0 + (i % 7), way * i * 0.13, {"all": heat > 0.6})); _beat(1.1, SPELL, func(i): _wheel(24, 7.0, i * 0.3, {"look": 0, "c": 5})); return SPELL
func _a_echo() -> float:        # everybody around you says the same thing
	var a0 := randf() * TAU; var c: Vector3 = target.global_position; _beat(0.75, SPELL, func(i): for q in 4: var o := c + _dir(a0 + i * 0.35 + q * PI * 0.5) * 24.0; o.y = _mouth().y; _v({"f": "ring", "at": o, "u": _aim(target, o) * Vector3(1, 0, 1), "n": _many(13) + i % 2, "arc": 1.5, "s": 8.5, "r0": 0.4, "life": 6.0, "c": 6 if q % 2 else 5})); _beat(0.6, SPELL, func(i): _wheel(18, 8.0, i * 0.3)); return SPELL
func _a_likes() -> float:       # they come up out of the floor wherever somebody has been looking. That is everywhere
	_beat(0.3, SPELL, func(i): var c := _gnd(target.global_position); _let_go(range(_many(17)).map(func(k): var q := c + _dir(k * 2.4 + i) * (1.5 + 14.0 * sqrt(float(k) / _many(17))); return Vector3(q.x, c.y - 1.5 + 0.1 * (k % 5), q.z)), func(_x, k): return Vector3(0.12 * sin(k), 1.0, 0.12 * cos(k)), 4.0, {"wait": 0.0, "life": 3.2})); _beat(0.9, SPELL, func(i): _wheel(24, 8.0, i * 0.3)); return SPELL
func _a_gaze() -> float:        # it looks at where you were a moment ago. So be somewhere else, and keep it up
	var way := [target.global_position]; _beat(0.3, SPELL - 1.0, func(_i): _line(_gnd(position), _flat_to(way[0]), 60.0, 1.9, 0.95, 18.0, 4); way[0] = target.global_position); _beat(0.5, SPELL, func(i): _wheel(15, 8.0, i * 0.3)); return SPELL
func _flat_to(q: Vector3) -> Vector3: var d := q - position; d.y = 0.0; return d.normalized() if d.length() > 0.1 else Vector3.FORWARD
func _a_captcha() -> float:     # select all squares without a traffic light
	Net.cast_all("toastx", ["Select all squares that are safe"]); _beat(1.35, SPELL - 1.0, func(_i):
		var c: Vector3 = target.global_position; var l := range(9); l.shuffle(); var bad := l.slice(0, 5 + int(heat > 0.5)); if not 4 in bad: bad[0] = 4
		for k in bad: for q in 4: _tele(_gnd(c + Vector3((k % 3 - 1) * 8.0 + (q % 2) * 3.6 - 1.8, 0, (k / 3 - 1) * 8.0 + (q / 2) * 3.6 - 1.8)), 2.3, 1.1, 22.0, 4))
	_beat(0.5, SPELL, func(i): _wheel(21, 8.0, i * 0.24)); return SPELL
func _a_bubble() -> float:      # it only shows you what you know already. Dodge, but do not leave
	for w in 2: _then(3.0 * w, func():
		var c: Vector3 = target.global_position; var n := 34; var l := []; for h in 2: for k in n: l.append(Vector3(c.x, _gnd(c).y + 0.9 + h * 1.5, c.z) + _dir(k * TAU / n) * 9.5)
		_let_go(l, func(_x, _k): return Vector3.UP, 0.02, {"life": 2.5, "dmg": HURT * 1.6}); _beat(0.42, 1.6, func(i): _tele(_gnd(target.global_position if i % 2 == 0 else c + _way() * 5.0), 3.0, 0.9, 16.0, 4), 0.4)
		_then(2.5, func(): _let_go(l, func(x, _k): return (x - c) * Vector3(1, 0, 1), 9.0)))
	_beat(0.9, SPELL, func(i): _volley(4 + i % 2, 0.6, 11.0)); return SPELL
