class_name LevelEnvironment
extends RefCounted

const LiquidSurface = preload("res://objects/hazards/obj_lava_water.gd")
const SMW_PARALLAX: Array[float] = [0.6, 0.5, 0.4]


static func apply_liquid(theme: ThemeDef, heights: Vector2 = Vector2.INF) -> void:
	var night: bool = ThemeRegistry.is_night()
	var keep_surface: bool = night and theme.preserve_night_surface
	if keep_surface and GM.instance_exists(A.obj_lava_water):
		return
	for old_surface: GMObject in GM.with_list(A.obj_lava_water):
		old_surface.instance_destroy()
	var sprites: Array[int] = theme.surface_sprites
	if night and not theme.night_surface_sprites.is_empty():
		sprites = theme.night_surface_sprites
	if sprites.is_empty():
		return
	var surface_y: float = GM.room_height - 4.0
	if heights != Vector2.INF and not keep_surface:
		surface_y = heights.x + 12.0
	var view_x: float = GM.camera_get_view_x(GM.view_get_camera(0))
	var surface: LiquidSurface = GM.instance_create(view_x, surface_y, A.obj_lava_water) as LiquidSurface
	var style: int = int(G.apariencia)
	if style >= 0 and style < sprites.size():
		surface.sprite_index = sprites[style]
	if heights != Vector2.INF:
		surface.pos_y = heights.x
		surface.pos_y_limit = heights.y


static func update_parallax(level: LevelManager, theme: ThemeDef) -> void:
	var layers: Array[float] = []
	var drift: Vector3 = Vector3.ZERO
	var single_layer: bool = false
	if G.apariencia == Scr.NSMBU:
		var night: bool = ThemeRegistry.is_night()
		layers = theme.night_parallax if night else theme.day_parallax
		drift = theme.night_drift if night else theme.day_drift
		single_layer = theme.night_single_layer_in_play if night else theme.day_single_layer_in_play
	elif G.apariencia == Scr.SMW and theme.smw_parallax:
		layers = SMW_PARALLAX
	var view_x: float = GM.camera_get_view_x(GM.view_get_camera(0))
	if single_layer and level.editor == 0.0:
		Scr.__background_set(level, Scr.e__BG.X, 0.0, view_x)
		return
	if drift.z != 0.0:
		level.spd = level.spd + 0.1 if level.editor == 0.0 else 0.0
	for layer: int in range(layers.size()):
		if layers[layer] < 0.0:
			continue
		var offset: float = layers[layer] * view_x
		if drift.z != 0.0 and layer >= drift.x and layer <= drift.y:
			offset -= level.spd * (layer - drift.x + 1.0)
		Scr.__background_set(level, Scr.e__BG.X, layer, offset)
