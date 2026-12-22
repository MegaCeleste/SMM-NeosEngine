extends Node

const LEVEL: String = "hd-coursebot-test.smmne.json"
const LEGACY: String = "hd-coursebot-legacy.swe"
const SHEET_EN: Texture2D = preload("res://ui/assets/coursebot/tag_stamps/sheet.png")
const SHEET_ZH: Texture2D = preload("res://ui/assets/coursebot/tag_stamps/sheet_zh.png")
const LOAD_GUARDABOT = preload("res://objects/ui/obj_load_guardabot.gd")
const TEST_DOWNLOAD_IDS: Array[String] = ["SMM-001-001", "SMM-001-002"]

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

	_cleanup_downloaded_levels()
	LOAD_GUARDABOT.clear_active_play()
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
	_cleanup_downloaded_levels()
	LOAD_GUARDABOT.clear_active_play()


func _cleanup_downloaded_levels() -> void:
	for course_id: String in TEST_DOWNLOAD_IDS:
		CourseWorldStore.remove_downloaded(course_id)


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

	await _verify_downloaded_tab(browser)


func _verify_downloaded_tab(browser: NativeLevelBrowser) -> void:
	var local_tab: Button = browser.find_child("LocalTab", true, false) as Button
	var downloaded_tab: Button = browser.find_child("DownloadedTab", true, false) as Button
	var empty_label: Label = browser.find_child("EmptyLabel", true, false) as Label
	var detail_view: Control = browser.find_child("DetailView", true, false) as Control
	var play_btn: Button = browser.find_child("PlayButton", true, false) as Button
	var edit_btn: Button = browser.find_child("EditButton", true, false) as Button
	var delete_btn: Button = browser.find_child("DeleteButton", true, false) as Button
	_check(browser.active_tab() == "local", "Coursebot defaults to Local tab")

	# Switch to an empty Downloaded tab first.
	downloaded_tab.pressed.emit()
	await _sync_frames()
	_check(browser.active_tab() == "downloaded", "DownloadedTab switches active tab to downloaded")
	_check(browser.find_child("CourseCard_0", true, false) == null, "Empty downloaded tab shows no cards")
	_check(
		empty_label != null and empty_label.visible
		and empty_label.text == Locale.tr_key(&"course_world.empty_downloaded"),
		"Empty downloaded tab displays empty_downloaded message",
	)
	_check(
		play_btn.disabled and edit_btn.disabled and delete_btn.disabled,
		"Empty downloaded tab disables Play, Edit, and Delete",
	)

	# Save two featured courses locally and reload via tab switching.
	for course_id: String in TEST_DOWNLOAD_IDS:
		var doc: Dictionary = FeaturedCourseCatalog.get_document(course_id)
		var err_msg: String = CourseWorldStore.save_downloaded(course_id, doc)
		_check(err_msg.is_empty(), "Featured course %s saves cleanly to CourseWorldStore" % course_id)

	local_tab.pressed.emit()
	await _sync_frames()
	_check(
		browser.active_tab() == "local" and browser.find_child("CourseCard_0", true, false) != null,
		"LocalTab restores local course cards",
	)

	downloaded_tab.pressed.emit()
	await _sync_frames()
	var local_style: StyleBoxFlat = local_tab.get_theme_stylebox("normal") as StyleBoxFlat
	var dl_style: StyleBoxFlat = downloaded_tab.get_theme_stylebox("normal") as StyleBoxFlat
	_check(
		local_style != null and local_style.bg_color.is_equal_approx(NativeLevelBrowser.TAB_INACTIVE_BG),
		"LocalTab shows inactive style when DownloadedTab is active",
	)
	_check(
		dl_style != null and dl_style.bg_color.is_equal_approx(NativeLevelBrowser.TAB_ACTIVE_BG),
		"DownloadedTab shows active style when selected",
	)
	var dl_card0: HdCoursebotCard = browser.find_child("CourseCard_0", true, false) as HdCoursebotCard
	var dl_card1: HdCoursebotCard = browser.find_child("CourseCard_1", true, false) as HdCoursebotCard
	_check(dl_card0 != null and dl_card1 != null, "DownloadedTab lists both downloaded courses")
	if dl_card0 == null or dl_card1 == null:
		return
	_check(dl_card0.course_title == "Mushroom Plains", "Downloaded card displays saved course title")

	# Detail view is read-only for Edit while allowing Play and Delete.
	dl_card0.pressed.emit()
	await _sync_frames()
	_check(detail_view.visible, "Clicking downloaded card opens detail view")
	_check(edit_btn.disabled, "EditButton is disabled for downloaded courses")
	_check(not play_btn.disabled and not delete_btn.disabled, "PlayButton and DeleteButton are enabled")

	# Switching tabs closes any open detail view.
	local_tab.pressed.emit()
	await _sync_frames()
	_check(not detail_view.visible and browser.active_tab() == "local", "Switching tab closes open detail view")
	_check(not edit_btn.disabled, "EditButton re-enables for local v1 courses")

	# Delete second downloaded course via confirmation dialog.
	downloaded_tab.pressed.emit()
	await _sync_frames()
	dl_card1 = browser.find_child("CourseCard_1", true, false) as HdCoursebotCard
	_check(dl_card1 != null, "Second downloaded card is still present before delete")
	if dl_card1 != null:
		dl_card1.pressed.emit()
		await _sync_frames()
		delete_btn.pressed.emit()
		var dialog: ConfirmationDialog = browser.find_children("*", "ConfirmationDialog", true, false)[0]
		dialog.hide()
		dialog.confirmed.emit()
		await _sync_frames()
	_check(
		CourseWorldStore.find_downloaded_filename("SMM-001-002").is_empty(),
		"Confirming delete removes downloaded course from store",
	)
	_check(
		browser.find_child("CourseCard_0", true, false) != null
		and browser.find_child("CourseCard_1", true, false) == null,
		"Downloaded grid refreshes after deleting one course",
	)

	# Launch play from DownloadedTab and verify restart safety.
	var persistent: GamePersistence = GM.instance_find(A.obj_persistent, 0) as GamePersistence
	if persistent != null:
		persistent.skip_next_room_fade = true
	dl_card0 = browser.find_child("CourseCard_0", true, false) as HdCoursebotCard
	if dl_card0 == null:
		return
	dl_card0.pressed.emit()
	await _sync_frames()
	play_btn.pressed.emit()
	for _i: int in 40:
		if GM.room == A.rm_guardabot_play:
			break
		GM.tick()
	for _i: int in 40:
		GM.tick()
	await _sync_frames()
	_check(GM.room == A.rm_guardabot_play, "Playing downloaded course enters rm_guardabot_play")
	_check(
		LOAD_GUARDABOT.active_play_directory == CourseWorldStore.downloaded_dir(),
		"Playing downloaded course sets active_play_directory",
	)
	_check(G.apariencia == Scr.SMB and G.bg_level == "ground", "Downloaded course loads SMB ground level")
	_check(GM.instance_exists(A.obj_mario) or GM.instance_exists(A.obj_marioU), "Player spawns in downloaded course")

	if persistent != null:
		persistent.skip_next_room_fade = true
	Scr.scr_restart(null)
	for _i: int in 40:
		GM.tick()
	await _sync_frames()
	_check(GM.room == A.rm_guardabot_play, "Restart stays in rm_guardabot_play for downloaded course")
	_check(
		GM.instance_exists(A.obj_mario) or GM.instance_exists(A.obj_marioU),
		"Player respawns after restart in downloaded course",
	)
	_check(
		LOAD_GUARDABOT.active_play_directory == CourseWorldStore.downloaded_dir(),
		"active_play_directory persists across restart",
	)

	if persistent != null:
		persistent.skip_next_room_fade = true
	GM.room_goto(A.rm_title)
	for _i: int in 10:
		GM.tick()
	await _sync_frames()
	_check(LOAD_GUARDABOT.active_play_directory.is_empty(), "Leaving play clears active_play_directory")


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
