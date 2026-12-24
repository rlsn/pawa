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

# ---- the draw rules written down once more, on their own, to compare against. They are Noita's, with one difference on purpose:
# a modifier, multicast or trigger is only paid when what it leads to can be paid as well, otherwise the whole group sits out.
var R := {}
func _r_end(l: Array, k: int) -> int:      # where the group that starts at k is over
	if k >= l.size(): return k
	var m := Mods.get_mod(R.row[l[k]])
	if m.type == Mods.T.MOD: return _r_end(l, k + 1)
	var e := k + 1; if m.id == "myriad": return maxi(R.left + 1, e)
	for _i in _r_n(m): e = _r_end(l, e)
	return mini(e, l.size())
func _r_n(m: Dictionary) -> int: return m.draw if m.type == Mods.T.MULTI else (m.tn if m.get("tk", 0) != 0 else 0)
func _r_pay(l: Array, k: int, have: float) -> float:      # mana left after the group, below zero when it cannot be paid
	var m := Mods.get_mod(R.row[l[k]]); if m.mana > have: return -1.0
	have = minf(have - m.mana, R.cap); if k + 1 >= l.size(): return have
	if m.type == Mods.T.MOD: return _r_pay(l, k + 1, have)
	if m.id == "myriad": l = l.slice(0, maxi(R.left + 1, k + 1)); if l.size() == k + 1: return have
	var e := k + 1; var any := false; var n2: int = l.size() if m.id == "myriad" else _r_n(m); if n2 == 0: return have
	for _i in n2:
		if e >= l.size(): break
		var r := _r_pay(l, e, have); if r >= 0.0: have = r; any = true
		e = _r_end(l, e)
	return have if any or e == k + 1 else -1.0
func _r_take(wrap: bool) -> int:      # 1 played, 0 could not pay, -1 nothing there
	if R.deck.is_empty():
		if not wrap or R.stop or R.shut: return -1
		R.deck = R.gone; R.gone = []; R.deck.sort(); R.reload = true
	if R.deck.is_empty(): return -1
	var i: int = R.deck.pop_front(); var m := Mods.get_mod(R.row[i])
	if m.type in [Mods.T.MOD, Mods.T.MULTI] or m.get("tk", 0) != 0:
		var l: Array = [i] + R.deck; R.left = R.deck.size(); var more: Array = R.gone.duplicate(); more.sort(); if not R.stop and not R.shut: l.append_array(more)
		if _r_pay(l, 0, R.mana) < 0.0:
			for k in l.slice(0, _r_end(l, 0)): if k == i or R.deck.has(k): R.deck.erase(k); R.gone.append(k)
			R.dry = true; return 0
	elif m.mana > R.mana: R.gone.append(i); R.dry = true; return 0
	R.mana = minf(R.mana - m.mana, R.cap); R.hand.append(i); _r_play(m); return 1
func _r_draw(n: int, wrap: bool) -> void:
	for _i in n:
		var had: float = R.mana; var shots: int = R.shots; var dry: bool = R.dry; R.dry = false
		if _r_take(wrap) == 0: while not R.deck.is_empty(): if _r_take(wrap) == 1: break
		if R.dry and R.shots == shots: R.mana = maxf(R.mana, had)
		R.dry = R.dry or dry
func _r_play(m: Dictionary) -> void:
	var here: Array = R.out
	if m.id == "refresh":
		if not R.stop or R.shots > 0: R.gone.append_array(R.hand); R.gone.append_array(R.deck); R.hand = []; R.deck = []
		if not R.stop: R.stop = true; R.deck = R.gone; R.gone = []; R.deck.sort()
		if R.shots == 0: _r_draw(1, false)
	elif m.type == Mods.T.MOD: _r_draw(1, true)
	elif m.id == "myriad": var was: bool = R.shut; R.shut = true; _r_draw(R.deck.size(), true); R.shut = was
	elif m.type == Mods.T.MULTI: _r_draw(m.draw, true)
	elif m.tk == 0: here.append(m.id); R.shots += 1
	else: R.shots += 1; R.out = []; _r_draw(m.tn, true); var sub: Array = R.out; R.out = here; here.append([m.id, sub] if not sub.is_empty() else m.id)
func _r_cast(casts: int) -> Array:
	R.shots = 0; R.dry = false; R.out = []; R.hand = []; R.stop = false; R.reload = false; R.shut = false; _r_draw(casts, false); R.gone.append_array(R.hand)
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
	s = p.cast(); ok("divide by 2", [ids(s), s[0], s[1].map(func(e): return e[4])], [["fire", "fire"], {}, [2.0, 2.0]])
	s = pw(["x2", "dup2", "fire", "spark"]).cast(); ok("only the copies pay for being copied", [ids(s), s[1].map(func(e): return e.size() > 4), snappedf(Power.estimate(s).dmg, 0.1)], [["fire", "fire", "spark"], [true, true, false], snappedf((2 * (16.0 + 24.0) + 10.0) * 1.05, 0.1)])
	p = pw(["dup3", "dmg", "spark"])
	s = p.cast()
	ok("divide a modifier", [ids(s), s[0].dmg, s[1][0][4]], [["spark"], 30.0, 4.0])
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
	ok("divides multiply", [ids(s).count("spark"), s[1].size(), s[1][7][4]], [8, 8, 8.0]); ok("divide uses one card", ids(p.cast()), ["nail"])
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
	p = pw(branch); ok("condition false plays the other branch", [ids(p.cast()), ids(p.cast()), ids(p.cast())], [["ball"], ["frost"], ["spark"]])      # End If is only a mark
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
	for row in [["x2", "saw0", "refresh"], ["quick", "quick", "x2", "spark", "refresh"], ["saw0", "saw0", "saw0"]]:      # "up to 12 times a second"
		p = pw(row, {"mana": 100000, "delay": 0.05, "rech": 0.1}); var t := 0.0; var starts := 0
		while t < 5.0: p.cast(); starts += int(p._refresh or p._fresh); var dt := ceilf(maxf(p.wait_cast, p.wait_rech) * 60.0 - 0.01) / 60.0; p.tick(dt); t += dt
		ok("no row starts over more than 12 times a second: %s (%.1f)" % [row, starts / t], starts / t < 12.6, true)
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
	ok("all-nighter preview uses the real pool", snappedf(pw(["dmgm", "spark"], {"mana": 120}).preview()[0].est.dmg, 0.1), 31.5)      # 30 and the usual 5% crits
	# wrapping, rule by rule
	p = pw(["spark", "crit", "fire"], {"mana": 10}); p.cast(); p.mana = 10; ok("no wrap when the last card is too dear", [p.cast(), p.wait_rech > 0.0], [[], true])
	p = pw(["ball", "myriad", "dmg", "nail"]); p.cast(); ok("everyone now stays in the row", ids(p.cast()), ["nail"])
	p = pw(["ball", "myriad", "nail", "dmg"]); p.cast(); s = p.cast(); ok("and a modifier at its end is for what it already cast", [ids(s), s[0].dmg], [["nail"], 10.0])
	p = pw(["spark", "nail", "dup2"]); p.cast(); p.cast(); ok("divide at the end goes on at the start", [ids(p.cast()), p.wait_rech > 0.0], [["spark", "spark"], true]); p = pw(["dup2"]); ok("alone it finds nothing", p.cast(), [])
	p = pw(["spark", "nail", "add_t"]); p.cast(); p.cast(); ok("so does an added trigger", ids(p.cast()), [["spark", ["nail"]]])
	# a condition takes out what the next module leads to as well
	p = pw(["if_air", "spark_t", "nuke"]); ok("what a trigger carries does not go off in your hand", [p.cast(), p.cast(), p.cast()], [[], [], []])
	p = pw(["if_air", "x2", "spark", "pulse", "laser"]); ok("a multicast sits out with all of it", [ids(p.cast()), p._fresh], [["laser"], true])
	p = pw(["if_air", "dup3", "bylaw", "spark", "nail", "ball", "laser"]); ok("so do copies and what each would take", ids(p.cast()), ["laser"])
	p = pw(["if_air", "if_low", "spark", "nail"]); ok("a condition inside goes with its own module", ids(p.cast()), ["nail"]); p = pw(["if_air", "add_t", "spark", "dmg", "fire", "nail"]); ok("an added trigger with its load", ids(p.cast()), ["nail"])
	p = pw(["if_low", "spark", "if_end"]); p.cond.low = true; ok("End If at the end is not a cast of its own", [ids(p.cast()), p.wait_rech > 0.0, ids(p.cast())], [["spark"], true, ["spark"]])
	# paid together or not at all, triggers too
	for row in [["add_t", "spark", "dmg2", "fire"], ["spark_t", "dmg2", "fire"], ["bylaw", "dmg2", "fire"]]: p = pw(row, {"mana": 100}); p.mana = 30; ok("no empty trigger for want of mana: %s" % [row], [p.cast(), p.mana], [[], 30.0]); p.mana = 100; ok("and all of it when there is enough: %s" % [row], p.cast()[1][0][3] != null, true)
	# recharge counts from anywhere in the row
	for row in [["nuke", "spark"], ["spark", "nuke"]]: p = pw(row); p.cast(); p.cast(); ok("a nuke recharges just as long in front: %s" % [row], snappedf(p.wait_rech, 0.01), 4.5)
	p = pw(["if_alt", "nuke", "spark"]); var turns := []; for i in 6: p.mana = 60 if i < 2 else 1000; turns.append(ids(p.cast())); p.wait_rech = 0.0
	ok("every other: a cast without the mana does not count as a turn", turns, [["spark"], ["spark"], ["nuke"], ["spark"], ["spark"], ["nuke"]])
	p = pw(["spark", "refresh", "pulse"]); p.cast(); ok("Refresh goes on with the row at once", ids(p.cast()), ["spark"]); p = pw(["dup2", "refresh", "spark"]); ok("even inside a copy", ids(p.cast()), ["spark"])
	var mixed := {"shuffle": true, "regen": 60, "mana": 200}; ok("a shuffled power promises the same wherever its modules lie", snappedf(pw(["dmg", "spark", "fire", "nail"], mixed).sustained().dmg, 0.001), snappedf(pw(["nail", "fire", "dmg", "spark"], mixed).sustained().dmg, 0.001))
	var turn := pw(["spark", "refresh"]).sustained(); ok("a row that never ends still has rounds (%.2f s)" % turn.time, turn.time < 0.5, true)
	ok("a group beyond the pool is called out", [pw(["nuke"], {"mana": 60}).sustained().big, pw(["spark"]).sustained().big], [true, false])
	p = pw(["spark", "tau"]); p.cast(); ok("tau at the end does nothing", p.cast(), [])
	p = pw(["spark", "add_t", "nail"]); p.cast(); ok("an added trigger finds its load at the start of the row", ids(p.cast()), [["nail", ["spark"]]])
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
	_why(); _laws(); _branches(); _plain_rules()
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
	ok("why: three orders of the same modules", [["dmg", "spark", "spark"], ["spark", "dmg", "spark"], ["spark", "spark", "dmg"]].map(func(s): return snappedf(_at(s).sustained().dmg, 0.1)), [55.6, 61.0, 60.0])
	_tells("the last delay hides behind the recharge", ["dmg", "spark", "spark"], 2, Why.WORKS, "cd_free"); ok("why: the first cast pays for its delay", _codes(_at(["dmg", "spark", "spark"]), 0), ["more"])
	_tells("a modifier at the end borrows the first shot", ["spark", "spark", "dmg"], 2, Why.WORKS, "borrow"); ok("why: and says which", Why.look(_at(["spark", "spark", "dmg"]))[2].why[0], ["borrow", 0]); _tells("the borrowed one plays twice", ["spark", "spark", "dmg"], 0, Why.WORKS, "lent")
	# more modules, less damage
	var a := _at(["spark", "spark", "fire"]).sustained(); var b := _at(["spark", "spark", "fire", "fire"]).sustained(); var parts := Why.split(a, b); var sum: float = parts.reduce(func(n, q): return n + q[3], 0.0)
	ok("why: a second fireball costs damage", [snappedf(a.dmg, 0.1), snappedf(b.dmg, 0.1)], [88.7, 87.6]); ok("why: the causes add up", absf(sum - (b.dmg - a.dmg)) < 0.001, true)
	ok("why: more a round, but slower and short of mana", parts.map(func(q): return [q[0], int(signf(q[3]))]), [["round", 1], ["time", -1], ["keep", -1]])
	for k in [2, 3]: _tells("a fireball that cannot be paid", ["spark", "spark", "fire", "fire"], k, Why.PARTLY, "mana")
	_tells("a modifier waits together with its shot", ["pierce", "fire"], 0, Why.PARTLY, "mana_group"); _tells("and so does the shot", ["pierce", "fire"], 1, Why.PARTLY, "mana_group"); _tells("a group beyond the pool", ["omg", "omg", "omg", "fire"], 3, Why.NOT, "mana_big_group"); _tells("more than the pool holds", ["nuke", "spark"], 0, Why.NOT, "mana_big")
	# small number, good module
	_tells("bounce", ["bounce", "spark", "spark"], 0, Why.WORKS, "does"); ok("why: what bounce does", Why.look(_at(["bounce", "spark", "spark"]))[0].why[0], ["does", "bounce"]); _tells("pierce", ["pierce", "spark", "spark"], 0, Why.WORKS, "crowd")
	var l := _at(["laser", "laser"]).sustained(); ok("why: a laser goes through three of the group", [snappedf(l.dmg, 0.1), snappedf(l.pack / l.dmg, 0.1)], [50.4, 3.0])
	var sp: Dictionary = Power.estimate(pw(["split", "spark"]).cast()); ok("why: splitting hits again", snappedf(sp.dmg / 10.5, 0.01), 2.26)
	# modules that do nothing where they are
	_tells("faster than the recharge", ["quick", "spark"], 0, Why.NOT, "cd_lost"); ok("why: less recharge from anywhere", [["rech", "spark", "spark"], ["spark", "rech", "spark"]].map(func(s): var p := _at(s, RICH); return [Why.look(p)[s.find("rech")].st, snappedf(p.sustained().time, 0.01)]), [[Why.WORKS, 0.32], [Why.WORKS, 0.32]])
	_tells("nothing to multiply", ["dup3"], 0, Why.NOT, "div_end", RICH); _tells("divide at the end", ["spark", "nail", "dup3"], 2, Why.WORKS, "times", RICH); _tells("nothing to copy", ["spark", "sigma"], 1, Why.NOT, "copy_none", RICH); _tells("trigger without a shot", ["spark", "add_t"], 1, Why.NOT, "trig_none", RICH); _tells("trigger with nothing to set off", ["spark_t"], 0, Why.PARTLY, "load_none", RICH)
	_tells("a condition that does not hold", ["if_low", "dmg", "spark"], 1, Why.PARTLY, "cond"); _tells("every other cast", ["if_alt", "dmg", "spark"], 1, Why.PARTLY, "cond_some", RICH); _tells("cut off by Refresh", ["x2", "spark", "refresh", "nail"], 3, Why.NOT, "cut", RICH)
	_tells("the same thing twice", ["phase", "phase", "spark"], 1, Why.NOT, "dup", RICH); _tells("but once is fine", ["phase", "phase", "spark"], 0, Why.WORKS, "does", RICH); _tells("homing on a laser", ["home", "laser"], 0, Why.NOT, "deaf", RICH); _tells("speed on a blast", ["fast", "boom"], 0, Why.PARTLY, "deaf_part", RICH)
	_tells("past the limit in part", ["omg", "omg", "omg", "omg", "spark"], 3, Why.PARTLY, "cap_part", RICH); _tells("past the limit", ["omg", "omg", "omg", "omg", "glass", "spark"], 4, Why.NOT, "cap", RICH); _tells("critical beyond certain", ["crit2", "crit2", "crit2", "crit", "spark"], 3, Why.NOT, "crit_full", RICH); _tells("critical up to certain", ["crit2", "crit2", "crit2", "spark"], 2, Why.PARTLY, "cap_part", RICH)
	_tells("64 shots", ["div10", "div10", "spark"], 2, Why.PARTLY, "many_shots", RICH); _tells("dividing past 100", ["div10", "div10", "dup2", "spark"], 2, Why.PARTLY, "div_cap", RICH); _tells("the other branch", ["if_alt", "dmg", "if_else", "nail", "if_end", "spark"], 3, Why.PARTLY, "else", RICH)
	for q in [["copies of copies", ["omega", "omega", "omega", "spark"], "deep"], ["400 modules", ["div10", "div10", "omega", "dmg", "dmg", "dmg", "dmg", "dmg", "dmg", "dmg", "dmg", "spark"], "many_plays"]]: var p := _at(q[1], RICH); ok("why: " + q[0], range(q[1].size()).any(func(i): return q[2] in _codes(p, i)), true)
	_tells("a gnome", ["bylaw", "spark"], 0, Why.WORKS, "load_does", RICH); ok("why: and not that it moves you", "does" in _codes(_at(["bylaw", "spark"], RICH), 0), false); _tells("strength for a gnome", ["dmg", "bylaw", "spark"], 0, Why.NOT, "own", RICH)
	_tells("crits and the fire on the floor", ["crit", "molotov"], 0, Why.WORKS, "ground", RICH); _tells("speed and the blast", ["mach", "fire"], 0, Why.WORKS, "direct", RICH)
	_tells("Otherwise on its own", ["spark", "if_else", "nail"], 1, Why.NOT, "stray", RICH); _tells("Otherwise", ["if_low", "spark", "if_else", "nail", "if_end"], 2, Why.WORKS, "gate_else", RICH); _tells("End If", ["if_low", "spark", "if_end", "nail"], 2, Why.WORKS, "gate", RICH)
	_tells("piercing keeps the blast", ["pierce", "fire"], 0, Why.WORKS, "crowd", RICH); _tells("full pool", ["mana", "spark"], 0, Why.NOT, "full", RICH)
	# several shots with a trigger: what each of them took along
	var got := func(slots: Array, o: Dictionary, i: int) -> Array: var w: Array = Why.look(_at(slots, o))[i].why.filter(func(q): return q[0].begins_with("load") and q[-1] is Array); return [] if w.is_empty() else w[0][-1].map(func(e): return [e[1], e[2], e[3]])
	const GNOMES := ["dup3", "bylaw", "spark", "nail"]
	ok("copies of a trigger still draw one each", ids(pw(GNOMES).cast()), [["bylaw", ["spark"]], ["bylaw", ["nail"]], "bylaw"])
	ok("why: each gnome and its module", got.call(GNOMES, RICH, 1), [[[2], false, ""], [[3], false, ""], [[], false, "gone"]]); _tells("one gnome too many", GNOMES, 1, Why.PARTLY, "loads", RICH); _tells("two gnomes, two modules", ["dup2", "bylaw", "spark", "nail"], 1, Why.WORKS, "loads", RICH)
	ok("why: the second takes from the start", got.call(["spark", "dup3", "bylaw", "nail"], RICH, 2), [[[3], false, ""], [[0], true, ""], [[], false, "gone"]]); ok("why: a modifier goes along", got.call(["dup2", "spark_t", "dmg", "fire", "nail"], RICH, 1), [[[2, 3], false, ""], [[4], false, ""]])
	ok("why: an added trigger is for the first", got.call(["add_t", "dup3", "nail", "fire"], RICH, 2), [[[3], false, ""], [[], false, "bare"], [[], false, "bare"]]); ok("why: a copied group takes nothing", got.call(["omega", "spark_t", "nail", "x2"], RICH, 0), [[[], false, "still"]])
	_tells("what it sets off is beyond the pool", ["spark_t", "nuke"], 0, Why.NOT, "mana_big_group"); _tells("what a copy sets off is too dear", ["spark_t", "nail", "alpha", "nuke"], 2, Why.PARTLY, "load_mana")
	var map: Dictionary = _at(GNOMES, RICH).preview()[0]; ok("line map: a branch for each copy", [map.fan, map.lanes[1]], [[[0, [1], 3, true]], [[2, 1], [3, 1], [4, 0]]]); ok("line map: a copied group", _at(["omega", "spark", "nail"], RICH).preview()[0].fan, [[0, [1, 2], 1, false]])
	ok("why: copying a Divide does not spoil its own turn", Why.look(_at(["omega", "spark", "dup2", "nail"], RICH))[2].st, Why.WORKS)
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

# ---- what must hold for every build, whatever is in it
func _plain(m: Dictionary) -> bool: return not (m.has("dup") or m.has("copy") or m.has("cross") or m.has("trig") or m.has("refresh") or m.has("cond") or m.has("gate"))

func _laws() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 21; var all := Mods.order.filter(func(id): return not Mods.db[id].get("hidden", false)); var simple := all.filter(func(id): return _plain(Mods.db[id])); var broke := {}; var rounds := 0; var dry := 0
	var fail := func(law: String, what) -> void:
		if not broke.has(law): broke[law] = [0, what]
		broke[law][0] += 1
	for b in 6000:
		var easy := b % 2 == 0; var from: Array = simple if easy else all; var row := []; for k in 1 + rng.randi() % 12: row.append(from[rng.randi() % from.size()] if rng.randf() < 0.75 else ["spark", "dmg", "x2", "fire", "rech"][rng.randi() % 5])
		var full: int = [35, 90, 250, 100000][rng.randi() % 4]; var p := pw(row, {"mana": full, "regen": 0, "casts": 1 + rng.randi() % 3, "shuffle": rng.randf() < 0.25, "rech": 5.0}); p.other = ["spark", "dmg", "boom", "x2"]; p.rng.seed = b; p.reset(); p.mana = full; p.tell = true
		var cards: Array = range(row.size()).filter(func(i): return Mods.get_mod(row[i]).type != Mods.T.PASSIVE); var seen := []; var saved := 0.0
		for c in (8 if not cards.is_empty() else 0):
			for k in p.cond: p.cond[k] = rng.randf() < 0.5
			if rng.randf() < 0.3: p._alt.clear()
			if c % 3 == 0: p.mana = full * rng.randf_range(0.2, 1.0)
			var had := p.mana; var burns: bool = row.has("dmgm"); p.said.clear(); var tree := p.cast(); var name := [row, "mana %d" % full, "cast %d" % c, p.trace.map(func(t): return t[0])]
			if p.mana < -0.001 or p.mana > full + 0.001: fail.call("mana stays between empty and full", [name, p.mana])
			var paid: float = p.trace.reduce(func(n, t): return n + Mods.get_mod(row[t[0]]).mana, 0.0)
			if not burns and not row.has("mana") and (had - p.mana > paid + 0.01 or (not p._starved and paid - had + p.mana > 0.01)): fail.call("every module drawn is paid, nothing else is", [name, had, p.mana, paid])
			if tree.is_empty() and p._starved and p.pot.casts == 1: dry += 1; if had - p.mana > 0.01: fail.call("a cast that fails for want of mana costs nothing", [name, had, p.mana])
			var now: Array = p.deck + p.discard + p.hand + p._skipped; now.sort(); if now != cards: fail.call("no module is lost or doubled", [name, now])
			var got := p.trace.map(func(t): return t[0]); if not p._refresh and got.any(func(i): return got.count(i) > (2 if p._wrapped else 1)): fail.call("a module is drawn once, or twice when the row starts over", name)
			if easy:
				var sum := {}; var under := {}; for t in p.trace: var m := Mods.get_mod(row[t[0]]); if m.has("m") and not m.has("rnd") and not m.has("burn"): p._merge(sum if t[1] == 0 else under, m.m)
				if not tree.is_empty() and not burns and not row.has("dmgr"):
					var want := Power._limit(sum, tree); if want.keys().any(func(k): return absf(float(want[k]) - float(tree[0].get(k, 0.0))) > 0.001) or tree[0].size() != want.size(): fail.call("a cast carries its own modifiers and no others", [name, tree[0], want])
				saved += p.trace.reduce(func(n, t): return n + Mods.get_mod(row[t[0]]).rt, 0.0); seen.append_array(got)
				if p._fresh:
					rounds += 1; if absf(p.wait_rech - maxf(5.0 + saved, 0.0)) > 0.001: fail.call("recharge is the potential's and that of every module played this round", [name, p.wait_rech, saved])
					if full == 100000 and p.mana > 90000 and cards.any(func(i): return not seen.has(i)): fail.call("with mana to spare every module gets its turn each round", [name, seen])
					saved = 0.0; seen = []
			p.wait_cast = 0.0; p.wait_rech = 0.0
	for k in broke: print("broken law: ", k, "  ", broke[k][0], " times, first ", broke[k][1])
	print("laws: 6000 builds, %d rounds, %d casts without mana" % [rounds, dry]); ok("laws that hold for every build", broke.keys(), [])

func _read(row: Array, truth: Dictionary) -> Array:
	## Conditions the way their texts put them, read from left to right: which shots a round plays.
	var out := []; var i := 0; var gone := {}
	while i < row.size():
		if gone.has(i): i += 1; continue
		var m := Mods.get_mod(row[i]); i += 1
		if Mods.is_shot(m): out.append(i - 1)
		if not m.has("cond"): continue
		var end := -1; var other := -1      # its own Otherwise and End If: another condition in between takes over
		for j in range(i, row.size()):
			var g := Mods.get_mod(row[j]); if g.has("cond"): break
			if g.get("gate", "") == "else" and other < 0: other = j
			if g.get("gate", "") == "end": end = j; break
		if truth[m.cond]: if other >= 0: for j in range(other, (end if end >= 0 else row.size() - 1) + 1): gone[j] = true
		if truth[m.cond]: continue
		if other >= 0: i = other + 1
		elif end >= 0: i = end + 1
		else: i = _span(row, i)
	return out

func _span(row: Array, i: int) -> int:
	## Where the module at i and all it leads to is over.
	while i < row.size() and Mods.get_mod(row[i]).has("gate"): i += 1
	if i >= row.size(): return i
	var m := Mods.get_mod(row[i]); i += 1; var draws := 0
	if m.has("cond"):
		var other := false
		for j in range(i, row.size()):
			var g := Mods.get_mod(row[j]); if g.has("cond"): break
			if g.get("gate", "") == "end": return j + 1
			other = other or g.has("gate")
		if other: return row.size()
		draws = 1
	elif m.type == Mods.T.MOD: draws = 1
	elif m.type == Mods.T.MULTI: draws = m.draw
	elif m.tk != 0: draws = m.tn
	for _i in draws: i = _span(row, i)
	return i

func _branches() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 33; var kinds := ["spark", "nail", "ball", "if_low", "if_air", "if_mob", "if_else", "if_end", "spark", "nail", "dmg", "x2", "spark_t", "spark_2t"]; var bad := []
	for b in 3000:
		var row := []; for k in 2 + rng.randi() % 9: row.append(kinds[rng.randi() % kinds.size()])
		var truth := {"low": rng.randf() < 0.5, "air": rng.randf() < 0.5, "mob": rng.randf() < 0.5}; var p := pw(row); p.cond.merge(truth, true); var got := []; var last := -1
		for c in 12:
			p.wait_cast = 0.0; p.wait_rech = 0.0; p.cast()
			for t in p.trace:
				if t[0] <= last: last = 99; break      # started over
				last = t[0]
				if Mods.is_shot(Mods.get_mod(row[t[0]])): got.append(t[0])
			if p._fresh: break
		var want := _read(row, truth); if got != want: bad.append([row, truth, got, want])
	ok("conditions, Otherwise and End If read as their texts say (3000 rows)", bad.slice(0, 2), [])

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

# ---- the plain rules of the practice room
func plain(slots: Array, o := {}) -> Power: var p := pw(slots, o); p.plain = true; p.reset(); return p
func sees(t: Array) -> Array: return [] if t.is_empty() else t[1].map(func(e): return [Mods.at(e[0]).id, Power.mods_of(t, e).get("dmg", 0.0)])      # every shot with the damage added to it

func _plain_rules() -> void:
	var core := Power.cool(0.1, 0.5); var cool := func(id: String) -> float: return Power.mod_cool(Mods.get_mod(id))
	ok("plain: a modifier reaches what stands to its right", sees(plain(["x3", "spark", "dmg", "spark", "nail"]).cast()), [["spark", 0.0], ["spark", 10.0], ["nail", 10.0]])
	ok("plain: and ends with the cast", plain(["dmg", "spark", "spark"]).preview().map(func(g): return g.trace.size()), [2, 1])
	var p := plain(["spark", "dmg"]); p.cast(); ok("plain: the row never goes back for a shot", [p.trace, p.mana, p._fresh], [[[0, 0]], 1000.0 - Mods.get_mod("spark").mana, true])
	p = plain(["dmg"]); ok("plain: without a shot nothing is cast and nothing is paid", [p.cast(), p.mana], [[], 1000.0])
	p = plain(["quick", "spark", "fire"]); p.cast(); var a := p.wait_rech; p.cast(); ok("plain: one cooldown after every cast", [snappedf(a, 0.001), snappedf(p.wait_rech, 0.001)], [snappedf(core + cool.call("quick") + cool.call("spark"), 0.001), snappedf(core + cool.call("fire"), 0.001)])
	p = plain(["dup3", "spark"]); var t := p.cast(); ok("plain: copies share the damage and take no time", [t[1].size(), snappedf(Power.mods_of(t, t[1][0]).dmul, 0.001), snappedf(p.wait_rech, 0.001)], [3, 0.65, snappedf(core + cool.call("dup3") + cool.call("spark"), 0.001)])
	t = plain(["dup2", "dmg", "spark_t", "fire", "nail"]).cast(); ok("plain: a copy carries its load along", ids(t), [["spark_t", ["fire"]], ["spark_t", ["fire"]]]); ok("plain: which pays its share too", snappedf(Power.mods_of(t[1][0][3], t[1][0][3][1][0]).dmul, 0.001), 0.75)
	t = plain(["div10", "div10", "spark"]).cast(); ok("plain: a cast still ends at its limit", t[1].size(), Power.MAX_PROJ)
	p = plain(["refresh", "spark", "fire"]); ok("plain: Refresh starts the row over after its cast", [ids(p.cast()), ids(p.cast())], [["spark"], ["spark"]])
	ok("plain: what fails a condition leaves the rest alone", ids(plain(["if_low", "dmg", "spark", "fire"]).cast()), ["fire"])
	var w := Why.look(plain(["dmg", "spark", "dmg"])); ok("plain: the editor says so", [w[0].st, w[1].st, w[2].st, w[2].why[0][0]], [Why.WORKS, Why.WORKS, Why.NOT, "tail"])
	ok("plain: other potentials are forecast by the same rules", plain(["spark"]).with_pot(pw([]).pot)[0].plain, true); ok("the old rules stay the default", pw(["spark"]).plain, false)
	# for any build
	var rng := RandomNumberGenerator.new(); rng.seed = 8; var all := Mods.order.filter(func(id): return not Mods.db[id].get("hidden", false)); var easy := all.filter(func(id): return _plain(Mods.db[id]) and not Mods.db[id].has("dup")); var broke := {}; var casts := 0
	for b in 3000:
		var from: Array = easy if b % 2 else all; var row := []; for k in 1 + rng.randi() % 12: row.append(from[rng.randi() % from.size()] if rng.randf() < 0.75 else ["spark", "dmg", "x2", "fire", "quick"][rng.randi() % 5])
		var full: int = [35, 90, 250, 100000][rng.randi() % 4]; p = plain(row, {"mana": full, "casts": 1 + rng.randi() % 3, "shuffle": rng.randf() < 0.25}); p.other = ["spark", "dmg", "boom", "x2"]; p.rng.seed = b; p.reset(); p.mana = full
		var cards: Array = range(row.size()).filter(func(i): return Mods.get_mod(row[i]).type != Mods.T.PASSIVE)
		for c in (6 if not cards.is_empty() else 0):
			for k in p.cond: p.cond[k] = rng.randf() < 0.5
			if c % 3 == 0: p.mana = full * rng.randf_range(0.2, 1.0)
			var had := p.mana; t = p.cast(); casts += 1; var what := [row, c, p.trace]
			var now: Array = p.deck + p.discard + p.hand + p._skipped; now.sort(); if now != cards: broke["no module is lost or doubled"] = what
			if p.mana < -0.001 or p.mana > full + 0.001: broke["mana stays between empty and full"] = what
			if t.is_empty() and absf(p.mana - had) > 0.001: broke["no shot, no cost"] = what
			var got := p.trace.map(func(q): return q[0]); if got.any(func(i): return got.count(i) > 1): broke["nothing is drawn twice"] = what
			if not t.is_empty() and p.wait_rech < Power.MIN_LOOP - 0.0001: broke["the cooldown has a floor"] = what
			if b % 2 and not t.is_empty() and not p._starved:
				var sum := 0.0; var time := core; var want := []      # read once from left to right, the way the rules say it
				for q in p.trace: var m := Mods.get_mod(row[q[0]]); time += Power.mod_cool(m)
				if absf(p.wait_rech - maxf(time, Power.MIN_LOOP)) > 0.001: broke["the cooldown is that of the core and of every module played"] = [what, time, p.wait_rech]
				if not row.has("dmgr") and not row.has("dmgm"):
					for q in p.trace:
						var m := Mods.get_mod(row[q[0]]); if q[1] > 0: continue
						if m.get("m", {}).has("dmg"): sum += m.m.dmg
						if Mods.is_shot(m): for _k in int(m.n): want.append([m.id, sum])
					if str(want) != str(sees(t)): broke["modifiers reach what is to their right and nothing else"] = [what, want, sees(t)]
			p.wait_cast = 0.0; p.wait_rech = 0.0
	for k in broke: print("broken plain law: ", k, "  ", broke[k])
	ok("plain rules hold for every build (%d casts)" % casts, broke.keys(), [])
