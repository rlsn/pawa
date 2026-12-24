class_name OverUi
extends Scr
## Full-screen moments: boss perks as punched tickets, and the finale.
var kind := ""; var choices: Array = []; var chosen := ""; var out := 0.0
var done: Callable
const PERK_ICON := {"cardio": "p_shoes", "legday": "p_jump", "vits": "heart", "fiber": "p_batt", "thick": "p_hard", "vamp": "steal", "luck": "p_crit", "insure": "bubble", "dash": "p_dash", "crit": "crit"}

static func icon(k: String) -> String: return PERK_ICON.get(k, "k_" + k)

func perks(c: Array) -> void: kind = "perks"; choices = c; chosen = ""; out = 0.0; show_up()
func victory() -> void: kind = "victory"; show_up()

func _choose(i: int) -> void:
	if kind != "perks" or chosen != "" or i >= choices.size() or age < 0.5: return
	chosen = choices[i]; Game.choose_perk(chosen)

func _unhandled_key_input(e: InputEvent) -> void:
	## The number keys also drink potions, so here they only point at a ticket. A permanent choice takes Enter or a click.
	if visible and kind == "perks" and e.pressed:
		if e.physical_keycode in [KEY_1, KEY_2, KEY_3]:
			if not e.echo and e.physical_keycode - KEY_1 < choices.size(): kb = true; _focus("p%d" % (e.physical_keycode - KEY_1))
			get_viewport().set_input_as_handled(); return
		if e.physical_keycode == KEY_SPACE: get_viewport().set_input_as_handled(); return
	super(e)

func _draw() -> void:
	hots.clear(); var S := size; var e := rise(0.0, 3.0); draw_rect(Rect2(Vector2.ZERO, S), Color(Kit.INK, 0.84 * e))
	if kind == "perks": _perks(S)
	else: _victory(S)

func _perks(S: Vector2) -> void:
	var cy := S.y * 0.5
	Kit.text(self, Vector2(S.x * 0.5, cy - 268), Loc.t("Choose a perk"), 60, Kit.SUN, "head", 1, S.x - 80, 10)
	Kit.text(self, Vector2(S.x * 0.5, cy - 228), Loc.t("Yours for good. Your friends are still fighting, so be quick.") if Net.online else Loc.t("Yours for good. Take your time."), 19, Color.WHITE, "bold", 1, S.x - 80, 5)
	if chosen == "": Kit.keys(self, Vector2(S.x * 0.5, minf(cy + 272, S.y - 26)), [["1", "2", "3", Loc.t("Pick")], ["Enter", Loc.t("Confirm")], ["LMB", Loc.t("Take it")]], rise(0.5), 1)
	if chosen != "": out += dt; if out > 0.55: done.call(); return
	var w := 300.0; var h := 392.0; var n := choices.size()
	for i in n:
		var k: String = choices[i]; var pk: Array = Game.PERKS[k]; var t := rise(0.12 + i * 0.1, 2.6); var col: Color = Kit.LINES[(Game.PERKS.keys().find(k)) % 5]
		var x := S.x * 0.5 + (i - (n - 1) * 0.5) * (w + 34); var hv := hot("p%d" % i, Rect2(x - w * 0.5, cy - h * 0.5 + 20, w, h), func(): _choose(i))
		var drop := (1.0 - t) * (S.y * 0.7); var a := 1.0
		if chosen != "": 
			if chosen == k: hv = 1.0; drop = -out * out * 900.0
			else: a = clampf(1.0 - out * 3.0, 0, 1)
		draw_set_transform(Vector2(x, cy + 20 + drop - hv * 14.0), (i - (n - 1) * 0.5) * 0.035 * (1.0 - hv) + (1.0 - t) * 0.3, Vector2.ONE * (1.0 + hv * 0.03))
		var r := Rect2(-w * 0.5, -h * 0.5, w, h)
		Kit.ticket(self, Rect2(r.position + Vector2(7, 9), r.size), Color(0, 0, 0, 0.45 * a), 170); Kit.ticket(self, r, Color(Color("f7f5ff").lerp(Color.WHITE, hv), a), 170)
		draw_rect(Rect2(r.position, Vector2(w, 158)), Color(col, a)); draw_circle(Vector2(0, r.position.y + 80), 56, Color(Kit.INK, 0.9 * a), true, -1, true); draw_texture_rect(Icons.tex(icon(k)), Rect2(-36, r.position.y + 44, 72, 72), false, Color(1, 1, 1, a))
		var nx := r.position.x + w - 0.0
		for q in range(int(r.position.x) + 22, int(nx) - 18, 15): draw_rect(Rect2(q, r.position.y + 169, 8, 2), Color(Kit.INK, 0.3 * a))
		Kit.text(self, Vector2(0, r.position.y + 218), Loc.t(pk[0]), 27, Color(Kit.INK, a), "head", 1, w - 36)
		var fs := 19; while fs > 15 and Kit.wrap_h(Loc.t(pk[1]), w - 48, fs, "bold") > 96.0: fs -= 1
		Kit.wrap(self, Vector2(0, r.position.y + 250), Loc.t(pk[1]), w - 48, fs, Color(Kit.INK, 0.8 * a), "bold", 1)
		if hover == "p%d" % i and chosen == "": draw_rect(r.grow(5), Kit.SUN, false, 5.0)
		if a > 0.9: Kit.key(self, Vector2(-14, r.end.y - 36), str(i + 1))
		draw_set_transform(Vector2.ZERO)

func _victory(S: Vector2) -> void:
	var c := S * 0.5; var s: Dictionary = Game.stats
	Kit.text(self, Vector2(c.x, c.y - 180), Loc.t("The world is yours again"), 76, Kit.SUN, "head", 1, S.x - 120, 12)
	if Game.asc > 0: Kit.text(self, Vector2(c.x, c.y - 262), Loc.f("Ascension {0}", [Game.asc]), 30, Asc.color(Game.asc), "head", 1, S.x - 120, 8)
	Kit.text(self, Vector2(c.x, c.y - 132), Loc.t("End of the line. The Algorithm recommends: a nap."), 21, Color.WHITE, "bold", 1, S.x - 120, 5)
	var w := minf(980.0, S.x - 160.0); var x0 := c.x - w * 0.5; var y := c.y - 50.0; var go := rise(0.4, 0.55)
	draw_line(Vector2(x0, y), Vector2(x0 + w, y), Color(1, 1, 1, 0.14), 12.0, true); draw_line(Vector2(x0, y), Vector2(x0 + w * go, y), Kit.HOT, 12.0, true)
	var nb := Geo.ARENAS.size() - 1.0
	for i in Geo.ARENAS.size():
		var x := x0 + w * i / nb; var on := go >= i / nb - 0.001; Kit.stop(self, Vector2(x, y), 14.0, Kit.SUN, 1.0 if on else 0.0)
		if on: draw_polyline(PackedVector2Array([Vector2(x - 6, y), Vector2(x - 1, y + 5), Vector2(x + 7, y - 6)]), Kit.INK, 3.5, true)
		Kit.text(self, Vector2(x, y + (42 if i % 2 == 0 else -26)), Loc.t(Geo.BOSS_NAME[Geo.ARENAS[i].boss]), 15, Color(1, 1, 1, 1.0 if on else 0.35), "bold", 1, w / nb * 1.9, 4)
	var cols := [["Monsters defeated", str(int(s.kills))], ["Deaths", str(int(s.deaths))], ["Minutes played", str(int(s.time / 60.0))], ["Biggest hit", str(int(s.best))]]
	for i in 4:
		var x := c.x + (i - 1.5) * 230.0; Kit.text(self, Vector2(x, c.y + 98), cols[i][1], 50, Color.WHITE, "num", 1, 210, 6); Kit.text(self, Vector2(x, c.y + 126), Loc.t(cols[i][0]), 16, Kit.DIM, "bold", 1, 210)
	big("keep", Rect2(c.x - 150, c.y + 176, 300, 58), Loc.t("Keep playing"), done)
