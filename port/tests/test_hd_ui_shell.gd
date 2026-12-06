extends Node

const MENU_TEXTURE: Texture2D = preload("res://ui/assets/common/btn_menu.svg")

var _failures: int = 0
var _activations: int = 0


func _ready() -> void:
	GM.auto_tick = false
	get_window().size = Vector2i(1152, 648)
	var hd_ui: HdUiRoot = NativeUI.hd_ui
	var root: Control = hd_ui.get_node("Root") as Control
	_check(hd_ui.layer == 18 and NativeUI.layer == 20, "Room overlays sit below native modals")
	_check(root.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "HD textures use linear mipmaps")
	_check(root.mouse_filter == Control.MOUSE_FILTER_IGNORE, "The HD root passes through empty space")
	_check(MENU_TEXTURE.get_size() == Vector2(240, 264), "The menu SVG imports at four times its declared size")

	var scene: PackedScene = _make_overlay()
	hd_ui.set_room_overlay(A.rm_intro, scene)
	hd_ui.set_room_overlay(A.rm_title, scene)
	GM.game_start(A.rm_logo)
	GM.room_goto(A.rm_intro)
	GM.tick()
	await _sync_room()
	_check(GM.room == A.rm_intro, "The intro room is loaded")
	_check(root.find_child("FixtureButton", true, false) == null, "Manual ticks leave HD UI inactive by default")
	_check(not NativeUI.has_hd_room_overlay(A.rm_intro), "Legacy UI remains eligible when native UI is disabled")

	NativeUI.enabled_for_tests = true
	await _sync_room()
	var button: HdSvgButton = root.find_child("FixtureButton", true, false) as HdSvgButton
	var button_id: int = 0
	_check(button != null and NativeUI.has_hd_room_overlay(A.rm_intro), "An active overlay enables the legacy guard")
	if button != null:
		button_id = button.get_instance_id()
		await _verify_pointer(button)

	GM.room_goto(A.rm_title)
	GM.tick()
	await _sync_room()
	var next_button: Node = root.find_child("FixtureButton", true, false)
	_check(
		next_button != null and next_button.get_instance_id() != button_id,
		"A room change replaces the overlay using the same scene",
	)
	_check(NativeUI.has_hd_room_overlay(A.rm_title), "The guard follows the new room")
	_check(not NativeUI.has_hd_room_overlay(A.rm_intro), "The old room loses its guard")
	GM.room_goto(A.rm_logo)
	GM.tick()
	await _sync_room()
	_check(root.find_child("FixtureButton", true, false) == null, "Leaving a registered room unmounts the overlay")
	_check(not NativeUI.has_hd_room_overlay(A.rm_logo), "An unregistered room has no legacy guard")

	_verify_safe_area()
	print("HD UI shell tests: %d failed" % _failures)
	await GM._quit_for_test(1 if _failures > 0 else 0)


func _make_overlay() -> PackedScene:
	var overlay: Control = Control.new()
	var button: HdSvgButton = HdSvgButton.new()
	button.name = "FixtureButton"
	button.position = Vector2(100, 100)
	button.size = Vector2(60, 66)
	button.texture_normal = MENU_TEXTURE
	button.play_sounds = false
	overlay.add_child(button)
	button.owner = overlay
	var scene: PackedScene = PackedScene.new()
	_check(scene.pack(overlay) == OK, "The room overlay fixture packs")
	overlay.free()
	return scene


func _verify_pointer(button: HdSvgButton) -> void:
	button.pressed.connect(func() -> void: _activations += 1)
	var point: Vector2 = button.get_global_rect().get_center()
	_mouse(point, MOUSE_BUTTON_LEFT, true)
	GM.tick()
	_check(not GM.mouse_check_button_pressed(GM.mb_left), "An HD button consumes the press")
	_check(not GM.mouse_check_button(GM.mb_left), "The consumed press never sets held state")
	_mouse(point, MOUSE_BUTTON_LEFT, false)
	_mouse(point, MOUSE_BUTTON_WHEEL_UP, true)
	_mouse(point, MOUSE_BUTTON_WHEEL_UP, false)
	GM.tick()
	_check(_activations == 1, "The native button activates exactly once")
	_check(not GM.mouse_check_button_released(GM.mb_left), "The HD button consumes the release")
	_check(not GM.mouse_wheel_up(), "The wheel does not pass through the HD button")

	var open_space: Vector2 = Vector2(300, 180)
	_mouse(open_space, MOUSE_BUTTON_LEFT, true)
	GM.tick()
	_check(GM.mouse_check_button_pressed(GM.mb_left), "A press in empty space reaches the legacy latch")
	_mouse(point, MOUSE_BUTTON_LEFT, false)
	await get_tree().process_frame
	GM.tick()
	_check(not GM.mouse_check_button(GM.mb_left), "A release over the HD button clears an existing legacy hold")
	_check(GM.mouse_check_button_released(GM.mb_left), "A canvas press still gets its release over the button")
	_check(_activations == 1, "Releasing a canvas press over the button does not activate it")


func _verify_safe_area() -> void:
	var bounds: Rect2 = Rect2(0, 0, 1152, 648)
	var safe: Rect2 = Rect2(30, 0, 1122, 630)
	var cutouts: Array[Rect2] = [Rect2(0, 250, 30, 148)]
	_check(HdUiRoot.fit_safe_area(bounds, safe, cutouts) == safe, "An Android inset is applied once")
	_check(
		HdUiRoot.fit_safe_area(bounds, Rect2(), cutouts) == Rect2(30, 0, 1122, 648),
		"A cutout still bounds interactive layout when the platform safe rect is unavailable",
	)


func _mouse(point: Vector2, button: MouseButton, pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.position = point
	event.global_position = point
	event.button_index = button
	event.pressed = pressed
	get_viewport().push_input(event, true)


func _sync_room() -> void:
	await get_tree().physics_frame
	await get_tree().process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: ", message)
