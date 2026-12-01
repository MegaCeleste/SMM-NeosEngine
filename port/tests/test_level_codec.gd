extends Node

const KEY: String = "level-codec-test"
const PATH: String = "user://codec.smmne.json"

var _failures: int = 0


func _ready() -> void:
	_test_legacy_round_trip()
	_test_invalid_input()
	_test_openwe_compatibility()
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
