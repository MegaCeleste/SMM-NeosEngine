class_name LevelCodecV1
extends RefCounted

const EXTENSION: String = ".smmne.json"
const LEGACY_JSON_EXTENSION: String = ".openwe.json"


class Result extends RefCounted:
	var document: Dictionary = {}
	var error: String = ""

	func _init(data: Dictionary = {}, message: String = "") -> void:
		document = data
		error = message

	func succeeded() -> bool:
		return error.is_empty()


static func read(path: String) -> Result:
	if not path.to_lower().ends_with(".json"):
		return Result.new({}, "Expected a .json level path.")
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return Result.new({}, "Could not open level: %s." % error_string(FileAccess.get_open_error()))
	return decode(file.get_as_text())


static func decode(source: String) -> Result:
	var parser: JSON = JSON.new()
	if parser.parse(source) != OK:
		return Result.new({}, "Line %d: %s" % [parser.get_error_line(), parser.get_error_message()])
	return validate(parser.data)


static func write(path: String, document: Dictionary) -> String:
	if not path.to_lower().ends_with(".json"):
		return "Expected a .json level path."
	var checked: Result = validate(document)
	if not checked.succeeded():
		return checked.error
	var temporary: String = "%s.%s.tmp" % [path, Crypto.new().generate_random_bytes(8).hex_encode()]
	var file: FileAccess = FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return error_string(FileAccess.get_open_error())
	var output: Dictionary = checked.document.duplicate()
	output["schema_version"] = LevelMigrations.CURRENT_VERSION
	var written: bool = file.store_string(JSON.stringify(output, "\t", true, true) + "\n")
	file.flush()
	var status: Error = file.get_error() if written else ERR_FILE_CANT_WRITE
	file.close()
	if status == OK:
		status = DirAccess.rename_absolute(temporary, path)
	if status != OK:
		DirAccess.remove_absolute(temporary)
		return error_string(status)
	return ""


static func validate(value: Variant) -> Result:
	if not value is Dictionary:
		return Result.new({}, "A level must be a JSON object.")
	var document: Dictionary = value
	var version_error: String = LevelMigrations.validate_version(document)
	if not version_error.is_empty():
		return Result.new({}, version_error)
	for field: String in ["meta", "settings"]:
		if not document.get(field) is Dictionary:
			return Result.new({}, "%s must be an object." % field)
	for field: String in ["tiles", "entities", "links"]:
		if not document.get(field) is Array:
			return Result.new({}, "%s must be an array." % field)
		for record: Variant in document[field]:
			if not record is Dictionary or not _valid_record(field, record):
				return Result.new({}, "Invalid record in %s." % field)
	var normalized: Dictionary = document.duplicate()
	var settings: Dictionary = document["settings"]
	if settings.has("theme"):
		var theme_id: String = ThemeRegistry.canonical_id(settings["theme"])
		if theme_id.is_empty():
			return Result.new({}, "Unknown level theme.")
		settings = settings.duplicate()
		settings["theme"] = theme_id
		normalized["settings"] = settings
	var entities: Array[Dictionary] = []
	for entity: Dictionary in document["entities"]:
		if String(entity["id"]).begins_with("legacy:"):
			var canonical: Dictionary = EntityRegistry.from_legacy(
				String(entity["id"]).trim_prefix("legacy:"), entity["x"], entity["y"],
				entity.get("props", {}), entity.get("kind", "entity")
			)
			if not canonical.is_empty():
				entities.append(canonical)
				continue
		var definition: EntityDef = EntityRegistry.by_id(StringName(entity["id"]))
		if definition != null:
			entity = entity.duplicate()
			entity["id"] = String(definition.id)
			entity["props"] = definition.normalize_props(entity.get("props", {}))
			if definition.legacy_kind != "entity":
				entity["kind"] = definition.legacy_kind
		entities.append(entity)
	normalized["entities"] = entities
	var links: Array[Dictionary] = []
	for link: Dictionary in document["links"]:
		if link["type"] == "door" and link.get("id") is String:
			link = link.duplicate()
			link["id"] = LegacyLevelData.canonical_door_id(link["id"])
		links.append(link)
	normalized["links"] = links
	return Result.new(normalized)


static func _valid_record(section: String, record: Dictionary) -> bool:
	if not record.get("props", {}) is Dictionary:
		return false
	if section == "links":
		return record.get("type") is String and is_position(record.get("a")) and is_position(record.get("b"))
	if not is_number(record.get("x")) or not is_number(record.get("y")):
		return false
	if section == "entities":
		return record.get("id") is String and not String(record["id"]).is_empty()
	return is_number(record.get("variant", 0))


static func is_number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))


static func is_position(value: Variant) -> bool:
	return value is Array and value.size() == 2 and is_number(value[0]) and is_number(value[1])
