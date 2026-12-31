class_name Tricks
## What monsters, elites and bosses learn with the level of the place. Damage hardly tells one region from the next any more: this does. The deeper you go,
## the more tricks each of them knows, the denser their patterns are and the more often they use them.
##   monsters   have a signature on top of the attacks they carry, another one for each kind (Signs), and deeper down a habit or two of POOL
##   elites     have the signature of their kind and powers of their own (ELITES): one in the first tier and one more in each of the next
##   bosses     have attacks of their own (Boss.ACTS)
## Patterns are a small bullet hell (Barrage) of slow, weak shots with a way through: each is about where you stand, not about how much it hurts. A shot of
## a pattern does no more than the weakest other hit, and Player.hurt() lets only the hardest of a volley count in full.
## The host decides and sends finished volleys (Enemies "espray"), everybody else only draws them.

const FROM := 0.9              # the level, counted from 0, where they learn their signature: that is the second region
const EACH := 2.5              # and one habit more every so many levels
const FAR := 36.0              # from further away nobody bothers
const SHOT := 12.5             # damage of one shot of a pattern, before the level: eight of them are the end of you, see Floors.hit
const SIGN := "sign"
const POOL := {
	"strafe": ["dodge", "blink", "parting"], "leap": ["dash", "dodge", "parting"], "tank": ["dash", "parting"], "fly": ["blink", "dash", "parting"], "turret": ["parting"], "bomb": ["parting", "dodge", "blink"],
}
const DRY := ["lances", "bombs"]                            # what needs ground to stand on
## The powers of elites. What each one does is in power().
const ELITES := ["nova", "bloom", "pinwheel", "crescents", "cage", "lances", "hail", "curtain", "swarm", "bombs", "echo", "orbit"]

static func heat(l: float) -> float:
	## How much of a bullet hell a place is, by the level of the region counted from 0: a little in the first two, where nobody has a build yet, a big step
	## up in the third, and from there on more and more until the city. 1 is what the attacks are written for. That is still below LADY CLAUDE, and nobody
	## gets beyond it: she is the peak.
	return lerpf(0.08, 0.2, clampf(l, 0.0, 1.0)) if l <= 1.0 else (lerpf(0.2, 0.45, l - 1.0) if l <= 2.0 else lerpf(0.45, 1.0, clampf((l - 2.0) / 8.0, 0.0, 1.0)))
static func many(lv: float) -> int: return 0 if lv < FROM else mini(1 + int((lv - FROM) / EACH), 4)
static func dense(lv: float) -> float: return heat((lv - 0.2) / 0.85) + clampf((lv - 9.0) * 0.02, 0.0, 0.2)      # for monsters, who are a little under the level of their region (Enemies.level_at). A little more far up in the endless waves
static func rush(lv: float) -> float: return Floors.rush(Floors.place(lv))      # for monsters
static func press(bl: float) -> float: return clampf((bl - 1.0) / 9.0, 0.0, 1.0)        # what else a boss can do, from the third region on

static func learn(id: int, type: String, def: Dictionary, lv: float, rank := 0, wet := false) -> Array:
	## Everybody works out the same from the number of the monster, so a new host goes on with the same ones. rank: the tier of an elite.
	var r := RandomNumberGenerator.new(); r.seed = hash([id, "tricks"])
	if rank > 0: return [SIGN] + Floors._mix(r, ELITES.filter(func(t): return not (wet and t in DRY))).slice(0, rank)
	var k := many(lv); if k == 0 or not Signs.INK.has(type): return []
	return [SIGN] + Floors._mix(r, POOL[def.ai].filter(func(t): return not def.has(t))).slice(0, k - 1)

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

const HUE := {0: [3, 1], 1: [0, 1], 2: [10, 5], 4: [4, 5], 8: [8, 1], 16: [9, 5]}      # Barrage.TINT, by element
static func spray(e: Enemy, d: Dictionary) -> void:
	## One volley of a monster or an elite, in the colours of what it carries.
	if not is_instance_valid(e) or e.dead: return
	var h: Array = HUE.get(e.ammo[1], HUE[0]); Net.cast_all("espray", [e.eid, {"c": h[0], "c2": h[1], "look": Barrage.PETAL, "size": 0.56, "dmg": SHOT, "el": e.ammo[1], "life": 4.0}.merged(d, true)])
static func fire(e: Enemy, speed: float, reach: float, l: PackedVector3Array, o := {}) -> void:
	## The same shot from many places. l: where from and which way, in turn.
	if l.is_empty(): return
	var p := PackedVector3Array(); var q := PackedVector3Array()
	for i in range(0, l.size() - 1, 2): p.append(l[i]); q.append(l[i + 1])
	spray(e, {"f": "list", "at": l[0], "p": p, "q": q, "s": speed, "r0": 0.0, "life": reach / speed}.merged(o, true))

static func _up(dir: Vector3) -> Vector3: var s := dir.cross(Vector3.UP); return s.normalized().cross(dir).normalized() if s.length() > 0.05 else Vector3.RIGHT
static func fan(from: Vector3, dir: Vector3, n: int, arc: float, off := 0.0) -> PackedVector3Array:
	var l := PackedVector3Array(); var up := _up(dir)
	for i in n: l.append(from); l.append(dir.rotated(up, arc * ((i + off) / maxf(n - 1, 1) - 0.5)))
	return l
static func circle(from: Vector3, dir: Vector3, n: int, off := 0.0, r := 0.0) -> PackedVector3Array:
	var l := PackedVector3Array(); var up := _up(dir)
	for i in n: var u := dir.rotated(up, TAU * (i + off) / n); l.append(from + u * r); l.append(u)
	return l

# ------------------------------------------------------------------ monsters
static var free_at := 0.0      # nobody starts while somebody else is just starting: a pack plays in turns. Elites do not wait for anybody
static func ready(e: Enemy) -> bool: return e.elite >= 0 or Fx.I.now >= free_at or free_at > Fx.I.now + 2.0
static func choose(e: Enemy) -> String:
	var l: Array = e.tricks.filter(func(t): return (t == SIGN or t in ELITES) and t != e.last_trick); if l.is_empty() and SIGN in e.tricks: l = [SIGN]
	if l.is_empty(): return ""
	if e.elite < 0: free_at = Fx.I.now + lerpf(0.7, 0.2, e.rush)
	return l[randi() % l.size()]
static func pause(e: Enemy) -> float: return (lerpf(5.4, 3.0, e.rush) * [1.0, 1.0, 0.84, 0.7][e.rank] if e.elite >= 0 else lerpf(6.6, 2.7, e.rush)) * randf_range(0.8, 1.25)

static func play(e: Enemy, what: String) -> void:
	## Host only, at the end of the wind-up.
	if what in ELITES: power(e, what)
	else: Signs.play(e)

static func power(e: Enemy, what: String) -> void:
	## What elites do, in the colour of what is wrong with them and each with a shape of its own. More shots with every tier and every level, and sooner after each other, but each of them hurts no more than that of anybody else.
	var k := e.edge; var t := e.rank; var p := e.target; var way := 1.0 if randf() < 0.5 else -1.0; var a0 := randf() * TAU; var gap := lerpf(1.45, 1.0, minf(k, 1.0)); var v := lerpf(0.86, 1.0, minf(k, 1.0))
	var n := func(x: float) -> int: return maxi(roundi(x * lerpf(0.45, 1.0, minf(k, 1.0)) * (0.8 + 0.2 * t)), 2)
	var beat := func(step: float, times: int, f: Callable) -> void: for i in times: e.later(step * gap * i, func(): if is_instance_valid(e.target): f.call(i))
	var o := func() -> Vector3: return Vector3(e.center().x, clampf(e.target.center().y, _low(e.global_position).y + 0.9, e.center().y + 3.0) if not e.flying else e.target.center().y, e.center().z)      # at the height of whoever it is for
	var to := func(q: Vector3) -> Vector3: var u: Vector3 = e.target.center() + e.target.velocity * 0.2 - q; u.y = 0.0; return u.normalized() if u.length() > 0.1 else Vector3.FORWARD
	var dir := func(a: float) -> Vector3: return Vector3(sin(a), 0, cos(a))
	match what:
		"nova":      # full circles, each in the gaps of the last
			beat.call(0.5, 1 + t, func(i): var m: int = n.call(26.0); spray(e, {"look": Barrage.STAR, "f": "ring", "at": o.call(), "u": dir.call(a0 + PI * i / m), "n": m, "h": 1 + int(t > 2), "s": 11.0 * v, "r0": e.rad}))
		"bloom":     # a flower that opens around you
			beat.call(0.7, 1 + t, func(i): spray(e, {"f": "ring", "at": o.call(), "u": dir.call(a0 + i * 0.3), "n": n.call(40.0), "star": 5.0, "amp": 0.3, "s": 9.0 * v, "r0": e.rad, "life": 5.0}))
		"pinwheel":
			beat.call(0.12, 14 + 5 * t, func(i): spray(e, {"look": Barrage.PEARL, "f": "ring", "at": o.call(), "u": dir.call(a0 + way * i * 0.17), "n": 2 + t, "s": 10.0 * v, "r0": e.rad}))
		"crescents":      # they curve, one way and then the other
			beat.call(0.42, 2 + t, func(i): var c: Vector3 = o.call(); spray(e, {"look": Barrage.MOON, "f": "ring", "at": c, "u": to.call(c), "n": n.call(11.0), "arc": 1.7, "s": 12.0 * v, "w": 1.6 * way * (1.0 if i % 2 else -1.0), "r0": e.rad}))
		"cage":      # closes in on where you are. One side stays open
			beat.call(0.85, t, func(i): var r := 15.0; spray(e, {"look": Barrage.CROSS, "f": "ring", "at": e.target.center(), "u": dir.call(a0 + i * 2.1), "arc": TAU * 0.8, "n": n.call(30.0), "s": -7.0 * v, "r0": r, "life": r / (7.0 * v)}))
		"lances":
			beat.call(0.6, 1 + t, func(i): var g := ahead(e.target, 0.6); for q in 1 + int(k > 0.4 and i % 2 == 0): var u: Vector3 = dir.call(a0 + i * 0.7 + q * PI * 0.5); Net.cast_all("line", [e.eid, _low(g - u * 13.0), u, 26.0, 1.3, 1.0, 7.0, e.ammo[1]]))
		"hail":      # from above, all around you
			beat.call(0.3, 3 + 2 * t, func(_i): spray(e, {"look": Barrage.DART, "f": "rain", "at": e.target.global_position + Vector3.UP * 13.0, "u": Vector3(randf_range(-0.25, 0.25), -1.0, randf_range(-0.25, 0.25)), "n": n.call(13.0), "r": 10.0, "deep": 4.0, "sd": randi(), "s": 11.0 * v, "life": 2.0}))
		"curtain":
			beat.call(0.62, 1 + t, func(_i): var c: Vector3 = o.call(); var m := 15; var g := randi_range(4, m - 6); spray(e, {"look": Barrage.PIXEL, "f": "wall", "at": c, "u": to.call(c), "n": m, "step": lerpf(2.4, 1.8, minf(k, 1.0)), "gaps": [g, g + 1], "h": 1 + int(t > 1), "up": 1.6, "s": 11.0 * v, "r0": e.rad}))
		"swarm":     # a ring that stops, looks at you, and comes
			beat.call(1.15, maxi(t, 1), func(i):
				var c: Vector3 = o.call(); var m: int = maxi(n.call(12.0), 5); var u: Vector3 = dir.call(a0 + i * 0.4); spray(e, {"f": "ring", "at": c, "u": u, "n": m, "s": 11.0, "a": -11.0, "r0": e.rad, "life": 1.05, "look": Barrage.FLAME})
				e.later(1.0, func():
					if not is_instance_valid(e.target): return
					var l := PackedVector3Array(); for q in m: var x: Vector3 = c + u.rotated(Vector3.UP, q * TAU / m) * (e.rad + 5.5); l.append(x); l.append((e.target.center() - x).normalized().rotated(Vector3.UP, 0.3 * (q % 5 - 2)))
					fire(e, 14.0 * v, 36.0, l, {"look": Barrage.FLAME})))
		"bombs":     # and each one bursts
			beat.call(0.34, 2 + 2 * t, func(i): var g := _low(ahead(e.target, 0.7) + (Vector3.ZERO if i % 3 == 0 else dir.call(randf() * TAU) * randf_range(4.0, 9.0))); e.mark(g, 2.8, 1.05, 12.0); spray(e, {"look": Barrage.SUN, "size": 0.45, "wait": 1.05, "f": "ring", "at": g + Vector3.UP * 0.95, "u": dir.call(i * 0.5), "n": n.call(9.0), "s": 8.0 * v, "life": 2.2}))
		"echo":      # out, and back to where it came from
			beat.call(0.55, 1 + t, func(i): spray(e, {"look": Barrage.TIRE, "f": "ring", "at": o.call(), "u": dir.call(a0 + i * 0.21), "n": n.call(20.0), "s": 17.0 * v, "a": -13.0 * v * v, "r0": 0.5, "life": 2.6 / v}))
		"orbit":     # two rings that turn against each other
			beat.call(0.6, 1 + t, func(i): for q in [-1.0, 1.0]: spray(e, {"f": "ring", "at": o.call(), "u": dir.call(a0 + i * 0.5), "n": n.call(14.0), "s": 8.5 * v, "w": 1.8 * q, "r0": e.rad, "life": 4.6, "look": Barrage.HEART}))

static func part(e: Enemy) -> void:
	## Its last word: a slow circle from where it stood.
	fire(e, 10.0, 20.0, circle(e.center(), Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU), 10 + int(9.0 * e.edge), 0.0, e.rad), Signs.ink(e))

static func _low(q: Vector3) -> Vector3: return Vector3(q.x, World.I.height(q.x, q.z, q.y) + 0.1, q.z)
static func ahead(p: Node3D, t: float) -> Vector3:
	## Where somebody will be. On the ground if that is near, in the air if not.
	var v: Vector3 = p.velocity; v.y *= 0.4; var q: Vector3 = p.center() + v.limit_length(20.0) * t; var g := _low(q); return g if q.y - g.y < 3.0 else q

# ------------------------------------------------------------------ bosses
static func wait(b: Boss) -> float: return lerpf(12.0, 7.5, b.rush) * (1.0 if b.phase == 1 else 0.85) * randf_range(0.85, 1.15)      # until it uses one of its three builds again, on top of everything else
static func mouth(b: Boss) -> Vector3:
	## Bosses are taller than houses. A pattern leaves them at the height of whoever it is for.
	var g := _low(b.position).y; var c := b.center(); return Vector3(c.x, clampf(b.target.center().y, g + 1.0, maxf(c.y + b.half, g + 1.2)), c.z)
