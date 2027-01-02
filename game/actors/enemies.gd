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
	rng.randomize(); settle()
	Net.on("ledger", _ledger)
	Net.on("eask", func(f, a): if Net.is_host: for i in a[0]: if by_id.has(i): _send(f, by_id[i]))
	Net.on("escale", func(_f, a): var e = by_id.get(a[0]); if e: e.rescale(a[1], a[2] if a.size() > 2 else 0.0))
	Net.on("espawn", _on_spawn); Net.on("esnap", _on_snap); Net.on("ehit", _on_hit); Net.on("edie", _on_die); Net.on("egone", _on_gone)
	Net.on("wind", func(_f, a): var e = by_id.get(a[0]); if e: e.rig_wind(a[1]))
	Net.on("ecast", _on_cast)
	Net.on("espray", _on_spray)
	Net.on("eblink", func(_f, a): var e = by_id.get(a[0]); if e: e.blinked(a[1]))
	Net.on("emend", func(_f, a): var e = by_id.get(a[0]); var o = by_id.get(a[1]); if e and o: Fx.beam(e.center(), o.center(), Color("6dff94"), 0.22, 0.3); Fx.shell(o.center(), o.rad * 1.8, Color("6dff94"), 0.3); o.shown = 2.0)
	Net.on("espeak", func(_f, a): var e = by_id.get(a[0]); if e: Fx.number(e.center() + Vector3.UP * (e.half + 0.8), 0, Weather.K.backup.c, true, Loc.t(a[1])))
	Net.on("camp", func(_f, a): apply_camps([a]); if Game.player and Game.player.global_position.distance_to(camps[a[0]].p) < 95.0: Game.toast(Loc.t("Camp cleared. It will be quiet here for a while."), Color("8dffb0"), "", Loc.t("Its chest is free for you now") if Game.poi.guards(camps[a[0]].id) else ""); Sfx.play("pickup_rare", -2.0))
	Net.on("tele", func(_f, a): var e = by_id.get(a[0]); if e: if a[4] > 0.0: Combat.I.telegraph(a[1], a[2], a[3], a[4] * e.bites(), a[5], _ctx(e) if a.size() < 7 else _ctx(e).merged({"by": [a[6], ""]}, true)) else: Combat.I._tele_visual(a[1], a[2], a[3], Color("ff3048")))
	Net.on("line", func(_f, a): var e = by_id.get(a[0]); if e: Combat.I.line(a[1], a[2], a[3], a[4], a[5], a[6] * e.bites(), a[7], _ctx(e), a.size() > 8 and a[8]))
	Net.on("ring", func(_f, a): var e = by_id.get(a[0]); if e: Combat.I.ring(a[1], a[2], a[3], a[4] * e.bites(), a[5], _ctx(e)))
	Net.on("thump", func(_f, a): var e = by_id.get(a[0]); if e: Fx.debris(e.global_position, Color("8a7a66"), 6, 6.0); Fx.shell(e.global_position + Vector3.UP * 0.2, e.rad * 2.0 + 0.6, Color("e8dcc8"), 0.3, true); Sfx.at("thud", e.global_position, -4.0, 0.9))
	Net.on("ezone", func(_f, a): var e = by_id.get(a[0]); if e: Combat.I.add_zone(a[1], a[2], a[3], a[4], a[5] * e.bites(), 0, _ctx(e)))
	Net.on("bact", func(_f, a): var e = by_id.get(a[0]); if e and e.boss: e.on_act(a[1], a[2]))
	Net.on("espl", func(_f, a): var e = by_id.get(a[0]); if e: Combat.I.explode(a[1], a[2], a[3] * e.bites(), a[4], _ctx(e), 14.0, Color("ff5a4a")))

func settle() -> void:
	## Finds the camps of the map that is there now, and room for the dummies in its towns.
	camps = []; roamed = []; shelters.clear(); stands = Extras.stands(World.I.data)
	for p in World.I.data.poi:
		if p.t == "camp": camps.append({"p": p.p, "b": p.b, "id": p.id, "live": false, "left": 0, "until": 0, "fell": 0})
	for q in Camps.more(camps): camps.append(q.merged({"live": false, "left": 0, "until": 0, "fell": 0}))

func _ctx(e: Enemy, sd := 0) -> Dictionary: var c := Combat.I.hostile_ctx(e, e.bites(), 0.75, sd); c.spread = Weather.I.at(e.global_position).get("spread", 0.0); return c

# ------------------------------------------------------------------ camps
const CAMP_REST := 900          # seconds a cleared camp stays empty
const BOSS_REST_MS := 300_000
const LOOT_RADIUS := 26.0
var shelters := []              # [centre, radius, expiry in local ticks], independent of camp prizes and respawn

func after_boss(b: Boss, loot: Vector3) -> void:
	# Cover the fight, the actual drop (it can be moved ashore), and the camp shown on the map.
	var until := Time.get_ticks_msec() + BOSS_REST_MS
	var radius := b.arena_r + 8.0
	shelters.append([b.arena, radius, until])
	if b.arena.distance_to(loot) + LOOT_RADIUS > radius:
		shelters.append([loot, LOOT_RADIUS, until])
	var id = hot_camps().find_key(b.type)
	for c in camps:
		if c.id == id:
			shelters.append([c.p, LOOT_RADIUS, until])
			break

func sheltered(p: Vector3) -> bool:
	for s in shelters:
		var at: Vector3 = s[0]
		var dx := p.x - at.x; var dz := p.z - at.z
		if dx * dx + dz * dz <= s[1] * s[1] and Geo.together(p, at) and Time.get_ticks_msec() < s[2]: return true
	return false

func shelter_sync() -> Array:
	var now := Time.get_ticks_msec(); var out := []
	for s in shelters:
		if s[2] > now: out.append([s[0], s[1], s[2] - now])
	return out

func apply_shelters(saved: Array) -> void:
	var now := Time.get_ticks_msec()
	shelters.clear()
	for s in saved: shelters.append([s[0], s[1], now + s[2]])

const CAMP_R := 75.0            # nobody wanders in this close to a camp
const WANDER_REST := 600        # seconds before another group turns up where one already did
const WANDER_R := 57.0
const WANDERER := -2            # Enemy.camp of a group that belongs to no camp
const STAND := -10              # and of the training dummies in the first town after Mellow Springs, one less for each one after it
var stands: Array = []          # where they stand, by town
var roamed: Array = []          # [place, until] of the latest wandering groups, known to everyone in case the host leaves
func _free(p: Vector3) -> bool:
	var now := Time.get_ticks_msec(); roamed = roamed.filter(func(q): return q[1] > now)
	return not roamed.any(func(q): return q[0].distance_to(p) < WANDER_R) and not camps.any(func(c): return c.p.distance_to(p) < CAMP_R)
func camp_sync() -> Array:
	var out := []; var now := Time.get_ticks_msec()
	for i in camps.size(): if camps[i].until > now: out.append([i, (camps[i].until - now) / 1000])
	return out
func quiet(id: int) -> bool: return camps.any(func(c): return c.id == id and c.until > Time.get_ticks_msec())
func apply_camps(l: Array) -> void: for a in l: camps[a[0]].until = Time.get_ticks_msec() + int(a[1]) * 1000; camps[a[0]].live = false; camps[a[0]].left = 0; camps[a[0]].fell = 0

# ------------------------------------------------------------------ spawning
func spawn(type: String, p: Vector3, level: float, elite := -1, deck := [], camp := -1, spawn_biome := -1) -> Enemy:
	## Host only.
	if deck.is_empty(): deck = BossDB.bring(rng, type.substr(5), level) if type.begins_with("boss:") else EnemyDB.build_deck(rng, type, level, elite)
	if Geo.deep(p.x, p.z) and (p.y < 1.0 or type == "fake"): p.y = minf(p.y, Geo.DIVE_Y - 1.5)      # whoever lives in the sea starts in it
	next_id = next_id % 60000 + 1
	while by_id.has(next_id): next_id += 1
	var party := 0             # health follows who is here to fight it, not who is in the room
	for q in Game.players(): if q.global_position.distance_to(p) < 130.0: party += 1
	var aid := Mates.weigh(p, 130.0, type.begins_with("boss:"))
	# A camp scatters its crew up to 8 m on either axis, sometimes across a region border.
	if spawn_biome < 0: spawn_biome = camps[camp].b if camp >= 0 else World.I.biome(p.x, p.z, p.y)
	Net.cast_all("espawn", [next_id, type, p, level, elite, deck, 1.0, camp, maxi(party, 1), spawn_biome] + ([aid] if aid > 0.0 else []))
	return by_id[next_id]

func _on_spawn(_from: int, a: Array) -> void:
	var e: Enemy = by_id.get(a[0])
	if e and ("boss:" if e.boss else "") + e.type == a[1]:      # known already: this is a correction
		if not Net.is_host: e.hpf = a[6]; e.rescale(a[8], a[10] if a.size() > 10 else 0.0); e.miss = 0
		return
	if e: _remove(e)
	party_in = a[8]; aid_in = a[10] if a.size() > 10 else 0.0
	if a[1].begins_with("boss:"):
		e = Boss.make(a[1].substr(5)); add_child(e); boss = e
		e.setup(a[0], a[1].substr(5), a[2], a[3], -1, a[5])
		Game.boss_started(e)
	else:
		e = Enemy.new(); add_child(e)
		if a.size() > 9: e.spawn_biome = a[9]
		e.setup(a[0], a[1], a[2], a[3], a[4], a[5])
	by_id[a[0]] = e; units.append(e); list.append(e); Combat.I.strangers()
	e.hpf = a[6]; e.hp = e.maxhp * a[6]
	e.camp = a[7]
	if e.camp >= 0: e.post = camps[e.camp].p; if e.home.distance_to(e.post) > 14.0: e.home = e.post + Vector3.UP * (5.0 if e.flying else 0.0)      # somebody who joined during a chase
	if e.camp == WANDERER and not roamed.any(func(q): return q[0].distance_to(e.position) < 12.0): roamed.append([e.position, Time.get_ticks_msec() + WANDER_REST * 1000])
	next_id = maxi(next_id, a[0])

var aid_in := 0.0
var party_in := 1               # party size for the monster being set up

func keep_only(ids: Array) -> void:      # the host's full list: whatever is not on it died or left while we were not listening
	for e in units.duplicate(): if not e.eid in ids:
		if e.boss and Game.boss: Game.boss = null; Game.boss_changed.emit()
		_remove(e)

func sync_to(id: int) -> void: for e in units: _send(id, e)
func _send(id: int, e: Enemy) -> void: Net.send_to(id, "espawn", [e.eid, ("boss:" if e.boss else "") + e.type, e.position, e.level, e.code(), e.deck, e.hpf, e.camp, e.party, e.spawn_biome] + ([e.aid] if e.aid > 0.0 else []))

# what a new host needs beyond the monsters themselves
func state() -> Dictionary:
	var c := {}
	for i in camps.size(): if camps[i].left > 0: c[i] = [camps[i].left, camps[i].fell]
	var recent := {}
	for e in units:
		if e.boss: continue
		for id in e.last_hit:
			var age: float = World.I.gt - e.last_hit[id]
			if age <= 10.0: recent.get_or_add(e.eid, {})[id] = age
	return {"recent": recent, "camps": c, "boss": boss.state() if boss else {}, "shelters": shelter_sync()}

func apply_state(d: Dictionary) -> void:
	apply_shelters(d.get("shelters", []))
	for eid in d.get("recent", {}):
		if by_id.has(eid):
			for id in d.recent[eid]: by_id[eid].last_hit[id] = World.I.gt - d.recent[eid][id]
	for i in camps.size(): var c: Array = d.camps.get(i, [0, 0]); camps[i].left = c[0]; camps[i].fell = c[1]
	if boss and not d.boss.is_empty(): boss.saved = d.boss; boss.phase = d.boss.phase; boss.wave = d.boss.get("wave", 1 if d.boss.phase == 1 else 2); boss.arena = d.boss.arena; boss.home = boss.arena; boss.shell_t = maxf(boss.shell_t, d.boss.shell); boss.reseal(d.boss.get("seal", []))

func take_over() -> void:
	for e in units: e.vel = Vector3.ZERO; e.target = null; e.hp = e.hpf * e.maxhp
	if boss: boss.take_over()

func _on_hit(from: int, a: Array) -> void:
	if not Net.is_host or not a[0] is Array: return
	for h in a[0]:
		var e: Enemy = by_id.get(h[0])
		if e:
			if e.boss: e.struck(h[1], int(h[4]) if h.size() > 4 else 0)
			var nap := e.sleep_t; e.take(minf(h[1], 1e300), h[2], h[3], from); Team.touched(e, h[2], {"src": Game.puppets.get(from)})
			if h.size() > 4 and int(h[4]) & 2: e.freeze()
			if h.size() > 4 and int(h[4]) & 32: e.hex()
			if h.size() > 4 and int(h[4]) & 16: e.stagger()
			if h.size() > 5 and h[5] is Dictionary: e.sleep_t = nap if h[5].has("asleep") else e.sleep_t; e.afflict(h[5], from)      # whoever is put to sleep twice does not wake up from it
			e.shown = 4.0

func _on_cast(_from: int, a: Array) -> void:
	var e: Enemy = by_id.get(a[0])
	if e == null: return
	e.rig_fire()
	var c := _ctx(e, a[4])
	if a.size() > 5: c.dm *= a[5]
	if a.size() == 6: c["copy"] = maxi(Sigs._shots(a[1]), 1)      # somebody's own build. With one more it is the boss's own, only softer
	Combat.I.cast(c, a[1], a[2], a[3])
	Sfx.at("ecast", a[2], -9.0)

func _on_spray(_from: int, a: Array) -> void:
	## One volley of a bullet hell, see Barrage.
	var e: Enemy = by_id.get(a[0]); if e == null: return
	if e.boss: e.rig.atk = maxf(e.rig.atk, 0.5)
	else: e.rig_fire()
	Barrage.of(e, a[1]); if a[1].get("wait", 0.0) <= 0.0: Sfx.at("ecast", a[1].at, -13.0)

var books := {}                 # host's working copies. Each player carries their own through saves and host changes.
func report_loot() -> void:
	books.clear()
	if not Net.is_host: Net.to_host("ledger", [Game.dry, Game.sigs.keys()])

func _ledger(from: int, a: Array) -> void:
	if not Net.is_host or books.has(from) or a.size() != 2 or not a[0] is float or not is_finite(a[0]) or not a[1] is Array: return
	var sigs := {}
	for b in BossDB.B:
		var sig: String = BossDB.B[b].sig
		if sig in a[1]: sigs[sig] = true
	books[from] = {"dry": clampf(a[0], 0.0, 999.0), "sigs": sigs}

func participants(e: Enemy) -> Array:
	var ids := []
	for p in Game.players():
		if p.pid < 1: continue
		if e.boss:
			if e.credit.get(p.pid, 0.0) > 0.0: ids.append(p.pid)
		elif World.I.gt - e.last_hit.get(p.pid, -INF) <= 10.0 or not p.down and p.global_position.distance_to(e.global_position) <= 40.0:
			ids.append(p.pid)
	ids.sort()
	return ids

const AFAR := 0.5             # of the coins, for everybody in the room who had no part in it. Nothing else, and nothing of a boss
func _others(ids: Array) -> Array: return [] if ids.is_empty() else Game.players().map(func(p): return p.pid).filter(func(id): return not id in ids and (id == Net.my_id or books.has(id)))

func _roll(e: Enemy, id: int, wx: Dictionary, near := true) -> Dictionary:
	var book: Dictionary = {"dry": Game.dry, "sigs": Game.sigs} if id == Net.my_id else books[id]
	var got: Dictionary
	if e.boss:
		if e.type == Geo.DAIS.boss: got = Loot.lady(rng, Floors.pay(Geo.DAIS.b))
		elif Geo.GUEST.has(e.type): got = (e as Persona).spoils(rng, Floors.worth(Geo.boss_level(e.type)), Geo.arena(e.type).b)
		else:
			var sig: String = BossDB.B[e.type].sig
			var won: bool = not book.sigs.has(sig) and rng.randf() < Loot.sig_chance
			got = Loot.boss(rng, e.type, Floors.pay(Geo.arena(e.type).b), won, Geo.arena(e.type).b)
			if won: book.sigs[sig] = true; got.sig = sig
		got.gold = Loot.whole(rng, got.gold * wx.get("gold", 1.0))
	else:
		var s := Loot.share(e.party)
		got = Loot.enemy(rng, e.def, e.level, e.code(), e.deck, book.dry, s, World.I.biome(e.position.x, e.position.z, e.position.y))
		if near: book.dry = got.dry
		var pay: float = got.gold * wx.get("gold", 1.0) * EnemyDB.heft("gold", e.type, e.level, e.home) * (2.0 if e.restored else 1.0)
		pay *= Floors.gold() * (1.5 if e.elite >= 0 and Floors.on("elite") else 1.0)
		got.gold = Loot.whole(rng, maxf(pay, Loot.LEAST) * s * (1.0 if near else AFAR)); if not near: return {"gold": got.gold}
	return got

func kill(e: Enemy, by: int) -> void:
	if e.dead or e.is_dummy(): return
	e.dead = true
	var wx := Weather.I.at(e.global_position); var rolls := {}; var ids := participants(e)
	if not Game.practice and not e.bare:
		for id in ids: if id == Net.my_id or books.has(id): rolls[id] = _roll(e, id, wx)
		if not e.boss: for id in _others(ids): rolls[id] = _roll(e, id, wx, false)
	if wx.has("restore") and not e.boss and not e.restored and e.def.ai != "bomb" and randf() < wx.restore: _restore(e)
	if e.def.get("split", false) and e.own_rig().k > 0.7 and e.level >= 0 and units.size() < 90:
		for i in 2:
			var s := spawn(e.type, e.position + Vector3(randf_range(-1, 1), 0.5, randf_range(-1, 1)), -1.6 - (e.level if Floors.endless() or Floors.plus > 0 else 0.0), -1, ["spit"], -1, e.spawn_biome); s.vel = Vector3(randf_range(-6, 6), 8, randf_range(-6, 6)); s.grounded = false; s.provoked = e.provoked; s.home = e.home; s.post = e.post; s.bare = e.bare
	if "parting" in e.tricks: Tricks.part(e)
	if e.def.has("burst"): var b: Array = e.def.burst; Net.cast_all("tele", [e.eid, Combat.I._under(e.position) + Vector3.UP * 0.1 if Geo.where(e.position) == 0 else Combat.I._floor(e.position) if e.flying else e.position + Vector3.UP * 0.1, b[0], 0.75, float(b[1]), b[2]])
	for id in Net.peers.keys() + [Net.my_id]:
		var got: Dictionary = rolls.get(id, {})
		Net.send_to(id, "edie", [e.eid, by, got.get("gold", 0), got.get("items", []), e.center(), Game.loot_id(), ids if e.boss else [], got.get("dry"), got.get("sig"), e.shares.get(id)])
	if e.camp >= 0:
		var c: Dictionary = camps[e.camp]; c.left -= 1; if e.elite >= 0: c.fell += 1
		if c.left <= 0 and c.live: Net.cast_all("camp", [e.camp, CAMP_REST]); if not Game.practice: _camp_prize(c, ids)

func _restore(e: Enemy) -> void:
	## Automatic Backup: it comes back once, as it was a moment ago.
	var q := e.position; var t := e.type; var lv := e.level; var el := e.code(); var dk := e.deck; var w := epoch; var mad := e.provoked; var from := e.home; var post := e.post; var bare := e.bare; var b := e.spawn_biome
	get_tree().create_timer(1.6).timeout.connect(func():
		if not Net.is_host or not Game.playing or epoch != w or units.size() > 70: return
		var o := spawn(t, q, lv, el, dk, -1, b); o.restored = true; o.bare = bare; o.hp *= 0.6; o.provoked = mad; o.home = from; o.post = post; Net.cast_all("eblink", [o.eid, q]); Net.cast_all("espeak", [o.eid, "RESTORED"]))

func _on_die(_from: int, a: Array) -> void:
	if a.size() > 7 and a[7] != null: Game.dry = a[7]
	if a.size() > 8 and a[8] != null: Game.sigs[a[8]] = true
	var e: Enemy = by_id.get(a[0])
	if e == null: return
	var c: Color = e.rig.glow
	Daily.falls(e); var flew := Feel.I.fell(e); if e.boss: Feel.I.toppled(e)
	if Barrage.I:
		if e.boss: Barrage.I.wipe()
		elif e.elite >= 0: Barrage.I.leave(e)      # beat it and its shots are gone with it
	Fx.debris(a[4], Color(e.def.rig[1]) if e.def.has("rig") else c, (9 if flew else 22) if not e.boss else 90, 9.0)
	Fx.sparks(a[4], c, 14, 11.0); Fx.shell(a[4], e.rad * 3.0, c, 0.35)
	if not flew: Fx.smoke(a[4], Color(0.3, 0.28, 0.33), 5, e.rad * 1.3)
	Sfx.at("die", a[4], -4.0)
	var at := World.I.realms.ashore(a[4]); if e.boss and at != a[4]: at = World.I.stand(Geo.arena(e.type)) + Vector3.UP * 1.5
	if e.boss:
		e.credit = {}
		for i in a[6]: e.credit[i] = true
		if a.size() > 9 and a[9] is Array: e.my_part = a[9]
	var worth: int = a[2] * (3 if a[1] == Net.my_id and Game.has("style") and Game.player and Game.player.fx.airborne() else 1)
	if e.boss and Game.player and e.credit.has(Net.my_id) and Game.player.global_position.distance_to(at) > 90.0:      # you fought and got carried off, or died: your coins follow
		var to := Game.player.center() + Vector3.UP * 2.0
		if Net.peers.is_empty(): at = to      # and with nobody else around, so does the rest
		else:
			Game.spawn_drop(to, worth, [], -1); worth = 0
			if not a[3].is_empty(): Game.toast(Loc.t("The loot lies where the boss fell"), Color("ffd23f"))
	Game.spawn_drop(at, worth, a[3], a[5], false, true, true)
	Game.on_kill(e, a[1], at); Gags.I.fell(e, a[1])
	_remove(e)

func _on_gone(_from: int, a: Array) -> void:
	var e: Enemy = by_id.get(a[0])
	if e:
		if e.boss: Game.boss_fled(e)
		_remove(e)

func despawn(e: Enemy) -> void:
	if e.camp >= 0 and Geo.where(e.position) != Geo.where(camps[e.camp].p): camps[e.camp].live = false      # fell out of its world. It was never counted as beaten, so it will be back
	Game.poi.wandered(e.eid)
	Net.cast_all("egone", [e.eid])

func _remove(e: Enemy) -> void:
	e.dead = true
	by_id.erase(e.eid); units.erase(e)
	list = list.filter(func(q): return q.eid != e.eid)
	if e == boss: boss = null
	e.queue_free()

func reset() -> void:
	## A world nobody has been in yet.
	roamed.clear(); books.clear(); shelters.clear()
	for c in camps: c.live = false; c.left = 0; c.until = 0; c.fell = 0

var epoch := 0
func clear() -> void:
	epoch += 1; if Sigs.I: Sigs.I.clear()
	for e in units.duplicate(): _remove(e)

# ------------------------------------------------------------------ replication
var dealt := {}; var _dealt_t := 0.0      # peer id -> damage since they were last told, see Enemy._count
func _physics_process(dt: float) -> void:
	if not Net.is_host or World.I.env == null: return
	_dealt_t += dt
	if _dealt_t > 0.5:
		_dealt_t = 0.0; for by in dealt: Net.send_to(by, "dealt", [dealt[by]])
		dealt.clear()
	frame += 1
	var _t0 := Time.get_ticks_usec()
	for e: Enemy in units.duplicate():
		if e.dead: continue
		if e.target == null and not e.homeward and not e.boss:       # nobody to fight: think at 15 Hz
			if (frame + e.eid) % 4 == 0: e.host_tick(dt * 4.0)
		else: e.host_tick(dt)
	prof += Time.get_ticks_usec() - _t0
	snap_t -= dt
	if snap_t <= 0.0:
		snap_t = 0.1
		if Net.online and not Net.peers.is_empty(): Net.send_all("esnap", [_pack()])
	dir_t -= dt
	if dir_t <= 0.0 and not paused:
		dir_t = 1.6; _stand_in(); if not Floors.endless(): _director()      # world/waves.gd says who comes there
		if Floors.on("tiles"): _ceiling()

func _pack() -> PackedByteArray:
	var b := PackedByteArray(); b.resize(units.size() * 19)
	var o := 0
	for e in units:
		b.encode_u16(o, e.eid); b.encode_float(o + 2, e.position.x); b.encode_float(o + 6, e.position.y); b.encode_float(o + 10, e.position.z)
		b.encode_u8(o + 14, int(fposmod(e.yaw, TAU) / TAU * 255.0)); b.encode_u8(o + 15, e.st | (64 if e.frozen else 0) | (128 if e.grounded else 0)); b.encode_u16(o + 16, int(e.hpf * 65535.0)); b.encode_u8(o + 18, int(e.winding) | int(e.hexed) << 1 | int(e.rooted) << 2 | int(e.asleep) << 3 | int(e.aloft) << 4 | int(e.small) << 5 | int(e.quiet) << 6 | int(e.lost) << 7)
		o += 19
	return b

func _on_snap(_from: int, a: Array) -> void:
	if Net.is_host: return
	var b: PackedByteArray = a[0]
	var seen := {}; var ask := []
	if boss: boss.wave_t += 0.1
	for o in range(0, b.size() - 18, 19):
		var id := b.decode_u16(o); seen[id] = true
		var e: Enemy = by_id.get(id)
		if e == null: ask.append(id); continue
		e.miss = 0
		e.net_pos = Vector3(b.decode_float(o + 2), b.decode_float(o + 6), b.decode_float(o + 10)); e.net_yaw = b.decode_u8(o + 14) / 255.0 * TAU
		if e.position.distance_to(e.net_pos) > 20.0: e.position = e.net_pos
		var s := b.decode_u8(o + 15); e.st = s & 63; e.frozen = s & 64 != 0; e.grounded = s & 128 != 0
		var h := b.decode_u16(o + 16) / 65535.0
		if h < e.hpf - 0.002: e.shown = 4.0
		e.hpf = h; e.hp = h * e.maxhp; var w := b.decode_u8(o + 18); e.winding = w & 1 != 0; e.hexed = w & 2 != 0; e.rooted = w & 4 != 0; e.asleep = w & 8 != 0; e.aloft = w & 16 != 0; e.small = w & 32 != 0; e.quiet = w & 64 != 0; e.lost = w & 128 != 0
	# the snapshot is the full list: ask for monsters we never heard of, drop the ones that are gone
	if not ask.is_empty() and Time.get_ticks_msec() > ask_t: ask_t = Time.get_ticks_msec() + 700; Net.to_host("eask", [ask])
	for e in units.duplicate():
		if seen.has(e.eid): continue
		e.miss += 1
		if e.miss >= 3:
			if e.boss: Game.boss_fled(e)
			_remove(e)

var ask_t := 0

# ------------------------------------------------------------------ director
func level_at(p: Vector3, own := false) -> float:
	## 0 at home to about 10 in the city. Where you are counts, what you have beaten hardly does, until the region is too far behind, see Floors.raised. own: without that, for who helps a boss.
	if Floors.endless(): return Floors.level()
	var b := World.I.biome(p.x, p.z, p.y)
	return Floors.at(b, own) + Game.tier() * 0.12 + (clampf(Vector2(p.x, p.z).distance_to(Geo.TOWNS[0].p) / 300.0, 0.0, 1.0) * 0.4 if b == Geo.B.PLAINS and (own or Floors.raised(b) == Geo.LEVEL[b]) else 0.2)

func in_town(p: Vector3) -> bool:
	if Geo.where(p) > 0: return false
	for t in Geo.TOWNS: if Vector2(p.x, p.z).distance_to(t.p) < t.r + (18.0 if t.b == 0 else 2.0): return true
	return false

func _spot(around: Vector3, r0: float, r1: float) -> Vector3:
	for _i in 14:
		var a := rng.randf() * TAU; var d := rng.randf_range(r0, r1)
		var x := around.x + cos(a) * d; var z := around.z + sin(a) * d
		var h := World.I.height(x, z, around.y)
		if World.I.sea(x, z, around.y, -0.4) or World.I.blocked(x, z, around.y) or World.I.solid(x, z, around.y) or in_town(Vector3(x, h, z)): continue
		if absf(h - around.y) > 45.0: continue
		return Vector3(x, h, z)
	return Vector3.INF

func hot_camps() -> Dictionary:
	## Beating a boss changes its neighbourhood: the nearest camp becomes a harder one with a better prize. camp id -> boss type.
	var d := {}
	for p in World.I.data.poi:
		if p.t != "beacon" or not Game.bosses_down.has(p.boss): continue
		var best := 1e9; var id := -1
		for c in camps:
			if not Geo.together(c.p + Vector3.UP, p.p + Vector3.UP): continue      # not one in the caves below
			var q: float = c.p.distance_to(p.p)
			if q < best and not d.has(c.id): best = q; id = c.id
		if id >= 0: d[id] = p.boss
	return d

func tier_of(c: Dictionary, hot := hot_camps()) -> int:
	## How hard a camp is, 1 to 4. It is always the same for everybody, until a boss falls near it: then it is the hardest there is.
	if hot.has(c.id): return 4
	return mini(Floors.pack(Floors.at(World.I.biome(c.p.x, c.p.z, c.p.y), true), posmod(hash([c.id, Geo.map, "camp"]), 1000) / 1000.0) + int(Asc.on(5)) + int(Floors.on("elite")), 4)
static func crew(t: int, sd: int) -> Array:
	## [how many elites, of which tier] among the monsters of a camp: none, two or three of the first, one or two of the second, one of the third.
	return [[0, 0], [0, 0], [2 + posmod(sd, 2), 1], [1 + posmod(sd, 2), 2], [1, 3]][t]

func _camp_prize(c: Dictionary, ids: Array) -> void:
	var rolls := {}; var hot := hot_camps(); var tier := tier_of(c, hot)
	for id in ids: rolls[id] = Loot.camp(rng, level_at(c.p), hot.has(c.id), Game.tier(), tier, World.I.biome(c.p.x, c.p.z, c.p.y))
	for id in _others(ids): rolls[id] = {"gold": Loot.whole(rng, Loot.camp(rng, level_at(c.p), hot.has(c.id), Game.tier(), tier).gold * AFAR), "items": []}
	Game.prizes(c.p + Vector3.UP * 2.0, rolls)

func _ceiling() -> void:
	## Loose Ceiling: a tile comes down where you will be, but only while somebody is after you.
	for p in Game.crew():
		if p.down or sheltered(p.global_position): continue
		var e = null; var bd := 45.0
		for u in units: if u.target != null and not u.is_dummy(): var d: float = u.global_position.distance_to(p.global_position); if d < bd: bd = d; e = u
		if e == null or rng.randf() < 0.3: continue
		var q: Vector3 = p.global_position + p.velocity * Vector3(1, 0, 1) * 1.1; q.y = World.I.height(q.x, q.z, p.global_position.y) + 0.1
		Net.cast_all("tele", [e.eid, q, 3.4, 1.2, 15.0, 0, "tile"])

func _stand_in() -> void:
	## Training dummies wait in every town, but only while somebody is there: only so many can be around at a time. Those of the first town never leave, see main.gd.
	for l in stands.size():
		if stands[l].is_empty(): continue
		var near := 9999.0; for p in Game.players(): near = minf(near, p.global_position.distance_to(stands[l][1]))
		var here := units.filter(func(e): return e.camp == STAND - l)
		if near > 175.0: for e in here: despawn(e)
		elif near < 130.0 and here.is_empty(): for q in stands[l]: spawn("dummy", q, 0.0, -1, [""], STAND - l)

func _director() -> void:
	while not shelters.is_empty() and shelters.front()[2] <= Time.get_ticks_msec(): shelters.pop_front()
	var pl := Game.players()
	for e in units.duplicate():
		if e.boss or e.is_dummy(): continue
		var near := 9999.0
		for p in pl: near = minf(near, p.global_position.distance_to(e.global_position))
		if near > 175.0 or e.position.y < -20.0 and Geo.where(e.position) == 0: despawn(e)
	for p in pl:
		if p.down: continue
		var pos: Vector3 = p.global_position
		if sheltered(pos): continue
		if boss and pos.distance_to(boss.arena) < boss.arena_r + 70.0: continue      # only the arena goes quiet, not the whole world
		var cnt := 0
		for e in units: if not e.is_dummy() and e.global_position.distance_to(pos) < 110.0: cnt += 1
		var lv := level_at(pos)
		var wx := Weather.I.at(pos); var cap := int((9 + Floors.crowd(lv) * 1.4 + World.I.night * 3.0) * Floors.count()) + int(wx.get("more", 0))
		if units.size() > 70: return
		if cnt < cap and not in_town(pos) and not camps.any(func(c): return c.p.distance_to(pos) < CAMP_R) and rng.randf() < 0.3:
			var s := _spot(pos, 34.0, 68.0)
			if s != Vector3.INF and _free(s):
				var b := World.I.biome(s.x, s.z, s.y)
				var t := EnemyDB.pick(rng, b)
				var n := clampi(EnemyDB.group(rng, t), 1, maxi(cap - cnt, 2))
				for i in n:
					var q := s + Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-4, 4)); q.y = World.I.height(q.x, q.z, q.y)
					if World.I.blocked(q.x, q.z, s.y) or World.I.solid(q.x, q.z, s.y) or World.I.sea(q.x, q.z, s.y, -0.2) or in_town(q) or sheltered(q): continue
					if EnemyDB.E[t].ai == "fly": q.y += 8.0
					if Geo.where(s) == 3: q.y = minf(q.y, Geo.DIVE_Y - 1.5)
					spawn(t, q, lv, EnemyDB.some_elite(rng, lv) if lv > 0.5 and rng.randf() < Floors.elites(lv) * wx.get("elite", 1.0) * Asc.elites() else -1, [], WANDERER)
	var now := Time.get_ticks_msec(); var hot := hot_camps()
	for ci in camps.size():
		var c: Dictionary = camps[ci]
		if boss and c.p.distance_to(boss.arena) < boss.arena_r + 30.0: continue
		var d := 9999.0
		for p in pl: d = minf(d, p.global_position.distance_to(c.p))
		if d < 85.0 and now >= c.until and not c.live and not sheltered(c.p):
			c.live = true
			var here := units.filter(func(e): return e.camp == ci).size()
			if here > 0: c.left = here; continue      # taken over from a host who left
			var lv := level_at(c.p) + (1.2 if hot.has(c.id) else 0.4)
			var full := maxi(int((4 + int(Floors.crowd(lv) * 0.5)) * Floors.count()), 2) + pl.size() - 1; var top := crew(tier_of(c, hot), hash([c.id, "crew"])); full = maxi(full, top[0] + 3); c.left = full if c.left <= 0 else mini(c.left, full)      # else: the ones you ran away from
			for i in c.left:
				var q: Vector3 = c.p + Vector3(rng.randf_range(-8, 8), 0, rng.randf_range(-8, 8)); q.y = World.I.height(q.x, q.z, q.y)
				var head: bool = i < top[0] - c.fell; var t := EnemyDB.pick(rng, c.b, head)
				if EnemyDB.E[t].ai == "fly": q.y += 5.0
				spawn(t, q, lv, EnemyDB.elite(rng, top[1]) if head else -1, [], ci)
		elif d > 200.0 or c.live and not units.any(func(e): return e.camp == ci): c.live = false      # also when those who were left have gone: they will be back
