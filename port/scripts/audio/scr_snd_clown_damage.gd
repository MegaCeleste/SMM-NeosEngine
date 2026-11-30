# 第 7 批移植，已核对。
extends RefCounted


# from scripts/scr_snd_clown_damage/scr_snd_clown_damage.gml
static func scr_snd_clown_damage(me: GMObject) -> Variant:
	match G.apariencia:
		Scr.SMB:
			return A.snd_SMB3_clown_damage
		Scr.SMB3:
			return A.snd_SMB3_clown_damage
		Scr.SMW:
			return A.snd_clown_damage
		Scr.NSMBU:
			return A.snd_clown_damage
	return null
