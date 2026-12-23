class_name CourseWorldService
extends RefCounted
## Pluggable Course World backend service boundary with an offline fallback implementation.


class CourseSummary extends RefCounted:
	var course_id: String = ""
	var title: String = ""
	var author: String = ""
	var description: String = ""
	var style: String = "SMW"
	var theme: String = "ground"
	var difficulty: String = "normal"
	var tags: Array[int] = []
	var clear_rate: float = 0.0
	var likes: int = 0
	var plays: int = 0
	var world_record_ms: int = 0
	var local_filename: String = ""
	var downloaded_filename: String = ""
	var downloaded: bool = false
	var document: Dictionary = {}


class MakerEntry extends RefCounted:
	var rank: int = 1
	var maker_id: String = ""
	var name: String = ""
	var points: int = 0
	var clears: int = 0
	var versus_wins: int = 0


class RoomSummary extends RefCounted:
	var room_code: String = ""
	var room_name: String = ""
	var host_name: String = ""
	var host_address: String = ""
	var port: int = 0
	var mode: String = "versus"
	var rules_profile: String = "smb1_versus"
	var max_players: int = 4
	var player_count: int = 1
	var state: String = "lobby"
	var course_id: String = ""
	var course_title: String = ""
	var is_dedicated: bool = false
	var host_secret: String = ""
	var status_text: String = ""


class ServiceResult extends RefCounted:
	var ok: bool = false
	var offline: bool = false
	var message: String = ""
	var courses: Array[CourseSummary] = []
	var makers: Array[MakerEntry] = []
	var room: RoomSummary
	var single_course: CourseSummary


static var _provider: CourseWorldService
static var _default_provider: CourseWorldService


static func set_provider(provider: CourseWorldService) -> void:
	_provider = provider


static func reset_provider() -> void:
	_provider = null
	_default_provider = null


static func active() -> CourseWorldService:
	if _provider != null:
		return _provider
	if _default_provider == null:
		_default_provider = HttpCourseWorldService.new()
	return _default_provider


static func normalize_id(raw_code: String) -> String:
	var clean: String = ""
	for i: int in raw_code.length():
		var ch: String = raw_code[i].to_upper()
		if (ch >= "0" and ch <= "9") or (ch >= "A" and ch <= "Z"):
			clean += ch
	return clean


func is_online() -> bool:
	return false


func server_url() -> String:
	return G.config.course_world_url


func check_health_async(_host: Node, _override_url: String = "") -> ServiceResult:
	var res: ServiceResult = ServiceResult.new()
	res.ok = is_online()
	res.offline = not is_online()
	res.message = Locale.tr_key(&"course_world.status_online") if res.ok \
		else Locale.tr_key(&"course_world.backend_pending")
	return res


func fetch_courses_async(
	_host: Node,
	tab: String,
	query: String = "",
	style_filter: String = "",
	difficulty_filter: String = "",
) -> ServiceResult:
	return fetch_courses(tab, query, style_filter, difficulty_filter)


func lookup_id_async(_host: Node, raw_code: String) -> ServiceResult:
	return lookup_id(raw_code)


func download_course_async(_host: Node, course: CourseSummary) -> ServiceResult:
	return download_course(course)


func upload_course_async(_host: Node, _document: Dictionary, _metadata: Dictionary = {}) -> ServiceResult:
	var res: ServiceResult = ServiceResult.new()
	res.ok = false
	res.offline = true
	res.message = Locale.tr_key(&"course_world.backend_pending")
	return res


func fetch_course_document_async(_host: Node, course: CourseSummary) -> ServiceResult:
	var res: ServiceResult = ServiceResult.new()
	if course == null:
		res.message = Locale.tr_key(&"course_world.id_not_found")
		return res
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
	return download_course(course)


func fetch_courses(
	tab: String, query: String = "", style_filter: String = "", difficulty_filter: String = ""
) -> ServiceResult:
	if tab == "downloaded":
		return _fetch_local_courses(query, style_filter, difficulty_filter)
	var res: ServiceResult = ServiceResult.new()
	res.ok = false
	res.offline = true
	res.message = Locale.tr_key(&"course_world.backend_pending")
	return res


func lookup_id(raw_code: String) -> ServiceResult:
	var res: ServiceResult = ServiceResult.new()
	var code: String = normalize_id(raw_code)
	if code.length() < 6:
		res.ok = false
		res.offline = false
		res.message = Locale.tr_key(&"course_world.id_invalid")
		return res
	res.ok = false
	res.offline = true
	res.message = Locale.tr_key(&"course_world.backend_pending")
	return res


func download_course(course: CourseSummary) -> ServiceResult:
	var res: ServiceResult = ServiceResult.new()
	if course != null and not course.local_filename.is_empty():
		res.ok = true
		res.single_course = course
		return res
	res.ok = false
	res.offline = true
	res.message = Locale.tr_key(&"course_world.backend_pending")
	return res


func fetch_leaderboard(_tab: String) -> ServiceResult:
	var res: ServiceResult = ServiceResult.new()
	res.ok = false
	res.offline = true
	res.message = Locale.tr_key(&"course_world.backend_pending")
	return res


func request_matchmaking(_mode: String) -> ServiceResult:
	var res: ServiceResult = ServiceResult.new()
	res.ok = false
	res.offline = true
	res.message = Locale.tr_key(&"course_world.backend_pending")
	return res


func create_friend_room(_mode: String, _max_players: int) -> ServiceResult:
	var res: ServiceResult = ServiceResult.new()
	res.ok = false
	res.offline = true
	res.message = Locale.tr_key(&"course_world.backend_pending")
	return res


func join_friend_room(room_code: String) -> ServiceResult:
	var res: ServiceResult = ServiceResult.new()
	if normalize_id(room_code).length() < 4:
		res.ok = false
		res.offline = false
		res.message = Locale.tr_key(&"course_world.id_invalid")
		return res
	res.ok = false
	res.offline = true
	res.message = Locale.tr_key(&"course_world.backend_pending")
	return res


func start_endless(_difficulty: String) -> ServiceResult:
	var res: ServiceResult = ServiceResult.new()
	res.ok = false
	res.offline = true
	res.message = Locale.tr_key(&"course_world.backend_pending")
	return res


func _fetch_local_courses(
	query: String, style_filter: String = "", difficulty_filter: String = ""
) -> ServiceResult:
	var res: ServiceResult = ServiceResult.new()
	res.ok = true
	var needle: String = query.strip_edges().to_lower()
	var id_needle: String = normalize_id(query)
	var style_needle: String = style_filter.strip_edges().to_upper()
	var diff_needle: String = difficulty_filter.strip_edges().to_lower()

	for filename: String in CourseWorldStore.list_downloaded():
		var decoded: LevelCodecV1.Result = CourseWorldStore.read_downloaded(filename)
		if not decoded.succeeded():
			continue
		var summary: CourseSummary = _build_summary_from_document(decoded.document, filename, true)
		if _matches_local_filter(summary, needle, id_needle, style_needle, diff_needle):
			res.courses.append(summary)

	var directory: String = GM._fix_path(G.directorio)
	for filename: String in LevelFiles.list(directory):
		var decoded: LevelCodecV1.Result = LevelFiles.read(directory, filename, G.drez)
		if not decoded.succeeded():
			continue
		var summary: CourseSummary = _build_summary_from_document(decoded.document, filename, false)
		if _matches_local_filter(summary, needle, id_needle, style_needle, diff_needle):
			res.courses.append(summary)
	return res


func _build_summary_from_document(
	document: Dictionary, filename: String, is_downloaded_store: bool
) -> CourseSummary:
	var meta: Dictionary = document.get("meta", {})
	var settings: Dictionary = document.get("settings", {})
	var summary: CourseSummary = CourseSummary.new()
	var raw_id: String = str(meta.get("course_world_id", "")).strip_edges()
	if raw_id.is_empty():
		summary.course_id = LevelFiles.title_of(filename)
	else:
		summary.course_id = CourseWorldStore.format_display_id(raw_id)
	summary.title = str(meta.get("title", LevelFiles.title_of(filename)))
	summary.author = str(meta.get("author", Locale.tr_key(&"browser.unknown_author")))
	summary.description = str(meta.get("description", ""))
	var raw_style: String = str(settings.get("game_style", meta.get("style", "SMW"))).strip_edges()
	summary.style = raw_style.to_upper() if not raw_style.is_empty() else "SMW"
	var raw_theme: String = str(settings.get("theme", meta.get("theme", "ground"))).strip_edges()
	summary.theme = raw_theme.to_lower() if not raw_theme.is_empty() else "ground"
	var raw_diff: String = str(meta.get("difficulty", "normal")).strip_edges()
	summary.difficulty = raw_diff.to_lower() if not raw_diff.is_empty() else "normal"
	summary.likes = maxi(0, int(meta.get("likes", 0)))
	summary.plays = maxi(0, int(meta.get("plays", 0)))
	var clears: int = maxi(0, int(meta.get("clears", 0)))
	if summary.plays > 0:
		summary.clear_rate = snappedf(clampf(float(clears) / float(summary.plays) * 100.0, 0.0, 100.0), 0.01)
	summary.world_record_ms = maxi(0, int(meta.get("world_record_ms", 0)))
	var raw_tags: Variant = meta.get("tags", [])
	if raw_tags is Array:
		for item: Variant in raw_tags:
			summary.tags.append(int(item))
	summary.downloaded = true
	if is_downloaded_store:
		summary.downloaded_filename = filename
		summary.local_filename = ""
	else:
		summary.local_filename = filename
		summary.downloaded_filename = ""
	return summary


func _matches_local_filter(
	summary: CourseSummary,
	needle: String,
	id_needle: String,
	style_needle: String,
	diff_needle: String,
) -> bool:
	if not style_needle.is_empty() and style_needle != "ANY":
		if summary.style.to_upper() != style_needle:
			return false
	if not diff_needle.is_empty() and diff_needle != "any":
		if summary.difficulty.to_lower() != diff_needle:
			return false
	if not needle.is_empty():
		var norm_id: String = normalize_id(summary.course_id)
		var matched: bool = (
			summary.title.to_lower().contains(needle)
			or summary.author.to_lower().contains(needle)
			or summary.course_id.to_lower().contains(needle)
			or (not id_needle.is_empty() and norm_id.contains(id_needle))
		)
		if not matched:
			return false
	return true
