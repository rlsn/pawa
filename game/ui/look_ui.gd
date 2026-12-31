class_name LookUi
extends Scr
## The wardrobe: you on a turntable, and every option shown on you before you pick it. What has to be earned first hangs there
## behind a padlock, and the last page lists all of it, see Feats.
const TABS := ["Outfit", "Hair", "Hat", "Face", "On your back", "Feats"]
const FEATS := 5
const ROWS := [["Main colour", -1], ["Skin", Look.SKIN], ["Hair", Look.HAIR_COL], ["Trousers", Look.LEGS], ["On your back", Look.BACK_COL], ["Glow", Look.GLOW]]

var tab := 0
var vp: SubViewport; var cam: Camera3D; var rig: Rig; var base: MeshInstance3D
var turn := 0.0; var goal := 0.0; var grab := -1.0; var focus := Vector3(0, 1.0, 2.5); var walk := 0.0; var dressed := 9.0
var booth: SubViewport; var bcam: Camera3D; var sitter: Rig; var sit := 0; var shown := ""; var thumbs := {}; var queue: Array = []
var back := "title"

func _ready() -> void:
	super(); vp = MuseumUi.room(self, Vector2i(512, 512)); cam = vp.get_node("cam"); booth = MuseumUi.room(self, Vector2i(160, 160)); bcam = booth.get_node("cam")
	base = MeshInstance3D.new(); var m := Mk.new(); m.cyl(Vector3(0, -0.09, 0), 0.8, 0.8, 0.18, Color("3a3163"), 40); m.cyl(Vector3(0, -0.26, 0), 0.92, 0.92, 0.18, Color("282148"), 40); m.torus(Vector3(0, -0.01, 0), 0.8, 0.025, Color(1, 1, 1, 0), 40, 5)
	base.mesh = m.mesh(); base.material_override = MuseumUi.mat_of(Kit.HOT); vp.get_node("hall").add_child(base)

func open(from: String) -> void: back = from; show_up(); get_viewport().disable_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; turn = 0.0; _go(0); _dress()
func close() -> void:
	if not visible: return
	visible = false; get_viewport().disable_3d = false; vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; booth.render_target_update_mode = SubViewport.UPDATE_DISABLED; Game.save()

func _go(i: int) -> void: tab = i; turn = wrapf(turn, -PI, PI); _face(i); if trying >= 0: trying = -1; _dress()
func _face(slot: int) -> void: goal = PI * 0.86 if slot == Look.BACK else 0.0
var trying := -1         # the feat you point at: you see yourself with what it brings
func _prize() -> Array: return Feats.LIST[trying][5] if trying >= 0 else [Look.OUTFIT, 0]
func _try() -> void:
	var i := int(hover.trim_prefix("f")) if tab == FEATS and hover.length() > 1 and hover[0] == "f" else -1
	if i == trying: return
	trying = i; _dress(); if i >= 0: _face(_prize()[0])
func _dress() -> void:
	if rig: rig.queue_free()
	var old := rig; var l := Game.look.duplicate(); if trying >= 0 and _prize()[0] != Feats.DANCE: l[_prize()[0]] = _prize()[1]
	rig = Look.hero(Game.color, l); rig.act = _prize()[1] if trying >= 0 and _prize()[0] == Feats.DANCE else -1; vp.get_node("hall").add_child(rig); dressed = 0.0
	if old: rig.spin = old.spin; rig.t = old.t; rig.wind = old.wind
	rig.animate(0.0, 0.0)

func _wear(slot: int, i: int) -> void:
	if slot >= 0 and slot < Look.SKIN and Feats.locked(slot, i): Sfx.play("deny", -8.0); return
	if slot < 0: Game.color = i
	else: Game.look[slot] = i
	if slot < 0 or slot >= Look.SKIN: _face(Look.BACK if slot == Look.BACK_COL else tab)      # look at what you are painting
	_dress(); Game.ui.on_color.call()
func _surprise() -> void: Game.color = randi() % Game.HERO_COLORS.size(); Game.look = Look.random(true); _dress(); Game.ui.on_color.call()

func _process(d: float) -> void:
	super(d)
	if not visible: return
	walk += d; dressed += d; _try()
	if held != "stage": grab = -1.0; turn = lerpf(turn, goal, 1.0 - exp(-d * 4.0)) if absf(turn - goal) > 0.01 and grab < 0.0 and not _free else turn
	rig.position = Vector3.ZERO; rig.rotation = Vector3(0, PI - 0.45 + turn, 0); var pop := exp(-dressed * 9.0); rig.scale = Vector3(1.0 + pop * 0.12, 1.0 - pop * 0.10, 1.0 + pop * 0.12)
	var beat := fmod(walk, 8.0); rig.animate(d, 0.0 if rig.act >= 0 else 8.0 * (smoothstep(3.0, 3.6, beat) * smoothstep(7.4, 6.8, beat) if tab != Look.BACK and _prize()[0] != Look.BACK else smoothstep(0.0, 1.0, walk)))
	# close on the head for what sits on it, further away for the rest
	var want: Vector3 = [Vector3(0, 1.04, 5.9), Vector3(0, 1.62, 3.9), Vector3(0, 1.70, 4.1), Vector3(0, 1.62, 3.7), Vector3(0, 1.18, 6.6), Vector3(0, 1.18, 6.6)][tab if trying < 0 or _prize()[0] < 0 else _prize()[0]]; focus = focus.lerp(want, 1.0 - exp(-d * 6.0))
	cam.look_at_from_position(Vector3(0, focus.y + focus.z * 0.10, focus.z), Vector3(0, focus.y, 0)); _booth()

var _free := false       # they turned it themselves
func _turn(v: float) -> void:
	if grab >= 0.0: turn += (v - grab) * 5.0; _free = true
	grab = v

func _booth() -> void:
	## One small picture of you per option.
	var l := Game.look.duplicate(); var all := tab == FEATS; if not all: l[tab] = 0
	var key := "%d %d %s" % [tab, Game.color, l]
	if key != shown:
		shown = key; thumbs.clear(); queue = range(Feats.LIST.size() if all else Look.size(tab)); sit = 0
		if sitter: sitter.queue_free(); sitter = null
	if sit > 0:
		sit -= 1; if sit > 0: return
		var t := MuseumUi.photo(booth); if t: thumbs[sitter.get_meta("i")] = t
		sitter.queue_free(); sitter = null; booth.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if queue.is_empty(): return
	var i: int = queue.pop_front(); var slot: int = Feats.LIST[i][5][0] if all else tab; var dance := slot == Feats.DANCE; if not dance: l[slot] = Feats.LIST[i][5][1] if all else i
	sitter = Look.hero(Game.color, l); sitter.set_meta("i", i); booth.get_node("hall").add_child(sitter); sitter.rotation.y = 0.55 if slot == Look.BACK else PI - (0.9 if dance else 0.5)
	if dance: sitter.act = Feats.LIST[i][5][1]; sitter.act_k = 1.0; sitter.act_t = 0.4
	sitter.animate(0.016, 5.0 if slot == Look.BACK else 0.0); if dance: sitter.position = Vector3.ZERO if sitter.rotation.x == 0.0 else Vector3(0.6, 0.7, 0.0)
	var c: Vector3 = [Vector3(0, 0.98, 4.6), Vector3(0, 1.72, 2.9), Vector3(0, 1.86, 3.0), Vector3(0, 1.70, 2.5), Vector3(0, 1.25, 4.4), Vector3(0, 0.98, 4.6)][slot if slot >= 0 else FEATS]; if all: c = {Look.HAT: Vector3(0, 1.98, 2.4), Look.FACE: Vector3(0, 1.72, 1.7), Look.BACK: Vector3(0, 1.2, 3.2)}.get(slot, c)      # they are small there
	bcam.look_at_from_position(Vector3(0, c.y + c.z * 0.12, c.z), Vector3(0, c.y, 0)); booth.render_target_update_mode = SubViewport.UPDATE_ALWAYS; sit = 2

func _unhandled_key_input(e: InputEvent) -> void:
	if visible and e.pressed and not e.echo and e.physical_keycode in [KEY_ESCAPE, KEY_TAB]: get_viewport().set_input_as_handled(); Game.ui.close_look(); return
	super(e)

func _draw() -> void:
	hots.clear(); var S := size; var e := rise(0.0, 3.0); draw_rect(Rect2(Vector2.ZERO, S), Kit.INK); draw_rect(Rect2(0, S.y * 0.66, S.x, S.y * 0.34), Color("17122c"))
	var main: Color = Game.HERO_COLORS[Game.color]; var pw := clampf(S.x * 0.52, 600.0, 860.0); var P := Rect2(S.x - 40 - pw + (1.0 - e) * 60.0, 100, pw, S.y - 126); var st := Rect2(20, 84, P.position.x - 40, S.y - 190)
	Kit.text(self, Vector2(40, 66), Loc.t("Your look"), 44, Color.WHITE, "head")
	var bt := Loc.t("Back to the menu"); var bx := S.x - 40.0 - Kit.width(bt, 17, "bold"); var bh := hot("back", Rect2(bx - 60, 30, S.x - bx + 40, 44), func(): Game.ui.close_look()); Kit.text(self, Vector2(bx, 58), bt, 17, Color.WHITE.lerp(Kit.SUN, bh), "bold"); Kit.key(self, Vector2(bx - 48, 52), Pad.cap("Tab"))
	# you
	var cx := st.get_center().x
	for i in 2: var a := st.size.x * (0.10 + i * 0.06); var b := st.size.x * (0.36 + i * 0.07); draw_colored_polygon(PackedVector2Array([Vector2(cx - a, 84), Vector2(cx + a, 84), Vector2(cx + b, st.end.y - 10), Vector2(cx - b, st.end.y - 10)]), Color(main.lerp(Color.WHITE, 0.6), 0.05))
	hot("stage", st, Callable(), _turn); var k := get_window().content_scale_factor * minf(get_window().size.x / 1536.0, get_window().size.y / 864.0); var px := Vector2i((st.size * k).clamp(Vector2(64, 64), Vector2(1400, 1400))); if vp.size != px: vp.size = px
	draw_texture_rect(vp.get_texture(), st, false)
	Kit.text(self, Vector2(cx, S.y - 86), Loc.t("The right stick turns you") if Pad.live() else Loc.t("Drag to turn"), 15, Kit.DIM, "bold", 1); big("rnd", Rect2(cx - 130, S.y - 72, 260, 46), Loc.t("Surprise me"), _surprise, Kit.SUN)
	# the wardrobe
	Kit.box(self, P, Color(Kit.PANEL, 0.96), Color(0, 0, 0, 0), 0, 14); var r := P.grow(-22); var tw := (r.size.x - 8.0 * (TABS.size() - 1)) / TABS.size()
	for i in TABS.size(): pill("t%d" % i, Rect2(r.position.x + i * (tw + 8), r.position.y, tw, 40), Loc.t(TABS[i]), tab == i, func(): _free = false; _go(i))
	if tab == FEATS: _feats(Rect2(r.position + Vector2(0, 56), r.size - Vector2(0, 56)), main); return
	var n := Look.size(tab); var y := r.position.y + 56; var ch := 42.0; var room_h := r.end.y - y - ch * ROWS.size() - 44.0; var per := 5
	while per < 9 and (r.size.x + 8) / per * ceilf(n / float(per)) > room_h: per += 1
	var sz := (r.size.x + 8) / per - 8.0; var name: String = Look.NAMES[tab][Game.look[tab]]; var want := []
	for i in n:
		var q := Rect2(r.position.x + (i % per) * (sz + 8), y + int(i / per) * (sz + 8), sz, sz); var on: bool = Game.look[tab] == i; var h := hot("o%d" % i, q, _wear.bind(tab, i)); if hover == "o%d" % i: name = Look.NAMES[tab][i]
		q = q.grow(h * 3.0); Kit.box(self, q, Kit.q(main.darkened(0.78).lerp(main.darkened(0.5), maxf(h, 0.8 if on else 0.0))), Kit.q(Color.WHITE if on else Color(main.lerp(Color.WHITE, h), 0.35 + 0.65 * h)), 3 if on else 2, int(sz * 0.15))
		var shut := Feats.locked(tab, i); if thumbs.has(i): draw_texture_rect(thumbs[i], q.grow(-3), false, Color(1, 1, 1, 0.3 if shut else 1.0))
		if shut: Kit.padlock(self, q.position + Vector2(sz * 0.5, sz * 0.5), 1.0)
		if shut and hover == "o%d" % i: want = Feats.of(tab, i)
	y += ceilf(n / float(per)) * (sz + 8);
	if want.is_empty(): Kit.text(self, Vector2(r.position.x, y + 20), Loc.t(name), 20, Kit.SUN, "head", 0, r.size.x)
	else: Kit.text(self, Vector2(r.position.x, y + 20), Loc.f("{0}: {1}", [Loc.t(name), Loc.t(want[2])]) + "   " + Feats.so_far(want), 17, Kit.SUN, "bold", 0, r.size.x)
	y = r.end.y - ch * ROWS.size(); draw_line(Vector2(r.position.x, y - 8), Vector2(r.end.x, y - 8), Color(1, 1, 1, 0.12), 2.0); var lw := minf(r.size.x * 0.24, 170.0)
	for q in ROWS:
		var cols: Array = Game.HERO_COLORS if q[1] < 0 else Look.COLORS[q[1]]; var cur: int = Game.color if q[1] < 0 else Game.look[q[1]]; var g := minf((r.size.x - lw) / 12.0, 48.0); Kit.text(self, Vector2(r.position.x, y + ch * 0.5 + 6), Loc.t(q[0]), 17, Color.WHITE, "bold", 0, lw - 10)
		for i in cols.size():
			var c := Vector2(r.position.x + lw + (i + 0.5) * g, y + ch * 0.5); var h := hot("c%d_%d" % [q[1], i], Rect2(c - Vector2(g, ch) * 0.5, Vector2(g, ch)), _wear.bind(q[1], i))
			if i == cur: draw_circle(c, 17.0, Color.WHITE, true, -1, true); draw_circle(c, 14.5, Kit.INK, true, -1, true)
			var rad := (12.0 if i == cur else 12.5) + h * 2.5; var cc := Color(cols[i]); if cc.a > 0.0: draw_circle(c, rad, cc, true, -1, true); continue
			var u := Vector2(rad - 1.0, 1.0 - rad) * 0.7; draw_circle(c, rad - 1.0, Color(1, 1, 1, 0.7), false, 2.0, true); draw_line(c - u, c + u, Kit.RED, 2.5, true)      # no paint
		y += ch

func _feats(r: Rect2, main: Color) -> void:
	## Everything that can be earned: what to do for it, how far you are, and what it is. Point at one to see it on you.
	var n := Feats.LIST.size(); var cols := 1 if r.size.y / n >= 34.0 else 2; var rows := ceili(n / float(cols)); var rh := minf(r.size.y / rows, 48.0); var w := (r.size.x + 12.0) / cols - 12.0
	for i in n:
		var f: Array = Feats.LIST[i]; var got := Feats.done(f[0]); var q := Rect2(r.position + Vector2((i / rows) * (w + 12.0), (i % rows) * rh), Vector2(w, rh - 4.0)); var on: bool = got and f[5][0] >= 0 and Game.look[f[5][0]] == f[5][1]
		var h := hot("f%d" % i, q, _pick.bind(f))
		Kit.box(self, q, Kit.q(main.darkened(0.78).lerp(main.darkened(0.5), maxf(h, 0.6 if on else 0.0))), Kit.q(Color.WHITE if on else Color(main.lerp(Color.WHITE, h), 0.2 + 0.6 * h)), 2, 8)
		var a := q.size.y; var t := Rect2(q.position + Vector2(4, 1), Vector2(a - 2, a - 2)); if thumbs.has(i): draw_texture_rect(thumbs[i], t, false, Color(1, 1, 1, 1.0 if got else 0.55))
		var x := q.position.x + a + 10.0; var side := minf(w * 0.27, 190.0); var tw := q.end.x - x - side - 16.0; var cy := q.get_center().y
		Kit.text(self, Vector2(x, cy - 2), Loc.t(f[1]), 16, Kit.SUN if got else Color.WHITE, "bold", 0, tw); Kit.text(self, Vector2(x, cy + 15), Loc.t(f[2]), 14, Color(1, 1, 1, 0.75), "body", 0, tw)
		Kit.text(self, Vector2(q.end.x - 34, cy - 2), Feats.prize(f), 15, Kit.SUN if got else Color(1, 1, 1, 0.85), "bold", 2, side - 22.0)
		if got: Kit.tick(self, Vector2(q.end.x - 18, cy), 1.0, Kit.SUN)
		else:
			Kit.padlock(self, Vector2(q.end.x - 18, cy), 0.6, Color(1, 1, 1, 0.8)); Kit.text(self, Vector2(q.end.x - 34, cy + 15), Feats.so_far(f), 14, Color(1, 1, 1, 0.75), "num", 2, side - 22.0)

func _pick(f: Array) -> void:
	if not Feats.done(f[0]): Sfx.play("deny", -8.0)
	elif f[5][0] >= 0: _wear(f[5][0], f[5][1])
