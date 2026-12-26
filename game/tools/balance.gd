extends SceneTree
## How strong do players get? Plays whole runs with the real loot, prices and casting rules, lets players of different skill
## put together the best powers they can find in their bag before every boss, and sets the result against the health of what they meet.
## --endless=1 plays the endless waves from the first one instead: a line for every boss, --levels are the wave numbers.
##   ./gd.sh --headless -s tools/balance.gd -- --runs=6 --seed=1 [--evals=60,300,1200] [--levels=0,4,10] [--show=1] [--ban=bylaw,omg]
## --show prints the builds as well. Saved to a file, the scene "ramp" in bot.gd fights with them: PAWA_BUILDS=<file> --scene=ramp --r=<line>
const SKILL := ["casual", "good", "expert"]
const KILLS := 60              # a biome's camps, and who is on the road between them
const CHESTS := [[4, 2, 0], [0, 3, 0], [1, 2, 0], [2, 1, 0], [3, 0, 1], [3, 2, 0], [2, 2, 0], [1, 1, 1], [2, 2, 0], [2, 1, 1], [2, 3, 0]]      # by level: how many there are, by size
const AIM := 0.7               # share of the shots that hit something
var rng := RandomNumberGenerator.new()
var L
var mult := 1.0                # from perks
var purse := 0                 # what is left of the coins, for Pay to Win
var ban := []                  # modules nobody has, to see what the rest is worth

func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % k): return a.get_slice("=", 1)
	return d

func dps(p: Power, crit: float) -> float:
	## A 12 second fight that starts with a full pool of mana, by the same forecast the editor shows.
	p.boost = {"dm": mult, "crit": crit, "gold": purse}; return Power._run(p._sim(), 12.0, false).dmg

func total(ps: Array, crit: float) -> float:
	ps[0].other = ps[1].slots; ps[1].other = ps[0].slots; return dps(ps[0], crit) + dps(ps[1], crit)

func tune(ps: Array, inv: Dictionary, pots: Array, evals: int, crit: float) -> Array:
	## Tries changes the way a player does: swap a core, put something in, move things around, keep what is better.
	var best := total(ps, crit); var cur := best; var keep := [ps[0].to_save().duplicate(true), ps[1].to_save().duplicate(true)]
	var free := inv.duplicate(); var spare := pots.duplicate()
	for n in evals:
		var i := rng.randi() % 2; var p: Power = ps[i]; var was: Array = p.slots.duplicate(); var wasp: Dictionary = p.pot; var bag := free.duplicate(); var sp := spare.duplicate(); var r := rng.randf()
		if r < 0.12 and not spare.is_empty():
			var k := rng.randi() % spare.size(); var np: Dictionary = spare[k]; spare[k] = p.pot; for s in p.set_pot(np): free[s] = free.get(s, 0) + 1
		elif r < 0.72 and not free.is_empty():
			var id: String = free.keys()[rng.randi() % free.size()]; var at := rng.randi() % p.slots.size(); var sl := p.slots.duplicate(); if rng.randf() < 0.5: at = 0 if Mods.get_mod(id).type == Mods.T.MOD else p.slots.size() - 1      # everybody learns that modifiers go in front
			if rng.randf() < 0.5 and sl.has(""): sl.erase(""); sl.insert(at if at <= sl.size() else sl.size(), id)
			else:
				if sl[at] != "": free[sl[at]] = free.get(sl[at], 0) + 1
				sl[at] = id
			free[id] -= 1; if free[id] <= 0: free.erase(id)
			p.set_slots(sl)
		elif r < 0.92: var sl := p.slots.duplicate(); var a := rng.randi() % sl.size(); var b := rng.randi() % sl.size(); var x = sl.pop_at(a); sl.insert(mini(b, sl.size()), x); p.set_slots(sl)
		elif r < 0.95: var mods := p.slots.filter(func(x): return x != "" and Mods.get_mod(x).type == Mods.T.MOD); p.set_slots(mods + p.slots.filter(func(x): return x == "" or Mods.get_mod(x).type != Mods.T.MOD))
		else: var sl := p.slots.duplicate(); var a := rng.randi() % sl.size(); if sl[a] != "": free[sl[a]] = free.get(sl[a], 0) + 1; sl[a] = ""; p.set_slots(sl)
		var v := total(ps, crit); var heat := 0.12 * (1.0 - n / float(evals))
		if v >= cur * (1.0 - heat * rng.randf()): cur = v
		else: p.pot = wasp; p.set_slots(was); free = bag; spare = sp; continue
		if cur > best: best = cur; keep = [ps[0].to_save().duplicate(true), ps[1].to_save().duplicate(true)]
	return [best, keep]

func hp(it) -> float: return root.get_node("Game").HEART_HP.get(it, 0) / 25.0 if it is String else 0.0      # in hearts of 25 HP

func give(it, inv: Dictionary, pots: Array) -> void:
	if it is Dictionary: pots.append(it.pot)
	elif it.begins_with("m:") and not it.substr(2) in ban: inv[it.substr(2)] = inv.get(it.substr(2), 0) + 1

func _init() -> void:
	await process_frame
	L = load("res://core/loot.gd"); rng.seed = int(arg("seed", "1")); var evals := Array(arg("evals", "60,600,4000").split(",")).map(func(x): return int(x)); var runs := int(arg("runs", "4")); var only := arg("levels", "0,2,4,6,8,9,10").split(","); var show := arg("show", "") != ""; ban = arg("ban", "").split(",", false)
	for run in runs:
		var inv := {}; var pots := []; var gold := 0; var dry := 0.0; var luck := 0.0; mult = 1.0; var crit := 0.0; var starts := [Power.starter(false, rng), Power.starter(true, rng)]; var hearts := 0.0; var perks := [2.0, 1.33, 1.5, 1.0, 1.2]
		var ps := []; for k in 3: ps.append([Power.new(starts[0].pot, starts[0].slots), Power.new(starts[1].pot, starts[1].slots)])
		for p in starts: for s in p.slots: if s != "": inv[s] = inv.get(s, 0) + 1
		var endless := arg("endless", "") != ""; var rests := range(5, int(arg("waves", "40")) + 1, 5) if endless else range(11); var F = load("res://core/floors.gd")
		if endless: gold = 150; give(L.core(rng, 1.0, 0.0, 1), inv, pots); for i in 5: give(L.module(rng, "goods", 1.0, 0.0, [Mods.T.MOD, Mods.T.PROJ, Mods.T.MULTI, Mods.T.MOD, -1][i]), inv, pots)      # as Game.keep_up
		for lv in rests:
			var b: int = Geo.LEVEL.find(lv) if not endless else 0; var el: float = lv * 0.85 + lv * 0.12 + 0.3
			if endless:      # four waves; the shop comes after them here, but before them in the game, which is the same from the second time on
				for w in range(lv - 4, lv):
					F.put([w, [], ""]); el = F.level(); b = rng.randi() % Geo.MAIN; var prize: Dictionary = L.wave(rng, el, 1); gold += prize.gold; for it in prize.items: give(it, inv, pots); hearts += hp(it)
					for k in roundi(8.0 + F.crowd(el) * 0.8):
						var ty := EnemyDB.pick(rng, b); var e := rng.randi() % 4 if rng.randf() < F.elites(el) else -1; var d: Dictionary = L.enemy(rng, EnemyDB.E[ty], el, e, EnemyDB.build_deck(rng, ty, el, e), dry); dry = 0.0 if d.module else dry + L.worth(EnemyDB.E[ty]); gold += L.whole(rng, d.gold); for it in d.items: give(it, inv, pots)
				F.put([lv, [], ""])
			else: for k in KILLS:
				var ty := EnemyDB.pick(rng, b); var e := rng.randi() % 4 if rng.randf() < (0.25 if k % 6 == 0 else 0.05 + 0.018 * el) else -1; var d: Dictionary = L.enemy(rng, EnemyDB.E[ty], el, e, EnemyDB.build_deck(rng, ty, el, e), dry); dry = 0.0 if d.module else dry + L.worth(EnemyDB.E[ty]); gold += L.whole(rng, d.gold)
				for it in d.items: give(it, inv, pots)
			for kind in [2, 1, 0]: for i in CHESTS[lv][kind] if not endless else 0:
				var cost := int([25, 70, 160][kind] * (1.0 + 0.22 * lv)); if gold < cost or rng.randf() < 0.35: continue
				gold -= cost; for it in L.chest(rng, kind, el, luck): give(it, inv, pots); hearts += hp(it)
			var shelf: Array = L.shelf(rng, lv if not endless else int(F.far(el)), luck); shelf.reverse()
			for it in shelf:
				var cost: int = int((120 + 60 * hearts) * hp(it)) if hp(it) > 0.0 else ([40, 80, 160, 300, 550][it.pot.rar] if it is Dictionary else (Mods.RARITY_PRICE[Mods.get_mod(it.substr(2)).rar] if it.begins_with("m:") else 9999))
				if gold >= cost: gold -= cost; give(it, inv, pots); hearts += hp(it)
			pots.sort_custom(func(x, y): return x.rar * 10 + x.cap > y.rar * 10 + y.cap); if pots.size() > 14: pots.resize(14)
			if str(lv) in only or endless and arg("levels", "") == "":
				purse = gold
				for k in 3:
					var bag := inv.duplicate(); var used := []; var mine := pots.duplicate(); mine.append_array([starts[0].pot, starts[1].pot])
					for p in ps[k]: mine.erase(p.pot); for s in p.slots: if s != "": bag[s] = bag.get(s, 0) - 1; if bag[s] <= 0: bag.erase(s)
					var r: Array = tune(ps[k], bag, mine, evals[k], crit); ps[k] = r[1].map(func(q): return Power.new(q.pot, q.slots))
					print("ROW %d %d %s %.0f %.2f %d %d %.0f" % [run, lv, SKILL[k], r[0], mult, hearts, inv.values().reduce(func(a, c): return a + c, 0), load("res://actors/boss.gd").health(F.boss_of(lv) if endless else Geo.arena_in(b).boss, F.level() if endless else float(lv))]); if show: print("BUILD ", JSON.stringify({"lv": lv, "skill": SKILL[k], "dps": int(r[0]), "mult": mult, "hearts": hearts, "ps": r[1].map(func(q): return [q.pot, q.slots])}))
			var types: Array = Geo.ARENAS.filter(func(a): return a.boss == F.boss_of(lv) if endless else a.b == b); for it in L.boss(rng, types[0].boss, lv if not endless else int(F.far(el)), true).items: give(it, inv, pots)
			gold += L.bounty(lv if not endless else int(F.far(el)))
			# one of three perks after every boss; five of them make you hit harder
			if not perks.is_empty() and rng.randf() < 1.0 - pow(1.0 - perks.size() / 47.0, 3.0): var pk: float = perks.pop_at(rng.randi() % perks.size()); mult *= pk; crit += 0.15 if pk == 1.0 else 0.0
	quit()
