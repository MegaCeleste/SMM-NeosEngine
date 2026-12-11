extends Node

const Action = PlayerInputFrame.Action

var _failures: int = 0


func _ready() -> void:
	GM.auto_tick = false
	G.derecha = float(GMCompatibility.vk_right)
	G.izquierda = float(GMCompatibility.vk_left)
	var first: PlayerBase = PlayerBase.new()
	var second: PlayerBase = PlayerBase.new()
	second.player_slot = 1
	var right: int = 1 << Action.RIGHT
	var left: int = 1 << Action.LEFT
	var jump: int = 1 << Action.JUMP
	GM.keyboard_key_press(int(G.derecha))
	GM.submit_slot_input(1, left | jump)
	GM._input_begin_step()
	_check(first.input_down(Action.RIGHT), "Slot zero follows the legacy keyboard")
	_check(not first.input_down(Action.LEFT), "Slot zero does not read slot one")
	_check(second.input_down(Action.LEFT) and second.input_pressed(Action.JUMP), "Independent slot actions")
	_check(not second.input_down(Action.RIGHT), "Slot one does not read slot zero")
	GM._input_begin_step()
	_check(second.input_down(Action.JUMP) and not second.input_pressed(Action.JUMP), "Held input is not a new edge")
	GM.submit_slot_input(1, left)
	GM._input_begin_step()
	_check(second.input_released(Action.JUMP), "Independent release edge")
	_check(first.input_down(Action.RIGHT), "Other slots retain their held state")
	GM.submit_slot_input(1, left | right)
	GM.submit_slot_input(1, left)
	GM._input_begin_step()
	_check(second.input_pressed(Action.RIGHT) and second.input_released(Action.RIGHT), "Both fast tap edges")
	_check(not second.input_down(Action.RIGHT), "Fast tap does not remain held")

	G.session.powerup = 2.0
	second.player_state.powerup = 3.0
	second.player_state.life_gen += 1
	_check(first.player_state.powerup == 2.0, "Legacy session is the primary player's state")
	_check(second.player_state.powerup == 3.0, "Secondary player state is isolated")
	_check(first.player_state.life_gen == 0, "Life generation is per player")
	first.player_state.keys = 4.0
	_check(G.keys == 4.0 and second.player_state.keys == 0.0, "Legacy accessors share only primary state")
	GM.set_ui_modal_blocked(true)
	_check(not first.input_down(Action.RIGHT) and not second.input_down(Action.LEFT), "Modal clears every slot")
	GM.set_ui_modal_blocked(false)
	GM._input_begin_step()
	_check(not second.input_down(Action.LEFT), "Cleared slot cannot retain stale input")
	first.free()
	second.free()
	print("Local player slot tests: %d failed" % _failures)
	await GM._quit_for_test(1 if _failures > 0 else 0)


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: ", label)
