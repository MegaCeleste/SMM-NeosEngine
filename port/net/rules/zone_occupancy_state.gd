class_name ZoneOccupancyState
extends RefCounted
## Layer 1 zone occupancy, persistent broken tiles, entity respawn, and switches.

enum EntityState { ALIVE, HELD, DEFEATED, CONSUMED, DESPAWNED }

var active_players_in_zone: Dictionary = {}
var broken_tiles: Dictionary = {}
var zone_entities: Dictionary = {}

var _zone_regions: Dictionary = {}
var _player_zone: Dictionary = {}
var _zone_was_emptied: Dictionary = {}
var _global_onoff: bool = false
var _global_pswitch_ticks: int = 0
var _zone_onoff: Dictionary = {}
var _zone_pswitch_ticks: Dictionary = {}


func register_zone_region(zone_id: String, bounds: Rect2) -> void:
	_zone_regions[zone_id] = bounds


func resolve_zone_for_pos(pos: Vector2) -> String:
	for zone_id: String in _zone_regions:
		var bounds: Rect2 = _zone_regions[zone_id]
		if bounds.has_point(pos):
			return zone_id
	return "MAIN"


func set_player_zone(slot: int, next_zone: String) -> Dictionary:
	var prev_zone: String = str(_player_zone.get(slot, ""))
	var old_emptied: bool = false
	if not prev_zone.is_empty() and prev_zone != next_zone:
		var prev_list: Array = active_players_in_zone.get(prev_zone, [])
		prev_list.erase(slot)
		if prev_list.is_empty():
			active_players_in_zone.erase(prev_zone)
			_zone_was_emptied[prev_zone] = true
			old_emptied = true
		else:
			active_players_in_zone[prev_zone] = prev_list

	_player_zone[slot] = next_zone
	var next_list: Array = active_players_in_zone.get(next_zone, [])
	var reentered_empty: bool = false
	var respawned: Array[String] = []
	if not next_list.has(slot):
		if next_list.is_empty() and bool(_zone_was_emptied.get(next_zone, false)):
			reentered_empty = true
			_zone_was_emptied[next_zone] = false
			respawned = _respawn_zone_entities(next_zone)
		next_list.append(slot)
		active_players_in_zone[next_zone] = next_list
	return {
		"old_zone_emptied": old_emptied,
		"reentered_empty_zone": reentered_empty,
		"respawned_entity_ids": respawned,
	}


func remove_player(slot: int) -> bool:
	var prev_zone: String = str(_player_zone.get(slot, ""))
	_player_zone.erase(slot)
	if prev_zone.is_empty():
		return false
	var prev_list: Array = active_players_in_zone.get(prev_zone, [])
	prev_list.erase(slot)
	if prev_list.is_empty():
		active_players_in_zone.erase(prev_zone)
		_zone_was_emptied[prev_zone] = true
		return true
	active_players_in_zone[prev_zone] = prev_list
	return false


func record_broken_tile(tile_coord: Vector2i, kind: String = "brick") -> void:
	broken_tiles[tile_coord] = {"kind": kind}


func is_tile_broken(tile_coord: Vector2i) -> bool:
	return broken_tiles.has(tile_coord)


func register_zone_entity(
	entity_key: String,
	zone_id: String,
	source: MultiplayerRulesConfig.ItemSource,
	item_kind: MultiplayerRulesConfig.ItemKind,
	respawn_on_zone_reenter: bool = true,
	respawn_cooldown_ticks: int = 0,
) -> void:
	zone_entities[entity_key] = {
		"zone_id": zone_id,
		"source": source,
		"item_kind": item_kind,
		"state": EntityState.ALIVE,
		"respawn_on_zone_reenter": respawn_on_zone_reenter,
		"respawn_cooldown_ticks": respawn_cooldown_ticks,
		"respawn_timer_ticks": 0,
	}


func set_entity_state(entity_key: String, next_state: EntityState) -> void:
	if not zone_entities.has(entity_key):
		return
	var entry: Dictionary = zone_entities[entity_key]
	entry["state"] = next_state
	if next_state == EntityState.DESPAWNED or next_state == EntityState.CONSUMED:
		var cooldown: int = int(entry.get("respawn_cooldown_ticks", 0))
		if cooldown > 0 and next_state == EntityState.DESPAWNED:
			entry["respawn_timer_ticks"] = cooldown


func get_entity_state(entity_key: String) -> EntityState:
	if not zone_entities.has(entity_key):
		return EntityState.ALIVE
	return int(zone_entities[entity_key].get("state", EntityState.ALIVE)) as EntityState


func step_timers() -> void:
	for entity_key: String in zone_entities:
		var entry: Dictionary = zone_entities[entity_key]
		var timer: int = int(entry.get("respawn_timer_ticks", 0))
		if timer > 0:
			timer -= 1
			entry["respawn_timer_ticks"] = timer
			if timer == 0 and int(entry.get("state", EntityState.ALIVE)) == EntityState.DESPAWNED:
				entry["state"] = EntityState.ALIVE


func toggle_onoff(zone_id: String, rules: MultiplayerRulesConfig) -> bool:
	if rules.switch_scope == MultiplayerRulesConfig.SwitchScope.GLOBAL_SHARED:
		_global_onoff = not _global_onoff
		return _global_onoff
	var next_val: bool = not bool(_zone_onoff.get(zone_id, false))
	_zone_onoff[zone_id] = next_val
	return next_val


func get_onoff(zone_id: String, rules: MultiplayerRulesConfig) -> bool:
	if rules.switch_scope == MultiplayerRulesConfig.SwitchScope.GLOBAL_SHARED:
		return _global_onoff
	return bool(_zone_onoff.get(zone_id, false))


func trigger_pswitch(zone_id: String, duration_ticks: int, rules: MultiplayerRulesConfig) -> void:
	if rules.switch_scope == MultiplayerRulesConfig.SwitchScope.GLOBAL_SHARED:
		_global_pswitch_ticks = maxi(_global_pswitch_ticks, duration_ticks)
		return
	_zone_pswitch_ticks[zone_id] = maxi(int(_zone_pswitch_ticks.get(zone_id, 0)), duration_ticks)


func is_pswitch_active(zone_id: String, rules: MultiplayerRulesConfig) -> bool:
	return get_pswitch_ticks(zone_id, rules) > 0


func get_pswitch_ticks(zone_id: String, rules: MultiplayerRulesConfig) -> int:
	if rules.switch_scope == MultiplayerRulesConfig.SwitchScope.GLOBAL_SHARED:
		return _global_pswitch_ticks
	return int(_zone_pswitch_ticks.get(zone_id, 0))


func step_switches() -> void:
	if _global_pswitch_ticks > 0:
		_global_pswitch_ticks -= 1
	for z_id: String in _zone_pswitch_ticks.keys():
		var rem: int = int(_zone_pswitch_ticks[z_id])
		if rem > 0:
			_zone_pswitch_ticks[z_id] = rem - 1


func reset_full_match() -> void:
	broken_tiles.clear()
	_zone_was_emptied.clear()
	_global_onoff = false
	_global_pswitch_ticks = 0
	_zone_onoff.clear()
	_zone_pswitch_ticks.clear()
	for entity_key: String in zone_entities:
		var entry: Dictionary = zone_entities[entity_key]
		entry["state"] = EntityState.ALIVE
		entry["respawn_timer_ticks"] = 0


func _respawn_zone_entities(zone_id: String) -> Array[String]:
	var respawned: Array[String] = []
	for entity_key: String in zone_entities:
		var entry: Dictionary = zone_entities[entity_key]
		if str(entry.get("zone_id", "")) != zone_id:
			continue
		if not bool(entry.get("respawn_on_zone_reenter", false)):
			continue
		var st: int = int(entry.get("state", EntityState.ALIVE))
		if st == EntityState.DEFEATED or st == EntityState.DESPAWNED:
			entry["state"] = EntityState.ALIVE
			entry["respawn_timer_ticks"] = 0
			respawned.append(entity_key)
	return respawned
