class_name EditorBrush
extends RefCounted
## Evaluates the classic continuous terrain brush and single-click placement.

const Preview = preload("res://objects/editor/obj_creation_preview.gd")

const TERRAIN_TOOLS: Array[int] = [
	A.obj_ground, A.obj_block_res, A.obj_rock_res, A.obj_ice_res, A.obj_onoffplatform_res,
	A.obj_onoffplatform_blue_res, A.obj_pblock_res, A.obj_pblock2_res, A.obj_qblock_res,
	A.obj_block_hidden_res, A.obj_pinchos_res, A.obj_coin_res,
]


static func place(cursor: EditorCursor, terrain: bool) -> void:
	if GM.room != A.rm_editor or Scr.scr_insideview(cursor) <= 0.5:
		return
	var manager: EditorManager = GM.instance_find(A.obj_editormanager, 0) as EditorManager
	var level: LevelManager = GM.instance_find(A.obj_levelmanager, 0) as LevelManager
	var preview: Preview = GM.instance_find(A.obj_creation_preview, 0) as Preview
	if manager == null or level == null or preview == null or level.editor != 1.0 or manager.zoom != 0.0:
		return
	if manager.expand_open != 0.0 and (terrain or level.editor_sonidos != 1.0):
		return
	if G.cursor != 0.0 or G.editor_activity != 1.0 or G.select_resource == A.obj_resource_empty:
		return
	if preview.place != 0.0 or (cursor.dont_move != 0.0 and cursor.dont_move != 2.0):
		return
	if cursor.place_meeting(cursor.x, cursor.y, A.obj_arrow_lock):
		return
	var resource: int = int(G.select_resource)
	if terrain != TERRAIN_TOOLS.has(resource) or (not terrain and resource == A.obj_slopes):
		return
	if cursor.place_meeting(preview.x, preview.y, A.obj_parent_layout):
		return
	var grid: Vector2 = Vector2(floorf(GM.mouse_x / 16.0), floorf(GM.mouse_y / 16.0)) * 16.0
	if terrain:
		if _blocked_by(cursor, preview, grid, A.obj_groundparent):
			return
	elif _blocked_by(cursor, preview, grid, A.obj_ground2) or _blocked_by(cursor, preview, grid, A.obj_ground3):
		return
	var overlaps_resource: bool = _blocked_by(cursor, preview, grid, A.obj_parent_resource)
	if overlaps_resource and not _can_replace_sound(cursor, preview, grid, level, terrain):
		return
	G.resource_create = 1.0
	cursor.commit_brush()


static func _blocked_by(cursor: EditorCursor, preview: Preview, grid: Vector2, object_id: int) -> bool:
	return _cell_hit(cursor, grid, object_id) or cursor.place_meeting(preview.x, preview.y, object_id)


static func _cell_hit(cursor: EditorCursor, grid: Vector2, object_id: int) -> bool:
	return cursor.collision_rectangle(grid.x, grid.y, grid.x + 15.0, grid.y + 15.0, object_id, true, true) != null


static func _can_replace_sound(
	cursor: EditorCursor, preview: Preview, grid: Vector2, level: LevelManager, terrain: bool
) -> bool:
	if terrain:
		return _cell_hit(cursor, grid, A.obj_parent_sounds)
	return level.editor_sonidos == 0.0 and cursor.place_meeting(preview.x, preview.y, A.obj_parent_sounds)



static func select_entity(manager: EditorManager, position: Vector2) -> GMObject:
	var level: LevelManager = GM.instance_find(A.obj_levelmanager, 0) as LevelManager
	if level == null or level.editor != 1.0 or manager.zoom != 0.0 or manager.expand_open != 0.0:
		return null
	if G.cursor != 0.0 or G.select_resource != A.obj_resource_empty:
		return null
	if manager.collision_point(position.x, position.y, A.obj_parent_layout, false, false) != null:
		return null
	var selected: GMObject = manager.collision_point(position.x, position.y, A.obj_parent_save, false, false)
	if selected == null:
		return null
	var definition: EntityDef = EntityRegistry.by_editor_object(StringName(GM.object_get_name(selected.object_index)))
	return selected if definition != null else null
