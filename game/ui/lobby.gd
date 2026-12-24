class_name Lobby
extends Node
## Everything about making and finding worlds: the room list, hosting, and choosing an ascension level.
## Drawn onto the title menu, which lends it its buttons.
const LEVELS := Asc.TOP + 1
var m: MenuUi
var link := ["", ""]           # the room of an invite link, and its password
var tried := ""                # the code we last asked for
var room_in: LineEdit; var pass_in: LineEdit; var find_in: LineEdit; var key_in: LineEdit
var level := 0                   # for the world about to be made
var closed := false              # behind a password
var list: Array = []             # what the server sent, see listRooms() in server.js
var state := "wait"              # wait | ok | none
var ask := {}                    # the room that wants a password
var want := -1                   # only this ascension level
var open_only := false
var scroll := 0.0; var smax := 0.0
var http: HTTPRequest; var next := 0.0

func _init(menu: MenuUi) -> void: m = menu

func _ready() -> void:
	room_in = _edit(24); find_in = _edit(24); pass_in = _edit(24); key_in = _edit(24); key_in.secret = true
	key_in.text_submitted.connect(func(_t): _enter()); pass_in.text_submitted.connect(func(_t): _open_room()); room_in.text_submitted.connect(func(_t): _open_room())
	http = HTTPRequest.new(); http.timeout = 8.0; http.accept_gzip = false; http.process_mode = Node.PROCESS_MODE_ALWAYS; add_child(http); http.request_completed.connect(_got)
	Net.locked.connect(_locked)

func _edit(n: int) -> LineEdit:
	var e := Kit.edit("", "", n); m.add_child(e); e.visible = false; e.text_changed.connect(func(t): scroll = 0.0; m.ui.want_names(t)); return e
func edits() -> Array: return [room_in, pass_in, find_in, key_in]
func relang() -> void: for e in edits(): Kit.style_edit(e)
func opts(mode: String, code := "") -> Dictionary:
	if mode == "host": var n := room_in.text.strip_edges(); return {"new": {"name": n if n != "" else _default_name(), "pass": pass_in.text if closed else "", "asc": level}}
	if mode != "join": return {}
	tried = code.to_upper(); var p: String = key_in.text if not ask.is_empty() and str(ask.code) == tried else (link[1] if link[0] == tried else "")
	return {"pass": p} if p != "" else {}
func refused(why: String) -> void: if why == "Wrong password" and m.side == "join" and ask.is_empty(): _locked(tried)      # an old link: let them type the new one
func _default_name() -> String: var n: String = m.name_in.text.strip_edges(); return Loc.f("{0}'s room", [n if n != "" else Game.pname])

func opened(side: String) -> void:
	ask = {}; level = 0; scroll = 0.0
	if side == "join": next = 0.0; key_in.text = ""
	if side == "host": room_in.placeholder_text = _default_name()

# ------------------------------------------------------------------ the list
static func address() -> String: var u := Net.default_url().replace("wss://", "https://").replace("ws://", "http://"); return u.trim_suffix("/ws") + "/rooms"

func _process(dt: float) -> void:
	if not m.visible or m.side != "join": return
	next -= dt
	if next <= 0.0 and http.get_http_client_status() == HTTPClient.STATUS_DISCONNECTED: next = 5.0; if http.request(address()) != OK: state = "none"

func _got(res: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	var d = JSON.parse_string(body.get_string_from_utf8()) if res == HTTPRequest.RESULT_SUCCESS and code == 200 else null
	if not d is Dictionary or not d.get("rooms") is Array: state = "none"; list = []; return
	state = "ok"; list = d.rooms.filter(func(r): return r is Dictionary and r.has_all(["code", "name", "host", "players", "max", "locked", "asc", "bosses", "v"]) and r.v is String and r.v == Net.version())
	for r in list: m.ui.want_names(str(r.name) + str(r.host))

func shown() -> Array:
	## What the search leaves, with rooms you can walk into first.
	var q := find_in.text.strip_edges().to_lower(); var l := list.filter(func(r): return (want < 0 or int(r.asc) == want) and not (open_only and r.locked) and (q == "" or str(r.name).to_lower().contains(q) or str(r.host).to_lower().contains(q) or str(r.code).to_lower() == q))
	var rank := func(r) -> float: return (4.0 if r.players >= r.max else 0.0) + (2.0 if r.locked else 0.0) - r.players * 0.1
	l.sort_custom(func(a, b): return rank.call(a) < rank.call(b)); return l

func pick(r: Dictionary) -> void:
	if r.players >= r.max: m.ui.say(Loc.t("That room is full"), true); return
	key_in.text = ""
	if r.locked: ask = r; key_in.grab_focus.call_deferred()
	else: ask = {}; m.ui.go("join", str(r.code))
func _enter() -> void: if not ask.is_empty() and key_in.text != "": m.ui.go("join", str(ask.code))
func _open_room() -> void:
	if closed and pass_in.text == "": m.ui.say(Loc.t("Type a password first."), true); return
	m.ui.go("host", "")

func _locked(code: String) -> void:
	## Came by code or by link, and there is a lock.
	m.side = "join"; key_in.text = ""; ask = {"code": code, "name": code, "host": "", "locked": true}
	for r in list: if r.code == code: ask = r
	m.ui.say(Loc.t("That room has a password."), true); key_in.grab_focus.call_deferred()

# ------------------------------------------------------------------ drawing
func panel(S: Vector2, w: float, h: float, k: float) -> Rect2:
	w = minf(w, S.x - 600.0); h = minf(h, S.y - 190.0); return Rect2(S.x - w - 40 + (1.0 - k) * 60.0, (S.y - h) * 0.5 - 20, w, h)

func draw(S: Vector2, k: float) -> void:
	for e in edits(): e.modulate.a = k
	match m.side:
		"host": _host(S, k)
		"new": _new(S, k)
		"join": _rooms(S, k)
	room_in.visible = m.side == "host"; pass_in.visible = m.side == "host" and closed; find_in.visible = m.side == "join"; key_in.visible = m.side == "join" and not ask.is_empty()

func _levels(r: Rect2, k: float) -> void:
	## Eleven stops, and what each one adds.
	Kit.text(m, r.position + Vector2(0, 16), Loc.t("Ascension"), 20, Color(1, 1, 1, k), "head"); Kit.text(m, Vector2(r.end.x, r.position.y + 16), Loc.t("Stays the same for the whole run"), 14, Color(Kit.DIM, k), "body", 2)
	var g := 6.0; var w := (r.size.x - g * (LEVELS - 1)) / LEVELS
	for i in LEVELS: m.pill("asc%d" % i, Rect2(r.position.x + i * (w + g), r.position.y + 28, w, 38), str(i), i == level, func(): level = i, Asc.color(i))
	var y := r.position.y + 80.0; var rh := minf((r.end.y - y) / Asc.TOP, 38.0)
	if level == 0: Kit.text(m, Vector2(r.position.x, y + 14), Loc.t("The world as it comes. Each level adds a rule and keeps those before it."), 14, Color(Kit.DIM, k), "body", 0, r.size.x)
	if level == 0: y += 24.0; rh = minf((r.end.y - y) / Asc.TOP, 38.0)
	var one := rh < 14.0; if one: rh = 24.0      # no room for the whole list: only what the chosen level adds
	for i in Asc.TOP:
		if one and i != maxi(level, 1) - 1: continue
		var on := i < level; var q := y + (0 if one else i) * rh + rh * 0.5; var c := Asc.color(i + 1); m.draw_circle(Vector2(r.position.x + 12, q), 11, Color(c if on else Color.WHITE, k * (1.0 if on else 0.13)), true, -1, true); Kit.text(m, Vector2(r.position.x + 12, q + 5), str(i + 1), 13, Color(Kit.INK if on else Color.WHITE, k * (1.0 if on else 0.5)), "num", 1)
		var nw := Kit.text(m, Vector2(r.position.x + 34, q + 6), Loc.t(Asc.RULES[i][0]), 16, Color(1, 1, 1, k * (1.0 if on else 0.42)), "bold", 0, 190); var dx := r.position.x + maxf(34 + nw + 14, 196.0); Kit.text(m, Vector2(dx, q + 6), Loc.t(Asc.RULES[i][1]), 14, Color(Kit.DIM.lerp(Color.WHITE, 0.4 if on else 0.0), k * (1.0 if on else 0.55)), "body", 0, r.end.x - dx)

func _new(S: Vector2, k: float) -> void:
	var r := panel(S, 780.0, 640.0, k); Kit.plate(m, r, Kit.SUN, Color(Kit.PANEL, k)); var x := r.position.x + 36; var w := r.size.x - 72; Kit.text(m, r.position + Vector2(36, 48), Loc.t("New game"), 30, Color(1, 1, 1, k), "head")
	var old: bool = Game.stats.time > 60.0; Kit.text(m, r.position + Vector2(36, 76), Loc.t("Start from nothing. This erases your solo progress") if old else Loc.t("The whole world, just you"), 16, Color(Kit.RED.lightened(0.2) if old else Kit.DIM, k), "bold", 0, w)
	_levels(Rect2(x, r.position.y + 100, w, r.size.y - 188), k)
	m.big("newgo", Rect2(x, r.end.y - 74, w, 52), Loc.t("Erase and start") if old else Loc.t("Start"), func(): Game.new_game(level); m.ui.go("solo", ""), Kit.RED if old else Kit.SUN)

func _host(S: Vector2, k: float) -> void:
	var r := panel(S, 780.0, 700.0, k); Kit.plate(m, r, Kit.ICE, Color(Kit.PANEL, k)); var x := r.position.x + 36; var w := r.size.x - 72; var hw := (w - 20) * 0.5; Kit.text(m, r.position + Vector2(36, 46), Loc.t("Open a room"), 30, Color(1, 1, 1, k), "head"); var bt := Loc.t("Back"); var bw := Kit.width(bt, 16, "bold") + 40; m.pill("hostback", Rect2(r.end.x - 36 - bw, r.position.y + 20, bw, 36), bt, false, func(): m._side("join")); Kit.text(m, Vector2(r.end.x - 50 - bw, r.position.y + 43), Loc.t("Up to 6 players. Everyone starts fresh"), 15, Color(Kit.DIM, k), "body", 2, w * 0.5)
	var y := r.position.y + 66; Kit.text(m, Vector2(x, y + 16), Loc.t("Room name"), 16, Color(1, 1, 1, k), "bold"); room_in.position = Vector2(x, y + 24); room_in.size = Vector2(hw, 42)
	var x2 := x + hw + 20; Kit.text(m, Vector2(x2, y + 16), Loc.t("Who can come in"), 16, Color(1, 1, 1, k), "bold"); var pw := (hw - 8) * 0.5
	m.pill("pub", Rect2(x2, y + 25, pw, 40), Loc.t("Everybody"), not closed, func(): closed = false, Kit.MINT); m.pill("prv", Rect2(x2 + pw + 8, y + 25, pw, 40), Loc.t("With a password"), closed, func(): closed = true; pass_in.grab_focus.call_deferred(), Kit.SUN)
	y += 78; Kit.text(m, Vector2(x, y + 26 if closed else y + 14), Loc.t("Everybody sees it in the list. To get in, they need:") if closed else Loc.t("Your room appears in the list, and anybody can join you."), 14, Color(Kit.DIM, k), "body", 0, hw if closed else w); pass_in.position = Vector2(x2, y); pass_in.size = Vector2(hw, 42)
	var ly := y + (54.0 if closed else 28.0); _levels(Rect2(x, ly, w, r.end.y - 88 - ly), k)
	m.big("hostgo", Rect2(x, r.end.y - 72, w, 52), Loc.t("Open the room"), _open_room, Kit.ICE)

func _rooms(S: Vector2, k: float) -> void:
	var r := panel(S, 900.0, 720.0, k); Kit.plate(m, r, Kit.ICE, Color(Kit.PANEL, k)); var x := r.position.x + 32; var w := r.size.x - 60; Kit.text(m, r.position + Vector2(32, 46), Loc.t("Find a room"), 30, Color(1, 1, 1, k), "head"); var nt := Loc.t("Open a room"); var nw := Kit.width(nt, 22, "head") + 44; m.big("newroom", Rect2(r.end.x - 28 - nw, r.position.y + 14, nw, 40), nt, func(): m._side("host"), Kit.SUN)
	var l := shown(); if state == "ok": Kit.text(m, Vector2(r.end.x - 48 - nw, r.position.y + 42), Loc.f("Rooms: {0}   Players: {1}", [list.size(), int(list.reduce(func(a, q): return a + q.players, 0))]), 15, Color(Kit.DIM, k), "bold", 2)
	var y := r.position.y + 64; find_in.position = Vector2(x, y); find_in.size = Vector2(w - 190, 40); find_in.placeholder_text = Loc.t("Search by room or host"); m.pill("fopen", Rect2(x + w - 180, y, 180, 40), Loc.t("Hide locked rooms"), open_only, func(): open_only = not open_only; scroll = 0.0, Kit.MINT)
	y += 50; var lw := Kit.text(m, Vector2(x, y + 21), Loc.t("Ascension"), 15, Color(1, 1, 1, k), "bold") + 12; var aw := Kit.width(Loc.t("Any"), 14, "bold") + 26; m.pill("fany", Rect2(x + lw, y, aw, 30), Loc.t("Any"), want < 0, func(): want = -1; scroll = 0.0, Color.WHITE); var pw := minf((w - lw - aw) / LEVELS - 5.0, 48.0)
	for i in LEVELS: m.pill("fa%d" % i, Rect2(x + lw + aw + 5 + i * (pw + 5), y, pw, 30), str(i), want == i, func(): want = i; scroll = 0.0, Asc.color(i))
	var foot := r.end.y - 70.0; var box := Rect2(x, y + 42, w, foot - y - 56); var rh := 66.0; smax = maxf(l.size() * (rh + 6) - 6 - box.size.y, 0.0); scroll = clampf(scroll, 0.0, smax)
	if l.is_empty():
		var t := Loc.t("Looking for rooms...") if state == "wait" else (Loc.t("The room list is not available right now. Codes still work.") if state == "none" else (Loc.t("Nobody has a room open right now. Open one, and others will find you here.") if list.is_empty() else Loc.t("No room fits that search.")))
		Kit.wrap(m, box.position + Vector2(box.size.x * 0.5, box.size.y * 0.4), t, w - 80, 17, Color(Kit.DIM, k), "bold", 1)
	for i in l.size():
		var q := Rect2(box.position.x, box.position.y + i * (rh + 6) - scroll, w - (12 if smax > 0.0 else 0), rh); var a: float = clampf(1.0 + minf(q.position.y - box.position.y, box.end.y - q.end.y) / (rh * 0.5), 0.0, 1.0) * k
		if a > 0.05: _row(q, l[i], a, i)
	if smax > 0.0: var bh := maxf(box.size.y * box.size.y / (box.size.y + smax), 30.0); Kit.box(m, Rect2(box.end.x - 5, box.position.y + scroll / smax * (box.size.y - bh), 5, bh), Color(1, 1, 1, 0.4 * k), Color(0, 0, 0, 0), 0, 3)
	m.draw_line(Vector2(x, foot - 6), Vector2(x + w, foot - 6), Color(1, 1, 1, 0.14 * k), 2.0)
	if ask.is_empty():
		Kit.text(m, Vector2(x, foot + 32), Loc.t("Have a code?"), 18, Color(1, 1, 1, k), "bold"); m.code_in.position = Vector2(x + w - 330, foot + 4); m.code_in.size = Vector2(170, 48); m.big("joingo", Rect2(x + w - 150, foot + 5, 150, 44), Loc.t("Join"), func(): m.ui.go("join", m.code_in.text), Kit.ICE)
	else:
		Kit.text(m, Vector2(x, foot + 32), Loc.f("Password for {0}", [ask.name]), 18, Color(Kit.SUN, k), "bold", 0, w - 420); key_in.position = Vector2(x + w - 400, foot + 6); key_in.size = Vector2(190, 42); m.big("keygo", Rect2(x + w - 200, foot + 5, 120, 44), Loc.t("Join"), _enter, Kit.SUN); m.pill("keyno", Rect2(x + w - 70, foot + 7, 70, 40), Loc.t("Back"), false, func(): ask = {}; key_in.text = "")

func _row(q: Rect2, r: Dictionary, a: float, i: int) -> void:
	var full: bool = r.players >= r.max; var sel: bool = ask.get("code", "") == r.code; var h := m.hot("room%d" % i, q, pick.bind(r)) if a > 0.5 else 0.0; var c := Kit.SUN if r.locked else Kit.MINT; var al := a * (0.5 if full else 1.0)
	Kit.box(m, q, Kit.q(Color(Color("241a52").lerp(c.darkened(0.62), h), a)), Kit.q(Color(Color.WHITE if sel else c, a * (1.0 if sel else 0.22 + 0.78 * h))), 3 if sel else 2, 12)
	m.draw_texture_rect(Icons.tex("lock" if r.locked else "door"), Rect2(q.position + Vector2(14, 17), Vector2(32, 32)), false, Color(1, 1, 1, al))
	var rx := q.end.x - 18; Kit.text(m, Vector2(rx, q.position.y + 29), "%d / %d" % [r.players, r.max], 20, Color(Kit.RED if full else Color.WHITE, al), "num", 2); Kit.text(m, Vector2(rx, q.position.y + 50), Loc.t("Full") if full else Loc.t("players"), 13, Color(Kit.DIM, al), "bold", 2)
	# which bosses are down, in the order you meet them
	var nb := Geo.ARENAS.size(); var bw := 16.0; var bx := rx - 88 - nb * bw; var n := 0
	for b in nb: var dn: bool = Geo.ARENAS[b].boss in r.bosses; n += int(dn); Kit.stop(m, Vector2(bx + b * bw + 8, q.position.y + 23), 6.0, Color(Kit.SUN if dn else Color("6b6780"), al), 1.0 if dn else 0.0)
	Kit.text(m, Vector2(bx, q.position.y + 50), Loc.f("Bosses {0} / {1}", [n, nb]), 13, Color(Kit.DIM, al), "bold")
	var lv := int(r.asc); var ac := Asc.color(lv); var ax := bx - 62; Kit.box(m, Rect2(ax, q.position.y + 10, 42, 26), Kit.q(Color(ac, al)), Color(0, 0, 0, 0), 0, 8); Kit.text(m, Vector2(ax + 21, q.position.y + 30), str(lv), 18, Color(Kit.INK, al), "num", 1); Kit.text(m, Vector2(ax + 21, q.position.y + 50), Loc.t("Ascension"), 13, Color(Kit.DIM, al), "bold", 1, 70)
	Kit.text(m, q.position + Vector2(60, 29), str(r.name), 19, Color(1, 1, 1, al), "bold", 0, ax - q.position.x - 84); Kit.text(m, q.position + Vector2(60, 51), Loc.f("Host: {0}", [r.host]), 14, Color(Kit.DIM, al), "body", 0, ax - q.position.x - 84)

func rules(S: Vector2, k: float) -> void:
	## In the pause menu: what this world is like.
	if Game.asc == 0: return
	var h := 74.0 + Game.asc * 48.0; var r := Rect2(S.x - 460, maxf((S.y - h) * 0.5, 30.0), 420, h); Kit.plate(m, r, Asc.color(Game.asc), Color(Kit.PANEL, 0.94 * k)); Kit.text(m, r.position + Vector2(30, 42), Loc.f("Ascension {0}", [Game.asc]), 26, Color(1, 1, 1, k), "head")
	for i in Game.asc: var y := r.position.y + 66 + i * 48.0; Kit.text(m, Vector2(r.position.x + 30, y + 16), Loc.t(Asc.RULES[i][0]), 16, Color(Asc.color(i + 1), k), "bold"); Kit.text(m, Vector2(r.position.x + 30, y + 35), Loc.t(Asc.RULES[i][1]), 13, Color(1, 1, 1, 0.8 * k), "body", 0, 366)
