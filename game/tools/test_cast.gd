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

# ---- Noita's draw rules written down once more, on their own, to compare against
var R := {}
func _r_take(wrap: bool) -> int:      # 1 played, 0 could not pay, -1 nothing there
	if R.deck.is_empty():
		if not wrap or R.stop: return -1
		R.deck = R.gone; R.gone = []; R.deck.sort(); R.reload = true
	if R.deck.is_empty(): return -1
	var i: int = R.deck.pop_front(); var m := Mods.get_mod(R.row[i])
	if m.mana > R.mana: R.gone.append(i); return 0
	R.mana = minf(R.mana - m.mana, R.cap); R.hand.append(i); _r_play(m); return 1
func _r_draw(n: int, wrap: bool) -> void:
	for _i in n:
		if _r_take(wrap) == 0: while not R.deck.is_empty(): if _r_take(wrap) == 1: break
func _r_play(m: Dictionary) -> void:
	var here: Array = R.out
	if m.id == "refresh":
		R.gone.append_array(R.hand); R.gone.append_array(R.deck); R.hand = []; R.deck = []
		if not R.stop: R.stop = true; R.deck = R.gone; R.gone = []; R.deck.sort()
	elif m.type == Mods.T.MOD: _r_draw(1, true)
	elif m.id == "myriad": _r_draw(R.deck.size(), true)
	elif m.type == Mods.T.MULTI: _r_draw(m.draw, true)
	elif m.tk == 0: here.append(m.id)
	else: R.out = []; _r_draw(m.tn, true); var sub: Array = R.out; R.out = here; here.append([m.id, sub] if not sub.is_empty() else m.id)
func _r_cast(casts: int) -> Array:
	R.out = []; R.hand = []; R.stop = false; R.reload = false; _r_draw(casts, false); R.gone.append_array(R.hand)
	var again: bool = R.reload or R.deck.is_empty()
	if again: R.gone.append_array(R.deck); R.deck = R.gone; R.gone = []; R.deck.sort()
	return [R.out, again]

func _model() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 11; var kinds := ["spark", "nail", "ball", "fire", "spark_t", "spark_2t", "spark_tm", "dmg", "crit", "mana", "x2", "x3", "x4", "myriad", "refresh"]; var bad := 0; var wraps := 0
	for b in 4000:
		var row := []; for k in 2 + rng.randi() % 9: row.append(kinds[rng.randi() % kinds.size()])
		var casts := 1 + rng.randi() % 3; var full := 400.0 if b % 2 else 45.0; var p := pw(row, {"casts": casts, "mana": full, "rech": 9.0}); R = {"row": row, "deck": range(row.size()), "gone": [], "mana": full, "cap": full}
		for c in 6:
			if c == 3: p.mana = full; R.mana = full
			p.wait_rech = 0.0; var got := [ids(p.cast()), p.wait_rech > 0.0]; var want := _r_cast(casts); wraps += int(R.reload)
			if str(got) != str(want) or p.mana != R.mana:
				bad += 1; if bad <= 3: print("differs: ", row, " casts ", casts, " mana ", full, " at cast ", c, "\n   ours  ", got, " ", p.mana, "\n   noita ", want, " ", R.mana)
				break
	print("compared with Noita: 4000 builds, %d wraps" % wraps); ok("4000 random builds cast exactly as in Noita (%d wraps)" % wraps, bad, 0)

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
	s = p.cast(); ok("divide by 2", [ids(s), s[0].dmg], [["fire", "fire"], -2.0])
	p = pw(["dup3", "dmg", "spark"])
	s = p.cast()
	ok("divide a modifier", [ids(s), s[0].dmg], [["spark"], 26.0])
	p = pw(["dup2", "spark_t", "fire", "ball"])
	ok("copied trigger draws again", ids(p.cast()), [["spark_t", ["fire"]], ["spark_t", ["ball"]]])
	p = pw(["fire", "gamma", "ball"])
	p.cast()
	ok("gamma copies last", ids(p.cast()), ["ball"])
	p = pw(["alpha", "sign", "ball"])
	ok("alpha copies first", ids(p.cast()), ["sign"])
	p = pw(["omega", "spark", "nail"])
	ok("omega", ids(p.cast()), ["spark", "nail"])
	p = pw(["div4", "dup2", "spark", "nail"]); s = p.cast()
	ok("divides multiply", [ids(s).count("spark"), s[1].size(), s[0].dmg], [8, 8, -8.0]); ok("divide uses one card", ids(p.cast()), ["nail"])
	p = pw(["div10", "div10", "spark"]); ok("divides stop at the limit", p.cast()[1].size(), Power.MAX_PROJ)
	p = pw(["div10", "omg", "spark"]); ok("damage has a ceiling", p.cast()[0].dmul, 60.0)
	p = pw(["tau", "spark", "nail"]); ok("tau copies the next two", ids(p.cast()), ["spark", "nail"]); ok("tau leaves them in the row", [ids(p.cast()), ids(p.cast())], [["spark"], ["nail"]])
	p = pw(["tau", "dmg", "crit", "spark"]); s = p.cast(); ok("tau doubles the modifiers after it", [ids(s), s[0].dmg, s[0].crit], [["spark"], 20.0, 0.36])
	p = pw(["mu", "spark", "dmg", "crit", "nail"]); s = p.cast(); ok("mu gathers modifiers", [ids(s), s[0].dmg, s[0].crit], [["spark"], 10.0, 0.18])
	p = pw(["phi", "spark", "dmg", "boom", "nail"]); s = p.cast(); ok("phi gathers shots", [ids(s), s[0]], [["spark", "nail"], {}])
	p = pw(["sigma", "spark", "boom", "cryo"]); ok("sigma gathers blasts, then casts", ids(p.cast()), ["boom", "cryo", "spark"])
	p = pw(["zeta", "spark"]); p.other = ["fire", "", "p_shoes"]; ok("zeta takes from the other power", ids(p.cast()), ["fire"])
	p = pw(["zeta", "spark"]); p.other = ["dmg"]; s = p.cast(); ok("zeta modifier lands on the next shot", [ids(s), s[0].dmg], [["spark"], 10.0])
	p = pw(["omega", "spark_t", "nail", "x2"]); ok("copies draw nothing", ids(p.cast()), ["spark_t", "nail"]); ok("and use nothing up", ids(p.cast()), [["spark_t", ["nail"]]])
	p = pw(["alpha", "omega", "spark"]); s = p.cast(); ok("greek copies greek, but not forever", [ids(s).count("spark") >= 1, s[1].size() < 12], [true, true])
	p = pw(["x3", "spark", "nail", "echo", "ball"]); ok("echo repeats the cast", ids(p.cast()), ["spark", "nail", "spark", "nail", "ball"])
	p = pw(["rand3", "spark", "nail"]); s = p.cast(); ok("same again", [s[1].size(), ids(s)[0] == ids(s)[1] and ids(s)[1] == ids(s)[2]], [3, true])
	p = pw(["randx", "spark", "nail"]); ok("lucky dip", p.cast()[1].size(), 3)
	p = pw(["spark", "myriad", "nail", "ball", "fire"]); p.cast(); ok("everyone now", ids(p.cast()), ["nail", "ball", "fire"])
	var branch := ["if_low", "fire", "nail", "if_else", "ball", "frost", "if_end", "spark"]
	p = pw(branch); ok("condition false plays the other branch", [ids(p.cast()), ids(p.cast()), ids(p.cast())], [["ball"], ["frost"], ["spark"]])
	p = pw(branch); p.cond.low = true; ok("condition true skips the other branch", [ids(p.cast()), ids(p.cast()), ids(p.cast())], [["fire"], ["nail"], ["spark"]])
	p = pw(["if_low", "fire", "nail", "if_end", "spark"]); ok("end if covers several", ids(p.cast()), ["spark"])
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
	p = pw(["x3", "saw0", "mana", "refresh"]); var fired := 0
	for i in 600: p.tick(1.0 / 60.0); if p.ready() and not p.cast().is_empty(): fired += 1
	ok("a loop stays under 12 and a half rounds a second", [fired > 100, fired <= 125], [true, true])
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
	ok("refresh clears recharge", p.wait_rech, 0.0)
	p = pw(["x2", "spark", "refresh", "nail"]); ok("refresh starts over", [ids(p.cast()), p.wait_rech, ids(p.cast())], [["spark"], 0.0, ["spark"]])
	p = pw(["x4", "spark", "nail", "refresh"], {"rech": 2.0}); ok("refresh inside a multicast plays the row again, once", [ids(p.cast()), snappedf(p.wait_rech, 0.01)], [["spark", "nail", "spark", "nail"], 1.16])
	p = pw(["dup2", "add_t", "nail", "fire"]); ok("add trigger counts once", ids(p.cast()), [["nail", ["fire"]]])
	p = pw(["omega", "add_t", "nail", "fire"]); p.cast(); ok("add trigger is logic", [Mods.get_mod("add_t").type, Mods.get_mod("add_tm").type, Mods.get_mod("dup3").type], [Mods.T.META, Mods.T.META, Mods.T.META])
	var free: Array = Mods.order.filter(func(q): var m := Mods.get_mod(q); return m.type == Mods.T.PROJ and not m.get("hidden", false) and m.rc <= 0.0); ok("every projectile but Blink has recoil", free, ["blink"])
	ok("no static has recoil", Mods.order.filter(func(q): return Mods.get_mod(q).type == Mods.T.STATIC and Mods.get_mod(q).rc != 0.0), [])
	p = pw(["rc_up", "x2", "buck", "rocket"]); ok("recoil adds up over a cast", snappedf(Mods.recoil(p.cast()), 0.01), 20.0)
	p = pw(["rc_off", "buck"]); ok("recoil never goes below zero", Mods.recoil(p.cast()), 0.0)
	p = pw(["rc_up", "boom"]); ok("kickback works on a static", Mods.recoil(p.cast()), 9.0)
	p = pw(["spark_t", "rocket"]); ok("payloads do not kick", snappedf(Mods.recoil(p.cast()), 0.01), 0.6)
	p = pw(["rc_up", "rc_dmg", "nail"]); ok("newton turns recoil into damage", snappedf(p.cast()[0].dmul, 0.001), 1.49)
	# damage, crit and speed
	p = pw(["dmgm", "spark"], {"mana": 300}); s = p.cast(); ok("all-nighter burns half", [s[0].dmg, p.mana], [50.0, 145.0])
	p = pw(["dmgr", "spark"]); var rolls := {}; for i in 40: rolls[p.cast()[0].dmg] = true
	ok("performance review varies within its range", [rolls.size() > 10, rolls.keys().min() >= -10.0, rolls.keys().max() <= 40.0], [true, true, true])
	ok("all-nighter preview uses the real pool", snappedf(pw(["dmgm", "spark"], {"mana": 120}).preview()[0].est.dmg, 0.1), 31.5)      # 30 and the usual 5% crits
	# wrapping, rule by rule
	p = pw(["spark", "crit", "fire"], {"mana": 10}); p.cast(); p.mana = 10; ok("no wrap when the last card is too dear", [p.cast(), p.wait_rech > 0.0], [[], true])
	p = pw(["ball", "myriad", "dmg", "nail"]); p.cast(); ok("everyone now can wrap", ids(p.cast()), ["nail", "ball"])
	p = pw(["spark", "dup2"]); p.cast(); ok("divide at the end does nothing", [p.cast(), p.wait_rech > 0.0], [[], true])
	p = pw(["spark", "tau"]); p.cast(); ok("tau at the end does nothing", p.cast(), [])
	p = pw(["spark", "add_t", "nail"]); p.cast(); ok("no trigger without a shot after it", ids(p.cast()), ["nail"])
	p = pw(["if_low", "fire", "if_else", "nail", "if_end"]); p.cond.low = true; ok("the other branch leaves at once", [ids(p.cast()), p.wait_rech > 0.0, ids(p.cast())], [["fire"], true, ["fire"]])
	p = pw(["saw0", "x2", "spark"]); p.cast(); s = p.cast(); ok("the wiki's own example", [ids(s), p.wait_rech > 0.0], [["spark", "saw0"], true])
	p = pw(["nail", "ball", "x3", "spark"]); p.cast(); p.cast(); p.cast(); ok("leftovers go back after a wrap", ids(p.cast()), ["nail"])
	p = pw(["nail", "x2", "fire"], {"casts": 2}); ok("the potential's own draws never wrap", ids(p.cast()), ["nail", "fire"])
	_model()
	p = pw(["omega", "div10", "omega", "echo", "mu", "tau", "x8", "dup3", "bees", "bees", "phi", "add_t"])
	var t0 := Time.get_ticks_usec()
	for i in 200: p.mana = 1000; p.cast()
	ok("pathological build bounded (<3 ms/cast)", (Time.get_ticks_usec() - t0) / 200 < 3000, true)
	# fuzz: random builds must never hang, exceed caps or lose cards
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	for i in 3000:
		var sl := []
		var pt := Mods.roll_potential(rng, rng.randf() * 6.0)
		for k in int(pt.cap): sl.append("" if rng.randf() < 0.15 else Mods.order[rng.randi() % Mods.order.size()])
		p = Power.new(pt, sl); p.other = sl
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
	_why()
	print("modules: ", Mods.order.size(), "  checks: ", n, "  failures: ", fails)
	quit(1 if fails else 0)

# ---- what the editor tells you about a build
func _at(slots: Array, o := {}) -> Power: var p := Mods.starter_potential(false).duplicate(); p.merge(o, true); return Power.new(p, slots)
func _codes(p: Power, i: int) -> Array: return Why.look(p)[i].why.map(func(w): return w[0])
func _tells(name: String, slots: Array, i: int, st: int, code: String, o := {}) -> void:
	var p := _at(slots, o); var l: Dictionary = Why.look(p)[i]; ok("why: %s (%s)" % [name, l], [l.st, code in _codes(p, i)], [st, true])

func _why() -> void:
	const RICH := {"mana": 2000, "regen": 900, "cap": 12}
	# order matters, and why
	ok("why: three orders of the same modules", [["dmg", "spark", "spark"], ["spark", "dmg", "spark"], ["spark", "spark", "dmg"]].map(func(s): return snappedf(_at(s).sustained().dmg, 0.1)), [56.0, 61.0, 60.0])
	_tells("the last delay hides behind the recharge", ["dmg", "spark", "spark"], 2, Why.WORKS, "cd_free"); ok("why: the first cast pays for its delay", _codes(_at(["dmg", "spark", "spark"]), 0), ["ok"])
	_tells("a modifier at the end borrows the first shot", ["spark", "spark", "dmg"], 2, Why.WORKS, "borrow"); ok("why: and says which", Why.look(_at(["spark", "spark", "dmg"]))[2].why[0], ["borrow", 0]); _tells("the borrowed one plays twice", ["spark", "spark", "dmg"], 0, Why.WORKS, "lent")
	# more modules, less damage
	var a := _at(["spark", "spark", "fire"]).sustained(); var b := _at(["spark", "spark", "fire", "fire"]).sustained(); var parts := Why.split(a, b); var sum: float = parts.reduce(func(n, q): return n + q[3], 0.0)
	ok("why: a second fireball costs damage", [snappedf(a.dmg, 0.1), snappedf(b.dmg, 0.1)], [88.7, 87.9]); ok("why: the causes add up", absf(sum - (b.dmg - a.dmg)) < 0.001, true)
	ok("why: more a round, but slower and short of mana", parts.map(func(q): return [q[0], int(signf(q[3]))]), [["round", 1], ["time", -1], ["keep", -1]])
	for k in [2, 3]: _tells("a fireball that cannot be paid", ["spark", "spark", "fire", "fire"], k, Why.PARTLY, "mana")
	_tells("a modifier that starves its own shot", ["pierce", "fire"], 0, Why.PARTLY, "short_mana"); _tells("more than the pool holds", ["nuke", "spark"], 0, Why.NOT, "mana_big")
	# small number, good module
	_tells("bounce", ["bounce", "spark", "spark"], 0, Why.WORKS, "does"); ok("why: what bounce does", Why.look(_at(["bounce", "spark", "spark"]))[0].why[0], ["does", "bounce"]); _tells("pierce", ["pierce", "spark", "spark"], 0, Why.WORKS, "crowd")
	var l := _at(["laser", "laser"]).sustained(); ok("why: a laser goes through three of the group", [snappedf(l.dmg, 0.1), snappedf(l.pack / l.dmg, 0.1)], [50.4, 3.0])
	var sp: Dictionary = Power.estimate(pw(["split", "spark"]).cast()); ok("why: splitting hits again", snappedf(sp.dmg / 10.5, 0.01), 2.26)
	# modules that do nothing where they are
	_tells("faster than the recharge", ["quick", "spark"], 0, Why.NOT, "cd_lost"); _tells("recharge in an early cast", ["rech", "spark", "spark"], 0, Why.PARTLY, "rt_early", RICH); ok("why: recharge in the last cast", _codes(_at(["spark", "rech", "spark"], RICH), 1), ["ok"])
	_tells("divide at the end", ["spark", "dup3"], 1, Why.NOT, "div_end", RICH); _tells("nothing to copy", ["spark", "sigma"], 1, Why.NOT, "copy_none", RICH); _tells("trigger without a shot", ["spark", "add_t"], 1, Why.NOT, "trig_none", RICH); _tells("trigger with nothing to set off", ["spark_t"], 0, Why.PARTLY, "load_none", RICH)
	_tells("a condition that does not hold", ["if_low", "dmg", "spark"], 1, Why.PARTLY, "cond"); _tells("every other cast", ["if_alt", "dmg", "spark"], 1, Why.PARTLY, "cond_some", RICH); _tells("cut off by Refresh", ["x2", "spark", "refresh", "nail"], 3, Why.NOT, "cut", RICH)
	_tells("the same thing twice", ["phase", "phase", "spark"], 1, Why.NOT, "dup", RICH); _tells("but once is fine", ["phase", "phase", "spark"], 0, Why.WORKS, "does", RICH); _tells("homing on a laser", ["home", "laser"], 0, Why.NOT, "deaf", RICH); _tells("speed on a blast", ["fast", "boom"], 0, Why.PARTLY, "deaf_part", RICH)
	_tells("past the limit in part", ["omg", "omg", "omg", "omg", "spark"], 3, Why.PARTLY, "cap_part", RICH); _tells("past the limit", ["omg", "omg", "omg", "omg", "glass", "spark"], 4, Why.NOT, "cap", RICH); _tells("critical beyond certain", ["crit2", "crit2", "crit2", "crit", "spark"], 3, Why.NOT, "crit_full", RICH); _tells("critical up to certain", ["crit2", "crit2", "crit2", "spark"], 2, Why.PARTLY, "cap_part", RICH)
	_tells("64 shots", ["div10", "div10", "spark"], 2, Why.PARTLY, "many_shots", RICH); _tells("dividing past 100", ["div10", "div10", "dup2", "spark"], 2, Why.PARTLY, "div_cap", RICH); _tells("the other branch", ["if_alt", "dmg", "if_else", "nail", "if_end", "spark"], 3, Why.PARTLY, "else", RICH)
	for q in [["copies of copies", ["omega", "omega", "omega", "spark"], "deep"], ["400 modules", ["div10", "div10", "omega", "dmg", "dmg", "dmg", "dmg", "dmg", "dmg", "dmg", "dmg", "spark"], "many_plays"]]: var p := _at(q[1], RICH); ok("why: " + q[0], range(q[1].size()).any(func(i): return q[2] in _codes(p, i)), true)
	_tells("a blast that comes late", ["pierce", "fire"], 0, Why.PARTLY, "blast_late", RICH); _tells("full pool", ["mana", "spark"], 0, Why.NOT, "full", RICH)
	# telling changes nothing, and never runs out of words
	var rng := RandomNumberGenerator.new(); rng.seed = 5; var all := Mods.order.filter(func(id): return not Mods.db[id].get("hidden", false)); var bad := []; var seen := {}
	for n2 in 700:
		var row := []; for k in 1 + rng.randi() % 9: row.append(all[rng.randi() % all.size()])
		var o := {"mana": 60 + rng.randi() % 900, "regen": 10 + rng.randi() % 300, "cap": 10, "casts": 1 + rng.randi() % 2, "shuffle": rng.randf() < 0.2}; var p := _at(row, o); p.other = ["spark", "dmg", "boom"]
		var q := [p._sim(), p._sim()]; q[1].tell = true
		for c in 6:
			var t := [str(q[0].cast()), str(q[1].cast())]; if t[0] != t[1] or q[0].mana != q[1].mana or q[0].wait_cast != q[1].wait_cast or q[0].wait_rech != q[1].wait_rech: bad.append(["differs", row])
			for s in q: s.tick(maxf(s.wait_cast, s.wait_rech))
		var s := p.sustained(); if absf(s.round / s.time * s.keep - s.dmg) > 0.01 * maxf(s.dmg, 1.0) and s.round > 0.01: bad.append(["does not add up", row])
		if s.pack < s.dmg - 0.01: bad.append(["a group takes less than one", row, s.pack, s.dmg])
		var w := Why.look(p)
		for i in row.size():
			if not w.has(i) or w[i].why.is_empty(): bad.append(["no word on", row, i]); continue
			for r in w[i].why: seen[r[0]] = true; if not Why.SAYS.has(r[0]): bad.append(["unknown", r])
			if w[i].st != Why.WORKS and w[i].why[0][0] == "ok": bad.append(["no reason", row, i])
	ok("why: 700 random builds", bad.slice(0, 4), []); print("reasons met: %d of %d, not met: %s" % [seen.size(), Why.SAYS.size(), Why.SAYS.keys().filter(func(k): return not seen.has(k))])
