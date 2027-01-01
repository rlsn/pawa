class_name MateTalk
extends Node
## What an AI teammate says, how it moves while it says it, and what it wears, so that nobody takes it for a human or a monster.
## The host decides that something is said and which line it is: say(). Everybody reads it in their own language: show(). One of these hangs on every Mate, see of().
## It speaks when it matters: orders are always answered, a fight is no time for small talk, and nothing is said twice in a row. All of that is in Manners.

# ------------------------------------------------------------------ who it is
const NAMES := ["Beepo", "Toasty", "Fusebox"]      # nobody is called that by default, unlike the names in Ui.go
const COLOR := 9               # of its trims and its dot on the map, see Game.HERO_COLORS
const LOOK := [8, 11, 17, 0, 1, 9, 0, 0, 3, 0]      # a spacesuit, no hair and a TV aerial. The paint, the screen in its face and the battery on its back come from suit()
const TINT := Color("a8e05a")  # Game.HERO_COLORS[COLOR]
const CHARGE := 4              # bars on that battery. They are its health

# ------------------------------------------------------------------ what it says
## {0} is whoever or whatever it is about. A line without it is for when nobody said. Lines that share a key mean the same, any of them will do.
const LINES := {
	"hello": ["Beep! Reporting for fun.", "You called? I was charging.", "Fully charged. Mostly."],
	"bye": ["Bye! Back to my charger.", "Call me when it gets fun!"],
	"bye_full": ["A real human! Take my seat.", "Full house! I'll wait outside."],      # it makes room for somebody who joins
	"ack_follow": ["Right behind you!", "Glued to you.", "Lead the way!"],
	"ack_attack": ["That one? With pleasure.", "Target locked. Beep.", "Oh, it's toast."],
	"ack_goto": ["On my way!", "There? There.", "Recalculating route."],
	"ack_hold": ["Not moving an inch.", "This spot is mine now.", "Statue mode: on."],
	"ack_rescue": ["Hang on, I'm coming!", "Wee-oo, wee-oo!", "Don't go into the light!"],
	"ack_cover": ["I've got your back.", "Hiding behind me? Smart."],
	"ack_retreat": ["Bravely running away!", "Nope, nope, nope.", "Legs, do your thing!"],
	"ack_free": ["Freedom! Beep!", "I'll improvise.", "No plan? My favourite."],
	"ack_boss": ["To the boss! You start it.", "I'll warm up. You press it.", "After you. I insist."],
	"done_follow": ["Caught up!", "Miss me?"],
	"done_attack": ["Done. Next!", "Told you. Toast.", "All swept up."],
	"done_goto": ["I'm here. Nice view.", "You have arrived.", "Here! Now what?"],
	"done_hold": ["Nobody got past me.", "Is my shift over?"],
	"done_rescue": ["Good as new!", "No charge. Get it?", "Up you get!"],
	"done_retreat": ["Phew. Safe.", "All part of the plan."],
	"done_free": ["That was fun. What now?", "All sorted. Mostly."],
	"done_boss": ["In position. Your button.", "Ready. My knees rattle."],
	"cant": ["No can do: {0}.", "Sorry, {0}.", "Beep, error: {0}."],      # a reason is the rest of a sentence, see MateMind.WHY
	"cant_follow": ["I can't get to you!", "Wait! I'm stuck!"],
	"cant_attack": ["I can't reach that one.", "Which one? I see nothing."],
	"cant_goto": ["There's no way over there.", "My legs say no."],
	"cant_hold": ["I can't stay here!", "This is a terrible spot!"],
	"cant_rescue": ["I can't get to you yet!", "So close, so far!"],
	"cant_retreat": ["I'm surrounded!", "Which way is out?"],
	"cant_free": ["I have no ideas at all.", "Beep? Does not compute."],
	"cant_boss": ["No boss to fight here.", "Somebody moved the boss!"],
	"elite": ["Fancy one: {0}!", "Careful, {0}!", "{0}! The loot's all yours."],
	"elite_down": ["Not so fancy now.", "Loot's yours. I eat volts."],
	"low": ["{0}, drink something!", "{0}, you're leaking!", "{0}, get behind me!"],
	"help": ["Got you, {0}!", "{0}, follow the beat!", "I'm dancing as fast as I can!"],
	"down": ["Low battery...", "Tell my toaster I tried...", "I meant to lie down..."],
	"saved": ["Rebooted! Thanks, {0}!", "{0}, you're my favourite!", "And I'm back!"],
	"boss": ["That's a big one.", "{0}? I read the reviews.", "Deep breath. Oh. No lungs."],
	"win": ["We did it! Beep beep!", "Easy. My fan is screaming.", "{0}: one star."],
	"grown": ["Upgrade installed!", "New parts! Feel the hum.", "I got smarter. Ask me why."],
	"hurt": ["I just polished that!", "Smoke! That's my smoke!"],
	"dance": ["My jam!", "Dance.exe is running!", "Watch these hinges!"],
	"hi": ["Hi! Hi! Hi!", "I saw that wave!"],
	"bow": ["Rise, loyal human.", "Finally, some respect."],
	"bored": ["Did you freeze? I do that.", "Hello? Beep?"],
	"rain": ["I'm waterproof. I think.", "Rust is just a tan."],
	"night": ["Night mode: on.", "My face is the torch."],
	"chat": ["Do monsters get weekends?", "I counted the trees. Twice.", "Is this a quest or a walk?", "My hat gets nine channels.", "I'm 40% enthusiasm.", "If lost, return to charger.",
		"What does lunch feel like?", "You walk very well.", "I'd blink, but it's extra.", "I named every pebble here."],
}
## What it does with its body meanwhile, see Emote.LIST. Shooting comes first, so in a fight only the words are left.
const MOVES := {"hello": 6, "bye": 6, "bye_full": 6, "ack_follow": 6, "ack_goto": 6, "ack_hold": 6, "ack_rescue": 6, "ack_cover": 6, "ack_retreat": 6, "ack_free": 5, "ack_attack": 4, "ack_boss": 4, "win": 5, "hi": 6, "bow": 7, "saved": 6}

# ------------------------------------------------------------------ when it says it
class Manners extends RefCounted:
	## Whether this is the moment, and which line it gets. It knows nothing of the game, so that a test can run through an hour of it.
	const WORTH := {"ack": 5, "cant": 5, "bye": 5, "done": 4, "down": 4, "saved": 4, "low": 3, "help": 3, "elite": 2, "elite_down": 1, "boss": 2, "win": 2, "hello": 2}      # everything else is 1, and small talk 0
	const IDLE := ["chat", "bored", "rain", "night"]
	const AGAIN := {"ack": 2.5, "done": 3.0, "cant": 3.0, "bye": 0.0, "down": 5.0, "saved": 3.0, "low": 25.0, "help": 6.0, "elite": 20.0, "elite_down": 30.0, "boss": 60.0, "win": 10.0, "hurt": 40.0, "grown": 20.0, "dance": 20.0, "hi": 8.0, "bow": 8.0}      # seconds before the same thing may be said again
	const SAME := {"helped": "done_rescue"}      # two ways to hear of one thing
	const GAP := 4.0; const GAP_FIGHT := 8.0; const GAP_URGENT := 1.0      # silence after a line, for whatever is not about an order
	const FLOOD := 3; const FLOOD_T := 6.0      # that many orders are answered in words. Whoever keeps pressing only gets a nod
	var last := {}                 # key -> when
	var bag := {}                  # key -> what has not been said yet
	var till := -99.0              # when the line on screen is over
	var worth := -1                # and how much it was worth
	var acks: Array = []
	var rng := RandomNumberGenerator.new()

	static func value(key: String) -> int: return 0 if key in IDLE else WORTH.get(key, WORTH.get(key.get_slice("_", 0), 1))
	func may(key: String, now: float, fight: bool) -> bool:
		var w := value(key)
		if now - last.get(key, -999.0) < AGAIN.get(key, AGAIN.get(key.get_slice("_", 0), 60.0)): return false
		if key.begins_with("ack_"): acks = acks.filter(func(t): return now - t < FLOOD_T); return acks.size() < FLOOD
		if w >= 4: return true      # it answers you, or something has happened to it
		if fight and w < 2 or now < till and w <= worth: return false
		return w == 3 and now < till or now - till >= (GAP_URGENT if w == 3 else GAP_FIGHT if fight else GAP)
	func pick(key: String, ok: Array) -> int:
		## One of these lines, and all of them before one comes again. Never the same twice in a row.
		var b: Array = bag.get(key, []).filter(func(i): return i in ok); if b.is_empty(): b = ok.duplicate()
		var new: Array = b.filter(func(i): return i != bag.get(key + "!", -1)); if new.is_empty(): new = b
		var i: int = new[rng.randi() % new.size()]; b.erase(i); bag[key] = b; bag[key + "!"] = i; return i
	func said(key: String, now: float, long: float) -> void:
		last[key] = now; till = now + long; worth = value(key); if key.begins_with("ack_"): acks.append(now)

static func lines(key: String, n: int) -> Array:
	## [the key they are filed under, which of them fit]. With a reason, every "I can't" is the same few words in front of it.
	if key.begins_with("cant_") and n > 0: key = "cant"
	var l: Array = LINES.get(key, []); return [key, range(l.size()).filter(func(i): return n > 0 or not l[i].contains("{0}"))]
static func long(t: String) -> float:
	## Seconds it takes to read. A Chinese or Japanese sign says as much as two or three letters.
	var s := 1.5; for c in t: s += 0.12 if c.unicode_at(0) >= 0x2E80 else 0.05
	return clampf(s, 1.9, 4.6)

# ------------------------------------------------------------------ saying it
var m: Node3D                  # the Mate it belongs to
var manners := Manners.new()
var text := ""; var left := 0.0; var age := 0.0      # what stands over its head on this screen
var aside := false             # or under its card, because there is something else to read up there, see MateUi.heard
var fight_t := 99.0            # since there was a fight
var light := false             # what it says can wait, see tells
var hush_t := 0.0              # since somebody of the story spoke, see Story
var _t := 0.0; var _due := 0.0

static func of(who: Node3D) -> MateTalk:
	var t: MateTalk = who.get_node_or_null("Talk"); if t: return t
	t = MateTalk.new(); t.name = "Talk"; t.m = who; t.manners.rng.randomize(); t._chat = randf_range(50.0, 90.0); who.add_child(t); if who.rig: suit(who.rig)
	return t

static func say(who: Node3D, key: String, args := []) -> bool:
	## Returns whether it did.
	if not Net.is_host or not is_instance_valid(who): return false
	key = Manners.SAME.get(key, key); var me := of(who); if me.hush_t > 0.0 and not tells(key): return false
	var file := "ack_cover" if key == "ack_rescue" and not Game.players().any(func(p): return p.down) else key; var ls := lines(file, args.size())
	var act: int = MOVES.get(file, -1) if not who.down else -1; var talks: bool = not ls[1].is_empty() and me.manners.may(key, me._t, me.fight_t < 5.0)
	if not talks and not is_answer(key): return false      # an answer goes out in any case: the ring shows it as well, see Comm.answer
	var i := -1; if talks: i = me.manners.pick(ls[0], ls[1]); me.manners.said(key, me._t, long(LINES[ls[0]][i]))
	if act >= 0: me._own = -1
	Net.cast_all("matesay", [who.pid, key, [ls[0], i, act] + args]); return talks
static func tells(key: String) -> bool: return Manners.value(key) >= 3 or is_answer(key)      # worth saying while somebody of the story is talking: an answer, a call for help, or that it is down
static func is_answer(key: String) -> bool: return key.get_slice("_", 0) in ["ack", "done", "cant"]
static func _move(who: Node3D, act: int) -> void: Net.cast_all("matesay", [who.pid, "", ["", -1, act]])      # without a word. -1 ends whatever it was doing

static func show(who: Node3D, key: String, a: Array) -> void:
	## a: [what the line is filed under in LINES, which one or -1 for none, which move or -1 for none, whatever goes into the line...]
	if a.size() < 3 or a.size() > 8 or not a[0] is String or not a[1] is int or not a[2] is int: return
	Comm.answer(who, key, a.slice(3)); var me := of(who); if a[2] >= 0 and a[2] < Emote.LIST.size() and not who.down: who.rig.act = a[2]; who.rig.act_t = 0.0
	elif key == "": who.rig.act = -1
	var l: Array = LINES.get(a[0], []); if a[1] < 0 or a[1] >= l.size() or not Game.settings.mate_talk or Game.ui.talk.busy() and not tells(key): return
	var t := Loc.f(l[a[1]], a.slice(3).map(_word)); var pip := 1.55 + 0.12 * (posmod(who.pid, 5))
	var at: Vector3 = who.center(); for i in 2: Game.later(i * 0.09, func(): Sfx.at("slot", at, -17.0, pip * (1.0 if i == 0 else randf_range(1.1, 1.35))))
	if key.begins_with("bye"): Fx.word(who.center() + Vector3.UP * 1.4, t, TINT.lightened(0.3), true, 2.4); return      # it is gone in a moment, and its bubble with it
	me.text = t; me.left = long(t); me.age = 0.0; me.aside = false; me.light = not tells(key); Game.ui.want_names(t)

static func _word(a) -> String:
	## A player's name stays as it is. Everything else is English and gets translated on this side: a boss, a reason, or {"eid"} for a monster.
	if a is Dictionary: var e: Enemy = Enemies.I.by_id.get(a.get("eid", 0)); return e.title() if e else "..."
	var s := str(a).left(120); return s if Game.players().any(func(p): return _name(p) == s) or not Loc.dict.has(s) else Loc.t(s)
static func _name(p: Node3D) -> String: return Game.name_of(p.pid) if not p.pid < 0 else p.pname

# ------------------------------------------------------------------ what it notices
var _chat := 60.0              # seconds until the next small talk
var _still := 0.0              # how long whoever it follows has not moved
var _own := -1                 # the dance it has joined
var _met := {}                 # elites it has pointed at
var _fancy := 0; var _fancy_t := 0.0; var _fancy_hp := 1.0
var _low := {}; var _was := {"down": false, "hurt": false, "help": null, "by": ""}
var _boss: Enemy; var _boss_t := 0.0
var _soon: Array = []          # [when, what]: it takes a moment before it says something. Gone together with it, unlike Game.later
var _acts := {}                # what everybody was doing for fun when we last looked

func _process(dt: float) -> void:
	_t += dt; age += dt; left = maxf(left - dt, 0.0); fight_t += dt; hush_t = maxf(hush_t - dt, 0.0)
	if Game.ui.talk.busy(): hush_t = 1.5; if light: left = minf(left, 0.25)      # it stops in the middle of its small talk
	for q in _soon.filter(func(l): return l[0] <= _t): _soon.erase(q); q[1].call()
	_due -= dt; if _due > 0.0: return
	var d := 0.25 - _due; _due = 0.25; _charge()
	if Net.is_host and Game.playing and Game.player: _look(d)

func _look(d: float) -> void:
	_foes(); _pals(); _self(); _bosses(d)
	if fight_t > 1.5 and not m.down: _fun()
	_small(d)

func _foes() -> void:
	for e: Enemy in Enemies.I.units:
		if e.dead or e.is_dummy(): continue
		var o := e.global_position.distance_to(m.global_position); if o > 45.0: continue
		if e.target != null and o < 32.0: fight_t = 0.0
		if e.elite >= 0 and not _met.has(e.eid) and o < 38.0 and not m.down: _met[e.eid] = true; _fancy = e.eid; _fancy_t = _t; say(m, "elite", [{"eid": e.eid}])
	if m.rig.busy: fight_t = 0.0
	if _fancy == 0: return
	var f: Enemy = Enemies.I.by_id.get(_fancy)
	if f and not f.dead: _fancy_hp = f.hpf; return
	_fancy = 0; if (f or _fancy_hp < 0.3) and _t - _fancy_t < 60.0 and not m.down: _soon.append([_t + 4.5, say.bind(m, "elite_down")])      # and not because everybody went away

func _pals() -> void:
	for p in Game.players():
		var low: bool = not p.down and p.hp < p.max_hp * 0.3 and p.global_position.distance_to(m.global_position) < 60.0
		if low and not _low.get(p.pid, false) and not m.down: say(m, "low", [_name(p)])
		_low[p.pid] = low or _low.get(p.pid, false) and p.hp < p.max_hp * 0.55 and not p.down      # not again for every hit around that line

func _self() -> void:
	var pal: Node3D = Rescue.target(m) if m.help_t > 0.15 and not m.down else null
	if pal and pal != _was.help: say(m, "help", [_name(pal)])
	if pal == null and _was.help != null: if is_instance_valid(_was.help) and not _was.help.down and not m.down: say(m, "helped")
	_was.help = pal
	if m.down:
		var h := Rescue.helper(m); if h: _was.by = _name(h)
		if not _was.down: _was.by = ""; _own = -1; say(m, "down")
	elif _was.down: say(m, "saved", [_was.by] if _was.by != "" else [])
	_was.down = m.down
	var bad: bool = not m.down and m.hp < m.max_hp * 0.35; if bad and not _was.hurt: say(m, "hurt")
	_was.hurt = bad or _was.hurt and m.hp < m.max_hp * 0.6

func _bosses(d: float) -> void:
	var b: Enemy = Game.boss if is_instance_valid(Game.boss) else null
	if b and b != _boss: _boss = b; _boss_t = 0.0
	if b == null: if _boss_t > 0.0: _boss_t = 0.0; if _boss_hp <= 0.02 and not m.down: _soon.append([_t + 1.5, say.bind(m, "win", [_boss_n])])
	if b == null: _boss = null; return
	var t := _boss_t; _boss_t += d; _boss_hp = 0.0 if b.dead else b.hpf; _boss_n = Geo.BOSS_NAME.get(b.type.trim_prefix("boss:"), "")
	if t < 5.2 and _boss_t >= 5.2 and b.hpf > 0.05 and not m.down: say(m, "boss", [_boss_n])      # after its entrance
var _boss_hp := 1.0; var _boss_n := ""

func _fun() -> void:
	## Whoever dances next to it has company, and whoever waves gets a wave back.
	var tune := -1; var near := 14.0
	for p in Game.players():
		var a: int = p.rig.act if not p.down else -1; var was: int = _acts.get(p.pid, -1); _acts[p.pid] = a; var o: float = p.global_position.distance_to(m.global_position)
		if a < 0 or o > near: continue
		if Emote.dances(a) and p.rig.act_t > 0.4: tune = a; near = o
		if not Emote.dances(a) and a != was: _soon.append([_t + 0.7, _back.bind(a)])
	if m.help_t > 0.0: return
	if tune >= 0 and m.rig.act != tune and (m.rig.act < 0 or Emote.dances(m.rig.act)): _own = tune; _move(m, tune); say(m, "dance")
	elif tune < 0 and _own >= 0: _own = -1; _move(m, -1)

func _back(a: int) -> void:
	if m.down or fight_t < 1.5: return
	match a:
		6: if not say(m, "hi"): _move(m, a)      # it never leaves you hanging
		7: if not say(m, "bow"): _move(m, a)
		4, 5: _move(m, a)

func _small(d: float) -> void:
	## Only when there is really nothing going on.
	var who: Node3D = m.leader if is_instance_valid(m.leader) else Game.player; _still = _still + d if who.velocity.length() < 0.5 else 0.0
	if fight_t < 12.0 or m.down or who.down or Game.boss or _own >= 0 or who.global_position.distance_to(m.global_position) > 25.0: return
	_chat -= d; if _chat > 0.0: return
	_chat = randf_range(80.0, 160.0); var l := ["chat", "chat", "chat"]
	if _still > 45.0: l = ["bored"]
	else:
		if Weather.I.here in ["rain", "storm"]: l.append_array(["rain", "rain"])
		if World.I.night > 0.6: l.append("night")
	say(m, l.pick_random())

# ------------------------------------------------------------------ what it wears
## A spacesuit is white, and white is all you see of it from ten metres in the sun. So it is painted: these are for whatever is pale on each part.
## Colours of a mesh count as they are, not as on a screen, and look a good deal lighter than they do here.
const PAINT := {"head": Color("8f9ab2"), "body": Color("5a6890"), "arm": Color("8490ac"), "fore": Color("8490ac"), "leg": Color("353d60"), "shin": Color("8490ac")}
const TRIM := Color("7ed321"); const DARK := Color("0b0d18")
static var _pack: Array = []   # the meshes of the battery, of one bar on it, and of the screen in its face
static var _coats := {}        # part -> [the mesh as it was, and painted], the same for all of them
static func suit(rig: Rig) -> void:
	## What no player can put on: paint, a screen with two eyes, a battery with AI on it, and the same on the chest.
	if rig.parts.has("pack"): return
	if _pack.is_empty():
		var p := Mk.new(); p.box(Vector3(0, 0.33, 0.33), Vector3(0.46, 0.56, 0.2), DARK, 0.94); p.box(Vector3(0, 0.64, 0.33), Vector3(0.18, 0.07, 0.12), PAINT.arm); p.box(Vector3(0, 0.33, 0.33), Vector3(0.49, 0.07, 0.22), TRIM)
		_ai(p, Vector3(0, 0.49, 0.437), 0.036, Rig.G(), Vector3.ZERO)      # both signs glow, or nobody could read them at night
		p.box(Vector3(0, 0.30, -0.246), Vector3(0.45, 0.32, 0.03), TRIM); p.box(Vector3(0, 0.30, -0.256), Vector3(0.38, 0.25, 0.03), DARK); _ai(p, Vector3(0, 0.30, -0.276), 0.040, Rig.G(), Vector3(0, PI, 0))
		var c := Mk.new(); c.box(Vector3.ZERO, Vector3(0.075, 0.15, 0.03), Rig.G()); var s := Mk.new(); s.box(Vector3(0, 0.215, -0.196), Vector3(0.37, 0.27, 0.025), DARK); _pack = [p.mesh(), c.mesh(), s.mesh()]
	for n in rig.parts: var k: String = n.trim_suffix("l").trim_suffix("r"); if PAINT.has(n) or PAINT.has(k): rig.parts[n].mesh = _coat(n, rig.parts[n].mesh, PAINT.get(n, PAINT.get(k)))
	rig._part("pack", _pack[0], Vector3.ZERO, rig.parts.body); rig._part("screen", _pack[2], Vector3.ZERO, rig.parts.head)
	for i in CHARGE: rig._part("bar%d" % i, _pack[1], Vector3((i - 1.5) * 0.1, 0.19, 0.43), rig.parts.body)
static func _coat(n: String, was: Mesh, col: Color) -> Mesh:
	## Somebody else may wear the same suit, so theirs stays as it is.
	if _coats.has(n) and _coats[n][0] == was: return _coats[n][1]
	var a := was.surface_get_arrays(0); var cs: PackedColorArray = a[Mesh.ARRAY_COLOR]; var top: Color = Game.HERO_COLORS[COLOR]
	for i in cs.size():
		var c := cs[i]; if c.a < 0.5: continue      # it glows
		if c.is_equal_approx(top): cs[i] = TRIM
		elif c.s < 0.25 and c.v > 0.5: cs[i] = Color(col * c.v, c.a)
	a[Mesh.ARRAY_COLOR] = cs; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); _coats[n] = [was, m]; return m
static func _ai(k: Mk, at: Vector3, px: float, col: Color, turn: Vector3) -> void:
	var b := Basis.from_euler(turn); var w := ["010101111101101", "111010010010111"]
	for i in 2: for q in 15: if w[i][q] == "1": k.at(at + b * Vector3((i * 4 + q % 3 - 3) * px, (2 - q / 3) * px, 0), turn); k.box(Vector3.ZERO, Vector3(px, px, 0.012), col)
	k.at()

func _charge() -> void:
	if not m.rig.parts.has("pack"): suit(m.rig)      # dressed anew
	var n := 0 if m.down else ceili(CHARGE * clampf(m.hp / maxf(m.max_hp, 1.0), 0.0, 1.0)); for i in CHARGE: m.rig.parts["bar%d" % i].visible = i < n
