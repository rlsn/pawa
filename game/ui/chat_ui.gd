class_name ChatUi
extends Control
## Room chat and room news, in one feed on the left. Enter opens a line, Enter sends it. Alone it only takes commands.
## The world keeps running and so do you, on momentum. Pickup messages move up to make room, see lift.
const KEEP := 9.0              # seconds a line stays on screen
const MAX := 120               # characters
const W := 400.0
var line: LineEdit
var lift := 0.0                # how much of the left edge the feed is using right now
var log: Array = []            # {name, col, text, t}
var heard := {}                # sender -> times of the latest messages, so nobody can flood the room

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
	line = Kit.edit("", "", MAX); line.visible = false; add_child(line); line.text_submitted.connect(func(_t): send())
	line.text_changed.connect(func(t): Game.ui.want_names(t))
	Net.on("chat", heard_from); Net.joined.connect(clear)

func clear() -> void: log.clear(); heard.clear(); close()
func open() -> void:
	Game.typing = true; Kit.style_edit(line); line.placeholder_text = Loc.t("Say something") if Net.online else Loc.t("Type a command, like -fps"); line.text = ""; line.visible = true; line.grab_focus()
func close() -> void:
	Game.typing = false; line.release_focus(); line.visible = false

func send() -> void:
	var t := tidy(line.text); close(); get_viewport().set_input_as_handled()
	if t == "" or command(t): return
	if not Net.online: note(Loc.t("Nobody else is here. Type a command, like -fps")); return
	Net.cast_all("chat", [t]); Awards.note("chat")

func command(t: String) -> bool:
	## "-ping" and friends are never sent as chat, and all but -immortal, -fly and -coin are for you alone. "-_-" is not a command, it is a face.
	var w := t.trim_prefix("-").to_lower(); var n := ""; if w.begins_with("coin "): n = w.substr(5).strip_edges(); w = "coin"      # the only one that takes a number
	if not t.begins_with("-") or w.is_empty() or not w.is_valid_ascii_identifier() or w.begins_with("_"): return false
	match w:
		"fps": Game.settings.fps = not Game.settings.fps; Game.save()
		"ping" when not Net.online: note(Loc.t("You are playing alone, so there is no ping"))
		"ping": Net.ponged.connect(func(): note(Loc.f("Ping: {0} ms to the room server", [Net.ping_ms])), CONNECT_ONE_SHOT); Net.ping()
		"immortal" when Game.practice: note(Loc.t("No run ends in the practice room"))
		"immortal" when Game.test_mode: note(Loc.t("Unlimited lives"))
		"coin" when Game.practice: note(Loc.t("You need no coins in the practice room"))
		"immortal", "fly", "coin" when not Game.practice and (not Net.is_host or Game.borrowed()): note(Loc.f("{0} chooses, because it is their room.", [Game.name_of(Game._host if Net.is_host else Net.host_id)]))
		"immortal": Game.toggle_lives()
		"fly": Game.toggle_fly()
		"coin" when n.length() > 9 or not n.is_valid_int() or n.to_int() < 1: note(Loc.f("Type a number from 1 to {0}, like -coin 500", [Game.COINS]))
		"coin": Game.give_coins(n.to_int())
		_: note(Loc.f("There is no {0} command. Try -ping or -fps", ["-" + w]))
	return true

func note(t: String, col := Kit.ICE) -> void:
	log.append({"name": "", "col": col, "text": t, "t": Time.get_ticks_msec() / 1000.0})
	if log.size() > 40: log.pop_front()
	Game.ui.want_names(t)

static func tidy(t: String) -> String:
	var out := ""
	for c in t.left(MAX): out += c if c.unicode_at(0) >= 32 and c.unicode_at(0) != 127 else " "
	return out.strip_edges()

func heard_from(from: int, a: Array) -> void:
	if a.is_empty() or not a[0] is String or not Net.online: return
	var now := Time.get_ticks_msec() / 1000.0; var l: Array = heard.get(from, []).filter(func(q): return now - q < 6.0)
	if l.size() >= 6: return
	l.append(now); heard[from] = l
	var t := tidy(a[0]); if t == "": return
	Game.ui.want_names(t)
	var me := from == Net.my_id
	log.append({"name": Game.pname if me else Game.name_of(from), "col": Game.HERO_COLORS[(Game.color if me else int(Net.peers.get(from, {}).get("color", 0))) % Game.HERO_COLORS.size()], "text": t, "t": now})
	if log.size() > 40: log.pop_front()
	if not me: Sfx.play("ui", -4.0)

func _process(_dt: float) -> void:
	if not Game.playing and not Net.online and not log.is_empty(): clear()
	visible = Game.playing and (Game.typing or not Game.ui_open)
	if Game.typing and (not visible or not line.has_focus()): close()
	if visible: queue_redraw()
	else: lift = 0.0

func _draw() -> void:
	var S := size; var x := 36.0; var y0 := S.y - 186.0; var y := y0; var top := minf(170.0 + Game.puppets.size() * 73.0 + MateUi.room(), y0 - 170.0); var now := Time.get_ticks_msec() / 1000.0
	if Game.typing:
		Kit.plate(self, Rect2(x, y - 44, W, 44), Game.HERO_COLORS[Game.color]); line.position = Vector2(x + 22, y - 42); line.size = Vector2(W - 100, 40); Kit.key(self, Vector2(x + W - 66, y - 22), "Enter")
		y -= 54.0
	var shown := 0
	for i in range(log.size() - 1, -1, -1):
		var m: Dictionary = log[i]; var a := 1.0 if Game.typing else smoothstep(KEEP, KEEP - 0.8, now - m.t)
		if a <= 0.0 or shown >= (9 if Game.typing else 5): break
		var ls := Kit.lines(m.text, W - 34.0, 17); var hd := 22.0 if m.name != "" else 0.0; var h := 8.0 + hd + ls.size() * Kit.leading(17); y -= h
		if y < top: y += h; break
		var w := 0.0; for l in ls: w = maxf(w, Kit.width(l, 17))
		w = minf(maxf(w, Kit.width(m.name, 15, "bold")) + 40.0, W)
		Kit.box(self, Rect2(x, y, w, h - 5), Kit.q(Color(Kit.PLATE, 0.8 * a)), Color(0, 0, 0, 0), 0, 9); Kit.box(self, Rect2(x + 7, y + 8, 4, h - 21), Kit.q(Color(m.col, a)), Color(0, 0, 0, 0), 0, 2)
		if hd > 0.0: Kit.text(self, Vector2(x + 20, y + 20), m.name, 15, Color(m.col.lightened(0.25), a), "bold", 0, W - 34)
		for k in ls.size(): Kit.text(self, Vector2(x + 20, y + 18 + hd + k * Kit.leading(17)), ls[k], 17, Color(1, 1, 1, a))
		shown += 1
	lift = lerpf(lift, y0 - y + (4.0 if y < y0 else 0.0), 0.25)
