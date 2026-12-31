class_name Loot
## What falls off things. Kept free of nodes so tools/test_loot.gd can play thousands of hours of it.
##
## One private roll per participant, which nobody else sees. Chests and event prizes pay in full. Repeatable kills pay
## in proportion to health per player, stretching each player's own dry streak by the inverse of that share.

const OWN_WEIGHT := [1.0, 0.55, 0.22, 0.07, 0.02, 0.0]     # picking among what the monster carried
const OWN_KEEP := [1.0, 0.9, 0.4, 0.12, 0.04, 0.0]        # and whether the strong ones survive the fall

const SHARE := 0.2             # of what monsters dropped before 0.10.10: coins, modules and potentials. The coins of bosses and camps go by it too
const SPOILS := 0.2            # how often a boss leaves a potential, before rise(). Its module is certain, see choice()
const COIN := 0.34 * SHARE     # coins of a monster for each point of what it is worth
const LEAST := 1               # minimum before sharing and rounding
## How often monsters drop a module, by the level of the place: often as long as slots are empty, seldom once the bag is full of spares. Together with the
## module that every boss pays, a run finds as many as before 0.20.0. tools/test_loot.gd adds them up.
const FRONT := [1.75, 1.6, 1.4, 1.0, 0.65, 0.45, 0.35, 0.3, 0.3, 0.3, 0.3]
static func front(level: float) -> float:
	if Floors.endless() or Floors.plus > 0: return 1.0      # everybody has a build there
	var l := clampf(level, 0.0, FRONT.size() - 1.0); return lerpf(FRONT[int(l)], FRONT[mini(int(l) + 1, FRONT.size() - 1)], l - int(l))

## Everything that is handed out goes by these: monsters, bosses, waves, camps, the arcade, the shops and the gacha. Chances in percent of an uncommon, a rare, an epic and a legendary one, the rest is common, and a potential that would be is uncommon instead. Then what every
## level of the place adds to each, and every level of ascension. tools/test_loot.gd counts them.
const ODDS := {
	"gacha": [[27.0, 9.0, 5.0, 0.8], [1.0, 0.6, 0.2, 0.05], [0.5, 0.3, 0.12, 0.03]],
	"goods": [[20.0, 3.5, 0.6, 0.06], [2.0, 1.0, 0.3, 0.05], [0.5, 0.4, 0.15, 0.025]],      # modules
	"core": [[34.0, 12.0, 2.5, 0.3], [1.2, 1.0, 0.35, 0.07], [0.4, 0.4, 0.15, 0.03]],       # potentials and hearts
}
const FAR := 15.0              # no level counts for more than this, or the endless waves would end in nothing but legendaries
const LUCK := 1.0 / 3.0        # how often the Loyalty Card makes something one tier rarer. Its text says so, too
static func odds(k: String, level: float) -> Array:
	var o: Array = ODDS[k]; var l := clampf(level, 0.0, FAR); var w := range(4).map(func(i): return o[0][i] + o[1][i] * l + o[2][i] * Asc.now())
	w[0] = minf(w[0], 100.0 - w[1] - w[2] - w[3]); return [maxf(100.0 - w[0] - w[1] - w[2] - w[3], 0.0)] + w
static func grade(rng: RandomNumberGenerator, k: String, level: float, luck := 0.0, least := 0) -> int:
	## Good Stock looks twice and takes the rarer one. The Loyalty Card comes last, on top of what is certain anyway, and nothing is rarer than legendary.
	var w := odds(k, level); var r := Mods.pick_weighted(rng, w); if Floors.pays("rare"): r = maxi(r, Mods.pick_weighted(rng, w))
	r = maxi(r, least); return mini(r + 1, 4) if luck > 0.0 and rng.randf() < luck * LUCK else r
const FOND := 0.35             # how often a module is one that its region is fond of. How rare it is has been rolled before that, so no region is richer than another
const FAVOURITES := [          # by Geo.B. Every region has something common, uncommon and rare, the first ones are what the map shows
	["potato", "duck", "dodge", "trolley", "bees", "cat", "ball", "quick", "breakfast", "p_comfy", "broom", "nest", "sedan", "reclaim"],
	["frogs", "imp", "webs", "stag", "home", "saw", "float", "sidekick", "bees", "nest", "wish", "passon", "credit"],
	["frost", "snowball", "long", "cryo", "critice", "snowcloud", "m_ice", "later", "attention", "p_layer", "overpaid", "nobody"],
	["traffic", "miles", "hubcap", "rush", "fire", "mach", "fast", "molotov", "t_fire", "brim", "firecloud", "sedan"],
	["potion", "strip", "oil", "acid", "venom", "toxcloud", "m_tox", "t_oil", "t_tox", "crittox", "passon", "short"],
	["banana", "water", "coffee", "grapple", "magnet", "cloud", "duck", "m_wet", "critwet", "p_fins", "inhale", "dance"],
	["card", "cease", "tips", "invoice", "shake40", "train", "mum", "clip", "ooo", "filler", "micro", "vending", "gossip", "army", "takeover", "orbital"],
	["quills", "slowburn", "exit", "bleed", "vamp", "crew", "buck", "confetti", "hook", "steal", "nado", "recall", "hole"],
	["palm", "levit", "shuriken", "slash", "cutfirst", "bubble", "focus", "zerog", "desk", "veil", "if_calm", "heal", "paid", "roundtrip", "divineblade"],
	["toaster", "hotpotato", "crunch", "brim", "critburn", "firecloud", "coffee", "m_fire", "tnt", "fire", "follow", "m_boom", "meteor", "dragon"],
	["stare", "chaos", "forkspear", "lag", "wildcard", "phase", "later", "glitter", "laser", "echoes", "tele", "dup2", "hole", "nobody"],
	["lift", "pigeon", "blower", "if_air", "plan", "zap", "float", "zerog", "m_zap", "p_jump", "wish", "call", "orbital"],
	["nade", "row3", "jab", "mine", "domino", "stasis", "later", "tnt", "heavy", "p_hard", "p_glow", "hammer", "piano"],
	["water", "kb", "webs", "grapple", "bowl", "well", "frost", "m_wet", "hook", "p_fins", "shark", "inhale", "takeover", "moon"],
]
static func module(rng: RandomNumberGenerator, k: String, level: float, luck := 0.0, type := -1, least := 0, b := -1) -> String:
	## b: the region it is from, -1 if it is from nowhere in particular.
	if Mods.db.is_empty(): Mods._build()
	var fond := b >= 0 and rng.randf() < FOND
	for r in range(grade(rng, k, level, luck, least), -1, -1):
		if fond:
			var own: Array = FAVOURITES[b].filter(func(id): return Mods.db[id].rar == r and (type < 0 or Mods.db[id].type == type))
			if not own.is_empty(): return "m:" + own[rng.randi() % own.size()]
		var l: Array = Mods.by_rarity[r].filter(func(id): return type < 0 or Mods.db[id].type == type); if not l.is_empty(): return "m:" + l[rng.randi() % l.size()]
	return "m:spark"
static func core(rng: RandomNumberGenerator, level: float, luck := 0.0, least := 0) -> Dictionary: return Game.pack_pot(Floors.mature(rng, Mods.roll_type(rng, rng.randi() % Mods.POT_KINDS.size(), grade(rng, "core", level, luck, maxi(least, 1)))))
static func heart(rng: RandomNumberGenerator, level: float, luck := 0.0) -> String: return "heart%d" % grade(rng, "core", level, luck)
static func rise(level: float) -> float: return 1.0 + 0.03 * clampf(level, 0.0, FAR) + 0.02 * Asc.now()      # and how much more there is of what camps, bosses, waves and the arcade pay

## Joining friends on the map who have beaten bosses already: about four fifths of the modules one finds on the way (half a dozen to begin
## with and five a region), a potential for every second boss or so, the coins, and a perk for each of those bosses, which nobody can win any
## more in that world. At the level of the region they are in now. tools/test_balance.gd checks that it is enough to be of use there.
const CATCH_UP := {"mods": [6, 5], "cores": 0.6, "gold": [150, 120], "cut": 0.8}      # cut: a fifth less, so whoever comes late stays below those who were there
static func catch_up(rng: RandomNumberGenerator, bosses: int, level: int, room: int, first := true) -> Dictionary:
	## {items, gold, perks}. room: what the bag has space for. first: they have nothing from this world yet, so the half dozen and the first coins as well.
	var el := level * 0.97 + 0.3; var n := kit_size(bosses, first); var cores := mini(n.cores, 8); var out := {"items": [], "gold": n.gold, "perks": bosses}
	for i in mini(cores, maxi(room, 0)): out.items.append(core(rng, el, 0.0, 1))
	for i in mini(n.mods, maxi(room - cores, 0)): out.items.append(module(rng, "goods", el, 0.0, [Mods.T.PROJ, Mods.T.MOD, Mods.T.MULTI, -1][i % 4]))
	return out

static func kit_size(bosses: int, first: bool) -> Dictionary:
	## How many potentials and modules, and how many coins, before the bag says how much fits.
	var c: float = CATCH_UP.cut
	return {"cores": maxi(roundi(bosses * CATCH_UP.cores * c), mini(bosses, 1)), "mods": roundi((CATCH_UP.mods[0] * int(first) + CATCH_UP.mods[1] * bosses) * c), "gold": roundi((CATCH_UP.gold[0] * int(first) + CATCH_UP.gold[1] * bosses) * c)}

static func whole(rng: RandomNumberGenerator, v: float) -> int: return int(v) + int(rng.randf() < fposmod(v, 1.0))      # half a coin is a coin every other time
static func drink(rng: RandomNumberGenerator) -> String: return ["cola", "cola", "brew", "rage", "soup"][rng.randi() % 5]

static func worth(def: Dictionary) -> float: return clampf(def.get("gold", 8) / 10.0, 0.5, 1.8)

static func crowd(n: int) -> float: return 1.0 + 0.4 * (n - 1)
static func share(n: int) -> float: return crowd(n) / n

static func chance(def: Dictionary, elite: int, dry: float, s := 1.0) -> float:
	## s: the share of one player in a party, times front(). It stretches a dry streak by as much as it lowers the chance.
	if elite >= 0: return EnemyDB.TIER[EnemyDB.rank(elite)].mod * s
	var drought := dry * SHARE * s
	if drought >= 60.0: return 1.0
	return clampf((0.006 + 0.0035 * drought) * SHARE * sqrt(worth(def)) * s, 0.0, 1.0)

static func enemy(rng: RandomNumberGenerator, def: Dictionary, level: float, elite: int, deck: Array, dry: float, s := 1.0, b := -1) -> Dictionary:
	## The coins are not whole yet, because the weather and the place still change them. See whole. An elite mostly pays coins, more with every tier.
	var out := {"items": [], "gold": 0.0, "module": false, "dry": dry}; var lv := maxf(Floors.far(level), 0.0); var up: Dictionary = EnemyDB.TIER[EnemyDB.rank(elite)]
	out.gold = maxf(def.get("gold", 8) * COIN * (1.0 + 0.18 * lv) * up.gold * rng.randf_range(0.75, 1.25), LEAST)
	if rng.randf() < chance(def, elite, out.dry, s * front(level)):
		out.module = true; out.dry = 0.0
		var n := 1 + (1 if rng.randf() < (0.25 if elite >= 0 else 0.12) else 0) + (1 if rng.randf() < (0.06 if elite >= 0 else 0.02) else 0)
		var own := []
		for m in deck:
			var mod := Mods.get_mod(m)
			if mod.has("rar") and not mod.get("hidden", false) and not m in own: own.append(m)
		for i in n: out.items.append(_module(rng, own, lv + (2.0 if elite >= 0 else 0.0), b))
	else: out.dry += worth(def)
	if rng.randf() < (up.core if elite >= 0 else 0.011 * SHARE) * s: out.items.append(core(rng, lv + (2.0 if elite >= 0 else 0.0)))
	if rng.randf() < (0.14 if elite >= 0 else 0.05) * s: out.items.append(drink(rng))
	return out

static func _module(rng: RandomNumberGenerator, own: Array, level: float, b := -1) -> String:
	if not own.is_empty() and rng.randf() < 0.65:
		var id: String = own[Mods.pick_weighted(rng, own.map(func(m): return OWN_WEIGHT[Mods.get_mod(m).rar]))]
		if rng.randf() < OWN_KEEP[Mods.get_mod(id).rar]: own.erase(id); return "m:" + id
	return module(rng, "goods", level, 0.0, -1, 0, b)

static func gacha(rng: RandomNumberGenerator, level: float, luck: float, b := -1) -> Dictionary: return {"gold": 0, "items": [module(rng, "gacha", level, luck, -1, 0, b)]}      # one capsule, one module

static func gacha_cost(level: int) -> int: return 50 + 12 * level

static var sig_chance := 0.05      # how often a boss lets go of its signature
static func bounty(level: int) -> int: return roundi((70 + 30 * level) * SHARE * (1.0 + 0.02 * Asc.now()))
static func boss(rng: RandomNumberGenerator, type: String, level: int, sig := true) -> Dictionary:
	## With or without its signature, which each fighter can win once per world, and now and then a potential. The module comes on top: everybody
	## who fought picks one of three, see choice() and Game.picks.
	var up := SPOILS * rise(level); var out := {"gold": bounty(level), "items": ["m:" + BossDB.B[type].sig] if sig else []}
	if rng.randf() < up: out.items.append(core(rng, level + 4.0))
	return out
const CHOICE := 3
static func choice(rng: RandomNumberGenerator, level: float, b: int) -> Array:
	## Three different modules that the region of a boss is fond of. The first one is never common, so there is always something to be glad about.
	var out := []; if Mods.db.is_empty(): Mods._build()
	for i in CHOICE:
		var r := grade(rng, "goods", level + 4.0, 0.0, int(i == 0)); var l := []
		for q in range(r, -1, -1) + range(r + 1, 5):      # not every region has something of every rarity
			l = FAVOURITES[b].filter(func(id): return Mods.db[id].rar == q and not id in out); if not l.is_empty(): break
		out.append(l[rng.randi() % l.size()])
	return out

static func lady(rng: RandomNumberGenerator, level: int) -> Dictionary:
	## Nobody gets this far by accident: five modules and two potentials of the best there is, a big heart, and ten times the coins.
	var out := {"gold": bounty(level) * 10, "items": ["heart4"]}
	for i in 5: out.items.append(module(rng, "goods", level + 8.0))
	for i in 2: out.items.append(core(rng, level + 8.0))
	return out

const CAMP := [1.0, 1.0, 1.6, 2.4, 3.5]      # coins of a camp, by its tier
static func camp(rng: RandomNumberGenerator, level: float, hot: bool, bosses: int, tier := 1, b := -1) -> Dictionary:
	## What the last monster of a camp leaves behind. hot: a boss fell near it. tier: how hard it was.
	var up := rise(level); var out := {"gold": whole(rng, (10 * CAMP[tier] * (1.5 if hot else 1.0) + 5 * bosses) * up * Floors.more(Floors.n) * SHARE), "items": []}
	if hot:
		if rng.randf() < 0.15 * up: out.items.append(module(rng, "goods", level + 2.0, 0.0, -1, 0, b))
		if rng.randf() < 0.15 * up: out.items.append(core(rng, level + 1.0))
	else:
		if tier > 2 and rng.randf() < 0.05 * (tier - 2) * up: out.items.append(module(rng, "goods", level + 1.0, 0.0, -1, 0, b))
		if rng.randf() < 0.25 * up: out.items.append(drink(rng))
	return out

static func wave(rng: RandomNumberGenerator, level: float, players: int, goal := false) -> Dictionary:
	## What a wave leaves behind, the first time it is beaten. There are no chests to look for between two of them, so this is what they would have held:
	## one module per player and now and then something better. goal: it asked for more than beating it, see Goals.
	level = Floors.far(level)
	var up := rise(level); var out := {"gold": int((10 + 3 * level) * (1.0 + 0.02 * Asc.now()) * Floors.more(Floors.n)), "items": []}
	if rng.randf() < 0.2 * up: out.items.append(core(rng, level + 1.0))
	if rng.randf() < 0.08 * up: out.items.append(heart(rng, level))
	if goal: out.gold = int(out.gold * GOAL)
	if goal or rng.randf() < 0.3: out.items.append(drink(rng))
	for i in players: out.items.append(module(rng, "goods", level + 2.0))
	return out

const GOAL := 1.5              # coins of a wave or an arcade that had a goal of its own, and a drink on top
static func arcade(rng: RandomNumberGenerator, level: float, tier := 1, b := -1, goal := false) -> Dictionary:
	## The prize for its wave. The machine works again after a while, so this must not be worth waiting for.
	var out := {"gold": int(20 * [1.0, 1.0, 1.5, 2.2][tier] * rise(level) * Floors.more(Floors.n)), "items": [module(rng, "goods", level, 0.0, -1, 0, b)]}
	if rng.randf() < 0.05: out.items.append(core(rng, level))
	if goal: out.gold = int(out.gold * GOAL); out.items.append(drink(rng))
	return out

static func shelf(rng: RandomNumberGenerator, level: int, luck: float, b := -1) -> Array:
	## Ten things for sale: one to three potentials, a heart three times out of four, and the rest are modules. Rare ones are luck here as everywhere,
	## only the first module is never common away from home, and rare at least far out. Drinks have a machine of their own, see Pois._drinks.
	var its := []; var cores := 1 + rng.randi() % SHELF_CORES; var hearts := int(rng.randf() < 0.75)
	for k in SHELF - cores - hearts: its.append(module(rng, "goods", level, luck, [-1, Mods.T.PROJ, Mods.T.MOD, Mods.T.MULTI][k] if k < 4 else -1, int(level >= 1) + int(level >= 6) if k == 0 else 0, b))
	for k in cores: its.append(core(rng, level, luck))
	if hearts: its.append(heart(rng, level, luck))
	return its
const SHELF := 10
const SHELF_CORES := 3

static func chest(rng: RandomNumberGenerator, kind: int, level: float, luck := 0.0) -> Array:
	## Lunchbox, safe, briefcase. They stand in camps and are free once the camp is beaten, so this is most of what clearing one pays.
	var its := []; var up := rise(level); var l := level + 2.0 * kind
	for i in maxi(kind, 1) + int(kind > 0 and rng.randf() < 0.35 * up): its.append(module(rng, "goods", l, luck))
	if rng.randf() < [0.07, 0.2, 0.5][kind] * up: its.append(core(rng, l, luck))
	if rng.randf() < [0.03, 0.08, 0.22][kind] * up: its.append(heart(rng, l, luck))
	if rng.randf() < 0.3: its.append(drink(rng))
	return its
