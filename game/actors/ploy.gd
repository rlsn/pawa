class_name Ploy
extends RefCounted
## The times when nothing can hurt a boss. There are two kinds of them, and neither lasts longer than MOST seconds:
##   set pieces   it mends itself, hides, charges or looks for you, and each world boss asks for another way to deal with that: break something, stand
##                somewhere, lead it somewhere, send something back, remember something. Whoever manages it ends it early. Whoever does not sees it recover.
##   spell cards  one long pattern to get through, see Spellcard.
## Afterwards it reels: for a few seconds it does nothing and takes twice the damage. What to do and how far you are is under its health bar.
## They come by themselves every now and then. And there are marks along its health: whoever reaches one of them sooner than in a fight of LEAST seconds
## meets the next of these there and then. So no build, however strong, ends a fight faster than that, and everybody else hardly notices the marks.
##   The host decides everything and says so with Boss.on_act. Everybody makes the same things (Work) from that, and draws them by themselves.
## Seals (Floors.SEALS) are something else: they belong to the endless waves and stop all damage.

## boss: [name, what to do, icon, seconds, how often it attacks meanwhile]
const K := {
	"hoa": ["Home Improvement", "The toolboxes mend it. Smash all of them.", "p_layer", 18.0, 0.6],
	"hermit": ["Return to Sender", "Nothing gets through the shell. Hit its cannonballs and they fly back.", "bounce", 19.0, 0.0],
	"oldgrowth": ["Photosynthesis", "It feeds on sunlight. Stand in the light and keep it for yourself.", "p_batt", 19.0, 0.6],
	"headhunter": ["Final Interview", "It is about to look at you. Hide behind a gravestone.", "p_guard", 19.0, 0.0],
	"gridlock": ["Toll Road", "It only drives straight ahead. Get a toll booth between you and it.", "map", 19.0, 0.0],
	"innerpeace": ["Inner Balance", "Break both statues, one right after the other, or the first gets up again.", "if_alt", 19.0, 0.6],
	"meltdown": ["Core Temperature", "Close every valve: stand next to it until it has turned.", "sign", 19.0, 0.6],
	"abszero": ["Deep Freeze", "Thick ice protects it. Lead it to the heaters, or set it on fire.", "m_fire", 19.0, 0.6],
	"burnrate": ["Funding Round", "Money is on its way to it. Stop the carts before they arrive.", "coin", 19.0, 0.5],
	"bluescreen": ["Not Responding", "Only one window still works: the one that smiles. Hit that one.", "p_crit", 18.0, 0.6],
	"algorithm": ["Two-Factor Login", "Watch which pads light up, then step on them in the same order.", "chain", 19.0, 0.45],
	"terms": ["Void Where Prohibited", "Three wax seals on its body keep it in force. Break them.", "sign", 19.0, 0.6],
	"legacy": ["Please Insert Disk", "Pick up the disks and carry them to the drive.", "p_layer", 19.0, 0.6],
	"deepfake": ["Borrowed Light", "The clams light its lamp. They can only be hurt while they are open.", "p_crit", 19.0, 0.6],
}
const FED := ["hoa", "oldgrowth", "burnrate"]      # these have been mending themselves all along, so they get nothing more at the end
const LEAST := 200.0           # seconds a fight takes at least, counted while somebody fights
const MARKS := 12              # along its health
const MOST := 20.0; const SHORT := 10.0      # seconds of a spell card
const SPELL := 14.0            # of one that comes by itself
const FIRST := 11.0            # seconds into a fight
const AGAIN := [36.0, 27.0]    # and from the end of one to the next, by phase
const REEL := 6.0              # seconds it stays open
const OPEN := 2.0              # how much more it takes then
const MEND := 0.03             # of its health, when nobody had an answer
const NEAR := 3.6              # metres: to turn a valve, or to put a disk in
const WARM := 9.0              # around a heater
const SUN := 4.5               # around the light
const BLAST := 4.5             # of a cannonball
const GROW := 1.8              # seconds until the light is there
const SHINE := 3.4             # and how long it stays
const TURN := 2.2              # seconds for a valve
const TWIN := 6.0              # seconds between both statues
const WINK := 1.7              # seconds a clam stays open

var b: Boss
var on := false
var serial := 0
var have := 0.0; var goal := 1.0; var left := 0.0; var secs := 1.0
var works: Array[Work] = []
var suns: Array = []           # [place, seconds, who keeps the light away (everybody works that out), node]
var card := false              # it is a spell card, not a set piece
var gaze := -1.0; var gaze_all := 1.0      # seconds until it looks
# host only
static var pace := true        # tests can do without the marks
var mark := 0; var clock := 0.0; var due := false; var held := false; var turn := 0      # marks behind you, seconds fought, one has just been reached, this one is because of it, and how many there were
var next := FIRST
var t := 0.0; var n := 0; var told := 0.0; var was: Array = []
var run := ""; var dir := Vector3.ZERO; var lane := Vector3.ZERO
var order: Array = []; var stood := {}; var fresh := false; var lost := 0

func _init(own: Boss) -> void: b = own
func me() -> Array: return K[b.type] if not card else [Spellcard.title(b.type), "Nothing can hurt it until this is over. Get through it.", "halflife", secs, 0.0]
func rate() -> float: return 1.0 if not on else me()[4]
static func when(i: int) -> float: return LEAST * (i + 1.0) / MARKS      # how late in a fight of LEAST seconds somebody reaches that mark
static func at(i: int) -> float: return 1.0 - (i + 0.5) / MARKS      # and where it is, never where a health bar ends
func paced() -> bool: return pace and not b.shown_only and not Game.practice
func stop(h: float) -> float:
	## The host: no further than the next mark, if it is too early for that.
	if not paced(): return h
	while mark < MARKS and h <= at(mark) * b.maxhp:
		if clock < when(mark) - 1.0: due = true; return minf(b.hp, at(mark) * b.maxhp)
		mark += 1
	return h
func angry() -> int: return int(b.phase > 1)
func by_no(i: int) -> Work:
	for w in works: if is_instance_valid(w) and not w.dead and w.no == i: return w
	return null
func ready() -> bool:
	## Instead of an attack, when nothing else is going on.
	return not on and next <= 0.0 and (K.has(b.type) or Spellcard.NAME.has(b.type) or b is Persona) and not b.shown_only and (Game.practice or not Enemies.I.paused) and b.seal == "" and b.open_t <= 0.0 and b.shell_t <= 0.0 and b.mode == "" and b.hop <= 0.0 and not b.winding

func marks() -> Array:
	## Where to look, for the markers at the edge of the screen.
	if not on or card: return []
	var l := []; for w in works:
		if not is_instance_valid(w) or w.dead or w.spent or w.down or w.back or w.kind in ["sad", "glad", "pad", "stone"]: continue      # which window it is you have to find out yourself
		if w.kind == "drive" and works.any(func(q): return is_instance_valid(q) and q.by_pid == Game.player.pid) or w.kind != "drive" and w.by_pid == 0: l.append(w.center())
	for s in suns: l.append(s[0])
	return l

# ------------------------------------------------------------------ the host: what it starts
func _free(a: float, r: float) -> Vector3:
	## A place on open ground, about that far from the middle.
	var q := b.arena
	for j in 10:
		q = b._gnd(b.arena + b._dir(a + j * 0.23) * (r - j * 0.7))
		if not World.I.blocked(q.x, q.z, q.y) and (b.type == "deepfake" or not World.I.sea(q.x, q.z, q.y)): break
	return q
func _around(k: String, m: int, r: float, part := 0.0) -> Array: var a0 := randf() * TAU; return range(m).map(func(i): return [k, _free(a0 + i * TAU / m, r + (i % 2) * 2.0), part])

func begin(as_card := false) -> void:
	## One of the two. Who is far ahead gets a spell card: those cannot be cut short.
	if as_card or not K.has(b.type): cast(SPELL); return
	var l := []; var g := 1.0; var p := maxi(b.party, 1); var a := angry(); t = 0.0; n = 0; run = ""; lost = 0; stood.clear(); order.clear()
	match b.type:
		"hoa": l = _around("toolbox", 3 + a, 17.0, 0.011); g = l.size()
		"hermit": g = 3 + a; t = 1.4
		"oldgrowth": g = (6.0 + 1.5 * a) * clampi(p, 1, 3)
		"headhunter": l = _around("stone", 4 + p, 14.0); g = 2; t = 3.4
		"gridlock": l = _around("booth", 4, 16.0); g = 1 + a; t = 1.8
		"innerpeace": l = _around("calm", 1, 15.0, 0.022); var q: Vector3 = b.arena * 2.0 - l[0][1]; l.append(["worry", _free(atan2(q.x - b.arena.x, q.z - b.arena.z), 15.0), 0.022]); g = 2
		"meltdown": l = _around("valve", 3, 16.0 + a * 3.0); g = l.size()
		"abszero": l = _around("heater", 3, 16.0); g = 4.5 + a
		"burnrate": g = 3 + a + p; t = 0.3
		"bluescreen": l = _around("sad", 5 + a, 15.0, 0.006); l[randi() % l.size()][0] = "glad"
		"algorithm": l = _around("pad", 4, 10.0); g = 3 + a; run = "show"; t = 0.8; _deal()
		"terms": l = [2, 6, 10].map(func(i): return ["wax", b.segs[i].global_position, 0.011]); g = 3
		"legacy": l = _around("drive", 1, 8.0); g = 3; t = 0.8
		"deepfake":
			l = _around("clam", 3, 16.0, 0.009); g = 3
			for q in l: q[1].y += randf_range(1.0, 6.0)
	b._act("ploy", [serial + 1, l, g, me()[3]])
	if b.type == "hermit": b._act("shell", [me()[3]])

func cast(long: float) -> void: b._act("card_up", [serial + 1, long]); Spellcard.play(b, long)
func choose() -> bool: turn += 1; return not K.has(b.type) or turn % 2 == 0      # by themselves they take turns, and somebody who is no monster only has the one
func _stand() -> void:
	## Somebody was quicker than that. It drops whatever it was doing.
	due = false; held = true; b.queue.clear(); b.todo.clear(); b.winding = false; b.reel_t = 0.0; b.shell_t = 0.0; b._act("shell", [0.0]); b._act("mode", [""]); b._act("ploy_shut"); b.act_cd = 1.5; b.trick_t = maxf(b.trick_t, 4.0)
	if b is Persona: b.leap.clear()
	var ahead := when(mark) - clock; if choose() or ahead > MOST + 4.0: cast(clampf(ahead, SHORT, MOST))
	else: begin()

func _deal() -> void:
	## Never the same pad twice in a row: nobody could see that.
	order.clear(); for i in 3 + angry(): order.append(range(4).filter(func(q): return order.is_empty() or q != order[-1]).pick_random())

func tick(dt: float) -> void:
	if on or b.hush < 8.0: clock += dt      # not while everybody is somewhere else
	if due and not on: _stand(); return
	if not on: next -= dt; return
	left -= dt
	if card:
		if left <= 0.0: finish(2)
		return
	call("_h_" + b.type, dt); if not on: return
	told -= dt; if told <= 0.0 and Net.online: told = 0.2; _tell()
	if have >= goal: finish(1)
	elif left <= 0.0: finish(0)
func _tell() -> void:
	var now := [have]; for w in works: if is_instance_valid(w) and not w.dead: now.append_array([w.no, w.hpf])
	if now != was: was = now; b._act("ploy_has", now)
func finish(how: int) -> void:
	## 2: a spell card is over. 1: answered. 0: too late. -1: something more important has come up.
	if how == 0 and b.type == "burnrate" and lost <= 1: how = 1
	if how == 0 and not b.type in FED: mend(MEND); b._act("healed")
	b._act("ploy_end", [how]); next = AGAIN[angry()]
	if held: held = false; if mark < MARKS - 1 or clock >= LEAST: mark += 1      # the last one holds until it is time
	if b.type == "hermit": b._act("shell", [0.0])
	if how > 0: b.queue.clear(); b.winding = false; b._act("mode", [""]); b.reel_t = REEL - 1.5; b.act_cd = REEL - 0.5; b.trick_t = maxf(b.trick_t, REEL + 1.0); b.goal = Vector3.ZERO; b.hop = 0.0; b.vel = Vector3.ZERO
	else: b.act_cd = maxf(b.act_cd, 1.2)

func mend(part: float) -> void:
	## Never back into the health bar that is empty already.
	b.hp = minf(b.hp + part * b.maxhp, b.bars()[mini(b.phase, b.bars().size()) - 1] * b.maxhp)
func _gone(w: Work) -> void: b._act("work_fell", [w.no])
func _hurt(p: Node3D, dmg: float, kb: Vector3) -> void: Net.send_to(p.pid, "bump", [dmg * b.dm, kb, b.eid])
static func flat(a: Vector3, c: Vector3) -> float: return Vector2(a.x - c.x, a.z - c.z).length()
func _by(q: Vector3, r: float) -> Array: return b._alive().filter(func(p): return flat(p.global_position, q) < r and absf(p.global_position.y - q.y) < 5.0)

func hit(w: Work) -> void:
	## Host: somebody has hit one of them.
	if not on: return
	if w.kind == "ball":
		if not w.back: b._act("work_back", [w.no, w.global_position])
		return
	if w.hp > 0.0: return
	match w.kind:
		"toolbox", "wax", "clam", "cart": have += 1; _gone(w)
		"glad": have = goal; _gone(w)
		"sad": _gone(w); mend(0.01); b._v({"f": "ring", "at": w.center(), "u": Vector3.FORWARD, "n": b._many(26), "s": 8.0, "r0": 1.0, "life": 5.0}); b._act("ploy_word", [w.center() + Vector3.UP * 2.0, "Not that one"])
		"calm", "worry": b._act("work_down", [w.no, true]); t = TWIN - angry(); have = works.filter(func(q): return q.down).size()

# ------------------------------------------------------------------ the host: how each of them goes on
func _h_hoa(dt: float) -> void: mend(0.0022 * dt * (goal - have))

func _h_hermit(dt: float) -> void:      # it sits in its shell and shoots. What is hit flies back to where it came from
	t -= dt; if t <= 0.0:
		t = 2.1; n += 1
		for p in b._alive().slice(0, 3):
			var from := b.center() + Vector3.UP * 4.0; var to := b._gnd(p.global_position + p.velocity * 0.4); b._act("work_new", ["ball", 100 + n * 4 + b._alive().find(p), from, to, clampf(flat(from, to) / 11.0, 1.7, 3.2), 5.0, 0.0001])
		if n % 2: b._wheel(16, 7.0, n * 0.3)
	for w in works.duplicate():
		if w.dead or w.fly.is_empty() or w.went < w.fly[2]: continue
		if w.back: have += 1; b._act("ploy_crack", [w.global_position])
		else: Net.cast_all("espl", [b.eid, w.global_position, BLAST, 22.0, 0])
		_gone(w)

func _h_oldgrowth(dt: float) -> void:      # wherever nobody stands in the light, it gets to the tree
	var many := clampi(b.party, 1, 3); while suns.size() < many: b._act("sun", [suns.size(), _free(randf() * TAU, randf_range(9.0, 19.0))])
	for i in suns.size():
		var s: Array = suns[i]; if s[1] < GROW: continue
		if s[1] > GROW + SHINE:      # the next one is a walk away, and not more than that
			var q := _free(randf() * TAU, randf_range(8.0, 20.0))
			for j in 6: if flat(q, s[0]) < 8.0 or flat(q, s[0]) > 19.0: q = _free(randf() * TAU, randf_range(8.0, 20.0))
			b._act("sun", [i, q]); continue
		if not _by(s[0], SUN).is_empty(): have += dt
		else: mend(0.008 * dt)

func _h_headhunter(dt: float) -> void:      # three looks, and no stone holds twice
	t -= dt
	if run == "" and t <= 0.0:
		if n >= 3: finish(1 if have >= goal else 0); return
		run = "look"; t = 3.0 - 0.5 * angry(); b._act("gaze", [t])
	elif run == "look" and t <= 0.0:
		run = ""; t = 1.8; n += 1; var bare := 0; var held := {}
		for p in b._alive():
			var w := cover(p); if w: held[w] = true
			else: bare += 1; _hurt(p, 27.0, (p.global_position - b.position).normalized() * 12.0 + Vector3.UP * 8.0)
		b._act("gazed"); for w in held: _gone(w)
		if bare == 0: have += 1
func cover(p: Node3D) -> Work:
	## The stone between the two of them, or nothing.
	var a := Vector2(b.global_position.x, b.global_position.z); var c := Vector2(p.global_position.x, p.global_position.z)
	for w in works:
		if not is_instance_valid(w) or w.dead: continue
		var q := Vector2(w.global_position.x, w.global_position.z); if q.distance_to(a) < c.distance_to(a) - 0.5 and q.distance_to(c) < 9.0 and Geometry2D.get_closest_point_to_segment(q, a, c).distance_to(q) < 1.9 and p.global_position.y < w.global_position.y + 3.5: return w
	return null

func _h_gridlock(_dt: float) -> void: pass      # see drives()
func drives(dt: float) -> bool:
	## THE GRIDLOCK, instead of its own way of moving: it lines up, and then it goes straight ahead, whatever is there.
	if not on or b.type != "gridlock": return false
	t -= dt
	match run:
		"":
			if t > 0.0: return false
			run = "line"; t = 1.25 - 0.2 * angry(); lane = b._gnd(b.position); dir = b._flat(lane); b._act("call"); b._line(lane, dir, flat(lane, b.target.global_position) + 24.0, 2.8, t, 0.0)
		"line": b.position = b.position.lerp(lane + Vector3.UP * 1.3, 1.0 - exp(-dt * 5.0)); b.vel = dir; if t <= 0.0: run = "go"; t = (flat(lane, b.target.global_position) + 24.0) / 40.0
		"go":
			b.position += dir * 40.0 * dt; b.position.y = b._gnd(b.position).y + 1.3; b.vel = dir
			for w in works:
				if not is_instance_valid(w) or w.dead or flat(w.global_position, b.position) > 3.8: continue
				have += 1; _gone(w); b._act("ploy_crack", [w.center()]); t = 0.0; break
			if t <= 0.0: run = ""; t = 2.3; b.goal = Vector3.ZERO
	return true

func _h_innerpeace(dt: float) -> void:      # they belong together
	if have < 1.0: return
	t -= dt; if t > 0.0 or have >= 2.0: return
	have = 0.0; for w in works: if w.down: w.hp = w.maxhp * 0.6; w.hpf = 0.6; b._act("work_down", [w.no, false])

func _h_meltdown(dt: float) -> void:      # hpf says how much of it is still open
	for w in works:
		if w.spent: continue
		if not _by(w.global_position, NEAR).is_empty(): w.hpf = maxf(w.hpf - dt / TURN, 0.0)
		if w.hpf <= 0.0: have += 1; b._act("work_spent", [w.no])

func _h_abszero(dt: float) -> void:      # each heater has warmth for so long, so one is not enough
	var warm := 0.0
	for w in works: if not w.spent and flat(w.global_position, b.position) < WARM:
		warm = 1.0; w.hpf = maxf(w.hpf - dt / 2.6, 0.0); if w.hpf <= 0.0: b._act("work_spent", [w.no])
		break
	have += dt * maxf(warm, 0.45 if b.burn > 0.0 else 0.0)

func _h_burnrate(dt: float) -> void:      # one of them may get through
	t -= dt; if t <= 0.0 and n < int(goal) + 1: t = 1.7 - 0.35 * angry(); n += 1; b._act("work_new", ["cart", n, _free(randf() * TAU, 30.0), Vector3.INF, 0.0, 0.0, 0.006])
	for w in works.duplicate():
		if w.dead or flat(w.global_position, b.position) > b.rad + 1.6: continue
		lost += 1; mend(0.015); b._act("fed", [w.center()]); _gone(w)
	if n > int(goal) and works.is_empty(): finish(1 if lost <= 1 else 0)

func _h_bluescreen(_dt: float) -> void: pass      # see hit()
func _h_terms(_dt: float) -> void: pass
func _h_deepfake(_dt: float) -> void: pass

func _h_algorithm(dt: float) -> void:
	t -= dt
	if run == "show":
		if t > 0.0: return
		if n < order.size(): b._act("ploy_pad", [order[n], 0, n]); n += 1; t = 0.65
		else: run = "go"; fresh = true; b._act("ploy_word", [b.arena + Vector3.UP * 3.0, "Your turn"])
	for p in b._alive():
		var at := -1; for w in works: if flat(w.global_position, p.global_position) < w.rad and absf(p.global_position.y - w.global_position.y) < 3.5: at = w.no
		var before: int = stood.get(p.pid, -1); stood[p.pid] = at; if run != "go" or at < 0: continue
		if at == before and not (fresh and at == order[0]): continue      # whoever stands on the first one already need not step off it again
		fresh = false
		if at == order[int(have)]: b._act("ploy_pad", [at, 1, int(have)]); have += 1
		else: b._act("ploy_pad", [at, 2, 0]); b._ring(b._gnd(by_no(at).global_position), 16.0, 12.0, 12.0); have = 0.0; n = 0; run = "show"; t = 1.3; return
		if have >= goal: return

func _h_legacy(dt: float) -> void:
	t -= dt; var drive := by_no(0); if t <= 0.0 and n < 3 and works.filter(func(w): return w.kind == "disk").size() <= angry(): n += 1; t = 1.2; b._act("work_new", ["disk", n, _free(randf() * TAU, 15.0), Vector3.INF, 0.0, 0.0, 0.0])
	for w in works.duplicate():
		if w.kind != "disk" or w.dead: continue
		if w.by_pid == 0:
			for p in _by(w.global_position, 2.6): if not works.any(func(q): return q.by_pid == p.pid): b._act("work_held", [w.no, p.pid, w.global_position]); break      # one each
		else:
			var who := Game.peer_node(w.by_pid)
			if who == null or who.down: b._act("work_held", [w.no, 0, b._gnd(w.global_position)])
			elif drive and flat(who.global_position, drive.global_position) < NEAR: have += 1; b._act("fed", [drive.center()]); _gone(w)

# ------------------------------------------------------------------ everybody: what they are told
func heard(k: String, a: Array) -> bool:
	match k:
		"ploy": _open(a[0], a[1], a[2], a[3]); Sfx.at("call_" + Boss.tune(b.type), b.position, 2.0); Fx.shell(b.center(), b.rad * 4.0, Color("7fe3ff"), 0.7)
		"ploy_has":
			if Net.is_host: return true
			have = a[0]; for i in range(1, a.size() - 1, 2): var w := by_no(a[i]); if w: w.flash = 1.0 if a[i + 1] < w.hpf - 0.002 and w.body else w.flash; w.hpf = a[i + 1]; w.hp = w.hpf * w.maxhp
		"ploy_end": _close(a[0])
		"card_up":
			_open(a[0], [], a[1], a[1]); card = true; Jinx.wipe(b); Sfx.at("roar_" + Boss.tune(b.type), b.position, 3.0); Fx.shell(b.center(), b.rad * 6.0, Color("7fe3ff"), 0.9); Fx.light(b.center(), Color("7fe3ff"), 6.0, 30.0, 0.8)
			if b.close_by(): Game.ui.talk.card(Loc.t(me()[0]))
		"ploy_shut": b.open_t = 0.0; if Barrage.I: Barrage.I.leave(b)
		"work_new": if on: var w := _add(a[1], a[0], a[2], a[6]); if a[3].is_finite(): w.send(a[2], a[3], a[4], a[5])
		"work_fell": var w := by_no(a[0]); if w: works.erase(w); w.fall(w.fly.is_empty() and w.kind != "disk")
		"work_back":
			var w := by_no(a[0]); if w and not w.back:
				w.back = true; w.able(false); w.send(a[1], b.center(), a[1].distance_to(b.center()) / 36.0, 0.0); w.rig.glow = Color("ffe27a"); w.rig.mat.set_shader_parameter("glow_col", w.rig.glow); Fx.word(a[1] + Vector3.UP * 1.5, Loc.t("Returned!"), Color("ffd23f"), true); Fx.sparks(a[1], Color("ffe27a"), 16, 12.0); Sfx.at("clang", a[1], 2.0, 0.8)
		"work_down":
			var w := by_no(a[0]); if w: w.down = a[1]; w.able(not a[1]); Fx.shell(w.center(), 4.0, w.rig.glow, 0.4); Sfx.at("break" if a[1] else "chime", w.center(), 0.0); Fx.word(w.center() + Vector3.UP * 2.0, Loc.t("Now the other one!") if a[1] else Loc.t("It is back"), w.rig.glow, true, 1.6)
		"work_spent": var w := by_no(a[0]); if w: w.spent = true; w.hpf = 0.0; Fx.shell(w.center(), 3.5, Color("8dffb0"), 0.4); Fx.smoke(w.center(), Color(0.85, 0.9, 0.95), 6, 0.8); Sfx.at("slot", w.center(), 0.0, 0.8); if is_instance_valid(w.rim): w.rim.queue_free()
		"work_held": var w := by_no(a[0]); if w: w.by_pid = a[1]; w.put(a[2]); Sfx.at("slot", a[2], -2.0, 1.4 if a[1] else 0.8)
		"sun":
			while suns.size() <= a[0]: suns.append([Vector3.INF, 0.0, false, null])
			var s: Array = suns[a[0]]; if is_instance_valid(s[3]): s[3].queue_free()
			suns[a[0]] = [a[1], 0.0, false, Combat.I._tele_node(a[1], SUN, Color("ffd23f"))]; Sfx.at("chime", a[1], -6.0)
		"gaze": gaze = a[0]; gaze_all = a[0]; Sfx.at("wind", b.position, 4.0)
		"gazed": gaze = -1.0; Fx.shell(b.center(), 40.0, b.rig.glow, 0.5, true); Fx.I.add_shake(0.5); Sfx.at("boom_big", b.position, 0.0)
		"ploy_pad":
			var w := by_no(a[0]); if w == null: return true
			var c: Color = Work.PADS[a[0]] if a[1] < 2 else Color("ff3048"); Fx.beam(w.global_position, w.global_position + Vector3.UP * 16.0, c, 1.4 if a[1] == 0 else 0.7, 0.6); Fx.shell(w.center(), 3.6, c, 0.5); Fx.light(w.center() + Vector3.UP, c, 5.0, 10.0, 0.5); w.flash = 1.0
			Sfx.at("chime" if a[1] < 2 else "clang", w.center(), 3.0, [0.8, 1.0, 1.25, 1.5][a[0]] if a[1] < 2 else 0.5); Fx.word(w.center() + Vector3.UP * 2.5, str(a[2] + 1) if a[1] < 2 else Loc.t("Wrong code"), c, true, 1.0)
		"ploy_crack": Fx.boom(a[0], 4.0, 0, Color("ffb35c")); Fx.I.add_shake(0.5); Sfx.at("crunch", a[0], 3.0, 0.8); b.flash = 1.0
		"fed": Fx.beam(a[0], b.center(), Color("7dff9a"), 0.6, 0.5); Fx.shell(a[0], 3.0, Color("7dff9a"), 0.4); Sfx.at("drink", a[0], 0.0)
		"ploy_word": Fx.word(a[0], Loc.t(a[1]), Color("7fe3ff"), true, 1.4)
		_: return false
	return true

func _open(s: int, l: Array, g: float, secs_: float) -> void:
	_close(-1); on = true; card = false; serial = s; have = 0.0; goal = g; left = secs_; secs = secs_; was = []
	for i in l.size(): _add(i, l[i][0], l[i][1], l[i][2])
func _add(i: int, k: String, at: Vector3, part: float) -> Work:
	var w := Work.new(); b.add_child(w); w.make(b, 70000 + b.eid * 1000 + i + (serial % 2) * 500, i, k, at, part); works.append(w); return w
func _close(how: int) -> void:
	on = false; gaze = -1.0; for s in suns: if is_instance_valid(s[3]): s[3].queue_free()
	suns.clear(); for w in works: if is_instance_valid(w) and not w.dead: w.fall(false)
	works.clear()
	if how > 0:
		b.open_t = REEL; b.open_k = OPEN; if Barrage.I: Barrage.I.leave(b)
		Combat.I.forget(b); Feel.opened(b); Fx.shell(b.center(), b.rad * 5.0, Color("7fe3ff"), 0.6); Fx.word(b.center() + Vector3.UP * (b.half + 2.0), Loc.t("Wide open!"), Color("7fe3ff"), true, 2.0); Sfx.at("boom_big", b.position, 0.0)

# ---- whoever joins in the middle of it
func state() -> Array: return [[mark, clock, turn]] if not on else [[mark, clock, turn], serial, goal, have, left, secs, works.filter(func(w): return is_instance_valid(w) and not w.dead and w.fly.is_empty()).map(func(w): return [w.no, w.kind, w.global_position, w.share, w.hpf, w.down, w.spent, w.by_pid]), card]
func restore(s: Array) -> void:
	if Net.is_host or s.is_empty(): return
	mark = s[0][0]; clock = s[0][1]; turn = s[0][2]; if s.size() < 8 or on and serial == s[1]: return
	_open(s[1], [], s[2], s[5]); have = s[3]; left = s[4]; card = s[7]
	for q in s[6]: var w := _add(q[0], q[1], q[2], q[3]); w.hpf = q[4]; w.hp = q[4] * w.maxhp; w.down = q[5]; w.spent = q[6]; w.by_pid = q[7]; if w.down: w.able(false)

# ------------------------------------------------------------------ everybody: what it looks like
func show(dt: float) -> void:
	if not on: return
	if not Net.is_host: left -= dt      # the host counts in tick(), however seldom it draws
	if card: have = secs - left
	if fmod(b.bt, 0.5) < dt: Fx.shell(b.center(), b.rad * 1.7, Color("7fe3ff"), 0.5)
	var blink := fmod(b.bt, 0.25) < dt; var pl: Player = Game.player
	for w in works:
		if not is_instance_valid(w) or w.dead: continue
		match w.kind:
			"toolbox": if blink: Fx.beam(w.center(), b.center(), Color("7dff9a"), 0.2, 0.26)
			"calm", "worry": if blink and not w.down: Fx.beam(w.center(), b.center(), w.rig.glow, 0.16, 0.26)
			"wax": if w.no < 3: w.put(b.segs[[2, 6, 10][w.no]].global_position + Vector3.UP * 0.9)
			"clam":
				w.gaping = fmod((secs - left) / WINK, 3.0) >= w.no and fmod((secs - left) / WINK, 3.0) < w.no + 1.0
				if blink: Fx.beam(w.center(), b.center(), Color("ff8af4"), 0.24 if w.gaping else 0.07, 0.26)
			"cart": var o := b.global_position - w.global_position; o.y = 0.0; w.put(b._gnd(w.global_position + o.normalized() * 3.7 * dt)); if blink and randf() < 0.5: Fx.p(w.center() + Vector3.UP, Vector3(0, 2, 0), Color("ffd23f"), 0.6, 0.2, 0.05, 6.0)
			"valve": if is_instance_valid(w.rim): w.rim.material_override.set_shader_parameter("prog", 1.0 - w.hpf)
			"heater": if blink and not w.spent and flat(w.global_position, b.global_position) < WARM: Fx.beam(w.center() + Vector3.UP, b.center(), Color("ff8a2f"), 0.5, 0.26)
			"disk": if w.by_pid != 0: var p := Game.peer_node(w.by_pid); if p: w.global_position = p.global_position + Vector3.UP * 2.3
	for s in suns:
		s[1] += dt; var lit: bool = s[1] >= GROW and s[1] <= GROW + SHINE; if is_instance_valid(s[3]): s[3].material_override.set_shader_parameter("prog", minf(s[1] / GROW, 1.0))
		if not blink: continue
		Fx.beam(s[0] + Vector3.UP * 32.0, s[0], Color("ffe27a"), 2.4 if lit else 0.5, 0.27)
		if not lit: continue
		var in_it := Game.players().filter(func(p): return not p.down and flat(p.global_position, s[0]) < SUN and absf(p.global_position.y - s[0].y) < 5.0)
		if in_it.is_empty(): Fx.beam(s[0] + Vector3.UP, b.center(), Color("7dff9a"), 0.5, 0.27)
		elif pl in in_it: pl.heal(pl.max_hp * 0.012, false, false); Fx.shell(pl.center(), 1.6, Color("ffe27a"), 0.3)
	if gaze > 0.0:
		gaze -= dt
		if fmod(gaze, 0.12) < dt and pl and not pl.down: var c := cover(pl); var k := 1.0 - gaze / gaze_all; Fx.beam(b.center() + Vector3.UP * 2.0, c.center() if c else pl.center(), Color("7dff9a") if c else Color("ff3048"), 0.1 + 0.5 * k, 0.14)
