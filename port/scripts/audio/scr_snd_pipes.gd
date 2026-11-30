# 第 4 批移植，已核对。
extends RefCounted


# from scripts/scr_snd_pipes/scr_snd_pipes.gml
static func scr_snd_pipes(me: GMObject):
	match G.apariencia:
		Scr.SMB:
			return A.snd_SMB3_powerdown
		Scr.SMB3:
			return A.snd_SMB3_powerdown
		Scr.SMW:
			return A.snd_warp
		Scr.NSMBU:
			return A.snd_SMB3_powerdown
