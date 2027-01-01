## The closing of the book, drawn on OverUi: everybody you have met, two at a time, and what became of them. See world/finale.gd.
const PAPER := Color("fbf3e2"); const INK := Color("3a2418"); const SOFT := Color("a8876a"); const SUN := Color("e8792e")
const TURN := 0.55             # seconds it takes to turn a page
const STAYS := 5.2             # and how long it lies open by itself

static func draw(o: OverUi, S: Vector2) -> void:
	o.draw_rect(Rect2(Vector2.ZERO, S), Color("1c0f12", 0.90 * o.rise(0.0, 2.0)))
	var L := o.leaves; var last := L.size() / 2 - 1; var t := o.age - o.turned_at; var w := minf(S.x - 60.0, 1080.0); var h := minf(S.y - 190.0, w * 0.60); var c := Vector2(S.x * 0.5, 46.0 + h * 0.5 + (1.0 - o.rise(0.0, 1.6)) * S.y); var half := Vector2(w * 0.5, h)
	if o.spread < last and t > STAYS: turn(o)
	var u := clampf(t / TURN, 0.0, 1.0) if o.spread > 0 else 1.0; var i := o.spread * 2; var lft := Rect2(c + Vector2(-half.x, -h * 0.5), half); var rgt := Rect2(c + Vector2(0, -h * 0.5), half)
	Kit.box(o, Rect2(lft.position - Vector2(12, 10), Vector2(w + 24, h + 24)), Color("7a2f1c"), Color("e0a850"), 3, 14)
	for q in 4: o.draw_rect(Rect2(lft.position + Vector2(-q * 1.5, 4 + q * 1.5), Vector2(w + q * 3.0, h)), Color(PAPER.darkened(0.16 - q * 0.03)))
	_leaf(o, lft, L[i - 2] if u < 1.0 else L[i], o.age, false); _leaf(o, rgt, L[i + 1], t, true)
	if u < 1.0:      # the page in the air: its back is the next one on the left
		var k := cos(u * PI); var col := maxf(absf(k), 0.004); o.draw_set_transform(Vector2(c.x, 0), 0.0, Vector2(col, 1.0))
		_leaf(o, Rect2(Vector2(0, c.y - h * 0.5), half) if k > 0.0 else Rect2(Vector2(-half.x, c.y - h * 0.5), half), L[i - 1] if k > 0.0 else L[i], 9.0, k > 0.0, 0.20 * (1.0 - absf(k))); o.draw_set_transform(Vector2.ZERO)
	for q in 14: var a := 0.10 * (1.0 - q / 14.0); o.draw_rect(Rect2(c.x - q * 2.0 - 2.0, lft.position.y, 2.0, h), Color(INK, a)); o.draw_rect(Rect2(c.x + q * 2.0, lft.position.y, 2.0, h), Color(INK, a))
	var y := S.y - 88.0
	if o.spread < last: o.hot("page", Rect2(lft.position, Vector2(w, h)), func(): turn(o)); o.big("next", Rect2(S.x * 0.5 - 130, y, 260, 52), Loc.t("Turn the page"), func(): if o.age - o.turned_at > TURN: turn(o)); return
	if t < 1.6: return
	o.big("more", Rect2(S.x * 0.5 - 310, y, 296, 54), Loc.t("One more page?"), o.done, Color("8f8aa8")); o.big("shut", Rect2(S.x * 0.5 + 14, y, 296, 54), Loc.t("Close the book"), func(): Game.ui.over.visible = false; Game.ui.on_quit.call())

static func turn(o: OverUi) -> void:
	if o.spread >= o.leaves.size() / 2 - 1: return
	o.spread += 1; o.turned_at = o.age; Sfx.play("lady_page", -5.0, randf_range(0.94, 1.08))

static func _leaf(o: OverUi, r: Rect2, l: Array, t: float, right: bool, dark := 0.0) -> void:
	o.draw_rect(r, PAPER.darkened(dark)); var c := r.get_center(); var f := r.grow_individual(-26, -24, -26, -24); o.draw_rect(f, Color(SOFT, 0.35), false, 1.5); var room := r.size.x - 96.0; var z := clampf(r.size.y / 600.0, 0.6, 1.0)
	if l[0] == "end": _sun(o, c + Vector2(0, -70 * z), 74.0 * z, t * 0.2); Kit.text(o, c + Vector2(0, 60 * z), l[1], int(46 * z), INK, "head", 1, room); Kit.text(o, c + Vector2(0, 98 * z), l[2], int(18 * z), SOFT, "bold", 1, room); return
	if l[0] == "flower": _sun(o, c + Vector2(0, -30 * z), 96.0 * z, 0.3); o.draw_line(c + Vector2(0, 0), c + Vector2(-24, 150) * z, Color("7a8f55"), 5.0 * z, true); Kit.text(o, c + Vector2(0, 190 * z), l[2], int(20 * z), SOFT, "bold", 1, room); return
	if l[0] == "":      # and you
		var s: PackedStringArray = str(l[2]).split("\n"); Kit.text(o, Vector2(c.x, r.position.y + 96 * z), l[1], int(22 * z), SOFT, "bold", 1, room); var hh := Kit.wrap(o, Vector2(c.x, c.y - 30 * z), s[0], room, int(34 * z), INK, "bold", 1)
		Kit.wrap(o, Vector2(c.x, c.y - 30 * z + hh + 34 * z), s[1], room, int(26 * z), Color(SUN, smoothstep(1.2, 2.2, t)), "bold", 1); return
	var faces: Dictionary = Game.ui.talk.faces; var q := Vector2(c.x, r.position.y + r.size.y * 0.36); var rad := r.size.y * 0.21; var col: Color = Story.WHO[l[0]].c; var b := rad * 0.92; Kit.box(o, Rect2(q - Vector2(b, b), Vector2(b, b) * 2.0).grow(5.0), col.lerp(PAPER, 0.55).darkened(dark), col.darkened(0.15), 4, 16)
	if faces.has(l[0]) and is_instance_valid(faces[l[0]]): o.draw_texture_rect(faces[l[0]].get_texture(), Rect2(q - Vector2(b, b), Vector2(b, b) * 2.0), false)
	else: _sun(o, q, rad * 0.8, 0.0)
	Kit.text(o, Vector2(c.x, r.position.y + r.size.y * 0.69), l[1], int(32 * z), INK, "head", 1, room); Kit.wrap(o, Vector2(c.x, r.position.y + r.size.y * 0.69 + 38 * z), l[2], room, int(21 * z), Color(INK, 0.85), "bold", 1)

static func _sun(o: CanvasItem, p: Vector2, r: float, turned: float) -> void:
	for i in 12: var a := turned + i * TAU / 12.0; var d := Vector2(cos(a), sin(a)); var s := Vector2(-d.y, d.x); var l := r * (1.0 if i % 2 == 0 else 0.7); o.draw_colored_polygon(PackedVector2Array([p + d * r * 0.2, p + d * l * 0.62 + s * r * 0.13, p + d * l, p + d * l * 0.62 - s * r * 0.13]), SUN if i % 2 == 0 else Color("ffb866"))
	o.draw_circle(p, r * 0.17, Color("7a3a1c"), true, -1, true)
