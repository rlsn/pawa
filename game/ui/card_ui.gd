class_name CardUi
extends BuildUi
## The card of the bag for one thing that is not in the bag: something on a shelf (ShopUi) or in a lesson (MuseumUi). It takes no mouse and no keys.

var find := Callable()         # what to show now: [thing, which one it is, where it is on the screen], or nothing
var it = null                  # "m:<module>", {"pot": potential}, or the name of a drink or a heart
var spot = null                # a number or a dictionary that tells it from the last one
var beside := Rect2()
var shown := 0.0
var card := Rect2()

func _ready() -> void: seek.free(); set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; visible = false
func _process(d: float) -> void:
	var n: Array = find.call() if find.is_valid() else []
	if n.is_empty(): visible = false; it = null; spot = null; return
	if not is_same(spot, n[1]): spot = n[1]; shown = 0.0
	it = n[0]; beside = n[2]; visible = true; shown += d; modulate.a = smoothstep(0.0, 0.1, shown); queue_redraw()
func _unhandled_key_input(_e: InputEvent) -> void: pass
func _gui_input(_e: InputEvent) -> void: pass
func _input(_e: InputEvent) -> void: pass
func _notification(_w: int) -> void: pass

func _keys() -> Array: return []
func _tip_at(w: float, h: float, _dock: float) -> Vector2:
	## Under it or over it, so the rest of its row stays in sight. Only next to it when neither has the room.
	var p := Vector2(clampf(beside.get_center().x - w * 0.5, 10.0, maxf(size.x - w - 10.0, 10.0)), beside.end.y + 10.0)
	if p.y + h > size.y - 10.0: p.y = beside.position.y - h - 10.0
	if p.y < 10.0: p = Vector2(beside.end.x + 12.0 if beside.end.x + w + 22.0 < size.x else maxf(beside.position.x - w - 12.0, 10.0), clampf(beside.get_center().y - h * 0.5, 10.0, maxf(size.y - h - 10.0, 10.0)))
	card = Rect2(p, Vector2(w, h)); return p

func _draw() -> void:
	## As it comes, not as you have changed it, and not against your own.
	if it == null: return
	tip = {"pot": it.pot, "plain": true} if it is Dictionary else {"id": it.substr(2), "word": it.substr(2)}; _tooltip(size, 0.0)
