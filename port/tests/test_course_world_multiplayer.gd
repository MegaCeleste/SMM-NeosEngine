extends Node

const TEST_DL_ID: String = "CW5MP1234"

var _failures: int = 0
var _tcp_server: TCPServer = null
var _active_peers: Array[Dictionary] = []
var _serve_running: bool = false
var _mock_url: String = ""
var _mock_rooms: Dictionary = {}
var _mock_secrets: Dictionary = {}
var _mock_room_seq: int = 1
var _saved_url: String = ""
var _guest_session: NetSessionManager = null


func _ready() -> void:
	GM.auto_tick = false
	get_window().size = Vector2i(1152, 648)
	NativeUI.enabled_for_tests = true
	G.config.language = float(Locale.ENGLISH)
	_saved_url = G.config.course_world_url
	CourseWorldService.reset_provider()
	GM.game_start(A.rm_logo)
	GM.directory_create(G.directorio)
	CourseWorldStore.remove_downloaded(TEST_DL_ID)

	var target_url: String = OS.get_environment("SMMNE_COURSE_WORLD_URL").strip_edges()
	if target_url.is_empty():
		_start_mock_server()
		target_url = _mock_url
	G.config.course_world_url = target_url
	CourseWorldService.reset_provider()

	GM.room_goto(A.rm_title)
	await _sync_frames(4)

	await _test_detail_host_join_quickmatch_and_downloaded_list()

	_cleanup_guest()
	CourseWorldStore.remove_downloaded(TEST_DL_ID)
	_stop_mock_server()
	G.config.course_world_url = _saved_url
	CourseWorldService.reset_provider()
	if NativeUI.mp_controller != null:
		NativeUI.mp_controller.reset_for_tests()
	NativeUI.close_panels()
	await _sync_frames(4)
	print("Course World Multiplayer tests: %d failed" % _failures)
	await GM._quit_for_test(1 if _failures > 0 else 0)


func _process(_delta: float) -> void:
	if _serve_running:
		_pump_mock_server()
	if _guest_session != null:
		_guest_session.poll(_delta)


func _test_detail_host_join_quickmatch_and_downloaded_list() -> void:
	_check(NativeUI.show_course_world("courses"), "Opens Course World courses view")
	await _sync_frames(3)
	var cw: HdCourseWorld = _find_node("HdCourseWorld") as HdCourseWorld
	_check(cw != null, "HdCourseWorld mounted")
	if cw == null:
		return

	var list_box: VBoxContainer = cw.find_child("CourseListBox", true, false) as VBoxContainer
	var loaded: bool = await _wait_until(
		func() -> bool: return list_box != null and list_box.get_child_count() > 0, 240
	)
	_check(loaded, "Courses list loads courses from server")
	if not loaded:
		return

	var detail_btn: BaseButton = cw.find_child("CourseDetailButton", true, false) as BaseButton
	detail_btn.pressed.emit()
	await _sync_frames(2)
	var mp_btn: BaseButton = cw.find_child("DetailMultiplayerButton", true, false) as BaseButton
	_check(mp_btn != null and mp_btn.visible, "CourseDetailModal shows DetailMultiplayerButton")
	mp_btn.pressed.emit()

	var room_entered: bool = await _wait_until(
		func() -> bool: return _find_node("HdMpRoom") != null, 300
	)
	_check(room_entered, "DetailMultiplayerButton creates Listen room and opens HdMpRoom")
	if not room_entered:
		return

	var room: HdMpRoom = _find_node("HdMpRoom") as HdMpRoom
	var code_registered: bool = await _wait_until(
		func() -> bool: return not NativeUI.mp_controller.active_directory_room_code().is_empty(), 240
	)
	_check(code_registered, "Hosted room registers with Room Directory and receives room code")
	var room_code: String = NativeUI.mp_controller.active_directory_room_code()
	var code_lbl: Label = room.find_child("RoomCodeLabel", true, false) as Label
	_check(
		code_lbl != null and code_lbl.visible and code_lbl.text.contains(room_code),
		"HdMpRoom displays registered room code",
	)
	var start_btn: Button = room.find_child("StartMatchButton", true, false) as Button
	_check(
		start_btn != null and not start_btn.disabled,
		"StartMatchButton enabled because Course World course was pre-selected",
	)

	# Lookup by normalized room code and join via ENet loopback.
	var dir_client: CourseWorldRoomDirectory = CourseWorldRoomDirectory.new()
	var lookup_res: CourseWorldRoomDirectory.DirectoryResult = await dir_client.lookup_room_async(
		self, room_code.replace("-", "").to_lower()
	)
	_check(lookup_res.ok and lookup_res.room != null, "Room lookup finds hosted room by normalized code")
	if lookup_res.ok and lookup_res.room != null:
		# Quick match locates the open versus room.
		var qm_res: CourseWorldRoomDirectory.DirectoryResult = await dir_client.find_quick_match_async(
			self, "versus"
		)
		_check(
			qm_res.ok and qm_res.room != null and qm_res.room.room_code == room_code,
			"Quick match discovers the open versus room",
		)

		_guest_session = NetSessionManager.new()
		var join_addr: String = lookup_res.room.host_address
		if join_addr.is_empty():
			join_addr = "127.0.0.1"
		var join_err: Error = _guest_session.connect_to_server(
			join_addr, lookup_res.room.port, "CwGuest", 1
		)
		_check(join_err == OK, "Guest initiates ENet connection using directory host/port")
		var two_players: bool = await _wait_until(
			func() -> bool:
				return NativeUI.mp_controller.session != null \
					and NativeUI.mp_controller.session.get_connected_player_count() == 2,
			300,
		)
		_check(two_players, "Guest joins Course World room via ENet loopback")
		await _sync_frames(2)
		var slot1_name: Label = room.find_child("SlotCard1", true, false).find_child(
			"SlotNameLabel", true, false
		) as Label
		_check(
			slot1_name != null and slot1_name.text.contains("CwGuest"),
			"HdMpRoom SlotCard1 shows joined guest",
		)
		_cleanup_guest()
		await _sync_frames(3)

	# Downloaded Course World level appears in room level picker.
	var featured_doc: Dictionary = FeaturedCourseCatalog.get_document("SMM001001")
	_check(not featured_doc.is_empty(), "FeaturedCourseCatalog provides SMM001001 document")
	if not featured_doc.is_empty():
		var save_err: String = CourseWorldStore.save_downloaded(
			TEST_DL_ID, featured_doc, {"title": "CW5 Downloaded Pick"}
		)
		_check(save_err.is_empty(), "Saved downloaded test course for room picker")
		room.reload_local_levels()
		var level_list: ItemList = room.find_child("LevelList", true, false) as ItemList
		var found_dl: bool = false
		if level_list != null:
			for i: int in level_list.item_count:
				if level_list.get_item_text(i).contains("CW5 Downloaded Pick"):
					found_dl = true
					break
		_check(found_dl, "HdMpRoom LevelList includes downloaded Course World courses")

	# Leaving room unregisters directory entry and returns to Course World.
	(room.find_child("LeaveRoomButton", true, false) as BaseButton).pressed.emit()
	var returned: bool = await _wait_until(
		func() -> bool: return _find_node("HdCourseWorld") != null, 240
	)
	_check(returned, "Leaving room returns to Course World")
	var gone: bool = await _wait_until_closed(dir_client, room_code)
	_check(gone, "Leaving room closes the Room Directory entry")


func _wait_until_closed(dir_client: CourseWorldRoomDirectory, room_code: String) -> bool:
	for _attempt: int in 12:
		await _sync_frames(4)
		var res: CourseWorldRoomDirectory.DirectoryResult = await dir_client.lookup_room_async(
			self, room_code
		)
		if not res.ok and res.not_found:
			return true
	return false


func _cleanup_guest() -> void:
	if _guest_session != null:
		_guest_session.dispose()
		_guest_session = null


func _start_mock_server() -> void:
	_tcp_server = TCPServer.new()
	var err: Error = _tcp_server.listen(0, "127.0.0.1")
	_check(err == OK, "Mock HTTP room directory binds loopback port")
	_mock_url = "http://127.0.0.1:%d" % _tcp_server.get_local_port()
	_serve_running = true


func _stop_mock_server() -> void:
	_serve_running = false
	for peer_info: Dictionary in _active_peers:
		var stream: StreamPeerTCP = peer_info["stream"] as StreamPeerTCP
		if stream != null:
			stream.disconnect_from_host()
	_active_peers.clear()
	if _tcp_server != null:
		_tcp_server.stop()
		_tcp_server = null


func _pump_mock_server() -> void:
	if _tcp_server == null:
		return
	while _tcp_server.is_connection_available():
		var stream: StreamPeerTCP = _tcp_server.take_connection()
		if stream != null:
			_active_peers.append({"stream": stream, "buffer": ""})

	var remaining: Array[Dictionary] = []
	for peer_info: Dictionary in _active_peers:
		var stream: StreamPeerTCP = peer_info["stream"] as StreamPeerTCP
		stream.poll()
		if stream.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			continue
		var avail: int = stream.get_available_bytes()
		if avail > 0:
			var chunk: Array = stream.get_data(avail)
			if int(chunk[0]) == OK:
				peer_info["buffer"] = str(peer_info["buffer"]) + (chunk[1] as PackedByteArray).get_string_from_utf8()
		var buf: String = str(peer_info["buffer"])
		var header_end: int = buf.find("\r\n\r\n")
		if header_end == -1:
			remaining.append(peer_info)
			continue
		var header_text: String = buf.substr(0, header_end)
		var content_length: int = _parse_content_length(header_text)
		var body_start: int = header_end + 4
		if buf.to_utf8_buffer().size() - body_start < content_length:
			remaining.append(peer_info)
			continue
		var body_text: String = buf.substr(body_start)
		_handle_mock_request(stream, header_text, body_text)
		stream.disconnect_from_host()
	_active_peers = remaining


func _parse_content_length(header_text: String) -> int:
	for line: String in header_text.split("\r\n"):
		if line.to_lower().begins_with("content-length:"):
			return int(line.split(":", true, 1)[1].strip_edges())
	return 0


func _handle_mock_request(stream: StreamPeerTCP, header_text: String, body_text: String) -> void:
	var first_line: String = header_text.split("\r\n")[0]
	var parts: PackedStringArray = first_line.split(" ")
	if parts.size() < 2:
		_send_json(stream, 400, {"ok": false, "error": "Bad request"})
		return
	var method: String = parts[0].to_upper()
	var full_path: String = parts[1]
	var path: String = full_path.split("?", true, 1)[0]

	if method == "GET" and path == "/api/v1/health":
		_send_json(stream, 200, {
			"ok": true, "service": "smmne-course-world", "version": 1,
			"course_count": 1, "active_rooms": _mock_rooms.size(),
		})
	elif method == "GET" and path == "/api/v1/courses":
		var summary: Dictionary = {
			"course_id": "SMM001001", "display_id": "SMM-001-001", "title": "Mushroom Plains",
			"author": "SMMNE", "description": "Starter SMB course.", "style": "SMB",
			"theme": "ground", "difficulty": "easy", "tags": [0, 5],
			"clear_rate": 75.0, "likes": 420, "plays": 1280, "world_record_ms": 18420,
		}
		_send_json(stream, 200, {"ok": true, "courses": [summary], "total": 1})
	elif method == "GET" and path.ends_with("/download"):
		var doc: Dictionary = FeaturedCourseCatalog.get_document("SMM001001")
		var summary: Dictionary = {
			"course_id": "SMM001001", "display_id": "SMM-001-001", "title": "Mushroom Plains",
			"author": "SMMNE", "style": "SMB", "theme": "ground", "difficulty": "easy",
		}
		_send_json(stream, 200, {"ok": true, "course": summary, "document": doc})
	elif method == "POST" and path == "/api/v1/rooms":
		var payload: Variant = JSON.parse_string(body_text)
		var data: Dictionary = payload if payload is Dictionary else {}
		var code: String = "CW%04d" % _mock_room_seq
		_mock_room_seq += 1
		var secret: String = "sec_%s" % code
		var room: Dictionary = {
			"room_code": code,
			"display_code": CourseWorldRoomDirectory.format_room_code(code),
			"room_name": str(data.get("room_name", "Room")),
			"host_name": str(data.get("host_name", "Host")),
			"host_address": str(data.get("host_address", "127.0.0.1")),
			"port": int(data.get("port", 7777)),
			"mode": str(data.get("mode", "versus")),
			"rules_profile": str(data.get("rules_profile", "smb1_versus")),
			"max_players": int(data.get("max_players", 4)),
			"player_count": int(data.get("player_count", 1)),
			"state": str(data.get("state", "lobby")),
			"course_id": str(data.get("course_id", "")),
			"course_title": str(data.get("course_title", "")),
			"is_dedicated": false,
		}
		_mock_rooms[code] = room
		_mock_secrets[code] = secret
		_send_json(stream, 201, {"ok": true, "room": room, "host_secret": secret})
	elif method == "GET" and path == "/api/v1/rooms":
		var rooms_arr: Array = []
		for r: Variant in _mock_rooms.values():
			rooms_arr.append(r)
		_send_json(stream, 200, {"ok": true, "rooms": rooms_arr, "total": rooms_arr.size()})
	elif path.begins_with("/api/v1/rooms/"):
		var rest: String = path.substr("/api/v1/rooms/".length())
		var segs: PackedStringArray = rest.split("/", false)
		var norm: String = CourseWorldService.normalize_id(segs[0]) if segs.size() >= 1 else ""
		if method == "GET" and segs.size() == 1:
			if _mock_rooms.has(norm):
				_send_json(stream, 200, {"ok": true, "room": _mock_rooms[norm]})
			else:
				_send_json(stream, 404, {"ok": false, "error": "Room not found."})
		elif method == "POST" and segs.size() == 2 and segs[1] == "heartbeat":
			if not _mock_rooms.has(norm):
				_send_json(stream, 404, {"ok": false, "error": "Room not found."})
			else:
				_send_json(stream, 200, {"ok": true, "room": _mock_rooms[norm]})
		elif (method == "POST" and segs.size() == 2 and segs[1] == "close") or (method == "DELETE" and segs.size() == 1):
			if _mock_rooms.has(norm):
				_mock_rooms.erase(norm)
				_mock_secrets.erase(norm)
				_send_json(stream, 200, {"ok": true})
			else:
				_send_json(stream, 404, {"ok": false, "error": "Room not found."})
		else:
			_send_json(stream, 404, {"ok": false, "error": "Not found"})
	else:
		_send_json(stream, 404, {"ok": false, "error": "Not found"})


func _send_json(stream: StreamPeerTCP, status_code: int, payload: Dictionary) -> void:
	var body: PackedByteArray = JSON.stringify(payload).to_utf8_buffer()
	var reason: String = "OK" if status_code in [200, 201] else "ERROR"
	var head: String = (
		"HTTP/1.1 %d %s\r\nContent-Type: application/json\r\nContent-Length: %d\r\nConnection: close\r\n\r\n"
		% [status_code, reason, body.size()]
	)
	stream.put_data(head.to_utf8_buffer())
	stream.put_data(body)


func _find_node(type_name: String) -> Node:
	var found: Array[Node] = NativeUI.find_children("*", type_name, true, false)
	return found[0] if not found.is_empty() else null


func _wait_until(predicate: Callable, max_frames: int) -> bool:
	for _i: int in max_frames:
		if bool(predicate.call()):
			return true
		await _sync_frames(1)
	return bool(predicate.call())


func _sync_frames(count: int = 1) -> void:
	for _i: int in count:
		await get_tree().physics_frame
		await get_tree().process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL: ", message)
