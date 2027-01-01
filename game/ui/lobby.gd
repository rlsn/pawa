class_name Lobby
extends Node
## Everything about making and finding worlds: the room list, hosting, and choosing an ascension level.
## Drawn onto the title menu, which lends it its buttons.
const LEVELS := Asc.TOP + 1
const TEST_FILTER := LEVELS       # a room type, never an ascension sent over the wire
var m: MenuUi
var link := ["", ""]           # the room of an invite link, and its password
var tried := ""                # the code we last asked for
var room_in: LineEdit; var pass_in: LineEdit; var find_in: LineEdit; var key_in: LineEdit
var level := 0                   # for the world about to be made
var test_mode := false           # only offered when opening a fresh room
var fresh_map := true            # on a map nobody has seen, instead of the classic one
var closed := false              # behind a password
var list: Array = []             # what the server sent, see listRooms() in server.js
var state := "wait"              # wait | ok | none
var ask := {}                    # the room that wants a password
var want := -1                   # only this ascension level
var open_only := false
var scroll := 0.0; var smax := 0.0
var from := ""                   # the save about to be opened as a room
var swap := ""                   # the save a new world replaces, when all are in use
var sure := ""                   # the save somebody wants to erase: asks twice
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
	if mode == "host":
		var n := room_in.text.strip_edges()
		var room := {"name": n if n != "" else _default_name(), "pass": pass_in.text if closed else "", "asc": int(Game.worlds.all[from].asc) if from != "" else level, "world": from if from != "" else Worlds.new_id(fresh_map)}
		if test_mode and from == "": room.merge({"test": true, "asc": 0}, true)
		return {"new": room}
	if mode != "join": return {}
	tried = code.to_upper(); var p: String = key_in.text if not ask.is_empty() and str(ask.code) == tried else (link[1] if link[0] == tried else "")
	return {"pass": p} if p != "" else {}
func refused(why: String) -> void: if why == "Wrong password" and m.side == "join" and ask.is_empty(): _locked(tried)      # an old link: let them type the new one
func _default_name() -> String: var n: String = m.name_in.text.strip_edges(); return Loc.f("{0}'s room", [n if n != "" else Game.pname])

func opened(side: String) -> void:
	ask = {}; level = 0; test_mode = false; scroll = 0.0; from = ""; swap = ""; sure = ""; Game.swap = ""
	if side == "join": key_in.text = ""
	if side in ["join", "saves"]: next = 0.0
	if side == "host": room_in.placeholder_text = _default_name()

# ------------------------------------------------------------------ the list
static func address() -> String: var u := Net.default_url().replace("wss://", "https://").replace("ws://", "http://"); return u.trim_suffix("/ws") + "/rooms"

func moved() -> void: http.cancel_request(); list = []; state = "wait"; next = 0.0      # another server

func _process(dt: float) -> void:
	if not m.visible or not (m.side == "join" or m.side == "saves"): return
	next -= dt
	if next <= 0.0 and http.get_http_client_status() == HTTPClient.STATUS_DISCONNECTED: next = 5.0; if http.request(address()) != OK: state = "none"

func _got(res: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	var d = JSON.parse_string(body.get_string_from_utf8()) if res == HTTPRequest.RESULT_SUCCESS and code == 200 else null
	if not d is Dictionary or not d.get("rooms") is Array: state = "none"; list = []; return
	state = "ok"; list = d.rooms.filter(func(r): return r is Dictionary and r.has_all(["code", "name", "host", "players", "max", "locked", "asc", "bosses", "v"]) and r.v is String)
	if not OS.has_feature("web") and not list.is_empty() and list.all(func(r): return Net.newer(r.v)): state = "old"
	list = list.filter(func(r): return r.v == Net.version())
	for r in list: m.ui.want_names(str(r.name) + str(r.host))

func shown() -> Array:
	## What the search leaves, with rooms you can walk into first.
	var q := find_in.text.strip_edges().to_lower(); var l := list.filter(func(r): return (want < 0 or (TEST_FILTER if r.get("test", false) else int(r.asc)) == want) and not (open_only and r.locked) and (q == "" or str(r.name).to_lower().contains(q) or str(r.host).to_lower().contains(q) or str(r.code).to_lower() == q))
	var rank := func(r) -> float: return (4.0 if r.players >= r.max else 0.0) + (2.0 if r.locked else 0.0) - r.players * 0.1
	l.sort_custom(func(a, b): return rank.call(a) < rank.call(b)); return l

func pick(r: Dictionary) -> void:
	if r.players >= r.max: m.ui.say(Loc.t("That room is full"), true); return
	key_in.text = ""
	if r.locked: ask = r; key_in.grab_focus.call_deferred()
	else: ask = {}; m.ui.go("join", str(r.code))
func _enter() -> void: if not ask.is_empty() and key_in.text != "": m.ui.go("join", str(ask.code))
func _open_room() -> void:
	if test_mode and from == "": swap = ""; Game.swap = ""
	elif not _placed(): return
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
		"saves", "keep": _saves(S, k)
	room_in.visible = m.side == "host"; pass_in.visible = m.side == "host" and closed; find_in.visible = m.side == "join"; key_in.visible = m.side == "join" and not ask.is_empty()

func _pick_mode(i: int, filtering: bool) -> void:
	if filtering: want = i; scroll = 0.0; return
	if from != "": return
	test_mode = i == TEST_FILTER
	if test_mode: level = 0; swap = ""; Game.swap = ""; m.status = ""
	else: level = i

func _mode_buttons(r: Rect2, k: float, filtering := false) -> float:
	## The two named modes sit together, also on a narrow screen where they get their own row.
	var offer := filtering or (m.side == "host" and from == "")
	var named := 2 if offer else 1
	var selected := want if filtering else (TEST_FILTER if test_mode else level)
	var g := 4.0 if r.size.x < 520.0 else (5.0 if filtering else 6.0)
	var split := offer and r.size.x < 430.0
	var available := r.size.x - g * (Asc.TOP + named - 1)
	var wide := maxf(82.0, available * 2.6 / (Asc.TOP + named * 2.6))
	var w := (available - named * wide) / Asc.TOP
	if split: w = (r.size.x + g) / Asc.TOP - g; wide = (r.size.x - g) * 0.5
	var x := r.position.x; var y := r.position.y
	for i in Asc.TOP + named:
		if split and i == Asc.TOP: x = r.position.x; y += r.size.y + g
		var q := Rect2(x, y, wide if i >= Asc.TOP else w, r.size.y)
		var id := ("ftest" if filtering else "testmode") if i == TEST_FILTER else ("fa%d" if filtering else "asc%d") % i
		var c := Kit.ICE if i == TEST_FILTER else Asc.color(i)
		m.pill(id, q, Loc.t("Test mode") if i == TEST_FILTER else Asc.label(i), i == selected, _pick_mode.bind(i, filtering), c)
		if not filtering and i >= Asc.TOP and selected != i: Kit.box(m, q, Color.TRANSPARENT, Color(c, 0.75 * k), 2, 12)
		x = q.end.x + g
	return y + r.size.y

func _test_details(r: Rect2, k: float) -> void:
	var tip := Loc.f("Press {0} to browse modules by category and try combinations in the open world.", [Game.key_name("build")])
	var note := Loc.t("This room uses no save slot. Progress is not saved.")
	var mid := r.get_center()
	if r.size.y < 48.0:
		Kit.text(m, mid + Vector2(0, 5), tip, 14, Color(1, 1, 1, k), "bold", 1, r.size.x)
		return
	if r.size.y >= 144:
		var row := ["home", "x2", "spark", "fire"]
		for i in row.size(): Kit.tile(m, Rect2(mid.x - 116 + i * 60, mid.y - 66, 52, 52), row[i], 0.0, k)
		mid.y += 28.0
	Kit.text(m, mid + Vector2(0, -5), tip, 18, Color(1, 1, 1, k), "bold", 1, r.size.x)
	Kit.text(m, mid + Vector2(0, 21), note, 15, Color(Kit.SUN, k), "body", 1, r.size.x)

func _levels(r: Rect2, k: float) -> void:
	if from != "": level = int(Game.worlds.all[from].asc)
	var compact := m.side == "host" and r.size.y < 116.0 + (80.0 if test_mode and Game.worlds.full() else 0.0)
	var buttons := Rect2(r.position.x, r.position.y + 28, r.size.x, 30 if compact else 38)
	if compact: buttons.position.y -= 28
	var end := _mode_buttons(buttons, k)
	if buttons.position.y > r.position.y:
		var detail := Loc.t("One life, and the same level for the whole run") if level < Asc.TOP else Loc.t("One life, and the monsters grow with every wave")
		if test_mode: detail = Loc.t("This room uses no save slot. Progress is not saved.") if r.end.y - end + 12 < 48 else Loc.t("All modules unlocked")
		var title := Kit.text(m, r.position + Vector2(0, 16), Loc.t("Ascension"), 20, Color(1, 1, 1, k), "head")
		Kit.text(m, Vector2(r.end.x, r.position.y + 16), detail, 14, Color(Kit.ICE if test_mode else Kit.DIM, k), "body", 2, r.size.x - title - 12.0)
	if test_mode: _test_details(Rect2(r.position.x, end, r.size.x, r.end.y - end + 12), k); return
	if m.side == "host" and end + 56.0 > r.end.y: return
	var y := end + 14.0; var rh := minf((r.end.y - y) / Asc.TOP, 38.0)
	if level == 0: Kit.text(m, Vector2(r.position.x, y + 14), Loc.t("The world as it comes. Each level adds a rule and keeps those before it."), 14, Color(Kit.DIM, k), "body", 0, r.size.x)
	if level == 0: y += 24.0; rh = minf((r.end.y - y) / Asc.TOP, 38.0)
	if level == Asc.TOP: Kit.text(m, Vector2(r.position.x, y + 14), Loc.t("Your name and final build go on the public Pawaboard at the end. See the settings.") if Game.settings.board else Loc.t("Your runs stay off the Pawaboard. You can change that in the settings."), 14, Color(Kit.SUN, k), "body", 0, r.size.x); y += 24.0; rh = minf((r.end.y - y) / Asc.TOP, 38.0)
	var one := rh < 14.0; if one: rh = 24.0      # no room for the whole list: only what the chosen level adds
	for i in Asc.TOP:
		if one and i != maxi(level, 1) - 1: continue
		var on := i < level if level < Asc.TOP else i == level - 1; var q := y + (0 if one else i) * rh + rh * 0.5; var c := Asc.color(i + 1); m.draw_circle(Vector2(r.position.x + 12, q), 11, Color(c if on else Color.WHITE, k * (1.0 if on else 0.13)), true, -1, true); Kit.text(m, Vector2(r.position.x + 12, q + 5), str(i + 1), 13, Color(Kit.INK if on else Color.WHITE, k * (1.0 if on else 0.5)), "num", 1)
		var nw := Kit.text(m, Vector2(r.position.x + 34, q + 6), Loc.t(Asc.RULES[i][0]), 16, Color(1, 1, 1, k * (1.0 if on else 0.42)), "bold", 0, 190); var dx := r.position.x + maxf(34 + nw + 14, 196.0); Kit.text(m, Vector2(dx, q + 6), Loc.t(Asc.RULES[i][1]), 14, Color(Kit.DIM.lerp(Color.WHITE, 0.4 if on else 0.0), k * (1.0 if on else 0.55)), "body", 0, r.end.x - dx)

func _maps(at: Vector2, w: float, k: float) -> float:
	## Which map the new world gets. Says how much room it took.
	var fresh := fresh_map if from == "" else Worlds.map_of(from) != 0      # a save keeps its own, which is no choice for the next world
	var pw := (w * 0.5 - 28.0) * 0.5; Kit.text(m, at + Vector2(0, 16), Loc.t("Map"), 20, Color(1, 1, 1, k), "head"); var x := at.x + w * 0.5 + 20.0
	for i in 2: m.pill("map%d" % i, Rect2(x + i * (pw + 8), at.y - 6, pw, 38), Loc.t(["Classic", "Random"][i]), fresh == (i == 1), func(): if from == "": fresh_map = i == 1, [Kit.MINT, Kit.HOT][i])
	var tx := at.x + Kit.width(Loc.t("Map"), 20, "head") + 16.0; Kit.text(m, Vector2(tx, at.y + 16), Loc.t("Regions, levels and bosses in a new order") if fresh else Loc.t("The world everybody knows"), 14, Color(Kit.DIM, k), "body", 0, x - tx - 12.0)
	return 54.0

func _new(S: Vector2, k: float) -> void:
	var r := panel(S, 780.0, 640.0, k); Kit.plate(m, r, Kit.SUN, Color(Kit.PANEL, k)); var x := r.position.x + 36; var w := r.size.x - 72; Kit.text(m, r.position + Vector2(36, 48), Loc.t("New game"), 30, Color(1, 1, 1, k), "head")
	Kit.text(m, r.position + Vector2(36, 76), Loc.t("The whole world, just you. Friends can join later: open the save as a room"), 16, Color(Kit.DIM, k), "bold", 0, w)
	var sl := _slots(Rect2(x, r.end.y - 88, w, 0), k); var mh := _maps(Vector2(x, r.position.y + 102), w, k); _levels(Rect2(x, r.position.y + 100 + mh, w, r.size.y - 188 - sl - mh), k)
	m.big("newgo", Rect2(x, r.end.y - 74, w, 52), Loc.t("Erase and start") if swap != "" else Loc.t("Start"), _start_new, Kit.RED if swap != "" else Kit.SUN)
func _start_new() -> void: if _placed(): Game.new_game(level, Worlds.new_id(fresh_map)); m.ui.go("solo", "")

func _placed() -> bool:
	## Is there room for a new world?
	if from == "" and Game.worlds.full() and swap == "": m.ui.say(Loc.t("Choose the save it replaces first."), true); return false
	Game.swap = swap if from == "" else ""; return true

func _slots(r: Rect2, k: float) -> float:
	## With every save in use, a new world needs the place of an old one. Draws upwards from r and says how much it took.
	if from != "" or test_mode or not Game.worlds.full(): return 0.0
	var l: Array = Game.worlds.saves(); var pw := (r.size.x - 8.0 * (l.size() - 1)) / l.size(); var y := r.position.y - 74.0
	Kit.text(m, Vector2(r.position.x, y + 16), Loc.t("All 3 saves are in use. Which one does this world replace?"), 16, Color(Kit.SUN, k), "bold", 0, r.size.x)
	for i in l.size(): m.pill("swap%d" % i, Rect2(r.position.x + i * (pw + 8), y + 26, pw, 38), title_of(l[i]) + "  " + Loc.f("{0} min", [int(Worlds.played(l[i]) / 60.0)]), swap == l[i].id, func(): swap = "" if swap == l[i].id else str(l[i].id), Kit.RED)
	return 80.0

# ------------------------------------------------------------------ saves
static func title_of(d: Dictionary) -> String: return (str(d.name) if str(d.name) != "" else (Loc.t("Solo world") if Worlds.map_of(d.id) == 0 else Loc.t("Solo world, random map"))) + _plus(Worlds.plus_of(d.id))
static func _plus(n: int) -> String: return "   " + Loc.f("NG+{0}", [n]) if n > 0 else ""
static func _down(d: Dictionary) -> int: return Geo.ARENAS.reduce(func(n, a): return n + int(a.boss in d.bosses), 0)
static func progress(d: Dictionary) -> String: return (Loc.f("Wave {0}   {1} min", [wave_of(d), int(Worlds.played(d) / 60.0)]) if wave_of(d) > 0 else Loc.f("{0} of {1} bosses   {2} min", [_down(d), Geo.ARENAS.size(), int(Worlds.played(d) / 60.0)]))
static func wave_of(d: Dictionary) -> int: var f = d.get("p", {}).get("wave"); return int(f[0]) if Floors.fits(f) else 0
static func ago(t: float) -> String:
	var s := maxf(Worlds.now() - t, 0.0)
	return Loc.t("just now") if s < 120.0 else (Loc.f("{0} min ago", [int(s / 60.0)]) if s < 7200.0 else (Loc.f("{0} hours ago", [int(s / 3600.0)]) if s < 172800.0 else Loc.f("{0} days ago", [int(s / 86400.0)])))
func _still_open(d: Dictionary) -> Dictionary:
	for r in list: if not r.get("test", false) and d.code != "" and r.code == d.code and r.name == d.name and int(r.asc) == int(d.asc): return r
	return {}
func _as_room(d: Dictionary) -> void: m._side("host"); from = d.id; room_in.text = d.name
func _erase(id: String) -> void:
	if sure != id: sure = id; return
	sure = ""; Game.erase_world(id); if Game.worlds.saves().is_empty(): m._side("saves")

func _saves(S: Vector2, k: float) -> void:
	## On the title: go on with one. In the pause menu: which one makes way for the world you are in.
	var keep := m.side == "keep"; var r := panel(S, 800.0, 680.0, k); Kit.plate(m, r, Kit.SUN, Color(Kit.PANEL, k)); var x := r.position.x + 32; var w := r.size.x - 64; var l: Array = Game.worlds.saves()
	Kit.text(m, r.position + Vector2(32, 46), Loc.t("Save this world") if keep else Loc.t("Your worlds"), 30, Color(1, 1, 1, k), "head"); Kit.text(m, r.position + Vector2(32, 74), Loc.t("Choose the save it replaces. That one is gone for good") if keep else Loc.t("Saved in this browser while you play. Each goes on alone or with friends"), 15, Color(Kit.DIM, k), "body", 0, w)
	var g := 14.0; var h := (r.size.y - 118.0 - g * (Worlds.KEEP - 1)) / Worlds.KEEP
	for i in Worlds.KEEP:
		var q := Rect2(x, r.position.y + 92 + i * (h + g), w, h)
		if i >= l.size(): Kit.box(m, q, Color(1, 1, 1, 0.03 * k), Color(1, 1, 1, 0.12 * k), 2, 12); Kit.text(m, q.get_center() + Vector2(0, 6), Loc.t("Empty"), 17, Color(Kit.DIM, 0.7 * k), "bold", 1); continue
		var d: Dictionary = l[i]; var c := Asc.color(int(d.asc)); Kit.box(m, q, Color(Color("241a52"), k), Color(c, 0.45 * k), 2, 12)
		Kit.box(m, Rect2(q.position + Vector2(18, 16), Vector2(46, 34)), Color(c, k), Color(0, 0, 0, 0), 0, 9); Kit.text(m, q.position + Vector2(41, 41), str(int(d.asc)), 21, Color(Kit.INK, k), "num", 1); Kit.text(m, q.position + Vector2(41, 66), Loc.t("Endless mode") if int(d.asc) == Asc.TOP else Loc.t("Ascension"), 11, Color(Kit.DIM, k), "bold", 1, 76)
		var nb := Geo.ARENAS.size(); var bw := 16.0; var bx := q.end.x - 22 - nb * bw
		if int(d.asc) == Asc.TOP: Kit.text(m, Vector2(q.end.x - 22, q.position.y + 40), Loc.f("Wave {0}", [maxi(wave_of(d), 1)]), 26, Color(Kit.SUN, k), "head", 2, 200)
		else: for b in nb: var dn: bool = Geo.ARENAS[b].boss in d.bosses if Worlds.map_of(d.id) == Geo.map else b < _down(d); Kit.stop(m, Vector2(bx + b * bw + 8, q.position.y + 27), 6.0, Color(Kit.SUN if dn else Color("6b6780"), k), 1.0 if dn else 0.0)
		if int(d.asc) < Asc.TOP: Kit.text(m, Vector2(q.end.x - 22, q.position.y + 55), Loc.f("Bosses {0} / {1}", [_down(d), nb]), 13, Color(Kit.DIM, k), "bold", 2)
		var tw := bx - q.position.x - 104; Kit.text(m, q.position + Vector2(86, 36), title_of(d), 21, Color(1, 1, 1, k), "bold", 0, tw)
		var line := Loc.f("{0} min played, last {1}", [int(Worlds.played(d) / 60.0), ago(d.t)]); Kit.text(m, q.position + Vector2(86, 58), line, 14, Color(Kit.DIM, k), "body", 0, tw)
		if d.p.get("lying", {}) and not d.p.get("run", {}).get("lives", false): Kit.text(m, q.position + Vector2(86, 80), Loc.t("You are down here. Your AI teammate is still on its feet and comes to pick you up.") if d.p.lying.get("mate", false) else Loc.t("You are down here. A friend in the room can pick you up. Alone, the run is over."), 14, Color(Kit.HOT, k), "bold", 0, w - 110)
		elif not d.pals.is_empty(): Kit.text(m, q.position + Vector2(86, 80), Loc.f("With {0}", [", ".join(d.pals)]), 14, Color(Kit.ICE, k), "body", 0, w - 110)
		var bt := q.end.y - 54.0; var open := {} if keep else _still_open(d); var ops := []
		if keep: ops = [[Loc.t("Replace this one"), func(): Game.keep_instead(d.id); m._side("keep"), Kit.RED]]
		else:
			if not open.is_empty(): ops.append([Loc.t("Rejoin"), func(): m._side("join"); pick(open), Kit.MINT])
			ops.append_array([[Loc.t("Continue alone"), func(): Game.open_world(d.id); m.ui.go("solo", ""), Kit.SUN], [Loc.t("Open as a room"), _as_room.bind(d), Kit.ICE]])
		var ew := 0.0 if keep else 130.0; var pw := (w - 36.0 - ew - 10.0 * (ops.size() - (1 if keep else 0))) / ops.size()
		for j in ops.size(): m.big("sv%d%d" % [i, j], Rect2(q.position.x + 18 + j * (pw + 10), bt, pw, 40), ops[j][0], ops[j][1], ops[j][2])
		if not keep: m.pill("svx%d" % i, Rect2(q.end.x - 18 - ew, bt, ew, 40), Loc.t("Sure? Erase") if sure == d.id else Loc.t("Erase"), sure == d.id, _erase.bind(d.id), Kit.RED)

func _host(S: Vector2, k: float) -> void:
	var r := panel(S, 780.0, 700.0, k)
	if from == "" and r.size.y < 540: r = r.grow_individual(0, minf(540 - r.size.y, 64.0), 0, 0)
	var short := r.size.y < 500 and from == ""
	Kit.plate(m, r, Kit.ICE, Color(Kit.PANEL, k)); var x := r.position.x + 36; var w := r.size.x - 72; var hw := (w - 20) * 0.5
	var tw := Kit.text(m, r.position + Vector2(36, 46), Loc.t("Open a room"), 30, Color(1, 1, 1, k), "head"); var bt := Loc.t("Back"); var bw := Kit.width(bt, 16, "bold") + 40
	m.pill("hostback", Rect2(r.end.x - 36 - bw, r.position.y + 20, bw, 36), bt, false, func(): m._side("saves" if from != "" else "join"))
	if w - tw - bw > 150: Kit.text(m, Vector2(r.end.x - 50 - bw, r.position.y + 43), Loc.t("Up to 6 players. Everyone keeps what they had in this world") if from != "" else Loc.t("Up to 6 players. Everyone starts fresh"), 15, Color(Kit.DIM, k), "body", 2, w - tw - bw - 28)
	var y := r.position.y + (58.0 if short else 66.0); Kit.text(m, Vector2(x, y + 16), Loc.t("Room name"), 16, Color(1, 1, 1, k), "bold"); room_in.position = Vector2(x, y + 24); room_in.size = Vector2(hw, 42)
	var x2 := x + hw + 20; Kit.text(m, Vector2(x2, y + 16), Loc.t("Who can come in"), 16, Color(1, 1, 1, k), "bold"); var pw := (hw - 8) * 0.5
	m.pill("pub", Rect2(x2, y + 25, pw, 40), Loc.t("Everybody"), not closed, func(): closed = false, Kit.MINT); m.pill("prv", Rect2(x2 + pw + 8, y + 25, pw, 40), Loc.t("With a password"), closed, func(): closed = true; pass_in.grab_focus.call_deferred(), Kit.SUN)
	y += 78; Kit.text(m, Vector2(x, y + 26 if closed else y + 14), Loc.t("Everybody sees it in the list. To get in, they need:") if closed else Loc.t("Your room appears in the list, and anybody can join you."), 14, Color(Kit.DIM, k), "body", 0, hw if closed else w); pass_in.position = Vector2(x2, y); pass_in.size = Vector2(hw, 42)
	var ly := y + (58.0 if closed else 32.0); ly += _maps(Vector2(x, ly), w, k)
	if short: ly -= 18
	var foot := r.end.y - (58.0 if short else 88.0)
	_levels(Rect2(x, ly, w, foot - ly - _slots(Rect2(x, foot, w, 0), k)), k)
	var go := Rect2(x, r.end.y - 50, w, 40) if short else Rect2(x, r.end.y - 72, w, 52)
	m.big("hostgo", go, Loc.t("Erase and open the room") if swap != "" else Loc.t("Open the room"), _open_room, Kit.RED if swap != "" else Kit.ICE)

func _rooms(S: Vector2, k: float) -> void:
	var r := panel(S, 900.0, 720.0, k); Kit.plate(m, r, Kit.ICE, Color(Kit.PANEL, k)); var x := r.position.x + 32; var w := r.size.x - 60; Kit.text(m, r.position + Vector2(32, 46), Loc.t("Find a room"), 30, Color(1, 1, 1, k), "head"); var nt := Loc.t("Open a room"); var nw := Kit.width(nt, 22, "head") + 44; m.big("newroom", Rect2(r.end.x - 28 - nw, r.position.y + 14, nw, 40), nt, func(): m._side("host"), Kit.SUN)
	var l := shown(); if state == "ok": Kit.text(m, Vector2(r.end.x - 48 - nw, r.position.y + 42), Loc.f("Rooms: {0}   Players: {1}", [list.size(), int(list.reduce(func(a, q): return a + q.players, 0))]), 15, Color(Kit.DIM, k), "bold", 2)
	var y := r.position.y + 64; find_in.position = Vector2(x, y); find_in.size = Vector2(w - 190, 40); find_in.placeholder_text = Loc.t("Search by room or host"); m.pill("fopen", Rect2(x + w - 180, y, 180, 40), Loc.t("Hide locked rooms"), open_only, func(): open_only = not open_only; scroll = 0.0, Kit.MINT)
	y += 50; var lw := Kit.text(m, Vector2(x, y + 21), Loc.t("Ascension"), 15, Color(1, 1, 1, k), "bold") + 12; var aw := Kit.width(Loc.t("Any"), 14, "bold") + 26; m.pill("fany", Rect2(x + lw, y, aw, 30), Loc.t("Any"), want < 0, _pick_mode.bind(-1, true), Color.WHITE)
	var start := x + lw + aw + 5.0
	if r.end.x - 28 - start < 270: start = x; y += 35.0
	var top := _mode_buttons(Rect2(start, y, r.end.x - 28 - start, 30), k, true) + 12.0
	var foot := r.end.y - 70.0; var box := Rect2(x, top, w, foot - top - 14); var rh := 66.0; smax = maxf(l.size() * (rh + 6) - 6 - box.size.y, 0.0); scroll = clampf(scroll, 0.0, smax)
	if l.is_empty():
		var t := Loc.t("Looking for rooms...") if state == "wait" else (Loc.f("The room server at {0} does not answer.", [Net.custom()]) if state == "none" and Net.custom() != "" else Loc.t("The room list is not available right now. Codes still work.") if state == "none" else Loc.t("The open rooms run a newer version of the game. It is at github.com/rlsn/pawa/releases") if state == "old" else (Loc.t("Nobody has a room open right now. Open one, and others will find you here.") if list.is_empty() else Loc.t("No room fits that search.")))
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
	for b in nb: n += int(Geo.ARENAS[b].boss in r.bosses)
	var lv := int(r.asc); var ax := bx - 62
	if r.get("test", false):
		ax = rx - 184
		Kit.box(m, Rect2(ax, q.position.y + 17, 94, 32), Kit.q(Color(Kit.ICE, al)), Color.TRANSPARENT, 0, 9)
		Kit.text(m, Vector2(ax + 47, q.position.y + 38), Loc.t("Test mode"), 15, Color(Kit.INK, al), "bold", 1, 84)
	else:
		if lv == Asc.TOP: Kit.text(m, Vector2(bx, q.position.y + 33), Loc.f("Wave {0}", [maxi(int(r.get("wave", 1)), 1)]), 25, Color(Kit.SUN, al), "head", 0, nb * bw); Kit.text(m, Vector2(bx, q.position.y + 51), Loc.t("Join any time, you get what it takes"), 13, Color(Kit.DIM, al), "bold", 0, nb * bw + 40.0)
		else: for b in nb: var dn: bool = Geo.ARENAS[b].boss in r.bosses if Geo.map == 0 and not r.get("rnd", false) else b < n; Kit.stop(m, Vector2(bx + b * bw + 8, q.position.y + 23), 6.0, Color(Kit.SUN if dn else Color("6b6780"), al), 1.0 if dn else 0.0)
		if lv < Asc.TOP: Kit.text(m, Vector2(bx, q.position.y + 50), Loc.f("Bosses {0} / {1}", [n, nb]), 13, Color(Kit.DIM, al), "bold")
		Kit.box(m, Rect2(ax, q.position.y + 10, 42, 26), Kit.q(Color(Asc.color(lv), al)), Color.TRANSPARENT, 0, 8); Kit.text(m, Vector2(ax + 21, q.position.y + 30), str(lv), 18, Color(Kit.INK, al), "num", 1); Kit.text(m, Vector2(ax + 21, q.position.y + 50), Loc.t("Endless mode") if lv == Asc.TOP else Loc.t("Ascension"), 13, Color(Kit.DIM, al), "bold", 1, 70)
	Kit.text(m, q.position + Vector2(60, 29), str(r.name), 19, Color(1, 1, 1, al), "bold", 0, ax - q.position.x - 84); Kit.text(m, q.position + Vector2(60, 51), Loc.f("Host: {0}", [r.host]) + _plus(int(r.get("plus", 0))) + ("   " + Loc.t("Random map") if r.get("rnd", false) else ""), 14, Color(Kit.DIM, al), "body", 0, ax - q.position.x - 84)

func _wave(S: Vector2, k: float) -> void:
	## Beside the ascension card: how far you are, what is different about these waves, and what they pay.
	var l := Floors.rules.map(func(q): return Floors.RULES[q]) + ([Floors.GIFTS[Floors.gift]] if Floors.GIFTS.has(Floors.gift) else []); var h := 124.0 + l.size() * 46.0; var end := Floors.first(Floors.wave) + Floors.BLOCK - 1
	var r := Rect2(S.x - 900, maxf((S.y - h) * 0.5, 30.0), 420, h); Kit.plate(m, r, Kit.SUN, Color(Kit.PANEL, 0.94 * k)); Kit.text(m, r.position + Vector2(30, 42), Loc.f("Wave {0}", [Floors.wave]), 26, Color(1, 1, 1, k), "head"); Kit.text(m, Vector2(r.end.x - 24, r.position.y + 40), Loc.f("Your record: wave {0}", [Game.record]), 14, Color(Kit.DIM, k), "bold", 2, 220)
	var y := r.position.y + 62
	for u in l: draw_icon(u[2], Rect2(r.position.x + 28, y + 4, 28, 28), k); Kit.text(m, Vector2(r.position.x + 68, y + 16), Loc.t(u[0]), 16, Color(Kit.SUN, k), "bold", 0, 330); Kit.text(m, Vector2(r.position.x + 68, y + 35), Loc.t(u[1]), 13, Color(1, 1, 1, 0.8 * k), "body", 0, 330); y += 46.0
	Kit.text(m, Vector2(r.position.x + 30, y + 18), Loc.f("Wave {0} brings {1}", [end, Loc.t(Geo.BOSS_NAME[Floors.boss_of(end)])]), 15, Color(Kit.ICE, k), "bold", 0, 370); Kit.text(m, Vector2(r.position.x + 30, y + 40), Loc.f("Level {0} now. Every boss pays a choice, however often you beat it.", [int(Floors.level()) + 1]), 13, Color(Kit.DIM, k), "body", 0, 370)
func draw_icon(i: String, r: Rect2, k: float) -> void: m.draw_circle(r.get_center(), r.size.x * 0.62, Color(Kit.INK, k), true, -1, true); m.draw_texture_rect(Icons.tex(i), r, false, Color(1, 1, 1, k))

func rules(S: Vector2, k: float) -> void:
	## In the pause menu: what this world is like.
	if Floors.endless(): _wave(S, k)
	if Game.asc == 0: return
	var l := range(Asc.now()) + ([Asc.TOP - 1] if Floors.endless() else []); var h := 74.0 + l.size() * 48.0; var r := Rect2(S.x - 460, maxf((S.y - h) * 0.5, 30.0), 420, h); Kit.plate(m, r, Asc.color(Game.asc), Color(Kit.PANEL, 0.94 * k)); Kit.text(m, r.position + Vector2(30, 42), Asc.title(Game.asc), 26, Color(1, 1, 1, k), "head")
	for j in l.size(): var i: int = l[j]; var y := r.position.y + 66 + j * 48.0; Kit.text(m, Vector2(r.position.x + 30, y + 16), Loc.t(Asc.RULES[i][0]), 16, Color(Asc.color(i + 1), k), "bold"); Kit.text(m, Vector2(r.position.x + 30, y + 35), Loc.t(Asc.RULES[i][1]), 13, Color(1, 1, 1, 0.8 * k), "body", 0, 366)
