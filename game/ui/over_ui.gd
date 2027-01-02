class_name OverUi
extends Scr
## Full-screen moments: boss perks as punched tickets, and the finale.
var kind := ""; var choices: Array = []; var chosen := ""; var out := 0.0
var done: Callable
const PERK_ICON := {"cardio": "p_shoes", "legday": "p_jump", "vits": "heart", "fiber": "p_batt", "thick": "p_hard", "vamp": "steal", "luck": "p_crit", "insure": "bubble", "dash": "p_dash", "crit": "crit"}

## Every kind of ticket: what it is called, and its colour.
const KIND := {"attack": ["Attack perk", Kit.HOT], "defence": ["Defence perk", Color("a9b8cc")], "move": ["Movement perk", Kit.ICE], "supply": ["Supply perk", Kit.SUN], "team": ["Team perk", Team.C],
	"core": ["Potential", Kit.VIO], "merge": ["Merger", Color("ff8a3d")]}
static func kind_of(k: String) -> String:
	return "merge" if k == "idea" or k.begins_with("merge:") else ("core" if k.begins_with("core:") else Game.perk_kind(k))
static func tint(k: String) -> Color: return KIND[kind_of(k)][1]
static func label(k: String) -> String: return Loc.t(KIND[kind_of(k)][0])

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
		"cast": return Loc.t("Every cast plays one more group.")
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
		if not what in ["", "core", "mana"]: return _core(right, k.substr(7), p.name, 0, [], Floors.pays("core"))
		for i in 2 if Floors.pays("core") else 1: Mods.charge(q)
		return _core(right, "mana", p.name, q.up, [p.mana, q.mana, p.regen, q.regen], false)
	if k == "idea": return [Loc.t("Your Own Idea"), Loc.t("Pick any module from your bag and build it into one of your shots. You can do it whenever you like. It is for good.")]
	return [Loc.t(Game.PERKS[k][0]), Loc.t(Game.PERKS[k][1])]
static func _core(right: bool, what: String, name: String, up: int, v: Array, twice: bool) -> Array:
	if what != "mana": return [Loc.pot(name), Loc.t("For the potential in your right hand." if right else "For the potential in your left hand.") + "\n" + lesson(what) + ("\n" + Loc.t("Twice, because of the Power Contract.") if twice else "")]
	return [Loc.f("{0} +{1}", [Loc.pot(name), up]), Loc.t("A stronger potential in your right hand." if right else "A stronger potential in your left hand.") + "\n" + Loc.f("Mana {0} to {1}, regeneration {2} to {3}, and shorter waits.", v)]

# ---- a choice that was no perk, once you have made it: see Game.picks. Wherever perks are shown it lies between them
const LEARNT := {"mana": "a_mana", "slot": "a_cap", "cast": "a_casts", "affix": "a_affix"}
static func pics(r: Dictionary) -> Array:
	## What is on its card: what was changed, and what it got.
	var k: String = r.get("m", r.k)
	if k == "idea": return ["omg", ""]
	if k.begins_with("merge:"): return [k.get_slice(":", 1), k.get_slice(":", 2)]
	return [Icons.pot({"name": r.n, "rar": r.rar}) if r.has("n") else "pot", LEARNT.get(k.get_slice(":", 2), k.get_slice(":", 3))]
static func told(r: Dictionary) -> Array:
	## [name, what it did], as on the ticket back then, and what has become of it since.
	if not r.k.begins_with("core:"): return card(r.get("m", r.k))
	var right: bool = r.k.get_slice(":", 1) == "1"; var what: String = r.k.substr(7)
	if not r.has("n"): return [Loc.t("Potential"), Loc.t("For the potential in your right hand." if right else "For the potential in your left hand.") + "\n" + lesson(what) + "\n" + Loc.t("An older version saved this game. It did not note which potential this was.")]
	var c := _core(right, what, r.n, r.up, r.v, r.x2); var at := Game.whereabouts(r)
	if at > 1: c[1] += "\n" + (Loc.t("That potential is in the bag now. This only works while it is in use.") if at == 2 else Loc.t("That potential is not carried any more, so this does nothing now."))
	return c
static func marks(r: Dictionary) -> Array:
	## The coloured words under its name.
	var out := [[label(r.k), tint(r.k)]]
	if r.has("m"): out.append([Loc.t("Your Own Idea"), Kit.SUN])
	if r.has("n"): var at := Game.whereabouts(r); if at >= 0: out.append([[Loc.f("Now: {0}", [Loc.t("On the left")]), Loc.f("Now: {0}", [Loc.t("On the right")]), Loc.t("In the bag"), Loc.t("Not carried")][at], [Kit.MINT, Kit.MINT, Color("c9d1e0"), Kit.RED][at]])
	return out
static func off(r: Dictionary) -> bool: return Game.whereabouts(r) > 1
static func face(c: CanvasItem, q: Rect2, it, hv := 0.0) -> void:
	## The small card of a perk (its id) or of a pick. Two pictures: what was changed, and in the corner what it got. Dim when it does nothing now, struck out when its potential is gone.
	var s := q.size.x; q = q.grow(hv * 2.0)
	if it is String: Kit.box(c, q, Color("241a52"), Color(tint(it), 0.65 + 0.35 * hv), 2, 7); c.draw_texture_rect(Icons.tex(icon(it)), q.grow(-s * 0.15), false); return
	var col := tint(it.k); var a := 0.35 if off(it) else 1.0; var p := pics(it); Kit.box(c, q, Kit.q(col.darkened(0.7)), Kit.q(Color(col, (0.65 + 0.35 * hv) * (0.3 + 0.7 * a))), 2, 7)
	if p[1] == "": c.draw_texture_rect(Icons.tex(p[0]), q.grow(-s * 0.15), false); return
	c.draw_texture_rect(Icons.tex(p[0]), Rect2(q.position + Vector2(s, s) * 0.08, Vector2(s, s) * 0.64), false, Color(1, 1, 1, a)); var b := Rect2(q.end - Vector2(s, s) * 0.53, Vector2(s, s) * 0.48)
	c.draw_circle(b.get_center(), s * 0.28, Kit.INK, true, -1, true); c.draw_texture_rect(Icons.tex(p[1]), b, false, Color(1, 1, 1, a))
	if Game.whereabouts(it) == 3: c.draw_line(q.position + Vector2(4, s - 4), q.position + Vector2(s - 4, 4), Kit.RED, 2.5, true)
static func _perk_icon(k: String) -> String: return PERK_ICON.get(k, "k_" + k)

func perks(c: Array) -> void: kind = "perks"; choices = c; chosen = ""; out = 0.0; dealt = 0.0; kept = []; show_up()
## Choices wait on the build page until you want them, and tickets you have seen can be put back there. In a room they do not protect you
## while they are open: you open them yourself, and a stack of them would be a shield to carry around.
var kept: Array = []           # the tickets that are folded away
var kept_in := -1              # the run they belong to, see Game.session
func waiting() -> Array: return kept if kept_in == Game.session and Game.choices() > 0 else []
func keep(c: Array) -> void: kept = c; kept_in = Game.session
func _fold() -> void:
	if kind != "perks" or chosen != "": return
	keep(choices); visible = false; if not Game.ui.back(): Sfx.play("ui", -8.0)
var dealt := 0.0               # the age at which these tickets came
func victory() -> void: kind = "victory"; _prizes(); show_up()
func lift() -> void: kind = "lift"; show_up()
const LastPage := preload("res://ui/last_page.gd")
var leaves: Array = []         # the last pages of the book, two and two, see LastPage
var spread := 0; var turned_at := 0.0
func book(l: Array) -> void: kind = "book"; gala = false; leaves = l; spread = 0; turned_at = 0.0; show_up()
func fallen(w: int) -> void: kind = "fallen"; fell_at = w; fell_by = Game.player.last_words() if Game.player and Game.player.down else ""; fell_map = Worlds.map_of(Game.world) != 0; _prizes(); show_up()
var fell_at := 0               # the wave, 0 on the map
var fell_by := ""              # what brought you down, in words
var fell_map := false          # was it a random one

func _choose(i: int) -> void:
	if kind != "perks" or chosen != "" or i >= choices.size() or age - dealt < 0.5: return
	chosen = choices[i]; Game.choose_perk(chosen)

func _reroll() -> void:
	if kind != "perks" or chosen != "" or age - dealt < 0.5: return
	var l := Game.reroll(choices); if not l.is_empty(): choices = l; dealt = age
func _under() -> float: return minf(size.y * 0.5 + 258.0, size.y - 30.0)      # the middle of the row under the tickets
func aside() -> Vector2: return Vector2(size.x * 0.5 + 210.0, _under())      # where the cursor begins: on nothing, whoever is still shooting buys nothing
func _reroll_button(S: Vector2) -> void:
	## What other tickets cost, and what you have.
	var y := _under(); var a := (1.0 - clampf(out * 4.0, 0.0, 1.0)) * rise(0.4); var cost := Game.reroll_cost(); var can: bool = Game.gold >= cost
	var r := Rect2(S.x * 0.5 - 130, y - 23, 260, 46); var h := hot("reroll", r, _reroll); var q := r.grow(h * 3.0); var col := Kit.SUN if can else Color("8f8aa8")
	var t := Loc.t("Reroll"); var ct := Kit.num(cost); var w := Kit.width(t, 21, "head"); var x := S.x * 0.5 - (w + 40.0 + Kit.width(ct, 21, "num")) * 0.5
	Kit.box(self, Rect2(q.position + Vector2(0, 5), q.size), Color(col.darkened(0.5), a), Color(0, 0, 0, 0), 0, 12); Kit.box(self, q, Color(col.lerp(Color.WHITE, h * 0.35), a), Color(0, 0, 0, 0), 0, 12)
	Kit.text(self, Vector2(x, y + 8), t, 21, Color(Kit.INK, a), "head"); draw_texture_rect(Icons.tex("coin"), Rect2(x + w + 12, y - 11, 22, 22), false, Color(1, 1, 1, a)); Kit.text(self, Vector2(x + w + 40, y + 8), ct, 21, Color(Kit.INK, a), "num")
	var gt := Kit.num(Game.gold); Kit.text(self, Vector2(r.position.x - 22, y + 8), gt, 21, Color(Kit.SUN if can else Kit.RED, a), "num", 2); draw_texture_rect(Icons.tex("coin"), Rect2(r.position.x - 50 - Kit.width(gt, 21, "num"), y - 11, 22, 22), false, Color(1, 1, 1, a))

func _fold_button(S: Vector2) -> void:
	var t := Loc.t("Decide later"); var kn := Pad.cap("Tab") if Pad.live() else Game.key_name("perk"); var kw := maxf(Kit.width(kn, 15, "num") + 16.0, 28.0); var w := Kit.width(t, 19, "bold") + kw + 38.0; var y := _under(); var a := (1.0 - clampf(out * 4.0, 0.0, 1.0)) * rise(0.4)
	var r := Rect2(minf(S.x * 0.5 + 250.0, S.x - w - 16.0), y - 21, w, 42); var h := hot("fold", r, _fold)
	Kit.box(self, r, Color(1, 1, 1, (0.12 + 0.16 * h) * a), Color(1, 1, 1, (0.35 + 0.65 * h) * a), 2, 12); Kit.key(self, Vector2(r.position.x + 13, y + 1), kn, a, 15); Kit.text(self, Vector2(r.position.x + kw + 21, y + 7), t, 19, Color(1, 1, 1, a), "bold")

func _unhandled_key_input(e: InputEvent) -> void:
	if visible and kind == "book" and e.pressed and not e.echo:
		if e.physical_keycode in [KEY_ESCAPE, KEY_TAB]: get_viewport().set_input_as_handled(); done.call(); return
		if e.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_F] and spread < leaves.size() / 2 - 1:
			get_viewport().set_input_as_handled(); if age - turned_at > 0.6: LastPage.turn(self)
			return
	if visible and gala and e.pressed and e.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		if not e.echo and age > 1.2: _go_on()
		get_viewport().set_input_as_handled(); return
	## The number keys also drink potions, so here they only point at a ticket. A permanent choice takes Enter or a click.
	if visible and kind == "perks" and e.pressed:
		if not e.echo and (Game.act_of(e) == "perk" or e.physical_keycode in [KEY_ESCAPE, KEY_TAB]): get_viewport().set_input_as_handled(); _fold(); return
		if e.physical_keycode in [KEY_1, KEY_2, KEY_3, KEY_4]:
			if not e.echo and e.physical_keycode - KEY_1 < choices.size(): kb = true; _focus("p%d" % (e.physical_keycode - KEY_1))
			get_viewport().set_input_as_handled(); return
		if e.physical_keycode == KEY_SPACE: get_viewport().set_input_as_handled(); return
	super(e)

func _draw() -> void:
	hots.clear(); var S := size; var e := rise(0.0, 3.0); draw_rect(Rect2(Vector2.ZERO, S), Color(Kit.INK, 0.84 * e))
	if gala and kind in ["fallen", "victory"]: _gala(S)
	elif kind == "perks": _perks(S)
	elif kind == "lift": _lift(S)
	elif kind == "book": LastPage.draw(self, S)
	elif kind == "fallen": _fallen(S)
	else: _victory(S)

func _calm() -> String:
	if not Net.online: return Loc.t("Yours for good. Take your time.")      # the game waits
	return Loc.t("Yours for good. Careful, you can be hurt while you choose.")

func _perks(S: Vector2) -> void:
	if Game.player.down and chosen == "": _fold(); return      # whoever is down has to see what is going on
	var cy := S.y * 0.5
	Kit.text(self, Vector2(S.x * 0.5, cy - 268), Loc.t("Choose a perk") if choices.all(func(q): return Game.PERKS.has(q)) else Loc.t("Choose one"), 60, Kit.SUN, "head", 1, S.x - 80, 10)
	Kit.text(self, Vector2(S.x * 0.5, cy - 228), _calm(), 19, Color.WHITE, "bold", 1, S.x - 80, 5)
	if chosen == "" and _under() + 52.0 < S.y - 10.0: Kit.keys(self, Vector2(S.x * 0.5, _under() + 52.0), [["←", "→", Loc.t("Pick")], ["click", Loc.t("Take it")]] if Pad.live() else [range(choices.size()).map(func(i): return str(i + 1)) + [Loc.t("Pick")], ["Enter", Loc.t("Confirm")], ["click", Loc.t("Take it")]], rise(0.5), 1)
	if chosen != "": out += dt; if out > 0.55: done.call(); return
	var n := choices.size(); var gap := 34.0 if n < 4 else 22.0; var room := (S.x - 60.0) / n - gap; var w := clampf(room, 240.0, 300.0); var z := minf(room / w, 1.0); var h := 392.0      # z: narrower than that and they get smaller instead
	for i in n:
		var k: String = choices[i]; var pk: Array = card(k); var t := rise(dealt + 0.12 + i * 0.1, 2.6); var merge := k.begins_with("merge:"); var col := tint(k)
		var x := S.x * 0.5 + (i - (n - 1) * 0.5) * (w * z + gap); var hv := hot("p%d" % i, Rect2(x - w * z * 0.5, cy - h * z * 0.5 + 20, w * z, h * z), func(): _choose(i))
		var drop := (1.0 - t) * (S.y * 0.7); var a := 1.0
		if chosen != "": 
			if chosen == k: hv = 1.0; drop = -out * out * 900.0
			else: a = clampf(1.0 - out * 3.0, 0, 1)
		draw_set_transform(Vector2(x, cy + 20 + drop - hv * 14.0), (i - (n - 1) * 0.5) * 0.035 * (1.0 - hv) + (1.0 - t) * 0.3, Vector2.ONE * (1.0 + hv * 0.03) * z)
		var r := Rect2(-w * 0.5, -h * 0.5, w, h)
		Kit.ticket(self, Rect2(r.position + Vector2(7, 9), r.size), Color(0, 0, 0, 0.45 * a), 170); Kit.ticket(self, r, Color(Color("f7f5ff").lerp(Color.WHITE, hv), a), 170)
		draw_rect(Rect2(r.position, Vector2(w, 158)), Color(col, a)); draw_circle(Vector2(0, r.position.y + 80), 56, Color(Kit.INK, 0.9 * a), true, -1, true); draw_texture_rect(Icons.tex(icon(k)), Rect2(-36, r.position.y + 44, 72, 72), false, Color(1, 1, 1, a))
		if merge: draw_circle(Vector2(46, r.position.y + 122), 27, Color(Kit.INK, a), true, -1, true); draw_circle(Vector2(46, r.position.y + 122), 24, Color(Color("2a2050"), a), true, -1, true); draw_texture_rect(Icons.tex(k.get_slice(":", 2)), Rect2(28, r.position.y + 104, 36, 36), false, Color(1, 1, 1, a)); draw_circle(Vector2(-46, r.position.y + 122), 15, Color(Kit.SUN, a), true, -1, true); Kit.text(self, Vector2(-46, r.position.y + 131), "+", 26, Color(Kit.INK, a), "num", 1)
		Kit.text(self, Vector2(0, r.position.y + 192), label(k), 13, Color(Kit.INK, 0.55 * a), "bold", 1)
		var nx := r.position.x + w - 0.0
		for q in range(int(r.position.x) + 22, int(nx) - 18, 15): draw_rect(Rect2(q, r.position.y + 169, 8, 2), Color(Kit.INK, 0.3 * a))
		Kit.text(self, Vector2(0, r.position.y + 218), pk[0], 27 if Kit.width(pk[0], 27, "head") < w - 36 else 21, Color(Kit.INK, a), "head", 1, w - 28)
		var fs := 19; while fs > 11 and Kit.wrap_h(pk[1], w - 44, fs, "bold") > 126.0: fs -= 1
		Kit.wrap(self, Vector2(0, r.position.y + 248), pk[1], w - 44, fs, Color(Kit.INK, 0.8 * a), "bold", 1)
		if hover == "p%d" % i and chosen == "": draw_rect(r.grow(5), Kit.SUN, false, 5.0)
		if a > 0.9 and not Pad.live(): Kit.key(self, r.position + Vector2(14, 28), str(i + 1))
		draw_set_transform(Vector2.ZERO)
	_reroll_button(S); _fold_button(S)

static func _which() -> String: return "   ".join(([Loc.f("NG+{0}", [Floors.plus])] if Floors.plus > 0 else []) + ([Loc.f("Ascension {0}", [Game.asc])] if Game.asc > 0 else []))      # what kind of run it was
func _victory(S: Vector2) -> void:
	var c := S * 0.5; var s: Dictionary = Game.stats
	Kit.text(self, Vector2(c.x, c.y - 180), Loc.t("The world is yours again"), 76, Kit.SUN, "head", 1, S.x - 120, 12)
	if Game.asc > 0 or Floors.plus > 0: Kit.text(self, Vector2(c.x, c.y - 262), _which(), 30, Asc.color(Game.asc), "head", 1, S.x - 120, 8)
	Kit.text(self, Vector2(c.x, c.y - 132), Loc.t("THE ALGORITHM is switched off. Nobody tells you what to do next."), 21, Color.WHITE, "bold", 1, S.x - 120, 5)
	var w := minf(980.0, S.x - 160.0); var x0 := c.x - w * 0.5; var y := c.y - 50.0; var go := rise(0.4, 0.55)
	draw_line(Vector2(x0, y), Vector2(x0 + w, y), Color(1, 1, 1, 0.14), 12.0, true); draw_line(Vector2(x0, y), Vector2(x0 + w * go, y), Kit.HOT, 12.0, true)
	var nb := Geo.ARENAS.size() - 1.0
	for i in Geo.ARENAS.size():
		var x := x0 + w * i / nb; var on: bool = go >= i / nb - 0.001 and Game.bosses_down.has(Geo.ARENAS[i].boss); Kit.stop(self, Vector2(x, y), 14.0, Kit.SUN, 1.0 if on else 0.0)
		if on: draw_polyline(PackedVector2Array([Vector2(x - 6, y), Vector2(x - 1, y + 5), Vector2(x + 7, y - 6)]), Kit.INK, 3.5, true)
		Kit.text(self, Vector2(x, y + (42 if i % 2 == 0 else -26)), Loc.t(Geo.BOSS_NAME[Geo.ARENAS[i].boss]), 15, Color(1, 1, 1, 1.0 if on else 0.35), "bold", 1, w / nb * 1.9, 4)
	var cols := [["Monsters defeated", Kit.num(s.kills)], ["Deaths", str(int(s.deaths))], ["Minutes played", Kit.num(s.time / 60.0)], ["Biggest hit", Kit.num(s.best)]]
	for i in 4:
		var x := c.x + (i - 1.5) * 230.0; Kit.text(self, Vector2(x, c.y + 98), cols[i][1], 50, Color.WHITE, "num", 1, 210, 6); Kit.text(self, Vector2(x, c.y + 126), Loc.t(cols[i][0]), 16, Kit.DIM, "bold", 1, 210)
	big("keep", Rect2(c.x - 150, c.y + 176, 300, 58), Loc.t("Keep playing"), func(): if age > 0.4: done.call())      # the run goes on

func _lift(S: Vector2) -> void:
	## Where the lift goes, and that it only goes there once.
	var c := S * 0.5; var e := rise(0.05); var lv := (Floors.plus + 1) * Floors.STRIDE + 1; var top := Floors.STRIDE + 1 + Geo.boss_level(Geo.DAIS.boss)
	Kit.text(self, Vector2(c.x, c.y - 190 - (1.0 - e) * 30.0), Loc.f("NG+{0}", [Floors.plus + 1]), 64, Kit.SUN, "head", 1, S.x - 80, 10)
	Kit.text(self, Vector2(c.x, c.y - 148), Loc.t("The next world, ten levels higher") if Geo.map == 0 else Loc.t("The next world, on another map and ten levels higher"), 19, Color.WHITE, "bold", 1, S.x - 80, 5)
	var l := [["map", Loc.f("It begins at level {0}. The hardest boss is at level {1}.", [lv, top])], ["door", Loc.t("Everybody in the room comes along and keeps everything.")], ["p_crit", Loc.t("Every boss is back and pays a choice and max HP again.")], ["blink", Loc.t("There is no way back to this world.")]]
	for i in l.size(): var t := rise(0.12 + i * 0.07); var y := c.y - 98.0 + i * 41.0; var x := c.x - 300.0 + (1.0 - t) * 40.0; draw_circle(Vector2(x, y), 18, Color(Kit.VIO, 0.9 * t), true, -1, true); draw_texture_rect(Icons.tex(l[i][0]), Rect2(x - 11, y - 11, 22, 22), false, Color(1, 1, 1, t)); Kit.text(self, Vector2(x + 32, y + 6), l[i][1], 18, Color(1, 1, 1, t), "bold", 0, 600)
	big("stay", Rect2(c.x - 320, c.y + 120, 300, 58), Loc.t("Not yet"), done, Color("8f8aa8"))
	if Net.is_host: big("go", Rect2(c.x + 20, c.y + 120, 300, 58), Loc.t("Take the lift"), func(): if age > 0.4: Game.take_lift())
	else: Kit.text(self, Vector2(c.x + 170, c.y + 155), Loc.f("{0} chooses, because it is their room.", [Game.name_of(Net.host_id)]), 16, Kit.DIM, "bold", 1, 300)

func _fallen(S: Vector2) -> void:
	## One life, and that was it. How far it went, and where that is on the Pawaboard if it was in the endless waves.
	if fell_at == 0: _fallen_map(S); return
	var c := S * 0.5; var b := Board.I; var st: Dictionary = Game.stats; var e := rise(0.1, 2.0)
	Kit.text(self, Vector2(c.x, c.y - (232 if fell_by == "" else 276)), Loc.t("The run is over"), 40, Kit.HOT, "head", 1, S.x - 120, 8)
	Kit.text(self, Vector2(c.x, c.y - 240), fell_by, 22, Color.WHITE, "bold", 1, S.x - 120, 5)
	Kit.text(self, Vector2(c.x, c.y - 120 + (1.0 - e) * 40.0), Loc.f("Wave {0}", [fell_at]), 104, Color(Kit.SUN, e), "head", 1, S.x - 120, 12)
	Kit.text(self, Vector2(c.x, c.y - 84), Loc.f("Your record: wave {0}", [Game.record]) + _to_beat_text(), 18, Kit.SUN if to_beat() == 0 else Color.WHITE, "bold", 1, S.x - 120, 4)
	var cols := [["Monsters defeated", Kit.num(st.kills)], ["Minutes in the waves", Kit.num(Game.run.get("t", 0.0) / 60.0)], ["Biggest hit", Kit.num(st.best)]]
	for i in 3: var x := c.x + (i - 1.0) * 250.0; Kit.text(self, Vector2(x, c.y - 8), cols[i][1], 46, Color.WHITE, "num", 1, 230, 6); Kit.text(self, Vector2(x, c.y + 20), Loc.t(cols[i][0]), 16, Kit.DIM, "bold", 1, 230)
	var r := Rect2(c.x - minf(360.0, S.x * 0.5 - 40.0), c.y + 48, minf(720.0, S.x - 80.0), 68); var won := b.state == "done" and b.rank > 0; Kit.plate(self, r, Kit.SUN if won else Kit.DIM, Color(Kit.PANEL, 0.96))
	var say: String = {"sending": Loc.t("Sending your run to the Pawaboard..."), "done": Loc.f("Number {0} on the Pawaboard", [b.rank]) if b.rank > 0 else Loc.t("Not far enough for the Pawaboard this time"), "off": Loc.t("Your runs stay off the Pawaboard, as you chose in the settings."),
		"cheat": Loc.t("A cheat was used in this run, so it does not count."), "mate": Loc.t("An AI teammate helped in this run, so it does not count."), "old": Loc.t("This run began before there was one life, so it does not count."), "none": Loc.t("The Pawaboard could not be reached during this run, so it does not count."), "later": Loc.t("The Pawaboard cannot be reached. Your run is sent the next time you see the title."), "no": Loc.t("The Pawaboard did not accept this run.")}.get(b.state, "")
	Kit.text(self, r.get_center() + Vector2(4, 9 if won else 7), say, 26 if won else 18, Kit.SUN if won else Color.WHITE, "head" if won else "bold", 1, r.size.x - 50)
	var l := [["fback", Loc.t("Back to the title"), Color("8f8aa8"), func(): Game.ui.on_quit.call()], ["fboard", Loc.t("Pawaboard"), Kit.VIO, func(): _to_board(Board.id_of(str(b.last.get("run", {}).get("tok", ""))) if won else "")], _onward()]
	_ways(S, l, c.y + 146)

func _fallen_map(S: Vector2) -> void:
	var c := S * 0.5; var st: Dictionary = Game.stats; var e := rise(0.1, 2.0)
	Kit.text(self, Vector2(c.x, c.y - (120 if fell_by == "" else 156) + (1.0 - e) * 40.0), Loc.t("The run is over"), 84, Color(Kit.HOT, e), "head", 1, S.x - 120, 12)
	Kit.text(self, Vector2(c.x, c.y - 112), fell_by, 24, Color.WHITE, "bold", 1, S.x - 120, 5)
	Kit.text(self, Vector2(c.x, c.y - 72), Loc.f("{0} of {1} world bosses down", [Game.tier(), Geo.ARENAS.size()]) + ("" if _which() == "" else "   " + _which()), 22, Kit.SUN, "bold", 1, S.x - 120, 4)
	var cols := [["Monsters defeated", str(int(st.kills))], ["Minutes played", str(int(st.time / 60.0))], ["Biggest hit", Kit.num(st.best)]]
	for i in 3: var x := c.x + (i - 1.0) * 250.0; Kit.text(self, Vector2(x, c.y + 14), cols[i][1], 46, Color.WHITE, "num", 1, 230, 6); Kit.text(self, Vector2(x, c.y + 42), Loc.t(cols[i][0]), 16, Kit.DIM, "bold", 1, 230)
	var l := [["fback", Loc.t("Back to the title"), Color("8f8aa8"), func(): Game.ui.on_quit.call()], _onward()]
	_ways(S, l, c.y + 92)

func _ways(S: Vector2, l: Array, y: float) -> void:
	## Where to go from here: [id, text, colour, what it does].
	var c := S * 0.5; var w := minf(270.0, (S.x - 60.0) / l.size() - 16.0); for i in l.size(): big(l[i][0], Rect2(c.x + (i - (l.size() - 1) * 0.5) * (w + 16) - w * 0.5, y, w, 58), l[i][1], func(): if age > 1.0: l[i][3].call(), l[i][2])      # nobody shoots a button away by accident
	Kit.text(self, Vector2(c.x, y + 92), Loc.t("The save of this run is gone. Your other worlds are untouched."), 16, Kit.DIM, "bold", 1, S.x - 80, 4)
	if Net.online: Kit.text(self, Vector2(c.x, y + 120), Loc.t("The room stays open. Go back to it, and a new run begins with everybody who is there.") if Game.backs.is_empty() else Loc.f("Everybody goes back to the room in {0} s", [maxi(ceili(Game.back_t), 0)]), 18, Color.WHITE if Game.backs.is_empty() else Kit.SUN, "bold", 1, S.x - 80, 4)

func _onward() -> Array:
	## Alone you start over. In a room you go back to it, all together: when everybody wants to, or a moment after the first one does.
	if not Net.online: return ["fagain", Loc.t("Play again") if fell_at > 0 else Loc.t("Start over"), Kit.SUN, _again]
	var t := Loc.t("Back to the room"); if not Game.backs.is_empty(): t += "  %d/%d" % [Game.backs.size(), Net.peers.size() + 1]
	return ["froom", t, Kit.MINT if Game.backs.has(Net.my_id) else Kit.SUN, Game.go_back]

func aim() -> void:
	## The way to the next run has the keyboard as the end comes up, so Enter is enough. The mouse takes it back as it moves.
	if visible and kind == "fallen" and not gala: hover = _onward()[0]; kb = true

func to_beat() -> int:
	## How many more waves this run needed to beat the record it set out against: 0 when it did, -1 when that is not known.
	if fell_at <= 0 or Game.rec_from < 0 or Game.run.get("cheat", false): return -1
	return maxi(Game.rec_from + 1 - fell_at, 0)
func _to_beat_text() -> String:
	var n := to_beat(); if n < 0: return ""
	return "   " + (Loc.t("New record!") if n == 0 else (Loc.t("One more wave would have beaten it") if n == 1 else Loc.f("{0} more waves would have beaten it", [n])))

func _to_board(id: String) -> void:
	if not Net.online: Game.ui.on_quit.call()      # a room is not left just for a look
	Game.ui.open_board(id)

func _again() -> void:
	var lv := Game.asc; var u: Ui = Game.ui; u.on_quit.call(); Game.new_game(lv, Worlds.new_id(fell_map)); u.go("solo", "")

# ------------------------------------------------------------------ the prize-giving
## Before the numbers, whether the run was lost or won: one silly prize for everybody who is there, see Awards. One click is enough to get past it.
const TURN := 0.65             # seconds from one card to the next
var gala := false              # it is on, and what kind says comes after it
var cast: Array = []           # who gets what, once every sheet is in
var cast_at := 0.0
var turned := 0                # how many cards lie open
var stand: SubViewport; var rigs: Array = []      # everybody on one stage, side by side. Each card shows its part of it
func _prizes() -> void: gala = Awards.on; cast = []; turned = 0; _strike()
func _go_on() -> void: gala = false; _strike(); Sfx.play("ui", -8.0); show_up(); aim()
func _strike() -> void:
	for r in rigs: r.queue_free()
	rigs = []; if stand: stand.render_target_update_mode = SubViewport.UPDATE_DISABLED

func _process(d: float) -> void:
	super(d)
	if rigs.is_empty(): return
	if not visible or not gala: _strike(); return
	for i in rigs.size(): rigs[i].helping = i < turned and cast[i].k != ""; rigs[i].animate(d, 0.0)      # helping looks like dancing

const TALL := 2.5              # metres that fit into a card
func _line_up(cell: Vector2) -> void:
	if stand == null: stand = MuseumUi.room(self, Vector2i(64, 64))
	var k := get_window().content_scale_factor * minf(get_window().size.x / 1536.0, get_window().size.y / 864.0); stand.size = Vector2i((Vector2(cell.x * cast.size(), cell.y) * k).clamp(Vector2(64, 64), Vector2(2048, 1024)))
	var c: Camera3D = stand.get_node("cam"); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = TALL; c.position = Vector3(0, 1.08, 12.0)
	for i in cast.size():
		var r := Look.hero(cast[i].color, cast[i].look); stand.get_node("hall").add_child(r); r.position.x = (i - (cast.size() - 1) * 0.5) * TALL * cell.x / cell.y; r.rotation.y = PI - 0.3; r.dance = i % Rig.DANCES; r.animate(0.0, 0.0); rigs.append(r)
	stand.render_target_update_mode = SubViewport.UPDATE_ALWAYS

func _gala(S: Vector2) -> void:
	if cast.is_empty() and age > 0.8 and Awards.ready():
		cast = Awards.winners(); cast_at = age; if cast.is_empty(): gala = false; show_up(); return
	var c := S * 0.5; var e := rise(0.0, 2.5); var n := cast.size()
	Kit.text(self, Vector2(c.x, 84 - (1.0 - e) * 30.0), Loc.t("Prize-giving"), 58, Color(Kit.SUN, e), "head", 1, S.x - 80, 10)
	Kit.text(self, Vector2(c.x, 118), Loc.t("The jury has seen everything."), 19, Color(1, 1, 1, e), "bold", 1, S.x - 80, 5)
	if n > 0:
		var gap := 20.0; var w := minf(262.0, (S.x - 60.0) / n - gap); var h := minf(440.0, S.y - 250.0); var ph := h * 0.58; var cy := 142.0 + (S.y - 142.0 - 104.0) * 0.5
		if rigs.is_empty(): _line_up(Vector2(w, ph))
		for i in n: _prize(i, Vector2(c.x + (i - (n - 1) * 0.5) * (w + gap), cy), Vector2(w, h), ph)
		var t := age - cast_at - n * TURN - 0.3
		if t > 0.0: for i in 70: var u := t - (i % 7) * 0.12; if u > 0.0 and u < 6.0: draw_set_transform(Vector2(fposmod(i * 0.618034, 1.0) * S.x + sin(u * 2.0 + i) * 24.0, -20.0 + u * (130.0 + i % 5 * 34.0)), u * (2.0 + i % 3), Vector2(1.0, cos(u * 5.0 + i))); draw_rect(Rect2(-6, -4, 12, 8), Color(Kit.LINES[i % 5], clampf(6.0 - u, 0.0, 1.0)))
		draw_set_transform(Vector2.ZERO)
	if age > 0.8: big("on", Rect2(c.x - 130, S.y - 88, 260, 54), Loc.t("See the results"), _go_on)
	if Net.online and Game.ended and not Game.backs.is_empty(): Kit.text(self, Vector2(c.x, S.y - 12), Loc.f("Everybody goes back to the room in {0} s", [maxi(ceili(Game.back_t), 0)]), 16, Kit.SUN, "bold", 1, S.x - 80, 4)

func _prize(i: int, at: Vector2, z: Vector2, ph: float) -> void:
	## One card. It lies face down until it is its turn.
	var p: Dictionary = cast[i]; var u := (age - cast_at - 0.15 - i * TURN) / 0.36; var open := u > 0.5; var col: Color = Game.HERO_COLORS[posmod(p.color, Game.HERO_COLORS.size())]
	if open and turned <= i: turned = i + 1; Sfx.play("pickup_rare", -2.0 if p.me else -6.0, 1.0 + i * 0.06)
	var come := 1.0 - pow(1.0 - clampf((age - cast_at + 0.1 - i * 0.05) * 4.0, 0.0, 1.0), 3.0); var pop := exp(-maxf(u - 1.0, 0.0) * 5.0) * 0.06 if u > 1.0 else 0.0
	draw_set_transform(at + Vector2(0, (1.0 - come) * size.y), (i - (cast.size() - 1) * 0.5) * 0.02, Vector2(maxf(absf(cos(clampf(u, 0.0, 1.0) * PI)), 0.02), 1.0) * (1.0 + pop))
	var r := Rect2(-z * 0.5, z); var tear := ph + 6.0; Kit.ticket(self, Rect2(r.position + Vector2(7, 9), z), Color(0, 0, 0, 0.45), tear)
	if not open: Kit.ticket(self, r, Kit.VIO.darkened(0.35), tear); Kit.text(self, Vector2(0, 40), "?", 120, Color(1, 1, 1, 0.5), "head", 1); return
	Kit.ticket(self, r, Color("f7f5ff"), tear); draw_rect(Rect2(r.position, Vector2(z.x, ph)), col.darkened(0.45)); draw_circle(Vector2(0, r.position.y + ph * 0.52), minf(z.x, ph) * 0.44, col.darkened(0.15), true, -1, true)
	if i < rigs.size(): var px := Vector2(stand.size) / Vector2(cast.size(), 1); draw_texture_rect_region(stand.get_texture(), Rect2(r.position, Vector2(z.x, ph)), Rect2(Vector2(px.x * i, 0), px))
	var b := Vector2(r.end.x - 34, r.position.y + ph - 4); draw_circle(b, 29, Kit.SUN, true, -1, true); draw_circle(b, 25, Kit.INK, true, -1, true); draw_texture_rect(Icons.tex(Awards.icon(p)), Rect2(b - Vector2(17, 17), Vector2(34, 34)), false)
	var y := r.position.y + ph; var iw := z.x - 28.0; Kit.text(self, Vector2(r.position.x + 14, y + 27), p.name, 18, Color(Kit.INK, 0.65), "bold", 0, z.x - 84.0)
	var room := z.y - ph - 44.0; var t := Awards.title(p); var why := Awards.reason(p); var a := 29; var q := 19; if Kit.width(why, 16, "bold") <= iw: while Kit.width(why, q, "bold") > iw: q -= 1      # one line if it fits
	while a > 15 and (Kit.wrap_h(t, iw, a, "head") + Kit.wrap_h(why, iw, q, "bold") + 14.0 > room or Array(t.split(" ")).any(func(s): return Kit.width(s, a, "head") > iw)): a -= 1; q = maxi(q - (a % 2), 13)
	y += 44.0 + a; y += Kit.wrap(self, Vector2(0, y), t, iw, a, Kit.INK, "head", 1); Kit.wrap(self, Vector2(0, y - a + q + 10.0), why, iw, q, Color(Kit.INK, 0.8), "bold", 1)
	if p.me: draw_rect(r.grow(5), Kit.SUN, false, 5.0)
