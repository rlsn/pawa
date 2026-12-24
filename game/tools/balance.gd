extends SceneTree
## How strong do players get? Plays whole runs with the real loot, prices and casting rules, lets players of different skill
## put together the best powers they can find in their bag before every boss, and sets the result against the health of what they meet.
##   ./gd.sh --headless -s tools/balance.gd -- --runs=6 --seed=1 [--evals=60,300,1200] [--levels=0,4,10] [--show=1]
## --show prints the builds as well. Saved to a file, the scene "ramp" in bot.gd fights with them: PAWA_BUILDS=<file> --scene=ramp --r=<line>
const SKILL := ["casual", "good", "expert"]
const KILLS := 60              # a biome's camps, and who is on the road between them
const CHESTS := [[8, 8, 0], [2, 8, 0], [5, 6, 0], [10, 6, 0], [8, 4, 2], [9, 4, 1], [4, 9, 1], [6, 4, 1], [5, 5, 2], [18, 8, 1], [6, 6, 2]]      # by level: how many there are, by size
const AIM := 0.7               # share of the shots that hit something
var rng := RandomNumberGenerator.new()
var L
var mult := 1.0                # from perks

func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % k): return a.get_slice("=", 1)
	return d

func tree(shot: Array, crit: float) -> float:
	## Expected damage of a cast on one target.
	var t := 0.0; var m: Dictionary = shot[0]; var fl: int = m.get("fl", 0)
	for p in shot[1]:
		var d := Mods.at(p[0]); var f := fl | int(d.get("fl", 0)); var cr := minf(d.cr + m.get("crit", 0.0) + crit, 1.0); var k: float = m.get("dmul", 1.0) * mult; var big := 4.0 if f & Mods.F_CRITX else 2.0
		if f & Mods.F_SPEED: k *= 1.0 + minf(d.s * m.get("smul", 1.0), 200.0) * 0.01
		if f & Mods.F_FAR: k *= 1.35
		var hit: float = maxf(d.d + m.get("dmg", 0.0), 1.0) if d.d > 0.0 else 0.0; var blast: float = maxf(d.xd + m.get("xdmg", 0.0) + (m.get("dmg", 0.0) if d.d <= 0.0 else 0.0), 0.0) if d.x > 0.0 or m.get("expl", 0.0) > 0.0 else 0.0
		var one := Power.hit(hit * k, d.d) * (1.0 - cr) + Power.hit(hit * k * big, d.d) * cr; var bl := Power.hit(blast * k, d.xd) * (1.0 - cr) + Power.hit(blast * k * big, d.xd) * cr
		t += (one * d.get("hits", 1) + bl * (1.5 if f & Mods.F_REACT else 1.0)) * (1.0 + 0.42 * 0.3 * mini(int(m.get("split", 0)), 9))
		if p[3] != null: t += tree(p[3], crit)
	return t

func dps(p: Power, crit: float) -> float:
	## Over a 12 second fight that starts with a full pool of mana.
	if p.pot.shuffle: var a := 0.0; for k in 3: a += _dps(p, crit, k + 1); return a / 3.0
	return _dps(p, crit, 5)

func _dps(p: Power, crit: float, sd: int) -> float:
	var sim := Power.new(p.pot, p.slots); sim.other = p.other; sim.rng.seed = sd; sim.pot = p.pot.duplicate(); sim._purse = p.pot.mana; sim.pot.mana = 1000000; sim.mana = 1e6; sim._fill()
	var d := 0.0; var t := 0.0; var m := 0.0
	for i in 12:
		if sim.deck.is_empty(): break
		var c := sim.cast(); m += 1e6 - sim.mana; t += maxf(sim.wait_cast, sim.wait_rech); sim.mana = 1e6; if not c.is_empty(): d += tree(c, crit)
		if sim.wait_rech > 0.0 or sim._refresh: break
	t = maxf(t, 0.02); return d / t * clampf((p.pot.mana + p.pot.regen * 12.0) * t / (12.0 * maxf(m, 0.01)), 0.0, 1.0)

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
			var id: String = free.keys()[rng.randi() % free.size()]; var at := rng.randi() % p.slots.size(); var sl := p.slots.duplicate()
			if rng.randf() < 0.5 and sl.has(""): sl.erase(""); sl.insert(at if at <= sl.size() else sl.size(), id)
			else:
				if sl[at] != "": free[sl[at]] = free.get(sl[at], 0) + 1
				sl[at] = id
			free[id] -= 1; if free[id] <= 0: free.erase(id)
			p.set_slots(sl)
		elif r < 0.92: var sl := p.slots.duplicate(); var a := rng.randi() % sl.size(); var b := rng.randi() % sl.size(); var x = sl.pop_at(a); sl.insert(mini(b, sl.size()), x); p.set_slots(sl)
		else: var sl := p.slots.duplicate(); var a := rng.randi() % sl.size(); if sl[a] != "": free[sl[a]] = free.get(sl[a], 0) + 1; sl[a] = ""; p.set_slots(sl)
		var v := total(ps, crit); var heat := 0.12 * (1.0 - n / float(evals))
		if v >= cur * (1.0 - heat * rng.randf()): cur = v
		else: p.pot = wasp; p.set_slots(was); free = bag; spare = sp; continue
		if cur > best: best = cur; keep = [ps[0].to_save().duplicate(true), ps[1].to_save().duplicate(true)]
	return [best, keep]

func give(it, inv: Dictionary, pots: Array) -> void:
	if it is Dictionary: pots.append(it.pot)
	elif it.begins_with("m:"): inv[it.substr(2)] = inv.get(it.substr(2), 0) + 1

func _init() -> void:
	await process_frame
	L = load("res://core/loot.gd"); rng.seed = int(arg("seed", "1")); var evals := Array(arg("evals", "60,600,4000").split(",")).map(func(x): return int(x)); var runs := int(arg("runs", "4")); var only := arg("levels", "0,2,4,6,8,9,10").split(","); var show := arg("show", "") != ""; if arg("soft", "") != "": var q := Array(arg("soft", "").split(",")).map(func(x): return float(x)); Power.heavy = [q[0], q[1]]; Power.crowd = [q[2], q[3]]
	for run in runs:
		var inv := {}; var pots := []; var gold := 0; var dry := 0.0; var luck := 0.0; mult = 1.0; var crit := 0.0; var starts := [Power.starter(false, rng), Power.starter(true, rng)]; var hearts := 0; var perks := [2.0, 1.33, 1.5, 1.0, 1.2]
		var ps := []; for k in 3: ps.append([Power.new(starts[0].pot, starts[0].slots), Power.new(starts[1].pot, starts[1].slots)])
		for p in starts: for s in p.slots: if s != "": inv[s] = inv.get(s, 0) + 1
		for lv in 11:
			var b: int = Geo.LEVEL.find(lv); var el := lv * 0.85 + lv * 0.12 + 0.3
			for k in KILLS:
				var ty := EnemyDB.pick(rng, b); var e := rng.randi() % 4 if rng.randf() < (0.25 if k % 6 == 0 else 0.05 + 0.018 * el) else -1; var d: Dictionary = L.enemy(rng, EnemyDB.E[ty], el, e, EnemyDB.build_deck(rng, ty, el, e), dry); dry = 0.0 if d.module else dry + L.worth(EnemyDB.E[ty]); gold += d.gold
				for it in d.items: give(it, inv, pots)
			for kind in [2, 1, 0]: for i in CHESTS[lv][kind]:
				var cost := int([25, 70, 160][kind] * (1.0 + 0.22 * lv)); if gold < cost or rng.randf() < 0.35: continue
				gold -= cost; for it in L.chest(rng, kind, el + [0.0, 1.4, 3.2][kind] + luck): give(it, inv, pots); hearts += int(it is String and it == "heart")
			var shelf: Array = L.shelf(rng, lv, luck); shelf.reverse()
			for it in shelf:
				var cost: int = 120 + 60 * hearts if it is String and it == "heart" else ([40, 80, 160, 300, 550][it.pot.rar] if it is Dictionary else (Mods.RARITY_PRICE[Mods.get_mod(it.substr(2)).rar] if it.begins_with("m:") else 9999))
				if gold >= cost: gold -= cost; give(it, inv, pots); hearts += int(it is String and it == "heart")
			pots.sort_custom(func(x, y): return x.rar * 10 + x.cap > y.rar * 10 + y.cap); if pots.size() > 14: pots.resize(14)
			if str(lv) in only:
				for k in 3:
					var bag := inv.duplicate(); var used := []; var mine := pots.duplicate(); mine.append_array([starts[0].pot, starts[1].pot])
					for p in ps[k]: mine.erase(p.pot); for s in p.slots: if s != "": bag[s] = bag.get(s, 0) - 1; if bag[s] <= 0: bag.erase(s)
					var r: Array = tune(ps[k], bag, mine, evals[k], crit); ps[k] = r[1].map(func(q): return Power.new(q.pot, q.slots))
					print("ROW %d %d %s %.0f %.2f %d %d" % [run, lv, SKILL[k], r[0], mult, hearts, inv.values().reduce(func(a, c): return a + c, 0)]); if show: print("BUILD ", JSON.stringify({"lv": lv, "skill": SKILL[k], "dps": int(r[0]), "mult": mult, "hearts": hearts, "ps": r[1].map(func(q): return [q.pot, q.slots])}))
			var types: Array = Geo.ARENAS.filter(func(a): return a.b == b); for it in L.boss(rng, types[0].boss, lv, true).items: give(it, inv, pots)
			gold += 90 + 40 * lv
			# one of three perks after every boss; five of them make you hit harder
			if not perks.is_empty() and rng.randf() < 1.0 - pow(1.0 - perks.size() / 47.0, 3.0): var pk: float = perks.pop_at(rng.randi() % perks.size()); mult *= pk; crit += 0.15 if pk == 1.0 else 0.0
	quit()
