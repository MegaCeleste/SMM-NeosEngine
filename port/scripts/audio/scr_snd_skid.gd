# 第 3 批移植，已核对。
extends RefCounted


# from scripts/scr_snd_skid/scr_snd_skid.gml
static func scr_snd_skid(me: GMObject) -> Variant:
	match G.apariencia:
		Scr.SMB:
			return A.snd_SMB3_skid
		Scr.SMB3:
			return A.snd_SMB3_skid
		Scr.SMW:
			return A.snd_skid
		Scr.NSMBU:
			return A.snd_NSMBU_skid
	return null  # GML 走到结尾返回 undefined
