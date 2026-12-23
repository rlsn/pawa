class_name Ui
extends CanvasLayer
## Screen flow: loading, title, HUD, editor, map, pause, perks, victory. Owns mouse capture.

var hud: Hud; var build: BuildUi; var map: MapUi
var title: Control; var pause: Control; var over: Control; var loading: Control
var status: Label; var code_in: LineEdit; var name_in: LineEdit; var swatches: HBoxContainer
var load_label: Label; var load_bar: ProgressBar
var want_lock := false; var lock_t := 0.0
var on_start: Callable          # (mode, code)
var on_quit: Callable
var room_label: Label
var reset_armed := false
var had_lock := false             # pointer lock has worked at least once
var soft := false                 # lock unavailable (some embeds): look with the bare cursor

func _ready() -> void:
	layer = 5; Game.ui = self; process_mode = Node.PROCESS_MODE_ALWAYS
	hud = Hud.new(); add_child(hud); build = BuildUi.new(); add_child(build); map = MapUi.new(); add_child(map)
	_loading(); _title(); _pause()
	over = _full(); over.visible = false; add_child(over)
	Game.perk_offer.connect(show_perks); Game.victory.connect(show_victory)
	Net.lost.connect(func(r):
		if Game.playing: Game.toast(r + ". The world continues solo.", Color("ff9a9a"))
		else: status.text = r)

func _full() -> Control:
	var c := Control.new(); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_STOP; return c

func _shade(c: Control, a: float) -> void:
	var r := ColorRect.new(); r.color = Color(0.04, 0.03, 0.09, a); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(r)

func _lab(t: String, size := 18, col := Color.WHITE, kind := "body") -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_override("font", Kit.font(kind)); l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", col); l.add_theme_color_override("font_outline_color", Kit.INK); l.add_theme_constant_override("outline_size", 6); return l

func _vb(par: Control, sep := 10) -> VBoxContainer:
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", sep); par.add_child(v); return v

# ------------------------------------------------------------------ loading and title
func _loading() -> void:
	loading = _full(); _shade(loading, 1.0); add_child(loading)
	var v := _vb(loading, 14); v.set_anchors_and_offsets_preset(Control.PRESET_CENTER); v.grow_horizontal = Control.GROW_DIRECTION_BOTH; v.grow_vertical = Control.GROW_DIRECTION_BOTH; v.custom_minimum_size.x = 460
	var t := _lab("PAWA", 120, Kit.SUN, "head"); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(t)
	load_bar = ProgressBar.new(); load_bar.show_percentage = false; load_bar.custom_minimum_size.y = 10; load_bar.max_value = 1.0
	var bg := StyleBoxFlat.new(); bg.bg_color = Color(1, 1, 1, 0.12); var fg := StyleBoxFlat.new(); fg.bg_color = Kit.HOT; load_bar.add_theme_stylebox_override("background", bg); load_bar.add_theme_stylebox_override("fill", fg); v.add_child(load_bar)
	load_label = _lab("Waking up", 18, Kit.DIM); load_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(load_label)

func progress(f: float, t: String) -> void:
	load_bar.value = f; load_label.text = t
	await get_tree().process_frame
	await get_tree().process_frame

func _title() -> void:
	title = _full(); title.visible = false; add_child(title)
	var side := ColorRect.new(); side.color = Color(0.04, 0.03, 0.09, 0.72); side.anchor_bottom = 1; side.offset_right = 610; side.mouse_filter = Control.MOUSE_FILTER_IGNORE; title.add_child(side)
	var stripe := ColorRect.new(); stripe.color = Kit.HOT; stripe.anchor_bottom = 1; stripe.offset_left = 610; stripe.offset_right = 616; title.add_child(stripe)
	var v := _vb(title, 12); v.position = Vector2(64, 70); v.custom_minimum_size.x = 480
	v.add_child(_lab("PAWA", 150, Kit.SUN, "head")); 
	var s := _lab("Everyone woke up with powers.\nBuild yours out of whatever falls off them.", 21, Color(1, 1, 1, 0.9)); v.add_child(s)
	v.add_child(HSeparator.new())
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 14); v.add_child(row)
	name_in = Kit.edit("Your name", Game.settings.name, 14); name_in.custom_minimum_size.x = 210; row.add_child(name_in)
	swatches = HBoxContainer.new(); swatches.add_theme_constant_override("separation", 5); row.add_child(swatches)
	for i in 8:
		var b := Button.new(); b.custom_minimum_size = Vector2(26, 26); b.focus_mode = Control.FOCUS_NONE; b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; b.pressed.connect(func(): Game.color = i; _swatch()); swatches.add_child(b)
	_swatch()
	var solo := Kit.button("PLAY SOLO"); solo.pressed.connect(func(): _go("solo", "")); v.add_child(solo)
	var hostb := Kit.button("HOST CO-OP ROOM", Color("7a5cff")); hostb.pressed.connect(func(): _go("host", "")); v.add_child(hostb)
	var jr := HBoxContainer.new(); jr.add_theme_constant_override("separation", 12); v.add_child(jr)
	code_in = Kit.edit("Room code", "", 6); code_in.custom_minimum_size.x = 170; jr.add_child(code_in); code_in.text_changed.connect(func(t): var c := code_in.caret_column; code_in.text = t.to_upper(); code_in.caret_column = c); code_in.text_submitted.connect(func(_t): _go("join", code_in.text))
	var jb := Kit.button("JOIN FRIENDS", Color("2ea8c8")); jb.size_flags_horizontal = Control.SIZE_EXPAND_FILL; jb.pressed.connect(func(): _go("join", code_in.text)); jr.add_child(jb)
	var r2 := HBoxContainer.new(); r2.add_theme_constant_override("separation", 12); v.add_child(r2)
	var st := Kit.button("SETTINGS", Color("5a5f7a")); st.pressed.connect(func(): open_pause()); r2.add_child(st)
	var rs := Kit.button("RESET PROGRESS", Color("5a5f7a")); r2.add_child(rs)
	rs.pressed.connect(func():
		if not reset_armed: reset_armed = true; rs.text = "SURE? CLICK AGAIN"
		else: Game.reset_profile(); Game.save(); reset_armed = false; rs.text = "PROGRESS RESET")
	status = _lab("", 17, Color("ffb0b0")); status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; status.custom_minimum_size.x = 480; v.add_child(status)
	var how := _lab("WASD + SPACE to move   SHIFT dash and sprint\nLEFT / RIGHT CLICK fire   E build   F interact   M map\n\nSix world bosses. No refunds.", 16, Kit.DIM); how.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); how.position = Vector2(64, -130); how.anchor_top = 1; how.anchor_bottom = 1; how.offset_top = -120; how.offset_left = 64; title.add_child(how)
	if OS.has_feature("web"):
		var c = JavaScriptBridge.eval("new URLSearchParams(location.search).get('room')||''", true)
		if c: code_in.text = str(c).to_upper().left(6); status.text = "You were invited to room %s. Press JOIN FRIENDS." % code_in.text

func _swatch() -> void:
	for i in swatches.get_child_count():
		var q := StyleBoxFlat.new(); q.bg_color = Game.HERO_COLORS[i]; q.set_corner_radius_all(13); q.set_border_width_all(3 if i == Game.color else 0); q.border_color = Color.WHITE
		for s in ["normal", "hover", "pressed"]: swatches.get_child(i).add_theme_stylebox_override(s, q)

func _go(mode: String, code: String) -> void:
	if mode == "join" and code.strip_edges().length() < 3: status.text = "Type the room code your friend sees under their radar."; return
	Game.pname = name_in.text.strip_edges() if name_in.text.strip_edges() != "" else ["Yuzu", "Biscuit", "Turnip", "Mango", "Pixel", "Noodle"][randi() % 6]
	Game.settings.name = name_in.text.strip_edges(); status.text = "Connecting..." if mode != "solo" else ""
	Sfx.start_music()
	on_start.call(mode, code)

func show_title() -> void:
	loading.visible = false; title.visible = true; close_all(false); Game.ui_open = true; want_lock = false; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func enter_play() -> void:
	title.visible = false; loading.visible = false; close_all()

# ------------------------------------------------------------------ pause and settings
func _pause() -> void:
	pause = _full(); pause.visible = false; add_child(pause); _shade(pause, 0.82)
	var v := _vb(pause, 12); v.set_anchors_and_offsets_preset(Control.PRESET_CENTER); v.grow_horizontal = Control.GROW_DIRECTION_BOTH; v.grow_vertical = Control.GROW_DIRECTION_BOTH; v.custom_minimum_size.x = 520
	v.add_child(_lab("PAUSED", 56, Color.WHITE, "head"))
	room_label = _lab("", 18, Kit.SUN); v.add_child(room_label)
	var res := Kit.button("RESUME"); res.pressed.connect(func(): close_all()); v.add_child(res)
	var inv := Kit.button("COPY INVITE LINK", Color("7a5cff")); inv.pressed.connect(_copy); v.add_child(inv); inv.set_meta("online", true)
	for d in [["Mouse sensitivity", "sens", 0.2, 3.0], ["Master volume", "vol", 0.0, 1.0], ["Music", "music", 0.0, 1.0], ["Field of view", "fov", 60.0, 100.0], ["Screen shake", "shake", 0.0, 1.0]]:
		var h := HBoxContainer.new(); v.add_child(h); var l := _lab(d[0], 17); l.custom_minimum_size.x = 210; h.add_child(l)
		var s := HSlider.new(); s.min_value = d[2]; s.max_value = d[3]; s.step = (d[3] - d[2]) / 50.0; s.value = Game.settings[d[1]]; s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.size_flags_vertical = Control.SIZE_SHRINK_CENTER; s.focus_mode = Control.FOCUS_NONE; h.add_child(s)
		s.value_changed.connect(func(x): Game.settings[d[1]] = x; if d[1] == "vol": Sfx.apply_volume())
	var qh := HBoxContainer.new(); qh.add_theme_constant_override("separation", 8); v.add_child(qh); var ql := _lab("Graphics", 17); ql.custom_minimum_size.x = 202; qh.add_child(ql)
	for i in 3: var b := Kit.button(["LOW", "MEDIUM", "HIGH"][i], Color("2ea8c8")); b.add_theme_font_size_override("font_size", 15); b.pressed.connect(func(): apply_quality(i)); qh.add_child(b)
	var ih := CheckBox.new(); ih.text = "Invert vertical look"; ih.button_pressed = Game.settings.invert; ih.focus_mode = Control.FOCUS_NONE; ih.toggled.connect(func(x): Game.settings.invert = x); v.add_child(ih)
	var lh := HBoxContainer.new(); lh.add_theme_constant_override("separation", 12); v.add_child(lh)
	var un := Kit.button("UNSTUCK", Color("5a5f7a")); un.pressed.connect(func(): if Game.playing: close_all(); Game.player.respawn()); lh.add_child(un)
	var q := Kit.button("SAVE AND QUIT TO TITLE", Color("8a3a4a")); q.pressed.connect(func(): if Game.playing: on_quit.call() else: close_all(false)); lh.add_child(q)

func apply_quality(q: int) -> void:
	Game.settings.quality = q; World.I.set_quality(q); Fx.I.detail = [0.4, 0.75, 1.0][q]
	get_viewport().scaling_3d_scale = [0.67, 0.85, 1.0][q]; get_viewport().msaa_3d = Viewport.MSAA_2X if q == 2 else Viewport.MSAA_DISABLED

func _copy() -> void:
	var u := Net.room
	if OS.has_feature("web"): u = str(JavaScriptBridge.eval("location.origin+location.pathname", true)) + "?room=" + Net.room
	DisplayServer.clipboard_set(u); Game.toast("Invite copied: " + u, Kit.SUN)

func open_pause() -> void:
	close_all(false); pause.visible = true; Game.ui_open = true
	room_label.text = "Room code  %s" % Net.room if Net.online else ("Solo world" if Game.playing else "Settings")
	for c in pause.get_child(1).get_children(): if c.has_meta("online"): c.visible = Net.online
	_unlock()

# ------------------------------------------------------------------ panels and mouse
func looking() -> bool: return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or (soft and want_lock)
func _unlock() -> void: want_lock = false; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func close_all(relock := true) -> void:
	build.close(); map.close(); pause.visible = false
	if over.visible: return
	Game.ui_open = title.visible
	if relock and not title.visible: want_lock = true; lock_t = 0.6; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; Game.save()

func open_build() -> void: close_all(false); build.open(); Game.ui_open = true; _unlock(); Sfx.play("ui", -8.0)
func open_map(travel: bool) -> void: close_all(false); map.open(travel); Game.ui_open = true; _unlock(); Sfx.play("ui", -8.0)

func _input(e: InputEvent) -> void:
	if not Game.playing or over.visible: return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_E, KEY_TAB:
				if build.visible: close_all()
				elif not pause.visible: open_build()
				get_viewport().set_input_as_handled()
			KEY_M:
				if map.visible: close_all()
				elif not pause.visible: open_map(false)
			KEY_ESCAPE:
				if Game.ui_open: close_all()
				else: open_pause()
				get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and e.pressed and not Game.ui_open and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		want_lock = true; lock_t = 0.6; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _process(dt: float) -> void:
	# browsers release the pointer on Esc without telling the game
	lock_t -= dt
	get_tree().paused = Game.playing and Game.ui_open and not Net.online     # solo menus stop time; a shared world cannot
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: had_lock = true; soft = false
	if Game.playing and want_lock and not had_lock and lock_t <= 0.0 and not soft: soft = true; Game.toast("This page blocks mouse capture. Push the cursor to the edges to turn.", Kit.SUN)
	if Game.playing and want_lock and not Game.ui_open and lock_t <= 0.0 and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not soft and Game.player.bot.is_empty(): open_pause()

# ------------------------------------------------------------------ overlays
func _overlay(head: String, sub: String, col: Color) -> VBoxContainer:
	close_all(false); for c in over.get_children(): c.queue_free()
	over.visible = true; Game.ui_open = true; _unlock(); _shade(over, 0.80)
	var v := _vb(over, 16); v.set_anchors_and_offsets_preset(Control.PRESET_CENTER); v.grow_horizontal = Control.GROW_DIRECTION_BOTH; v.grow_vertical = Control.GROW_DIRECTION_BOTH
	var h := _lab(head, 64, col, "head"); h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(h); var s := _lab(sub, 20, Color(1, 1, 1, 0.85)); s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(s)
	return v

func _done() -> void: over.visible = false; close_all()

func show_perks(ch: Array) -> void:
	if not Game.playing: return
	var v := _overlay("CHOOSE A PERK", "Permanent. " + ("Your friends are still out there, so be quick." if Net.online else "Take your time."), Kit.SUN)
	Game.player.iframe = 12.0
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 20); h.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(h)
	for k in ch:
		var b := Kit.button("%s\n\n%s" % [Game.PERKS[k][0].to_upper(), Game.PERKS[k][1]], Color("7a5cff")); b.custom_minimum_size = Vector2(270, 190); b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.pressed.connect(func(): Game.add_perk(k); Game.player.iframe = 1.5; _done()); h.add_child(b)

func show_victory() -> void:
	if over.visible: get_tree().create_timer(1.0).timeout.connect(show_victory); return      # let them finish choosing a perk
	var s: Dictionary = Game.stats
	var v := _overlay("THE WORLD IS YOURS AGAIN", "All six world bosses are down. The Algorithm recommends: a nap.", Kit.SUN)
	var l := _lab("%d monsters defeated     %d deaths     %d min played     biggest hit %d" % [s.kills, s.deaths, int(s.time / 60.0), int(s.best)], 22, Color.WHITE, "bold"); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l)
	var b := Kit.button("KEEP PLAYING"); b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; b.pressed.connect(_done); v.add_child(b)
	Sfx.play("victory", 2.0)
