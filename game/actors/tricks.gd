class_name Tricks
## What monsters and bosses learn with the level of the place. Damage hardly tells one region from the next any more: this does. The deeper you go,
## the more tricks each of them knows, the denser their patterns are and the more often they use them.
##   monsters   know a few of POOL, on top of the attacks they carry. Two of a kind rarely know the same ones
##   bosses     have attacks of their own (Boss.ACTS), with more in them, and do two things at once (Boss.OVER)
## Patterns are made of slow, weak shots with a way through: each is about where you stand, not about how much it hurts. A shot of a pattern does
## less than any other hit, and Player.hurt() lets only the hardest of a volley count in full.
## The host decides and sends finished patterns (Enemies.volley), everybody else only draws them.

const FROM := 2.5              # the level, counted from 0, where they learn the first one
const EACH := 2.5              # and one more every so many levels
const FAR := 36.0              # from further away nobody bothers
const SHOT := 6.0              # damage of one shot of a pattern, before the level. An ordinary bullet has 9
const POOL := {
	"strafe": ["fan", "stream", "wall", "ring", "mortar", "dodge", "blink"], "leap": ["stomp", "ring", "mortar", "dash", "dodge", "parting"], "tank": ["stomp", "lanes", "fan", "ring", "mortar", "dash"],
	"fly": ["fan", "stream", "spiral", "ring", "mortar", "blink"], "turret": ["spiral", "ring", "wall", "fan", "lanes", "mortar"], "bomb": ["parting", "dodge", "blink"],
}
const PASSIVE := ["dodge", "blink", "dash", "parting"]      # what is no attack of its own
const DRY := ["stomp", "lanes"]                             # what needs ground to stand on

static func many(lv: float, elite: bool) -> int: return 0 if lv < FROM else mini(1 + int((lv - FROM) / EACH), 4) + int(elite)
static func dense(lv: float) -> float: return clampf((lv - FROM) / 7.5, 0.0, 1.25)      # 1 in the city, and a little more far up in the endless waves
static func press(bl: float) -> float: return clampf((bl - 1.0) / 9.0, 0.0, 1.25)       # the same for bosses, who start in the third region

static func learn(id: int, def: Dictionary, lv: float, elite: bool, wet := false) -> Array:
	## Everybody works out the same from the number of the monster, so a new host goes on with the same ones.
	var k := many(lv, elite); if k == 0 or not POOL.has(def.ai): return []
	var r := RandomNumberGenerator.new(); r.seed = hash([id, "tricks"])
	var l: Array = Floors._mix(r, POOL[def.ai].filter(func(t): return not def.has(t) and not (wet and t in DRY)))
	var at := l.find_custom(func(t): return not t in PASSIVE); if at > 0: l.push_front(l.pop_at(at))      # the first one is always an attack
	return l.slice(0, k)

# ------------------------------------------------------------------ shots
static func ammo(deck: Array, el := 0) -> Array:
	## [module, element]: the first plain bullet somebody carries, in the colours of whatever else they have.
	var id := ""; var hot := el
	for q in deck:
		if not q is String: continue
		var m := Mods.get_mod(q); if m.is_empty(): continue
		if not Mods.is_shot(m): hot |= int(m.get("m", {}).get("el", 0)); continue
		hot |= int(m.e)
		if id == "" and m.type == Mods.T.PROJ and m.d > 0.0 and m.s > 0.0 and m.x <= 0.0 and m.n <= 1 and m.home <= 0.0 and m.kind in ["", "ball"] and not m.get("melee", false) and int(m.get("fl", 0)) == 0 and m.l > 0.3: id = q
	for b in [1, 2, 4, 8, 16]: if hot & b: hot = b; break
	return [id if id != "" else "pulse", hot & 31]

static func bullet(a: Array, speed: float, reach: float, dmg := SHOT) -> Array:
	## One shot of a pattern: straight, slow, and always as strong as the others.
	var d := Mods.get_mod(a[0]); var m := {"smul": speed / (d.s * 0.75), "lmul": reach / speed / d.l, "dmul": dmg / d.d, "grav": -d.g, "spread": -d.sp}
	if a[1] != 0: m["el"] = a[1]
	return [m, [[d.i, 0, 0.0, null]], []]

static func fire(e: Enemy, tree: Array, l: PackedVector3Array) -> void:
	## There is a limit to what may be in the air, so that nobody's own shots have to make room and there is always a way through.
	if not is_instance_valid(e) or l.is_empty() or Combat.I.foes + l.size() / 2 > Combat.FOES: return
	Net.cast_all("evolley", [e.eid, tree, randi(), l])

static func _up(dir: Vector3) -> Vector3: var s := dir.cross(Vector3.UP); return s.normalized().cross(dir).normalized() if s.length() > 0.05 else Vector3.RIGHT
static func fan(from: Vector3, dir: Vector3, n: int, arc: float, off := 0.0) -> PackedVector3Array:
	var l := PackedVector3Array(); var up := _up(dir)
	for i in n: l.append(from); l.append(dir.rotated(up, arc * ((i + off) / maxf(n - 1, 1) - 0.5)))
	return l
static func circle(from: Vector3, dir: Vector3, n: int, off := 0.0, r := 0.0) -> PackedVector3Array:
	var l := PackedVector3Array(); var up := _up(dir)
	for i in n: var u := dir.rotated(up, TAU * (i + off) / n); l.append(from + u * r); l.append(u)
	return l
static func row(from: Vector3, dir: Vector3, n: int, step: float, gaps: Array, off := randf() - 0.5) -> PackedVector3Array:
	## Side by side. Each gap leaves out two of them, which is wide enough to walk through. off: shifted by so many steps, or whoever stands right in
	## the middle would always fit between two of them.
	var l := PackedVector3Array(); var side := dir.cross(Vector3.UP).normalized()
	for i in n: if not gaps.any(func(g): return i == g or i == g + 1): l.append(from + side * (i + off - (n - 1) * 0.5) * step); l.append(dir)
	return l

# ------------------------------------------------------------------ monsters
static var free_at := 0.0      # nobody starts while somebody else is just starting: a pack plays in turns
static func ready(e: Enemy) -> bool:
	return (Fx.I.now >= free_at or free_at > Fx.I.now + 2.0) and Combat.I.foes < Combat.FOES * 0.75
static func choose(e: Enemy) -> String:
	var l: Array = e.tricks.filter(func(t): return not t in PASSIVE and t != e.last_trick); if l.is_empty(): l = e.tricks.filter(func(t): return not t in PASSIVE)
	if l.is_empty(): return ""
	free_at = Fx.I.now + lerpf(0.7, 0.3, minf(e.edge, 1.0)); return l[randi() % l.size()]
static func pause(e: Enemy) -> float: return lerpf(7.0, 3.4, minf(e.edge, 1.0)) * randf_range(0.8, 1.25)

static func play(e: Enemy, what: String) -> void:
	## Host only, at the end of the wind-up.
	var k := e.edge; var dir := e.aim_dir; var p := e.target; var t := bullet(e.ammo, 15.0 + 4.0 * k, 34.0); var again := func(s: float, f: Callable) -> void: e.later(s, func(): if is_instance_valid(e.target): f.call())
	match what:
		"fan":                 # the second one covers the gaps of the first
			var n := 4 + int(5.0 * k); fire(e, t, fan(e.muzzle(), dir, n, 1.25))
			for i in 1 + int(k): again.call(0.42 * (i + 1), func(): fire(e, t, fan(e.muzzle(), e._lead(e.target.center() - e.center()), n - (i + 1) % 2, 1.25 - 0.14 * ((i + 1) % 2))))
		"stream":              # each is aimed anew: keep moving, and not in a straight line
			for i in 5 + int(7.0 * k): again.call(0.13 * i, func():
				e.lead_skill = 0.2 + 0.5 * (i % 3); var u := e._lead(e.target.center() - e.center()); e.aim_dir = u; fire(e, bullet(e.ammo, 24.0 + 5.0 * k, 38.0), PackedVector3Array([e.muzzle(), u])))
		"ring":
			var n := 10 + int(8.0 * k)
			for i in 1 + int(2.0 * k): again.call(0.5 * i, func(): fire(e, t, circle(e.center(), dir, n, 0.5 * (i % 2), e.rad + 0.3)))
		"spiral":
			var arms := 2 + int(2.0 * k); var way := 1.0 if randf() < 0.5 else -1.0
			for i in 9 + int(9.0 * k): again.call(0.12 * i, func(): fire(e, t, circle(e.center(), dir, arms, way * i * 0.055 * arms, e.rad + 0.3)))
		"wall":
			var n := 8 + int(5.0 * k)
			for i in 1 + int(1.6 * k): again.call(0.6 * i, func(): fire(e, t, row(e.muzzle(), (e.target.center() - e.muzzle()).normalized(), n, 1.9, [randi_range(1, n - 3)])))
		"mortar":              # one where you are heading, the others where you would turn to
			for i in 2 + int(3.0 * k): e.mark(ahead(p, 0.8) + (Vector3.ZERO if i == 0 else Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(4.5, 8.0)), 2.9, 1.0 + 0.16 * i, 12.0)
		"stomp":
			e.mark(e.global_position, 3.4, 0.55, 12.0)
			for i in 1 + int(1.5 * k): e.later(0.55 + 0.55 * i, func(): Net.cast_all("ring", [e.eid, _low(e.global_position), 18.0 + 8.0 * k, 15.0, 11.0, e.ammo[1]]))
		"lanes":
			var n := 3 + int(3.0 * k); var flat := Vector3(dir.x, 0, dir.z).normalized()
			for w in 1 + int(1.4 * k): e.later(0.75 * w, func(): for i in n: Net.cast_all("line", [e.eid, _low(e.global_position), flat.rotated(Vector3.UP, TAU * (i + 0.5 * w) / n), 26.0, 1.4, 0.95, 13.0, e.ammo[1]]))

static func part(e: Enemy) -> void:
	## Its last word: a slow circle from where it stood.
	fire(e, bullet(e.ammo, 11.0, 20.0), circle(e.center(), Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU), 8 + int(6.0 * e.edge), 0.0, e.rad))

static func _low(q: Vector3) -> Vector3: return Vector3(q.x, World.I.height(q.x, q.z, q.y) + 0.1, q.z)
static func ahead(p: Node3D, t: float) -> Vector3:
	## Where somebody will be. On the ground if that is near, in the air if not.
	var v: Vector3 = p.velocity; v.y *= 0.4; var q: Vector3 = p.center() + v.limit_length(20.0) * t; var g := _low(q); return g if q.y - g.y < 3.0 else q

# ------------------------------------------------------------------ bosses
static func wait(b: Boss, k: float) -> float: return lerpf(10.0, 4.6, minf(k, 1.0)) * (1.0 if b.phase == 1 else 0.8) * (0.75 if b.hpf < 0.3 and k > 0.5 else 1.0) * randf_range(0.85, 1.15)
static func mouth(b: Boss) -> Vector3:
	## Bosses are taller than houses. A pattern leaves them at the height of whoever it is for.
	var g := _low(b.position).y; var c := b.center(); return Vector3(c.x, clampf(b.target.center().y, g + 1.0, maxf(c.y + b.half, g + 1.2)), c.z)
