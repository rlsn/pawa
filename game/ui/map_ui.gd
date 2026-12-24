class_name MapUi
extends Scr
## World map, boss line and metro travel.
var travel := false
var tex: Texture2D
var zoom := 1.0

func _ready() -> void: super(); tex = load("res://data/map_ui.webp")
func open(t: bool) -> void: travel = t; show_up()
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
	Kit.box(self, Rect2(o - Vector2(6, 6), Vector2(m + 12, m + 12)), col, Color(0, 0, 0, 0), 0, 16); draw_texture_rect(Realms.I.tex[r], Rect2(o, Vector2(m, m)), false)
	var w2 := func(p: Vector3) -> Vector2: return o + (Vector2(p.x, p.z) - Geo.REALMS[r].c + Vector2.ONE * Geo.RHALF) / (Geo.RHALF * 2.0) * m
	var a: Dictionary = Geo.hidden(r); var dn: bool = Game.bosses_down.has(a.boss)
	for id in Game.poi.nodes:
		var d: Dictionary = Game.poi.nodes[id].d; if Geo.realm_at(d.p.x, d.p.z) != r: continue
		var q: Vector2 = w2.call(d.p)
		match d.t:
			"exit": Kit.stop(self, q, 9.0, Color("4dffd2"), 1.0); Kit.text(self, q + Vector2(0, 26), Loc.t("Way out"), 15, Color.WHITE, "bold", 1, 0.0, 5)
			"beacon": draw_circle(q, 16, Kit.INK, true, -1, true); draw_circle(q, 13, Kit.SUN if dn else Color("ff3048"), true, -1, true); _mark(q, dn, 1.1)
			"gacha": draw_circle(q, 7, Kit.INK, true, -1, true); draw_circle(q, 5, Color("ff8ac0"), true, -1, true)
			"chest": if not Game.poi.opened.has(id) and Vector2(d.p.x - Game.player.global_position.x, d.p.z - Game.player.global_position.z).length() < 75.0: draw_circle(q, 6, Kit.INK, true, -1, true); draw_circle(q, 4, Color("ffe07a"), true, -1, true)
	if r == 3: for v in Realms.I.vents: var q: Vector2 = w2.call(v); draw_circle(q, 7, Color("8fe8ff", 0.35), true, -1, true); draw_circle(q, 4, Color("d8fbff"), true, -1, true)
	for q in Game.puppets.values(): if Geo.realm_at(q.global_position.x, q.global_position.z) == r: var v: Vector2 = w2.call(q.global_position); draw_circle(v, 9, Kit.INK, true, -1, true); draw_circle(v, 6.5, Game.HERO_COLORS[q.color % Game.HERO_COLORS.size()], true, -1, true); Kit.text(self, v + Vector2(0, -14), q.pname, 14, Color.WHITE, "bold", 1, 0.0, 5)
	_me(w2.call(Game.player.global_position))
	var x := o.x + m + 52; var y := o.y + 44.0; var bw := S.x - x - 36.0; Kit.text(self, Vector2(x, y), Loc.t(Geo.BIOME_NAME[b]), 46, Color.WHITE, "head", 0, bw); y += 32
	Kit.text(self, Vector2(x, y), Loc.f("Level {0}", [Geo.LEVEL[b] + 1]) + "   " + Loc.t(Geo.BIOME_SUB[b]), 17, col.lightened(0.35), "bold", 0, bw); y += 44
	draw_circle(Vector2(x + 13, y), 14, Kit.INK, true, -1, true); draw_circle(Vector2(x + 13, y), 11, Kit.SUN if dn else Color("ff3048"), true, -1, true); _mark(Vector2(x + 13, y), dn, 0.9); Kit.text(self, Vector2(x + 40, y + 1), Loc.t(Geo.BOSS_NAME[a.boss]), 20, Color.WHITE, "bold", 0, bw - 42); Kit.text(self, Vector2(x + 40, y + 18), Loc.t("Defeated") if dn else Loc.t(Geo.BOSS_SUB[a.boss]), 14, Kit.SUN if dn else Kit.DIM, "body", 0, bw - 42); y += 56
	var wk: String = Weather.I.kind[b]; var wd: Dictionary = Weather.K[wk]; draw_circle(Vector2(x + 13, y), 15, Color("2a2440"), true, -1, true); draw_texture_rect(Icons.tex("w_" + wk), Rect2(x + 3, y - 10, 20, 20), false); Kit.text(self, Vector2(x + 40, y + 6), Loc.t(wd.n), 20, wd.c.lightened(0.3), "bold", 0, bw - 42); y += 38
	y += Kit.wrap(self, Vector2(x, y), Loc.t(wd.d), bw, 16, Color(1, 1, 1, 0.85)) + 24; Kit.wrap(self, Vector2(x, y), Loc.t(Realms.HINT[r]), bw, 16, Kit.SUN)
	Kit.keys(self, Vector2(S.x - 36, S.y - 44), [["M", Loc.t("Close")]], 1.0, 2)

func _me(c: Vector2) -> void:
	var f := Vector2.UP.rotated(-Game.player.yaw); var s := f.orthogonal(); draw_circle(c, 20 + sin(age * 5) * 4, Color(1, 1, 1, 0.3), true, -1, true); draw_colored_polygon(PackedVector2Array([c + f * 21, c - f * 14 + s * 14, c - f * 7, c - f * 14 - s * 14]), Kit.INK); draw_colored_polygon(PackedVector2Array([c + f * 15, c - f * 9 + s * 9, c - f * 4, c - f * 9 - s * 9]), Color.WHITE)

func _draw() -> void:
	var hid := Geo.realm_at(Game.player.global_position.x, Game.player.global_position.z) if Game.player else 0
	if hid > 0: _hidden(hid); return
	hots.clear(); var S := size; var e := rise(); draw_rect(Rect2(Vector2.ZERO, S), Color(Kit.INK, 0.90 * e))
	var pw := clampf(S.x * 0.30, 380.0, 470.0); var m := minf(S.y - 80.0, S.x - pw - 100.0); var o := Vector2(40, (S.y - m) * 0.5)
	Kit.box(self, Rect2(o - Vector2(6, 6), Vector2(m + 12, m + 12)), Color.WHITE, Color(0, 0, 0, 0), 0, 16); draw_texture_rect(tex, Rect2(o, Vector2(m, m)), false, Color(0.93, 0.93, 0.97))
	var w2 := func(p: Vector3) -> Vector2: return o + (Vector2(p.x, p.z) + Vector2.ONE * Geo.HALF) / (Geo.HALF * 2.0) * m
	var tip := {}
	# metro lines join the towns, spurs run out to the arenas
	var st := {}
	for id in Game.poi.nodes: var d: Dictionary = Game.poi.nodes[id].d; if d.t == "station": st[d.n] = w2.call(d.p)
	var link := func(a: String, b: String, c: Color) -> void:
		if not st.has(a) or not st.has(b): return
		var p: Vector2 = st[a]; var q: Vector2 = st[b]; var d := q - p; var k := minf(absf(d.x), absf(d.y)); var mid := p + Vector2(signf(d.x) * k, signf(d.y) * k); if absf(d.x) > absf(d.y): mid = p + Vector2(d.x - signf(d.x) * k, 0)
		else: mid = p + Vector2(0, d.y - signf(d.y) * k)
		var line := PackedVector2Array([p, mid, q]); Kit.track(self, line, Color(Kit.INK, 0.85), 9.0); Kit.track(self, line, c, 5.0)
	for i in Geo.TOWNS.size() - 1: link.call(Geo.TOWNS[i].n, Geo.TOWNS[i + 1].n, Kit.SUN)          # one line, by level
	link.call(Geo.TOWNS[-1].n, "City Plaza", Kit.HOT); link.call("City Plaza", "North Terminal", Kit.HOT)
	for a in Geo.ARENAS: if a.boss != "algorithm": link.call(Geo.town(a.b).n, Geo.BOSS_NAME[a.boss] + " Outskirts", Kit.ICE)
	for id in Game.poi.stock:
		var q: Vector2 = w2.call(Game.poi.stock[id].d.p) + Vector2(-19, 0); var h := hot("s%d" % id, Rect2(q - Vector2(12, 12), Vector2(24, 24))); Kit.box(self, Rect2(q - Vector2(10, 10), Vector2(20, 20)).grow(h * 3), Color("ff8ac0"), Kit.INK, 3, 6); draw_texture_rect(Icons.tex("coin"), Rect2(q - Vector2(6, 6), Vector2(12, 12)), false)
		if hover == "s%d" % id: tip = {"p": q, "t": Loc.t(Game.poi.stock[id].d.n), "s": Loc.t("Shop")}
	for id in Game.poi.nodes:
		var d: Dictionary = Game.poi.nodes[id].d; var q: Vector2 = w2.call(d.p); if d.p.x > 1900.0: continue
		if d.t == "station":
			var known: bool = Game.stations.has(d.n); var h := hot("t%d" % id, Rect2(q - Vector2(14, 14), Vector2(28, 28)), _ride.bind(d) if known and travel else Callable()); var pulse := (0.5 + 0.5 * sin(age * 5.0)) * 4.0 if known and travel else 0.0
			if pulse > 0.0: draw_circle(q, 13 + pulse, Color(Kit.ICE, 0.35), true, -1, true)
			Kit.stop(self, q, (8.5 if known else 6.0) + h * 4, Kit.ICE if known else Color("8b87a0"), 1.0 if known else 0.0)
			if hover == "t%d" % id: tip = {"p": q, "t": Pois.place(d.n), "s": (Loc.t("Click to ride") if travel else Loc.t("Ride from any metro station")) if known else Loc.t("Visit this station once to unlock it")}
		elif d.t == "beacon":
			var dn: bool = Game.bosses_down.has(d.boss); var h := hot("b" + d.boss, Rect2(q - Vector2(16, 16), Vector2(32, 32))); draw_circle(q, 15 + h * 3, Kit.INK, true, -1, true); draw_circle(q, 12 + h * 3, Kit.SUN if dn else Color("ff3048"), true, -1, true); _mark(q, dn, 1.0)
			if hover == "b" + d.boss: tip = {"p": q, "t": Loc.t(Geo.BOSS_NAME[d.boss]), "s": Loc.t(Geo.BOSS_SUB[d.boss])}
	var put: Array[Rect2] = []
	for i in Geo.MAIN:
		var city: bool = i == Geo.B.CITY; var c: Vector2 = Geo.CITY if city else Geo.town(i).p; var q: Vector2 = w2.call(Vector3(c.x, 0, c.y)) + Vector2(0, 34 if not city else 56); var t := Loc.t(Geo.BIOME_NAME[i]); var n := str(Geo.LEVEL[i] + 1); var w := Kit.width(t, 15, "bold") + 44; q.x = clampf(q.x, o.x + w * 0.5 + 4, o.x + m - w * 0.5 - 4)
		var box := Rect2(q.x - w * 0.5, q.y - 13, w, 26); if put.any(func(z): return z.intersects(box)): q.y -= 68.0; box.position.y -= 68.0      # above the station instead
		put.append(box)
		Kit.box(self, Rect2(q.x - w * 0.5, q.y - 13, w, 26), Color(1, 1, 1, 0.94), Color(0, 0, 0, 0), 0, 8); Kit.box(self, Rect2(q.x - w * 0.5 + 3, q.y - 10, 24, 20), Geo.BIOME_COLOR[i].darkened(0.42), Color(0, 0, 0, 0), 0, 6); Kit.text(self, Vector2(q.x - w * 0.5 + 15, q.y + 5), n, 14, Color.WHITE, "num", 1); Kit.text(self, q + Vector2(13, 5), t, 15, Kit.INK, "bold", 1)
		var wk: String = Weather.I.kind[i]; var wd: Dictionary = Weather.K[wk]; var wc := Vector2(q.x + w * 0.5 + 8, q.y); draw_circle(wc, 14, Kit.INK, true, -1, true); draw_texture_rect(Icons.tex("w_" + wk), Rect2(wc - Vector2(9, 9), Vector2(18, 18)), false)
		if hot("bio%d" % i, Rect2(q.x - w * 0.5, q.y - 13, w, 26)) > 0.0 and hover == "bio%d" % i: tip = {"p": q + Vector2(0, -8), "t": t, "s": Loc.f("Level {0}", [Geo.LEVEL[i] + 1]) + "   " + Loc.t(Geo.BIOME_SUB[i]) + "\n" + Loc.f("{0}, then {1}", [Loc.t(wd.n), Loc.t(Weather.K[Weather.I.next[i]].n)]) + "\n" + Loc.t(wd.d)}
	for q in Game.puppets.values(): if q.global_position.x < 1900.0: var v: Vector2 = w2.call(q.global_position); draw_circle(v, 9, Kit.INK, true, -1, true); draw_circle(v, 6.5, Game.HERO_COLORS[q.color % Game.HERO_COLORS.size()], true, -1, true); Kit.text(self, v + Vector2(0, -14), q.pname, 14, Color.WHITE, "bold", 1, 0.0, 5)
	var p := Game.player; _me(w2.call(p.global_position))
	# side board
	var x := o.x + m + 52; var y := o.y + 44.0; var bw := S.x - x - 36.0
	Kit.text(self, Vector2(x, y), Loc.t("Metro") if travel else Loc.t("World map"), 46, Color.WHITE, "head", 0, bw); y += 34
	Kit.text(self, Vector2(x, y), Loc.t("Pick a blue station and you're there.") if travel else Loc.t("Find metro stations to travel between them."), 17, Kit.SUN if travel else Kit.DIM, "bold", 0, bw); y += 54
	var nb := Geo.ARENAS.size(); var lh := clampf((S.y - 400.0) / nb, 34.0, 46.0); draw_line(Vector2(x + 13, y), Vector2(x + 13, y + lh * (nb - 1)), Kit.HOT, 7.0)
	for a in Geo.ARENAS:
		var dn: bool = Game.bosses_down.has(a.boss); var lock: bool = a.boss == "algorithm" and Game.finale_locked(); var k := "b" + str(a.boss); var on := hover == k
		draw_circle(Vector2(x + 13, y), 14, Kit.INK, true, -1, true); draw_circle(Vector2(x + 13, y), 11, Kit.SUN if dn else (Color("6b6780") if lock else Color("ff3048")), true, -1, true); _mark(Vector2(x + 13, y), dn, 0.9)
		Kit.text(self, Vector2(x + 40, y + 1), Loc.t(Geo.BOSS_NAME[a.boss]), 18, Kit.SUN if on else (Color.WHITE if not lock else Kit.DIM), "bold", 0, bw - 42)
		Kit.text(self, Vector2(x + 40, y + 16), Loc.t("Defeated") if dn else (Loc.t("Wakes when all the others have fallen") if lock else Loc.f("Level {0}   {1}   {2} m", [Geo.LEVEL[a.b] + 1, Loc.t(Geo.BIOME_NAME[a.b]), int(Vector2(p.global_position.x, p.global_position.z).distance_to(a.p))])), 13, Kit.SUN if dn else Kit.DIM, "body", 0, bw - 42); y += lh
	y += 12; Kit.text(self, Vector2(x, y), Loc.t("Perks"), 24, Color.WHITE, "head"); y += 14
	if Game.perks.is_empty(): Kit.text(self, Vector2(x, y + 14), Loc.t("Every boss you beat grants one."), 16, Kit.DIM, "body", 0, bw)
	var pz := 50.0; while pz > 26.0 and y + ceilf(Game.perks.size() / floorf((bw + 8) / (pz + 8))) * (pz + 8) > S.y - 66.0: pz -= 2.0
	var per := int((bw + 8) / (pz + 8))
	for i in Game.perks.size():
		var k: String = Game.perks[i]; var r := Rect2(x + (i % per) * (pz + 8), y + int(i / per) * (pz + 8), pz, pz); hot("pk" + k, r); Kit.box(self, r, Color("f7f5ff"), Color(0, 0, 0, 0), 0, 10); draw_circle(r.get_center(), pz * 0.42, Kit.INK, true, -1, true); draw_texture_rect(Icons.tex(OverUi.icon(k)), r.grow(-pz * 0.22), false)
		if hover == "pk" + k: tip = {"p": r.position + Vector2(pz * 0.5, -4), "t": Loc.t(Game.PERKS[k][0]), "s": Loc.t(Game.PERKS[k][1])}
	Kit.keys(self, Vector2(S.x - 36, S.y - 44), [["M", Loc.t("Close")]], 1.0, 2)
	if not tip.is_empty():
		var w := minf(maxf(Kit.width(tip.t, 20, "bold"), Kit.width(tip.s, 15)) + 40, 380.0); var th := Kit.wrap_h(tip.s, w - 38, 15); var h := 44.0 + th; var q := Vector2(clampf(tip.p.x - w * 0.5, 10, S.x - w - 10), tip.p.y - h - 24 if tip.p.y > h + 46 else tip.p.y + 24)
		Kit.box(self, Rect2(q, Vector2(w, h)), Kit.INK, Color.WHITE, 2, 10); Kit.text(self, q + Vector2(20, 28), tip.t, 20, Color.WHITE, "bold"); Kit.wrap(self, q + Vector2(20, 50), tip.s, w - 38, 15, Kit.SUN)

func _mark(q: Vector2, dn: bool, k: float) -> void:
	if dn: draw_polyline(PackedVector2Array([q + Vector2(-6, 0) * k, q + Vector2(-1, 5) * k, q + Vector2(6, -5) * k]), Kit.INK, 3.5, true)
	else:       # a little skull
		draw_circle(q + Vector2(0, -1.5) * k, 6.2 * k, Color.WHITE, true, -1, true); draw_rect(Rect2(q + Vector2(-3.4, 2) * k, Vector2(6.8, 5) * k), Color.WHITE); draw_circle(q + Vector2(-2.4, -1) * k, 1.8 * k, Kit.INK, true, -1, true); draw_circle(q + Vector2(2.4, -1) * k, 1.8 * k, Kit.INK, true, -1, true)
