extends "res://objects/editor/obj_parent_resource_block.gd"


# from objects/obj_onoffblock_res/Step_2.gml
func _step_end() -> void:
	if GM.instance_find(A.obj_levelmanager, 0).editor == 1.0:
		match G.apariencia:
			Scr.SMB:
				sprite_index = A.spr_SMB_onoffblock_on
			Scr.SMB3:
				sprite_index = A.spr_SMB3_onoffblock_on
			Scr.SMW:
				sprite_index = A.spr_onoffblock_on
			Scr.NSMBU:
				sprite_index = A.spr_NSMBU_onoffblock_on
