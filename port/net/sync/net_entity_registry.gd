class_name NetEntityRegistry
extends RefCounted
## Match-scoped, monotonically increasing identities for opt-in dynamic entities.

const EXTRA_SYNCABLE_TYPES: Dictionary = {
	A.obj_coin: true,
	A.obj_pink_coin: true,
	A.obj_key: true,
	A.obj_key_appear: true,
	A.obj_blockcoin: true,
	A.obj_veggiecoin: true,
	A.obj_checkpoint: true,
	A.obj_flagpole: true,
	A.obj_SMB_flag: true,
	A.obj_goalcard: true,
	A.obj_goalgate: true,
	A.obj_axe_smw: true,
	A.obj_player_goal_parent: true,
	A.obj_mario_pballon: true,
	A.obj_yoshi2: true,
	A.obj_kuriboshoe: true,
	A.obj_onoffplatform: true,
	A.obj_onoffplatform_blue: true,
	A.obj_onoffplatform_d: true,
	A.obj_door_exit: true,
	A.obj_door_lock_exit: true,
	A.obj_door_switch: true,
	A.obj_door_switch_exit: true,
	A.obj_enemy_dead: true,
	A.obj_stomped: true,
	A.obj_shard: true,
	A.obj_smoke: true,
	A.obj_explosion: true,
	A.obj_score: true,
	A.obj_powerupsprout: true,
	A.obj_sparkles_coin: true,
	A.obj_fireball: true,
	A.obj_superball: true,
	A.obj_link_arrow: true,
	A.obj_link_bomb: true,
}

var _next_id: int = 1
var _entities: Dictionary[int, WeakRef] = {}
var _types: Dictionary[int, int] = {}


func register(entity: GMObject) -> int:
	if entity.net_id != 0 and resolve(entity.net_id) == entity:
		if _types.get(entity.net_id) == entity.object_index:
			return entity.net_id
		_entities.erase(entity.net_id)
		_types.erase(entity.net_id)
	if _next_id > 0xffffffff:
		return 0
	var id: int = _next_id
	_next_id += 1
	entity.net_id = id
	_entities[id] = weakref(entity)
	_types[id] = entity.object_index
	return id


func resolve(id: int) -> GMObject:
	var reference: WeakRef = _entities.get(id)
	if reference == null:
		return null
	return reference.get_ref() as GMObject


static func is_syncable_entity(entity: GMObject) -> bool:
	if not is_instance_valid(entity) or entity._destroyed:
		return false
	if entity.object_index < 0 or entity.object_index > 65535:
		return false
	if entity.net_sync_enabled():
		return true
	if EXTRA_SYNCABLE_TYPES.has(entity.object_index):
		return true
	if GM.object_is_ancestor(entity.object_index, A.obj_player_goal_parent):
		return true
	return entity._cls != null and EntityRegistry.net_sync_enabled_for_class(entity._cls)


static func encode_visual_flags(entity: GMObject) -> int:
	var vis_bit: int = 1 if entity.visible else 0
	var fade_q: int = clampi(roundi((1.0 - clampf(entity.image_alpha, 0.0, 1.0)) * 15.0), 0, 15)
	var angle_q: int = posmod(roundi(entity.image_angle / 5.625), 64)
	return vis_bit | (fade_q << 1) | (angle_q << 5)


static func decode_visual_flags(flags: int) -> Dictionary:
	return {
		"visible": (flags & 1) != 0,
		"alpha": 1.0 - float((flags >> 1) & 0xF) / 15.0,
		"angle": float((flags >> 5) & 0x3F) * 5.625,
	}


func _is_syncable(entity: GMObject) -> bool:
	return entity._active and is_syncable_entity(entity)


func _is_global_sync(entity: GMObject) -> bool:
	if entity.net_sync_global():
		return true
	if (
		entity.object_index == A.obj_player_goal_parent
		or GM.object_is_ancestor(entity.object_index, A.obj_player_goal_parent)
		or entity.object_index == A.obj_mario_pballon
	):
		return true
	return entity._cls != null and EntityRegistry.net_sync_global_for_class(entity._cls)


func capture(entities: Array[GMObject]) -> Dictionary:
	var result: Dictionary = {}
	for entity: GMObject in entities:
		if not _is_syncable(entity):
			continue
		var id: int = register(entity)
		if id == 0:
			continue
		result[id] = {
			"type": entity.object_index,
			"x": roundi(entity.x * 4.0),
			"y": roundi(entity.y * 4.0),
			"vx": clampi(roundi(entity.hspeed * 16.0), -32768, 32767),
			"vy": clampi(roundi(entity.vspeed * 16.0), -32768, 32767),
			"sprite": entity.net_sync_sprite(),
			"frame": clampi(roundi(entity.net_sync_frame() * 16.0), -32768, 32767),
			"sx": clampi(roundi(entity.net_sync_scale_x() * 256.0), -32768, 32767),
			"sy": clampi(roundi(entity.net_sync_scale_y() * 256.0), -32768, 32767),
			"flags": encode_visual_flags(entity),
			"extra": entity.net_sync_extra(),
			"global": _is_global_sync(entity),
		}
	for id: int in _entities.keys():
		if not result.has(id):
			var entity: GMObject = resolve(id)
			if is_instance_valid(entity):
				entity.net_id = 0
			_entities.erase(id)
			_types.erase(id)
	return result


func dispose() -> void:
	for id: int in _entities:
		var entity: GMObject = resolve(id)
		if is_instance_valid(entity):
			entity.net_id = 0
	_entities.clear()
	_types.clear()
