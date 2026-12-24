class_name Geo
## Shared map constants: biomes, places and bosses.
##
## The land is a ring around a lake, two biomes deep, cut once by a strait. Levels zigzag along
## it (even ones on the lake, odd ones on the sea), so every biome borders the one a level below
## and nobody ever has to cross a harder place to reach the next one. tools/test_world.gd proves it.
const N := 641
const STEP := 4.0
const HALF := 1280.0
const CELL := 128.0

enum B { PLAINS, FOREST, SNOW, DESERT, TOXIC, ISLAND, CITY, GRAVE, ZEN, LAVA, VOID, CLOUD, CAVE, DEEP }
const BIOME_NAME := ["Mellow Springs", "The Whisperwood", "Mount Overtime", "Route 99", "Sector 7", "Costa Nada", "Pawa City", "Retirement Acres", "Mindful Meadows", "The Crunch", "404 Flats", "The Cloud", "The Backlog", "The Deep End"]
const MAIN := 11                # the biomes on the map. The rest are hidden, see REALMS
const BIOME_SUB := ["suburb, population: nervous", "camping permitted, surviving optional", "bring a jacket", "next petrol: 400 km", "do not lick anything", "all-exclusive resort", "it never sleeps, it buffers", "you have earned the rest", "inhale, exhale, reload", "everything is due yesterday", "the place you requested could not be found", "it is just somebody else's island", "everything nobody got round to", "no lifeguard on duty"]
# What follows up to the arenas is different on a random map, see shuffle(). Written like constants because that is how everybody reads it.
static var LEVEL := [0, 2, 7, 4, 6, 1, 10, 3, 5, 8, 9, 12, 10, 11]          # by biome; players see it counted from 1
const BIOME_COLOR := [Color("7fc45a"), Color("3f8a4f"), Color("eaf4ff"), Color("e0a45c"), Color("8a9a3c"), Color("f1d79a"), Color("8c93a8"), Color("b48ad8"), Color("ff9ec4"), Color("ff6a35"), Color("3dd8f5"), Color("a9c8ff"), Color("b07a4a"), Color("2f8fb8")]

# the ring: degrees clockwise from the strait where one biome ends and the next begins
const STRAIT := 62.0
const RING := 710.0             # the lake side ends and the sea side begins
static var INNER := [[60.0, B.PLAINS], [116.0, B.FOREST], [172.0, B.DESERT], [228.0, B.TOXIC], [288.0, B.LAVA], [360.0, B.CITY]]
static var OUTER := [[76.0, B.ISLAND], [142.0, B.GRAVE], [208.0, B.ZEN], [270.0, B.SNOW], [360.0, B.VOID]]

const CITY := Vector2(425, 189)
const CITY_R := 225.0
static var TOWNS := [                # by level
	{"n": "Mellow Springs", "p": Vector2(0, 470), "b": 0, "r": 72.0, "shop": "Konbini 24/8", "h": 9.0},
	{"n": "Costa Nada", "p": Vector2(59, 838), "b": 5, "r": 66.0, "shop": "Duty Free-ish", "h": 4.5},
	{"n": "Camp Burnout", "p": Vector2(-395, 368), "b": 1, "r": 58.0, "shop": "Bait & Ballistics", "h": 14.0},
	{"n": "Pension Point", "p": Vector2(-788, 318), "b": 7, "r": 58.0, "shop": "Everything Must Go", "h": 13.0},
	{"n": "Route 99 Rest Stop", "p": Vector2(-512, -90), "b": 3, "r": 60.0, "shop": "Last Chance Fuel", "h": 10.0},
	{"n": "Retreat Reception", "p": Vector2(-632, -569), "b": 8, "r": 58.0, "shop": "The Gift Shop of Letting Go", "h": 14.0},
	{"n": "Sector 7 Gate", "p": Vector2(-202, -501), "b": 4, "r": 58.0, "shop": "Surplus Store", "h": 5.0},
	{"n": "Overtime Lodge", "p": Vector2(234, -817), "b": 2, "r": 58.0, "shop": "Lodge Gift Shop", "h": 44.0},
	{"n": "Burndown", "p": Vector2(313, -464), "b": 9, "r": 56.0, "shop": "Fire Sale", "h": 16.0},
	{"n": "Null Island", "p": Vector2(847, -149), "b": 10, "r": 58.0, "shop": "Undefined Goods", "h": 14.0},
]
static var ARENAS := [               # by level; the last one opens when the others are done
	{"boss": "hoa", "p": Vector2(-175, 612), "b": 0, "r": 50.0, "h": 10.0},
	{"boss": "hermit", "p": Vector2(-446, 839), "b": 5, "r": 62.0, "h": 4.0},
	{"boss": "oldgrowth", "p": Vector2(-417, 104), "b": 1, "r": 58.0, "h": 20.0},
	{"boss": "headhunter", "p": Vector2(-963, -118), "b": 7, "r": 58.0, "h": 16.0},
	{"boss": "gridlock", "p": Vector2(-351, -265), "b": 3, "r": 74.0, "h": 12.0},
	{"boss": "innerpeace", "p": Vector2(-297, -913), "b": 8, "r": 60.0, "h": 18.0},
	{"boss": "meltdown", "p": Vector2(30, -429), "b": 4, "r": 58.0, "h": 5.0},
	{"boss": "abszero", "p": Vector2(660, -683), "b": 2, "r": 58.0, "h": 70.0},
	{"boss": "burnrate", "p": Vector2(380, -202), "b": 9, "r": 58.0, "h": 30.0},
	{"boss": "bluescreen", "p": Vector2(921, 335), "b": 10, "r": 60.0, "h": 20.0},
	{"boss": "algorithm", "p": CITY, "b": 6, "r": 60.0, "h": 12.0},
]
const BOSS_NAME := {"hoa": "THE HOMEOWNERS", "hermit": "HERMIT CRUISE", "oldgrowth": "OLD GROWTH", "headhunter": "THE HEADHUNTER", "gridlock": "THE GRIDLOCK", "innerpeace": "INNER PEACE", "meltdown": "MELTDOWN", "abszero": "ABSOLUTE ZERO", "burnrate": "BURN RATE", "bluescreen": "BLUE SCREEN", "algorithm": "THE ALGORITHM", "terms": "TERMS OF SERVICE", "legacy": "LEGACY SYSTEM", "deepfake": "DEEPFAKE"}
const BOSS_SUB := {"hoa": "Your lawn has been noted", "hermit": "The cruise nobody left", "oldgrowth": "It remembers the paper mill", "headhunter": "It has an exciting opportunity for you", "gridlock": "Rush hour, forever", "innerpeace": "You will relax. That is not a suggestion", "meltdown": "Reactor 4 has feelings now", "abszero": "The office thermostat, ascended", "burnrate": "Eleven weeks of runway left", "bluescreen": "Do not turn off your reality", "algorithm": "It has studied your build", "terms": "By fighting you agree to lose", "legacy": "Nobody dares to turn it off", "deepfake": "It looks just like somebody you know"}
const LAVA_Y := 6.2             # in The Crunch, anything lower than this is on fire

static var map := 0             # which map this is about. 0: the one everybody knows
static var _was := {}
static func shuffle(sd: int) -> void:
	## Deals the regions out anew. The first town and the city stay where they are, the nine between them trade places, and
	## with the place a region gets its level. Towns and arenas keep their nature and move along.
	if _was.is_empty(): _was = {"l": LEVEL.duplicate(), "i": INNER.duplicate(true), "o": OUTER.duplicate(true), "t": TOWNS.duplicate(true), "a": ARENAS.duplicate(true), "g": REALMS.map(func(r): return r.get("gate"))}
	map = sd; LEVEL = _was.l.duplicate(); INNER = _was.i.duplicate(true); OUTER = _was.o.duplicate(true); TOWNS = _was.t.duplicate(true); ARENAS = _was.a.duplicate(true)
	for r in range(1, REALMS.size()): REALMS[r].gate = _was.g[r]
	if sd == 0: return
	var rng := RandomNumberGenerator.new(); rng.seed = sd; var order := TOWNS.map(func(t): return t.b); order.append(B.CITY)
	for i in range(9, 1, -1): var j := 1 + rng.randi() % i; var t: int = order[i]; order[i] = order[j]; order[j] = t
	for l in MAIN: LEVEL[order[l]] = l; (OUTER if l % 2 else INNER)[l / 2][1] = order[l]
	var by := {}; for t in _was.t: by[t.b] = t
	var at := {}; for a in _was.a: at[a.b] = a
	for l in range(1, 10):
		var turn := deg_to_rad(rng.randf_range(-2.5, 2.5)); var out := rng.randf_range(-14.0, 14.0); var p: Vector2 = _was.t[l].p; var q: Vector2 = _was.a[l].p
		TOWNS[l] = by[order[l]].duplicate(); TOWNS[l].p = (p.rotated(turn) + p.normalized() * out).round()
		ARENAS[l] = at[order[l]].duplicate(); ARENAS[l].p = (q.rotated(-turn) - q.normalized() * out).round()

static func sector(b: int) -> Array:
	## Where a region lies: from and to which angle, how near and how far from the middle.
	for l in [INNER, OUTER]:
		for i in l.size(): if l[i][1] == b: return [STRAIT + (l[i - 1][0] if i > 0 else 0.0), STRAIT + l[i][0]] + ([250.0, RING - 30.0] if l == INNER else [RING + 35.0, 1060.0])
	return [0.0, 360.0, 250.0, 1060.0]

static func move_gate(r: int, p: Vector3) -> void: REALMS[r].gate = p
static func arena_in(b: int) -> Dictionary: return ARENAS.filter(func(a): return a.b == b)[0]
static func town(b: int) -> Dictionary: return TOWNS.filter(func(t): return t.b == b)[0]
static func arena(id: String) -> Dictionary: return (ARENAS + HIDDEN).filter(func(a): return a.boss == id)[0]

# The hidden places. Each is a square of its own far off the edge of the world, with a way in that is on no map.
const RN := 129
const RHALF := 256.0
static var REALMS := [{}, {"b": B.CLOUD, "c": Vector2(3200, -2400), "in": Vector3(0, 14, 190), "gate": Vector3(0, 285, 0)}, {"b": B.CAVE, "c": Vector2(3200, 0), "in": Vector3(0, 0.4, 200), "gate": Vector3(532, 40.7, -332)}, {"b": B.DEEP, "c": Vector2(3200, 2400), "in": Vector3(0, 22, 186), "gate": Vector3(376, 0, 706)}]
const HIDDEN := [               # nobody has to beat these. "at" is within the realm
	{"boss": "terms", "p": Vector2(3200, -2466), "at": Vector2(0, -66), "b": B.CLOUD, "r": 60.0, "h": 52.0},
	{"boss": "legacy", "p": Vector2(3200, -84), "at": Vector2(0, -84), "b": B.CAVE, "r": 60.0, "h": 8.8},
	{"boss": "deepfake", "p": Vector2(3200, 2310), "at": Vector2(0, -90), "b": B.DEEP, "r": 62.0, "h": 12.0},
]
const BED := 24.0               # the clouds below the islands of The Cloud
const SURFACE := 90.0           # of the water in The Deep End
const SKY_GATE := 270.0         # this high above the lake, the clouds let you in. Nothing on the map is taller than 252 m
static func realm(x: float) -> bool: return x > 1900.0
static func realm_at(x: float, z: float) -> int: return 0 if x < 1900.0 else (1 if z < -1200.0 else (2 if z < 1200.0 else 3))
static func together(a: Vector3, b: Vector3) -> bool: return realm_at(a.x, a.z) == realm_at(b.x, b.z)      # on the same map. The hidden places lie far off to the side, so directions and distances between maps mean nothing
static func hidden(r: int) -> Dictionary: return HIDDEN[r - 1]
static func boss_level(id: String) -> int: return LEVEL[arena(id).b]

static func weights(x: float, z: float) -> Array:
	## How much of each biome is here, fading over about 60 m at the borders. Adds up to 1.
	var w := []; w.resize(BIOME_NAME.size()); w.fill(0.0)
	var r := sqrt(x * x + z * z); var a := fposmod(rad_to_deg(atan2(z, x)) - STRAIT, 360.0); var arc := maxf(r, 60.0) * PI / 180.0
	var sea := smoothstep(RING - 55.0, RING + 55.0, r)
	for side in [[INNER, 1.0 - sea], [OUTER, sea]]:
		if side[1] <= 0.0: continue
		var before := 1.0
		for s in side[0]:
			var past := smoothstep(-50.0, 50.0, (a - s[0]) * arc) if s[0] < 360.0 else 0.0
			w[s[1]] += (before - past) * side[1]; before = past
	return w
