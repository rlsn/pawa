class_name Floors
## How hard things are and how that grows. Ascension 0 to 9 is a run across the map: every region has its level (Geo.LEVEL), and nothing about it
## changes until THE ALGORITHM falls. Ascension 10 has no end: wave after wave, each in another place, a boss every BLOCK waves, and the level rises
## on and on (level, far). world/waves.gd plays it. Everything that grows further than the map does lives here, the rest of the game only asks.
##
## The lift behind LADY CLAUDE starts the next world (NG+): the whole map once more, STRIDE levels higher every time, see base().
##
## Two things grow on the way, each for a different reason:
##   mergers   bosses offer to build a modifier into a module for good, and later whole shots. It takes no slot, but half its mana is still paid.
##   cores     mana for all of that, but also more slots, more modules at once and what comes free with every cast. The other thing a boss can offer.
## On the map health is exponential and damage a straight line. Beyond it health follows a power of the level, and the power itself rises, see ramp().

static var wave := 0              # of the endless waves, counted from 1. 0: a run across the map
static var n := 1                 # how far beyond the map its monsters are, see strength(). The map itself is 1
static var rules: Array = []      # what is different about these five waves, see RULES
static var gift := ""             # and what they pay, see GIFTS
static var plus := 0              # how many worlds were finished before this one: 1 in NG+1. It is in the name of the world, see Worlds.plus_of, and Game.world sets it
static var extra := 0             # bosses beaten before the first of these waves, by those who came with the lift

static var lead := 0              # the level everybody has come to on this map: one above the highest boss that is down, counted from 0 and without base(), see Game.rise

const BEHIND := 3                 # and no region is further behind that than this
const STRIDE := 10                # levels that every place is higher in the next world
const FIRST := 11                 # the level from where on things are stronger than anything on the map
const STEP := 5                   # and how many levels make them one step stronger
const BLOCK := 5                  # waves from one boss to the next
const START := 1.0                # the level of the first wave, counted from 0 like all of them
const PACE := 0.25                # how much the second one adds
const HASTE := 0.0035             # and every wave adds more than the one before, because builds grow by multiplying (tools/climb.gd). The boss of wave 30 is about as tough as the last one on the map
const GROW := 1.608               # what a good build does a second, and with it all health: this much more with every level of the map
const BUILD := 309.2              # and what the line begins with at the first level. Both are fitted to test runs, thirteen measurements from level 3 to 11
const NEW := 125.0                # but nobody has a build yet at first. This is what people really do there
const EASED := 2.0                # up to this level, counted from 0, it climbs from there to the line
const TOP := 10.0                 # the level of the city
const ONWARD := 1.25              # the same in the worlds after the lift, above the level of the city. Builds have most of what they need by then and grow more slowly
const SLOW := 10.0                # waves for one level more above that
const EASY := 0.05                # how health grows with the level from there on, see ramp()
const RISE := 0.42
const POWER := 8.0
const VENTURE := 5                # from this strength on, the last boss always brings a partner

static func endless() -> bool: return wave > 0
## Two numbers say how far up a wave is. Up to the level of the city they are the same.
##   level   what everybody sees. Up there it takes SLOW waves for one more. It sets damage, what monsters can build (Forge) and what they know (Tricks)
##   far     goes on as fast as builds do, because it is for what has to keep up with them: health, numbers, loot and prices
static func far_of(w: float) -> float: return START + (PACE + HASTE * (w - 1.0)) * (w - 1.0)
static func bend() -> float: return 1.0 + (sqrt(PACE * PACE + 4.0 * HASTE * (TOP - START)) - PACE) / (2.0 * HASTE)      # where they part
static func level(w := wave) -> float: return minf(far_of(w), TOP) + maxf(w - bend(), 0.0) / SLOW
static func far(l: float) -> float: return l if l <= TOP else (far_of(bend() + (l - TOP) * SLOW) if base() == 0 else peer(l))
static func peer(l: float) -> float:
	## The same for a level of NG+: as far as the waves are whose monsters are as many times tougher as GROW says. That is more than health grows there (ONWARD), and on purpose:
	## a world has far fewer bosses than so many waves, so loot has to do more for builds.
	var q := (l - TOP) * log(GROW); var x := (sqrt(EASY * EASY + 4.0 * RISE * q) - EASY) / (2.0 * RISE); return minf(TOP * exp(x if EASY + RISE * x < POWER else q / POWER), 1e12)
static func strength(l: float) -> int: return 1 if far(l) < FIRST else 2 + int((far(l) - FIRST) / STEP)
static func first(w: int) -> int: return w - posmod(w - 1, BLOCK)      # of the five waves this one belongs to. Whoever loses starts there again
static func wave_at(l: float) -> int: return wave_far(l) if l <= TOP else first(int(bend() + (l - TOP) * SLOW))
static func wave_far(l: float) -> int: return first(1 + maxi(int((sqrt(PACE * PACE + 4.0 * HASTE * maxf(l - START, 0.0)) - PACE) / (2.0 * HASTE)), 0))      # where somebody belongs who is used to that level
static func boss_of(w: int) -> String: return "" if w % BLOCK else str(Geo.ARENAS[posmod(w / BLOCK - 1, Geo.ARENAS.size())].boss)      # in order, and then once more from the top
static func lap(w: int) -> int: return (w - 1) / (BLOCK * Geo.ARENAS.size())

static func base() -> int: return plus * STRIDE if wave <= 0 else 0      # the level of the first region, counted from 0
static func lv(b: int) -> int: return Geo.LEVEL[b] + base() if wave <= 0 else int(level())      # the level of a region, counted from 0. In the endless waves every place is as hard as the wave
static func front() -> int: return lead + base() if wave <= 0 else int(level())      # the level of whoever can be challenged: as far as you have come, wherever they are
static func raised(b: int) -> int: return maxi(Geo.LEVEL[b], lead - BEHIND)      # so that nobody stays where it is easy. Bosses, shops and prices keep the level of their region
static func wild(b: int) -> int: return raised(b) + base() if wave <= 0 else int(level())      # the level of a region as its monsters are, counted from 0
static func worth(l: int) -> int: return l if plus == 0 or wave > 0 else int(far(l))      # a level, for prices and loot
static func pay(b: int) -> int: return (Geo.LEVEL[b] if plus == 0 else int(far(Geo.LEVEL[b] + base()))) if wave <= 0 else int(far_of(wave))      # the same for prices and loot, see far
static func at(b: int, own := false) -> float: return (Geo.LEVEL[b] if own else raised(b)) * 0.85 + base() if wave <= 0 else level()      # of its monsters. own: as if nobody had come any further

static func build(lv: float) -> float:
	## The damage a second that things of this level are made for, on the map. Counted from 0.
	var l := maxf(lv, 0.0); if l > TOP and base() > 0: return BUILD * pow(GROW, TOP) * pow(ONWARD, l - TOP)
	return BUILD * pow(GROW, l) if l >= EASED else NEW * pow(BUILD * pow(GROW, EASED) / NEW, l / EASED)
static func ramp(lv: float) -> float:
	## How much more health things have, by level counted from 0: as much more as builds do damage. Whatever hurts monsters and is nobody's own shot goes by it as well.
	##    Above the city it is a power of the level in the endless waves. What people build there is a product of parts that each grow a little all the time: a few
	## parts at first, more with every merger (tools/climb.gd). So the exponent starts at EASY, rises with the logarithm of the level and stays at
	## POWER, which is about as many parts as a build has. Up there it is not exponential any more: one level more is always a smaller step than the one
	## before, however far you are. The hidden places of the map are above the city too, and go on as the map does.
	if lv <= TOP or wave <= 0: return build(lv) / NEW
	var l := log(maxf(far(lv), TOP) / TOP); return build(TOP) / NEW * exp(minf(EASY + RISE * l, POWER) * l)

## How long things last against such a build, in seconds, when so much of it lands. The elites are in EnemyDB.TIER.
const LANDS := 0.9
const COMMON := 3.0              # an ordinary monster, on average. Which kind it is makes the rest, see EnemyDB.part
const FIRST_MONSTER_HP := 0.325  # only the region marked level 1 on the map
const BOSS := 200.0
static func lasts(secs: float) -> float: return NEW * LANDS * secs      # as health at the first level, before ramp()
static func monster_hp(b: int) -> float: return lasts(COMMON) * (FIRST_MONSTER_HP if not endless() and wild(b) == 0 else 1.0)

## How hard things hit. Somebody at a level has HEALTH more max HP for every boss before it: BODY from each of them (Game._boss_dead) and FOUND from hearts out of
## shops and chests. Damage is the same straight line, so a hit takes the same part of whoever belongs there, on every level, and more of somebody who walked past the bosses.
## A monster's hit of 12.5 takes an eighth of them and one of 50 a half: two to eight hits, by what it is, see hit(). A boss hits BLOW times as hard as its numbers say.
const BODY := 0.25               # 25 HP of the 100 you begin with
const FOUND := 0.2
const BLOW := 2.0
const LEAST := 12.5
const MOST := 50.0
static func hit(v: float) -> float: return clampf(v, LEAST, MOST) / v if v > 0.0 else 1.0      # what to multiply a cast with, whose hardest hit is v
static func felled(l: float) -> float: return float((wave - 1) / BLOCK + extra) if wave > 0 else maxf(l, 0.0)      # how many bosses somebody has beaten who belongs at that level
static func vigor(l: float) -> float: return 1.0 + (BODY + FOUND) * felled(l)      # and how much more HP they have
static func beyond(l: float) -> float: return 1.0 + 0.06 * (l - TOP) if wave > 0 and l > TOP else 1.0      # the endless waves have to end some time
static func place(l: float) -> float: return l if wave > 0 else base() + (l - base() - 0.2) / 0.97      # the level of a region, from that of its monsters once every boss before it is down, see Enemies.level_at
static func bite(l: float) -> float: return vigor(place(l)) * beyond(l)      # of a monster
static func blow(l: float) -> float: return BLOW * vigor(l) * beyond(l)      # of a boss

## How soon things attack again, from 0 to 1: fast at first and then less and less, and nothing is faster than in the city.
static func rush(l: float) -> float: return clampf(log(1.0 + maxf(l, 0.0)) / log(1.0 + TOP), 0.0, 1.0)
static func more(f: int) -> float: return 1.0 + 0.3 * (f - 1)      # prices, and coins that do not come from a monster
static func crowd(l: float) -> float: var lv := far(l); return lv if lv <= 11.0 else 11.0 + 7.0 * (1.0 - exp(-(lv - 11.0) / 25.0))      # the level that counts for numbers: screens and computers have limits, health does not
static func elites(l: float) -> float: var lv := far(l); return (0.05 + 0.018 * lv if lv <= 11.0 else 0.248 + 0.25 * (1.0 - exp(-(lv - 11.0) / 40.0))) * (3.0 if on("elite") else 1.0)

static func tier(l: float, roll: float) -> int:
	## Of an elite that turns up there. The third tier begins in the middle of the map, and most of them stay in the first. roll: 0 to 1.
	var lv := far(l); var top := clampf((lv - 5.0) * 0.03, 0.0, 0.2); return 3 if roll < top else (2 if roll < top + clampf((lv - 2.0) * 0.06, 0.0, 0.35) else 1)
static func pack(l: float, roll: float) -> int:
	## The tier of a camp, see Enemies.crew. l: the level of its region.
	var x := clampf(l / 8.5, 0.0, 1.0); var a := 0.18 * x; var b := 0.1 + 0.2 * x; var c := 0.3 + 0.1 * x; return 4 if roll < a else (3 if roll < a + b else (2 if roll < a + b + c else 1))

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
## The rules that ask for another way to fight, and not only for more care, wait until builds have found theirs: from this wave on.
const LATER := {"cover": 36, "habit": 36, "late": 36, "close": 36}
const APART := [["many", "few"], ["split", "few"], ["hot", "dash"]]      # not at the same time
## key: [name, what it means, icon]
const GIFTS := {
	"cash": ["Bonus Season", "Twice the coins from everything, until the boss is down.", "coin"],
	"rare": ["Good Stock", "Rarer modules and potentials, until the boss is down.", "omg"],
	"merge": ["Dealmakers", "The next boss offers rarer mergers, and one offer more.", "chain"],
	"core": ["Power Contract", "A legendary potential now. Boss offers for potentials count double.", "p_batt"],
}
static func on(k: String) -> bool: return k in rules
static func pays(k: String) -> bool: return gift == k
static func many(k: int) -> int: return 0 if k < 2 else (1 if k < 6 else (2 if k < 10 else (3 if k < 16 else 4)))      # how many rules, by how many bosses you have behind you
static func deal(world: String, w: int, last: Array = []) -> Array:
	## Rules and pay for the five waves that w belongs to. The same world always deals the same, but never the same rule twice in a row.
	var k := (w - 1) / BLOCK; var rng := RandomNumberGenerator.new(); rng.seed = hash([world, k, "deal"]); var r: Array = []
	if many(k) == 0: return [w, [], ""]
	for _try in 12:
		r = _roll(rng, many(k), w)
		if not r.any(func(q): return q in last): break
	return [w, r, GIFTS.keys()[rng.randi() % GIFTS.size()]]
static func _roll(rng: RandomNumberGenerator, k: int, w: int) -> Array:
	var out := []
	for r in _mix(rng, RULES.keys().filter(func(q): return w >= LATER.get(q, 1))):
		if out.size() >= k: break
		if not APART.any(func(q): return r in q and (q[0] in out or q[1] in out)): out.append(r)
	return out
static func _mix(rng: RandomNumberGenerator, l: Array) -> Array:
	for i in range(l.size() - 1, 0, -1): var j := rng.randi() % (i + 1); var t = l[i]; l[i] = l[j]; l[j] = t
	return l

static func state() -> Array: return [wave, rules, gift, extra]
static func fits(d) -> bool: return d is Array and (d.size() == 3 or d.size() == 4 and (d[3] is int or d[3] is float) and d[3] >= 0 and d[3] < 100) and (d[0] is int or d[0] is float) and d[0] >= 0 and d[0] < 1e9 and d[1] is Array and d[1].size() < 12 and d[2] is String
static func put(d: Array) -> void: wave = maxi(int(d[0]), 0); n = strength(level()) if wave > 0 else 1; rules = d[1].filter(func(k): return RULES.has(k)); gift = d[2] if GIFTS.has(d[2]) else ""; extra = int(d[3]) if d.size() > 3 else extra      # from another version: what it does not know is left out
static func climb(tier: int) -> void: if wave <= 0: n = strength(base() + tier) if plus > 0 else 1      # in NG+ it goes on with every boss. tier: how many are down
static func force_of(l: float) -> int: return strength(l) if wave <= 0 and plus > 0 else n      # of what lives at that level
static func clear() -> void: wave = 0; lead = 0; n = 1; rules = []; gift = ""; extra = 0

# ------------------------------------------------------------------ monsters
static func dress(def: Dictionary) -> Dictionary:
	## A monster as the rules want it. What it does by nature it keeps doing.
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
static func gold() -> float: return 0.67 if on("many") else (2.0 if on("few") else 1.0)      # the same health always pays the same
static func count() -> float: return 1.5 if on("many") else (0.5 if on("few") else 1.0)

const PARTS := ["m_fire", "m_ice", "m_zap", "m_tox", "t_fire", "t_tox", "split", "bounce", "big", "kb"]      # nothing that makes a shot impossible to dodge
static func arm(deck: Array, sd: int, elite: bool, f := n) -> Dictionary:
	## Monsters work on their modules as well. The stronger, the more is built into their shots, elites first, so it is what they do that grows
	## and not only their health. Everybody works out the same from the number of the monster.
	if f <= 1: return {}
	var r := RandomNumberGenerator.new(); r.seed = hash([sd, f, deck]); var k := int(log(f) * (0.8 if elite else 0.25) + r.randf()); var out := {}
	for id in deck:
		if not id is String or id == "" or out.has(id) or not Mods.is_shot(Mods.get_mod(id)): continue
		var own := []; for q in _mix(r, PARTS.duplicate()): if own.size() < k and Mods.can_merge(id, q): own.append(q)
		if not own.is_empty(): out[id] = Mods.word(id, own)
	return out

static func partner(boss: String, sd: int) -> String:
	## Who comes along with a boss, or nobody.
	if not endless() or not on("joint") and lap(wave) == 0 and not (boss == "algorithm" and n >= VENTURE): return ""      # the second time around nobody comes alone
	var l: Array = Geo.ARENAS.map(func(a): return a.boss).filter(func(b): return b != boss and b != "algorithm"); return l[posmod(hash([sd, n, boss]), l.size())]

# ------------------------------------------------------------------ seals
## Builds grow like a product of many parts, and health does not follow them all the way (see ramp). So later on a boss asks for something that
## more damage does not answer. At certain points of its health a seal closes: nothing hurts it until you have done what the seal wants, and then it
## stands open for a moment. Each seal is easy for some builds and awkward for others. The town before a boss says which ones it has.
## key: [name, what it wants, icon]
const SEALS := {
	"staff": ["Delegated", "Its helpers hold this seal. Beat everybody who is tied to it.", "p_layer"],
	"stamp": ["Rubber Stamps", "It counts hits, not damage. A very hard one counts as three.", "sign"],
	"turns": ["Two Signatures", "Hit it with different modules in turn. The same one twice hardly counts.", "if_alt"],
	"air": ["No Dead Air", "Keep hurting it. Every pause of more than a second costs progress.", "p_batt"],
	"visit": ["On-Site Inspection", "Stand in the golden circle. It moves.", "map"],
}
const SEALED := 60            # the first boss with seals: the first one you meet for the second time, so it is a new fight. One more every time the number of the wave doubles
static var sealing := true    # tests can leave them out
static func due(boss: String) -> int:
	## The wave this boss comes in next, or 0 on the map, where nobody has to wait for anybody.
	if not endless(): return 0
	for w in range(first(wave) + BLOCK - 1, wave + BLOCK * (Geo.ARENAS.size() + 1), BLOCK): if boss_of(w) == boss: return w
	return 0
static func seal_depth(w: int) -> int: return int(log(w / float(SEALED)) / log(2.0) + 1e-6)
static func seals(boss: String) -> Array:
	## Everybody works out the same, so you can be told long before the fight.
	var w := due(boss); if w < SEALED or not sealing: return []
	var r := RandomNumberGenerator.new(); r.seed = hash([w, boss, "seals"]); var out := []; var k := 1 + seal_depth(w) + int(boss == "algorithm")
	while out.size() < k:
		var l := _mix(r, SEALS.keys()); if not out.is_empty() and l[0] == out[-1]: l.reverse()      # never the same twice in a row
		out.append_array(l)
	return out.slice(0, k)
static func seal_at(k: int, all: int) -> float: return 1.0 - (k + 1.0) / (all + 1.0)      # the share of health at which seal number k closes
static func seal_goal(k: String, players: int) -> float:
	var d := maxi(seal_depth(maxi(wave, SEALED)), 0)
	match k:
		"staff": return 3.0 + d + players - 1
		"stamp": return roundf((30.0 + 10.0 * d) * (1.0 + 0.65 * (players - 1)))
		"turns": return 10.0 + 2.0 * d
		"visit": return 6.0 + floorf(d / 4.0) * 3.0      # three seconds a circle, and the way there takes longer than that
	return 6.0 + d      # seconds

# ------------------------------------------------------------------ what bosses offer
## Three stages, and no line between them. While you still look for modules, bosses give perks. The fuller your rows, the more often they offer
## to work on what you have: a merger, or something new for a potential. And the more of that you have done, the stranger the offers become:
## whole shots inside of other shots. Nothing of it asks how far you are, only for the build (ripe, deep).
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

static func tickets(rng: RandomNumberGenerator, powers: Array, grown: Dictionary, perks: Array, special := false, bag: Array = [], had := 0, more := 0) -> Array:
	## One of these is yours: a perk nobody has given you yet ("perk"), a merger ("merge:module:what goes in"), a merger you make yourself ("idea")
	## or something for a potential ("core:0:slot", see Mods.learn). Each is for another part of the build, so it is not only a question of which number is bigger.
	## bag: modules that could go into something. had: how many perks there are already. more: tickets on top of the usual ones.
	## special: a hidden boss fell. It only deals in the rarest.
	var out := []; var k := TICKETS + more + (1 if pays("merge") else 0); var most := ripe(powers, had) if perks.size() >= k else 1.0; var left := _mix(rng, perks.duplicate()); var now := force(powers)
	if not special:
		if not left.is_empty(): out.append(left.pop_back())
		if left.is_empty() or rng.randf() < most: out.append(core_offer(rng, powers, grown, now))
	if special or left.is_empty() or rng.randf() < most:
		var l := merge_offers(rng, powers, grown, k - out.size() if special or pays("merge") or left.is_empty() else maxi(k - out.size() - left.size(), 1), special, now)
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
const DOES := ["home", "pierce", "hop", "chain", "split", "bounce", "steal", "el", "tr", "size", "kb", "daze", "floaty", "strip", "drag", "infect", "spill", "encore"]      # what no forecast counts
const SURE := {Mods.F_CRITWET: Mods.WET, Mods.F_CRITBURN: Mods.FIRE, Mods.F_CRITOIL: Mods.OIL, Mods.F_CRITTOX: Mods.TOX, Mods.F_CRITICE: Mods.ICE}      # crits that need somebody to set them up
static func _good(v: float, m: Dictionary, powers: Array) -> bool:
	if v < LOSS: return false
	if v > 1.01 or m.keys().any(func(q): return q in DOES): return true
	var fl := int(m.get("fl", 0)); if fl & (Mods.F_PHASE | Mods.F_AUTOAIM) != 0: return true
	return SURE.keys().any(func(f): return fl & f != 0 and powers.any(func(p): return p.slots.any(func(s): return s != "" and _wets(Mods.get_mod(s), SURE[f]))))
static func _wets(m: Dictionary, el: int) -> bool: return (int(m.get("e", 0)) | int(m.get("m", {}).get("el", 0)) | int(m.get("m", {}).get("tr", 0))) & el != 0

static func merge_offers(rng: RandomNumberGenerator, powers: Array, grown: Dictionary, k: int, special := false, now := 0.0) -> Array:
	## Modifiers for the modules in your rows, and later whole shots (Mods.CARGO).
	var have := {}; for p in powers: for s in p.slots: if s != "" and Mods.is_shot(Mods.get_mod(s)): have[Mods.base(s)] = true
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
	while id == "" or Mods.db[id].type != Mods.T.MOD or Mods.db[id].has("uses") or Mods.db[id].has("wild") or Mods.astray(Mods.db[id].m) or ["star", "pay", "blood", "interest", "wait", "shout"].any(func(q): return Mods.db[id].m.has(q)) or not Mods.db[id].m.keys().any(func(q): return q in Mods.SCALED if hits else q in DOES): id = Mods.roll(rng, 4.0, Mods.T.MOD)
	return "always:" + id
static func mature(rng: RandomNumberGenerator, p: Dictionary, f := n) -> Dictionary:
	## A potential as good as the monsters it is from. Now and then one of them has learned something on the way that no other has.
	for i in mini(f - 1, 1000):
		var what := lesson(rng) if rng.randf() < 0.3 else "mana"
		Mods.learn(p, "mana" if what.begins_with("always") and what.get_slice(":", 1) in Mods.gifts(p) else what)
	return p
