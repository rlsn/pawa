class_name Kit
## The visual language: transit signage. Ink plates, one loud line colour, white stops.
const INK := Color("100d1e")
const PLATE := Color(0.063, 0.051, 0.118, 0.86)
const PANEL := Color(0.082, 0.067, 0.153, 0.97)
const HOT := Color("ff3d81")
const SUN := Color("ffd23f")
const ICE := Color("5fd9ff")
const MINT := Color("4ade80")
const VIO := Color("8f6bff")
const RED := Color("ff5a5f")
const DIM := Color("b9b4d2")
const LINES := [HOT, SUN, ICE, MINT, VIO]
static var _f := {}
static var _src := {}
static var _sb := {}
static var _wrap := {}

# ------------------------------------------------------------------ type
static func reset_fonts() -> void: _f.clear(); _wrap.clear()

static func font(kind := "body") -> Font:
	if _f.has(kind): return _f[kind]
	if _src.is_empty():
		for k in ["latin", "sc", "jp"]: _src[k] = load("res://fonts/ui_%s.ttf" % k)
	var wght: int = {"body": 500, "bold": 720, "num": 860, "head": 900}[kind]
	var cut := func(base: Font) -> FontVariation:
		var v := FontVariation.new(); v.base_font = base; v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): wght}
		if kind == "head": v.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.17, 1), Vector2.ZERO)
		return v
	var top: FontVariation = cut.call(_src.latin); var fb: Array[Font] = []
	for k in (["jp", "sc"] if Loc.lang == "ja" else ["sc", "jp"]): fb.append(cut.call(_src[k]))
	fb.append_array(Loc.names.values())
	if not OS.has_feature("web"): fb.append(SystemFont.new())
	top.fallbacks = fb; _f[kind] = top
	return top

static func add_font(n: String, f: Font) -> void:
	## One more for the letters the others lack. The fonts in use learn it themselves: a field that somebody is writing in keeps the font it has.
	Loc.names[n] = f; _wrap.clear()
	for v in _f.values(): var fb: Array[Font] = v.fallbacks; fb.append(f); v.fallbacks = fb

static func lacks(s: String) -> Array:
	## The name fonts to fetch next, as long as not every letter of this can be drawn.
	var out := []; font()
	for ch in s:
		var c := ch.unicode_at(0); if c <= 32 or (_src.values() + Loc.names.values()).any(func(f): return f.has_char(c)): continue
		for n in Loc.names_files(c):
			if Loc.names.has(n): continue
			if not out.has(n): out.append(n)
			break      # the next one only when this turns out not to have it
	return out

static func width(s: String, size: int, kind := "body") -> float: return font(kind).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x

static func fit(s: String, size: int, maxw: float, kind := "body") -> int:
	## Largest size up to `size` at which s fits in maxw. Translations run long or short; layouts should not care.
	var w := width(s, size, kind)
	return size if maxw <= 0.0 or w <= maxw else maxi(int(size * maxw / w), mini(size, 11))

static func text(c: CanvasItem, p: Vector2, s: String, size := 18, col := Color.WHITE, kind := "body", align := 0, maxw := 0.0, outline := 0) -> float:
	## p is the baseline-left, or the centre / right edge when align is 1 / 2. Returns the drawn width, except when maxw is below 0: then nobody asks.
	if s == "": return 0.0
	if maxw > 0.0: size = fit(s, size, maxw, kind)
	var f := font(kind); var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x if maxw >= 0.0 else 0.0
	if maxw > 0.0 and w > maxw + 1.0:       # still too long at the smallest readable size
		s = _clip(s, size, maxw, kind); w = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if align > 0: p.x -= w * 0.5 if align == 1 else w
	if outline > 0: c.draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, Color(INK, col.a))
	c.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
	return w

static func _clip(s: String, size: int, maxw: float, kind: String) -> String:
	var key := "clip|%s|%d|%d|%s" % [s, int(maxw), size, kind]
	if _wrap.has(key): return _wrap[key][0]
	var n := s.length()
	while n > 1 and width(s.left(n) + "…", size, kind) > maxw: n -= 1
	_wrap[key] = PackedStringArray([s.left(n) + "…"])
	return _wrap[key][0]

static func lines(s: String, w: float, size: int, kind := "body") -> PackedStringArray:
	## Own line breaker: the web build ships without ICU data, so CJK text would never wrap.
	var key := "%s|%d|%d|%s" % [s, int(w), size, kind]
	if _wrap.has(key): return _wrap[key]
	var out := PackedStringArray()
	for para in s.split("\n"):
		var toks := PackedStringArray(); var cur := ""
		for ch in para:
			var u := ch.unicode_at(0)
			if u >= 0x2E80:
				if "、。，．！？）」』】…：；ー々ぁぃぅぇぉっゃゅょァィゥェォッャュョ％".contains(ch):
					if cur != "": cur += ch
					elif not toks.is_empty(): toks[-1] += ch
					else: cur = ch
				elif cur != "" and "（「『【".contains(cur[-1]): cur += ch
				else:
					if cur != "": toks.append(cur)
					cur = ch
					if not "（「『【".contains(ch): toks.append(cur); cur = ""
			elif ch == " ": toks.append(cur + " "); cur = ""
			else: cur += ch
		if cur != "": toks.append(cur)
		var line := ""
		for t in toks:
			if line != "" and width((line + t).strip_edges(false), size, kind) > w: out.append(line.strip_edges(false)); line = ""
			line += t
		out.append(line.strip_edges(false))
	if _wrap.size() > 600: _wrap.clear()
	_wrap[key] = out
	return out

static func leading(size: int) -> float: return size * (1.5 if Loc.lang != "en" else 1.38)

static func wrap(c: CanvasItem, p: Vector2, s: String, w: float, size := 16, col := Color.WHITE, kind := "body", align := 0, outline := 0) -> float:
	var y := 0.0
	for l in lines(s, w, size, kind): text(c, p + Vector2(0, y), l, size, col, kind, align, 0.0, outline); y += leading(size)
	return y

static func wrap_h(s: String, w: float, size := 16, kind := "body") -> float: return lines(s, w, size, kind).size() * leading(size)

# ------------------------------------------------------------------ shapes
static func slab(c: CanvasItem, r: Rect2, col: Color, skew := 10.0) -> void:
	if r.size.x < 0.6: return
	c.draw_primitive(PackedVector2Array([r.position + Vector2(skew, 0), Vector2(r.end.x + skew, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([col]), PackedVector2Array())

# The next three are for what there can be a hundred of. Plain rectangles and pictures are drawn together in one go, polygons are not.
# They leave no transform behind, so not for where one is set.
static func lean(c: CanvasItem, r: Rect2, col: Color, skew: float) -> void:
	if r.size.x < 0.6: return
	c.draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(-skew / maxf(r.size.y, 0.01), 1), r.position + Vector2(skew, 0)))
	c.draw_rect(Rect2(Vector2.ZERO, r.size), col); c.draw_set_transform_matrix(Transform2D.IDENTITY)

static var _disc := {}
static func disc(c: CanvasItem, p: Vector2, r: float, col: Color) -> void:
	## A round dot. draw_circle makes a shape of its own for each and sends it to the graphics card, twice with a smooth edge.
	var n := 32 if r <= 9.0 else 64 if r <= 20.0 else 128; var m := n * 0.5 - 1.0
	if not _disc.has(n):
		var im := Image.create(n, n, false, Image.FORMAT_LA8); var soft := 0.5 if n == 32 else 0.8
		for y in n: for x in n: im.set_pixel(x, y, Color(1, 1, 1, clampf((m - Vector2(x - m - 0.5, y - m - 0.5).length()) * soft + 0.5, 0.0, 1.0)))
		im.generate_mipmaps(); _disc[n] = ImageTexture.create_from_image(im)
	r *= n * 0.5 / m; c.draw_texture_rect(_disc[n], Rect2(p - Vector2.ONE * r, Vector2.ONE * r * 2.0), false, col)

static func gem(c: CanvasItem, p: Vector2, r: float, col: Color) -> void:
	c.draw_set_transform(p, PI * 0.25); c.draw_rect(Rect2(Vector2.ONE * -r * 0.70711, Vector2.ONE * r * 2.0 * 0.70711), col); c.draw_set_transform(Vector2.ZERO)

static func box(c: CanvasItem, r: Rect2, bg: Color, border := Color(0, 0, 0, 0), bw := 2, rad := 8) -> void:
	var k := [bg, border, bw, rad]
	if not _sb.has(k):
		if _sb.size() > 1500: _sb.clear()
		var s := StyleBoxFlat.new(); s.bg_color = bg; s.border_color = border; s.set_border_width_all(bw if border.a > 0.0 else 0); s.set_corner_radius_all(rad); s.anti_aliasing_size = 0.7; _sb[k] = s
	c.draw_style_box(_sb[k], r)

static func q(c: Color) -> Color: return Color(snappedf(c.r, 0.02), snappedf(c.g, 0.02), snappedf(c.b, 0.02), snappedf(c.a, 0.02))   # keeps the stylebox cache small while things fade

static func plate(c: CanvasItem, r: Rect2, band := Color(0, 0, 0, 0), bg := PLATE, rad := 10) -> void:
	## A sign: ink board with a coloured band down its leading edge.
	box(c, r, q(bg), Color(0, 0, 0, 0), 0, rad)
	if band.a > 0.0: box(c, Rect2(r.position + Vector2(7, 8), Vector2(5, r.size.y - 16)), q(band), Color(0, 0, 0, 0), 0, 3)

static func stop(c: CanvasItem, p: Vector2, r: float, col: Color, fill := 0.0) -> void:
	## A station marker. fill 0 = open ring, 1 = solid.
	disc(c, p, r + 3.0, Color(INK, col.a)); disc(c, p, r, Color(1, 1, 1, col.a)); disc(c, p, r * lerpf(0.52, 0.72, fill), Color(INK.lerp(col, fill), col.a))

static func metro(c: CanvasItem, p: Vector2, r: float, open: bool) -> void:
	## A metro station where friends are shown too: a square sign, because everybody who walks is round.
	r += 4.0; c.draw_texture_rect(Icons.tex("metro" if open else "metro0"), Rect2(p - Vector2.ONE * r, Vector2.ONE * r * 2.0), false)

static func track(c: CanvasItem, pts: PackedVector2Array, col: Color, w := 8.0) -> void:
	if pts.size() < 2: return
	c.draw_polyline(pts, col, w, true)
	for p in pts: c.draw_circle(p, w * 0.5, col, true, -1, true)

static func bar(c: CanvasItem, r: Rect2, v: float, col: Color, skew := 6.0, back := Color(0, 0, 0, 0.55)) -> void:
	slab(c, r.grow(3), Color(INK, 0.8), skew); slab(c, r, back, skew)
	if v > 0.001: slab(c, Rect2(r.position, Vector2(r.size.x * clampf(v, 0, 1), r.size.y)), col, skew)

static func key(c: CanvasItem, p: Vector2, k: String, a := 1.0, size := 15) -> float:
	## A keycap with its left-middle at p. "LMB", "RMB" and "MMB" draw a mouse, see also Pad.mouse. Returns its width.
	k = Pad.mouse(k)
	if k in ["LMB", "RMB", "MMB"]:
		var m := Rect2(p.x, p.y - 14, 20, 28); box(c, m, q(Color(1, 1, 1, 0.94 * a)), q(Color(INK, a)), 2, 10)
		c.draw_rect(Rect2(p.x + {"LMB": 3.0, "RMB": 11.0, "MMB": 6.75}[k], p.y - 11, 6.5, 10), Color(HOT, a)); return 20.0
	var w := key_w(k, size)
	box(c, Rect2(p.x, p.y - 13, w, 29), q(Color(0.62, 0.60, 0.74, a)), Color(0, 0, 0, 0), 0, 7); box(c, Rect2(p.x, p.y - 15, w, 27), q(Color(1, 1, 1, a)), Color(0, 0, 0, 0), 0, 7)
	text(c, Vector2(p.x + w * 0.5, p.y + size * 0.36 - 1), k, size, Color(INK, a), "num", 1)
	return w

static func key_w(k: String, size := 15) -> float:
	k = Pad.mouse(k); return 20.0 if k in ["LMB", "RMB", "MMB"] else maxf(width(k, size, "num") + 16.0, 28.0)

static func keys_w(list: Array, size := 16) -> float:
	var total := 0.0
	for it in list:
		for i in it.size() - 1: total += key_w(it[i]) + 5
		total += width(it[-1], size, "bold") + 32
	total -= 28
	return total

static func keys(c: CanvasItem, p: Vector2, list: Array, a := 1.0, align := 0, size := 16) -> float:
	## [[key, ..., label], ...] in a row; the strip is centred on p when align is 1.
	var total := keys_w(list, size)
	if align == 1: p.x -= total * 0.5
	elif align == 2: p.x -= total
	for it in list:
		for i in it.size() - 1: p.x += key(c, p, it[i], a) + 5
		text(c, p + Vector2(4, size * 0.36), it[-1], size, Color(1, 1, 1, a), "bold", 0, 0.0, 5); p.x += width(it[-1], size, "bold") + 32
	return total

static func ticket(c: CanvasItem, r: Rect2, bg: Color, tear: float, notch := 12.0) -> void:
	## A ticket with a punched notch on both sides at height `tear`.
	var pts := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y)])
	for i in 9: pts.append(Vector2(r.end.x, r.position.y + tear) + Vector2.from_angle(-PI * 0.5 - i * PI / 8) * notch)
	pts.append(r.end); pts.append(Vector2(r.position.x, r.end.y))
	for i in 9: pts.append(Vector2(r.position.x, r.position.y + tear) + Vector2.from_angle(PI * 0.5 - i * PI / 8) * notch)
	c.draw_colored_polygon(pts, bg)
	var x := r.position.x + notch + 8
	while x < r.end.x - notch - 8: c.draw_rect(Rect2(x, r.position.y + tear - 1, 8, 2), Color(1, 1, 1, 0.3 * bg.a)); x += 15

static func mixed(c: CanvasItem, p: Vector2, s := 9.0, a := 1.0) -> void:
	## On the corner of a potential that plays its modules in random order.
	c.draw_circle(p, s + 1.5, Color(INK, a), true, -1, true); c.draw_circle(p, s, Color(Color("ff9a5c"), a), true, -1, true); c.draw_circle(p, s - 1.5, Color(INK, a), true, -1, true); c.draw_texture_rect(Icons.tex("a_shuffle"), Rect2(p - Vector2(s, s) * 0.72, Vector2(s, s) * 1.44), false, Color(1, 1, 1, a))

static func core(c: CanvasItem, r: Rect2, p: Dictionary, a := 1.0, num := true) -> void:
	## A potential: the shape of its type in the colour of its rarity, and how many modules it holds (num).
	var s := minf(r.size.x, r.size.y); var m := r.get_center(); c.draw_texture_rect(Icons.tex(Icons.pot(p)), Rect2(m - Vector2(s, s) * 0.5 - Vector2(2, 2), Vector2(s, s)).grow(-s * 0.13), false, Color(1, 1, 1, a))
	if p.get("shuffle", false): mixed(c, Vector2(r.end.x - 5, r.position.y + 5), 8.0, a)
	if not num: return
	var t := str(p.cap); var w := 11.0 + 8.0 * t.length(); var b := Rect2(r.end - Vector2(w - 1, 17), Vector2(w, 18)); box(c, b, Color(INK, a), Color(0, 0, 0, 0), 0, 6); text(c, Vector2(b.get_center().x, b.end.y - 4), t, 13, Color(1, 1, 1, a), "num", 1)

static func stats(c: CanvasItem, p: Vector2, list: Array, room: float, size := 15) -> Array:
	## Numbers of a potential in one line, each behind its icon: [attribute, text, colour]. As large as there is room for. p is the baseline-left. Returns where each one is.
	var gap := 12.0; while size > 10 and list.reduce(func(n, q): return n + size * 1.15 + 4.0 + width(q[1], size, "num") + gap, -gap) > room: size -= 1; gap = maxf(gap - 1.0, 7.0)
	var out := []; var x := p.x; var s := size * 1.15
	for q in list: c.draw_texture_rect(Icons.tex("a_" + q[0]), Rect2(x, p.y - size * 0.36 - s * 0.5, s, s), false, Color(1, 1, 1, q[2].a)); var w := s + 4.0 + text(c, Vector2(x + s + 4.0, p.y), q[1], size, q[2], "num"); out.append(Rect2(x - 3, p.y - size - 5.0, w + 6, size + 12.0)); x += w + gap
	return out

static func short(v: float) -> String:
	## Where there is little room: only the first three digits, with a letter from a thousand on. Cut off, not rounded, so 999,999 is not 1000K.
	if absf(v) < 1e3: return str(int(v))
	if absf(v) >= 1e15: return num(v)
	var i := 0; while absf(v) >= 1000.0 and i < 4: v /= 1000.0; i += 1
	var k := 0 if absf(v) >= 100.0 else (1 if absf(v) >= 10.0 else 2); var p := pow(10.0, k)
	return ("%." + str(k) + "f") % (signf(v) * floorf(absf(v) * p + 1e-6) / p) + ["", "K", "M", "B", "T"][i]
static func num(v: float) -> String:
	## Every number that can grow large. A comma every three digits, and from a million on only the first three digits with a letter: nobody reads more.
	if absf(v) < 1e6:
		var s := str(absi(int(v))); if s.length() > 3: s = s.left(-3) + "," + s.right(3)
		return ("-" if v <= -1.0 else "") + s
	var i := 0; var u := ["", "K", "M", "B", "T"]
	while absf(v) >= 1000.0 and i < 4: v /= 1000.0; i += 1
	if absf(v) >= 1e5: var e := int(floorf(log(absf(v)) / log(10.0))); return "%.2fe%d" % [v / pow(10.0, e), e + 12]
	return ("%.0f" if absf(v) >= 100.0 else ("%.1f" if absf(v) >= 10.0 else "%.2f")) % v + u[i]

static func plus(v: float) -> String: return ("+" if v > 0.0 else "") + num(v)

static func grown(c: CanvasItem, r: Rect2, word: String) -> void:
	## On top of a module that is no longer as it was found: a dot for everything merged into it.
	if not "~" in word: return
	var m := Mods.get_mod(word); if m.is_empty(): return
	for i in mini(m.own_ids.size(), 6): var p := Vector2(r.position.x + 6 + i * 7.5, r.end.y - 4); c.draw_circle(p, 4.6, INK, true, -1, true); c.draw_circle(p, 3.1, RARITY(m.own_ids[i]), true, -1, true)
static func RARITY(id: String) -> Color: return Mods.RARITY_COLOR[Mods.get_mod(id).rar]

static func tile(c: CanvasItem, r: Rect2, id: String, hot := 0.0, dim := 1.0, endless := false) -> void:
	var rad := int(r.size.x * 0.2)
	if id == "":
		box(c, r, q(Color(1, 1, 1, 0.05 + 0.14 * hot)), q(Color(1, 1, 1, 0.14 + 0.6 * hot)), 2, rad); return
	var m := Mods.get_mod(id); var tc: Color = Mods.TYPE_COLOR[m.type]; var rc: Color = Mods.RARITY_COLOR[m.rar]
	r = r.grow(hot * 3.0); if Mods.spent(id): dim *= 0.45
	box(c, r, q(Color(tc.darkened(0.66).lerp(tc.darkened(0.4), hot), dim)), q(Color(rc.lerp(Color.WHITE, hot), dim)), 2 if m.rar < 2 else 3, rad)
	c.draw_texture_rect(Icons.tex(id), r.grow(-r.size.x * 0.14), false, Color(1, 1, 1, dim)); charges(c, r, id, dim, endless)

static func gift(c: CanvasItem, r: Rect2, q: Array, hot := 0.0, dim := 1.0) -> void:
	## A module that belongs to the potential, see BuildUi.gift_tiles: it looks like the others, but is framed and marked as always there.
	if q[0] == "": box(c, r, Kit.q(Color(SUN, 0.1 + 0.15 * hot)), Kit.q(Color(SUN, 0.7 * dim)), 2, int(r.size.x * 0.2)); text(c, r.get_center() + Vector2(0, r.size.x * 0.13), "+%d" % q[1], roundi(r.size.x * 0.36), Color(SUN, dim), "num", 1); return
	tile(c, r, q[0], hot, dim); box(c, r.grow(hot * 3.0), Kit.q(Color(SUN, 0.1)), Kit.q(Color(SUN, dim)), 2, int(r.size.x * 0.2))
	var s := minf(r.size.x * 0.42, 20.0); var b := Rect2(r.position - Vector2(s, s) * 0.32, Vector2(s, s))
	if r.size.x >= 26.0: c.draw_circle(b.get_center(), s * 0.56, INK, true, -1, true); c.draw_texture_rect(Icons.tex("a_always"), b.grow(-1.0), false, Color(1, 1, 1, dim))
	if q[1] > 1: text(c, r.end + Vector2(1, 1), "×%d" % q[1], clampi(roundi(r.size.x * 0.34), 9, 18), Color(Color.WHITE, dim), "num", 2, 0.0, 5 if r.size.x >= 26.0 else 3)

static func charges(c: CanvasItem, r: Rect2, id: String, dim := 1.0, endless := false) -> void:
	## In the corner of a module that can be used up: how many times it is still good for. endless: whoever it belongs to has All You Can Eat.
	var k := Mods.left(id); if k < 0: return
	if endless:      # a lying eight. The fonts have none
		var e := clampf(r.size.x * 0.1, 3.2, 5.5); var p := r.end + Vector2(-e * 1.7, -e * 1.1)
		for q in [[INK, 5.5], [Color(MINT, dim), 2.0]]: for x in [-1.0, 1.0]: c.draw_arc(p + Vector2(x * e, 0), e, 0.0, TAU, 18, q[0], q[1], true)
		return
	var s := clampi(roundi(r.size.x * 0.36), 13, 20); text(c, r.end + Vector2(1, 1), str(k), s, Color(RED if k == 0 else Color.WHITE, 1.0 if k == 0 else dim), "num", 2, 0.0, 5)

static func skull(c: CanvasItem, p: Vector2, k := 1.0, col := Color.WHITE) -> void:
	disc(c, p + Vector2(0, -1.5) * k, 6.2 * k, col); c.draw_rect(Rect2(p + Vector2(-3.4, 2) * k, Vector2(6.8, 5) * k), col)
	for x in [-2.4, 2.4]: disc(c, p + Vector2(x, -1) * k, 1.8 * k, INK)

static func tick(c: CanvasItem, p: Vector2, k := 1.0, col := INK) -> void: c.draw_polyline(PackedVector2Array([p + Vector2(-6, 0) * k, p + Vector2(-1, 5) * k, p + Vector2(6, -5) * k]), col, 3.5 * k, true)

static func padlock(c: CanvasItem, p: Vector2, k := 1.0, col := Color.WHITE) -> void:
	c.draw_arc(p + Vector2(0, -2) * k, 3.6 * k, PI, TAU, 12, col, 2.2 * k, true); c.draw_rect(Rect2(p + Vector2(-5.5, -2) * k, Vector2(11, 8.5) * k), col); c.draw_circle(p + Vector2(0, 2) * k, 1.6 * k, INK, true, -1, true)

static func boss(c: CanvasItem, p: Vector2, id: String, k := 1.0) -> void:
	## The same three states on every map, radar and list: skull to fight, padlock for later, tick when done.
	var dn: bool = Game.bosses_down.has(id); var lock := Game.boss_locked(id)
	disc(c, p, 15 * k, INK); disc(c, p, 12 * k, SUN if dn else (Color("6b6780") if lock else Color("ff3048")))
	if dn: tick(c, p, k)
	elif lock: padlock(c, p, k)
	else: skull(c, p, k)

static func diamond(c: CanvasItem, p: Vector2, r: float, col: Color) -> void: c.draw_primitive(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)]), PackedColorArray([col]), PackedVector2Array())

static func level(c: CanvasItem, p: Vector2, dy: float, col := Color.WHITE) -> void:
	## A small arrow when something is well above or below you.
	if absf(dy) > 7.0: tri(c, p + Vector2(0, 2.0 * signf(dy)), 5.5, -PI * 0.5 if dy > 0.0 else PI * 0.5, INK); tri(c, p + Vector2(0, 1.5 * signf(dy)), 3.6, -PI * 0.5 if dy > 0.0 else PI * 0.5, col)

static func tri(c: CanvasItem, p: Vector2, r: float, ang: float, col: Color) -> void:
	c.draw_primitive(PackedVector2Array([p + Vector2.from_angle(ang) * r, p + Vector2.from_angle(ang + 2.3) * r, p + Vector2.from_angle(ang - 2.3) * r]), PackedColorArray([col]), PackedVector2Array())

static func edit(ph: String, t := "", maxl := 16) -> LineEdit:
	var e := LineEdit.new(); e.placeholder_text = ph; e.text = t; e.max_length = maxl; e.context_menu_enabled = false; e.caret_blink = true; style_edit(e)
	var a := StyleBoxFlat.new(); a.bg_color = Color(0, 0, 0, 0.45); a.set_corner_radius_all(8); a.border_color = Color(1, 1, 1, 0.3); a.border_width_bottom = 3; a.set_content_margin_all(8); a.content_margin_left = 14; e.add_theme_stylebox_override("normal", a)
	var h := a.duplicate(); h.border_color = SUN; e.add_theme_stylebox_override("focus", h)
	return e

static func style_edit(e: LineEdit) -> void: e.add_theme_font_override("font", font("bold")); e.add_theme_font_size_override("font_size", 20)
