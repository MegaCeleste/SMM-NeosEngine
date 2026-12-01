extends "res://objects/ui/obj_parent_resource.gd"


# from objects/obj_mechakoopa_res/Create_0.gml
func _create() -> void:
	super._create()
	wings_x = 20.0
	wings_y = 20.0
	para_x = 0.0
	para_y = 16.0


# from objects/obj_mechakoopa_res/Step_2.gml
func _step_end() -> void:
	if GM.instance_find(A.obj_levelmanager, 0).editor == 1.0:
		image_index = G.apariencia


# from objects/obj_mechakoopa_res/Other_10.gml
func _user_0() -> void:
	pass


# from objects/obj_mechakoopa_res/Other_11.gml
func _user_1() -> void:
	# Mechakoopa has no alternate editor form.
	pass
