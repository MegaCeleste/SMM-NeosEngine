class_name MultiplayerMatchDriver
extends RefCounted
## Bridges MatchRoomState rules to PlayerRegistry and world object hooks.

var match_state: MatchRoomState = null
var authority: WorldSyncAuthority = null


func bind_world_hooks(state: MatchRoomState, sync_auth: WorldSyncAuthority = null) -> void:
	unbind_world_hooks()
	match_state = state
	authority = sync_auth
	PlayerRegistry.multi_player_mode = true
	PlayerRegistry.damage_filter_handler = _on_damage_filter
	PlayerRegistry.player_stomp_handler = _on_player_stomp
	PlayerRegistry.player_death_handler = _on_player_death
	PlayerRegistry.warp_gate_handler = _on_warp_gate
	PlayerRegistry.warp_complete_handler = _on_warp_complete
	PlayerRegistry.goal_touch_handler = _on_goal_touch
	PlayerRegistry.checkpoint_handler = _on_checkpoint
	PlayerRegistry.pink_coin_handler = _on_pink_coin
	PlayerRegistry.key_pickup_handler = _on_key_pickup
	PlayerRegistry.onoff_state_query = _on_onoff_state_query
	PlayerRegistry.onoff_toggle_handler = _on_onoff_toggle
	PlayerRegistry.pswitch_active_query = _on_pswitch_active_query
	PlayerRegistry.pswitch_trigger_handler = _on_pswitch_trigger
	PlayerRegistry.tile_broken_handler = _on_tile_broken
	PlayerRegistry.block_dispense_handler = _on_block_dispense
	PlayerRegistry.powerup_collect_handler = _on_powerup_collect
	PlayerRegistry.powerup_despawn_handler = _on_powerup_despawn
	PlayerRegistry.player_grab_handler = _on_player_grab
	PlayerRegistry.player_throw_handler = _on_player_throw
	PlayerRegistry.player_struggle_handler = _on_player_struggle
	PlayerRegistry.yoshi_swallow_handler = _on_yoshi_swallow
	PlayerRegistry.yoshi_spit_handler = _on_yoshi_spit
	PlayerRegistry.mount_change_handler = _on_mount_change


func unbind_world_hooks() -> void:
	PlayerRegistry.damage_filter_handler = Callable()
	PlayerRegistry.player_stomp_handler = Callable()
	PlayerRegistry.player_death_handler = Callable()
	PlayerRegistry.warp_gate_handler = Callable()
	PlayerRegistry.warp_complete_handler = Callable()
	PlayerRegistry.goal_touch_handler = Callable()
	PlayerRegistry.checkpoint_handler = Callable()
	PlayerRegistry.pink_coin_handler = Callable()
	PlayerRegistry.key_pickup_handler = Callable()
	PlayerRegistry.onoff_state_query = Callable()
	PlayerRegistry.onoff_toggle_handler = Callable()
	PlayerRegistry.pswitch_active_query = Callable()
	PlayerRegistry.pswitch_trigger_handler = Callable()
	PlayerRegistry.tile_broken_handler = Callable()
	PlayerRegistry.block_dispense_handler = Callable()
	PlayerRegistry.powerup_collect_handler = Callable()
	PlayerRegistry.powerup_despawn_handler = Callable()
	PlayerRegistry.player_grab_handler = Callable()
	PlayerRegistry.player_throw_handler = Callable()
	PlayerRegistry.player_struggle_handler = Callable()
	PlayerRegistry.yoshi_swallow_handler = Callable()
	PlayerRegistry.yoshi_spit_handler = Callable()
	PlayerRegistry.mount_change_handler = Callable()
	match_state = null
	authority = null


func _on_damage_filter(player: PlayerBase, hazard_bit: int) -> bool:
	if match_state == null or player == null:
		return false
	var ps: PlayerSessionState = match_state.get_player(player.player_slot)
	if ps == null:
		return false
	var res: Dictionary = ps.evaluate_hazard(hazard_bit, match_state.rules)
	return bool(res.get("blocked", false))


func _on_player_stomp(attacker: PlayerBase, victim: PlayerBase) -> bool:
	if match_state == null or attacker == null or victim == null:
		return false
	var res: Dictionary = match_state.resolve_player_stomp(attacker.player_slot, victim.player_slot, true)
	if not bool(res.get("stomped", false)):
		return false
	G.session.state_for_slot(attacker.player_slot).keys = float(
		match_state.ownership.key_count_for_slot(attacker.player_slot)
	)
	G.session.state_for_slot(victim.player_slot).keys = float(
		match_state.ownership.key_count_for_slot(victim.player_slot)
	)
	if authority != null:
		var stomp_snd: int = int(Scr.scr_snd_stomp(attacker))
		if stomp_snd >= 0:
			authority.broadcast_sound_cue(stomp_snd, Vector2(victim.x, victim.y))
		if not (res["stolen_keys"] as Array).is_empty() or bool(res["stole_black_flag"]):
			authority.broadcast_ownership_update(
				attacker.player_slot,
				match_state.ownership.key_count_for_slot(attacker.player_slot),
				match_state.ownership.goal_qualified_slot
			)
	return true


func _on_player_death(slot: int, pos: Vector2) -> void:
	if match_state == null:
		return
	match_state.record_player_death(slot, pos)


func _on_warp_gate(slot: int, warp_kind: String, door_id: String) -> Dictionary:
	if match_state == null:
		return {"allowed": true, "already_unlocked": false}
	if match_state.warps_locked:
		return {"allowed": false, "reason": "warps_locked"}
	if warp_kind == "door_lock" and not door_id.is_empty():
		if match_state.ownership.is_door_unlocked(door_id):
			var res: Dictionary = match_state.begin_player_warp(slot, warp_kind, false)
			res["already_unlocked"] = true
			return res
		var unlock: Dictionary = match_state.ownership.try_unlock_door(door_id, slot)
		if not bool(unlock.get("allowed", false)):
			return {"allowed": false, "already_unlocked": false, "reason": "no_key"}
		G.session.state_for_slot(slot).keys = float(match_state.ownership.key_count_for_slot(slot))
		var warp_res: Dictionary = match_state.begin_player_warp(slot, warp_kind, false)
		warp_res["already_unlocked"] = false
		warp_res["unlocked_now"] = true
		return warp_res
	return match_state.begin_player_warp(slot, warp_kind, false)


func _on_warp_complete(slot: int, pos: Vector2, exit_blocked: bool) -> void:
	if match_state == null:
		return
	var dest_zone: String = match_state.zones.resolve_zone_for_pos(pos)
	match_state.complete_player_warp(slot, dest_zone, exit_blocked)


func _on_goal_touch(player: PlayerBase, end_piece_id: int) -> bool:
	if match_state == null or player == null:
		return true
	var piece: MultiplayerRulesConfig.EndPiece = end_piece_id as MultiplayerRulesConfig.EndPiece
	match_state.submit_goal_touch(player.player_slot, piece, false)
	var outcomes: Array[Dictionary] = match_state.finalize_tick_goal_touches()
	for rec: Dictionary in outcomes:
		if int(rec["slot"]) == player.player_slot:
			var outcome: int = int(rec["outcome"])
			if authority != null:
				authority.broadcast_goal_adjudication(player.player_slot, outcome, match_state.winner_slot)
			return (
				outcome == MatchRoomState.GoalOutcome.WINNER
				or outcome == MatchRoomState.GoalOutcome.LATE_TOUCH_LOSES
				or outcome == MatchRoomState.GoalOutcome.COOP_CLEAR
			)
	return false


func _on_checkpoint(player: PlayerBase, pos: Vector2) -> bool:
	if match_state == null or player == null:
		return false
	var res: Dictionary = match_state.activate_checkpoint(player.player_slot, pos)
	return bool(res.get("activated", false))


func _on_pink_coin(player: PlayerBase, coin_pos: Vector2) -> Dictionary:
	if match_state == null or player == null:
		return {"collected": false}
	var coin_idx: int = (absi(roundi(coin_pos.x)) * 31 + absi(roundi(coin_pos.y))) % 30
	var zone_id: String = match_state.zones.resolve_zone_for_pos(coin_pos)
	var res: Dictionary = match_state.ownership.collect_pink_coin(coin_idx, player.player_slot, zone_id)
	if int(res.get("spawned_key_id", 0)) > 0:
		G.session.state_for_slot(player.player_slot).keys = float(
			match_state.ownership.key_count_for_slot(player.player_slot)
		)
	return res


func _on_key_pickup(player: PlayerBase) -> bool:
	if match_state == null or player == null:
		return false
	var ps: PlayerSessionState = match_state.get_player(player.player_slot)
	var zone_id: String = ps.zone_id if ps != null else "MAIN"
	match_state.ownership.grant_key(player.player_slot, zone_id)
	G.session.state_for_slot(player.player_slot).keys = float(
		match_state.ownership.key_count_for_slot(player.player_slot)
	)
	return true


func _on_onoff_state_query(px: float, py: float) -> float:
	if match_state == null:
		return G.onoffblock
	var zone_id: String = match_state.zones.resolve_zone_for_pos(Vector2(px, py))
	return 1.0 if match_state.zones.get_onoff(zone_id, match_state.rules) else 0.0


func _on_onoff_toggle(px: float, py: float) -> void:
	if match_state == null:
		return
	var zone_id: String = match_state.zones.resolve_zone_for_pos(Vector2(px, py))
	match_state.zones.toggle_onoff(zone_id, match_state.rules)


func _on_pswitch_active_query(px: float, py: float) -> bool:
	if match_state == null:
		return false
	var zone_id: String = match_state.zones.resolve_zone_for_pos(Vector2(px, py))
	return match_state.zones.is_pswitch_active(zone_id, match_state.rules)


func _on_pswitch_trigger(px: float, py: float) -> void:
	if match_state == null:
		return
	var zone_id: String = match_state.zones.resolve_zone_for_pos(Vector2(px, py))
	match_state.zones.trigger_pswitch(zone_id, 600, match_state.rules)


func _on_tile_broken(px: float, py: float, kind: String) -> void:
	if match_state == null:
		return
	var coord: Vector2i = Vector2i(floori(px / 16.0), floori(py / 16.0))
	match_state.zones.record_broken_tile(coord, kind)


func _on_block_dispense(block: GMObject, instigator: GMObject) -> Dictionary:
	if match_state == null or block == null:
		return {"dispensed": true, "pickup_id": 0, "show_empty": true}
	var block_id: String = "blk_%d_%d" % [roundi(block.xstart), roundi(block.ystart)]
	if not match_state.blocks.blocks.has(block_id):
		var sprout_val: float = float(block.get("sprout"))
		var kind: MultiplayerRulesConfig.ItemKind = MultiplayerRulesConfig.ItemKind.COIN
		if sprout_val == 1.0:
			kind = MultiplayerRulesConfig.ItemKind.MUSHROOM
		elif sprout_val == -46.0:
			kind = MultiplayerRulesConfig.ItemKind.STAR
		elif sprout_val == -28.0:
			kind = MultiplayerRulesConfig.ItemKind.VINE
		elif sprout_val != -1.0:
			kind = MultiplayerRulesConfig.ItemKind.PROGRESSIVE_POWERUP
		match_state.blocks.register_block(block_id, kind, maxi(1, match_state.players.size()))
	var slot: int = instigator.player_slot if instigator is PlayerBase else -1
	var ps: PlayerSessionState = match_state.get_player(slot)
	var life_gen: int = ps.life_gen if ps != null else 0
	var res: Dictionary = match_state.blocks.try_activate_block(
		block_id, slot, life_gen, match_state.world_tick, match_state.rules, slot < 0
	)
	res["block_id"] = block_id
	return res


func _on_powerup_collect(powerup: GMObject, player: PlayerBase) -> void:
	if match_state == null or powerup == null or player == null:
		return
	var pickup_id: Variant = powerup.get("net_pickup_id")
	if pickup_id is int and int(pickup_id) > 0:
		var ps: PlayerSessionState = match_state.get_player(player.player_slot)
		var life_gen: int = ps.life_gen if ps != null else 0
		match_state.blocks.record_pickup_collected(int(pickup_id), player.player_slot, life_gen)


func _on_powerup_despawn(powerup: GMObject) -> void:
	if match_state == null or powerup == null:
		return
	var pickup_id: Variant = powerup.get("net_pickup_id")
	if pickup_id is int and int(pickup_id) > 0:
		match_state.blocks.record_pickup_despawned(int(pickup_id), "destroyed")


func _on_player_grab(holder: PlayerBase, target: PlayerBase, style: float) -> Dictionary:
	if match_state == null or holder == null or target == null:
		return {"grabbed": false, "reason": "no_match"}
	var same_level: bool = absf(holder.y - target.y) <= 12.0 and holder.vspeed == 0.0 and target.vspeed == 0.0
	var facing: bool = float(holder.direct) * (target.x - holder.x) >= -4.0
	var holder_busy: bool = holder.holding != 0.0
	var target_busy: bool = target.holding != 0.0
	return StyleInteractionRules.try_begin_player_grab(
		match_state, holder.player_slot, target.player_slot, style, same_level, facing, holder_busy, target_busy
	)


func _on_player_throw(holder: PlayerBase, dir_x: float, down_held: bool) -> Dictionary:
	if match_state == null or holder == null:
		return {"released": false}
	return StyleInteractionRules.release_or_throw_player(match_state, holder.player_slot, dir_x, down_held)


func _on_player_struggle(held: PlayerBase, dir_x: int, jump_pressed: bool) -> Dictionary:
	if match_state == null or held == null:
		return {"escaped": false}
	return StyleInteractionRules.apply_struggle_input(match_state, held.player_slot, dir_x, jump_pressed)


func _on_yoshi_swallow(rider: PlayerBase, victim: PlayerBase) -> Dictionary:
	if match_state == null or rider == null or victim == null:
		return {"swallowed": false}
	var res: Dictionary = StyleInteractionRules.try_yoshi_swallow_player(
		match_state, rider.player_slot, victim.player_slot
	)
	if not bool(res.get("swallowed", false)):
		return res
	G.session.state_for_slot(rider.player_slot).keys = float(
		match_state.ownership.key_count_for_slot(rider.player_slot)
	)
	G.session.state_for_slot(victim.player_slot).keys = float(
		match_state.ownership.key_count_for_slot(victim.player_slot)
	)
	if authority != null and (not (res["stolen_keys"] as Array).is_empty() or bool(res["stole_black_flag"])):
		authority.broadcast_ownership_update(
			rider.player_slot,
			match_state.ownership.key_count_for_slot(rider.player_slot),
			match_state.ownership.goal_qualified_slot
		)
	return res


func _on_yoshi_spit(rider: PlayerBase, dir_x: float) -> Dictionary:
	if match_state == null or rider == null:
		return {"spit": false}
	return StyleInteractionRules.spit_swallowed_player(match_state, rider.player_slot, dir_x)


func _on_mount_change(
	player: PlayerBase,
	mount_type: PlayerSessionState.MountType,
	active: bool,
	is_knockoff: bool = false,
) -> Dictionary:
	if match_state == null or player == null:
		return {}
	if active:
		return StyleInteractionRules.assign_mount(match_state, player.player_slot, mount_type)
	return StyleInteractionRules.dismount_or_knockoff(match_state, player.player_slot, is_knockoff)
