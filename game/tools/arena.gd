extends Node
## For people, not for the bot: puts you in front of a boss, ready to press F, so that nobody has to play up to it to try a fight.
##   ./gd.sh -- --play=arena [--boss=hermit] [--level=4] [--secs=30] [--lang=zh]
## Without --boss you choose from a list. In the game F1 brings the list back and F2 starts the same fight over. When you go down you wake up in front of it again.
## You have 10,000 HP, 999 of every drink and a machine gun that would empty the health bar of this very boss in --secs seconds if every shot hit.
## Regions that trade places on random maps can be fought at every level they can get there. It has worlds of its own and never touches yours.
##   node tools/play.js --play=arena --jobs=6 hoa,hermit,claude oldgrowth,headhunter gridlock,innerpeace meltdown,abszero burnrate,bluescreen algorithm,terms,legacy,deepfake
## plays them without a window, each at the lowest and the highest level it can have, and sees whether all of this is so.
const HP := 10000.0
const DRINKS := 999
const AWAY := 30.0             # metres from the sign that calls the boss, inside every arena
const GUN := "nail"
const RATE := 0.08             # seconds from one shot to the next
var id := ""; var level := 0; var secs := 30.0
var home: Array = Geo.LEVEL.duplicate()      # the levels of the classic map
var layer := CanvasLayer.new(); var rows := VBoxContainer.new(); var fallen := false; var busy := false

func arg(k: String, d := "") -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % k): return a.get_slice("=", 1)
	return d

static func all() -> Array: return (Geo.ARENAS + Geo.HIDDEN + [Geo.DAIS]).map(func(a): return a.boss)

func levels(b: String) -> Array:
	## Where this boss can turn up, counted from 0. The first region, the city and the hidden places never move, see Geo.shuffle.
	var at: int = Geo.arena(b).b; var l: int = home[at]
	if at >= Geo.MAIN or l == 0 or l == Geo.MAIN - 1: return [l]
	return range(1, Geo.MAIN - 1).filter(func(q): return at != Geo.B.ISLAND or q % 2 == 1)      # and the beach is always at sea, see Geo.beach_at_sea

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; secs = maxf(float(arg("secs", "30")), 1.0)
	Game.me_file = "user://arena_me.json"; Game.world = ""; Game.worlds.open("user://arena/")
	Game.reset_profile(); get_parent().ui.set_lang(arg("lang", Game.settings.lang if Game.settings.lang != "" else OS.get_locale_language())); _list()
	if arg("scene") != "": _check.call_deferred(arg("scene").split(",")); return
	id = arg("boss"); if id != "" and not id in all(): print("ARENA there is no boss called %s. There are: %s" % [id, ", ".join(all())]); id = ""
	if id == "": _choose(); return
	level = home[Geo.arena(id).b]; var want := int(arg("level", str(level + 1))) - 1
	if want in levels(id): level = want
	else: print("ARENA %s is never at level %d, only at %s" % [id, want + 1, ", ".join(levels(id).map(func(q): return str(q + 1)))]); _choose(); return
	fight()

# ------------------------------------------------------------------ the list
func _list() -> void:
	layer.layer = 90; layer.visible = false; add_child(layer)
	var back := ColorRect.new(); back.color = Color(Kit.INK, 0.93); back.set_anchors_preset(Control.PRESET_FULL_RECT); layer.add_child(back)
	var mid := CenterContainer.new(); mid.set_anchors_preset(Control.PRESET_FULL_RECT); layer.add_child(mid); rows.add_theme_constant_override("separation", 16); mid.add_child(rows)

func _choose() -> void:
	if id == "": id = all()[0]; level = home[Geo.arena(id).b]
	layer.visible = true; _fill()

func _label(t: String, size: int, col: Color) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_override("font", Kit.font("bold")); l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", col); return l

func _button(t: String, on: bool, wide: float, f: Callable) -> Button:
	var b := Button.new(); b.text = t; b.custom_minimum_size = Vector2(wide, 48); b.focus_mode = Control.FOCUS_NONE; b.add_theme_font_override("font", Kit.font("bold")); b.add_theme_font_size_override("font_size", 18)
	for k in ["normal", "hover", "pressed"]:
		var s := StyleBoxFlat.new(); s.bg_color = Kit.SUN if on else (Color(1, 1, 1, 0.2) if k == "hover" else Color(1, 1, 1, 0.09)); s.set_corner_radius_all(8); b.add_theme_stylebox_override(k, s)
	for k in ["font_color", "font_hover_color", "font_pressed_color"]: b.add_theme_color_override(k, Kit.INK if on else Color.WHITE)
	b.pressed.connect(f); return b

func _fill() -> void:
	for c in rows.get_children(): rows.remove_child(c); c.queue_free()
	rows.add_child(_label("Boss", 26, Kit.SUN)); var grid := GridContainer.new(); grid.columns = 3; for k in ["h_separation", "v_separation"]: grid.add_theme_constant_override(k, 10)
	rows.add_child(grid)
	for b in all(): grid.add_child(_button(Loc.t(Geo.BOSS_NAME[b]), b == id, 340, func(): id = b; level = home[Geo.arena(b).b]; _fill()))
	rows.add_child(_label("Level", 26, Kit.SUN)); var line := HBoxContainer.new(); line.add_theme_constant_override("separation", 10); rows.add_child(line); var can := levels(id)
	for l in can: line.add_child(_button(str(l + 1), l == level, 64, func(): level = l; _fill()))
	var at: int = home[Geo.arena(id).b]; rows.add_child(_label("Level %d on the classic map. The others are where random maps can put it." % (at + 1) if can.size() > 1 else "Always at this level.", 16, Kit.DIM))
	rows.add_child(_button("Go there  (Enter)", true, 340, fight)); rows.add_child(_label("In the game: F1 for this list, F2 to start the fight over.", 16, Kit.DIM))

func _input(e: InputEvent) -> void:
	if busy or not e is InputEventKey or not e.pressed or e.echo: return
	if layer.visible:
		if e.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]: fight()
	elif e.physical_keycode == KEY_F1: get_parent().to_title(); _choose()
	elif e.physical_keycode == KEY_F2: fight()
	else: return
	get_viewport().set_input_as_handled()      # the title behind the list hears nothing

# ------------------------------------------------------------------ going there
func fight() -> void:
	if busy: return
	busy = true; layer.visible = false; var m := get_parent()
	if Game.playing: m.to_title()
	for i in 3: await get_tree().process_frame      # the terrace has to notice that the last world is gone
	for w in Game.worlds.all.keys(): Game.worlds.erase(w)
	var at: int = Geo.arena(id).b; Geo.LEVEL = home.duplicate(); var other := Geo.LEVEL.find(level)      # on a random map two regions trade places. Here only their levels do
	if level != home[at]: Geo.LEVEL[other] = home[at]; Geo.LEVEL[at] = level
	Game.world = ""; Game.new_game(0); Game.run.merge({"cheat": true, "lives": true, "ok": false}, true)      # it counts for nothing, and going down does not end it
	Sfx.start_music(); await m.start("solo", "");      # the button on the title does this otherwise
	Enemies.I.paused = true; Weather.I.change(at, "clear", 3600.0)
	if Game.boss_locked(id): for a in Geo.ARENAS: if a.boss != id: Game.bosses_down[a.boss] = true
	if id == Geo.DAIS.boss: for b in Terrace.KEYS: Game.bosses_down[b] = true
	if id == Geo.DAIS.boss: Terrace.I.raise(true)
	_arm(); _stand(); fallen = false; busy = false
	Game.toast("%s, level %d" % [Loc.t(Geo.BOSS_NAME[id]), level + 1], Kit.SUN, "skull", "F1: another boss. F2: the same one again.")
	print("ARENA %s at level %d: %d health. The gun does %d a second" % [id, level + 1, health(), Game.powers[0].sustained().dmg])

func health() -> float: return Boss.health(id) * Asc.hp(true)

func _arm() -> void:
	Game.hearts = (HP - 100.0) / 25.0; for k in Game.drinks: Game.drinks[k] = DRINKS
	var pot := Mods.starter_potential(Mods.LATENT).duplicate(); pot.merge({"cap": 10, "mana": 100000, "regen": 100000, "delay": RATE, "rech": 0.0, "spread": 0.0}, true)
	Game.powers[0] = Power.new(pot, [GUN]); Game.powers[1] = Power.classic(true); Game.own = {}
	var gun := Mods.get_mod(GUN); var left: float = health() / secs * RATE / (1.0 + gun.cr) - gun.d; var into := []      # what every shot is short of. It is built into the bullet, where it costs no time
	for q in ["dmg3", "dmg2", "dmg"]: var d: float = Mods.get_mod(q).m.dmg; while left > d * 0.5 if q == "dmg" else left >= d: into.append(q); left -= d
	if not into.is_empty(): Game.own[GUN] = into
	Game._regrow(); Game.recompute(); Game.player.hp = Game.player.max_hp; Game.touch(); Game.changed.emit()

func _stand() -> void:
	## Looking at the sign from the south, like in the practice room.
	var p := World.I.stand(Geo.arena(id)); if Geo.where(p) > 0: Realms.I.ensure(Geo.where(p))
	var to := p + Vector3(0, 0, AWAY); to.y = World.I.height(to.x, to.z, to.y) + 0.4; var P := Game.player
	P.teleport(to); P.velocity = Vector3.ZERO; P.yaw = 0.0; P.pitch = 0.0; World.I.cam_pos = P.global_position; World.I.stream_props(P.global_position)

func _process(_dt: float) -> void:
	if busy or not Game.playing: return
	var d := Game.player.down; if fallen and not d: _stand()      # and not at the nearest station
	fallen = d

# ------------------------------------------------------------------ does it work for all of them?
var fails := 0
func _say(what: String, ok: bool) -> void: print("  %s %s" % ["ok  " if ok else "FAIL", what]); fails += int(not ok)
func _wait(s: float) -> void: await get_tree().create_timer(s, true, true).timeout

func _check(who: PackedStringArray) -> void:
	get_parent().ui.allow_pointer_capture = false; _say("they exist", Array(who).all(func(b): return b in all()))
	for b in all().filter(func(q): return q in who):
		var can := levels(b)
		for l in ([can[0], can[-1]] if can.size() > 1 else can):
			id = b; level = l; await fight(); var P := Game.player; P.bot = {"x": 1}; await _wait(0.8); var n := "%s at level %d" % [b, l + 1]; var sign := World.I.stand(Geo.arena(b))
			_say("%s: you stand in front of it, and it is not there yet" % n, Game.boss == null and P.global_position.distance_to(sign) > 15.0 and P.global_position.distance_to(sign) < 45.0 and Geo.together(P.global_position, sign))
			_say("%s: %d HP, %d drinks" % [n, P.hp, Game.drinks.values().min()], P.max_hp == HP and P.hp > HP * 0.98 and Game.drinks.values().all(func(q): return q == DRINKS))
			var does: float = Game.powers[0].sustained().dmg * secs / health(); _say("%s: the gun is made for it (%.2f)" % [n, does], does > 0.85 and does < 1.2)
			P.teleport(sign + Vector3(0, 0.4, 3)); P.velocity = Vector3.ZERO; await _wait(0.4); Game.poi.use(); await _wait(0.3); var x := Game.boss
			_say("%s: the sign calls it" % n, x != null and x.type == b); if x == null: continue
			_say("%s: with the health of that level (%d)" % [n, x.maxhp], absf(x.maxhp - health()) < 1.0 and Geo.boss_level(b) == l)
			_stand(); Engine.time_scale = 4.0; Engine.physics_ticks_per_second = 240; var t0 := -1.0; var loud := -200.0; var bus := AudioServer.get_bus_index("Music")
			while is_instance_valid(x) and x.phase == 1 and x.bt < 120.0:
				var d := (x.center() - P.cam.global_position).normalized(); P.yaw = atan2(-d.x, -d.z); P.pitch = asin(clampf(d.y, -1.0, 1.0)); P.hp = P.max_hp; P.bot = {"fire0": true}; if t0 < 0.0 and x.hp < x.maxhp: t0 = x.bt
				loud = maxf(loud, AudioServer.get_bus_peak_volume_left_db(bus, 0)); await get_tree().process_frame
			Engine.time_scale = 1.0; Engine.physics_ticks_per_second = 60
			_say("%s: the gun gets it to its second phase (%.0f s)" % [n, x.bt - t0 if is_instance_valid(x) else -1.0], is_instance_valid(x) and x.phase > 1)
			_say("%s: with its music (%.0f dB)" % [n, loud], loud > -40.0 and (Sfx.her_on if b == Geo.DAIS.boss else Sfx.foe_id == b and Sfx.foe_gain > 0.9 and Sfx.foe[0].playing and Sfx.foe[1].playing))
	id = who[0]; level = levels(id)[0]; await fight(); Game.player.bot = {"x": 1}; await _wait(0.5); Game.player.global_position += Vector3(0, 0, 60); Game.player.hurt_by = ""; Game.player._die(); await _wait(0.3); _say("down", Game.player.down); await _wait(6.0)
	_say("and back in front of it, with all of your HP", not Game.player.down and Game.player.global_position.distance_to(World.I.stand(Geo.arena(id))) < 45.0 and Game.player.hp == HP)
	get_tree().paused = true; Sfx.set_process(false); Sfx.lib.clear(); for p in Sfx.get_children(): if p.has_method("stop"): p.stop()
	await _wait(0.4); print("BOT DONE scene=%s fails=%d" % [arg("scene"), fails]); get_tree().quit(mini(fails, 100))
