# 第 3 批移植，已核对。
extends RefCounted


# from scripts/scr_swim/scr_swim.gml
static func scr_swim(me: GMObject) -> Variant:
	match G.apariencia:
		Scr.SMB:
			return A.snd_step_enemy
		Scr.SMB3:
			return A.snd_step_enemy
		Scr.SMW:
			return A.snd_swim
		Scr.NSMBU:
			return A.snd_NSMBU_swim
	return null  # GML 走到结尾返回 undefined
