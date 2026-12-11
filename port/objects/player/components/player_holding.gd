class_name PlayerHolding
extends RefCounted
## Resolves overhead contacts with carryable blocks during the player's tick.


static func check_overhead(player: PlayerBase) -> void:
	player.pow = player.collision_rectangle(
		player.bbox_left + 1.0, player.bbox_top - 2.0, player.bbox_right - 1.0, player.bbox_top,
		A.obj_block_pow_hold, true, false
	) as HoldableBase
	var block: HoldableBase = player.pow
	if (
		player.vspeed < 0.0 and block != null and block.held == 0.0 and block.inmune == 0.0
		and block.y + 8.0 < player.bbox_top
	):
		player.vspeed = 0.0
		_bump(block, player, true)
	player.pswitch = player.collision_rectangle(
		player.bbox_left, player.bbox_top - 2.0, player.bbox_right, player.bbox_top,
		A.obj_pswitch, true, false
	) as HoldableBase
	var button: HoldableBase = player.pswitch
	if button != null and button.inmune == 0.0 and button.inup == 1.0:
		_bump(button, player, false)


static func _bump(item: HoldableBase, player: PlayerBase, explode: bool) -> void:
	if not GM.instance_exists(item):
		return
	# Existing item events read the hitter through the compatibility event context.
	var previous_other: GMObject = GM.other
	GM.other = player
	if explode:
		item.explode = 1.0
	item.event_user(6)
	GM.other = previous_other

static func can_hold() -> bool:
	return PowerupRegistry.current().can_hold


static func can_hold_for(player: PlayerBase) -> bool:
	return PowerupRegistry.for_player(player).can_hold


static func can_pull() -> bool:
	return PowerupRegistry.current().can_pull


## M6 style-gated player grab/throw/struggle interface (disabled in SMB1).
static func can_grab_player(style: float) -> bool:
	return style != Scr.SMB


static func begin_player_grab(holder: PlayerBase, target: PlayerBase, style: float) -> bool:
	if not can_grab_player(style) or holder == null or target == null or holder == target:
		return false
	if holder.player_slot == target.player_slot:
		return false
	if holder.held_player != null or holder.grabbed_by_player != null or holder.swallowed_by_yoshi != null:
		return false
	if target.held_player != null or target.grabbed_by_player != null or target.swallowed_by_yoshi != null:
		return false
	if holder.holding != 0.0 or target.holding != 0.0 or target.grab_cooldown > 0:
		return false
	if absf(holder.y - target.y) > 12.0 or holder.vspeed != 0.0 or target.vspeed != 0.0:
		return false
	if float(holder.direct) * (target.x - holder.x) < -4.0:
		return false
	if PlayerRegistry.player_grab_handler.is_valid():
		var auth_res: Dictionary = PlayerRegistry.player_grab_handler.call(holder, target, style)
		if not bool(auth_res.get("grabbed", false)):
			return false
	holder.held_player = target
	holder.holding = 2.0
	target.grabbed_by_player = holder
	target.struggle_flips = 0
	target.struggle_last_dir = 0
	target.hspeed = 0.0
	target.vspeed = 0.0
	return true


static func step_held_player(holder: PlayerBase) -> void:
	if holder == null or holder.held_player == null:
		return
	var target: PlayerBase = holder.held_player
	if not is_instance_valid(target) or target._destroyed or target.grabbed_by_player != holder:
		holder.held_player = null
		if holder.holding == 2.0:
			holder.holding = 0.0
		return
	target.x = holder.x
	target.y = holder.y - 16.0
	target.hspeed = 0.0
	target.vspeed = 0.0
	target.direct = holder.direct
	if not holder.input_down(PlayerInputFrame.Action.RUN_GRAB):
		release_throw(holder, float(holder.direct))
		return
	var dir_x: int = 0
	if target.input_down(PlayerInputFrame.Action.LEFT):
		dir_x = -1
	elif target.input_down(PlayerInputFrame.Action.RIGHT):
		dir_x = 1
	var dir_flip: bool = dir_x != 0 and dir_x != target.struggle_last_dir
	if dir_flip:
		target.struggle_last_dir = dir_x
	var jump_pressed: bool = (
		target.input_pressed(PlayerInputFrame.Action.JUMP)
		or target.input_pressed(PlayerInputFrame.Action.SECONDARY_JUMP)
	)
	apply_struggle_input(target, dir_flip, jump_pressed)


static func release_throw(holder: PlayerBase, dir: float) -> void:
	if holder == null or holder.held_player == null:
		return
	var target: PlayerBase = holder.held_player
	holder.held_player = null
	if holder.holding == 2.0:
		holder.holding = 0.0
	var down_held: bool = holder.input_down(PlayerInputFrame.Action.DOWN)
	var sign_dir: float = -1.0 if dir < 0.0 else 1.0
	var vel: Vector2 = Vector2(sign_dir * 3.8, -2.2)
	if PlayerRegistry.player_throw_handler.is_valid():
		var auth_res: Dictionary = PlayerRegistry.player_throw_handler.call(holder, sign_dir, down_held)
		if bool(auth_res.get("released", false)):
			vel = auth_res.get("velocity", vel) as Vector2
	if is_instance_valid(target) and not target._destroyed:
		target.grabbed_by_player = null
		target.grab_cooldown = 20
		target.struggle_flips = 0
		target.struggle_last_dir = 0
		target.hspeed = vel.x
		target.vspeed = vel.y


static func apply_struggle_input(held: PlayerBase, dir_flip: bool, jump_pressed: bool) -> bool:
	if held == null or held.grabbed_by_player == null:
		return false
	var escaped: bool = false
	var launch_vy: float = -2.8
	if PlayerRegistry.player_struggle_handler.is_valid():
		var dir_x: int = held.struggle_last_dir if dir_flip else 0
		var auth_res: Dictionary = PlayerRegistry.player_struggle_handler.call(held, dir_x, jump_pressed)
		escaped = bool(auth_res.get("escaped", false))
		launch_vy = float(auth_res.get("launch_vy", -2.8))
	else:
		if dir_flip:
			held.struggle_flips += 1
		escaped = held.struggle_flips >= 4 and jump_pressed
	if not escaped:
		return false
	var holder: PlayerBase = held.grabbed_by_player
	if is_instance_valid(holder) and holder.held_player == held:
		holder.held_player = null
		if holder.holding == 2.0:
			holder.holding = 0.0
	held.grabbed_by_player = null
	held.grab_cooldown = 20
	held.struggle_flips = 0
	held.struggle_last_dir = 0
	held.vspeed = launch_vy
	return true


static func release_all_for(player: PlayerBase) -> void:
	if player == null:
		return
	if player.held_player != null:
		var victim: PlayerBase = player.held_player
		player.held_player = null
		if is_instance_valid(victim):
			victim.grabbed_by_player = null
			victim.grab_cooldown = 20
	if player.grabbed_by_player != null:
		var holder: PlayerBase = player.grabbed_by_player
		player.grabbed_by_player = null
		if is_instance_valid(holder) and holder.held_player == player:
			holder.held_player = null
			if holder.holding == 2.0:
				holder.holding = 0.0
	player.swallowed_by_yoshi = null
