extends Node

const Canary = preload("fixtures/modern_content/canary_definition.gd")
const CELL: Vector2 = Vector2(224, 320)

var _failures: int = 0


func _ready() -> void:
	GM.auto_tick = false
	get_window().size = Vector2i(1152, 648)
	NativeUI.enabled_for_tests = false
	G.config.language = float(Locale.ENGLISH)
	GM.game_start(A.rm_logo)
	GM.instance_find(A.obj_persistent, 0).alarm[4] = -1.0
	GM.directory_create(G.directorio)

	await _test_inactive_when_disabled()
	NativeUI.enabled_for_tests = true
	await _enter_editor()
	await _test_open_rings_and_navigation()
	await _test_registered_entity_and_placement()
	await _test_disabled_slot_close_locale_and_resize()

	NativeUI.close_panels()
	await _sync_frames()
	print("HD category wheel tests: %d failed" % _failures)
	await GM._quit_for_test(1 if _failures > 0 else 0)


func _test_inactive_when_disabled() -> void:
	G.last_level = ""
	GM.room_goto(A.rm_editor)
	_tick(40)
	await _sync_frames()
	_check(not NativeUI.has_hd_room_overlay(A.rm_editor), "Editor HD overlay stays inactive when disabled")


func _enter_editor() -> void:
	G.last_level = ""
	GM.room_goto(A.rm_editor)
	_tick(60)
	await _sync_frames()


func _open_wheel() -> HdCategoryWheel:
	var overlay: HdEditorOverlay = _overlay() as HdEditorOverlay
	if overlay == null:
		return null
	(overlay.find_child("PaletteButton", true, false) as HdSvgButton).pressed.emit()
	_tick(8)
	await _sync_frames()
	var wheel: HdCategoryWheel = overlay.find_child("CategoryWheel", true, false) as HdCategoryWheel
	_check(wheel != null and wheel.visible, "PaletteButton opens HdCategoryWheel")
	return wheel


func _test_open_rings_and_navigation() -> void:
	var wheel: HdCategoryWheel = await _open_wheel()
	_check(wheel != null and wheel.visible, "PaletteButton opens HdCategoryWheel")
	if wheel == null:
		return
	_check(wheel.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "Wheel uses LINEAR_WITH_MIPMAPS")
	_check(wheel.mouse_filter == Control.MOUSE_FILTER_STOP, "Wheel intercepts pointer events when open")

	# Page 1 (Terrain, 8 slots)
	var ring: TextureRect = wheel.find_child("WheelRing", true, false) as TextureRect
	var prev_btn: BaseButton = wheel.find_child("PrevPageButton", true, false) as BaseButton
	var next_btn: BaseButton = wheel.find_child("NextPageButton", true, false) as BaseButton
	_check(ring.texture == HdCategoryWheel.RING_8_TEX, "Page 1 uses 8-slot ring")
	_check(not prev_btn.visible and next_btn.visible, "Page 1 hides PrevPageButton and shows NextPageButton")

	# Click CategoryTab1 (Items -> Page 3, 10 slots)
	(wheel.find_child("CategoryTab1", true, false) as BaseButton).pressed.emit()
	_tick(5)
	await _sync_frames()
	_check(ring.texture == HdCategoryWheel.RING_10_TEX, "Items category uses 10-slot ring")
	_check(prev_btn.visible and next_btn.visible, "Middle page shows both adjacent wheel buttons")

	# Click CategoryTab2 (Enemies -> Page 4, 7 slots)
	(wheel.find_child("CategoryTab2", true, false) as BaseButton).pressed.emit()
	_tick(5)
	await _sync_frames()
	_check(ring.texture == HdCategoryWheel.RING_7_TEX, "Enemies first page uses 7-slot ring")

	# Navigate to Page 8 (legacy page with 6 cards skipping slot 4)
	for _i: int in 4:
		next_btn.pressed.emit()
		_tick(5)
		await _sync_frames()
	_check(ring.texture == HdCategoryWheel.RING_7_TEX, "Page 8 uses 7-slot ring")
	var slot4: Control = wheel.find_child("WheelSlot4", true, false) as Control
	var slot5: Control = wheel.find_child("WheelSlot5", true, false) as Control
	_check(not slot4.visible and slot5.visible, "Sparse Page 8 hides unused slot 4 and keeps slot 5")

	# Verify pointer click on wheel backdrop does not leak to GM mouse
	var backdrop: Control = wheel.find_child("WheelBackdrop", true, false) as Control
	var safe_pos: Vector2 = backdrop.global_position + Vector2(36.0, 140.0)
	var down: InputEventMouseButton = InputEventMouseButton.new()
	down.position = safe_pos
	down.global_position = safe_pos
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	get_viewport().push_input(down, true)
	GM.tick()
	_check(not GM.mouse_check_button_pressed(GM.mb_left), "Clicking WheelBackdrop does not leak to GM mouse")
	var up: InputEventMouseButton = InputEventMouseButton.new()
	up.position = safe_pos
	up.global_position = safe_pos
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	get_viewport().push_input(up, true)
	_tick(20)
	await _sync_frames()
	_check(not wheel.visible, "Clicking WheelBackdrop closes HdCategoryWheel")


func _test_registered_entity_and_placement() -> void:
	if EntityRegistry.by_id(Canary.ID) == null:
		_check(Canary.register_fixture() == OK, "Canary entity registers for dynamic wheel page")
	var wheel: HdCategoryWheel = await _open_wheel()
	if wheel == null:
		return

	# Navigate to the dynamic Enemy page holding the registered Canary entity
	(wheel.find_child("CategoryTab2", true, false) as BaseButton).pressed.emit()
	_tick(5)
	await _sync_frames()
	var next_btn: BaseButton = wheel.find_child("NextPageButton", true, false) as BaseButton
	var target_pages: int = EditorPalettePages.header_start_page(3) - EditorPalettePages.header_start_page(2) - 1
	for _i: int in target_pages:
		next_btn.pressed.emit()
		_tick(5)
		await _sync_frames()

	var ring: TextureRect = wheel.find_child("WheelRing", true, false) as TextureRect
	_check(ring.texture == HdCategoryWheel.RING_8_TEX, "Registered entity dynamic page uses 8-slot ring")
	var slot0: Control = wheel.find_child("WheelSlot0", true, false) as Control
	var icon0: Control = slot0.find_child("IconLayer", true, false) as Control
	_check(slot0.visible and icon0 != null and icon0.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST,
		"Dynamic wheel slot icon uses TEXTURE_FILTER_NEAREST")

	var center_icon: Control = wheel.find_child("CenterPreviewIcon", true, false) as Control
	var bubble: Control = wheel.find_child("PreviewNameBubble", true, false) as Control
	_check(center_icon != null and center_icon.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST,
		"CenterPreviewIcon uses TEXTURE_FILTER_NEAREST")
	_check(bubble == null, "PreviewNameBubble is removed")

	# Wait for the 0.24s conveyor transition before clicking WheelSlot0 by screen coordinates
	await get_tree().create_timer(0.28).timeout
	await _sync_frames()
	var main_wheel: Control = wheel.find_child("MainWheel", true, false) as Control
	_check(is_equal_approx(main_wheel.scale.x, 1.0), "MainWheel settles to scale 1.0 after page transition")

	# Click slot 0 directly on the MainWheel
	var click_pos: Vector2 = slot0.global_position + slot0.size * 0.5
	for pressed: bool in [true, false]:
		var ev: InputEventMouseButton = InputEventMouseButton.new()
		ev.position = click_pos
		ev.global_position = click_pos
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		get_viewport().push_input(ev, true)
		GM.tick()
	_tick(15)
	await _sync_frames()
	_check(not wheel.visible, "Picking a wheel item closes HdCategoryWheel")
	_check(G.editor.selected_entity_id == Canary.ID, "Picking registered Canary sets G.editor.selected_entity_id")

	# Place registered entity onto the canvas
	var manager: GMObject = HdEditorBridge.editor_manager()
	manager.x = 192.0
	manager.y = 324.0
	var view: Vector2 = Vector2(0.0, 216.0)
	GM.camera_set_view_pos(0, view.x, view.y)
	GM.mouse_override = CELL + Vector2(8.0, 8.0) - view
	G.editor_activity = 1.0
	GM.tick()
	var cam_size: Vector2 = Vector2(GM.camera_get_view_width(0), GM.camera_get_view_height(0))
	var output: Rect2 = GM.output_rect()
	for pressed: bool in [true, false]:
		var ev: InputEventMouseButton = InputEventMouseButton.new()
		ev.position = output.position + GM.mouse_override / cam_size * output.size
		ev.global_position = ev.position
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		get_viewport().push_input(ev, true)
		GM.tick()
	var found: bool = false
	for marker: RegisteredEditorMarker in GM.with_list(EntityRegistry.editor_marker_object_id()):
		if marker.entity_id == Canary.ID:
			found = true
			break
	_check(found, "Canvas click after wheel pick places RegisteredEditorMarker")


func _test_disabled_slot_close_locale_and_resize() -> void:
	var wheel: HdCategoryWheel = await _open_wheel()
	if wheel == null:
		return

	# Page 1 slot 1 (Slopes) is disabled in legacy rm_editor
	(wheel.find_child("CategoryTab0", true, false) as BaseButton).pressed.emit()
	_tick(5)
	await _sync_frames()
	await get_tree().create_timer(0.28).timeout
	await _sync_frames()
	var slot1: Control = wheel.find_child("WheelSlot1", true, false) as Control
	var click_pos: Vector2 = slot1.global_position + slot1.size * 0.5
	for pressed: bool in [true, false]:
		var ev: InputEventMouseButton = InputEventMouseButton.new()
		ev.position = click_pos
		ev.global_position = click_pos
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		get_viewport().push_input(ev, true)
		GM.tick()
	_tick(8)
	await _sync_frames()
	_check(wheel.visible, "Clicking disabled slot does not close wheel")

	# Last page hides NextPageButton
	(wheel.find_child("CategoryTab3", true, false) as BaseButton).pressed.emit()
	_tick(5)
	await _sync_frames()
	var next_btn: BaseButton = wheel.find_child("NextPageButton", true, false) as BaseButton
	var total: int = EditorPalettePages.total_pages()
	var start_gizmos: int = EditorPalettePages.header_start_page(3)
	for _i: int in (total - start_gizmos):
		next_btn.pressed.emit()
		_tick(5)
		await _sync_frames()
	_check(not next_btn.visible, "Last page hides NextPageButton")

	# Locale hot-switch updates category tab label
	G.config.language = 4.0
	await _sync_frames()
	var tab0: BaseButton = wheel.find_child("CategoryTab0", true, false) as BaseButton
	_check(tab0.get("_label_text") == "地形", "CategoryTab0 localizes to Chinese")
	G.config.language = float(Locale.ENGLISH)
	await _sync_frames()

	# Resize alignment
	get_window().size = Vector2i(1600, 900)
	GM.tick()
	await _sync_frames()
	var canvas: Rect2 = HdUiFonts.canvas_rect(wheel)
	var main_wheel: Control = wheel.find_child("MainWheel", true, false) as Control
	var wheel_cx: float = main_wheel.position.x + main_wheel.size.x * 0.5
	_check(is_equal_approx(wheel_cx, canvas.position.x + canvas.size.x * 0.5),
		"MainWheel stays horizontally centered after window resize")
	get_window().size = Vector2i(1152, 648)
	GM.tick()
	await _sync_frames()

	# Close via WheelCloseButton
	(wheel.find_child("WheelCloseButton", true, false) as HdSvgButton).pressed.emit()
	_tick(15)
	await _sync_frames()
	_check(not wheel.visible, "WheelCloseButton closes HdCategoryWheel")
	_check((_overlay().find_child("TopBar", true, false) as Control).visible, "Closing wheel restores TopBar")


func _overlay() -> Control:
	var safe_area: Node = NativeUI.hd_ui.get_node("Root/SafeArea")
	if safe_area.get_child_count() == 0:
		return null
	return safe_area.get_child(0) as Control


func _tick(count: int) -> void:
	for _i: int in count:
		GM.tick()


func _sync_frames() -> void:
	await get_tree().physics_frame
	await get_tree().process_frame


func _check(condition: bool, message: String) -> bool:
	if not condition:
		_failures += 1
		printerr("FAIL: ", message)
	return condition
