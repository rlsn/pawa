extends RefCounted
## Puts together the best powers a bag allows, the way a player does: swap a core, put something in, move things around, keep what is
## better. Judged by a 12 second fight that starts with a full pool of mana, by the same forecast the editor shows.
## Used by tools/balance.gd and tools/test_balance.gd.
var rng := RandomNumberGenerator.new()
var mult := 1.0                # from perks
var purse := 0                 # what is left of the coins, for Pay to Win

func dps(p: Power, crit: float) -> float:
	p.boost = {"dm": mult, "crit": crit, "gold": purse}; return Power._run(p._sim(), 12.0, false).dmg

func total(ps: Array, crit: float) -> float:
	ps[0].other = ps[1].slots; ps[1].other = ps[0].slots; return dps(ps[0], crit) + dps(ps[1], crit)

func tune(ps: Array, inv: Dictionary, pots: Array, evals: int, crit: float) -> Array:
	## Returns [the best total, the two powers that gave it as saved].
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

func build(starts: Array, inv: Dictionary, pots: Array, evals: int, crit: float) -> Array:
	## The best a player gets out of everything they own, beginning with these two powers: what is in them is taken out of inv and pots first.
	var ps := starts.map(func(p): return Power.new(p.pot, p.slots)); var bag := inv.duplicate(); var spare := pots.duplicate()
	for p in ps: spare.erase(p.pot); for s in p.slots: if s != "": bag[s] = bag.get(s, 0) - 1; if bag[s] <= 0: bag.erase(s)
	return tune(ps, bag, spare, evals, crit)
