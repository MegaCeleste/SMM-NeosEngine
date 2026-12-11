class_name NetEntityRegistry
extends RefCounted
## Match-scoped, monotonically increasing identities for opt-in dynamic entities.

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


func _is_syncable(entity: GMObject) -> bool:
	if not is_instance_valid(entity) or entity._destroyed or not entity._active:
		return false
	if entity.object_index < 0 or entity.object_index > 65535:
		return false
	if entity.net_sync_enabled():
		return true
	return entity._cls != null and EntityRegistry.net_sync_enabled_for_class(entity._cls)


func _is_global_sync(entity: GMObject) -> bool:
	if entity.net_sync_global():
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
			"sprite": entity.sprite_index,
			"frame": clampi(roundi(entity.image_index * 16.0), -32768, 32767),
			"sx": clampi(roundi(entity.net_sync_scale_x() * 256.0), -32768, 32767),
			"sy": clampi(roundi(entity.image_yscale * 256.0), -32768, 32767),
			"flags": int(entity.visible),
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
