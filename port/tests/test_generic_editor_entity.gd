extends Node

const ENTITY: StringName = &"smmne:test_generic_editor_entity"
const SECOND: StringName = &"smmne:test_second_editor_entity"
const UNKNOWN: Dictionary = {
	"id": "smmne:test_missing_editor_entity", "x": 288, "y": 320, "kind": "future_kind",
	"props": {"notes": ["Retain", true]}, "extension": {"value": 7},
}
const PLACED_AT: Vector2 = Vector2(176, 320)
const DRAGGED_TO: Vector2 = Vector2(208, 320)
const SECOND_AT: Vector2 = Vector2(256, 320)
const OFFSET: Vector2 = Vector2(4, 8)
const LEVEL_TITLE: String = "generic-editor-round-trip"
const EDITED_PROPS: Dictionary = {"caption": "Edited label", "mode": 9, "extra": ["keep"]}
const PALETTE_AT: Vector2 = Vector2(224, 320)

var _failures: int = 0


class TestActor extends GMObject:
	var props: Dictionary = {}


class TestDefinition extends EntityDef:
	var preview_draws: int = 0

	func draw_editor_preview(_inst: GMObject) -> void:
		preview_draws += 1

	func apply_runtime_props(inst: GMObject, props: Dictionary) -> void:
		var actor: TestActor = inst as TestActor
		actor.props = props


func _ready() -> void:
	GM.auto_tick = false
	NativeUI.enabled_for_tests = true
	GM.game_start(A.rm_logo)
	GM.instance_find(A.obj_persistent, 0).alarm[4] = -1.0
	G.my1 = "Generic Editor Test"
	_check(EditorPalettePages.total_pages() == 14, "The built-in wheel has 14 pages.")
	_check_header_starts([1, 3, 4, 10])
	_register_definitions()
	_register_palette_fixtures()
	_enter_editor("")
	_test_palette()
	_test_round_trip()
	print("Generic editor entity tests: %d failed" % _failures)
	await GM._quit_for_test(1 if _failures else 0)


func _register_definitions() -> void:
	var definition: TestDefinition = TestDefinition.new()
	definition.id = ENTITY
	definition.display_name = "Editor Test Entity"
	definition.editor_sprite = A.spr_grid_selected_16x16
	definition.runtime_script = TestActor
	definition.spawn_offset = OFFSET
	definition.editable_props = [
		EntityPropDef.string_prop(&"caption", "Caption", "Default label"),
		EntityPropDef.enum_prop(&"mode", "Mode", [3, 9], 3, &"", PackedStringArray(["Still", "Moving"])),
	]
	_check(EntityRegistry.register(definition) == OK, "A definition without a legacy resource registers.")
	var second: EntityDef = EntityDef.new()
	second.id = SECOND
	second.runtime_script = TestActor
	second.category = EntityDef.Category.BLOCKS
	_check(EntityRegistry.register(second) == OK, "A second definition registers without a legacy resource.")
	var object_id: int = EntityRegistry.editor_marker_object_id()
	_check(object_id == EntityRegistry.editor_marker_object_id(), "The shared object registers once.")
	_check(GM.object_get_parent(object_id) == A.obj_parent_resource, "Markers inherit the editor resource class.")


func _register_palette_fixtures() -> void:
	for index: int in 7:
		_register_palette_entity(StringName("smmne:test_palette_terrain_%d" % index), EntityDef.Category.TERRAIN)
	_register_palette_entity(&"smmne:test_palette_item", EntityDef.Category.ITEMS)
	_register_palette_entity(&"smmne:test_palette_boss", EntityDef.Category.BOSSES)
	_register_palette_entity(&"smmne:test_palette_decoration", EntityDef.Category.DECORATIONS)


func _register_palette_entity(id: StringName, category: EntityDef.Category) -> void:
	var definition: EntityDef = EntityDef.new()
	definition.id = id
	definition.category = category
	_check(EntityRegistry.register(definition) == OK, "A palette fixture registers.")


func _test_palette() -> void:
	_check(EditorPalettePages.total_pages() == 19, "Nine terrain/block entries span two of the five added pages.")
	_check_header_starts([1, 5, 7, 14])
	_open_palette()
	var next: GMObject = GM.instance_find(A.obj_next_before, 1)
	next._mouse_4()
	next._mouse_4()
	_check(_wheel_page() == 3, "The next button reaches the first added page after the built-in terrain pages.")
	_check(GM.instance_number(A.obj_card_circle) == 8, "A full registered page has eight cards.")
	var card: GMObject = GM.instance_find(A.obj_card_circle, 0)
	_check(card.custom_entity_id == ENTITY and card.mask_index == A.spr_circle_mask_1,
		"The first registered card uses the existing first-slot hit mask.")
	card._mouse_4()
	_check(G.editor.selected_entity_id == ENTITY and G.select_resource == EntityRegistry.editor_marker_object_id(),
		"Selecting a registered card activates its marker brush.")
	var last: GMObject = _quick_card(11)
	_check(last != null and last.custom_entity_id == ENTITY and last.custom_sprite == card.custom_sprite,
		"The selected card carries its entity ID and sprite to the quick bar.")
	_tick(20)
	_open_palette()
	_check(_wheel_page() == 3, "Reopening the wheel restores the registered page.")
	next = GM.instance_find(A.obj_next_before, 1)
	next._mouse_4()
	_check(_wheel_page() == 4 and GM.instance_number(A.obj_card_circle) == 1,
		"An incomplete page holds only the remaining entry.")
	GM.instance_find(A.obj_card_circle, 0)._mouse_4()
	_tick(20)
	_check(_quick_card(10).custom_entity_id == ENTITY and _quick_card(11).custom_entity_id == SECOND,
		"Different registered cards keep their identities while sharing a marker object.")
	_quick_card(10)._mouse_4()
	_point_at(PALETTE_AT)
	G.editor_activity = 1.0
	GM.tick()
	var preview: GMObject = GM.instance_find(A.obj_creation_preview, 0)
	_check(preview.visible and preview.sprite_index == _quick_card(10).custom_sprite,
		"The selected quick card shows its sprite on the canvas.")
	_mouse_button(PALETTE_AT, true)
	_mouse_button(PALETTE_AT, false)
	var marker: RegisteredEditorMarker = _find_marker(ENTITY)
	_check(marker != null and Vector2(marker.x, marker.y) == PALETTE_AT,
		"A canvas click places the selected registered marker on-grid.")
	if marker != null:
		_check(EntityRegistry.by_editor_instance(marker).read_editor_props(marker)["caption"] == "Default label",
			"Canvas placement configures the marker with default properties.")
		marker.instance_destroy()
	_quick_card(0)._mouse_4()
	_check(G.editor.selected_entity_id.is_empty(), "A legacy quick card clears the registered brush.")
	_quick_card(10)._mouse_4()
	GM.instance_find(A.obj_erase, 0)._user_0()
	_check(G.editor.selected_entity_id.is_empty(), "The eraser clears the registered brush.")
	GM.instance_find(A.obj_erase, 0)._user_0()
	_open_palette()
	GM.instance_find(A.obj_btn_header_4, 0)._mouse_4()
	_check(_wheel_page() == 14, "The category button jumps to the shifted gimmick section.")
	next = GM.instance_find(A.obj_next_before, 1)
	for page: int in 8:
		next._mouse_4()
	_check(_wheel_page() == 19, "The next button stops at the last registered page.")
	GM.instance_find(A.obj_button_close, 0)._mouse_4()
	_tick(20)


func _check_header_starts(expected: Array[int]) -> void:
	for header: int in expected.size():
		_check(EditorPalettePages.header_start_page(header) == expected[header], "The header starts on the expected page.")
		_check(EditorPalettePages.header_for_page(expected[header]) == header, "The page resolves to its header.")


func _open_palette() -> void:
	GM.instance_find(A.obj_expand, 0)._mouse_4()
	_tick(15)


func _wheel_page() -> int:
	return int(GM.instance_find(A.obj_panel_expand, 0).value)


func _quick_card(slot: int) -> GMObject:
	for card: GMObject in GM.with_list(A.obj_card_item):
		if int(card.value) == slot:
			return card
	return null


func _tick(count: int) -> void:
	for frame: int in count:
		GM.tick()


func _test_round_trip() -> void:
	var edited: RegisteredEditorMarker = _place(ENTITY, PLACED_AT, {"caption": 42, "extra": ["keep"]})
	var second: RegisteredEditorMarker = _place(SECOND, SECOND_AT)
	_check(edited != null and second != null, "The editor brush places both definitions.")
	if edited == null or second == null:
		return
	_check(_place(ENTITY, SECOND_AT) == null, "The editor brush rejects a placement on an occupied cell.")
	_check(edited.object_index == second.object_index, "Both definitions use the same object ID.")
	_check(second.sprite_index == A.spr_cursor_square, "A missing preview sprite uses the grid-square fallback.")
	var definition: TestDefinition = EntityRegistry.by_editor_instance(edited) as TestDefinition
	_check(definition != null and definition.id == ENTITY, "Each marker resolves by its own entity ID.")
	if definition == null:
		return
	_check(edited.sprite_index == definition.editor_sprite, "The marker uses its definition's preview sprite.")
	edited._draw_editor_sprite()
	_check(definition.preview_draws > 0, "The marker delegates drawing to the definition.")
	_edit_inspector(edited)
	_check(definition.read_editor_props(edited) == EDITED_PROPS, "Inspector edits preserve extension properties.")
	_drag(edited)
	_test_playtest(edited, second)
	_test_save_reload()


func _place(id: StringName, at: Vector2, props: Dictionary = {}) -> RegisteredEditorMarker:
	_point_at(at)
	GM.tick()
	G.editor_activity = 1.0
	var cursor: EditorCursor = GM.instance_find(A.obj_cursor, 0) as EditorCursor
	return EditorBrush.place_registered(cursor, id, props)


func _edit_inspector(marker: RegisteredEditorMarker) -> void:
	G.select_resource = A.obj_resource_empty
	var position: Vector2 = Vector2(marker.x, marker.y)
	_point_at(position)
	_mouse_button(position, true)
	_mouse_button(position, false)
	GM.tick()
	var caption: LineEdit = NativeUI.find_child("caption", true, false) as LineEdit
	var mode: OptionButton = NativeUI.find_child("mode", true, false) as OptionButton
	_check(caption != null and caption.text == "Default label", "Clicking the marker opens a normalized string field.")
	_check(mode != null and mode.selected == 0 and mode.get_item_text(1) == "Moving", "Enum choices show labels.")
	if caption != null:
		caption.text = "Edited label"
		caption.text_changed.emit(caption.text)
	if mode != null:
		mode.select(1)
		mode.item_selected.emit(1)
	NativeUI.close_panels()


func _output_point(at: Vector2) -> Vector2:
	var view_position: Vector2 = Vector2(GM.camera_get_view_x(0), GM.camera_get_view_y(0))
	var view_size: Vector2 = Vector2(GM.camera_get_view_width(0), GM.camera_get_view_height(0))
	var output: Rect2 = GM.output_rect()
	return output.position + (at + Vector2(8, 8) - view_position) / view_size * output.size


func _drag(marker: RegisteredEditorMarker) -> void:
	_point_at(PLACED_AT)
	G.editor_activity = 1.0
	_mouse_button(PLACED_AT, true)
	_check(marker.drag == 1.0, "The inherited editor resource starts a drag.")
	_point_at(DRAGGED_TO)
	GM.tick()
	_mouse_button(DRAGGED_TO, false)
	GM.tick()
	_check(Vector2(marker.x, marker.y) == DRAGGED_TO and marker.drag == 0.0, "Drag snaps to the destination grid.")
	for field: Control in NativeUI.find_children("caption", "LineEdit", true, false):
		_check(not field.is_visible_in_tree(), "Dragging does not open the inspector.")


func _test_playtest(marker: RegisteredEditorMarker, second: RegisteredEditorMarker) -> void:
	var toggle: GMObject = GM.instance_find(A.obj_creator_jugar_editar, 0)
	_toggle_play(toggle, true)
	_check(not marker.visible and not second.visible, "Playtest hides both markers.")
	var actor: TestActor = GM.instance_find(GM.asset_get_index(String(ENTITY)), 0) as TestActor
	_check(actor != null and actor.has_meta(EntityRegistry.PLAYTEST_INSTANCE), "Playtest spawns and tags the actor.")
	if actor != null:
		_check(actor.props == EDITED_PROPS, "Playtest receives the edited properties.")
		_check(Vector2(actor.x, actor.y) == DRAGGED_TO + OFFSET, "Playtest applies the definition's spawn offset.")
	# Cleanup must restore the markers even if a runtime actor was destroyed during play.
	GM.instance_destroy(GM.instance_find(GM.asset_get_index(String(SECOND)), 0))
	_toggle_play(toggle, false)
	_check(marker.visible and second.visible, "Returning to the editor restores both markers.")
	for inst: GMObject in GM.instances:
		_check(inst._destroyed or not inst.has_meta(EntityRegistry.PLAYTEST_INSTANCE), "Playtest actors are removed.")


func _test_save_reload() -> void:
	_check(EditorLevelFiles.save(LEVEL_TITLE, true).is_empty(), "The editor saves the level as JSON v1.")
	var filename: String = LEVEL_TITLE + LevelCodecV1.EXTENSION
	var path: String = GM._fix_path(G.directorio).path_join(filename)
	var saved: LevelCodecV1.Result = LevelCodecV1.read(path)
	_check(saved.succeeded(), "The saved JSON v1 level reads successfully.")
	if not saved.succeeded():
		return
	var row: Dictionary = _record(saved.document, ENTITY)
	_check(row == EntityRegistry.serialize(ENTITY, DRAGGED_TO, EDITED_PROPS), "The marker saves only canonical fields.")
	saved.document["entities"].append(UNKNOWN)
	_check(LevelCodecV1.write(path, saved.document).is_empty(), "The level accepts an unavailable definition.")
	var unknown_id: StringName = StringName(UNKNOWN["id"])
	var with_unknown: LevelCodecV1.Result = LevelCodecV1.read(path)
	var expected_unknown: Dictionary = _record(with_unknown.document, unknown_id) if with_unknown.succeeded() else {}
	_check(not expected_unknown.is_empty(), "The unavailable record was added to the fixture.")
	var reset: GMObject = GM.instance_find(A.obj_card_rocket, 0)
	reset._alarm_0()
	_check(_find_marker(ENTITY) == null, "Clearing the canvas removes markers.")
	_enter_editor(filename)
	var reloaded: RegisteredEditorMarker = _find_marker(ENTITY)
	_check(reloaded != null and reloaded.visible, "The real level loader restores the marker.")
	if reloaded != null:
		_check(Vector2(reloaded.x, reloaded.y) == DRAGGED_TO, "Reload restores the marker's position.")
		_check(EntityRegistry.by_editor_instance(reloaded).read_editor_props(reloaded) == EDITED_PROPS,
			"Reload restores inspector edits and extension properties.")
	_check(_find_marker(unknown_id) == null, "An unavailable definition creates no placeholder.")
	_erase_second()
	_check(EditorLevelFiles.save(filename, false).is_empty(), "The reloaded level saves again.")
	saved = LevelCodecV1.read(path)
	_check(saved.succeeded() and _record(saved.document, unknown_id) == expected_unknown,
		"An unavailable entity record survives reload and save intact.")
	_check(saved.succeeded() and _record(saved.document, SECOND).is_empty(), "An erased marker is omitted from saves.")


func _erase_second() -> void:
	_check(_find_marker(SECOND) != null, "Reload restores the second definition.")
	_point_at(SECOND_AT)
	G.cursor = 2.0
	G.editor_activity = 1.0
	_mouse_button(SECOND_AT, true)
	_mouse_button(SECOND_AT, false)
	_check(_find_marker(SECOND) == null, "The existing eraser deletes a shared marker.")
	_check(_find_marker(ENTITY) != null, "Erasing a marker leaves the other marker intact.")


func _point_at(at: Vector2) -> void:
	GM.camera_set_view_pos(0, 0.0, 216.0)
	GM.mouse_override = at + Vector2(8, 8) - Vector2(0, 216)


func _mouse_button(at: Vector2, pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.position = _output_point(at)
	event.global_position = event.position
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	get_viewport().push_input(event, true)
	GM.tick()


func _enter_editor(filename: String) -> void:
	G.last_level = filename
	GM.room_goto(A.rm_editor)
	for tick: int in 100:
		GM.tick()
	var manager: EditorManager = GM.instance_find(A.obj_editormanager, 0) as EditorManager
	manager.x = 192.0
	manager.y = 324.0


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
	_check(false, "The editor switches playtest mode.")


func _find_marker(id: StringName) -> RegisteredEditorMarker:
	for inst: GMObject in GM.instances:
		if inst is RegisteredEditorMarker and not inst._destroyed and inst.entity_id == id:
			return inst
	return null


func _record(document: Dictionary, id: StringName) -> Dictionary:
	for row: Dictionary in document["entities"]:
		if row["id"] == String(id):
			return row
	return {}


func _check(passed: bool, message: String) -> void:
	if not passed:
		_failures += 1
		printerr("FAIL: ", message)
