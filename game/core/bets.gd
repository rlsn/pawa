class_name Bets
## What a forecast makes of the big batch of modules: no scene, no players, only numbers. What they really do is in Gags.

const BACK_K := 1.6            # HR-Approved Hammer on its way home
const INTEREST := 0.05         # Compound Interest: damage for every monster it has finished off

## The ten spells of a Three-Course Spell, by how many of fire, ice and shock are in the mix: [name, modules, damage on top].
const SPELLS := {"300": ["Roast Dinner", ["meteor"], 1.35], "030": ["Frozen Dessert", ["snowcloud", "cryo"], 1.4], "003": ["Power Lunch", ["orbital"], 1.1],
	"210": ["Baked Alaska", ["fire", "fire", "fire", "frost", "frost"], 1.9], "201": ["Flambé", ["firecloud", "short"], 0.95], "120": ["Steamed Greens", ["nado", "water"], 2.2], "021": ["Shock Freezing", ["zap", "zap", "cryo"], 2.05],
	"102": ["Hot Wire", ["plasma", "rocket"], 1.7], "012": ["Brain Freeze", ["snowball", "zap"], 0.92], "111": ["Chef's Special", ["hole", "fire", "frost", "zap"], 0.9]}

static func brains(m: Dictionary, mana: float) -> float: return m.brain * minf(floorf(mana / 12.0), 40.0)
static func guess(m: Dictionary, b: Dictionary) -> float:
	## Added damage.
	return m.get("fed", 0.0) + (brains(m, b.get("pool", 100.0)) if m.has("brain") else 0.0) + m.get("interest", 0.0) * INTEREST * b.get("interest", 0) + minf(m.get("miles", 0.0) * Power.RANGE, 40.0 * m.get("miles", 0.0))
static func bet(m: Dictionary, d: Dictionary, b: Dictionary) -> float:
	## And how much harder it hits on average.
	var k := 1.0; var no: Array = Mods.deaf(d)[0]
	if m.has("lucky"): k *= 1.0 + 2.0 * m.lucky
	if m.has("linger"): k *= 1.0 + m.linger
	if m.has("echo"): k *= 1.0 + m.echo
	if m.has("infect"): k *= 1.0 + m.infect
	if m.has("grudge"): k *= 1.0 + m.grudge * minf(b.get("rage", 0), 10.0)
	if m.has("otp"): k *= 1.0 + minf(m.otp * b.get("fight", 0.0), 1.2 * m.otp / 0.04)
	if m.has("super"): k *= 1.0 + m.super * minf(b.get("super", 0), 15.0)
	if m.has("wait") and not "wait" in no: k *= 1.0 + 0.8 * m.wait
	if m.has("mini") and not "mini" in no: k *= 1.0 + m.mini
	if d.has("catch"): k *= 1.0 + d.catch * minf(b.get("caught", 0), 4.0)
	if d.has("ramp"): k *= 1.0 + d.ramp * minf(b.get("ramp", 0), 10.0)
	if d.has("aff") and d.aff.has("prick"): k *= 1.0 + d.aff.prick * minf(b.get("prick", 0), 10.0)
	if d.has("stretch"): k *= stretch(Power.RANGE)
	return k
static func stretch(far: float) -> float: return lerpf(0.5, 2.5, clampf(far / 30.0, 0.0, 1.0))
