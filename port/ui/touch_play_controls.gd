class_name TouchPlayControls
extends Control
## Each touch index owns one virtual key until that finger lifts or leaves the controls.

signal pause_requested

const LABELS: Array[String] = ["◀", "▶", "▲", "▼", "Run", "Jump", "Spin", "Ⅱ"]
const PAUSE: int = 7
const BUTTON_SIZE: float = 62.0
const BUTTON_GAP: float = 6.0
const SOURCE_BASE: int = 1000

var _buttons: Array[Button] = []
var _contacts: Dictionary[int, int] = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for index: int in LABELS.size():
		var button: Button = Button.new()
		button.text = LABELS[index]
		button.focus_mode = Control.FOCUS_NONE
		button.modulate.a = 0.8
		button.gui_input.connect(_press.bind(index))
		add_child(button)
		_buttons.append(button)
	resized.connect(_layout)
	visibility_changed.connect(_clear_when_hidden)
	_layout()


func _layout() -> void:
	var cell: float = BUTTON_SIZE + BUTTON_GAP
	var floor_y: float = size.y - BUTTON_SIZE - 8.0
	var right: float = size.x - BUTTON_SIZE - 8.0
	var positions: Array[Vector2] = [
		Vector2(8.0, floor_y - cell), Vector2(8.0 + 2 * cell, floor_y - cell),
		Vector2(8.0 + cell, floor_y - 2 * cell), Vector2(8.0 + cell, floor_y),
		Vector2(right - cell, floor_y), Vector2(right, floor_y - cell),
		Vector2(right, floor_y), Vector2(right, 8.0),
	]
	for index: int in _buttons.size():
		_buttons[index].size = Vector2.ONE * BUTTON_SIZE
		_buttons[index].position = positions[index]


func _press(event: InputEvent, action: int) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_buttons[action].accept_event()
		if action == PAUSE:
			pause_requested.emit()
		else:
			_contacts[event.index] = action
			GM.set_virtual_key_state(SOURCE_BASE + event.index, _key(action), true)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not event.pressed and _contacts.has(event.index):
		_release(event.index)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and _contacts.has(event.index):
		var next_action: int = _hit_button(event.position)
		var previous: int = _contacts[event.index]
		if previous != next_action:
			_contacts[event.index] = next_action
			GM.set_virtual_key_state(SOURCE_BASE + event.index, _key(next_action), next_action >= 0)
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


func _clear_when_hidden() -> void:
	if not is_visible_in_tree():
		for finger: int in _contacts.keys():
			_release(finger)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		for finger: int in _contacts.keys():
			_release(finger)
