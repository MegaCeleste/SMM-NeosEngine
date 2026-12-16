class_name TouchPlayControls
extends Control
## Each touch index owns one virtual key until that finger lifts or leaves the controls.

signal pause_requested

const LABELS: Array[String] = ["◀", "▶", "▲", "▼", "Run", "Jump", "Spin", "Ⅱ"]
const PAUSE: int = 7
const SOURCE_BASE: int = 1000
const DIR_VECTORS: Array[Vector2] = [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]

const RUN_TEX: Texture2D = preload("res://ui/assets/controls/sm4j/run_grab.svg")
const RUN_PRESSED_TEX: Texture2D = preload("res://ui/assets/controls/sm4j/run_grab_pressed.svg")
const JUMP_TEX: Texture2D = preload("res://ui/assets/controls/sm4j/jump.svg")
const JUMP_PRESSED_TEX: Texture2D = preload("res://ui/assets/controls/sm4j/jump_pressed.svg")
const SPIN_TEX: Texture2D = preload("res://ui/assets/controls/sm4j/run_toggle.svg")
const SPIN_PRESSED_TEX: Texture2D = preload("res://ui/assets/controls/sm4j/run_toggle_pressed.svg")
const PAUSE_TEX: Texture2D = preload("res://ui/assets/common/btn_menu.svg")

var _buttons: Array[_TouchButton] = []
var _contacts: Dictionary[int, int] = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for index: int in LABELS.size():
		var button: _TouchButton = _TouchButton.new()
		button.text = LABELS[index]
		button.focus_mode = Control.FOCUS_NONE
		button.modulate.a = 0.88
		_configure_button_visual(button, index)
		button.gui_input.connect(_press.bind(index))
		add_child(button)
		_buttons.append(button)
	resized.connect(_layout)
	visibility_changed.connect(_clear_when_hidden)
	_layout()


func button_texture(index: int) -> Texture2D:
	if index < 0 or index >= _buttons.size():
		return null
	return _buttons[index].texture_normal


func _configure_button_visual(button: _TouchButton, index: int) -> void:
	if index < DIR_VECTORS.size():
		button.dir_vector = DIR_VECTORS[index]
		return
	match index:
		4:
			button.texture_normal = RUN_TEX
			button.texture_pressed = RUN_PRESSED_TEX
		5:
			button.texture_normal = JUMP_TEX
			button.texture_pressed = JUMP_PRESSED_TEX
		6:
			button.texture_normal = SPIN_TEX
			button.texture_pressed = SPIN_PRESSED_TEX
		PAUSE:
			button.texture_normal = PAUSE_TEX
			button.texture_pressed = PAUSE_TEX


func _layout() -> void:
	var btn_size: float = clampf(minf(size.x, size.y) * 0.115, 56.0, 88.0)
	var gap: float = 6.0
	var margin: float = 14.0
	var cell: float = btn_size + gap
	var floor_y: float = size.y - btn_size - margin
	var right: float = size.x - btn_size - margin
	var positions: Array[Vector2] = [
		Vector2(margin, floor_y - cell), Vector2(margin + 2.0 * cell, floor_y - cell),
		Vector2(margin + cell, floor_y - 2.0 * cell), Vector2(margin + cell, floor_y),
		Vector2(right - cell, floor_y), Vector2(right, floor_y - cell),
		Vector2(right, floor_y), Vector2(right, margin),
	]
	for index: int in _buttons.size():
		_buttons[index].size = Vector2.ONE * btn_size
		_buttons[index].position = positions[index]


func _press(event: InputEvent, action: int) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_buttons[action].accept_event()
		if action == PAUSE:
			_buttons[PAUSE].pressed_visual = true
			pause_requested.emit()
		else:
			_contacts[event.index] = action
			GM.set_virtual_key_state(SOURCE_BASE + event.index, _key(action), true)
			_sync_pressed_visuals()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not event.pressed:
		if _buttons.size() > PAUSE and _buttons[PAUSE].pressed_visual:
			_buttons[PAUSE].pressed_visual = false
		if _contacts.has(event.index):
			_release(event.index)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and _contacts.has(event.index):
		var next_action: int = _hit_button(event.position)
		var previous: int = _contacts[event.index]
		if previous != next_action:
			_contacts[event.index] = next_action
			GM.set_virtual_key_state(SOURCE_BASE + event.index, _key(next_action), next_action >= 0)
			_sync_pressed_visuals()
		get_viewport().set_input_as_handled()


func _hit_button(point: Vector2) -> int:
	for index: int in range(PAUSE):
		if _buttons[index].get_global_rect().has_point(point):
			return index
	return -1


func _key(action: int) -> int:
	var keys: Array[float] = [
		G.config.key_left, G.config.key_right, G.config.key_up, G.config.key_down,
		G.config.key_run, G.config.key_jump, G.config.key_spin_jump,
	]
	return int(keys[action]) if action >= 0 else 0


func _release(finger: int) -> void:
	GM.set_virtual_key_state(SOURCE_BASE + finger, 0, false)
	_contacts.erase(finger)
	_sync_pressed_visuals()


func _sync_pressed_visuals() -> void:
	for index: int in _buttons.size():
		if index == PAUSE:
			continue
		var active: bool = false
		for finger: int in _contacts:
			if _contacts[finger] == index:
				active = true
				break
		_buttons[index].pressed_visual = active


func _clear_when_hidden() -> void:
	if not is_visible_in_tree():
		for finger: int in _contacts.keys():
			_release(finger)
		if _buttons.size() > PAUSE:
			_buttons[PAUSE].pressed_visual = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		for finger: int in _contacts.keys():
			_release(finger)
		if _buttons.size() > PAUSE:
			_buttons[PAUSE].pressed_visual = false


class _TouchButton extends Button:
	var texture_normal: Texture2D:
		set(value):
			if texture_normal != value:
				texture_normal = value
				queue_redraw()
	var texture_pressed: Texture2D
	var dir_vector: Vector2 = Vector2.ZERO:
		set(value):
			if dir_vector != value:
				dir_vector = value
				queue_redraw()
	var pressed_visual: bool = false:
		set(value):
			if pressed_visual != value:
				pressed_visual = value
				queue_redraw()

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		clip_contents = false
		var empty: StyleBoxEmpty = StyleBoxEmpty.new()
		for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
			add_theme_stylebox_override(state, empty)
		var transparent: Color = Color(0.0, 0.0, 0.0, 0.0)
		for color_name: String in [
			"font_color", "font_hover_color", "font_pressed_color",
			"font_focus_color", "font_disabled_color",
		]:
			add_theme_color_override(color_name, transparent)

	func _draw() -> void:
		var scale_factor: float = 0.93 if pressed_visual else 1.0
		var draw_size: Vector2 = size * scale_factor
		var rect: Rect2 = Rect2((size - draw_size) * 0.5, draw_size)
		if texture_normal != null:
			var center: Vector2 = rect.get_center()
			draw_circle(center + Vector2(0.0, 2.5), minf(draw_size.x, draw_size.y) * 0.45, Color(0.0, 0.0, 0.0, 0.25))
			var tex: Texture2D = texture_pressed if (pressed_visual and texture_pressed != null) else texture_normal
			var tex_size: Vector2 = tex.get_size()
			var fit_rect: Rect2 = rect
			if tex_size.x > 0.0 and tex_size.y > 0.0:
				var k: float = minf(rect.size.x / tex_size.x, rect.size.y / tex_size.y)
				var fitted: Vector2 = tex_size * k
				fit_rect = Rect2(center - fitted * 0.5, fitted)
			draw_texture_rect(tex, fit_rect, false)
			return

		if dir_vector != Vector2.ZERO:
			var pad_rect: Rect2 = rect.grow(-2.0)
			var radius: float = minf(pad_rect.size.x, pad_rect.size.y) * 0.26
			var bg: Color = Color(0.22, 0.24, 0.30, 0.78) if pressed_visual else Color(0.14, 0.16, 0.22, 0.62)
			var border: Color = Color("#fdcb00") if pressed_visual else Color(1.0, 1.0, 1.0, 0.85)
			var style: StyleBoxFlat = StyleBoxFlat.new()
			style.bg_color = bg
			style.border_color = border
			style.set_border_width_all(2)
			style.set_corner_radius_all(int(radius))
			style.shadow_color = Color(0.0, 0.0, 0.0, 0.28)
			style.shadow_size = 3
			style.shadow_offset = Vector2(0.0, 2.0)
			draw_style_box(style, pad_rect)

			var center: Vector2 = pad_rect.get_center()
			var tip_r: float = minf(pad_rect.size.x, pad_rect.size.y) * 0.24
			var perp: Vector2 = Vector2(-dir_vector.y, dir_vector.x)
			var pts: PackedVector2Array = PackedVector2Array([
				center + dir_vector * tip_r,
				center - dir_vector * (tip_r * 0.65) + perp * (tip_r * 0.82),
				center - dir_vector * (tip_r * 0.65) - perp * (tip_r * 0.82),
			])
			var arrow_col: Color = Color("#fdcb00") if pressed_visual else Color(1.0, 1.0, 1.0, 0.95)
			draw_colored_polygon(pts, arrow_col)

