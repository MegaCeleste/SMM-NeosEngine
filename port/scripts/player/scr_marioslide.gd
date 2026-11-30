# 第 4 批移植，已核对。
extends RefCounted


# from scripts/scr_marioslide/scr_marioslide.gml
static func scr_marioslide(me: GMObject):
	if G.apariencia == Scr.SMB3:
		if G.jugador == 0.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_SMB3_mario_small_slide
				Scr.cs_big:
					return A.spr_SMB3_mario_big_slide
				Scr.cs_fire:
					return A.spr_SMB3_mario_fire_slide
				Scr.cs_racoon:
					return A.spr_SMB3_mario_raccoon_slide
		elif G.jugador == 1.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_SMB3_luigi_small_slide
				Scr.cs_big:
					return A.spr_SMB3_luigi_big_slide
				Scr.cs_fire:
					return A.spr_SMB3_luigi_fire_slide
				Scr.cs_racoon:
					return A.spr_SMB3_luigi_raccoon_slide
		elif G.jugador == 2.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_SMB3_toad_small_slide
				Scr.cs_big:
					return A.spr_SMB3_toad_big_slide
				Scr.cs_fire:
					return A.spr_SMB3_toad_fire_slide
				Scr.cs_racoon:
					return A.spr_SMB3_toad_raccoon_slide
		elif G.jugador == 3.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_SMB3_toadette_small_slide
				Scr.cs_big:
					return A.spr_SMB3_toadette_big_slide
				Scr.cs_fire:
					return A.spr_SMB3_toadette_fire_slide
				Scr.cs_racoon:
					return A.spr_SMB3_toadette_raccoon_slide
	elif G.apariencia == Scr.SMW:
		if G.jugador == 0.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_mario_small_slide
				Scr.cs_big:
					return A.spr_mario_big_slide
				Scr.cs_fire:
					return A.spr_mario_fire_slide
				Scr.cs_hero:
					return A.spr_mario_big_slide
		elif G.jugador == 1.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_luigi_small_slide
				Scr.cs_big:
					return A.spr_luigi_big_slide
				Scr.cs_fire:
					return A.spr_luigi_fire_slide
				Scr.cs_hero:
					return A.spr_luigi_big_slide
		elif G.jugador == 2.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_toad_small_slide
				Scr.cs_big:
					return A.spr_toad_big_slide
				Scr.cs_fire:
					return A.spr_toad_fire_slide
				Scr.cs_hero:
					return A.spr_toad_big_slide
		elif G.jugador == 3.0:
			match G.powerup:
				Scr.cs_small:
					return A.spr_toadette_small_slide
				Scr.cs_big:
					return A.spr_toadette_big_slide
				Scr.cs_fire:
					return A.spr_toadette_fire_slide
				Scr.cs_hero:
					return A.spr_toadette_big_slide
