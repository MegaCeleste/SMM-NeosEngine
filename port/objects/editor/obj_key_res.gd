extends "res://objects/ui/obj_parent_resource.gd"


# from objects/obj_key_res/Step_2.gml
func _step_end() -> void:
	if GM.instance_find(A.obj_levelmanager, 0).editor == 1.0:
		match G.apariencia:
			Scr.SMB:
				sprite_index = A.spr_SMB_key
			Scr.SMB3:
				sprite_index = A.spr_SMB3_key
			Scr.SMW:
				sprite_index = A.spr_key
			Scr.NSMBU:
				sprite_index = A.spr_NSMBU_key
