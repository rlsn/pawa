class_name Ui
extends CanvasLayer
## Screen flow: loading, title, HUD, editor, map, pause, perks, victory. Owns mouse capture and language.

var hud: Hud; var build: BuildUi; var map: MapUi; var menu: MenuUi; var over: OverUi; var loading: LoadUi
var want_lock := false; var lock_t := 0.0
var on_start: Callable            # (mode, code)
var on_quit: Callable
var on_color := func(): pass
var had_lock := false             # pointer lock has worked at least once
var soft := false                 # lock unavailable (some embeds): look with the bare cursor
var _names := false

func _ready() -> void:
	layer = 5; Game.ui = self; process_mode = Node.PROCESS_MODE_ALWAYS
	if Game.settings.lang == "": Game.settings.lang = Loc.detect()
	Loc.set_lang(Game.settings.lang)
	hud = Hud.new(); add_child(hud); build = BuildUi.new(); add_child(build); map = MapUi.new(); add_child(map)
	menu = MenuUi.new(); menu.ui = self; add_child(menu); over = OverUi.new(); over.done = _done; add_child(over); loading = LoadUi.new(); add_child(loading)
	get_window().size_changed.connect(rescale); rescale()
	Game.perk_offer.connect(show_perks); Game.victory.connect(show_victory)
	Net.lost.connect(func(r):
		if Game.playing: Game.toast(Loc.t(r) + "  " + Loc.t("The world continues solo."), Kit.RED)
		else: say(Loc.t(r), true))
	Net.peer_in.connect(func(id): if Loc.is_cjk(Game.name_of(id)): want_names())
	Net.joined.connect(func(): for p in Net.peers.values(): if Loc.is_cjk(p.name): want_names())

func say(t: String, bad := false) -> void: menu.status = t; menu.status_bad = bad

func rescale() -> void:
	## Keep small windows readable: below ~70% scale, trade space for size.
	var w := Vector2(get_window().size); var s := minf(w.x / 1536.0, w.y / 864.0)
	get_window().content_scale_factor = clampf(0.74 / maxf(s, 0.1), 1.0, 1.35) * [0.88, 1.0, 1.14][clampi(int(Game.settings.uisize), 0, 2)]

func set_lang(l: String) -> void:
	Game.settings.lang = l; Loc.set_lang(l); menu.relang(); Game.lang_changed.emit(); Game.save()
	if OS.has_feature("web"): JavaScriptBridge.eval("document.documentElement.lang='%s'" % {"en": "en", "zh": "zh-Hans", "ja": "ja"}[Loc.lang], true)

func want_names() -> void:
	## Player names can use any character, so a wide font is fetched the first time one shows up.
	if _names or not OS.has_feature("web"): return
	_names = true; var h := HTTPRequest.new(); add_child(h)
	h.request_completed.connect(func(res, code, _hd, body):
		h.queue_free()
		if res == HTTPRequest.RESULT_SUCCESS and code == 200: var f := FontFile.new(); f.data = body; Loc.names_font = f; Kit.reset_fonts(); menu.relang()
		else: _names = false)
	h.request(str(JavaScriptBridge.eval("new URL('names.woff2',location.href).href", true)))

# ------------------------------------------------------------------ flow
func progress(f: float, t: String) -> void:
	loading.goal = f; loading.note = Loc.t(t)
	await get_tree().process_frame
	await get_tree().process_frame

func show_title() -> void:
	loading.visible = false; close_all(false); Game.ui_open = true; want_lock = false; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; menu.status = ""; menu.open("title")
	if OS.has_feature("web"):
		var c = JavaScriptBridge.eval("new URLSearchParams(location.search).get('room')||''", true)
		if c: menu.code_in.text = str(c).to_upper().left(6); menu.side = "join"; say(Loc.f("You're invited to room {0}. Press Join.", [menu.code_in.text]))

func go(mode: String, code: String) -> void:
	if mode == "join" and code.strip_edges().length() < 3: say(Loc.t("Type the room code first."), true); return
	var n: String = menu.name_in.text.strip_edges()
	Game.pname = n if n != "" else Loc.t(["Yuzu", "Biscuit", "Turnip", "Mango", "Pixel", "Noodle"][randi() % 6])
	Game.settings.name = n; say(Loc.t("Connecting...") if mode != "solo" else "")
	Sfx.start_music(); on_start.call(mode, code.strip_edges())

func enter_play() -> void: menu.close(); loading.visible = false; close_all()

func apply_quality(q: int) -> void:
	Game.settings.quality = q; World.I.set_quality(q); Fx.I.detail = [0.4, 0.75, 1.0][q]
	get_viewport().scaling_3d_scale = [0.67, 0.85, 1.0][q]; get_viewport().msaa_3d = Viewport.MSAA_2X if q == 2 else Viewport.MSAA_DISABLED

func copy_invite() -> void:
	var u := Net.room
	if OS.has_feature("web"): u = str(JavaScriptBridge.eval("location.origin+location.pathname", true)) + "?room=" + Net.room
	DisplayServer.clipboard_set(u); menu.status = Loc.f("Copied: {0}", [u]); menu.status_bad = false

func open_pause() -> void: close_all(false); menu.status = ""; menu.open("pause"); Game.ui_open = true; _unlock()

# ------------------------------------------------------------------ panels and mouse
func looking() -> bool: return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or (soft and want_lock)
func _unlock() -> void: want_lock = false; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
func in_title() -> bool: return menu.visible and menu.mode == "title"

func close_all(relock := true) -> void:
	build.close(); map.close()
	if menu.mode == "pause": menu.close()
	if over.visible: return
	Game.ui_open = in_title()
	if relock and not Game.ui_open: want_lock = true; lock_t = 0.6; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; Game.save()

func open_build(calm := false) -> void: close_all(false); build.open(calm and not Net.online); Game.ui_open = true; _unlock(); Sfx.play("ui", -8.0); Game.did("build")
func open_map(travel: bool) -> void: close_all(false); map.open(travel); Game.ui_open = true; _unlock(); Sfx.play("ui", -8.0)

func _input(e: InputEvent) -> void:
	if not Game.playing or over.visible: return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_E, KEY_TAB:
				if build.visible: close_all()
				else: open_build()
				get_viewport().set_input_as_handled()
			KEY_M:
				if map.visible: close_all()
				else: open_map(false)
				get_viewport().set_input_as_handled()
			KEY_ESCAPE:
				if Game.ui_open: close_all()
				else: open_pause()
				get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and e.pressed and not Game.ui_open and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		want_lock = true; lock_t = 0.6; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _process(dt: float) -> void:
	# browsers release the pointer on Esc without telling the game
	lock_t -= dt
	get_tree().paused = Game.playing and Game.ui_open and not Net.online and not (build.visible and not build.calm)     # solo menus stop time; a shared world cannot, and the editor only does from the pause menu
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: had_lock = true; soft = false
	if Game.playing and want_lock and not had_lock and lock_t <= 0.0 and not soft: soft = true; Game.toast(Loc.t("This page blocks mouse capture. Push the cursor to the edges to turn."), Kit.SUN)
	if Game.playing and want_lock and not Game.ui_open and lock_t <= 0.0 and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not soft and Game.player.bot.is_empty(): open_pause()

# ------------------------------------------------------------------ overlays
func _done() -> void: over.visible = false; close_all()

func show_perks(ch: Array) -> void:
	if not Game.playing: return
	close_all(false); Game.ui_open = true; _unlock(); Game.player.iframe = 12.0; over.perks(ch)

func show_victory() -> void:
	if over.visible: get_tree().create_timer(1.0).timeout.connect(show_victory); return      # let them finish choosing a perk
	close_all(false); Game.ui_open = true; _unlock(); over.victory(); Sfx.play("victory", 2.0)
