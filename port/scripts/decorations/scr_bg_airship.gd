# from scripts/scr_bg_airship/scr_bg_airship.gml
# 第 3 批移植，已核对。
extends RefCounted


# from scripts/scr_bg_airship/scr_bg_airship.gml
static func scr_bg_airship(me: GMObject) -> Variant:
	match G.apariencia:
		Scr.SMB:
			if G.modo_noche == 0.0:
				return A.bg_SMB_airship
			else:
				return A.bg_SMB_night_1
		Scr.SMB3:
			if G.modo_noche == 0.0:
				return A.bg_SMB3_airship
			else:
				return A.bg_SMB3_night_1
		Scr.SMW:
			if G.modo_noche == 0.0:
				return A.bg_airship
			else:
				return A.bg_night_1
		Scr.NSMBU:
			if G.modo_noche == 0.0:
				return A.bg_NSMBU_sky_0
			else:
				return A.bg_NSMBU_airship_night_0
		Scr.SMB2:
			if G.modo_noche == 0.0:
				return A.bg_SMB_airship
			else:
				return A.bg_SMB_night
		_:
			return A.bg_ground
	return null
