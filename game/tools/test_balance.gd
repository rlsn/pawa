extends SceneTree
## Holds the balance to what it was tuned for. Wide margins on purpose: this is there to notice a change that tips something over, not to
## nail down numbers. What only shows in a fight is in bot.gd: answers, waves, travel.
##   ./gd.sh --headless -s tools/test_balance.gd
var fails := 0
func check(n: String, ok: bool) -> void: print("  ", "ok   " if ok else "FAIL ", n); fails += 0 if ok else 1
func power(row: Array, over := {}) -> Power: return Power.new(Mods.pot_base(6, 2).merged({"cap": maxi(row.size(), 10)}, true).merged(over, true), row)
func dps(row: Array, over := {}, secs := 20.0, free := true) -> float: return Power._run(power(row, over)._sim(), secs, free).dmg

func _init() -> void:
	await process_frame
	var B = load("res://actors/boss.gd"); var K = load("res://tools/builds.gd"); Mods.get_mod("spark")
	print("mana")
	var held := {}
	for k in K.KIT: for s in 3:
		var st: String = K.Q.keys()[s]; var r: Dictionary = K.on(k[2 + s], Mods.pot_base(k[1], K.Q[st][0])); held[k[0] + " " + st] = r
	var dry := held.keys().filter(func(k): return held[k].keep < 0.55)
	check("every kind of build keeps more than half its strength while the trigger is held %s" % str(dry), dry.is_empty())
	check("and the dear ones still have to stop now and then", ["frequency late", "multicast late", "multicast mid"].all(func(k): return held[k].keep < 0.95))
	for st in ["mid", "late"]:
		var cheap: float = held["frequency " + st].held; var better := held.keys().filter(func(k): return k.ends_with(st) and maxf(held[k].held, held[k].pack * 0.5) > cheap)
		check("%s: small and cheap is not the best there is (%d of 10 beat it)" % [st, better.size()], better.size() >= 3)
	var p := power(["spark"], {"mana": 1000, "regen": 10}); p.mana = 0.0; p.idle = 0.0; for i in 60: p.tick(1.0 / 60.0)
	var busy := p.mana; for i in 60: p.tick(1.0 / 60.0)
	check("a power left alone gets its mana back twice as fast (%.0f, then %.0f a second)" % [busy, p.mana - busy], absf(busy - 10.0) < 0.5 and absf(p.mana - busy - 20.0) < 0.5)
	p.cast(); var m0 := p.mana; p.tick(0.5); check("until you use it again", absf(p.mana - m0 - 5.0) < 0.1)
	check("one long step is as good as many short ones", absf(_filled(3.0, 1) - _filled(3.0, 180)) < 0.3)
	check("nothing runs for free for ever: ten times the cost of a big build is not covered", Power._run(power(["x8", "pulse", "fire", "pulse", "fire", "pulse", "fire", "pulse", "fire"])._sim(), 60.0, false).lasts < 20.0)

	print("stacking")
	var one := dps(["bylaw", "pulse"]); var two := dps(["bylaw", "bylaw", "pulse"]); var three := dps(["bylaw", "bylaw", "bylaw", "pulse"])
	check("gnomes inside gnomes do not multiply (%.0f, %.0f, %.0f)" % [one, two, three], two < one * 1.5 and three < one * 1.5)
	var g := func(id: String) -> float: return dps(["dmg3", id]) / dps([id])
	for id in ["drone", "plasma", "nado", "hole"]: var x: float = g.call(id); check("added damage on %s stays within reason (x%.1f)" % [id, x], x < 5.0)
	check("a drone every moment is not better than a few of them (%.1f)" % (dps(["drone"], {"rech": 0.1, "delay": 0.05}) / dps(["drone"], {"rech": 1.5})), dps(["drone"], {"rech": 0.1, "delay": 0.05}) < dps(["drone"], {"rech": 1.5}) * 1.6)
	check("no lifetime trick on what stands around", absf(dps(["long", "long", "long", "long", "nado"]) - dps(["long", "long", "nado"])) < dps(["long", "long", "nado"]) * 0.25)
	var worth := func(id: String) -> float: var m := Mods.get_mod(id); return m.m.dmg / maxf(m.mana, 1.0)
	check("no damage modifier is simply the best buy", worth.call("rage_m") <= worth.call("heavy") + 0.01 and worth.call("dmg") <= worth.call("heavy"))

	print("modules")
	var weak := []; var wild := []
	for id in Mods.order:
		var m := Mods.get_mod(id); if m.get("hidden", false) or m.type != Mods.T.PROJ or m.get("sig", false) or m.tk != 0 or id in ["tele", "blink", "nuke"]: continue
		var r := Power._run(power([id])._sim(), 20.0, true); var v: float = maxf(r.dmg, r.pack / 2.5)
		if m.rar >= 1 and v < 30.0: weak.append([id, int(v)])
		if v > 330.0: wild.append([id, int(v)])
	check("no uncommon shot is worthless %s" % str(weak), weak.is_empty()); check("and none stands far above the rest %s" % str(wild), wild.is_empty())

	print("bosses")
	var f := func(rate: float) -> float:      # seconds a boss lasts against damage worth this share of its health a second, if nothing else held it up
		var h := 0.0; var left := 1.0; var t := 0.0
		while left > 0.0 and t < 600.0: left -= B.dulled(h, rate / 20.0); h = (h + rate / 20.0) * exp(-0.05 / B.HEAT_T); t += 0.05
		return t
	print("  seconds against 2, 5, 10, 100, 1000 %% a second: ", [0.02, 0.05, 0.1, 1.0, 10.0].map(func(r): return snappedf(f.call(r), 0.1)))
	check("normal damage counts in full", f.call(0.02) < 51.0); check("ten times the damage still wins sooner", f.call(0.1) < f.call(0.03) and f.call(1.0) < f.call(0.1) * 0.6)
	check("a single blow never does it", B.dulled(0.0, 1.0) < 0.6); check("many small hits are as good as a big one", absf(range(100).reduce(func(a, i): return a + B.dulled(i * 0.01, 0.01), 0.0) - B.dulled(0.0, 1.0)) < 0.001)
	var E := EnemyDB.E; var bad := []
	for id in B.INFO:
		if not B.CREW.has(id) or B.CREW[id].size() != B.WAVES.size(): bad.append(id); continue
		if not B.COUNTER.has(id): bad.append(id + " counter")
		var sets := {}
		for w in B.CREW[id]: sets[str(w)] = true; for x in w: if not E.has(x.trim_suffix("!")): bad.append([id, x])
		if sets.size() != 3: bad.append(id + " repeats")
		for k in 3:
			if B.crew_for(id, k, 1, 0, false).size() > B.ROOM: bad.append("%s solo" % id)
			if B.crew_for(id, k, 6, 0, false).size() <= B.crew_for(id, k, 1, 0, false).size(): bad.append("%s six" % id)
			if B.crew_for(id, k, 1, 0, true).size() >= maxi(B.crew_for(id, k, 1, 0, false).size(), 2): bad.append("%s hurt" % id)
			if not B.crew_for(id, k, 1, B.ROOM, false).is_empty(): bad.append("%s full" % id)
	check("every boss has three different waves, more of them for a team, fewer for whoever is nearly beaten %s" % str(bad), bad.is_empty())
	var airs := {}; for id in B.COUNTER: if B.COUNTER[id].has("air"): airs[B.COUNTER[id].air] = true
	check("each has an answer of its own to flying (%d)" % airs.size(), airs.size() == B.COUNTER.size() - 1)
	print("  health by level: ", Geo.ARENAS.map(func(a): return B.health(a.boss))); var hs: Array = Geo.ARENAS.map(func(a): return B.health(a.boss))
	check("each boss is tougher than the one two before it, and never five times as tough as the last", range(2, 11).all(func(i): return hs[i] > hs[i - 2]) and range(1, 11).all(func(i): return hs[i] < hs[i - 1] * 2.5))
	for q in [["early", 0, 12.0, 120.0], ["mid", 5, 20.0, 260.0], ["late", 10, 40.0, 420.0]]:      # two hands and the usual perks and crits: twice one power early, four times in the middle, six times late
		var many: float = [2.0, 4.0, 6.0][["early", "mid", "late"].find(q[0])]; var ts := []
		for k in held: if k.ends_with(q[0]): ts.append(B.health(Geo.ARENAS[q[1]].boss) / (held[k].held * many))
		ts.sort(); print("  %s, seconds to beat the boss: %s" % [q[0], ts.map(func(x): return int(x))]); check("%s: the usual build takes a while, but not for ever (%d s)" % [q[0], ts[5]], ts[5] > q[2] and ts[5] < q[3])
	print("failures: %d" % fails); quit(1 if fails else 0)

func _filled(t: float, n: int) -> float:
	var p := power(["spark"], {"mana": 1000, "regen": 10}); p.mana = 0.0; p.idle = 0.0
	for i in n: p.tick(t / n)
	return p.mana
