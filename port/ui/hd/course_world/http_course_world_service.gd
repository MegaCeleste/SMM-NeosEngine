class_name HttpCourseWorldService
extends CourseWorldService
## Async HTTP REST API v1 Course World client with offline featured catalog fallback.

const DEFAULT_TIMEOUT_SEC: float = 5.0
const HEALTH_TIMEOUT_SEC: float = 3.0

var request_timeout_sec: float = DEFAULT_TIMEOUT_SEC
var health_timeout_sec: float = HEALTH_TIMEOUT_SEC

var _online: bool = false
var _fallback_active: bool = true
var _last_course_count: int = 0


class _HttpWaiter extends RefCounted:
	signal settled(result: int, code: int, body: PackedByteArray)
	var done: bool = false

	func resolve(result: int, code: int, body: PackedByteArray) -> void:
		if done:
			return
		done = true
		settled.emit(result, code, body)


func is_online() -> bool:
	return _online


func server_url() -> String:
	return _resolve_base_url()


func fetch_courses(
	tab: String, query: String = "", style_filter: String = "", difficulty_filter: String = ""
) -> ServiceResult:
	if tab == "downloaded":
		return _fetch_local_courses(query, style_filter, difficulty_filter)
	var res: ServiceResult = ServiceResult.new()
	res.ok = true
	res.offline = true
	res.courses = FeaturedCourseCatalog.list_summaries(tab, query, style_filter, difficulty_filter)
	res.message = Locale.tr_key(&"course_world.offline_featured_notice")
	return res


func lookup_id(raw_code: String) -> ServiceResult:
	var res: ServiceResult = ServiceResult.new()
	var code: String = normalize_id(raw_code)
	if code.length() < 6:
		res.ok = false
		res.offline = false
		res.message = Locale.tr_key(&"course_world.id_invalid")
		return res
	var found: CourseSummary = FeaturedCourseCatalog.find_summary(code)
	if found != null:
		res.ok = true
		res.offline = true
		res.single_course = found
		res.message = Locale.tr_key(&"course_world.offline_featured_notice")
		return res
	res.ok = false
	res.offline = true
	res.message = Locale.tr_key(&"course_world.id_not_found")
	return res


func download_course(course: CourseSummary) -> ServiceResult:
	var res: ServiceResult = ServiceResult.new()
	if course == null:
		res.ok = false
		res.message = Locale.tr_key(&"course_world.id_not_found")
		return res
	if not course.local_filename.is_empty():
		res.ok = true
		res.single_course = course
		return res
	var code: String = normalize_id(course.course_id)
	var doc: Dictionary = FeaturedCourseCatalog.get_document(code)
	if doc.is_empty():
		res.ok = false
		res.offline = true
		res.message = Locale.tr_key(&"course_world.id_not_found")
		return res
	return _save_downloaded_document(course, code, doc, true)


func check_health_async(host: Node, override_url: String = "") -> ServiceResult:
	var base: String = _resolve_base_url(override_url)
	var response: Dictionary = await _http_get_json(host, base + "/api/v1/health", health_timeout_sec)
	var res: ServiceResult = ServiceResult.new()
	var is_probe_for_active: bool = override_url.strip_edges().is_empty()
	var ok_payload: bool = (
		bool(response["transport_ok"])
		and int(response["status_code"]) == 200
		and response["data"] is Dictionary
		and bool((response["data"] as Dictionary).get("ok", false))
	)
	if ok_payload:
		var data: Dictionary = response["data"] as Dictionary
		var count: int = maxi(0, int(data.get("course_count", 0)))
		if is_probe_for_active:
			_online = true
			_fallback_active = false
			_last_course_count = count
		res.ok = true
		res.offline = false
		res.message = Locale.tr_key(&"course_world.server_test_ok") % count
		return res
	if is_probe_for_active:
		_online = false
		_fallback_active = true
	res.ok = false
	res.offline = true
	res.message = Locale.tr_key(&"course_world.server_test_failed")
	return res


func fetch_courses_async(
	host: Node,
	tab: String,
	query: String = "",
	style_filter: String = "",
	difficulty_filter: String = "",
) -> ServiceResult:
	if tab == "downloaded":
		return _fetch_local_courses(query, style_filter, difficulty_filter)
	var params: PackedStringArray = PackedStringArray([
		"tab=" + tab.uri_encode(),
		"limit=30",
		"offset=0",
	])
	var clean_query: String = query.strip_edges()
	if not clean_query.is_empty():
		params.append("q=" + clean_query.uri_encode())
	var clean_style: String = style_filter.strip_edges()
	if not clean_style.is_empty() and clean_style.to_upper() != "ANY":
		params.append("style=" + clean_style.uri_encode())
	var clean_diff: String = difficulty_filter.strip_edges()
	if not clean_diff.is_empty() and clean_diff.to_lower() != "any":
		params.append("difficulty=" + clean_diff.uri_encode())

	var url: String = _resolve_base_url() + "/api/v1/courses?" + "&".join(params)
	var response: Dictionary = await _http_get_json(host, url, request_timeout_sec)
	if bool(response["transport_ok"]) and int(response["status_code"]) == 200 and response["data"] is Dictionary:
		var data: Dictionary = response["data"] as Dictionary
		if bool(data.get("ok", false)) and data.get("courses") is Array:
			_online = true
			_fallback_active = false
			var res: ServiceResult = ServiceResult.new()
			res.ok = true
			res.offline = false
			for item: Variant in data["courses"] as Array:
				if item is Dictionary:
					res.courses.append(_parse_summary(item as Dictionary))
			return res

	_online = false
	_fallback_active = true
	return fetch_courses(tab, query, style_filter, difficulty_filter)


func lookup_id_async(host: Node, raw_code: String) -> ServiceResult:
	var res: ServiceResult = ServiceResult.new()
	var code: String = normalize_id(raw_code)
	if code.length() < 6:
		res.ok = false
		res.offline = false
		res.message = Locale.tr_key(&"course_world.id_invalid")
		return res

	var url: String = _resolve_base_url() + "/api/v1/courses/" + code.uri_encode()
	var response: Dictionary = await _http_get_json(host, url, request_timeout_sec)
	if bool(response["transport_ok"]):
		var status_code: int = int(response["status_code"])
		if status_code == 200 and response["data"] is Dictionary:
			var data: Dictionary = response["data"] as Dictionary
			if bool(data.get("ok", false)) and data.get("course") is Dictionary:
				_online = true
				_fallback_active = false
				res.ok = true
				res.offline = false
				res.single_course = _parse_summary(data["course"] as Dictionary)
				return res
		if status_code == 404:
			_online = true
			_fallback_active = false
			res.ok = false
			res.offline = false
			res.message = Locale.tr_key(&"course_world.id_not_found")
			return res

	_online = false
	_fallback_active = true
	return lookup_id(raw_code)


func download_course_async(host: Node, course: CourseSummary) -> ServiceResult:
	var res: ServiceResult = ServiceResult.new()
	if course == null:
		res.ok = false
		res.message = Locale.tr_key(&"course_world.id_not_found")
		return res
	if not course.local_filename.is_empty():
		res.ok = true
		res.single_course = course
		return res

	var code: String = normalize_id(course.course_id)
	var url: String = _resolve_base_url() + "/api/v1/courses/" + code.uri_encode() + "/download"
	var response: Dictionary = await _http_get_json(host, url, request_timeout_sec)
	if bool(response["transport_ok"]):
		var status_code: int = int(response["status_code"])
		if status_code == 200 and response["data"] is Dictionary:
			var data: Dictionary = response["data"] as Dictionary
			if bool(data.get("ok", false)) and data.get("document") is Dictionary:
				_online = true
				_fallback_active = false
				if data.get("course") is Dictionary:
					_apply_summary_fields(course, data["course"] as Dictionary)
				return _save_downloaded_document(course, code, data["document"] as Dictionary, false)
		if status_code == 404:
			_online = true
			_fallback_active = false
			res.ok = false
			res.offline = false
			res.message = Locale.tr_key(&"course_world.id_not_found")
			return res

	_online = false
	_fallback_active = true
	return download_course(course)


func upload_course_async(host: Node, document: Dictionary, metadata: Dictionary = {}) -> ServiceResult:
	var res: ServiceResult = ServiceResult.new()
	var checked: LevelCodecV1.Result = LevelCodecV1.validate(document)
	if not checked.succeeded():
		res.ok = false
		res.offline = false
		res.message = Locale.tr_key(&"course_world.upload_failed") % checked.error
		return res
	var upload_doc: Dictionary = checked.document.duplicate()
	upload_doc["schema_version"] = LevelMigrations.CURRENT_VERSION
	var payload: Dictionary = {"document": upload_doc}
	for field: String in ["title", "author", "description", "difficulty", "tags"]:
		if metadata.has(field):
			payload[field] = metadata[field]
	var url: String = _resolve_base_url() + "/api/v1/courses"
	var body_text: String = JSON.stringify(payload)
	var response: Dictionary = await _http_request_json(
		host, HTTPClient.METHOD_POST, url, request_timeout_sec, body_text
	)
	return _map_upload_response(response)


func _map_upload_response(response: Dictionary) -> ServiceResult:
	var res: ServiceResult = ServiceResult.new()
	if not bool(response["transport_ok"]):
		_online = false
		_fallback_active = true
		res.offline = true
		res.message = Locale.tr_key(&"course_world.upload_offline")
		return res
	_online = true
	_fallback_active = false
	var status_code: int = int(response["status_code"])
	var data: Variant = response["data"]
	if status_code in [200, 201] and data is Dictionary:
		var dict: Dictionary = data as Dictionary
		if bool(dict.get("ok", false)) and dict.get("course") is Dictionary:
			res.ok = true
			res.single_course = _parse_summary(dict["course"] as Dictionary)
			res.message = Locale.tr_key(&"course_world.upload_success") % res.single_course.course_id
			return res
	if status_code == 403:
		res.message = Locale.tr_key(&"course_world.upload_read_only")
		return res
	if status_code == 413:
		res.message = Locale.tr_key(&"course_world.upload_too_large")
		return res
	var err_text: String = "HTTP %d" % status_code
	if data is Dictionary and (data as Dictionary).has("error"):
		err_text = str((data as Dictionary)["error"])
	res.message = Locale.tr_key(&"course_world.upload_failed") % err_text
	return res


func fetch_course_document_async(host: Node, course: CourseSummary) -> ServiceResult:
	var res: ServiceResult = ServiceResult.new()
	if course == null:
		res.ok = false
		res.message = Locale.tr_key(&"course_world.id_not_found")
		return res
	var cached: ServiceResult = _try_cached_document(course)
	if cached != null:
		return cached

	var code: String = normalize_id(course.course_id)
	var url: String = _resolve_base_url() + "/api/v1/courses/" + code.uri_encode() + "/download"
	var response: Dictionary = await _http_get_json(host, url, request_timeout_sec)
	if bool(response["transport_ok"]):
		var status_code: int = int(response["status_code"])
		if status_code == 200 and response["data"] is Dictionary:
			var data: Dictionary = response["data"] as Dictionary
			if bool(data.get("ok", false)) and data.get("document") is Dictionary:
				_online = true
				_fallback_active = false
				return _apply_remote_document(course, data)
		if status_code == 404:
			_online = true
			_fallback_active = false
			res.ok = false
			res.offline = false
			res.message = Locale.tr_key(&"course_world.id_not_found")
			return res

	_online = false
	_fallback_active = true
	return _apply_fallback_document(course, code)


func _try_cached_document(course: CourseSummary) -> ServiceResult:
	var res: ServiceResult = ServiceResult.new()
	if not course.document.is_empty():
		var checked: LevelCodecV1.Result = LevelCodecV1.validate(course.document)
		if checked.succeeded():
			course.document = checked.document
			res.ok = true
			res.single_course = course
			return res
	if not course.downloaded_filename.is_empty():
		var dl_res: LevelCodecV1.Result = CourseWorldStore.read_downloaded(course.downloaded_filename)
		if dl_res.succeeded():
			course.document = dl_res.document
			res.ok = true
			res.single_course = course
			return res
	if not course.local_filename.is_empty():
		var dir_path: String = GM._fix_path(G.directorio)
		var local_res: LevelCodecV1.Result = LevelFiles.read(dir_path, course.local_filename, G.drez)
		if local_res.succeeded():
			course.document = local_res.document
			res.ok = true
			res.single_course = course
			return res
	return null


func _apply_remote_document(course: CourseSummary, data: Dictionary) -> ServiceResult:
	var res: ServiceResult = ServiceResult.new()
	var validated: LevelCodecV1.Result = LevelCodecV1.validate(data["document"] as Dictionary)
	if not validated.succeeded():
		res.ok = false
		res.message = Locale.tr_key(&"course_world.download_failed") % validated.error
		return res
	if data.get("course") is Dictionary:
		_apply_summary_fields(course, data["course"] as Dictionary)
	course.document = validated.document
	res.ok = true
	res.offline = false
	res.single_course = course
	return res


func _apply_fallback_document(course: CourseSummary, code: String) -> ServiceResult:
	var res: ServiceResult = ServiceResult.new()
	var fallback_doc: Dictionary = FeaturedCourseCatalog.get_document(code)
	if not fallback_doc.is_empty():
		var validated_fb: LevelCodecV1.Result = LevelCodecV1.validate(fallback_doc)
		if validated_fb.succeeded():
			course.document = validated_fb.document
			res.ok = true
			res.offline = true
			res.single_course = course
			return res
	res.ok = false
	res.offline = true
	res.message = Locale.tr_key(&"course_world.id_not_found")
	return res


func _resolve_base_url(override_url: String = "") -> String:
	var explicit: String = override_url.strip_edges()
	if not explicit.is_empty():
		return GameConfig.normalize_course_world_url(explicit)
	var env_url: String = OS.get_environment("SMMNE_COURSE_WORLD_URL").strip_edges()
	if not env_url.is_empty():
		return GameConfig.normalize_course_world_url(env_url)
	return GameConfig.normalize_course_world_url(G.config.course_world_url)


func _save_downloaded_document(
	course: CourseSummary, code: String, document: Dictionary, offline_mode: bool
) -> ServiceResult:
	var res: ServiceResult = ServiceResult.new()
	var save_err: String = CourseWorldStore.save_downloaded(code, document, _meta_overrides(course))
	if not save_err.is_empty():
		res.ok = false
		res.offline = offline_mode
		res.message = Locale.tr_key(&"course_world.download_failed") % save_err
		return res
	course.downloaded = true
	course.downloaded_filename = CourseWorldStore.filename_for_id(code)
	course.document = document.duplicate(true)
	res.ok = true
	res.offline = offline_mode
	res.single_course = course
	res.message = Locale.tr_key(&"course_world.download_saved")
	return res


func _meta_overrides(course: CourseSummary) -> Dictionary:
	return {
		"title": course.title,
		"author": course.author,
		"description": course.description,
		"difficulty": course.difficulty,
		"tags": course.tags.duplicate(),
		"likes": course.likes,
		"plays": course.plays,
		"world_record_ms": course.world_record_ms,
	}


func _parse_summary(raw: Dictionary) -> CourseSummary:
	var summary: CourseSummary = CourseSummary.new()
	_apply_summary_fields(summary, raw)
	return summary


func _apply_summary_fields(summary: CourseSummary, raw: Dictionary) -> void:
	var raw_display: String = str(raw.get("display_id", "")).strip_edges()
	var raw_id: String = str(raw.get("course_id", "")).strip_edges()
	if not raw_display.is_empty():
		summary.course_id = raw_display
	elif not raw_id.is_empty():
		summary.course_id = CourseWorldStore.format_display_id(raw_id)
	summary.title = str(raw.get("title", summary.title))
	summary.author = str(raw.get("author", summary.author))
	summary.description = str(raw.get("description", summary.description))
	var raw_style: String = str(raw.get("style", summary.style)).strip_edges()
	summary.style = raw_style.to_upper() if not raw_style.is_empty() else "SMW"
	var raw_theme: String = str(raw.get("theme", summary.theme)).strip_edges()
	summary.theme = raw_theme.to_lower() if not raw_theme.is_empty() else "ground"
	var raw_diff: String = str(raw.get("difficulty", summary.difficulty)).strip_edges()
	summary.difficulty = raw_diff.to_lower() if not raw_diff.is_empty() else "normal"
	summary.clear_rate = float(raw.get("clear_rate", summary.clear_rate))
	summary.likes = maxi(0, int(raw.get("likes", summary.likes)))
	summary.plays = maxi(0, int(raw.get("plays", summary.plays)))
	summary.world_record_ms = maxi(0, int(raw.get("world_record_ms", summary.world_record_ms)))
	var raw_tags: Variant = raw.get("tags", null)
	if raw_tags is Array:
		summary.tags.clear()
		for tag_val: Variant in raw_tags as Array:
			summary.tags.append(int(tag_val))
	summary.local_filename = ""
	summary.downloaded_filename = CourseWorldStore.find_downloaded_filename(summary.course_id)
	summary.downloaded = not summary.downloaded_filename.is_empty()


func _http_get_json(host: Node, url: String, timeout_sec: float) -> Dictionary:
	return await _http_request_json(host, HTTPClient.METHOD_GET, url, timeout_sec)


func _http_request_json(
	host: Node, method: int, url: String, timeout_sec: float, body_text: String = ""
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
	req.timeout = timeout_sec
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
