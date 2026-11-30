# 第 7 批移植，已核对。
extends RefCounted


# from scripts/scr_snd_getcheckpoint/scr_snd_getcheckpoint.gml
static func scr_snd_getcheckpoint(me: GMObject) -> Variant:
	match G.apariencia:
		Scr.SMB:
			return A.snd_SMB3_whistle
		Scr.SMB3:
			return A.snd_SMB3_whistle
		Scr.SMW:
			return A.snd_whistle
		Scr.NSMBU:
			return A.snd_NSMBU_whistle
	return null
