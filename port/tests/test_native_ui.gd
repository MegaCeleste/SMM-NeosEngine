extends Node

const LEVEL: String = "native-ui.smmne.json"
const LEGACY: String = "native-ui.swe"
const KOOPA: StringName = &"smmne:koopa_green"
const BELT: StringName = &"smmne:conveyor"
const Koopa = preload("res://objects/enemies/obj_koopa.gd")
const Conveyor = preload("res://objects/gimmicks/obj_cinta.gd")

var _failures: int = 0


func _ready() -> void:
	GM.auto_tick = false
	get_window().size = Vector2i(1152, 648)
	NativeUI.enabled_for_tests = true
	GM.game_start(A.rm_logo)
	G.config.language = float(Locale.ENGLISH)
	var persistent: GamePersistence = GM.instance_find(A.obj_persistent, 0) as GamePersistence
	persistent.alarm[4] = -1.0
	await get_tree().process_frame
	await _settings()
	if _prepare_levels():
		await _browse_and_pause()
		await _edit_and_delete()
		await _inspect_and_playtest()
		await _inspect_migrated_entity()
	NativeUI.close_panels()
	await get_tree().process_frame
	print("Native UI tests: %d failed" % _failures)
	await GM._quit_for_test(1 if _failures > 0 else 0)


func _settings() -> void:
	var right: int = int(G.derecha)
	_key(KEY_D, true)
	GM.tick()
	_check(GM.keyboard_check(right), "An unhandled real key reaches the fixed tick")
	_check(NativeUI.show_settings(), "The settings panel opens")
	_check(not GM.keyboard_check(right), "Opening a modal clears an already held key")
	await get_tree().process_frame
	var panel: NativeSettingsPanel = _visible_panel() as NativeSettingsPanel
	if panel == null:
		_check(false, "Native settings Control is mounted")
		return
	var shadow: CheckButton = panel.find_children("*", "CheckButton", true, false)[0] as CheckButton
	var before: bool = shadow.button_pressed
	_click(shadow.get_global_rect().get_center(), true)
	_click(shadow.get_global_rect().get_center(), false)
	_key(KEY_D, false)
	_key(KEY_A, true)
	GM.tick()
	_check(shadow.button_pressed != before and G.shadows == float(not before), "Native click toggles shadows")
	_check(not GM.mouse_check_button_pressed(GM.mb_left), "Modal click never reaches the legacy pointer latch")
	_check(not GM.keyboard_check(int(G.izquierda)), "Modal key never reaches a gameplay query")
	_check(not GM.keyboard_check_pressed(GM.vk_anykey), "Modal keys never generate legacy events")
	var slider: HSlider = panel.find_children("*", "HSlider", true, false)[0] as HSlider
	slider.value = 0.42
	panel._capture(0)
	var picker: OptionButton = panel.find_children("*", "OptionButton", true, false)[0] as OptionButton
	picker.item_selected.emit(4)
	_check(G.idioma == 4.0 and _button(panel, "完成") != null, "Changing language refreshes Settings in place")
	_check(_button(panel, "请按一个键") != null, "The active binding prompt is translated")
	picker.item_selected.emit(Locale.ENGLISH)
	_key(KEY_K, true)
	_key(KEY_K, false)
	_button(panel, "Done").pressed.emit()
	var config: ConfigFile = ConfigFile.new()
	_check(config.load("user://settings.cfg") == OK, "Native settings writes the persistent profile")
	_check(float(config.get_value("settings", "audiomaster", -1.0)) == 0.42, "Master volume is persisted")
	_check(float(config.get_value("settings", "shadows", -1.0)) == G.shadows, "Shadow preference is persisted")
	_check(float(config.get_value("settings", "arriba", -1.0)) == float(KEY_K), "The new key binding is persisted")
	G.audiomaster = 1.0
	var persistent: GamePersistence = GM.instance_find(A.obj_persistent, 0) as GamePersistence
	persistent._load_settings()
	_check(G.audiomaster == 0.42, "The gameplay settings loader reads the native preference")
	GM.tick()
	_check(not GM.keyboard_check(right), "Closing the modal leaves the pre-modal key released")


func _prepare_levels() -> bool:
	var directory: String = GM._fix_path(G.directorio)
	var source: String = ProjectSettings.globalize_path("res://").path_join("../docs/samples/3.5.1level1.swe")
	var result: LevelCodecV1.Result = LegacySweImporter.read(source, G.drez)
	_check(result.succeeded(), "Sample level is available")
	if not result.succeeded():
		return false
	GM.directory_create(G.directorio)
	result.document["meta"]["author"] = "Native UI Test"
	result.document["meta"]["description"] = "Local level metadata"
	var written: bool = LevelCodecV1.write(directory.path_join(LEVEL), result.document).is_empty()
	var copied: bool = DirAccess.copy_absolute(source, directory.path_join(LEGACY)) == OK
	_check(written and copied, "Both level formats are present in the browser directory")
	return written and copied


func _browse_and_pause() -> void:
	GM.room_goto(A.rm_guardabot)
	GM.tick()
	await get_tree().process_frame
	var browser: NativeLevelBrowser = _visible_panel() as NativeLevelBrowser
	_check(browser != null, "The Guardabot room opens its native browser")
	if browser == null:
		return
	var list: ItemList = browser.find_children("*", "ItemList", true, false)[0] as ItemList
	_check(list.item_count == 2, "The browser lists both level formats")
	if list.item_count != 2:
		return
	_check(".smmne.json" in list.get_item_text(0) and ".swe" in list.get_item_text(1), "Formats are identified")
	_check(_button(browser, "Edit") != null, "A v1 file can enter the editor")
	list.select(1)
	list.item_selected.emit(1)
	G.idioma = 0.0
	_check(_button(browser, "Importar al editor") != null, "An open browser refreshes localized actions")
	_check("solo lectura" in list.get_item_text(1), "The selected legacy entry gets a translated status")
	_check(list.is_selected(1), "Switching languages preserves browser selection")
	G.idioma = float(Locale.ENGLISH)
	_check(_button(browser, "Import to editor") != null, "A legacy file can enter the editor as an import")
	_check(_button(browser, "Delete").disabled, "Legacy files are read-only")
	list.item_selected.emit(0)
	_button(browser, "Play").pressed.emit()
	GM.tick()
	for tick: int in 400:
		if GM.instance_exists(A.obj_mario):
			break
		GM.tick()
	var player: PlayerBase = GM.instance_find(A.obj_mario, 0) as PlayerBase
	_check(GM.room == A.rm_guardabot_play and player != null, "Play starts the selected level")
	if player == null:
		return
	NativeUI.touch_for_tests = true
	await get_tree().physics_frame
	await get_tree().process_frame
	await _touch_controls()
	GM.instance_create(239.0, 0.0, A.obj_menu_pausa)
	await get_tree().process_frame
	var pause: NativePausePanel = _visible_panel() as NativePausePanel
	_check(pause != null and not player._active, "The native pause panel stops the simulation")
	if pause != null:
		var position: Vector2 = Vector2(player.x, player.y)
		GM.tick()
		_check(Vector2(player.x, player.y) == position, "The paused player stays still through a tick")
		_button(pause, "Settings").pressed.emit()
		_check(_visible_panel() is NativeSettingsPanel, "Pause opens nested settings")
		G.config.language = 3.0
		_button(_visible_panel(), "Fatto").pressed.emit()
		_check(_visible_panel() == pause and _button(pause, "Continua") != null, "Pause refreshes behind Settings")
		G.config.language = float(Locale.ENGLISH)
		_button(pause, "Continue").pressed.emit()
		GM.tick()
		_check(player._active, "Continue resumes the legacy player on the next tick")
	NativeUI.touch_for_tests = false


func _touch_controls() -> void:
	var menus: Array[Node] = NativeUI.find_children("*", "Control", true, false)
	var overlay: TouchPlayControls
	for node: Node in menus:
		if node is TouchPlayControls:
			overlay = node
			break
	_check(overlay != null and overlay.visible, "Touch controls can be enabled in a desktop test")
	if overlay == null:
		return
	var direction: Vector2 = _button(overlay, "▶").get_global_rect().get_center()
	var jump: Vector2 = _button(overlay, "Jump").get_global_rect().get_center()
	_touch(direction, 0, true)
	_touch(jump, 1, true)
	GM.tick()
	_check(GM.keyboard_check(int(G.derecha)) and GM.keyboard_check(int(G.saltar)), "Two fingers drive two keys")
	_check(not GM.mouse_check_button(GM.mb_left), "Playing with touch creates no legacy click")
	_touch(direction, 0, false)
	GM.tick()
	_check(not GM.keyboard_check(int(G.derecha)) and GM.keyboard_check(int(G.saltar)), "Lift releases only one key")
	_touch(Vector2.ZERO, 1, false)
	GM.tick()
	_check(not GM.keyboard_check(int(G.saltar)), "A release outside the control still clears its key")


func _edit_and_delete() -> void:
	var directory: String = GM._fix_path(G.directorio)
	var disposable: String = directory.path_join("a-delete.smmne.json")
	_check(DirAccess.copy_absolute(directory.path_join(LEVEL), disposable) == OK, "Disposable level can be copied")
	GM.room_goto(A.rm_guardabot)
	GM.tick()
	await get_tree().process_frame
	var browser: NativeLevelBrowser = _visible_panel() as NativeLevelBrowser
	if browser == null:
		_check(false, "Browser returns after play")
		return
	_button(browser, "Delete").pressed.emit()
	_check(FileAccess.file_exists(disposable), "Delete waits for confirmation")
	var dialog: ConfirmationDialog = browser.find_children("*", "ConfirmationDialog", true, false)[0]
	dialog.hide()
	dialog.confirmed.emit()
	_check(not FileAccess.file_exists(disposable), "Confirming delete removes the selected v1 level")
	_button(browser, "Edit").pressed.emit()
	GM.tick()
	_check(GM.room == A.rm_editor and G.last_level == LEVEL, "Edit opens the selected level in the editor")


func _inspect_and_playtest() -> void:
	G.last_level = ""
	GM.room_goto(A.rm_editor)
	GM.tick()
	for tick: int in 30:
		GM.tick()
	var koopa: GMObject = GM.instance_create(176.0, 352.0, A.obj_koopa_res)
	var belt: GMObject = GM.instance_create(304.0, 368.0, A.obj_cinta_res)
	G.select_resource = A.obj_resource_empty
	GM.camera_set_view_pos(0, 0.0, 216.0)
	var koopa_point: Vector2 = Vector2(
		(koopa.bbox_left + koopa.bbox_right) / 2.0, (koopa.bbox_top + koopa.bbox_bottom) / 2.0
	)
	var click: Vector2 = _room_to_output(koopa_point)
	_click(click, true)
	_click(click, false)
	var panel: NativePanel = _visible_panel()
	_check(panel is NativeEntityInspector, "Clicking a registered Koopa opens the inspector")
	if panel == null:
		return
	var wings: CheckButton = panel.find_child("wings", true, false) as CheckButton
	_check(wings != null, "Boolean definitions create CheckButton")
	if wings != null:
		wings.button_pressed = true
	_check(bool(EntityRegistry.by_id(KOOPA).read_editor_props(koopa)["wings"]), "Inspector writes the Koopa editor value")
	_button(panel, "Done").pressed.emit()
	var belt_point: Vector2 = Vector2(
		(belt.bbox_left + belt.bbox_right) / 2.0, (belt.bbox_top + belt.bbox_bottom) / 2.0
	)
	var tap: Vector2 = _room_to_output(belt_point)
	_touch(tap, 0, true)
	_touch(tap, 0, false)
	panel = _visible_panel()
	_check(panel is NativeEntityInspector, "Tapping a registered conveyor opens the inspector")
	if panel == null:
		return
	var width: SpinBox = panel.find_child("width", true, false) as SpinBox
	var direction: OptionButton = panel.find_child("direction", true, false) as OptionButton
	_check(width != null and direction != null, "Numeric and enum definitions create SpinBox and OptionButton")
	if width != null and direction != null:
		width.value = 5.0
		direction.select(0)
		direction.item_selected.emit(0)
	_button(panel, "Done").pressed.emit()
	var toggle: GMObject = GM.instance_find(A.obj_creator_jugar_editar, 0)
	_toggle_play(toggle, true)
	var runtime_koopa: Koopa = _find_instance(A.obj_koopa, 184.0) as Koopa
	var runtime_belt: Conveyor = _find_instance(A.obj_cinta, 304.0) as Conveyor
	_check(runtime_koopa != null and runtime_koopa.wings == 1.0, "Playtest receives the inspector's Koopa edit")
	_check(runtime_belt != null and runtime_belt.size_x == 5.0, "Playtest receives the inspector's belt edit")
	_toggle_play(toggle, false)
	_check(EditorLevelFiles.save("inspector", true).is_empty(), "Inspected entities save through the editor")
	var saved: LevelCodecV1.Result = LevelFiles.read(GM._fix_path(G.directorio), G.last_level, G.drez)
	_check(saved.succeeded(), "The editor wrote a readable level")
	if saved.succeeded():
		var props: Dictionary = {}
		for row: Dictionary in saved.document["entities"]:
			props[StringName(row["id"])] = row["props"]
		_check(bool(props.get(KOOPA, {}).get("wings", false)), "The saved Koopa has the edited property")
		_check(props.get(BELT, {}).get("width", 0) == 5, "The saved belt has the edited property")


func _inspect_migrated_entity() -> void:
	var entity: GMObject = GM.instance_create(240.0, 320.0, A.obj_goomba_b_res)
	G.select_resource = A.obj_resource_empty
	GM.camera_set_view_pos(0, 0.0, 216.0)
	var center: Vector2 = Vector2(
		(entity.bbox_left + entity.bbox_right) / 2.0, (entity.bbox_top + entity.bbox_bottom) / 2.0
	)
	var point: Vector2 = _room_to_output(center)
	var drag_end: Vector2 = _room_to_output(center + Vector2(32.0, 0.0))
	_click(point, true)
	_check(_visible_panel() == null, "A newly migrated entity lets the canvas handle pointer press")
	_click(drag_end, false)
	GM.tick()
	GM.tick()
	_check(_visible_panel() == null, "Dragging a migrated entity does not open the inspector")
	_click(point, true)
	_click(point, false)
	GM.tick()
	GM.tick()
	await get_tree().process_frame
	var panel: NativeEntityInspector = _visible_panel() as NativeEntityInspector
	_check(panel != null and panel.find_child("has_key", true, false) is CheckButton,
		"A stationary click opens the migrated entity's inspector")
	if panel != null:
		_button(panel, "Done").pressed.emit()


func _room_to_output(point: Vector2) -> Vector2:
	var camera: int = GM.view_get_camera(0)
	var origin: Vector2 = Vector2(GM.camera_get_view_x(camera), GM.camera_get_view_y(camera))
	var extent: Vector2 = Vector2(GM.camera_get_view_width(camera), GM.camera_get_view_height(camera))
	var output: Rect2 = GM.output_rect()
	return output.position + (point - origin) / extent * output.size


func _toggle_play(toggle: GMObject, playing: bool) -> void:
	toggle.event_user(2)
	for tick: int in 100:
		GM.tick()
		var manager: LevelManager = GM.instance_find(A.obj_levelmanager, 0) as LevelManager
		if manager != null and (manager.editor == 0.0) == playing:
			if not playing:
				for settle: int in 25:
					GM.tick()
			return
	_check(false, "Editor switches playtest mode")


func _find_instance(object_id: int, spawn_x: float) -> GMObject:
	for instance: GMObject in GM.instances:
		if instance.object_index == object_id and instance.xstart == spawn_x and not instance._destroyed:
			return instance
	return null


func _visible_panel() -> NativePanel:
	for node: Node in NativeUI.find_children("*", "PanelContainer", true, false):
		if node is NativePanel and node.is_visible_in_tree():
			return node
	return null


func _button(parent: Node, title: String) -> Button:
	for node: Node in parent.find_children("*", "Button", true, false):
		var button: Button = node as Button
		if button.text == title:
			return button
	return null


func _click(point: Vector2, pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.position = point
	event.global_position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	get_viewport().push_input(event, true)


func _key(keycode: Key, pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = keycode
	event.pressed = pressed
	get_viewport().push_input(event, true)


func _touch(point: Vector2, index: int, pressed: bool) -> void:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.position = point
	event.index = index
	event.pressed = pressed
	get_viewport().push_input(event, true)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL: ", message)
