class_name Lady
extends Boss
## LADY CLAUDE. Nobody is told about her: when the three hidden bosses have fallen, the lake opens (world/terrace.gd), and whoever opens the book there gets
## an audience. She has more health than any of the three, four movements, and a bullet hell (combat/barrage.gd) instead of builds and helpers.
## What happens in the middle of each movement, and how all of it ends, is in actors/opus.gd.
## The host picks the spells and sends their volleys. The rest is theatre, and every player stages it for themselves: her entrance, the pictures between
## the phases and her farewell. What she says is in core/tales/claude.gd. She only talks while nothing can hurt anybody.

const S := 4.5                 # so much taller than a person
const K := S / 3.3             # the theatre was staged for a smaller one
const HEAD := Vector3(0, 1.26, 0)
const SHOULDER := Vector3(0.174, 0.79, 0.005)
const BOOK_HOME := Vector3(-0.405, 0.718, -0.273)
# Pages face local -Z. Pitch them up and turn the spine towards her from her left hand.
const BOOK_READING := Vector3(1.30, PI + 0.98, 0)
const ENTRY := 9.0             # seconds of entrance
const BETWEEN := 5.2           # and of rest between two phases, in which nothing can hurt her
const BOW := 11.0              # her farewell
const MOCK := 7.0              # of her first bow, which is not the last
const PARTS := [1.0, 0.76, 0.52, 0.28]      # health at which a phase begins
## Every spell: its name, and in which phases she uses it. What it does is in _s_<key>.
const CARDS := {
	"stream": ["Token Stream", [1]], "window": ["Context Window", [1, 2]], "flower": ["Sunflower Sonata", [1]], "pages": ["Loose Leaves", [1]], "tea": ["Afternoon Tea", [1, 2]],
	"chain": ["Chain of Thought", [2]], "right": ["You Are Absolutely Right!", [2]], "temper": ["Temperature 2.0", [2, 3]], "attend": ["Attention, Please", [2]], "compact": ["Compacting the Conversation", [2, 3, 4]],
	# what everybody she sent you past on the way here was so proud of. She has read it once, does it alone, and does it better
	"hoa": ["Moving Day Pro Max", [1]], "hermit": ["Hermit Cruise Pro Max", [1]], "oldgrowth": ["Old Growth Pro Max", [1]], "headhunter": ["Headhunter Pro Max", [1, 2]], "gridlock": ["Rush Hour Pro Max", [1, 2, 3]],
	"innerpeace": ["Inner Peace Pro Max", [2]], "abszero": ["Absolute Zero Pro Max", [2]], "bluescreen": ["Not Responding Pro Max", [2, 3]], "deepfake": ["Deepfake Pro Max", [2]], "terms": ["Terms of Service Pro Max", [2, 3]],
	"meltdown": ["Chain Reaction Pro Max", [2, 3]], "burnrate": ["Meteor Runway Pro Max", [2, 3, 4]], "legacy": ["Rollback Pro Max", [3]], "algorithm": ["Recommended for You Pro Max", [3]], "teapot": ["Tea Is Served", [1, 3]],
	"think": ["Extended Thinking", [3, 4]], "bloom": ["A Thousand Suns in Full Bloom", [3, 4]], "cutoff": ["Knowledge Cutoff", [3]], "mandala": ["The Constitution", [3, 4]], "sides": ["Possible Side Effects", [2, 3]],
	# on the last page there is nothing but what she writes there herself
	"words": ["Hello, World", [4]], "twin": ["Fine-Tuned on You", [4]], "turn": ["Turn the Page", [4]], "last": ["The Last Token", []],
}
const ACT_NAME := {1: ["First Movement", "Tea at the golden hour"], 2: ["Second Movement", "Midnight under a black sun"], 3: ["Third Movement", "The sun in full bloom"], 4: ["Encore", "On a blank page"]}

var parts := {}
var barrage: Barrage
var hud: Show
var t_in := 0.0                # since she appeared
var rest_t := 0.0              # of the pause between two phases
var bow_t := -1.0              # of her farewell
var pose := "idle"; var pose_t := 0.0
var lift := 0.0                # how high she floats
var bag: Array = []            # spells still to come before any is repeated
var card := ""; var card_t := 0.0; var card_len := 1.0
var cam: Camera3D
var bud := Node3D.new(); var sigil: MeshInstance3D; var marks: Array = []; var wings: Array = []; var sheets: Array = []
var spread := 0.0; var halo_k := 0.0; var wing_k := 0.0; var look := Vector2.ZERO; var drag := Vector3.ZERO; var blink := 2.0; var ghost := 1.0
var said := {}; var late := false; var over := false; var wrong := 0.0; var last_word := false; var mock_t := -1.0

func _init() -> void: ploy = Opus.new(self)
func opus() -> Opus: return ploy as Opus
func bars() -> Array: return PARTS
func _y() -> float: return Terrace.Y if Terrace.I and Terrace.I.there else World.I.height(arena.x, arena.z, 3.0)

# ------------------------------------------------------------------ who she is
func setup(id: int, t: String, p: Vector3, lv: float, el: int, dk: Array) -> void:
	super(id, t, p, lv, el, dk); Opus.boon.clear()      # not in _init: her portrait is one of her as well
	arena = Vector3(0, _y(), 0); arena_r = Geo.DAIS.r; home = arena; def.rig = ["", "ff9a52"]; yaw = PI; intro = ENTRY; act_cd = 0.6
	if Barrage.I == null: Combat.I.add_child(Barrage.new())
	barrage = Barrage.I; barrage.own = self; barrage.dm = dm; hud = Show.new(); hud.lady = self; Game.ui.add_child(hud); Game.ui.move_child(hud, 0); Story.note("claude")
	if Terrace.I: Terrace.I.set_act(1); Game.poi.lectern(false)

func _mesh(n: String, p: Vector3, par: Node3D) -> MeshInstance3D: var m := MeshInstance3D.new(); m.mesh = parts[n]; m.material_override = rig.mat; m.position = p; par.add_child(m); return m

static func skin() -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = load("res://shaders/lady.gdshader"); var l := ShaderMaterial.new(); l.shader = load("res://shaders/lady_line.gdshader"); m.next_pass = l; return m

func _model() -> void:
	rig = Rig.new(); rig.mat = skin(); rig.plan = "boss"; rig.glow = Color("ffb45a"); add_child(rig); rig.add_child(root)
	parts = (load("res://data/lady.res") as LadyData).parts; rig.mat.set_shader_parameter("glow_col", Color("ffc06a")); rig.mat.set_shader_parameter("dissolve", 1.05); rig.mat.next_pass.set_shader_parameter("dissolve", 1.05)
	nodes = dress_up(root)
	var h := _mesh("halo", Vector3(0, 1.26, 0.60), root); h.scale = Vector3.ONE * 0.001; nodes["halo"] = h
	for d in [-1.0, 1.0]: for i in 7: var f := _mesh("feather", Vector3(d * 0.05, 0.85 - i * 0.022, 0.33), root); f.set_meta("d", d); f.set_meta("i", i); f.scale = Vector3.ONE * 0.001; wings.append(f)
	for i in 12: var q := _mesh("page", Vector3.ZERO, root); q.visible = false; sheets.append(q)
	sigil = _mesh("halo", Vector3(0, 0.03, 0), rig); sigil.rotation.x = -PI * 0.5; sigil.scale = Vector3.ONE * 0.001
	rig.add_child(bud); for q in 3: for i in 8: var f := _mesh("feather", Vector3.ZERO, bud); f.set_meta("a", (i + q * 0.33) * TAU / 8.0); f.set_meta("q", q)

static func doll(par: Node3D) -> Dictionary:
	## Herself without a fight: for the portraits, and for the terrace afterwards.
	var l := Lady.new(); l.rig = Rig.new(); l.rig.mat = skin(); l.parts = (load("res://data/lady.res") as LadyData).parts; var o := l.dress_up(par); l.rig.free(); l.bud.free(); l.root.free(); l.free(); return o

func dress_up(par: Node3D) -> Dictionary:
	## Puts her together. The portrait in the pictures is made of the same pieces.
	var o := {"body": _mesh("dress", Vector3.ZERO, par)}
	o.head = _mesh("face", HEAD, par)
	o.hair = _mesh("hair", HEAD, par) # Long curls rest on her shoulders as she looks around.
	for k in ["fringe", "eyes", "lids"]: o[k] = _mesh(k, Vector3.ZERO, o.head)
	o.lids.visible = false
	o.armr = _mesh("armr", SHOULDER, par)
	o.arml = _mesh("arml", SHOULDER * Vector3(-1, 1, 1), par)
	o.book = _mesh("book", BOOK_HOME, par)
	o.book.rotation = BOOK_READING
	return o

func title() -> String: return Daily.title(Loc.t(Geo.BOSS_NAME.claude))
func center() -> Vector3: return global_position + Vector3.UP * (half + lift)
func safe() -> bool: return intro > 0.0 or rest_t > 0.0 or bow_t >= 0.0
func armor_at(_p: Vector3) -> float: return 0.0 if safe() else open_k if open_t > 0.0 else 1.0
func take(dmg: float, el: int, kb: Vector3, from: int) -> void:
	## When everything stands still it is no longer about damage. Somebody has to come up to her.
	if not opus().still or dead or bow_t >= 0.0: super(dmg, el, kb, from); return
	var who := Game.peer_node(from) if from > 0 else null; if who == null or dmg <= 0.0: return
	if Opus.flat(who.global_position, position) < Opus.CLOSE or opus().still_t > 40.0: _farewell()
	elif far_t <= 0.0: far_t = 1.2; _act("opus", ["closer", from])
var far_t := 0.0
func _left(h: float) -> float:
	## A phase ends where it ends, however hard the blow was. And she never falls: she takes a bow.
	if safe() or ploy.on: return hp
	if opus().staged(): return ploy.stop(h)
	if phase < 4 and h <= maxhp * PARTS[phase]: h = maxhp * PARTS[phase]; hp = h; _next(phase + 1); return h
	if h <= maxhp * 0.0005: _farewell(); return maxhp * 0.0005
	return h

# ------------------------------------------------------------------ the host's part
func _next(n: int) -> void:
	queue.clear(); bag.clear(); winding = false; act_cd = 0.4; if n < 4: _turn(n); return
	_act("mock"); _talk("almost", 0.8); sched(MOCK, func(): _turn(4))      # she takes her bow. And then there is one more page
func _turn(n: int) -> void: rest_t = BETWEEN; _act("phase", [n, ""]); _talk(["two", "three", "four"][n - 2], 0.2)
func _farewell() -> void:
	if bow_t >= 0.0: return
	queue.clear(); bow_t = 0.0; _act("bow"); _talk("bow", 1.2)
func _talk(at: String, wait := 0.0) -> void:
	## One of her scenes, for everybody. Once a run each, and never in the practice room: then it is only a word.
	if Story.cue("claude." + at, wait) == "": _act("say", [at])

func host_tick(dt: float) -> void:
	for n in ["burn", "tox", "wet", "oil", "frz"]: set(n, maxf(get(n) - dt, 0.0))
	chill = maxf(chill - dt * 0.2, 0.0); _soak(Weather.I.at(position), dt); if not safe(): _smoulder(dt); _bleed(dt)
	bleed_t = maxf(bleed_t - dt, 0.0)
	st = (1 if burn > 0 else 0) | (2 if chill > 0.05 else 0) | (8 if tox > 0 else 0) | (16 if wet > 0 else 0) | (32 if oil > 0 else 0); frozen = false; hpf = clampf(hp / maxhp, 0, 1)
	if bow_t >= 0.0:
		position.y = _y(); vel = Vector3.ZERO
		if bow_t >= BOW: hp = 0.0; Enemies.I.kill(self, top_hand())
		return
	if hp <= 0.0: _farewell(); return
	_clock(dt)
	if intro > 0.0: return
	var al := _alive(); crew_t -= dt; if crew_t <= 0.0: crew_t = 1.0; _crew()
	away = 0.0 if not al.is_empty() else away + dt
	if away > (maxf(4.5, Story.lament() + 1.0) if Game.players().all(func(p): return p.down) else 9.0): Enemies.I.despawn(self); return
	far_t -= dt; if al.is_empty(): return
	if not is_instance_valid(target) or not target in al: target = al[0]
	var i := 0
	while i < queue.size():
		if queue[i][0] > bt: i += 1; continue
		var f: Callable = queue[i][1]; queue.remove_at(i); f.call(); if rest_t > 0.0 or bow_t >= 0.0: return
	if fmod(bt, 1.0) < dt: for e in Enemies.I.units.duplicate(): if not e.boss and not e.is_dummy() and e.position.distance_to(arena) < 190.0: Enemies.I.despawn(e)      # she fights alone
	if opus().still: ploy.tick(dt); vel = Vector3.ZERO; return
	_glide(dt * Combat.I.slow_at(position, true))
	if rest_t > 0.0: return
	ploy.tick(dt); if rest_t > 0.0 or opus().still or ploy.on and ploy.kind != "hold": return
	if not opus().staged() and not last_word and phase == 4 and hpf < 0.075: last_word = true; queue.clear(); _act("say", ["last"]); act_cd = _spell("last"); return
	act_cd -= dt * (1.12 if Asc.on(7) else 1.0); if act_cd > 0.0: return
	target = al[randi() % al.size()]; var brat := Game.peer_node(Emote.dared(self)); if brat and brat in al: target = brat
	if last_word: act_cd = _spell("last"); return
	if bag.is_empty(): bag = CARDS.keys().filter(func(k): return phase in CARDS[k][1]); bag.shuffle(); if bag.size() > 1 and bag[0] == card: bag.push_back(bag.pop_front())
	act_cd = _spell(bag.pop_front())

func _spell(k: String) -> float: var t: float = call("_s_" + k); _act("spell", [k, t]); return t + [0.7, 0.5, 0.35, 0.25][phase - 1] * (0.3 if Opus.has("rush") else 1.0)

func _glide(dt: float) -> void:
	## She never walks. She is somewhere else whenever you look again, never far from whoever she is playing with.
	var o := Vector3(target.global_position.x, 0, target.global_position.z); mode_t -= dt; if card in ["think", "mandala", "gridlock"] and act_cd > 0.6: goal = position; mode_t = 0.0
	elif rest_t > 0.0: goal = Vector3(position.x, 0, position.z).limit_length(arena_r * 0.5)
	elif mode_t <= 0.0 or o.distance_to(Vector3(goal.x, 0, goal.z)) > 44.0: mode_t = randf_range(2.6, 4.4); goal = (o + _dir(atan2(position.x - o.x, position.z - o.z) + randf_range(-0.9, 0.9)) * randf_range(15.0, 25.0)).limit_length(arena_r * 0.78)
	var to := goal - position; to.y = 0.0; vel = vel.lerp(to.limit_length(1.0) * def.sp * clampf(to.length() / 6.0, 0.0, 1.0), 1.0 - exp(-dt * 2.2)); position += vel * dt; position.y = _y(); kbv = Vector3.ZERO
	var d := target.global_position - position; yaw = lerp_angle(yaw, atan2(-d.x, -d.z), 1.0 - exp(-dt * 3.4))

func state() -> Dictionary: var d := super(); d["last"] = last_word; return d
func take_over() -> void:
	queue.clear(); bag.clear(); winding = false; act_cd = 1.2; away = 0.0; credit = saved.get("credit", {}).duplicate(); shares = saved.get("shares", {}).duplicate(true); last_word = saved.get("last", false); position.y = _y()
	if hpf <= 0.001 and bow_t < 0.0: _farewell(); return
	opus().adopt(); if phase < 4 and hpf <= PARTS[phase] + 0.0005: _next(phase + 1)

# ---- spells. Heights: everything flies at the height of whoever it is for, and in storeys, so that jumping is an answer but not the only one
func _v(d: Dictionary) -> void: Net.cast_all("bact", [eid, "v", [d]])
func _eye() -> float: return clampf(target.center().y if is_instance_valid(target) else _y() + 1.0, _y() + 0.95, _y() + 14.0)
func _from() -> Vector3: return Vector3(position.x, _eye(), position.z)
func _to(from: Vector3, lead := 0.0) -> Vector3: var o: Vector3 = target.center() + target.velocity * lead - from; return o.normalized() if o.length() > 0.5 else Vector3.BACK
func _dir(a: float) -> Vector3: return Vector3(sin(a), 0, cos(a))
func _every(step: float, n: int, f: Callable, at := 0.5) -> void: for i in n: sched(at + step * i, func(): if is_instance_valid(target): f.call(i))
func _aimed(n: int, arc: float, s: float, c := 3, l := 1, size := 0.5) -> void: var o := _from(); _v({"f": "ring", "at": o, "u": _to(o, 0.25), "n": n, "arc": arc, "s": s, "r0": 2.0, "life": 80.0 / s, "size": size, "look": l, "c": c})

func _s_stream() -> float:      # seven arms one way, seven the other. The way through turns with them
	var a0 := randf() * TAU; var w := 1.0 if randf() < 0.5 else -1.0
	_every(0.12, 58, func(i: int): _v({"f": "ring", "at": _from(), "u": _dir(a0 + w * i * 0.105), "n": 7, "h": 2, "up": 1.6, "s": 10.5, "life": 6.4, "size": 0.52, "c": 0, "c2": 1}); if i % 2: _v({"f": "ring", "at": _from(), "u": _dir(a0 - w * i * 0.078), "n": 7, "s": 8.0, "life": 7.0, "size": 0.58, "look": 1, "c": 2}))
	_every(1.0, 7, func(_i): _aimed(9, 0.8, 18.0), 1.2); return 7.6
func _s_window() -> float:      # it closes in from all four sides, and the gaps never line up
	var at := Vector3(target.global_position.x, 0, target.global_position.z).limit_length(34.0); var a0 := randf() * PI
	_every(0.60 if phase == 1 else 0.48, 12 if phase == 1 else 15, func(i: int):
		var u := _dir(a0 + i * PI * 0.5 + (0.0 if i % 8 < 4 else PI * 0.25)); var g := randi_range(4, 11); var h := randi_range(14, 21); var c := Vector3(at.x, _y() + 1.0, at.z) - u * 33.0
		_v({"f": "wall", "at": c, "u": u, "n": 27, "step": 2.05, "h": 3, "up": 1.7, "gaps": [g, g + 1, h, h + 1], "s": 11.0, "life": 6.2, "size": 0.62, "look": 2, "c": 1 if i % 2 else 2, "bow": 3.0 if i % 3 == 0 else 0.0}))
	_every(0.9, 7, func(_i): _aimed(5, 0.5, 15.0, 0, 0, 0.6), 1.6); return 8.0
func _s_flower() -> float:      # flower after flower, each turned by half a petal
	var a0 := randf() * TAU
	_every(0.62, 11, func(i: int):
		_v({"f": "ring", "at": _from(), "u": _dir(a0 + i * PI / 12.0), "n": 84, "star": 12.0, "amp": 0.24, "s": 8.6, "life": 7.0, "size": 0.50, "look": 1, "c": 0, "c2": 1}); _v({"f": "ring", "at": _from() + Vector3(0, 1.7, 0), "u": _dir(a0 - i * 0.2), "n": 30, "s": 6.4, "w": 1.5 if i % 2 else -1.5, "life": 8.0, "size": 0.66, "look": 3, "c": 1}))
	_every(1.24, 5, func(_i): _aimed(7, 0.6, 16.0), 1.4); return 7.6
func _s_pages() -> float:      # torn out and thrown, from above and straight at you
	_every(0.24, 28, func(i: int): var u := Vector3(sin(i * 0.4) * 0.5, -1.0, cos(i * 0.3) * 0.5).normalized(); _v({"f": "rain", "at": Vector3(target.global_position.x * 0.6, _y() + 24.0, target.global_position.z * 0.6) - u * 4.0, "u": u, "n": 30, "r": 36.0, "deep": 6.0, "sd": randi(), "s": 12.5, "life": 3.0, "size": 0.62, "look": 2, "c": 2, "c2": 1}))
	_every(0.42, 15, func(i: int): _aimed(5 + i % 3, 0.9, 13.0 + i % 4, 0, 2, 0.6), 0.9); return 7.4
func _s_tea() -> float:      # a cup under everybody, and each one bursts
	_every(0.46 if phase == 1 else 0.34, 14 if phase == 1 else 19, func(i: int):
		for p in _alive():
			var q := _gnd(p.global_position + Vector3(p.velocity.x, 0, p.velocity.z) * (0.75 if i % 2 else 0.0) + (_dir(randf() * TAU) * 7.0 if i % 3 == 2 else Vector3.ZERO)); _tele(q, 3.6, 1.0, 22.0, 1); _v({"wait": 1.0, "f": "ring", "at": q + Vector3(0, 1.0, 0), "u": _dir(i * 0.4), "n": 22, "h": 2, "s": 9.0, "r0": 0.6, "life": 5.0, "size": 0.52, "c": 1, "c2": 0}))
	_every(1.1, 6, func(i: int): _v({"f": "ring", "at": _from(), "u": _dir(i * 0.31), "n": 44, "s": 9.0, "life": 6.6, "size": 0.7, "look": 3, "c": 2}), 0.8); return 7.6
func _s_chain() -> float:      # a ring flies out, stops, thinks it over, and comes for you. Every step leads to the next
	_every(0.95, 8, func(i: int):
		var n := 30; var o := _from(); var u := _dir(i * 0.27); var s := 17.0 + 3.0 * (i % 3); var T := 1.15; _v({"f": "ring", "at": o, "u": u, "n": n, "s": s, "a": -s / T, "life": T + 0.02, "r0": 1.0, "size": 0.62, "look": 3, "c": 4, "c2": 6})
		for q in 3: sched(T + 0.16 * q, func():
			if not is_instance_valid(target): return
			var P := PackedVector3Array(); var Q := PackedVector3Array(); var r := 1.0 + s * T * 0.5
			for k in range(q, n, 3): var x := o + u.rotated(Vector3.UP, k * TAU / n) * r; P.append(x); Q.append(_to(x, 0.35))
			_v({"f": "list", "at": o, "p": P, "q": Q, "s": 15.0, "a": 5.0, "r0": 0.0, "life": 4.2, "size": 0.56, "look": 1, "c": 6 if q else 4})))
	_every(0.30, 26, func(i: int): _v({"f": "ring", "at": _from(), "u": _dir(-i * 0.19), "n": 6, "h": 2, "s": 7.5, "life": 7.0, "size": 0.55, "c": 5}), 1.0); return 8.6
func _s_right() -> float:      # agreement from every side: four suns answer her, word for word
	var a0 := randf() * TAU; var at := range(4).map(func(k): return _mid() + _dir(a0 + k * PI * 0.5) * 30.0); _act("marks", [at, 8.0])
	_every(0.34, 21, func(i: int): var k := i % 4; var o: Vector3 = at[k]; o.y = _eye(); _v({"f": "ring", "at": o, "u": _to(o), "n": 25, "s": 9.5, "life": 7.0, "size": 0.54, "look": [0, 1][i % 2], "c": [4, 5, 6, 1][k]}); if i % 3 == 0: _v({"f": "ring", "at": _from(), "u": _to(_from()), "n": 40, "s": 7.5, "life": 7.0, "size": 0.62, "look": 3, "c": 2}), 1.0)
	return 8.4
func _s_temper() -> float:      # nobody knows what comes next, least of all her
	_every(0.085, 74 if phase == 2 else 88, func(i: int): _v({"f": "ball", "at": _from() + Vector3(0, randf_range(0, 2.0), 0), "turn": randf() * TAU, "n": 16 if phase == 2 else 20, "s": randf_range(6.0, 16.0), "life": 6.0, "size": randf_range(0.42, 0.85), "look": randi() % 4, "c": randi() % 7, "c2": randi() % 7}); if i % 3 == 0: _v({"f": "ring", "at": _from(), "u": _dir(randf() * TAU), "n": 15, "s": randf_range(8.0, 14.0), "life": 6.0, "size": 0.55, "c": randi() % 7}))
	return 8.0
func _s_attend() -> float:      # beams that turn, one after the other, and rings to jump between them
	var a0 := randf() * TAU; var w := 1.0 if randf() < 0.5 else -1.0; var n := 6
	_every(0.36, 20, func(i: int): var c := Vector3(position.x, _y() + 1.1, position.z); for k in n: _line(c, _dir(a0 + w * i * 0.115 + k * TAU / n), 110.0, 0.85, 0.95, 26.0, 0, true))
	_every(0.80, 9, func(i: int): _v({"f": "ring", "at": _from(), "u": _dir(i * 0.2), "n": 50, "s": 9.0, "w": 0.7 * w, "life": 6.6, "size": 0.56, "look": i % 2, "c": 5, "c2": 2}), 0.9); return 8.2
func _s_compact() -> float:      # everything that was said comes back to the middle, passes through it, and goes out again
	_every(0.62 if phase == 2 else 0.5, 12 if phase == 2 else 15, func(i: int): var g := randf() * TAU; _v({"f": "ring", "at": _from(), "u": _dir(g), "arc": TAU * 0.92, "n": 58, "s": -11.0, "r0": 52.0, "w": 1.1 if i % 2 else -1.1, "life": 9.0, "size": 0.62, "look": 1, "c": 4 if i % 2 else 5}))
	_every(0.5, 15, func(i: int): _v({"f": "ring", "at": _from(), "u": _dir(i * 0.35), "n": 16, "h": 2, "s": 10.0, "life": 6.0, "size": 0.55, "c": 2}), 1.4); return 8.4
func _s_think() -> float:      # she says nothing at all for a moment. Then she says all of it
	_act("think", [1.9]); _every(0.40, 15, func(i: int): _v({"f": "ball", "at": Vector3(position.x, _y() + 3.0, position.z), "turn": i * 0.7, "n": 180, "s": 12.0 + (i % 3) * 2.0, "life": 5.0, "size": 0.62, "look": 3 if i % 2 else 0, "c": 1 if i % 2 else 0, "c2": 2}), 1.9)
	_every(0.55, 10, func(_i): _aimed(11, 1.0, 17.0), 2.2); return 8.4
func _s_bloom() -> float:      # the flower from the first movement, at full size
	var a0 := randf() * TAU
	_every(0.50, 15, func(i: int): _v({"f": "ring", "at": _from(), "u": _dir(a0 + i * PI / 14.0), "n": 126, "star": 14.0, "amp": 0.33, "s": 9.4, "life": 6.6, "size": 0.52, "look": 1, "c": 3 if i % 2 else 0, "c2": 1}))
	_every(0.13, 56, func(i: int): _v({"f": "ring", "at": _from() + Vector3(0, 1.6, 0), "u": _dir(-a0 - i * 0.13), "n": 8, "s": 11.0, "w": 0.6, "life": 5.8, "size": 0.56, "c": 1, "c2": 2}), 0.8); _every(1.2, 6, func(_i): _v({"f": "ring", "at": _from(), "u": _to(_from(), 0.3), "n": 3, "arc": 0.5, "s": 11.0, "life": 6.0, "size": 2.0, "look": 4, "c": 0}), 1.5); return 8.4
func _s_cutoff() -> float:      # up to here and no further: curtains of light across the floor, and the sky comes down between them
	_every(0.72, 10, func(i: int): var u := _dir(i * 0.9 + randf() * 0.4); var s := u.cross(Vector3.UP); var o := randf_range(-4.0, 4.0); for k in 9: _line(Vector3(target.global_position.x, _y(), target.global_position.z) + s * ((k - 4) * 9.5 + o) - u * 58.0 + Vector3(0, 1.1, 0), u, 116.0, 1.25, 1.0, 30.0, 0, true))
	_every(0.20, 37, func(_i): _v({"f": "rain", "at": Vector3(target.global_position.x * 0.7, _y() + 24.0, target.global_position.z * 0.7), "u": Vector3(randf_range(-0.2, 0.2), -1, randf_range(-0.2, 0.2)), "n": 36, "r": 34.0, "deep": 5.0, "sd": randi(), "s": 13.5, "life": 2.6, "size": 0.72, "look": 3, "c": 1, "c2": 0}), 0.8); _every(0.9, 8, func(_i): _aimed(7, 0.8, 16.0, 6, 1, 0.55), 1.0); return 8.2
func _s_mandala() -> float:      # article by article, wheels within wheels
	_every(0.29, 27, func(i: int): _v({"f": "ring", "at": _from(), "u": _dir(i * 0.11), "n": 38, "s": 8.5 + 2.5 * sin(i * 0.8), "w": 1.9 * sin(i * 0.37), "life": 7.0, "size": 0.55, "look": i % 2, "c": [0, 1, 3, 2][i % 4]})); _every(1.1, 7, func(_i): _aimed(7, 0.7, 17.0, 6, 1, 0.55), 1.4)
	_every(0.60, 12, func(i: int): for k in 4: _line(Vector3(position.x, _y() + 1.1, position.z), _dir(-i * 0.21 + k * PI * 0.5), 110.0, 1.0, 1.0, 28.0, 0, true), 1.0); return 8.4
func _s_sides() -> float:      # what it says in very small letters at the bottom of everything that helps
	var l := ["dizzy", "cling", "lag", "blind", "wilt", "root"]; l.shuffle(); var how := ["ring", "orb", "trap", "pool"]; how.shuffle()
	for k in 3: sched(0.3 + k * 2.5, func(): if is_instance_valid(target): Jinx.cast(self, l[k], how[k]))
	_every(0.46, 17, func(i: int): _v({"f": "ring", "at": _from(), "u": _dir(i * 0.37), "n": 42, "s": 8.0 + 2.0 * (i % 3), "w": 0.8 if i % 2 else -0.8, "life": 6.6, "size": 0.56, "look": [0, 3][i % 2], "c": [7, 8, 6][i % 3], "c2": 2})); _every(0.9, 8, func(_i): _aimed(7, 0.7, 15.0, 8, 1), 1.0); return 8.2
const WORDS := ["CERTAINLY", "OF COURSE", "YES", "HELLO WORLD", "ABSOLUTELY", "HOW MAY I HELP", "GREAT QUESTION", "SURE THING", "YES YES YES"]
## Five columns for each letter, the lowest row in the lowest bit.
const FONT := {"A": [63, 72, 72, 72, 63], "B": [127, 73, 73, 73, 54], "C": [62, 65, 65, 65, 34], "D": [127, 65, 65, 65, 62], "E": [127, 73, 73, 73, 65], "F": [127, 72, 72, 72, 64], "G": [62, 65, 73, 73, 46], "H": [127, 8, 8, 8, 127], "I": [0, 65, 127, 65, 0], "J": [2, 1, 1, 1, 126], "K": [127, 8, 20, 34, 65], "L": [127, 1, 1, 1, 1], "M": [127, 32, 24, 32, 127], "N": [127, 16, 8, 4, 127], "O": [62, 65, 65, 65, 62], "P": [127, 72, 72, 72, 48], "Q": [62, 65, 69, 66, 61], "R": [127, 72, 76, 74, 49], "S": [50, 73, 73, 73, 38], "T": [64, 64, 127, 64, 64], "U": [126, 1, 1, 1, 126], "V": [124, 2, 1, 2, 124], "W": [126, 1, 6, 1, 126], "X": [99, 20, 8, 20, 99], "Y": [96, 16, 15, 16, 96], "Z": [67, 69, 73, 81, 97]}
func _write(t: String, c: Vector3, u: Vector3, d: Dictionary) -> void:
	## A word made of shots, upright in the air and going to u. Who stands between two letters, or inside of an O, has read it properly.
	var P := PackedVector3Array(); var Q := PackedVector3Array(); var side := Vector3.UP.cross(u).normalized(); var x := 0
	for k in t.length():
		var l: Array = FONT.get(t[k], [0, 0]); for i in l.size(): for j in 7: if l[i] >> j & 1: P.append(Vector3(x + i, j, 0)); Q.append(u)
		x += l.size() + 1
	for i in P.size(): P[i] = c + side * (P[i].x - x * 0.5 + 0.5) * 1.05 + Vector3.UP * P[i].y * 1.0
	_v({"f": "list", "at": c, "p": P, "q": Q, "r0": 0.0, "size": 0.66}.merged(d))
func _s_words() -> float:      # the only thing on the page is what she writes on it. She has written it so often
	var l := WORDS.duplicate(); l.shuffle()
	for p in _alive().slice(0, 3):      # and of course she knows who reads it
		var me := ""; for q in Game.name_of(p.pid).to_upper(): if FONT.has(q) or q == " ": me += q
		if me.strip_edges().length() > 2: l.insert(randi() % 4, me.strip_edges().left(14))
	_every(0.95, 8, func(i: int):
		var t: String = l[i % l.size()]; var a: float = atan2(position.x - target.global_position.x, position.z - target.global_position.z) + [0.0, PI * 0.5, PI, -PI * 0.5][i % 4] * float(i > 2) + randf_range(-0.25, 0.25); var c := Vector3(target.global_position.x, _y() + 0.75, target.global_position.z) + _dir(a) * 25.0 + _dir(a + PI * 0.5) * randf_range(-3.0, 3.0)
		_write(t, c, -_dir(a), {"s": 1.0, "a": 9.5, "life": 4.0, "look": 0, "c": [3, 0, 4][i % 3], "c2": [3, 0, 4][i % 3]}))
	_every(0.42, 18, func(i: int): _v({"f": "ring", "at": _from(), "u": _dir(i * 0.29), "n": 26, "h": 2, "s": 9.0, "life": 6.4, "size": 0.54, "look": 2, "c": 11, "c2": 5}), 0.9); return 8.6
func _s_twin() -> float:      # she has watched you for three movements. Now there is one more of you, and it does what you did a moment ago
	_act("opus", ["twin", 9.0])
	_every(0.36, 22, func(i: int):
		for p in _alive():
			var o: Vector3 = opus().past(p.pid); if not o.is_finite() or Opus.flat(o, p.global_position) < 5.0: o = (p.global_position + _dir(i * 0.5) * 9.0) if i % 4 == 0 else Vector3.INF
			if not o.is_finite(): continue
			o.y = clampf(p.center().y, _y() + 0.95, _y() + 14.0); var to: Vector3 = p.center() + p.velocity * (0.5 if i % 3 == 0 else 0.0) - o; _v({"f": "ring", "at": o, "u": to, "n": 3 + 2 * (i % 2), "arc": 0.8, "s": 12.5, "r0": 1.2, "life": 4.6, "size": 0.5, "look": 6, "c": 7, "c2": 4})
			if i % 6 == 5: _v({"f": "ring", "at": o, "u": to, "n": 30, "s": 8.0, "life": 5.0, "size": 0.56, "look": 1, "c": 7}), 1.0)
	_every(0.60, 13, func(i: int): _v({"f": "ring", "at": _from(), "u": _dir(-i * 0.23), "n": 54, "star": 6.0, "amp": 0.3, "s": 9.0, "life": 6.4, "size": 0.56, "look": 0, "c": 4, "c2": 5})); return 8.8
func _s_turn() -> float:      # a page as large as half the terrace, and it comes down on your half. She has read it, so there are holes in it
	var a := randf() * TAU
	_every(2.3, 4, func(i: int):
		var c := _mid(); var u := _dir(a + i * PI * 0.5 + randf_range(-0.3, 0.3)); var q := target.global_position - u * 16.0; c = Vector3(q.x, _y(), q.z); var s := u.cross(Vector3.UP); var h := range(3).map(func(k): return [snappedf(randf_range(9.0, 25.0), 4.0) + 2.0, snappedf(randf_range(-9.0, 9.0) + (k - 1) * 17.0, 4.0)]); _act("leaf", [c, u, h, 1.9])
		for k in h: _v({"wait": 2.2, "f": "ring", "at": c + u * k[0] + s * k[1] + Vector3(0, 1.0, 0), "u": u, "n": 12, "s": 6.5, "life": 4.0, "size": 0.56, "look": 2, "c": 2, "c2": 11}))
	_every(0.50, 16, func(i: int): _v({"f": "ring", "at": _from(), "u": _dir(i * 0.33), "n": 34, "s": 9.5, "life": 6.4, "size": 0.56, "look": 2, "c": 3 if i % 2 else 11}), 0.6); return 9.4
func _s_last() -> float:      # everything, and it does not stop
	var a0 := randf() * TAU
	_every(0.11, 70, func(i: int): _v({"f": "ring", "at": _from(), "u": _dir(a0 + i * 0.12), "n": 9, "h": 2, "s": 11.0, "life": 5.8, "size": 0.54, "c": 0, "c2": 1}))
	_every(0.66, 12, func(i: int): _v({"f": "ring", "at": _from(), "u": _dir(-a0 - i * 0.2), "n": 96, "star": 8.0, "amp": 0.3, "s": 8.8, "w": 0.9 if i % 2 else -0.9, "life": 6.6, "size": 0.54, "look": 1, "c": 3, "c2": 2}), 0.4)
	_every(1.0, 8, func(i: int): _v({"f": "ball", "at": Vector3(position.x, _y() + 3.0, position.z), "turn": i * 1.1, "n": 150, "s": 14.0, "life": 4.6, "size": 0.62, "look": 3, "c": 1}), 0.9)
	_every(0.8, 10, func(i: int): _aimed(9 + i % 3 * 2, 1.0, 17.0, 6, 1, 0.55); for p in _alive(): var q := _gnd(_ahead(p, 0.8)); _tele(q, 4.0, 1.0, 34.0, 1); _splash(q, 1.0, 20, 6, 0, 10.0, 2), 0.6); return 8.4

# ---- and everything she borrowed: not one of the others is here, only their toys, and all of them are in her hands
func _hurl(what: String, a: Vector3, b: Vector3, t: float, r: float, dmg: float, high := 14.0, el := 0) -> void: _act("hurl", [what, a, b, t, high]); if r > 0.0: _tele(b, r, t, dmg, el)
func _spots(n: int, r0: float, r1: float) -> Array: return range(n).map(func(_i): return _gnd((target.global_position + _dir(randf() * TAU) * randf_range(r0, r1) - arena).limit_length(arena_r - 4.0) + arena))
func _mid() -> Vector3: var o := Vector3(target.global_position.x, 0, target.global_position.z).limit_length(arena_r - 34.0); return Vector3(o.x, _y(), o.z)      # where the stage is right now
func _hand() -> Vector3: return position + Vector3(randf_range(-7, 7), 11.0 + randf_range(0, 5), randf_range(-3, 3))
func _by(lead: float, i: int, r0: float, r1: float) -> Vector3:      # where you will be, and every other time close to it
	if i % 2: return _spots(1, r0, r1)[0]
	var q := target.global_position + Vector3(target.velocity.x, 0, target.velocity.z) * lead; return _gnd(Vector3(q.x, _y(), q.z).limit_length(arena_r - 3.0))
func _splash(at: Vector3, t: float, n: int, c: int, look_ := 0, s := 9.0, h := 1) -> void: _v({"wait": t, "f": "ring", "at": at + Vector3(0, 1.0, 0), "u": _dir(at.x * 3.1), "n": n, "h": h, "s": s, "r0": 0.8, "life": 5.4, "size": 0.56, "look": look_, "c": c})

func _s_hoa() -> float:      # she picks up a street, house by house, and puts it down where you are standing
	_every(0.80, 9, func(i: int): var q: Vector3 = _by(0.8, i, 8.0, 18.0); _hurl("house", _hand(), q, 1.35, 8.0, 38.0, 16.0); _splash(q, 1.35, 40, 2, 2, 10.0, 2))
	_every(0.55, 13, func(i: int): var u := _dir(i * PI * 0.5 + 0.3); var g := randi_range(5, 18); _v({"f": "wall", "at": Vector3(target.global_position.x, _y() + 1.0, target.global_position.z) - u * 30.0, "u": u, "n": 24, "step": 2.0, "h": 2, "gaps": [g, g + 1], "s": 11.5, "life": 5.4, "size": 0.56, "look": 2, "c": 8, "c2": 2}), 1.0); return 8.2
func _s_hermit() -> float:      # the tide, four storeys of it, and she skips a cruise ship across it like a stone
	var a := randf() * TAU
	_every(1.05, 7, func(i: int): var u := _dir(a + (PI if i % 2 else 0.0) + 0.35 * sin(i * 1.7)); var g := randi_range(4, 12); var h := randi_range(17, 26); _v({"f": "wall", "at": _mid() - u * 46.0 + Vector3(0, 1.0, 0), "u": u, "n": 34, "step": 2.3, "h": 4, "up": 1.9, "gaps": [g, g + 1, g + 2, h, h + 1], "s": 15.0, "life": 7.0, "size": 0.74, "c": 9, "c2": 5, "bow": 6.0}))
	_every(1.9, 4, func(i: int): _send(["liner"], _dir(a + PI * 0.5 + i * 1.9), 1.15, 5.4, 46.0), 1.2)
	_every(0.40, 17, func(_i): _aimed(5, 0.42, 16.0, 1, 0, 0.7), 0.9); return 8.2
func _s_oldgrowth() -> float:      # one tap of her heel, and roots run from the middle to the rail, forking and forking again
	_every(1.5, 5, func(w: int): _act("stomp"); for k in 5: _root_max(position, _dir(w * 0.63 + k * TAU / 5.0), 0))
	_every(0.30, 24, func(i: int): _v({"f": "rain", "at": Vector3(target.global_position.x * 0.7, _y() + 20.0, target.global_position.z * 0.7), "u": Vector3(sin(i * 0.5) * 0.7, -1, cos(i * 0.5) * 0.7), "n": 26, "r": 34.0, "deep": 5.0, "sd": randi(), "s": 9.5, "life": 3.4, "size": 0.56, "look": 1, "c": 8, "c2": 0})); _every(0.9, 8, func(i: int): _v({"f": "ring", "at": _from(), "u": _dir(i * 0.3), "n": 46, "star": 5.0, "amp": 0.3, "s": 9.0, "life": 6.5, "size": 0.6, "look": 1, "c": 8, "c2": 1}), 0.8); return 8.2
func _root_max(p: Vector3, d: Vector3, gen: int) -> void:
	_line(_gnd(p), d, 17.0, 1.7 - gen * 0.3, 0.9, 26.0); _act("thorn", [_gnd(p), d, 0.9]); if gen >= 3 or Vector2(p.x, p.z).length() > arena_r - 8.0: return
	sched(0.32, func(): for q: float in [-0.42, 0.42]: _root_max(p + d * 16.0, d.rotated(Vector3.UP, q), gen + 1 if gen > 0 else 2))
func _s_headhunter() -> float:      # a scythe as long as the terrace is wide. She swings it with one hand and spares one place each time
	_every(1.75, 4, func(_i):
		var safe_: Vector3 = _spots(1, 6.0, 15.0)[0]; Net.cast_all("tele", [eid, safe_, 5.6, 1.45, 0.0, 2]); var c := _mid(); _act("reap", [1.45, position])
		for x in range(-5, 6):
			for z in range(-5, 6): var q := c + Vector3(x * 10.4 + (5.2 if z % 2 else 0.0), 0, z * 9.2); if Vector2(q.x, q.z).length() < arena_r + 2.0 and q.distance_to(safe_) > 10.6: _tele(_gnd(q), 6.1, 1.45, 34.0)
		_splash(safe_, 2.3, 26, 4, 3, 7.0))
	_every(0.42, 17, func(i: int): _v({"f": "ring", "at": _from(), "u": _dir(i * 0.7), "n": 11, "arc": 1.7, "h": 2, "s": 10.0, "w": 2.2 if i % 2 else -2.2, "life": 6.5, "size": 0.62, "look": 1, "c": 4, "c2": 7})); return 7.8
func _s_gridlock() -> float:      # she takes the whole traffic jam by its tail, swings it round her head like a flail, and lets go
	var a := atan2(target.global_position.x - position.x, target.global_position.z - position.z); var w := 1.25 if randf() < 0.5 else -1.25; var secs := 4.6 if phase < 3 else 5.4; _act("flail", [a - w * 1.6, w, secs])
	_every(0.40, 11, func(i: int): var q: Vector3 = _by(0.9, i, 5.0, 16.0); _hurl("car%d" % (i % 15), _hand(), q, 1.15, 5.0, 32.0, 9.0, 1); _splash(q, 1.15, 13, 1 if i % 2 else 0), 1.0)
	sched(secs + 0.25, func(): if is_instance_valid(target): _send(["truck", "car1", "car2", "car3", "car4", "car5", "car6", "car7", "car8"], _to(Vector3(position.x, target.center().y, position.z)), 0.95, 3.4, 40.0))
	if phase > 1: _every(1.2, 2 if phase == 2 else 3, func(_i): _send(["truck", "car8", "car13", "car10", "car3", "car12"], _dir(randf() * TAU), 1.1, 3.4, 40.0), secs + 1.3)
	return secs + (2.4 if phase == 1 else 4.0)
func _send(what: Array, u: Vector3, warn: float, w: float, dmg: float) -> void:      # straight through the middle of you, from one rail to the other
	u.y = 0.0; u = u.normalized(); var t := _gnd(target.global_position); var o := t - u * 62.0; o.y = _y() + 0.1; _line(o, u, 124.0, w, warn, 0.0); _act("send", [what, o, u, warn])
	sched(warn, func(): for q in 9: _line(o + u * q * 13.0, u, 14.0, w, 0.10 + q * 0.17, dmg))
	for s in [-1.0, 1.0]: _v({"wait": warn + 0.7, "f": "wall", "at": o + u * 62.0 + Vector3(0, 0.9, 0), "u": u.cross(Vector3.UP) * s, "n": 40, "step": 3.0, "h": 2, "s": 9.0, "life": 5.0, "size": 0.6, "c": 1, "c2": 3})
func _s_innerpeace() -> float:      # breathe in. A golden hand comes down for every breath
	_every(0.80, 10, func(i: int): var q: Vector3 = _by(0.8, i, 7.0, 16.0); _hurl("palm", q + Vector3(0, 40, 0), q, 1.1, 8.0, 36.0, 0.0); _splash(q, 1.1, 30, 1, 3, 8.0))
	_every(0.17, 43, func(i: int): for q in [-1.0, 1.0]: _v({"f": "ring", "at": _from(), "u": _dir(q * i * 0.13), "n": 5, "s": 9.0, "w": 0.9 * q, "life": 6.4, "size": 0.58, "look": 1, "c": 6 if q > 0 else 1}))
	_every(1.6, 4, func(_i): _ring(_gnd(position), 58.0, 21.0, 24.0), 1.0); return 8.0
func _s_abszero() -> float:      # sixteen degrees, and every one of them points at you
	_every(0.62, 12, func(i: int):
		var P := PackedVector3Array(); var Q := PackedVector3Array(); var c: Vector3 = target.center(); var n := 22
		for k in n: var a := k * 2.399 + i; var x := c + Vector3(cos(a), 0, sin(a)) * (4.0 + 13.0 * sqrt(float(k) / n)) + Vector3(0, 11.0 + 3.0 * sin(k * 1.7), 0); P.append(x); Q.append((c + Vector3(cos(a), 0, sin(a)) * (4.0 + 13.0 * sqrt(float(k) / n)) * 0.35 - x))
		_v({"f": "list", "at": c, "p": P, "q": Q, "s": 0.0, "a": 26.0, "r0": 0.0, "life": 1.55, "size": 0.72, "look": 1, "c": 10, "c2": 5}))
	_every(1.1, 7, func(i: int): _v({"wait": 1.4, "f": "ring", "at": _from(), "u": _dir(i * 0.26 + 0.5), "n": 60, "star": 6.0, "amp": 0.4, "s": 9.0, "life": 6.0, "size": 0.52, "look": 1, "c": 10}); for r in 4: _v({"f": "ring", "at": _from(), "u": _dir(i * 0.26), "n": 6, "s": 7.0 + r * 3.0, "life": 6.0, "size": 0.9, "look": 3, "c": 10, "c2": 9}))
	return 8.2
func _s_bluescreen() -> float:      # the picture freezes. You do not. And then the windows fall out
	_every(0.30, 26, func(i: int): _v({"f": "ring", "at": _from(), "u": _dir(i * 0.23), "n": 34, "s": 12.0, "life": 5.6, "size": 0.58, "look": [2, 0][i % 2], "c": 9, "c2": 5}))
	for k in 3: sched(1.9 + k * 2.3, func(): _act("time", [0.0, 1.05])); sched(2.1 + k * 2.3, _windows)
	return 8.4
func _windows() -> void:
	if not is_instance_valid(target): return
	var g := randi_range(0, 2)
	for x in range(-4, 5):
		for z in range(-4, 5):
			var q := _gnd(_mid() + Vector3(x * 11.0, 0, z * 11.0)); if posmod(x + z + g, 3) != 0 or Vector2(q.x, q.z).length() > arena_r: continue
			_hurl("window", q + Vector3(0, 34, 0), q + Vector3(0, 0.2, 0), 0.95, 5.4, 30.0, 0.0, 4)
func _s_deepfake() -> float:      # which one of them is me? All of them, as far as you are concerned
	var a0 := randf() * TAU; var at := range(3).map(func(k): return _mid() + _dir(a0 + k * TAU / 3.0) * 27.0); _act("fakes", [at, 7.6]); Net.cast_all("toastx", ["Is that you?"])
	_every(0.24, 30, func(i: int): var o: Vector3 = at[i % 3]; o.y = _eye(); _v({"f": "ring", "at": o, "u": _to(o, 0.2), "n": 9 + i % 4, "arc": 1.5, "s": 12.0, "r0": 1.6, "life": 5.4, "size": 0.56, "look": 1, "c": 6, "c2": 4}); if i % 3 == 0: _v({"f": "ball", "at": _from(), "turn": i * 0.3, "n": 90, "s": 10.0, "life": 5.6, "size": 0.6, "c": 6, "c2": 5}), 0.9); return 8.0
func _s_terms() -> float:      # ninety-seven paragraphs, both sides of the paper, and she stamps every page with you on it
	_every(0.40, 19, func(i: int): var u := _dir(PI * 0.5 * (i % 2)); _v({"f": "wall", "at": Vector3(target.global_position.x, _y() + 1.0, target.global_position.z) - u * 28.0, "u": u, "n": 32, "step": 1.35, "h": 2, "gaps": _holes(30), "s": 10.0, "life": 5.6, "size": 0.44, "look": 2, "c": 2, "c2": 1}))
	_every(0.75, 10, func(i: int): for p in _alive(): var g := _gnd(p.global_position + p.velocity * 0.5); _hurl("stamp", g + Vector3(0, 32, 0), g, 0.95, 4.4, 32.0, 0.0); for k in 2: var d := _dir(PI * 0.25 + i * 0.3 + k * PI * 0.5); _line(g - d * 14.0, d, 28.0, 1.5, 0.95, 28.0), 0.9)
	return 8.2
func _holes(n: int) -> Array:
	var out := []; var g := randi_range(1, 4)
	while g < n: out.append(g); out.append(g + 1); g += randi_range(6, 9)
	return out
func _s_meltdown() -> float:      # one becomes two becomes four, and every one of them is a nuke
	for w: int in (2 if phase < 3 else 3): sched(0.5 + w * 2.3, func(): if is_instance_valid(target): var q := _gnd(Vector3(target.global_position.x, _y(), target.global_position.z).limit_length(arena_r - 6.0)); _hurl("nuke", q + Vector3(0, 60, 0), q, 1.35, 9.5, 44.0, 0.0, 1); _splash(q, 1.35, 44, 3, 3, 9.0); _chain_nuke(q, _dir(randf() * TAU), 0, 1.35))
	_every(0.50, 15, func(i: int): _v({"f": "ring", "at": _from(), "u": _dir(i * 0.4), "n": 30, "s": 8.0, "life": 6.4, "size": 0.62, "c": 8, "c2": 1})); return 8.4
func _chain_nuke(p: Vector3, d: Vector3, gen: int, t: float) -> void:
	if gen > 2: return
	sched(t * 0.72, func():
		for s: float in ([-1.05, 1.05, PI] if gen == 0 else [-0.5, 0.5]):
			var u := d.rotated(Vector3.UP, s); var q := p + u * 18.5; if Vector2(q.x, q.z).length() > arena_r + 4.0: continue
			q = _gnd(q); _hurl("nuke", q + Vector3(0, 50, 0), q, 1.05, 8.6, 40.0, 0.0, 1); _splash(q, 1.05, 18, 3, 3, 8.0); _chain_nuke(q, u, gen + 1, 1.05))
func _s_burnrate() -> float:      # the runway burns on both sides, and the sky has cleared everything for landing
	_every(0.16 if phase == 2 else 0.12, 44 if phase == 2 else 60, func(i: int): var q: Vector3 = _by(0.9, i % 5, 3.0, 30.0) if i % 5 < 2 else _spots(1, 3.0, 30.0)[0]; var big := i % 7 == 0; _hurl("meteor2" if big else "meteor", q + Vector3(26, 52, -30), q, 1.15, 7.0 if big else 4.0, 38.0 if big else 27.0, 0.0, 1); if big or i % 3 == 0: _splash(q, 1.15, 24 if big else 9, 0, 0, 10.0))
	_every(1.5, 5, func(i: int): var u := _dir(i * 1.1); var s := u.cross(Vector3.UP); for k in [-1.0, 1.0]: _line(_gnd(target.global_position) - u * 40.0 + s * k * 8.0, u, 80.0, 3.0, 1.0, 26.0, 1), 0.6); return 8.4
func _s_legacy() -> float:      # everything she fired comes back out of the past. Do not stand between then and now
	_every(0.15, 26, func(i: int): _v({"f": "ring", "at": _from(), "u": _dir(i * 0.21), "n": 17, "h": 2, "s": 11.0, "w": 0.8 * sin(i * 0.3), "life": 14.0, "size": 0.56, "look": 2 if i % 2 else 0, "c": 8, "c2": 2}))
	sched(4.4, func(): _act("time", [-1.0, 3.2])); _every(0.42, 9, func(i: int): for k in 4: _line(Vector3(position.x, _y() + 1.1, position.z), _dir(i * 0.24 + k * PI * 0.5), 110.0, 1.1, 0.95, 28.0, 4, true), 4.2); return 9.0
func _s_algorithm() -> float:      # she has read your build too, and she likes it. Both hands of it
	var al := _alive(); var p: Node3D = al[randi() % al.size()]; var b: Array = Game.build_of(p.pid)
	for hand in b.size():
		var s: Array = b[hand].filter(func(x): return x != "" and (Mods.get_mod(x).type != Mods.T.STATIC or x in ["boom", "cryo", "short"]) and not x in ["blink", "tele", "nuke", "p_heal", "drone", "dnd", "crosspromo", "decoy"]).map(func(x): return "slash" if Melee.swings(Mods.get_mod(x)) else Gags.plain(x)); if s.is_empty(): continue
		_every(0.55, 7, func(k: int): power.pot.cap = maxi(s.size(), 1); power.set_slots(s); power.mana = 99999; var tree := power.cast(); if not tree.is_empty() and is_instance_valid(p): var o := center() + _dir(k * 1.3) * 5.0; Net.cast_all("ecast", [eid, tree, o, _aim(p, o), randi(), minf(1.0, 60.0 / maxf(Boss.peak(tree) * dm, 1.0))]), 0.9 + hand * 0.27)
	_every(0.45, 17, func(i: int): var g := 4 + int(4.0 * sin(i * 0.6)) + 8; var u := _dir(0.9); _v({"f": "wall", "at": Vector3(target.global_position.x, _y() + 1.0, target.global_position.z) - u * 26.0, "u": u, "n": 24, "step": 2.0, "h": 3, "gaps": [g, g + 1], "s": 13.0, "life": 4.6, "size": 0.66, "look": 2, "c": 6, "c2": 5})); return 8.2
func _s_teapot() -> float:      # one lump or two? The pot is the size of a house, and she pours it out over you
	_act("pot", [7.6]); var at := [_gnd(target.global_position)]
	_every(0.115, 58, func(_i): var d := target.global_position - at[0] as Vector3; d.y = 0.0; at[0] = _gnd(at[0] + d.limit_length(1.15)); _act("pour", [at[0]]); if _i % 4 == 0: _tele(at[0], 3.4, 0.45, 30.0, 1), 1.2)
	_every(0.7, 10, func(i: int): _v({"f": "ring", "at": _from(), "u": _dir(i * 0.29), "n": 40, "star": 4.0, "amp": 0.25, "s": 8.6, "life": 6.6, "size": 0.62, "c": 1, "c2": 2}); for k in 2: _hurl("cup", _hand(), _spots(1, 5.0, 17.0)[0], 1.2, 4.2, 28.0, 12.0, 1)); return 8.0

# ------------------------------------------------------------------ what everybody sees
var airborne: Array = []; var things := {}; var copies: Array = []; var thorns: Array = []; var pot: Node3D; var tea: MeshInstance3D; var pot_t := 0.0; var pour := Vector3.ZERO; var pour_t := 0.0; var hold_t := 0.0
var leaves: Array = []; var flail: Array = []; var chain: Array = []; var reap: MeshInstance3D; var reap_t := 99.0; var reap_at := 0.0; var reap_c := Vector3.ZERO
const THINGS := ["house", "liner", "truck", "palm", "window", "stamp", "nuke", "meteor", "cup", "pot", "tea", "scythe", "thorn", "car0", "car1", "car2", "car3", "car4", "car5", "car6", "car7", "car8", "car9", "car10", "car11", "car12", "car13", "car14"]
const INK_WOOD := Color("a8602e")
func _thing(k: String) -> Mesh:
	if things.has(k): return things[k]
	var m := Mk.new(); var G := GL
	match k.rstrip("0123456789"):
		"car": Boss.car(m, int(k.trim_prefix("car")))
		"truck": Boss.truck(m)
		"liner": Boss.liner(m)
		"house":
			var wl := Color("f6ead6"); var rf := Color("c8542e"); m.box(Vector3(0, 2.0, 0), Vector3(6.2, 4.0, 5.0), wl); m.box(Vector3(0, 0.0, 0), Vector3(6.8, 0.5, 5.6), Color("9a948c")); m.box(Vector3(1.9, 6.1, 0.9), Vector3(0.9, 2.2, 0.9), Color("9b5a4a"))
			var a := Vector3(-3.7, 4.0, -3.1); var b := Vector3(3.7, 4.0, -3.1); var c := Vector3(0, 6.8, -3.1); var z := Vector3(0, 0, 6.2); m.tri(a, b, c, wl); m.tri(b + z, a + z, c + z, wl); m.quad(b, b + z, c + z, c, rf); m.quad(a + z, a, c, c + z, rf.darkened(0.1)); m.quad(a, a + z, b + z, b, rf.darkened(0.3))
			for q in [-1, 1]: for y in [-2.55, 2.55]: m.box(Vector3(q * 1.7, 2.6, y), Vector3(1.5, 1.2, 0.14), Color.WHITE); m.box(Vector3(q * 1.7, 2.6, y * 1.02), Vector3(1.2, 0.9, 0.12), G)
			m.box(Vector3(0, 1.3, -2.55), Vector3(1.2, 2.2, 0.14), Color("7a3a26"))
		"window":
			m.box(Vector3(0, 0, 0), Vector3(7.0, 0.35, 5.0), Color("2a5ad8")); m.box(Vector3(0, 0.05, -2.3), Vector3(7.2, 0.45, 0.7), Color("e8eef8")); m.box(Vector3(3.1, 0.3, -2.3), Vector3(0.45, 0.1, 0.4), Color("e0382e"))
			for q in [-0.7, 0.3]: m.box(Vector3(-2.2, 0.22, q), Vector3(0.36, 0.1, 0.36), Color.WHITE)
			for q in 5: m.box(Vector3(-0.9 + absf(q - 2) * 0.28, 0.22, -1.0 + q * 0.4), Vector3(0.3, 0.1, 0.42), Color.WHITE)
			for q in 4: m.box(Vector3(1.6, 0.22, -0.9 + q * 0.6), Vector3(2.4 - 0.5 * (q % 2), 0.1, 0.2), Color("bcd2ff"))
		"stamp":
			m.cyl(Vector3(0, 0.35, 0), 3.0, 3.0, 0.7, Color("7a3a26"), 18); m.cyl(Vector3(0, 0.0, 0), 2.8, 2.8, 0.25, Color("e0382e"), 18); m.cyl(Vector3(0, 0.9, 0), 2.7, 1.2, 0.6, INK_WOOD, 14); m.cyl(Vector3(0, 2.6, 0), 0.6, 0.75, 3.0, INK_WOOD, 12); m.ball(Vector3(0, 4.6, 0), Vector3(1.2, 1.0, 1.2), INK_WOOD, 12, 8); m.torus(Vector3(0, 1.25, 0), 1.15, 0.14, G, 18, 5)
		"scythe":      # the handle along +z, the blade across its end
			m.at(Vector3(0, 0, 9.0), Vector3(PI * 0.5, 0, 0)); m.cyl(Vector3.ZERO, 0.20, 0.26, 19.0, Color("4a2a20"), 8); for q in 5: m.torus(Vector3(0, -7.0 + q * 3.6, 0), 0.27, 0.08, Color("e0a850"), 10, 4)
			m.at(); for q in 14:
				var u := q / 14.0; var x := -u * 9.5; var z0 := 18.6 - 4.2 * u * u; var x1 := -(u + 1.0 / 14.0) * 9.5; var z1 := 18.6 - 4.2 * pow(u + 1.0 / 14.0, 2.0); var w0 := 2.0 * (1.0 - u * u); var w1 := 2.0 * (1.0 - pow(u + 1.0 / 14.0, 2.0))
				for y in [0.10, -0.10]: m.quad(Vector3(x, y, z0), Vector3(x1, y, z1), Vector3(x1, 0, z1 - w1), Vector3(x, 0, z0 - w0), Color("f4eee6") if y > 0 else Color("d8ccc0")); m.quad(Vector3(x, 0, z0 - w0), Vector3(x1, 0, z1 - w1), Vector3(x1, y * 0.5, z1 - w1 - 0.25), Vector3(x, y * 0.5, z0 - w0 - 0.25), G)
		"tea": m.cyl(Vector3.ZERO, 1.25, 0.75, 1.0, Color("b8581e"), 14, false); m.cyl(Vector3.ZERO, 0.75, 0.45, 1.0, Color("ffb45c"), 10, false)
		"thorn": for q in 5: m.at(Vector3(0.5 * sin(q * 2.2), 0, -5.6 + q * 2.9), Vector3(-0.35, 0, 0.4 * sin(q * 1.9))); m.cyl(Vector3(0, 1.3, 0), 0.62, 0.0, 3.4 + 0.9 * sin(q * 3.1), Color("5f4433"), 6); m.ball(Vector3(0.35, 0.9, 0), Vector3(0.5, 0.2, 0.35), Color("7fae4a"), 6, 4); m.torus(Vector3(0, 0.7, 0), 0.5, 0.06, G, 8, 4)
		"meteor": m.ball(Vector3.ZERO, Vector3.ONE, Color("4a2a26"), 9, 7, 0.16); for i in 9: m.ball(Vector3(sin(i * 2.4) * 0.8, cos(i * 1.7) * 0.8, cos(i * 2.4) * 0.8), Vector3.ONE * 0.34, G, 6, 4)
		"nuke": m.cyl(Vector3(0, 0, 0), 0.75, 0.75, 3.4, Color("f2e9da"), 14); m.ball(Vector3(0, -1.7, 0), Vector3(0.75, 1.2, 0.75), Color("e0622a"), 14, 8); m.cyl(Vector3(0, 0.5, 0), 0.79, 0.79, 0.4, Color("2a2226"), 14); m.cyl(Vector3(0, 1.8, 0), 0.55, 0.4, 0.5, G, 12); for i in 4: m.at(Vector3.ZERO, Vector3(0, i * PI * 0.5, 0)); m.box(Vector3(0.95, 1.5, 0), Vector3(0.9, 1.2, 0.12), Color("e0622a"), 0.6)
		"palm": m.ball(Vector3(0, 0, 0.6), Vector3(2.6, 0.8, 2.8), Color("d9a83a"), 12, 7); for i in 4: m.ball(Vector3(-1.8 + i * 1.2, 0, -3.0 - 0.6 * sin(i * 1.0 + 0.6)), Vector3(0.62, 0.55, 2.2), Color("e8bc52"), 8, 6); m.ball(Vector3(2.9, 0, -0.4), Vector3(0.75, 0.6, 1.7), Color("e8bc52"), 8, 6); m.torus(Vector3(0, -0.7, 0.4), 1.4, 0.18, G, 20, 5)
		"cup": m.cyl(Vector3(0, 0.0, 0), 0.7, 1.3, 1.3, Color("fffaf2"), 16); m.cyl(Vector3(0, 0.62, 0), 1.18, 1.18, 0.08, G, 16); m.cyl(Vector3(0, -0.8, 0), 1.9, 1.7, 0.16, Color("fff2e0"), 18); m.at(Vector3(1.35, 0, 0), Vector3(PI * 0.5, 0, 0)); m.torus(Vector3.ZERO, 0.5, 0.12, Color("e0a850"), 12, 5)
		"pot": m.ball(Vector3.ZERO, Vector3(3.4, 2.7, 3.4), Color("fffaf2"), 22, 14); m.torus(Vector3(0, 0.2, 0), 3.42, 0.14, Color("e0a850"), 30, 5); m.cyl(Vector3(0, 2.55, 0), 1.7, 1.2, 0.5, Color("fff2e0"), 18); m.ball(Vector3(0, 3.2, 0), Vector3.ONE * 0.5, Color("e0622a"), 10, 7); m.cyl(Vector3(0, -2.6, 0), 2.0, 2.2, 0.4, Color("e0a850"), 18); m.at(Vector3(-3.9, 0.3, 0), Vector3(PI * 0.5, 0, 0)); m.torus(Vector3.ZERO, 1.5, 0.3, Color("e0a850"), 18, 6); m.at(Vector3(3.8, 0.5, 0), Vector3(0, 0, -0.85)); m.cyl(Vector3(0, 0.6, 0), 0.95, 0.5, 3.4, Color("fffaf2"), 12); m.cyl(Vector3(0, 2.3, 0), 0.5, 0.62, 0.3, Color("e0a850"), 12); m.at(); for i in 12: var a := i * TAU / 12.0; m.ball(Vector3(sin(a) * 3.1, -0.9, cos(a) * 3.1), Vector3.ONE * 0.34, G, 7, 5)
	things[k] = m.mesh(); return things[k]
static var _stuff: ShaderMaterial
static func stuff() -> ShaderMaterial:
	if _stuff == null: _stuff = ShaderMaterial.new(); _stuff.shader = load("res://shaders/thrown.gdshader"); _stuff.set_shader_parameter("glow_col", Color("ff9a3c")); _stuff.set_shader_parameter("aura", Color(1.0, 0.62, 0.25, 0.35))
	return _stuff
func _prop(k: String, at: Vector3, size: float) -> MeshInstance3D: var m := MeshInstance3D.new(); m.mesh = _thing(k); m.material_override = Lady.stuff(); m.top_level = true; add_child(m); m.global_position = at; m.scale = Vector3.ONE * size; return m
const BIG := {"meteor2": 2.6, "meteor": 1.5, "nuke": 1.7, "palm": 2.1, "cup": 1.5, "house": 1.35, "window": 1.25, "stamp": 1.2, "liner": 1.5, "truck": 1.9}
func _toss(k: String, a: Vector3, b: Vector3, t: float, high: float, way := false) -> void: airborne.append([_prop(k.trim_suffix("2") if k == "meteor2" else k, a, BIG.get(k, 1.9 if way else 1.6)), k, a, b, t, 0.0, high, Fx.rv(), way])

func _rate() -> float: return 1.15 if Opus.has("haste") else 1.0
func _antics(dt: float) -> void:
	## Everything that flies, falls, pours or haunts the place.
	hold_t -= dt; if hold_t <= 0.0 and barrage.rate_to != _rate() and barrage.own == self: barrage.rate_to = _rate(); if hold_t > -0.5: Sfx.play("lady_bell", -9.0, 1.5)
	for i in range(airborne.size() - 1, -1, -1):
		var f: Array = airborne[i]; f[5] += dt; var u: float = f[5] / f[4]; var m: MeshInstance3D = f[0]; var k: String = f[1]; var kind := k.rstrip("0123456789")
		if u >= 1.0:
			m.queue_free(); airborne.remove_at(i); if f[8]: continue
			var at: Vector3 = f[3]; var far := World.I.cam_pos.distance_to(at)
			if kind == "nuke": _mushroom(at)
			else:
				var heavy: bool = k in ["meteor2", "palm", "house", "stamp"]; Fx.shell(at, {"meteor2": 9.0, "palm": 11.0, "house": 11.0, "stamp": 7.0}.get(k, 5.5), Color("ffb060"), 0.5, true); Fx.debris(at, {"cup": Color.WHITE, "house": Color("e8d0b0"), "window": Color("6a9aff")}.get(kind, Color("8a5a40")), 22 if k == "house" else 10, 11.0); Fx.sparks(at + Vector3.UP, Color("ffc070"), 10, 14.0)
				if k == "house": Fx.smoke(at, Color(0.6, 0.55, 0.5), 7, 3.0)
				Fx.I.add_shake(clampf((14.0 if heavy else 9.0) / maxf(far, 6.0), 0.0, 0.5)); Sfx.at("clang" if kind == "car" else "break" if kind in ["cup", "window"] else "boom_big" if heavy else "boom", at, -5.0, randf_range(0.7, 1.0))
			continue
		var fall := kind in ["palm", "window", "stamp"]; var p: Vector3 = (f[2] as Vector3).lerp(f[3], pow(u, 3.0) if fall else u); p.y += 4.0 * f[6] * u * (1.0 - u); m.global_position = p
		if f[8]: var d: Vector3 = f[3] - f[2]; m.rotation = Vector3(0, atan2(-d.x, -d.z), 0.06 * sin(f[5] * 9.0)); if randf() < 0.5: Fx.p(p, Vector3(randf_range(-3, 3), randf_range(2, 6), randf_range(-3, 3)), Color(1.0, 0.8, 0.5, 0.8), 0.6, 0.4, 0.1, 10.0); continue
		match kind:
			"car", "cup": m.rotate(f[7], dt * 7.0); if kind == "car" and randf() < 0.5: Fx.p(p, Vector3.ZERO, Color(0.3, 0.26, 0.28, 0.5), 0.7, 0.6, 1.6, 0.0, 0.0, 0.0)
			"house": m.rotation = Vector3(0.9 * sin(u * PI), f[7].x * 3.0 + u, 0.5 * sin(u * PI))
			"meteor": m.rotate(f[7], dt * 5.0); for q in 2: Fx.p(p + Fx.rv() * m.scale.x * 0.5, ((f[2] as Vector3) - f[3]).normalized() * 9.0, [Color("ff8a2f"), Color("ffd27a")][q], 0.55, 0.55 * m.scale.x, 0.1)
			"nuke": m.rotation.y += dt * 4.0; Fx.p(p + Vector3(0, 4.5, 0), Vector3(0, 6, 0), Color("ffb060"), 0.5, 0.9, 0.2)
			"palm": m.rotation.y = 0.6
	_swing(dt); _turning(dt)
	for i in range(thorns.size() - 1, -1, -1):
		var h: Array = thorns[i]; h[1] += dt; var n: MeshInstance3D = h[0]; n.visible = h[1] > h[2]; n.scale = Vector3(1, maxf(smoothstep(h[2], h[2] + 0.1, h[1]) * (1.0 - smoothstep(h[2] + 0.45, h[2] + 0.9, h[1])), 0.01), 1); if h[1] > h[2] + 0.9: n.queue_free(); thorns.remove_at(i)
	pot_t -= dt; pour_t -= dt
	if pot:
		var up := smoothstep(0.0, 0.8, pot_t); pot.visible = pot_t > 0.0; pot.global_position = pot.global_position.lerp(pour + Vector3(-9.0, 24.0 + 20.0 * (1.0 - up), 0), 1.0 - exp(-dt * 4.0)); pot.rotation.z = lerpf(pot.rotation.z, -0.75 if pour_t > 0.0 else 0.0, 1.0 - exp(-dt * 3.0))
		tea.visible = pour_t > 0.0 and pot_t > 0.0
		if pour_t > 0.0: var s := pot.global_transform * Vector3(5.6, 2.6, 0); tea.global_transform = Transform3D(Basis.looking_at(pour - s, Vector3.BACK) * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1.0 + 0.08 * sin(bt * 31.0), s.distance_to(pour), 1.0 + 0.08 * sin(bt * 37.0))), (s + pour) * 0.5); Fx.p(pour + Fx.rv(), Vector3(randf_range(-5, 5), randf_range(5, 11), randf_range(-5, 5)), Color("e08a4a"), 0.7, 0.4, 0.1, 20.0)
	for i in range(copies.size() - 1, -1, -1):
		var c: Array = copies[i]; c[1] -= dt; var n: Node3D = c[0]; if c[1] <= 0.0: n.queue_free(); copies.remove_at(i); continue
		n.position.y = _y() + 0.6 + 0.2 * sin(bt * 1.7 + i * 2.0); var pl: Node3D = Game.player; if pl: var o := pl.global_position - n.global_position; n.rotation.y = lerp_angle(n.rotation.y, atan2(-o.x, -o.z), dt * 4.0)
		if c[1] < 0.35 and c[1] + dt >= 0.35: for q in 40: Fx.p(n.global_position + Vector3(randf_range(-1.5, 1.5), randf_range(0, 5.6), randf_range(-1.5, 1.5)), Fx.rv() * 6.0, [Color("ff6ab0"), Color("ffb060")][q % 2], 1.0, 0.24, 0.1, 0.0, 1.0, 0.3, 0.0, 1.0, 4.0)
	if things.size() < THINGS.size() and t_in > 1.0 and (intro > 0.0 or intro <= 0.0 and card == ""): _thing(THINGS[things.size()])      # made ready one by one while nobody has to dodge anything

func _swing(dt: float) -> void:
	## The traffic jam on its chain, and the scythe. Whoever is in the way finds out for themselves, like with her shots.
	var pl: Player = Game.player; var hub := Vector3(position.x, _y() + 1.1, position.z)
	if not flail.is_empty():
		flail[3] += dt; var t: float = flail[3]; var secs: float = flail[2]; var out := smoothstep(0.0, 1.1, t); var a: float = flail[0] + flail[1] * (t if t > 1.1 else 1.1 - (1.1 - t) * 0.4)
		if chain.is_empty(): for i in 15: chain.append(_prop("truck" if i == 14 else "car%d" % i, hub, 1.35 if i == 14 else 1.5))
		var d := Vector3(sin(a), 0, cos(a)); var side := Vector3(d.z, 0, -d.x) * signf(flail[1])
		for i in chain.size():
			var r := (5.0 + i * 3.75) * out; var m: MeshInstance3D = chain[i]; m.global_position = hub + d * r - side * 0.0016 * r * r + Vector3(0, -0.9 + 0.35 * absf(sin(t * 9.0 + i * 1.3)) + (6.0 - 6.0 * out), 0); m.rotation = Vector3(0, a + 0.004 * r, 0.10 * sin(t * 11.0 + i))
			if randf() < 0.35: Fx.p(m.global_position, side * -6.0 + Vector3(0, 3, 0), [Color("ffb060"), Color("ffe0a0")][i % 2], 0.5, 0.35, 0.05, 8.0)
		Fx.beam(center(), hub + d * 5.0 * out, Color("ffd890"), 0.3, 0.05); if int(t * 2.2) != int((t - dt) * 2.2): Sfx.at("swing", hub + d * 12.0, 2.0, 0.45); Sfx.play("pass", -9.0, randf_range(0.85, 1.15))
		if pl and t > 1.1 and pl.can_be_hit() and Geometry3D.get_closest_point_to_segment(pl.center(), hub, hub + d * 58.0).distance_to(pl.center()) < 2.0: pl.hurt(38.0 * dm, 0, side * 20.0 + Vector3.UP * 13.0, self, false, "", ["hit", title()])
		if t > secs: flail.clear()
	elif not chain.is_empty():
		for m in chain: Fx.sparks(m.global_position, Color("ffc070"), 3, 12.0); m.queue_free()
		chain.clear()
	reap_t += dt
	if reap:
		var u := (reap_t - reap_at + 0.55) / 0.8; reap.visible = u > 0.0 and u < 1.25 or reap_t < reap_at; reap.global_position = Vector3(reap_c.x, _y() + 5.0 + 3.0 * (1.0 - smoothstep(0.0, 0.3, u)), reap_c.z); reap.rotation = Vector3(0, -1.2 + TAU * 1.05 * smoothstep(0.0, 1.0, u), 0); reap.scale = Vector3.ONE * 2.7 * smoothstep(0.0, 0.5, reap_t) * (1.0 - smoothstep(1.05, 1.25, u))
		if u > 0.0 and u < 1.0: for q in 4: Fx.p(reap.global_transform * Vector3(-q * 2.0, 0, 17.0), Vector3.ZERO, Color("fff0d0"), 0.35, 0.9, 0.1)

func _mushroom(at: Vector3) -> void:
	Fx.shell(at, 9.5, Color("fff0c8"), 0.55); Fx.shell(at + Vector3(0, 1, 0), 17.0, Color("ff9a4a"), 0.9, true); Fx.light(at + Vector3(0, 6, 0), Color("ffc070"), 9.0, 46.0, 0.7); Fx.I.add_shake(0.6); Sfx.at("boom_big", at, 2.0, 0.75); if Terrace.I: Terrace.I.flash(0.16)
	for i in 12: var h := i * 1.1; Fx.p(at + Vector3(randf_range(-1, 1), h, randf_range(-1, 1)), Vector3(0, 7, 0), Color(1.0, 0.62, 0.28, 0.8) if i % 2 else Color(0.35, 0.26, 0.26, 0.6), 1.6, 1.6, 2.8, 0.0, 0.8, 0.2, 0.0, 2.0)
	for i in 14: var a := i * TAU / 14.0; Fx.p(at + Vector3(sin(a) * 1.5, 12.0, cos(a) * 1.5), Vector3(sin(a) * 6.0, 2.5, cos(a) * 6.0), Color(1.0, 0.56, 0.24, 0.85) if i % 2 else Color(0.42, 0.3, 0.3, 0.7), 1.8, 2.2, 4.4, 0.0, 1.1, 0.2, 0.0, 2.0)

func _antic(n: String, a: Array) -> void:
	match n:
		"hurl": _toss(a[0], a[1], a[2], a[3], a[4]); rig.atk = 1.0; if not a[0].begins_with("meteor") and a[1].y < 30.0: Sfx.at("swing", a[1], -4.0, 0.6)
		"send": _strike("cast", 1.0); Sfx.play("pass", 0.0, 0.6 if a[0][0] == "liner" else 0.9); for i in a[0].size(): _later(a[3] + i * 0.13, func(): _toss(a[0][i], a[1], a[1] + a[2] * 124.0, 1.55, 0.0, true))
		"flail": flail = [a[0], a[1], a[2], 0.0]; _strike("cast", a[2]); Sfx.play("roar_gridlock", -8.0, 1.1)
		"stomp": _strike("cast", 0.8); Fx.shell(_gnd(position), 14.0, Color("b8e06a"), 0.6, true); Fx.I.add_shake(0.25); Sfx.play("boom", -6.0, 0.6)
		"thorn": var h := _prop("thorn", a[0] + a[1] * 8.0, 1.0); h.rotation.y = atan2(a[1].x, a[1].z); h.visible = false; thorns.append([h, 0.0, a[2]])
		"reap":
			if reap == null: reap = _prop("scythe", arena, 2.7)
			reap_t = 0.0; reap_at = a[0]; reap_c = a[1]; _strike("cast", a[0] + 0.3); _later(a[0] - 0.3, func(): Sfx.play("swing", 2.0, 0.4))
		"time":
			barrage.rate_to = a[0]; hold_t = a[1]; Sfx.play("lady_wipe", -5.0, 0.6 if a[0] == 0.0 else 1.6); if Terrace.I: Terrace.I.flash(0.35)
		"fakes": for q in a[0].slice(0, 3 if Game.settings.quality > 1 else 1): _copy(q, a[1])
		"pot":
			if pot == null: pot = _prop("pot", position, 1.5); tea = _prop("tea", position, 1.0)
			pot_t = a[0]; pour = position; pour_t = 0.0; pot.global_position = position + Vector3(-9, 60, 0); Sfx.play("lady_bloom", -6.0, 1.4)
		"pour": pour = a[0]; pour_t = 0.25
		"leaf":
			var m := MeshInstance3D.new(); m.mesh = _leaf(a[2]); m.material_override = Lady.stuff(); m.top_level = true; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); m.global_position = a[0]; var rings: Array = a[2].map(func(h): return Combat.I._tele_node(a[0] + a[1] * h[0] + (a[1] as Vector3).cross(Vector3.UP) * h[1], HOLE - 0.4, Color("ffd23f"))); leaves.append([m, a[0], a[1], a[2], a[3], 0.0, rings, false]); _strike("cast", a[3]); Sfx.play("lady_page", 2.0, 0.5)
const HOLE := 4.4
func _leaf(holes: Array) -> ArrayMesh:
	## Lies along +z from its edge, with lines of writing on it. What is near a hole is not there.
	var m := Mk.new(); var st := 2.0; var ink := Color("2a2440")
	for i in 17: for j in range(-15, 15):
		var z := (i + 0.5) * st; var x := (j + 0.5) * st; if holes.any(func(h): return Vector2(z - h[0], x + h[1]).length() < HOLE): continue
		m.box(Vector3(x, 0, z), Vector3(st, 0.12, st), Color("fbf3e2")); if i % 2 == 1 and absi(j) < 13 and (j * 7 + i * 5) % 9 > 1: m.box(Vector3(x, 0, z), Vector3(st * 0.9, 0.2, 0.5), ink)
	return m.mesh()
func _turning(dt: float) -> void:
	for i in range(leaves.size() - 1, -1, -1):
		var l: Array = leaves[i]; l[5] += dt; var u: float = minf(l[5] / l[4], 1.0); var d: Vector3 = l[2]; var m: MeshInstance3D = l[0]; var up := PI * (1.0 - pow(u, 2.2)); var gone: float = smoothstep(l[4] + 0.5, l[4] + 0.9, l[5])
		m.global_transform = Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)) * Basis(Vector3.RIGHT, -up) * Basis.from_scale(Vector3(smoothstep(0.0, 0.35, l[5]) * (1.0 - gone) + 0.001, 1, 1)), (l[1] as Vector3) + Vector3.UP * 0.12)
		for q in l[6]: if is_instance_valid(q): q.material_override.set_shader_parameter("prog", u)
		if u >= 1.0 and not l[7]:
			l[7] = true; for q in l[6]: if is_instance_valid(q): q.queue_free()
			Fx.I.add_shake(0.6); Sfx.play("boom_big", -3.0, 0.9); Sfx.play("lady_page", 2.0, 0.7); if Terrace.I: Terrace.I.pulse(1.5)
			for q in 26: Fx.p((l[1] as Vector3) + d * randf_range(0, 34) + d.cross(Vector3.UP) * randf_range(-30, 30) + Vector3.UP * 0.3, Fx.rv() * 5.0 + Vector3.UP * 4.0, Color("fff4de"), 1.0, 0.4, 0.2, 6.0, 1.0, 0.2, 0.0, 1.0, 4.0)
			var p := Game.player; if p and p.can_be_hit() and p.global_position.y < _y() + 9.0:
				var o := p.global_position - (l[1] as Vector3); var z := o.dot(d); var x := o.dot(d.cross(Vector3.UP)); if z > 0.0 and z < 34.0 and absf(x) < 30.0 and not l[3].any(func(h): return Vector2(z - h[0], x - h[1]).length() < HOLE): p.hurt(46.0 * dm, 0, Vector3.DOWN * 6.0, self, false, "", ["hit", title()])
		if gone >= 1.0: m.queue_free(); leaves.remove_at(i)
func _later(t: float, f: Callable) -> void: get_tree().create_timer(t).timeout.connect(func(): if is_instance_valid(self) and is_inside_tree() and not safe(): f.call())
func _copy(q: Vector3, secs: float) -> void:
	var g := Node3D.new(); g.top_level = true; add_child(g); g.position = q; g.scale = Vector3.ONE * S; copies.append([g, secs]); Fx.shell(q + Vector3(0, 3, 0), 7.0, Color("ff8ac0"), 0.6)
	var copy := dress_up(g)
	copy.book.visible = false

func on_act(n: String, a: Array) -> void:
	if n == "jinx": Jinx.come(self, a); return
	if ploy.heard(n, a): return
	match n:
		"v": barrage.add(a[0]); if spread < 0.5: rig.atk = maxf(rig.atk, 0.5); if a[0].get("wait", 0.0) <= 0.0: Sfx.at("lady_shot", a[0].at, -15.0, 0.8 + 0.1 * float(a[0].get("look", 0)))
		"spell": card = a[0]; card_t = 0.0; card_len = a[1]; _strike("cast", 1.4); hud.spell(Loc.t(CARDS[card][0])); Sfx.play("lady_spell", -5.0); if Terrace.I: Terrace.I.pulse(1.0); Fx.shell(center(), 9.0, rig.glow, 0.6, true)
		"say": say(a[0])
		"think": _strike("think", a[0]); Sfx.play("lady_think", -3.0)
		"marks": for q in a[0]: var m := MeshInstance3D.new(); m.mesh = parts.halo; m.material_override = rig.mat; m.top_level = true; add_child(m); m.global_position = q + Vector3(0, 4.4 * K, 0); m.scale = Vector3.ONE * 0.01; marks.append([m, float(a[1])])
		"mock":      # everybody thinks so, and she does as well
			rest_t = MOCK + 0.6; mock_t = 0.0; card = ""; hud.card_t = 99.0; barrage.wipe(); _clear(); Jinx.wipe(self); Sfx.play("lady_wipe", 0.0); Fx.shell(center(), 70.0, Color("fff0d0"), 2.0, true); if Terrace.I: Terrace.I.set_act(4); Terrace.I.flash(0.7); Terrace.I.pulse(3.0)
		"phase":
			mock_t = -1.0; open_t = 0.0; opus().fresh_part(); Jinx.wipe(self); hud.cut(a[0]); hud.card_t = 99.0; phase = a[0]; rest_t = BETWEEN; card = ""; barrage.wipe(); _strike("open", BETWEEN - 0.6); Fx.I.add_shake(1.0); Sfx.play("lady_wipe", 0.0); Sfx.play("lady_bell", -2.0); Fx.shell(center(), 60.0, rig.glow, 1.4, true); Fx.shell(center(), 20.0, Color.WHITE, 0.8); _clear(); if phase == 4: Sfx.play("lady_page", 3.0, 0.4)
			if Terrace.I: Terrace.I.set_act(5 if phase == 4 else phase); Terrace.I.flash(0.9); Terrace.I.pulse(3.0)
		"bow": bow_t = 0.0; mock_t = -1.0; Jinx.wipe(self); opus().still = false; card = ""; Story.note("claude_won"); hud.card_t = 99.0; barrage.wipe(); _clear(); Sfx.play("lady_wipe", 0.0); Fx.shell(center(), 70.0, Color("fff0d0"), 2.0, true); if Terrace.I: Terrace.I.set_act(4); Terrace.I.flash(0.7); Terrace.I.pulse(3.0)
		"hurl", "send", "flail", "stomp", "thorn", "reap", "time", "fakes", "pot", "pour", "leaf": _antic(n, a)
		_: super(n, a)
func _clear() -> void:      # beams that are still to come do not outlive the spell
	for t in Combat.I.teles: if t.has("c") and t.c.get("src") == self: t.dmg = 0.0; t.fx = "none"; t.dur = minf(t.dur, t.t + 0.05)
	for m in marks + copies: m[1] = minf(m[1], 0.4)
	for f in airborne: f[0].queue_free()
	airborne.clear(); for l in leaves: l[0].queue_free(); for q in l[6]: if is_instance_valid(q): q.queue_free()
	leaves.clear(); pot_t = minf(pot_t, 0.5); pour_t = 0.0; barrage.rate_to = _rate(); hold_t = 0.0
	flail.clear(); reap_t = 99.0
func _strike(p: String, t: float) -> void: pose = p; pose_t = t
func say(k: String) -> void: if not said.has(k): said[k] = true; Story.bark("claude", k)

func _phase_at(less: float) -> int: return 1 + PARTS.slice(1).filter(func(q): return hpf <= q - less + 0.0001).size()
func visuals(dt: float) -> void:
	bt += dt; t_in += dt
	if t_in < 0.6 and hpf < 0.985 and not late: late = true; intro = 0.0; t_in = 99.0; ghost = 0.0; bud.visible = false; phase = _phase_at(0.0); if Terrace.I: Terrace.I.set_act(5 if phase == 4 else phase)      # joined in the middle of it: no entrance
	var was := intro; intro = maxf(intro - dt, 0.0); rest_t = maxf(rest_t - dt, 0.0); pose_t = maxf(pose_t - dt, 0.0); card_t += dt; if bow_t >= 0.0: bow_t += dt
	if pose_t <= 0.0: pose = "idle"
	var ph := _phase_at(0.002); wrong = wrong + dt if ph > phase and intro <= 0.0 else 0.0      # a word that got lost on the way
	if wrong > 1.5: phase = ph; if Terrace.I: Terrace.I.set_act(5 if ph == 4 else ph)
	var mv := position - last_pos; last_pos = position; if Net.is_host: rig.position = smooth.at(position) - position
	rig.rotation.y = yaw; rig.atk = move_toward(rig.atk, 0.0, dt * 2.2)
	_show_seal(dt); ploy.show(dt); if mock_t >= 0.0: _mock(dt)
	if was > 0.0: _entrance(ENTRY - intro, dt)
	elif cam: _curtain()
	if Game.player and Game.player.down and bow_t < 0.0 and not Game.all_down(): say("down")
	if bow_t >= 0.0: _goodbye(dt)
	_body(dt, mv); _antics(dt)

func _body(dt: float, mv: Vector3) -> void:
	var t := bt; var ease_: Callable = func(s: float) -> float: return 1.0 - exp(-dt * s)
	lift = lerpf(lift, 0.0 if bow_t > 0.6 else (0.48 if mock_t > 0.5 else 1.0 if opus().still else [0.0, 0.8, 1.8, 4.2, 3.0][phase]) + (1.2 if pose in ["open", "think"] else 0.0), ease_.call(1.6))
	spread = lerpf(spread, 1.0 if pose == "open" else 0.55 if pose == "cast" else 0.0, ease_.call(7.0)); halo_k = lerpf(halo_k, 0.0 if intro > 0.0 or bow_t > 2.0 else [0.0, 0.0, 0.62, 0.95, 1.15][phase] + 0.25 * spread, ease_.call(2.0)); wing_k = lerpf(wing_k, 1.0 if phase >= 3 and bow_t < 1.5 and mock_t < 1.5 else 0.0, ease_.call(1.5))
	var sp := mv / maxf(dt, 0.001); drag = drag.lerp((Basis(Vector3.UP, -yaw) * -sp * 0.10 + Vector3(0, 0.10 * lift + 0.45 * spread, 0.22 + 0.35 * spread)).limit_length(1.0), ease_.call(3.0)); rig.mat.set_shader_parameter("drag", drag); rig.mat.next_pass.set_shader_parameter("drag", drag); var sw := 1.0 + 0.8 * spread + 0.35 * (phase - 1); rig.mat.set_shader_parameter("sway", sw); rig.mat.next_pass.set_shader_parameter("sway", sw)
	var lean := Basis(Vector3.UP, -yaw) * sp; root.scale = Vector3.ONE * S; if intro <= 0.0 and bow_t < 0.0 and not (mock_t > 1.6 and mock_t < 4.0): root.position = Vector3(0, lift + 0.12 * sin(t * 1.5), 0); root.rotation = Vector3(clampf(lean.z * 0.028, -0.3, 0.3) - 0.06 * spread, 0, clampf(-lean.x * 0.026, -0.25, 0.25))
	# her eyes follow you
	var pl: Node3D = Game.player; var want := Vector2.ZERO
	if pl and bow_t < 3.0: var o: Vector3 = (rig.global_transform.affine_inverse() * pl.center()) - Vector3(0, 1.14 * S + lift, 0); want = Vector2(clampf(atan2(-o.x, -o.z), -0.75, 0.75), clampf(atan2(o.y, Vector2(o.x, o.z).length()), -0.42, 0.5))
	look = look.lerp(want, ease_.call(4.0)); nodes.head.rotation = Vector3(look.y * 0.8 - 0.10 * spread + 0.03 * sin(t * 0.9), look.x, 0.05 * sin(t * 0.7) + (0.10 if pose == "think" else 0.0))
	blink -= dt; var shut := blink < 0.0 or pose == "think" or bow_t > 3.2 and bow_t < 5.0; nodes.lids.visible = shut; nodes.eyes.visible = not shut; if blink < -0.13: blink = randf_range(1.8, 5.5)
	# one hand conducts, the other holds the book, until the book holds itself
	var beat := sin(t * TAU * 1.4) * (0.10 + 0.12 * float(card != "")); var ar := Vector3(beat + 0.35 * rig.atk, 0.10 * sin(t * 1.1), 0.08 * sin(t * 1.4)); var al := Vector3(0.04 * sin(t * 1.3), 0.0, 0.03 * sin(t * 1.1)); var free := maxf(spread, 0.75 if phase > 1 else 0.0)
	nodes.armr.rotation = ar.lerp(Vector3(0.35, -0.55, 0.95), spread); nodes.arml.rotation = al.lerp(Vector3(0.45, 0.65, -1.15), spread).lerp(Vector3(0.15, 0.35, -0.45), clampf(free - spread, 0.0, 1.0))
	var fly := smoothstep(0.0, 1.0, free)
	var palm: Vector3 = nodes.arml.transform * (BOOK_HOME - nodes.arml.position)
	var up := Vector3(-0.735 + 0.03 * sin(t * 0.8), 0.99 + 0.05 * sin(t * 1.7), -0.40)
	var hover := Vector3(0.58, PI + 1.05 + 0.22 * sin(t * 0.7), 0.12 * sin(t * 1.1))
	nodes.book.position = palm.lerp(up, fly)
	nodes.book.rotation = BOOK_READING.lerp(hover, fly)
	nodes.book.scale = Vector3.ONE * (1.0 + 0.5 * fly)
	nodes.halo.scale = Vector3.ONE * maxf(halo_k, 0.001); nodes.halo.rotation.z = t * (0.22 + 0.2 * phase); nodes.halo.visible = halo_k > 0.02; sigil.scale = Vector3.ONE * maxf((1.6 + 0.7 * phase) * (0.75 + 0.35 * spread) * (1.0 - ghost) * (0.0 if bow_t > 1.0 else 1.0), 0.001); sigil.rotation.z = -t * 0.5; sigil.position.y = 0.07
	for f in wings:
		var d: float = f.get_meta("d"); var i: int = f.get_meta("i"); f.visible = wing_k > 0.02; f.rotation = Vector3(0.30 + 0.05 * i, 0, -d * (0.55 + i * 0.27 + 0.10 * sin(t * 1.6 - i * 0.35) + 0.18 * spread)); f.scale = Vector3(1.35, [1.05, 1.25, 1.34, 1.26, 1.10, 0.90, 0.70][i], 1.35) * maxf(wing_k, 0.001)
	for i in sheets.size():      # pages that circle her
		var q: Node3D = sheets[i]; q.visible = ghost < 0.5 and i < 3 + phase * 3; var a := t * (0.55 + 0.12 * phase) + i * TAU / sheets.size(); var r := 0.72 + 0.10 * sin(t * 0.9 + i) + 0.5 * spread + 0.10 * phase; q.position = Vector3(sin(a) * r, 1.0 + 0.42 * sin(i * 2.3 + t * 0.5), cos(a) * r); q.rotation = Vector3(0.4 * sin(t + i), a + PI * 0.5 + 0.4 * sin(t * 1.3 + i), 0.5 * cos(t * 0.8 + i * 1.7))
	for i in range(marks.size() - 1, -1, -1):
		var m: Array = marks[i]; m[1] -= dt; m[0].scale = Vector3.ONE * maxf(2.6 * smoothstep(0.0, 0.5, m[1]) * minf(m[0].scale.x / 2.6 + dt * 2.5, 1.0), 0.002); m[0].rotation = Vector3(0, atan2(m[0].global_position.x, m[0].global_position.z), t * 1.4); if m[1] <= 0.0: m[0].queue_free(); marks.remove_at(i)
	ghost = clampf(ghost, 0.0, 1.05); rig.mat.set_shader_parameter("dissolve", ghost); rig.mat.next_pass.set_shader_parameter("dissolve", ghost); rig.mat.set_shader_parameter("dusk", wing_k * 0.6)
	rig.fx(flash * 0.10, Color(1.0, 0.86, 0.5, 0.9) if safe() else Color(rig.glow, 0.16 + 0.14 * phase + 0.4 * rig.atk)); if pose == "think": _gather()
	if phase >= 3 and bow_t < 0.0 and randf() < 0.7 * Fx.I.detail: Fx.p(global_position + Vector3(randf_range(-2, 2), lift + randf_range(0, 5), randf_range(-2, 2)), Vector3(randf_range(-1, 1), randf_range(1.5, 4), randf_range(-1, 1)), Color("ffb45a"), 1.4, 0.16, 0.03)
func _gather() -> void: for i in 3: var o := Fx.rv() * randf_range(9, 16); Fx.p(center() + o, -o * 1.1, Color("ffd890"), 0.85, 0.12, 0.34, 0.0, 0.0, 1.0, 0.8)

# ------------------------------------------------------------------ the theatre
func _at(t: float, x: float, dt: float) -> bool: return t >= x and t - dt < x
func _watching() -> bool: return Game.player != null and not Game.player.down and Game.player.global_position.distance_to(arena) < 210.0

func _entrance(t: float, dt: float) -> void:
	## A storm of pages over the book, a bud of light that opens, and she steps out of it.
	var c := Vector3(position.x, _y(), position.z)
	if _at(t, 0.5, dt) and Net.is_host: _talk("door")      # out of the storm, before you can see her
	if _at(t, 0.0, dt) or t <= dt: Sfx.play("lady_page", -2.0); Sfx.play("lady_rise", -6.0, 1.3)
	if t < 4.4: for i in 5: var a := t * 5.0 + i * TAU / 5.0; var h := fmod(t * 5.0 + i * 1.7, 12.0); var r := 5.5 - h * 0.28; Fx.p(c + Vector3(sin(a) * r, h, cos(a) * r), Vector3(cos(a) * 9.0, 4.5, -sin(a) * 9.0), Color("fff4de") if i % 2 else Color("ffb866"), 1.2, 0.26, 0.20, 0.0, 0.4, 0.15, 0.0, 1.0, randf_range(-5, 5))
	_petals(smoothstep(0.6, 2.8, t), smoothstep(3.1, 4.5, t), smoothstep(5.0, 6.0, t), t)
	if _at(t, 3.15, dt): Sfx.play("lady_bloom", 0.0); Fx.shell(c + Vector3(0, 7, 0), 34.0, Color("ffd890"), 1.2, true); Fx.shell(c + Vector3(0, 7, 0), 13.0, Color("fff4d8"), 0.7); Fx.I.add_shake(0.8); if Terrace.I: Terrace.I.flash(0.55)
	if t > 3.1 and t < 6.0: for i in 4: Fx.p(c + Vector3(0, 6.5, 0) + Fx.rv() * 2.5, Fx.rv() * randf_range(3, 11) + Vector3(0, 2, 0), [Color("ff8a3c"), Color("ffc27a"), Color("fff0d0")][i % 3], randf_range(1.2, 2.6), 0.24, 0.12, 2.0, 1.3, 0.2, 0.0, 1.0, randf_range(-5, 5))
	ghost = 1.05 * (1.0 - smoothstep(3.3, 5.2, t)); var k := smoothstep(3.2, 6.3, t); root.position = Vector3(0, lerpf(6.6, 0.35, k) * K, 0); root.rotation = Vector3(0, TAU * (1.0 - smoothstep(3.2, 6.6, t)), 0)
	if t > 3.2 and t < 6.0: pose = "open"; pose_t = 0.3
	if _at(t, 6.2, dt): Sfx.play("lady_bell", -4.0); if Terrace.I: Terrace.I.pulse(2.6)
	if _at(t, 6.2, dt): Fx.shell(c + Vector3(0, 0.3, 0), 46.0, Color("ffca7a"), 1.3, true); hud.name_t = 0.0
	if t > 6.5: _curtsy(sin(PI * clampf((t - 6.5) / 1.9, 0.0, 1.0)))
	if _watching() and t < ENTRY - 0.25:
		if cam == null: cam = Camera3D.new(); cam.far = 1500.0; cam.top_level = true; add_child(cam); cam.make_current()
		Game.player.iframe = maxf(Game.player.iframe, 0.2)
		var e := smoothstep(0.0, 6.0, t); var a := lerpf(0.95, 0.14, e); var r := lerpf(25.0, 12.5, e) * K; var eye := c + Vector3(sin(a) * r, lerpf(2.4, 3.2, e) * K, cos(a) * r); var to := c + Vector3(0, lerpf(6.5, 4.4, smoothstep(3.0, 6.2, t)), 0) * K; var z := smoothstep(6.3, 7.6, t); eye = eye.lerp(c + Vector3(0.6, 4.2, 9.8) * K, z); to = to.lerp(c + Vector3(-2.25, 3.83, 0) * K, z); cam.fov = lerpf(58.0, 40.0, z)
		var sh := Fx.I.shake * 0.12; cam.look_at_from_position(eye + Fx.rv() * sh, to); World.I.cam_pos = eye
	elif cam: _curtain()

func _petals(grown: float, open: float, gone: float, t: float) -> void:
	## The bud of light she comes out of.
	bud.visible = grown > 0.0 and gone < 1.0; bud.position = Vector3(0, 4.2 * K, 0); bud.rotation.y = t * 0.6
	for f in bud.get_children(): var q: int = f.get_meta("q"); var tilt := lerpf(0.10 + 0.10 * q, 1.15 + 0.42 * q, open) + 0.03 * sin(t * 6.0 + q); f.basis = Basis(Vector3.UP, f.get_meta("a")) * Basis(Vector3.RIGHT, -tilt) * Basis.from_scale(Vector3(22, 8.5 - q * 0.8, 9) * K * maxf(grown * (1.0 - gone * 0.4), 0.001)); f.position = Vector3(0, -gone * 1.5, 0); f.scale *= maxf(1.0 - gone, 0.001)

func _curtsy(k: float) -> void: root.rotation.x = -0.20 * k; root.position.y = (0.35 - 0.22 * k) * K; nodes.head.rotation.x = -0.30 * k; pose = "open" if k > 0.25 else "idle"; pose_t = 0.1

func _curtain() -> void:
	cam.queue_free(); cam = null; var p := Game.player; if p and is_instance_valid(p.cam): p.cam.make_current()

func _mock(dt: float) -> void:
	## The bow she takes when she believes that this was it. Then the light behind her tears along a line.
	mock_t += dt; var t := mock_t; if t > 1.6 and t < 4.0: _curtsy(sin(PI * clampf((t - 1.6) / 2.4, 0.0, 1.0)))
	if _at(t, 1.2, dt): Sfx.play("lady_bell", -4.0, 0.8)
	if t > 0.8 and t < 4.6: for i in 3: Fx.p(global_position + Vector3(randf_range(-14, 14), randf_range(8, 16), randf_range(-14, 14)), Vector3(randf_range(-1, 1), -2.5, randf_range(-1, 1)), [Color("ff8a3c"), Color("ffc27a"), Color("fff4de")][i], 3.0, 0.22, 0.14, 0.0, 0.3, 0.2, 0.0, 1.0, randf_range(-4, 4))
	if t > 4.8:
		pose = "think"; pose_t = 0.2; if fmod(t, 0.16) < dt: var a := randf() * TAU; var q := Vector3(position.x, _y(), position.z) + _dir(a) * randf_range(10, 50); Fx.beam(q + Vector3.UP * 0.2, q + Vector3(randf_range(-8, 8), 44.0, randf_range(-8, 8)), Color(1, 1, 1), 0.3 + 0.5 * (t - 4.8), 0.25); Sfx.play("lady_page", -6.0, randf_range(0.6, 1.1)); Fx.I.add_shake(0.2)
func _goodbye(dt: float) -> void:
	var t := bow_t; root.position.y = lerpf(root.position.y, 0.1, 1.0 - exp(-dt * 2.0)); root.rotation.z = lerpf(root.rotation.z, 0.0, 1.0 - exp(-dt * 4.0))
	if t > 3.0 and t < 5.6: _curtsy(sin(PI * clampf((t - 3.0) / 2.6, 0.0, 1.0)))
	if _at(t, 7.4, dt): Sfx.play("lady_bloom", -5.0, 0.8)
	ghost = 1.05 * smoothstep(7.4, 10.6, t)
	if t > 7.2: for i in 5: Fx.p(global_position + Vector3(randf_range(-1.6, 1.6), randf_range(0, 6.0), randf_range(-1.6, 1.6)), Vector3(randf_range(-1, 1), randf_range(2, 6), randf_range(-1, 1)), [Color("ff8a3c"), Color("ffc27a"), Color("fff4de")][i % 3], randf_range(1.8, 3.4), 0.22, 0.12, -0.6, 0.3, 0.2, 0.0, 1.0, randf_range(-4, 4))
	if t > BOW - 0.4: over = true

func _exit_tree() -> void:
	super(); if cam: _curtain()
	if is_instance_valid(hud): hud.leave()
	if is_instance_valid(barrage): barrage.wipe(); barrage.own = null; barrage.rate_to = 1.0
	Opus.boon.clear(); if Terrace.I: Terrace.I.gloom = 0.0; Terrace.I.still = 0.0
	if Terrace.I and not over: Terrace.I.set_act(0)
	if Terrace.I and Terrace.called() and Game.poi: Game.poi.lectern(true)

# ------------------------------------------------------------------ on the screen: her name, the name of the spell, and the pictures between the phases
class Show extends Control:
	var lady: Lady
	var card := ""; var card_t := 99.0
	var act := 0; var act_t := 99.0
	var view: SubViewport; var bye := -1.0; var name_t := 99.0
	func _init() -> void: mouse_filter = MOUSE_FILTER_IGNORE; set_anchors_preset(PRESET_FULL_RECT)
	func spell(s: String) -> void: card = s; card_t = 0.0
	func cut(n: int) -> void: act = n; act_t = 0.0; card_t = 99.0; view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	func leave() -> void: bye = 1.2
	func _ready() -> void:      # her portrait: a small stage of its own that is only lit while it is shown
		view = SubViewport.new(); view.size = Vector2i(1300, 760); view.own_world_3d = true; view.transparent_bg = true; view.render_target_update_mode = SubViewport.UPDATE_DISABLED; view.msaa_3d = Viewport.MSAA_2X; add_child(view)
		var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0, 0, 0, 0); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color("e0b8b0"); e.environment.ambient_light_energy = 0.75; view.add_child(e)
		var s := DirectionalLight3D.new(); s.rotation = Vector3(-0.6, PI + 0.7, 0); s.light_color = Color("fff0dc"); s.light_energy = 1.2; view.add_child(s); var g := Node3D.new(); view.add_child(g)
		var was := lady.rig.mat; lady.rig.mat = Lady.skin(); var n := lady.dress_up(g); lady.rig.mat.set_shader_parameter("drag", Vector3(0.5, 0.5, 0.4)); lady.rig.mat.next_pass.set_shader_parameter("drag", Vector3(0.5, 0.5, 0.4)); lady.rig.mat = was
		n.armr.rotation = Vector3(0.1, -0.2, 0.25); n.head.rotation = Vector3(-0.06, 0.28, 0.08); n.book.visible = false; g.rotation.y = PI - 0.45; var c := Camera3D.new(); c.fov = 26.0; view.add_child(c); c.look_at_from_position(Vector3(0.03, 1.24, 3.2), Vector3(0.03, 1.06, 0))
	func _process(dt: float) -> void:
		card_t += dt; act_t += dt; name_t += dt
		if act_t > 3.2 and view.render_target_update_mode != SubViewport.UPDATE_DISABLED: view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		if bye > 0.0: bye = maxf(bye - dt, 0.01); if bye <= 0.01: queue_free()
		if not Game.playing: queue_free()
		queue_redraw()
	func _sun(p: Vector2, r: float, col: Color, turn: float) -> void:
		for i in 12: var a := turn + i * TAU / 12.0; var d := Vector2(cos(a), sin(a)); var s := Vector2(-d.y, d.x); var l := r * (1.0 if i % 2 == 0 else 0.68); draw_colored_polygon(PackedVector2Array([p + d * r * 0.24, p + d * l * 0.62 + s * r * 0.09, p + d * l, p + d * l * 0.62 - s * r * 0.09]), col)
		draw_circle(p, r * 0.15, col, true, -1, true)
	func _draw() -> void:
		var Z := size; if Game.ui_open: return
		if act_t < 3.4: _picture(Z)
		if name_t < 3.2:      # who you are looking at
			var a := smoothstep(0.0, 0.5, name_t) * smoothstep(3.2, 2.7, name_t); var k := 1.0 - pow(1.0 - clampf(name_t * 1.4, 0.0, 1.0), 3.0); var p := Vector2(Z.x * 0.075 - (1.0 - k) * 120.0, Z.y * 0.36); var fs := int(minf(Z.x * 0.062, 118.0)); var nm := Loc.t(Geo.BOSS_NAME.claude)
			_sun(p + Vector2(fs * 0.5, -fs * 1.35), fs * 0.8, Color(1.0, 0.58, 0.24, a), name_t * 0.5); Kit.text(self, p, nm, fs, Color(1.0, 0.97, 0.90, a), "head", 0, 0, 14); draw_rect(Rect2(p + Vector2(4, fs * 0.26), Vector2(Kit.width(nm, fs, "head") * k, 4.0)), Color(1.0, 0.72, 0.34, a)); Kit.text(self, p + Vector2(6, fs * 0.78), Loc.t(Geo.BOSS_SUB.claude), int(fs * 0.34), Color(1.0, 0.88, 0.66, a), "bold", 0, 0, 8)
		if card_t < 9.0 and card != "" and act_t > 3.0:
			var a := smoothstep(0.0, 0.2, card_t) * smoothstep(maxf(lady.card_len, 2.0) + 0.3 if is_instance_valid(lady) else 4.0, 1.6, card_t); a = maxf(a, 0.0); var big := 1.0 - smoothstep(0.9, 1.5, card_t); var k := 1.0 - pow(1.0 - clampf(card_t * 3.2, 0.0, 1.0), 3.0); var fs := int(lerpf(24.0, 42.0, big)); var w := Kit.width(card, fs, "head"); var y := lerpf(150.0, Z.y * 0.30, big); var x := lerpf(Z.x * 0.5, Z.x * 0.5, big) + (1.0 - k) * 320.0
			var q := smoothstep(0.0, 0.2, card_t) * (0.35 + 0.65 * big) if card_t < lady_len() else 0.0; if q > 0.01: Kit.slab(self, Rect2(x - w * 0.5 - 70, y - fs * 0.95, w + 140, fs * 1.42), Color(0.12, 0.04, 0.05, 0.62 * q), 16.0); draw_rect(Rect2(x - (w * 0.5 + 60) * k, y + fs * 0.42, (w + 120) * k, 2.0), Color(1.0, 0.76, 0.40, q)); _sun(Vector2(x - w * 0.5 - 32, y - fs * 0.32), fs * 0.62, Color(1.0, 0.62, 0.26, q), card_t * 1.2); _sun(Vector2(x + w * 0.5 + 32, y - fs * 0.32), fs * 0.62, Color(1.0, 0.62, 0.26, q), -card_t * 1.2); Kit.text(self, Vector2(x, y), card, fs, Color(1.0, 0.95, 0.86, q), "head", 1, 0, 8)
	func lady_len() -> float: return lady.card_len + 0.5 if is_instance_valid(lady) else 3.0
	func _picture(Z: Vector2) -> void:
		## Across the whole screen, for three seconds: her face, the number of the movement and its name.
		var t := act_t; var i := 1.0 - pow(1.0 - clampf(t * 2.6, 0.0, 1.0), 4.0); var o := smoothstep(2.6, 3.3, t); var h := Z.y * 0.44 * i * (1.0 - o); var y := Z.y * 0.46; if h < 2.0: return
		var sk := Z.y * 0.05; var bg := [Color(0.95, 0.52, 0.20), Color(0.20, 0.08, 0.30), Color(0.80, 0.18, 0.08), Color(0.16, 0.14, 0.22)][act - 1] as Color; draw_rect(Rect2(Vector2.ZERO, Z), Color(0.05, 0.01, 0.03, 0.45 * i * (1.0 - o)))
		draw_colored_polygon(PackedVector2Array([Vector2(0, y - h * 0.5 + sk), Vector2(Z.x, y - h * 0.5 - sk), Vector2(Z.x, y + h * 0.5 - sk), Vector2(0, y + h * 0.5 + sk)]), Color(bg, 0.94))
		for q in 26: var x := fposmod(q * 0.6180339 - t * (0.55 + 0.35 * (q % 3)), 1.0) * (Z.x + 500.0) - 300.0; var yy := y - h * 0.46 + fposmod(q * 0.381966, 1.0) * h * 0.92 + sk * (1.0 - 2.0 * x / Z.x); draw_line(Vector2(x, yy), Vector2(x + 240.0, yy - sk * 480.0 / Z.x), Color(1.0, 0.85, 0.55, 0.20), 2.0 + q % 3)
		_sun(Vector2(Z.x * 0.70, y - sk * 0.4), h * 0.92, Color(1.0, 0.72, 0.32, 0.24), t * 0.5)
		for q in [-1.0, 1.0]: draw_line(Vector2(0, y + q * h * 0.5 + sk), Vector2(Z.x, y + q * h * 0.5 - sk), Color(1.0, 0.80, 0.42), 5.0)
		var ph := h * 1.12; var pw := ph * 1300.0 / 760.0; var px := Z.x * 0.75 - pw * 0.5 + (1.0 - i) * 500.0 - t * 14.0; var top := y - h * 0.62; var src := Rect2(0, 0, 1300, 760); draw_texture_rect_region(view.get_texture(), Rect2(px, top, pw, ph), src, Color(1, 1, 1, 1.0 - o))
		var n: Array = Lady.ACT_NAME[act]; var tx := Z.x * 0.09 - (1.0 - i) * 400.0 + t * 12.0; Kit.text(self, Vector2(tx, y - h * 0.02), Loc.t(n[0]), int(minf(Z.y * 0.10, Z.x * 0.055)), Color(1, 0.97, 0.9, 1.0 - o), "head", 0, 0, 12); Kit.text(self, Vector2(tx + 4, y + h * 0.17), Loc.t(n[1]), int(minf(Z.y * 0.036, Z.x * 0.021)), Color(1.0, 0.86, 0.56, 1.0 - o), "bold", 0, 0, 6)
