# 第 3 批移植，已核对。
extends RefCounted


# from scripts/scr_snd_dead/scr_snd_dead.gml
static func scr_snd_dead(me: GMObject) -> Variant:
	match G.apariencia:
		Scr.SMB:
			if G.powerup == Scr.cs_link:
				return A.snd_SMB_link_dead
			elif G.powerup == Scr.cs_superball:
				return A.snd_SMB_superball_dead
			else:
				return A.snd_SMB_dead
		Scr.SMB3:
			return A.snd_SMB3_dead
		Scr.SMW:
			return A.snd_dead
		Scr.NSMBU:
			return A.snd_NSMBU_dead
	return null  # GML 走到结尾返回 undefined
