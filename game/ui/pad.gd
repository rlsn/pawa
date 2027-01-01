class_name Pad
extends Node
## Playing with a controller. In play the sticks walk and look, and a button presses the key of its action, so everything a key does works the same.
## The menus have no cursor then. Something is always lit up instead, the left stick and the D-pad go on to the next thing, and the right stick scrolls.
## Only the map has one, as things lie about anywhere there: the left stick moves it, and it never leaves the map. What is beside the map lights up as everywhere else.
## Whatever was touched last counts: every hint on the screen names the keys or the buttons of that, see Game.key_name and cap.
static var I: Pad

const LT := 100; const RT := 101      # the triggers are axes, but here they are buttons like all the others
const OURS := 77                      # the device of events that are made in here, so that nobody takes them for the keyboard
const A := JOY_BUTTON_A; const B := JOY_BUTTON_B; const X := JOY_BUTTON_X; const Y := JOY_BUTTON_Y; const LB := JOY_BUTTON_LEFT_SHOULDER; const RB := JOY_BUTTON_RIGHT_SHOULDER
const L3 := JOY_BUTTON_LEFT_STICK; const R3 := JOY_BUTTON_RIGHT_STICK; const VIEW := JOY_BUTTON_BACK; const MENU := JOY_BUTTON_START
const UP := JOY_BUTTON_DPAD_UP; const DOWN := JOY_BUTTON_DPAD_DOWN; const LEFT := JOY_BUTTON_DPAD_LEFT; const RIGHT := JOY_BUTTON_DPAD_RIGHT
## Action -> button. What a fight needs is on the triggers and the bumpers, so that no thumb has to leave its stick. Players can change them in the settings. The menu button always opens the menu. There are two for jumping, and
## none for a perk, which waits on the page with your powers. The button of the map saves a photo as long as there is one to save. The one that signals
## opens the wheel of commands when it is held, as long as there is anybody to hear them.
const DEF := {"fire0": LT, "fire1": RT, "dash": LB, "jump": RB, "jump2": A, "emote": B, "ping": R3, "use": X, "build": Y, "run": L3, "map": VIEW, "d0": UP, "d1": RIGHT, "d2": DOWN, "d3": LEFT}
const NAV := {UP: KEY_UP, DOWN: KEY_DOWN, LEFT: KEY_LEFT, RIGHT: KEY_RIGHT}
## What is printed on the buttons, by where they are.
const ARROWS := {UP: "↑", DOWN: "↓", LEFT: "←", RIGHT: "→", L3: "L3", R3: "R3"}
const NAMES := {
	"xbox": {A: "A", B: "B", X: "X", Y: "Y", LB: "LB", RB: "RB", LT: "LT", RT: "RT", VIEW: "View", MENU: "Menu"},
	"ps": {A: "×", B: "○", X: "□", Y: "△", LB: "L1", RB: "R1", LT: "L2", RT: "R2", VIEW: "Share", MENU: "Options"},
	"nin": {A: "B", B: "A", X: "Y", Y: "X", LB: "L", RB: "R", LT: "ZL", RT: "ZR", VIEW: "-", MENU: "+"},
}
## What stands for a key or a mouse button in the menus.
const CAPS := {"Tab": B, "Enter": A, "Space": A, "click": A, "click2": X, "click3": R3, "Alt": LT, "H": RT, "Z": L3, "clear": R3}

var on := false                # the pad was touched last
var id := 0                    # which one
var kind := "xbox"
var move := Vector2.ZERO       # the left stick in play: right and down are positive
var held := {}                 # button -> what letting go of it has to undo
var known := -1                # the pad kind was asked for
var away := false              # another window is in front
var alt := false
var wheel := 0.0; var next := 0.0; var nav := -1; var fast := 0.0; var jog := 0.0; var told := 0.0
var page: Control = null       # the menu that was open in the last frame,
var side := ""                 # and what was open beside it
var lit := Vector2.ZERO        # where the thing is that is lit up
var tip := Vector2.ZERO        # the cursor on the map
var moved := false             # since this page was opened
var woke := false              # this press was the first one, see _press
var aims := false              # the left stick points at something on a wheel and does not walk
var lean := -1                 # the way the left stick is pushed, as a button of the D-pad. Until it has been let go of on a new page it counts for nothing: NOT_YET
const NOT_YET := -2
var buzz := Vector2.ZERO       # the last vibration: the small motor and the big one
var buzz_at := -9.0; var buzz_end := -9.0
var target: Enemy              # the last attack's target, never a camera lock
var target_until := 0.0

func _ready() -> void:
	I = self; process_mode = PROCESS_MODE_ALWAYS
	Game.hitmark.connect(func(crit: bool): if _now() - buzz_at > TICKS: rumble(0.45 if crit else 0.28, 0.0, 0.06))
	Input.joy_connection_changed.connect(func(d: int, there: bool):
		if there or d != id: return
		known = -1; if not on: return
		_drop(); on = false; Game.changed.emit(); if Game.playing and not Game.ui_open: Game.ui.open_pause(true))      # the batteries, as a rule

func _notification(what: int) -> void:
	if OS.has_feature("web"): return      # there the browser sees to it
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT: _drop(); away = true
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN: away = false

# ------------------------------------------------------------------ names
static func button(act: String) -> int: return int(Game.settings.pad.get(act, DEF[act]))
static func act_of(b: int) -> String:
	for a in DEF: if button(a) == b: return a
	return ""
static func rebind(act: String, b: int) -> void:
	## A button does one thing, as a key does: taking one that is in use swaps the two.
	var was := button(act)
	for o in DEF: if o != act and button(o) == b: Game.settings.pad[o] = was
	Game.settings.pad[act] = b; Game.save(); Game.changed.emit()
static func live() -> bool: return I != null and I.on
static func label(b: int) -> String: return ARROWS.get(b, NAMES[I.kind if I else "xbox"].get(b, "?"))
static func name_of(act: String) -> String:
	if act in Player.STEER: return "LS"
	return label(A if act == "perk" else button({"photo": "map", "comm": "ping"}.get(act, act)))      # on the page with your powers it is pressed like everything else
static func steer() -> Array: return ["LS"] if live() else ["fwd", "left", "back", "right"].map(func(k): return Game.key_name(k))
static func cap(k: String) -> String:
	## The name of a key that always does the same in the menus, on what is being used.
	if not live(): return OS.get_keycode_string(KEY_ALT) if k == "Alt" else ("X" if k == "clear" else k)
	return label(CAPS[k]) if CAPS.has(k) else k
static func mouse(k: String) -> String:
	## "LMB" and "RMB" are the two powers, "click", "click2" and "click3" what the buttons of the mouse do in a menu.
	if not live(): return {"click": "LMB", "click2": "RMB", "click3": "MMB"}.get(k, k)
	return label(button("fire0" if k == "LMB" else "fire1")) if k in ["LMB", "RMB"] else (cap(k) if k in ["click", "click2", "click3"] else k)

func _who(d: int) -> void:
	## Which letters are on it. A browser only tells the page.
	id = d; if known == d: return
	known = d; var s := Input.get_joy_name(d) + " " + str(Input.get_joy_info(d))
	if OS.has_feature("web"): s += str(JavaScriptBridge.eval("(navigator.getGamepads()[%d]||{}).id||''" % d, true))
	s = s.to_lower(); var has := func(l: Array) -> bool: return l.any(func(w): return s.contains(w))
	kind = "ps" if has.call(["dualsense", "dualshock", "sony", "playstation", "ps3", "ps4", "ps5", "054c"]) else ("nin" if has.call(["nintendo", "switch", "joy-con", "057e"]) else "xbox")

# ------------------------------------------------------------------ which of the two is in use
func _take(d: int) -> void:
	_who(d); jog = 0.0; if on: return
	on = true; woke = true; lit = Game.ui.at if Game.ui.held() else get_viewport().get_mouse_position(); Game.changed.emit()
func _leave() -> void:
	if not on: return
	_drop(); on = false; if Input.mouse_mode == Input.MOUSE_MODE_HIDDEN: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if Game.playing and Game.ui.want_lock and not Game.ui_open and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: Game.ui._lock()      # a browser may not have given us the mouse for a pad, but it does for a key
	Game.changed.emit()
func _drop() -> void:
	## Lets go of everything.
	for b in held.keys(): _up(b)
	move = Vector2.ZERO; nav = -1; target = null

func _input(e: InputEvent) -> void:
	if e.device == OURS and not e is InputEventJoypadButton and not e is InputEventJoypadMotion: return
	if e is InputEventJoypadButton:
		get_viewport().set_input_as_handled(); if away: return
		if e.pressed: woke = false; _take(e.device); _down(e.button_index); woke = false
		else: _up(e.button_index)
	elif e is InputEventJoypadMotion:
		get_viewport().set_input_as_handled(); if away: return
		if e.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
			var b := LT if e.axis == JOY_AXIS_TRIGGER_LEFT else RT
			if e.axis_value > 0.4 and not held.has(b): _take(e.device); _down(b)
			elif e.axis_value < 0.25 and held.has(b): _up(b)
		elif absf(e.axis_value) > 0.5: _take(e.device)
	elif not on: return
	elif e is InputEventKey and e.pressed or e is InputEventMouseButton and e.pressed:
		var l: bool = Game.ui.menu.listen != ""; _leave(); if l: Game.ui.menu.listen = ""; get_viewport().set_input_as_handled()      # it was waiting for a button
	elif e is InputEventMouseMotion and not (Game.playing and not Game.ui_open and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED):      # without the mouse a look around would end in the pause menu
		jog += e.relative.length(); if jog > 60.0: _leave()

# ------------------------------------------------------------------ buttons
func fires(i: int) -> bool: return on and held.has(button("fire%d" % i))

func _down(b: int) -> void:
	if held.has(b): return
	held[b] = Callable(); var ui: Ui = Game.ui; if ui.loading.visible: return
	var m := ui.menu
	if m.visible and m.listen != "":
		if b != MENU and DEF.has(m.listen): rebind(m.listen, b); Sfx.play("slot", -6.0)
		m.listen = ""; return
	if not Sfx.started and ui._open: Sfx.start_music()
	if Game.typing:
		if b in [B, MENU]: ui.chat.close()
	elif ui.ride.visible:
		if b in [A, B, X, MENU]: ui.ride.skip()
	elif ui.top() != null: _press(b, ui.top())
	elif Game.playing and not Game.ui_open:
		if b == MENU: ui.open_pause(true); return
		var a := act_of(b)
		if a == "jump2": a = "jump"
		elif a == "map" and Photo.I.showing() and Photo.I.said < 0.0: a = "photo"
		if a in ["", "fire0", "fire1"]: return
		if a == "ping" and ui.comm.can_open(): var c := Game.key("comm"); ui.comm.open(c); ui.comm.by_pad = true; _key(c, true); held[b] = _key.bind(c, false); return
		var k := Game.key(a); _key(k, true); held[b] = _key.bind(k, false)
func _up(b: int) -> void:
	if not held.has(b): return
	var f: Callable = held[b]; held.erase(b); if f.is_valid(): f.call()

func _key(k: int, down: bool) -> void:
	## As if the key were held: Input says so as well.
	var e := InputEventKey.new(); e.device = OURS; e.physical_keycode = k as Key; e.keycode = k as Key; e.pressed = down; Input.parse_input_event(e)
func _tap(k: int, again := false) -> void:
	## A key for a menu, at once.
	var e := InputEventKey.new(); e.device = OURS; e.physical_keycode = k as Key; e.keycode = k as Key; e.pressed = true; e.echo = again; get_viewport().push_input(e, true)

# ------------------------------------------------------------------ menus
func _press(b: int, p: Control) -> void:
	var ui: Ui = Game.ui; var build := ui.build; var act := act_of(b); _light(p)
	if woke and b in [A, X, UP, DOWN, LEFT, RIGHT]: return      # nobody saw yet what it would do
	match b:
		A:
			if p == build: _grab()
			elif p == ui.over and ui.over.gala: _tap(KEY_ENTER)
			elif p is Scr: var a: Array = p._hit(p.hover); if not a.is_empty() and a[2].is_valid(): p._press(a)
		X: if p == build: _click(MOUSE_BUTTON_RIGHT, true); held[b] = _click.bind(MOUSE_BUTTON_RIGHT, false)
		B: _back(p)
		MENU: if Game.playing and not p == ui.over: ui.close_all()
		UP, DOWN, LEFT, RIGHT: nav = b; next = 0.36; _step(b, false)
		LB, RB: _page(p, 1 if b == RB else -1)
		LT:
			if p == build: _alt(true); held[b] = _alt.bind(false)
			elif p == ui.map: _zoom(1.0 / 1.4)
		RT:
			if p == build: _tap(KEY_H)
			elif p == ui.map: _zoom(1.4)
		L3: if p == build: _tap(KEY_Z)
		R3:
			if p == build: _tap(KEY_J if Game.ideas > 0 and (build.putting != "" or _on_bag()) else KEY_X)
			elif p == ui.map: _click(MOUSE_BUTTON_MIDDLE, true, tip)
		_: if act in ["build", "map"] and Game.playing: _tap(Game.key(act))

func _on_bag() -> bool: var a: Array = Game.ui.build._at(Game.ui.build.mouse); return not a.is_empty() and a[1] == "inv"
func _grab() -> void:
	## A in the power editor: a short press is a click, and as long as it is held the module comes along.
	var b: BuildUi = Game.ui.build; var a := b._at(b.mouse)
	if not a.is_empty() and a[1] == "potslot": b._enter(); return      # trades the two powers
	_click(MOUSE_BUTTON_LEFT, true); held[A] = _click.bind(MOUSE_BUTTON_LEFT, false); if b.visible and (b.drag.has("id") or b.drag.has("pot") or b.drag.has("drink")): b.drag.grab = true

func _back(p: Control) -> void:
	var ui: Ui = Game.ui; var m := ui.menu; var f := get_viewport().gui_get_focus_owner()
	if f is LineEdit and p != ui.build and p != ui.museum: f.release_focus()
	elif p == ui.build and ui.build.putting != "": ui.build.putting = ""; Sfx.play("ui", -8.0)
	elif p == m and m.side != "": Sfx.play("ui", -8.0); m._side(m.side)
	else: _tap(KEY_ESCAPE)

func _light(p: Control) -> void:
	## Something is always lit up: where you were, else what is next to that, and on a new page what it begins with.
	var ui: Ui = Game.ui; var fresh := p != page; var beside: String = ui.menu.side if p == ui.menu else ""; var turned := not fresh and beside != side
	if p == ui.build:
		var b := ui.build; b.kb = true; if b.areas.is_empty(): return
		page = p; side = ""; if fresh: lean = NOT_YET
		var a := b._at(b.mouse)
		if a.is_empty() or not a[1] in BuildUi.NAV or fresh:
			var first := "choose" if Game.choices() > 0 else "slot"; var best := INF; var from := Vector2.ZERO if fresh else b.mouse
			for q in b.areas:
				if not q[1] in BuildUi.NAV or fresh and q[1] != first: continue
				var d: float = q[0].get_center().distance_to(from); if d < best: best = d; b.mouse = q[0].get_center()
		lit = b.mouse; ui.at = lit; return
	if not p is Scr: page = p; return
	var s: Scr = p; if s.hots.is_empty(): return      # not drawn yet
	if s == ui.map: _on_map(ui.map, fresh); return
	var old := page; var was := side; page = p; s.kb = true; if fresh: lean = NOT_YET
	var id := _first(s, old, was) if fresh or turned else ""
	if fresh or not turned or id != "": side = beside      # else it is not drawn yet, or there is nothing in it
	if fresh: moved = false
	if s == ui.board and not moved and s.hover == "back" and not s._hit("run0").is_empty(): id = "run0"      # the list has come in the meantime
	if id != "": s._focus(id)
	elif s._hit(s.hover).is_empty(): s._focus(_nearest(s))
	var a: Array = s._hit(s.hover); if not a.is_empty(): lit = _spot(a); s.mouse = lit; ui.at = lit
func _on_map(m: MapUi, fresh: bool) -> void:
	## The cursor begins at a station for whoever takes the metro, else at you. The D-pad and the bumpers still go from one thing to the next, and it comes along.
	page = m; side = ""
	if fresh:
		lean = NOT_YET; moved = false; var id := _first(m, null, "") if m.travel else ""; m.kb = id.begins_with("t"); tip = m._on(m._here())
		if m.kb: m._focus(id)
	var a: Array = m._hit(m.hover) if m.kb else []; m.kb = not a.is_empty(); lit = _spot(a) if m.kb else tip
	if m.kb and m.area.has_point(lit): tip = lit
	_keep_tip(m)
const RIM := 18.0              # so that all of the circle stays on the map
func _keep_tip(m: MapUi) -> void:
	tip = tip.clamp(m.area.position + Vector2.ONE * RIM, m.area.end - Vector2.ONE * RIM); if not m.kb: lit = tip
	m.mouse = tip; Game.ui.at = tip
func _drift(m: MapUi, l: Vector2, dt: float) -> void:
	## Slower over what there is something to say about. Zoomed in, pushing on at the edge moves the map.
	if l == Vector2.ZERO: return
	m.kb = false; moved = true; var to := tip + l * l.length() * m.area.size.x * dt * (0.45 if m.hover != "" else 0.9); tip = to; _keep_tip(m)
	if to != tip and m.zoom > 1.01: m.tl += (to - tip) / (m.area.size.x * m.zoom); m.goal = m.zoom; m._keep()
func frame(c: Control) -> void:
	## Around what is lit up. The power editor draws its own, and the stops of the menu and the tickets cannot be mistaken as they are, and on the map there is the cursor.
	var ui: Ui = Game.ui; var p := ui.top(); if ui.loading.visible or ui.ride.visible or not p is Scr or not p.kb: return
	var a: Array = p._hit(p.hover); if a.is_empty() or p == ui.map and ui.map.area.has_point(lit) or p == ui.over and str(a[1]).length() == 2 and a[1][0] == "p" or p == ui.menu and a[0].position.x < 120.0: return
	var r: Rect2 = a[0].grow(5.0); var e := minf(12.0, minf(r.size.x, r.size.y) * 0.4); Kit.box(c, r.grow(1.5), Color(0, 0, 0, 0), Color(Kit.INK, 0.8), 6, int(e) + 1); Kit.box(c, r, Color(0, 0, 0, 0), Color.WHITE, 3, int(e))
func _first(p: Scr, old: Control, was: String) -> String:
	## What a page begins with.
	var ui: Ui = Game.ui; var m := ui.menu; var l := []
	if p == m:
		if m.side == "": l = [was, m.stops()[mini(m.pick, m.stops().size() - 1)][0]] if old != null else []      # back where you came from
		else: l = ["page%d" % m.page] if m.side == "settings" else p.hots.filter(func(a): return a[0].position.x > 540.0 and a[0].end.y < p.size.y - 96.0 and a[2].is_valid()).map(func(a): return a[1]).slice(0, 1)
	elif p == ui.museum: l = ["tab" + ui.museum.tab]
	elif p == ui.looks: l = ["t%d" % ui.looks.tab]
	elif p == ui.board: l = ["run0"]
	elif p == ui.map: l = p.hots.filter(func(a): return str(a[1]).begins_with("t") and a[2].is_valid()).map(func(a): return a[1]) if ui.map.travel else []
	elif p == ui.over and ui.over.kind == "fallen": l = [ui.over._onward()[0]]
	if p != m or m.side == "": l.append(p.hots[0][1])
	for id in l: if not p._hit(id).is_empty(): return id
	return ""
func _nearest(p: Scr) -> String:
	var best := ""; var bd := INF
	for a in p.hots: var d := lit.distance_to(lit.clamp(a[0].position, a[0].end)); if a[1] != "stage" and d < bd: bd = d; best = a[1]
	return best

func _zoom(by: float) -> void: var m: MapUi = Game.ui.map; m.closer(by, m._uv(tip))

func _alt(down: bool) -> void:
	alt = down; var e := InputEventKey.new(); e.device = OURS; e.physical_keycode = KEY_ALT; e.keycode = KEY_ALT; e.pressed = down; get_viewport().push_input(e, true)

func _page(p: Control, d: int) -> void:
	## The bumpers go through the tabs of a page.
	var ui: Ui = Game.ui; var on_tab: bool = p is Scr and p.hover == _tab(p) and p.hover != ""; moved = true
	if p == ui.build: ui.build.tab(d)
	elif p == ui.menu and ui.menu.side == "settings": ui.menu.page = posmod(ui.menu.page + d, 4); ui.menu.listen = ""; Sfx.play("ui", -10.0)
	elif p == ui.museum: var l := MuseumUi.TABS.map(func(t): return t[0]); ui.museum._go(l[posmod(l.find(ui.museum.tab) + d, l.size())]); Sfx.play("ui", -10.0)
	elif p == ui.looks: ui.looks._go(posmod(ui.looks.tab + d, LookUi.TABS.size())); Sfx.play("ui", -10.0)
	elif p == ui.album: ui.album._go(d)
	elif p == ui.map: var l := ui.map.hots.map(func(a): return a[1]).filter(func(k): return not k.left(1) in ["f", "s"]); ui.map.kb = true; if not l.is_empty(): ui.map._focus(l[posmod(l.find(ui.map.hover) + d, l.size())]); _light(p)      # one after the other, wherever they are, but for the many small finds
	else: _tap(KEY_PAGEDOWN if d > 0 else KEY_PAGEUP)
	if on_tab and _tab(p) != "": p._focus(_tab(p))      # it goes along
func _tab(p: Control) -> String:
	var ui: Ui = Game.ui; if p == ui.menu: return "page%d" % ui.menu.page if ui.menu.side == "settings" else ""
	return "tab" + ui.museum.tab if p == ui.museum else ("t%d" % ui.looks.tab if p == ui.looks else "")

func _step(b: int, again: bool) -> void:
	var p: Control = Game.ui.top(); if p == null: return
	var f := get_viewport().gui_get_focus_owner(); if f is LineEdit and p != Game.ui.build: f.release_focus()
	_light(p); moved = true
	if p == Game.ui.map and p._hit(p.hover).is_empty(): p.kb = true; p._focus(_nearest(p))
	else: _tap(NAV[b], again)
	if Game.ui.top() == p: _light(p)

static func _spot(a: Array) -> Vector2: return a[0].get_center()
func _click(b: int, down: bool, at := Vector2.INF) -> void:
	## Where the light is, for what only knows a mouse.
	var e := InputEventMouseButton.new(); e.button_index = b as MouseButton; e.pressed = down; e.factor = 1.0; e.device = OURS; Game.ui.at = lit if at == Vector2.INF else at; e.position = Game.ui.at; e.global_position = e.position; e.alt_pressed = alt; get_viewport().push_input(e, true)

# ------------------------------------------------------------------ vibration
const TICKS := 0.14            # a hail of hits is a row of short ticks this far apart, not one long buzz
func _now() -> float: return Time.get_ticks_msec() * 0.001
func struck(part: float) -> void:
	## You were hit for this part of your health: anything can be felt, and a third of it is as hard as it gets.
	var k := clampf(part * 3.0, 0.0, 1.0); rumble(0.4 + 0.5 * k, 0.5 + 0.5 * k, 0.18 + 0.2 * k)
func rumble(small: float, big: float, secs: float) -> void:
	## A weaker one never cuts a stronger one short.
	var f := float(Game.settings.rumble); var v := Vector2(small, big) * f; var t := _now()
	if not on or away or f <= 0.01 or t < buzz_end and v.length() < buzz.length(): return
	buzz = v; buzz_at = t; buzz_end = t + secs
	if OS.has_feature("web"): JavaScriptBridge.eval("window.pawaRumble&&pawaRumble(%d,%.2f,%.2f,%d)" % [id, v.x, v.y, int(secs * 1000.0)], true)
	else: Input.start_joy_vibration(id, v.x, v.y, secs)

# ------------------------------------------------------------------ sticks
func _stick(x: JoyAxis, y: JoyAxis) -> Vector2:
	var v := Vector2(Input.get_joy_axis(id, x), Input.get_joy_axis(id, y)); return v.normalized() * clampf(inverse_lerp(0.18, 0.94, v.length()), 0.0, 1.0)

func _process(dt: float) -> void:
	jog = maxf(jog - dt * 40.0, 0.0); move = Vector2.ZERO; var ui: Ui = Game.ui
	if not on or away: return
	if is_instance_valid(target) and (Game.ui_open or not Game.playing or _now() >= target_until or target.dead): target = null
	if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and ui.lock_t <= 0.0 and not (ui.want_lock and ui.tries > 0): Input.mouse_mode = Input.MOUSE_MODE_HIDDEN      # not while the mouse is being asked for, that would call it off
	var l := _stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y); var r := _stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
	if OS.has_feature("web") and not Game.playing: told -= dt; if told <= 0.0 and (l != Vector2.ZERO or r != Vector2.ZERO or not held.is_empty()): told = 0.5; JavaScriptBridge.eval("window.pawaTouch&&pawaTouch()", true)      # it prepares shaders while nobody does anything
	if ui.loading.visible or ui.ride.visible: return
	var p := ui.top()
	if p != null: _light(p); _steer(p, l, r, dt); return
	page = null; side = ""; nav = -1; if not Game.playing or Game.ui_open or Game.player == null: return
	move = l
	if RingUi.up:      # either stick points at a dance or a command, as one thumb is busy holding the button. Whoever is walking goes on until the left one has been let go of once
		if l == Vector2.ZERO: aims = true
		RingUi.up.pull = (l if aims and l.length() > r.length() else r) * RingUi.PULL * 2.5
	elif l == Vector2.ZERO: aims = false      # not before, or it would walk right out of the dance
	if aims: move = Vector2.ZERO
	if RingUi.up == null and not ui.writing(): _look(Game.player, r, move, dt)      # a stick needs no pointer capture

func _steer(p: Control, l: Vector2, r: Vector2, dt: float) -> void:
	var ui: Ui = Game.ui; var m := ui.map
	if p == m and lean != NOT_YET: _drift(m, l, dt)
	elif l.length() < 0.3: lean = -1
	elif l.length() > 0.6 and lean != NOT_YET:
		var d: int = (RIGHT if l.x > 0.0 else LEFT) if absf(l.x) > absf(l.y) else (DOWN if l.y > 0.0 else UP)
		if d != lean and (lean < 0 or absf(absf(l.x) - absf(l.y)) > 0.25): lean = d; next = 0.36; _step(d, false)      # not back and forth on the diagonal
	var go := nav if nav >= 0 and held.has(nav) else (lean if l.length() > 0.6 else -1)
	if go >= 0: next -= dt; if next <= 0.0: next = 0.1; _step(go, true)
	if p == m:
		if absf(r.y) > 0.2: _zoom(exp(-r.y * absf(r.y) * 3.0 * dt))
	elif p == ui.museum and absf(r.x) > absf(r.y): ui.museum.spin -= r.x * dt * 4.0
	elif p == ui.looks and absf(r.x) > 0.2: ui.looks.turn -= r.x * dt * 4.0; ui.looks._free = true
	else:
		wheel = wheel + r.y * absf(r.y) * 16.0 * dt if r != Vector2.ZERO else 0.0
		while absf(wheel) >= 1.0: var b := MOUSE_BUTTON_WHEEL_DOWN if wheel > 0.0 else MOUSE_BUTTON_WHEEL_UP; wheel -= signf(wheel); _click(b, true); _click(b, false)

const TURN := Vector2(3.3, 2.1)      # how fast you look around with the stick pushed all the way, in radians per second
func _look(p: Player, r: Vector2, l: Vector2, dt: float) -> void:
	## Small pushes aim, big ones turn round, and faster the longer they last.
	fast = move_toward(fast, 1.0 if r.length() > 0.95 else 0.0, dt * (2.5 if r.length() > 0.95 else 8.0))
	var v := r * r.length() * TURN * float(Game.settings.padsens) * Vector2(1.0 + 0.6 * fast, 1.0)
	if Game.settings.assist and not p.down and (r != Vector2.ZERO or l != Vector2.ZERO):
		var q := _near(p)
		if not q.is_empty(): v *= lerpf(1.0, 0.5, q[1]); p.yaw += q[0].x * q[1] * (1.0 - exp(-2.6 * dt)) * (1.0 - r.length() * 0.7); p.pitch = clampf(p.pitch + q[0].y * q[1] * (1.0 - exp(-2.6 * dt)) * (1.0 - r.length() * 0.7), -1.45, 1.4)
	p.yaw -= v.x * dt; p.pitch = clampf(p.pitch - v.y * dt * (-1.0 if Game.settings.invert else 1.0), -1.45, 1.4)

const CLOSE := 0.11            # aim assist begins this many radians beside a monster
func _near(p: Player) -> Array:
	## The monster next to the crosshair: [how far to turn to it, how near it is from 0 to 1]. What stands behind a wall does not count.
	var o := p.cam.global_position; var f := -p.sight.z; var best: Enemy = null; var bk := 0.0; var bv := Vector3.ZERO
	for e in Enemies.I.units:
		if not is_instance_valid(e) or e.hp <= 0.0: continue
		var to: Vector3 = e.center() - o; var d := to.length(); if d < 3.0 or d > 75.0: continue
		var k := 1.0 - clampf((f.angle_to(to) - atan(e.hr / d)) / CLOSE, 0.0, 1.0); if k > bk: bk = k; best = e; bv = to
	if best == null or not Combat.I._ray(o + f * p.cam_dist, best.center(), 1).is_empty(): return []
	return [Vector2(wrapf(atan2(-bv.x, -bv.z) - p.yaw, -PI, PI), atan2(bv.y, Vector2(bv.x, bv.z).length()) - p.pitch), bk]

# ------------------------------------------------------------------ controller attacks
enum Aim { AUTO, ASSIST, OFF }
static func aim_mode() -> int:
	return Aim.OFF if not Game.settings.assist else (Aim.AUTO if Game.settings.pad_auto else Aim.ASSIST)

const AUTO_RANGE := 80.0
const AUTO_CONE := 0.848        # cosine of 32 degrees from the crosshair
func attack_target(p: Player, from: Vector3) -> Enemy:
	## Prefer the crosshair, with a small bias towards nearby enemies and the last target in a burst.
	## Check both views: a third-person camera can see around a corner that blocks the muzzle.
	var camera := p.cam.global_position; var forward := -p.sight.z
	var best: Enemy; var score := -1.0
	for e: Enemy in Enemies.I.units:
		if not is_instance_valid(e) or e.dead or e.hp <= 0.0 or e.sealed() or not e.is_visible_in_tree(): continue
		if (e.is_dummy() and not Game.practice) or (e.def.has("ambush") and not e.woken): continue
		var at := e.center(); var dist := from.distance_to(at)
		if dist > AUTO_RANGE or from.direction_to(at).dot(forward) < 0.3: continue
		var alignment := camera.direction_to(at).dot(forward)
		if alignment < AUTO_CONE or not p.cam.is_position_in_frustum(at): continue
		var value := alignment - 0.035 * dist / AUTO_RANGE + (0.005 if e == target else 0.0)
		if value <= score: continue
		if Realms.walled(from, at) or Gags.I.walled(from, at): continue
		if not Combat.I._ray(from, at, 1 | 8).is_empty() or not Combat.I._ray(camera, at, 1 | 8).is_empty(): continue
		best = e; score = value
	target = best; target_until = _now() + 0.4
	return target
