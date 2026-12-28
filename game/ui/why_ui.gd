class_name WhyUi
## The words and the picture for Why: verdicts, reasons, and what made a number change.

# ------------------------------------------------------------------ words
static func say(pw: Power, w: Array) -> String:
	## One reason in plain words.
	var c: String = w[0]; var a := []
	var name := func(i) -> String: return Loc.t(Mods.get_mod(pw.slots[int(i)]).name) if int(i) >= 0 and int(i) < pw.slots.size() and pw.slots[int(i)] != "" else "?"
	match c:
		"mana", "mana_never", "mana_big", "mana_group", "mana_never_group", "mana_big_group", "many_plays", "copies": a = w.slice(1).map(func(v): return Kit.num(roundf(v)))
		"cond", "cut", "load", "div_one", "copies_one", "copied", "copied_only": a = [name.call(w[1])]
		"lent", "lent_only": a = [Loc.t(Mods.get_mod(w[1]).name)]
		"cond_some": a = [w[1], name.call(w[2])]
		"times": a = [w[1], name.call(w[2])]
		"late_part": a = [w[1]]
		"faster": a = ["%.2f" % w[1], "%.2f" % w[2]]
		"short_part", "short_mixed": a = [w[1], String.num(w[2], 1).trim_suffix(".0")]
		"less", "crowd": a = [Kit.num(maxf(roundf(absf(w[1])), 1.0))]
		"more": a = [Kit.num(maxf(roundf(w[1]), 1.0)), Kit.num(maxf(roundf(w[2]), 1.0))]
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

static func mana(c: CanvasItem, q: Rect2, pw: Power) -> void:
	## The budget at a glance: how far the bar is blue, and the one number that matters, what is missing or left over each second.
	var p := Why.purse(pw); var bad: bool = p[2] > 0 and p[0] > p[1]; var y := q.get_center().y; var n := [Kit.num(roundf(absf(p[0] - p[1])))]; var lasts: float = pw.sustained().lasts      # what costs more than the pool holds is marked on the module
	var t: String = Loc.f("{0} mana/s to spare", n) if p[0] <= p[1] or lasts == INF else (Loc.f("{0} mana/s short", n) if bad else Loc.f("Lasts {0} s", [secs(lasts)]))
	c.draw_texture_rect(Icons.tex("a_mana"), Rect2(q.position.x, y - 9, 18, 18), false); var w := Kit.text(c, Vector2(q.end.x, y + 5), t, 15, Kit.RED.lightened(0.25) if bad else Kit.DIM, "bold", 2, q.size.x * 0.5)
	var b := Rect2(q.position.x + 25, y - 4, q.size.x - 37 - w, 8); var most := maxf(maxf(p[0], p[1]), 0.1); Kit.box(c, b, Color(Kit.RED, 0.75) if bad else Color(1, 1, 1, 0.12), Color(0, 0, 0, 0), 0, 4)
	Kit.box(c, Rect2(b.position, Vector2(maxf(b.size.x * minf(p[0], p[1]) / most, 4.0), 8)), Color("6f8cff"), Color(0, 0, 0, 0), 0, 4)

static func short(g: Dictionary) -> String:
	## A group that mana does not reach, in one line.
	var n := clampi(roundi(g.pct / 10.0), 1, 9); var one: bool = g.slots.size() == 1
	if g.pct >= 100.0: return Loc.f("Costs {0} mana and never fires", [Kit.num(roundf(g.cost))]) if one else Loc.f("This group costs {0} mana and never fires", [Kit.num(roundf(g.cost))])
	return Loc.f("Costs {0} mana, {1} of 10 tries fail", [Kit.num(roundf(g.cost)), n]) if one else Loc.f("This group costs {0} mana, {1} of 10 tries fail", [Kit.num(roundf(g.cost)), n])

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

# ------------------------------------------------------------------ one power taken apart
static func amount(v: float) -> String: return Kit.num(roundf(v)) if absf(v) >= 9.95 else ("%.1f" % v).trim_suffix(".0")
static func gained(v: float) -> String: return ("+" if v > 0.0 else "") + amount(v)

static func panel(c: CanvasItem, r: Rect2, i: int, ch: Array, page: int, hot: int, hv: Array) -> Dictionary:
	## Where the damage per second comes from: the three numbers it is made of, and what each module puts in. Only as tall as what there is to say.
	## hot: the slot to light up. hv: how much the mouse is on either tab. Returns {box, tabs, foot, rows: [[place, slot], ...]}.
	var pw: Power = Game.powers[i]; var x := r.position.x + 22.0; var w := r.size.x - 40.0; var y := r.position.y + 52.0; var most := r.end.y - 46.0; var out := {"rows": [], "tabs": []}
	var l := _rule_rows(c, x, w, page) if page > 0 else _sheet(c, x, w, pw, ch, hot, most - y, out.rows); var h := 0.0; var n := 0
	for q in l:
		if y + h + q[0] > most: break
		h += q[0]; n += 1
	out.box = Rect2(r.position, Vector2(r.size.x, 52.0 + h + 46.0)); Kit.plate(c, out.box, Kit.HOT if i == 0 else Kit.ICE, Color(Kit.INK, 0.95), 12)
	var tw := (w - 8.0) * 0.5
	for k in 2:
		var p: Dictionary = Game.powers[k].pot; var q := Rect2(x + k * (tw + 8.0), r.position.y + 10, tw, 32); var on := k == i; out.tabs.append(q)
		Kit.box(c, q, Kit.q(Color(1, 1, 1, 0.16 if on else 0.03 + 0.1 * hv[k])), Color(0, 0, 0, 0), 0, 8); Kit.key(c, q.position + Vector2(8, 16), "LMB" if k == 0 else "RMB", 1.0 if on else 0.5)
		Kit.text(c, q.position + Vector2(38, 23), Loc.pot(p.name), 17, Color(Mods.RARITY_COLOR[p.rar].lightened(0.15), 1.0 if on else 0.5), "head", 0, tw - 48.0)
	for q in l.slice(0, n): q[1].call(y); y += q[0]
	out.foot = Rect2(x - 4, out.box.end.y - 38.0, w + 8, 28); return out

static func _sheet(c: CanvasItem, x: float, w: float, pw: Power, ch: Array, hot: int, room: float, at: Array) -> Array:
	## [height, how to draw it at a given y], the most important first.
	var b := Why.bill(pw); var ss := pw.sustained(); var out := []; var l := Why.look(pw); var mixed: bool = pw.pot.shuffle and not pw.tidy; var was := {}; if not ch.is_empty(): for q in ch[0]: if absf(q[2] - q[1]) > (0.05 if q[0] == "round" else 0.004): was[q[0]] = q
	if b.dmg < 0.05: out.append([34.0, func(y: float) -> void: Kit.text(c, Vector2(x, y + 20), Loc.t("No damage to take apart"), 16, Kit.DIM, "bold", 0, w)])
	else: out.append([84.0 if not was.is_empty() else 64.0, func(y: float) -> void:
		var q := (w - 60.0) / 4.0; var short: bool = b.keep < 0.97
		for k in 4:
			var cx := x + k * (q + 20.0) + q * 0.5; var f: Array = was.get(["", "round", "time", "keep"][k], [])
			Kit.text(c, Vector2(cx, y + 28), [amount(ss.dmg), amount(b.dmg), Loc.f("{0} s", ["%.2f" % b.time]), "%d%%" % roundi(b.keep * 100.0)][k], 28 if k == 0 else 24, [Kit.SUN, Color.WHITE, Color.WHITE, Kit.RED.lightened(0.25) if short else Kit.MINT][k], "num", 1, q + 14.0)
			Kit.text(c, Vector2(cx, y + 47), Loc.t(["Damage per second", "Damage a round", "Time for a round", "What mana allows"][k]), 13, Kit.DIM, "bold", 1, q + 14.0)
			if k > 0: Kit.text(c, Vector2(cx - q * 0.5 - 10.0, y + 27), ["", "=", "÷", "×"][k], 20, Kit.DIM, "bold", 1)
			if not f.is_empty(): var good: bool = f[3] > 0.0; Kit.text(c, Vector2(cx, y + 66), Loc.f("was {0}", [amount(f[1]) if k == 1 else ("%.2f" % f[1] if k == 2 else "%d%%" % roundi(f[1] * 100.0))]), 13, Kit.MINT if good else Kit.RED.lightened(0.2), "bold", 1, q + 14.0)])
	var cols := [x + 190.0, x + w - 74.0, x + w - 4.0]; var line := func(y: float) -> void: c.draw_rect(Rect2(x - 4, y, w + 8, 1), Color(1, 1, 1, 0.14))
	out.append([24.0, func(y: float) -> void:
		line.call(y); for k in 3: Kit.text(c, Vector2(cols[k], y + 18), Loc.t(["Damage", "Time", "Mana"][k]), 13, Kit.DIM, "bold", 0 if k == 0 else 2)])
	var ids: Array = b.rows.keys().filter(func(k): return k >= 0); ids.sort(); ids.push_front(-1); var level := {}; var cast := {}; var pv := pw.preview() if not mixed else []; var lc := Why.casts(pv)
	for g in pv: for t in g.trace: if not level.has(t[0]): level[t[0]] = t[1]
	if lc.size() > 1: for k in lc.size(): for s in lc[k]: cast[s] = k
	var top := 0.0; for k in ids: top = maxf(top, b.rows[k].dmg)
	var rh := clampf((room - 84.0 - 24.0 - 100.0) / ids.size(), 21.0, 34.0)
	for k in ids:
		var q: Dictionary = b.rows[k]; out.append([rh, func(y: float) -> void:
			var sz := rh - 5.0; var tx: float = x + 14.0 * level.get(k, 0) + (8.0 if not cast.is_empty() else 0.0); var d: Dictionary = l.get(k, {}); var kind := Why.kind(d) if not d.is_empty() else ""; var bad: bool = kind == "idle" or kind == "mana" and d.st == Why.NOT; var dim := 0.4 if bad or kind == "wait" else 1.0; var my := y + rh * 0.5 + 5.0
			at.append([Rect2(x - 6, y, w + 12, rh), k]); if k == hot and k >= 0: Kit.box(c, Rect2(x - 6, y, w + 12, rh), Color(1, 1, 1, 0.13), Color(0, 0, 0, 0), 0, 7)
			if cast.has(k): var up: bool = cast.get(ids[ids.find(k) - 1], -1) == cast[k]; var lo: bool = ids[-1] != k and cast.get(ids[ids.find(k) + 1], -1) == cast[k]; c.draw_rect(Rect2(x - 3, y + (0.0 if up else 3.0), 3, rh - (0.0 if up else 3.0) - (0.0 if lo else 3.0)), Color("8a80b8"))      # one line for each cast
			if k < 0: c.draw_texture_rect(Icons.tex(Icons.pot(pw.pot)), Rect2(tx, y + 2, sz, sz), false)
			else: Kit.tile(c, Rect2(tx, y + 2, sz, sz), pw.slots[k], 0.0, dim, Game.endless())
			Kit.text(c, Vector2(tx + sz + 8, my), Loc.t("Potential") if k < 0 else Loc.t(Mods.get_mod(pw.slots[k]).name), 15, Color(1, 1, 1, dim), "bold", 0, cols[0] - tx - sz - 16)
			if bad: Kit.text(c, Vector2(cols[0], my), Loc.f("{0} lost: needs {1} mana", [amount(q.dmg + q.adds), Kit.num(roundf(d.why[0][1]))]) if kind == "mana" and q.dmg + q.adds > 0.05 else say(pw, d.why[0]).get_slice("\n", 0), 13, Kit.RED.lightened(0.2), "bold", 0, (cols[1] - 46.0 if kind == "mana" else x + w) - cols[0])
			elif q.dmg > 0.05: var bw := maxf((cols[1] - cols[0] - 110.0) * q.dmg / top, 3.0); Kit.box(c, Rect2(cols[0], my - 11, bw, 13), Color(Kit.SUN, 0.9), Color(0, 0, 0, 0), 0, 4); Kit.text(c, Vector2(cols[0] + bw + 7, my), amount(q.dmg), 16, Color.WHITE, "num")
			else: var t := part(pw, k, q, d); Kit.text(c, Vector2(cols[0], my), t[0], 14, t[1], "bold", 0, cols[1] - cols[0] - 62.0)
			if absf(q.time) > 0.004: Kit.text(c, Vector2(cols[1], my), "%+.2f" % q.time if k >= 0 else "%.2f" % q.time, 15, Color(Color.WHITE if k < 0 else (Kit.MINT if q.time < 0.0 else Color("ff9a5c")), dim), "num", 2)
			if absf(q.mana) > 0.4: Kit.text(c, Vector2(cols[2], my), amount(q.mana) if q.mana > 0.0 else "+" + amount(-q.mana), 15, Color(Color("9db0ff") if q.mana > 0.0 else Kit.MINT, dim), "num", 2)])
	out.append([30.0, func(y: float) -> void:
		line.call(y + 3); Kit.text(c, Vector2(x, y + 23), Loc.t("In one round"), 15, Color.WHITE, "bold", 0, 180.0); Kit.text(c, Vector2(cols[0], y + 23), amount(b.dmg), 16, Color.WHITE, "num"); Kit.text(c, Vector2(cols[1], y + 23), "%.2f" % b.time, 15, Color.WHITE, "num", 2); Kit.text(c, Vector2(cols[2], y + 23), amount(b.mana), 15, Color("9db0ff"), "num", 2)])
	out.append([26.0, func(y: float) -> void: Kit.text(c, Vector2(x, y + 15), Loc.t("Mana back in that time"), 15, Kit.DIM, "bold", 0, 300.0); Kit.text(c, Vector2(cols[2], y + 15), amount(b.back), 15, Kit.MINT if b.back >= b.mana else Kit.RED.lightened(0.25), "num", 2)])
	var also := PackedStringArray()
	var five := Why.crowd(pw); if five.pack > ss.dmg * 1.05: also.append(Loc.f("On a group of five: {0} a second", [amount(five.pack)]))
	if ss.dmg >= 0.5 and ss.heal > 0.05: also.append(Loc.f("Heals {0}/s", [amount(ss.heal)]))
	if mixed: also.append(Loc.t("Shuffled: averages of many rounds"))
	for s in also: out.append([22.0, func(y: float) -> void: Kit.text(c, Vector2(x, y + 14), s, 14, Kit.DIM, "bold", 0, w)])
	return out

static func part(pw: Power, k: int, q: Dictionary, d: Dictionary) -> Array:
	## What a module without damage of its own is there for, in a few words: [text, colour].
	if k < 0 or d.is_empty(): return ["", Color.WHITE]
	if Why.kind(d) == "wait": return [Loc.t("Waits for its condition"), Kit.DIM]
	if absf(q.adds) > 0.05: return [Loc.f("{0} for the shots", [gained(q.adds)]), Kit.SUN.lightened(0.35) if q.adds > 0.0 else Kit.RED.lightened(0.2)]
	if q.get("pack", 0.0) > 0.05: return [Loc.f("{0} on a group", [gained(q.pack)]), Kit.DIM]
	var m := pw.card(k); if m.type == Mods.T.PASSIVE: return [Loc.t("Always on"), Kit.DIM]
	for w in d.why:
		if w[0] == "times": return ["×%d" % w[1], Color.WHITE]
		if w[0] == "does": return [Loc.t(Why.TAGS[w[1]]), Kit.ICE]
		if w[0] in ["copies", "copies_one"]: return [say(pw, w), Color.WHITE]
	if m.type == Mods.T.MULTI and m.get("draw", 0) > 1: return [Loc.f("{0} groups at once", [int(m.draw)]), Color.WHITE]
	return ["", Color.WHITE]

static func here(pw: Power, k: int) -> String:
	## What a module does where it is, for its card.
	var b := Why.bill(pw); var q: Dictionary = b.rows.get(k, {}); var d: Dictionary = Why.look(pw).get(k, {}); if q.is_empty() or d.is_empty(): return ""
	var out := PackedStringArray()
	if q.dmg > 0.05: out.append(Loc.f("{0} damage a round, {1}% of it all", [amount(q.dmg), clampi(roundi(100.0 * q.dmg / b.dmg), 1, 100)]))
	else: var t: String = part(pw, k, q, d)[0]; if t != "": out.append(Loc.f("{0} damage a round for the shots", [gained(q.adds)]) if absf(q.adds) > 0.05 else t)
	if absf(q.time) > 0.004: var by := ["%.2f" % absf(q.time)]; out.append(Loc.f("makes a round {0} s shorter", by) if q.time < 0.0 else Loc.f("makes a round {0} s longer", by))
	return "\n".join(out)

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
