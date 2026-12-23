class_name Loot
## What falls off things. Kept free of nodes so tools/test_loot.gd can play thousands of hours of it.
##
## Monsters always pay coins. Modules are an event: the chance starts near zero after a drop and
## climbs with every dry kill, so more spawns do not mean proportionally more loot and nobody
## goes unlucky forever. Items are shared: one pile for everybody, so co-op drops more of them.

const OWN_WEIGHT := [1.0, 0.55, 0.22, 0.07, 0.02, 0.0]     # picking among what the monster carried
const OWN_KEEP := [1.0, 0.9, 0.45, 0.2, 0.08, 0.0]         # and whether the strong ones survive the fall

static func party(players: int) -> float: return players / (1.0 + 0.2 * (players - 1))      # how much more a group finds in total
static func drink(rng: RandomNumberGenerator) -> String: return ["cola", "cola", "brew", "rage", "soup"][rng.randi() % 5]

static func worth(def: Dictionary) -> float: return clampf(def.get("gold", 8) / 10.0, 0.5, 1.8)

static func chance(def: Dictionary, elite: int, dry: float, players: int) -> float:
	if elite >= 0: return minf(0.7 * party(players), 1.0)
	if dry >= 36.0: return 1.0          # the worst luck there is: about 70 of the smallest monsters
	return clampf((0.012 + 0.0105 * dry) * sqrt(worth(def)) * party(players) * party(players), 0.0, 1.0)      # squared, because every drop resets the climb for the whole group

static func enemy(rng: RandomNumberGenerator, def: Dictionary, level: float, elite: int, deck: Array, dry: float, players: int) -> Dictionary:
	var out := {"items": [], "gold": 1, "module": false}; var lv := maxf(level, 0.0); var share := 1.0 + 0.3 * (players - 1)
	out.gold = maxi(int(def.get("gold", 8) * 0.34 * (1.0 + 0.18 * lv) * (3.0 if elite >= 0 else 1.0) * rng.randf_range(0.75, 1.25) / share), 1)
	if rng.randf() < chance(def, elite, dry, players):
		out.module = true
		var n := 1 + (1 if rng.randf() < (0.25 if elite >= 0 else 0.12) else 0) + (1 if rng.randf() < (0.06 if elite >= 0 else 0.02) else 0)
		var own := []
		for m in deck: if not Mods.get_mod(m).get("hidden", false) and not m in own: own.append(m)
		for i in n: out.items.append("m:" + _module(rng, own, lv * 0.75 + (0.8 if elite >= 0 else 0.0)))
	if rng.randf() < (0.11 if elite >= 0 else 0.011) * party(players): out.items.append(Game.pack_pot(Mods.roll_potential(rng, lv * 0.7 + (0.8 if elite >= 0 else 0.0))))
	if rng.randf() < (0.14 if elite >= 0 else 0.05) * party(players): out.items.append(drink(rng))
	return out

static func _module(rng: RandomNumberGenerator, own: Array, tier: float) -> String:
	if not own.is_empty() and rng.randf() < 0.65:
		var id: String = own[Mods.pick_weighted(rng, own.map(func(m): return OWN_WEIGHT[Mods.get_mod(m).rar]))]
		if rng.randf() < OWN_KEEP[Mods.get_mod(id).rar]: own.erase(id); return id
	return Mods.roll(rng, tier)

static func boss(rng: RandomNumberGenerator, type: String, tier: int, players := 1) -> Dictionary:
	## The signature is certain, one for each player. Everything else is a bonus.
	var its := []
	for i in players: its.append_array(["m:" + BossDB.B[type].sig, "m:" + Mods.roll(rng, 3.0 + tier), "m:" + Mods.roll(rng, 3.0 + tier), Game.pack_pot(Mods.roll_potential(rng, 2.5 + tier * 0.8))])
	return {"gold": 110 + 45 * tier, "items": its}

static func chest(rng: RandomNumberGenerator, kind: int, tier: float, players := 1) -> Array:
	## Lunchbox, safe, briefcase.
	var its := []; var n: int = [1, 2, 3][kind]
	for i in players - 1: if rng.randf() < 0.5: n += 1
	for i in n: its.append("m:" + Mods.roll(rng, tier))
	if rng.randf() < [0.16, 0.42, 0.95][kind]: its.append(Game.pack_pot(Mods.roll_potential(rng, tier)))
	if rng.randf() < [0.05, 0.14, 0.4][kind]: its.append("heart")
	if rng.randf() < 0.3: its.append(drink(rng))
	return its
