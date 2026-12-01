class_name PlayerMovement
extends RefCounted
## Shared collision probes and horizontal motion for the fixed gameplay tick.

const CONVEYOR_OBSTACLES: Array[int] = [
	A.obj_solid, A.obj_pinchos, A.obj_muncher, A.obj_cannon, A.obj_bullebill_base,
]


static func update_surface(player: PlayerBase, squeeze_margin: float, ignores_ice: bool) -> void:
	var squeezed: bool = player.collision_rectangle(
		player.bbox_right - squeeze_margin, player.bbox_top + squeeze_margin,
		player.bbox_left + squeeze_margin, player.bbox_bottom - squeeze_margin,
		A.obj_enabledsolid, true, false
	) != null
	if squeezed:
		player.speed = 0.0
		player.gravity = 0.0
		player.state = 0.0
		player.isduck = 1.0
		player.jumpnow = 0.0
	player.canjump = 0.0 if squeezed else 1.0
	var icy: bool = ThemeRegistry.is_night() and ThemeRegistry.current().night_slippery
	if not icy and not ignores_ice:
		icy = _floor_at(player, A.obj_block_ice) or _floor_at(player, A.obj_icecoin)
	player.snow = 1.0 if icy else 0.0
	var on_platform: bool = _overlaps_platform(player, A.obj_platform_parent)
	on_platform = on_platform or _overlaps_platform(player, A.obj_block_pow_hold)
	player.platform_m = 1.0 if on_platform and player.state < 2.0 else 0.0


static func _floor_at(player: PlayerBase, object_id: int) -> bool:
	var floor_y: float = player.bbox_bottom + 1.0
	return player.collision_rectangle(
		player.bbox_left, floor_y, player.bbox_right, floor_y, object_id, false, false
	) != null


static func _overlaps_platform(player: PlayerBase, object_id: int) -> bool:
	return player.collision_rectangle(
		player.bbox_left, player.bbox_bottom - 5.0, player.bbox_right, player.bbox_bottom + 5.0, object_id, false, false
	) != null


static func accelerate(player: PlayerBase, direction: float, reverse_bonus: float) -> void:
	var signed_speed: float = player.hspeed * direction
	if signed_speed >= float(player.hspeedmax):
		return
	if player.snow == 1.0 and player.gravity == 0.0:
		player.hspeed += direction * (0.03 if signed_speed < 0.0 else 0.05)
	else:
		if signed_speed < 0.0:
			player.hspeed += direction * reverse_bonus
		player.hspeed += direction * 0.06


static func friction(player: PlayerBase, amount: float) -> void:
	if player.hspeed > 0.0:
		player.hspeed -= amount
	elif player.hspeed < 0.0:
		player.hspeed += amount
	if absf(player.hspeed) < amount:
		player.hspeed = 0.0


static func limit_ground_speed(player: PlayerBase) -> void:
	if player.state != 2.0 and absf(player.hspeed) > float(player.hspeedmax):
		friction(player, 0.025)


static func check_jump_release(player: PlayerBase) -> void:
	if player.jumpnow == 1.0 and (GM.keyboard_check_released(G.saltar) or GM.keyboard_check_released(G.saltar_spin)):
		player.jumpnow = 2.0


static func carry_on_conveyor(player: PlayerBase, player_object: int) -> void:
	var first_player: GMObject = GM.instance_find(player_object, 0)
	if first_player == null or not GM.instance_exists(A.obj_cinta):
		return
	player.conveyor = null
	player.player_on_conveyor = player.collision_rectangle(
		player.bbox_left - 2.0, player.bbox_top + 10.0, player.bbox_right + 2.0, player.bbox_bottom + 10.0,
		A.obj_cinta_parent, false, false
	)
	player.solid_col = player.collision_rectangle(
		player.bbox_left, player.bbox_bottom + 1.0, player.bbox_right, player.bbox_bottom - 1.0,
		A.obj_solidtop, false, false
	)
	player.solid_col_2 = player.solid_col
	if player.player_on_conveyor != null:
		player.conveyor_first_col = true
	elif player.solid_col != null:
		player.conveyor_first_col = false
	if player.conveyor_first_col != true:
		return
	var first_belt: GMObject = GM.instance_find(A.obj_cinta_parent, 0)
	if first_belt == null:
		return
	player.conveyor = player.collision_rectangle(
		player.bbox_left - 2.0, first_belt.y - 48.0, player.bbox_right + 2.0, first_belt.y,
		A.obj_cinta_parent, false, false
	)
	if first_player.y > first_belt.y:
		player.conveyor = null
	if player.conveyor == null or player.conveyor.image_speed == 0.0:
		return
	if _allows_conveyor_motion(player, player.conveyor.image_speed > 0.0):
		player.x -= player.conveyor.image_speed


static func _allows_conveyor_motion(player: PlayerBase, check_right: bool) -> bool:
	var edge: float = player.bbox_right if check_right else player.bbox_left
	var direction: float = 1.0 if check_right else -1.0
	var top: float = player.bbox_top + 4.0
	var bottom: float = player.bbox_bottom - 4.0
	for obstacle: int in CONVEYOR_OBSTACLES:
		if player.collision_rectangle(edge, top, edge + direction, bottom, obstacle, true, false) != null:
			return false
	var gate: int = A.obj_onewaygate_left if check_right else A.obj_onewaygate_right
	return player.collision_rectangle(edge, top, edge + 2.0 * direction, bottom, gate, true, false) == null

static func apply_mask(player: PlayerBase, crouching: bool, nsmbu: bool, mounted: bool = true) -> void:
	var definition: PowerupDef = PowerupRegistry.current()
	if mounted and not nsmbu and definition.blue_yoshi_mask and GM.instance_exists(A.obj_yoshi_blue):
		player.mask_index = A.spr_bigmask
		return
	var mask: PowerupDef.Mask = definition.nsmbu_mask if nsmbu else definition.classic_mask
	if crouching and not (mask == PowerupDef.Mask.MEGA and GM.instance_exists(A.obj_kuriboshoe)):
		player.mask_index = definition.nsmbu_crouch_sprite if nsmbu else definition.crouch_sprite
		return
	match mask:
		PowerupDef.Mask.SMALL:
			player.mask_index = A.spr_smallmask
		PowerupDef.Mask.MEGA:
			player.mask_index = A.spr_megamask
		_:
			player.mask_index = A.spr_bigmask
