class_name Hud
extends Control
## Everything drawn over the action, in one immediate-mode pass.

var toasts: Array = []
var ban := {}                  # title banner
var hit_t := 9.0; var hit_crit := false
var hp_lag := 1.0; var boss_lag := 1.0
var biome := -1; var biome_t := 9.0
var map_tex: Texture2D
var vig: GradientTexture2D
var gold_show := 0.0
var fps_t := 0.0
var hint_t := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
	map_tex = load("res://data/map_ui.webp")
	vig = GradientTexture2D.new(); vig.fill = GradientTexture2D.FILL_RADIAL; vig.fill_from = Vector2(0.5, 0.5); vig.fill_to = Vector2(1.0, 0.9); vig.width = 256; vig.height = 256
	var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 0)); g.set_color(1, Color.WHITE); g.add_point(0.55, Color(1, 1, 1, 0)); vig.gradient = g
	Game.toast_added.connect(func(t, c, i): toasts.append({"t": 0.0, "s": t, "c": c, "i": i}); if toasts.size() > 8: toasts.pop_front())
	Game.banner.connect(func(t, s, c): ban = {"t": 0.0, "s": t, "sub": s, "c": c})
	Game.hitmark.connect(func(c): hit_t = 0.0; hit_crit = c; Sfx.play("crit" if c else "hit", -10.0 if c else -13.0, randf_range(0.9, 1.1)))

func _process(dt: float) -> void:
	visible = Game.playing
	if not visible: return
	for t in toasts: t.t += dt
	toasts = toasts.filter(func(t): return t.t < 4.2)
	if not ban.is_empty(): ban.t += dt; if ban.t > 4.5: ban = {}
	hit_t += dt; biome_t += dt; hint_t += dt
	var p := Game.player
	hp_lag = lerpf(hp_lag, p.hp / p.max_hp, dt * 4.0)
	if Game.boss: boss_lag = lerpf(boss_lag, Game.boss.hpf, dt * 3.0)
	else: boss_lag = 1.0
	gold_show = move_toward(gold_show, Game.gold, maxf(absf(Game.gold - gold_show) * dt * 6.0, dt * 20.0))
	var b := World.I.biome(p.global_position.x, p.global_position.z)
	if b != biome: biome = b; biome_t = 0.0
	queue_redraw()

func _draw() -> void:
	var p := Game.player
	if p == null: return
	var S := size; var cam := p.cam
	# --- damage vignette
	var low := clampf(1.0 - p.hp / p.max_hp * 2.6, 0.0, 1.0)
	var red := maxf(clampf(0.75 - p.hurt_t * 1.6, 0.0, 0.7), low * (0.45 + 0.12 * sin(Fx.I.now * 5.0)))
	if red > 0.01: draw_texture_rect(vig, Rect2(Vector2.ZERO, S), false, Color(1, 0.08, 0.16, red))
	if p.chill > 0.1: draw_texture_rect(vig, Rect2(Vector2.ZERO, S), false, Color(0.55, 0.9, 1, p.chill * 0.6))
	if p.flow > 0.5: draw_texture_rect(vig, Rect2(Vector2.ZERO, S), false, Color(1, 1, 1, (p.flow - 0.5) * 0.18))
	_world_marks(cam, S)
	if Game.ui_open: _toasts(S); return
	_cross(S, p)
	# --- vitals, bottom left
	var o := Vector2(38, S.y - 64)
	Kit.bar(self, Rect2(o, Vector2(330, 26)), hp_lag, Color(1, 1, 1, 0.55))
	var hr := clampf(p.hp / p.max_hp, 0, 1)
	Kit.slab(self, Rect2(o, Vector2(330 * hr, 26)), Color("ff4d6a").lerp(Color("4ade80"), smoothstep(0.2, 0.6, hr)), 6.0)
	Kit.text(self, o + Vector2(14, 20), "%d" % ceili(p.hp), 20, Color.WHITE, "bold", 0, -1, 5); Kit.text(self, o + Vector2(322, 20), "%d" % int(p.max_hp), 15, Color(1, 1, 1, 0.8), "bold", 2, -1, 4)
	var nd := 2 + int(Game.stat("dashes"))
	for i in nd: Kit.bar(self, Rect2(o + Vector2(2 + i * 48, 34), Vector2(42, 6)), clampf(p.dashes - i, 0, 1), Kit.ICE if p.dashes >= i + 1 else Color(0.5, 0.8, 0.9, 0.5), 3.0)
	var dx := o + Vector2(4, -62)
	for i in 4:
		var k: String = Game.DRINK_KEYS[i]; var n: int = Game.drinks[k]; var r := Rect2(dx + Vector2(i * 56, 0), Vector2(48, 48))
		Kit.box(self, r, Color(Kit.INK, 0.72), Color(Game.DRINKS[k][2], 0.9 if n > 0 else 0.2), 2, 9)
		draw_texture_rect(Icons.tex(k), r.grow(-8), false, Color(1, 1, 1, 1.0 if n > 0 else 0.25))
		Kit.text(self, r.position + Vector2(5, 14), str(i + 1), 12, Kit.DIM, "bold", 0, -1, 3)
		if n > 0: Kit.text(self, r.end - Vector2(5, 5), str(n), 16, Color.WHITE, "bold", 2, -1, 4)
		if Game.buff.get(k, 0.0) > 0.0: Kit.text(self, r.position + Vector2(24, -8), "%ds" % ceili(Game.buff[k]), 15, Game.DRINKS[k][2], "bold", 1, -1, 4)
	# --- powers, bottom right
	for i in 2: _power(i, Vector2(S.x - 400, S.y - 142 + i * 62), Game.powers[i])
	# --- coins and radar, top right
	_radar(Vector2(S.x - 118, 118), 88.0, p)
	var gt := "%d" % int(gold_show); draw_texture_rect(Icons.tex("coin"), Rect2(S.x - 268 - Kit.width(gt, 28, "bold"), 26, 30, 30), false); Kit.text(self, Vector2(S.x - 230, 51), gt, 28, Kit.SUN, "bold", 2, -1, 6)
	for i in Geo.ARENAS.size():
		var a: Dictionary = Geo.ARENAS[i]; var c := Vector2(S.x - 178 + i * 24, 226)
		draw_circle(c, 8.5, Color(Kit.INK, 0.8)); draw_circle(c, 6.5, Kit.SUN if Game.bosses_down.has(a.boss) else Color(1, 0.25, 0.35, 0.35))
	Kit.text(self, Vector2(S.x - 118, 254), "%d / 6 bosses" % Game.tier(), 14, Kit.DIM, "bold", 1, -1, 4)
	if Net.online: Kit.text(self, Vector2(S.x - 118, 274), "Room %s   %d ms" % [Net.room, Net.ping_ms], 13, Kit.DIM, "bold", 1, -1, 4)
	if Game.boss == null: _compass(S, p)
	_party(p)
	if Game.boss: _boss_bar(S)
	if biome_t < 4.0 and ban.is_empty() and Game.boss == null:
		var a := smoothstep(0.0, 0.4, biome_t) * smoothstep(4.0, 3.0, biome_t)
		Kit.text(self, Vector2(S.x * 0.5, 150), Geo.BIOME_NAME[biome].to_upper(), 40, Color(1, 1, 1, a), "head", 1, -1, 8); Kit.text(self, Vector2(S.x * 0.5, 178), Geo.BIOME_SUB[biome], 17, Color(Kit.SUN, a), "body", 1, -1, 5)
	if not ban.is_empty():
		var a := smoothstep(0.0, 0.25, ban.t) * smoothstep(4.5, 3.6, ban.t); var y := S.y * 0.30
		Kit.slab(self, Rect2(-20, y - 58, (S.x + 60) * smoothstep(0.0, 0.3, ban.t), 104), Color(Kit.INK, 0.78 * a), 30.0); Kit.slab(self, Rect2(-20, y + 48, (S.x + 60) * smoothstep(0.1, 0.5, ban.t), 5), Color(ban.c, a), 2.0)
		Kit.text(self, Vector2(S.x * 0.5, y + 4), ban.s, 60, Color(ban.c, a), "head", 1, -1, 10); Kit.text(self, Vector2(S.x * 0.5, y + 34), ban.sub, 20, Color(1, 1, 1, a), "body", 1, -1, 5)
	# --- interaction prompt
	var nr: Dictionary = Game.poi.near
	if not nr.is_empty() and not p.down:
		var t: String = nr.text; var w := maxf(Kit.width(t, 21, "bold") + 74, 260.0); var y := S.y * 0.66; var x := S.x * 0.5 - w * 0.5
		var h := 72.0 if nr.has("sub") else 44.0
		Kit.slab(self, Rect2(x, y, w, h), Color(Kit.INK, 0.82), 8.0); Kit.box(self, Rect2(x + 16, y + 8, 28, 28), Kit.SUN, Color(0, 0, 0, 0), 0, 6); Kit.text(self, Vector2(x + 30, y + 29), "F", 19, Kit.INK, "bold", 1); Kit.text(self, Vector2(x + 56, y + 30), t, 21, Color.WHITE, "bold")
		if nr.has("sub"): Kit.text(self, Vector2(S.x * 0.5 + 4, y + 58), nr.sub, 15, Kit.DIM, "body", 1)
	if p.down:
		Kit.text(self, S * 0.5 + Vector2(0, -10), "DOWN", 74, Kit.HOT, "head", 1, -1, 12); Kit.text(self, S * 0.5 + Vector2(0, 30), "%s in %d" % ["Respawning" if Game.puppets.is_empty() else "A teammate can revive you. Respawning", ceili(p.dead_t)], 20, Color.WHITE, "bold", 1, -1, 5)
	elif Game.stats.time < 100.0:
		var a := smoothstep(100.0, 90.0, Game.stats.time)
		var hints := ["WASD move   SPACE jump twice   SHIFT dash, hold to sprint", "LEFT / RIGHT CLICK fire your two powers", "E opens your build: order matters, modules fire left to right", "F interacts   1-4 drink   M map"]
		for i in hints.size(): Kit.text(self, Vector2(S.x * 0.5, S.y - 128 + i * 23), hints[i], 16, Color(1, 1, 1, a * 0.95), "bold", 1, -1, 5)
	_toasts(S)
	for h in p.hurt_dirs:       # where that came from
		var rel := Vector2(h[0].x, h[0].z).rotated(p.yaw); var an := rel.angle(); var c := S * 0.5
		draw_arc(c, 110, an - 0.3, an + 0.3, 14, Color(1, 0.2, 0.3, 1.0 - h[1]), 7.0, true)

func _cross(S: Vector2, p: Player) -> void:
	var c := S * 0.5; var g := 7.0 + p.kick * 260.0 + clampf(Vector2(p.velocity.x, p.velocity.z).length() * 0.18, 0, 5)
	for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		draw_line(c + d * (g - 1), c + d * (g + 9), Color(Kit.INK, 0.7), 5.0); draw_line(c + d * g, c + d * (g + 8), Color.WHITE, 2.5)
	draw_circle(c, 2.6, Color(Kit.INK, 0.7)); draw_circle(c, 1.7, Color.WHITE)
	if hit_t < 0.16:
		var k := 1.0 - hit_t / 0.16; var col := Kit.SUN if hit_crit else Color.WHITE; var r := 9.0 + k * (8.0 if hit_crit else 4.0)
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]: draw_line(c + d * r * 0.72, c + d * (r * 0.72 + 7), Color(col, k), 3.0)
	for i in 2:       # recharge arcs hug the crosshair
		var pw: Power = Game.powers[i]
		if pw.wait_rech > 0.05:
			var f := 1.0 - pw.wait_rech / pw.rech_total; var a0 := PI * 0.5 if i == 0 else -PI * 0.5
			draw_arc(c, 30, a0 + 0.3, a0 + 0.3 + (PI - 0.6) * f, 18, Color(Kit.ICE, 0.75), 3.0, true)

func _power(i: int, o: Vector2, pw: Power) -> void:
	Kit.slab(self, Rect2(o, Vector2(364, 54)), Color(Kit.INK, 0.72), 8.0)
	var hot := pw.wait_cast > 0.0 and Game.player.fire_t < 0.2
	Kit.box(self, Rect2(o + Vector2(12, 8), Vector2(26, 38)), Color(1, 1, 1, 0.08), Color(1, 1, 1, 0.5), 2, 11)
	draw_rect(Rect2(o + Vector2(15 if i == 0 else 26, 11), Vector2(9, 13)), Kit.HOT if hot else Color(1, 1, 1, 0.75))
	var n := 0
	for s in pw.slots:
		if s == "" or n >= 11: continue
		var r := Rect2(o + Vector2(48 + n * 27, 7), Vector2(25, 25))
		draw_rect(r, Color(Mods.TYPE_COLOR[Mods.get_mod(s).type].darkened(0.6), 0.9)); draw_texture_rect(Icons.tex(s), r.grow(-2), false); n += 1
	if n == 0: Kit.text(self, o + Vector2(52, 26), "Empty. Press E", 16, Kit.DIM)
	var b := Rect2(o + Vector2(48, 38), Vector2(296, 8))
	Kit.bar(self, b, pw.mana / pw.pot.mana, Color("4d9dff") if pw.wait_rech <= 0.0 else Color(0.35, 0.45, 0.65), 3.0)
	if pw.wait_rech > 0.03: Kit.slab(self, Rect2(b.position + Vector2(0, 11), Vector2(296 * (1.0 - pw.wait_rech / pw.rech_total), 3)), Kit.SUN, 1.0)

func _radar(c: Vector2, r: float, p: Player) -> void:
	var pts := PackedVector2Array(); var uv := PackedVector2Array(); var mp := p.global_position; const Z := 0.62     # px per metre
	for k in 40:
		var d := Vector2.from_angle(k * TAU / 40); pts.append(c + d * r); uv.append((Vector2(mp.x, mp.z) + d * r / Z + Vector2(1024, 1024)) / 2048.0)
	draw_circle(c, r + 5, Color(Kit.INK, 0.85)); draw_colored_polygon(pts, Color(0.85, 0.85, 0.9), uv, map_tex)
	var dot := func(w: Vector3, col: Color, s: float, clampit := false) -> void:
		var d := Vector2(w.x - mp.x, w.z - mp.z) * Z
		if d.length() > r - 4:
			if not clampit: return
			d = d.normalized() * (r - 4)
		draw_circle(c + d, s + 1.5, Color(Kit.INK, 0.8)); draw_circle(c + d, s, col)
	for id in Game.poi.nodes:
		var d: Dictionary = Game.poi.nodes[id].d
		match d.t:
			"station": if Game.stations.has(str(id)): dot.call(d.p, Color("5cf2ff"), 4.0)
			"beacon": dot.call(d.p, Kit.SUN if Game.bosses_down.has(d.boss) else Color("ff3048"), 5.0, not Game.bosses_down.has(d.boss) and d.p.distance_to(mp) < 420.0)
			"chest": if not Game.poi.opened.has(id) and d.p.distance_to(mp) < 75.0: dot.call(d.p, Color("ffe07a"), 2.5)
	for id in Game.poi.stock: dot.call(Game.poi.stock[id].d.p, Color("ff8ac0"), 4.0)
	for e in Enemies.I.units: if not e.is_dummy(): dot.call(e.global_position, Color("ff5a5f") if e.elite < 0 else Color("ffb02e"), 2.8 if not e.boss else 6.0)
	for q in Game.puppets.values(): dot.call(q.global_position, Game.HERO_COLORS[q.color % 8], 4.5, true)
	var f := Vector2.UP.rotated(-p.yaw); var s := f.orthogonal()
	draw_colored_polygon(PackedVector2Array([c + f * 11, c - f * 7 + s * 7, c - f * 3, c - f * 7 - s * 7]), Color.WHITE)

func _compass(S: Vector2, p: Player) -> void:
	var w := 520.0; var c := Vector2(S.x * 0.5, 36)
	Kit.slab(self, Rect2(c.x - w * 0.5, c.y - 15, w, 30), Color(Kit.INK, 0.55), 8.0)
	var put := func(ang: float, t: String, col: Color, sz: int, icon := "") -> void:
		var d := wrapf(ang + p.yaw, -PI, PI)
		if absf(d) > 1.15: return
		var x := c.x + d / 1.15 * w * 0.48; var a := smoothstep(1.15, 0.8, absf(d))
		if icon == "tri": draw_colored_polygon(PackedVector2Array([Vector2(x, c.y + 9), Vector2(x - 8, c.y - 6), Vector2(x + 8, c.y - 6)]), Color(col, a)); Kit.text(self, Vector2(x, c.y + 32), t, 13, Color(col, a), "bold", 1, -1, 4)
		else: Kit.text(self, Vector2(x, c.y + 6), t, sz, Color(col, a), "bold", 1)
	for q in [[0.0, "N"], [PI / 2, "E"], [PI, "S"], [-PI / 2, "W"]]: put.call(q[0], q[1], Color.WHITE, 18)
	for k in 12: if k % 3: put.call(k * PI / 6, "|", Color(1, 1, 1, 0.35), 11)
	for a in Geo.ARENAS:
		if Game.bosses_down.has(a.boss) or (a.boss == "algorithm" and Game.tier() < 5): continue
		var d: Vector2 = a.p - Vector2(p.global_position.x, p.global_position.z); put.call(atan2(d.x, -d.y), "%dm" % int(d.length()), Color("ff5a6e"), 13, "tri")
	for q in Game.puppets.values():
		var d := Vector2(q.global_position.x - p.global_position.x, q.global_position.z - p.global_position.z); put.call(atan2(d.x, -d.y), q.pname, Game.HERO_COLORS[q.color % 8], 13, "tri")

func _party(p: Player) -> void:
	var y := 40.0
	for q in Game.puppets.values():
		Kit.text(self, Vector2(38, y), q.pname, 16, Game.HERO_COLORS[q.color % 8], "bold", 0, -1, 4)
		Kit.bar(self, Rect2(38, y + 7, 150, 7), 0.0 if q.down else q.hp / maxf(q.max_hp, 1), Color("4ade80"), 3.0); y += 40

func _boss_bar(S: Vector2) -> void:
	var b := Game.boss; var w := 720.0; var o := Vector2(S.x * 0.5 - w * 0.5, 62)
	Kit.text(self, Vector2(S.x * 0.5, o.y - 8), Geo.BOSS_NAME[b.type], 26, Color.WHITE, "head", 1, -1, 7)
	Kit.bar(self, Rect2(o, Vector2(w, 18)), boss_lag, Color(1, 1, 1, 0.6)); Kit.slab(self, Rect2(o, Vector2(w * b.hpf, 18)), Color("ff2f55") if b.phase == 1 else Color("ff7a1f"), 6.0)
	draw_line(o + Vector2(w * 0.55 + 3, 0), o + Vector2(w * 0.55 - 3, 18), Color(Kit.INK, 0.9), 3.0)

func _toasts(S: Vector2) -> void:
	var y := S.y - 200.0
	for i in range(toasts.size() - 1, -1, -1):
		var t: Dictionary = toasts[i]; var a := smoothstep(0.0, 0.12, t.t) * smoothstep(4.2, 3.6, t.t); var x := 38.0 - (1.0 - smoothstep(0.0, 0.18, t.t)) * 60.0
		var w := Kit.width(t.s, 18, "bold") + (62 if t.i != "" else 34)
		Kit.slab(self, Rect2(x, y - 24, w, 34), Color(Kit.INK, 0.78 * a), 8.0); Kit.slab(self, Rect2(x, y - 24, 5, 34), Color(t.c, a), 8.0)
		if t.i != "": draw_texture_rect(Icons.tex(t.i), Rect2(x + 14, y - 21, 28, 28), false, Color(1, 1, 1, a))
		Kit.text(self, Vector2(x + (50 if t.i != "" else 20), y), t.s, 18, Color(t.c.lightened(0.3), a), "bold"); y -= 40

func _world_marks(cam: Camera3D, S: Vector2) -> void:
	for e in Enemies.I.units:
		if e.boss or e.dead or (e.shown <= 0.0 and e.elite < 0): continue
		var w: Vector3 = e.global_position + Vector3.UP * (e.half * 2.0 + 0.7); var d := cam.global_position.distance_to(w)
		if d > 75.0 or cam.is_position_behind(w): continue
		var q := cam.unproject_position(w); var bw := clampf(900.0 / d, 34, 78) * (1.35 if e.elite >= 0 else 1.0)
		if q.x < -80.0 or q.y < -80.0 or q.x > S.x + 80.0 or q.y > S.y + 80.0: continue
		if e.shown > 0.0:
			Kit.bar(self, Rect2(q - Vector2(bw * 0.5, 0), Vector2(bw, 6)), e.hpf, Color("ff4058") if e.elite < 0 else EnemyDB.ELITE[e.elite].c, 2.0)
		if e.elite >= 0 and d < 48.0: Kit.text(self, q - Vector2(0, 7), e.title(), 14, EnemyDB.ELITE[e.elite].c.lightened(0.3), "bold", 1, -1, 4)
	for q in Game.puppets.values():
		var w: Vector3 = q.global_position + Vector3.UP * 2.4
		if cam.is_position_behind(w): continue
		var s := cam.unproject_position(w); Kit.text(self, s, q.pname + (" (down)" if q.down else ""), 16, Game.HERO_COLORS[q.color % 8], "bold", 1, -1, 5)
	for n in Fx.I.numbers:
		if cam.is_position_behind(n.p): continue
		var t: float = n.t / n.life; var q := cam.unproject_position(n.p) + Vector2(n.dx * t, -46.0 * (1.0 - pow(1.0 - t, 3.0)) + 18.0 * t * t)
		var pop := 1.0 + 0.7 * pow(1.0 - minf(t * 5.0, 1.0), 2.0)
		Kit.text(self, q, n.s, int((30 if n.big else 20) * pop), Color(n.c, smoothstep(1.0, 0.6, t)), "bold", 1, -1, 6)
