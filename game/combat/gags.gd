class_name Gags
extends Node3D
## What the big batch of modules does that no other shot does: helpers, doors, things that fall from the sky, things that run.
## A child of Combat. Everybody plays every cast through this, but only the caster's client deals damage, like everywhere else.
## Three parts:
##   what flies or stands (KINDS, step), what a hit leaves on a monster (aff, see Enemy.afflict), and what a modifier looks up when
##   it hits (the keys in HIT and OWN, all of them numbers that add up, so that a second copy always counts).
static var I: Gags

const FLIES := Mods.FLIES
const HERE := Mods.HERE
const SOLO := Mods.SOLO
const KINDS := Mods.KINDS
const NOW := ["stars", "course", "wall", "half", "bottle", "domain", "veil", "portal", "cheer", "leave"]                     # over as soon as it is cast

const VEIL_K := 3.0
const DESK_K := 1.25
const HURRY := 0.4             # All-Hands Frenzy
const QUIET := 5.0             # seconds without a hit that end a fight
const FULL := 0.9              # of your health is enough for Second Breakfast
const PORTAL_K := 1.5
const BOTTLE_K := 3.0

func _init() -> void: I = self

# ------------------------------------------------------------------ who is under what
var veiled := {}               # who -> until when monsters cannot see them
var gilded := {}               # who is on Paid Leave
var stacks := {}               # who -> [how many Dodgeballs caught, until when], and the same for an Angry Stare
var baits: Array = []          # Rubber Ducks, for monsters to run after
var walls: Array = []          # {a, b, t, n, body, at, u, v, step, h}, see _wall
var doors := {}                # who -> {a, b, t, n}
var courses := {}              # who -> the last three elements
var desk := -9.0               # you stand near a Standing Desk until then
var fight := 0.0; var fought := -99.0      # how long this fight has lasted, and when you last hit somebody
var todo: Array = []           # what a hit sets off happens after all the hits of this step
var dues := {}                 # monster id -> {e, b: {tick: damage}}
var sick := {}                 # monster id -> {e, t, dmg, k, gen}
var seq := -1; var encored := -9.0; var tipped := -9.0; var poured := -9.0

class Bait extends Node3D:
	var pid := -7; var pname := ""; var p: Combat.Proj; var velocity := Vector3.ZERO
	var down: bool:
		get: return p == null or p.dead
	func center() -> Vector3: return global_position + Vector3.UP * 0.2
	func can_be_hit() -> bool: return false
	func hurt(_a, _b, _c, _d, _e := false) -> void: pass

static func who(c: Dictionary) -> int: return c.src.pid if is_instance_valid(c.get("src")) and "pid" in c.src else -99
static func now() -> float: return Fx.I.now
static func mine(c: Dictionary) -> bool: return c.auth and c.team == 0 and Game.player != null and c.get("src") == Game.player and not c.has("ghost")
static func plain(id: String) -> String:
	## What a boss that casts your build back at you makes of it: whatever only works on monsters is a plain shot.
	var m := Mods.get_mod(id); return ("spark" if m.rar == 0 else "pulse") if m.get("gag", false) else id
func hidden(pid: int) -> bool: return veiled.get(pid, -9.0) > now()
func busy() -> bool: return not dues.is_empty() or not sick.is_empty() or not todo.is_empty()

func clear() -> void:
	for w in walls: w.n.queue_free()
	for w in doors.values(): for n in w.n: n.queue_free()
	for b in baits: b.queue_free()
	for d in [veiled, gilded, stacks, doors, courses, dues, sick]: d.clear()
	walls.clear(); baits.clear(); todo.clear(); fight = 0.0; fought = -99.0; desk = -9.0; _ghosts()

# ------------------------------------------------------------------ a shot leaves
static func plus(c: Dictionary, m: Dictionary) -> float:
	## Added damage that depends on who shoots. Only they know, and only they deal it.
	if c.team == 1 or not c.auth or Game.player == null: return 0.0
	var v := 0.0; var pl: Node3D = Game.player if Combat.ours(c) else Combat.doer(c); if pl == null: return 0.0
	if m.has("fed") and pl.hp >= pl.max_hp * FULL: v += m.fed
	if m.has("brain"): v += Bets.brains(m, Combat.powers_of(pl)[clampi(c.get("i", 0), 0, 1)].pot.mana)
	if m.has("interest") and Combat.ours(c): v += m.interest * Bets.INTEREST * Game.grown.get("interest", 0)
	return v

func dress(p: Combat.Proj, n: int) -> void:
	## Called for every shot whose modifiers or module ask for it, once it has its numbers. n: which one of its cast it is.
	var c := p.c; var m := p.m; var k := 1.0; var d := p.d; var deaf: Array = Mods.deaf(d)[0]
	if m.has("wait") and not "wait" in deaf: k += 0.8 * m.wait; p.hold = maxf(p.hold, 1.0)
	if m.has("rush") and is_instance_valid(c.get("src")) and "velocity" in c.src: k *= 1.0 + m.rush * minf(Vector3(c.src.velocity).length(), 40.0)
	if m.has("pals") and c.team == 0 and is_instance_valid(c.get("src")): k *= 1.0 + m.pals * Game.crew().filter(func(q): return q != c.src and not q.down and q.global_position.distance_to(c.src.global_position) < 25.0).size()
	if m.has("super") and mine(c): k *= 1.0 + m.super * mini(Game.player.super_n, 15)
	if d.has("learns") and Combat.ours(c): p.dmg += Game.grown.get("opinion", 0) * c.dm * m.get("dmul", 1.0)
	if d.has("catch"): k *= 1.0 + d.catch * _count(who(c), "catch")
	if d.has("ramp"): k *= 1.0 + d.ramp * _count(who(c), "ramp"); _stack(who(c), "ramp", 10, 0.75)
	if d.has("queue") and p.depth < Combat.STAGE: p.hold = maxf(p.hold, d.queue * (n % int(d.n)))
	if m.has("late") and not "late" in deaf: p.hold = maxf(p.hold, m.late * n)
	if m.has("waltz") and not "waltz" in deaf: p.fl |= Mods.F_SPIRAL; p.phase = PI * n
	if k != 1.0: p.dmg *= k; p.xd *= k
	if d.has("aff"):
		p.aff = d.aff; var dm: float = c.dm * m.get("dmul", 1.0) * k
		if dm != 1.0 and (d.aff.has("drop") or d.aff.has("pop") or d.aff.has("bleed")): p.aff = d.aff.duplicate(); for q in ["drop", "pop", "bleed"]: if p.aff.has(q): p.aff[q] *= dm
		if d.aff.has("scald"): p.aff = {"scald": p.dmg}
	var me := Combat.doer(c)
	if d.has("washes") and me: var pl := me; pl.burn = 0.0; pl.tox = 0.0; pl.chill = 0.0; pl.cold = 0.0
	if d.has("hover") and me and p.depth < Combat.STAGE and not me.is_on_floor(): me.velocity.y = maxf(me.velocity.y, d.hover)
	if d.has("bait") and Net.is_host and c.team == 0: var b := Bait.new(); b.p = p; add_child(b); b.global_position = p.pos; baits.append(b)

func _count(id: int, what: String) -> int: var q: Array = stacks.get(str(id) + what, [0, -9.0]); return q[0] if q[1] > now() else 0
func _stack(id: int, what: String, most: int, secs: float) -> void: stacks[str(id) + what] = [mini(_count(id, what) + 1, most), now() + secs]

static func ring(n: int, all: int, i: int, dir: Vector3, up: Vector3) -> Vector3:
	## Where in the ring around the muzzle a shot of a Halo starts.
	var a := TAU * i / maxf(minf(all, n), 1.0); var s := dir.cross(up).normalized(); return (s * cos(a) + s.cross(dir) * sin(a)) * 2.6

func place(m: Dictionary, n: int, all: int, origin: Vector3, dir: Vector3, up: Vector3) -> Array:
	## Wall of Text and Halo start next to you instead of out of your hand: [from, direction], or nothing.
	if m.has("abreast"): return [origin + dir.cross(up).normalized() * (n - (all - 1) * 0.5) * 1.1, dir]
	if m.has("halo"):
		var h := Combat.I._ray(origin, origin + dir * 60.0, Combat.PLAYER_RAY); var to: Vector3 = h.position if h else origin + dir * 60.0
		var at := origin + ring(maxi(all, 1), all, n, dir, up); return [at, (to - at).normalized() if to.distance_to(at) > 3.0 else dir]
	return []

func begin(p: Combat.Proj, dir: Vector3, k: int) -> void:
	var C := Combat.I; var c := p.c; var d := p.d; var flat := Vector3(dir.x, 0.0, dir.z).normalized() if Vector2(dir.x, dir.z).length() > 0.05 else Vector3.FORWARD; var first: bool = p.depth < Combat.STAGE
	match d.kind:
		"cone": p.tick = 0.0; p.life = maxf(d.l, 0.05); C._add(p); _cone(p); return
		"potion":      # the same one on every screen, because everybody rolls with the dice of the cast
			var what: int = c.rng.randi() % 5; if what < 4: p.el |= [1, 2, 4, 8][what]; p.col = Mods.ELEM_COLOR[[1, 2, 4, 8][what]]
			else: p.aff = {"asleep": 2.5}; p.col = Color("a9a4ff")
		"aura", "bones": p.pos = _stand(p.pos + flat * 1.6, 1.0) if d.kind == "bones" else p.pos; p.tick = 0.1
		"helper":
			p.tick = 0.25; p.side = Vector3(cos(p.phase), 0.0, sin(p.phase))
			if d.has("up"): p.pos = p.pos + flat * (6.0 if first else 0.0) + Vector3.UP * d.up; var h := C._ray(p.pos - Vector3.UP * d.up, p.pos, 1); if h: p.pos = h.position - Vector3.UP * 0.6
			p.ppos = p.pos
		"site":
			p.org = _aimed(p, dir); p.life = d.wait; C._tele_visual(p.org, p.xr, d.wait, p.col); p.pos = p.org + Vector3.UP * (42.0 if d.v != "arms" else -4.0); p.ppos = p.pos; p.look = Vector3.ZERO; p.start = Vector3.ZERO; Sfx.at("wind", p.org, -4.0, 0.8)
		"flyover":
			var at := _aimed(p, dir); p.look = Vector3.ZERO; p.start = Vector3.ZERO
			if d.has("across"): p.dirv = flat.cross(Vector3.UP); p.pos = at - p.dirv * d.s * p.life * 0.5; Sfx.at("horn" if Sfx.lib.has("horn") else "wind", at, 0.0, 0.7)
			else: p.dirv = flat; p.pos = p.pos - flat * 26.0 + Vector3.UP * 11.0; Sfx.at("roar", p.pos, 2.0, 0.6)
			p.vel = p.dirv * d.s; p.ppos = p.pos; p.org = p.pos
		"micro":
			p.dirv = flat; if first: _set_up(p, dir, flat)
			p.org = p.pos; p.vel = Vector3.ZERO
		"charge", "crowdfund": p.vel = Vector3.ZERO; p.held = first; p.burst = 0
		"recall":
			if _call_back(p): return
		"runner": p.pos = _stand(p.pos + flat * 0.6, d.tall); p.vel = Vector3(p.dirv.x, 0.0, p.dirv.z).normalized() * p.vel.length(); p.side = flat.cross(Vector3.UP)
		"totem": p.pos = _stand(p.pos + (flat * 2.0 if first else Vector3.ZERO), 0.0); Fx.shell(p.pos, 3.0, p.col, 0.35)
		"stars": _stars(p)
		"course": _course(p, dir); return
		"wall": _wall(p, flat, first)
		"half": _half(p)
		"domain": C.add_zone("domain", C._floor(p.pos), p.r, p.life, 0.0, 0, c); C.burst(p, p.pos, p.xr, p.xd, 0.0, p.col); Sfx.at("magic", p.pos, 2.0, 0.6)
		"portal": _doors(p, dir, first)
		"veil":
			veiled[who(c)] = now() + p.life; Fx.smoke(p.pos, Color("9ab0ff"), 12, 1.4, 2.0); Sfx.at("magic", p.pos, -4.0, 1.5)
			if Combat.doer(c): Combat.doer(c).veil_t = p.life
		"cheer":
			Fx.shell(p.pos, 14.0, p.col, 0.6, true); Sfx.at("roar", p.pos, -8.0, 1.4)
			for pl in Combat.judged(): if c.team == 0 and (pl == Combat.doer(c) or pl.center().distance_to(p.pos) < 40.0): pl.hurry_t = p.life; Fx.word(pl.center() + Vector3.UP * 1.4, Loc.t("Faster!"), p.col, true)
		"leave":
			gilded[who(c)] = now() + p.life; Fx.shell(p.pos, 2.0, p.col, 0.4); Sfx.at("coin", p.pos, -4.0, 0.7)
			if Combat.doer(c): var pl := Combat.doer(c); pl.leave_t = p.life; pl.iframe = maxf(pl.iframe, p.life); pl.burn = 0.0; pl.tox = 0.0; pl.chill = 0.0; pl.cold = 0.0
		"bottle":
			Fx.shell(p.pos, 1.8, p.col, 0.35); Sfx.at("magic", p.pos, -6.0, 0.8)
			if mine(c) and Game.player.bottle_t <= 0.0: Game.player.bottle_t = p.life; Game.player.bottled = 0.0; Game.player.bottle_m = _plain(p.m)
	if d.kind in NOW: C._trigger(p, p.pos, dir)
	else: C._add(p)

static func _plain(m: Dictionary) -> Dictionary:
	var o := m.duplicate(); for k in ["encore", "star", "blood", "split"]: o.erase(k)
	return o
static func _stand(q: Vector3, h: float) -> Vector3: return Combat.I._floor(q) + Vector3.UP * h
func _aimed(p: Combat.Proj, dir: Vector3) -> Vector3:
	if p.depth >= Combat.STAGE: return Combat.I._floor(p.pos)
	var h := Combat.I._ray(p.pos, p.pos + dir * 80.0, Combat.PLAYER_RAY); return Combat.I._floor(h.position + Vector3.UP * 0.5) if h else Combat.I._floor(p.pos + dir * 50.0)
func _set_up(p: Combat.Proj, dir: Vector3, flat: Vector3) -> void:
	## A Microwave stands lower than your hand and in front of it, so it takes aim from there: at whatever is under the crosshair, and along the ground if that is the ground.
	var h := Combat.I._ray(p.pos, p.pos + dir * 80.0, Combat.PLAYER_RAY); var to: Vector3 = h.position if h else p.pos + dir * 80.0; var o := to - p.pos
	if h and h.normal.y > 0.6 and h.collider.collision_layer & 1: to.y += 1.0
	p.pos = _stand(p.pos + flat * minf(2.0, Vector2(o.x, o.z).length() * 0.5), 1.0); if to.distance_to(p.pos) > 0.3: p.dirv = (to - p.pos).normalized()
static func face(src: Node3D, from: Vector3) -> Vector3:
	## Where somebody looks right now.
	if src is Player: return (src.attack_point(from) - from).normalized()
	if src is Mate: return (src.aim_point() - from).normalized() if not src.remote else src.look_dir()
	if src is Puppet: return Vector3(-sin(src.ty) * cos(src.pitch), sin(src.pitch), -cos(src.ty) * cos(src.pitch))
	return Vector3.FORWARD

# ------------------------------------------------------------------ over at once
func _cone(p: Combat.Proj) -> void:
	## Everybody in front of you, now. The one that hits many times goes on doing it for as long as it lives.
	var C := Combat.I; var c := p.c; var d := p.d; if p.held or p.depth < Combat.STAGE and is_instance_valid(c.get("src")) and "rig" in c.src: p.held = true; p.pos = c.src.center() + Vector3.UP * 0.3; if Combat.doer(c) and p.age > 0.0: p.dirv = face(c.src, p.pos)
	var far: float = d.far * p.size; var dir := p.dirv; var l := []; var n := 0
	for i in 12: var v := dir.rotated(Vector3.UP, deg_to_rad(randf_range(-0.5, 0.5) * d.wide)).normalized() + Fx.rv() * 0.08; Fx.p(p.pos + v * 0.6, v * far * randf_range(1.5, 2.6), p.col.lerp([Color.WHITE, Color("5cf2ff"), Color("ffe05c"), Color("8dff4a")][i % 4], 0.8) if d.get("hits", 1) > 1 else p.col, 0.4, 0.22, 0.1, 0.0, 1.5, 0.4, 0.0, 1.0 if d.get("hits", 1) > 1 else 0.0)
	var points := {}
	if c.team == 0:
		for e in Enemies.I.list:
			if e.dead: continue
			var at := Melee.contact(e, p.pos, dir, far, d.wide)
			if not at.is_finite() or (not p.fl & Mods.F_PHASE and not C._ray(p.pos, at, 1).is_empty()): continue
			points[e] = at
			l.append(e)
		l.sort_custom(func(a, b): return points[a].distance_squared_to(p.pos) < points[b].distance_squared_to(p.pos))
		for e in l:
			var at: Vector3 = points[e]
			var o: Vector3 = (at - p.pos).normalized(); n += 1; C._strike(p, e, (o + Vector3.UP * 0.2).normalized(), at if e.hoa_hit else at - o * e.rad * 0.8, 1.0, n < 6)
			if p.trig == Mods.TRIG_HIT and p.sets < Power.SETS: C._trigger(p, at, o, false)
			if n == 1: p.fl &= ~Mods.F_COPY
		if d.has("blows") and p.sets == 0: _blow_back(p, far)
	if not p.back: p.back = true; Sfx.at("wind", p.pos, -6.0, 1.3); if p.xr > 0.0: C._blow(p, points[l[0]] if n > 0 else p.pos + dir * far * 0.7)

func _blow_back(p: Combat.Proj, far: float) -> void:
	var z := Combat.Zone.new(); z.c = p.c; var n := 0
	for q in Combat.I.projs: if not q.dead and q.c.team == 1 and Melee._within(q.pos, q.r, p.pos, p.dirv, far, p.d.wide + 20.0): Combat.I._bounce_back(q, z); q.dmg *= p.c.dm; q.xd *= p.c.dm; n += 1
	if Barrage.I: n += Barrage.I.bat(p.pos, p.dirv, far, p.d.wide + 20.0).size()
	if n > 0 and mine(p.c): Fx.word(p.pos + Vector3.UP * 1.4, Loc.t("Returned!"), Color("ffd23f"), true)

func _stars(p: Combat.Proj) -> void:
	var l: Array = Enemies.I.list.filter(func(e): return not e.dead and e.center().distance_to(p.pos) < p.d.far * sqrt(p.size) + e.rad); l.sort_custom(func(a, b): return a.center().distance_squared_to(p.pos) < b.center().distance_squared_to(p.pos)); var C := Combat.I
	if l.is_empty(): C.telegraph(C._floor(p.pos + p.dirv * 6.0), p.xr, 0.3, p.xd, p.el, p.c, "star", null, p); return
	var i := 0
	for e in l.slice(0, int(p.d.most)): C.telegraph(e.center(), p.xr + e.rad * 0.5, 0.25 + 0.05 * i, p.xd, p.el, p.c, "star", null, p); C.teles[-1]["on"] = e; i += 1
static func star(t: Dictionary) -> void:
	if is_instance_valid(t.get("on")) and not t.on.dead: t.pos = t.on.center()
	Fx.beam(t.pos + Vector3(9, 46, 4), t.pos, Color("fff0b0"), 0.5, 0.3); Fx.sparks(t.pos, Color("ffe27a"), 8, 10.0)

func taste(c: Dictionary, el: int) -> void:
	for q in [[1, "f"], [2, "i"], [4, "z"]]: if el & q[0]: var l: Array = courses.get_or_add(who(c), []); l.append(q[1]); if l.size() > 3: l.pop_front()
func menu(id: int) -> String:
	var l: Array = courses.get(id, []); if l.size() < 3: return "111"
	return "%d%d%d" % [l.count("f"), l.count("i"), l.count("z")]
func _course(p: Combat.Proj, dir: Vector3) -> void:
	var s: Array = Bets.SPELLS[menu(who(p.c))]; var m := _plain(p.m); m["dmul"] = m.get("dmul", 1.0) * s[2]
	if mine(p.c): Fx.word(p.pos + dir * 2.0 + Vector3.UP, Loc.t(s[0]), p.col, true)
	Fx.shell(p.pos, 1.6, p.col, 0.3); var l := []
	for id in s[1]: l.append([Mods.idx(id), 0, 0.0, null])
	# what flies leaves from your hand, what is put down goes off where you aim
	var fly := l.filter(func(e): return Mods.at(e[0]).type == Mods.T.PROJ); var put := l.filter(func(e): return Mods.at(e[0]).type == Mods.T.STATIC)
	if not fly.is_empty(): Combat.I.shoot(p.c, [m, fly, []], p.pos, dir, p.depth + Combat.STAGE)
	if not put.is_empty(): Combat.I.shoot(p.c, [m, put, []], _aimed(p, dir) + Vector3.UP * 1.0, dir, p.depth + Combat.STAGE)
	Combat.I._trigger(p, p.pos, dir)

func _wall(p: Combat.Proj, flat: Vector3, first: bool) -> void:
	## As solid as the landscape: it stops shots and players from either side, and they can stand on it.
	if walls.size() > 7: _unwall(0)
	var at := _soil(p.pos + (flat * 4.0 if first else Vector3.ZERO)); var side := flat.cross(Vector3.UP).normalized() * 4.5 * p.size
	var n := Node3D.new(); var body := StaticBody3D.new(); body.collision_layer = 1; body.collision_mask = 0; body.position.y = -SUNK; n.add_child(body)
	var w := {"a": at - side, "b": at + side, "t": p.life, "life": p.life, "n": n, "body": body, "at": at, "u": side.normalized(), "v": flat, "step": side.length() / 3.2, "h": []}
	for i in 7:
		var q := _soil(at + side * (i - 3) / 3.2 + Vector3.UP); q.y = clampf(q.y, at.y - 3.0, at.y + 3.0); w.h.append(q.y - at.y)
		var b := MeshInstance3D.new(); b.mesh = _rock(i); b.set_meta("y", q.y - at.y); b.position = q - at + Vector3.DOWN * SUNK; b.rotation.y = i * 1.7; n.add_child(b); Fx.debris(q, Color("8a7560"), 5, 7.0)
	for i in 6:      # from rock to rock, so that there are no gaps to shoot through and the top is one path
		var l := PackedVector3Array(); for k in 2: for z in [-DEEP, DEEP]: for y in [-0.6, TALL]: l.append(w.u * ((i + k - 3) * w.step + (-0.6 if i + k == 0 else (0.6 if i + k == 6 else 0.0))) + w.v * z + Vector3.UP * (w.h[i + k] + y))
		var x := ConvexPolygonShape3D.new(); x.points = l; var cs := CollisionShape3D.new(); cs.shape = x; body.add_child(cs)
	walls.append(w); seq += 1; n.position = at; add_child(n); if Barrage.I: Barrage.I.fence()
	Sfx.at("boom", at, -3.0, 0.7)
	for e in Enemies.I.list: if not e.dead and p.c.team == 0: var cp := Geometry3D.get_closest_point_to_segment(e.global_position, w.a, w.b); if cp.distance_to(e.global_position) < e.rad + 1.6: Combat.I._strike(p, e, ((e.global_position - cp).normalized() + Vector3.UP * 0.5).normalized(), e.center())
const TALL := 3.3              # how high a wall is, half as deep as DEEP says, and how far below its place it starts
const DEEP := 0.65
const SUNK := 3.4
func _soil(q: Vector3) -> Vector3:      # the floor below, not the top of another wall
	var h := Combat.I._ray(q + Vector3.UP * 0.5, q + Vector3.DOWN * 40.0, 1, bodies()); return h.position if h else Vector3(q.x, World.I.height(q.x, q.z, q.y), q.z)
func bodies() -> Array[RID]:
	var l: Array[RID] = []; for w in walls: l.append(w.body.get_rid())
	return l
func _base(w: Dictionary, q: Vector3) -> float:      # how high the ground below a wall is there
	var k := clampf((q - w.at).dot(w.u) / w.step + 3.0, 0.0, 6.0); var i := mini(int(k), 5); return w.at.y + lerpf(w.h[i], w.h[i + 1], k - i)
func _over(w: Dictionary, q: Vector3, more := 0.0) -> bool: var o: Vector3 = q - w.at; return absf(o.dot(w.v)) < DEEP + more and absf(o.dot(w.u)) < w.step * 3.0 + 0.6 + more
func meets(w: Dictionary, a: Vector3, b: Vector3) -> float:
	## How far along the way from a to b it meets this wall, from 0 to 1, or 2 when it does not. For bullets that nothing else looks at, see Barrage.
	var o: Vector3 = a - w.at; var d := b - a; var t0 := 0.0; var t1 := 1.0
	for q in [[w.v, DEEP], [w.u, w.step * 3.0 + 0.6]]:
		var x: float = o.dot(q[0]); var y: float = d.dot(q[0])
		if absf(y) < 1e-5:
			if absf(x) > q[1]: return 2.0
			continue
		var p0: float = (-q[1] - x) / y; var p1: float = (q[1] - x) / y; t0 = maxf(t0, minf(p0, p1)); t1 = minf(t1, maxf(p0, p1)); if t0 > t1: return 2.0
	var q0 := a + d * t0; var q1 := a + d * t1; var h0 := q0.y - _base(w, q0) - TALL; var h1 := q1.y - _base(w, q1) - TALL
	if h0 > 0.0 and h1 > 0.0 or h0 < -TALL - 1.0 and h1 < -TALL - 1.0: return 2.0
	return t0 if h0 <= 0.0 else lerpf(t0, t1, h0 / (h0 - h1))      # from above, through its top
func _lift(w: Dictionary) -> void: for pl in Combat.judged(): _raise(w, pl)
func _raise(w: Dictionary, pl: Node3D) -> void:
	## Whoever it rises under goes up with it. Every game does this for its own player, and the host for the AI teammates.
	if not _over(w, pl.global_position, 0.38): return
	var q := pl.global_position; var top: float = _base(w, q) + TALL + w.body.position.y; if q.y >= top or q.y < top - TALL - 1.5: return
	var o: Vector3 = q - w.at; var z: float = o.dot(w.v)
	if not Combat.I._ray(pl.center(), Vector3(q.x, _base(w, q) + TALL + 1.9, q.z), 1 | 8, bodies()).is_empty():      # no room up there: to the side
		pl.global_position = q + w.v * ((1.0 if z >= 0.0 else -1.0) * (DEEP + 0.42) - z); return
	var far: float = w.step * 3.0 + 0.3; var x: float = o.dot(w.u); q += w.v * (clampf(z, 0.15 - DEEP, DEEP - 0.15) - z) + w.u * (clampf(x, -far, far) - x)      # not on the very edge
	q.y = top + 0.01; pl.global_position = q; pl.velocity.y = maxf(pl.velocity.y, 0.0)
func _unwall(i: int) -> void:
	## What was put down on top of it comes down with it.
	var w: Dictionary = walls[i]; var on := func(q: Vector3) -> bool: return _over(w, q) and q.y > _base(w, q) + TALL - 0.5 and q.y < _base(w, q) + TALL + 0.5
	for p in Combat.I.projs: if p.d.kind in ["nest", "mine", "sentry"] and on.call(p.pos): p.pos.y -= TALL
	for z in Combat.I.zones: if on.call(z.pos): z.pos.y -= TALL; if is_instance_valid(z.node): z.node.position.y -= TALL
	w.n.queue_free(); walls.remove_at(i); if Barrage.I: Barrage.I.fence()
static var _rocks: Array = []
static func _rock(i: int) -> Mesh:
	if _rocks.is_empty():
		for k in 3: var m := Mk.new(); m.at(Vector3(0, 1.6, 0), Vector3(0.06 * k, k, 0.08 - 0.07 * k)); m.box(Vector3.ZERO, Vector3(1.5, 3.4 + 0.5 * k, 1.1), Color("8f7d68").darkened(0.08 * k), 0.55); m.at(Vector3(0.5, 0.6, 0.35), Vector3(0.2, k, 0.3)); m.box(Vector3.ZERO, Vector3(0.7, 1.5, 0.7), Color("a59279"), 0.5); _rocks.append(m.mesh())
	return _rocks[i % 3]
func walled(a: Vector3, b: Vector3, tall := 5.0) -> bool:
	## Does this step lead through a wall? Asked by monsters that walk, and by their shots.
	for w in walls:
		if w.t <= 0.0 or absf(a.y - w.a.y) > tall: continue
		var p0 := Vector2(w.a.x, w.a.z); var p1 := Vector2(w.b.x, w.b.z); var q := Vector2(b.x, b.z); var cp := Geometry2D.get_closest_point_to_segment(q, p0, p1)
		if cp.distance_to(q) < 0.9 and cp.distance_to(q) < Geometry2D.get_closest_point_to_segment(Vector2(a.x, a.z), p0, p1).distance_to(Vector2(a.x, a.z)) or Geometry2D.segment_intersects_segment(Vector2(a.x, a.z), q, p0, p1) != null: return true
	return false

func _half(p: Combat.Proj) -> void:
	var l: Array = Enemies.I.units.filter(func(e): return not e.dead and e.center().distance_to(p.pos) < p.d.far + e.rad); l.sort_custom(func(a, b): return a.eid < b.eid); var i := 0
	Fx.shell(p.pos, p.d.far, p.col, 0.7, true); Sfx.at("magic", p.pos, 3.0, 0.5)
	for e in l:
		if e.boss or e.is_dummy(): Combat.I._damage(p, e, p.dmg, Vector3.ZERO, e.center()); continue
		i += 1; if i % 2 == 0: continue
		p.aff = {"doom": 1.0}; Combat.I._damage(p, e, p.dmg, Vector3.ZERO, e.center()); p.aff = {}
		for _k in 14: Fx.p(e.center() + Fx.rv() * e.rad, Vector3(randf_range(1, 5), randf_range(0.5, 3), randf_range(-1, 1)), Color("8a7a90"), 1.2, 0.16, 0.05, -0.5, 1.0, 0.1)

func _doors(p: Combat.Proj, dir: Vector3, first: bool) -> void:
	var id := who(p.c); if doors.has(id): for n in doors[id].n: n.queue_free()
	var h := Combat.I._ray(p.pos, p.pos + dir * 60.0, Combat.PLAYER_RAY) if first else {}; var far: float = p.pos.distance_to(h.position) if h else 26.0
	var a := p.pos + dir * 2.6 if first else p.pos; var b := p.pos + dir * maxf(far - 5.0, 6.0) + Vector3.UP * 2.2; if h and h.normal.y < 0.5 and not h.collider.has_meta("enemy"): b = h.position + h.normal * 1.5
	var l := []
	for q in [[a, Color("ffa04a")], [b, Color("4ab0ff")]]:
		var n := MeshInstance3D.new(); var m := Mk.new(); m.at(Vector3.ZERO, Vector3(PI / 2, 0, 0)); m.torus(Vector3.ZERO, 1.35, 0.1, Color.WHITE, 26, 5); n.mesh = m.mesh(); var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.albedo_color = q[1] * 1.4; n.material_override = mt; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n); n.position = q[0]; n.basis = Combat._look(dir); l.append(n); Fx.shell(q[0], 1.8, q[1], 0.4)
	doors[id] = {"a": a, "b": b, "t": p.life, "n": l, "dir": dir}; Sfx.at("blink", a, -4.0)
func through(p: Combat.Proj, a: Vector3, b: Vector3) -> bool:
	## A shot of yours that flies into the first door leaves by the second one, at whoever is near there.
	for w in doors.values():
		if Geometry3D.get_closest_point_to_segment(w.a, a, b).distance_to(w.a) > 1.45 + p.r: continue
		var t := Combat.I.nearest(w.b, 30.0, 0, p.hit); var u: Vector3 = (t.center() - w.b).normalized() if t else Combat._head(p); p.bred = p.bred; p.did = p.did; p.warped = true
		p.dmg *= PORTAL_K; p.xd *= PORTAL_K; p.vel = u * maxf(p.vel.length(), 12.0); p.dirv = u; p.pos = w.b + u * 0.5; p.ppos = p.pos; p.look = Vector3.ZERO; p.start = Vector3.ZERO; p.life = maxf(p.life, p.age + 0.8); Fx.shell(w.b, 1.4, Color("4ab0ff"), 0.2); Fx.sparks(w.a, Color("ffa04a"), 5, 7.0); return true
	return false

func _call_back(p: Combat.Proj) -> bool:
	## HR-Approved Hammer: those that lie around come home first. One cast either throws or calls.
	var c := p.c; if c.has("called"): return true
	if c.has("thrown"): return false
	var l := Combat.I.projs.filter(func(q): return q.d.kind == "recall" and q.stuck and not q.dead and q.c.team == c.team and who(q.c) == who(c))
	if l.is_empty() or c.team == 1: c["thrown"] = true; return false
	c["called"] = true; Sfx.at("wind", l[0].pos, -2.0, 1.2)
	for q in l: q.stuck = false; q.back = true; q.fl |= Mods.F_BOOMER; q.hit.clear(); q.pierce = 99; q.dmg *= Bets.BACK_K; q.g = 0.0; q.age = 0.0; q.life = 4.0; q.vel = Vector3.UP * 8.0; q.c = q.c.merged({"spare": 0}, true)
	return true

# ------------------------------------------------------------------ on its way
func step(p: Combat.Proj, dt: float) -> bool:
	## True: that was all of its step. False: it goes on like any other shot.
	var C := Combat.I; var c := p.c; var d := p.d; var src: Node3D = c.src if is_instance_valid(c.get("src")) else null
	match d.kind:
		"cone":
			var beat: float = d.l / d.get("hits", 1); p.tick += dt
			if d.get("hits", 1) > 1: while p.tick >= beat and p.age < p.life - 0.001 and p.burst < int(d.hits) - 1: p.tick -= beat; p.burst += 1; _cone(p)
			if p.age >= p.life - dt: p.dead = true; if p.trig in [Mods.TRIG_TIMER, Mods.TRIG_DEATH]: C._trigger(p, p.pos + p.dirv * d.far * 0.6, p.dirv)
			return true
		"forks":
			if p.age < 0.16 or p.split < 0 or p.burst > 0: return false
			p.burst = 1; var g := Mods.get_mod("prong"); Fx.shell(p.pos, 0.7, p.col, 0.2)
			for k in [-1.0, 1.0]: _child(p, g, p.pos, C._head(p).rotated(Vector3.UP, 0.17 * k), 0.6)
			return false
		"aura":
			p.tick -= dt; p.pos += p.vel * dt; var g := World.I.height(p.pos.x, p.pos.z, p.pos.y) + 0.9; if p.pos.y - g < 4.0: p.pos.y = lerpf(p.pos.y, g, dt * 6.0)
			var r: float = d.far * p.size; for i in 2: var a := p.age * 9.0 + i * PI; Fx.p(p.pos + Vector3(cos(a), 0, sin(a)) * r * 0.8, Vector3(-sin(a), 0.1, cos(a)) * 5.0, p.col, 0.3, 0.2, 0.05, 0.0, 1.0, 0.3)
			if p.tick <= 0.0: p.tick += d.beat; for e in _near(p.pos, r, c.team): var o: Vector3 = e.center() - p.pos; C._strike(p, e, (o.normalized() + Vector3.UP * 0.4).normalized(), e.center(), 1.0, false); p.vel *= 0.98
			return true
		"helper": _help(p, dt, src); return true
		"bones": _bones(p, dt, src); return true
		"site":
			var u := clampf(p.age / d.wait, 0.0, 1.0); p.pos = p.org + (Vector3.UP * 42.0 * (1.0 - u * u) if d.v != "arms" else Vector3.UP * (-4.0 + 4.0 * smoothstep(0.75, 1.0, u)))
			if u >= 1.0: p.pos = p.org + Vector3.UP * 0.6; p.vel = Vector3.DOWN * 20.0; _land(p)
			return true
		"flyover": _fly(p, dt); return true
		"micro":
			if p.age < d.l - 0.3:
				if fmod(p.age, 0.25) < dt: Fx.light(p.pos, p.col, 1.2, 4.0, 0.25); Sfx.at("magic", p.pos, -20.0, 0.5 + p.age * 0.2)
				return true
			p.dead = true; _ray_wide(p, p.pos, p.dirv, d.far, 1.3 * p.size, p.dmg, Color("ffb050")); C._trigger(p, p.pos + p.dirv * 4.0, p.dirv); return true
		"charge": _charge(p, dt, src); return true
		"crowdfund": return _crowd(p, dt, src)
		"recall":
			if p.stuck: p.vel = Vector3.ZERO; if fmod(p.age, 0.6) < dt: Fx.light(p.pos + Vector3.UP * 0.4, p.col, 0.7, 3.0, 0.2)
			return p.stuck
		"hook", "grapple": if src: Fx.beam(src.center() + Vector3.UP * 0.3, p.pos, Color(p.col, 0.8), 0.07, 0.05); return false
		"runner":
			if not is_instance_valid(p.tgt) and d.home > 0.0: p.tgt = C.nearest(p.pos, 34.0, c.team, p.hit)
			var sp := Vector2(p.vel.x, p.vel.z).length(); var f := Vector3(p.vel.x, 0.0, p.vel.z).normalized(); if sp < 0.1: f = p.dirv; f.y = 0.0; f = f.normalized() if f.length() > 0.1 else Vector3.FORWARD
			var run: float = d.s * p.m.get("smul", 1.0); if p.fl & Mods.F_ACCEL: run = maxf(run, sp)
			var next := p.pos + f * run * dt; var want: float = World.I.height(next.x, next.z, p.pos.y) + d.tall + absf(sin(p.age * 6.5 + p.phase)) * d.get("bob", 0.0); if World.I.sea(next.x, next.z, p.pos.y, -0.4): want = maxf(want, d.tall)
			if absf(want - p.pos.y) > 9.0: want = p.pos.y - 9.0 * dt      # over an edge it falls
			p.dirv = f; p.vel = f * run; p.vel.y = clampf((want - p.pos.y) / maxf(dt, 0.001), -26.0, 26.0); return false
		"totem":
			if Game.player and c.team == 0 and Game.player.global_position.distance_to(p.pos) < p.r: _at_desk()
			if fmod(p.age, 0.5) < dt: Fx.shell(p.pos + Vector3.UP * 0.2, p.r, Color(p.col, 0.5), 0.5, true)
			if p.age >= p.life: p.dead = true
			return true
	return false

func _at_desk() -> void:
	var was := desk > now(); desk = now() + 0.4; if not was: Game.recompute()
func _near(at: Vector3, r: float, team: int) -> Array:
	if team == 1: return []
	return Enemies.I.list.filter(func(e): return not e.dead and e.center().distance_to(at) < r + e.rad)

func _child(p: Combat.Proj, g: Dictionary, at: Vector3, dir: Vector3, k: float) -> void:
	## Something smaller comes out of it, with its modifiers and a part of its damage.
	var m := _plain(p.m); for q in ["wait", "late", "mini", "waltz", "hop", "credit"]: m.erase(q)
	m["fl"] = int(m.get("fl", 0)) & ~(Mods.F_COPY | Mods.F_DOOR | Mods.F_ORBIT | Mods.F_BOOMER); var C := Combat.I; var had := C.projs.size(); C._spawn(p.c, m, g, [g.i, 0, 0.0, null], at, dir, p.depth - p.depth % Combat.STAGE + 9)
	if C.projs.size() > had: var q := C.projs[-1]; q.dmg = p.dmg * k; q.xd = p.xd * k; q.crit = p.crit; q.el = p.el | q.el; q.hit = p.hit.duplicate(); if p.d.kind != "helper": q.col = p.col

func _help(p: Combat.Proj, dt: float, src: Node3D) -> void:
	var C := Combat.I; var d := p.d
	if src and (d.has("beside") or d.has("behind")):
		var f: Vector3 = -src.rig.global_basis.z if "rig" in src and src.rig else Vector3.FORWARD; if src is Player or src is Mate: f = src.aim_flat()
		var to: Vector3 = _stand(src.global_position + p.side * 1.9 + Vector3.UP, 0.45) if d.has("beside") else src.center() - f * 0.9 + f.cross(Vector3.UP) * (1.6 if sin(p.phase) > 0.0 else -1.6) + Vector3.UP * 1.3
		p.vel = (to - p.pos) * 6.0; p.pos = p.pos.lerp(to, 1.0 - exp(-dt * 7.0)) if p.pos.distance_to(to) < 25.0 else to; p.dirv = f
	p.tick -= dt; if p.tick > 0.0 or p.c.team == 1: return
	p.tick += d.every; var seen := {}; var out := false
	for i in int(d.get("most", 1)):
		var t := C.nearest(p.pos, d.far, 0, seen); if t == null: break
		seen[t.eid] = true; var from := p.pos + (Fx.rv() * 0.7 if d.has("behind") else Vector3.UP * 0.2); if not p.fl & Mods.F_PHASE and not C._ray(from, t.center(), 1).is_empty(): continue
		out = true; var u: Vector3 = (t.center() - from).normalized(); p.dirv = u
		if d.has("ball"): _child(p, Mods.get_mod(d.ball), from, u, 1.0)
		else: Fx.beam(from, t.center(), [Color("ff5ce1"), Color("5cf2ff"), Color("ffe05c"), Color("8dff4a")][(p.burst + i) % 4], 0.22, 0.2); C._strike(p, t, u, t.center(), 1.0, false)
	p.burst += 1
	if out: Sfx.at("shoot", p.pos, -16.0, 1.3)
	else: p.tick = 0.15

func _bones(p: Combat.Proj, dt: float, src: Node3D) -> void:
	var C := Combat.I; var d := p.d; p.tick -= dt; p.retgt -= dt
	if p.retgt <= 0.0 or not is_instance_valid(p.tgt) or p.tgt.dead: p.retgt = 0.4; p.tgt = C.nearest(p.pos, 34.0, p.c.team, {}) if p.c.team == 0 else null
	var to := Vector3.ZERO; var gap := 0.0
	if is_instance_valid(p.tgt): to = p.tgt.global_position - p.pos; gap = Vector2(to.x, to.z).length() - p.tgt.rad - 1.0
	elif src: to = src.global_position + Vector3(cos(p.phase), 0, sin(p.phase)) * 2.5 - p.pos; gap = Vector2(to.x, to.z).length() - 0.4
	var f := Vector3(to.x, 0.0, to.z).normalized(); if f.length() > 0.1: p.dirv = f
	p.vel = f * d.s * clampf(gap, 0.0, 1.0); p.pos += p.vel * dt; var g := World.I.height(p.pos.x, p.pos.z, p.pos.y + 1.0) + 0.9; p.pos.y = lerpf(p.pos.y, g, 1.0 - exp(-dt * 12.0)) if absf(g - p.pos.y) < 12.0 else g
	if p.tick <= 0.0 and is_instance_valid(p.tgt) and not p.tgt.dead and gap < 0.9 and absf(p.tgt.center().y - p.pos.y) < 5.0 + p.tgt.half: p.tick = d.every; C._strike(p, p.tgt, f, p.tgt.center(), 1.0, true); Sfx.at("thwack", p.pos, -14.0, 1.4)

func _land(p: Combat.Proj) -> void:
	var C := Combat.I; p.col = p.col; Fx.debris(p.org, p.col, 16, 11.0); Fx.smoke(p.org, Color(0.75, 0.7, 0.68), 8, p.xr * 0.5); if World.I.cam_pos.distance_to(p.org) < 60.0: Fx.I.add_shake(clampf(p.xr * 0.05, 0.15, 0.9))
	if p.d.v == "piano": for k in 5: Sfx.at("bounce", p.org, -4.0, 0.5 + k * 0.22)
	if p.d.v == "arms": for k in 7: var a := k * TAU / 7; var q := C._floor(p.org + Vector3(cos(a), 0.0, sin(a)) * p.xr * 0.6 + Vector3.UP); Fx.beam(q, q + Vector3.UP * 5.0 + Fx.rv(), Color("8a3ad8"), 0.7, 0.45)
	C._finish(p, Vector3.UP, null)

func _fly(p: Combat.Proj, dt: float) -> void:
	var C := Combat.I; var d := p.d; if p.age >= p.life: p.dead = true; C._trigger(p, p.pos, p.dirv); return
	var was := p.pos; p.pos += p.dirv * d.s * dt; var burns: bool = d.has("burns"); var g := World.I.height(p.pos.x, p.pos.z, p.pos.y); p.pos.y = lerpf(p.pos.y, g + (9.0 if burns else 0.2), 1.0 - exp(-dt * 5.0)); p.vel = p.dirv * d.s
	if p.c.team == 0:
		for e in Enemies.I.list:
			if e.dead or p.hit.has(e.eid): continue
			var o: Vector3 = e.global_position - was; o.y = 0.0; var al := o.dot(p.dirv); if al < -e.rad or al > d.s * dt + 1.0 + e.rad: continue
			if (o - p.dirv * al).length() < p.r + e.rad and absf(e.center().y - p.pos.y) < (24.0 if burns else 6.0) + e.half: p.hit[e.eid] = true; C._strike(p, e, (p.dirv + Vector3.UP * 0.5).normalized(), e.center()); if p.trig == Mods.TRIG_HIT and p.sets < Power.SETS: C._trigger(p, e.center(), p.dirv, false)
	p.tick -= dt
	if burns:
		for i in 5: Fx.p(p.pos + p.dirv * 3.0, (Vector3.DOWN * 26.0 + p.dirv * 14.0 + Fx.rv() * 6.0), [Color("ff5a2a"), Color("ffb02a")][i % 2], 0.4, 0.9, 0.3, 0.0, 0.0, 0.8)
		if p.tick <= 0.0: p.tick = 0.17; C.add_zone("fire", C._floor(p.pos), 4.2, 4.0, 10.0 * p.c.dm, 0, Combat.world(p.c, Combat.LEFT))
	elif p.tick <= 0.0: p.tick = 0.1; Fx.smoke(p.pos, Color(0.6, 0.6, 0.65), 2, 1.2, 1.0); if World.I.cam_pos.distance_to(p.pos) < 40.0: Fx.I.add_shake(0.1)

func _ray_wide(p: Combat.Proj, from: Vector3, dir: Vector3, far: float, w: float, dmg: float, col: Color) -> void:
	var C := Combat.I; var h := C._ray(from, from + dir * far, 1); var to: Vector3 = h.position if h and not p.fl & Mods.F_PHASE else from + dir * far; for k in 3: Fx.beam(from, to, col if k == 0 else (p.col if k == 1 else Color.WHITE), w * (2.2 - 0.75 * k), 0.4 - 0.08 * k)
	Fx.light(from, col, 3.0, 14.0, 0.3); Sfx.at("laser", from, 2.0, 0.6); Sfx.at("boom", to, -6.0)
	var points := {}
	if p.c.team == 0:
		for e: Enemy in Enemies.I.list:
			if e.dead: continue
			if e.hoa_hit:
				var at := e.hoa_hit.cast(from, to, w)
				if at.is_finite(): points[e] = at
			elif Geometry3D.get_closest_point_to_segment(e.center(), from, to).distance_to(e.center()) < w + e.rad:
				points[e] = e.center()
	var l := points.keys()
	l.sort_custom(func(a, b): return points[a].distance_squared_to(from) < points[b].distance_squared_to(from)); var was := p.dmg; p.dmg = dmg
	for e in l: C._strike(p, e, dir, points[e]); if p.trig == Mods.TRIG_HIT and p.sets < Power.SETS: C._trigger(p, points[e], dir, false)
	p.dmg = was; if p.xr > 0.0: C._blow(p, points[l[0]] if not l.is_empty() else to)

const BREATH := 1.6
func _charge(p: Combat.Proj, _dt: float, src: Node3D) -> void:
	## Breathing in for as long as the button is held. Whoever cast it says when it is over, see _on_go.
	if src: p.pos = src.center() + Vector3.UP * 0.35 + p.dirv * 0.9; p.dirv = face(src, p.pos)
	var me := Combat.doer(p.c) if p.held else null; var held := me != null; var i: int = clampi(p.c.get("i", 0), 0, 1); var u := clampf(p.age / BREATH, 0.0, 1.0); for _k in 2: var o := Fx.rv() * (1.0 + 2.5 * u); Fx.p(p.pos + o, -o * 3.5, p.col, 0.28, 0.16 + 0.2 * u, 0.02)
	var goes_on: bool = me.holding[i] and p.age < BREATH if held else p.age < (BREATH + 0.5 if p.held else 0.35)
	if goes_on: return
	if not p.held: u = 1.0      # out of a trigger there is nobody to hold it
	if held: Net.send_all("gag", [p.dirv, u] + ([me.pid] if me is Mate else []))
	let_go(p, p.dirv, u)
func let_go(p: Combat.Proj, dir: Vector3, u: float) -> void:
	if p.dead: return
	p.dead = true; u = clampf(u, 0.2, 1.0); p.dirv = dir; _ray_wide(p, p.pos, dir, p.d.far, (0.4 + 2.4 * u) * p.size, p.dmg * u, Color("bff0ff")); Combat.I._trigger(p, p.pos + dir * 4.0, dir)

func pledge(c: Dictionary) -> void:
	## Somebody casts something, and every orb that is still growing gets its share of it.
	if c.team == 1: return
	veiled.erase(who(c)); var t: Array = c.tree
	if Player._asks(t, "shout") and is_instance_valid(c.get("src")) and not t[1].is_empty(): Fx.word(c.src.center() + Vector3.UP * 1.7, Loc.t(Mods.at(t[1][0][0]).name).to_upper() + "!", Mods.at(t[1][0][0]).c, true)
	for p in Combat.I.projs: if p.d.kind == "crowdfund" and p.vel == Vector3.ZERO and p.burst < 40 and not p.dead: p.burst += 1; p.xd += p.d.each * p.c.dm * p.m.get("dmul", 1.0); p.size += 0.05; Fx.sparks(p.pos, p.col, 6, 8.0)
func _crowd(p: Combat.Proj, _dt: float, src: Node3D) -> bool:
	if p.vel != Vector3.ZERO: return false      # it is on its way, like any other shot
	if src: p.pos = src.center() + Vector3.UP * (3.0 + p.size)
	p.ppos = p.pos; if randf() < 0.6: var o := Fx.rv() * 4.0; Fx.p(p.pos + o, -o * 2.0, p.col, 0.45, 0.25, 0.03)
	var me := Combat.doer(p.c); var m := me != null; if p.age < p.d.l - 0.05 or not m and p.held and p.age < p.d.l + 0.6: p.life = p.age + 1.0; return true
	var u := face(src, p.pos) if src and p.held else p.dirv; if m: Net.send_all("gag", [u, -1.0] + ([me.pid] if me is Mate else []))
	throw(p, u); return true
func throw(p: Combat.Proj, u: Vector3) -> void: p.vel = u * p.d.s * p.m.get("smul", 1.0); p.dirv = u; p.life = p.age + 4.0; p.org = p.pos; p.look = Vector3.ZERO; Sfx.at("wind", p.pos, 2.0, 0.6)

func _ready() -> void: Net.on("gag", _on_go)
func _on_go(from: int, a: Array) -> void:
	## Somebody else lets go of what they were holding.
	if a.size() == 3 and from == Net.host_id and a[2] is int and a[2] <= Mates.PID: from = a.pop_back()      # an AI teammate does
	if a.size() != 2 or not a[0] is Vector3 or not a[1] is float or not a[0].is_finite(): return
	var u: Vector3 = a[0].normalized(); if u.length() < 0.5: return
	for p in Combat.I.projs:
		if p.dead or who(p.c) != from: continue
		if a[1] >= 0.0 and p.d.kind == "charge" and p.held: let_go(p, u, a[1])
		elif a[1] < 0.0 and p.d.kind == "crowdfund" and p.held and p.vel == Vector3.ZERO: throw(p, u)

func gone(p: Combat.Proj, on: Node3D) -> bool:
	## The end of a shot. True: not yet.
	var C := Combat.I; var c := p.c; var src: Node3D = c.src if is_instance_valid(c.get("src")) else null
	match p.d.kind:
		"recall":
			if p.back or p.stuck: return false
			if c.team == 1: return false
			p.stuck = true; p.age = 0.0; p.life = 14.0; p.vel = Vector3.ZERO; p.pos = C._floor(p.pos) + Vector3.UP * 0.35 if on == null else p.pos; p.hit.clear(); if p.xr > 0.0: C._blow(p, p.pos)
			Fx.debris(p.pos, Color("8a7a66"), 6, 6.0); Sfx.at("thud", p.pos, -4.0); if p.trig == Mods.TRIG_HIT: C._trigger(p, p.pos + Vector3.UP * 0.3, p.dirv, false)
			return true
		"grapple":
			if Combat.doer(c) and (on != null or p.age < p.life):
				var pl := Combat.doer(c); var o: Vector3 = p.pos - pl.center(); pl.velocity = o.normalized() * clampf(o.length() * 2.1, 14.0, 38.0) + Vector3.UP * (5.0 if on == null else 3.0); pl.launched = true; pl.coyote = 0.0; Sfx.play("dash", -6.0)
	if p.d.has("returns") and on != null and not p.back and src and p.trig != Mods.TRIG_DEATH: go_home(p); return true
	if p.d.has("catch") and on == null and not p.back and src and p.age < p.life and p.split == 0:      # off a wall or the ground
		if p.xr > 0.0: C._blow(p, p.pos)
		C.element_at(p.pos, maxf(p.xr, 0.8), p.el, p); if p.trig == Mods.TRIG_HIT: C._trigger(p, p.pos, p.vel.normalized(), false)
		Fx.sparks(p.pos, p.col, 5, 6.0, 0.25); Sfx.at("bounce", p.pos, -10.0); p.vel *= -0.4; turn_back(p); return true
	if p.m.has("trophy") and not p.did and on == null and Combat.doer(c) and not c.has("prize"): c["prize"] = true; var w: Power = Combat.powers_of(Combat.doer(c))[clampi(c.get("i", 0), 0, 1)]; w.mana = minf(w.mana + maxf(p.d.mana, 0.0), w.pot.mana); Fx.word(p.pos, Loc.t("Well tried"), Color("6fb4ff"))
	return false
static func turn_back(p: Combat.Proj) -> void:
	p.back = true; p.hit.clear(); if p.d.has("catch"): p.life = p.age + 3.0; p.fl |= Mods.F_PHASE      # nothing keeps a Dodgeball from its way home
static func go_home(p: Combat.Proj) -> void: p.back = true; p.fl |= Mods.F_BOOMER; p.hit.clear(); p.pierce = 99; p.age = 0.0; p.life = 3.0; p.vel *= 0.4; p.g = 0.0
func caught(p: Combat.Proj) -> void:
	## It is back in your hand.
	if p.d.has("catch"): _stack(who(p.c), "catch", 4, 4.0); if mine(p.c): Sfx.play("pickup", -12.0, 1.0 + 0.12 * _count(who(p.c), "catch"))

static func bounce(p: Combat.Proj) -> void:
	if p.m.has("hot"): p.dmg += p.m.hot * p.d.share * p.c.dm * p.m.get("dmul", 1.0)
	if p.m.has("shark") and p.c.team == 0:
		var t := Combat.I.nearest(p.pos, 32.0, 0, p.hit); if t and Combat.I._ray(p.pos, t.center(), 1).is_empty(): p.aim = (t.center() - p.pos).normalized()
func drag(p: Combat.Proj, dt: float) -> void:
	## Magnetised: whoever it passes comes along for a while.
	p.pull -= dt; if p.pull > 0.0 or not p.c.auth or p.c.team == 1: return
	p.pull = 0.12; var u := Combat._head(p)
	for e in _near(p.pos, 3.2, 0): if not e.boss: Combat.I.bill(p.c, [e.eid, 0.0, 0, ((p.pos + u * 2.0 - e.center()).normalized() + u) * 4.5 * minf(p.m.drag, 3.0), 0])

# ------------------------------------------------------------------ a hit
static func seen(e: Node3D, m: Dictionary, aff: Dictionary) -> void:
	## What everybody can see of it, on every screen.
	if m.has("strip"): e.bare_until = now() + m.strip
	if m.has("glitter"): e.glitters = true
	if aff.has("hat") and not e.boss: e.hat_until = now() + aff.hat

func odds(e: Node3D, m: Dictionary, aff: Dictionary, c := {}) -> float:
	## How much harder it hits because of who is hit, and when. Asked before the damage is dealt.
	var k := 1.0; var id: int = e.eid
	if m.has("first") and e.hpf > 0.999: k *= 1.0 + m.first
	if m.has("last") and e.hpf < 0.34: k *= 1.0 + m.last
	var ai := c.has("mate"); var me: Node3D = Combat.doer(c) if ai else Game.player
	if m.has("hurt") and me and me.hp < me.max_hp * 0.5: k *= 1.0 + m.hurt
	if m.has("lucky"): var n := int(m.lucky + randf()); if n > 0: k *= 1.0 + 2.0 * n; Fx.sparks(e.center(), Color("ffd23f"), 10, 9.0)
	if m.has("otp") and not ai: k *= 1.0 + minf(m.otp * fight, 1.2 * m.otp / 0.04)
	if m.has("grudge") and not ai: k *= 1.0 + m.grudge * (minf(rage[1], 10.0) if rage[0] == id and now() - rage[2] < 5.0 else 0.0)
	if aff.has("prick"): var mark := "prick" if not ai else "prick%d" % c.mate; var q: Array = e.notes.get(mark, [0, -9.0]); var had: int = q[0] if q[1] > now() else 0; k *= 1.0 + aff.prick * had; e.notes[mark] = [mini(had + 1, 10), now() + 6.0]
	return k
var rage := [-1, 0, -9.0]      # whom you are angry with, how many hits it has been, and since when

func woes(e: Node3D, m: Dictionary, aff: Dictionary) -> Dictionary:
	## What goes to the host along with the damage, see Enemy.afflict.
	var out := {}
	for k in aff: if Enemy.WOES.has(k): out[k] = aff[k]
	if m.has("daze") and randf() < m.daze: out["stun"] = maxf(out.get("stun", 0.0), 0.7)
	if m.has("floaty"): out["aloft"] = maxf(out.get("aloft", 0.0), m.floaty)
	return out if not e.boss or out.has("bleed") else {}

func after(e: Node3D, dmg: float, m: Dictionary, aff: Dictionary, c: Dictionary) -> void:
	## It has landed. What it sets off does not set off anything itself.
	var id: int = e.eid; var fake: bool = e.is_dummy()
	rage = [id, rage[1] + 1 if rage[0] == id and now() - rage[2] < 5.0 else 1, now()]
	if m.has("linger"): owe(e, dmg * m.linger, 0.25, 16)
	if aff.has("scald"): owe(e, aff.scald, 0.25, 8)
	if m.has("echo"): owe(e, dmg * m.echo, 0.25)
	if m.has("spill") and not e.boss and not fake and dmg - e.hp > 1.0: todo.append(_spill.bind(e, dmg - e.hp, 5))
	if m.has("infect"): var s: Dictionary = sick.get_or_add(id, {"e": e, "t": 3.0, "dmg": 0.0, "k": m.infect, "gen": 0, "c": c}); s.dmg += dmg
	if m.has("tips") and not fake and not Game.practice and now() - tipped > 1.5 and randf() < m.tips: tipped = now(); Game.spawn_drop(e.center(), 1, [], -1)
	if aff.has("link"): var t := Combat.I.nearest(e.center(), 13.0, 0, {id: true}); if t: for q in [[e, t], [t, e]]: q[0].notes["link"] = [q[1], now() + aff.link]
	var l = e.notes.get("link")
	if l != null:
		if l[1] < now() or not is_instance_valid(l[0]) or l[0].dead: e.notes.erase("link")
		else: owe(l[0], dmg * 0.5, 0.1); Fx.beam(e.center(), l[0].center(), Color("c9d8ea"), 0.1, 0.12)
	if aff.has("mark"):
		var n: int = e.notes.get("mark", 0) + 1; e.notes["mark"] = n
		if n >= int(aff.mark): e.notes.erase("mark"); todo.append(_pop.bind(e.center(), aff.pop, c))
		else: Fx.word(e.center() + Vector3.UP * (e.half + 0.5), "%d / %d" % [n, aff.mark], Color("ffc04a"))
	if aff.has("mend"): pass

func after_mate(e: Node3D, dmg: float, m: Dictionary, aff: Dictionary, c: Dictionary) -> void:
	## The same for an AI teammate. What needs a purse, a run or a grudge of its own is not in here, see MateKit.
	if m.has("linger"): owe(e, dmg * m.linger, 0.25, 16, c)
	if aff.has("scald"): owe(e, aff.scald, 0.25, 8, c)
	if m.has("echo"): owe(e, dmg * m.echo, 0.25, 1, c)
	if m.has("spill") and not e.boss and not e.is_dummy() and dmg - e.hp > 1.0: todo.append(_spill.bind(e, dmg - e.hp, 5, c))
	if aff.has("mark"):
		var k := "mark%d" % c.mate; var n: int = e.notes.get(k, 0) + 1; e.notes[k] = n; if n >= int(aff.mark): e.notes.erase(k); todo.append(_pop.bind(e.center(), aff.pop, c))

func _pop(at: Vector3, dmg: float, c: Dictionary) -> void: Combat.I.explode(at, 4.4, dmg, 0, c, 9.0, Color("ffc04a")); Sfx.at("coin", at, -2.0, 0.8)
func _spill(e: Node3D, over: float, left: int, c := {}) -> void:
	var from: Vector3 = e.center() if is_instance_valid(e) else Vector3.INF; if not from.is_finite() or left <= 0: return
	var t := Combat.I.nearest(from, 14.0, 0, {e.eid: true}); if t == null: return
	Fx.bolt(from, t.center(), Color("fff0c0"), 0.25); pay(t, over, c); if not t.boss and over - t.hp > 1.0: todo.append(_spill.bind(t, over - t.hp, left - 1, c))

const TICK := 0.25
func owe(e: Node3D, dmg: float, delay: float, parts := 1, c := {}) -> void:
	## Damage that comes later. All that is due to one monster at one moment lands as one hit.
	if dmg <= 0.0: return
	var q: Dictionary = dues.get_or_add(e.eid if not c.has("mate") else Vector2i(e.eid, c.mate), {"e": e, "b": {}, "c": {} if not c.has("mate") else {"mate": c.mate}}); var t := int(now() / TICK) + maxi(roundi(delay / TICK), 1)
	for i in parts: q.b[t + i] = q.b.get(t + i, 0.0) + dmg / parts
func pay(e: Node3D, dmg: float, c := {}) -> void:
	if dmg <= 0.0 or not is_instance_valid(e) or e.dead: return
	if c.has("mate"): Combat.I.bill(c, [e.eid, dmg, 0, Vector3.ZERO, 0]); e.shown = 4.0; return
	Combat.I.hits.append([e.eid, dmg, 0, Vector3.ZERO, 0]); e.shown = 4.0; if dmg >= 0.5: Game.on_hit(false, dmg, e); Fx.number(e.center() + Vector3.UP * minf(e.half, 2.0) + Fx.rv() * 0.4, dmg, Color("ffb98a"))
func mend(p: Combat.Proj, at: Vector3) -> void:
	## Group Health Plan: whoever of you is near, on their own screen.
	for pl in Combat.judged(): if p.c.team == 0 and not pl.down and (pl == Combat.doer(p.c) or pl.center().distance_to(at) < 14.0): pl.heal(p.d.mend * p.m.get("dmul", 1.0), true)

func fell(e: Enemy, by: int) -> void:
	## A monster is gone, on every screen. by: whose hit it was.
	var l: Dictionary = e.last; var me := by == Net.my_id; dues.erase(e.eid)
	if sick.has(e.eid): var s: Dictionary = sick[e.eid]; sick.erase(e.eid); _burst_out(s, e.center())
	for p in Combat.I.projs.filter(func(q): return q.d.kind == "bones" and not q.dead and q.pos.distance_to(e.center()) < q.d.far):
		if Combat.I.projs.filter(func(q): return q.d.kind == "bones" and not q.dead and who(q.c) == who(p.c)).size() < 6: _child(p, p.d, e.global_position + Vector3.UP, p.dirv, 1.0); Combat.I.projs[-1].hit = {}; Fx.shell(e.center(), 1.6, p.col, 0.35)
		break
	if l.is_empty() or now() - l.t > 1.0 or not l.c.get("src") or not is_instance_valid(l.c.src): return
	if l.by == "frogs" and who(l.c) == by and Combat.I.projs.filter(func(q): return q.d.id == "frogs" and who(q.c) == by).size() < 14:
		for i in 2: var g := Mods.get_mod("frogs"); Combat.I._spawn(l.c, _plain(l.m), g, [g.i, 0, 0.0, null], e.center(), Vector3.FORWARD.rotated(Vector3.UP, e.eid + i * PI), 9)
	if not me: return
	if l.by == "opinion": Game.learn("opinion", 1)
	if l.m.has("interest"): Game.learn("interest", l.m.interest)
	if l.by == "vending" and not Game.practice and now() - poured > 20.0 and randf() < 0.25: poured = now(); Game.spawn_drop(e.center(), 0, [Loot.drink(Enemies.I.rng)], -1)
	if l.m.has("encore") and l.c.has("tree") and mine(l.c) and now() - encored > 0.5: encored = now(); _encore(l.c, e)

func _encore(c: Dictionary, e: Enemy) -> void:
	var t := Combat.I.nearest(e.center(), 30.0, 0, {e.eid: true}); if t == null: return
	var tree: Array = c.tree.duplicate(true); _strip(tree); var from := e.center(); Fx.word(from + Vector3.UP * 1.4, Loc.t("Encore!"), Color("ffd23f"), true)
	Game.player.send([2, tree, from, (t.center() - from).normalized(), randi(), c.dm, c.sp, c.get("xr", 1.0), c.spread, c.crit], c.get("affix", {}))
static func _strip(shot: Array) -> void:
	shot[0].erase("encore")
	for p in shot[1]: if p.size() > 6: p[6].erase("encore"); if p[3] != null: _strip(p[3])

func _burst_out(s: Dictionary, at: Vector3) -> void:
	## Pass It On: it bursts, and whoever stands next to it has it now. Three times at most, or it would never end.
	var dmg: float = s.dmg * s.k; Fx.boom(at, 4.0, 8, Color("a8ff5a")); Sfx.at("boom", at, -8.0, 1.3)
	for e in _near(at, 4.5, 0):
		pay(e, dmg); if s.gen < 2 and not sick.has(e.eid): sick[e.eid] = {"e": e, "t": 1.5, "dmg": dmg, "k": s.k, "gen": s.gen + 1, "c": s.c}

# ------------------------------------------------------------------ the clock
func _physics_process(dt: float) -> void:
	if World.I == null or World.I.env == null: return
	fight = fight + dt if now() - fought < QUIET else 0.0
	if not todo.is_empty(): var l := todo; todo = []; for f in l: f.call()
	var tick := int(now() / TICK)
	for id in dues.keys():
		var q: Dictionary = dues[id]; if not is_instance_valid(q.e) or q.e.dead: dues.erase(id); continue
		for t in q.b.keys(): if t <= tick: pay(q.e, q.b[t], q.c); q.b.erase(t)
		if q.b.is_empty(): dues.erase(id)
	for id in sick.keys():
		if not sick.has(id): continue
		var s: Dictionary = sick[id]; s.t -= dt; if not is_instance_valid(s.e) or s.e.dead: sick.erase(id); continue
		if randf() < dt * 12.0: Fx.p(s.e.center() + Fx.rv() * s.e.rad, Vector3(0, 1.5, 0), Color("a8ff5a"), 0.5, 0.2, 0.02)
		if s.t <= 0.0: sick.erase(id); _burst_out(s, s.e.center())
	for i in range(walls.size() - 1, -1, -1):
		var w: Dictionary = walls[i]; w.t -= dt; var u := smoothstep(0.0, 0.18, w.life - w.t) * smoothstep(0.0, 0.4, w.t); for b in w.n.get_children(): if b != w.body: b.position.y = lerpf(-SUNK, -0.2, u) + b.get_meta("y", 0.0)
		w.body.position.y = lerpf(-SUNK, 0.0, u); if w.life - w.t - dt < 0.18: _lift(w)
		if w.t <= 0.0: _unwall(i)
	for id in doors.keys():
		var w: Dictionary = doors[id]; w.t -= dt; for n in w.n: n.rotate_object_local(Vector3.BACK, dt * 2.0); n.scale = Vector3.ONE * clampf(w.t * 3.0, 0.05, 1.0); if randf() < 0.3: Fx.p(n.position + Fx.rv(), Vector3.ZERO, n.material_override.albedo_color, 0.4, 0.14, 0.02)
		if w.t <= 0.0: for n in w.n: n.queue_free(); doors.erase(id)
	for i in range(baits.size() - 1, -1, -1):
		if baits[i].down: baits[i].queue_free(); baits.remove_at(i)
		else: baits[i].global_position = baits[i].p.pos
	if desk > 0.0 and desk < now(): desk = -9.0; Game.recompute()
	_ghosts()

var _faded := {}
func _ghosts() -> void:
	## Whoever is hidden is only half there, and whoever is on leave is gold.
	for q in Game.crew():
		if not "rig" in q or q.rig == null: continue
		var h := hidden(q.pid); var g: bool = gilded.get(q.pid, -9.0) > now(); var k := 0.55 if h else 0.0
		if _faded.get(q.pid, 0.0) != k: _faded[q.pid] = k; q.rig.mat.set_shader_parameter("dissolve", k)
		if g and randf() < 0.5: Fx.p(q.center() + Fx.rv() * 0.7, Vector3.UP * 1.5, Color("ffd98a"), 0.5, 0.2, 0.02)
