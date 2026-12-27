class_name Toys
extends Node3D
## Something to do while you wait for the others: every town has a ball, a bell and a bench, and you can sit on any other bench as well.
## Whoever touched the ball last says where it is. In between, everybody works that out for themselves.

const R := 0.42                  # of the ball
const G := 22.0
const REACH := 2.2
const LOST := 45.0               # seconds until a ball that nobody wants any more goes back
const NAP := 18.0                # seconds on a bench until your eyes fall shut
const TUNE := [0, 2, 4, 7, 9]    # every town rings its own note
const GOLD := Color("ffc93d")

var balls: Array = []            # by town: {body, mesh, smooth, home, v, seq, own, awake, still, idle, say, cd, off}. own: whose word counts, seq: how often it changed hands
var bells: Array = []            # by town: {p, node, a, w}
var benches: Array = []          # {key, xf}. key: cell and number of a bench on the map, or OURS and the town
var sitting := {}                # player -> [key of the bench, which side]
var naps := {}                   # player -> seconds on it
const OURS := 9999

func _ready() -> void:
	var l := Extras.toys(World.I.data)
	for i in l.size(): _bell(l[i], i); _ball(l[i]); _bench(l[i], i)
	for c in World.I.data.props:
		if not World.I.data.props[c].has("bench"): continue
		var q: PackedFloat32Array = World.I.data.props[c].bench
		for i in q.size() / 6: benches.append({"key": Vector3i(c.x, c.y, i), "xf": Transform3D(Basis(Vector3.UP, q[i * 6 + 3]), Vector3(q[i * 6], q[i * 6 + 1], q[i * 6 + 2]))})
	Net.on("ball", _on_ball); Net.on("bell", _on_bell); Net.on("sit", _on_sit)
	Net.peer_in.connect(_peer_in); Net.peer_out.connect(func(id): sitting.erase(id)); Net.joined.connect(reset)

func reset() -> void:
	sitting.clear(); naps.clear()
	for b in balls: b.seq = 0; b.own = 0; _put(b, b.home, Vector3.ZERO); b.awake = false; b.off = Vector3.ZERO

func _peer_in(id: int) -> void:
	if sitting.has(Net.my_id): Net.send_to(id, "sit", sitting[Net.my_id])
	if Net.is_host: for i in balls.size(): var b: Dictionary = balls[i]; if b.seq > 0: Net.send_to(id, "ball", [i, b.seq, b.own, b.body.position, b.v])

# ------------------------------------------------------------------ what they look like
func _mesh(m: Mk, par: Node3D) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = m.mesh(); n.visibility_range_end = 220.0; par.add_child(n)
	var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/actor.gdshader"); mt.set_shader_parameter("glow_col", Color("ffe07a")); n.material_override = mt; return n

func _solid(par: Node3D, at: Vector3, s: Vector3) -> void:
	var b := StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0; var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = s; c.shape = x; b.position = at; b.add_child(c); par.add_child(b)

func _bell(t: Dictionary, i: int) -> void:
	var o := Node3D.new(); o.position = t.bell; o.rotation.y = t.yaw; add_child(o); var m := Mk.new(); var W := Color("7a5230")
	m.box(Vector3(0, 0.08, 0), Vector3(2.5, 0.16, 0.9), Color("8f97a8")); m.box(Vector3(0, 2.85, 0), Vector3(2.5, 0.22, 0.26), W); m.box(Vector3(0, 3.06, 0), Vector3(2.8, 0.1, 0.8), Color("d9483b"), 0.8)
	for s in [-1, 1]: m.box(Vector3(s * 1.0, 1.45, 0), Vector3(0.2, 2.7, 0.24), W); _solid(o, Vector3(s * 1.0, 1.45, 0), Vector3(0.24, 2.9, 0.3))
	_mesh(m, o); var piv := Node3D.new(); piv.position.y = 2.72; o.add_child(piv); m = Mk.new()
	m.cyl(Vector3(0, -0.1, 0), 0.06, 0.06, 0.24, Color("3a4152"), 6); m.cyl(Vector3(0, -0.3, 0), 0.34, 0.16, 0.26, GOLD, 14); m.cyl(Vector3(0, -0.62, 0), 0.42, 0.34, 0.4, GOLD, 14); m.cyl(Vector3(0, -0.88, 0), 0.56, 0.42, 0.14, GOLD.darkened(0.12), 14); m.ball(Vector3(0, -1.0, 0), Vector3.ONE * 0.12, Color("3a4152"), 8, 5)
	_mesh(m, piv); bells.append({"p": t.bell + Vector3.UP * 2.0, "node": piv, "a": 0.0, "w": 0.0, "note": pow(2.0, TUNE[i % TUNE.size()] / 12.0)})

func _ball(t: Dictionary) -> void:
	var b := CharacterBody3D.new(); b.collision_layer = 0; b.collision_mask = 1 | 8; b.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING; var c := CollisionShape3D.new(); var x := SphereShape3D.new(); x.radius = R; c.shape = x; b.add_child(c); add_child(b)
	var m := Mk.new(); m.ball(Vector3.ZERO, Vector3.ONE * R, Color("f6f7fb"), 16, 10); var g := (1.0 + sqrt(5.0)) * 0.5
	for i in [-1.0, 1.0]: for j in [-g, g]: for c0: Vector3 in [Vector3(0, i, j), Vector3(i, j, 0), Vector3(j, 0, i)]:      # the twelve black patches sit on the corners of an icosahedron
		var n := c0.normalized(); m.xf = Transform3D(Basis(Quaternion(Vector3.UP, n)), n * (R - 0.012)); m.cyl(Vector3.ZERO, 0.15, 0.13, 0.04, Color("23263a"), 5)
	balls.append({"body": b, "mesh": _mesh(m, self), "smooth": Smooth.new(), "home": t.ball + Vector3.UP * (R + 0.01), "v": Vector3.ZERO, "seq": 0, "own": 0, "awake": false, "still": 0.0, "idle": 0.0, "say": 0.0, "cd": 0.0, "off": Vector3.ZERO, "town": t.town})
	_put(balls[-1], balls[-1].home, Vector3.ZERO); balls[-1].awake = false

func _bench(t: Dictionary, i: int) -> void:
	var n := MeshInstance3D.new(); n.mesh = PropLib.build("bench"); n.material_override = World.I.prop_mat; n.position = t.bench; n.rotation.y = t.yaw; n.visibility_range_end = 150.0; add_child(n)
	_solid(n, Vector3(0, 0.25, 0), Vector3(1.8, 0.5, 0.5)); _solid(n, Vector3(0, 0.75, -0.25), Vector3(1.8, 0.5, 0.1)); benches.append({"key": Vector3i(OURS, i, 0), "xf": n.transform})

# ------------------------------------------------------------------ F
func offer(p: Player, d: float, near: Dictionary) -> Dictionary:
	## What there is to play with, if it is closer than d. Otherwise what was in reach already.
	if p.down or sitting.has(Net.my_id): return near
	var c := p.global_position
	for i in bells.size():
		var q: float = (bells[i].p - Vector3.UP * 2.0).distance_to(c); if q < minf(d, 2.6): d = q; near = {"toy": "bell", "i": i, "text": Loc.t("Ring the bell")}
		q = balls[i].body.position.distance_to(c + Vector3.UP * R); if q < minf(d, REACH): d = q; near = {"toy": "ball", "i": i, "text": Loc.t("Kick the ball")}
	for b in benches:
		if b.xf.origin.distance_squared_to(c) > REACH * REACH or not _whole(b.key): continue
		for s in 2:
			var q := _seat(b.xf, s).distance_to(c); if q < minf(d, REACH) and not _taken(b.key, s): d = q; near = {"toy": "bench", "key": b.key, "side": s, "text": Loc.t("Sit down")}
	return near

func use(near: Dictionary) -> bool:
	if sitting.has(Net.my_id) and near.is_empty() and not Waves.I.resting(): _leave(Game.player, true); return true
	match near.get("toy", ""):
		"bell": if absf(bells[near.i].w) < 5.0 or absf(bells[near.i].a) > 0.4: Net.cast_all("bell", [near.i])
		"ball": var p := Game.player; var u := p.look_dir(); _kick(near.i, Vector3(u.x, 0, u.z).normalized() * 17.0 + Vector3.UP * clampf(7.0 + u.y * 12.0, 2.0, 15.0), 1.0)
		"bench": sit(near.key, near.side)
		_: return false
	return true

func _on_bell(_f: int, a: Array) -> void:
	if a[0] >= bells.size(): return
	var b: Dictionary = bells[a[0]]; b.w += 7.0 if b.w >= 0.0 else -7.0; b.w = clampf(b.w, -9.0, 9.0)
	Sfx.at("bell", b.p, 0.0, b.note); Fx.shell(b.p, 3.0, Color(GOLD, 0.7), 0.6, true)

# ------------------------------------------------------------------ the ball
func _put(b: Dictionary, at: Vector3, v: Vector3) -> void: b.body.position = at; b.v = v; b.awake = true; b.still = 0.0; b.idle = 0.0

func _kick(i: int, v: Vector3, hard: float) -> void:
	## It is ours from here on, and the others hear about it.
	var b: Dictionary = balls[i]; b.seq += 1; b.own = Net.my_id; b.cd = 0.15; _put(b, b.body.position, v); _tell(i); _thump(b, hard)

func _thump(b: Dictionary, hard: float) -> void:
	Sfx.at("thud", b.body.position, lerpf(-18.0, -5.0, hard), 1.5); if hard > 0.6: Fx.smoke(b.body.position - Vector3.UP * R, Color(0.8, 0.77, 0.7), 4, 0.6, 0.6)

func _tell(i: int) -> void: var b: Dictionary = balls[i]; b.say = 0.3; Net.send_all("ball", [i, b.seq, b.own, b.body.position, b.v])

func _on_ball(_f: int, a: Array) -> void:      # town, how often it changed hands, who had it last, where, how fast
	if a[0] >= balls.size(): return
	var b: Dictionary = balls[a[0]]; if a[1] < b.seq or a[1] == b.seq and a[2] > b.own: return      # two kicked at once: everybody goes by the one with the lower number
	var new: bool = a[1] > b.seq or a[2] != b.own; var was: Vector3 = b.mesh.position; var idle: float = b.idle
	b.seq = a[1]; b.own = a[2]; _put(b, a[3], a[4]); b.off = was - a[3] if was.distance_to(a[3]) < 4.0 else Vector3.ZERO      # it slides to where it should be
	if new and a[4].length() > 1.0: _thump(b, clampf(a[4].length() / 16.0, 0.0, 1.0))
	if a[4] == Vector3.ZERO: b.awake = false; b.idle = idle

func _ours(b: Dictionary) -> bool: return b.own == Net.my_id or Net.is_host and b.own != 0 and not Net.peers.has(b.own)      # the host looks after what somebody left behind

func _physics_process(dt: float) -> void:
	if not Game.playing or Game.player == null: return
	for i in balls.size():
		var b: Dictionary = balls[i]; b.cd -= dt; _touch(i, b)
		if b.awake: _roll(b, dt)
		if not _ours(b): continue
		var at: Vector3 = b.body.position; var o: Vector2 = b.town.p; var away := at.distance_to(b.home) > 3.0
		b.idle = b.idle + dt if away and not b.awake and Game.players().all(func(p): return p.global_position.distance_to(at) > 12.0) else 0.0
		if Vector2(at.x, at.z).distance_to(o) > b.town.r + 30.0 or b.idle > LOST or World.I.lava(at.x, at.z, at.y) and at.y < Geo.LAVA_Y + 1.0: _home(i); continue
		if b.awake: b.say -= dt; if b.say <= 0.0: _tell(i)

func _home(i: int) -> void:
	var b: Dictionary = balls[i]; Fx.shell(b.body.position, 1.2, Color.WHITE, 0.3); b.seq += 1; b.own = Net.my_id; b.off = Vector3.ZERO; _put(b, b.home, Vector3.ZERO); b.awake = false; _tell(i); Fx.shell(b.home, 1.2, Color.WHITE, 0.3)

func _touch(i: int, b: Dictionary) -> void:
	## Run into it, dash through it, or let it bounce off your head.
	var p := Game.player; var at: Vector3 = b.body.position; var c := p.global_position
	if b.cd > 0.0 or p.down or absf(at.x - c.x) > 1.5 or absf(at.z - c.z) > 1.5 or sitting.has(Net.my_id): return
	var n := at - Vector3(c.x, clampf(at.y, c.y + 0.4, c.y + 1.4), c.z); if n.length() > R + 0.5 + minf(p.velocity.length() * 0.012, 0.35): return
	n = n.normalized() if n.length() > 0.01 else p.aim_flat(); var hit: float = (p.velocity - b.v).dot(n); if hit < 0.6: return
	var flat := Vector3(p.velocity.x, 0, p.velocity.z)
	if flat.length() > 2.0 and flat.normalized().dot(n) > 0.2: n = (n + flat.normalized() * 0.8).normalized()      # it goes where you run, or nobody could dribble
	var v: Vector3 = b.v + n * hit * (1.25 if p.dash_t <= 0.0 else 0.85); if flat.length() > 2.0: v.y += minf(hit * 0.16, 5.0)
	_kick(i, v.limit_length(34.0), clampf(hit / 22.0, 0.0, 1.0))

func _roll(b: Dictionary, dt: float) -> void:
	var body: CharacterBody3D = b.body; var v: Vector3 = b.v; var at := body.position; var floor_ := false
	if at.y < 0.3 and World.I.sea(at.x, at.z, at.y, 0.3): v.y += (0.1 - at.y) * 40.0 * dt; v *= exp(-dt * 1.6); floor_ = at.y > -0.4 and v.length() < 0.3      # it floats
	else: v.y -= G * dt
	var way := v * dt
	for k in 3:
		var h := body.move_and_collide(way); if h == null: break
		var n := h.get_normal(); var into := v.dot(n)
		if into < 0.0:
			v -= n * into * (1.62 if into < -1.6 else 1.0)
			if into < -2.5: Sfx.at("bounce", at, clampf(-24.0 - into * 0.9, -22.0, -8.0), 0.55)
		if n.y > 0.6: floor_ = true
		way = h.get_remainder().slide(n)
	if floor_: var f := Vector3(v.x, 0, v.z); var g := f.move_toward(Vector3.ZERO, 1.7 * dt) * exp(-dt * 0.3); v.x = g.x; v.z = g.z
	at = body.position; var low := World.I.height(at.x, at.z, at.y); if at.y < low - 1.0: body.position.y = low + R; v.y = 0.0      # it fell through
	b.v = v; b.still = b.still + dt if floor_ and v.length() < 0.3 else 0.0
	if b.still > 0.4: b.awake = false; b.v = Vector3.ZERO; if _ours(b): _tell(balls.find(b))

# ------------------------------------------------------------------ the benches
func _seat(xf: Transform3D, side: int, ahead := 0.04) -> Vector3: return xf * Vector3(-0.45 + 0.9 * side, 0.0, ahead)
func _find(key: Vector3i) -> Dictionary:
	for b in benches: if b.key == key: return b
	return {}
func _whole(key: Vector3i) -> bool: return key.x == OURS or not World.I.dead_props.has(World.I._pk(Vector2i(key.x, key.y), "bench", key.z))
func _taken(key: Vector3i, side: int) -> bool: return sitting.values().any(func(s): return s[0] == key and s[1] == side)

func sit(key: Vector3i, side: int) -> void: if not _taken(key, side) and _whole(key): Net.cast_all("sit", [key, side])

func _on_sit(from: int, a: Array) -> void:      # bench and side, or nothing to get up
	if a.is_empty(): sitting.erase(from); naps.erase(from); return
	var me: Array = sitting.get(Net.my_id, [])
	if from != Net.my_id and me == a:      # both at once: the lower number keeps the place
		if from > Net.my_id: return
		_leave(Game.player, true)
	sitting[from] = a; naps[from] = 0.0
	if from == Net.my_id: Sfx.play("land", -20.0, 1.3)

func _leave(p: Player, step: bool) -> void:
	var s: Array = sitting.get(Net.my_id, []); if s.is_empty(): return
	var b := _find(s[0]); Net.cast_all("sit", [])
	if step and not b.is_empty(): var q := _seat(b.xf, s[1], 0.95); q.y = maxf(World.I.height(q.x, q.z, q.y), b.xf.origin.y) + 0.05; p.global_position = q; p.velocity = Vector3.ZERO

func hold(p: Player) -> void:
	## You stay on the bench until you want to go, somebody hurts you or it breaks.
	if not sitting.has(Net.my_id): return
	var s: Array = sitting[Net.my_id]; var b := _find(s[0]); var at := _seat(b.xf, s[1])
	if naps[Net.my_id] > 0.1 and p.global_position.distance_to(at) > 1.5: _leave(p, false)      # already somewhere else
	elif p.down or p.dash_t > 0.0 or p.help_t > 0.0 or p.fire_t < 0.1 or p.hurt_t < 0.1 or p._wish().length() > 0.1 or p._key("jump") or not _whole(s[0]): _leave(p, true)
	else: p.global_position = at; p.velocity = Vector3.ZERO; p.coyote = 0.12

func facing(own: float) -> float:
	## Where you look with your body: ahead on a bench, or as you like.
	return _find(sitting[Net.my_id][0]).xf.basis.get_euler().y + PI if sitting.has(Net.my_id) else own

func _process(dt: float) -> void:
	for b in balls:
		var was: Vector3 = b.mesh.position; b.off *= exp(-dt * 9.0); b.mesh.position = b.smooth.at(b.body.position) + b.off
		var d: Vector3 = b.mesh.position - was; d.y = 0.0; if d.length() > 0.0005 and d.length() < 2.0: b.mesh.basis = (Basis(Vector3.UP.cross(d).normalized(), d.length() / R) * b.mesh.basis).orthonormalized()
	for b in bells:
		if b.a == 0.0 and b.w == 0.0: continue
		var h := minf(dt, 0.05); b.w += (-b.a * 34.0 - b.w * 0.8) * h; b.a += b.w * h; b.node.rotation.x = b.a; if absf(b.a) + absf(b.w) < 0.02: b.a = 0.0; b.w = 0.0; b.node.rotation.x = 0.0
	for p in Game.players():
		var on := sitting.has(p.pid); p.rig.seated = on; if not on: continue
		var t: float = naps.get(p.pid, 0.0); naps[p.pid] = t + dt; p.rig.nap = smoothstep(NAP, NAP + 3.0, t)
		if t > NAP + 2.0 and fmod(t, 2.4) < dt: Fx.word(p.global_position + Vector3.UP * 1.7, "z", Color("bfe4ff"))
