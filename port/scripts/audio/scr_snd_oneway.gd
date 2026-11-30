# 第 4 批移植，已核对。
extends RefCounted


# from scripts/scr_snd_oneway/scr_snd_oneway.gml
static func scr_snd_oneway(me: GMObject) -> Variant:
	match G.apariencia:
		Scr.SMB:
			return A.snd_SMB3_oneway
		Scr.SMB3:
			return A.snd_SMB3_oneway
		Scr.SMW:
			return A.snd_oneway
		Scr.NSMBU:
			return A.snd_NSMBU_oneway
	return null
