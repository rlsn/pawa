extends SceneTree
## The endless part, by the numbers: difficulty over thousands of waves, what grows on the way, and whether the two stay together.
##   ./gd.sh --headless -s tools/test_floors.gd
var fails := 0
func check(what: String, ok: bool) -> void:
	print("  ok   " if ok else "  FAIL ", what)
	if not ok: fails += 1

func shot(w: String, slots := []) -> Dictionary:
	## One cast of a module by itself, by the forecast, with mana to spare.
	var pot := Mods.pot_base(0, 3); pot.mana = 1e6; pot.regen = 1e5; pot.cap = 8; var id := w.split("~")[0]
	var p := Power.new(pot, (slots if not slots.is_empty() else [id])); p.grow = {id: w}; p.cond.merge({"near": true}, true); return Power._run(p._sim(), 12.0, false)

func _init() -> void:
	await process_frame
	var F = load("res://core/floors.gd"); Mods.get_mod("spark"); var rng := RandomNumberGenerator.new(); rng.seed = 5
	# ---- difficulty
	var last := 0.0; var up := true; var fin := true; var jump := 0.0; var steps := []; F.put([1, [], ""])
	for w in range(1, 20001):
		var h: float = F.ramp(F.level(w)); up = up and h > last; fin = fin and is_finite(h)
		if w > 1: steps.append(h / last)
		last = h
	for i in 2000: jump = maxf(jump, F.ramp(i * 0.01 + 0.01) / F.ramp(i * 0.01))
	check("20000 waves, every one is tougher, no number breaks", up and fin); check("no wall: never more than a third on top at once (%.2f)" % steps.max(), steps.max() < 1.34)
	check("no jump where the levels of the map end (%.3f)" % jump, jump < 1.02); check("the last wave there can be is still a number", is_finite(F.ramp(F.level(999999999)) * 1e9) and F.ramp(F.level(999999999)) > 1e60); F.clear(); check("on the map health is exponential: from the third level on every one is the same step (x%.2f), up to the hidden places and beyond" % F.GROW, range(2, 14).all(func(l): return is_equal_approx(F.ramp(l + 1.0) / F.ramp(l), F.GROW))); check("and the first two lead up to it", is_equal_approx(F.build(0.0), F.NEW) and is_equal_approx(F.build(1.0) / F.build(0.0), F.build(2.0) / F.build(1.0)) and absf(F.build(1.9999) / F.build(2.0) - 1.0) < 0.001); F.put([1, [], ""])
	check("the first wave is as easy as the second region, the boss of wave 30 as hard as the city", absf(F.level(1) - 1.0) < 0.01 and absf(F.level(30) - 10.0) < 1.5); check("and from there on one level takes ten waves, however far", absf(F.level(130) - F.level(30) - 10.0) < 0.01 and absf(F.level(5030) - F.level(30) - 500.0) < 0.1); check("health still goes by the wave", is_equal_approx(F.far(F.level(100)), F.far_of(100)) and F.ramp(F.level(100)) > F.ramp(10.0) * 3.0); check("and back: which wave a level belongs to", range(1, 2000).all(func(w): return F.wave_at(F.level(w) + 1e-4) == F.first(w)))
	# ---- bosses, rules and pay, by five waves
	var bad := []; var seen := {}; var who := []
	for w in range(1, 111): if F.boss_of(w) != "": who.append(F.boss_of(w))
	check("every fifth wave is a boss, in the order of the map, twice around", who.size() == 22 and who.slice(0, 11) == Geo.ARENAS.map(func(a): return a.boss) and who.slice(11) == who.slice(0, 11))
	for world in ["a", "b", "c"]:
		var was := []
		for w in range(1, 1500, 5):
			var d: Array = F.deal(world, w, was); if str(d) != str(F.deal(world, w, was)): bad.append([world, w, "not the same"])
			if d[0] != w or d[1].size() != F.many(w / 5) or (d[2] == "") != (d[1].is_empty()): bad.append([world, w, "how many"])
			if F.APART.any(func(p): return p[0] in d[1] and p[1] in d[1]): bad.append([world, w, "together"])
			if d[1].size() < 3 and d[1].any(func(r): return r in was): bad.append([world, w, "twice in a row"])
			seen[d[2]] = true; was = d[1]
			for r in d[1]: seen[r] = true
	seen.erase(""); check("rules: always the same, nothing that does not go together %s" % str(bad.slice(0, 4)), bad.is_empty()); check("every rule and every reward turns up", seen.size() == F.RULES.size() + F.GIFTS.size())
	check("rules that ask for another way to fight wait until wave 36", range(1, 36, 5).all(func(w): return ["a", "b", "c", "d"].all(func(q): return F.deal(q, w)[1].all(func(r): return w >= F.LATER.get(r, 1)))))
	# ---- how hard things hit, for each 100 HP of somebody who has beaten every boss on the way there, and of somebody who has beaten none
	F.clear(); var on := range(11).map(func(l): return F.bite(l * 0.97 + 0.2) / (1.0 + (F.BODY + F.FOUND) * l)); var off := range(11).map(func(l): return F.bite(l * 0.85 + 0.2)); var big := range(11).map(func(l): return F.blow(l) / (1.0 + (F.BODY + F.FOUND) * l))
	print("  monsters hit %s, without a boss %s; bosses %s" % [on.map(func(v): return snappedf(v, 0.01)), off.map(func(v): return snappedf(v, 0.01)), big.map(func(v): return snappedf(v, 0.01))])
	var rises := range(10).map(func(i): return on[i + 1] - on[i]); check("a hit takes the same part of whoever belongs there, on every level (%.3f to %.3f apart)" % [rises.min(), rises.max()], rises.min() > -0.01 and rises.max() < 0.01); check("because damage is a straight line, as max HP is", range(1, 10).all(func(l): return is_equal_approx(F.blow(l + 1.0) - F.blow(l), F.blow(l) - F.blow(l - 1.0)))); check("level 5 is no place for somebody who has beaten nobody (%.2f times as hard as it should be)" % (off[4] / on[4]), off[4] > on[4] * 1.6 and off[4] > on[0] * 2.3)
	F.put([25, [], ""]); var w25: float = F.vigor(9.0); F.put([26, [], ""]); check("in the waves every boss counts once it is down", is_equal_approx(w25, 2.8) and is_equal_approx(F.vigor(9.0), 3.25)); F.put([26, [], "", 6]); F.put([27, [], ""]); check("and so do those from before the lift, for the whole run", is_equal_approx(F.vigor(9.0), 5.95) and F.state() == [27, [], "", 6] and F.fits(F.state())); F.clear()
	# ---- seals
	var per := []; var kinds := {}; var twice := 0; var lines := true; F.clear(); check("no seals on the map", Geo.ARENAS.all(func(a): return F.seals(a.boss).is_empty()))
	for w in range(5, 6000, 5):
		F.put([w, [], ""]); var b: String = F.boss_of(w); var l: Array = F.seals(b); F.put([maxi(w - 40, F.first(w)), [], ""]); if str(l) != str(F.seals(b)) or F.due(b) != w: twice += 100      # in town you hear the same
		if b != "algorithm": per.append([w, l.size()])
		for i in l.size(): kinds[l[i]] = true; twice += int(i > 0 and l[i] == l[i - 1]); var at: float = F.seal_at(i, l.size()); lines = lines and at > 0.0 and at < (1.0 if i == 0 else F.seal_at(i - 1, l.size()))
	check("seals: none before wave 60, then one more whenever the wave doubles", per.all(func(q): return q[1] == (0 if q[0] < 60 else 1 if q[0] < 120 else 2 if q[0] < 240 else 3 if q[0] < 480 else 4) or q[0] >= 960)); check("every kind turns up, never the same twice in a row", kinds.size() == F.SEALS.size() and twice == 0); check("they close one after the other", lines)
	F.put([60, [], ""]); var g0: Array = F.SEALS.keys().map(func(k): return F.seal_goal(k, 1)); F.put([600, [], ""]); var g1: Array = F.SEALS.keys().map(func(k): return F.seal_goal(k, 1))
	check("what they want grows slowly: %s, in wave 600 %s" % [str(g0), str(g1)], range(g0.size()).all(func(i): return g1[i] >= g0[i] and g1[i] < g0[i] * 2.5)); F.put([110, [], ""]); check("the last boss has one more", F.seals("algorithm").size() == 2)
	F.put([12, ["hot", "from the future"], "nobody knows"]); check("what another version knows is left out", F.state() == [12, ["hot"], "", 0]); check("nonsense is refused", not F.fits([-1, [], ""]) and not F.fits([2, "hot", ""]) and not F.fits(null) and not F.fits([NAN, [], ""])); F.clear(); check("the map is not endless", not F.endless() and F.lv(0) == 0 and F.n == 1)
	# ---- mergers
	var tried := 0; var wrong := []
	for id in Mods.db:
		for k in Mods.db:
			if not Mods.can_merge(id, k): continue
			tried += 1; var m := Mods.get_mod(Mods.word(id, [k])); if m.is_empty() or m.own_ids != [k] or m.mana != Mods.get_mod(id).mana + int(Mods.db[k].mana * Mods.OWN_MANA): wrong.append([id, k])
	check("%d mergers, all of them make a module %s" % [tried, str(wrong.slice(0, 5))], tried > 4000 and wrong.is_empty())
	var t := Mods.get_mod("fire~add_t"); check("a trigger can be built in", t.tn == 1 and t.tk == Mods.get_mod("add_t").trig); check("what is built in works for that module alone", Mods.get_mod("fire~chain").own.get("chain", 0) > 0 and not Mods.get_mod("fire").has("own"))
	check("and does what the module would do in a slot", is_equal_approx(Mods.get_mod("fire~dmg").own.dmg, Mods.get_mod("dmg").m.dmg)); check("a word nobody can read is no module", Mods.get_mod("fire+3").is_empty() and Mods.get_mod("fire+3~chain").is_empty() and Mods.get_mod("fire~nothing").is_empty() and Mods.get_mod("nothing~chain").is_empty())
	# ---- a shot inside of a shot
	var p := Power.new(Mods.pot_base(6, 3), ["fire"]); p.grow = {"fire": "fire~nail"}; var tree := p.cast(); var sub = tree[1][0][3]
	check("a shot can carry another one", sub != null and sub[1].size() == 1 and sub[1][0][0] == "nail" and sub[1][0][5] == Mods.CARGO and tree[1][0][1] == Mods.TRIG_HIT)
	p = Power.new(Mods.pot_base(6, 3), ["spark_t", "nail"]); p.grow = {"spark_t": "spark_t~nade"}; tree = p.cast(); check("next to what a trigger takes along", tree[1][0][3][1].map(func(q): return Mods.at(q[0]).id) == ["nail", "nade"])
	var bare := Power.new(Mods.pot_base(6, 3), ["fire"]); var full := Power.new(Mods.pot_base(6, 3), ["fire"]); full.grow = {"fire": "fire~nade"}
	check("and the forecast counts it", full.sustained().dmg > bare.sustained().dmg * 1.05); check("a swing or a turret carries nothing", not Mods.can_merge("bat", "decoy") and not Mods.can_merge("sentry", "fire") and not Mods.can_merge("fire", "bat"))
	# ---- what potentials learn
	var pt := Mods.pot_base(6, 2); for w in ["slot", "cast", "always:home", "always:dmg", "affix:fire", "affix:fire", "affix:crit"]: Mods.learn(pt, w)
	var pb := Mods.pot_base(6, 2); check("a potential learns", pt.cap == pb.cap + 1 and pt.casts == pb.casts + 1 and Mods.gifts(pt) == ["home", "dmg"] and Mods.bonus(pt.affix, "fire") == 2 and Mods.bonus(pt.affix, "crit") == 1 and pt.knows == 7)
	check("two fire bonuses add up", is_equal_approx(Mods.hot(pt.affix, Mods.FIRE), 1.6) and is_equal_approx(Mods.hot(pt.affix, Mods.ICE), 1.0) and Mods.AFFIX.all(func(q): return not q.has("more")))
	p = Power.new(pt, ["fire", "nail"]); tree = p.cast(); check("and all of it is in the cast", tree[0].get("home", 0.0) > 0.0 and tree[0].dmg == Mods.get_mod("dmg").m.dmg and tree[1].size() == 2)
	pt = Mods.pot_base(3, 2); F.mature(rng, pt, 400); check("one that has been charged 400 times is a number", is_finite(float(pt.mana)) and pt.up + pt.knows == 399)
	# ---- monsters
	var arms := func(f: int, elite: bool) -> int: F.put([f, [], ""]); return range(200).reduce(func(a, i): return a + F.arm(["dmg", "nail"], i, elite).get("nail", "").count("~"), 0)
	var some: Array = [arms.call(1, true), arms.call(60, false), arms.call(60, true), arms.call(300, true)]; F.clear()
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
	var short := 0; var odd := []; F.put([85, [], ""])
	for i in 400:
		var grown := {"fire": Mods.word("fire", ["home"])}; var ps := [Power.new(Mods.pot_base(0, 3), ["dmg", "fire"]), Power.new(Mods.pot_base(0, 3), ["nade"])]; var l: Array = F.tickets(rng, ps, grown, ["cardio", "glass"] if i % 2 else [], i % 10 == 0)
		if l.size() != 3: short += 1
		for q in l: if l.count(q) > 1 or q == "merge:fire:home" or q.begins_with("merge:") and (not Mods.can_merge(q.get_slice(":", 1), q.get_slice(":", 2)) or Mods.astray(Mods.get_mod(q.get_slice(":", 2)).get("m", {}))): odd.append(q)
		for q in l: if ":" in q and F.with(ps, grown, q) < F.force(ps) * F.LOSS: odd.append([q, "a trap"])
	check("a boss always has three offers (%d short), all of them good %s" % [short, str(odd.slice(0, 4))], short == 0 and odd.is_empty())
	# Second Opinion: five, however few perks are left
	short = 0; odd = []
	for i in 200:
		var ps := [Power.new(Mods.pot_base(4, 3), row), Power.new(Mods.pot_base(4, 3), row)]; var l: Array = F.tickets(rng, ps, {}, ["cardio", "glass", "crit", "vits", "luck", "dash"].slice(0, i % 7), i % 10 == 0, [], 0, 2)
		if l.size() != 5: short += 1
		for q in l: if l.count(q) > 1: odd.append(q)
	check("with Second Opinion it is five (%d short), none of them twice %s" % [short, str(odd.slice(0, 4))], short == 0 and odd.is_empty())
	var empty: Array = F.tickets(rng, [Power.new(Mods.pot_base(0, 3), []), Power.new(Mods.pot_base(0, 3), [])], {}, []); check("even for somebody with empty hands", not empty.is_empty()); F.clear()
	# ---- cores
	var pot := Mods.pot_base(0, 3); var was := pot.duplicate(true); for i in 400: Mods.charge(pot)
	check("a potential charged 400 times: %d mana, %.0f a second, waits %.3f s" % [pot.mana, pot.regen, pot.rech], is_finite(float(pot.mana)) and pot.mana > was.mana * 90 and pot.regen > was.regen * 90 and pot.rech > 0.0 and pot.rech < was.rech)
	print("failures: %d" % fails); quit(1 if fails else 0)
