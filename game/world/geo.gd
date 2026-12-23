class_name Geo
## Shared map constants: biomes, places and bosses.
const N := 513
const STEP := 4.0
const HALF := 1024.0
const CELL := 128.0

enum B { PLAINS, FOREST, SNOW, DESERT, TOXIC, ISLAND, CITY }
const BIOME_NAME := ["Mellow Springs", "The Whisperwood", "Mount Overtime", "Route 99", "Sector 7", "Costa Nada", "Pawa City"]
const BIOME_SUB := ["suburb, population: nervous", "camping permitted, surviving optional", "bring a jacket", "next petrol: 400 km", "do not lick anything", "all-exclusive resort", "it never sleeps, it buffers"]
const BIOME_TIER := [0.0, 1.0, 2.0, 2.0, 1.5, 1.0, 2.5]
const BIOME_COLOR := [Color("7fc45a"), Color("3f8a4f"), Color("eaf4ff"), Color("e0a45c"), Color("8a9a3c"), Color("f1d79a"), Color("8c93a8")]

const CITY := Vector2(0, -40)
const CITY_R := 225.0
const TOWNS := [
	{"n": "Mellow Springs", "p": Vector2(0, 470), "b": 0, "r": 72.0},
	{"n": "Camp Burnout", "p": Vector2(-430, 250), "b": 1, "r": 58.0},
	{"n": "Overtime Lodge", "p": Vector2(-90, -520), "b": 2, "r": 58.0},
	{"n": "Route 99 Rest Stop", "p": Vector2(480, -260), "b": 3, "r": 60.0},
	{"n": "Sector 7 Gate", "p": Vector2(-480, -230), "b": 4, "r": 60.0},
	{"n": "Costa Nada", "p": Vector2(450, 330), "b": 5, "r": 66.0},
]
const ARENAS := [
	{"boss": "oldgrowth", "p": Vector2(-660, 430), "b": 1, "r": 58.0},
	{"boss": "abszero", "p": Vector2(130, -740), "b": 2, "r": 58.0},
	{"boss": "gridlock", "p": Vector2(740, -410), "b": 3, "r": 74.0},
	{"boss": "meltdown", "p": Vector2(-740, -330), "b": 4, "r": 58.0},
	{"boss": "hermit", "p": Vector2(700, 570), "b": 5, "r": 62.0},
	{"boss": "algorithm", "p": Vector2(0, -40), "b": 6, "r": 60.0},
]
const BOSS_NAME := {"oldgrowth": "OLD GROWTH", "abszero": "ABSOLUTE ZERO", "gridlock": "THE GRIDLOCK", "meltdown": "MELTDOWN", "hermit": "HERMIT CRUISE", "algorithm": "THE ALGORITHM"}
const BOSS_SUB := {"oldgrowth": "It remembers the paper mill", "abszero": "The office thermostat, ascended", "gridlock": "Rush hour, forever", "meltdown": "Reactor 4 has feelings now", "hermit": "The cruise nobody left", "algorithm": "It has studied your build"}
