extends SceneTree
## Headless rules test:  godot --headless --path game -s tools/test_cast.gd
var fails := 0
var n := 0

func pw(slots: Array, o := {}) -> Power:
	var p := {"name": "t", "rar": 0, "shuffle": false, "casts": 1, "delay": 0.1, "rech": 0.5, "mana": 1000, "regen": 0, "cap": 12, "spread": 0.0, "always": "", "affix": {}}
	p.merge(o, true)
	return Power.new(p, slots)

func ids(shot: Array) -> Array:
	var a := []
	if shot.is_empty(): return a
	for p in shot[1]: a.append([Mods.at(p[0]).id, ids(p[3])] if p[3] != null else Mods.at(p[0]).id)
	return a

func ok(name: String, got, want) -> void:
	n += 1
	if str(got) != str(want):
		fails += 1
		print("FAIL ", name, "\n   got  ", got, "\n   want ", want)

func _init() -> void:
	var p := pw(["spark", "fire"])
	ok("sequence 1", ids(p.cast()), ["spark"])
	ok("no recharge mid deck", p.wait_rech, 0.0)
	ok("sequence 2", ids(p.cast()), ["fire"])
	ok("recharge at end", p.wait_rech, 0.5)
	p = pw(["dmg", "crit", "spark", "nail"])
	var s := p.cast()
	ok("mods stack onto next", [ids(s), s[0].dmg, s[0].crit], [["spark"], 10.0, 0.18])
	ok("mods don't leak", p.cast()[0], {})
	p = pw(["dmg", "x2", "spark", "nail", "ball"])
	s = p.cast()
	ok("mod before multicast hits both", [ids(s), s[0].dmg], [["spark", "nail"], 10.0])
	ok("rest of the deck", ids(p.cast()), ["ball"])
	p = pw(["spark_t", "fire", "nail"])
	ok("trigger payload", ids(p.cast()), [["spark", ["fire"]]].map(func(x): return ["spark_t", x[1]]))
	ok("after trigger", ids(p.cast()), ["nail"])
	p = pw(["dmg", "spark_t", "crit", "fire"])
	s = p.cast()
	ok("payload has its own mods", [s[0].has("crit"), s[1][0][3][0].has("crit"), s[1][0][3][0].has("dmg")], [false, true, false])
	p = pw(["spark_t", "x3", "fire", "nail", "ball"])
	ok("trigger into multicast", ids(p.cast()), [["spark_t", ["fire", "nail", "ball"]]])
	p = pw(["nail", "x2", "fire"])
	p.cast()
	ok("wraps for missing cards", ids(p.cast()), ["fire", "nail"])
	ok("wrap forces recharge", p.wait_rech > 0.0, true)
	p = pw(["add_t", "nail", "fire"])
	ok("add trigger", ids(p.cast()), [["nail", ["fire"]]])
	p = pw(["add_d", "nail", "x2", "fire", "ball"])
	s = p.cast()
	ok("last words kind", [s[1][0][1], ids(s)], [3, [["nail", ["fire", "ball"]]]])
	p = pw(["fire", "spark"], {"mana": 10})
	ok("skips unaffordable", ids(p.cast()), ["spark"])
	p = pw(["fire"], {"mana": 10})
	ok("fizzle", p.cast(), [])
	p = pw(["dup2", "fire"])
	ok("copy-paste", ids(p.cast()), ["fire", "fire"])
	p = pw(["dup3", "dmg", "spark"])
	s = p.cast()
	ok("reply all on modifier", [ids(s), s[0].dmg], [["spark"], 30.0])
	p = pw(["dup2", "spark_t", "fire", "ball"])
	ok("copied trigger draws again", ids(p.cast()), [["spark_t", ["fire"]], ["spark_t", ["ball"]]])
	p = pw(["fire", "gamma", "ball"])
	p.cast()
	ok("gamma copies last", ids(p.cast()), ["ball"])
	p = pw(["alpha", "sign", "ball"])
	ok("alpha copies first", ids(p.cast()), ["sign"])
	p = pw(["omega", "spark", "nail"])
	ok("omega", ids(p.cast()), ["spark", "nail"])
	p = pw(["spark", "nail"], {"casts": 2})
	ok("multi-cast potential", ids(p.cast()), ["spark", "nail"])
	p = pw(["spark"], {"always": "m_fire"})
	s = p.cast()
	ok("always cast modifier", [ids(s), s[0].el], [["spark"], 1])
	p = pw(["if_low", "fire", "spark"])
	ok("condition false skips", ids(p.cast()), ["spark"])
	p = pw(["if_low", "fire", "spark"]); p.cond.low = true
	ok("condition true plays", ids(p.cast()), ["fire"])
	p = pw(["p_shoes", "spark"])
	ok("passives never drawn", [ids(p.cast()), p.passives()], [["spark"], {"speed": 0.15}])
	p = pw(["saw0"])
	p.cast()
	ok("chainsaw zero delay", [p.wait_cast < 0.02, snappedf(p.wait_rech, 0.01)], [true, 0.33])
	p = pw(["spark_t", "rocket"])
	p.cast()
	ok("payload skips cast delay but not recharge", [snappedf(p.wait_cast, 0.01), snappedf(p.wait_rech, 0.01)], [0.15, 0.8])
	p = pw(["refresh", "spark"]); p.cast()
	ok("refresh skips the recharge", p.wait_rech, Power.MIN_LOOP)
	p = pw(["x3", "saw0", "mana", "refresh"]); var fired := 0
	for i in 600: p.tick(1.0 / 60.0); if p.ready() and not p.cast().is_empty(): fired += 1
	ok("a loop stays under 12 and a half rounds a second", [fired > 100, fired <= 125], [true, true])
	p = pw(["dup3", "omg", "spark"]); ok("copies of a multiplier add up", p.cast()[0].dmul, 7.0)
	p = pw(["dup3", "omg", "dup3", "glass", "sedan"]); ok("two copied multipliers", snappedf(p.cast()[0].dmul, 0.01), 32.2)
	p = pw(["glass", "glass", "spark"]); ok("two real cards still multiply", snappedf(p.cast()[0].dmul, 0.01), 4.84)
	p = pw(["if_low", "fire"]); ok("a gated last card stays gated", [p.cast(), p.cast(), p.cast()], [[], [], []])
	p = pw(["nail", "x2", "if_low", "fire"]); p.cast(); ok("gated inside a multicast", ids(p.cast()), ["nail"])
	p = pw(["nail", "x2", "if_low", "fire"]); p.cond.low = true; p.cast(); ok("open inside a multicast", ids(p.cast()), ["fire", "nail"])
	p = pw(["if_low", "fire", "spark"]); p.cast(); p.cond.low = true; ok("skipped only for that cast", ids(p.cast()), ["fire"])
	# estimates
	p = pw(["spark", "spark"], {"mana": 60, "regen": 10, "rech": 0.3}); var dry := p.sustained().dmg as float
	ok("a dry pool sustains less than the ideal round", [dry > 0.0, dry < 70.0], [true, true])
	p = pw(["heal"]); ok("healing is not damage", [p.sustained().dmg, p.sustained().heal > 0.0], [0.0, true])
	p = pw(["drone"]); ok("a drone counts every zap", Power.estimate(p.cast()).dmg > 200.0, true)
	p = pw(["dmg", "spark", "nail", "ball"], {"shuffle": true}); ok("shuffled estimate is stable", p.sustained().dmg, pw(["dmg", "spark", "nail", "ball"], {"shuffle": true}).sustained().dmg)
	p = pw(["omega", "omega", "x8", "x8", "dup3", "bees", "bees", "add_t"])
	var t0 := Time.get_ticks_usec()
	for i in 200: p.mana = 1000; p.cast()
	ok("pathological build bounded (<3 ms/cast)", (Time.get_ticks_usec() - t0) / 200 < 3000, true)
	# fuzz: random builds must never hang, exceed caps or lose cards
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	for i in 3000:
		var sl := []
		var pt := Mods.roll_potential(rng, rng.randf() * 6.0)
		for k in int(pt.cap): sl.append("" if rng.randf() < 0.15 else Mods.order[rng.randi() % Mods.order.size()])
		p = Power.new(pt, sl)
		for c in 6:
			p.tick(0.5)
			s = p.cast()
			var cards := p.deck.size() + p.discard.size()
			var want := 0
			for x in sl: want += 1 if x != "" and Mods.get_mod(x).type != Mods.T.PASSIVE else 0
			if cards != want: ok("fuzz card conservation " + str(sl), cards, want); break
	ok("preview groups", pw(["dmg", "spark", "nail"]).preview().map(func(c): return c.trace.map(func(t): return t[0])), [[0, 1], [2]])
	# potentials: every drop stays inside the range of its type, and the rolls really differ
	var bad := 0; var same := 0
	for kind in Mods.POT_KINDS.size(): for rar in 5:
		var b := Mods.pot_base(kind, rar); var seen := {}
		for i in 200:
			var pt := Mods.roll_type(rng, kind, rar); seen[str([pt.delay, pt.rech, pt.mana, pt.regen, pt.cap, pt.spread])] = true
			for a in ["delay", "rech", "mana", "regen", "cap", "spread"]: var g := Mods.pot_range(b, a); if pt[a] < g[0] - 0.001 or pt[a] > g[1] + 0.001 or typeof(pt[a]) != typeof(b[a]): bad += 1
			if Mods.pot_type(pt) != b: bad += 1
		if seen.size() < 190: same += 1
	ok("potential rolls stay in range and know their type", bad, 0); ok("same type, different rolls", same, 0)
	ok("starters have no type", [Mods.pot_type(Mods.starter_potential(false)), Mods.pot_type(Mods.starter_potential(true))], [{}, {}])
	print("modules: ", Mods.order.size(), "  checks: ", n, "  failures: ", fails)
	quit(1 if fails else 0)
