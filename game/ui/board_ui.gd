class_name BoardUi
extends Scr
## The Pawaboard: the thirty best runs of Ascension 10 on the left, and on the right who was in the chosen one and what they carried at the end.
const ROW := 58.0
var top: Array = []             # {id, wave, time, at, names, colors}, best first
var state := "wait"             # wait | ok | none
var pick := ""                  # the chosen run
var runs := {}                  # id -> all about it, as far as it has been asked for. Empty while it is on its way
var who := 0                    # whose build is open
var scroll := 0.0; var smax := 0.0; var reveal := false
var tip := {}

func open(id := "") -> void: show_up(); state = "wait"; top = []; runs = {}; scroll = 0.0; who = 0; pick = id; _load()
func close() -> void: visible = false
func _load() -> void:
	Board.I.list(func(d):
		if not d.get("top") is Array: state = "none"; return
		top = d.top.filter(func(e): return e is Dictionary and e.get("id") is String and e.get("names") is Array and e.get("colors") is Array); state = "ok"; reveal = true
		for e in top: for n in e.names: Game.ui.want_names(str(n))
		if not top.is_empty() and not top.any(func(e): return e.id == pick): pick = top[0].id
		if not top.is_empty(): _ask(pick))
func _ask(id: String) -> void:
	if runs.has(id) and not runs[id].has("error"): return
	runs[id] = {}; Board.I.entry(id, func(d):
		if not d.has("error") and not d.get("players") is Array: d = {"error": "net"}
		if not d.has("error"): d.players = d.players.map(Board.player)
		runs[id] = d)
func _choose(id: String) -> void: pick = id; who = 0; _ask(id)

static func span(sec: float) -> String: return Loc.f("{0} h {1} min", [int(sec / 3600.0), int(sec / 60.0) % 60]) if sec >= 3600.0 else Loc.f("{0} min", [int(sec / 60.0)])
static func day(ms: float) -> String: return Time.get_date_string_from_unix_time(int(ms / 1000.0))
static func called(n) -> String: return str(n) if str(n) != "" else Loc.t("Anonymous")

func _draw() -> void:
	hots.clear(); tip = {}; var S := size; var e := rise(0.0, 3.0); draw_rect(Rect2(Vector2.ZERO, S), Kit.INK); draw_rect(Rect2(0, S.y * 0.66, S.x, S.y * 0.34), Color("17122c"))
	var L := clampf(S.x * 0.38, 400.0, 600.0); var left := Rect2(32 - (1.0 - e) * 60.0, 104, L, S.y - 130); var right := Rect2(left.end.x + 22 + (1.0 - e) * 120.0, 104, S.x - 32 - L - 54, S.y - 130)
	var w := Kit.text(self, Vector2(34, 66), Loc.t("Pawaboard"), 44, Color.WHITE, "head"); var bt := Loc.t("Back"); var bx := S.x - 40.0 - Kit.width(bt, 17, "bold"); var bh := hot("back", Rect2(bx - 56, 30, S.x - bx + 40, 44), func(): Game.ui.close_board())
	Kit.text(self, Vector2(bx, 58), bt, 17, Color.WHITE.lerp(Kit.SUN, bh), "bold"); Kit.key(self, Vector2(bx - 48, 52), Pad.cap("Tab")); Kit.text(self, Vector2(34 + w + 30, 60), Loc.t("The 30 best endless runs. Wave after wave, one life."), 17, Kit.DIM, "bold", 0, bx - 100 - w - 64)
	Kit.box(self, left, Color(Kit.PANEL, 0.96), Color(0, 0, 0, 0), 0, 14); Kit.box(self, right, Color(Kit.PANEL, 0.96), Color(0, 0, 0, 0), 0, 14)
	if state != "ok" or top.is_empty():
		var t: Array = {"wait": [Loc.t("One moment..."), ""], "none": [Loc.t("The Pawaboard cannot be reached"), Loc.t("Check your connection, or try again in a moment.")], "ok": [Loc.t("Nobody is on it yet"), Loc.t("Choose Endless mode under Adventure. The first place is free.")]}[state]
		Kit.text(self, left.get_center(), t[0], 22, Color.WHITE, "head", 1, L - 50); Kit.wrap(self, left.get_center() + Vector2(0, 32), t[1], L - 80, 16, Kit.DIM, "body", 1)
		if state == "none": big("again", Rect2(left.get_center() + Vector2(-110, 80), Vector2(220, 50)), Loc.t("Try again"), func(): state = "wait"; _load())
		return
	_rows(left.grow_individual(-14, -14, -20, -14)); _run(right.grow_individual(-30, -22, -30, -20)); _tip(S)

func _rows(r: Rect2) -> void:
	var total := top.size() * ROW; smax = maxf(total - r.size.y, 0.0); scroll = clampf(scroll, 0.0, smax)
	if smax > 0.0: var bh := maxf(r.size.y * r.size.y / total, 34.0); Kit.box(self, Rect2(r.end.x + 7, r.position.y + scroll / smax * (r.size.y - bh), 5, bh), Color(1, 1, 1, 0.35), Color(0, 0, 0, 0), 0, 3)
	for i in top.size():
		var d: Dictionary = top[i]; var on: bool = pick == d.id; var y := i * ROW
		if (on and reveal or kb and hover == "run%d" % i) and (y < scroll or y + ROW > scroll + r.size.y): scroll = clampf(y - r.size.y * 0.5 + ROW * 0.5, 0.0, smax)
		var q := Rect2(r.position.x, r.position.y + y - scroll, r.size.x, ROW - 6); var a := clampf(1.0 + minf(q.position.y - r.position.y, r.end.y - q.end.y) / (ROW * 0.5), 0.0, 1.0); if a <= 0.0: continue
		var h := hot("run%d" % i, q, func(): _choose(d.id)); var own: bool = d.id in Board.mine.runs
		Kit.box(self, q, Kit.q(Color(Kit.VIO, 0.42 * a) if on else Color(1, 1, 1, (0.04 + 0.1 * h) * a)), Kit.q(Color(Kit.SUN, a) if own else Color(1, 1, 1, h * 0.8 * a)), 2, 10)
		var c := Color("ffd23f") if i == 0 else (Color("d5dcec") if i == 1 else (Color("e0965a") if i == 2 else Color(1, 1, 1, 0.12))); var m := q.position + Vector2(30, q.size.y * 0.5); draw_circle(m, 17, Color(c, c.a * a), true, -1, true); Kit.text(self, m + Vector2(0, 7), str(i + 1), 18, Color(Kit.INK if i < 3 else Color.WHITE, a), "num", 1)
		var ww := maxf(Kit.text(self, Vector2(q.end.x - 16, q.position.y + 25), Loc.f("Wave {0}", [int(Board.num(d, "wave"))]), 21, Color(Kit.SUN, a), "head", 2, 150), 90.0); Kit.text(self, Vector2(q.end.x - 16, q.position.y + 43), span(Board.num(d, "time")), 13, Color(Kit.DIM, a), "bold", 2, 150)
		var x := q.position.x + 60.0; var room := q.end.x - ww - 32.0 - x; var names: Array = d.names.map(called)
		Kit.text(self, Vector2(x, q.position.y + 24), ", ".join(names), 18, Color(1, 1, 1, a), "bold", 0, room)
		for k in mini(d.colors.size(), 6): draw_circle(Vector2(x + 6 + k * 16, q.position.y + 38), 5, Color(Game.HERO_COLORS[posmod(int(d.colors[k]) if d.colors[k] is float else 0, Game.HERO_COLORS.size())], a), true, -1, true)
		Kit.text(self, Vector2(x + 12 + mini(names.size(), 6) * 16, q.position.y + 43), (Loc.t("Your run") + "   " if own else "") + day(Board.num(d, "at")), 13, Color(Kit.SUN if own else Kit.DIM, a), "bold", 0, room - 100)
	reveal = false

func _run(r: Rect2) -> void:
	var d: Dictionary = runs.get(pick, {})
	if d.is_empty() or d.has("error"):
		Kit.text(self, r.get_center(), Loc.t("One moment...") if d.is_empty() else (Loc.t("This run is no longer on the Pawaboard.") if d.error == "gone" else Loc.t("The Pawaboard cannot be reached")), 20, Kit.DIM, "bold", 1, r.size.x)
		if d.has("error") and d.error != "gone": big("retry", Rect2(r.get_center() + Vector2(-110, 30), Vector2(220, 50)), Loc.t("Try again"), func(): _ask(pick))
		return
	if d.players.is_empty(): return
	who = clampi(who, 0, d.players.size() - 1); var p: Dictionary = d.players[who]; var col: Color = Game.HERO_COLORS[p.color]; var y := r.position.y; var from := int(Board.num(d, "from"))
	var place := 0; for i in top.size(): if top[i].id == pick: place = i + 1
	var ww := Kit.text(self, Vector2(r.position.x, y + 34), Loc.f("Wave {0}", [int(Board.num(d, "wave"))]), 38, Kit.SUN, "head", 0, r.size.x * 0.5)
	var bits := [span(Board.num(d, "time")), day(Board.num(d, "at")), "v" + str(d.get("v", ""))]; if place: bits.push_front(Loc.f("Number {0}", [place])); if from > 1: bits.append(Loc.t("came by the lift") if from == Board.LATEST else Loc.f("began at wave {0}", [from]))
	Kit.text(self, Vector2(r.position.x + ww + 22, y + 32), "   ".join(bits), 15, Kit.DIM, "bold", 0, r.size.x - ww - 22); y += 54.0
	var n: int = d.players.size(); var pw := minf((r.size.x - 8.0 * (n - 1)) / n, 220.0)      # who was there. Alone it is just a name
	if n > 1: for i in n: pill("who%d" % i, Rect2(r.position.x + i * (pw + 8), y, pw, 36), called(d.players[i].name), i == who, func(): who = i, Game.HERO_COLORS[d.players[i].color]); 
	else: draw_circle(Vector2(r.position.x + 9, y + 17), 9, col, true, -1, true); Kit.text(self, Vector2(r.position.x + 28, y + 25), called(p.name), 24, Color.WHITE, "head", 0, r.size.x - 28)
	y += 50.0
	var facts := [["Monsters defeated", Kit.num(p.kills)], ["Biggest hit", Kit.num(p.best)], ["Hearts", str(p.hearts)], ["Perks", str(p.perks.size())]]
	for i in 4: var fw := r.size.x / 4.0; Kit.text(self, Vector2(r.position.x + i * fw, y + 22), facts[i][1], 24, Color.WHITE, "num", 0, fw - 12); Kit.text(self, Vector2(r.position.x + i * fw, y + 42), Loc.t(facts[i][0]), 13, Kit.DIM, "bold", 0, fw - 12)
	y += 60.0
	var g := 54.0; var rows := func(k: int, cell: float) -> int: return ceili(k / float(maxi(int(r.size.x / cell), 1)))      # tiles as big as there is room for all of it
	while g > 20.0:
		var need := 30.0 if not p.perks.is_empty() else 0.0; need += rows.call(p.perks.size(), g * 0.8) * g * 0.8
		for q in p.powers: need += 62.0 + rows.call(maxi(q.slots.size() + BuildUi.gift_tiles(q.pot).size(), 1), g) * g + 12.0
		if y + need <= r.end.y: break
		g -= 2.0
	var per := maxi(int(r.size.x / g), 1); var u := g - 6.0
	for i in p.powers.size():
		var pot: Dictionary = p.powers[i].pot; var rc: Color = Mods.RARITY_COLOR[pot.rar]; var q := Rect2(r.position.x, y, 48, 48); if Pad.live(): hot("pot%d" % i, q)
		var on := q.has_point(mouse); Kit.box(self, q, Color("241a52"), Kit.q(rc.lerp(Color.WHITE, 0.7 if on else 0.0)), 2, 11); draw_texture_rect(Icons.tex(Icons.pot(pot)), q.grow(-6), false); if pot.get("shuffle", false): Kit.mixed(self, Vector2(q.end.x - 3, q.position.y + 3))
		if on: tip = {"title": Loc.pot(pot.name), "icon": Icons.pot(pot), "col": rc, "tags": [[Loc.t(Mods.RARITY_NAME[pot.rar]), rc], [Loc.t("Potential"), Kit.VIO]], "text": _pot_text(pot), "at": q}
		Kit.key(self, q.position + Vector2(-9, 4), "LMB" if i == 0 else "RMB"); Kit.text(self, Vector2(q.end.x + 14, y + 21), Loc.pot(pot.name), 20, rc.lightened(0.15), "head", 0, r.size.x - 80)
		Kit.stats(self, Vector2(q.end.x + 14, y + 43), BuildUi.attrs(pot, p.powers[i].rech) + [["regen", Kit.num(pot.regen), Color.WHITE], ["speed", "×%.2f" % pot.speed, Color.WHITE]], r.size.x - 80, 15); y += 60.0
		var sl: Array = p.powers[i].slots; var gf := BuildUi.gift_tiles(pot); var f := gf.size()
		for k in f:
			var t := Rect2(r.position.x + (k % per) * g, y + int(k / float(per)) * g, u, u); if Pad.live(): hot("gift%d_%d" % [i, k], t)
			var o: bool = t.has_point(mouse); Kit.gift(self, t, gf[k], 1.0 if o else 0.0); if not o: continue
			var rest: Array = gf[k][2] if gf[k][0] == "" else [gf[k]]; var m := Mods.get_mod(rest[0][0])
			tip = {"title": Loc.t(m.name) if rest.size() == 1 else Loc.t("Always casts"), "icon": rest[0][0] if rest.size() == 1 else "a_always", "col": Kit.SUN, "tags": [[Loc.t("Always casts"), Kit.SUN]], "text": Loc.t(m.desc) + "\n" + BuildUi.gift_note(rest[0][0]) if rest.size() == 1 else ", ".join(rest.map(func(z): return BuildUi._bonus([Mods.get_mod(z[0]).name, z[1]]))), "at": t}
		for k in sl.size():
			var c := k + f; var t := Rect2(r.position.x + (c % per) * g, y + int(c / float(per)) * g, u, u); if Pad.live() and sl[k] != "": hot("slot%d_%d" % [i, k], t)
			var o: bool = sl[k] != "" and t.has_point(mouse); Kit.tile(self, t, sl[k], 1.0 if o else 0.0, 1.0, p.perks.has("buffet")); var word: String = p.powers[i].grow.get(Mods.base(sl[k]), Mods.base(sl[k])); if sl[k] != "": Kit.grown(self, t, word)
			if o: var m := Mods.get_mod(word); tip = {"title": Loc.t(m.name), "icon": sl[k], "col": Mods.RARITY_COLOR[m.rar], "tags": [[Loc.t(Mods.RARITY_NAME[m.rar]), Mods.RARITY_COLOR[m.rar]], [Loc.t(Mods.TYPE_NAME[m.type]), Mods.TYPE_COLOR[m.type]]], "text": Loc.t(m.desc) + ("\n" + Loc.f("Built in: {0}", [", ".join(m.own_ids.map(func(z): return Loc.t(Mods.get_mod(z).name)))]) if m.get("own_ids", []) else ""), "at": t}
		y += rows.call(maxi(sl.size() + f, 1), g) * g + 14.0
	if p.powers.is_empty(): Kit.text(self, Vector2(r.position.x, y + 20), Loc.t("Nothing to see yet."), 16, Kit.DIM, "bold"); y += 34.0
	if p.perks.is_empty(): return
	Kit.text(self, Vector2(r.position.x, y + 16), Loc.t("Perks"), 17, Kit.SUN, "head"); y += 28.0; g *= 0.8; per = maxi(int(r.size.x / g), 1); u = g - 5.0
	for k in p.perks.size():
		var t := Rect2(r.position.x + (k % per) * g, y + int(k / float(per)) * g, u, u); if Pad.live(): hot("perk%d" % k, t)
		var o := t.has_point(mouse); Kit.box(self, t, Color("241a52"), Color(OverUi.tint(p.perks[k]), 1.0 if o else 0.6), 2, 9); draw_texture_rect(Icons.tex(OverUi.icon(p.perks[k])), t.grow(-u * 0.16), false)
		if o: var c := OverUi.card(p.perks[k]); tip = {"title": c[0], "icon": OverUi.icon(p.perks[k]), "col": OverUi.tint(p.perks[k]), "tags": [[OverUi.label(p.perks[k]), OverUi.tint(p.perks[k])]], "text": c[1], "at": t}

static func _pot_text(p: Dictionary) -> String:
	var l := BuildUi.POT_ROWS.map(func(q): return Loc.t(q[0]) + " " + BuildUi.pot_word(q, p[q[1]]))
	var al: Array = ([p.always] if p.always != "" else []) + p.also.map(func(k): return str(k).trim_prefix("always:")); al = al.filter(func(k): return not Mods.get_mod(k).is_empty())
	return "   ".join(l) + ("\n" + Loc.f("Every cast comes with {0}, free of mana and without a slot.", [", ".join(al.map(func(k): return Loc.t(Mods.get_mod(k).name)))]) if not al.is_empty() else "") + ("\n" + Loc.t(p.affix.t) if p.affix.has("t") else "")

func _tip(S: Vector2) -> void:
	if tip.is_empty(): return
	var w := 380.0; var h := 100.0 + Kit.wrap_h(tip.text, w - 40, 16) ; var o := Vector2(clampf(tip.at.get_center().x - w * 0.5, 10, S.x - w - 10), tip.at.end.y + 10); if o.y + h > S.y - 8: o.y = maxf(tip.at.position.y - h - 10, 8)
	Kit.box(self, Rect2(o + Vector2(5, 7), Vector2(w, h)), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0), 0, 12); Kit.box(self, Rect2(o, Vector2(w, h)), Color("1b1633"), Kit.q(tip.col), 2, 12); draw_texture_rect(Icons.tex(tip.icon), Rect2(o + Vector2(16, 14), Vector2(42, 42)), false)
	Kit.text(self, o + Vector2(70, 34), tip.title, 21, Color.WHITE, "head", 0, w - 86); var x := o.x + 70; for t in tip.tags: x += Kit.text(self, Vector2(x, o.y + 54), t[0], 13, t[1].lightened(0.3), "bold", 0, 200) + 14
	Kit.wrap(self, o + Vector2(20, 88), tip.text, w - 40, 16, Color.WHITE)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]: scroll = clampf(scroll + (76 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -76), 0.0, smax); accept_event(); return
	super(e)
func _unhandled_key_input(e: InputEvent) -> void:
	if visible and e.pressed and not e.echo and e.physical_keycode in [KEY_ESCAPE, KEY_TAB]: get_viewport().set_input_as_handled(); Game.ui.close_board(); return
	super(e)
