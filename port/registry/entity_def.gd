class_name EntityDef
extends Resource
## Bridge between a level record and its editor and runtime representations.

enum Category { TERRAIN, BLOCKS, ITEMS, ENEMIES, BOSSES, GIMMICKS, DECORATIONS, AUDIO }

const EDITOR_PROPS: StringName = &"smmne_entity_props"

@export var id: StringName
@export var legacy_object_name: StringName
@export var legacy_editor_object: StringName
@export var category: Category
@export var display_name: String
@export var editor_sprite: int = -1
@export var spawn_offset: Vector2
@export var runtime_script: Script
@export var runtime_object_id: int = -1
@export var runtime_parent_id: int = -1
@export var presentation_mode: GMClass.PresentationMode = GMClass.PresentationMode.TICK_ONLY
@export var casts_shadow: bool = true
@export var legacy_kind: String = "entity"
@export var editable_props: Array[EntityPropDef] = []
@export var net_sync_enabled: bool = false
@export var net_sync_global: bool = false

## Built-in migrations can keep their original position in the play conversion order.
var uses_legacy_spawn_slot: bool = false
## Let canvas controls receive the press before treating a stationary click as inspection.
var inspect_on_release: bool = false


func normalize_props(input: Dictionary) -> Dictionary:
	var props: Dictionary = input.duplicate(true)
	for prop: EntityPropDef in property_definitions():
		var name: String = String(prop.name)
		props[name] = prop.normalize(props.get(name, prop.default_value))
	return props


func import_props(legacy: Dictionary) -> Dictionary:
	var props: Dictionary = legacy.duplicate(true)
	for prop: EntityPropDef in property_definitions():
		var name: String = String(prop.name)
		var alias: String = String(prop.legacy_key)
		if not alias.is_empty() and props.has(alias):
			props[name] = props[alias]
			if name != alias:
				props.erase(alias)
	return normalize_props(props)


func property_definitions() -> Array[EntityPropDef]:
	return editable_props


## Override to read the current values of typed properties owned by an existing editor object.
func read_editor_props(inst: GMObject) -> Dictionary:
	return inst.get_meta(EDITOR_PROPS, {}).duplicate(true)


## Override to apply normalized values to a typed editor object and call super to retain extensions.
func apply_editor_props(inst: GMObject, props: Dictionary) -> void:
	inst.set_meta(EDITOR_PROPS, props.duplicate(true))


## Override to draw a custom preview in the shared editor marker.
func draw_editor_preview(inst: GMObject) -> void:
	var marker: RegisteredEditorMarker = inst as RegisteredEditorMarker
	if marker != null:
		marker.draw_default_preview()
	else:
		inst.draw_self()


## Override for variants that select different runtime objects.
func select_runtime_object(_props: Dictionary) -> int:
	return runtime_object_id


## Override to bind normalized values to the runtime script after its create event.
func apply_runtime_props(_inst: GMObject, _props: Dictionary) -> void:
	pass


## Returns true if instances of this definition should be replicated over the network.
func should_net_sync() -> bool:
	if net_sync_enabled:
		return true
	return category in [Category.BLOCKS, Category.ITEMS, Category.ENEMIES, Category.BOSSES, Category.GIMMICKS]
