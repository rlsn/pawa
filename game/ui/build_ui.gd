class_name BuildUi
extends Control
## The power editor. A frame holds the modules of one cast, computed by the same engine that casts them. What a trigger sets off has
## a frame inside it. Resting the mouse on a power plays one round, pointing at a module shows what it changes.
## At rest it shows only what a build is judged by: what it does, whether the mana keeps up, what is in it, and modules that do
## nothing. Everything else waits for the mouse, or for H (Game.settings.explain), which takes one of them apart beside the dock.
## It docks to the side and the world keeps going: keys still move you, dragging the open view looks around.

var areas: Array = []          # [Rect2, kind, data] rebuilt every draw
var drag := {}                 # {id | pot, from}, {drink}, {card} or {cast: [power, first slot, last], off: slots between its left edge and the mouse}
var plan := {}                 # see _plan: the rows are drawn as they will be
var seats := [[0.0, 1.0, 0.0, 1.0, 1, 1.0, 1], [0.0, 1.0, 0.0, 1.0, 1, 1.0, 1]]      # for each power the left edge of its first slot, from one slot to the next, the top, the size, slots in a line, from one line to the next, and lines
var slide := [0.0, 0.0]        # how far each power card is from its place
var card_h := 0.0              # distance between the two cards
var press := Vector2.ZERO
var mouse := Vector2.ZERO
var filter := -1
var seek := Seek.new()
var scroll := 0.0
var focus := 0                 # the power last under the mouse: with the keyboard, Enter in the bag goes there
var about := 0                 # the power the explanation talks about. It only changes on a click, so it can be read
var tip := {}
var open_t := 0.0
var friend := 0               # whose name card is open
var calm := false             # opened from the pause menu: time stays stopped
var turning := false          # dragging the open view
var still := 0.0              # since the mouse last moved
var ease := {}
var dt := 0.016
var peek := {}                # a spare potential being looked at or carried: what it would push out is marked
var armed := {}               # clicking a potential that is too small asks twice
var undos: Array = []         # [before, after] of what was done here, newest last
var kb := false               # steering with the arrow keys
var maxs := 0.0
var guess := {}               # the prediction exercise: {stage, slots, pick, n, trace}
var _fits := {}
var film := [[0.0, 0], [0.0, 0]]      # one round, played while the mouse rests on a power: [seconds so far, what it was made of]
var dealt := [0, 0]           # which order of a shuffled row the film shows. After each round comes another one
var dps := [-1.0, -1.0]; var delta := [0.0, 0.0]; var delta_t := [9.0, 9.0]
var was := [{}, {}]; var change := [[], []]      # the numbers before the last edit, and [what each cause did to them, damage per second, group]
var versus := [{}, {}]         # the last edit, when one target and a packed group of five took it differently: {one: [before, after], five: [..], why}
var seen := [{}, {}]           # what the next edit is measured against, see _compare
const TABS := ["All", "Shots", "Static", "Mods", "Multi", "Logic", "Passive"]
const CORES := 6               # spare potentials. The practice room has all of them, and two more shelves
const PERKS := 7
const TARGETS := 8
const HIDDEN := 8              # test rooms use the last tab for internal modules, never the practice room's targets
var _test_session := -1
var _catalog_key := []
var _catalog := []
var _row_step := 54.0

const BIN := Control.CURSOR_FORBIDDEN      # used for nothing else, so it can look like a bin

func _ready() -> void:
	if DisplayServer.get_name() != "headless": var bin := Icons.tex("trash").get_image(); bin.clear_mipmaps(); bin.resize(34, 34, Image.INTERPOLATE_LANCZOS); Input.set_custom_mouse_cursor(ImageTexture.create_from_image(bin), Input.CURSOR_FORBIDDEN, BIN_TIP)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); visible = false
	Game.changed.connect(queue_redraw); add_child(seek); seek.text_changed.connect(func(_t): scroll = 0.0)

func open(stop_time := false) -> void:
	var room := Game.session if Game.test_mode else -1
	if room != _test_session:
		_test_session = room; undos.clear(); filter = -1; scroll = 0.0; _catalog_key = []
	areas.clear(); tip = {}
	visible = true; alt = false; calm = stop_time; turning = false; still = 0.0; drag = {}; armed = {}; peek = {}; guess = {}; kb = false; slide = [0.0, 0.0]; open_t = 0.0; dps = [-1.0, -1.0]; delta_t = [9.0, 9.0]; was = [{}, {}]; change = [[], []]; versus = [{}, {}]; seen = [{}, {}]; queue_redraw()
func close() -> void: visible = false; seek.leave(); putting = ""; friend = 0; drag = {}; turning = false
func dock_w() -> float: return clampf(size.x * 0.37, 520.0, 600.0)

func _process(d: float) -> void:
	if visible: open_t += d; still += d; dt = d; for i in 2: delta_t[i] += d
	if visible: queue_redraw(); mouse_default_cursor_shape = CURSOR_DRAG if not drag.is_empty() else (BIN if selling() else (CURSOR_POINTING_HAND if not tip.is_empty() else CURSOR_ARROW))

func _sorted() -> Array:
	var a := []
	for id in Game.inv:
		if Game.inv[id] <= 0: continue
		if Game.test_mode and filter == HIDDEN:
			if Mods.get_mod(id).get("hidden", false): a.append(id)
		elif filter < 0 or Mods.get_mod(id).type == filter: a.append(id)
	a.sort_custom(func(x, y):
		var p := Mods.get_mod(x); var q := Mods.get_mod(y)
		return (p.type * 1000 - p.rar * 100 + p.i * 0.1 - Mods.left(x) * 0.001) < (q.type * 1000 - q.rar * 100 + q.i * 0.1 - Mods.left(y) * 0.001))
	return a

func _bag() -> Array:
	## What the shelf shows: module ids, a second copy after the first one, then spare potentials as their number in Game.pots.
	if Game.free_build():
		if Game.test_mode:
			# A fixed library. Avoid sorting and searching every module again every frame.
			var key := [filter, seek.text, Loc.lang]
			if key != _catalog_key:
				_catalog_key = key
				_catalog = _library()
			return _catalog
		return _library()
	var a := []; for id in _sorted(): for n in int(Game.inv[id]): a.append(id)
	if filter < 0 or filter == CORES: var p := range(Game.pots.size()); p.sort_custom(func(x, y): return Game.pots[x].rar > Game.pots[y].rar or Game.pots[x].rar == Game.pots[y].rar and x < y); a += p
	return seek.pick(a, func(x): return Seek.of_pot(Game.pots[x]) if x is int else Seek.of_mod(x))

func _library() -> Array:
	## Reusable modules, potentials and personal perks. Only the solo practice room can spawn targets.
	if filter == CORES: return seek.pick(range(Mods.POT_KINDS.size() * 4).map(func(k): return (k % Mods.POT_KINDS.size()) * 5 + 4 - int(k / float(Mods.POT_KINDS.size()))), func(k): return Seek.of_pot(Mods.pot_base(k / 5, k % 5)))
	if Game.practice and filter == TARGETS: return seek.pick(MuseumUi._monsters(), func(k): return [MuseumUi._mon_name(k), ""])
	if filter == PERKS: return seek.pick(Game.perks_by_kind().filter(Game.to_try), func(k): return [Loc.t(Game.PERKS[k][0]), Loc.t(Game.PERKS[k][1])])
	if Game.test_mode: return seek.pick(_sorted(), func(id): var words := Seek.of_mod(id); words[0] += " " + id; return words)
	return seek.pick(_sorted(), Seek.of_mod)

func _hv(id: String, on: bool) -> float:
	var v: float = lerpf(ease.get(id, 0.0), 1.0 if on else 0.0, 1.0 - exp(-dt * 20.0)); ease[id] = v; return v
func _hot(r: Rect2) -> bool: return r.has_point(mouse)
func _carrying() -> bool: return (drag.has("id") or drag.has("pot") or drag.has("cast") or drag.has("drink")) and (drag.has("grab") or mouse.distance_to(press) > 5.0)
func _outside() -> bool:
	## Out in the open, left of the dock and not on one of the drinks. What is let go there falls to the ground.
	if mouse.x >= size.x - dock_w(): return false
	for i in 4: if Hud.has_drink(Game.DRINK_KEYS[i]) and Hud.drink_rect(size, i).grow(4.0).has_point(mouse): return false
	return true
func _swapping() -> bool: return drag.has("card") and absf(slide[drag.card]) > card_h * 0.4

func _draw() -> void:
	plan = _plan(); if _carrying(): drag["far"] = true
	areas.clear(); peek = drag.pot if drag.has("pot") and _carrying() else (tip.pot if tip.has("bag") else {}); tip = {}
	var S := size; var e := 1.0 - pow(1.0 - clampf(open_t * 6.0, 0, 1), 3.0); var D := Rect2(S.x - dock_w(), 0, dock_w(), S.y); var x := D.position.x + 14.0; var w := D.size.x - 28.0
	draw_set_transform(Vector2((1.0 - e) * D.size.x, 0))
	draw_rect(D, Color(Kit.INK, 0.8)); draw_rect(Rect2(D.position, Vector2(4, S.y)), Kit.HOT); areas.append([D, "dock", 0])
	var ct := Loc.t("Close"); var cx := D.end.x - 20.0 - Kit.width(ct, 15, "bold")
	var ek := Game.key_name("build"); cx -= maxf(Kit.width(ek, 15, "num") - 12.0, 0.0); Kit.text(self, Vector2(D.end.x - 20.0, 31), ct, 15, Color.WHITE, "bold", 2); Kit.key(self, Vector2(cx - 34, 26), ek); areas.append([Rect2(cx - 38, 6, D.end.x - cx + 30, 38), "close", 0])
	cx = _more(cx - 56.0)
	var gt := Kit.num(Game.gold); var gw := Kit.text(self, Vector2(cx, 33), gt, 21, Kit.SUN, "num", 2); draw_texture_rect(Icons.tex("coin"), Rect2(cx - 28 - gw, 15, 22, 22), false); cx -= gw + 44.0
	var wx := x + 4.0
	if Game.test_mode:
		var label := Loc.t("Test mode")
		var tw := minf(Kit.width(label, 15, "bold") + 24.0, cx - wx)
		Kit.box(self, Rect2(wx, 10, tw, 30), Kit.ICE, Color.TRANSPARENT, 0, 9)
		Kit.text(self, Vector2(wx + tw * 0.5, 31), label, 15, Kit.INK, "bold", 1, tw - 12.0)
		wx += tw + 12.0
		if not calm and cx - wx > 42.0: Kit.text(self, Vector2(wx, 31), Loc.f("{0} modules", [Game.inv.size()]), 14, Kit.ICE, "bold", 0, cx - wx)
	else: wx += _weather(Vector2(wx, 6), cx - wx) + 10.0
	if calm:
		var st := Loc.t("Paused"); var stw := minf(Kit.width(st, 14, "bold"), cx - wx - 40.0)
		if stw > 12.0:      # the weather goes first
			Kit.box(self, Rect2(wx, 13, stw + 36, 26), Color(Kit.SUN, 0.2), Kit.SUN, 2, 13); for k in 2: draw_rect(Rect2(wx + 10 + k * 6, 20, 3.5, 12), Kit.SUN)
			Kit.text(self, Vector2(wx + 26, 31), st, 14, Color.WHITE, "bold", 0, stw)
	var ph := clampf((S.y - 78.0 - 290.0) * 0.5, 146.0, 210.0 if Game.powers.any(func(p): return _long(p.pot)) else 176.0)
	card_h = ph + 8.0; var top: int = drag.get("card", 0); var sw := _swapping()
	if drag.has("card"): slide[top] = clampf(mouse.y - press.y, -card_h * top, card_h * (1 - top))
	for i in 2: if i != top or not drag.has("card"): slide[i] = lerpf(slide[i], (card_h if i == 0 else -card_h) if sw else 0.0, 1.0 - exp(-dt * 16.0))
	for i in [1 - top, top]: _panel(i, Rect2(x, 48 + i * card_h + slide[i], w, ph), 1 - i if sw else i)
	var sy := 48.0 + 2.0 * (ph + 8.0); _shelf(Rect2(x, sy, w, S.y - sy - 14.0))
	draw_set_transform(Vector2.ZERO)
	for i in 4:                    # the drinks sit next to the editor and explain themselves
		var k: String = Game.DRINK_KEYS[i]; var dr := Hud.drink_rect(S, i); if dr.end.x > D.position.x: break
		if not Hud.has_drink(k): continue
		areas.append([dr, "drink", k]); if _hot(dr) and drag.is_empty(): tip = {"drink": k, "r": dr}
	_friends(D.position.x); _me((e - 1.0) * 320.0); _choices((e - 1.0) * 320.0)
	if not calm and open_t < 7.0 and not tip.has("drink") and not Game.tut.has("equip"):      # until you have fitted something
		var a := smoothstep(0.1, 0.4, open_t) * smoothstep(7.0, 6.0, open_t); var hx := D.position.x - 24.0; var hy := S.y - (72.0 if hx > 900.0 else 190.0)      # beside the health bar when there is room
		if not Pad.live(): Kit.keys(self, Vector2(hx, hy), [Pad.steer() + [Loc.t("Move")], ["click", Loc.t("Drag the view to look around")]], a, 2, 15)
		Kit.keys(self, Vector2(hx, hy + 38), [["click", Loc.t("Hold and drag to arrange")], ["↑", "↓", "←", "→", Loc.t("or with the arrow keys and Enter") if not Pad.live() else Loc.t("Jump from one to the next")]], a, 2, 15)
	if friend == 0: _why(D.position.x, S); _coach(D.position.x, S)      # a friend's powers take their place
	if _carrying() and drag.has("grab") and not Game.free_build(): areas.append([Rect2(D.position.x - 87, S.y * 0.5 - 27, 54, 54), "ground", 0])      # the arrow keys need a place to go to, the mouse can let go anywhere out there
	if Game.ideas > 0 and not Game.free_build() and not _carrying():
		var t := Loc.f("Click the shot that {0} goes into, for good. J cancels.", [Loc.t(Mods.get_mod(putting).name)]) if putting != "" else Loc.t("Your Own Idea: point at a module in the bag and press J.")
		if Pad.live(): t = Loc.f("{1} on the shot that {0} goes into, for good. {2} cancels.", [Loc.t(Mods.get_mod(putting).name), Pad.cap("click"), Pad.cap("Tab")]) if putting != "" else Loc.f("Your Own Idea: go to a module in the bag and press {0}.", [Pad.cap("clear")])
		var tw2 := minf(Kit.width(t, 17, "bold"), D.position.x - 100.0); var tq := Rect2(D.position.x - tw2 - 52.0, S.y * 0.5 - 22.0, tw2 + 40.0, 44.0); Kit.box(self, tq, Color(Kit.INK, 0.9), Kit.MINT, 3, 12); Kit.text(self, tq.position + Vector2(20, 28), t, 17, Color.WHITE, "bold", 0, tw2)
		if putting != "": var pq := Rect2(mouse + Vector2(14, 10), Vector2(36, 36)); Kit.tile(self, pq, putting, 1.0, 1.0, Game.test_mode or Game.endless())
	var sale := _at(mouse) if selling() else []; var coins := _value(sale)
	if coins >= 0:
		Kit.box(self, sale[0].grow(3), Color(Kit.RED, 0.25), Kit.RED, 3, 11); var st := "+" + Kit.num(coins); var sr := Rect2(mouse + Vector2(-Kit.width(st, 17, "num") - 40.0, 4), Vector2(Kit.width(st, 17, "num") + 34.0, 26))
		Kit.box(self, sr, Kit.INK, Kit.SUN, 2, 9); draw_texture_rect(Icons.tex("coin"), Rect2(sr.position + Vector2(6, 5), Vector2(16, 16)), false); Kit.text(self, sr.position + Vector2(26, 19), st, 17, Kit.SUN, "num")
	if kb:
		var fa := _at(mouse); if not fa.is_empty() and fa[1] in NAV: Kit.box(self, fa[0].grow(5), Color(0, 0, 0, 0), Color.WHITE, 3, 12)
	if _carrying() and not plan.is_empty(): pass      # it already lies in the row
	elif drag.has("cast"):
		if _carrying():
			var ids := _group(); var w2 := ids.size() * 44.0 + 8.0; var g := Rect2(Vector2(clampf(mouse.x - w2 * 0.5, 4.0, maxf(S.x - w2 - 4.0, 4.0)), mouse.y - 26), Vector2(w2, 52)); Kit.box(self, Rect2(g.position + Vector2(4, 10), g.size), Color(0, 0, 0, 0.45), Color(0, 0, 0, 0), 0, 14); Kit.box(self, g, Color("2a1f55"), Kit.SUN, 2, 12)
			for k in ids.size(): Kit.tile(self, Rect2(g.position + Vector2(6 + k * 44, 6), Vector2(40, 40)), ids[k], 1.0)
	elif _carrying():
		var r := Rect2(mouse - Vector2(27, 27), Vector2(54, 54)); Kit.box(self, Rect2(r.position + Vector2(4, 10), r.size), Color(0, 0, 0, 0.45), Color(0, 0, 0, 0), 0, 14)
		if drag.has("drink"): Kit.box(self, r, Color("2a1f55"), Game.DRINKS[drag.drink][2], 3, 14); draw_texture_rect(Icons.tex(drag.drink), r.grow(-8), false)
		elif drag.has("pot"): Kit.box(self, r, Color("2a1f55"), Mods.RARITY_COLOR[drag.pot.rar], 3, 14); draw_texture_rect(Icons.tex(Icons.pot(drag.pot)), r.grow(-8), false)
		else: Kit.tile(self, r, drag.id, 1.0, 1.0, Game.test_mode or Game.endless())
	elif not tip.is_empty() and drag.is_empty() and (calm or still < 2.0 or Game.player.velocity.length() < 1.0): _tooltip(S, D.position.x)      # walking with an idle mouse: give the view back
	if _carrying() and _outside() and not Game.free_build():
		var gs := Loc.t("Hand it to your team") if not Game.puppets.is_empty() else Loc.t("Put it on the ground"); var gw2 := Kit.width(gs, 16, "bold") * 0.5 + 8.0
		Kit.text(self, Vector2(clampf(mouse.x, gw2, S.x - gw2), mouse.y + 52.0 if mouse.y < S.y - 64.0 else mouse.y - 38.0), gs, 16, Color.WHITE, "bold", 1, 0.0, 6)

func _weather(p: Vector2, room: float) -> float:
	## The weather outside, with the ring running down. Hover for what it does. Returns its width.
	var W := Weather.I; var b := W.at_biome; if b < 0: return 0.0
	var k: String = W.kind[b]; var d: Dictionary = Weather.K[k]; var n := Loc.t(d.n); var w := 40.0 if calm or Kit.width(n, 12, "bold") > room - 52.0 else minf(52.0 + Kit.width(n, 15, "bold"), room); var q := Rect2(p, Vector2(w, 36)); var on := _hot(q) and drag.is_empty(); var h := _hv("wx", on); var c := p + Vector2(19, 18)
	Kit.box(self, q, Kit.q(Color(Color("241a52").lerp(d.c.darkened(0.6), h), 0.9)), Kit.q(Color(d.c, 0.25 + 0.75 * h)), 2, 18); draw_texture_rect(Icons.tex("w_" + k), Rect2(c - Vector2(11, 11), Vector2(22, 22)), false)
	if W.left[b] < 1e5: draw_arc(c, 15, -PI * 0.5, -PI * 0.5 + TAU * clampf(W.left[b] / 120.0, 0.0, 1.0), 32, d.c, 2.5, true)      # the practice room keeps what you chose
	if w > 41.0: Kit.text(self, p + Vector2(40, 23), n, 15, d.c.lightened(0.35), "bold", 0, w - 52.0)
	if on: tip = {"wx": k, "left": W.left[b], "next": W.next[b]}
	return w

func _friends(dock: float) -> void:
	## Name cards open into what that player carries. One at a time.
	var cards: Dictionary = Game.ui.hud.cards
	var bot := MateUi.by_id(friend); if friend != 0 and not ((bot or Game.puppets.has(friend)) and cards.has(friend)): friend = 0
	for id in cards:
		if not Game.puppets.has(id) and MateUi.by_id(id) == null: continue
		var q: Rect2 = cards[id]; areas.append([q, "friend", id]); var h := _hv("fr%d" % id, _hot(q) and drag.is_empty()); if h > 0.02: Kit.box(self, q, Color(1, 1, 1, 0.07 * h), Color(1, 1, 1, 0.8 * h), 2, 10)
		Kit.tri(self, Vector2(q.end.x - 14, q.end.y - 16), 6.0, PI if friend == id else 0.0, Color(1, 1, 1, 0.5 + 0.5 * h))
	if friend == 0: return
	var c: Rect2 = cards[friend]; var col: Color = Game.HERO_COLORS[(bot if bot else Game.puppets[friend]).color % Game.HERO_COLORS.size()]; var x := c.end.x + 10.0; var w := clampf(dock - x - 14.0, 300.0, 430.0); var per := maxi(int((w - 34.0) / 45.0), 5); var ps: Array = _packed(bot) if bot else Game.peer_powers.get(friend, []); var pk: Array = (bot.perks if bot else Game.peer_perks.get(friend, [])).filter(func(k): return Game.PERKS.has(k))
	var h := 48.0; for p in ps: h += 84.0 + ceili(maxi(p.slots.size() + gift_tiles(p.pot).size(), 1) / float(per)) * 45.0
	if not pk.is_empty(): h += 34.0 + ceili(pk.size() / float(per + 1)) * 40.0
	var r := Rect2(x, clampf(c.position.y, 10.0, maxf(size.y - h - 10.0, 10.0)), w, h); Kit.plate(self, r, col, Color(Kit.PANEL, 0.95), 12); areas.append([r, "friendbox", 0]); Kit.text(self, r.position + Vector2(24, 32), Loc.f("{0}'s powers", [bot.pname if bot else Game.name_of(friend)]), 20, Color.WHITE, "head", 0, w - 40); var y := r.position.y + 46.0
	for i in ps.size():
		if not ps[i].has("rech"):
			var fp := Power.new(ps[i].pot, ps[i].slots); fp.tidy = pk.has("filing"); if ps.size() == 2: fp.other = ps[1 - i].slots
			ps[i]["rech"] = _span(fp.clock().slice(2))
		var pot: Dictionary = ps[i].pot; var rc: Color = Mods.RARITY_COLOR[clampi(int(pot.rar), 0, 5)]; var q := Rect2(r.position.x + 24, y, 40, 40); areas.append([q, "look", 0]); var on := _hot(q) and drag.is_empty(); Kit.box(self, q, Color("241a52"), Kit.q(rc.lerp(Color.WHITE, 0.7 if on else 0.0)), 2, 10); draw_texture_rect(Icons.tex(Icons.pot(pot)), q.grow(-5), false); if on: tip = {"pot": pot, "by": r}
		Kit.key(self, q.position + Vector2(-9, 4), "LMB" if i == 0 else "RMB"); Kit.text(self, Vector2(q.end.x + 12, y + 18), Loc.pot(str(pot.name)), 17, rc.lightened(0.15), "head", 0, w - 100); if pot.get("shuffle", false): Kit.mixed(self, Vector2(q.end.x - 2, q.position.y + 2), 8.0)
		Kit.stats(self, Vector2(q.end.x + 12, y + 36), attrs(pot, ps[i].rech), w - 92, 13); y += 48
		var n: Array = _in_short(MateKit.shown(bot, i, _sums[i][1], _sums[i][0]) if bot else Game.peer_sums(friend)[i]); var nw: float = Kit.text(self, Vector2(r.position.x + 24, y + 13), n[0], 20, n[2], "num"); Kit.text(self, Vector2(r.position.x + 32 + nw, y + 12), n[1], 13, Kit.DIM, "bold", 0, w - 56 - nw); y += 22
		var sl: Array = ps[i].slots; var gf := gift_tiles(pot); var f := gf.size(); var cell := func(k: int) -> Rect2: return Rect2(r.position.x + 24 + (k % per) * 45.0, y + int(k / float(per)) * 45.0, 40, 40)
		for k in f: var t: Rect2 = cell.call(k); areas.append([t, "look", 0]); var o := _hot(t) and drag.is_empty(); Kit.gift(self, t, gf[k], 1.0 if o else 0.0); if o: tip = {"id": gf[k][0], "by": r, "word": ps[i].get("grow", {}).get(Mods.base(gf[k][0]), gf[k][0]), "gift": true} if gf[k][0] != "" else {"gifts": gf[k][2], "by": r}
		for k in sl.size(): var t: Rect2 = cell.call(k + f); if sl[k] != "": areas.append([t, "look", 0])
		for k in sl.size(): var t: Rect2 = cell.call(k + f); var o: bool = sl[k] != "" and _hot(t) and drag.is_empty(); Kit.tile(self, t, sl[k], 1.0 if o else 0.0, 1.0, Game.test_mode or pk.has("buffet")); Kit.grown(self, t, ps[i].get("grow", {}).get(Mods.base(sl[k]), "")); if o: tip = {"id": sl[k], "by": r, "endless": Game.test_mode or pk.has("buffet"), "word": ps[i].get("grow", {}).get(Mods.base(sl[k]), sl[k])}
		y += ceili(maxi(sl.size() + f, 1) / float(per)) * 45.0 + 14.0
	if ps.is_empty(): Kit.text(self, r.position + Vector2(24, 60), Loc.t("Nothing to see yet."), 14, Kit.DIM, "bold")
	if pk.is_empty(): return
	Kit.text(self, Vector2(r.position.x + 24, y + 14), Loc.t("Perks"), 15, Kit.SUN, "head"); y += 24
	for k in pk.size(): var t := Rect2(r.position.x + 24 + (k % (per + 1)) * 40.0, y + int(k / float(per + 1)) * 40.0, 34, 34); areas.append([t, "look", 0]); var o := _hot(t) and drag.is_empty(); Kit.box(self, t, Color("241a52"), Color(OverUi.tint(pk[k]), 1.0 if o else 0.6), 2, 9); draw_texture_rect(Icons.tex(OverUi.icon(pk[k])), t.grow(-6), false); if o: tip = {"perk": pk[k], "by": r, "mate": bot != null}

var _packs := {}; var _sums := []      # what an AI teammate carries, worked out again only when that changes
func _packed(m: Mate) -> Array:
	var k := hash([m.pid, m.powers.map(func(p): return [p.pot, p.slots, p.grow, p.regen_mult]), m.perks])
	if _packs.get("k") != k: _packs = {"k": k, "l": m.powers.map(func(p): return {"pot": p.pot, "slots": p.slots, "grow": p.grow})}; _sums = m.powers.map(func(p): return [p.boost.dm, p.sustained()])      # how strong it is right now comes on top, see MateKit.shown
	return _packs.l

static func _cents(v: float) -> String: return str(snappedf(v, 0.01)) if v < 100.0 else Kit.num(v)      # small steps have to show

func _tip_at(w: float, h: float, dock: float) -> Vector2:
	## Beside the dock, never over what is being edited; or beside a friend's card.
	var S := size; if tip.has("by"): return Vector2(minf(tip.by.end.x + 10.0, S.x - w - 10.0), clampf(mouse.y - 40.0, 10, maxf(S.y - h - 10, 10)))
	var x := dock - w - 14.0 - why_w(); if x < 10.0: x = minf(10.0, dock - w - 14.0) if why_w() > 0.0 else dock - w - 14.0      # nor over the explanation, as far as there is room
	return Vector2(x, clampf(mouse.y - 40.0, 10, S.y - h - 10))

static func _in_short(ss: Dictionary) -> Array:
	## What a power does, in one number: [the number, what it says, its colour].
	if ss.dmg < 0.5 and ss.heal > 0.05: return [Kit.num(roundf(ss.heal)) if ss.heal >= 10.0 else "%.1f" % ss.heal, Loc.t("Healing per second"), Kit.MINT]
	if ss.dmg < 0.5 and not ss.tags.is_empty(): return ["-", Loc.t(Why.TAGS[ss.tags.keys()[0]]), Kit.SUN]      # it does something, only not damage
	return [Kit.num(roundf(ss.dmg)), Loc.t("Damage per second"), Kit.SUN]

func _panel(i: int, r: Rect2, seat: int) -> void:
	var pw: Power = Game.powers[i]; var pot: Dictionary = pw.pot; var rc: Color = Mods.RARITY_COLOR[pot.rar]; var lc: Color = Kit.HOT if seat == 0 else Kit.ICE; var inside := _hot(r); var tall := r.size.y > 165.0
	if inside: focus = i
	var lifted: bool = drag.get("card", -1) == i; var head := Rect2(r.position, Vector2(r.size.x, 90.0 if tall else 62.0)); var hh := _hv("head%d" % i, lifted or (_hot(head) and drag.is_empty()))
	if lifted: Kit.box(self, Rect2(r.position + Vector2(5, 9), r.size), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0), 0, 12)
	Kit.plate(self, r, lc, Color(Kit.PANEL.lightened(0.07 * hh), 0.9 + 0.1 * hh), 12); areas.append([r, "panel", i]); areas.append([head, "head", i])
	if hh > 0.02: Kit.box(self, Rect2(r.get_center().x - 24 - 6 * hh, r.position.y + 5, 48 + 12 * hh, 4), Color(1, 1, 1, 0.8 * hh), Color(0, 0, 0, 0), 0, 2)      # grip
	# core
	var ps := Rect2(r.position + Vector2(24, 12), Vector2(46, 46)); var phot := (_hot(ps) and drag.is_empty()) or (drag.has("pot") and _carrying() and inside); var ph := _hv("pot%d" % i, phot)
	Kit.box(self, ps.grow(ph * 3), Color("241a52"), Kit.q(rc.lerp(Color.WHITE, ph)), 3, 12); draw_texture_rect(Icons.tex(Icons.pot(pot)), ps.grow(-6), false); areas.append([ps, "potslot", i])
	if _hot(ps) and drag.is_empty(): tip = {"pot": pot}
	Kit.key(self, ps.position + Vector2(-9, 5), "LMB" if seat == 0 else "RMB")
	if pot.shuffle and not pw.tidy: var mq := Rect2(ps.end - Vector2(13, 13), Vector2(20, 20)); Kit.mixed(self, mq.get_center(), 10.0); if _hot(mq) and drag.is_empty(): tip = {"attr": Loc.t("Shuffled: every round has another order"), "r": mq}
	var x := r.position.x + 84; var y := r.position.y + 33
	Kit.text(self, Vector2(x, y + (9 if tall else 0)), Loc.pot(pot.name), 21, rc.lightened(0.15), "head", 0, maxf(r.size.x - 210.0, 110.0))
	# what it does, in one number
	var hide: bool = i == 0 and guess.get("stage", 0) == 1
	var pv := pw.preview(); var ss := pw.sustained(); var heals: bool = ss.dmg < 0.5 and ss.heal > 0.05; var now: float = ss.heal if heals else ss.dmg
	if dps[i] >= 0.0 and absf(now - dps[i]) > 0.5: delta[i] = now - dps[i]; delta_t[i] = 0.0
	if was[i].is_empty(): was[i] = ss
	elif not is_same(was[i], ss):
		if absf(ss.dmg - was[i].dmg) > 0.05 or absf(ss.pack - was[i].pack) > 0.05 or absf(ss.round - was[i].round) > 0.05 or absf(ss.time - was[i].time) > 0.004: change[i] = [Why.split(was[i], ss), ss.dmg - was[i].dmg, ss.pack - was[i].pack]
		was[i] = ss
	var odd: String = ss.tags.keys()[0] if now < 0.5 and not ss.tags.is_empty() else ""      # it does something, only not damage
	_compare(i, pw, pv, ss, heals or odd != "" or hide)
	dps[i] = now; var rx := r.end.x - 16
	var close: bool = ss.tags.has("close") and pw.slots.any(func(id): return id != "" and pw.word_of(id).get("kind", "") in Mods.HAND_KINDS)
	if close and not hide and _hot(Rect2(rx - 138, y - 25, 140, 54)):
		tip = {"attr": Loc.f("DPS on hit under 5 m  {0}    |    5 m or more  {1}", [Kit.num(roundf(now)), Kit.num(roundf(pw.distant_damage()))]), "r": Rect2(rx - 138, y - 25, 140, 54)}
	Kit.text(self, Vector2(rx, y + 5), "?" if hide else ("-" if odd != "" else (Kit.num(roundf(now)) if now >= 10.0 or not heals else "%.1f" % now)), 34, Kit.MINT if heals else Kit.SUN, "num", 2, 110)
	if delta_t[i] < 2.2 and not hide and versus[i].is_empty(): var good: bool = delta[i] > 0; var dc := Color(Kit.MINT if good else Kit.RED, smoothstep(2.2, 1.6, delta_t[i])); var dw := Kit.text(self, Vector2(rx, y + 23), Kit.plus(roundf(delta[i])), 16, dc, "num", 2); Kit.tri(self, Vector2(rx - dw - 11, y + 17), 6.0, -PI * 0.5 if good else PI * 0.5, dc)
	else: Kit.text(self, Vector2(rx, y + 22), Loc.t(Why.TAGS[odd]) if odd != "" else (Loc.t("Healing per second") if heals else (Loc.t("Close-range DPS") if close else Loc.t("Damage per second"))), 13, Kit.DIM, "bold", 2, 140)
	# what the mana allows. What is wrong with single modules is marked on them
	if pv.is_empty(): Kit.text(self, Vector2(x, y + (52 if tall else 21)), Loc.t("Nothing to cast yet. Drop a shot in here."), 14, Kit.RED, "bold", 0, r.size.x - 236)
	elif not hide: WhyUi.mana(self, Rect2(r.position + Vector2(24, 68), Vector2(r.size.x - 40, 18)) if tall else Rect2(x, y + 9, r.size.x - 220, 18), pw)
	# slots
	var gf := gift_tiles(pot); var bar := 12.0 if not gf.is_empty() else 0.0      # what it always casts comes first, and nothing moves it
	var n: int = pot.cap; var y0 := r.position.y + (98.0 if tall else 66.0); var gapx := 0.0; var sz := 0.0; var per := n; var lines := 1
	for l in range(1, 5 if _long(pot) else 2):      # as many lines as make the slots biggest
		var c := ceili(n / float(l)); var w := c + gf.size(); var g := 8.0 if w <= 12 else (5.0 if w <= 17 else 2.0); var s := minf(minf(48.0, (r.size.x - 40.0 - bar + g) / w - g), (r.end.y - 30.0 - y0 + LINE) / l - LINE if l > 1 else 48.0)
		if s > sz: sz = s; gapx = g; per = c; lines = l
	var left := r.position.x + 24; var x0 := left + gf.size() * (sz + gapx) + bar; var y1 := y0 + (lines - 1) * (sz + LINE)      # the top of the last line
	var at := _seat.bind(i)
	seats[i] = [x0, sz + gapx, y0, sz, per, sz + LINE, lines]; var next: bool = not plan.is_empty() and plan.rows.has(i); var row: Array = plan.rows[i] if next else pw.slots
	var gs := Why.groups(pw) if not hide and not _carrying() else []; var mixed: bool = pot.shuffle and not pw.tidy
	var saying: bool = not gs.is_empty() and _useless(gs[0]) and not (inside or kb or not drag.is_empty() or coach() != "")      # a sentence needs the line below the slots
	var over := -1; if inside and drag.is_empty() and not hide: for k in n: if pw.slots[k] != "" and _hot(at.call(k)): over = k
	var dead := {}; for g in gs: if g.k == "mana" and g.pct >= 100.0: for s in g.slots: dead[s] = true      # never paid, so never seen
	var show := _show(i, pw, pv, dead, over, inside and drag.is_empty() and not hide) if not mixed else _show(i, pw, pw.deal(dealt[i]), dead, -1, inside and drag.is_empty() and not hide and over < 0 and not pv.is_empty(), true)
	var gh := -1
	for k in gf.size():
		var q := Rect2(left + k * (sz + gapx), y0, sz, sz); var h := _hot(q) and drag.is_empty(); areas.append([q, "gift", [i, k]]); if h: gh = k
		if h: tip = {"id": gf[k][0], "gift": true} if gf[k][0] != "" else {"gifts": gf[k][2]}
	if gh >= 0 and not hide and gf[gh][0] != "" and not Mods.is_shot(Mods.get_mod(gf[gh][0])):      # it is for every shot of a cast, but not for what a trigger sets off
		show.lit = {}; show.from = {}; show.arrows = []; show.fire = -1.0; show.cool = 0.0; show.on = -1; for g in pv: for t in g.trace: if t[1] == 0 and t[0] >= 0 and Mods.is_shot(pw.card(t[0])): show.lit[t[0]] = true
	for k in gf.size(): Kit.gift(self, Rect2(left + k * (sz + gapx), y0, sz, sz), gf[k], _hv("g%d_%d" % [i, k], k == gh), 0.35 if gh < 0 and not show.lit.is_empty() and over >= 0 else 1.0)
	if bar > 0.0: draw_line(Vector2(x0 - (bar + gapx) * 0.5, y0 + 5), Vector2(x0 - (bar + gapx) * 0.5, y0 + sz - 5), Color(Kit.SUN, 0.55), 2.0)
	if not hide and not mixed and not next: _frames(i, pw, pv, at, show)
	if next and plan.i == i: for q in _spread(i, plan.s, plan.s + plan.n - 1): Kit.box(self, q.grow(4), Color(Kit.SUN, 0.25), Kit.SUN, 3, 11)
	for k in n:
		var q: Rect2 = at.call(k); var h := _hot(q); var car := drag.has("id") and _carrying(); var src: bool = not next and (drag.get("from", []) == [i, k] or drag.has("cast") and _carrying() and drag.cast[0] == i and k >= drag.cast[1] and k <= drag.cast[2]); var id: String = row[k]
		var hv := _hv("s%d_%d" % [i, k], h and (car or id != "")); if car and id == "": hv = maxf(hv, 0.35 + 0.15 * sin(open_t * 7.0))
		var out: bool = not peek.is_empty() and k >= int(peek.cap) and id != "" and (inside or not drag.has("pot")) and not is_same(peek, pot)
		var back: bool = not show.lit.is_empty() and not show.lit.has(k) and not show.from.has(k) and k != over
		Kit.tile(self, q, id, hv, 0.3 if (src and _carrying()) or out else (0.35 if back else 1.0), Game.test_mode or Game.endless()); Kit.grown(self, q, Game.grow.get(Mods.base(id), "")); areas.append([q, "slot", [i, k]])
		if show.lit.has(k) or show.from.has(k): Kit.box(self, q.grow(1), Color(0, 0, 0, 0), Kit.SUN if show.lit.has(k) else Color.WHITE, 3, 10)
		if out: Kit.box(self, q.grow(2), Color(0, 0, 0, 0), Kit.RED, 3, 10); draw_line(q.position + Vector2(8, 8), q.end - Vector2(8, 8), Kit.RED, 4.0, true)
		if id != "" and h and drag.is_empty(): tip = {"id": id, "at": [i, k]} if not hide else {"id": id}
	if hide: Kit.text(self, Vector2(left, y1 + sz + 30), Loc.t("How many shots will the first cast fire?"), 15, Kit.SUN, "bold", 0, r.size.x - 44); return
	# only what needs a look is marked: a frame around what mana does not reach, a sign on the rest
	for g in gs:
		if g.k == "wait" or g.k == "mana" and not _useless(g): continue
		elif g.k == "mana": for q in _runs(pw, g.slots): for b in _spread(i, q[0], q[1]): Kit.box(self, b.grow(2), Color(0, 0, 0, 0), WhyUi.COL[Why.NOT], 3, 10)
		else: for k in g.slots: WhyUi.mark(self, at.call(k).position + Vector2(sz - 5, 5), Why.NOT if g.k == "idle" else Why.PARTLY)
	var many := {}; for g in pv: for q in g.fan: if q[3]: many[q[1][0]] = maxi(many.get(q[1][0], 0), q[2])
	if next or over < 0: many.clear()
	for k in many:      # how often, on the module itself
		var t := "×%d" % many[k]; var w := Kit.width(t, 13, "num") + 8.0; var p: Vector2 = at.call(k).end + Vector2(3.0 - w, -14); Kit.box(self, Rect2(p, Vector2(w, 17)), Kit.q(Kit.INK), Color.WHITE, 2, 6); Kit.text(self, p + Vector2(w * 0.5, 13), t, 13, Color.WHITE, "num", 1)
	if mixed: _turns(pw.deal(dealt[i]), at, show)
	_arrows(pw, at, show, over)
	if show.cool > 0.0: var a: Rect2 = _spread(i, 0, n - 1)[0]; draw_rect(Rect2(a.position.x, a.position.y - 9.0, a.size.x * show.cool, 3), Kit.ICE)      # the recharge running down
	# one sentence below: what the module under the mouse does to the others, or what is wrong
	var ly := y1 + sz + 23.0; var lw := r.size.x - 44.0
	if over < 0 and _hot(head) and drag.is_empty() and not saying and pw.slots.any(func(id): return id != ""): Kit.keys(self, Vector2(left, ly - 5), [[Pad.cap("clear"), Loc.t("Everything back to the bag")]], 1.0, 0, 13)
	elif over >= 0 and not mixed: Kit.text(self, Vector2(left, ly), _scope(pw, pv, over), 14, Color.WHITE, "bold", 0, lw)
	elif not versus[i].is_empty() and over < 0: _versus_line(versus[i], Vector2(left, ly), lw)
	elif saying:
		var g: Dictionary = gs[0]; var s := WhyUi.short(g) if g.k == "mana" else WhyUi.say(pw, g.why); var w := minf(Kit.width(s, 14, "bold"), lw); var col: Color = WhyUi.COL[Why.NOT]
		Kit.text(self, Vector2(minf(at.call(g.slots[0]).position.x, left + lw - w), ly), s.get_slice("\n", 0), 14, col, "bold", 0, w)

const LINE := 14.0             # between two lines of slots
const LONG := 18               # more than this, and one line would make them too small to use
static func _long(pot: Dictionary) -> bool: return int(pot.cap) + gift_tiles(pot).size() > LONG
func _seat(k: int, i: int) -> Rect2: var q: Array = seats[i]; return Rect2(q[0] + (k % q[4]) * q[1], q[2] + floori(k / float(q[4])) * q[5], q[3], q[3])
func _spread(i: int, a: int, b: int) -> Array:
	## The slots from a to b of power i as rectangles, one for each line they are on.
	var out := []; var per: int = seats[i][4]
	while a <= b: var e := mini(b, (floori(a / float(per)) + 1) * per - 1); out.append(_seat(a, i).merge(_seat(e, i))); a = e + 1
	return out
func _line(i: int, y: float) -> int: var q: Array = seats[i]; return clampi(floori((y - q[2] + LINE * 0.5) / q[5]), 0, q[6] - 1)      # the line of power i closest to this height
func _along(i: int, y: float) -> float: return _line(i, y) * seats[i][4] + (mouse.x - seats[i][0]) / seats[i][1]      # how far along its row the mouse is, in slots, counted from the left edge of the first one

static func _useless(g: Dictionary) -> bool: return g.k == "idle" or g.k == "mana" and g.pct >= 100.0      # something to act on, not just to know

func _compare(i: int, pw: Power, pv: Array, ss: Dictionary, quiet: bool) -> void:
	## One edit can cost a single target and pay off on a group, or the other way round. Then one number with one arrow would mislead,
	## so the line below the slots shows both until the next edit of this power. quiet: healing, something that is not damage, or hidden.
	var key := pw._key(); var a: Dictionary = seen[i]; if a.get("key", 0) == key: return
	var five := Why.crowd(pw); var one := 0.0; var all := 0.0; var sets := 0.0
	for g in pv: one += g.est.dmg; all += g.est.pack; sets += g.est.sets[1]
	var b := {"key": key, "sig": hash([pw.pot, pw.slots]), "one": ss.dmg, "five": five.pack, "sets": sets, "reach": all / one if one > 0.01 else 0.0, "ss": ss}
	seen[i] = b
	if a.is_empty() or a.sig == b.sig: return      # the conditions in the practice room, or the other power: no edit of this one
	versus[i] = {} if quiet else _versus(a, b, pw)

static func _versus(a: Dictionary, b: Dictionary, pw: Power) -> Dictionary:
	## Both numbers and what did it, or nothing when they agree: both went the same way by about as much.
	var s0: float = a.one; var s1: float = b.one; var p0: float = a.five; var p1: float = b.five; var ds := s1 - s0; var dp := p1 - p0
	var moved := func(d: float, from: float) -> bool: return absf(d) > maxf(0.5, absf(from) * 0.02)
	var against: bool = moved.call(ds, s0) and moved.call(dp, p0) and ds * dp < 0.0
	var apart: bool = absf(dp) > 0.5 and absf(log((p1 + 1.0) / (p0 + 1.0)) - log((s1 + 1.0) / (s0 + 1.0))) > log(1.1)
	if not (against or apart): return {}
	var why := PackedStringArray(); var n := func(v: float) -> String: return str(roundi(v)) if absf(v - roundf(v)) < 0.05 else "%.1f" % v
	if absf(b.sets - a.sets) > 0.5: why.append(Loc.f("Payload {0} → up to {1} times", [n.call(a.sets), n.call(b.sets)]) if b.sets > a.sets else Loc.f("Payload {0} → {1} times", [n.call(a.sets), n.call(b.sets)]))
	elif absf(b.reach - a.reach) > 0.05 * maxf(a.reach, 1.0) and a.reach > 0.0 and b.reach > 0.0: why.append(Loc.f("Group multiplier ×{0} → ×{1}", ["%.1f" % a.reach, "%.1f" % b.reach]))
	if moved.call(ds, s0) and (why.is_empty() or against): why.append(_cause(a.ss, b.ss))
	var fist := pw.slots.any(func(s): return s != "" and Mods.melee(pw.word_of(s)))
	return {"one": [s0, s1], "five": [p0, p1], "why": " · ".join(why), "fist": fist}

static func _cause(a: Dictionary, b: Dictionary) -> String:
	## The biggest of the three parts damage per second is made of, as it was and as it is.
	var f: Array = Why.split(a, b); f.sort_custom(func(x, y): return absf(x[3]) > absf(y[3])); var q: Array = f[0]
	match q[0]:
		"time": return Loc.t("Time for a round") + " " + Loc.f("{0} s", ["%.2f" % q[1]]) + " → " + Loc.f("{0} s", ["%.2f" % q[2]])
		"keep": return Loc.t("What mana allows") + " %d%% → %d%%" % [roundi(q[1] * 100.0), roundi(q[2] * 100.0)]
	return Loc.t("Damage a round") + " " + WhyUi.amount(q[1]) + " → " + WhyUi.amount(q[2])

func _versus_line(v: Dictionary, p: Vector2, w: float) -> void:
	## One target 30→26 | Five in all 30→57 · what did it. Each in its own colour: which way it went.
	var col := func(d: float) -> Color: return Kit.MINT if d > 0.5 else (Kit.RED.lightened(0.15) if d < -0.5 else Color.WHITE)
	var parts := [[Loc.f("One target {0}→{1}", [Kit.num(roundf(v.one[0])), Kit.num(roundf(v.one[1]))]), col.call(v.one[1] - v.one[0])], ["  |  ", Kit.DIM], [Loc.f("Five in all {0}→{1}", [Kit.num(roundf(v.five[0])), Kit.num(roundf(v.five[1]))]), col.call(v.five[1] - v.five[0])]]
	var x := p.x; for q in parts: x += Kit.text(self, Vector2(x, p.y), q[0], 14, q[1], "bold")
	if v.why != "" and p.x + w - x > 40.0: x += Kit.text(self, Vector2(x, p.y), "  ·  ", 14, Kit.DIM, "bold"); Kit.text(self, Vector2(x, p.y), v.why, 14, Color(1, 1, 1, 0.85), "bold", 0, p.x + w - x)
	var box := Rect2(p.x, p.y - 16.0, w, 22.0)
	if _hot(box) and drag.is_empty(): tip = {"attr": Loc.t("Five in all: five packed together 13 m away, every hit landing") + (Loc.t(", fists from up close") if v.fist else "") + ("  ·  " + v.why if v.why != "" else ""), "r": box}

# ------------------------------------------------------------------ which modules play together, and what changes what
const WHEN := {Mods.TRIG_HIT: "After the hit", Mods.TRIG_TIMER: "Later", Mods.TRIG_DEATH: "When it is gone", Mods.TRIG_DRIP: "Again and again"}
const FLY := 0.5; const FIRE := 0.45; const REST := 0.25; const COOL := 0.8      # seconds of one round as it is shown, not as it is

static func spans(l: Array, all: Dictionary) -> Array:
	## Slots in a row as [first, last]. What no cast plays (nothing, or a passive) does not interrupt it.
	var out := []
	for k in l:
		if not out.is_empty() and range(out[-1][1] + 1, k).all(func(s): return not all.has(s)): out[-1][1] = k
		else: out.append([k, k])
	return out

func _frames(i: int, pw: Power, pv: Array, at: Callable, show: Dictionary) -> void:
	## One frame for each cast, from left to right as they come, and one inside for what a trigger sets off. Beside the slots it can be picked up. The only cast there is needs no frame.
	var l := Why.casts(pv); var all := {}; for c in l: for s in c: all[s] = true
	var side: float = clampf((seats[i][1] - seats[i][3]) * 0.5 - 1.0, 0.5, 3.0); var alone := l.size() == 1
	for n in l.size():
		var on: bool = show.on == n; var g: Dictionary = pv[n]; var ss := spans(l[n], all); var col := Kit.SUN if on else Color("8a80b8")
		for k in ss.size():
			var parts := _spread(i, ss[k][0], ss[k][1]); var grips := parts.map(func(a): return a.grow_individual(side, 4, side, 18.0 if _line(i, a.position.y) == seats[i][6] - 1 else LINE - 4.0))
			for q in grips: areas.append([q, "cast", [i, ss[k][0], ss[k][1]]])      # the slots come later and lie on top
			var hv := _hv("cast%d_%d" % [i, ss[k][0]], drag.is_empty() and grips.any(_hot) and not range(ss[k][0], ss[k][1] + 1).any(func(s): return _hot(at.call(s))))
			if not alone or hv > 0.02: var fa := hv if alone else 1.0; for a in parts: Kit.box(self, a.grow_individual(side, 4, side, 4), Kit.q(Color(col, ((0.2 if on else 0.1) + 0.2 * hv) * fa)), Kit.q(Color(col.lerp(Color.WHITE, hv), lerpf(1.0 if on else 0.6, 1.0, hv) * fa)), 2, 11)
			for q in _loaded(g):
				var mine := spans(q[2].filter(func(s): return l[n].has(s) and s >= ss[k][0] and s <= ss[k][1]), all)
				for m in mine:
					var hot: bool = q[2].any(func(s): return show.lit.has(s)); for b in _spread(i, m[0], m[1]): Kit.box(self, b.grow_individual(1, 2, 1, 2), Kit.q(Color(Kit.ICE, 0.24 if hot else 0.13)), Kit.q(Color(Kit.ICE, 0.9 if hot else 0.4)), 1, 9)

static func _loaded(g: Dictionary) -> Array:
	## What each trigger of a cast sets off, all its copies together: [slot, kind, slots].
	var out := []
	for q in g.loads:
		var o := out.filter(func(e): return e[0] == q[0]); if o.is_empty(): o = [[q[0], q[1], []]]; out.append(o[0])
		for s in q[2]: if s != q[0] and not s in o[0][2]: o[0][2].append(s)
	for o in out: o[2].sort()
	return out

static func reel(pv: Array, dead := {}) -> Array:
	## One round as a film: [[cast, trigger depth, when, seconds of flying, arrows, shots], ...], the last one for the recharge. Long rounds run faster.
	var out := []; var t := 0.0
	for n in pv.size():
		var g: Dictionary = pv[n]; if g.trace.any(func(q): return dead.has(q[0])): continue
		var lv := {}; for q in g.trace: if not lv.has(q[0]): lv[q[0]] = q[1]
		var fired := {}; for q in g.links: if q[2] in ["mod", "load", "draw"]: fired[q[1]] = true
		for d in range(mini(lv.values().max() if not lv.is_empty() else 0, 3) + 1):
			var here: Array = lv.keys().filter(func(s): return s >= 0 and lv[s] == d); var ar: Array = g.links.filter(func(q): return q[1] in here and (q[2] == "mod" or q[2] == "load" and d > 0)); if here.is_empty(): continue
			var f := FLY if not ar.is_empty() else 0.0; out.append([n, d, t, f, ar, here]); t += f + FIRE
		t += REST
	out.append([-1, 0, t, 0.0, [], []]); t += COOL
	var fast := maxf(t / 8.0, 1.0); for q in out: q[2] /= fast; q[3] /= fast
	return [out, t / fast, fast]

func _show(i: int, pw: Power, pv: Array, dead: Dictionary, over: int, live: bool, again := false) -> Dictionary:
	## What is lit right now: around the module under the mouse, or wherever the film is. {lit, from, on: the cast, arrows, k: how far they flew, fire, cool, playing}. again: a shuffled row goes on with its next order.
	var out := {"lit": {}, "from": {}, "on": -1, "arrows": [], "k": 1.0, "fire": -1.0, "cool": 0.0, "playing": false}; var key := pw._key()
	if not live or over >= 0 or film[i][1] != key: film[i] = [-0.4, key]      # from the start, a moment after the mouse came to rest
	if over >= 0:
		for g in pv.size():
			for q in pv[g].links:
				if q[0] == over or q[1] == over and q[2] in ["mod", "load", "copy"]:
					if not q in out.arrows: out.arrows.append(q)
					if q[0] == over: out.lit[q[1]] = true
					else: out.from[q[0]] = true
			if out.on < 0 and pv[g].trace.any(func(t): return t[0] == over): out.on = g
		if not out.arrows.is_empty() and out.lit.is_empty(): out.lit[over] = true
		return out
	if not live or pv.is_empty(): return out
	film[i][0] += dt; var t: float = film[i][0]; var fl := reel(pv, dead); out.playing = t >= 0.0 and t < fl[1]
	if again and t >= fl[1]: film[i][0] = -0.4; dealt[i] += 1
	if not out.playing: return out
	for q in fl[0]:
		if t < q[2]: break
		var u: float = t - q[2]; out.on = q[0]; out.lit = {}; out.from = {}; out.arrows = []; out.fire = -1.0
		if q[0] < 0: out.cool = 1.0 - clampf(u * fl[2] / COOL, 0.0, 1.0); break
		for s in q[5]: if Mods.is_shot(pw.card(s)): out.lit[s] = true
		if out.lit.is_empty(): for s in q[5]: out.lit[s] = true
		if u < q[3]: out.arrows = q[4]; out.k = u / q[3]; for a in q[4]: out.from[a[0]] = true
		else: out.fire = clampf((u - q[3]) * fl[2] / FIRE, 0.0, 1.0)
	return out

func _turns(pv: Array, at: Callable, show: Dictionary) -> void:
	## A shuffled row has no frames, because what plays together does not lie together. While it is shown, each module has the number of its cast.
	if not show.playing: return
	var l := Why.casts(pv)
	for c in l.size(): for s in l[c]: var q: Rect2 = at.call(s); var p := Vector2(q.position.x + 5, q.end.y - 5); draw_circle(p, 9.0, Kit.INK, true, -1, true); draw_circle(p, 7.5, Kit.SUN if show.on == c else Color("8a80b8"), true, -1, true); Kit.text(self, p + Vector2(0, 4), str(c + 1), 11, Kit.INK, "num", 1)

func _arrows(pw: Power, at: Callable, show: Dictionary, over: int) -> void:
	## Pointing: an arrow to everything a module does something to. In the film the module itself flies there, and then the shots leave.
	for q in show.arrows:
		var a: Rect2 = at.call(q[0]); var b: Rect2 = at.call(q[1]); var p := a.position + Vector2(a.size.x * 0.5, -2); var e := b.position + Vector2(b.size.x * 0.5, -5); var m := (p + e) * 0.5 - Vector2(0, 20.0 + minf(absf(e.x - p.x) * 0.06, 14.0)); var c: Color = Kit.ICE if q[2] == "load" else (Kit.SUN if q[2] == "mod" else Color.WHITE)
		var way := func(k: float) -> Vector2: return p.lerp(m, k).lerp(m.lerp(e, k), k)
		if over >= 0 or q[2] == "load":
			var pts := PackedVector2Array(); for k in 17: pts.append(way.call(k / 16.0 * (1.0 if over >= 0 else show.k)))
			draw_polyline(pts, Kit.INK, 7.0, true); draw_polyline(pts, c, 3.0, true); Kit.tri(self, pts[-1], 7.0, (pts[-1] - pts[-2]).angle() if pts[-1] != pts[-2] else 0.0, c)
		else: var k: float = 1.0 - pow(1.0 - show.k, 3.0); var s := 26.0; draw_texture_rect(Icons.tex(pw.slots[q[0]]), Rect2(way.call(k) - Vector2(s, s) * 0.5, Vector2(s, s)), false)
	if show.fire >= 0.0: for s in show.lit: if Mods.is_shot(pw.card(s)): var q: Rect2 = at.call(s); draw_texture_rect(Icons.tex(pw.slots[s]), Rect2(q.position + Vector2(q.size.x * 0.5 - 14, -10 - 34.0 * show.fire), Vector2(28, 28)), false, Color(1, 1, 1, 1.0 - show.fire * show.fire))

func _scope(pw: Power, pv: Array, over: int) -> String:
	## The arrows in words.
	var got := {}; var when := Mods.TRIG_HIT
	for g in pv:
		for q in g.links:
			var k: String = q[2] if q[0] == over else ({"mod": "by", "copy": "from"}.get(q[2], "") if q[1] == over else ""); if k == "": continue
			var o: int = q[1] if q[0] == over else q[0]; if not o in got.get_or_add(k, []): got[k].append(o)
		for q in g.loads: if q[0] == over: when = q[1]
	var names := func(l: Array) -> String:
		var c := {}; for s in l: var t := Loc.t(Mods.get_mod(pw.slots[s]).name); c[t] = c.get(t, 0) + 1
		return Loc.t(", ").join(c.keys().map(func(t): return t if c[t] == 1 else "%s ×%d" % [t, c[t]]))
	if got.has("mod"): return Loc.f("Changes {0}", [names.call(got.mod)])
	if got.has("load"): return Loc.t(WHEN[when]) + (": " if Loc.lang == "en" else "：") + names.call(got.load)
	if got.has("copy"): return Loc.f("Copies {0}.", [names.call(got.copy)])
	if got.has("draw"): return Loc.f("Brings out {0}", [names.call(got.draw)])
	if got.has("by"): return Loc.f("Changed by {0}", [names.call(got.by)])
	return Loc.f("Copied by {0}", [names.call(got.from)]) if got.has("from") else ""

static func _runs(pw: Power, l: Array) -> Array:
	## Slots that stand next to each other, as [first, last]. Empty ones in between do not count.
	var out := []
	for k in l:
		if not out.is_empty() and range(out[-1][1] + 1, k).all(func(s): return pw.slots[s] == ""): out[-1][1] = k
		else: out.append([k, k])
	return out

func _more(x: float) -> float:
	## Everything there is to know, for whoever wants it. Ends at x, returns where the next thing may end.
	var on: bool = Game.settings.explain; var t := Loc.t("Hide") if on else Loc.t("Take apart"); var hk := Pad.cap("H"); var tw := Kit.width(t, 15, "bold") + Kit.key_w(hk) - 28.0; var b := Rect2(x - tw - 38, 6, tw + 42, 38); var h := _hv("why", _hot(b) and drag.is_empty()); var c := Color(1, 1, 1, lerpf(0.7, 1.0, maxf(h, float(on))))
	Kit.key(self, Vector2(x - tw - 34, 26), hk, c.a); Kit.text(self, Vector2(x, 31), t, 15, c, "bold", 2); areas.append([b, "why", about if on else focus]); return b.position.x - 18.0

static func _span(a: Array) -> String: return "%.2f s" % a[1] if a[1] - a[0] < 0.005 else "%.2f-%.2f s" % a

func why_w() -> float:
	## How much room the explanation takes beside the dock.
	return why_rect(size.x - dock_w(), size).size.x + 14.0 if visible and Game.settings.explain else 0.0
func why_rect(dock: float, S: Vector2) -> Rect2:
	## The most it may take. It is drawn only as tall as what it has to say.
	var w := minf(520.0, dock - 28.0); var x := dock - 14.0 - w; var low := S.y - (430.0 if coach() != "" and dock >= 430.0 else (84.0 if x > 360.0 else 176.0))
	var top := 14.0; for c: Rect2 in Game.ui.hud.cards.values(): if c.end.x > x: top = maxf(top, c.end.y + 8.0)      # no room beside the name cards: below them
	if me_box().end.x > x: top = maxf(top, own_end())
	return Rect2(x, top, w, low - top)

var tabs := [Rect2(), Rect2()]      # to look at the other power
func _why(dock: float, S: Vector2) -> void:
	var r := why_rect(dock, S); if not Game.settings.explain or r.size.y < 150.0 or (guess.get("stage", 0) == 1 and about == 0): return      # no spoilers while you predict
	var hot := -1; for a in areas: if a[1] == "slot" and a[2][0] == about and _hot(a[0]): hot = a[2][1]
	var q := WhyUi.panel(self, r, about, change[about], why_page, hot, [_hv("whytab0", about != 0 and _hot(tabs[0])), _hv("whytab1", about != 1 and _hot(tabs[1]))]); tabs = q.tabs; areas.append([q.box, "whybox", 0]); for i in 2: areas.append([tabs[i], "whytab", i])
	for l in q.rows: if _hot(l[0]) and drag.is_empty(): tip = {"id": Game.powers[about].slots[l[1]], "at": [about, l[1]]} if l[1] >= 0 else {"pot": Game.powers[about].pot}
	var b: Rect2 = q.foot; var h := _hv("whypage", _hot(b)); var t := Loc.t(["How casting works", "Waits, triggers and damage", "Back to the numbers"][why_page]); var on := why_page < 2; Kit.box(self, b, Kit.q(Color(1, 1, 1, 0.07 + 0.16 * h)), Color(0, 0, 0, 0), 0, 7); areas.append([b, "whypage", 0])
	var tx := b.position.x + (12.0 if on else 28.0); var tw := Kit.text(self, Vector2(tx, b.position.y + 20), t, 14, Color.WHITE, "bold", 0, b.size.x - 44); Kit.tri(self, Vector2(tx + tw + 12 if on else b.position.x + 15, b.position.y + 15), 5.0, 0.0 if on else PI, Color.WHITE)

func _shelf(r: Rect2) -> void:
	Kit.box(self, r, Color(Kit.PANEL, 0.9), Color(0, 0, 0, 0), 0, 12); areas.append([r, "shelf", 0])
	var nt := 10 if Game.free_build() else 8; if filter > CORES and not Game.free_build(): filter = -1
	var names := range(nt).map(func(k): return Loc.t(TABS[k] if k < 7 else ["Potentials", "Perks", "Hidden" if Game.test_mode else "Targets"][k - 7])); var ws := names.map(func(t): return Kit.width(t, 13, "bold")); var room: float = (r.size.x - 24 - 35 - (nt - 1) * 5 - ws.reduce(func(a, b): return a + b, 0.0)) / nt; var tx := r.position.x + 12.0
	for k in nt:
		var tw: float = maxf(ws[k] + room, 20.0); var q := Rect2(tx, r.position.y + 10, tw, 28); tx += tw + 5; var on := filter == k - 1; var c: Color = Color.WHITE if k == 0 else (Mods.TYPE_COLOR[k - 1] if k < 7 else [Kit.VIO.lightened(0.2), Kit.SUN, Kit.HOT][k - 7]); var h := _hv("f%d" % k, _hot(q))
		Kit.box(self, q, Kit.q(c if on else Color(c, 0.14 + 0.2 * h)), Color(0, 0, 0, 0), 0, 7); Kit.text(self, q.get_center() + Vector2(0, 5), names[k], 13, Kit.INK if on else c.lightened(0.35), "bold", 1, tw - 2); areas.append([q, "filter", k - 1])
	var lens := Rect2(r.end.x - 42, r.position.y + 10, 30, 28); seek.button(self, lens, _hv("lens", _hot(lens))); areas.append([lens, "lens", 0]); var low := 0.0
	if seek.on:
		if Game.test_mode: seek.placeholder_text = Loc.t("Search by name, effect or ID") if filter not in [CORES, PERKS] else Loc.t("Search by name or by what it does")
		var sf := Rect2(r.position + Vector2(12, 46), Vector2(r.size.x - 24, 30)); seek.put(sf); areas.append([sf, "seek", 0]); low = 38.0
	var tight := not Game.bag_fits(); var full := Rect2(r.position + Vector2(12, 48), Vector2(r.size.x - 30, r.size.y - 48 - (62.0 if Game.free_build() else (74.0 if tight else 52.0)))); var grid := full.grow_individual(0, -low, 0, 0); var per := maxi(int((grid.size.x + 6) / 52.0), 1); var sz := (grid.size.x + 6) / per - 6.0; var step := Vector2(sz + 6, sz + 6)
	if not Game.free_build():      # every place of the bag in view, as large as that allows. In a very low window it scrolls
		var best := 0.0
		for k in range(8, maxi(int((full.size.x + 6) / 40.0), 8) + 1): var q := minf((full.size.x + 6) / k, (full.size.y + 6) / ceili((Game.bag_size() + 1) / float(k))) - 6.0; if q > best + 0.5: best = q; per = k
		if best < 34.0: per = maxi(int((full.size.x + 6) / 40.0), 1)
		sz = maxf(best, 34.0); step = Vector2((full.size.x + 6) / per, sz + 6)
	var ids := _bag(); var whole: bool = not Game.free_build() and filter < 0 and seek.blank(); var cells := maxi(ids.size(), Game.bag_size()) + 1 if whole else ids.size()      # what is still free is shown as well, and behind it the place where you buy more
	_row_step = step.y
	maxs = maxf(ceili(cells / float(per)) * step.y - 6.0 - grid.size.y, 0.0); scroll = clampf(scroll, 0, maxs); var seen := {}
	for k in cells:
		var q := Rect2(grid.position + Vector2((k % per) * step.x, int(k / per) * step.y - scroll), Vector2(sz, sz)); var edge := minf(q.position.y - grid.position.y, grid.end.y - q.end.y); var a := clampf(1.0 + edge / (sz * 0.5), 0.0, 1.0)
		if edge < -sz * 0.3: continue
		if whole and k == cells - 1: _pocket(q, a, edge > -12.0); continue
		if k >= ids.size(): Kit.box(self, q, Kit.q(Color(1, 1, 1, 0.045 * a)), Color(0, 0, 0, 0), 0, 8); continue
		if Game.free_build() and (filter in [CORES, PERKS] or (Game.practice and filter == TARGETS)): _practice_tile(q, ids[k], a, edge > -12.0); continue
		if ids[k] is int:
			var p: Dictionary = Game.pots[ids[k]]; var on := _hot(q) and drag.is_empty() and edge > -12.0; var hv := _hv("p%d" % ids[k], on); Kit.box(self, q.grow(hv * 2), Kit.q(Color("241a52", a)), Kit.q(Color(Mods.RARITY_COLOR[p.rar].lerp(Color.WHITE, hv), a)), 2, 8); Kit.core(self, q, p, a, false)
			if edge >= -12.0: areas.append([q, "pot", ids[k]]); if on: tip = {"pot": p, "bag": true}
			continue
		var id: String = ids[k]; var h := _hot(q) and drag.is_empty() and edge > -12.0; var nth: int = seen.get(id, 0); seen[id] = nth + 1; Kit.tile(self, q, id, _hv("i%s%d" % [id, nth], h), a, Game.test_mode or Game.endless()); if edge < -12.0: continue
		Kit.grown(self, q, Game.grow.get(Mods.base(id), ""))
		areas.append([q, "inv", id])
		if coach_wants(id): Kit.box(self, q.grow(3), Color(0, 0, 0, 0), Color(Kit.SUN, 0.6 + 0.4 * sin(open_t * 6.0)), 3, 11)
		if Game.fresh.has(id): draw_circle(q.position + Vector2(4, 4), 7, Kit.INK, true, -1, true); draw_circle(q.position + Vector2(4, 4), 4.5, Kit.SUN, true, -1, true)
		if h: tip = {"id": id}; Game.fresh.erase(id)
	if ids.is_empty() and not seek.blank(): Kit.text(self, grid.position + Vector2(6, 24), Loc.t("Nothing matches."), 15, Kit.DIM, "bold")
	elif ids.is_empty() and not Game.free_build(): Kit.wrap(self, grid.position + Vector2(6, 24), Loc.t("No spare potentials yet.") if filter == CORES else Loc.t("Nothing here yet. Monsters sometimes drop what they carry."), grid.size.x - 12, 15, Kit.DIM, "bold")
	if maxs > 0.5: var bh := maxf(grid.size.y * grid.size.y / (grid.size.y + maxs), 30.0); Kit.box(self, Rect2(r.end.x - 11, grid.position.y + scroll / maxs * (grid.size.y - bh), 5, bh), Color(1, 1, 1, 0.4), Color(0, 0, 0, 0), 0, 3)
	if Game.test_mode:
		_test_buttons(r)
		return
	if Game.practice:
		var bw := (r.size.x - 40) / 3.0; var by := r.end.y - 48.0
		for i in 3:
			var q := Rect2(r.position.x + 12 + i * (bw + 8), by, bw, 34); var h := _hv("pb%d" % i, _hot(q)); var on: bool = i == 2 and Game.immortal or i == 0 and Game.in_group(); var c: Color = [Kit.SUN, Kit.RED, Kit.MINT][i]; Kit.box(self, q, Kit.q(c if on else Color(c, 0.16 + 0.3 * h)), Kit.q(Color(c, 0.5 + 0.5 * h)), 2, 9)
			Kit.text(self, q.get_center() + Vector2(0, 5), [Loc.t("Group of five dummies"), Loc.t("Remove all targets"), Loc.t("Nothing hurts you: on") if on else Loc.t("Nothing hurts you: off")][i], 14, Kit.INK if on else Color.WHITE, "bold", 1, bw - 12)
			areas.append([q, ["pack", "sweep", "immortal"][i], 0])
		return
	if tight: Kit.text(self, Vector2(r.position.x + 14 + Kit.text(self, Vector2(r.position.x + 14, r.end.y - 50), "%d / %d" % [Game.bag_used(), Game.bag_size()], 15, Kit.RED, "num") + 10.0, r.end.y - 50), Loc.t("Full. New finds stay on the ground."), 13, Kit.RED.lightened(0.3), "body", 0, r.size.x - 100)
	var can := can_undo()
	if can:
		var uq := Rect2(r.end.x - 12 - 128, r.end.y - 40, 128, 30); var uh := _hv("undo", _hot(uq)); Kit.box(self, uq, Color(1, 1, 1, 0.06 + 0.16 * uh), Kit.q(Color(1, 1, 1, 0.3 + 0.6 * uh)), 2, 8); areas.append([uq, "undo", 0])
		var uk := Kit.key(self, uq.position + Vector2(8, 15), Pad.cap("Z"), 1.0, 13); Kit.text(self, Vector2(uq.position.x + uk + 16, uq.position.y + 20), Loc.t("Undo"), 14, Color.WHITE, "bold", 0, 128 - uk - 24)
	var car := _carrying() and not drag.has("drink"); var ex := _extra()
	var sq := Rect2(r.position.x + 12, r.end.y - 40, r.size.x - 24 - (136 if can else 0), 30); var sh := _hv("scrap", _hot(sq)); Kit.box(self, sq, Kit.q(Color(Kit.RED, 0.12 + 0.35 * sh + (0.12 if car else 0.0))), Kit.q(Color(Kit.RED, 0.4 + 0.6 * sh)), 2, 8); areas.append([sq, "scrap", 0])
	var v := 0
	if car: v = int(Game.pot_price(drag.pot) * 0.3) if drag.has("pot") else _worth(_group() if drag.has("cast") else [drag.id])
	Kit.text(self, sq.get_center() + Vector2(0, 5), Loc.f("Drop here to scrap for {0} coins", [Kit.num(v)]) if car else (Loc.f("Drag here to scrap, or click for {0} extra copies: {1} coins", [ex[0], Kit.num(ex[1])]) if ex[0] > 0 else Loc.t("Drag here to scrap for coins")), 14, Color.WHITE, "bold", 1, sq.size.x - 24)

func _test_buttons(r: Rect2) -> void:
	## Reset one hand without touching the other. Undo works for a reset as well as an ordinary edit.
	var bw := (r.size.x - 40.0) / 3.0
	for i in 3:
		var q := Rect2(r.position.x + 12 + i * (bw + 8), r.end.y - 48, bw, 34)
		var enabled: bool = can_undo() if i == 2 else Game.powers[i].slots.any(func(id): return id != "")
		var c: Color = [Kit.HOT, Kit.ICE, Kit.MINT][i]
		var h := _hv("test%d" % i, enabled and _hot(q))
		Kit.box(self, q, Kit.q(Color(c, 0.14 + 0.3 * h)), Kit.q(Color(c, 0.55 + 0.45 * h if enabled else 0.2)), 2, 9)
		var label := Loc.t(["Clear left", "Clear right", "Undo"][i])
		Kit.text(self, q.get_center() + Vector2(0, 5), label, 14, Color.WHITE if enabled else Kit.DIM, "bold", 1, bw - 12)
		if enabled: areas.append([q, "undo", 0] if i == 2 else [q, "clear_hand", i])

func _pocket(q: Rect2, a: float, live: bool) -> void:
	## The last place of the bag: more of them for coins. It stands out once you need it and can pay.
	var cost := Game.pocket_price(); var can: bool = Game.gold >= cost; var h := _hv("more", live and _hot(q) and drag.is_empty()); var lit: bool = can and not Game.bag_fits()
	Kit.box(self, q.grow(h * 2), Kit.q(Color(Kit.SUN, (0.3 if lit else 0.08) * a + 0.18 * h)), Kit.q(Color(Kit.SUN, (0.9 if lit else 0.3) * a + 0.4 * h)), 2, 8); var c := q.get_center(); var v := a * (1.0 if can else 0.5)
	Kit.text(self, c + Vector2(0, 1), "+%d" % Game.POCKET, 16, Color(1, 1, 1, v), "num", 1); Kit.text(self, c + Vector2(0, 15), Kit.num(cost), 12, Color(Kit.SUN, v), "num", 1, q.size.x - 4)
	if not live: return
	areas.append([q, "more", 0]); if _hot(q) and drag.is_empty(): tip = {"attr": Loc.f("{0} more places for {1} coins. The next ones cost more.", [Game.POCKET, Kit.num(cost)]), "r": q}

const PERK_ROW := 7
const PERK_ROWS := 4
func _mine() -> Array: return [] if Game.practice else Game.perks.filter(func(k): return Game.PERKS.has(k))      # the practice room has them all on a shelf
const SCORE_H := 50.0          # the part of your card over the perks
func me_box() -> Rect2:
	## Your own card, upper left, under a boss's health: how you are doing and every perk you have. The practice room keeps no score.
	if not visible or Game.practice: return Rect2()
	var rows := mini(ceili(_mine().size() / float(PERK_ROW)), PERK_ROWS); return Rect2(36, 40.0 if Game.boss == null else 130.0, Hud.CARD, SCORE_H + (rows * 34.0 + 11.0 if rows > 0 else 0.0))
func own_end() -> float:
	## Where your friends' cards begin, or 0 when nothing of yours is above them.
	var r := choose_box(); if r.size.y > 0.0: return r.end.y + (14.0 if Game.choices() > 1 else 8.0)
	r = me_box(); return r.end.y + 8.0 if r.size.y > 0.0 else 0.0

func _me(off: float) -> void:
	## How you are doing in this run, the same numbers your friends' cards have, and below them your perks in the order you got them.
	var r := me_box(); if r.size.y <= 0.0: return
	r.position.x += off; Kit.plate(self, r, Game.HERO_COLORS[Game.color % Game.HERO_COLORS.size()]); areas.append([r, "me", 0])
	Kit.text(self, r.position + Vector2(24, 21), Game.name_of(Net.my_id), 16, Color.WHITE, "bold", 0, r.size.x - 40); Hud.score(self, r.position + Vector2(22, 27), Game._my_score().slice(0, 2) + [Game.stats.dmg])
	if _hot(Rect2(r.position, Vector2(r.size.x, SCORE_H))) and drag.is_empty(): tip = {"attr": Loc.t("Kills, deaths and damage dealt in this run"), "r": Rect2(r.position + Vector2(0, r.size.y + 34), r.size)}
	var l := _mine(); var room := PERK_ROW * PERK_ROWS; var n := l.size() if l.size() <= room else room - 1
	if not l.is_empty(): draw_line(r.position + Vector2(20, SCORE_H + 1), Vector2(r.end.x - 14, r.position.y + SCORE_H + 1), Color(1, 1, 1, 0.14), 2.0)
	for i in mini(l.size(), room):
		var q := Rect2(r.position + Vector2(20 + (i % PERK_ROW) * 34.0, SCORE_H + 8.0 + int(i / float(PERK_ROW)) * 34.0), Vector2(29, 29)); var on := _hot(q) and drag.is_empty()
		if i == n:
			Kit.box(self, q, Color("241a52"), Color(Kit.SUN, 1.0 if on else 0.5), 2, 7); Kit.text(self, q.get_center() + Vector2(0, 5), "+%d" % (l.size() - n), 12, Kit.SUN, "num", 1); areas.append([q, "mine", ""]); if on: tip = {"perks": l.slice(n), "by": r}
			continue
		var hv := _hv("own" + str(l[i]), on); Kit.box(self, q.grow(hv * 2), Color("241a52"), Color(OverUi.tint(l[i]), 0.65 + 0.35 * hv), 2, 7); draw_texture_rect(Icons.tex(OverUi.icon(l[i])), q.grow(-4), false); areas.append([q, "mine", l[i]])
		if on: tip = {"perk": l[i], "by": r}
func choose_box() -> Rect2:
	## Under your own card, as long as there is something to choose.
	return Rect2(36, me_box().end.y + 7.0, Hud.CARD, 46) if visible and Game.choices() > 0 else Rect2()
func _choices(off: float) -> void:
	## Every perk you may still choose lies on this one button. It opens the tickets of one of them.
	var r := choose_box(); if r.size.y <= 0.0: return
	r.position.x += off; var n := Game.choices(); var on := _hot(r) and drag.is_empty(); var h := _hv("choose", on)
	for k in range(mini(n, 3) - 1, 0, -1): Kit.box(self, Rect2(r.position + Vector2(k * 4.0, k * 3.0), r.size), Kit.SUN.darkened(0.2 + 0.2 * k), Kit.INK, 2, 12)      # the ones underneath
	Kit.box(self, r, Kit.q(Kit.SUN.lerp(Color.WHITE, h * 0.4)), Kit.INK, 2, 12); areas.append([r, "choose", 0]); var kw := Kit.key(self, r.position + Vector2(12, 24), Game.key_name("perk"))
	var ct := "×%d" % n; var cw := Kit.width(ct, 21, "num") if n > 1 else 0.0; if n > 1: Kit.text(self, Vector2(r.end.x - 14, r.position.y + 31), ct, 21, Kit.INK, "num", 2)
	Kit.text(self, r.position + Vector2(kw + 24.0, 30), Loc.t("Choose a perk"), 19, Kit.INK, "head", 0, r.size.x - kw - cw - 46.0)

## Potential attributes: label, key, how to write one, how to write a difference, and which way is better.
const POT_ROWS := [["Shuffle", "shuffle", "", "", -1], ["Per cast", "casts", "%d", "%+d", 1], ["Slots", "cap", "%d", "%+d", 1], ["Cast delay", "delay", "%.2f s", "%+.2f", -1], ["Recharge", "rech", "%.2f s", "%+.2f", -1], ["Mana", "mana", "%d", "%+d", 1], ["Regen", "regen", "%d/s", "%+d", 1], ["Spread", "spread", "%+.1f°", "%+.1f", -1], ["Shot speed", "speed", "×%.2f", "%+.2f", 1]]
const ROW_ICON := {"Shuffle": "a_shuffle", "Per cast": "a_casts", "Slots": "a_cap", "Cast delay": "a_delay", "Recharge": "a_rech", "Mana": "a_mana", "Regen": "a_regen", "Spread": "a_spread", "Shot speed": "a_speed", "Always casts": "a_always", "Bonus": "a_affix",
	"Always on": "a_always", "Charges": "a_uses", "Damage": "a_dmg", "Added damage": "a_share", "Speed": "a_speed", "Crit chance": "crit", "Opening": "opener", "Blast": "boom", "Reach": "reach", "Recoil": "a_recoil", "Bounces": "bounce", "Pierces": "pierce", "Jumps": "hop"}
static func row_icon(l: Array) -> String:
	## The picture of an attribute, the same on every card: l is a row of mod_rows or of a potential. Nothing for what has none.
	return "e_%d" % row_elem(l) if l[0] == "Element" else ROW_ICON.get(l[0], "")
static func row_elem(l: Array) -> int:
	if l[0] == "Element": for b in Mods.ELEM_NAME: if Loc.t(Mods.ELEM_NAME[b]) == l[1]: return b
	return 0
static func row_color(l: Array, bad := Color("ff9a5c")) -> Color:
	## Green and orange for good and bad news, and an element in its own colour. Oil is yellow like its picture: the brown of the puddles cannot be read here.
	var b := row_elem(l); if b != 0: return Color("d9c24a") if b == Mods.OIL else Mods.ELEM_COLOR[b].lightened(0.15)
	var good: float = l[2] if l.size() > 2 else 0.0; return Color.WHITE if good == 0.0 else (Kit.MINT if good > 0.0 else bad)
static func pot_label(k: String) -> String: return Loc.t(POT_ROWS.filter(func(q): return q[1] == k)[0][0])
static func pot_word(l: Array, v) -> String: return (Loc.t("Yes") if v else Loc.t("No")) if l[1] == "shuffle" else (l[2].replace("%d", Kit.num(v)) if "%d" in l[2] else l[2] % v)
static func attrs(p: Dictionary, rech: String) -> Array:
	## What counts most about somebody else's potential, for Kit.stats.
	return [["shuffle", Loc.t("Yes") if p.shuffle else Loc.t("No"), Color("ff9a5c") if p.shuffle else Color.WHITE], ["casts", str(p.casts), Color.WHITE], ["cap", str(p.cap), Color.WHITE], ["mana", Kit.num(p.mana), Color.WHITE], ["rech", rech, Color.WHITE]]
static func pot_note(p: Dictionary) -> String:
	## What its type is about.
	for k in Mods.POT_KINDS: if str(p.name).begins_with(k.n + " "): return Loc.t(k.d)
	var s := Mods.starter_of(p); return (Loc.t(Mods.STARTERS[s].d) + (" " if Loc.lang == "en" else "") if s >= 0 else "") + Loc.t("Some wake up with this one. It never drops.")

static func card_text(m: Dictionary, endless := false) -> String:
	if not m.has("uses"): return Loc.t(m.desc)
	return Loc.t(m.desc) + "\n" + (Loc.t("With All You Can Eat it never runs out.") if endless else Loc.t("Every cast uses up a charge, copies of it do not. Beating a boss brings all of them back."))
static func mod_rows(id: String, one := "", endless := false) -> Array:
	## What a module does, in numbers: [label, value, optional good (1) or bad (-1)]. one: the very one you look at, when id says what it has grown into.
	var m := Mods.get_mod(id); var ls := []
	if m.type != Mods.T.PASSIVE: ls.append(["Mana", str(m.mana) if m.mana >= 0 else "+%d" % -m.mana])
	else: ls.append(["Always on", Loc.t("both hands add up")])
	if m.has("uses"): var k := Mods.left(one if one != "" else id); ls.append(["Charges", Loc.t("No limit"), 1.0] if endless else ["Charges", str(k) if k == m.uses else "%d / %d" % [k, m.uses]] + ([-1.0] if k == 0 else []))
	if m.has("m") and m.m.has("rec"): ls.append(["Recoil", Loc.f("{0} m/s", ["%+d" % m.m.rec])])
	if m.type == Mods.T.MOD and m.m.get("dmg", 0.0) != 0.0: ls.append(["Damage", ("+" if m.m.dmg > 0.0 else "") + Kit.num(m.m.dmg), signf(m.m.dmg)])
	if m.type == Mods.T.MOD and m.m.has("pay"): var up := Mods.pays(m.m, Game.purse()); ls.append(["Damage", "+" + Kit.num(up), signf(up)])
	if Game.grown.get(Mods.base(id), 0) > 0: ls.append(["So far", Loc.f("{0} damage", ["+" + (_cents(Game.grown.interest * Bets.INTEREST) if Mods.base(id) == "interest" else Kit.num(Game.grown[Mods.base(id)]))]), 1.0])
	if m.type == Mods.T.MOD and m.m.has("smul"): ls.append(["Speed", "× %s" % str(snappedf(m.m.smul, 0.01))])
	if m.type == Mods.T.MOD and m.m.has("crit"): ls.append(["Crit chance", "+%d%%" % roundi(m.m.crit * 100)])
	if Mods.is_shot(m):
		if m.d > 0: ls.append(["Damage", ("%d × %s" % [m.get("hits", m.n), Kit.num(m.d)]) if m.get("hits", m.n) > 1 else Kit.num(m.d)])
		if m.share < 1.0: ls.append(["Added damage", Loc.f("{0} each time", ["%d%%" % roundi(m.share * 100)])])
		if m.has("open"): ls.append(["Opening", Loc.f("{0} damage", ["+%d%%" % roundi(m.open * 100)]), 1.0])
		if m.x > 0: ls.append(["Blast", Loc.f("{0} within {1} m", [Kit.num(m.xd), "%.1f" % m.x])])
		if m.e != 0: for b in Mods.ELEM_NAME: if m.e & b: ls.append(["Element", Loc.t(Mods.ELEM_NAME[b])])
		if m.has("reach"): ls.append(["Reach", Loc.f("{0} m", ["%.1f" % (m.reach if m.kind != "lunge" else 9.0)])])
		elif m.type == Mods.T.PROJ and not m.get("hidden", false): ls.append(["Recoil", Loc.f("{0} m/s", ["%.1f" % m.rc])])
		if m.b > 0 and m.b < 90: ls.append(["Bounces", str(m.b)])
		if m.p > 0 and m.p < 90: ls.append(["Pierces", str(m.p)])
		if m.get("hop", 0) > 0: ls.append(["Jumps", str(m.hop)])
	if absf(m.cd) > 0.001: ls.append(["Cast delay", "%+.2f s" % m.cd, -signf(m.cd)])
	if absf(m.rt) > 0.001: ls.append(["Recharge", "%+.2f s" % m.rt, -signf(m.rt)])
	return ls

static func diff(c: CanvasItem, p: Vector2, row: Array, a, b, size := 15) -> void:
	## How a differs from b, green when that is good news. p is the baseline's right end.
	if a is bool and a != b: Kit.text(c, p, pot_word(row, a), size, Kit.RED if a else Kit.MINT, "bold", 2); return
	var d: float = float(a) - float(b); if absf(d) < 0.004: Kit.text(c, p, "=", size, Color(Kit.DIM, 0.6), "bold", 2); return
	var good: bool = d * row[4] > 0.0; var col := Kit.MINT if good else Kit.RED; var w := Kit.text(c, p, Kit.plus(d) if row[3] == "%+d" else row[3] % d, size, col, "bold", 2)
	Kit.tri(c, p - Vector2(w + 7, size * 0.36), 4.5, -PI * 0.5 if good else PI * 0.5, col)

func _practice_tile(q: Rect2, it, a: float, live: bool) -> void:
	## Free potentials to drag onto a power, or something to shoot at.
	var h := _hot(q) and drag.is_empty() and live; var hv := _hv("x" + str(it), h)
	if it is int:
		var p := Mods.pot_base(it / 5, it % 5); var c: Color = Mods.RARITY_COLOR[p.rar]; Kit.box(self, q.grow(hv * 2), Kit.q(Color("241a52", a)), Kit.q(Color(c.lerp(Color.WHITE, hv), a)), 2, 9); Kit.core(self, q, p, a)
		if h: tip = {"pot": p, "bag": true}
	elif filter == PERKS:
		var own: bool = Game.has(it); var c := OverUi.tint(it); Kit.box(self, q.grow(hv * 2), Kit.q(Color(c.darkened(0.45) if own else Color("241a52"), a)), Kit.q(Color(c, a * (1.0 if own else 0.4 + 0.5 * hv))), 3 if own else 2, 9); draw_texture_rect(Icons.tex(OverUi.icon(it)), q.grow(-sz_pad(q)), false, Color(1, 1, 1, a))
		if h: tip = {"perk": it}
	else:
		var b := MuseumUi._biome(it); var c: Color = Geo.BIOME_COLOR[b] if b >= 0 else Kit.DIM; Kit.box(self, q.grow(hv * 2), Kit.q(Color(c.darkened(0.7), a)), Kit.q(Color(c.lerp(Color.WHITE, hv), a)), 2, 9)
		if MuseumUi.faces.has(it): draw_texture_rect(MuseumUi.faces[it], q.grow(-2), false, Color(1, 1, 1, a))
		if h: tip = {"mon": it}
	if live: areas.append([q, "core" if it is int else ("perk" if filter == PERKS else "target"), it])

static func sz_pad(q: Rect2) -> float: return q.size.x * 0.17

func _tip_box(o: Vector2, w: float, h: float, icon: String, title: String, col: Color, tags: Array, desc: String) -> void:
	Kit.box(self, Rect2(o + Vector2(5, 8), Vector2(w, h)), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0), 0, 14); Kit.box(self, Rect2(o, Vector2(w, h)), Color("1b1633"), Color(0, 0, 0, 0), 0, 14); Kit.box(self, Rect2(o, Vector2(w, 72)), Kit.q(col.darkened(0.62)), Color(0, 0, 0, 0), 0, 14); draw_rect(Rect2(o + Vector2(0, 56), Vector2(w, 16)), col.darkened(0.62)); draw_rect(Rect2(o + Vector2(0, 70), Vector2(w, 4)), col)
	draw_texture_rect(Icons.tex(icon), Rect2(o + Vector2(16, 13), Vector2(46, 46)), false); Kit.text(self, o + Vector2(76, 33), title, 23, Color.WHITE, "head", 0, w - 94); var tx := o.x + 76
	for t in tags: tx += Kit.text(self, Vector2(tx, o.y + 56), t[0], 14, t[1].lightened(0.3), "bold", 0, maxf(o.x + w - 16 - tx, 20.0)) + 14
	Kit.wrap(self, o + Vector2(22, 104), desc, w - 44, 17, Color.WHITE)

static func sample(id: String) -> Array:
	## A small working build around one module, to try it with.
	var m := Mods.get_mod(id); var n: int = m.get("draw", 0)
	if n > 0: var a := [id]; for i in mini(n, 7): a.append("spark"); return a
	if id.begins_with("rc_"): return ["rc_up", "rc_up", id, "buck"] if id == "rc_dmg" else [id, "rc_up", "buck"] if id == "rc_rev" else [id, "buck"]
	if Mods.is_shot(m): return [id, "fire", "fire"] if m.tk != 0 else [id]
	if m.has("trig"): return [id, "spark", "boom"]
	var small := {"course": ["fire", "frost", id], "desk": [id, "spark"], "veil": [id, "pulse"], "sidedoor": [id, "pulse"], "domain": [id, "pulse"], "nobody": [id, "pulse"], "frenzy": [id, "pulse"], "wildcard": [id, "pulse", "pulse"], "hotpotato": [id, "ball"], "shark": [id, "ball"], "if_combo": ["pulse", id, "fire"], "if_calm": [id, "fire", "if_else", "spark", "if_end"]}      # the big batch
	if small.has(id): return small[id]
	if m.has("gate"): return ["if_mob", "fire", "if_else", "spark", "if_end"]
	var with := {"critoil": ["oil", id, "spark"], "critice": ["frost", id, "spark"], "crittox": ["acid", id, "spark"], "critwet": ["water", id, "spark"], "critburn": ["fire", id, "spark"], "critx": ["crit2", id, "pulse"], "mach": ["fast2", id, "nail"], "mu": ["dmg", "m_fire", id, "spark"], "sigma": ["cryo", id, "spark"], "echo": ["x3", "spark", "nail", id, "spark"], "tau": [id, "spark", "nail"], "zeta": [id], "myriad": [id, "spark", "nail", "ball"]}
	if with.has(id): return with[id]
	with = {"marker": ["x3", id, "pulse", "pulse"], "credit": ["x3", id, "spark", "spark", "spark"], "add_drip": [id, "ball", "spark"], "p_loop": ["spark", "nail", "x3", id], "nowait": [id, "sign", "spark"], "rech2": [id, "rocket"], "jitter": [id, "spark", "spark"], "mana": [id, "fire"], "fund": [id, "fire"]}
	if with.has(id): return with[id]
	if id == "critsip": return [id, "sure", "bat"]
	if id in Mods.HAND_MODS or id in ["reach", "grease", "punch", "follow", "near"]: return [id, "bat"]
	if id == "p_melee" or id == "p_guard": return [id, "bat"]
	if id == "legacycode": return ["pulse", "nade", id]
	if id == "refresh": return ["x3", "spark", "nail", id]
	if m.has("copy"): return ["spark", "nail", id]
	return [id, "spark", "spark"]

func _drink_tip() -> void:
	var it: Array = Game.DRINKS[tip.drink]; var w := 330.0; var d := Loc.t(it[1]); var kh := 34.0 if not Game.free_build() and Game.drinks[tip.drink] > 0 else 0.0; var h := 146.0 + kh + Kit.wrap_h(d, w - 44, 17, "body"); var o := Vector2(tip.r.position.x, tip.r.position.y - h - 22)
	_tip_box(o, w, h, tip.drink, Loc.t(it[0]), it[2], [[Loc.t("Consumable"), it[2]]], d); var y := o.y + h - 42 - kh
	Kit.text(self, Vector2(o.x + 22, y), Loc.t("Key"), 16, Kit.DIM); Kit.text(self, Vector2(o.x + w - 22, y), Game.key_name("d%d" % Game.DRINK_KEYS.find(tip.drink)), 16, Color.WHITE, "bold", 2)
	Kit.text(self, Vector2(o.x + 22, y + 25), Loc.t("You have"), 16, Kit.DIM); Kit.text(self, Vector2(o.x + w - 22, y + 25), str(Game.drinks[tip.drink]), 16, Color.WHITE, "bold", 2)
	if kh > 0.0: _foot(o, w, h, [["click", Loc.t("Drag it out to drop one")]])

func _tooltip(S: Vector2, dock: float) -> void:
	if tip.has("drink"): _drink_tip(); return
	if tip.has("attr"): var ww := Kit.width(tip.attr, 15, "bold") + 24.0; var wr := Rect2(clampf(tip.r.get_center().x - ww * 0.5, 6.0, S.x - ww - 6.0), tip.r.position.y - 32.0, ww, 28); Kit.box(self, wr, Color.WHITE, Color(0, 0, 0, 0), 0, 8); Kit.text(self, wr.get_center() + Vector2(0, 5), tip.attr, 15, Kit.INK, "bold", 1); return
	if tip.has("mon"): var t: String = MuseumUi._mon_name(tip.mon); var tw := Kit.width(t, 16, "bold") + 26; var q := Vector2(clampf(mouse.x - tw * 0.5, dock + 6, S.x - tw - 6), mouse.y - 50); Kit.box(self, Rect2(q, Vector2(tw, 32)), Color.WHITE, Color(0, 0, 0, 0), 0, 8); Kit.text(self, q + Vector2(tw * 0.5, 22), t, 16, Kit.INK, "bold", 1); return
	if tip.has("perk"):
		var pk: Array = Game.PERKS[tip.perk]; var pw := 340.0; var pd := Loc.t(pk[1]) if not tip.get("mate", false) else MateUi.perk(tip.perk); var ph := 100.0 + Kit.wrap_h(pd, pw - 44, 17); var po := _tip_at(pw, ph, dock) if tip.has("by") or tip.has("mine") else Vector2(dock - pw - 24 if dock - pw - 24 > 0 else dock, clampf(mouse.y - ph * 0.5, 12, S.y - ph - 12)); _tip_box(po, pw, ph, OverUi.icon(tip.perk), Loc.t(pk[0]), OverUi.tint(tip.perk), [[OverUi.label(tip.perk), OverUi.tint(tip.perk)]] + ([[Loc.t("Click to take it off") if Game.has(tip.perk) else Loc.t("Click to try it"), Color.WHITE]] if Game.free_build() and not tip.has("by") and not tip.get("mate", false) else []), pd); return
	if tip.has("pot"): _pot_tip(S, dock, tip.pot); return
	if tip.has("perks") or tip.has("gifts"): _rest_tip(dock); return
	if tip.has("wx"): _wx_tip(dock); return
	var word: String = tip.get("word", Game.grow.get(Mods.base(tip.id), tip.id)); var m := Mods.get_mod(word); var free: bool = Game.test_mode or (tip.get("endless", false) if tip.has("by") else Game.endless()); var ls := mod_rows(word, tip.id, free)
	if Game.test_mode: ls.push_front(["ID", m.id])
	var inside := Mods.tally(m.get("own_ids", [])); if inside.size() in [1, 2]: ls.push_front(["Built in", ", ".join(inside.map(func(q): return _bonus([Mods.get_mod(q[0]).name, q[1]])))]); inside = []
	ls = ls.filter(func(l): return l[0] != "Recoil" and not (tip.has("gift") and l[0] == "Mana")); var keys := _keys() if not tip.has("by") else []; var kh := 34.0 if not keys.is_empty() else 0.0
	var w := 330.0; var desc := Loc.t(m.desc) if Game.test_mode else card_text(m, free); var dh := Kit.wrap_h(desc, w - 44, 17, "body"); var pw: Power = Game.powers[tip.at[0]] if tip.has("at") else null; var card: Dictionary = Why.look(pw).get(tip.at[1], {}) if pw != null else {}; var fine: bool = card.is_empty() or WhyUi.state(card) == Why.WORKS
	var here := gift_note(tip.id) if tip.has("gift") else (WhyUi.here(pw, tip.at[1]) if pw != null and fine else ""); var hh := Kit.wrap_h(here, w - 60, 15, "bold") + 26.0 if here != "" else 0.0; var ch := WhyUi.card_h(pw, card, w - 44) if not fine else hh; var cells := _cells(ls, w - 44); var h: float = 100 + dh + ch + cells[1] + 12 + _strip_h(inside, w) + kh
	while h > S.y - 20.0 and ls.size() > 1: ls.pop_back(); h -= cells[1]; cells = _cells(ls, w - 44); h += cells[1]      # a small window keeps the reasons and drops the small print
	var o := _tip_at(w, h, dock)
	_tip_box(o, w, h, tip.id, Loc.t(m.name), Mods.RARITY_COLOR[m.rar], [[Loc.t(Mods.RARITY_NAME[m.rar]), Mods.RARITY_COLOR[m.rar]], [Loc.t(Mods.TYPE_NAME[m.type]), Mods.TYPE_COLOR[m.type]]] + ([[Loc.t("MELEE"), Kit.SUN]] if Mods.melee(m) else []), desc)
	var y := o.y + 98 + dh
	if not fine: WhyUi.card(self, Vector2(o.x + 22, y + 2), pw, card, w - 44)
	elif here != "": Kit.box(self, Rect2(o.x + 14, y - 2, w - 28, hh - 10), Color(Kit.SUN, 0.13), Color(0, 0, 0, 0), 0, 9); Kit.wrap(self, Vector2(o.x + 26, y + 22), here, w - 60, 15, Kit.SUN.lightened(0.35), "bold")      # what it does in this very place
	_grid(o + Vector2(22, 98 + dh + ch), cells[0]); _strip(Vector2(o.x + 22, y + ch + cells[1] + 12), inside, w, "Built in")
	if kh > 0.0: _foot(o, w, h, keys)

func _keys() -> Array:
	## What a click on the thing under the mouse does: [[key, label], ...]. From the breakdown nothing can be moved.
	var a := _at(mouse); if a.is_empty() or not a[1] in ["inv", "pot", "slot", "core"]: return []
	var out := [["click", Loc.t("Take out")], ["click2", Loc.t("Other hand")]] if a[1] == "slot" else [["click", Loc.t("On the left")], ["click2", Loc.t("On the right")]]
	if not Game.free_build(): out.append([Pad.cap("Alt"), Loc.f("Scrap +{0}", [Kit.num(_value(a))])])
	return out
func _foot(o: Vector2, w: float, h: float, keys: Array) -> void:
	## The keys at the bottom of a card, spread out as far as there is room.
	draw_line(o + Vector2(14, h - 38), o + Vector2(w - 14, h - 38), Color(1, 1, 1, 0.14), 1.0)
	var ws := keys.map(func(k): return Kit.key_w(k[0]) + 7.0 + Kit.width(k[1], 13, "bold")); var used: float = ws.reduce(func(a, b): return a + b, 0.0)
	var gap := clampf((w - 28.0 - used) / maxf(keys.size() - 1.0, 1.0), 6.0, 26.0); var x := o.x + (w - used - gap * (keys.size() - 1)) * 0.5
	for i in keys.size(): var kw := Kit.key(self, Vector2(x, o.y + h - 18), keys[i][0]); Kit.text(self, Vector2(x + kw + 7.0, o.y + h - 13), keys[i][1], 13, Color.WHITE, "bold"); x += ws[i] + gap

const ICON := 22.0             # the picture in front of a number, and the gap behind it
static func _cells(ls: Array, w: float) -> Array:
	## Numbers side by side, the name above each and its picture in front: [[[where, row], ...], height]. What is too long for its place takes the next ones as well.
	var out := []; var k := 0; var y := 0.0; var cw := (w - 16.0) / 3.0
	for l in ls:
		var need := maxf(Kit.width(l[1], 17, "bold") + (ICON if row_icon(l) != "" else 0.0), Kit.width(Loc.t(l[0]), 13, "bold")); var n := clampi(ceili((need + 8.0) / (cw + 8.0)), 1, 3)
		if k + n > 3: k = 0; y += 44.0
		out.append([Rect2(k * (cw + 8.0), y, n * (cw + 8.0) - 8.0, 44.0), l]); k += n
	return [out, y + 44.0 if not ls.is_empty() else 0.0]
func _grid(o: Vector2, cells: Array) -> void:
	for q in cells:
		var p: Vector2 = o + q[0].position; var l: Array = q[1]; var ic := row_icon(l); var dx := ICON if ic != "" else 0.0
		if ic != "": draw_texture_rect(Icons.tex(ic), Rect2(p + Vector2(0, 19), Vector2(18, 18)), false)
		Kit.text(self, p + Vector2(0, 14), Loc.t(l[0]), 13, Kit.DIM, "bold", 0, q[0].size.x); Kit.text(self, p + Vector2(dx, 34), l[1], 17, row_color(l), "bold", 0, q[0].size.x - dx)

static func _strip_h(l: Array, w: float) -> float: return 0.0 if l.is_empty() else 30.0 + ceili(l.size() / float(int((w - 44) / 48))) * 34.0
func _strip(o: Vector2, l: Array, w: float, head: String) -> void:
	## What is in something, once there is too much of it for a line: a picture for each, and how many of it.
	if l.is_empty(): return
	var n := int((w - 44) / 48); Kit.text(self, o, Loc.t(head), 16, Kit.DIM); o.y += 14
	for i in l.size():
		var q := o + Vector2(i % n * 48, i / n * 34); draw_texture_rect(Icons.tex(l[i][0]), Rect2(q, Vector2(28, 28)), false)
		if l[i][1] > 1: Kit.text(self, q + Vector2(27, 26), "×%d" % l[i][1], 13, Kit.SUN, "bold")

func _rest_tip(dock: float) -> void:
	## The perks there was no room for, or the modules a potential always casts.
	var l: Array = tip.perks.map(func(k): return [OverUi.icon(k), Loc.t(Game.PERKS[k][0])]) if tip.has("perks") else tip.gifts.map(func(q): return [q[0], _bonus([Mods.get_mod(q[0]).name, q[1]])]); var w := 300.0; var h := 24.0 + l.size() * 32.0; var o := _tip_at(w, h, dock); Kit.box(self, Rect2(o, Vector2(w, h)), Color("1b1633"), Kit.q(Kit.SUN), 2, 14)
	for i in l.size(): draw_texture_rect(Icons.tex(l[i][0]), Rect2(o + Vector2(16, 15 + i * 32), Vector2(24, 24)), false); Kit.text(self, o + Vector2(52, 33 + i * 32), l[i][1], 16, Color.WHITE, "bold", 0, w - 66)

func _wx_tip(dock: float) -> void:
	## What the weather does, for how long, and which perks help. The ones you have are lit.
	var d: Dictionary = Weather.K[tip.wx]; var timed: bool = tip.left < 1e5; var ls := MuseumUi.wx_rows(tip.wx); if timed: ls.append([Loc.t("Time left"), Loc.f("{0} s", [ceili(tip.left)]), Color.WHITE])
	var pk: Array = [] if tip.wx == "clear" else Weather.COUNTER.get(tip.wx, []) + ["chaser"]; var w := 350.0; var desc := Loc.t(d.d); var dh := Kit.wrap_h(desc, w - 44, 17); var h := 100.0 + dh + ls.size() * 25.0 + (0.0 if pk.is_empty() else 34.0 + pk.size() * 34.0) + (14.0 if not ls.is_empty() or not pk.is_empty() else 0.0); var o := _tip_at(w, h, dock)
	_tip_box(o, w, h, "w_" + tip.wx, Loc.t(d.n), d.c, [[Loc.t("Weather"), d.c]] + ([[Loc.f("then {0}", [Loc.t(Weather.K[tip.next].n)]), Color.WHITE]] if timed else []), desc); var y := o.y + 110.0 + dh
	for l in ls: Kit.text(self, Vector2(o.x + 22, y), l[0], 16, Kit.DIM, "body", 0, w - 130); Kit.text(self, Vector2(o.x + w - 22, y), l[1], 16, l[2], "bold", 2); y += 25.0
	if pk.is_empty(): return
	Kit.text(self, Vector2(o.x + 22, y + 8), Loc.t("Perks that turn it around"), 15, Kit.SUN, "head", 0, w - 44); y += 20.0
	for k in pk:
		var have := Game.has(k); var a := 1.0 if have else 0.45; draw_texture_rect(Icons.tex(OverUi.icon(k)), Rect2(o.x + 22, y, 24, 24), false, Color(1, 1, 1, a)); Kit.text(self, Vector2(o.x + 56, y + 18), Loc.t(Game.PERKS[k][0]), 16, Kit.MINT if have else Color(1, 1, 1, a), "bold", 0, w - 78); y += 34.0

static func gift_tiles(p: Dictionary, most := 4) -> Array:
	## What a potential always casts, to be drawn in front of its slots: [[id, how many], ...]. The last one is ["", how many more, [[id, how many], ...]] when there are too many kinds.
	var l := Mods.tally(Mods.gifts({"always": p.get("always", ""), "also": p.get("also", [])}).map(func(k): return str(k).trim_prefix("always:")).filter(func(k): return not Mods.get_mod(k).is_empty()))
	return l if l.size() <= most else l.slice(0, most - 1) + [["", l.size() - most + 1, l.slice(most - 1)]]
static func gift_note(id: String) -> String: return Loc.f("Every cast comes with {0}, free of mana and without a slot.", [Loc.t(Mods.get_mod(id).name)]) + " " + Loc.t("It is part of the potential and cannot be moved.")
static func _gifts(p: Dictionary) -> String: return ", ".join(Mods.gifts(p).map(func(a): return Loc.t(Mods.get_mod(a).name)))
static func _bonus(q: Array) -> String: return Loc.t(q[0]) + (" ×%d" % q[1] if q[1] > 1 else "")
func _pot_tip(S: Vector2, dock: float, p: Dictionary) -> void:
	## What your own potential is. One from the bag is set against both of them, the damage with your modules first.
	var mine := [Game.powers[0].pot, Game.powers[1].pot]; var ex := []; var own: bool = tip.has("plain") or is_same(mine[0], p) or is_same(mine[1], p)
	var free := Mods.tally(Mods.gifts(p)); if free.size() in [1, 2]: ex.append(["Always casts", _gifts(p)]); free = []
	for q in Mods.bonuses(p.affix): ex.append(["Bonus", _bonus(q)])
	var w := 330.0 if own else 400.0; var desc := pot_note(p); var dh := Kit.wrap_h(desc, w - 44, 17, "body"); var col: Color = Mods.RARITY_COLOR[p.rar]; var title := Loc.pot(p.name) + (" +%d" % p.up if p.get("up", 0) > 0 else ""); var tags := [[Loc.t(Mods.RARITY_NAME[p.rar]), col], [Loc.t("Potential"), Kit.VIO]]
	if own:      # yours: just what it is
		var cells := _cells(POT_ROWS.filter(func(l): return not l[1] in ["shuffle", "speed", "spread"] or l[1] == "shuffle" and p.shuffle or l[1] == "speed" and absf(p.speed - 1.0) > 0.04 or l[1] == "spread" and absf(p.spread) > 0.05).map(func(l): return [l[0], pot_word(l, p[l[1]])]) + ex, w - 44); var hh: float = 110.0 + dh + cells[1] + _strip_h(free, w); var oo := _tip_at(w, hh, dock)
		_tip_box(oo, w, hh, Icons.pot(p), title, col, tags, desc); _grid(oo + Vector2(22, 98 + dh), cells[0]); _strip(Vector2(oo.x + 22, oo.y + 110 + dh + cells[1]), free, w, "Always casts"); return
	var fit := [_fit(0, p), _fit(1, p)]; var spill := maxi(fit[0][1].size(), fit[1][1].size()); var sh := 24 + 26 * ceili(spill / 2.0) if spill else 0
	var rows := POT_ROWS.filter(func(l): return range(2).any(func(i): return p[l[1]] != mine[i][l[1]] if p[l[1]] is bool else absf(p[l[1]] - mine[i][l[1]]) > 0.004))      # what is the same everywhere is no reason to swap
	var keys := _keys(); var h := 178 + dh + rows.size() * 26 + ex.size() * 25 + sh + int(_strip_h(free, w)) + (34 if not keys.is_empty() else 4); var o := _tip_at(w, h, dock); _tip_box(o, w, h, Icons.pot(p), title, col, tags, desc)
	var cx := [o.x + 198, o.x + 288, o.x + w - 22]; var y := o.y + 112 + dh
	for i in 2: Kit.box(self, Rect2(cx[1 + i] - 78, y - 21, 88, 64 + rows.size() * 26 + sh), Color(Kit.HOT if i == 0 else Kit.ICE, 0.1), Color(0, 0, 0, 0), 0, 8); Kit.key(self, Vector2(cx[1 + i] - 46, y - 4), "LMB" if i == 0 else "RMB")
	y += 30; Kit.text(self, Vector2(o.x + 22, y), Loc.t("Damage per second"), 16, Kit.SUN, "bold", 0, 180)      # with the modules that are in there now
	for i in 2: diff(self, Vector2(cx[1 + i], y), ["", "", "", "%+d", 1], roundi(fit[i][0]), roundi(Game.powers[i].sustained().dmg), 18)
	y += 28
	for l in rows:
		var v = p[l[1]]; draw_texture_rect(Icons.tex("a_" + l[1]), Rect2(o.x + 20, y - 15, 19, 19), false); Kit.text(self, Vector2(o.x + 46, y), Loc.t(l[0]), 16, Kit.DIM, "body", 0, 96); Kit.text(self, Vector2(cx[0], y), pot_word(l, v), 17, Color("ff9a5c") if v is bool and v else Color.WHITE, "bold", 2)
		for i in 2: diff(self, Vector2(cx[1 + i], y), l, v, mine[i][l[1]])
		y += 26
	if spill:
		Kit.text(self, Vector2(o.x + 22, y), Loc.t("Will not fit, back to the bag"), 15, Kit.RED, "bold", 0, 180)
		for i in 2: for k in fit[i][1].size(): Kit.tile(self, Rect2(cx[1 + i] - 60 + (k % 2) * 28, y - 16 + int(k / 2) * 26, 24, 24), fit[i][1][k])
		y += sh
	y += 6
	for l in ex: draw_texture_rect(Icons.tex("a_affix" if l[0] == "Bonus" else "a_always"), Rect2(o.x + 20, y - 15, 19, 19), false); Kit.text(self, Vector2(o.x + 46, y), Loc.t(l[0]), 16, Kit.DIM); Kit.text(self, Vector2(o.x + w - 22, y), l[1], 16, Color.WHITE, "bold", 2, w - 170); y += 25
	_strip(Vector2(o.x + 22, y), free, w, "Always casts"); if not keys.is_empty(): _foot(o, w, h, keys)

func _fit(i: int, p: Dictionary) -> Array:
	## [damage per second, modules pushed out] if power i ran on p.
	var k := [i, hash(p), Game.powers[i]._key()]
	if not _fits.has(k):
		if _fits.size() > 60: _fits.clear()
		var w := Game.powers[i].with_pot(p); _fits[k] = [w[0].sustained().dmg, w[1]]
	return _fits[k]

# ------------------------------------------------------------------ first lessons
func coach() -> String:
	## Which lesson is on the table: arrange four modules you start with, then predict what a new order does.
	if Game.free_build(): return ""
	if not Game.tut.has("lab"): return "lab" if lab_ready() else ""      # never a lesson with modules you do not have
	return "guess" if Game.tut.has("test") and not Game.tut.has("guess") or guess.get("stage", 0) == 2 else ""

static func lab_ready() -> bool:
	## The modules for the lesson are at hand.
	var n := {}
	for p in Game.powers: for s in p.slots: n[s] = n.get(s, 0) + 1
	for id in Game.inv: n[id] = n.get(id, 0) + Game.inv[id]
	return n.get("dmg", 0) > 0 and n.get("x2", 0) > 0 and n.get("spark", 0) > 1

static func lab_done(pw: Power) -> bool:
	## One cast that carries the boost and both shots.
	for g in pw.preview():
		var ids := []; for t in g.trace: if t[0] >= 0: ids.append(pw.slots[t[0]])
		if ids.has("dmg") and ids.has("x2") and ids.count("spark") > 1: return true
	return false

func coach_wants(id: String) -> bool: return id in ["dmg", "x2"] and coach() == "lab"

func _lesson() -> void:
	if coach() == "lab" and Game.powers.any(lab_done): Game.did("lab"); Sfx.play("pickup_rare", -6.0); Game.toast(Loc.t("One cast, two stronger shots. Close this and fire it."), Kit.MINT)
	if coach() == "guess":
		if guess.is_empty(): guess = {"stage": 0, "slots": Game.powers[0].slots.duplicate()}
		elif guess.stage == 0 and Game.powers[0].slots != guess.slots: guess.stage = 1

func _answer(n: int) -> void:
	var pv := Game.powers[0].preview(); var ids := []; var real := 0
	if not pv.is_empty(): real = pv[0].n; for t in pv[0].trace: if t[0] >= 0: ids.append(Game.powers[0].slots[t[0]])
	guess = {"stage": 2, "pick": n, "n": real, "trace": ids}; Game.did("guess"); Sfx.play("pickup_rare" if mini(real, 4) == n else "slot", -6.0)

func _coach(dock: float, S: Vector2) -> void:
	_lesson(); var c := coach(); if c == "" or dock < 430.0: return
	var r := Rect2(dock - 418, S.y - 420, 400, 196); var x := r.position.x + 26; var y := r.position.y; var g: int = guess.get("stage", 0); Kit.plate(self, r, Kit.SUN, Color(Kit.INK, 0.9), 12); areas.append([r, "coach", 0])
	var btn := func(q: Rect2, t: String, data) -> void:
		var h := _hv("c" + str(data), _hot(q)); Kit.box(self, q, Kit.q(Color(1, 1, 1, 0.12 + 0.5 * h)), Color(1, 1, 1, 0.4), 2, 8); Kit.text(self, q.get_center() + Vector2(0, 6), t, 16, Color.WHITE, "bold", 1, q.size.x - 10); areas.append([q, "answer", data])
	if c == "lab":
		Kit.text(self, Vector2(x, y + 32), Loc.t("Try this: one cast, two stronger shots"), 19, Color.WHITE, "head", 0, 350)
		Kit.wrap(self, Vector2(x, y + 58), Loc.f("Put {0} and {1} in front of the two sparks. A modifier changes what comes after it.", [Loc.t(Mods.get_mod("dmg").name), Loc.t(Mods.get_mod("x2").name)]), 350, 15, Kit.DIM, "bold")
		var pv := Game.powers[0].preview(); var now := "0" if pv.is_empty() or pv[0].n == 0 else "%d × %s" % [pv[0].n, Kit.num(roundf(pv[0].est.dmg / pv[0].n))]; var ax := x
		for id in ["dmg", "x2", "spark", "spark"]: Kit.tile(self, Rect2(ax, y + 112, 32, 32), id); ax += 37
		ax += 12; ax += Kit.text(self, Vector2(ax, y + 135), now, 20, Kit.DIM, "num") + 14; Kit.tri(self, Vector2(ax, y + 128), 7, 0.0, Color.WHITE); Kit.text(self, Vector2(ax + 16, y + 135), "2 × 20", 24, Kit.SUN, "num")
		btn.call(Rect2(r.end.x - 106, r.end.y - 40, 92, 28), Loc.t("Skip"), "skip")
	elif g == 0:
		Kit.text(self, Vector2(x, y + 32), Loc.t("Now you try"), 19, Color.WHITE, "head", 0, 350)
		Kit.wrap(self, Vector2(x, y + 60), Loc.t("Move any module in your left-click power to another place. The frames will hide, and you say what comes out."), 350, 16, Kit.DIM, "bold"); btn.call(Rect2(r.end.x - 106, r.end.y - 40, 92, 28), Loc.t("Skip"), "skip")
	elif g == 1:
		Kit.wrap(self, Vector2(x, y + 34), Loc.t("How many shots will the first cast fire?"), 350, 18, Color.WHITE, "bold")
		for k in 5: btn.call(Rect2(x + k * 70, y + 88, 62, 44), str(k) if k < 4 else "4+", k)
		Kit.text(self, Vector2(x, y + 168), Loc.t("Read it left to right: what does each one draw?"), 15, Kit.DIM, "bold", 0, 350)
	else:
		var ok: bool = mini(guess.n, 4) == guess.pick; Kit.text(self, Vector2(x, y + 34), Loc.f("Right: {0} shots", [guess.n]) if ok else Loc.f("Not quite: {0} shots", [guess.n]), 20, Kit.MINT if ok else Kit.SUN, "head", 0, 350)
		for k in mini(guess.trace.size(), 9): Kit.tile(self, Rect2(x + k * 39, y + 50, 34, 34), guess.trace[k])
		Kit.wrap(self, Vector2(x, y + 108), Loc.t("That is what one cast plays. A modifier always draws one more, Double draws two, and a shot ends the cast."), 350, 15, Kit.DIM, "bold"); btn.call(Rect2(r.end.x - 106, r.end.y - 38, 92, 28), Loc.t("Got it"), "ok")

# ------------------------------------------------------------------ undo
func _snap() -> Dictionary: return {"room": [Game.session, Game.practice, Game.test_mode], "inv": {} if Game.test_mode else Game.inv.duplicate(), "perks": Game.perks.duplicate() if Game.test_mode else [], "gold": Game.gold, "p": Game.powers.duplicate(), "s": Game.powers.map(func(p): return p.slots.duplicate()), "c": Game.powers.map(func(p): return p.pot), "pots": Game.pots.duplicate()}

func _same(a: Dictionary, b: Dictionary) -> bool: return a.inv == b.inv and a.perks == b.perks and a.gold == b.gold and is_same(a.p[0], b.p[0]) and a.s == b.s and is_same(a.c[0], b.c[0]) and is_same(a.c[1], b.c[1]) and a.pots.size() == b.pots.size()

func _keep(b: Dictionary) -> void:
	var a := _snap(); if _same(a, b): return
	undos.append([b, a]); if undos.size() > 20: undos.pop_front()

func can_undo() -> bool:
	## Only while both powers are as that change left them and what it paid out is still here. Loot found since is kept.
	if undos.is_empty() or undos[-1][1].room != [Game.session, Game.practice, Game.test_mode]: return false
	var b: Dictionary = undos[-1][0]; var a: Dictionary = undos[-1][1]
	if Game.test_mode and a.perks != Game.perks: return false
	for i in 2: if not is_same(Game.powers[i], a.p[i]) or Game.powers[i].slots != a.s[i] or not is_same(Game.powers[i].pot, a.c[i]): return false
	if Game.gold < a.gold - b.gold: return false
	var n: Array = [b, a].map(func(s): return int(s.inv.values().reduce(func(x, v): return x + v, 0)) + s.pots.size()); if n[0] > n[1] and Game.bag_used() + n[0] - n[1] > maxi(Game.bag_size(), n[0]): return false      # what you found since took its place
	for id in a.inv: if Game.inv.get(id, 0) < a.inv[id] - b.inv.get(id, 0): return false
	return a.pots.all(func(p): return b.pots.any(is_same.bind(p)) or Game.pots.any(is_same.bind(p)))

func undo() -> void:
	if not can_undo(): Sfx.play("deny", -8.0); return
	drag = {}      # it may not be where it was picked up any more
	var u: Array = undos.pop_back(); var b: Dictionary = u[0]; var a: Dictionary = u[1]; Game.gold -= a.gold - b.gold
	if Game.test_mode: Game.perks.assign(b.perks)
	var ids := {}; ids.merge(a.inv); ids.merge(b.inv)
	for id in ids: Game.inv[id] = Game.inv.get(id, 0) - a.inv.get(id, 0) + b.inv.get(id, 0); if Game.inv[id] <= 0: Game.inv.erase(id)
	var later := Game.pots.filter(func(p): return not a.pots.any(is_same.bind(p))); Game.pots.assign(b.pots + later)
	for i in 2: var p: Power = b.p[i]; Game.powers[i] = p; p.pot = b.c[i]; p.set_slots(b.s[i]); p.mana = minf(p.mana, p.pot.mana)
	Sfx.play("slot", -5.0, 0.75); Game.touch()

# ------------------------------------------------------------------ input
const NAV := ["friend", "look", "slot", "gift", "potslot", "inv", "pot", "more", "filter", "lens", "scrap", "undo", "clear_hand", "close", "ground", "drink", "answer", "core", "perk", "mine", "choose", "target", "sweep", "pack", "immortal", "why", "whytab", "whypage"]

func _unhandled_key_input(e: InputEvent) -> void:
	if not visible or not e.pressed or not Game.act_of(e) in ["", "run", "comm"]: return      # these two can wait: X clears a card in here, and sprints out there
	var d: Vector2 = {KEY_LEFT: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT, KEY_UP: Vector2.UP, KEY_DOWN: Vector2.DOWN}.get(e.physical_keycode, Vector2.ZERO)
	if seek.has_focus():      # down goes from the field into the bag, everything else is typing
		if d != Vector2.DOWN: return
		mouse = seek.get_rect().get_center() - Vector2(seek.size.x * 0.45, 0); seek.release_focus()
	if d != Vector2.ZERO: _nav(d)
	elif e.echo: return
	elif e.physical_keycode == KEY_Z: undo()
	elif e.physical_keycode == KEY_SLASH and not seek.on: seek.toggle(); scroll = 0.0
	elif e.physical_keycode == KEY_J and Game.ideas > 0 and not Game.free_build(): _idea()
	elif e.physical_keycode == KEY_X: _clear(_card(_at(mouse)))
	elif e.physical_keycode == KEY_H: _toggle_why(focus)
	elif e.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]: _enter()
	else: return
	still = 0.0; get_viewport().set_input_as_handled()

var putting := ""            # what goes into the next module you click, see Game.build_in
func _idea() -> void:
	## J at a module in the bag picks it up, J at a slot (or a click) puts it in there.
	var a := _at(mouse)
	if putting != "" and not a.is_empty() and a[1] == "slot": _put_in(a[2]); return
	if putting != "" or a.is_empty() or a[1] != "inv": putting = ""; Sfx.play("ui", -10.0); return
	if Game.fits_in(a[2]): putting = a[2]; Sfx.play("slot", -6.0, 1.2)
	else: Game.toast(Loc.t("It does not fit into anything in your powers."), Kit.RED); Sfx.play("deny", -8.0)
func _put_in(at: Array) -> void:
	var id: String = Game.powers[at[0]].slots[at[1]]; var k := putting; putting = ""
	if id != "" and Game.build_in(id, k): undos.clear(); Fx.sparks(Game.player.center(), Kit.MINT, 24, 8.0)
	else: Game.toast(Loc.t("These two do not go together."), Kit.RED); Sfx.play("deny", -8.0)

func _nav(d: Vector2) -> void:
	kb = true; var cur := _at(mouse); var from: Vector2 = cur[0].get_center() if not cur.is_empty() and cur[1] in NAV else mouse; var best := {}
	var items := ["inv", "core", "perk"] if Game.test_mode else ["inv", "pot"]
	for a in areas:
		if not a[1] in NAV or (a[1] == "drink" and (d.y != 0.0 or not drag.is_empty())) or (drag.has("drink") and a[1] != "ground"): continue      # a drink can only go to the ground, and nothing goes onto one
		var v: Vector2 = a[0].get_center() - from; var along := v.dot(d); if along < 6.0: continue
		var s := along + absf(v.dot(d.orthogonal())) * 2.5; var shelf: bool = a[1] in items
		if s < best.get(shelf, [1e9])[0]: best[shelf] = [s, a[0].get_center()]
	if not cur.is_empty() and cur[1] in items and d.x == 0.0 and not best.has(true) and (scroll < maxs if d.y > 0 else scroll > 0.0): scroll += d.y * (_row_step if Game.test_mode else 54.0); return      # the next row is out of sight
	var to: Array = []
	for k in best: if to.is_empty() or best[k][0] < to[0]: to = best[k]
	if to.is_empty(): return
	mouse = to[1]; Game.ui.at = mouse

func _enter() -> void:
	kb = true; var a := _at(mouse)
	if drag.has("grab"): _up(a); return
	_down(a)
	if drag.has("card"): var b := _snap(); swap(); drag = {}; _keep(b)
	elif drag.has("press"): _up(a)
	elif not drag.is_empty(): drag.grab = true

func _at(p: Vector2) -> Array:
	for i in range(areas.size() - 1, -1, -1): if areas[i][0].has_point(p): return areas[i]
	return []

func tab(d: int) -> void:
	## The next kind of thing in the bag.
	var to := clampi(filter + d, -1, HIDDEN if Game.test_mode else (TARGETS if Game.practice else CORES)); if to != filter: filter = to; scroll = 0.0; Sfx.play("ui", -10.0)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouse: mouse = e.position; still = 0.0; kb = false
	if e is InputEventMouseMotion and turning and not calm: Game.player.turn(e.relative * (1.0 if Game.ui.held() else 1.8))
	if e is InputEventMouseButton:
		var a := _at(mouse)
		if e.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP] and not a.is_empty() and a[1] == "filter":      # over the tabs it goes through them
			if e.pressed: tab(1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed: scroll += _row_step if Game.test_mode else 60.0
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed: scroll -= _row_step if Game.test_mode else 60.0
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed: _down(_at(mouse)); turning = _at(mouse).is_empty()
			else: turning = false; _up(_at(mouse))
		elif e.button_index == MOUSE_BUTTON_RIGHT:
			if not e.pressed and drag.has("card"): _up([])
			turning = e.pressed and _at(mouse).is_empty()
			if e.pressed and not turning: _down(_at(mouse)); if drag.has("id") or drag.has("pot"): var b := _snap(); _click(1); _keep(b)
			if drag.has("cast") or drag.has("drink"): drag = {}
		accept_event()

func _down(a: Array) -> void:
	press = mouse; drag = {}; if seek.has_focus() and (a.is_empty() or not a[1] in ["seek", "lens"]): seek.release_focus()
	if putting != "" and not a.is_empty() and a[1] == "slot": _put_in(a[2]); return
	putting = ""
	if a.is_empty(): return
	if a[1] != "why" and _card(a) >= 0: about = _card(a)
	match a[1]:
		"filter": filter = a[2]; scroll = 0; Sfx.play("ui", -10.0)
		"lens": seek.toggle(); scroll = 0.0; Sfx.play("ui", -10.0)
		"seek": seek.type()
		"inv": drag = {"id": a[2], "from": []}
		"slot": var s: String = Game.powers[a[2][0]].slots[a[2][1]]; if s != "": drag = {"id": s, "from": a[2]}
		"gift": Game.toast(Loc.t("It is part of the potential and cannot be moved."), Kit.SUN, "a_always"); Sfx.play("deny", -10.0)
		"cast": drag = {"cast": a[2], "off": _along(a[2][0], a[0].position.y + 4.0) - a[2][1], "low": mouse.y - a[0].position.y - 4.0}
		"pot": drag = {"pot": Game.pots[a[2]], "k": a[2]}
		"drink": if not Game.free_build() and Game.drinks[a[2]] > 0: drag = {"drink": a[2]}
		"head", "potslot": drag = {"card": a[2]}
		"scrap", "undo", "clear_hand", "answer", "more", "choose": drag = {"press": a[1], "data": a[2]}
		"core": drag = {"pot": Mods.pot_base(a[2] / 5, a[2] % 5), "k": -1}
		"perk":
			var before := _snap() if Game.test_mode else {}
			Game.toggle_perk(a[2]); Sfx.play("slot", -6.0, 1.2 if Game.has(a[2]) else 0.8)
			if Game.test_mode: _keep(before)
		"target": Game.target(a[2]); Sfx.play("slot", -6.0)
		"sweep": Game.clear_targets(); Sfx.play("slot", -8.0, 0.8)
		"pack": Game.target_group(); Sfx.play("slot", -6.0)
		"why": _toggle_why(a[2])
		"whytab": about = a[2]; Sfx.play("ui", -10.0)
		"whypage": why_page = (why_page + 1) % 3; Sfx.play("ui", -10.0)
		"immortal": Game.immortal = not Game.immortal; Sfx.play("ui", -8.0)
		"friend": friend = 0 if friend == a[2] else a[2]; Sfx.play("slot", -8.0, 1.1 if friend else 0.9)
		"close": Game.ui.close_all()

var why_page := 0            # 1 and 2: the rules, with pictures
func _toggle_why(i: int) -> void:
	## H, or the button on a power. On the other power it moves the explanation there.
	Sfx.play("ui", -10.0); Game.settings.explain = not Game.settings.explain or about != i; about = i; why_page = 0

func _up(a: Array) -> void:
	if drag.is_empty(): return
	var b := _snap(); var k: String = a[1] if not a.is_empty() else ""
	if drag.has("press"):       # buttons act on release, so a slip can still be slid off
		var hit: bool = k == drag.press and str(a[2]) == str(drag.data); drag = {}
		if not hit: return
		match k:
			"scrap": _scrap_extra()
			"undo": undo(); return
			"clear_hand": _clear(a[2]); return
			"more": Game.buy_pocket(); return      # undo does not take it back
			"choose": Game.ui.unfold(); return
			"answer":
				if a[2] is int: _answer(a[2])
				elif str(a[2]) == "ok": guess = {}
				else:
					guess = {}; for s in ["lab", "test", "guess"]: Game.did(s)
		_keep(b); return
	if drag.has("card"):
		if _swapping(): swap()
		drag = {}; _keep(b); return
	if (drag.has("cast") or drag.has("drink")) and not _carrying(): drag = {}; return
	if not drag.has("cast") and not drag.has("drink") and mouse.distance_to(press) < 6.0 and not (alt and drag.has("far")): _click(focus if kb else 0); _keep(b); return
	var to := _plan()
	if _outside():
		if _let_fall(): undos.clear(); b = _snap()
	elif drag.has("drink"): pass      # back where it was
	elif not to.is_empty(): _settle(to)
	elif drag.has("pot"):
		if k != "why" and _card(a) >= 0: equip_pot(_card(a), drag.k)
		elif drag.k < 0: pass          # practice potentials come from nowhere and go back there
		elif k == "scrap": Game.pots.remove_at(drag.k); _scrapped(Loc.pot(drag.pot.name), int(Game.pot_price(drag.pot) * 0.3))
	elif drag.has("cast"):
		if _card(a) >= 0: Game.toast(Loc.t("Not enough slots"), Kit.RED); Sfx.play("deny", -8.0)
		elif k in BAG and not Game.bag_fits(_group().size()): Game.bag_full()
		elif k in BAG:
			for id in _lift(): Game.add_mod(id, 1, true)
			Sfx.play("slot", -8.0, 0.8)
		elif k == "scrap": var ids := _lift(); _scrapped(Loc.t(Mods.get_mod(ids[0]).name) if ids.size() == 1 else Loc.f("{0} modules", [ids.size()]), _worth(ids), ids)
	else:
		match k:
			"slot": place(drag.id, drag.from, a[2])
			"panel", "head", "potslot", "cast", "gift":
				var f := _near(_card(a)) if k != "gift" else -1; if f < 0: f = _free(_card(a))
				if f >= 0: place(drag.id, drag.from, [_card(a), f])
			_ when k in BAG: if not drag.from.is_empty(): unequip(drag.from)
			"scrap": if _take(): _scrapped(Loc.t(Mods.get_mod(drag.id).name), int(Game.price(drag.id) * 0.3), [drag.id])
	drag = {}; Game.touch(); _keep(b)

func _let_fall() -> bool:
	## What you carry lands in front of you, for whoever comes first. Of the drinks only one. True if undo must not bring back what was there before.
	if Game.free_build(): return false
	Sfx.play("dash", -8.0)
	if drag.has("drink"): Game.throw_drink(drag.drink); return false
	if drag.has("pot"): Game.throw_item(Game.pack_pot(drag.pot), true); Game.pots.remove_at(drag.k)
	elif drag.has("cast"): for id in _lift(): Game.throw_item("m:" + id, true)
	elif _take(): Game.throw_item("m:" + drag.id, true)
	return true

# ------------------------------------------------------------------ groups, and making room
const BAG := ["shelf", "inv", "more", "filter", "lens", "seek", "pot", "core", "target", "perk", "sweep", "pack", "immortal"]      # let go here, it goes back to the bag

static func _card(a: Array) -> int:
	## The power an area belongs to, or -1.
	if a.is_empty(): return -1
	return a[2][0] if a[1] in ["slot", "cast", "gift"] else (a[2] if a[1] in ["panel", "head", "potslot", "why"] else -1)

static func pushed(row: Array, s: int, block: Array) -> Array:
	## The row with the block put in at s. What stands from there on moves back, no further than the empty slots behind it make necessary. [] if there are too few.
	var rest := row.slice(s)
	for _k in block.size():
		var e := rest.find(""); if e < 0: return []
		rest.remove_at(e)
	return row.slice(0, s) + block + rest

static func slid(row: Array, from: int, n: int, to: int) -> Array:
	## The row with n slots from there moved to another place. What they pass closes up behind them.
	var rest := row.slice(0, from) + row.slice(from + n); return rest.slice(0, to) + row.slice(from, from + n) + rest.slice(to)

static func squeezed(row: Array, g: int, block: Array) -> Array:
	## The row with the block pushed in at g, and the slot where it begins: [slots, first]. What stands there moves back, or forward if there is nothing empty behind. [] if there is no room.
	var back := pushed(row, g, block); if not back.is_empty(): return [back, g]
	var turned := row.duplicate(); turned.reverse(); var other := block.duplicate(); other.reverse(); var ahead := pushed(turned, row.size() - g, other); ahead.reverse()
	return [] if ahead.is_empty() else [ahead, g - block.size()]

func _near(i: int) -> int:
	## The slot of power i closest to the mouse, or -1 if it is not on the row.
	var q: Array = seats[i]; if mouse.y < q[2] - 8.0 or mouse.y > q[2] + (q[6] - 1) * q[5] + q[3] + 8.0: return -1
	return mini(_line(i, mouse.y) * q[4] + clampi(roundi((mouse.x - q[0] - q[3] * 0.5) / q[1]), 0, q[4] - 1), Game.powers[i].slots.size() - 1)
func _plan() -> Dictionary:
	## How the rows will be if you let go here: {rows: {power: slots}, i, s, n: the power, first slot and length of what you carry}.
	## With Alt it is pushed in, and the others make room. A group slides along its own row without it, and trades places with what is in the other one. Empty for everything that goes the ordinary way.
	if not _carrying() or drag.has("pot") or drag.has("drink") or _outside(): return {}
	var i := _card(_at(mouse)); if i < 0: return {}
	var row: Array = Game.powers[i].slots
	if drag.has("cast"):
		var c: Array = drag.cast; var n: int = c[2] - c[1] + 1; if n > row.size(): return {}
		var s := clampi(roundi(_along(i, mouse.y - drag.low + seats[i][3] * 0.5) - drag.off), 0, row.size() - n)
		if c[0] == i: return {"rows": {i: slid(row, c[1], n, s)}, "i": i, "s": s, "n": n}
		var old: Array = Game.powers[c[0]].slots; var block := old.slice(c[1], c[2] + 1); var back := row.slice(s, s + n); var to := row.slice(0, s) + block + row.slice(s + n); var put := squeezed(row, s, block) if alt and back.any(func(id): return id != "") else []
		if not put.is_empty(): to = put[0]; s = put[1]; back.fill("")
		return {"rows": {i: to, c[0]: old.slice(0, c[1]) + back + old.slice(c[2] + 1)}, "i": i, "s": s, "n": n}
	var t := _near(i); if not alt or t < 0 or row[t] == "" or drag.from == [i, t]: return {}
	if not drag.from.is_empty() and drag.from[0] == i: return {"rows": {i: slid(row, drag.from[1], 1, t)}, "i": i, "s": t, "n": 1}
	var put := squeezed(row, t, [drag.id]); if put.is_empty(): return {}
	var rows := {i: put[0]}
	if not drag.from.is_empty(): var left: Array = Game.powers[drag.from[0]].slots.duplicate(); left[drag.from[1]] = ""; rows[drag.from[0]] = left
	return {"rows": rows, "i": i, "s": put[1], "n": 1}

func _settle(p: Dictionary) -> void:
	if drag.has("id") and drag.from.is_empty():
		if not Game.remove_mod(drag.id): return
		if Game.is_find(drag.id): Game.did("equip")
	for i in p.rows: Game.powers[i].set_slots(p.rows[i])
	Sfx.play("slot", -4.0)

func _group() -> Array: return Game.powers[drag.cast[0]].slots.slice(drag.cast[1], drag.cast[2] + 1).filter(func(id): return id != "")      # the modules of the group you carry
func _lift() -> Array:
	## The same, and takes them out.
	var ids := _group(); var p: Power = Game.powers[drag.cast[0]]; for k in range(drag.cast[1], drag.cast[2] + 1): p.slots[k] = ""
	p.reset(); return ids
static func _worth(ids: Array) -> int: return ids.reduce(func(n, id): return n + int(Game.price(id) * 0.3), 0)

func _scrapped(what: String, n: int, ids := []) -> void:
	Game.gold += n; for id in ids: Feats.scrapped(id)
	Game.toast(Loc.f("Scrapped {0} for {1} coins", [what, Kit.num(n)]), Kit.SUN, "coin"); Sfx.play("coin")

func _take() -> bool:
	if drag.from.is_empty(): return Game.remove_mod(drag.id)
	var p: Power = Game.powers[drag.from[0]]; p.slots[drag.from[1]] = ""; p.reset(); return true

func _free(i: int) -> int: return Game.powers[i].slots.find("")

const BIN_TIP := Vector2(4, 5)
var alt := false             # Alt is held, see _input
func _input(e: InputEvent) -> void:
	## Whoever leaves the window with Alt and Tab lets go of it elsewhere, and Input would go on calling it held. But every mouse event says how it really is.
	if e is InputEventKey and e.physical_keycode == KEY_ALT: alt = e.pressed
	elif e is InputEventMouse: alt = e.alt_pressed
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]: alt = false
func selling() -> bool: return visible and not Game.free_build() and drag.is_empty() and alt and not _at(mouse).is_empty()      # Alt is down: a click scraps, and the pointer is a bin
func _value(a: Array) -> int:
	## What Alt and a click here would bring, or -1.
	if a.is_empty(): return -1
	match a[1]:
		"inv": return int(Game.price(a[2]) * 0.3)
		"pot": return int(Game.pot_price(Game.pots[a[2]]) * 0.3)
		"slot": var id: String = Game.powers[a[2][0]].slots[a[2][1]]; return int(Game.price(id) * 0.3) if id != "" else -1
	return -1

func _click(i: int) -> void:
	## A click without dragging. From the bag it goes to power i, the one this button fires. In a power the left button takes it out and the right one hands it to the other power. With Alt it is scrapped.
	if alt and not Game.free_build():
		if drag.has("pot"): Game.pots.remove_at(drag.k); _scrapped(Loc.pot(drag.pot.name), int(Game.pot_price(drag.pot) * 0.3))
		elif _take(): _scrapped(Loc.t(Mods.get_mod(drag.id).name), int(Game.price(drag.id) * 0.3), [drag.id])
	elif drag.has("pot"):
		var out: int = _fit(i, drag.pot)[1].size()
		if out > 0 and drag.k >= 0 and not (is_same(armed.get("pot"), drag.pot) and armed.i == i and open_t - armed.t < 4.0): armed = {"pot": drag.pot, "i": i, "t": open_t}; Game.toast(Loc.f("Fewer slots: {0} modules go back to the bag. Click again to swap.", [out]), Kit.SUN, "pot"); Sfx.play("deny", -10.0); drag = {}; return
		armed = {}; equip_pot(i, drag.k)
	elif not drag.from.is_empty() and (i == 0 or kb): unequip(drag.from)
	else:
		var to := i if drag.from.is_empty() else 1 - int(drag.from[0])
		if _free(to) >= 0: place(drag.id, drag.from, [to, _free(to)])
		else: Game.toast(Loc.t("No empty slots"), Kit.RED); Sfx.play("deny", -8.0)
	drag = {}; Game.touch()

func _clear(i: int) -> void:
	## X over a power: all its modules go back to the bag.
	if i < 0 or not drag.is_empty(): return
	var p: Power = Game.powers[i]; var ids := p.slots.filter(func(id): return id != ""); if ids.is_empty(): return
	if not Game.bag_fits(ids.size()): Game.bag_full(); return
	var b := _snap(); for id in ids: Game.add_mod(id, 1, true)
	p.slots.fill(""); p.reset(); Sfx.play("slot", -6.0, 0.7); Game.touch(); _keep(b)
	if not Game.test_mode: Game.toast(Loc.t("Everything is back in the bag. Z brings it back."), Kit.SUN)

func place(id: String, from: Array, to: Array) -> void:
	var b: Power = Game.powers[to[0]]; var old: String = b.slots[to[1]]
	if from == to: return
	if from.is_empty():
		if not Game.remove_mod(id): return
		if Game.is_find(id): Game.did("equip")
		if old != "": Game.add_mod(old, 1, true)
	else: Game.powers[from[0]].slots[from[1]] = old; Game.powers[from[0]].reset()
	b.slots[to[1]] = id; b.reset(); Sfx.play("slot", -4.0)

func unequip(at: Array) -> void:
	if not Game.bag_fits(): Game.bag_full(); return
	var p: Power = Game.powers[at[0]]; Game.add_mod(p.slots[at[1]], 1, true); p.slots[at[1]] = ""; p.reset(); Sfx.play("slot", -8.0, 0.8)

func swap() -> void:
	## The two powers trade places, so left click fires what right click did. Mana and recharge go along.
	about = 1 - about
	for a in [Game.powers, dps, delta, delta_t, was, change, versus, seen, slide]: a.reverse()
	slide[0] += card_h; slide[1] -= card_h; Sfx.play("slot", -4.0, 0.9); Game.touch()

func equip_pot(i: int, k: int) -> void:
	var p: Power = Game.powers[i]; var old := p.pot
	if k < 0: p.set_pot(drag.pot); Sfx.play("pickup_rare", -8.0); return
	if not Game.bag_fits(_fit(i, Game.pots[k])[1].size()): Game.bag_full(); return      # what has no slot any more needs a place
	for m in p.set_pot(Game.pots[k]): Game.add_mod(m, 1, true)
	Game.pots[k] = old; Game.did("equip"); Sfx.play("pickup_rare", -8.0)

func _extra() -> Array:      # [copies beyond two, coins for them]
	var n := 0; var g := 0
	for id in Game.inv: var k := maxi(Game.inv[id] - 2, 0); n += k; g += k * int(Game.price(id) * 0.3)
	return [n, g]

func _scrap_extra() -> void:
	var g := 0
	for id in Game.inv.keys():
		while Game.inv.get(id, 0) > 2: Game.remove_mod(id); Feats.scrapped(id); g += int(Game.price(id) * 0.3)
	if g > 0: Game.gold += g; Game.toast(Loc.f("Scrapped extras for {0} coins", [Kit.num(g)]), Kit.SUN, "coin"); Sfx.play("buy", -4.0); Game.touch()
