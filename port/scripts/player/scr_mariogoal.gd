# 第 4 批移植，已核对。
extends RefCounted


# from scripts/scr_mariogoal/scr_mariogoal.gml
static func scr_mariogoal(me: GMObject):
	if G.apariencia == Scr.SMB:
		if G.jugador == 0.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_SMB_mario_small_climb
				Scr.cs_big:
					return A.spr_SMB_mario_big_climb
				Scr.cs_fire:
					return A.spr_SMB_mario_fire_climb
				Scr.cs_superball:
					return A.spr_SMB_mario_superball_climb
				Scr.cs_mega:
					return A.spr_SMB_mario_mega_climb
				Scr.cs_hen:
					return A.spr_SMB_mario_hen_climb
				Scr.cs_link:
					return A.spr_SMB_link_climb
		elif G.jugador == 1.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_SMB_luigi_small_climb
				Scr.cs_big:
					return A.spr_SMB_luigi_big_climb
				Scr.cs_fire:
					return A.spr_SMB_luigi_fire_climb
				Scr.cs_superball:
					return A.spr_SMB_luigi_superball_climb
				Scr.cs_mega:
					return A.spr_SMB_luigi_mega_climb
				Scr.cs_hen:
					return A.spr_SMB_luigi_hen_climb
				Scr.cs_link:
					return A.spr_SMB_link_climb
		elif G.jugador == 2.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_SMB_toad_small_climb
				Scr.cs_big:
					return A.spr_SMB_toad_big_climb
				Scr.cs_fire:
					return A.spr_SMB_toad_fire_climb
				Scr.cs_superball:
					return A.spr_SMB_toad_superball_climb
				Scr.cs_mega:
					return A.spr_SMB_toad_mega_climb
				Scr.cs_hen:
					return A.spr_SMB_toad_hen_climb
				Scr.cs_link:
					return A.spr_SMB_link_climb
		elif G.jugador == 3.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_SMB_toadette_small_climb
				Scr.cs_big:
					return A.spr_SMB_toadette_big_climb
				Scr.cs_fire:
					return A.spr_SMB_toadette_fire_climb
				Scr.cs_superball:
					return A.spr_SMB_toadette_superball_climb
				Scr.cs_mega:
					return A.spr_SMB_toadette_mega_climb
				Scr.cs_hen:
					return A.spr_SMB_toadette_hen_climb
				Scr.cs_link:
					return A.spr_SMB_link_climb
	elif G.jugador == 0.0:
		match G.powerup:
			Scr.cs_small:
				return A.spr_mario_small_goal
			Scr.cs_big:
				return A.spr_mario_big_goal
			Scr.cs_fire:
				return A.spr_mario_fire_goal
			Scr.cs_hero:
				return A.spr_mario_big_goal
			Scr.cs_pballoon:
				return A.spr_mario_pballon_idle
	elif G.jugador == 1.0:
		match G.powerup:
			Scr.cs_small:
				return A.spr_luigi_small_goal
			Scr.cs_big:
				return A.spr_luigi_big_goal
			Scr.cs_fire:
				return A.spr_luigi_fire_goal
			Scr.cs_hero:
				return A.spr_luigi_big_goal
			Scr.cs_pballoon:
				return A.spr_luigi_pballon_idle
	elif G.jugador == 2.0:
		match G.powerup:
			Scr.cs_small:
				return A.spr_toad_small_goal
			Scr.cs_big:
				return A.spr_toad_big_goal
			Scr.cs_fire:
				return A.spr_toad_fire_goal
			Scr.cs_hero:
				return A.spr_toad_big_goal
			Scr.cs_pballoon:
				return A.spr_toad_pballon_idle
	elif G.jugador == 3.0:
		match G.powerup:
			Scr.cs_small:
				return A.spr_toadette_small_goal
			Scr.cs_big:
				return A.spr_toadette_big_goal
			Scr.cs_fire:
				return A.spr_toadette_fire_goal
			Scr.cs_hero:
				return A.spr_toadette_big_goal
			Scr.cs_pballoon:
				return A.spr_toadette_pballon_idle
