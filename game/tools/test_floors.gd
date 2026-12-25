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
	check("rules that ask for another way to fight wait for floor 8", range(1, 7).all(func(f): return ["a", "b", "c", "d"].all(func(w): return F.doors(w, f).slice(0, 2).all(func(q): return q.rules.all(func(r): return q.f >= F.LATER.get(r, 1))))))
	# ---- seals
	var names := []; for a in Geo.ARENAS: names.append(a.boss)
	var per := []; var kinds := {}; var twice := 0; var lines := true
	for f in [1, 4, 5, 9, 10, 20, 40, 100, 5000]:
		F.put([f, [], ""]); per.append(F.seals("hoa").size())
		for b in names:
			var l: Array = F.seals(b); if str(l) != str(F.seals(b)): twice += 100
			for i in l.size(): kinds[l[i]] = true; twice += int(i > 0 and l[i] == l[i - 1]); var at: float = F.seal_at(i, l.size()); lines = lines and at > 0.0 and at < (1.0 if i == 0 else F.seal_at(i - 1, l.size()))
	check("seals: none below floor 5, then one more for every doubling %s" % str(per), per == [0, 0, 1, 1, 2, 3, 4, 5, 10]); check("every kind turns up, never the same twice in a row", kinds.size() == F.SEALS.size() and twice == 0); check("they close one after the other", lines)
	F.put([5, [], ""]); var g0: Array = F.SEALS.keys().map(func(k): return F.seal_goal(k, 1)); F.put([100, [], ""]); var g1: Array = F.SEALS.keys().map(func(k): return F.seal_goal(k, 1))
	check("what they want grows slowly: %s, on floor 100 %s" % [str(g0), str(g1)], range(g0.size()).all(func(i): return g1[i] > g0[i] and g1[i] < g0[i] * 2.5)); check("the last boss has one more", F.seals("algorithm").size() == F.seals("hoa").size() + 1)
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
	check("what is built in stays as it is printed", is_equal_approx(Mods.get_mod("fire+10~dmg").own.dmg, Mods.get_mod("dmg").m.dmg))
	# ---- a shot inside of a shot
	var p := Power.new(Mods.pot_base(6, 3), ["fire"]); p.grow = {"fire": "fire+5~nail"}; var tree := p.cast(); var sub = tree[1][0][3]
	check("a shot can carry another one", sub != null and sub[1].size() == 1 and sub[1][0][0] == "nail+5" and sub[1][0][5] == Mods.CARGO and tree[1][0][1] == Mods.TRIG_HIT)
	p = Power.new(Mods.pot_base(6, 3), ["spark_t", "nail"]); p.grow = {"spark_t": "spark_t~nade"}; tree = p.cast(); check("next to what a trigger takes along", tree[1][0][3][1].map(func(q): return Mods.at(q[0]).id) == ["nail", "nade"])
	var bare := Power.new(Mods.pot_base(6, 3), ["fire"]); var full := Power.new(Mods.pot_base(6, 3), ["fire"]); full.grow = {"fire": "fire~nade"}
	check("and the forecast counts it", full.sustained().dmg > bare.sustained().dmg * 1.05); check("a swing or a turret carries nothing", not Mods.can_merge("bat", "decoy") and not Mods.can_merge("sentry", "fire") and not Mods.can_merge("fire", "bat"))
	check("whoever carries a shot costs more to upgrade", F.cost("fire", 3, ["nuke"]) > F.cost("fire", 3) and F.cost("fire", 3, ["dmg3"]) == F.cost("fire", 3))
	# ---- what potentials learn
	var pt := Mods.pot_base(6, 2); for w in ["slot", "cast", "always:home", "always:dmg", "affix:fire", "affix:fire", "affix:crit"]: Mods.learn(pt, w)
	var pb := Mods.pot_base(6, 2); check("a potential learns", pt.cap == pb.cap + 1 and pt.casts == pb.casts + 1 and Mods.gifts(pt) == ["home", "dmg"] and Mods.bonus(pt.affix, "fire") == 2 and Mods.bonus(pt.affix, "crit") == 1 and pt.knows == 7)
	check("two fire bonuses add up", is_equal_approx(Mods.hot(pt.affix, Mods.FIRE), 1.6) and is_equal_approx(Mods.hot(pt.affix, Mods.ICE), 1.0) and Mods.AFFIX.all(func(q): return not q.has("more")))
	p = Power.new(pt, ["fire", "nail"]); tree = p.cast(); check("and all of it is in the cast", tree[0].get("home", 0.0) > 0.0 and tree[0].dmg == Mods.get_mod("dmg").m.dmg and tree[1].size() == 2)
	pt = Mods.pot_base(3, 2); F.mature(rng, pt, 400); check("one from floor 400 is a number", is_finite(float(pt.mana)) and pt.up + pt.knows == 399)
	# ---- monsters
	var arms := func(f: int, elite: bool) -> int: F.put([f, [], ""]); return range(200).reduce(func(a, i): return a + F.arm(["dmg", "nail"], i, elite).get("nail", "").count("~"), 0)
	var some: Array = [arms.call(1, true), arms.call(4, false), arms.call(4, true), arms.call(40, true)]; F.clear()
	check("monsters build things into their shots, more of it further up %s" % str(some), some[0] == 0 and some[1] > 20 and some[2] > some[1] and some[3] > some[2])
	# ---- the three stages
	var few := [Power.new(Mods.pot_base(4, 3), ["fire", "nail"]), Power.new(Mods.pot_base(4, 3), ["nade"])]; var row := ["dmg", "fire", "crit", "nail", "home", "nade", "dmg2", "spark", "big"]; var many := [Power.new(Mods.pot_base(4, 3), row), Power.new(Mods.pot_base(4, 3), row)]; var got := [{}, {}, {}]
	for i in 200:
		for j in 3:
			var l: Array = F.tickets(rng, few if j == 0 else many, {} if j < 2 else {"fire": "fire" + "~chain~crit".repeat(8)}, ["cardio", "glass", "crit", "vits"])
			for q in l: var kind: String = "perk" if not ":" in q else ("cargo" if q.begins_with("merge") and Mods.is_shot(Mods.db[q.get_slice(":", 2)]) else q.get_slice(":", 0)); got[j][kind] = got[j].get(kind, 0) + 1
	check("who still looks for modules gets perks %s" % str(got[0]), got[0] == {"perk": 600}); check("a full build gets a perk, a potential and a merger %s" % str(got[1]), got[1].perk == 200 and got[1].core == 200 and got[1].merge == 200)
	check("and one that has come far gets shots inside of shots %s" % str(got[2]), got[2].get("cargo", 0) > 30)
	# ---- offers
	var short := 0; var odd := []; F.put([6, [], ""])
	for i in 400:
		var grown := {"fire": Mods.word("fire", 5, ["home"])}; var ps := [Power.new(Mods.pot_base(0, 3), ["dmg", "fire"]), Power.new(Mods.pot_base(0, 3), ["nade"])]; var l: Array = F.tickets(rng, ps, grown, ["cardio", "glass"] if i % 2 else [], i % 10 == 0)
		if l.size() != 3: short += 1
		for q in l: if l.count(q) > 1 or q == "merge:fire:home" or q.begins_with("merge:") and (not Mods.can_merge(q.get_slice(":", 1), q.get_slice(":", 2)) or Mods.astray(Mods.get_mod(q.get_slice(":", 2)).get("m", {}))): odd.append(q)
		for q in l: if ":" in q and F.with(ps, grown, q) < F.force(ps) * F.LOSS: odd.append([q, "a trap"])
	check("a boss always has three offers (%d short), all of them good %s" % [short, str(odd.slice(0, 4))], short == 0 and odd.is_empty())
	var empty: Array = F.tickets(rng, [Power.new(Mods.pot_base(0, 3), []), Power.new(Mods.pot_base(0, 3), [])], {}, []); check("even for somebody with empty hands", not empty.is_empty()); F.clear()
	# ---- cores
	var pot := Mods.pot_base(0, 3); var was := pot.duplicate(true); for i in 400: Mods.charge(pot)
	check("a potential charged 400 times: %d mana, %.0f a second, waits %.3f s" % [pot.mana, pot.regen, pot.rech], is_finite(float(pot.mana)) and pot.mana > was.mana * 90 and pot.regen > was.regen * 90 and pot.rech > 0.0 and pot.rech < was.rech)
	print("failures: %d" % fails); quit(1 if fails else 0)
