class_name Ui
extends CanvasLayer
## Screen flow: loading, title, HUD, editor, map, pause, perks, victory. Owns mouse capture and language.

var hud: Hud; var build: BuildUi; var map: MapUi; var menu: MenuUi; var over: OverUi; var loading: LoadUi; var museum: MuseumUi; var chat: ChatUi; var looks: LookUi; var ride: RideUi; var board: BoardUi; var wheel: EmoteUi
var album: AlbumUi
var allow_pointer_capture := true  # scripted previews opt out before entering play
var want_lock := false; var lock_t := 0.0
var on_start: Callable            # (mode, code)
var on_quit: Callable
var on_renew: Callable            # (world, level, ask): a new run in the same room
var on_color := func(): pass
var had_lock := false             # pointer lock has worked at least once
var soft := false                 # lock unavailable (some embeds): look with the bare cursor
var _names := {}                  # name fonts asked for
var _want := ""                   # what is waiting for them
var pad: Pad
var pointer: Control              # our own cursor, for panels opened while the mouse stays captured
var at := Vector2.ZERO            # where it is
var tries := 0
var asked := -1000               # when we last asked for the mouse
var full_t := -1.0                # waiting for the mouse before going full screen

func _ready() -> void:
	layer = 5; Game.ui = self; process_mode = Node.PROCESS_MODE_ALWAYS
	if Game.settings.lang == "": Game.settings.lang = Loc.detect()
	Loc.set_lang(Game.settings.lang); _tell_page()
	hud = Hud.new(); add_child(hud); add_child(Photo.new()); album = AlbumUi.new(); wheel = EmoteUi.new(); add_child(wheel); chat = ChatUi.new(); add_child(chat); build = BuildUi.new(); add_child(build); map = MapUi.new(); add_child(map)
	menu = MenuUi.new(); menu.ui = self; add_child(menu); over = OverUi.new(); over.done = _done; add_child(over); museum = MuseumUi.new(); add_child(museum); looks = LookUi.new(); add_child(looks); ride = RideUi.new(); add_child(ride); add_child(Board.new()); board = BoardUi.new(); add_child(board); add_child(album); loading = LoadUi.new(); add_child(loading)
	if OS.has_feature("web") and bool(JavaScriptBridge.eval("!!window.pawaBoot", true)): loading.visible = false      # the page shows its own bar until loaded()
	pointer = Control.new(); pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE; pointer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); pointer.draw.connect(_draw_pointer); add_child(pointer)
	pad = Pad.new(); add_child(pad)      # the last one, so that it hears of everything first
	get_window().size_changed.connect(rescale); rescale()
	if OS.has_feature("template") and Game.settings.full: full(true)      # a page needs a click first, and whoever works on the game wants a window
	Game.victory.connect(show_victory)
	Net.lost.connect(func(r):
		if not OS.has_feature("web") and r.begins_with("That room runs another version"): r = Loc.t("That room runs another version of the game. The latest one is at github.com/rlsn/pawa/releases")      # there is no page to reload
		if r.begins_with("Room does not exist"): _spend_invite()
		if r.begins_with("Could not reach") and not Game.playing and Net.barred() != "": r = Net.barred()
		if Game.playing: Game.toast(Loc.t(r) + "  " + Loc.t("The world continues solo."), Kit.RED, "", Loc.f("Trying to get back into room {0}", [Net.last.room]) if Net.retrying() else "")
		else: menu.lobby.refused(r); say(Loc.t(r), true))
	Net.gave_up.connect(func(r):
		Game.toast(Loc.t(r), Kit.RED, "", Loc.f("You can try room {0} again from the pause menu.", [Net.last.room]))
		if menu.visible: say(Loc.t(r), true))
	Net.peer_in.connect(func(id): want_names(Game.name_of(id)))
	Net.joined.connect(func(): _spend_invite(true); for p in Net.peers.values(): want_names(p.name))
	want_names(Game.settings.name)

func _spend_invite(inside := false) -> void:
	## An invite in the address is for one visit: used or dead, it must not come up again at the title.
	if not inside and in_title(): _invited("")
	if OS.has_feature("web"): JavaScriptBridge.eval("(u=>{if(u.searchParams.has('room')){u.searchParams.delete('room');history.replaceState(null,'',u)}})(new URL(location.href))", true)

func _invited(code: String) -> void:
	## An invite link is for a room on the server of its page, whatever the settings say. Until we are back at the title without one.
	if not OS.has_feature("web"): return
	var to := Net.page if code != "" and Net.where(Game.settings.server) != "" else Net._told()
	if to != Net.told: Net.told = to; menu.lobby.moved()

func say(t: String, bad := false) -> void:
	menu.status = t; menu.status_bad = bad
	if bad and in_title(): full_t = -1.0; _unlock()      # taken when they pressed Join, and there is no game to use it in

func rescale() -> void:
	## Keep small windows readable: below ~70% scale, trade space for size.
	var w := Vector2(get_window().size); var s := minf(w.x / 1536.0, w.y / 864.0)
	get_window().content_scale_factor = clampf(0.9 / maxf(s, 0.1), 1.0, 1.35) * [0.88, 1.0, 1.14][clampi(int(Game.settings.uisize), 0, 2)]

func set_lang(l: String) -> void:
	Game.settings.lang = l; Loc.set_lang(l); menu.relang(); Game.lang_changed.emit(); Game.save()
	_tell_page(); _expect_names()

func _tell_page() -> void:
	if OS.has_feature("web"): JavaScriptBridge.eval("window.pawaLang&&pawaLang('%s')" % Loc.lang, true)

func want_names(s: String) -> void:
	## Names and chat can use any character, so a wider font is fetched the first time a letter is missing.
	if not OS.has_feature("web"): return
	var l := Kit.lacks(s); if l.is_empty(): return
	_want = (_want + s).right(600); for n in l: _fetch_names(n)

func _expect_names() -> void:
	## Whoever reads Chinese or Japanese will write it too, and the game's own texts have only a part of the everyday characters.
	if _open and OS.has_feature("web") and Loc.lang in ["zh", "ja"]: _fetch_names("names.woff2")

func _notification(what: int) -> void:
	if what != NOTIFICATION_OS_IME_UPDATE or not OS.has_feature("web") or DisplayServer.ime_get_text() == "": return
	_fetch_names.call_deferred("names.woff2"); want_names.call_deferred(DisplayServer.ime_get_text())      # still being composed, but on screen already. Deferred, because nothing can be added to the tree during a notification

func _fetch_names(n: String) -> void:
	if _names.has(n): return
	_names[n] = true; var h := HTTPRequest.new(); h.download_chunk_size = 1 << 20; add_child(h)      # it reads one chunk a frame, and the usual 64 KB would take seconds on a slow computer
	h.request_completed.connect(func(res, code, _hd, body):
		h.queue_free()
		if res == HTTPRequest.RESULT_SUCCESS and code == 200: var f := FontFile.new(); f.data = body; Kit.add_font(n, f); var w := _want; _want = ""; want_names(w)      # another font may have the rest
		else: _names.erase(n))
	h.request(str(JavaScriptBridge.eval("new URL('%s',location.href).href" % n, true)))

# ------------------------------------------------------------------ flow
func progress(f: float, t: String, secs := 0.3) -> void:
	## How far the bar goes during step t, and how long that takes when it cannot be told.
	loading.goal = f; loading.note = Loc.t(t)
	if OS.has_feature("web") and not _open: JavaScriptBridge.eval("window.pawaBoot&&pawaBoot(%s,%s,%s)" % [f, JSON.stringify(loading.note), secs], true)
	await get_tree().process_frame
	await get_tree().process_frame

var _open := false                # the page has let go of its own bar
func loaded() -> void:
	## The page lets go once the title has really been drawn, so the slow first picture stays behind its bar.
	for i in 3: await get_tree().process_frame
	if OS.has_feature("web"): JavaScriptBridge.eval("window.pawaReady&&pawaReady()", true)
	_open = true; _expect_names(); Sfx.prepare()

func wait_for(on: bool) -> void:
	## The loading screen, for a map that has to be made first.
	if on: loading.at = 0.0; loading.goal = 0.0; loading.tip = randi() % LoadUi.TIPS.size(); loading.show_up()
	else: loading.visible = false

func show_title() -> void:
	var c := str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('room')||''", true)) if OS.has_feature("web") else ""; _invited(c)
	loading.visible = false; museum.close(); board.close(); over.visible = false; close_all(false); Game.ui_open = true; want_lock = false; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; menu.status = ""; menu.open("title"); Board.I.retry()
	if not OS.has_feature("web"): Sfx.start_music()      # a browser only lets us once somebody has clicked, see _input
	if c != "": menu.code_in.text = c.to_upper().left(6); menu._side("join"); menu.lobby.link = [menu.code_in.text, str(JavaScriptBridge.eval("new URLSearchParams(location.hash.slice(1)).get('p')||''", true))]; say(Loc.f("You're invited to room {0}. Press Join.", [menu.code_in.text]))

func go(mode: String, code: String) -> void:
	if mode == "join" and code.strip_edges().length() < 3: say(Loc.t("Type the room code first."), true); return
	var n: String = menu.name_in.text.strip_edges()
	Game.pname = n if n != "" else Loc.t(["Yuzu", "Biscuit", "Turnip", "Mango", "Pixel", "Noodle"][randi() % 6])
	if mode != "join": _spend_invite()
	Game.settings.name = n; say(Loc.t("Connecting...") if mode in ["host", "join"] else "")
	_lock(); full(); Sfx.start_music(); await on_start.call(mode, code.strip_edges())

func enter_play() -> void: menu.close(); museum.close(); board.close(); looks.close(); album.close(); loading.visible = false; close_all()

## What Low, Medium and High stand for. Game.settings.video keeps only what the player has set differently.
const VIDEO := [{"res": 0.67, "aa": 0, "shade": 0, "glow": 0, "far": 0}, {"res": 0.85, "aa": 0, "shade": 1, "glow": 1, "far": 1}, {"res": 1.0, "aa": 1, "shade": 2, "glow": 1, "far": 2}]
static func video() -> Dictionary: return VIDEO[clampi(int(Game.settings.quality), 0, 2)].merged(Game.settings.video, true)
func apply_quality(q: int) -> void: Game.settings.quality = q; Game.settings.video = {}; apply_video()
func set_video(k: String, x: float) -> void:
	Game.settings.video[k] = x; if is_equal_approx(x, VIDEO[int(Game.settings.quality)][k]): Game.settings.video.erase(k)
	apply_video()
func apply_video() -> void:
	if OS.has_feature("web"): JavaScriptBridge.eval("window.pawaQuality&&pawaQuality(%d)" % int(Game.settings.quality), true)      # it compiles the shaders for that first
	var v := video(); var far := clampi(int(v.far), 0, 2); World.I.set_quality(clampi(int(v.shade), 0, 2), v.glow > 0, far); Fx.I.detail = [0.4, 0.75, 1.0][far]
	get_viewport().scaling_3d_scale = clampf(v.res, 0.25, 1.0); get_viewport().msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][clampi(int(v.aa), 0, 2)]

func copy_invite() -> void:
	var u := Net.room
	if Net.custom() == "" and (OS.has_feature("web") or OS.has_feature("template")): u = (str(JavaScriptBridge.eval("location.origin+location.pathname", true)) if OS.has_feature("web") else Net.SITE) + "?room=" + Net.room + ("#p=" + Net.pass_word.uri_encode() if Net.pass_word != "" else "")      # what comes after # never leaves the browser. A page only opens rooms on its own server, so for any other it is only the code
	DisplayServer.clipboard_set(u); menu.status = Loc.f("Copied: {0}", [u]); menu.status_bad = false

func open_museum() -> void: menu.close(); museum.open()
func practice(what: String, id: String, pot := {}) -> void:
	## From an exhibit straight to trying it.
	Game.enter_practice(); await go("practice", ""); if not Game.playing: return
	match what:
		"mon": Game.target(id)
		"mod": Game.powers[0].set_pot(Mods.pot_base(6, 3)); Game.powers[0].set_slots(BuildUi.sample(id)); Game.touch(); open_build()
		"pot": Game.powers[0].set_pot(pot); Game.touch(); open_build()
		"perk": if Game.to_try(id): Game.toggle_perk(id)
		"wx": Weather.I.set_all(id); Game.target("thug")
		"craft": Guide.set_up(id); if Game.lesson.get("edit", false): open_build()
	if what == "perk": open_build(); build.filter = BuildUi.PERKS

func open_look() -> void: var from := menu.mode; menu.visible = false; looks.open(from)
func open_album() -> void:
	## From a menu, or straight out of the game.
	var from := menu.mode if menu.visible else ""; if from == "": close_all(false); Game.ui_open = true; _hold(pointer.size * Vector2(0.5, 0.92))
	menu.visible = false; album.open(from)
func close_album() -> void:
	album.close(); if album.back != "": menu.open(album.back)
	else: close_all()
func close_look() -> void: looks.close(); menu.open(looks.back)
func open_board(id := "") -> void: menu.close(); board.open(id)
func close_board() -> void:
	board.close(); if not Game.playing: menu.open("title")      # or back to the end of the run
func close_museum() -> void: museum.close(); menu.open("title")

func open_pause(keep := false) -> void:
	## Tab keeps the mouse (and full screen). Esc has already cost us both by the time we hear of it.
	chat.close(); close_all(false); _noticed_exit(); menu.status = ""; menu.open("pause"); Game.ui_open = true
	if keep: _hold(pointer.size * Vector2(0.24, 0.42))
	else: _unlock()

# ------------------------------------------------------------------ panels and mouse
func looking() -> bool: return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or (want_lock and (soft or pad.on))      # a pad looks around without the mouse
func _unlock() -> void: want_lock = false; asked = -1000; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
func _lock() -> void:
	if not allow_pointer_capture: return
	want_lock = true; lock_t = 0.6; tries = 3
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and Time.get_ticks_msec() - asked > 400: asked = Time.get_ticks_msec(); Input.mouse_mode = Input.MOUSE_MODE_CAPTURED      # browsers answer late: asking twice shows their notice twice
func held() -> bool: return Game.playing and Game.ui_open and want_lock and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED

func _hold(start: Vector2) -> void:
	## Browsers show a warning every time a page takes the mouse. So once we have it, panels keep it
	## and use our own cursor instead of giving it back.
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: _unlock(); return
	want_lock = true; at = start; var e := InputEventMouseMotion.new(); _to_panel(e)

func _panel() -> Control:
	for p in [board, ride, over, album, looks, build, map, menu]: if p.visible: return p
	return null
func top() -> Control: return museum if museum.visible else _panel()      # what a pad steers

func _to_panel(e: InputEventMouse) -> void:
	var p := _panel(); if p == null: return
	if e is InputEventMouseMotion and not (build.visible and build.turning): at = (at + e.relative).clamp(Vector2.ZERO, pointer.size - Vector2(4, 4))
	e = e.duplicate(); e.position = at; e.global_position = at; p._gui_input(e)

func _draw_pointer() -> void:
	if pad.on:      # there is no cursor then, but on the map
		pad.frame(pointer); if top() == map and not loading.visible: _ring(map.hover != "" and map.area.has_point(pad.lit))
		return
	if not held() or ride.visible: return
	if build.selling(): var on: bool = build._value(build._at(build.mouse)) >= 0; pointer.draw_texture_rect(Icons.tex("trash"), Rect2(at - BuildUi.BIN_TIP, Vector2(34, 34)), false, Color(1, 1, 1, 1.0 if on else 0.6)); return
	var col := Kit.SUN if build.visible and build.turning else Color.WHITE
	var pts := PackedVector2Array(); for q in [Vector2(0, 0), Vector2(0, 25), Vector2(6.5, 19.5), Vector2(11, 29), Vector2(16, 26.6), Vector2(11.6, 17.4), Vector2(19, 17)]: pts.append(at + q)
	pointer.draw_colored_polygon(pts, col); pts.append(pts[0]); pointer.draw_polyline(pts, Kit.INK, 2.6, true)
var ring := 0.0                # how much of something is under it
func _ring(over_it: bool) -> void:
	## What a pad has on the map: a circle around the spot, wider and yellow where there is something.
	ring = lerpf(ring, 1.0 if over_it else 0.0, 1.0 - exp(-get_process_delta_time() * 18.0)); var r := 14.0 + 7.0 * ring; var col := Color.WHITE.lerp(Kit.SUN, ring)
	pointer.draw_arc(at, r, 0, TAU, 40, Kit.INK, 7.0, true); pointer.draw_arc(at, r, 0, TAU, 40, col, 3.0, true)
	pointer.draw_circle(at, 4.5, Color(Kit.INK, 1.0 - ring), true, -1, true); pointer.draw_circle(at, 2.5, Color(1, 1, 1, 1.0 - ring), true, -1, true)      # the dot makes way for what is under it

# ------------------------------------------------------------------ full screen
func full(toggle := false) -> void:
	## Needs a recent click or key press, or the browser refuses. The whole page goes full screen, not
	## just the canvas, so that typing a name with an input method keeps working.
	if not OS.has_feature("web"):
		if toggle: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if Game.settings.full else DisplayServer.WINDOW_MODE_WINDOWED)
	elif Game.settings.full:
		if not toggle and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and full_t < 0.0: full_t = 2.5; return      # going full screen uses up the click, and the mouse needs it too: mouse first
		full_t = -1.0; lock_t = 0.6; tries = 3; JavaScriptBridge.eval("(()=>{const d=document;if(!d.fullscreenEnabled||d.fullscreenElement||innerHeight>=screen.height-1)return;d.documentElement.requestFullscreen({navigationUI:'hide'}).catch(()=>{})})()", true)
	elif toggle: JavaScriptBridge.eval("document.fullscreenElement&&document.exitFullscreen().catch(()=>{})", true)

func _noticed_exit() -> void:
	## Left full screen on purpose: then that is the setting, and nothing drags the player back in.
	if OS.has_feature("web") and Game.settings.full and JavaScriptBridge.eval("(()=>{const l=!!window.pawaLeft;window.pawaLeft=false;return l})()", true): Game.settings.full = false; Game.save()

func set_full(on: bool) -> void: Game.settings.full = on; full(true); Game.save()
func in_title() -> bool: return menu.visible and menu.mode == "title"

func close_all(relock := true) -> void:
	build.close(); map.close(); looks.close(); ride.close(); album.close()
	if menu.mode == "pause":
		_noticed_exit()
		if relock and menu.visible: full()       # Esc leaves full screen in most browsers, so resuming goes back
		menu.close()
	if over.visible: return
	Game.ui_open = in_title()
	if relock and not Game.ui_open: _lock(); Game.save()

func open_build(calm := false) -> void: close_all(false); build.open(calm and not Net.online); Game.ui_open = true; _hold(Vector2(pointer.size.x - build.dock_w() * 0.5, pointer.size.y * 0.5)); Sfx.play("ui", -8.0); Game.did("build")
func open_ride(a: Dictionary, b: Dictionary) -> void: map.close(); ride.open(a, b); Game.ui_open = true
func open_map(travel: bool) -> void: close_all(false); map.open(travel); Game.ui_open = true; _hold(pointer.size * 0.5); Sfx.play("ui", -8.0)

func writing() -> bool: return Game.typing or get_viewport().gui_get_focus_owner() is LineEdit      # keys are letters
func _input(e: InputEvent) -> void:
	if not Sfx.started and _open and e.is_pressed() and (e is InputEventMouseButton or e is InputEventKey or e is InputEventScreenTouch): Sfx.start_music()
	if e is InputEventMouse and held(): _to_panel(e); get_viewport().set_input_as_handled(); return
	if not Game.playing or over.visible: return
	if Game.typing:
		if e is InputEventKey and e.pressed and e.physical_keycode in [KEY_ESCAPE, KEY_TAB]: chat.close(); get_viewport().set_input_as_handled()
		return
	if ride.visible: return
	if wheel.eats(e): get_viewport().set_input_as_handled(); return
	if e is InputEventKey and e.pressed and not e.echo:
		var a := "" if get_viewport().gui_get_focus_owner() is LineEdit or menu.listen != "" else Game.act_of(e)
		match a:
			"build":
				if build.visible: close_all()
				else: open_build()
				get_viewport().set_input_as_handled()
			"map":
				if map.visible: close_all()
				else: open_map(false)
				get_viewport().set_input_as_handled()
			"perk": if unfold(): get_viewport().set_input_as_handled()
			"photo": if not Game.ui_open and Photo.I.press(): get_viewport().set_input_as_handled()
			"ping": if not Game.ui_open: Game.signal_team(); get_viewport().set_input_as_handled()
			"emote": if not Game.ui_open: wheel.open(e.physical_keycode); get_viewport().set_input_as_handled()
			"":
				if e.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
					if not Game.ui_open: chat.open(); get_viewport().set_input_as_handled()
				elif e.physical_keycode in [KEY_ESCAPE, KEY_TAB] and menu.listen == "":
					if build.visible and not build.drag.is_empty(): build.drag = {}
					elif build.visible and build.seek.on: build.seek.leave()
					elif looks.visible: close_look()
					elif album.visible: close_album()
					elif Game.ui_open: close_all()
					else: open_pause(e.physical_keycode == KEY_TAB)
					get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and e.pressed and not Game.ui_open and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		_lock()

func _process(dt: float) -> void:
	# browsers release the pointer on Esc without telling the game
	lock_t -= dt; pointer.queue_redraw()
	# and they grant it late: a panel may be open by the time we get it. Then it keeps the mouse and shows our cursor
	if Game.playing and Game.ui_open and not want_lock and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and _panel() != null: _hold(Vector2(pointer.size.x - build.dock_w() * 0.5, pointer.size.y * 0.5) if build.visible else pointer.size * 0.5)
	if allow_pointer_capture and Game.playing and want_lock and not soft and lock_t <= 0.0 and tries > 0 and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not Game.ui_open: tries -= 1; lock_t = 0.4; asked = Time.get_ticks_msec(); Input.mouse_mode = Input.MOUSE_MODE_CAPTURED      # going full screen can swallow the first request
	if full_t >= 0.0:
		full_t = maxf(full_t - dt, 0.0)
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or full_t == 0.0 or soft: full()
	elif Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and lock_t <= 0.0: tries = 0
	get_tree().paused = Game.playing and Game.ui_open and not Net.online and not ride.visible and not (build.visible and not build.calm)     # solo menus stop time; a shared world cannot, and the editor only does from the pause menu
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: had_lock = true; soft = false
	if Game.playing and want_lock and not had_lock and lock_t <= 0.0 and not soft and not pad.on: soft = true; Game.toast(Loc.t("This page blocks mouse capture. Push the cursor to the edges to turn."), Kit.SUN)
	if Game.playing and want_lock and lock_t <= 0.0 and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not soft and not pad.on and Game.player.bot.is_empty():
		if over.visible: want_lock = false       # finish choosing with the real cursor
		else: open_pause()

# ------------------------------------------------------------------ overlays
func _done() -> void: over.visible = false; back()

var _from := ""                # where the tickets were opened: "build", "calm" when that came from the pause menu, or in the middle of the game
func back() -> bool:
	## From the tickets to where they were opened. True if that is the build page: the cursor is on the button again when there is more to choose.
	var page := _from != "" and not Game.player.down; var calm := _from == "calm"; _from = ""
	if not page: close_all(); return false
	open_build(calm); if Game.choices() > 0: _hold(build.choose_box().get_center())
	return true

func show_perks(ch: Array) -> void:
	_from = "" if not build.visible else ("calm" if build.calm else "build")
	close_all(false); Game.ui_open = true; over.perks(ch); _hold(over.aside())

func unfold() -> bool:
	## Opens the tickets of your next choice, from the button on the build page or with the key. They never open by themselves.
	if Game.choices() <= 0 or over.visible or Game.player.down or (Game.ui_open and not build.visible and not map.visible): return false
	var l := Game.deal(over.waiting()); if l.is_empty(): over.kept = []; return false
	show_perks(l); return true

func show_lift() -> void:
	if not Game.lift_open() or over.visible: return
	close_all(false); Game.ui_open = true; over.lift(); _hold(pointer.size * Vector2(0.5, 0.7)); Sfx.play("ui", -4.0)

func show_victory() -> void:
	if over.visible: Game.later(1.0, show_victory); return      # let them finish choosing a perk
	close_all(false); Game.ui_open = true; over.victory(); _hold(pointer.size * Vector2(0.5, 0.6)); Sfx.play("victory", 2.0)

func show_fallen(w: int) -> void:
	## The end of a run. Nothing else is open any more.
	over.visible = false; close_all(false); chat.close(); Game.ui_open = true; over.fallen(w); _hold(pointer.size * Vector2(0.5, 0.75)); over.aim(); Sfx.play("down", 0.0)

func too_late() -> void: _too_late.call_deferred()      # not in the middle of what the server says
func _too_late() -> void: if Game.playing: Game.worlds.erase(Game.world); Game.world = ""; on_quit.call(); say(Loc.t("That run has just ended."), true)
