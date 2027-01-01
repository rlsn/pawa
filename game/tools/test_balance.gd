extends SceneTree
## Holds the balance to what it was tuned for. Wide margins on purpose: this is there to notice a change that tips something over, not to
## nail down numbers. What only shows in a fight is in bot.gd: answers, waves, travel.
##   ./gd.sh --headless -s tools/test_balance.gd
var fails := 0
func check(n: String, ok: bool) -> void: print("  ", "ok   " if ok else "FAIL ", n); fails += 0 if ok else 1
func power(row: Array, over := {}) -> Power: return Power.new(Mods.pot_base(6, 2).merged({"cap": maxi(row.size(), 10)}, true).merged(over, true), row)
func dps(row: Array, over := {}, secs := 20.0, free := true) -> float: return Power._run(power(row, over)._sim(), secs, free).dmg

func party_yield(L) -> void:
	var rng := RandomNumberGenerator.new(); var def := {"gold": 8}; var solo := 0.0
	for n in range(1, 5):
		rng.seed = 48333
		var s: float = L.share(n); var mods := 0; var coins := 0; var kills := 120000
		for id in n:
			var dry := 0.0
			for k in kills:
				var got: Dictionary = L.enemy(rng, def, 0.0, -1, ["spark"], dry, s)
				dry = got.dry
				for it in got.items: if it is String and it.begins_with("m:"): mods += 1
				coins += L.whole(rng, got.gold * s)
		var hp: float = kills * L.crowd(n)
		if n == 1: solo = mods / hp
		check("%d players: modules per damage %.3f of solo, coins %.3f" % [n, mods / hp / solo, coins / hp], absf(mods / hp / solo - 1.0) < 0.05 and absf(coins / hp - 1.0) < 0.01)

func _init() -> void:
	await process_frame
	party_yield(load("res://core/loot.gd"))
	var B = load("res://actors/boss.gd"); var K = load("res://tools/builds.gd"); Mods.get_mod("spark")
	print("mana")
	var held := {}
	for k in K.KIT: for s in 3:
		var st: String = K.Q.keys()[s]; var r: Dictionary = K.on(k[2 + s], Mods.pot_base(k[1], K.Q[st][0])); held[k[0] + " " + st] = r
	var dry := held.keys().filter(func(k): return held[k].keep < 0.55)
	check("every kind of build keeps more than half its strength while the trigger is held %s" % str(dry), dry.is_empty())
	check("and the dear ones spend all that comes back", ["frequency late", "multicast late", "multicast mid", "trigger late"].all(func(k): return held[k].spend > held[k].back * 0.9))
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
	for id in ["drone", "cloud", "nest", "mine", "nado", "plasma"]:      # as many as you can pay for, but mana spent on them buys no more than mana spent on a good shot
		var m := Mods.get_mod(id); var per: float = Power.estimate(power([id]).cast()).dmg / m.mana; check("%s gives %.1f damage for a point of mana, no bargain" % [id, per], per < 5.0)
	var sp := func(n: int, id: String) -> float: var r := []; r.resize(n); r.fill(id); r.append("fire"); return Power.estimate(power(r, {"cap": 26, "mana": 9000}).cast()).dmg
	check("nothing has a ceiling: every further damage bonus counts as much as the one before", range(1, 20).all(func(n): return absf((sp.call(n + 1, "glass") - sp.call(n, "glass")) - (sp.call(1, "glass") - sp.call(0, "glass"))) < 1.0))
	var viral: float = Power.estimate(power(["div10", "omg", "fire"], {"mana": 900}).cast()).dmg / sp.call(1, "omg"); check("Gone Viral in front of Main Character is worth it (x%.1f)" % viral, viral > 15.0)
	var worth := func(id: String) -> float: var m := Mods.get_mod(id); return m.m.dmg / maxf(m.mana, 1.0)
	check("no damage modifier is simply the best buy", worth.call("rage_m") <= worth.call("heavy") + 0.01 and worth.call("dmg") <= worth.call("heavy"))

	var few: float = _rich(K.KIT, "gold", 200); var usual: float = _rich(K.KIT, "gold", 1000); var trainer: float = _rich(K.KIT, "dmg3", 0); var star: float = _rich(K.KIT, "omg", 0)
	check("Pay to Win: little with 200 coins (x%.2f), as good as a Personal Trainer (x%.2f) with the 1000 people have late (x%.2f), no Main Character (x%.2f)" % [few, trainer, usual, star], few < _rich(K.KIT, "dmg2", 0) and usual > trainer * 0.95 and usual < star * 1.1 and _rich(K.KIT, "gold", 99) < 1.01)

	print("one more module")      # a weaker shot may take a little off, because it takes its turn. No rule may take a lot, see weaker.gd
	var W = load("res://tools/weaker.gd"); var rng := RandomNumberGenerator.new(); rng.seed = 1; var ps := range(120).map(func(_i): return W.build(rng)); var was: Array = ps.map(func(q): return q.sustained().dmg)
	for q in [["pulse", true, 0.8, 0.04], ["fire", true, 0.8, 0.04], ["dmg", true, 0.95, 0.03], ["crit", true, 0.95, 0.03], ["dmg", false, 0.95, 0.03], ["x2", false, 0.95, 0.06], ["dup2", false, 0.8, 0.05]]:
		var worse := range(ps.size()).filter(func(i): return W.more(ps[i], q[0], ps[i].slots.filter(func(s): return s != "").size() if q[1] else 0).sustained().dmg < was[i] * q[2]).size(); check("%s at the %s hardly ever costs more than %d%% (%d of %d builds)" % [q[0], "end" if q[1] else "front", roundi((1.0 - q[2]) * 100), worse, ps.size()], worse <= ps.size() * q[3])

	print("modules")
	var weak := []
	for id in Mods.order:
		var m := Mods.get_mod(id); if m.get("hidden", false) or m.type != Mods.T.PROJ or m.get("sig", false) or m.tk != 0 or id in ["tele", "blink", "nuke", "hex"]: continue
		var r := Power._run(power([id])._sim(), 20.0, true); var v: float = maxf(r.dmg, r.pack / 2.5)
		if m.rar >= 1 and v < 30.0 and not m.has("gives"): weak.append([id, int(v)])
	check("no uncommon shot is worthless %s" % str(weak), weak.is_empty())
	# What a shot is worth all by itself goes by how rare it is, alone against one or in a crowd of five, whichever suits it. Fists have to come close and get a third more, and what runs out may be worth twice as much.
	const BAND := [[28.0, 105.0], [60.0, 180.0], [110.0, 260.0], [185.0, 420.0], [340.0, 700.0]]; var off := []; var mid := [[], [], [], [], []]
	for id in Mods.order:
		var m := Mods.get_mod(id); if m.get("hidden", false) or m.type != Mods.T.PROJ or m.get("sig", false) or m.tk != 0 or id in ["tele", "blink", "marker", "hex", "once"]: continue      # not there for the damage, or only once
		var r := Power._run(Power.new(Mods.starter_potential(Mods.LATENT).merged({"cap": 10, "mana": 400.0, "regen": 100.0}, true), [id])._sim(), 20.0, true)
		var v: float = maxf(r.dmg, r.pack / 2.5); mid[m.rar].append(v); if v < BAND[m.rar][0] or v > BAND[m.rar][1] * (1.36 if Mods.melee(m) else 1.0) * (2.25 if m.has("uses") else 1.0): off.append([id, m.rar, int(v)])
	for l in mid: l.sort()
	var ranks := mid.map(func(l): return int(l[l.size() / 2])); print("  damage per second in the middle of each rarity: ", ranks)
	check("the damage of every shot fits how rare it is %s" % str(off), off.is_empty()); check("and every rarity hits harder than the one before", range(1, 5).all(func(i): return ranks[i] > ranks[i - 1] * 1.25))

	print("bosses")
	var E := EnemyDB.E; var bad := []
	for id in B.INFO.keys().filter(func(q): return q != Geo.DAIS.boss):      # she calls nobody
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
	check("each boss is tougher than the one two before it, and never five times as tough as the last", range(2, 11).all(func(i): return hs[i] > hs[i - 2]) and range(1, 11).all(func(i): return hs[i] < hs[i - 1] * 2.6))
	var F := Floors; F.clear(); var secs := func(a): return B.health(a.boss) / (F.build(Geo.boss_level(a.boss)) * F.LANDS)
	var last: Array = (Geo.ARENAS + Geo.HIDDEN + [Geo.DAIS]).map(secs); check("a good build needs 200 seconds for every boss, whatever the level %s" % str(last.map(roundi)), last.all(func(q): return absf(q - 200.0) < 0.1))
	check("the hidden three are at level 13 and the last one at 15", Geo.HIDDEN.all(func(h): return Geo.boss_level(h.boss) == 12) and Geo.boss_level("claude") == 14)
	var runs := [[3, 632], [4, 1414], [4, 1732], [5, 2449], [6, 1414], [6, 4472], [7, 2646], [7, 10000], [8, 4183], [8, 15000], [9, 20000], [9, 22361], [11, 24495]]; var miss := 0.0; for q in runs: miss += pow(log(F.build(q[0] - 1.0) / q[1]), 2.0)
	miss = exp(sqrt(miss / runs.size())); check("the line of what builds do goes through what people measured (x%.2f off, usually)" % miss, miss < 1.7)
	var start: int = Geo.LEVEL.find(0); var full: float = F.lasts(F.COMMON)
	var first_hp := 0.65 * 0.5  # half of the 0.20.3 multiplier
	check("only Mellow Springs monsters have half their 0.20.3 health", start == Geo.B.PLAINS and range(Geo.LEVEL.size()).all(func(b): return is_equal_approx(F.monster_hp(b), full * (first_hp if b == start else 1.0))))
	F.wave = 1; check("the first endless wave keeps full health even in the starting region", F.monster_hp(start) == full); F.clear()
	for l in Geo.MAIN + 1:      # everybody who lives there, as often as they turn up
		var b: int = Geo.LEVEL.find(l); var rng2 := RandomNumberGenerator.new(); rng2.seed = l; var sum := 0.0; var lv: float = (l if l < 11 else 12) * 0.97 + 0.2; if l == 11: b = Geo.B.CLOUD
		for i in 3000: sum += F.monster_hp(b) * F.ramp(F.place(lv)) * _part(EnemyDB.pick(rng2, b), b)
		var t: float = sum / 3000.0 / (F.build(F.place(lv)) * F.LANDS); check("level %d: a monster lasts %.1f s on average, elites %s" % [l + 1 if l < 11 else 13, t, [1, 2, 3].map(func(r): return snappedf(t * EnemyDB.TIER[r].hp, 0.1))], absf(t - 6.0 * (first_hp if l == 0 else 1.0)) < 0.35)
	var shots := {}; for l in [0, 5, 10]: shots[l] = [B.HURT, 14.0, 22.0, 24.0, 30.0].map(func(d): return ceili((1.0 + (F.BODY + F.FOUND) * l) / (d / 100.0 * F.blow(l)) - 0.001))
	check("a boss kills in two to eight hits, on every level alike %s" % str(shots), shots.values().all(func(q): return q == shots[0] and q.min() >= 2 and q.max() <= 8))
	var least := 9e9; var worst := 0.0
	for t in EnemyDB.E: for d in EnemyDB.E[t].decks: if not d.is_empty():
		var tree: Array = Power.new(Mods.pot_base(6, 2).merged({"cap": d.size(), "always": "", "affix": {}, "casts": 1}, true), d).cast(); if tree.is_empty(): continue
		var v: float = B.peak(tree); v *= F.hit(v); least = minf(least, v); worst = maxf(worst, v)
	check("and so does everything a monster carries (%.1f to %.1f of 100)" % [least, worst], least >= 12.49 and worst <= 50.01 and load("res://actors/tricks.gd").SHOT >= 12.5)
	var pace := range(16).map(func(l): return F.rush(l)); check("attacks come sooner with every level, less and less so, and no sooner than in the city", range(1, 11).all(func(l): return pace[l] > pace[l - 1]) and range(2, 11).all(func(l): return pace[l] - pace[l - 1] < pace[l - 1] - pace[l - 2]) and pace[15] == 1.0)
	# ---- the worlds after the lift
	for k in [1, 2, 5]:
		F.plus = k; var l0: float = 10.0 * k; check("NG+%d: from level %d, THE ALGORITHM at %d, then %d and %d" % [k, l0 + 1, l0 + 11, l0 + 13, l0 + 15], range(11).all(func(l): return F.lv(Geo.ARENAS[l].b) == l0 + l) and Geo.boss_level("algorithm") == l0 + 10 and Geo.HIDDEN.all(func(h): return Geo.boss_level(h.boss) == l0 + 12) and Geo.boss_level("claude") == l0 + 14)
		check("  the starting region keeps full health in NG+%d" % k, F.monster_hp(start) == full)
		print("    bosses: ", (Geo.ARENAS + [Geo.HIDDEN[0], Geo.DAIS]).map(func(a): return String.num_scientific(B.health(a.boss))), "  loot like level ", range(11).map(func(l): return F.pay(Geo.LEVEL.find(l))), "  strength ", range(11).map(func(l): return F.strength(l0 + l)))
		var all: Array = (Geo.ARENAS + Geo.HIDDEN + [Geo.DAIS]).map(secs); check("  200 seconds for a build that has kept up", all.all(func(q): return absf(q - 200.0) < 0.1))
		var line := range(11).map(func(l): return B.health(Geo.ARENAS[l].boss)); check("  a quarter more health with every level", range(1, 11).all(func(l): return absf(line[l] / line[l - 1] - 1.25) < 0.001) and (k > 1 or is_equal_approx(line[0], hs[10])))
		var part := 0.0; var rng3 := RandomNumberGenerator.new(); rng3.seed = k; for i in 3000: part += _part(EnemyDB.pick(rng3, Geo.B.PLAINS), Geo.B.PLAINS)
		check("  its monsters are what they always were next to each other, and as strong as their region (%.2f)" % F.place(F.at(Geo.B.PLAINS) + 0.2), absf(part / 3000.0 - 1.0) < 0.06 and absf(F.place(F.at(Geo.B.CITY) + 1.2 + 0.2) - l0 - 10.0) < 0.05)
		var kills := [B.HURT, 14.0, 22.0, 24.0, 30.0].map(func(d): return ceili((1.0 + (F.BODY + F.FOUND) * l0) / (d / 100.0 * F.blow(l0)) - 0.001)); check("  and two to eight hits kill %s" % str(kills), kills.min() >= 2 and kills.max() <= 8)
		var pay := range(41).map(func(i): return F.far(l0 + i * 0.25)); check("  loot goes on without a jump", range(1, 41).all(func(i): return pay[i] > pay[i - 1] and is_finite(pay[i])) and (k > 1 or pay[0] == 10.0))
	F.plus = 99; check("the hundredth world still has numbers", is_finite(B.health("claude") * 1e6) and F.pay(Geo.B.CITY) > 0); F.plus = 0
	F.put([26, [], ""])
	var steps := range(1, 400).map(func(i): return B.health("hoa", i * 0.1) / B.health("hoa", (i - 1) * 0.1)); check("and there is no jump on the way up, nor where the map ends (x%.2f at most)" % steps.max(), steps.min() > 1.0 and steps.max() < 1.12); F.clear()
	var foe = B.new(); foe.boss = true; check("every player more adds what one alone has to beat", range(1, 7).all(func(k): return is_equal_approx(foe.crowd(k), k))); foe.root.free(); foe.free()
	var moved := []; for sd in [5, 6, 77]: Geo.shuffle(sd); moved.append(Geo.ARENAS.map(func(a): return B.health(a.boss)))
	var far: Array = Geo.HIDDEN.map(func(h): return B.health(h.boss)); Geo.shuffle(0); check("on a random map the level says how much health a boss has, whoever it is", moved.all(func(l): return range(11).all(func(i): return absf(l[i] - hs[i]) < 1.0)) and far == Geo.HIDDEN.map(func(h): return B.health(h.boss)))
	var kit := []      # what these kits do next to the line of good builds. They are one hand each, without what bosses build into them, so late ones are well below it
	for q in [["early", 0], ["mid", 5], ["late", 10]]:      # two hands and the usual perks and crits: twice one power early, four times in the middle, six times late
		var many: float = [2.0, 4.0, 6.0][["early", "mid", "late"].find(q[0])]; var ts := []
		for k in held: if k.ends_with(q[0]): ts.append(held[k].held * many / F.build(q[1]))
		ts.sort(); kit.append(ts[5]); print("  %s, share of the damage that the line of builds expects: %s" % [q[0], ts.map(func(x): return snappedf(x, 0.01))])
	check("whoever has only just begun is up to the first boss (%.2f of what it expects)" % kit[0], kit[0] > 1.0)

	print("joining late")      # who comes to friends on the map when five bosses are down gets what it takes to be of use there, see core/loot.gd catch_up
	var late := _late(5, 5, 250); check("a friend who joins at the sixth boss does a quarter of the damage or more (%d%%, %d%% with the starters alone)" % [roundi(late[0] * 100), roundi(late[1] * 100)], late[0] >= 0.25 and late[1] < 0.2)
	# Before the game cuts it down, a build is luck: over 84 runs it did 85% of the friend's at the median, but the median of five runs is anywhere from 50 to 160%. So this only finds a kit that is far too rich. The next one is the promise.
	check("and what they build is no better than luck can make it (%d%% of the friend's before the limit, at the median)" % [roundi(late[2] * 100)], late[2] < 2.0)
	check("and never more than four fifths of theirs (at most %d%%)" % [roundi(late[3] * 100)], late[3] <= root.get_node("Game").LATE_CAP + 0.001)
	print("failures: %d" % fails); quit(1 if fails else 0)

func _part(t: String, b: int) -> float: return EnemyDB.E[t].hp / EnemyDB.mean("hp", b)

func _late(runs: int, lv: int, evals: int) -> Array:
	## The median share of all the damage of someone who joins a friend with lv bosses down, with the kit and without, how much of the friend's their build would do, and the most of it the game lets them do: [kit, starters, of the friend's, most].
	## The friend plays as tools/balance.gd does, and both put together their powers as well as a good player, in so many tries.
	var Bal = load("res://tools/balance.gd"); var L = load("res://core/loot.gd"); var T = load("res://tools/tuner.gd").new(); T.rng.seed = 5; var rng: RandomNumberGenerator = T.rng; var kit := []; var bare := []; var vs := []; var most := 0.0
	for run in runs:
		var inv := {}; var pots := []; var gold := 0; var dry := 0.0; var mult := [1.0, 0.0]; var perks := [2.0, 1.33, 1.5, 1.0, 1.2]; var ps: Array = Power.starters(rng); var st := ps.map(func(p): return p.pot)
		for p in ps: for s in p.slots: if s != "": inv[s] = inv.get(s, 0) + 1
		for l in lv:
			var b: int = Geo.LEVEL.find(l); var el := l * 0.97 + 0.3
			for k in Bal.KILLS:
				var ty := EnemyDB.pick(rng, b); var e := rng.randi() % 4 if rng.randf() < (0.25 if k % 6 == 0 else 0.05 + 0.018 * el) else -1; var d: Dictionary = L.enemy(rng, EnemyDB.E[ty], el, e, EnemyDB.build_deck(rng, ty, el, e), dry)
				dry = 0.0 if d.module else dry + L.worth(EnemyDB.E[ty]); gold += L.whole(rng, d.gold); for it in d.items: _give(it, inv, pots)
			for kind in [2, 1, 0]: for i in Bal.CHESTS[l][kind]:
				var cost := int([25, 70, 160][kind] * (1.0 + 0.22 * l)); if gold < cost or rng.randf() < 0.35: continue
				gold -= cost; for it in L.chest(rng, kind, el, 0.0): _give(it, inv, pots)
			var shelf: Array = L.shelf(rng, l, 0.0); shelf.reverse()
			for it in shelf:
				var cost: int = [40, 80, 160, 300, 550][it.pot.rar] if it is Dictionary else (Mods.RARITY_PRICE[Mods.get_mod(it.substr(2)).rar] if it.begins_with("m:") else 99999)
				if gold >= cost: gold -= cost; _give(it, inv, pots)
			pots.sort_custom(func(x, y): return x.rar * 10 + x.cap > y.rar * 10 + y.cap); if pots.size() > 14: pots.resize(14)
			if l == lv / 2: T.mult = mult[0]; T.purse = gold; ps = T.build(ps, inv, pots + st, evals, mult[1])[1]
			var types: Array = Geo.ARENAS.filter(func(a): return a.b == b); for it in L.boss(rng, types[0].boss, l, true).items: _give(it, inv, pots)
			gold += L.bounty(l); _perk(rng, perks, mult)
		T.mult = mult[0]; T.purse = gold; var host: float = T.build(ps, inv, pots + st, evals, mult[1])[0]
		var js: Array = Power.starters(rng); var mine := js.map(func(p): return p.pot); var jinv := {}; for p in js: for s in p.slots: if s != "": jinv[s] = jinv.get(s, 0) + 1
		T.mult = 1.0; T.purse = 0; var was: float = T.build(js, jinv, mine, evals, 0.0)[0]
		var got: Dictionary = L.catch_up(rng, lv, lv, root.get_node("Game").BAG); for it in got.items: _give(it, jinv, mine)
		var jm := [1.0, 0.0]; var jp := [2.0, 1.33, 1.5, 1.0, 1.2]; for i in got.perks: _perk(rng, jp, jm)
		T.mult = jm[0]; T.purse = got.gold; var now: float = T.build(js, jinv, mine, evals, jm[1])[0]
		var held := minf(now, root.get_node("Game").LATE_CAP * host); most = maxf(most, held / host)      # what the game lets them do with it, see Game._late_cap
		vs.append(now / host); kit.append(held / (held + host)); bare.append(was / (was + host)); print("  run %d: the friend %.0f, who joins %.0f with the kit (%.0f as built) and %.0f without" % [run, host, held, now, was])
	kit.sort(); bare.sort(); vs.sort(); return [kit[runs / 2], bare[runs / 2], vs[runs / 2], most]

func _give(it, inv: Dictionary, pots: Array) -> void:
	if it is Dictionary: pots.append(it.pot)
	elif it.begins_with("m:"): inv[it.substr(2)] = inv.get(it.substr(2), 0) + 1

func _perk(rng: RandomNumberGenerator, left: Array, m: Array) -> void:
	## One of three perks after every boss; five of them make you hit harder, as in tools/balance.gd. m: [damage, crit chance]
	if not left.is_empty() and rng.randf() < 1.0 - pow(1.0 - left.size() / 48.0, 3.0): var pk: float = left.pop_at(rng.randi() % left.size()); m[0] *= pk; m[1] += 0.15 if pk == 1.0 else 0.0

func _rich(kit: Array, id: String, coins: int) -> float:
	## How many times as strong the late builds get with this module in front, on average, for somebody with that many coins.
	var n := 0.0
	for k in kit: var o := power(k[4]); var q := power([id] + k[4]); q.boost = {"dm": 1.0, "crit": 0.0, "gold": coins}; n += Power._run(q._sim(), 20.0, false).dmg / Power._run(o._sim(), 20.0, false).dmg
	return n / kit.size()

func _filled(t: float, n: int) -> float:
	var p := power(["spark"], {"mana": 1000, "regen": 10}); p.mana = 0.0; p.idle = 0.0
	for i in n: p.tick(t / n)
	return p.mana
