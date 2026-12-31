class_name Team
## The perks that take two (Game.TEAM_PERKS). They are only offered while somebody plays with you.
## Everybody sees the shots of everybody else land, so nobody has to say who soaked what: touched() keeps it, on every screen.
## A shot can miss on another screen and still have hit on its owner's: the host goes by what the owner says as well.
const LAST := 3.0              # seconds in which you two are still at it together
const WORE := 6.0              # and in which it still counts as theirs what a monster is covered in, if it still is
const WEARS := [Mods.FIRE, Mods.ICE, Mods.TOX, Mods.WET, Mods.OIL]
const NEAR := 25.0             # for what you share
const FIVE_R := 1.9            # how close to a dash a hand can be
const FIVE_CD := 10.0
const BURST_R := 5.0
const AID := 3.0               # so much faster, and from twice as far
const C := Color("8dffb0")

static func mates() -> Array: return Game.puppets.values().filter(func(p): return not p.down)
static func alone() -> bool: return Game.puppets.is_empty()

static func touched(e: Enemy, el: int, c: Dictionary) -> void:
	## A shot of somebody else has hit it, here on our screen.
	var by = c.get("src"); if not is_instance_valid(by) or not by is Puppet: return      # they may have left before it lands
	var d: Dictionary = e.pals.get_or_add(by.pid, {}); d[0] = Fx.I.now
	for b in WEARS: if el & b: d[b] = Fx.I.now

static func who(e: Enemy, what: int) -> Array:
	## Who else has hit it just now (0), or put this element on it.
	return e.pals.keys().filter(func(id): return Fx.I.now - e.pals[id].get(what, -99.0) < (WORE if what else LAST))

static func _have(k: String, ids: Array) -> int: return int(Game.has(k)) + ids.filter(func(id): return Game.has_perk(id, k)).size()

static func bonus(e: Enemy, el: int, at: Vector3) -> float:
	## How much harder your hit lands because of what the others do.
	if e.pals.is_empty(): return 1.0
	var k := 1.0; var ids := who(e, 0)
	if not ids.is_empty():
		k += 0.25 * _have("project", ids)
		if k > 1.0 and Fx.I.now - e.team_t > 4.0: e.team_t = Fx.I.now; Fx.word(e.center() + Vector3.UP * (e.half + 0.6), Loc.t("Teamwork"), C)
	if el & Mods.ZAP and e.st & Mods.WET:
		ids = who(e, Mods.WET); var n := _have("cooler", ids) if not ids.is_empty() else 0; k *= 1.0 + n
		if n > 0 and Fx.I.now - e.zap_t > 0.35: e.zap_t = Fx.I.now; Fx.bolt(at + Vector3(randf_range(-2, 2), 7.0, randf_range(-2, 2)), at, Color("8fd0ff"), 0.22); Fx.sparks(at, Color("4aa8ff"), 14, 9.0); Fx.light(at, Color("8fd0ff"), 2.0, 7.0, 0.2); Sfx.at("zap", at, -9.0, 0.75)
	return k

static func reacts(e: Enemy, el: int) -> bool:
	## Whether your element meets another one that somebody else has put on it.
	return el & 63 != 0 and WEARS.any(func(b): return e.st & b and not el & b and not who(e, b).is_empty())

static func offered(k: String) -> bool:
	## Not without anybody to share it with, and no second one of those that already work for everybody.
	return not k in Game.TEAM_PERKS or not alone() and not (k in Game.FOR_ALL and Game.puppets.keys().any(func(id): return Game.has_perk(id, k)))

static func deal(l: Array, left: Array, rng: RandomNumberGenerator) -> Array:
	## In a room, one of the perks on offer is for the team, if there is another one next to it.
	var mine := left.filter(func(k): return k in Game.TEAM_PERKS); var at := l.filter(func(k): return Game.PERKS.has(k))
	if mine.is_empty() or at.is_empty() or at.any(func(k): return k in Game.TEAM_PERKS) or at.size() < 2 and rng.randf() > 0.4: return l
	l[l.find(at[-1])] = mine[rng.randi() % mine.size()]; return l

static func aid_t(who_helps: Node3D) -> float: return Rescue.T / (AID if Game.has_perk(who_helps.pid, "aid") else 1.0)
static func aid_r(who_helps: Node3D) -> float: return Rescue.REACH * (2.0 if Game.has_perk(who_helps.pid, "aid") else 1.0)
