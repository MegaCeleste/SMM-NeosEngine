class_name SurfaceMaskPass
extends RefCounted
## Owns surfaces that store mask intensity and logical alpha in R and G (RC-08).

class MaskSurface:
	var viewport: SubViewport
	var segments: Array[RID] = []
	var used: int = 0


const _MASK_WRITE: Shader = preload("res://gm/shaders/mask_write.gdshader")
const _MASK_SUBTRACT: Shader = preload("res://gm/shaders/mask_subtract.gdshader")
const _MASK_DRAW: Shader = preload("res://gm/shaders/mask_draw.gdshader")
const _MASK_DRAW_SUBTRACT: Shader = preload("res://gm/shaders/mask_draw_subtract.gdshader")
var _mask_materials: Dictionary[Shader, ShaderMaterial] = {}
var _surfaces: Dictionary[int, MaskSurface] = {}
var _next_surface: int = 0
var _surface_target: MaskSurface
var _camera_fixed_surface_segments: Array[RID] = []


func create_surface(parent: Node, w: float, h: float) -> int:
	var surface: MaskSurface = MaskSurface.new()
	var vp: SubViewport = SubViewport.new()
	vp.size = Vector2i(maxi(2, int(w)), maxi(2, int(h)))
	vp.world_2d = World2D.new()
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	parent.add_child(vp)
	surface.viewport = vp
	_next_surface += 1
	_surfaces[_next_surface] = surface
	return _next_surface


func _mask_material(shader: Shader) -> RID:
	if not _mask_materials.has(shader):
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = shader
		_mask_materials[shader] = material
	return _mask_materials[shader].get_rid()


func next_segment(subtract: bool) -> RID:
	var surface: MaskSurface = _surface_target
	if surface.used == surface.segments.size():
		var item: RID = RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_parent(item, surface.viewport.world_2d.canvas)
		RenderingServer.canvas_item_set_draw_index(item, surface.used)
		surface.segments.append(item)
	var item: RID = surface.segments[surface.used]
	surface.used += 1
	RenderingServer.canvas_item_set_material(item, _mask_material(_MASK_SUBTRACT if subtract else _MASK_WRITE))
	return item



func has_surface(id: int) -> bool:
	return _surfaces.has(id)


func size_of(id: int) -> Vector2:
	var surface: MaskSurface = _surfaces.get(id)
	return Vector2(surface.viewport.size) if surface != null else Vector2.ZERO


func has_target() -> bool:
	return _surface_target != null


func is_current(id: int) -> bool:
	return has_target() and _surface_target == _surfaces.get(id)


func target_size() -> Vector2:
	return Vector2(_surface_target.viewport.size)


func begin_target(id: int) -> bool:
	var surface: MaskSurface = _surfaces.get(id)
	if surface == null or has_target():
		return false
	_surface_target = surface
	for i: int in surface.used:
		RenderingServer.canvas_item_clear(surface.segments[i])
	surface.used = 0
	return true


func end_target() -> void:
	_surface_target = null


func free_surface(id: int) -> void:
	var surface: MaskSurface = _surfaces.get(id)
	if surface == null:
		return
	for item: RID in surface.segments:
		RenderingServer.free_rid(item)
	surface.viewport.queue_free()
	_surfaces.erase(id)


func clear_surfaces() -> void:
	for id: int in _surfaces.keys():
		free_surface(id)


func composite_material(subtract: bool) -> RID:
	return _mask_material(_MASK_DRAW_SUBTRACT if subtract else _MASK_DRAW)


func draw_surface(id: int, item: RID, rect: Rect2, color: Color, camera_fixed: bool) -> void:
	if camera_fixed:
		_camera_fixed_surface_segments.append(item)
	var texture: RID = _surfaces[id].viewport.get_texture().get_rid()
	RenderingServer.canvas_item_add_texture_rect(item, rect, texture, false, color)


func apply_camera_offset(offset: Vector2) -> void:
	for item: RID in _camera_fixed_surface_segments:
		RenderingServer.canvas_item_set_transform(item, Transform2D(0.0, offset))


func clear_camera_fixed() -> void:
	for item: RID in _camera_fixed_surface_segments:
		RenderingServer.canvas_item_set_transform(item, Transform2D.IDENTITY)
	_camera_fixed_surface_segments.clear()


func dispose() -> void:
	end_target()
	clear_surfaces()
	_camera_fixed_surface_segments.clear()
	_mask_materials.clear()
