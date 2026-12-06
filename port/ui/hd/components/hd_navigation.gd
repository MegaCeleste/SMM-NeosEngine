class_name HdNavigation
extends RefCounted
## Room changes triggered by the vector menus, deferred to the deterministic game tick.


static func stop_menu_music() -> void:
	var sounds: Array[int] = [
		A.snd_titlemusic, A.snd_titlemusic_modern, A.snd_titlemusic_night, A.snd_titlemusic_smw,
		A.snd_music_mario_land, A.snd_SMB_master_sword, A.snd_SMB_master_sword_underground,
		A.snd_SMB_master_sword_castle,
	]
	for sound: int in sounds:
		GM.audio_stop_sound(sound)
	for creator: GMObject in GM.with_list(A.obj_creator_jugar_editar):
		if creator.music_editor != null:
			GM.audio_stop_sound(creator.music_editor)
	Scr.scr_stop_effect_sounds(null)


static func go_to_room(room: int) -> void:
	stop_menu_music()
	GM.run_at_next_tick(GM.room_goto.bind(room))


static func profile_name() -> String:
	if G.config.is_guest:
		return Locale.tr_key(&"main_menu.guest_name")
	return G.config.profile_author
