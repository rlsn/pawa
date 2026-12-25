class_name Floors
## What comes after THE ALGORITHM. The world is one floor of a building without a roof: whoever clears it takes the lift, keeps
## everything they carry, and finds the same map with new monsters, new rules and new loot. Which floor and which rules is
## chosen at the doors (doors()), and everybody in the room goes together. Ascension stays what it was: how hard the whole
## building is. The numbers of the climb live here, the rest of the game only asks.
##
## Three things grow on the way, each for a different reason:
##   levels    a module does UP more for every upgrade (Mods.UP). Bought with coins, so there is always a next step.
##   mergers   bosses offer to build a modifier into a module for good, and later whole shots. It takes no slot, but half its mana is still paid.
##   cores     mana for all of that, but also more slots, more modules at once and what comes free with every cast. The other thing a boss can offer.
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
	"cover": ["Middle Management", "Monsters close to an elite hardly take damage. Beat the elite first.", "p_guard"],
	"habit": ["Seen It Before", "The module that hit a monster last does 35% less to it. Any other module does 60% more.", "if_alt"],
	"late": ["Overtime", "The longer a monster fights, the faster it gets. Finish what you start.", "accel"],
	"close": ["Return to Office", "From more than 22 m away you do half the damage to monsters. Within 9 m you do 40% more.", "near"],
}
## The rules that ask for another way to fight, and not only for more care, wait until builds have found theirs.
const LATER := {"cover": 8, "habit": 8, "late": 8, "close": 8}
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
static func many(f: int) -> int: return 0 if f <= 1 else (1 if f < 4 else (2 if f < 7 else (3 if f < 12 else (4 if f < 20 else 5))))      # how many rules a floor has
static func pick(rng: RandomNumberGenerator, tier: float, type := -1) -> String:
	## A module out of the world. Good Stock looks twice and takes the rarer one.
	var a := Mods.roll(rng, tier, type); if not pays("rare"): return a
	var b := Mods.roll(rng, tier, type); return a if Mods.get_mod(a).rar >= Mods.get_mod(b).rar else b
static func core(rng: RandomNumberGenerator, tier: float) -> Dictionary:
	var a := Mods.roll_potential(rng, tier)
	if pays("rare"): var b := Mods.roll_potential(rng, tier); if b.rar > a.rar: a = b
	return mature(rng, a)

static func doors(world: String, from: int, top := 0) -> Array:
	## Where the lift goes: two ways to the next floor and one express that skips half of what is below you, for builds that have
	## outgrown this one. Floors grow like a power of their number, so whoever keeps skipping meets monsters that grow like compound interest: nobody
	## is ever too strong for the building.
	## The same world always offers the same, so nobody has to go back and forth for better ones.
	var rng := RandomNumberGenerator.new(); rng.seed = hash([world, from, "doors"]); var gifts := _mix(rng, GIFTS.keys()); var out := []; var last := []
	for i in 3:
		var f := from + 1 if i < 2 else maxi(from + maxi(from / 2, 2), top); var r: Array = []
		for _try in 12:
			r = _roll(rng, many(f) + (1 if i == 2 else 0), f)
			if not r.any(func(k): return k in last): break
		last = last + r; out.append({"f": f, "rules": r, "gift": gifts[i]})
	return out

static func _roll(rng: RandomNumberGenerator, k: int, f: int) -> Array:
	var out := []
	for r in _mix(rng, RULES.keys().filter(func(q): return f >= LATER.get(q, 1))):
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
const MARKS := [[2, "Upgrades, mergers and stronger potentials"], [4, "Two rules at once"], [5, "Bosses with seals, and THE ALGORITHM brings a partner"], [7, "Three rules at once"], [8, "New rules that ask for another way to fight"], [10, "Two seals on every boss"], [12, "Four rules at once"], [20, "Five rules and three seals"], [40, "Four seals on every boss"], [80, "Five seals on every boss"]]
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

const PARTS := ["m_fire", "m_ice", "m_zap", "m_tox", "t_fire", "t_tox", "split", "bounce", "big", "kb"]      # nothing that makes a shot impossible to dodge
static func arm(deck: Array, sd: int, elite: bool) -> Dictionary:
	## Monsters work on their modules as well. The further up, the more is built into their shots, elites first, so it is what they do that grows
	## and not only their health. Everybody works out the same from the number of the monster.
	if n <= 1: return {}
	var r := RandomNumberGenerator.new(); r.seed = hash([sd, n, deck]); var k := int(log(n) * (0.8 if elite else 0.25) + r.randf()); var out := {}
	for id in deck:
		if not id is String or id == "" or out.has(id) or not Mods.is_shot(Mods.get_mod(id)): continue
		var own := []; for q in _mix(r, PARTS.duplicate()): if own.size() < k and Mods.can_merge(id, q): own.append(q)
		if not own.is_empty(): out[id] = Mods.word(id, 0, own)
	return out

static func partner(boss: String, sd: int) -> String:
	## Who comes along with a boss, or nobody.
	if n <= 1 or not on("joint") and not (boss == "algorithm" and n >= VENTURE): return ""
	var l: Array = Geo.ARENAS.map(func(a): return a.boss).filter(func(b): return b != boss and b != "algorithm"); return l[posmod(hash([sd, n, boss]), l.size())]

# ------------------------------------------------------------------ seals
## Builds grow like a product of many parts, and health does not follow them all the way (see ramp). So further up a boss asks for something that
## more damage does not answer. At certain points of its health a seal closes: nothing hurts it until you have done what the seal wants, and then it
## stands open for a moment. Each seal is easy for some builds and awkward for others, and the map says which boss has which, so you choose.
## key: [name, what it wants, icon]
const SEALS := {
	"staff": ["Delegated", "Its helpers hold this seal. Beat everybody who is tied to it.", "p_layer"],
	"stamp": ["Rubber Stamps", "It counts hits, not damage. A very hard one counts as three.", "sign"],
	"turns": ["Two Signatures", "Hit it with different modules in turn. The same one twice hardly counts.", "if_alt"],
	"air": ["No Dead Air", "Keep hurting it. Every pause of more than a second costs progress.", "p_batt"],
	"visit": ["On-Site Inspection", "Stand in the golden circle. It moves.", "map"],
}
const SEALED := 5             # the first floor with seals. One more every time the floor number doubles
static var sealing := true    # tests can leave them out
static func seal_depth() -> float: return log(n / float(SEALED)) / log(2.0)
static func seals(boss: String) -> Array:
	## Everybody works out the same, so the map can tell before the fight.
	if n < SEALED or not sealing: return []
	var r := RandomNumberGenerator.new(); r.seed = hash([n, rules, gift, boss, "seals"]); var out := []; var k := 1 + int(seal_depth() + 1e-6) + int(boss == "algorithm")
	while out.size() < k:
		var l := _mix(r, SEALS.keys()); if not out.is_empty() and l[0] == out[-1]: l.reverse()      # never the same twice in a row
		out.append_array(l)
	return out.slice(0, k)
static func seal_at(k: int, all: int) -> float: return 1.0 - (k + 1.0) / (all + 1.0)      # the share of health at which seal number k closes
static func seal_goal(k: String, players: int) -> float:
	var d := int(seal_depth() + 1e-6)
	match k:
		"staff": return 3.0 + d + players - 1
		"stamp": return roundf((30.0 + 10.0 * d) * (1.0 + 0.65 * (players - 1)))
		"turns": return 10.0 + 2.0 * d
		"visit": return 6.0 + floorf(d / 4.0) * 3.0      # three seconds a circle, and the way there takes longer than that
	return 6.0 + d      # seconds

# ------------------------------------------------------------------ what bosses offer
## Three stages, and no line between them. While you still look for modules, bosses give perks. The fuller your rows, the more often they offer
## to work on what you have: a merger, or something new for a potential. And the more of that you have done, the stranger the offers become:
## whole shots inside of other shots. Nothing of it asks for the floor, only for the build (ripe, deep).
const TICKETS := 3
const FULL := [10, 8]      # modules in both rows: from here on they count as a build, and so many later as a complete one
const DEEP := [3, 12]      # the same for what has been done to it: mergers, and what potentials have learned
const KNOWN := [2, 8]      # the same for perks, or a small row that is all somebody wants would never count
static func ripe(powers: Array, had := 0) -> float:
	var used: int = powers.reduce(func(n, p): return n + p.slots.size() - p.slots.count(""), 0)
	return 0.0 if used == 0 else clampf(maxf((used - FULL[0]) / float(FULL[1]), (had - KNOWN[0]) / float(KNOWN[1])), 0.0, 1.0)
static func deep(powers: Array, grown: Dictionary) -> float:
	var n := 0; for p in powers: n += p.pot.get("knows", 0)
	for k in grown: n += grown[k].count("~")
	return clampf((n - DEEP[0]) / float(DEEP[1]), 0.0, 1.0)

static func tickets(rng: RandomNumberGenerator, powers: Array, grown: Dictionary, perks: Array, special := false, bag: Array = [], had := 0) -> Array:
	## One of these is yours: a perk nobody has given you yet ("perk"), a merger ("merge:module:what goes in"), a merger you make yourself ("idea")
	## or something for a potential ("core:0:slot", see Mods.learn). Each is for another part of the build, so it is not only a question of which number is bigger.
	## bag: modules that could go into something. had: how many perks there are already.
	## special: a hidden boss fell. It only deals in the rarest.
	var out := []; var k := TICKETS + (1 if pays("merge") else 0); var most := ripe(powers, had) if perks.size() >= k else 1.0; var left := _mix(rng, perks.duplicate()); var now := force(powers)
	if not special:
		if not left.is_empty(): out.append(left.pop_back())
		if left.is_empty() or rng.randf() < most: out.append(core_offer(rng, powers, grown, now))
	if special or left.is_empty() or rng.randf() < most:
		var l := merge_offers(rng, powers, grown, k - out.size() if special or pays("merge") or left.is_empty() else 1, special, now)
		if not special and bag.size() >= 5 and not l.is_empty() and rng.randf() < 0.2: l[-1] = "idea"
		for q in l: out.push_front(q)
	while out.size() < k and not left.is_empty(): out.append(left.pop_back())
	return out

# ---- an offer has to do something for you
static func force(powers: Array) -> float: return maxf(powers.reduce(func(n, p): return n + Power._run(p._sim(), 8.0, false).dmg, 0.0), 0.01)
static func with(powers: Array, grown: Dictionary, k: String) -> float:
	## The same with one offer taken.
	var a := k.split(":"); var v := 0.0; var was := powers.map(func(p): return [p.pot, p.grow])
	if a[0] == "merge": var g := grown.merged({a[1]: grown.get(a[1], a[1]) + "~" + a[2]}, true); for p in powers: p.grow = g
	else: var p: Power = powers[int(a[1])]; p.pot = p.pot.duplicate(); Mods.learn(p.pot, k.get_slice(":", 2) + (":" + a[3] if a.size() > 3 else ""))
	v = force(powers)
	for i in powers.size(): powers[i].pot = was[i][0]; powers[i].grow = was[i][1]
	return v
const LOSS := 0.92           # what costs more damage than this is a trap when it is for good
const DOES := ["home", "pierce", "chain", "split", "bounce", "steal", "el", "tr", "size", "kb"]      # what no forecast counts
const SURE := {Mods.F_CRITWET: Mods.WET, Mods.F_CRITBURN: Mods.FIRE, Mods.F_CRITOIL: Mods.OIL, Mods.F_CRITTOX: Mods.TOX, Mods.F_CRITICE: Mods.ICE}      # crits that need somebody to set them up
static func _good(v: float, m: Dictionary, powers: Array) -> bool:
	if v < LOSS: return false
	if v > 1.01 or m.keys().any(func(q): return q in DOES): return true
	var fl := int(m.get("fl", 0)); if fl & (Mods.F_PHASE | Mods.F_AUTOAIM) != 0: return true
	return SURE.keys().any(func(f): return fl & f != 0 and powers.any(func(p): return p.slots.any(func(s): return s != "" and _wets(Mods.get_mod(s), SURE[f]))))
static func _wets(m: Dictionary, el: int) -> bool: return (int(m.get("e", 0)) | int(m.get("m", {}).get("el", 0)) | int(m.get("m", {}).get("tr", 0))) & el != 0

static func merge_offers(rng: RandomNumberGenerator, powers: Array, grown: Dictionary, k: int, special := false, now := 0.0) -> Array:
	## Modifiers for the modules in your rows, and later whole shots (Mods.CARGO).
	var have := {}; for p in powers: for s in p.slots: if s != "" and Mods.is_shot(Mods.get_mod(s)): have[s] = true
	var out := []; if have.is_empty(): return out
	if now <= 0.0: now = force(powers)
	var ids: Array = have.keys(); var room := ids.map(func(q): return 1.0 / (1.0 + grown.get(q, q).count("~")))      # the less is in a shot, the sooner it gets something: a build grows wide
	var tier := 2.0 + minf(n, 10.0) * 0.6 + (9.0 if pays("merge") else 0.0); var far := deep(powers, grown); var looks := 0
	for _try in 120:
		if out.size() >= k or looks > 24: break
		var id: String = ids[rng.rand_weighted(PackedFloat32Array(room))]; var v := rng.randf(); var add := ""
		if special or v < 0.05 + 0.05 * far: add = SIGNED[rng.randi() % SIGNED.size()]
		elif v > 1.0 - 0.3 * far: add = Mods.roll(rng, tier, Mods.T.PROJ if rng.randf() < 0.7 else Mods.T.STATIC)
		else: add = Mods.roll(rng, tier, Mods.T.MOD)
		var m: Dictionary = Mods.get_mod(add).get("m", {}); var offer := "merge:%s:%s" % [id, add]
		if not Mods.can_merge(id, add) or Mods.astray(m) or _twice(grown.get(id, id), add) or out.any(func(o): return o.ends_with(":" + add)): continue
		looks += 1; var does := with(powers, grown, offer) / now
		if _good(does, m, powers) or does >= LOSS and Mods.is_shot(Mods.get_mod(add)): out.append(offer)
	return out
const SIGNED := ["heartwood", "sixteen", "halflife", "overflow", "fineprint"]      # what is otherwise one of a kind
static func _twice(word: String, add: String) -> bool:
	## A way of flying or an element that is in there already does nothing the second time.
	if Mods.is_shot(Mods.db[add]) or not add in word.split("~"): return false
	var m: Dictionary = Mods.get_mod(add); return m.has("trig") or not Mods.stronger(m.m)

static func core_offer(rng: RandomNumberGenerator, powers: Array, grown: Dictionary, now := 0.0) -> String:
	## Something new for one of the two potentials: whatever is of use to the row that is in it.
	if now <= 0.0: now = force(powers)
	var i := rng.randi() % powers.size(); if powers[i].slots.all(func(s): return s == ""): i = 1 - i
	for _try in 14:
		var what := lesson(rng); var k := "core:%d:%s" % [i, what]
		if what == "slot":
			if powers[i].slots.count("") <= 1: return k
			continue
		var does := with(powers, grown, k) / now; var id := what.get_slice(":", 1)
		if not ":" in what:
			if does >= 1.03: return k
		elif what.begins_with("affix"):
			if _good(does, {"size": 0} if id in ["size", "save"] else {}, powers): return k
		elif _good(does, Mods.db[id].m, powers) and not id in Mods.gifts(powers[i].pot): return k      # the same one never comes twice
	return "core:%d:slot" % i
static func lesson(rng: RandomNumberGenerator) -> String:
	var v := rng.randf()
	if v < 0.3: return "mana"
	if v < 0.42: return "slot"
	if v < 0.6: return "cast"
	if v < 0.8: return "affix:" + Mods.AFFIX[rng.randi() % Mods.AFFIX.size()].k
	var id := ""; var hits := rng.randf() < 0.5      # half of them hit harder, half of them do something else
	while id == "" or Mods.db[id].type != Mods.T.MOD or Mods.astray(Mods.db[id].m) or ["star", "pay", "blood"].any(func(q): return Mods.db[id].m.has(q)) or not Mods.db[id].m.keys().any(func(q): return q in Mods.SCALED if hits else q in DOES): id = Mods.roll(rng, 4.0, Mods.T.MOD)
	return "always:" + id
static func mature(rng: RandomNumberGenerator, p: Dictionary, f := n) -> Dictionary:
	## A potential as good as the floor it is from. Now and then one of them has learned something on the way that no other has.
	for i in mini(f - 1, 1000):
		var what := lesson(rng) if rng.randf() < 0.3 else "mana"
		Mods.learn(p, "mana" if what.begins_with("always") and what.get_slice(":", 1) in Mods.gifts(p) else what)
	return p

static func cost(id: String, up: int, own: Array = []) -> int:
	## Coins for the next upgrade of a module. Half of what it is worth, together with the shots that were built into it, for they grow as well. Times the step
	## (and more on a high Ascension, see Game.up_cost).
	return int(own.reduce(func(v, k): return v + (worth(k) if Mods.is_shot(Mods.get_mod(k)) else 0), worth(id)) * 0.5 * (up + 1))
static func worth(id: String) -> int: return Mods.RARITY_PRICE[Mods.get_mod(id).rar]
