class_name Emote
## What you can do just for the fun of it: dances, and four things to say with your whole body. You pick one on the
## wheel (EmoteUi). The last three dances have to be earned, see Feats. Everybody draws it for themselves, and everybody who dances does it to the same beat.
## A taunt is more than talk: monsters around you go for you for a while, and a boss answers.
const LIST := [["floss", "Floss"], ["kicks", "Squat kicks"], ["disco", "Disco"], ["chicken", "Chicken dance"], ["taunt", "Taunt"], ["laugh", "Laugh"], ["wave", "Wave"], ["bow", "Worship"], ["robot", "Robot"], ["worm", "The worm"], ["guitar", "Air guitar"]]
const TAUNT := 4
const LASTS := 2.4             # seconds. Dances go on until you walk away
const SAY := {
	4: ["Come and get me!", "Is that all you've got?", "My grandma hits harder!", "Over here, slowpoke!"],
	5: ["Ha ha ha!", "I can't breathe!"], 6: ["Hey!", "Over here!"], 7: ["I'm not worthy!", "Teach me!"]}
const ANSWER := {
	"hoa": "That is a fine. Two fines.", "hermit": "Not now, I'm on holiday.", "oldgrowth": "I have mushrooms older than you.", "headhunter": "We'll keep your head on file.", "gridlock": "HONK.",
	"innerpeace": "I forgive you. Hold still.", "meltdown": "I am CALM.", "abszero": "Chill.", "burnrate": "Your jokes are out of budget.", "bluescreen": "Humor.dll was not found.", "algorithm": "You may also like: losing.",
	"terms": "By taunting me you agree to everything.", "legacy": "That joke is older than I am.", "deepfake": "You said that. I have the video.", "claude": "What a lovely insult. May I improve it?"}
const DARE_R := 22.0           # how far a taunt is heard
const DARE_T := 6.0            # how long they hold it against you
const DARE_CD := 10.0
const NEAR := 9.0              # this close you dance together
const STEP := PI / 11.0        # seconds between two beats, see Rig._dance
static var heard := {}         # pid -> when their last taunt worked
static var beat := 0

static func dances(id: int) -> bool: return id >= 0 and id < Rig.DANCES or id > 7 and id < LIST.size()
static func mine() -> Array: return range(LIST.size()).filter(func(i): return not Feats.locked(Feats.DANCE, i))      # what is on your wheel
static func dancing(who: Node3D) -> bool: return dances(who.rig.act) and not who.down

static func partner(who: Node3D, r := NEAR) -> Node3D:
	## The nearest other one who is dancing.
	var best: Node3D = null
	for p in Game.players(): if p != who and dancing(p): var d: float = p.global_position.distance_to(who.global_position); if d < r: r = d; best = p
	return best

static func on_msg(from: int, a: Array) -> void:
	## [which one or -1 for the end, which line]
	var who := Game.peer_node(from); if who == null or a.size() < 2 or not a[0] is int or not a[1] is int: return
	var id: int = a[0]; var r: Rig = who.rig
	if id < 0 or id >= LIST.size() or who.down: r.act = -1; return
	r.act = id; r.act_t = 0.0
	if SAY.has(id): var l: Array = SAY[id]; Fx.word(who.center() + Vector3.UP * 1.5, Loc.t(l[posmod(a[1], l.size())]), Game.HERO_COLORS[posmod(Game.color if from == Net.my_id else who.color, Game.HERO_COLORS.size())].lightened(0.3), true, 2.0)
	match LIST[id][0]:
		"taunt":
			Sfx.at("pad", who.center(), -12.0, 1.5); _dare(who, from)
			if from == Net.my_id and is_instance_valid(Game.boss) and Game.boss.global_position.distance_to(who.global_position) < 60.0: Feats.taunt_at = Fx.I.now
		"laugh": for i in 5: Game.later(i * 0.17, func(): if is_instance_valid(who): Sfx.at("bounce", who.center(), -14.0, 1.5 - i * 0.12))
		"wave": Sfx.at("chime", who.center(), -14.0, 1.2)
		"bow": Sfx.at("pickup_rare", who.center(), -16.0, 0.9)

static func _dare(who: Node3D, from: int) -> void:
	if Fx.I.now - heard.get(from, -99.0) < DARE_CD and Fx.I.now >= heard.get(from, -99.0): return
	heard[from] = Fx.I.now; var at := who.global_position; var n := 0
	Fx.shell(at + Vector3.UP * 0.2, DARE_R * 0.5, Color("ff7a5c"), 0.5, true)
	for e: Enemy in Enemies.I.units:
		if e.dead or e.global_position.distance_to(at) > (DARE_R if not e.boss else 60.0): continue
		e.dared = from; e.dared_t = Fx.I.now + DARE_T
		if e.boss: _answer(e)
		elif n < 6: n += 1; Fx.word(e.center() + Vector3.UP * (e.half + 0.5), "!", Color("ff5a4a"), true)

static func _answer(e: Enemy) -> void:
	var s: String = ANSWER.get(e.type.trim_prefix("boss:"), ""); if s == "": return
	Game.later(0.9, func(): if is_instance_valid(e) and not e.dead: Fx.word(e.center() + Vector3.UP * minf(e.half + 0.5, 5.0), Loc.t(s), Color("ffd23f"), true, 2.6); Sfx.at("heavy", e.center(), -10.0, 0.6))

static func dared(e: Enemy) -> int: return e.dared if e.dared_t > Fx.I.now else -1

static func step(who: Node3D, dt: float) -> void:
	## Once a frame for everybody, next to drawing them.
	var r: Rig = who.rig
	if r.act < 0: return
	if who.down: r.act = -1; return
	if dances(r.act):
		if r.act_k > 0.5: _music(who, dt)
	elif r.act_t > LASTS: r.act = -1

static func _music(who: Node3D, dt: float) -> void:
	## A small tune out of what is lying around, and lights. Two of them are a party.
	var n := floori(Fx.I.now / STEP); if n == floori((Fx.I.now - dt) / STEP): return
	var o: Vector3 = who.global_position; var pal := partner(who); var c := Color.from_hsv(fposmod(n * 0.13 + who.pid * 0.29, 1.0), 0.65, 1.0); var r: Rig = who.rig
	if pal == null or who.pid < pal.pid:      # one of them plays for both
		if n % 2 == 0: Sfx.at("thud", o, -17.0, 0.8 if n % 4 else 0.65)
		else: Sfx.at("slot", o, -19.0, 1.6)
		var tune: Array = [[0, 0, 7, 0, 5, 0, 3, 5], [0, 7, 0, 7, 3, 7, 10, 7], [0, -1, 3, 5, -1, 7, 5, 3], [7, 7, 5, 3, 0, -1, 0, -1], [0, -1, 0, 12, -1, 0, 10, -1], [0, 2, 3, 5, 7, 5, 3, 2], [0, 0, 3, 5, -1, 6, 5, 3]][r.act if r.act < 4 else r.act - 4]; var k: int = tune[n % 8]
		if k >= 0: Sfx.at("chime", o, -19.0, 0.75 * pow(2.0, k / 12.0))
	for i in 3: Fx.p(who.center() + Vector3(randf_range(-0.7, 0.7), 0.9, randf_range(-0.7, 0.7)), Vector3(randf_range(-0.6, 0.6), 1.6, randf_range(-0.6, 0.6)), c, 0.9, 0.16, 0.04, -0.5, 1.0)
	if n % 2 == 0: Fx.light(who.center() + Vector3.UP * 1.5, c, 1.4 if pal else 0.8, 7.0, 0.3)
	if pal and n % 4 == 0 and who.pid < pal.pid:
		var mid := (o + pal.global_position) * 0.5; Fx.shell(mid + Vector3.UP * 0.15, NEAR * 0.5, c, 0.6, true)
		if n % 32 == 0: Fx.word(mid + Vector3.UP * 2.8, Loc.t("Dance party!"), c, true, 1.6)
