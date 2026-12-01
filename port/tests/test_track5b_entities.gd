extends "res://tests/test_main.gd"


func _ready() -> void:
	GM.auto_tick = false
	_setup()
	for scenario: String in [
		"beachkoopa_shell", "spike_ball_target", "claw_release", "style_visuals",
		"shell_freeze", "inverted_burner_sound", "camera_margins", "pressed_switch_ownership", "floruga_body",
		"fireflower_fallback", "cannon_muzzle", "carried_yoshi_item", "pause_cheep_cheeps", "icicle_respawn",
		"gimmick_targets", "goal_bonus_palette", "launcher_tracking", "claw_and_cloud", "rightward_gate",
		"launcher_camera", "player_trail", "background_slot_depths",
	]:
		_cur = scenario
		GM._reset_for_test()
		G.apariencia = Scr.SMW
		G.bg_level = "ground"
		G.modo_noche = 0.0
		call("_test_" + scenario)
	print("Track 5B entity tests: %d checks, %d failed" % [_checks, _fails])
	await GM._quit_for_test(1 if _fails else 0)


func _test_beachkoopa_shell() -> void:
	for object_id: int in [A.obj_beachkoopa_b, A.obj_beachkoopa_red, A.obj_beachkoopa_red_b]:
		var koopa: GMObject = GM.instance_create(100.0, 100.0, object_id)
		var shell: GMObject = GM.instance_create(70.0, 100.0, A.obj_shell)
		koopa.mask_index = rs.index
		shell.mask_index = rs.index
		shell.x += koopa.bbox_left - 1.0 - shell.bbox_right
		koopa.ready_v = 1.0
		koopa.hspeed = 1.0
		koopa.event_user(3)
		eq(koopa.hspeed, 1.0, "A shell on the left does not turn a right-moving Koopa")
		koopa.hspeed = -1.0
		koopa.event_user(3)
		eq(koopa.hspeed, 1.0, "A left-moving Koopa bounces off the shell on its left")
		GM.instance_destroy(koopa)
		GM.instance_destroy(shell)


func _test_spike_ball_target() -> void:
	var ball: GMObject = GM.instance_create(100.0, 100.0, A.obj_spike_ball_b)
	ball.mask_index = rs.index
	ball.hspeed = 1.0
	ball.ready_v = 1.0
	var right: GMObject = GM.instance_create(120.0, 100.0, A.obj_blockparent)
	var left: GMObject = GM.instance_create(80.0, 100.0, A.obj_blockparent)
	var solid: GMObject = GM.instance_create(120.0, 100.0, A.obj_solid)
	for block: GMObject in [right, left, solid]:
		block.mask_index = rs.index
	right.x += ball.bbox_right + 1.0 - right.bbox_left
	left.x += ball.bbox_left - 1.0 - left.bbox_right
	solid.x = right.x
	ball.event_user(3)
	eq(right.ready_v, 1.0, "A right-moving spike ball bumps the block ahead")
	eq(left.ready_v, 0.0, "A right-moving spike ball leaves the block behind it alone")


func _test_claw_release() -> void:
	G.powerup = Scr.cs_small
	G.saltar = GM.vk_space
	G.saltar_spin = GM.vk_shift
	GM.keyboard_key_press(GM.vk_space)
	GM.tick()
	var player: PlayerBase = GM.instance_create(100.0, 100.0, A.obj_mario) as PlayerBase
	var claw: GMObject = GM.instance_create(100.0, 90.0, A.obj_claw)
	for speed: float in [-3.0, 3.0]:
		claw.hold = 2.0
		claw.knopen_xspeed[int(claw.segmenten)] = speed
		claw.call("_step_end")
		eq(player.hspeed, speed, "The claw transfers its horizontal swing speed")
		eq(player.vspeed, -4.6, "Fast swings launch equally high in either direction")
	GM.keyboard_key_release(GM.vk_space)


func _test_style_visuals() -> void:
	G.apariencia = Scr.NSMBU
	G.bg_level = "mountain"
	G.modo_noche = 1.0
	var castle: GMObject = GM.instance_create(100.0, 100.0, A.obj_SMB_castle_front)
	eq(castle.image_index, 8.0, "The castle front uses the mountain-night frame")
	var door: GMObject = GM.instance_create(100.0, 100.0, A.obj_door_switch_exit)
	door.image_index = 2.0
	door.call("_create")
	eq(door.image_index, 0.0, "A switch exit starts at the first frame")
	G.bg_level = "beach"
	G.modo_noche = 0.0
	var water: GMObject = GM.instance_create(80.0, 90.0, A.obj_lava_water)
	water.vspeed = 1.0
	var thwomp: GMObject = GM.instance_create(80.0, 90.0, A.obj_thwomp)
	thwomp.salpicadura = 1.0
	thwomp.call("_alarm_1")
	var splashes: Array = GM.with_list(A.obj_smoke)
	eq(splashes.size(), 2, "Thwomp creates both halves of the splash")
	for splash: GMObject in splashes:
		eq(splash.sprite_index, A.spr_NSMBU_splash_agua, "Thwomp uses its theme's water splash sprite")


func _test_launcher_camera() -> void:
	var camera: int = GM.view_get_camera(0)
	GM.instance_create(0.0, 0.0, A.obj_levelmanager)
	var room_height: float = GM.room_height
	GM.room_height = 500.0
	GM.camera_set_view_pos(camera, 1000.0, 20.0)
	var launcher: GMObject = GM.instance_create(1020.0, 300.0, A.obj_bullebill_base)
	var platform: GMObject = GM.instance_create(1020.0, 300.0, A.obj_onoffplatform)
	launcher.mask_index = rs.index
	platform.mask_index = rs.index
	platform.image_index = 1.0
	var previous: GMObject = GM.other
	GM.other = launcher
	launcher.call("_step")
	ok(GM.instance_exists(launcher), "Red switching does not crush an offscreen launcher")
	launcher.y = 160.0
	platform.y = launcher.y
	launcher.call("_step")
	ok(not GM.instance_exists(launcher), "Red switching crushes an onscreen launcher")
	GM.other = previous
	GM.room_height = room_height


func _test_player_trail() -> void:
	var level_manager: LevelManager = GM.instance_create(0.0, 0.0, A.obj_levelmanager) as LevelManager
	level_manager.editor = 0.0
	var editor: GMObject = GM.instance_create(0.0, 0.0, A.obj_editormanager)
	G.powerup = Scr.cs_small
	var player: PlayerBase = GM.instance_create(100.0, 100.0, A.obj_mario) as PlayerBase
	player.hspeed = 0.0
	player.vspeed = 0.0
	var boot: GMObject = GM.instance_create(100.0, 100.0, A.obj_kuribo_drybones)
	boot.offset = 7.0
	var clown: GMObject = GM.instance_create(100.0, 100.0, A.obj_clown)
	clown.inmario = 1.0
	clown.hspeed = -1.0
	editor.call("_alarm_1")
	var trail: GMObject = GM.instance_find(A.obj_player_trail, 0)
	ok(trail != null, "Left-moving clown momentum records a player trail")
	if trail != null:
		eq(trail.y_draw, trail.y + 9.0, "A Dry Bones trail uses the Dry Bones boot offset")


func _test_background_slot_depths() -> void:
	var first: int = GM.layer_create(100.0, "Compatibility_Background_0")
	var second: int = GM.layer_create(100.0, "Compatibility_Background_1")
	var actor: GMObject = _mk(o_base, 0.0, 0.0, "depth")
	Scr.__background_set_element(actor, -1.0, true, false, 0.0, 0.0, 0.0, false, false,
		1.0, 1.0, false, 0.0, 0.0, GM.c_black, 1.0)
	eq(GM.layer_get_depth(first) - GM.layer_get_depth(second), 100.0,
		"Background layers retain a distinct depth for each slot")


func _test_shell_freeze() -> void:
	var shell: GMObject = GM.instance_create(40.0, 48.0, A.obj_shell)
	shell.sprite_index = A.spr_shell
	shell.visible = false
	var snowball: GMObject = GM.instance_create(40.0, 48.0, A.obj_snowball)
	snowball.call("_collision_obj_shell", shell)
	eq(GM.instance_number(A.obj_enemyfrozen), 0, "An invisible shell leaves no frozen actor")
	ok(GM.instance_exists(shell) and GM.instance_exists(snowball), "A rejected freeze leaves both actors intact")
	shell.visible = true
	snowball.call("_collision_obj_shell", shell)
	var frozen: GMObject = GM.instance_find(A.obj_enemyfrozen, 0)
	ok(frozen != null and frozen.enemy == A.obj_shell, "A visible shell becomes the frozen actor's occupant")
	ok(not GM.instance_exists(shell) and not GM.instance_exists(snowball), "A successful freeze consumes both actors")


func _test_inverted_burner_sound() -> void:
	var saved_style: float = G.apariencia
	G.apariencia = Scr.SMW
	var burner: GMObject = GM.instance_create(40.0, 48.0, A.obj_soplete_invert)
	var controller: GMObject = GM.instance_find(A.obj_soplete_invert_global, 0)
	var sound: int = Scr.scr_snd_soplete(burner)
	controller.call("_alarm_0")
	ok(GM.audio_is_playing(sound), "A visible inverted burner plays ignition audio on its own")
	GM.audio_stop_sound(sound)
	burner.x = 10000.0
	controller.call("_alarm_0")
	ok(not GM.audio_is_playing(sound), "Offscreen inverted burners stay silent")
	G.apariencia = saved_style


func _test_pressed_switch_ownership() -> void:
	var light: GMObject = GM.instance_create(12.0, 20.0, A.obj_lighting)
	var switch: GMObject = GM.instance_create(72.0, 80.0, A.obj_pswitch_press)
	var platform: GMObject = switch.mytop
	switch.x = 84.0
	switch.call("_step")
	eq(platform.x, switch.x, "The pressed switch moves its own platform")
	switch.call("_alarm_0")
	ok(not GM.instance_exists(platform), "The pressed switch removes its own platform")
	switch.call("_step")
	eq(Vector2(light.x, light.y), Vector2(12.0, 20.0), "A released platform reference cannot move room lights")


func _test_floruga_body() -> void:
	var saved_style: float = G.apariencia
	G.apariencia = Scr.SMW
	var dummy: GMObject = GM.instance_create(0.0, 0.0, A.obj_big_pplant)
	dummy.direct = 1.0
	var head: GMObject = GM.instance_create(32.0, 32.0, A.obj_floruga)
	head.state = 2.0
	head.gravity = 0.0
	var segments: Array = GM.with_list(A.obj_floruga_body)
	eq(segments.size(), 4, "Floruga creates four linked segments")
	for segment: GMObject in segments:
		segment.direct = 1.0
	head.call("_alarm_10")
	eq(head.sprite_index, A.spr_floruga_angry_head, "Restarting the angry Floruga preserves the head sprite")
	for segment: GMObject in segments:
		eq(segment.sprite_index, A.spr_floruga_angry_body, "The angry sprite is applied to each body segment")
		eq(segment.direct, -1.0, "Each segment receives the restart direction")
	eq(dummy.direct, 1.0, "The unused slot cannot target an unrelated actor with object index zero")
	G.apariencia = saved_style


func _test_fireflower_fallback() -> void:
	var saved_style: float = G.apariencia
	G.apariencia = Scr.SMB2
	var flower: GMObject = GM.instance_create(40.0, 48.0, A.obj_fireflower)
	eq(flower.sprite_index, A.spr_SMB_fireflower, "The missing SMB2 fire flower uses a valid classic sprite")
	eq(flower.image_speed, 0.0, "The fallback preserves the static animation")
	G.apariencia = saved_style


func _test_icicle_respawn() -> void:
	for object_id: int in [A.obj_icicle, A.obj_icicle2, A.obj_mini_icicle2]:
		var old: GMObject = GM.instance_create(72.0, 48.0, object_id)
		old.y += 200.0
		old.call("_alarm_1")
		var replacement: GMObject = GM.instance_find(object_id, 0)
		ok(replacement != null and replacement != old, "Icicle respawn preserves object type %d" % object_id)
		if replacement != null:
			eq(replacement.y, 48.0, "The icicle respawns at its original anchor")
			GM.instance_destroy(replacement)


func _test_gimmick_targets() -> void:
	var struck: GMObject = GM.instance_create(40.0, 48.0, A.obj_thwomp_b)
	var distant: GMObject = GM.instance_create(200.0, 48.0, A.obj_thwomp_b)
	var skewer: GMObject = GM.instance_create(40.0, 48.0, A.obj_skewertrunk)
	skewer.call("_collision_obj_thwomp_b", struck)
	ok(not GM.instance_exists(struck) and GM.instance_exists(distant), "A skewer kills only the struck Thwomp")
	GM.instance_destroy(distant)
	var axe: GMObject = GM.instance_create(240.0, 48.0, A.obj_axe_smw)
	var shell: GMObject = GM.instance_create(272.0, 48.0, A.obj_bowserjr_shell)
	axe.event_user(0)
	ok(GM.instance_exists(axe) and not GM.instance_exists(shell), "The axe cutscene removes Junior's shell")
	var fallen: GMObject = GM.instance_find(A.obj_bowserjr_dead_castle, 0)
	ok(fallen != null and fallen.x == 272.0, "The falling actor starts at the shell's location")


func _test_goal_bonus_palette() -> void:
	var saved_style: float = G.apariencia
	var saved_flash: float = G.star_flash
	G.apariencia = Scr.SMW
	G.star_flash = 0.0
	GM.instance_create(0.0, 0.0, A.obj_persistent)
	var tape: GMObject = GM.instance_create(40.0, 48.0, A.obj_goalgate_tape)
	GM.instance_create(40.0, tape.ystart + 84.0, A.obj_mario)
	tape.bonus = 1.0
	tape.event_user(0)
	eq(tape.bonus_a, 1.0, "The goal tape grants the one-unit award between 89 and 113 pixels")
	eq(tape.bonus_b, 0.0, "The one-unit award uses the expected second digit")
	G.star_flash = 1.0
	for goal_id: int in [A.obj_player_goal_smb2, A.obj_player_goal_smb3]:
		var goal: GMObject = GM.instance_create(80.0, 48.0, goal_id)
		goal.call("_step")
		ok(goal.blend_star != 0.0, "Goal %d has a valid star-flash palette" % goal_id)
	G.apariencia = saved_style
	G.star_flash = saved_flash


func _test_launcher_tracking() -> void:
	var launcher: GMObject = GM.instance_create(70.0, 48.0, A.obj_bullebill_base)
	launcher.sprout = -69.0
	var previous: GMObject = GM.other
	GM.other = launcher
	launcher.event_user(2)
	GM.other = previous
	var shell: GMObject = GM.instance_find(A.obj_shell_held, 0)
	ok(shell != null and launcher.shoot_right == shell, "Rightward shells are tracked in the right slot")
	eq(launcher.shoot_left, 0.0, "Firing right does not overwrite the left slot")


func _test_claw_and_cloud() -> void:
	var old_powerup: float = G.powerup
	G.powerup = Scr.cs_pballoon
	var claw: GMObject = GM.instance_create(70.0, 48.0, A.obj_claw)
	claw.hold = 2.0
	claw.ready_v = 0.0
	claw.call("_step_end")
	eq(claw.hold, 0.0, "Inflating the balloon releases the claw")
	eq(claw.ready_v, 1.0, "Balloon release starts the claw's capture cooldown")
	G.powerup = old_powerup
	var cloud: GMObject = GM.instance_create(40.0, 48.0, A.obj_cloud_lakitu)
	cloud.inmario = 0.0
	cloud.vspeed = -1.0
	cloud.call("_step")
	eq(cloud.vspeed, -0.9, "An unoccupied cloud damps upward drift toward zero")


func _test_rightward_gate() -> void:
	for object_id: int in [A.obj_bowserjr_shell, A.obj_mario_pballon]:
		var actor: GMObject = GM.instance_create(100.0, 100.0, object_id)
		actor.mask_index = rs.index
		actor.image_angle = 0.0
		if object_id == A.obj_bowserjr_shell:
			actor.charge = 1.0
		actor.hspeed = 1.0
		actor.xx = 1.0
		var gate: GMObject = GM.instance_create(actor.bbox_right, 100.0, A.obj_onewaygate_left)
		gate.mask_index = rs.index
		gate.x += actor.bbox_right + 1.0 - gate.bbox_left
		actor.call("_step_end")
		ok(actor.x < 100.0, "Actor %d backs away from the gate that blocks motion to the right" % object_id)
		GM.instance_destroy(gate)
		GM.instance_destroy(actor)


func _test_cannon_muzzle() -> void:
	var saved_style: float = G.apariencia
	G.apariencia = Scr.NSMBU
	GM.instance_create(0.0, 0.0, A.obj_mario)
	var cannon: GMObject = GM.instance_create(50.0, 50.0, A.obj_cannon)
	cannon.direct = 90.0
	cannon.call("_alarm_0")
	var shot: GMObject = GM.instance_find(A.obj_cannonball, 0)
	var smoke: GMObject = GM.instance_find(A.obj_smoke, 0)
	ok(shot != null and smoke != null, "A cannon shot creates a projectile and muzzle smoke")
	if shot != null and smoke != null:
		eq(Vector2(shot.x, shot.y), Vector2(58.0, 50.0), "The projectile starts at the upward-facing muzzle")
		eq(Vector2(smoke.x, smoke.y), Vector2(shot.x, shot.y), "The smoke shares the projectile's muzzle position")
	G.apariencia = saved_style


func _test_carried_yoshi_item() -> void:
	var saved_style: float = G.apariencia
	var saved_yoshi: float = G.yoshi
	G.apariencia = Scr.SMW
	G.carrieditem = A.obj_shell
	G.carriedsprite = A.spr_shell
	var yoshi: GMObject = GM.instance_create(40.0, 48.0, A.obj_yoshi2)
	eq(yoshi.mouthholder, A.obj_shell, "Yoshi receives the transferred item")
	eq(yoshi.mouthsprite, A.spr_shell, "Yoshi receives the transferred sprite")
	eq(G.carrieditem, GM.noone, "The transferred item is consumed")
	eq(G.carriedsprite, GM.noone, "The transferred sprite is consumed with its item")
	G.apariencia = saved_style
	G.yoshi = saved_yoshi


func _test_pause_cheep_cheeps() -> void:
	var saved_checkpoint: float = G.checkpointroom
	G.checkpointroom = GM.noone
	var normal: GMObject = GM.instance_create(40.0, 48.0, A.obj_cheepcheep)
	var variant: GMObject = GM.instance_create(80.0, 48.0, A.obj_cheepcheep2)
	for cutscene_id: int in [A.obj_mario_transform2, A.obj_deadmario]:
		var cutscene: GMObject = GM.instance_create(0.0, 0.0, cutscene_id)
		for fish: GMObject in [normal, variant]:
			fish.image_index = 2.0
			fish.alarm[1] = 20.0
		cutscene.event_user(0)
		for fish: GMObject in [normal, variant]:
			eq(fish.image_index, 0.0, "A player cutscene resets both Cheep Cheep variants")
			eq(fish.alarm[1], -1.0, "A player cutscene suspends both Cheep Cheep timers")
		GM.instance_destroy(cutscene)
	G.checkpointroom = saved_checkpoint


func _test_camera_margins() -> void:
	var camera: int = GM.view_get_camera(0)
	GM.camera_set_view_pos(camera, 70.0, 20.0)
	GM.camera_set_view_size(camera, 200.0, 120.0)
	var arrow: GMObject = GM.instance_create(80.0, 200.0, A.obj_link_arrow)
	arrow.call("_step")
	ok(GM.instance_exists(arrow), "An arrow remains within the margin below an offset camera")
	arrow.y = 269.0
	arrow.call("_step")
	ok(not GM.instance_exists(arrow), "An arrow beyond the lower margin is destroyed")
	var wipe: GMObject = GM.instance_create(0.0, 0.0, A.obj_sidefade)
	wipe.goal = A.rm_logo
	wipe.right = 235.0
	wipe.call("_gm_draw")
	eq(wipe.stagetwo, 0.0, "The wipe keeps covering the viewport through the overscan boundary")
	wipe.call("_gm_draw")
	eq(wipe.stagetwo, 1.0, "The wipe requests a room transition after passing the overscan boundary")
	eq(GM.runtime._pending_room, A.rm_logo, "The wipe queues its configured destination")
	wipe.left = 240.0
	wipe.call("_gm_draw")
	ok(not GM.instance_exists(wipe), "The wipe is released after its trailing edge leaves the viewport")
