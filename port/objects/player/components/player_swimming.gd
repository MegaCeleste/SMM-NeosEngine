class_name PlayerSwimming
extends RefCounted
## Shared transitions at the water surface. Stroke mechanics remain style-specific.


static func enter_classic(player: PlayerBase) -> void:
	if not _can_enter(player, true):
		return
	player.dash_atack = 0.0
	player.dash_cont = 0.0
	player.down_atack = 0.0
	player.down_cont = 0.0
	_mark_swimming(player)
	_splash_on_entry(player)
	_reset_climb_state(player)


static func enter_nsmbu(player: PlayerBase) -> void:
	if not _can_enter(player, true):
		return
	player.isswim = 1.0
	player.groundpount = 0.0
	player.disablecontrols = 0.0
	player.reset_landing_state()
	player.walljump = 0.0
	_splash_on_entry(player)
	_reset_climb_state(player)


static func enter_after_hazard_checks(player: PlayerBase) -> void:
	if not _can_enter(player, false):
		return
	_mark_swimming(player)
	player.powerupfly = 0.0
	player.walljump = 0.0
	player.squirrelpropel = 0.0
	player.doublejump = 0.0
	if (
		player.collision_point(player.x, player.y - 17.0, A.obj_lava_water, false, false) != null
		and player.collision_point(player.x, player.y - 16.0, A.obj_lava_water, false, false) == null
	):
		player.vspeed = 0.0
		if G.apariencia != Scr.SMB:
			var splash: GMObject = GM.instance_create(player.x, player.y + 7.0, A.obj_smoke)
			if G.apariencia == Scr.SMB3:
				splash.sprite_index = A.spr_SMB3_splash
			elif G.apariencia == Scr.SMW:
				splash.sprite_index = A.spr_splash
			splash.depth = -10.0
	player.isfloating = 0.0
	if player.floatnow == 1.0:
		GM.audio_stop_sound(A.snd_spin)
		player.floatnow = 0.0
	_reset_climb_state(player)


static func leave_surface(player: PlayerBase) -> void:
	if not _has_water_surface(true):
		return
	var water: GMObject = GM.instance_find(A.obj_lava_water, 0)
	if water == null or player.y + 16.0 > water.y - 4.0:
		return
	player.isswim = 0.0
	if player.place_meeting(player.x, player.y + 16.0, A.obj_lava_water):
		if G.apariencia != Scr.SMB and player.vspeed > 0.0:
			GM.instance_create(player.x, water.y - 26.0, A.obj_splash_agua)
		if player.input_down(PlayerBase.InputAction.JUMP):
			player.vspeed = -4.125
			player.jumpnow = 1.0
			if G.apariencia != Scr.SMB:
				GM.instance_create(player.x, water.y - 26.0, A.obj_splash_agua)
	if player.noisy == 1.0:
		player.noisy = 0.0
		GM.audio_stop_sound(Scr.scr_swim(player))


static func _has_water_surface(include_beach: bool) -> bool:
	return ThemeRegistry.has_water_surface() and (include_beach or ThemeRegistry.current().late_surface_entry)


static func _can_enter(player: PlayerBase, include_beach: bool) -> bool:
	if player.isswim != 0.0:
		return false
	if ThemeRegistry.current().full_swim_at(ThemeRegistry.is_night()):
		return true
	if not _has_water_surface(include_beach):
		return false
	var water: GMObject = GM.instance_find(A.obj_lava_water, 0)
	return water != null and player.y + 18.0 >= water.y


static func _mark_swimming(player: PlayerBase) -> void:
	if player.holding == 2.0 and G.apariencia == Scr.SMW:
		player.isswimhold = 1.0
	player.isswim = 1.0


static func _reset_climb_state(player: PlayerBase) -> void:
	if player.state > 2.0:
		player.state = 2.0


static func _splash_on_entry(player: PlayerBase) -> void:
	var water: GMObject = GM.instance_find(A.obj_lava_water, 0)
	if water != null and player.bbox_bottom - 8.0 > water.y - 12.0 and G.apariencia != Scr.SMB:
		GM.instance_create(player.x, water.y - 26.0, A.obj_splash_agua)


static func touches_hazard(player: PlayerBase) -> bool:
	var liquid: ThemeDef.Liquid = ThemeRegistry.current().liquid_at(ThemeRegistry.is_night())
	if liquid != ThemeDef.Liquid.LAVA and liquid != ThemeDef.Liquid.POISON:
		return false
	var surface: GMObject = GM.instance_find(A.obj_lava_water, 0)
	if surface == null:
		return false
	var shoe_margin: float = 12.0 if GM.instance_exists(A.obj_kuribo_drybones) else 0.0
	return player.y + 32.0 >= surface.y + shoe_margin
