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

# ---- the draw rules written down once more, on their own, to compare against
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
				bad += 1; if bad <= 3: print("differs: ", row, " casts ", casts, " mana ", full, " at cast ", c, "\n   ours  ", got, " ", p.mana, "\n   model ", want, " ", R.mana)
				break
	print("compared with the model: 4000 builds, %d wraps" % wraps); ok("4000 random builds cast exactly as the model does (%d wraps)" % wraps, bad, 0)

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
	ok("chainsaw zero delay", [is_equal_approx(p.wait_cast, Power.FASTEST), snappedf(p.wait_rech, 0.01)], [true, 0.33])
	p = pw(["spark_t", "rocket"])
	p.cast()
	ok("payload skips cast delay but not recharge", [snappedf(p.wait_cast, 0.01), snappedf(p.wait_rech, 0.01)], [0.15, 0.8])
	p = pw(["refresh", "spark"]); p.cast()
	ok("refresh clears recharge", p.wait_rech, 0.0)
	p = pw(["x2", "spark", "refresh", "nail"]); ok("refresh starts over", [ids(p.cast()), p.wait_rech, ids(p.cast())], [["spark"], 0.0, ["spark"]])
	p = pw(["x4", "spark", "nail", "refresh"], {"rech": 2.0}); ok("refresh inside a multicast plays the row again, once", [ids(p.cast()), snappedf(p.wait_rech, 0.01)], [["spark", "nail", "spark", "nail"], 1.16])
	p = pw(["dup2", "add_t", "nail", "fire"]); ok("add trigger counts once", ids(p.cast()), [["nail", ["fire"]]])
	p = pw(["omega", "add_t", "nail", "fire"]); p.cast(); ok("add trigger is logic", [Mods.get_mod("add_t").type, Mods.get_mod("add_tm").type, Mods.get_mod("dup3").type], [Mods.T.META, Mods.T.META, Mods.T.META])
	var free: Array = Mods.order.filter(func(q): var m := Mods.get_mod(q); return m.type == Mods.T.PROJ and not m.get("hidden", false) and m.rc <= 0.0 and not m.has("reach")); ok("every projectile but Blink, Legacy Code and what stays in your hand has recoil", free, ["blink", "legacycode"])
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
	ok("all-nighter preview uses the real pool", pw(["dmgm", "spark"], {"mana": 120}).preview()[0].dmg, 30.0)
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
	_starters()
	print("modules: ", Mods.order.size(), "  checks: ", n, "  failures: ", fails)
	quit(1 if fails else 0)

func _starters() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 11
	# starting powers: different for everybody, about equally strong, with modules anybody may own
	for right in [false, true]:
		var want: float = Power.FIRST_DPS[int(right)]; var kinds := {}; var builds := {}; var off := 0; var lo := 1e9; var hi := 0.0; var fell := 0; var base := Mods.starter_potential(right); var t1 := Time.get_ticks_usec()
		for i in 400:
			var w := Power.starter(right, rng); var r := w.rate(); lo = minf(lo, r[0]); hi = maxf(hi, r[0]); builds[str(w.slots)] = true
			if absf(r[0] / want - 1.0) > Power.FIRST_OFF + 0.001 or r[1] < 0.9 or w.pot.cap != base.cap or Mods.pot_type(w.pot) != base: off += 1
			if w.pot == base: fell += 1
			for a in ["delay", "rech", "mana", "regen", "spread"]: var g := Mods.pot_range(base, a); if w.pot[a] < g[0] - 0.001 or w.pot[a] > g[1] + 0.001: off += 1
			for s in w.slots: if s != "": kinds[s] = kinds.get(s, 0) + 1; if Mods.get_mod(s).rar > 1 or Mods.get_mod(s).get("hidden", false): off += 1
		print("starters ", "right" if right else "left", ": %d builds, %d-%d damage per second, %d fell back, %d us each  " % [builds.size(), lo, hi, fell, (Time.get_ticks_usec() - t1) / 400], kinds)
		ok("starters are fair", off, 0); ok("starters differ", builds.size() > 30 and fell < 4, true); ok("every first shot turns up", Power.FIRST_SHOTS[int(right)].filter(func(s): return not kinds.has(s)), [])
