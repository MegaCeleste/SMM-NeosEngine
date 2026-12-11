class_name PowerupRegistry
extends RefCounted

const Defaults = preload("default_powerups.gd")
static var _ids: Dictionary[StringName, PowerupDef] = {}
static var _codes: Dictionary[float, PowerupDef] = {}
static var _fallback: PowerupDef = PowerupDef.new()


static func register(definition: PowerupDef) -> bool:
	_ensure_defaults()
	return _register(definition)


static func by_id(id: StringName) -> PowerupDef:
	_ensure_defaults()
	return _ids.get(id)


static func by_code(code: float) -> PowerupDef:
	_ensure_defaults()
	return _codes.get(code)


static func current() -> PowerupDef:
	var definition: PowerupDef = by_code(G.powerup)
	return definition if definition != null else _fallback


static func for_player(player: PlayerBase) -> PowerupDef:
	if player == null:
		return current()
	var definition: PowerupDef = by_code(player.player_state.powerup)
	return definition if definition != null else _fallback


static func _ensure_defaults() -> void:
	if _ids.is_empty():
		for definition: PowerupDef in Defaults.definitions():
			_register(definition)


static func _register(definition: PowerupDef) -> bool:
	if definition == null or definition.id.is_empty() or not is_finite(definition.legacy_code):
		return false
	if _ids.has(definition.id) or _codes.has(definition.legacy_code):
		return false
	_ids[definition.id] = definition
	_codes[definition.legacy_code] = definition
	return true
