# 第 3 批移植，已核对。
extends RefCounted


# from scripts/scr_marioduck/scr_marioduck.gml
static func scr_marioduck(me: GMObject) -> Variant:
	if G.apariencia == Scr.SMB:
		if G.jugador == 0.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_SMB_mario_small_duck
				Scr.cs_big:
					return A.spr_SMB_mario_big_duck
				Scr.cs_fire:
					return A.spr_SMB_mario_fire_duck
				Scr.cs_superball:
					return A.spr_SMB_mario_superball_duck
				Scr.cs_mega:
					return A.spr_SMB_mario_mega_duck
				Scr.cs_hen:
					return A.spr_SMB_mario_hen_duck
				Scr.cs_link:
					return A.spr_SMB_link_shield
				-80.0:
					return A.spr_SMB2_mario_big_duck
		elif G.jugador == 1.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_SMB_luigi_small_duck
				Scr.cs_big:
					return A.spr_SMB_luigi_big_duck
				Scr.cs_fire:
					return A.spr_SMB_luigi_fire_duck
				Scr.cs_superball:
					return A.spr_SMB_luigi_superball_duck
				Scr.cs_mega:
					return A.spr_SMB_luigi_mega_duck
				Scr.cs_hen:
					return A.spr_SMB_luigi_hen_duck
				Scr.cs_link:
					return A.spr_SMB_link_shield
				-80.0:
					return A.spr_SMB2_luigi_big_duck
		elif G.jugador == 2.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_SMB_toad_small_duck
				Scr.cs_big:
					return A.spr_SMB_toad_big_duck
				Scr.cs_fire:
					return A.spr_SMB_toad_fire_duck
				Scr.cs_superball:
					return A.spr_SMB_toad_superball_duck
				Scr.cs_mega:
					return A.spr_SMB_toad_mega_duck
				Scr.cs_hen:
					return A.spr_SMB_toad_hen_duck
				Scr.cs_link:
					return A.spr_SMB_link_shield
				-80.0:
					return A.spr_SMB2_toad_big_duck
		elif G.jugador == 3.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_SMB_toadette_small_duck
				Scr.cs_big:
					return A.spr_SMB_toadette_big_duck
				Scr.cs_fire:
					return A.spr_SMB_toadette_fire_duck
				Scr.cs_superball:
					return A.spr_SMB_toadette_superball_duck
				Scr.cs_mega:
					return A.spr_SMB_toadette_mega_duck
				Scr.cs_hen:
					return A.spr_SMB_toadette_hen_duck
				Scr.cs_link:
					return A.spr_SMB_link_shield
				-80.0:
					return A.spr_SMB2_toadette_big_duck
	elif G.apariencia == Scr.SMB3:
		if G.jugador == 0.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_SMB3_mario_small_duck
				Scr.cs_big:
					return A.spr_SMB3_mario_big_duck
				Scr.cs_fire:
					return A.spr_SMB3_mario_fire_duck
				Scr.cs_racoon:
					return A.spr_SMB3_mario_raccoon_duck
				Scr.cs_frog:
					return A.spr_SMB3_mario_frog_duck
				Scr.cs_hammer:
					return A.spr_SMB3_mario_hammer_duck
		elif G.jugador == 1.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_SMB3_luigi_small_duck
				Scr.cs_big:
					return A.spr_SMB3_luigi_big_duck
				Scr.cs_fire:
					return A.spr_SMB3_luigi_fire_duck
				Scr.cs_racoon:
					return A.spr_SMB3_luigi_raccoon_duck
				Scr.cs_frog:
					return A.spr_SMB3_mario_frog_duck
				Scr.cs_hammer:
					return A.spr_SMB3_mario_hammer_duck
		elif G.jugador == 2.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_SMB3_toad_small_duck
				Scr.cs_big:
					return A.spr_SMB3_toad_big_duck
				Scr.cs_fire:
					return A.spr_SMB3_toad_fire_duck
				Scr.cs_racoon:
					return A.spr_SMB3_toad_raccoon_duck
				Scr.cs_frog:
					return A.spr_SMB3_toad_frog_duck
				Scr.cs_hammer:
					return A.spr_SMB3_toad_hammer_duck
		elif G.jugador == 3.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_SMB3_toadette_small_duck
				Scr.cs_big:
					return A.spr_SMB3_toadette_big_duck
				Scr.cs_fire:
					return A.spr_SMB3_toadette_fire_duck
				Scr.cs_racoon:
					return A.spr_SMB3_toadette_raccoon_duck
				Scr.cs_frog:
					return A.spr_SMB3_toadette_frog_duck
				Scr.cs_hammer:
					return A.spr_SMB3_toadette_hammer_duck
	elif G.apariencia == Scr.SMW:
		if G.jugador == 0.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_mario_small_duck
				Scr.cs_big:
					return A.spr_mario_big_duck
				Scr.cs_fire:
					return A.spr_mario_fire_duck
				Scr.cs_hero:
					return A.spr_mario_big_duck
				Scr.cs_pballoon:
					return A.spr_mario_pballon_idle
		elif G.jugador == 1.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_luigi_small_duck
				Scr.cs_big:
					return A.spr_luigi_big_duck
				Scr.cs_fire:
					return A.spr_luigi_fire_duck
				Scr.cs_hero:
					return A.spr_luigi_big_duck
				Scr.cs_pballoon:
					return A.spr_luigi_pballon_idle
		elif G.jugador == 2.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_toad_small_duck
				Scr.cs_big:
					return A.spr_toad_big_duck
				Scr.cs_fire:
					return A.spr_toad_fire_duck
				Scr.cs_hero:
					return A.spr_toad_big_duck
				Scr.cs_pballoon:
					return A.spr_toad_pballon_idle
		elif G.jugador == 3.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_toadette_small_duck
				Scr.cs_big:
					return A.spr_toadette_big_duck
				Scr.cs_fire:
					return A.spr_toadette_fire_duck
				Scr.cs_hero:
					return A.spr_toadette_big_duck
				Scr.cs_pballoon:
					return A.spr_toadette_pballon_idle
	elif G.apariencia == Scr.SMB2:
		if G.jugador == 0.0:
			match G.powerup:
				Scr.cs_small:
					return null  # ORIG-BUG: spr_SMB2_mario_small_duck is not a resource in the original project (undefined variable in GML)
				Scr.cs_big:
					return A.spr_SMB2_mario_big_duck
				Scr.cs_fire:
					return null  # ORIG-BUG: spr_SMB2_mario_fire_duck is not a resource in the original project (undefined variable in GML)
		elif G.jugador == 1.0:
			match G.powerup:
				Scr.cs_small:
					return null  # ORIG-BUG: spr_SMB2_luigi_small_duck is not a resource in the original project (undefined variable in GML)
				Scr.cs_big:
					return A.spr_SMB2_luigi_big_duck
				Scr.cs_fire:
					return null  # ORIG-BUG: spr_SMB2_luigi_fire_duck is not a resource in the original project (undefined variable in GML)
		elif G.jugador == 2.0:
			match G.powerup:
				Scr.cs_small:
					return null  # ORIG-BUG: spr_SMB2_toad_small_duck is not a resource in the original project (undefined variable in GML)
				Scr.cs_big:
					return A.spr_SMB2_toad_big_duck
				Scr.cs_fire:
					return null  # ORIG-BUG: spr_SMB2_toad_fire_duck is not a resource in the original project (undefined variable in GML)
		elif G.jugador == 3.0:
			match G.powerup:
				Scr.cs_small:
					return null  # ORIG-BUG: spr_SMB2_toadette_small_duck is not a resource in the original project (undefined variable in GML)
				Scr.cs_big:
					return A.spr_SMB2_toadette_big_duck
				Scr.cs_fire:
					return null  # ORIG-BUG: spr_SMB2_toadette_fire_duck is not a resource in the original project (undefined variable in GML)
	return null  # GML 走到结尾返回 undefined
