extends RefCounted

const Backgrounds = preload("theme_backgrounds.gd")
const FULL: Array[float] = [1.0, 0.9, 0.8, 0.7, 0.6, 0.5, -1.0, 0.4]
const STANDARD: Array[float] = [0.8, 0.7, 0.6]
const LAVA: Array[int] = [A.spr_SMB_lava, A.spr_SMB3_lava, A.spr_lava, A.spr_NSMBU_lava]
const POISON: Array[int] = [A.spr_SMB_lava_purple, A.spr_SMB3_lava_purple, A.spr_lava_purple, A.spr_NSMBU_lava]
const WATER: Array[int] = [A.spr_SMB_water, A.spr_SMB3_water, A.spr_water, A.spr_NSMBU_water]
const BEACH_WATER: Array[int] = [A.spr_SMB_water, A.spr_SMB3_water_b, A.spr_water, A.spr_NSMBU_water]


static func definitions() -> Array[ThemeDef]:
	var themes: Array[ThemeDef] = [
		_ground(),
		_underground(),
		_castle(),
		_underwater(),
		_ghost(),
		_airship(),
		_forest(),
		_sky(),
		_desert(),
		_snow(),
		_fall(),
		_beach(),
		_mountain(),
	]
	for theme: ThemeDef in themes:
		theme.legacy_tileset = theme.id
		theme.legacy_background_animation = true
	return themes


static func _ground() -> ThemeDef:
	var theme: ThemeDef = ThemeDef.new(&"ground")
	theme.music = Scr.scr_snd_ground
	theme.editor_music = Scr.scr_snd_editor_ground
	theme.background = Backgrounds.ground
	theme.preview_icons = Vector4i(39, 69, 7, 94)
	theme.day_parallax = FULL
	theme.day_drift = Vector3(1, 1, 1)
	return theme


static func _underground() -> ThemeDef:
	var theme: ThemeDef = ThemeDef.new(&"underground")
	theme.music = Scr.scr_snd_underground
	theme.editor_music = Scr.scr_snd_editor_underground
	theme.background = Backgrounds.underground
	theme.preview_icons = Vector4i(42, 69, 8, 96)
	theme.day_parallax = STANDARD
	theme.night_parallax = STANDARD
	return theme


static func _castle() -> ThemeDef:
	var theme: ThemeDef = ThemeDef.new(&"castle")
	theme.music = Scr.scr_snd_castle
	theme.editor_music = Scr.scr_snd_editor_castle
	theme.background = Backgrounds.castle
	theme.preview_icons = Vector4i(35, 69, 8, 96)
	theme.day_parallax = STANDARD
	theme.night_parallax = STANDARD
	theme.day_liquid = ThemeDef.Liquid.LAVA
	theme.night_liquid = ThemeDef.Liquid.LAVA
	theme.night_full_swim = true
	theme.ignore_bottom_boundary = true
	theme.surface_sprites = LAVA
	return theme


static func _underwater() -> ThemeDef:
	var theme: ThemeDef = ThemeDef.new(&"underwater")
	theme.music = Scr.scr_snd_underwater
	theme.editor_music = Scr.scr_snd_editor_underwater
	theme.background = Backgrounds.underwater
	theme.preview_icons = Vector4i(43, 71, 4, 96)
	theme.day_parallax = STANDARD
	theme.night_parallax = STANDARD
	theme.day_liquid = ThemeDef.Liquid.WATER
	theme.night_liquid = ThemeDef.Liquid.WATER
	theme.day_full_swim = true
	theme.night_full_swim = true
	theme.day_float_physics = true
	theme.night_float_physics = true
	theme.night_darkness = 1.0
	return theme


static func _ghost() -> ThemeDef:
	var theme: ThemeDef = ThemeDef.new(&"ghost")
	theme.music = Scr.scr_snd_ghost_house
	theme.editor_music = Scr.scr_snd_editor_ghost
	theme.background = Backgrounds.ghost
	theme.preview_icons = Vector4i(38, 69, 8, 96)
	theme.aliases = [&"ghost_house", &"ghosthouse"]
	theme.day_parallax = STANDARD
	theme.night_parallax = STANDARD
	theme.night_darkness = 1.0
	return theme


static func _airship() -> ThemeDef:
	var theme: ThemeDef = ThemeDef.new(&"airship")
	theme.music = Scr.scr_snd_airship
	theme.editor_music = Scr.scr_snd_editor_airship
	theme.background = Backgrounds.airship
	theme.preview_icons = Vector4i(34, 68, 7, 96)
	theme.day_parallax = FULL
	theme.night_parallax = FULL
	theme.day_drift = Vector3(4, 5, 1)
	theme.night_drift = Vector3(-1, -1, 1)
	theme.night_single_layer_in_play = true
	theme.night_float_physics = true
	theme.smw_parallax = false
	return theme


static func _forest() -> ThemeDef:
	var theme: ThemeDef = ThemeDef.new(&"forest")
	theme.music = Scr.scr_snd_forest
	theme.editor_music = Scr.scr_snd_editor_forest
	theme.background = Backgrounds.forest
	theme.preview_icons = Vector4i(37, 69, 6, 94)
	theme.day_parallax = FULL
	theme.night_parallax = STANDARD
	theme.day_liquid = ThemeDef.Liquid.WATER
	theme.night_liquid = ThemeDef.Liquid.POISON
	theme.liquid_gates_clear_condition = true
	theme.surface_sprites = WATER
	theme.night_surface_sprites = POISON
	return theme


static func _sky() -> ThemeDef:
	var theme: ThemeDef = ThemeDef.new(&"sky")
	theme.music = Scr.scr_snd_sky
	theme.editor_music = Scr.scr_snd_editor_sky
	theme.background = Backgrounds.sky
	theme.preview_icons = Vector4i(40, 69, 7, 94)
	theme.day_parallax = FULL
	theme.day_drift = Vector3(-1, -1, 1)
	theme.day_single_layer_in_play = true
	theme.night_low_gravity = true
	theme.night_float_physics = true
	theme.smw_parallax = false
	return theme


static func _desert() -> ThemeDef:
	var theme: ThemeDef = ThemeDef.new(&"desert")
	theme.music = Scr.scr_snd_desert
	theme.editor_music = Scr.scr_snd_editor_desert
	theme.background = Backgrounds.desert
	theme.preview_icons = Vector4i(36, 69, 5, 94)
	theme.day_parallax = [1.0, 0.9, 0.8, 0.7, 0.6]
	return theme


static func _snow() -> ThemeDef:
	var theme: ThemeDef = ThemeDef.new(&"snow")
	theme.music = Scr.scr_snd_snow
	theme.editor_music = Scr.scr_snd_editor_snow
	theme.background = Backgrounds.snow
	theme.preview_icons = Vector4i(41, 70, 7, 95)
	theme.day_parallax = [0.9, 0.8, 0.7, 0.6, 0.5, 0.4]
	theme.night_parallax = [0.7, 0.6, 0.5, 0.4, 0.3]
	theme.day_drift = Vector3(1, 1, 1)
	theme.night_slippery = true
	theme.snow_landing = true
	return theme


static func _fall() -> ThemeDef:
	var theme: ThemeDef = ThemeDef.new(&"fall")
	theme.music = Scr.scr_snd_autumn
	theme.editor_music = Scr.scr_snd_editor_forest
	theme.background = Backgrounds.fall
	theme.preview_icons = Vector4i(39, 69, 7, 94)
	theme.imported_icons = Vector4i(41, 70, 7, 95)
	theme.aliases = [&"autumn"]
	theme.imported_music = Scr.scr_snd_ground
	theme.day_parallax = [1.0, 0.9, 0.8, 0.7]
	theme.day_drift = Vector3(1, 1, 1)
	return theme


static func _beach() -> ThemeDef:
	var theme: ThemeDef = ThemeDef.new(&"beach")
	theme.music = Scr.scr_snd_beach
	theme.editor_music = Scr.scr_snd_editor_ground
	theme.background = Backgrounds.beach
	theme.preview_icons = Vector4i(39, 69, 7, 94)
	theme.imported_icons = Vector4i(41, 70, 7, 95)
	theme.day_parallax = [1.0, 0.9, 0.8, 0.7, 0.6, 0.5]
	theme.day_drift = Vector3(1, 3, 1)
	theme.day_liquid = ThemeDef.Liquid.WATER
	theme.night_liquid = ThemeDef.Liquid.WATER
	theme.late_surface_entry = false
	theme.liquid_gates_clear_condition = true
	theme.surface_sprites = BEACH_WATER
	return theme


static func _mountain() -> ThemeDef:
	var theme: ThemeDef = ThemeDef.new(&"mountain")
	theme.music = Scr.scr_snd_mountain
	theme.editor_music = Scr.scr_snd_editor_mountain
	theme.background = Backgrounds.mountain
	theme.preview_icons = Vector4i(40, 69, 7, 94)
	theme.day_parallax = [1.0, 0.9, 0.8, 0.7, 0.6, 0.5]
	theme.night_parallax = FULL
	theme.day_drift = Vector3(3, 3, 1)
	theme.night_drift = Vector3(-1, -1, 1)
	theme.night_liquid = ThemeDef.Liquid.LAVA
	theme.night_surface_sprites = LAVA
	theme.preserve_night_surface = true
	return theme
