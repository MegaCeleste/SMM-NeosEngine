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


static func begin_player_grab(_holder: PlayerBase, _target: PlayerBase, style: float) -> bool:
	if not can_grab_player(style):
		return false
	return false


static func release_throw(_holder: PlayerBase, _dir: float) -> void:
	pass


static func apply_struggle_input(_held: PlayerBase, _dir_flip: bool, _jump_pressed: bool) -> bool:
	return false
