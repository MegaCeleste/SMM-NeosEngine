class_name LegacyLevelData
extends RefCounted
## Translates v1 records for the transitional editor and play loaders.

const ENTITY_SECTIONS: Dictionary = {
	"DECORACION": "decoration", "NIVEL": "entity", "TUBERIAS": "pipe",
	"CANNON": "cannon", "PLATAFORMAS": "platform", "PUERTAS": "door",
}
const META_FIELDS: Dictionary = {"user": "author", "date": "date", "time": "time", "description": "description"}
const SETTING_FIELDS: Dictionary = {
	"entorno": "theme", "cronometro": "time_limit", "autoavance": "autoscroll_speed",
	"ground2": "start_ground_y", "size": "width", "ds_s": "sound_mode",
}
const STYLES: Array[String] = ["smb", "smb3", "smw", "nsmbu"]
const SETTING_DEFAULTS: Dictionary = {
	"user": "", "date": "", "time": "", "etiqueta1": -1, "etiqueta2": -1,
	"apariencia": 2, "entorno": "ground", "cronometro": 300, "autoavance": 0, "modo_noche": 0,
	"ground2": 352, "ground3_x": 480, "ground3_y": 352, "size": 496,
	"water_level": 416, "water_level_limit": 416, "water_level_speed": 0.2,
	"condiciones": 0, "condiciones_type": 0, "condiciones_object": 0, "condiciones_count": 0,
	"ds_s": 0, "meteorites": 0,
}
const ENTITY_ID: String = "_entity_id"
const ENTITY_PROPS: String = "_entity_props"
const ENTITY_RECORD: String = "_entity_record"
const RECORD_KEYS: StringName = &"smmne_level_record"


static func from_sections(source: Dictionary, title: String = "") -> Dictionary:
	var main: Variant = source.get("MAIN")
	if not main is Dictionary:
		return {}
	var settings_list: Variant = main.get("AJUSTES")
	if not settings_list is Array or settings_list.is_empty() or not settings_list[0] is Dictionary:
		return {}
	var document: Dictionary = _from_settings(settings_list[0], title)
	var extras: Dictionary = source.duplicate(true)
	extras.erase("MAIN")
	document["legacy_worlds"] = extras
	var ground: Variant = main.get("SUELO", [])
	if not ground is Array or not _append_tiles(document, ground):
		return {}
	var extra_sections: Dictionary = main.duplicate(true)
	for section: String in ENTITY_SECTIONS:
		var rows: Variant = main.get(section, [])
		if not rows is Array or not _append_entities(document, section, rows):
			return {}
		extra_sections.erase(section)
	extra_sections.erase("AJUSTES")
	extra_sections.erase("SUELO")
	if not extra_sections.is_empty():
		document["legacy_sections"] = extra_sections
	if settings_list.size() > 1:
		document["legacy_settings_rows"] = settings_list.slice(1)
	return document


static func _from_settings(source: Dictionary, title: String) -> Dictionary:
	var meta: Dictionary = {"title": title, "tags": [source.get("etiqueta1", -1), source.get("etiqueta2", -1)]}
	var extra: Dictionary = source.duplicate(true)
	for field: String in META_FIELDS:
		if extra.has(field):
			meta[META_FIELDS[field]] = extra[field]
			extra.erase(field)
	var settings: Dictionary = {}
	for field: String in SETTING_FIELDS:
		settings[SETTING_FIELDS[field]] = extra.get(field, SETTING_DEFAULTS[field])
		extra.erase(field)
	settings["theme"] = ThemeRegistry.canonical_id(settings["theme"], &"ground")
	var style: int = int(extra.get("apariencia", 2))
	settings["game_style"] = STYLES[style] if style >= 0 and style < STYLES.size() else style
	settings["night_mode"] = bool(extra.get("modo_noche", 0))
	settings["meteorites"] = bool(extra.get("meteorites", 0))
	settings["goal_pos"] = [extra.get("ground3_x", 480), extra.get("ground3_y", 352)]
	settings["water"] = {
		"level": extra.get("water_level", 416), "limit": extra.get("water_level_limit", 416),
		"speed": extra.get("water_level_speed", 0.2),
	}
	var condition: Dictionary = {
		"type": extra.get("condiciones_type", 0), "object": extra.get("condiciones_object", 0),
		"count": extra.get("condiciones_count", 0),
	}
	settings["clear_condition"] = condition if bool(extra.get("condiciones", 0)) else null
	for field: String in SETTING_DEFAULTS:
		extra.erase(field)
	if settings["clear_condition"] == null:
		for field: String in ["type", "object", "count"]:
			if LevelCodecV1.is_number(condition[field]) and condition[field] != 0:
				extra["condiciones_" + field] = condition[field]
	if not extra.is_empty():
		settings["legacy_props"] = extra
	return {
		"schema_version": LevelMigrations.CURRENT_VERSION, "meta": meta, "settings": settings,
		"tiles": [], "entities": [], "links": [],
	}


static func to_settings(document: Dictionary) -> Dictionary:
	var meta: Dictionary = document["meta"]
	var settings: Dictionary = document["settings"]
	var legacy: Variant = settings.get("legacy_props")
	var source: Dictionary = legacy.duplicate(true) if legacy is Dictionary else {}
	source.merge(SETTING_DEFAULTS)
	for field: String in META_FIELDS:
		var value: Variant = meta.get(META_FIELDS[field])
		if value is String:
			source[field] = value
	for field: String in SETTING_FIELDS:
		var value: Variant = settings.get(SETTING_FIELDS[field])
		if typeof(value) == typeof(SETTING_DEFAULTS[field]) or LevelCodecV1.is_number(value):
			source[field] = value
	source["entorno"] = ThemeRegistry.canonical_id(source["entorno"], &"ground")
	var tags: Variant = meta.get("tags")
	if LevelCodecV1.is_position(tags):
		source["etiqueta1"] = clampi(int(tags[0]), -1, 15)
		source["etiqueta2"] = clampi(int(tags[1]), -1, 15)
	var style: Variant = settings.get("game_style", "smw")
	source["apariencia"] = maxi(0, STYLES.find(style)) if style is String else 2
	source["modo_noche"] = int(settings.get("night_mode") == true)
	source["meteorites"] = int(settings.get("meteorites") == true)
	var goal: Variant = settings.get("goal_pos")
	if LevelCodecV1.is_position(goal):
		source["ground3_x"] = goal[0]
		source["ground3_y"] = goal[1]
	var water: Variant = settings.get("water")
	if water is Dictionary:
		for pair: Array in [["level", "water_level"], ["limit", "water_level_limit"], ["speed", "water_level_speed"]]:
			if LevelCodecV1.is_number(water.get(pair[0])):
				source[pair[1]] = water[pair[0]]
	var condition: Variant = settings.get("clear_condition")
	if condition is Dictionary:
		source["condiciones"] = 1
		for field: String in ["type", "object", "count"]:
			if LevelCodecV1.is_number(condition.get(field)):
				source["condiciones_" + field] = condition[field]
	return source


static func _append_tiles(document: Dictionary, rows: Array) -> bool:
	for row: Variant in rows:
		if not row is Dictionary:
			return false
		var props: Dictionary = row.duplicate(true)
		var object_name: String = str(props.get("object", "obj_ground"))
		var tile: Dictionary = {"x": props.get("x_pos"), "y": props.get("y_pos"), "variant": props.get("index", 0)}
		for key: String in ["x_pos", "y_pos", "index", "object"]:
			props.erase(key)
		if object_name != "obj_ground":
			tile["id"] = "legacy:" + object_name
		if not props.is_empty():
			tile["props"] = props
		document["tiles"].append(tile)
	return true


static func _append_entities(document: Dictionary, section: String, rows: Array) -> bool:
	var kind: String = ENTITY_SECTIONS[section]
	for row: Variant in rows:
		if not row is Dictionary:
			return false
		if section == "NIVEL" and not row.has("object") and row.get(ENTITY_RECORD) is Dictionary:
			document["entities"].append(row[ENTITY_RECORD])
			continue
		var obj: Variant = row.get("object", "obj_tuberia_res" if kind == "pipe" else "")
		if not obj is String or obj.is_empty():
			return false
		if kind == "entity" and obj in ["obj_slopes", "obj_ground_slope"]:
			_merge_slope(document, row)
			continue
		var props: Dictionary = row.duplicate(true)
		for key: String in ["x_pos", "y_pos", "object"]:
			props.erase(key)
		var x: Variant = row.get("x_pos")
		var y: Variant = row.get("y_pos")
		if kind == "door":
			var target: Array = [props.get("door_x", x), props.get("door_y", y)]
			props.erase("door_x")
			props.erase("door_y")
			document["links"].append({
				"type": "door", "a": [x, y], "b": target, "id": canonical_door_id("legacy:" + obj), "props": props,
			})
		else:
			document["entities"].append(_entity_record(row, props, obj, kind, x, y))
	return true


static func canonical_door_id(id: String) -> String:
	if id.begins_with("legacy:"):
		var definition: EntityDef = EntityRegistry.by_editor_object(StringName(id.trim_prefix("legacy:")))
		if definition != null and definition.legacy_kind == "door":
			return String(definition.id)
	return id


static func _entity_record(
	row: Dictionary, props: Dictionary, object_name: String, kind: String, x: Variant, y: Variant
) -> Dictionary:
	if row.has(ENTITY_ID):
		var record: Dictionary = {"id": row[ENTITY_ID], "x": x, "y": y, "props": row[ENTITY_PROPS]}
		if kind != "entity":
			record["kind"] = kind
		return record
	var canonical: Dictionary = EntityRegistry.from_legacy(object_name, x, y, props, kind)
	if not canonical.is_empty():
		return canonical
	return {"id": "legacy:" + object_name, "kind": kind, "x": x, "y": y, "props": props}


static func _merge_slope(document: Dictionary, row: Dictionary) -> void:
	# The source writer emitted the tile frame and subtype in separate sections.
	var tiles: Array = document["tiles"]
	for index: int in tiles.size():
		var tile: Dictionary = tiles[index]
		if tile.has("id") or tile["x"] != row.get("x_pos") or tile["y"] != row.get("y_pos"):
			continue
		var merged: Dictionary = tile.get("props", {}).duplicate(true)
		merged["index"] = tile["variant"]
		merged.merge(row, true)
		tiles.remove_at(index)
		_append_tiles(document, [merged])
		tiles.insert(index, tiles.pop_back())
		return
	_append_tiles(document, [row])


static func to_sections(document: Dictionary) -> Dictionary:
	var main: Dictionary = {"AJUSTES": [to_settings(document)], "SUELO": []}
	for section: String in ENTITY_SECTIONS:
		main[section] = []
	for tile: Dictionary in document["tiles"]:
		var row: Dictionary = tile.get("props", {}).duplicate(true)
		row.merge({
			"object": String(tile.get("id", "legacy:obj_ground")).trim_prefix("legacy:"),
			"x_pos": tile["x"], "y_pos": tile["y"], "index": tile.get("variant", 0),
		}, true)
		main["SUELO"].append(row)
	for entity: Dictionary in document["entities"]:
		var id: String = entity["id"]
		var definition: EntityDef = EntityRegistry.by_id(StringName(id))
		if not id.begins_with("legacy:") and (definition == null or definition.legacy_editor_object.is_empty()):
			main["NIVEL"].append({ENTITY_RECORD: entity})
			continue
		var section: Variant = ENTITY_SECTIONS.find_key(entity.get("kind", "entity"))
		if section != null:
			main[section].append(_editor_row(entity, definition))
	for link: Dictionary in document["links"]:
		var row: Dictionary = link.get("props", {}).duplicate(true)
		var a: Array = link["a"]
		var b: Array = link["b"]
		match link["type"]:
			"door":
				var id: String = String(link.get("id", "legacy:obj_door_res"))
				var definition: EntityDef = EntityRegistry.by_id(StringName(id))
				var object_name: String = id.trim_prefix("legacy:")
				if definition != null and definition.legacy_kind == "door":
					object_name = String(definition.legacy_editor_object)
				row.merge({
					"object": object_name,
					"x_pos": a[0], "y_pos": a[1], "door_x": b[0], "door_y": b[1],
				}, true)
				main["PUERTAS"].append(row)
			"pipe":
				row.merge({"x_pos": a[0], "y_pos": a[1], "t_x_pos": b[0], "t_y_pos": b[1], "warp": 1}, true)
				main["TUBERIAS"].append(row)
	return main


static func _editor_row(entity: Dictionary, definition: EntityDef) -> Dictionary:
	var entity_id: String = entity["id"]
	var row: Dictionary = {"x_pos": entity["x"], "y_pos": entity["y"]}
	var props: Dictionary = entity.get("props", {})
	if entity_id.begins_with("legacy:"):
		row["object"] = entity_id.trim_prefix("legacy:")
		row.merge(props)
		return row
	row["object"] = String(definition.legacy_editor_object)
	if definition is LegacyEntityDef:
		row.merge(props)
	row[ENTITY_ID] = entity_id
	row[ENTITY_PROPS] = props
	return row
