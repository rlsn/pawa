class_name Scr
extends Control
## Base for drawn screens: register hot areas while drawing, get hover easing, clicks,
## sliders and keyboard navigation for free.
var hots: Array = []             # [rect, id, press callback, drag callback]
var ease := {}                   # id -> 0..1 hover amount
var mouse := Vector2(-99, -99)
var hover := ""
var held := ""
var kb := false                  # last input was the keyboard
var rows := true                 # they stand in rows and columns, and do not lie about anywhere as on a map
var nav := true                  # arrow keys move between hot areas
var age := 0.0
var dt := 0.016

func _ready() -> void: set_anchors_and_offsets_preset(PRESET_FULL_RECT); visible = false

func show_up() -> void: visible = true; age = 0.0; hover = ""; held = ""; ease.clear(); kb = false; queue_redraw()

func _process(d: float) -> void:
	if not visible: return
	age += d; dt = d
	if not kb and held == "":
		var h := ""
		for a in hots: if a[0].has_point(mouse): h = a[1]
		_focus(h)
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if hover != "" else CURSOR_ARROW
	queue_redraw()

func _focus(h: String) -> void:
	if h == hover: return
	hover = h
	if h != "": Sfx.play("ui", -20.0, 1.15)

func hot(id: String, r: Rect2, press := Callable(), drag := Callable()) -> float:
	hots.append([r, id, press, drag])
	var v: float = lerpf(ease.get(id, 0.0), 1.0 if hover == id else 0.0, 1.0 - exp(-dt * 20.0)); ease[id] = v
	return v

func rise(delay := 0.0, speed := 4.0) -> float: return 1.0 - pow(1.0 - clampf((age - delay) * speed, 0.0, 1.0), 3.0)

func _hit(id: String) -> Array:
	for a in hots: if a[1] == id: return a
	return []

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouse: mouse = e.position; kb = false
	if e is InputEventMouseMotion and held != "":
		var a := _hit(held); if not a.is_empty() and a[3].is_valid(): a[3].call(clampf((mouse.x - a[0].position.x) / a[0].size.x, 0.0, 1.0))
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			var f := get_viewport().gui_get_focus_owner(); if f: f.release_focus()
			for i in range(hots.size() - 1, -1, -1):
				if hots[i][0].has_point(mouse): _press(hots[i]); break
		else: held = ""
		accept_event()

func _press(a: Array) -> void:
	hover = a[1]
	if a[3].is_valid(): held = a[1]; a[3].call(clampf((mouse.x - a[0].position.x) / a[0].size.x, 0.0, 1.0))
	elif a[2].is_valid(): Sfx.play("slot", -8.0); a[2].call()

func _unhandled_key_input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not nav or not e.pressed or get_viewport().gui_get_focus_owner() is LineEdit: return
	var d := Vector2.ZERO
	match e.physical_keycode:
		KEY_UP, KEY_W: d = Vector2.UP
		KEY_DOWN, KEY_S: d = Vector2.DOWN
		KEY_LEFT, KEY_A: d = Vector2.LEFT
		KEY_RIGHT, KEY_D: d = Vector2.RIGHT
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			var a := _hit(hover); if not a.is_empty() and a[2].is_valid() and not e.echo: _press(a); get_viewport().set_input_as_handled()
			return
		_: return
	kb = true; get_viewport().set_input_as_handled()
	var cur := _hit(hover)
	if cur.is_empty():
		if not hots.is_empty(): _focus(hots[0][1])
		return
	if cur[3].is_valid() and d.x != 0.0: cur[3].call(clampf(ease.get("v:" + cur[1], 0.5) + d.x * 0.05, 0.0, 1.0)); return
	var best := beside(cur, d); if best != "": _focus(best)

func beside(cur: Array, d: Vector2) -> String:
	## The next hot area in this direction.
	var best := ""; var bd := 1e9; var c: Vector2 = cur[0].get_center()
	for a in hots:
		var v: Vector2 = a[0].get_center() - c; var along := v.dot(d)
		if a[1] == cur[1] or a[1] == "stage" or along < 4.0: continue      # a stage is only there to be dragged
		var o := d.orthogonal().abs(); var gap := maxf(absf(v.dot(o)) - (cur[0].size + a[0].size).dot(o) * 0.5, 0.0)      # what lies straight ahead comes first, however wide it is
		var s := along + (absf(v.dot(o)) * 2.4 if not rows else (gap * 2.4 + 120.0 if gap > 0.0 else 0.0) + absf(v.dot(o)) * 0.3)
		if s < bd: bd = s; best = a[1]
	return best

# ------------------------------------------------------------------ shared widgets
func pill(id: String, r: Rect2, t: String, on: bool, press: Callable, col := Kit.SUN) -> void:
	var h := hot(id, r, press)
	Kit.box(self, r, Kit.q((col if on else Color(1, 1, 1, 0.08 + 0.16 * h))), Kit.q(Color(1, 1, 1, h * 0.9)), 2, int(r.size.y * 0.32))
	Kit.text(self, r.get_center() + Vector2(0, r.size.y * 0.17), t, int(r.size.y * 0.44), Kit.INK if on else Color.WHITE, "bold", 1, r.size.x - 14)

func big(id: String, r: Rect2, t: String, press: Callable, col := Kit.SUN) -> void:
	var h := hot(id, r, press); var q := r.grow(h * 3.0)
	Kit.box(self, Rect2(q.position + Vector2(0, 5), q.size), Kit.q(col.darkened(0.5)), Color(0, 0, 0, 0), 0, 12); Kit.box(self, q, Kit.q(col.lerp(Color.WHITE, h * 0.35)), Color(0, 0, 0, 0), 0, 12)
	Kit.text(self, q.get_center() + Vector2(0, 8), t, 22, Kit.INK if col.get_luminance() > 0.35 else Color.WHITE, "head", 1, r.size.x - 24)

func slider(id: String, r: Rect2, v: float, cb: Callable) -> void:
	var h := hot(id, r.grow_individual(0, 12, 0, 12), Callable(), cb); ease["v:" + id] = v
	var y := r.get_center().y; var x := r.position.x + r.size.x * v
	draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(1, 1, 1, 0.18), 6.0, true); draw_line(Vector2(r.position.x, y), Vector2(x, y), Kit.SUN, 6.0, true); Kit.stop(self, Vector2(x, y), 9.0 + h * 2.5, Kit.HOT, h)
