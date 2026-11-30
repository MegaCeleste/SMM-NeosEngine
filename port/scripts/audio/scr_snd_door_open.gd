# 第 7 批移植，已核对。
extends RefCounted


# from scripts/scr_snd_door_open/scr_snd_door_open.gml
static func scr_snd_door_open(me: GMObject) -> Variant:
	match G.apariencia:
		Scr.SMB:
			return A.snd_SMB3_door_open
		Scr.SMB3:
			return A.snd_SMB3_door_open
		Scr.SMW:
			return A.snd_door
		Scr.NSMBU:
			return A.snd_NSMBU_door_open
	return null
