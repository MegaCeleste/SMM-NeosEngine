# from scripts/scr_snd_spring/scr_snd_spring.gml
# 第 5 批移植，已核对。
extends RefCounted


# from scripts/scr_snd_spring/scr_snd_spring.gml
static func scr_snd_spring(me: GMObject) -> Variant:
	match G.apariencia:
		Scr.SMB:
			return A.snd_SMB3_spring
		Scr.SMB3:
			return A.snd_SMB3_spring
		Scr.SMW:
			return A.snd_spring
		Scr.NSMBU:
			return A.snd_NSMBU_spring
	return null  # GML 走到结尾返回 undefined
