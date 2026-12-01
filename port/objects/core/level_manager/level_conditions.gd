class_name LevelConditions
extends RefCounted
## Tracks the legacy clear conditions in the level manager's end step.

const Transformation = preload("res://objects/player/obj_mario_transform2.gd")
const ConditionAlert = preload("res://objects/editor/obj_alert_condicion.gd")


static func advance(level: LevelManager) -> void:
	if G.condiciones != 1.0 or level.editor != 0.0 or G.condiciones_type != 0.0:
		return
	var player: PlayerBase = GM.instance_find(A.obj_mario, 0) as PlayerBase
	match G.condiciones_count:
		0.0:
			var changing: Transformation = GM.instance_find(A.obj_mario_transform2, 0) as Transformation
			var took_damage: bool = GM.instance_exists(A.obj_deadmario) or (changing != null and changing.powerdown == 1.0)
			if took_damage and G.condiciones_clear == 1.0:
				_fail_condition()
		1.0:
			if player != null:
				if player.state > 1.0 and level.jump_condicion == 0.0:
					level.jump_condicion = 1.0
				elif (
					player.inclown == 0.0 and player.state < 2.0
					and G.condiciones_clear == 1.0 and level.jump_condicion == 1.0
				):
					_fail_condition()
		2.0:
			if player != null and (G.bg_level in ["forest", "beach"]) and player.isswim == 0.0:
				_fail_condition()
		3.0:
			if G.coins > 0.0 and G.condiciones_clear == 1.0 and not GM.instance_exists(A.obj_player_goal_parent):
				_fail_condition()


static func _fail_condition() -> void:
	G.condiciones_clear = 0.0
	for alert: GMObject in GM.with_list(A.obj_alert_condicion):
		alert.instance_destroy()
	var camera: int = GM.view_get_camera(0)
	var x: float = GM.camera_get_view_x(camera) + 54.0
	var y: float = GM.camera_get_view_y(camera) + 98.0
	var new_alert: ConditionAlert = GM.instance_create(x, y, A.obj_alert_condicion) as ConditionAlert
	new_alert.lose = 1.0
