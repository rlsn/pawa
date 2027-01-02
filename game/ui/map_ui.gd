class_name MapUi
extends Scr
## World map, boss line and metro travel.
## From afar it shows what you steer by: regions, stations, bosses, friends. What you have found there comes up as you zoom in, or once you ask for that
## kind in the row below the map. In the endless waves it is a photo of the ring instead.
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
const ARENA := 4
var page := 0                  # 0: the world, then the hidden places, ARENA: the ring of the wave

static func _seals(boss: String) -> String:
	## What a boss asks for further up, so you can choose the ones your build likes.
	if Game.bosses_down.has(boss): return ""
	var out := ""; var had := {}
	for k in Floors.seals(boss): if not had.has(k): had[k] = true; out += "\n" + Loc.t(Floors.SEALS[k][0]) + ": " + Loc.t(Floors.SEALS[k][1])
	return out

func _init() -> void: rows = false
func open(t: bool) -> void: travel = t; _whole(); show_up()
func _whole() -> void: zoom = 1.0; goal = 1.0; tl = Vector2.ZERO; drag = false
func _uv(q: Vector2) -> Vector2: return tl + (q - area.position) / (area.size.x * zoom)
func _on(uv: Vector2) -> Vector2: return area.position + (uv - tl) * area.size.x * zoom
func _here() -> Vector2:
	var p := Game.player.global_position; if page == ARENA: var f := Waves.I.photo; return (Vector2(p.x, p.z) - f.c) / (f.half * 2.0) + Vector2.ONE * 0.5
	var r := Geo.where(p); return (Vector2(p.x, p.z) - (Geo.REALMS[r].c if r > 0 else Vector2.ZERO)) / (2.0 * (Geo.RHALF if r > 0 else Geo.HALF)) + Vector2.ONE * 0.5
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
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_MIDDLE:
		if e.pressed and area.has_point(e.position): Game.signal_at(_place(e.position), 16.0 * _wide() / (area.size.x * zoom))
		accept_event(); return
	if e is InputEventMagnifyGesture: closer(e.factor, _uv(e.position) if area.has_point(e.position) else Vector2.INF); accept_event(); return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT: drag = e.pressed and zoom > 1.0 and area.has_point(e.position) and not hots.any(func(a): return a[0].has_point(e.position) and a[2].is_valid())
	elif e is InputEventMouseMotion and drag: tl -= (e.position - mouse) / (area.size.x * zoom); goal = zoom; _keep()
	super(e)
func _wide() -> float: return (Waves.I.photo.half if page == ARENA else Geo.RHALF if page > 0 else Geo.HALF) * 2.0      # metres across the whole map
func _place(q: Vector2) -> Vector3:
	## The spot in the world that is under this one of the map, on the ground or on the water.
	var c: Vector2 = Waves.I.photo.c if page == ARENA else Geo.REALMS[page].c if page > 0 else Vector2.ZERO; var u := (_uv(q) - Vector2.ONE * 0.5) * _wide(); var p := c + (u.limit_length(Geo.DEEP_R - 2.0) if page == 3 else u)
	if page == 0 or page == ARENA: return Vector3(p.x, maxf(World.I.ground(p.x, p.y), 0.0) + 1.0, p.y)
	var y := World.I.realms.height(page, p.x, p.y) + 1.0; return Vector3(p.x, maxf(y, Geo.SKY_Y + 1.0) if page == 1 else minf(y, Geo.CAVE_Y - 1.0 if page == 2 else Geo.DIVE_Y - 1.0), p.y)
func _unhandled_key_input(e: InputEvent) -> void:
	if is_visible_in_tree() and e.pressed:
		var by: float = {KEY_EQUAL: 1.4, KEY_KP_ADD: 1.4, KEY_PAGEUP: 1.4, KEY_MINUS: 1.0 / 1.4, KEY_KP_SUBTRACT: 1.0 / 1.4, KEY_PAGEDOWN: 1.0 / 1.4, KEY_HOME: 0.001}.get(e.physical_keycode, 0.0)
		if by > 0.0: closer(by); get_viewport().set_input_as_handled(); return
	super(e)

func _sheet(t: Texture2D, tint: Color, of := Rect2(0, 0, 1, 1)) -> void: var s := t.get_size(); draw_texture_rect_region(t, area, Rect2((of.position + tl * of.size) * s, of.size * s / zoom), tint)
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
func _foot(S: Vector2) -> void: Kit.keys(self, Vector2(S.x - 36, S.y - 44), [["RS" if Pad.live() else Loc.t("Wheel"), Loc.t("Zoom")], ["LS", Loc.t("Move the cursor")] if Pad.live() else ["click", Loc.t("Drag the map")], ["click3", Loc.t("Signal your team")], [Game.key_name("map"), Loc.t("Close")]], 1.0, 2)

func close() -> void: visible = false

func _ride(d: Dictionary) -> void:
	if Game.boss and Game.boss.position.distance_to(Game.player.position) < 90: Game.toast(Loc.t("Not during a boss fight"), Kit.RED); return
	var at := {}; var bd := 1e9
	for n in Game.poi.nodes.values(): if n.d.t == "station" and n.d.p.distance_to(Game.player.global_position) < bd: bd = n.d.p.distance_to(Game.player.global_position); at = n.d
	if at == d: Game.toast(Loc.t("You are already here"), Kit.SUN); return
	Awards.note("metro"); Game.ui.open_ride(at, d)

func _hidden(r: int) -> void:
	## A hidden place has a page of its own, and only while you are in it.
	var b: int = Geo.REALMS[r].b; var col: Color = Geo.BIOME_COLOR[b]; var side := _board(col); var S := size; _sheet(Realms.I.tex[r], Color.WHITE); _clouds(r)
	var w2 := func(p: Vector3) -> Vector2: return _on((Vector2(p.x, p.z) - Geo.REALMS[r].c + Vector2.ONE * Geo.RHALF) / (Geo.RHALF * 2.0))
	var a: Dictionary = Geo.hidden(r); var dn: bool = Game.bosses_down.has(a.boss)
	for id in Game.poi.nodes:
		var d: Dictionary = Game.poi.nodes[id].d; if Geo.where(d.p) != r: continue
		var q: Vector2 = w2.call(d.p); if not _seen(q): continue
		match d.t:
			"exit": Kit.stop(self, q, 9.0, Color("4dffd2"), 1.0); Kit.text(self, q + Vector2(0, 26), Loc.t("Way out"), 15, Color.WHITE, "bold", 1, 0.0, 5)
			"beacon": Kit.boss(self, q, d.boss, 1.1)
			"chest": if not Game.poi.is_open(id) and (Game.found.has(str(id)) or Vector2(d.p.x - Game.player.global_position.x, d.p.z - Game.player.global_position.z).length() < Hud.NEARBY): glyph(self, q, "chest", 1.0)
	var hot_c := Enemies.I.hot_camps()
	for c in Enemies.I.camps: if (hot_c.has(c.id) or Game.found.has(str(c.id))) and Geo.where(c.p + Vector3.UP) == r: var q: Vector2 = w2.call(c.p); if _seen(q): glyph(self, q, "camp", 1.0)
	for q in Game.puppets.values(): if Geo.where(q.global_position) == r: _mate(w2.call(q.global_position), q)
	_folk(w2, r)
	for f in Game.marks: if Geo.where(Game.marks[f].p) == r: _ping(w2.call(Game.marks[f].p))
	_me(w2.call(Game.player.global_position))
	var x: float = side.x; var y: float = side.y; var bw: float = side.w; Kit.text(self, Vector2(x, y), Loc.t(Geo.BIOME_NAME[b]), 46, Color.WHITE, "head", 0, bw); y += 32
	Kit.text(self, Vector2(x, y), Loc.f("Level {0}", [Floors.wild(b) + 1]) + "   " + Loc.t(Geo.BIOME_SUB[b]), 17, col.lightened(0.35), "bold", 0, bw); y += 44
	Kit.boss(self, Vector2(x + 13, y), a.boss, 0.93); Kit.text(self, Vector2(x + 40, y + 1), Loc.t(Geo.BOSS_NAME[a.boss]), 20, Color.WHITE, "bold", 0, bw - 42); Kit.text(self, Vector2(x + 40, y + 18), Loc.t("Defeated") if dn else Loc.t(Geo.BOSS_SUB[a.boss]), 14, Kit.SUN if dn else Kit.DIM, "body", 0, bw - 42); y += 56
	var wk: String = Weather.I.kind[b]; var wd: Dictionary = Weather.K[wk]; draw_circle(Vector2(x + 13, y), 15, Color("2a2440"), true, -1, true); draw_texture_rect(Icons.tex("w_" + wk), Rect2(x + 3, y - 10, 20, 20), false); Kit.text(self, Vector2(x + 40, y + 6), Loc.t(wd.n), 20, wd.c.lightened(0.3), "bold", 0, bw - 42); y += 38
	y += Kit.wrap(self, Vector2(x, y), Loc.t(wd.d), bw, 16, Color(1, 1, 1, 0.85)) + 24; y += Kit.wrap(self, Vector2(x, y), Loc.t(Realms.HINT[r]), bw, 16, Kit.SUN) + 24; Kit.wrap(self, Vector2(x, y), _fond(b), bw, 16, Color(1, 1, 1, 0.85))
	_knobs(); _foot(S)

func _fond(b: int) -> String:
	return Loc.f("Often found here: {0}", [Loc.t(", ").join(Loot.FAVOURITES[b].slice(0, 6).map(func(id): return Loc.t(Mods.db[id].name)))])

func _mate(v: Vector2, q: Puppet) -> void:
	## A friend, faded once they have not been heard of for a while.
	if not _seen(v): return
	var a := 1.0 if q.age < 3.0 else 0.4; draw_circle(v, 9, Color(Kit.INK, a), true, -1, true); draw_circle(v, 6.5, Color(Game.HERO_COLORS[q.color % Game.HERO_COLORS.size()], a), true, -1, true)
	Kit.text(self, v + Vector2(0, -14), q.pname + ("" if a == 1.0 else "  " + Loc.f("{0} s ago", [int(q.age)])), 14, Color(1, 1, 1, maxf(a, 0.7)), "bold", 1, 0.0, 5)

func _folk(w2: Callable, r: int, tip := {}) -> Dictionary:
	## Whoever lives or waits here (Story.visit), once you have seen the place: a face in their colour.
	var near: Dictionary = Story.page.get("near", {}) if Story.on() else {}
	for w in near:
		var s: Array = near[w]; var p := Vector3(s[0], s[1], s[2]); if Geo.where(p + Vector3.UP) != r or not Game.fog.knows(p): continue
		var v: Vector2 = w2.call(p); if not _seen(v): continue
		var h := hot("f" + w, Rect2(v - Vector2(12, 12), Vector2(24, 24))); var k := 1.0 + 0.3 * h; draw_circle(v, 11.0 * k, Kit.INK, true, -1, true); draw_circle(v, 8.5 * k, Story.WHO[w].c, true, -1, true)
		for d in [-1, 1]: draw_circle(v + Vector2(d * 3.2, -1.0) * k, 1.7 * k, Kit.INK, true, -1, true)
		if hover == "f" + w: tip = {"p": v, "t": Loc.t("Radio" if w == "thea" else Story.WHO[w].n), "s": Loc.t("Here to talk") if str(s[3]) == "" else Loc.f("Level {0}", [Floors.front() + 1]) + "\n" + Loc.t("Fights whoever asks for it")}
	return tip

func _ping(v: Vector2) -> void:
	if _seen(v): draw_arc(v, 10.0 + 8.0 * fmod(age, 1.0), 0, TAU, 24, Color(Kit.SUN, 1.0 - fmod(age, 1.0)), 4.0, true); Kit.diamond(self, v, 9.0, Kit.INK); Kit.diamond(self, v, 6.0, Kit.SUN)

func _me(c: Vector2) -> void:
	if not _seen(c): return
	var f := Vector2.UP.rotated(-Game.player.yaw); var s := f.orthogonal(); draw_circle(c, 20 + sin(age * 5) * 4, Color(1, 1, 1, 0.3), true, -1, true); draw_colored_polygon(PackedVector2Array([c + f * 21, c - f * 14 + s * 14, c - f * 7, c - f * 14 - s * 14]), Kit.INK); draw_colored_polygon(PackedVector2Array([c + f * 15, c - f * 9 + s * 9, c - f * 4, c - f * 9 - s * 9]), Color.WHITE)

func _draw() -> void:
	var now := ARENA if Waves.I.on() else Geo.where(Game.player.global_position) if Game.player else 0
	if now != page: page = now; _whole()
	if page == ARENA: _arena()
	elif page > 0: _hidden(page)
	else: _world()

func _board(col: Color) -> Dictionary:
	## The sheet on the left and the board beside it. Returns where the board begins and how wide it is.
	hots.clear(); var S := size; draw_rect(Rect2(Vector2.ZERO, S), Color(Kit.INK, 0.90 * rise())); var pw := clampf(S.x * 0.30, 380.0, 470.0); var m := minf(S.y - 112.0, S.x - pw - 100.0); area = Rect2(40, (S.y - 76.0 - m) * 0.5 + 18.0, m, m)      # room for the row below
	Kit.box(self, area.grow(6), col, Color(0, 0, 0, 0), 0, 16); return {"x": area.end.x + 52, "y": area.position.y + 44.0, "w": S.x - area.end.x - 88.0}

func _tip(tip: Dictionary) -> void:
	if tip.is_empty(): return
	var S := size; var w := minf(maxf(Kit.width(tip.t, 20, "bold"), Kit.width(tip.s, 15)) + 40, 380.0); var th := Kit.wrap_h(tip.s, w - 38, 15); var h := 44.0 + th; var q := Vector2(clampf(tip.p.x - w * 0.5, 10, S.x - w - 10), tip.p.y - h - 24 if tip.p.y > h + 46 else tip.p.y + 24)
	Kit.box(self, Rect2(q, Vector2(w, h)), Kit.INK, Color.WHITE, 2, 10); Kit.text(self, q + Vector2(20, 28), tip.t, 20, Color.WHITE, "bold"); Kit.wrap(self, q + Vector2(20, 50), tip.s, w - 38, 15, Kit.SUN)

func _world() -> void:
	var b := _board(Color.WHITE); var S := size; var o := area.position; var m := area.size.x; _sheet(tex, Color(0.93, 0.93, 0.97))
	var w2 := func(p: Vector3) -> Vector2: return _on((Vector2(p.x, p.z) + Vector2.ONE * Geo.HALF) / (Geo.HALF * 2.0))
	var tip := {}; var here := Game.player.global_position; var nxt: Dictionary = Game.next_boss(); var fog := Game.fog; var near := smoothstep(1.7, 2.3, zoom)
	if travel: _lines(w2)
	_clouds(0)
	if not nxt.is_empty() and not travel:      # a suggestion, not an order
		var p0: Vector2 = w2.call(here); var p1: Vector2 = w2.call(Vector3(nxt.p.x, 0, nxt.p.y)); for l in _cut(PackedVector2Array([p0, p1])): draw_dashed_line(l[0], l[-1], Color(Kit.INK, 0.8), 6.0, 13.0); draw_dashed_line(l[0], l[-1], Color.WHITE, 2.6, 13.0)
	if not travel: tip = _places(w2, here, tip, near); tip = _folk(w2, 0, tip)
	for id in Game.poi.nodes:
		var d: Dictionary = Game.poi.nodes[id].d; var q: Vector2 = w2.call(d.p); if Geo.where(d.p) > 0 or not _seen(q): continue
		if d.t == "station":
			var pal := Game.ride_with(id) if not Game.stations.has(d.n) else ""; var known: bool = Game.stations.has(d.n) or pal != ""; if not known and not fog.known(0, d.p.x, d.p.z): continue
			var h := hot("t%d" % id, Rect2(q - Vector2(14, 14), Vector2(28, 28)), _ride.bind(d) if known and travel else Callable()); var pulse := (0.5 + 0.5 * sin(age * 5.0)) * 4.0 if known and travel else 0.0
			if pulse > 0.0: draw_circle(q, 13 + pulse, Color(Kit.ICE, 0.35), true, -1, true)
			Kit.metro(self, q, (8.5 if known and travel else 6.0) + h * 4, known)
			if hover == "t%d" % id: tip = {"p": q, "t": Pois.place(d.n), "s": Loc.f("{0} is there: ride to them", [pal]) if pal != "" and travel else (Loc.t("Click to ride") if travel else Loc.t("Ride from any metro station")) if known else Loc.t("Visit this station once to unlock it")}
		elif d.t == "beacon" and (d.boss == nxt.get("boss", "") or Game.bosses_down.has(d.boss) or fog.known(0, d.p.x, d.p.z)):      # the next one is where you are asked to go
			var first: bool = d.boss == nxt.get("boss", "") and not travel; var k := 1.1 if first else 0.62 if Game.bosses_down.has(d.boss) else 0.85; var h := maxf(hot("b" + d.boss, Rect2(q - Vector2(16, 16), Vector2(32, 32))), 1.0 if hover == "r" + d.boss else 0.0)
			if first or hover == "r" + d.boss: draw_arc(q, 21.0 + 7.0 * fmod(age * 0.8, 1.0), 0, TAU, 32, Color(1, 1, 1, 1.0 - fmod(age * 0.8, 1.0)), 3.0, true)
			Kit.boss(self, q, d.boss, k + h * 0.25); if hover == "b" + d.boss: tip = _about(d.boss, q)
	var put: Array[Rect2] = []; var dots := hots.filter(func(h): return h[1].left(1) in ["t", "b"]).map(func(h): return h[0].grow(-5.0)); var home: int = Weather.I.at_biome
	for i in Geo.MAIN:
		var city: bool = i == Geo.B.CITY; var c: Vector2 = Geo.CITY if city else Geo.town(i).p; var q: Vector2 = w2.call(Vector3(c.x, 0, c.y)) + Vector2(0, 28 if not city else 40); if not _seen(q, -12.0) or not fog.known(0, c.x, c.y): continue
		var t := Loc.t(Geo.BIOME_NAME[i]); var n := str(Floors.wild(i) + 1); var sky := maxf(near, 1.0 if i == home else 0.0); var tw := Kit.width(t, 16, "bold"); var w := tw + 32 + 26 * sky; q.x = clampf(q.x, o.x + w * 0.5 + 6, o.x + m - w * 0.5 - 6)
		var box := Rect2(q.x - w * 0.5, q.y - 12, w, 24); if (put + dots).any(func(z): return z.intersects(box)): q.y -= 58.0; box.position.y -= 58.0      # above the station instead
		put.append(box); var x := box.position.x; Kit.box(self, Rect2(x, q.y - 11, 26, 22), Geo.BIOME_COLOR[i].darkened(0.42), Kit.INK, 2, 7); Kit.text(self, Vector2(x + 13, q.y + 5), n, 14, Color.WHITE, "num", 1); Kit.text(self, Vector2(x + 32, q.y + 6), t, 16, Color.WHITE, "bold", 0, 0.0, 7)
		var wk: String = Weather.I.kind[i]; var wd: Dictionary = Weather.K[wk]
		if sky > 0.02: var wc := Vector2(x + 32 + tw + 15, q.y); draw_circle(wc, 11, Color(Kit.INK, sky), true, -1, true); draw_texture_rect(Icons.tex("w_" + wk), Rect2(wc - Vector2(8, 8), Vector2(16, 16)), false, Color(1, 1, 1, sky))      # elsewhere it is a line in the box
		if hot("bio%d" % i, box) > 0.0 and hover == "bio%d" % i: tip = {"p": q + Vector2(0, -8), "t": t, "s": Loc.f("Level {0}", [Floors.wild(i) + 1]) + "   " + Loc.t(Geo.BIOME_SUB[i]) + "\n" + Loc.f("{0}, then {1}", [Loc.t(wd.n), Loc.t(Weather.K[Weather.I.next[i]].n)]) + "\n" + Loc.t(wd.d) + "\n" + _fond(i)}
	for f in Game.marks: if Geo.where(Game.marks[f].p) == 0: _ping(w2.call(Game.marks[f].p))
	for q in Game.puppets.values(): if Geo.where(q.global_position) == 0: _mate(w2.call(q.global_position), q)
	_me(w2.call(here)); if not travel: tip = _chips(_any, true, tip)
	# side board
	var x: float = b.x; var y: float = b.y; var bw: float = b.w; Kit.text(self, Vector2(x, y), Loc.t("Metro") if travel else Loc.t("World map") + ("" if Floors.plus == 0 else "   " + Loc.f("NG+{0}", [Floors.plus])), 46, Color.WHITE, "head", 0, bw); y += 34
	if travel: Kit.text(self, Vector2(x, y), Loc.t("Pick a blue station and you're there."), 17, Kit.SUN, "bold", 0, bw); y += 34
	elif Game.stations.size() < 2: Kit.text(self, Vector2(x, y), Loc.t("Find metro stations to travel between them."), 17, Kit.DIM, "bold", 0, bw); y += 34
	if not nxt.is_empty() and not travel:
		var r := Rect2(x, y - 6, bw, 84); hot("r" + nxt.boss, r); Kit.box(self, r, Color(1, 1, 1, 0.09), Color(0, 0, 0, 0), 0, 12); Kit.boss(self, r.position + Vector2(40, 42), nxt.boss, 1.6); var tx := x + 78; var tw := bw - 92
		Kit.text(self, Vector2(tx, y + 14), Loc.t("Next stop?"), 14, Kit.SUN, "bold", 0, tw); Kit.text(self, Vector2(tx, y + 39), Loc.t(Geo.BOSS_NAME[nxt.boss]), 23, Color.WHITE, "bold", 0, tw); Kit.text(self, Vector2(tx, y + 61), _where(nxt), 15, Kit.DIM, "body", 0, tw); if hover == "r" + nxt.boss: tip = _about(nxt.boss, r.position + Vector2(bw * 0.5, 0))
		y += 104
	else: y += 14
	var l := Geo.ARENAS.filter(func(a): return travel or a != nxt); var lh := clampf((S.y - y - 210.0) / l.size(), 25.0, 33.0)
	for a in l:
		var dn: bool = Game.bosses_down.has(a.boss); var r := Rect2(x, y - lh * 0.5, bw, lh); if not kb or Pad.live(): hot("r" + a.boss, r)
		var on: bool = hover in ["r" + a.boss, "b" + a.boss]; if on: Kit.box(self, r, Color(1, 1, 1, 0.09), Color(0, 0, 0, 0), 0, 8)
		Kit.boss(self, Vector2(x + 14, y), a.boss, 0.72); var lt := Loc.f("Level {0}", [Floors.lv(a.b) + 1]); var lw := Kit.width(lt, 14) + 16; Kit.text(self, Vector2(x + 38, y + 6), Loc.t(Geo.BOSS_NAME[a.boss]), 17, Color.WHITE if on else Kit.DIM if dn or Game.boss_locked(a.boss) else Color(1, 1, 1, 0.92), "bold", 0, bw - 44 - lw); Kit.text(self, Vector2(x + bw - 8, y + 5), lt, 14, Kit.DIM, "body", 2)
		if hover == "r" + a.boss: tip = _about(a.boss, r.position + Vector2(bw * 0.5, 0))
		y += lh
	tip = _perks(x, y + 14, bw, tip); _knobs(); _foot(S); _tip(tip)

func _where(a: Dictionary) -> String:
	var p := Game.player.global_position; var known: bool = Game.fog.known(0, a.p.x, a.p.y) or a == Game.next_boss()
	return Loc.f("Level {0}   {1}   {2} m", [Floors.lv(a.b) + 1, Loc.t(Geo.BIOME_NAME[a.b]), int(Vector2(p.x, p.z).distance_to(a.p))]) if known else Loc.f("Level {0}   {1}   not explored yet", [Floors.lv(a.b) + 1, Loc.t(Geo.BIOME_NAME[a.b])])
func _about(boss: String, at: Vector2) -> Dictionary:
	return {"p": at, "t": Loc.t(Geo.BOSS_NAME[boss]), "s": (Loc.t("Defeated") if Game.bosses_down.has(boss) else Loc.t("Wakes when all the others have fallen") if Game.boss_locked(boss) else Loc.t(Geo.BOSS_SUB[boss])) + "\n" + _where(Geo.arena(boss)) + _seals(boss)}

func _lines(w2: Callable) -> void:
	## Metro lines join the towns, spurs run out to the arenas. Only for whoever takes the train.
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

func _perks(x: float, y: float, bw: float, tip: Dictionary) -> Dictionary:
	Kit.text(self, Vector2(x, y + 8), Loc.t("Perks"), 22, Color.WHITE, "head"); y += 22
	var l := Game.shelf(Game.perks, Game.picks)
	if l.is_empty(): Kit.text(self, Vector2(x, y + 14), Loc.t("Each boss grants one, the first time you beat it.") if not Floors.endless() else Loc.t("Every boss grants one."), 16, Kit.DIM, "body", 0, bw)
	var pz := 50.0; while pz > 26.0 and y + ceilf(l.size() / floorf((bw + 8) / (pz + 8))) * (pz + 8) > size.y - 66.0: pz -= 2.0
	var per := int((bw + 8) / (pz + 8)); var room := maxi(per * int((size.y - 58.0 - y) / (pz + 8)), per); var n := l.size() if l.size() <= room else room - 1
	for i in mini(l.size(), room):
		var it = l[i]; var r := Rect2(x + (i % per) * (pz + 8), y + int(i / per) * (pz + 8), pz, pz); var id: String = "pk" + (it if it is String and i < n else "#%d" % i); hot(id, r); var at := r.position + Vector2(pz * 0.5, -4)
		if i == n:
			Kit.box(self, r, Color("241a52"), Kit.SUN, 2, 10); Kit.text(self, r.get_center() + Vector2(0, 5), "+%d" % (l.size() - n), 15, Kit.SUN, "num", 1, pz - 4.0)
			if hover == id: tip = {"p": at, "t": "+%d" % (l.size() - n), "s": ", ".join(l.slice(n).map(func(q): return OverUi.card(q)[0] if q is String else OverUi.told(q)[0]))}
		elif it is String:
			Kit.box(self, r, OverUi.tint(it), Color(0, 0, 0, 0), 0, 10); draw_circle(r.get_center(), pz * 0.42, Kit.INK, true, -1, true); draw_texture_rect(Icons.tex(OverUi.icon(it)), r.grow(-pz * 0.22), false)
			if hover == id: tip = {"p": at, "t": Loc.t(Game.PERKS[it][0]), "s": Loc.t(Game.PERKS[it][1])}
		else:
			OverUi.face(self, r, it); if hover == id: var c := OverUi.told(it); tip = {"p": at, "t": c[0], "s": c[1]}
	return tip

# ------------------------------------------------------------------ the endless waves
func _arena() -> void:
	## Where the wave takes place, from above, and what is to come.
	var W: Dictionary = Waves.I.s; var fight: bool = W.ph == "fight"; var col: Color = Kit.HOT if fight else Kit.MINT; var b := _board(col); var f := Waves.I.photo; var sh := f.sheet(); _sheet(sh[0], Color(0.88, 0.88, 0.93), sh[1]); var tip := {}; var any := {}
	var w2 := func(p: Vector3) -> Vector2: return _on((Vector2(p.x, p.z) - f.c) / (f.half * 2.0) + Vector2.ONE * 0.5)
	var pts := PackedVector2Array(); var mid: Vector2 = w2.call(W.c); var rr: float = W.r / (f.half * 2.0) * area.size.x * zoom; for i in 97: pts.append(mid + Vector2.from_angle(i * TAU / 96.0) * rr)
	for l in _cut(pts): draw_polyline(l, Kit.INK, 8.0, true); draw_polyline(l, col, 4.0, true)
	var put := func(p: Vector3, k: String) -> void:
		var q: Vector2 = w2.call(p); if _seen(q, -6.0): any[k] = true; glyph(self, q, k, 1.7)
	for id in Game.poi.nodes: var d: Dictionary = Game.poi.nodes[id].d; if d.t == "chest" and Geo.where(d.p) == 0 and not Game.poi.is_open(id) and Waves.inside(d.p): put.call(d.p, d.t)
	for id in Game.poi.stock: if Waves.inside(Game.poi.stock[id].d.p): put.call(Game.poi.stock[id].d.p, "shop")
	for d in Game.drops.items: var q: Vector2 = w2.call(d.p); if _seen(q, -6.0): Kit.gem(self, q, 7.0, Kit.INK); Kit.gem(self, q, 4.5, Kit.RARITY(d.it.substr(2)) if d.it is String and d.it.begins_with("m:") else Kit.SUN)
	for e in Enemies.I.units:
		var q: Vector2 = w2.call(e.global_position); if e.is_dummy() or not _seen(q, -6.0): continue
		if e.boss: Kit.boss(self, q, e.type, 1.3)
		elif e.elite >= 0: Kit.gem(self, q, 10.0, Kit.INK); Kit.gem(self, q, 7.0, Mods.RARITY_COLOR[e.rank])
		else: Kit.disc(self, q, 7.0, Kit.INK); Kit.disc(self, q, 5.0, Kit.RED)
	for k in Game.marks: _ping(w2.call(Game.marks[k].p))
	for q in Game.puppets.values(): _mate(w2.call(q.global_position), q)
	_me(w2.call(Game.player.global_position)); _chips(any, false, {})
	var x: float = b.x; var y: float = b.y; var bw: float = b.w; Kit.text(self, Vector2(x, y), Loc.f("Wave {0}", [Floors.wave]), 46, Color.WHITE, "head", 0, bw); y += 34
	Kit.text(self, Vector2(x, y), Loc.t(Geo.BIOME_NAME[W.b]) + "   " + Loc.f("Your record: wave {0}", [Game.record]), 17, Kit.DIM, "bold", 0, bw); y += 46
	if Floors.gift != "":
		Kit.text(self, Vector2(x, y), Loc.f("Until the boss of wave {0}", [Floors.first(Floors.wave) + Floors.BLOCK - 1]), 16, Kit.SUN, "bold", 0, bw); y += 14
		for k in Floors.rules + [Floors.gift]:
			var u: Array = Floors.RULES.get(k, Floors.GIFTS.get(k, [])); if u.is_empty(): continue
			var h := Kit.wrap_h(Loc.t(u[1]), bw - 50, 15); var fr := Rect2(x, y + 2, 38, 38); Kit.box(self, fr, Kit.SUN if Floors.GIFTS.has(k) else Kit.HOT, Color(0, 0, 0, 0), 0, 9); draw_circle(fr.get_center(), 16, Kit.INK, true, -1, true); draw_texture_rect(Icons.tex(u[2]), fr.grow(-9), false)
			Kit.text(self, Vector2(x + 50, y + 17), Loc.t(u[0]), 17, Color.WHITE, "bold", 0, bw - 50); Kit.wrap(self, Vector2(x + 50, y + 37), Loc.t(u[1]), bw - 50, 15, Kit.DIM); y += maxf(h + 26.0, 48.0) + 6.0
		y += 22
	Kit.text(self, Vector2(x, y), Loc.t("The next bosses"), 22, Color.WHITE, "head", 0, bw); y += 28
	var l := Geo.ARENAS.duplicate(); l.sort_custom(func(p, q): return Floors.due(p.boss) < Floors.due(q.boss)); var n := clampi(int((size.y - 210.0 - y) / 46.0), 1, 4)
	for a in l.slice(0, n):
		var r := Rect2(x, y - 14, bw, 42); hot("r" + a.boss, r); if hover == "r" + a.boss: Kit.box(self, r, Color(1, 1, 1, 0.09), Color(0, 0, 0, 0), 0, 8); tip = {"p": r.position + Vector2(bw * 0.5, 0), "t": Loc.t(Geo.BOSS_NAME[a.boss]), "s": Loc.t(Geo.BOSS_SUB[a.boss]) + _seals(a.boss)}
		var sl := Floors.seals(a.boss); Kit.boss(self, Vector2(x + 16, y + 7), a.boss, 0.9); Kit.text(self, Vector2(x + 42, y + 5), Loc.t(Geo.BOSS_NAME[a.boss]), 17, Color.WHITE, "bold", 0, bw - 48 - 22 * sl.size()); Kit.text(self, Vector2(x + 42, y + 22), Loc.f("Wave {0}", [Floors.due(a.boss)]), 14, Kit.DIM)
		for i in sl.size(): draw_texture_rect(Icons.tex(Floors.SEALS[sl[i]][2]), Rect2(x + bw - 8 - 22.0 * (sl.size() - i), y - 2, 18, 18), false)
		y += 46
	tip = _perks(x, y + 8, bw, tip); _knobs(); _foot(size); _tip(tip)

# ------------------------------------------------------------------ what you have found
const KINDS := {"shop": ["Shop", Color("ff8ac0")], "chest": ["Chest", Color("ffe07a")], "camp": ["Monster camp", Color("ff9f5a")], "arcade": ["Arcade", Color("5cf2ff")]}
static func glyph(on: CanvasItem, q: Vector2, t: String, k: float, a := 1.0) -> void:
	## The same small pictures on the radar and on the map.
	var c: Color = Color(KINDS[t][1], a); var i := Color(Kit.INK, a)
	match t:
		"shop": on.draw_rect(Rect2(q - Vector2(7, 7) * k, Vector2(14, 14) * k), i); on.draw_rect(Rect2(q - Vector2(5, 5) * k, Vector2(10, 10) * k), c); on.draw_rect(Rect2(q - Vector2(5, 0.5) * k, Vector2(10, 5.5) * k), Color(1, 1, 1, a)); on.draw_rect(Rect2(q - Vector2(1.5, -1.5) * k, Vector2(3, 3.5) * k), i)
		"arcade": on.draw_rect(Rect2(q - Vector2(5, 7) * k, Vector2(10, 14) * k), i); on.draw_rect(Rect2(q - Vector2(3, 5) * k, Vector2(6, 5) * k), c)
		"camp": Kit.tri(on, q, 9.0 * k, -PI * 0.5, i); Kit.tri(on, q, 5.6 * k, -PI * 0.5, c)
		"chest": on.draw_rect(Rect2(q - Vector2(5.5, 4) * k, Vector2(11, 8) * k), i); on.draw_rect(Rect2(q - Vector2(3.7, 2.2) * k, Vector2(7.4, 4.4) * k), c)

var _any := {}                 # the kinds you have found one of
static func pinned(k: String) -> bool: return k in Game.settings.map
static func pin(k: String) -> void:
	var l: Array = Game.settings.map.duplicate(); if k in l: l.erase(k)
	else: l.append(k)
	Game.settings.map = l; Game.save_me()

func _chips(any: Dictionary, press: bool, tip: Dictionary) -> Dictionary:
	## What the small pictures mean. On the world map each of them is a switch.
	var lx := area.position.x - 6.0; var ly := area.end.y + 30.0
	for k in KINDS:
		if not any.has(k): continue
		var t := Loc.t(KINDS[k][0]); var w := Kit.width(t, 14, "bold") + 36.0; var r := Rect2(lx, ly - 14, w, 28); var on := not press or pinned(k); var h := hot("k:" + k, r, pin.bind(k)) if press else 0.0
		Kit.box(self, r, Kit.q(Color(1, 1, 1, 0.94) if on else Color(Kit.INK, 0.78)), Kit.q(Color(1, 1, 1, 0.25 + 0.75 * h)), 2, 8); glyph(self, Vector2(lx + 15, ly), k, 1.0); Kit.text(self, Vector2(lx + 27, ly + 5), t, 14, Kit.INK if on else Color.WHITE, "bold"); lx += w + 6
		if press and hover == "k:" + k: tip = {"p": r.position + Vector2(w * 0.5, 0), "t": t, "s": Loc.t("Always on the map. Click to see them only when you zoom in.") if on else Loc.t("On the map when you zoom in. Click to always see them.")}
	return tip

const GAP := 17.0
func _places(w2: Callable, here: Vector3, tip: Dictionary, near: float) -> Dictionary:
	## What you have come across so far. Nothing here gives away a place you have not seen. What would lie on top of each other stands side by side.
	var seen := []; var hot_c := Enemies.I.hot_camps(); _any = {}
	for c in Enemies.I.camps: if Geo.where(c.p + Vector3.UP) == 0 and (hot_c.has(c.id) or Game.found.has(str(c.id))): seen.append(["f" + str(c.id), c.p, "camp", hot_c.get(c.id, ""), 1.0, Loc.f("Monster camp, tier {0}", [Enemies.I.tier_of(c, hot_c)])])
	seen.sort_custom(func(p, q): return p[3] != "" and q[3] == "")
	for id in Game.poi.stock: if Game.fog.knows(Game.poi.stock[id].d.p): seen.append(["s%d" % id, Game.poi.stock[id].d.p, "shop", "", 0.45 if Game.poi.shut(id) else 1.0, Loc.t(Game.poi.stock[id].d.n)])
	for id in Game.poi.nodes:
		var d: Dictionary = Game.poi.nodes[id].d
		if KINDS.has(d.t) and Geo.where(d.p + Vector3.UP) == 0 and Game.found.has(str(id)) and not (d.t == "chest" and Game.poi.is_open(id)): seen.append(["f" + str(id), d.p, d.t, "", 0.45 if Game.poi.is_open(id) else 1.0, Loc.t(KINDS[d.t][0])])
	var groups := []; var cells := {}
	for e in seen:
		_any[e[2]] = true; var a := maxf(near, 1.0 if e[3] != "" or pinned(e[2]) or hover == "k:" + e[2] else 0.0); if a < 0.02: continue
		var q: Vector2 = w2.call(e[1]); if not _seen(q, -7.0): continue
		e.append(a); var at := q - area.position + tl * area.size.x * zoom; var cell := Vector2i((at / GAP).floor()); var g := -1      # counted from the corner of the map, so nothing jumps while you drag it
		for i in 9: var j: int = cells.get(cell + Vector2i(i % 3 - 1, i / 3 - 1), -1); if j >= 0 and groups[j].q.distance_to(q) < GAP: g = j; break
		if g < 0: g = groups.size(); groups.append({"q": q, "k": {}}); if not cells.has(cell): cells[cell] = g
		if groups[g].k.has(e[2]): groups[g].k[e[2]].append(e)
		else: groups[g].k[e[2]] = [e]
	for g in groups:
		var n: int = g.k.size(); var i := 0
		if n > 1:
			var w := (n - 1) * GAP + 20.0; g.q.x = clampf(g.q.x, area.position.x + w * 0.5 + 2, area.end.x - w * 0.5 - 2); var a := 0.0; for k in g.k: a = maxf(a, g.k[k][0][6])
			Kit.box(self, Rect2(g.q - Vector2(w * 0.5, 11), Vector2(w, 22)), Kit.q(Color(Kit.INK, 0.62 * a)), Color(0, 0, 0, 0), 0, 11)
		for k in g.k:
			var l: Array = g.k[k]; var e: Array = l[0]; var id: String = e[0]; var q: Vector2 = g.q + Vector2((i - (n - 1) * 0.5) * GAP, 0); i += 1
			if not kb or Pad.live(): hot(id, Rect2(q - Vector2(8, 9), Vector2(16, 18)))      # the keyboard steps between stations and bosses only
			if e[3] != "": draw_arc(q, 12.0 + sin(age * 4.0) * 1.5, 0, TAU, 20, Kit.HOT, 3.5, true)
			glyph(self, q, k, 1.35 if hover == id else 1.0, e[4] * e[6]); if l.size() > 1: Kit.text(self, q + Vector2(7, 11), str(l.size()), 12, Color(1, 1, 1, e[6]), "num", 1, 0.0, 5)
			if hover == id:
				var dy: float = e[1].y - here.y; var s := Loc.f("{0} m away", [int(here.distance_to(e[1]))])
				if absf(dy) > 7.0: s += "   " + (Loc.f("{0} m above you", [int(dy)]) if dy > 0.0 else Loc.f("{0} m below you", [int(-dy)]))
				if k == "shop": var need: int = Game.poi.shut(int(id.substr(1))); if need: s = Pois.shut_text(need) + "   " + s
				if e[3] != "": s = Loc.f("Tougher since {0} fell, with a better prize", [Loc.t(Geo.BOSS_NAME[e[3]])]) + "   " + s
				tip = {"p": q, "t": e[5], "s": s}
	return tip
