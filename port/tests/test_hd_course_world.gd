extends Node

var _failures: int = 0


class MockCourseWorldService extends CourseWorldService:
	var lookup_called_with: String = ""
	var created_room_mode: String = ""
	var joined_room_code: String = ""
	var last_fetch_tab: String = ""

	func is_online() -> bool:
		return true

	func fetch_courses(
		tab: String, _query: String = "", _style_filter: String = "", _difficulty_filter: String = ""
	) -> ServiceResult:
		last_fetch_tab = tab
		var res: ServiceResult = ServiceResult.new()
		res.ok = true
		var c1: CourseSummary = CourseSummary.new()
		c1.course_id = "1QR-32B-WDG"
		c1.title = "Playable Mushroom"
		c1.author = "Mr.Elliott"
		c1.style = "SMB"
		c1.difficulty = "normal"
		c1.clear_rate = 84.6
		c1.likes = 296333
		c1.plays = 1255735
		res.courses.append(c1)
		return res

	func lookup_id(raw_code: String) -> ServiceResult:
		var code: String = normalize_id(raw_code)
		if code.length() < 6:
			return super.lookup_id(raw_code)
		lookup_called_with = code
		var res: ServiceResult = ServiceResult.new()
		res.ok = true
		var c: CourseSummary = CourseSummary.new()
		c.course_id = code
		c.title = "Mock Found Course"
		c.author = "Tester"
		res.single_course = c
		return res

	func fetch_leaderboard(_tab: String) -> ServiceResult:
		var res: ServiceResult = ServiceResult.new()
		res.ok = true
		var m1: MakerEntry = MakerEntry.new()
		m1.rank = 1
		m1.name = "MarioMakerPro"
		m1.points = 9999
		m1.clears = 420
		m1.versus_wins = 88
		res.makers.append(m1)
		return res

	func create_friend_room(mode: String, max_players: int) -> ServiceResult:
		created_room_mode = mode
		var res: ServiceResult = ServiceResult.new()
		res.ok = true
		var rm: RoomSummary = RoomSummary.new()
		rm.room_code = "RM-7788"
		rm.mode = mode
		rm.max_players = max_players
		rm.player_count = 1
		rm.status_text = "Ready"
		res.room = rm
		return res

	func join_friend_room(room_code: String) -> ServiceResult:
		joined_room_code = normalize_id(room_code)
		var res: ServiceResult = ServiceResult.new()
		res.ok = true
		var rm: RoomSummary = RoomSummary.new()
		rm.room_code = joined_room_code
		rm.mode = "versus"
		rm.max_players = 4
		rm.player_count = 2
		rm.status_text = "Joined"
		res.room = rm
		return res


func _ready() -> void:
	GM.auto_tick = false
	get_window().size = Vector2i(1152, 648)
	NativeUI.enabled_for_tests = true
	G.config.language = float(Locale.ENGLISH)
	GM.game_start(A.rm_logo)
	GM.directory_create(G.directorio)

	GM.room_goto(A.rm_title)
	_tick(34)
	await _sync_frames()

	await _test_open_from_title_and_menu()
	await _test_mock_provider_and_sub_views()
	await _test_locale_resize_and_close()

	CourseWorldService.reset_provider()
	NativeUI.close_panels()
	await _sync_frames()
	print("HD course world tests: %d failed" % _failures)
	await GM._quit_for_test(1 if _failures > 0 else 0)


func _test_open_from_title_and_menu() -> void:
	var title: HdTitleScreen = _title_overlay()
	_check(title != null, "Title mounts HdTitleScreen")
	if title == null:
		return

	(title.find_child("StartButton", true, false) as BaseButton).pressed.emit()
	await _sync_frames()
	(title.find_child("PlayButton", true, false) as HdClapperboardButton).trigger_immediate()
	await _sync_frames()
	(title.find_child("OnlineButton", true, false) as BaseButton).pressed.emit()
	await _sync_frames()

	var cw: HdCourseWorld = NativeUI.find_children("*", "HdCourseWorld", true, false)[0] as HdCourseWorld \
		if not NativeUI.find_children("*", "HdCourseWorld", true, false).is_empty() else null
	_check(cw != null and cw.is_visible_in_tree(), "OnlineButton opens HdCourseWorld hub")
	if cw == null:
		return
	for node_name: String in [
		"CoursesCard", "LeaderboardsCard", "MultiplayerCard", "EndlessCard", "BackButton",
	]:
		_check(cw.find_child(node_name, true, false) != null, "CourseWorld hub renders %s" % node_name)
	for omitted_name: String in [
		"NinjiCard", "MakerAvatarButton", "WorldRocketIcon", "IdSearchCard", "MakerProfileCard", "HeaderAvatarButton",
	]:
		_check(cw.find_child(omitted_name, true, false) == null, "%s is omitted as requested" % omitted_name)
	var back_btn: HdSvgButton = cw.find_child("BackButton", true, false) as HdSvgButton
	_check(
		back_btn != null and back_btn.texture_normal != null and back_btn.texture_normal.resource_path.ends_with("btn_world_back.svg"),
		"BackButton uses high-res btn_world_back.svg"
	)

	(cw.find_child("BackButton", true, false) as BaseButton).pressed.emit()
	await _sync_frames()
	_check(NativeUI.find_children("*", "HdCourseWorld", true, false).is_empty(), "BackButton closes HdCourseWorld")

	# Direct entry from MainMenu EndlessCard
	title.open_main_menu()
	await _sync_frames()
	var menu: HdMainMenu = title.find_child("HdMainMenu", true, false) as HdMainMenu
	_check(menu != null, "MainMenu opens")
	if menu != null:
		(menu.find_child("EndlessCard", true, false) as BaseButton).pressed.emit()
		await _sync_frames()
	cw = NativeUI.find_children("*", "HdCourseWorld", true, false)[0] as HdCourseWorld \
		if not NativeUI.find_children("*", "HdCourseWorld", true, false).is_empty() else null
	_check(cw != null and cw.current_section() == "endless", "MainMenu EndlessCard opens Endless sub-view")
	if cw != null:
		(cw.find_child("EndlessCardNormal", true, false) as BaseButton).pressed.emit()
		await _sync_frames()
		NativeUI.close_panels()
		await _sync_frames()


func _test_mock_provider_and_sub_views() -> void:
	var mock: MockCourseWorldService = MockCourseWorldService.new()
	CourseWorldService.set_provider(mock)
	_check(NativeUI.show_course_world("hub"), "show_course_world mounts hub with mock provider")
	await _sync_frames()
	var cw: HdCourseWorld = NativeUI.find_children("*", "HdCourseWorld", true, false)[0] as HdCourseWorld

	# 1. Courses view + filter modal
	(cw.find_child("CoursesCard", true, false) as BaseButton).pressed.emit()
	await _sync_frames()
	_check(cw.current_section() == "courses", "CoursesCard opens CoursesView")
	var list_box: VBoxContainer = cw.find_child("CourseListBox", true, false) as VBoxContainer
	_check(list_box != null and list_box.get_child_count() == 1, "CoursesView renders mock course card")
	var detail_btn: BaseButton = cw.find_child("CourseDetailButton", true, false) as BaseButton
	_check(detail_btn != null, "Course card renders CourseDetailButton")
	if detail_btn != null:
		detail_btn.pressed.emit()
		await _sync_frames()
		var detail_modal: Control = cw.find_child("CourseDetailModal", true, false) as Control
		_check(detail_modal != null and detail_modal.visible, "CourseDetailButton opens CourseDetailModal")
		(cw.find_child("CourseDetailCloseButton", true, false) as BaseButton).pressed.emit()
		await _sync_frames()
		_check(not detail_modal.visible, "CourseDetailCloseButton closes CourseDetailModal")
	(cw.find_child("CoursesTabNew", true, false) as BaseButton).pressed.emit()
	await _sync_frames()
	_check(mock.last_fetch_tab == "new", "CoursesTabNew fetches new arrivals")
	(cw.find_child("CoursesFilterButton", true, false) as BaseButton).pressed.emit()
	await _sync_frames()
	_check((cw.find_child("CoursesFilterModal", true, false) as Control).visible, "Filter button opens filter modal")
	(cw.find_child("CourseFilterOkButton", true, false) as BaseButton).pressed.emit()
	await _sync_frames()
	(cw.find_child("SubViewBackButton", true, false) as BaseButton).pressed.emit()
	await _sync_frames()
	_check(cw.current_section() == "hub", "SubViewBackButton returns to hub")

	# 2. CourseWorldService ID lookup boundary
	var short_res: CourseWorldService.ServiceResult = CourseWorldService.active().lookup_id("12")
	_check(not short_res.ok and short_res.message == Locale.tr_key(&"course_world.id_invalid"), "Short ID shows validation error")
	var valid_res: CourseWorldService.ServiceResult = CourseWorldService.active().lookup_id("abc-123-xyz")
	_check(mock.lookup_called_with == "ABC123XYZ", "Valid ID normalizes and calls provider lookup_id")
	_check(valid_res.ok and valid_res.single_course != null and valid_res.single_course.title == "Mock Found Course", "lookup_id returns resolved course")

	# 3. Multiplayer view
	(cw.find_child("MultiplayerCard", true, false) as BaseButton).pressed.emit()
	await _sync_frames()
	_check(cw.current_section() == "multiplayer", "MultiplayerCard opens MultiplayerView")
	(cw.find_child("CreateRoomButton", true, false) as BaseButton).pressed.emit()
	await _sync_frames()
	var mp_status: Label = cw.find_child("MultiplayerStatusLabel", true, false) as Label
	_check(mp_status.visible and mp_status.text.contains("RM-7788"), "CreateRoomButton displays created room code")
	(cw.find_child("RoomCodeInput", true, false) as LineEdit).text = "ab-99"
	(cw.find_child("JoinRoomButton", true, false) as BaseButton).pressed.emit()
	await _sync_frames()
	_check(mock.joined_room_code == "AB99", "JoinRoomButton normalizes and joins room code")
	(cw.find_child("SubViewBackButton", true, false) as BaseButton).pressed.emit()
	await _sync_frames()

	# 4. Leaderboards view
	(cw.find_child("LeaderboardsCard", true, false) as BaseButton).pressed.emit()
	await _sync_frames()
	var lb_box: VBoxContainer = cw.find_child("LeaderboardListBox", true, false) as VBoxContainer
	_check(lb_box != null and lb_box.get_child_count() == 1, "LeaderboardsView renders mock maker rank")
	(cw.find_child("SubViewBackButton", true, false) as BaseButton).pressed.emit()
	await _sync_frames()


func _test_locale_resize_and_close() -> void:
	var cw: HdCourseWorld = NativeUI.find_children("*", "HdCourseWorld", true, false)[0] as HdCourseWorld
	G.config.language = 4.0
	await _sync_frames()
	var title_lbl: Label = cw.find_child("WorldTitleLabel", true, false) as Label
	_check(title_lbl != null and title_lbl.text == "全球关卡", "WorldTitleLabel localizes to Chinese")
	G.config.language = float(Locale.ENGLISH)
	await _sync_frames()

	get_window().size = Vector2i(1600, 900)
	GM.tick()
	await _sync_frames()
	var canvas: Rect2 = HdUiFonts.canvas_rect(cw)
	var courses_card: Control = cw.find_child("CoursesCard", true, false) as Control
	var lb_card: Control = cw.find_child("LeaderboardsCard", true, false) as Control
	var grid_cx: float = (courses_card.position.x + lb_card.position.x + lb_card.size.x) * 0.5
	_check(grid_cx > canvas.position.x and grid_cx < canvas.end.x, "Hub grid stays within resized 16:9 canvas")
	get_window().size = Vector2i(1152, 648)
	GM.tick()
	await _sync_frames()

	(cw.find_child("BackButton", true, false) as BaseButton).pressed.emit()
	await _sync_frames()
	_check(NativeUI.find_children("*", "HdCourseWorld", true, false).is_empty(), "Final BackButton closes CourseWorld")


func _title_overlay() -> HdTitleScreen:
	var safe_area: Node = NativeUI.hd_ui.get_node("Root/SafeArea")
	return safe_area.get_child(0) as HdTitleScreen if safe_area.get_child_count() > 0 else null


func _tick(count: int) -> void:
	for _i: int in count:
		GM.tick()


func _sync_frames() -> void:
	await get_tree().physics_frame
	await get_tree().process_frame


func _check(condition: bool, message: String) -> bool:
	if not condition:
		_failures += 1
		printerr("FAIL: ", message)
	return condition
