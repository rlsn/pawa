class_name Sigs
extends Node3D
## What the modules of the three hidden bosses do: Fine Print, Legacy Code and Deepfake.
## Every client keeps the same books, so replays and copies look alike everywhere. Only the caster's client deals damage.

static var I: Sigs
const PRINT_T := 3.0           # seconds a contract runs
const PRINT_K := 0.4           # and what part of the damage it charges again
const AGAIN_K := 0.7
const COPY_T := 7.0            # how long a copy of you lasts
const COPY_WAIT := 11.0        # from one copy to the next


class Decoy extends Node3D:
	var pid := -1              # it is nobody, so nothing that hits it is sent to anybody
	var pname := ""; var rig: Rig; var velocity := Vector3.ZERO; var down := false; var t := COPY_T; var spd := 0.0
	func center() -> Vector3: return global_position + Vector3.UP * 0.95
	func can_be_hit() -> bool: return false
	func hurt(_a, _b, _c, _d, _e := false) -> void: pass

var prints := {}               # monster id -> [monster, seconds left, damage so far]
var past := {}                 # who -> their last two casts
var decoys := {}               # player id -> Decoy
var rested := {}               # player id -> when they can make another

func _init() -> void: I = self

# ------------------------------------------------------------------ casts
static func _has(tree: Array, i: int) -> bool: return tree[1].any(func(e): return Mods.at(e[0]).i == i or e[3] != null and _has(e[3], i))
static func _key(c: Dictionary) -> String:
	if not is_instance_valid(c.src): return ""
	return "e%d" % c.src.eid if c.src is Enemy else ("p%d" % c.src.pid if "pid" in c.src else "")

func note(c: Dictionary, tree: Array, origin: Vector3, dir: Vector3) -> void:
	## Everything anybody casts by hand passes here first.
	if c.get("i", 0) > 1: return
	var k := _key(c); if k == "": return
	if not _has(tree, Mods.idx("legacycode")): var l: Array = past.get_or_add(k, []); l.push_front(tree); if l.size() > 2: l.pop_back()
	if c.team != 0 or not decoys.has(c.src.pid) or _has(tree, Mods.idx("decoy")): return
	var d: Decoy = decoys[c.src.pid]; var h := Combat.I._ray(origin, origin + dir * 80.0, 1 | 4 | 8); var at: Vector3 = h.position if h else origin + dir * 80.0
	var from := d.center() + Vector3.UP * 0.4; var u := (at - from).normalized(); from += u * 0.6
	var c2 := c.duplicate(); c2.dm = c.dm * 0.5; c2.src = d; c2["ghost"] = true; c2.rng = RandomNumberGenerator.new(); c2.rng.seed = c.rng.seed + 1
	d.rig.arm["l" if c.get("i", 0) == 0 else "r"] = 1.0; d.rig.rotation.y = atan2(-u.x, -u.z); Combat.I.shoot(c2, tree, from, u, 0)

static func _shots(tree: Array) -> int: return tree[1].reduce(func(n, e): return n + (roundi(e[5]) if e.size() > 5 else 1) + (_shots(e[3]) if e[3] != null else 0), 0)

static func few(shot: Array) -> Array:
	## Many copies of Legacy Code run as a few that count for all of them: each brings back two whole casts.
	var i := Mods.idx("legacycode"); var is_it := func(e: Array) -> bool: return Mods.at(e[0]).i == i and e[3] == null
	var l: Array = shot[1].filter(is_it); if l.size() <= Combat.AGAIN: return shot
	var all: float = l.reduce(func(n, e): return n + (e[5] if e.size() > 5 else 1.0), 0.0); var out := shot.duplicate(); out[1] = shot[1].filter(func(e): return not is_it.call(e))
	for k in Combat.AGAIN: out[1].append([l[0][0], l[0][1], l[0][2], null, l[0][4] if l[0].size() > 4 else 1.0, all / Combat.AGAIN] + l[0].slice(6))
	return out

func again(p: Combat.Proj, dir: Vector3, depth: int) -> void:
	## Legacy Code. What it runs never contains itself, so this ends.
	var l: Array = past.get(_key(p.c), []); Fx.shell(p.pos, 1.1, p.col, 0.2)
	if l.is_empty(): l = [[{}, [[Mods.idx("pulse"), 0, 0.0, null]], []]]
	for t in l:
		var s: Array = t.duplicate(); var more := func(m: Dictionary) -> Dictionary: m = Mods.merge(m.duplicate(), p.m); m["dmul"] = m.get("dmul", 1.0) * AGAIN_K * p.m.get("times", 1.0); m.erase("times"); return m
		s[0] = more.call(t[0]); s[1] = t[1].map(func(e): return e if e.size() < 7 else e.slice(0, 6) + [more.call(e[6])])
		Combat.I.shoot(p.c, s, p.pos, dir, depth + Combat.STAGE)

# ------------------------------------------------------------------ fine print
func tally(e: Node3D, dmg: float, fl: int) -> void:
	var q = prints.get(e.eid)
	if q != null: q[2] += dmg
	elif fl & Mods.F_PRINT and not e.dead: prints[e.eid] = [e, PRINT_T, dmg]; Fx.shell(e.center(), e.rad * 1.5, Color("ffe9a8"), 0.25)

func _physics_process(dt: float) -> void:
	for k in prints.keys():
		var q: Array = prints[k]; q[1] -= dt
		if not is_instance_valid(q[0]) or q[0].dead: prints.erase(k); continue
		var e: Node3D = q[0]
		if randf() < dt * 10.0: Fx.p(e.center() + Fx.rv() * e.rad * 1.3, Vector3(0, 1.6, 0), Color("fff6d8"), 0.7, 0.2, 0.14, 0.0, 1.0, 0.2, 0.0, 1.0, 3.0)
		if q[1] > 0.0: continue
		prints.erase(k); var due: float = q[2] * PRINT_K; if due < 1.0: continue
		Combat.I.hits.append([e.eid, due, 0, Vector3.ZERO, 0]); e.flash = 1.0; e.shown = 4.0; Game.on_hit(false, due)
		Fx.number(e.center() + Vector3.UP * minf(e.rad, 3.0), due, Color("ffe27a"), true); Fx.sparks(e.center(), Color("ffe9a8"), 16, 12.0); Fx.shell(e.center(), e.rad * 2.2, Color("ffe27a"), 0.3); Sfx.at("coin", e.center(), -6.0, 0.8)
	for k in decoys.keys():
		var d: Decoy = decoys[k]; d.t -= dt
		if d.t <= 0.0 or not Game.playing: Fx.shell(d.center(), 1.8, Color("ff3df2"), 0.3); Fx.debris(d.center(), Color("ff3df2"), 10, 5.0); d.queue_free(); decoys.erase(k)

func _process(dt: float) -> void:
	for d: Decoy in decoys.values():
		d.rig.swim = Geo.where(d.position) == 3; d.rig.under = d.rig.swim; d.rig.busy = true; d.rig.animate(dt, 0.0)
		var bad := fmod(Fx.I.now, 0.9) < 0.12 or d.t < 1.2 and fmod(Fx.I.now, 0.16) < 0.08; d.rig.fx(0.0, Color("ff3df2", 0.9 if bad else 0.35)); d.rig.position.x = randf_range(-0.12, 0.12) if bad else 0.0

# ------------------------------------------------------------------ deepfake
func copy(p: Combat.Proj, dir: Vector3) -> void:
	var c := p.c; if not is_instance_valid(c.src): return
	if c.team == 1:
		if Net.is_host and Enemies.I.units.filter(func(e): return e.type == "fake").size() < 4: Enemies.I.spawn("fake", p.pos + dir * 3.0, maxf(c.src.level - 1.0, 0.0))
		return
	if not "pid" in c.src or c.src.pid < 0: return
	var id: int = c.src.pid
	if Fx.I.now < rested.get(id, -1.0):
		if c.auth: Fx.number(p.pos, 0, Color("ff8af4"), false, Loc.t("Still rendering"))
	else:
		rested[id] = Fx.I.now + COPY_WAIT; if decoys.has(id): decoys[id].queue_free()
		var d := Decoy.new(); d.pname = Game.name_of(id); d.rig = Look.of(c.src); d.add_child(d.rig); add_child(d); var f := Vector3(dir.x, 0, dir.z).normalized() if absf(dir.y) < 0.98 else Vector3.FORWARD
		var h := Combat.I._ray(p.pos, p.pos + f * 2.6, 1 | 8); var at: Vector3 = (h.position - f * 0.5) if h else p.pos + f * 2.6; var g := Combat.I._floor(at)
		d.global_position = g if at.y - g.y < 7.0 and Geo.where(at) != 3 else at - Vector3.UP * 0.95; d.rig.rotation.y = atan2(-f.x, -f.z); decoys[id] = d
		Fx.shell(d.center(), 2.2, Color("ff3df2"), 0.35); Sfx.at("blink", d.center(), -4.0, 1.3)

func prey() -> Array:
	## Whom monsters go for. A copy stands in for its owner.
	return Game.players().map(func(p): return decoys[p.pid] if decoys.has(p.pid) and not p.down else p) + Gags.I.baits + Goals.I.relics()

func clear() -> void:
	prints.clear(); past.clear(); rested.clear()
	for d in decoys.values(): d.queue_free()
	decoys.clear()
