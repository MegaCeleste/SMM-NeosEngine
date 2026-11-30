# 第 4 批移植，已核对。
extends RefCounted


# from scripts/scr_mario_drybones_goal/scr_mario_drybones_goal.gml
static func scr_mario_drybones_goal(me: GMObject):
	if G.jugador == 0.0:
		match G.powerup:
			Scr.cs_small:
				return A.spr_mario_small_drybones_goal
			Scr.cs_big:
				return A.spr_mario_big_drybones_goal
			Scr.cs_fire:
				return A.spr_mario_fire_drybones_goal
			Scr.cs_hero:
				return A.spr_mario_big_drybones_goal
	elif G.jugador == 1.0:
		match G.powerup:
			Scr.cs_small:
				return A.spr_luigi_small_drybones_goal
			Scr.cs_big:
				return A.spr_luigi_big_drybones_goal
			Scr.cs_fire:
				return A.spr_luigi_fire_drybones_goal
			Scr.cs_hero:
				return A.spr_luigi_big_drybones_goal
	elif G.jugador == 2.0:
		match G.powerup:
			Scr.cs_small:
				return A.spr_toad_small_drybones_goal
			Scr.cs_big:
				return A.spr_toad_big_drybones_goal
			Scr.cs_fire:
				return A.spr_toad_fire_drybones_goal
			Scr.cs_hero:
				return A.spr_toad_big_drybones_goal
	elif G.jugador == 3.0:
		match G.powerup:
			Scr.cs_small:
				return A.spr_toadette_small_drybones_goal
			Scr.cs_big:
				return A.spr_toadette_big_drybones_goal
			Scr.cs_fire:
				return A.spr_toadette_fire_drybones_goal
			Scr.cs_hero:
				return A.spr_toadette_big_drybones_goal
