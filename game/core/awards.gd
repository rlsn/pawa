class_name Awards
## The prizes at the end of a run: everybody who is there gets a silly one for what they did more of than was good for them.
## While you play, note() counts. When the run is over (or won), everybody sends their sheet to the others, and every game gives out
## the same prizes from the same sheets, so nobody has to be asked. OverUi shows them.

## id -> [title, what for, icon, what is a lot of it in one run, the least that is worth a prize]
const KINDS := {
	"lava": ["Lava Foot Spa", "Seconds spent standing in lava: {0}", "fire", 6.0, 1.0],
	"aid": ["Human Defibrillator", "Friends danced back to life: {0}", "k_aid", 3.0, 1.0],
	"down": ["Floor Inspector", "Times flat on the floor: {0}", "deaths", 3.0, 2.0],
	"roll": ["Tumbleweed", "Metres rolled while down: {0}", "ball", 25.0, 8.0],
	"fizzle": ["Click, Click, Nothing", "Times out of mana with the trigger pulled: {0}", "omg", 45.0, 12.0],
	"jump": ["Part Kangaroo", "Jumps: {0}", "p_jump", 500.0, 80.0],
	"dash": ["Late for a Meeting", "Dashes: {0}", "p_dash", 200.0, 30.0],
	"run": ["Food Courier", "Metres on foot: {0}. Orders delivered: 0", "p_shoes", 7000.0, 1000.0],
	"swim": ["Escaped Seafood", "Seconds in the water: {0}", "p_fins", 60.0, 15.0],
	"burn": ["Walking Torch", "Seconds on fire: {0}", "m_fire", 25.0, 5.0],
	"tox": ["Eats Anything", "Seconds poisoned: {0}", "t_tox", 25.0, 5.0],
	"hit": ["Human Punching Bag", "Hits taken with the face: {0}", "p_hard", 70.0, 15.0],
	"bolt": ["Chosen by the Sky", "Struck by lightning: {0}", "w_storm", 2.0, 1.0],
	"cold": ["Popsicle", "Seconds frozen stiff: {0}", "w_blizzard", 6.0, 2.0],
	"dodge": ["Greased Eel", "Attacks slipped past: {0}", "grease", 50.0, 10.0],
	"drink": ["Sugar Rush", "Drinks emptied: {0}", "cola", 10.0, 4.0],
	"gacha": ["Just One More", "Gacha pulls: {0}", "glass", 8.0, 3.0],
	"spent": ["Payday Was Yesterday", "Coins spent: {0}", "gold", 2500.0, 500.0],
	"reroll": ["Hard to Please", "Perks sent back: {0}", "rand3", 3.0, 2.0],
	"build": ["Armchair General", "Minutes on the build page: {0}", "legacycode", 480.0, 120.0],
	"chat": ["Live Commentary", "Messages typed in the middle of it: {0}", "gossip", 15.0, 5.0],
	"mark": ["Backseat Driver", "Times pointing at things: {0}", "marker", 15.0, 5.0],
	"prop": ["Demolition Crew", "Innocent objects knocked down: {0}", "boom", 120.0, 20.0],
	"insure": ["Insurance Fraud", "Payouts from Life Insurance: {0}", "bubble", 2.0, 1.0],
	"idle": ["Garden Statue", "Seconds without moving a finger: {0}", "stasis", 300.0, 60.0],
	"alone": ["Single Player", "Seconds far away from everybody: {0}", "w_fog", 240.0, 60.0],
	"grab": ["Light Fingers", "Things picked up before anybody else could: {0}", "steal", 50.0, 12.0],
	"give": ["Generous Soul", "Gifts picked up by friends: {0}", "heart", 5.0, 1.0],
	"bag": ["Never Throws Anything Away", "Things in the bag at the end: {0}", "trash", 40.0, 20.0],
	"metro": ["Commuter", "Metro rides: {0}", "door", 12.0, 4.0],
	"kill": ["Unpaid Overtime", "Monsters defeated: {0}", "kills", 350.0, 40.0],
	"peace": ["Pacifist", "Monsters harmed: only {0}", "k_letter", 60.0, 30.0],      # seconds for each kill
}
const PLAIN := ["Suspiciously Normal", "Nothing to report. HR is thrilled.", "a_uses"]      # for whoever did nothing worth a prize

static var on := not Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--play="))      # playtests want to get on with it. Their own scene turns it on
static var tally := {}         # kind -> how much of it in this run. Saved with the world
static var sheets := {}        # peer id -> [their sheet, when it came]
static var asked_at := -1      # when we handed in ours

static func note(k: String, n := 1.0) -> void: if Game.playing and not Game.practice and not Game.ended: tally[k] = tally.get(k, 0.0) + n
static func load_tally(d) -> void: tally = tidy(d)

static func watch(p: Player, dt: float) -> void:
	## Everything that goes on for a while, once a step.
	var v := Vector2(p.velocity.x, p.velocity.z).length()
	if p.down:
		if v > 0.5: note("roll", v * dt)
		return
	if p.burn > 0.0: note("burn", dt)
	if p.tox > 0.0: note("tox", dt)
	if p.cold > 3.5: note("cold", dt)
	if p.swim: note("swim", dt)
	elif p.is_on_floor() and v > 0.5: note("run", v * dt)
	if Game.ui.build.visible: note("build", dt)
	elif v < 0.3 and p.fire_t > 2.0 and not Game.ui_open and p.is_on_floor(): note("idle", dt)
	if not Game.puppets.is_empty() and Game.puppets.values().all(func(q): return q.got and q.global_position.distance_to(p.global_position) > 80.0): note("alone", dt)

static func sheet() -> Dictionary:
	## How you did, in whole numbers.
	var s := tally.duplicate(); var st: Dictionary = Game.stats
	s.down = st.deaths; s.kill = st.kills; s.reroll = Game.rerolls; s.bag = Game.bag_used(); s.peace = st.time / (st.kills + 1.0) if st.time > 240.0 else 0.0
	return tidy(s, true)
static func tidy(d, whole := false) -> Dictionary:
	## Whatever came from a save or another player, made safe.
	var out := {}; if d is Dictionary: for k in KINDS: var v = d.get(k); if (v is float or v is int) and is_finite(v) and v > 0.0: out[k] = floorf(minf(v, 1e12)) if whole else minf(v, 1e12)
	return out

# ------------------------------------------------------------------ handing in, and giving out
const FRESH := 8000            # a sheet that came this long before ours still belongs to the same end, in ms
const PATIENCE := 2500         # and this long we wait for the others
static func hear(f: int, a: Array) -> void: if not a.is_empty(): sheets[f] = [tidy(a[0], true), Time.get_ticks_msec()]
static func hand_in() -> void: asked_at = Time.get_ticks_msec(); Net.cast_all("prize", [sheet()])
static func _here() -> Dictionary:
	var out := {}; for id in sheets: if (id == Net.my_id or Net.peers.has(id)) and sheets[id][1] >= asked_at - FRESH: out[id] = sheets[id][0]
	return out
static func ready() -> bool:
	var l := _here(); return Net.peers.keys().all(func(id): return l.has(id)) or Time.get_ticks_msec() - asked_at > PATIENCE
static func winners() -> Array:
	## Who gets what, with everything the screen needs, so that it stays complete when somebody leaves. You come last.
	var l := _here(); var got := give(l); var out := []
	for id in got: var me: bool = id == Net.my_id; out.append(got[id].merged({"id": id, "me": me, "name": Game.name_of(id), "color": Game.color if me else int(Net.peers[id].get("color", 0)), "look": Game.look if me else Net.peers[id].get("look", [])}))
	out.sort_custom(func(a, b): return a.id < b.id if a.me == b.me else b.me); return out

static func give(l: Dictionary) -> Dictionary:
	## Sheets by player -> prizes by player. Nobody goes without, and no prize goes out twice. It only depends on the sheets, so it is the same in every game.
	## First come prizes for what somebody did most of all, the most remarkable first. A little luck makes sure that it is not the same three every time.
	var ids := l.keys(); ids.sort(); var luck := hash(ids.map(func(id): return KINDS.keys().map(func(k): return int(l[id].get(k, 0)))))
	var best := []; var rest := []; var out := {}; var gone := {}
	for k in KINDS:
		if k == ("give" if Game.shared_loot else "grab"): continue
		var top: float = ids.reduce(func(m, id): return maxf(m, l[id].get(k, 0.0)), 0.0)
		if k == "give" and top > 0.0:
			var giver: int = ids.filter(func(id): return l[id].get(k, 0.0) == top)[0]
			out[giver] = {"k": k, "n": top}
			continue
		for i in ids.size():
			var v: float = l[ids[i]].get(k, 0.0); if v < KINDS[k][4]: continue
			var rng := RandomNumberGenerator.new(); rng.seed = hash([luck, k, i]); (best if v == top else rest).append([v / KINDS[k][3] * rng.randf_range(0.6, 1.5), ids[i], k])
	for q in [best, rest]:
		q.sort_custom(func(a, b): return a[0] > b[0] if a[0] != b[0] else [a[1], a[2]] < [b[1], b[2]])
		for a in q: if not out.has(a[1]) and not gone.has(a[2]): gone[a[2]] = true; out[a[1]] = {"k": a[2], "n": l[a[1]].get("kill" if a[2] == "peace" else a[2], 0.0)}
	for id in ids: if not out.has(id): out[id] = {"k": "", "n": 0.0}
	return out

static func title(w: Dictionary) -> String: return Loc.t(KINDS[w.k][0] if w.k != "" else PLAIN[0])
static func reason(w: Dictionary) -> String: return Loc.f(KINDS[w.k][1], [Kit.num(floorf(w.n / 60.0) if w.k == "build" else w.n)]) if w.k != "" else Loc.t(PLAIN[1])
static func icon(w: Dictionary) -> String: return KINDS[w.k][2] if w.k != "" else PLAIN[2]
