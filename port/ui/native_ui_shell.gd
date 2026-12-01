class_name NativeUIShell
extends CanvasLayer
## Owns native modal focus, platform layout and the bridge to the legacy rooms.

const SETTINGS = preload("res://ui/native_settings_panel.tscn")
const PAUSE = preload("res://ui/native_pause_panel.tscn")
const BROWSER = preload("res://ui/native_level_browser.tscn")
const INSPECTOR = preload("res://ui/native_entity_inspector.tscn")
const TOUCH = preload("res://ui/touch_play_controls.tscn")

var enabled_for_tests: bool = false
var touch_for_tests: bool = false
var _root: Control
var _shade: ColorRect
var _safe: Control
var _touch: TouchPlayControls
var _panel: NativePanel
var _settings: NativeSettingsPanel
var _opened_in_room: int = -1


func _ready() -> void:
	layer = 20
	_root = Control.new()
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade = ColorRect.new()
	_shade.color = Color(0.02, 0.04, 0.08, 0.66)
	_root.add_child(_shade)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.hide()
	_safe = Control.new()
	_safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_safe)
	_touch = TOUCH.instantiate() as TouchPlayControls
	_safe.add_child(_touch)
	_touch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_touch.pause_requested.connect(_request_pause)
	_touch.hide()
	_root.resized.connect(_update_layout)
	_update_layout()


func uses_native_ui() -> bool:
	return GM.auto_tick or enabled_for_tests


func show_settings() -> bool:
	if not uses_native_ui() or _settings != null:
		return false
	if _panel != null:
		_panel.hide()
	_settings = SETTINGS.instantiate() as NativeSettingsPanel
	_settings.dismissed.connect(_close_settings)
	_mount(_settings)
	return true


func show_pause(resume: Callable, restart: Callable, leave: Callable) -> bool:
	if not uses_native_ui() or _panel != null or _settings != null:
		return false
	var panel: NativePausePanel = PAUSE.instantiate() as NativePausePanel
	panel.can_restart = G.session.post_level == 0.0 and (G.session.lives > 1.0 or G.session.challenge_mode == 0.0)
	panel.can_leave = G.session.lives > 0.0 or G.session.challenge_mode == 0.0
	panel.leave_key = &"pause.return_editor" if GM.room == A.rm_editor else &"pause.return_menu"
	panel.resume_requested.connect(_pause_action.bind(resume))
	panel.restart_requested.connect(_pause_action.bind(restart))
	panel.leave_requested.connect(_pause_action.bind(leave))
	panel.settings_requested.connect(show_settings)
	_panel = panel
	_mount(panel)
	return true


func show_library() -> bool:
	if not uses_native_ui() or _panel != null or _settings != null:
		return false
	var panel: NativeLevelBrowser = BROWSER.instantiate() as NativeLevelBrowser
	panel.dismissed.connect(_close_library)
	panel.open_level.connect(_load_level)
	panel.settings_requested.connect(show_settings)
	_panel = panel
	_mount(panel)
	return true


func show_inspector(entity: GMObject) -> bool:
	if not uses_native_ui() or _panel != null or _settings != null or entity == null or entity._destroyed:
		return false
	var definition: EntityDef = EntityRegistry.by_editor_object(StringName(GM.object_get_name(entity.object_index)))
	if definition == null or definition.editable_props.is_empty():
		return false
	var panel: NativeEntityInspector = INSPECTOR.instantiate() as NativeEntityInspector
	panel.set_entity(entity, definition)
	panel.dismissed.connect(close_panels)
	_panel = panel
	_mount(panel)
	return true


func close_panels() -> void:
	if _settings != null:
		_remove(_settings)
		_settings = null
	if _panel != null:
		_remove(_panel)
		_panel = null
	GM.set_ui_modal_blocked(false)
	_shade.hide()
	_update_touch()


func _mount(panel: NativePanel) -> void:
	_opened_in_room = GM.room
	GM.set_ui_modal_blocked(true)
	_shade.show()
	_touch.hide()
	_safe.add_child(panel)
	_fit_panel(panel)


func _remove(panel: NativePanel) -> void:
	panel.hide()
	panel.queue_free()


func _close_settings() -> void:
	_remove(_settings)
	_settings = null
	if _panel != null:
		_panel.show()
		for child: Node in _panel.body.get_children():
			if child is Button:
				child.grab_focus()
				break
	else:
		close_panels()


func _pause_action(action: Callable) -> void:
	close_panels()
	GM.run_at_next_tick(action)


func _close_library() -> void:
	var from_editor: bool = G.editor.opened_from_editor == 1.0
	close_panels()
	G.editor.opened_from_editor = 0.0
	GM.room_goto(A.rm_editor if from_editor else A.rm_title)


func _load_level(filename: String, editing: bool) -> void:
	close_panels()
	G.editor.opened_from_editor = 0.0
	G.editor.guardabot_filename = filename
	G.session.guardabot_level = 1.0
	G.editor.guardabot_play_mode = 0.0
	if editing:
		G.editor.last_level = filename
		GM.room_goto(A.rm_editor)
	else:
		GM.room_goto(A.rm_guardabot_play)


func _physics_process(_delta: float) -> void:
	if (_panel != null or _settings != null) and GM.room != _opened_in_room:
		close_panels()
	_update_touch()


func _unhandled_input(event: InputEvent) -> void:
	if not uses_native_ui():
		return
	if event.is_action_pressed("ui_cancel") and (_settings != null or _panel != null):
		get_viewport().set_input_as_handled()
		var active: NativePanel = _settings if _settings != null else _panel
		active.dismissed.emit()
		return
	if _panel != null or _settings != null:
		return
	if event is InputEventJoypadButton and event.button_index == JOY_BUTTON_START and event.pressed:
		_request_pause()
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch and event.pressed:
		_try_inspect(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_try_inspect(event.position)


func _try_inspect(position: Vector2) -> void:
	var output: Rect2 = GM.output_rect()
	if GM.room != A.rm_editor or not output.has_point(position):
		return
	var manager: EditorManager = GM.instance_find(A.obj_editormanager, 0) as EditorManager
	if manager == null:
		return
	var camera: int = GM.view_get_camera(0)
	var origin: Vector2 = Vector2(GM.camera_get_view_x(camera), GM.camera_get_view_y(camera))
	var extent: Vector2 = Vector2(GM.camera_get_view_width(camera), GM.camera_get_view_height(camera))
	var room_position: Vector2 = origin + (position - output.position) * extent / output.size
	if show_inspector(EditorBrush.select_entity(manager, room_position)):
		get_viewport().set_input_as_handled()


func _request_pause() -> void:
	var manager: LevelManager = GM.instance_find(A.obj_levelmanager, 0) as LevelManager
	if manager != null and manager.editor == 0.0:
		GM.run_at_next_tick(manager.request_pause.bind(true))


func _update_touch() -> void:
	var active: bool = touch_for_tests or (OS.has_feature("android") and G.config.touch_controls == 1.0)
	var level: LevelManager = GM.instance_find(A.obj_levelmanager, 0) as LevelManager if active else null
	var playable: bool = GM.room in [A.rm_guardabot_play, A.rm_template, A.rm_editor]
	_touch.visible = playable and level != null and level.editor == 0.0 and _panel == null and _settings == null


func _update_layout() -> void:
	var area: Rect2 = Rect2(Vector2.ZERO, _root.size)
	if OS.has_feature("android"):
		var safe: Rect2 = Rect2(DisplayServer.get_display_safe_area())
		if safe.has_area():
			safe.position -= Vector2(DisplayServer.window_get_position())
			var clipped: Rect2 = area.intersection(safe)
			if clipped.has_area():
				area = clipped
	_safe.position = area.position
	_safe.size = area.size
	if _panel != null:
		_fit_panel(_panel)
	if _settings != null:
		_fit_panel(_settings)


func _fit_panel(panel: NativePanel) -> void:
	panel.size = Vector2(minf(536.0, _safe.size.x - 24.0), minf(490.0, _safe.size.y - 24.0))
	panel.position = (_safe.size - panel.size) * 0.5
