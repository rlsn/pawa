class_name Asc
## Ascension: how hard a world is, 0 to 10. It is chosen when the world is made. Every level adds one rule and keeps all the ones
## before it, and from 0 to 9 that is all: the difficulty never changes during a run. The tenth is another game: endless waves instead
## of a map, and the only one where the monsters grow while you play (Floors.level, world/waves.gd). It starts with none of the nine rules, and
## every boss that falls adds the next one. The numbers live here, the rest of the game only asks.
## There is one life at every level: when everybody is down, the run is over and its save is gone (Game.last_stand).

const TOP := 10
const RULES := [
	["Thicker Necks", "Monsters and bosses have 25% more HP."],
	["Sharper Elbows", "Monsters and bosses deal 20% more damage."],
	["Budget Cuts", "All healing is 40% weaker."],
	["Tired Legs", "Your dashes come back 25% slower."],
	["Middle Management", "Elite monsters turn up twice as often."],
	["Inflation", "Everything costs 50% more."],
	["Promotion Season", "Bosses have another 40% more HP and act 25% sooner."],
	["Long Hours", "Everybody has 30% less max HP."],
	["Climate Change", "Clear skies are over, and the weather hurts twice as much."],
	["No Closing Time", "Endless waves instead of a map. Every one is harder than the last."],
]
static func now() -> int: return Game.asc if not Floors.endless() else mini((Floors.wave - 1) / Floors.BLOCK, TOP - 1)      # how many of the nine are on
static func on(n: int) -> bool: return now() >= n
static func hp(boss: bool) -> float: return (1.25 if on(1) else 1.0) * (1.4 if boss and on(7) else 1.0)
static func dmg() -> float: return 1.2 if on(2) else 1.0
static func heal() -> float: return 0.6 if on(3) else 1.0
static func legs() -> float: return 0.75 if on(4) else 1.0
static func elites() -> float: return 2.0 if on(5) else 1.0
static func cost(n: int) -> int: return int(n * 1.5) if on(6) else n
static func body() -> float: return 0.7 if on(8) else 1.0
static func weather() -> float: return 2.0 if on(9) else 1.0

static func color(n: int) -> Color: return Color("b98cff") if n == TOP else Color("8dffb0").lerp(Color("ffd23f"), clampf(n / 4.0, 0.0, 1.0)).lerp(Color("ff3b4e"), clampf((n - 4) / 5.0, 0.0, 1.0))      # the tenth is another game, and looks it
static func label(n: int) -> String: return Loc.t("Endless mode") if n == TOP else str(n)
static func title(n: int) -> String: return Loc.t("Endless mode") if n == TOP else Loc.f("Ascension {0}", [n])
