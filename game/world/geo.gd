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
const BIOME_NAME := ["Mellow Springs", "The Whisperwood", "Mount Overtime", "Route 99", "Sector 7", "Costa Nada", "Pawa City", "The Shattered Badlands", "Mindful Meadows", "The Crunch", "404 Flats", "The Cloud", "The Backlog", "The Deep End"]
const MAIN := 11                # the biomes on the map. The rest are hidden, see REALMS
const BIOME_SUB := ["suburb, population: nervous", "camping permitted, surviving optional", "bring a jacket", "next petrol: 400 km", "do not lick anything", "all-exclusive resort", "it never sleeps, it buffers", "where the red wind carved the sky", "inhale, exhale, reload", "everything is due yesterday", "the place you requested could not be found", "it is just somebody else's island", "everything nobody got round to", "no lifeguard on duty"]
# What follows up to the arenas is different on a random map, see shuffle(). Written like constants because that is how everybody reads it.
static var LEVEL := [0, 2, 7, 4, 6, 1, 10, 3, 5, 8, 9, 12, 12, 12]          # by biome; players see it counted from 1
const BIOME_COLOR := [Color("7fc45a"), Color("3f8a4f"), Color("eaf4ff"), Color("e0a45c"), Color("8a9a3c"), Color("f1d79a"), Color("8c93a8"), Color("da7050"), Color("ff9ec4"), Color("ff6a35"), Color("3dd8f5"), Color("a9c8ff"), Color("b07a4a"), Color("2f8fb8")]

# the ring: degrees clockwise from the strait where one biome ends and the next begins
const STRAIT := 62.0
const RING := 710.0             # the lake side ends and the sea side begins
static var INNER := [[60.0, B.PLAINS], [116.0, B.FOREST], [172.0, B.DESERT], [228.0, B.TOXIC], [288.0, B.LAVA], [360.0, B.CITY]]
static var OUTER := [[76.0, B.ISLAND], [142.0, B.GRAVE], [208.0, B.ZEN], [270.0, B.SNOW], [360.0, B.VOID]]

const CITY := Vector2(425, 189)
const CITY_R := 225.0
const CANS := Vector3(-11.9, -0.1, -2.5)      # where the drink machine stands: outside the left wall of the shop, seen from its middle. It belongs to the shop, so no other place on the map gets a new number
static var TOWNS := [                # by level
	{"n": "Mellow Springs", "p": Vector2(0, 470), "b": 0, "r": 72.0, "shop": "Konbini 24/8", "h": 9.0},
	{"n": "Costa Nada", "p": Vector2(59, 838), "b": 5, "r": 66.0, "shop": "Duty Free-ish", "h": 4.5},
	{"n": "Camp Burnout", "p": Vector2(-395, 368), "b": 1, "r": 58.0, "shop": "Bait & Ballistics", "h": 14.0},
	{"n": "Emberwatch", "p": Vector2(-788, 318), "b": 7, "r": 58.0, "shop": "Everything Must Go", "h": 13.0},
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
const BOSS_NAME := {"hoa": "THE HOMEOWNERS", "hermit": "HERMIT CRUISE", "oldgrowth": "OLD GROWTH", "headhunter": "THE HEADHUNTER", "gridlock": "THE GRIDLOCK", "innerpeace": "INNER PEACE", "meltdown": "MELTDOWN", "abszero": "ABSOLUTE ZERO", "burnrate": "BURN RATE", "bluescreen": "BLUE SCREEN", "algorithm": "THE ALGORITHM", "terms": "TERMS OF SERVICE", "legacy": "LEGACY SYSTEM", "deepfake": "DEEPFAKE", "claude": "LADY CLAUDE"}
const BOSS_SUB := {"hoa": "Your lawn has been noted", "hermit": "The cruise nobody left", "oldgrowth": "It remembers the paper mill", "headhunter": "It has an exciting opportunity for you", "gridlock": "Rush hour, forever", "innerpeace": "You will relax. That is not a suggestion", "meltdown": "Reactor 4 has feelings now", "abszero": "The office thermostat, ascended", "burnrate": "Eleven weeks of runway left", "bluescreen": "Do not turn off your reality", "algorithm": "It has studied your build", "terms": "By fighting you agree to lose", "legacy": "Nobody dares to turn it off", "deepfake": "It looks just like somebody you know", "claude": "The young lady will see you now"}
const LAVA_Y := 6.2             # in The Crunch, anything lower than this is on fire

static var map := 0             # which map this is about. 0: the one everybody knows
static var _was := {}
static func shuffle(sd: int) -> void:
	## Deals the regions out anew. The first town and the city stay where they are, the nine between them trade places, and
	## with the place a region gets its level. Towns and arenas keep their nature and move along.
	if _was.is_empty(): _was = {"l": LEVEL.duplicate(), "i": INNER.duplicate(true), "o": OUTER.duplicate(true), "t": TOWNS.duplicate(true), "a": ARENAS.duplicate(true), "g": REALMS[2].gate, "s": REALMS[3].c, "q": turns}
	map = sd; LEVEL = _was.l.duplicate(); INNER = _was.i.duplicate(true); OUTER = _was.o.duplicate(true); TOWNS = _was.t.duplicate(true); ARENAS = _was.a.duplicate(true)
	move_gate(_was.g); move_sea(_was.s, _was.q)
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

static func move_gate(p: Vector3) -> void:
	## Where the way down to The Backlog is. The cave lies under it.
	REALMS[2].gate = p; REALMS[2].c = Vector2(p.x, p.z - 200.0); HIDDEN[1].p = REALMS[2].c + HIDDEN[1].at
static func move_sea(c: Vector2, q: int) -> void:
	## Where the hole in the sea is, and by how many quarters it is turned, so that the whirlpool is on the side of the coast. WorldGen._sea() finds the place.
	turns = q; var g := turn(MOUTH); REALMS[3].c = c; REALMS[3].gate = Vector3(c.x + g.x, 0.0, c.y + g.y); HIDDEN[2].p = c + turn(HIDDEN[2].at)
static func turn(p: Vector2, q := turns) -> Vector2: return [p, Vector2(p.y, -p.x), -p, Vector2(-p.y, p.x)][q & 3]      # like Basis(UP, q quarters)
static func beach_at_sea() -> bool: return LEVEL[B.ISLAND] % 2 == 1      # beside the lake there is no room for the hole, so no new map has the beach there
static func arena_in(b: int) -> Dictionary: return ARENAS.filter(func(a): return a.b == b)[0]
static func town(b: int) -> Dictionary: return TOWNS.filter(func(t): return t.b == b)[0]
static var GUEST := {}          # bosses without a place of their own: they are fought wherever they are met, see Story.wake
static func arena(id: String) -> Dictionary: return DAIS if id == DAIS.boss else GUEST[id] if GUEST.has(id) else (ARENAS + HIDDEN).filter(func(a): return a.boss == id)[0]

# The hidden places. Each is a square of 512 m that belongs to the same world: The Cloud hangs over the lake, The Backlog lies under
# The Crunch, and The Deep End is a hole in the sea off the beach of Costa Nada. c is the middle, y is what its own heights are counted from,
# gate is where people get in. Up to three floors lie above each other, so asking what is somewhere takes all three coordinates.
const RN := 129
const RHALF := 256.0
const PIT := 12.0               # radius of the way down to The Backlog
const DEEP_R := 243.0           # of the hole in the sea
const MOUTH := Vector2(0, 190)  # where in it the whirlpool is, before it is turned
static var turns := 2
static func _static_init() -> void: move_sea(REALMS[3].c, turns)
const SKY_Y := 262.0            # The Cloud begins here. Nothing on the ground is taller than 252 m, and the lowest island hangs to 270 m
const CAVE_Y := -50.0           # and The Backlog here. The sea bed is at -26 m
const DIVE_Y := -3.0            # this deep, you are in The Deep End and not on the sea
static var REALMS := [{}, {"b": B.CLOUD, "c": Vector2(0, -190), "y": 256.0, "in": Vector3(0, 14, 190), "gate": Vector3(0, 300, 6)}, {"b": B.CAVE, "c": Vector2(532, -532), "y": -115.0, "in": Vector3(0, 0.4, 192), "gate": Vector3(532, 40.7, -332)}, {"b": B.DEEP, "c": Vector2(70, 1328), "y": -90.0, "in": Vector3(0, 22, 186), "gate": Vector3.ZERO}]
static var HIDDEN := [               # nobody has to beat these. "at" is within the realm, p and y in the world
	{"boss": "terms", "p": Vector2(0, -256), "y": 329.0, "at": Vector2(0, -66), "b": B.CLOUD, "r": 60.0},
	{"boss": "legacy", "p": Vector2(532, -616), "y": -106.0, "at": Vector2(0, -84), "b": B.CAVE, "r": 60.0},
	{"boss": "deepfake", "p": Vector2.ZERO, "y": -78.0, "at": Vector2(0, -90), "b": B.DEEP, "r": 62.0},
]
## And one more that is on no list, not even in the museum. It has no region of its own, but a level: two above theirs, see world/terrace.gd.
const DAIS := {"boss": "claude", "p": Vector2.ZERO, "y": 3.0, "b": B.CLOUD, "r": 118.0, "lv": 14}
static func pit(x: float, z: float) -> float: var g: Vector3 = REALMS[2].gate; return Vector2(x - g.x, z - g.z).length()      # how far from the middle of the way down
static func deep(x: float, z: float) -> bool: return Vector2(x, z).distance_squared_to(REALMS[3].c) < DEEP_R * DEEP_R
static func _in(r: int, x: float, z: float) -> bool: var c: Vector2 = REALMS[r].c; return absf(x - c.x) < RHALF and absf(z - c.y) < RHALF
static func realm_at(x: float, z: float, y: float) -> int:
	## 0 is the open world. Going down the pit, the cave begins about where the daylight ends.
	if y > SKY_Y: return 1 if _in(1, x, z) else 0
	if y > DIVE_Y: return 2 if y < REALMS[2].gate.y - 25.0 and pit(x, z) < PIT + 0.5 else 0
	if deep(x, z): return 3
	return 2 if y < CAVE_Y and _in(2, x, z) or y < REALMS[2].gate.y - 25.0 and pit(x, z) < PIT + 0.5 else 0
static func where(p: Vector3) -> int: return realm_at(p.x, p.z, p.y)
static func together(a: Vector3, b: Vector3) -> bool: return where(a) == where(b)      # on the same map
static func hidden(r: int) -> Dictionary: return HIDDEN[r - 1]
static func boss_level(id: String) -> int: var a := arena(id); return a.get("lv", Floors.lead if GUEST.has(id) else LEVEL[a.b]) + Floors.base()      # guests are always as far as you are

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
