# 第 4 批移植，已核对。
extends RefCounted


# from scripts/scr_mario_drybones_jump/scr_mario_drybones_jump.gml
static func scr_mario_drybones_jump(me: GMObject):
	if G.apariencia == Scr.SMB3:
		if G.jugador == 0.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_SMB3_mario_small_drybones_jump
				Scr.cs_big:
					return A.spr_SMB3_mario_big_drybones_jump
				Scr.cs_fire:
					return A.spr_SMB3_mario_fire_drybones_jump
				Scr.cs_racoon:
					return A.spr_SMB3_mario_raccoon_drybones_jump
				Scr.cs_frog:
					return A.spr_SMB3_mario_frog_drybones_jump
				Scr.cs_hammer:
					return A.spr_SMB3_mario_hammer_drybones_jump
		elif G.jugador == 1.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_SMB3_luigi_small_drybones_jump
				Scr.cs_big:
					return A.spr_SMB3_luigi_big_drybones_jump
				Scr.cs_fire:
					return A.spr_SMB3_luigi_fire_drybones_jump
				Scr.cs_racoon:
					return A.spr_SMB3_luigi_raccoon_drybones_jump
				Scr.cs_frog:
					return A.spr_SMB3_mario_frog_drybones_jump
				Scr.cs_hammer:
					return A.spr_SMB3_mario_hammer_drybones_jump
		elif G.jugador == 2.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_SMB3_toad_small_drybones_jump
				Scr.cs_big:
					return A.spr_SMB3_toad_big_drybones_jump
				Scr.cs_fire:
					return A.spr_SMB3_toad_fire_drybones_jump
				Scr.cs_racoon:
					return A.spr_SMB3_toad_raccoon_drybones_jump
				Scr.cs_frog:
					return A.spr_SMB3_toad_frog_drybones_jump
				Scr.cs_hammer:
					return A.spr_SMB3_toad_hammer_drybones_jump
		elif G.jugador == 3.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_SMB3_toadette_small_drybones_jump
				Scr.cs_big:
					return A.spr_SMB3_toadette_big_drybones_jump
				Scr.cs_fire:
					return A.spr_SMB3_toadette_fire_drybones_jump
				Scr.cs_racoon:
					return A.spr_SMB3_toadette_raccoon_drybones_jump
				Scr.cs_frog:
					return A.spr_SMB3_toadette_frog_drybones_jump
				Scr.cs_hammer:
					return A.spr_SMB3_toadette_hammer_drybones_jump
	elif G.apariencia == Scr.SMW:
		if G.jugador == 0.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_mario_small_drybones_jump
				Scr.cs_big:
					return A.spr_mario_big_drybones_jump
				Scr.cs_fire:
					return A.spr_mario_fire_drybones_jump
				Scr.cs_hero:
					return A.spr_mario_big_drybones_jump
		elif G.jugador == 1.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_luigi_small_drybones_jump
				Scr.cs_big:
					return A.spr_luigi_big_drybones_jump
				Scr.cs_fire:
					return A.spr_luigi_fire_drybones_jump
				Scr.cs_hero:
					return A.spr_luigi_big_drybones_jump
		elif G.jugador == 2.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_toad_small_drybones_jump
				Scr.cs_big:
					return A.spr_toad_big_drybones_jump
				Scr.cs_fire:
					return A.spr_toad_fire_drybones_jump
				Scr.cs_hero:
					return A.spr_toad_big_drybones_jump
		elif G.jugador == 3.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_toadette_small_drybones_jump
				Scr.cs_big:
					return A.spr_toadette_big_drybones_jump
				Scr.cs_fire:
					return A.spr_toadette_fire_drybones_jump
				Scr.cs_hero:
					return A.spr_toadette_big_drybones_jump
	elif G.apariencia == Scr.NSMBU:
		match G.powerup:
			Scr.cs_small:
				return A.spr_NSMBU_mario_small_drybones
			Scr.cs_big:
				return A.spr_NSMBU_mario_big_drybones
			Scr.cs_fire:
				return A.spr_NSMBU_mario_fire_drybones
			Scr.cs_helice:
				return A.spr_NSMBU_mario_helice_drybones
			Scr.cs_penguin:
				return A.spr_NSMBU_mario_penguin_drybones
			Scr.cs_arcon:
				return A.spr_NSMBU_mario_arcon_drybones
