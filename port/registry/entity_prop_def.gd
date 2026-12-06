class_name EntityPropDef
extends Resource

enum Kind { BOOL, INT, FLOAT, ENUM, STRING }

@export var name: StringName
@export var label: String
@export var kind: Kind
@export var minimum: float
@export var maximum: float
@export var options: Array[int] = []
@export var option_labels: PackedStringArray
@export var legacy_key: StringName
var default_value: Variant
var editor_fields: Array[StringName] = []
var runtime_fields: Array[StringName] = []
var editor_derived: bool = false


static func bool_prop(key: StringName, title: String, fallback: bool, alias: StringName = &"") -> EntityPropDef:
	return _make(key, title, Kind.BOOL, fallback, alias)


static func int_prop(
	key: StringName, title: String, fallback: int, low: int, high: int, alias: StringName = &""
) -> EntityPropDef:
	var prop: EntityPropDef = _make(key, title, Kind.INT, fallback, alias)
	prop.minimum = low
	prop.maximum = high
	return prop


static func float_prop(
	key: StringName, title: String, fallback: float, low: float, high: float, alias: StringName = &""
) -> EntityPropDef:
	var prop: EntityPropDef = _make(key, title, Kind.FLOAT, fallback, alias)
	prop.minimum = low
	prop.maximum = high
	return prop


static func enum_prop(
	key: StringName, title: String, choices: Array[int], fallback: int, alias: StringName = &"",
	labels: PackedStringArray = PackedStringArray()
) -> EntityPropDef:
	var prop: EntityPropDef = _make(key, title, Kind.ENUM, fallback, alias)
	prop.options = choices.duplicate()
	prop.option_labels = labels
	return prop


static func string_prop(key: StringName, title: String, fallback: String, alias: StringName = &"") -> EntityPropDef:
	return _make(key, title, Kind.STRING, fallback, alias)


static func _make(key: StringName, title: String, type: Kind, fallback: Variant, alias: StringName) -> EntityPropDef:
	var prop: EntityPropDef = EntityPropDef.new()
	prop.name = key
	prop.label = title
	prop.kind = type
	prop.default_value = fallback
	prop.legacy_key = alias
	return prop


func normalize(value: Variant) -> Variant:
	if kind == Kind.STRING:
		return value if value is String else default_value
	if kind == Kind.BOOL:
		var result: Variant = value if value is bool else default_value
		if _is_number(value) and (value == 0 or value == 1):
			result = value == 1
		return result
	if not _is_number(value):
		return default_value
	var normalized: Variant = default_value
	match kind:
		Kind.INT:
			normalized = int(clampf(float(value), minimum, maximum))
		Kind.FLOAT:
			normalized = clampf(float(value), minimum, maximum)
		Kind.ENUM:
			if value == floorf(float(value)) and int(value) in options:
				normalized = int(value)
	return normalized


func _is_number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))
