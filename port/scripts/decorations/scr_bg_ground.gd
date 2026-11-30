# from scripts/scr_bg_ground/scr_bg_ground.gml
# 第 3 批移植，已核对。
extends RefCounted


# from scripts/scr_bg_ground/scr_bg_ground.gml
static func scr_bg_ground(me: GMObject) -> Variant:
	match G.apariencia:
		Scr.SMB:
			if G.modo_noche == 0.0:
				return A.bg_SMB_ground
			else:
				return A.bg_SMB_night_1
		Scr.SMB3:
			if G.modo_noche == 0.0:
				return A.bg_SMB3_ground
			else:
				return A.bg_SMB3_night_1
		Scr.SMW:
			if G.modo_noche == 0.0:
				return A.bg_ground
			else:
				return A.bg_night_1
		Scr.NSMBU:
			if G.modo_noche == 0.0:
				return A.bg_NSMBU_overworld_0
			else:
				return A.bg_NSMBU_night
		Scr.SMB2:
			if G.modo_noche == 0.0:
				return A.bg_SMB_ground
			else:
				return A.bg_SMB_night_1
		_:
			return A.bg_ground
	return null
