class_name Combat
extends Node3D
## Executes shot trees. Every client simulates every cast; only the caster's client deals damage
## to monsters (sent to the host), and each client only checks hostile shots against its own player.

static var I: Combat

class Proj:
	var d: Dictionary          # module definition
	var m: Dictionary          # shot modifiers
	var c: Dictionary          # cast context
	var pos: Vector3; var vel: Vector3; var ppos: Vector3
	var age := 0.0; var life := 1.0
	var dmg := 0.0; var xr := 0.0; var xd := 0.0; var r := 0.25; var g := 0.0
	var bounce := 0; var pierce := 0; var el := 0; var fl := 0; var tr := 0
	var home := 0.0; var kb := 2.0; var shove := 0.0; var crit := 0.05; var chain := 0; var split := 0; var size := 1.0
	var trig := 0; var tt := 0.0; var sub = null
	var hit := {}; var wind := Vector3.ZERO; var dead := false; var tick := 0.0; var trail := 0.0; var tgt: Node3D; var retgt := 0.0
	var side: Vector3; var phase := 0.0; var back := false; var spin := 0.0; var col: Color; var org: Vector3; var dirv: Vector3; var depth := 0; var burst := 0; var held := false; var did := false; var bred := false; var blown := false
	var sets := 0; var weak := 1.0; var hop := 0; var billed := false; var own := 1.0      # how often its load went off, how hard what comes out of it hits, monsters it may still jump to, whether it took its credit, and how much of its damage is its own since
	var hand := false       # direct local hand attack
	var trail_count := 0
	var acts := false; var melee := false; var pose := 0      # looked up once, see ACTS and POSE
	var look := Vector3.ZERO; var start := Vector3.ZERO      # where it is drawn, next to where it is: copies would hide each other
	# see Gags: whether it is one of those, what its hits leave on a monster, how long it waits before it starts and where next to you, whether it lies somewhere, has been through a door, where it goes after a bounce, and when it drags again
	var gag := false; var aff := {}; var hold := 0.0; var rel := Vector3.INF; var stuck := false; var warped := false; var aim := Vector3.ZERO; var pull := 0.0
	var cling := 0.0; var pal: Node3D; var repal := 0.0      # how hard it turns toward friends, to whom, and when it looks again
	var reel := Vector3.INF      # where a hook brings whoever it hits. INF: to whoever threw it

class Zone:
	var kind: String; var pos: Vector3; var r: float; var ttl: float; var life: float; var dmg: float; var c: Dictionary; var node: MeshInstance3D; var tick := 0.0; var mirror := false; var steal := 0.0; var hard := false

var projs: Array[Proj] = []
var zones: Array[Zone] = []
var teles: Array = []              # delayed blasts: {t, dur, ...}
var rings: Array = []
var hits: Array = []               # outgoing damage, flushed once per tick
var vis := {}                      # visual name -> MultiMesh
var zone_meshes: Array[PlaneMesh] = []
var zone_sh: Shader; var ball_sh: Shader
var space: PhysicsDirectSpaceState3D
var rq := PhysicsRayQueryParameters3D.new()
const PLAYER_RAY := 1 | 8 | 4 | ZenAlpaca.LAYER
const PCAP := 420
const FOES := 230              # what patterns may fill of that, see Tricks. The rest is for you
var foes := 0                  # hostile shots in the air
var _full := false               # said once: the pool has run dry
const STAGE := 100
const AGAIN := 4               # as many copies of Legacy Code really run, each as strong as all it stands for
const ACTS := ["plasma", "hole", "well", "cloud", "nest", "sentry", "mine", "nado", "drone"]      # what does something of its own on the way
const POSE := {"disc": 1, "scythe": 1, "ball": 2, "tnt": 2, "bigball": 2, "bigorb": 2, "car": 2, "card": 3, "hole": 4, "nado": 5, "orb": 6, "drone": 6, "cloud": 6, "nest": 6, "mine": 6, "gnome": 7, "lotus": 8, "well": 9}
var prof := 0
var prof_n := 0

func _init() -> void: I = self

func _ready() -> void:
	add_child(Melee.new()); add_child(Sigs.new()); add_child(Feel.new()); add_child(Gags.new())
	for n in [12, 24, 48]: var pm := PlaneMesh.new(); pm.size = Vector2(2, 2); pm.subdivide_width = n; pm.subdivide_depth = n; zone_meshes.append(pm)
	zone_sh = load("res://shaders/zone.gdshader"); ball_sh = load("res://shaders/ball.gdshader")
	var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/proj.gdshader")
	var rim := ShaderMaterial.new(); rim.shader = load("res://shaders/proj_rim.gdshader"); mt.next_pass = rim
	for v in ["bolt", "orb", "bigorb", "shard", "disc", "rocket", "ball", "tnt", "bigball", "card", "sign", "bee", "cat", "wave", "hole", "nado", "car", "drone", "cloud", "well", "nest", "mine", "scythe", "lotus", "gnome"] + Props.ALL:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = v in ["drone", "tnt"] or v in Props.ALL; mm.use_custom_data = true
		mm.mesh = _shape(v) if not v in Props.ALL else Props.shape(v); mm.instance_count = PCAP if not v in Props.ALL else Props.MOST; mm.visible_instance_count = 0
		if mm.use_colors: for i in mm.instance_count: mm.set_instance_color(i, Color.WHITE)      # without this the painted parts glow as well
		var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = mt
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.custom_aabb = AABB(Vector3.ONE * -5000, Vector3.ONE * 10000)
		add_child(n); vis[v] = mm

func _shape(v: String) -> Mesh:
	var m := Mk.new(); var G := Color(1, 1, 1, 0)      # glow
	match v:
		"bolt": m.at(Vector3.ZERO, Vector3(-PI / 2, 0, 0)); m.cyl(Vector3(0, 0.25, 0), 0.13, 0.0, 0.5, G, 6); m.cyl(Vector3(0, -0.5, 0), 0.0, 0.13, 1.0, G, 6)
		"orb": m.ball(Vector3.ZERO, Vector3.ONE * 0.32, G, 8, 6)
		"bigorb": m.ball(Vector3.ZERO, Vector3.ONE * 0.75, G, 10, 7, 0.08)
		"shard": m.at(Vector3.ZERO, Vector3(-PI / 2, 0, 0)); m.cyl(Vector3(0, 0.4, 0), 0.17, 0.0, 0.8, G, 4); m.cyl(Vector3(0, -0.25, 0), 0.0, 0.17, 0.5, G, 4)
		"disc":
			m.cyl(Vector3.ZERO, 0.5, 0.5, 0.06, Color("c8d0de"), 12); m.cyl(Vector3.ZERO, 0.2, 0.2, 0.1, G, 8)
			for k in 8: m.at(Vector3.ZERO, Vector3(0, k * TAU / 8, 0)); m.tri(Vector3(0.45, 0.02, -0.16), Vector3(0.68, 0.02, 0.05), Vector3(0.45, 0.02, 0.1), G); m.tri(Vector3(0.45, -0.02, 0.1), Vector3(0.68, -0.02, 0.05), Vector3(0.45, -0.02, -0.16), G)
		"rocket":
			m.at(Vector3.ZERO, Vector3(-PI / 2, 0, 0)); m.cyl(Vector3.ZERO, 0.16, 0.16, 0.8, Color("e8ecf4"), 8); m.cyl(Vector3(0, 0.55, 0), 0.16, 0.0, 0.32, Color("e8463a"), 8); m.cyl(Vector3(0, -0.5, 0), 0.05, 0.13, 0.25, G, 6)
			for k in 4: m.at(Vector3.ZERO, Vector3(-PI / 2, 0, 0)); m.box(Vector3(cos(k * PI / 2) * 0.2, -0.32, sin(k * PI / 2) * 0.2), Vector3(0.16, 0.24, 0.16), Color("e8463a"), 0.4)
		"ball": m.ball(Vector3.ZERO, Vector3.ONE * 0.3, G, 7, 5)
		"tnt":
			for k in 3: var a := k * TAU / 3; m.at(Vector3(cos(a) * 0.17, 0, sin(a) * 0.17)); m.cyl(Vector3.ZERO, 0.17, 0.17, 0.72, Color("d8342e"), 8)
			m.at(); m.cyl(Vector3.ZERO, 0.37, 0.37, 0.14, Color("f2e2b8"), 10); m.cyl(Vector3(0, 0.46, 0), 0.035, 0.03, 0.24, Color("3a2a20"), 5); m.ball(Vector3(0, 0.62, 0), Vector3.ONE * 0.12, G, 6, 4)      # the fuse is lit
		"bigball": m.ball(Vector3.ZERO, Vector3.ONE * 0.7, Color("2f3478"), 10, 7); m.ball(Vector3(0.2, 0.55, 0.3), Vector3.ONE * 0.13, G, 5, 3); m.ball(Vector3(-0.1, 0.62, 0.22), Vector3.ONE * 0.13, G, 5, 3)
		"card": m.box(Vector3.ZERO, Vector3(0.42, 0.03, 0.62), G); m.box(Vector3(0, 0.02, 0.1), Vector3(0.28, 0.02, 0.06), Color("3a3f55"))
		"sign":
			m.at(Vector3(0, 0, 0.2), Vector3(-PI / 2, 0, 0)); m.cyl(Vector3(0, 0, 0), 0.06, 0.06, 2.4, Color("b8bfcc"), 6)
			m.at(Vector3(0, 0, -1.0), Vector3(0, 0, 0)); m.cyl(Vector3.ZERO, 0.55, 0.55, 0.07, Color("ffffff"), 8); m.cyl(Vector3.ZERO, 0.48, 0.48, 0.1, G, 8)
		"bee": m.ball(Vector3.ZERO, Vector3(0.15, 0.15, 0.22), G, 6, 4); m.box(Vector3(0, 0, 0.02), Vector3(0.32, 0.3, 0.07), Color("22201a")); m.box(Vector3(0.16, 0.2, 0), Vector3(0.26, 0.02, 0.14), Color("e8f4ff")); m.box(Vector3(-0.16, 0.2, 0), Vector3(0.26, 0.02, 0.14), Color("e8f4ff"))
		"cat":
			m.ball(Vector3(0, 0, 0.25), Vector3(0.3, 0.28, 0.5), G, 8, 5); m.ball(Vector3(0, 0.16, -0.38), Vector3.ONE * 0.27, G, 8, 5)
			for s in [-0.15, 0.15]: m.at(); m.cyl(Vector3(s, 0.48, -0.38), 0.1, 0.0, 0.24, G, 4); m.ball(Vector3(s * 0.8, 0.2, -0.62), Vector3.ONE * 0.055, Color("1a1030"), 5, 3)
			m.at(Vector3(0, 0.2, 0.75), Vector3(0.7, 0, 0)); m.cyl(Vector3(0, 0.25, 0), 0.07, 0.03, 0.7, G, 5)
		"wave":
			for k in 9:
				var a := (k - 4) * 0.24; var b := a + 0.24
				var w0 := 0.36 * cos(a * 1.25); var w1 := 0.36 * cos(b * 1.25)
				for s in [1, -1]:
					var p0 := Vector3(sin(a), 0, -cos(a) + 0.6); var p1 := Vector3(sin(b), 0, -cos(b) + 0.6)
					var q0 := p0 + Vector3(0, 0, maxf(w0, 0)); var q1 := p1 + Vector3(0, 0, maxf(w1, 0))
					if s > 0: m.quad(p0, p1, q1, q0, G)
					else: m.quad(q0, q1, p1, p0, G)
		"hole": m.ball(Vector3.ZERO, Vector3.ONE * 0.8, Color("05020c"), 12, 8); m.torus(Vector3.ZERO, 1.25, 0.1, G, 20, 4); m.torus(Vector3.ZERO, 1.6, 0.04, G, 20, 4)
		"nado":
			for k in 6: m.at(Vector3(sin(k * 1.7) * 0.2, k * 0.95 - 1.2, cos(k * 1.7) * 0.2)); m.torus(Vector3.ZERO, 0.5 + k * 0.36, 0.16 + k * 0.03, G if k % 2 else Color("b9d8d2"), 12, 4)
		"cloud":
			for q in [[0, 0, 0, 1.5], [1.4, -0.1, 0.3, 1.1], [-1.4, -0.15, -0.2, 1.15], [0.5, 0.1, -1.1, 1.0], [-0.4, 0.0, 1.1, 1.05], [0.3, 0.7, 0.1, 0.95]]: m.ball(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[3] * 0.62, q[3]), Color("7d8aa8"), 8, 5)
			for q in [[-0.7, 0.5], [0.8, -0.3], [0.1, -0.9]]: m.ball(Vector3(q[0], -0.75, q[1]), Vector3(0.28, 0.12, 0.28), G, 6, 3)
		"scythe":
			m.at(Vector3(0, 0, 0.3), Vector3(PI / 2, 0, 0)); m.cyl(Vector3.ZERO, 0.06, 0.05, 1.9, Color("3a2a3a"), 6); m.at()
			for k in 5: var a := k * 0.34; m.at(Vector3(sin(a) * 1.05, 0, -0.65 - cos(a) * 0.12 + a * 0.34), Vector3(0, -0.5 - a * 0.7, 0)); m.box(Vector3.ZERO, Vector3(0.46, 0.05, 0.34 - k * 0.055), G)
		"gnome":
			m.cyl(Vector3(0, 0.3, 0), 0.34, 0.24, 0.6, Color("3a6bd5"), 9); m.ball(Vector3(0, 0.74, 0), Vector3(0.26, 0.24, 0.25), Color("e8c0a0"), 8, 6); m.at(Vector3(0, 0.6, -0.2), Vector3(PI, 0, 0)); m.cyl(Vector3.ZERO, 0.23, 0.02, 0.5, Color.WHITE, 7); m.at(); m.cyl(Vector3(0, 1.2, 0), 0.31, 0.0, 0.8, Color("d8342e"), 9); m.ball(Vector3(0, 1.62, 0), Vector3.ONE * 0.12, G, 6, 4)
		"lotus":
			for q in 2: for k in 8: m.at(Vector3.ZERO, Vector3(0, k * TAU / 8 + q * 0.39, 0)); m.xf = m.xf * Transform3D(Basis(Vector3.RIGHT, 0.5 + q * 0.5), Vector3.ZERO); m.ball(Vector3(0, 0.12, -0.5), Vector3(0.2, 0.05, 0.42), Color("ff9ec4").lightened(q * 0.35), 6, 4)
			m.at(); m.ball(Vector3(0, 0.12, 0), Vector3.ONE * 0.24, G, 8, 6)
		"well":
			for k in 3: m.at(Vector3.ZERO, Vector3(k * 1.05, k * 0.7, 0)); m.torus(Vector3.ZERO, 0.75 + k * 0.28, 0.06, G, 18, 4)
			m.at(); m.ball(Vector3.ZERO, Vector3.ONE * 0.34, G, 8, 5)
		"nest":
			for k in 5: var w := [0.3, 0.46, 0.52, 0.46, 0.3][k] as float; m.cyl(Vector3(0, 0.1 + k * 0.2, 0), w, w * 0.92, 0.19, Color("e0a83a") if k % 2 else Color("f2c04e"), 10)
			m.ball(Vector3(0, 0.38, -0.46), Vector3(0.14, 0.14, 0.08), Color("3a2410"), 7, 4)
		"mine":
			m.cyl(Vector3(0, 0.0, 0), 0.5, 0.42, 0.2, Color("3a4152"), 12); m.cyl(Vector3(0, 0.13, 0), 0.26, 0.2, 0.1, G, 10)
			for k in 4: m.at(Vector3.ZERO, Vector3(0, k * PI / 2, 0)); m.box(Vector3(0.44, 0.08, 0), Vector3(0.14, 0.12, 0.14), Color("ffc93d"))
		"car": return PropLib.car(Color("ff4d4d"))
		"drone":
			m.box(Vector3.ZERO, Vector3(0.6, 0.2, 0.6), Color("e8ecf4"), 0.7); m.ball(Vector3(0, -0.12, -0.2), Vector3.ONE * 0.16, G, 6, 4)
			for q in [[1, 1], [-1, 1], [1, -1], [-1, -1]]: m.cyl(Vector3(q[0] * 0.45, 0.12, q[1] * 0.45), 0.24, 0.24, 0.03, Color("56607c"), 8); m.cyl(Vector3(q[0] * 0.45, 0.15, q[1] * 0.45), 0.07, 0.07, 0.05, G, 6)      # painted: forty glowing rotors are a lamp in your face
	return m.mesh()

func clear() -> void:
	if is_instance_valid(Game.player): Game.player.blade = BladeSkills.new()
	if Barrage.I: Barrage.I.wipe()
	projs.clear(); hits.clear(); _late.clear(); Feel.I.clear(); Gags.I.clear()
	for z in zones: z.node.queue_free()
	for t in teles: t.node.queue_free()
	for g in rings: g.n.queue_free()
	zones.clear(); teles.clear(); rings.clear()

static func seen(c: Dictionary) -> float: return Game.settings.pals if c.get("team", 1) == 0 and not c.auth and c.get("src") != null else 1.0      # how much of a shot and of all it sets off is drawn: a friend's can be faded in the settings
static func built(p: Proj) -> bool: return p.c.team == 0 and not p.dead and (p.d.type == Mods.T.STATIC or p.d.kind == "drone")
func sweep(at: Vector3, r: float) -> int:
	## Clears away what players have put up around here.
	var n := 0
	for p in projs: if built(p) and p.pos.distance_to(at) < r: p.dead = true; p.trig = 0; n += 1; Fx.shell(p.pos, 1.2, p.col, 0.25); Fx.p(p.pos, Vector3.UP * 2.0, p.col, 0.4, 0.6, 0.1)
	return n

func _add(p: Proj) -> void:
	## A full pool recycles a shot that has nearly run its course. Yours go first: a wild build must never delete what the enemies fired.
	if projs.size() >= PCAP:
		if not _full: _full = true; push_warning("All %d shots are in the air, the oldest of yours make room" % PCAP)
		var at := randi() % PCAP; var best := -1; var age := -1.0; var seen := 0
		for k in PCAP:
			var q := projs[(at + k) % PCAP]
			if q.c.team == 1: continue
			seen += 1
			if q.age / q.life > age: age = q.age / q.life; best = (at + k) % PCAP
			if seen > 20: break
		if best < 0:
			if p.c.team == 0: return
			best = 0
		projs[best] = p; return
	projs.append(p)

# ------------------------------------------------------------------ casting
func cast(ctx: Dictionary, tree: Array, origin: Vector3, dir: Vector3) -> void:
	if tree.is_empty(): return
	var mine := not _stepping; var dim := Fx.dim; Fx.dim = seen(ctx); if mine: _hold()      # a hand can cast between two steps, and what hits at once needs the same shortcuts
	dir = dir.normalized(); Sigs.I.note(ctx, tree, origin, dir); ctx["tree"] = tree
	if ctx.team == 0: Gags.I.pledge(ctx); for e in tree[1]: var el := int(Mods.at(e[0]).e) | int(Power.mods_of(tree, e).get("el", 0)); if el & 7: Gags.I.taste(ctx, el)
	shoot(ctx, tree, origin, dir, 0); Fx.dim = dim
	if mine: _stepping = false

func shoot(c: Dictionary, shot: Array, origin: Vector3, dir: Vector3, depth: int, look := Vector3.ZERO) -> void:
	if depth >= STAGE * Power.MAX_DEPTH: return      # a cast tree is never this deep, see Power._play. depth: how often it was set off by another shot, in hundreds, and which generation of splinters it is
	var rng: RandomNumberGenerator = c.rng; var had := _reel; _reel = origin if depth >= STAGE or c.has("ghost") else Vector3.INF      # a decoy is not you either
	var form: Array = shot[2]
	if shot[1].size() > AGAIN: shot = Sigs.few(shot)
	var bolt: int = [1, 2, 4, 8][rng.randi() % 4] if shot[1].any(func(e): return int(Power.mods_of(shot, e).get("fl", 0)) & Mods.F_CHAOS) else 0; var main := _here(shot[0], bolt, origin); var last: Dictionary = shot[0]; var m := main
	var lossy: bool = depth == 0 and Weather.I.at(origin).has("lossy")
	var up := Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT
	var n := 0; var same := {}; var put := {}      # how many of a kind leave together, and how many in the very same direction
	var full := {}; if c.team == 0: for e in shot[1]: if Mods.at(e[0]).kind == "sentry" and e[3] != null: full[e[0]] = full.get(e[0], 0) + 1
	if c.team == 0 and shot[1].size() > 1:
		for k in shot[1].size(): var e: Array = shot[1][k]; var way := [e[0], k % maxi(form.size(), 1)]; same[e[0]] = same.get(e[0], 0) + (roundi(e[5]) if e.size() > 5 else 1); put[way] = put.get(way, 0) + 1
		_count_out(c, same, origin + look, dir, full)
	var gone := {}; var door := []; var near := false      # where a House Call starts, looked up once for the whole shot
	for e in shot[1]:
		var own := Power.mods_of(shot, e); if not is_same(own, last): last = own; m = _here(own, bolt, origin)
		var d := Mods.at(e[0]); var way := [e[0], n % maxi(form.size(), 1)]; var k: int = gone.get(way, 0); gone[way] = k + 1; var of: int = put.get(way, 1) if d.n == 1 else 1
		var dr := dir
		if not form.is_empty(): dr = dr.rotated(up, deg_to_rad(form[n % form.size()]))
		var sp := deg_to_rad(Mods.spread(d, m, c.spread))
		if sp > 0.0:
			var ax := dr.cross(up).normalized()
			dr = dr.rotated(ax, rng.randf_range(-sp, sp) * 0.5).rotated(up, rng.randf_range(-sp, sp) * 0.5).normalized()
		n += 1; var mw := Mods.with_own(m, d)
		if e.size() > 5:      # a copy, or one that stands for several
			mw = mw.duplicate()
			if d.kind == "again": mw["times"] = e[4] * e[5]
			else: mw["dmul"] = mw.get("dmul", 1.0) * e[4] * e[5]
		if int(mw.get("fl", 0)) & Mods.F_DOOR and c.team == 0 and int(Mods.deaf(d)[1]) & Mods.F_DOOR == 0:
			if not near: near = true; door = _doorstep(origin, dir, depth, int(mw.fl) & Mods.F_PHASE != 0)
			if not door.is_empty(): _spawn(c, mw, d, e, door[0] + door[1] * (0.9 if d.type == Mods.T.STATIC else 0.0), dr.rotated(dir.cross(door[1]).normalized(), dir.angle_to(door[1])) if dir.cross(door[1]).length() > 0.01 else dr, depth, Vector3.ZERO, k, of); continue
		if lossy:      # everybody rolls the same dice, so it goes missing on every screen
			var luck := rng.randf()
			if luck < 0.18: Fx.shell(origin + dr * 1.5, 0.6, Color("ff3d9a"), 0.25); Fx.number(origin + dr * 2.0, 0, Color("3dd8f5"), false, "404"); continue
			if luck > 0.72:
				var copy := c
				if c.has("blade"): copy = c.duplicate(); copy.erase("blade")
				_spawn(copy, mw, d, e, origin + dr * 0.4 + up * 0.35, dr, depth)
		_nth = n - 1; var from := origin; var flies: bool = not Melee.swings(d) and (mw.has("abreast") or mw.has("halo") or mw.has("mini")) and not "mini" in Mods.deaf(d)[0]
		if flies: var put2: Array = Gags.I.place(mw, n - 1, shot[1].size(), origin, dr, up); if not put2.is_empty(): from = put2[0]; dr = put2[1]
		_spawn(c, mw, d, e, from, dr, depth, look, k, of)
		if flies and mw.has("mini"): var m3 := mw.duplicate(); m3["dmul"] = mw.get("dmul", 1.0) * mw.mini; m3["size"] = mw.get("size", 1.0) * 0.5; m3.erase("mini"); m3.erase("credit"); _spawn(c, m3, d, [e[0], 0, 0.0, null], from + dr.cross(up).normalized() * 0.45, dr, depth)
	_reel = had

var _reel := Vector3.INF         # where what is being cast right now comes from, unless that is somebody's hand
var _nth := 0                   # which one of its cast is being made, for those that leave one after the other
const DOOR_R := 40.0
func _doorstep(from: Vector3, dir: Vector3, depth: int, through: bool) -> Array:
	## House Call: right in front of the monster nearest to the aim, or, out of a trigger, nearest to where that went off: [place, direction].
	_look_up(); var l := []
	for i in _who.size():
		var o: Vector3 = _mid[i] - from; var far := o.length() - _wide[i]
		if not _who[i].dead and far < DOOR_R: l.append([dir.angle_to(o) if depth < STAGE else far, i])
	l.sort_custom(func(a, b): return a[0] < b[0])
	for q in l.slice(0, 6):
		var o: Vector3 = _mid[q[1]] - from; if o.length() < 0.1: continue
		if through or _ray(from, _mid[q[1]], 1).is_empty(): var u := o.normalized(); var at: Vector3 = _mid[q[1]] - u * minf(_wide[q[1]] + 1.2, o.length()); Fx.shell(at, 0.7, Color("ffd98a"), 0.2); return [at, u]
	return []

func _here(m: Dictionary, bolt: int, at: Vector3) -> Dictionary:
	## Modifiers with what is only known when the shot leaves: this cast's random element, the weather, and whether a gnome throws it.
	var fl := int(m.get("fl", 0))
	if fl & Mods.F_CHAOS: m = m.duplicate(); m["el"] = m.get("el", 0) | bolt
	if fl & Mods.F_WX:      # Weather Report
		var wk := Weather.I.at(at); if wk.has("as"): m = m.duplicate(); m["el"] = m.get("el", 0) | int(wk.as)
	if _bred: m = m.duplicate(); m["dmul"] = m.get("dmul", 1.0) * Power.THROWN      # out of the hand of a gnome
	if _weak != 1.0: m = m.duplicate(); m["dmul"] = m.get("dmul", 1.0) * _weak
	return m

var _called := {}                # module -> [when, how many], so that quick powers do not fill the screen with it
func _count_out(c: Dictionary, same: Dictionary, at: Vector3, dir: Vector3, full := {}) -> void:
	## "x3" at the muzzle when several of a kind leave at once.
	if not c.auth or not c.src is Player: return
	var row := 0
	for id in same:
		var d := Mods.at(id); var k: int = same[id] / int(d.n); var was: Array = _called.get(id, [-9.0, 0])
		if k < 2 or row > 2 or (was[1] == k and Fx.I.now - was[0] < 0.6): continue
		_called[id] = [Fx.I.now, k]; Fx.number(at + dir * 1.5 + Vector3.UP * (0.5 + row * 0.6), 0.0, (d.c as Color).lightened(0.25), true, "×%d" % k); row += 1
		if d.kind == "sentry" and full.get(id, 0) < k: Fx.word(at + dir * 1.5 + Vector3.UP * (0.5 + row * 0.6), Loc.f("{0} loaded, {1} empty", [full.get(id, 0), k - full.get(id, 0)]), Color.WHITE); row += 1

func _beside(p: Proj, k: int, of: int) -> Vector3:
	## A place of its own for each of several shots on the same path. Only for the eye: what it hits is decided at p.pos.
	var a := k * TAU / of if of < 7 else k * 2.4; var far := 1.0 if of < 7 else 0.5 * sqrt(k + 1.0)
	if p.d.type == Mods.T.STATIC: return (p.side * cos(a) + p.side.cross(Vector3.UP) * sin(a)) * minf(1.05 * p.size * far, 3.0)
	return (p.side * cos(a) + p.side.cross(p.dirv) * sin(a)) * minf(clampf(0.2 + p.r * 0.7, 0.28, 0.8) * far, 1.6)

static func seen_at(p: Proj) -> Vector3: return p.pos + p.look * minf(p.age * 8.0, 1.0) + p.start * exp(-6.0 * p.age)

# Your drones circle right where you look. So they are small, smaller still when there are many, and drawn around the crosshair instead of on it.
# Only for the eye: they strike from p.pos.
const DRONES := 8.0            # as many are drawn at full size, and more take up no more of the picture together
const CLEAR := 0.3             # how wide the free view is, per metre from the camera
var _drones := 0               # your side's, in the last picture
func _crowd() -> float: return minf(sqrt(DRONES / maxf(_drones, 1.0)), 1.0)
func drone_at(p: Proj) -> Vector3:
	var at := seen_at(p); var cam := get_viewport().get_camera_3d()
	if cam == null or p.c.team == 1: return at
	var o := cam.global_position; var f := -cam.global_basis.z; var z := (at - o).dot(f)
	if z <= 0.0: return at
	var off := at - o - f * z; var d := off.length(); if d < 0.01: off = cam.global_basis.y; d = 1.0
	return o + f * z + off / d * sqrt(d * d + z * z * CLEAR * CLEAR)
func _drone_size(p: Proj, at: Vector3) -> float:
	var cam := get_viewport().get_camera_3d(); var near := clampf((at - cam.global_position).dot(-cam.global_basis.z) / 3.5, 0.0, 1.0) if cam else 1.0      # with a wall behind you the camera is among them
	return 0.6 * sqrt(p.size) * _crowd() * near * clampf(p.age * 14.0, 0.25, 1.0)

static func _plus(c: Dictionary, m: Dictionary) -> float:
	## Added damage. With Pay to Win it depends on what the one who shoots has in the purse: for anybody else's shots that is not ours to know, and they count the hits.
	return m.get("dmg", 0.0) + (Mods.pays(m, Mods.PURSE / 2 if c.team == 1 else Game.purse() if c.auth else 0) if m.has("pay") else 0.0) + (Gags.plus(c, m) if m.has("n_on") else 0.0)

func _spawn(c: Dictionary, m: Dictionary, d: Dictionary, e: Array, origin: Vector3, dir: Vector3, depth: int, start := Vector3.ZERO, k := 0, of := 1) -> void:
	var p := Proj.new(); p.start = start
	p.hand = c.has("blade") and depth == 0 and c.auth and c.team == 0 and not c.has("ghost") and not _bred and Melee.swings(d) and Mods.hand_part(e)
	p.d = d; p.m = m; p.c = c; p.pos = origin; p.ppos = origin; p.org = origin; p.dirv = dir; p.depth = depth; p.bred = _bred; p.weak = _weak; p.reel = _reel
	var dm: float = m.get("dmul", 1.0) * c.dm; var plus: float = _plus(c, m) * d.share
	p.dmg = maxf(d.d + plus, 1.0) * dm if d.d > 0.0 else 0.0
	p.size = m.get("size", 1.0)
	p.el = d.e | int(m.get("el", 0)); p.fl = int(m.get("fl", 0)) | int(d.get("fl", 0)); p.tr = int(m.get("tr", 0)) | int(d.get("tr", 0))
	p.xr = d.x + (m.get("expl", 0.0) if d.x <= 0.0 else m.get("expl", 0.0) * 0.5)
	p.xd = maxf(d.xd + m.get("xdmg", 0.0) * d.share + (plus if d.d <= 0.0 else 0.0), 0.0) * dm
	p.xr *= p.size * c.get("xr", 1.0)
	if d.get("melee", false) and c.auth and c.team == 0: var up: float = Melee.power(p); p.dmg *= up; p.xd *= up
	p.r = d.r * p.size
	p.life = maxf(d.l * m.get("lmul", 1.0), 0.02) * (1.0 + (m.get("reach", 0.0) if d.get("melee", false) else 0.0))
	p.g = d.g + m.get("grav", 0.0)
	p.vel = dir * d.s * m.get("smul", 1.0) * c.sp
	if d.has("stag"): _stag += 1; p.vel *= 1.0 + d.stag * (_stag % int(d.n))
	p.bounce = d.b + int(m.get("bounce", 0)); p.pierce = d.p + int(m.get("pierce", 0))
	p.cling = m.get("cling", 0.0) if c.team == 0 else 0.0
	p.home = d.home + m.get("home", 0.0); p.kb = (0.0 if d.get("melee", false) and c.team == 0 and not d.get("flings", false) else d.k) + m.get("kb", 0.0)      # whoever fights up close wants them to stay there
	p.shove = p.kb if Mods.shoves(d) else m.get("kb", 0.0)      # and so do their friends: kb is for blasts, shove for who is hit by the shot itself
	p.crit = d.cr + m.get("crit", 0.0) + c.crit; p.chain = d.chain + int(m.get("chain", 0)); p.split = int(m.get("split", 0))
	p.trig = e[1]; p.tt = e[2]; p.sub = e[3]; p.hop = d.get("hop", 0) + int(m.get("hop", 0)) if d.type == Mods.T.PROJ else 0
	if p.trig == Mods.TRIG_DRIP: p.tt = 0.1
	var add: Dictionary = c.get("add", {}); if not add.is_empty(): p.bounce += add.get("bounce", 0); p.home = maxf(p.home, add.get("home", 0.0))
	p.phase = c.rng.randf() * TAU
	p.side = dir.cross(Vector3.UP).normalized() if absf(dir.y) < 0.98 else Vector3.RIGHT
	p.acts = d.kind in ACTS; p.melee = d.kind in Melee.KINDS; p.pose = POSE.get(d.v, Props.POSE.get(d.v, 0)); if p.pose == 7: p.spin = atan2(-dir.x, -dir.z)
	p.col = d.c; if of > 1: p.look = _beside(p, k, of)
	var me: int = int(m.get("el", 0))
	if me != 0:
		for b in [1, 2, 4, 8, 16]: if me & b: p.col = Mods.ELEM_COLOR[b]
	if c.team == 1: p.col = p.col.lerp(Color("ff2038"), 0.35)
	p.gag = d.kind in Gags.KINDS
	if d.has("gag") or m.has("n_on") or m.has("late") or m.has("waltz"):
		Gags.I.dress(p, _nth); if p.hold > 0.0 and depth < STAGE and is_instance_valid(c.get("src")) and not m.has("wait"): p.rel = origin - c.src.center()
	var wx := Weather.I.at(origin)
	p.g *= Daily.grav(wx.get("grav", 1.0))
	if wx.has("wind") and d.type != Mods.T.STATIC and d.kind != "meteor": p.wind = Weather.I.wind(origin) * 11.0
	match d.kind:
		"wxask":
			if c.auth and c.team == 0 and not c.has("ghost"):
				var b := World.I.biome(origin.x, origin.z, origin.y); if Weather.I.kind[b] == "storm": Fx.word(origin + Vector3.UP * 2.0, Loc.t("Already storming. It goes on for longer") if Weather.I.left[b] < Weather.CALLED else Loc.t("Already storming"), d.c)
				Net.to_host("wxask", [b, "storm"])
			var at := _under(origin); Fx.beam(at, at + Vector3.UP * 90.0, d.c, 1.4, 0.7); Fx.shell(at, 5.0, d.c, 0.6, true); Sfx.at("thunder", at, -6.0, 0.7); _trigger(p, origin, dir)      # it strikes the ground, wherever you are
		"zap", "laser", "orbital", "meteor", "boom", "heal", "shield", "slow", "blink", "lift", "zone", "popcorn": _instant(p, dir, depth)
		"swing", "whirl", "lunge", "slam": Melee.begin(p, dir, depth)
		"again": Sigs.I.again(p, dir, depth); _trigger(p, origin, dir)
		"decoy": Sigs.I.copy(p, dir); _trigger(p, origin, dir)
		_ when p.gag: Gags.I.begin(p, dir, k)
		_:
			if d.type == Mods.T.STATIC: _settle(p)
			_add(p)

func _settle(p: Proj) -> void:
	## A static that lasts: find its place, and let nothing move it.
	p.vel = Vector3.ZERO; p.g = 0.0; p.home = 0.0; p.fl &= ~(Mods.F_BOOMER | Mods.F_ACCEL | Mods.F_DECEL | Mods.F_SPIRAL | Mods.F_SINE | Mods.F_AUTOAIM)
	match p.d.kind:
		"cloud": var h := _ray(p.pos, p.pos + Vector3.UP * 5.5, 1); p.pos = h.position - Vector3.UP * 0.8 if h else p.pos + Vector3.UP * 5.0
		"nest", "mine", "sentry": if p.d.has("ahead") and p.depth < STAGE: p.pos += Vector3(p.dirv.x, 0.0, p.dirv.z).normalized() * p.d.ahead
	match p.d.kind:
		"nest", "mine", "sentry": p.pos = _floor(p.pos) + Vector3.UP * (0.02 if p.d.kind != "mine" else 0.12)
	if p.d.kind == "sentry": p.trig = 0; p.tick = 0.35; p.burst = Power.THROWS - 1 if _bred else 0; p.life = minf(p.life, 1.6) if _bred else p.life      # a gnome out of a gnome throws once, or they would multiply without end
	p.ppos = p.pos; p.org = p.pos; Fx.shell(p.pos + p.look, 1.4 * p.size, p.col, 0.25)

var _stag := 0
func _instant(p: Proj, dir: Vector3, depth: int) -> void:
	var c := p.c
	match p.d.kind:
		"boom":
			_finish(p, Vector3.UP, null)
			if p.d.has("zone"): add_zone(p.d.zone, _floor(p.pos), p.r, 5.0, p.dmg, 0, c, p.m.get("steal", 0.0))
			if p.d.has("arc"):
				var seen := {}; var from := p.pos; var first := nearest(from, p.xr, 0, {}); if first: seen[first.eid] = true      # on to others
				for k in (p.d.arc if c.team == 0 else 0):
					var t := nearest(from, 14.0, 0, seen)
					if t == null: break
					seen[t.eid] = true; Fx.bolt(from, t.center(), p.col, 0.3); from = t.center(); _damage(p, t, p.xd * 0.7, Vector3.ZERO, from)
		"zone": add_zone(p.d.zone, _floor(p.pos), p.r, p.life, p.dmg, 0, c, p.m.get("steal", 0.0)); _trigger(p, p.pos, dir)
		"popcorn":
			for k in 10:
				var a: float = c.rng.randf() * TAU; var o: float = p.r * sqrt(c.rng.randf())
				if teles.size() < 240: telegraph(_floor(p.pos + Vector3(cos(a) * o, 1.0, sin(a) * o)), p.xr, 0.1 + k * 0.11 if c.team == 0 else 0.6 + k * 0.11, p.xd, p.el, c, "react", null, p)
			_trigger(p, p.pos, dir)
		"lift":
			var pl: Player = Game.player; var v := pl.velocity if pl else Vector3.ZERO; burst(p, p.pos, p.xr, p.xd, p.kb, Mods.get_mod("lift").c); if p.fl & Mods.F_REACT: _echoes(p, p.pos)
			if pl and c.team == 0: pl.velocity = v      # not by the blast on top of it, or a few of them would be a way to fly. Friends beside you go up as well
			if c.team == 0 and depth == 0 and pl and not c.has("ghost") and (c.auth or not pl.down and pl.center().distance_to(p.pos) < p.xr * Weather.I.at(p.pos).get("blast", 1.0)): pl.updraft()
			_trigger(p, p.pos, dir)
		"heal": add_zone("heal", _floor(p.pos), p.r, p.life, p.dmg, 0, c); _trigger(p, p.pos, dir)
		"shield":
			var mir: bool = p.d.get("mirror", false); add_zone("shield", p.pos, p.r * (2.3 if c.team == 1 else 1.0), p.life, 0, 0, c); _trigger(p, p.pos, dir)
			if mir: _mirrors = true; zones[-1].mirror = true; zones[-1].node.material_override.albedo_color = Color(1.0, 0.85, 0.35, 0.22)
		"slow":
			add_zone("slow", _floor(p.pos), p.r, p.life, 0, 0, c); if p.d.has("hard"): zones[-1].hard = true; zones[-1].node.material_override.set_shader_parameter("col", p.col); Fx.shell(p.pos, p.r, p.col, 0.5); Sfx.at("magic", p.pos, 2.0, 0.4)
			_trigger(p, p.pos, dir)
		"blink":
			var h := _ray(p.pos, p.pos + dir * p.life, 1 | 8)
			var to: Vector3 = h.position - dir * 0.8 if h else p.pos + dir * p.life
			Fx.beam(p.pos, to, p.col, 0.8, 0.3); Fx.shell(to, 2.0, p.col, 0.3)
			if c.auth and c.team == 0 and Game.player and not c.has("ghost"): Game.player.teleport(to)
			_trigger(p, to, dir)
		"orbital", "meteor":
			var h := _ray(p.pos, p.pos + dir * 90.0, PLAYER_RAY if c.team == 0 else (1 | 8))
			var at: Vector3 = h.position if h else _floor(p.pos + dir * 60.0)
			if p.d.kind == "orbital":
				telegraph(at, p.xr, 1.0, p.dmg + p.m.get("xdmg", 0.0) * p.m.get("dmul", 1.0) * c.dm, p.el, c, "beam", p)
			else:
				var from := at + Vector3(c.rng.randf_range(-14, 14), minf(48.0, World.I.roof(at.x, at.z, at.y) - at.y - 2.0), c.rng.randf_range(-14, 14))
				p.pos = from; p.ppos = from; p.vel = (at - from).normalized() * 62.0 * c.sp; p.life = 4.0
				p.fl |= Mods.F_DROP
				_add(p)
				_tele_visual(at, p.xr, (at - from).length() / p.vel.length(), p.col)
		"zap", "laser":
			_hitscan(p, dir)

func _hitscan(p: Proj, dir: Vector3) -> void:
	var c := p.c
	var from := p.pos
	var left: float = p.life
	var last := from; var lastn := -dir
	var bounces := p.bounce
	var pierce := p.pierce
	var excl: Array[RID] = []; var had := hits.size()
	var ended := false
	for _i in 24:
		var h := _within(from, dir, excl) if c.team == 0 else {}; var inside := not h.is_empty()      # what a trigger sets off starts where it hit, and that is in the monster
		if not inside: h = _ray(from, from + dir * left, PLAYER_RAY if c.team == 0 else (1 | 8), excl)
		var to: Vector3 = h.position if h else from + dir * left
		var wall: Zone = null; if c.team == 1:      # a bubble stops these too
			for z in zones: if z.kind == "shield" and z.c.team == 0: var q := _enters(from, to, z); if q.is_finite() and from.distance_to(q) <= from.distance_to(to): wall = z; to = q; h = {}
		if c.team == 1 and Game.player and not ended:
			var pc: Vector3 = Game.player.center()
			var cp := Geometry3D.get_closest_point_to_segment(pc, from, to)
			if cp.distance_to(pc) < 0.85: Game.player.hurt(p.dmg, p.el, dir * p.kb, c.src, false, "", c.by)
		if wall:
			last = to; _beam(p, from, to); _stopped(to, wall)
			if wall.mirror and is_instance_valid(c.src): Fx.beam(to, c.src.center(), Color("ffe27a"), 0.34, 0.16); if c.src is Enemy: raw_damage(c.src, minf(p.dmg / maxf(c.dm, 0.1) * 1.6, 160.0 / c.get("copy", 1)), p.el, (c.src.center() - to).normalized() * p.shove, c.src.center(), world(wall.c))      # like _bounce_back()
			return
		if h.is_empty():
			last = to; _beam(p, from, to); ended = true; break
		left -= from.distance_to(to); last = to; lastn = h.normal
		if h.collider is ZenAlpaca:
			_alpaca_hit(p, h, dir, pierce > 0, bounces > 0 and left > 1.0)
			if pierce > 0:
				pierce -= 1; excl.append(h.rid)
				_beam(p, from, to + dir * (0.8 if inside else 0.0)); from = to
				continue
		if h.collider.has_meta("enemy"):
			var en: Node3D = h.collider.get_meta("enemy")
			_strike(p, en, dir, to); en.reflects(null, to)
			excl.append(h.rid)
			if pierce > 0:
				pierce -= 1; _blow(p, to); if p.trig == Mods.TRIG_HIT: _trigger(p, to, dir, false)
				_beam(p, from, to + dir * (0.8 if inside else 0.0)); from = to
				continue
			_beam(p, from, to + dir * (0.8 if inside else 0.0)); break
		if c.auth and h.collider.has_meta("props"): World.I.hit_prop(h.collider, h.shape, p.dmg)
		_beam(p, from, to)
		if bounces > 0 and left > 1.0:
			bounces -= 1; _bounced(p); dir = dir.bounce(h.normal); from = to + dir * 0.05
			continue
		break
	Fx.sparks(last, p.col, 7, 9.0, 0.3)
	if p.xr > 0.0 and not p.blown: burst(p, last, p.xr, p.xd, p.kb, p.col); if p.fl & Mods.F_REACT: _echoes(p, last)
	element_at(last, 1.0, p.el, p)
	if Game.practice and c.team == 0: Game.lab_end(p.did or hits.size() > had, p.org, last if ended else Vector3.INF)
	p.vel = dir
	if p.trig != 0 and not (ended and p.sets > 0): _trigger(p, last + lastn * 0.25, dir.bounce(lastn) if lastn != -dir else dir)

func _beam(p: Proj, a: Vector3, b: Vector3) -> void:
	a += p.look + p.start; b += p.look * 0.5
	if p.d.kind == "zap": Fx.bolt(a, b, p.col, 0.3 * p.size)
	else: Fx.beam(a, b, p.col, 0.34 * p.size, 0.14)

func _ray(a: Vector3, b: Vector3, mask: int, excl: Array[RID] = []) -> Dictionary:
	if space == null: space = get_world_3d().direct_space_state
	rq.from = a; rq.to = b; rq.collision_mask = mask; rq.exclude = excl
	return space.intersect_ray(rq)

func _within(at: Vector3, dir: Vector3, excl: Array[RID], mask := 4 | ZenAlpaca.LAYER) -> Dictionary:
	## A ray that starts inside a body hits it right here.
	rq.hit_from_inside = true; var h := _ray(at, at + dir * 0.05, mask, excl); rq.hit_from_inside = false
	if h.is_empty() or h.normal != Vector3.ZERO or not (h.collider.has_meta("enemy") or h.collider is ZenAlpaca): return {}
	h.position = at; h.normal = -dir; return h

func _alpaca_hit(p: Proj, h: Dictionary, dir: Vector3, piercing: bool, bouncing: bool) -> void:
	## A blast supplies its own impulse, either here or when the shot stops.
	if p.xr > 0.0 and not p.blown and (piercing or not bouncing):
		if piercing: _blow(p, h.position)
		return
	if p.c.team == 0 and p.c.auth:
		(h.collider as ZenAlpaca).strike(dir, _grown(p, p.dmg), p.kb)

func _floor(p: Vector3) -> Vector3:
	var h := _ray(p + Vector3.UP * 0.5, p + Vector3.DOWN * 40, 1)
	return h.position if h else Vector3(p.x, World.I.height(p.x, p.z, p.y), p.z)

func _under(p: Vector3) -> Vector3:
	## The ground or the water below, however high up.
	var h := _ray(p + Vector3.UP * 0.5, p + Vector3.DOWN * 400.0, 1); var y: float = h.position.y if h else World.I.height(p.x, p.z, p.y)
	if Geo.where(p) < 2 and Geo.pit(p.x, p.z) > Geo.PIT: y = maxf(y, 0.0)
	return Vector3(p.x, y, p.z)

# ------------------------------------------------------------------ simulation
func _physics_process(dt: float) -> void:
	if World.I == null or World.I.env == null: return
	space = get_world_3d().direct_space_state; Power.room = clampi((PCAP - projs.size()) / 5, 12, Power.DRAWN)
	var _t0 := Time.get_ticks_usec()
	_hold(); _slows = false; _shields = false; _mirrors = false
	for z in zones: _slows = _slows or z.kind == "slow"; _shields = _shields or z.kind == "shield"; _mirrors = _mirrors or z.mirror
	_linked = 0; if not _late.is_empty(): _catch_up()
	if is_instance_valid(Game.player): Game.player.blade.advance(Game.player, dt)
	var i := 0; var theirs := 0
	while i < projs.size():
		var p := projs[i]
		if not p.dead: Fx.dim = seen(p.c); _step(p, dt)
		if p.dead:
			projs[i] = projs[-1]; projs.pop_back()
		else: i += 1; theirs += p.c.team
	foes = theirs
	_step_zones(dt); _step_teles(dt); Fx.dim = 1.0; _step_rings(dt)
	if not hits.is_empty():
		Net.to_host("ehit", [hits]); hits = []
	_stepping = false; _undrawn += 1
	prof += Time.get_ticks_usec() - _t0; prof_n += 1

func _process(_dt: float) -> void:
	## Once a picture, however many steps it took to get here.
	if _undrawn > 0: var t0 := Time.get_ticks_usec(); _draw_projs(_undrawn); _undrawn = 0; prof += Time.get_ticks_usec() - t0

# Which monsters a shot could touch at all is worked out once per step for every patch of ground, not again for every shot.
const CELL := 6.0
const NEAR := 2.5              # what is bigger or faster than this looks at everybody
var _stepping := false         # nobody moves while the shots do, so where they all are is looked up once
var _seen := false
func _hold() -> void: _stepping = true; _sorted = false; _seen = false; _sky.clear(); _ways.clear()
var _who: Array = []; var _mid := PackedVector3Array(); var _wide := PackedFloat32Array(); var _thick := PackedFloat32Array(); var _all: Array = []      # Enemies.list, the middle, the radius and the radius for shots of each, and their numbers in the list
var _sky := {}                 # monster -> the biome it stands in
func _look_up() -> void:
	if _stepping and _seen: return
	_seen = true; _who = Enemies.I.list; var n := _who.size(); _mid.resize(n); _wide.resize(n); _thick.resize(n); _all = range(n)
	for i in n:
		var e: Enemy = _who[i]
		_mid[i] = e.center(); _wide[i] = e.rad
		_thick[i] = e.hoa_hit.extent if e.hoa_hit else e.hr
var _cells := {}               # patch -> who is around it, as places in Enemies.list, in order
var _sorted := false
var _nobody: Array = []
var _undrawn := 0              # steps since the shots were last drawn
var _slows := false; var _shields := false; var _mirrors := false      # is there any such bubble at all
func around(a: Vector3, far: float) -> Array:
	## Everybody within `far` of a, and a few more, as places in what _look_up() found. In the same order as Enemies.list, so the first one hit stays the first.
	if far > NEAR or projs.size() < 10: return _all
	if not _sorted:
		_sorted = true; _cells.clear()
		for i in _mid.size():
			var q := _mid[i]; var w := NEAR + 0.5 + _thick[i]
			for x in range(floori((q.x - w) / CELL), floori((q.x + w) / CELL) + 1):
				for z in range(floori((q.z - w) / CELL), floori((q.z + w) / CELL) + 1):
					var k := Vector2i(x, z); var l = _cells.get(k)
					if l == null: _cells[k] = [i]
					else: l.append(i)
	return _cells.get(Vector2i(floori(a.x / CELL), floori(a.z / CELL)), _nobody)
func strangers() -> void: _sorted = false; _seen = false; _ways.clear()      # somebody new is here

static func _head(p: Proj) -> Vector3: return p.vel.normalized() if p.vel.length() > 0.1 else p.dirv      # which way it is going, or was sent
func _step(p: Proj, dt: float) -> void:
	var c := p.c
	var enemy_shot: bool = c.team == 1
	if enemy_shot and _slows:
		for z in zones:
			if z.kind == "slow" and z.pos.distance_to(p.pos) < z.r: dt *= 0.25 if not z.hard else 0.0; break
	if p.hold > 0.0:      # not yet
		p.hold -= dt; if p.rel.is_finite() and is_instance_valid(c.src): p.pos = c.src.center() + p.rel; p.org = p.pos
		p.ppos = p.pos; return
	p.age += dt
	p.ppos = p.pos
	var kind: String = p.d.kind
	if p.melee: Melee.step(p, dt); return
	# timed trigger
	if p.trig == Mods.TRIG_TIMER and p.age >= p.tt:
		_trigger(p, p.pos, _head(p))
	elif p.trig == Mods.TRIG_DRIP and p.age >= p.tt: p.tt += Power.DRIP_T; _trigger(p, p.pos, _head(p), p.sets + 1 >= Power.DRIPS)      # Breadcrumbs
	if p.age >= p.life:
		_finish(p, Vector3.UP, null); return
	# ---- steering
	if p.d.has("sure"): p.home += dt * 4.0; if p.age > 1.6: p.fl |= Mods.F_PHASE
	var sp := p.vel.length()
	if p.wind != Vector3.ZERO: p.vel += p.wind * dt
	if p.g != 0.0: p.vel.y -= p.g * 24.0 * dt * (0.6 if enemy_shot else 1.0)
	if p.fl & Mods.F_ACCEL: p.vel *= 1.0 + 1.6 * dt; if p.vel.length() > 150.0: p.vel = p.vel.normalized() * 150.0
	if p.fl & Mods.F_DECEL and sp > 4.0: p.vel *= maxf(exp(-3.2 * dt), 4.0 / sp)
	if p.cling > 0.0 and sp > 0.5 and _to_pal(p, dt): pass
	elif (p.home > 0.0 or p.fl & Mods.F_AUTOAIM) and sp > 0.5:
		p.retgt -= dt
		if p.retgt <= 0.0 or not is_instance_valid(p.tgt): p.retgt = 0.2; p.tgt = nearest(p.pos, 34.0, c.team, p.hit)
		if is_instance_valid(p.tgt):
			if p.tgt == Game.player and p.tgt.iframe > 0.0 and p.tgt.center().distance_to(p.pos) < 4.5: _shake_off(p); p.tgt = null
		if is_instance_valid(p.tgt):
			var want: Vector3 = (p.tgt.center() - p.pos).normalized()
			var bend: float = p.home
			if enemy_shot: bend = 0.0 if p.age > 1.3 else p.home * 0.4      # monsters' missiles turn lazily and soon give up, so they can be outrun
			if bend > 0.0: p.vel = p.vel.normalized().slerp(want, clampf(bend * dt, 0, 1)) * p.vel.length() if absf(p.vel.normalized().dot(want)) < 0.9999 else want * p.vel.length()
			if p.fl & Mods.F_AUTOAIM and p.age > 0.12: p.vel = want * p.vel.length(); p.fl &= ~Mods.F_AUTOAIM
	if p.fl & Mods.F_BOOMER:
		var tt := p.age / p.life
		if (tt > 0.42 or p.back) and is_instance_valid(c.src):
			if not p.back: Gags.turn_back(p)
			var home: Vector3 = c.src.center() - p.pos
			p.vel = p.vel.lerp(home.normalized() * maxf(p.d.s, 24.0), clampf(dt * 7.0, 0, 1))
			if home.length() < 1.6: p.dead = true; Gags.I.caught(p); if p.trig == Mods.TRIG_DEATH: _trigger(p, p.pos, p.vel.normalized()); return
	if enemy_shot:
		for q in PerkFx.repel:       # Social Distancing: a nudge sideways, stronger the closer it gets
			if not is_instance_valid(q): continue
			var o: Vector3 = p.pos - q.center(); var near := 1.0 - o.length() / PerkFx.REPEL_R
			if near > 0.0 and p.vel.dot(o) < 0.0: var u := p.vel.normalized(); var off := o - u * o.dot(u); p.vel = (u + (off.normalized() if off.length() > 0.05 else p.side) * near * 0.65 * p.vel.length() * dt / PerkFx.REPEL_R).normalized() * p.vel.length()
	if p.gag and Gags.I.step(p, dt): return
	if p.m.has("drag"): Gags.I.drag(p, dt)
	var mv := p.vel * dt
	if p.fl & Mods.F_SPIRAL:
		var u := p.side.cross(p.vel.normalized())
		mv += (p.side * cos(p.age * 16.0 + p.phase) + u * sin(p.age * 16.0 + p.phase)) * 9.0 * dt
	if p.fl & Mods.F_SINE: mv += p.side * cos(p.age * 13.0) * 14.0 * dt
	if p.fl & Mods.F_ORBIT and is_instance_valid(c.src):
		var a := p.phase + p.age * clampf(p.d.s * 0.12, 2.5, 8.0)
		mv = c.src.center() + Vector3(cos(a), 0.05, sin(a)) * (2.6 + p.size * 0.5) - p.pos
		if p.age > dt * 1.5: p.hit = {} if fmod(p.age, 0.5) < dt else p.hit
	if p.acts: match kind:
		"plasma":
			p.tick -= dt
			if p.tick <= 0.0:
				p.tick = 0.33; var k := 0
				for t in targets(c.team):
					if t.center().distance_to(p.pos) < 7.5 * p.size and k < 3:
						k += 1; Fx.bolt(p.pos, t.center(), p.col, 0.2)
						if enemy_shot: t.hurt(p.dmg, p.el, Vector3.ZERO, c.src, false, "", c.by)
						else: _strike(p, t, (t.center() - p.pos).normalized(), t.center(), 1.0, false)
		"hole":
			p.tick -= dt
			for q in projs:
				if q.c.team != c.team and q.pos.distance_to(p.pos) < 4.5 * p.size: q.dead = true
			if p.tick <= 0.0:
				p.tick = 0.25
				Fx.shell(p.pos, 5.0 * p.size, p.col, 0.3)
				for t in targets(c.team):
					var o: Vector3 = p.pos - t.center()
					if o.length() < 11.0 * p.size:
						if enemy_shot: t.hurt(p.dmg * 0.5, p.el, o.normalized() * 6.0, c.src, false, "", c.by)
						elif c.auth: _damage(p, t, p.dmg, o.normalized() * 13.0, t.center())
		"well":
			p.tick -= dt
			if p.tick <= 0.0:
				p.tick = 0.25; Fx.shell(p.pos, p.r * 0.6, p.col, 0.3)
				for t in targets(c.team):
					var o: Vector3 = p.pos - t.center()
					if o.length() < p.r + t.rad if not enemy_shot else o.length() < p.r:
						if enemy_shot: t.hurt(p.dmg, p.el, o.normalized() * 5.0, c.src, false, "", c.by)
						elif c.auth: _damage(p, t, p.dmg, o.normalized() * clampf(o.length() * 2.6, 0.0, 14.0), t.center())
			p.pos += mv; return
		"cloud":
			if p.d.has("rain"): _shed(p, dt); p.pos += mv; return
			p.tick -= dt; Fx.p(p.pos + Vector3(randf_range(-1, 1) * p.r * 0.7, -0.6, randf_range(-1, 1) * p.r * 0.7), Vector3(0, -14, 0), Color(0.55, 0.75, 1.0, 0.6), 0.45, 0.06, 0.05, 6.0, 0.0, 1.0, 2.5)
			if p.tick <= 0.0:
				p.tick = 0.5; var low: Array = targets(c.team).filter(func(t): var o: Vector3 = t.center() - p.pos; return o.y < 1.0 and Vector2(o.x, o.z).length() < p.r * p.size)
				if int(p.age * 2.0) % 3 == 0: add_zone("wet", _floor(p.pos), p.r * p.size * 0.8, 2.0, 0.0, 0, c)
				if not low.is_empty():
					var t: Node3D = low[int(p.age * 2.0) % low.size()]; Fx.bolt(p.pos, t.center(), Color("b7a0ff"), 0.28); Sfx.at("zap", t.center(), -12.0)
					if enemy_shot: t.hurt(p.dmg, p.el, Vector3.ZERO, c.src, false, "", c.by)
					else: _strike(p, t, Vector3.DOWN, t.center(), 1.0, false)
			p.pos += mv; return
		"nest":
			p.tick -= dt
			if p.tick <= 0.0:
				p.tick = 0.5; var be: Dictionary = Mods.get_mod("bees").merged({"d": p.d.d, "l": 3.5, "share": 0.7}, true);      # a hive has bees of its own strength
				var a: float = c.rng.randf() * TAU
				_spawn(c, {"dmul": p.m.get("dmul", 1.0), "dmg": _plus(c, p.m) * p.d.share, "el": int(p.m.get("el", 0)), "crit": p.m.get("crit", 0.0), "steal": p.m.get("steal", 0.0)}, be, [be.i, 0, 0.0, null], p.pos + Vector3.UP * 1.1, Vector3(cos(a), 0.9, sin(a)).normalized(), 9)
			p.pos += mv; return
		"sentry":
			p.tick -= dt
			if not idle(p) and fmod(p.age, 0.5) < dt: Fx.p(p.pos + p.look + Vector3.UP * 2.1 * p.size, Vector3.UP * 0.4, Mods.at(p.sub[1][0][0]).c, 0.5, 0.3, 0.1)      # what it has in store, over its hat
			if p.tick <= 0.0 and p.sub != null and p.burst < Power.THROWS:
				var from := p.pos + Vector3.UP * 1.9; var t := nearest(from, p.r, c.team, {})
				p.tick = 0.1
				if t != null: p.burst += 1; p.tick = 0.9; p.dirv = (t.center() - from).normalized(); var eye := from + p.look; Fx.shell(eye, 0.7, p.col, 0.2); Fx.beam(eye, eye + p.dirv * 1.8, Mods.at(p.sub[1][0][0]).c, 0.16, 0.14); _nested(p, true, p.sub, from, p.dirv, p.look)
			p.pos += mv; return
		"mine":
			p.tick += dt; if fmod(p.tick, 1.0) < dt: Fx.light(p.pos + Vector3.UP * 0.4, p.col, 0.8, 3.0, 0.2)
			# Measured to the player's centre, about 0.83 m above a mine on flat ground.
			var trigger_radius: float = p.d.get("near", 1.5 if enemy_shot else 3.0) * p.size
			if p.age > 0.5 and nearest(p.pos, trigger_radius, c.team, {}) != null: Sfx.at("wind", p.pos, -4.0, 1.5); _finish(p, Vector3.UP, null)
			else: p.pos += mv
			return
		"nado":
			p.pos.y = lerpf(p.pos.y, World.I.height(p.pos.x, p.pos.z, p.pos.y) + 1.4, dt * 6.0); mv.y = 0
			p.tick -= dt
			if p.tick <= 0.0:
				p.tick = 0.22
				for t in targets(c.team):
					if Vector2(t.center().x - p.pos.x, t.center().z - p.pos.z).length() < 2.6 * p.size + (0.5 if enemy_shot else t.rad) and absf(t.center().y - p.pos.y) < 6.0:
						if enemy_shot: t.hurt(p.dmg, p.el, Vector3.UP * 12, c.src, false, "", c.by)
						elif c.auth: _damage(p, t, p.dmg, Vector3.UP * 7.0, t.center())
		"drone":
			if is_instance_valid(c.src): mv = (c.src.center() + Vector3(cos(p.age * 1.5 + p.phase) * 2.2, 2.1, sin(p.age * 1.5 + p.phase) * 2.2) - p.pos) * clampf(dt * 6.0, 0, 1)
			p.tick -= dt
			if p.tick <= 0.0:
				p.tick = 0.45; var t := nearest(p.pos, 32.0, c.team, {})
				if t:
					if enemy_shot: Fx.beam(p.pos, t.center(), p.col, 0.2, 0.12)
					else: Fx.beam(drone_at(p), t.center(), Color(p.col, 0.6 * _crowd()), 0.09, 0.12)
					if enemy_shot: t.hurt(p.dmg, p.el, Vector3.ZERO, c.src, false, "", c.by)
					else: _strike(p, t, (t.center() - p.pos).normalized(), t.center(), 1.0, false)
			p.pos += mv; return
	var np := p.pos + mv
	# ---- trails
	p.trail -= dt
	if p.trail <= 0.0:
		p.trail = 0.028 if projs.size() < 120 else 0.07 * maxf(projs.size() / 160.0, 1.0)
		if p.d.v != "wave" and p.d.v != "nado": Fx.p(seen_at(p), Fx.rv() * 0.4, Color(p.col, 0.6), 0.26, 0.17 * p.size + p.r * 0.35, 0.02)
		if p.d.v == "rocket" or p.d.v == "car": Fx.smoke(p.pos, Color(0.5, 0.5, 0.55), 1, 0.9, 0.3)
		if p.tr != 0:
			var l := []; for q in [[1, "fire"], [8, "tox"], [32, "oil"]]: if p.tr & q[0]: l.append(q[1])      # several take turns
			if fmod(p.age, 0.14) < 0.035: add_zone(l[int(p.age / 0.14) % l.size()], _floor(p.pos), 1.5 * p.size, 3.0, 6.0 * c.dm * Mods.n(p.m, "n_trail"), 0, world(c, LEFT), p.m.get("steal", 0.0))
	if enemy_shot:
		if not Gags.I.walls.is_empty() and Gags.I.walled(p.pos, np, Gags.TALL): Fx.sparks(p.pos, Color("c0a890"), 5, 6.0); Sfx.at("bounce", p.pos, -16.0, 0.7); p.dead = true; return
	elif not Gags.I.doors.is_empty() and not p.warped and not p.back and Gags.I.through(p, p.pos, np): return
	if not _shields: pass
	elif enemy_shot:
		for z in zones:
			if z.kind == "shield" and z.c.team == 0 and z.pos.distance_to(np) < z.r:
				if z.mirror: _bounce_back(p, z); return
				_stopped(np, z); p.dead = true; return
	elif _mirrors and not p.back and kind != "roll":
		for z in zones: if z.mirror and z.c.team == 1 and z.pos.distance_to(np) < z.r and z.pos.distance_to(p.pos) >= z.r - 0.5: _bounce_back(p, z); return
	# ---- world and monster contact
	var start := p.pos
	var mask := 0 if p.fl & Mods.F_PHASE else (1 | 8)
	if not enemy_shot and World.I.pasture.active: mask |= ZenAlpaca.LAYER
	if mask and not (p.fl & Mods.F_DROP and p.pos.y > p.org.y + 26.0):
		var passed: Array[RID] = []
		# The muzzle can be inside an animal when standing right against it.
		var muzzle := p.age <= dt and (mask & ZenAlpaca.LAYER) != 0
		var h := _within(start, _head(p), passed, ZenAlpaca.LAYER) if muzzle else _ray(start, np, mask, passed)
		if muzzle and h.is_empty(): h = _ray(start, np, mask, passed)
		while h:
			if c.auth and h.collider.has_meta("props"): World.I.hit_prop(h.collider, h.shape, maxf(p.dmg, p.xd))
			# Resolve any monsters in front of this wall or animal first.
			if _touch(p, start, h.position): return
			if h.collider is ZenAlpaca:
				# A pierced animal may have several shapes. Exclude its whole body for the remaining segment.
				var seen := p.hit.has(h.rid)
				if not seen: _alpaca_hit(p, h, _head(p), p.pierce > 0, p.bounce > 0)
				if seen or p.pierce > 0:
					if not seen: p.pierce -= 1; p.hit[h.rid] = true
					passed.append(h.rid); start = h.position
					h = _ray(start, np, mask, passed)
					continue
			if p.bounce > 0:
				p.bounce -= 1; _bounced(p)
				p.pos = h.position + h.normal * 0.06
				if kind == "roll" and h.normal.y > 0.5:
					var v := p.vel.slide(h.normal); p.vel = v + h.normal * 0.8; p.pos = h.position + h.normal * p.r * 0.95
					p.bounce += 1
				else:
					p.vel = p.vel.bounce(h.normal) * (0.62 if kind == "nade" else 0.92)
					if kind == "ball": p.dmg *= 1.2; p.size *= 1.07
					if p.aim != Vector3.ZERO: p.vel = p.aim * p.vel.length(); p.aim = Vector3.ZERO
					if p.vel.length() > 3.0: Fx.sparks(p.pos, p.col, 3, 5.0, 0.25); Sfx.at("bounce", p.pos, -14.0)
					if p.trig == Mods.TRIG_HIT: _trigger(p, p.pos, p.vel.normalized())
				return
			p.pos = h.position + h.normal * 0.05
			_finish(p, h.normal, null); return
	if _touch(p, start, np): return
	p.pos = np
	if p.pos.y < -27.0 and p.pos.y < World.I.height(p.pos.x, p.pos.z, p.pos.y) - 4.0 or p.pos.length() > 6000.0: p.dead = true

## How it falls out of the clouds that are no Personal Raincloud: [how fast, how it drifts, size, how long, pulled down by, drawn out by].
const FALLS := {Mods.ICE: [6.0, 3.0, 0.12, 0.9, 0.0, 0.0], Mods.FIRE: [7.0, 1.4, 0.16, 0.75, 2.0, 0.6], Mods.TOX: [13.0, 0.0, 0.08, 0.45, 6.0, 2.0]}
func _shed(p: Proj, dt: float) -> void:
	## A cloud that hits everybody below it at once, twice a second.
	var c := p.c; var r: float = p.r; var f: Array = FALLS[p.d.e]; var col := Color(Mods.ELEM_COLOR[int(p.d.e)], 0.9)
	for _i in 3: Fx.p(p.pos + Vector3(randf_range(-0.7, 0.7) * r, -0.6, randf_range(-0.7, 0.7) * r), Vector3(randf_range(-f[1], f[1]), -f[0], randf_range(-f[1], f[1])), col, f[3], f[2], f[2] * 0.7, f[4], 0.0, 0.2, f[5])
	p.tick -= dt; if p.tick > 0.0: return
	p.tick = 0.5; var beat := int(p.age * 2.0) % 3
	if beat == 0: element_at(_floor(p.pos), r * 0.8, p.el, p)      # it lights oil, freezes puddles and puts out fires
	for t in targets(c.team):
		var o: Vector3 = t.center() - p.pos; if o.y >= 1.0 or Vector2(o.x, o.z).length() >= r: continue
		if c.team == 1: t.hurt(p.dmg, p.el, Vector3.ZERO, c.src, false, "", c.by)
		else: _strike(p, t, Vector3.DOWN, t.center(), 1.0, false)

static func _enters(a: Vector3, b: Vector3, z: Zone) -> Vector3:
	## Where a straight line meets a bubble, or INF. One that starts inside meets it at once.
	if a.distance_to(z.pos) < z.r: return a
	var q := Geometry3D.segment_intersects_sphere(a, b, z.pos, z.r); return q[0] if not q.is_empty() else Vector3.INF
func _stopped(at: Vector3, z: Zone) -> void:
	var u := (at - z.pos).normalized(); Fx.sparks(at, Color("6ab8ff") if not z.mirror else Color("ffe27a"), 5, 6.0, 0.3, 0.12, u); Fx.shell(at, 0.9, Color("bfe4ff"), 0.22); Sfx.at("bounce", at, -14.0, 1.4)
func _bounced(p: Proj) -> void:
	if p.c.get("add", {}).has("bounce"): p.dmg *= 1.25; p.xd *= 1.25      # Bouncy Castle
	if p.m.has("n_on"): Gags.bounce(p)

func _bounce_back(p: Proj, z: Zone) -> void:
	## Same shot, new owner, returned to sender.
	var from = p.c.src; var sp := maxf(p.vel.length(), 18.0); Fx.sparks(p.pos, Color("ffe27a"), 8, 9.0); Sfx.at("bounce", p.pos, -6.0)
	p.vel = ((from.center() - p.pos).normalized() if is_instance_valid(from) else -p.vel.normalized()) * sp * (1.25 if z.c.team == 0 else 0.7)
	if z.c.team == 0:      # the last boss shoots your own build at you, and it comes back as strong as if you had cast it, and then some
		var k: float = maxf(p.c.dm, 0.1); var f: float = 1.6 / k; p.dmg *= f; p.xd *= f
		if p.c.has("copy"): p.split = 0; p.fl &= ~(Mods.F_COPY | Mods.F_ROOT); p.m = p.m.duplicate(); p.m["dmul"] = p.m.get("dmul", 1.0) * f * k * 0.12      # its embers and icicles are many, and come on top
	else: p.dmg *= 0.45; p.xd *= 0.45
	p.c = world(z.c); p.look = Vector3.ZERO; p.start = Vector3.ZERO; p.hit.clear(); p.age = 0.0; p.sub = null; p.trig = 0; p.home = 0.0; p.fl &= ~(Mods.F_BOOMER | Mods.F_ORBIT)
	p.col = Color("ffe27a") if z.c.team == 0 else Color("ff5a4a")

func _shake_off(p: Proj) -> void: p.home = 0.0; p.fl &= ~Mods.F_AUTOAIM      # dodged: it flies on instead of turning around for another try

const SHOT_MARGIN := 0.22

func _touch(p: Proj, a: Vector3, b: Vector3) -> bool:
	## Swept contact with whoever this shot can hurt. Returns true when the projectile goes no further in this step: it is spent, or on its way to the next monster.
	var c := p.c
	if c.team == 1:
		var pl: Node3D = Game.player
		for t in Game.players():
			var q: Vector3 = t.center()
			if absf(q.x - b.x) > 6.0 or absf(q.z - b.z) > 6.0 or p.hit.has(t.get_instance_id()): continue
			var cp := Geometry3D.get_closest_point_to_segment(q, a, b)
			var o := cp - q; o.y *= 0.62
			if o.length() < p.r + 0.42:
				if t == pl:
					if not pl.can_be_hit():
						if not pl.down: p.hit[t.get_instance_id()] = true; _shake_off(p)
						continue
					pl.hurt(p.dmg, p.el, p.vel.normalized() * p.kb, c.src, false, "", c.by)
				p.hit[t.get_instance_id()] = true
				p.pos = cp
				if p.pierce > 0: p.pierce -= 1; return false
				_finish(p, -p.vel.normalized(), t); return true
		for t in Sigs.I.decoys.values():
			if Geometry3D.get_closest_point_to_segment(t.center(), a, b).distance_to(t.center()) < p.r + 0.6: p.pos = t.center(); _finish(p, -p.vel.normalized(), t); return true
		return false
	if p.d.has("pat") and _pats(p, a, b): return true
	var seg := b - a; var L := seg.length()
	# Give direct shots a little leeway without scaling their visuals, blasts or splinters.
	var assist: bool = p.depth == 0 and p.d.type == Mods.T.PROJ and not c.has("ghost")
	var r := p.r + (SHOT_MARGIN if assist else 0.0)
	_look_up(); var mid := _mid; var thick := _thick; var who := _who
	for i: int in around(a, r + L):
		var q := mid[i]; var ox := q.x - a.x
		if absf(ox) > maxf(9.0, thick[i] + r + L): continue
		var reach := thick[i] + r; var oz := q.z - a.z
		if ox * ox + oz * oz > (reach + L) * (reach + L): continue
		var e: Enemy = who[i]
		if p.hit.has(e.eid) or e.dead: continue
		var cp := a
		if e.hoa_hit:
			# The large model needs no extra aim margin. Use the projectile's
			# swept radius against the same panels as the sight, including at rest.
			cp = e.hoa_hit.cast(a, b, p.r)
			if not cp.is_finite(): continue
			q = cp
		elif e.hs > 0.0:             # same capsule the crosshair and hitscan rays see
			if L < 0.001: q.y = clampf(a.y, q.y - e.hs, q.y + e.hs)
			else: var two := Geometry3D.get_closest_points_between_segments(a, b, q - Vector3.UP * e.hs, q + Vector3.UP * e.hs); cp = two[0]; q = two[1]
		elif L >= 0.001: cp = Geometry3D.get_closest_point_to_segment(q, a, b)
		var gap := cp.distance_squared_to(q)
		if gap < reach * reach:
			var direct := thick[i] + p.r
			if gap >= direct * direct:
				# Count a graze at closest approach. A head-on shot must still arrive
				# at its usual impact point before it drops a nest or other payload.
				if L < 0.001 or (q - b).dot(seg) > 0.0 or (q - a).dot(seg) < 0.0: continue
				if not (p.fl & Mods.F_PHASE) and not _ray(cp, q, 1 | 8).is_empty(): continue
			p.hit[e.eid] = true
			_strike(p, e, p.vel.normalized() if L > 0.001 else Vector3.UP, cp)
			if e.reflects(p, cp): p.vel = p.vel.bounce(-p.vel.normalized()); return false
			if p.hop > 0 and _hop(p, e, cp): return true
			if p.d.has("catch") and not p.back: p.age = maxf(p.age, p.life * 0.43)      # off somebody's chest and back to you
			if p.pierce > 0:
				p.pierce -= 1; _blow(p, cp)
				if p.trig == Mods.TRIG_HIT: _trigger(p, cp, p.vel.normalized(), false)
				continue
			p.pos = cp
			_finish(p, -p.vel.normalized(), e); return true
	return false

# ------------------------------------------------------------------ friends
const PAL_R := 45.0
static func pals(c: Dictionary) -> Array:
	## Everybody a shot of this team may help: all but whoever shot it. Nobody who is down, that takes more than a card.
	return Game.players().filter(func(q): return is_instance_valid(q) and not q.down and not is_same(q, c.get("src"))) if c.team == 0 else []

func _to_pal(p: Proj, dt: float) -> bool:
	## Friend Request: toward the nearest friend it has not helped yet. False: there is none, it goes its own way.
	p.repal -= dt
	if p.repal <= 0.0 or not is_instance_valid(p.pal) or p.pal.down or p.hit.has(p.pal.get_instance_id()):
		p.repal = 0.2; p.pal = null; var best := PAL_R
		for q in pals(p.c): var far: float = q.center().distance_to(p.pos); if far < best and not p.hit.has(q.get_instance_id()): best = far; p.pal = q
	if p.pal == null: return false
	if p.d.has("pat"): p.cling += 20.0 * dt      # a card must arrive, so it turns ever tighter instead of circling
	var u := p.vel.normalized(); var want: Vector3 = (p.pal.center() - p.pos).normalized()
	if want != Vector3.ZERO: p.vel = (u.slerp(want, clampf(p.cling * dt, 0.0, 1.0)) if absf(u.dot(want)) < 0.9999 else u) * p.vel.length()
	return true

func _pats(p: Proj, a: Vector3, b: Vector3) -> bool:
	## Get Well Soon. Everybody heals themselves, by what they see: no word of it goes to anybody. True: that was the end of the shot.
	for q in pals(p.c):
		if p.hit.has(q.get_instance_id()): continue
		var mid: Vector3 = q.center(); var at := Geometry3D.get_closest_point_to_segment(mid, a, b); var o := at - mid; o.y *= 0.62
		if o.length() > p.r + 0.7: continue
		p.hit[q.get_instance_id()] = true; p.did = true; Gags.I.pat(p, q)
		if p.pierce > 0:
			p.pierce -= 1
			if p.trig == Mods.TRIG_HIT: _trigger(p, at, p.vel.normalized(), false)
			continue
		p.pos = at; _finish(p, -p.vel.normalized(), q); return true
	return false

const HOP_R := 16.0
func _hop(p: Proj, e: Enemy, at: Vector3) -> bool:
	## Office Gossip, Word of Mouth: on to the nearest monster it has not met yet.
	var seen := p.hit.duplicate() if not p.d.has("grows") else {e.eid: true}; var t: Node3D = null; var from := e.center()
	for _i in 4:
		t = nearest(from, HOP_R, 0, seen); if t == null: return false
		if p.fl & Mods.F_PHASE or _ray(from, t.center(), 1).is_empty(): break
		seen[t.eid] = true; t = null
	if t == null: return false
	var o: Vector3 = t.center() - from; var u := o.normalized(); var sp := maxf(p.vel.length(), 32.0); p.hop -= 1; _blow(p, at)
	if p.trig == Mods.TRIG_HIT: _trigger(p, at, u, false)
	if p.d.has("grows"): p.hit = {e.eid: true}; p.dmg *= 1.0 + p.d.grows; p.size = minf(p.size * 1.08, 3.0)
	p.pos = from; p.vel = u * sp; p.g = 0.0; p.wind = Vector3.ZERO; p.tgt = t; p.back = false; p.fl &= ~(Mods.F_ORBIT | Mods.F_BOOMER | Mods.F_DECEL)      # it knows where it is going
	p.life = maxf(p.life, p.age + o.length() / sp + 0.25); Fx.beam(from, from + u * minf(o.length(), 3.0), p.col, 0.2, 0.14); return true

func _blow(p: Proj, at: Vector3) -> void:
	## A shot that goes through people bursts at the first one and flies on. One blast per shot: where it stops nothing is left to explode.
	if p.xr <= 0.0 or p.blown or p.c.team == 1: return
	p.blown = true; burst(p, at, p.xr, p.xd, p.kb, p.col); element_at(at, p.xr, p.el, p)
	if p.fl & Mods.F_REACT: _echoes(p, at)

func _echoes(p: Proj, at: Vector3) -> void:      # Half-Life
	if p.c.team == 1 and Geo.where(at) == 0: at = _under(at)
	if teles.size() < 240: for k in 3: telegraph(at, maxf(p.xr, 2.5), 0.45 * (k + 1), p.xd * pow(0.5, k + 1), p.el, p.c, "react", null, p)
	elif p.c.team == 0: burst(p, at, maxf(p.xr, 2.5), p.xd * 0.875, p.kb, p.col)      # too many marks to draw: all three at once

func _strike(p: Proj, e: Node3D, dir: Vector3, at: Vector3, mult := 1.0, fx := true) -> void:
	if fx: Fx.sparks(at, p.col, 6, 8.0, 0.3, 0.12, -dir)
	if p.c.team == 1: return
	if not p.billed and p.m.has("credit"): p.billed = true; _credit(p)
	if p.d.has("mend"): Gags.I.mend(p, at)
	if p.fl & Mods.F_SHATTER and p.depth % STAGE < 9 and p.burst < 3 and (e.frozen or e.st & Mods.ICE): p.burst += 1; _icicles(p, at, 5)
	if p.fl & Mods.F_COPY and p.depth % STAGE < 8 and p.d.type != Mods.T.STATIC: _copy(p, e, at)
	var links := p.chain + (1 if p.el & Mods.ZAP and e.st & Mods.WET else 0)
	if links > 0:
		var from: Vector3 = e.center(); var top := p.chain + 6; var k := 0; _look_up(); var way := _way(e)
		while k < links:      # every wet one passes a shock on to one more
			if way.size() <= k and not _on(way, e): break
			var t: Enemy = way[k]; k += 1
			if p.el & Mods.ZAP and t.st & Mods.WET: links = mini(links + 1, top)
			if k <= 8: Fx.bolt(from, t.center(), p.col, 0.22)      # a long chain is drawn as far as anybody can follow, and hits to its end
			from = t.center(); _linked += 1
			if _linked <= LINKS: _damage(p, t, p.dmg * 0.6, Vector3.ZERO, from)
			else: _late.append([t, _grown(p, p.dmg * 0.6), p.el, p.c, p.crit, p.fl, p.m.get("steal", 0.0), p.d.id, p.m]); _landed(p)      # as the shot is now: it flies on, and may change hands
	_damage(p, e, p.dmg * mult, dir * p.shove, at, p.hand)

func _credit(p: Proj) -> void:
	## Taking Credit: a part of what the strongest of your other shots around here would do.
	if p.dmg <= 0.0: return
	var l: Array[float] = []
	for q in projs: if q != p and not q.dead and q.c.team == p.c.team and q.c.src == p.c.src and q.pos.distance_squared_to(p.pos) < Power.CREDIT_R * Power.CREDIT_R: l.append(q.dmg * q.own + q.xd)      # what they took themselves is not passed on
	if l.is_empty(): return
	l.sort(); l.reverse(); var sum := 0.0; for v in l.slice(0, Power.CREDITS): sum += v
	var was := p.dmg; p.dmg += sum * p.m.credit; p.own = was / p.dmg; Fx.shell(p.pos, 0.9, Color("ffd23f"), 0.2)

# A hundred shots that each chain through sixty monsters are thousands of hits at once. The first ones land right away, the rest in the
# steps that follow: all of them land, however many there are.
const LINKS := 300
var _linked := 0; var _late: Array = []      # links since the step began, and what raw_damage() needs for those still under way
func _catch_up() -> void:
	var n := mini(maxi(LINKS, _late.size() / 12), _late.size())
	for i in n: var q: Array = _late[i]; if is_instance_valid(q[0]): _by = q[7]; raw_damage(q[0], q[1], q[2], Vector3.ZERO, q[0].center(), q[3], q[4], q[5], q[6], q[8]); _by = ""
	_late = _late.slice(n); _linked = n

var _ways := {}                # monster, or piece of a snake -> whom a chain that starts there goes to, one after the other. The same for every shot of a step
func _way(e: Node3D) -> Array: return _ways.get_or_add(e, []) if _stepping else []
func _on(way: Array, e: Node3D) -> bool:
	## One more link: whoever is nearest to the last one and not in it yet.
	var from: Vector3 = way[-1].center() if not way.is_empty() else e.center(); var bd := 13.0; var bi := -1; var mid := _mid; var wide := _wide; var who := _who
	for i in mid.size():
		var gap := mid[i].distance_to(from) - wide[i]
		if gap < bd and not who[i].dead and who[i] != e and not way.has(who[i]): bd = gap; bi = i
	if bi >= 0: way.append(who[bi])
	return bi >= 0

func _damage(p: Proj, e: Node3D, dmg: float, kb: Vector3, at: Vector3, direct := false) -> void:
	if p.m.has("miles"): dmg += p.m.miles * minf(p.org.distance_to(at), 40.0) * p.d.share * p.c.dm * p.m.get("dmul", 1.0)
	if p.d.has("stretch"): dmg *= Bets.stretch(p.org.distance_to(at))
	_by = p.d.id; _aff = p.aff; raw_damage(e, _grown(p, dmg), p.el, kb, at, p.c, p.crit, p.fl, p.m.get("steal", 0.0), p.m, p if direct else null); _by = ""; _aff = {}; _landed(p)
	if p.d.has("open") and p.c.auth: e.open_by = p.d.open; e.open_until = Fx.I.now + 3.0

func _grown(p: Proj, dmg: float) -> float:
	if p.fl & Mods.F_FAR: dmg *= 1.0 + p.age * Power.FLOWN * Mods.n(p.m, "n_accel")
	if p.fl & Mods.F_SPEED: dmg *= 1.0 + p.vel.length() * 0.01 * Mods.n(p.m, "n_mach")
	return dmg

func _landed(p: Proj) -> void:
	p.did = true
	if p.c.auth and p.c.team == 0 and p.d.get("melee", false): Melee.landed(p)

## Not a shot of yours, so it grows with whoever it hits: all the way, or less for what powers leave lying around, since those come in numbers.
static func world(c: Dictionary, k := 1.0) -> Dictionary: return c.merged({"world": k}, true)
var _clank := -9.0
var _by := ""                  # the module whose shot is landing right now
var _aff := {}                 # and what it leaves on whoever it hits, see Gags
const SURE := Mods.F_CRITWET | Mods.F_CRITBURN | Mods.F_CRITOIL | Mods.F_CRITTOX | Mods.F_CRITICE | Mods.F_OPEN
func blade_cut(p: Proj, e: Enemy, dmg: float, at: Vector3) -> void:
	# A rapid cut carries no projectiles, payload or extra on-hit spells.
	var was := _by
	_by = p.d.id
	var flags := p.fl & (SURE | Mods.F_CRITX | Mods.F_NEAR)
	var m := {"n_critx": Mods.n(p.m, "n_critx"), "n_near": Mods.n(p.m, "n_near")}
	raw_damage(e, dmg, 0, Vector3.ZERO, at, p.c, p.crit, flags, p.m.get("steal", 0.0), m, p, true)
	_by = was

func raw_damage(e: Node3D, dmg: float, el: int, kb: Vector3, at: Vector3, c: Dictionary, crit := 0.0, fl := 0, steal := 0.0, m := {}, weapon: Proj = null, repeat := false) -> void:
	## m: the modifiers of the shot, for how many of a kind there are
	if not c.auth:
		if not e.dead and e is Enemy and c.team == 0:      # a friend's: only to be seen, and to be remembered
			Team.touched(e, el, c); if dmg >= 0.5: Feel.I.struck(e, dmg, kb, at, c, false, _by)
			e.last = {"by": _by, "c": c, "m": m, "t": Fx.I.now}; Gags.seen(e, m, _aff)
		return
	if e.dead: return
	var aff := _aff; var one: Enemy = e.own if e is Boss.Part else e; var on: bool = m.has("n_on") or not aff.is_empty() or not one.notes.is_empty()
	if weapon != null and not one.sealed():
		var work: BladeSkills = Game.player.blade
		if not repeat and weapon.m.has("drag") and not e.boss: kb = BladeSkills.pull(weapon, e)
		if not repeat and weapon.m.has("shrine") and weapon.d.kind in ["slam", "lunge"]:
			work.repeat_impact(weapon, e, dmg)
		if not repeat or c.blade.first:
			var bonus := work.bonus(weapon, one)
			if bonus > 0.0:
				var scale: float = m.get("dmul", 1.0)
				dmg *= Mods.both(scale, 1.0 + bonus) / maxf(0.001, scale)
		if weapon.m.has("shrine"): dmg /= BladeSkills.CUTS
	var af: Dictionary = c.get("affix", {})
	var bio = _sky.get(e) if _stepping else null
	if bio == null: bio = World.I.biome(e.global_position.x, e.global_position.z, e.global_position.y); _sky[e] = bio
	var sky: Dictionary = Weather.K[Weather.I.kind[bio]]      # a shot can change it, so this is not kept
	if sky.has("el") or sky.has("all"): dmg *= Weather.I.boost(el, e.global_position)
	if e.st & Mods.FIRE and Game.has("spf"): dmg *= 1.25
	dmg *= Mods.hot(af, el)
	crit = maxf(crit, 0.0); if e is Enemy and e.asleep and not aff.has("asleep"): crit += 1.0
	for z in zones: if z.kind == "domain" and z.c.team == 0 and z.pos.distance_to(e.center()) < z.r + e.rad: crit += 1.0; break
	if on: Gags.seen(one, m, aff); dmg *= Gags.I.odds(one, m, aff)
	if fl & SURE: for sure in [fl & Mods.F_CRITWET and e.st & Mods.WET, fl & Mods.F_CRITBURN and e.st & Mods.FIRE, fl & Mods.F_CRITOIL and e.st & Mods.OIL, fl & Mods.F_CRITTOX and e.st & Mods.TOX, fl & Mods.F_CRITICE and (e.frozen or e.st & Mods.ICE), fl & Mods.F_OPEN and e.hpf > 0.999]: if sure: crit += 1.0
	if weapon != null and is_same(c.blade.get("sure"), one): crit = maxf(crit, 1.0)
	var crits := int(crit) + int(randf() < crit - int(crit)); var iscrit := crits > 0      # a chance of 170% is one for sure and another seven times out of ten
	dmg *= 1.0 + crits * (1.0 + 2.0 * Mods.n(m, "n_critx") if fl & Mods.F_CRITX else 1.0)
	if e.frozen: dmg *= 1.6; Fx.sparks(at, Color("c8f6ff"), 10, 9.0)
	elif el & Mods.ZAP and e.st & Mods.WET: dmg *= 1.5
	if fl & Mods.F_NEAR and is_instance_valid(c.src):
		var dist: float = BladeSkills.gap(c.src.center(), e) if weapon != null else e.center().distance_to(c.src.center()) - e.rad
		if dist < Melee.NEAR: dmg *= 1.0 + 0.7 * Mods.n(m, "n_near")
	dmg = dmg * pow(e.tough, c.world) if c.has("world") else dmg
	if e.open_until > Fx.I.now and not fl & Mods.F_OPEN: dmg *= 1.0 + e.open_by      # Letter Opener
	if fl & Mods.F_REAP and e.boss: dmg *= 1.0 + 1.5 * (1.0 - e.hpf)
	if not Floors.rules.is_empty(): dmg *= e.ruled(at, c, _by)
	dmg *= Team.bonus(e, el, at)
	var plate: float = e.armor_at(at) if not m.has("plot") and one.bare_until < Fx.I.now else 1.0; dmg *= plate
	if aff.has("doom") and not e.boss and not e.is_dummy(): dmg = maxf(dmg, e.hp * 1.5 + 5.0); Fx.sparks(at, Color("3dff6a"), 18, 12.0); Fx.shell(e.center(), e.rad * 2.5, Color("3dff6a"), 0.3)
	if aff.has("owed"): Gags.I.owe(e, dmg, aff.owed); dmg = 0.0; e.flash = 1.0
	if fl & Mods.F_REAP and not e.boss and not e.is_dummy() and e.hpf < 0.34: dmg = maxf(dmg, e.hp * 1.5 + 5.0); plate = 1.0; Fx.sparks(at, Color("a58bff"), 14, 10.0)      # the end is the end, armour or not
	var woe: Dictionary = Gags.I.woes(one, m, aff) if on else {}; if m.has("night"): steal *= 1.0 + m.night * World.I.night
	_resolve(e, one, dmg, el, kb, at, c, iscrit, fl, steal, m, weapon, repeat, plate, woe, on, aff)

# Countersign and the return cut are shares of final damage. Do not apply
# criticals, vulnerability and armour to that share a second time.
func _resolve(e: Enemy, one: Enemy, dmg: float, el: int, kb: Vector3, at: Vector3, c: Dictionary, iscrit := false, fl := 0, steal := 0.0, m := {}, weapon: Proj = null, repeat := false, plate := 1.0, woe := {}, on := false, aff := {}) -> void:
	if dmg <= 0.0 and el == 0 and kb == Vector3.ZERO and woe.is_empty(): return      # however small, a hit is a hit
	var other := 0; if e.boss and _by != "": other = 4 if _by != e.used else 8; e.used = _by      # another module than the last one, or the same, see Boss.struck
	hits.append([e.eid, dmg, el, kb, int(iscrit) | (2 if fl & Mods.F_FREEZE else 0) | (32 if fl & Mods.F_HEX else 0) | other | (16 if _by != "" and Mods.get_mod(_by).get("melee", false) else 0)] + ([woe] if not woe.is_empty() else [])); Gags.I.fought = Fx.I.now; one.last = {"by": _by, "c": c, "m": m, "t": Fx.I.now}; if on and not e.sealed(): Gags.I.after(one, dmg, m, aff, c)
	if not e.sealed(): Sigs.I.tally(e, dmg, fl)
	if Net.lab.active and c.has("lab_trace") and not e.sealed() and not e.is_dummy(): Net.lab.strike(c.lab_trace, dmg)
	var col: Color = Color("ffd23f") if iscrit else (Mods.ELEM_COLOR[el] if Mods.ELEM_COLOR.has(el) and el != 0 else Color.WHITE)
	if e.sealed():
		e.flash = 1.0; if Fx.I.now - _clank > 1.2: _clank = Fx.I.now; Fx.word(at + Vector3.UP * 0.5, Loc.t("SEALED"), Color("ffd86a"))
	elif dmg >= 0.5:
		Fx.damage(e.eid, at, dmg, col if plate > 0.6 or iscrit else Color("93a0b8"), iscrit, Feel.weight(e, dmg, false, false))
		if plate <= 0.6 and Fx.I.now - _clank > 1.2: _clank = Fx.I.now; Fx.word(at + Vector3.UP * 0.5, Loc.t("Armour"), Color("93a0b8"))
		Feel.I.struck(e, dmg, kb, at, c, iscrit, _by)
	else: e.flash = 1.0
	if e.boss: Fx.sparks(at, col, 4, 7.0)      # something this big does not flash all over, so show where it was hit
	if dmg >= 0.5: Game.on_hit(iscrit, dmg, e)
	else: Game.on_touch(el)
	if steal > 0.0 and Game.player: Game.player.sip(dmg * steal, m.has("night") and _by != "" and Mods.get_mod(_by).get("melee", false))
	if weapon != null:
		var saved := _by; _by = ""; _aff = {}
		Game.player.blade.landed(Game.player, weapon, e, dmg, el, iscrit, repeat)
		_by = saved; _aff = aff
	if Game.has("chem") and dmg >= 0.5 and not e.sealed() and Team.reacts(e, el): Game.player.fx.react(e, dmg)

func _finish(p: Proj, n: Vector3, on: Node3D) -> void:
	if p.dead: return
	if (p.gag or p.d.has("returns") or p.d.has("catch") or p.m.has("trophy")) and Gags.I.gone(p, on): return
	p.dead = true; var had := hits.size(); var faded := on == null and p.age >= p.life      # ran out in mid-air: that is no impact
	var c := p.c
	var dir := p.vel.normalized() if p.vel.length() > 0.1 else p.dirv
	match p.d.kind:
		"pool":
			var k := "tox" if p.d.e & 8 else ("oil" if p.d.e & 32 else "fire")
			add_zone(k, _floor(p.pos), p.xr * 1.35, 6.0, maxf(p.dmg * 0.55, 3.0), 0, c, p.m.get("steal", 0.0))
			Sfx.at("splash", p.pos, -6.0)
		"tele":
			if c.auth and c.team == 0 and Game.player and not c.has("ghost"): Game.player.teleport(p.pos + n * 0.6)
			Fx.shell(p.pos, 2.4, p.col, 0.35)
		"flare": Realms.I.flare(p.pos + n * 0.8, p.col.lerp(Color.WHITE, 0.35), 14.0); add_zone("fire", _floor(p.pos), 1.8, 7.0, maxf(p.dmg * 0.5, 3.0), 0, c)
		"fworks":
			var em := Mods.get_mod("ember")
			for k in 8:
				var q: Color = [Color("ff5ce1"), Color("5cf2ff"), Color("ffe05c"), Color("8dff4a")][k % 4]
				var sub := Proj.new()
				_spawn(c, {"dmul": p.m.get("dmul", 1.0), "dmg": _plus(c, p.m) * Power.SPARK, "crit": p.m.get("crit", 0.0), "el": p.el, "steal": p.m.get("steal", 0.0)}, em, [em.i, 0, 0.0, null], p.pos + n * 0.2, (Vector3(cos(k * TAU / 8), 0.7, sin(k * TAU / 8))).normalized(), 9)
				if not projs.is_empty(): projs[-1].col = q
	if p.xr > 0.0 and not p.blown:
		burst(p, p.pos, p.xr, p.xd, p.kb, p.col)
	else:
		if on == null: Fx.sparks(p.pos, p.col, 6, 7.0, 0.3, 0.12, n)
		Fx.p(p.pos, Vector3.ZERO, p.col, 0.16, 0.7 * p.size, 0.1)
	element_at(p.pos, maxf(p.xr, 0.8), p.el, p)
	if p.depth % STAGE < 9:
		if p.fl & Mods.F_COPY and c.team == 1 and p.depth % STAGE < 3:
			for k in 2: _spawn(c, _half(p, 0.6), p.d, [p.d.i, 0, 0.0, null], p.pos + n * 0.4, (Vector3(dir.x, 0.0, dir.z).bounce(n) + Vector3.UP * 0.25).rotated(Vector3.UP, 0.7 - k * 1.4).normalized(), p.depth + 3)
		if p.fl & Mods.F_PRINT and c.team == 1 and teles.size() < 240: telegraph(_aimed(p), 3.2 * p.size, 1.3, (p.dmg + p.xd) * 0.6 + 6.0 * c.dm, p.el, c, "react")
		if p.fl & Mods.F_SHATTER and c.team == 1: _icicles(p, p.pos + n * 0.4, 4)
		if p.fl & Mods.F_ROOT and not faded and teles.size() < 240:
			var g := Vector3(dir.x, 0, dir.z).normalized() if Vector2(dir.x, dir.z).length() > 0.05 else Vector3.FORWARD.rotated(Vector3.UP, p.phase)
			for k in 5: telegraph(_floor(p.pos + g * (1.2 + k * 2.5) + Vector3.UP * 1.5), 2.1 * p.size, 0.12 + k * 0.1 if c.team == 0 else 0.55 + k * 0.12, (p.dmg + p.xd) * 0.45 + 5.0 * c.dm, p.el, c, "thorn", null, p)
		if p.fl & Mods.F_REACT and not p.blown: _echoes(p, p.pos)
	if p.split > 0 and p.depth % STAGE < 9 and not faded:
		var fly := mini(p.split, 8); var was := _reel; _reel = p.reel      # a great many shards fly as eight that carry all of it
		for k in fly:
			var m2 := _half(p, 0.42 * p.split / fly); m2["size"] = m2.get("size", 1.0) * 0.8
			var v := (dir.bounce(n) if on == null else dir).rotated(Vector3.UP, (k - (fly - 1) * 0.5) * 0.6)
			_spawn(c, m2, p.d, [p.d.i, 0, 0.0, null], p.pos + n * 0.3, v.normalized(), 9)
		_reel = was
	if Game.practice and c.team == 0 and p.depth < 3: Game.lab_end(p.did or hits.size() > had, p.org, p.pos if p.age >= p.life else Vector3.INF)
	if p.trig != 0 and not (p.sets > 0 and (faded or p.trig == Mods.TRIG_DRIP)): _trigger(p, p.pos + n * 0.25, dir.bounce(n) if on == null and n != Vector3.UP else (dir if on else dir.bounce(n)))

func _aimed(p: Proj) -> Vector3:
	## Where a blast that comes back goes off: under whoever a monster hit in the air, but right where your own shot hit.
	return _under(p.pos) if p.c.team == 1 and Geo.where(p.pos) == 0 else p.pos

func _half(p: Proj, k: float) -> Dictionary:
	## The same again, weaker.
	var m := p.m.duplicate(); m.erase("split"); m["dmul"] = m.get("dmul", 1.0) * k
	return m

func _copy(p: Proj, e: Node3D, at: Vector3) -> void:
	## Stack Overflow: two more of the same, aimed at whoever has not been hit yet.
	var seen := p.hit.duplicate(); seen[e.eid] = true; var m := _half(p, 0.6)
	for k in 2:
		var t := nearest(at, 18.0, 0, seen)
		if t == null: return
		seen[t.eid] = true; var u: Vector3 = (t.center() - at).normalized(); var had := projs.size()
		var was := _reel; _reel = p.reel; _spawn(p.c, m, p.d, [p.d.i, 0, 0.0, null], at + u * 0.2, u, p.depth + 3); _reel = was
		if projs.size() > had: projs[-1].hit = p.hit.duplicate(); projs[-1].hit[e.eid] = true

func _icicles(p: Proj, at: Vector3, n: int) -> void:
	var ic := Mods.get_mod("icicle"); Fx.shell(at, 1.6, Color("9ff0ff"), 0.2)
	for k in n:
		var a := p.phase + k * TAU / n; _spawn(p.c, {"dmul": p.m.get("dmul", 1.0) * 0.75, "lmul": 0.22, "size": 0.8, "pierce": 1}, ic, [ic.i, 0, 0.0, null], at, Vector3(cos(a), 0.12, sin(a)).normalized(), 9)

func _trigger(p: Proj, at: Vector3, dir: Vector3, last := true) -> void:
	## last: that was it. Not when the shot flies on: then its load goes off again at whatever it hits next, up to Power.SETS times.
	## Shots out of a trigger share Power.SPARE of these repeats. The first time is always free.
	if p.sub == null: return
	if p.sets > 0 and p.depth >= STAGE and p.d.kind != "sentry":
		if p.c.get("spare", 0) >= Power.SPARE: p.sub = null; p.trig = 0; return
		p.c["spare"] = p.c.get("spare", 0) + 1
	var s: Array = p.sub; var weak := Power.DRIP if p.trig == Mods.TRIG_DRIP else 1.0; p.sets += 1
	if last or p.trig == Mods.TRIG_HIT and p.sets >= Power.SETS: p.sub = null; p.trig = 0
	var off := seen_at(p) - p.pos + p.look * 1.4; var to: Color = Mods.at(s[1][0][0]).c if not s[1].is_empty() else Color.WHITE      # copies go off side by side, each in the colour of what comes out
	Fx.shell(at + off, 0.9 if p.look == Vector3.ZERO else 0.6, to.lightened(0.5), 0.2); if projs.size() < 200: Fx.sparks(at + off, to, 5, 6.0, 0.3, 0.1)
	_nested(p, p.bred, s, at, dir, off, weak)

var _bred := false               # what is being cast right now comes out of a gnome
var _weak := 1.0                 # and this much of its damage is left, because something keeps casting it
func _nested(p: Proj, bred: bool, s: Array, at: Vector3, dir: Vector3, look: Vector3, weak := 1.0) -> void:
	var was := _bred; var had := _weak; _bred = bred; _weak = p.weak * weak; shoot(p.c, s, at, dir, p.depth + STAGE, look); _bred = was; _weak = had

func burst(p: Proj, pos: Vector3, r: float, dmg: float, kb: float, col: Color) -> void:
	## A blast that belongs to a shot has the shot's critical chance and heals like it does.
	_by = p.d.id; _aff = p.aff; explode(pos, r, dmg, p.el, p.c, kb, col, p.crit, p.fl, p.m.get("steal", 0.0), p.m, p if p.hand and p.d.kind == "slam" else null); _by = ""; _aff = {}

func explode(pos: Vector3, r: float, dmg: float, el: int, c: Dictionary, kb := 8.0, col := Color("ffb35c"), crit := 0.0, fl := 0, steal := 0.0, m := {}, weapon: Proj = null) -> void:
	r *= Weather.I.at(pos).get("blast", 1.0)
	Fx.boom(pos, r, el, col)
	Sfx.at("boom_big" if r > 6.5 else "boom", pos, clampf(-8.0 + r, -8.0, 4.0))
	if c.team == 0:
		if c.auth:
			World.I.pasture.blast(pos, r, dmg, kb)
			_look_up(); var mid := _mid; var wide := _wide; var who := _who
			for i in mid.size():
				var o := mid[i] - pos; var d := maxf(o.length() - wide[i], 0.0)
				var e: Enemy = who[i]
				if e.dead: continue
				var contact := mid[i]
				if e.hoa_hit:
					contact = e.hoa_hit.nearest(pos)
					d = contact.distance_to(pos)
				if d < r: raw_damage(e, dmg * lerpf(1.0, 0.45, d / r), el, (o.normalized() + Vector3.UP * 0.4) * kb, contact, c, crit, fl, steal, m, weapon)
				elif weapon != null and m.has("broomswing") and d < r + 1.5:
					raw_damage(e, dmg * 0.6, el, Vector3.ZERO, contact, c, crit)
			World.I.blast_props(pos, r * 0.85, dmg)
		# It throws you, whoever of you set it off. Everybody works this out for themselves, so it happens where you see yourself.
		var pl: Player = Game.player
		var po: Vector3 = pl.center() - pos if pl else Vector3.INF
		if pl and po.length() < r and kb > 5.0 and not pl.down:
			var push := (po.normalized() + Vector3.UP * 0.7) * kb * 0.95      # a volley throws no harder than recoil does, or than its strongest blast
			pl.velocity = (pl.velocity + push).limit_length(maxf(maxf(pl.velocity.length(), push.length()), Player.RECOIL_TOP))
	else:
		var pl: Node3D = Game.player
		if pl and pl.can_be_hit():
			var po: Vector3 = pl.center() - pos      # as wide as the circle that was drawn for it
			if po.length() < r: pl.hurt(dmg * lerpf(1.0, 0.5, po.length() / r), el, (po.normalized() + Vector3.UP * 0.5) * kb, c.src, false, "", c.by)
		if Net.is_host and r > 3.0: World.I.blast_props(pos, r * 0.6, dmg)

func prop_boom(pos: Vector3, r: float, dmg: float, by: int) -> void:
	var c := {"team": 0, "auth": by == Net.my_id, "src": null, "dm": 1.0, "crit": 0.0, "sp": 1.0, "spread": 0.0, "rng": RandomNumberGenerator.new(), "world": 1.0}
	explode(pos, r, dmg, Mods.FIRE, c, 11.0)
	add_zone("fire", _floor(pos), r * 0.55, 5.0, 8.0, by, c)
	var pl: Node3D = Game.player
	if pl and by != Net.my_id and pl.center().distance_to(pos) < r: pl.hurt(14.0, 1, Vector3.ZERO, null, false, "prop")

# ------------------------------------------------------------------ elemental zones
const LEFT := 0.75             # see world()
const ZCOL := {"fire": Color("ff7a2f"), "tox": Color("8fe03a"), "oil": Color("4a3a1e"), "wet": Color("3f9ae8"), "ice": Color("a8ecff"), "heal": Color("6dff94"), "domain": Color("ff3d6a"), "shield": Color("6ab8ff"), "slow": Color("b793ff")}
func add_zone(kind: String, pos: Vector3, r: float, ttl: float, dmg: float, by := 0, c := {}, steal := 0.0) -> void:
	if c.get("team", 0) == 1 and c.get("src") != null: dmg = minf(dmg, 20.0 * c.dm)      # it gets past the limit on single hits. Weather keeps its own strength
	for z in zones:
		var d := z.pos.distance_to(pos)
		if z.kind == kind and d < maxf(z.r, r) * 0.55 and kind not in ["shield", "slow", "heal", "domain"] and z.c.get("team", 0) == c.get("team", 0) and z.c.get("src") == c.get("src") and z.c.get("world", 0.0) == c.get("world", 0.0):      # never mine with theirs, and see world()
			z.dmg = maxf(z.dmg, dmg); z.ttl = maxf(z.ttl, ttl); z.life = maxf(z.life, ttl); z.r = maxf(z.r, r); z.steal = maxf(z.steal, steal); return
	if c.is_empty(): c = {"team": 0, "auth": by == Net.my_id, "src": null, "dm": 1.0, "crit": 0.0, "sp": 1.0, "spread": 0.0, "rng": RandomNumberGenerator.new()}
	if zones.size() > 96: zones[0].node.queue_free(); zones.pop_front()
	var z := Zone.new()
	if kind == "slow": _slows = true
	elif kind == "shield": _shields = true
	z.kind = kind; z.pos = pos; z.r = r; z.ttl = ttl; z.life = ttl; z.dmg = dmg; z.c = c; z.steal = steal
	z.node = MeshInstance3D.new()
	var mt := ShaderMaterial.new()
	if kind == "shield":
		var s := SphereMesh.new(); s.radius = 1; s.height = 2; z.node.mesh = s
		var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sm.albedo_color = Color(0.4, 0.75, 1, 0.16); sm.cull_mode = BaseMaterial3D.CULL_DISABLED; sm.rim_enabled = true
		z.node.material_override = sm
	else:
		z.node.mesh = _drape(r); mt.shader = zone_sh; z.node.material_override = mt
		mt.set_shader_parameter("col", Color(ZCOL[kind], 1.0 if kind in ["heal", "slow", "domain"] else seen(c))); mt.set_shader_parameter("seed", randf() * 50.0)
		mt.set_shader_parameter("mode", 1 if kind == "fire" else (2 if kind in ["heal", "slow", "domain"] else 0))
		mt.set_shader_parameter("hug", 1.0 if Geo.where(pos) == 0 and absf(pos.y - World.I.height(pos.x, pos.z, pos.y)) < 1.4 else 0.0); mt.set_shader_parameter("foe", 1.0 if c.team == 1 and kind in ["fire", "tox"] else 0.0)
	z.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	z.node.custom_aabb = AABB(Vector3(-1, -3, -1), Vector3(2, 6, 2))
	add_child(z.node); z.node.position = pos + Vector3.UP * 0.08
	zones.append(z)
	# reactions with what is already on the floor
	var bit: int = {"fire": 1, "ice": 2, "wet": 16}.get(kind, 0)
	if bit != 0: _react(pos, r, bit, c)
	if kind == "oil":
		for q in zones: if q.kind == "fire" and q.pos.distance_to(pos) < q.r + r: _react(q.pos, q.r, 1, c); break

func element_at(pos: Vector3, r: float, el: int, p: Proj) -> void:
	if el != 0: _react(pos, r, el, p.c)

func _react(pos: Vector3, r: float, el: int, c: Dictionary) -> void:
	for z in zones:
		if z.pos.distance_to(pos) > z.r + r: continue
		if z.kind == "oil" and el & (Mods.FIRE | Mods.ZAP):
			_morph(z, "fire", 7.0); z.r *= 1.25; z.dmg = 14.0 * c.dm; z.c = world(c, LEFT)
			for q in zones: if q != z and q.kind == "fire" and q.c.has("world") and q.pos.distance_to(z.pos) < maxf(q.r, z.r) * 0.55: q.ttl = minf(q.ttl, 0.2)      # one blaze in one place
			Fx.boom(z.pos, z.r, 1, Color("ff8a2f")); Sfx.at("boom", z.pos, -6.0)
		elif z.kind == "wet" and el & Mods.ICE: _morph(z, "ice", 8.0)
		elif z.kind == "fire" and el & (Mods.WET | Mods.ICE): z.ttl = minf(z.ttl, 0.2); Fx.smoke(z.pos, Color.WHITE, 6, 1.6, 4.0)
		elif z.kind == "wet" and el & Mods.ZAP and z.tick < 1.0:
			z.tick = 1.6
			for k in 5: Fx.bolt(z.pos + Fx.rv() * z.r * 0.8, z.pos + Fx.rv() * z.r * 0.8, Color("b7a0ff"))
			if c.team == 0: for e in Enemies.I.list: if e.center().distance_to(z.pos) < z.r + e.rad + 0.8: raw_damage(e, 26.0 * c.dm, Mods.ZAP, Vector3.ZERO, e.center(), world(c, LEFT))

func _morph(z: Zone, kind: String, ttl: float) -> void:
	z.kind = kind; z.ttl = ttl; z.life = ttl
	z.node.material_override.set_shader_parameter("col", ZCOL[kind]); z.node.material_override.set_shader_parameter("mode", 1 if kind == "fire" else 0)

func _step_zones(dt: float) -> void:
	var i := 0
	while i < zones.size():
		var z := zones[i]
		z.ttl -= dt; z.tick -= dt
		if z.ttl <= 0.0:
			z.node.queue_free(); zones.remove_at(i); continue
		var k := clampf(minf((z.life - z.ttl) * 6.0, z.ttl * 1.5), 0.05, 1.0)
		if z.kind == "shield": z.node.scale = Vector3.ONE * z.r * k
		else: z.node.scale = Vector3(z.r, 1.0, z.r); z.node.material_override.set_shader_parameter("prog", k)      # it burns to the edge from the first moment to the last, so the edge is there
		if z.kind == "shield" and is_instance_valid(z.c.src): z.pos = z.c.src.center(); z.node.position = z.pos
		if z.kind == "fire" and randf() < 0.25 * Fx.I.detail: Fx.dim = seen(z.c); Fx.p(z.pos + Vector3(randf_range(-1, 1), 0.1, randf_range(-1, 1)) * z.r * 0.6, Vector3(0, 3, 0), Color("ff9a3d"), 0.5, 0.3, 0.02, -2.0)
		if z.tick <= 0.0:
			z.tick = 0.4; Fx.dim = seen(z.c)
			_zone_tick(z)
		i += 1

func _zone_tick(z: Zone) -> void:
	var el: int = {"fire": 1, "tox": 8, "wet": 16, "ice": 2, "oil": 32}.get(z.kind, 0)
	if el != 0 and z.c.auth and z.c.team == 0:
		for e in Enemies.I.list:
			if e.dead or e.flying and not e.boss: continue      # bosses are too big to hover out of a fire
			var o: Vector3 = e.global_position - z.pos
			if absf(o.y) < (9.0 if e.boss and e.flying else 3.0) and Vector2(o.x, o.z).length() < z.r + e.rad * 0.5: raw_damage(e, z.dmg * 0.4, el, Vector3.ZERO, e.center(), z.c, 0.0, 0, z.steal)
	var pl: Node3D = Game.player
	if pl == null: return
	var o: Vector3 = pl.global_position - z.pos
	if absf(o.y) < 2.2 and Vector2(o.x, o.z).length() < z.r:
		if z.kind == "heal" and z.c.team == 0: pl.heal(z.dmg * 0.4, true)
		elif z.c.team == 1 and el != 0: pl.hurt(z.dmg * 0.4, el, Vector3.ZERO, null, true, "ground", z.c.by)
		elif z.kind == "wet": pl.wet_t = 3.0

func slow_at(p: Vector3, boss := false) -> float:
	if _slows: for z in zones: if z.kind == "slow" and z.c.team == 0 and z.pos.distance_to(p) < z.r and (z.hard or not boss):
		if not z.hard: return 0.25
		return 0.0 if not boss else 0.4
	return 1.0

# ------------------------------------------------------------------ telegraphs and shock rings (bosses, orbital)
func _drape(r: float) -> PlaneMesh:      # fine enough to follow the ground at any size
	return zone_meshes[0 if r <= 6.0 else (1 if r <= 13.0 else 2)]

func _open(p: Vector3) -> bool: return Geo.where(p) > 0 and p.y > World.I.height(p.x, p.z, p.y) + 1.6      # in the hidden places things also go off in mid-air
func _tele_node(pos: Vector3, r: float, col: Color, mode := 3) -> MeshInstance3D:
	col.a *= Fx.dim
	if mode == 5 or mode == 3 and (_open(pos) or pos.y > _under(pos).y + 1.6):      # a flat circle only where it lies on something
		var b := MeshInstance3D.new(); var bm := ShaderMaterial.new(); bm.shader = ball_sh; bm.set_shader_parameter("col", col); b.material_override = bm; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b.position = pos; add_child(b)
		if mode == 5: b.mesh = BoxMesh.new(); b.mesh.size = Vector3.ONE * 2.0; bm.set_shader_parameter("along", 1.0)
		else: b.mesh = SphereMesh.new(); b.mesh.radius = 1.0; b.mesh.height = 2.0; b.mesh.radial_segments = 32; b.mesh.rings = 16; b.scale = Vector3.ONE * r
		return b
	var n := MeshInstance3D.new(); n.mesh = _drape(r); n.scale = Vector3(r, 1, r); n.position = pos + Vector3.UP * 0.1
	var mt := ShaderMaterial.new(); mt.shader = zone_sh; mt.set_shader_parameter("mode", mode); mt.set_shader_parameter("col", col)
	mt.set_shader_parameter("hug", 1.0 if Geo.where(pos) == 0 and absf(pos.y - World.I.height(pos.x, pos.z, pos.y)) < 1.4 else 0.0)
	n.material_override = mt; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.custom_aabb = AABB(Vector3(-1, -5, -1), Vector3(2, 10, 2))
	add_child(n)
	return n

func _tele_visual(pos: Vector3, r: float, dur: float, col: Color) -> Dictionary:
	## Only shows where something is about to happen. Whatever does it, does it itself.
	var t := {"t": 0.0, "dur": dur, "node": _tele_node(pos, r, col), "fx": "none", "pos": pos}; teles.append(t); return t

func telegraph(pos: Vector3, r: float, delay: float, dmg: float, el: int, c: Dictionary, fx := "boom", p: Proj = null, by: Proj = null) -> void:
	## p goes off there in person and sets off what it carries; by only owns the blast.
	teles.append({"t": 0.0, "dur": delay, "node": _tele_node(pos, r, Color("ff3048") if c.team == 1 else Color("5cf2ff")), "pos": pos, "r": r, "dmg": dmg, "el": el, "c": c, "fx": fx, "p": p, "by": by})

func line(from: Vector3, dir: Vector3, length: float, width: float, delay: float, dmg: float, el: int, c: Dictionary, sky := false) -> void:
	## sky: a beam through the air instead of a lane on the ground.
	var mid := from + dir * length * 0.5; var free := sky or _open(from)
	var n := _tele_node(Vector3(mid.x, from.y, mid.z) if not free else mid, 1.0, Color("ff3048"), 5 if free else 4)
	if not free: n.mesh = _drape(length * 0.5)
	n.basis = _look(dir) * Basis.from_scale(Vector3(width, width, length * 0.5)) if free else Basis(Vector3.UP, atan2(dir.x, dir.z)) * Basis.from_scale(Vector3(width, 1, length * 0.5))
	teles.append({"t": 0.0, "dur": delay, "node": n, "pos": from, "dir": dir, "len": length, "w": width, "dmg": dmg, "el": el, "c": c, "fx": "line" if dmg > 0.0 else "none", "free": free})

func _owned(t: Dictionary, kb: float, col: Color) -> void:
	if t.get("by") != null: burst(t.by, t.pos, t.r, t.dmg, kb, col)
	else: explode(t.pos, t.r, t.dmg, t.el, t.c, kb, col)

func _step_teles(dt: float) -> void:
	var i := 0
	while i < teles.size():
		var t: Dictionary = teles[i]
		t.t += dt
		t.node.material_override.set_shader_parameter("prog", clampf(t.t / t.dur, 0, 1))
		if t.t < t.dur: i += 1; continue
		t.node.queue_free(); teles.remove_at(i); Fx.dim = seen(t.get("c", {}))
		match t.fx:
			"none": pass
			"beam":
				for k in 3: Fx.beam(t.pos + Vector3.UP * 160.0, t.pos, Color("5cf2ff") if t.c.team == 0 else Color("ff5070"), t.r * (1.5 - k * 0.4), 0.5)
				if t.p == null: explode(t.pos, t.r, t.dmg, t.el, t.c, 14.0, Color("5cf2ff"))
				else: burst(t.p, t.pos, t.r, t.dmg, 14.0, Color("5cf2ff")); if t.p.fl & Mods.F_REACT: _echoes(t.p, t.pos)
				if t.p != null: _trigger(t.p, t.pos + Vector3.UP * 0.5, Vector3.UP)
			"line":
				var hers: bool = t.free and is_instance_valid(t.c.get("src")) and t.c.src is Lady; if hers: Fx.beam(t.pos, t.pos + t.dir * t.len, Color("ffb860"), t.w * 2.2, 0.32); Fx.beam(t.pos, t.pos + t.dir * t.len, Color("fff4dc"), t.w * 1.0, 0.24)      # she draws so many that each is one stroke
				var steps := 0 if hers else int(t.len / 4.0)
				for k in steps:
					var q: Vector3 = t.pos + t.dir * (k + 0.5) * 4.0
					if not t.free: q.y = maxf(World.I.height(q.x, q.z, q.y), t.pos.y - 3.0)
					Fx.debris(q, Color("7a5a40") if t.el == 0 else Mods.ELEM_COLOR[t.el], 5, 9.0); Fx.shell(q, t.w * 1.4, Mods.ELEM_COLOR.get(t.el, Color.WHITE), 0.35)
				Sfx.at("boom", t.pos + t.dir * t.len * 0.4, 0.0)
				var pl: Node3D = Game.player
				if t.free:
					if pl and t.dmg > 0.0 and pl.can_be_hit() and Geometry3D.get_closest_point_to_segment(pl.center(), t.pos, t.pos + t.dir * t.len).distance_to(pl.center()) < t.w + 0.6: pl.hurt(t.dmg, t.el, t.dir * 12.0, t.c.src, false, "", t.c.by)
				elif pl and pl.can_be_hit():
					var o: Vector3 = pl.global_position - t.pos; o.y = 0
					var al := o.dot(t.dir)
					var up: float = pl.global_position.y - maxf(World.I.height(pl.global_position.x, pl.global_position.z, pl.global_position.y), t.pos.y - 3.0)      # over the lane where you are, not where it began
					if al > 0 and al < t.len and (o - t.dir * al).length() < t.w and up < 4.0 and up > -1.5: pl.hurt(t.dmg, t.el, Vector3.UP * 12.0, t.c.src, false, "", t.c.by)
			"thorn": _owned(t, 4.5, Color("b8ff4a")); Fx.debris(t.pos, Color("6b4a33"), 6, 8.0)
			"react": _owned(t, 4.5, Color("c8ff4a"))
			"star": Gags.star(t); _owned(t, 3.0, Color("ffe27a"))
			_: explode(t.pos, t.r, t.dmg, t.el, t.c, 12.0, Color("ff5a4a"))

func ring(pos: Vector3, maxr: float, speed: float, dmg: float, el: int, c: Dictionary) -> void:
	var n := MeshInstance3D.new(); n.mesh = TorusMesh.new(); n.mesh.inner_radius = 0.94; n.mesh.outer_radius = 1.0; n.mesh.rings = 48; n.mesh.ring_segments = 6
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Mods.ELEM_COLOR.get(el, Color("ff6070")) * 1.3; n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n); n.position = pos + Vector3.UP * 0.5
	rings.append({"n": n, "pos": pos, "r": 1.0, "max": maxr, "sp": speed, "dmg": dmg, "el": el, "c": c, "hit": false})
	Sfx.at("ring", pos, 0.0)

func forget(e: Node3D) -> void:
	## What somebody has announced and not done yet does not happen any more: they are talking.
	for t in teles: if t.get("c", {}).get("src") == e: t.fx = "none"; t.dur = 0.001
	for g in rings: if g.c.get("src") == e: g.hit = true; g.max = 0.0
	for z in zones: if z.c.get("src") == e and z.c.get("team", 0) == 1: z.ttl = 0.0
func _step_rings(dt: float) -> void:
	var i := 0
	while i < rings.size():
		var g: Dictionary = rings[i]
		var r0: float = g.r
		g.r += g.sp * dt
		if g.r > g.max: g.n.queue_free(); rings.remove_at(i); continue
		g.n.scale = Vector3(g.r, 14.0, g.r)
		var pl: Node3D = Game.player
		if pl and not g.hit:
			var o: Vector3 = pl.global_position - g.pos; var d := Vector2(o.x, o.z).length()
			if d > r0 - 0.7 and d < g.r + 0.5 and o.y < 1.0 and o.y > -4.0 and pl.can_be_hit():
				g.hit = true; pl.hurt(g.dmg, g.el, Vector3(o.x, 0, o.z).normalized() * 9.0 + Vector3.UP * 7.0, g.c.src, false, "", g.c.by)
		i += 1

# ------------------------------------------------------------------ targeting
func targets(team: int) -> Array:
	return Enemies.I.list if team == 0 else ([Game.player] if Game.player and Game.player.can_be_hit() else [])

func nearest(p: Vector3, r: float, team: int, skip: Dictionary) -> Node3D:
	var best: Node3D = null; var bd := r
	if team == 0:
		_look_up(); var mid := _mid; var wide := _wide; var who := _who
		for i in mid.size():
			var d := mid[i].distance_to(p) - wide[i]
			if who[i].hoa_hit and d - _thick[i] < bd: d = who[i].hoa_hit.nearest(p).distance_to(p)
			if d < bd and not who[i].dead and not skip.has(who[i].eid): bd = d; best = who[i]
	else:
		for t in Game.players():
			if t.down: continue
			var d: float = t.center().distance_to(p)
			if d < bd: bd = d; best = t
	return best

func hostile_ctx(src: Node3D, dm: float, sp := 0.6, seed := 0, how := "hit") -> Dictionary:
	## how: what to tell whoever dies of it, see Player.last_words().
	var r := RandomNumberGenerator.new(); r.seed = seed
	return {"team": 1, "auth": Net.is_host, "src": src, "dm": dm, "crit": 0.0, "sp": sp, "spread": 0.0, "rng": r, "by": [how, src.title() if src is Enemy else ""]}

# ------------------------------------------------------------------ drawing
var rehearsing := false
func rehearse(at: Vector3) -> void:
	## Draw one of everything behind the loading screen, so the first real cast does not wait for the graphics driver.
	rehearsing = true; var n := 0
	for v in vis:
		var mm: MultiMesh = vis[v]; n += 1; mm.visible_instance_count = 1
		mm.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE * 0.2), at + Vector3(n * 0.1, 0.5, 0))); mm.set_instance_custom_data(0, Color(1, 1, 1, 2))
	var z := [_tele_node(at, 1.5, Color.WHITE), _tele_node(at, 0.5, Color.WHITE, 5)]; var B := Barrage.here(); B.multimesh.set_instance_transform(0, Transform3D(Basis(Vector3.UP, Vector3(B.now, 9.0, 0.0), Vector3(0.2, 0.0, 0.0)), at)); B.multimesh.set_instance_custom_data(0, Color(0, 0, 0, 1)); var gone := B.gone; B.gone = INF; B.visible = true      # or it hides again at once, for nothing is in the air
	var signs := []; for turn in [BaseMaterial3D.BILLBOARD_ENABLED, BaseMaterial3D.BILLBOARD_DISABLED]:      # as on loot and in shops
		var s := Sprite3D.new(); s.texture = Icons.tex("cola"); s.pixel_size = 0.002; s.billboard = turn; s.shaded = false; s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD; s.position = at + Vector3(0.2, 0.6, 0.0); add_child(s); signs.append(s)
	for i in 2: await get_tree().process_frame      # once without a lamp and once with one: those are different shaders
	Fx.light(at + Vector3.UP, Color.WHITE, 1.0, 9.0, 0.5); Fx.sparks(at, Color.WHITE, 3, 1.0); Fx.shell(at, 1.0, Color.WHITE); Fx.shell(at, 1.0, Color.WHITE, 0.45, true); Fx.beam(at, at + Vector3.UP, Color.WHITE); Fx.debris(at, Color.WHITE, 2, 1.0)
	for i in 3: await get_tree().process_frame
	for s in z + signs: s.queue_free()
	B.multimesh.set_instance_transform(0, Barrage.NONE); B.gone = gone; rehearsing = false

func _draw_projs(steps := 1) -> void:
	if rehearsing: return
	var cnt := {}; var drones := 0
	for v in vis: cnt[v] = 0
	for p in projs:
		var v: String = p.d.v
		if v == "none": continue
		var mm: MultiMesh = vis[v]
		var i: int = cnt[v]
		if i >= mm.instance_count: continue
		cnt[v] = i + 1
		var s := p.size * clampf(p.age * 14.0, 0.25, 1.0)
		var b: Basis
		match p.pose:      # what turns, turns by the step
			0: b = _look(p.vel if not (p.fl & Mods.F_ORBIT) else p.pos - p.ppos)
			1: p.spin += 0.5 * steps; b = Basis(Vector3.UP, p.spin)
			2: p.spin += 0.16 * steps; b = _look(p.vel) * Basis(Vector3.RIGHT, -p.spin)
			3: p.spin += 0.16 * steps; b = _look(p.vel) * Basis(Vector3.UP, p.spin * 2.0)
			4: p.spin += 0.14 * steps; b = Basis(Vector3(0.2, 1, 0).normalized(), p.spin)
			5: p.spin += 0.14 * steps; b = Basis(Vector3.UP, p.spin)
			7: p.spin = lerp_angle(p.spin, atan2(-p.dirv.x, -p.dirv.z), 1.0 - pow(0.8, steps)); b = Basis(Vector3.UP, p.spin) * Basis(Vector3.RIGHT, 0.0 if not idle(p) else -0.35); s *= 1.0 if p.d.kind != "sentry" else (1.15 if not idle(p) else 0.85)
			8: p.spin += 0.03 * steps; b = Basis(Vector3.UP, p.spin); s *= 1.5 + 1.6 * (1.0 - p.age / maxf(p.life, 0.01))
			10:
				if not p.stuck: p.spin += 0.3 * steps
				b = (_look(p.vel) if not p.stuck else Basis(Vector3.UP, p.phase)) * Basis(Vector3.RIGHT, -p.spin if not p.stuck else -1.1)
			9: p.spin += 0.09 * steps; b = Basis(Vector3(0.4, 1, 0.2).normalized(), p.spin)
		if v == "wave": s *= maxf(p.d.r, 0.6)
		elif v == "bigball": s *= p.d.r / 0.7
		elif v == "car" and p.d.r < 1.5: s *= 0.6
		if p.c.team == 1 and v in ["bolt", "orb", "ball"]: s *= 1.45     # hostile shots read bigger than they are
		var at := seen_at(p) if p.look != Vector3.ZERO or p.start != Vector3.ZERO else p.pos
		if v == "drone" and p.c.team == 0: drones += 1; at = drone_at(p); s = _drone_size(p, at)
		mm.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * s) if s != 1.0 else b, at))
		mm.set_instance_custom_data(i, _paint(p) if p.pose == 7 else Color(p.col, 2.0 if p.c.team == 1 else seen(p.c)))
	for v in vis: vis[v].visible_instance_count = cnt[v]
	_drones = drones

static func _paint(p: Proj) -> Color: return Color(p.col if not idle(p) else Color(0.32, 0.32, 0.38), 2.0 if p.c.team == 1 else seen(p.c))      # proj_rim outlines everything above 1.5

static func idle(p: Proj) -> bool: return p.d.kind == "sentry" and (p.sub == null or p.burst >= Power.THROWS)      # a gnome with nothing to throw
static func _look(v: Vector3) -> Basis:
	if v.length_squared() < 0.01: return Basis()
	return Basis.looking_at(v, Vector3.UP if absf(v.normalized().y) < 0.99 else Vector3.RIGHT)
