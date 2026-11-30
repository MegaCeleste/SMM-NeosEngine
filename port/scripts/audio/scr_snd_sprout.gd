# from scripts/scr_snd_sprout/scr_snd_sprout.gml
# 第 3 批移植，已核对。
extends RefCounted


# from scripts/scr_snd_sprout/scr_snd_sprout.gml
static func scr_snd_sprout(me: GMObject) -> Variant:
	match G.apariencia:
		Scr.SMB:
			return A.snd_SMB3_sprout
		Scr.SMB3:
			return A.snd_SMB3_sprout
		Scr.SMW:
			return A.snd_sprout
		Scr.NSMBU:
			return A.snd_NSMBU_sprout
	return null  # GML 走到结尾返回 undefined
