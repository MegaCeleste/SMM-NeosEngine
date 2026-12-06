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
	if not G.editor.selected_entity_id.is_empty():
		if not terrain and can_place_registered(cursor):
			G.resource_create = 1.0
			cursor.commit_brush()
		return
	var resource: int = int(G.select_resource)
	if resource == A.obj_resource_empty or terrain != TERRAIN_TOOLS.has(resource):
		return
	if not terrain and resource == A.obj_slopes:
		return
	if _can_place(cursor, grid_position(), terrain):
		G.resource_create = 1.0
		cursor.commit_brush()


## Places a registry entity from a canvas action without a legacy palette card.
static func place_registered(
	cursor: EditorCursor, entity_id: StringName, props: Dictionary = {}
) -> RegisteredEditorMarker:
	if not can_place_registered(cursor):
		return null
	var marker: RegisteredEditorMarker = EntityRegistry.place_editor_marker(entity_id, grid_position(), props)
	if marker != null:
		GM.audio_stop_sound(A.snd_mario_add)
		GM.audio_play_sound(A.snd_mario_add, 0.0, false)
	return marker


static func can_place_registered(cursor: EditorCursor) -> bool:
	if cursor == null:
		return false
	if GM.mouse_x <= 0.0 or GM.mouse_x >= GM.room_width - 2.0:
		return false
	if GM.mouse_y <= 0.0 or GM.mouse_y >= GM.room_height - 2.0 or GM.instance_exists(A.obj_edit_menu):
		return false
	return _can_place(cursor, grid_position(), false)


static func grid_position() -> Vector2:
	return Vector2(floorf(GM.mouse_x / 16.0), floorf(GM.mouse_y / 16.0)) * 16.0


static func _can_place(cursor: EditorCursor, grid: Vector2, terrain: bool) -> bool:
	if GM.room != A.rm_editor or Scr.scr_insideview(cursor) <= 0.5:
		return false
	var manager: EditorManager = GM.instance_find(A.obj_editormanager, 0) as EditorManager
	var level: LevelManager = GM.instance_find(A.obj_levelmanager, 0) as LevelManager
	var preview: Preview = GM.instance_find(A.obj_creation_preview, 0) as Preview
	if manager == null or level == null or preview == null or level.editor != 1.0 or manager.zoom != 0.0:
		return false
	if manager.expand_open != 0.0 and (terrain or level.editor_sonidos != 1.0):
		return false
	if G.cursor != 0.0 or G.editor_activity != 1.0:
		return false
	if preview.place != 0.0 or (cursor.dont_move != 0.0 and cursor.dont_move != 2.0):
		return false
	if cursor.place_meeting(cursor.x, cursor.y, A.obj_arrow_lock):
		return false
	if cursor.place_meeting(preview.x, preview.y, A.obj_parent_layout):
		return false
	if terrain:
		if _blocked_by(cursor, preview, grid, A.obj_groundparent):
			return false
	elif _blocked_by(cursor, preview, grid, A.obj_ground2) or _blocked_by(cursor, preview, grid, A.obj_ground3):
		return false
	var overlaps_resource: bool = _blocked_by(cursor, preview, grid, A.obj_parent_resource)
	return not overlaps_resource or _can_replace_sound(cursor, preview, grid, level, terrain)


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
	return selected if EntityRegistry.by_editor_instance(selected) != null else null
