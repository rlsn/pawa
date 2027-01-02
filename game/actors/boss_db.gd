class_name BossDB
## Boss builds. Every summon rolls three powers: one around the boss's signature module, two from
## its theme. They are ordinary decks run by the ordinary engine; A and B stand for themed shots.
const B := {
	"hoa": {"sig": "bylaw", "shots": ["card", "nail", "ball", "water", "nade"], "frames": [["S", "A"], ["S", "x2", "A", "A"], ["S", "s3", "A", "A", "A"]]},
	"oldgrowth": {"sig": "heartwood", "shots": ["spit", "bees", "saw", "acid", "ball"], "frames": [["S", "trident", "A", "A", "A"], ["S", "x2", "A", "B"], ["big", "S", "A"], ["home", "S", "x2", "A", "A"], ["S", "s3", "A", "B", "A"]]},
	"abszero": {"sig": "sixteen", "shots": ["icicle", "frost", "pulse", "icicle", "saw"], "frames": [["S", "x3", "A", "A", "A"], ["S", "penta", "A", "A", "A", "A", "A"], ["fast", "S", "trident", "A", "A", "B"], ["S", "home", "x2", "A", "B"], ["S", "split", "A"]]},
	"gridlock": {"sig": "rushhour", "shots": ["tire", "rocket", "molotov", "hubcap", "buck"], "frames": [["S"], ["m_fire", "S"], ["x2", "S", "A"], ["t_oil", "S"], ["fork", "S", "A"]]},
	"meltdown": {"sig": "halflife", "shots": ["spit", "acid", "fire", "nade", "pulse"], "frames": [["S", "A"], ["S", "x2", "A", "A"], ["big", "S", "A"], ["S", "fork", "A", "B"], ["S", "bounce", "x2", "A", "A"]]},
	"hermit": {"sig": "dnd", "shots": ["water", "saw", "lifeboat", "fworks", "hubcap"], "frames": [["x3", "S", "A", "A"], ["x4", "S", "A", "A", "B"], ["x2", "S", "A"], ["x4", "S", "A", "B", "B"]]},
	"headhunter": {"sig": "interview", "shots": ["saw", "card", "pulse", "hubcap", "slash"], "frames": [["S"], ["s2", "S", "A"], ["x2", "S", "A"], ["fork", "S", "S"], ["big", "S"]]},
	"innerpeace": {"sig": "breath", "shots": ["pulse", "ball", "water", "slash", "plasma"], "frames": [["x3", "S", "A", "A"], ["x2", "S", "A"], ["x4", "S", "A", "A", "B"], ["x4", "S", "A", "B", "B"]]},
	"burnrate": {"sig": "yesterday", "shots": ["fire", "rocket", "molotov", "nade", "bowl"], "frames": [["S"], ["x2", "S", "A"], ["m_boom", "S"], ["fork", "S", "A"]]},
	"bluescreen": {"sig": "overflow", "shots": ["card", "pulse", "ad", "zap", "saw"], "frames": [["S", "x3", "A", "A", "A"], ["S", "penta", "A", "A", "A", "A", "A"], ["S", "home", "x2", "A", "B"], ["S", "s3", "A", "B", "A"], ["chaos", "S", "x2", "A", "A"]]},
	"algorithm": {"sig": "crosspromo", "shots": ["ad", "card", "pulse", "laser", "fworks"], "frames": [["S"], ["home", "S"], ["s2", "S", "A"], ["dmg", "S"], ["split", "S"]]},
	"terms": {"sig": "fineprint", "shots": ["card", "pulse", "nail", "laser", "ad"], "frames": [["S", "x3", "A", "A", "A"], ["S", "penta", "A", "A", "A", "A", "A"], ["S", "home", "x2", "A", "B"], ["S", "split", "A"]]},
	"legacy": {"sig": "legacycode", "shots": ["saw", "bowl", "hubcap", "nail", "sign"], "frames": [["S"], ["S", "A"], ["big", "S"], ["fork", "S", "A"], ["s2", "S", "B"]]},
	"deepfake": {"sig": "decoy", "shots": ["pulse", "frost", "spit", "bees", "cat"], "frames": [["x3", "S", "A", "A"], ["x4", "S", "A", "A", "B"], ["x4", "S", "A", "B", "B"]]},
}
const NOTES := {
	"hoa": "Forty years of complaints about the neighbours, load-bearing. The house got up to deal with it in person.",
	"oldgrowth": "A forest that got tired of being walked on, and stood up.",
	"abszero": "The office air conditioner. Sixteen degrees, forever. Nobody can find the remote.",
	"gridlock": "Sixteen vehicles that merged once and never let go.",
	"meltdown": "The reactor passed its inspection. Then it ate the inspector.",
	"hermit": "A crab that outgrew its shell and moved into a cruise ship.",
	"headhunter": "Finds the best people and lets them go. Permanently.",
	"innerpeace": "Meditated for a thousand years and came back with notes.",
	"burnrate": "Eats money, breathes fire, reports to nobody.",
	"bluescreen": "Your reality ran into a problem and needs to restart. It is just collecting some teeth.",
	"algorithm": "It knows what you will do next, because it suggested it.",
	"terms": "Ninety-seven paragraphs, two wings, no way to decline. Lives higher up than anybody has ever scrolled.",
	"legacy": "Everything still runs on it. Nobody remembers why, and the last person who asked is down there with it.",
	"deepfake": "It looks like somebody you know, waving from the dark water. The rest of it is behind the lamp.",
}
const PLAIN := [["x3", "A", "A", "A"], ["trident", "A", "A", "A"], ["penta", "A", "A", "A", "A", "A"], ["add_d", "A", "B"], ["home", "x2", "A", "B"], ["big", "A"], ["split", "A"], ["fork", "A", "A"], ["chain", "x2", "A", "B"], ["s3", "A", "B", "A"], ["accel", "x2", "A", "A"]]
const COLOURS := {"m_fire": 1.5, "m_ice": 1.5, "m_tox": 1.5}

## The level says how much goes into each power, not which boss it is: whoever lives deep on a random map is as wild as those who always did, and
## whoever comes early keeps to its simplest ways. A good deal more than an ordinary monster gets there, see Forge, and the city just about fills the slots. It buys more to dodge, not harder hits.
static func budget(lv: float) -> float: return 5.0 + 1.25 * maxf(lv, 0.0)
static func shots(lv: float) -> int: return clampi(5 + int(maxf(lv, 0.0) * 0.9), 5, 15)      # in one cast
static func worth(deck: Array, sig: String) -> float: return Forge.worth(deck.filter(func(id): return id != sig))      # the signature is free

static func roll(rng: RandomNumberGenerator, type: String, lv: float) -> Array:
	var d: Dictionary = B[type]; var out := []; var a := Floors._mix(rng, d.shots.duplicate()); var plain := Floors._mix(rng, PLAIN.duplicate()); var ways := Forge.WAYS.merged(COLOURS)
	for k in 3:
		var fill := func(frame: Array) -> Array: return frame.map(func(s): return {"S": d.sig, "A": a[k % a.size()], "B": a[(k + 2) % a.size()]}.get(s, s))
		var left := budget(lv) * rng.randf_range(0.85, 1.15); var l: Array = (Floors._mix(rng, d.frames.duplicate()) if k == 0 else plain.slice(k - 1) + plain.slice(0, k - 1)).map(fill)
		var at := l.find_custom(func(q): return worth(q, d.sig) <= left and Forge.look(q)[0] <= shots(lv)); if at < 0: at = range(l.size()).reduce(func(x, y): return y if worth(l[y], d.sig) < worth(l[x], d.sig) else x)      # the first one it can pay for, or the cheapest
		out.append(Forge.grow(rng, l[at], plain.slice(0, 5).map(fill), left - worth(l[at], d.sig), shots(lv), ways, d.sig))
	return out

static func bring(rng: RandomNumberGenerator, type: String, at := 0.0) -> Array:      # at: the level of a guest, who has no place to go by
	if type == Geo.DAIS.boss: return [[]]      # she carries no modules
	## The builds of this summon. Somebody may bring a partner: then the second build is the partner's, and its name is the fourth entry.
	if Geo.GUEST.has(type): return roll(rng, Boss.tune(type), at)      # whoever is somebody has the powers of the boss they belong to
	var lv := Floors.lv(Geo.arena(type).b); var out := roll(rng, type, lv); var mate := Floors.partner(type, rng.randi())
	if mate != "": out[1] = roll(rng, mate, lv)[0]; out.append(mate)
	return out
