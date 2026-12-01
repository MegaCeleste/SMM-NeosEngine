class_name LegacyEntityProps
extends RefCounted
## Shared legacy fields whose editor and runtime names differ from the schema.

const Def = preload("res://registry/legacy_entity_def.gd")
const Prop = preload("res://registry/entity_prop_def.gd")


static func wings() -> EntityPropDef:
	return Def.field(Prop.bool_prop(&"wings", "Wings", false), [&"wings"], [&"wings"])


static func parachute() -> EntityPropDef:
	return Def.field(
		Prop.bool_prop(&"parachute", "Parachute", false, &"paracaidas"), [&"paracaidas"], [&"paracaidas"]
	)


static func carried_key() -> EntityPropDef:
	return Def.field(Prop.bool_prop(&"has_key", "Carries a Key", false, &"key"), [&"key"], [&"key"])


static func ceiling() -> EntityPropDef:
	return Def.field(Prop.bool_prop(&"ceiling", "Ceiling", false, &"inup"), [&"inup"], [&"inup"], true)


static func contents() -> EntityPropDef:
	return Def.field(
		Prop.int_prop(&"contents", "Contents", 0, -2147483648, 2147483647, &"sprout"), [&"sprout"], [&"sprout"]
	)


static func progressive() -> EntityPropDef:
	return Def.field(
		Prop.bool_prop(&"progressive", "Progressive Item", false, &"progresivo"), [&"progresivo"], [&"progresivo"]
	)


static func direction(choices: Array[int], fallback: int, runtime_fields: Array[StringName]) -> EntityPropDef:
	return Def.field(
		Prop.enum_prop(&"direction", "Direction", choices, fallback, &"direct_t"), [&"direct_t"], runtime_fields
	)


static func rotation(runtime_fields: Array[StringName]) -> EntityPropDef:
	return Def.field(
		Prop.float_prop(&"rotation", "Rotation", 0.0, -2147483648.0, 2147483647.0, &"rotacion"),
		[&"rotacion", &"R"], runtime_fields
	)
