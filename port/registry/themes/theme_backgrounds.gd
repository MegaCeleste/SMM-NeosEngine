extends RefCounted
## Original layer assignments used by both editor previews and level loaders.


static func ground(owner: GMObject, _imported: bool) -> void:
	if G.apariencia == Scr.NSMBU and G.modo_noche == 0.0:
		Scr.__background_set(owner, Scr.e__BG.Index, 0.0, A.bg_NSMBU_overworld_0)
		Scr.__background_set(owner, Scr.e__BG.Index, 1.0, A.bg_NSMBU_overworld_1)
		Scr.__background_set(owner, Scr.e__BG.Index, 2.0, A.bg_NSMBU_overworld_2)
		Scr.__background_set(owner, Scr.e__BG.Index, 3.0, A.bg_NSMBU_overworld_3)
		Scr.__background_set(owner, Scr.e__BG.Index, 4.0, A.bg_NSMBU_overworld_4)
		Scr.__background_set(owner, Scr.e__BG.Index, 5.0, A.bg_NSMBU_overworld_5)
		Scr.__background_set(owner, Scr.e__BG.Index, 7.0, A.bg_NSMBU_overworld_6)
		Scr.__background_set(owner, Scr.e__BG.Visible, 1.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.Visible, 2.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.Visible, 3.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.Visible, 4.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.Visible, 5.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.Visible, 7.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.HTiled, 3.0, GM.c_black)
	else:
		Scr.__background_set(owner, Scr.e__BG.Index, 0.0, Scr.scr_bg_ground(owner))


static func underground(owner: GMObject, _imported: bool) -> void:
	Scr.__background_set(owner, Scr.e__BG.Index, 0.0, Scr.scr_bg_underground(owner))


static func castle(owner: GMObject, _imported: bool) -> void:
	if G.apariencia == Scr.NSMBU and G.modo_noche == 0.0:
		Scr.__background_set(owner, Scr.e__BG.Index, 0.0, A.bg_NSMBU_castle_1)
		Scr.__background_set(owner, Scr.e__BG.Index, 1.0, A.bg_NSMBU_castle_2)
		Scr.__background_set(owner, Scr.e__BG.Index, 2.0, A.bg_NSMBU_castle_3)
		Scr.__background_set(owner, Scr.e__BG.Visible, 1.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.Visible, 2.0, 1.0)
	else:
		Scr.__background_set(owner, Scr.e__BG.Index, 0.0, Scr.scr_bg_castle(owner))


static func underwater(owner: GMObject, _imported: bool) -> void:
	Scr.__background_set(owner, Scr.e__BG.Index, 0.0, Scr.scr_bg_underwater(owner))


static func ghost(owner: GMObject, _imported: bool) -> void:
	if G.apariencia == Scr.NSMBU:
		if G.modo_noche == 0.0:
			Scr.__background_set(owner, Scr.e__BG.Index, 0.0, A.bg_NSMBU_ghost_house_1)
			Scr.__background_set(owner, Scr.e__BG.Index, 1.0, A.bg_NSMBU_ghost_house_2)
			Scr.__background_set(owner, Scr.e__BG.Visible, 1.0, 1.0)
		else:
			Scr.__background_set(owner, Scr.e__BG.Index, 0.0, Scr.scr_bg_ghost_house(owner))
	else:
		Scr.__background_set(owner, Scr.e__BG.Index, 0.0, Scr.scr_bg_ghost_house(owner))


static func airship(owner: GMObject, _imported: bool) -> void:
	if G.apariencia == Scr.NSMBU:
		if G.modo_noche == 0.0:
			Scr.__background_set(owner, Scr.e__BG.Index, 0.0, A.bg_NSMBU_airship_0)
			Scr.__background_set(owner, Scr.e__BG.Index, 1.0, A.bg_NSMBU_airship_1)
			Scr.__background_set(owner, Scr.e__BG.Index, 2.0, A.bg_NSMBU_airship_2)
			Scr.__background_set(owner, Scr.e__BG.Index, 3.0, A.bg_NSMBU_airship_3)
			Scr.__background_set(owner, Scr.e__BG.Index, 4.0, A.bg_NSMBU_airship_4)
			Scr.__background_set(owner, Scr.e__BG.Index, 5.0, A.bg_NSMBU_airship_5)
			Scr.__background_set(owner, Scr.e__BG.Index, 7.0, A.bg_NSMBU_airship_6)
			Scr.__background_set(owner, Scr.e__BG.Visible, 4.0, 1.0)
			Scr.__background_set(owner, Scr.e__BG.Visible, 5.0, 1.0)
			Scr.__background_set(owner, Scr.e__BG.Visible, 7.0, 1.0)
		else:
			Scr.__background_set(owner, Scr.e__BG.Index, 0.0, A.bg_NSMBU_airship_night_0)
			Scr.__background_set(owner, Scr.e__BG.Index, 1.0, A.bg_NSMBU_airship_night_1)
			Scr.__background_set(owner, Scr.e__BG.Index, 2.0, A.bg_NSMBU_airship_night_2)
			Scr.__background_set(owner, Scr.e__BG.Index, 3.0, A.bg_NSMBU_airship_night_3)
			Scr.__background_set(owner, Scr.e__BG.Index, 4.0, A.bg_NSMBU_airship_night_4)
			Scr.__background_set(owner, Scr.e__BG.Index, 5.0, A.bg_NSMBU_airship_night_5)
			Scr.__background_set(owner, Scr.e__BG.Index, 7.0, A.bg_NSMBU_airship_night_6)
		Scr.__background_set(owner, Scr.e__BG.Visible, 1.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.Visible, 2.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.Visible, 3.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.Visible, 4.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.Visible, 5.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.Visible, 7.0, 1.0)
	else:
		Scr.__background_set(owner, Scr.e__BG.Index, 0.0, Scr.scr_bg_airship(owner))


static func forest(owner: GMObject, _imported: bool) -> void:
	if G.apariencia == Scr.NSMBU and G.modo_noche == 0.0:
		Scr.__background_set(owner, Scr.e__BG.Index, 0.0, A.bg_NSMBU_forest_1)
		Scr.__background_set(owner, Scr.e__BG.Index, 1.0, A.bg_NSMBU_forest_2)
		Scr.__background_set(owner, Scr.e__BG.Index, 2.0, A.bg_NSMBU_forest_3)
		Scr.__background_set(owner, Scr.e__BG.Index, 3.0, A.bg_NSMBU_forest_4)
		Scr.__background_set(owner, Scr.e__BG.Index, 4.0, A.bg_NSMBU_forest_5)
		Scr.__background_set(owner, Scr.e__BG.Index, 5.0, A.bg_NSMBU_forest_6)
		Scr.__background_set(owner, Scr.e__BG.Index, 7.0, A.bg_NSMBU_forest_7)
		Scr.__background_set(owner, Scr.e__BG.Visible, 1.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.Visible, 2.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.Visible, 3.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.Visible, 4.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.Visible, 5.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.Visible, 7.0, 1.0)
	else:
		Scr.__background_set(owner, Scr.e__BG.Index, 0.0, Scr.scr_bg_forest(owner))


static func sky(owner: GMObject, _imported: bool) -> void:
	if G.apariencia == Scr.NSMBU and G.modo_noche == 0.0:
		Scr.__background_set(owner, Scr.e__BG.Index, 0.0, A.bg_NSMBU_sky_0)
		Scr.__background_set(owner, Scr.e__BG.Index, 1.0, A.bg_NSMBU_sky_1)
		Scr.__background_set(owner, Scr.e__BG.Index, 2.0, A.bg_NSMBU_sky_2)
		Scr.__background_set(owner, Scr.e__BG.Index, 3.0, A.bg_NSMBU_sky_3)
		Scr.__background_set(owner, Scr.e__BG.Index, 4.0, A.bg_NSMBU_sky_4)
		Scr.__background_set(owner, Scr.e__BG.Index, 5.0, A.bg_NSMBU_sky_5)
		Scr.__background_set(owner, Scr.e__BG.Index, 7.0, A.bg_NSMBU_sky_6)
		Scr.__background_set(owner, Scr.e__BG.Visible, 1.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.Visible, 2.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.Visible, 3.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.Visible, 4.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.Visible, 5.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.Visible, 7.0, 1.0)
	else:
		Scr.__background_set(owner, Scr.e__BG.Index, 0.0, Scr.scr_bg_sky(owner))


static func desert(owner: GMObject, _imported: bool) -> void:
	if G.apariencia == Scr.NSMBU and G.modo_noche == 0.0:
		Scr.__background_set(owner, Scr.e__BG.Index, 0.0, A.bg_NSMBU_desert_1)
		Scr.__background_set(owner, Scr.e__BG.Index, 1.0, A.bg_NSMBU_desert_2)
		Scr.__background_set(owner, Scr.e__BG.Index, 2.0, A.bg_NSMBU_desert_3)
		Scr.__background_set(owner, Scr.e__BG.Index, 3.0, A.bg_NSMBU_desert_4)
		Scr.__background_set(owner, Scr.e__BG.Index, 4.0, A.bg_NSMBU_desert_5)
		Scr.__background_set(owner, Scr.e__BG.Visible, 1.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.Visible, 2.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.Visible, 3.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.Visible, 4.0, 1.0)
	else:
		Scr.__background_set(owner, Scr.e__BG.Index, 0.0, Scr.scr_bg_desert(owner))


static func snow(owner: GMObject, imported: bool) -> void:
	if G.apariencia == Scr.NSMBU:
		if G.modo_noche == 0.0:
			Scr.__background_set(owner, Scr.e__BG.Index, 0.0, A.bg_NSMBU_snow_0)
			Scr.__background_set(owner, Scr.e__BG.Index, 1.0, A.bg_NSMBU_snow_1)
			Scr.__background_set(owner, Scr.e__BG.Index, 2.0, A.bg_NSMBU_snow_2)
			Scr.__background_set(owner, Scr.e__BG.Index, 3.0, A.bg_NSMBU_snow_3)
			Scr.__background_set(owner, Scr.e__BG.Index, 4.0, A.bg_NSMBU_snow_4)
			Scr.__background_set(owner, Scr.e__BG.Index, 5.0, A.bg_NSMBU_snow_5)
			Scr.__background_set(owner, Scr.e__BG.Visible, 4.0, 1.0)
			Scr.__background_set(owner, Scr.e__BG.Visible, 5.0, 1.0)
			if imported:
				Scr.__background_set(owner, Scr.e__BG.Visible, 6.0, 1.0)
		else:
			Scr.__background_set(owner, Scr.e__BG.Index, 0.0, A.bg_NSMBU_snow_night_1)
			Scr.__background_set(owner, Scr.e__BG.Index, 1.0, A.bg_NSMBU_snow_night_2)
			Scr.__background_set(owner, Scr.e__BG.Index, 2.0, A.bg_NSMBU_snow_night_3)
			Scr.__background_set(owner, Scr.e__BG.Index, 3.0, A.bg_NSMBU_snow_night_4)
			Scr.__background_set(owner, Scr.e__BG.Index, 4.0, A.bg_NSMBU_snow_night_5)
		Scr.__background_set(owner, Scr.e__BG.Visible, 1.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.Visible, 2.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.Visible, 3.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.Visible, 4.0, 1.0)
	else:
		Scr.__background_set(owner, Scr.e__BG.Index, 0.0, Scr.scr_bg_snow(owner))


static func fall(owner: GMObject, _imported: bool) -> void:
	if G.apariencia == Scr.NSMBU and G.modo_noche == 0.0:
		Scr.__background_set(owner, Scr.e__BG.Index, 0.0, A.bg_NSMBU_autumn_1)
		Scr.__background_set(owner, Scr.e__BG.Index, 1.0, A.bg_NSMBU_autumn_2)
		Scr.__background_set(owner, Scr.e__BG.Index, 2.0, A.bg_NSMBU_autumn_3)
		Scr.__background_set(owner, Scr.e__BG.Index, 3.0, A.bg_NSMBU_autumn_4)
		Scr.__background_set(owner, Scr.e__BG.Visible, 1.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.Visible, 2.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.Visible, 3.0, 1.0)
	else:
		Scr.__background_set(owner, Scr.e__BG.Index, 0.0, Scr.scr_bg_fall(owner))


static func beach(owner: GMObject, _imported: bool) -> void:
	if G.apariencia == Scr.NSMBU and G.modo_noche == 0.0:
		Scr.__background_set(owner, Scr.e__BG.Index, 0.0, A.bg_NSMBU_beach_0)
		Scr.__background_set(owner, Scr.e__BG.Index, 1.0, A.bg_NSMBU_beach_1)
		Scr.__background_set(owner, Scr.e__BG.Index, 2.0, A.bg_NSMBU_beach_2)
		Scr.__background_set(owner, Scr.e__BG.Index, 3.0, A.bg_NSMBU_beach_3)
		Scr.__background_set(owner, Scr.e__BG.Index, 4.0, A.bg_NSMBU_beach_4)
		Scr.__background_set(owner, Scr.e__BG.Index, 5.0, A.bg_NSMBU_beach_5)
		Scr.__background_set(owner, Scr.e__BG.Visible, 1.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.Visible, 2.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.Visible, 3.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.Visible, 4.0, 1.0)
		Scr.__background_set(owner, Scr.e__BG.Visible, 5.0, 1.0)
	else:
		Scr.__background_set(owner, Scr.e__BG.Index, 0.0, Scr.scr_bg_beach(owner))


static func mountain(owner: GMObject, _imported: bool) -> void:
	if G.apariencia == Scr.NSMBU:
		if G.modo_noche == 0.0:
			Scr.__background_set(owner, Scr.e__BG.Index, 0.0, A.bg_NSMBU_mountain_0)
			Scr.__background_set(owner, Scr.e__BG.Index, 1.0, A.bg_NSMBU_mountain_1)
			Scr.__background_set(owner, Scr.e__BG.Index, 2.0, A.bg_NSMBU_mountain_2)
			Scr.__background_set(owner, Scr.e__BG.Index, 3.0, A.bg_NSMBU_mountain_3)
			Scr.__background_set(owner, Scr.e__BG.Index, 4.0, A.bg_NSMBU_mountain_4)
			Scr.__background_set(owner, Scr.e__BG.Visible, 1.0, 1.0)
			Scr.__background_set(owner, Scr.e__BG.Visible, 2.0, 1.0)
			Scr.__background_set(owner, Scr.e__BG.Visible, 3.0, 1.0)
			Scr.__background_set(owner, Scr.e__BG.Visible, 4.0, 1.0)
		else:
			Scr.__background_set(owner, Scr.e__BG.Index, 0.0, A.bg_NSMBU_volcano_0)
			Scr.__background_set(owner, Scr.e__BG.Index, 1.0, A.bg_NSMBU_volcano_1)
			Scr.__background_set(owner, Scr.e__BG.Index, 2.0, A.bg_NSMBU_volcano_2)
			Scr.__background_set(owner, Scr.e__BG.Index, 3.0, A.bg_NSMBU_volcano_3)
			Scr.__background_set(owner, Scr.e__BG.Index, 4.0, A.bg_NSMBU_volcano_4)
			Scr.__background_set(owner, Scr.e__BG.Index, 5.0, A.bg_NSMBU_volcano_5)
			Scr.__background_set(owner, Scr.e__BG.Index, 7.0, A.bg_NSMBU_volcano_6)
			Scr.__background_set(owner, Scr.e__BG.Visible, 1.0, 1.0)
			Scr.__background_set(owner, Scr.e__BG.Visible, 2.0, 1.0)
			Scr.__background_set(owner, Scr.e__BG.Visible, 3.0, 1.0)
			Scr.__background_set(owner, Scr.e__BG.Visible, 4.0, 1.0)
			Scr.__background_set(owner, Scr.e__BG.Visible, 5.0, 1.0)
			Scr.__background_set(owner, Scr.e__BG.Visible, 7.0, 1.0)
	else:
		Scr.__background_set(owner, Scr.e__BG.Index, 0.0, Scr.scr_bg_mountain(owner))
