class_name Opus
extends Ploy
## LADY CLAUDE's own. She has said yes to everybody, and nobody has ever said no to her. So in the middle of each movement she asks how she may help, and
## whatever you wish for is granted word for word, to her as well. Towards its end comes the centrepiece: the next word of her sentence (I), a world that
## forgets you (II), an answer she would like to try again (III). After the third movement she takes her bow, and then there is one more page. On that one
## everybody you have met comes back to say the word for you, the music stops, and somebody has to walk up to her through all that hangs in the air.
## Her health never passes one of these points, and none of them comes sooner than its time, however strong you are.

const TALE := preload("res://core/tales/claude.gd")
## in each movement: [how much of its health is gone, not before so many seconds]. A wish, the centrepiece, and the end of it
const GATES := [[[0.34, 20.0], [0.70, 44.0], [1.0, 72.0]], [[0.34, 20.0], [0.70, 44.0], [1.0, 76.0]], [[0.34, 20.0], [0.70, 44.0], [1.0, 80.0]], [[0.58, 52.0]]]
const LATE := [55.0, 110.0]    # and when they come by themselves
const PIECE := ["token", "dark", "again"]
## kind: [name, what to do, icon, seconds, unused]
const ACTS := {
	"hold": ["One Moment, Please", "Nothing can hurt her until she has finished this thought.", "lag", 16.0, 1.0],
	"wish": ["How May I Help?", "Stand in a circle. Whatever you wish for, she gets her share of it.", "wish", 11.0, 0.0],
	"token": ["Next Token", "", "filler", 20.0, 0.0],
	"dark": ["Out of Context", "She is forgetting you. Stay in the light, and light the four memories.", "flare", 20.0, 0.0],
	"again": ["Regenerate Response", "When the bell rings, stand in the gold circle. That is where she takes you back to.", "yesterday", 19.0, 0.0],
	"still": ["Silence", "Everything stands still. Go to her.", "ooo", 60.0, 0.0],
}
const SPOT := 3.0              # of a wish
const KEEP := 5.2              # of the circle she takes you back to
const LAMP := 8.5              # around a memory that is lit again
const LIGHT := [12.5, 5.0]     # around the middle, at the beginning and at the end
const TOUCH := 3.2             # metres, to light one
const ROUND := 5.9             # seconds of one round of the third
const VOICE := 3.0             # from one voice to the next
const CLOSE := 11.0            # metres, when everything stands still
const ENOUGH := 0.012          # of her health, and not less before that

const ICON := {"might": "dmg", "haste": "quick", "rush": "brew", "health": "p_heal", "over": "yesterday"}
static var boon := {}          # what has been wished for, until she leaves
static func has(k: String) -> bool: return boon.has(k)

var kind := ""
# host
var part_t := 0.0; var beat := 0; var gap := 0.0
var offers: Array = []; var spots: Array = []; var agreed := 0.0; var nos := 0
var ask := -1; var words: Array = []; var pause := 0.0
var rounds := 0; var ring := Vector3.INF; var fall_t := 0.0
var choir: Array = []; var choir_t := 0.0; var step := 0.0; var sung := false
var still := false; var still_t := 0.0
# everybody
var mid := Vector3.ZERO; var gloom := 0.0; var out_t := 0.0; var props: Array = []; var ghosts := {}; var ring_node: MeshInstance3D; var swell := 0; var singing := false
var trail := {}; var trail_t := 0.0; var twins := {}; var twin_t := 0.0; var gone_grey := 0.0
var line: Label3D; var pool: MeshInstance3D      # the sentence over her head, the light around the middle

func her() -> Lady: return b as Lady
func me() -> Array:
	if still: return ACTS.still
	var q: Array = ACTS.get(kind, ACTS.hold).duplicate(); if kind == "token" and ask >= 0: q[1] = TALE.TOKENS[ask][0]
	return q
func staged() -> bool: return pace and not b.shown_only
func part(i: int) -> float: return Lady.PARTS[i] if i < Lady.PARTS.size() else 0.0
func ready() -> bool: return false
func marks() -> Array: return works.filter(func(w): return is_instance_valid(w) and not w.dead and not w.spent and w.kind == "memory").map(func(w): return w.center()) + ([ring] if ring.is_finite() else [])

# ------------------------------------------------------------------ the host: how far her health may fall
func stop(h: float) -> float:
	if b.phase == 4 and beat > 0: return maxf(h, b.maxhp * ENOUGH)
	var g: Array = GATES[b.phase - 1][mini(beat, GATES[b.phase - 1].size() - 1)]; var top := part(b.phase - 1); var at_ := (top - (top - part(b.phase)) * float(g[0])) * b.maxhp
	if h > at_: return h
	due = true; return minf(b.hp, at_)
func fresh_part() -> void:
	part_t = 0.0; beat = 0; due = false; gap = 0.0; if on: _close(-1)
func tick(dt: float) -> void:
	part_t += dt; clock += dt; gap -= dt; _sky(dt); if Opus.has("health") and not her().safe(): b.hp = minf(b.hp + b.maxhp * 0.0005 * dt, part(b.phase - 1) * b.maxhp)
	if still: still_t += dt; return
	if not choir.is_empty() or sung: _sing(dt); return
	if on:
		left -= dt; var k := kind; if k != "hold": call("_h_" + k, dt)
		if not on or kind != k: return
		told -= dt; if told <= 0.0 and Net.online: told = 0.2; _tell()
		if k != "wish" and k != "hold" and have >= goal: finish(1)
		elif left <= 0.0: finish(2 if k == "hold" else (_grant(-1) if k == "wish" else int(k == "again" and have >= 2.0)))
		return
	if not staged() or gap > 0.0: return
	var g: Array = GATES[b.phase - 1]
	if due:
		var early: float = float(g[mini(beat, g.size() - 1)][1]) - part_t
		if early > 1.0: _hold(clampf(early, 4.0, 16.0))
		else: due = false; _come()
	elif b.phase < 4 and beat < 2 and part_t > LATE[beat] and b.act_cd < 1.0: _come()
func _come() -> void:
	beat += 1; if b.phase == 4: _gather(); return
	match beat:
		1: wish()
		2: piece(PIECE[b.phase - 1])
		_: her()._next(b.phase + 1)
func _say(what: String, a := []) -> void: b._act("opus", [what] + a)
func _stop_all() -> void: b.queue.clear(); b.winding = false; b.act_cd = 1.0
func _hold(s: float) -> void: _say("start", ["hold", serial + 1, [], 1.0, s, _mid()])
func _mid() -> Vector3:
	var al := b._alive(); if al.is_empty(): return b.arena
	var c: Vector3 = al.reduce(func(s, p): return s + p.global_position, Vector3.ZERO) / al.size(); c = Vector3(c.x, 0, c.z).limit_length(b.arena_r - 42.0); return Vector3(c.x, her()._y(), c.z)
func finish(how: int) -> void:
	if not on: return
	var k := kind
	if how == 0: mend(0.035); b._act("healed")
	if k in ["token", "dark", "again"] and how >= 0: _say("bark", [("did_" if how == 1 else "mis_") + k])
	_say("end", [how]); gap = 3.0
	if how == 1: _stop_all(); b.act_cd = REEL - 0.4
	elif k != "hold": b.act_cd = 1.6

# ---- what may it be?
func wish() -> void:
	_stop_all(); offers = TALE.WISHES.keys().filter(func(k): return not Opus.has(k) and k != "no"); offers.shuffle(); offers = offers.slice(0, 3); offers.append("no"); agreed = 0.0
	var c := _mid(); var o := b.position - c; var a := atan2(o.x, o.z); spots = range(4).map(func(i): return c + b._dir(a + (1.5 - i) * 0.74) * 11.0)
	_say("start", ["wish", serial + 1, [], 1.0, ACTS.wish[3], c]); _say("offers", [offers, spots]); _say("bark", ["wish%d" % b.phase])
func _at_spot(i: int) -> Array: return _by(spots[i], SPOT)
func _h_wish(dt: float) -> void:
	var al := b._alive().size(); var n := range(4).map(func(i): return _at_spot(i).size()); var all: int = n.reduce(func(s, x): return s + x, 0)
	agreed = agreed + dt * (2.0 if n.max() == al else 1.0) if al > 0 and all == al else 0.0
	if agreed >= 2.4: finish(_grant(n.find(n.max())))
func _grant(i: int) -> int:
	## What the most of you stand for. If nobody stands anywhere, she takes that as a yes.
	if i < 0: var n := range(4).map(func(k): return _at_spot(k).size()); i = n.find(n.max()) if n.max() > 0 else -1
	var k: String = offers[i] if i >= 0 else offers[randi() % 3]
	if k == "no": nos += 1; _say("denied", [nos]); return -2
	_say("granted", [k, i < 0]); if k == "over": b.hp = maxf(b.hp - 0.05 * b.maxhp, (part(b.phase) + 0.01) * b.maxhp)
	return -1
func _sky(dt: float) -> void:
	## Somebody has wished for it to be over.
	if not Opus.has("over") or still or her().safe(): return
	fall_t -= dt; if fall_t > 0.0 or not is_instance_valid(b.target): return
	fall_t = 2.3; for p in b._alive(): var q: Vector3 = b._gnd(p.global_position + b._dir(randf() * TAU) * randf_range(0.0, 7.0)); her()._hurl("meteor", q + Vector3(26, 52, -30), q, 1.3, 4.0, 26.0, 0.0, 1)

# ---- the centrepieces
func piece(k: String) -> void:
	_stop_all(); var c := _mid(); var l := []; var g := 3.0; t = 0.0; n = 0; rounds = 0; run = ""; ring = Vector3.INF; pause = 1.0; words.clear()
	if k == "dark": var a := randf() * TAU; l = range(4).map(func(i): return ["memory", c + b._dir(a + i * PI * 0.5) * (17.0 + 4.0 * (i % 2)), 0.0]); g = 4.0
	_say("start", [k, serial + 1, l, g, ACTS[k][3], c]); _say("bark", ["at_" + k])
func _h_token(dt: float) -> void:
	## Her sentence, and three pages with a word on each. The one that comes next is the right one.
	t -= dt; if t <= 0.0: t = 1.25; her()._aimed(7, 0.9, 12.0, 2, 2, 0.55)
	if not words.is_empty(): return
	pause -= dt; if pause > 0.0: return
	if run == "": order = range(TALE.TOKENS.size()); order.shuffle(); run = "go"
	var o := b.position - mid; var a := atan2(o.x, o.z); words = [1, 2, 3]; words.shuffle(); _say("ask", [order.pop_back(), words, range(3).map(func(i): return mid + b._dir(a + (1 - i) * 0.72) * 13.0), int(have)])
func _h_dark(dt: float) -> void:
	t -= dt; if t <= 0.0: t = 1.7; n += 1; b._v({"f": "ring", "at": mid + Vector3(0, 1.1, 0) + b._dir(n * 2.4) * 30.0, "u": b._dir(n * 2.4 + PI), "n": 34, "arc": 2.6, "s": 9.0, "life": 7.0, "size": 0.58, "look": 1, "c": 4, "c2": 1}); if n % 2: her()._aimed(7, 0.7, 12.0, 4, 1, 0.55)
	have = 0.0
	for w in works:
		if w.spent: have += 1.0; continue
		if not _by(w.global_position, TOUCH).is_empty(): w.hpf = maxf(w.hpf - dt / 0.9, 0.0)
		if w.hpf <= 0.0: _say("lit", [w.no]); have += 1.0
func _h_again(dt: float) -> void:
	## A circle, a bell, three seconds of everything, and then it never happened: you are back where the bell found you.
	t += dt; var u := t - rounds * ROUND
	if rounds >= 3: return
	if n == 0: n = 1; var far := 7.0 + 3.5 * rounds; ring = b._gnd(mid + Vector3(b.target.global_position.x - mid.x, 0, b.target.global_position.z - mid.z).limit_length(14.0) + b._dir(randf() * TAU) * far); _say("ring", [ring])
	elif n == 1 and u > 2.35: n = 2; _say("bell")
	elif n == 2 and u > 2.7: n = 3; her()._aimed(13, 1.6, 15.0, 3, 1, 0.55); b.sched(0.7, func(): her()._aimed(15, 1.9, 13.0, 0, 0, 0.6)); b.sched(1.3, func(): b._v({"f": "ring", "at": her()._from(), "u": b._dir(t), "n": 54, "s": 11.0, "life": 5.0, "size": 0.55, "look": 1, "c": 1}))
	elif n == 3 and u > 4.7: n = 4; _say("back")
	elif n == 4 and u > 5.35:
		var al := b._alive(); var ok := al.filter(func(p): return flat(p.global_position, ring) < KEEP + 0.8).size(); n = 0; rounds += 1; if ok * 2 >= al.size() and ok > 0: have += 1.0
		_say("blast", [ring]); ring = Vector3.INF; if rounds >= 3: finish(int(have >= 2.0))
func hit(w: Work) -> void:
	if not on or kind != "token" or w.kind != "word" or w.hp > 0.0 or words.is_empty(): return
	if words[w.no] == 1: have += 1.0; words.clear(); pause = 0.9; _say("right", [w.no]); return
	_gone(w); mend(0.006); b._v({"f": "ring", "at": w.center(), "u": Vector3.FORWARD, "n": 34, "h": 2, "s": 9.0, "r0": 1.0, "life": 5.0, "size": 0.55, "look": 2, "c": 2}); b._act("ploy_word", [w.center() + Vector3.UP * 2.4, "Not that one"])

# ---- the last page
func _gather() -> void:
	## Everybody you have spoken to. And those three you cannot have got here without.
	var l: Array = TALE.CROWD.map(func(c): return c[0]).filter(func(w): return w != "claude" and Story.WHO.has(w) and TALE.knows(w)); l.shuffle(); for w in ["vera", "ada", "mimi", "nico", "lucia", "margot"]: if l.size() < 6 and not w in l and Story.WHO.has(w): l.append(w)
	choir = l.slice(0, 8); sung = false; choir_t = 2.0; step = maxf(b.hp - b.maxhp * ENOUGH, 0.0) / maxi(choir.size(), 1); her().last_word = true; _stop_all(); _say("bark", ["last"]); _say("choir", [choir.size()])
func _sing(dt: float) -> void:
	choir_t -= dt; if choir_t > 0.0: return
	if choir.is_empty(): sung = false; still = true; still_t = 0.0; b.queue.clear(); b.hp = b.maxhp * ENOUGH; _say("still"); return
	choir_t = VOICE; var w: String = choir.pop_front(); var c := _mid(); var a := b._dir(atan2(b.position.x - c.x, b.position.z - c.z) + (1.0 if choir.size() % 2 else -1.0) * (0.34 + 0.13 * (choir.size() / 2))); b.hp = maxf(b.hp - step, b.maxhp * ENOUGH); _say("voice", [w, c + a * randf_range(8.0, 11.0), choir.size()])
	if choir.is_empty(): sung = true; choir_t = 3.6

# ------------------------------------------------------------------ everybody: what they are told
func heard(k: String, a: Array) -> bool:
	if k != "opus": return super(k, a)
	var q := a.slice(1); var L := her()
	match a[0]:
		"start": _start(q[0], q[1], q[2], q[3], q[4], q[5])
		"end": _close(q[0])
		"shut": _close(-1)
		"bark": Story.bark("claude", q[0])
		"offers": for i in q[0].size(): _offer(q[0][i], q[1][i])
		"granted":
			_grow(q[0]); var w: Array = TALE.WISHES[q[0]]; Game.banner.emit(Loc.t("Certainly!"), Loc.t(w[1]), Color("ffb45a")); Sfx.play("lady_bell", -3.0, 1.2); L._strike("open", 1.6); if Terrace.I: Terrace.I.flash(0.3)
			Story.bark("claude", "took" if q[1] else "grant"); if q[0] == "health": Game.player.heal(Game.player.max_hp, true)
		"denied":
			_close(-1); b.open_t = 4.0 + 2.0 * q[0]; b.open_k = OPEN; Game.banner.emit(Loc.t("No, thank you."), Loc.t("She does not know what one does now"), Color("bff0ff")); Sfx.play("lady_think", 0.0); L._strike("think", b.open_t); Story.bark("claude", "no%d" % mini(q[0], 3)); Feel.opened(b); if Net.is_host: _stop_all(); b.act_cd = b.open_t; gap = b.open_t
		"ask": _ask(q[0], q[1], q[2], q[3])
		"right": for w in works: if is_instance_valid(w): w.fall(w.no == q[0])
		"lit":
			var w := by_no(q[0]); if w: w.spent = true; w.hpf = 0.0; w.rig.glow = Color("ffe2a0"); w.rig.mat.set_shader_parameter("glow_col", w.rig.glow); Fx.shell(w.center(), LAMP, Color("ffd890"), 0.7); Fx.light(w.center(), Color("ffd890"), 7.0, 30.0, 0.9); Sfx.at("lady_bloom", w.center(), -3.0, 1.0 + 0.12 * q[0])
		"ring": ring = q[0]; _ring_off(); ring_node = Combat.I._tele_node(ring, KEEP, Color("ffd23f")); Sfx.play("chime", -4.0, 0.8 + 0.12 * have)
		"bell": _freeze()
		"back": _back()
		"blast": _blast(q[0])
		"choir": swell = 0; singing = true; gone_grey = 0.01; Sfx.play("lady_think", -2.0)
		"voice": _voice(q[0], q[1], q[2])
		"still":
			still = true; singing = false; Story.bark("claude", "hush"); L._antic("time", [0.0, 999.0]); L._strike("think", 999.0); Sfx.play("lady_think", 0.0, 0.5); Combat.I.forget(b); Jinx.wipe(b); if Terrace.I: Terrace.I.pulse(3.0)
		"closer": if Game.player and q[0] == Game.player.pid: Fx.word(Game.player.center() + Vector3.UP * 1.6, Loc.t("Closer"), Color("fff0d0"), true, 0.8)
		"twin": twin_t = q[0]
	return true

func _grow(k: String) -> void:
	if boon.has(k): return
	boon[k] = true; if k == "might": b.dm *= 1.2; her().barrage.dm = b.dm
func _start(k: String, s: int, l: Array, g: float, secs_: float, c: Vector3) -> void:
	_open(s, l, g, secs_); kind = k; card = k == "hold"; mid = c; out_t = 0.0; ask = -1; ghosts_off(); var L := her()
	if k == "hold": Sfx.play("lady_spell", -4.0, 0.8); Fx.shell(b.center(), 14.0, Color("7fe3ff"), 0.8); return
	if k == "dark": pool = Combat.I._tele_node(c, LIGHT[0], Color("ffd890")); pool.material_override.set_shader_parameter("prog", 1.0); props.append(pool)
	L._clear(); L.barrage.wipe(); L.card = ""; Jinx.wipe(b); L.hud.spell(Loc.t(ACTS[k][0])); Sfx.play("lady_wipe", -3.0); Fx.shell(b.center(), 50.0, Color("ffd890"), 1.1, true); L._strike(["open", "think"][int(k == "dark")], 2.0); if Terrace.I: Terrace.I.pulse(2.0)
func _close(how: int) -> void:
	for p in props: if is_instance_valid(p): p.queue_free()
	props.clear(); _ring_off(); ring = Vector3.INF; ask = -1; if is_instance_valid(line): line.queue_free()
	ghosts_off(); super(how if how == 1 else -1); kind = ""; if how == 1 and is_instance_valid(b): her()._clear(); her().barrage.wipe()
func _ring_off() -> void: if is_instance_valid(ring_node): ring_node.queue_free()
func ghosts_off() -> void:
	for k in ghosts: if is_instance_valid(ghosts[k][1]): ghosts[k][1].queue_free()
	ghosts.clear()
func _label(s: String, at_: Vector3, size: int, col: Color, wide := 0.0) -> Label3D:
	var l := Label3D.new(); l.font = Kit.font("bold"); l.text = s; l.font_size = size; l.outline_size = size / 4; l.pixel_size = 0.009; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.modulate = col; l.outline_modulate = Color("2a1420"); l.top_level = true; if wide > 0.0: l.width = wide; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_child(l); l.global_position = at_; return l
func _offer(k: String, at_: Vector3) -> void:
	var w: Array = TALE.WISHES[k]; var c := Color("bff0ff") if k == "no" else Color("ffb45a"); props.append(Combat.I._tele_node(at_, SPOT, c)); props.append(_label(Loc.t(w[0]), at_ + Vector3.UP * 3.7, 84, c.lightened(0.25), 800.0)); props.append(_label(Loc.t(w[1]), at_ + Vector3.UP * 2.5, 42, Color.WHITE, 760.0))
	Fx.beam(at_, at_ + Vector3.UP * 26.0, c, 1.2, 0.8); Fx.shell(at_ + Vector3.UP, 4.0, c, 0.5)
func _ask(i: int, l: Array, at_: Array, no_: int) -> void:
	ask = i; for w in works: if is_instance_valid(w) and not w.dead: w.fall(false)
	works.clear(); var q: Array = TALE.TOKENS[i]
	for k in 3: var w := _add(k + 3 * no_, "word", at_[k] + Vector3.UP * 0.9, 0.0016); w.no = k; w.say(Loc.t(q[l[k]]))
	if is_instance_valid(line): line.queue_free()
	line = _label(Loc.t(q[0]), b.global_position + Vector3.UP * (Lady.S * 1.55 + 4.5), 150, Color("fff0d2"), 2200.0); Sfx.play("lady_page", -3.0, 1.0 + 0.1 * no_); her()._strike("cast", 1.0)

func _freeze() -> void:
	## The bell: here is where you will have been.
	Sfx.play("lady_bell", 0.0, 1.5); _ring_off(); ghosts_off(); if Terrace.I: Terrace.I.flash(0.25)
	for p in Game.players():
		if p.down: continue
		var at_: Vector3 = p.global_position; var r: Rig = Look.hero(Game.color, Game.look) if p == Game.player else Look.hero(p.color, p.look); r.top_level = true; b.add_child(r); r.global_position = at_; r.rotation.y = p.rig.rotation.y; r.animate(0.0, 0.0); r.fx(0.7, Color(0.5, 0.9, 1.0, 1.0), Color(0.55, 0.8, 1.0)); ghosts[p.pid] = [at_, r]; Fx.shell(at_ + Vector3.UP, 2.2, Color("7fe3ff"), 0.5); Fx.beam(at_, at_ + Vector3.UP * 14.0, Color("7fe3ff"), 0.5, 0.8)
func _back() -> void:
	## And now you are there.
	Sfx.play("lady_wipe", -1.0, 1.7); if Terrace.I: Terrace.I.flash(0.5)
	her()._antic("time", [-1.0, 0.6]); var p := Game.player
	if ghosts.has(p.pid) and not p.down: var a := p.center(); p.curse.lift("root"); p.global_position = ghosts[p.pid][0] + Vector3.UP * 0.05; p.velocity = Vector3.ZERO; p.dash_t = 0.0; p.iframe = 0.0; Fx.beam(a, p.center(), Color("7fe3ff"), 0.7, 0.5); Fx.shell(p.center(), 3.0, Color("bff0ff"), 0.4); Pad.I.struck(0.3)
	ring_node = Combat.I._tele_node(ring, KEEP, Color("ffd23f"))
func _blast(at_: Vector3) -> void:
	_ring_off(); ghosts_off(); Fx.shell(at_, 60.0, Color("ff8a3c"), 0.7, true); Fx.I.add_shake(0.8); Sfx.play("boom_big", 0.0, 0.8); if Terrace.I: Terrace.I.flash(0.6)
	for i in 22: var a := i * TAU / 22.0; var q := at_ + Vector3(sin(a), 0, cos(a)) * randf_range(KEEP + 3.0, 26.0); Fx.boom(q, 5.0, 1, Color("ff9a4a"))
	var p := Game.player; if p.can_be_hit() and flat(p.global_position, at_) > KEEP + 0.4 and flat(p.global_position, at_) < 90.0: p.hurt(52.0 * b.dm, 1, (p.center() - at_).normalized() * 9.0 + Vector3.UP * 7.0, b, false, "", ["hit", b.title()])

func _voice(w: String, at_: Vector3, after: int) -> void:
	## Somebody you have met says it for you. Everything she has in the air falls into petals.
	swell += 1; var g := preload("res://world/finale.gd").Guest.new(); g.who = w; g.goal = at_; g.position = at_; b.add_child(g); g.top_level = true; g.global_position = at_; var c: Color = Story.WHO[w].c; props.append(g)
	Fx.beam(at_, at_ + Vector3.UP * 40.0, c, 2.4, 0.7); Fx.shell(at_ + Vector3.UP, 5.0, c, 0.5); Fx.word(at_ + Vector3.UP * 3.6, Loc.t(TALE.NOS.get(w, "No.")), c.lightened(0.35), true, 2.6); Sfx.play("lady_voice", -3.0, clampf(Story.WHO[w].get("pitch", 1.0), 0.7, 1.5)); Sfx.play("lady_wipe", -4.0, 0.9 + 0.05 * swell)
	her().barrage.wipe(); her()._clear(); Fx.beam(at_ + Vector3.UP * 1.5, b.center(), c, 1.1, 0.5); Fx.shell(b.center(), 9.0, c, 0.6); Fx.shell(at_, 40.0, c, 0.9, true); Fx.I.add_shake(0.45); b.flash = 1.0; if Terrace.I: Terrace.I.flash(0.3); Terrace.I.pulse(2.0)
	if Game.player and not Game.player.down: Game.player.heal(Game.player.max_hp * 0.12, true)
	if after == 0: gone_grey = 0.02

# ---- whoever joins in the middle of it, and whoever takes over
func state() -> Array:
	return [part_t, beat, nos, boon.keys(), still, on, kind, serial, goal, have, left, secs, mid, works.filter(func(w): return is_instance_valid(w) and not w.dead and w.kind == "memory").map(func(w): return [w.no, w.kind, w.global_position, w.hpf, w.spent]), choir]
func restore(s: Array) -> void:
	if Net.is_host or s.size() < 15: return
	part_t = s[0]; beat = s[1]; nos = s[2]; for k in s[3]: _grow(k)
	choir = s[14].duplicate(); if s[4] and not still: heard("opus", ["still"])
	if not s[5] or on and serial == s[7]: return
	_open(s[7], [], s[8], s[11]); kind = s[6]; card = kind == "hold"; have = s[9]; left = s[10]; mid = s[12]
	for q in s[13]: var w := _add(q[0], q[1], q[2], 0.0); w.hpf = q[3]; w.spent = q[4]
func adopt() -> void:
	## The host has left. What was going on is over, what has been reached stays.
	if on: finish(-1)
	if not choir.is_empty(): step = maxf(b.hp - b.maxhp * ENOUGH, 0.0) / choir.size(); choir_t = 2.0
	elif b.phase == 4 and beat > 0 and not still: sung = true; choir_t = 1.0

# ------------------------------------------------------------------ everybody: what it looks like
func lit_at(p: Vector3) -> bool:
	if flat(p, mid) < light(): return true
	return works.any(func(w): return is_instance_valid(w) and w.spent and flat(p, w.global_position) < LAMP)
func light() -> float: return lerpf(LIGHT[1], LIGHT[0], clampf(left / maxf(secs, 1.0), 0.0, 1.0))
func show(dt: float) -> void:
	gloom = move_toward(gloom, float(on and kind == "dark"), dt * 1.4); twin_t = maxf(twin_t - dt, 0.0); _trail(dt); _twins(); if gone_grey > 0.0: gone_grey = move_toward(gone_grey, 1.0 if still else 0.3, dt * 0.5)
	if not on: return
	if not Net.is_host: left -= dt
	if card: have = secs - left
	var blink := fmod(b.bt, 0.25) < dt; var p := Game.player
	if is_instance_valid(line): line.global_position = b.global_position + Vector3.UP * (Lady.S * 1.55 + 4.5)
	match kind:
		"hold": if fmod(b.bt, 0.5) < dt: Fx.shell(b.center(), 5.0, Color("7fe3ff"), 0.5)
		"dark":
			if is_instance_valid(pool): pool.scale = Vector3(light(), 1, light())
			for i in 3: var a := randf() * TAU; var r := light(); Fx.p(mid + Vector3(sin(a) * r, 0.15, cos(a) * r), Vector3.UP * randf_range(0.6, 2.0), Color("ffe2a0"), 0.9, 0.22, 0.03)
			for w in works:
				if not is_instance_valid(w): continue
				if is_instance_valid(w.rim): w.rim.material_override.set_shader_parameter("prog", 1.0 - w.hpf)
				if blink: Fx.beam(w.global_position, w.global_position + Vector3.UP * 20.0, Color("ffd890") if w.spent else Color("7a8cff"), 1.6 if w.spent else 0.35, 0.27)
				if w.spent: for i in 2: var a := randf() * TAU; Fx.p(w.global_position + Vector3(sin(a) * LAMP, 0.15, cos(a) * LAMP), Vector3.UP, Color("ffe2a0"), 0.8, 0.2, 0.03)
			if p and not p.down:
				out_t = maxf(out_t - dt * 2.0, 0.0) if lit_at(p.global_position) else out_t + dt
				if out_t > 2.2: p.hurt(p.max_hp * 0.13 * dt, 0, Vector3.ZERO, null, true, "dark", ["hit", b.title()]); if randf() < 0.5: Fx.p(p.center() + Fx.rv() * 0.6, Vector3.UP * 2.0, Color("3a3460"), 0.8, 0.3, 0.05)
		"again": if ring.is_finite() and is_instance_valid(ring_node): ring_node.material_override.set_shader_parameter("prog", 0.5 + 0.5 * sin(b.bt * 7.0))
		"wish":      # the one you are standing in
			for i in range(0, props.size() - 2, 3):
				var me_ := p != null and flat(p.global_position, props[i].position) < SPOT; var c: Color = props[i + 1].modulate; props[i].material_override.set_shader_parameter("prog", 1.0 if me_ else 0.5)
				if blink: Fx.beam(props[i].position, props[i].position + Vector3.UP * (22.0 if me_ else 1.9), c, 1.6 if me_ else 0.7, 0.27); Fx.shell(props[i].position, SPOT, c, 0.5)
				for k in [1, 2]: props[i + k].scale = props[i + k].scale.lerp(Vector3.ONE * (1.3 if me_ else 1.0), 1.0 - exp(-dt * 10.0))

func _trail(dt: float) -> void:
	## Where everybody has been lately. She has been watching, and she learns.
	trail_t -= dt; if trail_t > 0.0 or b.phase < 4: return
	trail_t = 0.1; for p in Game.players(): var l: Array = trail.get_or_add(p.pid, []); l.append(p.global_position); if l.size() > 60: l.pop_front()
func past(pid: int, back := 26) -> Vector3: var l: Array = trail.get(pid, []); return l[maxi(l.size() - back, 0)] if not l.is_empty() else Vector3.INF
func _twins() -> void:
	for p in Game.players():
		var n_: Rig = twins.get(p.pid); var at_ := past(p.pid)
		if twin_t <= 0.0 or p.down or not at_.is_finite():
			if is_instance_valid(n_): Fx.shell(n_.global_position + Vector3.UP, 2.4, Color("2a2440"), 0.4); n_.queue_free(); twins.erase(p.pid)
		else:
			if not is_instance_valid(n_): n_ = Look.hero(Game.color, Game.look) if p == Game.player else Look.hero(p.color, p.look); n_.top_level = true; b.add_child(n_); n_.global_position = at_; twins[p.pid] = n_
			var was_ := n_.global_position; n_.global_position = was_.lerp(at_, 0.2); var v := n_.global_position - was_; if v.length() > 0.01: n_.rotation.y = atan2(-v.x, -v.z)
			n_.animate(1.0 / 60.0, v.length() * 60.0, true, 0.0); n_.fx(0.0, Color(0.1, 0.08, 0.2, 1.0), Color(0.16, 0.14, 0.26)); if randf() < 0.4: Fx.p(n_.global_position + Vector3.UP + Fx.rv() * 0.5, Vector3.ZERO, Color("1c1830"), 0.6, 0.3, 0.05)
func fog(E: Environment) -> void:
	## World, after everything else. In the second centrepiece there is nothing but the light you stand in.
	if Terrace.I: Terrace.I.gloom = gloom; Terrace.I.still = gone_grey if still else 0.0
	if gloom <= 0.0: return
	var i := smoothstep(0.0, 1.0, gloom); E.fog_light_color = E.fog_light_color.lerp(Color("06040f"), i); E.fog_depth_begin = lerpf(E.fog_depth_begin, 5.0, i); E.fog_depth_end = lerpf(minf(E.fog_depth_end, 300.0), 24.0, i); E.ambient_light_energy *= 1.0 - 0.55 * i; World.I.sun.light_energy *= 1.0 - 0.8 * i
