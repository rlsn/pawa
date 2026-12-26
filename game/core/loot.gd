class_name Loot
## What falls off things. Kept free of nodes so tools/test_loot.gd can play thousands of hours of it.
##
## Monsters pay a coin or two at best. Modules are an event: the chance starts near zero after a drop and
## climbs with every dry kill, so more spawns do not mean proportionally more loot and nobody
## goes unlucky forever. Items are shared, and a kill, a boss or a chest holds the same for any number of players.

const OWN_WEIGHT := [1.0, 0.55, 0.22, 0.07, 0.02, 0.0]     # picking among what the monster carried
const OWN_KEEP := [1.0, 0.9, 0.45, 0.2, 0.08, 0.0]         # and whether the strong ones survive the fall

const SHARE := 0.2             # of what monsters dropped before 0.10.10: coins, modules and potentials. The coins of bosses, camps and the blood bank go by it too
const SPOILS := 0.3            # how often a boss leaves each of its two modules and its potential, or a camp that has become richer
const COIN := 0.34 * SHARE     # coins of a monster for each point of what it is worth

static func whole(rng: RandomNumberGenerator, v: float) -> int: return int(v) + int(rng.randf() < fposmod(v, 1.0))      # half a coin is a coin every other time
static func drink(rng: RandomNumberGenerator) -> String: return ["cola", "cola", "brew", "rage", "soup"][rng.randi() % 5]

static func worth(def: Dictionary) -> float: return clampf(def.get("gold", 8) / 10.0, 0.5, 1.8)

static func chance(def: Dictionary, elite: int, dry: float) -> float:
	if elite >= 0: return 0.3 * SHARE
	if dry * SHARE >= 60.0: return 1.0          # the worst luck there is: about 600 of the smallest monsters
	return clampf((0.006 + 0.0035 * dry * SHARE) * SHARE * sqrt(worth(def)), 0.0, 1.0)      # the same climb, stretched

static func enemy(rng: RandomNumberGenerator, def: Dictionary, level: float, elite: int, deck: Array, dry: float) -> Dictionary:
	## The coins are not whole yet, because the weather and the place still change them. See whole.
	var out := {"items": [], "gold": 0.0, "module": false}; var lv := maxf(level, 0.0)
	out.gold = maxf(def.get("gold", 8) * COIN * (1.0 + 0.18 * lv) * (3.0 if elite >= 0 else 1.0) * rng.randf_range(0.75, 1.25), SHARE)
	if rng.randf() < chance(def, elite, dry):
		out.module = true
		var n := 1 + (1 if rng.randf() < (0.25 if elite >= 0 else 0.12) else 0) + (1 if rng.randf() < (0.06 if elite >= 0 else 0.02) else 0)
		var own := []
		for m in deck: if not Mods.get_mod(m).get("hidden", false) and not m in own: own.append(m)
		for i in n: out.items.append("m:" + _module(rng, own, lv * 0.75 + (0.8 if elite >= 0 else 0.0)))
	if rng.randf() < (0.11 if elite >= 0 else 0.011) * SHARE: out.items.append(Game.pack_pot(Floors.core(rng, lv * 0.7 + (0.8 if elite >= 0 else 0.0))))
	if rng.randf() < (0.14 if elite >= 0 else 0.05): out.items.append(drink(rng))
	return out

static func _module(rng: RandomNumberGenerator, own: Array, tier: float) -> String:
	if not own.is_empty() and rng.randf() < 0.65:
		var id: String = own[Mods.pick_weighted(rng, own.map(func(m): return OWN_WEIGHT[Mods.get_mod(m).rar]))]
		if rng.randf() < OWN_KEEP[Mods.get_mod(id).rar]: own.erase(id); return id
	return Floors.pick(rng, tier)

static func gacha(r: RandomNumberGenerator, v: float, t: float) -> Dictionary:
	if v < 0.08: return {"gold": 1, "items": []}
	if v < 0.62: return {"gold": 0, "items": ["m:" + Floors.pick(r, t)]}
	if v < 0.80: return {"gold": 0, "items": ["m:" + Floors.pick(r, t + 1.0), "m:" + Floors.pick(r, t)]}
	if v < 0.93: return {"gold": 0, "items": [Game.pack_pot(Floors.core(r, t + 1.0))]}
	if v < 0.965: return {"gold": 0, "items": ["heart"]}
	if v < 0.985: return {"gold": 0, "items": ["m:" + Floors.pick(r, t + 5.0), drink(r)]}
	return {"gold": int(100 * Floors.more(Floors.n)), "items": ["m:" + ["omg", "nuke", "omega"][r.randi() % 3]]}

static func gacha_cost(level: int) -> int: return 50 + 12 * level

static func blood(level: int, lately: float) -> int:
	## Coins for 40% of your health. Standing at the bank all day must not beat playing, so it goes by the same share as they do, and pays less for each recent visit; kills bring the price back.
	return maxi(int((22 + 8 * level) * SHARE * pow(0.55, lately)), 1)

static var sig_chance := 0.05      # how often a boss lets go of its signature
static func bounty(level: int) -> int: return roundi((90 + 40 * level) * SHARE)
static func boss(rng: RandomNumberGenerator, type: String, level: int, sig := true) -> Dictionary:
	## With or without its signature, which whoever kills it rolls for: there is one of each in a world, and none once somebody has it. Two modules
	## and a potential each have their own chance, so now and then there are only coins.
	var t := level * 0.6; var out := {"gold": bounty(level), "items": ["m:" + BossDB.B[type].sig] if sig else []}
	for i in 2: if rng.randf() < SPOILS: out.items.append("m:" + Floors.pick(rng, 3.0 + t))
	if rng.randf() < SPOILS: out.items.append(Game.pack_pot(Floors.core(rng, 2.5 + t * 0.8)))
	return out

static func camp(rng: RandomNumberGenerator, level: float, hot: bool, bosses: int) -> Dictionary:
	## What the last monster of a camp leaves behind. hot: a boss fell near it.
	var out := {"gold": whole(rng, ((60 if hot else 20) + 10 * bosses) * Floors.more(Floors.n) * SHARE), "items": []}
	if hot:
		if rng.randf() < SPOILS: out.items.append("m:" + Floors.pick(rng, level + 2.0))
		if rng.randf() < SPOILS: out.items.append(Game.pack_pot(Floors.core(rng, level + 1.0)))
	elif rng.randf() < 0.5: out.items.append(drink(rng))
	return out

static func wave(rng: RandomNumberGenerator, level: float, players: int) -> Dictionary:
	## What a wave leaves behind, the first time it is beaten. There are no chests to look for between two of them, so this is what they would have held:
	## one module for everybody, because all of it is shared, and now and then something better.
	var out := {"gold": int((16 + 5 * level) * Floors.more(Floors.n)), "items": []}
	if rng.randf() < 0.42: out.items.append(Game.pack_pot(Floors.core(rng, level + 1.4)))
	if rng.randf() < 0.14: out.items.append("heart")
	if rng.randf() < 0.3: out.items.append(drink(rng))
	for i in players: out.items.append("m:" + Floors.pick(rng, level + 2.6))      # few, but worth a look
	return out

static func shelf(rng: RandomNumberGenerator, level: int, luck: float) -> Array:
	## Seven things for sale. Further out the shelves hold rarer goods: the floor under every
	## module and potential rises with the level, and the snack makes way for a second potential.
	var t := 0.5 + level * 0.65 + luck; var its := []; var low := mini(level / 5, 2); var star := mini(level / 3 + (1 if level > 0 else 0), 4)
	for k in 4: its.append("m:" + at_least(rng, t, star if k == 0 else low, [-1, Mods.T.PROJ, Mods.T.MOD, Mods.T.MULTI][k]))
	its.append(Game.pack_pot(pot_at_least(rng, t, mini((level + 1) / 3, 3))))
	its.append(Game.pack_pot(pot_at_least(rng, t, mini(level / 4, 2))) if level >= 4 else ["cola", "brew", "rage", "soup"][rng.randi() % 4]); its.append("heart")
	return its

static func at_least(rng: RandomNumberGenerator, tier: float, rar: int, type := -1) -> String:
	var best := "spark"; var br := -1
	for i in 60:
		var id := Floors.pick(rng, tier + i * 0.25, type); var q: int = Mods.get_mod(id).rar      # keeps looking in ever better places
		if q >= rar: return id
		if q > br: best = id; br = q
	return best

static func pot_at_least(rng: RandomNumberGenerator, tier: float, rar: int) -> Dictionary:
	var p := Floors.core(rng, tier)
	for i in 60:
		if p.rar >= rar: break
		p = Floors.core(rng, tier + i * 0.25)
	return p

static func chest(rng: RandomNumberGenerator, kind: int, tier: float) -> Array:
	## Lunchbox, safe, briefcase.
	var its := []; var n: int = [1, 2, 3][kind]
	for i in n: its.append("m:" + Floors.pick(rng, tier))
	if rng.randf() < [0.16, 0.42, 0.95][kind]: its.append(Game.pack_pot(Floors.core(rng, tier)))
	if rng.randf() < [0.05, 0.14, 0.4][kind]: its.append("heart")
	if rng.randf() < 0.3: its.append(drink(rng))
	return its
