extends Node

const Action = PlayerInputFrame.Action

var _failures: int = 0


func _ready() -> void:
	GM.auto_tick = false
	G.session.reset_player_states()
	PlayerRegistry.reset_multiplayer_state()
	PlayerRegistry.multi_player_mode = true

	GM.room_goto(A.rm_template)
	GM.room_width = 1600.0
	GM.room_height = 432.0
	GM.tick()
	if not GM.instance_exists(A.obj_persistent):
		GM.instance_create(0.0, 0.0, A.obj_persistent)
	for start_inst: GMObject in GM.with_list(A.obj_mariostart):
		start_inst.instance_destroy()

	G.apariencia = Scr.SMB
	G.config.character = 0.0
	G.derecha = float(GMCompatibility.vk_right)
	G.izquierda = float(GMCompatibility.vk_left)
	G.arriba = float(GMCompatibility.vk_up)
	G.abajo = float(GMCompatibility.vk_down)
	G.saltar = float(GMCompatibility.vk_space)
	G.lanzar_agarrar = float(GMCompatibility.vk_shift)

	var lm: LevelManager = GM.instance_create(0.0, 0.0, A.obj_levelmanager) as LevelManager
	lm.editor = 0.0
	lm.alarm[2] = 300.0
	for gx: int in range(0, 320, 16):
		GM.instance_create(float(gx), 352.0, A.obj_ground2)
	var far_ground: GMObject = GM.instance_create(900.0, 352.0, A.obj_ground2)

	var p0: PlayerBase = PlayerRegistry.spawn_player(64.0, 320.0, 0, 0.0)
	var p1: PlayerBase = PlayerRegistry.spawn_player(128.0, 320.0, 1, 1.0)
	_step_ticks(10)

	# 1. Coexistence (Blocker 1)
	_check(PlayerRegistry.count() == 2, "Two players coexist without LevelManager destroying duplicates")
	_check(PlayerRegistry.by_slot(0) == p0 and PlayerRegistry.by_slot(1) == p1, "Slot lookup resolves distinct players")

	# 2. Independent Movement, Character Sprites, and P-Meter (Input + Blocker 8)
	var p0_start_x: float = p0.x
	var p1_start_x: float = p1.x
	GM.keyboard_key_press(int(G.derecha))
	GM.keyboard_key_press(int(G.lanzar_agarrar))
	GM.submit_slot_input(1, 1 << Action.LEFT)
	_step_ticks(20)
	GM.keyboard_key_release(int(G.derecha))
	GM.keyboard_key_release(int(G.lanzar_agarrar))
	GM.submit_slot_input(1, 0)
	_check(p0.x > p0_start_x + 10.0, "Slot 0 moved right on independent input")
	_check(p1.x < p1_start_x - 5.0, "Slot 1 moved left on independent input")
	_check(p0.sprite_index != p1.sprite_index, "Slot 0 (Mario) and Slot 1 (Luigi) resolve distinct character sprites")

	# 3. Isolated Power-Up Transform (Blocker 4)
	var p0_x_before_tf: float = p0.x
	var timer_before_tf: float = lm.alarm[2]
	G.session.push_active_player_slot(1)
	var tf: GMObject = GM.instance_create(0.0, 0.0, A.obj_mario_transform2)
	tf.set("c_powerup", 1.0)
	tf.set("sprite_powerup", A.spr_SMB_mushroom)
	G.session.pop_active_player_slot()

	GM.keyboard_key_press(int(G.derecha))
	_step_ticks(4)
	_check(p0.x > p0_x_before_tf, "Slot 0 keeps moving while Slot 1 transforms")
	_check(lm.alarm[2] < timer_before_tf, "World clock keeps ticking while Slot 1 transforms")
	_step_ticks(60)
	GM.keyboard_key_release(int(G.derecha))
	_check(p1.player_state.powerup == Scr.cs_big, "Slot 1 upgraded to Big")
	_check(p0.player_state.powerup == Scr.cs_small, "Slot 0 powerup remained Small")

	# 4. Isolated Star Invincibility (Blocker 5)
	G.session.push_active_player_slot(1)
	var star: GMObject = GM.instance_create(p1.x, p1.y, A.obj_invincibility)
	G.session.pop_active_player_slot()
	_step_ticks(2)
	_check(p1.has_star() and p1.invincible == -1.0, "Slot 1 owns star invincibility")
	_check(not p0.has_star() and p0.invincible == 0.0, "Slot 0 is unaffected by Slot 1 star")
	star.instance_destroy()
	p1.invincible = 0.0
	_step_ticks(2)

	# 5. Isolated Death & Respawn (Blocker 3)
	var p0_x_before_death: float = p0.x
	var prev_life_gen: int = p1.player_state.life_gen
	GM.keyboard_key_press(int(G.derecha))
	G.session.push_active_player_slot(1)
	GM.instance_create(p1.x, p1.y, A.obj_deadmario)
	p1.instance_destroy()
	G.session.pop_active_player_slot()
	_step_ticks(5)
	_check(p0.x > p0_x_before_death, "Slot 0 keeps moving during Slot 1 death")
	_check(G.session.state_for_slot(1).life_gen == prev_life_gen + 1, "Slot 1 life_gen incremented on death")
	_step_ticks(205)
	GM.keyboard_key_release(int(G.derecha))
	var respawned_p1: PlayerBase = PlayerRegistry.by_slot(1)
	_check(respawned_p1 != null and is_instance_valid(respawned_p1), "Slot 1 respawned independently without restarting room")
	_check(PlayerRegistry.by_slot(0) == p0, "Slot 0 instance survived Slot 1 death/respawn")

	# 6. Union Activation Regions (Blocker 2)
	if respawned_p1 != null:
		respawned_p1.x = 900.0
		respawned_p1.y = 320.0
	G.instance_deactivate = 1.0
	lm.loop_m = 0.0
	_step_ticks(3)
	_check(far_ground._active, "Far ground near Slot 1 stays active via union activation windows")
	G.instance_deactivate = 0.0
	GM.instance_activate_all()

	# 7. Isolated Door Warp (Blocker 7)
	if respawned_p1 != null:
		var door: GMObject = GM.instance_create(200.0, 336.0, A.obj_door)
		_step_ticks(2)
		var door_exit: GMObject = door.get("doorexit")
		door_exit.x = 264.0
		door_exit.y = 336.0
		respawned_p1.x = 208.0
		respawned_p1.y = 320.0
		respawned_p1.state = 0.0
		respawned_p1.hspeed = 0.0
		respawned_p1.vspeed = 0.0
		p0.x = 80.0
		p0.y = 320.0
		var p0_x_before_door: float = p0.x
		GM.keyboard_key_press(int(G.derecha))
		GM.submit_slot_input(1, 1 << Action.UP)
		_step_ticks(5)
		GM.submit_slot_input(1, 0)
		_check(p0.x > p0_x_before_door and is_instance_valid(p0), "Slot 0 keeps moving while Slot 1 enters door")
		_step_ticks(90)
		GM.keyboard_key_release(int(G.derecha))
		var post_door_p1: PlayerBase = PlayerRegistry.by_slot(1)
		_check(post_door_p1 != null and post_door_p1.x >= 250.0, "Slot 1 exited at door destination preserving player_slot == 1")

	PlayerRegistry.reset_multiplayer_state()
	G.session.reset_player_states()
	print("M0 multiplayer prereq tests: %d failed" % _failures)
	await GM._quit_for_test(1 if _failures > 0 else 0)


func _step_ticks(count: int) -> void:
	for _i: int in count:
		GM.tick()


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: ", label)
