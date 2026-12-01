# from objects/obj_pswitch_press（第 5 批移植，已核对）
extends "res://objects/core/obj_physicsparent.gd"

var modo_lava: float = 0.0
var mytop: GMObject = null


# from objects/obj_pswitch_press/Create_0.gml
func _create() -> void:
	image_speed = 0.0
	image_index = G.apariencia
	alarm[0] = 5.0
	alarm[1] = 8.0
	swimming = 0.0
	modo_lava = 0.0
	mytop = GM.instance_create(x, y, A.obj_solidtop)


# from objects/obj_pswitch_press/Destroy_0.gml
func _destroy() -> void:
	if GM.instance_exists(mytop):
		GM.instance_destroy(mytop)


# from objects/obj_pswitch_press/Step_0.gml
func _step() -> void:
	super._step()
	if GM.instance_exists(mytop):
		mytop.x = x
		mytop.y = y


# from objects/obj_pswitch_press/Alarm_0.gml
func _alarm_0() -> void:
	if GM.instance_exists(mytop):
		GM.instance_destroy(mytop)
	mytop = null


# from objects/obj_pswitch_press/Alarm_1.gml
func _alarm_1() -> void:
	instance_destroy()
