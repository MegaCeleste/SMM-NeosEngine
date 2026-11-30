# 第 3 批移植，已核对。
extends RefCounted


# from scripts/scr_mariowalk/scr_mariowalk.gml
static func scr_mariowalk(me: GMObject) -> Variant:
	if G.apariencia == Scr.SMB:
		if G.jugador == 0.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_SMB_mario_small_walk
				Scr.cs_big:
					return A.spr_SMB_mario_big_walk
				Scr.cs_fire:
					return A.spr_SMB_mario_fire_walk
				Scr.cs_superball:
					return A.spr_SMB_mario_superball_walk
				Scr.cs_mega:
					return A.spr_SMB_mario_mega_walk
				Scr.cs_hen:
					return A.spr_SMB_mario_hen_walk
				Scr.cs_link:
					return A.spr_SMB_link_walk
				-80.0:
					return A.spr_SMB2_mario_big_walk
		elif G.jugador == 1.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_SMB_luigi_small_walk
				Scr.cs_big:
					return A.spr_SMB_luigi_big_walk
				Scr.cs_fire:
					return A.spr_SMB_luigi_fire_walk
				Scr.cs_superball:
					return A.spr_SMB_luigi_superball_walk
				Scr.cs_mega:
					return A.spr_SMB_luigi_mega_walk
				Scr.cs_hen:
					return A.spr_SMB_luigi_hen_walk
				Scr.cs_link:
					return A.spr_SMB_link_walk
				-80.0:
					return A.spr_SMB2_luigi_big_walk
		elif G.jugador == 2.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_SMB_toad_small_walk
				Scr.cs_big:
					return A.spr_SMB_toad_big_walk
				Scr.cs_fire:
					return A.spr_SMB_toad_fire_walk
				Scr.cs_superball:
					return A.spr_SMB_toad_superball_walk
				Scr.cs_mega:
					return A.spr_SMB_toad_mega_walk
				Scr.cs_hen:
					return A.spr_SMB_toad_hen_walk
				Scr.cs_link:
					return A.spr_SMB_link_walk
				-80.0:
					return A.spr_SMB2_toad_big_walk
		elif G.jugador == 3.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_SMB_toadette_small_walk
				Scr.cs_big:
					return A.spr_SMB_toadette_big_walk
				Scr.cs_fire:
					return A.spr_SMB_toadette_fire_walk
				Scr.cs_superball:
					return A.spr_SMB_toadette_superball_walk
				Scr.cs_mega:
					return A.spr_SMB_toadette_mega_walk
				Scr.cs_hen:
					return A.spr_SMB_toadette_hen_walk
				Scr.cs_link:
					return A.spr_SMB_link_walk
				-80.0:
					return A.spr_SMB2_toadette_big_walk
	elif G.apariencia == Scr.SMB3:
		if G.jugador == 0.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_SMB3_mario_small_walk
				Scr.cs_big:
					return A.spr_SMB3_mario_big_walk
				Scr.cs_fire:
					return A.spr_SMB3_mario_fire_walk
				Scr.cs_racoon:
					return A.spr_SMB3_mario_raccoon_walk
				Scr.cs_frog:
					return A.spr_SMB3_mario_frog_walk
				Scr.cs_hammer:
					return A.spr_SMB3_mario_hammer_walk
		elif G.jugador == 1.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_SMB3_luigi_small_walk
				Scr.cs_big:
					return A.spr_SMB3_luigi_big_walk
				Scr.cs_fire:
					return A.spr_SMB3_luigi_fire_walk
				Scr.cs_racoon:
					return A.spr_SMB3_luigi_raccoon_walk
				Scr.cs_frog:
					return A.spr_SMB3_mario_frog_walk
				Scr.cs_hammer:
					return A.spr_SMB3_mario_hammer_walk
		elif G.jugador == 2.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_SMB3_toad_small_walk
				Scr.cs_big:
					return A.spr_SMB3_toad_big_walk
				Scr.cs_fire:
					return A.spr_SMB3_toad_fire_walk
				Scr.cs_racoon:
					return A.spr_SMB3_toad_raccoon_walk
				Scr.cs_frog:
					return A.spr_SMB3_toad_frog_walk
				Scr.cs_hammer:
					return A.spr_SMB3_toad_hammer_walk
		elif G.jugador == 3.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_SMB3_toadette_small_walk
				Scr.cs_big:
					return A.spr_SMB3_toadette_big_walk
				Scr.cs_fire:
					return A.spr_SMB3_toadette_fire_walk
				Scr.cs_racoon:
					return A.spr_SMB3_toadette_raccoon_walk
				Scr.cs_frog:
					return A.spr_SMB3_toadette_frog_walk
				Scr.cs_hammer:
					return A.spr_SMB3_toadette_hammer_walk
	elif G.apariencia == Scr.SMW:
		if G.jugador == 0.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_mario_small_walk
				Scr.cs_big:
					return A.spr_mario_big_walk
				Scr.cs_fire:
					return A.spr_mario_fire_walk
				Scr.cs_hero:
					return A.spr_mario_big_walk
				Scr.cs_pballoon:
					return A.spr_mario_pballon_idle
		elif G.jugador == 1.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_luigi_small_walk
				Scr.cs_big:
					return A.spr_luigi_big_walk
				Scr.cs_fire:
					return A.spr_luigi_fire_walk
				Scr.cs_hero:
					return A.spr_luigi_big_walk
				Scr.cs_pballoon:
					return A.spr_luigi_pballon_idle
		elif G.jugador == 2.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_toad_small_walk
				Scr.cs_big:
					return A.spr_toad_big_walk
				Scr.cs_fire:
					return A.spr_toad_fire_walk
				Scr.cs_hero:
					return A.spr_toad_big_walk
				Scr.cs_pballoon:
					return A.spr_toad_pballon_idle
		elif G.jugador == 3.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_toadette_small_walk
				Scr.cs_big:
					return A.spr_toadette_big_walk
				Scr.cs_fire:
					return A.spr_toadette_fire_walk
				Scr.cs_hero:
					return A.spr_toadette_big_walk
				Scr.cs_pballoon:
					return A.spr_toadette_pballon_idle
	return null  # GML 走到结尾返回 undefined
