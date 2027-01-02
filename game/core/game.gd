extends Node
## Player profile, shared world progress, loot and the glue between systems.

signal changed                 # inventory, gold, powers
signal toast_added(text: String, col: Color, icon: String, sub: String)
signal lang_changed
signal banner(title: String, sub: String, col: Color)
signal hitmark(crit: bool)
signal killmark(big: bool)
signal touched(el: int)        # it took on an element or was pushed, but it was not hurt
signal victory
signal boss_changed

const SAVE := "user://pawa_save.json"      # from before there were worlds
var kit := []                  # what this world started you with
const HERO_COLORS := [Color("ff5a5f"), Color("2ec8e8"), Color("ffc93d"), Color("8a6ae0"), Color("39d98a"), Color("ff8a3d"), Color("ff6fc8"), Color("e8ecf4"), Color("3f5bd9"), Color("a8e05a"), Color("b8323f"), Color("3a3f52")]
const PERKS := {
	"cardio": ["Cardio", "+20% movement speed", {"speed": 0.2}], "legday": ["Leg Day", "+1 jump", {"jumps": 1}], 
	"vits": ["Vitamins", "+50 max HP", {"hp": 50}], "fiber": ["Fibre Internet", "+40% mana regen", {"regen": 0.4}], "thick": ["Thick Skin", "-20% damage taken", {"armor": 0.2}],
	"vamp": ["Night Shift", "Heal 2% of damage dealt, up to 10% of your max HP a second", {"steal": 0.02}], "luck": ["Loyalty Card", "Modules, potentials and hearts from shops, chests and gachapons have a 1 in 3 chance to be one tier rarer", {"luck": 1.0}], "insure": ["Life Insurance", "Cheat death once every 3 minutes", {"insure": 1}],
	"dash": ["Parkour Phase", "+1 dash charge, faster recharge", {"dashes": 1, "dash": 0.25}], "crit": ["Main Quest Energy", "+15% crit chance", {"crit": 0.15}],
	# the ones below change how you play. PerkFx does the work
	"ads": ["Targeted Ads", "Your shots curve toward monsters.", {}], "rubber": ["Bouncy Castle", "Your shots bounce off walls twice more, and hit 25% harder after every bounce.", {}],
	"bogo": ["Buy One, Get One", "Every third cast fires twice.", {}], "intern": ["Unpaid Intern", "A ghost follows you and repeats your shots for half the damage.", {}],
	"buffet": ["All You Can Eat", "Modules with charges never run out. Those that have used some up have all of them again at once.", {}],
	"filing": ["Filing System", "Potentials never shuffle, and they recharge 30% faster.", {}], "commis": ["Commission", "Every kill refills a quarter of your mana and ends the recharge.", {}],
	"deadline": ["Deadline", "Below 35% HP, your powers fire twice as fast.", {}], "allin": ["All In", "You deal double damage. Your max HP is halved.", {}],
	"sever": ["Severance Package", "Monsters you kill explode and hurt the others.", {}], "static": ["Wool Socks", "Running charges you up. Every 25 m, lightning jumps to the nearest monsters.", {}],
	"frost": ["Air Conditioning", "Monsters within 7 m of you slowly freeze. Cold never slows you.", {}], "hotshoe": ["Hot Shoes", "Sprinting leaves a trail of fire. You can't be set on fire.", {}],
	"skip": ["Skip Intro", "Your dash becomes a teleport: twice as far, and straight through walls.", {}], "rush": ["Hit and Run", "Dashing through monsters hurts them. A kill gives the dash back.", {}],
	"refund": ["Return Policy", "Dash through enemy shots to send them back, harder.", {}], "landing": ["Hard Landing", "Landing from a height sends out a shockwave. The longer the fall, the bigger.", {}],
	"chute": ["Golden Parachute", "Hold jump to glide. In the air, mana refills twice as fast.", {}], "space": ["Social Distancing", "Enemy shots bend away from you. The ones that still hit hurt 30% more.", {}],
	"block": ["Ad Blocker", "Blocks one hit completely. Ready again 10 seconds later.", {}], "letter": ["Strongly Worded Letter", "Getting hit fires eight homing bolts at whoever is near.", {}],
	"copay": ["Copay", "Half of every hit is paid in coins, 2 for each HP.", {}], "style": ["Style Points", "Monsters you kill while in the air drop three times the coins.", {}],
	"soles": ["Rubber Soles", "A hit with shock in it can't hurt you, whatever else is in it. Lightning that hits you, or nearly does, fills your mana instead.", {}], "rod": ["Lightning Rod", "In a thunderstorm, lightning goes for the monster nearest to you, twice as hard.", {}],
	"shots": ["Allergy Shots", "Toxic can't hurt you. Half of what it would have done heals you.", {}], "spf": ["SPF 5000", "Fire and lava can't hurt you, and burning monsters take 25% more damage from you.", {}],
	"umbrella": ["Umbrella", "Whatever falls from the sky bounces off: rain, acid, stars, lightning and lava. What it leaves on the ground still hurts. You never get wet or freeze in a blizzard.", {}], "chaser": ["Storm Chaser", "In any weather but clear skies you deal 25% more damage and run 15% faster.", {}],
	# these take two, see Team
	"project": ["Group Project", "A monster that you and a teammate have both just hurt takes 25% more damage from both of you.", {}], "cooler": ["Water Cooler", "Lightning does double damage to monsters that another player has soaked. It works for both of you.", {}],
	"chem": ["Team Chemistry", "When your element meets a different one that a teammate put on a monster, it bursts: half of your damage again, to it and everything near it.", {}], "potluck": ["Potluck", "Whatever heals you also heals every teammate within 25 m, half as much. That goes for drinks, too.", {}],
	"budget": ["Shared Budget", "Whenever you or a teammate kills a monster, everybody near you gets 15% of their mana back.", {}], "five": ["High Five", "Dash through a teammate, and you both deal 50% more damage for 6 seconds. Ready again 10 seconds later.", {}],
	"aid": ["First Aid", "You pick teammates up three times as fast and from twice as far, and they get up with all of their HP.", {}], "lead": ["Team Lead", "Monsters go for you rather than your teammates. You take 25% less damage.", {"armor": 0.25}],
	"second": ["Second Opinion", "From now on, you choose one out of five instead of one out of three.", {}], "mystery": ["Mystery Box", "Gives you two random perks.", {}],
}
const META_PERKS := ["second", "mystery"]      # only about choosing perks, so they mean nothing in the practice room
const TEAM_PERKS := ["project", "cooler", "chem", "potluck", "budget", "five", "aid", "lead"]      # and neither do these, with nobody else there
## What a perk is for. Every kind has one colour, wherever perks are shown: see OverUi.tint. Whatever is not in here belongs to the team.
const PERK_KINDS := {
	"attack": ["crit", "allin", "deadline", "ads", "rubber", "bogo", "intern", "sever", "letter", "frost", "rod", "chaser"],
	"defence": ["vits", "thick", "vamp", "insure", "block", "space", "copay", "soles", "shots", "spf", "umbrella"],
	"move": ["cardio", "legday", "dash", "skip", "rush", "refund", "landing", "chute", "static", "hotshoe"],
	"supply": ["fiber", "commis", "filing", "buffet", "luck", "style", "second", "mystery"],
}
static func perk_kind(k: String) -> String:
	for t in PERK_KINDS: if k in PERK_KINDS[t]: return t
	return "team"
static func perks_by_kind() -> Array: return PERK_KINDS.values().reduce(func(l, q): return l + q, []) + TEAM_PERKS
const FOR_ALL := ["project", "cooler", "budget"]      # one in the team is enough
static func to_try(k: String) -> bool: return not k in META_PERKS and not k in TEAM_PERKS
const DRINKS := {
	"cola": ["Cherry Cola", "Restores 50% HP", Color("ff4d5e")], "brew": ["Cold Brew", "Full mana and recharge done at once, then triple regen for 8 s", Color("4d9dff")],
	"rage": ["Berserk Energy", "+60% damage for 12 s", Color("ffb02e")], "soup": ["Stone Soup", "Half damage taken for 12 s", Color("9aa7b8")],
}
const BUFF_T := {"brew": 8.0, "rage": 12.0, "soup": 12.0, "five": 6.0}
## By rarity, from common to legendary: heart0 to heart4. The more HP one gives, the rarer it is.
const HEARTS := {
	"heart0": ["Faint Heart", "+15 max HP for good, and heals you to full", Color("c9d1e0")], "heart1": ["Kind Heart", "+20 max HP for good, and heals you to full", Color("4ade80")],
	"heart2": ["Heart", "+25 max HP for good, and heals you to full", Color("38bdf8")], "heart3": ["Brave Heart", "+35 max HP for good, and heals you to full", Color("c084fc")],
	"heart4": ["Heart of Gold", "+50 max HP for good, and heals you to full", Color("fbbf24")],
}
const HEART_HP := {"heart0": 15, "heart1": 20, "heart2": 25, "heart3": 35, "heart4": 50}
const DRINK_KEYS := ["cola", "brew", "rage", "soup"]
const KEYS := {      # id -> [default physical key, label]. Players can change them in the settings.
	"fwd": [KEY_W, "Forward"], "left": [KEY_A, "Left"], "back": [KEY_S, "Back"], "right": [KEY_D, "Right"], "jump": [KEY_SPACE, "Jump"], "dash": [KEY_SHIFT, "Dash"], "run": [KEY_X, "Sprint on / off"],
	"use": [KEY_F, "Use"], "build": [KEY_E, "Powers"], "map": [KEY_M, "World map"], "ping": [KEY_G, "Signal your team"], "comm": [KEY_C, "Give commands (hold)"], "photo": [KEY_P, "Save the photo"],
	"emote": [KEY_B, "Dance or taunt (hold)"], "d0": [KEY_1, "Cherry Cola"], "d1": [KEY_2, "Cold Brew"], "d2": [KEY_3, "Berserk Energy"], "d3": [KEY_4, "Stone Soup"], "perk": [KEY_T, "Choose a perk"]}

# profile
var pname := "Player"
var color := 0
var look: Array = Look.fix([])      # outfit, hair, hat... see Look
var gold := 0:
	set(v): gold = v; for p in powers: p.boost["gold"] = _hundreds()
func purse() -> int: return Mods.PURSE if practice else gold      # what Pay to Win counts
func _hundreds() -> int: return purse() / Mods.PAY_PER * Mods.PAY_PER      # a forecast is only made again when it changes
var inv := {}                  # module id -> count
var pots: Array = []           # spare potentials
var powers: Array[Power] = []
var drinks := {"cola": 2, "brew": 1, "rage": 0, "soup": 0}
var perks: Array = []
var picks: Array = []          # what you chose after a boss that was no perk, see _noted. Only for showing it: nothing counts these
var own := {}                  # module id -> modifiers merged into it, see Mods._grown
var grow := {}                 # and that as one word, for the powers
var grown := {"opinion": 0, "interest": 0}      # what two modules have learned in this run
var combo := 0                 # hits since the last Combo Meter went off, up to ten
var ideas := 0                 # mergers you may still make yourself, see build_in
var top := 0                   # the highest wave you have been in here
var owed := 0                  # perks you have earned but not chosen yet
var luck := 0                  # what you are offered after a boss, see tickets. Everybody has their own in every world
var rerolls := 0               # how often you paid for other tickets in this world. Each time costs more, see reroll
var passed: Array = []         # the tickets you paid to be rid of, until you have chosen
var hearts := 0.0              # what they gave you, counted in hearts of 25 HP
var gifts := 0                 # how many of these are from bosses
var pockets := 0              # how often you bought more places for the bag
var stations := {}
var bosses_down := {}          # this world's progress (the host's, in co-op)
var my_bosses := {}            # what this profile has personally beaten, and had its perk for
const EVERY := 15              # bosses in a world, with the hidden ones and LADY CLAUDE
var skipped := 0               # how many of the worlds before this one fell without us, and we have nothing for yet, see make_up
var made_up := {}              # the bosses that were down when you came to friends, which you got what they would have given for. See make_up
const LATE_CAP := 0.8          # with that, never more than four fifths of the host's damage per second, see _late_cap
var late := 1.0                # what is left of every shot of yours for it
var _late_key := 0; var _host_key := 0; var _host_dps := 0.0
var dry := 999.0               # personal dry streak; the first ordinary kill always pays
var sigs := {}                 # signatures rolled for me in this world, even if I gave them away
var seen_mods := {}
var fresh := {}                # new since the editor was last looked at
var stats := {"kills": 0, "deaths": 0, "time": 0.0, "bosses": 0, "best": 0.0, "dmg": 0.0}
var won := false
var asc := 0                   # this world's ascension level, see Asc
var tut := {}                  # first-steps checklist, by id
var settings := {"sens": 1.0, "vol": 0.6, "music": 1.0, "sfx": 1.0, "quality": 2, "video": {}, "fov": 78.0, "name": "", "invert": false, "shake": 1.0, "lang": "", "uisize": 1, "numbers": true, "explain": false, "full": true, "fps": false, "board": true, "daily": true, "mate_talk": true, "mate_known": false, "map": [], "keys": {}, "pad": {}, "padsens": 1.0, "assist": true, "pad_auto": true, "rumble": 1.0, "server": ""}

var diary: Array = []          # what you chose and what became of it: [seconds played, wave, what, ...]. Only for looking back at a run (tools/diary.py). It stays in the save
const DIARY := 1500             # pages of it

# session
var player: Player
var puppets := {}              # peer id -> Puppet
var drops: Drops
var poi: Pois
var ui: Node
var playing := false
var ui_open := false
var typing := false            # writing in the chat: keys are letters
var buff := {"brew": 0.0, "rage": 0.0, "soup": 0.0, "five": 0.0}
var peer_builds := {}
var peer_perks := {}
var peer_picks := {}           # peer id -> their picks
var peer_powers := {}          # peer id -> [{pot, slots}, {pot, slots}], for looking at
var peer_score := {}           # peer id -> [kills, deaths, coins, damage, what two modules have learned (see grown), and the late cap]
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
var fog := Fog.new()           # and where nobody has been yet
var _sync_t := 0.0
var _sync_n := 0

func _ready() -> void:
	add_child(fog); reset_profile()
	load_save()
	if OS.has_feature("web"): _ask_caps()
	Net.on("drop", func(_f, a): spawn_drop(a[0], a[1], a[2], a[3] if a.size() > 3 else -1, a.size() > 4))
	Net.on("haul", func(_f, a): spawn_drop(a[0], a[1], a[2], a[3], false, true, true))
	Net.on("fell", func(f, a): if (f == Net.host_id and _heard or f == Net.my_id) and not adrift: fall(int(a[0]), a[1]))
	Net.on("again", func(f, _a): if (f == Net.host_id or f == Net.my_id) and playing and player.down: player.respawn())
	Net.on("lives", func(f, a): if (f == Net.host_id or f == Net.my_id) and not adrift and playing and not practice and world != "" and not a.is_empty(): hear_run(a[0], clampi(a[1], 0, COINS) if a.size() > 1 and a[1] is int else 0); save())
	Net.on("back", func(f, _a):
		if not ended or not playing or backs.has(f): return
		if backs.is_empty(): back_t = BACK
		backs[f] = true)
	Net.on("renew", func(f, a): if (f == Net.host_id or f == Net.my_id) and playing and not practice and not adrift and _next_run(a): _renew(a))
	Net.on("daily", func(f, a): if (f == Net.host_id or f == Net.my_id) and playing and not practice and not a.is_empty(): Daily.hear(a[0]))
	Net.on("cheat", func(_f, _a): if Net.is_host and playing and not run.get("cheat", false): var r := Board.shared(); r.cheat = true; r.ok = false; Net.cast_all("lives", [r]))
	Net.on("take", _on_take); Net.on("taken", _on_taken)
	Net.on("toastx", func(_f, a): toast(Loc.f(a[0], a.slice(1)), Color("ff6fc8")))      # sent as keys, read in your own language
	Net.on("look", _on_look)
	Net.on("build", _on_build); Net.on("score", _on_score)
	Net.on("prop", func(_f, a): World.I.break_prop(a[0], a[1], a[2], a[3], a[4]))
	Net.on("mark", _on_mark); Net.on("emote", func(f, a): if playing: Emote.on_msg(f, a)); Net.on("feat", func(f, a): if playing: Feats.heard(f, a))
	Net.on("talk", Story.heard); Net.on("tale", Story.hear_tale); Net.on("ask", Story.on_ask); Net.on("tell", Story.on_tell); Net.on("skip", func(f, _a): if playing: Story.vote(f))
	Net.on("world", _hear_world); Net.on("wsync", func(_f, a): if not Net.is_host: _apply_state(a[0]))
	Net.on("ps", func(f, a): if puppets.has(f): puppets[f]._ps(a[0]))
	Net.on("pcast", func(f, a): if puppets.has(f): puppets[f]._cast(a))
	Net.on("pdown", func(f, _a): if puppets.has(f): event(Loc.f("{0} is down! Hold {1} to help", [name_of(f), key_name("use")]), Color("ff7a7a")); Fx.boom(puppets[f].center(), 3.0, 0, Color("ff7a7a")))
	Net.on("prize", Awards.hear); Net.on("found", _on_found); Net.on("fog", func(_f, a): if playing and not practice and not a.is_empty(): fog.merge(a[0]))
	Net.on("dealt", func(f, a): if f == Net.host_id or f == Net.my_id: stats.dmg = minf(stats.dmg + a[0], 1e300))
	Net.on("edot", func(f, a): if f == Net.host_id or f == Net.my_id: on_dot(a))
	Net.on("resync", func(f, _a): if Net.is_host and playing: _send_world(f, false))
	Net.peer_in.connect(_peer_in); Net.peer_out.connect(_peer_out)
	Net.woke.connect(func(): if playing and not Net.is_host: Net.to_host("resync", []))      # messages may have been dropped while this tab slept
	Net.host_changed.connect(func():
		_renumber()
		if playing: Enemies.I.report_loot()
		if playing and _wait and Net.is_host: _wait = false; _restore(); _waves()      # the host never got to tell us, and now it is ours
		if playing and Net.is_host: Enemies.I.take_over()
		elif playing and _ran_world: _old_world(); adrift = true; Net.to_host("resync", [])      # we were replaced while asleep: what we simulated since then never happened
		_ran_world = Net.is_host; if Net.is_host: adrift = false
		if not made_up.is_empty(): recompute(); changed.emit()
		if playing and _wait and not Net.is_host: _host = Net.host_id      # then the next one will
		if playing and Net.online and Net.is_host: Net.send_all("world", [_state()])      # for whoever is still waiting. The others do not listen
		if playing and not practice and Net.online: Net.send_all("found", [found.keys()]); Net.send_all("fog", [fog.pages()])      # whoever came in just now has heard from nobody
		if playing and Net.online and Net.is_host: Net.tell(bosses_down.keys())
		if playing and Net.online: event(Loc.t("You are now hosting the world") if Net.is_host else Loc.f("{0} is now hosting", [name_of(Net.host_id)]), Color("9fe8ff")))

func reset_profile() -> void:
	dry = 999.0
	gold = 0; inv = {}; pots = []; perks = []; picks = []; owed = 0; luck = randi(); rerolls = 0; passed = []; hearts = 0.0; gifts = 0; pockets = 0; stations = {}; bosses_down = {}; my_bosses = {}; made_up = {}; skipped = 0; grown = {"opinion": 0, "interest": 0}; combo = 0; sigs = {}; seen_mods = {}; won = false; tut = {}; found = {}; asc = 0; own = {}; ideas = 0; diary = []; Awards.tally = {}; _regrow(); top = 0; rec_from = -1; moved = ""; run = {}; lying = {}; Floors.clear(); fog.clear()
	drinks = {"cola": 2, "brew": 1, "rage": 0, "soup": 0}
	stats = {"kills": 0, "deaths": 0, "time": 0.0, "bosses": 0, "best": 0.0, "dmg": 0.0}
	var r := RandomNumberGenerator.new(); r.seed = randi(); powers = Power.starters(r)
	finds = {}; _picked = false; _dummy = 0; kit = []; for p in powers: kit.append_array(p.slots)
	for p in powers: for s in p.slots: if s != "": seen_mods[s] = true

func save_me() -> void: if not practice: Worlds.write(me_file, {"v": 2, "color": color, "look": look, "settings": settings, "wave": record, "board": Board.mine, "feats": Feats.n, "story": Story.pack()})      # what is you, whatever world you are in
func find(id: String) -> void:
	## You have seen it, so your friends can find it on their maps as well.
	found[id] = 1; if Net.online and not practice: Net.send_all("found", [[id]])
func _on_found(_f: int, a: Array) -> void: if playing and not practice and a[0] is Array: for id in a[0].slice(0, 400): if id is String and id.length() < 12: found[id] = 1
func save() -> void:
	if practice: return
	save_me()
	if world == "" or not playing: return
	var d := {"asc": asc, "t": Worlds.now(), "p": JSON.parse_string(_pack())}
	if not _wait: var down := bosses_down.duplicate(); down.merge(my_bosses); d.bosses = down.keys(); d.w = Marshalls.variant_to_base64(_state(true))      # before the host has told us about its world, what we had stays
	if Net.online:
		d.name = Net.title; d.code = Net.room
	worlds.put(world, d)
	if unsaved() and not _told: _told = true; toast(Loc.t("All 3 saves are in use, so this world is not saved"), Color("ff8a9a"), "door", Loc.t("Choose one to replace in the pause menu"))

## Every world is its own run: you walk into a new one with nothing. The world has an id, which the room server hands to everybody
## who joins, so your things wait for you whoever opens it again, and any save goes on alone or with friends.
var worlds := Worlds.new()
var record := 0                # the highest wave ever, in any world
var rec_from := -1             # what it was when this run began, so the end can say how far off it was. -1: not known
var run := {}                  # what is true for everybody in it, see Board.begin
var lying := {}                # you left while you were down: where, and the seq of the wave it was in. See Player.lie
var moved := ""                # an old save that goes on somewhere else, see Worlds._modern
var world := "":               # the one you are in, or were in last
	set(v): world = v; Floors.plus = Worlds.plus_of(v)
var me_file := "user://me.json"
var swap := ""                 # the save the next new world takes the place of
var _told := false
var _host := -1                # who still has to tell us about their world
var _wait := false             # nobody has told us yet, and this is not our own
var adrift := false            # we were replaced as the host, and the new one has not answered yet. It may never have heard of our world, so its waves mean nothing to us
func borrowed() -> bool: return Net.online and Net.is_host and _host != -1      # the host slept while we came in. This is our world only until it speaks
func unsaved() -> bool: return world != "" and stats.time > Worlds.WORTH and not worlds.all.get(world, {}).get("kept", false)

func open_world(id: String) -> void:
	world = id; fresh = {}; _told = false; _swap(JSON.stringify(worlds.all[id].p)); asc = int(worlds.all[id].asc); worlds.all[id].p.erase("moved")

func new_game(level := 0, id := "") -> void:
	reset_profile(); asc = clampi(level, 0, Asc.TOP); run = Board.begin(1 if asc == Asc.TOP else 0)
	fresh = {}; world = id if id != "" else Worlds.new_id(); _told = false; skipped = Floors.plus * EVERY

func enter_room_world(id: String) -> bool:
	## True when you have been in this world before.
	var lifted: bool = Net.asc == Asc.TOP and worlds.all.has(id)      # the others took the lift since you left. What is yours is still yours
	if worlds.all.has(id) and int(worlds.all[id].asc) != Net.asc and not lifted: id += "a%d" % Net.asc      # cannot be the same one
	if worlds.all.has(id):
		open_world(id); asc = Net.asc; if lifted: top = maxi(top, 1)
		return true
	if Net.asc < Asc.TOP and follow(id): return true
	var steps := tut; new_game(Net.asc, id); tut = steps; return false

func keep_instead(id: String) -> void:
	## This world takes the place of a save.
	worlds.erase(id); save(); toast(Loc.t("This world is saved now"), Color("8dffb0"), "door")

func erase_world(id: String) -> void:
	worlds.erase(id); save()
	if id == world: world = ""; reset_profile()

func _state(saving := false) -> Dictionary:
	## What everybody shares. Every clock is different, so times are ages. A save also has whatever lies around.
	var d := {"room": [Net.world, asc], "wave": Floors.state(), "site": Waves.I.s, "paid": Waves.I.paid, "run": Board.shared(), "daily": Daily.now, "story": Story.page, "over": world == "", "tod": World.I.tod, "bosses": bosses_down, "props": World.I.prop_sync(), "opened": {}, "wins": poi.wins.duplicate(), "wx": Weather.I.sync(), "camps": Enemies.I.camp_sync(), "shops": poi.shop_sync() if saving else {}}
	d.shelters = Enemies.I.shelter_sync(); if not Mates.I.list.is_empty() and (Net.is_host or not saving): d.mates = Mates.I.state()      # whose guest you were, their teammate stays with them
	for id in poi.opened: d.opened[id] = World.I.gt - poi.opened[id]
	if saving: d.map = _stamp(); d.boxes = poi.mine_sync(); d.items = drops.items.map(func(o): return [o.p, o.it, o.id, o.has("mine") or o.has("own")])
	return d

var _map := 0      # 0: not worked out yet for the map that is loaded
func _stamp() -> int:      # places are saved by number, which only means something on the same map
	if _map == 0: _map = _map_stamp(World.I.data, Enemies.I.camps)
	return _map

func _map_stamp(data: WorldData, camps: Array) -> int:
	# Moving a place onto the finer terrain must keep the original map's save IDs.
	var places := data.poi.map(func(p): return [p.t, p.get("save_p", p.p)])
	var props := data.props.keys().map(func(k): return data.props[k].keys())
	return hash([places, props, camps.filter(func(c): return c.id < Extras.CAMPS).size()])

func begin_world() -> void:
	## Called with an untouched world, before anything else happens in it.
	if swap != "" and swap != world: worlds.erase(swap)
	swap = ""; bosses_down = my_bosses.duplicate(); Waves.I.forget(); if world == "": world = Worlds.new_id()
	if moved != "": toast(Loc.t("Your build is in the endless waves now") if moved == "floors" else Loc.t("This run goes on at Ascension 9"), Color("ffd23f"), "skull", Loc.t("The floors above the map are gone. You start where the monsters are as strong as they were there.") if moved == "floors" else Loc.t("Ascension 10 is the endless waves now. Start a new game to get there.")); moved = ""
	if _told_tab != "": toast(_told_tab, Color("ff8a9a"), "door")      # said on the title, where it is easily missed
	ended = false; backs.clear(); room_run = Net.world if Net.online else ""
	if not lying.is_empty(): player.lie(lying.at)      # quitting is no way back up
	_host = -1; adrift = false; _wait = Net.online and not Net.is_host; _heard = not _wait; _lost = 0.0; _hope = false; _arrived = _wait
	if _wait: _host = Net.host_id
	else: _restore(); _waves()
	Floors.climb(tier())

func _waves() -> void:
	if practice: return
	Daily.say()
	if unlimited(): _say_lives()
	if flies(): _say_fly()
	if asc == Asc.TOP: Waves.I.start(); return
	var old := run.is_empty(); if old: run = Board.begin(0)
	if run.get("over", false): _fell.call_deferred()      # somebody closed the game to get out of it
	elif unlimited(): return
	elif stats.time < 1.0: toast(Loc.t("You have one life"), Color("ff5a5f"), "heart", Loc.t("When everybody is down, the run is over and its save is gone."))
	elif old: toast(Loc.t("One life from now on"), Color("ff5a5f"), "skull", Loc.t("When everybody is down, the run is over and its save is gone."))

func _restore(personal_only := false) -> void:
	## The world as this save remembers it.
	var w: String = worlds.all.get(world, {}).get("w", ""); var d = Marshalls.base64_to_variant(w) if w != "" else null
	if not d is Dictionary or not d.has_all(["tod", "bosses", "props", "opened", "wx", "camps", "shops", "items"]): return
	if not Floors.fits(d.get("wave", [0, [], ""])) or (int(d.get("wave", [0])[0]) > 0) != Floors.endless(): return      # from before you took the lift
	Waves.I.paid = int(d.get("paid", 0))
	if d.get("map") != _stamp(): for k in ["props", "camps"]: d[k] = []
	if d.get("map") != _stamp(): found = {}      # those numbers mean other places now
	if d.get("map") != _stamp(): for k in ["opened", "shops", "boxes", "wins"]: d[k] = {}
	if not _sane([d]): return
	poi.apply_mine(d.get("boxes"))
	if personal_only:
		poi.apply_shops(d.shops)
	else:
		_on_world(0, [d]); bosses_down.merge(my_bosses)      # it may come from a friend's older copy
	for o in d.items:
		var mine: bool = o.size() > 3 and o[3]
		if personal_only and not mine: continue
		if o[0].x < 1900.0 and not (o[1] is String and o[1].begins_with("m:") and Mods.get_mod(o[1].substr(2)).is_empty()): drops.add(o[0], 0, [o[1]], o[2], false, mine)

func _swap(t: String) -> void:
	## Another profile, same person: settings and colour stay.
	var s := settings.duplicate(); var c := color; var l := look; _unpack(t); settings = s; color = c; look = l

func new_world() -> void:
	Story.begin(); bosses_down = {}; Combat.I.clear(); drops.clear(); poi.reset(); Enemies.I.reset(); World.I.reset_props()

func _pack() -> String:
	return JSON.stringify({"v": 1, "color": color, "look": look, "gold": gold + (drops.loose() if drops else 0) + (poi.loose() if poi else 0), "inv": inv, "pots": pots, "powers": powers.map(func(p): return p.to_save()), "drinks": drinks, "perks": perks, "picks": picks, "owed": owed, "luck": luck, "rerolls": rerolls, "passed": passed, "hearts": hearts, "gifts": gifts, "pockets": pockets,
		"stations": stations, "bosses": my_bosses, "made_up": made_up, "skipped": skipped, "dry": dry, "sigs": sigs, "seen": seen_mods, "stats": stats, "won": won, "asc": asc, "tut": tut, "own": own, "grown": grown, "ideas": ideas, "diary": diary, "tally": Awards.tally, "wave": Floors.state(), "top": top, "rec_from": rec_from, "run": Board.kept(), "lying": _lies(), "found": found, "fog": null if fog.old else fog.pack(), "settings": settings})

func _lies() -> Dictionary:
	if player == null: return lying
	if not player.down: return {}
	var p := player.global_position; return {"at": [p.x, p.y, p.z], "seq": int(Waves.I.s.get("seq", lying.get("seq", 0)))}.merged({"mate": true} if Mates.I.list.any(func(m): return not m.down) else {})      # until the host has told us about its wave, it is still the one we fell in

func load_save() -> void:
	var m := Worlds.read(me_file); worlds.open(worlds.dir); Board.remember(m.get("board"))
	if m.is_empty():      # a game from before 0.4.0. Its files are read once and left as they are
		var old := Worlds.read(SAVE); _person(old); if worlds.all.is_empty(): worlds.import(old, Worlds.read("user://rooms.json"))
	else: _person(m)
	var l := worlds.saves(); if not l.is_empty(): open_world(l[0].id)

func _person(d: Dictionary) -> void:      # what is you, in every world
	if d.get("settings") is Dictionary: for k in settings: settings[k] = d.settings.get(k, settings[k])
	_fit_keys(); Feats.recall(d.get("feats")); Story.recall(d.get("story")); color = clampi(int(d.get("color", 0)), 0, HERO_COLORS.size() - 1); look = Look.fix(d.get("look", [])); record = int(d.get("wave", 0)) if d.get("wave", 0) is float else 0; if d.get("floor", 1) is float and d.get("floor", 1) > 1: record = maxi(record, Floors.wave_at(Floors.FIRST + Floors.STEP * (d.floor - 2)))      # from when there were floors

func _unpack(t: String) -> void:
	var d = JSON.parse_string(t)
	if not d is Dictionary or not d.has("powers"): return
	for k in settings: settings[k] = d.get("settings", {}).get(k, settings[k])
	_fit_keys()
	color = clampi(int(d.get("color", 0)), 0, HERO_COLORS.size() - 1); look = Look.fix(d.get("look", [])); gold = int(d.get("gold", 0)); perks = d.get("perks", []); owed = int(d.get("owed", 0)); luck = int(d.get("luck", randi())); rerolls = maxi(int(d.get("rerolls", 0)), 0); passed = d.passed if d.get("passed") is Array else []; asc = clampi(int(d.get("asc", 0)), 0, Asc.TOP); hearts = float(d.get("hearts", 0)); pockets = maxi(int(d.get("pockets", 0)), 0); won = d.get("won", false) and d.get("bosses", {}).has("algorithm")
	var had := perks; var gone := perks.filter(func(k): return not PERKS.has(k)); perks = perks.filter(func(k): return PERKS.has(k)); owed += gone.size()      # a perk that no longer exists is a new choice
	own = {}; for k in d.get("own", {}): if not Mods.get_mod(k).is_empty(): own[k] = Array(d.own[k]).filter(func(q): return Mods.can_merge(k, q))
	for k in grown: grown[k] = clampi(int(d.get("grown", {}).get(k, 0)) if d.get("grown", {}) is Dictionary else 0, 0, 100000)
	_regrow(); Floors.clear(); if Floors.fits(d.get("wave")): Floors.put(d.wave)
	top = maxi(int(d.get("top", 0)), Floors.wave - 1); rec_from = int(d.get("rec_from", -1)); moved = str(d.get("moved", "")); run = d.run if d.get("run") is Dictionary else {}; lying = d.lying if d.get("lying") is Dictionary and d.lying.get("at") is Array and d.lying.at.size() == 3 else {}; ideas = int(d.get("ideas", 0)); diary = Array(d.get("diary", [])); Awards.load_tally(d.get("tally")); inv = {}
	if d.get("picks") is Array:
		picks = d.picks.map(fair_pick).filter(func(r): return not r.is_empty())
		for r in picks: r.at -= had.slice(0, r.at).filter(func(k): return k in gone).size()
	else: _look_back()
	for k in d.inv: if not Mods.get_mod(k).is_empty(): inv[Mods.proper(k)] = inv.get(Mods.proper(k), 0) + int(d.inv[k])
	pots = d.get("pots", []).map(_fix_pot)
	powers = []
	for p in d.powers: powers.append(Power.new(_fix_pot(p.pot), p.slots.map(func(s): return Mods.proper(s) if s is String and (s == "" or not Mods.get_mod(s).is_empty()) else "")))
	for k in drinks: drinks[k] = int(d.get("drinks", {}).get(k, 0))
	stations = d.get("stations", {}); my_bosses = d.get("bosses", {}); made_up = d.get("made_up", {}); skipped = maxi(int(d.get("skipped", 0)), 0); tut = d.get("tut", {}); bosses_down = my_bosses.duplicate(); seen_mods = d.get("seen", {})
	if stations.erase("Pension Point"): stations[Geo.town(Geo.B.GRAVE).n] = true
	if d.has("gifts"): gifts = maxi(int(d.gifts), 0)
	else: gifts = top / Floors.BLOCK if Floors.endless() else my_bosses.size(); hearts += gifts      # from before bosses had hearts. What monsters do to you counts on them
	found = d.get("found", {}); fog.unpack(d.get("fog"))
	dry = float(d.get("dry", 999.0)); sigs = d.get("sigs", {})
	if not d.has("sigs"):      # a game from before there was only one of each: what you own is yours, the others can still drop
		for b in BossDB.B: var g: String = BossDB.B[b].sig; if inv.has(g) or powers.any(func(p): return g in p.slots): sigs[g] = true
	for k in stats: stats[k] = d.get("stats", {}).get(k, stats[k])
	if tut.has("hit"): did("dummy")
	if tut.has("equip") or tut.has("boss") or stats.time > 600.0: for k in ["dummy", "lab", "test", "guess"]: did(k)      # veterans skip the lessons added later

func _fix_pot(p: Dictionary) -> Dictionary:      # JSON turns ints into floats
	if not p.has("v"): p["v"] = 2; p.delay = snappedf(maxf(p.delay * 0.6, 0.01), 0.01); p.rech = snappedf(maxf(p.rech * 0.5, 0.02), 0.01)      # from when delay and recharge ran at the same time
	for k in ["rar", "casts", "mana", "regen", "cap", "up", "knows", "v", "tag"]: if p.has(k): p[k] = int(p[k])
	p["speed"] = float(p.get("speed", 1.0))      # shots of one speed, before 0.10.0
	return p

# ------------------------------------------------------------------ keys
func key(id: String) -> int: return int(settings.keys.get(id, KEYS[id][0]))
func key_name(id: String) -> String:
	## What is printed on the key, on this player's own keyboard layout, or on the button for whoever holds a pad.
	if Pad.live(): return Pad.name_of(id)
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

const SPARE := [KEY_X, KEY_V, KEY_Q, KEY_R, KEY_Z, KEY_H, KEY_N, KEY_Y, KEY_U, KEY_K, KEY_L, KEY_J, KEY_I, KEY_O]
func _fit_keys() -> void:
	## C was for sprinting before there were commands, and X for nothing. Whoever had put something of their own on X keeps sprinting on C, and
	## whoever uses C for anything gets the commands on a key that is free. What they have chosen themselves stays where it is.
	var mine: Dictionary = settings.keys; var used := func(k: int, but: String) -> bool: return KEYS.keys().any(func(o): return o != but and key(o) == k)
	if not mine.has("run") and mine.keys().any(func(o): return KEYS.has(o) and int(mine[o]) == KEY_X): mine["run"] = KEY_C
	if not mine.has("comm") and used.call(KEY_C, "comm"):
		for k in SPARE: if not used.call(k, "comm"): mine["comm"] = k; break

# ------------------------------------------------------------------ one run of play
func end_session() -> void:
	session += 1; Mates.I.clear()
	for id in puppets: puppets[id].queue_free()
	puppets.clear(); peer_builds.clear(); peer_perks.clear(); peer_picks.clear(); marks.clear(); Comm.clear()
	for k in buff: buff[k] = 0.0
	if boss: boss = null; boss_changed.emit()

func later(t: float, f: Callable) -> void:
	## Runs f after t seconds of play, unless the run it belongs to is over by then.
	var s := session; var who := f.get_object_id()
	get_tree().create_timer(t, false).timeout.connect(func(): if s == session and playing and (who == 0 or is_instance_id_valid(who)) and f.is_valid(): f.call())      # not for somebody who is gone

# ------------------------------------------------------------------ practice room
## Every module and potential for free, targets on demand, and nothing you do is kept.
var practice := false
var immortal := true
var _keep := {}
var _hits: Array = []          # [time, damage] of the last seconds
var dps_now := 0.0; var dps_best := 0.0; var dot_now := 0.0
var _live_t := 0.0
var _ends: Array = []          # [age, hit something, fell short of the target] for every shot that ended lately
var _held := [99.0, 99.0]      # since each power was last fired
var _busy := 0.0               # seconds of holding the trigger without a break
var _dry := [false, false]     # has it run out of mana since then
var group: Array = []          # the five dummies standing together
var lesson := {}               # the example from the guide being tried, see Guide

func enter_practice() -> void:
	poi.refund_all(); drops.bank(); save(); _keep = {"save": _pack(), "fresh": fresh.duplicate()}; practice = true; refill(); immortal = true; lab_fly = false; lesson = {}; _hits = []; dps_now = 0.0; dps_best = 0.0; lab_reset()
	Mods.get_mod("spark"); inv = {}; pots = []; perks = []; picks = []; owed = 0; fresh = {}; bosses_down = {}; gold = 0; asc = 0; Floors.clear(); Floors.plus = 0
	for id in Mods.order: if not Mods.db[id].get("hidden", false): inv[id] = 1
	for k in drinks: drinks[k] = 9

func leave_practice() -> void:
	if not practice: return
	practice = false; lesson = {}; for k in buff: buff[k] = 0.0
	Floors.plus = Worlds.plus_of(world); _swap(_keep.save); fresh = _keep.fresh; save()

func target(id: String) -> void:
	## Put something to shoot at in front of the player. Bosses get their own arena.
	var p := player.global_position + player.aim_flat() * 13.0
	if BossDB.B.has(id):
		clear_targets(); p = World.I.stand(Geo.arena(id)); if Geo.where(p) > 0: Realms.I.ensure(Geo.where(p))
		var at := p + Vector3(0, 0, 30); at.y = World.I.height(at.x, at.z, at.y) + 0.4; player.teleport(at); player.yaw = 0.0; player.pitch = 0.0; Enemies.I.spawn("boss:" + id, p, 0.0); return
	p.y = World.I.height(p.x, p.z, p.y); if EnemyDB.E[id].ai == "fly": p.y += 4.0
	if id == "dummy": Enemies.I.spawn("dummy", p, 0.0, -1, [""]); Fx.shell(p + Vector3.UP, 3.0, Color.WHITE, 0.3); return
	Enemies.I.spawn(id, p, 1.5)

func clear_targets() -> void: Enemies.I.clear(); group = []; boss = null; boss_changed.emit()

func target_group(n := Power.PACK.size(), away := Power.RANGE) -> void:
	## Five dummies close together, placed the way the group number in the editor assumes. Or only the first few of them.
	clear_targets(); lab_reset(); var f := player.aim_flat(); var r := f.cross(Vector3.UP).normalized()
	for q in Power.PACK.slice(0, n):
		var p: Vector3 = player.global_position + f * (away + q.y) + r * q.x; p.y = World.I.height(p.x, p.z, p.y); group.append(Enemies.I.spawn("dummy", p, 0.0, -1, [""]))
	Fx.shell(group[0].center(), 4.0, Color.WHITE, 0.3)

func lab_reset() -> void: _ends = []; _hits = []; dots = []; dot_now = 0.0; _busy = 0.0; _held = [99.0, 99.0]; _dry = [false, false]; dps_now = 0.0; dps_best = 0.0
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
		for i in 2: if _held[i] < 2.5 and "bylaw" in powers[i].slots: return "gnome"
		for i in 2: if _held[i] < 2.5 and not powers[i].live.is_empty(): return "cond"
		return "apart" if in_group() else "luck"
	if sky: return "sky"
	if Enemies.I.units.any(func(e): return e.frozen or e.st & (Mods.WET | Mods.ICE)): return "combo"
	for i in 2: if _held[i] < 2.5 and not _dry[i] and powers[i].sustained().keep < 0.9: return "fresh"
	if Combat.I.zones.any(func(z): return z.c.team == 0 and z.kind in ["fire", "tox"]): return "ground"
	for i in 2: if _held[i] < 2.5 and not powers[i].live.is_empty(): return "cond"
	return "near" if Enemies.I.units.size() > 1 and not in_group() else "luck"

func _measure(dt: float) -> void:
	for i in 2: _held[i] += dt; if _held[i] > 2.5: _dry[i] = false
	_busy = _busy + dt if minf(_held[0], _held[1]) < 2.5 and not ui_open else 0.0
	for q in _ends: q[0] += dt
	_ends = _ends.filter(func(q): return q[0] < 4.0)
	for h in _hits: h[0] += dt
	for h in dots: h[0] += dt
	dots = dots.filter(func(h): return h[0] < 4.0); dot_now = dots.reduce(func(n, h): return n + h[1], 0.0) / 4.0
	_live_t -= dt; if _live_t <= 0.0:      # the forecast goes by the conditions as they are
		_live_t = 0.5
		for p in powers:
			var l := {}; for s in p.slots: if s != "" and Mods.get_mod(s).get("cond", "alt") != "alt": l[Mods.get_mod(s).cond] = p.cond[Mods.get_mod(s).cond]
			if p.live != l: p.live = l
	_hits = _hits.filter(func(h): return h[0] < 4.0); var sum := 0.0; var old := 1.0
	for h in _hits: sum += h[1]; old = maxf(old, h[0])
	dps_now = sum / old; if old > 2.0: dps_best = maxf(dps_best, dps_now)
# ------------------------------------------------------------------ stats
func recompute() -> void:
	_pas = {}
	for p in powers:
		var d := p.passives()
		for k in d: _wear(k, d[k])
	for k in perks:
		if PERKS.has(k): for s in PERKS[k][2]: _wear(s, PERKS[k][2][s])
	for p in powers: if p.tidy != has("filing"): p.tidy = has("filing"); p.reset()
	for p in powers: p.grow = grow; p.spends = not practice and not endless()
	if endless() and not practice: refill()      # also what a friend had half used up, or an older save
	if powers.size() == 2: powers[0].other = powers[1].slots; powers[1].other = powers[0].slots; powers[0].other_pot = powers[1].pot; powers[1].other_pot = powers[0].pot
	late = _late_cap()
	for p in powers: p.regen_mult = (1.0 + stat("regen")) * (0.5 if Floors.on("dry") else 1.0) * (3.0 if buff.brew > 0.0 else 1.0); p.boost = {"dm": dmg_mult() * late, "crit": stat("crit"), "melee": stat("melee"), "gold": _hundreds(), "opinion": grown.opinion, "interest": grown.interest}
	if player: player.max_hp = max_hp(); player.hp = minf(player.hp, player.max_hp)

## What makes you take less works on what the others let through, so it always helps and never makes anybody immune. Everything else adds up.
func _wear(k: String, v: float) -> void: _pas[k] = 1.0 - (1.0 - _pas.get(k, 0.0)) * (1.0 - v) if k in ["armor", "eres", "guard"] else _pas.get(k, 0.0) + v
func stat(k: String) -> float: return _pas.get(k, 0.0)
func has(k: String) -> bool: return k in perks
func endless() -> bool: return has("buffet")      # its owner never runs out of charges
func has_perk(id: int, k: String) -> bool: return k in (perks if player and id == player.pid else peer_perks.get(id, [])) if id > Mates.PID else Mates.has_perk(id, k)
func max_hp() -> float: return (100.0 + hearts * 25.0 + stat("hp")) * (0.5 if has("allin") else 1.0) * Asc.body()
func _late_cap() -> float:
	## Whoever came late and was given what the bosses before them would have brought does not beat the host with it, however they build:
	## as long as they play with them, their shots do at most four fifths of what the host's build does per second, both as they are built.
	if made_up.is_empty() or practice or not Net.online or Net.is_host: _late_key = 0; return 1.0
	var hp: Array = peer_powers.get(Net.host_id, []); if hp.is_empty(): return late      # not told yet, or for a moment not there
	var hk: Array = peer_perks.get(Net.host_id, []); var k := hash([hp, hk]); if k != _host_key: _host_key = k; _host_dps = strength(hp, hk, 0)
	var mine := powers.map(func(p): return {"pot": p.pot, "slots": p.slots, "grow": _worn(p.slots)}); var mk := hash([mine, perks, _hundreds(), _host_dps])
	if mk == _late_key: return late
	_late_key = mk; var a := strength(mine, perks, _hundreds())
	return 1.0 if a <= LATE_CAP * _host_dps else clampf(LATE_CAP * _host_dps / a, 0.0, 1.0)
static func strength(l: Array, ks: Array, gold: int) -> float:
	## Damage per second of a build, both powers held: {pot, slots, grow} for each, with the perks. Drinks and moments of luck left out.
	return _crew(l, ks, {"gold": gold}).reduce(func(n, p): return n + p.sustained().dmg, 0.0)
static func _crew(l: Array, ks: Array, more: Dictionary) -> Array:
	## The powers of a build, ready for a forecast. more: gold, opinion, interest as in recompute(), and late, the cap of whoever came late.
	var ps := []; var s := {}
	for q in l.slice(0, 2): var p := Power.new(q.pot, q.slots); p.grow = q.get("grow", {}); ps.append(p)
	for p in ps: var d: Dictionary = p.passives(); for k in d: s[k] = s.get(k, 0.0) + d[k]
	for k in ks: if PERKS.has(k): for t in PERKS[k][2]: s[t] = s.get(t, 0.0) + PERKS[k][2][t]
	if ps.size() == 2: ps[0].other = ps[1].slots; ps[1].other = ps[0].slots; ps[0].other_pot = ps[1].pot; ps[1].other_pot = ps[0].pot
	for p in ps: p.tidy = "filing" in ks; p.regen_mult = (1.0 + s.get("regen", 0.0)) * (0.5 if Floors.on("dry") else 1.0); p.boost = {"dm": (1.0 + s.get("dmg", 0.0)) * (2.0 if "allin" in ks else 1.0) * more.get("late", 1.0), "crit": s.get("crit", 0.0), "melee": s.get("melee", 0.0), "gold": more.get("gold", 0), "opinion": more.get("opinion", 0), "interest": more.get("interest", 0)}; p.reset()
	return ps
func dmg_mult() -> float: return (1.0 + stat("dmg")) * (1.6 if buff.rage > 0.0 else 1.0) * (1.5 if buff.five > 0.0 else 1.0) * (2.0 if has("allin") else 1.0) * (1.25 if chasing() else 1.0) * (Gags.DESK_K if Gags.I and Gags.I.desk > Fx.I.now else 1.0) * (1.0 + (stat("theme") if is_instance_valid(boss) and player and boss.position.distance_to(player.position) < 140.0 else 0.0))
func learn(k: String, n: int) -> void:
	## A module gets better for the rest of the run.
	if practice: return
	grown[k] += n; for p in powers: p.boost[k] = grown[k]
func chasing() -> bool: return has("chaser") and Weather.I.here != "clear"
func shot_add() -> Dictionary:
	## What perks do to every shot you fire. It travels with the cast, so everyone sees the same thing.
	var a := {}
	if has("ads"): a.home = 5.5
	if has("rubber"): a.bounce = 2
	return a
func tier() -> int: return main_count(bosses_down)
static func main_count(d: Dictionary) -> int: return Geo.ARENAS.reduce(func(n, a): return n + int(d.has(a.boss)), 0)      # the hidden ones do not count
var _risen := 0
func rise() -> void:
	## How far everybody in this world has come: one level above the highest boss that is down. LADY CLAUDE is the end of it.
	var l := 0; for k in bosses_down: if k != Geo.DAIS.boss and not Geo.GUEST.has(k): l = maxi(l, Geo.boss_level(k) - Floors.base() + 1)
	Floors.lead = l
func to_wake() -> int: return Geo.ARENAS.size() - 1      # how many have to fall before the last one wakes up
func finale_locked() -> bool: return tier() < to_wake() and not bosses_down.has("algorithm")
func boss_locked(k: String) -> bool: return k == "algorithm" and finale_locked() and not Floors.endless()

func next_boss() -> Dictionary:
	## The stop worth suggesting: the lowest level that still has its boss. Nobody has to follow it.
	if Floors.endless(): return {}      # it comes to you
	for a in Geo.ARENAS: if not bosses_down.has(a.boss) and not boss_locked(a.boss): return a      # they are listed by level
	return {}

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
func signal_at(p: Vector3, near: float) -> void:
	## The same from the map: gathers people at any spot, or says you are ready for the boss whose marker is that near.
	if player == null or stats.time - _mark_t < 1.2: return
	_mark_t = stats.time; var k := "here"; var b := ""; var bd := maxf(near, 14.0)
	for id in poi.nodes:
		var d: Dictionary = poi.nodes[id].d; if d.t != "beacon" or boss_locked(d.boss) or not Geo.together(d.p, p): continue
		var far := Vector2(d.p.x - p.x, d.p.z - p.z).length(); if far < bd: bd = far; k = "boss"; b = d.boss
	if b != "": var a := Geo.arena(b); p = World.I.stand(a) + Vector3.UP * 3.0
	Net.cast_all("mark", [p, k, b])

func _on_mark(f: int, a: Array) -> void:
	if not playing: return
	marks[f] = {"p": a[0], "k": a[1], "b": a[2], "t": MARK_LIFE}; var mine := f == Net.my_id; if mine: Awards.note("mark")
	Fx.shell(a[0], 2.5, HERO_COLORS[(color if mine else Net.peers.get(f, {}).get("color", 0)) % HERO_COLORS.size()], 0.5); Sfx.play("ping" if a[1] == "help" and not mine else "ui", -5.0 if a[1] == "help" else -4.0, 1.0 if a[1] == "help" and not mine else 1.4)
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

func crew() -> Array: return players() if Mates.all.is_empty() else players() + Mates.all      # everybody on your side in a fight, with the AI teammates. Loot, waves and the end of a run only ask the players

func peer_node(id: int) -> Node3D: return player if id == Net.my_id else (puppets.get(id) if id > Mates.PID else Mates.I.by_id(id))
func name_of(id: int) -> String: return pname if id == Net.my_id else Net.peers.get(id, {"name": "Someone"}).name if id > Mates.PID else Mates.name_of(id)
func build_of(id: int) -> Array: return powers.map(func(p): return p.slots.filter(func(s): return s != "" and not Mods.spent(s)).map(Mods.base)) if id == Net.my_id else peer_builds.get(id, []) if id > Mates.PID else Mates.build_of(id)
func my_build() -> Array:
	return [build_of(Net.my_id), perks, powers.map(func(p): return {"pot": p.pot, "slots": p.slots, "grow": _worn(p.slots)}), picks.slice(-PICKS).map(func(r): var q: Dictionary = r.merged({"st": whereabouts(r)}); q.erase("tag"); return q)]
func _worn(l: Array) -> Dictionary:
	var g := {}
	for s in l: s = Mods.base(s); if grow.has(s): g[s] = grow[s]
	return g
func _on_build(f: int, a: Array) -> void:
	## From another player, perhaps a stranger: only what fits is kept.
	if a.size() < 2 or not a[0] is Array or not a[1] is Array: return
	peer_builds[f] = a[0].slice(0, 2).map(_known); peer_perks[f] = a[1].slice(0, 200).filter(func(k): return k is String and PERKS.has(k)); var l := []
	if a.size() > 2 and a[2] is Array: for q in a[2].slice(0, 2): var w := fair_power(q); if not w.is_empty(): w["grow"] = _words(q.get("grow")); l.append(w)
	peer_powers[f] = l; peer_picks[f] = a[3].slice(0, PICKS).map(fair_pick).filter(func(r): return not r.is_empty()).map(func(r): return r.merged({"st": -1})) if a.size() > 3 and a[3] is Array else []      # older versions say nothing about these
	if f == Net.host_id and not made_up.is_empty(): recompute(); changed.emit()      # the bar for what you may do moved, see _late_cap
static func fair_power(q) -> Dictionary:
	## {pot, slots} as somebody else describes a power, or nothing when it makes no sense.
	if not (q is Dictionary and q.get("pot") is Dictionary and q.pot.has_all(["name", "rar", "cap", "delay", "rech", "mana", "regen", "casts", "spread", "shuffle", "always", "affix"]) and q.get("slots") is Array and _plain(q.pot)): return {}
	return {"pot": _safe(q.pot), "slots": _known(q.slots)}
static func _known(l) -> Array: return l.slice(0, 400).filter(func(s): return s is String and (s == "" or not Mods.get_mod(s).is_empty())) if l is Array else []
static func _words(d) -> Dictionary:
	## The grown modules of somebody else, as far as they can be true.
	var out := {}
	if d is Dictionary: for k in d.keys().slice(0, 80): if k is String and d[k] is String and d[k].length() < 4000 and Mods.get_mod(d[k]).get("id", "") == k: out[k] = d[k]
	return out
static func _safe(p: Dictionary) -> Dictionary:
	## Only what a real potential can have, for the game counts with it.
	var fx: Array = Mods.AFFIX.filter(func(a): return p.affix is Dictionary and str(p.affix.get("k", "")) == a.k); var al: String = p.always if p.always is String and not Mods.get_mod(p.always).is_empty() else ""
	var own_fx: Dictionary = {} if fx.is_empty() else fx[0].duplicate(); var few := func(l) -> Array: return l.slice(0, 200) if l is Array else []
	if not fx.is_empty() and p.affix.has("more"): own_fx["more"] = few.call(p.affix.more).filter(func(q): return q is String and Mods.can_learn("affix:" + q))
	return {"name": p.name, "rar": clampi(int(p.rar), 0, 5), "shuffle": p.shuffle is bool and p.shuffle, "casts": clampi(int(p.casts), 1, 1000), "delay": clampf(p.delay, 0.0, 10.0), "rech": clampf(p.rech, 0.0, 10.0), "mana": clampi(int(p.mana), 1, 1 << 50), "regen": clampi(int(p.regen), 0, 1 << 50), "cap": clampi(int(p.cap), 1, 400), "spread": clampf(p.spread, -90.0, 90.0), "speed": clampf(p.speed, 0.1, 10.0) if p.get("speed") is float and is_finite(p.speed) else 1.0, "always": al, "affix": own_fx, "also": few.call(p.get("also")).filter(func(q): return q is String and Mods.can_learn("always:" + q)), "knows": int(p.knows) if p.get("knows") is int or p.get("knows") is float else 0, "up": clampi(int(p.up), 0, 1000000000) if p.get("up") is int or p.get("up") is float else 0}
static func _plain(p: Dictionary) -> bool: return ["rar", "cap", "delay", "rech", "mana", "regen", "casts", "spread"].all(func(k): return (p[k] is int or p[k] is float) and is_finite(p[k])) and p.name is String and p.name.length() < 60
func _on_score(f: int, a: Array) -> void: if a.size() == 7 and a.slice(0, 3).all(func(n): return n is int) and a[4] is int and a[5] is int and a[3] is float and is_finite(a[3]) and a[6] is float and is_finite(a[6]): peer_score[f] = a
func peer_sums(id: int) -> Array:
	## What each power of somebody else does when held, see Power.sustained(). Worked out here, when we look, from what they told us, without
	## their drinks and moments of luck. Their coins count as well, so it is only made again when a hundred more or a kill changes something.
	var ps: Array = peer_powers.get(id, []); var ks: Array = peer_perks.get(id, []); var s: Array = peer_score.get(id, [0, 0, 0, 0.0, 0, 0, 1.0]); var more := {"gold": maxi(s[2], 0) / Mods.PAY_PER * Mods.PAY_PER, "opinion": maxi(s[4], 0), "interest": maxi(s[5], 0), "late": clampf(s[6], 0.0, 1.0)}
	var k := hash([ps.map(func(p): return [p.pot, p.slots, p.get("grow", {})]), ks, more, Floors.on("dry")]); if _sums.get(id, [0])[0] != k: _sums[id] = [k, _crew(ps, ks, more).map(func(p): return p.sustained())]
	return _sums[id][1]
var _sums := {}                # peer id -> [what it was made of, the forecasts]

func event(t: String, c: Color) -> void:
	## News about the room and the people in it. It goes in the chat feed, where you can scroll back to it by opening the chat.
	if Net.online: ui.chat.note(t, c)
	else: toast(t, c)
func toast(t: String, c := Color.WHITE, icon := "", sub := "") -> void: toast_added.emit(t, c, icon, sub)
func did(k: String) -> void: tut[k] = true
func is_find(id: String) -> bool: id = Mods.base(id); return finds.has(id) or not id in kit      # picked up out there, not part of the starting kit
func picked_up() -> void: _picked = true; if stats.kills >= 3: did("kill")

# ------------------------------------------------------------------ inventory
func add_mod(id: String, n := 1, quiet := false) -> void:
	if practice: return      # there is always one more
	if endless(): id = Mods.base(id)
	inv[id] = inv.get(id, 0) + n
	var m := Mods.get_mod(id); var b := Mods.base(id)
	if not quiet:
		toast(Loc.t(m.name), Mods.RARITY_COLOR[m.rar], id, "" if seen_mods.has(b) else Loc.t(m.desc))
		Sfx.play("pickup" if m.rar < 2 else "pickup_rare", -5.0)
	if not quiet: finds[b] = true; picked_up()
	if not quiet and not seen_mods.has(b): fresh[id] = true
	seen_mods[b] = true
	changed.emit()

func remove_mod(id: String) -> bool:
	if practice: return true
	if inv.get(id, 0) <= 0: return false
	inv[id] -= 1
	if inv[id] <= 0: inv.erase(id)
	return true

func refill() -> bool:
	## Everything of yours has all of its charges again. True when something had lost any.
	var any := false
	for p in powers: for i in p.slots.size(): if "#" in p.slots[i]: p.slots[i] = Mods.base(p.slots[i]); any = true
	for id in inv.keys(): if "#" in id: var k: int = inv[id]; inv.erase(id); inv[Mods.base(id)] = inv.get(Mods.base(id), 0) + k; any = true
	return any
func used_charges(pw: Power) -> void:
	## After a cast that took some: friends see what is left, and you hear about the last one.
	if pw.used == 0: return
	_build_dirty = 0.4
	for id in pw.out_of: toast(Loc.f("{0} has no charges left", [Loc.t(Mods.get_mod(id).name)]), Color("ff8a5c"), id, Loc.t("Beating a boss brings them back."))

## The bag has one place for everything in it: a second copy takes a second place, and spare potentials lie between the modules.
## There is no end to how large it can get, but like a heart every step is dearer than the one before.
const BAG := 36                # to begin with
const POCKET := 4              # and how many places you buy at a time
func bag_size() -> int: return BAG + pockets * POCKET
func pocket_price() -> int: return Asc.cost(100 + 60 * pockets)
func buy_pocket() -> bool:
	if practice or not spend(pocket_price()): return false
	pockets += 1; toast(Loc.f("Your bag has {0} places now", [bag_size()]), Color("ffd23f"), "coin"); Sfx.play("buy", -2.0); changed.emit(); save(); return true
func bag_used() -> int: return int(inv.values().reduce(func(a, v): return a + v, 0)) + pots.size()
func bag_fits(n := 1) -> bool: return practice or n <= 0 or bag_used() + n <= bag_size()      # an older save may hold more. That stays, but nothing is added to it
func can_hold(it) -> bool: return not (it is Dictionary or str(it).begins_with("m:")) or bag_fits()
var _full_t := -9999
func bag_full() -> void:
	if Time.get_ticks_msec() - _full_t < 1500: return
	_full_t = Time.get_ticks_msec(); toast(Loc.t("Your bag is full"), Color("ff7a7a"), "", Loc.t("Scrap something, put it on the ground, or buy more places with the + in your bag.")); Sfx.play("deny", -6.0)

func price(id: String) -> int: return int(Mods.RARITY_PRICE[Mods.get_mod(id).rar] * Floors.more(Floors.n))
func pot_price(p: Dictionary) -> int: return int(Mods.POT_PRICE[p.rar] * Floors.more(Floors.n))

# ------------------------------------------------------------------ making modules your own
func _regrow() -> void:
	grow.clear(); for id in own: if not own[id].is_empty(): grow[id] = Mods.word(id, own[id])
func _merged(id: String, k: String) -> void:
	own[id] = own.get(id, []) + [k]; _regrow(); touch(); save(); Sfx.play("pickup_rare", 0.0)
	toast(Loc.f("{0} is part of {1} now", [Loc.t(Mods.get_mod(k).name), Loc.t(Mods.get_mod(id).name)]), Color("ffd23f"), id, Loc.t("In every copy, for good. It takes no slot and costs half its mana."))
func fits_in(k: String) -> bool:      # could this module go into something in your rows?
	return powers.any(func(p): return p.slots.any(func(s): return s != "" and Mods.is_shot(Mods.get_mod(s)) and Mods.can_merge(s, k)))
func build_in(id: String, k: String) -> bool:
	## Your own idea: a module out of the bag, and the bag has one less.
	id = Mods.base(id); if ideas <= 0 or inv.get(k, 0) <= 0 or not Mods.is_shot(Mods.get_mod(id)) or not Mods.can_merge(id, k): return false
	jot("idea", [id, Mods.base(k)]); _thought("merge:%s:%s" % [id, Mods.base(k)]); ideas -= 1; inv[k] -= 1; if inv[k] <= 0: inv.erase(k)
	_merged(id, Mods.base(k)); return true
func _charged(i: int, what := "mana") -> void:
	for k in 2 if Floors.pays("core") else 1: Mods.learn(powers[i].pot, what)
	powers[i].set_pot(powers[i].pot); touch(); save(); Sfx.play("pickup_rare", 0.0)
	toast(Loc.f("{0} is stronger now", [Loc.pot(powers[i].pot.name)]), Color("ffd23f"), Icons.pot(powers[i].pot), OverUi.lesson(what))

# ---- what the choices after bosses were, for the cards on the build page
const PICKS := 120             # as many as others are told about
func _noted(k: String) -> void:
	## Every choice leaves a card. Perks are one themselves. Of the others we keep what it said at the time, before anything changes: a potential grows on, and may be gone one day.
	## k: the ticket. at: how many perks you had, so it can lie between them. For a potential also its name and grade, a number that it keeps (tag), what
	## strength it came to (up), mana and regeneration before and after (v), and if it counted twice (x2). m: what your own idea became, see _thought.
	if PERKS.has(k): return
	var r := {"k": k, "at": perks.size()}
	if k.begins_with("core:"):
		var i := int(k.get_slice(":", 1)); var what := _lesson(k); var p: Dictionary = powers[i].pot; var q := p.duplicate(true); var twice := Floors.pays("core"); for n in 2 if twice else 1: Mods.learn(q, what)
		if int(p.get("tag", 0)) == 0: p["tag"] = randi_range(1, 1 << 30)
		r.merge({"k": "core:%d:%s" % [i, what], "n": p.name, "rar": p.rar, "tag": int(p.tag), "up": int(q.get("up", 0)), "v": [p.mana, q.mana, p.regen, q.regen], "x2": twice}, true)
	picks.append(r)
static func _lesson(k: String) -> String: var w := k.substr(7); return w if w != "" and Mods.can_learn(w) else "mana"
func _thought(m: String) -> bool:
	for r in picks: if r.k == "idea" and not r.has("m"): r["m"] = m; return true
	return false
func whereabouts(r: Dictionary) -> int:
	## Where the potential of a pick is now: 0 and 1 in that hand, 2 in the bag, 3 not with you any more, -1 nobody knows. Of somebody else they have told us.
	if r.has("st"): return r.st
	var t: int = r.get("tag", 0); if t == 0: return -1
	var has_it := func(p: Dictionary) -> bool: return int(p.get("tag", 0)) == t
	for i in powers.size(): if has_it.call(powers[i].pot): return i
	return 2 if pots.any(has_it) else 3
static func shelf(ks: Array, ps: Array) -> Array:
	## Perks (ids) and picks in the order they were chosen.
	var out := []; var j := 0
	for i in ks.size():
		while j < ps.size() and ps[j].at <= i: out.append(ps[j]); j += 1
		out.append(ks[i])
	return out + ps.slice(j)
static func fair_pick(q) -> Dictionary:
	## A pick out of a save or from somebody else, or nothing when it makes no sense.
	if not q is Dictionary or not q.get("k") is String or q.k.length() > 120: return {}
	var num := func(v, top: float) -> int: return int(clampf(v, 0.0, top)) if (v is int or v is float) and is_finite(v) else 0
	var fits := func(m) -> bool: return m is String and m.length() < 120 and m.begins_with("merge:") and m.count(":") == 2 and Mods.can_merge(m.get_slice(":", 1), m.get_slice(":", 2))
	var r := {"k": q.k, "at": num.call(q.get("at"), 1e5)}
	if fits.call(q.k): return r
	if q.k == "idea": return r if not q.has("m") else r.merged({"m": q.m}) if fits.call(q.m) else {}
	if not (q.k.begins_with("core:0:") or q.k.begins_with("core:1:")) or not Mods.can_learn(q.k.substr(7)): return {}
	if q.get("n") is String and q.n.length() < 60 and q.get("v") is Array and q.v.size() == 4: r.merge({"n": q.n, "rar": num.call(q.get("rar"), 5.0), "up": num.call(q.get("up"), 1e9), "v": q.v.map(num.bind(1e15)), "x2": q.get("x2") is bool and q.x2, "tag": num.call(q.get("tag"), 1 << 30)})
	if q.get("st") is int or q.get("st") is float: r["st"] = num.call(q.st + 1, 4.0) - 1
	return r
func _look_back() -> void:
	## A save from before there were picks: as far as the diary and what is built into your modules can tell. Which potential it was nobody wrote down.
	picks = []; var left := own.duplicate(true); var at := 0
	var built := func(a, b) -> bool:
		var l: Array = left.get(a, []); var i := l.find(b)
		if i >= 0: l.remove_at(i)
		return i >= 0
	for e in diary:
		if not e is Array or e.size() < 4 or not e[2] is String or not e[3] is String: continue
		var k: String = e[3]
		if e[2] == "idea":      # one you had used by then
			if e.size() > 4 and built.call(k, e[4]) and not _thought("merge:%s:%s" % [k, e[4]]): picks.append({"k": "merge:%s:%s" % [k, e[4]], "at": at})
		elif e[2] != "choice": continue
		elif k in perks: at = mini(maxi(at, perks.find(k) + (3 if k == "mystery" else 1)), perks.size())
		elif k.begins_with("merge:"):
			if built.call(k.get_slice(":", 1), k.get_slice(":", 2)): picks.append({"k": k, "at": at})
		elif k == "idea": picks.append({"k": k, "at": at})
		elif k.begins_with("core:"): var r := fair_pick({"k": "core:%s:%s" % [k.get_slice(":", 1), _lesson(k)], "at": at}); if not r.is_empty(): picks.append(r)
	var open := picks.filter(func(r): return r.k == "idea" and not r.has("m")); for r in open.slice(0, maxi(open.size() - ideas, 0)): picks = picks.filter(func(q): return not is_same(q, r))
	var first := []; for a in left: for b in left[a]: first.append({"k": "merge:%s:%s" % [a, b], "at": 0})      # the diary does not go back that far
	for i in ideas - open.size(): first.append({"k": "idea", "at": 0})
	picks = first + picks

# ------------------------------------------------------------------ one life
## At every difficulty: whoever goes down gets up when a friend helps. When nobody is left standing, the run is over and its save is gone.
const LOST := 3.0              # seconds after the last one fell
var _lost := 0.0
var _hope := false             # you are down, and somebody else was not when we last looked
var _heard := true             # we know the world we are in, because it is ours or its host told us
func unlimited() -> bool: return practice or run.get("lives", false)
var lab_fly := false           # -fly in the practice room, where there is no run to spoil
func flies() -> bool: return lab_fly if practice else run.get("fly", false)
func all_down() -> bool: return player != null and players().all(func(p): return p.down or borrowed() and p.pid == _host) and not Mates.hope()

func last_stand(dt: float) -> void:
	if practice or world == "": return
	if not all_down(): _lost = 0.0; _hope = player.down; return
	if adrift or _hope and Net.retrying(): return      # we have lost touch, which says nothing about our friends
	if not unlimited() and not borrowed() and not run.get("over", false): run["over"] = true; save()      # written down at once, so closing the game is no way out
	_lost += dt; if _lost < maxf(LOST, Story.lament()) or not Net.is_host: return
	_lost = 0.0
	if not unlimited(): _fell()
	elif Waves.I.on(): Waves.I.again()      # on the map everybody gets up by themselves, see Player._status

func _fell() -> void:
	if not borrowed(): Net.cast_all("fell", [Floors.wave, Board.shared()]); return
	run.ok = false; run.erase("over")      # nobody loses a run that the sleeping host may still have. It does not count any more, or this would be a way to live forever
	if Waves.I.on(): Waves.I.again()
	else: Net.cast_all("again", [])

func fall(w: int, r) -> void:
	## Everybody was down: the run is over for all of us, and the save with it. w: the wave, 0 on the map.
	if not playing or practice or world == "": return
	hear_run(r); if Waves.I.on(): Waves.I.s.ph = "over"
	Story.lost(); jot("over", [w]); owed = 0; var card := Board.card(); var gone := world; Awards.hand_in()
	if Floors.endless(): Board.I.fallen(w, card); Net.send_all("card", [card])
	ui.show_fallen(w)
	world = ""; worlds.erase(gone); save_me(); ended = true; backs.clear()      # from here on nothing is written any more

# ------------------------------------------------------------------ and on to the next
## A room outlives its runs. Whoever has seen enough of the end wants to go back to it, and when all do, or BACK seconds after the first one,
## the host begins a new world there, with the same people, at the same level. A room on a random map gets another one each time.
const BACK := 10.0
var ended := false             # the run is over, and we are looking at how it went
var backs := {}                # peer id -> true: who wants to go on
var back_t := 0.0
var room_run := ""             # the world of the room when we came into it, to notice that it has another one now

func go_back() -> void: if ended and Net.online: Net.cast_all("back", [])
func _return(dt: float) -> void:
	if backs.is_empty() or not Net.online: return
	back_t -= dt
	if Net.is_host and (back_t <= 0.0 or backs.has(Net.my_id) and Net.peers.keys().all(func(id): return backs.has(id))): Net.cast_all("renew", [Worlds.new_id(Geo.map != 0), asc])

static func _next_run(a) -> bool:
	## [world, level]: something we can go on in without leaving. A room stays with the classic map, or with random ones.
	return a is Array and a.size() == 2 and a[0] is String and a[0].length() in range(8, 25) and a[0].is_valid_filename() and (Worlds.map_of(a[0]) == 0) == (Geo.map == 0) and a[1] is int and a[1] >= 0 and a[1] <= Asc.TOP
func _renew(a: Array, ask := false) -> void: backs.clear(); ui.on_renew.call(a[0], a[1], ask)

func toggle_lives() -> void:
	## -immortal: the run does not end any more. It is no run for the Pawaboard from then on, not even after turning it off again.
	if practice or world == "" or not Net.is_host or borrowed(): return
	_cheat("lives")

func toggle_fly() -> void:
	## -fly: jump in the air as often as you like. A cheat like -immortal, with the same price, but the practice room is free.
	if practice: lab_fly = not lab_fly; _say_fly(); return
	if world == "" or not Net.is_host or borrowed(): return
	_cheat("fly")

const COINS := 999999999      # the most that -coin gives at once
func give_coins(n: int) -> void:
	## -coin 500: that many coins for everybody here, each time. A cheat like -immortal, with the same price.
	if practice or world == "" or n < 1 or not Net.is_host or borrowed(): return
	_cheat("", n)

func _cheat(k: String, coins := 0) -> void:
	var r := Board.shared(); r.cheat = true; r.ok = false
	if k != "": r[k] = not r[k]
	Net.cast_all("lives", [r, coins])

func hear_run(r, coins := 0) -> void:
	## What the host says about the run. Things won with a cheat make it one that does not count, whoever brings them along.
	if not Board.sane(r): return
	var mine: bool = run.get("cheat", false); var had := unlimited(); var flew := flies(); run.merge(r, true)
	if unlimited() or not Net.is_host and not all_down(): run.erase("over")
	if mine and not run.cheat: run.cheat = true; run.ok = false; Net.to_host("cheat", [])
	if coins > 0: gold += coins; toast(Loc.f("You got {0} coins", [Kit.num(coins)]), Color("ffd23f"), "coin", Loc.t("This run does not count for the Pawaboard.")); Sfx.play("coin"); changed.emit()
	if unlimited() != had: _say_lives()
	elif flies() != flew: _say_fly()
	elif run.cheat and not mine and coins == 0: toast(Loc.t("This run no longer counts for the Pawaboard"), Color("ff8a9a"), "skull", Loc.t("Somebody here has used a cheat."))

func _say_fly() -> void:
	if flies(): toast(Loc.t("Unlimited jumps"), Color("ffd23f"), "p_jump", Loc.t("Jump in the air as often as you like.") if practice else Loc.t("Jump in the air as often as you like. This run does not count for the Pawaboard."))
	else: toast(Loc.t("No more unlimited jumps"), Color("ff5a5f"), "p_jump", "" if practice else Loc.t("It still does not count for the Pawaboard."))

func _say_lives() -> void:
	if unlimited(): toast(Loc.t("Unlimited lives"), Color("ffd23f"), "heart", Loc.t("This run does not end when everybody is down, and does not count for the Pawaboard."))
	else: toast(Loc.t("You have one life"), Color("ff5a5f"), "heart", Loc.t("When everybody is down, the run is over. It still does not count for the Pawaboard."))

# ------------------------------------------------------------------ the lift to the next world, and the endless waves
func room_world() -> String: return Net.world if Net.online and Net.world != "" else world
func lift_open() -> bool: return playing and not practice and not Floors.endless() and bosses_down.has(Geo.DAIS.boss)      # it is the book she leaves behind, see Pois.lectern
func take_lift() -> void:
	## Out of a world where LADY CLAUDE is beaten and into the next one (NG+), Floors.STRIDE levels higher, with everything you carry. The host decides, and there is no way back.
	if Net.is_host and lift_open() and not boss: Net.cast_all("renew", [Worlds.after(room_world()), asc])

func follow(id: String) -> bool:
	## Goes on in a world that comes after one of ours, with everything from there, and in its place among the saves. Whoever left before the others took the lift comes in this way, too.
	var was := worlds.before(id); if was == "": return false
	open_world(was); var o: Dictionary = worlds.all[was]; var l: Array = o.bosses + my_bosses.keys() + made_up.keys(); var seen := {}; for b in l: seen[b] = true
	skipped += (0 if seen.has(Geo.DAIS.boss) else maxi(EVERY - seen.size(), 0)) + EVERY * (Worlds.plus_of(id) - Worlds.plus_of(was) - 1)
	world = id; my_bosses = {}; made_up = {}; bosses_down = {}; stations = {}; found = {}; fog.clear(); won = false; lying = {}; gifts = 0; rerolls = 0; passed = []; luck = randi(); jot("plus", [Floors.plus])
	worlds.put(id, {"name": o.name, "code": o.code, "pals": o.pals, "asc": asc, "t": Worlds.now(), "kept": o.kept, "p": JSON.parse_string(_pack())}); worlds.erase(was); return true

func say_plus() -> void: toast(Loc.f("NG+{0}", [Floors.plus]), Color("ffce8a"), "door", Loc.f("Everything here is {0} levels higher than in the first world. You still have all that you carried.", [Floors.base()]))

func gifted() -> void:      # Power Contract pays as it is signed
	var rng := RandomNumberGenerator.new(); rng.randomize(); give(pack_pot(Floors.mature(rng, Mods.roll_type(rng, rng.randi() % Mods.POT_KINDS.size(), 4))))

func keep_up(w: int) -> void:
	## Every wave you see for the first time. Whoever joins friends further on gets enough to be of use there, not as much as they won on the way.
	if w <= top or practice: return
	var new := top == 0; var missed := w - 1 - top; if new: rec_from = record
	top = w; if w > record and not run.get("cheat", false): record = w; save_me()
	var rng := RandomNumberGenerator.new(); rng.randomize()
	if new:      # there is no map to look around on first
		owed += 1; gold += 150; give(Loot.core(rng, 1.0, 0.0, 1), true); for i in 5: add_mod(Loot.module(rng, "goods", 1.0, 0.0, [Mods.T.MOD, Mods.T.PROJ, Mods.T.MULTI, Mods.T.MOD, -1][i]).substr(2), 1, true)
	if missed > 0: _supplies(rng, missed, w)

func _supplies(rng: RandomNumberGenerator, missed: int, w: int) -> void:
	var l := Floors.far_of(w); var up := Floors.strength(Floors.level(w)) - 1; var k := float(missed) / Floors.BLOCK
	var cores := ceili(minf(k * 0.4, 6.0))
	for i in mini(ceili(minf(missed * 0.7, 60.0)), maxi(bag_size() - bag_used() - cores, 0)): add_mod(Loot.module(rng, "goods", l, 0.0, [Mods.T.PROJ, Mods.T.MOD, Mods.T.MULTI, -1][i % 4]).substr(2), 1, true)
	for i in cores: give(Loot.core(rng, l, 0.0, 1), true)
	hearts += int(k * 0.4); _even(int(Floors.felled(l))); owed += ceili(minf(k, 8.0)); gold += int(minf(missed, 60) * (7.0 + 2.4 * l) * Floors.more(up + 1))
	if up > 0:
		for p in powers: while p.pot.get("up", 0) < up and p.pot.get("up", 0) < 1000: Mods.charge(p.pot)
	_regrow(); recompute(); player.hp = player.max_hp; touch(); save()
	toast(Loc.f("Your friends are at wave {0}", [w]), Color("ffd23f"), "skull", Loc.t("You got modules, coins and stronger potentials to keep up with them."))

func make_up() -> void:
	## Whoever comes to friends on the map later can never beat the bosses that are down already. Once for each of them they get about
	## what it would have brought by now, see Loot.catch_up, and choose its perk on the page with their powers. Whoever comes back keeps what they got.
	var missed := bosses_down.keys().filter(func(b): return not my_bosses.has(b) and not made_up.has(b))
	if missed.is_empty() and skipped == 0 or practice or Floors.endless(): return
	var rng := RandomNumberGenerator.new(); rng.randomize(); var kit := Loot.catch_up(rng, missed.size() + skipped, int(Floors.far(Floors.base() + tier())), bag_size() - bag_used(), my_bosses.is_empty() and made_up.is_empty() and skipped == Floors.plus * EVERY)
	kit.gold = int(kit.gold * Floors.more(Floors.n))
	var mods := 0
	for it in kit.items:
		if it is Dictionary: pots.append(it.pot)
		else: var id: String = it.substr(2); add_mod(id, 1, true); mods += 1; if not seen_mods.has(Mods.base(id)): fresh[id] = true
	gold += kit.gold; owed += kit.perks; for b in missed: made_up[b] = true
	if skipped > 0:      # worlds before this one: also the max HP that people have who come from there, and potentials as strong as those around here
		hearts += roundi((Floors.vigor(Floors.STRIDE) - 1.0) * 4.0 * skipped / EVERY); skipped = 0; _regrow(); recompute(); if not player.down: player.hp = player.max_hp
		for p in powers: while p.pot.get("up", 0) < mini(Floors.n - 1, 1000): Mods.charge(p.pot)
	recompute(); touch(); save()
	toast(Loc.f("Modules ×{0} · potentials ×{1} · coins ×{2} · perks to choose ×{3}", [mods, kit.items.size() - mods, kit.gold, kit.perks]), Color("ffd23f"), "perk", Loc.f("For the bosses that were down before you came. {0} opens your powers.", [key_name("build")]) + " " + Loc.t("With it you do at most four fifths of the host's damage.")); Sfx.play("pickup_rare", -3.0)

func meet() -> Vector3:
	## Where whoever comes in now begins, on the map: next to the host, or at the station nearest to them while they fight or are down. INF: in town, as always.
	if player == null or practice or Floors.endless(): return Vector3.INF
	var at := player.global_position
	if not player.down and player.is_on_floor() and Geo.where(at) == 0 and not (boss and boss.global_position.distance_to(at) < 150.0) and Enemies.I.units.all(func(e): return e.is_dummy() or e.global_position.distance_to(at) > 30.0): return at + Vector3(0, 0.3, 0)
	var best := {}
	for q in World.I.data.poi: if q.t == "station" and Geo.where(q.p) == 0 and (best.is_empty() or q.p.distance_to(at) < best.p.distance_to(at)): best = q
	return Vector3.INF if best.is_empty() else best.p + Vector3(0, 0.3, 3.0)

func _even(n: int) -> int:
	## Whoever comes later could never beat the bosses that are down already, and everything there hits as hard as if they had. So they get the hearts.
	var k := maxi(n - gifts, 0); gifts += k; hearts += k; return k
func _grow(k: int) -> void: gifts += k; hearts += k; _grown(k)      # what a boss does for everybody, see Floors.BODY
func _grown(k: int, why := "") -> void:
	var was: float = player.max_hp; recompute(); if not player.down: player.hp += player.max_hp - was
	toast(Loc.f("+{0} max HP", [roundi(k * 25.0)]), HEARTS.heart2[2], "heart2", why)

func spend(n: int, purpose := 0) -> bool:
	if gold < n:
		if Net.lab.active: Net.lab.event(8,[n,gold,0,purpose])
		toast(Loc.f("Not enough coins. That costs {0}", [Kit.num(n)]), Color("ff7a7a")); Sfx.play("deny", -6.0)
		return false
	gold -= n; Awards.note("spent", n); changed.emit()
	if Net.lab.active: Net.lab.event(8,[n,gold,1,purpose])
	return true

func pack_pot(p: Dictionary) -> Dictionary: return {"pot": p}

func give(it, quiet := false) -> void:
	if not can_hold(it):
		bag_full()
		drops.add(player.center(), 0, [it], loot_id(), true, true)
		return
	if not quiet: picked_up()
	if it is Dictionary:
		pots.append(it.pot); toast(Loc.f("Potential: {0}", [Loc.pot(it.pot.name)]), Mods.RARITY_COLOR[it.pot.rar], Icons.pot(it.pot)); Sfx.play("pickup_rare", -4.0); changed.emit()
	elif it.begins_with("m:"): add_mod(it.substr(2), 1, quiet)
	elif HEARTS.has(it):
		hearts = snappedf(hearts + HEART_HP[it] / 25.0, 0.1); recompute(); if player: player.hp = player.max_hp
		toast(Loc.f("+{0} max HP", [HEART_HP[it]]), HEARTS[it][2], it); Sfx.play("pickup_rare", 0.0)
	else:
		var k: String = it if DRINKS.has(it) else (["cola", "cola", "brew", "rage", "soup"][randi() % 5])
		drinks[k] += 1; toast(Loc.t(DRINKS[k][0]), DRINKS[k][2], k); Sfx.play("pickup", -5.0); changed.emit()

func drink(k: String) -> void:
	if player == null: return
	if player.down: toast(Loc.t("Not while you are down")); Sfx.play("deny", -8.0); return
	if drinks.get(k, 0) <= 0: toast(Loc.f("No {0} left", [Loc.t(DRINKS[k][0])]), DRINKS[k][2], k); Sfx.play("deny", -8.0); return
	if k == "cola" and player.hp >= player.max_hp: toast(Loc.t("Already at full HP")); return
	if not practice: drinks[k] -= 1; Awards.note("drink")
	Sfx.play("drink", -2.0)
	match k:
		"cola": player.heal(player.max_hp * 0.5, true)
		"brew": buff.brew = BUFF_T.brew; for p in powers: p.mana = p.pot.mana; p.wait_rech = 0.0
		_: buff[k] = BUFF_T[k]
	Fx.shell(player.center(), 2.4, DRINKS[k][2], 0.4); Feats.drank(k)
	touch()

# ------------------------------------------------------------------ loot
var _lid := randi() << 6
func loot_id() -> int: _lid += 64; return (Net.my_id << 44) | _lid      # room for 64 items in one go

func nearby(pos: Vector3, include := -1) -> Array:
	return players().filter(func(p): return p.pid == include or p.global_position.distance_to(pos) <= 40.0).map(func(p): return p.pid)

func prizes(pos: Vector3, rolls: Dictionary) -> void:
	## Everybody gets their own, and nobody sees what the others got.
	for id in rolls:
		var r: Dictionary = rolls[id]
		if r.gold > 0 or not r.items.is_empty(): Net.send_to(id, "haul", [pos, r.gold, r.items, loot_id()])

func spawn_drop(pos: Vector3, g: int, items: Array, base: int, thrown := false, mine := false, earned := false) -> void:
	if player == null: return
	drops.add(pos, int(g * (1.0 + stat("gold")) * (2.0 if Floors.pays("cash") else 1.0)) if earned or player.global_position.distance_to(pos) < 95.0 else 0, items, base, thrown, mine)

func throw_item(it, away := false) -> void:
	## With away it was dropped on purpose, and you do not pick it up again before you have been out of its reach.
	var p := player.center() + player.aim_flat() * 1.8; var id := loot_id()
	if away and Net.lab.active: Net.lab.give(it,id)
	Net.cast_all("drop", [p, 0, [it], id, true])
	if away and drops.shared.has(id): drops.shared[id]["left"] = true; drops.shared[id]["gift"] = true

func throw_drink(k: String) -> void:
	if practice or drinks.get(k, 0) <= 0: return
	drinks[k] -= 1; throw_item(k, true)

func _on_take(from: int, a: Array) -> void:       # host arbitrates what somebody dropped for the others
	if not Net.is_host: return
	if drops.gone.has(a[0]): Net.send_to(from, "taken", [a[0], drops.gone[a[0]]])      # decided before, but the answer got lost
	elif drops.shared.has(a[0]) and not drops.shared[a[0]].has("own"): Net.cast_all("taken", [a[0], from])
func _on_taken(_f: int, a: Array) -> void: drops.taken(a[0], a[1])

func on_hit(crit: bool, dmg: float, e: Node3D = null) -> void:
	if e and e.is_dummy(): _dummy += 1; if _dummy > 1: did("dummy")
	if tut.has("lab") and not ui_open: did("test")
	combo = mini(combo + 1, 10); hitmark.emit(crit); if practice: _hits.append([0.0, dmg])
	stats.best = maxf(stats.best, dmg)
	var st: float = stat("steal") + Weather.K[Weather.I.here].get("bite", 0.0)
	if st > 0.0: player.sip(dmg * st)

var _touch_at := -9.0
func on_touch(el: int) -> void: if Fx.I.now - _touch_at > 0.15: _touch_at = Fx.I.now; touched.emit(el)
var dots := []                 # practice: [age, damage] from burning and poison, which no number counts
func on_dot(a: Array) -> void:
	var e = Enemies.I.by_id.get(a[0]); if e == null: return
	Fx.number(e.center() + Vector3.UP * e.half, a[1], Mods.ELEM_COLOR[1] if int(a[2]) & 1 else (Mods.ELEM_COLOR[8] if int(a[2]) & 8 else Color("ff8a94"))); if practice: dots.append([0.0, a[1]])

func on_kill(e: Enemy, by: int, loot := Vector3.INF) -> void:
	if by <= Mates.PID: var m := Mates.I.by_id(by); if m and not m.remote: m.killed(e)
	if by == Net.my_id:
		if Floors.on("dry"): for p in powers: p.mana = minf(p.mana + p.pot.mana * 0.25, p.pot.mana)
		stats.kills += 1; Feel.I.killed(e); if stats.kills >= 3 and _picked: did("kill")
		if player: player.fx.killed(e)
	if player: player.fx.shared(e, by)
	if e.boss: _boss_dead(e, loot if loot.is_finite() else e.center())

# ------------------------------------------------------------------ bosses
func boss_started(b: Boss) -> void:
	boss = b
	if b.type != Geo.DAIS.boss and not (b is Persona and b.human()): banner.emit(b.title(), Loc.t(Geo.BOSS_SUB[b.type]) if b.mate == "" else Loc.t("They signed something together. It fights like both."), b.rig.glow)      # whoever is somebody introduces herself
	did("boss")
	boss_changed.emit()

func boss_fled(b: Boss) -> void:
	if Net.lab.active: Net.lab.boss(b,false)
	event(Loc.f("{0} got bored and left", [b.title()]), Color("c9d1e0")); boss = null; boss_changed.emit()

func sig_left(type: String) -> bool:
	## A gift or another player's roll does not use up my chance.
	if not BossDB.B.has(type): return false
	var g: String = BossDB.B[type].sig
	return not sigs.has(g)

func modules_owned() -> int:
	var n := 0
	for k in inv: n += inv[k]
	for p in powers: n += p.slots.filter(func(s): return s != "").size()
	return n

static func _fight(b: Boss) -> Dictionary:
	## Our own part in it, for tuning bosses: damage per second and seconds, both from our first hit on, and for how many its health was.
	if b.my_part.is_empty() or b.my_part[0] < 1.0 or Game.run.get("mate", false): return {}      # with an AI teammate it says nothing about our build
	return {"dps": int(clampf(b.my_part[0] / maxf(b.my_part[1], 1.0), 1.0, 1e15)), "s": ceili(b.my_part[1]), "p": b.party}

func _boss_dead(b: Boss, loot: Vector3) -> void:
	if Net.lab.active: Net.lab.boss(b,true)
	Photo.I.due(b); if Net.is_host: Story.fell(b)
	if practice: banner.emit(Loc.f("{0} defeated", [b.title()]), "", Color("ffd23f")); boss = null; boss_changed.emit(); return
	if Geo.GUEST.has(b.type):      # no world boss: only what they leave behind
		Enemies.I.after_boss(b, loot); banner.emit(Loc.f("{0} defeated", [b.title()]), "", Color("ffd23f")); Sfx.play("victory", -3.0); boss = null; boss_changed.emit(); save(); return
	var mine: bool = not my_bosses.has(b.type) and not made_up.has(b.type) and b.credit.has(Net.my_id)
	if mine: my_bosses[b.type] = true; jot("boss", [b.type, int(b.bt), int(stats.deaths)])
	if mine and not Floors.endless(): count("boss", {"b": b.type, "l": Geo.boss_level(b.type), "t": int(stats.time / 60.0), "mods": modules_owned()}.merged(_fight(b)))      # how long it took and what they had by then
	if mine or b.credit.has(Net.my_id): Feats.beat_boss(player)
	var was := tier(); var low := Floors.lead; bosses_down[b.type] = true; Floors.climb(tier()); rise(); stats.bosses += 1; Net.tell(bosses_down.keys())
	if tier() > was and not Floors.endless(): poi.opening(tier())
	if Floors.lead > maxi(low, Floors.BEHIND) and not Floors.endless(): var at := Floors.lead - Floors.BEHIND + Floors.base() + 1; later(12.0, func(): toast(Loc.f("No region is below level {0} any more", [at]), Color("ff9f5a"), "", Loc.t("The monsters far behind you have caught up.")))
	if not Floors.endless(): Enemies.I.after_boss(b, loot)
	if refill(): touch(); later(1.5, func(): toast(Loc.t("Your modules have all their charges again"), Color("8dffb0"), "refresh"))
	if mine and (Floors.endless() or gifts < maxi(bosses_down.size(), my_bosses.size())): _grow(1)      # not again for one you were made even for
	banner.emit(Loc.f("{0} defeated", [b.title()]), _count_down() if Geo.arena(b.type).b < Geo.MAIN else Loc.t("She left a flower between the pages") if b.type == Geo.DAIS.boss else Loc.t("Hardly anybody knows it was there"), Color("ffd23f"))
	if not mine and b.credit.has(Net.my_id): later(3.0, func(): toast(Loc.t("You already have the perk of this boss"), Color("ffd23f")))
	Sfx.play("victory", 0.0); if Net.online: event(Loc.f("{0} defeated", [Loc.t(Geo.BOSS_NAME[b.type])]), Color("ffd23f"))
	var fell := Loc.t(Geo.BOSS_NAME[b.type]); var b_last := b.type == Geo.DAIS.boss; later(9.0, func(): if tier() < Geo.ARENAS.size() and not Floors.endless() and not b_last: toast(Loc.f("The camp near {0} got tougher and richer. It is on your map.", [fell]), Color("ff9f5a")))      # the boss itself is gone by then
	if b_last and not Floors.endless(): later(8.0, func(): if lift_open(): toast(Loc.t("Her book is a lift now"), Color("ffce8a"), "door", Loc.t("It goes to the next world, ten levels higher, and you keep everything. It waits on the terrace.")))
	boss = null; boss_changed.emit()
	if mine:
		owed += 1
		later(3.5, func(): toast(Loc.t("You can choose a perk"), Color("ffd23f"), "perk", Loc.f("It waits on the page with your powers until you want it. {0} opens that page.", [key_name("build")])); Sfx.play("pickup_rare", -3.0))
	if Floors.endless() and b.type == "algorithm": deals.append(owed)
	if b.type == "algorithm" and not won and not Floors.endless():
		won = true; Awards.hand_in()
		later(6.0, func(): victory.emit())
	save()

func _count_down() -> String:
	if Floors.endless(): return Loc.f("Wave {0} is over. Next in line: {1}", [Floors.wave, Loc.t(Geo.BOSS_NAME[Floors.boss_of(Floors.wave + Floors.BLOCK)])])
	return Loc.f("{0} of {1} world bosses down", [tier(), Geo.ARENAS.size()])
var deals: Array = []         # the choices that THE ALGORITHM pays in the endless waves, by how many were waiting

func perks_left() -> Array: var l := PERKS.keys().filter(func(k): return not k in perks and Team.offered(k)); l.shuffle(); return l
func choices() -> int: return 0 if practice else owed      # how many are waiting on the build page
func deal(l: Array) -> Array:
	## The tickets of your next choice. Nobody sees them before you ask: l are the ones you put away, which stay the same as long as they fit.
	if l.is_empty(): dealt_at = 0
	elif not stale(l): return l
	l = tickets(); dealt_at = _nth(); _asked = [l, Time.get_ticks_msec()]
	if l.is_empty(): owed = 0
	return l
var _asked := [[], 0]
var dealt_at := 0              # how many choices were waiting when these tickets were dealt. They can lie there while the next boss falls
func _nth() -> int: return dealt_at if dealt_at in range(1, owed + 1) else owed
func stale(l: Array) -> bool:
	## Is there something in it that you have by now, or that fits nowhere any more?
	return l.any(func(k):
		var a: PackedStringArray = k.split(":")
		if a[0] == "merge": return not Mods.can_merge(a[1], a[2])
		return k in perks or a[0] == "core" and a[2] == "always" and a[3] in Mods.gifts(powers[int(a[1])].pot))
func jot(what: String, a := []) -> void:
	if practice or run.get("cheat", false): return
	diary.append([int(stats.time), Floors.wave, what] + a); if diary.size() > DIARY: diary.pop_front()
const SECOND := 2             # so many tickets more with Second Opinion
func tickets() -> Array:
	## What the next choice is between. In the endless waves it is the same again after a reload, as long as you carry the same.
	## Everybody has their own luck with it, or players who are equally far would be offered the same.
	## Whoever paid for others does not get the same ones, as long as there are enough: see reroll.
	var l := perks_left(); l.sort(); var others := l.filter(func(k): return not k in passed); var more := SECOND if has("second") else 0; if others.size() > Floors.TICKETS + more: l = others
	var from := [world, Floors.n, _nth(), perks.size(), own.values().reduce(func(n, q): return n + q.size(), 0), powers.map(func(p): return p.pot.get("up", 0) + p.pot.get("knows", 0)), ideas, luck]
	var best := []; var least := 99
	for i in 1 if passed.is_empty() else 4:
		var rng := RandomNumberGenerator.new(); rng.seed = hash(from + ([rerolls, i] if rerolls > 0 else []))
		var t := Team.deal(Floors.tickets(rng, powers, grow, l, _nth() in deals, inv.keys().filter(func(k): return inv[k] > 0 and fits_in(k)), perks.size(), more), l, rng)
		var same := t.filter(func(k): return k in passed).size(); if same < least: best = t; least = same
		if same == 0: break
	return best

const REROLL := 50
func reroll_cost() -> int: return REROLL * (rerolls + 1)
func reroll(shown: Array) -> Array:
	## Other tickets instead of the ones on the screen. 50 coins the first time and 50 more each time after that, for the whole run: a new boss does not make it cheap again.
	## Returns the new ones, or nothing if you cannot pay or there are no others.
	var cost := reroll_cost(); var was := passed
	if owed <= 0 or practice or not spend(cost): return []
	rerolls += 1; passed = shown.duplicate(); var l := tickets()
	if l.is_empty() or l.all(func(k): return k in shown):
		rerolls -= 1; passed = was; gold += cost; changed.emit(); toast(Loc.t("There is nothing else to offer you"), Color("ff7a7a")); Sfx.play("deny", -6.0); return []
	jot("reroll", [cost, shown]); _asked = [l, Time.get_ticks_msec()]; Sfx.play("buy", -4.0); save(); return l

func choose_perk(k: String) -> void:
	jot("choice", [k, _asked[0], (Time.get_ticks_msec() - int(_asked[1])) / 1000])
	var at := _nth(); deals = deals.filter(func(d): return d != at).map(func(d): return d - int(d > at)); owed = maxi(owed - 1, 0); dealt_at = 0; passed = []; _noted(k)
	if k.begins_with("merge:"): _merged(k.get_slice(":", 1), k.get_slice(":", 2)); return
	if k.begins_with("core:"): _charged(int(k.get_slice(":", 1)), k.get_slice(":", 2) + (":" + k.get_slice(":", 3) if k.count(":") > 2 else "")); return
	if k == "idea": ideas += 1; tut.erase("idea"); toast(Loc.t("Your Own Idea"), Color("ffd23f"), "omg", Loc.f("Open your powers, go to a module in the bag and press {0}.", [Pad.cap("clear")]) if Pad.live() else Loc.t("Open your powers, point at a module in the bag and press J.")); Sfx.play("pickup_rare", 0.0); save(); return
	add_perk(k)
	if k == "mystery": for q in perks_left().filter(func(x): return x != "second").slice(0, 2): add_perk(q)
	save()

func toggle_perk(k: String) -> void:      # practice room
	if k in perks: perks.erase(k)
	else: perks.append(k)
	touch()
func add_perk(k: String) -> void:
	perks.append(k); toast(Loc.f("Perk: {0}", [Loc.t(PERKS[k][0])]), OverUi.tint(k), OverUi.icon(k), Loc.t(PERKS[k][1])); Sfx.play("pickup_rare", 0.0); touch(); save()

# ------------------------------------------------------------------ peers
func _peer_in(id: int) -> void:
	if not playing: return
	_add_puppet(id)
	event(Loc.f("{0} joined", [name_of(id)]), Color("8dffb0"))
	Net.send_to(id, "build", my_build()); Net.send_to(id, "score", _my_score()); send_look(id); Story.tell(id)
	if Net.is_host: _send_world(id, true)

func _send_world(id: int, fresh: bool) -> void:
	var d := _state().merged({"ids": Enemies.I.by_id.keys(), "loot": drops.shared_list(), "gone": drops.gone, "fresh": fresh, "found": found.keys(), "fog": fog.pages()})
	var at := meet() if fresh else Vector3.INF; if at.is_finite(): d.meet = at
	Net.send_to(id, "world", [d])
	Enemies.I.sync_to(id)
	Net.send_to(id, "wsync", [_pulse(true)])      # after the monsters: part of it belongs to the boss

var _ran_world := true            # we were the host until the last change
func _renumber() -> void:
	## Numbers belong to a room. Whatever is filed under ours has to move when it changes.
	if player == null or player.pid == Net.my_id: return
	for e in Enemies.I.units:
		var records := [e.credit, e.last_hit]
		if e.boss: records.append_array([e.shares, e.saved.get("credit", {}), e.saved.get("shares", {})])
		for c in records:
			var mine = c.get(player.pid)
			c.clear()
			if mine != null: c[Net.my_id] = mine
	player.pid = Net.my_id

func _old_world() -> void:
	## Lets go of monsters and unsettled business that belong to a world we are leaving.
	Waves.I.let_go(); Enemies.I.clear(); Combat.I.clear(); poi.refund_all(); poi.arcs = {}; poi.relight(); drops.keep()
	if boss: boss = null; boss_changed.emit()

func _peer_out(id: int) -> void:
	Enemies.I.books.erase(id)
	for e in Enemies.I.units:
		e.last_hit.erase(id); e.credit.erase(id)
		if e.boss: for c in [e.shares, e.saved.get("credit", {}), e.saved.get("shares", {})]: c.erase(id)
	if id == _host: _host = -1      # the next one with this number is somebody else
	if puppets.has(id):
		if Net.online: event(Loc.f("{0} left", [puppets[id].pname]), Color("c9d1e0"))
		puppets[id].queue_free(); puppets.erase(id)
	for d in [peer_builds, peer_perks, peer_picks, peer_powers, peer_score, backs]: d.erase(id)

func _add_puppet(id: int) -> void:
	if puppets.has(id) or not Net.peers.has(id): return
	if worlds.all.has(world): var w: Dictionary = worlds.all[world]; w.pals = ([Net.peers[id].name] + w.pals.filter(func(n): return n != Net.peers[id].name)).slice(0, 5)      # shown on the save
	var p := Puppet.new(); p.pid = id; p.pname = Net.peers[id].name; p.color = Net.peers[id].color; p.look = Net.peers[id].get("look", [])
	World.I.get_parent().add_child(p); puppets[id] = p
	if not tut.has("emote"): did("emote"); toast(Loc.f("Hold {0} to dance with {1}, or to taunt monsters", [key_name("emote"), p.pname]), Color("ffd23f"))

func _pulse(full: bool) -> Dictionary:
	## What a guest needs to agree with the host, and to carry on if the host leaves. Times are sent as what is left, because every clock starts at a different moment.
	var d := {"tod": World.I.tod, "en": Enemies.I.state(), "arc": poi.arcs, "wave": Waves.I.pulse()}
	if full: d["open"] = poi.open_left(); d["wins"] = poi.wins.duplicate(); d["wx"] = Weather.I.sync()
	return d

func _apply_state(d: Dictionary) -> void:
	if absf(World.I.tod - d.tod) > 0.004: World.I.tod = d.tod
	Enemies.I.apply_state(d.en); poi.arcs = d.arc; poi.relight(); Waves.I.hear(d.get("wave", []))
	if d.has("open"): poi.apply_open(d.open); poi.apply_wins(d.get("wins")); Weather.I.apply(d.wx)

func enter_room() -> void:
	## Called once connected while in the world.
	for id in puppets.keys(): puppets[id].queue_free()
	puppets.clear(); for d in [peer_builds, peer_perks, peer_picks, peer_powers, peer_score]: d.clear()
	for id in Net.peers: _add_puppet(id)
	_renumber(); _ran_world = Net.is_host; if room_run == "": room_run = Net.world      # we came with a run of our own
	Enemies.I.report_loot()
	if not Net.is_host: _old_world(); Mates.I.clear()      # what we carried on with while the line was dead. The host says who there is
	Net.send_all("build", my_build()); Net.send_all("score", _my_score()); send_look(0); Story.tell(0); Net.tell(bosses_down.keys())

func _my_score() -> Array: return [int(stats.kills), int(stats.deaths), gold, float(stats.dmg), int(grown.opinion), int(grown.interest), late]

func send_look(id: int) -> void:      # 0: everyone
	if id == 0: Net.send_all("look", [color, look])
	else: Net.send_to(id, "look", [color, look])

func _on_look(f: int, a: Array) -> void:
	if not Net.peers.has(f) or a.size() < 2: return
	var c := posmod(int(a[0]), HERO_COLORS.size()); var l := Look.fix(a[1]); Net.peers[f].color = c; Net.peers[f].look = l
	if puppets.has(f): puppets[f].restyle(c, l)

var _greeted := ""              # the room whose welcome we have already read
var _arrived := false           # we came in just now and stand in town. The host says where to begin instead, see meet
func _hear_world(f: int, a: Array) -> void:
	if f == Net.my_id or not _sane(a) or not (f == _host or not Net.is_host and f == Net.host_id and a[0].has("ids")): return
	var r = a[0].get("room")
	if playing and not Net.is_host and _next_run(r) and r[0] != room_run:      # they went on to another run while our line was dead, or before the server knew
		if Worlds.map_of(r[0]) != Geo.map: _renew(r, true); return      # nothing of this fits the map we are on. We ask again once we have theirs
		_renew(r)
	if _wait: _restore(true)      # only once, and only if the host actually supplied the rest of the world
	_host = -1; _wait = false; adrift = false; _on_world(f, a)

static func _sane(a: Array) -> bool:
	if a.is_empty() or not a[0] is Dictionary or not a[0].get("tod") is float or not is_finite(a[0].tod): return false
	for k in ["bosses", "opened", "shops"]: if not a[0].get(k) is Dictionary: return false
	return a[0].get("props") is Array and a[0].get("camps") is Array and a[0].get("wx") is Array

func _on_world(_f: int, a: Array) -> void:
	var d: Dictionary = a[0]
	if _f != 0:      # not from a save
		var knew := _heard; _heard = true
		if not d.get("site") is Dictionary or d.site.is_empty():      # on the map. The waves see to it themselves
			if d.get("over", false):      # it ended before we came, or while our line was dead
				if knew: fall(0, d.get("run"))
				else: ui.too_late()
				return
			hear_run(d.get("run"))
		Daily.hear(d.get("daily"))
	Story.open(d.get("story")); World.I.tod = d.tod
	bosses_down = d.bosses; Floors.climb(tier()); rise()
	World.I.apply_prop_sync(d.props)
	poi.opened = {}; for id in d.opened: if poi.nodes.has(id) and poi.nodes[id].d.t == "chest": poi.opened[id] = World.I.gt - maxf(float(d.opened[id]), 0.0)      # arcades used to rest after a win, and older saves still say so
	poi.refresh(); poi.apply_wins(d.get("wins")); Enemies.I.apply_camps(d.camps)
	Enemies.I.apply_shelters(d.get("shelters", []))
	if _f == 0: poi.apply_shops(d.shops)
	if _f == 0: Mates.I.restore(d.get("mates", []))
	elif not Net.is_host: Mates.I.hear(d.get("mates", []))
	if not d.has("ids"): Weather.I.apply(d.wx); changed.emit(); boss_changed.emit(); return      # from a save
	_on_found(0, [d.get("found", [])]); if not found.is_empty(): Net.send_all("found", [found.keys()])
	fog.merge(d.get("fog")); Net.send_all("fog", [fog.pages()])
	if d.get("site") is Dictionary and not d.site.is_empty():      # before the monsters come, they are sent after this
		asc = Asc.TOP; var w := [d.site, d.get("wave"), d.get("paid", 0), d.get("run")]
		if Net.is_host: Waves.I.take(w)
		else: Waves.I._on_wave(w)
	Enemies.I.keep_only(d.ids); drops.agree(d.loot, d.gone)
	var met := false
	if not Floors.endless():
		var more := _even(bosses_down.size())
		if more > 0: _grown(more, Loc.t("For the bosses your friends have beaten already."))
		if d.fresh and _arrived and not Net.is_host and d.get("meet") is Vector3 and d.meet.is_finite() and player and not player.down: player.land(d.meet, false); met = true
	if not Net.is_host: _arrived = false
	if d.fresh and _greeted != Net.room and Floors.endless(): _greeted = Net.room; toast(Loc.f("{0} hosts this world: wave {1}", [name_of(Net.host_id), Floors.wave]), Color("9fe8ff"))
	if d.fresh and _greeted != Net.room: _greeted = Net.room; toast(Loc.f("{0} hosts this world: {1} of {2} bosses down", [name_of(Net.host_id), tier(), Geo.ARENAS.size()]), Color("9fe8ff"), "", Loc.t("You begin close to them.") if met else Loc.t("Use a station to reach a friend."))
	if d.fresh and not Net.is_host and not Floors.endless(): make_up()
	if Net.is_host:      # they were late, see Net.host_changed: everybody else followed the world that we began without them
		Net.tell(bosses_down.keys()); for id in puppets: if id != _f: _send_world(id, false)
	changed.emit(); boss_changed.emit()

var _beat := 60.0; var _begun := false
func count(e: String, d := {}) -> void:
	## What the anonymous counts hear about a run, with its ascension. After a cheat they hear nothing more. The practice room is no run.
	if not practice:
		if run.get("cheat", false): return
		d.a = asc
	Count.say(e, d)

func count_fall(at: Vector3) -> void:
	## The level is that of the region, whatever map it is on, and next to a boss it is the boss's: the lake has none of its own. In the endless waves places have no level.
	var d := {}
	if not Floors.endless():
		d.l = Floors.wild(World.I.biome(at.x, at.z, at.y))
		if is_instance_valid(boss) and Geo.together(at, boss.arena) and Vector2(at.x - boss.arena.x, at.z - boss.arena.z).length() < boss.arena_r + 30.0: d.l = Geo.boss_level(boss.type); d.b = boss.type
	count("down", d)

func count_play() -> void: _beat = 60.0; _begun = true; _say_play()
func _say_play() -> void:
	if _wait and not practice: return      # the host has yet to say what kind of run this is
	_begun = false
	count("play", {"m": "practice" if practice else ("solo" if not Net.online else ("host" if Net.is_host else "join")), "old": not worlds.saves().is_empty()})

var _tab_t := 1.0; var _told_tab := ""
func _tabs(dt: float) -> void:
	## Every tab keeps all saves in memory and writes them over the others', so only the newest one may write.
	_tab_t -= dt
	if _tab_t > 0.0 or Worlds.stale: return
	_tab_t = 0.5; var ago := float(JavaScriptBridge.eval("window.PAWA_OLD?Date.now()-window.PAWA_OLD:-1", true)); if ago < 0.0: return
	if ago < 1500.0: save()      # the new tab has not read them yet
	Worlds.stale = true; var t := Loc.t("The game is open in another tab, so this one no longer saves. Reload to go on here.")
	if playing: toast(t, Color("ff8a9a"), "door")
	else: ui.say(t, true); _told_tab = t

func _process(dt: float) -> void:
	if OS.has_feature("web"): _tabs(dt)
	if not playing or player == null: return
	if ended: _return(dt)
	var h := bosses_down.keys().hash(); if h != _risen: _risen = h; rise()      # a save, another world, or somebody else's
	stats.time += dt; _beat -= dt; fog.step(dt); last_stand(dt); Story.step(dt)
	if _begun: _say_play()
	if _beat <= 0.0: _beat = 60.0; count("beat", {"m": "practice" if practice else ("coop" if Net.online else "solo")})
	if practice: _measure(dt); player.god = immortal
	for f in marks.keys():
		marks[f].t -= dt
		if marks[f].t <= 0.0: marks.erase(f)
	Comm.tick(dt)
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
		if _sync_t <= 0.0: _sync_t = 2.0; _sync_n += 1; Net.send_all("wsync", [_pulse(_sync_n % 5 == 0)])
	_score_t -= dt
	if _score_t <= 0.0 and Net.online:      # shown on the name card
		_score_t = 1.0; var s := _my_score()
		if s != _score: _score = s; Net.send_all("score", s)

func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_CLOSE_REQUEST and playing: save()
