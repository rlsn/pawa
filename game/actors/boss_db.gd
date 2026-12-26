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
const SPICE := ["dmg", "big", "fast", "home", "bounce", "spiral", "sine", "split", "m_fire", "m_ice", "m_tox", "crit"]

static func roll(rng: RandomNumberGenerator, type: String, tier: int) -> Array:
	var d: Dictionary = B[type]; var out := []; var shots: Array = d.shots.duplicate(); var plain := PLAIN.duplicate()
	for i in range(shots.size() - 1, 0, -1): var j := rng.randi() % (i + 1); var t = shots[i]; shots[i] = shots[j]; shots[j] = t
	for i in range(plain.size() - 1, 0, -1): var j := rng.randi() % (i + 1); var t = plain[i]; plain[i] = plain[j]; plain[j] = t
	for k in 3:
		var frame: Array = d.frames[rng.randi() % d.frames.size()] if k == 0 else plain[k]
		var a: String = shots[k % shots.size()]; var b: String = shots[(k + 2) % shots.size()]
		var deck := frame.map(func(s): return {"S": d.sig, "A": a, "B": b}.get(s, s))
		for q in mini(int(tier * 0.45 + rng.randf() * 1.3), 3):
			var s: String = SPICE[rng.randi() % SPICE.size()]; if not s in deck: deck.push_front(s)
		out.append(deck)
	return out

static func bring(rng: RandomNumberGenerator, type: String) -> Array:
	if type == Geo.DAIS.boss: return [[]]      # she carries no modules
	## The builds of this summon. Somebody may bring a partner: then the second build is the partner's, and its name is the fourth entry.
	var lv := Floors.lv(Geo.arena(type).b); var out := roll(rng, type, int(lv * 0.55)); var mate := Floors.partner(type, rng.randi())
	if mate != "": out[1] = roll(rng, mate, int(lv * 0.55))[0]; out.append(mate)
	return out
