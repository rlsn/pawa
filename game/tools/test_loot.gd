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
	check("bosses always drop their signature", ok); check("fourteen different signatures", uniq.size() == 14); check("three valid builds, one with the signature", three)
	check("builds vary between runs (fewest distinct in 300: %d)" % spread.values().map(func(x): return x.size()).min(), spread.values().all(func(x): return x.size() > 200))
	print("loot tests: %d failures" % fails); quit(1 if fails else 0)
