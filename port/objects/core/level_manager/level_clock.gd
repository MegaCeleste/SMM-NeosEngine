class_name LevelClock
extends RefCounted
## Advances the time limit on the legacy alarm schedule.

const DeadPlayer = preload("res://objects/player/obj_deadmario.gd")


static func count_down(level: LevelManager) -> void:
	if PlayerRegistry.multi_player_mode:
		return
	if GM.instance_exists(A.obj_mario):
		if G.timer > 0.0 and level.editor == 0.0:
			G.timer -= 1.0
			level.alarm[2] = 60.0
			if G.timer == 101.0:
				level.alarm[3] = 60.0
			elif G.timer == 0.0:
				level.alarm[4] = 60.0
	else:
		level.alarm[2] = 50.0
		return


static func expire(level: LevelManager) -> void:
	if PlayerRegistry.multi_player_mode:
		return
	var player: PlayerBase = GM.instance_find(A.obj_mario, 0) as PlayerBase
	if player == null:
		level.alarm[4] = 1.0
		return
	G.timer = 0.0
	level.alarm[10] = 1.0
	var camera: int = GM.view_get_camera(0)
	GM.instance_create(GM.camera_get_view_x(camera), GM.camera_get_view_y(camera), A.obj_timeup)
	var fallen: DeadPlayer = GM.instance_create(player.x, player.y, A.obj_deadmario) as DeadPlayer
	fallen.timeup = 1.0
	for actor: PlayerBase in GM.with_list(A.obj_mario):
		actor.instance_destroy()
