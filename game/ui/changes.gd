class_name Changes
extends RefCounted
## The changelog, opened by the button under the version number. It is CHANGELOG.md itself: build.sh packs it, and without a build it is
## read from beside the game. It is in English in every language.
const PACKED := "res://data/changelog.md"
const PAD := 36.0
const HEAD := 72.0             # above the text
var scroll := 0.0; var most := 0.0; var room := 0.0
var _news: Array = []          # [kind, text]: a version, a heading or a point
var _rows: Array = []; var _wide := -1.0; var _lang := ""      # [y, kind, text] as they stand on the page

static func read() -> Array:
	var p := PACKED if FileAccess.file_exists(PACKED) else ProjectSettings.globalize_path("res://").path_join("../CHANGELOG.md"); var out := []
	for l in FileAccess.get_file_as_string(p).split("\n"):
		l = l.strip_edges(); if l == "" or l.begins_with("# "): continue
		var kind := "v" if l.begins_with("## ") else "h" if l.begins_with("**") and l.ends_with("**") else "-" if l.begins_with("- ") else "t"
		out.append([kind, l.trim_prefix("## ").trim_prefix("- ").replace("**", "").replace("`", "")])
	return out

func open() -> void: scroll = 0.0; _wide = -1.0; if _news.is_empty(): _news = read()

const LOOK := {"v": [26, "head", 30.0], "h": [18, "bold", 12.0], "-": [16, "body", 5.0], "t": [16, "body", 5.0]}      # size, font, room above
func _lay(w: float) -> void:
	if w == _wide and _lang == Loc.lang: return
	_wide = w; _lang = Loc.lang; _rows = []; var y := -10.0
	for n in _news:
		var k: Array = LOOK[n[0]]; y += k[2]; var first := true
		for l in Kit.lines(n[1], w - (18.0 if n[0] == "-" else 0.0), k[0], k[1]): y += Kit.leading(k[0]); _rows.append([y, n[0] if first or n[0] != "-" else "t-", l]); first = false
	most = y + 10.0

func by(d: float) -> void: scroll += d

func draw(m: MenuUi, r: Rect2, k: float) -> void:
	Kit.plate(m, r, Kit.SUN, Color(Kit.PANEL, k)); Kit.text(m, r.position + Vector2(PAD, 50), Loc.t("Changelog"), 32, Color(1, 1, 1, k), "head", 0, r.size.x - PAD * 2.0)
	var box := Rect2(r.position + Vector2(PAD, HEAD), r.size - Vector2(PAD * 2.0, HEAD + 24.0)); _lay(box.size.x - 18.0); room = box.size.y; var over := maxf(most - room, 0.0); scroll = clampf(scroll, 0.0, over)
	for q in _rows:
		var y: float = q[0] - scroll; if y < 0.0: continue
		if y > room + 24.0: break
		var a := k * clampf(minf((y - 14.0) / 14.0, (room - y) / 14.0 + 0.6), 0.0, 1.0); if a <= 0.0: continue      # fades out at both ends
		var s: Array = LOOK[q[1][0]]; var x := box.position.x + (18.0 if q[1].ends_with("-") else 0.0); var c: Color = {"v": Kit.SUN, "h": Color.WHITE}.get(q[1], Color(0.86, 0.85, 0.93))
		if q[1] == "-": m.draw_circle(Vector2(box.position.x + 6.0, box.position.y + y - 5.0), 2.6, Color(Kit.HOT, a), true, -1, true)
		Kit.text(m, Vector2(x, box.position.y + y), q[2], s[0], Color(c, a), s[1], 0, -1.0)
	if over > 0.0: var bh := maxf(room * room / most, 34.0); Kit.box(m, Rect2(box.end.x - 5, box.position.y + scroll / over * (room - bh), 5, bh), Color(1, 1, 1, 0.4 * k), Color(0, 0, 0, 0), 0, 3)
