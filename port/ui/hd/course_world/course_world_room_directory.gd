class_name CourseWorldRoomDirectory
extends RefCounted
## Async HTTP client for the self-hosted Course World Room Directory API v1.

const DEFAULT_TIMEOUT_SEC: float = 5.0

var request_timeout_sec: float = DEFAULT_TIMEOUT_SEC


class DirectoryResult extends RefCounted:
	var ok: bool = false
	var offline: bool = false
	var not_found: bool = false
	var message: String = ""
	var room: CourseWorldService.RoomSummary
	var rooms: Array[CourseWorldService.RoomSummary] = []


class _HttpWaiter extends RefCounted:
	signal settled(result: int, code: int, body: PackedByteArray)
	var done: bool = false

	func resolve(result: int, code: int, body: PackedByteArray) -> void:
		if done:
			return
		done = true
		settled.emit(result, code, body)


static func format_room_code(raw_code: String) -> String:
	var norm: String = CourseWorldService.normalize_id(raw_code)
	if norm.length() == 6:
		return "%s-%s" % [norm.substr(0, 3), norm.substr(3, 3)]
	return norm


static func resolve_base_url() -> String:
	var env_url: String = OS.get_environment("SMMNE_COURSE_WORLD_URL").strip_edges()
	if not env_url.is_empty():
		return GameConfig.normalize_course_world_url(env_url)
	return GameConfig.normalize_course_world_url(G.config.course_world_url)


func list_rooms_async(host: Node, mode: String = "", only_open_lobby: bool = true) -> DirectoryResult:
	var params: PackedStringArray = PackedStringArray(["limit=30"])
	var clean_mode: String = mode.strip_edges().to_lower()
	if not clean_mode.is_empty() and clean_mode != "any":
		params.append("mode=" + clean_mode.uri_encode())
	if only_open_lobby:
		params.append("state=lobby")
		params.append("open_only=1")
	var url: String = resolve_base_url() + "/api/v1/rooms?" + "&".join(params)
	var response: Dictionary = await _http_request_json(host, HTTPClient.METHOD_GET, url)
	var res: DirectoryResult = DirectoryResult.new()
	if not bool(response["transport_ok"]):
		res.offline = true
		res.message = Locale.tr_key(&"course_world.mp_room_offline")
		return res
	if int(response["status_code"]) == 200 and response["data"] is Dictionary:
		var data: Dictionary = response["data"] as Dictionary
		if bool(data.get("ok", false)) and data.get("rooms") is Array:
			res.ok = true
			for item: Variant in data["rooms"] as Array:
				if item is Dictionary:
					res.rooms.append(_parse_room(item as Dictionary))
			return res
	res.message = Locale.tr_key(&"course_world.mp_room_offline")
	return res


func lookup_room_async(host: Node, raw_code: String) -> DirectoryResult:
	var res: DirectoryResult = DirectoryResult.new()
	var norm: String = CourseWorldService.normalize_id(raw_code)
	if norm.length() < 4:
		res.message = Locale.tr_key(&"course_world.id_invalid")
		return res
	var url: String = resolve_base_url() + "/api/v1/rooms/" + norm.uri_encode()
	var response: Dictionary = await _http_request_json(host, HTTPClient.METHOD_GET, url)
	if not bool(response["transport_ok"]):
		res.offline = true
		res.message = Locale.tr_key(&"course_world.mp_room_offline")
		return res
	var status_code: int = int(response["status_code"])
	if status_code == 200 and response["data"] is Dictionary:
		var data: Dictionary = response["data"] as Dictionary
		if bool(data.get("ok", false)) and data.get("room") is Dictionary:
			res.ok = true
			res.room = _parse_room(data["room"] as Dictionary)
			return res
	if status_code == 404:
		res.not_found = true
		res.message = Locale.tr_key(&"course_world.mp_room_not_found")
		return res
	res.message = Locale.tr_key(&"course_world.mp_room_not_found")
	return res


func register_room_async(host: Node, payload: Dictionary) -> DirectoryResult:
	var url: String = resolve_base_url() + "/api/v1/rooms"
	var body_text: String = JSON.stringify(payload)
	var response: Dictionary = await _http_request_json(host, HTTPClient.METHOD_POST, url, body_text)
	var res: DirectoryResult = DirectoryResult.new()
	if not bool(response["transport_ok"]):
		res.offline = true
		res.message = Locale.tr_key(&"course_world.mp_local_only_notice")
		return res
	var status_code: int = int(response["status_code"])
	if status_code in [200, 201] and response["data"] is Dictionary:
		var data: Dictionary = response["data"] as Dictionary
		if bool(data.get("ok", false)) and data.get("room") is Dictionary:
			var room: CourseWorldService.RoomSummary = _parse_room(data["room"] as Dictionary)
			room.host_secret = str(data.get("host_secret", ""))
			res.ok = true
			res.room = room
			return res
	if status_code == 403:
		res.message = Locale.tr_key(&"course_world.upload_read_only")
		return res
	res.message = Locale.tr_key(&"course_world.mp_local_only_notice")
	return res


func heartbeat_room_async(
	host: Node, room_code: String, host_secret: String, updates: Dictionary
) -> DirectoryResult:
	var norm: String = CourseWorldService.normalize_id(room_code)
	var res: DirectoryResult = DirectoryResult.new()
	if norm.is_empty() or host_secret.is_empty():
		return res
	var payload: Dictionary = updates.duplicate()
	payload["host_secret"] = host_secret
	var url: String = resolve_base_url() + "/api/v1/rooms/" + norm.uri_encode() + "/heartbeat"
	var response: Dictionary = await _http_request_json(
		host, HTTPClient.METHOD_POST, url, JSON.stringify(payload)
	)
	if not bool(response["transport_ok"]):
		res.offline = true
		return res
	var status_code: int = int(response["status_code"])
	if status_code == 200 and response["data"] is Dictionary:
		var data: Dictionary = response["data"] as Dictionary
		if bool(data.get("ok", false)) and data.get("room") is Dictionary:
			res.ok = true
			res.room = _parse_room(data["room"] as Dictionary)
			res.room.host_secret = host_secret
	elif status_code == 404:
		res.not_found = true
	return res


func close_room_async(host: Node, room_code: String, host_secret: String) -> DirectoryResult:
	var norm: String = CourseWorldService.normalize_id(room_code)
	var res: DirectoryResult = DirectoryResult.new()
	if norm.is_empty() or host_secret.is_empty():
		return res
	var url: String = resolve_base_url() + "/api/v1/rooms/" + norm.uri_encode() + "/close"
	var body_text: String = JSON.stringify({"host_secret": host_secret})
	var response: Dictionary = await _http_request_json(host, HTTPClient.METHOD_POST, url, body_text)
	if not bool(response["transport_ok"]):
		res.offline = true
		return res
	var status_code: int = int(response["status_code"])
	res.ok = status_code in [200, 204]
	res.not_found = status_code == 404
	return res


func find_quick_match_async(host: Node, mode: String) -> DirectoryResult:
	var list_res: DirectoryResult = await list_rooms_async(host, mode, true)
	if not list_res.ok:
		return list_res
	var best: CourseWorldService.RoomSummary = null
	for candidate: CourseWorldService.RoomSummary in list_res.rooms:
		if candidate.player_count >= candidate.max_players:
			continue
		if candidate.host_address.is_empty() or candidate.port <= 0:
			continue
		if best == null or candidate.player_count > best.player_count:
			best = candidate
	var res: DirectoryResult = DirectoryResult.new()
	res.ok = true
	res.rooms = list_res.rooms
	res.room = best
	if best == null:
		res.not_found = true
		res.message = Locale.tr_key(&"course_world.mp_quick_hosting")
	return res


func _parse_room(raw: Dictionary) -> CourseWorldService.RoomSummary:
	var room: CourseWorldService.RoomSummary = CourseWorldService.RoomSummary.new()
	var display: String = str(raw.get("display_code", "")).strip_edges()
	var code: String = str(raw.get("room_code", "")).strip_edges()
	room.room_code = display if not display.is_empty() else format_room_code(code)
	room.room_name = str(raw.get("room_name", ""))
	room.host_name = str(raw.get("host_name", ""))
	room.host_address = str(raw.get("host_address", ""))
	room.port = int(raw.get("port", 0))
	room.mode = str(raw.get("mode", "versus")).to_lower()
	room.rules_profile = str(raw.get("rules_profile", "smb1_versus"))
	room.max_players = clampi(int(raw.get("max_players", 4)), 2, 4)
	room.player_count = maxi(1, int(raw.get("player_count", 1)))
	room.state = str(raw.get("state", "lobby")).to_lower()
	room.course_id = str(raw.get("course_id", ""))
	room.course_title = str(raw.get("course_title", ""))
	room.is_dedicated = bool(raw.get("is_dedicated", false))
	room.status_text = room.state.capitalize()
	return room


func _http_request_json(
	host: Node, method: int, url: String, body_text: String = ""
) -> Dictionary:
	var failure: Dictionary = {
		"transport_ok": false,
		"status_code": 0,
		"data": null,
		"error": "unavailable",
	}
	if host == null or not is_instance_valid(host) or not host.is_inside_tree():
		return failure

	var req: HTTPRequest = HTTPRequest.new()
	req.use_threads = false
	req.timeout = request_timeout_sec
	host.add_child(req)

	var waiter: _HttpWaiter = _HttpWaiter.new()
	var on_completed: Callable = func(
		result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray
	) -> void:
		waiter.resolve(result, response_code, body)
	var on_exiting: Callable = func() -> void:
		if is_instance_valid(req):
			req.cancel_request()
		waiter.resolve(HTTPRequest.RESULT_REQUEST_FAILED, 0, PackedByteArray())
	req.request_completed.connect(on_completed, CONNECT_ONE_SHOT)
	req.tree_exiting.connect(on_exiting, CONNECT_ONE_SHOT)

	var headers: PackedStringArray = PackedStringArray(["Accept: application/json"])
	if not body_text.is_empty():
		headers.append("Content-Type: application/json; charset=utf-8")
	var err: Error = req.request(url, headers, method, body_text)
	if err != OK:
		_cleanup_request(req, on_completed, on_exiting)
		failure["error"] = error_string(err)
		return failure

	var outcome: Array = await waiter.settled
	_cleanup_request(req, on_completed, on_exiting)

	var req_result: int = int(outcome[0])
	var status_code: int = int(outcome[1])
	var body: PackedByteArray = outcome[2] as PackedByteArray
	if req_result != HTTPRequest.RESULT_SUCCESS:
		failure["error"] = "result_%d" % req_result
		return failure

	var parsed: Variant = null
	if not body.is_empty():
		parsed = JSON.parse_string(body.get_string_from_utf8())
	return {
		"transport_ok": true,
		"status_code": status_code,
		"data": parsed,
		"error": "",
	}


func _cleanup_request(req: HTTPRequest, on_completed: Callable, on_exiting: Callable) -> void:
	if not is_instance_valid(req):
		return
	if req.request_completed.is_connected(on_completed):
		req.request_completed.disconnect(on_completed)
	if req.tree_exiting.is_connected(on_exiting):
		req.tree_exiting.disconnect(on_exiting)
	req.cancel_request()
	if req.is_inside_tree():
		req.queue_free()
	else:
		req.free()
