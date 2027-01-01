class_name RideUi
extends Scr
## The metro ride: doors shut, the train leaves the country you are in, crosses over to the one you picked, doors open.
## It runs through the real world (see Metro), so this only keeps the time, moves the camera and draws what lies on top.
const SHUT := 0.42; const CUT := 2.55; const LAST := 4.55; const END := 5.45      # seconds: doors closed, inside the carriage, doors closed again, over
const AWAY := [-25.0, 155.0]; const HOME := [-100.0, 25.0]      # what has to be free along the line at either end

var cam: Camera3D; var metro: Metro
var from := {}; var to := {}; var t := 0.0; var stage := 0; var x := 0.0; var away := Transform3D(); var home := Transform3D()
func on() -> bool: return visible

func open(a: Dictionary, b: Dictionary) -> void:
	## a and b are stations: {n, p}
	from = {"n": a.n, "b": World.I.biome(a.p.x, a.p.z, a.p.y), "p": a.p}; to = {"n": b.n, "b": World.I.biome(b.p.x, b.p.z, b.p.y), "p": b.p}; t = 0.0; stage = 0; show_up(); Sfx.play("doors", -2.0)
	away = Metro.way(from.p, AWAY[0], AWAY[1]); Game.player.iframe = END + 2.5

func close() -> void:
	if not visible: return
	if stage < 2: _go()
	visible = false; _off()

func _go() -> void: Game.player.teleport(to.p + Vector3(0, 0.4, 2.6), true); Game.player.velocity = Vector3.ZERO

func _on() -> void:
	## Behind closed doors: everybody gets on.
	home = Metro.way(to.p, HOME[0], HOME[1]); metro = Metro.new(); World.I.add_child(metro); metro.board(from.p, to.p); metro.lay(away, AWAY[0] - 90.0, AWAY[1] + 45.0)
	if cam == null: cam = Camera3D.new(); cam.far = 1500.0; cam.near = 0.1; add_child(cam)
	cam.make_current(); Game.ui.hud.modulate.a = 0.0; x = 0.0; Sfx.play("train", -3.0)

func _off() -> void:
	if metro == null: return
	metro.queue_free(); metro = null; Game.ui.hud.modulate.a = 1.0; World.I.air_by = Vector3.ZERO
	if cam.current and Game.player: Game.player.cam.make_current()

func _process(d: float) -> void:
	super(d)
	if not visible: return
	d = minf(d, 0.05); t += d
	if t >= SHUT and stage == 0: stage = 1; _on()
	if stage in [1, 2]:
		var cut := t >= CUT and stage == 1
		if cut: stage = 2; x = -72.0; metro.lay(home, HOME[0] - 60.0, HOME[1] + 60.0); _go(); Sfx.play("chime", -5.0)
		var v := 62.0 if stage == 1 else 46.0 * smoothstep(LAST + 0.3, CUT + 0.6, t) + 5.0; x += d * v
		metro.train.position = Vector3(x, sin(t * 21.0) * 0.012, 0); metro.live(d, t, v / 62.0); metro.near.visible = stage == 1; metro.hero.parts.head.rotation.y = 0.5 * smoothstep(CUT + 0.5, CUT + 1.0, t) - 0.25
		var w := metro.transform; var ahead := w.basis.x * v * 0.5      # rain and snow have to fall where the train will be
		if stage == 1: var u := smoothstep(SHUT, CUT, t); cam.fov = 52.0; cam.look_at_from_position(w * Vector3(x + lerpf(22.0, 9.0, u), lerpf(0.4, 3.6, u), lerpf(13.0, 17.5, u)), w * Vector3(x + lerpf(6.0, 1.0, u), 1.5, 0)); World.I.air_by = ahead * 0.6 - w.basis.x * 8.0 - w.basis.z * 10.0
		else: var u := smoothstep(CUT, LAST, t); cam.fov = 40.0; cam.look_at_from_position(w * Vector3(x + lerpf(-0.5, 0.9, u), 1.62, 4.7), w * Vector3(x + lerpf(-0.2, 0.55, u), 1.35, -1.0)); World.I.air_by = ahead - w.basis.z * 30.0      # and not in the carriage
		World.I.cam_pos = cam.global_position
		if cut: World.I.settle()
	if t >= LAST + SHUT * 0.8 and stage == 2: stage = 3; _off(); Sfx.play("doors", -2.0); Game.player.rig.rotation.y = Game.player.yaw
	if t >= END: Game.ui.close_all()

func skip() -> void: if t > SHUT and t < LAST: t = LAST; Sfx.play("doors", -6.0)
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed: skip()
	accept_event()
func _unhandled_key_input(e: InputEvent) -> void:
	if visible and e.pressed and not e.echo and e.physical_keycode in [KEY_SPACE, KEY_F, KEY_ENTER, KEY_ESCAPE, KEY_TAB]: skip()

func shut() -> float:
	## How far the doors are closed, 0..1.
	if t < SHUT: return smoothstep(0.0, SHUT * 0.85, t)
	if t < LAST: return 1.0 - smoothstep(SHUT + 0.12, SHUT + 0.5, t)
	return smoothstep(LAST, LAST + SHUT * 0.75, t) * (1.0 - smoothstep(END - 0.42, END, t))

func _draw() -> void:
	hots.clear(); var S := size
	if stage in [1, 2]:
		var bar := S.y * 0.105; draw_rect(Rect2(0, 0, S.x, bar), Kit.INK); draw_rect(Rect2(0, S.y - bar * 1.25, S.x, bar * 1.25), Kit.INK)
		# the line, and where on it we are
		var y := S.y - bar * 0.72; var a := Vector2(S.x * 0.24, y); var b := Vector2(S.x * 0.76, y); var u := smoothstep(SHUT, LAST, t); var ca: Color = Geo.BIOME_COLOR[from.b]; var cb: Color = Geo.BIOME_COLOR[to.b]
		draw_line(a, b, Color(1, 1, 1, 0.16), 9.0, true); draw_line(a, a.lerp(b, u), Kit.HOT, 9.0, true); Kit.stop(self, a, 9.0, ca, 1.0); Kit.stop(self, b, 9.0, cb, 1.0 if u > 0.98 else 0.0)
		var p := a.lerp(b, u); Kit.box(self, Rect2(p.x - 27, y - 14, 54, 28), Kit.INK, Color(0, 0, 0, 0), 0, 11); Kit.box(self, Rect2(p.x - 23, y - 10, 46, 20), Kit.SUN, Color(0, 0, 0, 0), 0, 7); Kit.box(self, Rect2(p.x + 6, y - 6, 9, 12), Kit.INK, Color(0, 0, 0, 0), 0, 3)
		for q in [[from, a, 2, -26.0], [to, b, 0, 26.0]]: Kit.text(self, q[1] + Vector2(q[3], 1), Pois.place(q[0].n), 19, Color.WHITE, "bold", q[2], S.x * 0.2); Kit.text(self, q[1] + Vector2(q[3], 21), Loc.f("Level {0}", [Floors.wild(q[0].b) + 1]) + "   " + Loc.t(Geo.BIOME_NAME[q[0].b]), 14, Geo.BIOME_COLOR[q[0].b].lightened(0.35), "bold", q[2], S.x * 0.2)
		if stage == 2: Kit.text(self, Vector2(S.x * 0.5, bar * 0.64), Loc.f("Next stop: {0}", [Pois.place(to.n)]), 26, Color(1, 1, 1, smoothstep(CUT, CUT + 0.3, t)), "head", 1, S.x * 0.6)
		Kit.keys(self, Vector2(S.x - 34, bar * 0.5), [[Pad.cap("Space"), Loc.t("Skip")]], 0.8, 2)
	var c := shut()
	if c > 0.001:
		for s in [-1, 1]:
			var w := S.x * 0.5; var r := Rect2(-w * (1.0 - c) if s < 0 else S.x - w * c, 0, w, S.y); draw_rect(r, Kit.SUN); draw_rect(Rect2(r.position.x, S.y * 0.70, w, 26), Kit.HOT); draw_rect(Rect2(r.position.x, S.y * 0.70 + 26, w, S.y), Color("e8b020"))
			Kit.box(self, Rect2(r.position + Vector2(w * 0.2, S.y * 0.13), Vector2(w * 0.6, S.y * 0.47)), Kit.INK, Color("e0a020"), 10, 46); var g := Rect2(r.position + Vector2(w * 0.2, S.y * 0.13), Vector2(w * 0.6, S.y * 0.47)); draw_colored_polygon(PackedVector2Array([g.position + Vector2(g.size.x * 0.55, 14), g.position + Vector2(g.size.x * 0.75, 14), g.position + Vector2(g.size.x * 0.42, g.size.y - 14), g.position + Vector2(g.size.x * 0.22, g.size.y - 14)]), Color(1, 1, 1, 0.07))
			var ex := r.end.x - 13 if s < 0 else r.position.x; draw_rect(Rect2(ex, 0, 13, S.y), Kit.INK)
