# from scripts/scr_snd_fireball/scr_snd_fireball.gml
# 第 5 批移植，已核对。
extends RefCounted


# from scripts/scr_snd_fireball/scr_snd_fireball.gml
static func scr_snd_fireball(me: GMObject) -> Variant:
	match G.apariencia:
		Scr.SMB:
			if G.powerup == Scr.cs_superball:
				return A.snd_SMB_superball
			else:
				return A.snd_SMB_fireball
		Scr.SMB3:
			return A.snd_SMB3_fireball
		Scr.SMW:
			return A.snd_fireball
		Scr.NSMBU:
			return A.snd_NSMBU_fireball
	return null  # GML 走到结尾返回 undefined
