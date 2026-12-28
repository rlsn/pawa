class_name Melee
extends Node3D
## Close combat. A swing is a projectile that never leaves your hand: it hits everybody in an arc at once, and from
## there on triggers, modifiers and copies treat it like any other shot. Cast by a trigger it swings where the trigger went off.
##   swing  an arc in front of you          whirl  all the way round, four times
##   lunge  you rush forward, it comes along slam  you drop, and it goes off when you land
const KINDS := ["swing", "whirl", "lunge", "slam"]
const NEAR := 5.0              # "within 5 m of you"
const STAMPS := Mods.STAMPS
const STAMP := Mods.STAMP
const STAMP_T := Mods.STAMP_T
const GREASE := Mods.GREASE
const GUARD_T := 2.0
const RUSH := 33.0             # as fast as a dash
const CLOSER := 3.2            # metres beyond its reach from which a swing still takes you there
const LATE := 0.17             # seconds it waits for that. It lands the moment you arrive
const AIM := 50.0              # degrees around the crosshair in which it looks for somebody
static var I: Melee
var mesh: ArrayMesh
var arcs: Array = []           # {n, t, life, src, off}
var flip := 1.0

func _init() -> void:
	I = self; const N := 28; var v := PackedVector3Array(); var uv := PackedVector2Array(); var ix := PackedInt32Array()
	for k in N + 1:
		for j in 2: v.append(Vector3.ZERO); uv.append(Vector2(float(k) / N, j))
		if k < N: var q := k * 2; ix.append_array([q, q + 1, q + 2, q + 1, q + 3, q + 2])
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_INDEX] = ix
	mesh = ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)

static func swings(d: Dictionary) -> bool: return d.get("kind", "") in KINDS
static func reach(p: Combat.Proj) -> float: return p.d.reach * p.size * (1.0 + p.m.get("reach", 0.0))

# ------------------------------------------------------------------ what a swing does
static func begin(p: Combat.Proj, dir: Vector3, depth: int) -> void:
	var c := p.c; p.held = depth == 0 and is_instance_valid(c.src); p.dirv = dir
	if p.held: p.pos = c.src.center() + Vector3.UP * 0.2
	p.org = p.pos; p.ppos = p.pos; p.vel = dir * (Vector3(c.src.velocity).length() if p.held and "velocity" in c.src else 0.0)      # a Speeding Ticket counts how fast you run
	match p.d.kind:
		"swing":
			p.life = 0.22; if p.d.has("stays") or not _close_in(p): _hit(p, p.dirv, p.d.cone, true)
			if p.d.get("parry", false): _parry(p)
			if p.waits or p.d.get("parry", false): Combat.I._add(p)
		"whirl": p.life = p.d.get("dur", 0.6); p.tick = 0.0; _close_in(p); p.waits = false; Combat.I._add(p); step(p, 0.0)
		"lunge":
			p.life = p.d.get("dur", 0.27); p.vel = dir * RUSH; if p.d.has("ride"): var fl := Vector3(dir.x, 0.0, dir.z).normalized() * 6.0; p.dmg *= 1.0 + clampf((World.I.height(p.pos.x, p.pos.z, p.pos.y) - World.I.height(p.pos.x + fl.x, p.pos.z + fl.z, p.pos.y)) * 0.27, 0.0, 0.8)      # downhill
			p.r = reach(p); Combat.I._add(p); I.arc(p, dir, 1.3, 2.6, p.life)
			if p.held and c.auth and c.team == 0: Game.player.lunge(dir, p.life)
		"slam": p.life = 3.0; Combat.I._add(p)

static func _close_in(p: Combat.Proj) -> bool:
	## Finds whoever you swing at, turns the swing to them, and takes you there if they are a little too far away. True: the swing waits until you have arrived.
	p.waits = false; var c := p.c; if not p.held or c.team != 0: return false
	var r := reach(p); var best := 1e9; var on: Enemy; var gap := 0.0; var f := Vector3(p.dirv.x, 0.0, p.dirv.z).normalized()
	for e: Enemy in Enemies.I.list:
		if e.dead or absf(e.center().y - p.pos.y) * 0.6 - e.rad > r: continue
		var o := e.center() - p.pos; o.y *= 0.6; var g := o.length() - e.rad; if g > r + CLOSER: continue
		var a := rad_to_deg(f.angle_to(Vector3(o.x, 0.0, o.z))) if g > 0.7 else 0.0; if a > AIM: continue
		var s := g + a * 0.06
		if s < best and Combat.I._ray(p.pos, e.center(), 1).is_empty(): best = s; on = e; gap = g
	if on == null: return false
	p.dirv = (on.center() - p.pos).normalized()
	var goes: bool = not c.src is Player or gap > r * 0.7 and c.src.step_in(on, gap - r * 0.6)
	if gap < r * 0.95 or not goes: return false
	p.mark = on; p.waits = true; return true

static func _arm(p: Combat.Proj, u: float) -> void:
	## Where the swing of the hand is: 1 drawn back, 0 through.
	var i: int = p.c.get("i", 0); var n := "l" if i == 0 else "r"; var r: Rig = p.c.src.rig if p.held and "rig" in p.c.src else null
	if r and i < 2 and r.tool.has(n): r.tool[n][3] = u

static func step(p: Combat.Proj, dt: float) -> void:
	var c := p.c; var C := Combat.I; if p.held and not is_instance_valid(c.src): p.dead = true; return
	match p.d.kind:
		"swing":
			p.pos = c.src.center() + Vector3.UP * 0.2 if p.held else p.pos
			if p.waits:      # whoever it was for may be gone by now, then it is for whoever is left
				var there: bool = is_instance_valid(p.mark) and not p.mark.dead; if there: p.dirv = (p.mark.center() - p.pos).normalized()
				if there and p.age < LATE and not _within(p.mark.center(), p.mark.rad, p.pos, p.dirv, reach(p) * 0.75, 360.0): _arm(p, 1.0); return
				p.waits = false; p.age = 0.0; _hit(p, p.dirv, p.d.cone, true)
			if p.age >= p.life or not p.d.get("parry", false): p.dead = true
			else: _parry(p)
		"whirl":
			if p.held: p.pos = c.src.center()
			p.tick -= dt
			if p.d.has("beat"):      # so many of them that they come in handfuls
				if p.held and Gags.mine(c): p.dirv = Gags.face(c.src, p.pos)
				var due := mini(int(p.age / p.d.beat) + 1, int(p.d.hits)); if p.tick <= 0.0 or p.age >= p.life: p.tick += 0.05; while p.burst < due: p.burst += 1; _hit(p, p.dirv, p.d.cone, not p.back)
				if p.age >= p.life: var was := p.dmg; var kb := p.kb; p.dmg = p.d.last * p.dmg / p.d.d; p.kb = 16.0; _hit(p, p.dirv, p.d.cone, false); p.dmg = was; p.kb = kb
			elif p.tick <= 0.0: p.tick += 0.155; _hit(p, p.dirv, 360.0, not p.back)
			if p.age >= p.life:
				p.dead = true
				if p.trig in [Mods.TRIG_TIMER, Mods.TRIG_DEATH, Mods.TRIG_DRIP]: C._trigger(p, p.pos, p.dirv)
		"lunge":
			if p.age >= p.life: C._finish(p, Vector3.UP, null); return
			if p.trig == Mods.TRIG_TIMER and p.age >= p.tt: C._trigger(p, p.pos, p.dirv)
			p.pos = c.src.center() + p.dirv * 0.9 if p.held else p.pos + p.vel * dt
			Fx.p(p.pos + Fx.rv() * 0.6, -p.dirv * 5.0, p.col, 0.25, 0.3, 0.02, 0.0, 2.0)
			var h := C._ray(p.ppos, p.pos + p.dirv * 0.6, 8)
			if h and c.auth and h.collider.has_meta("props"): World.I.hit_prop(h.collider, h.shape, p.dmg)
			_sweep_alpacas(p, p.dirv, p.r, 360.0)
			C._touch(p, p.ppos, p.pos)
		"slam":
			var down := true
			if p.held:
				p.pos = c.src.center(); p.org.y = maxf(p.org.y, p.pos.y)
				if c.src is Player:
					down = c.src.is_on_floor() or c.src.swim or c.src.down
					if not down: c.src.dash_t = 0.0; c.src.velocity.y = minf(c.src.velocity.y, -42.0)
				elif c.src is Puppet: down = c.src.ground
			if (down and p.age > 0.11) or p.age >= p.life:
				var k := clampf((p.org.y - p.pos.y) / 12.0, 0.0, 2.0); var f := Vector3(p.dirv.x, 0.0, p.dirv.z).normalized()
				p.pos = C._floor(p.pos + f * (1.6 if p.held else 0.0)) + Vector3.UP * 0.3; p.xd *= 1.0 + k; p.xr *= (1.0 + p.m.get("reach", 0.0)) * (1.0 + 0.2 * k); p.dirv = f if p.held else Vector3.UP
				Fx.debris(p.pos, Color("8a7a66"), 8 + int(6 * k), 9.0 + 4.0 * k); Fx.shell(p.pos, p.xr, p.col, 0.35, true)
				if c.auth and c.team == 0:
					Fx.I.add_shake(0.25 + 0.2 * k)
					if C.nearest(p.pos, p.xr, 0, {}) != null: landed(p)
				p.vel = Vector3.ZERO; C._finish(p, Vector3.UP, null)

static func _within(q: Vector3, rad: float, from: Vector3, dir: Vector3, r: float, cone: float) -> bool:
	var o := q - from; o.y *= 0.6; var L := o.length()
	if L - rad > r: return false
	if cone >= 360.0 or L < rad + 0.7: return true
	return o.angle_to(Vector3(dir.x, dir.y * 0.6, dir.z)) < deg_to_rad(cone * 0.5) + asin(clampf(rad / L, 0.0, 1.0))

static func _sweep_alpacas(p: Combat.Proj, dir: Vector3, r: float, cone: float) -> void:
	## The whole arc pushes grazers, without making them targets for combos or follow-up attacks.
	if p.c.team != 0 or not p.c.auth or not World.I.pasture.active: return
	const RAD := 0.55
	var lunge: bool = p.d.kind == "lunge"
	var from := p.ppos if lunge else p.pos
	var span := from.distance_to(p.pos)
	for a: ZenAlpaca in World.I.pasture.nearby(from, span + (r + RAD) / 0.6):
		if lunge and p.hit.has(a.get_rid()): continue
		var q := a.center()
		var origin := Geometry3D.get_closest_point_to_segment(q, from, p.pos) if span > 0.001 else from
		if not _within(q, RAD, origin, dir, r, cone) or not Combat.I._ray(from, q, 1 | 8).is_empty(): continue
		if lunge: p.hit[a.get_rid()] = true
		var push := dir if lunge else (from.direction_to(q) + Vector3(dir.x, 0.0, dir.z) * 0.5 + Vector3.UP * 0.25).normalized()
		a.strike(push, Combat.I._grown(p, p.dmg), p.kb)

static func _hit(p: Combat.Proj, dir: Vector3, cone: float, first_time: bool) -> void:
	## Everybody in the arc, nearest first. A trigger goes off at each of them, or else at the wall.
	var C := Combat.I; var c := p.c; var r := reach(p); var from := p.pos; var on: Node3D = null; p.age = maxf(p.age, 0.0)
	I.arc(p, dir, r, deg_to_rad(cone), 0.26 if cone < 360.0 else 0.2)
	if c.team == 1:
		var pl := Game.player
		if pl and pl.can_be_hit() and _within(pl.center(), 0.42, from, dir, r, cone): pl.hurt(p.dmg, p.el, dir * p.kb, c.src, false, "", c.by); on = pl
	else:
		_sweep_alpacas(p, dir, r, cone)
		var l := Enemies.I.list.filter(func(e): return not e.dead and _within(e.center(), e.rad, from, dir, r, cone) and (p.fl & Mods.F_PHASE != 0 or C._ray(from, e.center(), 1).is_empty()))
		l.sort_custom(func(a, b): return a.center().distance_squared_to(from) < b.center().distance_squared_to(from))
		for e in l:
			var o: Vector3 = (e.center() - from).normalized(); var push := (o + Vector3(dir.x, 0.0, dir.z) * 0.5 + Vector3.UP * 0.25).normalized(); p.hit[e.eid] = true
			C._strike(p, e, push, e.center() - o * e.rad * 0.8)
			if on != null and first_time and p.trig == Mods.TRIG_HIT and p.sets < Power.SETS - 1: C._trigger(p, e.center(), o, false)      # the first one gets it from _finish() below
			if on == null: on = e; p.fl &= ~Mods.F_COPY      # one copy per swing, or a crowd would never stop copying
	var wall := {}
	for a in ([0.0, -0.6, 0.6] if cone >= 90.0 else [0.0]):
		var d := dir.rotated(Vector3.UP, a); var h := C._ray(from, from + d * r, 1 | 8)
		if h.is_empty(): continue
		if wall.is_empty(): wall = h
		if c.auth and h.collider.has_meta("props"): World.I.hit_prop(h.collider, h.shape, p.dmg)
	if on and p.held and c.team == 0 and c.auth: _arm(p, 0.7); Feel.I.swung(p, I.flip); hold(c.src)
	elif on: Sfx.at("thwack", from, -5.0, randf_range(0.9, 1.1))
	if p.fl & Mods.F_GUST and p.depth % Combat.STAGE < 6: _gust(p, dir)
	if not first_time: return
	var kind := p.trig
	if on == null and wall.is_empty():      # nothing but air
		if kind in [Mods.TRIG_TIMER, Mods.TRIG_DEATH, Mods.TRIG_DRIP] and p.d.kind == "swing": C._trigger(p, from + dir * r, dir)
		return
	p.back = true; p.dirv = dir; var was := p.pos; var v := p.vel; p.vel = Vector3.ZERO; p.pos = on.center() if on else wall.position + wall.normal * 0.1
	C._finish(p, -dir if on else wall.normal, on)
	p.dead = false; p.pos = was; p.vel = v; p.dirv = dir; p.xr = 0.0; p.split = 0

static func _gust(p: Combat.Proj, dir: Vector3) -> void:
	var g := Mods.get_mod("gust"); var m := p.m.duplicate(); m["fl"] = int(m.get("fl", 0)) & ~(Mods.F_GUST | Mods.F_COPY | Mods.F_DOOR); m.erase("split"); m.erase("hop"); m.erase("credit"); var had := Combat.I.projs.size()
	Combat.I._spawn(p.c, m, g, [g.i, 0, 0.0, null], p.pos + dir * 0.8, dir, p.depth + 1)
	if Combat.I.projs.size() > had: Combat.I.projs[-1].dmg = p.dmg * 0.5 * Mods.n(p.m, "n_gust"); Combat.I.projs[-1].col = p.col

static func _parry(p: Combat.Proj) -> void:
	## Enemy shots in the arc go back to whoever fired them, harder.
	if p.c.team == 1: return
	var z := Combat.Zone.new(); z.c = p.c; var n := 0; var r := reach(p) + 0.6
	for q in Combat.I.projs:
		if q.dead or q.c.team != 1 or not _within(q.pos, q.r, p.pos, p.dirv, r, p.d.cone + 30.0): continue
		Combat.I._bounce_back(q, z); q.dmg *= p.c.dm; q.xd *= p.c.dm; n += 1
	if Barrage.I:      # and of those that come in hundreds, a handful
		var l := Barrage.I.bat(p.pos, p.dirv, r, p.d.cone + 30.0); n += l.size()
		for q in l.slice(0, 6): if is_instance_valid(q[1]) and Combat.I.projs.size() < Combat.PCAP: Combat.I.shoot(p.c, Tricks.bullet(["pulse", 0], 40.0, 70.0, 12.0), q[0], (q[1].center() - q[0]).normalized(), p.depth + 1)
	if n == 0: return
	Sfx.at("clang", p.pos, -3.0, randf_range(0.95, 1.08))
	if p.c.auth: Fx.I.add_shake(0.1); Fx.word(p.pos + Vector3.UP * 1.4, Loc.t("Returned!"), Color("ffd23f"), true)

# ------------------------------------------------------------------ what hitting somebody up close gives you
static func power(p: Combat.Proj) -> float:
	## Only asked on the attacker's own screen, where the damage is dealt.
	var pl := Game.player; return (1.0 + Game.stat("melee")) * (1.0 + (STAMP * pl.stamps if p.fl & Mods.F_PUNCH and pl.stamp_t > 0.0 else 0.0))

static func landed(p: Combat.Proj) -> void:
	var pl := Game.player; pl.brace_t = Player.BRACE_T
	if p.fl & Mods.F_PUNCH:
		if pl.stamp_t <= 0.0: pl.stamps = 0
		pl.stamp_t = STAMP_T
		if pl.stamps < STAMPS:
			var had: int = pl.stamps; pl.stamps = mini(had + Mods.n(p.m, "n_punch"), STAMPS)
			if had < 5 and pl.stamps >= 5 or pl.stamps == STAMPS: Fx.number(pl.center() + Vector3.UP * 1.5, 0, Color("ffb84d"), true, "+%d%%" % roundi(pl.stamps * STAMP * 100.0))
	if p.fl & Mods.F_GREASE and Fx.I.now - pl.grease_at > 0.2:
		pl.grease_at = Fx.I.now; var w: Power = Game.powers[clampi(p.c.get("i", 0), 0, 1)]; w.mana = minf(w.mana + GREASE * Mods.n(p.m, "n_grease"), w.pot.mana)
	if Game.stat("guard") > 0.0:
		if pl.guard_t <= 0.0: Fx.shell(pl.center(), 1.4, Color("ffb84d"), 0.3)
		pl.guard_t = GUARD_T

# ------------------------------------------------------------------ what it looks like
func arc(p: Combat.Proj, dir: Vector3, r: float, cone: float, life: float) -> void:
	if arcs.size() > 40: arcs[0].n.queue_free(); arcs.pop_front()
	var n := MeshInstance3D.new(); var mt := ShaderMaterial.new(); mt.shader = preload("res://shaders/swing.gdshader"); n.mesh = mesh; n.material_override = mt; flip = -flip
	for q in [["col", Vector3(p.col.r, p.col.g, p.col.b)], ["cone", cone], ["len", r], ["flip", flip], ["prog", 0.0]]: mt.set_shader_parameter(q[0], q[1])
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.custom_aabb = AABB(Vector3.ONE * -r, Vector3.ONE * 2.0 * r); add_child(n)
	n.position = p.pos + p.look; n.basis = Combat._look(dir) * Basis(Vector3.BACK, (0.2 if cone < 6.0 else 0.13) * flip) * Basis(Vector3.RIGHT, 0.4 if cone < 6.0 else 0.0)      # tilted, or you would only see its edge from behind
	arcs.append({"n": n, "t": 0.0, "hold": 0.0, "life": life, "src": p.c.src if p.held else null, "off": p.pos + p.look - p.c.src.global_position if p.held else Vector3.ZERO})

static func hold(src: Node3D) -> void:
	## The arc of a swing that landed stops where it hit, together with the arm.
	for a in I.arcs: if a.src != null and is_same(a.src, src) and a.t < 0.02: a.hold = src.rig.hold; a.t = a.life * 0.42

func _process(dt: float) -> void:
	for i in range(arcs.size() - 1, -1, -1):
		var a: Dictionary = arcs[i]; if a.hold > 0.0: a.hold -= dt; a.t -= dt
		a.t += dt
		if a.t >= a.life: a.n.queue_free(); arcs.remove_at(i); continue
		a.n.material_override.set_shader_parameter("prog", a.t / a.life)
		if is_instance_valid(a.src): a.n.position = a.src.global_position + a.off

static func wield(rig: Rig, hand: int, tree: Array) -> void:
	## Put the thing in their hand and swing it.
	if hand > 1 or tree.size() < 2: return
	for q in tree[1]:
		var d := Mods.at(q[0])
		if swings(d): rig.wield("l" if hand == 0 else "r", d.id, d.kind); return

static func tool(id: String) -> Mesh:
	## Held by the grip, pointing away from the hand (-Y).
	var m := Mk.new(); var wood := Color("c98d4e"); var steel := Color("c9d1e0"); var dark := Color("2f3444")
	match id:
		"bat": m.cyl(Vector3(0, -0.12, 0), 0.05, 0.05, 0.4, dark, 7); m.cyl(Vector3(0, -0.75, 0), 0.12, 0.055, 0.9, wood, 9); m.ball(Vector3(0, -1.2, 0), Vector3(0.12, 0.06, 0.12), wood, 9, 4)
		"jab": m.ball(Vector3(0, -0.08, 0), Vector3(0.2, 0.23, 0.22), Color("ff4d4d"), 9, 6); m.cyl(Vector3(0, 0.12, 0), 0.13, 0.13, 0.14, Color("ffffff"), 9)
		"pan": m.cyl(Vector3(0, -0.2, 0), 0.04, 0.04, 0.5, dark, 6); m.at(Vector3(0, -0.75, 0), Vector3(PI / 2, 0, 0)); m.cyl(Vector3.ZERO, 0.34, 0.28, 0.1, Color("454c60"), 14)
		"chair": m.box(Vector3(0, -0.5, 0), Vector3(0.6, 0.1, 0.6), Color("4a5578")); m.box(Vector3(0, -0.15, 0.28), Vector3(0.55, 0.7, 0.08), Color("5b688f")); m.cyl(Vector3(0, -0.75, 0), 0.05, 0.05, 0.45, steel, 6); m.box(Vector3(0, -0.98, 0), Vector3(0.7, 0.06, 0.1), dark); m.box(Vector3(0, -0.98, 0), Vector3(0.1, 0.06, 0.7), dark)
		"lunge": m.box(Vector3(0, -0.3, 0), Vector3(0.14, 0.42, 0.6), Color("7a4a2a")); m.box(Vector3(0, -0.06, 0), Vector3(0.06, 0.08, 0.22), dark); m.box(Vector3(0, -0.2, 0), Vector3(0.16, 0.06, 0.12), Color("ffd23f"))
		"opener": m.cyl(Vector3(0, -0.08, 0), 0.05, 0.05, 0.3, Color("b98a2f"), 6); m.box(Vector3(0, -0.24, 0), Vector3(0.06, 0.05, 0.26), Color("ffd23f")); m.box(Vector3(0, -0.85, 0), Vector3(0.03, 1.2, 0.1), Color(1, 1, 1, 0), 1.0)
		"hammer": m.cyl(Vector3(0, -0.5, 0), 0.05, 0.05, 1.2, wood, 7); m.box(Vector3(0, -1.1, 0), Vector3(0.34, 0.34, 0.72), Color("6b7488"))
		"axe": m.cyl(Vector3(0, -0.5, 0), 0.045, 0.045, 1.2, wood, 7); m.box(Vector3(0, -1.0, -0.2), Vector3(0.07, 0.36, 0.4), Color("ff3b3b")); m.box(Vector3(0, -1.0, -0.42), Vector3(0.05, 0.46, 0.08), steel); m.box(Vector3(0, -1.0, 0.14), Vector3(0.06, 0.1, 0.22), steel)
		_: return Props.tool(id)
	return m.mesh()
