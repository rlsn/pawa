class_name WhyUi
## The words and the picture for Why: verdicts, reasons, and what made a number change.

# ------------------------------------------------------------------ words
static func rule(code: String) -> String:
	var r: String = Why.SAYS[code][0]
	for q in Why.RULES: if q[0] == r: return Loc.t(q[1])
	return Loc.t(Why.MORE[r]) if Why.MORE[r] != "" else ""

static func say(pw: Power, w: Array) -> String:
	## One reason in plain words.
	var c: String = w[0]; var a := []
	var name := func(i) -> String: return Loc.t(Mods.get_mod(pw.slots[int(i)]).name) if int(i) >= 0 and int(i) < pw.slots.size() and pw.slots[int(i)] != "" else "?"
	var sec := func(v) -> String: return "%.2f" % absf(v)
	match c:
		"mana", "mana_never", "mana_big", "mana_group", "mana_never_group", "mana_big_group", "many_shots", "many_plays", "deep", "div_cap", "copies": a = w.slice(1).map(func(v): return roundi(v))
		"cond", "cut", "borrow", "lent", "load", "div_one", "copies_one": a = [name.call(w[1])]
		"cond_some": a = [w[1], name.call(w[2])]
		"times": a = [w[1], name.call(w[2])]
		"cd_free", "cd_lost", "rt_free", "rt_lost", "floor": a = w.slice(1).map(sec)
		"less", "crowd": a = [maxi(roundi(absf(w[1])), 1)]
		"more": a = [maxi(roundi(w[1]), 1), maxi(roundi(w[2]), 1)]
		"some": a = [w[1], say(pw, w[2])]
		"deaf", "deaf_part", "own": a = [Loc.t(Mods.at(w[1]).name)]
		"cap", "cap_part": a = [Loc.t(Why.CAP_NAME[w[1]]), ("%d%%" % roundi(w[2] * 100)) if w[1] in ["steal", "crit"] else str(snappedf(w[2], 0.1)).trim_suffix(".0")]
		"does": a = [Loc.t(Why.TAGS[w[1]])]
		"loads", "loads_empty": a = ["\n".join(loads(pw, w[1]))]
		"loads_some": a = [w[1], "\n".join(loads(pw, w[2]))]
	return Loc.f(Why.SAYS[c][1], a) if not a.is_empty() else Loc.t(Why.SAYS[c][1])

static func loads(pw: Power, l: Array) -> PackedStringArray:
	## One line for every shot with a trigger: what it took along. Those that came away with nothing for the same reason share one.
	var out := PackedStringArray(); var no := {}; var i := 0
	var word := func(k: String, a := []) -> String: return Loc.f(Why.LOADS[k], a) if not a.is_empty() else Loc.t(Why.LOADS[k])
	while i < l.size():
		var e: Array = l[i]; var k: int = no.get(e[0], 0) + 1; var last := 0; var to := k
		while i + 1 < l.size() and e[3] != "" and l[i + 1][0] == e[0] and l[i + 1][3] == e[3] and l[i + 1][1] == e[1]: i += 1; to += 1
		no[e[0]] = to; i += 1
		var same := l.filter(func(q): return q[0] == e[0])
		for j in k - 1: if not same[j][1].is_empty(): last = j + 1
		var name := Loc.t(Mods.at(e[0]).name); var who: String = name if same.size() == 1 else (word.call("nth", [name, k]) if to == k else word.call("range", [name, k, to]))
		var took := " + ".join(e[1].map(func(s): return Loc.t(Mods.get_mod(pw.slots[s]).name))); var what := ""
		match e[3]:
			"": what = word.call("again", [took]) if e[2] else took
			"gone": what = word.call("none") if last == 0 else (word.call("gone_one") if last == 1 else word.call("gone", [last]))
			"no_shot": what = word.call("no_shot", [took])
			_: what = word.call(e[3])
		out.append(who + ": " + what)
	return out

# ------------------------------------------------------------------ pictures
const COL := [Kit.MINT, Color("ffb02e"), Kit.RED]
const VERDICT := ["Works", "Works in part", "Does nothing"]

static func mark(c: CanvasItem, p: Vector2, st: int, k := 1.0) -> void:
	## A verdict you can tell apart without the colour: tick, half disc, cross.
	c.draw_circle(p, 9.0 * k, Kit.INK, true, -1, true); c.draw_circle(p, 7.2 * k, COL[st], true, -1, true)
	match st:
		Why.WORKS: Kit.tick(c, p, 0.6 * k)
		Why.PARTLY:
			var pts := PackedVector2Array(); for i in 13: pts.append(p + Vector2.from_angle(-PI * 0.5 + i * PI / 12.0) * 5.2 * k)
			c.draw_colored_polygon(pts, Kit.INK)
		_: for s in [1.0, -1.0]: c.draw_line(p - Vector2(3.4, 3.4 * s) * k, p + Vector2(3.4, 3.4 * s) * k, Kit.INK, 2.6 * k, true)

static func lasts(ss: Dictionary) -> String: return Loc.t("Something costs more than the pool holds") if ss.big else Loc.t("Mana never runs out") if ss.lasts == INF else Loc.f("Mana lasts {0} s", [str(roundi(ss.lasts)) if ss.lasts >= 10.0 else "%.1f" % ss.lasts])

static func _line(pw: Power, w: Array) -> String:
	var r := rule(w[0] if w[0] != "some" else w[2][0]); return (r + ": " if r != "" else "") + say(pw, w)

static func card_h(pw: Power, card: Dictionary, w: float) -> float:
	var h := 46.0
	for q in card.why.slice(0, 4): h += Kit.wrap_h(_line(pw, q), w - 20, 15, "bold") + 5.0
	return h

static func card(c: CanvasItem, o: Vector2, pw: Power, d: Dictionary, w: float) -> void:
	## The receipt of one module: verdict first, then every reason with the rule it follows from.
	var y := o.y + 6.0; Kit.box(c, Rect2(o.x - 8, y - 4, w + 16, card_h(pw, d, w) - 14.0), Color(COL[d.st], 0.13), Color(COL[d.st], 0.55), 2, 9)
	mark(c, Vector2(o.x + 9, y + 11), d.st); Kit.text(c, Vector2(o.x + 25, y + 17), Loc.t(VERDICT[d.st]), 16, COL[d.st], "head", 0, w - 30); y += 38.0
	for q in d.why.slice(0, 4): c.draw_circle(Vector2(o.x + 6, y - 5), 2.5, Color.WHITE, true, -1, true); y += Kit.wrap(c, Vector2(o.x + 16, y), _line(pw, q), w - 20, 15, Color.WHITE, "bold") + 5.0

static func _rules(c: CanvasItem, r: Rect2, h: float, lit: Dictionary) -> void:
	var y := r.end.y - h + 14.0; c.draw_line(Vector2(r.position.x + 18, y - 14), Vector2(r.end.x - 14, y - 14), Color(1, 1, 1, 0.14), 2.0)
	for q in Why.RULES: y += Kit.wrap(c, Vector2(r.position.x + 20, y + 4), Loc.t(q[1]) + ": " + Loc.t(q[2]), r.size.x - 36, 14, Color.WHITE if lit.has(q[0]) else Kit.DIM, "bold") + 3.0
static func rules_h(w: float) -> float:
	var h := 14.0
	for q in Why.RULES: h += Kit.wrap_h(Loc.t(q[1]) + ": " + Loc.t(q[2]), w - 36, 14, "bold") + 3.0
	return h

static func panel(c: CanvasItem, r: Rect2, pw: Power, i: int, ch: Array, page := -1) -> void:
	## Four numbers, how they come about, what the last edit did, what to know about each module, and the rules.
	var ss := pw.sustained(); var look := Why.look(pw); var x := r.position.x + 20.0; var w := r.size.x - 36.0; var y := r.position.y; Kit.plate(c, r, Kit.VIO, Color(Kit.INK, 0.9), 12)
	Kit.key(c, Vector2(x, y + 21), "LMB" if i == 0 else "RMB"); Kit.text(c, Vector2(x + 30, y + 28), Loc.t("Why it does what it does") if page != 1 else Loc.t("Rules"), 18, Color.WHITE, "head", 0, w - 30)
	if page == 1: _rules(c, r, r.size.y - 46.0, {}); return
	# the numbers
	var cells := [["One target", "%d/s" % roundi(ss.dmg), Kit.SUN], ["Group of five", "%d/s" % roundi(ss.pack), Kit.SUN], ["First round", str(roundi(ss.burst)), Color.WHITE], ["Mana lasts", Loc.t("Too dear") if ss.big else Loc.t("Enough") if ss.lasts == INF else ("%.0f s" % ss.lasts if ss.lasts >= 10.0 else "%.1f s" % ss.lasts), Color.WHITE if ss.lasts > 8.0 and not ss.big else COL[1]]]
	for k in 4: var q := Vector2(x + k * w / 4.0, y + 62); Kit.text(c, q, cells[k][1], 22, cells[k][2], "num", 0, w / 4.0 - 8); Kit.text(c, q + Vector2(0, 17), Loc.t(cells[k][0]), 13, Kit.DIM, "bold", 0, w / 4.0 - 8)
	y += 101.0
	var also := PackedStringArray(); for t in ss.tags: also.append(Loc.t(Why.TAGS[t]))
	y += Kit.wrap(c, Vector2(x, y), Loc.f("{0} a round ÷ {1} s × {2}% on real mana = {3} a second", [roundi(ss.round), "%.2f" % ss.time, roundi(ss.keep * 100.0), roundi(ss.dmg)]), w, 14, Color.WHITE, "bold") + 2.0
	y += Kit.wrap(c, Vector2(x, y), Loc.f("Uses {0} mana a second, {1} come back", [roundi(ss.spend), roundi(pw.pot.regen * pw.regen_mult)]), w, 14, Kit.DIM if ss.keep > 0.97 else COL[1], "bold") + 2.0
	if not also.is_empty(): y += Kit.wrap(c, Vector2(x, y), Loc.f("Also, in no number here: {0}", [", ".join(also)]), w, 14, Kit.ICE, "bold") + 2.0
	# what the last edit did
	if not ch.is_empty():
		var d: float = ch[1]; var col := Kit.MINT if d > 0.05 else (Kit.RED if d < -0.05 else Kit.DIM); c.draw_rect(Rect2(x - 6, y - 10, 3, 19.0 * (1 + moved(ch[0]).size())), col)
		Kit.text(c, Vector2(x + 4, y + 4), Loc.f("Last change: {0} on one target, {1} on a group", [signed(d), signed(ch[2])]), 14, col, "bold", 0, w - 6); y += 19.0
		for q in moved(ch[0]): Kit.text(c, Vector2(x + 14, y + 4), cause(q), 14, Color.WHITE, "bold", 0, w - 82); Kit.text(c, Vector2(x + w, y + 4), signed(q[3]), 14, Kit.MINT if q[3] > 0.0 else Kit.RED, "num", 2); y += 19.0
		y += 4.0
	# the modules that need a word, worst first
	var rh := rules_h(r.size.x) if page < 0 else 0.0; var end := r.end.y - rh - 6.0; var fine := 0; var list := []; var lit := {}
	for k in look:
		if look[k].st == Why.WORKS and look[k].why[0][0] in ["ok", "passive", "gate", "gate_else", "more"]: fine += 1
		else: list.append(k)
	list.sort_custom(func(a, b): return look[a].st > look[b].st or (look[a].st == look[b].st and a < b)); var left := list.size() + int(fine > 0)
	for k in list:
		var t := _line(pw, look[k].why[0]); var th := maxf(Kit.wrap_h(t, w - 58, 14, "bold"), 24.0)
		if y + th > end - (18.0 if left > 1 else 0.0): break
		Kit.tile(c, Rect2(x, y - 6, 24, 24), pw.slots[k]); mark(c, Vector2(x + 40, y + 6), look[k].st, 0.9); Kit.wrap(c, Vector2(x + 56, y + 8), t, w - 58, 14, Color.WHITE, "bold"); y += th + 6.0; left -= 1; lit[Why.SAYS[look[k].why[0][0] if look[k].why[0][0] != "some" else look[k].why[0][2][0]][0]] = true
	if left > int(fine > 0): Kit.text(c, Vector2(x, y + 8), Loc.f("{0} more: point at a module", [left - int(fine > 0)]), 14, Kit.DIM, "bold", 0, w)
	elif fine > 0 and y + 12.0 < end: mark(c, Vector2(x + 40, y + 6), Why.WORKS, 0.9); Kit.text(c, Vector2(x + 56, y + 11), Loc.f("{0} more work every round", [fine]) if not list.is_empty() else Loc.t("Every module works every round"), 14, Kit.DIM, "bold", 0, w - 58)
	if page < 0: _rules(c, r, rh, lit)

static func signed(v: float) -> String: return "0" if absf(v) < 0.05 else (("%+.1f" if absf(v) < 10.0 else "%+.0f") % v)
static func moved(l: Array) -> Array: return l.filter(func(q): return absf(q[2] - q[1]) > (0.05 if q[0] == "round" else 0.004))
static func cause(q: Array) -> String:
	match q[0]:
		"round": return Loc.f("Damage a round {0} → {1}", [roundi(q[1]), roundi(q[2])])
		"time": return Loc.f("A round takes {0} → {1} s", ["%.2f" % q[1], "%.2f" % q[2]])
	return Loc.f("Mana keeps up {0}% → {1}%", [roundi(q[1] * 100.0), roundi(q[2] * 100.0)])
