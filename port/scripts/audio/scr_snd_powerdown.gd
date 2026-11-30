# 第 3 批移植，已核对。
extends RefCounted


# from scripts/scr_snd_powerdown/scr_snd_powerdown.gml
static func scr_snd_powerdown(me: GMObject) -> Variant:
	match G.apariencia:
		Scr.SMB:
			return A.snd_SMB3_powerdown
		Scr.SMB3:
			if G.powerup == Scr.cs_frog:
				return A.snd_helmet_remove
			else:
				return A.snd_SMB3_powerdown
		Scr.SMW:
			return A.snd_warp
		Scr.NSMBU:
			return A.snd_NSMBU_powerdown
	return null  # GML 走到结尾返回 undefined
