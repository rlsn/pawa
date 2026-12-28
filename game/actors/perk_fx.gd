class_name PerkFx
extends Node
## What the perks do in the world. One per player, owned by the local player's node. Only the owner's client
## deals damage; everyone else gets a short "pfx" note and plays the same effect without it.

const SHIELD_CD := 10.0
const DASH_R := 2.3            # how close to your dash a shot has to be to go back
const FROST_R := 7.0
const REPEL_R := 5.0
const CHARGE := 25.0           # metres of running per lightning
const NOT_FOR_INTERNS := ["blink", "tele", "drone", "swing", "whirl", "lunge", "slam", "again"] + Gags.HERE + Gags.SOLO + ["recall", "grapple"]

static var repel: Array = []   # everybody enemy shots bend away from

var P: Player
var shield_cd := 0.0
var letter_cd := 0.0
var frost_t := 0.0
var charge := 0.0
var trail := 0.0
var dash_at := -9.0
var rushed := {}               # who this dash has already run over
var casts := 0
var last_tree: Array = []      # what the intern copies
var intern_t := 0.0
var five_cd := 0.0
var plate := 0.0               # what is on its way to the others, as a part of a health bar
var plate_t := 0.0
var bursts: Array = []         # monsters that burst in the next step
var ghosts := {}               # peer id -> node
var chutes := {}

func _init(p: Player) -> void: P = p
func _ready() -> void: Net.on("pfx", _on_pfx)
func _exit_tree() -> void:
	repel = []
	for d in [ghosts, chutes]: for n in d.values(): n.queue_free()

func power() -> float: return Game.dmg_mult()
func _ctx(dm: float, auth: bool, src: Node3D) -> Dictionary: return Combat.world(Player.ctx([0, [], Vector3.ZERO, Vector3.ZERO, randi(), dm, 1.0, 1.0, 0.0, Game.stat("crit") if auth else 0.0], auth, src))

# ------------------------------------------------------------------ every tick
func step(dt: float) -> void:
	repel = Game.players().filter(func(p): return not p.down and Game.has_perk(p.pid, "space"))
	letter_cd -= dt; five_cd = maxf(five_cd - dt, 0.0); _serve(dt); _burst()
	if shield_cd > 0.0:
		shield_cd -= dt
		if shield_cd <= 0.0 and Game.has("block"): Fx.shell(P.center(), 1.5, Color("6ab8ff"), 0.35); Sfx.play("magic", -16.0, 1.4)
	if P.down: return
	var v := Vector2(P.velocity.x, P.velocity.z).length()
	if Game.has("chute") and not P.is_on_floor() and not P.swim: for p in Game.powers: p.mana = minf(p.mana + p.pot.regen * p.regen_mult * dt, p.pot.mana)
	if Game.has("frost"): _frost(dt)
	if Game.has("static"): _static(v * dt)
	if Game.has("hotshoe") and P.sprinting and P.is_on_floor():
		trail += v * dt
		if trail > 3.0: trail = 0.0; _fire_at(P.global_position, power(), true, P); Net.send_all("pfx", ["fire", P.global_position])
	if Game.has("intern"): _intern(dt)

func _frost(dt: float) -> void:
	frost_t -= dt
	if frost_t > 0.0: return
	frost_t = 0.7
	for e in Enemies.I.list:
		if not e.dead and e.center().distance_to(P.center()) < FROST_R + e.rad: Combat.I.hits.append([e.eid, 0.4, Mods.ICE, Vector3.ZERO, 0])

func _static(d: float) -> void:
	charge = minf(charge + d, CHARGE)
	if charge < CHARGE: return
	var seen := {}; var to := []; var from := P.center()
	for i in 3:
		var e := Combat.I.nearest(from, 16.0 if i == 0 else 9.0, 0, seen)
		if e == null: break
		seen[e.eid] = true; from = e.center(); to.append(from); Combat.I.raw_damage(e, 32.0 * power(), Mods.ZAP, Vector3.ZERO, from, _ctx(1.0, true, P))
	if to.is_empty(): return      # keep it until there is somebody to share it with
	charge = 0.0; _bolts(P.center(), to); Net.send_all("pfx", ["bolt", P.center(), to])

func _bolts(from: Vector3, to: Array) -> void:
	Sfx.at("zap", from, -5.0)
	for q in to: Fx.bolt(from, q, Color("b7a0ff"), 0.3); Fx.sparks(q, Color("b7a0ff"), 8, 8.0); from = q

func _fire_at(at: Vector3, dm: float, auth: bool, src: Node3D) -> void: Combat.I.add_zone("fire", at, 1.7, 3.0, 9.0 * dm, 0, _ctx(dm, auth, src))

# ------------------------------------------------------------------ shooting
func shot(tree: Array, pr: Array, af: Dictionary) -> void:
	## Called for every cast of a power.
	last_tree = tree; casts += 1
	if not Game.has("bogo") or casts % 3 != 0: return
	var two := pr.duplicate(); two[3] = (pr[3] as Vector3).rotated(Vector3.UP, deg_to_rad(4.0 if casts % 2 else -4.0)); two[4] = randi()
	P.send(two, af); Fx.shell(pr[2], 0.7, Kit.SUN, 0.2)

func _intern(dt: float) -> void:
	intern_t -= dt
	if intern_t > 0.0 or last_tree.is_empty() or P.fire_t > 1.2 or not ghosts.has(P.pid): return
	var at: Vector3 = ghosts[P.pid].global_position; var e := Combat.I.nearest(at, 40.0, 0, {})
	if e == null or not Combat.I._ray(at, e.center(), 1).is_empty(): return
	var one: Array = last_tree[1].filter(func(q): var d := Mods.at(q[0]); return d.type == Mods.T.PROJ and not d.kind in NOT_FOR_INTERNS)
	if one.is_empty(): return
	intern_t = 0.8; var q: Array = one[randi() % one.size()]
	P.send([2, [Power.mods_of(last_tree, q), [[q[0], 0, 0.0, null]], []], at, (e.center() - at).normalized(), randi(), Game.dmg_mult() * 0.5, 1.0, 1.0, 0.0, Game.stat("crit")], {})
	Sfx.at("shoot", at, -14.0, 1.3)

# ------------------------------------------------------------------ moving
func dash_start() -> void: rushed = {}; dash_at = Fx.I.now

func dashed(a: Vector3, b: Vector3) -> void:
	## You just dashed from a to b.
	if Game.has("refund"):
		var n := _send_back(a, b, power(), true, P)
		if n > 0: Net.send_all("pfx", ["back", a, b]); Fx.I.add_shake(0.12); Fx.word(b + Vector3.UP * 1.4, Loc.t("Returned!"), Kit.SUN, true)
	if Game.has("five") and five_cd <= 0.0: _five(a, b)
	if not Game.has("rush"): return
	for e in Enemies.I.list:
		if e.dead or rushed.has(e.eid): continue
		var q := Geometry3D.get_closest_point_to_segment(e.center(), a, b)
		if Vector2(q.x - e.center().x, q.z - e.center().z).length() > e.rad + 1.0 or absf(q.y - e.center().y) > e.half + 1.1: continue
		rushed[e.eid] = true; Combat.I.raw_damage(e, 38.0 * power(), 0, (P.dash_dir + Vector3.UP * 0.4) * 13.0, q, _ctx(1.0, true, P))
		Fx.sparks(q, Color("ffd23f"), 12, 11.0); Sfx.at("land", q, -4.0); Fx.I.add_shake(0.14)

func _send_back(a: Vector3, b: Vector3, dm: float, auth: bool, src: Node3D) -> int:
	var z := Combat.Zone.new(); z.c = _ctx(1.0, auth, src); var n := 0
	for p in Combat.I.projs:
		if p.dead or p.c.team != 1 or p.pos.distance_to(Geometry3D.get_closest_point_to_segment(p.pos, a, b)) > DASH_R + p.r: continue
		Combat.I._bounce_back(p, z); p.dmg *= 1.5 * dm; p.xd *= 1.5 * dm; n += 1
	return n

func landed(v: float) -> void:
	if not Game.has("landing") or v > -16.0 or P.down: return
	var k := clampf((-v - 16.0) / 40.0, 0.0, 1.0); blast(P.global_position + Vector3.UP * 0.4, 4.0 + 5.0 * k, (24.0 + 110.0 * k) * power(), 0, 9.0 + 9.0 * k)
	Fx.shell(P.global_position, 4.0 + 5.0 * k, Color.WHITE, 0.35, true); Fx.I.add_shake(0.15 + 0.4 * k)

func blink_to(d: Vector3) -> Vector3:
	## The farthest free spot along the dash, walls or not. Vector3.INF when there is none.
	var a := P.global_position; var sp := Combat.I.space; var c := CapsuleShape3D.new(); c.radius = 0.4; c.height = 1.7
	for k in range(11, 1, -1):
		var q := a + d * k; var g := World.I.height(q.x, q.z, q.y); q.y = maxf(q.y, g + 0.05)
		var h := Combat.I._ray(q + Vector3.UP * 2.6, q + Vector3.DOWN * 0.2, 1 | 8)
		if h: q.y = h.position.y + 0.05
		if World.I.blocked(q.x, q.z, q.y) and q.y < g + 2.5: continue
		if not Realms.inside(q) or Realms.walled(a, q): continue
		var s := PhysicsShapeQueryParameters3D.new(); s.shape = c; s.collision_mask = 1 | 8; s.transform = Transform3D(Basis(), q + Vector3.UP * 0.95)
		if sp.intersect_shape(s, 1).is_empty(): return q
	return Vector3.INF

# ------------------------------------------------------------------ being hit
func blocks() -> bool:
	if not Game.has("block") or shield_cd > 0.0: return false
	shield_cd = SHIELD_CD; P.iframe = 0.35; Fx.shell(P.center(), 2.2, Color("6ab8ff"), 0.4); Fx.sparks(P.center(), Color("bfe4ff"), 16, 9.0); Sfx.play("bounce", -2.0); Fx.word(P.center() + Vector3.UP * 1.3, Loc.t("Blocked"), Color("6ab8ff"), true); return true

var shock_t := 0.0; var sip_t := 0.0
func shocked() -> void:
	## Rubber Soles: lightning is a refill.
	if not Game.has("soles") or shock_t > Fx.I.now: return
	shock_t = Fx.I.now + 0.4
	for p in Game.powers: p.mana = minf(p.mana + p.pot.mana * 0.4, p.pot.mana)
	Fx.shell(P.center(), 1.8, Color("b7a0ff"), 0.3); Fx.sparks(P.center(), Color("b7a0ff"), 12, 7.0); Sfx.play("zap", -12.0, 1.4)

var _told := -9.0
func immune(el: int, dmg: float, dot: bool) -> bool:
	if el & Mods.ZAP and Game.has("soles"):
		if dmg > 0.0 and not dot: shocked()
	elif el & Mods.TOX and Game.has("shots"):
		P.tox = 0.0
		if dmg > 0.0 and (dot or sip_t <= Fx.I.now): P.heal(dmg * 0.5, not dot); if not dot: sip_t = Fx.I.now + 0.12      # a volley is one sip
	elif el & Mods.FIRE and Game.has("spf"): P.burn = 0.0
	else: return false
	if not dot and Fx.I.now - _told > 1.0: _told = Fx.I.now; Fx.word(P.center() + Vector3.UP * 1.3, Loc.t("Immune"), Color("bfe4ff"))
	return true

func pays(dmg: float) -> float:
	## Copay: coins cover up to half of it. Returns what is left for you.
	if not Game.has("copay"): return dmg
	var n := mini(Game.gold, ceili(dmg)); if n <= 0: return dmg
	Game.gold -= n; Game.changed.emit(); Fx.number(P.center() + Vector3.UP, n, Color("ffc93d"), false, Kit.num(-n)); Sfx.play("coin", -10.0, 0.8); return dmg - n * 0.5

func was_hit() -> void:
	if not Game.has("letter") or letter_cd > 0.0: return
	letter_cd = 1.0; var i: int = Mods.get_mod("spark").i; var l := []; var form := []
	for k in 8: l.append([i, 0, 0.0, null]); form.append(k * 45.0)
	P.send([2, [{"home": 9.0, "size": 1.3, "lmul": 3.0}, l, form], P.center(), (P.aim_flat() + Vector3.UP * 0.12).normalized(), randi(), 2.2 * power(), 0.45, 1.0, 0.0, Game.stat("crit")], {}, true)
	Sfx.play("shoot", -4.0, 0.7)

# ------------------------------------------------------------------ with somebody else
func _five(a: Vector3, b: Vector3) -> void:
	for p in Team.mates():
		if not p.visible or p.center().distance_to(Geometry3D.get_closest_point_to_segment(p.center(), a, b)) > Team.FIVE_R: continue
		five_cd = Team.FIVE_CD; Net.send_all("pfx", ["five", p.pid, p.center()]); _clap(p.center(), true); return

func _clap(at: Vector3, me: bool) -> void:
	Fx.shell(at, 2.6, Team.C, 0.35); Fx.sparks(at + Vector3.UP * 0.6, Kit.SUN, 22, 10.0); Fx.light(at, Kit.SUN, 2.5, 8.0, 0.3); Sfx.at("smack", at, -1.0, 1.5); Sfx.at("magic", at, -9.0, 1.5)
	Fx.word(at + Vector3.UP * 1.5, Loc.t("High five!"), Kit.SUN, true)
	if me: Game.buff.five = Game.BUFF_T.five; Game.recompute(); Fx.I.add_shake(0.12)

func meal(v: float) -> void:
	## Something heals you: put half of it aside for the others.
	if v > 0.0 and Game.has("potluck") and not Team.alone(): plate += v / P.max_hp * 0.5

func _serve(dt: float) -> void:
	plate_t -= dt; if plate <= 0.004 or plate_t > 0.0: return
	plate_t = 0.5; var q := minf(plate, 1.0); plate = 0.0
	for p in Team.mates(): if p.center().distance_to(P.center()) < Team.NEAR and p.hp < p.max_hp: Net.send_to(p.pid, "pfx", ["meal", q]); _dish(P.center(), p.center())

func _dish(a: Vector3, b: Vector3) -> void: for i in 6: var o := Fx.rv() * 0.3; Fx.p(a + o, (b - a) / 0.45, Color("7dff9a"), 0.45, 0.2, 0.05)

func react(e: Enemy, dmg: float) -> void:
	## Two elements of two people. Fast shots add up until it is ready to burst again, so they get as much out of it as slow ones.
	e.burst += dmg * 0.5
	if Fx.I.now - e.burst_t > 0.8: e.burst_t = Fx.I.now; bursts.append(e)

func _burst() -> void:
	var l := bursts; bursts = []
	for e in l:
		if not is_instance_valid(e): continue
		var at: Vector3 = e.center(); var v: float = e.burst; e.burst = 0.0; blast(at, Team.BURST_R + e.rad, v, 0, 5.0, Color("d9b8ff"), {}); Fx.shell(at, Team.BURST_R * 0.8, Team.C, 0.3)

func shared(e: Enemy, by: int) -> void:
	## Somebody got a kill. If it was one of us and one of us has a Shared Budget, everybody near gets something.
	if by <= 0 or Team.alone() or P.down: return
	for p in Game.players(): if Game.has_perk(p.pid, "budget") and p.global_position.distance_to(P.global_position) < 40.0:
		for w in Game.powers: w.mana = minf(w.mana + w.pot.mana * 0.15, w.pot.mana)
		if by != P.pid and Fx.I.now - fed_t > 0.25 and e.center().distance_to(P.center()) < 60.0: fed_t = Fx.I.now; for i in 5: Fx.p(e.center() + Fx.rv() * 0.4, (P.center() - e.center()) / 0.4, Kit.ICE, 0.4, 0.18, 0.05)
		return
var fed_t := -9.0

# ------------------------------------------------------------------ killing
func killed(e: Enemy) -> void:
	if Game.has("commis"):
		for p in Game.powers: p.mana = minf(p.mana + p.pot.mana * 0.25, p.pot.mana); p.wait_rech = 0.0
	if Game.has("rush") and Fx.I.now - dash_at < 1.0: P.dashes = minf(P.dashes + 1.0, 2.0 + Game.stat("dashes"))
	if Game.has("sever"): blast(e.center(), 4.0 + e.rad, (20.0 + minf(e.maxhp / e.tough, 800.0) * 0.3) * Game.dmg_mult(), 0, 7.0, e.rig.glow)

func airborne() -> bool: return not P.is_on_floor() and not P.swim and not P.down

func blast(at: Vector3, r: float, dmg: float, el: int, kb: float, col := Color("ffd9a0"), more := {"world": 1.0}) -> void:
	## Like Combat.explode, but it never throws you around. more: without a world in it the damage is as it is, and does not grow with how tough they are.
	Net.send_all("pfx", ["blast", at, r, el, col]); _boom(at, r, el, col); var c := _ctx(1.0, true, P); if not more.has("world"): c.erase("world")
	for e in Enemies.I.list:
		var o: Vector3 = e.center() - at; var d := maxf(o.length() - e.rad, 0.0)
		if not e.dead and d < r: Combat.I.raw_damage(e, dmg * lerpf(1.0, 0.5, d / r), el, (o.normalized() + Vector3.UP * 0.5) * kb, e.center(), c)
	World.I.blast_props(at, r * 0.7, dmg)

func _boom(at: Vector3, r: float, el: int, col: Color) -> void: Fx.boom(at, r, el, col); Sfx.at("boom", at, clampf(-9.0 + r * 0.6, -8.0, 0.0))

func _on_pfx(f: int, a: Array) -> void:
	var q: Node3D = Game.puppets.get(f)
	if q == null: return
	match a[0]:
		"blast": _boom(a[1], a[2], a[3], a[4])
		"bolt": _bolts(a[1], a[2])
		"fire": _fire_at(a[1], 1.0, false, q)
		"back": _send_back(a[1], a[2], 1.0, false, q)
		"five": _clap(a[2], int(a[1]) == P.pid)
		"meal": P.heal(clampf(float(a[1]), 0.0, 1.0) * P.max_hp, true, false); _dish(q.center(), P.center())

# ------------------------------------------------------------------ what you see, on every player who has them
func _process(dt: float) -> void:
	if not Game.playing: return
	var all := Game.players(); var ids := {}
	for p in all:
		ids[p.pid] = true; var c: Vector3 = p.center()
		if Game.has_perk(p.pid, "intern") and not p.down:
			if not ghosts.has(p.pid): ghosts[p.pid] = _ghost(); ghosts[p.pid].global_position = c
			var g: Node3D = ghosts[p.pid]; var b := Basis(Vector3.UP, p.rig.rotation.y); var to := c + b * Vector3(-1.1, 0.95 + sin(Fx.I.now * 2.3 + p.pid) * 0.16, 0.7)
			g.global_position = to if g.global_position.distance_to(to) > 18.0 else g.global_position.lerp(to, 1.0 - exp(-dt * 6.0)); g.rotation.y = lerp_angle(g.rotation.y, p.rig.rotation.y, 1.0 - exp(-dt * 6.0))
		else: _drop(ghosts, p.pid)
		if p.gliding:
			if not chutes.has(p.pid): chutes[p.pid] = _chute()
			var u: Node3D = chutes[p.pid]; u.global_position = p.global_position; u.rotation = Vector3(sin(Fx.I.now * 1.8) * 0.07, p.rig.rotation.y, cos(Fx.I.now * 1.4) * 0.07); u.scale = u.scale.lerp(Vector3.ONE, 1.0 - exp(-dt * 14.0))
		else: _drop(chutes, p.pid)
		if Game.has_perk(p.pid, "frost") and randf() < dt * 40.0:
			var a := randf() * TAU; var r := FROST_R * sqrt(randf()); Fx.p(p.global_position + Vector3(cos(a) * r, randf_range(0.2, 1.8), sin(a) * r), Vector3(-sin(a), 0.2, cos(a)) * 1.6, Color(0.75, 0.94, 1.0, 0.75), 0.9, 0.11, 0.02)
	for d in [ghosts, chutes]: for k in d.keys(): if not ids.has(k): _drop(d, k)

func _drop(d: Dictionary, k: int) -> void: if d.has(k): d[k].queue_free(); d.erase(k)

static func _model(m: Mk, glow: Color) -> Node3D:
	var n := MeshInstance3D.new(); n.mesh = m.mesh(); var t := ShaderMaterial.new(); t.shader = load("res://shaders/actor.gdshader"); t.set_shader_parameter("glow_col", glow); n.material_override = t; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return n

static func ghost_mesh() -> Mk:
	## A small office ghost with a lanyard. Glows faintly, faces -z.
	var m := Mk.new(); var W := Color("b9c6ee"); m.ball(Vector3(0, 0.16, 0), Vector3(0.27, 0.27, 0.27), W, 10, 7); m.cyl(Vector3(0, -0.08, 0), 0.31, 0.27, 0.46, W, 10)
	for k in 5: var a := k * TAU / 5; m.ball(Vector3(cos(a) * 0.2, -0.32, sin(a) * 0.2), Vector3(0.11, 0.13, 0.11), W, 6, 4)
	for s in [-1, 1]: m.ball(Vector3(s * 0.1, 0.18, -0.235), Vector3(0.045, 0.075, 0.04), Color("2a2440"), 6, 4)
	m.box(Vector3(0, -0.1, -0.31), Vector3(0.13, 0.17, 0.03), Color("ff3d9a")); m.box(Vector3(0, -0.08, -0.33), Vector3(0.08, 0.05, 0.02), Color(1, 1, 1, 0)); return m

func _ghost() -> Node3D: var n := _model(ghost_mesh(), Color("9fd8ff")); n.scale = Vector3.ONE * 0.8; P.get_parent().add_child(n); return n
func _chute() -> Node3D:
	var m := Mk.new(); var n := 10; var cols := [Color("ffc93d"), Color("fff0b8")]
	for k in n:      # a scalloped canopy, seen from both sides
		var a := k * TAU / n; var b := (k + 1) * TAU / n; var t := Vector3(0, 3.3, 0); var p := Vector3(cos(a) * 0.62, 3.14, sin(a) * 0.62); var q := Vector3(cos(b) * 0.62, 3.14, sin(b) * 0.62); var r := Vector3(cos(a) * 1.1, 2.72, sin(a) * 1.1); var s := Vector3(cos(b) * 1.1, 2.72, sin(b) * 1.1); var c: Color = cols[k % 2]
		m.tri(t, p, q, c); m.tri(t, q, p, c); m.quad(p, r, s, q, c); m.quad(q, s, r, p, c.darkened(0.15))
		if k % 2 == 0: var o := Vector3(cos(a) * 0.2, 1.5, sin(a) * 0.12); var w := Vector3(0.012, 0, 0.012); m.quad(o - w, r - w, r + w, o + w, Color("e8ecf4")); m.quad(o + w, r + w, r - w, o - w, Color("e8ecf4"))
	var e := _model(m, Color("ffc93d")); e.scale = Vector3.ONE * 0.2; P.get_parent().add_child(e); return e
