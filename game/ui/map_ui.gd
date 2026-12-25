class_name MapUi
extends Scr
## World map, boss line and metro travel.
var travel := false
var tex: Texture2D:
	get: return World.I.picture

# ------------------------------------------------------------------ looking closer
const MOST := 7.0
var zoom := 1.0                # how many times bigger than the whole map
var goal := 1.0                # and where that is going
var tl := Vector2.ZERO         # the corner that is showing, 0..1
var hold := Vector2.ZERO       # the point that stays where it is while zooming, 0..1
var area := Rect2()            # where on the screen the map is
var drag := false
var page := 0                  # the hidden place that is showing

static func _seals(boss: String) -> String:
	## What a boss asks for further up, so you can choose the ones your build likes.
	if Game.bosses_down.has(boss): return ""
	var out := ""; var had := {}
	for k in Floors.seals(boss): if not had.has(k): had[k] = true; out += "\n" + Loc.t(Floors.SEALS[k][0]) + ": " + Loc.t(Floors.SEALS[k][1])
	return out

func open(t: bool) -> void: travel = t; _whole(); show_up()
func _whole() -> void: zoom = 1.0; goal = 1.0; tl = Vector2.ZERO; drag = false
func _uv(q: Vector2) -> Vector2: return tl + (q - area.position) / (area.size.x * zoom)
func _on(uv: Vector2) -> Vector2: return area.position + (uv - tl) * area.size.x * zoom
func _here() -> Vector2:
	var p := Game.player.global_position; var r := Geo.where(p); return (Vector2(p.x, p.z) - (Geo.REALMS[r].c if r > 0 else Vector2.ZERO)) / (2.0 * (Geo.RHALF if r > 0 else Geo.HALF)) + Vector2.ONE * 0.5
func closer(by: float, uv := Vector2.INF) -> void:
	## uv: the place that should not move. Without it, that is you, or the middle once you are out of the picture.
	if uv == Vector2.INF: uv = _here() if area.has_point(_on(_here())) else _uv(area.get_center())
	hold = uv; goal = clampf(goal * by, 1.0, MOST)
func _process(d: float) -> void:
	if visible and absf(goal - zoom) > 0.001 and area.size.x > 0.0:
		var at := _on(hold); zoom = lerpf(zoom, goal, 1.0 - exp(-d * 14.0)); if absf(goal - zoom) < 0.005: zoom = goal
		tl = hold - (at - area.position) / (area.size.x * zoom); _keep()
	super(d); if drag: mouse_default_cursor_shape = CURSOR_DRAG
func _keep() -> void: tl = tl.clamp(Vector2.ZERO, Vector2.ONE * (1.0 - 1.0 / zoom))
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:      # beside the map it is about you
		var f: float = e.factor if e.factor > 0.0 else 1.0; closer(pow(1.25 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8, f), _uv(e.position) if area.has_point(e.position) else Vector2.INF); accept_event(); return
	if e is InputEventMagnifyGesture: closer(e.factor, _uv(e.position) if area.has_point(e.position) else Vector2.INF); accept_event(); return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT: drag = e.pressed and zoom > 1.0 and area.has_point(e.position) and not hots.any(func(a): return a[0].has_point(e.position) and a[2].is_valid())
	elif e is InputEventMouseMotion and drag: tl -= (e.position - mouse) / (area.size.x * zoom); goal = zoom; _keep()
	super(e)
func _unhandled_key_input(e: InputEvent) -> void:
	if is_visible_in_tree() and e.pressed:
		var by: float = {KEY_EQUAL: 1.4, KEY_KP_ADD: 1.4, KEY_PAGEUP: 1.4, KEY_MINUS: 1.0 / 1.4, KEY_KP_SUBTRACT: 1.0 / 1.4, KEY_PAGEDOWN: 1.0 / 1.4, KEY_HOME: 0.001}.get(e.physical_keycode, 0.0)
		if by > 0.0: closer(by); get_viewport().set_input_as_handled(); return
	super(e)

func _sheet(t: Texture2D, tint: Color) -> void: var s := t.get_size(); draw_texture_rect_region(t, area, Rect2(tl * s, s / zoom), tint)
func _clouds(r: int) -> void: if not Game.practice: _sheet(Game.fog.tex(r), Color.WHITE)      # over what nobody has been near
func _seen(q: Vector2, by := 4.0) -> bool: return area.grow(by).has_point(q)
func _cut(line: PackedVector2Array) -> Array:      # what of a line is on the map
	return [line] if zoom == 1.0 else Geometry2D.intersect_polyline_with_polygon(line, PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]))
func _knobs() -> void:
	## Bigger, smaller, and how big it is.
	var x := area.end.x - 46.0; var y := area.position.y + 12.0
	for k in [["zin", "+", 1.5, goal < MOST], ["zout", "-", 1.0 / 1.5, goal > 1.0]]:
		var r := Rect2(x, y, 34, 34); var h := hot(k[0], r, closer.bind(k[2]) if k[3] else Callable()); Kit.box(self, r.grow(h * 2.0 if k[3] else 0.0), Color(1, 1, 1, 0.94 if k[3] else 0.45), Color(0, 0, 0, 0), 0, 8); var c := r.get_center(); draw_line(c - Vector2(8, 0), c + Vector2(8, 0), Kit.INK, 4.0); if k[1] == "+": draw_line(c - Vector2(0, 8), c + Vector2(0, 8), Kit.INK, 4.0)
		y += 40.0
	if zoom > 1.01: Kit.box(self, Rect2(x - 8, y, 50, 24), Color(Kit.INK, 0.85), Color(0, 0, 0, 0), 0, 7); Kit.text(self, Vector2(x + 17, y + 17), "x%.1f" % zoom, 15, Color.WHITE, "num", 1)
func _foot(S: Vector2) -> void: Kit.keys(self, Vector2(S.x - 36, S.y - 44), [[Loc.t("Wheel"), Loc.t("Zoom")], ["LMB", Loc.t("Drag the map")], [Game.key_name("map"), Loc.t("Close")]], 1.0, 2)

func close() -> void: visible = false

func _ride(d: Dictionary) -> void:
	if Game.boss and Game.boss.position.distance_to(Game.player.position) < 90: Game.toast(Loc.t("Not during a boss fight"), Kit.RED); return
	var at := {}; var bd := 1e9
	for n in Game.poi.nodes.values(): if n.d.t == "station" and n.d.p.distance_to(Game.player.global_position) < bd: bd = n.d.p.distance_to(Game.player.global_position); at = n.d
	if at == d: Game.toast(Loc.t("You are already here"), Kit.SUN); return
	Game.ui.open_ride(at, d)

func _hidden(r: int) -> void:
	## A hidden place has a page of its own, and only while you are in it.
	hots.clear(); var S := size; draw_rect(Rect2(Vector2.ZERO, S), Color(Kit.INK, 0.92 * rise())); var pw := clampf(S.x * 0.30, 380.0, 470.0); var m := minf(S.y - 80.0, S.x - pw - 100.0); var o := Vector2(40, (S.y - m) * 0.5); var b: int = Geo.REALMS[r].b; var col: Color = Geo.BIOME_COLOR[b]
	Kit.box(self, Rect2(o - Vector2(6, 6), Vector2(m + 12, m + 12)), col, Color(0, 0, 0, 0), 0, 16); area = Rect2(o, Vector2(m, m)); _sheet(Realms.I.tex[r], Color.WHITE); _clouds(r)
	var w2 := func(p: Vector3) -> Vector2: return _on((Vector2(p.x, p.z) - Geo.REALMS[r].c + Vector2.ONE * Geo.RHALF) / (Geo.RHALF * 2.0))
	var a: Dictionary = Geo.hidden(r); var dn: bool = Game.bosses_down.has(a.boss)
	for id in Game.poi.nodes:
		var d: Dictionary = Game.poi.nodes[id].d; if Geo.where(d.p) != r: continue
		var q: Vector2 = w2.call(d.p); if not _seen(q): continue
		match d.t:
			"exit": Kit.stop(self, q, 9.0, Color("4dffd2"), 1.0); Kit.text(self, q + Vector2(0, 26), Loc.t("Way out"), 15, Color.WHITE, "bold", 1, 0.0, 5)
			"beacon": Kit.boss(self, q, d.boss, 1.1)
			"gacha": if Game.fog.knows(d.p): draw_circle(q, 7, Kit.INK, true, -1, true); draw_circle(q, 5, Color("ff8ac0"), true, -1, true)
			"chest": if not Game.poi.opened.has(id) and (Game.found.has(str(id)) or Vector2(d.p.x - Game.player.global_position.x, d.p.z - Game.player.global_position.z).length() < 75.0): draw_circle(q, 6, Kit.INK, true, -1, true); draw_circle(q, 4, Color("ffe07a"), true, -1, true)
	var hot_c := Enemies.I.hot_camps()
	for c in Enemies.I.camps: if (hot_c.has(c.id) or Game.found.has(str(c.id))) and Geo.where(c.p + Vector3.UP) == r: var q: Vector2 = w2.call(c.p); if _seen(q): _glyph(q, "camp", 1.0)
	if r == 3: for v in Realms.I.vents.filter(func(u): return _seen(w2.call(u)) and Game.fog.known(3, u.x, u.z)): var q: Vector2 = w2.call(v); draw_circle(q, 7, Color("8fe8ff", 0.35), true, -1, true); draw_circle(q, 4, Color("d8fbff"), true, -1, true)
	for q in Game.puppets.values(): if Geo.where(q.global_position) == r: _mate(w2.call(q.global_position), q)
	for f in Game.marks: if Geo.where(Game.marks[f].p) == r: _ping(w2.call(Game.marks[f].p))
	_me(w2.call(Game.player.global_position))
	var x := o.x + m + 52; var y := o.y + 44.0; var bw := S.x - x - 36.0; Kit.text(self, Vector2(x, y), Loc.t(Geo.BIOME_NAME[b]), 46, Color.WHITE, "head", 0, bw); y += 32
	Kit.text(self, Vector2(x, y), Loc.f("Level {0}", [Floors.lv(b) + 1]) + "   " + Loc.t(Geo.BIOME_SUB[b]), 17, col.lightened(0.35), "bold", 0, bw); y += 44
	Kit.boss(self, Vector2(x + 13, y), a.boss, 0.93); Kit.text(self, Vector2(x + 40, y + 1), Loc.t(Geo.BOSS_NAME[a.boss]), 20, Color.WHITE, "bold", 0, bw - 42); Kit.text(self, Vector2(x + 40, y + 18), Loc.t("Defeated") if dn else Loc.t(Geo.BOSS_SUB[a.boss]), 14, Kit.SUN if dn else Kit.DIM, "body", 0, bw - 42); y += 56
	var wk: String = Weather.I.kind[b]; var wd: Dictionary = Weather.K[wk]; draw_circle(Vector2(x + 13, y), 15, Color("2a2440"), true, -1, true); draw_texture_rect(Icons.tex("w_" + wk), Rect2(x + 3, y - 10, 20, 20), false); Kit.text(self, Vector2(x + 40, y + 6), Loc.t(wd.n), 20, wd.c.lightened(0.3), "bold", 0, bw - 42); y += 38
	y += Kit.wrap(self, Vector2(x, y), Loc.t(wd.d), bw, 16, Color(1, 1, 1, 0.85)) + 24; Kit.wrap(self, Vector2(x, y), Loc.t(Realms.HINT[r]), bw, 16, Kit.SUN)
	_knobs(); _foot(S)

func _mate(v: Vector2, q: Puppet) -> void:
	## A friend, faded once they have not been heard of for a while.
	if not _seen(v): return
	var a := 1.0 if q.age < 3.0 else 0.4; draw_circle(v, 9, Color(Kit.INK, a), true, -1, true); draw_circle(v, 6.5, Color(Game.HERO_COLORS[q.color % Game.HERO_COLORS.size()], a), true, -1, true)
	Kit.text(self, v + Vector2(0, -14), q.pname + ("" if a == 1.0 else "  " + Loc.f("{0} s ago", [int(q.age)])), 14, Color(1, 1, 1, maxf(a, 0.7)), "bold", 1, 0.0, 5)

func _ping(v: Vector2) -> void:
	if _seen(v): draw_arc(v, 10.0 + 8.0 * fmod(age, 1.0), 0, TAU, 24, Color(Kit.SUN, 1.0 - fmod(age, 1.0)), 4.0, true); Kit.diamond(self, v, 9.0, Kit.INK); Kit.diamond(self, v, 6.0, Kit.SUN)

func _me(c: Vector2) -> void:
	if not _seen(c): return
	var f := Vector2.UP.rotated(-Game.player.yaw); var s := f.orthogonal(); draw_circle(c, 20 + sin(age * 5) * 4, Color(1, 1, 1, 0.3), true, -1, true); draw_colored_polygon(PackedVector2Array([c + f * 21, c - f * 14 + s * 14, c - f * 7, c - f * 14 - s * 14]), Kit.INK); draw_colored_polygon(PackedVector2Array([c + f * 15, c - f * 9 + s * 9, c - f * 4, c - f * 9 - s * 9]), Color.WHITE)

func _draw() -> void:
	var hid := Geo.where(Game.player.global_position) if Game.player else 0
	if hid != page: page = hid; _whole()
	if hid > 0: _hidden(hid); return
	hots.clear(); var S := size; var e := rise(); draw_rect(Rect2(Vector2.ZERO, S), Color(Kit.INK, 0.90 * e))
	var pw := clampf(S.x * 0.30, 380.0, 470.0); var m := minf(S.y - 80.0, S.x - pw - 100.0); var o := Vector2(40, (S.y - m) * 0.5)
	Kit.box(self, Rect2(o - Vector2(6, 6), Vector2(m + 12, m + 12)), Color.WHITE, Color(0, 0, 0, 0), 0, 16); area = Rect2(o, Vector2(m, m)); _sheet(tex, Color(0.93, 0.93, 0.97))
	var w2 := func(p: Vector3) -> Vector2: return _on((Vector2(p.x, p.z) + Vector2.ONE * Geo.HALF) / (Geo.HALF * 2.0))
	var tip := {}; var pl := Game.player; var here := pl.global_position; var nxt := Game.next_boss()
	# metro lines join the towns, spurs run out to the arenas
	var st := {}
	for id in Game.poi.nodes: var d: Dictionary = Game.poi.nodes[id].d; if d.t == "station": st[d.n] = w2.call(d.p)
	var link := func(a: String, b: String, c: Color) -> void:
		if not st.has(a) or not st.has(b): return
		var p: Vector2 = st[a]; var q: Vector2 = st[b]; var d := q - p; var k := minf(absf(d.x), absf(d.y)); var mid := p + Vector2(signf(d.x) * k, signf(d.y) * k); if absf(d.x) > absf(d.y): mid = p + Vector2(d.x - signf(d.x) * k, 0)
		else: mid = p + Vector2(0, d.y - signf(d.y) * k)
		for line in _cut(PackedVector2Array([p, mid, q])): Kit.track(self, line, Color(Kit.INK, 0.85), 9.0); Kit.track(self, line, c, 5.0)
	for i in Geo.TOWNS.size() - 1: link.call(Geo.TOWNS[i].n, Geo.TOWNS[i + 1].n, Kit.SUN)          # one line, by level
	link.call(Geo.TOWNS[-1].n, "City Plaza", Kit.HOT); link.call("City Plaza", "North Terminal", Kit.HOT)
	for a in Geo.ARENAS: if a.boss != "algorithm": link.call(Geo.town(a.b).n, Geo.BOSS_NAME[a.boss] + " Outskirts", Kit.ICE)
	_clouds(0); var fog := Game.fog
	if not nxt.is_empty() and not travel:      # a suggestion, not an order
		var a: Vector2 = w2.call(here); var b: Vector2 = w2.call(Vector3(nxt.p.x, 0, nxt.p.y)); for l in _cut(PackedVector2Array([a, b])): draw_dashed_line(l[0], l[-1], Color(Kit.INK, 0.8), 6.0, 13.0); draw_dashed_line(l[0], l[-1], Color.WHITE, 2.6, 13.0)
	var g: Vector3 = Geo.REALMS[2].gate; var hole: Vector2 = w2.call(g)      # a hole of that size is hard to miss once you come near, whatever may be down there
	if _seen(hole) and fog.known(0, g.x, g.z): var pr := maxf(Geo.PIT / (Geo.HALF * 2.0) * m * zoom, 7.0); draw_circle(hole, pr + 3.0, Color("ff8a3d"), true, -1, true); draw_circle(hole, pr, Color("120a10"), true, -1, true); hot("pit", Rect2(hole - Vector2.ONE * (pr + 3), Vector2.ONE * (pr + 3) * 2.0)); if hover == "pit": tip = {"p": hole, "t": Loc.t("Old mine"), "s": Loc.t("Out of order for years. It goes down a long way.")}
	tip = _places(w2, here, tip)
	for id in Game.poi.stock:
		var q: Vector2 = w2.call(Game.poi.stock[id].d.p) + Vector2(-19, 0); if not _seen(q) or not fog.knows(Game.poi.stock[id].d.p): continue
		var h := hot("s%d" % id, Rect2(q - Vector2(12, 12), Vector2(24, 24))); Kit.box(self, Rect2(q - Vector2(10, 10), Vector2(20, 20)).grow(h * 3), Color("ff8ac0"), Kit.INK, 3, 6); draw_texture_rect(Icons.tex("coin"), Rect2(q - Vector2(6, 6), Vector2(12, 12)), false)
		if hover == "s%d" % id: tip = {"p": q, "t": Loc.t(Game.poi.stock[id].d.n), "s": Loc.t("Shop")}
	for id in Game.poi.nodes:
		var d: Dictionary = Game.poi.nodes[id].d; var q: Vector2 = w2.call(d.p); if Geo.where(d.p) > 0 or not _seen(q): continue
		if d.t == "station":
			var pal := Game.ride_with(id) if not Game.stations.has(d.n) else ""; var known: bool = Game.stations.has(d.n) or pal != ""; if not known and not fog.known(0, d.p.x, d.p.z): continue
			var h := hot("t%d" % id, Rect2(q - Vector2(14, 14), Vector2(28, 28)), _ride.bind(d) if known and travel else Callable()); var pulse := (0.5 + 0.5 * sin(age * 5.0)) * 4.0 if known and travel else 0.0
			if pulse > 0.0: draw_circle(q, 13 + pulse, Color(Kit.ICE, 0.35), true, -1, true)
			Kit.stop(self, q, (8.5 if known else 6.0) + h * 4, Kit.ICE if known else Color("8b87a0"), 1.0 if known else 0.0)
			if hover == "t%d" % id: tip = {"p": q, "t": Pois.place(d.n), "s": Loc.f("{0} is there: ride to them", [pal]) if pal != "" and travel else (Loc.t("Click to ride") if travel else Loc.t("Ride from any metro station")) if known else Loc.t("Visit this station once to unlock it")}
		elif d.t == "beacon" and (d.boss == nxt.get("boss", "") or Game.bosses_down.has(d.boss) or fog.known(0, d.p.x, d.p.z)):      # the next one is where you are asked to go
			var h := hot("b" + d.boss, Rect2(q - Vector2(16, 16), Vector2(32, 32))); Kit.boss(self, q, d.boss, 1.0 + h * 0.2)
			if hover == "b" + d.boss: tip = {"p": q, "t": Loc.t(Geo.BOSS_NAME[d.boss]), "s": Loc.t("Defeated") if Game.bosses_down.has(d.boss) else ((Loc.t("Wakes when all the others have fallen") if Floors.n <= 1 else Loc.f("Wakes after {0} bosses", [Floors.OPEN])) if Game.boss_locked(d.boss) else Loc.t(Geo.BOSS_SUB[d.boss])) + _seals(d.boss)}
	var put: Array[Rect2] = []
	for i in Geo.MAIN:
		var city: bool = i == Geo.B.CITY; var c: Vector2 = Geo.CITY if city else Geo.town(i).p; var q: Vector2 = w2.call(Vector3(c.x, 0, c.y)) + Vector2(0, 34 if not city else 56); if not _seen(q) or not fog.known(0, c.x, c.y): continue
		var t := Loc.t(Geo.BIOME_NAME[i]); var n := str(Floors.lv(i) + 1); var w := Kit.width(t, 15, "bold") + 44; q.x = clampf(q.x, o.x + w * 0.5 + 4, o.x + m - w * 0.5 - 4)
		var box := Rect2(q.x - w * 0.5, q.y - 13, w, 26); if put.any(func(z): return z.intersects(box)): q.y -= 68.0; box.position.y -= 68.0      # above the station instead
		put.append(box)
		Kit.box(self, Rect2(q.x - w * 0.5, q.y - 13, w, 26), Color(1, 1, 1, 0.94), Color(0, 0, 0, 0), 0, 8); Kit.box(self, Rect2(q.x - w * 0.5 + 3, q.y - 10, 24, 20), Geo.BIOME_COLOR[i].darkened(0.42), Color(0, 0, 0, 0), 0, 6); Kit.text(self, Vector2(q.x - w * 0.5 + 15, q.y + 5), n, 14, Color.WHITE, "num", 1); Kit.text(self, q + Vector2(13, 5), t, 15, Kit.INK, "bold", 1)
		var wk: String = Weather.I.kind[i]; var wd: Dictionary = Weather.K[wk]; var wc := Vector2(q.x + w * 0.5 + 8, q.y); draw_circle(wc, 14, Kit.INK, true, -1, true); draw_texture_rect(Icons.tex("w_" + wk), Rect2(wc - Vector2(9, 9), Vector2(18, 18)), false)
		if hot("bio%d" % i, Rect2(q.x - w * 0.5, q.y - 13, w, 26)) > 0.0 and hover == "bio%d" % i: tip = {"p": q + Vector2(0, -8), "t": t, "s": Loc.f("Level {0}", [Floors.lv(i) + 1]) + "   " + Loc.t(Geo.BIOME_SUB[i]) + "\n" + Loc.f("{0}, then {1}", [Loc.t(wd.n), Loc.t(Weather.K[Weather.I.next[i]].n)]) + "\n" + Loc.t(wd.d)}
	for f in Game.marks: if Geo.where(Game.marks[f].p) == 0: _ping(w2.call(Game.marks[f].p))
	for q in Game.puppets.values(): if Geo.where(q.global_position) == 0: _mate(w2.call(q.global_position), q)
	var p := Game.player; _me(w2.call(p.global_position))
	# side board
	var x := o.x + m + 52; var y := o.y + 44.0; var bw := S.x - x - 36.0
	Kit.text(self, Vector2(x, y), Loc.t("Metro") if travel else Loc.t("World map"), 46, Color.WHITE, "head", 0, bw); y += 34
	Kit.text(self, Vector2(x, y), Loc.t("Pick a blue station and you're there.") if travel else Loc.t("Find metro stations to travel between them."), 17, Kit.SUN if travel else Kit.DIM, "bold", 0, bw); y += 54
	if Floors.n > 1:
		var fx := x; Kit.text(self, Vector2(x, y - 22), Loc.f("Floor {0}", [Floors.n]) + "   " + (Loc.f("Beat {0} bosses of your choice, then THE ALGORITHM", [Floors.OPEN]) if Game.finale_locked() else (Loc.t("THE ALGORITHM is awake") if not Game.lift_open() else Loc.t("The lift is open"))), 15, Kit.SUN, "bold", 0, bw)
		for k in Floors.rules + [Floors.gift]:
			var u: Array = Floors.RULES.get(k, Floors.GIFTS.get(k, [])); if u.is_empty(): continue
			var fr := Rect2(fx, y - 12, 36, 36); hot("fl" + k, fr); Kit.box(self, fr, Kit.SUN if Floors.GIFTS.has(k) else Kit.HOT, Color(0, 0, 0, 0), 0, 9); draw_circle(fr.get_center(), 15, Kit.INK, true, -1, true); draw_texture_rect(Icons.tex(u[2]), fr.grow(-8), false); fx += 44.0
			if hover == "fl" + k: tip = {"p": fr.position + Vector2(18, -4), "t": Loc.t(u[0]), "s": Loc.t(u[1])}
		y += 44.0
	var nb := Geo.ARENAS.size(); var lh := clampf((S.y - 400.0) / nb, 34.0, 46.0); draw_line(Vector2(x + 13, y), Vector2(x + 13, y + lh * (nb - 1)), Kit.HOT, 7.0)
	for a in Geo.ARENAS:
		var dn: bool = Game.bosses_down.has(a.boss); var lock := Game.boss_locked(a.boss); var k := "b" + str(a.boss); var on := hover == k
		Kit.boss(self, Vector2(x + 13, y), a.boss, 0.93); var tag := Loc.t("Next stop?") if nxt.get("boss", "") == a.boss else ""; var tw := Kit.width(tag, 14, "bold") + 18.0 if tag != "" else 0.0
		var nw := Kit.text(self, Vector2(x + 40, y + 1), Loc.t(Geo.BOSS_NAME[a.boss]), 18, Kit.SUN if on else (Color.WHITE if not lock else Kit.DIM), "bold", 0, bw - 50 - tw)
		var sl := Floors.seals(a.boss) if not dn else []; for i in sl.size(): draw_texture_rect(Icons.tex(Floors.SEALS[sl[i]][2]), Rect2(x + bw - 18.0 * (sl.size() - i), y - 12, 16, 16), false)
		if tag != "": Kit.box(self, Rect2(x + 50 + nw, y - 14, tw, 20), Color.WHITE, Color(0, 0, 0, 0), 0, 6); Kit.text(self, Vector2(x + 59 + nw, y + 1), tag, 14, Kit.INK, "bold")
		Kit.text(self, Vector2(x + 40, y + 16), Loc.t("Defeated") if dn else ((Loc.t("Wakes when all the others have fallen") if Floors.n <= 1 else Loc.f("Wakes after {0} bosses", [Floors.OPEN])) if lock else Loc.f("Level {0}   {1}   not explored yet", [Floors.lv(a.b) + 1, Loc.t(Geo.BIOME_NAME[a.b])]) if tag == "" and not fog.known(0, a.p.x, a.p.y) else Loc.f("Level {0}   {1}   {2} m", [Floors.lv(a.b) + 1, Loc.t(Geo.BIOME_NAME[a.b]), int(Vector2(p.global_position.x, p.global_position.z).distance_to(a.p))])), 14, Kit.SUN if dn else Kit.DIM, "body", 0, bw - 42); y += lh
	y += 12; Kit.text(self, Vector2(x, y), Loc.t("Perks"), 24, Color.WHITE, "head"); y += 14
	if Game.perks.is_empty(): Kit.text(self, Vector2(x, y + 14), Loc.t("Each boss grants one, the first time you beat it."), 16, Kit.DIM, "body", 0, bw)
	var pz := 50.0; while pz > 26.0 and y + ceilf(Game.perks.size() / floorf((bw + 8) / (pz + 8))) * (pz + 8) > S.y - 66.0: pz -= 2.0
	var per := int((bw + 8) / (pz + 8))
	for i in Game.perks.size():
		var k: String = Game.perks[i]; var r := Rect2(x + (i % per) * (pz + 8), y + int(i / per) * (pz + 8), pz, pz); hot("pk" + k, r); Kit.box(self, r, Color("f7f5ff"), Color(0, 0, 0, 0), 0, 10); draw_circle(r.get_center(), pz * 0.42, Kit.INK, true, -1, true); draw_texture_rect(Icons.tex(OverUi.icon(k)), r.grow(-pz * 0.22), false)
		if hover == "pk" + k: tip = {"p": r.position + Vector2(pz * 0.5, -4), "t": Loc.t(Game.PERKS[k][0]), "s": Loc.t(Game.PERKS[k][1])}
	_knobs(); _foot(S)
	if not tip.is_empty():
		var w := minf(maxf(Kit.width(tip.t, 20, "bold"), Kit.width(tip.s, 15)) + 40, 380.0); var th := Kit.wrap_h(tip.s, w - 38, 15); var h := 44.0 + th; var q := Vector2(clampf(tip.p.x - w * 0.5, 10, S.x - w - 10), tip.p.y - h - 24 if tip.p.y > h + 46 else tip.p.y + 24)
		Kit.box(self, Rect2(q, Vector2(w, h)), Kit.INK, Color.WHITE, 2, 10); Kit.text(self, q + Vector2(20, 28), tip.t, 20, Color.WHITE, "bold"); Kit.wrap(self, q + Vector2(20, 50), tip.s, w - 38, 15, Kit.SUN)

const KINDS := {"gacha": ["Gacha", Color("ff8ac0")], "arcade": ["Arcade", Color("5cf2ff")], "blood": ["Blood bank", Color("ff6f84")], "camp": ["Monster camp", Color("ff9f5a")], "chest": ["Chest", Color("ffe07a")]}
func _glyph(q: Vector2, t: String, k: float, a := 1.0) -> void:
	var c: Color = Color(KINDS[t][1], a); var i := Color(Kit.INK, a)
	match t:
		"gacha": draw_circle(q, 6.5 * k, i, true, -1, true); draw_circle(q, 4.6 * k, c, true, -1, true)
		"arcade": draw_rect(Rect2(q - Vector2(5, 7) * k, Vector2(10, 14) * k), i); draw_rect(Rect2(q - Vector2(3, 5) * k, Vector2(6, 5) * k), c)
		"blood": draw_rect(Rect2(q - Vector2(7, 3.6) * k, Vector2(14, 7.2) * k), i); draw_rect(Rect2(q - Vector2(3.6, 7) * k, Vector2(7.2, 14) * k), i); draw_rect(Rect2(q - Vector2(5.4, 1.8) * k, Vector2(10.8, 3.6) * k), c); draw_rect(Rect2(q - Vector2(1.8, 5.4) * k, Vector2(3.6, 10.8) * k), c)
		"camp": Kit.tri(self, q, 9.0 * k, -PI * 0.5, i); Kit.tri(self, q, 5.6 * k, -PI * 0.5, c)
		"chest": draw_rect(Rect2(q - Vector2(5.5, 4) * k, Vector2(11, 8) * k), i); draw_rect(Rect2(q - Vector2(3.7, 2.2) * k, Vector2(7.4, 4.4) * k), c)

func _places(w2: Callable, here: Vector3, tip: Dictionary) -> Dictionary:
	## What you have come across so far. Nothing here gives away a place you have not seen.
	var seen := []; var hot_c := Enemies.I.hot_camps(); var any := {}
	for id in Game.poi.nodes:
		var d: Dictionary = Game.poi.nodes[id].d
		if KINDS.has(d.t) and Geo.where(d.p + Vector3.UP) == 0 and Game.found.has(str(id)) and not (d.t == "chest" and Game.poi.opened.has(id)): seen.append([str(id), d.p, d.t, "", 0.45 if Game.poi.opened.has(id) else 1.0])
	for c in Enemies.I.camps:
		if Geo.where(c.p + Vector3.UP) == 0 and (hot_c.has(c.id) or Game.found.has(str(c.id))): seen.append([str(c.id), c.p, "camp", hot_c.get(c.id, ""), 1.0])
	for e in seen:
		var q: Vector2 = w2.call(e[1]); var id: String = "f" + e[0]; any[e[2]] = true; if not _seen(q): continue
		if not kb: hot(id, Rect2(q - Vector2(8, 8), Vector2(16, 16)))      # the keyboard steps between stations and bosses only
		if e[3] != "": draw_arc(q, 12.0 + sin(age * 4.0) * 1.5, 0, TAU, 20, Kit.HOT, 3.5, true)
		_glyph(q, e[2], 1.35 if hover == id else 1.0, e[4])
		if hover == id:
			var dy: float = e[1].y - here.y; var s := Loc.f("{0} m away", [int(here.distance_to(e[1]))])
			if absf(dy) > 7.0: s += "   " + (Loc.f("{0} m above you", [int(dy)]) if dy > 0.0 else Loc.f("{0} m below you", [int(-dy)]))
			if e[3] != "": s = Loc.f("Tougher since {0} fell, with a better prize", [Loc.t(Geo.BOSS_NAME[e[3]])]) + "   " + s
			tip = {"p": q, "t": Loc.t(KINDS[e[2]][0]), "s": s}
	var lx := area.position.x + area.size.x * 0.0115; var ly := area.end.y - area.size.y * 0.0145
	for k in KINDS:
		if not any.has(k): continue
		var t := Loc.t(KINDS[k][0]); var w := Kit.width(t, 14, "bold") + 32.0; Kit.box(self, Rect2(lx, ly - 13, w, 26), Color(1, 1, 1, 0.94), Color(0, 0, 0, 0), 0, 6); _glyph(Vector2(lx + 13, ly), k, 1.0); Kit.text(self, Vector2(lx + 24, ly + 5), t, 14, Kit.INK, "bold"); lx += w + 6
	return tip
