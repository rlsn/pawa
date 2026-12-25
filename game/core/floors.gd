class_name Floors
## What comes after THE ALGORITHM. The world is one floor of a building without a roof: whoever clears it takes the lift, keeps
## everything they carry, and finds the same map with new monsters, new rules and new loot. Which floor and which rules is
## chosen at the doors (doors()), and everybody in the room goes together. Ascension stays what it was: how hard the whole
## building is. The numbers of the climb live here, the rest of the game only asks.
##
## Three things grow on the way, each for a different reason:
##   levels    a module does UP more for every upgrade (Mods.UP). Bought with coins, so there is always a next step.
##   mergers   bosses offer to build a modifier into a module for good. It takes no slot, but half its mana is still paid.
##   cores     the mana for all of that. The other thing a boss can offer.
## Health follows a power of the level, and the power itself rises, see ramp(). Whoever grows faster than that takes the express.

static var n := 1                 # the floor this world is on
static var rules: Array = []      # and what is different about it, see RULES
static var gift := ""             # and what it pays, see GIFTS

const FIRST := 11                 # the level the second floor starts at: just above the city
const STEP := 5                   # levels from one floor to the next
const OPEN := 4                   # bosses that have to fall before the last one wakes up. On the first floor it is all of them
const EASY := 0.8                 # how health grows with the level from there on, see ramp()
const RISE := 0.8
const POWER := 8.0
const VENTURE := 5                # from this floor on, the last boss always brings a partner

static func base(f: int) -> int: return 0 if f <= 1 else FIRST + STEP * (f - 2)
static func lv(b: int) -> int:
	## The level of a region, counted from 0. Upstairs they are all about as hard, so you choose bosses for what they are.
	if n <= 1: return Geo.LEVEL[b]
	return base(n) + (STEP if b == Geo.B.CITY or b >= Geo.MAIN else int(Geo.LEVEL[b] * 0.45))
static func at(b: int) -> float: return Geo.LEVEL[b] * 0.85 if n <= 1 else float(lv(b))      # of its monsters

static func ramp(lv: float) -> float:
	## How much more health things have, by level counted from 0. What players can build grows by multiplying, so on the first floor this does too:
	## tools/balance.gd plays whole runs to find out how fast.
	##    Above the city it is a power of the level. What people build there is a product of parts that each grow a little with every floor: a few
	## parts at first, more with every merger (tools/climb.gd). So the exponent starts at EASY, rises with the logarithm of the level and stays at
	## POWER, which is about as many parts as a build has. It never becomes exponential: one floor more is always a smaller step than the one
	## before, however high up.
	var v := clampf(lv, 0.0, 10.0); var l := log(maxf(lv, 10.0) / 10.0)
	return (1.0 + 0.35 * v) * pow(1.28, v) * exp(minf(EASY + RISE * l, POWER) * l)
static func more(f: int) -> float: return 1.0 + 0.3 * (f - 1)      # prices, and coins that do not come from a monster
static func crowd(lv: float) -> float: return lv if lv <= 11.0 else 11.0 + 7.0 * (1.0 - exp(-(lv - 11.0) / 25.0))      # the level that counts for numbers: screens and computers have limits, health does not
static func elites(lv: float) -> float: return (0.05 + 0.018 * lv if lv <= 11.0 else 0.248 + 0.25 * (1.0 - exp(-(lv - 11.0) / 40.0))) * (3.0 if on("elite") else 1.0)

# ------------------------------------------------------------------ rules
## key: [name, what it means, icon]. They change what works, not how much of everything there is.
const RULES := {
	"hot": ["Hot Desking", "Monsters vanish and turn up somewhere else.", "blink"],
	"dash": ["Urgent Meeting", "Every monster lines up and charges.", "p_dash"],
	"bang": ["Going Out With a Bang", "Monsters burst a moment after they die.", "boom"],
	"front": ["Paper Shields", "Shots into the front of a monster hardly matter. Get behind it, or wait for it to attack.", "p_hard"],
	"split": ["Restructuring", "Monsters split in two when they die.", "split"],
	"many": ["Open Plan Office", "Half again as many monsters, each with less health.", "x3"],
	"few": ["Downsizing", "Half as many monsters. The ones left are huge.", "big"],
	"elite": ["Too Many Managers", "Three times as many elites. They pay better.", "p_crit"],
	"dry": ["No Free Refills", "Mana comes back at half speed. Every kill gives you a quarter of it.", "mana"],
	"tiles": ["Loose Ceiling", "In a fight, the ceiling comes down where you are about to be.", "meteor"],
	"joint": ["Joint Venture", "Every boss brings the attacks and helpers of another one.", "crosspromo"],
}
const APART := [["many", "few"], ["split", "few"], ["hot", "dash"]]      # not on the same floor
## key: [name, what it means, icon]
const GIFTS := {
	"cash": ["Bonus Season", "Twice the coins from everything on this floor.", "coin"],
	"rare": ["Good Stock", "Rarer modules and potentials on this floor.", "omg"],
	"merge": ["Dealmakers", "Bosses offer rarer mergers, and one offer more.", "chain"],
	"core": ["Power Contract", "A legendary potential when you arrive, and boss offers for potentials count double.", "p_batt"],
}
static func on(k: String) -> bool: return k in rules
static func pays(k: String) -> bool: return gift == k
static func many(f: int) -> int: return 0 if f <= 1 else (1 if f < 4 else (2 if f < 7 else (3 if f < 12 else 4)))      # how many rules a floor has
static func pick(rng: RandomNumberGenerator, tier: float, type := -1) -> String:
	## A module out of the world. Good Stock looks twice and takes the rarer one.
	var a := Mods.roll(rng, tier, type); if not pays("rare"): return a
	var b := Mods.roll(rng, tier, type); return a if Mods.get_mod(a).rar >= Mods.get_mod(b).rar else b
static func core(rng: RandomNumberGenerator, tier: float) -> Dictionary:
	var a := Mods.roll_potential(rng, tier)
	if pays("rare"): var b := Mods.roll_potential(rng, tier); if b.rar > a.rar: a = b
	for i in mini(n - 1, 1000): Mods.charge(a)      # as good as the floor it is from
	return a

static func doors(world: String, from: int, top := 0) -> Array:
	## Where the lift goes: two ways to the next floor and one express that skips half of what is below you, for builds that have
	## outgrown this one. Floors grow like a power of their number, so whoever keeps skipping meets monsters that grow like compound interest: nobody
	## is ever too strong for the building.
	## The same world always offers the same, so nobody has to go back and forth for better ones.
	var rng := RandomNumberGenerator.new(); rng.seed = hash([world, from, "doors"]); var gifts := _mix(rng, GIFTS.keys()); var out := []; var last := []
	for i in 3:
		var f := from + 1 if i < 2 else maxi(from + maxi(from / 2, 2), top); var r: Array = []
		for _try in 12:
			r = _roll(rng, many(f) + (1 if i == 2 else 0))
			if not r.any(func(k): return k in last): break
		last = last + r; out.append({"f": f, "rules": r, "gift": gifts[i]})
	return out

static func _roll(rng: RandomNumberGenerator, k: int) -> Array:
	var out := []
	for r in _mix(rng, RULES.keys()):
		if out.size() >= k: break
		if not APART.any(func(q): return r in q and (q[0] in out or q[1] in out)): out.append(r)
	return out
static func _mix(rng: RandomNumberGenerator, l: Array) -> Array:
	for i in range(l.size() - 1, 0, -1): var j := rng.randi() % (i + 1); var t = l[i]; l[i] = l[j]; l[j] = t
	return l

static func end(f: int) -> float: return 10.0 if f <= 1 else float(base(f) + STEP)      # the level of the last boss of a floor
static func tougher(f: int) -> Array:
	## How much more health and damage a floor has than this one.
	return [ramp(end(f)) / ramp(end(n)), (1.0 + 0.24 * end(f)) / (1.0 + 0.24 * end(n))]
## What waits further up, so there is always something to look forward to: [floor, what].
const MARKS := [[2, "Upgrades, mergers and stronger potentials"], [4, "Two rules at once"], [5, "THE ALGORITHM brings a partner"], [7, "Three rules at once"], [12, "Four rules at once"]]
static func next_mark(f: int) -> Array:
	for m in MARKS: if m[0] > f: return m
	return [(f / 10 + 1) * 10, "A round number. The Algorithm likes those."]

static func state() -> Array: return [n, rules, gift]
static func fits(d) -> bool: return d is Array and d.size() == 3 and (d[0] is int or d[0] is float) and d[0] >= 1 and d[0] < 1e9 and d[1] is Array and d[1].size() < 12 and d[2] is String
static func put(d: Array) -> void: n = maxi(int(d[0]), 1); rules = d[1].filter(func(k): return RULES.has(k)); gift = d[2] if GIFTS.has(d[2]) else ""      # from another version: what it does not know is left out
static func clear() -> void: n = 1; rules = []; gift = ""

# ------------------------------------------------------------------ monsters
static func dress(def: Dictionary) -> Dictionary:
	## A monster as the rules of this floor want it. What it does by nature it keeps doing.
	if rules.is_empty(): return def
	var d := def.duplicate()
	if on("hot") and not d.has("blink"): d["blink"] = 4.2
	if on("dash") and not d.has("dash") and d.sp > 0.0: d["dash"] = 5.5
	if on("bang") and not d.has("burst"): d["burst"] = [3.2, 14, 0]
	if on("front") and not d.has("guard") and not d.has("shy"): d["guard"] = 0.35
	if on("split"): d["split"] = true
	if on("few"): d["wind"] = d.get("wind", 0.4) * 1.2; d["k"] = d.get("k", 1.0) * 1.35; d["r"] = d.r * 1.35; d["h"] = d.h * 1.35
	return d
static func hp() -> float: return 0.6 if on("many") else (2.3 if on("few") else 1.0)
static func dmg() -> float: return 0.85 if on("many") else (1.3 if on("few") else 1.0)
static func gold() -> float: return 0.67 if on("many") else (2.0 if on("few") else 1.0)      # a floor pays the same for the same health
static func count() -> float: return 1.5 if on("many") else (0.5 if on("few") else 1.0)

static func partner(boss: String, sd: int) -> String:
	## Who comes along with a boss, or nobody.
	if n <= 1 or not on("joint") and not (boss == "algorithm" and n >= VENTURE): return ""
	var l: Array = Geo.ARENAS.map(func(a): return a.boss).filter(func(b): return b != boss and b != "algorithm"); return l[posmod(hash([sd, n, boss]), l.size())]

# ------------------------------------------------------------------ what bosses offer
const TICKETS := 3
static func tickets(rng: RandomNumberGenerator, powers: Array, grown: Dictionary, perks: Array, special := false) -> Array:
	## One of these is yours: a perk nobody has given you yet ("perk"), a merger ("merge:module:modifier") or a better potential ("core:0").
	## special: a hidden boss fell. It only deals in the rarest.
	var out := []; var k := TICKETS + (1 if pays("merge") else 0); var full := merge_offers(rng, powers, grown, k, special)
	if not special and not perks.is_empty(): out.append(perks[rng.randi() % perks.size()])
	if not special: out.append("core:%d" % (rng.randi() % 2))
	while out.size() < k and not full.is_empty(): out.push_front(full.pop_front())
	for p in _mix(rng, perks.duplicate()): if out.size() < k and not p in out: out.append(p)
	return out

static func merge_offers(rng: RandomNumberGenerator, powers: Array, grown: Dictionary, k: int, special := false) -> Array:
	var have := {}; for p in powers: for s in p.slots: if s != "" and Mods.get_mod(s).type in [Mods.T.PROJ, Mods.T.STATIC, Mods.T.MOD]: have[s] = have.get(s, 0) + 1
	var out := []; if have.is_empty(): return out
	var ids: Array = have.keys(); var w := ids.map(func(s): return 3.0 if Mods.is_shot(Mods.get_mod(s)) else 1.0); var tier := 2.0 + minf(n, 10.0) * 0.6 + (9.0 if pays("merge") else 0.0)
	for _try in 90:
		if out.size() >= k: break
		var id: String = ids[Mods.pick_weighted(rng, w)]; var v := rng.randf(); var add := ""
		if special or v < 0.05: add = SIGNED[rng.randi() % SIGNED.size()]
		elif v < 0.13: add = ["add_t", "add_tm", "add_d"][rng.randi() % 3]
		else: add = Mods.roll(rng, tier, Mods.T.MOD)
		if not Mods.can_merge(id, add) or Mods.astray(Mods.get_mod(add).get("m", {})) or _twice(grown.get(id, id), add) or out.any(func(o): return o.ends_with(":" + add)): continue
		out.append("merge:%s:%s" % [id, add])
	return out
const SIGNED := ["heartwood", "sixteen", "halflife", "overflow", "fineprint"]      # what is otherwise one of a kind
static func _twice(word: String, add: String) -> bool:
	## A way of flying or an element that is in there already does nothing the second time.
	if not add in word.split("~"): return false
	var m: Dictionary = Mods.get_mod(add); return m.has("trig") or not Mods.stronger(m.m)

static func cost(id: String, up: int) -> int:
	## Coins for the next upgrade of a module. Half of what it is worth, times the step (and more on a high Ascension, see Game.up_cost).
	return int(Mods.RARITY_PRICE[Mods.get_mod(id).rar] * 0.5 * (up + 1))
