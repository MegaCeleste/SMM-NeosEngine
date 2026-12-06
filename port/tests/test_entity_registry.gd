extends Node

const KOOPA: StringName = &"smmne:koopa_green"
const QUESTION: StringName = &"smmne:question_block"
const CONVEYOR: StringName = &"smmne:conveyor"
const CUSTOM: StringName = &"test:registry_actor"
const TEST_ACTOR = preload("res://tests/test_registry_actor.gd")
const EDITOR_RESOURCE = preload("res://objects/ui/obj_parent_resource.gd")

var _failures: int = 0
var _custom_editor: int = -1


class TestDefinition extends EntityDef:
	func apply_runtime_props(inst: GMObject, props: Dictionary) -> void:
		var actor: TEST_ACTOR = inst as TEST_ACTOR
		actor.strength = props["strength"]


func _ready() -> void:
	GM.auto_tick = false
	GM.game_start(A.rm_logo)
	GM.instance_find(A.obj_persistent, 0).alarm[4] = -1.0
	G.my1 = "Registry Test"
	_test_registry_api()
	_test_editor_round_trip()
	_test_legacy_import()
	_test_batch_round_trip()
	_test_legacy_placements()
	print("Entity registry tests: %d failed" % _failures)
	await GM._quit_for_test(1 if _failures else 0)


func _test_registry_api() -> void:
	var def: EntityDef = EntityRegistry.by_id(KOOPA)
	_check(def != null, "Koopa is registered.")
	if def == null:
		return
	_check(EntityRegistry.by_legacy_object(&"obj_koopa") == def, "Runtime names resolve.")
	_check(EntityRegistry.by_editor_object(&"obj_koopa_res") == def, "Editor names resolve.")
	_check(def in EntityRegistry.by_category(EntityDef.Category.ENEMIES), "Categories resolve.")
	var koopa_class: GMClass = GM.runtime.class_of(A.obj_koopa)
	_check(koopa_class.presentation_mode == def.presentation_mode, "Bootstrap applies presentation policy.")
	_check(koopa_class.casts_sprite_shadow == def.casts_shadow, "Bootstrap applies shadow policy.")
	var belt: EntityDef = EntityRegistry.by_id(CONVEYOR)
	var normalized: Dictionary = belt.normalize_props({"width": 20, "direction": 8})
	_check(normalized == {"width": 9, "direction": 3, "fast": false}, "Props honor ranges, options, and defaults.")

	var custom: EntityDef = TestDefinition.new()
	custom.id = CUSTOM
	custom.runtime_script = TEST_ACTOR
	custom.legacy_editor_object = &"obj_test_registry_resource"
	custom.spawn_offset = Vector2(4, 8)
	custom.casts_shadow = false
	custom.editable_props = [EntityPropDef.float_prop(&"strength", "Strength", 1.0, 0.0, 4.0)]
	_custom_editor = GM.register_object(String(custom.legacy_editor_object), EDITOR_RESOURCE, A.obj_parent_resource)
	_check(EntityRegistry.register(custom) == OK, "Standalone definition registers.")
	_check(EntityRegistry.register(custom) == ERR_ALREADY_EXISTS, "Duplicate definitions are rejected.")
	var row: Dictionary = EntityRegistry.serialize(CUSTOM, Vector2(16, 32), {"strength": 2.5, "extra": "kept"})
	var doc: Dictionary = {"schema_version": 1, "meta": {}, "settings": {}, "tiles": [], "entities": [row], "links": []}
	var decoded: LevelCodecV1.Result = LevelCodecV1.decode(JSON.stringify(doc))
	_check(decoded.succeeded(), "Standalone definition serializes through v1.")
	if not decoded.succeeded():
		return
	row = decoded.document["entities"][0]
	_check(row["props"]["extra"] == "kept", "Extension properties survive serialization.")
	var actor: TEST_ACTOR = EntityRegistry.spawn_for_play(
		StringName(row["id"]), Vector2(row["x"], row["y"]), row["props"]
	) as TEST_ACTOR
	_check(actor != null and actor.x == 20 and actor.y == 40, "Standalone runtime script spawns with its offset.")
	if actor != null:
		_check(actor.strength == 2.5 and not actor._casts_sprite_shadow(), "Runtime receives props and shadow metadata.")
		actor.instance_destroy()


func _test_editor_round_trip() -> void:
	G.last_level = ""
	_enter_editor()
	_place(A.obj_koopa_res, KOOPA, Vector2(176, 352), {"wings": true, "parachute": true, "has_key": true})
	_place(A.obj_qblock_res, QUESTION, Vector2(240, 320), {"contents": 2, "progressive": true, "wings": true})
	_place(A.obj_cinta_res, CONVEYOR, Vector2(304, 368), {"width": 4, "direction": 1, "fast": true})
	var custom: GMObject = GM.instance_create(80.0, 320.0, _custom_editor)
	EntityRegistry.apply_editor(custom, CUSTOM, {"strength": 3.5})
	var toggle: GMObject = GM.instance_find(A.obj_creator_jugar_editar, 0)
	_toggle_play(toggle, true)
	_assert_runtime()
	var custom_id: int = GM.asset_get_index(String(CUSTOM))
	var first_actor: TEST_ACTOR = _find(custom_id) as TEST_ACTOR
	_check(first_actor != null and first_actor.strength == 3.5, "Custom entity follows the editor play path.")
	_toggle_play(toggle, false)
	_check(_find(custom_id) == null, "Custom runtime entity is removed on return to the editor.")
	_assert_editor()
	_save_new_level()
	var saved: LevelCodecV1.Result = LevelFiles.read(GM._fix_path(G.directorio), G.last_level, G.drez)
	_assert_canonical(saved)
	if saved.succeeded():
		saved.document["meta"]["title"] = "Authored Title"
		var path: String = GM._fix_path(G.directorio + G.last_level)
		_check(LevelCodecV1.write(path, saved.document).is_empty(), "Plain JSON can be edited outside the editor.")
	_enter_editor()
	_assert_editor()
	toggle = GM.instance_find(A.obj_creator_jugar_editar, 0)
	_toggle_play(toggle, true)
	_assert_runtime()
	var reloaded_actor: TEST_ACTOR = _find(custom_id) as TEST_ACTOR
	_check(reloaded_actor != null and reloaded_actor.strength == 3.5, "Custom entity survives the editor round trip.")
	_toggle_play(toggle, false)
	var save: GMObject = GM.instance_create(0.0, 0.0, A.obj_button_save_changes)
	save.event_user(0)
	var overwritten: LevelCodecV1.Result = LevelFiles.read(GM._fix_path(G.directorio), G.last_level, G.drez)
	var title: Variant = overwritten.document.get("meta", {}).get("title")
	_check(overwritten.succeeded() and title == "Authored Title", "Editor overwrite retains the authored title.")


func _test_legacy_import() -> void:
	var directory: String = GM._fix_path(G.directorio)
	var filename: String = "registry-import.swe"
	var path: String = directory.path_join(filename)
	var world: Dictionary = {"MAIN": {
		"AJUSTES": [{"user": G.my1, "apariencia": 2}],
		"NIVEL": [
			{"object": "obj_koopa_res", "x_pos": 176, "y_pos": 352, "wings": 1, "paracaidas": 1, "key": 1},
			{"object": "obj_qblock_res", "x_pos": 240, "y_pos": 320, "sprout": 2, "progresivo": 1, "wings": 1},
			{"object": "obj_cinta_res", "x_pos": 304, "y_pos": 368, "width": 4, "direct_t": 1, "color": 1},
		],
	}}
	if not _write_swe(path, world):
		return
	_assert_canonical(LevelFiles.read(directory, filename, G.drez))
	G.last_level = filename
	_enter_editor()
	_assert_editor()
	var toggle: GMObject = GM.instance_find(A.obj_creator_jugar_editar, 0)
	_toggle_play(toggle, true)
	_assert_runtime()
	_toggle_play(toggle, false)
	var save: GMObject = GM.instance_create(0.0, 0.0, A.obj_button_save_changes)
	save.event_user(0)
	_check(G.last_level == "registry-import.smmne.json", "Imported entities save as v1.")
	_assert_canonical(LevelFiles.read(directory, G.last_level, G.drez))


func _test_legacy_placements() -> void:
	for placement: LegacyEntityDef in LegacyPlacementEntities.definitions():
		_check(EntityRegistry.by_editor_object(placement.legacy_editor_object) != null,
			"%s resolves from its old editor name." % placement.id)
	var world: Dictionary = {"MAIN": {
		"AJUSTES": [{}],
		"NIVEL": [{"object": "obj_goomba_b_res", "x_pos": 176, "y_pos": 320, "paracaidas": 1}],
		"CANNON": [{"object": "obj_cannon_res", "x_pos": 224, "y_pos": 320, "direct": 7}],
		"PUERTAS": [{"object": "obj_door_res", "x_pos": 256, "y_pos": 320, "door_x": 288, "door_y": 320}],
	}}
	var document: Dictionary = LegacyLevelData.from_sections(world)
	var old_door: Dictionary = document["links"][0]
	_check(old_door["id"] == "smmne:door", "Legacy import assigns the canonical door link ID.")
	old_door["id"] = "legacy:obj_door_res"
	var decoded: LevelCodecV1.Result = LevelCodecV1.decode(JSON.stringify(document))
	_check(decoded.succeeded(), "The legacy placement record decodes.")
	if not decoded.succeeded():
		return
	G.last_level = ""
	_enter_editor()
	var sections: Dictionary = LegacyLevelData.to_sections(decoded.document)
	_check(LevelSceneRecords.place(sections, false).is_empty(), "Canonical placements restore editor resources.")
	var editor: GMObject = _find(A.obj_goomba_b_res)
	var cannon: GMObject = _find(A.obj_cannon_res)
	_check(editor != null and editor.paracaidas == 1.0, "The legacy parachute field restores.")
	_check(cannon != null and cannon.direct == 7.0, "The cannon retains its full aim range.")
	if editor == null:
		return
	var inspector: NativeEntityInspector = NativeEntityInspector.new()
	inspector.set_entity(editor, EntityRegistry.by_editor_instance(editor))
	add_child(inspector)
	var key_control: CheckButton = inspector.find_child("has_key", true, false) as CheckButton
	_check(key_control != null, "The new large Goomba definition exposes its key in the inspector.")
	if key_control != null:
		key_control.button_pressed = true
	inspector.free()
	var captured: Dictionary = LevelSceneRecords.capture({})
	var captured_doc: Dictionary = LegacyLevelData.from_sections({"MAIN": captured})
	var links: Array = captured_doc["links"]
	var door_found: bool = false
	for link: Dictionary in links:
		var start: Array = link["a"]
		var target: Array = link["b"]
		if Vector2(start[0], start[1]) == Vector2(256, 320):
			door_found = link["id"] == "smmne:door" and Vector2(target[0], target[1]) == Vector2(288, 320)
	_check(door_found, "Door target survives round trip: %s" % str(links))
	var entities: Array = captured_doc["entities"]
	var goombas: Array = entities.filter(func(row: Dictionary) -> bool: return row["id"] == "smmne:big_goomba")
	_check(goombas.size() == 1, "The new large Goomba is saved under a canonical ID.")
	if not goombas.is_empty():
		var props: Dictionary = goombas.front()["props"]
		_check(props["has_key"] == true and props["parachute"] == true and not props.has("paracaidas"),
			"Inspector values are stored under canonical property names.")
	var toggle: GMObject = GM.instance_find(A.obj_creator_jugar_editar, 0)
	GM.instance_activate_object(A.obj_parent_save)
	toggle.event_user(3)
	var actor: GMObject = _find_migrated_actor(A.obj_galoomba_b, Vector2(184, 320))
	_check(actor != null and actor.key == 1.0 and actor.paracaidas == 1.0,
		"The original playtest slot sees the inspector values at the original spawn position.")
	_toggle_play(toggle, false)


func _assert_canonical(result: LevelCodecV1.Result) -> void:
	_check(result.succeeded(), "Level document loads.")
	if not result.succeeded():
		return
	var by_id: Dictionary = {}
	for row: Dictionary in result.document["entities"]:
		by_id[row["id"]] = row["props"]
	_check(by_id.has(String(KOOPA)) and by_id[String(KOOPA)]["parachute"] == true, "Koopa saves with a canonical ID.")
	_check(by_id.has(String(QUESTION)) and by_id[String(QUESTION)]["contents"] == 2, "Block saves its contents.")
	_check(by_id.has(String(CONVEYOR)) and by_id[String(CONVEYOR)]["width"] == 4, "Conveyor saves its width.")


func _assert_editor() -> void:
	var koopa: GMObject = _find(A.obj_koopa_res)
	var block: GMObject = _find(A.obj_qblock_res)
	var belt: GMObject = _find(A.obj_cinta_res)
	_check(koopa != null and koopa.visible and koopa.wings == 1 and koopa.paracaidas == 1, "Editable Koopa is restored.")
	_check(block != null and block.visible and block.sprout == 2 and block.progresivo == 1, "Editable block is restored.")
	_check(belt != null and belt.visible and belt.size_x == 4 and belt.color == 1, "Editable conveyor is restored.")


func _assert_runtime() -> void:
	var koopa: GMObject = _find(A.obj_koopa)
	var block: GMObject = _find(A.obj_block)
	var belt: GMObject = _find(A.obj_cinta)
	_check(koopa != null and koopa.wings == 1 and koopa.paracaidas == 1 and koopa.key == 1, "Koopa spawns with props.")
	_check(koopa != null and koopa.x == 184, "Koopa spawns at its configured offset.")
	_check(block != null and block.sprout == 2 and block.progresivo == 1 and block.wings == 1, "Block spawns with props.")
	_check(belt != null and belt.size_x == 4 and belt.direct_t == 1 and belt.velocidad == 1, "Belt spawns with props.")


func _enter_editor() -> void:
	GM.room_goto(A.rm_editor)
	for tick: int in 100:
		GM.tick()


func _place(object_id: int, id: StringName, position: Vector2, props: Dictionary) -> void:
	G.select_resource = object_id
	G.editor_activity = 1.0
	var manager: GMObject = GM.instance_find(A.obj_editormanager, 0)
	manager.x = 192.0
	manager.y = 324.0
	GM.camera_set_view_pos(0, 0.0, 216.0)
	GM.mouse_override = position + Vector2(8, 8) - Vector2(0, 216)
	var button: InputEventMouseButton = InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.pressed = true
	GM._input(button)
	GM.tick()
	button.pressed = false
	GM._input(button)
	GM.tick()
	var inst: GMObject = _find(object_id)
	_check(inst != null, "The editor cursor places %s." % id)
	if inst != null:
		EntityRegistry.apply_editor(inst, id, props)


func _save_new_level(level_title: String = "registry-v1") -> void:
	var button: GMObject = GM.instance_create(213.0, 62.0, A.obj_button_save_load)
	button._mouse_4()
	var title: GMObject = GM.instance_find(A.obj_input, 0)
	var description: GMObject = GM.instance_find(A.obj_input_desc, 0)
	title.new_texto = level_title
	title.can_write = 0.0
	description.new_texto = "Registry round trip"
	description.can_write = 0.0
	G.desc = description.new_texto
	G.etiqueta1 = 0.0
	G.etiqueta2 = 1.0
	GM.instance_find(A.obj_button_notification_aceptar, 0)._mouse_4()
	for tick: int in 20:
		GM.tick()
	_check(G.last_level == level_title + ".smmne.json", "The save dialog writes registry instances.")


func _toggle_play(toggle: GMObject, playing: bool) -> void:
	toggle.event_user(2)
	for tick: int in 100:
		GM.tick()
		var manager: LevelManager = GM.instance_find(A.obj_levelmanager, 0) as LevelManager
		if (manager.editor == 0.0) == playing:
			if not playing:
				for settle: int in 25:
					GM.tick()
			return
	_check(false, "Editor switches mode.")


func _find(object_id: int) -> GMObject:
	for inst: GMObject in GM.instances:
		if inst.object_index == object_id and not inst._destroyed:
			return inst
	return null


func _check(passed: bool, message: String) -> void:
	if not passed:
		_failures += 1
		printerr("FAIL: ", message)


func _test_batch_round_trip() -> void:
	G.last_level = ""
	_enter_editor()
	GM.room_width = 2048.0
	var definitions: Array[LegacyEntityDef] = _batch_definitions()
	var expected: Dictionary[StringName, Dictionary] = {}
	for index: int in definitions.size():
		var definition: LegacyEntityDef = definitions[index]
		var object_id: int = GM.asset_get_index(String(definition.legacy_editor_object))
		_check(EntityRegistry.by_id(definition.id) == definition, "Canonical ID resolves.")
		_check(EntityRegistry.by_editor_object(definition.legacy_editor_object) == definition, "Editor alias resolves.")
		_check(EntityRegistry.by_legacy_object(definition.legacy_object_name) == definition, "Runtime alias resolves.")
		_check(GM.object_is_ancestor(object_id, A.obj_parent_resource), "Editor alias is placeable.")
		var runtime_class: GMClass = GM.runtime.class_of(definition.runtime_object_id)
		_check(runtime_class.presentation_mode == definition.presentation_mode, "%s presentation." % definition.id)
		_check(runtime_class.casts_sprite_shadow == definition.casts_shadow, "%s shadow policy." % definition.id)
		var position: Vector2 = Vector2(64 + (index % 15) * 128, 48 + floori(index / 15.0) * 80)
		var editor: GMObject = GM.instance_create(position.x, position.y, object_id)
		editor.set_meta(EntityDef.EDITOR_PROPS, {"migration_extension": String(definition.id)})
		_edit_batch_properties(editor, definition)
	G.instance_deactivate = 0.0
	GM.tick()
	for definition: LegacyEntityDef in definitions:
		var editor: GMObject = _find(GM.asset_get_index(String(definition.legacy_editor_object)))
		_check(editor != null, "%s remains placed after the editor tick." % definition.id)
		if editor == null:
			return
		expected[definition.id] = EntityRegistry.serialize(
			definition.id, Vector2(editor.x, editor.y), definition.read_editor_props(editor)
		)
	var derived_class: GMClass = GM.runtime.class_of(A.obj_icebro)
	_check(derived_class.presentation_mode == GMClass.PresentationMode.RIGID_ACTOR, "Unregistered draw owner child.")
	_play_batch(definitions, expected)
	_assert_batch_editor(definitions, expected)
	_save_new_level("track5c")
	var directory: String = GM._fix_path(G.directorio)
	var saved: LevelCodecV1.Result = LevelFiles.read(directory, G.last_level, G.drez)
	_assert_batch_records(saved, expected, "first save")
	if not saved.succeeded():
		return
	_enter_editor()
	_assert_batch_editor(definitions, expected)
	_play_batch(definitions, expected)
	_test_batch_legacy_import(saved.document, definitions, expected)


func _batch_definitions() -> Array[LegacyEntityDef]:
	var definitions: Array[LegacyEntityDef] = []
	var counts: Dictionary[EntityDef.Category, int] = {
		EntityDef.Category.ENEMIES: 21, EntityDef.Category.BLOCKS: 8,
		EntityDef.Category.ITEMS: 15, EntityDef.Category.GIMMICKS: 16,
	}
	for category: EntityDef.Category in counts:
		var before: int = definitions.size()
		for definition: EntityDef in EntityRegistry.by_category(category):
			if definition is LegacyEntityDef and definition.runtime_object_id >= 0:
				definitions.append(definition)
		_check(definitions.size() - before == counts[category], "All migration definitions are registered.")
	return definitions


func _edit_batch_properties(editor: GMObject, definition: LegacyEntityDef) -> void:
	var inspector: NativeEntityInspector = NativeEntityInspector.new()
	inspector.set_entity(editor, definition)
	add_child(inspector)
	for property: EntityPropDef in definition.editable_props:
		var field: Control = inspector.find_child(String(property.name), true, false) as Control
		var prior: Variant = property.normalize(editor[property.editor_fields[0]])
		var value: Variant = _edit_batch_field(field, property, prior)
		_check(value != null and value != prior, "%s inspector reads %s." % [definition.id, property.name])
		var props: Dictionary = definition.read_editor_props(editor)
		_check(property.normalize(props[String(property.name)]) == value, "%s inspector writes %s." % [
			definition.id, property.name,
		])
	inspector.free()


func _edit_batch_field(field: Control, property: EntityPropDef, prior: Variant) -> Variant:
	if field is CheckButton and field.button_pressed == bool(prior):
		field.button_pressed = not field.button_pressed
		return field.button_pressed
	if field is OptionButton and field.selected >= 0 and property.options[field.selected] == int(prior):
		var index: int = (field.selected + 1) % property.options.size()
		field.select(index)
		field.item_selected.emit(index)
		return property.options[index]
	if field is SpinBox and is_equal_approx(field.value, float(prior)):
		var next: float = float(prior) + 1.0 if float(prior) < property.maximum else float(prior) - 1.0
		field.value = next
		return property.normalize(next)
	return null


func _play_batch(definitions: Array[LegacyEntityDef], expected: Dictionary[StringName, Dictionary]) -> void:
	var toggle: GMObject = GM.instance_find(A.obj_creator_jugar_editar, 0)
	# Use the conversion event directly to inspect spawned state before the first actor tick.
	GM.instance_activate_object(A.obj_parent_save)
	toggle.event_user(3)
	for definition: LegacyEntityDef in definitions:
		var record: Dictionary = expected[definition.id]
		var props: Dictionary = record["props"]
		var runtime_id: int = definition.select_runtime_object(props)
		var position: Vector2 = Vector2(record["x"], record["y"]) + definition.spawn_offset
		var runtime: GMObject = _find_migrated_actor(runtime_id, position)
		_check(runtime != null, "%s is spawned at %s." % [definition.id, position])
		if runtime != null:
			_assert_batch_runtime(runtime, definition, props)
	_toggle_play(toggle, false)
	for inst: GMObject in GM.instances:
		_check(inst._destroyed or not inst.has_meta(EntityRegistry.PLAYTEST_INSTANCE), "Playtest runtime is removed.")


func _find_migrated_actor(object_id: int, position: Vector2) -> GMObject:
	for inst: GMObject in GM.instances:
		if not inst._destroyed and inst.object_index == object_id and Vector2(inst.x, inst.y) == position:
			return inst
	return null


func _assert_batch_runtime(runtime: GMObject, definition: LegacyEntityDef, props: Dictionary) -> void:
	for property: EntityPropDef in definition.property_definitions():
		if definition.maps_runtime_property(runtime, property, props):
			for field: StringName in property.runtime_fields:
				_check(is_equal_approx(float(runtime[field]), float(props[String(property.name)])),
					"%s applies %s to %s." % [definition.id, property.name, field])


func _assert_batch_editor(
	definitions: Array[LegacyEntityDef], expected: Dictionary[StringName, Dictionary]
) -> void:
	for definition: LegacyEntityDef in definitions:
		var editor: GMObject = _find(GM.asset_get_index(String(definition.legacy_editor_object)))
		_check(editor != null and editor.visible, "%s editor object is visible." % definition.id)
		if editor != null:
			_check(Vector2(editor.x, editor.y) == Vector2(expected[definition.id]["x"], expected[definition.id]["y"]),
				"%s editor position survives." % definition.id)
			_assert_batch_props(definition.id, definition.normalize_props(definition.read_editor_props(editor)),
				expected[definition.id]["props"])


func _assert_batch_records(
	result: LevelCodecV1.Result, expected: Dictionary[StringName, Dictionary], stage: String
) -> void:
	_check(result.succeeded(), "Batch level decodes: %s" % result.error)
	if not result.succeeded():
		return
	var by_id: Dictionary[StringName, Dictionary] = {}
	for record: Dictionary in result.document["entities"]:
		by_id[StringName(record["id"])] = record
	for id: StringName in expected:
		_check(by_id.has(id), "%s is stored canonically during %s." % [id, stage])
		if by_id.has(id):
			var row: Dictionary = by_id[id]
			for key: String in ["x", "y", "kind"]:
				_check(row.get(key) == expected[id].get(key), "%s preserves %s." % [id, key])
			_assert_batch_props(id, row["props"], expected[id]["props"])


func _assert_batch_props(id: StringName, actual: Dictionary, expected: Dictionary) -> void:
	for key: String in expected:
		var value: Variant = actual.get(key)
		_check(value == expected[key], "%s preserves %s (%s, expected %s)." % [id, key, value, expected[key]])


func _test_batch_legacy_import(
	document: Dictionary, definitions: Array[LegacyEntityDef], expected: Dictionary[StringName, Dictionary]
) -> void:
	var sections: Dictionary = LegacyLevelData.to_sections(document)
	for section: String in ["NIVEL", "PLATAFORMAS"]:
		for row: Dictionary in sections[section]:
			if row.has(LegacyLevelData.ENTITY_ID):
				_restore_legacy_keys(row)
	_assert_old_v1(document, sections, expected)
	var filename: String = "track5c-import.swe"
	var directory: String = GM._fix_path(G.directorio)
	if not _write_swe(directory.path_join(filename), {"MAIN": sections}):
		return
	_assert_batch_records(LevelFiles.read(directory, filename, G.drez), expected, "source-key SWE import")
	G.last_level = filename
	_enter_editor()
	_assert_batch_editor(definitions, expected)
	_play_batch(definitions, expected)
	var save: GMObject = GM.instance_create(0.0, 0.0, A.obj_button_save_changes)
	GM.instance_activate_object(A.obj_parent_save)
	save.event_user(0)
	_check(G.last_level == "track5c-import.smmne.json", "Migrated SWE objects save as v1.")
	_assert_batch_records(LevelFiles.read(directory, G.last_level, G.drez), expected, "import overwrite")
	_test_batch_short_keys(directory, sections, expected)


func _restore_legacy_keys(row: Dictionary) -> void:
	var definition: EntityDef = EntityRegistry.by_id(StringName(row[LegacyLevelData.ENTITY_ID]))
	row.erase(LegacyLevelData.ENTITY_ID)
	row.erase(LegacyLevelData.ENTITY_PROPS)
	for property: EntityPropDef in definition.property_definitions():
		var key: String = String(property.name)
		var value: Variant = row[key]
		var alias: String = String(property.legacy_key)
		row.erase(key)
		row[key if alias.is_empty() else alias] = int(value) if value is bool else value


func _assert_old_v1(
	document: Dictionary, sections: Dictionary, expected: Dictionary[StringName, Dictionary]
) -> void:
	var old_document: Dictionary = document.duplicate(true)
	old_document["entities"] = []
	for section: String in ["NIVEL", "PLATAFORMAS"]:
		for row: Dictionary in sections[section]:
			var props: Dictionary = row.duplicate(true)
			var id: String = "legacy:" + str(props["object"])
			var x: Variant = props["x_pos"]
			var y: Variant = props["y_pos"]
			for field: String in ["object", "x_pos", "y_pos"]:
				props.erase(field)
			old_document["entities"].append({
				"id": id, "kind": LegacyLevelData.ENTITY_SECTIONS[section], "x": x, "y": y, "props": props,
			})
	_assert_batch_records(LevelCodecV1.decode(JSON.stringify(old_document)), expected, "legacy v1 upgrade")


func _test_batch_short_keys(
	directory: String, sections: Dictionary, expected: Dictionary[StringName, Dictionary]
) -> void:
	var short_sections: Dictionary = {}
	for section: String in ["AJUSTES", "NIVEL", "PLATAFORMAS"]:
		var aliases: Dictionary = LegacySweImporter.SWE_KEYS_COMMON.duplicate()
		aliases.merge(LegacySweImporter.SWE_KEYS[section])
		var rows: Array[Dictionary] = []
		for row: Dictionary in sections[section]:
			var short_row: Dictionary = {}
			for field: String in row:
				var alias: Variant = aliases.find_key(field)
				short_row[alias if alias != null else field] = row[field]
			rows.append(short_row)
		short_sections[LegacySweImporter.SWE_SECTIONS.find_key(section)] = rows
	var filename: String = "track5c-short.swe"
	if _write_swe(directory.path_join(filename), {"S0": short_sections}):
		_assert_batch_records(LevelFiles.read(directory, filename, G.drez), expected, "short-key SWE import")


func _write_swe(path: String, world: Dictionary) -> bool:
	var payload: String = Marshalls.utf8_to_base64(JSON.stringify(world))
	var mac: PackedByteArray = Crypto.new().hmac_digest(
		HashingContext.HASH_SHA1, G.drez.to_utf8_buffer(), payload.to_utf8_buffer()
	)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_check(false, "Legacy fixture can be written.")
		return false
	file.store_string(payload + mac.hex_encode())
	file.store_8(0)
	file.close()
	return true
