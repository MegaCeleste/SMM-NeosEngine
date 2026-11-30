# from objects/obj_coin50（第 5 批移植，已核对）
extends "res://objects/items/obj_coin10.gd"


# from objects/obj_coin50/Create_0.gml
func _create() -> void:
	match G.apariencia:
		Scr.SMB:
			match G.bg_level:
				"castle":
					sprite_index = A.spr_SMB_coin_50_dark
				"ghost":
					sprite_index = A.spr_SMB_coin_50_night
				"underground":
					sprite_index = A.spr_SMB_coin_50_night
				_:
					if G.modo_noche == 1.0:
						sprite_index = A.spr_SMB_coin_50_night
					else:
						sprite_index = A.spr_SMB_coin_50
		Scr.SMB3:
			match G.bg_level:
				"castle":
					sprite_index = A.spr_SMB3_coin_50_dark
				"ghost":
					sprite_index = A.spr_SMB3_coin_50_night
				"underground":
					sprite_index = A.spr_SMB3_coin_50_night
				_:
					if G.modo_noche == 1.0:
						sprite_index = A.spr_SMB3_coin_50_night
					else:
						sprite_index = A.spr_SMB3_coin_50
		Scr.SMW:
			sprite_index = A.spr_coin_50
		Scr.NSMBU:
			sprite_index = A.spr_NSMBU_coin_50
	active = 0.0
	image_speed = 0.15
