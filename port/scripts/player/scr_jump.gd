# 第 3 批移植，已核对。
extends RefCounted


# from scripts/scr_jump/scr_jump.gml
static func scr_jump(me: GMObject) -> Variant:
	if G.apariencia == Scr.SMB:
		match G.powerup:
			Scr.cs_big:
				return A.snd_SMB_bigjump
			Scr.cs_fire:
				return A.snd_SMB_bigjump
			Scr.cs_superball:
				return A.snd_SMB_jump_superflower
			Scr.cs_mega:
				return A.snd_SMB_jump_supermushroom
			Scr.cs_hen:
				return A.snd_SMB_hen_jump
			Scr.cs_link:
				return A.snd_SMB_link_jump
			_:
				return A.snd_SMB_smalljump
	elif G.apariencia == Scr.SMB3:
		return A.snd_SMB3_jump
	elif G.apariencia == Scr.SMW:
		return A.snd_jump
	elif G.apariencia == Scr.NSMBU:
		return A.snd_NSMBU_jump
	return null  # GML 走到结尾返回 undefined
