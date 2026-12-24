class_name Asc
## Ascension: how hard a world is, 0 to 10. It is chosen when the world is made and never changes. Every level adds
## one rule and keeps all the ones before it. The numbers live here, the rest of the game only asks.

const TOP := 10
const RULES := [
	["Thicker Necks", "Monsters and bosses have 25% more HP."],
	["Sharper Elbows", "Monsters and bosses deal 20% more damage."],
	["Budget Cuts", "All healing is 40% weaker."],
	["Friendly Fire", "Your shots hurt teammates, and your blasts hurt you too."],
	["Middle Management", "Elite monsters turn up twice as often."],
	["Inflation", "Everything costs 50% more."],
	["Promotion Season", "Bosses have another 40% more HP and act 25% sooner."],
	["Long Hours", "Everybody has 30% less max HP."],
	["Climate Change", "Clear skies are over, and the weather hurts twice as much."],
	["Crunch Time", "30% more monster HP on top, 20% more damage, and they are 20% faster."],
]
const FRIENDLY := 0.2          # share of a teammate's damage that reaches you
const FRIENDLY_MOST := 18.0    # and the most one hit can do: builds get far stronger than people

static func on(n: int) -> bool: return Game.asc >= n
static func hp(boss: bool) -> float: return (1.25 if on(1) else 1.0) * (1.3 if on(10) else 1.0) * (1.4 if boss and on(7) else 1.0)
static func dmg() -> float: return (1.2 if on(2) else 1.0) * (1.2 if on(10) else 1.0)
static func heal() -> float: return 0.6 if on(3) else 1.0
static func elites() -> float: return 2.0 if on(5) else 1.0
static func cost(n: int) -> int: return int(n * 1.5) if on(6) else n
static func body() -> float: return 0.7 if on(8) else 1.0
static func weather() -> float: return 2.0 if on(9) else 1.0
static func pace() -> float: return 1.2 if on(10) else 1.0

static func friendly(c: Dictionary, dmg: float, kb: Vector3) -> void:
	## A hit from your own side, or from yourself.
	var p := Game.player
	if not on(4) or p == null or not p.can_be_hit() or p.friend_t > 0.0 or dmg < 1.0 or c.team != 0 or not is_instance_valid(c.src): return
	if not (c.src is Puppet or c.src == p): return
	var s: float = p.shaken
	p.hurt(minf(dmg * FRIENDLY, FRIENDLY_MOST), 0, kb * 0.4, c.src if c.src != p else null); p.shaken = s; p.friend_t = 0.5      # twice a second at most, and it does not shield you from anybody else

static func color(n: int) -> Color: return Color("8dffb0").lerp(Color("ffd23f"), clampf(n / 4.0, 0.0, 1.0)).lerp(Color("ff3b4e"), clampf((n - 4) / 5.0, 0.0, 1.0))
