class_name EnemyDB
## Bestiary. Decks are real module lists run through the same Power engine players use,
## and what a monster carries is what it drops.
##  ai: strafe | leap | fly | tank | turret | bomb, plus any of the keys in TRAIT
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
	"drone": {"n": "Courier Drone", "rig": ["drone", "eef1f8", "39415c", "ffffff", "ff9a3d"], "hp": 22, "sp": 4.8, "r": 0.75, "h": 0.0, "ai": "fly", "alt": 5.0, "rng": [6, 20], "b": [6, 0, 3, 11], "w": 0.55, "delay": 0.25, "rech": 2.7, "wind": 0.6, "gold": 8, "decks": [["x2", "nail", "nail"], ["grav", "nade"], ["nail", "nail", "nail", "nail"], ["molotov"]]},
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
	"spore": {"n": "Fun Guy", "rig": ["spore", "e8e2c8", "8a3fa0", "ffffff", "c8ff4a"], "hp": 80, "sp": 0.0, "r": 0.9, "h": 1.0, "ai": "turret", "rng": [0, 30], "b": [4, 1, 12], "w": 0.5, "delay": 0.8, "rech": 2.4, "wind": 0.6, "gold": 11, "decks": [["penta", "spit", "spit", "spit", "spit", "spit"], ["float", "bees"], ["home", "pulse"]]},
	# islands
	"crab": {"n": "Entitled Crab", "rig": ["crab", "ff6a4a", "ffb08a", "ffffff", "ffffff"], "hp": 120, "sp": 6.0, "r": 1.1, "h": 0.8, "ai": "tank", "rng": [0, 16], "b": [5, 13], "w": 0.9, "delay": 0.4, "rech": 1.7, "wind": 0.45, "gold": 14, "decks": [["water", "claw"], ["bowl"], ["saw"]]},
	"gull": {"n": "Tactical Seagull", "rig": ["gull", "f7f9ff", "3a4152", "ffffff", "ff3b30"], "hp": 20, "sp": 6.2, "r": 0.75, "h": 0.0, "ai": "fly", "alt": 5.5, "rng": [3, 18], "b": [5, 11], "w": 0.55, "delay": 0.3, "rech": 2.8, "wind": 0.6, "gold": 8, "decks": [["grav", "nade"], ["water", "nail"], ["s2", "spark", "spark"]]},
	"tourist": {"n": "Tourist, Season Pass", "rig": ["tourist", "3fb8a8", "e8dcc0", "e8a890", "ff5ce1"], "hp": 66, "sp": 5.0, "r": 0.55, "h": 0.95, "ai": "strafe", "rng": [8, 20], "b": [5], "w": 0.9, "delay": 0.4, "rech": 1.7, "wind": 0.45, "gold": 12, "decks": [["hubcap"], ["fworks"], ["ball", "ball", "ball"], ["slash", "water"]]},
	# more suburbs, woods, beaches, roads, sewers and slopes
	"goose": {"n": "Neighbourhood Watch", "rig": ["goose", "f7f9ff", "ffffff", "ffffff", "ff3b30"], "hp": 36, "sp": 8.0, "r": 0.55, "h": 0.7, "ai": "leap", "rng": [0, 6], "b": [0, 5], "w": 0.8, "delay": 0.5, "rech": 1.3, "wind": 0.35, "gold": 6, "decks": [["claw"], ["kb", "claw"]], "dash": 5.0},
	"gnome": {"n": "Unlicensed Gnome", "rig": ["gnome", "3a6bd5", "d8342e", "e8c0a0", "ffd23f"], "hp": 26, "sp": 4.4, "r": 0.45, "h": 0.75, "ai": "strafe", "rng": [10, 22], "b": [0, 1], "w": 0.6, "delay": 0.5, "rech": 2.0, "wind": 0.5, "gold": 6, "decks": [["nade"], ["hubcap"], ["mine"]]},
	"bear": {"n": "Bear Market", "rig": ["bear", "6b4a33", "3a2a20", "ffffff", "ff5a3c"], "hp": 240, "sp": 5.0, "r": 1.1, "h": 0.9, "ai": "tank", "rng": [0, 9], "b": [1, 2], "w": 0.4, "delay": 0.5, "rech": 1.8, "wind": 0.5, "gold": 24, "decks": [["claw"], ["slash", "slash"], ["big", "claw"]], "dash": 6.0, "k": 1.75},
	"owl": {"n": "Night Owl", "rig": ["owl", "7a5a40", "d8c0a0", "ffffff", "ffc93d"], "hp": 30, "sp": 5.2, "r": 0.7, "h": 0.0, "ai": "fly", "rng": [8, 22], "b": [1, 7], "w": 0.5, "delay": 0.4, "rech": 3.0, "wind": 0.7, "gold": 9, "decks": [["home", "card"], ["s2", "card", "card"], ["x2", "nail", "nail"]], "alt": 5.5},
	"jelly": {"n": "Jellyfish Trainee", "rig": ["jelly", "ff9ed8", "b06bff", "ffffff", "8ff4ff"], "hp": 48, "sp": 2.8, "r": 0.85, "h": 0.0, "ai": "fly", "rng": [0, 14], "b": [5, 13], "w": 0.6, "delay": 0.6, "rech": 2.8, "wind": 0.7, "gold": 11, "decks": [["m_zap", "s3", "spark", "spark", "spark"], ["float", "pulse"], ["short"]], "alt": 1.8, "burst": [3.4, 14, 4]},
	"pirate": {"n": "Software Pirate", "rig": ["pirate", "2b3a6a", "5a3f2e", "d8a078", "ffd23f"], "hp": 74, "sp": 5.4, "r": 0.55, "h": 0.95, "ai": "strafe", "rng": [8, 20], "b": [5], "w": 0.7, "delay": 0.4, "rech": 1.8, "wind": 0.45, "gold": 13, "decks": [["buck"], ["hubcap", "hubcap"], ["bowl"], ["molotov"]]},
	"vulture": {"n": "Vulture Capitalist", "rig": ["vulture", "3a3230", "e8a090", "ffffff", "ffd23f"], "hp": 40, "sp": 5.6, "r": 0.85, "h": 0.0, "ai": "fly", "rng": [6, 22], "b": [3], "w": 0.55, "delay": 0.35, "rech": 3.0, "wind": 0.7, "gold": 16, "decks": [["grav", "nade"], ["card", "card", "card"], ["gold", "nail", "nail"]], "alt": 6.5},
	"tumble": {"n": "Tumblebleed", "rig": ["tumble", "c49a5a", "8a6a3a", "ffffff", "ff5a3c"], "hp": 46, "sp": 8.5, "r": 0.65, "h": 0.6, "ai": "leap", "rng": [0, 12], "b": [3], "w": 0.7, "delay": 0.5, "rech": 1.6, "wind": 0.35, "gold": 10, "decks": [["claw"], ["s2", "nail", "nail"]], "dash": 3.4, "pack": [2, 4]},
	"cactus": {"n": "Prickly Customer", "rig": ["cactus", "4a9150", "ff6fa8", "ffffff", "ffd23f"], "hp": 120, "sp": 0.0, "r": 0.8, "h": 1.0, "ai": "turret", "rng": [0, 28], "b": [3], "w": 0.45, "delay": 0.7, "rech": 2.2, "wind": 0.6, "gold": 14, "decks": [["penta", "nail", "nail", "nail", "nail", "nail"], ["s3", "nail", "nail", "nail"], ["bounce", "ball"]], "burst": [3.6, 16, 0]},
	"roach": {"n": "Cockroach 2.0", "rig": ["roach", "6a4a2a", "3a2a1a", "ffffff", "c8ff4a"], "hp": 26, "sp": 9.0, "r": 0.6, "h": 0.5, "ai": "leap", "rng": [0, 6], "b": [4, 6], "w": 0.7, "delay": 0.5, "rech": 1.1, "wind": 0.28, "gold": 5, "decks": [["claw"], ["m_tox", "claw"]], "pack": [3, 5]},
	"barrel": {"n": "Drum Machine", "rig": ["roomba", "e8c93a", "ffffff", "ffffff", "8dff4a"], "hp": 70, "sp": 8.0, "r": 0.7, "h": 0.45, "ai": "bomb", "rng": [0, 3.0], "b": [4], "w": 0.5, "delay": 1.0, "rech": 1.0, "wind": 0.6, "gold": 10, "decks": [["venom"], ["m_tox", "boom"]], "k": 1.35},
	"snowman": {"n": "Snow Performer", "rig": ["snowman", "f4f8ff", "d8342e", "ffffff", "5cd6ff"], "hp": 130, "sp": 0.0, "r": 0.85, "h": 1.2, "ai": "turret", "rng": [0, 32], "b": [2], "w": 0.5, "delay": 0.6, "rech": 2.2, "wind": 0.6, "gold": 16, "decks": [["x3", "frost", "frost", "frost"], ["m_ice", "bowl"], ["trident", "icicle", "icicle", "icicle"]]},
	"penguin": {"n": "Formal Penguin", "rig": ["penguin", "26304a", "f7f9ff", "ffffff", "5cd6ff"], "hp": 50, "sp": 5.0, "r": 0.55, "h": 0.75, "ai": "leap", "rng": [0, 9], "b": [2], "w": 0.8, "delay": 0.4, "rech": 1.4, "wind": 0.35, "gold": 9, "decks": [["m_ice", "claw"], ["card", "card"]], "dash": 3.6, "pack": [2, 4]},
	"cam": {"n": "Quality Assurance", "rig": ["cam", "dfe6f2", "39415c", "ffffff", "ff2d2d"], "hp": 44, "sp": 4.4, "r": 0.75, "h": 0.0, "ai": "fly", "rng": [14, 38], "b": [6], "w": 0.55, "delay": 0.5, "rech": 3.2, "wind": 1.05, "gold": 14, "decks": [["laser"], ["fast", "sign"], ["x2", "laser", "laser"]], "alt": 7.5},
	"mimic": {"n": "Vending Mimic", "rig": ["mimic", "e23b57", "ffffff", "ffffff", "ffd23f"], "hp": 170, "sp": 7.0, "r": 0.85, "h": 1.2, "ai": "tank", "rng": [0, 15], "b": [6, 0], "w": 0.35, "delay": 0.4, "rech": 1.7, "wind": 0.4, "gold": 40, "decks": [["ball", "ball", "ball"], ["x2", "nade", "nade"], ["buck"]], "ambush": 11.0},
	# graveyard
	"zombie": {"n": "Monday Person", "rig": ["zombie", "5a6478", "3a3f4e", "8fb07a", "d8ff5a"], "hp": 66, "sp": 4.2, "r": 0.55, "h": 0.95, "ai": "leap", "rng": [0, 5], "b": [7], "w": 1.0, "delay": 0.5, "rech": 1.3, "wind": 0.4, "gold": 8, "decks": [["claw"], ["m_tox", "claw"]], "pack": [3, 5]},
	"skel": {"n": "Skeleton Crew", "rig": ["skel", "f2ecd8", "cfc6ac", "f2ecd8", "8f7bff"], "hp": 54, "sp": 5.8, "r": 0.55, "h": 0.95, "ai": "strafe", "rng": [8, 22], "b": [7], "w": 0.9, "delay": 0.35, "rech": 1.7, "wind": 0.45, "gold": 11, "decks": [["boomr", "hubcap"], ["saw"], ["nail", "nail", "nail"]]},
	"ghost": {"n": "Ghosted Applicant", "rig": ["ghost", "e8e2ff", "ffffff", "ffffff", "8f7bff"], "hp": 46, "sp": 4.8, "r": 0.8, "h": 0.0, "ai": "fly", "rng": [5, 18], "b": [7], "w": 0.7, "delay": 0.4, "rech": 2.7, "wind": 0.65, "gold": 12, "decks": [["home", "pulse"], ["frost", "frost"], ["float", "pulse"]], "alt": 1.4, "blink": 4.2},
	"jacko": {"n": "Jack of All Trades", "rig": ["jacko", "f07f26", "ffffff", "ffffff", "ffd75a"], "hp": 48, "sp": 8.0, "r": 0.75, "h": 0.65, "ai": "bomb", "rng": [0, 3.2], "b": [7], "w": 0.6, "delay": 1.0, "rech": 1.0, "wind": 0.6, "gold": 10, "decks": [["brim"], ["m_fire", "boom"], ["popcorn"]]},
	"bat": {"n": "Night Shift", "rig": ["bat", "4a3a5e", "6a4a7a", "ffffff", "ff4d5a"], "hp": 22, "sp": 6.6, "r": 0.6, "h": 0.0, "ai": "fly", "rng": [3, 15], "b": [7, 6, 12], "w": 0.6, "delay": 0.4, "rech": 2.6, "wind": 0.5, "gold": 6, "decks": [["spark", "spark"], ["m_tox", "nail"]], "alt": 3.2, "dash": 4.4, "pack": [2, 4]},
	# meadows
	"monk": {"n": "Passive-Aggressive Monk", "rig": ["monk", "e8862f", "b8602a", "e8c0a0", "ffd98a"], "hp": 82, "sp": 5.4, "r": 0.55, "h": 0.95, "ai": "strafe", "rng": [8, 20], "b": [8], "w": 1.0, "delay": 0.4, "rech": 1.7, "wind": 0.5, "gold": 14, "decks": [["x2", "pulse", "pulse"], ["spiral", "x2", "pulse", "pulse"], ["slash", "slash"]]},
	"koi": {"n": "Koi Bot", "rig": ["koi", "f7f4ee", "ff6a2f", "ffffff", "5cf2ff"], "hp": 54, "sp": 5.4, "r": 0.8, "h": 0.0, "ai": "fly", "rng": [5, 17], "b": [8], "w": 0.7, "delay": 0.16, "rech": 2.6, "wind": 0.6, "gold": 13, "decks": [["water", "water", "water"], ["m_wet", "zap"], ["sine", "x2", "pulse", "pulse"]], "alt": 2.8},
	"lantern": {"n": "Emotional Support Lantern", "rig": ["lantern", "e8463a", "ffffff", "ffffff", "ffc95a"], "hp": 50, "sp": 4.4, "r": 0.75, "h": 0.0, "ai": "fly", "rng": [6, 20], "b": [8], "w": 0.5, "delay": 0.6, "rech": 3.2, "wind": 0.7, "gold": 15, "decks": [["fire"], ["home", "spark", "spark"]], "alt": 4.2, "ward": 14.0},
	"statue": {"n": "Stone Cold Statue", "rig": ["statue", "a8a49a", "7a766c", "ffffff", "ff5ce1"], "hp": 200, "sp": 10.0, "r": 1.0, "h": 1.2, "ai": "tank", "rng": [0, 7], "b": [8], "w": 0.5, "delay": 0.5, "rech": 1.6, "wind": 0.4, "gold": 22, "decks": [["slash"], ["heavy", "claw"], ["bowl"]], "shy": true},
	"cat": {"n": "Unlucky Cat", "rig": ["cat", "fff6e8", "e8463a", "ffffff", "ff4d5a"], "hp": 140, "sp": 0.0, "r": 0.85, "h": 1.0, "ai": "turret", "rng": [0, 30], "b": [8], "w": 0.4, "delay": 0.3, "rech": 2.2, "wind": 0.55, "gold": 48, "decks": [["hubcap", "hubcap", "hubcap"], ["penta", "card", "card", "card", "card", "card"], ["back", "ball", "ball"]]},
	# the crunch
	"imp": {"n": "Crunch Imp", "rig": ["imp", "d8402e", "8a2a24", "e8543a", "ffd23f"], "hp": 62, "sp": 8.4, "r": 0.55, "h": 0.9, "ai": "leap", "rng": [0, 14], "b": [9], "w": 1.0, "delay": 0.4, "rech": 1.5, "wind": 0.35, "gold": 12, "decks": [["fire"], ["m_fire", "claw"], ["molotov"]], "pack": [2, 4]},
	"hottake": {"n": "Scalding Take", "rig": ["slime", "ff6a1f", "ffffff", "ffffff", "fff14a"], "hp": 120, "sp": 5.0, "r": 0.95, "h": 0.7, "ai": "leap", "rng": [0, 10], "b": [9], "w": 0.8, "delay": 0.6, "rech": 1.7, "wind": 0.45, "gold": 15, "decks": [["m_fire", "ball"], ["molotov"], ["t_fire", "spit"]], "split": true},
	"rock": {"n": "Rock Bottom", "rig": ["rock", "4a3f42", "ffffff", "ffffff", "ff7a2f"], "hp": 280, "sp": 3.0, "r": 1.15, "h": 1.2, "ai": "tank", "rng": [4, 26], "b": [9], "w": 0.5, "delay": 0.7, "rech": 2.6, "wind": 0.75, "gold": 28, "decks": [["meteor"], ["m_fire", "bowl"], ["fork", "nade", "nade"]], "guard": 0.25},
	"clock": {"n": "Ticking Deadline", "rig": ["clock", "c9ced8", "d9a83a", "ffffff", "ff3b30"], "hp": 54, "sp": 9.5, "r": 0.65, "h": 0.75, "ai": "bomb", "rng": [0, 3.2], "b": [9, 6], "w": 0.6, "delay": 1.0, "rech": 1.0, "wind": 0.5, "gold": 12, "decks": [["brim"], ["m_boom", "boom"], ["m_fire", "boom"]]},
	"salam": {"n": "Burnout Salamander", "rig": ["salam", "3a2f30", "ff7a2f", "ffffff", "ffb84a"], "hp": 110, "sp": 7.0, "r": 0.8, "h": 0.7, "ai": "strafe", "rng": [6, 17], "b": [9], "w": 0.7, "delay": 0.16, "rech": 2.0, "wind": 0.5, "gold": 17, "decks": [["fire", "fire"], ["m_fire", "trident", "spit", "spit", "spit"], ["t_fire", "ball"]], "burst": [3.6, 18, 1], "k": 1.2},
	# page not found
	"glitch": {"n": "Unhandled Exception", "rig": ["glitch", "20254a", "161a38", "3dd8f5", "ffffff"], "hp": 80, "sp": 5.6, "r": 0.55, "h": 0.95, "ai": "strafe", "rng": [8, 22], "b": [10], "w": 1.0, "delay": 0.35, "rech": 1.7, "wind": 0.45, "gold": 17, "decks": [["chaos", "s3", "pulse", "pulse", "pulse"], ["zap"], ["x4", "spark", "spark", "spark", "spark"]], "blink": 3.2},
	"cursor": {"n": "Rogue Cursor", "rig": ["cursor", "ffffff", "22242c", "ffffff", "3dd8f5"], "hp": 50, "sp": 6.4, "r": 0.75, "h": 0.0, "ai": "fly", "rng": [5, 20], "b": [10, 6], "w": 0.7, "delay": 0.3, "rech": 2.7, "wind": 0.55, "gold": 14, "decks": [["laser"], ["aim", "nail", "nail"], ["x2", "card", "card"]], "alt": 3.2, "dash": 3.4},
	"captcha": {"n": "Prove You Are Human", "rig": ["captcha", "eef1f8", "8fa0c8", "ffffff", "3dd8f5"], "hp": 200, "sp": 0.0, "r": 1.1, "h": 1.4, "ai": "turret", "rng": [0, 32], "b": [10], "w": 0.45, "delay": 0.6, "rech": 2.4, "wind": 0.7, "gold": 24, "decks": [["x3", "card", "card", "card"], ["popcorn"], ["penta", "pulse", "pulse", "pulse", "pulse", "pulse"]], "guard": 0.25},
	"bug": {"n": "Known Issue", "rig": ["bug", "ff3d9a", "3dd8f5", "ffffff", "d8ff5a"], "hp": 30, "sp": 9.0, "r": 0.65, "h": 0.55, "ai": "leap", "rng": [0, 7], "b": [10], "w": 0.8, "delay": 0.5, "rech": 1.2, "wind": 0.3, "gold": 6, "decks": [["claw"], ["mine"], ["m_zap", "claw"]], "pack": [4, 6], "burst": [2.6, 10, 8]},
	"cube": {"n": "Loading, Please Wait", "rig": ["cube", "1c2148", "2a2f6c", "ffffff", "3dd8f5"], "hp": 260, "sp": 5.0, "r": 1.1, "h": 0.95, "ai": "tank", "rng": [0, 13], "b": [10], "w": 0.5, "delay": 0.6, "rech": 2.2, "wind": 0.6, "gold": 26, "decks": [["short"], ["back", "pulse", "pulse"], ["m_boom", "boom"]], "dash": 5.0},
	# the cloud
	"plane": {"n": "Paper Plane", "rig": ["plane", "fbfcff", "8fa0c8", "ffffff", "5cc8ff"], "hp": 44, "sp": 8.0, "r": 0.7, "h": 0.0, "ai": "fly", "rng": [4, 20], "b": [11], "w": 1.0, "delay": 0.3, "rech": 2.4, "wind": 0.5, "gold": 9, "decks": [["card", "card"], ["fast", "nail", "nail"], ["home", "card"]], "alt": 3.0, "dash": 3.6, "pack": [3, 5]},
	"angel": {"n": "Angel Investor", "rig": ["angel", "f0f2fa", "ffffff", "e8c0a0", "ffd86a"], "hp": 96, "sp": 4.6, "r": 0.85, "h": 0.0, "ai": "fly", "rng": [8, 24], "b": [11], "w": 0.5, "delay": 0.4, "rech": 2.8, "wind": 0.7, "gold": 34, "decks": [["gold", "x2", "pulse", "pulse"], ["home", "pulse"], ["trident", "card", "card", "card"]], "alt": 4.6, "ward": 16.0},
	"cumulus": {"n": "Grumpy Cumulus", "rig": ["cumulus", "eef2fb", "a8b4cc", "ffffff", "b7a0ff"], "hp": 130, "sp": 3.6, "r": 1.0, "h": 0.0, "ai": "fly", "rng": [4, 18], "b": [11], "w": 0.8, "delay": 0.4, "rech": 2.4, "wind": 0.6, "gold": 17, "decks": [["m_wet", "zap"], ["short"], ["m_zap", "penta", "spark", "spark", "spark", "spark", "spark"]], "alt": 4.2, "burst": [4.0, 20, 4]},
	"balloon": {"n": "Trial Balloon", "rig": ["balloon", "ff6f61", "ffe9c0", "ffffff", "ffb84a"], "hp": 74, "sp": 3.4, "r": 1.15, "h": 0.0, "ai": "fly", "rng": [6, 26], "b": [11], "w": 0.6, "delay": 0.5, "rech": 2.6, "wind": 0.6, "gold": 16, "decks": [["grav", "nade", "nade"], ["molotov"], ["grav", "fork", "nade", "nade"]], "alt": 7.0, "burst": [5.0, 26, 1]},
	# the backlog
	"mole": {"n": "Mole, Internal", "rig": ["mole", "5a4a52", "ffb0a0", "ffffff", "ffe27a"], "hp": 110, "sp": 7.5, "r": 0.75, "h": 0.65, "ai": "leap", "rng": [0, 10], "b": [12], "w": 1.0, "delay": 0.4, "rech": 1.5, "wind": 0.35, "gold": 16, "decks": [["claw"], ["s3", "nail", "nail", "nail"], ["mine"]], "blink": 3.6},
	"canary": {"n": "Canary Release", "rig": ["canary", "ffd93d", "e8463a", "ffffff", "fff6c8"], "hp": 34, "sp": 7.0, "r": 0.55, "h": 0.0, "ai": "fly", "rng": [3, 16], "b": [12], "w": 0.9, "delay": 0.35, "rech": 2.4, "wind": 0.5, "gold": 7, "decks": [["spark", "spark"], ["m_boom", "spark"], ["m_fire", "nail"]], "alt": 2.6, "pack": [3, 5], "dash": 4.6},
	"geode": {"n": "Rock Star", "rig": ["geode", "5f5666", "c77dff", "ffffff", "ff7af0"], "hp": 330, "sp": 3.6, "r": 1.1, "h": 1.2, "ai": "tank", "rng": [2, 24], "b": [12], "w": 0.6, "delay": 0.6, "rech": 2.2, "wind": 0.65, "gold": 32, "decks": [["x3", "icicle", "icicle", "icicle"], ["split", "bowl"], ["back", "pulse", "pulse"]], "guard": 0.25},
	"gaslight": {"n": "Gaslighter", "rig": ["gaslight", "2f3140", "c9a24a", "ffffff", "ffc45a"], "hp": 90, "sp": 4.8, "r": 0.8, "h": 0.0, "ai": "fly", "rng": [5, 20], "b": [12], "w": 0.7, "delay": 0.4, "rech": 2.5, "wind": 0.65, "gold": 18, "decks": [["fire", "fire"], ["home", "m_fire", "pulse"], ["brim"]], "alt": 2.4, "blink": 3.4},
	# the deep end
	"shark": {"n": "Loan Shark", "rig": ["shark", "5f7f9a", "e8eef4", "ffffff", "ff3b4e"], "hp": 190, "sp": 7.4, "r": 1.0, "h": 0.0, "ai": "fly", "rng": [0, 18], "b": [13], "w": 0.8, "delay": 0.5, "rech": 2.0, "wind": 0.45, "gold": 36, "decks": [["claw"], ["gold", "card", "card", "card"], ["buck"]], "alt": 0.6, "dash": 3.2},
	"phish": {"n": "Phishing Attempt", "rig": ["phish", "4ad0c8", "ff8a4a", "ffffff", "fff6a0"], "hp": 40, "sp": 7.6, "r": 0.6, "h": 0.0, "ai": "fly", "rng": [3, 15], "b": [13], "w": 1.0, "delay": 0.35, "rech": 2.2, "wind": 0.45, "gold": 8, "decks": [["card"], ["s2", "nail", "nail"], ["m_tox", "nail"]], "alt": 0.8, "pack": [4, 6], "dash": 4.4},
	"squid": {"n": "Ink Cartridge", "rig": ["squid", "8a4ac8", "3a2a6a", "ffffff", "5cf2ff"], "hp": 120, "sp": 5.2, "r": 0.85, "h": 0.0, "ai": "fly", "rng": [6, 20], "b": [13], "w": 0.8, "delay": 0.4, "rech": 2.4, "wind": 0.6, "gold": 19, "decks": [["m_tox", "x3", "spit", "spit", "spit"], ["float", "pulse", "pulse"], ["venom"]], "alt": 1.6, "burst": [4.6, 22, 8]},
	"urchin": {"n": "Sharp Elbows", "rig": ["urchin", "3a2a4a", "b06bff", "ffffff", "ff5ce1"], "hp": 180, "sp": 0.0, "r": 0.95, "h": 0.8, "ai": "turret", "rng": [0, 34], "b": [13], "w": 0.6, "delay": 0.6, "rech": 2.0, "wind": 0.6, "gold": 20, "decks": [["penta", "nail", "nail", "nail", "nail", "nail"], ["x3", "icicle", "icicle", "icicle"], ["back", "s2", "nail", "nail"]], "burst": [4.0, 24, 0]},
	"fake": {"n": "Somebody You Know", "rig": ["fake", "ffffff", "ffffff", "ffffff", "ff3df2"], "hp": 150, "sp": 6.4, "r": 0.6, "h": 0.95, "ai": "fly", "rng": [5, 20], "b": [13], "w": 0.0, "delay": 0.3, "rech": 1.6, "wind": 0.35, "gold": 15, "decks": [["x2", "spark", "spark"], ["home", "pulse"], ["trident", "spark", "spark", "spark"]], "alt": 0.4},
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
	"goose": "Has your number plate, your schedule and no fear.",
	"gnome": "The garden is not yours. It never was.",
	"bear": "Everything it touches goes down.",
	"owl": "Sends emails at 3 a.m. and expects replies.",
	"jelly": "No brain, no spine, promoted twice.",
	"pirate": "You wouldn't download a car. It did.",
	"vulture": "Circles anything that is losing money, or health.",
	"tumble": "It has been rolling since the last petrol station and it is furious.",
	"cactus": "Wants a hug. Has wanted a hug for eighty years.",
	"roach": "Survived the update. All of them.",
	"barrel": "The label says do not shake. It is shaking.",
	"snowman": "Works one season a year and makes it count.",
	"penguin": "Overdressed for the slope and faster than you on it.",
	"cam": "Has watched you make the same mistake forty times.",
	"mimic": "Exact change only. It keeps your hand.",
	"zombie": "Has not had coffee yet. Travels in groups for the same reason.",
	"skel": "Cut to the bone in the last three restructurings.",
	"ghost": "Never heard back. Will not be giving feedback either.",
	"jacko": "Master of one: exploding.",
	"bat": "Sees with its ears and judges with everything else.",
	"monk": "Is not angry. Just wants you to know that he noticed.",
	"koi": "Swims upstream, in the air, out of principle.",
	"lantern": "You are doing great. Not you. The others.",
	"statue": "Moves only when nobody is looking. Look at it.",
	"cat": "Every wave costs somebody a fortune. Pays out well when broken.",
	"imp": "Ships on Fridays.",
	"hottake": "Nobody asked. It spreads anyway. Splits in two when it dies.",
	"rock": "Already hit it, and built a home there. Its front is solid.",
	"clock": "It is closer than it was a second ago.",
	"salam": "Runs on fumes, and leaks them.",
	"glitch": "Was here a moment ago. Will be there in a moment.",
	"cursor": "Hovers. Then clicks.",
	"captcha": "Select every square that contains you. Its front is solid.",
	"bug": "Reported in 2011. Closed as intended. There are always more.",
	"cube": "99%. Any minute now.",
	"plane": "Folded from a resignation letter. Nobody has read it, everybody has been hit by it.",
	"angel": "Believes in every monster it meets and pays for their hospital bills. Shoot it first.",
	"cumulus": "Was promised a silver lining. Is still waiting.",
	"balloon": "Sent up to see whether anybody would object. Goes off when somebody does.",
	"mole": "Works for the other side. It keeps forgetting which one that is, so it digs.",
	"canary": "Sent into the dark ahead of everyone else to see what breaks. Mostly you.",
	"geode": "Plain outside, dazzling inside, unbearable backstage. Its front is solid.",
	"gaslight": "It was always this dark. There were always this many of them. You must be tired.",
	"shark": "Very friendly terms. Read them quickly.",
	"phish": "You have won a prize. Click the hook to collect it.",
	"squid": "Costs more than the printer and is empty by Thursday. Bursts when it runs out.",
	"urchin": "Got to the top by standing still and letting others walk into it.",
	"fake": "Waves like your friend. Swims like your friend. Your friend is at the surface.",
}
const HABIT := {
	"none": "Does not fight back.", "strafe": "Keeps its distance and circles you.", "leap": "Closes in, then leaps.", "fly": "Attacks from the air.",
	"tank": "Walks straight at you and barely feels knockback.", "bomb": "Runs up to you and explodes.", "turret": "Rooted to the spot. Shoots whoever it can see.",
}
const TRAIT := {       # keys a monster may carry on top of its ai
	"blink": "Vanishes and turns up somewhere else.", "dash": "Lines up, then charges. Step out of the red lane.", "ward": "Mends the monsters around it. Shoot it first.", "shy": "Stands still, hard as rock, as long as somebody is looking at it.",
	"guard": "Shots into its front hardly matter. Get behind it, or wait for it to attack.", "ambush": "Pretends to be furniture until you come close.", "burst": "Bursts a moment after it dies.", "pack": "Comes in numbers.",
}
static func habits(id: String) -> Array: return [HABIT[E[id].ai]] + TRAIT.keys().filter(func(k): return E[id].has(k)).map(func(k): return TRAIT[k])
static func group(rng: RandomNumberGenerator, id: String) -> int:
	if E[id].has("pack"): return rng.randi_range(E[id].pack[0], E[id].pack[1])
	return 1 if E[id].ai in ["tank", "turret"] else 1 + rng.randi() % 3

## On a random map any region can come early or late. Its monsters keep their nature, but on average they are as big, and pay as
## much, as those who live at that level on the classic map. 1 there.
const CLASSIC := [0, 5, 1, 7, 3, 8, 4, 2, 9, 10, 6]      # region by level
static var _mean := {}
static func mean(key: String, b: int) -> float:
	if not _mean.has(key + str(b)):
		var s := 0.0; var w := 0.0
		for k in E: if b in E[k].b: s += float(E[k][key]) * E[k].w; w += E[k].w
		_mean[key + str(b)] = s / maxf(w, 0.01)
	return _mean[key + str(b)]
static func heft(key: String, t: String, lv: float, p := Vector3.ZERO, first := false) -> float:      # first: as on the map, for the museum
	if Floors.endless() and not first:      # any region can come at any level. Its monsters are as big, on average, as those who live at that level on the map
		var b0: int = E[t].b.reduce(func(a, b): return b if b < Geo.MAIN and a < 0 else a, -1) if E.has(t) else -1
		return mean(key, CLASSIC[clampi(roundi(lv), 0, 10)]) / mean(key, b0) if b0 >= 0 else 1.0
	if Geo.map == 0 or not E.has(t) or Geo.where(p) > 0 or Vector2(p.x, p.z).distance_to(Geo.CITY) < Geo.CITY_R + 14.0: return 1.0      # the city and the hidden places keep their level
	var at := -1; if not first: lv -= Floors.base()
	for b in E[t].b: if b < Geo.MAIN and (at < 0 or absf(Geo.LEVEL[b] * 0.85 - lv) < absf(Geo.LEVEL[at] * 0.85 - lv)): at = b      # from what everybody is told about it, so it comes out the same for all
	return mean(key, CLASSIC[Geo.LEVEL[at]]) / mean(key, at) if at >= 0 else 1.0

static func part(t: String, lv: float, p := Vector3.ZERO) -> float:
	## How much more health this kind has than the usual monster of its place. So however tough those who live somewhere are among themselves, on average they last as long as everywhere.
	var l: Array = E[t].b; if l.is_empty(): return 1.0
	lv -= Floors.base()
	var at: int = l[0]; var here := [-1, B_CLOUD, B_CAVE, B_DEEP][Geo.where(p)] as int
	if here in l: at = here
	elif not Floors.endless(): for b in l: if absf(Geo.LEVEL[b] * 0.85 - lv) < absf(Geo.LEVEL[at] * 0.85 - lv): at = b
	return E[t].hp / mean("hp", at)
const B_CLOUD := Geo.B.CLOUD; const B_CAVE := Geo.B.CAVE; const B_DEEP := Geo.B.DEEP

static func pick(rng: RandomNumberGenerator, biome: int, chief := false) -> String:      # chief: for an elite that has to last, so nobody who blows up
	var tot := 0.0
	var c := []
	for k in E:
		if biome in E[k].b and not (chief and E[k].ai == "bomb"): c.append(k); tot += E[k].w
	var v := rng.randf() * tot
	for k in c:
		v -= E[k].w
		if v <= 0: return k
	return c[-1] if not c.is_empty() else "thug"

## Elites come in three tiers. The first has two powers and each of the others one more (Tricks.learn), and they do more of it, sooner (Tricks.pause).
## Everything else that tells them apart is here, with a first row for those who are no elites. hp: they last 5.5, 8 and 12.5 seconds where the others last 3, see Floors.COMMON. gold: coins, mod: how likely a module is, core: a potential.
const TIER := [
	{"hp": 1.0, "dmg": 1.0, "size": 1.0, "rest": 1.0, "gold": 1.0, "mod": 0.0, "core": 0.0},
	{"hp": 11.0 / 6.0, "dmg": 1.25, "size": 1.28, "rest": 1.0, "gold": 4.0, "mod": 0.07, "core": 0.022},
	{"hp": 16.0 / 6.0, "dmg": 1.35, "size": 1.42, "rest": 0.88, "gold": 8.0, "mod": 0.10, "core": 0.031},
	{"hp": 25.0 / 6.0, "dmg": 1.45, "size": 1.6, "rest": 0.76, "gold": 16.0, "mod": 0.15, "core": 0.044},
]
static func coded(el: int, r: int) -> int: return el + ELITE.size() * (maxi(r, 1) - 1)      # what is wrong with it and its tier, in one number
static func rank(code: int) -> int: return 0 if code < 0 else clampi(code / ELITE.size() + 1, 1, 3)
static func wrong(code: int) -> int: return -1 if code < 0 else code % ELITE.size()
const RUNS := ["strafe", "tank", "leap"]
static func runner(rng: RandomNumberGenerator, b: int) -> String:
	## Somebody who can run away: with legs, and who does not hide or blow up.
	var l := E.keys().filter(func(k): return b in E[k].b and E[k].ai in RUNS and not E[k].has("ambush") and not E[k].has("shy")); return l[rng.randi() % l.size()] if not l.is_empty() else pick(rng, b, true)
static func elite(rng: RandomNumberGenerator, r: int) -> int: return coded(rng.randi() % ELITE.size(), r)
static func some_elite(rng: RandomNumberGenerator, lv: float) -> int: return elite(rng, Floors.tier(lv, rng.randf()))

static func build_deck(rng: RandomNumberGenerator, type: String, level: float, elite: int) -> Array:
	if type == "dummy": return []
	var d := Forge.make(rng, E[type].decks, level, rank(elite))
	if elite >= 0: d.push_front(ELITE[wrong(elite)].mod)
	return d
