class_name FeaturedCourseCatalog
extends RefCounted
## Loads bundled offline featured courses from res://data/featured_courses/.

const FEATURED_DIR: String = "res://data/featured_courses/"
const BUILTIN_FILES: Array[String] = [
	"smm_001_001.smmne.json",
	"smm_001_002.smmne.json",
	"smm_001_003.smmne.json",
	"smm_001_004.smmne.json",
]

static var _loaded: bool = false
static var _entries: Array[Dictionary] = []


static func reload() -> void:
	_entries.clear()
	_loaded = false
	_ensure_loaded()


static func count() -> int:
	_ensure_loaded()
	return _entries.size()


static func list_summaries(
	tab: String = "popular",
	query: String = "",
	style_filter: String = "",
	difficulty_filter: String = "",
) -> Array[CourseWorldService.CourseSummary]:
	_ensure_loaded()
	var style_needle: String = style_filter.strip_edges().to_upper()
	var diff_needle: String = difficulty_filter.strip_edges().to_lower()
	var query_text: String = query.strip_edges().to_lower()
	var query_id: String = CourseWorldStore.normalize_id(query)

	var filtered: Array[Dictionary] = []
	for entry: Dictionary in _entries:
		if not style_needle.is_empty() and style_needle != "ANY":
			if str(entry["style"]).to_upper() != style_needle:
				continue
		if not diff_needle.is_empty() and diff_needle != "any":
			if str(entry["difficulty"]).to_lower() != diff_needle:
				continue
		if not query_text.is_empty():
			var matched: bool = (
				str(entry["title"]).to_lower().contains(query_text)
				or str(entry["author"]).to_lower().contains(query_text)
				or str(entry["description"]).to_lower().contains(query_text)
				or str(entry["display_id"]).to_lower().contains(query_text)
				or (not query_id.is_empty() and str(entry["normalized_id"]).contains(query_id))
			)
			if not matched:
				continue
		filtered.append(entry)

	if tab == "new":
		filtered.sort_custom(_sort_new)
	else:
		filtered.sort_custom(_sort_popular)

	var summaries: Array[CourseWorldService.CourseSummary] = []
	for entry: Dictionary in filtered:
		summaries.append(_entry_to_summary(entry))
	return summaries


static func find_summary(raw_id: String) -> CourseWorldService.CourseSummary:
	_ensure_loaded()
	var clean: String = CourseWorldStore.normalize_id(raw_id)
	if clean.is_empty():
		return null
	for entry: Dictionary in _entries:
		if str(entry["normalized_id"]) == clean:
			return _entry_to_summary(entry)
	return null


static func get_document(raw_id: String) -> Dictionary:
	_ensure_loaded()
	var clean: String = CourseWorldStore.normalize_id(raw_id)
	if clean.is_empty():
		return {}
	for entry: Dictionary in _entries:
		if str(entry["normalized_id"]) == clean:
			var doc: Dictionary = entry["document"]
			return doc.duplicate(true)
	return {}


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_entries.clear()

	var seen_files: Dictionary[String, bool] = {}
	var filenames: Array[String] = []
	for builtin: String in BUILTIN_FILES:
		if not seen_files.has(builtin):
			seen_files[builtin] = true
			filenames.append(builtin)
	for found: String in DirAccess.get_files_at(FEATURED_DIR):
		if found.to_lower().ends_with(LevelCodecV1.EXTENSION) and not seen_files.has(found):
			seen_files[found] = true
			filenames.append(found)
	filenames.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)

	for filename: String in filenames:
		var path: String = FEATURED_DIR.path_join(filename)
		if not FileAccess.file_exists(path):
			continue
		var decoded: LevelCodecV1.Result = LevelCodecV1.read(path)
		if not decoded.succeeded():
			push_warning("Featured course failed validation (%s): %s" % [filename, decoded.error])
			continue
		var meta: Dictionary = decoded.document.get("meta", {})
		var settings: Dictionary = decoded.document.get("settings", {})
		var raw_id: String = str(meta.get("course_world_id", "")).strip_edges()
		if raw_id.is_empty():
			raw_id = LevelFiles.title_of(filename)
		var norm_id: String = CourseWorldStore.normalize_id(raw_id)
		var display_id: String = CourseWorldStore.format_display_id(norm_id)
		var parsed_tags: Array[int] = []
		var raw_tags: Variant = meta.get("tags", [])
		if raw_tags is Array:
			for tag_val: Variant in raw_tags:
				parsed_tags.append(int(tag_val))
		_entries.append({
			"normalized_id": norm_id,
			"display_id": display_id,
			"filename": filename,
			"created_utc": str(meta.get("created_utc", "")),
			"likes": maxi(0, int(meta.get("likes", 0))),
			"plays": maxi(0, int(meta.get("plays", 0))),
			"clears": maxi(0, int(meta.get("clears", 0))),
			"world_record_ms": maxi(0, int(meta.get("world_record_ms", 0))),
			"title": str(meta.get("title", LevelFiles.title_of(filename))),
			"author": str(meta.get("author", "SMMNE")),
			"description": str(meta.get("description", "")),
			"tags": parsed_tags,
			"style": str(settings.get("game_style", "smw")).strip_edges().to_upper(),
			"theme": str(settings.get("theme", "ground")).strip_edges().to_lower(),
			"difficulty": str(meta.get("difficulty", "normal")).strip_edges().to_lower(),
			"document": decoded.document,
		})


static func _entry_to_summary(entry: Dictionary) -> CourseWorldService.CourseSummary:
	var summary: CourseWorldService.CourseSummary = CourseWorldService.CourseSummary.new()
	var plays: int = int(entry["plays"])
	var clears: int = int(entry["clears"])
	summary.course_id = str(entry["display_id"])
	summary.title = str(entry["title"])
	summary.author = str(entry["author"])
	summary.description = str(entry["description"])
	summary.style = str(entry["style"])
	summary.theme = str(entry["theme"])
	summary.difficulty = str(entry["difficulty"])
	summary.tags = (entry["tags"] as Array[int]).duplicate()
	summary.likes = int(entry["likes"])
	summary.plays = plays
	summary.world_record_ms = int(entry["world_record_ms"])
	summary.clear_rate = snappedf(clampf(float(clears) / float(plays) * 100.0, 0.0, 100.0), 0.01) if plays > 0 else 0.0
	summary.local_filename = ""
	summary.downloaded_filename = CourseWorldStore.find_downloaded_filename(str(entry["normalized_id"]))
	summary.downloaded = not summary.downloaded_filename.is_empty()
	return summary


static func _sort_popular(a: Dictionary, b: Dictionary) -> bool:
	var likes_a: int = int(a["likes"])
	var likes_b: int = int(b["likes"])
	if likes_a != likes_b:
		return likes_a > likes_b
	var plays_a: int = int(a["plays"])
	var plays_b: int = int(b["plays"])
	if plays_a != plays_b:
		return plays_a > plays_b
	var created_a: String = str(a["created_utc"])
	var created_b: String = str(b["created_utc"])
	if created_a != created_b:
		return created_a > created_b
	return str(a["normalized_id"]) < str(b["normalized_id"])


static func _sort_new(a: Dictionary, b: Dictionary) -> bool:
	var created_a: String = str(a["created_utc"])
	var created_b: String = str(b["created_utc"])
	if created_a != created_b:
		return created_a > created_b
	return str(a["normalized_id"]) > str(b["normalized_id"])
