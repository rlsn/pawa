class_name WhyUi
## The words and the picture for Why: verdicts, reasons, and what made a number change.

# ------------------------------------------------------------------ words
static func say(pw: Power, w: Array) -> String:
	## One reason in plain words.
	var c: String = w[0]; var a := []
	var name := func(i) -> String: return Loc.t(Mods.get_mod(pw.slots[int(i)]).name) if int(i) >= 0 and int(i) < pw.slots.size() and pw.slots[int(i)] != "" else "?"
	match c:
		"mana", "mana_never", "mana_big", "mana_group", "mana_never_group", "mana_big_group", "many_plays", "copies": a = w.slice(1).map(func(v): return roundi(v))
		"cond", "cut", "load", "div_one", "copies_one", "copied", "copied_only": a = [name.call(w[1])]
		"lent", "lent_only": a = [Loc.t(Mods.get_mod(w[1]).name)]
		"cond_some": a = [w[1], name.call(w[2])]
		"times": a = [w[1], name.call(w[2])]
		"late_part": a = [w[1]]
		"faster": a = ["%.2f" % w[1], "%.2f" % w[2]]
		"short_part", "short_mixed": a = [w[1], String.num(w[2], 1).trim_suffix(".0")]
		"less", "crowd": a = [maxi(roundi(absf(w[1])), 1)]
		"more": a = [maxi(roundi(w[1]), 1), maxi(roundi(w[2]), 1)]
		"some": a = [w[1], say(pw, w[2])]
		"deaf", "deaf_part", "own": a = [Loc.t(Mods.at(w[1]).name)]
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
		while i + 1 < l.size() and e[2] != "" and l[i + 1][0] == e[0] and l[i + 1][2] == e[2] and l[i + 1][1] == e[1]: i += 1; to += 1
		no[e[0]] = to; i += 1
		var same := l.filter(func(q): return q[0] == e[0])
		for j in k - 1: if not same[j][1].is_empty(): last = j + 1
		var name := Loc.t(Mods.at(e[0]).name); var who: String = name if same.size() == 1 else (word.call("nth", [name, k]) if to == k else word.call("range", [name, k, to]))
		var took := " + ".join(e[1].map(func(s): return Loc.t(Mods.get_mod(pw.slots[s]).name))); var what := ""
		match e[2]:
			"": what = took
			"gone": what = word.call("none") if last == 0 else (word.call("gone_one") if last == 1 else word.call("gone", [last]))
			"no_shot": what = word.call("no_shot", [took])
			_: what = word.call(e[2])
		out.append(who + ": " + what)
	return out

# ------------------------------------------------------------------ pictures
const COL := [Kit.MINT, Color("ffb02e"), Kit.RED, Kit.DIM]
const VERDICT := ["Works", "Works in part", "Does nothing", "Waits for its condition"]
const WAIT := 3                # nothing is wrong with it, so it gets no warning colour

static func state(d: Dictionary) -> int: return WAIT if Why.kind(d) == "wait" else d.st

static func mark(c: CanvasItem, p: Vector2, st: int, k := 1.0) -> void:
	## A verdict you can tell apart without the colour: tick, half disc, cross, three dots.
	c.draw_circle(p, 9.0 * k, Kit.INK, true, -1, true); c.draw_circle(p, 7.2 * k, COL[st], true, -1, true)
	match st:
		Why.WORKS: Kit.tick(c, p, 0.6 * k)
		Why.PARTLY:
			var pts := PackedVector2Array(); for i in 13: pts.append(p + Vector2.from_angle(-PI * 0.5 + i * PI / 12.0) * 5.2 * k)
			c.draw_colored_polygon(pts, Kit.INK)
		WAIT: for x in [-3.8, 0.0, 3.8]: c.draw_circle(p + Vector2(x, 0) * k, 1.5 * k, Kit.INK, true, -1, true)
		_: for q in [1.0, -1.0]: c.draw_line(p - Vector2(3.4, 3.4 * q) * k, p + Vector2(3.4, 3.4 * q) * k, Kit.INK, 2.6 * k, true)

const COPY := Color("d9b8ff")
static func copied(d: Dictionary) -> bool: return not d.is_empty() and d.why[0][0] in ["copied_only", "lent_only"]
static func badge(c: CanvasItem, p: Vector2, k := 1.0) -> void:
	## Two sheets, one behind the other: this one is only played as a copy.
	c.draw_circle(p, 9.0 * k, Kit.INK, true, -1, true); c.draw_circle(p, 7.2 * k, COPY, true, -1, true)
	c.draw_rect(Rect2(p + Vector2(-4.2, -4.4) * k, Vector2(5.4, 6.4) * k), Kit.INK, false, 1.4 * k, true); c.draw_rect(Rect2(p + Vector2(-1.2, -2.0) * k, Vector2(5.4, 6.4) * k), Kit.INK)

static func secs(v: float) -> String: return str(roundi(v)) if v >= 10.0 else "%.1f" % v

static func head(pw: Power) -> Array:
	## What to know first about a power, in one line: [text, small print, colour, does it need a warning].
	var d := Why.sum(pw); var ss := pw.sustained()
	match d.k:
		"big": return [Loc.t("Something costs more mana than there is"), Loc.f("It needs {0}, the pool holds {1}.", [roundi(d.cost), pw.pot.mana]), COL[2], true]
		"mana":
			if ss.keep >= 0.97 or ss.dmg < 0.5: return [Loc.t("Mana runs short now and then"), "" if ss.lasts == INF else Loc.f("Held down, it runs dry after {0} s.", [secs(ss.lasts)]), COL[1], true]
			return [Loc.f("Short of mana: only {0}% of its damage", [roundi(ss.keep * 100.0)]), Loc.f("{0}/s with enough mana.", [roundi(ss.dmg / ss.keep)]) + ("" if ss.lasts == INF else (" " if Loc.lang == "en" else "") + Loc.f("Held down, it runs dry after {0} s.", [secs(ss.lasts)])), COL[1], true]
		"idle": return [Loc.t("One module does nothing") if d.n == 1 else Loc.f("{0} modules do nothing", [d.n]), "", COL[2], true]
		"part": return [Loc.t("One module works only in part") if d.n == 1 else Loc.f("{0} modules work only in part", [d.n]), "", COL[1], true]
		"wait": return [Loc.t("All fine. Some of it waits for a condition"), "", COL[WAIT], false]
	return [Loc.t("Everything works"), "", COL[0], false]

static func purse(pw: Power) -> Array:
	## The same with its verdict in a few words: [used, coming back, words, how bad].
	var p := Why.purse(pw); var ss := pw.sustained()
	return [p[0], p[1], Loc.f("Short: {0}% of the damage", [roundi(ss.keep * 100.0)]) if p[2] > 0 else (Loc.f("Lasts {0} s", [secs(ss.lasts)]) if p[0] > p[1] and ss.lasts < INF else Loc.f("{0}/s to spare", [roundi(maxf(p[1] - p[0], 0.0))])), p[2]]

static func budget(c: CanvasItem, q: Rect2, pw: Power) -> void:
	## Mana used against mana coming back, both on one scale. Red is what is missing.
	var p := purse(pw); var most := maxf(maxf(p[0], p[1]), 0.1); var x := q.position.x; var y := q.position.y + 17.0; var bad: bool = p[3] > 0; var col := Kit.RED.lightened(0.25) if bad else Kit.MINT
	c.draw_texture_rect(Icons.tex("a_mana"), Rect2(x, y - 14, 17, 17), false); var vw := Kit.text(c, Vector2(q.end.x, y), p[2], 15, col, "bold", 2, q.size.x * 0.5)
	Kit.text(c, Vector2(x + 22, y), Loc.f("Uses {0}/s, {1}/s come back", [Kit.num(roundf(p[0])), Kit.num(roundf(p[1]))]), 15, Color.WHITE, "bold", 0, q.size.x - 34 - vw)
	if q.size.y < 30.0: return      # a low card has room for the words only
	var b := Rect2(x, y + 8, q.size.x, 7); Kit.box(c, b, Color(1, 1, 1, 0.12), Color(0, 0, 0, 0), 0, 3)
	if bad: Kit.box(c, b, Color(Kit.RED, 0.75), Color(0, 0, 0, 0), 0, 3)
	Kit.box(c, Rect2(b.position, Vector2(maxf(b.size.x * minf(p[0], p[1]) / most, 3.0), 7)), Color("6f8cff"), Color(0, 0, 0, 0), 0, 3)

static func mana(c: CanvasItem, q: Rect2, pw: Power) -> void:
	## The budget at a glance: how far the bar is blue, and the one number that matters, what is missing or left over each second.
	var p := purse(pw); var bad: bool = p[3] > 0; var gap := absf(p[0] - p[1]); var y := q.get_center().y; var n := [Kit.num(roundf(gap))]; var t: String = p[2] if not bad else ""
	if p[0] <= p[1]: t = "" if bad else Loc.f("{0} mana/s to spare", n)
	elif bad: t = Loc.f("{0} mana/s short", n)      # what costs more than the pool holds is marked on the module
	c.draw_texture_rect(Icons.tex("a_mana"), Rect2(q.position.x, y - 9, 18, 18), false); var w := Kit.text(c, Vector2(q.end.x, y + 5), t, 15, Kit.RED.lightened(0.25) if bad else Kit.DIM, "bold", 2, q.size.x * 0.5) if t != "" else 0.0
	var b := Rect2(q.position.x + 25, y - 4, q.size.x - 25 - (w + 12.0 if w > 0.0 else 0.0), 8); var most := maxf(maxf(p[0], p[1]), 0.1); Kit.box(c, b, Color(Kit.RED, 0.75) if bad else Color(1, 1, 1, 0.12), Color(0, 0, 0, 0), 0, 4)
	Kit.box(c, Rect2(b.position, Vector2(maxf(b.size.x * minf(p[0], p[1]) / most, 4.0), 8)), Color("6f8cff"), Color(0, 0, 0, 0), 0, 4)

static func times(q: Array) -> String:
	## What a cause did to the damage per second, as a factor.
	var a: float = q[2] if q[0] == "time" else q[1]; var b: float = q[1] if q[0] == "time" else q[2]
	return "" if a < 0.01 or b < 0.01 else "  ×%.2f" % (b / a)

static func short(g: Dictionary) -> String:
	## A group that mana does not reach, in one line.
	var n := clampi(roundi(g.pct / 10.0), 1, 9); var one: bool = g.slots.size() == 1
	if g.pct >= 100.0: return Loc.f("Costs {0} mana and never fires", [roundi(g.cost)]) if one else Loc.f("This group costs {0} mana and never fires", [roundi(g.cost)])
	return Loc.f("Costs {0} mana, {1} of 10 tries fail", [roundi(g.cost), n]) if one else Loc.f("This group costs {0} mana, {1} of 10 tries fail", [roundi(g.cost), n])

static func _reasons(d: Dictionary) -> Array:
	## The two that matter.
	return d.why.slice(0, 2)

static func card_h(pw: Power, d: Dictionary, w: float) -> float:
	var h := 46.0
	for q in _reasons(d): h += Kit.wrap_h(say(pw, q), w - 20, 15, "bold") + 5.0
	return h

static func card(c: CanvasItem, o: Vector2, pw: Power, d: Dictionary, w: float) -> void:
	## The receipt of one module: verdict first, then why.
	var st := state(d); var y := o.y + 6.0; Kit.box(c, Rect2(o.x - 8, y - 4, w + 16, card_h(pw, d, w) - 14.0), Color(COL[st], 0.13), Color(COL[st], 0.55), 2, 9)
	mark(c, Vector2(o.x + 9, y + 11), st); Kit.text(c, Vector2(o.x + 25, y + 17), Loc.t(VERDICT[st]), 16, COL[st], "head", 0, w - 30); y += 38.0
	for q in _reasons(d): c.draw_circle(Vector2(o.x + 6, y - 5), 2.5, Color.WHITE, true, -1, true); y += Kit.wrap(c, Vector2(o.x + 16, y), say(pw, q), w - 20, 15, Color.WHITE, "bold") + 5.0

static func panel(c: CanvasItem, r: Rect2, pw: Power, i: int, ch: Array, page := 0) -> Array:
	## Behind the number: what is lost, why, and which modules it concerns. Only as tall as what there is to say. Returns its place and that of the button to the other page.
	var x := r.position.x + 24.0; var w := r.size.x - 42.0; var rows := _rule_rows(c, x, w, page) if page > 0 else _rows(c, x, w, pw, ch)
	var most := r.size.y - 48.0 - 46.0; var h := 0.0; var n := 0
	for q in rows:
		if h + q[0] > most: break
		h += q[0]; n += 1
	var box := Rect2(r.position, Vector2(r.size.x, h + 94.0)); Kit.plate(c, box, Kit.VIO, Color(Kit.INK, 0.94), 12)
	Kit.key(c, Vector2(x, box.position.y + 25), "LMB" if i == 0 else "RMB"); Kit.text(c, Vector2(x + 30, box.position.y + 32), Loc.t("Behind the number") if page == 0 else Loc.t("How casting works" if page == 1 else "Waits, triggers and damage"), 19, Color.WHITE, "head", 0, w - 30)
	var y := box.position.y + 48.0
	for q in rows.slice(0, n): q[1].call(y); y += q[0]
	return [box, Rect2(x - 6, box.end.y - 40.0, w + 12, 30)]

static func _bar(c: CanvasItem, x: float, y: float, w: float, name: String, v: float, most: float, col: Color) -> void:
	Kit.text(c, Vector2(x, y + 17), name, 14, Kit.DIM, "bold", 0, 118); var bw := (w - 190.0) * clampf(v / maxf(most, 0.01), 0.02, 1.0); Kit.box(c, Rect2(x + 126, y + 3, bw, 18), Kit.q(col), Color(0, 0, 0, 0), 0, 5); Kit.text(c, Vector2(x + 134 + bw, y + 19), str(roundi(v)), 18, Color.WHITE, "num")

static func _rows(c: CanvasItem, x: float, w: float, pw: Power, ch: Array) -> Array:
	## [height, how to draw it at a given y], the most important first.
	var out := []; var ss := pw.sustained(); var gs := Why.groups(pw); var line := func(s: String, col: Color, size := 15, kind := "bold") -> void: out.append([Kit.wrap_h(s, w, size, kind) + 4.0, func(y: float) -> void: Kit.wrap(c, Vector2(x, y + size), s, w, size, col, kind)])
	if ss.dmg >= 0.5:
		if ss.keep < 0.97: var full: float = ss.dmg / ss.keep; out.append([28.0, func(y: float) -> void: _bar(c, x, y, w, Loc.t("With enough mana"), full, full, Color("6f6a8c"))]); out.append([34.0, func(y: float) -> void: _bar(c, x, y, w, Loc.t("In practice"), ss.dmg, full, Kit.SUN)])
		else: out.append([28.0, func(y: float) -> void: _bar(c, x, y, w, Loc.t("One target"), ss.dmg, maxf(ss.pack, ss.dmg), Kit.SUN)])
		if ss.keep >= 0.97 or ss.pack > ss.dmg * 1.05: out.append([34.0, func(y: float) -> void: _bar(c, x, y, w, Loc.t("Group of five"), ss.pack, maxf(ss.pack, ss.dmg / ss.keep), Color("d89b3a"))])
	var hd := head(pw); line.call(hd[0], hd[2], 18, "head")
	out.append([6.0, func(_y: float) -> void: pass])
	for g in gs.slice(0, 3):
		var s := short(g) if g.k == "mana" else say(pw, g.why); var ic: Array = g.slots.slice(0, 3); var tw := 31.0 * 3 + 8.0; var th := maxf(Kit.wrap_h(s, w - tw, 15, "bold"), 28.0) + 10.0; var st: int = WAIT if g.k == "wait" else (Why.NOT if g.k == "idle" or g.get("pct", 0.0) >= 100.0 else Why.PARTLY)
		out.append([th, func(y: float) -> void:
			for k in ic.size(): Kit.tile(c, Rect2(x + k * 31, y, 28, 28), pw.slots[ic[k]])
			mark(c, Vector2(x + ic.size() * 31 - 4, y + 2), st, 0.75); Kit.wrap(c, Vector2(x + tw, y + 18), s, w - tw, 15, Color.WHITE, "bold")])
	if gs.size() > 3: line.call(Loc.f("{0} more: point at a module", [gs.size() - 3]), Kit.DIM, 14)
	if ss.dmg >= 0.5 and ss.heal > 0.05: line.call(Loc.f("Heals {0}/s", ["%.1f" % ss.heal]), Kit.MINT, 14)
	if not ch.is_empty():
		var d: float = ch[1]; var g: float = ch[2]; var col := Kit.SUN if d * g < 0.0 and minf(absf(d), absf(g)) > 0.05 else (Kit.MINT if d > 0.05 else (Kit.RED if d < -0.05 else Kit.DIM)); var why: Array = moved(ch[0]); why.sort_custom(func(a, b): return absf(a[3]) > absf(b[3]))
		line.call(Loc.f("Last change: {0} on one target, {1} on a group", [signed(d), signed(ch[2])]), col, 14)
		for q in why: line.call(cause(q) + times(q), Kit.DIM, 14)      # they multiply: much faster is worth little when the mana does not keep up
	var also := PackedStringArray(); for t in ss.tags: also.append(Loc.t(Why.TAGS[t]))
	if not also.is_empty(): line.call(Loc.f("Also, in no number here: {0}", [Loc.t(", ").join(also)]), Kit.ICE, 14)
	return out

## Each rule with a small row of modules that shows it: [rule, modules, first and last one the line joins].
const SHOWN := [["mod", ["dmg", "spark", "spark"], 0, 1], ["multi", ["x2", "spark", "nail"], 0, 2], ["cycle", ["spark", "nail", "ball"], 0, 2], ["copy", ["dup2", "fire", "nail"], 0, 1], ["mana", ["spark_t", "fire", "nail"], 0, 1], ["time", ["saw0", "axe", "nail"], 0, 1], ["trig", ["spark_t", "fire", "nail"], 0, 1], ["boost", ["steal", "lag", "spark"], 0, 2]]
const PAGE := 5                  # so many fit on the first page
static func _rule_rows(c: CanvasItem, x: float, w: float, page: int) -> Array:
	var out := []
	for q in SHOWN.slice(0, PAGE) if page == 1 else SHOWN.slice(PAGE):
		var rule: Array = Why.RULES.filter(func(u): return u[0] == q[0])[0]; var s := Loc.t(rule[2]); var tx := 122.0
		out.append([maxf(Kit.wrap_h(s, w - tx, 14, "bold") + 24.0, 62.0) + 8.0, func(y: float) -> void:
			for k in 3: Kit.tile(c, Rect2(x + k * 36, y + 2, 32, 32), q[1][k], 0.0, 1.0 if k >= mini(q[2], q[3]) and k <= maxi(q[2], q[3]) else 0.4)
			var a := Vector2(x + q[2] * 36 + 16, y + 44); var b := Vector2(x + q[3] * 36 + 16, y + 44); var col: Color = COL[1] if q[0] == "mana" else Kit.HOT
			if q[0] == "mana": Kit.box(c, Rect2(x - 3, y - 1, 74, 38), Color(0, 0, 0, 0), col, 3, 9)
			else: Kit.track(c, PackedVector2Array([a, b]), col, 4.0); Kit.stop(c, a, 3.5, col, 1.0); Kit.tri(c, b, 6.0, 0.0 if b.x > a.x else PI, Color.WHITE)
			Kit.text(c, Vector2(x + tx, y + 14), Loc.t(rule[1]), 16, Kit.SUN, "head", 0, w - tx); Kit.wrap(c, Vector2(x + tx, y + 34), s, w - tx, 14, Color.WHITE, "bold")])
	return out

static func signed(v: float) -> String: return "0" if absf(v) < 0.05 else (("%+.1f" if absf(v) < 10.0 else "%+.0f") % v)
static func moved(l: Array) -> Array: return l.filter(func(q): return absf(q[2] - q[1]) > (0.05 if q[0] == "round" else 0.004))
static func cause(q: Array) -> String:
	match q[0]:
		"round": return Loc.f("Damage a round {0} → {1}", [roundi(q[1]), roundi(q[2])])
		"time": return Loc.f("A round takes {0} → {1} s", ["%.2f" % q[1], "%.2f" % q[2]])
	return Loc.f("Mana keeps up {0}% → {1}%", [roundi(q[1] * 100.0), roundi(q[2] * 100.0)])
