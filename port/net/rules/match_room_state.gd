# gdlint:ignore=max-public-methods
class_name MatchRoomState
extends RefCounted
## Layer 1 authoritative multiplayer room state integrating rules, zones, and ownership.

enum Phase { COUNTDOWN, PLAYING, POST_WIN_WINDOW, FINISHED }
enum CoopRespawnOption { START, CHECKPOINT, TEAMMATE }
enum GoalOutcome {
	NONE,
	WINNER,
	LATE_TOUCH_LOSES,
	EARLY_SETTLEMENT,
	DENIED_UNQUALIFIED,
	DENIED_FATAL_SAME_TICK,
	DENIED_FINISHED,
	COOP_CLEAR,
}

var rules: MultiplayerRulesConfig = MultiplayerRulesConfig.smb1_versus_default()
var zones: ZoneOccupancyState = ZoneOccupancyState.new()
var ownership: OwnershipRegistry = OwnershipRegistry.new()
var blocks: QuestionBlockLedger = QuestionBlockLedger.new()
var players: Dictionary = {}

var phase: Phase = Phase.COUNTDOWN
var world_tick: int = 0
var initial_time_ticks: int = 18000
var remaining_ticks: int = 18000
var initial_player_count: int = 0
var warps_locked: bool = false
var winner_slot: int = -1
var post_win_ticks_remaining: int = 0
var finish_records: Array[Dictionary] = []
var restart_votes: Dictionary = {}
var match_seed: int = 1
var coop_checkpoint_active: bool = false
var coop_checkpoint_pos: Vector2 = Vector2.ZERO
var coop_checkpoint_zone: String = "MAIN"
var coop_team_cleared: bool = false

var _random_slot_order: Array[int] = []
var _pending_goal_touches: Array[Dictionary] = []


func _init(config: MultiplayerRulesConfig = null) -> void:
	if config != null:
		rules = config


func initialize_match(
	slot_configs: Array[Dictionary],
	time_limit_sec: int = 300,
	seed_val: int = 1,
) -> void:
	players.clear()
	zones = ZoneOccupancyState.new()
	ownership = OwnershipRegistry.new()
	blocks = QuestionBlockLedger.new()
	restart_votes.clear()
	finish_records.clear()
	_pending_goal_touches.clear()
	world_tick = 0
	initial_time_ticks = maxi(1, time_limit_sec) * 60
	remaining_ticks = initial_time_ticks
	warps_locked = false
	winner_slot = -1
	post_win_ticks_remaining = 0
	coop_checkpoint_active = false
	coop_checkpoint_pos = Vector2.ZERO
	coop_checkpoint_zone = "MAIN"
	coop_team_cleared = false
	match_seed = seed_val
	initial_player_count = slot_configs.size()
	phase = Phase.PLAYING

	for idx: int in slot_configs.size():
		var cfg: Dictionary = slot_configs[idx]
		var slot: int = int(cfg.get("slot", idx))
		var ps: PlayerSessionState = PlayerSessionState.new()
		ps.slot_index = slot
		ps.peer_id = int(cfg.get("peer_id", slot + 1))
		ps.join_order = int(cfg.get("join_order", idx))
		ps.character = int(cfg.get("character", slot))
		ps.zone_id = str(cfg.get("zone_id", "MAIN"))
		players[slot] = ps
		zones.set_player_zone(slot, ps.zone_id)
	_build_random_slot_order(seed_val)


func step_tick() -> Dictionary:
	world_tick += 1
	if phase == Phase.PLAYING and remaining_ticks > 0:
		remaining_ticks -= 1
		if remaining_ticks <= 0:
			phase = Phase.FINISHED
	elif phase == Phase.POST_WIN_WINDOW and post_win_ticks_remaining > 0:
		post_win_ticks_remaining -= 1
		if post_win_ticks_remaining <= 0:
			phase = Phase.FINISHED
	zones.step_switches()
	zones.step_timers()
	ownership.step_bubbles()
	for slot: int in players:
		var ps: PlayerSessionState = players[slot]
		ps.step_tick()
	for slot: int in players:
		var ps: PlayerSessionState = players[slot]
		if ps.swallowed_by_yoshi_slot >= 0 and ps.yoshi_swallow_ticks <= 0:
			StyleInteractionRules.spit_swallowed_player(self, ps.swallowed_by_yoshi_slot, 1.0)
	var resolved_goals: Array[Dictionary] = finalize_tick_goal_touches()
	return {"world_tick": world_tick, "remaining_ticks": remaining_ticks, "resolved_goals": resolved_goals}


func get_player(slot: int) -> PlayerSessionState:
	return players.get(slot) as PlayerSessionState


func active_non_forfeited_count() -> int:
	var count: int = 0
	for slot: int in players:
		var ps: PlayerSessionState = players[slot]
		if ps.connected and not ps.forfeited:
			count += 1
	return count


func resolve_tie_breaker(candidate_slots: Array[int]) -> int:
	if candidate_slots.is_empty():
		return -1
	if rules.tie_breaker_mode == MultiplayerRulesConfig.TieBreakerMode.RANDOM_PER_MATCH:
		for ordered_slot: int in _random_slot_order:
			if candidate_slots.has(ordered_slot):
				return ordered_slot
	var best_slot: int = candidate_slots[0]
	var best_order: int = 999999
	for slot: int in candidate_slots:
		var ps: PlayerSessionState = get_player(slot)
		var order: int = ps.join_order if ps != null else slot
		if order < best_order or (order == best_order and slot < best_slot):
			best_order = order
			best_slot = slot
	return best_slot


func resolve_same_tick_block_bumps(block_id: String, candidates: Array[int], tick: int) -> Dictionary:
	var winner: int = resolve_tie_breaker(candidates)
	if winner < 0:
		return {"winner_slot": -1, "result": {"dispensed": false}}
	var ps: PlayerSessionState = get_player(winner)
	var life_gen: int = ps.life_gen if ps != null else 0
	var res: Dictionary = blocks.try_activate_block(block_id, winner, life_gen, tick, rules, false)
	return {"winner_slot": winner, "result": res}


func resolve_same_tick_pickups(pickup_id: int, candidates: Array[int]) -> Dictionary:
	var winner: int = resolve_tie_breaker(candidates)
	if winner < 0:
		return {"winner_slot": -1, "result": {"recorded": false}}
	var ps: PlayerSessionState = get_player(winner)
	var life_gen: int = ps.life_gen if ps != null else 0
	var res: Dictionary = blocks.record_pickup_collected(pickup_id, winner, life_gen)
	return {"winner_slot": winner, "result": res}


func resolve_same_tick_door_unlock(door_id: String, candidates: Array[int]) -> Dictionary:
	if ownership.is_door_unlocked(door_id):
		return {"winner_slot": resolve_tie_breaker(candidates), "allowed": true, "unlocked_now": false}
	var key_holders: Array[int] = []
	for slot: int in candidates:
		if ownership.key_count_for_slot(slot) > 0:
			key_holders.append(slot)
	var winner: int = resolve_tie_breaker(key_holders)
	if winner < 0:
		return {"winner_slot": -1, "allowed": false, "unlocked_now": false}
	var res: Dictionary = ownership.try_unlock_door(door_id, winner)
	res["winner_slot"] = winner
	return res


func resolve_player_stomp(attacker_slot: int, victim_slot: int, from_above: bool) -> Dictionary:
	if not from_above or attacker_slot == victim_slot:
		return {"stomped": false, "bounced": false, "stolen_keys": [], "stole_black_flag": false}
	var victim: PlayerSessionState = get_player(victim_slot)
	if victim == null or not victim.alive:
		return {"stomped": false, "bounced": false, "stolen_keys": [], "stole_black_flag": false}
	var hazard: Dictionary = victim.evaluate_hazard(MultiplayerRulesConfig.HAZARD_PLAYER_STOMP, rules)
	if bool(hazard.get("blocked", false)):
		return {
			"stomped": false,
			"bounced": false,
			"stolen_keys": [],
			"stole_black_flag": false,
			"knocked_off_mount": false,
			"blocked_reason": str(hazard.get("reason", "")),
		}
	if rules.mode == MultiplayerRulesConfig.Mode.COOP and not rules.coop_stomp_steals_items:
		return {
			"stomped": true,
			"bounced": true,
			"stolen_keys": [],
			"stole_black_flag": false,
			"knocked_off_mount": false,
			"blocked_reason": "",
		}
	var stolen_keys: Array[int] = ownership.transfer_keys(victim_slot, attacker_slot, rules.stomp_steals_all_keys)
	var stole_flag: bool = ownership.transfer_black_flag(victim_slot, attacker_slot)
	var knocked_off: bool = false
	if victim.mount != PlayerSessionState.MountType.NONE and rules.mount_knockoff_on_stomp:
		var dismount: Dictionary = StyleInteractionRules.dismount_or_knockoff(self, victim_slot, true)
		knocked_off = bool(dismount.get("dismounted", false))
	return {
		"stomped": true,
		"bounced": true,
		"stolen_keys": stolen_keys,
		"stole_black_flag": stole_flag,
		"knocked_off_mount": knocked_off,
		"blocked_reason": "",
	}


func begin_player_warp(slot: int, warp_kind: String, horizontal: bool) -> Dictionary:
	if warps_locked:
		return {"allowed": false, "reason": "warps_locked_post_win", "transit_ticks": 0}
	var ps: PlayerSessionState = get_player(slot)
	if ps == null:
		return {"allowed": false, "reason": "missing_player", "transit_ticks": 0}
	var transit: int = rules.pipe_transit_ticks(horizontal) if warp_kind == "pipe" else 55
	ps.warp_phase = PlayerSessionState.WarpPhase.TRAVELLING
	ps.warp_kind = warp_kind
	ps.warp_ticks_remaining = transit
	ps.input_lock_mask |= PlayerSessionState.LOCK_WARP
	return {"allowed": true, "reason": "ok", "transit_ticks": transit}


func complete_player_warp(slot: int, dest_zone: String, exit_blocked: bool) -> Dictionary:
	var ps: PlayerSessionState = get_player(slot)
	if ps == null:
		return {"status": "MISSING"}
	ps.input_lock_mask &= ~PlayerSessionState.LOCK_WARP
	ps.warp_ticks_remaining = 0
	if exit_blocked:
		ps.warp_phase = PlayerSessionState.WarpPhase.EXIT_REJECTED
		return {"status": "EXIT_REJECTED"}
	ps.warp_phase = PlayerSessionState.WarpPhase.NONE
	ps.zone_id = dest_zone
	var zone_res: Dictionary = zones.set_player_zone(slot, dest_zone)
	ps.grant_exit_protection(rules, rules.protection_start_point)
	return {"status": "EXITED", "zone_result": zone_res}


func cast_restart_vote(slot: int) -> Dictionary:
	var ps: PlayerSessionState = get_player(slot)
	if ps == null or not ps.connected or ps.forfeited:
		return {"triggered": false, "votes": restart_votes.size(), "required": active_non_forfeited_count()}
	restart_votes[slot] = true
	return _evaluate_restart_votes()


func withdraw_restart_vote(slot: int) -> void:
	restart_votes.erase(slot)


func request_individual_restart(slot: int) -> Dictionary:
	withdraw_restart_vote(slot)
	var ps: PlayerSessionState = get_player(slot)
	if ps == null:
		return {"restarted": false, "full_reset": false}
	if active_non_forfeited_count() == 1 and ps.lives_active and rules.solo_restart_consumes_life_and_resets:
		ps.lives_remaining = maxi(0, ps.lives_remaining - 1)
		if ps.lives_remaining <= 0:
			ps.forfeited = true
			phase = Phase.FINISHED
			return {"restarted": false, "full_reset": false, "forfeited": true, "lives_remaining": 0}
		execute_full_match_restart(false)
		return {"restarted": true, "full_reset": true, "lives_remaining": ps.lives_remaining}
	ps.life_gen += 1
	ps.powerup = Scr.cs_small
	ps.mount = PlayerSessionState.MountType.NONE
	ps.warp_phase = PlayerSessionState.WarpPhase.NONE
	ps.input_lock_mask = PlayerSessionState.LOCK_NONE
	var target_zone: String = ps.personal_checkpoint_zone if ps.has_personal_checkpoint else "MAIN"
	ps.zone_id = target_zone
	zones.set_player_zone(slot, target_zone)
	return {"restarted": true, "full_reset": false, "life_gen": ps.life_gen, "zone_id": target_zone}


func execute_full_match_restart(from_vote: bool = true) -> void:
	zones.reset_full_match()
	ownership.reset_full_match()
	blocks.reset_full_match()
	restart_votes.clear()
	_pending_goal_touches.clear()
	finish_records.clear()
	warps_locked = false
	winner_slot = -1
	post_win_ticks_remaining = 0
	coop_checkpoint_active = false
	coop_checkpoint_pos = Vector2.ZERO
	coop_checkpoint_zone = "MAIN"
	coop_team_cleared = false
	phase = Phase.PLAYING
	if from_vote and rules.vote_restart_resets_clock:
		remaining_ticks = initial_time_ticks
	for slot: int in players:
		var ps: PlayerSessionState = players[slot]
		ps.reset_for_full_match("MAIN")
		if ps.connected and not ps.forfeited:
			zones.set_player_zone(slot, "MAIN")


func on_player_leave_or_forfeit(slot: int, is_forfeit: bool = true, drop_pos: Vector2 = Vector2.ZERO) -> Dictionary:
	var ps: PlayerSessionState = get_player(slot)
	if ps == null:
		return {"lives_activated": false, "vote_triggered": false}
	if is_forfeit:
		ps.forfeited = true
	else:
		ps.connected = false
	StyleInteractionRules.cancel_player_grab(self, slot)
	StyleInteractionRules.dismount_or_knockoff(self, slot, false)
	if ps.swallowed_by_yoshi_slot >= 0:
		StyleInteractionRules.spit_swallowed_player(self, ps.swallowed_by_yoshi_slot, 1.0)
	withdraw_restart_vote(slot)
	zones.remove_player(slot)
	ownership.drop_keys_to_bubble(slot, drop_pos, ps.zone_id)
	ownership.clear_black_flag_on_death(slot)

	var activated: bool = false
	var active_count: int = active_non_forfeited_count()
	var threshold: int = rules.lives_activation_threshold(initial_player_count)
	if rules.quit_lives_enabled and threshold > 0 and active_count > 0 and active_count <= threshold:
		for other_slot: int in players:
			var other_ps: PlayerSessionState = players[other_slot]
			if other_ps.connected and not other_ps.forfeited and not other_ps.lives_active:
				other_ps.lives_active = true
				other_ps.lives_remaining = rules.quit_lives_initial
				activated = true
	var vote_res: Dictionary = _evaluate_restart_votes()
	return {"lives_activated": activated, "active_count": active_count, "vote_triggered": bool(vote_res.triggered)}


func record_player_death(slot: int, drop_pos: Vector2) -> Dictionary:
	var ps: PlayerSessionState = get_player(slot)
	if ps == null:
		return {"life_gen": 0, "forfeited": false, "team_wipe": false}
	StyleInteractionRules.cancel_player_grab(self, slot)
	StyleInteractionRules.dismount_or_knockoff(self, slot, false)
	if ps.swallowed_by_yoshi_slot >= 0:
		StyleInteractionRules.spit_swallowed_player(self, ps.swallowed_by_yoshi_slot, 1.0)
	ps.life_gen += 1
	ps.powerup = Scr.cs_small
	ps.mount = PlayerSessionState.MountType.NONE
	ps.damage_blink_ticks = 0
	ps.star_invincible_ticks = 0
	ps.exit_protection_ticks = 0
	if rules.mode == MultiplayerRulesConfig.Mode.COOP:
		ps.alive = false
	ownership.drop_keys_to_bubble(slot, drop_pos, ps.zone_id)
	ownership.clear_black_flag_on_death(slot)
	if ps.lives_active:
		ps.lives_remaining = maxi(0, ps.lives_remaining - 1)
		if ps.lives_remaining <= 0:
			ps.forfeited = true
			ps.alive = false
			if active_non_forfeited_count() == 0:
				phase = Phase.FINISHED
	return {
		"life_gen": ps.life_gen,
		"forfeited": ps.forfeited,
		"lives_remaining": ps.lives_remaining,
		"team_wipe": is_coop_team_wipe(),
	}


func record_coin_or_1up(slot: int, _is_one_up: bool) -> int:
	var ps: PlayerSessionState = get_player(slot)
	if ps == null or not ps.lives_active:
		return -1
	if rules.coins_and_1ups_grant_lives:
		ps.lives_remaining += 1
	return ps.lives_remaining


func submit_goal_touch(
	slot: int,
	end_piece: MultiplayerRulesConfig.EndPiece,
	took_fatal_same_tick: bool = false,
) -> void:
	_pending_goal_touches.append({
		"slot": slot,
		"end_piece": end_piece,
		"took_fatal_same_tick": took_fatal_same_tick,
	})


func finalize_tick_goal_touches() -> Array[Dictionary]:
	if _pending_goal_touches.is_empty():
		return []
	var batch: Array[Dictionary] = _pending_goal_touches.duplicate()
	_pending_goal_touches.clear()
	var results: Array[Dictionary] = []
	var valid_candidates: Array[int] = []
	var piece_by_slot: Dictionary = {}
	for touch: Dictionary in batch:
		var slot: int = int(touch["slot"])
		var piece: MultiplayerRulesConfig.EndPiece = int(touch["end_piece"]) as MultiplayerRulesConfig.EndPiece
		if phase == Phase.FINISHED:
			results.append(_record_goal_result(slot, piece, GoalOutcome.DENIED_FINISHED))
			continue
		if bool(touch["took_fatal_same_tick"]):
			results.append(_record_goal_result(slot, piece, GoalOutcome.DENIED_FATAL_SAME_TICK))
			continue
		var ps: PlayerSessionState = get_player(slot)
		if not ownership.is_slot_goal_qualified(slot, ps, rules):
			results.append(_record_goal_result(slot, piece, GoalOutcome.DENIED_UNQUALIFIED))
			continue
		valid_candidates.append(slot)
		piece_by_slot[slot] = piece

	if valid_candidates.is_empty():
		return results
	if rules.mode == MultiplayerRulesConfig.Mode.COOP:
		var coop_chosen: int = resolve_tie_breaker(valid_candidates)
		var coop_piece: MultiplayerRulesConfig.EndPiece = int(
			piece_by_slot[coop_chosen]
		) as MultiplayerRulesConfig.EndPiece
		winner_slot = coop_chosen
		coop_team_cleared = true
		warps_locked = rules.lock_warps_after_first_win
		phase = Phase.FINISHED
		results.append(_record_goal_result(coop_chosen, coop_piece, GoalOutcome.COOP_CLEAR))
		for other_slot: int in valid_candidates:
			if other_slot != coop_chosen:
				var op: MultiplayerRulesConfig.EndPiece = int(
					piece_by_slot[other_slot]
				) as MultiplayerRulesConfig.EndPiece
				results.append(_record_goal_result(other_slot, op, GoalOutcome.COOP_CLEAR))
		return results
	if winner_slot < 0:
		var chosen: int = resolve_tie_breaker(valid_candidates)
		var win_piece: MultiplayerRulesConfig.EndPiece = int(piece_by_slot[chosen]) as MultiplayerRulesConfig.EndPiece
		winner_slot = chosen
		warps_locked = rules.lock_warps_after_first_win
		results.append(_record_goal_result(chosen, win_piece, GoalOutcome.WINNER))
		if rules.end_piece_allows_late_touch_loses(win_piece) and rules.post_win_window_ticks > 0:
			phase = Phase.POST_WIN_WINDOW
			post_win_ticks_remaining = rules.post_win_window_ticks
		else:
			phase = Phase.FINISHED
		for other_slot: int in valid_candidates:
			if other_slot != chosen:
				var op: MultiplayerRulesConfig.EndPiece = int(piece_by_slot[other_slot]) as MultiplayerRulesConfig.EndPiece
				var out_kind: GoalOutcome = (
					GoalOutcome.LATE_TOUCH_LOSES if rules.end_piece_allows_late_touch_loses(op)
					else GoalOutcome.EARLY_SETTLEMENT
				)
				results.append(_record_goal_result(other_slot, op, out_kind))
	else:
		for late_slot: int in valid_candidates:
			var lp: MultiplayerRulesConfig.EndPiece = int(piece_by_slot[late_slot]) as MultiplayerRulesConfig.EndPiece
			var outcome: GoalOutcome = (
				GoalOutcome.LATE_TOUCH_LOSES if rules.end_piece_allows_late_touch_loses(lp)
				else GoalOutcome.EARLY_SETTLEMENT
			)
			results.append(_record_goal_result(late_slot, lp, outcome))
	return results


func _record_goal_result(
	slot: int,
	end_piece: MultiplayerRulesConfig.EndPiece,
	outcome: GoalOutcome,
) -> Dictionary:
	var rec: Dictionary = {
		"slot": slot,
		"tick": world_tick,
		"end_piece": end_piece,
		"outcome": outcome,
	}
	finish_records.append(rec)
	return rec


func _evaluate_restart_votes() -> Dictionary:
	var required: int = active_non_forfeited_count()
	if required <= 0:
		return {"triggered": false, "votes": 0, "required": 0}
	var yes_count: int = 0
	for slot: int in players:
		var ps: PlayerSessionState = players[slot]
		if ps.connected and not ps.forfeited and bool(restart_votes.get(slot, false)):
			yes_count += 1
	if yes_count >= required:
		execute_full_match_restart(true)
		return {"triggered": true, "votes": yes_count, "required": required, "clock_reset": rules.vote_restart_resets_clock}
	return {"triggered": false, "votes": yes_count, "required": required}


func activate_checkpoint(slot: int, pos: Vector2) -> Dictionary:
	var ps: PlayerSessionState = get_player(slot)
	if ps == null:
		return {"activated": false}
	var zone_id: String = zones.resolve_zone_for_pos(pos)
	ps.has_personal_checkpoint = true
	ps.personal_checkpoint_pos = pos
	ps.personal_checkpoint_zone = zone_id
	if rules.mode == MultiplayerRulesConfig.Mode.COOP:
		coop_checkpoint_active = true
		coop_checkpoint_pos = pos
		coop_checkpoint_zone = zone_id
	return {"activated": true, "zone_id": zone_id, "shared": rules.mode == MultiplayerRulesConfig.Mode.COOP}


func is_coop_team_wipe() -> bool:
	if rules.mode != MultiplayerRulesConfig.Mode.COOP:
		return false
	var has_active: bool = false
	for slot: int in players:
		var ps: PlayerSessionState = players[slot]
		if ps != null and ps.connected and not ps.forfeited:
			has_active = true
			if ps.alive:
				return false
	return has_active


func get_coop_respawn_options(slot: int, teammate_positions: Dictionary = {}) -> Array[Dictionary]:
	var options: Array[Dictionary] = [{"option": CoopRespawnOption.START, "zone_id": "MAIN"}]
	var ps: PlayerSessionState = get_player(slot)
	var has_cp: bool = coop_checkpoint_active or (ps != null and ps.has_personal_checkpoint)
	if has_cp:
		var cp_zone: String = coop_checkpoint_zone if coop_checkpoint_active else ps.personal_checkpoint_zone
		var cp_pos: Vector2 = coop_checkpoint_pos if coop_checkpoint_active else ps.personal_checkpoint_pos
		options.append({"option": CoopRespawnOption.CHECKPOINT, "zone_id": cp_zone, "pos": cp_pos})
	for other_slot: int in players:
		if int(other_slot) == slot:
			continue
		var mate: PlayerSessionState = players[other_slot]
		if mate != null and mate.connected and not mate.forfeited and mate.alive and mate.swallowed_by_yoshi_slot < 0:
			var mpos: Vector2 = teammate_positions.get(int(other_slot), Vector2.ZERO) as Vector2
			options.append({
				"option": CoopRespawnOption.TEAMMATE,
				"teammate_slot": int(other_slot),
				"zone_id": mate.zone_id,
				"pos": mpos,
			})
	return options


func resolve_coop_respawn(
	slot: int,
	option: CoopRespawnOption,
	target_teammate_slot: int = -1,
	start_pos: Vector2 = Vector2.ZERO,
	teammate_positions: Dictionary = {},
) -> Dictionary:
	var ps: PlayerSessionState = get_player(slot)
	if ps == null or ps.forfeited:
		return {"respawned": false}
	var dest_zone: String = "MAIN"
	var dest_pos: Vector2 = start_pos
	var resolved_opt: CoopRespawnOption = option
	var fallback: bool = false

	if option == CoopRespawnOption.TEAMMATE:
		var mate: PlayerSessionState = get_player(target_teammate_slot)
		if mate != null and mate.connected and not mate.forfeited and mate.alive and mate.swallowed_by_yoshi_slot < 0:
			dest_zone = mate.zone_id
			var base_pos: Vector2 = teammate_positions.get(target_teammate_slot, start_pos) as Vector2
			dest_pos = base_pos + Vector2(0.0, -16.0)
			ps.grant_coop_warp_protection(rules)
		else:
			fallback = true
			resolved_opt = CoopRespawnOption.CHECKPOINT if coop_checkpoint_active else CoopRespawnOption.START
	if resolved_opt == CoopRespawnOption.CHECKPOINT:
		if coop_checkpoint_active:
			dest_zone = coop_checkpoint_zone
			dest_pos = coop_checkpoint_pos
		elif ps.has_personal_checkpoint:
			dest_zone = ps.personal_checkpoint_zone
			dest_pos = ps.personal_checkpoint_pos
		else:
			resolved_opt = CoopRespawnOption.START
		ps.grant_respawn_protection(rules)
	elif resolved_opt == CoopRespawnOption.START:
		dest_zone = "MAIN"
		dest_pos = start_pos
		ps.grant_respawn_protection(rules)

	ps.alive = true
	ps.powerup = Scr.cs_small
	ps.mount = PlayerSessionState.MountType.NONE
	ps.warp_phase = PlayerSessionState.WarpPhase.NONE
	ps.input_lock_mask = PlayerSessionState.LOCK_NONE
	ps.zone_id = dest_zone
	var zone_res: Dictionary = zones.set_player_zone(slot, dest_zone)
	return {
		"respawned": true,
		"option": resolved_opt,
		"fallback": fallback,
		"zone_id": dest_zone,
		"pos": dest_pos,
		"zone_result": zone_res,
	}


func resolve_coop_team_wipe(start_pos: Vector2 = Vector2.ZERO) -> Dictionary:
	var opt: CoopRespawnOption = (
		CoopRespawnOption.CHECKPOINT if coop_checkpoint_active else CoopRespawnOption.START
	)
	var respawned_slots: Array[int] = []
	for slot: int in players:
		var ps: PlayerSessionState = players[slot]
		if ps != null and ps.connected and not ps.forfeited:
			var res: Dictionary = resolve_coop_respawn(int(slot), opt, -1, start_pos)
			if bool(res.get("respawned", false)):
				respawned_slots.append(int(slot))
	return {"respawned_slots": respawned_slots, "option": opt}


func _build_random_slot_order(seed_val: int) -> void:
	_random_slot_order.clear()
	for slot: int in players.keys():
		_random_slot_order.append(int(slot))
	_random_slot_order.sort()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_val
	for i: int in range(_random_slot_order.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: int = _random_slot_order[i]
		_random_slot_order[i] = _random_slot_order[j]
		_random_slot_order[j] = tmp
