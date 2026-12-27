class_name AlbumUi
extends Scr
## All team photos since the page was opened, one at a time.
var at := 0
var back := ""                 # the menu it was opened from, or "" for the middle of the game
var tex: ImageTexture; var shown := {}

func open(from: String) -> void: back = from; at = Photo.I.all.size() - 1; show_up()
func close() -> void: visible = false; tex = null; shown = {}
func _go(d: int) -> void: at = clampi(at + d, 0, Photo.I.all.size() - 1)
func _save() -> void: if not Photo.I.all.is_empty(): Photo.I.save(Photo.I.all[at])

func _unhandled_key_input(e: InputEvent) -> void:
	if not visible or not e.pressed: return
	var k: int = e.physical_keycode; if e.echo and k in [KEY_ESCAPE, KEY_TAB]: return
	if k in [KEY_ESCAPE, KEY_TAB]: Game.ui.close_album()
	elif k in [KEY_LEFT, KEY_A]: _go(-1)
	elif k in [KEY_RIGHT, KEY_D]: _go(1)
	elif Game.act_of(e) == "photo": if not e.echo: _save()
	else: super(e); return
	get_viewport().set_input_as_handled()

func _draw() -> void:
	hots.clear(); var S := size; var e := rise(0.0, 3.0); draw_rect(Rect2(Vector2.ZERO, S), Color(Kit.INK, 0.9 * e)); var l := Photo.I.all
	if l.is_empty(): return
	at = clampi(at, 0, l.size() - 1); var pic: Dictionary = l[at]
	if not is_same(shown, pic):      # kept as a small file, and unpacked while you look at it
		shown = pic; tex = null; var img := Image.new(); if not pic.jpg.is_empty() and img.load_jpg_from_buffer(pic.jpg) == OK: img.generate_mipmaps(); tex = ImageTexture.create_from_image(img)
	var h := minf(S.y - 190.0, (S.x - 220.0) * Photo.PAPER.y / Photo.PAPER.x); var w := h * Photo.PAPER.x / Photo.PAPER.y; var r := Rect2((S.x - w) * 0.5, 74.0 + (1.0 - e) * 30.0, w, h)
	Kit.text(self, Vector2(S.x * 0.5, 50), Loc.t("Team photos") + ("   %d / %d" % [at + 1, l.size()] if l.size() > 1 else ""), 30, Kit.SUN, "head", 1)
	draw_rect(r.grow(4), Color("fbf8f0")); if tex: draw_texture_rect(tex, r, false)
	for q in [[-1, r.position.x - 52.0, at > 0], [1, r.end.x + 52.0, at < l.size() - 1]]:
		if q[2]: var c := Vector2(q[1], r.get_center().y); var v := hot("go%d" % q[0], Rect2(c - Vector2(34, 60), Vector2(68, 120)), _go.bind(q[0])); draw_circle(c, 27.0 + v * 4.0, Color(1, 1, 1, 0.14 + 0.2 * v), true, -1, true); Kit.tri(self, c, 12.0, 0.0 if q[0] > 0 else PI, Color.WHITE)
	var y := r.end.y + 26.0; big("save", Rect2(S.x * 0.5 - 280, y, 270, 52), Loc.t("Photo saved") if pic.has("saved") else Loc.t("Save the photo"), _save); big("back", Rect2(S.x * 0.5 + 10, y, 270, 52), Loc.t("Back"), func(): Game.ui.close_album(), Color("8f8aa8"))
