extends "res://tools/bot.gd"
## The rules of play, checked in the running world. Needs no window; the bot scenes can be named here too.
##   ./gd.sh --headless --audio-driver Dummy -- --play=test_play --scene=rules
const POT := {"mana": 600.0, "regen": 200.0, "cap": 10}

func tree(slots: Array) -> Array:
	var p := Mods.starter_potential(Mods.LATENT).duplicate(); p.merge(POT, true); if slots.size() > 10: p.mana = 9000.0; p.cap = 26
	return Power.new(p, slots).cast()

func mine(slots: Array, from: Vector3, dir: Vector3, dm := 1.0) -> void:
	var c := Player.ctx([0, [], from, dir, randi(), dm, 1.0, 1.0, 0.0, 0.0], true, P); Combat.I.cast(c, tree(slots), from, dir)

func _fresh() -> void:      # a new game with the modules the lesson is made for
	Game.reset_profile(); Game.powers = [Power.new(Mods.starter_potential(Mods.LATENT), ["", "", "spark", "spark"]), Power.new(Mods.starter_potential(Mods.TEMPER), ["nade"])]; Game.inv = {"dmg": 1, "x2": 1, "bounce": 1}; Game.kit = ["spark", "nade", "dmg", "x2", "bounce"]
	for id in Game.kit: Game.seen_mods[id] = true

func still(type: String, at: Vector3, deck := []) -> Enemy:      # a monster that only stands there
	var e := Enemies.I.spawn(type, at, 0.0, -1, deck); e.def = e.def.duplicate(); e.def.ai = "none"; e.position = at; e.maxhp = 1e5; e.hp = 1e5; return e

func ticks(n: int) -> void: for i in n: await get_tree().physics_frame

func calm() -> void:
	for e in Enemies.I.units.duplicate(): if not e.is_dummy(): Enemies.I._remove(e)
	Combat.I.clear(); Combat.I.hits.clear(); P.bot = {"x": 1}; P.god = false; P.max_hp = 5000.0; P.hp = 5000.0; P.iframe = 0.0; P.grace = 0.0; P.shaken = 0.0; P.burn = 0.0; P.tox = 0.0; P.velocity = Vector3.ZERO

func open_ground() -> Vector3:      # level, empty grass outside town protection, and nothing in the way of what flies past the targets and comes back
	for i in 400:
		var a := i * 2.4; var r := 60.0 + i * 0.8; var c := Vector3(20 + cos(a) * r, 0, 330 + sin(a) * r); var h := World.I.height(c.x, c.z, c.y); var ok := h > 1.0
		# An unprovoked monster cannot acquire the player or cross into town.
		if Enemies.I.in_town(c): continue
		for k in 24:
			var x := c.x + cos(k * 0.262) * 14.0; var z := c.z + sin(k * 0.262) * 14.0
			ok = ok and absf(World.I.height(x, z) - h) < 1.6 and not World.I.blocked(x, z) and not Enemies.I.in_town(Vector3(x, h, z))
		var eye := Vector3(c.x, h + 1.4, c.z - 0.55); var foe := Vector3(c.x, World.I.height(c.x, c.z - Power.RANGE) + 0.95, c.z - Power.RANGE)      # a hubcap thrown at the target only turns round 37 m away
		if ok and Combat.I._ray(Vector3(c.x - 14, h + 1.5, c.z), Vector3(c.x + 14, h + 1.5, c.z), 1 | 8).is_empty() and Combat.I._ray(Vector3(c.x, h + 1.5, c.z - 14), Vector3(c.x, h + 1.5, c.z + 14), 1 | 8).is_empty() and Combat.I._ray(eye, eye + (foe - eye).normalized() * 37.0, 1 | 8).is_empty(): return Vector3(c.x, h, c.z)
	print("  no open ground found"); return Vector3(120, World.I.height(120, 330), 330)

# ------------------------------------------------------------------ fighting
func s_rules() -> void:
	Enemies.I.paused = true; var o := open_ground(); go(o.x, o.z); print("  on open ground at ", o.snapped(Vector3.ONE)); await wait(0.4)
	await _contact_ranges(o); await _hitboxes(o); await _blows(o); await _dodges(o); await _boss_ram(); await _mirror(); await _payback(o); await _thrown(o); await _crowd(o)

func _contact_ranges(o: Vector3) -> void:
	calm()
	var e := still("gnome", o + Vector3.FORWARD * 6.0)
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.08, 3, 3)
	collider.shape = box
	wall.add_child(collider)
	add_child(wall)
	wall.global_position = e.center() + Vector3.LEFT * (e.hr + 0.1)
	await ticks(2)
	var combat := Combat.I
	mine(["spark"], P.center(), Vector3.FORWARD)
	var shot: Combat.Proj = ours().back()
	var edge := e.center() + Vector3.RIGHT * (e.hr + shot.r + 0.16)
	var approaching := e.center() + Vector3.BACK * (e.hr + shot.r + 0.12)
	check("a head-on shot does not drop its payload early", not combat._touch(shot, approaching + Vector3.BACK, approaching))
	var wide := edge + Vector3.RIGHT * 0.15
	var covered := e.center() + Vector3.LEFT * (e.hr + shot.r + 0.16)
	check("the extra margin cannot reach through cover", not combat._touch(shot, covered + Vector3.BACK, covered + Vector3.FORWARD))
	wall.queue_free()
	check("a clear miss still misses", not combat._touch(shot, wide + Vector3.BACK, wide + Vector3.FORWARD))
	shot.depth = Combat.STAGE
	check("triggered shots keep their radius", not combat._touch(shot, edge + Vector3.BACK, edge + Vector3.FORWARD))
	shot.depth = 0
	check("a direct spark catches a grazing shot", combat._touch(shot, edge + Vector3.BACK, edge + Vector3.FORWARD) and shot.hit.has(e.eid))
	mine(["mine"], e.center() + Vector3.RIGHT * 2.5, Vector3.FORWARD)
	var friendly: Combat.Proj = ours().back()
	combat._step(friendly, 0.51)
	check("a player mine still fires at 2.5 m", friendly.dead)
	combat.cast(combat.hostile_ctx(e, 1.0), tree(["mine"]), P.center(), Vector3.FORWARD)
	var trap: Combat.Proj = combat.projs.back()
	trap.pos = P.position + Vector3(1.0, 0.12, 0)
	combat._step(trap, 0.45)
	check("a mine takes time to arm", not trap.dead)
	trap.pos.x += 0.6
	combat._step(trap, 0.1)
	check("passing 1.6 m from an armed enemy mine is safe", not trap.dead)
	trap.pos.x -= 0.6
	combat._step(trap, 0.02)
	check("stepping within 1 m triggers the full blast", trap.dead and is_equal_approx(trap.xr, 4.8))
	calm()

func _hitboxes(o: Vector3) -> void:
	## What the crosshair says is a hit, is a hit; for the slow shot and for the instant one.
	calm(); P.global_position = o + Vector3(0, 0.2, 40)
	for t in ["thug", "wasp", "gull", "drone", "rat", "treant", "wisp"]:
		if not EnemyDB.E.has(t): continue
		var e := still(t, o + Vector3(0, 5, 0)); e.flying = true; await ticks(3); var wrong := []; var r: float = e.hr
		for q in [Vector2(0, 0), Vector2(0.85, 0), Vector2(-0.85, 0), Vector2(0, 0.8), Vector2(0, -0.8), Vector2(1.9, 0), Vector2(0, 2.0)]:
			var tall: float = e.hs + r; var aim := e.center() + Vector3(q.x * r, q.y * tall, 0); var a := aim + Vector3(0, 0, 12.0); var hit := {}
			for k in 2:
				e.hp = e.maxhp; mine(["spark"] if k == 0 else ["zap"], a, Vector3(0, 0, -1)); await ticks(26 if k == 0 else 3); hit[k] = e.hp < e.maxhp
			var want := absf(q.x) < 1.0 and absf(q.y) < 1.0
			if hit[1] != want or (want and not hit[0]) or (not want and hit[0] and q.length() * (r if q.y == 0.0 else tall) > (r if q.y == 0.0 else tall) + 0.6): wrong.append([q, hit])
		check("C1 %s: bolt and orb agree with the model %s" % [t, wrong if wrong else ""], wrong.is_empty()); calm()

func _rerolls(full: Array) -> void:
	## Other tickets for coins: 50, then 50 more each time, and the next boss goes on from there.
	var o: OverUi = Game.ui.over; var purse := Game.gold; Game.rerolls = 0; Game.passed = []
	for build in [["", "spark"], full]:
		Game.powers = [Power.new(Mods.pot_base(4, 3), build.duplicate()), Power.new(Mods.pot_base(4, 3), build.duplicate())]; var again := 0; var slow := 0; Game.gold = 1000000
		for k in 12:
			Game.luck = 2000 + k; Game.rerolls = 0; Game.passed = []; var a := Game.tickets(); var t := Time.get_ticks_msec(); var b := Game.reroll(a); slow = maxi(slow, Time.get_ticks_msec() - t); again += b.filter(func(q): return q in a).size()
			if b.size() != a.size(): again += 100
		check("a reroll deals as many tickets, and others (%d of 36 came back, %d ms at most)" % [again, slow], again == 0 if build != full else again <= 3)
	Game.luck = 1011; Game.rerolls = 0; Game.passed = []; Game.owed = 1; Game.gold = 320; var paid := []; o.visible = false; o.kept = []; Game.ui.unfold(); await wait(1.0)
	var first: Array = o.choices.duplicate(); check("the cursor does not begin on the button", not o._hit("reroll")[0].has_point(o.aside()) and range(first.size()).all(func(i): return not o._hit("p%d" % i)[0].has_point(o.aside())))
	for i in 3: var had := Game.gold; o._press(o._hit("reroll")); o._press(o._hit("reroll")); paid.append(had - Game.gold); await wait(0.7)
	check("50, 100, 150 coins, and a double click pays once %s" % [paid], paid == [50, 100, 150] and Game.rerolls == 3 and o.choices != first)
	var now: Array = o.choices.duplicate(); o._press(o._hit("reroll")); check("without the coins nothing happens", Game.gold == 20 and Game.rerolls == 3 and o.choices == now)
	Game._unpack(Game._pack()); check("a reload gives neither the old tickets nor the old price", Game.tickets() == now and Game.reroll_cost() == 200)
	await wait(0.6); o._choose(0); await wait(1.2); check("the next boss goes on from that price", Game.owed == 0 and Game.passed.is_empty() and Game.reroll_cost() == 200 and not o.visible)
	Game.owed = 1; Game.perks = Game.PERKS.keys(); Game.powers = [Power.new(Mods.pot_base(4, 3), ["", ""]), Power.new(Mods.pot_base(4, 3), ["", ""])]; Game.perks.erase("vits"); Game.perks.erase("cardio"); Game.gold = 5000
	var few := Game.tickets(); var got := Game.reroll(few); check("nobody pays for the same tickets %s %s" % [few, got], got.any(func(q): return not q in few) if not got.is_empty() else Game.gold == 5000 and Game.rerolls == 3)
	Game.owed = 0; Game.perks = ["cardio", "vits"]; Game.gold = purse; Game.rerolls = 0; Game.passed = []; Game.luck = 1011; check("a new world begins at 50 again", Game.reroll_cost() == 50); Game.owed = 1

func s_picks() -> void:
	## Every choice after a boss leaves a card between the perks, also the ones that are none. They only show what was chosen and count for nothing.
	Enemies.I.paused = true; P.god = true; P.bot = {"x": 1}; go(0, 330); equip(0, ["dmg", "spark", "fire"]); equip(1, ["nade"], {"name": "Patient Talent"}); Game.perks = []; Game.own = {}; Game._regrow()
	var names := func() -> Array: return Game.shelf(Game.perks, Game.picks).map(func(it): return it if it is String else it.get("m", it.k))
	for k in ["cardio", "core:1", "merge:spark:home", "idea", "core:0:slot", "vits"]: Game.owed = 1; Game.choose_perk(k)
	var all := ["cardio", "core:1:mana", "merge:spark:home", "idea", "core:0:slot", "vits"]; check("a card for every choice, in order %s" % [names.call()], names.call() == all); check("but only perks are perks", Game.perks == ["cardio", "vits"] and not Game.has("idea"))
	var said := OverUi.told(Game.picks[0]); Mods.charge(Game.powers[1].pot); check("a potential's card keeps what it said then: %s" % [said], OverUi.told(Game.picks[0]) == said and "+1" in said[0])
	Game.add_mod("chain", 1, true); check("your own idea becomes what you built in", Game.build_in("spark", "chain") and names.call()[3] == "merge:spark:chain" and Game.picks.size() == 4 and Game.own.spark == ["home", "chain"] and OverUi.pics(Game.picks[2]) == ["spark", "chain"]); all[3] = "merge:spark:chain"
	# where the potential is now
	var at := func() -> int: return Game.whereabouts(Game.picks[0])
	var pot: Dictionary = Game.powers[1].pot; var seen := [at.call()]; Game.powers[1].set_pot(Mods.starter_potential(Mods.TEMPER)); Game.pots = [pot]; seen.append(at.call()); var bag := OverUi.told(Game.picks[0]); Game.pots = []; seen.append(at.call()); var gone := OverUi.told(Game.picks[0]); Game.powers[0].set_pot(pot); seen.append(at.call())
	check("its card knows where that potential is %s" % [seen], seen == [1, 2, 3, 0] and bag[1].begins_with(said[1]) and gone[1].begins_with(said[1]) and bag != gone and bag != said); Game.powers[1].set_pot(pot); equip(0, ["dmg", "spark", "fire"])
	# saves
	var was := Game.picks.duplicate(true); var t := Game._pack(); Game._unpack(t); check("they are saved", Game.picks == was and names.call() == all and at.call() == 1 and Game.perks.size() == 2)
	Game.choose_perk("idea"); var old: Dictionary = JSON.parse_string(Game._pack()); old.erase("picks"); for p in old.powers: p.pot.erase("tag")
	Game._unpack(JSON.stringify(old)); check("an older save gets them back %s" % [names.call()], names.call() == all + ["idea"] and Game.perks.size() == 2 and Game.ideas == 1); check("  without guessing which potential it was", at.call() == -1 and not Game.picks[0].has("n") and not "+" in OverUi.told(Game.picks[0])[0])
	old.diary = []; Game._unpack(JSON.stringify(old)); var few: Array = names.call(); check("  and without a diary only what is certain %s" % [few], few == ["merge:spark:home", "merge:spark:chain", "idea", "cardio", "vits"])
	old = JSON.parse_string(t); old.perks.push_front("promo"); for r in old.picks: r.at += 1
	Game._unpack(JSON.stringify(old)); check("a perk that is no more leaves the order alone", names.call() == all); old.picks = [5, {"k": "merge:spark:nope", "at": 0}, {"k": "core:7:slot"}, {"k": "core:0:always:nope"}, {"k": "idea", "m": 3}, {"k": []}]; Game._unpack(JSON.stringify(old)); check("nonsense in a save is dropped", Game.picks.is_empty()); Game._unpack(t)
	# others
	Game.pots = [Game.powers[1].pot]; Game.powers[1].set_pot(Mods.starter_potential(Mods.TEMPER)); var wire: Array = bytes_to_var(var_to_bytes(Game.my_build())); Game._on_build(99, wire); var theirs: Array = Game.peer_picks[99]; check("a friend sees them, and that the potential is in the bag", theirs.map(func(r): return r.get("m", r.k)) == ["core:1:mana", "merge:spark:home", "merge:spark:chain", "core:0:slot"] and Game.whereabouts(theirs[0]) == 2 and OverUi.told(theirs[0]) == OverUi.told(Game.picks[0]) and theirs[0].tag == 0)
	Game._on_build(99, [wire[0], wire[1], wire[2], [7, null, {"k": "core:0:slot", "at": INF, "n": 5, "v": [NAN]}, {"k": "merge:spark"}, {"k": "core:0:mana", "n": "x", "v": [NAN, "a", -5, 1e300], "st": 99}]]); theirs = Game.peer_picks[99]; for r in theirs: OverUi.told(r)
	check("nonsense from strangers is made safe %s" % [theirs], theirs.size() == 2 and theirs[0].at == 0 and theirs[1].v[0] == 0); Game._on_build(99, wire.slice(0, 3)); check("an older version says nothing about them", Game.peer_picks[99] == [] and Game.peer_perks[99].size() == 2)
	# on the screen
	var q := Puppet.new(); q.pid = 99; q.pname = "Pal"; q.color = 3; get_parent().add_child(q); Game.puppets[99] = q; q.position = P.position + Vector3(3, 0, 3); q.tp = q.position; Game._on_build(99, wire); Game.owed = 0; Game.ui.open_build(); await wait(0.8); var b: BuildUi = Game.ui.build
	var on := func(kind: String, n: int) -> void: var l := b.areas.filter(func(a): return a[1] == kind); b.mouse = l[n][0].get_center(); Game.ui.at = b.mouse; b.still = 0.0; await wait(0.4)
	for i in 6: await on.call("mine", i); check("card %d explains itself" % i, b.tip.get("perk", b.tip.get("pick", {}).get("m", b.tip.get("pick", {}).get("k", ""))) == all[i]); await snap()
	Game.pots = []; await on.call("mine", 1); await snap(); b.friend = 99; await wait(0.3); var looks := b.areas.filter(func(a): return a[1] == "look" and a[2] is String and a[2] != ""); check("a friend's card has them as well", looks.size() == 6); b.mouse = looks[1][0].get_center(); Game.ui.at = b.mouse; b.still = 0.0; await wait(0.4); check("  and they explain themselves", b.tip.get("pick", {}).get("k", "") == "core:1:mana"); await snap()
	var lots := range(70).map(func(i): return Game.picks[i % 4].merged({"at": 2})); Game.picks = lots; Game._on_build(99, Game.my_build())
	for big in [1, 2]:
		Game.settings.uisize = big; get_parent().ui.rescale(); b.friend = 99; await wait(0.4); var box: Rect2 = b.areas.filter(func(a): return a[1] == "friendbox")[0][0]; check("many of them stay on a friend's card (size %d)" % big, b.areas.filter(func(a): return a[1] == "look").all(func(a): return box.encloses(a[0])) and Rect2(Vector2.ZERO, b.size).encloses(box)); await snap()
		b.friend = 0; await on.call("mine", 27); check("  and on yours, the rest behind the last place", b.areas.filter(func(a): return a[1] == "mine").size() == 28 and b.areas.filter(func(a): return a[1] == "mine").all(func(a): return b.me_box().encloses(a[0])) and b.tip.get("perks", []).size() == 72 - 27); await snap()
	Game.ui.close_all(); Game.ui.open_map(false); await wait(0.5); var m: MapUi = Game.ui.map; var tiles := m.hots.filter(func(h): return h[1].begins_with("pk")); check("the map page has them too, all on the page (%d)" % tiles.size(), tiles.size() > 7 and tiles.all(func(h): return Rect2(Vector2.ZERO, m.size).encloses(h[0]))); await snap(); Game.ui.close_all(); Game.settings.uisize = 1; get_parent().ui.rescale(); Game.puppets.erase(99); q.queue_free()
	# the next world, the practice room, and a new game
	Game._unpack(t); Game.save(); var n := Game.picks.duplicate(true); Game.enter_practice(); var inside := Game.picks.size(); Game.leave_practice(); check("the practice room has none, and gives them back", inside == 0 and Game.picks == n)
	check("the next world keeps them", Game.follow(Worlds.after(Game.world)) and Game.picks == n); Game.new_game(1); check("a new game begins without", Game.picks.is_empty())

func _blows(_o: Vector3) -> void:
	var lose := func(list: Array) -> float:
		calm()
		for d in list: P.hurt(d, 0, Vector3.ZERO, null)
		return 5000.0 - P.hp
	var a: float = lose.call([20.0, 9.0]); var b: float = lose.call([9.0, 20.0]); var alone: float = lose.call([20.0]); var near: float = lose.call([9.0])
	check("C5 the order of one blow does not matter (%.1f, %.1f)" % [a, b], absf(a - b) < 0.01); check("C5 a direct hit hurts more than a near miss", a >= alone and alone > near)
	calm(); for i in 12: P.hurt(10.0, 0, Vector3.ZERO, null)
	var burst := 5000.0 - P.hp; await wait(0.2); var h := P.hp; P.hurt(10.0, 0, Vector3.ZERO, null)
	check("C5 a volley in one moment is capped (%.1f), the next blow counts in full" % burst, burst < 20.0 and absf(h - P.hp - 10.0 * maxf(1.0 - Game.stat("armor"), 0.3)) < 0.2)
	calm(); P.iframe = 5.0; P.hurt(10.0, 0, Vector3.ZERO, null); check("C5 a dodge takes nothing", P.hp == 5000.0)
	calm(); P.hp = 1000.0; P.hurt_t = 99.0; await ticks(30); check("C5 nobody heals just by staying out of trouble (%.1f)" % P.hp, P.hp == 1000.0)
	calm()

func _dodges(o: Vector3) -> void:
	calm(); go(o.x, o.z, 0.2); await ticks(20); var e := still("thug", o + Vector3(0, 0, -13)); await ticks(2); P.hp = 5000.0
	var c := Enemies.I._ctx(e, 5); Combat.I.cast(c, tree(["home", "spark"]), e.center() + Vector3(0, 0, 1.2), Vector3(0, 0, 1)); var shots := Combat.I.projs.size()
	for i in 200:
		if Combat.I.projs.is_empty(): break
		if Combat.I.projs[0].pos.distance_to(P.center()) < 2.5: P.iframe = maxf(P.iframe, 0.3)
		await get_tree().physics_frame
	check("C6 a homing shot you dodged does not come around again", shots == 1 and P.hp == 5000.0); calm()
	# sprinting without paying a dash for it
	go(o.x, o.z - 12, 0.2); P.yaw = PI; P.bot = {KEY_W: true}; await wait(0.6); var walk := Vector2(P.velocity.x, P.velocity.z).length(); var d := P.dashes; P.run = true; await wait(0.6); var runs := Vector2(P.velocity.x, P.velocity.z).length()
	check("C2 sprinting costs no dash (%.1f to %.1f m/s, %.1f dashes)" % [walk, runs, P.dashes], runs > walk * 1.15 and P.dashes >= d); P.run = false; P.bot = {"x": 1}

func _boss_ram() -> void:
	calm(); for a in Geo.ARENAS: if a.boss == "oldgrowth": go(a.p.x, a.p.y, 0.3)
	var at := P.global_position; var spot := func(dx: float, dz: float) -> Vector3: return Vector3(at.x + dx, World.I.height(at.x + dx, at.z + dz) + 0.1, at.z + dz)
	for w in [["in the lane", 0.0, true], ["one step outside the lane", 0.0, false]]:
		calm(); var b := Enemies.I.spawn("boss:oldgrowth", spot.call(0.0, -22.0), 0) as Boss; b.arena = at; b.intro = 0.0; b.act_cd = 99.0; P.global_position = spot.call(0.0, 0.0); await ticks(2); await _hear_out(b); P.global_position = spot.call(0.0, 0.0); b.position = spot.call(0.0, -22.0); b.act_cd = 99.0; b.queue.clear(); b.target = P; P.hp = 5000.0; b.trick_t = 99.0
		var hurts := 0; var h := P.hp; b._run(Vector3(0, 0, 1), 1.6, 52.0)
		if not w[2]: await ticks(3); P.global_position = spot.call(b.ram_w() + 1.0, 0.0)
		var hold := P.global_position
		for i in 170:
			await get_tree().physics_frame
			if P.hp < h: hurts += 1; h = P.hp
			if hurts == 0: P.global_position = Vector3(hold.x, P.global_position.y, hold.z)
			b.act_cd = 99.0
		check("C3 the charge, standing %s: %d hit(s)" % [w[0], hurts], hurts == (1 if w[2] else 0))
	calm()

func _mirror() -> void:
	calm(); var worst := 0.0; var strongest := 0.0
	for s in [["dup3", "omg", "dup3", "glass", "sedan"], ["x2", "spark", "spark"], ["spark_t", "omg", "nade"]]:
		var t := tree(s); var v := Boss.peak(t); strongest = maxf(strongest, v); worst = maxf(worst, v * minf(1.0, Boss.MIRROR[1] / maxf(v, 1.0)))
	check("C4 a copied build never lands more than %d (the original carries %d)" % [Boss.MIRROR[1], strongest], worst <= Boss.MIRROR[1] + 0.01 and strongest > Boss.MIRROR[1])

func _payback(o: Vector3) -> void:
	calm(); go(o.x, o.z); var got := {}; Net.on("edie", func(f: int, a: Array): got[a[0]] = a[1]; Enemies.I._on_die(f, a))
	var e := still("thug", o + Vector3(6, 0, 0)); e.take(5.0, Mods.FIRE, Vector3.ZERO, 77); e.take(5.0, Mods.TOX, Vector3.ZERO, 88); e.burn = 0.0; e.hp = 0.001; await ticks(4)
	var f := still("thug", o + Vector3(-6, 0, 0)); f.take(5.0, Mods.TOX, Vector3.ZERO, 88); f.take(5.0, Mods.FIRE, Vector3.ZERO, 77); f.hp = 0.001; await ticks(4)
	check("C7 poison and fire each credit whoever applied them %s" % got, got.values() == [88, 77]); Net.on("edie", Enemies.I._on_die); calm()
	Enemies.I.dealt.clear(); Game.stats.dmg = 0.0; var g := still("thug", o + Vector3(6, 0, 0)); g.maxhp = 100.0; g.hp = 100.0; g.take(30.0, 0, Vector3.ZERO, Net.my_id); g.take(1e6, 0, Vector3.ZERO, Net.my_id); var h := still("thug", o + Vector3(-6, 0, 0)); h.maxhp = 100.0; h.hp = 100.0; h._drain(25.0, Net.my_id, 1); h.take(10.0, 0, Vector3.ZERO, 0)
	await ticks(45); check("C7 damage dealt is what they lost, burning too, nothing left over: %s" % Game.stats.dmg, is_equal_approx(Game.stats.dmg, 125.0) and Enemies.I.dealt.is_empty()); calm()

func _thrown(o: Vector3) -> void:
	## Lobbed attacks come down on somebody who stands still, and claws come out when the leap arrives.
	for d in [8.0, 14.0, 20.0]:
		calm(); go(o.x, o.z, 0.1); await ticks(12); var e := still("thug", o + Vector3(0, 0.1, -d), ["nade"]); e.target = P; e.aim_dir = (P.center() - e.center()).normalized(); await ticks(2)
		var t := e.power.cast(); if t.is_empty(): t = tree(["nade"])
		var at := P.center(); Combat.I.cast(Enemies.I._ctx(e, 1), t, e.muzzle(), e._lob(t)); var best := 99.0
		for i in 200:
			if Combat.I.projs.is_empty(): break
			best = minf(best, Combat.I.projs[0].pos.distance_to(at)); await get_tree().physics_frame
		check("C9 thrown from %d m it lands %.1f m from you" % [d, best], best < 1.8)
	calm(); go(o.x, o.z, 0.1); await ticks(12); var w := Enemies.I.spawn("wolf", o + Vector3(0, 0.1, -9), 0.0, -1, ["claw"]); var h := P.hp; var t := 0.0
	while t < 6.0 and P.hp >= h: await get_tree().physics_frame; t += 1.0 / 60.0
	check("C10 a wolf's leap reaches somebody standing still (after %.1f s, %d damage)" % [t, h - P.hp], P.hp < h and is_instance_valid(w)); calm()

func _crowd(o: Vector3) -> void:
	calm(); var e := still("thug", o + Vector3(0, 0, -30)); var c := Enemies.I._ctx(e, 1); P.god = true
	for i in 40: Combat.I.cast(c, tree(["spark"]), o + Vector3(i - 20, 14, 0), Vector3(0, 0.01, 1))
	var foe := func() -> int: return Combat.I.projs.filter(func(p): return p.c.team == 1 and not p.dead).size()
	var before: int = foe.call(); for i in 900: mine(["bees"], o + Vector3(0, 30, 0), Vector3(0, 1, 0))
	check("B1 a swarm of your own never deletes enemy shots (%d of %d left, %d in the air)" % [foe.call(), before, Combat.I.projs.size()], foe.call() == before and before > 20 and Combat.I.projs.size() <= Combat.PCAP); calm()

# ------------------------------------------------------------------ the editor and the first steps
func s_editor() -> void:
	Enemies.I.paused = true; _fresh(); Game.touch(); go(0, 440); await wait(0.4); calm(); var b: BuildUi = Game.ui.build
	var key := func(k: Key) -> void: var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = true; Input.parse_input_event(e); await wait(0.06)
	var pos := func(kind: String, data = 0) -> Vector2:
		for a in b.areas: if a[1] == kind and str(a[2]) == str(data): return a[0].get_center()
		return Vector2(-1, -1)
	var pull := func(from: Vector2, to: Vector2) -> void: b.mouse = from; b._down(b._at(from)); b.mouse = to; await wait(0.06); b._up(b._at(b.mouse)); await wait(0.06)
	var tap := func(at: Vector2) -> void: await pull.call(at, at)
	# first steps, with nothing but the starting kit
	var foe := still("thug", P.global_position + Vector3(4, 0, 0)); Combat.I.raw_damage(foe, 1.0, 0, Vector3.ZERO, foe.center(), {"auth": true}); Combat.I.raw_damage(foe, 1.0, 0, Vector3.ZERO, foe.center(), {"auth": true}); check("U2 hitting a monster is not hitting a dummy", not Game.tut.has("dummy"))
	for e in Enemies.I.units: if e.is_dummy(): for k in 2: Combat.I.raw_damage(e, 1.0, 0, Vector3.ZERO, e.center(), {"auth": true}); break
	check("U2 two hits on the dummy", Game.tut.has("dummy")); Game.ui.open_build(); await wait(0.3); var p: Power = Game.powers[0]; var one: float = p.preview()[0].est.dmg
	await pull.call(pos.call("slot", [0, 3]), pos.call("slot", [0, 4])); check("U2 moving your own modules is not fitting a find", not Game.tut.has("equip") and p.slots[4] == "spark"); await tap.call(pos.call("undo")); check("U3 undo puts it back", p.slots[3] == "spark" and p.slots[4] == "")
	check("U1 the lesson is open", b.coach() == "lab"); await tap.call(pos.call("inv", "dmg")); await tap.call(pos.call("inv", "x2")); await wait(0.1); var g: Dictionary = p.preview()[0]
	check("U1 two clicks: one cast, %d shots of %d instead of 1 of %d" % [g.n, g.est.dmg / g.n, one], g.n == 2 and g.est.dmg / g.n > one * 1.9 and Game.tut.has("lab")); check("U1 not learnt before it is fired", b.coach() == "")
	Game.ui.close_all(); Combat.I.raw_damage(foe, 1.0, 0, Vector3.ZERO, foe.center(), {"auth": true}); check("U1 firing it is the next step", Game.tut.has("test")); Game.ui.open_build(); await wait(0.3); check("U1 then you predict", b.coach() == "guess" and b.guess.stage == 0)
	await pull.call(pos.call("slot", [0, 1]), pos.call("slot", [0, 3])); check("U1 the answer hides once the order changes", b.guess.stage == 1); var said := int(p.preview()[0].n); await wait(0.1); await tap.call(pos.call("answer", said)); check("U1 and is told after you say it (%d)" % b.guess.n, b.guess.stage == 2 and b.guess.pick == b.guess.n and Game.tut.has("guess")); await tap.call(pos.call("answer", "ok")); check("U1 lesson over", b.coach() == "")
	# keyboard
	b.mouse = pos.call("slot", [0, 0]); await key.call(KEY_ENTER); await key.call(KEY_RIGHT); await key.call(KEY_RIGHT); await key.call(KEY_RIGHT); await key.call(KEY_RIGHT); await key.call(KEY_ENTER); check("the arrow keys carry a module along the row %s" % [p.slots], p.slots[4] == "dmg" and b.drag.is_empty()); await key.call(KEY_Z); check("Z undoes", p.slots[0] == "dmg")
	b.mouse = pos.call("slot", [0, 0]); await key.call(KEY_ENTER); await key.call(KEY_DOWN); await key.call(KEY_ESCAPE); check("Esc lets go before it closes", b.visible and b.drag.is_empty() and p.slots[0] == "dmg"); b.mouse = pos.call("potslot", 0); await key.call(KEY_ENTER); check("Enter on a core swaps the powers", Game.powers[1] == p); await key.call(KEY_Z); check("and undo swaps them back", Game.powers[0] == p)
	# what a potential always casts: in front of the row, to be read and not to be touched
	var pot0: Dictionary = p.pot; var row0 := p.slots.duplicate(); var had0: Dictionary = Game.inv.duplicate(); check("nothing in front of a row without it", not b.areas.any(func(a): return a[1] == "gift")); p.pot = pot0.duplicate(true); for w in ["always:home", "always:dmg", "always:dmg"]: Mods.learn(p.pot, w)
	p.set_slots(["spark", "x2", "", "", ""]); Game.touch(); await wait(0.1); var gift0: Vector2 = pos.call("gift", [0, 0]); var gift1: Vector2 = pos.call("gift", [0, 1]); check("it stands before the first slot, each kind once", gift0.x > 0.0 and gift0.x < gift1.x and gift1.x < pos.call("slot", [0, 0]).x and pos.call("gift", [0, 2]).x < 0.0 and BuildUi.gift_tiles(p.pot) == [["home", 1], ["dmg", 2]])
	b.mouse = gift0; b.still = 0.0; await wait(0.1); check("pointing at it tells what it is", b.tip.get("id", "") == "home" and b.tip.get("gift", false) and b._keys().is_empty())
	await tap.call(gift0); await pull.call(gift0, pos.call("slot", [0, 3])); await pull.call(gift0, pos.call("inv", "dmg")); check("it cannot be taken out or moved", p.slots == ["spark", "x2", "", "", ""] and Game.inv == had0 and Mods.gifts(p.pot) == ["home", "dmg", "dmg"] and b.drag.is_empty())
	await pull.call(pos.call("slot", [0, 0]), gift0); check("and nothing takes its place: it goes to an empty slot", p.slots.count("spark") == 1 and p.slots.count("x2") == 1 and p.slots[0] == "" and Mods.gifts(p.pot).size() == 3)
	await pull.call(pos.call("slot", [0, 1]), pos.call("slot", [0, 4])); check("the slots are where they are drawn", p.slots[4] == "x2")
	b.mouse = pos.call("slot", [0, 0]); await key.call(KEY_LEFT); check("the arrow keys get there too", b._at(b.mouse)[1] == "gift")
	for w in ["kb", "crit", "chain", "bounce"]: Mods.learn(p.pot, "always:" + w)
	Game.touch(); await wait(0.1); b.mouse = pos.call("gift", [0, 3]); b.still = 0.0; await wait(0.1); check("too many to show: the rest is behind the last one", BuildUi.gift_tiles(p.pot).size() == 4 and b.tip.get("gifts", []).size() == 3)
	p.pot = pot0; p.set_slots(row0); Game.touch(); await wait(0.1)
	# mistakes
	Game.inv = {"dmg": 5, "bounce": 3}; Game.gold = 0; await wait(0.1); var want: Array = b._extra(); b.mouse = pos.call("scrap"); b._down(b._at(b.mouse)); check("U3 pressing scrap does nothing yet", Game.gold == 0); b.mouse = Vector2(300, 300); b._up(b._at(b.mouse)); check("U3 sliding off cancels it", Game.gold == 0 and Game.inv.dmg == 5)
	await tap.call(pos.call("scrap")); check("U3 it pays what it said %s" % [want], want[0] == 4 and Game.gold == want[1] and Game.inv == {"dmg": 2, "bounce": 2}); b.undo(); check("U3 and can be undone", Game.gold == 0 and Game.inv == {"dmg": 5, "bounce": 3}); await tap.call(pos.call("scrap")); Game.gold = 0; b.undo(); check("U3 unless the coins are spent", Game.gold == 0 and Game.inv.dmg == 2)
	var cans := Game.drinks.duplicate(); Game.drinks = {"cola": 2, "brew": 1, "rage": 0, "soup": 0}; await wait(0.1); var open := Vector2(420, 300); var lies := func() -> Array: return Game.drops.items.map(func(q): return q.it)
	await pull.call(pos.call("inv", "dmg"), pos.call("drink", "cola")); check("U3 letting go over the drinks keeps it", Game.inv.dmg == 2 and lies.call().is_empty()); await pull.call(pos.call("inv", "dmg"), open); check("U3 anywhere in the open drops it", Game.inv.dmg == 1 and lies.call() == ["m:dmg"] and not b.can_undo()); Game.drops.clear()
	await tap.call(pos.call("drink", "cola")); await pull.call(pos.call("drink", "cola"), pos.call("drink", "brew")); await pull.call(pos.call("drink", "cola"), pos.call("slot", [0, 4])); await pull.call(pos.call("drink", "cola"), pos.call("shelf")); check("U3 a drink stays over the slots and the pane", Game.drinks.cola == 2 and Game.gold == 0 and lies.call().is_empty() and b.drag.is_empty())
	await pull.call(pos.call("drink", "cola"), open); check("U3 out in the open one of them falls", Game.drinks.cola == 1 and lies.call() == ["cola"]); await pull.call(pos.call("drink", "brew"), open); check("U3 the last one, too", Game.drinks.brew == 0 and lies.call() == ["cola", "brew"] and pos.call("drink", "brew") == Vector2(-1, -1))
	b.mouse = pos.call("drink", "cola"); await key.call(KEY_ENTER); await key.call(KEY_RIGHT); await key.call(KEY_ENTER); check("U3 and with the keys", Game.drinks.cola == 0 and lies.call() == ["cola", "brew", "cola"] and b.drag.is_empty())
	var lying: Dictionary = Game.drops.items[0]; lying.p = P.global_position; lying.v = Vector3.ZERO; lying.t = 2.0; lying["left"] = true; await wait(0.3); check("U3 it stays down while you stand there", Game.drinks.cola == 0); lying.p += Vector3(6, 0, 0); await wait(0.1); lying.p = P.global_position; await wait(0.3); check("U3 once you were away you can have it back", Game.drinks.cola >= 1); Game.drops.clear(); Game._picked = false; await wait(0.1)
	# selling drinks
	Game.drinks = {"cola": 2, "brew": 1, "rage": 0, "soup": 0}; Game.gold = 0; b.undos.clear(); Game.touch(); await wait(0.1); var one_can := BuildUi.drink_worth(); var asc0 := Game.asc; var n0 := Floors.n; var fair := true
	for a in [0, 6]: for n in [1, 2, 5, 11, 60]: Game.asc = a; Floors.n = n; fair = fair and BuildUi.drink_worth() > 0 and BuildUi.drink_worth() < Pois.drink_price() and BuildUi.drink_worth() == int(int(Loot.DRINK * Floors.more(n)) * 0.3)
	Game.asc = asc0; Floors.n = n0; check("V a drink sells for 30% of its price before Inflation, always less than it costs", fair)
	await pull.call(pos.call("drink", "cola"), pos.call("scrap")); check("V the bin buys one drink for %d" % one_can, Game.gold == one_can and Game.drinks.cola == 1 and b.drag.is_empty() and lies.call().is_empty()); b.undo(); check("V undo gives it back and takes the coins", Game.gold == 0 and Game.drinks.cola == 2 and not b.can_undo())
	await pull.call(pos.call("drink", "cola"), pos.call("scrap")); await pull.call(pos.call("drink", "cola"), open); check("V dropping one is nothing to undo", Game.drinks.cola == 0 and b.undos.size() == 1); b.undo(); check("V only the sale is", Game.drinks.cola == 1 and Game.gold == 0 and lies.call() == ["cola"] and not b.can_undo()); Game.drops.clear(); await wait(0.1)
	b.alt = true; b.mouse = pos.call("drink", "brew"); check("V Alt says what it brings", b.selling() and b._value(b._at(b.mouse)) == one_can); await tap.call(b.mouse); check("V Alt and a click sell it, and the last one is gone", Game.gold == one_can and Game.drinks.brew == 0 and pos.call("drink", "brew") == Vector2(-1, -1)); b.alt = false
	var kept: Dictionary = JSON.parse_string(Game._pack()); check("V the save has the coins and not the drink", int(kept.gold) == one_can and int(kept.drinks.brew) == 0); Game.gold = 0; b.undo(); check("V no undo once the coins are spent", Game.drinks.brew == 0 and Game.gold == 0); b.undos.clear()
	b.mouse = pos.call("drink", "cola"); await key.call(KEY_ENTER); await key.call(KEY_RIGHT); await key.call(KEY_DOWN); check("V the arrow keys get to the bin", b._at(b.mouse)[1] == "scrap"); await key.call(KEY_ENTER); check("V and sell it there", Game.gold == one_can and Game.drinks.cola == 0)
	Game.practice = true; Game.drinks.cola = 9; Game.gold = 0; b.alt = true; await wait(0.1); await tap.call(pos.call("drink", "cola")); b.alt = false; check("V not in the practice room", Game.gold == 0 and Game.drinks.cola == 9); Game.practice = false; Game.gold = 0; b.undos.clear(); Game.drinks = cans; await wait(0.1)
	var small := Mods.starter_potential(Mods.TEMPER); p.set_slots(["dmg", "x2", "spark", "spark", "spark"]); Game.pots = [small]; var was := p.pot; Game.touch(); b.mouse = pos.call("slot", [0, 0]); await wait(0.1); await tap.call(pos.call("pot", 0)); check("U3 a smaller core asks first", is_same(p.pot, was)); await tap.call(pos.call("pot", 0)); check("U3 then swaps, spilling two", is_same(p.pot, small) and Game.inv.get("spark", 0) == 2); Game.pots.append(Mods.starter_potential(Mods.LATENT)); b.undo(); check("U3 undo restores core and order, keeps new loot", is_same(p.pot, was) and p.slots == ["dmg", "x2", "spark", "spark", "spark"] and Game.pots.size() == 2 and not Game.inv.has("spark"))
	# your perks
	Game.perks = ["block", "hotshoe"]; Game.touch(); await wait(0.1); b.mouse = pos.call("mine", "hotshoe"); b.still = 0.0; await wait(0.1); check("your perks are on the page and explain themselves", b.areas.filter(func(a): return a[1] == "mine").size() == 2 and b.tip.get("perk", "") == "hotshoe")
	await tap.call(b.mouse); check("a click does not take them away", Game.perks == ["block", "hotshoe"]); var bag: int = Game.inv.get("spark", 0); await pull.call(pos.call("slot", [0, 4]), pos.call("mine", "block")); check("a module let go on them falls to the ground", Game.inv.get("spark", 0) == bag and p.slots[4] == "" and lies.call() == ["m:spark"]); Game.drops.clear(); p.set_slots(["dmg", "x2", "spark", "spark", "spark"]); Game.touch(); await wait(0.1)
	var box := b.me_box(); check("they are on your own card in the upper left, over the cards of friends", box.end.x < 330.0 and box.position.y < 120.0 and b.own_end() > box.end.y and b.areas.filter(func(a): return a[1] == "mine").all(func(a): return box.encloses(a[0]))); Game.ui.close_all(); await wait(0.1); check("and only while you build", b.me_box().size.y == 0.0); Game.ui.open_build(); await wait(0.4); Game.perks = []; Game.touch()
	# whole casts, and making room
	var alt := func(down: bool) -> void: var e := InputEventKey.new(); e.keycode = KEY_ALT; e.physical_keycode = KEY_ALT; e.pressed = down; Input.parse_input_event(e); await wait(0.06)
	var o: Power = Game.powers[1]; var pp := p.pot; var op := o.pot; var row := func(a: Array, c: Array) -> void: b.drag = {}; p.pot = {"cap": 8}.merged(pp); p.set_slots(a); o.pot = {"cap": 6}.merged(op); o.set_slots(c); b.undos.clear(); Game.inv = {"fire": 1}; Game.touch(); b.mouse = Vector2(300, 300); await wait(0.1)
	var grab := func(n: int) -> Vector2:      # below the first slot of a cast, where its number is
		var f: Rect2 = b.areas.filter(func(a): return a[1] == "cast" and a[2][0] == 0)[n][0]; return Vector2(f.position.x + 20, f.end.y - 6)
	var by := func(n: int) -> Vector2: return Vector2(b.seats[0][1] * n, 0)
	await row.call(["dmg", "x2", "spark", "nail", "boom", "", "", ""], ["rocket", "bees", "", "", "", ""]); var was_a := p.slots.duplicate(); var was_b := o.slots.duplicate(); var h: Vector2 = grab.call(0)
	check("G the frame of a cast can be taken", b._at(h)[1] == "cast" and b._at(h)[2] == [0, 0, 3]); await tap.call(h); check("G a click on it moves nothing", p.slots == was_a and b.drag.is_empty())
	await pull.call(h, h + by.call(1)); check("G it slides along its row %s" % [p.slots], p.slots == ["boom", "dmg", "x2", "spark", "nail", "", "", ""]); b.undo(); check("G and Z takes it back", p.slots == was_a); await wait(0.06)
	await pull.call(h, h + by.call(7)); check("G not beyond the end %s" % [p.slots], p.slots == ["boom", "", "", "", "dmg", "x2", "spark", "nail"]); b.undo(); await wait(0.06)
	var there: Vector2 = pos.call("slot", [1, 0]) - Vector2(b.seats[1][1] * 0.5, 0) + Vector2(20, 0); await pull.call(h, there); check("G it trades places with the other power %s %s" % [p.slots, o.slots], o.slots == ["dmg", "x2", "spark", "nail", "", ""] and p.slots == ["rocket", "bees", "", "", "boom", "", "", ""]); b.undo(); await wait(0.06)
	var edge := func(i: int, k: int, side := -1) -> Vector2: return pos.call("slot", [i, k]) + Vector2(b.seats[i][1] * 0.45 * side, 0)      # at the rim of a slot
	await alt.call(true); await pull.call(h, there); check("G with Alt it is pushed in %s" % [o.slots], o.slots == ["dmg", "x2", "spark", "nail", "rocket", "bees"] and p.slots == ["", "", "", "", "boom", "", "", ""]); b.undo(); await wait(0.06); check("G and that can be undone", p.slots == was_a and o.slots == was_b)
	await pull.call(pos.call("inv", "fire"), pos.call("slot", [0, 1])); check("I Alt pushes a module in %s" % [p.slots], p.slots == ["dmg", "fire", "x2", "spark", "nail", "boom", "", ""] and Game.inv.is_empty()); b.undo(); await wait(0.06)
	await pull.call(pos.call("inv", "fire"), pos.call("slot", [0, 6])); check("I on an empty slot nothing moves %s" % [p.slots], p.slots == ["dmg", "x2", "spark", "nail", "boom", "", "fire", ""]); b.undo(); await wait(0.06)
	await pull.call(pos.call("slot", [0, 4]), pos.call("slot", [0, 0])); check("I along its own row too %s" % [p.slots], p.slots == ["boom", "dmg", "x2", "spark", "nail", "", "", ""]); b.undo(); await wait(0.06)
	await pull.call(pos.call("slot", [0, 0]), pos.call("slot", [0, 2])); check("I and the other way %s" % [p.slots], p.slots == ["x2", "spark", "dmg", "nail", "boom", "", "", ""]); b.undo(); await wait(0.06)
	await pull.call(pos.call("slot", [0, 4]), pos.call("slot", [1, 1])); check("I and into the other power %s" % [o.slots], o.slots == ["rocket", "boom", "bees", "", "", ""] and p.slots[4] == ""); b.undo(); await wait(0.06)
	b.mouse = pos.call("slot", [0, 1]); var from := b.mouse; b._down(b._at(from)); b.mouse = pos.call("slot", [0, 3]); await wait(0.06); b.mouse = from; await wait(0.06); b._up(b._at(from)); check("I carried away with Alt and brought back, it is not scrapped", p.slots == was_a and Game.inv == {"fire": 1})
	await row.call(["", "dmg", "x2", "spark", "nail", "boom", "crit", "home"], was_b); await pull.call(pos.call("inv", "fire"), pos.call("slot", [0, 4])); check("I nothing free behind it: the ones before it make room %s" % [p.slots], p.slots == ["dmg", "x2", "spark", "fire", "nail", "boom", "crit", "home"]); b.undo(); await wait(0.06)
	await row.call(["dmg", "x2", "spark", "nail", "boom", "crit", "home", "zap"], was_b); await pull.call(pos.call("inv", "fire"), pos.call("slot", [0, 1])); check("I a full row still trades %s" % [p.slots], p.slots[1] == "fire" and p.slots[2] == "spark" and Game.inv == {"x2": 1}); b.undo(); await wait(0.06)
	await pull.call(pos.call("slot", [0, 0]), pos.call("slot", [0, 2])); check("I a full row can be put in order %s" % [p.slots], p.slots == ["x2", "spark", "dmg", "nail", "boom", "crit", "home", "zap"]); await alt.call(false)
	# a potential with many slots shows them on two lines, and everything works across them
	var long := func(cap: int, l: Array) -> void: b.drag = {}; p.pot = {"cap": cap}.merged(pp); p.set_slots(l); b.undos.clear(); Game.inv = {"fire": 1}; Game.touch(); b.mouse = Vector2(300, 300); await wait(0.1)
	for cap in [18, 19, 25, 30, 38]:
		await long.call(cap, ["dmg", "x2", "spark", "nail"]); var qs: Array = b.areas.filter(func(a): return a[1] == "slot" and a[2][0] == 0).map(func(a): return a[0]); var face: Rect2 = b.areas.filter(func(a): return a[1] == "panel" and a[2] == 0)[0][0]; var apart := true; for m in qs.size(): for n in m: apart = apart and not qs[m].intersects(qs[n])
		check("L %d slots of %.0f px on %d lines, inside the card and apart" % [cap, b.seats[0][3], b.seats[0][6]], qs.size() == cap and b.seats[0][6] == (1 if cap <= 18 else 2) and b.seats[0][3] > 21.0 and apart and qs.all(func(q): return face.encloses(q.grow(4))))
	await long.call(25, ["dmg", "x2", "spark", "nail"]); var per: int = b.seats[0][4]; h = grab.call(0); await pull.call(h, h + Vector2(b.seats[0][1], b.seats[0][5])); check("L a cast goes to the second line", p.slots.slice(per + 1, per + 5) == ["dmg", "x2", "spark", "nail"] and p.slots.count("") == 21); b.undo(); await wait(0.06)
	await pull.call(pos.call("inv", "fire"), pos.call("slot", [0, per + 2])); check("L and so does a module", p.slots[per + 2] == "fire"); b.undo(); await wait(0.06)
	b.mouse = pos.call("slot", [0, 3]); await key.call(KEY_DOWN); check("L the arrow keys get there", b._at(b.mouse)[1] == "slot" and b._at(b.mouse)[2] == [0, per + 3])
	var split: Array = []; split.resize(25); split.fill(""); for k in 4: split[per - 2 + k] = ["dmg", "x2", "spark", "nail"][k]
	await long.call(25, split); var grips: Array = b.areas.filter(func(a): return a[1] == "cast" and a[2][0] == 0); check("L a cast across both has a frame on each", grips.size() == 2 and grips.all(func(a): return a[2] == [0, per - 2, per + 1]) and not grips[0][0].intersects(grips[1][0]))
	var lower: Vector2 = Vector2(grips[1][0].position.x + 20, grips[1][0].end.y - 6); await pull.call(lower, lower - Vector2(0, b.seats[0][5]) + Vector2(b.seats[0][1], 0)); check("L and can be taken by either %s" % [p.slots], p.slots.slice(0, 4) == ["dmg", "x2", "spark", "nail"] and p.slots.count("") == 21)
	await alt.call(true); await long.call(25, split); await pull.call(pos.call("inv", "fire"), pos.call("slot", [0, per])); check("L Alt pushes across the end of a line", p.slots.slice(per - 2, per + 3) == ["dmg", "x2", "fire", "spark", "nail"]); await alt.call(false)
	await row.call(was_a, was_b)
	for side in [-1, 1]: await pull.call(pos.call("inv", "fire"), edge.call(0, 1, side)); check("I without Alt it takes the place, also at the rim %s" % [p.slots], p.slots == ["dmg", "fire", "spark", "nail", "boom", "", "", ""] and Game.inv == {"x2": 1}); b.undo(); await wait(0.06)
	await pull.call(pos.call("slot", [0, 0]), edge.call(0, 2, 1)); check("I and trades in its own row %s" % [p.slots], p.slots == ["spark", "x2", "dmg", "nail", "boom", "", "", ""]); b.undo(); await wait(0.06)
	# one click, with either button or with Alt
	var right := func(at: Vector2) -> void: var e := InputEventMouseButton.new(); e.position = at; e.button_index = MOUSE_BUTTON_RIGHT; e.pressed = true; b._gui_input(e); await wait(0.06); e = e.duplicate(); e.pressed = false; b._gui_input(e); await wait(0.06)
	await row.call(was_a, was_b); await tap.call(pos.call("inv", "fire")); check("C a left click fits it on the left %s" % [p.slots], p.slots[5] == "fire" and Game.inv.is_empty()); b.undo(); await wait(0.06)
	await right.call(pos.call("inv", "fire")); check("C a right click on the right %s" % [o.slots], o.slots[2] == "fire" and Game.inv.is_empty()); b.undo(); await wait(0.06)
	await right.call(pos.call("slot", [0, 4])); check("C a right click hands it over %s" % [o.slots], p.slots[4] == "" and o.slots[2] == "boom" and Game.inv == {"fire": 1}); await tap.call(pos.call("slot", [1, 2])); check("C a left click takes it out", o.slots[2] == "" and Game.inv == {"fire": 1, "boom": 1})
	await row.call(["dmg", "x2", "spark", "nail", "boom", "crit", "home", "zap"], was_b); await tap.call(pos.call("inv", "fire")); check("C no room on the left: it does not end up on the right", o.slots == was_b and Game.inv == {"fire": 1})
	await row.call(was_a, was_b); Game.gold = 0; var spare := Mods.pot_base(1, 1); var had := Game.pots; Game.pots = [spare]; Game.touch(); await wait(0.06); await alt.call(true); b.mouse = pos.call("inv", "fire"); await wait(0.06); check("C Alt shows the bin", b.selling() and b.mouse_default_cursor_shape == BuildUi.BIN)
	await tap.call(pos.call("inv", "fire")); var g1 := Game.gold; check("C Alt and a click scrap it for %d" % g1, g1 == int(Game.price("fire") * 0.3) and Game.inv.is_empty() and p.slots == was_a); await tap.call(pos.call("slot", [0, 4])); var g2 := Game.gold; check("C out of a power too", g2 > g1 and p.slots[4] == "" and Game.inv.is_empty())
	await tap.call(pos.call("pot", 0)); check("C and a potential", Game.gold > g2 and Game.pots.is_empty()); await tap.call(pos.call("potslot", 0)); check("C but not the one in use", is_same(p.pot, Game.powers[0].pot) and Game.powers[0] == p); await alt.call(false); check("C no bin without Alt", not b.selling())
	var over := func(held: bool) -> void: var e := InputEventMouseMotion.new(); e.position = b.mouse; e.global_position = e.position; e.alt_pressed = held; Input.parse_input_event(e); await wait(0.06)
	for _k in 3: b.undo()
	await wait(0.06); await alt.call(true); Game.ui.close_all(); Game.ui.open_build(); await wait(0.3); b.mouse = pos.call("inv", "fire"); await wait(0.06); check("C nobody saw Alt being let go, and the bag was opened again: no bin", not b.selling())
	await over.call(true); b.mouse = pos.call("inv", "fire"); check("C a mouse with Alt held: the bin", b.selling()); await over.call(false); b.mouse = pos.call("inv", "fire"); check("C a mouse without it: no bin, though the key counts as held", not b.selling() and Input.is_key_pressed(KEY_ALT)); await tap.call(pos.call("inv", "fire")); check("C and a click fits it", Game.gold == 0 and p.slots[5] == "fire"); b.undo(); await alt.call(false)
	check("C all of it can be undone", Game.gold == 0 and p.slots == was_a and Game.pots.size() == 1 and Game.inv == {"fire": 1}); Game.pots = had
	await wait(0.06); b.mouse = pos.call("slot", [0, 1]); await key.call(KEY_X); check("C X empties the power under the mouse", p.slots.all(func(id): return id == "") and o.slots == was_b and Game.inv == {"fire": 1, "dmg": 1, "x2": 1, "spark": 1, "nail": 1, "boom": 1}); await key.call(KEY_Z); check("C and Z fills it again", p.slots == was_a and Game.inv == {"fire": 1})
	var wheel := func(btn: int) -> void: var e := InputEventMouseButton.new(); e.position = pos.call("filter", b.filter); e.button_index = btn; e.pressed = true; b._gui_input(e); await wait(0.06)
	await wheel.call(MOUSE_BUTTON_WHEEL_DOWN); await wheel.call(MOUSE_BUTTON_WHEEL_DOWN); check("C the wheel goes through the tabs", b.filter == 1); for _k in 3: await wheel.call(MOUSE_BUTTON_WHEEL_UP)
	check("C and stops at the first", b.filter == -1); await row.call(was_a, was_b)
	h = grab.call(0); await pull.call(h, pos.call("filter", -1)); check("G over the bag it goes there", p.slots == ["", "", "", "", "boom", "", "", ""] and Game.inv == {"fire": 1, "dmg": 1, "x2": 1, "spark": 1, "nail": 1}); b.undo(); await wait(0.06)
	Game.gold = 0; await pull.call(h, pos.call("scrap")); check("G it can be scrapped for %d" % Game.gold, Game.gold == BuildUi._worth(["dmg", "x2", "spark", "nail"]) and p.slots[0] == ""); b.undo(); check("G and got back", Game.gold == 0 and p.slots == was_a)
	p.pot = pp; o.pot = op; p.set_slots(["dmg", "x2", "spark", "spark", "spark"]); o.set_slots(o.slots); b.undos.clear(); Game.touch()
	Game.ui.close_all(); check("B5 the tip knows what will not fit", b._fit(0, small)[1] == ["spark", "spark"])
	# kills, finds, spending
	Game.stats.kills = 2; var v := still("thug", P.global_position + Vector3(5, 0, 0)); v.take(5.0, Mods.TOX, Vector3.ZERO, Net.my_id); v.hp = 0.001; await ticks(4); check("U2 a third kill, by poison, with nothing picked up", Game.stats.kills == 3 and not Game.tut.has("kill")); Game.drops.add(P.global_position + Vector3(0, 1, 0), 5, [], -1); await wait(1.6); check("U2 coins off the ground finish it", Game.tut.has("kill"))
	Game.tut.erase("equip"); Game.give("m:home"); var id: String = Game.finds.keys()[0]; b.place(id, [], [1, 1]); check("U2 fitting the find", Game.tut.has("equip"))
	for i in Game.poi.nodes: if Game.poi.nodes[i].d.t == "gacha": Game.gold = 500; Game.poi.near = {"id": i, "d": Game.poi.nodes[i].d, "text": ""}; Game.poi.use(); break
	check("U2 the gachapon counts as shopping", Game.tut.has("loot"))
	# Pay to Win
	var bare := -1
	for w in [0, 99, 250, 1000]:
		calm(); Game.gold = w; var e := still("thug", P.global_position + Vector3(0, 0.1, -9)); await ticks(2); var hit := []
		for k in 3: e.hp = e.maxhp; mine(["gold", "spark"], P.global_position + Vector3(0, 1.2, -4), (e.center() - P.global_position - Vector3(0, 1.2, -4)).normalized()); await ticks(24); hit.append(roundi(e.maxhp - e.hp))
		if bare < 0: bare = hit.min()
		check("B8 %d coins: %s, %d left" % [w, hit, Game.gold], Game.gold == w and bare > 0 and hit.min() == bare + 7 * (w / 100)); check("B8 and the forecast knows", Game.powers[0].boost.gold == w / 100 * 100)
	calm(); _fresh(); Game.inv = {}; Game.tut = {}; Game.touch(); check("U1 no lesson without its modules", b.coach() == ""); _fresh(); Game.touch()

# ------------------------------------------------------------------ runs, rescues, payments
	Game.ui.open_build(); await wait(0.4); await _bag(b, pos, tap, pull)

func _bag(b: BuildUi, pos: Callable, tap: Callable, pull: Callable) -> void:
	## Thirty-six places, one for each copy, shared by modules and spare potentials. And looking for something in it.
	var had := [Game.inv, Game.pots, Game.powers[0].slots.duplicate()]; var p: Power = Game.powers[0]; var n := func(kind: String) -> int: return b.areas.filter(func(a): return a[1] == kind).size()
	var type := func(t: String) -> void:
		for c in t: var e := InputEventKey.new(); e.unicode = c.unicode_at(0); e.keycode = OS.find_keycode_from_string(c.to_upper()); e.physical_keycode = e.keycode; e.pressed = true; Input.parse_input_event(e); await wait(0.03)
		await wait(0.08)
	var hit := func(k: Key) -> void: for down in [true, false]: var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = down; Input.parse_input_event(e); await wait(0.06)
	Game.inv = {"dmg": 3, "boom": 1, "home": 1}; Game.pots = [Mods.pot_base(4, 2), Mods.pot_base(0, 4)]; b.filter = -1; Game.touch(); await wait(0.1)
	check("K1 every copy has its own place, potentials lie with them", n.call("inv") == 5 and n.call("pot") == 2 and Game.bag_used() == 7); await tap.call(pos.call("filter", BuildUi.CORES)); check("K1 and have a filter of their own", b.filter == BuildUi.CORES and n.call("inv") == 0 and n.call("pot") == 2); await tap.call(pos.call("filter", -1))
	# looking for something
	await tap.call(pos.call("lens")); check("K2 the lens opens the field, and keys are letters now", b.seek.visible and b.seek.has_focus() and not P.has_control()); await type.call("homing"); check("K2 typed by hand (%s): one left" % b.seek.text, b.seek.text == "homing" and n.call("inv") == 1 and n.call("pot") == 0 and pos.call("inv", "home").x > 0.0 and b.visible)
	b.seek.text = "explod"; await wait(0.1); check("K2 what it does counts as well", n.call("inv") == 1 and pos.call("inv", "boom").x > 0.0); b.seek.text = "rapid"; await wait(0.1); check("K2 so do potentials", n.call("pot") == 1 and n.call("inv") == 0); b.seek.text = "zzz"; await wait(0.1); check("K2 nothing at all", n.call("inv") + n.call("pot") == 0)
	b.seek.text = "dmg".replace("dmg", "protein"); await hit.call(KEY_ENTER); check("K2 Enter keeps the words and gives the keys back", b.seek.on and not b.seek.has_focus() and P.has_control() and n.call("inv") == 3); await hit.call(KEY_ESCAPE); check("K2 Escape ends the search, not the page", not b.seek.on and b.visible and n.call("inv") == 5)
	# full
	p.set_slots(["spark", "spark"]); Game.inv = {"dmg": 34}; Game.touch(); await wait(0.1); check("K3 all thirty-six fit on the page", n.call("inv") == 34 and n.call("pot") == 2 and b.maxs < 1.0 and not Game.bag_fits())
	await tap.call(pos.call("slot", [0, 0])); check("K3 nothing goes into a full bag", p.slots[0] == "spark" and not Game.inv.has("spark")); await pull.call(pos.call("inv", "dmg"), pos.call("slot", [0, 0])); check("K3 trading places works", p.slots[0] == "dmg" and Game.inv == {"dmg": 33, "spark": 1})
	b.undo(); var was := p.pot; p.pot = {"cap": 9}.merged(was); p.set_slots(["dmg", "dmg", "dmg", "dmg", "dmg", "dmg", "dmg", "dmg", "dmg"]); Game.pots[1] = Mods.starter_potential(Mods.TEMPER); var low: Dictionary = Game.pots[1]; b.equip_pot(0, 1); check("K3 no smaller potential when what it spills has no place", not is_same(p.pot, low) and Game.inv.dmg == 34 and p.slots.size() == 9); p.pot = was; p.set_slots(["spark", "spark"])
	Game.ui.close_all(); await wait(0.1); Game.drops.clear(); var at := P.global_position; Game.drops.add(at + Vector3.UP, 0, ["m:zap", Game.pack_pot(Mods.pot_base(1, 1)), "cola"], 991000); var cola: int = Game.drinks.cola; await wait(2.6); for o in Game.drops.items: o.p = P.global_position; await wait(0.5)
	check("K4 modules and potentials stay on the ground, a drink does not", Game.drops.items.size() == 2 and Game.drinks.cola == cola + 1 and Game.bag_used() == 36); Game.inv.dmg = 33; for o in Game.drops.items: o.p = P.global_position
	await wait(1.8); check("K4 with one place free one of them comes along", Game.drops.items.size() == 1 and Game.bag_used() == 36); Game.give("m:nuke"); await wait(0.1); check("K4 a gift for a full bag falls at your feet", not Game.inv.has("nuke") and Game.drops.items.any(func(o): return o.it is String and o.it == "m:nuke")); Game.drops.clear()
	var id: int = Game.poi.stock.keys()[0]; var e: Dictionary = {}; for q in Game.poi.stock[id].list: if e.is_empty() and q.it is String and q.it.begins_with("m:"): e = q
	Game.gold = 9999; Game.poi.near = {"buy": e, "shop": id, "k": Game.poi.stock[id].list.find(e), "text": ""}; Game.poi.use(); check("K4 a shop takes no coins for what you cannot carry", Game.gold == 9999 and Game.bag_used() == 36)
	var S: Dictionary = Game.poi.stock; var ids: Array = S.keys(); var seeds := func() -> Array: return ids.map(func(q): return S[q].seed)
	Game.poi.reset(); var before: Array = seeds.call(); await wait(1.3); check("L1 the first goods in a shop stay without a Loyalty Card", seeds.call() == before)
	Game.poi._shelve(ids[0], 77, Game.poi.FIRST, 1); Game.perks.append("luck"); Game.touch(); await wait(1.3); check("L1 they are exchanged for whoever has one, but not where somebody has bought", S[ids[0]].seed == 77 and ids.slice(1).all(func(q): return S[q].luck == 1.0 and S[q].seed != before[ids.find(q)]))
	before = seeds.call(); await wait(1.3); check("L1 and only once", seeds.call() == before); Game.poi._shelve(ids[0], 78, 0.0, 0); await wait(1.3); check("L1 goods that somebody paid for stay", S[ids[0]].seed == 78); Game.perks.erase("luck"); Game.touch()
	Game.inv = {"dmg": 90}; Game.pots = []; var d: Dictionary = JSON.parse_string(Game._pack()); check("K5 an older save keeps all it had", int(d.inv.dmg) == 90 and not Game.bag_fits()); Game.ui.open_build(); await wait(0.4); check("K5 and scrolls (%d, %d)" % [b.maxs, n.call("inv")], b.maxs > 10.0)
	# buying more places
	Game.inv = {"dmg": 36}; Game.gold = 259; b.undos.clear(); b.scroll = 0.0; Game.touch(); await wait(0.1); check("K6 the place to buy more is in view behind a full bag", b.maxs < 1.0 and n.call("more") == 1); await tap.call(pos.call("more", 0))
	check("K6 four more for 100 coins", Game.bag_size() == 40 and Game.bag_fits(4) and not Game.bag_fits(5) and Game.gold == 159 and Game.pocket_price() == 160); await tap.call(pos.call("more", 0)); check("K6 the next ones cost more, and nothing happens without the coins", Game.bag_size() == 40 and Game.gold == 159)
	d = JSON.parse_string(Game._pack()); check("K6 it is kept", int(d.pockets) == 1); b.filter = 0; await wait(0.1); check("K6 not under a filter", n.call("more") == 0); b.filter = -1
	Game.pockets = 60; Game.touch(); await wait(0.1); check("K6 there is no end to it (%d places)" % Game.bag_size(), Game.bag_size() == 276 and b.maxs > 10.0 and Game.pocket_price() == 3700); Game.pockets = 0
	Game.inv = had[0]; Game.pots = had[1]; p.set_slots(had[2]); b.undos.clear(); Game.gold = 0; Game.touch(); await wait(0.1)

func s_session() -> void:
	Enemies.I.paused = true; await wait(0.3); var main := get_parent()
	# leaving and coming back
	Game.gold = 100; Game.buff.rage = 9.0; Enemies.I.spawn("thug", P.global_position + Vector3(5, 0, 5), 0.0); Enemies.I.spawn("boss:oldgrowth", P.global_position + Vector3(40, 0, 0), 0); Game.drops.add(P.global_position + Vector3(30, 1, 0), 25, [], -1); var late := []; Game.later(0.4, func(): late.append(1)); await ticks(2)
	main.to_title(); await ticks(3); check("S1 the title screen starts clean", Game.boss == null and Enemies.I.boss == null and Enemies.I.units.all(func(e): return e.is_dummy()) and Combat.I.projs.is_empty() and Game.puppets.is_empty())
	main.start("solo", ""); await wait(0.8); P = Game.player; P.bot = {"x": 1}; Enemies.I.paused = true
	check("S1 a new run has no old boss, buffs or late events", Game.boss == null and Game.buff.rage == 0.0 and late.is_empty() and P.hp == P.max_hp); check("S1 coins on the ground are not lost (%d)" % Game.gold, Game.gold == 125)
	# stuck
	var o := open_ground(); go(o.x, o.z); await ticks(4); P.hp = 40.0; P.max_hp = 100.0; var a := P.global_position; P.unstuck(); var moved := a.distance_to(P.global_position); check("S2 unstuck is a few steps (%.1f m) and no heal" % moved, moved < 14.0 and moved > 0.5 and P.hp <= 41.0)
	a = P.global_position; P.unstuck(); check("S2 and not something to run on", a == P.global_position)
	# down alone
	Game.run["lives"] = true; Enemies.I.spawn("boss:oldgrowth", o + Vector3(0, 0, -30), 0); await ticks(3); Game.boss.intro = 0.0; Game.boss.arena = o; P.god = false; P.hurt(1e6, 0, Vector3.ZERO, null, true); check("S2 you go down", P.down)
	check("S2 the boss says what there is to say and goes home, and you are back", await _until(func(): return not P.down and Game.boss == null, 14.0))
	# a lootbox you pay for is yours alone, once, whatever becomes of the world around it
	var poi := Game.poi; P.god = true; var chest := {}
	for id in poi.nodes: if poi.nodes[id].d.t == "chest" and poi.camp_of(id) < 0 and not poi.is_open(id): chest = poi.nodes[id].d; break
	Game.gold = 500; var pay: int = poi._cost(chest); poi._on_open(99, [chest.id]); check("nobody opens it for free", not poi.is_open(chest.id))
	var heap := Game.drops.items.size(); for k in 2: poi.near = {"id": chest.id, "d": chest}; poi.use()
	check("a lootbox costs %d once, and is shut for nobody else" % pay, Game.gold >= 500 - pay and Game.gold < 500 - pay + Loot.CHEST_COINS and pay > Loot.CHEST_COINS and Game.drops.items.size() > heap and poi.mine.has(chest.id) and not poi.opened.has(chest.id))
	var kept := Game._state(true); check("friends do not hear of it, the save does", not kept.opened.has(chest.id) and kept.boxes.has(chest.id) and not Game._state().has("boxes")); poi.reset(); check("another world", not poi.is_open(chest.id)); poi.apply_mine(kept.boxes); poi.apply_open({}); check("back again: it is still empty", poi.is_open(chest.id) and poi._prompt(chest.id, chest) == "")
	poi.mine[chest.id] = World.I.gt - poi.RESPAWN - 1.0; check("until it is full again", await _until(func(): return not poi.is_open(chest.id), 7.0))
	# the arcade, lost and won
	var ar := {}; for id in poi.nodes: if poi.nodes[id].d.t == "arcade": ar = poi.nodes[id].d; break
	go(ar.p.x + 2, ar.p.z, 0.5); await wait(0.2); poi._on_arcade(1, [ar.id]); await wait(0.6); check("the arcade says so before anybody comes", poi.lit.has(ar.id) and poi.lit[ar.id].b.visible and poi.arcs[ar.id].ids.is_empty()); await _until(func(): return poi.arcs[ar.id].left == 0, 20.0); var came: int = poi.arcs[ar.id].ids.size(); var mob: Array = poi.arcs[ar.id].ids.filter(func(i): return Enemies.I.by_id.has(i)).map(func(i): return Enemies.I.by_id[i]); check("arcade wave runs (%d)" % came, came >= 7 and poi.is_open(ar.id)); check("with its elites", mob.filter(func(m): return m.elite >= 0 and m.rank == poi.arcs[ar.id].tier).size() == Pois.HEADS[poi.arcs[ar.id].tier])
	for i in poi.arcs[ar.id].ids.duplicate(): if Enemies.I.by_id.has(i): Enemies.I.despawn(Enemies.I.by_id[i])
	await wait(0.8); check("a wave that wandered off pays nothing and can be tried again", not poi.arcs.has(ar.id) and not poi.opened.has(ar.id)); check("and its light is out", poi.lit.is_empty())
	# a camp
	var camp: Dictionary = {}; var box := {}
	for id in poi.nodes: if poi.nodes[id].d.t == "chest" and poi.camp_of(id) >= 0: box = poi.nodes[id].d; break
	for c in Enemies.I.camps: if c.id == poi.camp_of(box.id): camp = c
	go(camp.p.x + 30, camp.p.z, 1.0); var full: int = poi._cost(box); Enemies.I._director(); check("a camp wakes up (%d) and its chest still has a price (%d)" % [camp.left, full], camp.left >= 4 and full > 0)
	for k in 2: for u in Enemies.I.units.filter(func(u): return u.camp == Enemies.I.camps.find(camp)): u.take(1e6, 0, Vector3.ZERO, 1)
	await wait(0.3); check("W4 beating the camp makes its chest free", poi._cost(box) == 0)
	go(box.p.x + 1.5, box.p.z, 0.5); var pile := Game.drops.items.size(); var purse := Game.gold; poi.mine[box.id] = World.I.gt; poi._on_open(99, [box.id]); check("W4 whoever had paid for it gets nothing twice", poi.opened.has(box.id) and Game.drops.items.size() == pile)
	poi.opened.erase(box.id); poi.mine.erase(box.id); poi.near = {"id": box.id, "d": box}; poi.use(); await wait(0.1); check("W4 everybody else does, for nothing", poi.opened.has(box.id) and poi.mine.has(box.id) and Game.drops.items.size() > pile and Game.gold >= purse)
	# keys
	Game.rebind("jump", KEY_F); check("U4 taking a used key swaps the two", Game.key("jump") == KEY_F and Game.key("use") == KEY_SPACE); var e := InputEventKey.new(); e.physical_keycode = KEY_F; check("U4 the new key does the new thing", Game.act_of(e) == "jump")
	Game.pockets = 3; Game.save(); Game.settings.keys = {}; Game.pockets = 0; Game.load_save(); check("K6 the bag is as large as before after a restart", Game.bag_size() == 48); Game.pockets = 0; check("U4 keys survive a restart", Game.key("jump") == KEY_F); Game.settings.keys = {}; _fresh(); Game.save()

# ------------------------------------------------------------------ getting around
func ride(from: Vector3, to: Vector3, high: float) -> bool:      # stand on a pad and fly to a place: hold forward, or wait until you are above it
	return await _ride(from, to, high, true) or await _ride(from, to, high, false)

func _ride(from: Vector3, to: Vector3, high: float, early: bool) -> bool:
	go(from.x, from.z, 0.0); P.global_position = from + Vector3.UP * 0.4; P.velocity = Vector3.ZERO; P.pitch = 0.0
	for i in 420:
		var d := to - P.global_position; var flat := Vector2(d.x, d.z).length(); P.yaw = atan2(-d.x, -d.z)
		P.bot = {"x": 1, KEY_W: flat > 0.8 and (early or P.global_position.y > high)}
		if P.is_on_floor() and P.global_position.y > high - 1.0 and flat < 9.0: return true
		await get_tree().physics_frame
	print("    stopped at ", P.global_position.snapped(Vector3.ONE * 0.1), " wanted ", to.snapped(Vector3.ONE * 0.1)); return false

func s_places() -> void:
	Enemies.I.paused = true; P.god = true; var poi := Game.poi; var few := not "--all" in OS.get_cmdline_user_args()
	var at := func(p: Vector2) -> Vector3: return Vector3(p.x, World.I.height(p.x, p.y), p.y)
	var steps: Array = [at.call(Extras.CLIMB_FOOT)]; for c in Extras.CLIMB: steps.append(c + Vector3(0, 0, 2.6))
	var top := {}; for id in poi.nodes: var d: Dictionary = poi.nodes[id].d; if d.t == "chest" and Geo.where(d.p) == 0 and d.p.y > top.get("p", Vector3.ZERO).y: top = d
	for i in steps.size():
		var to: Vector3 = Extras.CLIMB[i] if i < Extras.CLIMB.size() else top.p; check("W2 climb, step %d" % (i + 1), await ride(steps[i], to, to.y + 0.5))
	check("W2 out of the hollow", await ride(at.call(Extras.BOWL), at.call(Extras.BOWL + Vector2(-19, -3)), Extras.RIM - 3.0))
	check("W7 nothing lies past the edge of the world", poi.nodes.values().all(func(n): return Geo.where(n.d.p) > 0 or Geo.deep(n.d.p.x, n.d.p.z) or Vector2(n.d.p.x, n.d.p.z).length() < P.EDGE - 60.0))
	var ok := 0; var list: Array = Extras.ROOFS
	for r in list:
		var c := {}; for id in poi.nodes: var d: Dictionary = poi.nodes[id].d; if d.get("roof", false) and absf(d.p.y - r[1]) < 0.1 and (c.is_empty() or Vector2(d.p.x, d.p.z).distance_to(r[0]) < Vector2(c.p.x, c.p.z).distance_to(r[0])): c = d
		if await ride(at.call(r[0]), c.p, c.p.y + 0.5): ok += 1
	check("W7 rooftops can be reached from their pads (%d of %d)" % [ok, list.size()], ok == list.size())
	var gap := 1e9; for a in Enemies.I.camps: for b in Enemies.I.camps: if a.id < b.id and Geo.where(a.p) + Geo.where(b.p) == 0: gap = minf(gap, a.p.distance_to(b.p))
	check("W2 camps keep their distance (%.0f m)" % gap, gap > 80.0); check("W2 the snow has %d camps" % Enemies.I.camps.filter(func(c): return c.b == Geo.B.SNOW).size(), Enemies.I.camps.filter(func(c): return c.b == Geo.B.SNOW).size() >= 5)
	# finding your way
	var hide := {}; for id in poi.nodes: if poi.nodes[id].d.t == "arcade" and not Game.found.has(str(id)): hide = poi.nodes[id].d; break
	go(hide.p.x + 2.5, hide.p.z, 0.5); await wait(0.6); check("W7 a machine seen up close is on the map from then on", Game.found.has(str(hide.id)))
	Game.bosses_down = {}; check("W1 the finale is never suggested while it is locked", not Game.next_boss().is_empty() and Game.next_boss().boss != "algorithm" and Game.boss_locked("algorithm"))
	var order := []; for a in Geo.ARENAS: go(Geo.ARENAS[-1 - order.size()].p.x, Geo.ARENAS[-1 - order.size()].p.y); order.append(Geo.LEVEL[Game.next_boss().b]); Game.bosses_down[Game.next_boss().boss] = true
	check("W1 bosses are suggested by level, wherever you are %s" % [order], order == range(Geo.ARENAS.size())); Game.bosses_down = {}
	for a in Geo.ARENAS: if a.boss != "algorithm": Game.bosses_down[a.boss] = true
	check("W1 and it is once the others are down", Game.next_boss().get("boss", "") == "algorithm" and not Game.boss_locked("algorithm")); Game.bosses_down = {}
	Game.ui.show_perks(["insure", "crit", "dash"]); await wait(1.2); var ev := InputEventKey.new(); ev.physical_keycode = KEY_2; ev.pressed = true; Input.parse_input_event(ev); await wait(0.3)
	check("U7 a number key points at a perk but does not take it", Game.ui.over.visible and Game.perks.is_empty()); ev = InputEventKey.new(); ev.physical_keycode = KEY_ENTER; ev.pressed = true; Input.parse_input_event(ev); await wait(0.6)
	check("U7 Enter takes it", Game.perks == ["crit"] and not Game.ui.over.visible); Game.perks = []
	var miss := [Kit.lacks("Bob 小明"), Kit.lacks("민준"), Kit.lacks("Žofie")]; check("U9 only names in unusual letters ask for another font %s" % str(miss), miss[0].is_empty() and miss[1] == ["names_kr.woff2"])
	var chat: ChatUi = Game.ui.chat; Loc.names = {}; Kit.reset_fonts(); chat.open(); chat.line.text = "啊兄弟囧喆👍"; var asked := []      # the browser fetches these one by one, while somebody writes
	while asked.size() < 9:
		var l := Kit.lacks(chat.line.text); if l.is_empty(): break
		for n in l: asked.append(n); var ff := FontFile.new(); ff.data = FileAccess.get_file_as_bytes(ProjectSettings.globalize_path("res://").path_join("../web-extra/" + n)); Kit.add_font(n, ff)
	check("U9 everyday and rare Chinese and emoji can all be drawn, with one font after another %s" % [asked], asked == ["names.woff2", "names_emoji.woff2", "names_rare.woff2"] and Kit.lacks(chat.line.text).is_empty())
	check("U9 and the field that is being written in has them at once", Loc.names.values().all(func(x): return x in chat.line.get_theme_font("font").fallbacks)); chat.close(); Loc.names = {}; Kit.reset_fonts(); Game.ui.menu.relang()

# ------------------------------------------------------------------ sight and sound
func s_senses() -> void:
	Enemies.I.paused = true; var o := open_ground(); go(o.x, o.z); await wait(0.4)
	_ground_marks(); await _marks_of_war(o); _weather(); _smooth(); _molds(); await _alarms()

func _ground_marks() -> void:
	## A warning disc is drawn from the same height texture as the ground. Repeat the shader's sum on the CPU.
	var W := World.I; var worst := 0.0; var old := 0.0
	# The runtime texture is finer than the baked world. Read its texels
	# directly, even with a headless renderer that has no GPU readback.
	var tex := GroundGrid.height_image(W.H)
	var metres := 2.0*Geo.HALF/(W.high.get_width()-1)
	for i in 4000:
		var x := randf_range(-900, 900); var z := randf_range(-900, 900)
		var fx := (x+Geo.HALF)/metres; var fz := (z+Geo.HALF)/metres
		var ix := floori(fx); var iz := floori(fz)
		var a := tex.get_pixel(ix,iz).r
		if a < 1.0 or Geo.pit(x, z) < Geo.PIT + 8.0: continue      # there it is the floor of the cave
		var b := tex.get_pixel(ix+1,iz).r; var c := tex.get_pixel(ix,iz+1).r
		var d := tex.get_pixel(ix+1,iz+1).r; var u := fx-ix; var v := fz-iz
		var now := a + (b - a) * u + (c - a) * v if u + v <= 1.0 else d + (c - d) * (1.0 - u) + (b - d) * (1.0 - v)
		worst = maxf(worst, absf(now - W.height(x, z))); old = maxf(old, absf(lerpf(lerpf(a, b, u), lerpf(c, d, u), v) - W.height(x, z)))
	check("V2 warnings lie on the ground (off by %.3f m, was up to %.2f)" % [worst, old], worst < 0.02 and old > 0.12)
	var ok := true
	for r in [2.0, 6.0, 9.0, 13.0, 20.0, 34.0]: ok = ok and r * 2.0 / (Combat.I._drape(r).subdivide_width + 1) < 1.6
	check("V2 and big ones bend with it", ok)

func _marks_of_war(o: Vector3) -> void:
	calm()
	mine(["spark"], o + Vector3(0, 3, 0), Vector3.FORWARD); await ticks(2); var own := []
	for p in Combat.I.projs: own.append(Combat._paint(p).a)
	calm(); var e := still("thug", o + Vector3(6, 0, 0)); e.position.y = World.I.height(e.position.x, e.position.z, e.position.y)
	Combat.I.cast({"team": 1, "auth": true, "src": e, "dm": 1.0, "crit": 0.0, "sp": 1.0, "spread": 0.0, "rng": RandomNumberGenerator.new(), "by": ["", ""]}, tree(["spark"]), o + Vector3(0, 3, 0), Vector3.FORWARD); await ticks(2); var foe := []
	for p in Combat.I.projs: foe.append(Combat._paint(p).a)
	check("V1 hostile shots are marked for their outline %s %s" % [own, foe], own.size() > 0 and foe.size() > 0 and own.max() < 1.5 and foe.min() > 1.5); calm()

func _weather() -> void:
	var W := World.I; var was: float = W.rain; W.rain = 1.0; var got := []
	for fps in [30, 60, 144, 240]:
		W.air = 0.0; W.air_n = 0
		for i in fps * 4: W._air(Geo.B.SNOW, 1.0 / fps)
		got.append(W.air_n)
	var pi: int = Fx.I.pi; for i in 300: W._air(Geo.B.SNOW, 1.0 / 144.0)
	check("V4 four seconds of blizzard are the same at any frame rate %s" % [got], got.max() - got.min() <= 1 and got.max() < Fx.NW); check("V4 snow leaves the sparks alone", Fx.I.pi == pi); W.rain = was

func _smooth() -> void:
	## 60 steps a second shown on a 144 Hz screen: every frame must advance by about the same distance.
	var s := Smooth.new(); var last := 0.0; var lo := 9.0; var hi := 0.0
	for f in range(1, 300):
		var t := f / 144.0 * 60.0; var n := int(t); var x := s.at(Vector3(n * 0.12, 0, 0), n, t - n).x
		if f > 20: lo = minf(lo, x - last); hi = maxf(hi, x - last)
		last = x
	check("V5 motion is even between physics steps (%.4f–%.4f m a frame)" % [lo, hi], hi - lo < 0.0005)
	check("V5 a teleport is not a glide", s.at(Vector3(500, 0, 0), 125, 0.1).x == 500.0)

func _molds() -> void:
	var slow := 0; var fast := 0; var same := true
	for k in EnemyDB.E:
		if k == "fake": continue      # it wears what its victim wears
		var kind: String = EnemyDB.E[k].rig[0]; var c := Color(randf(), randf(), randf()); var c2 := Color(randf(), 0.2, 0.3)
		var t := Time.get_ticks_usec(); var a := Rig.new().build(kind, c, c2, c, c2); slow += Time.get_ticks_usec() - t; t = Time.get_ticks_usec(); var b := Rig.new().build(kind, c, c2, c, c2); fast += Time.get_ticks_usec() - t
		same = same and a.parts.keys() == b.parts.keys() and a.plan == b.plan and a.mat != b.mat
		for n in a.parts: same = same and a.parts[n].mesh == b.parts[n].mesh and a.parts[n].position == b.parts[n].position and (a.parts[n].get_parent() == a) == (b.parts[n].get_parent() == b)
		for n in a.parts: same = same and a.parts[n].get_meta_list() == b.parts[n].get_meta_list()
		a.animate(0.1, 3.0, true, 0.0, 0.0, 0.0); b.animate(0.1, 3.0, true, 0.0, 0.0, 0.0); a.free(); b.free()
	var one: Array = Look.fix([]); var two := one.duplicate(); two[Look.OUTFIT] = (one[Look.OUTFIT] + 1) % 3; var h := Look.hero(0, one); var i := Look.hero(0, two)
	var worn: bool = h.parts.body.mesh.get_faces() != i.parts.body.mesh.get_faces(); check("V6 friends in the same colour keep their own clothes", worn); h.free(); i.free()
	var hues := func(back: int, paint: int) -> Array:
		var l := Look.fix([]); l[Look.BACK] = back; l[Look.BACK_COL] = paint; var r := Look.hero(0, l); var out := []
		for n in r.parts: out.append(r.parts[n].mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR])
		r.free(); return out
	var plain := range(Look.size(Look.BACK)).filter(func(k): return hues.call(k, 0) == hues.call(k, 1)); check("everything on your back can be painted %s" % [plain], plain == [1])      # 1 is nothing
	check("a look from before has no paint on it", Look.fix([0, 0, 0, 0, 3, 0, 0, 0, 0])[Look.BACK_COL] == 0)
	check("V6 a second monster of a kind reuses the model (%d µs, then %d)" % [slow, fast], same and fast * 3 < slow)

func _alarms() -> void:
	calm(); await wait(2.2); var at := World.I.cam_pos; var right: Vector3 = P.cam.global_basis.x
	Sfx.at("signal", at + right * 12.0, 4.0); var v: Sfx.Voice
	for q in Sfx.alarm: if q.name == "signal" and q.power(Time.get_ticks_msec()) > 0.0: v = q
	var ear := AudioServer.get_bus_index("Alert"); var L := -99.0; var R := -99.0; var top := -99.0
	for i in 40:
		for n in ["shoot", "boom", "hit", "break", "zap", "die"]: Sfx.at(n, at + Fx.rv() * 5.0, 2.0); Sfx.play(n, 0.0)
		await get_tree().process_frame
		L = maxf(L, AudioServer.get_bus_peak_volume_left_db(ear, 0)); R = maxf(R, AudioServer.get_bus_peak_volume_right_db(ear, 0)); top = maxf(top, maxf(AudioServer.get_bus_peak_volume_left_db(0, 0), AudioServer.get_bus_peak_volume_right_db(0, 0)))
	check("V3 the signal plays on through a barrage", v != null and v.node.playing and v.name == "signal" and v.node.stream == Sfx.lib.signal)
	check("V3 it comes from the right (left %.1f dB, right %.1f)" % [L, R], R > L + 3.0)
	check("V8 the whole mix stays below clipping (%.1f dB)" % top, top <= 0.0 and top > -40.0)
	check("V3 the fight steps back for it (%.1f dB)" % AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Sfx")), Sfx.duck > 0.9)
	await wait(2.0); check("V3 and returns", Sfx.duck == 0.0)

# ------------------------------------------------------------------ what the editor says about a build, against what happens
func s_explain() -> void:
	Enemies.I.paused = true; for k in ["dummy", "build", "lab", "test", "guess", "hit"]: Game.did(k)
	await _words(); Game.ui.close_all(); get_parent().to_title(); await wait(0.4); Game.ui.practice("mod", "spark"); await wait(0.9); P = Game.player; Game.ui.close_all(); var o := open_ground(); go(o.x, o.z); await wait(0.3)
	Engine.physics_ticks_per_second = 240; Engine.time_scale = 4.0; Engine.max_physics_steps_per_frame = 16      # the same steps, four times as fast
	await _deaf(o); await _promise(o)
	Engine.physics_ticks_per_second = 60; Engine.time_scale = 1.0; Engine.max_physics_steps_per_frame = 8; await _builds_up(o); await _gaps(o)

func _words() -> void:
	## Every sentence in every language is complete, and the panel obeys the keyboard.
	var b: BuildUi = Game.ui.build; var p: Power = Game.powers[0]; Game.ui.open_build(); await wait(0.3); var bad := []; var n := 0
	var told_n := [0.0, 7.0, 999.0, 1000.0, 45231.0, 999999.0, 1234567.0, 2.5e9, -1500.0].map(func(v): return Kit.num(v)) + [Kit.plus(12345.0), Kit.plus(-12345.0)]
	check("E0 large numbers have commas, and letters from a million on %s" % [told_n], told_n == ["0", "7", "999", "1,000", "45,231", "999,999", "1.23M", "2.50B", "-1,500", "+12,345", "-12,345"])
	var told_s := [0.0, 999.9, 1000.0, 45231.0, 999999.0, 1234567.0, 2.5e9, 7.89e14, 3e18].map(func(v): return Kit.short(v)); check("E0 on a card three digits and a letter %s" % [told_s], told_s == ["0", "999", "1.00K", "45.2K", "999K", "1.23M", "2.50B", "789T", "3.00e18"])
	for l in ["en", "zh", "ja"]:
		get_parent().ui.set_lang(l); await wait(0.1)
		for row in [["spark", "spark", "dmg"], ["spark", "spark", "fire", "fire"], ["pierce", "fire"], ["quick", "spark", "dup3"], ["if_low", "dmg", "spark"], ["fast", "boom", "nuke"], ["dup3", "spark_t", "rech", "nail"], ["omg", "omg", "omg", "omg", "spark"], ["bounce", "spark", "sigma"], ["dup3", "bylaw", "spark", "nail"], ["div10", "spark_t", "nail"], ["add_t", "dup3", "nail", "fire"], ["omega", "spark_t", "nail", "x2"]]:
			p.set_slots(row); Game.touch(); await wait(0.05); var look := Why.look(p)
			for i in look: for w in look[i].why: var t := WhyUi.say(p, w); n += 1; if t.contains("{") or t.contains("?") or t.strip_edges() == "" or (l != "en" and t == Why.SAYS[w[0]][1]): bad.append([l, w, t])
	check("E1 %d sentences read well in three languages %s" % [n, bad.slice(0, 3)], bad.is_empty() and n > 60); get_parent().ui.set_lang("en")
	var told := func(row: Array) -> Array: p.set_slots(row); return Array(WhyUi.loads(p, Why.look(p)[0].why.filter(func(q): return q[0].begins_with("loads"))[0][-1]))
	var pot0 := p.pot; p.set_pot(Mods.pot_base(6, 3)); var gn: Array = told.call(["randx", "spark_t"]); print("  ", gn)
	check("E6 every shot with a trigger, and what it took", gn == ["Spark Bolt + Trigger no. 1: Spark Bolt + Trigger", "Spark Bolt + Trigger no. 2 to 3: nothing, the first one took all that was left"]); p.set_pot(pot0)
	p.set_slots(["spark", "spark", "fire"]); Game.touch(); await wait(0.1); p.set_slots(["spark", "spark", "fire", "fire"]); Game.touch(); await wait(0.1); var c: Array = b.change[0]
	check("E2 the last edit is taken apart: %s" % [c[0]], c.size() == 3 and c[0].filter(func(q): return absf(q[2] - q[1]) > 0.004).size() == 3 and absf(c[0].reduce(func(a, q): return a + q[3], 0.0) - c[1]) < 0.01)
	b.swap(); check("E2 and moves along when the powers trade places", b.change[1] == c); b.swap()
	var vs := func(pot: Dictionary, a: Array, z: Array) -> Dictionary: p.set_pot(pot); p.set_slots(a); Game.touch(); await wait(0.1); p.set_slots(z); Game.touch(); await wait(0.1); return b.versus[0]
	var v1: Dictionary = await vs.call(Mods.starter_potential(Mods.LATENT), ["spark"], ["chain", "spark"])
	check("E8 a Chain Letter costs one target and pays off on a group: both numbers, and why %s" % [v1], not v1.is_empty() and v1.one[1] < v1.one[0] - 1.0 and v1.five[1] > v1.five[0] * 1.5 and v1.why.begins_with("Group multiplier ×1.0 → ×2.2"))
	var v2: Dictionary = await vs.call(Mods.pot_base(6, 2), ["spark_t", "hop", "boom"], ["hop", "spark_t", "boom"])
	check("E8 Word of Mouth moved in front of the trigger: one target the same, the group four times, the payload says why %s" % [v2], not v2.is_empty() and absf(v2.one[1] - v2.one[0]) < 0.5 and v2.five[1] > v2.five[0] * 3.0 and v2.why == "Payload 1 → up to 4 times")
	var v3: Dictionary = await vs.call(Mods.starter_potential(Mods.LATENT), ["spark"], ["dmg", "spark"]); check("E8 what helps both alike keeps one number and its arrow", v3.is_empty() and b.delta_t[0] < 2.2 and b.delta[0] > 0.0)
	p.set_pot(Mods.pot_base(6, 2)); p.set_slots(["if_mob", "spark", "boom"]); var mob: float = Why.crowd(p).pack; var sure: float = Power.new(p.pot, ["spark", "boom"]).sustained().pack
	check("E8 a packed group counts as surrounded for If: Surrounded (%.0f, as if it were not there %.0f, plain play %.0f)" % [mob, sure, p.sustained().pack], absf(mob - sure) < 0.5 and absf(p.sustained().pack - sure) > 10.0); p.set_pot(pot0); p.set_slots(["spark", "spark", "fire", "fire"]); Game.touch(); await wait(0.1)
	var key := func(k: Key) -> void: var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = true; Input.parse_input_event(e); await wait(0.08)
	Game.settings.explain = true; var w0 := b.why_w(); await key.call(KEY_H); if Game.settings.explain: await key.call(KEY_H)
	check("E5 H puts the explanation away and brings it back", w0 > 200.0 and b.why_w() == 0.0); await key.call(KEY_H); check("E5 and it is remembered", Game.settings.explain and JSON.parse_string(Game._pack()).settings.explain)
	b.mouse = Vector2.ZERO; for a in b.areas: if a[1] == "slot" and a[2] == [0, 3]: b.mouse = a[0].get_center()
	b.still = 0.0; await wait(0.1); check("E1 pointing at a module shows its receipt", b.tip.get("at", []) == [0, 3]); var hit := false; for k in [KEY_RIGHT, KEY_DOWN]:
		for i in 8: await key.call(k); hit = hit or b._at(b.mouse).size() > 1 and b._at(b.mouse)[1] == "why"
	check("E5 the arrow keys reach its button", hit)
	b.about = 0; Game.settings.explain = true; await wait(0.1); b.mouse = b.tabs[1].get_center(); b._down(b._at(b.mouse)); b._up(b._at(b.mouse)); check("E5 a tab shows the other power", b.about == 1 and Game.settings.explain); b.about = 0; await wait(0.1)
	b.mouse = Vector2(b.tabs[0].get_center().x, b.tabs[0].end.y + 84.0 + 24.0 + 34.0 + 17.0); b.still = 0.0; await wait(0.1); check("E5 a line of it shows the card of its module %s" % [b.tip.get("at", [])], b.tip.get("at", []).size() == 2 and b.tip.at[0] == 0); b.mouse = Vector2.ZERO
	b.about = 0; Game.settings.explain = true; b._toggle_why(1); check("E5 the button of the other power moves it there", Game.settings.explain and b.about == 1); b._toggle_why(1); check("E5 and puts it away", not Game.settings.explain)
	p.set_pot(Mods.pot_base(1, 1)); p.set_slots(["spark_t", "m_fire", "fire"]); p.pot.mana = 30; p.pot.regen = 5; Game.touch(); var gs := Why.groups(p); check("E7 what mana does not reach is one group with one reason %s" % [gs], gs[0].k == "mana" and gs[0].slots == [0, 1, 2]); p.mana = 1.0; p.set_slots(["fire"]); var nc := p.next_cost(); check("E7 the mark on the mana bar is the price of the next cast (%d)" % nc, nc == Mods.get_mod("fire").mana); p.set_pot(pot0)

func _pack(o: Vector3, n: int) -> void:
	calm(); P.god = true; Enemies.I.clear(); go(o.x, o.z, 0.1); P.yaw = 0.0; P.pitch = 0.0; await ticks(2)
	if n > 1: Game.target_group()
	else: var at := o + Vector3(0, 0, -Power.RANGE); at.y = World.I.height(at.x, at.z, at.y); Game.clear_targets(); Game.lab_reset(); Enemies.I.spawn("dummy", at, 0.0, -1, [""])
	await ticks(3)

var blows := 0; var healed := 0.0      # hits of the last _shoot, and what it gave back
func _shoot(o: Vector3, row: Array, times: int, crit := -9.0, dm := 1.0) -> float:
	## Average damage of one cast at what stands there. Nobody is lucky here: no criticals, unless asked for.
	var got := [0.0]; blows = 0; healed = 0.0; P.max_hp = 90000.0; P.hp = 1000.0; P.hurt_t = 0.0
	var count := func(f: int, a: Array) -> void:
		for h in a[0]: got[0] += h[1]; blows += 1
		Enemies.I._on_hit(f, a)
	Net.on("ehit", count)
	for i in times:
		var from := o + Vector3(0, 1.4, -0.55); var c := Player.ctx([0, [], from, Vector3.FORWARD, i, dm, 1.0, 1.0, 0.0, crit], true, P); Combat.I.cast(c, tree(row), from, (Enemies.I.units[0].center() - from).normalized())
		for w in 420:
			P.velocity = Vector3.ZERO; P.global_position = o + Vector3(0, 0.1, 0); P.hurt_t = 0.0; await get_tree().physics_frame      # no healing by itself
			if w > 12 and Combat.I.projs.is_empty() and Combat.I.zones.is_empty() and Combat.I.teles.is_empty() and not Gags.I.busy(): break
		for e in Enemies.I.units: e.frz = 0.0; e.chill = 0.0; e.wet = 0.0; e.frozen = false
		Combat.I.clear()
	Net.on("ehit", Enemies.I._on_hit); healed = P.hp - 1000.0; return got[0] / times

func _deaf(o: Vector3) -> void:
	## What the editor calls useless really changes nothing, and what it does not call useless does.
	var wrong := []
	for q in [["bounce", "boom"], ["pierce", "boom"], ["home", "boom"], ["fast2", "boom"], ["chain", "boom"], ["split", "zap"], ["home", "zap"], ["float", "laser"], ["split", "laser"], ["pierce", "orbital"]]:
		var row: Array = ["spark_t", q[0], q[1]] if q[1] == "boom" else [q[0], q[1]]; var plain: Array = ["spark_t", q[1]] if q[1] == "boom" else [q[1]]; await _pack(o, 5); var a := await _shoot(o, row, 2); await _pack(o, 5); var b := await _shoot(o, plain, 2)
		if absf(a - b) > maxf(b, 1.0) * 0.06: wrong.append([q, a, b])
	check("E1 modules called useless change nothing in a fight %s" % [wrong if wrong else ""], wrong.is_empty())
	await _pack(o, 5); var with := await _shoot(o, ["chain", "zap"], 2); await _pack(o, 5); var none := await _shoot(o, ["zap"], 2); check("E1 and one that helps a crowd does (%d instead of %d)" % [with, none], with > none * 1.2)

func _promise(o: Vector3) -> void:
	## Estimates per cast against real shots, one target and the group of five.
	var off := []; var table := []
	for row in [["spark"], ["bounce", "spark"], ["split", "spark"], ["pierce", "spark"], ["chain", "spark"], ["m_boom", "spark"], ["fire"], ["split", "fire"], ["pierce", "fire"], ["pierce", "rocket"], ["m_boom", "laser"], ["halflife", "laser"], ["laser"], ["zap"], ["saw"], ["hubcap"], ["boomr", "spark"], ["rocket"], ["fworks"], ["plasma"], ["nado"], ["orbital"], ["overflow", "spark"], ["spark_t", "boom"], ["spark_t", "short"], ["spark_t", "laser"], ["add_t", "nail", "zap"], ["add_t", "laser", "zap"]]:
		var e := Power.estimate(tree(row), {"dm": 1.0, "crit": -9.0}); await _pack(o, 1); var one := await _shoot(o, row, 3); await _pack(o, 5); var five := await _shoot(o, row, 3); table.append("%s %d/%d %d/%d" % ["+".join(row), e.dmg, one, e.pack, five])
		if absf(one - e.dmg) > maxf(e.dmg, one) * 0.25 + 1.0: off.append([row, "one", e.dmg, one])
		if absf(five - e.pack) > maxf(e.pack, five) * 0.35 + 1.0: off.append([row, "five", e.pack, five])
	print("  promised/real for one and for five: ", ", ".join(table)); check("E3 the numbers hold in a fight %s" % [off if off else ""], off.is_empty())

func _heavy(o: Vector3) -> void:
	## The same for hits far above the limit, where every part of a shot meets it on its own.
	var off := []; var table := []
	for row in [["rocket"], ["split", "rocket"], ["halflife", "fire"], ["heartwood", "fire"], ["nuke"], ["orbital"], ["m_boom", "orbital"], ["halflife", "orbital"], ["chain", "spark"]]:
		var e := Power.estimate(tree(row), {"dm": 20.0, "crit": -9.0}); await _pack(o, 1); var one := await _shoot(o, row, 2, -9.0, 20.0); table.append("%s %d/%d" % ["+".join(row), e.dmg, one])
		if absf(one - e.dmg) > maxf(e.dmg, one) * 0.25: off.append([row, e.dmg, one])
	print("  promised/real when it is heavy: ", ", ".join(table)); check("E3 and for very heavy hits %s" % [off if off else ""], off.is_empty())

func _volley(row: Array, secs: float, at: Vector3 = Vector3.INF) -> void:
	Game.powers[1].set_slots([]); var p: Power = Game.powers[0]; p.set_pot(Mods.starter_potential(Mods.LATENT)); p.set_slots(row); p.mana = p.pot.mana; Game.touch(); Game.lab_reset(); P.bot = {"fire0": true}; var g := P.global_position
	for i in int(secs * 60.0): Game.ui.want_lock = false; Game.ui.soft = false; face(at if at.is_finite() else Enemies.I.units[0].center()); P.velocity = Vector3.ZERO; P.global_position = g; await get_tree().physics_frame
	P.bot = {"x": 1}

func _builds_up(o: Vector3) -> void:
	## What a build does for itself, stamps and burning targets, and what a small pool makes of it: held for real against the forecast.
	for row in [["punch", "saw0", "axe"], ["quick", "m_fire", "m_zap", "punch", "saw0", "axe"]]:
		await _pack(o, 1); var e: Enemy = Enemies.I.units[0]; var at := o + Vector3(0, 0, -2.2); at.y = World.I.height(at.x, at.z, at.y); e.position = at; await ticks(2)      # it is held there, a push would take it out of reach
		var got := [0.0]; var count := func(_f: int, a: Array) -> void: for h in a[0]: got[0] += h[1]
		Game.powers[1].set_slots([]); var p: Power = Game.powers[0]; p.set_pot(Mods.starter_potential(Mods.LATENT).merged({"casts": 5, "regen": 155.0, "mana": 200.0, "delay": 0.36, "rech": 0.19, "cap": 10}, true)); p.set_slots(row); p.mana = 0.0; Game.touch(); Game.lab_reset(); P.stamps = 0; P.bot = {"fire0": true}; var g := P.global_position; Net.on("ehit", func(f: int, a: Array) -> void: count.call(f, a); Enemies.I._on_hit(f, a))
		for i in 480: Game.ui.want_lock = false; Game.ui.soft = false; e.position = at; face(e.center()); P.velocity = Vector3.ZERO; P.global_position = g; await get_tree().physics_frame
		Net.on("ehit", Enemies.I._on_hit); P.bot = {"x": 1}; var r: float = got[0] / 8.0 / p.sustained().dmg; check("E4 %s up close, short of mana: promised %d, measured %d" % ["+".join(row), p.sustained().dmg, got[0] / 8.0], r > 0.75 and r < 1.3)

func _gaps(o: Vector3) -> void:
	for q in [[["spark", "spark"], 1], [["pierce", "spark", "spark"], 5], [["spark", "spark", "fire", "fire"], 1]]:
		await _pack(o, q[1]); await _volley(q[0], 9.0); var r: float = Game.dps_now / maxf(Game.expected(), 1.0); check("E4 holding %s at %d: promised %d, measured %d (%s)" % ["+".join(q[0]), q[1], Game.expected(), Game.dps_now, Game.gap()], r > 0.65 and r < 1.4 and (Game.gap() == "" or Hud.GAP.has(Game.gap())))
	await _pack(o, 1); await _volley(["slash"], 6.0); var near := Game.gap(); Enemies.I.units[0].position.z -= 12.0; await _volley(["slash"], 6.0); check("E4 out of range is called out (%s, then %s)" % [near, Game.gap()], Game.gap() == "range")
	await _pack(o, 1); await _volley(["spark"], 6.0, P.center() + Vector3(30, 6, -10)); check("E4 so is missing (%s)" % Game.gap(), Game.gap() == "miss")
	Weather.I.set_all("heat"); await _pack(o, 1); await _volley(["fire"], 6.0); check("E4 and the weather (%s, %.2f)" % [Game.gap(), Game.dps_now / maxf(Game.expected(), 1.0)], Game.gap() == "sky"); Weather.I.set_all("clear")
	await _pack(o, 5); check("E4 and are counted as a group", Game.in_group() and Game.group.size() == Power.PACK.size())

# ------------------------------------------------------------------ nothing puts a lid on a build
func _many(id: String, n: int, rest: Array) -> Array: var r := []; r.resize(n); r.fill(id); return r + rest

func s_freedom() -> void:
	## Extreme builds in the real game: what they promise is what they do, and the game stays on its feet.
	Enemies.I.paused = true; for k in ["dummy", "build", "lab", "test", "guess", "hit"]: Game.did(k)
	get_parent().to_title(); await wait(0.4); Game.ui.practice("mod", "spark"); await wait(0.9); P = Game.player; Game.ui.close_all(); var o := open_ground(); go(o.x, o.z); await wait(0.3)
	Engine.physics_ticks_per_second = 240; Engine.time_scale = 4.0; Engine.max_physics_steps_per_frame = 16; var off := []; var out := []
	var hit := func(row: Array, crit := -9.0) -> float: await _pack(o, 1); return await _shoot(o, row, 1, crit)
	var one: float = await hit.call(["laser"]); var ten: float = await hit.call(["div10", "omg", "laser"]); check("F1 Gone Viral and Main Character: 76 times the damage (%d, %d)" % [one, ten], absf(ten / one - 76.0) < 1.0)
	for q in [[["div10", "div10", "omg", "laser"], 251.0], [_many("blood", 12, ["laser"]), 9.4], [["div10", "omg", "div10", "omg", "laser"], 251.0]]: var x: float = await hit.call(q[0]); out.append(int(x)); if absf(x / one - q[1]) > q[1] * 0.02: off.append([q, x / one])
	check("F2 no ceiling on damage %s %s" % [out, off if off else ""], off.is_empty())
	off = []; for q in [[1.95, 2.0, 3.0], [2.95, 3.0, 4.0]]: var x: float = await hit.call(["laser"], q[0]); if absf(x / one - q[2]) > 0.05 : off.append([q, x / one])
	check("F2 nor on critical hits: 200%% is three times the damage, 300%% four times %s" % [off if off else ""], off.is_empty())
	# what stands around: as long as it says, and as many as you like
	var lives := []; for n in [0, 4, 12]: calm(); mine(_many("long", n, ["nest"]), o + Vector3(0, 1, 0), Vector3.FORWARD); await ticks(1); lives.append(Combat.I.projs.filter(func(p): return p.d.id == "nest")[0].life)
	check("F3 every Overtime lasts as much longer as the first %s" % [lives], absf(lives[1] - 24.0) < 0.1 and absf(lives[2] - 60.0) < 0.1)
	calm(); for i in 10: mine(["div10", "drone"], o + Vector3(0, 1, 0), Vector3.FORWARD); mine(["dup3", "cloud"], o + Vector3(0, 1, 0), Vector3.FORWARD); await ticks(2)
	await ticks(20); var up := func(id: String) -> int: return Combat.I.projs.filter(func(p): return p.d.id == id).size()
	check("F4 a hundred drones and thirty clouds stay up (%d, %d)" % [up.call("drone"), up.call("cloud")], up.call("drone") == 100 and up.call("cloud") == 30)
	# chains of triggers
	for n in [1, 8, 20]: await _pack(o, 1); await _shoot(o, _many("spark_t", n, ["boom"]), 1); out.append(blows); if blows != n + 1: off.append([n, blows])
	check("F5 a chain of 20 triggers goes off to the last %s" % [off if off else ""], off.is_empty())
	# many copies: fewer, stronger shots with the same damage
	off = []; for q in [["div10", 10], ["div10", 30]]:
		var row: Array = _many("div10", q[1] / 10, ["dmg3", "dmg3", "dmg3", "dmg3", "dmg3", "pulse"]); var e: float = Power.estimate(tree(row), {"crit": -9.0}).dmg; var x: float = await hit.call(row); if absf(x / e - 1.0) > 0.1: off.append([row, e, x])
	await _pack(o, 1); check("F6 dozens of copies do all of their damage %s" % [off if off else ""], off.is_empty())
	# burning and poison grow with the hit
	var e := still("thug", o + Vector3(0, 0, -20)); e.maxhp = 1e6; e.hp = 1e6; e.take(1e5, Mods.FIRE, Vector3.ZERO, 0); var hot := e.burn_dps; e.burn = 0.0; e.take(1e5, Mods.TOX, Vector3.ZERO, 0); check("F7 fire and poison have no limit (%d, %d a second)" % [hot, e.tox_dps], hot > 2.1e4 and e.tox_dps > 0.89e4)
	var h0 := e.hp; e.burn = 0.0; for i in 1200: e._smoulder(1.0 / 60.0)
	check("F7 poison wears off by itself (%d in all)" % (h0 - e.hp), h0 - e.hp > 4.0e4 and h0 - e.hp < 4.6e4)
	# the engine
	Engine.physics_ticks_per_second = 60; Engine.time_scale = 1.0; Engine.max_physics_steps_per_frame = 8; await _pack(o, 5); var worst := 0.0; var sum := 0.0; var top := 0; var c := Player.ctx([0, [], o, Vector3.FORWARD, 1, 1.0, 1.0, 1.0, 0.0, 0.0], true, P)
	for i in 120:
		var t0 := Time.get_ticks_usec(); if i % 6 == 0: Combat.I.cast(c, tree(["split", "halflife", "omg", "div10", "div10", "div10", "bees"]), P.center(), Vector3.FORWARD)
		Combat.I._physics_process(1.0 / 60.0); var ms := (Time.get_ticks_usec() - t0) / 1000.0; worst = maxf(worst, ms); sum += ms; top = maxi(top, Combat.I.projs.size()); if i % 10 == 0: await get_tree().process_frame
	print("  30 times the bees, ten casts a second: %.1f ms a step on average, %.1f at worst, %d shots in the air" % [sum / 120.0, worst, top]); check("F9 the pool of shots holds (%d)" % top, top <= Combat.PCAP); check("F9 and a step of it stays playable (%.1f ms)" % (sum / 120.0), sum / 120.0 < 40.0); Combat.I.clear()

# ------------------------------------------------------------------ what makes deep builds, with real shots
func s_charges() -> void:
	## Modules that can be used up, in the hands of a player: fired, carried, thrown, saved, and filled up again by a boss.
	Enemies.I.paused = true; Weather.I.set_all("clear"); var o := open_ground(); go(o.x, o.z); P.god = true; Game.tut = {"lab": 1, "test": 1, "guess": 1, "equip": 1}; await wait(0.3); var said := []; Game.toast_added.connect(func(t, _c, _i, _s): said.append(t))
	var fast := {"mana": 9000, "regen": 9000, "delay": 0.05, "rech": 0.05}; var row := func() -> Array: return Game.powers[0].slots.filter(func(s): return s != "")
	equip(0, ["heal#3", "spark"], fast); Game.inv = {"nuke#2": 1, "nuke": 1, "dmg": 1}; P.bot = {"fire0": true}; await wait(0.25); P.bot = {"x": 1}; var part: String = row.call()[0]; check("S1 firing takes charges (%s)" % part, Mods.left(part) < 3); await snap()
	P.bot = {"fire0": true}; await _until(func(): return row.call()[0] == "heal#0", 5.0); await wait(0.5); P.bot = {"x": 1}; check("S1 until none are left, and then you hear of it once", row.call() == ["heal#0", "spark"] and said.filter(func(t): return t == Loc.f("{0} has no charges left", [Loc.t("Healing Circle")])).size() == 1)
	Combat.I.clear(); await wait(0.1); P.bot = {"fire0": true}; check("S1 the rest of the row goes on without it", await _until(func(): return Combat.I.projs.size() > 0, 1.0) and Combat.I.zones.is_empty()); P.bot = {"x": 1}
	equip(0, ["heal#0"], fast); P.bot = {"fire0": true}; await wait(0.2); check("S1 a power with nothing left says why", P.trouble[0].k == "spent"); await snap(); P.bot = {"x": 1}
	# everything about it stays with the very one it belongs to
	equip(0, ["heal#4", "sigma", "spark"], fast); check("S2 others see what you really have", Game.my_build()[0][0] == ["heal", "sigma", "spark"] and Game.my_build()[2][0].slots[0] == "heal#4"); check("S2 and take it as it is", Game.fair_power(Game.my_build()[2][0]).slots[0] == "heal#4")
	Game.own = {"heal": ["big"]}; Game._regrow(); Game.touch(); check("S2 what is built in counts for all of them", Game.powers[0].card(0).has("own") and Game.my_build()[2][0].grow.has("heal")); Game.own = {}; Game._regrow(); Game.touch()
	var d: String = Game._pack(); Game._unpack(d); Game.recompute(); check("S3 a save remembers", Game.powers[0].slots[0] == "heal#4" and Game.inv == {"nuke#2": 1, "nuke": 1, "dmg": 1} and Game.powers[0].spends)
	Game.ui.open_build(); await wait(0.4); var b: BuildUi = Game.ui.build; check("S4 each has its own place in the bag, the full one first", b._bag().filter(func(k): return k is String and "nuke" in k) == ["nuke", "nuke#2"])
	var a0: Array = b.areas.filter(func(a): return a[1] == "inv" and a[2] == "nuke#2"); b.mouse = a0[0][0].get_center() if not a0.is_empty() else Vector2.ZERO; b.still = 0.0; await wait(0.2); await snap()
	b.place("nuke#2", [], [0, 3]); check("S4 into a slot", Game.powers[0].slots[3] == "nuke#2" and Game.inv == {"nuke": 1, "dmg": 1}); b.unequip([0, 3]); check("S4 and out again", Game.inv == {"nuke#2": 1, "nuke": 1, "dmg": 1}); Game.powers[0].slots[1] = "nuke#0"; Game.touch(); await wait(0.2); await snap(); Game.powers[0].slots[1] = "sigma"; Game.touch(); Game.ui.close_all()
	Game.drops.clear(); Game.remove_mod("nuke#2"); Game.throw_item("m:nuke#2"); await wait(0.2); check("S5 on the ground it is still the same one", Game.drops.items.size() == 1 and Game.drops.items[0].it == "m:nuke#2"); await wait(1.8); for q in Game.drops.items: q.p = P.global_position
	check("S5 and in the bag of whoever picks it up", await _until(func(): return Game.inv.get("nuke#2", 0) == 1, 4.0)); check("S5 it is no new kind of module", Game.seen_mods.has("nuke") and not Game.seen_mods.has("nuke#2"))
	# Stay in the arena so the boss can change phases instead of leaving without a defeat.
	var arena := Geo.arena("hoa")
	go(arena.p.x, arena.p.y + 20.0)
	said.clear(); Enemies.I.spawn("boss:hoa", World.I.stand(arena), 0.0); await wait(0.2); await _see_off(); await wait(0.2)
	check("S6 the boss was defeated", Game.bosses_down.has("hoa"))
	check("S6 a boss that falls brings all of them back", Game.powers[0].slots[0] == "heal" and Game.inv.get("nuke", 0) == 2 and not Game.inv.has("nuke#2")); await wait(1.8); check("S6 and you are told", Loc.t("Your modules have all their charges again") in said)
	go(o.x, o.z)
	# All You Can Eat
	equip(0, ["heal#0", "crunch#1", "spark"], fast); Game.inv = {"nuke#2": 1, "nuke": 1}; check("S7 without the perk they run out", Game.powers[0].spends and not Game.endless()); Game.add_perk("buffet")
	check("S7 the perk fills up what you wear and carry", Game.powers[0].slots.slice(0, 3) == ["heal", "crunch", "spark"] and Game.inv == {"nuke": 2}); P.bot = {"fire0": true}; await wait(1.5); P.bot = {"x": 1}
	check("S7 and nothing is used up after that", Game.powers[0].slots.slice(0, 3) == ["heal", "crunch", "spark"] and not Combat.I.zones.is_empty()); await snap(); Game.add_mod("nuke#1"); check("S7 what a friend has half used up is full in your hands", Game.inv == {"nuke": 3})
	Game.ui.open_build(); await wait(0.4); await snap(); Game.ui.close_all(); Game.perks.erase("buffet"); Game.touch(); check("S7 it takes the perk", Game.powers[0].spends); Combat.I.clear()
	# the early ones, with real shots
	for id in ["missile", "tnt", "cannon"]:
		Enemies.I.clear(); Combat.I.clear(); go(o.x, o.z); P.yaw = 0.0; P.pitch = 0.0; await wait(0.2); var side := 7.0 if id == "missile" else 0.0; var m: Enemy = Enemies.I.spawn("dummy", Vector3(o.x + side, World.I.height(o.x + side, o.z - 12.0, P.global_position.y), o.z - 12.0), 0.0, -1, [""]); await wait(0.1); var hp := m.hp
		mine([id], P.center(), Vector3.FORWARD); await wait(0.15); await snap(); check("S8 %s hits (%s)" % [id, "%d m to the side" % side if side > 0.0 else "straight ahead"], await _until(func(): return not is_instance_valid(m) or m.hp < hp - 30.0, 4.0))
	Enemies.I.clear(); Combat.I.clear()
	# three clouds: everybody below at once, and nobody beside it
	Enemies.I.paused = true; var put := func(t: String, x: float, z: float) -> Enemy: var e: Enemy = Enemies.I.spawn(t, Vector3(o.x + x, World.I.height(o.x + x, o.z + z, P.global_position.y), o.z + z), 0.0, -1, [""]); e.maxhp = 90000.0; e.hp = 90000.0; return e
	for q in [["snowcloud", Mods.ICE], ["firecloud", Mods.FIRE], ["toxcloud", Mods.TOX]]:
		Enemies.I.clear(); Combat.I.clear(); await wait(0.2); var in_a: Enemy = put.call("dummy", -3.0, -14.0); var in_b: Enemy = put.call("dummy", 3.0, -14.0); var away: Enemy = put.call("dummy", 14.0, -14.0); var said_hit := {}; await wait(0.1)
		var spy := func(f: int, a: Array) -> void: for h in a[0]: said_hit[h[0]] = said_hit.get(h[0], 0) + 1; said_hit["el"] = said_hit.get("el", 0) | int(h[2]); Enemies.I._on_hit(f, a)
		Net.on("ehit", spy); mine([q[0]], in_a.global_position + Vector3(3, 1, 0), Vector3.FORWARD); await wait(3.0); await snap(); var st: int = in_a.st; await wait(3.5); var up := Combat.I.projs.size(); await wait(2.0); Net.on("ehit", Enemies.I._on_hit)
		check("S8 %s hits both below twice a second and nobody beside it (%d, %d, %d)" % [q[0], said_hit.get(in_a.eid, 0), said_hit.get(in_b.eid, 0), said_hit.get(away.eid, 0)], absi(said_hit.get(in_a.eid, 0) - 16) <= 1 and said_hit.get(in_a.eid, 0) == said_hit.get(in_b.eid, 0) and not said_hit.has(away.eid))
		check("S8 with its element, for eight seconds", said_hit.el == q[1] and (st & q[1] != 0 or in_a.frozen) and up == 1 and Combat.I.projs.is_empty())
	# a hex
	Enemies.I.clear(); Combat.I.clear(); Enemies.I.paused = false; await wait(0.2); var th: Enemy = put.call("thug", 0.0, -9.0); var gl: Enemy = put.call("drone", 6.0, -9.0); var was := [th.rig, gl.rig]; var size := [th.rig.bulk(), gl.rig.bulk()]; await wait(0.1)
	th.wind = 0.5; th.hex(); gl.hex(); await wait(0.3); check("S9 a hex makes animals of them", th.hexed and gl.hexed and th.rig == th.beast and gl.rig == gl.beast and not was[0].visible and th.wind == 0.0)
	check("S9 as big as they were (%.2f and %.2f, %.2f and %.2f)" % [size[0], th.rig.bulk(), size[1], gl.rig.bulk()], absf(th.rig.bulk() / size[0] - 1.0) < 0.1 and absf(gl.rig.bulk() / size[1] - 1.0) < 0.1); await snap()
	var shot := [0]; var count := func(_f: int, a: Array) -> void: shot[0] += int(a[0] in [th.eid, gl.eid]); Enemies.I._on_cast(_f, a)
	Net.on("ecast", count); await wait(2.2); check("S9 an animal does not attack", shot[0] == 0 and th.hexed); await wait(1.0); check("S9 and after three seconds they are themselves again", not th.hexed and th.rig == was[0] and was[0].visible and th.beast == null); Net.on("ecast", Enemies.I._on_cast)
	th.frz = 2.0; await wait(0.1); mine(["hex"], th.center() + Vector3(0, 0, 4), Vector3.FORWARD); check("S9 the shot does it, too", await _until(func(): return th.hexed, 2.0)); th.take(1e9, 0, Vector3.ZERO, Net.my_id); await wait(0.3); check("S9 whoever falls as an animal falls", not is_instance_valid(th) or th.dead)
	var bo: Enemy = Enemies.I.spawn("boss:hoa", World.I.stand(Geo.arena("hoa")), 0.0); await wait(0.2); bo.hex(); await wait(0.2); check("S9 a boss stays a boss", not bo.hexed); Enemies.I.clear(); Combat.I.clear(); Game.boss = null; Enemies.I.paused = true
	# the practice room
	Game.powers[0].slots[0] = "heal#0"; get_parent().to_title(); await wait(0.3); Game.enter_practice(); get_parent().start("practice", ""); await wait(0.4); P = Game.player; Game.ui.close_all(); equip(0, ["heal"], fast); P.bot = {"fire0": true}; await wait(0.5); P.bot = {"x": 1}
	check("S10 nothing is used up in the practice room", Game.powers[0].slots[0] == "heal" and not Combat.I.zones.is_empty()); get_parent().to_title(); await wait(0.3)

func s_depth() -> void:
	Enemies.I.paused = true; var o := open_ground(); go(o.x, o.z); await wait(0.4); Weather.I.set_all("clear"); Engine.physics_ticks_per_second = 240; Engine.time_scale = 4.0; Engine.max_physics_steps_per_frame = 16
	var foes := []; var put := func(l: Array) -> void: calm(); P.god = true; P.global_position = o + Vector3(0, 0.1, 13.5); foes.clear(); for v in l: foes.append(still("thug", o + v))
	var fire := func(row: Array, secs := 1.6, dir := Vector3.ZERO) -> Array:
		var from := o + Vector3(0, 1.0, 11.0); var c := Player.ctx([0, [], from, dir, 5, 1.0, 1.0, 1.0, 0.0, -9.0], true, P); for e in foes: e.hp = e.maxhp; e.hpf = 1.0; e.st = 0; e.burn = 0.0
		Combat.I.clear(); Combat.I.cast(c, tree(["focus"] + row), from, dir if dir != Vector3.ZERO else (foes[0].center() - from).normalized()); await ticks(int(secs * 240)); return foes.map(func(e): return roundi(e.maxhp - e.hp))
	# a trigger goes off at everything the shot goes through
	put.call([Vector3(0, 0, 6), Vector3(0, 0, -1), Vector3(0, 0, -8)]); await ticks(4)
	var h: Array = await fire.call(["pierce", "spark_t", "nail"]); check("D1 a trigger at each of three %s" % [h], h[0] >= 18 and h[1] >= 18 and h[2] >= 18)
	h = await fire.call(["spark_t", "boom"]); check("D1 and at one, when it goes through nobody %s" % [h], h[0] >= 60 and h[2] == 0)
	h = await fire.call(["pierce", "add_d", "spark", "boom"]); check("D1 Last Words still only at the end, which is in the air here %s" % [h], h == [10, 10, 10]); h = await fire.call(["add_t", "laser", "cryo"]); check("D1 a ray sets it off at everybody %s" % [h], h.min() >= 40)
	# from monster to monster
	put.call([Vector3(0, 0, 4), Vector3(6, 0, 2), Vector3(9, 0, -6), Vector3(-1, 0, -9)]); await ticks(4)
	h = await fire.call(["gossip"]); check("D2 Office Gossip gets to everybody, once %s" % [h], h == [18, 18, 18, 18]); h = await fire.call(["spark"]); check("D2 a plain bolt does not %s" % [h], h == [10, 0, 0, 0])
	h = await fire.call(["hop", "spark"]); check("D2 Word of Mouth: three more %s" % [h], h == [10, 10, 10, 10]); h = await fire.call(["hop", "spark_t", "boom"]); check("D2 and its trigger goes along %s" % [h], h.min() >= 60)
	# starts at the monster
	put.call([Vector3(5, 0, -8), Vector3(-9, 0, 5)]); await ticks(4)
	h = await fire.call(["call", "slash"], 0.8, Vector3(0.1, 0, -1).normalized()); check("D3 House Call: a short blade, twenty metres away %s" % [h], h[0] == 32 and h[1] == 0); h = await fire.call(["slash"], 0.8, Vector3(0.1, 0, -1).normalized()); check("D3 not without it %s" % [h], h == [0, 0]); h = await fire.call(["call", "boom"], 0.8, Vector3(-0.8, 0, -0.5).normalized()); check("D3 blasts, too %s" % [h], h[1] >= 50)
	# others nearby
	put.call([Vector3(0, 0, -6)]); await ticks(4); var a: Array = await fire.call(["x4", "spark", "nail", "sign", "pulse"]); var b: Array = await fire.call(["x4", "credit", "spark", "nail", "sign", "pulse"]); check("D4 Taking Credit: %s becomes %s" % [a, b], a[0] == 101 and b[0] > a[0] + 12)
	b = await fire.call(["credit", "spark"]); check("D4 alone there is nobody to take it from %s" % [b], b == [10])
	a = await fire.call(["div10", "saw"]); b = await fire.call(["credit", "div10", "saw"]); check("D4 ten that take credit from each other take it from the shots, not from what those took: %s becomes %s" % [a, b], b[0] > a[0] * 1.3 and b[0] <= a[0] * 3.2)
	# again and again
	put.call([]); var from := o + Vector3(0, 4, 0); Combat.I.clear(); Combat.I.cast(Player.ctx([0, [], from, Vector3.UP, 5, 1.0, 1.0, 1.0, 0.0, -9.0], true, P), tree(["add_drip", "lag", "ball", "nail"]), from, Vector3.UP); var seen := {}
	for i in 1200: await get_tree().physics_frame; for p in Combat.I.projs: if p.d.id == "nail": seen[p] = p.dmg
	check("D5 Breadcrumbs: ten times, at 35%% (%d, %s)" % [seen.size(), seen.values().slice(0, 1)], seen.size() == Power.DRIPS and absf(seen.values()[0] - 9.0 * Power.DRIP) < 0.01)
	# trails take turns, and a second one hurts more
	put.call([]); Combat.I.clear(); mine(["t_fire", "t_tox", "slash"], o + Vector3(0, 1.2, 0), Vector3.FORWARD); mine(["t_fire", "t_tox", "nail"], o + Vector3(0, 1.2, 0), Vector3.FORWARD); await ticks(40); var kinds := {}; for z in Combat.I.zones: kinds[z.kind] = maxf(kinds.get(z.kind, 0.0), z.dmg)
	check("D6 two trails, both of them there %s" % [kinds], kinds.has("fire") and kinds.has("tox") and absf(kinds.fire - 12.0) < 0.1)
	calm(); Engine.physics_ticks_per_second = 60; Engine.time_scale = 1.0; Engine.max_physics_steps_per_frame = 8

# ------------------------------------------------------------------ does each module do what its text says?
func s_modules() -> void:
	Enemies.I.paused = true; for k in ["dummy", "build", "lab", "test", "guess", "hit"]: Game.did(k)
	get_parent().to_title(); await wait(0.4); Game.ui.practice("mod", "spark"); await wait(0.9); P = Game.player; Game.ui.close_all(); var o := open_ground(); go(o.x, o.z); await wait(0.3)
	Engine.physics_ticks_per_second = 240; Engine.time_scale = 4.0; Engine.max_physics_steps_per_frame = 16
	await _ground(o); await _heals(o); await _crits(o); await _counts(o); await _chains(o); await _blast_once(o); await _prices(o)
	await _side_by_side(o)
	Engine.physics_ticks_per_second = 60; Engine.time_scale = 1.0; Engine.max_physics_steps_per_frame = 8

const AT_FEET := ["boom", "cryo", "brim", "venom", "short", "camp", "popcorn", "lift", "cloud", "snowcloud", "firecloud", "toxcloud", "well", "nest", "mine", "breath"]      # go off where they are cast, so a spark carries them over
func _with(mod: Array, id: String) -> Array: return (["spark_t"] if id in AT_FEET else []) + mod + [id]

func _side_by_side(o: Vector3) -> void:
	## Copies on one path are drawn next to each other and counted out loud, and fly exactly where a single one flies.
	Weather.I.set_all("clear"); calm(); P.god = true; Fx.I.numbers.clear(); Combat.I._called.clear(); var at := o + Vector3(0, 6, 0); var dir := Vector3(0, 0, -1)
	var gap := func(l: Array) -> float:
		var least := 99.0
		for i in l.size(): for j in i: least = minf(least, Combat.seen_at(l[i]).distance_to(Combat.seen_at(l[j])))
		return least
	mine(["dup3", "spark"], at, dir); await ticks(20); var l: Array = Combat.I.projs.duplicate()
	check("three copies keep to the line from the muzzle, drawn %.2f m apart" % gap.call(l), l.size() == 3 and l.all(func(p): return p.pos.distance_to(at + p.dirv * p.vel.length() * p.age) < 0.05) and gap.call(l) > 0.3 and l.all(func(p): return Combat.seen_at(p).distance_to(p.pos) < 1.0))
	check("the muzzle says how many", Fx.I.numbers.filter(func(n): return n.s == "×3" and n.word).size() == 1); Combat.I.clear(); Fx.I.numbers.clear(); Combat.I._called.clear(); mine(["spark"], at, dir); mine(["dup2", "buck"], at, dir); check("two rounds of buckshot are two, not twelve", Fx.I.numbers.map(func(n): return n.s) == ["×2"]); Combat.I.clear()
	mine(["dup3", "bylaw", "spark", "nail"], o + Vector3(0, 1, 0), dir); await ticks(30); l = Combat.I.projs.filter(func(p): return p.d.id == "bylaw"); check("three gnomes stand side by side (%.1f m)" % gap.call(l), l.size() == 3 and l[0].pos.is_equal_approx(l[2].pos) and gap.call(l) > 1.2)
	Combat.I.clear(); await _pack(o, 1); var a := await _shoot(o, ["spark"], 2); await _pack(o, 1); var b := await _shoot(o, ["dup3", "spark"], 2); check("and hit as before (%.1f, three of them 220%%: %.1f)" % [a, b], absf(b - a * 2.2) < 0.5); calm()

func _ground(o: Vector3) -> void:
	## Fire on the ground reaches a boss that hovers, and passes under small things that fly. Oil sticks to bosses as well.
	calm(); await ticks(2); Enemies.I.spawn("boss:abszero", o + Vector3(0, 0, -20), 0.0); var b: Boss = Enemies.I.boss; b.intro = 0.0; b.act_cd = 99.0; b.arena = o; var bird := still("drone", o + Vector3(14, 4, -20)); await ticks(3); await _hear_out(b); b.act_cd = 99.0; b.trick_t = 99.0
	var had := [b.hp, bird.hp]; for e in [b, bird]: Combat.I.add_zone("fire", Vector3(e.global_position.x, o.y, e.global_position.z), 4.0, 4.0, 20.0, 0, {"auth": true, "team": 0, "src": Game.player})
	await ticks(70); check("ground fire burns a boss in the air (%.0f) and no bird (%.0f)" % [had[0] - b.hp, had[1] - bird.hp], b.flying and bird.flying and b.hp < had[0] and bird.hp == had[1])
	b.oil = 2.0; await ticks(2); check("oil on a boss counts as oil", b.st & Mods.OIL != 0); calm(); await ticks(2)

func _heals(o: Vector3) -> void:
	## "Heals you for 6% of damage dealt": of all of it, however it is dealt.
	var off := []
	for id in ["spark", "fire", "laser", "zap", "rocket", "orbital", "plasma", "hole", "nado", "drone", "fworks", "acid", "boom", "brim", "camp", "popcorn", "lift", "nest", "cloud", "mine", "short"]:
		await _pack(o, 5); var row := _with(["steal"], id); var dmg := await _shoot(o, row, 2); var part := healed / maxf(dmg * 2.0, 1.0); var own := 10.0 * 2.0 if id in AT_FEET else 0.0      # the carrying spark is not under the modifier
		if absf(healed - (dmg * 2.0 - own) * 0.06) > maxf(dmg * 2.0 * 0.06 * 0.2, 0.7): off.append([id, dmg, snappedf(healed, 0.1), snappedf(part, 0.001)])
	check("R6 Blood Drive gives back 6%% of everything %s" % [off if off else ""], off.is_empty())

func _crits(o: Vector3) -> void:
	## A shot that always crits deals double, blast included. Fire and acid on the ground never crit.
	var off := []
	for id in ["spark", "fire", "laser", "zap", "rocket", "orbital", "plasma", "nado", "boom", "popcorn", "lift", "nest", "mine", "short"]:
		var row := _with([], id); await _pack(o, 1); var a := await _shoot(o, row, 2); await _pack(o, 1); var b := await _shoot(o, row, 2, 0.95)
		if absf(b / maxf(a, 0.1) - 2.0) > (0.45 if id == "popcorn" else 0.12): off.append([id, a, b])
	await _pack(o, 1); var x := await _shoot(o, ["m_boom", "laser"], 1); await _pack(o, 1); var y := await _shoot(o, ["m_boom", "laser"], 1, 0.95); if absf(y / x - 2.0) > 0.1: off.append(["m_boom laser", x, y])
	check("R3 critical hits double everything a shot does %s" % [off if off else ""], off.is_empty())

func _counts(o: Vector3) -> void:
	var off := []
	for q in [["bylaw", ["bylaw", "laser"], 4, 0, "four times"], ["nest", ["spark_t", "nest"], 12, 1, "twice a second for 6 s"], ["buck", ["buck"], 6, 0, "six pellets"], ["zap", ["zap"], 3, 0, "one and two more"], ["split", ["split", "laser"], 1, 0, "a laser does not split"]]:
		await _pack(o, 5 if q[0] == "zap" else 1); await _shoot(o, q[1], 1); var n: int = blows - q[3]
		if q[0] == "split": continue
		if absf(n - q[2]) > (1.0 if q[0] in ["nest", "buck"] else 0.0): off.append([q[0], q[4], n])
	for q in [["fworks", 8], ["popcorn", 10]]:
		await _pack(o, 1); calm(); P.god = true; var t := tree([q[0]]); var c := Player.ctx([0, [], o, Vector3.UP, 1, 1.0, 1.0, 1.0, 0.0, -9.0], true, P); var most := 0
		Combat.I.cast(c, t, o + Vector3(0, 30, 0), Vector3.UP)
		for w in 120: await get_tree().physics_frame; most = maxi(most, Combat.I.teles.size() if q[0] == "popcorn" else Combat.I.projs.filter(func(p): return p.d.id == "ember").size())
		if most != q[1]: off.append([q[0], most])
	check("R0 as many as the text says %s" % [off if off else ""], off.is_empty())
	# every blast repeats three times, each half as strong: 1 + 1/2 + 1/4 + 1/8
	off = []
	for id in ["spark", "fire", "laser", "zap", "boom", "lift"]:
		await _pack(o, 1); var a := await _shoot(o, _with(["m_boom"], id), 1); var once := blows; await _pack(o, 1); await _shoot(o, _with(["halflife"], id), 1); if blows != once + 3: off.append([id, once, blows, a])
	check("R4 Half-Life repeats every blast three times %s" % [off if off else ""], off.is_empty())

func _chains(o: Vector3) -> void:
	## Triggers inside of triggers, through twelve monsters in a line.
	calm(); P.god = true; Enemies.I.clear(); go(o.x, o.z, 0.1); await ticks(2); var foes := []; for i in 12: foes.append(still("thug", o + Vector3(0, 0.1, -6.0 - i * 1.7)))
	await ticks(3); var from := o + Vector3(0, 1.0, -0.55); var used := []; var row := ["add_t", "laser"]
	for n in [1, 4]:
		var slots := []; for i in n: slots.append_array(row)
		var c := Player.ctx([0, [], from, Vector3.FORWARD, 1, 1.0, 1.0, 1.0, 0.0, -9.0], true, P); Combat.I.cast(c, tree(slots + ["spark"]), from, (foes[0].center() - from).normalized()); await ticks(20); used.append(c.get("spare", 0)); Combat.I.clear()
	check("R5 triggers inside of triggers share %d repeats, the first one is free of that %s" % [Power.SPARE, used], used == [0, int(Power.SPARE)]); Enemies.I.clear()

func _blast_once(o: Vector3) -> void:
	var off := []
	for row in [["pierce", "fire"], ["pierce", "rocket"], ["pierce", "pierce", "m_boom", "spark"], ["m_boom", "hubcap"], ["m_boom", "laser"]]:
		await _pack(o, 5); var c := Player.ctx([0, [], o, Vector3.FORWARD, 1, 1.0, 1.0, 1.0, 0.0, -9.0], true, P); var from := o + Vector3(0, 1.4, -0.55); Combat.I.cast(c, tree(row), from, (Enemies.I.units[0].center() - from).normalized()); var p: Combat.Proj = Combat.I.projs[-1] if not Combat.I.projs.is_empty() else null; var first := -1.0
		for w in 400:
			await get_tree().physics_frame
			if p and p.blown and first < 0.0: first = p.pos.distance_to(Enemies.I.units[0].center())
			if Combat.I.projs.is_empty(): break
		if p and (first < 0.0 or first > 2.5): off.append([row, "burst at", first])
		await _pack(o, 1); var both := await _shoot(o, row, 2); var e := Power.estimate(tree(row), {"dm": 1.0, "crit": -9.0}).dmg as float; if absf(both - e) > e * 0.12: off.append([row, both, e])
	check("Rc a piercing shot bursts once, at the first one it hits %s" % [off if off else ""], off.is_empty())

func _prices(o: Vector3) -> void:
	## Donate Plasma costs 3 HP each, wherever in the cast it sits.
	var off := []
	for row in [["blood", "spark"], ["spark_t", "blood", "nail"], ["blood", "blood", "spark"]]:
		await _pack(o, 1); Game.powers[1].set_slots([]); var p: Power = Game.powers[0]; p.set_pot(Mods.starter_potential(Mods.LATENT)); p.set_slots(row); p.mana = p.pot.mana; P.max_hp = 5000.0; P.hp = 1000.0; P.hurt_t = 0.0; P._fire(0, p, 0); if absf(P.hp - (1000.0 - 3.0 * row.count("blood"))) > 0.01: off.append([row, 1000.0 - P.hp])
	check("R5 Donate Plasma always asks its price %s" % [off if off else ""], off.is_empty())

# ------------------------------------------------------------------ what everybody would expect
func _foe(at: Vector3) -> Dictionary: var e := still("thug", at); return Combat.I.hostile_ctx(e, 1.0, 1.0, 7)
func _told() -> Array: return Fx.I.numbers.filter(func(n): return n.word).map(func(n): return n.s)

func s_common() -> void:
	Enemies.I.paused = true; var o := open_ground(); go(o.x, o.z); await wait(0.4)
	await _shots_do(o); await _marks_show(o); await _says(o); await _bosses_too(o); await _heavy(o)

func _shots_do(o: Vector3) -> void:
	var from := o + Vector3(0, 1.4, 0); var far := P.global_position
	calm(); P.global_position = o + Vector3(0, 0.2, 12); var e := still("thug", o + Vector3(0, 0, -1.6)); await ticks(3); mine(["nolla", "zap"], e.center() + Vector3(0, 0, 1.2 + e.rad), Vector3(0, 0, -1)); await ticks(3); check("B1 a lightning's lifetime counts once", e.hp < e.maxhp)
	calm(); e = still("thug", o + Vector3(4.5, 0, 0)); await ticks(3); mine(["cryo"], from, Vector3.UP); await ticks(4); check("B2 Cryo Burst freezes at once, near the rim too", e.frz > 1.5)
	calm(); e = still("captcha", o + Vector3(0, 0, -5)); e.def.guard = 0.25; e.yaw = PI; e.hp = e.maxhp * 0.2; e.hpf = 0.2; await ticks(3); Combat.I.hits.clear(); var c := Player.ctx([0, [], from, Vector3.FORWARD, 1, 1.0, 1.0, 1.0, 0.0, 0.0], true, P)
	Combat.I.raw_damage(e, 40.0, 0, Vector3.ZERO, e.center() + Vector3(0, 0, 2), c, 0.0, Mods.F_REAP); check("B3 the scythe ends it, armour or not (%d of %d)" % [Combat.I.hits[-1][1], e.hp], Combat.I.hits[-1][1] >= e.hp)
	for q in [["", 1], ["bubble", 0], ["dnd", 0]]:
		calm(); P.global_position = o + Vector3(0, 0.2, 0); P.velocity = Vector3.ZERO; await ticks(4); if q[0] != "": mine([q[0]], P.center(), Vector3.UP); await ticks(8)
		var f := _foe(o + Vector3(0, 0, -11)); await ticks(3); P.hp = 5000.0; P.grace = 0.0; P.shaken = 0.0; var at: Vector3 = f.src.center() + Vector3(0, 0, 1.2); Combat.I.cast(f, tree(["zap"]), at, (P.center() - at).normalized()); await ticks(3)
		check("B4 lightning against %s: %d HP lost" % [q[0] if q[0] != "" else "nothing", 5000.0 - P.hp], (P.hp < 4999.0) == (q[1] == 1)); if q[0] == "dnd": check("B4 and the shell sends it back", f.src.hp < f.src.maxhp)
	calm(); Game.gold = 100; e = still("thug", o + Vector3(0, 0, -6)); await ticks(3); mine(["gold", "split", "spark"], from, (e.center() - from).normalized()); await ticks(20); check("B5 a purse is only looked into (%d)" % Game.gold, Game.gold == 100)
	calm(); var two := [still("thug", o + Vector3(0, 0, -5)), still("thug", o + Vector3(5, 0, -8)), still("thug", o + Vector3(10, 0, -5))]; await ticks(3); for t in two: t.st = Mods.WET; t.wet = 9.0
	mine(["m_zap", "spark"], from, (two[0].center() - from).normalized()); await ticks(14); check("B6 shock runs from one wet monster to the next %s" % [two.map(func(t): return roundi(t.maxhp - t.hp))], two.all(func(t): return t.hp < t.maxhp))
	calm(); mine(["split", "spark"], from, Vector3.UP); await wait(1.5); check("3 nothing splits in mid-air (%d)" % Combat.I.projs.size(), Combat.I.projs.is_empty())
	calm(); e = still("thug", o + Vector3(0, 0, -3)); await ticks(3); Combat.I.hits.clear(); mine(["short"], from + Vector3(0, 0, -2), Vector3.UP); check("7 one monster takes one shock, not the arc as well (%d)" % Combat.I.hits.size(), Combat.I.hits.size() == 1)
	P.global_position = far

func _marks_show(o: Vector3) -> void:
	calm(); go(o.x, o.z, 0.2); await ticks(10); var f := _foe(o + Vector3(0, 0, -20)); P.velocity = Vector3.ZERO
	Net.send_to(Net.my_id, "bump", [12.0, Vector3(8, 0, 0), f.src.eid]); check("01 being rammed hurts and shoves, once (%.0f)" % (5000.0 - P.hp), P.hp < 5000.0 and P.hp > 4980.0 and P.velocity.x > 6.0); calm(); f = _foe(o + Vector3(0, 0, -20))
	Net.send_to(Net.my_id, "bump", [0.0, Vector3(0, 0, -5), f.src.eid]); check("01 a pull pulls and does nothing else", P.hp == 5000.0 and P.velocity.z < -4.0 and P.ails.pull < 0.1); P.velocity = Vector3.ZERO; P.iframe = 0.3; Net.send_to(Net.my_id, "bump", [12.0, Vector3(8, 0, 0), f.src.eid]); check("01 a dodge avoids it", P.hp == 5000.0 and P.velocity.x == 0.0)
	calm(); f = _foe(o + Vector3(0, 0, -20)); Net.cast_all("tele", [f.src.eid, P.global_position, 4.0, 0.1, 0.0, 8]); Net.cast_all("line", [f.src.eid, P.global_position + Vector3(0, 0, 4), Vector3(0, 0, -1), 12.0, 2.0, 0.1, 0.0, 0]); await ticks(12); check("02 a mark on the ground pushes nobody (%s)" % P.velocity, Vector2(P.velocity.x, P.velocity.z).length() < 0.5 and Combat.I.teles.is_empty())
	for mine_first in [true, false]:
		calm(); P.iframe = 0.0; f = _foe(o + Vector3(0, 0, -20)); var c := Player.ctx([0, [], o, Vector3.UP, 1, 1.0, 1.0, 1.0, 0.0, 0.0], true, P); var q := P.global_position
		for m in [mine_first, not mine_first]: Combat.I.add_zone("tox", q, 3.0, 3.0, 10.0, 0, c if m else f)
		await ticks(3); check("03 their poison hurts whoever poured first (mine first: %s)" % mine_first, P.hp < 5000.0 and Combat.I.zones.size() == 2)
	check("04 the edge of what burns is there from the first moment", Combat.I.zones.all(func(z): return is_equal_approx(z.node.scale.x, z.r)))
	for q in [[Vector3(1.8, 0, 0), true], [Vector3(2.25, 0, 0), false], [Vector3(0, -8, 0), false], [Vector3(0, 7, 0), false]]:
		calm(); f = _foe(o + Vector3(0, 0, -20)); P.global_position = o + q[0]; Combat.I.teles.clear(); var t := {"t": 1.0, "dur": 0.5, "node": Combat.I._tele_node(o, 1.0, Color.RED), "pos": o + Vector3(0, 0, 8), "dir": Vector3(0, 0, -1), "len": 16.0, "w": 2.0, "dmg": 10.0, "el": 0, "c": f, "fx": "line", "free": false}; Combat.I.teles.append(t); Combat.I._step_teles(0.1)
		check("05 a lane hits inside its lines only: %s" % q[0], (P.hp < 5000.0) == q[1])
	go(o.x, o.z, 0.2); calm(); P.global_position = o + Vector3(0, 0.2, 0); mine(["x2", "bylaw", "spark", "bylaw"], P.center(), Vector3(0, 0, -1)); var g := Combat.I.projs.filter(func(p): return p.d.kind == "sentry"); check("06 two gnomes, and you can tell which one is loaded", g.size() == 2 and g.filter(func(p): return Combat.idle(p)).size() == 1 and "1 loaded, 1 empty" in _told() and g[0].look != g[1].look)
	calm(); var p := P; p.dashes = 0.0; p._dash(); check("12 a dash that is not ready is refused in sight", p.no_dash == 0.0 and p.dash_t <= 0.0); p.dashes = 2.0; p._dash(); Fx.I.numbers.clear(); p.hurt(10.0, 0, Vector3.ZERO, null); check("12 and one that saves you says so", p.dodge_t > 0.2 and "Dodged" in _told())
	await wait(0.5); calm(); f = _foe(o + Vector3(0, 0, -20)); Combat.I.add_zone("fire", P.global_position, 3.0, 3.0, 10.0, 0, f); await ticks(3); check("11 you are told what you stand in", P.ails.get("ground", 9.0) < 0.2); calm()

func _says(o: Vector3) -> void:
	calm(); var e := still("thug", o + Vector3(0, 0, -6)); await ticks(3); var c := Player.ctx([0, [], o, Vector3.FORWARD, 1, 1.0, 1.0, 1.0, 0.0, 0.0], true, P); var h: Hud = Game.ui.hud; var got := [0, 0]
	var hm := func(_c): got[0] += 1
	var tm := func(_e): got[1] += 1
	Game.hitmark.connect(hm); Game.touched.connect(tm); await wait(0.2)
	Combat.I.raw_damage(e, 0.0, Mods.WET, Vector3.ZERO, e.center(), c); check("08 a splash is not a hit %s" % [got], got == [0, 1]); Game.hitmark.disconnect(hm); Game.touched.disconnect(tm)
	Game.hitmark.emit(true); Game.hitmark.emit(false); check("09 a hit does not wipe out the critical before it", h.crit_t == 0.0)
	e.st = Mods.WET | Mods.TOX | Mods.ICE; e.frozen = false; check("10 every state has its own mark %s" % [Hud.states(e)], Hud.states(e) == ["m_ice", "m_wet", "m_tox"]); e.frozen = true; check("10 frozen is not chilled", Hud.states(e)[0] == "cryo"); e.frozen = false; e.st = 0
	Fx.I.numbers.clear(); for i in 5: Fx.damage(e.eid, e.center(), 10.0, Color.WHITE, false)
	Fx.damage(e.eid, e.center(), 30.0, Color.WHITE, true); check("24 a volley is one number, a critical its own %s" % [Fx.I.numbers.map(func(n): return n.s)], Fx.I.numbers.map(func(n): return n.s) == ["50", "30"])
	Fx.I.numbers.clear(); Game.perks = ["soles"]; Game.recompute(); P.fx._told = -9.0; P.hurt(10.0, Mods.ZAP | Mods.FIRE, Vector3.ZERO, null); check("15 soles say that they did it", "Immune" in _told()); Game.perks = []; Game.recompute()
	var pw: Power = Game.powers[0]; var was := pw.slots.duplicate(); pw.set_slots(["fire"]); pw.mana = 1.0; P._fire(0, pw, 0); check("07 no mana is given as the reason", P.trouble[0].k == "mana" and h._mood(0)[0] == "Not enough mana"); pw.mana = pw.pot.mana; pw.wait_cast = 0.0; P._fire(0, pw, 0); check("07 and forgotten once it works", P.trouble[0].k == ""); pw.set_slots(was); pw.mana = pw.pot.mana
	Game.drinks.brew = 1; Game.drink("brew"); check("16 a fresh drink is a full ring", Game.drinks.brew == 0 and is_equal_approx(Game.buff.brew / Game.BUFF_T.brew, 1.0)); Game.buff.brew = 0.0; Game.recompute()
	Sfx.last.clear(); var a := World.I.cam_pos + Vector3(20, 0, 0); var b := World.I.cam_pos - Vector3(20, 0, 0); Sfx.at("wind", a); Sfx.at("wind", b); Sfx.at("wind", a); check("22 two warnings from two sides are two", Sfx.last.keys().filter(func(k): return str(k).begins_with("wind")).size() == 2)
	Weather.I.set_all("storm"); calm(); e = still("thug", o + Vector3(0, 0, -8)); await ticks(3); Weather.I._on_event(0, ["bolt", e.global_position, P.pid, 0.0, e.eid]); e.position += Vector3(6, 0, 0); await ticks(3); var mark: Node3D = Weather.I.falling[-1].mark.node; check("19 the mark of a guided bolt goes with its target", Vector2(mark.position.x - e.position.x, mark.position.z - e.position.z).length() < 0.3); Weather.I.falling.clear()
	Weather.I.set_all("blood"); Fx.I.numbers.clear(); e.hp = e.maxhp - 500.0; Net.to_host("bite", [e.eid, 60.0]); check("21 a monster that heals from you shows how much", Fx.I.numbers.any(func(q): return q.s == "+60")); Weather.I.set_all("clear"); calm()

func _bosses_too(_o: Vector3) -> void:
	calm(); var at := Geo.ARENAS[1].p as Vector2; Weather.I.set_all("rain"); go(at.x, at.y + 30.0, 0.5); Enemies.I.spawn("boss:hermit", Vector3(at.x, World.I.height(at.x, at.y), at.y), 0.0); var b: Boss = Enemies.I.boss; check("a boss to look at", b != null); if b == null: return
	Enemies.I.paused = false; await ticks(6); Enemies.I.paused = true; check("20 rain soaks a boss like everybody else", b.wet > 0.0)
	b.shell_t = 3.0; Fx.I.numbers.clear(); b.bump_cd = 0.0; mine(["laser"], b.center() + Vector3(0, 0, b.rad + 6.0), Vector3(0, 0, -1)); check("13 a laser on the shell says why it did so little %s" % [_told()], "SHELL" in _told()); b.bump_cd = 0.0; Fx.I.numbers.clear(); mine(["spark"], b.center() + Vector3(0, 0, b.rad + 3.0), Vector3(0, 0, -1)); await ticks(12); check("13 and a bolt that it was turned away", "DEFLECTED" in _told())
	Weather.I.set_all("clear"); Enemies.I.despawn(b); calm()

func s_towns() -> void:
	## Nobody comes into a town who was not hit first.
	Enemies.I.paused = true; var t: Dictionary = Geo.TOWNS[0]; var rim: float = t.r + 18.0; var out := Vector3.INF; var inside := Vector3.ZERO
	for i in 72:      # a way in that nothing blocks
		var u := Vector2.from_angle(i * TAU / 72.0); var ok := true
		for k in 30: var q: Vector2 = t.p + u * (rim - 20.0 + k); var h := World.I.height(q.x, q.y); ok = ok and h > 1.0 and not World.I.blocked(q.x, q.y, h) and not World.I.sea(q.x, q.y, h, 0.3)
		if ok: var a: Vector2 = t.p + u * (rim + 8.0); var b: Vector2 = t.p + u * (rim - 14.0); out = Vector3(a.x, World.I.height(a.x, a.y), a.y); inside = Vector3(b.x, World.I.height(b.x, b.y) + 0.2, b.y); break
	check("there is a way into town", out != Vector3.INF); if out == Vector3.INF: return
	for type in ["wolf", "wasp"]:      # one on foot that has to come close, one that flies
		calm(); P.god = true; P.global_position = inside; var e := Enemies.I.spawn(type, out, 0.0); var came := false
		for i in 90: await get_tree().physics_frame; came = came or Enemies.I.in_town(e.position)
		check("%s: leaves you alone in there" % type, not came and e.target == null)
		var u := (out - inside).normalized(); e.position = out - u * 7.0; e.home = out - u * 40.0; var from := e.position      # one step from the edge, and its way home leads through
		for i in 150: await get_tree().physics_frame; came = came or Enemies.I.in_town(e.position)
		check("%s: and does not walk through (%.1f m)" % [type, e.position.distance_to(from)], not came); e.position = out; e.home = out
		P.global_position = out + (out - inside).normalized() * 10.0 + Vector3.UP; await ticks(60); check("%s: out here it is after you" % type, e.target == P)
		P.global_position = inside; e.position = out; e.take(1.0, 0, Vector3.ZERO, Net.my_id); e.maxhp = 1e5; e.hp = 1e5; came = false
		for i in 360:
			await get_tree().physics_frame; came = Enemies.I.in_town(e.position)
			if came: break
		check("%s: hit it, and it comes in" % type, came and e.target == P)
		P.global_position = inside + Vector3(0, 400, 0); P.down = true; await ticks(60); check("%s: it calms down when you are gone" % type, not e.provoked and e.target == null); P.down = false
	calm(); await _toys(); P.god = false
	await _boss_rest()

func s_camps() -> void:
	## Whoever gets away from a camp has got away, and those who lived there go back.
	var E := Enemies.I; E.paused = true; calm(); P.god = true; var ci := -1; var u := Vector3.ZERO
	for i in E.camps.size():      # one with level ground on one side
		var q: Vector3 = E.camps[i].p; if ci >= 0 or Geo.where(q + Vector3.UP) != 0: continue
		for k in 16:
			var v := Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 16.0); var h := q.y; var ok := true
			for m in range(0, 102, 2): var w := q + v * m; var g := World.I.height(w.x, w.z, h); ok = ok and absf(g - h) < 1.6 and not World.I.blocked(w.x, w.z, g) and not World.I.sea(w.x, w.z, g, 0.3) and not E.in_town(w); h = g
			if ok: ci = i; u = v; break
	check("there is a camp to run from", ci >= 0); if ci < 0: return
	var c: Dictionary = E.camps[ci]; c.live = true; c.left = 2
	var put := func(m: float) -> void: var q: Vector3 = c.p + u * m; go(q.x, q.z)
	var gang := func(f: Callable) -> bool: return E.units.filter(func(e): return e.camp == ci).all(f)
	put.call(30.0); for t in ["thug", "wasp"]: var e := E.spawn(t, c.p + Vector3.UP * (5.0 if t == "wasp" else 0.0), 0.0, -1, ["spark"], ci); e.maxhp = 1e6; e.hp = 1e6
	await ticks(60); check("they come for whoever is near", gang.call(func(e): return e.target == P))
	for m in [45.0, 60.0, 72.0]: put.call(m); await ticks(90)
	check("and after you, as long as you are close to the camp", gang.call(func(e): return e.target == P and e.position.distance_to(c.p) > 14.0))
	put.call(80.0); await ticks(60); check("but not any further", gang.call(func(e): return e.target == null and e.homeward))
	put.call(65.0); await ticks(60); check("and they do not dither at the edge", gang.call(func(e): return e.target == null))
	put.call(90.0); var one: Enemy = E.units.filter(func(e): return e.camp == ci)[0]; one.take(1.0, 0, Vector3.ZERO, Net.my_id); await ticks(60); check("shoot one from out there and it comes", one.target == P and one.provoked)
	await ticks(360); check("for a while", one.target == null and one.homeward and not one.provoked)
	await ticks(900); check("then they are all back home (%s)" % [E.units.map(func(e): return snappedf(e.position.distance_to(e.home), 0.1))], gang.call(func(e): return e.position.distance_to(e.home) < 8.0 and not e.homeward))
	put.call(30.0); await ticks(60); check("where they fight as before", gang.call(func(e): return e.target == P))
	calm(); var free := E.spawn("thug", c.p, 0.0); put.call(40.0); await ticks(40); free.position = c.p + u * 60.0; put.call(85.0); await ticks(60); check("those of no camp have nothing to go back to", free.target == P)
	calm(); c.left = 2; E._director(); check("a camp whose monsters got lost is not stuck", not c.live)
	c.left = 0; P.god = false

func _boss_rest() -> void:
	calm()
	var E := Enemies.I
	var at := World.I.stand(Geo.arena("oldgrowth"))
	go(at.x, at.z); await ticks(3)
	var b := E.spawn("boss:oldgrowth", at, 0.0) as Boss
	var e := E.spawn("wolf", at + Vector3.RIGHT * 6, 0.0)
	e.target = P; e.winding = true; e.wind = 0.1; e.pounce = true; e.provoked = true
	var fired := [false]
	e.later(0.001, func(): fired[0] = true)
	check("a live boss gives no shelter", not E.sheltered(at))
	b.credit[P.pid] = 1.0
	b.position = at + Vector3.BACK * 72.0
	var drop := b.center()
	E.kill(b, P.pid)
	await ticks(3)
	check("loot beyond the arena is sheltered too", E.sheltered(drop))
	check("the kill stops pursuit, a pounce and a queued attack", E.sheltered(at) and e.target == null and not e.winding and not e.pounce and not fired[0])
	var id = E.hot_camps().find_key("oldgrowth")
	var ci := E.camps.find_custom(func(c): return c.id == id)
	check("the boss has a camp", ci >= 0)
	if ci < 0: return
	var c: Dictionary = E.camps[ci]
	P.global_position = c.p + Vector3.UP
	var outside: Vector3 = c.p + Vector3.RIGHT * 32.0
	e.position = outside; e.home = outside
	e.take(1.0, 0, Vector3.ZERO, Net.my_id); e._retarget()
	check("no retaliation or entry into the protected camp", e.target == null and e._off_limits(c.p))
	E._director()
	check("resting does not spawn a camp or award a clear", not c.live and c.until == 0 and not E.units.any(func(u): return u.camp == ci))
	var saved: Array = Game._state(true).shelters
	check("the save holds five minutes from the kill", saved[0][2] > 295000 and saved[0][2] <= 300000)
	var state := E.state()
	E.apply_shelters([]); E.apply_state(state)
	check("a new host keeps the remaining time", E.sheltered(c.p) and E.shelter_sync()[0][2] <= saved[0][2])
	P.global_position = outside; e._retarget()
	check("outside camp the hunt still runs", not E.sheltered(outside) and e.target == P)
	P.global_position = c.p + Vector3.UP
	for s in E.shelters: s[2] = Time.get_ticks_msec() - 1
	e._retarget(); E._director()
	check("after five minutes targeting and camp spawns resume", not E.sheltered(c.p) and e.target == P and c.live)
	calm()

func _toys() -> void:
	## The ball, the bell and the bench.
	var y: Toys = Game.poi.toys; var b: Dictionary = y.balls[0]; var home: Vector3 = b.home; P.global_position = home + Vector3(0, 0.1, 3.0); P.velocity = Vector3.ZERO; P.yaw = 0.0; P.pitch = 0.0; World.I.stream_props(home); await ticks(20)
	check("the ball waits where it belongs", b.body.position.distance_to(home) < 0.05 and not b.awake)
	P.bot = {KEY_W: true}; await ticks(45); P.bot = {"x": 1}; check("it rolls when you run into it (%.1f m)" % b.body.position.distance_to(home), b.body.position.distance_to(home) > 1.0 and b.own == Net.my_id)
	for i in 900:
		if not b.awake: break
		await get_tree().physics_frame
	var at: Vector3 = b.body.position; check("and comes to rest on the ground", not b.awake and at.y - World.I.height(at.x, at.z, at.y) > 0.3)
	P.global_position = at + Vector3(0, -0.3, 1.2); await wait(0.1); var top := 0.0; check("F kicks it", Game.poi.near.get("toy", "") == "ball"); Game.poi.use()
	for i in 60: await get_tree().physics_frame; top = maxf(top, b.body.position.y - at.y)
	check("into the air (%.1f m) and away (%.1f m)" % [top, b.body.position.distance_to(at)], top > 0.8 and b.body.position.distance_to(at) > 5.0)
	y._put(b, home + Vector3(0, 0, 200), Vector3.ZERO); await ticks(3); check("a lost ball comes back", b.body.position.distance_to(home) < 0.1)
	P.global_position = y.bells[0].p + Vector3(0.0, -1.9, 1.0); await wait(0.1); check("the bell is in reach", Game.poi.near.get("toy", "") == "bell"); Game.poi.use(); await wait(0.15); check("and it swings", absf(y.bells[0].a) > 0.1)
	var q: Dictionary = y.benches[0]; P.global_position = q.xf * Vector3(-0.4, 0.05, 1.0); await wait(0.1); check("the bench is in reach", Game.poi.near.get("toy", "") == "bench"); Game.poi.use(); await wait(0.5)
	check("you sit on it", P.global_position.distance_to(q.xf.origin) < 0.6 and P.rig.perch > 0.9); y.naps[P.pid] = 25.0; await wait(0.2); check("and fall asleep", P.rig.nap >= 1.0)
	P.bot = {KEY_W: true}; await ticks(3); P.bot = {"x": 1}; await wait(0.4); check("walking gets you up", y.sitting.is_empty() and P.rig.perch < 0.1 and P.global_position.distance_to(q.xf.origin) > 0.7)
	P.global_position = q.xf * Vector3(-0.4, 0.05, 1.0); await wait(0.1); Game.poi.use(); await wait(0.3); P.hurt(1.0, 0, Vector3.ZERO, null); P.hurt_t = 0.0; await ticks(3); check("so does a blow", y.sitting.is_empty())
	P.global_position = q.xf * Vector3(-0.4, 0.05, 1.0); await wait(0.1); Game.poi.use(); await wait(0.3); P.global_position += Vector3(0, 0, 60); await ticks(3); check("and whoever is taken away does not come back to it", y.sitting.is_empty() and P.global_position.distance_to(q.xf.origin) > 40.0)

func s_manners() -> void:
	## Everything around the fighting says what it does, and does what it says.
	Enemies.I.paused = true; var o := open_ground(); go(o.x, o.z); await wait(0.4); calm(); var m: MenuUi = Game.ui.menu; var said: Array = []
	Game.toast_added.connect(func(t, _c, _i, s): said.append([t, s]))
	var heard := func(part: String) -> bool: return said.any(func(q): return part in q[0] or part in q[1])
	Game.run["lives"] = true; Game.gold = 1000; P._die(); check("#1 what you drop comes back by itself, and you are told", Game.gold == 700 and heard.call("They come back by themselves")); P.global_position = o + Vector3(300, 0, 0); P.dead_t = 99.0
	for q in Game.drops.coins: q.t = 91.0
	await ticks(3); check("#1 and it does (%d)" % Game.gold, Game.gold == 1000); P._get_up(1.0); go(o.x, o.z)
	said.clear(); Enemies.I.spawn("boss:hermit", o + Vector3(0, 0, -30), 0.0); var b: Boss = Enemies.I.boss; Game.my_bosses = {"hermit": true}; Game.bosses_down = {"hermit": true}; await _see_off(); await wait(3.4); check("#7 no second perk, and why", Game.owed == 0 and heard.call("already have the perk")); await wait(6.4); check("#2 the camp near it is announced", heard.call("got tougher and richer"))
	Game.my_bosses = {}; Game.bosses_down = {}; Game.hearts = 1.0; Game.gifts = 0; Game.recompute(); P.hp = 60.0; var dear := Pois.heart_price(); var fell := func(id: String): var one: Boss = Enemies.I.spawn("boss:" + id, o + Vector3(0, 0, -30), 0.0); one.intro = 0.0; await _see_off(); if is_instance_valid(one) and not one.dead: one.take(1e9, 0, Vector3.ZERO, Net.my_id)
	await fell.call("hermit"); check("a boss gives 25 max HP, there and then (%d of %d)" % [P.hp, P.max_hp], P.max_hp == 150.0 and P.hp == 85.0 and Game.gifts == 1 and Game.owed == 1); check("which makes no heart in the shops dearer", Pois.heart_price() == dear)
	await fell.call("hermit"); check("but only once", P.max_hp == 150.0); await fell.call("oldgrowth"); check("and the next one again", P.max_hp == 175.0); var kept_hp: Dictionary = JSON.parse_string(Game._pack()); Game._unpack(JSON.stringify(kept_hp)); check("a save keeps it", Game.hearts == 3.0 and Game.gifts == 2)
	kept_hp.erase("gifts"); kept_hp.hearts = 1.0; Game._unpack(JSON.stringify(kept_hp)); check("a save from before gets it for the bosses that are down", Game.hearts == 3.0 and Game.gifts == 2); check("whoever comes late is made even, once", Game._even(5) == 3 and Game._even(5) == 0 and Game.hearts == 6.0)
	var had: Array = Game.perks; var was: int = Game.owed; Game.perks = ["second"]; await fell.call("gridlock"); check("one choice for every boss, with Second Opinion as well", Game.owed == was + 1); Game.perks = had
	Game.hearts = 0.0; Game.gifts = 0; Game.owed = 0; Game.recompute(); P.hp = P.max_hp
	# whose tickets are whose: another player at the same point is offered others, mergers and potentials as well, and a reload changes nothing
	var full := ["fire", "nail", "dmg", "home", "crit", "nade", "spark", "big", "dmg2"]; var kept: Array = [Game.powers, Game.inv, Game.perks, Game.world]; Game.world = "same"; Game.owed = 1; Game.perks = ["cardio", "vits"]
	var perks_of := func(l: Array) -> Array: return l.filter(func(k): return Game.PERKS.has(k))
	for build in [["", "spark"], full]:
		Game.powers = [Power.new(Mods.pot_base(4, 3), build.duplicate()), Power.new(Mods.pot_base(4, 3), build.duplicate())]; var rolls := []
		for k in 12: Game.luck = 1000 + k; rolls.append(Game.tickets())
		var sets := {}; for l in rolls: var s: Array = perks_of.call(l); s.sort(); sets[str(s)] = true
		check("everybody is offered their own perks (%d of 12 differ)" % sets.size(), sets.size() >= 9); check("never one they have", rolls.all(func(l): return not "cardio" in l and not "vits" in l))
		var rest := {}; for l in rolls: rest[str(l.filter(func(k): return not Game.PERKS.has(k)))] = true
		if build == full: check("and their own mergers and potentials (%d of 12 differ)" % rest.size(), rest.size() >= 9)
		Game._unpack(Game._pack()); check("the same again after a reload", Game.luck == 1011 and Game.tickets() == rolls[11])
	await _rerolls(full)
	var older: Dictionary = JSON.parse_string(Game._pack()); older.erase("luck"); var lucks := {}
	for k in 5: Game._unpack(JSON.stringify(older)); lucks[Game.luck] = true
	check("a save from before gets a luck of its own", lucks.size() == 5); Game.powers = kept[0]; Game.inv = kept[1]; Game.perks = kept[2]; Game.world = kept[3]; Game.owed = 0; Game.recompute()
	calm(); m._set_slider(0.13, "vol", 0.0, 1.0); m._settle(); check("#3 a setting is written down at once", absf(Worlds.read(Game.me_file).settings.vol - 0.13) < 0.001); m._set_slider(0.0, "vol", 0.0, 1.0); m._settle()
	var level := func(b: String) -> float: return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(b))
	m._set_slider(0.0, "sfx", 0.0, 1.0); m._settle(); for i in 2: await get_tree().process_frame
	check("the sound effects can be silent while the music plays on", ["Sfx", "Air", "Alert"].all(func(b): return level.call(b) < -75.0) and level.call("Music") > -4.0)
	m._set_slider(1.0, "sfx", 0.0, 1.0); m._settle(); for i in 2: await get_tree().process_frame
	check("  and come back", absf(level.call("Alert")) < 0.01 and level.call("Sfx") > -4.1)
	said.clear(); var bu: BuildUi = Game.ui.build; Game.inv = {"dmg": 2}; Game.touch(); var g := Game.gold; bu.drag = {"id": "dmg", "from": []}; bu.press = Vector2.ZERO; bu.mouse = Vector2(bu.size.x - 60.0, 400); bu._up([Rect2(), "scrap", 0]); check("#4 scrapping says what it paid", Game.gold > g and heard.call("Scrapped Protein Shake")); check("#4 and can be undone", bu.can_undo()); bu.undo(); check("#4 all of it", Game.gold == g and Game.inv.dmg == 2)
	said.clear(); P.stuck_cd = 0.0; P.unstuck(); var at := P.global_position; P.unstuck(); check("#5 not ready yet is said, not swallowed", P.global_position == at and heard.call("Unstuck again in 5 s"))
	said.clear(); Game.drinks.soup = 0; Game.drink("soup"); check("#9 an empty slot says so", heard.call("No Stone Soup left"))
	g = Game.gold; Game.poi.pend["x"] = 50; Game.poi.refund_all(); Game.poi.refund_all(); check("#11 a pull that is not out yet is paid back, once", Game.gold == g + 50 and Game.poi.pend.is_empty())
	Game.drops.clear(); for i in 220: Game.drops.coins.append({"p": o + Vector3(200, 0, 0), "v": Vector3.ZERO, "n": 1, "t": 0.0})
	g = Game.gold; Game.drops.add(o + Vector3(200, 0, 0), 7, [], -1); check("#13 no coin is lost or made up", Game.gold == g + 7); Game.drops.spill(o + Vector3(200, 0, 0), 7); check("#13 nor of those you lose", Game.gold == g + 14); Game.drops.clear()
	g = Game.gold; Game.drops.add(P.global_position + Vector3(40, 1, 0), 30, [], -1); check("coins are yours as they drop", Game.gold == g + 30 and Game.drops.loose() == 0 and Game.drops.coins.size() == 7); await wait(1.2)
	var gap := func() -> float: return Game.drops.coins.map(func(q): return q.p.distance_to(P.center())).max() if not Game.drops.coins.is_empty() else 0.0
	check("and fly to you from far away (%.0f m left)" % gap.call(), gap.call() < 35.0); await wait(3.5); check("which pays nothing twice", Game.drops.coins.is_empty() and Game.gold == g + 30)
	calm(); var paid := []; Net.on("edie", func(f: int, a: Array): paid.append(a[2]); Enemies.I._on_die(f, a)); var pays := true
	for q in EnemyDB.E.keys().filter(func(k): return k != "dummy"): paid.clear(); Enemies.I.kill(still(q, o + Vector3(0, 0, -9)), Net.my_id); pays = pays and paid.size() == 1 and paid[0] >= 1
	check("every kind of monster leaves coins", pays); Net.on("edie", Enemies.I._on_die); calm(); Game.drops.clear()
	var far := still("thug", P.global_position + Vector3(41, 0, 0))
	check("outside 40 m needs damage", Enemies.I.participants(far).is_empty())
	far.take(1.0, 0, Vector3.ZERO, Net.my_id); far.last_hit[Net.my_id] = World.I.gt - 10.0
	check("a hit ten seconds ago still counts", Enemies.I.participants(far) == [Net.my_id])
	far.last_hit[Net.my_id] -= 0.1; check("an older hit does not", Enemies.I.participants(far).is_empty())
	far._drain(1.0, Net.my_id, 8); check("poison counts too", Enemies.I.participants(far) == [Net.my_id]); calm()
	var group := still("thug", P.global_position + Vector3(14, 0, 0)); group.rescale(3)
	var prior := Game.dry; Game.dry = 0.0; Enemies.I.rng.seed = 731
	var step := Loot.worth(group.def); group.take(1e9, 0, Vector3.ZERO, Net.my_id)
	check("one roll each, also when two others walked away", is_equal_approx(Game.dry, step))
	Game.dry = prior
	Game.found = {}; Game._on_found(2, [["12", 5, "a name that is far too long"]]); check("#16 friends' finds arrive, nonsense does not %s" % [Game.found], Game.found == {"12": 1})
	Game.tut = {"dummy": true, "build": true}; Game.ui.hud.begin(); check("#18 the first steps can be seen again", Game.tut.is_empty() and Game.ui.hud.step == 0)
	Game.ui.show_perks(["luck", "crit", "cardio"]); await wait(0.2); check("#15 alone the game waits while you choose", get_tree().paused); Game.ui._done(); await wait(0.2); check("#15 and goes on after it", not get_tree().paused); calm()

# ------------------------------------------------------------------ the big batch, see Gags
const UP_CLOSE := ["mum", "longarm", "palm", "coffee", "confetti", "blower", "bite", "shake40", "cutfirst", "trolley", "wall", "once", "crew", "broom"]      # only reach what is right in front of you
const NEW_PLAIN := ["rubber", "potato", "shuriken", "pigeon", "longarm", "bite", "shake40", "trolley", "once", "snowball", "shield", "plan", "confetti"]
func _gag_room() -> Vector3:
	Enemies.I.paused = true; for k in ["dummy", "build", "lab", "test", "guess", "hit"]: Game.did(k)
	get_parent().to_title(); await wait(0.4); Game.ui.practice("mod", "spark"); await wait(0.9); P = Game.player; Game.ui.close_all(); Game.immortal = false; Game.ui.soft = false; Game.ui.had_lock = true; Weather.I.set_all("clear"); var o := open_ground(); go(o.x, o.z); await wait(0.3); return o
func _quick(on: bool) -> void: Engine.physics_ticks_per_second = 240 if on else 60; Engine.time_scale = 4.0 if on else 1.0; Engine.max_physics_steps_per_frame = 16 if on else 8
func _gag_promise(from: int, step: int) -> void:
	## What the forecast says each of them does, against one that is really fired: at one target, and at the group of five.
	var o := await _gag_room(); _quick(true); Game.powers[0].set_slots([]); Game.powers[1].set_slots([]); var off := []; var table := []; var l := Mods.order.filter(func(id): var m := Mods.get_mod(id); return (m.get("gag", false) or id in NEW_PLAIN) and not m.get("hidden", false) and m.tk == 0 and not m.kind in Mods.SOLO and not id in ["crowdfund", "recall", "bottle", "imp", "cutfirst", "trolley", "inhale", "invoice"])      # those have a check of their own
	for i in range(from, l.size(), step):
		var id: String = l[i]; var m := Mods.get_mod(id); var here: bool = m.type == Mods.T.STATIC and id != "wall"; var row := ["spark_t", id] if here else [id]; var near: bool = id in UP_CLOSE; var at := o + Vector3(0, 0, (2.6 if id != "wall" else 4.6) - Power.RANGE) if near else o; var late: float = m.aff.drop if m.has("aff") and m.aff.has("drop") else 0.0      # what lands later is told in another way
		var e := Power.estimate(tree(row), {"dm": 1.0, "crit": -9.0}); await _pack(o, 1); P.global_position = at + Vector3(0, 0.1, 0); P.bot = {"fire0": id == "inhale", "x": 1}; await ticks(16); var one := await _shoot(at, row, 1) + late; await _pack(o, 5); P.global_position = at + Vector3(0, 0.1, 0); P.bot = {"fire0": id == "inhale", "x": 1}; await ticks(16); var five := await _shoot(at, row, 1) + late * minf(blows, 5); table.append("%s %d/%d %d/%d" % [id, e.dmg, one, e.pack, five])
		if absf(one - e.dmg) > maxf(e.dmg, one) * 0.3 + 2.0: off.append([id, "one", roundf(e.dmg), roundf(one)])
		if absf(five - e.pack) > maxf(e.pack, five) * 0.4 + 2.0: off.append([id, "five", roundf(e.pack), roundf(five)])
	_quick(false); print("  promised/real: ", ", ".join(table)); check("G1 %d of the new ones do what their numbers say %s" % [table.size(), off if off else ""], off.is_empty() and table.size() > 10)
func s_gags1() -> void: await _gag_promise(0, 3)
func s_gags2() -> void: await _gag_promise(1, 3)
func s_gags3() -> void: await _gag_promise(2, 3)

func _foe_at(o: Vector3, x: float, z: float, type := "thug", hp := 1e6) -> Enemy:
	var e: Enemy = Enemies.I.spawn(type, Vector3(o.x + x, World.I.height(o.x + x, o.z + z, o.y + 2.0), o.z + z), 0.0, -1, ["claw"] if type == "thug" else [""]); e.maxhp = hp; e.hp = hp; e.woken = true; return e
func _fire_at(slots: Array, e: Node3D, back := 4.0, dm := 1.0) -> void: var from: Vector3 = e.center() + Vector3(0, 0.05, back); mine(slots, from, (e.center() - from).normalized(), dm)
func _clean(o: Vector3) -> void: calm(); P.god = true; Enemies.I.clear(); Combat.I.clear(); go(o.x, o.z, 0.1); P.yaw = 0.0; P.pitch = 0.0; P.velocity = Vector3.ZERO; await wait(0.15)
func _spy(out: Dictionary) -> void:
	Net.on("ehit", func(f: int, a: Array) -> void:
		for h in a[0]: out[h[0]] = out.get(h[0], 0.0) + h[1]; out["n"] = out.get("n", 0) + 1
		Enemies.I._on_hit(f, a))
func _unspy() -> void: Net.on("ehit", Enemies.I._on_hit)

func s_gags4() -> void:
	## What a hit leaves on a monster.
	var o := await _gag_room(); Enemies.I.paused = true
	await _clean(o); var e := _foe_at(o, 0, -10); var cast := [0]; Net.on("ecast", func(f: int, a: Array) -> void: cast[0] += 1; Enemies.I._on_cast(f, a))
	_fire_at(["ooo"], e); check("G2 asleep", await _until(func(): return e.asleep, 1.5)); var at := e.position; await wait(1.0); check("G2 and it neither walks nor fights", e.asleep and e.position.distance_to(at) < 0.3 and cast[0] == 0); await snap()
	_fire_at(["ooo"], e); await wait(0.4); check("G2 nor does another one of the same wake it", e.asleep)
	var out := {}; _spy(out); _fire_at(["spark"], e); await wait(0.5); _unspy(); check("G2 the hit that wakes it is a critical one (%.0f)" % out.get(e.eid, 0.0), not e.asleep and out.get(e.eid, 0.0) > 19.0); _fire_at(["ooo"], e); await wait(0.5); check("G2 it does not fall asleep again at once", not e.asleep); Net.on("ecast", Enemies.I._on_cast)
	await _clean(o); e = _foe_at(o, 0, -10); await wait(0.3); at = e.position; var hp := e.hp; _fire_at(["levit"], e); check("G2 off the ground", await _until(func(): return e.aloft and e.position.y > at.y + 1.5, 1.5)); await snap(); check("G2 and down again, which hurts", await _until(func(): return not e.aloft and e.grounded and hp - e.hp > 33.0, 2.5))
	await _clean(o); e = _foe_at(o, 0, -12); _fire_at(["webs"], e); await _until(func(): return e.rooted, 1.0); at = e.position; await wait(1.2); check("G2 stuck to the spot (%.1f m)" % e.position.distance_to(at), e.rooted and e.position.distance_to(at) < 0.3); await wait(1.6); check("G2 and free again", not e.rooted)
	await _clean(o); e = _foe_at(o, 0, -5); await wait(0.2); mine(["mum"], P.center(), Vector3.FORWARD); await wait(0.2); var d0 := e.position.distance_to(P.position); await wait(1.2); check("G2 it runs away from a voicemail (%.1f to %.1f m)" % [d0, e.position.distance_to(P.position)], e.position.distance_to(P.position) > d0 + 1.0)
	await _clean(o); e = _foe_at(o, 0, -8); await wait(0.2); _fire_at(["traffic"], e, 3.0); await wait(0.6); check("G2 a cone on its head, and it sees nobody", e.lost and e.target == null and e._hat != null); await snap()
	await _clean(o); e = _foe_at(o, 0, -8); await wait(0.2); _fire_at(["cease"], e); await wait(0.3); check("G2 it may not attack", e.quiet and e.wind <= 0.0)
	await _clean(o); e = _foe_at(o, 0, -12); await wait(0.2); var tall: float = e.rig.scale.y; _fire_at(["downsized"], e); await wait(0.5); check("G2 half the size and half the damage", e.small and absf(e.rig.scale.y / tall - 0.5) < 0.08 and is_equal_approx(e.bites(), e.dm * 0.5)); await snap(); e.small_t = 0.01; await wait(0.3); check("G2 and as big as before after it", absf(e.rig.scale.y / tall - 1.0) < 0.1)
	await _clean(o); e = _foe_at(o, 0, -14); await wait(0.2); mine(["hook"], P.center() + Vector3.FORWARD, (e.center() - P.center()).normalized()); await wait(1.0); check("G2 the hook brings it here (%.1f m)" % e.position.distance_to(P.position), e.position.distance_to(P.position) < 4.5)
	await _clean(o); e = _foe_at(o, 0, -16); hp = e.hp; _fire_at(["bleed"], e); await wait(0.4); var after := e.hp; at = e.position; await wait(1.5); check("G2 it bleeds by the metre (%.0f in %.1f m)" % [after - e.hp, e.position.distance_to(at)], hp - after >= 35.0 and after - e.hp > e.position.distance_to(at) * 3.0 and e.position.distance_to(at) > 1.0)
	await _clean(o); e = _foe_at(o, 0, -10); var b := _foe_at(o, 3, -10); await wait(0.1); _fire_at(["clip"], e); await wait(0.4); hp = b.hp; _fire_at(["pulse"], e); await wait(0.6); check("G2 linked: the other one feels half of it (%.0f)" % (hp - b.hp), absf(hp - b.hp - 12.0) < 1.5)
	await _clean(o); e = _foe_at(o, 0, -10); await wait(0.1); hp = e.hp; for i in 3: _fire_at(["invoice"], e); await wait(0.35)
	check("G2 the third reminder goes off (%.0f)" % (hp - e.hp), hp - e.hp > 140.0)
	await _clean(o); e = _foe_at(o, 0, -10, "thug", 500.0); await wait(0.1); _fire_at(["final"], e, 3.0); var id := e.eid; check("G2 the Final Notice ends it", await _until(func(): return not Enemies.I.by_id.has(id), 2.0))
	await _clean(o); var bo: Enemy = Enemies.I.spawn("boss:hoa", World.I.stand(Geo.arena("hoa")), 0.0); await wait(0.2); for k in Enemy.WOES: if k != "bleed": bo.afflict({k: 2.0}, 1)
	await wait(0.2); check("G2 a boss puts up with none of it", not (bo.asleep or bo.rooted or bo.aloft or bo.small or bo.quiet or bo.lost)); Enemies.I.clear(); Game.boss = null
	get_parent().to_title(); await wait(0.3)

func s_gags5() -> void:
	## Those that stand somewhere, run, wait or do something to you. A lucky hit would do twice what is asked for.
	var o := await _gag_room(); for id in ["inhale", "recall"]: Mods.get_mod(id).cr = 0.0
	await _clean(o); var e := _foe_at(o, 0, -9, "dummy"); var out := {}; _spy(out); Game.powers[0].set_slots([]); P.bot = {"fire0": true}; await wait(0.2); mine(["inhale"], P.center(), Vector3.FORWARD); await wait(1.0); check("G3 still breathing in", out.is_empty()); await snap(); await wait(1.0); check("G3 the whole breath (%.0f)" % out.get(e.eid, 0.0), absf(out.get(e.eid, 0.0) - 190.0) < 12.0)
	out.clear(); P.bot = {"fire0": true}; mine(["inhale"], P.center(), Vector3.FORWARD); await wait(0.6); P.bot = {"x": 1}; await wait(0.3); check("G3 a short one is weaker (%.0f)" % out.get(e.eid, 0.0), out.get(e.eid, 0.0) > 40.0 and out.get(e.eid, 0.0) < 100.0); _unspy()
	await _clean(o); e = _foe_at(o, 0, -5, "dummy"); out.clear(); _spy(out); mine(["cutfirst"], P.center(), Vector3.FORWARD); await wait(0.6); check("G3 cut first (%.0f)" % out.get(e.eid, 0.0), out.get(e.eid, 0.0) < 1.0); await wait(0.9); check("G3 and explain later (%.0f)" % out.get(e.eid, 0.0), absf(out.get(e.eid, 0.0) - 72.0) < 6.0)
	await _clean(o); out.clear(); e = _foe_at(o, 0, -7, "dummy"); var z := P.position.z; mine(["trolley"], P.center(), Vector3.FORWARD); await wait(0.8); check("G3 the trolley goes a long way (%.1f m) and through them (%.0f)" % [z - P.position.z, out.get(e.eid, 0.0)], z - P.position.z > 10.0 and out.get(e.eid, 0.0) > 55.0)
	await _clean(o); out.clear(); e = _foe_at(o, 0, -10, "dummy"); mine(["recall"], P.center(), (e.center() - P.center()).normalized()); await wait(1.2); var l: Array = Combat.I.projs.filter(func(p): return p.d.kind == "recall"); var first: float = out.get(e.eid, 0.0); check("G3 the hammer lies there (%.0f)" % first, l.size() == 1 and l[0].stuck and first > 55.0); await snap(); mine(["recall"], P.center(), Vector3.FORWARD); await _until(func(): return Combat.I.projs.is_empty(), 3.0); await wait(0.1); check("G3 and comes back harder (%.0f)" % (out.get(e.eid, 0.0) - first), Combat.I.projs.is_empty() and out.get(e.eid, 0.0) - first > 90.0); _unspy()
	await _clean(o); e = _foe_at(o, 0, -11, "dummy"); out.clear(); _spy(out); mine(["crowdfund"], P.center(), Vector3.FORWARD); await wait(0.5); for i in 4: mine(["spark"], P.center(), Vector3.UP); await wait(0.1)
	var orb: Array = Combat.I.projs.filter(func(p): return p.d.kind == "crowdfund"); P.pitch = -0.2; var full: float = orb[0].xd if orb else 0.0; check("G3 everybody chips in (%.0f)" % full, absf(full - 700.0) < 1.0); await snap(); await wait(4.6); check("G3 and then it is thrown (%.0f)" % out.get(e.eid, 0.0), out.get(e.eid, 0.0) > 300.0); _unspy()
	get_parent().to_title(); await wait(0.3)

func s_line() -> void:
	## Drawing the Line is as solid as the landscape: for your own shots, and under your feet.
	var o := await _gag_room(); var e: Enemy; var out := {}; var top: float = Gags.TALL
	var up := func(at: Vector3) -> float: var w: Dictionary = Gags.I.walls[-1]; return at.y - Gags.I._base(w, at)
	for q in [["a shot", ["spark"], false], ["a ray", ["laser"], false], ["one with Noclip", ["phase", "spark"], true]]:
		await _clean(o); e = _foe_at(o, 0, -12, "dummy"); await wait(0.1); var to := (e.center() - P.center()).normalized(); out.clear(); _spy(out); mine(q[1], P.center(), to); await wait(0.7); var free: float = out.get(e.eid, 0.0)
		mine(["wall"], P.center(), Vector3.FORWARD); await wait(0.4); out.clear(); mine(q[1], P.center(), to); await wait(0.7); var got: float = out.get(e.eid, 0.0); _unspy()
		check("%s %s the wall (%.0f, without it %.0f)" % [q[0], "goes through" if q[2] else "stops at", got, free], free > 1.0 and (got > 1.0) == q[2])
	await _clean(o); mine(["wall"], P.center(), Vector3.FORWARD); await wait(0.4); var n := 0
	for i in 41: var x := (i - 20) * 0.2; for y in [0.4, 1.5, 2.8]: var g: float = Gags.I._base(Gags.I.walls[0], P.position + Vector3(x, 0, -4)); var a := Vector3(P.position.x + x, g + y, P.position.z); n += int(Combat.I._ray(a, a + Vector3(0, 0, -8), 1).is_empty())
	check("no gaps between the rocks (%d)" % n, n == 0)
	check("nobody walks through it", P.test_move(P.global_transform.translated(Vector3.UP * 0.3), Vector3(0, 0, -8)))
	P.bot = {"x": 1}; go(o.x, o.z - 2.4, 0.1); await wait(0.2); var high := 0.0; var t := 0.0
	while t < 1.2: P.bot = {Game.KEYS.jump[0]: true, Game.KEYS["fwd" if P.velocity.z > -2.5 else "back"][0]: true}; P.jbuf = 0.1 if t < 0.05 else 0.0; await get_tree().physics_frame; t += get_physics_process_delta_time(); high = maxf(high, up.call(P.position)); if t > 0.5 and P.is_on_floor(): break
	P.bot = {"x": 1}; check("one jump is enough to get up there (%.2f m)" % up.call(P.position), P.is_on_floor() and absf(up.call(P.position) - top) < 0.15)
	for x in [0.0, 0.9]:      # right under your feet, and with one foot on it
		await _clean(o); await wait(0.3); mine(["wall"], P.center() + Vector3(0, 0, 4.0 + x), Vector3.FORWARD); var low := 9.0; await wait(0.3); for _i in 20: low = minf(low, up.call(P.position)); await wait(0.05)
		check("it lifts you up when it rises %.1f m away, and you stand on it (%.2f m)" % [x, low], absf(low - top) < 0.15 and P.is_on_floor()); await snap()
	e = _foe_at(o, 0, -12, "dummy"); await wait(0.1); out.clear(); _spy(out); mine(["spark"], P.center(), (e.center() - P.center()).normalized()); await wait(0.6); check("and shoot from up there (%.0f)" % out.get(e.eid, 0.0), out.get(e.eid, 0.0) > 1.0); _unspy()
	mine(["mine"], P.center(), Vector3.DOWN); await wait(0.1); var m: Array = Combat.I.projs.filter(func(p): return p.d.kind == "mine"); var was: float = m[0].pos.y if m else 0.0
	await _until(func(): return Gags.I.walls.is_empty(), 8.0); await wait(0.6); check("then it is gone and you are back on the ground (%.2f m)" % (P.position.y - World.I.height(P.position.x, P.position.z, P.position.y)), P.is_on_floor() and P.position.y - World.I.height(P.position.x, P.position.z, P.position.y) < 0.3)
	check("and what you put on it came down too", m.size() == 1 and absf(was - m[0].pos.y - top) < 0.01)
	await _clean(o); await wait(0.3); var lid := StaticBody3D.new(); var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(20, 0.4, 20); c.shape = b; lid.add_child(c); add_child(lid); lid.global_position = P.position + Vector3.UP * 3.0; await wait(0.1)
	mine(["wall"], P.center() + Vector3(0, 0, 4.2), Vector3.FORWARD); await wait(0.5); check("under a low ceiling it puts you beside it (%.2f m)" % up.call(P.position), up.call(P.position) < 0.3 and not Gags.I._over(Gags.I.walls[0], P.position, 0.2)); lid.queue_free()
	get_parent().to_title(); await wait(0.3)

func s_plays() -> void:
	## An arcade never wears out and never rests, won or lost. But two wins make its monsters one level stronger.
	P.god = true; P.bot = {"x": 1}; Enemies.I.paused = true; var poi := Game.poi; var ar := {}; for id in poi.nodes: if poi.nodes[id].d.t == "arcade": ar = poi.nodes[id].d; break
	var id: int = ar.id; go(ar.p.x + 2, ar.p.z, 0.5); await wait(0.4); var first := Floors.lv(World.I.biome(ar.p.x, ar.p.z, ar.p.y)) + 1
	var asks := func(more: int) -> String: return Loc.t("Play for free: survive the wave, win the prize") + "   " + Loc.f("Level {0}", [first + more])
	for k in 6:      # every second one is won, so the fifth comes after two wins
		var more := int(k >= 4)
		check("before game %d it asks you to play: %s" % [k + 1, poi.near.get("text", "none")], poi.near.get("id", -1) == id and poi.near.text == asks.call(more))
		poi.use(); await wait(0.2); check("  it is on", poi.arcs.has(id)); var w: Dictionary = poi.arcs[id]; check("  its monsters are %d levels above the others around" % more, is_equal_approx(w.lv, Enemies.I.level_at(ar.p) + 0.5 + more)); Net.to_host("arcade", [id]); await wait(0.2); check("  and nobody can start it a second time meanwhile", is_same(poi.arcs.get(id), w) and poi.near.get("id", -1) != id); var won := k % 2 == 1
		poi._settle(id, won); await wait(0.3); check("  %s: play again at once" % ("won" if won else "lost"), not poi.arcs.has(id) and not poi.is_open(id))
	check("its sign still says so", poi.signs.any(func(s): return s[0].get_parent() == poi.nodes[id].node and s[0].text == Loc.t("FREE PLAY")))
	var d: Dictionary = bytes_to_var(var_to_bytes(Game._state(true))); d.plays = {id: 3}; d.opened[id] = 5.0; Game._on_world(0, [d]); await wait(0.3); poi.use(); await wait(0.2); check("a machine that was worn out or resting in an older save works", poi.arcs.has(id))
	await _until(func(): return poi.arcs[id].left == 0, 20.0); var came: Array = poi.arcs[id].ids.filter(func(i): return Enemies.I.by_id.has(i)).map(func(i): return Enemies.I.by_id[i].level); check("what comes out of it has that level %s" % [came.slice(0, 2)], came.size() > 3 and came.all(func(l): return is_equal_approx(l, Enemies.I.level_at(ar.p) + 1.5))); poi._settle(id, true); await wait(0.2)
	check("four wins are two levels, and only at this machine", poi.wins == {id: 4} and poi.harder(id) == 2)
	d = bytes_to_var(var_to_bytes(Game._state(true))); poi.wins = {}; Game._on_world(0, [d]); check("a save keeps that", poi.wins == {id: 4})
	d = bytes_to_var(var_to_bytes(Game._pulse(true))); poi.wins = {}; Game._apply_state(d); check("a friend hears of it", poi.wins == {id: 4})
	d = bytes_to_var(var_to_bytes(Game._state(true))); d.erase("wins"); Game._on_world(0, [d]); check("an older save knows of no wins", poi.wins.is_empty())
	poi.apply_wins({id: -3, -1: 5, "x": 2, poi.stock.keys()[0]: 7}); check("nonsense makes nothing harder", poi.wins == {id: 0}); poi.wins[id] = 4; poi.reset(); check("and in another world it starts over", poi.harder(id) == 0)
	get_parent().to_title(); await wait(0.3)

func s_linewaves() -> void:
	## Drawing the Line against what comes in hundreds: in the air already, fired later, hers, and what happens when it is gone.
	var o := await _gag_room(); var B := Barrage.here(); await wait(0.1)
	var by := func(boss: bool) -> Enemy: return _foe_at(o, 0, -30, "dummy") if boss else null      # the last one fires by herself
	var row := func(s: float, more := {}) -> Dictionary: return {"f": "wall", "at": P.center() + Vector3(0, -0.4, -22), "u": Vector3.BACK, "n": 5, "step": 0.5, "s": s, "life": 8.0, "dmg": 5.0}.merged(more, true)
	var hurt := func(t: float) -> bool: P.god = false; P.hp = P.max_hp; P.iframe = 0.0; var hp: float = P.hp; await wait(t); var was: bool = P.hp < hp; P.god = true; return was
	for q in [["a boss", true, {}], ["the last boss", false, {}], ["one that speeds up", true, {"a": 4.0}], ["one that turns", false, {"w": 0.02}]]:
		await _clean(o); B.wipe(); B.add(row.call(12.0, q[2]), by.call(q[1])); check("%s: it hurts without the wall" % q[0], await hurt.call(2.6))
		for air in [true, false]:
			await _clean(o); B.wipe(); if air: B.add(row.call(12.0, q[2]), by.call(q[1]))
			await wait(0.3); mine(["wall"], P.center(), Vector3.FORWARD); await wait(0.1); if not air: B.add(row.call(12.0, q[2]), by.call(q[1]))
			check("  %s, it stops at the wall" % ["already in the air" if air else "fired later"], not await hurt.call(2.6))
	await _clean(o); B.wipe(); mine(["wall"], P.center(), Vector3.FORWARD); await wait(0.1); B.add(row.call(12.0), by.call(true)); var cut: bool = B.live[0].ends[2] < 2.0; Gags.I.walls[0].t = 0.7; check("what gets there after it is gone goes on", cut and await hurt.call(2.6))
	await _clean(o); B.wipe(); B.add(row.call(12.0, {"at": P.center() + Vector3(0, 3.6, -22)}), by.call(true)); mine(["wall"], P.center(), Vector3.FORWARD); await wait(0.4); check("what flies over it goes on", B.live.size() == 1 and B.live[0].ends[2] > 7.9 or B.live[0].ends[2] == B.live[0].free[2])
	await _clean(o); B.wipe(); mine(["wall"], P.center(), Vector3.FORWARD); await wait(0.1); for i in 30: B.add({"f": "ring", "at": P.center() + Vector3(0, 0, -25), "u": Vector3.FORWARD, "n": 100, "s": 6.0, "w": 0.5, "life": 8.0})
	var t0 := Time.get_ticks_usec(); for v in B.live: B._fence(v); print("  %d turning shots looked at in %.1f ms, %d of them stop at it" % [B.count(), (Time.get_ticks_usec() - t0) / 1000.0, B.live.reduce(func(n, v): return n + range(v.dirs.size()).filter(func(i): return v.ends[i] < v.free[i]).size(), 0)]); B.wipe()
	get_parent().to_title(); await wait(0.3)

func s_gags7() -> void:
	var o := await _gag_room(); var e: Enemy; var out := {}
	await _clean(o); mine(["sidedoor"], P.center(), Vector3.FORWARD); await wait(0.2); check("G3 two doors", Gags.I.doors.size() == 1); await snap(); var w: Dictionary = Gags.I.doors.values()[0]; e = _foe_at(o, w.b.x - o.x + 6.0, w.b.z - o.z, "dummy"); await wait(0.1); out.clear(); _spy(out); mine(["spark"], P.center(), (w.a - P.center()).normalized()); await wait(1.0); check("G3 in here, out there, and harder (%.0f)" % out.get(e.eid, 0.0), out.get(e.eid, 0.0) > 14.0); _unspy()
	await _clean(o); mine(["wall"], P.center(), Vector3.FORWARD); await wait(0.4); check("G3 a wall", Gags.I.walls.size() == 1 and Gags.I.walled(P.position + Vector3(0, 0, -7), P.position)); await snap(); e = _foe_at(o, 0, -12); var c := Combat.I.hostile_ctx(e, 1.0, 1.0, 3); Combat.I.cast(c, tree(["spark"]), P.center() + Vector3(0, 0, -9), Vector3.BACK); P.god = false; var hp := P.hp; await wait(0.8); check("G3 that stops their shots", P.hp == hp)
	await _clean(o); e = _foe_at(o, 0, -9); await wait(0.6); check("G3 it is after me", e.target == P); mine(["veil"], P.center(), Vector3.FORWARD); await wait(0.8); check("G3 and then it is not", e.target == null and P.veil_t > 0.0); await snap(); Game.powers[0].set_slots(["spark"]); out.clear(); _spy(out); P.bot = {"fire0": true}; await wait(0.12); P.bot = {"x": 1}; check("G3 the next cast ends it", P.veil_t <= 0.0 and not Gags.I.hidden(P.pid)); _unspy()
	await _clean(o); P.god = false; hp = P.hp; mine(["bottle"], P.center(), Vector3.FORWARD); await wait(0.1); P.hurt(40.0, 0, Vector3.ZERO, null); check("G3 half of it stays in the bottle", absf(hp - P.hp - 20.0) < 1.0 and absf(P.bottled - 20.0) < 1.0); e = _foe_at(o, 0, -4, "dummy"); out.clear(); _spy(out); await wait(5.4); check("G3 until all of it comes out (%.0f)" % out.get(e.eid, 0.0), out.get(e.eid, 0.0) > 75.0 and P.bottled == 0.0); _unspy()
	await _clean(o); P.god = false; hp = P.hp; mine(["paid"], P.center(), Vector3.FORWARD); await wait(0.1); P.hurt(100.0, 0, Vector3.ZERO, null); check("G3 nothing hurts on leave", P.hp == hp and P.leave_t > 2.0); P.leave_t = 0.0; P.iframe = 0.0
	await _clean(o); e = _foe_at(o, 0, -6); mine(["nobody"], P.center() + Vector3(0, 0, -5), Vector3.FORWARD); await wait(0.2); var at := e.position; await wait(1.5); check("G3 nobody moves (%.2f m)" % e.position.distance_to(at), e.position.distance_to(at) < 0.15); await snap()
	await _clean(o); e = _foe_at(o, 0, -12); await wait(0.5); mine(["duck"], e.position + Vector3(3, 1, 0), Vector3.UP); await wait(0.9); check("G3 a duck is more interesting than me", e.target is Gags.Bait); await snap()
	e.tricks = ["dodge"]; e.dodge_t = 0.0; e.position = e.target.global_position + Vector3(0, 0, -8); await wait(0.3); check("and it does not dodge what a duck looks at", e.target is Gags.Bait and e.dodge_t <= 0.0 and not e._looks(e.target))
	await _clean(o); mine(["desk"], P.center(), Vector3.FORWARD); await wait(0.3); check("G3 good posture (x%.2f)" % Game.dmg_mult(), absf(Game.dmg_mult() - 1.25) < 0.01); await snap(); Combat.I.clear(); await wait(0.6); check("G3 only near the desk", absf(Game.dmg_mult() - 1.0) < 0.01)
	await _clean(o); mine(["frenzy"], P.center(), Vector3.FORWARD); check("G3 faster", P.hurry_t > 11.0); P.hurry_t = 0.0; for i in 12: _foe_at(o, (i % 4) * 2.0 - 3.0, -8.0 - i / 4 * 2.0, "thug", 50.0); await wait(0.05)
	var n := Enemies.I.units.size(); mine(["half"], P.center(), Vector3.FORWARD); await wait(0.4); check("G3 half of %d are left (%d)" % [n, Enemies.I.units.size()], absi(Enemies.I.units.size() - n / 2) <= 1)
	get_parent().to_title(); await wait(0.3)

func _look_at(q: Vector3) -> void:      # puts the crosshair on it
	for _i in 12: var u := (q - P.cam.global_position).normalized(); P.yaw = atan2(-u.x, -u.z); P.pitch = asin(u.y); await get_tree().process_frame
func s_gags9() -> void:
	## A Dodgeball comes back, whatever it hits, and when it hits nothing.
	var o := await _gag_room()
	var got := func() -> int: return Gags.I._count(P.pid, "catch")
	var gone := func() -> bool: return not Combat.I.projs.any(func(p): return p.d.id == "dodge")
	var wall := StaticBody3D.new(); wall.collision_layer = 1; wall.collision_mask = 0; var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = Vector3(8, 6, 0.5); c.shape = x; wall.add_child(c); add_child(wall); wall.global_position = o + Vector3(0, -60, -9)
	for w in [["the sky", Vector3(0, 30, -60)], ["the ground", Vector3(0, 0, -9)], ["a wall", Vector3(0, 1.5, -9)], ["a monster", Vector3(0, 1.0, -9)], ["the sky, running away", Vector3(0, 30, -60)]]:
		await _clean(o); Gags.I.stacks.clear(); wall.global_position.y = o.y + (2.0 if w[0] == "a wall" else -60.0); var e: Enemy = _foe_at(o, 0, -9, "dummy") if w[0] == "a monster" else null; var out := {}; _spy(out)
		await ticks(3); await _look_at(e.center() if e else o + w[1]); equip(0, ["dodge"], {"spread": 0.0}); P.bot = {KEY_S: true} if "away" in w[0] else {"x": 1}; P._fire(0, Game.powers[0], 0); await ticks(2); var flew: bool = not gone.call(); await _until(gone, 4.0); _unspy()
		check("G5 a Dodgeball comes back from %s (%d caught%s)" % [w[0], got.call(), ", %d hits" % out.get("n", 0) if e else ""], flew and got.call() == 1 and (e == null or out.get("n", 0) >= 1))
	wall.queue_free()

func s_gags10() -> void:
	## A Microwave shoots where the crosshair is, and nothing hangs in the air that should not be seen.
	var o := await _gag_room(); await _clean(o); var hang := {}; var seen := 0
	for id in Mods.order:
		var m := Mods.get_mod(id); if not m.type in [Mods.T.PROJ, Mods.T.STATIC] or m.kind in ["tele", "blink", "wxask"]: continue
		Combat.I.clear(); seen += 1; mine([id], P.center() + Vector3(0, 0.4, -0.5), Vector3.FORWARD); await ticks(3)
		for p in Combat.I.projs: if p.d.v != "none" and p.pose == 0 and p.vel.length() < 0.1: hang[p.d.id] = p.d.v
	await _clean(o); mine(["micro"], P.center(), Vector3.RIGHT); await ticks(20); var box: Array = Combat.I.projs.filter(func(p): return p.d.id == "micro"); check("G5 a Microwave faces the way it shoots", box.size() == 1 and absf(angle_difference(box[0].spin, atan2(-box[0].dirv.x, -box[0].dirv.z))) < 0.05 and absf(box[0].spin) > 1.0)
	check("G5 none of %d modules leaves a shape behind that points nowhere %s" % [seen, hang if hang else ""], hang.is_empty() and seen > 100)
	for w in [["a monster", 9.0, true], ["a monster far away", 13.0, true], ["the ground in front of one", 13.0, false], ["one right in front of you", 1.6, true]]:
		await _clean(o); var e := _foe_at(o, 0, -w[1], "dummy"); var hp := e.hp; await ticks(3); await _look_at(e.center() if w[2] else o + Vector3(0, 0, -7)); equip(0, ["micro"], {"spread": 0.0}); P._fire(0, Game.powers[0], 0); await ticks(2)
		var l := Combat.I.projs.filter(func(p): return p.d.id == "micro"); var u: Vector3 = l[0].dirv if l else Vector3.ZERO; await wait(2.6); check("G5 a Microwave aimed at %s cooks it (%.0f degrees up)" % [w[0], rad_to_deg(asin(u.y))], e.hp < hp)

func s_gags6() -> void:
	## What the modifiers look up when they hit, and the small things you carry.
	var o := await _gag_room(); var off := []; var out := {}
	var deal := func(slots: Array, before: Callable, secs := 0.8, dist := 4.0) -> float:
		await _clean(o); var e := _foe_at(o, 0, -8.0, "dummy"); await wait(0.1); if before.is_valid(): before.call(e)
		out.clear(); _spy(out); seed(7); _fire_at(slots, e, dist); await wait(secs); _unspy(); return out.get(e.eid, 0.0)
	var none := Callable(); var plain: float = await deal.call(["pulse"], none)
	for q in [[["first", "pulse"], 1.8, none], [["exit", "pulse"], 1.0, none], [["slowburn", "pulse"], 1.6, none, 5.0], [["echoes", "pulse"], 1.3, none], [["later", "pulse"], 1.8, none, 1.8], [["sidekick", "pulse"], 1.35, none], [["smalltalk", "pulse"], 1.25, none], [["flash", "pulse"], 2.0, func(_e): P.hp = P.max_hp * 0.3], [["flash", "pulse"], 1.0, none], [["breakfast", "pulse"], 39.0 / 24.0, none], [["breakfast", "pulse"], 1.0, func(_e): P.hp = P.max_hp * 0.3], [["shout", "pulse"], 39.0 / 24.0, none], [["finale", "pulse"], 10.0, none], [["plot", "pulse"], 2.1, none], [["miles", "pulse"], 1.0 + 3.0 / 24.0, none], [["glitter", "pulse"], 29.0 / 24.0, none], [["if_calm", "spark", "pulse"], 1.0, none]]:
		var got: float = await deal.call(q[0], q[2], q[3] if q.size() > 3 else 0.8); if absf(got / plain - q[1]) > 0.09 * q[1] + 0.02: off.append([q[0], snappedf(got / plain, 0.01), q[1]])
	check("G4 the new modifiers do what they say %s" % [off if off else ""], off.is_empty() and plain > 23.0)
	get_parent().to_title(); await wait(0.3)

func s_gags8() -> void:
	var o := await _gag_room(); var out := {}
	await _clean(o); var e := _foe_at(o, 0, -8, "dummy"); out.clear(); _spy(out); for i in 6: _fire_at(["grudge", "spark"], e); await wait(0.3)
	check("G4 a grudge grows (%.0f for six)" % out.get(e.eid, 0.0), out.get(e.eid, 0.0) > 72.0 and out.get(e.eid, 0.0) < 125.0)
	await _clean(o); e = _foe_at(o, 0, -8, "dummy"); out.clear(); for i in 4: mine(["quills"], e.global_position + Vector3(0, 1, 1), Vector3.FORWARD); await wait(0.25)
	check("G4 quills hurt more every time (%.0f for four)" % out.get(e.eid, 0.0), out.get(e.eid, 0.0) > 4.5 * 9.0); _unspy()
	await _clean(o); e = _foe_at(o, 0, -8, "thug", 30.0); var b := _foe_at(o, 4, -8, "dummy"); await wait(0.1); out.clear(); _spy(out); _fire_at(["domino", "boulder" if Mods.db.has("boulder") else "cannon"], e); await wait(0.6); check("G4 what one did not need the next one gets (%.0f)" % out.get(b.eid, 0.0), out.get(b.eid, 0.0) > 30.0); _unspy()
	await _clean(o); e = _foe_at(o, 0, -8, "dummy"); b = _foe_at(o, 2, -8, "dummy"); await wait(0.1); out.clear(); _spy(out); _fire_at(["passon", "pulse"], e); await wait(3.6); check("G4 three seconds later both have it (%.0f and %.0f)" % [out.get(e.eid, 0.0), out.get(b.eid, 0.0)], out.get(b.eid, 0.0) > 8.0); _unspy()
	await _clean(o); e = _foe_at(o, 0, -8, "thug", 5.0); b = _foe_at(o, 6, -8, "dummy"); await wait(0.1); out.clear(); _spy(out); _fire_at(["encore", "pulse"], e); await wait(1.4); check("G4 an encore for the next one (%.0f)" % out.get(b.eid, 0.0), out.get(b.eid, 0.0) > 20.0); _unspy()
	Game.powers[0].set_slots(["super", "spark"]); await _clean(o); P.super_n = 0; P.bot = {"fire0": true}; await wait(1.0); P.bot = {"x": 1}; var n: int = P.super_n; P.god = false; P.hurt(5.0, 0, Vector3.ZERO, null); check("G4 a form builds up (%d) and is gone with a hit" % n, n >= 2 and P.super_n == 0)
	Game.powers[0].set_slots(["if_combo", "pulse"]); Game.combo = 0; await _clean(o); P.bot = {"fire0": true}; await wait(0.4); var quiet: bool = Combat.I.projs.is_empty(); Game.combo = 10; await wait(0.6); check("G4 ten hits, then it goes off and starts over", quiet and Game.combo < 10); P.bot = {"x": 1}
	for id in ["p_rock", "p_wrap"]:
		Game.powers[0].set_slots([id, "spark"]); Game.recompute(); await _clean(o); P.god = false; P.hurt_t = 20.0; P.rock_t = 0.0; P.max_hp = 1000.0; P.hp = 1000.0; await wait(0.1); P.iframe = 0.0; P.hurt(100.0, 0, Vector3.ZERO, null); var lost := 1000.0 - P.hp; check("G4 %s (%.0f of 100)" % [id, lost], absf(lost - (0.0 if id == "p_rock" else 50.0)) < 1.0); await snap()
	Game.practice = false; Game.grown.opinion = 0; Game.learn("opinion", 3); Game.practice = true; out.clear(); await _clean(o); e = _foe_at(o, 0, -8, "dummy"); await wait(0.1); _spy(out); _fire_at(["opinion"], e); await wait(0.4); _unspy(); var grown: float = out.get(e.eid, 0.0); Game.grown.opinion = 0; check("G4 an opinion that has grown (%.0f)" % grown, absf(grown - 65.0) < 2.0)
	var off := []; _spy(out)
	for id in ["train", "piano", "takeover", "moon"]:      # these come down where you aim, and whoever aims at a monster means the monster
		await _clean(o); e = _foe_at(o, 0, -14, "dummy"); b = _foe_at(o, 0, -30, "dummy"); await wait(0.1); out.clear(); mine([id], P.center(), (e.center() - P.center()).normalized()); await wait(2.6 if id == "moon" else 1.8); if out.get(e.eid, 0.0) < 50.0: off.append([id, out.duplicate()])
	_unspy()
	check("G4 what comes from above comes down on whoever you aim at %s" % [off if off else ""], off.is_empty())
	Game.powers[0].set_slots(["wildcard", "pulse"]); var seen := {}; for i in 30: var t := Game.powers[0]; t.reset(); t.wait_cast = 0.0; t.mana = 500.0; seen[str(t.cast()[0])] = true
	check("G4 a Wild Card is something else every time (%d)" % seen.size(), seen.size() > 6)
	for i in 30: mine([["frogs", "crew", "imp", "swords", "disco", "army", "stag", "train", "dragon", "piano", "moon", "takeover", "vending", "micro", "broom"][i % 15]], P.center(), Vector3(randf() - 0.5, 0, -1).normalized()); await wait(0.08)
	await snap(); await wait(1.5); check("G4 all of them at once", true)
	get_parent().to_title(); await wait(0.3)

# ------------------------------------------------------------------ commands
func _bound(k: Dictionary) -> Dictionary:      # what every action is on after these settings were read from a file
	Game._person(JSON.parse_string(JSON.stringify({"settings": {"keys": k}}))); return Game.KEYS.keys().reduce(func(d, id): d[id] = Game.key(id); return d, {})

func s_commkeys() -> void:
	## C was for sprinting before 0.21.0. Nobody may lose a key of their own to the wheel, and no key may do two things.
	var free := func(d: Dictionary) -> bool: return d.values().all(func(k): return d.values().count(k) == 1)
	var d := _bound({}); check("whoever never changed a key: commands on C, sprinting on X", d.comm == KEY_C and d.run == KEY_X and free.call(d))
	for q in [
			["sprinting moved to R", {"run": KEY_R}, KEY_R, KEY_C], ["sprinting moved to R and C taken by the map", {"run": KEY_R, "map": KEY_C}, KEY_R, KEY_X], ["C and M swapped", {"map": KEY_C, "run": KEY_M}, KEY_M, KEY_X],
			["something else on X", {"map": KEY_X}, KEY_C, 0], ["X and C both taken", {"map": KEY_X, "use": KEY_C, "run": KEY_F}, KEY_F, 0], ["sprinting put on C by hand", {"run": KEY_C}, KEY_C, KEY_X], ["sprinting on X already", {"run": KEY_X}, KEY_X, KEY_C],
			["X and the next spare key taken", {"map": KEY_X, "use": KEY_V}, KEY_C, 0]]:
		d = _bound(q[1]); var same: bool = q[1].keys().all(func(id): return d[id] == q[1][id]); check("%s: theirs stay (%s), sprinting where it was (%s), commands on %s" % [q[0], q[1].keys(), OS.get_keycode_string(d.run), OS.get_keycode_string(d.comm)], same and d.run == q[2] and (q[3] == 0 or d.comm == q[3]) and free.call(d))
		check("  the same after another start", _bound(Game.settings.keys.duplicate()) == d)
	Game.settings.keys = {"map": KEY_X}; Game._fit_keys(); var c := Game.key("comm"); Game.save(); Game.settings.keys = {}; Game.load_save(); check("and in the save of a world", Game.key("map") == KEY_X and Game.key("run") == KEY_C and Game.key("comm") == c)
	Game.ui.menu._usual(); d = _bound(Game.settings.keys); check("back to the usual keys", d.comm == KEY_C and d.run == KEY_X and free.call(d)); Game.rebind("comm", KEY_X); check("taking a used key still swaps", Game.key("run") == KEY_C and Game.key("comm") == KEY_X); Game.settings.keys = {}; Game.save()

func s_comm() -> void:
	## The wheel of commands: opening it, what it means, who hears it. The friend is made of cardboard and the AI teammate only hears what it is told, it does not do it; tools/test_net.js has a real friend.
	await _perk_stage(); var u: Ui = Game.ui; var w: CommUi = u.comm; var o := open_ground(); go(o.x, o.z); calm(); P.bot = {}; P.god = true; u.allow_pointer_capture = false; u.want_lock = false; u.close_all(); Game.tut["comm"] = true; await wait(0.3); var key := Game.key("comm")
	var press := func(k: int, down: bool): var e := InputEventKey.new(); e.physical_keycode = k as Key; e.pressed = down; Input.parse_input_event(e)
	var push := func(v: Vector2): var e := InputEventMouseMotion.new(); e.relative = v; Input.parse_input_event(e)
	var click := func(down: bool): var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; Input.parse_input_event(e)
	var told := []; Game.toast_added.connect(func(t, _c, _i, s): told.append(t + "/" + s)); var rest := func(): Comm.purse = {}; Comm.read = {}; told.clear()
	check("every command has an icon", Comm.LIST.all(func(q): return Icons.ART.has("c_" + q[0])))
	# nobody there
	Comm._hint_t = -9999; press.call(key, true); await wait(0.1); check("alone there is no empty wheel but a word on what to do (%s)" % [told], not w.on and told.any(func(t): return "Nobody is here" in t and not t.ends_with("/"))); var n := told.size(); press.call(key, false); await wait(0.05); press.call(key, true); await wait(0.05); press.call(key, false); check("  and not twice at once", told.size() == n)
	Pad.I.on = true; check("  a pad only signals then", not w.can_open()); Pad.I.on = false
	# one AI teammate
	Mates.I.call_in(); Mates.I.hurry(); var m := Mates.I.list[0]; m.pname = "Biscuit"; m.set_process(false); m.set_physics_process(false); m.global_position = o + Vector3(3, 0, 2); var said := func() -> Dictionary: return m.orders
	rest.call(); var yaw := P.yaw; var gold := Comm.last; press.call(key, true); await wait(0.3); check("the key opens the wheel with eight", w.on and w.visible and w.l.size() == 8 and gold == ""); press.call(KEY_W, true); var from := P.global_position; push.call(Vector2(0, 60)); await wait(0.4); check("the mouse picks and does not turn me, and I go on walking", Comm.LIST[w.hot()][0] == "rescue" and P.yaw == yaw and P.global_position.distance_to(from) > 1.5); press.call(KEY_W, false)
	push.call(Vector2(0, -120)); await wait(0.05); press.call(key, false); await wait(0.1); check("letting go gives the command, to the AI teammate as well", not w.on and said.call().k == "follow" and said.call().by == Net.my_id); rest.call()
	press.call(key, true); await wait(0.4); press.call(key, false); await wait(0.1); check("without a direction nothing is said", Comm.now.k == "follow" and Comm.purse.is_empty())
	press.call(key, true); await wait(0.08); press.call(KEY_7, true); await wait(0.05); press.call(KEY_7, false); press.call(key, false); await wait(0.1); check("a number picks at once", said.call().k == "free" and not w.on); rest.call()
	m.orders = {}; press.call(key, true); await wait(0.05); press.call(key, false); await wait(0.1); check("a short press says the last one again", said.call().get("k", "") == "free"); rest.call(); m.orders = {}
	press.call(key, true); await wait(0.3); press.call(KEY_ESCAPE, true); await wait(0.05); check("Esc calls it off and does not pause", not w.on and not Game.ui_open and m.orders.is_empty()); press.call(KEY_ESCAPE, false); press.call(key, false); await wait(0.1)
	# the triggers
	u.want_lock = true; u.soft = true; P.fire_t = 9.0; press.call(key, true); await wait(0.3); click.call(true); await wait(0.3); check("a click at nothing fires nothing", P.fire_t > 0.5 and w.on); click.call(false); await wait(0.05); push.call(Vector2(60, 0)); click.call(true); await wait(0.3); check("a click picks, and still fires nothing while it is held", not w.on and said.call().get("k", "") == "goto" and P.fire_t > 0.5); click.call(false); press.call(key, false); await wait(0.1); rest.call()
	click.call(true); await wait(0.5); check("afterwards it fires again", P.fire_t < 0.5); press.call(key, true); await wait(0.9); check("whoever is firing goes on through it", w.on and P.fire_t < 0.6); click.call(false); press.call(key, false); u.want_lock = false; u.soft = false; await wait(0.2)
	# not two wheels, and not in a menu
	press.call(key, true); await wait(0.1); press.call(Game.key("emote"), true); await wait(0.1); check("one wheel at a time", w.on and not u.wheel.on); press.call(Game.key("emote"), false); press.call(key, false); await wait(0.1)
	for q in [["the powers", func(): u.open_build()], ["the map", func(): u.open_map(false)], ["the pause menu", func(): u.open_pause(true)]]: q[1].call(); await wait(0.15); press.call(key, true); await wait(0.15); check("not over %s" % q[0], not w.on and Game.ui_open); press.call(key, false); u.close_all(); await wait(0.15)
	Game.powers[0].set_slots(["spark"]); u.open_build(); await wait(0.3); var b := u.build; b.mouse = b.areas.filter(func(q): return q[1] == "slot" and q[2] == [0, 0])[0][0].get_center(); var ran := P.run; press.call(KEY_X, true); await wait(0.1); press.call(KEY_X, false); check("X still clears a card there, and does not sprint", Game.powers[0].slots.all(func(s): return s == "") and P.run == ran); Game.powers[0].set_slots(["spark"]); u.close_all(); await wait(0.1)
	u.chat.open(); await wait(0.1); press.call(key, true); await wait(0.1); check("not while you write", not w.on); press.call(key, false); u.chat.close(); await wait(0.1)
	press.call(key, true); await wait(0.3); u.open_build(); await wait(0.1); check("a menu closes it", not w.on and RingUi.up == null); press.call(key, false); u.close_all(); await wait(0.2)
	# a pad: the button that signals opens it when it is held
	var but := func(down: bool): var e := InputEventJoypadButton.new(); e.button_index = Pad.R3; e.pressed = down; Input.parse_input_event(e)
	var stick := func(v: float): var e := InputEventJoypadMotion.new(); e.axis = JOY_AXIS_RIGHT_X; e.axis_value = v; Input.parse_input_event(e)
	u.pad.away = false; Game.marks.clear(); Game._mark_t = -9.0; but.call(true); await wait(0.08); but.call(false); await wait(0.1); check("a short press of R3 is the signal it always was", not w.on and Game.marks.has(Net.my_id) and not Game.marks[Net.my_id].has("o")); rest.call(); m.orders = {}
	but.call(true); await wait(0.3); check("held, it opens the wheel", w.on and w.by_pad); yaw = P.yaw; stick.call(1.0); await wait(0.2); check("  the right stick points and does not turn me", Comm.LIST[w.hot()][0] == "goto" and P.yaw == yaw); but.call(false); await wait(0.1); stick.call(0.0); check("  letting go gives the command", said.call().get("k", "") == "goto" and not w.on and RingUi.up == null); check("  and the hints name that button", Game.key_name("comm") == Pad.label(Pad.R3)); press.call(KEY_H, true); await wait(0.05); press.call(KEY_H, false); await wait(0.1)
	await _comm_aim(o); rest.call(); await _comm_heard(o, m, told, rest); rest.call()
	# down
	P.god = false; P.hp = 1.0; P.iframe = 0.0; P.grace = 0.0; P.hurt(1e6, 0, Vector3.ZERO, null); await wait(0.3); m.orders = {}; press.call(key, true); await wait(0.3); check("down, it begins at Help me", P.down and w.on and w.hot() == Comm.RESCUE); press.call(key, false); await wait(0.1); check("  so letting go asks for help", said.call().get("k", "") == "rescue" and said.call().at.distance_to(P.global_position) < 1.0 and Game.marks[Net.my_id].k == "help")
	P._get_up(1.0); P.god = true; Mates.I.clear(); Comm.clear()

func _comm_aim(o: Vector3) -> void:
	## What the crosshair means.
	calm(); P.bot = {}; P.god = true; go(o.x, o.z); P.yaw = 0.0; P.pitch = -0.05; await wait(0.5)
	var face := func(at: Vector3): for i in 3: var d := at - P.cam.global_position; P.yaw = atan2(-d.x, -d.z); P.pitch = atan2(d.y, Vector2(d.x, d.z).length()); await wait(0.1)
	var a := still("thug", o + Vector3(-3.0, 0, -11)); var b := still("thug", o + Vector3(3.0, 0, -11)); await face.call(b.center()); check("the monster under the crosshair", Comm.aim("attack")[1] == b.eid)
	await face.call(a.center() + Vector3(-1.6, 0.6, 0)); check("  else the closest beside it", Comm.look().eid == a.eid); var seen := Comm.look(); await face.call(b.center()); check("  the one from when the wheel opened, wherever you look now", Comm.aim("attack", seen)[1] == a.eid); a.dead = true; check("  unless it has died since", Comm.aim("attack", seen)[1] == b.eid); a.dead = false
	P.yaw += PI; await wait(0.2); check("nobody behind you", Comm.look().eid == 0); var wall := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(16, 8, 0.5); cs.shape = bx; wall.add_child(cs); add_child(wall); wall.global_position = o + Vector3(0, 3, -7); await face.call(b.center()); var c := Comm.look(); check("nor behind a wall", c.eid == 0); check("  you send them in front of it, on the ground %s" % (c.at - o).snapped(Vector3.ONE * 0.1), c.at.z - o.z > -6.6 and c.at.z - o.z < -5.0 and absf(c.at.y - World.I.height(c.at.x, c.at.z)) < 0.3); wall.queue_free(); Enemies.I.clear()
	P.pitch = 1.2; await wait(0.2); c = Comm.look(); check("the sky is no place to go, the ground ahead is", c.at.is_finite() and absf(c.at.y - World.I.ground_ray(c.at, 1.0)) < 0.3 and c.at.distance_to(P.global_position) < Comm.FAR + 1.0); P.pitch = 0.0
	var l := Comm.boss_spot(); check("the closest boss that can be fought is %s" % l[2], l[0].is_finite() and l[2] != ""); for id in BossDB.B: Game.bosses_down[id] = true
	check("  none when all are down", Comm.boss_spot()[0] == Vector3.INF); Game.bosses_down = {}

func _comm_heard(o: Vector3, m: Mate, told: Array, rest: Callable) -> void:
	## A friend and an AI teammate: marks, words, limits, answers, and what a stranger may send.
	var q: Puppet = _pals(1)[0]; Net.peers[90] = {"name": "Mango", "color": 2}; await wait(0.1); told.clear(); m.orders = {}; var e := still("thug", o + Vector3(0, 0, -9)); await wait(0.1)
	Net._run(90, "comm", ["attack", e.global_position, e.eid]); check("a friend's command is read, marked and done (%s)" % [told], told.any(func(t): return "Mango" in t and e.title() in t) and Game.marks[90].o == "attack" and m.orders.k == "attack" and m.orders.eid == e.eid and m.orders.by == 90)
	e.position += Vector3(5, 0, 0); await wait(0.15); check("the mark goes along with the monster", Game.marks[90].at.distance_to(e.global_position) < 0.6); e.dead = true; await wait(0.1); check("  and goes away when it falls", Game.marks.get(90, {"t": 0.0}).t <= 1.0); e.dead = false; Enemies.I.clear()
	Comm.read = {}; told.clear(); for i in 3: Comm.purse = {}; Net._run(90, "comm", ["hold", q.global_position, 0])
	check("the same thing over and over is read once", told.size() == 1 and Game.marks[90].o == "hold"); Comm.purse = {}; Net._run(90, "comm", ["free", Vector3.INF, 0]); check("whoever wants something else takes the mark away", not Game.marks.has(90) and m.orders.k == "free")
	rest.call(); var ok := range(10).filter(func(_i): return Comm.send("follow")).size(); check("a hail of commands is one", ok == 1); await wait(0.4); check("  a moment later they may again", Comm.send("hold", o)); await wait(0.4); Comm.send("free"); await wait(0.4); check("  but not for long", not Comm.send("follow") and m.orders.k == "free"); rest.call()
	var was: Dictionary = m.orders; for junk in [[], ["free"], [3, Vector3.ZERO, 0], ["dance", Vector3.ZERO, 0], ["goto", "x", 0], ["goto", Vector3(NAN, 0, 0), 0], ["goto", Vector3.ZERO, "x"], ["goto", null, 0]]: Net._run(90, "comm", junk)
	Net._run(55, "comm", ["goto", Vector3.ZERO, 0]); check("nonsense and strangers change nothing", m.orders == was); Net._run(90, "comm", ["goto", o, 0, "from a later version"]); check("more than we know of is fine", m.orders.k == "goto"); Net._run(90, "no_such_op", ["x"])
	# the three steps
	rest.call(); Comm.send("goto", o + Vector3(4, 0, 0)); var w: CommUi = Game.ui.comm; await wait(0.1); check("the plate shows the command until it is heard", w.visible and Comm.now.st == "sent" and w._news()); Comm.answer(m, "ack_goto"); await wait(0.05); check("heard", CommUi.says(Comm.now) == "Biscuit: on it" and Game.marks[Net.my_id].st == "ack" and w.visible); Comm.answer(m, "done_attack"); check("  an answer to something else is none", Comm.now.st == "ack"); await wait(CommUi.SHOWN + 0.1); check("  then it makes room", not w.visible)
	Comm.answer(m, "done_goto"); await wait(0.1); check("done", w.visible and CommUi.says(Comm.now) == "Biscuit: done" and Game.marks[Net.my_id].t < 2.6); Comm.purse = {}; Comm.send("boss", o); Comm.answer(m, "cant_boss", ["Not right now"]); check("or why not", CommUi.says(Comm.now) == "Biscuit can't: Not right now" and Game.marks[Net.my_id].st == "cant"); await wait(0.1)
	Game.puppets.erase(90); Net.peers.erase(90); q.queue_free(); Game.marks.clear()

func s_commlook() -> void:
	## Pictures: the wheel as it opens, with something lit up, and while you are down; then the marks, the plate, and the page with the keys. Needs a window; SHOTS=<folder> keeps them in full size.
	await _perk_stage(); var u: Ui = Game.ui; var w: CommUi = u.comm; u.allow_pointer_capture = false; u.want_lock = false; var o := open_ground(); go(o.x, o.z); calm(); P.god = true; P.yaw = 0.0; P.pitch = -0.08; Game.tut["comm"] = true; Weather.I.set_all("clear"); World.I.tod = 0.42; Mates.I.call_in(); Mates.I.hurry(); var m := Mates.I.list[0]; m.pname = "Biscuit"; m.set_physics_process(false); m.global_position = o + Vector3(2.2, 0, -3.0); m.global_position.y = World.I.height(m.position.x, m.position.z); Game.stats.time = 700.0; await wait(4.6)
	var e := still("thug", o + Vector3(-4.0, 0, -13)); var d := e.center() - P.cam.global_position; P.yaw = atan2(-d.x, -d.z); P.pitch = atan2(d.y, Vector2(d.x, d.z).length()) - 0.02; await wait(0.6)
	w.open(); w.t = 1.0; await wait(0.2); await snap(); w.pull = Vector2(60, -60); await wait(0.2); await snap(); w.pick(1); Comm.answer(m, "ack_attack"); await wait(0.4); await snap(); e.hp = 0.0; Enemies.I.clear(); Comm.answer(m, "done_attack"); await wait(0.3); await snap()
	Comm.purse = {}; P.pitch = -0.25; await wait(0.2); Comm.order("goto"); Comm.answer(m, "cant_goto", ["Not right now"]); await wait(0.3); await snap()
	P.god = false; P.hp = 1.0; P.iframe = 0.0; P.grace = 0.0; P.hurt(1e6, 0, Vector3.ZERO, null); await wait(1.2); w.open(); w.t = 1.0; await wait(0.2); await snap(); w.shut(); P._get_up(1.0); P.god = true
	u.open_pause(true); u.menu._side("settings"); u.menu.page = 2; await wait(0.8); await snap(); u.pad.on = true; await wait(0.4); await snap(); u.pad.on = false; u.close_all(); u.want_lock = false
	var was: Vector2i = get_window().size; for q in [[Vector2i(900, 506), 2], [Vector2i(2560, 1440), 2], [Vector2i(1024, 768), 0]]:
		Game.settings.uisize = q[1]; get_window().size = q[0]; u.rescale(); await wait(0.6); w.open(); w.t = 1.0; w.pull = Vector2(-60, 60); await wait(0.2); check("all of the wheel is on the screen at %s (%s)" % [q[0], w.size.round()], w.size.y * 0.47 > RingUi.R + 84.0 and w.size.y * 0.53 > RingUi.R + 84.0); await snap()
		if q[0].x == 900: w.shut(); u.open_pause(true); u.menu._side("settings"); u.menu.page = 2; await wait(0.6); await snap(); u.close_all(); u.want_lock = false
		w.shut()
	Game.settings.uisize = 1; get_window().size = was; u.rescale(); Mates.I.clear()
	for t in Comm.LIST: check("%s fits its place" % Loc.t(t[1]), Kit.width(Loc.t(t[1]), 16, "bold") <= 116.0)
