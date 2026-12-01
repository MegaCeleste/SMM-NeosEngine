extends "res://objects/hazards/obj_icicle.gd"


# from objects/obj_icicle2/Create_0.gml
func _create() -> void:
	image_speed = 0.0
	image_index = G.apariencia
	crecer = 0.0
	rotacion = 0.0
	rot = 0.0
	up = 0.0
	caer = 0.0
	delito = 0.0
	alarm[2] = 120.0


# from objects/obj_icicle2/Step_0.gml
func _step() -> void:
	return
