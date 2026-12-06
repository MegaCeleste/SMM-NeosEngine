extends Node

const LEVEL: String = "hd-coursebot-test.smmne.json"
const LEGACY: String = "hd-coursebot-legacy.swe"
const SHEET_EN: Texture2D = preload("res://ui/assets/coursebot/tag_stamps/sheet.png")
const SHEET_ZH: Texture2D = preload("res://ui/assets/coursebot/tag_stamps/sheet_zh.png")

var _failures: int = 0


func _ready() -> void:
	GM.auto_tick = false
	get_window().size = Vector2i(1152, 648)
	NativeUI.enabled_for_tests = true
	GM.game_start(A.rm_logo)
	G.config.language = float(Locale.ENGLISH)
	var persistent: GamePersistence = GM.instance_find(A.obj_persistent, 0) as GamePersistence
	if persistent != null:
		persistent.alarm[4] = -1.0
	await _sync_frames()

	if _prepare_levels():
		await _verify_coursebot()
		_cleanup_levels()

	NativeUI.close_panels()
	await _sync_frames()
	print("HD Coursebot tests: %d failed" % _failures)
	await GM._quit_for_test(1 if _failures > 0 else 0)


func _prepare_levels() -> bool:
	var directory: String = GM._fix_path(G.editor.levels_directory)
	var source: String = ProjectSettings.globalize_path("res://").path_join("../docs/samples/3.5.1level1.swe")
	var result: LevelCodecV1.Result = LegacySweImporter.read(source, G.editor.drez)
	_check(result.succeeded(), "Sample level reads cleanly")
	if not result.succeeded():
		return false
	GM.directory_create(G.editor.levels_directory)
	result.document["meta"]["title"] = "Coursebot Vector Test"
	result.document["meta"]["author"] = "Coursebot Maker"
	result.document["meta"]["description"] = "Tagged course for Coursebot UI-2 verification"
	result.document["meta"]["date"] = "2026/12/06"
	result.document["meta"]["time"] = "13:37"
	result.document["meta"]["tags"] = [2, 8]
	var written: bool = LevelCodecV1.write(directory.path_join(LEVEL), result.document).is_empty()
	var copied: bool = DirAccess.copy_absolute(source, directory.path_join(LEGACY)) == OK
	_check(written and copied, "Both v1 and legacy levels are staged")
	return written and copied


func _cleanup_levels() -> void:
	var directory: String = GM._fix_path(G.editor.levels_directory)
	for filename: String in [LEVEL, LEGACY]:
		var full: String = directory.path_join(filename)
		if FileAccess.file_exists(full):
			DirAccess.remove_absolute(full)


func _verify_coursebot() -> void:
	GM.room_goto(A.rm_guardabot)
	GM.tick()
	await _sync_frames()

	var browser: NativeLevelBrowser = _visible_browser()
	_check(browser != null, "Guardabot room mounts NativeLevelBrowser")
	if browser == null:
		return
	_check(browser.is_full_viewport(), "Coursebot browser uses full viewport layout")
	_check(
		browser.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS,
		"Coursebot browser sets linear mipmap texture filtering",
	)

	var head: HdCoursebotHead = browser.find_child("CoursebotHead", true, false) as HdCoursebotHead
	_check(head != null and not head.is_cover_closed(), "Coursebot head starts with shutters open")

	var frame: HdNinePatch = browser.find_child("WindowFrame", true, false) as HdNinePatch
	_check(frame != null and frame.texture != null, "Coursebot window uses HdNinePatch frame")

	var card0: HdCoursebotCard = browser.find_child("CourseCard_0", true, false) as HdCoursebotCard
	var card1: HdCoursebotCard = browser.find_child("CourseCard_1", true, false) as HdCoursebotCard
	_check(card0 != null and card1 != null, "Course cards are populated for both levels")
	if card0 == null:
		return
	_check(card0.tag_index == 2, "Primary tag index is resolved onto the course card")

	card0.grab_focus()
	await _sync_frames()
	_check(not card0.is_hovered(), "grab_focus alone does not mark a card as hovered")

	var detail_view: Control = browser.find_child("DetailView", true, false) as Control
	_check(detail_view != null and not detail_view.visible, "Detail overlay is hidden before selecting a card")

	card0.pressed.emit()
	await _sync_frames()
	_check(detail_view != null and detail_view.visible, "Clicking a card opens the detail overlay")
	_check(head != null and head.is_cover_closed(), "Opening detail view closes Coursebot head shutters")
	_check(HdCoursebotStamps.localized_sheet() == SHEET_EN, "English locale resolves English stamp sheet")

	G.config.language = 4.0
	await _sync_frames()
	_check(HdCoursebotStamps.localized_sheet() == SHEET_ZH, "Chinese locale resolves Chinese stamp sheet")
	var play_btn: Button = browser.find_child("PlayButton", true, false) as Button
	_check(play_btn != null and play_btn.text == "游玩", "Play button localizes in place")
	var local_tab: Button = browser.find_child("LocalTab", true, false) as Button
	_check(local_tab != null and local_tab.text == "自己的关卡", "Coursebot tab localizes in place")
	G.config.language = float(Locale.ENGLISH)
	await _sync_frames()

	get_window().size = Vector2i(1600, 900)
	GM.tick()
	await _sync_frames()
	await _sync_frames()
	var stage: Control = browser.find_child("CoursebotStage", true, false) as Control
	var expected_canvas: Rect2 = HdUiFonts.canvas_rect(browser)
	_check(
		stage != null and stage.get_rect().is_equal_approx(expected_canvas),
		"Coursebot stage scales cleanly to 16:9 canvas on resize",
	)
	get_window().size = Vector2i(1152, 648)
	GM.tick()
	await _sync_frames()

	var close_btn: HdSvgButton = browser.find_child("DetailCloseButton", true, false) as HdSvgButton
	_check(close_btn != null, "Detail close button exists")
	if close_btn != null:
		close_btn.pressed.emit()
		await _sync_frames()
	_check(detail_view != null and not detail_view.visible, "Detail close hides the detail overlay")
	_check(head != null and not head.is_cover_closed(), "Closing detail opens Coursebot head shutters")

	var menu_btn: HdSvgButton = browser.find_child("MenuButton", true, false) as HdSvgButton
	if menu_btn != null:
		menu_btn.pressed.emit()
		await _sync_frames()
	var main_menu: HdMainMenu = browser.find_child("HdMainMenu", true, false) as HdMainMenu
	_check(main_menu != null and main_menu.is_visible_in_tree(), "Coursebot menu button opens HdMainMenu")
	if main_menu != null:
		main_menu.closed.emit()
		await _sync_frames()


func _visible_browser() -> NativeLevelBrowser:
	for node: Node in NativeUI.find_children("*", "NativeLevelBrowser", true, false):
		var browser: NativeLevelBrowser = node as NativeLevelBrowser
		if browser != null and browser.is_visible_in_tree():
			return browser
	return null


func _sync_frames() -> void:
	await get_tree().physics_frame
	await get_tree().process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL: ", message)
