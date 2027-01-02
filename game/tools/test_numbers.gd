extends SceneTree
## Rules about numbers that hold whatever anything is tuned to: how mana comes back, which level a boss has, whom it calls. How hard or how strong
## something is does not belong here, that is for playing and for tools/builds.gd and tools/balance.gd.
##   ./gd.sh --headless -s tools/test_numbers.gd
var fails := 0
func check(n: String, ok: bool) -> void: print("  ", "ok   " if ok else "FAIL ", n); fails += 0 if ok else 1
func power(row: Array, over := {}) -> Power: return Power.new(Mods.pot_base(6, 2).merged({"cap": maxi(row.size(), 10)}, true).merged(over, true), row)

func _init() -> void:
	await process_frame; var B = load("res://actors/boss.gd"); Mods.get_mod("spark")
	print("mana")
	var p := power(["spark"], {"mana": 1000, "regen": 10}); p.mana = 0.0; p.idle = 0.0; for i in 60: p.tick(1.0 / 60.0)
	var busy := p.mana; for i in 60: p.tick(1.0 / 60.0)
	check("a power left alone gets its mana back twice as fast (%.0f, then %.0f a second)" % [busy, p.mana - busy], absf(busy - 10.0) < 0.5 and absf(p.mana - busy - 20.0) < 0.5)
	p.cast(); var m0 := p.mana; p.tick(0.5); check("until you use it again", absf(p.mana - m0 - 5.0) < 0.1)
	check("one long step is as good as many short ones", absf(_filled(3.0, 1) - _filled(3.0, 180)) < 0.3)
	var sp := func(n: int, id: String) -> float: var r := []; r.resize(n); r.fill(id); r.append("fire"); return Power.estimate(power(r, {"cap": 26, "mana": 9000}).cast()).dmg
	check("nothing has a ceiling: every further damage bonus counts as much as the one before", range(1, 20).all(func(n): return absf((sp.call(n + 1, "glass") - sp.call(n, "glass")) - (sp.call(1, "glass") - sp.call(0, "glass"))) < 1.0))

	print("bosses")
	var E := EnemyDB.E; var bad := []
	for id in B.INFO.keys().filter(func(q): return q != Geo.DAIS.boss and not Geo.GUEST.has(q)):      # she calls nobody, and a duel is a duel
		if not B.CREW.has(id) or B.CREW[id].size() != B.WAVES: bad.append(id); continue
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
	var airs := {}; for id in B.COUNTER: if B.COUNTER[id].has("air") and not Geo.GUEST.has(id): airs[B.COUNTER[id].air] = true
	check("each has an answer of its own to flying (%d)" % airs.size(), airs.size() == B.COUNTER.size() - Geo.GUEST.size() - 1); check("and so has every guest", Geo.GUEST.keys().all(func(q): return B.COUNTER[q].has("air") or q == "mimi") and B.crew_for("lucia", 1, 4, 0, false).is_empty())
	var F := Floors; F.clear()
	check("the hidden three are at level 13 and the last one at 15", Geo.HIDDEN.all(func(h): return Geo.boss_level(h.boss) == 12) and Geo.boss_level("claude") == 14)
	var start: int = Geo.LEVEL.find(0); var full: float = F.lasts(F.COMMON)
	var first_hp := 0.65 * 0.5      # half of the 0.20.3 multiplier
	check("only Mellow Springs monsters have half their 0.20.3 health", start == Geo.B.PLAINS and range(Geo.LEVEL.size()).all(func(b): return is_equal_approx(F.monster_hp(b), full * (first_hp if b == start else 1.0))))
	F.wave = 1; check("the first endless wave keeps full health even in the starting region", F.monster_hp(start) == full); F.clear()
	# ---- the worlds after the lift
	for k in [1, 2, 5]:
		F.plus = k; var l0: float = 10.0 * k; check("NG+%d: from level %d, THE ALGORITHM at %d, then %d and %d" % [k, l0 + 1, l0 + 11, l0 + 13, l0 + 15], range(11).all(func(l): return F.lv(Geo.ARENAS[l].b) == l0 + l) and Geo.boss_level("algorithm") == l0 + 10 and Geo.HIDDEN.all(func(h): return Geo.boss_level(h.boss) == l0 + 12) and Geo.boss_level("claude") == l0 + 14)
		check("  the starting region keeps full health in NG+%d" % k, F.monster_hp(start) == full)
		var pay := range(41).map(func(i): return F.far(l0 + i * 0.25)); check("  loot goes on without a jump", range(1, 41).all(func(i): return pay[i] > pay[i - 1] and is_finite(pay[i])) and (k > 1 or pay[0] == 10.0))
	F.plus = 99; check("the hundredth world still has numbers", is_finite(B.health("claude") * 1e6) and F.pay(Geo.B.CITY) > 0); F.plus = 0
	var foe = B.new(); foe.boss = true; check("every player more adds what one alone has to beat", range(1, 7).all(func(k): return is_equal_approx(foe.crowd(k), k))); foe.boss = false; check("for everybody else one player more is worth 60%% (%.1f for two)" % foe.crowd(2), range(1, 7).all(func(k): return is_equal_approx(foe.crowd(k), 0.4 + 0.6 * k))); foe.root.free(); foe.free()
	check("a common monster lasts half as long as it did: three seconds of fire", F.COMMON == 3.0)
	check("everybody of the cast has two halves with six attacks each", Geo.GUEST.keys().all(func(q): return B.ACTS[q].size() == 2 and B.ACTS[q].all(func(l): return l.size() >= 6)))
	var hs: Array = Geo.ARENAS.map(func(a): return B.health(a.boss)); var moved := []; for sd in [5, 6, 77]: Geo.shuffle(sd); moved.append(Geo.ARENAS.map(func(a): return B.health(a.boss)))
	var far: Array = Geo.HIDDEN.map(func(h): return B.health(h.boss)); Geo.shuffle(0); check("on a random map the level says how much health a boss has, whoever it is", moved.all(func(l): return range(11).all(func(i): return absf(l[i] - hs[i]) < 1.0)) and far == Geo.HIDDEN.map(func(h): return B.health(h.boss)))
	print("failures: %d" % fails); quit(1 if fails else 0)

func _filled(t: float, n: int) -> float:
	var p := power(["spark"], {"mana": 1000, "regen": 10}); p.mana = 0.0; p.idle = 0.0
	for i in n: p.tick(t / n)
	return p.mana
