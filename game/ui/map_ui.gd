class_name MapUi
extends Control
## World map, boss checklist and metro travel.
var travel := false
var mouse := Vector2.ZERO
var tex: Texture2D
var spots: Array = []

func _ready() -> void: set_anchors_and_offsets_preset(PRESET_FULL_RECT); visible = false; tex = load("res://data/map_ui.webp")
func open(t: bool) -> void: travel = t; visible = true
func close() -> void: visible = false
func _process(_d: float) -> void: if visible: queue_redraw()

func _draw() -> void:
	var S := size; draw_rect(Rect2(Vector2.ZERO, S), Color(0.04, 0.03, 0.09, 0.88)); spots.clear()
	var m := S.y - 90.0; var o := Vector2(S.x * 0.5 - m * 0.5 - 150, 45); Kit.box(self, Rect2(o - Vector2(6, 6), Vector2(m + 12, m + 12)), Kit.INK, Color(1, 1, 1, 0.3), 3, 12); draw_texture_rect(tex, Rect2(o, Vector2(m, m)), false)
	var w2 := func(p: Vector3) -> Vector2: return o + (Vector2(p.x, p.z) + Vector2(1024, 1024)) / 2048.0 * m
	for i in 7:
		var c: Vector2 = Geo.CITY if i == 6 else Geo.TOWNS[i].p; Kit.text(self, w2.call(Vector3(c.x, 0, c.y + 78)), Geo.BIOME_NAME[i].to_upper(), 16, Color(1, 1, 1, 0.9), "head", 1, -1, 6)
	for id in Game.poi.stock: var q: Vector2 = w2.call(Game.poi.stock[id].d.p); Kit.box(self, Rect2(q - Vector2(9, 9), Vector2(18, 18)), Color("ff8ac0"), Kit.INK, 2, 5); Kit.text(self, q + Vector2(0, 6), "$", 15, Kit.INK, "bold", 1)
	for id in Game.poi.nodes:
		var d: Dictionary = Game.poi.nodes[id].d; var q: Vector2 = w2.call(d.p)
		if d.t == "station":
			var known: bool = Game.stations.has(str(id)); var h := known and travel and mouse.distance_to(q) < 16
			draw_circle(q, 11 if h else 8.5, Kit.INK); draw_circle(q, 9 if h else 6.5, Color("5cf2ff") if known else Color(0.4, 0.45, 0.5))
			if known: spots.append([q, d])
			if h: Kit.text(self, q + Vector2(0, -16), d.n, 18, Color.WHITE, "bold", 1, -1, 6)
		elif d.t == "beacon":
			var dn: bool = Game.bosses_down.has(d.boss); draw_circle(q, 13, Kit.INK); draw_circle(q, 10.5, Kit.SUN if dn else Color("ff3048")); if dn: draw_polyline(PackedVector2Array([q + Vector2(-5, 0), q + Vector2(-1, 4), q + Vector2(5, -4)]), Kit.INK, 3.0, true)
			else: Kit.text(self, q + Vector2(0, 6), "!", 17, Color.WHITE, "bold", 1)
	for q in Game.puppets.values(): draw_circle(w2.call(q.global_position), 8, Kit.INK); draw_circle(w2.call(q.global_position), 6, Game.HERO_COLORS[q.color % 8])
	var p := Game.player; var c: Vector2 = w2.call(p.global_position); var f := Vector2.UP.rotated(-p.yaw); var s := f.orthogonal()
	draw_circle(c, 15 + sin(Fx.I.now * 5) * 2, Color(1, 1, 1, 0.25)); draw_colored_polygon(PackedVector2Array([c + f * 14, c - f * 9 + s * 9, c - f * 4, c - f * 9 - s * 9]), Color.WHITE)
	var x := o.x + m + 46; var y := 92.0
	Kit.text(self, Vector2(x, y), "METRO MAP" if travel else "WORLD MAP", 36, Color.WHITE, "head"); y += 30
	Kit.text(self, Vector2(x, y), "Click a blue station to ride there." if travel else "Find metro stations to travel.", 16, Kit.SUN if travel else Kit.DIM); y += 46
	Kit.text(self, Vector2(x, y), "WORLD BOSSES", 20, Kit.HOT, "head"); y += 30
	for a in Geo.ARENAS:
		var dn: bool = Game.bosses_down.has(a.boss); var lock: bool = a.boss == "algorithm" and Game.tier() < 5 and not dn
		draw_circle(Vector2(x + 8, y - 6), 7, Kit.SUN if dn else Color(1, 0.2, 0.3, 0.9 if not lock else 0.3)); Kit.text(self, Vector2(x + 26, y), Geo.BOSS_NAME[a.boss], 18, Color.WHITE if not lock else Kit.DIM, "bold"); Kit.text(self, Vector2(x + 26, y + 19), "Defeated" if dn else ("Wakes when the other five fall" if lock else Geo.BIOME_NAME[a.b]), 14, Kit.SUN if dn else Kit.DIM); y += 50
	y += 14; Kit.text(self, Vector2(x, y), "PERKS", 20, Kit.HOT, "head"); y += 26
	if Game.perks.is_empty(): Kit.text(self, Vector2(x, y), "Bosses grant one each.", 15, Kit.DIM)
	for k in Game.perks: Kit.text(self, Vector2(x, y), Game.PERKS[k][0], 16, Color.WHITE, "bold"); Kit.text(self, Vector2(x + 160, y), Game.PERKS[k][1], 13, Kit.DIM); y += 22

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouse: mouse = e.position
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if travel:
			for s in spots:
				if s[0].distance_to(mouse) < 18:
					if Game.boss and Game.boss.position.distance_to(Game.player.position) < 90: Game.toast("Not during a boss fight", Color("ff7a7a")); return
					Game.ui.close_all(); Game.player.teleport(s[1].p + Vector3(0, 0.4, 2.6)); Sfx.play("pad", -4.0); return
		accept_event()
