extends SceneTree
## Plays many hours of loot and checks it stays rare, fair and never empty-handed.
##   ./gd.sh --headless -s tools/test_loot.gd
var fails := 0
func check(n: String, ok: bool) -> void: print("  ", "ok   " if ok else "FAIL ", n); fails += 0 if ok else 1

func _init() -> void:
	await process_frame
	var L = load("res://core/loot.gd"); var rng := RandomNumberGenerator.new(); rng.seed = 7; const HOURS := 60; const KPM := 11.0
	for _once in 1:
		var rar := [0, 0, 0, 0, 0, 0]; var kills := 0; var mods := 0; var pots := 0; var gold := 0; var none := 0; var longest := 0; var run := 0; var early := 0; var mingold := 999
		for h in HOURS:
			var dry := 0.0
			for k in int(60 * KPM):
				var t := k / (60.0 * KPM); var lv := t * 6.5; var b: int = [0, 1, 4, 5, 2, 3, 6][mini(int(t * 7), 6)]       # one boss down every ten minutes or so
				var ty := EnemyDB.pick(rng, b); var el := rng.randi() % 4 if lv > 0.5 and rng.randf() < 0.05 + 0.018 * lv else -1
				var d: Dictionary = L.enemy(rng, EnemyDB.E[ty], lv, el, EnemyDB.build_deck(rng, ty, lv, el), dry); dry = 0.0 if d.module else dry + L.worth(EnemyDB.E[ty])
				kills += 1; gold += d.gold; mingold = mini(mingold, d.gold); run = 0 if d.module else run + 1; longest = maxi(longest, run)
				for it in d.items:
					if it is Dictionary: pots += 1
					elif it.begins_with("m:"): mods += 1; rar[Mods.get_mod(it.substr(2)).rar] += 1; if t < 0.1667: early += 1
		var hi := float(rar[3] + rar[4]) / mods
		print("per hour: %d kills, %.1f modules (common %.1f, uncommon %.1f, rare %.1f, epic %.1f, legendary %.2f), %.1f potentials, %d coins, longest dry streak %d, first 10 min %.1f" % [kills / HOURS, mods / float(HOURS), rar[0] / float(HOURS), rar[1] / float(HOURS), rar[2] / float(HOURS), rar[3] / float(HOURS), rar[4] / float(HOURS), pots / float(HOURS), gold / HOURS, longest, early / float(HOURS)])
		check("every kill pays coins (least %d)" % mingold, mingold >= 1); check("modules are occasional (one per %.1f kills)" % (kills / float(mods)), kills / float(mods) > 9.0 and kills / float(mods) < 18.0)
		check("strong modules stay rare (%.1f%% epic or better)" % (hi * 100), hi < 0.06); check("no endless dry streak", longest < 125); check("signatures never drop from ordinary monsters", rar[5] == 0)
	economy(L, rng); waves(L, rng)
	var db = load("res://actors/boss_db.gd"); var ok := true; var three := true; var uniq := {}; var spread := {}
	for b in db.B:
		uniq[db.B[b].sig] = true; spread[b] = {}
		for i in 300:
			if not ("m:" + db.B[b].sig) in L.boss(rng, b, i % 6).items: ok = false
			var r: Array = db.roll(rng, b, i % 6); spread[b][str(r)] = true
			if r.size() != 3 or not db.B[b].sig in r[0] or db.B[b].sig in r[1] or r.any(func(d): return d.any(func(m): return Mods.get_mod(m).is_empty())): three = false
	var four: Array = L.boss(rng, "hermit", 2).items; check("a boss drops one signature and three more items", four.count("m:" + db.B.hermit.sig) == 1 and four.size() == 4); check("bosses drop no hearts", not "heart" in four)
	var again: Array = L.boss(rng, "hermit", 2, false).items; check("without its signature a boss still drops the other three", again.size() == 3 and not ("m:" + db.B.hermit.sig) in again and again.filter(func(q): return q is String and q.begins_with("m:")).size() == 2)
	var hearts := [0, 0, 0]; var cores := [0, 0, 0]
	for k in 3: for i in 4000: var its: Array = L.chest(rng, k, 2.0); hearts[k] += its.count("heart"); cores[k] += its.filter(func(q): return q is Dictionary).size()
	print("chests, share with a heart %s, with a potential %s" % [hearts.map(func(v): return "%d%%" % roundi(v / 40.0)), cores.map(func(v): return "%d%%" % roundi(v / 40.0))]); check("better chests hold more hearts", hearts[0] > 0 and hearts[1] > hearts[0] and hearts[2] > hearts[1])
	check("every boss can drop its signature, at 5%", ok and is_equal_approx(L.sig_chance, 0.05)); check("fourteen different signatures", uniq.size() == 14); check("three valid builds, one with the signature", three)
	check("builds vary between runs (fewest distinct in 300: %d)" % spread.values().map(func(x): return x.size()).min(), spread.values().all(func(x): return x.size() > 200))
	print("loot tests: %d failures" % fails); quit(1 if fails else 0)

func economy(L, rng: RandomNumberGenerator) -> void:
	## What each source of income is worth, all at the same world progress. "Scrap" is what the machine in the workshop pays for the goods.
	var scrap := func(items: Array) -> float:
		var v := 0.0
		for it in items: v += 0.3 * ([40, 80, 160, 300, 550][it.pot.rar] if it is Dictionary else (Mods.RARITY_PRICE[Mods.get_mod(it.substr(2)).rar] if it.begins_with("m:") else 0))
		return v
	print("  at the same progress: kill = coins + scrap a minute at 11 kills; the rest per use"); var worst := 0.0; var profit := -1e9; var pays := true
	for tier in 6:
		var lv := 0.5 + tier * 0.85; var coins := 0.0; var goods := 0.0; const N := 4000
		for i in N:
			var ty := EnemyDB.pick(rng, [0, 1, 4, 5, 2, 3][tier]); var el := rng.randi() % 4 if rng.randf() < 0.05 + 0.018 * lv else -1; var d: Dictionary = L.enemy(rng, EnemyDB.E[ty], lv, el, EnemyDB.build_deck(rng, ty, lv, el), 4.0); coins += d.gold; goods += scrap.call(d.items)
		coins *= 11.0 / N; goods *= 11.0 / N
		var g := 0.0; var top := 0; for i in N: var w: Dictionary = L.gacha(rng, rng.randf(), 1.0 + tier); g += (w.gold + scrap.call(w.items)) / N; top += 1 if w.items.any(func(x): return x is String and x.begins_with("m:") and Mods.get_mod(x.substr(2)).rar == 4) else 0
		var c := []
		for k in 3:
			var v := 0.0
			for i in 1000: v += scrap.call(L.chest(rng, k, lv + [0.0, 1.4, 3.2][k])) / 1000.0
			c.append("%d for %d" % [v, int([25, 70, 160][k] * (1.0 + 0.35 * tier))])
		var idle := 0.0; for i in 40: idle += L.blood(tier, i) / 10.0       # ten minutes of standing still, one visit every 15 seconds
		var flat: int = L.blood(tier, 0.0) * 4; var cost: int = L.gacha_cost(tier)
		print("    %d bosses: kills %d + %d a minute | gacha %d for %d, legendary %.1f%% | chests %s | blood %d a visit, %d a minute for just standing there (was %d)" % [tier, coins, goods, g, cost, 100.0 * top / N, " / ".join(c), L.blood(tier, 0.0), idle, flat])
		worst = maxf(worst, idle / coins); profit = maxf(profit, g - cost); pays = pays and coins + goods > cost * 0.5
	check("B7 bleeding for coins does not beat fighting (%.0f%% of it at most)" % (worst * 100), worst < 1.0); check("B7 the gacha is no money machine (%+.0f coins a pull at best)" % profit, profit < 0.0); check("B7 two minutes of fighting buy a pull at any point", pays)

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
