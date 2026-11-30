# from scripts/scr_snd_beach/scr_snd_beach.gml
# 第 3 批移植，已核对。
extends RefCounted


# from scripts/scr_snd_beach/scr_snd_beach.gml
static func scr_snd_beach(me: GMObject) -> Variant:
	match G.apariencia:
		Scr.SMB:
			if G.modo_noche == 0.0:
				return A.snd_SMB_music_ground
			else:
				return A.snd_SMB_music_ground_night
		Scr.SMB3:
			if G.modo_noche == 0.0:
				return A.snd_SMB3_music_beach
			else:
				return A.snd_SMB3_music_ground_night
		Scr.SMW:
			if G.modo_noche == 0.0:
				return A.snd_music_beach
			else:
				return A.snd_music_beach_night
		Scr.NSMBU:
			if G.modo_noche == 0.0:
				return A.snd_NSMBU_music_beach
			else:
				return A.snd_NSMBU_music_overworld_night
	return null
