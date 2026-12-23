class_name Loot
## What falls off things. Kept free of nodes so tools/test_loot.gd can play thousands of hours of it.
##
## Monsters always pay coins. Modules are an event: the chance starts near zero after a drop and
## climbs with every dry kill, so more spawns do not mean proportionally more loot and nobody
## goes unlucky forever. Loot is instanced per player, so co-op scales the odds down, not up.

const OWN_WEIGHT := [1.0, 0.55, 0.22, 0.07, 0.02, 0.0]     # picking among what the monster carried
const OWN_KEEP := [1.0, 0.9, 0.45, 0.2, 0.08, 0.0]         # and whether the strong ones survive the fall

static func worth(def: Dictionary) -> float: return clampf(def.get("gold", 8) / 10.0, 0.5, 1.8)

static func chance(def: Dictionary, elite: int, dry: float, players: int) -> float:
	if elite >= 0: return 0.7
	if dry >= 36.0: return 1.0          # the worst luck there is: about 70 of the smallest monsters
	return clampf((0.012 + 0.0105 * dry) * sqrt(worth(def)) / (1.0 + 0.35 * (players - 1)), 0.0, 1.0)

static func enemy(rng: RandomNumberGenerator, def: Dictionary, level: float, elite: int, deck: Array, dry: float, players: int) -> Dictionary:
	var out := {"items": [], "gold": 1, "module": false}; var lv := maxf(level, 0.0); var share := 1.0 + 0.3 * (players - 1)
	out.gold = maxi(int(def.get("gold", 8) * 0.34 * (1.0 + 0.18 * lv) * (3.0 if elite >= 0 else 1.0) * rng.randf_range(0.75, 1.25) / share), 1)
	if rng.randf() < chance(def, elite, dry, players):
		out.module = true
		var n := 1 + (1 if rng.randf() < (0.25 if elite >= 0 else 0.12) else 0) + (1 if rng.randf() < (0.06 if elite >= 0 else 0.02) else 0)
		var own := []
		for m in deck: if not Mods.get_mod(m).get("hidden", false) and not m in own: own.append(m)
		for i in n: out.items.append("m:" + _module(rng, own, lv * 0.75 + (0.8 if elite >= 0 else 0.0)))
	if rng.randf() < (0.08 if elite >= 0 else 0.007) / share: out.items.append(Game.pack_pot(Mods.roll_potential(rng, lv * 0.7 + (0.8 if elite >= 0 else 0.0))))
	if rng.randf() < (0.14 if elite >= 0 else 0.05) / share: out.items.append("potion")
	return out

static func _module(rng: RandomNumberGenerator, own: Array, tier: float) -> String:
	if not own.is_empty() and rng.randf() < 0.65:
		var id: String = own[Mods.pick_weighted(rng, own.map(func(m): return OWN_WEIGHT[Mods.get_mod(m).rar]))]
		if rng.randf() < OWN_KEEP[Mods.get_mod(id).rar]: own.erase(id); return id
	return Mods.roll(rng, tier)

static func boss(rng: RandomNumberGenerator, type: String, tier: int) -> Dictionary:
	## The signature is certain. Everything else is a bonus.
	return {"gold": 110 + 45 * tier, "items": ["m:" + BossDB.B[type].sig, "m:" + Mods.roll(rng, 3.0 + tier), "m:" + Mods.roll(rng, 3.0 + tier), Game.pack_pot(Mods.roll_potential(rng, 2.5 + tier * 0.8)), "potion"]}
