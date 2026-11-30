# 第 4 批移植，已核对。
extends RefCounted


# from scripts/scr_mario_yoshi_crouch/scr_mario_yoshi_crouch.gml
static func scr_mario_yoshi_crouch(me: GMObject):
	if G.jugador == 0.0:
		match G.powerup:
			Scr.cs_small:
				return A.spr_mario_small_yoshi_crouch
			Scr.cs_big:
				return A.spr_mario_big_yoshi_crouch
			Scr.cs_fire:
				return A.spr_mario_fire_yoshi_crouch
			Scr.cs_hero:
				return A.spr_mario_big_yoshi_crouch
			Scr.cs_pballoon:
				return A.spr_mario_pballon_idle
	elif G.jugador == 1.0:
		match G.powerup:
			Scr.cs_small:
				return A.spr_luigi_small_yoshi_crouch
			Scr.cs_big:
				return A.spr_luigi_big_yoshi_crouch
			Scr.cs_fire:
				return A.spr_luigi_fire_yoshi_crouch
			Scr.cs_hero:
				return A.spr_luigi_big_yoshi_crouch
			Scr.cs_pballoon:
				return A.spr_luigi_pballon_idle
	elif G.jugador == 2.0:
		match G.powerup:
			Scr.cs_small:
				return A.spr_toad_small_yoshi_crouch
			Scr.cs_big:
				return A.spr_toad_big_yoshi_crouch
			Scr.cs_fire:
				return A.spr_toad_fire_yoshi_crouch
			Scr.cs_hero:
				return A.spr_toad_big_yoshi_crouch
			Scr.cs_pballoon:
				return A.spr_toad_pballon_idle
	elif G.jugador == 3.0:
		match G.powerup:
			Scr.cs_small:
				return A.spr_toadette_small_yoshi_crouch
			Scr.cs_big:
				return A.spr_toadette_big_yoshi_crouch
			Scr.cs_fire:
				return A.spr_toadette_fire_yoshi_crouch
			Scr.cs_hero:
				return A.spr_toadette_big_yoshi_crouch
			Scr.cs_pballoon:
				return A.spr_toadette_pballon_idle
