class_name Guide
## The course on building powers, from the first row to the last trick. It hangs in the museum, and every example can be tried in the practice room.
## The numbers beside the examples come from the same engine as in the editor, so no text here may promise one. tools/bot.gd (scene guide) plays them all.
const LEVELS := ["Basics", "Next steps", "Advanced", "Expert"]
const LEVEL_COLOR := [Kit.MINT, Kit.ICE, Kit.VIO, Kit.HOT]

## An example: row is what is in it, pot the potential it sits on ("s" or kind and rarity) and at what stands there: "one" dummy, "five" of them, "near" and "near5" within
## arm's reach, "none", or a monster, three of them. right is a row for the other power. up: it has to beat the example before it. wrong: a mistake, on purpose. edit: opens the editor.
const LESSONS := [
	{"id": "row", "lv": 0, "n": "A power is a row of modules", "t": "Hold the mouse button and your power plays its row from left to right, one shot at a time. At the end it recharges and starts over. The potential it sits on decides how many slots there are, how long you wait and how much mana you have.", "ex": [
		{"n": "Two sparks", "d": "Two casts, then a short recharge.", "pot": "s", "row": "spark spark"},
		{"n": "Three kinds of shots", "d": "Each shot takes its own turn, in the order of the row.", "pot": "s", "row": "spark frost nail"}]},
	{"id": "mods", "lv": 0, "n": "Modifiers go in front", "t": "A modifier changes every shot to its right in the same cast. It takes no turn of its own. With no shot to its right, it is left out.", "ex": [
		{"n": "Behind the shot", "d": "Protein Shake has nothing to its right, so it does nothing.", "pot": "s", "row": "spark dmg", "wrong": true},
		{"n": "In front of the shot", "d": "The same two modules, the other way round.", "pot": "s", "row": "dmg spark", "up": true}]},
	{"id": "multi", "lv": 0, "n": "Several shots in one cast", "t": "One cast plays one group: a shot with the modifiers in front of it. Double Cast plays two groups at once. They share one cast delay, and a modifier in the first group reaches the second one as well.", "ex": [
		{"n": "One modifier, one shot", "d": "The second spark is a cast of its own, so it stays plain.", "pot": "s", "row": "dmg spark spark"},
		{"n": "One modifier, two shots", "d": "Both sparks fly in the same cast, and both are stronger.", "pot": "s", "row": "x2 dmg spark spark", "up": true},
		{"n": "One modifier, three shots", "d": "The more shots share a modifier, the more it is worth.", "pot": "s", "row": "dmg x3 spark spark spark", "up": true}]},
	{"id": "time", "lv": 0, "n": "The two waits", "t": "After every cast comes the cast delay, and at the end of the row the recharge. Heavy shots make them longer, some modules make them shorter. A power that waits less fires more often, and that is worth as much as damage.", "ex": [
		{"n": "Mostly waiting", "d": "One shot, and then the whole recharge again.", "pot": "s", "row": "spark"},
		{"n": "Less cast delay", "d": "Business Cards take time off the delay after each of them.", "pot": "s", "row": "card card spark", "up": true},
		{"n": "Less recharge", "d": "A Stapler hits weakly and only from close by, but it takes most of the recharge away.", "pot": "s", "row": "stapler spark", "at": "near"}]},
	{"id": "mana", "lv": 0, "n": "Mana is your budget", "t": "Modules cost mana, and it comes back all the time. A module and everything it leads to are paid together. When there is not enough, the power waits until it can pay for the whole next cast. Leave a power alone for a second and its mana returns twice as fast.", "ex": [
		{"n": "Too expensive", "d": "Strong for a few seconds. Then it waits for mana again and again.", "pot": "s", "row": "pulse pulse pulse", "wrong": true},
		{"n": "Paid for", "d": "Second Wind puts mana back in every round, so there is nothing to wait for.", "pot": "s", "row": "mana pulse pulse pulse", "up": true}]},
	{"id": "editor", "lv": 0, "n": "Let the editor help you", "t": "The editor plays your row by the real rules. Rest the mouse on a power to watch one round. Point at a module, and arrows show what it changes. A mark on a module means that something is wrong with it. The big number is your damage per second on one target, and H takes it apart: damage, time and mana of every module.", "ex": [
		{"n": "Repair this row", "d": "Four good modules in a bad order. Drag them until everything works and one Protein Shake is in both sparks.", "pot": "s", "row": "spark dmg spark x2", "wrong": true, "edit": true}]},

	{"id": "pot", "lv": 1, "n": "A potential that fits the row", "t": "Rapid and Restless potentials suit many cheap shots. Patient and Deep ones pay for heavy casts, and Vast ones hold long rows. One that shuffles is stronger for its rarity, but plays the row in a random order. Keep such a row simple.", "ex": [
		{"n": "Cheap shots, Patient potential", "d": "Most of the time goes by with waiting.", "pot": [1, 2], "row": "dmg card nail nail", "wrong": true},
		{"n": "Cheap shots, Rapid potential", "d": "The same row with hardly any wait between the shots.", "pot": [0, 2], "row": "dmg card nail nail", "up": true},
		{"n": "Heavy cast, Patient potential", "d": "One big cast hardly notices the wait. A Rapid potential has too little mana for this row.", "pot": [1, 2], "row": "dmg2 glass crit2 critx dup3 fire_t boom", "up": true}]},
	{"id": "add", "lv": 1, "n": "Add first, then multiply", "t": "Flat damage, like Creatine, goes on top of every hit, so it is worth most on shots with many pellets. Percentages, like Blood Drive, then multiply the sum. Among themselves percentages only add up. So mix both kinds instead of piling up one.", "ex": [
		{"n": "Flat damage on one big hit", "d": "The javelin hits hard already, so the bonus is a small part of it.", "pot": [6, 2], "row": "dmg2 sign"},
		{"n": "Flat damage on six pellets", "d": "A weaker shot, but every pellet takes a share of the bonus.", "pot": [6, 2], "row": "dmg2 buck", "up": true},
		{"n": "Flat damage, then a percentage", "d": "Blood Drive multiplies the pellets and both bonuses together.", "pot": [6, 2], "row": "dmg2 dmg2 steal buck", "up": true}]},
	{"id": "land", "lv": 1, "n": "Shots that arrive", "t": "Damage only counts when it lands. Homing Instinct bends the path, House Call starts a shot right in front of a monster, and fast shots are easier to aim. Slow and heavy shots gain the most from it.", "ex": [
		{"n": "Homing", "d": "Aim somewhere near it. The sparks do the rest.", "pot": "s", "row": "home x2 spark spark", "at": "wasp"},
		{"n": "Right in front of it", "d": "A javelin is hard to land on something that flies. Not like this.", "pot": [6, 2], "row": "call sign", "at": "wasp"}]},
	{"id": "crowd", "lv": 1, "n": "One target or a crowd", "t": "Needlepoint goes through monsters that stand in a line, Word of Mouth jumps from one to the next, and blasts reach everybody close by. Against a single boss the first two add nothing. You have two powers, so build one for each.", "ex": [
		{"n": "A plain shot", "d": "It stops at the first one it hits.", "pot": [6, 2], "row": "pulse", "at": "five"},
		{"n": "Through the line", "d": "It goes on through three more, if they stand behind each other.", "pot": [6, 2], "row": "pierce pulse", "at": "five", "up": true},
		{"n": "From one to the next", "d": "It needs no line, and every hit is a full one.", "pot": [6, 2], "row": "hop pulse", "at": "five", "up": true}]},
	{"id": "trig", "lv": 1, "n": "Triggers", "t": "A shot with a trigger carries the next group and casts it where it hits. That group adds no cast delay. What stands in front of the trigger changes the carrier, what stands behind it changes the load.", "ex": [
		{"n": "Damage for the carrier", "d": "Creatine goes to the little spark, and only one of them feels it.", "pot": [6, 2], "row": "dmg2 spark_t boom", "at": "five"},
		{"n": "Damage for the load", "d": "Now the blast has it, and everybody in the blast takes more.", "pot": [6, 2], "row": "spark_t dmg2 boom", "at": "five", "up": true}]},
	{"id": "elem", "lv": 1, "n": "Elements that work together", "t": "Shock jumps on from wet targets. Ice freezes wet ones sooner, and what is frozen takes more damage. Oil makes a fire burn much harder. Water puts fire out, so keep those two apart. The editor counts only a part of this. The practice room measures all of it.", "ex": [
		{"n": "Water, then shock", "d": "Dry Humour always crits what is already wet.", "pot": [6, 2], "row": "water critwet zap", "at": "five"},
		{"n": "Ice, then a hard hit", "d": "Cold Case always crits what is already chilled. Keep going and it freezes.", "pot": [6, 2], "row": "frost critice pulse"},
		{"n": "Oil, then fire", "d": "Watch how hard they burn afterwards.", "pot": [6, 2], "row": "oil fire", "at": "five"}]},
	{"id": "melee", "lv": 1, "n": "Close combat", "t": "Swings hit hard for their mana and have no recoil. Aim at somebody up to 3 m out of reach, and the swing takes you there. A hit breaks off what most monsters are doing, and for a moment you take 30% less damage. Elbow Grease gives mana back, and Punch Card gets better with every hit. Modifiers about flying do nothing for a swing.", "ex": [
		{"n": "Quick jabs", "d": "Cheap and fast, right in front of you.", "pot": [6, 2], "row": "dmg2 jab", "at": "near"},
		{"n": "Close is good", "d": "In Your Face costs little, and a swing is always close enough.", "pot": [6, 2], "row": "near dmg2 jab", "at": "near", "up": true},
		{"n": "In the middle of them", "d": "Walk in between them. The chair hits everybody around you four times.", "pot": [6, 2], "row": "reach near dmg2 chair", "at": "near5", "up": true}]},

	{"id": "crit", "lv": 2, "n": "Critical hits", "t": "A critical hit does double damage. Chance from all modules adds up, and beyond 100% crits hit harder still. Overkill doubles a crit once more. It is worth little alone and a lot once you crit often.", "ex": [
		{"n": "Overkill alone", "d": "There is hardly ever a crit for it to improve.", "pot": [6, 3], "row": "dmg2 critx pulse"},
		{"n": "Chance alone", "d": "Better: now many shots crit.", "pot": [6, 3], "row": "dmg2 crit2 pulse", "up": true},
		{"n": "Both together", "d": "Each of them makes the other one worth more.", "pot": [6, 3], "row": "dmg2 crit2 critx pulse", "up": true}]},
	{"id": "loads", "lv": 2, "n": "Bigger loads", "t": "A trigger casts its load at everything the carrier hits. So a carrier that hits several monsters brings the load to each of them. And a load can be a whole multicast, with modifiers that all of it shares.", "ex": [
		{"n": "One blast", "d": "The spark stops at the first one.", "pot": [6, 3], "row": "spark_t boom", "at": "five"},
		{"n": "Two blasts, one modifier", "d": "Creatine is in both of them. Second Wind helps to pay for it.", "pot": [6, 3], "row": "mana spark_t dmg2 x2 boom brim", "at": "five", "up": true},
		{"n": "A blast for each of them", "d": "Word of Mouth sends the spark on, and it brings a blast everywhere.", "pot": [6, 3], "row": "hop spark_t boom", "at": "five", "up": true}]},
	{"id": "delay", "lv": 2, "n": "Make the wait disappear", "t": "Everything in one cast shares one delay. So put slow shots together in a single cast, and then take that delay away. This is worth the most on a potential that waits long. From here on, mana is the limit.", "ex": [
		{"n": "One after the other", "d": "Two heavy javelins, and a long wait after each.", "pot": [1, 3], "row": "sign sign"},
		{"n": "No Small Talk", "d": "Both at once, and no delay at all afterwards.", "pot": [1, 3], "row": "nowait x2 sign sign", "up": true},
		{"n": "The Chainsaw trick", "d": "Out here it cuts nobody. It is only in the cast for the time it takes off.", "pot": [1, 3], "row": "x2 saw0 sign", "up": true}]},
	{"id": "copy", "lv": 2, "n": "Copies", "t": "Copy-Paste, Reply All and the like play the next module several times for the mana and time of one. Copied shots are a bit weaker each, but do more in all. So copy what is expensive: a heavy shot, or a trigger with all it carries.", "ex": [
		{"n": "A cheap shot", "d": "It works, but the copier costs more mana than the shot.", "pot": [6, 3], "row": "dup3 pulse"},
		{"n": "A heavy shot", "d": "Three rockets for the mana and time of one.", "pot": [6, 3], "row": "dup3 rocket", "up": true},
		{"n": "A trigger", "d": "Three sparks, and each of them brings its blast.", "pot": [6, 3], "row": "dup3 spark_t boom", "up": true}]},
	{"id": "cond", "lv": 2, "n": "Conditions", "t": "An If lets the next group play only when something is true. With Otherwise and End If there are two powers in one row: one for a crowd and one for a single enemy. What is left out costs no mana and no time.", "ex": [
		{"n": "Against one target", "d": "You are not surrounded, so what follows Otherwise plays.", "pot": [6, 3], "row": "if_mob hop spark_t boom if_else dmg2 dup3 pulse if_end"},
		{"n": "Against five", "d": "The same row. There are three or more, so now it is blasts that jump.", "pot": [6, 3], "row": "if_mob hop spark_t boom if_else dmg2 dup3 pulse if_end", "at": "five", "up": true},
		{"n": "Every other time", "d": "The rockets skip every second round, and the mana lasts.", "pot": [6, 3], "row": "if_alt dup3 rocket pulse"}]},
	{"id": "move", "lv": 2, "n": "Powers that move you", "t": "Not every power has to hurt. Recoil pushes you away from where you aim, and with enough of it you fly. Teleports, Updraft and Closing Argument move you as well. A small potential is enough for any of them.", "ex": [
		{"n": "Fly on recoil", "d": "Look straight down and hold the button.", "pot": "s", "row": "rc_up rc_up buck", "at": "none"},
		{"n": "Teleport", "d": "You end up where the bolt does. Tailwind takes you further.", "pot": "s", "row": "fast tele", "at": "none"},
		{"n": "Updraft", "d": "Throws you up. Good for getting onto a roof.", "pot": "s", "row": "lift", "at": "none"}]},

	{"id": "hide", "lv": 3, "n": "Hide a slow shot", "t": "What a trigger sets off adds no cast delay, however slow it is. Last Words sets off its load when the shot is gone, and Instant Regret ends that shot almost at once. Together they fire any load right out of your hands, without its delay.", "ex": [
		{"n": "The usual way", "d": "After every blast of pellets you wait for the next.", "pot": [6, 3], "row": "dmg2 buck", "at": "near"},
		{"n": "Out of a spark", "d": "The same pellets. Only the short delay of the spark is left.", "pot": [6, 3], "row": "add_d nolla spark dmg2 buck", "at": "near", "up": true}]},
	{"id": "drip", "lv": 3, "n": "Loads again and again", "t": "Breadcrumbs sets off the load over and over while the shot flies, each time at about a third of its damage. A quick shot is gone too soon for that. Take one that is slow, or that stays near the target.", "ex": [
		{"n": "A quick carrier", "d": "It arrives before much has happened.", "pot": [6, 3], "row": "add_drip pulse boom", "at": "five"},
		{"n": "A slow carrier", "d": "The cat walks through them and leaves a row of blasts.", "pot": [6, 3], "row": "add_drip cat dmg2 boom", "at": "five", "up": true}]},
	{"id": "works", "lv": 3, "n": "Modifiers that count twice", "t": "The Works copies every modifier of the row onto the next group. Put it in front of them, and they count twice: once as a copy and once by themselves. The more strong modifiers the row has, the more this is worth.", "ex": [
		{"n": "Counted once", "d": "Three good modifiers on one shot.", "pot": [6, 4], "row": "dmg2 crit2 steal pulse"},
		{"n": "Counted twice", "d": "One more module, and all three are in there two times.", "pot": [6, 4], "row": "mu dmg2 crit2 steal pulse", "up": true},
		{"n": "And copied", "d": "Copy-Paste in front makes two of these shots.", "pot": [6, 4], "row": "dup2 mu dmg2 crit2 steal pulse", "up": true}]},
	{"id": "loop", "lv": 3, "n": "Rows that never end", "t": "Refresh puts every module back and starts the row over without the recharge. A Revolving Door lets a multicast at the end of the row go on from the start, so it never comes up short. Both spend mana faster, so watch it.", "ex": [
		{"n": "With the recharge", "d": "On a Vast potential it is long.", "pot": [4, 3], "row": "fire fire"},
		{"n": "Without it", "d": "Triple Cast fires both and plays Refresh in the same cast.", "pot": [4, 3], "row": "x3 fire fire refresh", "up": true},
		{"n": "Round and round", "d": "Only one shot is left for Triple Cast. It takes two more groups from the start of the row.", "pot": [6, 3], "row": "dmg2 pulse pulse x3 nail p_loop"}]},
	{"id": "two", "lv": 3, "n": "Two powers, one plan", "t": "Monsters do not care which power made them wet, cold or weak. Let one power prepare and the other one collect. Neighbour's Wi-Fi and Cross-Promotion go further and play modules out of your other power.", "ex": [
		{"n": "Soak, then strike", "d": "Fire the right one once, then hold the left one. Everything wet takes a crit.", "pot": [6, 3], "row": "dmg2 critwet critx zap", "right": "water", "at": "five"},
		{"n": "Open, then finish", "d": "The Letter Opener on the right makes them take more damage for a while. Then hold the left one.", "pot": [6, 3], "row": "dmg2 crit2 critx pulse", "right": "opener", "at": "near"}]},
	{"id": "all", "lv": 3, "n": "From an idea to a power", "t": "Start with a shot and what it should be good at. Give it flat damage, then a percentage, then crit. Copy it once it is expensive enough. Then look at mana: when some is always left over, shorten the wait, and when it runs dry, take something out. Change one thing at a time and watch the number.", "ex": [
		{"n": "The shot", "d": "A rocket: slow, heavy, and good against a group too.", "pot": [1, 4], "row": "rocket"},
		{"n": "Damage of every kind", "d": "Flat, a percentage, chance, Overkill. Each multiplies the others.", "pot": [1, 4], "row": "dmg2 steal crit2 critx rocket", "up": true},
		{"n": "Everything at once", "d": "The Works counts all of it twice, and Copy-Paste makes two of it.", "pot": [1, 4], "row": "dup2 mu dmg2 steal crit2 critx rocket", "up": true}]},
]

static func lesson(id: String) -> Dictionary:
	for l in LESSONS: if l.id == id: return l
	return LESSONS[0]
static func example(key: String) -> Dictionary: return lesson(key.get_slice(":", 0)).ex[int(key.get_slice(":", 1))]      # "mods:1"

static func many(e: Dictionary) -> bool: return e.get("at", "one") in ["five", "near5"]
static func potential(e: Dictionary) -> Dictionary: return Mods.starter_potential(Mods.LATENT) if e.pot is String else Mods.pot_base(e.pot[0], e.pot[1])

static var _made := {}
static func powers(key: String) -> Array:
	## The powers of an example: one, or two when the right one has a part in it. Kept, because working out their numbers takes a moment.
	if _made.has(key): return _made[key]
	var e := example(key); var out := []
	for r in ["row", "right"]: if e.has(r): out.append(Power.new(potential(e), Array(e[r].split(" "))))
	if many(e): for p in out: for s in p.slots: if s == "if_mob": p.live = {"mob": true}; p.cond.mob = true
	_made[key] = out; return out

static func worth(key: String) -> float:
	## Damage per second against what stands there.
	var s: Dictionary = powers(key)[0].sustained(); return s.pack if many(example(key)) else s.dmg

static func set_up(key: String) -> void:
	## Puts an example into your hands and something to hit in front of you.
	var e := example(key); var rows := [e.row, e.get("right", "")]
	for i in 2: if rows[i] != "": Game.powers[i].set_pot(potential(e)); Game.powers[i].set_slots(Array(rows[i].split(" "))); Game.powers[i].mana = Game.powers[i].pot.mana
	Game.touch(); Weather.I.set_all("clear"); var at: String = e.get("at", "one")      # the numbers are for clear skies
	match at:
		"none": Game.clear_targets()
		"one": Game.target_group(1)
		"five": Game.target_group()
		"near": Game.target_group(1, 2.4)
		"near5": Game.target_group(5, 2.4)
		_:
			Game.clear_targets(); var f := Game.player.aim_flat(); var r := f.cross(Vector3.UP).normalized()
			for k in 3: var p := Game.player.global_position + f * (Power.RANGE + k * 2.0) + r * (k - 1) * 4.0; p.y = World.I.height(p.x, p.z, p.y) + (3.0 if EnemyDB.E[at].ai == "fly" else 0.0); Enemies.I.spawn(at, p, 1.5)
	Game.lesson = e
