class_name Locale
extends RefCounted
## Reads OpenWE's offline text catalogs using the persisted legacy language index.

const LANGUAGES: Array[String] = ["es", "en", "pt", "it", "zh_CN"]
const ENGLISH: int = 1
const LEGACY_COUNT: int = 203
const LEGACY_KEYS: Dictionary[StringName, int] = {&"settings.shadows": 202}

static var _catalogs: Dictionary[int, Dictionary] = {}


static func language_index() -> int:
	var index: float = G.config.language
	if index >= 0.0 and index < LANGUAGES.size() and index == floorf(index):
		return int(index)
	return ENGLISH


static func tr_key(key: StringName) -> String:
	if LEGACY_KEYS.has(key):
		var legacy_text: Variant = by_legacy_id(LEGACY_KEYS[key])
		return legacy_text if legacy_text is String else String(key)
	var active: Dictionary = _catalog(language_index()).get("text", {})
	var english: Dictionary = _catalog(ENGLISH).get("text", {})
	return _resolve_key(key, active, english)


static func by_legacy_id(id: int) -> Variant:
	if id < 0 or id >= LEGACY_COUNT:
		return null
	var active: Array = _catalog(language_index()).get("legacy", [])
	if id < active.size() and active[id] is String:
		return active[id]
	var english: Array = _catalog(ENGLISH).get("legacy", [])
	return english[id] if id < english.size() and english[id] is String else null


static func _resolve_key(key: StringName, active: Dictionary, english: Dictionary) -> String:
	var text: Variant = active.get(String(key))
	if text is String:
		return text
	text = english.get(String(key))
	return text if text is String else String(key)


static func _catalog(index: int) -> Dictionary:
	if not _catalogs.has(index):
		var path: String = "res://localization/%s.json" % LANGUAGES[index]
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary and parsed.get("legacy") is Array and parsed.get("text") is Dictionary:
			_catalogs[index] = parsed
		else:
			push_error("Cannot load localization catalog %s" % path)
			_catalogs[index] = {}
	return _catalogs[index]
