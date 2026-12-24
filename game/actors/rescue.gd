class_name Rescue
## A friend kneels down beside you and gets you back on your feet. Everybody draws it for themselves from who is down and
## who says they are helping, so nothing here needs a message of its own.
const T := 1.6                 # how long it takes
const REACH := 3.2
const C := Color("8dffb0")

static func target(who: Node3D) -> Node3D:
	## The one this player is kneeling beside.
	var best: Node3D = null; var d := REACH + 1.0
	for p in Game.players():
		if p == who or not p.down: continue
		var q: float = p.global_position.distance_to(who.global_position); if q < d: d = q; best = p
	return best

static func helper(who: Node3D) -> Node3D:
	## Whoever is furthest along with getting this one up.
	var best: Node3D = null
	for p in Game.players():
		if p != who and p.help_t > 0.0 and not p.down and (best == null or p.help_t > best.help_t) and target(p) == who: best = p
	return best

static func lie(who: Node3D, dt: float) -> float:
	## Drawn at the one who is down. Returns how far along it is, 0 to 1.
	var h := helper(who); var r: Rig = who.rig; r.helped = move_toward(r.helped, clampf(h.help_t / T, 0.0, 1.0) if h else 0.0, dt * 3.0); var k := r.helped
	r.rotation.x = lerpf(r.rotation.x, -PI * 0.5 + 0.35 * k + (0.07 * sin(Fx.I.now * 11.0) if h else 0.0), 1.0 - exp(-dt * 9.0)); r.position.y += 0.25
	r.fx(0.0, Color(C, 0.75 * k))
	if h == null: return k
	var o: Vector3 = who.global_position + Vector3.UP * 0.12; var a := randf() * maxf(k, 0.03) * TAU      # a ring that closes as it goes on
	for i in 2: Fx.p(o + Vector3(sin(a), 0, cos(a)) * 1.25, Vector3(0, 0.5, 0), C, 0.35, 0.13, 0.05); a = k * TAU
	if randf() < dt * 26.0: var from: Vector3 = h.center() - h.rig.global_basis.z * 0.55 + Fx.rv() * 0.15; var to: Vector3 = who.global_position + Vector3.UP * 0.4 + Fx.rv() * 0.3; Fx.p(from, (to - from) / 0.35, C, 0.35, 0.12, 0.04)
	return k

static func up(who: Node3D) -> void:
	## Back on your feet.
	var r: Rig = who.rig; r.rise = 1.0; r.helped = 0.0; r.fx(0.0, Color(0, 0, 0, 0)); var o: Vector3 = who.center()
	Fx.shell(o, 3.0, C, 0.5); Fx.shell(who.global_position + Vector3.UP * 0.2, 3.4, C, 0.5, true); Fx.light(o, C, 2.0, 8.0, 0.4); Fx.sparks(o, C, 16, 7.0, 0.6, 0.14, Vector3.UP * 0.8)
