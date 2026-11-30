class_name SpriteShadowPass
extends RefCounted

const SPRITE_SHADOW_OFFSET: Vector2 = Vector2(2.0, 2.0)
const SPRITE_SHADOW_OPACITY: float = 0.30

var _sprite_shadow_pass: RID
var _sprite_shadow_tracks: Dictionary[RID, RID] = {}


func clear_frame() -> void:
	if _sprite_shadow_pass.is_valid():
		RenderingServer.canvas_item_clear(_sprite_shadow_pass)
	for track: RID in _sprite_shadow_tracks.values():
		RenderingServer.canvas_item_clear(track)
		RenderingServer.canvas_item_set_transform(track, Transform2D.IDENTITY)


func set_offset(source: RID, transform: Transform2D) -> void:
	var track: RID = _sprite_shadow_tracks.get(source, RID())
	if track.is_valid():
		RenderingServer.canvas_item_set_transform(track, transform)



func begin_pass(world: RID, order: int) -> void:
	if not _sprite_shadow_pass.is_valid():
		_sprite_shadow_pass = RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_parent(_sprite_shadow_pass, world)
	RenderingServer.canvas_item_set_draw_index(_sprite_shadow_pass, order)


func _target(source: RID, world: RID) -> RID:
	if source == world:
		return _sprite_shadow_pass
	if not _sprite_shadow_tracks.has(source):
		var track: RID = RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_parent(track, _sprite_shadow_pass)
		_sprite_shadow_tracks[source] = track
	return _sprite_shadow_tracks[source]



func draw_sprite(
	root: RID, world: RID, texture: RID, destination: Rect2,
	source: Rect2, alpha: float, transform: Transform2D
) -> void:
	var item: RID = _target(root, world)
	if not item.is_valid():
		return
	var color: Color = Color(0.0, 0.0, 0.0, minf(alpha, 1.0) * SPRITE_SHADOW_OPACITY)
	if transform != Transform2D.IDENTITY:
		RenderingServer.canvas_item_add_set_transform(item, transform.translated(SPRITE_SHADOW_OFFSET))
		RenderingServer.canvas_item_add_texture_rect_region(item, destination, texture, source, color)
		RenderingServer.canvas_item_add_set_transform(item, Transform2D.IDENTITY)
	else:
		var shifted: Rect2 = Rect2(destination.position + SPRITE_SHADOW_OFFSET, destination.size)
		RenderingServer.canvas_item_add_texture_rect_region(item, shifted, texture, source, color)


func dispose() -> void:
	for track: RID in _sprite_shadow_tracks.values():
		RenderingServer.free_rid(track)
	_sprite_shadow_tracks.clear()
	if _sprite_shadow_pass.is_valid():
		RenderingServer.free_rid(_sprite_shadow_pass)
		_sprite_shadow_pass = RID()
