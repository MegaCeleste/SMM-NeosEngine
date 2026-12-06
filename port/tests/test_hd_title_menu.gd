extends Node

const START_EN: Texture2D = preload("res://ui/assets/title/start_btn.svg")
const START_ZH: Texture2D = preload("res://ui/assets/title/start_btn_zh.svg")
const BANNER_EN: Texture2D = preload("res://ui/assets/main_menu/title.svg")
const BANNER_ZH: Texture2D = preload("res://ui/assets/main_menu/title_zh.svg")

var _failures: int = 0


func _ready() -> void:
	GM.auto_tick = false
	get_window().size = Vector2i(1152, 648)
	NativeUI.enabled_for_tests = true
	G.config.language = float(Locale.ENGLISH)
	GM.game_start(A.rm_logo)
	GM.directory_create(G.directorio)
	await _test_intro_and_login()
	await _test_title_and_main_menu()
	NativeUI.close_panels()
	await _sync_frames()
	print("HD title & menu tests: %d failed" % _failures)
	await GM._quit_for_test(1 if _failures > 0 else 0)


func _test_intro_and_login() -> void:
	GM.room_goto(A.rm_intro)
	GM.tick()
	await _sync_frames()
	var intro: HdIntroScreen = _overlay() as HdIntroScreen
	_check(intro != null and NativeUI.has_hd_room_overlay(A.rm_intro), "Intro mounts HdIntroScreen")
	if intro == null:
		return
	for _step: int in 32:
		GM.tick()
	await _sync_frames()
	var logo: HdLogoView = intro.find_child("LogoView", true, false) as HdLogoView
	_check(logo != null and logo.visible and not logo.is_dark(), "Intro starts with black vector logo")

	for _step: int in 1400:
		if GM.instance_exists(A.obj_login_control):
			break
		GM.tick()
	await _sync_frames()
	_check(GM.instance_exists(A.obj_login_control), "Intro reaches login state")
	var play_button: HdSvgButton = intro.find_child("PlayLoginButton", true, false) as HdSvgButton
	_check(play_button != null and play_button.is_visible_in_tree(), "Login shows Play button")
	_check(logo != null and logo.is_dark(), "Login switches logo to white")
	G.config.language = 4.0
	await _sync_frames()
	var play_label: Label = play_button.get_child(0) as Label if play_button != null else null
	_check(play_label != null and play_label.text == "游玩", "Play button localizes in place")
	G.config.language = float(Locale.ENGLISH)

	G.config.profile_author = "Tester"
	if play_button != null:
		play_button.pressed.emit()
	GM.tick()
	GM.tick()
	await _sync_frames()
	_check(GM.room == A.rm_title, "Login Play enters title room for returning makers")


func _test_title_and_main_menu() -> void:
	var title: HdTitleScreen = _overlay() as HdTitleScreen
	_check(title != null and NativeUI.has_hd_room_overlay(A.rm_title), "Title mounts HdTitleScreen")
	if title == null:
		return
	_check(title.current_view() == HdTitleScreen.View.STANDBY, "Title starts in Standby view")
	var start_button: HdSvgButton = title.find_child("StartButton", true, false) as HdSvgButton
	var logo: HdLogoView = title.find_child("LogoView", true, false) as HdLogoView
	_check(start_button != null and start_button.texture_normal == START_EN, "Standby uses English start button")
	G.config.language = 4.0
	await _sync_frames()
	_check(start_button != null and start_button.texture_normal == START_ZH, "Standby switches to Chinese start button")
	G.config.language = float(Locale.ENGLISH)

	for _step: int in 32:
		GM.tick()
	await _sync_frames()
	G.modo_noche = 1.0
	GM.tick()
	await _sync_frames()
	_check(logo != null and logo.is_dark(), "Title logo mirrors controller dark theme")
	G.modo_noche = 0.0
	GM.tick()
	await _sync_frames()

	if start_button != null:
		start_button.pressed.emit()
	await _sync_frames()
	_check(title.current_view() == HdTitleScreen.View.CHOICE, "Start opens Make/Play choice")

	var play_clapper: HdClapperboardButton = title.find_child("PlayButton", true, false) as HdClapperboardButton
	var make_clapper: HdClapperboardButton = title.find_child("MakeButton", true, false) as HdClapperboardButton
	_check(play_clapper != null and make_clapper != null, "Choice shows both clapperboard cards")
	if play_clapper != null:
		play_clapper.trigger_immediate()
	await _sync_frames()
	_check(title.current_view() == HdTitleScreen.View.PLAY_MODES, "Play clapper opens Play Modes")
	_check(title.find_child("EndlessButton", true, false) != null, "Play Modes shows Endless Challenge")
	_check(title.find_child("OnlineButton", true, false) != null, "Play Modes shows Course World")
	_check(title.find_child("CoursebotButton", true, false) != null, "Play Modes shows Coursebot")

	var back_button: HdSvgButton = title.find_child("BackButton", true, false) as HdSvgButton
	if back_button != null:
		back_button.pressed.emit()
		await _sync_frames()
		_check(title.current_view() == HdTitleScreen.View.CHOICE, "Back returns from Play Modes to Choice")
		back_button.pressed.emit()
		await _sync_frames()
		_check(title.current_view() == HdTitleScreen.View.STANDBY, "Back returns from Choice to Standby")

	var menu_button: HdSvgButton = title.find_child("MenuButton", true, false) as HdSvgButton
	if menu_button != null:
		menu_button.pressed.emit()
	await _sync_frames()
	var menu: HdMainMenu = title.find_child("HdMainMenu", true, false) as HdMainMenu
	_check(menu != null and menu.is_visible_in_tree(), "Menu button opens HdMainMenu drawer")
	if menu != null:
		var banner: TextureRect = menu.find_child("TitleBanner", true, false) as TextureRect
		_check(banner != null and banner.texture == BANNER_EN, "Main menu banner starts in English")
		G.config.language = 4.0
		await _sync_frames()
		_check(banner != null and banner.texture == BANNER_ZH, "Main menu banner updates on language change")
		G.config.language = float(Locale.ENGLISH)
		var settings_btn: HdSvgButton = menu.find_child("SettingsMiniButton", true, false) as HdSvgButton
		if settings_btn != null:
			settings_btn.pressed.emit()
		await _sync_frames()
		_check(NativeUI.find_children("*", "NativeSettingsPanel", true, false).size() == 1,
			"Settings mini button opens NativeSettingsPanel")
		NativeUI.close_panels()
		await _sync_frames()

	title.open_main_menu()
	await _sync_frames()
	menu = title.find_child("HdMainMenu", true, false) as HdMainMenu
	var coursebot_card: HdModeCardButton = menu.find_child("CoursebotCard", true, false) as HdModeCardButton \
		if menu != null else null
	if coursebot_card != null:
		coursebot_card.pressed.emit()
	GM.tick()
	GM.tick()
	await _sync_frames()
	_check(GM.room == A.rm_guardabot, "Coursebot card transitions to Guardabot room")
	NativeUI.close_panels()

	GM.room_goto(A.rm_title)
	GM.tick()
	for _step: int in 32:
		GM.tick()
	await _sync_frames()
	title = _overlay() as HdTitleScreen
	start_button = title.find_child("StartButton", true, false) as HdSvgButton if title != null else null
	if start_button != null:
		start_button.pressed.emit()
	await _sync_frames()
	make_clapper = title.find_child("MakeButton", true, false) as HdClapperboardButton if title != null else null
	if make_clapper != null:
		make_clapper.trigger_immediate()
	for _step: int in 140:
		GM.tick()
		if GM.room == A.rm_editor:
			break
	await _sync_frames()
	_check(GM.room == A.rm_editor, "Make clapper triggers logo fall into Editor")


func _overlay() -> Control:
	var safe_area: Control = NativeUI.hd_ui.get_node("Root/SafeArea") as Control
	return safe_area.get_child(0) as Control if safe_area.get_child_count() > 0 else null


func _sync_frames() -> void:
	await get_tree().physics_frame
	await get_tree().process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL: ", message)
