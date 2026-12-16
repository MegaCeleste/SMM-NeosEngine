extends Node

var _failures: int = 0


func _ready() -> void:
	GM.auto_tick = false
	get_window().size = Vector2i(1152, 648)
	NativeUI.enabled_for_tests = false
	G.config.language = float(Locale.ENGLISH)
	GM.game_start(A.rm_logo)
	GM.instance_find(A.obj_persistent, 0).alarm[4] = -1.0
	GM.directory_create(G.directorio)

	await _test_inactive_when_disabled()
	NativeUI.enabled_for_tests = true
	await _enter_editor()
	await _test_left_panel_controls()
	await _test_right_panel_controls()
	await _test_top_bar_and_wheel()
	await _test_playtest_clapperboard()
	await _test_input_isolation_resize_and_locale()
	await _test_main_menu_title_button_returns_to_title()

	NativeUI.close_panels()
	await _sync_frames()
	print("HD editor overlay tests: %d failed" % _failures)
	await GM._quit_for_test(1 if _failures > 0 else 0)


func _test_inactive_when_disabled() -> void:
	G.last_level = ""
	GM.room_goto(A.rm_editor)
	_tick(40)
	await _sync_frames()
	_check(not NativeUI.has_hd_room_overlay(A.rm_editor), "Editor overlay stays inactive when NativeUI is disabled")
	_check(not NativeUI.has_hd_cursor(), "HD cursor stays inactive when NativeUI is disabled")


func _enter_editor() -> void:
	G.last_level = ""
	GM.room_goto(A.rm_editor)
	_tick(60)
	await _sync_frames()


func _test_left_panel_controls() -> void:
	var overlay: HdEditorOverlay = _overlay() as HdEditorOverlay
	_check(overlay != null and NativeUI.has_hd_room_overlay(A.rm_editor), "Editor mounts HdEditorOverlay")
	if overlay == null:
		return
	_check(overlay.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "Overlay uses LINEAR_WITH_MIPMAPS")
	_check(overlay.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Overlay root ignores open canvas pointer events")

	var time_digit0: TextureRect = overlay.find_child("TimeDigit0", true, false) as TextureRect
	_check(time_digit0 != null and time_digit0.modulate != Color.WHITE, "Time digits render dark on white button")
	var clear_badge: Label = overlay.find_child("ClearBadge", true, false) as Label
	_check(clear_badge != null and not clear_badge.visible, "ClearBadge stays hidden when no clear condition is active")

	# Style popout (4 styles only, no SM3DW)
	var style_btn: HdSvgButton = overlay.find_child("StyleButton", true, false) as HdSvgButton
	_check(style_btn != null, "Left bar exposes StyleButton")
	style_btn.pressed.emit()
	await _sync_frames()
	var popout_backdrop: ColorRect = overlay.find_child("PopoutBackdrop", true, false) as ColorRect
	var left_hl: ColorRect = overlay.find_child("LeftActiveHighlight", true, false) as ColorRect
	_check(popout_backdrop != null and is_zero_approx(popout_backdrop.color.a), "Popout backdrop is transparent")
	_check(left_hl != null and left_hl.visible, "LeftActiveHighlight connects left bar to popout")
	_check(overlay.find_child("StyleCard3", true, false) != null and overlay.find_child("StyleCard4", true, false) == null,
		"Style popout lists only the 4 supported styles")
	var style_card0: HdSvgButton = overlay.find_child("StyleCard0", true, false) as HdSvgButton
	var style_card2: HdSvgButton = overlay.find_child("StyleCard2", true, false) as HdSvgButton
	_check(style_card2 != null and style_card2.get_parent() is GridContainer,
		"Style cards mount directly inside GridContainer without extra border wrapper")
	_check(style_card2 != null and style_card2.texture_background == HdEditorPopouts.STYLE_BTN_BG_PRESSED,
		"Selected style card uses pressed maroon frame")
	_check(style_card0 != null and style_card0.texture_background == HdEditorPopouts.STYLE_BTN_BG,
		"Unselected style card uses normal white frame")
	for pair: Array in [[1, Scr.SMB3], [3, Scr.NSMBU], [0, Scr.SMB], [2, Scr.SMW]]:
		if not (overlay.find_child("EditorPopouts", true, false) as HdEditorPopouts).is_open():
			style_btn.pressed.emit()
			await _sync_frames()
		(overlay.find_child("StyleCard%d" % pair[0], true, false) as HdSvgButton).pressed.emit()
		_tick(5)
		await _sync_frames()
		_check(G.apariencia == pair[1], "Style card %d switches G.apariencia to %s" % [pair[0], pair[1]])

	# Theme popout (all 13 themes + day/night)
	var theme_btn: HdSvgButton = overlay.find_child("ThemeButton", true, false) as HdSvgButton
	theme_btn.pressed.emit()
	await _sync_frames()
	for theme_id: String in HdEditorBridge.THEME_ORDER:
		_check(overlay.find_child("ThemeCard_%s" % theme_id, true, false) != null, "Theme popout renders %s" % theme_id)
	var popout_card: Panel = overlay.find_child("PopoutCard", true, false) as Panel
	var mountain_card: HdSvgButton = overlay.find_child("ThemeCard_mountain", true, false) as HdSvgButton
	_check(popout_card != null and mountain_card != null and popout_card.get_global_rect().encloses(mountain_card.get_global_rect()),
		"All 13 theme cards stay clipped inside PopoutCard bounds")
	_check(mountain_card != null and mountain_card.get_parent() is GridContainer,
		"Theme cards mount directly inside GridContainer without extra border wrapper")
	_check(mountain_card != null and mountain_card.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR,
		"Theme cards use LINEAR filtering")
	(overlay.find_child("ThemeCard_mountain", true, false) as HdSvgButton).pressed.emit()
	_tick(5)
	await _sync_frames()
	_check(G.bg_level == "mountain", "Theme card switches G.bg_level to mountain")

	var meteor_btn: HdSvgButton = overlay.find_child("MeteoritesButton", true, false) as HdSvgButton
	_check(meteor_btn.disabled, "Meteorites disabled in mountain day mode")
	theme_btn.pressed.emit()
	await _sync_frames()
	(overlay.find_child("DayNightButton", true, false) as HdSvgButton).pressed.emit()
	_tick(5)
	await _sync_frames()
	_check(G.modo_noche == 1.0, "Day/Night toggle enables night mode")
	_check(not meteor_btn.disabled, "Meteorites enabled in mountain night mode")
	(overlay.find_child("PopoutCloseButton", true, false) as HdSvgButton).pressed.emit()
	await _sync_frames()

	meteor_btn.pressed.emit()
	_tick(3)
	_check(G.meteoritos == 1.0, "Meteorites button toggles G.meteoritos")

	# Time popout
	var lm: GMObject = HdEditorBridge.level_manager()
	var prev_time: float = lm.leveltime
	(overlay.find_child("TimeButton", true, false) as HdSvgButton).pressed.emit()
	await _sync_frames()
	(overlay.find_child("TimeUpButton", true, false) as HdSvgButton).pressed.emit()
	_tick(3)
	_check(is_equal_approx(lm.leveltime, minf(500.0, prev_time + 10.0)), "TimeUpButton increments leveltime by 10")
	lm.leveltime = 10.0
	_tick(2)
	await _sync_frames()
	var td0: TextureRect = overlay.find_child("TimeDigit0", true, false) as TextureRect
	var td1: TextureRect = overlay.find_child("TimeDigit1", true, false) as TextureRect
	_check(not td0.visible and td1.visible, "TimeButton hides leading zero when leveltime is 10")
	lm.leveltime = minf(500.0, prev_time + 10.0)
	_tick(2)
	(overlay.find_child("TimeOkButton", true, false) as Button).pressed.emit()
	await _sync_frames()

	# Autoscroll popout
	(overlay.find_child("AutoscrollButton", true, false) as HdSvgButton).pressed.emit()
	await _sync_frames()
	(overlay.find_child("AutoscrollOption2", true, false) as Button).pressed.emit()
	_tick(3)
	_check(G.autoavance == 2.0, "Autoscroll sets G.autoavance to Normal (2.0)")

	# Clear condition popout
	(overlay.find_child("ClearConditionButton", true, false) as HdSvgButton).pressed.emit()
	await _sync_frames()
	(overlay.find_child("ClearConditionOption1", true, false) as Button).pressed.emit()
	(overlay.find_child("ClearConditionOkButton", true, false) as Button).pressed.emit()
	_tick(3)
	_check(G.condiciones == 1.0 and G.condiciones_count == 1.0, "Clear condition sets G.condiciones and count")

	# Music & Trail toggles
	var prev_music: float = G.sounds_level
	(overlay.find_child("MusicButton", true, false) as HdSvgButton).pressed.emit()
	_tick(3)
	_check(G.sounds_level != prev_music, "MusicButton toggles G.sounds_level")
	var prev_trail: float = G.player_trail
	(overlay.find_child("TrailButton", true, false) as HdSvgButton).pressed.emit()
	_tick(3)
	_check(G.player_trail != prev_trail, "TrailButton toggles G.player_trail")


func _test_right_panel_controls() -> void:
	var overlay: HdEditorOverlay = _overlay() as HdEditorOverlay
	if overlay == null:
		return
	# Eraser & HD top-layer cursor
	var cursor_layer: HdCursorOverlay = NativeUI.hd_ui.find_child("HdCursorOverlay", true, false) as HdCursorOverlay
	_check(cursor_layer != null and NativeUI.has_hd_cursor(), "Desktop HD mode mounts active HdCursorOverlay")
	if cursor_layer != null:
		_check(cursor_layer.layer > NativeUI.layer, "HdCursorOverlay renders strictly above NativeUI modal layer")
		var cursor_canvas: Control = cursor_layer.find_child("CursorCanvas", true, false) as Control
		_check(cursor_canvas != null and cursor_canvas.mouse_filter == Control.MOUSE_FILTER_IGNORE,
			"CursorCanvas ignores pointer events")
		_check(cursor_canvas != null and cursor_canvas.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST,
			"CursorCanvas uses TEXTURE_FILTER_NEAREST for original pixel cursor sprites")
	var eraser_btn: HdSvgButton = overlay.find_child("EraserButton", true, false) as HdSvgButton
	eraser_btn.pressed.emit()
	_tick(5)
	await _sync_frames()
	_check(HdEditorBridge.is_eraser_active() and G.cursor == 2.0, "EraserButton activates eraser and G.cursor == 2.0")
	if cursor_layer != null:
		_check(cursor_layer.cursor_mode() == "eraser", "HdCursorOverlay switches to eraser mode while eraser is active")
	var erase_overlay: Control = overlay.find_child("EraseBgOverlay", true, false) as Control
	_check(erase_overlay != null and erase_overlay.visible, "EraseBgOverlay shows while eraser active")
	_check(erase_overlay != null and not (erase_overlay is TextureRect), "EraseBgOverlay uses hollow border draw instead of full-screen tiling")
	eraser_btn.pressed.emit()
	_tick(5)
	await _sync_frames()
	_check(not HdEditorBridge.is_eraser_active() and G.cursor == 0.0, "EraserButton toggles eraser off")
	if cursor_layer != null:
		_check(cursor_layer.cursor_mode() == "hand", "HdCursorOverlay restores hand mode when eraser is off")

	# Undo Dog placeholder
	var mgr: GMObject = HdEditorBridge.editor_manager()
	(overlay.find_child("UndoDogButton", true, false) as HdSvgButton).pressed.emit()
	_tick(3)
	await _sync_frames()
	_check(mgr.zoom == 0.0, "UndoDogButton does not trigger camera zoom")
	_check((overlay.find_child("EditorToast", true, false) as Label).visible, "UndoDogButton shows placeholder toast")

	# Coursebot popout
	(overlay.find_child("CoursebotButton", true, false) as HdSvgButton).pressed.emit()
	await _sync_frames()
	_check(overlay.find_child("SaveAsNewButton", true, false) != null, "Coursebot popout shows Save As New")
	_check(overlay.find_child("LoadCourseButton", true, false) != null, "Coursebot popout shows Load Course")
	(overlay.find_child("PopoutCloseButton", true, false) as HdSvgButton).pressed.emit()
	await _sync_frames()

	# Menu drawer
	(overlay.find_child("MenuButton", true, false) as HdSvgButton).pressed.emit()
	await _sync_frames()
	var menu: HdMainMenu = overlay.find_child("HdMainMenu", true, false) as HdMainMenu
	if menu == null:
		for child: Node in overlay.get_children():
			if child is HdMainMenu:
				menu = child as HdMainMenu
				break
	_check(menu != null and menu.visible, "MenuButton opens HdMainMenu drawer")
	if menu != null:
		(menu.find_child("CloseButton", true, false) as HdSvgButton).pressed.emit()
		await _sync_frames()


func _test_top_bar_and_wheel() -> void:
	var overlay: HdEditorOverlay = _overlay() as HdEditorOverlay
	if overlay == null:
		return
	var slot0: HdEditorQuickSlot = overlay.find_child("QuickSlot0", true, false) as HdEditorQuickSlot
	_check(slot0 != null and slot0.sprite_id >= 0, "Top bar creates QuickSlot0 with valid sprite")
	var icon_layer: Control = slot0.find_child("IconLayer", true, false) as Control
	_check(icon_layer != null and icon_layer.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST,
		"Quick slot icon layer uses TEXTURE_FILTER_NEAREST")
	slot0.pressed.emit()
	_tick(5)
	await _sync_frames()
	var cards: Array[GMObject] = HdEditorBridge.quick_cards()
	_check(cards[0].active == 1.0 and G.select_resource == cards[0].obj, "QuickSlot0 selects legacy card and G.select_resource")

	# Sound mode toggle (single top-left slot, mutually exclusive visibility)
	var obj_btn: HdSvgButton = overlay.find_child("ObjectsModeButton", true, false) as HdSvgButton
	var snd_btn: HdSvgButton = overlay.find_child("SoundsModeButton", true, false) as HdSvgButton
	_check(obj_btn.visible and not snd_btn.visible, "Parts mode shows only ObjectsModeButton")
	obj_btn.pressed.emit()
	_tick(5)
	await _sync_frames()
	_check(HdEditorBridge.is_sound_mode() and snd_btn.visible and not obj_btn.visible, "Clicking ObjectsModeButton switches to sound mode")
	snd_btn.pressed.emit()
	_tick(5)
	await _sync_frames()
	_check(not HdEditorBridge.is_sound_mode() and obj_btn.visible and not snd_btn.visible, "Clicking SoundsModeButton restores parts mode")

	# Palette wheel hides HD bars while open
	(overlay.find_child("PaletteButton", true, false) as HdSvgButton).pressed.emit()
	_tick(5)
	await _sync_frames()
	_check(GM.instance_exists(A.obj_panel_expand), "PaletteButton opens legacy category wheel")
	if GM.instance_exists(A.obj_button_close):
		GM.instance_find(A.obj_button_close, 0)._mouse_4()
	_tick(20)
	await _sync_frames()


func _test_playtest_clapperboard() -> void:
	var overlay: HdEditorOverlay = _overlay() as HdEditorOverlay
	if overlay == null:
		return
	var clapper: HdEditorClapperboard = overlay.find_child("ClapperboardButton", true, false) as HdEditorClapperboard
	_check(clapper != null, "ClapperboardButton is mounted")
	clapper.trigger_immediate()
	for _i: int in 120:
		GM.tick()
		if HdEditorBridge.is_playtesting():
			break
	await _sync_frames()
	await get_tree().create_timer(0.25).timeout
	await _sync_frames()
	_check(HdEditorBridge.is_playtesting(), "Clapperboard switches editor to playtest mode")
	_check(not (overlay.find_child("LeftBar", true, false) as Control).visible, "Playtest hides LeftBar")
	_check(not (overlay.find_child("RightBar", true, false) as Control).visible, "Playtest hides RightBar")
	_check(not (overlay.find_child("TopBar", true, false) as Control).visible, "Playtest hides TopBar")
	_check(clapper.visible and clapper.is_playtesting, "Clapperboard stays visible in Edit mode during playtest")

	# Simulate obj_mario_transform2 deactivating obj_levelmanager during powerup/damage transform
	GM.instance_deactivate_object(A.obj_levelmanager)
	await _sync_frames()
	await get_tree().create_timer(0.25).timeout
	await _sync_frames()
	_check(not (overlay.find_child("LeftBar", true, false) as Control).visible, "Transform freeze keeps LeftBar hidden")
	_check(not (overlay.find_child("RightBar", true, false) as Control).visible, "Transform freeze keeps RightBar hidden")
	_check(not (overlay.find_child("TopBar", true, false) as Control).visible, "Transform freeze keeps TopBar hidden")
	_check(clapper.visible and clapper.is_playtesting, "Transform freeze keeps Clapperboard in Edit mode")
	GM.instance_activate_object(A.obj_levelmanager)
	await _sync_frames()

	clapper.trigger_immediate()
	for _i: int in 120:
		GM.tick()
		if HdEditorBridge.is_editing():
			break
	_tick(25)
	await _sync_frames()
	await get_tree().create_timer(0.25).timeout
	await _sync_frames()
	_check(HdEditorBridge.is_editing(), "Clapperboard returns from playtest to edit mode")
	_check((overlay.find_child("TopBar", true, false) as Control).visible, "Returning to edit restores TopBar")


func _test_input_isolation_resize_and_locale() -> void:
	var overlay: HdEditorOverlay = _overlay() as HdEditorOverlay
	if overlay == null:
		return
	var top_bar: Control = overlay.find_child("TopBar", true, false) as Control
	var palette_btn: HdSvgButton = overlay.find_child("PaletteButton", true, false) as HdSvgButton
	var click_pos: Vector2 = palette_btn.global_position + palette_btn.size * 0.5
	var down: InputEventMouseButton = InputEventMouseButton.new()
	down.position = click_pos
	down.global_position = click_pos
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	get_viewport().push_input(down, true)
	GM.tick()
	_check(not GM.mouse_check_button_pressed(GM.mb_left), "Clicking HD PaletteButton does not leak to GM mouse")
	var up: InputEventMouseButton = InputEventMouseButton.new()
	up.position = click_pos
	up.global_position = click_pos
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	get_viewport().push_input(up, true)
	GM.tick()
	if GM.instance_exists(A.obj_button_close):
		GM.instance_find(A.obj_button_close, 0)._mouse_4()
	_tick(20)
	await _sync_frames()

	# Resize responsiveness
	get_window().size = Vector2i(1600, 900)
	GM.tick()
	await _sync_frames()
	var canvas: Rect2 = HdUiFonts.canvas_rect(overlay)
	_check(is_equal_approx(top_bar.position.x, canvas.position.x) and is_equal_approx(top_bar.size.x, canvas.size.x),
		"TopBar aligns to resized 16:9 canvas")
	get_window().size = Vector2i(1152, 648)
	GM.tick()
	await _sync_frames()

	# Locale hot-switch
	G.config.language = 4.0
	await _sync_frames()
	var clapper: HdEditorClapperboard = overlay.find_child("ClapperboardButton", true, false) as HdEditorClapperboard
	_check(clapper.label_text == "游玩", "Clapperboard label localizes to Chinese")
	G.config.language = float(Locale.ENGLISH)
	await _sync_frames()


func _test_main_menu_title_button_returns_to_title() -> void:
	_tick(2)
	await _sync_frames()
	var overlay: HdEditorOverlay = _overlay() as HdEditorOverlay
	_check(overlay != null and GM.room == A.rm_editor, "Title button test starts in Editor")
	if overlay == null:
		return
	(overlay.find_child("MenuButton", true, false) as HdSvgButton).pressed.emit()
	await _sync_frames()
	var menu: HdMainMenu = overlay.find_child("HdMainMenu", true, false) as HdMainMenu
	if menu == null:
		for child: Node in overlay.get_children():
			if child is HdMainMenu:
				menu = child as HdMainMenu
				break
	_check(menu != null, "Menu drawer opens before pressing Title button")
	if menu == null:
		return
	var title_btn: HdSvgButton = menu.find_child("TitleMiniButton", true, false) as HdSvgButton
	_check(title_btn != null, "Menu drawer exposes TitleMiniButton")
	if title_btn != null:
		title_btn.pressed.emit()
	_tick(3)
	_check(not GM.instance_exists(A.obj_curtainin), "Title entry no longer spawns the circle curtain")
	var fade: ColorRect = NativeUI.find_child("FadeOverlay", true, false) as ColorRect
	_check(fade != null and fade.visible and fade.color.a > 0.0, "Title entry starts a black fade overlay")
	await _sync_frames()
	_check(GM.room == A.rm_title, "TitleMiniButton leaves Editor and enters Title room")
	_check(NativeUI.has_hd_room_overlay(A.rm_title), "Title room mounts HdTitleScreen after leaving Editor")


func _overlay() -> Control:
	var safe_area: Node = NativeUI.hd_ui.get_node("Root/SafeArea")
	if safe_area.get_child_count() == 0:
		return null
	return safe_area.get_child(0) as Control


func _tick(count: int) -> void:
	for _i: int in count:
		GM.tick()


func _sync_frames() -> void:
	await get_tree().physics_frame
	await get_tree().process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL: ", message)
