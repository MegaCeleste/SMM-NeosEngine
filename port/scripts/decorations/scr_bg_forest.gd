# from scripts/scr_bg_forest/scr_bg_forest.gml
# 第 3 批移植，已核对。
extends RefCounted


# from scripts/scr_bg_forest/scr_bg_forest.gml
static func scr_bg_forest(me: GMObject) -> Variant:
	match G.apariencia:
		Scr.SMB:
			if G.modo_noche == 0.0:
				return A.bg_SMB_forest
			else:
				return A.bg_SMB_night_1
		Scr.SMB3:
			if G.modo_noche == 0.0:
				return A.bg_SMB3_forest
			else:
				return A.bg_SMB3_night_1
		Scr.SMW:
			if G.modo_noche == 0.0:
				return A.bg_forest
			else:
				return A.bg_night_1
		Scr.NSMBU:
			if G.modo_noche == 0.0:
				return A.bg_NSMBU_forest_1
			else:
				return A.bg_NSMBU_night
		Scr.SMB2:
			if G.modo_noche == 0.0:
				return A.bg_SMB_forest
			else:
				return A.bg_SMB_night
		_:
			return A.bg_ground
	return null
