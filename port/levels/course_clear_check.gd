class_name CourseClearCheck
extends RefCounted
## Computes and verifies canonical playable-content SHA-256 hashes for Course World clear checks.

const META_HASH_KEY: String = "clear_check_sha256"
const META_CLEARED_UTC_KEY: String = "cleared_utc"


static func content_sha256(document: Dictionary) -> String:
	var checked: LevelCodecV1.Result = LevelCodecV1.validate(document)
	if not checked.succeeded():
		return ""
	var normalized: Dictionary = checked.document
	var canonical: Dictionary = {
		"schema_version": int(normalized.get("schema_version", 1)),
		"settings": normalized.get("settings", {}),
		"tiles": normalized.get("tiles", []),
		"entities": normalized.get("entities", []),
		"links": normalized.get("links", []),
	}
	if normalized.has("legacy_worlds"):
		canonical["legacy_worlds"] = normalized["legacy_worlds"]
	var serialized: String = JSON.stringify(canonical, "", true, false)
	var ctx: HashingContext = HashingContext.new()
	if ctx.start(HashingContext.HASH_SHA256) != OK:
		return ""
	if ctx.update(serialized.to_utf8_buffer()) != OK:
		return ""
	return ctx.finish().hex_encode().to_lower()


static func is_cleared(document: Dictionary) -> bool:
	var raw_meta: Variant = document.get("meta")
	if not raw_meta is Dictionary:
		return false
	var stored: String = str((raw_meta as Dictionary).get(META_HASH_KEY, "")).strip_edges().to_lower()
	if stored.is_empty():
		return false
	var digest: String = content_sha256(document)
	return not digest.is_empty() and stored == digest


static func mark_cleared(document: Dictionary) -> Dictionary:
	var digest: String = content_sha256(document)
	if digest.is_empty():
		return {}
	var updated: Dictionary = document.duplicate(true)
	var meta: Dictionary = (updated.get("meta", {}) as Dictionary).duplicate(true)
	meta[META_HASH_KEY] = digest
	meta[META_CLEARED_UTC_KEY] = Time.get_datetime_string_from_system(true) + "Z"
	updated["meta"] = meta
	return updated


static func mark_file_cleared(directory: String, filename: String) -> String:
	if not LevelFiles.is_level_filename(filename) or not filename.to_lower().ends_with(".json"):
		return "Only Schema v1 .smmne.json levels support clear checks."
	var full_path: String = directory.path_join(filename)
	var decoded: LevelCodecV1.Result = LevelCodecV1.read(full_path)
	if not decoded.succeeded():
		return decoded.error
	var updated: Dictionary = mark_cleared(decoded.document)
	if updated.is_empty():
		return "Could not compute clear-check hash."
	return LevelCodecV1.write(full_path, updated)
