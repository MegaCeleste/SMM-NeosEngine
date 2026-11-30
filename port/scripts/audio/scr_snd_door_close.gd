# 第 7 批移植，已核对。
extends RefCounted


# from scripts/scr_snd_door_close/scr_snd_door_close.gml
static func scr_snd_door_close(me: GMObject) -> Variant:
	match G.apariencia:
		Scr.SMB:
			return A.snd_SMB3_door_close
		Scr.SMB3:
			return A.snd_SMB3_door_close
		Scr.SMW:
			return A.snd_door_close
		Scr.NSMBU:
			return A.snd_NSMBU_door_close
	return null
