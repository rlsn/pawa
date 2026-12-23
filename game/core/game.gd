extends Node
## Player profile, shared world progress, loot and the glue between systems.

signal changed                 # inventory, gold, powers
signal toast_added(text: String, col: Color, icon: String, sub: String)
signal lang_changed
signal banner(title: String, sub: String, col: Color)
signal hitmark(crit: bool)
signal perk_offer(choices: Array)
signal victory
signal boss_changed

const SAVE := "user://pawa_save.json"
const STARTERS := ["spark", "nade", "dmg", "x2", "bounce"]
const HERO_COLORS := [Color("ff5a5f"), Color("2ec8e8"), Color("ffc93d"), Color("8a6ae0"), Color("39d98a"), Color("ff8a3d"), Color("ff6fc8"), Color("e8ecf4")]
const PERKS := {
	"cardio": ["Cardio", "+20% movement speed", {"speed": 0.2}], "legday": ["Leg Day", "+1 jump", {"jumps": 1}], "promo": ["Promotion", "+25% damage", {"dmg": 0.25}],
	"vits": ["Vitamins", "+50 max HP", {"hp": 50}], "fiber": ["Fibre Internet", "+40% mana regen", {"regen": 0.4}], "thick": ["Thick Skin", "-20% damage taken", {"armor": 0.2}],
	"vamp": ["Night Shift", "Heal 2% of damage dealt", {"steal": 0.02}], "luck": ["Loyalty Card", "Shops, chests and gachapons roll one tier higher", {"luck": 1.0}], "insure": ["Life Insurance", "Cheat death once every 3 minutes", {"insure": 1}],
	"dash": ["Parkour Phase", "+1 dash charge, faster recharge", {"dashes": 1, "dash": 0.25}], "crit": ["Main Quest Energy", "+15% crit chance", {"crit": 0.15}], "wage": ["Universal Income", "Earn a coin every second", {"wage": 1.0}],
}
const DRINKS := {
	"cola": ["Cherry Cola", "Restores 50% HP", Color("ff4d5e")], "brew": ["Cold Brew", "Full mana, triple regen for 8 s", Color("4d9dff")],
	"rage": ["Berserk Energy", "+60% damage for 12 s", Color("ffb02e")], "soup": ["Stone Soup", "Half damage taken for 12 s", Color("9aa7b8")],
}
const DRINK_KEYS := ["cola", "brew", "rage", "soup"]
const KEYS := {      # id -> [default physical key, label]. Players can change them in the settings.
	"fwd": [KEY_W, "Forward"], "left": [KEY_A, "Left"], "back": [KEY_S, "Back"], "right": [KEY_D, "Right"], "jump": [KEY_SPACE, "Jump"], "dash": [KEY_SHIFT, "Dash"], "run": [KEY_C, "Sprint on / off"],
	"use": [KEY_F, "Use"], "build": [KEY_E, "Powers"], "map": [KEY_M, "World map"], "ping": [KEY_G, "Signal your team"], "d0": [KEY_1, "Cherry Cola"], "d1": [KEY_2, "Cold Brew"], "d2": [KEY_3, "Berserk Energy"], "d3": [KEY_4, "Stone Soup"]}

# profile
var pname := "Player"
var color := 0
var gold := 0
var inv := {}                  # module id -> count
var pots: Array = []           # spare potentials
var powers: Array[Power] = []
var drinks := {"cola": 2, "brew": 1, "rage": 0, "soup": 0}
var perks: Array = []
var hearts := 0
var stations := {}
var bosses_down := {}          # this world's progress (the host's, in co-op)
var my_bosses := {}            # what this profile has personally beaten
var seen_mods := {}
var fresh := {}                # new since the editor was last looked at
var stats := {"kills": 0, "deaths": 0, "time": 0.0, "bosses": 0, "best": 0.0}
var won := false
var tut := {}                  # first-steps checklist, by id
var settings := {"sens": 1.0, "vol": 0.8, "music": 0.6, "quality": 2, "fov": 78.0, "name": "", "invert": false, "shake": 1.0, "lang": "", "uisize": 1, "numbers": true, "full": true, "keys": {}}

# session
var player: Player
var puppets := {}              # peer id -> Puppet
var drops: Drops
var poi: Pois
var ui: Node
var playing := false
var ui_open := false
var buff := {"brew": 0.0, "rage": 0.0, "soup": 0.0}
var peer_builds := {}
var boss: Boss
var finds := {}                # modules picked up this run
var _picked := false
var _dummy := 0
var _wage := 0.0
var _save_t := 20.0
var _build_dirty := 0.0
var _pas := {}
var session := 0               # goes up whenever a run starts or ends; late callbacks check it
var owed := 0                  # perks earned but not chosen yet
var rematch := {}              # bosses beaten again with the world at full strength
var found := {}                # facilities seen up close, by poi id
var _sync_t := 0.0
var _sync_n := 0

func _ready() -> void:
	reset_profile()
	load_save()
	Net.on("drop", func(_f, a): spawn_drop(a[0], a[1], a[2], a[3] if a.size() > 3 else -1))
	Net.on("take", _on_take); Net.on("taken", _on_taken)
	Net.on("toastx", func(_f, a): toast(Loc.f(a[0], a.slice(1)), Color("ff6fc8")))      # sent as keys, read in your own language
	Net.on("build", func(f, a): peer_builds[f] = a[0])
	Net.on("prop", func(_f, a): World.I.break_prop(a[0], a[1], a[2], a[3], a[4]))
	Net.on("chat", func(f, a): toast("%s: %s" % [name_of(f), str(a[0]).left(120)], Color("e8ecf4")))
	Net.on("mark", _on_mark); Net.on("world", _on_world); Net.on("wsync", func(_f, a): if not Net.is_host: _apply_state(a[0]))
	Net.on("ps", func(f, a): if puppets.has(f): puppets[f]._ps(a[0]))
	Net.on("pcast", func(f, a): if puppets.has(f): puppets[f]._cast(a))
	Net.on("pdown", func(f, _a): if puppets.has(f): toast(Loc.f("{0} is down! Hold F to help", [name_of(f)]), Color("ff7a7a")); Fx.boom(puppets[f].center(), 3.0, 0, Color("ff7a7a")))
	Net.on("resync", func(f, _a): if Net.is_host and playing: _send_world(f, false))
	Net.peer_in.connect(_peer_in); Net.peer_out.connect(_peer_out)
	Net.woke.connect(func(): if playing and not Net.is_host: Net.to_host("resync", []))      # messages may have been dropped while this tab slept
	Net.host_changed.connect(func():
		_renumber()
		if playing and Net.is_host: Enemies.I.take_over()
		elif playing and _ran_world: _old_world(); Net.to_host("resync", [])      # we were replaced while asleep: what we simulated since then never happened
		_ran_world = Net.is_host
		if playing and Net.online: toast(Loc.t("You are now hosting the world") if Net.is_host else Loc.f("{0} is now hosting", [name_of(Net.host_id)]), Color("9fe8ff")))

func reset_profile() -> void:
	gold = 0; inv = {"dmg": 1, "x2": 1, "bounce": 1}; pots = []; perks = []; hearts = 0; stations = {}; bosses_down = {}; my_bosses = {}; seen_mods = {}; won = false; tut = {}; owed = 0; rematch = {}; found = {}
	drinks = {"cola": 2, "brew": 1, "rage": 0, "soup": 0}
	stats = {"kills": 0, "deaths": 0, "time": 0.0, "bosses": 0, "best": 0.0}
	powers = [Power.new(Mods.starter_potential(false), ["", "", "spark", "spark"]), Power.new(Mods.starter_potential(true), ["nade"])]
	finds = {}; _picked = false; _dummy = 0
	for s in STARTERS: seen_mods[s] = true

func save() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({"v": 1, "color": color, "gold": gold + (drops.loose() if drops else 0) + (poi.loose() if poi else 0), "owed": owed, "rematch": rematch, "found": found, "inv": inv, "pots": pots, "powers": powers.map(func(p): return p.to_save()), "drinks": drinks, "perks": perks, "hearts": hearts,
		"stations": stations, "bosses": my_bosses, "seen": seen_mods, "stats": stats, "won": won, "tut": tut, "settings": settings}))

func has_save() -> bool: return stats.time > 5.0

func load_save() -> void:
	if not FileAccess.file_exists(SAVE): return
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if not d is Dictionary or not d.has("powers"): return
	for k in settings: settings[k] = d.get("settings", {}).get(k, settings[k])
	color = int(d.get("color", 0)); gold = int(d.get("gold", 0)); perks = d.get("perks", []); hearts = int(d.get("hearts", 0)); won = d.get("won", false)
	inv = {}
	for k in d.inv: if not Mods.get_mod(k).is_empty(): inv[k] = int(d.inv[k])
	pots = d.get("pots", []).map(_fix_pot)
	powers = []
	for p in d.powers: powers.append(Power.new(_fix_pot(p.pot), p.slots.map(func(s): return s if s is String and (s == "" or not Mods.get_mod(s).is_empty()) else "")))
	for k in drinks: drinks[k] = int(d.get("drinks", {}).get(k, 0))
	stations = d.get("stations", {}); my_bosses = d.get("bosses", {}); tut = d.get("tut", {}); bosses_down = my_bosses.duplicate(); seen_mods = d.get("seen", {})
	owed = int(d.get("owed", 0)); rematch = d.get("rematch", {}); found = d.get("found", {})
	for k in stats: stats[k] = d.get("stats", {}).get(k, stats[k])
	if tut.has("hit"): did("dummy")
	if tut.has("equip") or tut.has("boss") or stats.time > 600.0: for k in ["dummy", "lab", "test", "guess"]: did(k)      # veterans skip the lessons added later

func _fix_pot(p: Dictionary) -> Dictionary:      # JSON turns ints into floats
	for k in ["rar", "casts", "mana", "regen", "cap"]: p[k] = int(p[k])
	return p

# ------------------------------------------------------------------ keys
func key(id: String) -> int: return int(settings.keys.get(id, KEYS[id][0]))
func key_name(id: String) -> String:
	## What is printed on the key, on this player's own keyboard layout.
	var k := key(id)
	if DisplayServer.get_name() != "headless": var l := DisplayServer.keyboard_get_label_from_physical(k as Key); if l != KEY_NONE: k = l
	return OS.get_keycode_string(k as Key)
func act_of(e: InputEventKey) -> String:
	for id in KEYS: if key(id) == e.physical_keycode: return id
	return ""
func rebind(id: String, k: int) -> void:
	## A key does one thing: taking one that is in use swaps the two.
	var was := key(id)
	for o in KEYS: if o != id and key(o) == k: settings.keys[o] = was
	settings.keys[id] = k; save(); changed.emit()

# ------------------------------------------------------------------ one run of play
func end_session() -> void:
	session += 1
	for id in puppets: puppets[id].queue_free()
	puppets.clear(); peer_builds.clear(); marks.clear(); _wage = 0.0
	for k in buff: buff[k] = 0.0
	if boss: boss = null; boss_changed.emit()

func later(t: float, f: Callable) -> void:
	## Runs f after t seconds of play, unless the run it belongs to is over by then.
	var s := session
	get_tree().create_timer(t, false).timeout.connect(func(): if s == session and playing: f.call())

# ------------------------------------------------------------------ stats
func recompute() -> void:
	_pas = {}
	for p in powers:
		var d := p.passives()
		for k in d: _pas[k] = _pas.get(k, 0.0) + d[k]
	for k in perks:
		if PERKS.has(k): for s in PERKS[k][2]: _pas[s] = _pas.get(s, 0.0) + PERKS[k][2][s]
	if powers.size() == 2: powers[0].other = powers[1].slots; powers[1].other = powers[0].slots
	for p in powers: p.regen_mult = (1.0 + stat("regen")) * (3.0 if buff.brew > 0.0 else 1.0)
	if player: player.max_hp = max_hp(); player.hp = minf(player.hp, player.max_hp)

func stat(k: String) -> float: return _pas.get(k, 0.0)
func max_hp() -> float: return 100.0 + hearts * 25.0 + stat("hp")
func dmg_mult() -> float: return (1.0 + stat("dmg")) * (1.6 if buff.rage > 0.0 else 1.0)
func tier() -> int: return bosses_down.size()
func boss_locked(k: String) -> bool: return k == "algorithm" and tier() < 5 and not bosses_down.has(k)

var _next := ""
func next_boss() -> Dictionary:
	## The stop worth suggesting: the nearest boss that can be fought now. It sticks until another one is clearly closer, and nobody has to follow it.
	if player == null: return {}
	var at := Vector2(player.global_position.x, player.global_position.z); var best := {}; var bd := 1e9
	for a in Geo.ARENAS:
		if bosses_down.has(a.boss) or boss_locked(a.boss): continue
		var d := at.distance_to(a.p) * (0.6 if a.boss == _next else 1.0)
		if d < bd: bd = d; best = a
	_next = best.get("boss", "")
	return best

func ride_with(id: int) -> String:
	## A station you have not unlocked still opens while a teammate is near it. Returns their name.
	var at: Vector3 = poi.nodes[id].d.p
	for q in puppets.values(): if q.got and q.global_position.distance_to(at) < 220.0: return q.pname
	return ""

const MARK_LIFE := 25.0
var marks := {}                # peer id -> {p, k, b, t}: where somebody signalled, and what for
var _mark_t := -9.0
func signal_team() -> void:
	## One key, three meanings: down is a call for help, by a boss it says you are ready, anywhere else it gathers people where you look.
	if player == null or stats.time - _mark_t < 1.2: return
	_mark_t = stats.time; var p := player.center() if player.down else player.aim_point(); var k := "help" if player.down else "here"; var b := ""
	if p.distance_to(player.global_position) > 160.0: p = player.center()
	if k == "here":
		for id in poi.nodes:
			var d: Dictionary = poi.nodes[id].d
			if d.t == "beacon" and not boss_locked(d.boss) and (d.p.distance_to(player.global_position) < 14.0 or d.p.distance_to(p) < 14.0): k = "boss"; b = d.boss; p = d.p + Vector3.UP * 3.0
	Net.cast_all("mark", [p, k, b])

func _on_mark(f: int, a: Array) -> void:
	if not playing: return
	marks[f] = {"p": a[0], "k": a[1], "b": a[2], "t": MARK_LIFE}; var mine := f == Net.my_id
	Fx.shell(a[0], 2.5, HERO_COLORS[(color if mine else Net.peers.get(f, {}).get("color", 0)) % 8], 0.5); Sfx.play("horn" if a[1] == "help" and not mine else "ui", -10.0 if a[1] == "help" else -4.0, 1.4)
	if mine: return
	var n := name_of(f); var s := ""
	match a[1]:
		"help": s = Loc.f("{0} needs a hand", [n])
		"boss": s = Loc.f("{0} is ready for {1}", [n, Loc.t(Geo.BOSS_NAME.get(a[2], ""))])
		_: s = Loc.f("{0} wants everyone here", [n])
	toast(s, Color("ff7a7a") if a[1] == "help" else Color("ffd23f"))

func touch() -> void:
	recompute(); changed.emit(); _build_dirty = 0.4

func players() -> Array:
	var a := []
	if player: a.append(player)
	a.append_array(puppets.values())
	return a

func peer_node(id: int) -> Node3D: return player if id == Net.my_id else puppets.get(id)
func name_of(id: int) -> String: return pname if id == Net.my_id else Net.peers.get(id, {"name": "Someone"}).name
func build_of(id: int) -> Array: return powers.map(func(p): return p.slots.filter(func(s): return s != "")) if id == Net.my_id else peer_builds.get(id, [])

func toast(t: String, c := Color.WHITE, icon := "", sub := "") -> void: toast_added.emit(t, c, icon, sub)
func did(k: String) -> void: tut[k] = true
func is_find(id: String) -> bool: return finds.has(id) or not id in STARTERS      # picked up out there, not part of the starting kit
func picked_up() -> void: _picked = true; if stats.kills >= 3: did("kill")

# ------------------------------------------------------------------ inventory
func add_mod(id: String, n := 1, quiet := false) -> void:
	inv[id] = inv.get(id, 0) + n
	var m := Mods.get_mod(id)
	if not quiet:
		toast(Loc.t(m.name), Mods.RARITY_COLOR[m.rar], id, "" if seen_mods.has(id) else Loc.t(m.desc))
		Sfx.play("pickup" if m.rar < 2 else "pickup_rare", -5.0)
	if not quiet: finds[id] = true; picked_up()
	if not quiet and not seen_mods.has(id): fresh[id] = true
	seen_mods[id] = true
	changed.emit()

func remove_mod(id: String) -> bool:
	if inv.get(id, 0) <= 0: return false
	inv[id] -= 1
	if inv[id] <= 0: inv.erase(id)
	return true

func price(id: String) -> int: return Mods.RARITY_PRICE[Mods.get_mod(id).rar]
func pot_price(p: Dictionary) -> int: return [40, 80, 160, 300, 550][p.rar]

func spend(n: int) -> bool:
	if gold < n:
		toast(Loc.f("Not enough coins. That costs {0}", [n]), Color("ff7a7a")); Sfx.play("deny", -6.0)
		return false
	gold -= n; changed.emit()
	return true

func pack_pot(p: Dictionary) -> Dictionary: return {"pot": p}

func give(it, quiet := false) -> void:
	if not quiet: picked_up()
	if it is Dictionary:
		pots.append(it.pot); toast(Loc.f("Potential: {0}", [Loc.pot(it.pot.name)]), Mods.RARITY_COLOR[it.pot.rar], "pot"); Sfx.play("pickup_rare", -4.0); changed.emit()
	elif it.begins_with("m:"): add_mod(it.substr(2), 1, quiet)
	elif it == "heart":
		hearts += 1; recompute(); if player: player.hp = player.max_hp
		toast(Loc.t("+25 max HP"), Color("ff6f8a"), "heart"); Sfx.play("pickup_rare", 0.0)
	else:
		var k: String = it if DRINKS.has(it) else (["cola", "cola", "brew", "rage", "soup"][randi() % 5])
		drinks[k] += 1; toast(Loc.t(DRINKS[k][0]), DRINKS[k][2], k); Sfx.play("pickup", -5.0); changed.emit()

func drink(k: String) -> void:
	if player == null: return
	if drinks.get(k, 0) <= 0 or player.down: Sfx.play("deny", -8.0); return
	if k == "cola" and player.hp >= player.max_hp: toast(Loc.t("Already at full HP")); return
	drinks[k] -= 1
	Sfx.play("drink", -2.0)
	match k:
		"cola": player.heal(player.max_hp * 0.5, true)
		"brew": buff.brew = 8.0; for p in powers: p.mana = p.pot.mana; p.wait_rech = 0.0
		_: buff[k] = 12.0
	Fx.shell(player.center(), 2.4, DRINKS[k][2], 0.4)
	touch()

# ------------------------------------------------------------------ loot
func host_drop(pos: Vector3, _t: int, items: Array, g: int) -> void: Net.cast_all("drop", [pos, g, items])

func spawn_drop(pos: Vector3, g: int, items: Array, shared := -1) -> void:
	## Loot is instanced: everybody nearby gets their own copy. Hand-dropped items (shared >= 0) are not.
	if player == null or (shared < 0 and player.global_position.distance_to(pos) > 95.0): return
	drops.add(pos, int(g * (1.0 + stat("gold"))), items, shared)

func throw_item(it) -> void:
	var p := player.center() + player.aim_flat() * 1.8
	Net.cast_all("drop", [p, 0, [it], (Net.my_id << 20) | (randi() & 0xfffff)])

func _on_take(from: int, a: Array) -> void:       # host arbitrates shared items
	if not Net.is_host: return
	if drops.gone.has(a[0]): Net.send_to(from, "taken", [a[0], drops.gone[a[0]]])      # decided before, but the answer got lost
	else: Net.cast_all("taken", [a[0], from])
func _on_taken(_f: int, a: Array) -> void: drops.taken(a[0], a[1])

func on_hit(crit: bool, dmg: float, e: Node3D = null) -> void:
	if e and e.is_dummy(): _dummy += 1; if _dummy > 1: did("dummy")
	if tut.has("lab") and not ui_open: did("test")
	hitmark.emit(crit)
	stats.best = maxf(stats.best, dmg)
	if stat("steal") > 0.0 and player: player.heal(dmg * stat("steal"), false)

func on_kill(e: Enemy, by: int) -> void:
	if by == Net.my_id: stats.kills += 1; Sfx.play("kill", -9.0); if stats.kills >= 3 and _picked: did("kill")
	if e.boss: _boss_dead(e)

# ------------------------------------------------------------------ bosses
func boss_started(b: Boss) -> void:
	boss = b
	banner.emit(Loc.t(Geo.BOSS_NAME[b.type]), Loc.t(Geo.BOSS_SUB[b.type]), b.rig.glow); did("boss")
	boss_changed.emit()

func boss_fled(b: Boss) -> void:
	toast(Loc.f("{0} got bored and left", [Loc.t(Geo.BOSS_NAME[b.type])]), Color("c9d1e0")); boss = null; boss_changed.emit()

func _boss_dead(b: Boss) -> void:
	## The first win pays in permanent growth, once per profile. One rematch per boss at full world strength pays again; other repeats are for gear.
	var mine := b.credit.has(Net.my_id)
	bosses_down[b.type] = true
	if mine:
		stats.bosses += 1
		var first := not my_bosses.has(b.type)
		if first or (b.level >= 5.0 and not rematch.has(b.type)):
			if not first: rematch[b.type] = true; toast(Loc.t("Rematch won at full strength: permanent reward earned"), Color("ffd23f"))
			my_bosses[b.type] = true; owed += 1; give("heart"); later(3.5, offer_perk)
	else: toast(Loc.t("Your team won without you. Join the next fight to earn its rewards."), Color("9fe8ff"))
	banner.emit(Loc.f("{0} defeated", [Loc.t(Geo.BOSS_NAME[b.type])]), Loc.f("{0} of 6 world bosses down", [bosses_down.size()]), Color("ffd23f"))
	Sfx.play("victory", 0.0)
	later(9.0, func(): if tier() < 6: toast(Loc.f("The camp near {0} got tougher and richer. It is on your map.", [Loc.t(Geo.BOSS_NAME[b.type])]), Color("ff9f5a")))
	boss = null; boss_changed.emit()
	if bosses_down.size() >= 6 and not won:
		won = true
		later(6.0, func(): victory.emit())
	save()

func offer_perk() -> void:
	if owed <= 0: return
	var left := PERKS.keys().filter(func(k): return not k in perks)
	if left.is_empty(): owed = 0; return
	left.shuffle(); perk_offer.emit(left.slice(0, 3))

func add_perk(k: String) -> void:
	owed = maxi(owed - 1, 0)
	if owed > 0: later(2.0, offer_perk)
	perks.append(k); toast(Loc.f("Perk: {0}", [Loc.t(PERKS[k][0])]), Color("ffd23f"), "perk"); Sfx.play("pickup_rare", 0.0); touch(); save()

# ------------------------------------------------------------------ peers
func _peer_in(id: int) -> void:
	if not playing: return
	_add_puppet(id)
	toast(Loc.f("{0} joined", [name_of(id)]), Color("8dffb0"))
	Net.send_to(id, "build", [build_of(Net.my_id)])
	if Net.is_host: _send_world(id, true)

func _send_world(id: int, fresh: bool) -> void:
	Net.send_to(id, "world", [{"tod": World.I.tod, "bosses": bosses_down, "props": World.I.prop_sync(), "ids": Enemies.I.by_id.keys(), "loot": drops.shared_list(), "gone": drops.gone, "fresh": fresh}])
	Enemies.I.sync_to(id)
	Net.send_to(id, "wsync", [_state(true)])      # after the monsters: part of it belongs to the boss

var _ran_world := true            # we were the host until the last change
func _renumber() -> void:
	## Numbers belong to a room. Whatever is filed under ours has to move when it changes.
	if player == null or player.pid == Net.my_id: return
	var b := Enemies.I.boss
	if b:
		for c in [b.credit, b.saved.get("credit", {})]:
			var mine: bool = c.has(player.pid)
			c.clear()
			if mine: c[Net.my_id] = 0.0
	player.pid = Net.my_id

func _old_world() -> void:
	## Lets go of monsters and unsettled business that belong to a world we are leaving.
	Enemies.I.clear(); Combat.I.clear(); poi.settle(); poi.arcs = {}; drops.keep()
	if boss: boss = null; boss_changed.emit()

func _peer_out(id: int) -> void:
	if puppets.has(id):
		if Net.online: toast(Loc.f("{0} left", [puppets[id].pname]), Color("c9d1e0"))
		puppets[id].queue_free(); puppets.erase(id)
	peer_builds.erase(id)

func _add_puppet(id: int) -> void:
	if puppets.has(id) or not Net.peers.has(id): return
	var p := Puppet.new(); p.pid = id; p.pname = Net.peers[id].name; p.color = Net.peers[id].color
	World.I.get_parent().add_child(p); puppets[id] = p

func _state(full: bool) -> Dictionary:
	## What a guest needs to agree with the host, and to carry on if the host leaves. Times are sent as what is left, because every clock starts at a different moment.
	var d := {"tod": World.I.tod, "rain": World.I.rain_target, "en": Enemies.I.state(), "arc": poi.arcs}
	if full: d["open"] = poi.open_left()
	return d

func _apply_state(d: Dictionary) -> void:
	if absf(World.I.tod - d.tod) > 0.004: World.I.tod = d.tod
	World.I.rain_target = d.rain; Enemies.I.apply_state(d.en); poi.arcs = d.arc
	if d.has("open"): poi.apply_open(d.open)

func enter_room() -> void:
	## Called once connected while in the world.
	for id in puppets.keys(): puppets[id].queue_free()
	puppets.clear(); peer_builds.clear()
	for id in Net.peers: _add_puppet(id)
	_renumber(); _ran_world = Net.is_host
	if not Net.is_host: _old_world()
	Net.send_all("build", [build_of(Net.my_id)])

var _told := ""                 # the room whose welcome we have already read
func _on_world(_f: int, a: Array) -> void:
	var d: Dictionary = a[0]
	World.I.tod = d.tod
	bosses_down = d.bosses        # play in the host's world; your own save keeps its own progress
	World.I.apply_prop_sync(d.props)
	Enemies.I.keep_only(d.ids); drops.gone = d.gone; for l in d.loot: if not drops.shared.has(l[2]): drops.add(l[0], 0, [l[1]], l[2])
	if d.fresh and _told != Net.room: _told = Net.room; toast(Loc.f("{0} hosts this world: {1} of 6 bosses down", [name_of(Net.host_id), bosses_down.size()]), Color("9fe8ff"), "", Loc.t("Your own progress stays yours. Use a station to reach a friend."))
	changed.emit(); boss_changed.emit()

func _process(dt: float) -> void:
	if not playing or player == null: return
	stats.time += dt
	for f in marks.keys():
		marks[f].t -= dt
		if marks[f].t <= 0.0: marks.erase(f)
	for k in buff:
		if buff[k] > 0.0:
			buff[k] -= dt
			if buff[k] <= 0.0: recompute()
	if stat("wage") > 0.0:
		_wage += dt
		if _wage > 1.0: _wage -= 1.0; gold += 1
	_save_t -= dt
	if _save_t <= 0.0: _save_t = 20.0; save()
	if _build_dirty > 0.0:
		_build_dirty -= dt
		if _build_dirty <= 0.0: Net.send_all("build", [build_of(Net.my_id)])
	if Net.is_host and Net.online and not Net.peers.is_empty():
		_sync_t -= dt
		if _sync_t <= 0.0: _sync_t = 2.0; _sync_n += 1; Net.send_all("wsync", [_state(_sync_n % 5 == 0)])
	if Net.is_host and randf() < dt / 150.0: World.I.rain_target = 1.0 if World.I.rain_target < 0.5 and randf() < 0.4 else 0.0

func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_CLOSE_REQUEST and playing: save()
