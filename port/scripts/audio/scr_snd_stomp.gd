extends RefCounted


# from scripts/scr_snd_stomp/scr_snd_stomp.gml
static func scr_snd_stomp(me: GMObject) -> Variant:
	match G.apariencia:
		Scr.SMB:
			return A.snd_step_enemy
		Scr.SMB3:
			return A.snd_step_enemy
		Scr.SMW:
			return A.snd_stomp
		Scr.NSMBU:
			return A.snd_NSMBU_stomp
	return null  # GML 走到结尾返回 undefined
