extends Node
## For people, not for the bot: drops you at any of the endless waves with a build somebody could have there, so nobody has to play for hours to find out how it feels.
##   ./gd.sh -- --play=try --wave=80 [--build=3] [--lang=zh] [--name=someone]
## Everything is real from there on: monsters, bosses, choices, coins, shops. It has its own worlds and never touches yours.
## What you choose and what kills you ends up in user://try-<name>.json. python3 tools/diary.py reads it.
const PERKS := ["crit", "vits", "thick", "dash", "cardio", "legday", "bogo", "commis"]
var out := "user://try-me.json"; var t := 0.0

func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % k): return a.get_slice("=", 1)
	return d

func _ready() -> void:
	var w := maxi(int(arg("wave", "50")), 1); var f := Floors.strength(Floors.level(w)); var l := Array(FileAccess.get_file_as_string("res://tools/try_builds.txt").split("\n", false)).map(func(s): return JSON.parse_string(s)); out = "user://try-%s.json" % arg("name", "me").validate_filename()
	var fits := l.filter(func(q): return q.f <= f); var most: float = fits.reduce(func(n, q): return maxf(n, q.f), 1.0); fits = fits.filter(func(q): return q.f == most); var q: Dictionary = fits[posmod(int(arg("build", str(randi() % 100))), fits.size())]
	Game.me_file = "user://try_me.json"; Game.world = ""; Game.worlds.open("user://try/"); for id in Game.worlds.all.keys(): Game.worlds.erase(id)
	Game.reset_profile(); get_parent().ui.set_lang(arg("lang", Game.settings.lang if Game.settings.lang != "" else OS.get_locale_language()))
	Game.new_game(Asc.TOP, ""); get_parent().start("solo", ""); await get_tree().create_timer(0.5).timeout
	var rng := RandomNumberGenerator.new(); rng.randomize()
	Game.hearts = int(q.hearts); Game.perks = PERKS.duplicate(); Game.drinks = {"cola": 5, "brew": 3, "rage": 2, "soup": 2}
	for i in 2: Game.powers[i] = Power.new(Game._fix_pot(q.ps[i][0]), q.ps[i][1])
	for id in q.ups: Game.ups[id] = int(q.ups[id])
	Game.own = q.own.duplicate(true)
	Game.top = w - 1; Waves.I.forget(); Floors.put(Floors.deal(Game.room_world(), w)); Waves.I.start(); Game.owed = 0
	Game.gold = int(400 * Floors.more(f)); for i in 30: Game.add_mod(Floors.pick(rng, 2.0 + minf(f, 10.0) * 0.6), 1, true)
	for id in Game.inv: Game.ups[id] = maxi(Game.ups.get(id, 0), f - 1)
	Game._regrow(); Game.recompute(); Game.player.hp = Game.player.max_hp; Game.diary = []; Game.jot("start", [q.skill, w]); Game.touch(); Game.save(); Game.changed.emit()
	print("TRY wave %d with %s. What happens is written to %s" % [w, q.skill, ProjectSettings.globalize_path(out)])

func _process(dt: float) -> void:
	t += dt; if t > 10.0: t = 0.0; _write()
func _notification(what: int) -> void: if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE: _write()
func _write() -> void:
	if Game.diary.is_empty(): return
	var f := FileAccess.open(out, FileAccess.WRITE); if f: f.store_string(JSON.stringify({"diary": Game.diary + [[int(Game.stats.time), Floors.wave, "end", int(Game.stats.kills), int(Game.stats.deaths), Game.gold]]}))
