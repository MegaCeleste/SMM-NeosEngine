extends Node

const LOAD_GUARDABOT = preload("res://objects/ui/obj_load_guardabot.gd")

var _failures: int = 0
var _tcp_server: TCPServer = null
var _active_peers: Array[Dictionary] = []
var _mock_url: String = ""
var _mock_courses: Array[Dictionary] = []
var _mock_docs: Dictionary = {}
var _serve_running: bool = false
var _saved_url: String = ""


func _ready() -> void:
	GM.auto_tick = false
	get_window().size = Vector2i(1152, 648)
	NativeUI.enabled_for_tests = true
	G.config.language = float(Locale.ENGLISH)
	_saved_url = G.config.course_world_url
	CourseWorldService.reset_provider()
	GM.game_start(A.rm_logo)
	GM.directory_create(G.directorio)
	_cleanup_downloaded_test_files()

	await _test_intro_globe_direct_entry()
	if OS.get_environment("SMMNE_COURSE_WORLD_URL").strip_edges().is_empty():
		await _test_offline_featured_fallback()
	await _test_live_http_server_and_modal()
	await _test_download_persistence_and_downloaded_tab()
	await _test_direct_play_restart_and_return()

	_stop_mock_server()
	_cleanup_downloaded_test_files()
	LOAD_GUARDABOT.clear_active_play()
	G.config.course_world_url = _saved_url
	CourseWorldService.reset_provider()
	NativeUI.close_panels()
	await _sync_frames(3)
	print("Course World HTTP tests: %d failed" % _failures)
	await GM._quit_for_test(1 if _failures > 0 else 0)


func _process(_delta: float) -> void:
	if _serve_running:
		_pump_mock_server()


func _test_intro_globe_direct_entry() -> void:
	GM.room_goto(A.rm_intro)
	GM.tick()
	await _sync_frames(2)
	for _step: int in 1400:
		if GM.instance_exists(A.obj_login_control):
			break
		GM.tick()
	await _sync_frames(2)
	var intro: HdIntroScreen = _overlay() as HdIntroScreen
	_check(intro != null and GM.instance_exists(A.obj_login_control), "Intro reaches login screen")
	if intro == null:
		return
	var globe: HdSvgButton = intro.find_child("GlobeButton", true, false) as HdSvgButton
	_check(globe != null and globe.is_visible_in_tree(), "Intro shows GlobeButton")
	_check(globe != null and is_equal_approx(globe.modulate.a, 1.0), "GlobeButton uses full opacity")
	_check(G.config.is_guest, "User is still guest before direct Course World entry")
	if globe != null:
		globe.pressed.emit()
	_tick(4)
	await _sync_frames(4)
	_check(GM.room == A.rm_title, "GlobeButton transitions from intro to title room")
	var cw: HdCourseWorld = _active_course_world()
	_check(cw != null and cw.is_visible_in_tree(), "GlobeButton opens HdCourseWorld without login")
	if cw != null:
		_check(cw.current_section() == "hub", "GlobeButton opens Course World hub")


func _test_offline_featured_fallback() -> void:
	# Point at an unreachable local port to exercise offline fallback.
	G.config.course_world_url = "http://127.0.0.1:1"
	CourseWorldService.reset_provider()
	var cw: HdCourseWorld = _active_course_world()
	if cw == null:
		NativeUI.show_course_world("hub")
		await _sync_frames(2)
		cw = _active_course_world()
	_check(cw != null, "Course World is active for offline fallback test")
	if cw == null:
		return
	(cw.find_child("CoursesCard", true, false) as BaseButton).pressed.emit()
	var list_box: VBoxContainer = cw.find_child("CourseListBox", true, false) as VBoxContainer
	var loaded: bool = await _wait_until(
		func() -> bool: return list_box != null and list_box.get_child_count() == 4, 240
	)
	_check(loaded, "Offline fallback displays all 4 bundled featured courses")
	var status_btn: Button = cw.find_child("ServerStatusButton", true, false) as Button
	_check(
		status_btn != null and status_btn.text == Locale.tr_key(&"course_world.status_offline_featured"),
		"Status pill shows Offline Featured when server is unreachable",
	)
	# Lookup by normalized ID with hyphens in offline fallback mode.
	var search_input: LineEdit = cw.find_child("CourseSearchInput", true, false) as LineEdit
	search_input.text = "smm-001-002"
	search_input.text_submitted.emit("smm-001-002")
	var matched: bool = await _wait_until(
		func() -> bool: return list_box != null and list_box.get_child_count() == 1, 240
	)
	_check(matched, "Offline ID lookup finds matching featured course")
	search_input.text = ""


func _test_live_http_server_and_modal() -> void:
	var live_url: String = OS.get_environment("SMMNE_COURSE_WORLD_URL").strip_edges()
	if live_url.is_empty():
		_start_mock_server()
		live_url = _mock_url
	_check(not live_url.is_empty(), "Live HTTP endpoint URL is available")
	if live_url.is_empty():
		return

	var cw: HdCourseWorld = _active_course_world()
	_check(cw != null, "Course World is active for live HTTP test")
	if cw == null:
		return
	if cw.current_section() != "courses":
		(cw.find_child("CoursesCard", true, false) as BaseButton).pressed.emit()
		await _sync_frames(2)

	var status_btn: Button = cw.find_child("ServerStatusButton", true, false) as Button
	status_btn.pressed.emit()
	await _sync_frames(2)
	var modal: HdCourseWorldServerModal = cw.find_child("ServerSettingsModal", true, false) as HdCourseWorldServerModal
	_check(modal != null and modal.visible, "ServerStatusButton opens ServerSettingsModal")
	if modal == null:
		return

	var url_input: LineEdit = modal.find_child("ServerUrlInput", true, false) as LineEdit
	url_input.text = live_url
	(modal.find_child("ServerTestButton", true, false) as BaseButton).pressed.emit()
	var test_lbl: Label = modal.find_child("ServerTestStatusLabel", true, false) as Label
	var expected_prefix: String = Locale.tr_key(&"course_world.server_test_ok").get_slice("%d", 0)
	var test_ok: bool = await _wait_until(
		func() -> bool: return test_lbl != null and test_lbl.text.contains(expected_prefix), 240
	)
	_check(test_ok, "ServerTestButton verifies live /api/v1/health endpoint")

	(modal.find_child("ServerSaveButton", true, false) as BaseButton).pressed.emit()
	await _sync_frames(4)
	_check(not modal.visible, "ServerSaveButton closes ServerSettingsModal")
	_check(G.config.course_world_url == GameConfig.normalize_course_world_url(live_url), "Server URL persisted in config")

	var list_box: VBoxContainer = cw.find_child("CourseListBox", true, false) as VBoxContainer
	var reloaded: bool = await _wait_until(
		func() -> bool:
			return status_btn.text == Locale.tr_key(&"course_world.status_online") \
				and list_box != null and list_box.get_child_count() >= 1,
		240,
	)
	_check(reloaded, "Saving live URL switches status pill to Connected and loads courses")

	# Missing course ID should report id_not_found without dropping online status.
	var search_input: LineEdit = cw.find_child("CourseSearchInput", true, false) as LineEdit
	search_input.text = "ZZZ-999-888"
	search_input.text_submitted.emit("ZZZ-999-888")
	var not_found_text: String = Locale.tr_key(&"course_world.id_not_found")
	var not_found: bool = await _wait_until(
		func() -> bool:
			if list_box == null or list_box.get_child_count() != 0:
				return false
			for lbl_node: Node in cw.find_children("*", "Label", true, false):
				var lbl: Label = lbl_node as Label
				if lbl != null and lbl.visible and lbl.text == not_found_text:
					return true
			return false,
		240,
	)
	_check(not_found, "Unknown ID displays id_not_found message")
	_check(
		status_btn.text == Locale.tr_key(&"course_world.status_online"),
		"404 lookup keeps server online status",
	)
	search_input.text = ""
	(cw.find_child("CoursesRefreshButton", true, false) as BaseButton).pressed.emit()
	await _wait_until(func() -> bool: return list_box != null and list_box.get_child_count() >= 1, 240)


func _test_download_persistence_and_downloaded_tab() -> void:
	var cw: HdCourseWorld = _active_course_world()
	if cw == null:
		return
	var list_box: VBoxContainer = cw.find_child("CourseListBox", true, false) as VBoxContainer
	_check(list_box != null and list_box.get_child_count() >= 1, "Course cards loaded before download")
	if list_box == null or list_box.get_child_count() == 0:
		return

	var first_dl_btn: Button = _find_card_button_by_id(list_box, "SMM-001-001", "CourseDownloadButton")
	_check(first_dl_btn != null and not first_dl_btn.disabled, "SMM-001-001 download button is enabled")
	if first_dl_btn != null:
		first_dl_btn.pressed.emit()
	var saved: bool = await _wait_until(
		func() -> bool: return not CourseWorldStore.find_downloaded_filename("SMM-001-001").is_empty(), 240
	)
	_check(saved, "Download saves SMM-001-001 into CourseWorldStore")
	var read_res: LevelCodecV1.Result = CourseWorldStore.read_downloaded("SMM-001-001")
	_check(read_res.succeeded(), "Downloaded course passes Schema v1 validation on read")

	(cw.find_child("CoursesTabDownloaded", true, false) as BaseButton).pressed.emit()
	var shown: bool = await _wait_until(
		func() -> bool: return _find_card_button_by_id(list_box, "SMM-001-001", "CourseDetailButton") != null, 180
	)
	_check(shown, "Downloaded tab displays saved Course World course")

	# Switch back to Popular tab for direct-play test.
	(cw.find_child("CoursesTabPopular", true, false) as BaseButton).pressed.emit()
	await _wait_until(
		func() -> bool: return _find_card_button_by_id(list_box, "SMM-001-002", "CourseActionButton") != null, 240
	)


func _test_direct_play_restart_and_return() -> void:
	var cw: HdCourseWorld = _active_course_world()
	if cw == null:
		return
	var list_box: VBoxContainer = cw.find_child("CourseListBox", true, false) as VBoxContainer
	var play_btn: Button = _find_card_button_by_id(list_box, "SMM-001-002", "CourseActionButton")
	_check(play_btn != null, "SMM-001-002 exposes direct Play button")
	if play_btn == null:
		return
	var persistent: GamePersistence = GM.instance_find(A.obj_persistent, 0) as GamePersistence
	if persistent != null:
		persistent.skip_next_room_fade = true
	play_btn.pressed.emit()
	var entered_play: bool = await _wait_until(
		func() -> bool:
			if GM.room != A.rm_guardabot_play:
				GM.tick()
			return GM.room == A.rm_guardabot_play,
		240,
	)
	_check(entered_play, "Direct Play enters rm_guardabot_play without downloading to disk")
	_tick(40)
	await _sync_frames(3)
	_check(G.apariencia == Scr.SMB3 and G.bg_level == "underground", "Direct Play loads SMB3 underground course")
	_check(GM.instance_exists(A.obj_mario) or GM.instance_exists(A.obj_marioU), "Player spawned on direct play")
	_check(not LOAD_GUARDABOT.active_play_document.is_empty(), "Active play document retained for restarts")

	# Restart must keep active_play_document intact.
	if persistent != null:
		persistent.skip_next_room_fade = true
	Scr.scr_restart(null)
	_tick(40)
	await _sync_frames(3)
	_check(GM.room == A.rm_guardabot_play, "Restart stays in rm_guardabot_play")
	_check(G.apariencia == Scr.SMB3 and G.bg_level == "underground", "Restart preserves SMB3 underground course")
	_check(GM.instance_exists(A.obj_mario) or GM.instance_exists(A.obj_marioU), "Player respawns after restart")
	_check(not LOAD_GUARDABOT.active_play_document.is_empty(), "Active play document survives room restart")

	# Leave via pause menu back to title; NativeUIShell should reopen Course World on courses section.
	var pause_obj: GMObject = GM.instance_create(0.0, 0.0, A.obj_menu_pausa)
	if persistent != null:
		persistent.skip_next_room_fade = true
	pause_obj.leave_level()
	if pause_obj != null and GM.sprite_exists(pause_obj.get("back")):
		GM.sprite_delete(pause_obj.get("back"))
	_tick(6)
	await _sync_frames(6)
	_check(GM.room == A.rm_title, "Leaving level returns to rm_title")
	_check(LOAD_GUARDABOT.active_play_document.is_empty(), "Leaving level clears active_play_document")
	var reopened: bool = await _wait_until(
		func() -> bool:
			var panel: HdCourseWorld = _active_course_world()
			return panel != null and panel.current_section() == "courses",
		120,
	)
	_check(reopened, "Leaving Course World play reopens Courses view")


func _find_card_button_by_id(list_box: VBoxContainer, display_id: String, target_btn_name: String) -> Button:
	if list_box == null:
		return null
	for card: Node in list_box.get_children():
		var id_btn: Button = card.find_child("CourseDetailButton", true, false) as Button
		if id_btn != null and id_btn.text == display_id:
			return card.find_child(target_btn_name, true, false) as Button
	return null


func _start_mock_server() -> void:
	_mock_courses.clear()
	_mock_docs.clear()
	for fname: String in FeaturedCourseCatalog.BUILTIN_FILES:
		var path: String = FeaturedCourseCatalog.FEATURED_DIR.path_join(fname)
		var decoded: LevelCodecV1.Result = LevelCodecV1.read(path)
		if not decoded.succeeded():
			continue
		var meta: Dictionary = decoded.document.get("meta", {})
		var settings: Dictionary = decoded.document.get("settings", {})
		var display_id: String = CourseWorldStore.format_display_id(str(meta.get("course_world_id", "")))
		var norm_id: String = CourseWorldStore.normalize_id(display_id)
		var plays: int = maxi(0, int(meta.get("plays", 0)))
		var clears: int = maxi(0, int(meta.get("clears", 0)))
		var summary: Dictionary = {
			"course_id": norm_id,
			"display_id": display_id,
			"title": str(meta.get("title", fname)),
			"author": str(meta.get("author", "SMMNE")),
			"description": str(meta.get("description", "")),
			"style": str(settings.get("game_style", "smw")).to_upper(),
			"theme": str(settings.get("theme", "ground")).to_lower(),
			"difficulty": str(meta.get("difficulty", "normal")).to_lower(),
			"tags": meta.get("tags", []),
			"likes": maxi(0, int(meta.get("likes", 0))),
			"plays": plays,
			"clears": clears,
			"clear_rate": snappedf(float(clears) / float(plays) * 100.0, 0.01) if plays > 0 else 0.0,
			"world_record_ms": maxi(0, int(meta.get("world_record_ms", 0))),
			"created_utc": str(meta.get("created_utc", "")),
		}
		_mock_courses.append(summary)
		_mock_docs[norm_id] = decoded.document

	_tcp_server = TCPServer.new()
	var err: Error = _tcp_server.listen(0, "127.0.0.1")
	if err == OK:
		_mock_url = "http://127.0.0.1:%d" % _tcp_server.get_local_port()
		_serve_running = true
	else:
		printerr("Failed to start loopback test server: ", error_string(err))


func _stop_mock_server() -> void:
	_serve_running = false
	for entry: Dictionary in _active_peers:
		var peer: StreamPeerTCP = entry["peer"] as StreamPeerTCP
		if peer != null:
			peer.disconnect_from_host()
	_active_peers.clear()
	if _tcp_server != null:
		_tcp_server.stop()
		_tcp_server = null


func _pump_mock_server() -> void:
	if _tcp_server == null or not _tcp_server.is_listening():
		return
	while _tcp_server.is_connection_available():
		var incoming: StreamPeerTCP = _tcp_server.take_connection()
		if incoming != null:
			_active_peers.append({
				"peer": incoming,
				"buf": "",
				"responded": false,
				"close_at_ms": 0,
			})
	var now_ms: int = Time.get_ticks_msec()
	var idx: int = _active_peers.size() - 1
	while idx >= 0:
		var entry: Dictionary = _active_peers[idx]
		var peer: StreamPeerTCP = entry["peer"] as StreamPeerTCP
		if peer == null:
			_active_peers.remove_at(idx)
			idx -= 1
			continue
		peer.poll()
		var status: StreamPeerTCP.Status = peer.get_status()
		if not bool(entry["responded"]):
			if status == StreamPeerTCP.STATUS_ERROR or status == StreamPeerTCP.STATUS_NONE:
				peer.disconnect_from_host()
				_active_peers.remove_at(idx)
				idx -= 1
				continue
			var available: int = peer.get_available_bytes()
			if available > 0:
				var chunk: String = peer.get_utf8_string(available)
				var buf: String = str(entry["buf"]) + chunk
				entry["buf"] = buf
				if buf.contains("\r\n\r\n") or buf.contains("\n\n"):
					_handle_mock_request(peer, buf)
					entry["responded"] = true
					entry["close_at_ms"] = now_ms + 500
		else:
			if status != StreamPeerTCP.STATUS_CONNECTED or now_ms >= int(entry["close_at_ms"]):
				peer.disconnect_from_host()
				_active_peers.remove_at(idx)
		idx -= 1


func _handle_mock_request(peer: StreamPeerTCP, req_text: String) -> void:
	var first_line: String = req_text.get_slice("\n", 0).strip_edges()
	var parts: PackedStringArray = first_line.split(" ")
	if parts.size() < 2:
		_send_http_json(peer, 400, {"ok": false, "error": "Bad request"})
		return
	var target: String = parts[1]
	var path: String = target.get_slice("?", 0).trim_suffix("/")
	if path == "/api/v1/health":
		_send_http_json(peer, 200, {
			"ok": true,
			"service": "smmne-course-world",
			"version": 1,
			"course_count": _mock_courses.size(),
		})
		return
	if path == "/api/v1/courses":
		_send_http_json(peer, 200, {
			"ok": true,
			"courses": _mock_courses,
			"total": _mock_courses.size(),
		})
		return
	if path.begins_with("/api/v1/courses/"):
		var rest: String = path.substr("/api/v1/courses/".length())
		var segs: PackedStringArray = rest.split("/", false)
		if segs.size() >= 1:
			var code: String = CourseWorldStore.normalize_id(segs[0].uri_decode())
			var found: Dictionary = _find_mock_course(code)
			if found.is_empty():
				_send_http_json(peer, 404, {"ok": false, "error": "Course not found."})
				return
			if segs.size() == 2 and segs[1] == "download":
				found["plays"] = int(found["plays"]) + 1
				_send_http_json(peer, 200, {
					"ok": true,
					"course": found,
					"document": _mock_docs.get(code, {}),
				})
				return
			_send_http_json(peer, 200, {"ok": true, "course": found})
			return
	_send_http_json(peer, 404, {"ok": false, "error": "Endpoint not found."})


func _find_mock_course(code: String) -> Dictionary:
	for entry: Dictionary in _mock_courses:
		if str(entry["course_id"]) == code:
			return entry
	return {}


func _send_http_json(peer: StreamPeerTCP, status_code: int, payload: Dictionary) -> void:
	var body: PackedByteArray = JSON.stringify(payload).to_utf8_buffer()
	var reason: String = "OK" if status_code == 200 else ("Not Found" if status_code == 404 else "Error")
	var header: String = (
		"HTTP/1.1 %d %s\r\n" % [status_code, reason]
		+ "Content-Type: application/json; charset=utf-8\r\n"
		+ "Content-Length: %d\r\n" % body.size()
		+ "Connection: close\r\n\r\n"
	)
	peer.put_data(header.to_utf8_buffer())
	peer.put_data(body)


func _cleanup_downloaded_test_files() -> void:
	for course_id: String in ["SMM-001-001", "SMM-001-002", "SMM-001-003", "SMM-001-004"]:
		CourseWorldStore.remove_downloaded(course_id)


func _active_course_world() -> HdCourseWorld:
	var matches: Array[Node] = NativeUI.find_children("*", "HdCourseWorld", true, false)
	return matches[0] as HdCourseWorld if not matches.is_empty() else null


func _overlay() -> Control:
	var safe_area: Control = NativeUI.hd_ui.get_node("Root/SafeArea") as Control
	return safe_area.get_child(0) as Control if safe_area.get_child_count() > 0 else null


func _wait_until(predicate: Callable, max_frames: int) -> bool:
	var timeout_ms: int = maxi(4000, max_frames * 30)
	var deadline: int = Time.get_ticks_msec() + timeout_ms
	while Time.get_ticks_msec() < deadline:
		if predicate.call():
			return true
		if _serve_running:
			_pump_mock_server()
		await get_tree().process_frame
	return bool(predicate.call())


func _tick(count: int) -> void:
	for _i: int in count:
		GM.tick()


func _sync_frames(count: int) -> void:
	for _i: int in count:
		await get_tree().physics_frame
		await get_tree().process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL: ", message)
