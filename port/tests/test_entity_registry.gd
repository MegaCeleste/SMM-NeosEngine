extends Node

const KOOPA: StringName = &"openwe:koopa_green"
const QUESTION: StringName = &"openwe:question_block"
const CONVEYOR: StringName = &"openwe:conveyor"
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
	var payload: String = Marshalls.utf8_to_base64(JSON.stringify(world))
	var mac: PackedByteArray = Crypto.new().hmac_digest(
		HashingContext.HASH_SHA1, G.drez.to_utf8_buffer(), payload.to_utf8_buffer()
	)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_check(false, "Legacy fixture can be written.")
		return
	file.store_string(payload + mac.hex_encode())
	file.store_8(0)
	file.close()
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
	_check(G.last_level == "registry-import.openwe.json", "Imported entities save as v1.")
	_assert_canonical(LevelFiles.read(directory, G.last_level, G.drez))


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


func _save_new_level() -> void:
	var button: GMObject = GM.instance_create(213.0, 62.0, A.obj_button_save_load)
	button._mouse_4()
	var title: GMObject = GM.instance_find(A.obj_input, 0)
	var description: GMObject = GM.instance_find(A.obj_input_desc, 0)
	title.new_texto = "registry-v1"
	title.can_write = 0.0
	description.new_texto = "Registry round trip"
	description.can_write = 0.0
	G.desc = description.new_texto
	G.etiqueta1 = 0.0
	G.etiqueta2 = 1.0
	GM.instance_find(A.obj_button_notification_aceptar, 0)._mouse_4()
	for tick: int in 20:
		GM.tick()
	_check(G.last_level == "registry-v1.openwe.json", "The save dialog writes registry instances.")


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
