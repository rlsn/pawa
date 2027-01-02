class_name MateKit
## What an AI teammate carries: two powers, perks and health, for every level and three ways to play.
##   auto()                     what the people who play right now are missing, as a role for all of the below
##   make(level, role, seed)    the same three always give the same kit, on every screen
##   ahead(level, role, seed)   the same work in small bites. Call it every frame until it says true, then make() costs nothing
##   grow(kit, level, ...)      what the same teammate carries at another level. The idea of the build stays, there is only more of it
##   arm(kit)                   the two powers, ready to cast. A shot leaves with the boost of its own power (boost.dm, boost.crit)
##   why_not(id)                why a teammate never carries this module
##   Pace                       keeps it as strong as the human it goes with asks for, all the time. Only its guns follow, the build stays
##
## A build is one idea (THEMES) that grows by the modules somebody of that level would have found by then. It is legal: every row fits its potential, and
## every potential is one that could have dropped. So whoever reads it off the name plate can build the same.
## How hard it hits is measured, not guessed: the row is played through with the casting rules, just as Power.sustained() does it, and whatever is missing to
## the target (as much as it may ever do, see MOST), or too much, goes into the damage bonus. So a module that gets better or worse changes that bonus and never how strong the teammate is.
##
## level is counted from 0 as in Floors: the bosses you have beaten on the map, ten more for every world of NG+, or Floors.level() in the endless waves.

## How hard it hits while it holds both triggers: this much of what the build of the human it goes with does by the same forecast, so it helps whoever is weak and never
## outdoes them. But at least and at most so much of what Floors.build() asks for at that level.
const FOLLOW := 0.55
const LEAST := 0.2
const MOST := 0.35
const SHARE := MOST              # what make() gives it. Pace takes away from that
static var fixed := 0.0          # the lab: always this share of Floors.build(), whoever it goes with. 0: it follows them
## It gains fast and loses slowly, for who changes their modules has an empty hand for a while.
const RISE := 0.2                # how much more every second
const WAIT := 20.0               # so many seconds after they got weaker it begins to lose,
const FALL := 0.01               # and this much every second
## Guards and supporters pay with damage for what else they do.
const WORK := {"damage": 1.0, "guard": 0.65, "support": 0.7}
const BODY := {"damage": 1.0, "guard": 1.35, "support": 1.1}      # of the health of somebody who belongs there, see Floors.vigor
const MEND := 0.04               # of a player's health, what a healing hand gives back a second to whoever stands in it
const ROLES := ["damage", "guard", "support"]
const SECS := 20.0               # as long as Power.sustained() looks

const GRADE := [0, 1, 1, 1, 2, 2, 3, 3, 3, 4, 4]      # of the potentials, by level
const LIFTS := [0, 0, 0, 0, 0, 0, 0, 1, 1, 2, 2]      # and how often a boss has made them stronger. Beyond the map it goes on, see _past
const MOST_LIFTS := 60
const MOST_OWN := 6              # mergers in one hand

## good     what it brings that a team may lack, see auto(): far, pack, ctrl, heal, or an element for others to work with
## el       elements it leaves on monsters. Water and ice put out a friend's fire
## a, b     the two hands: [potential at level 0 (Mods.STARTERS), kind of potential from then on (Mods.POT_KINDS), a shot, rows by the level they begin at].
##          * is that shot. "nail|rubber" is one of them, and always the same one for the same teammate
## perks    what this idea cannot do without. They come before those of the role
## real     what really lands next to what the forecast says, measured in the running game. Frozen monsters take 60% more, which no forecast counts, but bosses hardly
##          freeze, so ice is half way between the two. Puddles of oil do not add up
const THEMES := {
	"damage": {
		"sharpshooter": {"good": ["far"], "el": 0,
			"a": [1, 3, "nail|spark|rubber", {0: "* *", 1: "dmg crit x2 * *", 2: "dmg2 crit x3 * * *", 3: "dmg2 crit2 x3 * * *", 4: "dmg3 crit2 x3 * * *", 5: "dmg3 crit2 critx x3 * * *", 6: "dmg3 dmg3 crit2 critx x3 * * *",
				7: "omg dmg3 crit2 critx x3 * * *", 9: "omg dmg3 dmg3 crit2 critx x4 * * * *", 10: "omg dmg3 dmg3 crit2 crit2 critx x4 * * * *"}],
			"b": [3, 5, "laser|palm", {0: "*", 1: "crit x2 * *", 2: "dmg2 crit x2 * *", 4: "dmg3 crit2 x2 * *", 5: "dmg3 crit2 critx x2 * *", 8: "omg dmg3 crit2 critx x2 * *"}]},
		"storm": {"good": ["pack", "zap", "far"], "el": Mods.WET | Mods.ZAP,
			"a": [0, 6, "nail|spark|rubber", {0: "m_wet m_zap *", 1: "critwet m_wet m_zap *", 2: "critwet m_wet zap", 3: "critwet m_wet dmg2 zap", 4: "critwet m_wet dmg3 zap", 6: "critwet critx m_wet dmg3 zap", 7: "omg critwet critx m_wet dmg3 zap", 10: "omg critwet critx m_wet dmg3 dmg3 dup2 zap"}],
			"b": [3, 6, "nail|spark|rubber", {0: "*", 1: "critwet m_wet *", 2: "critwet m_wet dmg x2 * *", 3: "critwet m_wet dmg2 x2 * *", 4: "critwet m_wet dmg3 x2 * *", 6: "critwet critx m_wet dmg3 x2 * *", 9: "omg critwet critx m_wet dmg3 x2 * *"}]},
		"arson": {"good": ["pack", "fire"], "el": Mods.FIRE,
			"a": [0, 6, "toaster", {0: "*", 1: "critburn * *", 2: "critburn dmg x2 * *", 3: "critburn dmg2 x2 * *", 4: "critburn dmg3 x2 * *", 6: "critburn critx dmg3 x2 * *", 9: "omg critburn critx dmg3 x3 * * *"}],
			"b": [3, 6, "fire", {0: "*", 1: "critburn *", 2: "critburn dmg x2 * *", 3: "critburn dmg2 x2 * *", 4: "critburn dmg3 x2 * *", 5: "critburn critx dmg3 x2 * *", 7: "omg critburn critx dmg3 x2 * *", 10: "omg critburn critx dmg3 dmg3 x2 * *"}]},
		"hail": {"good": ["pack", "ice", "ctrl"], "el": Mods.ICE, "real": 1.25,
			"a": [0, 6, "frost", {0: "crit *", 1: "critice crit x2 * *", 2: "critice dmg2 x2 * *", 4: "critice dmg3 x2 * *", 5: "critice critx dmg3 x2 * *", 7: "omg critice critx dmg3 x2 * *", 9: "omg critice critx dmg3 dmg3 x3 * * *"}],
			"b": [3, 1, "pulse|potato", {0: "*", 1: "dmg crit *", 2: "dmg2 crit x2 * *", 4: "dmg3 crit2 x2 * *", 5: "dmg3 crit2 critx x2 * *", 9: "omg dmg3 crit2 critx x2 * *"}]},
		"copycat": {"good": ["far"], "el": 0,
			"a": [0, 3, "potato|pulse", {0: "*", 1: "dmg crit *", 2: "dmg2 crit dup2 *", 3: "dmg2 crit2 dup3 *", 4: "dmg3 crit2 dup3 *", 5: "dmg3 dmg2 crit2 critx dup3 *", 6: "dmg3 dmg3 crit2 critx dup3 *",
				7: "omg dmg3 crit2 critx dup3 *", 9: "omg dmg3 dmg3 crit2 critx dup3 *", 10: "omg dmg3 dmg3 crit2 crit2 critx dup3 *"}],
			"b": [3, 3, "bleed|forkspear", {0: "*", 1: "crit *", 2: "dmg crit dup2 *", 3: "dmg2 crit dup2 *", 4: "dmg2 crit2 dup3 *", 5: "dmg3 crit2 dup3 *", 6: "dmg3 crit2 critx dup3 *", 8: "omg dmg3 crit2 critx dup3 *", 10: "omg dmg3 dmg3 crit2 crit2 critx dup3 *"}]},
		"swarm": {"good": ["far"], "el": Mods.TOX,
			"a": [0, 6, "filler", {0: "*", 1: "bees", 2: "crittox x2 bees *", 3: "dmg crittox x2 bees *", 5: "dmg2 crittox x2 bees *", 6: "dmg3 crittox x2 bees *", 7: "dmg3 crittox critx x2 bees *", 9: "omg dmg3 crittox critx x2 bees *"}],
			"b": [3, 6, "pigeon|filler", {0: "spark", 1: "crit filler", 2: "dmg2 crit x2 filler *", 4: "dmg3 crit2 x2 filler *", 7: "dmg3 crit2 critx x2 filler *", 9: "omg dmg3 crit2 critx x2 filler *"}]},
	},
	"guard": {
		"cold front": {"good": ["ctrl", "ice", "pack"], "el": Mods.ICE, "real": 1.25,
			"a": [0, 3, "frost", {0: "crit * *", 1: "critice crit x2 * *", 2: "critice dmg2 x2 * *", 4: "critice dmg3 x2 * *", 5: "critice critx dmg3 x2 * *", 7: "omg critice critx dmg3 x2 * *", 9: "omg critice critx dmg3 dmg3 x3 * * *"}],
			"b": [3, 6, "cryo", {0: "m_ice nail", 1: "spark_t *", 2: "dmg pulse_t *", 4: "dmg3 pulse_t *", 5: "dmg3 crit2 pulse_t *", 9: "omg dmg3 crit2 pulse_t *"}]},
		"sit down": {"good": ["ctrl", "far"], "el": 0,
			"a": [0, 3, "nail|spark|rubber", {0: "webs * *", 1: "crit x3 webs * *", 2: "dmg2 crit x3 webs * *", 3: "dmg2 crit2 x3 webs * *", 4: "dmg3 crit2 x3 webs * *", 5: "dmg3 dmg2 crit2 critx x3 webs * *", 6: "dmg3 dmg3 crit2 critx x3 webs * *",
				7: "omg dmg3 crit2 critx x3 webs * *", 9: "omg dmg3 dmg3 crit2 critx x4 webs * * *", 10: "omg dmg3 dmg3 crit2 crit2 critx x4 webs * * *"}],
			"b": [3, 1, "restrain", {0: "potato", 1: "crit *", 2: "dmg2 *", 4: "dmg3 *", 5: "dmg3 crit2 *", 9: "omg dmg3 crit2 *"}]},
		"crowd control": {"good": ["pack", "ctrl"], "el": Mods.ZAP,
			"a": [0, 3, "nail|spark|rubber", {0: "cease * *", 1: "crit x3 cease * *", 2: "dmg2 crit x3 cease * *", 3: "dmg2 crit2 x3 cease * *", 4: "dmg3 crit2 x3 cease * *", 5: "dmg3 dmg2 crit2 critx x3 cease * *", 6: "dmg3 dmg3 crit2 critx x3 cease * *",
				7: "omg dmg3 crit2 critx x3 cease * *", 9: "omg dmg3 dmg3 crit2 critx x4 cease * * *", 10: "omg dmg3 dmg3 crit2 crit2 critx x4 cease * * *"}],
			"b": [3, 1, "palm", {0: "*", 1: "m_zap *", 2: "spark_2t well short", 4: "dmg3 spark_2t well short", 5: "dmg3 crit2 spark_2t well short", 9: "omg dmg3 crit2 spark_2t well short"}]},
		"safe space": {"good": ["ctrl", "shield"], "el": 0, "perks": ["buffet"],
			"a": [0, 3, "nail|spark|rubber", {0: "cease * *", 1: "crit x3 downsized * *", 2: "dmg2 crit x3 downsized * *", 3: "dmg2 crit2 x3 downsized * *", 4: "dmg3 crit2 x3 downsized * *", 5: "dmg3 dmg2 crit2 critx x3 downsized * *", 6: "dmg3 dmg3 crit2 critx x3 downsized * *",
				7: "omg dmg3 crit2 critx x3 downsized * *", 9: "omg dmg3 dmg3 crit2 critx x4 downsized * * *", 10: "omg dmg3 dmg3 crit2 crit2 critx x4 downsized * * *"}],
			"b": [3, 2, "bubble", {0: "potato", 1: "crit restrain", 2: "*", 6: "big *"}]},
	},
	"support": {
		"health plan": {"good": ["heal", "pack"], "el": 0, "perks": ["buffet"],
			"a": [0, 3, "nail|spark|rubber", {0: "crit plan", 1: "crit x3 plan * *", 2: "dmg2 crit x3 plan * *", 3: "dmg2 crit2 x3 plan * *", 4: "dmg3 crit2 x3 plan * *", 5: "dmg3 dmg2 crit2 critx x3 plan * *", 6: "dmg3 dmg3 crit2 critx x3 plan * *",
				7: "omg dmg3 crit2 critx x3 plan * *", 9: "omg dmg3 dmg3 crit2 critx x4 plan * * *"}],
			"b": [3, 2, "plan", {0: "*", 1: "patch", 2: "heal", 4: "big heal", 7: "big long heal"}]},
		"rainmaker": {"good": ["wet", "heal", "far"], "el": Mods.WET, "perks": ["buffet"],
			"a": [0, 3, "nail|spark|rubber", {0: "m_wet * *", 2: "critwet m_wet x2 * *", 3: "critwet m_wet dmg x3 * * *", 4: "critwet m_wet dmg2 x3 * * *", 5: "critwet m_wet dmg3 x3 * * *", 7: "critwet critx m_wet dmg3 x3 * * *", 9: "omg critwet critx m_wet dmg3 x3 * * *",
				10: "omg critwet critx m_wet dmg3 dmg3 x3 * * *"}],
			"b": [3, 2, "plan", {0: "*", 1: "patch", 2: "heal", 4: "big heal", 7: "big long heal"}]},
		"waiting room": {"good": ["heal", "ctrl"], "el": 0, "perks": ["buffet"],
			"a": [0, 3, "nail|spark|rubber", {0: "gossip *", 1: "crit x3 gossip * *", 2: "dmg2 crit x3 gossip * *", 3: "dmg2 crit2 x3 gossip * *", 4: "dmg3 crit2 x3 gossip * *", 5: "dmg3 dmg2 crit2 critx x3 gossip * *", 6: "dmg3 dmg3 crit2 critx x3 gossip * *",
				7: "omg dmg3 crit2 critx x3 gossip * *", 9: "omg dmg3 dmg3 crit2 critx x4 gossip * * *"}],
			"b": [3, 2, "plan", {0: "*", 1: "patch", 2: "x2 stasis heal", 4: "big x2 stasis heal", 7: "big long x2 stasis heal"}]},
		"oil change": {"good": ["oil", "heal", "pack"], "el": Mods.OIL, "real": 0.8, "perks": ["buffet"],
			"a": [0, 3, "nail|spark|rubber", {0: "oil *", 1: "dmg x2 oil *", 2: "critoil dmg x2 oil *", 3: "critoil dmg x3 oil * *", 4: "critoil dmg2 x3 oil * *", 5: "critoil dmg3 x3 oil * *", 7: "critoil critx dmg3 x3 oil * *", 8: "omg critoil critx dmg3 x3 oil * *", 10: "omg critoil critx dmg3 dmg3 x3 oil * *"}],
			"b": [3, 2, "plan", {0: "*", 1: "patch", 2: "heal", 4: "big heal", 7: "big long heal"}]},
	},
}
## All out of Mate.PERKS. The first two of a role are what it is. Nothing that adds damage which no forecast counts.
const PERKS := {
	"damage": ["crit", "fiber", "ads", "dash", "cardio", "filing", "vits", "commis", "thick", "legday", "block", "umbrella"],
	"guard": ["lead", "thick", "vits", "vamp", "block", "insure", "fiber", "aid", "dash", "cardio", "umbrella", "legday"],
	"support": ["aid", "vits", "fiber", "cardio", "thick", "dash", "block", "insure", "crit", "umbrella", "legday"],
}
## What goes into its shots beyond the map, one merger after the other. Nothing that fills the screen.
const OWN := ["dmg2", "crit2", "dmg3", "crit", "pierce", "dmg", "critx", "dmg2", "dmg3", "crit2"]

# ------------------------------------------------------------------ what it never carries
## What a teammate could use (the rest is in Mate.NOT_FOR) and still leaves alone, because it moves, blinds or throws the people around it, needs better hands, or makes
## a row nobody can read. Whatever only its numbers speak against is in why_not().
const NEVER := {
	"lift": "throws friends into the air", "hook": "takes the monster away from whoever is aiming at it", "duck": "draws monsters to where friends stand", "invoice": "its last blast throws friends", "wall": "puts a wall in front of friends", "sidedoor": "bends the shots of friends",
	"hole": "fills the screen and drags everything along", "nado": "fills the screen and throws monsters about", "fworks": "covers the fight in sparks", "popcorn": "covers the fight in blasts", "flare": "lights up the dark for 14 s", "overflow": "fills the screen with copies", "heartwood": "fills the ground with thorns",
	"halo6": "starts shots all around", "bylaw": "leaves gnomes everywhere", "broom": "throws monsters about", "shout": "shouts all the time", "glitter": "never comes off", "back": "fires behind", "penta": "fires all around",
	"inhale": "has to be held and let go", "micro": "takes two seconds to go off, and nobody waits for it", "later": "hangs in the air for a second first", "recall": "has to be called back", "dodge": "has to be caught", "course": "depends on the three casts before it", "legacycode": "depends on the two casts before it",
	"potion": "nobody knows which element comes out", "chaos": "nobody knows which element comes out", "wildcard": "nobody knows what comes out", "wxrep": "nobody knows which element comes out", "blood": "costs health with every cast", "flash": "only works for somebody half dead",
	"crosspromo": "plays the other hand, which has another job", "zeta": "plays the other hand, which has another job", "refresh": "makes a row nobody can read", "omega": "makes a row nobody can read", "phi": "makes a row nobody can read", "p_loop": "makes a row nobody can read",
	"p_guard": "needs close combat", "p_melee": "needs close combat",
}
const KEEPS := ["heal", "patch", "bubble"]      # they have charges, but with All You Can Eat they never run out, and nothing else looks after people like that
const THROWS := 5.0              # a blast that pushes harder than this throws friends as well, see Combat.explode
const SHAKES := 6.6              # and one wider than this shakes everybody's screen
static func why_not(id: String, perks: Array = []) -> String:
	## Why a teammate does not carry this module, or nothing. New modules are judged by what they do.
	var m := Mods.get_mod(id); if m.is_empty(): return "does not exist"
	if m.get("hidden", false): return "is a part of something else"
	if id in Mate.NOT_FOR: return "does nothing in its hands, or goes wrong"
	if NEVER.has(id): return NEVER[id]
	if m.has("uses") and not (id in KEEPS and "buffet" in perks): return "runs out"
	if Mods.melee(m): return "needs close combat"
	if m.has("cond") or m.has("gate"): return "waits for a condition"
	if str(m.get("copy", "")).begins_with("rand") or m.has("rnd") or m.has("burn"): return "leaves it to chance, or to the mana that is left"
	if Mods.is_shot(m):
		if m.x > 0.0 and m.k > THROWS: return "throws friends"
		if m.x > SHAKES: return "shakes the screen"
		if m.kind == "cone": return "needs to be close"
		if m.k >= 8.0: return "knocks monsters away from whoever is aiming at them"
	elif not m.get("m", {}).is_empty():
		if m.m.has("kb") or m.m.has("rec"): return "throws somebody about"
		if Mods.astray(m.m): return "makes shots miss"
		if m.m.has("tr"): return "leaves the ground covered"
	return ""

# ------------------------------------------------------------------ how strong
static func line(level: int) -> float: return Floors.NEW * Floors.ramp(level)      # what everybody there is made for
static func target(level: int, role: String) -> float: return SHARE * WORK[_base(role)] * line(level)
static func pull(kit: Dictionary) -> float: return kit.force / kit.does if kit.has("force") and kit.get("does", 0.0) > 0.0 else 1.0      # what is left of the bonus of its guns
static func shown(m: Mate, i: int, s: Dictionary, dm: float) -> Dictionary:
	## What a hand really does a second, for whoever looks at it. s: its forecast, made when its shots were multiplied with dm. A hand that waits for its own effect to end does one round in that time.
	var again: float = m.use(i).get("again", 0.0); var k: float = m.dmg_mult(i) / maxf(dm, 1e-9); var own: Dictionary = m.kit.powers[i] if i < m.kit.get("powers", []).size() else {}
	if again > s.time: k *= s.round / again / s.dmg if s.dmg > 0.0 else s.time / again
	return s.merged({"dmg": s.dmg * k * (float(m.kit.get("real", 1.0)) if hits(own) else 1.0), "pack": s.pack * k, "heal": s.heal * k}, true)
static func _past(level: int) -> float: return maxf(log(Floors.NEW * Floors.ramp(level) / (Floors.BUILD * pow(Floors.GROW, Floors.TOP))) / log(Floors.ONWARD), 0.0) + 1e-4      # levels of NG+ beyond the city, or as much of something else. A little more, for it is counted in whole ones and has to be the same on every machine
static func _base(role: String) -> String: var r := role.get_slice(" ", 0); return r if THEMES.has(r) else "damage"

# ------------------------------------------------------------------ putting it together
static func make(level: int, role: String, seed: int) -> Dictionary:
	## {powers: [{pot, slots, grow, dm, use}, ...], perks, stats: {dmg}, max_hp, level, role, plan, theme, real, does}. Plain values only, for it travels to friends.
	##   grow   module -> the word it has become by mergers, for Power.grow
	##   dm     what the shots of this hand are multiplied with: 1 + stats.dmg for a gun, and a number of its own for a hand that heals
	##   use    what this hand is for, see use()
	##   real   what lands next to what the forecast says, see THEMES
	##   does   the damage a second all of that comes to. Pace adds "force", what it is to do right now
	##   plan   the whole role, with what auto() wished for. grow() goes by it
	var job := _job(level, role, seed)
	while not job.step(): pass
	return job.kit.duplicate(true)

static func ahead(level: int, role: String, seed: int, usec := 250) -> bool:
	var job := _job(level, role, seed); var end := Time.get_ticks_usec() + usec
	while not job.step(): if Time.get_ticks_usec() >= end: return false
	return true

static func grow(kit: Dictionary, level: int, role: String, seed: int) -> Dictionary: return make(level, same(kit, role), seed)
static func same(kit: Dictionary, role := "auto") -> String: return kit.plan if role == "auto" or role == kit.role else role      # "auto" was answered when it was called in. It does not change its trade in the middle of a run

static var _jobs := {}
static var _asked := {}
static func _job(level: int, role: String, seed: int) -> Job:
	if role == "auto":
		if not _asked.has(seed): _asked = {seed: auto()}      # once for everybody who is called in, however many bites it takes
		role = _asked[seed]
	level = maxi(level, 0); var k := hash([level, role, seed, Floors.ramp(level), Floors.vigor(level)])      # the same number is another strength in the endless waves
	if not _jobs.has(k):
		if _jobs.size() > 24: _jobs.erase(_jobs.keys()[0])
		_jobs[k] = Job.new(level, role, seed)
	return _jobs[k]

class Job:
	## One kit in the making. Every step is one cast at most.
	var kit: Dictionary; var _left: Array = []; var _sum := 0.0; var _m: Meter; var _again := 0.0; var _twice := false
	func _init(level: int, role: String, seed: int) -> void:
		kit = MateKit._draft(level, role, seed); _twice = kit.powers.any(func(q): return q.slots.any(func(s): return s != "" and Mods.get_mod(s).get("kind", "") == "pool")); _begin()
	func _begin() -> void:
		_sum = 0.0; var l := MateKit.arm(kit, false)
		for i in 2: if MateKit.hits(kit.powers[i]): _left.append([l[i], kit.powers[i].use.again])
	func step() -> bool:
		if kit.stats.has("dmg"): return true
		if _m == null:
			if _left.is_empty(): return _done()
			var q: Array = _left.pop_front(); _again = q[1]; _m = Meter.new(q[0], MateKit.SECS if _again <= 0.0 else 4.0)
		if _m.bite(): _sum += _m.per_second(_again); _m = null
		return false
	func _done() -> bool:
		var guns: Array = kit.powers.filter(MateKit.hits); var dm: float = guns[0].dm * MateKit.target(kit.level, kit.role) / kit.real / maxf(_sum, 0.01)
		for q in guns: q.dm = dm
		if _twice: _twice = false; _begin(); return false      # puddles do at least a little however weak the shot is, so half the bonus is not half the damage. The second time it is close enough
		kit.stats["dmg"] = dm - 1.0; kit["does"] = MateKit.target(kit.level, kit.role); return true

class Pace:
	## How strong one teammate is to be, next to the human it goes with. The host asks every step, and kit.force goes wherever the kit goes: to friends, into the save, to the next host.
	const BITE := 200            # microseconds of a step for playing through a build that has changed
	var told := 0.0              # what the others in the room know of it, see Mates._force
	var _known := {}             # pid of a human -> [what they carried, the damage it does a second]
	var _ask_t := 0.0; var _left: Array = []; var _m: Meter; var _now := []; var _sum := 0.0; var _low_t := 0.0; var _new := false
	func step(kit: Dictionary, who: Node3D, level: int, dt: float, usec := BITE) -> void:
		if not kit.has("does"): return
		var line := MateKit.line(level); var work: float = WORK[MateKit._base(str(kit.get("role", "")))]
		if MateKit.fixed > 0.0: kit["force"] = MateKit.fixed * line * work; return
		if not kit.has("force"): kit["force"] = LEAST * line * work; _new = true
		kit.force = clampf(kit.force, LEAST * line * work, MOST * line * work); if not is_instance_valid(who): return
		_look(who, dt, usec); if not _known.has(who.pid): return
		var goal := clampf(FOLLOW * _known[who.pid][1], LEAST * line, MOST * line) * work
		if _new: _new = false; kit.force = goal
		elif goal >= kit.force: _low_t = 0.0; kit.force = minf(goal, kit.force * exp(RISE * dt))
		else: _low_t += dt; if _low_t > WAIT: kit.force = maxf(goal, kit.force * exp(-FALL * dt))
	func _look(who: Node3D, dt: float, usec: int) -> void:
		_ask_t -= dt
		if _now.is_empty():
			if _ask_t > 0.0: return
			_ask_t = 0.5; var b := MateKit.carries(who); if b.is_empty(): return
			var k := hash(b); if _known.has(who.pid) and _known[who.pid][0] == k: return
			_now = [who.pid, k]; _sum = 0.0; _m = null; _left = MateKit.ready(b)
		var end := Time.get_ticks_usec() + usec      # what has begun is finished first, or somebody who earns coins all the time would never be known
		while true:
			if _m == null:
				if _left.is_empty(): _known[_now[0]] = [_now[1], _sum]; _now = []; return
				_m = Meter.new(_left.pop_front(), SECS)
			if _m.bite(): _sum += _m.per_second(0.0); _m = null
			if Time.get_ticks_usec() >= end: return

static func carries(who: Node3D) -> Array:
	## The build of a human as far as this machine knows it, or nothing yet: [powers, perks, what else counts]. Without drinks and other moments of luck, they would only make it nervous.
	if who == Game.player:
		return [Game.powers.map(func(p): return {"pot": p.pot, "slots": Power.sorts(p.slots), "grow": Game._worn(p.slots)}), Game.perks, {"gold": Game._hundreds(), "opinion": Game.grown.opinion, "interest": Game.grown.interest, "late": Game.late, "dmg": Game.stat("dmg")}]
	var l: Array = Game.peer_powers.get(who.pid, []); if l.is_empty(): return []
	var s: Array = Game.peer_score.get(who.pid, [0, 0, 0, 0.0, 0, 0, 1.0])      # as in Game.peer_sums
	return [l, Game.peer_perks.get(who.pid, []), {"gold": maxi(s[2], 0) / Mods.PAY_PER * Mods.PAY_PER, "opinion": maxi(s[4], 0), "interest": maxi(s[5], 0), "late": clampf(s[6], 0.0, 1.0)}]
static func ready(b: Array) -> Array:
	var ps: Array = Game._crew(b[0], b[1], b[2])
	for p in ps:
		if b[2].has("dmg"): p.boost.dm = (1.0 + b[2].dmg) * (2.0 if "allin" in b[1] else 1.0) * b[2].late      # whatever it comes from
		if Floors.on("dry"): p.regen_mult *= 2.0      # as hard for the teammate as for them, so it does not count twice
	return ps

class Meter:
	## Power.sustained() in bites: holds the trigger and adds up what lands, whole rounds only. tools/test_mate_kit.gd holds the two against each other.
	var _sim: Power; var _secs: float; var _t := 0.0; var _dmg := 0.0; var _full := 0.0; var _end := 0.0; var _rounds := 0; var _work := 0; var _greased := -9.0
	func _init(p: Power, secs: float) -> void: _sim = p._sim(); _secs = secs
	func bite() -> bool:
		if _t >= _secs or _work >= 2500: return true
		var tree := _sim.cast()
		if _sim.waiting: var nap := _frames(_sim.wait_cast); _work += 4; _sim.tick(nap); _t += nap; return false
		if tree.is_empty() and not _sim.has_cards(): return true
		_work += _sim.trace.size() + _sim._count + 4; _sim._fade(_t); if not tree.is_empty(): _dmg += _sim.est(tree).dmg
		var back := _sim._leave(tree, _t); if back > 0.0 and _t - _greased > 0.2: _greased = _t; _sim.mana = minf(_sim.mana + back, _sim.pot.mana)
		var dt := _frames(maxf(_sim.wait_cast, _sim.wait_rech)); _sim.tick(dt); _t += dt
		if _sim._fresh or _sim._refresh: _rounds += 1; _end = _t; _full = _dmg
		return false
	static func _frames(s: float) -> float: return ceilf(s * 60.0 - 0.01) / 60.0
	func per_second(again: float) -> float:
		if _rounds == 0: return _dmg / maxf(_t, 0.02)
		return _full / _rounds / maxf(again, _end / _rounds)      # a hand that waits for its own effect to end does one round in that time

static func hits(q: Dictionary) -> bool: return q.get("use", {}).get("for", "foe") in ["foe", "pack"]

static func _pick(role: String, seed: int) -> String:
	## The idea: one that has what the role asks for, the first wish counting the most, and does not undo what the team does.
	var all: Dictionary = THEMES[_base(role)]; var l := all.keys(); var ask := role.split(" ", false).slice(1)
	for w in ask: if w.begins_with("-"): var el: int = Mods.ELEM_NAME.find_key(w.substr(1).capitalize()); var left := l.filter(func(k): return not all[k].el & el); if not left.is_empty(): l = left
	for w in ask: if not w.begins_with("-"): var left := l.filter(func(k): return w in all[k].good); if not left.is_empty(): l = left
	return l[_dice([seed, "idea"]).randi() % l.size()]
static func _dice(what: Array) -> RandomNumberGenerator: var r := RandomNumberGenerator.new(); r.seed = hash(what); return r

static func _draft(level: int, role: String, seed: int) -> Dictionary:
	var base := _base(role); var theme := _pick(role, seed); var t: Dictionary = THEMES[base][theme]; var past := _past(level)
	var perks := _perks(base, t, level, seed); var out := {"powers": [], "perks": perks, "stats": {}, "max_hp": 0.0, "level": level, "role": base, "plan": role if THEMES.has(role.get_slice(" ", 0)) else base, "theme": theme, "real": t.get("real", 1.0)}
	for h in ["a", "b"]:
		var hand: Array = t[h]; var at: int = hand[3].keys().filter(func(k): return k <= level).max(); var shots: PackedStringArray = hand[2].split("|"); var shot := shots[_dice([seed, theme, h, "shot"]).randi() % shots.size()]
		var row := Array(hand[3][at].split(" ")).map(func(w): return shot if w == "*" else w); var own := _own(row, past, h, _dice([seed, theme, h, "own"]))
		var pot := _pot(hand, row, level, past, _dice([seed, theme, h])); while row.size() < pot.cap: row.append("")
		var p := Power.new(pot, row); p.grow = own; out.powers.append({"pot": pot, "slots": row, "grow": own, "dm": 1.0, "use": use(p)})
	var hp := 100.0 * Floors.vigor(level); out.max_hp = roundf(hp * BODY[base])
	for q in out.powers: if q.use.for == "friend": q.dm = _soothe(q, hp)
	return out

static func _worn(perks: Array) -> Dictionary:
	## What perks add up to, as far as it matters here. The body adds them up for itself, health included, see Mate.recompute.
	var s := {}
	for p in perks: for k in Game.PERKS[p][2]: s[k] = s.get(k, 0.0) + Game.PERKS[p][2][k]
	return s

static func _perks(base: String, t: Dictionary, level: int, seed: int) -> Array:
	## One for every boss. The others come in an order of their own, but the useful ones rather early.
	var l: Array = t.get("perks", []) + PERKS[base].slice(0, 2); var rest: Array = PERKS[base].slice(2); var r := _dice([seed, "perks"])
	while not rest.is_empty(): l.append(rest.pop_at(r.randi() % mini(rest.size(), 3)))
	return l.slice(0, level)

static func _pot(hand: Array, row: Array, level: int, past: float, r: RandomNumberGenerator) -> Dictionary:
	## One that could have dropped. Of what it finds a teammate keeps those with at least the usual mana, or a row that can be paid on paper would run dry.
	var i := mini(level, GRADE.size() - 1); var grade: int = GRADE[i]; var b := Mods.pot_base(hand[1], grade) if grade > 0 else Mods.starter_potential(hand[0]); var p := b.duplicate(true)
	for a in ["delay", "rech", "spread"]: Mods._stray(r, p, a)
	for a in ["mana", "regen"]: p[a] = r.randi_range(b[a], Mods.pot_range(b, a)[1])
	if grade > 0:
		Mods._stray(r, p, "speed"); var fit := Mods.pot_range(b, "cap"); p.cap = r.randi_range(clampi(row.size(), fit[0], fit[1]), fit[1])
		var fx := ["crit", "speed"]; for q in [[Mods.FIRE, "fire"], [Mods.ICE, "ice"], [Mods.ZAP, "zap"], [Mods.TOX, "tox"]]: if row.any(func(id): return Floors._wets(Mods.get_mod(id), q[0])): fx.append(q[1])
		var luck := r.randf(); var which: String = fx[r.randi() % fx.size()]; if luck < Mods.pot_odds(hand[1], grade).affix: p.affix = Mods.AFFIX.filter(func(q): return q.k == which)[0].duplicate()
	for _i in mini(LIFTS[i] + int(past), MOST_LIFTS): Mods.charge(p)
	return p

static func _own(row: Array, past: float, h: String, r: RandomNumberGenerator) -> Dictionary:
	## Beyond the map bosses build modifiers into modules for good: one for every other level, in turns for both hands.
	var n := mini(int((past + (2.0 if h == "a" else 0.0)) / 4.0), MOST_OWN); var guns := row.filter(func(id): var m := Mods.get_mod(id); return m.type == Mods.T.PROJ and m.d > 0.0)
	if n <= 0 or guns.is_empty(): return {}
	var id: String = guns[r.randi() % guns.size()]; var own := []
	for k in OWN: if own.size() < n and Mods.can_merge(id, k): own.append(k)
	return {id: Mods.word(id, own)}

static func _soothe(q: Dictionary, hp: float) -> float:
	## Healing goes by how much there is to heal and not by how hard things are hit, or nobody could die any more in NG+.
	var sim := Power.new(q.pot, q.slots)._sim(); var tree := sim.cast(); if tree.is_empty(): return 1.0
	var e := sim.est(tree); return MEND * hp * q.use.again / e.heal if e.heal > 0.0 else 1.0

static func arm(kit: Dictionary, now := true) -> Array[Power]:
	## Both powers with everything the perks do for them. now: with the rules of these waves. How strong it is made does not depend on them, they are as hard for it as for everybody.
	var out: Array[Power] = []; var s := _worn(kit.perks)
	for q in kit.powers:
		var p := Power.new(q.pot, q.slots); p.grow = q.grow; p.tidy = "filing" in kit.perks; p.regen_mult = (1.0 + s.get("regen", 0.0)) * (0.5 if now and Floors.on("dry") else 1.0)
		p.boost = {"dm": q.dm * (pull(kit) if hits(q) else 1.0), "crit": s.get("crit", 0.0), "melee": 0.0, "gold": 0}; p.reset(); out.append(p)
	for i in 2: out[i].other = out[1 - i].slots; out[i].other_pot = out[1 - i].pot
	return out

# ------------------------------------------------------------------ what a hand is for
static func use(p: Power) -> Dictionary:
	## For whoever aims it:
	##   for           foe: a gun, hold it on a monster.  pack: where several stand.  friend: put it down next to people who need it.  ward: when shots come in
	##   far, near     metres it reaches, and how close to it a friend has to stand (0: does not matter)
	##   speed, drop   how fast it flies (0: it is there at once) and how much it falls, to aim ahead and above.  wide: how far its blast reaches
	##   again         seconds until it is worth casting again, because what it leaves is still there. 0: hold the trigger
	var out := {"for": "foe", "far": 0.0, "near": 0.0, "speed": 0.0, "drop": 0.0, "wide": 0.0, "again": 0.0}; var fast: float = 1.0 + 0.3 * Mods.bonus(p.pot.affix, "speed"); var big := 1.0; var long := 1.0; var gun := false
	for s in p.slots:
		if s == "": continue
		var m := p.word_of(s); var x: Dictionary = m.get("m", {})
		if not Mods.is_shot(m): fast = Mods.both(fast, x.get("smul", 1.0)); big = Mods.both(big, x.get("size", 1.0)); long = Mods.both(long, x.get("lmul", 1.0)); continue
		var stays := 0.0; out.wide = maxf(out.wide, m.x * big)
		if m.kind in ["heal", "totem"]: out.for = "friend"; out.near = minf(out.near if out.near > 0.0 else INF, m.r * big * 0.8); stays = m.l * long
		elif m.kind == "shield": out.for = "ward"; out.near = m.r * big * 0.8; stays = m.l * long
		elif m.kind in ["well", "slow"]: stays = m.l * long
		elif int(m.get("fl", 0)) & Mods.F_FREEZE: stays = 4.4      # half the time: monsters are there to be fought, not to stand still
		elif m.x > 0.0 and m.get("aff", {}).has("rooted"): stays = m.aff.rooted * 1.5
		if stays > 0.0 and out.for == "foe": out.for = "pack"
		out.again = maxf(out.again, stays)
		if m.type == Mods.T.PROJ and not gun: gun = true; var ray: bool = m.kind in ["zap", "laser"]; out.speed = 0.0 if ray else m.s * fast * p.pot.get("speed", 1.0); out.drop = m.g; out.far = minf(m.l if ray else out.speed * m.l * long * 0.9, 45.0)
		if m.tk != 0: fast = 1.0; big = 1.0; long = 1.0      # what comes out of a trigger starts without the modifiers of what carried it
	return out

# ------------------------------------------------------------------ what a team is missing
const HOLDS := ["chill", "stuns", "sleeps", "roots", "hushes", "scares", "slow", "shield", "lifts", "pull", "hex"]
const WEARS := {"burn": Mods.FIRE, "chill": Mods.ICE, "poison": Mods.TOX, "wet": Mods.WET, "oil": Mods.OIL}      # what a forecast says of elements
const CLOSE := 0.5               # less of their damage than this reaches far: they stand in the middle of it
const FEW := 1.5                 # so many times what one monster takes is all that five of them take: they cannot hold off a crowd
const STURDY := 3                # so many perks that keep you alive are as good as healing
static func auto(crew: Array = []) -> String:
	## A role and what the build should bring, the most urgent first: "damage pack -water". crew: [[powers], [perks]] for everybody who plays. Left out, it is whoever is here.
	## Whoever is not sure gets a supporter: by the lab (tools/mate_lab.js) half as many teams fall to a boss with one, and ordinary fights stay fights. A guard takes the
	## sting out of those, so it is for people who get swamped. One who only shoots helps the least, so it is for people who look after themselves and cannot reach far or hit many.
	if crew.is_empty(): crew = _here()
	var dmg := 0.0; var far := 0.0; var pack := 0.0; var heals := false; var safe := true; var holds := false; var els := 0
	for q in crew:
		var own: bool = "vamp" in q[1] or q[1].filter(func(k): return k in Game.PERK_KINDS.defence).size() >= STURDY; heals = heals or "potluck" in q[1]
		for p in q[0]:
			var s: Dictionary = p.sustained(); dmg += s.dmg; pack += s.pack; if use(p).far >= 14.0: far += s.dmg
			heals = heals or s.heal > 0.0; own = own or s.tags.has("steal") or s.tags.has("shield"); holds = holds or HOLDS.any(func(k): return s.tags.has(k))
			for k in WEARS: if s.tags.has(k): els |= WEARS[k]
			for w in p.slots + Mods.gifts(p.pot): if w != "": var m: Dictionary = p.word_of(w); if (int(m.get("e", 0)) | int(m.get("m", {}).get("el", 0)) | int(m.get("own", {}).get("el", 0))) & Mods.ZAP: els |= Mods.ZAP
		safe = safe and own      # one who is not is enough
	if dmg <= 0.0: return "support heal"
	var near := far / dmg < CLOSE; var few := pack / dmg < FEW; var out := "support"; var ask := []
	if (near or few) and (heals or safe):
		out = "damage"; ask = ["far", "pack"] if near else ["pack", "far"]; if els & Mods.WET and not els & Mods.ZAP: ask.append("zap")
	elif (near or few) and not holds: out = "guard"; ask = ["ctrl", "pack"] if few else ["ctrl", "far"]
	else:
		if els & Mods.ZAP and not els & Mods.WET: ask.append("wet")
		elif els & Mods.FIRE and not els & (Mods.OIL | Mods.WET): ask.append("oil")
		ask.append("heal"); if not holds: ask.append("ctrl")
	for w in ask: out += " " + w      # the first counts the most, and if one idea can do two things, so much the better
	if els & Mods.FIRE and not els & (Mods.WET | Mods.ICE): out += " -water -ice"
	elif els & (Mods.WET | Mods.ICE) and not els & Mods.FIRE: out += " -fire"
	return out
static func _here() -> Array:
	var out := [[Game.powers, Game.perks]]
	for id in Game.peer_powers: if Game.puppets.has(id): out.append([Game._crew(Game.peer_powers[id], Game.peer_perks.get(id, []), {}), Game.peer_perks.get(id, [])])
	return out
