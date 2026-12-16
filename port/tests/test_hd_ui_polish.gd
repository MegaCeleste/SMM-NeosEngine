extends Node

const KOOPA: StringName = &"smmne:koopa_green"

var _failures: int = 0


func _ready() -> void:
	GM.auto_tick = false
	get_window().size = Vector2i(1152, 648)
	NativeUI.enabled_for_tests = true
	GM.game_start(A.rm_logo)
	G.config.language = float(Locale.ENGLISH)
	var persistent: GamePersistence = GM.instance_find(A.obj_persistent, 0) as GamePersistence
	if persistent != null:
		persistent.alarm[4] = -1.0
	await get_tree().process_frame

	await _test_touch_controls()
	await _test_modal_skinning()
	await _test_entity_inspector()

	NativeUI.close_panels()
	NativeUI.touch_for_tests = false
	await get_tree().process_frame
	print("HD UI polish tests: %d failed" % _failures)
	await GM._quit_for_test(1 if _failures > 0 else 0)


func _test_touch_controls() -> void:
	var touch: TouchPlayControls = preload("res://ui/touch_play_controls.tscn").instantiate() as TouchPlayControls
	add_child(touch)
	touch.size = Vector2(1152.0, 648.0)
	await get_tree().process_frame

	var buttons: Array[Node] = touch.find_children("*", "Button", true, false)
	_check(buttons.size() == TouchPlayControls.LABELS.size(), "TouchPlayControls exposes all 8 Button nodes")
	for i: int in TouchPlayControls.LABELS.size():
		var btn: Button = _find_button(touch, TouchPlayControls.LABELS[i])
		_check(btn != null, "Touch button exists for %s" % TouchPlayControls.LABELS[i])
	_check(touch.button_texture(4) != null and "run_grab.svg" in touch.button_texture(4).resource_path, "Run button uses sm4j SVG")
	_check(touch.button_texture(5) != null and "jump.svg" in touch.button_texture(5).resource_path, "Jump button uses sm4j SVG")
	_check(touch.button_texture(6) != null and "run_toggle.svg" in touch.button_texture(6).resource_path, "Spin button uses sm4j SVG")
	_check(touch.button_texture(7) != null and "btn_menu.svg" in touch.button_texture(7).resource_path, "Pause button uses HD menu SVG")

	var jump_btn: Button = _find_button(touch, "Jump")
	var right_btn: Button = _find_button(touch, "▶")
	if jump_btn != null and right_btn != null:
		_touch(right_btn.get_global_rect().get_center(), 0, true)
		_touch(jump_btn.get_global_rect().get_center(), 1, true)
		GM.tick()
		_check(GM.keyboard_check(int(G.derecha)) and GM.keyboard_check(int(G.saltar)), "Touch SVG buttons drive multi-touch keys")
		_check(bool(right_btn.get("pressed_visual")) and bool(jump_btn.get("pressed_visual")), "Multi-touch updates pressed visuals")
		_touch(Vector2.ZERO, 0, false)
		_touch(Vector2.ZERO, 1, false)
		GM.tick()
		_check(not bool(right_btn.get("pressed_visual")) and not bool(jump_btn.get("pressed_visual")), "Touch release clears pressed visuals")

	touch.queue_free()
	await get_tree().process_frame


func _test_modal_skinning() -> void:
	_check(NativeUI.show_settings(), "Settings modal opens")
	await get_tree().process_frame
	var settings: NativeSettingsPanel = _active_panel() as NativeSettingsPanel
	_check(settings != null, "Settings panel is mounted")
	if settings != null:
		var header_icon: TextureRect = settings.find_child("ModalHeaderIcon", true, false) as TextureRect
		_check(header_icon != null and header_icon.texture != null, "Settings modal has header badge icon")
		_check(settings.find_child("ModalCloseButton", true, false) == null, "Settings modal omits top-right close button (1:1 SMM2)")
		_check(settings.find_child("WarningButton", true, false) != null, "Settings modal has footer warning button")
		_check(settings.find_child("HelpButton", true, false) != null, "Settings modal has footer help button")
		var luigi_card: Button = settings.find_child("CharacterChoice1", true, false) as Button
		_check(settings.find_child("CharacterChoice0", true, false) != null and luigi_card != null and settings.find_child("CharacterChoice3", true, false) != null, "Settings modal shows all 4 character cards")
		if luigi_card != null:
			luigi_card.pressed.emit()
			_check(int(G.config.character) == 1, "Clicking Luigi character card updates G.config.character")
			var mario_card: Button = settings.find_child("CharacterChoice0", true, false) as Button
			if mario_card != null:
				mario_card.pressed.emit()
		var picker: OptionButton = settings.find_children("*", "OptionButton", true, false)[0] as OptionButton
		picker.item_selected.emit(4)
		_check(_find_button(settings, "完成") != null, "Settings locale change updates confirm button text")
		picker.item_selected.emit(Locale.ENGLISH)
		var done_btn: Button = _find_button(settings, "Done")
		_check(done_btn != null, "Settings has Done confirm button")
		if done_btn != null:
			done_btn.pressed.emit()
		await get_tree().process_frame
		_check(_active_panel() == null, "Done confirm button dismisses settings")

	_check(NativeUI.show_pause(func() -> void: pass, func() -> void: pass, func() -> void: pass), "Pause modal opens")
	await get_tree().process_frame
	var pause: NativePausePanel = _active_panel() as NativePausePanel
	_check(pause != null, "Pause panel is mounted")
	if pause != null:
		_check(pause.size.x <= 420.0 and pause.size.y <= 360.0, "Pause modal uses compact preferred size")
		_check(pause.find_child("ModalCloseButton", true, false) != null, "Pause modal has close button")
		_check(_find_button(pause, "Continue") != null, "Pause modal has Continue button")
		NativeUI.close_panels()
		await get_tree().process_frame

	_check(NativeUI.show_course_world("hub"), "Course World full-viewport panel opens")
	await get_tree().process_frame
	var cw: NativePanel = _active_panel()
	_check(cw != null and cw.is_full_viewport(), "Course World reports full viewport")
	if cw != null:
		_check(cw.find_child("ModalCloseButton", true, false) == null, "Full-viewport panels do not receive modal close button")
		NativeUI.close_panels()
		await get_tree().process_frame


func _test_entity_inspector() -> void:
	GM.room_goto(A.rm_editor)
	for _i: int in 40:
		GM.tick()
		if GM.instance_find(A.obj_levelmanager, 0) != null:
			break
	await _sync_room()

	var koopa: GMObject = GM.instance_create(176.0, 352.0, A.obj_koopa_res)
	_check(NativeUI.show_inspector(koopa), "Entity inspector opens for Koopa")
	await get_tree().process_frame
	var inspector: NativeEntityInspector = _active_panel() as NativeEntityInspector
	_check(inspector != null, "Entity inspector is mounted")
	if inspector != null:
		_check(inspector.find_child("ModalCloseButton", true, false) != null, "Entity inspector has close button")
		_check(inspector.find_child("ModalHeaderIcon", true, false) != null, "Entity inspector has wrench header icon")
		_check(_find_button(inspector, "Done") != null, "Entity inspector has localized Done button")
		var wings: CheckButton = inspector.find_child("wings", true, false) as CheckButton
		if wings != null:
			wings.button_pressed = true
		_check(bool(EntityRegistry.by_id(KOOPA).read_editor_props(koopa)["wings"]), "Inspector updates Koopa props")
		NativeUI.close_panels()
		await get_tree().process_frame


func _active_panel() -> NativePanel:
	for node: Node in NativeUI.find_children("*", "PanelContainer", true, false):
		if node is NativePanel and node.is_visible_in_tree():
			return node as NativePanel
	return null


func _find_button(parent: Node, title: String) -> Button:
	for node: Node in parent.find_children("*", "Button", true, false):
		var btn: Button = node as Button
		if btn != null and btn.text == title:
			return btn
	return null


func _touch(point: Vector2, index: int, pressed: bool) -> void:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.position = point
	event.index = index
	event.pressed = pressed
	get_viewport().push_input(event, true)


func _sync_room() -> void:
	await get_tree().physics_frame
	await get_tree().process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL: ", message)
