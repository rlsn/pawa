class_name OverUi
extends Scr
## Full-screen moments: boss perks as punched tickets, and the finale.
var kind := ""; var choices: Array = []; var chosen := ""; var out := 0.0
var done: Callable
const PERK_ICON := {"cardio": "p_shoes", "legday": "p_jump", "vits": "heart", "fiber": "p_batt", "thick": "p_hard", "vamp": "steal", "luck": "p_crit", "insure": "bubble", "dash": "p_dash", "crit": "crit"}

static func icon(k: String) -> String:
	if k.begins_with("merge:"): return k.get_slice(":", 1)
	if k.begins_with("core:"): return Icons.pot(Game.powers[int(k.get_slice(":", 1))].pot)
	if k == "idea": return "omg"
	return _perk_icon(k)
static func lesson(what: String) -> String:
	## What a potential learns, see Mods.learn.
	var a := what.get_slice(":", 1)
	match what.get_slice(":", 0):
		"slot": return Loc.t("One more slot, for good.")
		"cast": return Loc.t("Every cast plays one more module.")
		"always": var m := Mods.get_mod(a); return Loc.f("Every cast comes with {0}, free of mana and without a slot.", [Loc.t(m.name)]) + "\n" + Loc.t(m.desc)
		"affix": return Loc.t(Mods.AFFIX.filter(func(q): return q.k == a)[0].t)
	return Loc.t("More mana, more regeneration, shorter waits.")
static func card(k: String) -> Array:
	## [name, what it does] of a ticket.
	if k.begins_with("merge:"):
		var a := Mods.get_mod(k.get_slice(":", 1)); var b := Mods.get_mod(k.get_slice(":", 2))
		if Mods.is_shot(b): return [Loc.f("{0} + {1}", [Loc.t(a.name), Loc.t(b.name)]), Loc.f("Every {0} carries a {1} from now on. It comes out where the first one hits, with the same modifiers and {3}% of its damage. It needs no slot and costs {2} mana.", [Loc.t(a.name), Loc.t(b.name), str(int(b.mana * Mods.OWN_MANA)), str(roundi(Mods.CARGO * 100))]) + "\n" + Loc.t(b.desc)]
		return [Loc.f("{0} + {1}", [Loc.t(a.name), Loc.t(b.name)]), Loc.f("Built into every {0} you have, now and later. It needs no slot and costs {1} mana, half of the usual.", [Loc.t(a.name), str(int(b.mana * Mods.OWN_MANA))]) + "\n" + Loc.t(b.desc)]
	if k.begins_with("core:"):
		var right := k.get_slice(":", 1) == "1"; var what := k.get_slice(":", 2); var p: Dictionary = Game.powers[int(right)].pot; var q := p.duplicate(true)
		if not what in ["", "core", "mana"]: return [Loc.pot(p.name), Loc.t("For the potential in your right hand." if right else "For the potential in your left hand.") + "\n" + lesson(k.substr(7)) + ("\n" + Loc.t("Twice, on this floor.") if Floors.pays("core") else "")]
		for i in 2 if Floors.pays("core") else 1: Mods.charge(q)
		return [Loc.f("{0} +{1}", [Loc.pot(p.name), q.up]), Loc.t("A stronger potential in your right hand." if right else "A stronger potential in your left hand.") + "\n" + Loc.f("Mana {0} to {1}, regeneration {2} to {3}, and shorter waits.", [p.mana, q.mana, p.regen, q.regen])]
	if k == "idea": return [Loc.t("Your Own Idea"), Loc.t("Pick any module from your bag and build it into one of your shots. You can do it whenever you like. It is for good.")]
	return [Loc.t(Game.PERKS[k][0]), Loc.t(Game.PERKS[k][1])]
static func _perk_icon(k: String) -> String: return PERK_ICON.get(k, "k_" + k)

func perks(c: Array) -> void: kind = "perks"; choices = c; chosen = ""; out = 0.0; show_up()
func victory() -> void: kind = "victory"; show_up()
func lift() -> void: kind = "doors"; doors = Game.doors(); chosen = ""; out = 0.0; show_up()
var doors: Array = []

func _choose(i: int) -> void:
	if kind == "doors": _take(i); return
	if kind != "perks" or chosen != "" or i >= choices.size() or age < 0.5: return
	chosen = choices[i]; Game.choose_perk(chosen)

func _unhandled_key_input(e: InputEvent) -> void:
	## The number keys also drink potions, so here they only point at a ticket. A permanent choice takes Enter or a click.
	if visible and kind in ["perks", "doors"] and e.pressed:
		if e.physical_keycode in [KEY_1, KEY_2, KEY_3, KEY_4]:
			if not e.echo and e.physical_keycode - KEY_1 < (choices if kind == "perks" else doors).size(): kb = true; _focus("p%d" % (e.physical_keycode - KEY_1))
			get_viewport().set_input_as_handled(); return
		if e.physical_keycode == KEY_SPACE: get_viewport().set_input_as_handled(); return
	super(e)

func _draw() -> void:
	hots.clear(); var S := size; var e := rise(0.0, 3.0); draw_rect(Rect2(Vector2.ZERO, S), Color(Kit.INK, 0.84 * e))
	if kind == "perks": _perks(S)
	elif kind == "doors": _doors(S)
	else: _victory(S)

func _perks(S: Vector2) -> void:
	var cy := S.y * 0.5
	Kit.text(self, Vector2(S.x * 0.5, cy - 268), Loc.t("Choose a perk") if choices.all(func(q): return Game.PERKS.has(q)) else Loc.t("Choose one"), 60, Kit.SUN, "head", 1, S.x - 80, 10)
	Kit.text(self, Vector2(S.x * 0.5, cy - 228), Loc.t("Yours for good. Nothing can hurt you while you choose.") if Net.online else Loc.t("Yours for good. Take your time."), 19, Color.WHITE, "bold", 1, S.x - 80, 5)
	if chosen == "": Kit.keys(self, Vector2(S.x * 0.5, minf(cy + 272, S.y - 26)), [["1", "2", "3"].slice(0, choices.size()) + (["4"] if choices.size() > 3 else []) + [Loc.t("Pick")], ["Enter", Loc.t("Confirm")], ["LMB", Loc.t("Take it")]], rise(0.5), 1)
	if chosen != "": out += dt; if out > 0.55: done.call(); return
	var w := 300.0 if choices.size() < 4 else minf(300.0, (S.x - 60.0) / 4.0 - 24.0); var h := 392.0; var n := choices.size()
	for i in n:
		var k: String = choices[i]; var pk: Array = card(k); var t := rise(0.12 + i * 0.1, 2.6); var merge := k.begins_with("merge:"); var col: Color = Kit.LINES[(Game.PERKS.keys().find(k)) % 5] if Game.PERKS.has(k) else (Mods.RARITY_COLOR[Mods.get_mod(k.get_slice(":", 2)).rar] if merge else (Kit.MINT if k == "idea" else Kit.VIO))
		var x := S.x * 0.5 + (i - (n - 1) * 0.5) * (w + (34 if n < 4 else 22)); var hv := hot("p%d" % i, Rect2(x - w * 0.5, cy - h * 0.5 + 20, w, h), func(): _choose(i))
		var drop := (1.0 - t) * (S.y * 0.7); var a := 1.0
		if chosen != "": 
			if chosen == k: hv = 1.0; drop = -out * out * 900.0
			else: a = clampf(1.0 - out * 3.0, 0, 1)
		draw_set_transform(Vector2(x, cy + 20 + drop - hv * 14.0), (i - (n - 1) * 0.5) * 0.035 * (1.0 - hv) + (1.0 - t) * 0.3, Vector2.ONE * (1.0 + hv * 0.03))
		var r := Rect2(-w * 0.5, -h * 0.5, w, h)
		Kit.ticket(self, Rect2(r.position + Vector2(7, 9), r.size), Color(0, 0, 0, 0.45 * a), 170); Kit.ticket(self, r, Color(Color("f7f5ff").lerp(Color.WHITE, hv), a), 170)
		draw_rect(Rect2(r.position, Vector2(w, 158)), Color(col, a)); draw_circle(Vector2(0, r.position.y + 80), 56, Color(Kit.INK, 0.9 * a), true, -1, true); draw_texture_rect(Icons.tex(icon(k)), Rect2(-36, r.position.y + 44, 72, 72), false, Color(1, 1, 1, a))
		if merge: draw_circle(Vector2(46, r.position.y + 122), 27, Color(Kit.INK, a), true, -1, true); draw_circle(Vector2(46, r.position.y + 122), 24, Color(Color("2a2050"), a), true, -1, true); draw_texture_rect(Icons.tex(k.get_slice(":", 2)), Rect2(28, r.position.y + 104, 36, 36), false, Color(1, 1, 1, a)); draw_circle(Vector2(-46, r.position.y + 122), 15, Color(Kit.SUN, a), true, -1, true); Kit.text(self, Vector2(-46, r.position.y + 131), "+", 26, Color(Kit.INK, a), "num", 1)
		var kd := Loc.t("Merger") if merge or k == "idea" else (Loc.t("Potential") if k.begins_with("core:") else Loc.t("Perk")); Kit.text(self, Vector2(0, r.position.y + 192), kd, 13, Color(Kit.INK, 0.55 * a), "bold", 1)
		var nx := r.position.x + w - 0.0
		for q in range(int(r.position.x) + 22, int(nx) - 18, 15): draw_rect(Rect2(q, r.position.y + 169, 8, 2), Color(Kit.INK, 0.3 * a))
		Kit.text(self, Vector2(0, r.position.y + 218), pk[0], 27 if Kit.width(pk[0], 27, "head") < w - 36 else 21, Color(Kit.INK, a), "head", 1, w - 28)
		var fs := 19; while fs > 13 and Kit.wrap_h(pk[1], w - 44, fs, "bold") > 100.0: fs -= 1
		Kit.wrap(self, Vector2(0, r.position.y + 248), pk[1], w - 44, fs, Color(Kit.INK, 0.8 * a), "bold", 1)
		if hover == "p%d" % i and chosen == "": draw_rect(r.grow(5), Kit.SUN, false, 5.0)
		if a > 0.9: Kit.key(self, Vector2(-14, r.end.y - 36), str(i + 1))
		draw_set_transform(Vector2.ZERO)

func _victory(S: Vector2) -> void:
	var c := S * 0.5; var s: Dictionary = Game.stats
	Kit.text(self, Vector2(c.x, c.y - 180), Loc.t("The world is yours again") if Floors.n <= 1 else Loc.f("Floor {0} is yours", [Floors.n]), 76, Kit.SUN, "head", 1, S.x - 120, 12)
	if Game.asc > 0: Kit.text(self, Vector2(c.x, c.y - 262), Loc.f("Ascension {0}", [Game.asc]), 30, Asc.color(Game.asc), "head", 1, S.x - 120, 8)
	Kit.text(self, Vector2(c.x, c.y - 132), Loc.t("The Algorithm fell through the ceiling. There is a lift now, and it goes up."), 21, Color.WHITE, "bold", 1, S.x - 120, 5)
	var w := minf(980.0, S.x - 160.0); var x0 := c.x - w * 0.5; var y := c.y - 50.0; var go := rise(0.4, 0.55)
	draw_line(Vector2(x0, y), Vector2(x0 + w, y), Color(1, 1, 1, 0.14), 12.0, true); draw_line(Vector2(x0, y), Vector2(x0 + w * go, y), Kit.HOT, 12.0, true)
	var nb := Geo.ARENAS.size() - 1.0
	for i in Geo.ARENAS.size():
		var x := x0 + w * i / nb; var on: bool = go >= i / nb - 0.001 and Game.bosses_down.has(Geo.ARENAS[i].boss); Kit.stop(self, Vector2(x, y), 14.0, Kit.SUN, 1.0 if on else 0.0)
		if on: draw_polyline(PackedVector2Array([Vector2(x - 6, y), Vector2(x - 1, y + 5), Vector2(x + 7, y - 6)]), Kit.INK, 3.5, true)
		Kit.text(self, Vector2(x, y + (42 if i % 2 == 0 else -26)), Loc.t(Geo.BOSS_NAME[Geo.ARENAS[i].boss]), 15, Color(1, 1, 1, 1.0 if on else 0.35), "bold", 1, w / nb * 1.9, 4)
	var cols := [["Monsters defeated", str(int(s.kills))], ["Deaths", str(int(s.deaths))], ["Minutes played", str(int(s.time / 60.0))], ["Biggest hit", Kit.num(s.best)]]
	for i in 4:
		var x := c.x + (i - 1.5) * 230.0; Kit.text(self, Vector2(x, c.y + 98), cols[i][1], 50, Color.WHITE, "num", 1, 210, 6); Kit.text(self, Vector2(x, c.y + 126), Loc.t(cols[i][0]), 16, Kit.DIM, "bold", 1, 210)
	big("keep", Rect2(c.x - 320, c.y + 176, 300, 58), Loc.t("Stay here for now"), done, Color("8f8aa8"))
	big("lift", Rect2(c.x + 20, c.y + 176, 300, 58), Loc.t("Take the lift"), func(): lift())
	Kit.text(self, Vector2(c.x, c.y + 262), Loc.t("You keep everything. The lift waits where THE ALGORITHM stood."), 16, Kit.DIM, "bold", 1, S.x - 120, 4)

func _take(i: int) -> void:
	if chosen != "" or age < 0.5 or i >= doors.size() or not Net.is_host: Sfx.play("deny", -6.0); return
	chosen = str(i); out = 0.0; Sfx.play("pickup_rare", -2.0)

func _doors(S: Vector2) -> void:
	## Where the lift goes. Everything that makes a floor harder is on its ticket, with what it pays.
	var cy := S.y * 0.5; var most: int = doors.map(func(d): return d.rules.size()).max(); var h := minf(S.y - 230.0, 240.0 + most * 80.0); var top := cy - h * 0.5 + 16.0
	Kit.text(self, Vector2(S.x * 0.5, top - 62), Loc.t("Where to?"), 54, Kit.SUN, "head", 1, S.x - 80, 10)
	Kit.text(self, Vector2(S.x * 0.5, top - 28), Loc.t("Everybody comes along and keeps everything. The monsters are new.") if Net.is_host else Loc.f("{0} chooses, because it is their room.", [Game.name_of(Net.host_id)]), 18, Color.WHITE, "bold", 1, S.x - 80, 5)
	if chosen != "":
		out += dt; if out > 0.5: Game.take_door(doors[int(chosen)]); return
	var w := clampf((S.x - 120.0) / 3.0 - 24.0, 250.0, 370.0); var n := doors.size()
	for i in n:
		var d: Dictionary = doors[i]; var t := rise(0.08 + i * 0.09, 2.8); var x := S.x * 0.5 + (i - (n - 1) * 0.5) * (w + 24) - w * 0.5; var hv := hot("p%d" % i, Rect2(x, top, w, h), func(): _take(i)); var fast: bool = d.f > Floors.n + 1
		var a := t if chosen == "" or chosen == str(i) else clampf(1.0 - out * 4.0, 0.0, 1.0); var r := Rect2(x, top - hv * 8.0 + (1.0 - t) * 60.0 - (out * out * 1200.0 if chosen == str(i) else 0.0), w, h); var col: Color = Kit.HOT if fast else Kit.LINES[(d.f + i) % 5]
		Kit.ticket(self, Rect2(r.position + Vector2(6, 9), r.size), Color(0, 0, 0, 0.45 * a), 84); Kit.ticket(self, r, Color(Color("f7f5ff").lerp(Color.WHITE, hv), a), 84); draw_rect(Rect2(r.position, Vector2(w, 74)), Color(col, a))
		Kit.text(self, r.position + Vector2(20, 47), Loc.f("Floor {0}", [d.f]), 34, Color(Kit.INK, a), "head", 0, w - 130); if fast: Kit.text(self, Vector2(r.end.x - 18, r.position.y + 45), Loc.t("Express"), 19, Color(Kit.INK, a), "head", 2, 110)
		var y := r.position.y + 106.0; var room := (r.end.y - 128.0 - y) / maxf(d.rules.size(), 1.0); var fs := 15 if room > 66.0 else 13
		for q in d.rules:
			var u: Array = Floors.RULES[q]; Kit.box(self, Rect2(r.position.x + 16, y, 34, 34), Color(Kit.INK, 0.92 * a), Color(0, 0, 0, 0), 0, 9); draw_texture_rect(Icons.tex(u[2]), Rect2(r.position.x + 20, y + 4, 26, 26), false, Color(1, 1, 1, a))
			Kit.text(self, Vector2(r.position.x + 60, y + 13), Loc.t(u[0]), 17, Color(Kit.INK, a), "head", 0, w - 76); Kit.wrap(self, Vector2(r.position.x + 60, y + 32), Loc.t(u[1]), w - 76, fs, Color(Kit.INK, 0.78 * a), "body"); y += minf(room, 84.0)
		var g: Array = Floors.GIFTS[d.gift]; var gy := r.end.y - 122.0; Kit.box(self, Rect2(r.position.x + 12, gy, w - 24, 62), Color(Kit.SUN, 0.55 * a), Color(0, 0, 0, 0), 0, 10); draw_texture_rect(Icons.tex(g[2]), Rect2(r.position.x + 20, gy + 8, 28, 28), false, Color(1, 1, 1, a))
		Kit.text(self, Vector2(r.position.x + 58, gy + 20), Loc.t(g[0]), 16, Color(Kit.INK, a), "head", 0, w - 76); var gs := 13; Kit.wrap(self, Vector2(r.position.x + 58, gy + 38), Loc.t(g[1]), w - 76, gs, Color(Kit.INK, 0.85 * a), "bold")
		var m := Floors.tougher(d.f); Kit.text(self, Vector2(r.position.x + w * 0.5, r.end.y - 34), Loc.f("Health × {0}   Damage × {1}", ["%.1f" % m[0], "%.1f" % m[1]]), 15, Color(Kit.INK, a), "bold", 1, w - 24)
		Kit.text(self, Vector2(r.position.x + w * 0.5, r.end.y - 14), Loc.f("Levels {0} to {1}, new modules arrive at +{2}", [Floors.base(d.f) + 1, Floors.base(d.f) + Floors.STEP + 1, d.f - 1]), 13, Color(Kit.INK, 0.6 * a), "body", 1, w - 24)
		if hover == "p%d" % i and chosen == "": draw_rect(r.grow(5), Kit.SUN, false, 5.0)
	var nm := Floors.next_mark(doors[0].f); Kit.text(self, Vector2(S.x * 0.5, r_end(top, h) + 26), Loc.f("Further up, floor {0}: {1}", [nm[0], Loc.t(nm[1])]) + "      " + Loc.f("Your record: floor {0}", [Game.record]), 15, Kit.DIM, "bold", 1, S.x - 60, 4)
	big("stay", Rect2(S.x * 0.5 - 110, r_end(top, h) + 40, 220, 44), Loc.t("Not yet"), done, Color("8f8aa8"))
static func r_end(top: float, h: float) -> float: return top + h
