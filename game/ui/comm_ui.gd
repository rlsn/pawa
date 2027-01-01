class_name CommUi
extends RingUi
## The wheel of commands, see Comm, and what becomes of the last one: a mark where it is about, and a plate that says whether it was heard, done or cannot be done.
## A short press gives the last command again. While you are down it begins at "Help me", so letting go is enough.
const SHOWN := 2.6             # seconds the plate stays after every step
var seen := {}                 # what the crosshair was on when it opened
var by_pad := false            # from the button that also signals: a short press is still a signal, see Pad

func stock() -> Array: return range(Comm.LIST.size())
func face(i) -> Array: return ["c_" + Comm.LIST[i][0], Comm.LIST[i][1], Comm.LIST[i][2]]
func allowed() -> bool: return Game.player.can_move()      # also while you are down
func rest() -> int: return Comm.RESCUE if Game.player.down else -1

func can_open() -> bool: return RingUi.up == null and allowed() and not Game.ui_open and Comm.company()
func open(key := 0) -> void:
	if RingUi.up == null and allowed() and not Game.ui_open and not Comm.company(): Comm.nobody(); return
	super(key); if on: seen = Comm.look()
func shut() -> void: super(); by_pad = false

func release() -> void:
	var p := by_pad; if p and on and t < TAP and pull.length() < PULL: shut(); Game.signal_team(); return
	super()
func pick(i) -> void: shut(); Comm.order(Comm.LIST[i][0], seen)
func tapped() -> void:
	if Game.player.down: pick(Comm.RESCUE)
	elif Comm.last != "": Comm.order(Comm.last, seen)
	else: Game.toast(Loc.f("Hold {0} to give commands", [Game.key_name("comm")]), Kit.SUN, "c_follow", Loc.t("A short press repeats the last one."))

func aside() -> String:
	## Whom or what the lit command would be about.
	match Comm.LIST[l[hot()]][0]:
		"attack": var e: Enemy = Enemies.I.by_id.get(seen.get("eid", 0)); return e.title() if e and not e.dead else Loc.t("Whatever is close to that spot")
		"goto": return Loc.f("{0} m", [int(seen.at.distance_to(Game.player.global_position))]) if seen.has("at") else ""
		"rescue": var q := Comm.fallen(); return Loc.t("Cover me") if q == null else (Loc.t("Get me up") if q == Game.player else q.pname)
		"boss": var b := Comm.boss_spot(); return b[2] if b[0] != Vector3.INF else Loc.t("No boss to fight here")
	return ""

# ------------------------------------------------------------------ how it is going
func _news() -> bool: return not Comm.now.is_empty() and Comm.now.by == Net.my_id and Comm.now.t < SHOWN and Game.playing and not Game.ui_open

func _process(dt: float) -> void:
	super(dt); if on: return
	var s := _news(); if s or visible: visible = s; queue_redraw()

func _draw() -> void:
	super(); if not on and _news(): _plate(Comm.now)

static func says(q: Dictionary) -> String:
	match q.st:
		"ack": return Loc.f("{0}: on it", [q.who])
		"done": return Loc.f("{0}: done", [q.who])
		"cant": return Loc.f("{0} can't: {1}", [q.who, Loc.t(q.why)]) if q.why != "" else Loc.f("{0} can't do that", [q.who])
	return Loc.t(Comm.row(q.k)[1])

func plate_y() -> float: var y := size.y * 0.78; return y if not Game.ui.talk.busy() else minf(y, Game.ui.talk.box().position.y - 78.0)      # above what somebody of the story says
func _plate(q: Dictionary) -> void:
	## Below the crosshair: the command, and in what way it has been answered. Shape and words say it, not only the colour.
	var a := smoothstep(0.0, 0.08, q.t) * smoothstep(SHOWN, SHOWN - 0.4, q.t) if q.st != "sent" else smoothstep(SHOWN, SHOWN - 0.4, q.t); var s := says(q); var col := _tone(q.st, Comm.row(q.k)[2])
	var w := minf(Kit.width(s, 17, "bold"), 330.0) + 92.0; var r := Rect2(size.x * 0.5 - w * 0.5, plate_y(), w, 40.0); Kit.box(self, r, Kit.q(Color(Kit.INK, 0.86 * a)), Kit.q(Color(col, a)), 2, 12)
	draw_texture_rect(Icons.tex("c_" + q.k), Rect2(r.position + Vector2(12, 7), Vector2(26, 26)), false, Color(Comm.row(q.k)[2], a)); Kit.text(self, r.position + Vector2(48, 26), s, 17, Color(1, 1, 1, a), "bold", 0, 330.0)
	badge(self, r.position + Vector2(w - 22, 20), q.st, col, a)

static func _tone(st: String, col: Color) -> Color: return {"ack": Kit.SUN, "done": Kit.MINT, "cant": Kit.RED}.get(st, col)
static func badge(c: CanvasItem, p: Vector2, st: String, col: Color, a := 1.0) -> void:
	## Waiting is three dots, heard an arrow, done a tick, impossible a cross.
	if st in ["", "sent"]: for i in 3: Kit.disc(c, p + Vector2((i - 1) * 7.0, 0), 2.2, Color(col, a * (0.4 + 0.6 * absf(sin(Fx.I.now * 5.0 - i * 0.7)))))
	else:
		Kit.disc(c, p, 11.0, Color(col, a)); var ink := Color(Kit.INK, a)
		match st:
			"ack": Kit.tri(c, p + Vector2(1, 0), 6.5, 0.0, ink)
			"done": Kit.tick(c, p, 0.85, ink)
			"cant": for k in [1.0, -1.0]: c.draw_line(p + Vector2(-4.5, -4.5 * k), p + Vector2(4.5, 4.5 * k), ink, 3.2, true)

static func mark(h: Hud, cam: Camera3D, S: Vector2, f: int, m: Dictionary) -> void:
	## Where a command is about: a circle on the ground or brackets around the monster, with its picture above.
	var a := smoothstep(0.0, 0.6, m.t); var q := Comm.row(m.o); var col: Color = _tone(m.st, q[2]) if m.st in ["done", "cant"] else q[2]; var e := h._pin(cam, S, m.p); var foe: Enemy = Enemies.I.by_id.get(m.eid) if m.eid != 0 else null
	if not e[1]:
		if foe: _brackets(h, cam, foe, Color(col, a))
		else: _circle(h, cam, m.at, Color(col, a), m.st)
	var c: Vector2 = e[0] - Vector2(0, 40.0 if foe and not e[1] else 0.0); var up := Vector2(0, -5.0 * absf(sin(m.t * 4.0))) if m.st == "" else Vector2.ZERO
	Kit.disc(h, c + up, 20.0, Color(Comm.color_of(f), a)); Kit.disc(h, c + up, 17.0, Color(Kit.INK, a)); h.draw_texture_rect(Icons.tex("c_" + m.o), Rect2(c + up - Vector2(12, 12), Vector2(24, 24)), false, Color(col, a)); h._pointer([c, e[1], e[2] * 1.25], col, a)
	if m.st != "": badge(h, c + up + Vector2(16, -14), m.st, _tone(m.st, col), a)
	Kit.text(h, c + Vector2(0, 38 if e[1] else -28), ((Loc.t("You") if f == Net.my_id else Comm.name_of(f, m.get("who", ""))) + "  " + Loc.f("{0} m", [int(m.p.distance_to(Game.player.global_position))])).strip_edges(), 15, Color(1, 1, 1, a), "bold", 1, 0.0, 6)

static func _circle(h: Hud, cam: Camera3D, at: Vector3, col: Color, st: String) -> void:
	var r := 1.7 if st != "" else 1.7 + 0.25 * sin(Fx.I.now * 5.0); var l := PackedVector2Array()
	for i in 33:
		var p := at + Vector3(cos(i * TAU / 32.0) * r, 0.12, sin(i * TAU / 32.0) * r); if cam.is_position_behind(p): return
		l.append(cam.unproject_position(p))
	h.draw_polyline(l, Color(Kit.INK, col.a * 0.7), 6.0, true); h.draw_polyline(l, col, 3.0, true)

static func _brackets(h: Hud, cam: Camera3D, e: Enemy, col: Color) -> void:
	var c := cam.unproject_position(e.center()); var side := cam.global_basis.x * maxf(e.hr, 0.4); var x := clampf(cam.unproject_position(e.center() + side).distance_to(c) + 8.0, 16.0, 260.0); var y := clampf(cam.unproject_position(e.center() + cam.global_basis.y * e.half).distance_to(c) + 6.0, 16.0, 260.0); var n := minf(x, y) * 0.45
	for u in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var p: Vector2 = c + Vector2(x, y) * u; var q := PackedVector2Array([p - Vector2(n * u.x, 0), p, p - Vector2(0, n * u.y)]); h.draw_polyline(q, Color(Kit.INK, col.a * 0.7), 6.5, true); h.draw_polyline(q, col, 3.2, true)
