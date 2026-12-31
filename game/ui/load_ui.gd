class_name LoadUi
extends Scr
## Boot progress: one line, four stops, one train. In a browser the page shows the same thing itself (web/shell.html), from the first byte on.
var goal := 0.0; var at := 0.0; var note := ""; var tip := 0
const TIPS := ["Taunt monsters and they come after you for a while. That can save a friend.", "Dance next to somebody who is dancing and you keep time with each other.", "Modifiers change whatever comes after them. Order is everything.", "Wet things conduct. Soak them, then shock them.", "A trigger carries the next group and casts it where it lands.", "Keep sprinting. You get faster the longer you run.",
	"Monsters sometimes drop what they carry. If it hurt you, it could be yours.", "Every world boss carries a signature module, and one in twenty drops it. Each boss can be beaten once in a world.", "Metro stations you have visited become free travel.", "Playing alone? Call an AI teammate from the pause menu.", "Last Words plus a short lifetime is not a bug. It is a plan."]
func _ready() -> void: super(); tip = randi() % TIPS.size(); show_up()
func _draw() -> void:
	var S := size; draw_rect(Rect2(Vector2.ZERO, S), Kit.INK); var c := S * 0.5; at = lerpf(at, goal, 0.3)
	draw_texture_rect(load("res://ui/logo.svg"), Rect2(c.x - 233, c.y - 190, 466, 180), false)
	var w := 460.0; var x0 := c.x - w * 0.5; var y := c.y + 56.0
	draw_line(Vector2(x0, y), Vector2(x0 + w, y), Color(1, 1, 1, 0.13), 10.0, true); draw_line(Vector2(x0, y), Vector2(x0 + w * at, y), Kit.HOT, 10.0, true)
	for i in 5: Kit.stop(self, Vector2(x0 + w * i / 4.0, y), 8.0, Kit.HOT, 1.0 if at >= i / 4.0 - 0.02 else 0.0)
	Kit.box(self, Rect2(x0 + w * at - 22, y - 12, 44, 24), Kit.SUN, Kit.INK, 3, 9)
	Kit.text(self, Vector2(c.x, y + 52), note, 18, Color.WHITE, "bold", 1); Kit.text(self, Vector2(c.x, y + 84), Loc.t(TIPS[tip]), 16, Kit.DIM, "body", 1, S.x - 60)
