extends SceneTree
## Headless rules test:  godot --headless --path game -s tools/test_cast.gd
## Or one part of it, to run several at the same time:  -- rules | model | starters | depth | why | laws | branches | charges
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

# ---- the draw rules written down once more, on their own, to compare against. The row is read once from left to right. What has no shot to its right
# is left out, a modifier, multicast or trigger is only paid when what it leads to can be paid as well, and a cast without a shot is free.
var R := {}
func _r_makes(i: int) -> bool: var m := Mods.get_mod(R.row[i]); return m.id == "refresh" or Mods.is_shot(m)
func _r_fill() -> void:      # the whole row again, without its tail
	var last := -1
	for i in R.row.size(): if _r_makes(i): last = i
	R.deck = range(last + 1 if last >= 0 else R.row.size()); R.gone = range(last + 1, R.row.size()) if last >= 0 else []
func _r_n(m: Dictionary) -> int: return R.row.size() if m.id == "myriad" else (m.draw if m.type == Mods.T.MULTI else (m.tn if m.get("tk", 0) != 0 else 0))
func _r_end(l: Array, k: int) -> int:      # where the group that starts at k is over
	if k >= l.size(): return k
	var m := Mods.get_mod(R.row[l[k]])
	if m.type == Mods.T.MOD: return _r_end(l, k + 1)
	var e := k + 1; for _i in _r_n(m): e = _r_end(l, e)
	return mini(e, l.size())
func _r_pay(l: Array, k: int, have: float) -> float:      # mana left after the group, below zero when it cannot be paid
	var m := Mods.get_mod(R.row[l[k]]); if m.mana > have: return -1.0
	have -= m.mana; if k + 1 >= l.size(): return have
	if m.type == Mods.T.MOD: return _r_pay(l, k + 1, have)
	var e := k + 1; var any := false; var n2 := _r_n(m); if n2 == 0: return have
	for _i in n2:
		if e >= l.size(): break
		var r := _r_pay(l, e, have); if r >= 0.0: have = r; any = true
		e = _r_end(l, e)
	return have if any or e == k + 1 else -1.0
func _r_take() -> int:      # 1 played, 0 could not pay, -1 nothing there
	if R.deck.is_empty(): return -1
	var i: int = R.deck.pop_front(); var m := Mods.get_mod(R.row[i])
	if m.type in [Mods.T.MOD, Mods.T.MULTI] or m.get("tk", 0) != 0:
		var l: Array = [i] + R.deck
		if _r_pay(l, 0, R.mana) < 0.0:
			for k in l.slice(0, _r_end(l, 0)): R.deck.erase(k); R.gone.append(k)
			R.dry = true; return 0
	elif m.mana > R.mana: R.gone.append(i); R.dry = true; return 0
	R.mana -= m.mana; R.hand.append(i); _r_play(m); return 1
func _r_draw(n: int) -> void:
	for _i in n:
		var had: float = R.mana; var shots: int = R.shots; var dry: bool = R.dry; R.dry = false
		if _r_take() == 0: while not R.deck.is_empty(): if _r_take() == 1: break
		if R.dry and R.shots == shots: R.mana = maxf(R.mana, had)
		R.dry = R.dry or dry
func _r_play(m: Dictionary) -> void:
	var here: Array = R.out
	if m.id == "refresh":
		if not R.stop or R.shots > 0: R.gone.append_array(R.hand); R.gone.append_array(R.deck); R.hand = []; R.deck = []
		if not R.stop: R.stop = true; _r_fill()
		if R.shots == 0: _r_draw(1)
	elif m.type == Mods.T.MOD: _r_draw(1)
	elif m.type == Mods.T.MULTI: _r_draw(R.deck.size() if m.id == "myriad" else m.draw)
	elif m.tk == 0: here.append(m.id); R.shots += 1
	else: R.shots += 1; R.out = []; _r_draw(m.tn); var sub: Array = R.out; R.out = here; here.append([m.id, sub] if not sub.is_empty() else m.id)
func _r_cast(casts: int) -> Array:
	if R.new: _r_fill()
	var e := 0; for _i in casts: e = _r_end(R.deck, e)      # it waits for the mana of everything it is about to draw, or for a full pool
	var next: Array = R.deck.slice(0, e); var cut := range(next.size()).filter(func(k): return R.row[next[k]] == "refresh"); if not cut.is_empty(): next = next.slice(0, cut[0] + 1)
	var need := 0.0; next.reverse(); for k in next: need = maxf(need + Mods.get_mod(R.row[k]).mana, 0.0)
	if R.mana < minf(need, R.cap): return [[], false]
	if R.new: R.new = false; R.any = false
	var had: float = R.mana; R.shots = 0; R.dry = false; R.out = []; R.hand = []; R.stop = false; _r_draw(casts); R.gone.append_array(R.hand)
	if R.shots == 0: R.mana = had
	R.mana = minf(R.mana, R.cap)      # within a cast there may be more than the pool holds
	R.any = R.any or R.shots > 0; R.new = R.deck.is_empty()
	return [R.out, R.new and R.any]

func _model() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 11; var kinds := ["spark", "nail", "ball", "fire", "spark_t", "spark_2t", "spark_tm", "dmg", "crit", "mana", "x2", "x3", "x4", "myriad", "refresh"]; var bad := 0; var rounds := 0
	for b in 4000:
		var row := []; for k in 2 + rng.randi() % 9: row.append(kinds[rng.randi() % kinds.size()])
		var casts := 1 + rng.randi() % 3; var full := 400.0 if b % 2 else 45.0; var p := pw(row, {"casts": casts, "mana": full, "rech": 9.0}); R = {"row": row, "deck": [], "gone": [], "mana": full, "cap": full, "new": true, "any": false}
		for c in 6:
			if c == 3 or p.waiting: p.mana = full; R.mana = full
			p.wait_rech = 0.0; var got := [ids(p.cast()), p.wait_rech > 0.0]; var want := _r_cast(casts); rounds += int(R.new)
			if str(got) != str(want) or p.mana != R.mana:
				bad += 1; if bad <= 3: print("differs: ", row, " casts ", casts, " mana ", full, " at cast ", c, "\n   ours  ", got, " ", p.mana, "\n   model ", want, " ", R.mana)
				break
	ok("4000 random builds cast exactly as the model does (%d rounds)" % rounds, bad, 0)

func gap(p: Power) -> float: return snappedf(p.wait_rech - p.wait_cast, 0.01)      # the recharge alone, which comes after the last delay
func parts(s: Array) -> Array: return s[1].map(func(e): return snappedf(e[4], 0.001) if e.size() > 4 else 1.0)      # what share of its damage each shot has
func own(s: Array, i: int) -> Dictionary: return Power.mods_of(s, s[1][i])

func _init() -> void:
	var parts := {"rules": _rules, "model": _model, "starters": _starters, "depth": _depth, "why": _why, "laws": _laws, "branches": _branches, "charges": _charges}; var want := OS.get_cmdline_user_args()
	for k in parts: if want.is_empty() or k in want: parts[k].call()
	print("modules: ", Mods.order.size(), "  checks: ", n, "  failures: ", fails)
	quit(1 if fails or n == 0 else 0)

func _rules() -> void:
	Mods.at(0); var p := pw(["spark", "fire"])
	ok("sequence 1", ids(p.cast()), ["spark"])
	ok("no recharge mid deck", p.wait_rech, 0.0)
	ok("sequence 2", ids(p.cast()), ["fire"])
	ok("recharge at end, after the last delay", [gap(p), p.wait_cast > 0.2], [0.5, true])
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
	p = pw(["pulse_t", "x2", "nail", "spark_2t", "rocket", "fire"]); s = p.cast(); ok("a trigger makes nothing stronger, however deep", [s[1][0][3][0], s[1][0][3][1][1][3][0]], [{}, {}])
	for q in [["add_t", Mods.TRIG_HIT], ["add_tm", Mods.TRIG_TIMER], ["add_d", Mods.TRIG_DEATH], ["add_drip", Mods.TRIG_DRIP]]: s = pw([q[0], "spark_t", "nail", "fire"]).cast(); ok("%s decides when a shot with a trigger of its own goes off, and brings one group more" % q[0], [s[1][0][1], ids(s)], [q[1], [["spark_t", ["nail", "fire"]]]])
	s = pw(["add_tm", "bylaw", "nail", "fire"]).cast(); ok("a gnome keeps its own way", [s[1][0][1], ids(s)], [Mods.get_mod("bylaw").tk, [["bylaw", ["nail", "fire"]]]])
	p = pw(["spark_t", "x3", "fire", "nail", "ball"])
	ok("trigger into multicast", ids(p.cast()), [["spark_t", ["fire", "nail", "ball"]]])
	p = pw(["nail", "x2", "fire"])
	p.cast()
	ok("a row never goes back to its start for more", ids(p.cast()), ["fire"])
	ok("its end is the recharge", p.wait_rech > 0.0, true)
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
	s = p.cast(); ok("divide by 2", [ids(s), s[0], parts(s)], [["fire", "fire"], {}, [0.8, 0.8]])
	s = pw(["x2", "dup2", "fire", "spark"]).cast(); ok("only the copies share their damage", [ids(s), parts(s), snappedf(Power.estimate(s).dmg, 0.1)], [["fire", "fire", "spark"], [0.8, 0.8, 1.0], snappedf(((Mods.get_mod("fire").d + Mods.get_mod("fire").xd) * 1.6 + 10.0) * 1.05, 0.1)])
	p = pw(["dup3", "dmg", "spark"])
	s = p.cast()
	ok("divide a modifier: the shot behind it is no copy and pays nothing", [ids(s), s[0].dmg, s[1][0].size()], [["spark"], 30.0, 4])
	p = pw(["dup2", "spark_t", "fire", "ball"])
	s = p.cast(); ok("a copied trigger brings the same load each time", [ids(s), parts(s), parts(s[1][1][3]), ids(p.cast())], [[["spark_t", ["fire"]], ["spark_t", ["fire"]]], [0.8, 0.8], [0.8], ["ball"]])
	s = pw(["dup2", "x2", "spark", "nail"]).cast(); ok("so does a copied multicast", [ids(s), parts(s)], [["spark", "nail", "spark", "nail"], [0.8, 0.8, 0.8, 0.8]])
	for q in [["dup2", 1.6], ["dup3", 2.2], ["div4", 2.8], ["div10", 5.0]]: s = pw([q[0], "nuke"], {"mana": 9000}).cast(); var one := pw(["nuke"], {"mana": 9000}).cast(); ok("%s does as much in all as its card says" % q[0], [snappedf(Power.estimate(s).dmg / Power.estimate(one).dmg, 0.01), "%d%%" % roundi(q[1] * 100) in Mods.get_mod(q[0]).desc], [q[1], true])
	p = pw(["fire", "gamma", "ball"])
	p.cast()
	ok("gamma copies last", ids(p.cast()), ["ball"])
	p = pw(["alpha", "sign", "ball"])
	ok("alpha copies first", ids(p.cast()), ["sign"])
	p = pw(["omega", "spark", "nail"])
	ok("omega", ids(p.cast()), ["spark", "nail"])
	p = pw(["div4", "dup2", "spark", "nail"]); s = p.cast()
	ok("divides in a row add up", [ids(s).count("spark"), s[1].size(), parts(s)[5]], [6, 6, snappedf((1.0 + 1.8 + 0.6) / 6.0, 0.001)]); ok("divide uses one card", ids(p.cast()), ["nail"])
	p = pw(["div10", "div10", "spark"]); s = p.cast(); ok("copies in a row add up, and none is dropped", [Power.volley(s), s[1].size() <= Power.DRAWN], [20, true])
	p = pw(["div10", "omg", "spark"]); ok("ten Main Characters: +300%, +400%, and so on", p.cast()[0].dmul, 76.0)
	var hundred := []; hundred.resize(10); hundred.fill("div10"); hundred.append("nuke"); p = pw(hundred, {"mana": 9000}); s = p.cast(); ok("a hundred copies fly as fewer shots that carry all of it", [Power.volley(s), s[1].size() <= Power.DRAWN], [100, true])
	p = pw(["div10", "spark_t", "rocket"]); s = p.cast(); var whole: float = Power.estimate(s).dmg; p._pack(s, 0.3, 1.0); ok("fewer shots do the same damage, loads included", [s[1].size() < 10, snappedf(Power.estimate(s).dmg / whole, 0.001)], [true, 1.0])
	var grows := 0.0; for n in range(1, 24): var row := []; row.resize(n); row.fill("omg"); row.append("spark"); var v: float = Power.estimate(pw(row, {"mana": 9000, "cap": 26}).cast()).dmg; if v <= grows: ok("one more Main Character always adds: %d" % n, v, "> %.1f" % grows); grows = v
	var wait := 9.0; for n in range(1, 12): var row := []; row.resize(n); row.fill("quick"); row.append("nuke"); p = pw(row, {"delay": 0.5, "rech": 0.0}); p.cast(); if p.wait_cast >= wait: ok("one more Quick always shortens: %d" % n, p.wait_cast, "< %.3f" % wait); wait = p.wait_cast
	ok("shots that add up to 1.5 times and shrink to 0.5 cancel out", snappedf(Mods.both(Mods.both(1.5, 1.0 / 1.5), 3.0), 0.001), 3.0)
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
	ok("chainsaw shortens both", [p.wait_cast <= Power.TICK, p.wait_rech < 0.4], [true, true])
	p = pw(["spark_t", "rocket"])
	p.cast()
	ok("payload skips cast delay but not recharge", [snappedf(p.wait_cast, 0.01), gap(p)], [snappedf(0.1 + Mods.get_mod("spark_t").cd, 0.01), snappedf(0.5 + Mods.get_mod("rocket").rt, 0.01)])
	p = pw(["quick", "spark_t", "fire"]); p.cast(); var w1 := p.wait_cast; p = pw(["spark_t", "quick", "fire"]); p.cast(); ok("but quick hands help from there, too", p.wait_cast < 0.1 + Mods.get_mod("spark_t").cd and is_equal_approx(p.wait_cast, w1), true)
	for row in [["dup3", "nuke"], ["nuke"]]: p = pw(row, {"mana": 9000}); p.cast(); ok("copies take no time: %s" % [row], [snappedf(p.wait_cast, 0.01), gap(p)], [0.1, 4.7])
	p = pw(["refresh", "spark"]); p.cast()
	p = pw(["x3", "saw0", "mana", "refresh"]); var fired := 0
	for i in 600: p.tick(1.0 / 60.0); if p.ready() and not p.cast().is_empty(): fired += 1
	ok("a loop goes as fast as anything can, 30 times a second (%d in 10 s)" % fired, [fired > 280, fired <= 301], [true, true])
	p = pw(["if_low", "fire"]); ok("a gated last card stays gated", [p.cast(), p.cast(), p.cast()], [[], [], []])
	p = pw(["nail", "x2", "if_low", "fire"]); p.cast(); ok("gated inside a multicast", ids(p.cast()), [])
	p = pw(["nail", "x2", "if_low", "fire"]); p.cond.low = true; p.cast(); ok("open inside a multicast", ids(p.cast()), ["fire"])
	p = pw(["if_low", "fire", "spark"]); p.cast(); p.cond.low = true; ok("skipped only for that cast", ids(p.cast()), ["fire"])
	# estimates
	p = pw(["spark", "spark"], {"mana": 60, "regen": 10, "rech": 0.3}); var dry := p.sustained().dmg as float
	ok("a dry pool sustains less than the ideal round", [dry > 0.0, dry < 70.0], [true, true])
	# the waits the panel shows are the ones you get, modules included
	for row in [["spark"], ["nuke"], ["quick", "spark"], ["fire", "nail", "saw"], ["x2", "spark", "nail", "rocket"], ["spark", "refresh"], ["x2", "spark", "refresh"], ["spark", "nail", "spark", "nail", "spark", "nail", "spark", "nail", "spark", "nail", "spark", "nail", "spark", "nuke"]]:
		p = pw(row, {"cap": 16}); var waits := []; var last := 0.0; var told := p.clock(); var q := pw(row, {"cap": 16})
		for _k in 20:
			q.cast(); waits.append(q.wait_cast); last = q.wait_rech
			if q._fresh: break
			q.tick(9.0)
		ok("the waits shown are the real ones: %s" % [row], told.map(func(w): return snappedf(w, 0.001)), [waits.min(), waits.max(), maxf(last - waits[-1], 0.0), maxf(last - waits[-1], 0.0)].map(func(w): return snappedf(w, 0.001)))
	var luck := pw(["nuke", "spark", "dmg"], {"shuffle": true}).clock(); ok("a shuffling potential recharges as long whatever came last", [snappedf(luck[2], 0.001), snappedf(luck[3], 0.001)], [4.7, 4.7])
	ok("what waits for its condition is not counted", pw(["if_low", "nuke", "spark"]).clock()[3] < 1.0, true)
	ok("a module that takes long shows", pw(["nuke"]).clock()[1] > 0.11 or pw(["nuke"]).clock()[2] > 0.51, true)
	p = pw(["heal"]); ok("healing is not damage", [p.sustained().dmg, p.sustained().heal > 0.0], [0.0, true])
	p = pw(["drone"]); ok("a drone counts every zap", Power.estimate(p.cast()).dmg > 140.0, true)
	p = pw(["dmg", "spark", "nail", "ball"], {"shuffle": true}); ok("shuffled estimate is stable", p.sustained().dmg, pw(["dmg", "spark", "nail", "ball"], {"shuffle": true}).sustained().dmg)
	ok("refresh clears recharge", p.wait_rech, 0.0)
	for row in [["x2", "saw0", "refresh"], ["quick", "quick", "x2", "spark", "refresh"]]:
		p = pw(row, {"mana": 100000, "delay": 0.05, "rech": 0.1}); var t := 0.0; var starts := 0
		while t < 5.0: p.cast(); starts += int(p._refresh or p._fresh); var dt := ceilf(maxf(p.wait_cast, p.wait_rech) * 60.0 - 0.01) / 60.0; p.tick(dt); t += dt
		ok("no row casts more than 30 times a second: %s (%.1f)" % [row, starts / t], starts / t < 30.1, true)
	p = pw(["x2", "spark", "refresh", "nail"]); ok("refresh starts over", [ids(p.cast()), p.wait_rech, ids(p.cast())], [["spark"], 0.0, ["spark"]])
	p = pw(["x4", "spark", "nail", "refresh"], {"rech": 2.0}); ok("refresh inside a multicast plays the row again, once", [ids(p.cast()), gap(p)], [["spark", "nail", "spark", "nail"], snappedf(2.0 - 2.0 * Power.REFRESH, 0.01)])
	p = pw(["dup2", "add_t", "nail", "fire"]); s = p.cast(); ok("a copied Add Trigger: the shot with its load, twice", [ids(s), parts(s)], [[["nail", ["fire"]], ["nail", ["fire"]]], [0.8, 0.8]])
	p = pw(["omega", "add_t", "nail", "fire"]); p.cast(); ok("add trigger is logic", [Mods.get_mod("add_t").type, Mods.get_mod("add_tm").type, Mods.get_mod("dup3").type], [Mods.T.META, Mods.T.META, Mods.T.META])
	var free: Array = Mods.order.filter(func(q): var m := Mods.get_mod(q); return m.type == Mods.T.PROJ and not m.get("hidden", false) and m.rc <= 0.0 and not m.has("reach")); ok("every projectile but Blink, Legacy Code and what stays in your hand has recoil", free, ["blink", "legacycode"])
	ok("no static has recoil", Mods.order.filter(func(q): return Mods.get_mod(q).type == Mods.T.STATIC and Mods.get_mod(q).rc != 0.0), [])
	p = pw(["rc_up", "x2", "buck", "rocket"]); ok("recoil adds up over a cast", snappedf(Mods.recoil(p.cast()), 0.01), 20.0)
	p = pw(["rc_off", "buck"]); ok("recoil never goes below zero", Mods.recoil(p.cast()), 0.0)
	p = pw(["rc_up", "boom"]); ok("kickback works on a static", Mods.recoil(p.cast()), 9.0)
	p = pw(["spark_t", "rocket"]); ok("payloads do not kick", snappedf(Mods.recoil(p.cast()), 0.01), 0.6)
	for q in [[["spark"], 0.0, 1.0], [["spark"], 6.0, 7.0], [["buck"], 1.0, 10.0], [["jitter", "nail"], 0.0, 22.0], [["focus", "buck"], 0.0, 0.0], [["x2", "nail", "buck"], 0.0, 9.0], [["spark_t", "buck"], 0.0, 1.0], [["boom"], 5.0, 0.0], [["bat"], 5.0, 0.0], [["jitter", "jitter", "jitter", "jitter", "jitter", "nail"], 0.0, 90.0]]: ok("the widest cone of %s" % [q[0]], snappedf(Mods.widest(pw(q[0]).cast(), q[1]), 0.01), q[2])
	p = pw(["rc_up", "rc_dmg", "nail"]); ok("newton turns recoil into damage", snappedf(p.cast()[0].dmul, 0.001), 1.49)
	# damage, crit and speed
	p = pw(["dmgm", "spark"], {"mana": 300}); s = p.cast(); ok("all-nighter burns half", [s[0].dmg, p.mana], [50.0, 145.0])
	p = pw(["dmgr", "spark"]); var rolls := {}; for i in 40: rolls[p.cast()[0].dmg] = true
	ok("performance review varies within its range", [rolls.size() > 10, rolls.keys().min() >= -10.0, rolls.keys().max() <= 40.0], [true, true, true])
	ok("all-nighter preview uses the real pool", snappedf(pw(["dmgm", "spark"], {"mana": 120}).preview()[0].est.dmg, 0.1), 31.5)      # 30 and the usual 5% crits
	# the end of the row, rule by rule
	p = pw(["spark", "crit", "fire"], {"mana": 10}); p.cast(); p.mana = 10; ok("too dear at the end: nothing comes out, and the row recharges", [p.cast(), p.mana, p.wait_rech > 0.0], [[], 10.0, true])
	p = pw(["ball", "myriad", "dmg", "nail"]); p.cast(); ok("everyone now stays in the row", ids(p.cast()), ["nail"])
	p = pw(["ball", "myriad", "nail", "dmg"]); p.cast(); s = p.cast(); ok("a modifier with no shot to its right does nothing", [ids(s), own(s, 0)], [["nail"], {}])
	s = pw(["x3", "spark", "dmg", "nail"]).cast(); ok("a modifier changes what is to its right and nothing to its left", [ids(s), own(s, 0), own(s, 1).dmg], [["spark", "nail"], {}, 10.0])
	for extra in ["dmg", "x2", "dup2", "add_t", "mana", "heavy", "tau"]:
		p = pw(["spark", "nail", extra], {"regen": 5}); var q := pw(["spark", "nail"], {"regen": 5}); var same := true
		for _k in 6: same = same and str(p.cast()) == str(q.cast()) and p.wait_cast == q.wait_cast and p.wait_rech == q.wait_rech and p.mana == q.mana; p.tick(1.0); q.tick(1.0)
		ok("%s behind the last shot changes nothing at all" % extra, same, true)
	p = pw(["dup2"]); ok("alone it finds nothing", p.cast(), [])
	# a condition takes out what the next module leads to as well
	p = pw(["if_air", "spark_t", "nuke"]); ok("what a trigger carries does not go off in your hand", [p.cast(), p.cast(), p.cast()], [[], [], []])
	p = pw(["if_air", "x2", "spark", "pulse", "laser"]); ok("a multicast sits out with all of it", [ids(p.cast()), p._fresh], [["laser"], true])
	p = pw(["if_air", "dup3", "bylaw", "spark", "nail"]); ok("so do copies and what they would take", ids(p.cast()), ["nail"])
	p = pw(["if_air", "if_low", "spark", "nail"]); ok("a condition inside goes with its own module", ids(p.cast()), ["nail"]); p = pw(["if_air", "add_t", "spark", "dmg", "fire", "nail"]); ok("an added trigger with its load", ids(p.cast()), ["nail"])
	p = pw(["if_low", "spark", "if_end"]); p.cond.low = true; ok("End If at the end is not a cast of its own", [ids(p.cast()), p.wait_rech > 0.0, ids(p.cast())], [["spark"], true, ["spark"]])
	# paid together or not at all, triggers too
	for row in [["add_t", "spark", "dmg2", "fire"], ["spark_t", "dmg2", "fire"], ["bylaw", "dmg2", "fire"]]: p = pw(row, {"mana": 100}); p.mana = 30; ok("no empty trigger for want of mana: %s" % [row], [p.cast(), p.mana], [[], 30.0]); p.mana = 100; ok("and all of it when there is enough: %s" % [row], p.cast()[1][0][3] != null, true)
	# recharge counts from anywhere in the row
	for row in [["nuke", "spark"], ["spark", "nuke"]]: p = pw(row); p.cast(); p.cast(); ok("a nuke recharges just as long in front: %s" % [row], gap(p), 4.7)
	p = pw(["if_alt", "nuke", "spark"]); var turns := []; for i in 6: p.mana = 60 if i < 2 else 1000; turns.append(ids(p.cast())); p.wait_rech = 0.0
	ok("every other: a cast that waits for its mana does not count as a turn", turns, [[], [], ["nuke"], ["spark"], ["spark"], ["nuke"]])
	p = pw(["spark", "refresh", "pulse"]); p.cast(); ok("Refresh goes on with the row at once", ids(p.cast()), ["spark"]); p = pw(["dup2", "refresh", "spark"]); ok("even inside a copy", ids(p.cast()), ["spark"])
	var mixed := {"shuffle": true, "regen": 60, "mana": 200}; ok("a shuffled power promises the same wherever its modules lie", snappedf(pw(["dmg", "spark", "fire", "nail"], mixed).sustained().dmg, 0.001), snappedf(pw(["nail", "fire", "dmg", "spark"], mixed).sustained().dmg, 0.001))
	var turn := pw(["spark", "refresh"]).sustained(); ok("a row that never ends still has rounds (%.2f s)" % turn.time, turn.time < 0.5, true)
	ok("a group beyond the pool is called out", [pw(["nuke"], {"mana": 60}).sustained().big, pw(["spark"]).sustained().big], [true, false])
	p = pw(["spark", "tau"]); p.cast(); ok("tau at the end does nothing", ids(p.cast()), ["spark"])
	p = pw(["spark", "add_t", "nail"]); p.cast(); ok("an added trigger at the end has nothing to set off", ids(p.cast()), ["nail"])
	p = pw(["if_low", "fire", "if_else", "nail", "if_end"]); p.cond.low = true; ok("the other branch leaves at once", [ids(p.cast()), p.wait_rech > 0.0, ids(p.cast())], [["fire"], true, ["fire"]])
	p = pw(["nail", "ball", "x3", "spark"]); p.cast(); p.cast(); p.cast(); ok("and then it starts over", ids(p.cast()), ["nail"])
	p = pw(["nail", "x2", "fire"], {"casts": 2}); ok("the potential's own draws stop at the end, too", ids(p.cast()), ["nail", "fire"])
	p = pw(["omega", "div10", "omega", "echo", "mu", "tau", "x8", "dup3", "bees", "bees", "phi", "add_t"])
	var t0 := Time.get_ticks_usec()
	for i in 200: p.mana = 1000; p.cast()
	ok("pathological build bounded (<3 ms/cast)", (Time.get_ticks_usec() - t0) / 200 < 3000, true)
	# fuzz: random builds must never hang or lose cards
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
	for kind in Mods.POT_KINDS.size(): for rar in range(1, 5):
		var seen := {}
		for i in 200:
			var pt := Mods.roll_type(rng, kind, rar); seen[str([pt.delay, pt.rech, pt.mana, pt.regen, pt.cap, pt.spread])] = true
			var b := Mods.pot_base(kind, rar, pt.shuffle, pt.casts); if pt.speed < 0.4 or pt.speed > 3.3 or not Mods.gifts(pt).all(func(a): return Mods.can_learn("always:" + a) and not Mods.is_shot(Mods.get_mod(a)) and Mods.get_mod(a).mana >= 0 and Mods.get_mod(a).cd >= 0.0 and Mods.get_mod(a).rt >= 0.0) or kind == Mods.GIFTED and Mods.gifts(pt).size() != (2 if rar >= 3 else 1) or kind == Mods.CROWDED and pt.casts < 2: bad += 1
			for a in ["delay", "rech", "mana", "regen", "cap", "spread"]: var g := Mods.pot_range(b, a); if pt[a] < g[0] - 0.001 or pt[a] > g[1] + 0.001 or typeof(pt[a]) != typeof(b[a]): bad += 1
			if Mods.pot_type(pt) != Mods.pot_base(kind, rar): bad += 1
		if seen.size() < 190: same += 1
	var plain := Mods.POT_KINDS.find_custom(func(k): return k.n == "Precise"); ok("slots by grade, before the type has its say", range(1, 5).map(func(r): return Mods.pot_range(Mods.pot_base(plain, r), "cap")), [[6, 10], [9, 15], [12, 20], [15, 25]])
	ok("every type has more slots with every grade, Vast the most", range(1, 5).all(func(r): return range(Mods.POT_KINDS.size()).all(func(k): var c: int = Mods.pot_base(k, r).cap; return c > Mods.pot_base(k, r - 1).cap and (k == 4 or c < Mods.pot_base(4, r).cap))), true)
	ok("potential rolls stay in range and know their type", bad, 0); ok("same type, different rolls", same, 0)
	var gifted := 0; for i in 4000: gifted += int(Mods.roll_potential(rng, i % 5).always != "")
	var shuf := [0, 0]; for i in 1000: shuf[0] += int(Mods.roll_type(rng, Mods.CHAOTIC, 1 + i % 4).shuffle); shuf[1] += int(Mods.roll_type(rng, 4, 1 + i % 4).shuffle)
	ok("Chaotic always shuffles, others seldom", shuf[0] == 1000 and shuf[1] < 400, true)
	ok("only a few potentials always cast something", gifted > 400 and gifted < 700, true)

# ---- what makes deep builds: time that can be gone, mana on credit, logic that copies logic, rows that go round, and bonuses that add up
func _depth() -> void:
	Mods.at(0); var p := pw(["rech", "rech", "spark"]); p.cast(); ok("recharge can be gone altogether", [p.wait_rech, p.wait_cast > 0.1], [0.0, true])
	p = pw(["nowait", "sign", "spark"], {"delay": 0.8}); p.cast(); var w := p.wait_cast; p.cast(); ok("no cast delay, but only in this cast", [w, p.wait_cast > 0.8], [Power.TICK, true])
	p = pw(["quick", "sign"]); p.cast(); ok("time comes off in full", snappedf(p.wait_cast, 0.001), 0.33); p = pw(["stapler"], {"rech": 0.3}); p.cast(); ok("a stapler shortens the recharge", gap(p), 0.15)
	p = pw(["mana", "nuke"], {"mana": 125}); ok("mana from in front pays for what the pool could not hold", [ids(p.cast()), p.mana], [["nuke"], 5.0]); p = pw(["mana", "spark"], {"mana": 40}); p.cast(); ok("and what is left over does not stay", p.mana, 40.0)
	p = pw(["mana", "nuke"], {"mana": 125}); ok("the mark on the mana bar knows", p.next_cost(), 120.0); p.mana = 119.0; ok("too little is still too little", p.cast(), [])
	# logic, one level deep
	p = pw(["phi", "alpha", "spark"]); ok("a copy of a copier copies", [ids(p.cast()), ids(p.cast())], [["spark"], ["spark"]])
	ok("two that copy everything end", ids(pw(["omega", "omega", "spark"]).cast()), ["spark", "spark"]); p = pw(["phi", "spark", "refresh", "nail"]); ok("copiers reach behind Refresh", ids(p.cast()), ["spark", "nail"])
	p = pw(["omega", "alpha", "phi", "spark"]); var s := p.cast(); ok("and never without end", [p._plays < 40, ids(s)], [true, ["spark", "spark", "spark"]]); p = pw(["x2", "spark", "gamma", "dmg", "add_t"], {"mana": 500}); p.cast(); ok("a copied trigger with nothing behind it is harmless", p.wait_cast > 0.0, true)
	p = pw(["tau", "add_t", "spark", "nail"]); ok("a copied trigger takes the next shot for its load", ids(p.cast()), [["spark", [["spark", ["nail"]]]]])
	var sum := func(l: Array) -> float: return l.reduce(func(n2, u): return n2 + (u[4] * u[5] if u.size() > 5 else 1.0), 0.0)
	for row in [["dup2", "x2", "dup2", "spark_t", "nail", "spark"], ["div10", "x2", "div10", "spark_t", "nail", "spark"], ["dup3", "x2", "dup2", "spark_2t", "nail", "fire", "spark"]]:
		s = pw(row, {"mana": 9000}).cast(); var holds: Array = s[1].filter(func(u): return u[3] != null); var most := 0; for u in holds: most = maxi(most, u[3][1].size())
		ok("copies of copies: loads are shared out like what carries them %s" % [row], snappedf(holds.reduce(func(n2, u): return n2 + sum.call(u[3][1]), 0.0) / sum.call(holds) / most, 0.01), 1.0)
	# the row that goes round
	p = pw(["spark", "nail", "x3", "p_loop"]); var got := [ids(p.cast()), ids(p.cast()), p.wait_rech]; ok("a Revolving Door goes on from the start", [got, ids(p.cast()), p.wait_rech > 0.0, p._fresh], [[["spark"], ["nail"], 0.0], ["spark", "nail"], true, true])
	p = pw(["spark", "nail", "dmg", "p_loop"]); p.cast(); p.cast(); s = p.cast(); ok("a modifier at the end finds the first shot", [ids(s), s[0].dmg], [["spark"], 10.0]); p = pw(["x4", "spark", "p_loop"]); ok("but no module is played twice in a cast", ids(p.cast()), ["spark"])
	p = pw(["spark", "nail", "p_loop"]); var q := pw(["spark", "nail"]); var same := true; for _k in 6: same = same and str(p.cast()) == str(q.cast()) and p.wait_rech == q.wait_rech
	ok("with nothing at the end that wants more it changes nothing", same, true); p = pw(["spark", "nail", "spark_t", "p_loop"]); p.cast(); p.cast(); ok("a trigger at the end carries the start", ids(p.cast()), [["spark_t", ["spark"]]])
	p = pw(["fire", "x2", "p_loop"], {"mana": 40}); p.cast(); p.mana = 10; ok("what cannot be paid is not played there either", [p.cast(), p.mana], [[], 10.0])
	# a second copy counts, for every modifier
	var flat := []; for id in Mods.order:
		var m := Mods.get_mod(id); if m.type != Mods.T.MOD or m.get("hidden", false) or m.m.is_empty(): continue
		if not m.m.keys().any(func(k): return not k in Mods.OR_KEYS and k != "blood"): flat.append(id)
	ok("no modifier is only on or off", flat, [])
	var hits := func(row: Array) -> float: return Power.estimate(pw(row).cast()).dmg
	for q2 in [["critx", ["crit2", "crit2"], "spark"], ["mach", [], "nail"], ["accel", [], "ball"], ["near", [], "bat"], ["rc_dmg", [], "bowl"], ["follow", [], "bat"]]: var one: float = hits.call(q2[1] + [q2[0], q2[2]]); var two: float = hits.call(q2[1] + [q2[0], q2[0], q2[2]]); var none: float = hits.call(q2[1] + [q2[2]]); ok("twice %s adds as much again" % q2[0], absf((two - one) - (one - none)) < 0.12 * (one - none), true)
	# the new modules
	s = pw(["x3", "spark", "marker", "nail"]).cast(); ok("a Highlighter works to its right only", [own(s, 0), own(s, 2).crit], [{}, 0.08]); s = pw(["x2", "dup2", "marker", "nail"]).cast(); ok("and copies add up", [ids(s), own(s, 2).crit], [["marker", "marker", "nail"], 0.16])
	var e := Power.estimate(pw(["spark_t", "boom"]).cast()); var e2 := Power.estimate(pw(["pierce", "spark_t", "boom"]).cast()); ok("a trigger that goes through three goes off three times", [snappedf(e2.dmg / e.dmg, 0.1), snappedf(e2.pack / e.pack, 0.1) >= 2.8], [1.0, true])
	var chain := func(n: int) -> float: return Power.estimate(pw(range(n * 2).map(func(i): return "spark_t" if i % 2 else "pierce") + ["boom"], {"cap": 26, "mana": 9000}).cast()).pack
	var c1: float = chain.call(1); ok("triggers inside of triggers: of three in a line there are six ways, then ten, and never more than Power.SPARE allows", [snappedf(chain.call(2) / c1, 0.1) in [2.0, 2.1, 2.2], snappedf(chain.call(3) / c1, 0.1) < 4.0, chain.call(8) < c1 * (3.0 + Power.SPARE) * 1.4], [true, true, true])
	e = Power.estimate(pw(["gossip"]).cast()); ok("gossip reaches the whole group", snappedf(e.pack / e.dmg, 0.1), 5.0); e = Power.estimate(pw(["hop", "spark"]).cast()); ok("word of mouth: three more", snappedf(e.pack / e.dmg, 0.1), 4.0)
	ok("Breadcrumbs: slow shots drop more", Power.estimate(pw(["add_drip", "nado", "spark"]).cast()).dmg - Power.estimate(pw(["nado"]).cast()).dmg > 1.9 * (Power.estimate(pw(["add_drip", "nail", "spark"]).cast()).dmg - Power.estimate(pw(["nail"]).cast()).dmg), true)

# ---- what the editor tells you about a build
func _at(slots: Array, o := {}) -> Power: var p := Mods.starter_potential(Mods.LATENT).duplicate(); p.merge(o, true); return Power.new(p, slots)
func _codes(p: Power, i: int) -> Array: return Why.look(p)[i].why.map(func(w): return w[0])
func _tells(name: String, slots: Array, i: int, st: int, code: String, o := {}) -> void:
	var p := _at(slots, o); var l: Dictionary = Why.look(p)[i]; ok("why: %s (%s)" % [name, l], [l.st, code in _codes(p, i)], [st, true])

func _why() -> void:
	Mods.at(0)
	const RICH := {"mana": 2000, "regen": 900, "cap": 12}
	# order matters, and why
	ok("why: three orders of the same modules", [["dmg", "spark", "spark"], ["spark", "dmg", "spark"], ["spark", "spark", "dmg"]].map(func(s): return snappedf(_at(s).sustained().dmg, 0.1)), [59.1, 59.1, 43.4])
	ok("why: a modifier says what it adds", _codes(_at(["dmg", "spark", "spark"]), 0), ["more"])
	_tells("a modifier with no shot to its right", ["spark", "spark", "dmg"], 2, Why.NOT, "tail")
	# more modules, less damage
	const POOR := {"regen": 18}; var a := _at(["spark", "spark", "fire"], POOR).sustained(); var b := _at(["spark", "spark", "fire", "fire"], POOR).sustained(); var parts := Why.split(a, b); var sum: float = parts.reduce(func(n, q): return n + q[3], 0.0)
	ok("why: a second fireball that nobody can pay adds nothing", b.dmg < a.dmg * 1.02, true); ok("why: the causes add up", absf(sum - (b.dmg - a.dmg)) < 0.001, true)
	ok("why: more a round, but slower and short of mana", parts.map(func(q): return [q[0], int(signf(q[3]))]), [["round", 1], ["time", -1], ["keep", -1]])
	for k in [2, 3]: _tells("a fireball that has to wait for its mana works all the same", ["spark", "spark", "fire", "fire"], k, Why.WORKS, "ok", POOR)
	ok("why: it is the power that is short of mana", Why.sum(_at(["spark", "spark", "fire", "fire"], POOR)).k, "mana")
	_tells("a cast of more than the pool holds plays what fits", ["fire", "fire", "fire"], 2, Why.NOT, "mana_never", {"casts": 3, "mana": 50}); _tells("a group beyond the pool", ["omg", "omg", "omg", "fire"], 3, Why.NOT, "mana_big_group"); _tells("more than the pool holds", ["nuke", "spark"], 0, Why.NOT, "mana_big")
	# small number, good module
	_tells("bounce", ["bounce", "spark", "spark"], 0, Why.WORKS, "does"); ok("why: what bounce does", Why.look(_at(["bounce", "spark", "spark"]))[0].why[0], ["does", "bounce"]); _tells("pierce", ["pierce", "spark", "spark"], 0, Why.WORKS, "crowd")
	var l := _at(["laser", "laser"]).sustained(); ok("why: a laser goes through three of the group", [snappedf(l.dmg, 0.1), snappedf(l.pack / l.dmg, 0.1)], [75.8, 3.0])
	var sp: Dictionary = Power.estimate(pw(["split", "spark"]).cast()); ok("why: splitting hits again", snappedf(sp.dmg / 10.5, 0.01), 2.26)
	# modules that do nothing where they are
	ok("why: quicker is always quicker", Why.look(_at(["quick", "spark"]))[0].st, Why.WORKS); ok("why: less recharge from anywhere", [["rech", "spark", "spark"], ["spark", "rech", "spark"]].map(func(s): var p := _at(s, RICH); return [Why.look(p)[s.find("rech")].st, p.sustained().time < _at(["spark", "spark"], RICH).sustained().time - 0.1]), [[Why.WORKS, true], [Why.WORKS, true]])
	_tells("nothing to multiply", ["dup3"], 0, Why.NOT, "div_end", RICH); _tells("divide at the end", ["spark", "nail", "dup3"], 2, Why.NOT, "tail", RICH); _tells("nothing to copy", ["spark", "sigma"], 1, Why.NOT, "copy_none", RICH); _tells("trigger without a shot", ["spark", "add_t"], 1, Why.NOT, "tail", RICH); _tells("trigger with nothing to set off", ["spark_t"], 0, Why.PARTLY, "load_none", RICH)
	_tells("a condition that does not hold", ["if_low", "dmg", "spark"], 1, Why.PARTLY, "cond"); _tells("every other cast", ["if_alt", "dmg", "spark"], 1, Why.PARTLY, "cond_some", RICH); _tells("cut off by Refresh", ["x2", "spark", "refresh", "nail"], 3, Why.NOT, "cut", RICH)
	_tells("two added triggers for one shot", ["add_t", "add_tm", "spark", "nail"], 0, Why.NOT, "dup", RICH); _tells("the later one is it", ["add_t", "add_tm", "spark", "nail"], 1, Why.WORKS, "ok", RICH); _tells("homing on a laser", ["home", "laser"], 0, Why.NOT, "deaf", RICH); _tells("speed on a blast", ["fast", "boom"], 0, Why.PARTLY, "deaf_part", RICH)
	_tells("a fifth one still adds", ["omg", "omg", "omg", "omg", "omg", "spark"], 4, Why.WORKS, "more", RICH); _tells("critical beyond certain", ["crit2", "crit2", "crit2", "crit", "spark"], 3, Why.WORKS, "more", RICH)
	_tells("copies of copies all count", ["div10", "div10", "spark"], 1, Why.WORKS, "times", RICH); _tells("the other branch", ["if_alt", "dmg", "if_else", "nail", "if_end", "spark"], 3, Why.PARTLY, "else", RICH)
	_tells("logic copies logic", ["div10", "omega", "spark"], 0, Why.WORKS, "times", RICH); _tells("but not a condition", ["div10", "if_alt", "spark"], 0, Why.NOT, "div_one", RICH); ok("Everything Everywhere leaves Gone Viral alone", ids(_at(["omega", "div10", "spark", "dmg"], RICH).cast()).count("spark") <= 2, true)
	_tells("a gnome", ["bylaw", "spark"], 0, Why.WORKS, "load_does", RICH); ok("why: and not that it moves you", "does" in _codes(_at(["bylaw", "spark"], RICH), 0), false); _tells("strength for a gnome", ["dmg", "bylaw", "spark"], 0, Why.NOT, "own", RICH)
	_tells("crits and the fire on the floor", ["crit", "molotov"], 0, Why.WORKS, "ground", RICH); _tells("speed and the blast", ["mach", "fire"], 0, Why.WORKS, "direct", RICH)
	_tells("Otherwise on its own", ["spark", "if_else", "nail"], 1, Why.NOT, "stray", RICH); _tells("Otherwise", ["if_low", "spark", "if_else", "nail", "if_end"], 2, Why.WORKS, "gate_else", RICH); _tells("End If", ["if_low", "spark", "if_end", "nail"], 2, Why.WORKS, "gate", RICH)
	_tells("piercing keeps the blast", ["pierce", "fire"], 0, Why.WORKS, "crowd", RICH); _tells("full pool", ["mana", "spark"], 0, Why.NOT, "full", RICH)
	# several shots with a trigger: what each of them took along
	var got := func(slots: Array, o: Dictionary, i: int) -> Array: var w: Array = Why.look(_at(slots, o))[i].why.filter(func(q): return q[0].begins_with("load") and q[-1] is Array); return [] if w.is_empty() else w[0][-1].map(func(e): return [e[1], e[2]])
	const GNOMES := ["dup3", "bylaw", "spark", "nail"]
	ok("copies of a trigger all bring the same", ids(pw(GNOMES).cast()), [["bylaw", ["spark"]], ["bylaw", ["spark"]], ["bylaw", ["spark"]]]); _tells("three gnomes with one module", GNOMES, 1, Why.WORKS, "load_does", RICH)
	ok("why: a copied group takes nothing", got.call(["omega", "spark_t", "nail", "x2"], RICH, 0), [[[], "still"]])
	_tells("what it sets off is beyond the pool", ["spark_t", "nuke"], 0, Why.NOT, "mana_big_group"); _tells("what a copy sets off is too dear", ["spark_t", "nail", "alpha", "nuke"], 2, Why.PARTLY, "load_mana")
	var map: Dictionary = _at(GNOMES, RICH).preview()[0]; ok("line map: a branch for each copy", [map.fan, map.lanes[1]], [[[0, [1], 3, true]], [[2, 1]]]); ok("line map: a copied group", _at(["omega", "spark", "nail"], RICH).preview()[0].fan, [[0, [1, 2], 1, false]])
	# the arrows of the editor: who changes, sets off, brings out or copies whom
	var arrows := func(slots: Array) -> Array: return _at(slots, RICH).preview().map(func(g): return g.links)
	ok("arrows: a modifier reaches every shot of its cast and no later one", arrows.call(["dmg", "x2", "spark", "nail", "fire"]), [[[0, 2, "mod"], [0, 3, "mod"], [1, 2, "draw"], [1, 3, "draw"]], []])
	ok("arrows: it does not reach what a trigger sets off", arrows.call(["dmg", "spark_t", "x2", "boom", "fire"])[0], [[0, 1, "mod"], [1, 3, "load"], [1, 4, "load"], [2, 3, "draw"], [2, 4, "draw"]])
	ok("arrows: behind the trigger it does", arrows.call(["spark_t", "dmg", "fire"])[0], [[1, 2, "mod"], [0, 2, "load"]])
	ok("arrows: none from what has no shot to its right", arrows.call(["x2", "spark", "nail", "dmg"]), [[[0, 1, "draw"], [0, 2, "draw"]]]); ok("arrows: and none to the left", arrows.call(["x2", "spark", "dmg", "nail"])[0], [[2, 3, "mod"], [0, 1, "draw"], [0, 3, "draw"]])
	ok("arrows: a copied group", arrows.call(["omega", "spark", "nail"])[0], [[0, 1, "copy"], [0, 2, "copy"]])
	ok("arrows: what a trigger sets off, and when", _at(["add_tm", "spark", "nail"], RICH).preview()[0].loads, [[1, Mods.TRIG_TIMER, [2]]])
	ok("frames: a module belongs to the first cast that plays it", Why.casts(_at(["spark", "nail", "dmg"], RICH).preview()), [[0], [1]])
	ok("why: copying a Divide does not spoil its own turn", Why.look(_at(["omega", "spark", "dup2", "nail"], RICH))[2].st, Why.WORKS)
	# a module that never gets a turn can still be played
	_tells("behind Refresh, but copied", ["phi", "spark", "refresh", "nail"], 3, Why.WORKS, "copied_only", RICH); _tells("behind Refresh, and not copied", ["x2", "spark", "refresh", "nail"], 3, Why.NOT, "cut", RICH); _tells("past the last shot, but copied", ["mu", "spark", "dmg"], 2, Why.WORKS, "copied_only", RICH); _tells("played and copied", ["omega", "spark"], 1, Why.WORKS, "copied", RICH)
	_tells("too dear for a turn, free as a copy", ["alpha", "spark", "nuke"], 2, Why.NOT, "mana_big"); _tells("a copier at the front", ["phi", "spark", "nuke"], 2, Why.PARTLY, "copied_only")
	var lend := _at(["spark", "refresh", "nail"], RICH); lend.other = ["zeta", "spark"]; lend.other_pot = Mods.starter_potential(Mods.TEMPER); var told := Why.look(lend); ok("why: lent to the other power", [told[2].st, told[2].why[0]], [Why.WORKS, ["lent_only", "zeta"]]); lend.other = ["spark"]; ok("why: and not without the Wi-Fi", Why.look(lend)[2].st, Why.NOT)
	_tells("nothing left to shorten", ["rech", "rech", "rech", "rech", "spark"], 3, Why.NOT, "late", {"mana": 2000, "regen": 900, "rech": 0.35}); _tells("while the first one works", ["rech", "rech", "spark"], 0, Why.WORKS, "ok", {"mana": 2000, "regen": 900, "rech": 0.35})
	_tells("a door that turns", ["spark", "x3", "p_loop"], 2, Why.WORKS, "loops", RICH); _tells("what goes round says so", ["spark", "nail", "x2", "p_loop"], 2, Why.WORKS, "wrap", RICH); _tells("not enough even so", ["spark", "x3", "p_loop"], 1, Why.PARTLY, "short_round", RICH); _tells("a door that does not", ["spark", "spark", "p_loop"], 2, Why.NOT, "loops_not", RICH); _tells("a highlighter with nobody to its right", ["marker", "spark"], 0, Why.PARTLY, "gives_none", RICH)
	ok("what the next cast is", [_at(["dmg", "x2", "spark", "nail", "fire"], RICH).upcoming()[1], _at(["if_low", "nuke", "spark"], RICH).upcoming()[1]], [[0, 1, 2, 3], [0, 2]])
	var fan := ["m_wet", "dmg", "m_ice", "trident", "slash", "frost", "frost"]; _tells("no warning about what chance leaves to a shuffled fan", fan, 3, Why.WORKS, "short_mixed", RICH.merged({"shuffle": true})); _tells("in order it does", fan, 3, Why.WORKS, "ok", RICH); _tells("two for three", ["trident", "spark", "nail"], 0, Why.PARTLY, "short_part", RICH)
	_tells("unless the row does not hold enough", ["trident", "spark", "nail"], 0, Why.PARTLY, "short_part", RICH.merged({"shuffle": true})); _tells("a chainsaw speeds up what it is cast with", ["x2", "saw0", "axe"], 1, Why.WORKS, "faster", RICH.merged({"delay": 0.3})); _tells("and nobody in a cast of its own", ["saw0", "axe"], 0, Why.WORKS, "faster_alone", RICH.merged({"delay": 0.3}))
	var hungry := _at(["x2", "saw0", "axe"], {"mana": 154, "regen": 60}); var purse := Why.purse(hungry); ok("what the mana allows: more used than comes back", [purse[0] > purse[1], purse[2]], [true, 1]); ok("and to spare", Why.purse(_at(["spark"], RICH))[2], 0)
	# a round taken apart: what the modules put in is the round, whatever is in the row
	for row in [["x2", "saw0", "axe"], ["dmg", "spark_t", "x2", "boom", "fire", "nail", "crit"], ["dup3", "bylaw", "spark", "nail", "spark"], ["dmgm", "rocket", "mana", "bees"], ["m_wet", "dmg", "x3", "slash", "frost", "frost"]]: for o in [{"mana": 154, "regen": 60}, {"mana": 154, "regen": 60, "shuffle": true}]:
		var one := _at(row, o); var bl := Why.bill(one); var su := one.sustained(); var all := {"dmg": 0.0, "time": 0.0, "mana": 0.0}; for i in bl.rows: for k in all: all[k] += bl.rows[i][k]
		ok("the parts of %s are the whole%s" % [row, " shuffled" if o.has("shuffle") else ""], [absf(all.dmg - bl.dmg) < 0.01 * bl.dmg, absf(all.time - bl.time) < 0.001, absf(bl.dmg / bl.time * bl.keep - su.dmg) < 0.01 * su.dmg, o.has("shuffle") or absf(all.mana - bl.mana) < 0.5], [true, true, true, true])
	var saws := Why.bill(_at(["x2", "saw0", "axe"], {"mana": 154, "regen": 60, "delay": 0.5})); ok("the axe hits, the chainsaw saves time", [saws.rows[2].dmg > saws.rows[1].dmg, saws.rows[1].time < -0.5, saws.rows[2].time > 0.3], [true, true, true])
	# short of mana: the row waits, in order, and what costs nothing much does not eat the mana of what is dear
	var dry := pw(["spark", "axe"], {"mana": 200, "regen": 100, "rech": 0.0}); dry.mana = 12.0; var seq := [ids(dry.cast())]; dry.tick(0.1); seq.append([ids(dry.cast()), dry.waiting, snappedf(dry.lack, 0.01)]); dry.tick(0.5); seq.append(ids(dry.cast())); ok("a cast waits for its mana, and nothing cheaper goes first", seq, [["spark"], [[], true, 0.13], ["axe"]])
	var big := pw(["nuke", "spark"], {"mana": 100, "regen": 100}); big.mana = 50.0; big.cast(); var held := big.waiting; big.mana = 100.0; ok("what the pool cannot hold is left out once it is full", [held, ids(big.cast())], [true, ["spark"]])
	var kit := ["quick", "m_fire", "m_zap", "punch", "saw0", "axe"]; var tight := {"casts": 5, "delay": 0.36, "rech": 0.19, "mana": 469, "regen": 155, "cap": 10}; var full := pw(kit, tight).sustained().dmg as float; ok("a build short of mana gets stronger without what only costs", pw(kit.slice(3), tight).sustained().dmg > full * 1.15, true)
	# what a build does for itself is in the forecast
	var dip := func(two: Array) -> float: return pw(["dmg"] + two + ["m_boom", "accel", "dup2", "randx", "bees"], {"mana": 470, "regen": 190}).sustained().dmg
	ok("modifiers that change places do not change what chance copies", dip.call(["omg", "steal"]), dip.call(["steal", "omg"]))
	var calm := {"mana": 5000, "regen": 900, "delay": 0.5}; var hit := func(row: Array) -> float: return pw(row, calm).sustained().round
	ok("a fire axe crits what it has set alight", snappedf(hit.call(["axe"]) / (72.0 * 1.05), 0.1), 1.9); ok("stamps are on the card after a few swings", hit.call(["punch", "bat"]) / hit.call(["bat"]) > 1.5, true); ok("an opening is there for the others", hit.call(["opener", "bat"]) > hit.call(["opener"]) + hit.call(["bat"]) * 1.3, true); ok("water before lightning", hit.call(["water", "zap"]) > hit.call(["water"]) + hit.call(["zap"]) * 1.3, true); ok("grease brings mana back", pw(["grease", "bat"], calm).sustained().kept > 5.0, true)
	var mix := _at(fan, RICH.merged({"shuffle": true})); var deals := {}; for k in 12: var d := mix.deal(k); deals[str(d.map(func(g): return g.trace))] = true; ok("a deal plays every module once", range(fan.size()).all(func(s): return d.any(func(g): return g.trace.any(func(t): return t[0] == s))), true)
	ok("and the next one has another order", deals.size() > 6, true); ok("the same deal looks the same again", str(mix.deal(3)), str(_at(fan, RICH.merged({"shuffle": true})).deal(3)))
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
	Mods.at(0)
	var rng := RandomNumberGenerator.new(); rng.seed = 21; var all := Mods.order.filter(func(id): return not Mods.db[id].get("hidden", false)); var simple := all.filter(func(id): return _plain(Mods.db[id])); var broke := {}; var rounds := 0; var dry := 0
	var fail := func(law: String, what) -> void:
		if not broke.has(law): broke[law] = [0, what]
		broke[law][0] += 1
	for b in 6000:
		var easy := b % 2 == 0; var from: Array = simple if easy else all; var row := []; for k in 1 + rng.randi() % 12: row.append(from[rng.randi() % from.size()] if rng.randf() < 0.75 else ["spark", "dmg", "x2", "fire", "rech"][rng.randi() % 5])
		var full: int = [35, 90, 250, 100000][rng.randi() % 4]; var p := pw(row, {"mana": full, "regen": 0, "casts": 1 + rng.randi() % 3, "shuffle": rng.randf() < 0.25, "rech": 5.0}); p.other = ["spark", "dmg", "boom", "x2"]; p.rng.seed = b; p.reset(); p.mana = full; p.tell = true
		var cards: Array = range(row.size()).filter(func(i): return Mods.get_mod(row[i]).type != Mods.T.PASSIVE); var seen := []; var saved := [0.0, 0.0]; var last: int = range(row.size()).reduce(func(n, i): return i if Mods.is_shot(Mods.get_mod(row[i])) else n, -1)
		for c in (8 if not cards.is_empty() else 0):
			for k in p.cond: p.cond[k] = rng.randf() < 0.5
			if rng.randf() < 0.3: p._alt.clear()
			if c % 3 == 0: p.mana = full * rng.randf_range(0.2, 1.0)
			var had := p.mana; var burns: bool = row.has("dmgm"); p.said.clear(); var tree := p.cast(); var name := [row, "mana %d" % full, "cast %d" % c, p.trace.map(func(t): return t[0])]
			if p.waiting:      # nothing happened, and it is over as soon as the pool is full
				if not tree.is_empty() or p.mana != had or not p.trace.is_empty(): fail.call("waiting for mana changes nothing", name)
				if had >= full: fail.call("a full pool never waits", name)
				p.mana = full; p.wait_cast = 0.0; continue
			if p.mana < -0.001 or p.mana > full + 0.001: fail.call("mana stays between empty and full", [name, p.mana])
			var paid: float = 0.0 if tree.is_empty() else p.trace.reduce(func(n, t): return n + Mods.get_mod(row[t[0]]).mana, 0.0)      # nothing came out: nothing to pay
			if not burns and row.all(func(s): return Mods.get_mod(s).mana >= 0) and (had - p.mana > paid + 0.01 or (not p._starved and paid - had + p.mana > 0.01)): fail.call("every module drawn is paid, nothing else is", [name, had, p.mana, paid])
			if tree.is_empty() and p._starved and p.pot.casts == 1: dry += 1; if had - p.mana > 0.01: fail.call("a cast that fails for want of mana costs nothing", [name, had, p.mana])
			var now: Array = p.deck + p.discard + p.hand + p._skipped; now.sort(); if now != cards: fail.call("no module is lost or doubled", [name, now])
			var got := p.trace.map(func(t): return t[0]); if not p._refresh and got.any(func(i): return got.count(i) > 1): fail.call("a module is drawn once", name)
			if easy:
				var sum := {}; var under := {}; for t in p.trace: var m := Mods.get_mod(row[t[0]]); if m.has("m") and not m.has("rnd") and not m.has("burn") or m.has("gives"): p._merge(sum if t[1] == 0 else under, m.gives if m.has("gives") else m.m)
				if not tree.is_empty() and not burns and not row.has("dmgr") and not row.has("wildcard"):
					var want := Power._settle(sum, tree); if want.keys().any(func(k): return absf(float(want[k]) - float(tree[0].get(k, 0.0))) > 0.001) or tree[0].size() != want.size(): fail.call("a cast carries its own modifiers and no others", [name, tree[0], want])
				if not tree.is_empty(): for t in p.trace: Power._slower(saved, Mods.get_mod(row[t[0]]).rt)
				seen.append_array(got)
				if p._fresh:
					rounds += 1; if p._any and absf(p.wait_rech - (Power.TICK if tree.is_empty() else p.wait_cast) - Power.shorter(5.0 + saved[0], saved[1])) > 0.001: fail.call("recharge is the potential's and that of every module played this round", [name, p.wait_rech, saved])
					if full == 100000 and p.mana > 90000 and cards.any(func(i): return not seen.has(i) and (p.pot.shuffle or i < last)): fail.call("with mana to spare every module up to the last shot gets its turn each round", [name, seen])
					saved = [0.0, 0.0]; seen = []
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
	Mods.at(0)
	var rng := RandomNumberGenerator.new(); rng.seed = 11
	# starting powers: two different potentials out of four, any of them in either hand. About equally strong, with modules anybody may own, and always some of both kinds
	var N := Mods.STARTERS.size(); var kinds := [{}, {}]; var builds := []; var lo := []; var hi := []; var drawn := {}; var off := {}; var fell := 0; var has := {}; var t1 := Time.get_ticks_usec(); var sum := [1e9, 0.0]; var pairs := {}; var far := 0.0
	for i in N: builds.append({}); lo.append(1e9); hi.append(0.0)
	var no := func(what: String) -> void: off[what] = off.get(what, 0) + 1
	for i in 1200:
		var both := Power.starters(rng); var mods := 0; var shots := 0; var of := both.map(func(w): return Mods.starter_of(w.pot)); drawn[str(of)] = drawn.get(str(of), 0) + 1; var all := 0.0
		for h in 2:
			var w: Power = both[h]; var k: int = of[h]; var heavy: bool = k > of[1 - h]; var base := Mods.starter_potential(k); var x: float = w.rate()[0]; var sl := w.slots.filter(func(s): return s != ""); lo[k] = minf(lo[k], x); hi[k] = maxf(hi[k], x); builds[k][str(sl)] = true; all += x
			if i < 60: far = maxf(far, absf(w.sustained().dmg / x - 1.0))
			var main: Array = sl.filter(func(s): return s in Power.FIRST_SHOTS[int(heavy)]); if main.is_empty() or not Power.first_fair(Power.first_range(heavy, main[0]), w.rate()): no.call("strength")
			if not heavy and sl.any(func(s): return Mods.melee(Mods.get_mod(s))): no.call("the quick one reaches far")
			if w.pot.cap != base.cap or w.pot.casts != base.casts or w.pot.speed != base.speed or w.pot.rar != 0 or Mods.pot_type(w.pot) != base: no.call("the potential")
			if w.pot == base: fell += 1
			for a in ["delay", "rech", "mana", "regen", "spread"]: var g := Mods.pot_range(base, a); if w.pot[a] < g[0] - 0.001 or w.pot[a] > g[1] + 0.001: no.call(a)
			var own := 0
			for s in sl:
				var m := Mods.get_mod(s); kinds[int(heavy)][s] = kinds[int(heavy)].get(s, 0) + 1; if m.rar > 1 or m.get("hidden", false): no.call(s)
				if m.type == Mods.T.MOD: mods += 1
				else: own += 1
			shots += own; if own < base.casts: no.call("something for every cast")
			if Mods.get_mod(sl[-1]).type == Mods.T.MOD: no.call("a modifier at the end")      # with nothing after it, it does nothing
		has["%d+%d" % [mods, shots]] = has.get("%d+%d" % [mods, shots], 0) + 1; sum = [minf(sum[0], all), maxf(sum[1], all)]; of.sort(); pairs[str(of)] = pairs.get(str(of), []) + [all]
	print("starters: ", range(N).map(func(k): return "%s: %d builds, %d-%d damage per second" % [Mods.STARTERS[k].name, builds[k].size(), lo[k], hi[k]]), " both hands %d-%d, %d fell back, %d us each, modifiers+shots %s  %s" % [sum[0], sum[1], fell, (Time.get_ticks_usec() - t1) / 1200, has, kinds]); print("drawn: ", drawn)
	var mean := {}; for k in pairs: mean[k] = snappedf(pairs[k].reduce(func(a, b): return a + b) / pairs[k].size(), 0.1)
	print("both hands on average, by pair: ", mean); ok("any two together do about 90 damage per second", [sum[0] >= 81.9 and sum[1] <= 98.1, mean.values().filter(func(x): return absf(x - 90.0) > 5.0)], [true, []])
	ok("what the editor shows is the same number (at most %.0f%% off)" % (far * 100.0), far < 0.12, true)
	ok("starters are fair", off, {}); ok("starters differ", builds.all(func(b): return b.size() > 40) and fell == 0, true)
	ok("any two of the four, never the same twice", [drawn.size(), range(N).any(func(k): return drawn.has(str([k, k])))], [N * (N - 1), false]); ok("and none is rarer than the others", drawn.values().all(func(n_): return n_ > 60 and n_ < 145), true)      # 100 each
	ok("a new game has one or two modifiers and two or three shots", has.keys().filter(func(k): return not k in ["1+2", "1+3", "2+2", "2+3"]), [])
	for h in 2: ok("every first shot turns up", Power.FIRST_SHOTS[h].filter(func(s): return not kinds[h].has(s)), [])
	ok("a potential knows whether it is a starter", [Mods.starter_of({"name": "Bad Temper"}), Mods.starter_of(Mods.pot_base(0, 0)), Mods.starter_of({})], [Mods.TEMPER, -1, -1])

func _spend(slots: Array, casts: int, o := {}, twin := []) -> Array:
	## What comes out of so many casts by somebody who pays with charges, and the row afterwards.
	var p := pw(slots, {"mana": 1000000}.merged(o)); p.spends = true; p.other = twin; var out := []
	for i in casts: p.mana = p.pot.mana; out.append(ids(p.cast())); p.wait_cast = 0.0; p.wait_rech = 0.0
	return [out, p.slots.filter(func(s): return s != "")]

func _charges() -> void:
	Mods.at(0); var many := func(row: Array, id: String) -> int: return str(row).count('"%s"' % id)
	ok("a plain id has them all, and others need none", [Mods.left("nuke"), Mods.left("nuke#2"), Mods.left("nuke#0"), Mods.left("spark"), Mods.left("")], [5, 2, 0, -1, -1])
	ok("nonsense from a save or a stranger", [Mods.proper("nuke#99"), Mods.proper("nuke#-3"), Mods.proper("nuke#x"), Mods.proper("spark#2"), Mods.proper("nuke#2"), Mods.get_mod("what#2")], ["nuke", "nuke#0", "nuke#0", "spark", "nuke#2", {}])
	ok("the same module, however many are left", Mods.get_mod("nuke#1").key, Mods.get_mod("nuke").key)
	var r := _spend(["nuke"], 7); ok("five nukes and no more", r, [[["nuke"], ["nuke"], ["nuke"], ["nuke"], ["nuke"], [], []], ["nuke#0"]])
	r = _spend(["heal"], 21); ok("twenty circles", [many.call(r[0], "heal"), r[1]], [20, ["heal#0"]])
	r = _spend(["nuke#1", "spark"], 4); ok("what is used up leaves the row, the rest goes on", r, [[["nuke"], ["spark"], ["spark"], ["spark"]], ["nuke#0", "spark"]])
	r = _spend(["dmg", "nuke#0", "spark"], 1); ok("a modifier in front goes to the next shot", r[0], [["spark"]])
	r = _spend(["spark_t", "nuke"], 2); ok("a load is drawn, so it pays", [many.call(r[0], "nuke"), r[1]], [2, ["spark_t", "nuke#3"]])
	r = _spend(["div10", "nuke"], 1); ok("ten at once cost one", [many.call(r[0], "nuke"), r[1]], [10, ["div10#4", "nuke#4"]])
	# modifiers and logic have charges of their own
	r = _spend(["crunch#1", "spark"], 2); ok("a modifier pays with its shot, and then the shot goes alone", r, [[["spark"], ["spark"]], ["crunch#0", "spark"]])
	r = _spend(["div10", "spark"], 7); ok("Gone Viral works five times", [r[0].map(func(c): return c.size()), r[1]], [[10, 10, 10, 10, 10, 1, 1], ["div10#0", "spark"]])
	r = _spend(["spark", "crunch"], 5); ok("without a shot to its right a modifier has no turn, and pays nothing", r[1], ["spark", "crunch"])
	r = _spend(["crunch", "if_low", "spark"], 5); ok("a cast that brings no shot costs none", [r[0], r[1]], [[[], [], [], [], []], ["crunch", "if_low", "spark"]])
	r = _spend(["crunch#1", "refresh", "if_low", "spark"], 5); ok("not even when it starts over on the way, and the last one stays in the row", [str(r[0]).count("spark"), r[1][0]], [0, "crunch#1"])
	var rich := pw(["fund", "spark"], {"mana": 200, "regen": 0}); rich.spends = true; rich.mana = 20.0; rich.cast(); ok("Rainy Day Fund pays in (%d)" % rich.mana, [rich.mana, rich.slots[0]], [135.0, "fund#9"])
	ok("no modifier that runs out can be built in, but one can be built into it", [["crunch", "sure", "opening", "fund"].filter(func(k): return Mods.can_merge("spark", k) or Mods.can_merge("dmg", k)), Mods.can_merge("crunch", "dmg")], [[], true])
	# copies cost nothing
	for q in [["phi", "spark", "refresh", "nuke"], ["gamma", "refresh", "nuke"], ["omega", "refresh", "nuke"]]: r = _spend(q, 40); ok("copied for free for ever: %s" % [q], [many.call(r[0], "nuke") >= 20, r[1][-1]], [true, "nuke"])
	r = _spend(["zeta"], 9, {}, ["nuke#1"]); ok("so is one of the other power", [many.call(r[0], "nuke"), r[1]], [9, ["zeta"]]); r = _spend(["crosspromo"], 9, {}, ["nuke#1", "spark"]); ok("in both ways", many.call(r[0], "nuke"), 9)
	r = _spend(["x2", "nuke#1", "echo", "spark"], 2); ok("the last one can still be copied in its own cast, then it is over", [many.call(r[0][0], "nuke"), many.call(r[0][1], "nuke"), r[1][1]], [2, 0, "nuke#0"])
	for q in [["phi", "refresh", "nuke#0"], ["gamma", "refresh", "nuke#0"], ["sigma", "spark", "refresh", "heal#0"], ["rand3", "refresh", "nuke#0"]]: r = _spend(q, 4); ok("an empty one is nothing to copy: %s" % [q], many.call(r[0], "nuke") + many.call(r[0], "heal"), 0)
	ok("nor from the other power", [_spend(["zeta"], 2, {}, ["nuke#0"])[0], _spend(["crosspromo"], 2, {}, ["nuke#0"])[0]], [[[], []], [[], []]])
	# around the row in one cast
	r = _spend(["nuke#1", "x3", "spark", "p_loop"], 2); ok("a Revolving Door does not bring back what is used up", [many.call(r[0], "nuke"), r[1][0]], [1, "nuke#0"])
	r = _spend(["x4", "nuke#2", "refresh"], 3); ok("nor does Refresh", [many.call(r[0], "nuke"), r[1][1]], [2, "nuke#0"])
	# what waits or fails costs nothing
	var p := pw(["nuke"], {"mana": 200}); p.spends = true; p.mana = 10.0; p.cast(); ok("a cast that waits for its mana costs none", [p.waiting, p.used, p.slots[0]], [true, 0, "nuke"])
	r = _spend(["if_low", "nuke", "spark"], 3); ok("neither does a condition that fails", r[1], ["if_low", "nuke", "spark"])
	p = pw(["nuke"]); for i in 9: p.mana = 1000.0; p.cast(); ok("monsters, forecasts and the practice room need none", p.slots[0], "nuke")
	p = pw(["nuke", "heal"], {"mana": 9000}); p.spends = true; p.sustained(); p.preview(); Why.look(p); Why.bill(p); ok("looking ahead costs none", p.slots.slice(0, 2), ["nuke", "heal"])
	p.cast(); ok("the cast says how many it took", [p.used, p.out_of], [1, []]); p.set_slots(["nuke#1"]); p.mana = 9000.0; p.cast(); ok("and what is empty now", [p.used, p.out_of], [1, ["nuke#0"]])
	var k := pw(["nuke", "spark"]); var k3 := pw(["nuke#3", "spark"]); var k0 := pw(["nuke#0", "spark"]); ok("a forecast only changes when the last one is gone", [k._key() == k3._key(), k._key() == k0._key(), is_equal_approx(k.sustained().dmg, k3.sustained().dmg), is_equal_approx(k0.sustained().dmg, pw(["spark"]).sustained().dmg)], [true, false, true, true])
	ok("the editor says so", Why.look(k0)[0], {"st": Why.NOT, "why": [["spent"]]})
	p = pw(["nuke#2", "spark"]); p.grow = {"nuke": "nuke~m_ice"}; ok("what is built in stays", int(p.card(0).own.el), Mods.ICE); ok("and so can more be", Mods.can_merge("nuke#2", "m_ice"), true)
	# whatever row: never more nukes drawn than it had, and copies never pay
	var rng := RandomNumberGenerator.new(); rng.seed = 5; var from := ["nuke", "nuke#1", "heal#2", "orbital#1", "bubble#0", "spark", "spark_t", "x2", "x3", "refresh", "phi", "echo", "omega", "sigma", "dup3", "p_loop", "add_t", "if_alt", "tau", "dmg", "crunch", "sure#1", "fund#2", "div10#2", "if_low"]; var bad := []
	for b in 3000:
		var row := []; for i in 1 + rng.randi() % 9: row.append(from[rng.randi() % from.size()])
		p = pw(row, {"mana": 1000000, "shuffle": rng.randf() < 0.3, "casts": 1 + rng.randi() % 2}); p.spends = true; p.rng.seed = b; p.reset()
		for c in 12:
			var had := p.slots.duplicate(); p.mana = 1000000.0; p.trace.clear(); var none: bool = p.cast().is_empty(); var paid := 0; var drew := 0 if none else p.trace.reduce(func(n, t): return n + int(t[0] >= 0 and Mods.left(row[t[0]]) >= 0), 0) as int
			for i in row.size():
				var d := Mods.left(had[i]) - Mods.left(p.slots[i]); paid += d; if d < 0 or Mods.base(had[i]) != Mods.base(p.slots[i]) or Mods.spent(had[i]) and p.trace.any(func(t): return t[0] == i): bad.append([row, had, p.slots.duplicate()])
			if paid != p.used or paid != drew: bad.append([row, "paid %d, said %d, drew %d" % [paid, p.used, drew]])
	ok("drawn is paid, copied is free, empty stays empty (3000 rows)", bad.slice(0, 2), [])
