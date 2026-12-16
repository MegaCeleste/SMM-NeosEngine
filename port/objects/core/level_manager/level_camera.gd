class_name LevelCamera
extends RefCounted
## Chooses and follows the active camera subject in legacy priority order.

const TARGET_PRIORITY: Array[int] = [
	A.obj_mario, A.obj_player_goal_parent, A.obj_doormario, A.obj_doormario_exit,
	A.obj_mario_temp, A.obj_player_warp, A.obj_frozenmario, A.obj_slider,
]


static func select_target(level: LevelManager) -> void:
	for object_id: int in TARGET_PRIORITY:
		if GM.instance_exists(object_id):
			level.follow = object_id
			return
	level.follow = null


static func move_toward_subject(level: LevelManager) -> void:
	var target: GMObject = PlayerRegistry.local_player(0) if PlayerRegistry.multi_player_mode else GM.instance_find(A.obj_mario, 0)
	if target == null and level.follow != null:
		target = GM.instance_find(level.follow, 0)
	if target == null:
		return
	var target_y: float = target.y + 32.0
	if GM.point_distance(level.x, level.y, target.x, target_y) > 6.0:
		level.move_towards_point(target.x, target_y, 6.0)
	else:
		level.fallow_mario = 0.0
		level.speed = 0.0


static func clamp_vertical_position(level: LevelManager) -> void:
	var half_height: float = GM.camera_get_view_height(GM.view_get_camera(0)) / 2.0
	var floor: float = GM.room_height - half_height
	if level.y < half_height - 1.0:
		level.y = half_height
		level.vspeed = maxf(level.vspeed, 0.0)
	elif level.y > floor + 1.0 and level.alarm[11] != -1.0:
		level.y = floor
		level.vspeed = minf(level.vspeed, 0.0)
	elif level.y > floor + 9.0:
		level.y = floor + 8.0
		level.vspeed = minf(level.vspeed, 0.0)
