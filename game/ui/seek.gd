class_name Seek
extends LineEdit
## The search field that opens under a row of filters, in the bag and in the museum. The panel says where it goes, see put.
var on := false

func _ready() -> void:
	visible = false; max_length = 24; context_menu_enabled = false; caret_blink = true
	for k in ["normal", "focus"]:
		var b := StyleBoxFlat.new(); b.bg_color = Color(0, 0, 0, 0.45); b.set_corner_radius_all(8); b.border_color = Kit.SUN if k == "focus" else Color(1, 1, 1, 0.3); b.border_width_bottom = 2; b.set_content_margin_all(3); b.content_margin_left = 12; add_theme_stylebox_override(k, b)
	text_submitted.connect(func(_t): release_focus())      # the words stay, the keys are yours again
	text_changed.connect(func(t): Game.ui.want_names(t))

func toggle() -> void:
	if on: leave(); return
	on = true; text = ""; Kit.style_edit(self); add_theme_font_size_override("font_size", 15); placeholder_text = Loc.t("Search by name or by what it does"); visible = true; type()
func type() -> void: grab_focus(); edit()      # focus alone is not enough while somebody walks with the arrow keys
func leave() -> void: on = false; text = ""; release_focus(); visible = false
func put(r: Rect2) -> void: position = r.position; size = r.size

func button(c: CanvasItem, r: Rect2, h: float) -> void:
	## Opens the field, and closes it again.
	Kit.box(c, r, Kit.q(Color.WHITE if on else Color(1, 1, 1, 0.14 + 0.2 * h)), Color(0, 0, 0, 0), 0, 7); var m := r.get_center(); var col := Kit.INK if on else Color.WHITE
	if on: for s in [-1, 1]: c.draw_line(m + Vector2(-5, -5 * s), m + Vector2(5, 5 * s), col, 2.6, true)
	else: c.draw_arc(m + Vector2(-2, -2), 5.5, 0, TAU, 24, col, 2.4, true); c.draw_line(m + Vector2(2.2, 2.2), m + Vector2(7, 7), col, 3.0, true)

func blank() -> bool: return not on or text.strip_edges() == ""
func pick(l: Array, words: Callable) -> Array:
	## What matches, in the order it came, but names before descriptions. words(x) gives [name, everything else about it].
	if blank(): return l
	var w := text.to_lower().split(" ", false); var best := []; var rest := []
	for x in l:
		var a: Array = words.call(x); var n := str(a[0]).to_lower(); var all := n + " " + str(a[1]).to_lower()
		if Array(w).all(func(k): return n.contains(k)): best.append(x)
		elif Array(w).all(func(k): return all.contains(k)): rest.append(x)
	return best + rest

static func of_mod(id: String) -> Array: var m := Mods.get_mod(id); return [Loc.t(m.name) + " " + m.name, " ".join([Loc.t(m.desc), Loc.t(Mods.TYPE_NAME[m.type]), Loc.t(Mods.RARITY_NAME[m.rar])])]
static func of_pot(p: Dictionary) -> Array:
	var d := ""; for k in Mods.POT_KINDS: if str(p.name).begins_with(k.n): d = Loc.t(k.d)
	return [Loc.pot(p.name) + " " + str(p.name), " ".join([d, Loc.t("Potential"), Loc.t("Shuffle") if p.shuffle else "", Loc.t("Per cast") if p.casts > 1 else "", Loc.t(Mods.RARITY_NAME[p.rar])])]
