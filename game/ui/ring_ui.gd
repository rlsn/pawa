class_name RingUi
extends Control
## A wheel that is there while you hold its key: push the mouse or a stick towards something on it and let go. A number or a click picks at once.
## The world keeps running, and so do you. What is on it and what comes of it is up to EmoteUi and CommUi.
const TAP := 0.22
const R := 172.0
const PULL := 34.0             # how far to push the mouse before it counts
static var up: RingUi          # the one that is open. There is never more than one
static var mute := [false, false]      # triggers that were pulled at a wheel, see mutes
var on := false
var t := 0.0
var pull := Vector2.ZERO
var l := []                    # what is on it
var held := 0                  # the key that opened it, or 0 for a test

func _ready() -> void: set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; visible = false

func stock() -> Array: return []                         # what to put on it
func face(_what) -> Array: return ["", "", Color.WHITE]      # how that looks: icon, words, colour
func allowed() -> bool: return Game.player.has_control()
func rest() -> int: return -1                            # the place that is lit before you push anywhere
func pick(_what) -> void: shut()
func tapped() -> void: pass                              # a short press, too short to see anything
func aside() -> String: return ""                        # what to say in the middle about the one that is lit

func open(key := 0) -> void:
	if up != null or not allowed() or Game.ui_open: return
	on = true; up = self; l = stock(); t = 0.0; pull = Vector2.ZERO; held = key; visible = true
func shut() -> void:
	on = false; visible = false; if up == self: up = null

func hot() -> int:
	## The place on the wheel the mouse is pushed to.
	if pull.length() < PULL: return rest()
	return posmod(roundi((pull.angle() + PI * 0.5) / (TAU / l.size())), l.size())

func release() -> void:
	if not on: return
	var i := hot(); var quick := t < TAP and pull.length() < PULL; shut()
	if quick: tapped()
	elif i >= 0: pick(l[i])

static func mutes(i: int, now: bool, was: bool) -> bool:
	## A trigger pulled while a wheel is open fires nothing, and neither does it afterwards, until it has been let go of. Whoever was firing before goes on.
	mute[i] = now and (mute[i] or up != null and not was); return mute[i]

func eats(e: InputEvent) -> bool:
	## What the wheel does with this input while it is open. True: nobody else gets it.
	if not on: return false
	if e is InputEventMouseMotion: pull = (pull + e.relative).limit_length(PULL * 2.5); return true
	if e is InputEventMouseButton and e.pressed:
		var b: int = [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT].find(e.button_index); if b >= 0: mute[b] = true
		if b == 0 and pull.length() >= PULL: pick(l[hot()])
		return true
	if e is InputEventKey and e.pressed and e.physical_keycode == held: return true      # the key repeats while you hold it. It may be a number, so this comes first
	if e is InputEventKey and not e.pressed and e.physical_keycode == held: release(); return true
	if e is InputEventKey and e.pressed and e.physical_keycode >= KEY_1 and e.physical_keycode <= KEY_9:
		var i: int = e.physical_keycode - KEY_1; if not e.echo and i < l.size(): pick(l[i])
		return true
	if e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE: shut(); return true
	return false

func _process(dt: float) -> void:
	if not on: return
	t += dt
	if not Game.playing or Game.ui_open or not allowed() or held > 0 and t > 0.1 and not Input.is_physical_key_pressed(held as Key): shut(); return      # let go in another window
	queue_redraw()

func _draw() -> void:
	if not on or t < TAP * 0.6 and pull.length() < PULL: return      # a short press shows nothing
	var c := size * Vector2(0.5, 0.47); var n := l.size(); var h := hot(); var k := minf(1.0, 9.0 / n)      # more of them are a little smaller
	draw_circle(c, R + 84.0, Color(Kit.INK, 0.5), true, -1.0, true); draw_circle(c, 74.0, Color(Kit.INK, 0.7), true, -1.0, true)
	for i in n:
		var u := Vector2.from_angle(i * TAU / n - PI * 0.5); var q := c + u * (R - 16.0); var lit := i == h; var f := face(l[i])
		Kit.disc(self, q, (46.0 if lit else 40.0) * k, Color(Kit.SUN, 0.95) if lit else Color(Kit.PLATE, 0.92))
		var s := (60.0 if lit else 50.0) * k; draw_texture_rect(Icons.tex(f[0]), Rect2(q - Vector2(s, s) * 0.5, Vector2(s, s)), false, Kit.INK if lit else f[2])
		Kit.text(self, q + Vector2(0, 58 * k + 4), Loc.t(f[1]), 16, Kit.SUN if lit else Color.WHITE, "bold", 1, 116.0, 6)
		Kit.text(self, q + Vector2(-34, -28) * k, str(i + 1) if i < 9 else "", 13, Color(1, 1, 1, 0.6), "num", 1, 0.0, 4)
	var word := aside() if pull.length() >= PULL else ""
	if word != "": var ls := Kit.lines(word, 124.0, 15, "bold"); for i in ls.size(): Kit.text(self, c + Vector2(0, 6 + (i - (ls.size() - 1) * 0.5) * Kit.leading(15)), ls[i], 15, Color.WHITE, "bold", 1, 128.0)
	elif pull.length() > 4.0: Kit.disc(self, c + pull * 0.6, 7.0, Kit.SUN)
	else: Kit.text(self, c + Vector2(0, 6), Loc.t("Push a stick") if Pad.live() else Loc.t("Push the mouse"), 15, Color(1, 1, 1, 0.8), "bold", 1, 136.0)
