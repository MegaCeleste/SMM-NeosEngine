# 第 3 批移植，已核对。
extends RefCounted


# from scripts/scr_mariorun/scr_mariorun.gml
static func scr_mariorun(me: GMObject) -> Variant:
	if G.apariencia == Scr.SMB3:
		if G.jugador == 0.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_SMB3_mario_small_run
				Scr.cs_big:
					return A.spr_SMB3_mario_big_run
				Scr.cs_fire:
					return A.spr_SMB3_mario_fire_run
				Scr.cs_racoon:
					return A.spr_SMB3_mario_raccoon_run
				Scr.cs_frog:
					return A.spr_SMB3_mario_frog_hold_run
				Scr.cs_hammer:
					return A.spr_SMB3_mario_hammer_run
		elif G.jugador == 1.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_SMB3_luigi_small_run
				Scr.cs_big:
					return A.spr_SMB3_luigi_big_run
				Scr.cs_fire:
					return A.spr_SMB3_luigi_fire_run
				Scr.cs_racoon:
					return A.spr_SMB3_luigi_raccoon_run
				Scr.cs_frog:
					return A.spr_SMB3_mario_frog_hold_run
				Scr.cs_hammer:
					return A.spr_SMB3_mario_hammer_run
		elif G.jugador == 2.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_SMB3_toad_small_run
				Scr.cs_big:
					return A.spr_SMB3_toad_big_run
				Scr.cs_fire:
					return A.spr_SMB3_toad_fire_run
				Scr.cs_racoon:
					return A.spr_SMB3_toad_raccoon_run
				Scr.cs_frog:
					return A.spr_SMB3_toad_frog_hold_run
				Scr.cs_hammer:
					return A.spr_SMB3_toad_hammer_run
		elif G.jugador == 3.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_SMB3_toadette_small_run
				Scr.cs_big:
					return A.spr_SMB3_toadette_big_run
				Scr.cs_fire:
					return A.spr_SMB3_toadette_fire_run
				Scr.cs_racoon:
					return A.spr_SMB3_toadette_raccoon_run
				Scr.cs_frog:
					return A.spr_SMB3_toadette_frog_hold_run
				Scr.cs_hammer:
					return A.spr_SMB3_toadette_hammer_run
	elif G.apariencia == Scr.SMW:
		if G.jugador == 0.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_mario_small_run
				Scr.cs_big:
					return A.spr_mario_big_run
				Scr.cs_fire:
					return A.spr_mario_fire_run
				Scr.cs_hero:
					return A.spr_mario_big_run
				Scr.cs_pballoon:
					return A.spr_mario_pballon_idle
		elif G.jugador == 1.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_luigi_small_run
				Scr.cs_big:
					return A.spr_luigi_big_run
				Scr.cs_fire:
					return A.spr_luigi_fire_run
				Scr.cs_hero:
					return A.spr_luigi_big_run
				Scr.cs_pballoon:
					return A.spr_luigi_pballon_idle
		elif G.jugador == 2.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_toad_small_run
				Scr.cs_big:
					return A.spr_toad_big_run
				Scr.cs_fire:
					return A.spr_toad_fire_run
				Scr.cs_hero:
					return A.spr_toad_big_run
				Scr.cs_pballoon:
					return A.spr_toad_pballon_idle
		elif G.jugador == 3.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_toadette_small_run
				Scr.cs_big:
					return A.spr_toadette_big_run
				Scr.cs_fire:
					return A.spr_toadette_fire_run
				Scr.cs_hero:
					return A.spr_toadette_big_run
				Scr.cs_pballoon:
					return A.spr_toadette_pballon_idle
	return null  # GML 走到结尾返回 undefined
