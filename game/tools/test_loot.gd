extends SceneTree
## Plays many hours of loot and checks it stays rare, fair and never empty-handed.
##   ./gd.sh --headless -s tools/test_loot.gd
var fails := 0
func check(n: String, ok: bool) -> void: print("  ", "ok   " if ok else "FAIL ", n); fails += 0 if ok else 1

func party_loot(L) -> void:
	var def := {"gold": 8}; var solo := 0.0
	for n in range(1, 5):
		var s: float = L.share(n)
		check("%d players: share %.2f" % [n, s], is_equal_approx(s, [1.0, 0.70, 0.60, 0.55][n - 1]))
		var miss := 1.0; var kills := 0.0; var p99 := 0; var k := 0
		while miss > 0.0 and k < 1000:
			kills += miss; miss *= 1.0 - L.chance(def, -1, k * L.worth(def), s); k += 1
			if p99 == 0 and miss <= 0.01: p99 = k
		if n == 1: solo = kills
		check("drought scales the rate to %.3f, p99 %d, guarantee %d" % [solo / kills, p99, k], absf(solo / kills / s - 1.0) < 0.05 and absi(p99 - roundi(292.0 / s)) <= 3 and absi(k - ceili(375.0 / s)) <= 1)
		check("elite odds are fixed per player", is_equal_approx(L.chance(def, 0, 999.0, s), EnemyDB.TIER[EnemyDB.rank(0)].mod * s))
		var rng := RandomNumberGenerator.new(); rng.seed = 671
		check("the first kill pays everybody a module", range(n).all(func(_i): return L.enemy(rng, def, 2.0, -1, ["spark"], 999.0, s).module))

func _init() -> void:
	await process_frame
	var L = load("res://core/loot.gd"); var rng := RandomNumberGenerator.new(); rng.seed = 7; const HOURS := 60; const KPM := 11.0
	party_loot(L)
	var empty := RandomNumberGenerator.new(); empty.seed = 3; var valid := true
	for i in 12:
		var first: Dictionary = L.enemy(empty, {"gold": 8}, 0.0, -1, [""], 999.0, L.share(2))
		valid = valid and not first.items.is_empty() and first.items[0].begins_with("m:") and not Mods.get_mod(first.items[0].substr(2)).is_empty()
	check("a blank slot cannot be dropped as the guaranteed module", valid)
	for _once in 1:
		var rar := [0, 0, 0, 0, 0, 0]; var kills := 0; var mods := 0; var pots := 0; var gold := 0.0; var none := 0; var longest := 0; var run := 0; var early := 0; var mingold := 999.0
		for h in HOURS:
			var dry := 0.0
			for k in int(60 * KPM):
				var t := k / (60.0 * KPM); var lv := t * 6.5; var b: int = [0, 1, 4, 5, 2, 3, 6][mini(int(t * 7), 6)]       # one boss down every ten minutes or so
				var ty := EnemyDB.pick(rng, b); var el := rng.randi() % 4 if lv > 0.5 and rng.randf() < 0.05 + 0.018 * lv else -1
				var d: Dictionary = L.enemy(rng, EnemyDB.E[ty], lv, el, EnemyDB.build_deck(rng, ty, lv, el), dry); dry = 0.0 if d.module else dry + L.worth(EnemyDB.E[ty])
				kills += 1; gold += d.gold; mingold = minf(mingold, d.gold); run = 0 if d.module else run + 1; longest = maxi(longest, run)
				for it in d.items:
					if it is Dictionary: pots += 1
					elif it.begins_with("m:"): mods += 1; rar[Mods.get_mod(it.substr(2)).rar] += 1; if t < 0.1667: early += 1
		var hi := float(rar[3] + rar[4]) / mods
		print("per hour: %d kills, %.1f modules (common %.1f, uncommon %.1f, rare %.1f, epic %.1f, legendary %.2f), %.1f potentials, %d coins, longest dry streak %d, first 10 min %.1f" % [kills / HOURS, mods / float(HOURS), rar[0] / float(HOURS), rar[1] / float(HOURS), rar[2] / float(HOURS), rar[3] / float(HOURS), rar[4] / float(HOURS), pots / float(HOURS), int(gold / HOURS), longest, early / float(HOURS)])
		check("every kill pays coins (least %.1f)" % mingold, mingold >= 1.0); check("modules are an event (one per %.1f kills)" % (kills / float(mods)), kills / float(mods) > 48.0 and kills / float(mods) < 80.0)
		check("strong modules stay rare (%.1f%% epic or better)" % (hi * 100), hi < 0.06); check("no endless dry streak", longest < 620); check("signatures never drop from ordinary monsters", rar[5] == 0)
	odds(L, rng); card(L, rng); regions(L, rng); cores(L, rng); least(L, rng); prices(L, rng); economy(L, rng); waves(L, rng)
	var db = load("res://actors/boss_db.gd"); var ok := true; var three := true; var uniq := {}; var spread := {}
	for b in db.B:
		uniq[db.B[b].sig] = true; spread[b] = {}
		for i in 300:
			if not ("m:" + db.B[b].sig) in L.boss(rng, b, i % 6).items: ok = false
			var r: Array = db.roll(rng, b, i % 6); spread[b][str(r)] = true
			if r.size() != 3 or not db.B[b].sig in r[0] or db.B[b].sig in r[1] or r.any(func(d): return d.any(func(m): return Mods.get_mod(m).is_empty())): three = false
	var m := 0; var c := 0; var most := 0; var bare := 0; var coins := 0; var odd := false; const FIGHTS := 6000
	for i in FIGHTS:
		var got: Dictionary = L.boss(rng, "hermit", 2, false); var cs: int = got.items.filter(func(q): return q is Dictionary).size(); m += got.items.size() - cs; c += cs; most = maxi(most, got.items.size()); bare += int(got.items.is_empty()); coins += got.gold; odd = odd or got.items.any(func(q): return q is String and q.begins_with("heart")) or ("m:" + db.B.hermit.sig) in got.items
	check("a boss rolls for two modules and a potential (%.2f and %.2f a fight, %d coins, nothing in %d%%)" % [m / float(FIGHTS), c / float(FIGHTS), coins / FIGHTS, bare * 100 / FIGHTS], absf(m / float(FIGHTS) - 2.0 * L.SPOILS * L.rise(2)) < 0.04 and absf(c / float(FIGHTS) - L.SPOILS * L.rise(2)) < 0.03 and most == 3 and bare > 0 and absf(coins / float(FIGHTS) - 130.0 * L.SHARE) < 1.0); check("no hearts, and no signature unless it is due", not odd)
	var full := 0.0; for i in 6000: full += L.whole(rng, 0.3) / 6000.0
	check("parts of a coin add up (%.2f)" % full, absf(full - 0.3) < 0.03)
	var hearts := [0, 0]; var cores := [0, 0]
	for k in 2: for i in 4000: var its: Array = L.chest(rng, k, 2.0); hearts[k] += its.filter(func(q): return q is String and q.begins_with("heart")).size(); cores[k] += its.filter(func(q): return q is Dictionary).size()
	print("chests, share with a heart %s, with a potential %s" % [hearts.map(func(v): return "%d%%" % roundi(v / 40.0)), cores.map(func(v): return "%d%%" % roundi(v / 40.0))]); check("better chests hold more hearts", hearts[0] > 0 and hearts[1] > hearts[0])
	check("every boss can drop its signature, at 5%", ok and is_equal_approx(L.sig_chance, 0.05)); check("fourteen different signatures", uniq.size() == 14); check("three valid builds, one with the signature", three)
	check("builds vary between runs (fewest distinct in 300: %d)" % spread.values().map(func(x): return x.size()).min(), spread.values().all(func(x): return x.size() > 200))
	print("loot tests: %d failures" % fails); quit(1 if fails else 0)

func odds(L, rng: RandomNumberGenerator) -> void:
	## Rare things are rare everywhere, and a little less so further out and higher up.
	var G = root.get_node("Game"); var was: int = G.asc; var up := true; var tidy := true; var o: Array = L.odds("gacha", 0.0); G.asc = 0
	check("the gacha starts at 30 coins, 0.8%% epic and 0.12%% legendary (%d, %.1f and %.2f)" % [L.gacha_cost(0), L.odds("gacha", 0.0)[3], L.odds("gacha", 0.0)[4]], L.gacha_cost(0) == 30 and is_equal_approx(L.odds("gacha", 0.0)[3], 0.8) and is_equal_approx(L.odds("gacha", 0.0)[4], 0.12))
	for k in L.ODDS:
		for a in 10: for l in 11:
			G.asc = a; o = L.odds(k, l); var sum: float = o.reduce(func(x, y): return x + y, 0.0); tidy = tidy and is_equal_approx(sum, 100.0) and o.min() >= 0.0
			var far: Array = L.odds(k, l + 1.0); G.asc = a + 1 if a < 9 else 0; var high: Array = L.odds(k, l); for r in [2, 3, 4]: up = up and far[r] > o[r] and (a == 9 or high[r] > o[r])
		G.asc = 9; o = L.odds(k, 10.0); print("  %s at the very top: %s" % [k, " ".join(o.map(func(x): return "%.1f%%" % x))]); check("%s: still rare at the top (%.1f%% epic or better)" % [k, o[3] + o[4]], o[3] + o[4] < 10.5)
		o = L.odds(k, 400.0); tidy = tidy and is_equal_approx(o.reduce(func(x, y): return x + y, 0.0), 100.0) and o.min() >= 0.0
	check("chances add up, also deep in the waves", tidy); check("each level and each ascension adds a little", up); G.asc = 0
	var n := [0, 0, 0, 0, 0]; const N := 40000; for i in N: n[Mods.get_mod(L.gacha(rng, 0.0, 0.0).items[0].substr(2)).rar] += 1
	check("and that is what comes out (%.1f%% epic, %.2f%% legendary)" % [100.0 * n[3] / N, 100.0 * n[4] / N], absf(100.0 * n[3] / N - 0.8) < 0.3 and absf(100.0 * n[4] / N - 0.12) < 0.1)
	var seen := {}; var none := 0; var fits := true; for i in 200: var s: Array = L.shelf(rng, 9, 0.0); fits = fits and Mods.get_mod(s[1].substr(2)).type == Mods.T.PROJ and Mods.get_mod(s[2].substr(2)).type == Mods.T.MOD and Mods.get_mod(s[3].substr(2)).type == Mods.T.MULTI and Mods.get_mod(s[0].substr(2)).rar >= 2 and s.size() == 10; var pots: int = s.filter(func(q): return q is Dictionary).size(); var hs: int = s.filter(func(q): return G.HEARTS.has(q)).size(); seen[pots] = true; none += int(hs == 0); fits = fits and pots >= 1 and pots <= 3 and hs <= 1
	check("a shelf has ten things: a shot, a modifier, a multicast, something rare far out, one to three potentials and at most one heart (none on %d of 200)" % none, fits and seen.size() == 3 and none > 20 and none < 90)
	var hp: Array = G.HEARTS.keys().map(func(k): return G.HEART_HP[k]); var asc := hp.duplicate(); asc.sort(); check("rarer hearts give more HP, and say how much", hp == asc and G.HEARTS.keys().all(func(k): return G.HEARTS[k][1].begins_with("+%d " % G.HEART_HP[k])))
	var m := 0; var c := 0; for i in 4000: for q in L.arcade(rng, 3.0).items: m += int(q is String); c += int(q is Dictionary)
	check("the arcade pays one module, and a potential one time in twenty (%.3f)" % (c / 4000.0), m == 4000 and absf(c / 4000.0 - 0.05) < 0.015); G.asc = was

func regions(L, rng: RandomNumberGenerator) -> void:
	## Every region has modules of its own that turn up more often, and that never makes it richer than another.
	var B: Array = L.FAVOURITES; var known := true; var wide := true
	for l in B:
		known = known and l.size() >= 10 and l.all(func(id): return Mods.db.has(id) and not Mods.db[id].get("hidden", false) and not Mods.db[id].get("sig", false) and l.count(id) == 1)
		wide = wide and range(3).all(func(r): return l.any(func(id): return Mods.db[id].rar == r))
	check("all %d regions have favourites that exist" % B.size(), known and B.size() == Geo.BIOME_NAME.size()); check("of every kind up to rare", wide)
	const N := 20000; var least := 1.0; var most := 0.0; var fair := true; var base := [0, 0, 0, 0, 0]; for i in N: base[Mods.db[L.module(rng, "goods", 4.0).substr(2)].rar] += 1
	for b in B.size():
		var own := 0; var n := [0, 0, 0, 0, 0]
		for i in N: var id: String = L.module(rng, "goods", 4.0, 0.0, -1, 0, b).substr(2); own += int(id in B[b]); n[Mods.db[id].rar] += 1
		least = minf(least, own / float(N)); most = maxf(most, own / float(N)); fair = fair and range(5).all(func(r): return absf(n[r] - base[r]) < N * 0.02)
	check("about two in five are favourites there (%d%% to %d%%)" % [least * 100, most * 100], least > 0.33 and most < 0.5); check("and what is rare stays as rare as elsewhere", fair)
	var ok := true; for i in 2000: ok = ok and Mods.db[L.module(rng, "goods", 6.0, 0.0, Mods.T.MOD, 1, i % B.size()).substr(2)].type == Mods.T.MOD
	check("whoever asks for a modifier gets one", ok)

func card(L, rng: RandomNumberGenerator) -> void:
	## The Loyalty Card does what it says, everywhere it says, and is no money machine.
	const N := 40000
	for k in L.ODDS:
		var was: Array = L.odds(k, 3.0); var n := [0, 0, 0, 0, 0]; for i in N: n[L.grade(rng, k, 3.0, 1.0)] += 1
		var ok := true; for r in 5: var due: float = was[r] * (1.0 if r == 4 else 1.0 - L.LUCK) + (was[r - 1] * L.LUCK if r else 0.0); ok = ok and absf(100.0 * n[r] / N - due) < 1.0
		print("  %s at level 3 with the card: %s, without: %s" % [k, " ".join(n.map(func(x): return "%.1f%%" % (100.0 * x / N))), " ".join(was.map(func(x): return "%.1f%%" % x))])
		check("%s: the card lifts one in three by one tier" % k, ok); check("%s: and epics stay special (%.1f%% epic or better)" % [k, 100.0 * (n[3] + n[4]) / N], n[3] + n[4] < N * 0.12)
	var up := 0; for i in 6000: up += int(L.grade(rng, "goods", 0.0, 1.0, 2) >= 3)
	check("it also lifts what is rare for certain (%.2f)" % (up / 6000.0), absf(up / 6000.0 - L.LUCK) < 0.04)
	var profit := -1e9; for lv in 11: var v := 0.0; for i in 4000: v += 0.3 * Mods.RARITY_PRICE[Mods.get_mod(L.gacha(rng, lv, 1.0).items[0].substr(2)).rar] / 4000.0; profit = maxf(profit, v - L.gacha_cost(lv))
	check("the gacha is no money machine with it either (%+.0f coins a pull at best)" % profit, profit < 0.0)

func cores(L, rng: RandomNumberGenerator) -> void:
	## Only the starters are common, and none of them is ever paid. Whatever pays a potential pays an uncommon one at least, and the rarer ones are as rare as they were.
	var n := [0, 0, 0, 0, 0]; const N := 20000; for i in N: n[L.core(rng, 0.0).pot.rar] += 1
	var o: Array = L.odds("core", 0.0); check("no potential is common (%s)" % " ".join(n.map(func(x): return "%.1f%%" % (100.0 * x / N))), n[0] == 0 and [2, 3, 4].all(func(r): return absf(100.0 * n[r] / N - o[r]) < 1.0))
	var low := 0; var all := 0
	for i in 3000:
		for l in [{"items": L.chest(rng, i % 2, 0.0)}, L.boss(rng, "hoa", 0, false), L.arcade(rng, 0.0), {"items": L.shelf(rng, 0, 0.0)}]: for q in l.items: if q is Dictionary: all += 1; low += int(q.pot.rar < 1 or Mods.starter_of(q.pot) >= 0)
	check("not from chests, bosses, the arcade or a shop either (%d of %d)" % [low, all], low == 0 and all > 1000)

func least(L, rng: RandomNumberGenerator) -> void:
	## Nobody dies for nothing, however small the monster is.
	var ok := true
	for t in EnemyDB.E.keys().filter(func(t): return t != "dummy"): for lv in 11: for el in [-1, 0]: ok = ok and L.enemy(rng, EnemyDB.E[t], lv, el, [], 0.0).gold >= 1
	check("every monster pays at least a coin", ok and L.LEAST == 1)

func prices(L, rng: RandomNumberGenerator) -> void:
	## What is paid for unseen is worth its price at the prices of the shops: a pull about that, a lootbox a little more. Everywhere, at every ascension, and in the worlds after this one.
	var G = root.get_node("Game"); var F = load("res://core/floors.gd"); var was: int = G.asc; const N := 6000
	var worth := func(items: Array) -> float:
		var v := 0.0
		for it in items: v += G.pot_price(it.pot) if it is Dictionary else (G.price(it.substr(2)) if it.begins_with("m:") else (L.HEART * G.HEART_HP[it] / 25.0 if G.HEARTS.has(it) else L.DRINK * F.more(F.n)))
		return v
	var pull := [9.0, 0.0]; var box := [9.0, 0.0]; var dear := 0
	for q in [[0, 0, 1], [0, 3, 1], [0, 6, 1], [0, 9, 1], [0, 12, 1], [0, 40, 1], [5, 4, 1], [9, 0, 1], [9, 12, 1], [0, 8, 4]]:
		G.asc = q[0]; F.n = q[2]; var g := 0.0; for i in N: g += worth.call(L.gacha(rng, q[1], 0.0).items) / N
		var line := "gacha %d for %d" % [g, L.gacha_cost(q[1])]; var r: float = g / L.gacha_cost(q[1]); pull = [minf(pull[0], r), maxf(pull[1], r)]
		for k in 2:
			var c := 0.0; for i in N: c += (worth.call(L.chest(rng, k, q[1])) + (L.CHEST_COINS - 1) * 0.5) / N
			line += ", %s %d for %d" % [["lunchbox", "safe"][k], c, L.chest_cost(k, q[1])]; r = c / L.chest_cost(k, q[1]); box = [minf(box[0], r), maxf(box[1], r)]; if q[0] == 0 and q[2] == 1: dear = maxi(dear, L.chest_cost(k, q[1]))
		print("  level %d, ascension %d%s: %s" % [q[1] + 1, q[0], "" if q[2] == 1 else ", waves %d" % q[2], line])
	F.n = 1; G.asc = was; check("a pull is worth about what it costs (%.2f to %.2f)" % pull, pull[0] > 0.95 and pull[1] < 1.22); check("a lootbox is worth a little more than it costs (%.2f to %.2f)" % box, box[0] > 1.08 and box[1] < 1.3); check("none costs 160 (%d at most)" % dear, dear < 160)

func economy(L, rng: RandomNumberGenerator) -> void:
	## What each source of income is worth, all at the same world progress. "Scrap" is what the machine in the workshop pays for the goods.
	var scrap := func(items: Array) -> float:
		var v := 0.0
		for it in items: v += 0.3 * ([40, 80, 160, 300, 550][it.pot.rar] if it is Dictionary else (Mods.RARITY_PRICE[Mods.get_mod(it.substr(2)).rar] if it.begins_with("m:") else 0))
		return v
	print("  at the same progress: kill = coins + scrap a minute at 11 kills; the rest per use"); var profit := -1e9; var pays := true; var single := true
	for tier in 6:
		var lv := 0.5 + tier * 0.85; var coins := 0.0; var goods := 0.0; const N := 4000
		for i in N:
			var ty := EnemyDB.pick(rng, [0, 1, 4, 5, 2, 3][tier]); var el := rng.randi() % 4 if rng.randf() < 0.05 + 0.018 * lv else -1; var d: Dictionary = L.enemy(rng, EnemyDB.E[ty], lv, el, EnemyDB.build_deck(rng, ty, lv, el), 4.0); coins += d.gold; goods += scrap.call(d.items)
		coins *= 11.0 / N; goods *= 11.0 / N
		var g := 0.0; var top := 0; for i in N: var w: Dictionary = L.gacha(rng, tier, 0.0); single = single and w.gold == 0 and w.items.size() == 1 and w.items[0].begins_with("m:"); g += (w.gold + scrap.call(w.items)) / N; top += 1 if w.items.any(func(x): return x is String and x.begins_with("m:") and Mods.get_mod(x.substr(2)).rar == 4) else 0
		var c := []
		for k in 2:
			var v := 0.0
			for i in 1000: v += scrap.call(L.chest(rng, k, lv)) / 1000.0
			c.append("%d for %d" % [v, L.chest_cost(k, tier)])
		var cost: int = L.gacha_cost(tier)
		print("    %d bosses: kills %d + %d a minute | gacha %d for %d, legendary %.1f%% | chests %s" % [tier, coins, goods, g, cost, 100.0 * top / N, " / ".join(c)])
		profit = maxf(profit, g - cost); pays = pays and coins + goods > cost * 0.5 * L.SHARE
	check("a pull is one module, and nothing else", single); check("B7 the gacha is no money machine (%+.0f coins a pull at best)" % profit, profit < 0.0); check("B7 ten minutes of fighting buy a pull at any point", pays)

func waves(L, rng: RandomNumberGenerator) -> void:
	## Five of the endless waves, alone: what they pay against what the shop has in the town after them, hearts and drinks not counted.
	var F = load("res://core/floors.gd"); var worst := 0.0; var most := 0.0
	for first in [1, 6, 26]:
		var gold := 0.0; var finds := 0.0; var goods := 0.0; const R := 60
		for r in R:
			var dry := 0.0
			for w in range(first, first + 5):
				F.put([w, [], ""]); var lv: float = F.level(); var got := []
				if w % 5 == 0: got.append(L.boss(rng, "hoa", int(lv), false))
				else:
					got.append(L.wave(rng, lv, 1)); var b := rng.randi() % Geo.MAIN
					for k in roundi(8.0 + F.crowd(lv) * 0.8): var ty := EnemyDB.pick(rng, b); var el := rng.randi() % 4 if rng.randf() < F.elites(lv) else -1; got.append(L.enemy(rng, EnemyDB.E[ty], lv, el, EnemyDB.build_deck(rng, ty, lv, el), dry)); dry = 0.0 if got[-1].module else dry + L.worth(EnemyDB.E[ty])
				for d in got: gold += float(d.gold) / R; finds += float(d.items.filter(func(i): return i is Dictionary or i.begins_with("m:")).size()) / R
			for it in L.shelf(rng, int(F.level()), 0.0): goods += F.more(F.n) / R * ([40, 80, 160, 300, 550][it.pot.rar] if it is Dictionary else (Mods.RARITY_PRICE[Mods.get_mod(it.substr(2)).rar] if it.begins_with("m:") else 0))
		print("  waves %d to %d: %d coins, %.1f modules and potentials, the shop asks %d" % [first, first + 4, gold, finds, goods]); worst = maxf(worst, gold / goods); most = maxf(most, finds)
	F.clear(); check("five waves do not buy the whole shop (%.0f%% of it at most)" % (worst * 100), worst < 1.0); check("and do not bury you in modules (%.1f at most)" % most, most < 18.0)
