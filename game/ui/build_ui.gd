class_name BuildUi
extends Control
## The power editor. Every cast is drawn as a metro line through the modules it plays, computed by
## the same engine that casts them. Modules carried by a trigger sit on a lower branch.

var areas: Array = []          # [Rect2, kind, data] rebuilt every draw
var drag := {}                 # {id | pot, from}
var press := Vector2.ZERO
var mouse := Vector2.ZERO
var filter := -1
var scroll := 0.0
var focus := 0
var tip := {}
var open_t := 0.0
var ease := {}
var dt := 0.016
var dps := [-1.0, -1.0]; var delta := [0.0, 0.0]; var delta_t := [9.0, 9.0]
const TABS := ["All", "Shots", "Mods", "Multi", "Logic", "Passive"]

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); visible = false
	Game.changed.connect(queue_redraw)

func open() -> void: visible = true; drag = {}; open_t = 0.0; dps = [-1.0, -1.0]; delta_t = [9.0, 9.0]; queue_redraw()
func close() -> void: visible = false; drag = {}

func _process(d: float) -> void:
	if visible: open_t += d; dt = d; for i in 2: delta_t[i] += d
	if visible: queue_redraw(); mouse_default_cursor_shape = CURSOR_DRAG if not drag.is_empty() else (CURSOR_POINTING_HAND if not tip.is_empty() else CURSOR_ARROW)

func _sorted() -> Array:
	var a := []
	for id in Game.inv: if Game.inv[id] > 0 and (filter < 0 or Mods.get_mod(id).type == filter): a.append(id)
	a.sort_custom(func(x, y):
		var p := Mods.get_mod(x); var q := Mods.get_mod(y)
		return (p.type * 1000 - p.rar * 100 + p.i * 0.1) < (q.type * 1000 - q.rar * 100 + q.i * 0.1))
	return a

func _hv(id: String, on: bool) -> float:
	var v: float = lerpf(ease.get(id, 0.0), 1.0 if on else 0.0, 1.0 - exp(-dt * 20.0)); ease[id] = v; return v
func _hot(r: Rect2) -> bool: return r.has_point(mouse)
func _carrying() -> bool: return not drag.is_empty() and mouse.distance_to(press) > 5.0

func _draw() -> void:
	areas.clear(); tip = {}
	var S := size; var e := 1.0 - pow(1.0 - clampf(open_t * 5.0, 0, 1), 3.0); var L := 40.0; var lw := S.x * 0.62 - 56.0
	draw_rect(Rect2(Vector2.ZERO, S), Color(Kit.INK, 0.88 * e))
	draw_set_transform(Vector2((1.0 - e) * -60.0, 0))
	var tw := Kit.text(self, Vector2(L, 60), Loc.t("Powers"), 46, Color.WHITE, "head")
	Kit.text(self, Vector2(L + tw + 28, 57), Loc.t("Modules play left to right. Modifiers change whatever comes next."), 17, Kit.DIM, "bold", 0, S.x - L - tw - 240)
	var gt := str(Game.gold); Kit.text(self, Vector2(S.x - 44, 58), gt, 28, Kit.SUN, "num", 2); draw_texture_rect(Icons.tex("coin"), Rect2(S.x - 82 - Kit.width(gt, 28, "num"), 34, 30, 30), false)
	var ph := (S.y - 84.0 - 62.0 - 14.0) * 0.5
	for i in 2: _panel(i, Rect2(L, 84 + i * (ph + 14), lw, ph))
	draw_set_transform(Vector2((1.0 - e) * 60.0, 0)); _shelf(Rect2(L + lw + 18, 84, S.x - L - lw - 58, S.y - 146))
	draw_set_transform(Vector2.ZERO)
	Kit.keys(self, Vector2(L, S.y - 32), [["LMB", Loc.t("Equip or remove")], ["LMB", Loc.t("Hold and drag to arrange. Drop outside to throw it to a teammate")], ["E", Loc.t("Close")]], e, 0, 15)
	if _carrying():
		var r := Rect2(mouse - Vector2(32, 32), Vector2(64, 64)); Kit.box(self, Rect2(r.position + Vector2(4, 10), r.size), Color(0, 0, 0, 0.45), Color(0, 0, 0, 0), 0, 14)
		if drag.has("pot"): Kit.box(self, r, Color("2a1f55"), Mods.RARITY_COLOR[drag.pot.rar], 3, 14); draw_texture_rect(Icons.tex("pot"), r.grow(-8), false)
		else: Kit.tile(self, r, drag.id, 1.0)
	elif not tip.is_empty() and drag.is_empty(): _tooltip(S)

func _panel(i: int, r: Rect2) -> void:
	var pw: Power = Game.powers[i]; var pot: Dictionary = pw.pot; var rc: Color = Mods.RARITY_COLOR[pot.rar]; var lc: Color = Kit.HOT if i == 0 else Kit.ICE; var inside := _hot(r)
	if inside: focus = i
	Kit.plate(self, r, lc, Kit.PANEL, 14); areas.append([r, "panel", i])
	# core
	var ps := Rect2(r.position + Vector2(28, 18), Vector2(76, 76)); var phot := (_hot(ps) and drag.is_empty()) or (drag.has("pot") and _carrying() and inside); var ph := _hv("pot%d" % i, phot)
	Kit.box(self, ps.grow(ph * 3), Color("241a52"), Kit.q(rc.lerp(Color.WHITE, ph)), 3, 18); draw_texture_rect(Icons.tex("pot"), ps.grow(-10), false); areas.append([ps, "potslot", i])
	if _hot(ps) and drag.is_empty(): tip = {"pot": pot}
	Kit.key(self, ps.position + Vector2(-9, 8), "LMB" if i == 0 else "RMB")
	var x := r.position.x + 122; var y := r.position.y + 42; var nw := Kit.text(self, Vector2(x, y), Loc.pot(pot.name), 27, rc.lightened(0.15), "head", 0, r.size.x - 370); var bx := x + nw + 14
	if pot.shuffle: var s := Loc.t("Shuffle"); var w := Kit.width(s, 14, "bold") + 18; Kit.box(self, Rect2(bx, y - 20, w, 24), Color("ff9a5c"), Color(0, 0, 0, 0), 0, 7); Kit.text(self, Vector2(bx + w * 0.5, y - 3), s, 14, Kit.INK, "bold", 1)
	var st := [["Cast delay", "%.2f" % pot.delay, "s"], ["Recharge", "%.2f" % pot.rech, "s"], ["Mana", str(pot.mana), ""], ["Regen", str(pot.regen), "/s"], ["Per cast", str(pot.casts), ""], ["Spread", "%+d°" % roundi(pot.spread), ""], ["Slots", str(pot.cap), ""]]
	var cw := (r.size.x - 122 - 190) / 7.0
	for k in st.size(): var vw := Kit.text(self, Vector2(x + k * cw, y + 30), st[k][1], 20, Color.WHITE, "num"); Kit.text(self, Vector2(x + k * cw + vw + 2, y + 30), st[k][2], 13, Kit.DIM, "bold"); Kit.text(self, Vector2(x + k * cw, y + 49), Loc.t(st[k][0]), 14, Kit.DIM, "body", 0, cw - 8)
	# what it does, in one number
	var pv := pw.preview(); var dmg := 0.0; var tm := 0.0; var mana := 0.0
	for g in pv: dmg += g.dmg; mana += g.mana; tm += maxf(g.delay, g.get("rech", 0.0))
	tm = maxf(tm, 0.02); var now := dmg / tm; var up := clampf(pot.regen * tm / maxf(mana, 0.01), 0.0, 1.0)
	if dps[i] >= 0.0 and absf(now - dps[i]) > 0.5: delta[i] = now - dps[i]; delta_t[i] = 0.0
	dps[i] = now; var rx := r.end.x - 26
	Kit.text(self, Vector2(rx, y + 14), str(int(now)), 48, Kit.SUN, "num", 2, 160); Kit.text(self, Vector2(rx, y + 38), Loc.t("Damage per second"), 14, Kit.DIM, "bold", 2, 170)
	if delta_t[i] < 2.2: Kit.text(self, Vector2(rx, y + 60 - smoothstep(0.0, 0.2, delta_t[i]) * 4.0), "%+d" % roundi(delta[i]), 18, Color(Kit.MINT if delta[i] > 0 else Kit.RED, smoothstep(2.2, 1.6, delta_t[i])), "num", 2)
	var ex := PackedStringArray()
	if pot.always != "": ex.append(Loc.f("Always casts {0}", [Loc.t(Mods.get_mod(pot.always).name)]))
	if not pot.affix.is_empty(): ex.append(Loc.t(pot.affix.t))
	if not ex.is_empty(): Kit.text(self, Vector2(x, y + 74), "   ".join(ex), 16, Kit.SUN, "bold", 0, r.size.x - 330)
	# slots
	var n: int = pot.cap; var gapx := 7.0; var sz := minf(66.0, (r.size.x - 56.0 + gapx) / n - gapx); var y0 := r.position.y + 136; var x0 := r.position.x + 28
	for k in n:
		var q := Rect2(Vector2(x0 + k * (sz + gapx), y0), Vector2(sz, sz)); var h := _hot(q); var car := drag.has("id") and _carrying(); var src: bool = drag.get("from", []) == [i, k]; var id: String = pw.slots[k]
		var hv := _hv("s%d_%d" % [i, k], h and (car or id != "")); if car and id == "": hv = maxf(hv, 0.35 + 0.15 * sin(open_t * 7.0))
		Kit.tile(self, q, id, hv, 0.3 if src and car else 1.0); areas.append([q, "slot", [i, k]])
		if id == "": Kit.text(self, q.get_center() + Vector2(0, 6), str(k + 1), 16, Color(1, 1, 1, 0.28), "num", 1)
		elif h and drag.is_empty(): tip = {"id": id}
	# lines
	var ry := y0 + sz + 20; var fy := r.end.y - 18; var room := fy - 24 - ry; var roll := mini(pv.size(), clampi(int(room / 21.0) + 1, 1, 4)); var gy := minf(27.0, room / maxf(roll, 1)); var cx := func(s: int) -> float: return x0 + s * (sz + gapx) + sz * 0.5
	for g in roll:
		var c: Color = Kit.LINES[g % 5]; var ly := ry + g * gy; var pts := PackedVector2Array(); var hi := -1; var prev := -1
		for t in pv[g].trace:
			if t[0] < 0: continue
			var pt := Vector2(cx.call(t[0]), ly + (9.0 if t[1] > 0 else 0.0))
			if t[0] <= prev: Kit.track(self, pts, c, 6.0); pts = PackedVector2Array()
			elif not pts.is_empty() and pts[-1].y != pt.y: pts.append(Vector2(pts[-1].x + 14, pts[-1].y) if pt.y > pts[-1].y else Vector2(pt.x - 14, pts[-1].y)); pts.append(Vector2(pts[-1].x + 9, pt.y))
			pts.append(pt); prev = t[0]; hi = maxi(hi, t[0])
		Kit.track(self, pts, c, 6.0)
		for t in pv[g].trace: if t[0] >= 0: Kit.stop(self, Vector2(cx.call(t[0]), ly + (9.0 if t[1] > 0 else 0.0)), 5.5, c, 0.0 if t[1] > 0 else 1.0)
		if hi >= 0 and pv[g].dmg > 0.5: Kit.text(self, Vector2(cx.call(hi) + 18, ly + 6), str(int(pv[g].dmg)), 15, c, "num")
	if pv.size() > roll: Kit.text(self, Vector2(r.end.x - 26, ry + (roll - 1) * gy + 6), Loc.f("+{0} more casts", [pv.size() - roll]), 14, Kit.DIM, "bold", 2)
	if pv.is_empty(): Kit.text(self, Vector2(x0, ry + 14), Loc.t("Nothing to cast yet. Drop a shot in here."), 17, Kit.RED, "bold", 0, r.size.x - 60); return
	var fx := x0; fx += Kit.text(self, Vector2(fx, fy), Loc.f("Casts per cycle: {0}", [pv.size()]), 15, Kit.DIM, "bold") + 26; fx += Kit.text(self, Vector2(fx, fy), Loc.f("Damage: {0}", [int(dmg)]), 15, Color.WHITE, "bold") + 26
	Kit.text(self, Vector2(fx, fy), Loc.f("Mana: {0}", [int(mana)]) + ("" if up >= 1.0 else "   " + Loc.f("Runs dry: sustains {0}%", [int(up * 100)])), 15, Kit.DIM if up > 0.6 else Color("ff9a5c"), "bold")
	if i == 0:
		var a := Loc.t("cast together"); var b := Loc.t("carried by a trigger"); var lx := r.end.x - 26 - Kit.width(b, 14, "bold"); Kit.text(self, Vector2(lx, fy), b, 14, Kit.DIM, "bold"); Kit.stop(self, Vector2(lx - 14, fy - 5), 5.0, Kit.HOT, 0.0)
		lx -= 44 + Kit.width(a, 14, "bold"); if lx > fx + 240: Kit.text(self, Vector2(lx, fy), a, 14, Kit.DIM, "bold"); Kit.track(self, PackedVector2Array([Vector2(lx - 34, fy - 5), Vector2(lx - 14, fy - 5)]), Kit.HOT, 5.0); Kit.stop(self, Vector2(lx - 34, fy - 5), 5.0, Kit.HOT, 1.0); Kit.stop(self, Vector2(lx - 14, fy - 5), 5.0, Kit.HOT, 1.0)

func _shelf(r: Rect2) -> void:
	Kit.box(self, r, Kit.PANEL, Color(0, 0, 0, 0), 0, 14); areas.append([r, "shelf", 0])
	var tw := (r.size.x - 32 - 5 * 6) / 6.0
	for k in 6:
		var q := Rect2(r.position.x + 16 + k * (tw + 6), r.position.y + 16, tw, 34); var on := filter == k - 1; var c: Color = Color.WHITE if k == 0 else Mods.TYPE_COLOR[k - 1]; var h := _hv("f%d" % k, _hot(q))
		Kit.box(self, q, Kit.q(c if on else Color(c, 0.14 + 0.2 * h)), Color(0, 0, 0, 0), 0, 9); Kit.text(self, q.get_center() + Vector2(0, 6), Loc.t(TABS[k]), 15, Kit.INK if on else c.lightened(0.35), "bold", 1, tw - 8); areas.append([q, "filter", k - 1])
	var ids := _sorted(); var grid := Rect2(r.position + Vector2(16, 66), Vector2(r.size.x - 32, r.size.y - 66 - 262)); var per := maxi(int((grid.size.x + 8) / 68.0), 1); var sz := (grid.size.x + 8) / per - 8.0
	var maxs := maxf(ceili(ids.size() / float(per)) * (sz + 8) - grid.size.y, 0.0); scroll = clampf(scroll, 0, maxs)
	for k in ids.size():
		var q := Rect2(grid.position + Vector2((k % per) * (sz + 8), int(k / per) * (sz + 8) - scroll), Vector2(sz, sz)); var edge := minf(q.position.y - grid.position.y, grid.end.y - q.end.y)
		if edge < -sz * 0.5: continue
		var id: String = ids[k]; var h := _hot(q) and drag.is_empty() and edge > -12.0; Kit.tile(self, q, id, _hv("i" + id, h), clampf(1.0 + edge / (sz * 0.5), 0.0, 1.0)); if edge < -12.0: continue
		areas.append([q, "inv", id])
		if Game.inv[id] > 1: Kit.box(self, Rect2(q.end - Vector2(27, 21), Vector2(29, 23)), Kit.INK, Color(0, 0, 0, 0), 0, 8); Kit.text(self, q.end - Vector2(12.5, 4), str(Game.inv[id]), 15, Color.WHITE, "num", 1)
		if Game.fresh.has(id): draw_circle(q.position + Vector2(4, 4), 8, Kit.INK, true, -1, true); draw_circle(q.position + Vector2(4, 4), 5.5, Kit.SUN, true, -1, true)
		if h: tip = {"id": id}; Game.fresh.erase(id)
	if ids.is_empty(): Kit.wrap(self, grid.position + Vector2(6, 30), Loc.t("Nothing here yet. Monsters sometimes drop what they carry."), grid.size.x - 12, 17, Kit.DIM, "bold")
	if maxs > 0.0: var bh := maxf(grid.size.y * grid.size.y / (grid.size.y + maxs), 30.0); Kit.box(self, Rect2(r.end.x - 10, grid.position.y + scroll / maxs * (grid.size.y - bh), 5, bh), Color(1, 1, 1, 0.4), Color(0, 0, 0, 0), 0, 3)
	var py := grid.end.y + 32; draw_line(Vector2(r.position.x + 16, py - 22), Vector2(r.end.x - 16, py - 22), Color(1, 1, 1, 0.12), 2.0)
	var sw := Kit.text(self, Vector2(r.position.x + 18, py + 4), Loc.t("Spare potentials"), 19, Color.WHITE, "head"); Kit.text(self, Vector2(r.position.x + 34 + sw, py + 3), Loc.t("Drag onto a power to swap its core"), 14, Kit.DIM, "body", 0, r.size.x - sw - 56)
	var pw := (r.size.x - 32 - 5 * 8) / 6.0
	for k in 12:
		var q := Rect2(Vector2(r.position.x + 16 + (k % 6) * (pw + 8), py + 16 + int(k / 6) * 70), Vector2(pw, 62))
		if k >= Game.pots.size(): Kit.box(self, q, Color(1, 1, 1, 0.035), Color(0, 0, 0, 0), 0, 12); continue
		var p: Dictionary = Game.pots[k]; var h := _hot(q) and drag.is_empty(); var hv := _hv("p%d" % k, h); Kit.box(self, q.grow(hv * 2), Color("241a52"), Kit.q(Mods.RARITY_COLOR[p.rar].lerp(Color.WHITE, hv)), 2, 12)
		draw_texture_rect(Icons.tex("pot"), Rect2(q.position + Vector2(pw * 0.5 - 27, 13), Vector2(34, 34)), false, Mods.RARITY_COLOR[p.rar].lightened(0.4)); Kit.text(self, q.position + Vector2(pw * 0.5 + 9, 39), str(p.cap), 21, Color.WHITE, "num"); areas.append([q, "pot", k]); if h: tip = {"pot": p}
	var sq := Rect2(r.position.x + 16, r.end.y - 58, r.size.x - 32, 42); var car := _carrying(); var sh := _hv("scrap", _hot(sq)); Kit.box(self, sq, Kit.q(Color(Kit.RED, 0.12 + 0.35 * sh + (0.12 if car else 0.0))), Kit.q(Color(Kit.RED, 0.4 + 0.6 * sh)), 2, 11); areas.append([sq, "scrap", 0])
	var v := 0
	if car: v = int(Game.price(drag.id) * 0.3) if drag.has("id") else int(Game.pot_price(drag.pot) * 0.3)
	Kit.text(self, sq.get_center() + Vector2(0, 6), Loc.f("Drop here to scrap for {0} coins", [v]) if car else Loc.t("Scrap every copy beyond two"), 16, Color.WHITE, "bold", 1, sq.size.x - 24)

func _tooltip(S: Vector2) -> void:
	var w := 370.0; var ls := []; var title := ""; var col := Color.WHITE; var tags := []; var desc := ""; var icon := "pot"
	if tip.has("id"):
		var m := Mods.get_mod(tip.id); title = Loc.t(m.name); col = Mods.RARITY_COLOR[m.rar]; tags = [[Loc.t(Mods.RARITY_NAME[m.rar]), col], [Loc.t(Mods.TYPE_NAME[m.type]), Mods.TYPE_COLOR[m.type]]]; desc = Loc.t(m.desc); icon = tip.id
		if m.type != Mods.T.PASSIVE: ls.append(["Mana", str(m.mana) if m.mana >= 0 else "+%d" % -m.mana])
		if m.type == Mods.T.PROJ:
			if m.d > 0: ls.append(["Damage", ("%d × %d" % [m.n, m.d]) if m.n > 1 else str(int(m.d))])
			if m.x > 0: ls.append(["Blast", Loc.f("{0} within {1} m", [int(m.xd), "%.1f" % m.x])])
			if m.e != 0: for b in Mods.ELEM_NAME: if m.e & b: ls.append(["Element", Loc.t(Mods.ELEM_NAME[b])])
			if m.b > 0 and m.b < 90: ls.append(["Bounces", str(m.b)])
			if m.p > 0 and m.p < 90: ls.append(["Pierces", str(m.p)])
		if absf(m.cd) > 0.001: ls.append(["Cast delay", "%+.2f s" % m.cd, -signf(m.cd)])
		if absf(m.rt) > 0.001: ls.append(["Recharge", "%+.2f s" % m.rt, -signf(m.rt)])
		ls.append(["Scrap value", str(int(Game.price(tip.id) * 0.3))])
	else:
		var p: Dictionary = tip.pot; var c: Dictionary = Game.powers[focus].pot; title = Loc.pot(p.name); col = Mods.RARITY_COLOR[p.rar]; tags = [[Loc.t(Mods.RARITY_NAME[p.rar]), col], [Loc.t("Potential"), Kit.VIO]]
		desc = Loc.t("Shuffles its modules: they fire in random order.") if p.shuffle else Loc.t("Fires its modules in order.")
		for q in [["Slots", "cap", "%d", 1], ["Per cast", "casts", "%d", 1], ["Cast delay", "delay", "%.2f s", -1], ["Recharge", "rech", "%.2f s", -1], ["Mana", "mana", "%d", 1], ["Regen", "regen", "%d/s", 1], ["Spread", "spread", "%+.1f°", -1]]: ls.append([q[0], q[2] % p[q[1]], 0.0 if p == c else signf(float(p[q[1]]) - float(c[q[1]])) * q[3]])
		if p.always != "": ls.append(["Always casts", Loc.t(Mods.get_mod(p.always).name)])
		if not p.affix.is_empty(): ls.append(["Bonus", Loc.t(p.affix.t)])
	var dh := Kit.wrap_h(desc, w - 44, 17, "body"); var h := 100 + dh + ls.size() * 25 + 14; var o := mouse + Vector2(26, 14); if o.x + w > S.x - 10: o.x = mouse.x - w - 20
	o.y = clampf(o.y, 10, S.y - h - 10)
	Kit.box(self, Rect2(o + Vector2(5, 8), Vector2(w, h)), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0), 0, 14); Kit.box(self, Rect2(o, Vector2(w, h)), Color("1b1633"), Color(0, 0, 0, 0), 0, 14); Kit.box(self, Rect2(o, Vector2(w, 72)), Kit.q(col.darkened(0.62)), Color(0, 0, 0, 0), 0, 14); draw_rect(Rect2(o + Vector2(0, 56), Vector2(w, 16)), col.darkened(0.62)); draw_rect(Rect2(o + Vector2(0, 70), Vector2(w, 4)), col)
	draw_texture_rect(Icons.tex(icon), Rect2(o + Vector2(16, 13), Vector2(46, 46)), false); Kit.text(self, o + Vector2(76, 33), title, 23, Color.WHITE, "head", 0, w - 94); var tx := o.x + 76
	for t in tags: tx += Kit.text(self, Vector2(tx, o.y + 56), t[0], 14, t[1].lightened(0.3), "bold") + 14
	Kit.wrap(self, o + Vector2(22, 104), desc, w - 44, 17, Color.WHITE); var y := o.y + 110 + dh
	for l in ls:
		var s: float = l[2] if l.size() > 2 else 0.0; Kit.text(self, Vector2(o.x + 22, y), Loc.t(l[0]), 16, Kit.DIM); Kit.text(self, Vector2(o.x + w - (40 if s != 0.0 else 22), y), l[1], 16, Color.WHITE if s == 0.0 else (Kit.MINT if s > 0 else Kit.RED), "bold", 2, w - 150)
		if s != 0.0: Kit.tri(self, Vector2(o.x + w - 26, y - 5), 6.0, -PI * 0.5 if s > 0 else PI * 0.5, Kit.MINT if s > 0 else Kit.RED)
		y += 25

# ------------------------------------------------------------------ input
func _at(p: Vector2) -> Array:
	for i in range(areas.size() - 1, -1, -1): if areas[i][0].has_point(p): return areas[i]
	return []

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouse: mouse = e.position
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed: scroll += 60
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed: scroll -= 60
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed: _down(_at(mouse))
			else: _up(_at(mouse))
		elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
			_down(_at(mouse)); if not drag.is_empty(): _quick()
		accept_event()

func _down(a: Array) -> void:
	press = mouse; drag = {}
	if a.is_empty(): return
	match a[1]:
		"filter": filter = a[2]; scroll = 0; Sfx.play("ui", -10.0)
		"inv": drag = {"id": a[2], "from": []}
		"slot": var s: String = Game.powers[a[2][0]].slots[a[2][1]]; if s != "": drag = {"id": s, "from": a[2]}
		"pot": drag = {"pot": Game.pots[a[2]], "k": a[2]}
		"scrap": _scrap_extra()

func _up(a: Array) -> void:
	if drag.is_empty(): return
	if mouse.distance_to(press) < 6.0: _quick(); return
	var k: String = a[1] if not a.is_empty() else ""
	if drag.has("pot"): 
		if k in ["potslot", "panel", "slot"]: equip_pot(a[2] if k != "slot" else a[2][0], drag.k)
		elif k == "scrap": Game.gold += int(Game.pot_price(drag.pot) * 0.3); Game.pots.remove_at(drag.k); Sfx.play("coin")
		elif k == "": Game.throw_item(Game.pack_pot(drag.pot)); Game.pots.remove_at(drag.k)
	else:
		match k:
			"slot": place(drag.id, drag.from, a[2])
			"panel", "potslot": var f := _free(a[2]); if f >= 0: place(drag.id, drag.from, [a[2], f])
			"shelf", "inv", "filter", "pot": if not drag.from.is_empty(): unequip(drag.from)
			"scrap": if _take(): Game.gold += int(Game.price(drag.id) * 0.3); Sfx.play("coin")
			"": if _take(): Game.throw_item("m:" + drag.id); Sfx.play("dash", -8.0)
	drag = {}; Game.touch()

func _take() -> bool:
	if drag.from.is_empty(): return Game.remove_mod(drag.id)
	var p: Power = Game.powers[drag.from[0]]; p.slots[drag.from[1]] = ""; p.reset(); return true

func _free(i: int) -> int: return Game.powers[i].slots.find("")

func _quick() -> void:
	if drag.has("pot"): equip_pot(focus, drag.k)
	elif drag.from.is_empty():
		var i := focus; if _free(i) < 0: i = 1 - i
		if _free(i) >= 0: place(drag.id, [], [i, _free(i)])
		else: Game.toast(Loc.t("No empty slots"), Kit.RED); Sfx.play("deny", -8.0)
	else: unequip(drag.from)
	drag = {}; Game.touch()

func place(id: String, from: Array, to: Array) -> void:
	var b: Power = Game.powers[to[0]]; var old: String = b.slots[to[1]]
	if from == to: return
	if from.is_empty():
		if not Game.remove_mod(id): return
		if old != "": Game.add_mod(old, 1, true)
	else: Game.powers[from[0]].slots[from[1]] = old; Game.powers[from[0]].reset()
	b.slots[to[1]] = id; b.reset(); Game.did("equip"); Sfx.play("slot", -4.0)

func unequip(at: Array) -> void:
	var p: Power = Game.powers[at[0]]; Game.add_mod(p.slots[at[1]], 1, true); p.slots[at[1]] = ""; p.reset(); Sfx.play("slot", -8.0, 0.8)

func equip_pot(i: int, k: int) -> void:
	var p: Power = Game.powers[i]; var old := p.pot
	for m in p.set_pot(Game.pots[k]): Game.add_mod(m, 1, true)
	Game.pots[k] = old; Sfx.play("pickup_rare", -8.0)

func _scrap_extra() -> void:
	var g := 0
	for id in Game.inv.keys():
		while Game.inv.get(id, 0) > 2: Game.remove_mod(id); g += int(Game.price(id) * 0.3)
	if g > 0: Game.gold += g; Game.toast(Loc.f("Scrapped extras for {0} coins", [g]), Kit.SUN, "coin"); Sfx.play("buy", -4.0); Game.touch()
