extends Node

const LEVEL_FILE: String = "cw-upload-test.smmne.json"
const LEGACY_FILE: String = "cw-upload-legacy.swe"

var _failures: int = 0
var _tcp_server: TCPServer = null
var _active_peers: Array[Dictionary] = []
var _mock_url: String = ""
var _mock_status: int = 201
var _serve_running: bool = false
var _saved_url: String = ""
var _last_upload_body: String = ""


func _ready() -> void:
	GM.auto_tick = false
	get_window().size = Vector2i(1152, 648)
	NativeUI.enabled_for_tests = true
	G.config.language = float(Locale.ENGLISH)
	_saved_url = G.config.course_world_url
	CourseWorldService.reset_provider()
	GM.game_start(A.rm_logo)
	var persistent: GamePersistence = GM.instance_find(A.obj_persistent, 0) as GamePersistence
	if persistent != null:
		persistent.alarm[4] = -1.0
		persistent.skip_next_room_fade = true
	GM.directory_create(G.editor.levels_directory)
	await _sync_frames(2)

	_cleanup_test_files()
	_test_clear_check_hash_invalidation()
	if _stage_test_levels():
		await _test_upload_button_gating_and_clear_check_flow()
		await _test_upload_http_responses()
		_cleanup_test_files()

	_stop_mock_server()
	G.config.course_world_url = _saved_url
	CourseWorldService.reset_provider()
	NativeUI.close_panels()
	await _sync_frames(3)
	print("Course World upload tests: %d failed" % _failures)
	await GM._quit_for_test(1 if _failures > 0 else 0)


func _process(_delta: float) -> void:
	if _serve_running:
		_pump_mock_server()


func _test_clear_check_hash_invalidation() -> void:
	var doc: Dictionary = FeaturedCourseCatalog.get_document("SMM-001-001")
	_check(not doc.is_empty(), "Loaded featured fixture for clear-check hash tests")
	if doc.is_empty():
		return
	var base_hash: String = CourseClearCheck.content_sha256(doc)
	_check(base_hash.length() == 64, "content_sha256 produces a 64-char hex SHA-256")
	_check(not CourseClearCheck.is_cleared(doc), "Uncleared document fails is_cleared")

	var cleared: Dictionary = CourseClearCheck.mark_cleared(doc)
	_check(CourseClearCheck.is_cleared(cleared), "mark_cleared passes is_cleared")

	# Editing only metadata must keep the clear check valid.
	var meta_edited: Dictionary = cleared.duplicate(true)
	(meta_edited["meta"] as Dictionary)["title"] = "Renamed Course"
	(meta_edited["meta"] as Dictionary)["description"] = "Updated description only"
	_check(
		CourseClearCheck.content_sha256(meta_edited) == base_hash,
		"Metadata-only edit preserves content_sha256",
	)
	_check(CourseClearCheck.is_cleared(meta_edited), "Metadata-only edit keeps clear check valid")

	# Modifying playable tiles must invalidate the clear check.
	var tile_edited: Dictionary = cleared.duplicate(true)
	var tiles: Array = tile_edited["tiles"]
	tiles.append({"x": 96, "y": 352, "variant": 0})
	_check(not CourseClearCheck.is_cleared(tile_edited), "Tile modification invalidates clear check")


func _stage_test_levels() -> bool:
	var dir_path: String = GM._fix_path(G.editor.levels_directory)
	var doc: Dictionary = FeaturedCourseCatalog.get_document("SMM-001-001")
	if doc.is_empty():
		_check(false, "Featured fixture SMM-001-001 available")
		return false
	var meta: Dictionary = (doc.get("meta", {}) as Dictionary).duplicate(true)
	meta["title"] = "CW4 Upload Test"
	meta["author"] = "TestMaker"
	meta["description"] = "Testing clear check and Course World upload."
	meta.erase("course_world_id")
	meta.erase(CourseClearCheck.META_HASH_KEY)
	meta.erase(CourseClearCheck.META_CLEARED_UTC_KEY)
	doc["meta"] = meta
	var write_err: String = LevelCodecV1.write(dir_path.path_join(LEVEL_FILE), doc)
	var sample_swe: String = ProjectSettings.globalize_path("res://").path_join("../docs/samples/3.5.1level1.swe")
	var swe_err: Error = DirAccess.copy_absolute(sample_swe, dir_path.path_join(LEGACY_FILE))
	_check(write_err.is_empty() and swe_err == OK, "Staged v1 and legacy levels for upload tests")
	return write_err.is_empty() and swe_err == OK


func _cleanup_test_files() -> void:
	var dir_path: String = GM._fix_path(G.editor.levels_directory)
	for fname: String in [LEVEL_FILE, LEGACY_FILE]:
		var full: String = dir_path.path_join(fname)
		if FileAccess.file_exists(full):
			DirAccess.remove_absolute(full)
	CourseWorldStore.remove_downloaded("SMM-001-001")


func _test_upload_button_gating_and_clear_check_flow() -> void:
	GM.room_goto(A.rm_guardabot)
	GM.tick()
	await _sync_frames(2)

	var browser: NativeLevelBrowser = _visible_browser()
	_check(browser != null, "Guardabot opens NativeLevelBrowser")
	if browser == null:
		return

	var upload_btn: Button = browser.find_child("UploadButton", true, false) as Button
	_check(upload_btn != null, "Coursebot detail view exposes UploadButton")
	if upload_btn == null:
		return

	# Select the v1 course and verify UploadButton is enabled.
	var v1_idx: int = _find_list_index(browser, LEVEL_FILE)
	_check(v1_idx >= 0, "Staged v1 level appears in LocalTab")
	if v1_idx < 0:
		return
	var card_v1: HdCoursebotCard = browser.find_child("CourseCard_%d" % v1_idx, true, false) as HdCoursebotCard
	card_v1.pressed.emit()
	await _sync_frames(2)
	_check(not upload_btn.disabled, "UploadButton enabled for local .smmne.json course")

	# Legacy .swe must disable UploadButton.
	var swe_idx: int = _find_list_index(browser, LEGACY_FILE)
	if swe_idx >= 0:
		(browser.find_child("DetailCloseButton", true, false) as BaseButton).pressed.emit()
		await _sync_frames(1)
		(browser.find_child("CourseCard_%d" % swe_idx, true, false) as HdCoursebotCard).pressed.emit()
		await _sync_frames(1)
		_check(upload_btn.disabled, "UploadButton disabled for legacy .swe file")
		(browser.find_child("DetailCloseButton", true, false) as BaseButton).pressed.emit()
		await _sync_frames(1)

	# DownloadedTab must disable UploadButton.
	var doc_dl: Dictionary = FeaturedCourseCatalog.get_document("SMM-001-001")
	CourseWorldStore.save_downloaded("SMM-001-001", doc_dl)
	(browser.find_child("DownloadedTab", true, false) as BaseButton).pressed.emit()
	await _sync_frames(2)
	var dl_card: HdCoursebotCard = browser.find_child("CourseCard_0", true, false) as HdCoursebotCard
	if dl_card != null:
		dl_card.pressed.emit()
		await _sync_frames(1)
		_check(upload_btn.disabled, "UploadButton disabled in DownloadedTab")
	(browser.find_child("LocalTab", true, false) as BaseButton).pressed.emit()
	await _sync_frames(2)

	# Open UploadModal on the uncleared v1 course.
	card_v1 = browser.find_child("CourseCard_%d" % _find_list_index(browser, LEVEL_FILE), true, false) as HdCoursebotCard
	card_v1.pressed.emit()
	await _sync_frames(1)
	upload_btn.pressed.emit()
	await _sync_frames(2)

	var modal: HdCoursebotUploadModal = browser.find_child("UploadModal", true, false) as HdCoursebotUploadModal
	_check(modal != null and modal.visible, "UploadButton opens HdCoursebotUploadModal")
	if modal == null:
		return
	var submit_btn: Button = modal.find_child("UploadSubmitButton", true, false) as Button
	var clear_btn: Button = modal.find_child("UploadClearCheckButton", true, false) as Button
	_check(submit_btn != null and submit_btn.disabled, "Submit button is disabled before clear check")

	# Launch Clear Check play.
	var persistent: GamePersistence = GM.instance_find(A.obj_persistent, 0) as GamePersistence
	if persistent != null:
		persistent.skip_next_room_fade = true
	clear_btn.pressed.emit()
	_tick(10)
	await _sync_frames(2)
	_check(GM.room == A.rm_guardabot_play, "Clear check launches rm_guardabot_play")

	# Trigger single-player goal creation (same path as flagpole, axe, goal card, goal gate).
	GM.instance_create(160.0, 320.0, A.obj_player_goal_smb1)
	await _sync_frames(2)

	var dir_path: String = GM._fix_path(G.editor.levels_directory)
	var after_clear: LevelCodecV1.Result = LevelCodecV1.read(dir_path.path_join(LEVEL_FILE))
	_check(
		after_clear.succeeded() and CourseClearCheck.is_cleared(after_clear.document),
		"Reaching goal persists valid clear_check_sha256 to local course",
	)

	# Return to Coursebot: UploadModal should auto-open with Submit enabled.
	if persistent != null:
		persistent.skip_next_room_fade = true
	GM.room_goto(A.rm_guardabot)
	_tick(4)
	await _sync_frames(3)
	browser = _visible_browser()
	_check(browser != null, "Returned to Coursebot after clear check")
	if browser == null:
		return
	modal = browser.find_child("UploadModal", true, false) as HdCoursebotUploadModal
	_check(modal != null and modal.visible, "UploadModal auto-opens after successful clear check")
	submit_btn = modal.find_child("UploadSubmitButton", true, false) as Button
	_check(submit_btn != null and not submit_btn.disabled, "Submit button is enabled after clear check")


func _test_upload_http_responses() -> void:
	var live_url: String = OS.get_environment("SMMNE_COURSE_WORLD_URL").strip_edges()
	var using_external: bool = not live_url.is_empty()
	if not using_external:
		_start_mock_server()
		live_url = _mock_url

	var browser: NativeLevelBrowser = _visible_browser()
	if browser == null:
		return
	var modal: HdCoursebotUploadModal = browser.find_child("UploadModal", true, false) as HdCoursebotUploadModal
	if modal == null:
		return
	var submit_btn: Button = modal.find_child("UploadSubmitButton", true, false) as Button
	var status_lbl: Label = modal.find_child("UploadStatusLabel", true, false) as Label

	# 1. Successful 201 upload.
	G.config.course_world_url = live_url
	CourseWorldService.reset_provider()
	_mock_status = 201
	submit_btn.pressed.emit()
	var expected_ok_prefix: String = Locale.tr_key(&"course_world.upload_success").get_slice("%s", 0)
	var uploaded: bool = await _wait_until(
		func() -> bool: return status_lbl != null and status_lbl.text.contains(expected_ok_prefix), 240
	)
	_check(uploaded, "Upload submits POST /api/v1/courses and displays returned Course ID")

	var dir_path: String = GM._fix_path(G.editor.levels_directory)
	var saved_after: LevelCodecV1.Result = LevelCodecV1.read(dir_path.path_join(LEVEL_FILE))
	_check(
		saved_after.succeeded()
		and not str((saved_after.document.get("meta", {}) as Dictionary).get("course_world_id", "")).is_empty(),
		"Uploaded course_world_id persists in local .smmne.json",
	)
	_check(
		saved_after.succeeded() and CourseClearCheck.is_cleared(saved_after.document),
		"Persisting uploaded course_world_id keeps clear check valid",
	)

	if using_external:
		return

	# 2. Read-only 403 error.
	_mock_status = 403
	submit_btn.pressed.emit()
	var ro_ok: bool = await _wait_until(
		func() -> bool: return status_lbl.text == Locale.tr_key(&"course_world.upload_read_only"), 240
	)
	_check(ro_ok, "HTTP 403 maps to upload_read_only message")

	# 3. Payload too large 413 error.
	_mock_status = 413
	submit_btn.pressed.emit()
	var big_ok: bool = await _wait_until(
		func() -> bool: return status_lbl.text == Locale.tr_key(&"course_world.upload_too_large"), 240
	)
	_check(big_ok, "HTTP 413 maps to upload_too_large message")

	# 4. Unreachable server offline message.
	G.config.course_world_url = "http://127.0.0.1:1"
	CourseWorldService.reset_provider()
	submit_btn.pressed.emit()
	var off_ok: bool = await _wait_until(
		func() -> bool: return status_lbl.text == Locale.tr_key(&"course_world.upload_offline"), 240
	)
	_check(off_ok, "Unreachable server maps to upload_offline message")


func _find_list_index(browser: NativeLevelBrowser, filename: String) -> int:
	var list_node: ItemList = browser.find_child("HiddenLevelList", true, false) as ItemList
	if list_node == null:
		return -1
	var stem: String = LevelFiles.title_of(filename)
	for i: int in list_node.item_count:
		if list_node.get_item_text(i).begins_with(stem + " ["):
			return i
	return -1


func _visible_browser() -> NativeLevelBrowser:
	for node: Node in NativeUI.find_children("*", "NativeLevelBrowser", true, false):
		var browser: NativeLevelBrowser = node as NativeLevelBrowser
		if browser != null and browser.is_visible_in_tree():
			return browser
	return null


func _start_mock_server() -> void:
	_tcp_server = TCPServer.new()
	var err: Error = _tcp_server.listen(0, "127.0.0.1")
	if err == OK:
		_mock_url = "http://127.0.0.1:%d" % _tcp_server.get_local_port()
		_serve_running = true
	else:
		printerr("Failed to start loopback upload test server: ", error_string(err))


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
				"buf": PackedByteArray(),
				"responded": false,
				"close_at_ms": 0,
			})
	var now_ms: int = Time.get_ticks_msec()
	var idx: int = _active_peers.size() - 1
	while idx >= 0:
		var entry: Dictionary = _active_peers[idx]
		var peer: StreamPeerTCP = entry["peer"] as StreamPeerTCP
		peer.poll()
		var status: StreamPeerTCP.Status = peer.get_status()
		if not bool(entry["responded"]):
			if status == StreamPeerTCP.STATUS_ERROR or status == StreamPeerTCP.STATUS_NONE:
				peer.disconnect_from_host()
				_active_peers.remove_at(idx)
				idx -= 1
				continue
			var avail: int = peer.get_available_bytes()
			if avail > 0:
				var got: Array = peer.get_data(avail)
				if int(got[0]) == OK:
					var buf: PackedByteArray = entry["buf"] as PackedByteArray
					buf.append_array(got[1] as PackedByteArray)
					entry["buf"] = buf
					if _request_complete(buf):
						_respond_upload(peer)
						entry["responded"] = true
						entry["close_at_ms"] = now_ms + 500
		elif status != StreamPeerTCP.STATUS_CONNECTED or now_ms >= int(entry["close_at_ms"]):
			peer.disconnect_from_host()
			_active_peers.remove_at(idx)
		idx -= 1


func _request_complete(buf: PackedByteArray) -> bool:
	var text: String = buf.get_string_from_utf8()
	var sep: int = text.find("\r\n\r\n")
	if sep < 0:
		return false
	var header_text: String = text.substr(0, sep)
	var content_len: int = 0
	for line: String in header_text.split("\r\n"):
		if line.to_lower().begins_with("content-length:"):
			content_len = int(line.get_slice(":", 1).strip_edges())
	var body_bytes: int = buf.size() - header_text.to_utf8_buffer().size() - 4
	if body_bytes >= content_len:
		_last_upload_body = buf.slice(header_text.to_utf8_buffer().size() + 4).get_string_from_utf8()
		return true
	return false


func _respond_upload(peer: StreamPeerTCP) -> void:
	if _mock_status == 403:
		_send_http_json(peer, 403, {"ok": false, "error": "Server is running in read-only mode."})
		return
	if _mock_status == 413:
		_send_http_json(peer, 413, {"ok": false, "error": "Payload too large."})
		return
	_send_http_json(peer, 201, {
		"ok": true,
		"course": {
			"course_id": "CW4TST999",
			"display_id": "CW4-TST-999",
			"title": "CW4 Upload Test",
			"author": "TestMaker",
			"description": "Testing clear check and Course World upload.",
			"style": "SMB",
			"theme": "ground",
			"difficulty": "normal",
			"tags": [0, 5],
			"likes": 0,
			"plays": 0,
			"clear_rate": 0.0,
			"world_record_ms": 0,
		},
	})


func _send_http_json(peer: StreamPeerTCP, status_code: int, payload: Dictionary) -> void:
	var body: PackedByteArray = JSON.stringify(payload).to_utf8_buffer()
	var header: String = (
		"HTTP/1.1 %d OK\r\n" % status_code
		+ "Content-Type: application/json; charset=utf-8\r\n"
		+ "Content-Length: %d\r\n" % body.size()
		+ "Connection: close\r\n\r\n"
	)
	peer.put_data(header.to_utf8_buffer())
	peer.put_data(body)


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
