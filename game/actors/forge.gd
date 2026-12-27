class_name Forge
## Builds the power of a monster. It keeps one of the attacks its kind is known for (EnemyDB.E), and the level of the place sets a budget for what is
## put around it: another way of flying, more shots, a shot that lets go of others, a second attack after the first. What it is born with counts, so
## on a random map somebody from an easy region who lives deep gets more on top, and ends up about as dangerous as those who were always there.
## A bigger budget means more to dodge, not more pain: nothing here may make a single hit much harder (HARDER), and one cast has a limit (shots).

const BASE := 2.0              # what everybody may spend at level 0. The attacks themselves are worth 0 to 6
const STEP := 1.1              # and more with every level. In the endless waves this never ends, but slots do, and then mergers go on, see Floors.arm
const ELITE := 2.5             # for an elite, and so much more for each tier above the first
const TIER := 1.5
const HARDER := 1.25           # one hit may do so much more than it did
const MILD := 24.0             # or this, for those who started with next to nothing
const SLOTS := 16
const WAYS := {"bounce": 1.0, "spiral": 1.0, "sine": 1.0, "accel": 1.0, "fast": 1.0, "kb": 1.0, "boomr": 2.0, "home": 2.0, "big": 2.0, "t_fire": 2.5, "t_tox": 2.5, "m_boom": 3.0, "split": 3.0}
const CLOSE := ["kb", "big", "m_boom"]      # of these, what is of use to a claw or to somebody who explodes
const FORMS := {"s2": [2, 1.0], "fork": [2, 1.0], "back": [2, 1.0], "s3": [3, 2.0], "trident": [3, 2.5], "penta": [5, 4.0]}      # how many, and what they cost
const LOADS := {"add_d": 2.0, "add_tm": 2.5, "add_t": 2.0}

static func budget(lv: float, rank := 0) -> float: return BASE + STEP * maxf(lv, 0.0) + (ELITE + TIER * (rank - 1) if rank > 0 else 0.0)
static func shots(lv: float) -> int: return clampi(3 + int(maxf(lv, 0.0) * 0.8), 3, 12)      # in one cast, with everything they let go of
static func worth(deck: Array) -> float:
	var v := 0.0; var n := 0
	for id in deck:
		var m := Mods.get_mod(id)
		if Mods.is_shot(m): v += 0.7 * m.rar + (0.8 if n > 0 else 0.0); n += 1
		else: v += FORMS[id][1] * 0.5 if FORMS.has(id) else WAYS.get(id, 1.0 + m.rar)
	return v

static func _flies(id: String) -> bool: var m := Mods.get_mod(id); return m.type == Mods.T.PROJ and m.s > 0.0 and not m.get("melee", false) and id != "claw"
static func _hits(id: String) -> bool: return Mods.is_shot(Mods.get_mod(id))

static var _d: Array = []; static var _at := 0; static var _m := {}; static var _top := 0.0; static var _primed := false
static func look(deck: Array) -> Array:
	## [shots in the biggest cast, damage of the hardest hit]. A short version of what Power does with such a row, because a real cast takes a hundred
	## times as long and a pack needs many of these. tools/test_forge.gd holds the two against each other.
	_d = deck; _at = 0; _top = 0.0; var most := 0
	while _at < _d.size(): _m = {}; _primed = false; most = maxi(most, _group())
	return [most, _top]
static func _group() -> int:
	while _at < _d.size():
		var m := Mods.get_mod(_d[_at]); _at += 1
		if m.type == Mods.T.MULTI:
			var n := 0; for _i in m.draw: n += _group()
			return n
		if not Mods.is_shot(m):
			if LOADS.has(m.id): _primed = true      # for the next shot, also if that is the first of several
			for k in ["dmg", "xdmg", "expl", "split"]: if m.get("m", {}).has(k): _m[k] = _m.get(k, 0.0) + m.m[k]
			if m.get("m", {}).has("dmul"): _m["dmul"] = _m.get("dmul", 1.0) * m.m.dmul
			continue
		var plus: float = _m.get("dmg", 0.0); var x: float = _m.get("dmul", 1.0)
		if m.d > 0.0: _top = maxf(_top, (m.d + plus) * x)
		if m.x + _m.get("expl", 0.0) > 0.0: _top = maxf(_top, (m.xd + _m.get("xdmg", 0.0) + (plus if m.d <= 0.0 else 0.0)) * x)
		var c := int(m.n) * (1 + int(_m.get("split", 0)))
		if _primed or m.tk != 0: _primed = false; var was := _m; _m = {}; c += _group(); _m = was
		return c
	return 0

static func make(rng: RandomNumberGenerator, decks: Array, lv: float, rank := 0) -> Array:
	var d: Array = decks[rng.randi() % decks.size()].duplicate(); return grow(rng, d, decks, budget(lv, rank) * rng.randf_range(0.85, 1.15) - worth(d), shots(lv) + (1 + rank if rank > 0 else 0))
static func grow(rng: RandomNumberGenerator, d: Array, decks: Array, left: float, shots_: int, ways := WAYS, keep := "") -> Array:
	## Spends what is left on a deck. keep: a module that stays as it is, for the signature of a boss (BossDB.roll).
	var was := look(d); var most := maxi(shots_, was[0]); var limit := maxf(was[1] * HARDER, MILD)
	for _try in 40:
		if left < 1.0 or d.size() >= SLOTS: break
		var got := _idea(rng, d, decks, left, ways, keep); if got.is_empty() or got[0] > left or got[1].size() > SLOTS: continue
		var now := look(got[1]); if now[0] > most or now[1] > limit: continue
		d = got[1]; left -= got[0]
	return d

static func _idea(rng: RandomNumberGenerator, d: Array, decks: Array, left: float, ways := WAYS, keep := "") -> Array:
	## [what it costs, the new deck], or nothing.
	var at := range(d.size()).filter(func(i): return _hits(d[i]) and d[i] != keep)
	if at.is_empty(): var next: Array = decks[rng.randi() % decks.size()]; return [] if keep == "" else [1.0 + worth(next), d + next]      # nothing but the signature: something else after it
	var i: int = at[rng.randi() % at.size()]; var id: String = d[i]; var flies := _flies(id); var out := d.duplicate(); var proj: bool = Mods.get_mod(id).type == Mods.T.PROJ and id != "claw"; var v := rng.randf()
	if v < 0.4:                # another way of flying, for all of it
		var l: Array = ways.keys().filter(func(k): return not k in d and ways[k] <= left and (flies or k in CLOSE)); if l.is_empty(): return []
		var k: String = l[rng.randi() % l.size()]; out.push_front(k); return [ways[k], out]
	if v < 0.7 and proj:      # one shot becomes several
		var l: Array = FORMS.keys().filter(func(k): return FORMS[k][1] <= left); if l.is_empty(): return []
		var k: String = l[rng.randi() % l.size()]; out.remove_at(i); for _n in FORMS[k][0]: out.insert(i, id)
		out.insert(i, k); return [FORMS[k][1], out]
	if v < 0.88:               # it lets go of others
		if i > 0 and LOADS.has(d[i - 1]) or Mods.get_mod(id).tk != 0: return []
		var k: String = LOADS.keys()[rng.randi() % LOADS.size()] if flies else "add_d"; var f: Array = ["fork", "s3", "trident", "back", "penta"].filter(func(q): return LOADS[k] + FORMS[q][1] <= left); if f.is_empty(): return []
		var form: String = f[rng.randi() % f.size()]; var from: Array = []; for q in decks: for s in q: if _flies(s) and Mods.get_mod(s).tk == 0 and Mods.get_mod(s).x <= 0.0: from.append(s)
		var what: String = from[rng.randi() % from.size()] if not from.is_empty() else "spark"; var load_ := [form]; for _n in FORMS[form][0]: load_.append(what)
		load_.reverse(); for q in load_: out.insert(i + 1, q)
		out.insert(i, k); return [LOADS[k] + FORMS[form][1], out]
	var more: Array = decks[rng.randi() % decks.size()]; if ("claw" in d) != ("claw" in more) or not proj: return []      # a second attack after the first
	return [1.0 + worth(more), out + more]
