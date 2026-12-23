class_name Kit
## Shared drawing vocabulary: fonts, slanted panels, module tiles.
const INK := Color("0e0b1c")
const PANEL := Color(0.07, 0.055, 0.13, 0.88)
const LINE := Color(1, 1, 1, 0.12)
const HOT := Color("ff3d81")
const SUN := Color("ffd23f")
const ICE := Color("7fe8ff")
const DIM := Color("a49fc0")
static var _f := {}
static var _sb := {}

static func font(kind := "body") -> Font:
	if _f.is_empty():
		var base: Font = ThemeDB.fallback_font
		var b := FontVariation.new(); b.base_font = base; b.variation_embolden = 0.35; _f["body"] = b
		var h := FontVariation.new(); h.base_font = base; h.variation_embolden = 1.25; h.spacing_glyph = -1; h.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.2, 1), Vector2.ZERO); _f["head"] = h
		var m := FontVariation.new(); m.base_font = base; m.variation_embolden = 0.95; _f["bold"] = m
	return _f[kind]

static func text(c: CanvasItem, p: Vector2, s: String, size := 18, col := Color.WHITE, kind := "body", align := 0, width := -1.0, outline := 0) -> void:
	## p is the baseline-left (or the centre / right edge when align is 1 / 2 with no width).
	var f := font(kind)
	if width < 0.0 and align > 0:
		var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		p.x -= w * 0.5 if align == 1 else w; align = 0
	if outline > 0: c.draw_string_outline(f, p, s, align, width, size, outline, Color(INK, col.a))
	c.draw_string(f, p, s, align, width, size, col)

static func width(s: String, size: int, kind := "body") -> float: return font(kind).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x

static func wrap(c: CanvasItem, p: Vector2, s: String, w: float, size := 16, col := Color.WHITE, kind := "body") -> float:
	c.draw_multiline_string(font(kind), p, s, HORIZONTAL_ALIGNMENT_LEFT, w, size, -1, col)
	return font(kind).get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, w, size).y

static func slab(c: CanvasItem, r: Rect2, col: Color, skew := 10.0) -> void:
	if r.size.x < 0.6: return
	c.draw_colored_polygon(PackedVector2Array([r.position + Vector2(skew, 0), Vector2(r.end.x + skew, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), col)

static func box(c: CanvasItem, r: Rect2, bg: Color, border := Color(0, 0, 0, 0), bw := 2, rad := 8) -> void:
	var k := "%s%s%d%d" % [bg.to_html(), border.to_html(), bw, rad]
	if not _sb.has(k):
		var s := StyleBoxFlat.new(); s.bg_color = bg; s.border_color = border; s.set_border_width_all(bw if border.a > 0.0 else 0); s.set_corner_radius_all(rad); s.anti_aliasing_size = 0.6; _sb[k] = s
	c.draw_style_box(_sb[k], r)

static func tile(c: CanvasItem, r: Rect2, id: String, hot := false, dim := 1.0) -> void:
	if id == "":
		box(c, r, Color(1, 1, 1, 0.045 if not hot else 0.16), Color(1, 1, 1, 0.13 if not hot else 0.6), 2, 9); return
	var m := Mods.get_mod(id); var tc: Color = Mods.TYPE_COLOR[m.type]; var rc: Color = Mods.RARITY_COLOR[m.rar]
	box(c, r, Color(tc.darkened(0.72), 0.97 * dim), Color(rc if not hot else Color.WHITE, dim), 2, 9)
	c.draw_rect(Rect2(r.position + Vector2(5, r.size.y - 5), Vector2(r.size.x - 10, 2.5)), Color(tc, dim))
	c.draw_texture_rect(Icons.tex(id), r.grow(-r.size.x * 0.13).grow_individual(0, 1, 0, 0), false, Color(1, 1, 1, dim))

static func bar(c: CanvasItem, r: Rect2, v: float, col: Color, skew := 6.0, back := Color(0, 0, 0, 0.55)) -> void:
	slab(c, r.grow(3), Color(INK, 0.8), skew); slab(c, r, back, skew)
	if v > 0.001: slab(c, Rect2(r.position, Vector2(r.size.x * clampf(v, 0, 1), r.size.y)), col, skew)

static func button(t: String, col := HOT) -> Button:
	var b := Button.new(); b.text = t; b.focus_mode = Control.FOCUS_NONE; b.add_theme_font_override("font", font("bold")); b.add_theme_font_size_override("font_size", 20)
	for s in ["normal", "hover", "pressed", "disabled"]:
		var q := StyleBoxFlat.new(); q.bg_color = {"normal": Color(col.darkened(0.45), 0.92), "hover": col, "pressed": col.darkened(0.2), "disabled": Color(0.2, 0.2, 0.26, 0.8)}[s]; q.skew = Vector2(0.14, 0); q.set_corner_radius_all(5); q.content_margin_left = 22; q.content_margin_right = 22; q.content_margin_top = 9; q.content_margin_bottom = 9; q.border_color = col; q.border_width_bottom = 3
		b.add_theme_stylebox_override(s, q)
	for s in ["font_color", "font_hover_color", "font_pressed_color"]: b.add_theme_color_override(s, Color.WHITE)
	b.mouse_entered.connect(func(): Sfx.play("ui", -18.0)); b.pressed.connect(func(): Sfx.play("slot", -8.0))
	return b

static func edit(ph: String, t := "", maxl := 16) -> LineEdit:
	var e := LineEdit.new(); e.placeholder_text = ph; e.text = t; e.max_length = maxl; e.add_theme_font_override("font", font("bold")); e.add_theme_font_size_override("font_size", 20); e.context_menu_enabled = false
	var q := StyleBoxFlat.new(); q.bg_color = Color(0, 0, 0, 0.5); q.set_corner_radius_all(5); q.border_color = Color(1, 1, 1, 0.25); q.border_width_bottom = 3; q.set_content_margin_all(10); e.add_theme_stylebox_override("normal", q)
	var h := q.duplicate(); h.border_color = ICE; e.add_theme_stylebox_override("focus", h)
	return e
