class_name InputRouter
extends RefCounted
## Latches legacy keyboard, pointer and controller input at the tick boundary.

const GP_FACE1: int = 32769
const GP_FACE2: int = 32770
const GP_FACE3: int = 32771
const GP_FACE4: int = 32772
const GP_SHOULDERL: int = 32773
const GP_SHOULDERR: int = 32774
const GP_SHOULDERLB: int = 32775
const GP_SHOULDERRB: int = 32776
const GP_SELECT: int = 32777
const GP_START: int = 32778
const GP_STICKL: int = 32779
const GP_STICKR: int = 32780
const GP_PADU: int = 32781
const GP_PADD: int = 32782
const GP_PADL: int = 32783
const GP_PADR: int = 32784
const GP_AXISLH: int = 32785
const GP_AXISLV: int = 32786
const GP_AXISRH: int = 32787
const GP_AXISRV: int = 32788

const SLOT_COUNT: int = 4

var slot_frames: Array[PlayerInputFrame] = [
	PlayerInputFrame.new(), PlayerInputFrame.new(), PlayerInputFrame.new(), PlayerInputFrame.new(),
]

var keyboard_lastkey: int = 0
var keyboard_key: int = 0
var keyboard_string: String = ""
## Optional logical viewport position, used by tests.
var mouse_override: Variant = null
var _blocked: bool = false
var _physical_keys: PackedByteArray = PackedByteArray()
var _virtual_counts: PackedInt32Array = PackedInt32Array()
var _virtual_sources: Dictionary[int, int] = {}
var _unhandled_releases: Dictionary[int, InputEvent] = {}
var _key_down: PackedByteArray = PackedByteArray()
var _key_pressed: PackedByteArray = PackedByteArray()
var _key_released: PackedByteArray = PackedByteArray()
var _key_pend_press: PackedByteArray = PackedByteArray()
var _key_pend_release: PackedByteArray = PackedByteArray()
var _any_pressed: bool = false
var _any_released: bool = false
var _mb_down: PackedByteArray = PackedByteArray([0, 0, 0, 0])
var _mb_pressed: PackedByteArray = PackedByteArray([0, 0, 0, 0])
var _mb_released: PackedByteArray = PackedByteArray([0, 0, 0, 0])
var _mb_pend_press: PackedByteArray = PackedByteArray([0, 0, 0, 0])
var _mb_pend_release: PackedByteArray = PackedByteArray([0, 0, 0, 0])
var _wheel_up: bool = false
var _wheel_down: bool = false
var _wheel_pend_up: bool = false
var _wheel_pend_down: bool = false
var _pad_down: Dictionary = {}
var _pad_prev: Dictionary = {}
var _joy_buttons: Dictionary[Vector2i, bool] = {}
var _joy_axes: Dictionary[Vector2i, float] = {}
var _viewport: Viewport = null
var _output_to_view: Callable
var _next_vkey: int = 1
var _external_slots: Dictionary[int, bool] = {}


func initialize(viewport: Viewport, output_to_view: Callable) -> void:
	_viewport = viewport
	_output_to_view = output_to_view
	_physical_keys.resize(256)
	_virtual_counts.resize(256)
	_key_down.resize(256)
	_key_pressed.resize(256)
	_key_released.resize(256)
	_key_pend_press.resize(256)
	_key_pend_release.resize(256)


func view_pointer() -> Vector2:
	if mouse_override != null:
		return mouse_override
	return _output_to_view.call(_viewport.get_mouse_position())


## Translate a Godot keycode to a legacy virtual keycode.
static func legacy_keycode(ev: InputEventKey) -> int:
	var k: int = ev.keycode
	if k >= KEY_A and k <= KEY_Z:
		return k
	if k >= KEY_0 and k <= KEY_9:
		return k
	if k >= KEY_F1 and k <= KEY_F12:
		return GMCompatibility.vk_f1 + (k - KEY_F1)
	if k >= KEY_KP_0 and k <= KEY_KP_9:
		return GMCompatibility.vk_numpad0 + (k - KEY_KP_0)
	match k:
		KEY_SPACE: return GMCompatibility.vk_space
		KEY_ENTER, KEY_KP_ENTER: return GMCompatibility.vk_enter
		KEY_ESCAPE: return GMCompatibility.vk_escape
		KEY_BACKSPACE: return GMCompatibility.vk_backspace
		KEY_TAB: return GMCompatibility.vk_tab
		KEY_SHIFT: return GMCompatibility.vk_shift
		KEY_CTRL: return GMCompatibility.vk_control
		KEY_ALT: return GMCompatibility.vk_alt
		KEY_PAUSE: return GMCompatibility.vk_pause
		KEY_LEFT: return GMCompatibility.vk_left
		KEY_UP: return GMCompatibility.vk_up
		KEY_RIGHT: return GMCompatibility.vk_right
		KEY_DOWN: return GMCompatibility.vk_down
		KEY_PAGEUP: return GMCompatibility.vk_pageup
		KEY_PAGEDOWN: return GMCompatibility.vk_pagedown
		KEY_END: return GMCompatibility.vk_end
		KEY_HOME: return GMCompatibility.vk_home
		KEY_INSERT: return GMCompatibility.vk_insert
		KEY_DELETE: return GMCompatibility.vk_delete
		KEY_PRINT: return GMCompatibility.vk_printscreen
		KEY_KP_MULTIPLY: return GMCompatibility.vk_multiply
		KEY_KP_ADD: return GMCompatibility.vk_add
		KEY_KP_SUBTRACT: return GMCompatibility.vk_subtract
		KEY_KP_PERIOD: return GMCompatibility.vk_decimal
		KEY_KP_DIVIDE: return GMCompatibility.vk_divide
		KEY_SEMICOLON: return 186
		KEY_EQUAL: return 187
		KEY_COMMA: return 188
		KEY_MINUS: return 189
		KEY_PERIOD: return 190
		KEY_SLASH: return 191
		KEY_QUOTELEFT: return 192
		KEY_BRACKETLEFT: return 219
		KEY_BACKSLASH: return 220
		KEY_BRACKETRIGHT: return 221
		KEY_APOSTROPHE: return 222
	return 0


func handle_event(event: InputEvent) -> void:
	_unhandled_releases.erase(event.get_instance_id())
	if _blocked:
		return
	if event is InputEventKey:
		var ek: InputEventKey = event
		if ek.echo:
			if ek.pressed and ek.unicode >= 32:
				keyboard_string += String.chr(ek.unicode)
			return
		if ek.pressed and ek.keycode == KEY_ENTER and ek.alt_pressed:
			window_set_fullscreen(not window_get_fullscreen())
			return
		var vk: int = legacy_keycode(ek)
		if vk > 0:
			_update_physical_key(vk, ek.pressed)
		if ek.pressed:
			if ek.keycode == KEY_BACKSPACE:
				keyboard_string = keyboard_string.substr(0, maxi(keyboard_string.length() - 1, 0))
			elif ek.unicode >= 32:
				keyboard_string += String.chr(ek.unicode)
	elif event is InputEventMouseButton:
		var em: InputEventMouseButton = event
		var b: int = _mouse_button(em.button_index)
		if em.pressed:
			if em.button_index == MOUSE_BUTTON_WHEEL_UP:
				_wheel_pend_up = true
			elif em.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_wheel_pend_down = true
		if b > 0:
			if em.pressed:
				_mb_pend_press[b] = 1
			elif _mb_down[b] != 0 or _mb_pend_press[b] != 0:
				_mb_pend_release[b] = 1
	elif event is InputEventJoypadButton:
		_joy_buttons[Vector2i(event.device, event.button_index)] = event.pressed
	elif event is InputEventJoypadMotion:
		_joy_axes[Vector2i(event.device, event.axis)] = event.axis_value


static func _mouse_button(button: int) -> int:
	match button:
		MOUSE_BUTTON_LEFT: return GMCompatibility.mb_left
		MOUSE_BUTTON_RIGHT: return GMCompatibility.mb_right
		MOUSE_BUTTON_MIDDLE: return GMCompatibility.mb_middle
	return 0


func is_ui_modal_blocked() -> bool:
	return _blocked


func set_ui_modal_blocked(blocked: bool) -> void:
	if _blocked == blocked:
		return
	_blocked = blocked
	if blocked:
		clear_held_input(true)


func clear_held_input(preserve_external: bool = false) -> void:
	for slot: int in slot_frames.size():
		if not preserve_external or not _external_slots.has(slot):
			slot_frames[slot].clear()
	_physical_keys.fill(0)
	_virtual_counts.fill(0)
	_virtual_sources.clear()
	_unhandled_releases.clear()
	_key_down.fill(0)
	_key_pressed.fill(0)
	_key_released.fill(0)
	_key_pend_press.fill(0)
	_key_pend_release.fill(0)
	_mb_down.fill(0)
	_mb_pressed.fill(0)
	_mb_released.fill(0)
	_mb_pend_press.fill(0)
	_mb_pend_release.fill(0)
	_any_pressed = false
	_any_released = false
	_wheel_up = false
	_wheel_down = false
	_wheel_pend_up = false
	_wheel_pend_down = false
	keyboard_key = 0
	_pad_down.clear()
	_pad_prev.clear()
	_joy_buttons.clear()
	_joy_axes.clear()


func set_virtual_key_state(source: int, key: int, pressed: bool) -> void:
	if _blocked:
		return
	var previous: int = _virtual_sources.get(source, 0)
	var next: int = key if pressed and key > 0 and key < 256 else 0
	if previous == next:
		return
	if previous != 0:
		_virtual_sources.erase(source)
		_virtual_counts[previous] -= 1
		if _virtual_counts[previous] == 0 and _physical_keys[previous] == 0:
			_key_pend_release[previous] = 1
	if next != 0:
		if _virtual_counts[next] == 0 and _physical_keys[next] == 0:
			_key_pend_press[next] = 1
		_virtual_sources[source] = next
		_virtual_counts[next] += 1


func _update_physical_key(key: int, pressed: bool) -> void:
	var was_pressed: bool = _physical_keys[key] != 0
	_physical_keys[key] = int(pressed)
	if _virtual_counts[key] == 0 and was_pressed != pressed:
		if pressed:
			_key_pend_press[key] = 1
		else:
			_key_pend_release[key] = 1


## A GUI-consumed release can clear held state without dispatching a legacy release event.
func observe_release(event: InputEvent) -> void:
	if (event is InputEventKey or event is InputEventMouseButton) and event.is_released():
		var id: int = event.get_instance_id()
		_unhandled_releases[id] = event
		_finish_release.call_deferred(id)


func _finish_release(id: int) -> void:
	var release: InputEvent = _unhandled_releases.get(id)
	_unhandled_releases.erase(id)
	if release is InputEventKey:
		var key: int = legacy_keycode(release)
		if key > 0:
			_physical_keys[key] = 0
			if _virtual_counts[key] == 0:
				_key_down[key] = 0
				_key_pend_press[key] = 0
	elif release is InputEventMouseButton:
		var button: int = _mouse_button(release.button_index)
		if button != 0:
			_mb_down[button] = 0
			_mb_pend_press[button] = 0


## Input edges remain stable throughout the tick.
func begin_step() -> void:
	for frame: PlayerInputFrame in slot_frames:
		frame.latch()
	_any_pressed = false
	_any_released = false
	for vk: int in 256:
		var pr: int = _key_pend_press[vk]
		var rl: int = _key_pend_release[vk]
		_key_pressed[vk] = pr
		_key_released[vk] = rl
		if pr != 0:
			_key_down[vk] = 1
			_any_pressed = true
			keyboard_lastkey = vk
			keyboard_key = vk
		if rl != 0:
			# A press and release in one tick still report both edges.
			_key_down[vk] = int(_virtual_counts[vk] > 0)
			_any_released = true
		_key_pend_press[vk] = 0
		_key_pend_release[vk] = 0
	for b: int in range(1, 4):
		_mb_pressed[b] = _mb_pend_press[b]
		_mb_released[b] = _mb_pend_release[b]
		if _mb_pend_press[b] != 0:
			_mb_down[b] = 1
		if _mb_pend_release[b] != 0:
			_mb_down[b] = 0
		_mb_pend_press[b] = 0
		_mb_pend_release[b] = 0
	_wheel_up = _wheel_pend_up
	_wheel_down = _wheel_pend_down
	_wheel_pend_up = false
	_wheel_pend_down = false
	_pad_prev = _pad_down
	_pad_down = {}


func keyboard_check(vk: int) -> bool:
	if _blocked:
		return false
	if vk == GMCompatibility.vk_anykey:
		return _key_down.has(1)
	if vk == GMCompatibility.vk_nokey:
		return not _key_down.has(1)
	if vk == GMCompatibility.vk_shift:
		return (
			_key_down[GMCompatibility.vk_shift] != 0
			or _key_down[GMCompatibility.vk_lshift] != 0
			or _key_down[GMCompatibility.vk_rshift] != 0
		)
	return vk > 0 and vk < 256 and _key_down[vk] != 0


func keyboard_check_pressed(vk: int) -> bool:
	if _blocked:
		return false
	if vk == GMCompatibility.vk_anykey:
		return _any_pressed
	if vk == GMCompatibility.vk_nokey:
		return not _any_pressed
	return vk > 0 and vk < 256 and _key_pressed[vk] != 0


func keyboard_check_released(vk: int) -> bool:
	if _blocked:
		return false
	if vk == GMCompatibility.vk_anykey:
		return _any_released
	if vk == GMCompatibility.vk_nokey:
		return not _any_released
	return vk > 0 and vk < 256 and _key_released[vk] != 0


## Update held state immediately and latch the edge at the next tick.
func keyboard_key_press(vk: int) -> void:
	if not _blocked and vk > 0 and vk < 256:
		if _key_down[vk] == 0:
			_key_pend_press[vk] = 1
		_key_down[vk] = 1


func keyboard_key_release(vk: int) -> void:
	if vk > 0 and vk < 256:
		if _key_down[vk] != 0:
			_key_pend_release[vk] = 1
		_key_down[vk] = 0


func keyboard_clear(vk: int) -> void:
	if vk > 0 and vk < 256:
		_key_down[vk] = 0
		_key_pressed[vk] = 0
		_key_released[vk] = 0


func mouse_check_button(b: int) -> bool:
	if _blocked:
		return false
	if b == GMCompatibility.mb_any:
		return _mb_down[1] != 0 or _mb_down[2] != 0 or _mb_down[3] != 0
	if b == GMCompatibility.mb_none:
		return _mb_down[1] == 0 and _mb_down[2] == 0 and _mb_down[3] == 0
	return _mb_down[b] != 0


func mouse_check_button_pressed(b: int) -> bool:
	if _blocked:
		return false
	if b == GMCompatibility.mb_any:
		return _mb_pressed[1] != 0 or _mb_pressed[2] != 0 or _mb_pressed[3] != 0
	if b == GMCompatibility.mb_none:
		return _mb_pressed[1] == 0 and _mb_pressed[2] == 0 and _mb_pressed[3] == 0
	return _mb_pressed[b] != 0


func mouse_check_button_released(b: int) -> bool:
	if _blocked:
		return false
	if b == GMCompatibility.mb_any:
		return _mb_released[1] != 0 or _mb_released[2] != 0 or _mb_released[3] != 0
	if b == GMCompatibility.mb_none:
		return _mb_released[1] == 0 and _mb_released[2] == 0 and _mb_released[3] == 0
	return _mb_released[b] != 0


func mouse_wheel_up() -> bool:
	return _wheel_up


func mouse_wheel_down() -> bool:
	return _wheel_down


func _joy_button(gp: int) -> int:
	match gp:
		GP_FACE1: return JOY_BUTTON_A
		GP_FACE2: return JOY_BUTTON_B
		GP_FACE3: return JOY_BUTTON_X
		GP_FACE4: return JOY_BUTTON_Y
		GP_SHOULDERL: return JOY_BUTTON_LEFT_SHOULDER
		GP_SHOULDERR: return JOY_BUTTON_RIGHT_SHOULDER
		GP_SELECT: return JOY_BUTTON_BACK
		GP_START: return JOY_BUTTON_START
		GP_STICKL: return JOY_BUTTON_LEFT_STICK
		GP_STICKR: return JOY_BUTTON_RIGHT_STICK
		GP_PADU: return JOY_BUTTON_DPAD_UP
		GP_PADD: return JOY_BUTTON_DPAD_DOWN
		GP_PADL: return JOY_BUTTON_DPAD_LEFT
		GP_PADR: return JOY_BUTTON_DPAD_RIGHT
	return -1


func _pad_state(device: int, gp: int) -> bool:
	if _blocked:
		return false
	var key: int = device * 100000 + gp
	if _pad_down.has(key):
		return _pad_down[key]
	var v: bool = false
	if gp == GP_SHOULDERLB:
		v = _joy_axes.get(Vector2i(device, JOY_AXIS_TRIGGER_LEFT), 0.0) > 0.5
	elif gp == GP_SHOULDERRB:
		v = _joy_axes.get(Vector2i(device, JOY_AXIS_TRIGGER_RIGHT), 0.0) > 0.5
	else:
		var jb: int = _joy_button(gp)
		v = jb >= 0 and _joy_buttons.get(Vector2i(device, jb), false)
	_pad_down[key] = v
	return v


func gamepad_is_connected(device: int) -> bool:
	return Input.get_connected_joypads().has(device)


func gamepad_button_check(device: int, gp: int) -> bool:
	return _pad_state(device, gp)


func gamepad_button_check_pressed(device: int, gp: int) -> bool:
	return _pad_state(device, gp) and not bool(_pad_prev.get(device * 100000 + gp, false))


func gamepad_button_check_released(device: int, gp: int) -> bool:
	return not _pad_state(device, gp) and bool(_pad_prev.get(device * 100000 + gp, false))


func gamepad_axis_value(device: int, axis: int) -> float:
	if _blocked:
		return 0.0
	match axis:
		GP_AXISLH: return _joy_axes.get(Vector2i(device, JOY_AXIS_LEFT_X), 0.0)
		GP_AXISLV: return _joy_axes.get(Vector2i(device, JOY_AXIS_LEFT_Y), 0.0)
		GP_AXISRH: return _joy_axes.get(Vector2i(device, JOY_AXIS_RIGHT_X), 0.0)
		GP_AXISRV: return _joy_axes.get(Vector2i(device, JOY_AXIS_RIGHT_Y), 0.0)
	return 0.0


func window_set_fullscreen(full: Variant) -> void:
	var fullscreen: bool = OS.has_feature("android") or bool(full)
	var mode: DisplayServer.WindowMode = (
		DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	)
	DisplayServer.window_set_mode(mode)


func window_get_fullscreen() -> bool:
	return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN


func virtual_key_add(_px: float, _py: float, _w: float, _h: float, _key: float) -> int:
	_next_vkey += 1
	return _next_vkey - 1


func virtual_key_delete(_id: Variant) -> void:
	pass


func dispose() -> void:
	_viewport = null
	_output_to_view = Callable()


## Slot zero continues to use the legacy key bridge; other slots accept action bits.
func submit_slot_input(slot: int, mask: int) -> void:
	if not _blocked and slot > 0 and slot < SLOT_COUNT and not _external_slots.has(slot):
		slot_frames[slot].submit(mask)


func slot_input_down(slot: int, action: PlayerInputFrame.Action, legacy_key: int) -> bool:
	if _external_slots.has(slot):
		return slot_frames[slot].is_down(action)
	if slot == 0:
		return keyboard_check(legacy_key)
	return not _blocked and slot > 0 and slot < SLOT_COUNT and slot_frames[slot].is_down(action)


func slot_input_pressed(slot: int, action: PlayerInputFrame.Action, legacy_key: int) -> bool:
	if _external_slots.has(slot):
		return slot_frames[slot].is_pressed(action)
	if slot == 0:
		return keyboard_check_pressed(legacy_key)
	return not _blocked and slot > 0 and slot < SLOT_COUNT and slot_frames[slot].is_pressed(action)


func slot_input_released(slot: int, action: PlayerInputFrame.Action, legacy_key: int) -> bool:
	if _external_slots.has(slot):
		return slot_frames[slot].is_released(action)
	if slot == 0:
		return keyboard_check_released(legacy_key)
	return not _blocked and slot > 0 and slot < SLOT_COUNT and slot_frames[slot].is_released(action)

## External sources own their slot independently of the local input modal.
func set_external_slot(slot: int, enabled: bool) -> void:
	if slot < 0 or slot >= SLOT_COUNT:
		return
	slot_frames[slot].clear()
	if enabled:
		_external_slots[slot] = true
	else:
		_external_slots.erase(slot)


func submit_external_slot(slot: int, mask: int) -> void:
	if _external_slots.has(slot):
		slot_frames[slot].submit(mask)
