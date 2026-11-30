extends RefCounted


# from scripts/scr_snd_bump/scr_snd_bump.gml
static func scr_snd_bump(me: GMObject) -> Variant:
	match G.apariencia:
		Scr.SMB:
			return A.snd_SMB3_bump
		Scr.SMB3:
			return A.snd_SMB3_bump
		Scr.SMW:
			return A.snd_bump
		Scr.NSMBU:
			return A.snd_NSMBU_bump
	return null  # GML 走到结尾返回 undefined
