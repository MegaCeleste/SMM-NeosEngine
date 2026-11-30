extends "res://objects/ui/obj_parent_resource.gd"


# from objects/obj_pink_coin_res/Create_0.gml
func _create() -> void:
	super._create()
	exception = 1.0


# from objects/obj_pink_coin_res/Step_2.gml
func _step_end() -> void:
	match G.apariencia:
		Scr.SMB:
			sprite_index = A.spr_SMB_pink_coin
		Scr.SMB3:
			sprite_index = A.spr_SMB3_pink_coin
		Scr.SMW:
			sprite_index = A.spr_pink_coin
		Scr.NSMBU:
			sprite_index = A.spr_NSMBU_pink_coin
