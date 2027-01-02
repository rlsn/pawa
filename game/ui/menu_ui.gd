class_name MenuUi
extends Scr
## Title and pause share one idea: the options are stops on a line, and a train sits at the one you mean.
var mode := "title"             # title | pause
var side := ""                  # "" | saves | settings | join | host | new | keep | changes
var listen := ""                # the action waiting for its new key
var status := ""; var status_bad := false
var name_in: LineEdit; var code_in: LineEdit; var serve_in: LineEdit
var train := 0.0; var pick := 0
var lobby: Lobby; var changes := Changes.new()
var counted := true
var side_t := 0.0
var logo: Texture2D
var shade: GradientTexture2D
var ui: Node

func _ready() -> void:
	super(); logo = load("res://ui/logo.svg")
	shade = GradientTexture2D.new(); shade.width = 256; shade.height = 4; var g := Gradient.new(); g.set_color(0, Color(Kit.INK, 0.94)); g.set_color(1, Color(Kit.INK, 0.0)); g.add_point(0.45, Color(Kit.INK, 0.72)); shade.gradient = g
	name_in = Kit.edit("", Game.settings.name, 14); add_child(name_in); name_in.text_changed.connect(func(t): dirty = 0.5; Game.settings.name = t.strip_edges(); ui.want_names(t))
	code_in = Kit.edit("", "", 6); add_child(code_in); code_in.add_theme_font_size_override("font_size", 30); code_in.alignment = HORIZONTAL_ALIGNMENT_CENTER
	code_in.text_changed.connect(func(t): var c := code_in.caret_column; code_in.text = t.to_upper(); code_in.caret_column = c); code_in.text_submitted.connect(func(_t): ui.go("join", code_in.text))
	lobby = Lobby.new(self); add_child(lobby)
	serve_in = Kit.edit("pawa.dev", Game.settings.server, 120); serve_in.visible = false; add_child(serve_in); serve_in.text_changed.connect(func(t): dirty = 0.5; Game.settings.server = t.strip_edges(); lobby.moved())

func relang() -> void: lobby.relang(); Kit.style_edit(serve_in); Kit.style_edit(name_in); Kit.style_edit(code_in); code_in.add_theme_font_size_override("font_size", 30); name_in.placeholder_text = Loc.t("Your name")

func open(m: String) -> void: mode = m; side = ""; listen = ""; status = "" if m == "pause" else status; show_up(); relang()
func _unstuck() -> void:
	if Game.player.stuck_cd <= 0.0: ui.close_all()
	Game.player.unstuck()
func close() -> void: _settle(); visible = false; side = ""; listen = ""
var dirty := 0.0               # seconds until a changed setting is written down
func _settle() -> void: if dirty > 0.0: dirty = 0.0; Game.save_me()

func _multi() -> void: _side("" if side == "host" and lobby.from == "" else "join")      # hosting is a page of the same stop
func stops() -> Array:
	## [id, label, detail, callback]
	if mode == "title":
		var sv: Array = Game.worlds.saves(); var old := not sv.is_empty()
		var l := [["saves", "Continue", Lobby.title_of(sv[0]) + "   " + Lobby.progress(sv[0]), func(): _side("saves")]] if old else []
		l.append(["new", "Adventure", Loc.f("Open world · {0} bosses · choose how hard it is", [Geo.ARENAS.size()]), func(): _side("new")])
		l.append_array([
			["join", "Multiplayer", Loc.t("Find a room, open your own, or type a code") if Net.custom() == "" else Loc.f("On the server {0}", [Net.custom()]), func(): _multi()],
			["museum", "Museum", Loc.t("Every monster and module up close, and what people have told you"), func(): ui.open_museum()],
			["board", "Pawaboard", Loc.t("The best endless runs, and what they carried"), func(): ui.open_board()],
			["settings", "Settings", Loc.t("Keys, mouse, sound, graphics, language"), func(): _side("settings")]])
		if not Photo.I.all.is_empty(): l.insert(l.size() - 1, ["album", "Team photos", Loc.t("Everybody together, after every boss"), func(): ui.open_album()])
		if not OS.has_feature("web"): l.append(["exit", "Quit", Loc.t("Close the game"), func(): _settle(); get_tree().quit()])      # a browser has a tab to close
		return l
	var a := [["resume", "Resume", "", func(): ui.close_all()], ["build", "Powers", Loc.t("Rearrange your modules") if Net.online else Loc.t("Rearrange your modules with time stopped"), func(): ui.open_build(true)], ["map", "World map", "", func(): ui.open_map(false)]]
	if Net.online: a.append(["invite", "Copy invite link", Loc.f("Room {0}", [Net.room]) + "   " + Net.title, func(): ui.copy_invite()] if Net.custom() == "" else ["invite", "Copy room code", Loc.f("Room {0}", [Net.room]) + "   " + Net.title, func(): ui.copy_invite()])
	elif not Net.last.is_empty() and not Game.practice: a.append(["rejoin", "Rejoin your friends", Loc.f("Trying to get back into room {0}", [Net.last.room]) if Net.connecting else Loc.f("Room {0}", [Net.last.room]), func(): Net.rejoin()])
	if not Game.practice: a.append(["look", "Your look", Loc.t("Clothes, hair, hats and colours"), func(): ui.open_look()])
	if not Photo.I.all.is_empty(): a.append(["album", "Team photos", Loc.t("Everybody together, after every boss"), func(): ui.open_album()])
	a.append(["settings", "Settings", Loc.t("Keys, mouse, sound, graphics, language"), func(): _side("settings")])
	a.append(["unstuck", "Unstuck", Loc.t("A few steps to open ground") if Game.player == null or Game.player.stuck_cd <= 0.0 else Loc.f("Unstuck again in {0} s", [ceili(Game.player.stuck_cd)]), _unstuck])
	if Game.practice: a.append(["wx", "Change the weather", Loc.f("Now: {0}", [Loc.t(Weather.K[Weather.I.here].n)]), func(): var l := Weather.K.keys(); Weather.I.set_all(l[(l.find(Weather.I.here) + 1) % l.size()])])
	if Game.practice: a.append(["quit", "Leave the practice room", Loc.t("Back to the museum. Nothing here is saved"), func(): ui.on_quit.call()]); return a
	if Game.unsaved(): a.append(["keep", "Save this world", Loc.t("All 3 saves are in use. Choose one to replace"), func(): _side("keep")])
	a.append(["quit", "Quit" if Game.unsaved() else "Save and quit", (Loc.t("Not saved. Your things wait for a day, if the room stays open") if Game.unsaved() else Loc.t("Continue later, alone or with friends")) if Net.online else Loc.t("Back to the title screen"), func(): ui.on_quit.call()])
	return a

func _side(s: String) -> void: _settle(); counted = Count.on(); side = "" if side == s else s; side_t = 0.0; status = ""; listen = ""; lobby.opened(side); if side == "changes": changes.open()

func _draw() -> void:
	hots.clear(); var S := size; side_t += dt
	if dirty > 0.0: dirty -= dt; if dirty <= 0.0: Game.save_me()
	var e := rise(); var X := 96.0
	if mode == "pause": draw_rect(Rect2(Vector2.ZERO, S), Color(Kit.INK, 0.55 * e))
	draw_texture_rect(shade, Rect2(0, 0, minf(S.x * 0.72, 980.0), S.y), false, Color(1, 1, 1, e))
	var list := stops(); var z := clampf((S.y - 420.0) / 440.0, 0.4, 1.0)      # a short window gets a smaller heading, never stops under the card
	var y0 := 34.0 + 201.0 * z + 33.0 + 70.0 * z if mode == "title" else 156.0 + 80.0 * z
	var gap := minf(74.0 if mode == "title" else 72.0, (S.y - (136.0 if mode == "title" else 90.0) - (56.0 if status != "" else 0.0) - y0) / (list.size() - 0.5)); var tight := gap < 58.0; var big_fs := mini(31, int(gap * 0.8)) if gap <= 45.0 else (25 if tight else 31)      # with a line under each name there is less room for it
	for i in list.size(): if list[i][0] == hover: pick = i
	pick = mini(pick, list.size() - 1); train = lerpf(train, pick, 1.0 - exp(-dt * 16.0))
	# the line
	var top := lerpf(S.y, -10.0, e); draw_line(Vector2(X, top), Vector2(X, S.y + 10), Kit.INK, 18.0); draw_line(Vector2(X, top), Vector2(X, S.y + 10), Kit.HOT, 11.0)
	if mode == "title":
		draw_texture_rect(logo, Rect2(Vector2(60 - (1.0 - e) * 80.0, 34), Vector2(520, 201) * z), false, Color(1, 1, 1, e)); Kit.text(self, Vector2(136, 34 + 201 * z + 33), Loc.t("Program your own superpowers."), 20, Color(1, 1, 1, 0.95 * e), "bold", 0, 520, 5)
		if z > 0.75: Kit.text(self, Vector2(137, 34 + 201 * z + 57), Loc.t("Everyone woke up with powers."), 15, Color(1, 1, 1, 0.62 * e), "body", 0, 520, 4)      # what it is about, under what you do in it
	else:
		Kit.text(self, Vector2(136, 118), Loc.t("Paused"), 68, Color.WHITE, "head", 0, 480, 10)
		Kit.text(self, Vector2(138, 156), Loc.f("Room {0}. The world keeps going while you read this.", [Net.room]) if Net.online else Loc.t("Time has stopped. Take a breath."), 18, Kit.SUN if Net.online else Kit.DIM, "bold", 0, 560, 4)
	for i in list.size():
		var it: Array = list[i]; var k := rise(0.05 + i * 0.045); var p := Vector2(X, y0 + i * gap); var r := Rect2(p.x + 18, p.y - gap * 0.5, 440, gap)
		var h := hot(it[0], r, it[3]); var on: bool = side == it[0] or side == "host" and it[0] == ("saves" if lobby.from != "" else "join"); var lift := maxf(h, 1.0 if on else 0.0)
		Kit.stop(self, p, 9.0 + 3.0 * lift, Kit.HOT, 0.0)
		var tx := p.x + 42 + lift * 12.0 - (1.0 - k) * 60.0; var two: bool = it[2] != "" and gap > 45.0
		Kit.text(self, Vector2(tx, p.y + ((2 if tight else 4) if two else 11)), Loc.t(it[1]), big_fs, Color(Color.WHITE.lerp(Kit.SUN, lift), k), "head", 0, 420, 8)
		if two: Kit.text(self, Vector2(tx + 1, p.y + (20 if tight else 26)), it[2], 14 if tight else 15, Color(1, 1, 1, (0.62 + 0.38 * lift) * k), "body", 0, 430, 4)
	# the train
	var ty := y0 + train * gap; Kit.box(self, Rect2(X - 15, ty - 25, 30, 50), Kit.INK, Color(0, 0, 0, 0), 0, 11); Kit.box(self, Rect2(X - 11, ty - 21, 22, 42), Kit.SUN, Color(0, 0, 0, 0), 0, 8); Kit.box(self, Rect2(X - 7, ty - 16, 14, 11), Kit.INK, Color(0, 0, 0, 0), 0, 3)
	draw_circle(Vector2(X - 4, ty + 14), 2.4, Color.WHITE); draw_circle(Vector2(X + 4, ty + 14), 2.4, Color.WHITE)
	name_in.visible = mode == "title"; code_in.visible = side == "join" and lobby.ask.is_empty(); serve_in.visible = side == "settings" and page == 0 and _serves() and Net.told == ""
	var pk := 1.0 - pow(1.0 - clampf(side_t * 5.0, 0, 1), 3.0); lobby.draw(S, pk); if mode == "pause" and side == "": lobby.rules(S, e)
	if mode == "title": _card(S, e)
	else:
		Kit.keys(self, Vector2(136, S.y - 46), [[Pad.cap("Tab"), Loc.t("Resume")], [Game.key_name("build"), Loc.t("Powers")], [Game.key_name("map"), Loc.t("World map")]], e)
		if side == "": _full_pill(S); if Daily.now != "": _daily(S, Daily.now, "", S.y - 124.0, e)
	match side:
		"settings": _settings(S)
		"changes": changes.draw(self, _side_rect(S, pk), pk)
	if status != "": 
		var sw := minf(Kit.width(status, 17, "bold") + 52, 640.0); var sy := S.y - (176.0 if mode == "title" else 124.0)
		Kit.plate(self, Rect2(134, sy, sw, 44), Kit.RED if status_bad else Kit.SUN); Kit.text(self, Vector2(160, sy + 28), status, 17, Color.WHITE, "bold", 0, 590)

func _card(S: Vector2, e: float) -> void:
	## Who you are and what you wear, which language you read, and what is new.
	var y := S.y - 112.0; var ct := Loc.t("Changelog"); var cw := Kit.width(ct, 17, "bold") + 34; var lt := Loc.t("Your look"); var lw := Kit.width(lt, 17, "bold") + 62
	if 654.0 + lw + 14.0 > S.x - 60.0 - cw - LANG_W: lt = ""; lw = 44.0      # no room next to the language: only the hat
	Kit.plate(self, Rect2(134, y, 534 + lw, 72), Game.HERO_COLORS[Game.color]); name_in.position = Vector2(162, y + 14); name_in.size = Vector2(196, 44)
	for i in Game.HERO_COLORS.size():
		var c := Vector2(378 + i * 22, y + 36); var h := hot("c%d" % i, Rect2(c - Vector2(11, 20), Vector2(22, 40)), func(): dirty = 0.5; Game.color = i; ui.on_color.call())
		var on: bool = i == Game.color
		if on: draw_circle(c, 11.5, Color.WHITE, true, -1, true)
		draw_circle(c, (8.5 if on else 7.5) + h * 2.0, Game.HERO_COLORS[i], true, -1, true)
	var lr := Rect2(654, y + 14, lw, 44); pill("look", lr, "", false, func(): ui.open_look()); draw_texture_rect(Icons.tex("hat"), Rect2(lr.position + Vector2(10, 9), Vector2(24, 24)), false); Kit.text(self, lr.position + Vector2(44, 28), lt, 17, Color.WHITE, "bold")
	pill("changes", Rect2(S.x - 40 - cw, S.y - 74, cw, 38), ct, side == "changes", func(): _side("changes"))
	_language("lang", Rect2(S.x - 48 - cw - LANG_W, S.y - 74, LANG_W, 38))
	if side != "": return      # the panel covers what follows
	_full_pill(S); if Game.settings.daily: _daily(S, Daily.of(Daily.day()), Loc.f("Next one in {0} h", [Daily.hours()]), 92.0, e)
	Kit.text(self, Vector2(S.x - 40, S.y - 90), "v" + str(ProjectSettings.get_setting("application/config/version", "dev")), 14, Color(1, 1, 1, 0.75 * e), "bold", 2, 0, 4)

func _daily(S: Vector2, k: String, note: String, y: float, e: float) -> void:
	## Today's silly rule.
	var w := 420.0; var r := Rect2(S.x - 40 - w + (1.0 - e) * 60.0, y, w, 92); var q: Array = Daily.RULES[k]; Kit.plate(self, r, Color("ff9ed8"), Color(Kit.PANEL, 0.94 * e)); lobby.draw_icon(q[2], Rect2(r.position + Vector2(28, 28), Vector2(36, 36)), e)
	Kit.text(self, r.position + Vector2(86, 26), Loc.t("Silly rule of the day"), 13, Color(Kit.DIM, e), "bold", 0, 200); if note != "": Kit.text(self, r.position + Vector2(w - 20, 26), note, 13, Color(Kit.DIM, e), "bold", 2, 130)
	Kit.text(self, r.position + Vector2(86, 50), Loc.t(q[0]), 21, Color(Kit.SUN, e), "head", 0, w - 106); Kit.wrap(self, r.position + Vector2(86, 69), Loc.t(q[1]), w - 106, 13, Color(1, 1, 1, 0.85 * e))

const LANG_W := 136.0
func _language(id: String, r: Rect2) -> void:
	## One button that goes round: every press is the next language. The globe says what it is to whoever cannot read the one that is on.
	var n := range(Loc.LANGS.size()).filter(func(i): return Loc.LANGS[i][0] == Loc.lang)[0] as int
	pill(id, Rect2(r), "", false, func(): ui.set_lang(Loc.LANGS[(n + 1) % Loc.LANGS.size()][0])); var c := Vector2(r.position.x + 24, r.get_center().y); var q := 9.0
	draw_arc(c, q, 0, TAU, 28, Kit.SUN, 1.8, true); draw_line(c - Vector2(q, 0), c + Vector2(q, 0), Kit.SUN, 1.6, true); draw_line(c - Vector2(0, q), c + Vector2(0, q), Kit.SUN, 1.6, true)
	for s in [-1.0, 1.0]: draw_polyline(PackedVector2Array(range(9).map(func(i): return c + Vector2(cos((i / 8.0 - 0.5) * PI) * q * 0.5 * s, sin((i / 8.0 - 0.5) * PI) * q))), Kit.SUN, 1.6, true)
	Kit.text(self, Vector2(r.position.x + 42 + (r.size.x - 54) * 0.5, r.get_center().y + 6), Loc.LANGS[n][1], 17, Color.WHITE, "bold", 1, r.size.x - 54)

func _full_pill(S: Vector2) -> void:
	if OS.has_feature("web"): var ft := Loc.t("Full screen"); var fw := Kit.width(ft, 17, "bold") + 34; pill("full", Rect2(S.x - 40 - fw, 34, fw, 38), ft, Game.settings.full, func(): ui.set_full(not Game.settings.full))

func _side_rect(S: Vector2, k: float) -> Rect2:
	var w := clampf(S.x - 640.0, 480.0, 640.0); var top := 20.0 if S.y < 760.0 else 55.0; var hh := minf(S.y - top - 95.0, 690.0)      # ends above the language row
	return Rect2(S.x - w - 40 + (1.0 - k) * 60.0, maxf(top, (S.y - hh) * 0.5 - 20), w, hh)

func _serves() -> bool: return mode == "title" and not OS.has_feature("web")      # where the server can be chosen: a page has its own, and a room stays where it is
const PAGES := ["General", "Video", "Controls", "Audio", "Crosshair"]
var page := 0                  # of the settings, one of these
func _settings(S: Vector2) -> void:
	var k := 1.0 - pow(1.0 - clampf(side_t * 5.0, 0, 1), 3.0); var st: Dictionary = Game.settings
	var r := _side_rect(S, k); var w := r.size.x; var hh := r.size.y
	Kit.plate(self, r, Kit.SUN, Color(Kit.PANEL, k))
	var web := OS.has_feature("web"); var more := web or _serves(); var rows := 11 if page == 1 else 9 if more else 8; var foot := 34.0 if more or page == 1 else 0.0; var g := minf((hh - 88.0 - foot) / rows, 52.0); var y := r.position.y + 78.0; var lx := r.position.x + 36; var cx := r.position.x + w * 0.42; var cw := w * 0.58 - 36
	var tabs := PAGES.map(func(t): return Loc.t(t)); var wide := tabs.map(func(t): return Kit.width(t, 15, "bold")); var all: float = wide.reduce(func(a, b): return a + b, 8.0 * (tabs.size() - 1))
	var full := all + 16.0 * tabs.size(); var tx := cx if full <= cw else maxf(r.end.x - 36 - full, lx + minf(Kit.width(Loc.t("Settings"), 32, "head"), w * 0.42 - 50) + 14.0)      # a narrow window lets them come closer to the title
	if r.end.x - 36 - tx < all + 6.0 * tabs.size(): tx = maxf(r.end.x - 36 - full, lx)      # or even take its place
	else: Kit.text(self, r.position + Vector2(36, 50), Loc.t("Settings"), 32, Color(1, 1, 1, k), "head", 0, w * 0.42 - 50)
	var pad := (r.end.x - 36 - tx - all) / tabs.size()
	for i in tabs.size(): pill("page%d" % i, Rect2(tx, r.position.y + 22, wide[i] + pad, 36), tabs[i], page == i, func(): page = i; listen = ""); tx += wide[i] + pad + 8.0
	if page == 2: _keys(r, k); return
	if page == 4: _crosses(r, k); return
	var rowy := [y]       # boxed so the helpers below see it move
	var lab := func(t: String) -> void: Kit.text(self, Vector2(lx, rowy[0] + g * 0.5 + 6), Loc.t(t), 18, Color(1, 1, 1, k), "bold", 0, w * 0.42 - 50)
	var seg := func(id: String, opts: Array, cur: int, cb: Callable) -> void:
		var pw := (cw - 8.0 * (opts.size() - 1)) / opts.size()
		for i in opts.size(): pill("%s%d" % [id, i], Rect2(cx + i * (pw + 8), rowy[0] + g * 0.5 - minf(18.0, g * 0.5 - 2.0), pw, minf(36.0, g - 4.0)), opts[i], i == cur, cb.bind(i))
		rowy[0] += g
	var sld := func(id: String, lo: float, hi: float, fmt: Callable) -> void:
		slider(id, Rect2(cx, rowy[0] + g * 0.5 - 4, cw - 78, 8), inverse_lerp(lo, hi, st[id]), _set_slider.bind(id, lo, hi)); Kit.text(self, Vector2(cx + cw, rowy[0] + g * 0.5 + 6), fmt.call(st[id]), 17, Kit.SUN, "num", 2); rowy[0] += g
	var pc := func(x: float) -> String: return "%d%%" % roundi(x * 100)
	if page == 1: _video(lab, seg, sld, pc); Kit.text(self, Vector2(lx, rowy[0] + 18), Loc.t("Low, Medium and High set the five rows below them. Lower the 3D resolution first if the game is slow."), 14, Color(Kit.DIM, k), "body", 0, w - 72); return
	if page == 3:
		lab.call("Master volume"); sld.call("vol", 0.0, 1.0, pc)
		lab.call("Music"); sld.call("music", 0.0, 1.0, pc)
		lab.call("Sound effects"); sld.call("sfx", 0.0, 1.0, pc)
		return
	lab.call("Language"); _language("sl", Rect2(cx, rowy[0] + g * 0.5 - minf(18.0, g * 0.5 - 2.0), minf(cw, LANG_W + 40.0), minf(36.0, g - 4.0))); rowy[0] += g
	lab.call("Mouse sensitivity"); sld.call("sens", 0.2, 3.0, func(x): return "%.2f" % x)
	lab.call("Vertical look"); seg.call("inv", [Loc.t("Normal"), Loc.t("Inverted")], int(st.invert), func(i): dirty = 0.5; st.invert = i == 1)
	lab.call("Damage numbers"); seg.call("dn", [Loc.t("On"), Loc.t("Off")], 0 if st.numbers else 1, func(i): dirty = 0.5; st.numbers = i == 0)
	lab.call("Visibility of friends' shots"); sld.call("pals", 0.0, 1.0, pc)
	lab.call("Your runs on the Pawaboard"); seg.call("brd", [Loc.t("On"), Loc.t("Off")], 0 if st.board else 1, func(i): dirty = 0.5; st.board = i == 0)
	lab.call("Silly rule of the day"); seg.call("day", [Loc.t("On"), Loc.t("Off")], 0 if st.daily else 1, func(i): dirty = 0.5; Daily.turn(i == 0))
	if _serves():
		lab.call("Room server"); var top := maxf(g * 0.5 - 20.0, 3.0); serve_in.position = Vector2(cx, rowy[0] + top); serve_in.size = Vector2(cw, 40.0); serve_in.modulate.a = k
		if Net.told != "": Kit.text(self, Vector2(cx, rowy[0] + g * 0.5 + 6), Net.custom() if Net.custom() != "" else "pawa.dev", 18, Color(Kit.SUN, k), "bold", 0, cw)
		rowy[0] += maxf(g, top + 44.0); Kit.wrap(self, Vector2(lx, rowy[0] + 18), Loc.t("Chosen with --server when the game was started. The one in the settings comes back without it.") if Net.told != "" else Loc.t("Yours or a friend's, such as 192.168.1.20. Everybody in a room needs the same one."), w - 72, 14, Color(Kit.DIM, k))
	if not web: return
	lab.call("Play counts"); seg.call("cnt", [Loc.t("On"), Loc.t("Off")], 0 if counted else 1, func(i): Count.turn(i == 0); counted = Count.on())
	Kit.text(self, Vector2(lx, rowy[0] + 18), Loc.t("Anonymous totals, and in co-op also builds, fights, purchases and marks. No names, no chat."), 14, Color(Kit.DIM, k), "body", 0, w - 72)

func _video(lab: Callable, seg: Callable, sld: Callable, pc: Callable) -> void:
	## What you see, and what it costs: the graphics settings one by one, for whoever wants something between Low and High.
	var st: Dictionary = Game.settings; var v := Ui.video(); var three := [Loc.t("Low"), Loc.t("Medium"), Loc.t("High")]
	lab.call("Full screen"); seg.call("fs", [Loc.t("On"), Loc.t("Off")], 0 if st.full else 1, func(i): ui.set_full(i == 0))
	lab.call("Graphics"); seg.call("gfx", three, int(st.quality) if st.video.is_empty() else -1, func(i): dirty = 0.5; ui.apply_quality(i))
	var row := func(id: String, opts: Array, vals: Array) -> void:
		seg.call(id, opts, vals.find_custom(func(x): return is_equal_approx(x, v[id])), func(i): dirty = 0.5; ui.set_video(id, vals[i]))
	lab.call("3D resolution"); row.call("res", ["50%", "67%", "85%", "100%"], [0.5, 0.67, 0.85, 1.0])
	lab.call("Anti-aliasing"); row.call("aa", [Loc.t("Off"), "2x", "4x"], [0, 1, 2])
	lab.call("Shadows"); row.call("shade", [Loc.t("Off"), Loc.t("Medium"), Loc.t("High")], [0, 1, 2])
	lab.call("Glow"); row.call("glow", [Loc.t("On"), Loc.t("Off")], [1, 0])
	lab.call("Grass and distance"); row.call("far", three, [0, 1, 2])
	lab.call("Text and HUD size"); seg.call("ui", [Loc.t("Small"), Loc.t("Normal"), Loc.t("Large")], int(st.uisize), func(i): dirty = 0.5; st.uisize = i; ui.rescale())
	lab.call("Field of view"); sld.call("fov", 60.0, 100.0, func(x): return "%d°" % roundi(x))
	lab.call("Screen shake"); sld.call("shake", 0.0, 1.0, pc)
	lab.call("Show frames per second"); seg.call("fps", [Loc.t("On"), Loc.t("Off")], 0 if st.fps else 1, func(i): dirty = 0.5; st.fps = i == 0)

const SCENES := [[Color("8fc4e8"), Color("86b25e")], [Color("dcecf7"), Color("f4f9fd")], [Color("141a3c"), Color("1d4a4c")]]      # a meadow, snow and the night: sky and ground
func _crosses(r: Rect2, k: float) -> void:
	## All the crosshairs, and above them the one you have, or the one you point at, in front of what you will see behind it.
	var n := Reticle.ALL.size() / 2; var x := r.position.x + 36; var y := r.position.y + 78.0; var w := r.size.x - 72; var tall := r.end.y - 30.0 - y; var h := minf(tall * 0.34, 190.0); var shown: String = Reticle.row(Game.settings.cross)[0]
	for q in Reticle.ALL: if hover == "cross_" + q[0]: shown = q[0]
	var open := 9.0 * maxf(sin(age * 2.6), 0.0)      # as if you were shooting
	for i in SCENES.size():
		var q := Rect2(x + i * (w + 8.0) / SCENES.size(), y, (w + 8.0) / SCENES.size() - 8.0, h); draw_rect(q, Color(SCENES[i][0], k)); draw_rect(Rect2(q.position + Vector2(0, h * 0.5), Vector2(q.size.x, h * 0.5)), Color(SCENES[i][1], k))
		if k > 0.5: Reticle.draw(self, q.get_center(), shown, open)
	y += h + 12.0; var tw := (w + 8.0) / n - 8.0; var th := minf((tall - h - 20.0) * 0.5, 170.0)
	for i in Reticle.ALL.size():
		var q: Array = Reticle.ALL[i]; var on: bool = Reticle.row(Game.settings.cross) == q; var b := Rect2(x + (i % n) * (tw + 8.0), y + (i / n) * (th + 8.0), tw, th)
		var lit := hot("cross_" + q[0], b, func(): dirty = 0.5; Game.settings.cross = q[0])
		Kit.box(self, b, Kit.q(Color(Color("4d7a78").lerp(Color("6aa09c"), lit), k)), Kit.q(Color(Kit.SUN if on else Color.WHITE, k * (1.0 if on else lit * 0.9))), 4 if on else 2, 12)
		var z := minf(1.5, (th - 30.0) / 56.0)
		if k > 0.5: draw_set_transform(Vector2(b.get_center().x, b.position.y + (th - 24.0) * 0.5 - 3.0 * z), 0.0, Vector2(z, z)); Reticle.draw(self, Vector2.ZERO, q[0]); draw_set_transform(Vector2.ZERO)
		Kit.text(self, Vector2(b.get_center().x, b.end.y - 11.0), Loc.t(q[1]), 15, Color(Kit.SUN if on else Color.WHITE, k), "bold", 1, tw - 10.0, 5)

func _keys(r: Rect2, k: float) -> void:
	## What every key does, or every button for whoever holds a pad. Click one, then press the one you would rather use.
	var pad := Pad.live()
	var w := r.size.x; var low := r.size.y < 560.0; var by := r.end.y - (44.0 if low else 94.0)      # a low window keeps the keys and leaves out the two hints
	var ids: Array = Pad.DEF.keys() if pad else Game.KEYS.keys(); var y := r.position.y + 72.0; var g := (by - 8.0 - y) / (ids.size() + (3 if pad else 1)); var lx := r.position.x + 36; var cx := r.position.x + w * 0.62; var cw := w * 0.38 - 36
	for i in ids.size():
		var id: String = ids[i]; var info := Loc.t(Game.KEYS["jump"][1]) if id == "jump2" else Loc.t(Game.KEYS[id][1]) if Game.KEYS.has(id) else (Loc.t("Fire the left power") if id == "fire0" else Loc.t("Fire the right power")); var on: bool = listen == id
		if id.length() == 2: info += "   " + Loc.t(Game.DRINKS[Game.DRINK_KEYS[int(id[1])]][1])
		if pad and id == "map": info += "   " + Loc.t("Save the photo")
		Kit.text(self, Vector2(lx, y + g * 0.5 + 6), info, 16, Color(1, 1, 1, k), "bold", 0, w * 0.62 - 50)
		pill("key_" + id, Rect2(cx, y + 2, cw, g - 5), "", on, func(): listen = "" if listen == id else id)
		Kit.text(self, Vector2(cx + cw * 0.5, y + g * 0.5 + 4.5), (Loc.t("Press a button") if pad else Loc.t("Press a key")) if on else Game.key_name(id), int(clampf(g - 9.0, 10.0, 15.0)), Kit.INK if on else Color.WHITE, "bold", 1, cw - 14)
		y += g
	if pad:
		for q in [["padsens", Loc.t("Stick sensitivity"), 0.3, 2.5, "%.2f" % Game.settings.padsens], ["rumble", Loc.t("Vibration"), 0.0, 1.0, "%d%%" % roundi(Game.settings.rumble * 100.0)]]:
			var mid := y + g * 0.5; Kit.text(self, Vector2(lx, mid + 6), q[1], 16, Color(1, 1, 1, k), "bold", 0, w * 0.62 - 50); slider(q[0], Rect2(cx, mid - 4, cw - 56, 8), inverse_lerp(q[2], q[3], Game.settings[q[0]]), _set_slider.bind(q[0], q[2], q[3])); Kit.text(self, Vector2(cx + cw, mid + 6), q[4], 15, Kit.SUN, "num", 2); y += g
		Kit.text(self, Vector2(lx, y + g * 0.5 + 6), Loc.t("Controller aim"), 16, Color(1, 1, 1, k), "bold", 0, w * 0.42 - 50)
		var modes := [Loc.t("Auto-aim"), Loc.t("Aim assist"), Loc.t("Off")]
		var step := (w * 0.58 - 30.0) / modes.size()
		for i in modes.size():
			pill("assist%d" % i, Rect2(r.position.x + w * 0.42 + i * step, y + 2, step - 6, g - 5), modes[i], Pad.aim_mode() == i, func():
				dirty = 0.5; Game.settings.assist = i != Pad.Aim.OFF; Game.settings.pad_auto = i == Pad.Aim.AUTO)
	else: Kit.text(self, Vector2(lx, y + g * 0.5 + 6), Loc.t("Fire your two powers"), 16, Color(1, 1, 1, k), "bold", 0, w * 0.62 - 50); Kit.text(self, Vector2(cx + cw * 0.5, y + g * 0.5 + 6), Loc.t("Left and right mouse button"), 14, Color(Kit.DIM, k), "bold", 1, cw)
	var both := mode == "pause" and not Game.practice; var bw := (w - 80.0) * 0.5
	pill("keysreset", Rect2(r.end.x - 36 - bw, by, bw, 32), Loc.t("Back to the usual buttons") if pad else Loc.t("Back to the usual keys"), false, _usual)
	if both: pill("again", Rect2(lx, by, bw, 32), Loc.t("First steps again"), false, func(): Game.ui.hud.begin(); ui.close_all())
	if low: return
	Kit.text(self, Vector2(lx, r.end.y - 38), Loc.f("{0} opens this menu. Names and room codes need a keyboard.", [Pad.label(Pad.MENU)]) if pad else Loc.t("Tab opens this menu. Enter opens the chat when you play together."), 14, Color(Kit.DIM, k), "body", 0, w - 72)
	Kit.text(self, Vector2(lx, r.end.y - 18), Loc.t("Hold dash to sprint. Dashing makes you untouchable for a moment.") if pad else Loc.t("Forward twice also sprints. Dashing makes you untouchable for a moment."), 14, Color(Kit.DIM, k), "body", 0, w - 72)

func _usual() -> void:
	if Pad.live(): Game.settings.pad = {}
	else: Game.settings.keys = {}
	listen = ""; Game.save(); Game.changed.emit()

func _input(e: InputEvent) -> void:
	if listen == "" or not visible: return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode in [KEY_TAB, KEY_ENTER, KEY_KP_ENTER]: Sfx.play("deny", -8.0); get_viewport().set_input_as_handled(); return      # the menu and the chat always sit there
		if e.physical_keycode != KEY_ESCAPE and e.physical_keycode != KEY_NONE: Game.rebind(listen, e.physical_keycode); Sfx.play("slot", -6.0)
		listen = ""; get_viewport().set_input_as_handled()

func _set_slider(x: float, id: String, lo: float, hi: float) -> void:
	dirty = 0.5; Game.settings[id] = lerpf(lo, hi, x); if id == "vol": Sfx.apply_volume()
	elif id == "rumble": Pad.I.struck(0.1)      # so that you feel what you choose

func _unhandled_key_input(e: InputEvent) -> void:
	if is_visible_in_tree() and side == "changes" and e.pressed:
		var d: float = {KEY_DOWN: 60.0, KEY_UP: -60.0, KEY_PAGEDOWN: changes.room * 0.9, KEY_PAGEUP: -changes.room * 0.9, KEY_HOME: -1e9, KEY_END: 1e9}.get(e.physical_keycode, 0.0)
		if d != 0.0: changes.by(d); get_viewport().set_input_as_handled(); return
	super(e)
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and side == "changes" and e.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]: changes.by(72.0 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -72.0); accept_event(); return
	if e is InputEventMouseButton and e.pressed and side == "join" and e.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]: lobby.scroll += 72.0 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -72.0; accept_event(); return
	super(e)
