# from scripts/scr_snd_switchalert/scr_snd_switchalert.gml
# 第 2 批移植，已核对。
extends RefCounted


# from scripts/scr_snd_switchalert/scr_snd_switchalert.gml
static func scr_snd_switchalert(me: GMObject) -> Variant:
	match G.apariencia:
		Scr.SMB:
			return A.snd_switchalert
		Scr.SMB3:
			return A.snd_switchalert
		Scr.SMW:
			return A.snd_switchalert
		Scr.NSMBU:
			return A.snd_NSMBU_switchalert
	return null  # GML 走到结尾返回 undefined
