class_name ThemeRegistry
extends RefCounted

const Defaults = preload("default_themes.gd")

static var _themes: Dictionary[StringName, ThemeDef] = {}


static func register(definition: ThemeDef) -> bool:
	_ensure_defaults()
	return _register(definition)


static func by_id(value: Variant) -> ThemeDef:
	_ensure_defaults()
	if value is String or value is StringName:
		return _themes.get(StringName(value))
	return null


static func canonical_id(value: Variant, fallback: StringName = &"") -> String:
	var definition: ThemeDef = by_id(value)
	return String(definition.id if definition != null else fallback)


static func current() -> ThemeDef:
	var definition: ThemeDef = by_id(G.bg_level)
	return definition if definition != null else _themes[&"ground"]


static func is_night() -> bool:
	return G.modo_noche == 1.0


static func low_gravity() -> bool:
	return is_night() and current().night_low_gravity


static func float_physics() -> bool:
	var definition: ThemeDef = current()
	return definition.night_float_physics if is_night() else definition.day_float_physics


static func tileset_id() -> String:
	return String(current().legacy_tileset)


static func has_water_surface() -> bool:
	var definition: ThemeDef = current()
	var night: bool = is_night()
	return definition.liquid_at(night) == ThemeDef.Liquid.WATER and not definition.full_swim_at(night)


static func _ensure_defaults() -> void:
	if _themes.is_empty():
		for definition: ThemeDef in Defaults.definitions():
			_register(definition)


static func _register(definition: ThemeDef) -> bool:
	if definition == null or definition.id.is_empty():
		return false
	var names: Array[StringName] = [definition.id]
	for alias: StringName in definition.aliases:
		if alias.is_empty() or names.has(alias):
			return false
		names.append(alias)
	for theme_name: StringName in names:
		if _themes.has(theme_name):
			return false
	for theme_name: StringName in names:
		_themes[theme_name] = definition
	return true
