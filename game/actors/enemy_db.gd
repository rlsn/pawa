class_name EnemyDB
## Bestiary. Decks are real module lists run through the same Power engine players use,
## and what a monster carries is what it drops.
##  ai: strafe | rush | leap | fly | tank | turret | bomb
const E := {
	"dummy": {"n": "Training Dummy", "rig": ["dummy", "ffffff", "ffffff", "ffffff", "ff4060"], "hp": 400, "sp": 0.0, "r": 0.6, "h": 1.0, "ai": "none", "b": [], "decks": [[]], "gold": 0},
	# suburbs and everywhere
	"thug": {"n": "Awakened Thug", "rig": ["thug", "4a5578", "2e3448", "e0b090", "ff5a3c"], "hp": 42, "sp": 5.2, "r": 0.55, "h": 0.95, "ai": "strafe", "rng": [9, 20], "b": [0, 6], "w": 1.0, "delay": 0.45, "rech": 1.6, "wind": 0.4, "gold": 6,
		"decks": [["spark", "spark"], ["nail", "nail", "nail"], ["s2", "spark", "spark"], ["nade"], ["ball", "bounce", "ball"]]},
	"rat": {"n": "Mutant Raccoon", "rig": ["rat", "8b8f9c", "2f323c", "ffffff", "ffcf33"], "hp": 28, "sp": 8.5, "r": 0.6, "h": 0.55, "ai": "leap", "rng": [0, 6], "b": [0, 1, 6], "w": 0.9, "delay": 0.5, "rech": 1.1, "wind": 0.3, "gold": 4, "decks": [["claw"], ["m_tox", "claw"]]},
	"roomba": {"n": "Rogue Vacuum", "rig": ["roomba", "e8ebf2", "ffffff", "ffffff", "ff2d2d"], "hp": 24, "sp": 9.5, "r": 0.6, "h": 0.35, "ai": "bomb", "rng": [0, 2.6], "b": [0, 6], "w": 0.6, "delay": 1.0, "rech": 1.0, "wind": 0.55, "gold": 5, "decks": [["boom"], ["m_fire", "boom"], ["cryo"]]},
	# city
	"suit": {"n": "Middle Manager", "rig": ["suit", "39415c", "2c3247", "e8c0a0", "5cf2ff"], "hp": 60, "sp": 4.6, "r": 0.55, "h": 0.95, "ai": "strafe", "rng": [14, 28], "b": [6], "w": 1.0, "delay": 0.3, "rech": 1.9, "wind": 0.6, "gold": 11, "decks": [["s3", "card", "card", "card"], ["laser"], ["trident", "card", "card", "card"], ["chain", "zap"]]},
	"riot": {"n": "Riot Bot", "rig": ["riot", "3d4a6b", "c9d2e4", "ffffff", "ff5a3c"], "hp": 170, "sp": 3.0, "r": 1.0, "h": 1.15, "ai": "tank", "rng": [6, 22], "b": [6, 3], "w": 0.5, "delay": 0.5, "rech": 2.2, "wind": 0.6, "gold": 20, "decks": [["buck", "buck"], ["rocket"], ["fork", "nade", "nade"]]},
	"drone": {"n": "Courier Drone", "rig": ["drone", "eef1f8", "39415c", "ffffff", "ff9a3d"], "hp": 22, "sp": 4.8, "r": 0.75, "h": 0.0, "ai": "fly", "alt": 5.0, "rng": [6, 20], "b": [6, 0, 3], "w": 0.55, "delay": 0.25, "rech": 2.7, "wind": 0.6, "gold": 8, "decks": [["x2", "nail", "nail"], ["grav", "nade"], ["nail", "nail", "nail", "nail"], ["molotov"]]},
	# forest
	"wolf": {"n": "Wi-Fi Wolf", "rig": ["wolf", "4c5a58", "26302f", "ffffff", "4dffb8"], "hp": 48, "sp": 10.0, "r": 0.7, "h": 0.65, "ai": "leap", "rng": [0, 7], "b": [1, 2], "w": 1.0, "delay": 0.4, "rech": 1.2, "wind": 0.3, "gold": 8, "decks": [["claw"], ["m_zap", "claw"]]},
	"wasp": {"n": "Murder Hornet", "rig": ["wasp", "ffb52e", "2a2118", "ffffff", "ff3b30"], "hp": 22, "sp": 5.5, "r": 0.7, "h": 0.0, "ai": "fly", "alt": 4.0, "rng": [7, 18], "b": [1], "w": 0.55, "delay": 0.5, "rech": 3.6, "wind": 0.75, "gold": 8, "decks": [["bees"], ["m_tox", "spark", "spark"], ["s3", "nail", "nail", "nail"]]},
	"treant": {"n": "Disgruntled Stump", "rig": ["treant", "6b4a33", "4f9d45", "ffffff", "ffd23f"], "hp": 190, "sp": 2.6, "r": 1.0, "h": 1.2, "ai": "tank", "rng": [5, 24], "b": [1], "w": 0.5, "delay": 0.6, "rech": 2.4, "wind": 0.7, "gold": 18, "decks": [["sign"], ["s3", "spit", "spit", "spit"], ["bowl"]]},
	# snow
	"yeti": {"n": "Unpaid Intern Yeti", "rig": ["yeti", "f2f7ff", "8fb0d8", "ffffff", "3d7bff"], "hp": 210, "sp": 4.0, "r": 1.0, "h": 1.15, "ai": "tank", "rng": [0, 20], "b": [2], "w": 0.6, "delay": 0.5, "rech": 2.0, "wind": 0.55, "gold": 20, "decks": [["m_ice", "bowl"], ["s3", "frost", "frost", "frost"], ["cryo"]]},
	"wisp": {"n": "Cold Call", "rig": ["wisp", "bff2ff", "ffffff", "ffffff", "5cd6ff"], "hp": 28, "sp": 4.6, "r": 0.8, "h": 0.0, "ai": "fly", "alt": 3.4, "rng": [8, 24], "b": [2], "w": 0.6, "delay": 0.22, "rech": 2.8, "wind": 0.7, "gold": 10, "decks": [["frost", "frost", "frost"], ["home", "frost"], ["trident", "frost", "frost", "frost"]]},
	"skier": {"n": "Off-Piste Bandit", "rig": ["skier", "3a7bd5", "26304a", "e8c0a0", "ffd23f"], "hp": 58, "sp": 7.5, "r": 0.55, "h": 0.95, "ai": "strafe", "rng": [10, 24], "b": [2], "w": 0.8, "delay": 0.35, "rech": 1.7, "wind": 0.4, "gold": 10, "decks": [["hubcap"], ["frost", "spark"], ["m_ice", "nail", "nail"]]},
	# desert
	"raider": {"n": "Toll Collector", "rig": ["raider", "a8703f", "4c3a2c", "d8a078", "ff5a3c"], "hp": 72, "sp": 5.6, "r": 0.55, "h": 0.95, "ai": "strafe", "rng": [8, 20], "b": [3], "w": 1.0, "delay": 0.4, "rech": 1.7, "wind": 0.45, "gold": 13, "decks": [["buck"], ["molotov"], ["m_fire", "nail", "nail", "nail"], ["fire"]]},
	"scorp": {"n": "Parking Scorpion", "rig": ["scorp", "7a3b2e", "d98a4a", "ffffff", "b8ff4a"], "hp": 130, "sp": 5.5, "r": 1.1, "h": 0.75, "ai": "tank", "rng": [0, 18], "b": [3], "w": 0.7, "delay": 0.5, "rech": 1.9, "wind": 0.5, "gold": 16, "decks": [["acid"], ["m_tox", "sign"], ["s3", "spit", "spit", "spit"]]},
	# toxic
	"slime": {"n": "Workplace Hazard", "rig": ["slime", "8fdc3a", "ffffff", "ffffff", "fff14a"], "hp": 90, "sp": 4.6, "r": 0.95, "h": 0.7, "ai": "leap", "rng": [0, 9], "b": [4], "w": 1.0, "delay": 0.6, "rech": 1.7, "wind": 0.45, "gold": 12, "decks": [["acid"], ["split", "spit"], ["t_tox", "ball"]], "split": true},
	"hazmat": {"n": "Hazmat Enthusiast", "rig": ["hazmat", "e8c93a", "b89a20", "e8c93a", "8dff4a"], "hp": 95, "sp": 4.4, "r": 0.6, "h": 1.0, "ai": "strafe", "rng": [6, 16], "b": [4], "w": 0.8, "delay": 0.14, "rech": 2.0, "wind": 0.5, "gold": 14, "decks": [["fire", "fire"], ["acid", "acid"], ["m_tox", "x3", "nail", "nail", "nail"]]},
	"spore": {"n": "Fun Guy", "rig": ["spore", "e8e2c8", "8a3fa0", "ffffff", "c8ff4a"], "hp": 80, "sp": 0.0, "r": 0.9, "h": 1.0, "ai": "turret", "rng": [0, 30], "b": [4, 1], "w": 0.5, "delay": 0.8, "rech": 2.4, "wind": 0.6, "gold": 11, "decks": [["penta", "spit", "spit", "spit", "spit", "spit"], ["float", "bees"], ["home", "pulse"]]},
	# islands
	"crab": {"n": "Entitled Crab", "rig": ["crab", "ff6a4a", "ffb08a", "ffffff", "ffffff"], "hp": 120, "sp": 6.0, "r": 1.1, "h": 0.8, "ai": "tank", "rng": [0, 16], "b": [5], "w": 0.9, "delay": 0.4, "rech": 1.7, "wind": 0.45, "gold": 14, "decks": [["water", "claw"], ["bowl"], ["saw"]]},
	"gull": {"n": "Tactical Seagull", "rig": ["gull", "f7f9ff", "3a4152", "ffffff", "ff3b30"], "hp": 20, "sp": 6.2, "r": 0.75, "h": 0.0, "ai": "fly", "alt": 5.5, "rng": [3, 18], "b": [5], "w": 0.55, "delay": 0.3, "rech": 2.8, "wind": 0.6, "gold": 8, "decks": [["grav", "nade"], ["water", "nail"], ["s2", "spark", "spark"]]},
	"tourist": {"n": "Tourist, Season Pass", "rig": ["tourist", "3fb8a8", "e8dcc0", "e8a890", "ff5ce1"], "hp": 66, "sp": 5.0, "r": 0.55, "h": 0.95, "ai": "strafe", "rng": [8, 20], "b": [5], "w": 0.9, "delay": 0.4, "rech": 1.7, "wind": 0.45, "gold": 12, "decks": [["hubcap"], ["fworks"], ["ball", "ball", "ball"], ["slash", "water"]]},
}
const ELITE := [
	{"n": "Blazing", "mod": "m_fire", "c": Color("ff6a1f")}, {"n": "Glacial", "mod": "m_ice", "c": Color("6fdcff")},
	{"n": "Overclocked", "mod": "m_zap", "c": Color("a98bff")}, {"n": "Expired", "mod": "m_tox", "c": Color("8dff3a")},
]
## The museum's plaques.
const NOTES := {
	"dummy": "Hit nine thousand times and never once complained. HR calls it a model employee.",
	"thug": "Got powers on a Tuesday. By Wednesday, opinions.",
	"rat": "Opens bins, windows and negotiations, all with its teeth.",
	"roomba": "Maps your flat, learns your habits, then detonates.",
	"suit": "Throws business cards hard enough to close a deal.",
	"riot": "Trained on ten thousand hours of crowds. It still thinks you are one.",
	"drone": "Your parcel has been delivered. At speed.",
	"wolf": "Full signal, no password. Comes running when you connect.",
	"wasp": "The other hornets have asked it to calm down.",
	"treant": "Somebody cut down the tree. The stump has been thinking about it ever since.",
	"yeti": "Works for exposure. On this mountain, that means frostbite.",
	"wisp": "It has been trying to reach you about your extended warranty.",
	"skier": "Left the marked slope in 2009. Never found the way back, or the need.",
	"raider": "The road is free. Standing on it costs extra.",
	"scorp": "Takes up two spaces and stings anyone who mentions it.",
	"slime": "There was a warning sign. It ate the sign. Splits in two when it dies.",
	"hazmat": "Put the suit on for work. Kept it on for fun.",
	"spore": "Great at parties. Cannot leave them.",
	"crab": "Would like to speak to whoever owns this beach.",
	"gull": "It has seen your chips. It has air superiority.",
	"tourist": "Paid for the whole island and intends to use it.",
}
const HABIT := {
	"none": "Does not fight back.", "strafe": "Keeps its distance and circles you.", "leap": "Closes in, then leaps.", "fly": "Attacks from the air.",
	"tank": "Walks straight at you and barely feels knockback.", "bomb": "Runs up to you and explodes.", "turret": "Rooted to the spot. Shoots whoever it can see.",
}
const SPICE := ["dmg", "fast", "x2", "s2", "fork", "bounce", "home", "big", "spiral", "sine", "crit", "pierce", "s3", "boomr", "accel", "split", "chain", "m_boom", "trident"]

static func pick(rng: RandomNumberGenerator, biome: int) -> String:
	var tot := 0.0
	var c := []
	for k in E:
		if biome in E[k].b: c.append(k); tot += E[k].w
	var v := rng.randf() * tot
	for k in c:
		v -= E[k].w
		if v <= 0: return k
	return c[-1] if not c.is_empty() else "thug"

static func build_deck(rng: RandomNumberGenerator, type: String, level: float, elite: int) -> Array:
	var d: Array = E[type].decks[rng.randi() % E[type].decks.size()].duplicate()
	if type == "dummy": return d
	var extra := int(level * 0.5 + rng.randf() * 1.2) + (1 if elite >= 0 else 0)
	for i in mini(extra, 4): d.push_front(SPICE[rng.randi() % SPICE.size()])
	if elite >= 0: d.push_front(ELITE[elite].mod)
	return d
