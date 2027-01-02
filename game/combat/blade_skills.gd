class_name BladeSkills
extends RefCounted
## State belongs to a single local player. Only a real hand cast gets a ticket.
## Projectile modifiers can share a dictionary with a swing, never its rewards.
const CUTS := 10
const AMBER := Color("ffc75f")
const ICE := Color("82f6ff")
var last_use := [-10.0, -10.0]
var next_annual := -1.0
var claim_until := -1.0
var gray := 0.0
var wounds: Array[Vector2] = []  # expiry time and unrecovered HP, oldest first
var claim_at := -1.0
var guard_until := -1.0
var guard_at := -1.0
var counter_until := -1.0
var marked: Enemy
var mark_hand := -1
var mark_until := -1.0
var wave_at := -1.0
var third_target: Enemy
var count := 0
var previous_cast := {}
var step_at := -1.0
var anchor := Vector3.ZERO
var return_hand := -1
var return_until := -1.0
var travel_at := -1.0
var payback := 0.0
var pressed := [false, false]
var pending: Array = []

static func gap(from: Vector3, e: Enemy) -> float:
	if e.hoa_hit: return from.distance_to(e.hoa_hit.nearest(from))
	var off := e.center() - from
	off.y = maxf(0.0, absf(off.y) - e.hs)
	return maxf(0.0, off.length() - maxf(e.hr, e.rad))

static func pull(p: Combat.Proj, e: Enemy) -> Vector3:
	if Fx.I.now < e.blade_pull_at: return Vector3.ZERO
	e.blade_pull_at = Fx.I.now + 0.6
	var toward: Vector3 = p.c.src.center() - e.center()
	toward.y = 0.0
	return toward.normalized() * minf(maxf(toward.length() - 1.2, 0.0) * 5.0, 5.0 if e.elite >= 0 else 10.0)

func wound(pl: Player, lost: float) -> void:
	if Fx.I.now > claim_until: return
	var amount := minf(pl.max_hp - pl.hp - gray, lost * 0.35)
	if amount <= 0.0: return
	wounds.append(Vector2(Fx.I.now + 2.5, amount))
	gray += amount

func recovered(amount: float) -> void:
	while amount > 0.0 and not wounds.is_empty():
		var n := minf(wounds[0].y, amount)
		wounds[0].y -= n
		gray -= n; amount -= n
		if wounds[0].y <= 0.0001: wounds.pop_front()
	if wounds.is_empty(): gray = 0.0

func block(pl: Player, src, kb: Vector3) -> bool:
	if Fx.I.now > guard_until: return false
	var incoming: Vector3 = src.global_position - pl.global_position if is_instance_valid(src) and src is Node3D else -kb
	incoming.y = 0.0
	if incoming.normalized().dot(pl.aim_flat()) < 0.5: return false
	guard_until = -1.0
	counter_until = Fx.I.now + 2.0
	Fx.word(pl.center() + Vector3.UP, Loc.t("Refused Delivery"), ICE, true)
	Sfx.play("clang", -6.0)
	return true

func _target(pl: Player) -> Enemy:
	var best: Enemy
	var score := INF
	for e in Enemies.I.list:
		if e.dead or e.sealed(): continue
		var v: Vector3 = e.center() - pl.center()
		var dist := gap(pl.center(), e)
		var aim := pl.look_dir().dot(v.normalized())
		if dist > 12.0 or aim < 0.80 or not Combat.I._ray(pl.center(), e.center(), 1 | 8).is_empty(): continue
		var s := (1.0 - aim) * 60.0 + dist
		if s < score: best = e; score = s
	return best

func _move(pl: Player, to: Vector3) -> bool:
	# Respect cover, cliffs, ceilings and the player's actual collision volume.
	var from := pl.global_position
	if from.distance_to(to) > 18.0 or not Realms.inside(to) or Realms.walled(from, to): return false
	var ground := World.I.height(to.x, to.z, to.y)
	if absf(ground - to.y) > 1.6 or World.I.lava(to.x, to.z, ground): return false
	to.y = ground + 0.08
	if not Combat.I._ray(pl.center(), to + Vector3.UP * 0.95, 1 | 8).is_empty(): return false
	# A single straight capsule sweep digs into the ground on convex slopes.
	# Walk the collision shape along the terrain before moving the player.
	var steps := maxi(1, ceili(from.distance_to(to) / 0.75))
	var pose := pl.global_transform
	var lift := Vector3.UP * 0.18
	if pl.test_move(pose, lift): return false
	pose.origin += lift
	for i in range(1, steps + 1):
		var next := from.lerp(to, float(i) / steps)
		var floor_y := World.I.height(next.x, next.z, next.y)
		if absf(floor_y - next.y) > 1.6 or World.I.lava(next.x, next.z, floor_y): return false
		next.y = floor_y + 0.26
		if absf(next.y - pose.origin.y) > 0.9 or pl.test_move(pose, next - pose.origin): return false
		pose.origin = next
	if pl.test_move(pose, to - pose.origin): return false
	pl.global_position = to
	pl.velocity *= 0.4
	Fx.beam(from + Vector3.UP, to + Vector3.UP, ICE, 0.08, 0.18)
	return true

func back(pl: Player, i: int) -> bool:
	if i != return_hand or Fx.I.now > return_until or pl.down: return false
	var at := pl.center()
	if not _move(pl, anchor): return false
	return_hand = -1
	Fx.shell(at, 3.5, ICE, 0.22, true)
	if payback > 0.0: _wave(at, 3.5, payback * 0.35, 0, null, 4)
	Sfx.play("blink", -5.0)
	return true

func prepare(pl: Player, tree: Array, i: int, cycle: float) -> Dictionary:
	var now := Fx.I.now
	var rested: bool = now - last_use[i] >= 1.6
	last_use[i] = now
	var ticket := {}
	for part in tree[1]:
		var d := Mods.at(part[0])
		if not Melee.swings(d) or not Mods.hand_part(part): continue
		if ticket.is_empty(): ticket = {"cycle": cycle, "hand": i, "first": true, "annual": false, "trip": false}
		var m := Mods.with_own(Power.mods_of(tree, part), d)
		if m.has("annual") and not d.has("uses") and rested and now >= next_annual:
			ticket.annual = true
			next_annual = now + 1.6
			Fx.shell(pl.center(), 1.6, AMBER, 0.22)
		if m.has("reclaim"): claim_until = now + 2.5
		if m.has("decline") and now >= guard_at:
			guard_at = now + 2.2
			guard_until = now + 0.4
			Fx.shell(pl.center() + pl.aim_flat(), 1.25, ICE, 0.4)
		if d.kind not in ["swing", "whirl"]: continue
		if m.has("roundtrip") and pressed[i] and now >= travel_at:
			var target := _target(pl)
			if target and gap(pl.center(), target) > 2.0:
				var old := pl.global_position
				var delta := target.global_position - old
				delta.y = 0.0
				if _move(pl, old + delta.normalized() * maxf(delta.length() - target.rad - 1.4, 0.0)):
					anchor = old; return_hand = i; return_until = now + 1.2; travel_at = now + 2.4
					step_at = now + 0.8; ticket.trip = true; payback = 0.0
					Fx.shell(anchor + Vector3.UP * 0.3, 1.3, ICE, 1.2, true)
					Sfx.play("blink", -5.0)
		elif d.id != "divineblade" and m.has("advance") and now >= step_at and pl._wish().dot(pl.aim_flat()) > 0.25 and pl.is_on_floor():
			var target := _target(pl)
			if target:
				var dist := gap(pl.center(), target)
				var reach: float = d.reach * m.get("size", 1.0) * (1.0 + m.get("reach", 0.0))
				if dist > reach and dist <= reach + 3.0:
					var v := target.global_position - pl.global_position
					v.y = 0.0
					if _move(pl, pl.global_position + v.normalized() * minf(3.0, dist - 2.0)): step_at = now + 0.8
	if not ticket.is_empty():
		# A missed hand attack breaks the streak. Firing a gun does not.
		if previous_cast.get("first", false): count = 0
		previous_cast = ticket
	return ticket

func bonus(p: Combat.Proj, who: Enemy) -> float:
	var ticket: Dictionary = p.c.blade
	if not ticket.first or who.sealed(): return 0.0
	ticket.first = false
	var extra := 0.0
	if ticket.annual and p.m.has("annual") and not p.d.has("uses"): extra += 1.6
	if Fx.I.now <= counter_until:
		extra += 0.5
		counter_until = -1.0
	if p.m.has("strike3"):
		if not is_same(third_target, who): count = 0
		third_target = who
		count += 1
		if count == 3:
			count = 0
			ticket.sure = who
			Fx.word(who.center() + Vector3.UP, Loc.t("Three Strikes"), AMBER, true)
	elif count > 0: count = 0
	return extra

func landed(pl: Player, p: Combat.Proj, e: Enemy, damage: float, el: int, critical: bool, repeat: bool) -> void:
	if damage <= 0.0 or e.sealed(): return
	var who: Enemy = e.own if e is Boss.Part else e
	var now := Fx.I.now
	var ticket: Dictionary = p.c.blade
	if critical and p.m.has("critsip") and not who.is_dummy(): pl.sip(damage * 0.03)
	if repeat: return
	if ticket.trip and payback == 0.0 and return_hand == ticket.hand: payback = damage
	if not who.is_dummy() and p.m.has("reclaim") and gray > 0.0 and now >= claim_at and gap(pl.center(), e) < Melee.NEAR:
		var v := minf(gray, pl.max_hp * 0.025)
		claim_at = now + 0.5
		pl.sip(v)
	if ticket.has("stamp"): return
	ticket.stamp = true
	if is_same(marked, who) and mark_hand != ticket.hand and now <= mark_until and now >= wave_at:
		marked = null
		wave_at = now + 0.6
		_wave(e.center(), 4.0, damage * 0.4, el, e, 4)
	elif p.m.has("cosign"):
		marked = who; mark_hand = ticket.hand; mark_until = now + 3.0
		Fx.word(e.center() + Vector3.UP, Loc.t("Countersign"), AMBER, true)

func _wave(at: Vector3, r: float, damage: float, el: int, first: Enemy, limit: int) -> void:
	var seen := {}
	var c := {"auth": true, "src": Game.player, "team": 0, "dm": 1.0, "affix": {}}
	Fx.shell(at, r, Mods.ELEM_COLOR.get(el, ICE), 0.28, true)
	for e in ([first] + Enemies.I.list if first else Enemies.I.list):
		if e.dead or e.sealed() or gap(at, e) > r or not Combat.I._ray(at, e.center(), 1).is_empty(): continue
		var who: Enemy = e.own if e is Boss.Part else e
		if seen.has(who): continue
		seen[who] = true
		Combat.I._resolve(e, who, damage, el, Vector3.ZERO, e.center(), c)
		if seen.size() >= limit: break

# The extra cuts have their own collision checks. They never cast the row again.
# One delayed event per arc, even when that arc hits a crowd.
func repeat_arc(p: Combat.Proj, dir: Vector3, r: float, cone: float) -> void:
	if not p.hand: return
	if p.m.has("shrine"):
		var period: float = p.c.blade.cycle
		if p.d.kind == "whirl": period = p.d.get("beat", 0.155)
		pending.append({"p": p, "from": p.pos, "dir": dir, "r": r, "cone": cone, "dt": period / CUTS,
			"left": CUTS - 1, "elapsed": 0.0, "dmg": p.dmg, "target": null, "echo": false})
	if p.m.has("mini") and p.d.kind == "swing" and not p.c.blade.has("mini"):
		p.c.blade.mini = true
		pending.append({"p": p, "from": p.pos, "dir": dir, "r": r, "cone": cone, "dt": 0.22,
			"left": 1, "elapsed": 0.0, "dmg": p.dmg * 0.35, "target": null, "echo": true})

func repeat_impact(p: Combat.Proj, e: Enemy, dmg: float) -> void:
	# A lunge crosses the target once, and a hammer lands once. Rapid cuts
	# stay at that contact instead of moving the player ten times.
	pending.append({"p": p, "from": e.center(), "dir": p.dirv, "r": 0.0, "cone": 0.0, "dt": p.c.blade.cycle / CUTS,
		"left": CUTS - 1, "elapsed": 0.0, "dmg": dmg, "target": e, "echo": false})

func advance(pl: Player, dt: float) -> void:
	if pl.down:
		pending.clear(); wounds.clear()
		gray = 0.0; return_hand = -1; count = 0; marked = null
		return
	while not wounds.is_empty() and wounds[0].x <= Fx.I.now: recovered(wounds[0].y)
	for j in range(pending.size() - 1, -1, -1):
		var q: Dictionary = pending[j]
		q.elapsed += dt
		while q.left > 0 and q.elapsed + 0.00001 >= q.dt:
			q.elapsed -= q.dt; q.left -= 1
			_cut(pl, q)
		if q.left <= 0: pending.remove_at(j)

func _cut(pl: Player, q: Dictionary) -> void:
	var p: Combat.Proj = q.p
	if q.r == 0.0:
		if not is_instance_valid(q.target) or q.target.dead or gap(q.from, q.target) > 1.5:
			q.left = 0
			return
		if q.left % 3 == 0: Fx.beam(q.from - Vector3.RIGHT, q.from + Vector3.RIGHT, p.col, 0.06, 0.09)
		Combat.I.blade_cut(p, q.target, q.dmg, q.target.hoa_hit.nearest(q.from) if q.target.hoa_hit else q.target.center())
		return
	var at: Vector3 = q.from if q.echo else pl.center() + Vector3.UP * 0.2
	var dir: Vector3 = q.dir if q.echo or q.cone >= 360.0 else pl.look_dir()
	var r: float = q.r
	var spear: bool = p.d.id == "divineblade"
	if spear:
		if not q.echo: dir = at.direction_to(pl.attack_point(at))
		r = Melee.thrust_length(at, dir, r)
		if q.echo or q.left % 2 == 0: Melee.I.blade(at, dir, r, p, 0.07)
	elif q.echo or q.dt >= 0.03 or p.d.get("beat", 1.0) > 0.05 and q.left % 3 == 0:
		var old := p.pos; p.pos = at
		Melee.I.arc(p, dir, r, deg_to_rad(q.cone), 0.10)
		p.pos = old
	for e in Enemies.I.list:
		if e.dead: continue
		var point := Melee.contact(e, at, dir, r, q.cone, spear, p.size)
		if not point.is_finite() or not Combat.I._ray(at, point, 1 | 8 if spear else 1).is_empty(): continue
		if q.echo: Combat.I.raw_damage(e, q.dmg, 0, Vector3.ZERO, point, p.c)
		else: Combat.I.blade_cut(p, e, q.dmg, point)

static func rim(p: Combat.Proj, at: Vector3, dir: Vector3, r: float, cone: float) -> void:
	if not p.hand or not p.m.has("broomswing") or p.d.id == "divineblade": return
	var all := cone >= 360.0
	var outer := r + (1.5 if all else 0.0)
	var wide := minf(360.0, cone + 100.0)
	Melee.I.arc(p, dir, outer, deg_to_rad(wide), 0.15)
	for e in Enemies.I.list:
		if e.dead or Melee.contact(e, at, dir, r, cone).is_finite(): continue
		var point := Melee.contact(e, at, dir, outer, wide)
		if point.is_finite() and Combat.I._ray(at, point, 1).is_empty():
			Combat.I.raw_damage(e, p.dmg * 0.60, p.el, Vector3.ZERO, point, p.c, p.crit)

static func trail(p: Combat.Proj) -> void:
	if not p.hand or not p.tr or p.trail_count >= 3 or p.age < p.life * p.trail_count / 3.0: return
	p.trail_count += 1
	for el in [Mods.FIRE, Mods.TOX, Mods.OIL]:
		if p.tr & el:
			var zone: String = {Mods.FIRE: "fire", Mods.TOX: "tox", Mods.OIL: "oil"}[el]
			Combat.I.add_zone(zone, Combat.I._floor(p.pos), 1.5, 3.0, 6.0 * p.c.dm * Mods.n(p.m, "n_trail"), 0, Combat.world(p.c, Combat.LEFT))
