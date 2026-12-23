class_name NativeUIShell
extends CanvasLayer
## Owns native modal focus, platform layout and the bridge to the legacy rooms.

const SETTINGS = preload("res://ui/native_settings_panel.tscn")
const PAUSE = preload("res://ui/native_pause_panel.tscn")
const BROWSER = preload("res://ui/native_level_browser.tscn")
const COURSE_WORLD = preload("res://ui/hd/course_world/hd_course_world.tscn")
const INSPECTOR = preload("res://ui/native_entity_inspector.tscn")
const TOUCH = preload("res://ui/touch_play_controls.tscn")
const MP_CONTROLLER = preload("res://ui/hd/multiplayer/mp_ui_controller.gd")
const LOAD_GUARDABOT = preload("res://objects/ui/obj_load_guardabot.gd")
const INSPECTOR_CLICK_DISTANCE: float = 6.0

var enabled_for_tests: bool = false
var touch_for_tests: bool = false
var mp_controller: MP_CONTROLLER
var _root: Control
var _shade: ColorRect
var _fade: ColorRect
var _fade_tween: Tween
var _safe: Control
var _touch: TouchPlayControls
var _panel: NativePanel
var _settings: NativeSettingsPanel
var _opened_in_room: int = -1
var _pressed_entity: GMObject
var _inspection_press_position: Vector2
var _pending_course_world_section: String = ""
var _return_to_course_world_section: String = ""
var _entered_course_world_play: bool = false
var _clear_check_filename: String = ""
var _entered_clear_check_play: bool = false
var _pending_upload_filename: String = ""

@onready var hd_ui: HdUiRoot = $HdUiRoot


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
	_fade = ColorRect.new()
	_fade.name = "FadeOverlay"
	_fade.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.hide()
	mp_controller = MP_CONTROLLER.new()
	mp_controller.name = "MpUiController"
	add_child(mp_controller)
	mp_controller.setup(self)
	_root.resized.connect(_update_layout)
	_update_layout()


func uses_native_ui() -> bool:
	return GM.auto_tick or enabled_for_tests or (mp_controller != null and mp_controller.has_active_ui_session())


## Legacy room controls can suppress their drawing and input when a replacement is mounted.
func has_hd_room_overlay(room: int) -> bool:
	return uses_native_ui() and GM.room == room and hd_ui.has_room_overlay(room)


func has_hd_cursor() -> bool:
	return uses_native_ui() and hd_ui != null and hd_ui.has_hd_cursor()


func fade_from_black(duration: float = 0.6) -> void:
	if not uses_native_ui():
		return
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade.color = Color(0.0, 0.0, 0.0, 1.0)
	_fade.show()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_fade, "color:a", 0.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_fade_tween.tween_callback(_fade.hide)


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
	panel.clear_check_requested.connect(start_clear_check_play)
	panel.settings_requested.connect(show_settings)
	_panel = panel
	_mount(panel)
	if not _pending_upload_filename.is_empty():
		var target_file: String = _pending_upload_filename
		_pending_upload_filename = ""
		panel.open_upload_for_file(target_file)
	return true


func start_clear_check_play(filename: String) -> bool:
	if filename.is_empty() or not filename.to_lower().ends_with(".json"):
		return false
	LOAD_GUARDABOT.clear_active_play()
	_return_to_course_world_section = ""
	_entered_course_world_play = false
	_clear_check_filename = filename
	_entered_clear_check_play = false
	_pending_upload_filename = ""
	G.checkpoint = -4.0
	G.checkpointroom = -4.0
	close_panels()
	G.editor.opened_from_editor = 0.0
	G.editor.guardabot_filename = filename
	G.session.guardabot_level = 1.0
	G.editor.guardabot_play_mode = 0.0
	GM.room_goto(A.rm_guardabot_play)
	return true


func on_local_course_cleared() -> void:
	if _clear_check_filename.is_empty() or GM.room != A.rm_guardabot_play:
		return
	var err_msg: String = CourseClearCheck.mark_file_cleared(
		GM._fix_path(G.editor.levels_directory), _clear_check_filename
	)
	if err_msg.is_empty():
		_pending_upload_filename = _clear_check_filename
	else:
		push_warning("Clear check save failed: %s" % err_msg)
	_clear_check_filename = ""
	_entered_clear_check_play = false


func open_course_world_from_intro(section: String = "hub") -> void:
	var target: String = section if not section.is_empty() else "hub"
	if GM.room == A.rm_title:
		close_panels()
		show_course_world(target)
		return
	_pending_course_world_section = target
	GM.run_at_next_tick(func() -> void: GM.room_goto(A.rm_title))


func play_course_world_level(
	filename: String = "",
	directory: String = "",
	document: Dictionary = {},
	return_section: String = "courses",
) -> bool:
	if document.is_empty() and filename.is_empty():
		return false
	if not document.is_empty():
		var checked: LevelCodecV1.Result = LevelCodecV1.validate(document)
		if not checked.succeeded():
			push_warning(checked.error)
			return false
		LOAD_GUARDABOT.active_play_document = checked.document.duplicate(true)
		LOAD_GUARDABOT.active_play_directory = ""
		var meta: Dictionary = checked.document.get("meta", {})
		G.editor.guardabot_filename = filename if not filename.is_empty() else str(meta.get("title", "course"))
	else:
		LOAD_GUARDABOT.active_play_document = {}
		LOAD_GUARDABOT.active_play_directory = directory
		G.editor.guardabot_filename = filename
	_return_to_course_world_section = return_section
	_entered_course_world_play = false
	close_panels()
	G.editor.opened_from_editor = 0.0
	G.session.guardabot_level = 1.0
	G.editor.guardabot_play_mode = 0.0
	GM.room_goto(A.rm_guardabot_play)
	return true


func show_course_world(initial_section: String = "hub") -> bool:
	if not uses_native_ui() or _panel != null or _settings != null:
		return false
	var panel: HdCourseWorld = COURSE_WORLD.instantiate() as HdCourseWorld
	panel.open_initial_section(initial_section)
	panel.dismissed.connect(close_panels)
	panel.play_local_course.connect(
		func(filename: String) -> void: play_course_world_level(filename, "", {}, "courses")
	)
	panel.play_downloaded_course.connect(
		func(filename: String) -> void:
			play_course_world_level(filename, CourseWorldStore.downloaded_dir(), {}, "courses")
	)
	panel.play_course_document.connect(
		func(doc: Dictionary, title_hint: String) -> void:
			play_course_world_level(title_hint, "", doc, "courses")
	)
	panel.host_course_multiplayer.connect(
		func(doc: Dictionary, title: String, cid: String, mode: String) -> void:
			if mp_controller != null:
				mp_controller.host_room_from_course_world({
					"course_document": doc,
					"course_title": title,
					"course_id": cid,
					"mode": mode,
					"return_section": "courses",
				})
	)
	panel.create_multiplayer_room.connect(
		func(mode: String, max_players: int) -> void:
			if mp_controller != null:
				mp_controller.host_room_from_course_world({
					"mode": mode,
					"max_players": max_players,
					"return_section": "multiplayer",
				})
	)
	panel.join_multiplayer_room.connect(
		func(addr: String, port: int, code: String) -> void:
			if mp_controller != null:
				mp_controller.join_room_from_course_world(addr, port, code, "multiplayer")
	)
	panel.settings_requested.connect(show_settings)
	_panel = panel
	_mount(panel)
	return true


func show_inspector(entity: GMObject) -> bool:
	if not uses_native_ui() or _panel != null or _settings != null or entity == null or entity._destroyed:
		return false
	var definition: EntityDef = EntityRegistry.by_editor_instance(entity)
	if definition == null or definition.editable_props.is_empty():
		return false
	var panel: NativeEntityInspector = INSPECTOR.instantiate() as NativeEntityInspector
	panel.set_entity(entity, definition)
	panel.dismissed.connect(close_panels)
	_panel = panel
	_mount(panel)
	return true


func show_multiplayer_lobby() -> bool:
	if not uses_native_ui() or _panel != null or _settings != null or mp_controller == null:
		return false
	var panel: NativePanel = mp_controller.open_lobby()
	if panel == null:
		return false
	_panel = panel
	_mount(panel)
	return true


func show_multiplayer_room() -> bool:
	if not uses_native_ui() or _panel != null or _settings != null or mp_controller == null:
		return false
	var panel: NativePanel = mp_controller.open_room()
	if panel == null:
		return false
	_panel = panel
	_mount(panel)
	return true


func show_multiplayer_pause() -> bool:
	if not uses_native_ui() or _panel != null or _settings != null or mp_controller == null:
		return false
	var panel: NativePanel = mp_controller.open_pause()
	if panel == null:
		return false
	_panel = panel
	_mount(panel)
	return true


func show_multiplayer_results(results: Dictionary = {}) -> bool:
	if not uses_native_ui() or _panel != null or _settings != null or mp_controller == null:
		return false
	var panel: NativePanel = mp_controller.open_results(results)
	if panel == null:
		return false
	_panel = panel
	_mount(panel)
	return true


func is_multiplayer_match_active() -> bool:
	return mp_controller != null and mp_controller.is_match_active()


func is_touch_controls_visible() -> bool:
	return _touch != null and _touch.visible


func close_panels() -> void:
	_pressed_entity = null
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
		if not _panel.is_full_viewport():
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


func _load_level(filename: String, editing: bool, directory: String = "") -> void:
	LOAD_GUARDABOT.clear_active_play()
	_return_to_course_world_section = ""
	_entered_course_world_play = false
	_clear_check_filename = ""
	_entered_clear_check_play = false
	if editing and not directory.is_empty():
		return
	close_panels()
	G.editor.opened_from_editor = 0.0
	G.editor.guardabot_filename = filename
	G.session.guardabot_level = 1.0
	G.editor.guardabot_play_mode = 0.0
	if editing:
		G.editor.last_level = filename
		GM.room_goto(A.rm_editor)
	else:
		LOAD_GUARDABOT.active_play_directory = directory
		GM.room_goto(A.rm_guardabot_play)


func _physics_process(_delta: float) -> void:
	hd_ui.sync_room(GM.room, uses_native_ui())
	if (_panel != null or _settings != null) and GM.room != _opened_in_room:
		var keep_mp: bool = _panel != null and _panel.get_script() != null and (
			str(_panel.get_script().resource_path).begins_with("res://ui/hd/multiplayer/")
		)
		if not keep_mp:
			close_panels()
	if not _return_to_course_world_section.is_empty():
		if GM.room == A.rm_guardabot_play:
			_entered_course_world_play = true
		elif _entered_course_world_play and GM.room == A.rm_title:
			_pending_course_world_section = _return_to_course_world_section
			_return_to_course_world_section = ""
			_entered_course_world_play = false
		elif _entered_course_world_play and GM.room != A.rm_guardabot_play:
			_return_to_course_world_section = ""
			_entered_course_world_play = false
	if not _clear_check_filename.is_empty():
		if GM.room == A.rm_guardabot_play:
			_entered_clear_check_play = true
		elif _entered_clear_check_play and GM.room != A.rm_guardabot_play:
			_clear_check_filename = ""
			_entered_clear_check_play = false
	if not _pending_course_world_section.is_empty() and GM.room == A.rm_title and _panel == null and _settings == null:
		var target_section: String = _pending_course_world_section
		_pending_course_world_section = ""
		show_course_world(target_section)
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
	if is_multiplayer_match_active():
		if event.is_action_pressed("ui_cancel"):
			show_multiplayer_pause()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventJoypadButton and event.button_index == JOY_BUTTON_START and event.pressed:
			show_multiplayer_pause()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventJoypadButton and event.button_index == JOY_BUTTON_START and event.pressed:
		_request_pause()
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		if event.pressed:
			_begin_inspection(event.position)
		else:
			_finish_inspection(event.position)
	elif (event is InputEventMouseMotion or event is InputEventScreenDrag) and is_instance_valid(_pressed_entity):
		if not _is_inspection_click(_editor_position(event.position)):
			_pressed_entity = null


func _begin_inspection(position: Vector2) -> void:
	var room_position: Vector2 = _editor_position(position)
	var target: GMObject = _editor_entity_at(room_position)
	var definition: EntityDef = EntityRegistry.by_editor_instance(target)
	_pressed_entity = null
	if definition == null or definition.editable_props.is_empty():
		return
	if target is RegisteredEditorMarker or definition.inspect_on_release:
		_pressed_entity = target
		_inspection_press_position = room_position
	elif show_inspector(target):
		get_viewport().set_input_as_handled()


func _finish_inspection(position: Vector2) -> void:
	if not is_instance_valid(_pressed_entity):
		return
	var entity: WeakRef = weakref(_pressed_entity)
	_pressed_entity = null
	var room_position: Vector2 = _editor_position(position)
	if not _is_inspection_click(room_position):
		return
	# Let the legacy mouse release end the drag before a modal clears pending input.
	GM.run_at_next_tick(func() -> void:
		GM.run_at_next_tick(_inspect_clicked_entity.bind(entity, room_position))
	)


func _is_inspection_click(room_position: Vector2) -> bool:
	return room_position.is_finite() and _inspection_press_position.distance_to(room_position) <= INSPECTOR_CLICK_DISTANCE


func _inspect_clicked_entity(reference: WeakRef, room_position: Vector2) -> void:
	var entity: GMObject = reference.get_ref() as GMObject
	if entity != null and _editor_entity_at(room_position) == entity:
		show_inspector(entity)


func _editor_entity_at(room_position: Vector2) -> GMObject:
	if GM.room != A.rm_editor or not room_position.is_finite():
		return null
	var manager: EditorManager = GM.instance_find(A.obj_editormanager, 0) as EditorManager
	return EditorBrush.select_entity(manager, room_position) if manager != null else null


func _editor_position(position: Vector2) -> Vector2:
	var output: Rect2 = GM.output_rect()
	if GM.room != A.rm_editor or not output.has_point(position):
		return Vector2.INF
	var camera: int = GM.view_get_camera(0)
	var origin: Vector2 = Vector2(GM.camera_get_view_x(camera), GM.camera_get_view_y(camera))
	var extent: Vector2 = Vector2(GM.camera_get_view_width(camera), GM.camera_get_view_height(camera))
	return origin + (position - output.position) * extent / output.size


func _request_pause() -> void:
	if is_multiplayer_match_active():
		show_multiplayer_pause()
		return
	var manager: LevelManager = GM.instance_find(A.obj_levelmanager, 0) as LevelManager
	if manager != null and manager.editor == 0.0:
		GM.run_at_next_tick(manager.request_pause.bind(true))


func _update_touch() -> void:
	var active: bool = touch_for_tests or (OS.has_feature("android") and G.config.touch_controls == 1.0)
	var level: LevelManager = GM.instance_find(A.obj_levelmanager, 0) as LevelManager if active else null
	var playable: bool = GM.room in [A.rm_guardabot_play, A.rm_template, A.rm_editor]
	var single_ok: bool = playable and level != null and level.editor == 0.0
	var mp_ok: bool = active and is_multiplayer_match_active()
	_touch.visible = (single_ok or mp_ok) and _panel == null and _settings == null


func _update_layout() -> void:
	var area: Rect2 = Rect2(Vector2.ZERO, _root.size)
	if OS.has_feature("android"):
		var origin: Vector2 = Vector2(DisplayServer.window_get_position())
		var safe: Rect2 = Rect2(DisplayServer.get_display_safe_area())
		safe.position -= origin
		var cutouts: Array[Rect2] = DisplayServer.get_display_cutouts()
		for index: int in cutouts.size():
			cutouts[index].position -= origin
		area = HdUiRoot.fit_safe_area(area, safe, cutouts)
	_safe.position = area.position
	_safe.size = area.size
	if _panel != null:
		_fit_panel(_panel)
	if _settings != null:
		_fit_panel(_settings)


func _fit_panel(panel: NativePanel) -> void:
	if panel.is_full_viewport():
		panel.position = Vector2.ZERO
		panel.size = _safe.size
		return
	panel.size = panel.preferred_panel_size(_safe.size)
	panel.position = (_safe.size - panel.size) * 0.5
