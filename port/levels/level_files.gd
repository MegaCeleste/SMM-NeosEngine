class_name LevelFiles
extends RefCounted


static func read(directory: String, filename: String, legacy_key: String) -> LevelCodecV1.Result:
	if not is_level_filename(filename):
		return LevelCodecV1.Result.new({}, "Invalid level filename.")
	var path: String = directory.path_join(filename)
	if filename.to_lower().ends_with(LegacySweImporter.EXTENSION):
		var imported: LevelCodecV1.Result = LegacySweImporter.read(path, legacy_key)
		if imported.succeeded():
			imported.document["meta"]["title"] = title_of(filename)
		return imported
	return LevelCodecV1.read(path)


static func is_level_filename(filename: String) -> bool:
	if filename.is_empty() or filename.contains("/") or filename.contains("\\") or filename.contains(":"):
		return false
	var lower: String = filename.to_lower()
	return lower.ends_with(".json") or lower.ends_with(LegacySweImporter.EXTENSION)


static func title_of(filename: String) -> String:
	var lower: String = filename.to_lower()
	if lower.ends_with(LevelCodecV1.EXTENSION):
		return filename.left(-LevelCodecV1.EXTENSION.length())
	if lower.ends_with(LevelCodecV1.LEGACY_JSON_EXTENSION):
		return filename.left(-LevelCodecV1.LEGACY_JSON_EXTENSION.length())
	return filename.get_basename() if is_level_filename(filename) else filename


static func list(directory: String) -> Array[String]:
	var files: Array[String] = []
	for filename: String in DirAccess.get_files_at(directory):
		if is_level_filename(filename):
			files.append(filename)
	files.sort_custom(_comes_before)
	return files


static func _comes_before(first: String, second: String) -> bool:
	var first_legacy: bool = first.to_lower().ends_with(LegacySweImporter.EXTENSION)
	var second_legacy: bool = second.to_lower().ends_with(LegacySweImporter.EXTENSION)
	if first_legacy != second_legacy:
		return not first_legacy
	return first.naturalnocasecmp_to(second) < 0


static func remove(directory: String, filename: String) -> Error:
	if not is_level_filename(filename) or not FileAccess.file_exists(directory.path_join(filename)):
		return ERR_FILE_NOT_FOUND
	return DirAccess.remove_absolute(directory.path_join(filename))
