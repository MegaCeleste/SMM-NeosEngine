class_name EditorLevelFiles
extends RefCounted
## Saves the live editor and retains level data that has no editor representation yet.

static var _loaded: Dictionary = {}
static var _unplaced: Dictionary = {}


static func remember(document: Dictionary, unplaced: Dictionary = {}) -> void:
	_loaded = document
	_unplaced = unplaced


static func save(requested_name: String, first_save: bool) -> String:
	var directory: String = GM._fix_path(G.editor.levels_directory)
	var title: String = requested_name if first_save else LevelFiles.title_of(requested_name)
	var filename: String = title + LevelCodecV1.EXTENSION
	if not first_save and requested_name.to_lower().ends_with(".json"):
		filename = requested_name
	if title.is_empty() or not LevelFiles.is_level_filename(filename):
		return "Invalid level filename."
	if first_save and FileAccess.file_exists(directory.path_join(filename)):
		return "A level with this filename already exists."
	if not first_save and requested_name.to_lower().ends_with(LegacySweImporter.EXTENSION):
		filename = _unused_filename(directory, title)
	var status: Error = DirAccess.make_dir_recursive_absolute(directory)
	if status != OK:
		return error_string(status)
	var document: Dictionary = _capture(title, first_save)
	var failure: String = LevelCodecV1.write(directory.path_join(filename), document)
	if failure.is_empty():
		G.editor.save_filename = filename
		G.editor.last_level = filename
		G.editor.guardabot_filename = filename
		_loaded = document
	return failure


static func _unused_filename(directory: String, title: String) -> String:
	var filename: String = title + LevelCodecV1.EXTENSION
	var counter: int = 2
	while FileAccess.file_exists(directory.path_join(filename)):
		filename = "%s (%d)%s" % [title, counter, LevelCodecV1.EXTENSION]
		counter += 1
	return filename


static func _capture(title: String, first_save: bool) -> Dictionary:
	var settings: Dictionary = LegacyLevelData.to_settings(_loaded) if not _loaded.is_empty() else {}
	settings.merge(_capture_settings(first_save), true)
	var sections: Dictionary = LevelSceneRecords.capture(settings)
	for section: String in _unplaced:
		sections[section].append_array(_unplaced[section])
	var document: Dictionary = LegacyLevelData.from_sections({"MAIN": sections}, title)
	if _loaded.is_empty():
		document["meta"]["created_utc"] = Time.get_datetime_string_from_system(true) + "Z"
		return document
	var meta: Dictionary = _loaded["meta"].duplicate(true)
	if not first_save and meta.has("title"):
		document["meta"]["title"] = meta["title"]
	meta.merge(document["meta"], true)
	document["meta"] = meta
	var retained_settings: Dictionary = _loaded["settings"].duplicate(true)
	retained_settings.erase("retile_ground")
	retained_settings.merge(document["settings"], true)
	document["settings"] = retained_settings
	document.erase("legacy_worlds")
	document.merge(_loaded)
	return document


static func _capture_settings(first_save: bool) -> Dictionary:
	var clock: Dictionary = Time.get_datetime_dict_from_system()
	var date: String = "%02d/%02d/%04d" % [clock["day"], clock["month"], clock["year"]]
	var time: String = "%02d:%02d" % [clock["hour"], clock["minute"]]
	var manager: LevelManager = GM.instance_find(A.obj_levelmanager, 0) as LevelManager
	var start: GMObject = GM.instance_find(A.obj_ground2, 0)
	var goal: GMObject = GM.instance_find(A.obj_ground3, 0)
	var water: GMObject = GM.instance_find(A.obj_card_bout, 0)
	return {
		"user": G.config.legacy_profile_author(), "etiqueta1": G.editor.tag_one if first_save else G.editor.loaded_tag_one,
		"etiqueta2": G.editor.tag_two if first_save else G.editor.loaded_tag_two,
		"apariencia": G.level.game_style, "entorno": G.level.theme, "cronometro": manager.leveltime,
		"autoavance": G.level.autoscroll_speed, "modo_noche": G.level.night_mode,
		"ground2": start.y, "ground3_x": goal.x, "ground3_y": goal.y, "size": GM.room_width,
		"water_level": water.pos_y, "water_level_limit": water.pos_y_limit,
		"water_level_speed": G.level.water_speed,
		"date": date, "time": time, "condiciones": G.level.clear_condition_enabled,
		"condiciones_type": G.level.clear_condition_type,
		"condiciones_object": G.level.clear_condition_object, "condiciones_count": G.level.clear_condition_count,
		"ds_s": G.level.sound_table, "meteorites": G.level.meteorites, "description": G.editor.description,
	}
