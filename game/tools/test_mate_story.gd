extends "res://tools/bot.gd"
## An AI teammate among the people of the story: their attacks see it, it is polite to them, and nothing waits for it.
##   node tools/play.js --play=test_mate_story mate_cast0 ... mate_cast5 mate_polite mate_lost mate_seat mate_halves mate_midnight mate_ending
var M: Mate
func is_so(n: String, ok: bool, saw = null) -> void: check(n if ok or saw == null else "%s   %s" % [n, saw], ok)
func mate(role := "damage") -> void:
	var b = Game.boss; Game.boss = null; Mates.I.clear(); Mates.I.rest = 0.0; Mates.I.call_in(role); Game.boss = b; Mates.I.hurry(); M = Mates.I.list[0] if not Mates.I.list.is_empty() else null

func s_mate_cast0() -> void: await _castle(0)
func s_mate_cast1() -> void: await _castle(1)
func s_mate_cast2() -> void: await _castle(2)
func s_mate_cast3() -> void: await _castle(3)
func s_mate_cast4() -> void: await _castle(4)
func s_mate_cast5() -> void: await _castle(5)
const ONLY_YOU := ["vera_ground", "vera_still", "vera_face", "vera_close"]      # everybody's own screen judges whether they keep these
func _castle(part: int) -> void:
	## Every attack of every boss once, at an AI teammate who just stands there. You are out of reach, and it has to be hurt by most of them.
	Story.wake(); P.god = true; P.bot = {"x": 1}; Enemies.I.paused = true; var all := Boss.ACTS.keys().filter(func(k): return k != "claude"); var kind := []; var n := 0; var bad := []
	for k in range(part, all.size(), 6):
		var id: String = all[k]; await _cast_at(id); var b := Game.boss as Boss; if b == null: bad.append(id); continue
		P.god = true; mate(); M.bot = {"go": Vector3.INF}; await wait(0.3); if b is Persona: b.met = true; b.intro = 0.0
		var acts := {}; for ph in b.bars().size(): b.phase = ph + 1; for a in b.acts(): acts[a] = ph + 1
		_haste(6)
		for a in acts:
			if not b.has_method("_a_" + a): bad.append([id, a]); continue
			b.queue.clear(); Combat.I.clear(); Barrage.here().wipe(); b._act("mode", [""]); b.winding = false; b.shell_t = 0.0; b.hop = 0.0; b.goal = Vector3.ZERO; b.phase = acts[a]; b.act_cd = 99.0; b.trick_t = 99.0; b.wave = 9; b.stun = 0.0; if b is Persona and acts[a] == 3: await _step_out(b)
			b.phase = acts[a]; b.hp = b.maxhp * (b.line() + b.bars()[b.phase - 1]) * 0.5; Game.ui.talk.hush(); if b is Persona: b.leap.clear(); b.rest_t = 0.0; b.last_word = true
			var c: Vector3 = b.arena; if not id in Boss.SNAKES: b.position = c
			M.put(Vector3(c.x + 9.0, World.I.height(c.x + 9.0, c.z, c.y) + 0.2, c.z)); P.global_position = Vector3(c.x - b.arena_r * 0.9, World.I.height(c.x - b.arena_r * 0.9, c.z, c.y) + 0.3, c.z); b.target = M; M.max_hp = 1e5; M.hp = 1e5; M.iframe = 0.0; M.cans = 0.0; await get_tree().physics_frame
			var s: float = b.call("_a_" + a); var t := 0.0; var took := 0.0
			while t < minf(s, 9.0) + 1.5 and is_instance_valid(b): await get_tree().physics_frame; t += 1.0 / 60.0; b.act_cd = 99.0; b.trick_t = 99.0; b.eye = M; b.eyed = 9.0; took += M.max_hp - M.hp; M.hp = M.max_hp; M.down = false
			n += 1; if took <= 0.0 and not a in ONLY_YOU: kind.append("%s %s" % [id, a])
			if not is_instance_valid(b) or not is_instance_valid(M): bad.append([id, a, "gone"]); break
		_haste(1); Mates.I.clear(); Enemies.I.clear(); Combat.I.clear(); if Barrage.I: Barrage.I.wipe()
		Game.boss = null; await wait(0.3)
	print("  spared it: ", kind); is_so("%d attacks at somebody who stands there, %d never hurt it" % [n, kind.size()], n > 8 and kind.size() * 4 <= n, kind); is_so("all of them are there, and it as well", bad.is_empty(), bad)

func s_mate_polite() -> void:
	## It lets people speak, and it does not shoot at somebody who is in the middle of a sentence.
	Story.wake(); Story.recall({}); Story.begin(); P.god = true; P.bot = {"x": 1}; Enemies.I.paused = true; var b := await _cast_at("hoa") as Persona; mate(); M.god = true; await wait(3.0); var had := M.casts; await wait(3.0); is_so("it fights what the wish made of her", M.casts > had, M.casts - had)
	b.take(1e9, 0, Vector3.ZERO, P.pid); await wait(0.5); is_so("her second half", b.phase == 2 and not b.out, [b.phase, b.out])
	M.god = false; M.hp = M.max_hp; M.iframe = 0.0; Combat.I.clear(); Barrage.here().wipe(); await get_tree().physics_frame; Combat.I.ring(M.global_position + Vector3(6, 0, 0), 30.0, 8.0, 12.0, 0, Combat.I.hostile_ctx(b, 1.0, 1.0)); var g: Dictionary = Combat.I.rings[0]
	b.take(1e9, 0, Vector3.ZERO, P.pid); M.mind.think(M, 1.0 / 60.0); is_so("a shock ring of hers is called off, and it can still think about it", g.max == 0.0 and g.hit is Dictionary, [g.max, g.hit]); await wait(0.1); is_so("the ring is gone and has hurt nobody", Combat.I.rings.is_empty() and M.hp == M.max_hp, [Combat.I.rings.size(), M.max_hp - M.hp]); M.god = true
	await wait(0.3); is_so("she steps out", b.safe() and b.out); await wait(0.5); had = M.casts; var t := 0.0; while b.safe() and t < 6.0: await wait(0.1); t += 0.1
	is_so("it does not shoot at her meanwhile (%.1f s)" % t, t > 1.0 and M.casts == had, [t, M.casts - had]); b.rest_t = 0.0; await wait(4.0); is_so("only after that", M.casts > had, M.casts - had); Mates.I.clear(); Enemies.I.clear(); Game.boss = null; Game.ui.talk.hush(); await wait(0.3)
	go(0, 330); mate(); M.god = true; await wait(1.5); var T := MateTalk.of(M); var ready := func() -> void: T.manners = MateTalk.Manners.new(); T._chat = 1e6; T.fight_t = 99.0; T.left = 0.0
	ready.call(); is_so("it chats when nobody else does", MateTalk.say(M, "chat") and T.left > 1.0); Game.ui.talk.scene([["margot", "That is a fine."], ["margot", "Two fines."]], false); await wait(0.5); is_so("and stops when somebody of the story has something to say", T.left <= 0.0, T.left)
	ready.call(); is_so("no small talk meanwhile", not MateTalk.say(M, "chat") and T.left <= 0.0); is_so("but it answers you", MateTalk.say(M, "ack_follow") and T.left > 1.0, T.left); ready.call(); is_so("and calls for help", MateTalk.say(M, "down") and T.left > 1.0)
	Comm.order("hold"); await wait(0.3); var c: CommUi = Game.ui.comm; var box: Rect2 = Game.ui.talk.box(); is_so("the answer on your screen stands above their words", Game.ui.talk.busy() and c.plate_y() + 40.0 < box.position.y - 20.0, [Game.ui.talk.busy(), c.plate_y(), box]); is_so("and so does what it says over its head", MateUi.drowned(box.grow(-10.0)))
	Game.ui.talk.hush(); await wait(0.2); is_so("when they are done it is where it always is", is_equal_approx(c.plate_y(), c.size.y * 0.78)); await wait(1.6); ready.call(); is_so("and then it may chat again", MateTalk.say(M, "chat"))
	# those who only stand around are nobody to fight
	Story.visit("margot", P.global_position + Vector3(3, 0, -6)); await wait(1.0); var v: Node3D = Story.here.get("margot"); is_so("somebody stands around", is_instance_valid(v)); face(v.global_position + Vector3.UP * 1.2); await wait(0.2); is_so("the ring does not take them for a monster", Comm.look().get("eid", 0) == 0, Comm.look()); had = M.casts; await wait(3.0); is_so("nor does it", M.casts == had and M.mind.tgt == null, [M.casts - had, M.mind.tgt])

func s_mate_lost() -> void:
	## You are down, it is not: whoever has beaten you goes on with it. When it falls as well the run is over.
	Story.wake(); Story.recall({}); Story.begin(); Game.run = Board.begin(0); P.bot = {"x": 1}; Enemies.I.paused = true; P.god = true; var b := await _cast_at("hoa") as Persona; mate(); M.god = true; M.bot = {"go": Vector3.INF}; b.met = true; b.intro = 0.0; await _step_out(b); P.god = false; _drop_dead(); await wait(3.0)
	is_so("you are down, it stands, and the fight goes on", P.down and not Game.all_down() and is_instance_valid(b) and not Game.ended, [P.down, Game.all_down(), Game.ended]); var act := b.last_act; var d := 0; for i in 40: await wait(0.25); if is_instance_valid(b) and b.last_act != act: d += 1; act = b.last_act
	is_so("she fights it now (%d attacks)" % d, d > 0 and is_instance_valid(b) and b.target == M); M.god = false; M.fall(); await wait(1.6); is_so("it is down as well", Game.all_down())
	await wait(maxf(Story.lament(), 3.0) + 3.0); is_so("then the run is over", Game.ended)

func s_mate_seat() -> void:
	## Those who live in the world are left alone until you have talked to them and asked for a fight. And when you run from it, it ends, whatever your teammate has been told.
	Story.wake(); Story.recall({}); Story.begin(); P.god = true; P.bot = {"x": 1}; Enemies.I.paused = true; await _until(func(): return Story.page.near.has("odette"), 12.0); var q: Array = Story.page.near.odette; go(q[0], q[2] + 5.0); mate(); M.god = true; await _until(func(): return Story.here.has("odette"), 5.0); Enemies.I.clear()
	var v: Node3D = Story.here.get("odette"); is_so("somebody lives here", is_instance_valid(v)); if not is_instance_valid(v): return
	face(v.global_position + Vector3.UP * 1.4); await wait(0.2); is_so("the ring does not take her for a monster", Comm.look().get("eid", 0) == 0, Comm.look()); var had := M.casts; Comm.order("attack"); await wait(2.0); Comm.purse = {}; Comm.order("free"); await wait(3.0); is_so("nor does it, not even when it is sent at her", M.casts == had and M.mind.tgt == null and Game.boss == null, [M.casts - had, M.mind.tgt])
	Comm.purse = {}; Comm.order("follow"); var on := await _asks("odette"); is_so("she takes you up on it", on); var b := Game.boss as Persona; if b == null: return
	await _until(func(): return not b.safe() and b.intro <= 0.0, 6.0); had = M.casts; await wait(5.0); is_so("and now it fights her", M.casts > had and M.mind.tgt == b, [M.casts - had, M.mind.tgt])
	b.take(b.maxhp * 0.3, 0, Vector3.ZERO, P.pid); Comm.purse = {}; Comm.order("hold"); var home := b.arena; go(home.x + b.arena_r + Persona.LET_GO - 14.0, home.z); await wait(Persona.PATIENT + 1.5); is_so("not far enough", Game.boss == b and is_instance_valid(b))
	M.put(b.position + Vector3(6, 0.3, 0)); M.bot = {"go": Vector3.INF}; go(home.x + b.arena_r + Persona.LET_GO + 20.0, home.z); is_so("you have run: she lets it be, although it is still there", await _until(func(): return Game.boss == null, 8.0) and is_instance_valid(M) and M.global_position.distance_to(home) < 60.0, M.global_position.distance_to(home)); M.bot = {}
	is_so("she is back at her place", await _until(func(): return Story.page.near.has("odette") and str(Story.page.near.odette[3]) == "odette", 4.0) and not Story.beaten("odette")); had = M.casts; await wait(2.0); is_so("and it leaves her alone again", M.casts == had, M.casts - had)

func s_mate_halves() -> void:
	## Every part of a fight has a bar of its own. Its shots end one and no more, and nobody but you is paid for the end.
	Story.wake(); Story.recall({}); Story.begin(); P.god = true; P.bot = {"x": 1}; Enemies.I.paused = true; var b := await _cast_at("hoa") as Persona; mate(); M.god = true; await wait(1.0); Floors.sealing = false; b.intro = 0.0; var seen := []
	for i in 3:
		await _until(func(): return not b.safe(), 9.0); seen.append([b.phase, b.out, snappedf(b.bar(), 0.01)]); b.take(1e9, 0, Vector3.ZERO, M.pid); await wait(0.4)
	is_so("three bars, one after the other, each of them full", seen.map(func(s): return s[0]) == [1, 2, 3] and seen.all(func(s): return s[2] > 0.8) and seen[2][1], seen); is_so("then she says goodbye", b.bow_t >= 0.0); var had := M.casts; await wait(1.5); is_so("and it lets her", M.casts == had, M.casts - had)
	is_so("it was yours to win, and is over", await _until(func(): return Game.boss == null, 9.0) and Game.bosses_down.has("hoa")); is_so("nobody below zero has a share of the coins", Enemies.I._others([1]).is_empty() and Enemies.I._others([]).is_empty(), Enemies.I._others([1])); Floors.sealing = true

func s_mate_midnight() -> void:
	## LADY CLAUDE from the door to the bow.
	Story.wake(); Story.recall({}); Story.begin(); P.god = true; P.bot = {"x": 1}; var l := await _lady(); mate(); M.god = true; await wait(1.0); var had := M.casts; is_so("she makes her entrance", l.safe()); await wait(2.0); is_so("and it waits for her", M.casts == had, M.casts - had); l.intro = 0.05; await wait(4.0); is_so("then it fights her", M.casts > had and M.global_position.y > Terrace.Y - 1.0, [M.casts - had, M.global_position])
	M.god = false; M.max_hp = 1e5; M.hp = 1e5; M.bot = {"go": Vector3.INF}; l.eye = null; await wait(12.0); is_so("her spells hurt it", M.hp < M.max_hp, M.hp); M.bot = {}; M.god = true
	for k in 2:
		l.take(1e9, 0, Vector3.ZERO, P.pid); await wait(0.3); is_so("movement %d" % (k + 2), l.phase == k + 2 and l.safe()); await wait(0.4); had = M.casts; await wait(1.5); is_so("  it holds its fire while she changes", M.casts == had, M.casts - had); await wait(Lady.BETWEEN + 0.5)
	l.hp = l.maxhp * 0.05; await wait(1.0); l.take(1e9, 0, Vector3.ZERO, P.pid); await wait(0.5); is_so("she takes her bow", l.bow_t >= 0.0); is_so("and is gone", await _until(func(): return Game.boss == null, 16.0) and Game.bosses_down.has("claude")); await wait(1.5); is_so("it is still there", Mates.I.list.size() == 1 and not M.down and M.global_position.distance_to(P.global_position) < 40.0, [M.down, M.global_position.distance_to(P.global_position)])

func s_mate_ending() -> void:
	## All that comes after her, with it in the middle of the party.
	var add := func() -> void: await _until(func(): return Game.boss != null, 30.0); mate(); M.god = true
	add.call(); await s_ending(); is_so("it came along, out of the save and up the lift", Mates.I.list.size() == 1 and not Mates.I.list[0].down and Mates.I.list[0].global_position.distance_to(Game.player.global_position) < 40.0, Mates.I.list.map(func(m): return [m.down, m.global_position, Game.player.global_position]))
