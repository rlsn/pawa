extends "res://tools/test_mate.gd"
## What an AI teammate says, when it keeps quiet, and the pages and cards that belong to it.
##   node tools/play.js --play=test_mate_talk mate_manners mate_lines mate_talk mate_page mate_sayhost+mate_sayjoin
var told: Array = []           # what came over the wire: [key, line or -1]

func quiet() -> MateTalk:
	## One that has nothing to say of its own accord and has been silent for long enough.
	var t := MateTalk.of(M); t.manners = MateTalk.Manners.new(); t._chat = 1e6; t.left = 0.0; t.fight_t = 99.0; return t

func s_mate_manners() -> void:
	## Without the game: an hour of being asked for everything all the time.
	var T := MateTalk.Manners; var a := T.new(); a.rng.seed = 7
	a.said("chat", 0.0, 3.0); is_so("an order is answered in the middle of small talk", a.may("ack_hold", 0.1, false)); is_so("so is one in a fight", a.may("ack_attack", 0.1, true))
	a.said("ack_hold", 0.1, 2.0); is_so("the same order again gets no second line", not a.may("ack_hold", 1.0, false)); is_so("another one does", a.may("ack_goto", 1.0, false)); is_so("and what comes of it goes before what it said first", a.may("done_hold", 0.6, false) and a.may("cant_hold", 0.6, true))
	is_so("small talk never cuts in", not a.may("chat", 1.0, false)); is_so("nor right after a line", not a.may("chat", 4.0, false)); is_so("but later", a.may("chat", 80.0, false)); is_so("not in a fight", not a.may("chat", 80.0, true) and not a.may("dance", 80.0, true))
	a.said("elite", 100.0, 2.0); is_so("somebody about to fall goes before an elite", a.may("low", 100.5, true)); is_so("an elite does not cut off a cry for help", not (func(): a.said("low", 100.5, 2.0); return a.may("boss", 101.0, true)).call())
	var b := T.new(); var acks := 0; var t := 0.0
	for i in 50: var k: String = ["ack_follow", "ack_hold", "ack_free", "ack_goto"][i % 4]; t = i * 0.1; if b.may(k, t, false): b.said(k, t, 2.0); acks += 1
	is_so("whoever hammers on the ring gets three lines, not fifty", acks == T.FLOOD, acks); is_so("and is heard again later", b.may("ack_hold", 20.0, false))
	for fight in [true, false]:
		var c := T.new(); c.rng.seed = 3; var n := 0; var last := -99.0; var least := 99.0; t = 0.0
		for i in 14400:
			t = i * 0.25
			for k in ["chat", "rain", "dance", "hurt", "elite_down", "win", "boss", "elite"]: if c.may(k, t, fight): c.said(k, t, 2.5); n += 1; least = minf(least, t - last); last = t
		is_so("an hour of everything at once %s: %d lines, with silence after each" % ["in a fight" if fight else "in peace", n], least >= 2.5 + (T.GAP_FIGHT if fight else T.GAP), [n, least])
	var d := T.new(); var l: Array = MateTalk.lines("chat", 0)[1]; var got := []; for i in l.size() * 20: got.append(d.pick("chat", l))
	is_so("every line comes up before one comes again", range(20).all(func(i): var q := got.slice(i * l.size(), (i + 1) * l.size()); q.sort(); return q == l)); is_so("and never one twice in a row", range(1, got.size()).all(func(i): return got[i] != got[i - 1]))
	is_so("no name, no line with a gap in it", MateTalk.lines("saved", 0)[1] == [2] and MateTalk.lines("low", 0)[1].is_empty()); is_so("a reason goes behind a plain no", MateTalk.lines("cant_goto", 1)[0] == "cant" and MateTalk.lines("cant_goto", 0)[0] == "cant_goto")

func s_mate_lines() -> void:
	## Every line in every language: there, short enough for its bubble, and with letters we have.
	for k in Mates.ORDERS: for w in ["ack_", "done_", "cant_"]: if not MateTalk.LINES.has(w + k): is_so("there is a line for %s%s" % [w, k], false)
	var was := Loc.lang; var all := []; for k in MateTalk.LINES: all.append_array(MateTalk.LINES[k])
	is_so("nothing is said in two places", all.size() == all.reduce(func(d, s): d[s] = true; return d, {}).size())
	for lang in ["en", "zh", "ja"]:
		get_parent().ui.set_lang(lang); Kit.font(); var missing := []; var wide := []; var blank := []; var same := {}
		for s in all + MateTalk.NAMES + MateUi.ORDERS.values() + MateUi.ROLES.values().map(func(q): return q[0]):
			if lang != "en" and (not Loc.dict.has(s) or Loc.dict[s] == s or Loc.dict[s].count("{0}") != s.count("{0}")): missing.append(s)
			var x := Loc.t(s); same[x] = same.get(x, 0) + 1; if s in all and Kit.lines(x.format(["BigKevin_2009"]), 250.0, 17, "bold").size() > 2: wide.append(x)
			for ch in x: if ch.unicode_at(0) > 32 and not Kit._src.values().any(func(f): return f.has_char(ch.unicode_at(0))): blank.append(ch)
		is_so("%s: all of it is there" % lang, missing.is_empty(), missing); is_so("%s: two rows at most, even with a long name" % lang, wide.is_empty(), wide); is_so("%s: no letter without a picture (tools/make_fonts.py)" % lang, blank.is_empty(), blank)
		is_so("%s: no two lines read the same" % lang, same.values().max() == 1, same.keys().filter(func(q): return same[q] > 1))
	get_parent().ui.set_lang(was)

func s_mate_talk() -> void:
	Enemies.I.paused = true; var o := open_ground(); go(o.x, o.z); await wait(0.4); calm(); mate(); M.bot = {"go": Vector3.INF}; Game.settings.mate_talk = true
	var hear := Net._h["matesay"] as Callable; Net.on("matesay", func(f, a): told.append([a[1], a[2][1]]); hear.call(f, a))
	var t := MateTalk.of(M); is_so("it says hello", t.text in MateTalk.LINES.hello and t.left > 0.0, t.text); await wait(0.5); is_so("and wears its battery", M.rig.parts.has("pack") and M.rig.parts.bar3.visible)
	M.cans = 0.0; M.hp = M.max_hp * 0.4; await wait(0.4); is_so("which runs down with its health", M.rig.parts.bar1.visible and not M.rig.parts.bar2.visible); M.hp = M.max_hp
	var twin := Look.hero(M.color, M.look); add_child(twin); var pale := func(r: Rig) -> int: return Array(r.parts.head.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]).filter(func(c): return c.a > 0.5 and c.v > 0.75 and c.s < 0.25).size()
	is_so("nothing on it is white enough to glare, and a human in the same suit keeps their own colours", pale.call(M.rig) == 0 and pale.call(twin) > 0 and not twin.parts.has("pack"), [pale.call(M.rig), pale.call(twin)]); twin.queue_free()
	quiet(); told.clear(); M.say("ack_hold"); is_so("an order is answered at once, with a wave", t.left > 0.0 and M.rig.act == 6 and told == [["ack_hold", told[0][1]]] and told[0][1] >= 0, told); M.say("ack_hold"); is_so("pressed twice: only a nod", told.size() == 2 and told[1][1] == -1, told)
	M.say("cant_goto", ["Not right now"]); is_so("it says why it can't", t.text.contains("Not right now"), t.text); M.say("ack_rescue"); is_so("told to help while nobody is down, it covers you", t.text in MateTalk.LINES.ack_cover, t.text)
	Game.settings.mate_talk = false; quiet(); told.clear(); M.say("ack_follow"); M.say("chat"); is_so("switched off: not a word on this screen, but the answer still goes to the ring", t.left <= 0.0 and told[0][0] == "ack_follow" and M.rig.act == 6, told); Game.settings.mate_talk = true
	quiet(); told.clear(); P.hp = P.max_hp * 0.2; await wait(0.6); is_so("you are nearly down", told.any(func(q): return q[0] == "low") and t.text.contains(Game.pname), t.text); P.hp = P.max_hp
	quiet(); told.clear(); M.fall(); await wait(0.6); is_so("it falls", told[0][0] == "down", told); M.get_up(1.0); await wait(0.6); is_so("and gets up", told[-1][0] == "saved", told)
	quiet(); M.rig.act = -1; await wait(1.2); Emote.on_msg(P.pid, [2, 0]); await wait(1.4); is_so("you dance, it dances the same", M.rig.act == 2, M.rig.act); Emote.on_msg(P.pid, [-1, 0]); await wait(0.6); is_so("until you stop", M.rig.act == -1, M.rig.act)
	Emote.on_msg(P.pid, [6, 0]); await wait(1.4); is_so("you wave, it waves back, even when it has just said something", M.rig.act == 6, told)
	quiet(); told.clear(); var e: Enemy = Enemies.I.spawn("thug", P.global_position + Vector3(0, 0.3, -12), 1.0, 1); await wait(0.6); is_so("it points out an elite by its name", told.any(func(q): return q[0] == "elite") and t.text.contains(e.title()), t.text); Enemies.I.clear()
	await _crowded()
	MateTalk.show(M, "ack_hold", ["nonsense", 99, 99]); MateTalk.show(M, "ack_hold", [1, 2]); is_so("nonsense from the network does nothing", true)
	quiet(); told.clear(); Mates.I.dismiss(M); is_so("it says goodbye, and the words stay behind", told[0][0] == "bye" and Fx.I.numbers.any(func(n): return n.s in MateTalk.LINES.bye), told); await wait(1.0)

func _crowded() -> void:
	## Nothing it says or does is written across something else.
	var t := quiet(); var h: Hud = Game.ui.hud; var S := h.size; var cam := P.cam; P.god = true; var put := func(ahead: float, side: float) -> void: M.global_position = P.global_position + P.aim_flat() * ahead + P.aim_flat().cross(Vector3.UP) * side + Vector3.UP * 0.1; M.velocity = Vector3.ZERO
	var tell := func(k: String) -> void: MateTalk.show(M, k, [k, 0, -1, Game.pname]); t.left = 30.0
	put.call(2.0, 0.0); tell.call("low"); await wait(0.3); is_so("on your feet you read it over its head", not t.aside and MateUi.heard(M, cam, S))
	P.down = true; P.dead_t = 14.0; await wait(0.3); var hit := []; var off := 0
	var lines: Array = h.dial.down.duplicate(); M.set_physics_process(false)
	for i in 24 + lines.size():
		put.call(0.5 + i % 4 * 2.5, (i / 4 - 2.5) * 1.6); if i >= 24: M.global_position = cam.project_position(lines[i - 24].get_center(), 9.0) - Vector3.UP * 2.4      # its name right on one of them
		tell.call("low"); await wait(0.15)
		var at := cam.unproject_position(M.global_position + Vector3.UP * 2.4); if t.aside: off += 1; if not h.dial.get("note", Rect2()).has_area(): hit.append([i, "lost"])
		if t.aside: continue
		if MateUi.drowned(MateUi.tag(M, at)): hit.append([i, "nowhere"]); continue      # not asking heard() here: that would set right what the screen got wrong
		var l := MateUi._even(t.text, MateUi.WIDE, MateUi.FS); var b := MateUi._size(l); var p := MateUi.above(M, cam.unproject_position(M.global_position + Vector3.UP * 2.4)) + MateUi._over(b); if h.dial.down.any(func(r): return r.intersects(Rect2(p, b))): hit.append([i, p])
	is_so("you are down: wherever it stands, it never talks across the big words, and no line gets lost (%d of %d under its card)" % [off, 24 + lines.size()], hit.is_empty() and off > 0 and h.dial.down.size() > 2, [hit, off, h.dial.get("down")])
	var c: Rect2 = h.cards[M.pid]; is_so("a monster behind its card keeps its name to itself, and so does one behind its words or the big ones", h.covered(Rect2(c.end - Vector2(30, 30), Vector2(90, 20))) and (not t.aside or h.covered(Rect2(c.position.x + 20, c.end.y + 20, 90, 20))) and h.covered(h.dial.down[0]) and not h.covered(Rect2(S.x * 0.5, S.y * 0.7, 90, 20)))
	M.set_physics_process(true); P.down = false; await wait(0.3); put.call(3.0, 1.0); tell.call("low"); await wait(0.2); is_so("up again, so is its bubble", not t.aside and not h.dial.has("down")); t.left = 0.0

func s_mate_page() -> void:
	## Two steps from the pause menu, and nothing on the screen for whoever does without.
	Enemies.I.paused = true; var o := open_ground(); go(o.x, o.z); await wait(0.4); calm(); Mates.I.clear(); var u: Ui = Game.ui; var m := u.menu; Game.settings.mate_known = true
	is_so("without one there is no card and no room taken", MateUi.room() == 0.0 and not u.hud.cards.keys().any(func(k): return k < 0))
	u.open_pause(true); await wait(0.1); m._press(m._hit("mate")); await wait(0.1); is_so("the page offers four kinds", MateUi.ROLES.keys().all(func(k): return not m._hit("role_" + k).is_empty())); m._press(m._hit("role_guard")); await _until(func(): return not Mates.I.list.is_empty(), 8.0)
	is_so("one click and it is there, and the menu is gone", Mates.I.list.size() == 1 and Mates.I.list[0].role.begins_with("guard") and not m.visible); M = Mates.I.list[0]; M.bot = {"go": Vector3.INF}; await wait(0.4); is_so("with a card", u.hud.cards.has(M.pid))
	var perks := M.perks.duplicate(); M.perks = ["lead"]; u.open_build(); await wait(0.4); var b: BuildUi = u.build; b.friend = M.pid; await wait(0.4)
	var looks := b.areas.filter(func(a): return a[1] == "look" and a[2] is String and a[2] == "lead"); if not looks.is_empty(): b.mouse = looks[0][0].get_center(); u.at = b.mouse; b.still = 0.0; await wait(0.4)
	is_so("its perk is explained for a teammate", b.tip.get("perk", "") == "lead" and b.tip.get("mate", false)); u.close_all(); M.perks = perks
	M.orders = {"k": "hold", "at": M.global_position, "eid": 0, "by": Net.my_id}; is_so("which says what it was told, and by whom", MateUi.order(M) == "Guarding this spot" and MateUi.boss_of(M) == "you said so"); M.orders = {"k": "attack", "at": Vector3.INF, "eid": 987654, "by": 0}; is_so("also when that is gone by now", MateUi.order(M) == "Hunting" and MateUi.boss_of(M) == "")
	M.orders.by = 77; is_so("nobody is named when nobody knows who it was", MateUi.boss_of(M) == "", MateUi.boss_of(M)); M.orders["who"] = "Mango"; is_so("whoever has left since still has a name", MateUi.boss_of(M) == "Mango said so", MateUi.boss_of(M))
	u.open_pause(true); await wait(0.1); m._press(m._hit("mate")); await wait(0.1); Net.is_host = false; Net.host_id = 2; Net.peers[2] = {"name": "Mango", "color": 1}; await wait(0.1); is_so("a guest can look at it, but not send it away", not m._hit("matepow").is_empty() and m._hit("matebye").is_empty()); Mates.I.clear(); await wait(0.1); is_so("nor call one, and reads why", m._hit("role_auto").is_empty() and MateUi.why_not().contains("Mango"))
	Net.is_host = true; Net.host_id = 1; Net.peers.clear(); u.close_all(false); mate(); u.open_pause(true); await wait(0.1); m._press(m._hit("mate")); await wait(0.1); m._press(m._hit("matebye")); await wait(0.3); is_so("home in two steps as well", Mates.I.list.is_empty() and not m.visible)
	Game.settings.mate_known = false; Game.stats.time = 10.0; Game.stats.deaths = 0; u.hud.toasts.clear(); P.fire_t = 99.0; P.hurt_t = 99.0; await wait(0.3); is_so("nobody is told about it in the first minutes", not Game.settings.mate_known); Game.stats.time = 300.0; P.fire_t = 99.0; P.hurt_t = 99.0; await wait(0.3); is_so("later on, once", Game.settings.mate_known and u.hud.toasts.any(func(q): return q.s == "All alone out here?"))
	Game.stats.time = 0.0

func s_mate_sayhost() -> void:
	## Pairs with s_mate_sayjoin through a running server: the host has one, the guest reads it in Chinese and gives it an order.
	var m := get_parent(); DirAccess.remove_absolute(code_file()); m.start("host", ""); while not Game.playing: await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": false}; Enemies.I.paused = true; go(0, 330); await wait(0.3); mate("guard"); M.bot = {"go": Vector3.INF}; _signal(Net.room)
	check("a friend comes", await _until(func(): return not Game.puppets.is_empty(), 60.0)); await _awaits("in", 60.0); quiet(); M.say("ack_follow"); _signal("said")
	check("the friend gives an order", await _until(func(): return M.orders.k == "hold", 30.0)); is_so("and the card here says whose it was", MateUi.boss_of(M) == Loc.f("{0} said so", [Game.puppets.values()[0].pname]), MateUi.boss_of(M)); M.fall(); await _awaits("out", 60.0)

func s_mate_sayjoin() -> void:
	await _until(func(): return FileAccess.file_exists(code_file()) and FileAccess.get_file_as_string(code_file()).length() >= 4, 90.0); var u: Ui = get_parent().ui; u.set_lang("zh"); u.menu.lobby.link = ["", ""]; get_parent().start("join", FileAccess.get_file_as_string(code_file()))
	await _until(func(): return Game.playing and Net.online and not Mates.I.list.is_empty(), 60.0); P = Game.player; P.god = true; P.bot = {"x": false}; go(3, 332); check("the guest sees it", Mates.I.list.size() == 1); if Mates.I.list.is_empty(): _signal("out"); return
	M = Mates.I.list[0]; await wait(1.0); check("with its battery on", M.rig.parts.has("pack")); _signal("in"); await _awaits("said"); var t := MateTalk.of(M)
	check("and reads what it says, in Chinese", await _until(func(): return t.text in MateTalk.LINES.ack_follow.map(func(s): return Loc.dict[s]), 8.0)); is_so("the pause menu says whose it is", MateUi.stop() == Loc.f("{0} is with you", [M.pname]), MateUi.stop())
	Mates.I.order(M, "hold", M.global_position); check("the order comes back on its card", await _until(func(): return M.orders.k == "hold" and MateUi.boss_of(M) == Loc.t("you said so"), 10.0)); check("the guest hears it fall", await _until(func(): return M.down and t.text in MateTalk.LINES.down.map(func(s): return Loc.dict[s]), 10.0)); _signal("out"); await wait(1.0)

# ------------------------------------------------------------------ a separate room
func s_mate_testhost() -> void:
	## Pairs with s_mate_testjoin: a separate room can have one, and nothing of it reaches the host's own world.
	var m := get_parent(); DirAccess.remove_absolute(code_file()); m.start("solo", ""); await _until(func(): return Game.playing, 60.0); await wait(0.5); Game.gold = 77; Game.stats.time = 500.0; m.to_title(); await wait(0.3)
	var id := Game.world; var kept := JSON.stringify(Game.worlds.all[id]); var tale := Story.pack().duplicate(true); var lobby = m.ui.menu.lobby; lobby.opened("host"); lobby.fresh_map = false; m.start("host", ""); await _until(func(): return Game.playing, 60.0)
	P = Game.player; P.god = true; P.bot = {"x": false}; Enemies.I.paused = true; go(0, 330); await wait(0.3); check("a separate room", Net.online and Game.world != id); is_so("one can be called there", Mates.I.can_call() == "", Mates.I.can_call()); mate("guard"); M.bot = {"go": Vector3.INF}; _signal(Net.room)
	check("a friend comes", await _until(func(): return not Game.puppets.is_empty(), 60.0)); check("and tells it what to do", await _until(func(): return M.orders.k == "hold", 40.0)); var e := Enemies.I.spawn("thug", M.global_position + Vector3(0, 0, -9), 0.0); e.maxhp = 1e6; e.hp = 1e6; M.bot = {}; Mates.I.order(M, "attack", e.center(), e.eid); var shown := Game._hits.size()
	check("it fights there", await _until(func(): return e.hp < e.maxhp, 12.0)); is_so("what it does is not on your damage meter", Game._hits.size() == shown, Game._hits.size()); M.fall(); await wait(0.5); Game.save(); await _awaits("out", 60.0); Mates.I.dismiss(M); await wait(0.2); m.to_title(); await wait(0.3)
	check("back at the title without one", Mates.I.list.is_empty() and Mates.here.is_empty()); is_so("your world is as it was", JSON.stringify(Game.worlds.all[id]) == kept); Game.open_world(id); await m.start("solo", ""); await wait(1.0); check("and so is the story", Story.pack() == tale)
	is_so("your own world knows nothing of it", Game.gold == 77 and Mates.I.list.is_empty() and not Game.run.has("mate") and not Game.run.has("cans"), [Game.gold, Mates.I.list.size(), Game.run])

func s_mate_testjoin() -> void:
	await _until(func(): return FileAccess.file_exists(code_file()) and FileAccess.get_file_as_string(code_file()).length() >= 4, 120.0); if Game.playing: get_parent().to_title(); await wait(0.3)
	var had := Game.worlds.all.size(); get_parent().start("join", FileAccess.get_file_as_string(code_file()))
	check("the guest has it too", await _until(func(): return Game.playing and Net.online and not Mates.I.list.is_empty(), 60.0)); if Mates.I.list.is_empty(): _signal("out"); return
	P = Game.player; P.god = true; P.bot = {"x": false}; M = Mates.I.list[0]; go(3, 332); await wait(1.0); Mates.I.order(M, "hold", M.global_position); check("and sees it go down", await _until(func(): return M.down, 60.0)); _signal("out"); await wait(2.0); get_parent().to_title(); await wait(0.3); check("the room is saved for the guest", Game.worlds.all.size() == had + 1)
