class_name CourseWorldStore
extends RefCounted
## Manages locally downloaded Course World levels under user://downloaded_levels/.

const DOWNLOADED_DIR: String = "user://downloaded_levels/"


static func downloaded_dir() -> String:
	return DOWNLOADED_DIR


static func normalize_id(raw_id: String) -> String:
	var clean: String = ""
	for i: int in raw_id.length():
		var ch: String = raw_id[i].to_upper()
		if (ch >= "0" and ch <= "9") or (ch >= "A" and ch <= "Z"):
			clean += ch
	return clean


static func format_display_id(raw_id: String) -> String:
	var clean: String = normalize_id(raw_id)
	if clean.length() == 9:
		return "%s-%s-%s" % [clean.substr(0, 3), clean.substr(3, 3), clean.substr(6, 3)]
	if clean.length() > 3 and clean.length() % 3 == 0:
		var parts: PackedStringArray = PackedStringArray()
		var idx: int = 0
		while idx < clean.length():
			parts.append(clean.substr(idx, 3))
			idx += 3
		return "-".join(parts)
	return clean


static func filename_for_id(raw_id: String) -> String:
	var clean: String = normalize_id(raw_id)
	if clean.is_empty():
		return ""
	return clean.to_lower() + LevelCodecV1.EXTENSION


static func save_downloaded(course_id: String, document: Dictionary, meta_overrides: Dictionary = {}) -> String:
	var clean_id: String = normalize_id(course_id)
	if clean_id.is_empty():
		return "Invalid course ID."
	var checked: LevelCodecV1.Result = LevelCodecV1.validate(document)
	if not checked.succeeded():
		return checked.error
	var payload: Dictionary = checked.document.duplicate(true)
	var meta: Dictionary = (payload.get("meta", {}) as Dictionary).duplicate(true)
	if not meta_overrides.is_empty():
		meta.merge(meta_overrides, true)
	meta["course_world_id"] = format_display_id(clean_id)
	meta["downloaded_utc"] = Time.get_datetime_string_from_system(true) + "Z"
	payload["meta"] = meta
	var dir_path: String = DOWNLOADED_DIR.trim_suffix("/")
	var status: Error = DirAccess.make_dir_recursive_absolute(dir_path)
	if status != OK:
		return error_string(status)
	var target_path: String = DOWNLOADED_DIR.path_join(filename_for_id(clean_id))
	return LevelCodecV1.write(target_path, payload)


static func list_downloaded() -> Array[String]:
	if not DirAccess.dir_exists_absolute(DOWNLOADED_DIR.trim_suffix("/")):
		return []
	return LevelFiles.list(DOWNLOADED_DIR)


static func find_downloaded_filename(raw_id: String) -> String:
	var clean: String = normalize_id(raw_id)
	if clean.is_empty() or not DirAccess.dir_exists_absolute(DOWNLOADED_DIR.trim_suffix("/")):
		return ""
	var direct: String = filename_for_id(clean)
	if FileAccess.file_exists(DOWNLOADED_DIR.path_join(direct)):
		return direct
	for filename: String in list_downloaded():
		if normalize_id(LevelFiles.title_of(filename)) == clean:
			return filename
		var decoded: LevelCodecV1.Result = LevelCodecV1.read(DOWNLOADED_DIR.path_join(filename))
		if decoded.succeeded():
			var meta: Dictionary = decoded.document.get("meta", {})
			var stored_id: String = normalize_id(str(meta.get("course_world_id", "")))
			if stored_id == clean:
				return filename
	return ""


static func read_downloaded(filename_or_id: String) -> LevelCodecV1.Result:
	if LevelFiles.is_level_filename(filename_or_id):
		var direct_path: String = DOWNLOADED_DIR.path_join(filename_or_id)
		if FileAccess.file_exists(direct_path):
			return LevelCodecV1.read(direct_path)
	var matched: String = find_downloaded_filename(filename_or_id)
	if not matched.is_empty():
		return LevelCodecV1.read(DOWNLOADED_DIR.path_join(matched))
	return LevelCodecV1.Result.new({}, "Downloaded course not found.")


static func remove_downloaded(filename_or_id: String) -> Error:
	if LevelFiles.is_level_filename(filename_or_id):
		var direct_path: String = DOWNLOADED_DIR.path_join(filename_or_id)
		if FileAccess.file_exists(direct_path):
			return LevelFiles.remove(DOWNLOADED_DIR, filename_or_id)
	var matched: String = find_downloaded_filename(filename_or_id)
	if not matched.is_empty():
		return LevelFiles.remove(DOWNLOADED_DIR, matched)
	return ERR_FILE_NOT_FOUND
