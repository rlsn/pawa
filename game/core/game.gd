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
const HERO_COLORS := [Color("ff5a5f"), Color("2ec8e8"), Color("ffc93d"), Color("8a6ae0"), Color("39d98a"), Color("ff8a3d"), Color("ff6fc8"), Color("e8ecf4"), Color("3f5bd9"), Color("a8e05a"), Color("b8323f"), Color("3a3f52")]
const PERKS := {
	"cardio": ["Cardio", "+20% movement speed", {"speed": 0.2}], "legday": ["Leg Day", "+1 jump", {"jumps": 1}], 
	"vits": ["Vitamins", "+50 max HP", {"hp": 50}], "fiber": ["Fibre Internet", "+40% mana regen", {"regen": 0.4}], "thick": ["Thick Skin", "-20% damage taken", {"armor": 0.2}],
	"vamp": ["Night Shift", "Heal 2% of damage dealt", {"steal": 0.02}], "luck": ["Loyalty Card", "Shops, chests and gachapons roll one tier higher", {"luck": 1.0}], "insure": ["Life Insurance", "Cheat death once every 3 minutes", {"insure": 1}],
	"dash": ["Parkour Phase", "+1 dash charge, faster recharge", {"dashes": 1, "dash": 0.25}], "crit": ["Main Quest Energy", "+15% crit chance", {"crit": 0.15}],
	# the ones below change how you play. PerkFx does the work
	"ads": ["Targeted Ads", "Your shots curve toward monsters.", {}], "rubber": ["Bouncy Castle", "Your shots bounce off walls twice more, and hit 25% harder after every bounce.", {}],
	"bogo": ["Buy One, Get One", "Every third cast fires twice.", {}], "intern": ["Unpaid Intern", "A ghost follows you and repeats your shots for half the damage.", {}],
	"filing": ["Filing System", "Potentials never shuffle, and they recharge 30% faster.", {}], "commis": ["Commission", "Every kill refills a quarter of your mana and ends the recharge.", {}],
	"deadline": ["Deadline", "Below 35% HP, your powers fire twice as fast.", {}], "allin": ["All In", "You deal double damage. Your max HP is halved.", {}],
	"sever": ["Severance Package", "Monsters you kill explode and hurt the others.", {}], "static": ["Wool Socks", "Running charges you up. Every 25 m, lightning jumps to the nearest monsters.", {}],
	"frost": ["Air Conditioning", "Monsters within 7 m of you slowly freeze. Cold never slows you.", {}], "hotshoe": ["Hot Shoes", "Sprinting leaves a trail of fire. You can't be set on fire.", {}],
	"skip": ["Skip Intro", "Your dash becomes a teleport: twice as far, and straight through walls.", {}], "rush": ["Hit and Run", "Dashing through monsters hurts them. A kill gives the dash back.", {}],
	"refund": ["Return Policy", "Dash through enemy shots to send them back, harder.", {}], "landing": ["Hard Landing", "Landing from a height sends out a shockwave. The longer the fall, the bigger.", {}],
	"chute": ["Golden Parachute", "Hold jump to glide. In the air, mana refills twice as fast.", {}], "space": ["Social Distancing", "Enemy shots bend away from you. The ones that still hit hurt 30% more.", {}],
	"block": ["Ad Blocker", "Blocks one hit completely. Ready again 10 seconds later.", {}], "letter": ["Strongly Worded Letter", "Getting hit fires eight homing bolts at whoever is near.", {}],
	"copay": ["Copay", "Half of every hit is paid in coins, 2 for each HP.", {}], "style": ["Style Points", "Monsters you kill while in the air drop three times the coins.", {}],
	"soles": ["Rubber Soles", "Shock can't hurt you. Lightning that hits you, or nearly does, fills your mana instead.", {}], "rod": ["Lightning Rod", "In a thunderstorm, lightning goes for the monster nearest to you, twice as hard.", {}],
	"shots": ["Allergy Shots", "Toxic can't hurt you. Half of what it would have done heals you.", {}], "spf": ["SPF 5000", "Fire and lava can't hurt you, and burning monsters take 25% more damage from you.", {}],
	"umbrella": ["Umbrella", "Whatever falls from the sky bounces off: rain, acid, stars, lightning and lava. You never get wet or freeze in a blizzard.", {}], "chaser": ["Storm Chaser", "In any weather but clear skies you deal 25% more damage and run 15% faster.", {}],
	"second": ["Second Opinion", "Choose another perk now. Every boss gives you two from here on.", {}], "mystery": ["Mystery Box", "Gives you two random perks.", {}],
}
const META_PERKS := ["second", "mystery"]      # only about choosing perks, so they mean nothing in the practice room
const DRINKS := {
	"cola": ["Cherry Cola", "Restores 50% HP", Color("ff4d5e")], "brew": ["Cold Brew", "Full mana, triple regen for 8 s", Color("4d9dff")],
	"rage": ["Berserk Energy", "+60% damage for 12 s", Color("ffb02e")], "soup": ["Stone Soup", "Half damage taken for 12 s", Color("9aa7b8")],
}
const HEARTS := {"heart": ["Heart", "+25 max HP for good, and heals you to full", Color("ff6f8a")]}
const DRINK_KEYS := ["cola", "brew", "rage", "soup"]
const KEYS := {      # id -> [default physical key, label]. Players can change them in the settings.
	"fwd": [KEY_W, "Forward"], "left": [KEY_A, "Left"], "back": [KEY_S, "Back"], "right": [KEY_D, "Right"], "jump": [KEY_SPACE, "Jump"], "dash": [KEY_SHIFT, "Dash"], "run": [KEY_C, "Sprint on / off"],
	"use": [KEY_F, "Use"], "build": [KEY_E, "Powers"], "map": [KEY_M, "World map"], "ping": [KEY_G, "Signal your team"], "d0": [KEY_1, "Cherry Cola"], "d1": [KEY_2, "Cold Brew"], "d2": [KEY_3, "Berserk Energy"], "d3": [KEY_4, "Stone Soup"]}

# profile
var pname := "Player"
var color := 0
var look: Array = Look.fix([])      # outfit, hair, hat... see Look
var gold := 0
var inv := {}                  # module id -> count
var pots: Array = []           # spare potentials
var powers: Array[Power] = []
var drinks := {"cola": 2, "brew": 1, "rage": 0, "soup": 0}
var perks: Array = []
var owed := 0                  # perks you have earned but not chosen yet
var hearts := 0
var stations := {}
var bosses_down := {}          # this world's progress (the host's, in co-op)
var my_bosses := {}            # what this profile has personally beaten, and had its perk for
var sigs := {}                 # signature modules somebody in this world has picked up (the host's, in co-op)
var seen_mods := {}
var fresh := {}                # new since the editor was last looked at
var stats := {"kills": 0, "deaths": 0, "time": 0.0, "bosses": 0, "best": 0.0}
var won := false
var asc := 0                   # this world's ascension level, see Asc
var tut := {}                  # first-steps checklist, by id
var settings := {"sens": 1.0, "vol": 0.8, "music": 0.6, "quality": 2, "fov": 78.0, "name": "", "invert": false, "shake": 1.0, "lang": "", "uisize": 1, "numbers": true, "why": true, "full": true, "fps": false, "keys": {}}

# session
var player: Player
var puppets := {}              # peer id -> Puppet
var drops: Drops
var poi: Pois
var ui: Node
var playing := false
var ui_open := false
var typing := false            # writing in the chat: keys are letters
var buff := {"brew": 0.0, "rage": 0.0, "soup": 0.0}
var peer_builds := {}
var peer_perks := {}
var peer_powers := {}          # peer id -> [{pot, slots}, {pot, slots}], for looking at
var peer_score := {}           # peer id -> [kills, deaths, coins]
var _score := []; var _score_t := 0.0
var boss: Boss
var finds := {}                # modules picked up this run
var _picked := false
var _dummy := 0
var _save_t := 20.0
var _build_dirty := 0.0
var _pas := {}
var session := 0               # goes up whenever a run starts or ends; late callbacks check it
var found := {}                # facilities seen up close, by poi id
var _sync_t := 0.0
var _sync_n := 0

func _ready() -> void:
	reset_profile()
	load_save()
	if OS.has_feature("web"): _ask_caps()
	Net.on("drop", func(_f, a): spawn_drop(a[0], a[1], a[2], a[3] if a.size() > 3 else -1, a.size() > 4))
	Net.on("take", _on_take); Net.on("taken", _on_taken)
	Net.on("toastx", func(_f, a): toast(Loc.f(a[0], a.slice(1)), Color("ff6fc8")))      # sent as keys, read in your own language
	Net.on("look", _on_look)
	Net.on("build", _on_build); Net.on("score", _on_score)
	Net.on("prop", func(_f, a): World.I.break_prop(a[0], a[1], a[2], a[3], a[4]))
	Net.on("mark", _on_mark); Net.on("world", _on_world); Net.on("wsync", func(_f, a): if not Net.is_host: _apply_state(a[0]))
	Net.on("ps", func(f, a): if puppets.has(f): puppets[f]._ps(a[0]))
	Net.on("pcast", func(f, a): if puppets.has(f): puppets[f]._cast(a))
	Net.on("pdown", func(f, _a): if puppets.has(f): event(Loc.f("{0} is down! Hold {1} to help", [name_of(f), key_name("use")]), Color("ff7a7a")); Fx.boom(puppets[f].center(), 3.0, 0, Color("ff7a7a")))
	Net.on("resync", func(f, _a): if Net.is_host and playing: _send_world(f, false))
	Net.peer_in.connect(_peer_in); Net.peer_out.connect(_peer_out)
	Net.woke.connect(func(): if playing and not Net.is_host: Net.to_host("resync", []))      # messages may have been dropped while this tab slept
	Net.host_changed.connect(func():
		_renumber()
		if playing and Net.is_host: Enemies.I.take_over()
		elif playing and _ran_world: _old_world(); Net.to_host("resync", [])      # we were replaced while asleep: what we simulated since then never happened
		_ran_world = Net.is_host
		if playing and Net.online and Net.is_host: Net.tell(bosses_down.keys())
		if playing and Net.online: event(Loc.t("You are now hosting the world") if Net.is_host else Loc.f("{0} is now hosting", [name_of(Net.host_id)]), Color("9fe8ff")))

func reset_profile() -> void:
	gold = 0; inv = {"dmg": 1, "x2": 1, "bounce": 1}; pots = []; perks = []; owed = 0; hearts = 0; stations = {}; bosses_down = {}; my_bosses = {}; sigs = {}; seen_mods = {}; won = false; tut = {}; found = {}; asc = 0
	drinks = {"cola": 2, "brew": 1, "rage": 0, "soup": 0}
	stats = {"kills": 0, "deaths": 0, "time": 0.0, "bosses": 0, "best": 0.0}
	powers = [Power.new(Mods.starter_potential(false), ["", "", "spark", "spark"]), Power.new(Mods.starter_potential(true), ["nade"])]
	finds = {}; _picked = false; _dummy = 0
	for s in STARTERS: seen_mods[s] = true

func save() -> void:
	if practice: return
	if room_key == "": _write(SAVE, _pack()); return
	var all := _rooms(); all[room_key] = {"t": Time.get_unix_time_from_system(), "p": JSON.parse_string(_pack())}
	while all.size() > 6: var old: String = all.keys().reduce(func(a, b): return a if all[a].t < all[b].t else b); all.erase(old)
	_write(room_save, JSON.stringify(all))
	_solo.settings = settings; _solo.color = color; _solo.look = look; _write(SAVE, JSON.stringify(_solo))      # the solo game waits, only your settings move on

func _write(path: String, t: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f: f.store_string(t)

## Every room is its own run: you walk in with nothing, and your solo game is put aside until you leave.
## Dropping out and rejoining the same room gives you back what you had there.
var room_save := "user://rooms.json"
const ROOM_KEEP := 86400.0      # seconds a left room is remembered, because codes get used again
var room_key := ""
func _rooms() -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(room_save)) if FileAccess.file_exists(room_save) else null; var out := {}; var now := Time.get_unix_time_from_system()
	if d is Dictionary: for k in d: if d[k] is Dictionary and d[k].get("p") is Dictionary and now - float(d[k].get("t", 0)) < ROOM_KEEP: out[k] = d[k]
	return out
var _solo := {}

func enter_room_profile(code: String) -> bool:
	## True when you have been in this room before.
	if room_key == code: return true
	if room_key == "": poi.refund_all(); drops.bank(); save(); _solo = JSON.parse_string(_pack())
	var steps := tut.duplicate(); var all := _rooms(); var back: bool = all.has(code) and int(all[code].p.get("asc", 0)) == Net.asc      # codes get used again: another level is another room
	room_key = code; fresh = {}
	if back: _swap(JSON.stringify(all[code].p))
	else: reset_profile(); tut = steps
	asc = Net.asc; save(); return back

func leave_room_profile() -> void:
	if room_key == "": return
	poi.refund_all(); save(); room_key = ""; _swap(JSON.stringify(_solo)); _solo = {}; fresh = {}; new_world()

func _swap(t: String) -> void:
	## Another profile, same person: settings and colour stay.
	var s := settings.duplicate(); var c := color; var l := look; _unpack(t); settings = s; color = c; look = l

func new_game(level := 0) -> void: reset_profile(); asc = clampi(level, 0, Asc.TOP); fresh = {}; new_world(); save()
func new_world() -> void:
	bosses_down = {}; drops.clear(); poi.reset(); Enemies.I.reset(); World.I.reset_props()

func _pack() -> String:
	return JSON.stringify({"v": 1, "color": color, "look": look, "gold": gold + (drops.loose() if drops else 0) + (poi.loose() if poi else 0), "inv": inv, "pots": pots, "powers": powers.map(func(p): return p.to_save()), "drinks": drinks, "perks": perks, "owed": owed, "hearts": hearts,
		"stations": stations, "bosses": my_bosses, "sigs": sigs, "seen": seen_mods, "stats": stats, "won": won, "asc": asc, "tut": tut, "found": found, "settings": settings})

func has_save() -> bool: return stats.time > 5.0

func load_save() -> void:
	if not FileAccess.file_exists(SAVE): return
	_unpack(FileAccess.get_file_as_string(SAVE))

func _unpack(t: String) -> void:
	var d = JSON.parse_string(t)
	if not d is Dictionary or not d.has("powers"): return
	for k in settings: settings[k] = d.get("settings", {}).get(k, settings[k])
	color = clampi(int(d.get("color", 0)), 0, HERO_COLORS.size() - 1); look = Look.fix(d.get("look", [])); gold = int(d.get("gold", 0)); perks = d.get("perks", []); owed = int(d.get("owed", 0)); asc = clampi(int(d.get("asc", 0)), 0, Asc.TOP); hearts = int(d.get("hearts", 0)); won = d.get("won", false) and d.get("bosses", {}).size() >= Geo.ARENAS.size()
	var gone := perks.filter(func(k): return not PERKS.has(k)); perks = perks.filter(func(k): return PERKS.has(k)); owed += gone.size()      # a perk that no longer exists is a new choice
	inv = {}
	for k in d.inv: if not Mods.get_mod(k).is_empty(): inv[k] = int(d.inv[k])
	pots = d.get("pots", []).map(_fix_pot)
	powers = []
	for p in d.powers: powers.append(Power.new(_fix_pot(p.pot), p.slots.map(func(s): return s if s is String and (s == "" or not Mods.get_mod(s).is_empty()) else "")))
	for k in drinks: drinks[k] = int(d.get("drinks", {}).get(k, 0))
	stations = d.get("stations", {}); my_bosses = d.get("bosses", {}); tut = d.get("tut", {}); bosses_down = my_bosses.duplicate(); seen_mods = d.get("seen", {})
	found = d.get("found", {})
	sigs = d.get("sigs", {})
	if not d.has("sigs"):      # a game from before there was only one of each: what you own is yours, the others can still drop
		for b in BossDB.B: var g: String = BossDB.B[b].sig; if inv.has(g) or powers.any(func(p): return g in p.slots): sigs[g] = true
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
	if OS.has_feature("web"): var n := OS.get_keycode_string(k as Key); return str(caps.get("Key" + n, n)).to_upper() if n.length() == 1 else n
	if DisplayServer.get_name() != "headless": var l := DisplayServer.keyboard_get_label_from_physical(k as Key); if l != KEY_NONE: k = l
	return OS.get_keycode_string(k as Key)
var caps := {}      # in a browser: what each letter key types, as far as the browser tells
func _ask_caps() -> void:
	JavaScriptBridge.eval("navigator.keyboard?.getLayoutMap?.().then(m=>{window.PAWA_KEYS=JSON.stringify(Object.fromEntries(m))}).catch(()=>{})", true)
	await get_tree().create_timer(1.0).timeout
	var d = JSON.parse_string(str(JavaScriptBridge.eval("window.PAWA_KEYS||'{}'", true))); if not d is Dictionary: return
	for k in d: if str(d[k]).length() == 1 and str(d[k]).unicode_at(0) < 128: caps[k] = d[k]      # Cyrillic and the like: the Latin letter is on the key as well
	changed.emit()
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
	puppets.clear(); peer_builds.clear(); peer_perks.clear(); marks.clear()
	for k in buff: buff[k] = 0.0
	if boss: boss = null; boss_changed.emit()

func later(t: float, f: Callable) -> void:
	## Runs f after t seconds of play, unless the run it belongs to is over by then.
	var s := session
	get_tree().create_timer(t, false).timeout.connect(func(): if s == session and playing: f.call())

# ------------------------------------------------------------------ practice room
## Every module and potential for free, targets on demand, and nothing you do is kept.
var practice := false
var immortal := true
var _keep := {}
var _hits: Array = []          # [time, damage] of the last seconds
var dps_now := 0.0; var dps_best := 0.0
var _ends: Array = []          # [age, hit something, fell short of the target] for every shot that ended lately
var _held := [99.0, 99.0]      # since each power was last fired
var _busy := 0.0               # seconds of holding the trigger without a break
var _dry := [false, false]     # has it run out of mana since then
var group: Array = []          # the five dummies standing together

func enter_practice() -> void:
	poi.refund_all(); drops.bank(); save(); _keep = {"save": _pack(), "fresh": fresh.duplicate()}; practice = true; immortal = true; _hits = []; dps_now = 0.0; dps_best = 0.0; lab_reset()
	Mods.get_mod("spark"); inv = {}; pots = []; perks = []; owed = 0; fresh = {}; bosses_down = {}; gold = 0; asc = 0
	for id in Mods.order: if not Mods.db[id].get("hidden", false): inv[id] = 1
	for k in drinks: drinks[k] = 9

func leave_practice() -> void:
	if not practice: return
	practice = false; for k in buff: buff[k] = 0.0
	_swap(_keep.save); fresh = _keep.fresh; save()

func target(id: String) -> void:
	## Put something to shoot at in front of the player. Bosses get their own arena.
	var p := player.global_position + player.aim_flat() * 13.0
	if BossDB.B.has(id):
		clear_targets(); for a in Geo.ARENAS: if a.boss == id: p = Vector3(a.p.x, World.I.height(a.p.x, a.p.y), a.p.y)
		var at := p + Vector3(0, 0, 30); at.y = World.I.height(at.x, at.z) + 0.4; player.teleport(at); player.yaw = 0.0; player.pitch = 0.0; Enemies.I.spawn("boss:" + id, p, 0.0); return
	p.y = World.I.height(p.x, p.z); if EnemyDB.E[id].ai == "fly": p.y += 4.0
	if id == "dummy": Enemies.I.spawn("dummy", p, 0.0, -1, [""]); Fx.shell(p + Vector3.UP, 3.0, Color.WHITE, 0.3); return
	Enemies.I.spawn(id, p, 1.5)

func clear_targets() -> void: Enemies.I.clear(); group = []; boss = null; boss_changed.emit()

func target_group() -> void:
	## Five dummies close together, placed the way the group number in the editor assumes.
	clear_targets(); lab_reset(); var f := player.aim_flat(); var r := f.cross(Vector3.UP).normalized()
	for q in Power.PACK:
		var p: Vector3 = player.global_position + f * (Power.RANGE + q.y) + r * q.x; p.y = World.I.height(p.x, p.z); group.append(Enemies.I.spawn("dummy", p, 0.0, -1, [""]))
	Fx.shell(group[0].center(), 4.0, Color.WHITE, 0.3)

func lab_reset() -> void: _ends = []; _hits = []; _busy = 0.0; _held = [99.0, 99.0]; _dry = [false, false]; dps_now = 0.0; dps_best = 0.0
func lab_end(hit: bool, from: Vector3, faded: Vector3) -> void:
	## faded: where a shot ran out, if it did. Short of the nearest target means out of range, past it means a miss.
	var t := Combat.I.nearest(from, 200.0, 0, {}) if not hit and faded.is_finite() else null
	_ends.append([0.0, hit, t != null and from.distance_to(faded) < from.distance_to(t.center()) - 1.0])
func lab_cast(i: int, pw: Power) -> void: _held[i] = 0.0; _dry[i] = _dry[i] or pw._starved

func in_group() -> bool: return group.size() == Power.PACK.size() and group.all(func(e): return is_instance_valid(e) and not e.dead)
func expected() -> float:
	## What the editor promises for the powers you are firing, against what stands there.
	var n := 0.0
	for i in 2: if _held[i] < 2.5: var s: Dictionary = powers[i].sustained(); n += s.pack if in_group() else s.dmg
	return n

func gap() -> String:
	## Why the measured number is not the promised one, or nothing. Only says what was seen happening.
	var want := expected(); if want < 1.0 or _busy < 3.0: return ""
	var r := dps_now / want; if r > 0.8 and r < 1.25: return ""
	var sky := Weather.I.here != "clear"
	var shots := maxf(_ends.size(), 1.0); var far := _ends.filter(func(q): return q[2]).size() / shots; var off := _ends.filter(func(q): return not q[1]).size() / shots
	if r <= 0.8:
		if far > 0.25: return "range"
		if sky: return "sky"
		if off > 0.25: return "miss"
		if boss or Enemies.I.units.any(func(e): return not e.is_dummy()): return "armor"
		return "apart" if in_group() else "luck"
	if sky: return "sky"
	if Enemies.I.units.any(func(e): return e.frozen or e.st & (Mods.WET | Mods.ICE)): return "combo"
	for i in 2: if _held[i] < 2.5 and not _dry[i] and powers[i].sustained().keep < 0.9: return "fresh"
	if Combat.I.zones.any(func(z): return z.c.team == 0 and z.kind in ["fire", "tox"]): return "ground"
	return "near" if Enemies.I.units.size() > 1 and not in_group() else "luck"

func _measure(dt: float) -> void:
	for i in 2: _held[i] += dt; if _held[i] > 2.5: _dry[i] = false
	_busy = _busy + dt if minf(_held[0], _held[1]) < 2.5 and not ui_open else 0.0
	for q in _ends: q[0] += dt
	_ends = _ends.filter(func(q): return q[0] < 4.0)
	for h in _hits: h[0] += dt
	_hits = _hits.filter(func(h): return h[0] < 4.0); var sum := 0.0; var old := 1.0
	for h in _hits: sum += h[1]; old = maxf(old, h[0])
	dps_now = sum / old; if old > 2.0: dps_best = maxf(dps_best, dps_now)
# ------------------------------------------------------------------ stats
func recompute() -> void:
	_pas = {}
	for p in powers:
		var d := p.passives()
		for k in d: _pas[k] = _pas.get(k, 0.0) + d[k]
	for k in perks:
		if PERKS.has(k): for s in PERKS[k][2]: _pas[s] = _pas.get(s, 0.0) + PERKS[k][2][s]
	for p in powers: if p.tidy != has("filing"): p.tidy = has("filing"); p.reset()
	if powers.size() == 2: powers[0].other = powers[1].slots; powers[1].other = powers[0].slots
	for p in powers: p.regen_mult = (1.0 + stat("regen")) * (3.0 if buff.brew > 0.0 else 1.0); p.boost = {"dm": dmg_mult(), "crit": stat("crit")}
	if player: player.max_hp = max_hp(); player.hp = minf(player.hp, player.max_hp)

func stat(k: String) -> float: return _pas.get(k, 0.0)
func has(k: String) -> bool: return k in perks
func has_perk(id: int, k: String) -> bool: return k in (perks if player and id == player.pid else peer_perks.get(id, []))
func max_hp() -> float: return (100.0 + hearts * 25.0 + stat("hp")) * (0.5 if has("allin") else 1.0) * Asc.body()
func dmg_mult() -> float: return (1.0 + stat("dmg")) * (1.6 if buff.rage > 0.0 else 1.0) * (2.0 if has("allin") else 1.0) * (1.25 if chasing() else 1.0)
func chasing() -> bool: return has("chaser") and Weather.I.here != "clear"
func shot_add() -> Dictionary:
	## What perks do to every shot you fire. It travels with the cast, so everyone sees the same thing.
	var a := {}
	if has("ads"): a.home = 5.5
	if has("rubber"): a.bounce = 2
	return a
func tier() -> int: return bosses_down.size()
func finale_locked() -> bool: return bosses_down.size() < Geo.ARENAS.size() - 1 and not bosses_down.has("algorithm")
func boss_locked(k: String) -> bool: return k == "algorithm" and finale_locked()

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
	Fx.shell(a[0], 2.5, HERO_COLORS[(color if mine else Net.peers.get(f, {}).get("color", 0)) % HERO_COLORS.size()], 0.5); Sfx.play("horn" if a[1] == "help" and not mine else "ui", -10.0 if a[1] == "help" else -4.0, 1.4)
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
func my_build() -> Array: return [build_of(Net.my_id), perks, powers.map(func(p): return {"pot": p.pot, "slots": p.slots})]
func _on_build(f: int, a: Array) -> void:
	## From another player, perhaps a stranger: only what fits is kept.
	if a.size() < 2 or not a[0] is Array or not a[1] is Array: return
	peer_builds[f] = a[0].slice(0, 2).map(_known); peer_perks[f] = a[1].slice(0, 200).filter(func(k): return k is String and PERKS.has(k)); var l := []
	if a.size() > 2 and a[2] is Array: for q in a[2].slice(0, 2): if q is Dictionary and q.get("pot") is Dictionary and q.pot.has_all(["name", "rar", "cap", "delay", "rech", "mana", "regen", "casts", "spread", "shuffle", "always", "affix"]) and q.get("slots") is Array and _plain(q.pot): l.append({"pot": q.pot, "slots": _known(q.slots)})
	peer_powers[f] = l
static func _known(l) -> Array: return l.slice(0, 40).filter(func(s): return s is String and (s == "" or not Mods.get_mod(s).is_empty())) if l is Array else []
static func _plain(p: Dictionary) -> bool: return ["rar", "cap", "delay", "rech", "mana", "regen", "casts", "spread"].all(func(k): return (p[k] is int or p[k] is float) and is_finite(p[k])) and p.name is String and p.name.length() < 60
func _on_score(f: int, a: Array) -> void: if a.size() == 3 and a.all(func(n): return n is int): peer_score[f] = a

func event(t: String, c: Color) -> void:
	## News about the room and the people in it. It goes in the chat feed, where you can scroll back to it by opening the chat.
	if Net.online: ui.chat.note(t, c)
	else: toast(t, c)
func toast(t: String, c := Color.WHITE, icon := "", sub := "") -> void: toast_added.emit(t, c, icon, sub)
func did(k: String) -> void: tut[k] = true
func is_find(id: String) -> bool: return finds.has(id) or not id in STARTERS      # picked up out there, not part of the starting kit
func picked_up() -> void: _picked = true; if stats.kills >= 3: did("kill")

# ------------------------------------------------------------------ inventory
func add_mod(id: String, n := 1, quiet := false) -> void:
	if practice: return      # there is always one more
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
	if practice: return true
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
		pots.append(it.pot); toast(Loc.f("Potential: {0}", [Loc.pot(it.pot.name)]), Mods.RARITY_COLOR[it.pot.rar], Icons.pot(it.pot)); Sfx.play("pickup_rare", -4.0); changed.emit()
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
	if not practice: drinks[k] -= 1
	Sfx.play("drink", -2.0)
	match k:
		"cola": player.heal(player.max_hp * 0.5, true)
		"brew": buff.brew = 8.0; for p in powers: p.mana = p.pot.mana; p.wait_rech = 0.0
		_: buff[k] = 12.0
	Fx.shell(player.center(), 2.4, DRINKS[k][2], 0.4)
	touch()

# ------------------------------------------------------------------ loot
var _lid := randi() << 6
func loot_id() -> int: _lid += 64; return (Net.my_id << 44) | _lid      # room for 64 items in one go

func host_drop(pos: Vector3, items: Array, g: int) -> void: Net.cast_all("drop", [pos, g, items, loot_id()])

func spawn_drop(pos: Vector3, g: int, items: Array, base: int, thrown := false) -> void:
	## Items are shared: everyone sees the same ones, and whoever touches one first has it. Coins are not
	## worth a fight, so everybody nearby gets their own.
	if player == null: return
	for it in items: if it is String: sigs.erase(it.substr(2))      # thrown away: if it gets lost, the boss has it again
	drops.add(pos, int(g * (1.0 + stat("gold"))) if player.global_position.distance_to(pos) < 95.0 else 0, items, base, thrown)

func throw_item(it) -> void:
	var p := player.center() + player.aim_flat() * 1.8
	Net.cast_all("drop", [p, 0, [it], loot_id(), true])

func _on_take(from: int, a: Array) -> void:       # host arbitrates shared items
	if not Net.is_host: return
	if drops.gone.has(a[0]): Net.send_to(from, "taken", [a[0], drops.gone[a[0]]])      # decided before, but the answer got lost
	else: Net.cast_all("taken", [a[0], from])
func _on_taken(_f: int, a: Array) -> void: drops.taken(a[0], a[1])

func on_hit(crit: bool, dmg: float, e: Node3D = null) -> void:
	if e and e.is_dummy(): _dummy += 1; if _dummy > 1: did("dummy")
	if tut.has("lab") and not ui_open: did("test")
	hitmark.emit(crit); if practice: _hits.append([0.0, dmg])
	stats.best = maxf(stats.best, dmg)
	var st: float = stat("steal") + Weather.K[Weather.I.here].get("bite", 0.0)
	if st > 0.0: player.heal(dmg * st, false)

func on_kill(e: Enemy, by: int) -> void:
	if by == Net.my_id:
		stats.kills += 1; Sfx.play("kill", -9.0); if stats.kills >= 3 and _picked: did("kill")
		if player: player.fx.killed(e)
	if e.boss: _boss_dead(e)

# ------------------------------------------------------------------ bosses
func boss_started(b: Boss) -> void:
	boss = b
	banner.emit(Loc.t(Geo.BOSS_NAME[b.type]), Loc.t(Geo.BOSS_SUB[b.type]), b.rig.glow); did("boss")
	boss_changed.emit()

func boss_fled(b: Boss) -> void:
	event(Loc.f("{0} got bored and left", [Loc.t(Geo.BOSS_NAME[b.type])]), Color("c9d1e0")); boss = null; boss_changed.emit()

func sig_left(type: String) -> bool:
	## Whether a boss still has its signature to drop: nobody picked it up yet, and it is not lying around either.
	var g: String = BossDB.B[type].sig
	return not sigs.has(g) and not drops.items.any(func(o): return o.it is String and o.it == "m:" + g)

func modules_owned() -> int:
	var n := 0
	for k in inv: n += inv[k]
	for p in powers: n += p.slots.filter(func(s): return s != "").size()
	return n

func _boss_dead(b: Boss) -> void:
	if practice: banner.emit(Loc.f("{0} defeated", [Loc.t(Geo.BOSS_NAME[b.type])]), "", Color("ffd23f")); boss = null; boss_changed.emit(); return
	var first := not bosses_down.has(b.type)
	var mine: bool = not my_bosses.has(b.type) and (first or b.credit.has(Net.my_id) or player.global_position.distance_to(b.global_position) < 160.0)      # each boss pays everyone one perk, once
	if mine: my_bosses[b.type] = true; Count.say("boss", {"b": b.type, "t": int(stats.time / 60.0), "mods": modules_owned()})      # how long it took and what they had by then
	bosses_down[b.type] = true; stats.bosses += 1; Net.tell(bosses_down.keys())
	banner.emit(Loc.f("{0} defeated", [Loc.t(Geo.BOSS_NAME[b.type])]), Loc.f("{0} of {1} world bosses down", [bosses_down.size(), Geo.ARENAS.size()]), Color("ffd23f"))
	Sfx.play("victory", 0.0); if Net.online: event(Loc.f("{0} defeated", [Loc.t(Geo.BOSS_NAME[b.type])]), Color("ffd23f"))
	later(9.0, func(): if tier() < Geo.ARENAS.size(): toast(Loc.f("The camp near {0} got tougher and richer. It is on your map.", [Loc.t(Geo.BOSS_NAME[b.type])]), Color("ff9f5a")))
	boss = null; boss_changed.emit()
	if mine:
		owed += 2 if has("second") else 1; offer(3.5)
	if bosses_down.size() >= Geo.ARENAS.size() and not won:
		won = true
		later(6.0, func(): victory.emit())
	save()

func perks_left() -> Array: var l := PERKS.keys().filter(func(k): return not k in perks); l.shuffle(); return l
func offer(delay: float) -> void:
	## Shows three tickets as long as you have a choice coming.
	if owed > 0 and not practice: later(delay, _offer)
func _offer() -> void:
	if owed <= 0 or not playing or practice or ui.over.visible: return      # closing what is open asks again
	var l := perks_left()
	if l.is_empty(): owed = 0
	else: perk_offer.emit(l.slice(0, 3))

func choose_perk(k: String) -> void:
	owed = maxi(owed - 1, 0); add_perk(k)
	if k == "second": owed += 1
	if k == "mystery": for q in perks_left().filter(func(x): return x != "second").slice(0, 2): add_perk(q)
	save()

func toggle_perk(k: String) -> void:      # practice room
	if k in perks: perks.erase(k)
	else: perks.append(k)
	touch()
func add_perk(k: String) -> void:
	perks.append(k); toast(Loc.f("Perk: {0}", [Loc.t(PERKS[k][0])]), Color("ffd23f"), OverUi.icon(k), Loc.t(PERKS[k][1])); Sfx.play("pickup_rare", 0.0); touch(); save()

# ------------------------------------------------------------------ peers
func _peer_in(id: int) -> void:
	if not playing: return
	_add_puppet(id)
	event(Loc.f("{0} joined", [name_of(id)]), Color("8dffb0"))
	Net.send_to(id, "build", my_build()); Net.send_to(id, "score", _my_score()); send_look(id)
	if Net.is_host: _send_world(id, true)

func _send_world(id: int, fresh: bool) -> void:
	Net.send_to(id, "world", [{"tod": World.I.tod, "bosses": bosses_down, "sigs": sigs, "props": World.I.prop_sync(), "ids": Enemies.I.by_id.keys(), "loot": drops.shared_list(), "gone": drops.gone, "camps": Enemies.I.camp_sync(), "shops": poi.shop_sync(), "fresh": fresh}])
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
	Enemies.I.clear(); Combat.I.clear(); poi.refund_all(); poi.arcs = {}; drops.keep()
	if boss: boss = null; boss_changed.emit()

func _peer_out(id: int) -> void:
	if puppets.has(id):
		if Net.online: event(Loc.f("{0} left", [puppets[id].pname]), Color("c9d1e0"))
		puppets[id].queue_free(); puppets.erase(id)
	for d in [peer_builds, peer_perks, peer_powers, peer_score]: d.erase(id)

func _add_puppet(id: int) -> void:
	if puppets.has(id) or not Net.peers.has(id): return
	var p := Puppet.new(); p.pid = id; p.pname = Net.peers[id].name; p.color = Net.peers[id].color; p.look = Net.peers[id].get("look", [])
	World.I.get_parent().add_child(p); puppets[id] = p

func _state(full: bool) -> Dictionary:
	## What a guest needs to agree with the host, and to carry on if the host leaves. Times are sent as what is left, because every clock starts at a different moment.
	var d := {"tod": World.I.tod, "en": Enemies.I.state(), "arc": poi.arcs}
	if full: d["open"] = poi.open_left(); d["wx"] = Weather.I.sync()
	return d

func _apply_state(d: Dictionary) -> void:
	if absf(World.I.tod - d.tod) > 0.004: World.I.tod = d.tod
	Enemies.I.apply_state(d.en); poi.arcs = d.arc
	if d.has("open"): poi.apply_open(d.open); Weather.I.apply(d.wx)

func enter_room() -> void:
	## Called once connected while in the world.
	for id in puppets.keys(): puppets[id].queue_free()
	puppets.clear(); for d in [peer_builds, peer_perks, peer_powers, peer_score]: d.clear()
	for id in Net.peers: _add_puppet(id)
	_renumber(); _ran_world = Net.is_host
	if not Net.is_host: _old_world()
	Net.send_all("build", my_build()); Net.send_all("score", _my_score()); send_look(0); Net.tell(bosses_down.keys())

func _my_score() -> Array: return [int(stats.kills), int(stats.deaths), gold]

func send_look(id: int) -> void:      # 0: everyone
	if id == 0: Net.send_all("look", [color, look])
	else: Net.send_to(id, "look", [color, look])

func _on_look(f: int, a: Array) -> void:
	if not Net.peers.has(f) or a.size() < 2: return
	var c := posmod(int(a[0]), HERO_COLORS.size()); var l := Look.fix(a[1]); Net.peers[f].color = c; Net.peers[f].look = l
	if puppets.has(f): puppets[f].restyle(c, l)

var _told := ""                 # the room whose welcome we have already read
func _on_world(_f: int, a: Array) -> void:
	var d: Dictionary = a[0]
	World.I.tod = d.tod
	sigs = d.sigs; bosses_down = d.bosses        # play in the host's world; your own save keeps its own progress
	World.I.apply_prop_sync(d.props)
	Enemies.I.keep_only(d.ids); drops.agree(d.loot, d.gone); poi.apply_shops(d.shops); Enemies.I.apply_camps(d.camps)
	if d.fresh and _told != Net.room: _told = Net.room; toast(Loc.f("{0} hosts this world: {1} of {2} bosses down", [name_of(Net.host_id), bosses_down.size(), Geo.ARENAS.size()]), Color("9fe8ff"), "", Loc.t("Use a station to reach a friend."))
	changed.emit(); boss_changed.emit()

var _beat := 60.0
func count_play() -> void:
	_beat = 60.0; var before: float = _solo.get("stats", {}).get("time", 0.0) if room_key != "" else stats.time
	Count.say("play", {"m": "practice" if practice else ("solo" if not Net.online else ("host" if Net.is_host else "join")), "old": before > 60.0})

func _process(dt: float) -> void:
	if not playing or player == null: return
	stats.time += dt; _beat -= dt
	if _beat <= 0.0: _beat = 60.0; Count.say("beat", {"m": "practice" if practice else ("coop" if Net.online else "solo")})
	if practice: _measure(dt); player.god = immortal
	for f in marks.keys():
		marks[f].t -= dt
		if marks[f].t <= 0.0: marks.erase(f)
	for k in buff:
		if buff[k] > 0.0:
			buff[k] -= dt
			if buff[k] <= 0.0: recompute()
	_save_t -= dt
	if _save_t <= 0.0: _save_t = 20.0; save()
	if _build_dirty > 0.0:
		_build_dirty -= dt
		if _build_dirty <= 0.0: Net.send_all("build", my_build())
	if Net.is_host and Net.online and not Net.peers.is_empty():
		_sync_t -= dt
		if _sync_t <= 0.0: _sync_t = 2.0; _sync_n += 1; Net.send_all("wsync", [_state(_sync_n % 5 == 0)])
	_score_t -= dt
	if _score_t <= 0.0 and Net.online:      # shown on the name card
		_score_t = 1.0; var s := _my_score()
		if s != _score: _score = s; Net.send_all("score", s)

func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_CLOSE_REQUEST and playing: save()
