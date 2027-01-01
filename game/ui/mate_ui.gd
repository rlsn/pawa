class_name MateUi
## What the screen says about an AI teammate: the page in the pause menu that calls it or sends it home, its name card, and the words over its head.
## Whoever has none sees nothing of all this but one stop in the pause menu. How it talks is in MateTalk, what it does in Mate.

const CARD_H := 88.0           # of a name card. The one of a human is 66 high
## role -> [name, what to expect of it, icon, colour]
const ROLES := {
	"auto": ["Up to you", "Fills in what you are missing. When in doubt, take this one.", "a_shuffle", Kit.SUN],
	"damage": ["Bruiser", "Shoots first and never asks. The most damage.", "dealt", Kit.HOT],
	"guard": ["Bodyguard", "Hard to break. Holds monsters back and stays close to you.", "k_block", Kit.ICE],
	"support": ["Medic", "Good at healing, slowing and picking you up. Less damage.", "heart1", Kit.MINT]}
## What it has been told. {0} is whoever or whatever that is about.
const ORDERS := {"follow": "Following {0}", "hold": "Guarding this spot", "attack": "Hunting {0}", "goto": "Going there", "rescue": "On rescue duty", "retreat": "Falling back", "free": "Doing its own thing", "boss": "Waiting by the boss"}

static func perk(k: String) -> String: return Loc.t("Takes 25% less damage.") if k == "lead" else Loc.t(Game.PERKS[k][1])      # what it does for one of these. Monsters do not go for it because of Team Lead
static func list() -> Array: return Mates.I.list.filter(func(m): return is_instance_valid(m) and not m.is_queued_for_deletion()) if Mates.I else []
static func by_id(id: int) -> Node3D:
	for m in list(): if m.pid == id: return m
	return null
static func tint(m: Node3D) -> Color: return Game.HERO_COLORS[posmod(m.color, Game.HERO_COLORS.size())]
static func room() -> float: return list().size() * (CARD_H + 7.0)      # what its cards take away from the rest of the left edge

# ------------------------------------------------------------------ in words
static func why_not() -> String:
	## Why you cannot have one now, in your language, or "".
	if Mates.I == null: return Loc.t("Not right now")
	if not Net.is_host: return Loc.f("{0} can call one, because it is their room.", [Game.name_of(Net.host_id)])
	return Loc.t(Mates.I.can_call())
static func stop() -> String:
	## Under the stop in the pause menu.
	var l := list(); if not l.is_empty(): return Loc.f("{0} is with you. Send it home whenever you like", [l[0].pname]) if Net.is_host else Loc.f("{0} is with you", [l[0].pname])
	var no := why_not(); return no if no != "" else Loc.t("A robot that fights beside you. It costs nothing")

static func order(m: Node3D) -> String:
	var k: String = m.orders.get("k", "follow"); var s: String = ORDERS.get(k, ORDERS.free)
	if k == "follow": return Loc.t("Looking for you") if not is_instance_valid(m.leader) else Loc.t("Following you") if m.leader == Game.player else Loc.f(s, [Game.name_of(m.leader.pid)])
	if k == "attack": var e: Enemy = Enemies.I.by_id.get(m.orders.get("eid", 0)); return Loc.f(s, [e.title()]) if e else Loc.t("Hunting")
	return Loc.t(s)
static func boss_of(m: Node3D) -> String:
	## Who told it so, or "" when nobody did.
	var by: int = m.orders.get("by", 0); if by == 0: return ""
	if by == Net.my_id: return Loc.t("you said so")
	var n := Comm.name_of(by, m.orders.get("who", "")); return Loc.f("{0} said so", [n]) if n != "" else ""      # they may have left since

static func doing(m: Node3D) -> String:
	if m.down:
		var h := Rescue.helper(m); return Loc.f("{0} is getting it up", [Game.name_of(h.pid)]) if h and h != Game.player else Loc.t("You are getting it up") if h else Loc.f("Go close and hold {0}", [Game.key_name("use")])
	var pal: Node3D = Rescue.target(m) if m.help_t > 0.0 else null
	if pal: return Loc.t("Getting you up") if pal == Game.player else Loc.f("Getting {0} up", [Game.name_of(pal.pid)])
	if m.rig.busy: return Loc.t("Shooting")
	if Emote.dancing(m): return Loc.t("Dancing")
	if m.swim: return Loc.t("Swimming")
	return Loc.t("On the move") if Vector2(m.velocity.x, m.velocity.z).length() > 1.5 else Loc.t("Looking around")

# ------------------------------------------------------------------ on the HUD
static func face(c: CanvasItem, p: Vector2, s: float, col: Color, a := 1.0) -> void:
	## Its head, s high: nobody else on the screen has one.
	var h := s * 0.72; var r := Rect2(p.x - s * 0.5, p.y + s * 0.5 - h, s, h)
	for q in [-1.0, 1.0]: c.draw_line(Vector2(p.x, r.position.y + 1), Vector2(p.x + q * s * 0.26, p.y - s * 0.5), Color(col, a), maxf(s * 0.09, 1.5), true)
	Kit.box(c, r, Kit.q(Color(col, a)), Color(0, 0, 0, 0), 0, int(s * 0.2)); var v := Rect2(r.position + Vector2(s * 0.12, h * 0.2), Vector2(s * 0.76, h * 0.52)); Kit.box(c, v, Kit.q(Color(Kit.INK, a)), Color(0, 0, 0, 0), 0, int(s * 0.12))
	for q in [-1.0, 1.0]: c.draw_rect(Rect2(p.x + q * s * 0.17 - s * 0.055, v.position.y + v.size.y * 0.22, s * 0.11, v.size.y * 0.56), Color(1, 1, 1, a))

static func card(c: CanvasItem, m: Node3D, r: Rect2, on: bool) -> void:
	## Like the card of a human. Instead of a score it says what it was told, by whom, and what it is doing.
	var col := tint(m); var x := r.position.x + 24.0; var y := r.position.y; var w := r.size.x - 38.0; Kit.plate(c, r, col, Kit.PLATE if not on else Color(col.darkened(0.6), 0.95))
	var dw := Kit.text(c, Vector2(r.end.x - 14, y + 21), Hud.whereabouts(m), 15, Kit.HOT if m.down else Color(1, 1, 1, 0.8), "bold", 2); face(c, Vector2(x + 9, y + 14), 18.0, col); Kit.text(c, Vector2(x + 25, y + 21), m.pname, 16, Color.WHITE, "bold", 0, w - 35 - dw)
	var up: float = m.rig.helped if m.down else 0.0; var f: float = up if m.down else clampf(m.hp / maxf(m.max_hp, 1.0), 0.0, 1.0); Kit.box(c, Rect2(x, y + 28, w, 7), Color(1, 1, 1, 0.15) if not m.down else Color(Kit.HOT, 0.45), Color(0, 0, 0, 0), 0, 4)
	if f > 0.03: Kit.box(c, Rect2(x, y + 28, maxf(w * f, 8), 7), Rescue.C if m.down else Kit.MINT if f > 0.35 else Kit.RED, Color(0, 0, 0, 0), 0, 4)
	if m.down:
		var l := Kit.lines(doing(m), w, 15, "bold"); for i in mini(l.size(), 2): Kit.text(c, Vector2(x, y + 54 + i * 20), l[i], 15, Rescue.C if up > 0.0 else Color.WHITE, "bold", 0, w)
		return
	var by := boss_of(m); var bw := Kit.text(c, Vector2(r.end.x - 14, y + 74), by, 13, Kit.DIM, "body", 2, w * 0.5) if by != "" else 0.0
	var can := 0.0; if Mate.cola: var n := int(m.cans); var at := Vector2(r.end.x - 14, y + 54); var tw := Kit.text(c, at, str(n), 15, Color(1, 1, 1, 0.9 if n > 0 else 0.45), "num", 2); can = tw + 26.0; c.draw_texture_rect(Icons.tex("cola"), Rect2(at + Vector2(-tw - 21, -15), Vector2(19, 19)), false, Color(1, 1, 1, 1.0 if n > 0 else 0.35))
	Kit.text(c, Vector2(x, y + 54), order(m), 15, col.lightened(0.35), "bold", 0, w - can); Kit.text(c, Vector2(x, y + 74), doing(m), 14, Color(1, 1, 1, 0.8), "body", 0, w - bw - (10.0 if bw > 0.0 else 0.0))

static func heard(m: Node3D, cam: Camera3D, S: Vector2) -> bool:
	## Whether the bubble over its head can be read from here. If not, its words are under its card.
	var t := MateTalk.of(m); if t.aside: return false
	var w: Vector3 = m.global_position + Vector3.UP * 2.4; if not Hud.near_me(m.global_position) or w.distance_to(cam.global_position) > 45.0 or cam.is_position_behind(w): return false
	var p := cam.unproject_position(w); if not Rect2(120, 60, S.x - 240, S.y - 120).has_point(p): return false
	if t.left > 0.0 and (drowned(tag(m, p)) or drowned(Rect2(above(m, p) + _over(_size(_even(t.text, WIDE, FS))), _size(_even(t.text, WIDE, FS))).grow(6.0))): t.aside = true      # and there this line stays, or it would jump to and fro
	return not t.aside
static func above(m: Node3D, name_at: Vector2) -> Vector2: return name_at - Vector2(0, 46 if m.down else 22)      # the tip of its bubble
static func tag(m: Node3D, name_at: Vector2) -> Rect2:      # its name with the face
	var w := Kit.width(m.pname, 17, "bold") + 46.0; return Rect2(name_at - Vector2(w * 0.5, 18), Vector2(w, 24))
static func drowned(r: Rect2) -> bool: return Game.ui.hud.dial.get("down", []).any(func(q): return q.intersects(r)) or Game.ui.talk.busy() and Game.ui.talk.box().intersects(r)      # by the words in the middle while you are down

const FS := 17; const WIDE := 250.0      # of what it says
static func _size(l: PackedStringArray) -> Vector2:
	var w := 0.0; for s in l: w = maxf(w, Kit.width(s, FS, "bold"))
	return Vector2(w + 26.0, l.size() * Kit.leading(FS) + 10.0)
static func _over(b: Vector2) -> Vector2: return Vector2(-b.x * 0.5, -b.y - 9.0)

static func _even(t: String, w: float, fs: int) -> PackedStringArray:
	## In lines of about the same length. One word on a line of its own looks lost.
	var l := Kit.lines(t, w, fs, "bold"); var n := l.size(); if n < 2: return l
	var k := Kit.width(t, fs, "bold") / n
	while k < w: k += 14.0; var q := Kit.lines(t, minf(k, w), fs, "bold"); if q.size() == n: return q
	return l
static func bubble(c: CanvasItem, m: Node3D, p: Vector2, under := false) -> Rect2:
	## What it says, with the tip of the bubble at p: over its head, or under its card. Returns where that is. Beside the card it would be in the way of the compass and a boss.
	var t := MateTalk.of(m); if t.left <= 0.0 or t.text == "": return Rect2()
	var a := smoothstep(0.0, 0.1, t.age) * smoothstep(0.0, 0.25, t.left); var l := _even(t.text, WIDE, FS); var lead := Kit.leading(FS); var b := _size(l); var o := p + (Vector2(-34.0, 9.0) if under else _over(b)); var paper := Color(1, 1, 1, 0.96 * a); var ink := Color(Kit.INK, a)
	var tip := PackedVector2Array([p, p + Vector2(8, 11), p + Vector2(-8, 11)] if under else [p, p + Vector2(-8, -11), p + Vector2(8, -11)])
	Kit.box(c, Rect2(o, b).grow(2.5), Kit.q(Color(Kit.INK, 0.9 * a)), Color(0, 0, 0, 0), 0, 13); c.draw_colored_polygon(tip, paper); Kit.box(c, Rect2(o, b), Kit.q(paper), Color(0, 0, 0, 0), 0, 11)
	for i in l.size(): Kit.text(c, o + Vector2(b.x * 0.5, 5.0 + lead * 0.74 + i * lead), l[i], FS, ink, "bold", 1)
	return Rect2(o, b)

# ------------------------------------------------------------------ the page in the pause menu
static func draw(u: MenuUi, r: Rect2, k: float) -> void:
	var l := list(); Kit.plate(u, r, MateTalk.TINT, Color(Kit.PANEL, k)); face(u, r.position + Vector2(54, 40), 34.0, MateTalk.TINT, k); Kit.text(u, r.position + Vector2(84, 50), Loc.t("AI teammate"), 32, Color(1, 1, 1, k), "head", 0, r.size.x - 120)
	if l.is_empty(): _call(u, r, k)
	else: _have(u, r, k, l[0])

static func _call(u: MenuUi, r: Rect2, k: float) -> void:
	## Four kinds of the same robot. One click and it is there.
	var x := r.position.x + 36.0; var w := r.size.x - 72.0; var no := why_not(); var y := r.position.y + 82.0
	y += Kit.wrap(u, Vector2(x, y), no if no != "" else Loc.t("It fights beside you, listens to you and gets you up. It brings its own cola and never takes your loot."), w, 17, Color(Kit.SUN if no != "" else Color.WHITE, k), "bold"); y += 4.0
	var note := Loc.t("Monsters get a little tougher with it. A run it helped in does not go on the Pawaboard."); var nh := Kit.wrap_h(note, w, 14); var foot := r.end.y - 22.0 - nh; var g := 10.0; var h := minf((foot - y - 14.0 - g * 3.0) / 4.0, 92.0); var a := k * (1.0 if no == "" else 0.4)
	for i in ROLES.size():
		var id: String = ROLES.keys()[i]; var q: Array = ROLES[id]; var b := Rect2(x, y + i * (h + g), w, h); var lit := u.hot("role_" + id, b, _pick.bind(id)) if no == "" else 0.0; var c: Color = q[3]
		Kit.box(u, b, Kit.q(Color(Color("241a52").lerp(c.darkened(0.6), lit), a)), Kit.q(Color(c, a * (0.35 + 0.65 * lit))), 2, 12); var s := minf(h * 0.5, 36.0); var m := b.position + Vector2(40, h * 0.5)
		Kit.disc(u, m, s * 0.78, Color(Kit.INK, a)); u.draw_texture_rect(Icons.tex(q[2]), Rect2(m - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color(1, 1, 1, a))
		var d := Kit.lines(Loc.t(q[1]), w - 100.0, 15); var one := h < 62.0; var th := 22.0 + (1 if one else d.size()) * Kit.leading(15); var ty := b.position.y + (h - th) * 0.5
		Kit.text(u, Vector2(x + 80, ty + 18), Loc.t(q[0]), 21, Color(Color.WHITE.lerp(c, lit), a), "head", 0, w - 100.0)
		if one: Kit.text(u, Vector2(x + 80, ty + 38), Loc.t(q[1]), 14, Color(1, 1, 1, 0.8 * a), "body", 0, w - 100.0)
		else: for j in d.size(): Kit.text(u, Vector2(x + 80, ty + 40 + j * Kit.leading(15)), d[j], 15, Color(1, 1, 1, 0.8 * a))
	Kit.wrap(u, Vector2(x, foot + 12), note, w, 14, Color(Kit.SUN if Floors.endless() else Kit.DIM, k))

static func _pick(role: String) -> void:
	Game.settings.mate_known = true; Mates.I.call_in(role); Game.ui.close_all()

static func _have(u: MenuUi, r: Rect2, k: float, m: Node3D) -> void:
	## Who it is, what it is up to, and the way home.
	var x := r.position.x + 36.0; var w := r.size.x - 72.0; var y := r.position.y + 76.0; card(u, m, Rect2(x, y, w, CARD_H), false); y += CARD_H + 30.0
	var q: Array = ROLES.get(str(m.kit.get("role", m.role)).get_slice(" ", 0), ROLES.auto); u.draw_texture_rect(Icons.tex(q[2]), Rect2(x, y - 17, 26, 26), false, Color(1, 1, 1, k)); var nw := Kit.text(u, Vector2(x + 36, y + 4), Loc.t(q[0]), 21, Color(q[3], k), "head"); y += 32.0
	y += Kit.wrap(u, Vector2(x, y), Loc.t(q[1]), w, 16, Color(1, 1, 1, 0.85 * k)) + 12.0
	if Game.KEYS.has("comm"): y += Kit.wrap(u, Vector2(x, y), Loc.f("Hold {0} to tell it what to do.", [Game.key_name("comm")]), w, 16, Color(Kit.SUN, k), "bold") + 12.0
	u.big("matepow", Rect2(x, y, w, 48), Loc.t("See its powers"), func(): Game.ui.open_build(true); Game.ui.build.friend = m.pid, Kit.ICE); y += 62.0
	if Net.is_host: u.big("matebye", Rect2(x, y, w, 48), Loc.t("Send it home"), func(): Mates.I.dismiss(m); Game.ui.close_all(), Kit.RED); y += 62.0
	Kit.wrap(u, Vector2(x, y + 10), Loc.t("You can always call it back, also for another job.") if Net.is_host else Loc.f("Everybody can tell it what to do. Only {0} can send it home, because it is their room.", [Game.name_of(Net.host_id)]), w, 14, Color(Kit.DIM, k))

# ------------------------------------------------------------------ once
const LONELY := 240.0          # seconds alone before it says that you need not be
static func hint() -> void:
	## Once in a lifetime, for whoever plays alone and does not know.
	if Game.settings.mate_known or Net.online or Game.practice or Mates.I == null or Game.stats.time < LONELY and Game.stats.deaths < 1: return
	if not list().is_empty(): Game.settings.mate_known = true; return
	var p := Game.player; if Game.ui_open or p.down or Game.boss or p.fire_t < 6.0 or p.hurt_t < 6.0 or Mates.I.can_call() != "": return
	Game.settings.mate_known = true; Game.save_me(); Game.toast(Loc.t("All alone out here?"), MateTalk.TINT, "", Loc.f("Press {0} and choose AI teammate. It fights beside you and gets you up.", [Pad.label(Pad.MENU) if Pad.live() else "Tab"]))
