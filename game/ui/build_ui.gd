class_name BuildUi
extends Control
## The power editor. Drag modules between the shelf and the two powers; the piano-roll under each
## row shows exactly which modules fire together, computed by the same engine that casts them.

var areas: Array = []          # [Rect2, kind, data] rebuilt every draw
var drag := {}                 # {id | pot, from}
var press := Vector2.ZERO
var mouse := Vector2.ZERO
var filter := -1
var scroll := 0.0
var focus := 0
var tip := {}
var open_t := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); visible = false
	Game.changed.connect(queue_redraw)

func open() -> void: visible = true; drag = {}; open_t = 0.0; queue_redraw()
func close() -> void: visible = false; drag = {}

func _process(dt: float) -> void:
	if visible: open_t += dt; queue_redraw()

func _sorted() -> Array:
	var a := []
	for id in Game.inv: if Game.inv[id] > 0 and (filter < 0 or Mods.get_mod(id).type == filter): a.append(id)
	a.sort_custom(func(x, y):
		var p := Mods.get_mod(x); var q := Mods.get_mod(y)
		return (p.type * 1000 - p.rar * 100 + p.i * 0.1) < (q.type * 1000 - q.rar * 100 + q.i * 0.1))
	return a

func _draw() -> void:
	areas.clear(); tip = {}
	var S := size; var e := 1.0 - pow(1.0 - clampf(open_t * 5.0, 0, 1), 3.0)
	draw_rect(Rect2(Vector2.ZERO, S), Color(0.04, 0.03, 0.09, 0.80 * e))
	draw_set_transform(Vector2((1.0 - e) * -60.0, 0))
	var L := 44.0; var lw := S.x * 0.60 - 60.0
	Kit.text(self, Vector2(L, 62), "YOUR POWERS", 44, Color.WHITE, "head"); Kit.text(self, Vector2(L + Kit.width("YOUR POWERS", 44, "head") + 26, 60), "modules fire left to right. modifiers change whatever comes next.", 16, Kit.DIM)
	var ph := (S.y - 150.0) * 0.5
	for i in 2: _panel(i, Rect2(L, 88 + i * (ph + 14), lw, ph))
	_shelf(Rect2(L + lw + 26, 88, S.x - L - lw - 70, S.y - 150))
	Kit.text(self, Vector2(L, S.y - 22), "Drag to arrange    Click to equip or remove    Drop outside the panels to throw it to a teammate    E to close", 15, Kit.DIM)
	draw_set_transform(Vector2.ZERO)
	if not drag.is_empty() and mouse.distance_to(press) > 5.0:
		var r := Rect2(mouse - Vector2(28, 28), Vector2(56, 56))
		if drag.has("pot"): Kit.box(self, r, Color("2a1f55"), Mods.RARITY_COLOR[drag.pot.rar], 3, 10); draw_texture_rect(Icons.tex("pot"), r.grow(-8), false)
		else: Kit.tile(self, r, drag.id, true)
	elif not tip.is_empty(): _tooltip(S)

func _hot(r: Rect2) -> bool: return r.has_point(mouse)

func _panel(i: int, r: Rect2) -> void:
	var pw: Power = Game.powers[i]; var pot: Dictionary = pw.pot; var rc: Color = Mods.RARITY_COLOR[pot.rar]
	Kit.box(self, r, Color(0.09, 0.07, 0.17, 0.95), Color(rc, 0.35), 2, 14)
	if _hot(r): focus = i
	Kit.text(self, r.position + Vector2(24, 34), "LEFT CLICK" if i == 0 else "RIGHT CLICK", 22, Kit.HOT if i == 0 else Kit.ICE, "head")
	# potential socket
	var ps := Rect2(r.position + Vector2(22, 48), Vector2(84, 84)); var phot := _hot(ps) or (drag.has("pot") and _hot(r))
	Kit.box(self, ps, Color("1d1540"), rc if not phot else Color.WHITE, 3, 14); draw_texture_rect(Icons.tex("pot"), ps.grow(-12), false); areas.append([r, "panel", i]); areas.append([ps, "potslot", i])
	if _hot(ps) and drag.is_empty(): tip = {"pot": pot}
	var x := r.position.x + 124; var y := r.position.y + 68
	Kit.text(self, Vector2(x, y), pot.name, 24, rc, "bold")
	if pot.shuffle: Kit.text(self, Vector2(x + Kit.width(pot.name, 24, "bold") + 14, y - 1), "SHUFFLE", 14, Color("ff9a5c"), "bold")
	var st := [["Cast delay", "%.2f s" % pot.delay], ["Recharge", "%.2f s" % pot.rech], ["Mana", str(pot.mana)], ["Mana regen", "%d/s" % pot.regen], ["Per cast", str(pot.casts)], ["Spread", "%+.1f" % pot.spread], ["Slots", str(pot.cap)]]
	var cw := (r.size.x - 150) / 7.0
	for k in st.size(): Kit.text(self, Vector2(x + k * cw, y + 27), st[k][0], 13, Kit.DIM); Kit.text(self, Vector2(x + k * cw, y + 48), st[k][1], 18, Color.WHITE, "bold")
	var ex := ""
	if pot.always != "": ex += "Always casts " + Mods.get_mod(pot.always).name + "   "
	if not pot.affix.is_empty(): ex += pot.affix.t
	if ex != "": Kit.text(self, Vector2(r.end.x - 24, r.position.y + 34), ex, 16, Kit.SUN, "bold", 2)
	# module slots
	var n: int = pot.cap; var avail := r.size.x - 44; var per := mini(n, 13) if n <= 13 else ceili(n / 2.0); var sz := minf(64.0, avail / per - 7.0); var rows := ceili(n / float(per))
	var y0 := r.position.y + 150; var pv := pw.preview(); var roll := mini(pv.size(), 4); var rowh := sz + 12 + (roll * 11 + 6 if rows == 1 else 8)
	for k in n:
		var q := Rect2(Vector2(r.position.x + 22 + (k % per) * (sz + 7), y0 + int(k / per) * rowh), Vector2(sz, sz)); var h := _hot(q); var carrying: bool = drag.has("id") and mouse.distance_to(press) > 5.0
		var is_src: bool = drag.get("from", [])  == [i, k]
		Kit.tile(self, q, pw.slots[k], h and (carrying or pw.slots[k] != ""), 0.3 if is_src and carrying else 1.0); areas.append([q, "slot", [i, k]])
		if pw.slots[k] == "": Kit.text(self, q.position + Vector2(sz * 0.5, sz * 0.5 + 6), str(k + 1), 15, Color(1, 1, 1, 0.16), "bold", 1)
		elif h and drag.is_empty(): tip = {"id": pw.slots[k]}
	# piano roll
	var ry := y0 + sz + 14
	if rows == 1:
		for g in roll:
			var c: Color = [Kit.SUN, Kit.HOT, Kit.ICE, Color("8dff9a")][g]; var lo := 99; var hi := -1
			for t in pv[g].trace: lo = mini(lo, t[0]); hi = maxi(hi, t[0])
			var cx := func(s: int) -> float: return r.position.x + 22 + s * (sz + 7) + sz * 0.5
			if hi >= 0: draw_line(Vector2(cx.call(lo), ry + g * 11), Vector2(cx.call(hi), ry + g * 11), Color(c, 0.35), 2.0)
			for t in pv[g].trace:
				var pos := Vector2(cx.call(t[0]), ry + g * 11)
				if t[1] == 0: draw_circle(pos, 4.5, c)
				else: draw_circle(pos, 5.5, c); draw_circle(pos, 3.0, Kit.INK)
	# footer numbers
	var dmg := 0.0; var tm := 0.0; var mana := 0.0; var fy := r.end.y - 16
	for g in pv: dmg += g.dmg; mana += g.mana; tm += maxf(g.delay, g.get("rech", 0.0))
	if pv.is_empty(): Kit.text(self, Vector2(r.position.x + 24, fy), "No modules. This power does nothing yet.", 16, Color("ff9a9a")); return
	tm = maxf(tm, 0.02); var up := clampf(pot.regen * tm / maxf(mana, 0.01), 0.0, 1.0)
	Kit.text(self, Vector2(r.position.x + 24, fy), "%d cast%s per cycle" % [pv.size(), "" if pv.size() == 1 else "s"], 15, Kit.DIM); Kit.text(self, Vector2(r.position.x + 170, fy), "~%d damage per cycle" % int(dmg), 15, Color.WHITE, "bold"); Kit.text(self, Vector2(r.position.x + 370, fy), "~%d DPS burst" % int(dmg / tm), 15, Kit.SUN, "bold")
	Kit.text(self, Vector2(r.position.x + 520, fy), "%d mana per cycle%s" % [int(mana), "" if up >= 1.0 else ", sustains %d%%" % int(up * 100)], 15, Kit.DIM if up > 0.6 else Color("ff9a5c"))
	if roll > 0 and rows == 1:
		var lx := r.end.x - 300.0; var ly := fy - 26.0
		draw_circle(Vector2(lx, ly - 5), 4.5, Kit.SUN); Kit.text(self, Vector2(lx + 11, ly), "fires together", 13, Kit.DIM)
		draw_circle(Vector2(lx + 128, ly - 5), 5.5, Kit.SUN); draw_circle(Vector2(lx + 128, ly - 5), 3.0, Kit.INK); Kit.text(self, Vector2(lx + 140, ly), "carried by a trigger", 13, Kit.DIM)

func _shelf(r: Rect2) -> void:
	Kit.box(self, r, Color(0.09, 0.07, 0.17, 0.95), Color(1, 1, 1, 0.12), 2, 14); areas.append([r, "shelf", 0])
	var names := ["ALL", "SHOTS", "MODS", "MULTI", "LOGIC", "PASSIVE"]; var x := r.position.x + 16
	for k in 6:
		var w := Kit.width(names[k], 14, "bold") + 18; var q := Rect2(x, r.position.y + 14, w, 28); var on := filter == k - 1
		Kit.box(self, q, (Kit.HOT if k == 0 else Mods.TYPE_COLOR[k - 1]).darkened(0.0 if on else 0.65), Color(1, 1, 1, 0.9 if _hot(q) else 0.0), 1, 7); Kit.text(self, Vector2(x + w * 0.5, r.position.y + 33), names[k], 14, Color.WHITE if not on else Kit.INK, "bold", 1); areas.append([q, "filter", k - 1]); x += w + 6
	var ids := _sorted(); var potsh := 176.0; var grid := Rect2(r.position + Vector2(16, 54), Vector2(r.size.x - 32, r.size.y - 54 - potsh - 60)); var sz := 56.0; var per := maxi(int((grid.size.x + 7) / (sz + 7)), 1)
	var maxs := maxf(ceili(ids.size() / float(per)) * (sz + 9) - grid.size.y, 0.0); scroll = clampf(scroll, 0, maxs)
	for k in ids.size():
		var q := Rect2(grid.position + Vector2((k % per) * (sz + 7), int(k / per) * (sz + 9) - scroll), Vector2(sz, sz))
		if q.position.y < grid.position.y - 8 or q.end.y > grid.end.y + 10: continue
		var h := _hot(q) and drag.is_empty()
		Kit.tile(self, q, ids[k], h); areas.append([q, "inv", ids[k]])
		if Game.inv[ids[k]] > 1: Kit.box(self, Rect2(q.end - Vector2(24, 20), Vector2(24, 18)), Kit.INK, Color(0, 0, 0, 0), 0, 6); Kit.text(self, q.end - Vector2(12, 6), "x%d" % Game.inv[ids[k]], 13, Color.WHITE, "bold", 1)
		if h: tip = {"id": ids[k]}
	if ids.is_empty(): Kit.text(self, grid.position + Vector2(8, 34), "Nothing here. Monsters drop what they carry.", 16, Kit.DIM)
	if maxs > 0.0: draw_rect(Rect2(r.end.x - 9, grid.position.y + scroll / maxs * (grid.size.y - 40), 4, 40), Color(1, 1, 1, 0.35))
	var py := grid.end.y + 24
	Kit.text(self, Vector2(r.position.x + 18, py), "SPARE POTENTIALS", 17, Color.WHITE, "head"); Kit.text(self, Vector2(r.position.x + 200, py - 1), "drag onto a power to swap its core", 13, Kit.DIM)
	var pw := (r.size.x - 32 - 5 * 7) / 6.0
	for k in mini(Game.pots.size(), 12):
		var q := Rect2(Vector2(r.position.x + 16 + (k % 6) * (pw + 7), py + 12 + int(k / 6) * 74), Vector2(pw, 67)); var p: Dictionary = Game.pots[k]; var h := _hot(q) and drag.is_empty()
		Kit.box(self, q, Color("1d1540"), Mods.RARITY_COLOR[p.rar] if not h else Color.WHITE, 2, 10); draw_texture_rect(Icons.tex("pot"), Rect2(q.position + Vector2(pw * 0.5 - 17, 5), Vector2(34, 34)), false, Mods.RARITY_COLOR[p.rar].lightened(0.4)); Kit.text(self, q.position + Vector2(pw * 0.5, 57), "%d slots" % p.cap, 13, Color.WHITE, "bold", 1); areas.append([q, "pot", k])
		if h: tip = {"pot": p}
	var sq := Rect2(r.position.x + 16, r.end.y - 52, r.size.x - 32, 38); var sh := _hot(sq)
	Kit.box(self, sq, Color(0.35, 0.10, 0.16, 0.9) if sh and not drag.is_empty() else Color(0.18, 0.08, 0.13, 0.9), Color(Kit.HOT, 0.9 if sh else 0.35), 2, 9); areas.append([sq, "scrap", 0])
	var v := 0
	if not drag.is_empty(): v = int(Game.price(drag.id) * 0.3) if drag.has("id") else int(Game.pot_price(drag.pot) * 0.3)
	Kit.text(self, sq.position + Vector2(sq.size.x * 0.5, 25), "Drop to scrap for %d coins" % v if v > 0 else "Scrap here: drag a module, or click to sell extra copies beyond 2", 14, Color.WHITE if v > 0 else Kit.DIM, "bold", 1)

func _tooltip(S: Vector2) -> void:
	var w := 330.0; var lines := []; var title := ""; var col := Color.WHITE; var sub := ""; var desc := ""
	if tip.has("id"):
		var m := Mods.get_mod(tip.id); title = m.name; col = Mods.RARITY_COLOR[m.rar]; sub = "%s  %s" % [Mods.RARITY_NAME[m.rar], Mods.TYPE_NAME[m.type]]; desc = m.desc
		if m.type != Mods.T.PASSIVE: lines.append(["Mana", str(m.mana) if m.mana >= 0 else "+%d" % -m.mana])
		if m.type == Mods.T.PROJ:
			if m.d > 0: lines.append(["Damage", ("%d x %d" % [m.n, m.d]) if m.n > 1 else str(int(m.d))])
			if m.x > 0: lines.append(["Blast", "%d in %.1f m" % [int(m.xd), m.x]])
			if m.e != 0: for b in Mods.ELEM_NAME: if m.e & b: lines.append(["Element", Mods.ELEM_NAME[b]])
			if m.b > 0 and m.b < 90: lines.append(["Bounces", str(m.b)])
			if m.p > 0 and m.p < 90: lines.append(["Pierces", str(m.p)])
		if absf(m.cd) > 0.001: lines.append(["Cast delay", "%+.2f s" % m.cd])
		if absf(m.rt) > 0.001: lines.append(["Recharge", "%+.2f s" % m.rt])
		lines.append(["Scrap value", str(int(Game.price(tip.id) * 0.3))])
	else:
		var p: Dictionary = tip.pot; title = p.name; col = Mods.RARITY_COLOR[p.rar]; sub = Mods.RARITY_NAME[p.rar] + "  POTENTIAL"
		desc = "Shuffles its modules: they fire in random order." if p.shuffle else "Fires its modules in order."
		lines = [["Slots", str(p.cap)], ["Casts at once", str(p.casts)], ["Cast delay", "%.2f s" % p.delay], ["Recharge", "%.2f s" % p.rech], ["Mana", str(p.mana)], ["Mana regen", "%d/s" % p.regen], ["Spread", "%+.1f" % p.spread]]
		if p.always != "": lines.append(["Always casts", Mods.get_mod(p.always).name])
		if not p.affix.is_empty(): lines.append(["Bonus", p.affix.t])
	var dh := Kit.font().get_multiline_string_size(desc, HORIZONTAL_ALIGNMENT_LEFT, w - 32, 16).y; var h := 76 + dh + lines.size() * 22 + 14
	var o := mouse + Vector2(22, 14); if o.x + w > S.x - 10: o.x = mouse.x - w - 18
	o.y = clampf(o.y, 10, S.y - h - 10)
	Kit.box(self, Rect2(o, Vector2(w, h)), Color(0.05, 0.04, 0.10, 0.98), col, 2, 12); Kit.text(self, o + Vector2(16, 32), title, 21, col, "bold"); Kit.text(self, o + Vector2(16, 52), sub, 12, Kit.DIM, "bold"); Kit.wrap(self, o + Vector2(16, 78), desc, w - 32, 16, Color(1, 1, 1, 0.92))
	var y := o.y + 78 + dh + 6
	for l in lines: Kit.text(self, Vector2(o.x + 16, y), l[0], 15, Kit.DIM); Kit.text(self, Vector2(o.x + w - 16, y), l[1], 15, Color.WHITE, "bold", 2); y += 22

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
		else: Game.toast("No empty slots", Color("ff7a7a")); Sfx.play("deny", -8.0)
	else: unequip(drag.from)
	drag = {}; Game.touch()

func place(id: String, from: Array, to: Array) -> void:
	var b: Power = Game.powers[to[0]]; var old: String = b.slots[to[1]]
	if from == to: return
	if from.is_empty():
		if not Game.remove_mod(id): return
		if old != "": Game.add_mod(old, 1, true)
	else: Game.powers[from[0]].slots[from[1]] = old; Game.powers[from[0]].reset()
	b.slots[to[1]] = id; b.reset(); Sfx.play("slot", -4.0)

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
	if g > 0: Game.gold += g; Game.toast("Scrapped extras for %d coins" % g, Kit.SUN, "coin"); Sfx.play("buy", -4.0); Game.touch()
