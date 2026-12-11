class_name StyleInteractionRules
extends RefCounted
## Authoritative M6 rules for player grab/throw/struggle and Yoshi mount/swallow interactions.


static func try_begin_player_grab(
	room: MatchRoomState,
	holder_slot: int,
	target_slot: int,
	style: float = -1.0,
	same_level_grounded: bool = true,
	facing_target: bool = true,
	holder_busy: bool = false,
	target_busy: bool = false,
) -> Dictionary:
	if room == null or holder_slot == target_slot:
		return {"grabbed": false, "reason": "invalid_target"}
	if not room.rules.allow_player_grab(style):
		return {"grabbed": false, "reason": "style_disabled"}
	var holder: PlayerSessionState = room.get_player(holder_slot)
	var target: PlayerSessionState = room.get_player(target_slot)
	if holder == null or target == null or not holder.alive or not target.alive:
		return {"grabbed": false, "reason": "missing_or_dead"}
	if holder.forfeited or target.forfeited or not holder.connected or not target.connected:
		return {"grabbed": false, "reason": "inactive_player"}
	if holder_busy or target_busy:
		return {"grabbed": false, "reason": "busy"}
	if not same_level_grounded:
		return {"grabbed": false, "reason": "not_same_level_grounded"}
	if not facing_target:
		return {"grabbed": false, "reason": "not_facing_target"}
	if holder.holding_player_slot >= 0 or holder.grabbed_by_slot >= 0 or holder.swallowed_by_yoshi_slot >= 0:
		return {"grabbed": false, "reason": "holder_occupied"}
	if target.holding_player_slot >= 0 or target.grabbed_by_slot >= 0 or target.swallowed_by_yoshi_slot >= 0:
		return {"grabbed": false, "reason": "target_occupied"}
	if not target.held_item_kind.is_empty():
		return {"grabbed": false, "reason": "target_holding_item"}
	if target.grab_cooldown_ticks > 0:
		return {"grabbed": false, "reason": "cooldown"}

	holder.holding_player_slot = target_slot
	target.grabbed_by_slot = holder_slot
	target.grab_struggle_flips = 0
	target.grab_struggle_last_dir = 0
	target.input_lock_mask |= PlayerSessionState.LOCK_GRABBED
	return {"grabbed": true, "holder_slot": holder_slot, "target_slot": target_slot, "reason": "ok"}


static func resolve_same_tick_grabs(
	room: MatchRoomState,
	requests: Array[Dictionary],
	style: float = -1.0,
) -> Dictionary:
	if room == null or requests.is_empty():
		return {"winner_slot": -1, "result": {"grabbed": false, "reason": "empty"}}
	var candidates: Array[int] = []
	var by_holder: Dictionary = {}
	for req: Dictionary in requests:
		var h_slot: int = int(req.get("holder_slot", -1))
		if h_slot >= 0 and not by_holder.has(h_slot):
			candidates.append(h_slot)
			by_holder[h_slot] = req
	var winner: int = room.resolve_tie_breaker(candidates)
	if winner < 0:
		return {"winner_slot": -1, "result": {"grabbed": false, "reason": "no_winner"}}
	var win_req: Dictionary = by_holder[winner]
	var res: Dictionary = try_begin_player_grab(
		room,
		winner,
		int(win_req.get("target_slot", -1)),
		style,
		bool(win_req.get("same_level_grounded", true)),
		bool(win_req.get("facing_target", true)),
		bool(win_req.get("holder_busy", false)),
		bool(win_req.get("target_busy", false))
	)
	return {"winner_slot": winner, "result": res}


static func release_or_throw_player(
	room: MatchRoomState,
	holder_slot: int,
	dir_x: float,
	down_held: bool = false,
) -> Dictionary:
	if room == null:
		return {"released": false}
	var holder: PlayerSessionState = room.get_player(holder_slot)
	if holder == null or holder.holding_player_slot < 0:
		return {"released": false}
	var target_slot: int = holder.holding_player_slot
	var target: PlayerSessionState = room.get_player(target_slot)
	holder.holding_player_slot = -1
	var gentle: bool = (
		room.rules.mode == MultiplayerRulesConfig.Mode.COOP
		and room.rules.allow_gentle_drop_in_coop
		and down_held
	)
	var sign_dir: float = -1.0 if dir_x < 0.0 else 1.0
	var vel: Vector2 = (
		Vector2.ZERO if gentle
		else Vector2(sign_dir * room.rules.grab_throw_speed_x, room.rules.grab_throw_speed_y)
	)
	if target != null:
		target.grabbed_by_slot = -1
		target.input_lock_mask &= ~PlayerSessionState.LOCK_GRABBED
		target.grab_struggle_flips = 0
		target.grab_struggle_last_dir = 0
		target.grab_cooldown_ticks = room.rules.grab_release_cooldown_ticks
	return {
		"released": true,
		"action": "gentle_drop" if gentle else "throw",
		"holder_slot": holder_slot,
		"target_slot": target_slot,
		"velocity": vel,
	}


static func apply_struggle_input(
	room: MatchRoomState,
	held_slot: int,
	dir_x: int,
	jump_pressed: bool,
) -> Dictionary:
	if room == null:
		return {"escaped": false, "flips": 0}
	var held: PlayerSessionState = room.get_player(held_slot)
	if held == null or held.grabbed_by_slot < 0:
		return {"escaped": false, "flips": 0}
	if dir_x != 0 and dir_x != held.grab_struggle_last_dir:
		held.grab_struggle_last_dir = dir_x
		held.grab_struggle_flips += 1
	var flips_ok: bool = held.grab_struggle_flips >= room.rules.grab_struggle_flips_required
	var jump_ok: bool = jump_pressed or not room.rules.grab_struggle_requires_jump
	if not (flips_ok and jump_ok):
		return {"escaped": false, "flips": held.grab_struggle_flips}

	var holder_slot: int = held.grabbed_by_slot
	var holder: PlayerSessionState = room.get_player(holder_slot)
	if holder != null and holder.holding_player_slot == held_slot:
		holder.holding_player_slot = -1
	held.grabbed_by_slot = -1
	held.input_lock_mask &= ~PlayerSessionState.LOCK_GRABBED
	held.grab_struggle_flips = 0
	held.grab_struggle_last_dir = 0
	held.grab_cooldown_ticks = room.rules.grab_release_cooldown_ticks
	return {
		"escaped": true,
		"holder_slot": holder_slot,
		"held_slot": held_slot,
		"launch_vy": -2.8,
	}


static func cancel_player_grab(room: MatchRoomState, slot: int) -> Dictionary:
	if room == null:
		return {"cancelled": false}
	var ps: PlayerSessionState = room.get_player(slot)
	if ps == null:
		return {"cancelled": false}
	var changed: bool = false
	if ps.holding_player_slot >= 0:
		var victim: PlayerSessionState = room.get_player(ps.holding_player_slot)
		if victim != null:
			victim.grabbed_by_slot = -1
			victim.input_lock_mask &= ~PlayerSessionState.LOCK_GRABBED
			victim.grab_struggle_flips = 0
			victim.grab_struggle_last_dir = 0
			victim.grab_cooldown_ticks = room.rules.grab_release_cooldown_ticks
		ps.holding_player_slot = -1
		changed = true
	if ps.grabbed_by_slot >= 0:
		var holder: PlayerSessionState = room.get_player(ps.grabbed_by_slot)
		if holder != null and holder.holding_player_slot == slot:
			holder.holding_player_slot = -1
		ps.grabbed_by_slot = -1
		ps.input_lock_mask &= ~PlayerSessionState.LOCK_GRABBED
		ps.grab_struggle_flips = 0
		ps.grab_struggle_last_dir = 0
		changed = true
	return {"cancelled": changed}


static func assign_mount(
	room: MatchRoomState,
	slot: int,
	mount_type: PlayerSessionState.MountType,
) -> Dictionary:
	if room == null:
		return {"assigned": false}
	var ps: PlayerSessionState = room.get_player(slot)
	if ps == null or not ps.alive:
		return {"assigned": false}
	ps.mount = mount_type
	ps.mount_owner_slot = slot if mount_type != PlayerSessionState.MountType.NONE else -1
	return {"assigned": true, "slot": slot, "mount": mount_type}


static func dismount_or_knockoff(
	room: MatchRoomState,
	slot: int,
	is_knockoff: bool = false,
) -> Dictionary:
	if room == null:
		return {"dismounted": false}
	var ps: PlayerSessionState = room.get_player(slot)
	if ps == null or ps.mount == PlayerSessionState.MountType.NONE:
		return {"dismounted": false}
	var released_slot: int = -1
	if ps.yoshi_swallowed_slot >= 0:
		var spit_res: Dictionary = spit_swallowed_player(room, slot, 1.0)
		if bool(spit_res.get("spit", false)):
			released_slot = int(spit_res.get("victim_slot", -1))
	var prev_mount: PlayerSessionState.MountType = ps.mount
	ps.mount = PlayerSessionState.MountType.NONE
	ps.mount_owner_slot = -1
	return {
		"dismounted": true,
		"knocked_off": is_knockoff,
		"previous_mount": prev_mount,
		"released_swallowed_slot": released_slot,
	}


static func try_yoshi_swallow_player(
	room: MatchRoomState,
	rider_slot: int,
	victim_slot: int,
) -> Dictionary:
	if room == null or rider_slot == victim_slot:
		return {"swallowed": false, "reason": "invalid_target"}
	var rider: PlayerSessionState = room.get_player(rider_slot)
	var victim: PlayerSessionState = room.get_player(victim_slot)
	if rider == null or victim == null or not rider.alive or not victim.alive:
		return {"swallowed": false, "reason": "missing_or_dead"}
	if rider.mount != PlayerSessionState.MountType.YOSHI or rider.mount_owner_slot != rider_slot:
		return {"swallowed": false, "reason": "no_owned_yoshi"}
	if rider.yoshi_swallowed_slot >= 0 or victim.swallowed_by_yoshi_slot >= 0:
		return {"swallowed": false, "reason": "mouth_occupied"}
	if victim.star_invincible_ticks > 0:
		return {"swallowed": false, "reason": "victim_star"}
	if victim.grab_cooldown_ticks > 0:
		return {"swallowed": false, "reason": "cooldown"}

	cancel_player_grab(room, victim_slot)
	rider.yoshi_swallowed_slot = victim_slot
	victim.swallowed_by_yoshi_slot = rider_slot
	victim.yoshi_swallow_ticks = room.rules.yoshi_swallow_max_ticks
	victim.grab_struggle_flips = 0
	victim.grab_struggle_last_dir = 0
	victim.input_lock_mask |= PlayerSessionState.LOCK_SWALLOWED

	var stolen_keys: Array[int] = []
	var stole_flag: bool = false
	if room.rules.mode == MultiplayerRulesConfig.Mode.VERSUS:
		if room.rules.yoshi_swallow_steals_keys:
			stolen_keys = room.ownership.transfer_keys(victim_slot, rider_slot, false)
		if room.rules.yoshi_swallow_steals_black_flag:
			stole_flag = room.ownership.transfer_black_flag(victim_slot, rider_slot)
	return {
		"swallowed": true,
		"rider_slot": rider_slot,
		"victim_slot": victim_slot,
		"stolen_keys": stolen_keys,
		"stole_black_flag": stole_flag,
	}


static func spit_swallowed_player(
	room: MatchRoomState,
	rider_slot: int,
	dir_x: float,
) -> Dictionary:
	if room == null:
		return {"spit": false}
	var rider: PlayerSessionState = room.get_player(rider_slot)
	if rider == null or rider.yoshi_swallowed_slot < 0:
		return {"spit": false}
	var victim_slot: int = rider.yoshi_swallowed_slot
	var victim: PlayerSessionState = room.get_player(victim_slot)
	rider.yoshi_swallowed_slot = -1
	if victim != null:
		victim.swallowed_by_yoshi_slot = -1
		victim.yoshi_swallow_ticks = 0
		victim.grab_struggle_flips = 0
		victim.grab_struggle_last_dir = 0
		victim.input_lock_mask &= ~PlayerSessionState.LOCK_SWALLOWED
		victim.grab_cooldown_ticks = room.rules.grab_release_cooldown_ticks
	var sign_dir: float = -1.0 if dir_x < 0.0 else 1.0
	return {
		"spit": true,
		"rider_slot": rider_slot,
		"victim_slot": victim_slot,
		"velocity": Vector2(sign_dir * room.rules.yoshi_swallow_spit_speed_x, -1.5),
	}


static func apply_yoshi_struggle_or_timeout(
	room: MatchRoomState,
	victim_slot: int,
	dir_x: int,
	jump_pressed: bool,
) -> Dictionary:
	if room == null:
		return {"escaped": false}
	var victim: PlayerSessionState = room.get_player(victim_slot)
	if victim == null or victim.swallowed_by_yoshi_slot < 0:
		return {"escaped": false}
	var rider_slot: int = victim.swallowed_by_yoshi_slot
	if victim.yoshi_swallow_ticks <= 0:
		var timeout_res: Dictionary = spit_swallowed_player(room, rider_slot, 1.0)
		timeout_res["escaped"] = bool(timeout_res.get("spit", false))
		timeout_res["reason"] = "timeout"
		return timeout_res
	if dir_x != 0 and dir_x != victim.grab_struggle_last_dir:
		victim.grab_struggle_last_dir = dir_x
		victim.grab_struggle_flips += 1
	if victim.grab_struggle_flips >= room.rules.yoshi_swallow_struggle_flips and jump_pressed:
		var res: Dictionary = spit_swallowed_player(room, rider_slot, float(dir_x if dir_x != 0 else 1))
		res["escaped"] = bool(res.get("spit", false))
		res["reason"] = "struggle"
		return res
	return {"escaped": false, "flips": victim.grab_struggle_flips}
