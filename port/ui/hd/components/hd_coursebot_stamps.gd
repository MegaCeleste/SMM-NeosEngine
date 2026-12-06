class_name HdCoursebotStamps
extends RefCounted
## Resolves localized Coursebot tag stamp sheets, regions and level metadata labels.

const TAG_COUNT: int = 15
const STAMP_SIZE: Vector2 = Vector2(405.0, 228.0)
const COLUMNS: int = 3
const STYLE_LABELS: Array[String] = ["SMB", "SMB3", "SMW", "NSMBU"]


static func localized_sheet() -> Texture2D:
	return HdLocaleAssets.texture_with_ext("coursebot/tag_stamps", "sheet", "png")


static func region_for_tag(tag_index: int) -> Rect2:
	if tag_index < 0 or tag_index >= TAG_COUNT:
		return Rect2()
	var col: int = tag_index % COLUMNS
	var row: int = int(tag_index / float(COLUMNS))
	return Rect2(float(col) * STAMP_SIZE.x, float(row) * STAMP_SIZE.y, STAMP_SIZE.x, STAMP_SIZE.y)


static func tag_indices(meta: Dictionary) -> Array[int]:
	var raw: Variant = meta.get("tags", [-1, -1])
	var result: Array[int] = [-1, -1]
	if raw is Array:
		for slot: int in mini(2, raw.size()):
			var value: Variant = raw[slot]
			if value is int or value is float:
				var idx: int = int(value)
				result[slot] = idx if idx >= 0 and idx < TAG_COUNT else -1
	return result


static func primary_tag(meta: Dictionary) -> int:
	var tags: Array[int] = tag_indices(meta)
	if tags[0] >= 0:
		return tags[0]
	return tags[1]


static func tag_label(tag_index: int) -> String:
	if tag_index >= 0 and tag_index <= 13:
		return str(Locale.by_legacy_id(52 + tag_index))
	if tag_index == 14:
		return str(Locale.by_legacy_id(87))
	return "---"


static func style_label(settings: Dictionary) -> String:
	var raw: Variant = settings.get("game_style", "smw")
	if raw is String:
		var upper: String = String(raw).to_upper()
		if upper in STYLE_LABELS:
			return upper
	if raw is int or raw is float:
		var idx: int = int(raw)
		if idx >= 0 and idx < STYLE_LABELS.size():
			return STYLE_LABELS[idx]
	return "SMW"


static func theme_label(settings: Dictionary) -> String:
	var theme_id: String = ThemeRegistry.canonical_id(settings.get("theme", "ground"), &"ground")
	var formatted: String = theme_id.capitalize()
	if settings.get("night_mode") == true:
		return "%s · Night" % formatted
	return formatted


static func clear_condition_text(settings: Dictionary) -> String:
	var condition: Variant = settings.get("clear_condition")
	if not condition is Dictionary:
		return str(Locale.by_legacy_id(165))
	var cond_type: int = int(condition.get("type", 0))
	if cond_type >= 0 and cond_type <= 3:
		return str(Locale.by_legacy_id(46 + cond_type)).replace("#", " ")
	var count: int = int(condition.get("count", 0))
	if count > 0:
		return "%s (%d)" % [str(Locale.by_legacy_id(84)), count]
	return str(Locale.by_legacy_id(84))
