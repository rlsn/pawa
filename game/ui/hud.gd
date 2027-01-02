class_name Hud
extends Control
## Everything drawn over the action. Drawing it costs more than most of what it talks about, so it comes in two halves: what moves with the view
## is drawn for every picture, the rest PACE times a second by a second Hud, the still one, into a picture of its own that only has to be laid on top.
const PACE := 15.0
const TOLD := ["toasts", "ban", "hp_lag", "boss_lag", "biome", "biome_t", "gold_show", "gold_pop", "step", "step_t", "step_done", "move_t", "fell_t", "deck_n", "sign_t", "cards", "dial"]      # what the still one has to know, all of it kept by the other

var still: Hud; var of: Hud            # the still one, and on the still one whose it is
var pane: SubViewport; var sheet: TextureRect; var due := 0.0; var since := 0.0; var _like := []
var over: Control                      # on top of the still half: what turns with the view
var dial := {}                         # you on the radar, {me, cone}, how wide the compass is, {way}, where it says that you are down, {down}, and what stands under a card, {note}
var shop: ShopUi

var toasts: Array = []
var ban := {}                  # boss banner
var hit_t := 9.0; var crit_t := 9.0; var kill_t := 9.0; var kill_big := false; var hit_w := 0.0; var crit_a := 9.0; var crit_n := 0; var ready_t := [9.0, 9.0]; var left_was := [0.0, 0.0]; var touch_t := 9.0; var touch_c := Color.WHITE
var hp_lag := 1.0; var boss_lag := 1.0
var biome := -1; var biome_t := 9.0
var in_sight := {}
var sight_due := 0.0
var vig: GradientTexture2D
var gold_show := 0.0; var gold_pop := 0.0; var gold_last := 0
var step := 0; var step_t := 0.0; var step_done := 0.0
var near_t := 0.0; var near_key := ""
var move_t := 0.0
var fell := -1; var fell_t := 9.0      # world bosses beaten, and how long ago that number went up
var deck_n := 1.0                      # how many modules wide the build under the health bar is, on its way to the real number

const STEPS := [
	["dummy", "Shoot a training dummy twice", ["LMB", "RMB"]], ["build", "Open your powers", ["build"]], ["lab", "Boost and double your sparks", ["build"]], ["test", "Close the editor and fire the new cast", ["LMB"]], ["guess", "Change the order and predict the next cast", ["build"]],
	["kill", "Defeat 3 monsters and grab what they drop", []], ["equip", "Fit something you found into a power", ["build"]], ["loot", "Open, buy or win something", ["use"]], ["boss", "Follow a red marker and challenge a world boss", ["map"]]]

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
	if of: set_process(false); return
	pane = SubViewport.new(); pane.transparent_bg = true; pane.disable_3d = true; pane.gui_disable_input = true; pane.size_2d_override_stretch = true; pane.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(pane)
	still = Hud.new(); still.of = self; pane.add_child(still)
	sheet = TextureRect.new(); sheet.texture = pane.get_texture(); sheet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; sheet.mouse_filter = MOUSE_FILTER_IGNORE; sheet.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA; sheet.material = m; add_child(sheet)      # drawn onto nothing, its colours are multiplied with their alpha already
	over = Control.new(); over.mouse_filter = MOUSE_FILTER_IGNORE; over.set_anchors_and_offsets_preset(PRESET_FULL_RECT); over.draw.connect(_over); add_child(over); shop = ShopUi.new(); add_child(shop)
	vig = GradientTexture2D.new(); vig.fill = GradientTexture2D.FILL_RADIAL; vig.fill_from = Vector2(0.5, 0.5); vig.fill_to = Vector2(1.0, 0.9); vig.width = 256; vig.height = 256
	var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 0)); g.set_color(1, Color.WHITE); g.add_point(0.55, Color(1, 1, 1, 0)); vig.gradient = g
	Game.toast_added.connect(func(t, c, i, s): toasts.append({"t": 0.0, "s": t, "c": c, "i": i, "sub": s, "life": 6.5 if s != "" else 4.2}); if toasts.size() > 7: toasts.pop_front())
	Game.banner.connect(func(t, s, c): ban = {"t": 0.0, "s": t, "sub": s, "c": c})
	Game.touched.connect(func(el): touch_t = 0.0; touch_c = _elem(el); Sfx.play("magic", -26.0, 1.6))
	Game.killmark.connect(func(big): kill_big = big or kill_big and kill_t < 0.38; kill_t = 0.0)
	Game.hitmark.connect(func(c):      # a hundred hits in one picture are one mark and one sound
		if hit_t == 0.0 and (not c or crit_t == 0.0): return
		var w: float = Feel.I.loud.get("w", 0.15) if Feel.I else 0.15; hit_w = maxf(w, hit_w * exp(-hit_t * 9.0)); hit_t = 0.0
		if not c: Sfx.play("hit", -14.0 + 4.0 * w, randf_range(1.02, 1.14) - 0.22 * w); return
		crit_n = crit_n + 1 if crit_t < 0.9 else 0; crit_a = 0.0 if crit_t > 0.14 else minf(crit_a, SLAM); crit_t = 0.0      # in a hail of criticals the mark stays up instead of flickering
		Sfx.play("crit", -8.0, (1.0 + 0.045 * mini(crit_n, 8)) * randf_range(0.97, 1.03)))      # and they climb the scale

func begin() -> void:
	## The first steps once more, from the top.
	for s in STEPS: Game.tut.erase(s[0])
	step = 0; step_t = 0.0; step_done = 0.0

func _process(dt: float) -> void:
	visible = Game.playing
	if not visible: step = 0; biome = -1; fell = -1; due = 0.0; return
	for t in toasts: t.t += dt
	toasts = toasts.filter(func(t): return t.t < t.life)
	if not ban.is_empty(): ban.t += dt; if ban.t > 4.8: ban = {}
	sign_t += dt; hit_t += dt; crit_t += dt; crit_a += dt; kill_t += dt; touch_t += dt; biome_t += dt; step_t += dt; gold_pop = maxf(gold_pop - dt * 4.0, 0.0)
	var p := Game.player; _ready_yet(dt)
	hp_lag = lerpf(hp_lag, p.hp / p.max_hp, dt * 4.0)
	if Game.boss: boss_lag = lerpf(boss_lag, Game.boss.bar(), dt * 3.0)
	else: boss_lag = 1.0
	if Game.gold > gold_last: gold_pop = 1.0
	gold_last = Game.gold; gold_show = move_toward(gold_show, Game.gold, maxf(absf(Game.gold - gold_show) * dt * 6.0, dt * 20.0))
	if Vector2(p.velocity.x, p.velocity.z).length() > 3.0: move_t += dt
	var b := World.I.biome(p.global_position.x, p.global_position.z, p.global_position.y)
	if b != biome and not Terrace.on(Game.player.global_position): biome = b; biome_t = 0.0
	var bn: int = Game.tier(); fell_t = 0.0 if fell >= 0 and bn > fell else fell_t + dt; fell = bn
	deck_n = lerpf(deck_n, _boss_build().size(), 1.0 - exp(-dt * 14.0)); MateUi.hint()
	if step < STEPS.size():
		var id: String = STEPS[step][0]
		if id == "dummy" and Game.tut.has("kill"): Game.did("dummy")
		if id == "lab" and not BuildUi.lab_ready(): for k in ["lab", "test"]: Game.did(k)      # this one needs four modules, and most start with others
		if id == "guess" and Game.powers[0].slots.filter(func(s): return s != "").size() < 2: Game.did("guess")      # nothing to put in another order
	if step < STEPS.size() and Game.tut.has(STEPS[step][0]):
		step_done += dt
		if step_done > (0.9 if step_t > 1.0 else 0.0): step += 1; step_t = 0.0; step_done = 0.0
	queue_redraw(); over.queue_redraw(); _refresh(dt)

func _refresh(dt: float) -> void:
	## Has the still one draw again when it is time, and at once while something glides or the screen is laid out in another way.
	var b: BuildUi = Game.ui.build; var like := [size, get_window().size, Game.ui_open, b.visible, Game.ui.map.visible, b.dock_w(), b.why_w(), Game.ui.chat.lift, Game.boss == null, Game.player.down]
	var glides: bool = not ban.is_empty() or biome_t < 0.4 or sign_t < 0.4 or toasts.any(func(t): return t.t < 0.2)
	due -= dt; since += dt; if due > 0.0 and like == _like and not glides: return
	due = 1.0 / PACE; _like = like; pane.size = get_window().size.maxi(2); pane.size_2d_override = Vector2i(size.round()).maxi(2)
	still.queue_redraw(); pane.render_target_update_mode = SubViewport.UPDATE_ONCE

func _draw() -> void:
	var p := Game.player
	if p == null: return
	if of: for k in TOLD: set(k, of.get(k))
	if of: since = of.since; of.since = 0.0; dial.clear(); _still(size, p); return
	var S := size; var cam := p.cam
	var low := clampf(1.0 - p.hp / p.max_hp * 2.6, 0.0, 1.0)
	var red := maxf(clampf(0.75 - p.hurt_t * 1.6, 0.0, 0.7), low * (0.45 + 0.12 * sin(Fx.I.now * 5.0)))
	if red > 0.01: draw_texture_rect(vig, Rect2(Vector2.ZERO, S), false, Color(1, 0.08, 0.16, red))
	if p.chill > 0.1: draw_texture_rect(vig, Rect2(Vector2.ZERO, S), false, Color(0.55, 0.9, 1, p.chill * 0.6))
	if p.flow > 0.5: draw_texture_rect(vig, Rect2(Vector2.ZERO, S), false, Color(1, 1, 1, (p.flow - 0.5) * 0.18))
	if Game.ui_open:
		if Game.ui.build.visible: _world_marks(cam, S); _hurt_from(S, p)
		return
	_world_marks(cam, S); _cross(S, p)
	if not _cine(p): _edge_of_world(S, p)
	_hurt_from(S, p)

func _cine(p: Player) -> bool: return not ban.is_empty() and ban.t < 2.4 and not p.down      # let a boss have its entrance

func _still(S: Vector2, p: Player) -> void:
	if Game.settings.fps: var f := int(Engine.get_frames_per_second()); Kit.text(self, Vector2(36, 22), "%d fps" % f, 15, Color.WHITE if f >= 50 else Kit.SUN if f >= 30 else Kit.RED, "num", 0, 0.0, 5)
	if Game.practice and (not Game.ui_open or (Game.ui.build.visible and (Game.ui.build.why_w() == 0.0 or Game.ui.build.why_rect(S.x - Game.ui.build.dock_w(), S).position.x > 345.0))): _practice()
	if Game.ui_open:
		if Game.ui.build.visible: _beside(S, p)
		elif Game.ui.map.visible: _toasts(S)
		return
	if _cine(p): _banner(S); _vitals(S, p); return      # the entrance never hides how you are doing
	_vitals(S, p)
	for i in 2: _power(i, Vector2(S.x - 360, S.y - 162 + i * 72), Game.powers[i])
	_radar(Vector2(S.x - 130, 130), 108.0, p); _corner(S)
	if Game.boss: _boss_bar(S)
	elif Floors.endless(): _wave_bar(S)
	elif S.x >= 880.0: var w := minf(600.0, S.x - 640.0); dial.way = w; Kit.box(self, Rect2((S.x - w) * 0.5, 21, w, 34), Color(Kit.INK, 0.62), Color(0, 0, 0, 0), 0, 17)
	var top := _party(40.0 if Game.boss else _steps())      # the boss bar needs that corner
	if p.down: pass      # the big word goes where the signs would be
	elif Floors.endless() and ban.is_empty() and not Game.boss: _wave_sign(S)
	elif not _arcade(S, p) and biome_t < 4.2 and ban.is_empty() and Game.boss == null: _station_sign(S)
	if not ban.is_empty() and not p.down: _banner(S)
	_prompt(S, p); if not p.down: _tickets(S)
	if p.down: _down(S, p)
	elif move_t < 6.0 and Game.stats.time < 600.0 and Game.choices() == 0:
		var l := [Pad.steer() + [Loc.t("Move")], [Game.key_name("jump"), Loc.t("Jump, twice")], [Game.key_name("dash"), Loc.t("Dash, hold to sprint")]]
		var fits := Kit.keys_w(l) < S.x - 800.0      # between your health and your powers. In a narrow window there is only room above the powers, and only while nobody speaks there
		if fits or Game.ui.talk.line.is_empty() and Game.ui.talk.lines.is_empty(): Kit.keys(self, Vector2(S.x * 0.5, S.y - 44.0) if fits else Vector2(S.x - 40.0, S.y - 190.0), l, smoothstep(6.0, 4.5, move_t), 1 if fits else 2)
	_toasts(S, top)

func _hurt_from(S: Vector2, p: Player) -> void:
	for h in p.hurt_dirs:       # where that came from
		var rel := Vector2(h[0].x, h[0].z).rotated(p.yaw); var an := rel.angle(); var c := S * 0.5
		draw_arc(c, 116, an - 0.3, an + 0.3, 14, Color(1, 0.2, 0.3, 1.0 - h[1]), 8.0, true)

func _beside(S: Vector2, p: Player) -> void:
	## The part of the HUD that keeps you alive, squeezed next to the power editor.
	S.x -= Game.ui.build.dock_w(); _vitals(S, p); S.x = maxf(S.x - Game.ui.build.why_w(), 330.0); var wide := S.x > 800.0
	if wide or (not Game.boss and S.x > 380.0): _radar(Vector2(S.x - 130, 130), 108.0, p)
	if Game.boss: _boss_bar(Vector2(S.x - (246.0 if wide else 0.0), S.y))
	var own: float = Game.ui.build.own_end(); var top := _party(own if own > 0.0 else (40.0 if Game.boss == null and not Game.practice else (212.0 if Game.practice else 130.0))); _prompt(S, p)      # you, your perks, then your friends
	if p.down: _down(S, p)
	_toasts(S, top)

# ------------------------------------------------------------------ you
func _vitals(S: Vector2, p: Player) -> void:
	var o := Vector2(40, S.y - 78); var w := minf(300.0 + (p.max_hp - 100.0) * 0.5, 460.0); var hr := clampf(p.hp / p.max_hp, 0, 1); var hc := Color("ff4d6a").lerp(Kit.MINT, smoothstep(0.2, 0.6, hr))
	Kit.bar(self, Rect2(o, Vector2(w, 30)), hp_lag, Color(1, 1, 1, 0.55), 7.0)
	Kit.slab(self, Rect2(o, Vector2(w * hr, 30)), hc, 7.0); Kit.slab(self, Rect2(o + Vector2(5, 0), Vector2(w * hr, 9)), Color(1, 1, 1, 0.22), 2.0)
	if p.blade.gray > 0.0:
		var gray := minf(p.blade.gray / p.max_hp, 1.0 - hr)
		draw_rect(Rect2(o + Vector2(w * hr, 1), Vector2(w * gray, 28)), Color("b9ccd9"))
	if p.blade.count > 0 and is_instance_valid(p.blade.third_target) and not p.blade.third_target.dead:
		for j in 3:
			var pos := S * 0.5 + Vector2((j - 1) * 10, 27)
			draw_circle(pos, 4.0, Kit.INK)
			draw_circle(pos, 2.8, BladeSkills.AMBER if j < p.blade.count else Kit.DIM)
	if p.blade.return_hand >= 0 and p.blade.return_until > Fx.I.now:
		var anchor := S * 0.5
		draw_arc(anchor, 15, -PI / 2, TAU * (p.blade.return_until - Fx.I.now) / 1.2 - PI / 2, 28, BladeSkills.ICE, 3.0, true)
	for k in range(1, int(p.max_hp / 25.0)): var x := o.x + w * k * 25.0 / p.max_hp; draw_line(Vector2(x + 7, o.y), Vector2(x, o.y + 30), Color(Kit.INK, 0.45), 2.0, true)
	var nw := Kit.text(self, o + Vector2(14, 24), Kit.num(ceilf(p.hp)), 27, Color.WHITE, "num", 0, 0.0, 8); Kit.text(self, o + Vector2(20 + nw, 24), "/ " + Kit.num(p.max_hp), 16, Color(1, 1, 1, 0.9), "bold", 0, 0.0, 5)
	var nd := 2 + int(Game.stat("dashes"))
	for i in nd: Kit.bar(self, Rect2(o + Vector2(1 + i * 54, 40), Vector2(46, 7)), clampf(p.dashes - i, 0, 1), (Kit.ICE if p.dashes >= i + 1 else Color(0.5, 0.8, 0.9, 0.5)) if p.no_dash > 0.4 or fmod(p.no_dash, 0.2) > 0.1 else Kit.RED, 3.0)
	_ails(o + Vector2(0, -96), p)      # over the drinks
	var px := o.x + w + 26
	for q in [["block", p.fx.shield_cd, PerkFx.SHIELD_CD, Color("6ab8ff")], ["insure", p.insure_cd, 180.0, Kit.SUN]]:      # what will save you, and how soon
		if not Game.has(q[0]): continue
		var c := Vector2(px + 18, o.y + 15); draw_circle(c, 19, Kit.PLATE, true, -1, true); draw_texture_rect(Icons.tex(OverUi.icon(q[0])), Rect2(c - Vector2(12, 12), Vector2(24, 24)), false, Color(1, 1, 1, 1.0 if q[1] <= 0.0 else 0.35)); draw_arc(c, 19, -PI * 0.5, -PI * 0.5 + TAU * clampf(1.0 - q[1] / q[2], 0.0, 1.0), 32, q[3], 3.0, true); px += 46
	if Game.has("five") or Game.buff.five > 0.0:      # the hand, and how long you hit harder, whoever of you two it belongs to
		var on: float = Game.buff.five; var c := Vector2(px + 18, o.y + 15); var full := on > 0.0 or p.fx.five_cd <= 0.0; draw_circle(c, 19, Kit.PLATE, true, -1, true); draw_texture_rect(Icons.tex(OverUi.icon("five")), Rect2(c - Vector2(12, 12), Vector2(24, 24)), false, Color(1, 1, 1, 1.0 if full else 0.35))
		draw_arc(c, 19, -PI * 0.5, -PI * 0.5 + TAU * clampf(on / Game.BUFF_T.five if on > 0.0 else 1.0 - p.fx.five_cd / Team.FIVE_CD, 0.0, 1.0), 32, Kit.SUN if on > 0.0 else Team.C, 4.0 if on > 0.0 else 3.0, true); if on > 0.0: Kit.text(self, c + Vector2(0, -26), "%d" % ceili(on), 19, Kit.SUN, "num", 1, 0.0, 6)
	for i in 4:
		var k: String = Game.DRINK_KEYS[i]; var n: int = Game.drinks[k]; var r := drink_rect(S, i); var act: float = Game.buff.get(k, 0.0); var c: Color = Game.DRINKS[k][2]; if not has_drink(k): continue      # each keeps its own place
		Kit.box(self, r, Kit.q(Color(Kit.INK, 0.74 if n > 0 else 0.42)), Kit.q(Color(c, 0.95 if n > 0 else 0.0)), 2, 12)
		draw_texture_rect(Icons.tex(k), r.grow(-10), false, Color(1, 1, 1, 1.0 if n > 0 or act > 0.0 else 0.22))
		if n > 0: Kit.key(self, r.position + Vector2(-6, 2), Game.key_name("d%d" % i), 1.0, 14); Kit.text(self, r.end - Vector2(6, 5), str(n), 19, Color.WHITE, "num", 2, 0.0, 6)
		if act > 0.0: draw_arc(r.get_center(), 33, -PI * 0.5, -PI * 0.5 + TAU * clampf(act / Game.BUFF_T[k], 0.0, 1.0), 28, c, 4.0, true); Kit.text(self, r.position + Vector2(27, -14), "%d" % ceili(act), 19, c, "num", 1, 0.0, 6)

## What eats at you without hitting you, and what to do about it.
const AILS := {"ground": ["Standing in it", "Step off the ground effect", Color("ff5a4a")], "lava": ["Lava", "Get off it", Color("ff7a2f")], "burn": ["Burning", "Water puts it out", Color("ff9a3d")], "poison": ["Poisoned", "It wears off", Color("8dff4a")], "cold": ["Freezing", "Keep moving, or find a fire or a roof", Color("8fe8ff")], "pull": ["Being pulled in", "Dash against it", Color("e8ecf4")]}
func _ails(o: Vector2, p: Player) -> void:
	var x := o.x
	for k in AILS:
		var t: float = p.ails.get(k, 9.0); if t > 0.6: continue
		var a := smoothstep(0.6, 0.4, t); var s := Loc.t(AILS[k][0]) + ": " + Loc.t(AILS[k][1]); var w := Kit.width(s, 15, "bold") + 26.0
		Kit.box(self, Rect2(x, o.y - 18, w, 25), Kit.q(Color(Kit.INK, 0.8 * a)), Kit.q(Color(AILS[k][2], a)), 2, 8); Kit.text(self, Vector2(x + 13, o.y), s, 15, Color(AILS[k][2].lightened(0.3), a), "bold"); x += w + 8.0; if x > 560.0: return

static func _elem(el: int) -> Color:
	for b in [Mods.ICE, Mods.WET, Mods.OIL, Mods.TOX, Mods.FIRE, Mods.ZAP]: if el & b: return Mods.ELEM_COLOR[b].lightened(0.2)
	return Color.WHITE

## What is on somebody, side by side, each with its own picture.
static func states(e: Enemy) -> Array:
	var l := ["cryo"] if e.frozen else (["m_ice"] if e.st & Mods.ICE else [])
	for q in [[e.hexed, "hex"], [e.asleep, "ooo"], [e.rooted, "webs"], [e.quiet, "cease"], [e.lost, "traffic"], [e.aloft, "levit"], [e.small, "downsized"]]: if q[0]: l.append(q[1])
	for q in [[Mods.FIRE, "m_fire"], [Mods.WET, "m_wet"], [Mods.OIL, "t_oil"], [Mods.TOX, "m_tox"]]: if e.st & q[0]: l.append(q[1])
	return l
func _states(e: Enemy, at: Vector2, sz: float) -> void:
	var l := states(e); var x := at.x - (l.size() * (sz + 3.0) - 3.0) * 0.5
	for id in l: var r := Rect2(x, at.y - sz, sz, sz); Kit.box(self, r, Color(Kit.INK, 0.9), Color.WHITE if id == "cryo" else Color(0, 0, 0, 0), 2, 5); draw_texture_rect(Icons.tex(id), r.grow(-2), false); x += sz + 3.0

const TROUBLE := {"mana": ["Not enough mana", Color("ff8a5c")], "cond": ["Its condition does not hold", Color("c77dff")], "none": ["No shot in this cast", Color("ff8a5c")], "spent": ["No charges left", Color("ff8a5c")]}
func _mood(i: int) -> Array:
	## Why nothing came out just now: [text, colour]. Recharging needs no words, the arc at the crosshair shows it.
	var q: Dictionary = Game.player.trouble[i]
	if q.k != "" and q.t < 0.9: return [Loc.t(TROUBLE[q.k][0]), TROUBLE[q.k][1]]
	return []

var _tells := [[0, {}], [0, {}]]      # what Why says about each power. Asked again when a module moves, not whenever a drink wears off
func _told(i: int, pw: Power) -> Dictionary:
	var k := hash([Power.sorts(pw.slots), Power.sorts(pw.other), pw.pot, pw.grow, pw.tidy]); if _tells[i][0] != k: _tells[i] = [k, Why.look(pw)]
	return _tells[i][1]

func _power(i: int, o: Vector2, pw: Power) -> void:
	var w := 320.0; Kit.box(self, Rect2(o, Vector2(w, 64)), Kit.PLATE, Color(0, 0, 0, 0), 0, 12)
	var hot := pw.wait_cast > 0.0 and Game.player.fire_t < 0.2; var m := Rect2(o + Vector2(12, 11), Vector2(28, 42))
	if Pad.live(): Kit.box(self, Rect2(o + Vector2(8, 16), Vector2(37, 32)), Kit.HOT if hot else Color(1, 1, 1, 0.92), Color(0, 0, 0, 0), 0, 9); Kit.text(self, o + Vector2(26.5, 37.5), Pad.label(Pad.button("fire%d" % i)), 16, Color.WHITE if hot else Kit.INK, "num", 1, 33.0)
	else: Kit.box(self, m, Color(1, 1, 1, 0.92), Color(0, 0, 0, 0), 0, 13); Kit.box(self, Rect2(o + Vector2(16 if i == 0 else 27, 15), Vector2(9, 15)), Kit.HOT if hot else Kit.INK, Color(0, 0, 0, 0), 0, 4)
	var ids := []; var up := pw.upcoming(); var told := _told(i, pw)
	for s in pw.slots.size(): if pw.slots[s] != "": ids.append(s)
	var sz := minf(30.0, (w - 66.0) / maxf(ids.size(), 1) - 3.0); var per := ids.size(); var two := minf(14.0, (w - 66.0) / maxf(ceilf(per * 0.5), 1.0) - 3.0)
	if two > sz: sz = two; per = ceili(per * 0.5)      # a long row takes two lines
	for n in ids.size():
		var s: int = ids[n]; var x := o.x + 52 + (n % per) * (sz + 3); var r := Rect2(x, o.y + 8 + ((30 - sz) * 0.5 if per == ids.size() else floorf(n / float(per)) * (sz + 2)), sz, sz); var md := Mods.get_mod(pw.slots[s]); var nx: bool = s in up[1]; var st: Dictionary = told.get(s, {}); var idle: bool = not st.is_empty() and st.st == Why.NOT and not nx      # framed: what the next cast draws. Faded: what does nothing where it is
		Kit.box(self, r, Mods.TYPE_COLOR[md.type].darkened(0.62), Color.WHITE if nx else Color(0, 0, 0, 0), 2, 7); draw_texture_rect(Icons.tex(pw.slots[s]), r.grow(-minf(3.0, sz * 0.12)), false, Color(1, 1, 1, (1.0 if pw.wait_rech <= 0.0 else 0.45) * (0.3 if idle else 1.0)))
		Kit.charges(self, r, pw.slots[s], 1.0, Game.test_mode or Game.endless())
		if WhyUi.copied(st): WhyUi.badge(self, r.position + Vector2(sz - 2, 2), 0.6)      # it never gets a turn, and is played all the same
	if ids.is_empty(): Kit.text(self, o + Vector2(54, 32), Loc.f("Empty. Press {0} to fit modules", [Game.key_name("build")]), 16, Color.WHITE, "bold", 0, w - 70)
	# the mark on the mana bar is what the next cast costs: below it, the bar is red
	var b := Rect2(o + Vector2(52, 44), Vector2(w - 66, 11)); Kit.box(self, b, Color(1, 1, 1, 0.15), Color(0, 0, 0, 0), 0, 5); var f := clampf(pw.mana / pw.pot.mana, 0.0, 1.0); var cost := pw.next_cost(); var enough: bool = pw.mana >= cost if cost > 0.0 else f > 0.2
	if f > 0.02: Kit.box(self, Rect2(b.position, Vector2(maxf(b.size.x * f, 11), 11)), Color("4d9dff") if enough else Kit.RED, Color(0, 0, 0, 0), 0, 5)
	if cost > 0.0: var tx := b.position.x + b.size.x * minf(cost / pw.pot.mana, 1.0); draw_line(Vector2(tx, b.position.y - 3), Vector2(tx, b.end.y + 3), Kit.INK, 5.0); draw_line(Vector2(tx, b.position.y - 2), Vector2(tx, b.end.y + 2), Color.WHITE, 2.5)
	var mood := _mood(i); if not mood.is_empty(): var mw := Kit.width(mood[0], 14, "bold") + 18.0; Kit.box(self, Rect2(o.x + w - mw - 8, o.y - 9, mw, 21), Kit.INK, Kit.q(mood[1]), 2, 7); Kit.text(self, Vector2(o.x + w - 8 - mw * 0.5, o.y + 6), mood[0], 14, mood[1], "bold", 1)

# ------------------------------------------------------------------ the crosshair
const SLAM := 0.055            # seconds a critical mark takes to come down
const CRIT := 0.46             # and how long it is there in all
const DIAG := [Vector2(0.70711, 0.70711), Vector2(-0.70711, 0.70711), Vector2(-0.70711, -0.70711), Vector2(0.70711, -0.70711)]
const WAIT_C := [Color("ffb52e"), Color("b79bff")]      # what the left and the right power fill up with

func _blade(c: Vector2, d: Vector2, r0: float, r1: float, w: float, col: Color, fat := 0.7, ink := 2.0) -> void:
	## A splinter from r0 to r1 away from c, widest at `fat` of its length, with a dark edge so that it shows on snow as well as at night.
	var n := d.orthogonal(); var m := lerpf(r0, r1, fat)
	for k in [ink, 0.0] if ink > 0.0 else [0.0]:
		var q := PackedVector2Array([c + d * (r0 - k * 1.5), c + d * m + n * (w + k), c + d * (r1 + k * 1.3), c + d * m - n * (w + k)]); var a := Color(Kit.INK, 0.75 * col.a) if k > 0.0 else col
		draw_primitive(q, PackedColorArray([a]), PackedVector2Array()); q.append(q[0]); draw_polyline(q, a, 1.0, true)

func _waits(pw: Power) -> float:
	## Seconds until it is ready, if that is long enough to be worth showing.
	var left := maxf(pw.wait_cast, pw.wait_rech); return left if pw.wait_rech > 0.05 or left > 0.05 and pw.wait_all >= 0.4 else 0.0

func _ready_yet(dt: float) -> void:
	for i in 2:      # ready again, or ready and fired in the same breath
		var pw: Power = Game.powers[i]; var left := _waits(pw); ready_t[i] += dt
		if left_was[i] > 0.0 and (left <= 0.0 or left > left_was[i] + 0.1) and left_was[i] < 0.2 and pw.wait_all >= 0.4: ready_t[i] = 0.0
		left_was[i] = left

func _cross(S: Vector2, p: Player) -> void:
	var c := S * 0.5; var pop := (4.0 + 9.0 * hit_w) * exp(-hit_t * 13.0) * cos(hit_t * 26.0)      # thrown apart by a hit, and back past where it was
	if Pad.live() and Pad.aim_mode() == Pad.Aim.AUTO and is_instance_valid(Pad.I.target) and not Pad.I.target.dead:
		var at := Pad.I.target.center()
		if p.cam.is_position_in_frustum(at):
			var q := p.cam.unproject_position(at)
			for d in DIAG: _blade(q, d, 7.0, 13.0, 2.6, Kit.SUN, 0.8, 1.5)
	for i in 2: _wait_arc(c, i)
	if touch_t < 0.25 and hit_t > 0.16: draw_arc(c, 17.0, 0, TAU, 28, Color(touch_c, 1.0 - touch_t / 0.25), 2.6, true)      # soaked, oiled or pushed, not hurt
	var g := maxf(12.0 + p.bloom + clampf(Vector2(p.velocity.x, p.velocity.z).length() * 0.18, 0, 5) + pop, 9.0); var gold := Color.WHITE.lerp(Kit.SUN, clampf(1.0 - crit_t / 0.3, 0.0, 1.0))
	for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]: _blade(c, d, g, g + 12.0, 2.3, gold, 0.72, 1.7)
	var dot := 3.0 + 2.2 * exp(-hit_t * 16.0); Kit.diamond(self, c, dot + 2.0, Color(Kit.INK, 0.75)); Kit.diamond(self, c, dot, gold)
	if crit_a < CRIT: _crit_mark(c)
	if kill_t < 0.38:      # somebody fell: red, and it closes in on them
		var u := kill_t / 0.38; var r := (30.0 if kill_big else 26.0) * (1.0 + 0.9 * pow(1.0 - minf(u * 4.0, 1.0), 2.0)) - 4.0 * u
		for d in DIAG: _blade(c, d, r * 0.55, r * 0.55 + (25.0 if kill_big else 18.0), (5.2 if kill_big else 4.0) * (1.0 - 0.5 * u), Color(Kit.HOT, minf((1.0 - u) * 2.2, 1.0)), 0.6)
	elif hit_t < 0.24 and crit_a >= CRIT:      # a sharp cross at its full length at once. It stays that long for half its life, or nobody would see it
		var u := hit_t / 0.24; var late := smoothstep(0.5, 1.0, u); var r := 15.0 + 7.0 * hit_w + 5.0 * (1.0 - pow(1.0 - u, 3.0))
		for d in DIAG: _blade(c, d, r, r + (20.0 + 12.0 * hit_w) * (1.0 - 0.55 * late), (2.8 + 1.6 * hit_w) * (1.0 - 0.6 * late), Color(1, 1, 1, minf((1.0 - u) * 2.0, 1.0)), 0.4)

func _crit_mark(c: Vector2) -> void:
	## Four long blades come down turning, bite, and fly apart. The middle stays free, so you can still see what you aim at.
	var t := crit_a; var on := clampf(t / SLAM, 0.0, 1.0); var u := clampf((t - SLAM) / (CRIT - SLAM), 0.0, 1.0); var out := 1.0 - pow(1.0 - u, 3.0)
	var r := lerpf(44.0, 19.0, on * on) + 17.0 * out; var long := lerpf(58.0, 44.0, on) * (1.0 - 0.75 * u * u); var wide := lerpf(4.0, 7.5, on) * (1.0 - 0.75 * u); var a := lerpf(0.55, 1.0, on) * minf((1.0 - u) * 2.4, 1.0); var turn := lerpf(0.5, 0.0, on)
	if on >= 1.0 and u < 0.6: var v := u / 0.6; draw_arc(c, 24.0 + 52.0 * (1.0 - pow(1.0 - v, 2.5)), 0, TAU, 56, Color(Kit.SUN, 0.75 * (1.0 - v)), 5.0 * (1.0 - v) + 0.8, true)
	for d: Vector2 in DIAG:
		var e := d.rotated(turn); _blade(c, e, r, r + long, wide, Color(Kit.SUN, a), 0.28, 3.0); _blade(c, e, r + 4.0, r + long * 0.62, wide * 0.42, Color(1, 1, 1, a), 0.28, 0.0)
		if on >= 1.0 and u < 0.7: for s in [-0.3, 0.3]: var k := 1.0 - u / 0.7; _blade(c, d.rotated(s), r + 11.0 + 16.0 * out, r + 11.0 + 16.0 * out + 13.0 * k, 2.6 * k, Color(Kit.SUN, a), 0.35, 1.5)      # splinters

func _wait_arc(c: Vector2, i: int) -> void:
	## A bracket on the side of its mouse button. It fills from below while the power is not ready, and snaps open once it is.
	var pw: Power = Game.powers[i]; var left := _waits(pw); var side := -1.0 if i == 0 else 1.0; var mid := PI if i == 0 else 0.0; var R := 43.0; var H := 0.62; var a0 := mid + side * H
	if left > 0.0:
		var f := clampf(1.0 - left / pw.wait_all, 0.0, 1.0); var a1 := a0 - side * 2.0 * H * f; var hot := smoothstep(0.75, 1.0, f); var col: Color = WAIT_C[i].lerp(Color.WHITE, hot * 0.6)
		draw_arc(c, R, mid - H - 0.05, mid + H + 0.05, 20, Color(Kit.INK, 0.6), 8.0, true); draw_arc(c, R, mid - H, mid + H, 20, Color(1, 1, 1, 0.22), 3.6, true)
		if f > 0.02: draw_arc(c, R, a0, a1, 20, col, 4.6, true)
		Kit.disc(self, c + Vector2.from_angle(a1) * R, 3.6 + hot, Color.WHITE)
	if ready_t[i] < 0.26: var u: float = ready_t[i] / 0.26; var k := 1.0 - pow(1.0 - u, 3.0); draw_arc(c, R + 11.0 * k, mid - H * (1.0 - 0.3 * k), mid + H * (1.0 - 0.3 * k), 20, Color(WAIT_C[i].lerp(Color.WHITE, 1.0 - u), 1.0 - u * u), 6.5 * (1.0 - u) + 1.0, true)

func _down(S: Vector2, p: Player) -> void:
	draw_rect(Rect2(Vector2.ZERO, S), Color(Kit.INK, 0.35)); dial.down = []; var c := Vector2(S.x * 0.5, S.y * 0.29)      # above the show you are putting on
	_loud(c + Vector2(0, -16), Loc.t("Down"), 96, Kit.HOT, "head", 1, S.x - 80, 14)
	var why := p.last_words(); if why != "": _loud(c + Vector2(0, 26), why, 28, Color.WHITE, "head", 1, S.x - 80, 7); c.y += 38.0
	var pal := Rescue.helper(p)      # the ring turns green and fills while somebody helps
	if pal:
		_loud(c + Vector2(0, 28), Loc.f("{0} is helping you up", [pal.pname]), 20, Rescue.C, "bold", 1, S.x - 80, 6)
		draw_arc(c + Vector2(0, 86), 28, -PI * 0.5, PI * 1.5, 40, Color(1, 1, 1, 0.25), 5.0, true); draw_arc(c + Vector2(0, 86), 28, -PI * 0.5, -PI * 0.5 + TAU * clampf(p.rig.helped, 0.01, 1.0), 40, Rescue.C, 7.0, true); dial.down.append(Rect2(c + Vector2(-34, 52), Vector2(68, 68))); return
	var free := Game.unlimited(); var last := Game.all_down()
	_loud(c + Vector2(0, 28), Loc.f("Roll somewhere safe, so a teammate can pick you up. {0} calls for help.", [Game.key_name("ping")]) if not last else (Loc.t("Your coins and modules are safe") if free or Game.borrowed() else Loc.t("That was your one life.")), 20, Color.WHITE, "bold", 1, S.x - 80, 6)
	if Floors.endless() or not free:
		var say := ""
		if Floors.endless() and free: say = Loc.t("The wave starts over in a moment.") if last else Loc.t("You get up when the others finish the wave. If they fall too, it starts over.")
		elif not last and Mates.last_hope() != "": say = Loc.f("{0} has {1} s to get you up, or the run is over.", [Mates.last_hope(), ceili(Mates.HOPE - Mates.I.alone)])
		elif not last: say = Loc.t("You get up when the others finish the wave. If they fall too, the run is over.") if Floors.endless() else Loc.t("If the others fall too, the run is over.")
		if say != "": _loud(c + Vector2(0, 62), say, 18, Kit.SUN, "bold", 1, S.x - 80, 6)
		return
	draw_arc(c + Vector2(0, 86), 28, -PI * 0.5, -PI * 0.5 + TAU * clampf(p.dead_t / p.dead_max, 0, 1), 32, Kit.SUN, 5.0, true); Kit.text(self, c + Vector2(0, 95), "%d" % ceili(p.dead_t), 26, Color.WHITE, "num", 1, 0.0, 6); dial.down.append(Rect2(c + Vector2(-34, 52), Vector2(68, 68)))
func _loud(p: Vector2, s: String, fs: int, col: Color, kind: String, align: int, room: float, line: int) -> void:
	## A line of it, and where it is, so that nothing in the world gets written across it. See MateUi.heard.
	var w := Kit.text(self, p, s, fs, col, kind, align, room, line); dial.down.append(Rect2(p.x - w * 0.5, p.y - fs * 0.9, w, fs * 1.15))

# ------------------------------------------------------------------ the world
func _corner(S: Vector2) -> void:
	_weather(S)
	var cx := S.x - 130; var gt := Kit.num(gold_show); var sz := int(30 + gold_pop * 7); var w := Kit.width(gt, sz, "num")
	Kit.text(self, Vector2(S.x - 248, 60), gt, sz, Kit.SUN, "num", 2, 0.0, 8); draw_texture_rect(Icons.tex("coin"), Rect2(S.x - 248 - w - 40, 34, 32, 32), false)
	var y := 268.0; var fa := smoothstep(0.0, 0.3, fell_t) * smoothstep(6.0, 5.4, fell_t)
	if fa > 0.0:      # how far you are, when it changes. The map always has it
		var x0 := cx - 80; var nb := Geo.ARENAS.size(); draw_line(Vector2(x0, y - 8), Vector2(x0 + 160, y - 8), Color(Kit.INK, fa), 11.0, true); draw_line(Vector2(x0, y - 8), Vector2(x0 + 160, y - 8), Color(1, 1, 1, 0.55 * fa), 5.0, true)
		for i in nb: var dn: bool = Game.bosses_down.has(Geo.ARENAS[i].boss); Kit.stop(self, Vector2(x0 + i * 160.0 / (nb - 1), y - 8), 5.5, Color(Kit.SUN if dn else Kit.RED, fa), fa if dn else 0.0)
		Kit.text(self, Vector2(cx, y + 24), Loc.f("World bosses {0} / {1}", [Game.tier(), nb]), 15, Color(1, 1, 1, fa), "bold", 1, 220, 5); y += 48.0
	if Net.retrying(): Kit.text(self, Vector2(cx, y), Loc.f("Trying to get back into room {0}", [Net.last.room]), 14, Kit.SUN, "bold", 1, 220, 5); y += 20.0
	if Net.online: Kit.text(self, Vector2(cx, y), Loc.f("Room {0}", [Net.room]), 17, Kit.SUN, "num", 1, 220, 5); Kit.text(self, Vector2(cx, y + 19), Loc.t("Connection is shaky") if Net.shaky() else "%d ms" % Net.ping_ms, 14, Color(1, 1, 1, 0.85), "bold", 1, 220, 4); y += 40.0
	if Floors.endless():      # its rules as pictures. The map says what they mean
		Kit.text(self, Vector2(cx, y), Loc.f("Wave {0}", [Floors.wave]) + "   " + Loc.f("Level {0}", [int(Floors.level()) + 1]), 17, Kit.SUN, "head", 1, 220, 5); var l := Floors.rules.map(func(k): return Floors.RULES[k][2]) + ([Floors.GIFTS[Floors.gift][2]] if Floors.gift != "" else []); var rn := l.size()
		for i in rn: var rc := Vector2(cx + (i - (rn - 1) * 0.5) * 30.0, y + 21); draw_circle(rc, 13, Color(Kit.INK, 0.85) if i < Floors.rules.size() else Color(Color("6a5200"), 0.9), true, -1, true); draw_texture_rect(Icons.tex(l[i]), Rect2(rc - Vector2(9, 9), Vector2(18, 18)), false)
		y += 54.0 if rn > 0 else 22.0
	if Floors.plus > 0: Kit.text(self, Vector2(cx, y), Loc.f("NG+{0}", [Floors.plus]), 17, Kit.SUN, "head", 1, 220, 5); y += 21.0
	if Game.asc > 0: Kit.text(self, Vector2(cx, y), Asc.title(Game.asc), 15, Asc.color(Game.asc), "bold", 1, 220, 5)

func _weather(S: Vector2) -> void:
	## What it is doing now. The words are there while it is news, then the picture and the ring that runs down stay.
	var W := Weather.I; var b := W.at_biome; if b < 0: return
	var k: String = W.kind[b]; var d: Dictionary = Weather.K[k]; var c := Vector2(S.x - 274, 104); var s: float = W.left[b]; var pop := 1.0 + 0.25 * maxf(1.0 - (W.clock - W.said_at) * 1.5, 0.0)
	draw_circle(c, 21, Kit.PLATE, true, -1, true); var t := 26.0 * pop; draw_texture_rect(Icons.tex("w_" + k), Rect2(c - Vector2(t, t) * 0.5, Vector2(t, t)), false)
	if s < 1e5: draw_arc(c, 21, -PI * 0.5, -PI * 0.5 + TAU * clampf(s / 120.0, 0.0, 1.0), 32, d.c, 3.0, true)      # the practice room keeps what you chose
	var a := smoothstep(6.5, 5.8, W.clock - W.said_at); if a <= 0.0: return
	Kit.text(self, c + Vector2(-30, 0 if s < 1e5 else 6), Loc.t(d.n), 17, Color(Color.WHITE if k == "clear" else d.c.lightened(0.35), a), "bold", 2, 220, 5)
	var tiny := S.x < 900.0; if d.has("s"): Kit.text(self, c + Vector2(-30, (36 if s < 1e5 else 24) if not tiny else 24), Loc.t(d.s), 14, Color(d.c.lightened(0.45), a), "bold", 2, 250 if not tiny else minf(S.x - 300.0, 250.0), 5)      # what it does to you
	if tiny or s > 1e5: return
	var n: String = W.next[b]; var txt := Loc.f("then {0}", [Loc.t(Weather.K[n].n)]); var w := minf(Kit.width(txt, 13, "bold"), 200.0); Kit.text(self, c + Vector2(-30, 18), txt, 13, Color(1, 1, 1, 0.8 * a), "bold", 2, 200, 4); draw_texture_rect(Icons.tex("w_" + n), Rect2(c + Vector2(-30 - w - 20, 6), Vector2(15, 15)), false, Color(1, 1, 1, a))

const RANGE := 0.4              # pixels to a metre in the open world, 270 m to the edge. A hidden place is small and crowded
const NEARBY := 110.0           # what stands so close shows on the radar before you have found it
var _spots: Array = []; var _spots_t := 0.0; var _spots_at := Vector3.INF; var _spots_of := -1      # the places on the radar: [where, colour, size, held at the edge, shape, more, pixels aside]
var _round := PackedVector2Array(); var _fan := PackedInt32Array()
func _map(pts: PackedVector2Array, col: Color, uv: PackedVector2Array, t: Texture2D) -> void:
	if _fan.is_empty(): for k in 46: _fan.append_array([0, k + 1, k + 2])      # cut up once, not in every picture
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _fan, pts, PackedColorArray([col]), uv, PackedInt32Array(), PackedFloat32Array(), t.get_rid())
func _look_around(mp: Vector3, hid: int, reach: float, Z: float, out: bool) -> void:
	## Which places show on the radar. Looked up a few times a second: there are hundreds, and none of them walks. out: not in the waves, where stations, arcades and beacons are shut.
	var of := hid * 2 + int(out); if of == _spots_of and Fx.I.now >= _spots_t and Fx.I.now - _spots_t < 0.3 and _spots_at.distance_squared_to(mp) < 225.0: return
	_spots_of = of; _spots_t = Fx.I.now; _spots_at = mp; _spots = []; reach += 16.0; var far := reach * reach; var nxt: String = Game.next_boss().get("boss", ""); var N: Dictionary = Game.poi.nodes; var ride := {}; var bd := 1e9; var put := []
	var add := func(p: Vector3, col: Color, sz: float, edge: bool, shape: String, more := "") -> void:
		var by := Vector2.ZERO
		if MapUi.KINDS.has(shape):      # side by side, not on top of each other
			var q := Vector2(p.x, p.z) * Z; for i in 3: if put.any(func(v): return v.distance_squared_to(q + by) < 90.0): by.x += 10.0
			put.append(q + by)
		_spots.append([p, col, sz, edge, shape, more, by])
	if out:
		for id in N: var d: Dictionary = N[id].d; if d.t == "station" and Game.stations.has(d.n) and d.p.distance_to(mp) < bd: bd = d.p.distance_to(mp); ride = d
		var tough := Enemies.I.hot_camps()
		for q in Enemies.I.camps:
			if Vector2(q.p.x - mp.x, q.p.z - mp.z).length_squared() > far or Geo.where(q.p + Vector3.UP) != hid or q.until > Time.get_ticks_msec(): continue      # while it is quiet its chest shows instead
			if tough.has(q.id) or Game.found.has(str(q.id)) or q.p.distance_to(mp) < NEARBY: add.call(q.p, Color.WHITE, 1.15 if tough.has(q.id) else 0.85, false, "camp")
	for id in N:
		var d: Dictionary = N[id].d; var t: String = d.t; if not t in ["beacon", "exit", "station"] and Vector2(d.p.x - mp.x, d.p.z - mp.z).length_squared() > far or Geo.where(d.p) != hid: continue      # it may be right above you or below, on another map
		match t:
			"exit": add.call(d.p, Color("4dffd2"), 4.5, true, "ring")
			"station": if out and (Game.stations.has(d.n) or Game.fog.knows(d.p)): add.call(d.p, Kit.ICE, 4.6, d == ride, "metro", "open" if Game.stations.has(d.n) else "")
			"beacon": if out: add.call(d.p, Color.WHITE, 0.45 if Game.bosses_down.has(d.boss) else 0.62, d.boss == nxt, "skull", d.boss)
			"chest", "arcade":
				if Game.poi.is_open(id): continue
				if out and not Game.found.has(str(id)) and d.p.distance_to(mp) > NEARBY or not out and (t == "arcade" or not Waves.inside(d.p)): continue
				if out and t == "chest" and Game.poi.camp_of(id) >= 0 and not Enemies.I.quiet(Game.poi.camp_of(id)): continue      # part of a camp
				add.call(d.p, Color.WHITE, 0.8, false, t)
	if hid == 0: for id in Game.poi.stock: if out or Waves.inside(Game.poi.stock[id].d.p): add.call(Game.poi.stock[id].d.p, Color.WHITE, 0.85, false, "shop")

func _radar(c: Vector2, r: float, p: Player) -> void:
	## In the open world and in the hidden places you are in the middle. In the endless waves the ring is: all of it shows, all the time.
	var pts := PackedVector2Array(); var uv := PackedVector2Array(); var mp := p.global_position; var hid := Geo.where(mp); var ring: Dictionary = Waves.I.s if Waves.I.on() else {}
	if not ring.is_empty() and Vector2(ring.c.x - mp.x, ring.c.z - mp.z).length() > ring.r * 1.25: ring = {}
	var o := Vector2(mp.x, mp.z) if ring.is_empty() else Vector2(ring.c.x, ring.c.z); var Z: float = (RANGE if hid == 0 else 0.65) if ring.is_empty() else minf((r - 8.0) / ring.r, 2.1); var reach := r / Z
	var sheet := [Realms.I.tex[hid], Rect2(0, 0, 1, 1)] if hid > 0 else [World.I.picture, Rect2(0, 0, 1, 1)]; var mid: Vector2 = Geo.REALMS[hid].c if hid > 0 else Vector2.ZERO; var half := Geo.RHALF if hid > 0 else Geo.HALF      # a hidden place has a map of its own
	if not ring.is_empty() and Waves.I.photo.c == o: sheet = Waves.I.photo.sheet(); mid = o; half = Waves.I.photo.half
	if _round.is_empty(): for k in 48: _round.append(Vector2.from_angle(k * TAU / 48))
	var on := PackedVector2Array(); for d in _round: var q: Vector2 = (o - mid + d * reach + Vector2.ONE * half) / (half * 2.0); pts.append(c + d * r); uv.append(q); on.append(sheet[1].position + q * sheet[1].size)
	draw_circle(c, r + 8, Kit.INK, true, -1, true); draw_circle(c, r + 4, Color.WHITE, true, -1, true); _map(pts, Color(0.88, 0.88, 0.93), on, sheet[0])
	if not Game.practice and ring.is_empty(): _map(pts, Color.WHITE if hid > 0 else Color(1, 1, 1, 0.45), uv, Game.fog.tex(hid))      # out in the open you see the land from far away, so it is only paler where nobody has been
	if not ring.is_empty(): draw_arc(c, ring.r * Z, 0, TAU, 64, Kit.INK, 5.0, true); draw_arc(c, ring.r * Z, 0, TAU, 64, Kit.MINT if ring.ph != "fight" else Kit.HOT, 2.6, true)
	var at := func(w: Vector3) -> Vector2: return Vector2(w.x - o.x, w.z - o.y) * Z
	dial.me = c + at.call(mp); dial.cone = r * 0.62 if ring.is_empty() else 0.0
	var dot := func(w: Vector3, col: Color, sz: float, clampit: bool, shape: String, k: String, by := Vector2.ZERO) -> void:
		var d: Vector2 = at.call(w) + by
		if d.length() > r - 5:
			if not clampit: return
			d = d.normalized() * (r - 5)
		match shape:      # everything has its own outline, so it reads without colour too
			"dot": Kit.disc(self, c + d, sz + 1.6, Color(Kit.INK, 0.9)); Kit.disc(self, c + d, sz, col)
			"gem": Kit.gem(self, c + d, sz + 3.0, Kit.INK); Kit.gem(self, c + d, sz, col)
			"ring": Kit.stop(self, c + d, sz, col)
			"metro": Kit.metro(self, c + d, sz, k != "")
			"mate": Kit.stop(self, c + d, sz, col, 1.0); Kit.level(self, c + d + Vector2(11, 0), w.y - mp.y)
			"skull": Kit.boss(self, c + d, k, sz)
			"big": Kit.disc(self, c + d, 10, Kit.INK); Kit.disc(self, c + d, 8, Color("ff3048")); Kit.skull(self, c + d, 0.7)
			_: MapUi.glyph(self, c + d, shape, sz, col.a)
	var out: bool = ring.is_empty(); _look_around(mp, hid, reach, Z, out); for q in _spots: dot.call(q[0], q[1], q[2], q[3], q[4], q[5], q[6])
	for i in mini(Game.drops.items.size(), 40): var q: Dictionary = Game.drops.items[i]; if absf(q.p.y - mp.y) < 45.0: dot.call(q.p, Kit.RARITY(q.it.substr(2)) if q.it is String and q.it.begins_with("m:") else Kit.SUN, 2.4, false, "gem", "")      # what lies around
	var big := 1.0 if out else 1.25
	for e in Enemies.I.units: if (e.boss or absf(e.position.x - o.x) < reach) and not e.is_dummy() and Geo.where(e.global_position) == hid: dot.call(e.global_position, Kit.RED if e.elite < 0 else Mods.RARITY_COLOR[e.rank], (2.8 if e.elite < 0 else 4.6) * big, e.boss, "big" if e.boss else ("dot" if e.elite < 0 else "gem"), "")
	if hid == 0: for q in _wanted(): dot.call(q, Color("ffd86a"), 5.0, true, "gem", "")
	for k in Game.marks: if Geo.together(Game.marks[k].p, mp): dot.call(Game.marks[k].p, Kit.SUN, 6.0, true, "gem", "")
	for q in pals(): if Geo.where(q.global_position) == hid: dot.call(q.global_position, Game.HERO_COLORS[q.color % Game.HERO_COLORS.size()] if not q.down else Kit.HOT, 5.0, true, "mate", "")
	Kit.disc(self, c + Vector2(0, -r - 2), 9.0, Kit.INK); Kit.text(self, c + Vector2(0, -r + 2.5), Loc.t("N"), 12, Color.WHITE, "num", 1)

func _over() -> void:
	var p := Game.player; if p == null: return
	if dial.has("way"): _compass(size, p, dial.way)
	if not dial.has("me"): return
	var m: Vector2 = dial.me; var f := Vector2.UP.rotated(-p.yaw); var s := f.orthogonal(); var no := PackedVector2Array()
	if dial.cone > 0.0:      # what you are looking at
		var tint := PackedColorArray([Color(1, 1, 1, 0.38), Color(1, 1, 1, 0), Color(1, 1, 1, 0)])
		for k in 8: over.draw_primitive(PackedVector2Array([m, m + f.rotated((k - 4) * 0.16) * dial.cone, m + f.rotated((k - 3) * 0.16) * dial.cone]), tint, no)
	for q in [[15.0, 10.0, 5.0, Kit.INK], [11.0, 7.0, 3.0, Color.WHITE]]: for d in [-1.0, 1.0]: over.draw_primitive(PackedVector2Array([m + f * q[0], m + (s * d - f) * q[1], m - f * q[2]]), PackedColorArray([q[3]]), no)

func _compass(S: Vector2, p: Player, w: float) -> void:
	var c := Vector2(S.x * 0.5, 38)
	var pos := Vector2(p.global_position.x, p.global_position.z); var at := func(ang: float) -> Vector2:
		var d := wrapf(ang + p.yaw, -PI, PI); return Vector2(c.x + d / 1.15 * w * 0.47, smoothstep(1.15, 0.85, absf(d)))
	for k in range(ceili((-p.yaw - 1.15) / (PI / 12)), floori((-p.yaw + 1.15) / (PI / 12)) + 1):      # only those in view
		var q: Vector2 = at.call(k * PI / 12); if q.y > 0.0 and k % 6: over.draw_line(Vector2(q.x, c.y - 4), Vector2(q.x, c.y + 4), Color(1, 1, 1, 0.4 * q.y), 2.0)
	for q in [[0.0, "N"], [PI / 2, "E"], [PI, "S"], [-PI / 2, "W"]]: var v: Vector2 = at.call(q[0]); if v.y > 0.0: Kit.text(over, Vector2(v.x, c.y + 7), Loc.t(q[1]), 20, Color(1, 1, 1, v.y), "num", 1)
	var best := {}; var bd := 1e9; var nxt := Game.next_boss()
	var hid := Geo.where(p.global_position)
	for a in (Geo.ARENAS if hid == 0 else [Geo.hidden(hid)]):
		if Game.bosses_down.has(a.boss) or Game.boss_locked(a.boss): continue
		if hid == 0 and a != nxt: continue      # one direction to go. The others are on the map and, close by, on the radar
		var d: Vector2 = a.p - pos; var v: Vector2 = at.call(atan2(d.x, -d.y)); var ad := absf(v.x - c.x)
		if v.y <= 0.3:      # it waits at the edge you should turn towards
			var side := signf(v.x - c.x); v = Vector2(c.x + side * (w * 0.5 - 20.0), 1.0); Kit.tri(over, Vector2(v.x + side * 15.0, c.y), 6.0, 0.0 if side > 0.0 else PI, Color.WHITE)
		if v.y <= 0.0: continue
		Kit.disc(over, Vector2(v.x, c.y), 14.0, Color(1, 1, 1, v.y))
		Kit.disc(over, Vector2(v.x, c.y), 11.5, Color(Kit.RED, v.y)); Kit.skull(over, Vector2(v.x, c.y), 0.95, Color(1, 1, 1, v.y))
		if ad < bd: bd = ad; best = {"x": v.x, "s": Loc.t(Geo.BOSS_NAME[a.boss]), "d": int(d.length()), "a": v.y}
	if not best.is_empty() and bd < w * 0.52 and biome_t > 4.0: Kit.text(over, Vector2(best.x, c.y + 38), best.s + "  " + Loc.f("{0} m", [best.d]), 16, Color(1, 1, 1, best.a), "bold", 1, 0.0, 5)
	for q in pals():
		if Geo.where(q.global_position) != hid: continue
		var d := Vector2(q.global_position.x, q.global_position.z) - pos; var v: Vector2 = at.call(atan2(d.x, -d.y)); if v.y > 0.0: Kit.tri(over, Vector2(v.x, c.y - 20), 9.0, PI * 0.5, Color(Game.HERO_COLORS[q.color % Game.HERO_COLORS.size()], v.y))

func _station_sign(S: Vector2) -> void:
	## Entering an area shows its platform sign.
	var a := smoothstep(0.0, 0.35, biome_t) * smoothstep(4.2, 3.5, biome_t); var col: Color = Geo.BIOME_COLOR[biome]; var t := Loc.t(Geo.BIOME_NAME[biome]); var s := Loc.t(Geo.BIOME_SUB[biome])
	var w := maxf(maxf(Kit.width(t, 42, "head"), Kit.width(s, 17, "bold")) + 110.0, 380.0); var r := Rect2(S.x * 0.5 - w * 0.5, 92.0 - (1.0 - smoothstep(0.0, 0.35, biome_t)) * 40.0, w, 118)
	Kit.box(self, Rect2(r.position + Vector2(0, 5), r.size), Kit.q(Color(Kit.INK, 0.6 * a)), Color(0, 0, 0, 0), 0, 10); Kit.box(self, r, Kit.q(Color(1, 1, 1, a)), Color(0, 0, 0, 0), 0, 10)
	Kit.text(self, Vector2(S.x * 0.5, r.position.y + 48), t, 42, Color(Kit.INK, a), "head", 1)
	draw_rect(Rect2(r.position + Vector2(0, 62), Vector2(w, 14)), Color(col, a)); var lt := Loc.f("Level {0}", [Floors.wild(biome) + 1]); var lw := Kit.width(lt, 17, "bold") + 30.0; Kit.box(self, Rect2(S.x * 0.5 - lw * 0.5, r.position.y + 55, lw, 28), Kit.q(Color(Kit.INK, a)), Color(0, 0, 0, 0), 0, 14); Kit.text(self, Vector2(S.x * 0.5, r.position.y + 75), lt, 17, Color(1, 1, 1, a), "bold", 1)
	Kit.text(self, Vector2(S.x * 0.5, r.position.y + 106), s, 17, Color(Kit.INK, 0.78 * a), "bold", 1)

func _practice() -> void:
	## What the build really does, measured on whatever you are hitting.
	var y := 34.0 if Game.boss == null or not Game.ui_open else 130.0; var want := Game.expected(); var why: String = Loc.t(GAP[Game.gap()]) if Game.gap() != "" else ""; var h := 82.0 + (Kit.wrap_h(why, 256, 14, "bold") + 4.0 if why != "" else 0.0); var dot := Loc.f("Burning and poison: +{0} a second, in neither number", [Kit.num(roundf(Game.dot_now))]) if Game.dot_now > 0.5 else ""; if dot != "": h += 20.0
	Kit.plate(self, Rect2(36, y, 300, h), Kit.VIO); Kit.text(self, Vector2(62, y + 22), Loc.t("Practice room") + ("  ·  " + Loc.t("Group of five") if Game.in_group() else ""), 14, Kit.VIO.lightened(0.4), "bold", 0, 190); Kit.text(self, Vector2(322, y + 22), Loc.f("Best {0}", [Kit.num(Game.dps_best)]), 14, Kit.DIM, "bold", 2, 80)
	Kit.text(self, Vector2(62, y + 54), Kit.num(Game.dps_now), 30, Kit.SUN, "num", 0, 120); Kit.text(self, Vector2(62, y + 72), Loc.t("Measured per second"), 13, Color.WHITE, "bold", 0, 124)
	Kit.text(self, Vector2(196, y + 54), Kit.num(roundf(want)) if want >= 0.5 else "-", 30, Color.WHITE, "num", 0, 120); Kit.text(self, Vector2(196, y + 72), Loc.t("Predicted"), 13, Kit.DIM, "bold", 0, 124)
	if why != "": Kit.wrap(self, Vector2(62, y + 92), why, 256, 14, Color("ffb02e"), "bold")
	if dot != "": Kit.text(self, Vector2(62, y + h - 8), dot, 14, Color("ff9a3d"), "bold", 0, 256)
	if not Game.lesson.is_empty(): _lesson(y + h + 8.0)

func _lesson(y: float) -> void:
	## The example from the guide: what to look out for.
	var e: Dictionary = Game.lesson; var d := Loc.t(e.d); var h := 72.0 + Kit.wrap_h(d, 256, 15); Kit.plate(self, Rect2(36, y, 300, h), Kit.SUN); Kit.text(self, Vector2(62, y + 26), Loc.t(e.n), 18, Kit.SUN, "head", 0, 256)
	var ky := y + 48.0 + Kit.wrap(self, Vector2(62, y + 48), d, 256, 15); var kw := Kit.key(self, Vector2(62, ky), Game.key_name("build")); Kit.text(self, Vector2(70 + kw, ky + 5), Loc.t("Close") if Game.ui.build.visible else Loc.t("Look at it in the editor"), 14, Kit.DIM, "bold", 0, 240 - kw)

## Why the measured number is off, by what Game.gap saw.
const GAP := {"sky": "The weather changes what shots do. The prediction is for clear skies.", "range": "Your shots end before they reach the target. Go closer.", "miss": "Many shots miss.", "armor": "Real monsters dodge and wear armour. Dummies do not.", "apart": "Not every shot reaches all five.", "luck": "Chance: criticals and spread even out over time.",
	"combo": "Wet or frozen targets take more. The prediction leaves that out.", "fresh": "Your mana is still full. It drops once the pool is empty.", "ground": "They stand in what you left on the ground for longer than the two seconds counted.", "near": "More than one target is being hit.", "gnome": "Gnomes take four seconds to fire everything they have. Give them time.", "cond": "Conditions came and went while you were firing."}

static func has_drink(k: String) -> bool: return Game.drinks[k] > 0 or Game.buff.get(k, 0.0) > 0.0
static func drink_rect(S: Vector2, i: int) -> Rect2: return Rect2(44 + i * 62, S.y - 152, 54, 54)

func _steps() -> float:
	## First steps, one at a time. Returns where the party list may start.
	if Game.practice: return 212.0
	if Game.test_mode:
		Kit.plate(self, Rect2(36, 34, 298, 66), Kit.ICE)
		Kit.text(self, Vector2(56, 58), Loc.t("Test mode"), 17, Kit.ICE, "head", 0, 152)
		var kw := Kit.key(self, Vector2(56, 80), Game.key_name("build"), 1.0, 14)
		Kit.text(self, Vector2(65 + kw, 85), Loc.t("Test panel"), 15, Color.WHITE, "bold", 0, 145 - kw)
		Kit.text(self, Vector2(316, 63), Kit.num(Game.dps_now), 24, Kit.SUN, "num", 2, 104)
		Kit.text(self, Vector2(316, 85), Loc.t("Direct DPS"), 14, Kit.DIM, "bold", 2, 112)
		return 116.0
	if step >= STEPS.size() or Floors.endless(): return 40.0
	var q: Array = STEPS[step]; var a := smoothstep(0.0, 0.3, step_t); var fin := step_done > 0.0; var s := Loc.t(q[1]); var kw := 0.0
	var kn: Array = q[2].map(func(k): return k if k in ["LMB", "RMB"] else Game.key_name(k))
	for k in kn: kw += Kit.key_w(k) + 5.5
	var w := minf(Kit.width(s, 18, "bold"), 380.0) + 66.0 + kw; var x := 36.0 - (1.0 - a) * 50.0
	Kit.plate(self, Rect2(x, 34, w, 58), Kit.MINT if fin else Kit.SUN); Kit.text(self, Vector2(x + 26, 54), Loc.f("First steps {0} / {1}", [step + 1, STEPS.size()]), 14, Kit.MINT if fin else Kit.SUN, "bold")
	Kit.text(self, Vector2(x + 26, 79), s, 18, Color(1, 1, 1, 0.55 if fin else 1.0), "bold", 0, 380)
	var kx := x + w - kw - 12
	if fin: draw_polyline(PackedVector2Array([Vector2(x + w - 34, 63), Vector2(x + w - 27, 71), Vector2(x + w - 14, 54)]), Kit.MINT, 5.0, true)
	else: for k in kn: kx += Kit.key(self, Vector2(kx, 64), k) + 5
	return 116.0

func _arcade(S: Vector2, p: Player) -> bool:
	## How much of an arcade wave is left, for whoever is near enough to help.
	for id in Game.poi.arcs:
		var d: Dictionary = Game.poi.nodes[id].d
		if d.p.distance_to(p.global_position) > 110.0: continue
		var w: Dictionary = Game.poi.arcs[id]; var n: int = w.left + w.ids.filter(func(i): return Enemies.I.by_id.has(i)).size(); var t := Loc.f("Arcade wave: {0} left", [n]) if not w.ids.is_empty() or w.left < w.at.size() else Loc.t("Get ready: the arcade sends a wave"); var g := Goals.of(id); if not g.is_empty() and w.left < w.at.size(): t = Goals.line(g, n)[0]
		var tw := Kit.width(t, 20, "bold") + 44.0; var y := 158.0 if Game.boss else 92.0
		Kit.plate(self, Rect2(S.x * 0.5 - tw * 0.5, y, tw, 38), Pois.GLOW[w.tier]); Kit.text(self, Vector2(S.x * 0.5 + 6, y + 26), t, 20, Color.WHITE, "bold", 1); return true
	return false

static func edge(p: Vector3) -> float: return 0.0 if Geo.where(p) > 0 or Geo.deep(p.x, p.z) else smoothstep(Player.EDGE - 90.0, Player.EDGE - 20.0, Vector2(p.x, p.z).length())      # the hidden places have no such edge
func _edge_of_world(S: Vector2, p: Player) -> void:
	var a := edge(p.global_position)
	if a <= 0.0: return
	draw_texture_rect(vig, Rect2(Vector2.ZERO, S), false, Color(0.5, 0.85, 1.0, 0.55 * a)); Kit.text(self, Vector2(S.x * 0.5, S.y * 0.3), Loc.t("Edge of the map. The current pushes you back."), 22, Color(1, 1, 1, a), "bold", 1, S.x - 80, 7)

var cards := {}                # peer id -> where the name card is, so the power editor can make it clickable
const CARD := 270.0             # how wide a name card is next to the power editor, where it has more to say
static func score(c: CanvasItem, p: Vector2, s: Array) -> void:
	## Kills, deaths, damage and coins of one player, as many of them as s has.
	for k in s.size(): draw_on(c, ["kills", "deaths", "dealt", "coin"][k], p); p.x += 27.0 + Kit.text(c, p + Vector2(19, 14), Kit.short(s[k]), 14, [Color.WHITE, Color.WHITE, Color("ff9a8c"), Kit.SUN][k], "num")
static func draw_on(c: CanvasItem, icon: String, p: Vector2) -> void: c.draw_texture_rect(Icons.tex(icon), Rect2(p, Vector2(16, 16)), false)
func _party(y: float) -> float:
	cards.clear(); var full: bool = Game.ui.build.visible; var w := CARD if full else 234.0
	for q in Game.puppets.values():
		var c: Color = Game.HERO_COLORS[q.color % Game.HERO_COLORS.size()]; cards[q.pid] = Rect2(36, y, w, 66); var sel: bool = Game.ui.build.visible and Game.ui.build.friend == q.pid; Kit.plate(self, cards[q.pid], c, Kit.PLATE if not sel else Color(c.darkened(0.6), 0.95))
		var ds := whereabouts(q); var dw := Kit.text(self, Vector2(w + 22, y + 21), ds, 15, Kit.HOT if q.down else Color(1, 1, 1, 0.8), "bold", 2); Kit.text(self, Vector2(60, y + 21), q.pname, 16, Color.WHITE, "bold", 0, w - 48 - dw)
		var f: float = 0.0 if q.down else clampf(q.hp / maxf(q.max_hp, 1), 0.0, 1.0); Kit.box(self, Rect2(60, y + 28, w - 38, 7), Color(1, 1, 1, 0.15), Color(0, 0, 0, 0), 0, 4)
		if f > 0.03: Kit.box(self, Rect2(60, y + 28, maxf((w - 38) * f, 8), 7), Kit.MINT if f > 0.35 else Kit.RED, Color(0, 0, 0, 0), 0, 4)
		var s: Array = Game.peer_score.get(q.pid, [0, 0, 0, 0.0])
		if full: score(self, Vector2(58, y + 42), [s[0], s[1], s[3], s[2]])
		else: for k in 3: var x: float = 58.0 + [0, 68, 116][k]; draw_texture_rect(Icons.tex(["kills", "deaths", "coin"][k]), Rect2(x, y + 41, 17, 17), false); Kit.text(self, Vector2(x + 21, y + 56), Kit.num(s[k]) if s.size() > k else "0", 15, Kit.SUN if k == 2 else Color.WHITE, "num", 0, [45, 25, 59][k])
		y += 73
	for q in MateUi.list():
		cards[q.pid] = Rect2(36, y, w, MateUi.CARD_H); MateUi.card(self, q, cards[q.pid], full and Game.ui.build.friend == q.pid)
		if not full and not MateUi.heard(q, Game.player.cam, size): dial.note = MateUi.bubble(self, q, Vector2(70, y + MateUi.CARD_H + 3.0), true)
		y += MateUi.CARD_H + 7.0
	return y

# ------------------------------------------------------------------ the endless waves
var sign_t := 9.0              # since the last wave was announced
func wave_in(w: Dictionary, news: bool) -> void:
	## Where we are now. The first of five waves says what is different about them, once.
	sign_t = 0.0; ban = {}; if w.has("goal"): Goals.tell(w.goal)
	var rule := Asc.now(); if news and rule > 0 and rule * Floors.BLOCK == Floors.wave - 1: Game.toast(Loc.t(Asc.RULES[rule - 1][0]), Asc.color(rule), "skull", Loc.t(Asc.RULES[rule - 1][1]))      # there are nine of them
	if news: for k in Floors.rules + [Floors.gift]: var u: Array = Floors.RULES.get(k, Floors.GIFTS.get(k, [])); if not u.is_empty(): Game.toast(Loc.t(u[0]), Kit.SUN if Floors.GIFTS.has(k) else Kit.HOT, u[2], Loc.t(u[1]))
	if w.ph == "rest": var next := Floors.boss_of(Floors.first(Floors.wave) + Floors.BLOCK - 1); var sl := Floors.seals(next); if not sl.is_empty(): Game.toast(Loc.f("Next boss: {0}", [Loc.t(Geo.BOSS_NAME[next])]), Color("ffd86a"), Floors.SEALS[sl[0]][2], Loc.f("Seals: {0}", [", ".join(sl.map(func(k): return Loc.t(Floors.SEALS[k][0])))]))
func wave_out() -> void: Sfx.play("pickup_rare", -2.0)

func _wave_sign(S: Vector2) -> void:
	## The sign of the place, with who lives there.
	var w: Dictionary = Waves.I.s; var life := 3.6; if sign_t > life or w.is_empty(): return
	var a := smoothstep(0.0, 0.25, sign_t) * smoothstep(life, life - 0.5, sign_t); var col: Color = Geo.BIOME_COLOR[w.b]; var place := Loc.t(Geo.BIOME_NAME[w.b])
	var t := Loc.t("Take a break") if w.ph == "rest" else Loc.f("Wave {0}", [Floors.wave]); var s := Loc.t(Geo.BOSS_NAME[w.boss]) if w.boss != "" else ("  ·  ".join(w.cast.map(func(k): return Loc.t(EnemyDB.E[k].n))) if w.ph != "rest" else Loc.f("Shops are open. Wave {0} is next", [Floors.wave]))
	var wd := maxf(maxf(Kit.width(t, 46, "head"), Kit.width(s, 17, "bold")) + 110.0, 380.0); var r := Rect2(S.x * 0.5 - wd * 0.5, (112.0 if w.ph == "rest" and not Game.puppets.is_empty() else 96.0) - (1.0 - smoothstep(0.0, 0.3, sign_t)) * 40.0, wd, 118)
	Kit.box(self, Rect2(r.position + Vector2(0, 5), r.size), Kit.q(Color(Kit.INK, 0.6 * a)), Color(0, 0, 0, 0), 0, 10); Kit.box(self, r, Kit.q(Color(1, 1, 1, a)), Color(0, 0, 0, 0), 0, 10)
	Kit.text(self, Vector2(S.x * 0.5, r.position.y + 48), t, 46, Color(Kit.INK, a), "head", 1)
	draw_rect(Rect2(r.position + Vector2(0, 62), Vector2(wd, 14)), Color(col, a)); var lw := Kit.width(place, 17, "bold") + 30.0; Kit.box(self, Rect2(S.x * 0.5 - lw * 0.5, r.position.y + 55, lw, 28), Kit.q(Color(Kit.INK, a)), Color(0, 0, 0, 0), 0, 14); Kit.text(self, Vector2(S.x * 0.5, r.position.y + 75), place, 17, Color(1, 1, 1, a), "bold", 1)
	Kit.text(self, Vector2(S.x * 0.5, r.position.y + 106), s, 17, Color(Kit.INK, 0.78 * a), "bold", 1, wd - 30)

func _wave_bar(S: Vector2) -> void:
	## Which wave it is, and what is left of it: monsters, or seconds until the next one.
	var w: Dictionary = Waves.I.s; if w.is_empty(): return
	var sec := maxi(ceili(w.t), 0); var n := Waves.I.remaining(); var t := Loc.f("Wave {0}", [Floors.wave]); var u := ""; var f := 0.0; var col: Color = Kit.HOT
	match w.ph:
		"rest":
			var pl := Game.players(); var k: int = pl.reduce(func(a, p): return a + int(w.ready.has(p.pid)), 0); u = Loc.f("{0}/{1} ready", [k, pl.size()]) if pl.size() > 1 else Loc.t("starts when you are ready"); f = float(k) / pl.size(); col = Kit.MINT; _who_is_ready(S, pl)
		"break": u = Loc.f("Cleared. The next one starts in {0} s", [sec]) if w.boss == "" else Loc.f("Cleared. To the shops in {0} s", [sec]); f = w.t / (Waves.PAUSE if w.boss == "" else Waves.AFTER); col = Kit.MINT
		_:
			var g := Goals.of("wave"); u = Loc.f("{0} to go", [n]); f = float(n) / maxf(w.all, 1.0)
			if not g.is_empty(): var gl := Goals.line(g, n); u = gl[0]; f = gl[1]; col = Goals.COL[g.k]
	var tw := Kit.width(t, 24, "head"); var uw := Kit.width(u, 17, "bold"); var wd := maxf(tw + uw + 62.0, 300.0); var o := Vector2(S.x * 0.5 - wd * 0.5, 20)
	Kit.box(self, Rect2(o, Vector2(wd, 46)), Color(Kit.INK, 0.78), Color(0, 0, 0, 0), 0, 14); Kit.text(self, o + Vector2(22, 29), t, 24, Color.WHITE, "head"); Kit.text(self, o + Vector2(wd - 22, 27), u, 17, col.lightened(0.35), "bold", 2)
	Kit.box(self, Rect2(o + Vector2(20, 36), Vector2(wd - 40, 4)), Color(1, 1, 1, 0.16), Color(0, 0, 0, 0), 0, 2); if f > 0.01: Kit.box(self, Rect2(o + Vector2(20, 36), Vector2((wd - 40) * minf(f, 1.0), 4)), col, Color(0, 0, 0, 0), 0, 2)

func _who_is_ready(S: Vector2, pl: Array) -> void:
	## Everybody in the room, and whether they are done shopping. The wave waits for all of them.
	if pl.size() < 2: return
	var l := pl.map(func(p): return [Game.name_of(p.pid), Waves.I.s.ready.has(p.pid)]); var ws := l.map(func(q): return minf(Kit.width(q[0], 16, "bold"), 130.0) + 44.0); var x: float = S.x * 0.5 - (ws.reduce(func(a, b): return a + b, 0.0) + 6.0 * (l.size() - 1)) * 0.5
	for i in l.size():
		var on: bool = l[i][1]; Kit.box(self, Rect2(x, 72, ws[i], 28), Kit.MINT if on else Color(Kit.INK, 0.78), Color(0, 0, 0, 0), 0, 14); var c := Vector2(x + 17, 86)
		if on: Kit.tick(self, c, 0.9)
		else: draw_arc(c, 6.0, 0.0, TAU, 20, Color(1, 1, 1, 0.5), 2.0, true)
		Kit.text(self, Vector2(x + 30, 92), l[i][0], 16, Kit.INK if on else Color.WHITE, "bold", 0, 130); x += ws[i] + 6.0

func _goals(cam: Camera3D, S: Vector2) -> void:
	## Where the circle, the runner or the machine is, as long as you are not right there.
	var l := Goals.I.live()
	for k in l:
		var g: Dictionary = l[k]; var e := Goals.runner(g); if g.k == "hunt" and e == null: continue
		var at: Vector3 = e.global_position + Vector3.UP * (e.half * 2.0 + 1.9) if e else g.p + Vector3.UP * (4.2 if g.k == "guard" else 2.4); var d := at.distance_to(Game.player.global_position)
		if d > 120.0 or g.k == "hold" and Goals.within(g, Game.player.global_position): continue
		var q := _pin(cam, S, at); var col: Color = Goals.COL[g.k]; Kit.diamond(self, q[0], 15.0, Kit.INK); Kit.diamond(self, q[0], 10.5, col); _pointer(q, col, 1.0); if q[1]: Kit.text(self, q[0] + Vector2(0, 32), Loc.f("{0} m", [int(d)]), 15, Color.WHITE, "bold", 1, 0.0, 6)

func _last_few(cam: Camera3D, S: Vector2) -> void:
	## Nobody should have to look for the last monsters of a wave.
	if not Waves.I.on() or Waves.I.s.ph != "fight" or Waves.I.s.boss != "" or Waves.I.remaining() > Waves.LAST: return
	for e in Enemies.I.units:
		if e.is_dummy() or e.dead: continue
		var q := _pin(cam, S, e.global_position + Vector3.UP * (e.half * 2.0 + 1.6))
		if q[1]: Kit.stop(self, q[0], 9.0, Kit.HOT, 1.0); _pointer(q, Kit.HOT, 1.0)
		else: Kit.tri(self, q[0], 11.0, PI * 0.5, Kit.INK); Kit.tri(self, q[0], 7.5, PI * 0.5, Kit.HOT)

func _boss_bar(S: Vector2) -> void:
	var b := Game.boss; var w := clampf(S.x - 620.0, minf(420.0, S.x - 60.0), 760.0); var o := Vector2(S.x * 0.5 - w * 0.5, 64); var her := b is Lady; var col: Color = [Color("ff9a3c"), Color("b04aff"), Color("ff3a24")][b.phase - 1] if her else [Color("ff2f55"), Color("ff7a1f"), Color("d83cff")][clampi(b.phase - 1, 0, 2)]; var full := b.bar()
	Kit.text(self, Vector2(S.x * 0.5, o.y - 14), b.title(), 32, Mods.RARITY_COLOR[4], "head", 1, w, 9)
	if b.has_method("pair"): _two_bars(b.pair(), o, w)
	else:      # the bar you see is the phase you are in. Behind it are as many as there are diamonds
		Kit.bar(self, Rect2(o, Vector2(w, 20)), boss_lag, Color(1, 1, 1, 0.65), 8.0); Kit.slab(self, Rect2(o, Vector2(w * full, 20)), col, 8.0); Kit.slab(self, Rect2(o + Vector2(5, 0), Vector2(w * full, 6)), Color(1, 1, 1, 0.25), 2.0)
		var left := b.bars().size() - b.phase; for q in b.bars().size() - 1: Kit.stop(self, o + Vector2(w - 6.0 - q * 20.0, -9), 8.0, col, 1.0 if q < left else 0.0)
	_states(b, Vector2(o.x + w + 16 + states(b).size() * 12.5, o.y + 22), 22.0)
	if b.shell_t > 0.0: var sh := Loc.t("Shell: shots are turned away, damage down to 12%"); var sw := Kit.width(sh, 15, "bold") + 24.0; Kit.box(self, Rect2(S.x * 0.5 - sw * 0.5, o.y - 1, sw, 23), Kit.INK, Color("ffe27a"), 2, 7); Kit.text(self, Vector2(S.x * 0.5, o.y + 16), sh, 15, Color("ffe27a"), "bold", 1)
	var all := Floors.seals(b.type); for i in range(b.broken + int(b.sealed()), all.size()): var at := Floors.seal_at(i, all.size()); if at > b.line() and at <= b.bars()[b.phase - 1]: draw_rect(Rect2(o.x + w * b.bar(at) - 2, o.y - 3, 4, 26), Color("ffd86a"))      # where the next ones close
	if b.sealed() or b.open_t > 0.0: _seal(S, b, o, w)
	_leash(S, b, o)
	# what it is casting, so you can read what is coming. In between, the module that is only won here
	var d := _boss_build(); if d.is_empty(): return
	var on: bool = b.casting >= 0; var pw := 18.0 + 27.0 * deck_n; var x := S.x * 0.5 - pw * 0.5; var y := o.y + 32.0
	Kit.box(self, Rect2(x, y, pw, 36), Color(Kit.INK, 0.8), Kit.q(Color(Kit.SUN, 0.75 + 0.25 * sin(b.bt * 12.0))) if on else Color(Mods.RARITY_COLOR[5], 0.9), 3 if on else 2, 10)
	for i in mini(d.size(), roundi(deck_n)): var r := Rect2(x + 10 + i * 27, y + 6, 24, 24); var md := Mods.get_mod(d[i]); Kit.box(self, r, Mods.TYPE_COLOR[md.type].darkened(0.6), Mods.RARITY_COLOR[5] if md.get("sig", false) else Color(0, 0, 0, 0), 2, 6); draw_texture_rect(Icons.tex(d[i]), r.grow(-2), false)

const LEASH := 40.0            # metres before they let go of you, from where you are told
func _leash(S: Vector2, b: Boss, o: Vector2) -> void:
	## Whoever lives in the world goes home when everybody has run away. So you know when that is.
	if not b is Persona or Game.player.down: return
	var d: float = b.leash(Game.player); if d > LEASH: return
	var t := Loc.f("{0} m until they lose interest", [ceili(d)]); var c := Kit.SUN
	if d <= 0.0: t = Loc.t("Too far! They only fight your friends now") if Game.players().any(func(p): return p != Game.player and not p.down and b.leash(p) > 0.0) else Loc.t("Too far! They are losing interest"); c = Kit.RED
	var w := minf(Kit.width(t, 18, "bold") + 32.0, S.x - 20.0); var r := Rect2(S.x * 0.5 - w * 0.5, o.y + 32, w, 32); Kit.box(self, r, Color(Kit.INK, 0.88), Kit.q(Color(c, 0.65 + 0.35 * sin(b.bt * (12.0 if d <= 0.0 else 5.0)))), 2, 9)
	Kit.text(self, Vector2(S.x * 0.5, o.y + 54), t, 18, c, "bold", 1, w - 16)

func _two_bars(l: Array, o: Vector2, w: float) -> void:
	## Two people, and each of them has one: [name, how much is left, colour].
	var each := w * 0.5 - 8.0
	for i in 2:
		var r := Rect2(o + Vector2(i * (each + 16.0), 0), Vector2(each, 20)); var k: float = l[i][1]; var c: Color = l[i][2]; Kit.bar(self, r, k, c, 8.0); if k > 0.0: Kit.slab(self, Rect2(r.position + Vector2(5, 0), Vector2(each * k, 6)), Color(1, 1, 1, 0.25), 2.0)
		Kit.text(self, Vector2(r.get_center().x, r.position.y + 16), l[i][0], 15, Color.WHITE if k > 0.0 else Color(1, 1, 1, 0.5), "bold", 1, each - 20.0, 5)

func _seal(S: Vector2, b: Boss, o: Vector2, w: float) -> void:
	## What a seal wants, and how far you are.
	var gold := Color("ffd86a"); var r := Rect2(o + Vector2(0, -3), Vector2(w, 27)); Kit.box(self, r, Kit.INK, gold, 2, 7)
	if not b.sealed(): Kit.box(self, Rect2(r.position + Vector2(3, 3), Vector2((w - 6) * b.open_t / Boss.OPEN_T, 21)), Color(gold, 0.45), Color(0, 0, 0, 0), 0, 5); Kit.text(self, Vector2(S.x * 0.5, o.y + 16), Loc.t("Wide open: it takes 50% more damage"), 15, Color.WHITE, "bold", 1, w - 20); return
	var u: Array = Floors.SEALS[b.seal]; var k := clampf(b.seal_have / b.seal_goal, 0.0, 1.0); if k > 0.0: Kit.box(self, Rect2(r.position + Vector2(3, 3), Vector2(maxf((w - 6) * k, 8.0), 21)), Color(gold, 0.45), Color(0, 0, 0, 0), 0, 5)
	draw_texture_rect(Icons.tex(u[2]), Rect2(o + Vector2(8, 0), Vector2(20, 20)), false); Kit.text(self, Vector2(S.x * 0.5, o.y + 16), Loc.f("Sealed: {0}   {1} / {2}", [Loc.t(u[0]), int(b.seal_have), int(b.seal_goal)]), 16, Color.WHITE, "bold", 1, w - 70)
	var t := Loc.t(u[1]); var tw := minf(Kit.width(t, 16, "bold") + 28.0, S.x - 20.0); Kit.box(self, Rect2(S.x * 0.5 - tw * 0.5, o.y + 74, tw, 28), Color(Kit.INK, 0.86), Color(0, 0, 0, 0), 0, 8); Kit.text(self, Vector2(S.x * 0.5, o.y + 93), t, 16, gold, "bold", 1, tw - 16)

func _boss_build() -> Array:
	## The build a boss is casting, or only its own module while it casts none.
	var b := Game.boss; if b == null or b.deck.size() < 3: return []
	if b.casting >= 0 and b.casting < 3: return b.deck[b.casting]
	if Geo.GUEST.has(b.type): return []      # theirs is won elsewhere
	for d in b.deck.slice(0, 3): for id in d: if Mods.get_mod(id).get("sig", false): return [id]
	return [b.deck[0][0]]

func _banner(S: Vector2) -> void:
	var t: float = ban.t; var a := smoothstep(0.0, 0.25, t) * smoothstep(4.8, 4.0, t); var k := 1.0 - pow(1.0 - clampf(t * 3.0, 0, 1), 3.0); var y := S.y * 0.36
	var lb := 62.0 * smoothstep(0.0, 0.25, t) * smoothstep(2.4, 2.1, t); draw_rect(Rect2(0, 0, S.x, lb), Kit.INK); draw_rect(Rect2(0, S.y - lb, S.x, lb), Kit.INK)
	Kit.slab(self, Rect2(-60, y - 78, (S.x + 160) * k, 134), Color(Kit.INK, 0.86 * a), 40.0); Kit.slab(self, Rect2(-60, y + 56, (S.x + 160) * k, 9), Color(ban.c, a), 3.0); Kit.slab(self, Rect2(-60 + (S.x + 160) * (1.0 - k), y - 87, (S.x + 160) * k, 9), Color(Kit.HOT, a), 3.0)
	Kit.text(self, Vector2(S.x * 0.5 + (1.0 - k) * 240.0 - t * 5.0, y + 8), ban.s, 84, Color(1, 1, 1, a), "head", 1, S.x - 160, 14); Kit.text(self, Vector2(S.x * 0.5 - (1.0 - k) * 200.0 + t * 5.0, y + 40), ban.sub, 22, Color(ban.c.lightened(0.3), a), "bold", 1, S.x - 160, 6)

func _prompt(S: Vector2, p: Player) -> void:
	var nr: Dictionary = Game.poi.near
	if nr.is_empty() and Waves.I.resting(): nr = {"text": Loc.t("Wait, I am not ready yet") if Waves.I.s.ready.has(Net.my_id) else Loc.f("I am ready for wave {0}", [Floors.wave]), "sub": Waves.brings()}
	if nr.is_empty() or p.down: near_t = 0.0; near_key = ""; return
	if nr.text != near_key: near_key = nr.text; near_t = 0.0
	near_t += since; var a := smoothstep(0.0, 0.1, near_t)
	if nr.has("buy"): return      # a card shows it, see ShopUi
	var t: String = nr.text; var cost: int = nr.get("cost", 0); var ct := Kit.num(cost); var cw := Kit.width(ct, 21, "num") + 46.0 if cost > 0 else 0.0; var sub: String = nr.get("sub", ""); var sl := Kit.lines(sub, 470.0, 16) if sub != "" else PackedStringArray()
	var fk := Game.key_name("use"); var fw := maxf(Kit.width(fk, 17, "num") + 16, 28.0); var w := Kit.width(t, 22, "bold") + 50.0 + fw + cw; for l in sl: w = maxf(w, Kit.width(l, 16) + 48.0)
	var h := 56.0 + (sl.size() * Kit.leading(16) + 12.0 if sl.size() else 0.0); var o := Vector2(S.x * 0.5 - w * 0.5, S.y * 0.64 + (1.0 - a) * 10.0); Kit.box(self, Rect2(o, Vector2(w, h)), Kit.q(Color(Kit.INK, 0.88 * a)), Color(0, 0, 0, 0), 0, 12)
	Kit.key(self, o + Vector2(16, 29), fk, a, 17); Kit.text(self, o + Vector2(28 + fw, 36), t, 22, Color(1, 1, 1, a), "bold")
	if cost > 0: draw_texture_rect(Icons.tex("coin"), Rect2(o.x + w - cw + 4, o.y + 17, 22, 22), false, Color(1, 1, 1, a)); Kit.text(self, o + Vector2(w - 16, 36), ct, 21, Color(Kit.SUN if Game.gold >= cost else Kit.RED, a), "num", 2)
	for i in sl.size(): Kit.text(self, o + Vector2(24, 72 + i * Kit.leading(16)), sl[i], 16, Color(1, 1, 1, 0.85 * a))
	if Game.poi.hold > 0.0: Kit.box(self, Rect2(o + Vector2(0, h - 5), Vector2(w * Game.poi.hold / Team.aid_t(p), 5)), Kit.MINT, Color(0, 0, 0, 0), 0, 2)

func _tickets(S: Vector2) -> void:
	## Choices are waiting on the build page. It says so quietly, because they can wait for the whole run.
	var n := Game.choices(); if n <= 0: return
	var t := Loc.t("Choose a perk") + (" ×%d" % n if n > 1 else ""); var kn := Game.key_name("build"); var kw := maxf(Kit.width(kn, 15, "num") + 16.0, 28.0); var w := minf(Kit.width(t, 17, "bold"), 240.0) + kw + 68.0
	var r := Rect2(S.x - 40.0 - w, S.y - 218.0, w, 44); Kit.box(self, r, Kit.PLATE, Color(Kit.SUN, 0.5), 2, 12); Kit.key(self, r.position + Vector2(12, 23), kn, 1.0, 15)
	draw_texture_rect(Icons.tex("perk"), Rect2(r.position + Vector2(kw + 20.0, 11), Vector2(22, 22)), false); Kit.text(self, r.position + Vector2(kw + 50.0, 28), t, 17, Kit.SUN, "bold", 0, 240.0)

func _toasts(S: Vector2, top := 130.0) -> void:
	var y: float = S.y - 186.0 - Game.ui.chat.lift
	var busy: bool = Game.boss != null or Game.player.fire_t < 5.0 or Game.player.hurt_t < 5.0; var finds := 0
	for i in range(toasts.size() - 1, -1, -1):
		var t: Dictionary = toasts[i]; var find: bool = t.sub != "" and t.i != "" and not t.i.begins_with("w_"); if find: finds += 1
		if find and busy and finds > 3: continue
		var a := smoothstep(0.0, 0.12, t.t) * smoothstep(t.life, t.life - 0.5, t.t); var x := 36.0 - (1.0 - smoothstep(0.0, 0.18, t.t)) * 70.0; var big: bool = t.sub != "" and not (find and busy)      # in a fight, what you found is one line
		var sl := Kit.lines(t.sub, 330.0, 15) if big else PackedStringArray(); var ix := 62.0 if t.i != "" else 26.0; var w := minf(Kit.width(t.s, 19, "bold"), 620.0) + ix + 24.0; for l in sl: w = maxf(w, Kit.width(l, 15) + ix + 22.0)
		if find: w = maxf(w, minf(Kit.width(t.s, 19, "bold"), 620.0) + ix + 90.0)
		var h := 42.0 + sl.size() * Kit.leading(15); y -= h; if y < maxf(top, 40.0): return
		Kit.plate(self, Rect2(x, y, w, h), Color(t.c, a), Color(Kit.PLATE, 0.88 * a))
		if t.i != "": draw_texture_rect(Icons.tex(t.i), Rect2(x + 22, y + 5, 32, 32), false, Color(1, 1, 1, a))
		Kit.text(self, Vector2(x + ix, y + 28), t.s, 19, Color(1, 1, 1, a), "bold", 0, 620)
		if find: var nw := Loc.t("New"); Kit.box(self, Rect2(x + w - 62, y + 10, 50, 22), Kit.q(Color(Kit.SUN, a)), Color(0, 0, 0, 0), 0, 6); Kit.text(self, Vector2(x + w - 37, y + 26), nw, 14, Color(Kit.INK, a), "bold", 1, 44)
		for k in sl.size(): Kit.text(self, Vector2(x + ix, y + 48 + k * Kit.leading(15)), sl[k], 15, Color(1, 1, 1, 0.85 * a))
		y -= 7

func _pin(cam: Camera3D, S: Vector2, w: Vector3) -> Array:
	## Where a place shows on screen, held inside the edges: [point, was it off screen, direction].
	var v := cam.global_transform.affine_inverse() * w; var c := S * 0.5; var q := cam.unproject_position(w) if v.z < -0.1 else c; var m := Rect2(150, 130, S.x - 300, S.y - 360)
	if v.z < -0.1 and m.has_point(q): return [q, false, Vector2.UP]
	var d := q - c if v.z < -0.1 else Vector2(v.x, maxf(absf(v.y) * 0.3, 0.5)); d = d.normalized() if d.length() > 0.01 else Vector2.DOWN
	var k := minf(m.size.x * 0.5 / maxf(absf(d.x), 0.001), m.size.y * 0.5 / maxf(absf(d.y), 0.001)); return [m.get_center() + d * k, true, d]

func _pointer(e: Array, col: Color, a: float) -> void:
	if e[1]: Kit.tri(self, e[0] + e[2] * 25.0, 9.0, e[2].angle(), Color(Kit.INK, a)); Kit.tri(self, e[0] + e[2] * 25.0, 5.5, e[2].angle(), Color(col, a))

static func near_me(p: Vector3) -> bool: var me := Game.player.global_position; return Geo.together(p, me) or p.distance_to(me) < 40.0      # the surface of the sea is no wall
static func pals() -> Array: return Game.puppets.values() + MateUi.list()      # everybody on your side but you
static func tagged() -> Array: return pals().filter(func(q): return (q.got or q is Mate and not q.remote) and near_me(q.global_position))      # friends whose name floats over their head
static func whereabouts(q: Node3D) -> String:
	if q.down: return Loc.t("Down")
	var p := q.global_position; return Loc.f("{0} m", [int(p.distance_to(Game.player.global_position))]) if near_me(p) else Loc.t("On the surface") if Geo.where(p) == 0 else Loc.t(Geo.BIOME_NAME[Geo.REALMS[Geo.where(p)].b])

static func _wanted() -> Array:
	## Where a seal sends you: the golden circle, or the helpers that hold it.
	var b := Game.boss; if b == null or not b.sealed(): return []
	if b.seal == "visit": return [b.spot] if b.spot.is_finite() else []
	return b.ties.filter(func(i): return Enemies.I.by_id.has(i)).map(func(i): return Enemies.I.by_id[i].center())

func _physics_process(dt: float) -> void:
	if of or not Game.playing or biome not in BiomeBlend.SURFACES: return
	sight_due -= dt
	if sight_due > 0.0: return
	sight_due = 0.10
	in_sight.clear()
	var cam := Game.player.cam
	var space := cam.get_world_3d().direct_space_state
	for e in Enemies.I.units:
		if e.dead or e.is_dummy() or (e.def.has("ambush") and not e.woken): continue
		var head: Vector3 = e.position + Vector3.UP * e.half * 1.65
		if cam.global_position.distance_squared_to(head) > 75.0*75.0 or cam.is_position_behind(head): continue
		if World.I.biome(e.position.x,e.position.z,e.position.y) not in BiomeBlend.SURFACES: continue
		var ray := PhysicsRayQueryParameters3D.create(cam.global_position,head,1 | 8)
		if space.intersect_ray(ray).is_empty(): in_sight[e.get_instance_id()] = true

func covered(r: Rect2) -> bool:
	## Whether that is behind the cards on the left, what an AI teammate says below its own, or the big words while you are down. One can see through all of them, and two names on top of each other are none.
	return MateUi.room() > 0.0 and (MateUi.drowned(r) or cards.values().any(func(q): return q.intersects(r)) or dial.get("note", Rect2()).intersects(r))

func _world_marks(cam: Camera3D, S: Vector2) -> void:
	for q in _wanted():
		var e := _pin(cam, S, q + Vector3.UP * 2.0); Kit.gem(self, e[0], 11.0, Kit.INK); Kit.gem(self, e[0], 8.0, Color("ffd86a")); _pointer(e, Color("ffd86a"), 1.0)
	var hero := Rect2()
	if biome in BiomeBlend.SURFACES and Game.player.rig.visible and not cam.is_position_behind(Game.player.seen_at):
		var feet := cam.unproject_position(Game.player.seen_at)
		var head := cam.unproject_position(Game.player.seen_at + Vector3.UP*2.25)
		var width := absf(feet.y-head.y)*0.21
		hero = Rect2(head,feet-head).abs().grow_individual(width,5.0,width,0.0)
	for e in Enemies.I.units:
		if e.dead: continue
		var mark := biome in BiomeBlend.SURFACES and in_sight.has(e.get_instance_id())
		var kevin: bool = Daily.on("names") and e.elite < 0 and not e.boss and not e.is_dummy()
		if not mark and not kevin and (e.boss or (e.shown <= 0.0 and e.elite < 0)): continue
		var w: Vector3 = e.global_position + Vector3.UP * (e.half * 2.0 + 0.7); var d := cam.global_position.distance_to(w)
		if d > 75.0 or cam.is_position_behind(w): continue
		var q := cam.unproject_position(w); var bw := clampf(900.0 / d, 38, 84) * (1.35 if e.elite >= 0 else 1.0)
		if q.x < -80.0 or q.y < -80.0 or q.x > S.x + 80.0 or q.y > S.y + 80.0: continue
		if covered(Rect2(q.x - bw * 0.5, q.y - 30.0, bw, 38.0)): continue
		if mark and not hero.has_point(q) and not hero.has_point(q-Vector2(0,16)):
			var a := 1.0 - smoothstep(53.0,75.0,d)
			var r := lerpf(11.0,6.8,smoothstep(10.0,55.0,d))
			var tip := q - Vector2(0,r)
			Kit.tri(self,tip,r+2.5,PI*0.5,Color(Kit.INK,a))
			Kit.tri(self,tip,r,PI*0.5,Color("ff3148",a))
			Kit.tri(self,tip-Vector2(0,1),r*0.55,PI*0.5,Color("ff6855",a))
			q.y -= 2.0*r+13.0
		if e.boss: continue
		if e.shown > 0.0:
			var r := Rect2(q - Vector2(bw * 0.5, 0), Vector2(bw, 7)); Kit.lean(self, r.grow(3), Color(Kit.INK, 0.8), 2.0); Kit.lean(self, r, Color(0, 0, 0, 0.55), 2.0)      # Kit.bar, for a crowd
			if e.hpf > 0.001: r.size.x *= clampf(e.hpf, 0.0, 1.0); Kit.lean(self, r, Color("ff4058") if e.elite < 0 else EnemyDB.ELITE[e.elite].c, 2.0)
		if e.shown > 0.0 and d < 45.0: _states(e, q - Vector2(0, 5 if e.elite < 0 or d >= 48.0 else 28), 19.0)
		if (kevin or e.elite >= 0) and d < 48.0 and MateUi.room() > 0.0: var tw := Kit.width(e.title(), 16, "bold") + 12.0; if covered(Rect2(q.x - tw * 0.5, q.y - 46.0, tw, 46.0)): continue
		if kevin and d < 26.0: Kit.text(self, q - Vector2(0, 9), e.title(), 15, Color.WHITE, "bold", 1, 0.0, 6)
		if e.elite >= 0 and d < 48.0: Kit.text(self, q - Vector2(0, 9), e.title(), 16, Mods.RARITY_COLOR[e.rank], "bold", 1, 0.0, 6)
		if e.elite >= 0 and d < 30.0 and not e.power.grow.is_empty():      # what is built into its shots
			var parts: Array = Mods.get_mod(e.power.grow.values()[0]).own_ids; for i in parts.size(): draw_texture_rect(Icons.tex(parts[i]), Rect2(q + Vector2((i - parts.size() * 0.5) * 20.0, -44), Vector2(18, 18)), false)
	_last_few(cam, S); _goals(cam, S)
	for f in Game.marks:
		if not near_me(Game.marks[f].p): continue
		if Game.marks[f].has("o"): CommUi.mark(self, cam, S, f, Game.marks[f]); continue
		var m: Dictionary = Game.marks[f]; var e := _pin(cam, S, m.p); var a := smoothstep(0.0, 2.0, m.t); var col := Kit.HOT if m.k == "help" else Kit.SUN; var up := Vector2(0, -7.0 * absf(sin(m.t * 4.0)))
		Kit.diamond(self, e[0] + up, 15.0, Color(Kit.INK, a)); Kit.diamond(self, e[0] + up, 10.5, Color(col, a)); _pointer(e, col, a)
		Kit.text(self, e[0] + Vector2(0, 32), (Loc.t("You") if f == Net.my_id else Game.name_of(f)) + "  " + Loc.f("{0} m", [int(m.p.distance_to(Game.player.global_position))]), 15, Color(1, 1, 1, a), "bold", 1, 0.0, 6)
	for q in tagged():
		var w: Vector3 = q.global_position + Vector3.UP * 2.4; var e := _pin(cam, S, w)
		if q.down and e[1]: Kit.stop(self, e[0], 13.0, Kit.HOT, 1.0); _pointer(e, Kit.HOT, 1.0); Kit.text(self, e[0] + Vector2(0, 32), q.pname + "  " + Loc.t("Down"), 16, Color.WHITE, "bold", 1, 0.0, 6)
		if cam.is_position_behind(w): continue
		var s := cam.unproject_position(w); var over_it: bool = q is Mate and MateUi.heard(q, cam, S)      # asked here in any case: when the cards are drawn, nobody knows yet where the big words will be
		if q is Mate and MateUi.drowned(MateUi.tag(q, s)): continue      # they say who it is
		Kit.text(self, s, q.pname, 17, Game.HERO_COLORS[q.color % Game.HERO_COLORS.size()].lightened(0.2), "bold", 1, 0.0, 6)
		if q is Mate: MateUi.face(self, s - Vector2(Kit.width(q.pname, 17, "bold") * 0.5 + 14.0, 6), 17.0, MateUi.tint(q))
		if q.down: Kit.text(self, s - Vector2(0, 24), Loc.t("Down"), 20, Kit.HOT, "head", 1, 0.0, 7)
		if over_it: MateUi.bubble(self, q, MateUi.above(q, s))
	for n in Fx.I.numbers:
		if cam.is_position_behind(n.p) or not (Game.settings.numbers or n.word): continue      # words explain what happened, they are not numbers
		var t: float = n.t / n.life; var q := cam.unproject_position(n.p) + Vector2(n.dx * t, -46.0 * (1.0 - pow(1.0 - t, 3.0)) + 18.0 * t * t); var pop := 1.0 + 0.7 * pow(1.0 - minf(t * 5.0, 1.0), 2.0)
		if q.x < -60.0 or q.y < -20.0 or q.x > S.x + 60.0 or q.y > S.y + 60.0: continue
		var sz := int(((34.0 if n.word or Fx.I.numbers.size() > 30 else 50.0) if n.big else 21.0 + 9.0 * n.heft) * pop); if n.get("sz") != sz or n.get("was") != n.s: n["sz"] = sz; n["was"] = n.s; n["w"] = Kit.width(n.s, sz, "num")      # there can be seventy: measured only when it changes
		Kit.text(self, q - Vector2(n.w * 0.5, 0), n.s, sz, Color(n.c, smoothstep(1.0, 0.6, t)), "num", 0, -1.0, 7)
