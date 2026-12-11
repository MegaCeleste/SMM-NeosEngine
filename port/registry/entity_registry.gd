class_name EntityRegistry
extends RefCounted

const PLAYTEST_INSTANCE: StringName = &"smmne_registry_playtest"
const EDITOR_MARKER: StringName = &"smmne:editor_marker"
const PLAYTEST_ACTIVATED: StringName = &"smmne_playtest_activated"

static var _definitions: Dictionary[StringName, EntityDef] = {}
static var _runtime_names: Dictionary[StringName, EntityDef] = {}
static var _runtime_ids: Dictionary[int, EntityDef] = {}
static var _editor_names: Dictionary[StringName, EntityDef] = {}


static func register(definition: EntityDef) -> Error:
	if definition == null or not _supports_id(definition.id) or definition.id == EDITOR_MARKER:
		return ERR_INVALID_PARAMETER
	if _definitions.has(definition.id):
		return ERR_ALREADY_EXISTS
	if _runtime_names.has(definition.legacy_object_name) or _editor_names.has(definition.legacy_editor_object):
		return ERR_ALREADY_EXISTS
	if _runtime_ids.has(definition.runtime_object_id):
		return ERR_ALREADY_EXISTS
	var property_names: Dictionary[StringName, bool] = {}
	for property: EntityPropDef in definition.property_definitions():
		if property == null or property.name.is_empty():
			return ERR_INVALID_PARAMETER
		if property_names.has(property.name):
			return ERR_INVALID_PARAMETER
		property_names[property.name] = true
	_definitions[definition.id] = definition
	if not definition.legacy_object_name.is_empty():
		_runtime_names[definition.legacy_object_name] = definition
	if definition.runtime_object_id >= 0:
		_runtime_ids[definition.runtime_object_id] = definition
	if not definition.legacy_editor_object.is_empty():
		_editor_names[definition.legacy_editor_object] = definition
	return OK


static func _supports_id(id: StringName) -> bool:
	var path: PackedStringArray = String(id).split(":")
	return path.size() == 2 and not path[0].is_empty() and not path[1].is_empty()


static func by_id(id: StringName) -> EntityDef:
	var definition: EntityDef = _definitions.get(id)
	if definition == null and String(id).begins_with("openwe:"):
		return _definitions.get(StringName("smmne:" + String(id).trim_prefix("openwe:")))
	return definition


static func by_legacy_object(name: StringName) -> EntityDef:
	return _runtime_names.get(name)


static func by_editor_object(name: StringName) -> EntityDef:
	return _editor_names.get(name)


static func editor_marker_object_id() -> int:
	var object_id: int = GM.asset_get_index(String(EDITOR_MARKER))
	if GM.object_exists(object_id) and GM.object_get_name(object_id) == String(EDITOR_MARKER):
		return object_id
	# Keep canvas hit testing on the placement cell regardless of the preview artwork.
	return GM.register_object(
		String(EDITOR_MARKER), RegisteredEditorMarker, A.obj_parent_resource, A.spr_cursor_square, A.spr_cursor_square
	)


static func by_editor_instance(inst: GMObject) -> EntityDef:
	if not is_instance_valid(inst) or inst._destroyed:
		return null
	if inst is RegisteredEditorMarker:
		return by_id(inst.entity_id)
	return by_editor_object(StringName(GM.object_get_name(inst.object_index)))


static func place_editor_marker(
	id: StringName, position: Vector2, props: Dictionary = {}
) -> RegisteredEditorMarker:
	var definition: EntityDef = by_id(id)
	if definition == null or not definition.legacy_editor_object.is_empty():
		return null
	var marker: RegisteredEditorMarker = GM.instance_create(
		position.x, position.y, editor_marker_object_id()
	) as RegisteredEditorMarker
	marker.configure(definition, props)
	return marker


static func by_runtime_class(cls: GMClass) -> EntityDef:
	return _runtime_ids.get(cls.id, by_legacy_object(StringName(cls.name)))


static func net_sync_enabled_for_class(cls: GMClass) -> bool:
	var definition: EntityDef = by_runtime_class(cls)
	return definition != null and definition.should_net_sync()


static func net_sync_global_for_class(cls: GMClass) -> bool:
	var definition: EntityDef = by_runtime_class(cls)
	return definition != null and definition.net_sync_global


static func by_category(category: EntityDef.Category) -> Array[EntityDef]:
	var result: Array[EntityDef] = []
	for definition: EntityDef in _definitions.values():
		if definition.category == category:
			result.append(definition)
	return result


static func definition_count() -> int:
	return _definitions.size()


static func serialize(id: StringName, position: Vector2, props: Dictionary) -> Dictionary:
	var definition: EntityDef = by_id(id)
	if definition == null:
		return {}
	return _record(definition, position.x, position.y, definition.normalize_props(props))


static func from_legacy(
	object_name: String, x: Variant, y: Variant, props: Dictionary, kind: String = "entity"
) -> Dictionary:
	var definition: EntityDef = by_editor_object(StringName(object_name))
	if definition == null:
		definition = by_legacy_object(StringName(object_name))
	if definition == null or definition.legacy_kind != kind:
		return {}
	return _record(definition, x, y, definition.import_props(props))


static func _record(definition: EntityDef, x: Variant, y: Variant, props: Dictionary) -> Dictionary:
	var record: Dictionary = {"id": String(definition.id), "x": x, "y": y, "props": props}
	if definition.legacy_kind != "entity":
		record["kind"] = definition.legacy_kind
	return record


static func apply_editor(inst: GMObject, id: StringName, props: Dictionary) -> void:
	var definition: EntityDef = by_id(id)
	if definition != null:
		definition.apply_editor_props(inst, definition.normalize_props(props))


static func spawn_for_play(id: StringName, pos: Vector2, props: Dictionary) -> GMObject:
	var definition: EntityDef = by_id(id)
	if definition == null:
		return null
	var values: Dictionary = definition.normalize_props(props)
	var object_id: int = definition.select_runtime_object(values)
	if object_id < 0 and definition.runtime_script is GDScript:
		object_id = _register_runtime_script(definition)
	if not GM.object_exists(object_id):
		return null
	var position: Vector2 = pos + definition.spawn_offset
	var inst: GMObject = GM.instance_create(position.x, position.y, object_id)
	if inst != null and definition.should_net_sync():
		inst.net_sync_opt_in = true
	definition.apply_runtime_props(inst, values)
	return inst


static func _register_runtime_script(definition: EntityDef) -> int:
	var object_id: int = GM.asset_get_index(String(definition.id))
	if GM.object_exists(object_id):
		return object_id
	object_id = GM.register_object(
		String(definition.id), definition.runtime_script, definition.runtime_parent_id, definition.editor_sprite
	)
	apply_presentation(GM.classes[object_id], definition)
	return object_id


static func apply_presentation(cls: GMClass, definition: EntityDef) -> void:
	cls.presentation_mode = definition.presentation_mode
	cls.casts_sprite_shadow = definition.casts_shadow


static func spawn_editor_group(object_id: int) -> void:
	var definition: EntityDef = by_editor_object(StringName(GM.object_get_name(object_id)))
	if definition == null:
		return
	for editor: GMObject in GM.with_list(object_id):
		if editor.object_index == object_id:
			editor.visible = false
			var runtime: GMObject = spawn_for_play(
				definition.id, Vector2(editor.x, editor.y), definition.read_editor_props(editor)
			)
			if runtime == null:
				editor.visible = true
			else:
				runtime.set_meta(PLAYTEST_INSTANCE, true)


static func spawn_remaining_editor_entities() -> void:
	for definition: EntityDef in _editor_names.values():
		if not definition.uses_legacy_spawn_slot:
			spawn_editor_group(GM.asset_get_index(String(definition.legacy_editor_object)))
	var marker_id: int = GM.asset_get_index(String(EDITOR_MARKER))
	if not GM.object_exists(marker_id) or GM.object_get_name(marker_id) != String(EDITOR_MARKER):
		return
	for marker: RegisteredEditorMarker in GM.with_list(marker_id):
		var definition: EntityDef = by_editor_instance(marker)
		if definition != null and not marker.in_playtest:
			_spawn_marker_for_play(marker, definition)


static func _spawn_marker_for_play(marker: RegisteredEditorMarker, definition: EntityDef) -> void:
	var was_visible: bool = marker.visible
	marker.visible = false
	var actor: GMObject = spawn_for_play(
		definition.id, Vector2(marker.x, marker.y), definition.read_editor_props(marker)
	)
	if actor == null:
		marker.visible = was_visible
		return
	marker.in_playtest = true
	marker.was_visible_before_playtest = was_visible
	actor.set_meta(PLAYTEST_INSTANCE, true)
	# The normal editor transition starts the player without the legacy reactivation event.
	activate_playtest_actor(actor)


## Report whether the actor owns its playtest setup. A later reactivation can revisit it.
static func activate_playtest_actor(actor: GMObject) -> bool:
	if not actor.has_method(&"_on_playtest_activate"):
		return false
	if not actor.has_meta(PLAYTEST_ACTIVATED):
		actor.set_meta(PLAYTEST_ACTIVATED, true)
		actor.call(&"_on_playtest_activate")
	return true


static func cleanup_playtest() -> void:
	for inst: GMObject in GM.instances.duplicate():
		if inst._destroyed:
			continue
		if inst.has_meta(PLAYTEST_INSTANCE):
			inst.instance_destroy()
		elif inst is RegisteredEditorMarker and inst.in_playtest:
			inst.in_playtest = false
			inst.visible = inst.was_visible_before_playtest
