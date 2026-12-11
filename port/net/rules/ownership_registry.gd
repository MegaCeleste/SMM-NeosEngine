class_name OwnershipRegistry
extends RefCounted
## Layer 3 transferable ownership: keys, unlocked doors, pink coins, and clear conditions.

enum ClearConditionKind {
	NONE,
	COUNT_DEFEAT_ENEMIES,
	COUNT_COLLECT_COINS,
	STATE_POWERUP,
	STATE_HOLDING_ITEM,
	STATE_MOUNT,
}

var keys: Array[Dictionary] = []
var unlocked_doors: Dictionary = {}
var pink_coins_total: int = 0
var pink_coins_collected_mask: int = 0

var condition_kind: ClearConditionKind = ClearConditionKind.NONE
var condition_target_count: int = 0
var condition_current_count: int = 0
var condition_required_powerup: float = Scr.cs_small
var condition_required_item: String = ""
var condition_required_mount: PlayerSessionState.MountType = PlayerSessionState.MountType.NONE
var goal_qualified_slot: int = -1
var coop_condition_completed: bool = false

var _next_key_id: int = 1


func grant_key(owner_slot: int, zone_id: String = "MAIN") -> int:
	var key_id: int = _next_key_id
	_next_key_id += 1
	keys.append({
		"key_id": key_id,
		"owner_slot": owner_slot,
		"zone_id": zone_id,
		"in_bubble": false,
		"bubble_pos": Vector2.ZERO,
		"bubble_ticks": 0,
	})
	return key_id


func key_count_for_slot(slot: int) -> int:
	var count: int = 0
	for entry: Dictionary in keys:
		if not bool(entry.get("in_bubble", false)) and int(entry.get("owner_slot", -1)) == slot:
			count += 1
	return count


func consume_key(slot: int) -> int:
	for i: int in keys.size():
		var entry: Dictionary = keys[i]
		if not bool(entry.get("in_bubble", false)) and int(entry.get("owner_slot", -1)) == slot:
			var key_id: int = int(entry.get("key_id", 0))
			keys.remove_at(i)
			return key_id
	return 0


func transfer_keys(from_slot: int, to_slot: int, transfer_all: bool = false) -> Array[int]:
	var moved: Array[int] = []
	if from_slot == to_slot:
		return moved
	for entry: Dictionary in keys:
		if not bool(entry.get("in_bubble", false)) and int(entry.get("owner_slot", -1)) == from_slot:
			entry["owner_slot"] = to_slot
			moved.append(int(entry.get("key_id", 0)))
			if not transfer_all:
				break
	return moved


func drop_keys_to_bubble(slot: int, pos: Vector2, zone_id: String, bubble_ticks: int = 300) -> Array[int]:
	var dropped: Array[int] = []
	for entry: Dictionary in keys:
		if not bool(entry.get("in_bubble", false)) and int(entry.get("owner_slot", -1)) == slot:
			entry["in_bubble"] = true
			entry["bubble_pos"] = pos
			entry["zone_id"] = zone_id
			entry["bubble_ticks"] = bubble_ticks
			dropped.append(int(entry.get("key_id", 0)))
	return dropped


func claim_bubble_key(key_id: int, slot: int) -> bool:
	for entry: Dictionary in keys:
		if int(entry.get("key_id", 0)) == key_id and bool(entry.get("in_bubble", false)):
			entry["in_bubble"] = false
			entry["owner_slot"] = slot
			entry["bubble_ticks"] = 0
			return true
	return false


func step_bubbles() -> void:
	for i: int in range(keys.size() - 1, -1, -1):
		var entry: Dictionary = keys[i]
		if bool(entry.get("in_bubble", false)):
			var rem: int = int(entry.get("bubble_ticks", 0)) - 1
			entry["bubble_ticks"] = rem
			if rem <= 0:
				keys.remove_at(i)


func is_door_unlocked(door_id: String) -> bool:
	return bool(unlocked_doors.get(door_id, false))


func try_unlock_door(door_id: String, slot: int) -> Dictionary:
	if is_door_unlocked(door_id):
		return {"allowed": true, "unlocked_now": false, "consumed_key_id": 0}
	var consumed: int = consume_key(slot)
	if consumed <= 0:
		return {"allowed": false, "unlocked_now": false, "consumed_key_id": 0}
	unlocked_doors[door_id] = true
	return {"allowed": true, "unlocked_now": true, "consumed_key_id": consumed}


func configure_pink_coins(total: int) -> void:
	pink_coins_total = maxi(0, total)
	pink_coins_collected_mask = 0


func collect_pink_coin(coin_index: int, collector_slot: int, zone_id: String = "MAIN") -> Dictionary:
	if coin_index < 0 or coin_index >= 31:
		return {"collected": false, "count": _pink_coin_count(), "total": pink_coins_total, "spawned_key_id": 0}
	var bit: int = 1 << coin_index
	if (pink_coins_collected_mask & bit) != 0:
		return {"collected": false, "count": _pink_coin_count(), "total": pink_coins_total, "spawned_key_id": 0}
	pink_coins_collected_mask |= bit
	var count: int = _pink_coin_count()
	var spawned_key_id: int = 0
	var key_slot: int = -1
	if pink_coins_total > 0 and count >= pink_coins_total:
		spawned_key_id = grant_key(collector_slot, zone_id)
		key_slot = collector_slot
	return {
		"collected": true,
		"count": count,
		"total": pink_coins_total,
		"spawned_key_id": spawned_key_id,
		"key_awarded_slot": key_slot,
	}


func configure_count_condition(kind: ClearConditionKind, target: int) -> void:
	condition_kind = kind
	condition_target_count = maxi(0, target)
	condition_current_count = 0
	goal_qualified_slot = -1


func configure_state_condition(kind: ClearConditionKind, req_powerup: float, req_item: String = "") -> void:
	condition_kind = kind
	condition_required_powerup = req_powerup
	condition_required_item = req_item
	goal_qualified_slot = -1
	coop_condition_completed = false


func configure_mount_condition(req_mount: PlayerSessionState.MountType) -> void:
	condition_kind = ClearConditionKind.STATE_MOUNT
	condition_required_mount = req_mount
	goal_qualified_slot = -1
	coop_condition_completed = false


func record_condition_progress(
	delta: int,
	actor_slot: int,
	is_environment: bool,
	rules: MultiplayerRulesConfig,
) -> Dictionary:
	var is_count: bool = (
		condition_kind == ClearConditionKind.COUNT_DEFEAT_ENEMIES
		or condition_kind == ClearConditionKind.COUNT_COLLECT_COINS
	)
	if not is_count:
		return {"qualified_slot": goal_qualified_slot, "awarded_now": false}
	condition_current_count = mini(condition_target_count, condition_current_count + maxi(0, delta))
	var awarded_now: bool = false
	var coop_now: bool = false
	if rules.mode == MultiplayerRulesConfig.Mode.COOP:
		if condition_current_count >= condition_target_count and not coop_condition_completed:
			coop_condition_completed = true
			coop_now = true
	elif condition_current_count >= condition_target_count and goal_qualified_slot == -1:
		if not is_environment or rules.env_kill_awards_clear_condition:
			if actor_slot >= 0:
				goal_qualified_slot = actor_slot
				awarded_now = true
	return {
		"current_count": condition_current_count,
		"target_count": condition_target_count,
		"qualified_slot": goal_qualified_slot,
		"awarded_now": awarded_now,
		"coop_completed": coop_condition_completed,
		"coop_completed_now": coop_now,
	}


func transfer_black_flag(from_slot: int, to_slot: int) -> bool:
	if goal_qualified_slot == from_slot and from_slot != to_slot and to_slot >= 0:
		goal_qualified_slot = to_slot
		return true
	return false


func clear_black_flag_on_death(slot: int) -> bool:
	if goal_qualified_slot == slot:
		goal_qualified_slot = -1
		return true
	return false


func is_slot_goal_qualified(
	slot: int, session: PlayerSessionState, rules: MultiplayerRulesConfig = null
) -> bool:
	match condition_kind:
		ClearConditionKind.NONE:
			return true
		ClearConditionKind.COUNT_DEFEAT_ENEMIES, ClearConditionKind.COUNT_COLLECT_COINS:
			if (rules != null and rules.mode == MultiplayerRulesConfig.Mode.COOP) or coop_condition_completed:
				return coop_condition_completed
			return goal_qualified_slot == slot
		ClearConditionKind.STATE_POWERUP:
			return session != null and session.powerup == condition_required_powerup
		ClearConditionKind.STATE_HOLDING_ITEM:
			return session != null and session.held_item_kind == condition_required_item
		ClearConditionKind.STATE_MOUNT:
			return session != null and session.mount == condition_required_mount
	return false


func reset_full_match() -> void:
	keys.clear()
	unlocked_doors.clear()
	pink_coins_collected_mask = 0
	condition_current_count = 0
	goal_qualified_slot = -1
	coop_condition_completed = false


func _pink_coin_count() -> int:
	var n: int = pink_coins_collected_mask
	var total: int = 0
	while n > 0:
		total += n & 1
		n >>= 1
	return total
