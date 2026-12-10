class_name CourseWorldService
extends RefCounted
## Pluggable Course World backend service boundary with an offline fallback implementation.


class CourseSummary extends RefCounted:
	var course_id: String = ""
	var title: String = ""
	var author: String = ""
	var style: String = "SMW"
	var theme: String = "ground"
	var difficulty: String = "normal"
	var clear_rate: float = 0.0
	var likes: int = 0
	var plays: int = 0
	var local_filename: String = ""
	var downloaded: bool = false


class MakerEntry extends RefCounted:
	var rank: int = 1
	var maker_id: String = ""
	var name: String = ""
	var points: int = 0
	var clears: int = 0
	var versus_wins: int = 0


class RoomSummary extends RefCounted:
	var room_code: String = ""
	var mode: String = "versus"
	var max_players: int = 4
	var player_count: int = 1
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


static func set_provider(provider: CourseWorldService) -> void:
	_provider = provider


static func reset_provider() -> void:
	_provider = null


static func active() -> CourseWorldService:
	if _provider != null:
		return _provider
	return CourseWorldService.new()


static func normalize_id(raw_code: String) -> String:
	var clean: String = ""
	for i: int in raw_code.length():
		var ch: String = raw_code[i].to_upper()
		if (ch >= "0" and ch <= "9") or (ch >= "A" and ch <= "Z"):
			clean += ch
	return clean


func is_online() -> bool:
	return false


func fetch_courses(
	tab: String, query: String = "", _style_filter: String = "", _difficulty_filter: String = ""
) -> ServiceResult:
	if tab == "downloaded":
		return _fetch_local_courses(query)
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


func _fetch_local_courses(query: String) -> ServiceResult:
	var res: ServiceResult = ServiceResult.new()
	res.ok = true
	var directory: String = GM._fix_path(G.directorio)
	var names: Array[String] = LevelFiles.list(directory)
	var needle: String = query.strip_edges().to_lower()
	for filename: String in names:
		var decoded: LevelCodecV1.Result = LevelFiles.read(directory, filename, G.drez)
		if not decoded.succeeded():
			continue
		var meta: Dictionary = decoded.document.get("meta", {})
		var title: String = str(meta.get("title", filename.get_basename()))
		var author: String = str(meta.get("author", Locale.tr_key(&"browser.unknown_author")))
		if not needle.is_empty():
			if not title.to_lower().contains(needle) and not author.to_lower().contains(needle):
				continue
		var summary: CourseSummary = CourseSummary.new()
		summary.course_id = filename.get_basename()
		summary.title = title
		summary.author = author
		summary.style = str(meta.get("style", "SMW"))
		summary.theme = str(meta.get("theme", "ground"))
		summary.difficulty = "normal"
		summary.local_filename = filename
		summary.downloaded = true
		res.courses.append(summary)
	return res
