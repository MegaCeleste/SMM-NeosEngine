class_name QuestionBlockLedger
extends RefCounted
## Tracks 4-tuple ?-block eligibility, spawned pickup lifecycle, and source separation.

enum PickupState { SPAWNED, HELD, COLLECTED, DESPAWNED }

var blocks: Dictionary = {}
var pickups: Dictionary = {}
var _next_pickup_id: int = 1


func register_block(
	block_id: String,
	content_kind: MultiplayerRulesConfig.ItemKind,
	player_count: int,
	max_override: int = -1,
) -> void:
	var cap: int = max_override if max_override > 0 else _default_cap_for_kind(content_kind, player_count)
	blocks[block_id] = {
		"block_id": block_id,
		"content_kind": content_kind,
		"source_kind": MultiplayerRulesConfig.ItemSource.BLOCK,
		"player_cap": maxi(1, cap),
		"total_dispensed": 0,
		"active_pickup_id": 0,
		"active_pickups": {},
		"activations": [],
		"collected_by": {},
		"recovered_after_death": {},
	}


func try_activate_block(
	block_id: String,
	instigator_slot: int,
	instigator_life_gen: int,
	tick: int,
	rules: MultiplayerRulesConfig,
	external_force: bool = false,
) -> Dictionary:
	if not blocks.has(block_id):
		return _reject("unregistered", false)
	var block: Dictionary = blocks[block_id]
	var kind: MultiplayerRulesConfig.ItemKind = int(block["content_kind"]) as MultiplayerRulesConfig.ItemKind
	if _has_blocking_active_pickup(block, kind, instigator_slot, external_force):
		return _reject("active_pickup_on_field", false)
	var denial: Dictionary = _check_eligibility(block, kind, instigator_slot, instigator_life_gen, rules, external_force)
	if not denial.is_empty():
		return denial
	return _dispense_from_block(block, kind, instigator_slot, instigator_life_gen, tick, rules)


func record_pickup_collected(pickup_id: int, collector_slot: int, collector_life_gen: int) -> Dictionary:
	if not pickups.has(pickup_id):
		return {"recorded": false}
	var pickup: Dictionary = pickups[pickup_id]
	if int(pickup["state"]) == PickupState.COLLECTED:
		return {"recorded": false}
	pickup["state"] = PickupState.COLLECTED
	pickup["collected_by_slot"] = collector_slot
	var block_id: String = str(pickup["source_block"])
	if blocks.has(block_id):
		var block: Dictionary = blocks[block_id]
		var collected_map: Dictionary = block["collected_by"]
		collected_map[collector_slot] = collector_life_gen
		_clear_active_pickup(block, pickup_id)
	pickups.erase(pickup_id)
	return {"recorded": true, "source_block": block_id, "collector_slot": collector_slot}


func record_pickup_despawned(pickup_id: int, reason: String = "despawned") -> void:
	if not pickups.has(pickup_id):
		return
	var pickup: Dictionary = pickups[pickup_id]
	if int(pickup["state"]) == PickupState.COLLECTED:
		return
	pickup["state"] = PickupState.DESPAWNED
	pickup["despawn_reason"] = reason
	var block_id: String = str(pickup["source_block"])
	if blocks.has(block_id):
		_clear_active_pickup(blocks[block_id], pickup_id)
	pickups.erase(pickup_id)


func mark_pickup_held(pickup_id: int, holder_slot: int) -> void:
	if not pickups.has(pickup_id):
		return
	pickups[pickup_id]["state"] = PickupState.HELD
	pickups[pickup_id]["holder_slot"] = holder_slot


func is_block_empty_for_slot(block_id: String, slot: int, life_gen: int) -> bool:
	if not blocks.has(block_id):
		return false
	var block: Dictionary = blocks[block_id]
	var kind: MultiplayerRulesConfig.ItemKind = int(block["content_kind"]) as MultiplayerRulesConfig.ItemKind
	if not _is_per_player_powerup_kind(kind):
		return int(block["total_dispensed"]) >= int(block["player_cap"])
	var collected_map: Dictionary = block["collected_by"]
	if int(collected_map.get(slot, -1)) == life_gen:
		return true
	var recovered_map: Dictionary = block["recovered_after_death"]
	var has_death_recovery: bool = life_gen > 0 and int(recovered_map.get(slot, -1)) != life_gen
	return int(block["total_dispensed"]) >= int(block["player_cap"]) and not has_death_recovery


func reset_full_match() -> void:
	pickups.clear()
	for block_id: String in blocks:
		var block: Dictionary = blocks[block_id]
		block["total_dispensed"] = 0
		block["active_pickup_id"] = 0
		block["active_pickups"] = {}
		block["activations"] = []
		block["collected_by"] = {}
		block["recovered_after_death"] = {}


func _check_eligibility(
	block: Dictionary,
	kind: MultiplayerRulesConfig.ItemKind,
	slot: int,
	life_gen: int,
	rules: MultiplayerRulesConfig,
	external_force: bool,
) -> Dictionary:
	var dispensed: int = int(block["total_dispensed"])
	var cap: int = int(block["player_cap"])
	var denial: Dictionary = {}
	if kind == MultiplayerRulesConfig.ItemKind.STAR and rules.star_block_single_dispense:
		if dispensed >= 1:
			denial = _reject("star_single_dispense", true)
	elif not _is_per_player_powerup_kind(kind):
		if dispensed >= cap:
			denial = _reject("single_dispense_exhausted", true)
	elif external_force or slot < 0:
		if dispensed >= cap:
			denial = _reject("cap_reached", true)
	else:
		var collected_map: Dictionary = block["collected_by"]
		var recovered_map: Dictionary = block["recovered_after_death"]
		var can_use_death_recovery: bool = life_gen > 0 and int(recovered_map.get(slot, -1)) != life_gen
		if int(collected_map.get(slot, -1)) == life_gen:
			denial = _reject("already_collected_this_life", true)
		elif dispensed >= cap and not can_use_death_recovery:
			denial = _reject("cap_reached", true)
	return denial


func _dispense_from_block(
	block: Dictionary,
	kind: MultiplayerRulesConfig.ItemKind,
	slot: int,
	life_gen: int,
	tick: int,
	rules: MultiplayerRulesConfig,
) -> Dictionary:
	var cap: int = int(block["player_cap"])
	var dispensed: int = int(block["total_dispensed"])
	if slot >= 0 and dispensed >= cap and life_gen > 0:
		block["recovered_after_death"][slot] = life_gen
	var spawned_kind: MultiplayerRulesConfig.ItemKind = kind
	if kind == MultiplayerRulesConfig.ItemKind.PROGRESSIVE_POWERUP and rules.progressive_block_forces_flower:
		spawned_kind = MultiplayerRulesConfig.ItemKind.PROGRESSIVE_POWERUP
	var pickup_id: int = _next_pickup_id
	_next_pickup_id += 1
	block["total_dispensed"] = dispensed + 1
	var tracks_active_pickup: bool = kind != MultiplayerRulesConfig.ItemKind.COIN
	if tracks_active_pickup:
		block["active_pickup_id"] = pickup_id
		(block["active_pickups"] as Dictionary)[pickup_id] = slot
	(block["activations"] as Array).append({
		"tick": tick,
		"instigator_slot": slot,
		"instigator_life_gen": life_gen,
		"pickup_id": pickup_id,
	})
	pickups[pickup_id] = {
		"pickup_id": pickup_id,
		"source_block": str(block["block_id"]),
		"item_kind": spawned_kind,
		"source_kind": MultiplayerRulesConfig.ItemSource.BLOCK,
		"instigator_slot": slot,
		"instigator_life_gen": life_gen,
		"state": PickupState.COLLECTED if not tracks_active_pickup else PickupState.SPAWNED,
		"collected_by_slot": slot if not tracks_active_pickup else -1,
	}
	var show_empty: bool = not _is_per_player_powerup_kind(kind) and int(block["total_dispensed"]) >= cap
	if _is_per_player_powerup_kind(kind) and int(block["total_dispensed"]) >= cap:
		show_empty = true
	return {
		"dispensed": true,
		"pickup_id": pickup_id,
		"reason": "ok",
		"show_empty": show_empty,
		"spawned_kind": spawned_kind,
	}


func _has_blocking_active_pickup(
	block: Dictionary,
	kind: MultiplayerRulesConfig.ItemKind,
	instigator_slot: int,
	external_force: bool,
) -> bool:
	var active_map: Dictionary = block["active_pickups"]
	if active_map.is_empty():
		return false
	if not _is_per_player_powerup_kind(kind) or external_force or instigator_slot < 0:
		return true
	for owner_slot: Variant in active_map.values():
		if int(owner_slot) == instigator_slot:
			return true
	return int(block["total_dispensed"]) >= int(block["player_cap"])


func _clear_active_pickup(block: Dictionary, pickup_id: int) -> void:
	var active_map: Dictionary = block["active_pickups"]
	active_map.erase(pickup_id)
	if active_map.is_empty():
		block["active_pickup_id"] = 0
	elif int(block["active_pickup_id"]) == pickup_id:
		block["active_pickup_id"] = int(active_map.keys()[active_map.size() - 1])


func _is_per_player_powerup_kind(kind: MultiplayerRulesConfig.ItemKind) -> bool:
	return (
		kind == MultiplayerRulesConfig.ItemKind.MUSHROOM
		or kind == MultiplayerRulesConfig.ItemKind.PROGRESSIVE_POWERUP
	)


func _default_cap_for_kind(kind: MultiplayerRulesConfig.ItemKind, player_count: int) -> int:
	if _is_per_player_powerup_kind(kind):
		return maxi(1, player_count)
	return 1


func _reject(reason: String, show_empty: bool) -> Dictionary:
	return {
		"dispensed": false,
		"pickup_id": 0,
		"reason": reason,
		"show_empty": show_empty,
		"spawned_kind": MultiplayerRulesConfig.ItemKind.MUSHROOM,
	}
