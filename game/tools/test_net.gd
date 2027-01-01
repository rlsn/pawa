extends "res://tools/test_play.gd"
## One player of a room, played by tools/test_net.js: it asks for orders over HTTP, carries them out and answers.
var ctl := ""
var notes: Array = []

func s_net() -> void:
	Enemies.I.paused = true; P.god = true
	Loot.sig_chance = 1.0      # so a boss leaves something for sure
	for a in OS.get_cmdline_user_args(): if a.begins_with("--ctl="): ctl = a.trim_prefix("--ctl=")
	Game.toast_added.connect(func(t, _c, _i, s): notes.append(t + (" / " + s if s != "" else "")))
	var h := HTTPRequest.new(); add_child(h); var out = null
	while true:
		h.request(ctl, [], HTTPClient.METHOD_POST, JSON.stringify([out])); var r: Array = await h.request_completed
		if r[1] != 200: print("  the director is gone"); return
		var m = JSON.parse_string(r[3].get_string_from_utf8())
		if m[0] == "end": return
		out = await callv("do_" + m[0], m.slice(1))

func do_host() -> String:
	Net.join(Net.default_url(), "", "Hosty", 1); while not Net.online: await wait(0.1)
	return Net.room
func do_join(code: String) -> int:
	Net.join(Net.default_url(), code, "Joiny", 2); while not Net.online: await wait(0.1)
	return Net.my_id
func do_open_map() -> Array:
	## Back to the title, and a room on a random map from there. The loading screen has to stay until we are in: the last answer.
	var m := get_parent(); m.to_title(); await wait(0.3); m.ui.menu.lobby.fresh_map = true; m.ui.menu.lobby.from = ""; m.ui.menu.lobby.level = 0; m.start("host", ""); while not Net.connecting: await get_tree().process_frame
	var hid: bool = m.ui.loading.visible and not m._busy and not get_viewport().disable_3d; await _in(); return [Net.room, Geo.map, hid and not m.ui.loading.visible]
func do_try_map(code: String) -> bool: var m := get_parent(); m.to_title(); await wait(0.3); m.start("join", code); return await _until(func(): return m._busy)
func do_after() -> Array: await wait(1.0); await _until(func(): return not get_parent()._busy); await wait(3.5); return [Game.playing, Net.online, Net.retrying(), Net.last.is_empty(), get_parent().ui.in_title(), get_parent().ui.loading.visible]
func do_join_map(code: String) -> int: var m := get_parent(); m.to_title(); await wait(0.3); m.start("join", code); await _in(); return Geo.map
func _in() -> void:
	while not (Net.online and Game.playing and not get_parent()._busy): await wait(0.1)
	P = Game.player; P.god = true; P.bot = {"x": 1}; Enemies.I.paused = true; await wait(1.0)
func do_land() -> Array: return [Geo.map, hash([World.I.H.to_byte_array(), World.I.blk, World.I.data.boxes.to_byte_array()]), Game._stamp(), Geo.LEVEL, Net.held, Enemies.I.camps.size()]
func do_wait(t: float) -> bool: await wait(t); return true
func do_go(x: float, z: float) -> bool: go(x, z); await wait(0.5); return true
func do_scout(x: float, z: float) -> bool: Game.fog.reveal(0, x, z, 60.0); return true
func do_map(x: float, z: float) -> bool: return Game.fog.known(0, x, z)
func do_leave() -> bool: Net.leave(); return true
func do_call() -> bool: Mates.I.clear(); Mates.I.call_in(); Mates.I.hurry(); return Mates.I.list.size() == 1
func do_dismiss_all() -> bool:
	for m in Mates.I.list.duplicate(): Mates.I.dismiss(m)
	return true
func do_comm(k: String, i := -1) -> bool: return Comm.send(k, P.global_position if i < 0 else Enemies.I.by_id[i].global_position, maxi(i, 0))
func do_deaf(on: bool) -> bool:      # a game from before there were commands
	if on: Net._h.erase("comm")
	else: Comm.listen()
	return true
func do_reply(key: String) -> bool:
	for m in Mates.I.list: Comm.answer(m, key)
	return true
func do_heard() -> Dictionary:
	## What there is of commands here: the marks, the last one, and what the AI teammate goes by.
	var out := {"marks": {}, "now": [Comm.now.get("k", ""), Comm.now.get("by", 0), Comm.now.get("st", "")], "mate": Mates.I.list.map(func(m): return [m.orders.get("k", ""), m.orders.get("by", 0), m.orders.get("eid", 0)]), "said": notes, "plate": Game.ui.comm.visible}; notes = []
	for f in Game.marks: out.marks[str(f)] = [Game.marks[f].get("o", ""), Game.marks[f].get("eid", 0), snappedf(Game.marks[f].get("at", Vector3.ZERO).x, 0.1), Game.marks[f].get("st", "")]
	return out
func do_sleep(t: float) -> bool: OS.delay_msec(int(t * 1000)); return true      # what a hidden browser tab does

func do_see() -> Dictionary:
	## Everything two players should agree on.
	var ids := Enemies.I.by_id.keys(); ids.sort(); var b := Enemies.I.boss; var left := {}
	var open: Dictionary = Game.poi.open_left()
	for k in open: left[str(k)] = snappedf(open[k], 0.1)
	var said := notes; notes = []
	return {"me": Net.my_id, "pid": P.pid, "host": Net.is_host, "online": Net.online, "room": Net.room, "retry": Net.retrying(), "peers": Net.peers.size(), "pups": Game.puppets.size(), "ids": ids, "tod": World.I.tod, "rain": Weather.I.kind[0], "dry": Game.dry,
		"mine": Game.drops.items.filter(func(o): return o.has("mine")).map(func(o): return o.id), "given": Awards.tally.get("give", 0), "shop": Game.poi.stock.values()[0].seed,
		"boss": {} if b == null else {"id": b.eid, "phase": b.phase, "arena": [snappedf(b.arena.x, 0.1), snappedf(b.arena.z, 0.1)], "hp": snappedf(b.hpf, 0.001), "party": b.party, "credit": b.credit.keys(), "saved": b.saved.get("credit", {}).keys()},
		"arcs": Game.poi.arcs.keys().map(func(k): return [k, Game.poi.arcs[k].left, Game.poi.arcs[k].ids.size()]), "wins": Game.poi.wins.keys().map(func(k): return [k, Game.poi.wins[k]]), "open": left, "boxes": Game.poi.mine.keys().map(func(k): return str(k)), "camps": Enemies.I.camps.filter(func(c): return c.live).map(func(c): return [c.id, c.left]),
		"gold": Game.gold, "owing": Game.poi.pend.size(), "ground": Game.drops.shared.keys(), "inv": Game.inv.get("spark", 0), "said": said, "bosses": Game.bosses_down.keys(), "hp": Game.player.max_hp, "gifts": Game.gifts,
		"owed": Game.owed, "made": Game.made_up.keys(), "pots": Game.pots.size(), "bag": Game.bag_used(), "at": [snappedf(P.global_position.x, 0.1), snappedf(P.global_position.z, 0.1)]}

func do_boss(t: String) -> bool:
	for a in Geo.ARENAS: if a.boss == t: go(a.p.x, a.p.y + 14)
	var b := Enemies.I.spawn("boss:" + t, P.global_position + Vector3(0, 0, -14), 0) as Boss; await _greeted(b); return true
func do_tag() -> bool:
	Net.to_host("ehit", [[[Enemies.I.boss.eid, 1.0, 0, Vector3.ZERO]]]); await wait(0.3); return true
func do_near_boss() -> bool: P.global_position = Enemies.I.boss.arena + Vector3(4, 3, 6); await wait(1.3); return await do_tag()
func do_hurt_boss(f: float) -> bool:
	Enemies.I.boss.hp = Enemies.I.boss.maxhp * f; await wait(0.4)
	return true
func do_step_boss() -> bool: var b := Enemies.I.boss; b.position += Vector3(9, 0, 9); b.act_cd = 999.0; b.trick_t = 999.0; return true
func do_spawn(n: int) -> bool:
	for i in n: still("thug", P.global_position + Vector3(i * 2 - 5, 0, -12))
	return true
func do_forget_one() -> int: var e: Enemy = Enemies.I.units[-1]; var id := e.eid; Enemies.I._remove(e); return id      # as if its arrival had been lost
func do_ghost() -> bool: var e := Enemy.new(); Enemies.I.add_child(e); Enemies.I.party_in = 1; e.setup(59000, "thug", P.global_position + Vector3(0, 0, -20), 0.0, -1, [""]); Enemies.I.by_id[59000] = e; Enemies.I.units.append(e); Enemies.I.list.append(e); return true      # as if its death had been lost
func do_wipe() -> bool:
	for e in Enemies.I.units.duplicate(): Enemies.I.despawn(e)
	return true
func do_weather(tod: float, k: String) -> bool: World.I.tod = tod; Weather.I.kind[0] = k; Weather.I.left[0] = 500.0; World.I.gt += 3600.0; return true      # this one has been playing for an hour longer
func do_poi(t: String, k: int) -> int:
	for id in Game.poi.nodes:
		var d: Dictionary = Game.poi.nodes[id].d
		if d.t == t and (t != "chest" or (d.k == k and Game.poi.camp_of(id) < 0)): go(d.p.x + 1.0, d.p.z + 1.0); return id
	return -1
func do_use(id: int, times: int) -> bool:
	Game.gold = 1000
	for i in times: Game.poi.near = {"id": id, "d": Game.poi.nodes[id].d}; Game.poi.use()
	return true
func do_win(id: int) -> bool: await do_use(id, 1); await _until(func(): return Game.poi.arcs.has(id)); Game.poi._settle(id, true); await wait(0.3); return true
func do_throw(gift := false) -> int:
	var had := Game.drops.shared.keys(); Game.throw_item("m:spark", gift); await wait(0.2)
	for k in Game.drops.shared: if not had.has(k): return k
	return -1
func do_grab(id: int) -> bool:
	for o in Game.drops.items: if o.id == id: o.t = 5.0; P.global_position = o.p; o.v = Vector3.ZERO
	return true
func do_claim(id: int) -> bool:
	Net.to_host("take", [id]); Net.to_host("resync", []); await wait(0.5); return Game.drops.gone.has(id)
func do_restock() -> int:
	var id: int = Game.poi.stock.keys()[0]; Game.gold = 500
	Game.poi.near = {"restock": id}; Game.poi.use(); return Game.poi.stock[id].seed
func do_hunt() -> int:
	var e := still("thug", P.global_position + Vector3(-15, 0, 0))
	e.take(1e9, 0, Vector3.ZERO, Net.my_id)
	return e.party
func do_blast(side: float, mine_too: bool, id := "boom", high := 0.1) -> Array:
	## Sets off a blast on the ground beside you, or only stands there. Returns how high you flew and what it cost you.
	var o := open_ground(); go(o.x + side, o.z); if Net.is_host: Weather.I.change(World.I.biome(o.x, o.z, o.y), "clear", 300.0)      # no lightning: "joining" left a storm here
	await wait(1.2); P.god = false; P.iframe = 0.0; P.shaken = 0.0; P.hp = P.max_hp; var y := P.global_position.y; var top := 0.0; var t := 0.0
	if mine_too: var p: Power = Game.powers[1]; p.set_slots([id]); P.send([1, p.cast(), P.global_position + Vector3(0.75, high, 0), Vector3.UP, 7, 1.0, 1.0, 1.0, 0.0, 0.0], {})
	while t < 2.5: await get_tree().physics_frame; t += get_physics_process_delta_time(); top = maxf(top, P.global_position.y - y)
	P.god = true; return [snappedf(top, 0.01), P.max_hp - P.hp]
func do_fall(side: float) -> bool:
	var o := open_ground(); go(o.x + side, o.z); await wait(1.0); P.god = false; P.iframe = 0.0; P.hurt(1e6, 0, Vector3.ZERO, null, true); await wait(0.3); return P.down
func do_cave(k: float) -> Array:
	## Into The Backlog: 0 is beside its boss, 1 at the way in. Returns your coins.
	var a: Dictionary = Geo.hidden(2); Realms.I.ensure(2); P.global_position = World.I.stand(a) + Vector3(5, 1.5, 0) if k == 0.0 else Realms.entry(2); P.velocity = Vector3.ZERO; await wait(1.0); return [Game.gold + Game.drops.loose(), snappedf(P.global_position.distance_to(Vector3(a.p.x, P.global_position.y, a.p.y)), 1.0)]
func do_cave_boss() -> bool:
	var a: Dictionary = Geo.hidden(2); var b := Enemies.I.spawn("boss:" + a.boss, World.I.stand(a), 0) as Boss; await _greeted(b); await wait(0.6); return true
func _greeted(b: Boss) -> void:
	## Whoever introduces themself cannot be hurt until they are done, and then they stand still for us.
	b.intro = 0.0; b.act_cd = 999.0; if b is Persona and b.human(): await _until(func(): return b.met); await _until(func(): b.hurry(); return not b.safe()); b.act_cd = 999.0
func do_beat() -> bool:
	var b := Enemies.I.boss; b.shell_t = 0.0; await _see_off()
	await wait(0.1); return Enemies.I.boss == null
func do_rich() -> bool:
	## A build that is far enough for mergers and potentials to be offered, the same for whoever does this.
	var row := ["fire", "nail", "dmg", "home", "crit", "nade", "spark", "big", "dmg2"]; Game.powers = [Power.new(Mods.pot_base(4, 3), row.duplicate()), Power.new(Mods.pot_base(4, 3), row.duplicate())]; Game.perks = []; Game.my_bosses = {}; Game.bosses_down = {}; Game.owed = 0; Game.recompute(); return true
func do_lose() -> bool: P.god = false; P.iframe = 0.0; P.grace = 0.0; P.hurt(1e9, 0, Vector3.ZERO, null, true); return await _until(func(): return Game.ended, 20.0)
func do_again() -> Array:
	## Back to the room after a run, together. Says where that led: [map, world, the server's, the room, how many others].
	var was := Net.world; Game.go_back(); await _until(func(): return Net.world != was, 40.0); await _in(); await _until(func(): return not Game._wait, 10.0)
	return [Geo.map, Game.world, Net.world, Net.room, Game.puppets.size(), World.I.data.heights.size() > 0 and Game.playing, Game.stats.kills]
func do_go_back() -> bool: Game.go_back(); return await _until(func(): return get_parent()._busy, 15.0)
func do_astray() -> Array:
	## As if the others had gone on to another run while our line was dead: we are in a world of our own when we hear about theirs.
	var right := Net.world; get_parent().renew(Worlds.new_id(true), Game.asc); await _until(func(): return Net.world != right, 30.0); var off: int = Geo.map; Net.to_host("resync", []); await _until(func(): return Net.world == right, 30.0); await _in(); await _until(func(): return not Game._wait, 10.0); return [off, Geo.map, Net.world, Game.world]
func do_town(l: int) -> Array:
	## Into the l-th town. How many dummies are there after a moment, and how many in all the towns but the first.
	var t: Dictionary = Geo.TOWNS[l]; go(t.p.x, t.p.y); Enemies.I.paused = false; await wait(4.0); Enemies.I.paused = true
	var d := Enemies.I.units.filter(func(e): return e.is_dummy()); return [d.filter(func(e): return Vector2(e.position.x, e.position.z).distance_to(t.p) < t.r).size(), d.filter(func(e): return e.camp <= Enemies.STAND).size()]
func do_down(id: String) -> bool: Game.bosses_down[id] = true; return true
func do_stand() -> Array:
	## Out on open ground with nothing around: where you are, and where somebody who comes in now begins.
	var o := open_ground(); go(o.x, o.z); for e in Enemies.I.units.duplicate(): if not e.is_dummy(): Enemies.I.despawn(e)
	await wait(1.0); var m := Game.meet(); return [P.global_position.x, P.global_position.z, m.x, m.z]
func do_offered() -> Array:
	## The tickets after a boss, opened as soon as there is a choice: [what is to choose from, how many choices are waiting, own perks, all that decides what is offered besides yourself].
	var o: OverUi = Game.ui.over; await _until(func(): return Game.owed > 0, 12.0); Game.ui.unfold()
	return [o.choices if o.visible else [], Game.owed, Game.perks, [Game.world, Floors.n, Game.own.size(), Game.ideas, Game.powers.map(func(p): return p.pot.get("up", 0) + p.pot.get("knows", 0))]]
func do_reroll() -> Array: Game.gold += 50; var had := Game.gold; await wait(0.6); Game.ui.over._reroll(); await wait(0.3); return [Game.ui.over.choices, had - Game.gold, Game.reroll_cost()]
func do_choose(i: int) -> Array: await wait(0.6); Game.ui.over._choose(i); await wait(0.3); return [Game.owed, Game.perks]
func do_loot() -> Array:
	## What lies in the hidden places, and where: [id, x, z]. Then your coins.
	await wait(2.0); return [Game.drops.items.filter(func(o): return Geo.where(o.p) > 0).map(func(o): return [str(o.id), snappedf(o.p.x, 0.1), snappedf(o.p.z, 0.1)]), Game.gold + Game.drops.loose()]
func do_help(side: float) -> Array:
	## Holds the key beside somebody who is down. Returns how it looked here: [own dance, their progress, whether they got up with a hop, how many bars it took].
	var o := open_ground(); go(o.x + side, o.z); await wait(0.6); var q: Puppet = Game.puppets.values()[0]; var got := [0.0, 0.0, false]; var t := 0.0; var bars := 0; var was := 0.0; P.bot = {Game.KEYS["use"][0]: true}
	while t < 3.5: await get_tree().process_frame; t += get_process_delta_time(); got = [maxf(got[0], P.rig.groove), maxf(got[1], q.rig.helped), got[2] or q.rig.rise > 0.0]; bars += int(Game.poi.hold > 0.0 and was <= 0.0 or Game.poi.hold < was and Game.poi.hold > 0.0); was = Game.poi.hold
	P.bot = {"x": 1}; return got + [bars]
func do_lie() -> Array:
	## The same from below: [the friend's dance, own progress, own hop, on your feet, how far you got away].
	var q: Puppet = Game.puppets.values()[0]; var got := [0.0, 0.0, false, false]; var t := 0.0; var at := Vector3.INF; var off := 0.0
	while t < 4.0:
		await get_tree().process_frame; t += get_process_delta_time(); got = [maxf(got[0], q.rig.groove), maxf(got[1], P.rig.helped), got[2] or P.rig.rise > 0.0, not P.down]
		if not P.down: P.bot = {"x": 1}
		elif Rescue.helper(P):
			if at == Vector3.INF: at = P.global_position; P.bot = {Game.KEYS["fwd"][0]: true}      # wants to crawl away
			else: off = maxf(off, P.global_position.distance_to(at))
	P.god = true; return got + [off]
func do_toy(what: String, i := 0) -> bool:
	## At the toys of the first town: goes there, kicks the ball, rings the bell, sits down on side i or gets up.
	var y: Toys = Game.poi.toys; var q: Dictionary = y.benches[0]
	match what:
		"go": var b: Vector3 = y.balls[0].home; go(b.x + 1.2 * (1 - 2 * i), b.z); await wait(0.5)
		"kick": y._kick(0, Vector3(3.0 - 6.0 * i, 4.0, 1.0), 1.0)
		"bell": Net.cast_all("bell", [0])
		"sit": P.global_position = q.xf * Vector3(0, 0.05, 1.0); await wait(0.2); y.sit(q.key, i); await wait(0.6)
		"up": y._leave(P, true); await wait(0.5)
	return true
func do_toys() -> Dictionary:
	var y: Toys = Game.poi.toys; var b: Dictionary = y.balls[0]; var o: Vector3 = b.body.position; var who := y.sitting.keys(); who.sort()
	return {"ball": [snappedf(o.x, 0.01), snappedf(o.y, 0.01), snappedf(o.z, 0.01)], "off": o.distance_to(b.home), "awake": b.awake, "seq": b.seq, "own": b.own, "swing": absf(y.bells[0].a) + absf(y.bells[0].w), "sit": who, "side": who.map(func(k): return y.sitting[k][1]), "pose": Game.puppets.values().map(func(p): return snappedf(p.rig.perch, 0.1))}
func do_open_waves() -> String:
	## A room for the endless waves, from the title, with the first fight on.
	var m := get_parent(); m.to_title(); await wait(0.3); m.ui.menu.lobby.fresh_map = false; m.ui.menu.lobby.from = ""; m.ui.menu.lobby.level = Asc.TOP; m.start("host", ""); await _in(); Waves.I._fight(Floors.wave); Waves.I.next_t = 1e9; return Net.room
func do_next_wave() -> bool: Waves.I._fight(Floors.wave + 1); Waves.I.next_t = 1e9; return true
func do_drop_dead() -> bool: P.god = false; P.iframe = 0.0; P.hurt(1e9, 0, Vector3.ZERO, null, true); await wait(0.3); return P.down
func do_quit() -> bool: get_parent().to_title(); await wait(0.5); return not Game.playing
func do_how() -> Array: return [P.down, P.hp, snappedf(P.global_position.x, 0.1), snappedf(P.global_position.z, 0.1), Game.puppets.values().map(func(q): return q.down), Floors.wave]
func do_alone() -> Array:
	## Goes on alone with the world we just left: down at first, whether the run ends, and whether its save is gone.
	var id := Game.world; Game.open_world(id); get_parent().start("solo", ""); await _until(func(): return Game.playing, 10.0); P = Game.player; var was := P.down
	for i in 16: if not Game.ended: await get_tree().create_timer(0.5, true).timeout      # the end of a run stops time when you are alone, and us with it
	var res := [was, Game.ended, Game.worlds.all.has(id)]; get_parent().to_title(); await get_tree().create_timer(0.5, true).timeout; return res
func do_rejoin() -> bool: Net.rejoin(); return true
func do_back() -> bool:
	for i in 200:
		if Net.online: break
		await wait(0.1)
	await wait(0.6); return Net.online

# ------------------------------------------------------------------ an AI teammate
class Straight extends MateLegs:
	func step(m: Mate, go: Vector3, near: float, run: bool, _dt: float) -> Dictionary: var o := (go - m.global_position) * Vector3(1, 0, 1); return {"wish": o.normalized() if o.length() > near else Vector3.ZERO, "jump": false, "dash": false, "run": run, "lost": false}
func do_mates() -> Array:
	return Mates.I.list.map(func(m): return {"pid": m.pid, "name": m.pname, "remote": m.remote, "down": m.down, "hp": snappedf(m.hp, 1.0), "max": snappedf(m.max_hp, 1.0), "at": [snappedf(m.global_position.x, 0.1), snappedf(m.global_position.z, 0.1)], "k": m.orders.k, "by": m.orders.by, "leader": m.leader.pid if is_instance_valid(m.leader) else 0, "casts": m.casts, "guns": m.powers.map(func(p): return p.slots), "seen": m.visible, "here": Mates.here.size(), "busy": m.rig.helping, "cans": snappedf(m.cans, 0.01), "force": m.kit.get("force", 0.0), "shown": _card(m), "work": MateKit.WORK[m.kit.role]})
func _card(m: Mate) -> float:
	var n := 0.0
	for i in m.powers.size(): var p := m.powers[i]; n += MateKit.shown(m, i, p.sustained(), p.boost.dm).dmg
	return snappedf(n, 0.1)
func do_wear(row: Array) -> float:
	## Both hands of whoever plays here: what they do a second.
	for i in 2: Game.powers[i] = Power.new(Mods.pot_base(6, 2).merged({"cap": 12}, true), row)
	Game.touch(); return Game.powers.reduce(func(n, p): return n + p.sustained().dmg, 0.0)
func do_mate(on: bool) -> String:
	if on: Game.boss = null; Mates.I.rest = 0.0; Mates.I.call_in(); Mates.I.hurry(); return Mates.I.list[0].pname if not Mates.I.list.is_empty() else Mates.I.can_call()
	Mates.I.dismiss(Mates.I.list[0]); return ""
func do_mate_here() -> bool: Mates.I.list[0].put(P.global_position + Vector3(-1.5, 0.2, -1.5)); return true      # where it lands is by chance, and by hand it walks straight into a tree
func do_mate_bot(x: float, z: float, help := false, fire := false) -> bool:
	## Steers it by hand, on whichever machine runs it.
	var m: Mate = Mates.I.list[0]; m.legs = Straight.new(); var to := Vector3(x, 0, z); var e: Enemy = null; for q in Enemies.I.units: if not q.is_dummy(): e = q
	m.bot = {"go": to, "near": 0.8, "run": true, "help": help, "look": e.center() if e else to, "fire": [fire and e != null, false]}; return true
func do_mate_free() -> bool:
	for m in Mates.I.list: m.bot = {}
	return true
func do_mate_fall() -> bool: Mates.I.list[0].iframe = 0.0; Mates.I.list[0].fall(); return true
func do_mate_fresh() -> Array: var e := Enemies.I.spawn("thug", P.global_position + Vector3(3, 0, -14), 0.0); e.stun = 99.0; return do_mate_target()
func do_mate_thirst() -> float: var m: Mate = Mates.I.list[0]; m.cans = 2.0; m.sip_t = 0.0; m.help_t = 0.0; m.hp = m.max_hp * 0.3; await wait(0.3); return m.hp / m.max_hp
func do_mate_order(k: String) -> bool: Mates.I.order(Mates.I.list[0], k, P.global_position); return true
func do_mate_target() -> Array: var e: Enemy = Enemies.I.units.filter(func(q): return not q.is_dummy())[-1]; return [e.hpf, e.party, snappedf(e.aid, 0.01), Game.stats.dmg, Game.stats.kills, roundi(e.maxhp), e.spawn_biome]
func do_mate_help(t: float) -> Array:
	## Holds the key beside it. Returns whether it got up here.
	var m: Mate = Mates.I.list[0]; P.global_position = m.global_position + Vector3(1.2, 0.2, 0); P.velocity = Vector3.ZERO; await wait(0.3); P.bot = {Game.KEYS["use"][0]: true}; await wait(t); P.bot = {"x": 1}; return [m.down, m.rig.rise > 0.0 or not m.down]
func do_up() -> bool: return not P.down
func do_undie() -> bool: P.god = true; P.hp = P.max_hp; return true
