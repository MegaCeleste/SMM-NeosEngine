class_name AoiFilter
extends RefCounted
## Logical viewport plus guard band. Baselines are selected by acknowledged tick.

const HALF_EXTENT: Vector2 = Vector2(384, 236)
var visible_net_ids: Dictionary = {}


func filter(peer_id: int, center: Vector2, world: Dictionary) -> Dictionary:
	var visible: Dictionary = {}
	var region: Rect2 = Rect2(center - HALF_EXTENT, HALF_EXTENT * 2.0)
	for id: int in world:
		var state: Dictionary = world[id]
		var position: Vector2 = Vector2(state.x, state.y) / 4.0
		if bool(state.get("global", false)) or region.has_point(position):
			visible[id] = state
	visible_net_ids[peer_id] = visible.keys()
	return visible


func remove_peer(peer_id: int) -> void:
	visible_net_ids.erase(peer_id)


func dispose() -> void:
	visible_net_ids.clear()
