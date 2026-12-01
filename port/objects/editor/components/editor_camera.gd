class_name EditorCamera
extends RefCounted
## Applies editor panning bounds and smooth zoom transitions on the gameplay tick.

const ViewGeometry = preload("res://gameplay/view_geometry.gd")

const DETAIL_SIZE: Vector2 = Vector2(384.0, 216.0)
const OVERVIEW_SIZE: Vector2 = Vector2(768.0, 432.0)
const OVERVIEW_MARGIN: Vector2 = Vector2(80.0, 48.0)


static func advance_zoom(editor: EditorManager) -> void:
	if editor.zoom == 0.0:
		_clamp_center(editor, Vector2(ViewGeometry.width(0), ViewGeometry.height(0)) * 0.5)
	elif editor.zoom == 2.0:
		_clamp_center(editor, OVERVIEW_MARGIN)
	if editor.expand_open != 0.0:
		editor.speed = 0.0
	match editor.zoom:
		1.0:
			_zoom_out(editor)
		3.0:
			_zoom_in(editor)


static func _clamp_center(editor: EditorManager, margin: Vector2) -> void:
	var left: float = ViewGeometry.x(0)
	var top: float = ViewGeometry.y(0)
	var right: float = left + ViewGeometry.width(0)
	var bottom: float = top + ViewGeometry.height(0)
	if editor.x < left + margin.x:
		editor.x = left + margin.x
		editor.hspeed = maxf(editor.hspeed, 0.0)
	elif editor.x > right - margin.x:
		editor.x = right - margin.x
		editor.hspeed = minf(editor.hspeed, 0.0)
	if editor.y < top + margin.y:
		editor.y = top + margin.y
		editor.vspeed = maxf(editor.vspeed, 0.0)
	elif editor.y > bottom - margin.y:
		editor.y = bottom - margin.y
		editor.vspeed = minf(editor.vspeed, 0.0)


static func _zoom_out(editor: EditorManager) -> void:
	_resize_by(8.0 if ViewGeometry.width(0) >= 704.0 else 16.0)
	if ViewGeometry.width(0) < OVERVIEW_SIZE.x:
		return
	_set_size(OVERVIEW_SIZE)
	editor.zoom = 2.0
	if not GM.instance_exists(A.obj_zoomclose):
		var x: float = ViewGeometry.x(0) + ViewGeometry.width(0) - 40.0
		GM.instance_create(x, ViewGeometry.y(0) + 8.0, A.obj_zoomclose)


static func _zoom_in(editor: EditorManager) -> void:
	_resize_by(-8.0 if ViewGeometry.width(0) <= 256.0 else -16.0)
	if ViewGeometry.width(0) > DETAIL_SIZE.x:
		return
	_set_size(DETAIL_SIZE)
	editor.zoom = 0.0
	G.play_lock = 0.0
	for cursor: EditorCursor in GM.with_list(A.obj_cursor):
		if cursor.cont_panel_right == 3.0:
			cursor.cont_panel_right = 2.0
		if cursor.cont_panel_left == 3.0:
			cursor.cont_panel_left = 2.0
		if cursor.cont_panel_top == 3.0:
			cursor.cont_panel_top = 2.0
		cursor.cont_panel_creator = 2.0
	var previous_other: GMObject = GM.other
	GM.other = editor
	for button: GMObject in GM.with_list(A.obj_zoomclose):
		button.instance_destroy()
	GM.other = previous_other


static func _resize_by(delta: float) -> void:
	var aspect: float = ViewGeometry.port_height(0) / ViewGeometry.port_width(0)
	ViewGeometry.set_width(0, ViewGeometry.width(0) + delta)
	ViewGeometry.set_height(0, ViewGeometry.height(0) + delta * aspect)


static func _set_size(size: Vector2) -> void:
	ViewGeometry.set_width(0, size.x)
	ViewGeometry.set_height(0, size.y)
