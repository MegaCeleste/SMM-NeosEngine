extends "res://objects/bosses/obj_bowser_dead_castle.gd"


# from objects/obj_bowserjr_dead_castle/Alarm_0.gml
func _alarm_0() -> void:
	match G.apariencia:
		Scr.SMB:
			sprite_index = A.spr_SMB_bowserjr_walk
		Scr.SMB3:
			sprite_index = A.spr_SMB3_bowserjr_walk
		Scr.SMW:
			sprite_index = A.spr_bowserjr_walk
		Scr.NSMBU:
			sprite_index = A.spr_NSMBU_bowserjr_walk
	if G.apariencia == Scr.NSMBU:
		image_speed = 1.0
		GM.audio_stop_sound(A.snd_NSMBU_bowser_castle1)
		GM.audio_play_sound(A.snd_NSMBU_bowser_castle1, 0.0, false)
	else:
		image_speed = 0.15


# from objects/obj_bowserjr_dead_castle/Alarm_1.gml
func _alarm_1() -> void:
	gravity = 0.2
	match G.apariencia:
		Scr.SMB:
			GM.audio_stop_sound(A.snd_SMB_bowser_dead)
			GM.audio_play_sound(A.snd_SMB_bowser_dead, 0.0, false)
		Scr.SMB3:
			GM.audio_stop_sound(A.snd_SMB_bowser_dead)
			GM.audio_play_sound(A.snd_SMB_bowser_dead, 0.0, false)
		Scr.SMW:
			GM.audio_stop_sound(A.snd_enemy_fall_castle)
			GM.audio_play_sound(A.snd_enemy_fall_castle, 0.0, false)
		Scr.NSMBU:
			GM.audio_stop_sound(A.snd_NSMBU_bowser_castle2)
			GM.audio_play_sound(A.snd_NSMBU_bowser_castle2, 0.0, false)
