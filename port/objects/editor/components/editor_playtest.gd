class_name EditorPlaytest
extends RefCounted
## Restores editor preview after the runtime instances finish playtest.


const TRANSIENT_OBJECTS: Array[int] = [
	A.obj_invincibility, A.obj_powerupsprout, A.obj_foo_fog,
	A.obj_ninji, A.obj_cooligan, A.obj_NSMBU_ninji,
	A.obj_link_arrow, A.obj_bouncycloud, A.obj_cloud_lakitu,
	A.obj_doormario, A.obj_doormario_exit, A.obj_player_warp,
	A.obj_boomerang, A.obj_claw, A.obj_efecto_sonido,
	A.obj_efecto_musica, A.obj_efecto_musica_bonus, A.obj_bowser_fire_down,
	A.obj_soplete_global, A.obj_soplete_invert_global, A.obj_bowser_dead,
	A.obj_pipebase, A.obj_frozenmario, A.obj_firebar, A.obj_platform_help,
	A.obj_shard, A.obj_flipblock_anim, A.obj_soplete,
	A.obj_cap_mario, A.obj_helmet, A.obj_brickhelmet,
	A.obj_skewer, A.obj_skewertrunk, A.obj_parent_sound_o,
	A.obj_curtainin, A.obj_modelsizable, A.obj_alert_condicion,
	A.obj_lava_lift, A.obj_timeup, A.obj_enemy_dead,
	A.obj_big_plant_dead, A.obj_enemy_dead_castle, A.obj_smoke,
	A.obj_bubble, A.obj_wings_dead, A.obj_espina,
	A.obj_score, A.obj_superball, A.obj_superball_trail,
	A.obj_shell_trail, A.obj_modelbgo, A.obj_modelsolid,
	A.obj_slopeparent, A.obj_onewaygate_right, A.obj_onewaygate_left,
	A.obj_onewaygate_top, A.obj_onewaygate_bottom, A.obj_beanstalk,
	A.obj_vine, A.obj_vine_green, A.obj_pblock,
	A.obj_icecoin, A.obj_bowser_fire, A.obj_pink_coin,
	A.obj_key, A.obj_key_appear, A.obj_key_fallow,
	A.obj_icicle, A.obj_tuberia, A.obj_enemyparent_lava,
	A.obj_kuriboshoe, A.obj_torbellino, A.obj_egg_hatch,
	A.obj_yoshi2, A.obj_plantfire, A.obj_bumper,
	A.obj_door, A.obj_door_exit, A.obj_door_switch,
	A.obj_door_switch_exit, A.obj_door_lock, A.obj_door_lock_exit,
	A.obj_wrench, A.obj_magic, A.obj_brohammer,
	A.obj_brohammer_yoshi, A.obj_onoffplatform, A.obj_onoffplatform_blue,
	A.obj_donut, A.obj_block_hidden, A.obj_blockparent,
	A.obj_plataforma, A.obj_plataforma_blue, A.obj_block_rock,
	A.obj_block_ice, A.obj_checkpoint, A.obj_nube,
	A.obj_pinchos, A.obj_coin, A.obj_coin10,
	A.obj_arrow, A.obj_goalcard_get, A.obj_cinta_parent,
]


static func restore_preview(manager: EditorManager) -> void:
	GM.instance_activate_all()
	# The two flag actors also belong to the physics group and serve as editor markers.
	var previous_other: GMObject = GM.other
	GM.other = manager
	for actor: GMObject in GM.with_list(A.obj_physicsparent):
		if actor.object_index != A.obj_player_goal_smw and actor.object_index != A.obj_player_goal_smb1:
			actor.instance_destroy()
	GM.other = previous_other
	for object_id: int in TRANSIENT_OBJECTS:
		_destroy_group(manager, object_id)
	for button: GMObject in GM.with_list(A.obj_creator_jugar_editar):
		button.alarm[0] = 5.0


static func _destroy_group(manager: EditorManager, object_id: int) -> void:
	# Destroy events can inspect the editor manager through the legacy event context.
	var previous_other: GMObject = GM.other
	GM.other = manager
	for actor: GMObject in GM.with_list(object_id):
		actor.instance_destroy()
	GM.other = previous_other


static func activate_actors(manager: EditorManager) -> void:
	GM.instance_activate_all()
	for inst: GMObject in GM.with_list(A.obj_enemyparent):
		if not EntityRegistry.activate_playtest_actor(inst):
			inst.image_speed = 0.15
			inst.alarm[10] = 1.0
	for inst: GMObject in GM.with_list(A.obj_monty_chase):
		inst.image_speed = 0.2
	for inst: GMObject in GM.with_list(A.obj_spike):
		inst.alarm[10] = 1.0
		inst.alarm[0] = 2.0
		inst.image_speed = 0.15
	for inst: GMObject in GM.with_list(A.obj_magikoopa):
		inst.alarm[10] = -1.0
		inst.alarm[0] = -1.0
		inst.alarm[1] = -1.0
		inst.alarm[2] = -1.0
		inst.image_speed = 0.0
		inst.hspeed = 0.0
	for inst: GMObject in GM.with_list(A.obj_boomboom):
		inst.alarm[10] = 1.0
	for inst: GMObject in GM.with_list(A.obj_boomboom_b):
		inst.alarm[10] = 1.0
	for inst: GMObject in GM.with_list(A.obj_icecoin):
		inst.image_speed = 0.15
	for inst: GMObject in GM.with_list(A.obj_pink_coin):
		inst.alarm[0] = 1.0
		inst.image_speed = 0.15
	for inst: GMObject in GM.with_list(A.obj_chain_chomp_free):
		inst.alarm[10] = 2.0
	for inst: GMObject in GM.with_list(A.obj_key):
		inst.image_speed = 0.18
	for inst: GMObject in GM.with_list(A.obj_egg):
		inst.image_speed = 0.0
		if G.apariencia == Scr.SMB3:
			inst.alarm[2] = 7.0
			inst.alarm[10] = 2.0
	for inst: GMObject in GM.with_list(A.obj_torbellino):
		inst.image_speed = 0.15
		inst.alarm[0] = 5.0
		inst.alarm[10] = 1.0
	for inst: GMObject in GM.with_list(A.obj_plant_fire):
		inst.image_speed = 0.1
		inst.alarm[10] = 1.0
		inst.alarm[2] = 120.0
	for inst: GMObject in GM.with_list(A.obj_angrysun):
		inst.image_speed = 0.15
		inst.alarm[10] = -1.0
		inst.hspeed = 0.0
	for inst: GMObject in GM.with_list(A.obj_sledgebro):
		inst.image_speed = 0.125
		inst.alarm[0] = 70.0
		inst.alarm[1] = 300.0
		inst.alarm[3] = 60.0
	for inst: GMObject in GM.with_list(A.obj_podoboo):
		inst.image_speed = 0.2
		inst.gravity = 0.2
		inst.hspeed = 0.0
		inst.alarm[10] = -1.0
	for inst: GMObject in GM.with_list(A.obj_grinder):
		inst.image_speed = 0.45
		inst.hspeed = 0.0
	for inst: GMObject in GM.with_list(A.obj_banzaibill):
		inst.alarm[10] = 1.0
	for inst: GMObject in GM.with_list(A.obj_bobomb_ready):
		inst.image_speed = 0.2
		inst.alarm[1] = 360.0
		inst.alarm[10] = 1.0
	for inst: GMObject in GM.with_list(A.obj_galoomba):
		inst.alarm[0] = 120.0
	for inst: GMObject in GM.with_list(A.obj_jumppiranha):
		if G.apariencia == Scr.SMB3:
			inst.image_speed = 0.125
		elif G.apariencia == Scr.SMW:
			inst.sprite_index = A.spr_jumppiranha_falll
			inst.image_speed = 0.55
			inst.alarm[0] = 180.0
		inst.alarm[10] = -1.0
		inst.hspeed = 0.0
	for inst: GMObject in GM.with_list(A.obj_thwomp):
		inst.image_speed = 0.0
	for inst: GMObject in GM.with_list(A.obj_bullebill_base):
		inst.alarm[0] = 180.0
		inst.image_speed = 0.0
		inst.alarm[10] = -1.0
		inst.hspeed = 0.0
	for inst: GMObject in GM.with_list(A.obj_hammerbro):
		inst.image_speed = 0.125
		inst.alarm[0] = 50.0
		inst.alarm[1] = 152.0
		inst.alarm[2] = 17.0
	for inst: GMObject in GM.with_list(A.obj_firebro):
		inst.image_speed = 0.125
		inst.alarm[0] = 50.0
		inst.alarm[1] = 152.0
		inst.alarm[2] = 17.0
	for inst: GMObject in GM.with_list(A.obj_cap):
		inst.alarm[0] = 1.0
	for inst: GMObject in GM.with_list(A.obj_muncher):
		inst.image_speed = 0.15
	for inst: GMObject in GM.with_list(A.obj_fireflower):
		inst.image_speed = 0.15
	for inst: GMObject in GM.with_list(A.obj_pinchos):
		inst.image_speed = 0.1
	for inst: GMObject in GM.with_list(A.obj_holdparent):
		inst.image_speed = 0.0
	for inst: GMObject in GM.with_list(A.obj_block):
		inst.image_speed = 0.15
	if GM.instance_exists(A.obj_flipblock):
		if G.apariencia == Scr.SMB3:
			for inst: GMObject in GM.with_list(A.obj_flipblock):
				inst.image_speed = 0.15
	for inst: GMObject in GM.with_list(A.obj_noteblock):
		inst.image_speed = 0.15
	for inst: GMObject in GM.with_list(A.obj_coin):
		inst.image_speed = 0.15
	for inst: GMObject in GM.with_list(A.obj_coin10):
		inst.image_speed = 0.15
	for inst: GMObject in GM.with_list(A.obj_mushroom):
		inst.hspeed = 1.1
	for inst: GMObject in GM.with_list(A.obj_1up):
		inst.alarm[10] = 2.0
	for inst: GMObject in GM.with_list(A.obj_star):
		inst.alarm[10] = 1.0
		inst.image_speed = 0.3
	for inst: GMObject in GM.with_list(A.obj_drybones):
		inst.alarm[0] = 180.0
	for inst: GMObject in GM.with_list(A.obj_clown):
		inst.image_speed = 0.4
		inst.alarm[0] = 120.0
	for inst: GMObject in GM.with_list(A.obj_bumper):
		inst.alarm[0] = 120.0
	for inst: GMObject in GM.with_list(A.obj_pswitch):
		inst.image_speed = 0.15
	for inst: GMObject in GM.with_list(A.obj_block_pow_hold):
		inst.image_speed = 0.15
	for inst: GMObject in GM.with_list(A.obj_onoffblock):
		inst.image_speed = 0.09
	if GM.instance_exists(A.obj_checkpoint):
		if G.apariencia == Scr.SMW:
			for inst: GMObject in GM.with_list(A.obj_checkpoint):
				inst.image_speed = 0.15
	for inst: GMObject in GM.with_list(A.obj_goalcard):
		inst.alarm[0] = 10.0
	if GM.instance_exists(A.obj_goalgate_tape):
		_destroy_group(manager, A.obj_goalgate_tape)
		var gate: GMObject = GM.instance_find(A.obj_goalgate, 0)
		GM.instance_create(gate.x + 8.0, gate.y + 8.0, A.obj_goalgate_tape)
	for inst: GMObject in GM.with_list(A.obj_creator_jugar_editar):
		inst.alarm[0] = 5.0
