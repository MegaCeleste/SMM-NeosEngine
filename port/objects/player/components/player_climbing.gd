class_name PlayerClimbing
extends RefCounted
## Shared vine detection and the style-specific transitions into climbing.


static func attach_classic(player: PlayerBase, from_land: bool) -> void:
	var vine: GMObject = _find_vine(player)
	if vine == null:
		return
	var classic_vine: bool = G.apariencia == Scr.SMB
	if classic_vine and (player.dash_atack != 0.0 or player.down_atack != 0.0 or player.arrow != 0.0):
		return
	if from_land:
		player.reset_landing_state()
	if classic_vine:
		if player.hspeed != 0.0:
			player.direct = signf(player.hspeed)
		player.x = vine.x + 8.0
		player.canhang = 1.0
		player.alarm[6] = 8.0
	elif from_land:
		player.walljump = 0.0
	_attach(player)


static func attach_nsmbu(player: PlayerBase, from_land: bool) -> void:
	if _find_vine(player) == null:
		return
	GM.audio_stop_sound(A.snd_NSMBU_get_vine)
	GM.audio_play_sound(A.snd_NSMBU_get_vine, 0.0, false)
	_attach(player)
	player.reset_landing_state()
	player.stop_player_sounds()
	if from_land:
		player.fly_cap = 0.0
	player.walljump = 0.0
	player.airspin = 0.0
	player.groundpount = 0.0
	player.triple_jump = 0.0
	player.triple_count = 0.0


static func _find_vine(player: PlayerBase) -> GMObject:
	var vine: GMObject = player.collision_rectangle(
		player.bbox_left, player.bbox_top, player.bbox_right, player.bbox_bottom, A.obj_climb, false, false
	)
	if vine == null or G.yoshi != 0.0 or player.isduck != 0.0:
		return null
	if vine.object_index == A.obj_vine_green and vine.image_index == 0.0 and player.y + 19.0 <= vine.y:
		return null
	if player.holding != 0.0 or player.disablecontrols != 0.0:
		return null
	var wants_climb: bool = player.input_down(PlayerBase.InputAction.UP) or (player.input_down(PlayerBase.InputAction.DOWN) and player.state == 2.0)
	return vine if wants_climb else null


static func _attach(player: PlayerBase) -> void:
	player.state = 3.0
	player.speed = 0.0
	player.gravity = 0.0


static func advance(player: PlayerBase) -> void:
	if player.disablecontrols != 0.0:
		player.speed = 0.0
		return
	var fixed_vine: bool = G.apariencia == Scr.SMB
	if fixed_vine:
		_switch_vine(player)
	else:
		_move_sideways(player)
	_move_vertically(player, fixed_vine)
	if player.input_pressed(PlayerBase.InputAction.JUMP) or player.input_pressed(PlayerBase.InputAction.SECONDARY_JUMP):
		player.vspeed = -1.8 if player.isswim == 1.0 else -3.75
		GM.audio_play_sound(Scr.scr_jump(player), 0.0, false)
		player.jumpnow = 1.0
		player.state = 2.0
	if not _overlaps(player, player.bbox_top, player.bbox_bottom, A.obj_climb):
		if fixed_vine and player.vspeed < 0.0:
			player.vspeed = 0.0
		else:
			player.state = 2.0


static func _switch_vine(player: PlayerBase) -> void:
	player.jumpnow = 0.0
	var direction: float
	if player.input_pressed(PlayerBase.InputAction.RIGHT):
		direction = 1.0
	elif player.input_pressed(PlayerBase.InputAction.LEFT):
		direction = -1.0
	else:
		return
	var side_x: float = player.x + 16.0 * direction
	var side_y: float = player.y + 18.0
	var vine: GMObject = player.collision_point(side_x, side_y, A.obj_climb, false, false)
	var gate: int = A.obj_onewaygate_left if direction > 0.0 else A.obj_onewaygate_right
	if player.direct == -direction and vine != null and _side_is_open(player, side_x, side_y, gate):
		player.x = vine.x + 8.0
		player.direct = direction
	else:
		player.direct = -direction


static func _side_is_open(player: PlayerBase, side_x: float, side_y: float, gate: int) -> bool:
	var obstacles: Array[int] = [A.obj_solid, A.obj_physicssolid, A.obj_solidphy, A.obj_bullebill_base, gate]
	for obstacle: int in obstacles:
		if player.collision_point(side_x, side_y, obstacle, false, false) != null:
			return false
	return true


static func _move_sideways(player: PlayerBase) -> void:
	var right: bool = player.input_down(PlayerBase.InputAction.RIGHT)
	var left: bool = player.input_down(PlayerBase.InputAction.LEFT)
	if left == right:
		player.hspeed = 0.0
		return
	var limit: float = 1.5 if player.input_down(PlayerBase.InputAction.RUN_GRAB) else 1.0
	if right:
		player.hspeed = minf(player.hspeed + 0.15, limit)
		player.direct = 1.0
	else:
		player.hspeed = maxf(player.hspeed - 0.15, -limit)
		player.direct = -1.0


static func _move_vertically(player: PlayerBase, fixed_vine: bool) -> void:
	var up: bool = player.input_down(PlayerBase.InputAction.UP)
	var down: bool = player.input_down(PlayerBase.InputAction.DOWN)
	var limit: float = 1.5 if player.input_down(PlayerBase.InputAction.RUN_GRAB) else 1.0
	if up == down:
		player.vspeed = 0.0
	elif up:
		var above: float = player.bbox_top - 1.0
		if not fixed_vine and _overlaps(player, above, above, A.obj_solid):
			return
		var top: float = player.bbox_top
		if not _overlaps(player, top, top, A.obj_climb):
			player.vspeed = 0.0
		else:
			player.vspeed = -limit if fixed_vine else maxf(player.vspeed - 0.15, -limit)
	else:
		player.vspeed = limit if fixed_vine else minf(player.vspeed + 0.15, limit)
		if _reaches_floor(player, fixed_vine):
			player.state = 0.0
			player.jumpnow = 0.0


static func _reaches_floor(player: PlayerBase, fixed_vine: bool) -> bool:
	var floor_y: float = player.bbox_bottom + 1.0
	if _overlaps(player, floor_y, floor_y, A.obj_solidtop):
		return true
	if not fixed_vine:
		return false
	return (
		_overlaps(player, floor_y, floor_y, A.obj_physicssolid)
		or player.collision_rectangle(
			player.bbox_left, floor_y, player.bbox_right, floor_y, A.obj_slopeparent, true, false
		) != null
	)


static func _overlaps(player: PlayerBase, top: float, bottom: float, object_id: int) -> bool:
	return player.collision_rectangle(player.bbox_left, top, player.bbox_right, bottom, object_id, false, false) != null
