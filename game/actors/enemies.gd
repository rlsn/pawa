class_name Enemies
extends Node3D
## Spawning, replication, the encounter director and kill rewards.

static var I: Enemies
var units: Array = []            # real monsters
var list: Array = []             # everything that can be hit (units plus boss segments)
var by_id := {}
var next_id := 1
var rng := RandomNumberGenerator.new()
var snap_t := 0.0
var dir_t := 2.0
var camps: Array = []
var boss: Boss = null
var frame := 0
var prof := 0                    # microseconds spent thinking, for the stress test
var paused := false              # tests can hold the director

func _init() -> void: I = self

func _ready() -> void:
	rng.randomize()
	for p in World.I.data.poi:
		if p.t == "camp": camps.append({"p": p.p, "b": p.b, "id": p.id, "cd": 0.0, "live": false})
	Net.on("espawn", _on_spawn); Net.on("esnap", _on_snap); Net.on("ehit", _on_hit); Net.on("edie", _on_die); Net.on("egone", _on_gone)
	Net.on("wind", func(_f, a): var e = by_id.get(a[0]); if e: e.rig_wind(a[1]))
	Net.on("ecast", _on_cast)
	Net.on("tele", func(_f, a): var e = by_id.get(a[0]); if e: Combat.I.telegraph(a[1], a[2], a[3], a[4] * e.dm, a[5], _ctx(e)))
	Net.on("line", func(_f, a): var e = by_id.get(a[0]); if e: Combat.I.line(a[1], a[2], a[3], a[4], a[5], a[6] * e.dm, a[7], _ctx(e)))
	Net.on("ring", func(_f, a): var e = by_id.get(a[0]); if e: Combat.I.ring(a[1], a[2], a[3], a[4] * e.dm, a[5], _ctx(e)))
	Net.on("ezone", func(_f, a): var e = by_id.get(a[0]); if e: Combat.I.add_zone(a[1], a[2], a[3], a[4], a[5] * e.dm, 0, _ctx(e)))
	Net.on("bact", func(_f, a): var e = by_id.get(a[0]); if e and e.boss: e.on_act(a[1], a[2]))
	Net.on("espl", func(_f, a): var e = by_id.get(a[0]); if e: Combat.I.explode(a[1], a[2], a[3] * e.dm, a[4], _ctx(e), 14.0, Color("ff5a4a")))

func _ctx(e: Enemy, sd := 0) -> Dictionary: return Combat.I.hostile_ctx(e, e.dm, 0.75, sd)

# ------------------------------------------------------------------ spawning
func spawn(type: String, p: Vector3, level: float, elite := -1, deck := []) -> Enemy:
	## Host only.
	if deck.is_empty() and not type.begins_with("boss:"): deck = EnemyDB.build_deck(rng, type, level, elite)
	next_id = next_id % 60000 + 1
	while by_id.has(next_id): next_id += 1
	Net.cast_all("espawn", [next_id, type, p, level, elite, deck, 1.0])
	return by_id[next_id]

func _on_spawn(_from: int, a: Array) -> void:
	if by_id.has(a[0]): return
	var e: Enemy
	if a[1].begins_with("boss:"):
		e = Boss.make(a[1].substr(5)); add_child(e); boss = e
		e.setup(a[0], a[1].substr(5), a[2], a[3], -1, [])
		Game.boss_started(e)
	else:
		e = Enemy.new(); add_child(e); e.setup(a[0], a[1], a[2], a[3], a[4], a[5])
	by_id[a[0]] = e; units.append(e); list.append(e)
	e.hpf = a[6]; e.hp = e.maxhp * a[6]
	next_id = maxi(next_id, a[0])

func sync_to(id: int) -> void:
	for e in units: Net.send_to(id, "espawn", [e.eid, ("boss:" if e.boss else "") + e.type, e.position, e.level, e.elite, e.deck, e.hpf])

func _on_hit(from: int, a: Array) -> void:
	if not Net.is_host: return
	for h in a[0]:
		var e: Enemy = by_id.get(h[0])
		if e:
			e.take(minf(h[1], 1e6), h[2], h[3], from)
			e.shown = 4.0

func _on_cast(_from: int, a: Array) -> void:
	var e: Enemy = by_id.get(a[0])
	if e == null: return
	e.rig_fire()
	Combat.I.cast(_ctx(e, a[4]), a[1], a[2], a[3])
	Sfx.at("ecast", a[2], -9.0)

func kill(e: Enemy, by: int) -> void:
	if e.dead or e.is_dummy(): return
	e.dead = true
	var items := []
	var n := 1 + (1 if rng.randf() < 0.30 else 0) + (1 if rng.randf() < 0.10 else 0)
	if e.elite >= 0: n = 2 + (1 if rng.randf() < 0.5 else 0)
	var own := []
	for m in e.deck:
		if not Mods.get_mod(m).get("hidden", false) and not m in own: own.append(m)
	own.shuffle()
	for i in n: items.append("m:" + (own[i] if i < own.size() and rng.randf() < 0.75 else Mods.roll(rng, e.level * 0.8 + (1.0 if e.elite >= 0 else 0.0))))
	if rng.randf() < (0.30 if e.elite >= 0 else 0.035): items.append(Game.pack_pot(Mods.roll_potential(rng, e.level * 0.8 + (1.0 if e.elite >= 0 else 0.0))))
	if rng.randf() < 0.10: items.append("potion")
	var gold := 0
	if not e.boss: gold = int(e.def.gold * (1.0 + 0.3 * e.level) * (3.0 if e.elite >= 0 else 1.0) * rng.randf_range(0.8, 1.3))
	else:
		items = []; gold = 180 + 60 * Game.tier()
		for i in 5: items.append("m:" + Mods.roll(rng, 4.0 + Game.tier()))
		items.append(Game.pack_pot(Mods.roll_potential(rng, 4.0 + Game.tier()))); items.append("heart")
	if e.def.get("split", false) and e.rig.k > 0.7 and e.level >= 0:
		for i in 2:
			var s := spawn("slime", e.position + Vector3(randf_range(-1, 1), 0.5, randf_range(-1, 1)), -1.6, -1, ["spit"]); s.vel = Vector3(randf_range(-6, 6), 8, randf_range(-6, 6)); s.grounded = false
	Net.cast_all("edie", [e.eid, by, gold, items, e.center()])

func _on_die(_from: int, a: Array) -> void:
	var e: Enemy = by_id.get(a[0])
	if e == null: return
	var c: Color = e.rig.glow
	Fx.debris(a[4], Color(e.def.rig[1]) if e.def.has("rig") else c, 22 if not e.boss else 90, 9.0)
	Fx.sparks(a[4], c, 14, 11.0); Fx.shell(a[4], e.rad * 3.0, c, 0.35)
	Fx.smoke(a[4], Color(0.3, 0.28, 0.33), 5, e.rad * 1.3)
	Sfx.at("die", a[4], -4.0)
	Game.spawn_drop(a[4], a[2], a[3])
	Game.on_kill(e, a[1])
	_remove(e)

func _on_gone(_from: int, a: Array) -> void:
	var e: Enemy = by_id.get(a[0])
	if e:
		if e.boss: Game.boss_fled(e)
		_remove(e)

func despawn(e: Enemy) -> void: Net.cast_all("egone", [e.eid])

func _remove(e: Enemy) -> void:
	e.dead = true
	by_id.erase(e.eid); units.erase(e)
	list = list.filter(func(q): return q.eid != e.eid)
	if e == boss: boss = null
	e.queue_free()

func clear() -> void:
	for e in units.duplicate(): _remove(e)

# ------------------------------------------------------------------ replication
func _physics_process(dt: float) -> void:
	if not Net.is_host or World.I.env == null: return
	frame += 1
	var _t0 := Time.get_ticks_usec()
	for e: Enemy in units.duplicate():
		if e.dead: continue
		if e.target == null and not e.boss:       # nobody to fight: think at 15 Hz
			if (frame + e.eid) % 4 == 0: e.host_tick(dt * 4.0)
		else: e.host_tick(dt)
	prof += Time.get_ticks_usec() - _t0
	snap_t -= dt
	if snap_t <= 0.0:
		snap_t = 0.1
		if Net.online and not Net.peers.is_empty() and not units.is_empty(): Net.send_all("esnap", [_pack()])
	dir_t -= dt
	if dir_t <= 0.0 and not paused:
		dir_t = 1.6; _director()

func _pack() -> PackedByteArray:
	var b := PackedByteArray(); b.resize(units.size() * 19)
	var o := 0
	for e in units:
		b.encode_u16(o, e.eid); b.encode_float(o + 2, e.position.x); b.encode_float(o + 6, e.position.y); b.encode_float(o + 10, e.position.z)
		b.encode_u8(o + 14, int(fposmod(e.yaw, TAU) / TAU * 255.0)); b.encode_u8(o + 15, e.st | (64 if e.frozen else 0) | (128 if e.grounded else 0)); b.encode_u16(o + 16, int(e.hpf * 65535.0)); b.encode_u8(o + 18, 1 if e.winding else 0)
		o += 19
	return b

func _on_snap(_from: int, a: Array) -> void:
	if Net.is_host: return
	var b: PackedByteArray = a[0]
	var seen := {}
	for o in range(0, b.size() - 18, 19):
		var id := b.decode_u16(o); seen[id] = true
		var e: Enemy = by_id.get(id)
		if e == null: continue
		e.net_pos = Vector3(b.decode_float(o + 2), b.decode_float(o + 6), b.decode_float(o + 10)); e.net_yaw = b.decode_u8(o + 14) / 255.0 * TAU
		if e.position.distance_to(e.net_pos) > 20.0: e.position = e.net_pos
		var s := b.decode_u8(o + 15); e.st = s & 63; e.frozen = s & 64 != 0; e.grounded = s & 128 != 0
		var h := b.decode_u16(o + 16) / 65535.0
		if h < e.hpf - 0.002: e.shown = 4.0
		e.hpf = h; e.hp = h * e.maxhp; e.winding = b.decode_u8(o + 18) == 1

# ------------------------------------------------------------------ director
func level_at(p: Vector3) -> float:
	return Geo.BIOME_TIER[World.I.biome(p.x, p.z)] + Game.tier() * 0.85 + clampf(Vector2(p.x, p.z).distance_to(Geo.TOWNS[0].p) / 700.0, 0.0, 1.0) * 0.5

func in_town(p: Vector3) -> bool:
	for t in Geo.TOWNS: if Vector2(p.x, p.z).distance_to(t.p) < t.r + (18.0 if t.b == 0 else 2.0): return true
	return false

func _spot(around: Vector3, r0: float, r1: float) -> Vector3:
	for _i in 14:
		var a := rng.randf() * TAU; var d := rng.randf_range(r0, r1)
		var x := around.x + cos(a) * d; var z := around.z + sin(a) * d
		var h := World.I.height(x, z)
		if h < 0.4 or World.I.blocked(x, z) or in_town(Vector3(x, h, z)): continue
		if absf(h - around.y) > 45.0: continue
		return Vector3(x, h, z)
	return Vector3.INF

func _director() -> void:
	var pl := Game.players()
	for e in units.duplicate():
		if e.boss or e.is_dummy(): continue
		var near := 9999.0
		for p in pl: near = minf(near, p.global_position.distance_to(e.global_position))
		if near > 175.0 or e.position.y < -20.0: despawn(e)
	if boss: return
	for p in pl:
		if p.down: continue
		var pos: Vector3 = p.global_position
		var cnt := 0
		for e in units: if not e.is_dummy() and e.global_position.distance_to(pos) < 110.0: cnt += 1
		var lv := level_at(pos)
		var cap := int(7 + lv * 1.1 + World.I.night * 3.0)
		if units.size() > 70: return
		if cnt < cap and not in_town(pos) and rng.randf() < 0.55:
			var s := _spot(pos, 34.0, 68.0)
			if s != Vector3.INF:
				var b := World.I.biome(s.x, s.z)
				var t := EnemyDB.pick(rng, b)
				var n := mini(1 + rng.randi() % 3, cap - cnt)
				if EnemyDB.E[t].ai in ["tank", "turret"]: n = 1
				for i in n:
					var q := s + Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-4, 4)); q.y = World.I.height(q.x, q.z)
					if World.I.blocked(q.x, q.z) or q.y < 0.2: continue
					if EnemyDB.E[t].ai == "fly": q.y += 8.0
					spawn(t, q, lv, rng.randi() % 4 if lv > 0.5 and rng.randf() < 0.05 + 0.018 * lv else -1)
	for c in camps:
		c.cd -= 1.6
		var d := 9999.0
		for p in pl: d = minf(d, p.global_position.distance_to(c.p))
		if d < 85.0 and c.cd <= 0.0 and not c.live:
			c.live = true; c.cd = 420.0
			var lv := level_at(c.p) + 0.4
			for i in 4 + int(lv * 0.5) + pl.size() - 1:
				var q: Vector3 = c.p + Vector3(rng.randf_range(-8, 8), 0, rng.randf_range(-8, 8)); q.y = World.I.height(q.x, q.z)
				var t := EnemyDB.pick(rng, c.b)
				if EnemyDB.E[t].ai == "fly": q.y += 5.0
				spawn(t, q, lv, rng.randi() % 4 if i == 0 else -1)
		elif d > 200.0: c.live = false
