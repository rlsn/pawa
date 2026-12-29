class_name EmoteUi
extends Control
## The wheel of dances and gestures. Hold the key, push the mouse or a stick towards one, let go. A number picks one at once.
## A short press joins whoever is dancing next to you, even in a dance you have not earned yet, or repeats what you did last. The world keeps running.
const TAP := 0.22
const R := 172.0
const PULL := 34.0             # how far to push the mouse before it counts
var on := false
var t := 0.0
var pull := Vector2.ZERO
var last := 0
var l := range(8)              # what is on it
var held := 0                  # the key that opened it, or 0 for a test

func _ready() -> void: set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; visible = false

func open(key := 0) -> void:
	if on or not Game.player.has_control() or Game.ui_open: return
	on = true; l = Emote.mine(); t = 0.0; pull = Vector2.ZERO; held = key; visible = true
func shut() -> void: on = false; visible = false

func hot() -> int:
	## The place on the wheel the mouse is pushed to.
	if pull.length() < PULL: return -1
	return posmod(roundi((pull.angle() + PI * 0.5) / (TAU / l.size())), l.size())

func release() -> void:
	if not on: return
	var i: int = l[hot()] if hot() >= 0 else -1; shut()
	if i < 0 and t < TAP: var pal := Emote.partner(Game.player); i = pal.rig.act if pal else last
	if i >= 0: pick(i)

func pick(i: int) -> void:
	shut(); if i < 0 or i >= Emote.LIST.size(): return
	if Game.player.emote(i) and not Feats.locked(Feats.DANCE, i): last = i

func eats(e: InputEvent) -> bool:
	## What the wheel does with this input while it is open. True: nobody else gets it.
	if not on: return false
	if e is InputEventMouseMotion: pull = (pull + e.relative).limit_length(PULL * 2.5); return true
	if e is InputEventKey and e.pressed and e.physical_keycode >= KEY_1 and e.physical_keycode <= KEY_9:
		var i: int = e.physical_keycode - KEY_1; if not e.echo and i < l.size(): pick(l[i])
		return true
	if e is InputEventKey and not e.pressed and e.physical_keycode == held: release(); return true
	if e is InputEventKey and e.pressed and e.physical_keycode == held: return true      # the key repeats while you hold it
	if e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE: shut(); return true
	return false

func _process(dt: float) -> void:
	if not on: return
	t += dt
	if not Game.playing or Game.ui_open or not Game.player.has_control() or held > 0 and t > 0.1 and not Input.is_physical_key_pressed(held as Key): shut(); return      # let go in another window
	queue_redraw()

func _draw() -> void:
	if t < TAP * 0.6 and hot() < 0: return      # a short press shows nothing
	var c := size * Vector2(0.5, 0.47); var n := l.size(); var h := hot(); var k := minf(1.0, 9.0 / n)      # more of them are a little smaller
	draw_circle(c, R + 84.0, Color(Kit.INK, 0.5), true, -1.0, true); draw_circle(c, 74.0, Color(Kit.INK, 0.7), true, -1.0, true)
	for i in n:
		var u := Vector2.from_angle(i * TAU / n - PI * 0.5); var q := c + u * (R - 16.0); var lit := i == h; var col: Color = Kit.SUN if lit else Color.WHITE
		Kit.disc(self, q, (46.0 if lit else 40.0) * k, Color(Kit.SUN, 0.95) if lit else Color(Kit.PLATE, 0.92))
		var s := (60.0 if lit else 50.0) * k; draw_texture_rect(Icons.tex("e_" + Emote.LIST[l[i]][0]), Rect2(q - Vector2(s, s) * 0.5, Vector2(s, s)), false, Kit.INK if lit else Color.WHITE)
		Kit.text(self, q + Vector2(0, 58 * k + 4), Loc.t(Emote.LIST[l[i]][1]), 16, col, "bold", 1, 116.0, 6)
		Kit.text(self, q + Vector2(-34, -28) * k, str(i + 1) if i < 9 else "", 13, Color(1, 1, 1, 0.6), "num", 1, 0.0, 4)
	if pull.length() > 4.0: Kit.disc(self, c + pull * 0.6, 7.0, Kit.SUN)
	else: Kit.text(self, c + Vector2(0, 6), Loc.t("Push a stick") if Pad.live() else Loc.t("Push the mouse"), 15, Color(1, 1, 1, 0.8), "bold", 1, 136.0)
