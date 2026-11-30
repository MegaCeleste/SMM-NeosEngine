# from scripts/scr_snd_sky/scr_snd_sky.gml
# 第 3 批移植，已核对。
extends RefCounted


# from scripts/scr_snd_sky/scr_snd_sky.gml
static func scr_snd_sky(me: GMObject) -> Variant:
	match G.apariencia:
		Scr.SMB:
			if G.modo_noche == 0.0:
				return A.snd_SMB_music_sky
			else:
				return A.snd_SMB_music_sky_night
		Scr.SMB3:
			if G.modo_noche == 0.0:
				return A.snd_SMB3_music_sky
			else:
				return A.snd_SMB3_music_sky_night
		Scr.SMW:
			if G.modo_noche == 0.0:
				return A.snd_music_sky
			else:
				return A.snd_music_sky_night
		Scr.NSMBU:
			if G.modo_noche == 0.0:
				return A.snd_NSMBU_music_sky
			else:
				return A.snd_NSMBU_music_sky_night
	return null
