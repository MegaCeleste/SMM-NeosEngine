class_name LevelAudio
extends RefCounted
## Controls temporary level music and warnings.


static func start_p_switch(level: LevelManager) -> void:
	if level.switchon == 0.0:
		level.switchon = 1.0
		level.alarm[1] = 1.0
		GM.audio_stop_sound(Scr.scr_snd_switchsong(level))
		level.pswitch_music = GM.audio_play_sound(Scr.scr_snd_switchsong(level), 1.0, true)
		GM.audio_stop_sound(Scr.scr_snd_starman(level))
		GM.audio_stop_sound(A.snd_n64)
		GM.audio_stop_sound(Scr.scr_music_link(level))
	elif level.pswitch_music != A.snd_SMB_music_ground:
		GM.audio_sound_set_track_position(level.pswitch_music, 0.0)


static func stop_music(level: LevelManager) -> void:
	GM.audio_stop_sound(level.levelmusic)
	GM.audio_stop_sound(Scr.scr_snd_starman(level))
	GM.audio_stop_sound(A.snd_n64)
	GM.audio_stop_sound(Scr.scr_music_link(level))
	GM.audio_stop_sound(Scr.scr_snd_switchsong(level))


static func hurry_warning(level: LevelManager) -> void:
	if G.timer > 0.0 and G.timer < 101.0:
		GM.audio_stop_sound(Scr.scr_snd_hurryup(level))
		GM.audio_play_sound(Scr.scr_snd_hurryup(level), 1.0, false)



static func update_mix(level: LevelManager) -> void:
	var ducking: bool = (
		GM.audio_is_playing(A.snd_es_ahh) or GM.audio_is_playing(A.snd_es_ubsi)
		or GM.instance_exists(A.obj_panel_expand)
	)
	var temporary_volume: float = 0.2 if ducking else 1.0
	var music_volume: float = 0.0 if G.sounds_level == 1.0 else temporary_volume
	GM.audio_sound_gain(level.levelmusic, music_volume, 0.0)
	GM.audio_sound_gain(Scr.scr_snd_starman(level), temporary_volume, 0.0)
	GM.audio_sound_gain(Scr.scr_snd_switchsong(level), temporary_volume, 0.0)
