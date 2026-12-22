extends Node

const LOAD_GUARDABOT = preload("res://objects/ui/obj_load_guardabot.gd")
const KEY: String = "level-codec-test"
const PATH: String = "user://codec.smmne.json"

var _failures: int = 0


func _ready() -> void:
	_test_legacy_round_trip()
	_test_invalid_input()
	_test_openwe_compatibility()
	_test_course_world_store_and_featured()
	_test_restart_safe_guardabot_play()
	print("Level codec tests: %d failed" % _failures)
	await GM._quit_for_test(1 if _failures else 0)


func _test_legacy_round_trip() -> void:
	var source: Dictionary = {
		"MAIN": {
			"AJUSTES": [{
				"user": "Creator", "apariencia": 2, "description": "Tracks", "water_level": 336,
				"condiciones": 0, "condiciones_count": 5,
			}],
			"SUELO": [{"x_pos": 32, "y_pos": 48, "index": 44}],
			"NIVEL": [
				{"object": "obj_slopes", "x_pos": 32, "y_pos": 48, "rotacion": 90},
				{"object": "obj_cinta_res", "x_pos": 64, "y_pos": 48, "width": 5, "color": 1, "direct_t": 1},
				{"object": "obj_cinta_on_res", "x_pos": 128, "y_pos": 48, "width": 4, "color": 0, "direct_t": 3},
			],
			"DECORACION": [{"object": "obj_decoracion_1", "x_pos": 96, "y_pos": 32, "index": 2}],
			"TUBERIAS": [{"x_pos": 128, "y_pos": 16, "warp": 1, "t_x_pos": 256, "t_y_pos": 32}],
			"CANNON": [{"object": "obj_cannon_res", "x_pos": 16, "y_pos": 48, "up": 1}],
			"PLATAFORMAS": [{"object": "obj_platform_res", "x_pos": 192, "y_pos": 64, "width": 6}],
			"PUERTAS": [{"object": "obj_door_res", "x_pos": 208, "y_pos": 64, "door_x": 240, "door_y": 80}],
		},
		"SUB1": {"AJUSTES": [{"description": "Subworld"}], "custom": [1, 2]},
	}
	var long_keys: LevelCodecV1.Result = LegacySweImporter.decode(_encode(source), KEY)
	var short_keys: LevelCodecV1.Result = LegacySweImporter.decode(_encode(_shorten(source)), KEY)
	_check(long_keys.succeeded() and short_keys.succeeded(), "Both legacy layouts import.")
	if not long_keys.succeeded() or not short_keys.succeeded():
		return
	short_keys.document["settings"].erase("retile_ground")
	_check(long_keys.document == short_keys.document, "Both layouts normalize to the same records.")
	_check(LevelCodecV1.write(PATH, long_keys.document).is_empty(), "Imported records save as v1.")
	var reloaded: LevelCodecV1.Result = LevelCodecV1.read(PATH)
	_check(reloaded.succeeded() and _same_json(reloaded.document, long_keys.document), "All records survive reload.")
	if not reloaded.succeeded():
		return
	_check(_same_json(reloaded.document["legacy_worlds"]["SUB1"], source["SUB1"]), "Subworld data survives.")
	var settings: Dictionary = LegacyLevelData.to_settings(reloaded.document)
	_check(settings["condiciones"] == 0 and settings["condiciones_count"] == 5, "Disabled condition data survives.")
	var tiles: Array = reloaded.document["tiles"]
	_check(tiles.size() == 1 and tiles[0]["id"] == "legacy:obj_slopes", "Slope records are combined.")
	_check(tiles[0]["variant"] == 44 and tiles[0]["props"]["rotacion"] == 90, "Slope frame and rotation survive.")
	var belts: Array = reloaded.document["entities"].filter(
		func(row: Dictionary) -> bool: return row["id"] in ["smmne:conveyor", "smmne:on_off_conveyor"]
	)
	_check(belts.size() == 2, "Both conveyors survive conversion.")
	if belts.size() == 2:
		_check(belts[0]["props"] == {"width": 5, "fast": true, "direction": 1}, "Conveyor props are normalized.")
		_check(belts[1]["props"] == {"width": 4, "fast": false, "direction": 3}, "Switch belt props are normalized.")


func _test_invalid_input() -> void:
	var corrupt: PackedByteArray = _encode({"MAIN": {"AJUSTES": [{}]}})
	corrupt[0] = 65 if corrupt[0] != 65 else 66
	_check(not LegacySweImporter.decode(corrupt, KEY).succeeded(), "Tampered level fails authentication.")
	corrupt = _encode({"MAIN": {"AJUSTES": [{}]}})
	corrupt[-2] = 48 if corrupt[-2] != 48 else 49
	_check(not LegacySweImporter.decode(corrupt, KEY).succeeded(), "Tampered MAC fails authentication.")
	for version: String in ["0", "2", "1.5", '"1"', "null"]:
		var result: LevelCodecV1.Result = LevelCodecV1.decode('{"schema_version": %s}' % version)
		_check(not result.succeeded() and "schema_version" in result.error, "Invalid version provides an error.")
	_check(not LevelCodecV1.decode("{").succeeded(), "Malformed JSON returns an error.")


func _test_openwe_compatibility() -> void:
	_check(LevelFiles.title_of("old.openwe.json") == "old", "Legacy OpenWE JSON names keep their titles.")
	_check(LevelFiles.title_of("new.smmne.json") == "new", "SMMNE JSON names keep their titles.")
	var source: String = '{"schema_version": 1, "meta": {}, "settings": {}, "tiles": [], "links": [], '
	source += '"entities": [{"id": "openwe:koopa_green", "x": 16, "y": 32, "props": {}}]}'
	var decoded: LevelCodecV1.Result = LevelCodecV1.decode(source)
	_check(decoded.succeeded(), "A level with legacy OpenWE entity IDs decodes.")
	if decoded.succeeded():
		_check(decoded.document["entities"][0]["id"] == "smmne:koopa_green", "Legacy entity IDs are normalized.")


func _test_course_world_store_and_featured() -> void:
	FeaturedCourseCatalog.reload()
	_check(FeaturedCourseCatalog.count() == 4, "Featured catalog loads all 4 bundled courses.")
	_check(CourseWorldStore.normalize_id("smm-001-001") == "SMM001001", "Course ID normalization strips hyphens.")
	_check(CourseWorldStore.format_display_id("smm001001") == "SMM-001-001", "Display ID formats 9-char ID.")
	_check(CourseWorldStore.format_display_id("abc123") == "ABC-123", "Display ID formats 6-char ID.")
	_check(CourseWorldStore.filename_for_id("SMM-001-001") == "smm001001.smmne.json", "Filename derives from ID.")

	var popular: Array[CourseWorldService.CourseSummary] = FeaturedCourseCatalog.list_summaries("popular")
	var newest: Array[CourseWorldService.CourseSummary] = FeaturedCourseCatalog.list_summaries("new")
	_check(popular.size() == 4 and newest.size() == 4, "Both popular and new return 4 featured summaries.")
	if popular.size() == 4:
		_check(popular[0].likes >= popular[1].likes, "Popular courses are sorted by likes descending.")
	if newest.size() == 4:
		_check(newest[0].course_id == "SMM-001-004", "Newest course appears first under new tab.")

	var smb3_list: Array[CourseWorldService.CourseSummary] = FeaturedCourseCatalog.list_summaries(
		"popular", "", "smb3", ""
	)
	_check(smb3_list.size() == 1 and smb3_list[0].course_id == "SMM-001-002", "Style filter matches SMB3 course.")
	var expert_list: Array[CourseWorldService.CourseSummary] = FeaturedCourseCatalog.list_summaries(
		"popular", "", "", "EXPERT"
	)
	_check(
		expert_list.size() == 1 and expert_list[0].course_id == "SMM-001-003",
		"Difficulty filter matches expert course."
	)
	var query_list: Array[CourseWorldService.CourseSummary] = FeaturedCourseCatalog.list_summaries(
		"search", "smm001004", "", ""
	)
	_check(
		query_list.size() == 1 and query_list[0].course_id == "SMM-001-004",
		"Query matches normalized course ID."
	)

	var found_summary: CourseWorldService.CourseSummary = FeaturedCourseCatalog.find_summary("smm-001-001")
	_check(found_summary != null and found_summary.title == "Mushroom Plains", "Case-insensitive ID lookup works.")
	for cid: String in ["SMM-001-001", "SMM-001-002", "SMM-001-003", "SMM-001-004"]:
		var doc: Dictionary = FeaturedCourseCatalog.get_document(cid)
		var validated: LevelCodecV1.Result = LevelCodecV1.validate(doc)
		_check(not doc.is_empty() and validated.succeeded(), "Featured course %s validates cleanly." % cid)

	var invalid_err: String = CourseWorldStore.save_downloaded("BAD-000-001", {"schema_version": 99})
	_check(not invalid_err.is_empty(), "Invalid document is rejected by CourseWorldStore.")

	var doc_one: Dictionary = FeaturedCourseCatalog.get_document("SMM-001-001")
	var save_err: String = CourseWorldStore.save_downloaded("smm-001-001", doc_one, {"title": "Saved Plains"})
	_check(save_err.is_empty(), "Valid course saves to CourseWorldStore.")
	_check(
		CourseWorldStore.find_downloaded_filename("SMM-001-001") == "smm001001.smmne.json",
		"Saved course is found by ID."
	)
	var listed: Array[String] = CourseWorldStore.list_downloaded()
	_check(listed.has("smm001001.smmne.json"), "list_downloaded includes saved filename.")

	var read_by_id: LevelCodecV1.Result = CourseWorldStore.read_downloaded("smm-001-001")
	var read_by_file: LevelCodecV1.Result = CourseWorldStore.read_downloaded("smm001001.smmne.json")
	_check(read_by_id.succeeded() and read_by_file.succeeded(), "Saved course reads by both ID and filename.")
	if read_by_id.succeeded():
		var meta: Dictionary = read_by_id.document.get("meta", {})
		_check(str(meta.get("title", "")) == "Saved Plains", "meta_overrides applies title.")
		_check(str(meta.get("course_world_id", "")) == "SMM-001-001", "course_world_id is normalized and persisted.")

	var updated_err: String = CourseWorldStore.save_downloaded("SMM-001-001", doc_one, {"title": "Updated Plains"})
	_check(updated_err.is_empty(), "Overwriting existing downloaded course succeeds.")
	var reread: LevelCodecV1.Result = CourseWorldStore.read_downloaded("SMM-001-001")
	_check(
		reread.succeeded() and str((reread.document.get("meta", {}) as Dictionary).get("title", "")) == "Updated Plains",
		"Overwritten metadata persists."
	)

	var after_save: CourseWorldService.CourseSummary = FeaturedCourseCatalog.find_summary("SMM-001-001")
	_check(after_save != null and after_save.downloaded, "Featured summary reflects downloaded state.")

	var remove_err: Error = CourseWorldStore.remove_downloaded("SMM-001-001")
	_check(remove_err == OK, "remove_downloaded deletes saved course.")
	_check(
		CourseWorldStore.find_downloaded_filename("SMM-001-001").is_empty(),
		"Removed course is no longer found."
	)
	_check(CourseWorldStore.remove_downloaded("SMM-001-001") == ERR_FILE_NOT_FOUND, "Missing delete returns error.")


func _test_restart_safe_guardabot_play() -> void:
	GM.auto_tick = false
	GM._reset_for_test()
	LOAD_GUARDABOT.clear_active_play()
	GM.game_start(A.rm_logo)
	var persistent: GamePersistence = GM.instance_find(A.obj_persistent, 0) as GamePersistence
	if persistent != null:
		persistent.alarm[4] = -1.0
		persistent.skip_next_room_fade = true

	# 1. active_play_document survives Scr.scr_restart() and clears on leaving rm_guardabot_play.
	var doc_one: Dictionary = FeaturedCourseCatalog.get_document("SMM-001-001")
	LOAD_GUARDABOT.active_play_document = doc_one
	G.levelguardabot = ""
	G.nm_play = 0.0
	GM.room_goto(A.rm_guardabot_play)
	GM.tick()
	_check(G.apariencia == Scr.SMB and G.bg_level == "ground", "active_play_document loads SMB ground course.")
	_check(not LOAD_GUARDABOT.active_play_document.is_empty(), "active_play_document is retained after load.")

	if persistent != null:
		persistent.skip_next_room_fade = true
	Scr.scr_restart(null)
	GM.tick()
	_check(
		G.apariencia == Scr.SMB and G.bg_level == "ground",
		"active_play_document survives Scr.scr_restart()."
	)
	_check(not LOAD_GUARDABOT.active_play_document.is_empty(), "active_play_document remains set after restart.")

	if persistent != null:
		persistent.skip_next_room_fade = true
	GM.room_goto(A.rm_title)
	GM.tick()
	_check(
		LOAD_GUARDABOT.active_play_document.is_empty() and LOAD_GUARDABOT.active_play_directory.is_empty(),
		"Entering non-play room clears active_play state."
	)

	# 2. active_play_directory loads downloaded level, survives restart, and clears on pause leave_level().
	var doc_two: Dictionary = FeaturedCourseCatalog.get_document("SMM-001-002")
	var dl_err: String = CourseWorldStore.save_downloaded("SMM-001-002", doc_two)
	_check(dl_err.is_empty(), "Downloaded fixture saves for restart test.")
	var saved_last_level: String = G.last_level
	LOAD_GUARDABOT.active_play_directory = CourseWorldStore.downloaded_dir()
	G.levelguardabot = CourseWorldStore.filename_for_id("SMM-001-002")
	G.nm_play = 0.0
	if persistent != null:
		persistent.skip_next_room_fade = true
	GM.room_goto(A.rm_guardabot_play)
	GM.tick()
	_check(
		G.apariencia == Scr.SMB3 and G.bg_level == "underground",
		"active_play_directory loads SMB3 underground course."
	)
	_check(G.last_level == saved_last_level, "Playing from active_play_directory does not overwrite G.last_level.")

	if persistent != null:
		persistent.skip_next_room_fade = true
	Scr.scr_restart(null)
	GM.tick()
	_check(
		G.apariencia == Scr.SMB3 and G.bg_level == "underground",
		"active_play_directory survives Scr.scr_restart()."
	)
	_check(not LOAD_GUARDABOT.active_play_directory.is_empty(), "active_play_directory remains set after restart.")

	var pause_menu: GMObject = GM.instance_create(239.0, 0.0, A.obj_menu_pausa)
	if persistent != null:
		persistent.skip_next_room_fade = true
	pause_menu.call("leave_level")
	_check(
		LOAD_GUARDABOT.active_play_directory.is_empty() and LOAD_GUARDABOT.active_play_document.is_empty(),
		"Pause menu leave_level clears active_play state."
	)
	if pause_menu != null and GM.sprite_exists(pause_menu.get("back")):
		GM.sprite_delete(pause_menu.get("back"))
	GM.tick()
	CourseWorldStore.remove_downloaded("SMM-001-002")
	LOAD_GUARDABOT.clear_active_play()
	GM._reset_for_test()


func _encode(source: Dictionary) -> PackedByteArray:
	var b64: String = Marshalls.utf8_to_base64(JSON.stringify(source))
	var mac: PackedByteArray = Crypto.new().hmac_digest(
		HashingContext.HASH_SHA1, KEY.to_utf8_buffer(), b64.to_utf8_buffer()
	)
	var bytes: PackedByteArray = (b64 + mac.hex_encode()).to_utf8_buffer()
	bytes.append(0)
	return bytes


func _shorten(source: Dictionary) -> Dictionary:
	var sections: Dictionary = {}
	for short_name: String in LegacySweImporter.SWE_SECTIONS:
		var long_name: String = LegacySweImporter.SWE_SECTIONS[short_name]
		var aliases: Dictionary = LegacySweImporter.SWE_KEYS.get(long_name, {})
		var rows: Array = []
		for row: Dictionary in source["MAIN"][long_name]:
			var shortened: Dictionary = {}
			for field: String in row:
				var key: Variant = aliases.find_key(field)
				if key == null:
					key = LegacySweImporter.SWE_KEYS_COMMON.find_key(field)
				shortened[field if key == null else key] = row[field]
			rows.append(shortened)
		sections[short_name] = rows
	return {"S0": sections, "SB1": {"S1": source["SUB1"]["AJUSTES"], "custom": source["SUB1"]["custom"]}}


func _check(passed: bool, message: String) -> void:
	if not passed:
		_failures += 1
		printerr("FAIL: ", message)


func _same_json(left: Variant, right: Variant) -> bool:
	var normalized_left: Variant = JSON.parse_string(JSON.stringify(left))
	var normalized_right: Variant = JSON.parse_string(JSON.stringify(right))
	return JSON.stringify(normalized_left) == JSON.stringify(normalized_right)
