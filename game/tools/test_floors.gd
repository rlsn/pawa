extends SceneTree
## The endless part, by the numbers: difficulty over thousands of floors, what grows on the way, and whether the two stay together.
##   ./gd.sh --headless -s tools/test_floors.gd
var fails := 0
func check(what: String, ok: bool) -> void:
	print("  ok   " if ok else "  FAIL ", what)
	if not ok: fails += 1

func shot(w: String, slots := []) -> Dictionary:
	## One cast of a module by itself, by the forecast, with mana to spare.
	var pot := Mods.pot_base(0, 3); pot.mana = 1e6; pot.regen = 1e5; pot.cap = 8; var id := w.split("~")[0].get_slice("+", 0)
	var p := Power.new(pot, (slots if not slots.is_empty() else [id])); p.grow = {id: w}; p.cond.merge({"near": true}, true); return Power._run(p._sim(), 12.0, false)

func _init() -> void:
	await process_frame
	var F = load("res://core/floors.gd"); Mods.get_mod("spark"); var rng := RandomNumberGenerator.new(); rng.seed = 5
	# ---- difficulty
	var last := 0.0; var up := true; var fin := true; var jump := 0.0; var steps := []
	for f in range(1, 20001):
		var h: float = F.ramp(F.end(f)); up = up and h > last; fin = fin and is_finite(h)
		if f > 1: steps.append(h / last)
		last = h
	for i in 2000: jump = maxf(jump, F.ramp(i * 0.01 + 0.01) / F.ramp(i * 0.01))
	check("20000 floors, every one is tougher, no number breaks", up and fin); check("no wall: a floor is never twice as tough as the last (%.2f)" % steps.max(), steps.max() < 2.0)
	check("and each step is smaller than the one before", range(1, steps.size()).all(func(i): return steps[i] <= steps[i - 1] + 1e-9)); check("no jump between the city and the second floor (%.3f)" % jump, jump < 1.02)
	check("the last floor there can be is still a number", is_finite(F.ramp(F.end(999999999)) * 1e9) and F.ramp(F.end(999999999)) > 1e60); check("the first floor is what it was", is_equal_approx(F.ramp(4.0), 2.4 * pow(1.28, 4.0)))
	# ---- where the lift goes
	var bad := []; var seen := {}
	for w in ["a", "b", "c"]:
		for f in range(1, 300):
			var d: Array = F.doors(w, f); if str(d) != str(F.doors(w, f)): bad.append([w, f, "not the same"])
			if d[0].f != f + 1 or d[1].f != f + 1 or d[2].f < f + 2: bad.append([w, f, "numbers"])
			for q in d:
				if q.rules.size() != F.many(q.f) + int(q == d[2]): bad.append([w, f, "how many"])
				if F.APART.any(func(p): return p[0] in q.rules and p[1] in q.rules): bad.append([w, f, "together"])
				seen[q.gift] = true
				for r in q.rules: seen[r] = true
			if f < 7 and d[0].rules.any(func(r): return r in d[1].rules): bad.append([w, f, "no choice"])
	check("doors: always the same, always a choice, nothing that does not go together %s" % str(bad.slice(0, 4)), bad.is_empty()); check("every rule and every reward turns up", seen.size() == F.RULES.size() + F.GIFTS.size())
	F.put([12, ["hot", "from the future"], "nobody knows"]); check("what another version knows is left out", F.state() == [12, ["hot"], ""]); check("nonsense is refused", not F.fits([0, [], ""]) and not F.fits([2, "hot", ""]) and not F.fits(null) and not F.fits([NAN, [], ""])); F.clear()
	# ---- upgrades: never nothing, never worse
	var weak := []; var none := []; var n := 0
	for id in Mods.db:
		var b: Dictionary = Mods.db[id]; var a := Mods.get_mod(id + "+3"); n += 1
		if a.is_empty() or str(a).replace(a.key, "") == str(b): none.append(id)
		if Mods.is_shot(b) and b.d > 0.0 and shot(id + "+3").dmg < shot(id).dmg * 1.05: weak.append(id)
	check("%d modules can be upgraded, each gets something %s" % [n, str(none)], none.is_empty()); check("and every shot hits harder for it %s" % str(weak), weak.is_empty())
	var big := Mods.get_mod("fire+1000000"); check("a million upgrades are a number", is_finite(big.d) and big.d > 1e5)
	# ---- mergers
	var tried := 0; var wrong := []
	for id in Mods.db:
		for k in Mods.db:
			if not Mods.can_merge(id, k): continue
			tried += 1; var m := Mods.get_mod(Mods.word(id, 2, [k])); if m.is_empty() or m.own_ids != [k] or m.mana != Mods.get_mod(id + "+2").mana + int(Mods.db[k].mana * Mods.OWN_MANA): wrong.append([id, k])
	check("%d mergers, all of them make a module %s" % [tried, str(wrong.slice(0, 5))], tried > 4000 and wrong.is_empty())
	var t := Mods.get_mod("fire~add_t"); check("a trigger can be built in", t.tn == 1 and t.tk == Mods.get_mod("add_t").trig); check("what is built in works for that module alone", Mods.get_mod("fire~chain").own.get("chain", 0) > 0 and not Mods.get_mod("fire").has("own"))
	check("and does what the module would do in a slot", is_equal_approx(Mods.get_mod("fire~dmg").own.dmg, Mods.get_mod("dmg").m.dmg)); check("a word nobody can read is no module", Mods.get_mod("fire+x~chain").is_empty() and Mods.get_mod("fire~nothing").is_empty() and Mods.get_mod("nothing+3").is_empty())
	# ---- offers
	var short := 0; var odd := []; F.put([6, [], ""])
	for i in 400:
		var grown := {"fire": Mods.word("fire", 5, ["home"])}; var ps := [Power.new(Mods.pot_base(0, 3), ["dmg", "fire"]), Power.new(Mods.pot_base(0, 3), ["nade"])]; var l: Array = F.tickets(rng, ps, grown, ["cardio", "glass"] if i % 2 else [], i % 10 == 0)
		if l.size() != 3: short += 1
		for q in l: if l.count(q) > 1 or q == "merge:fire:home" or q.begins_with("merge:") and (not Mods.can_merge(q.get_slice(":", 1), q.get_slice(":", 2)) or Mods.astray(Mods.get_mod(q.get_slice(":", 2)).get("m", {}))): odd.append(q)
	check("a boss always has three offers (%d short), all of them good %s" % [short, str(odd.slice(0, 4))], short == 0 and odd.is_empty())
	var empty: Array = F.tickets(rng, [Power.new(Mods.pot_base(0, 3), []), Power.new(Mods.pot_base(0, 3), [])], {}, []); check("even for somebody with empty hands", not empty.is_empty()); F.clear()
	# ---- cores
	var pot := Mods.pot_base(0, 3); var was := pot.duplicate(true); for i in 400: Mods.charge(pot)
	check("a potential charged 400 times: %d mana, %.0f a second, waits %.3f s" % [pot.mana, pot.regen, pot.rech], is_finite(float(pot.mana)) and pot.mana > was.mana * 90 and pot.regen > was.regen * 90 and pot.rech > 0.0 and pot.rech < was.rech)
	print("failures: %d" % fails); quit(1 if fails else 0)
