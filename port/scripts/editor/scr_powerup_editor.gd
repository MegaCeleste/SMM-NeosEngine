# 第 4 批移植，已核对。
extends RefCounted


# from scripts/scr_powerup_editor/scr_powerup_editor.gml
static func scr_powerup_editor(me: GMObject, argument0 = null):
	match argument0:
		0.0:
			return 0.0
		1.0:
			return 1.0
		2.0:
			return 2.0
		3.0:
			match G.apariencia:
				Scr.SMB:
					return -77.0
				Scr.SMB3:
					return -39.0
				Scr.SMW:
					return 3.0
				Scr.NSMBU:
					return -30.0
		4.0:
			match G.apariencia:
				Scr.SMB:
					return -78.0
				Scr.SMB3:
					return -29.0
				Scr.SMW:
					return -82.0
				Scr.NSMBU:
					return -43.0
		5.0:
			match G.apariencia:
				Scr.SMB:
					return -78.0
				Scr.SMB3:
					return -46.0
				Scr.SMW:
					return -82.0
				Scr.NSMBU:
					return -38.0
		6.0:
			match G.apariencia:
				Scr.SMB:
					return -50.0
				Scr.SMB3:
					return -29.0
				Scr.SMW:
					return -82.0
				Scr.NSMBU:
					return -43.0
		7.0:
			match G.apariencia:
				Scr.SMB:
					return -85.0
				Scr.SMB3:
					return -29.0
				Scr.SMW:
					return -82.0
				Scr.NSMBU:
					return -43.0
		8.0:
			match G.apariencia:
				Scr.SMB:
					return PowerupDef.SMB2_CODE
				Scr.SMB3:
					return -29.0
				Scr.SMW:
					return -82.0
				Scr.NSMBU:
					return -43.0
