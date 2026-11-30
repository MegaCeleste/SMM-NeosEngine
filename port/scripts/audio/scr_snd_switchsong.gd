# from scripts/scr_snd_switchsong/scr_snd_switchsong.gml
# 第 3 批移植，已核对。
extends RefCounted


# from scripts/scr_snd_switchsong/scr_snd_switchsong.gml
static func scr_snd_switchsong(me: GMObject) -> Variant:
	match G.apariencia:
		Scr.SMB:
			return A.snd_SMB3_switchsong
		Scr.SMB3:
			return A.snd_SMB3_switchsong
		Scr.SMW:
			return A.snd_switchsong
		Scr.NSMBU:
			return A.snd_NSMBU_switchsong
	return null  # GML 走到结尾返回 undefined
