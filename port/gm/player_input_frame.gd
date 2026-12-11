class_name PlayerInputFrame
extends RefCounted
## Tick-latched action bits for one independently controlled actor.

enum Action { LEFT, RIGHT, UP, DOWN, JUMP, SECONDARY_JUMP, RUN_GRAB, PAUSE }

const ACTION_MASK: int = (1 << 8) - 1

var seq: int = 0
var held: int = 0
var pressed: int = 0
var released: int = 0
var _pending: int = 0
var _pending_pressed: int = 0
var _pending_released: int = 0


func submit(mask: int) -> void:
	mask &= ACTION_MASK
	_pending_pressed |= mask & ~_pending
	_pending_released |= _pending & ~mask
	_pending = mask


func latch() -> void:
	seq += 1
	held = _pending
	pressed = _pending_pressed
	released = _pending_released
	_pending_pressed = 0
	_pending_released = 0


func clear() -> void:
	held = 0
	pressed = 0
	released = 0
	_pending = 0
	_pending_pressed = 0
	_pending_released = 0


func is_down(action: Action) -> bool:
	return (held & (1 << action)) != 0


func is_pressed(action: Action) -> bool:
	return (pressed & (1 << action)) != 0


func is_released(action: Action) -> bool:
	return (released & (1 << action)) != 0
