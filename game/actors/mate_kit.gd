class_name MateKit
## The build of an AI teammate. The same level, role and seed make the same one on every machine. Placeholder: two plain powers.

static func make(level: int, _role: String, sd: int) -> Dictionary:
	var rng := RandomNumberGenerator.new(); rng.seed = sd
	return {"powers": Power.starters(rng).map(func(p): return {"pot": p.pot, "slots": p.slots}), "perks": [], "stats": {"dmg": 0.35 * level}, "max_hp": 100.0 * Floors.vigor(level)}

static func ahead(_level: int, _role: String, _sd: int, _usec := 250) -> bool: return true
static func auto(_crew: Array = []) -> String: return "damage"
static func same(_kit: Dictionary, role := "auto") -> String: return role
static func grow(_kit: Dictionary, level: int, role: String, sd: int) -> Dictionary: return make(level, role, sd)