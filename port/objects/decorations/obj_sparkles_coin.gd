# from objects/obj_sparkles_coin（第 5 批移植，已核对）
extends "res://objects/decorations/obj_sparkletrail.gd"


# from objects/obj_sparkles_coin/Create_0.gml
func _create() -> void:
	match G.apariencia:
		Scr.SMB:
			sprite_index = A.spr_SMB3_sparkles_coin
		Scr.SMB3:
			sprite_index = A.spr_SMB3_sparkles_coin
		Scr.NSMBU:
			sprite_index = A.spr_NSMBU_sparkles_coin
	if G.apariencia == Scr.NSMBU:
		image_speed = 0.4
	else:
		image_speed = 0.4
