class_name LevelMigrations
extends RefCounted

const CURRENT_VERSION: int = 1


static func validate_version(document: Dictionary) -> String:
	var version: Variant = document.get("schema_version")
	if not (version is int or version is float):
		return "schema_version must be an integer."
	if not is_finite(float(version)) or version != floorf(float(version)) or version < 1:
		return "schema_version must be a positive integer."
	# Future versions can apply one migration per version before validating the current schema.
	if version != CURRENT_VERSION:
		return "Unsupported schema_version: %s." % str(version)
	return ""
