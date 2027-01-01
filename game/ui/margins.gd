class_name Margins
## The Margins, a stop of the museum: everything people have told you so far, over all your runs, with a torn gap for what you have not heard yet, see Story.
## Who it was on the left, their page on the right.
static var _by_whom := {}       # who -> their scenes
static var _have := {}          # who -> how many of them you have heard
static var _when := -1          # how many you had heard altogether when that was counted

static func speaker(id: String) -> String: return Story.SCENES[id].say[0][0]
static func of(w: String) -> Array:
	if _by_whom.is_empty(): for k in Story.SCENES: _by_whom.get_or_add(speaker(k), []).append(k)
	return _by_whom.get(w, [])
static func have(w: String) -> int:
	if _when != Story.got.size(): _when = Story.got.size(); _have.clear()
	if not _have.has(w): _have[w] = of(w).filter(func(k): return Story.got.has(k)).size()
	return _have[w]
static func met() -> Array: return Story.order().filter(func(w): return have(w) > 0)      # nobody is on a list before you have heard of them
static func begin(who: String) -> String: Story.wake(); _when = -1; var l := met(); return who if who in l else (l[0] if not l.is_empty() else "")

static func draw(m: MuseumUi, left: Rect2, r: Rect2) -> void:
	Kit.box(m, left, Color(Kit.PANEL, 0.96), Color(0, 0, 0, 0), 0, 14); _names(m, left.grow_individual(-20, -18, -20, -18)); _paper(m, r)

static func _names(m: MuseumUi, r: Rect2) -> void:
	var l := met(); var y: float = m._head(r.position.x, r.position.y, Loc.f("{0} of {1} pieces of the story", [Story.got.size(), Story.SCENES.size()]), r.size.x) + 5.0
	var step := minf((r.end.y - y + 5.0) / maxf(l.size(), 1.0), 41.0); var h := step - 5.0; var fs := 17 if h > 30.0 else 15
	for k in l:
		var q := Rect2(r.position.x, y, r.size.x, h); y += step; var on: bool = m.pick.tale == k; var c: Color = Story.WHO[k].c; var v := m.hot("w" + k, q, m._go.bind("tale", k)); var n := of(k).size()
		Kit.box(m, q, Kit.q(Color("241a52").lerp(c.darkened(0.6), maxf(v, 0.6 if on else 0.0))), Kit.q(Color.WHITE if on else Color(c, 0.2 + 0.8 * v)), 3 if on else 2, mini(10, int(h * 0.3)))
		Kit.text(m, Vector2(q.position.x + 16, q.get_center().y + 6), Loc.t(Story.WHO[k].n), fs, Color.WHITE, "bold", 0, r.size.x - 100.0); Kit.text(m, Vector2(q.end.x - 14, q.get_center().y + 6), "%d/%d" % [have(k), n], fs - 1, Kit.MINT if have(k) == n else c.lightened(0.35), "num", 2)

static func _paper(m: MuseumUi, r: Rect2) -> void:
	Kit.box(m, r, Color("fbf6ea"), Color(0, 0, 0, 0), 0, 10); var ink := Color("2a2430"); var who: String = m.pick.tale
	if who == "": m.smax = 0.0; Kit.wrap(m, r.position + Vector2(40, 56), Loc.t("Nobody has told you anything yet. Go out and meet somebody, and it will be written down here."), r.size.x - 80.0, 19, Color(ink, 0.7)); return
	var col: Color = (Story.WHO[who].c as Color).darkened(0.45); Kit.text(m, r.position + Vector2(30, 34), Loc.t(Story.WHO[who].hint), 17, col, "bold", 0, r.size.x - 60)
	var top := r.position.y + 54.0; var bottom := r.end.y - 8.0; var y := top - m.scroll; var part := ""; var tall := 0.0; var room := r.size.x - 120.0
	for id in of(who):
		var s: Dictionary = Story.SCENES[id]; var on := Story.got.has(id); var ls := []; var h := 20.0
		if s.at != part:
			part = s.at; if _seen(y, 30.0, top, bottom): Kit.text(m, Vector2(r.position.x + 30, y + 22), Loc.t(Story.PLACE.get(part, part)), 14, Color(ink, 0.55), "bold")
			y += 32.0; tall += 32.0
		if on: for l in s.say: ls.append_array(Kit.lines(Loc.t(l[1]), room, 19, "bold"))
		h += maxf(ls.size() * 27.0, 27.0)
		if _seen(y, h, top, bottom):
			var q := Rect2(r.position.x + 30, y, r.size.x - 60, h - 8.0)
			if on: Kit.box(m, q, Color(col, 0.10), Color(0, 0, 0, 0), 0, 6); m.draw_rect(Rect2(q.position, Vector2(4, q.size.y)), col); for i in ls.size(): Kit.text(m, q.position + Vector2(22, 25 + i * 27), ls[i], 19, ink, "bold")
			else: _torn(m, q, id)
		y += h; tall += h
	m.smax = maxf(tall - (bottom - top) + 16.0, 0.0); m.scroll = minf(m.scroll, m.smax)
	if m.smax > 0.0: var bh := (bottom - top - 4.0); m.draw_rect(Rect2(r.end.x - 12, top, 5, bh), Color(ink, 0.12)); m.draw_rect(Rect2(r.end.x - 12, top + bh * m.scroll / (tall + 16.0), 5, bh * (bottom - top) / (tall + 16.0)), Color(ink, 0.45))

static func _seen(y: float, h: float, a: float, b: float) -> bool: return y >= a - 2.0 and y + h <= b + 6.0      # nothing hangs over the edge of the paper
static func _torn(m: MuseumUi, q: Rect2, id: String) -> void:
	## A strip that is missing: its edges, and nothing between them.
	var rng := RandomNumberGenerator.new(); rng.seed = hash(id); var up := PackedVector2Array(); var lo := PackedVector2Array(); var n := int(q.size.x / 16.0)
	for i in n + 1: var px := q.position.x + q.size.x * i / n; up.append(Vector2(px, q.position.y + rng.randf_range(1, 7))); lo.append(Vector2(px, q.end.y - rng.randf_range(1, 7)))
	var all := up.duplicate(); lo.reverse(); all.append_array(lo); m.draw_colored_polygon(all, Color("cfc6b2")); m.draw_polyline(up, Color("a89c84"), 1.5, true)
