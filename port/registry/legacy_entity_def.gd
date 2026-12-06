class_name LegacyEntityDef
extends EntityDef
## Binds existing editor and runtime script members at the legacy object boundary.

var _bindings: Array[EntityPropDef]


func _init(
	key: String, title: String, editor_id: int, runtime_id: int, domain: Category, offset: Vector2
) -> void:
	id = StringName("smmne:" + key)
	display_name = title
	category = domain
	legacy_editor_object = StringName(GM.object_get_name(editor_id))
	editor_sprite = GM.classes[editor_id].sprite
	spawn_offset = offset
	uses_legacy_spawn_slot = true
	if runtime_id >= 0:
		legacy_object_name = StringName(GM.object_get_name(runtime_id))
		runtime_object_id = runtime_id
		casts_shadow = GM.classes[runtime_id].casts_sprite_shadow


func bind(
	properties: Array[EntityPropDef], mode: GMClass.PresentationMode = GMClass.PresentationMode.TICK_ONLY
) -> LegacyEntityDef:
	_bindings = properties
	for property: EntityPropDef in properties:
		if not property.editor_derived:
			editable_props.append(property)
	presentation_mode = mode
	return self


func property_definitions() -> Array[EntityPropDef]:
	return _bindings


func read_editor_props(inst: GMObject) -> Dictionary:
	var props: Dictionary = super(inst)
	for property: EntityPropDef in _bindings:
		props[String(property.name)] = inst[property.editor_fields[0]]
	return props


func apply_editor_props(inst: GMObject, props: Dictionary) -> void:
	super(inst, props)
	for property: EntityPropDef in _bindings:
		var key: String = String(property.name)
		if not props.has(key):
			continue
		for field: StringName in property.editor_fields:
			inst[field] = float(props[key])


func apply_runtime_props(inst: GMObject, props: Dictionary) -> void:
	for property: EntityPropDef in _bindings:
		if maps_runtime_property(inst, property, props):
			for field: StringName in property.runtime_fields:
				inst[field] = float(props[String(property.name)])
	after_spawn(inst, props)


func maps_runtime_property(_inst: GMObject, _property: EntityPropDef, _props: Dictionary) -> bool:
	return true


func after_spawn(_inst: GMObject, _props: Dictionary) -> void:
	pass


static func field(
	property: EntityPropDef, editor_fields: Array[StringName], runtime_fields: Array[StringName],
	editor_derived: bool = false
) -> EntityPropDef:
	property.editor_fields = editor_fields
	property.runtime_fields = runtime_fields
	property.editor_derived = editor_derived
	return property
