class_name Rescue
## A friend dances beside you until you are back on your feet. Everybody draws it for themselves from who is down and
## who says they are helping, so nothing here needs a message of its own.
const T := 1.6                 # how long it takes
const REACH := 3.2
const C := Color("8dffb0")

static func target(who: Node3D) -> Node3D:
	## The one this player is dancing for.
	var best: Node3D = null; var d := Team.aid_r(who) + 1.0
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
	## Drawn at the one who is down. Returns how far along it is, 0 to 1. The bar for it is on the screen of the two it is about (Hud), not here.
	var h := helper(who); var r: Rig = who.rig; r.helped = move_toward(r.helped, clampf(h.help_t / Team.aid_t(h), 0.0, 1.0) if h else 0.0, dt * (3.0 if h == null or not Game.has_perk(h.pid, "aid") else 9.0)); var k := r.helped
	var hit := r.tumble(dt, Vector2(who.velocity.x, who.velocity.z).length()); r.rotation.x = r.tum + 0.35 * k + (0.1 * sin(Fx.I.now * 11.0) if h else 0.0); r.rotation.z = 0.16 * sin(r.tum * 0.5) * r.tuck
	r.rest((0.75 * r.tuck if r.swim and not r.under else 0.0) + (0.22 * absf(sin(Fx.I.now * 11.0)) if h else 0.0));      # hopping to the beat
	r.fx(0.0, Color(C, 0.75 * k))
	if hit > 0: _flop(who, hit)
	if r.dizzy > 0.0 and r.tuck < 0.5: _stars(r)
	if h == null: return k
	if randf() < dt * 26.0: var from: Vector3 = h.center() - h.rig.global_basis.z * 0.55 + Fx.rv() * 0.15; var to: Vector3 = who.global_position + Vector3.UP * 0.4 + Fx.rv() * 0.3; Fx.p(from, (to - from) / 0.35, C, 0.35, 0.12, 0.04)
	return k

static func _flop(who: Node3D, how: int) -> void:
	var o: Vector3 = who.global_position + Vector3.UP * 0.1
	if who.rig.swim: Sfx.at("splash", o, -20.0, 1.3); return
	Sfx.at("land", o, -12.0, 1.35 if how == 1 else 1.05); Fx.smoke(o, Color(0.8, 0.77, 0.7), 4, 0.7, 0.4)

static func _stars(r: Rig) -> void:
	## Three of them, round and round, until your head is clear again.
	var o: Vector3 = r.parts.head.global_position + Vector3.UP * 0.55; var s := minf(r.dizzy, 1.0)
	for i in 3: var a := Fx.I.now * 5.0 + i * TAU / 3.0; Fx.p(o + Vector3(cos(a) * 0.42, sin(a * 2.0) * 0.05, sin(a) * 0.42), Vector3.ZERO, Color(1.0, 0.85, 0.25, s), 0.16, 0.2 * s, 0.05)

static func up(who: Node3D) -> void:
	## Back on your feet.
	var r: Rig = who.rig; r.rise = 1.0; r.helped = 0.0; r.tum = 0.0; r.tumv = 0.0; r.tuck = 0.0; r.dizzy = 0.0; r.fx(0.0, Color(0, 0, 0, 0)); var o: Vector3 = who.center()
	Fx.shell(o, 3.0, C, 0.5); Fx.shell(who.global_position + Vector3.UP * 0.2, 3.4, C, 0.5, true); Fx.light(o, C, 2.0, 8.0, 0.4); Fx.sparks(o, C, 16, 7.0, 0.6, 0.14, Vector3.UP * 0.8)
