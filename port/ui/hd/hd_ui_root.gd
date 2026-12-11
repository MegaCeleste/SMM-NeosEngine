class_name HdUiRoot
extends CanvasLayer
## Mounts registered room overlays in native viewport coordinates.

const INTRO_OVERLAY: PackedScene = preload("res://ui/hd/screens/hd_intro_screen.tscn")
const TITLE_OVERLAY: PackedScene = preload("res://ui/hd/screens/hd_title_screen.tscn")
const EDITOR_OVERLAY: PackedScene = preload("res://ui/hd/editor/hd_editor_overlay.tscn")

var _room_scenes: Dictionary[int, PackedScene] = {}
var _overlay_scene: PackedScene
var _overlay: Control
var _overlay_room: int = -1
var _mp_overlay: Control
var _cursor_overlay: HdCursorOverlay

@onready var _root: Control = $Root
@onready var _safe_area: Control = $Root/SafeArea


func _ready() -> void:
	set_room_overlay(A.rm_intro, INTRO_OVERLAY)
	set_room_overlay(A.rm_title, TITLE_OVERLAY)
	set_room_overlay(A.rm_editor, EDITOR_OVERLAY)
	_root.resized.connect(_update_layout)
	_update_layout()
	_cursor_overlay = HdCursorOverlay.new()
	_cursor_overlay.name = "HdCursorOverlay"
	add_child(_cursor_overlay)


## Register a Control scene, or pass null to remove its registration.
func set_room_overlay(room: int, scene: PackedScene) -> void:
	if room not in [A.rm_intro, A.rm_title, A.rm_editor, A.rm_guardabot_play]:
		push_error("HD UI does not support room %d" % room)
		return
	if scene == null:
		_room_scenes.erase(room)
	else:
		_room_scenes[room] = scene


func sync_room(room: int, enabled: bool) -> void:
	var scene: PackedScene = _room_scenes.get(room) if enabled else null
	if scene == _overlay_scene and (scene == null or room == _overlay_room):
		return
	if _overlay != null:
		_safe_area.remove_child(_overlay)
		_overlay.queue_free()
	_overlay = null
	_overlay_scene = scene
	_overlay_room = -1
	if scene == null:
		return
	var instance: Node = scene.instantiate()
	_overlay = instance as Control
	if _overlay == null:
		instance.free()
		push_error("The HD UI overlay for room %d needs a Control root" % room)
		return
	_overlay_room = room
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_safe_area.add_child(_overlay)
	if is_instance_valid(_mp_overlay) and _mp_overlay.get_parent() == _safe_area:
		_safe_area.move_child(_mp_overlay, _safe_area.get_child_count() - 1)


func set_multiplayer_overlay(overlay: Control) -> void:
	clear_multiplayer_overlay()
	if overlay == null:
		return
	_mp_overlay = overlay
	_mp_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mp_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_safe_area.add_child(_mp_overlay)


func clear_multiplayer_overlay() -> void:
	if is_instance_valid(_mp_overlay):
		if _mp_overlay.get_parent() == _safe_area:
			_safe_area.remove_child(_mp_overlay)
		_mp_overlay.queue_free()
	_mp_overlay = null


func get_multiplayer_overlay() -> Control:
	return _mp_overlay if is_instance_valid(_mp_overlay) else null


func has_room_overlay(room: int) -> bool:
	return room == _overlay_room and is_instance_valid(_overlay) and _overlay.is_visible_in_tree()


func has_hd_cursor() -> bool:
	return is_instance_valid(_cursor_overlay) and _cursor_overlay.is_cursor_active()


func _update_layout() -> void:
	var area: Rect2 = Rect2(Vector2.ZERO, _root.size)
	if OS.has_feature("android"):
		var origin: Vector2 = Vector2(DisplayServer.window_get_position())
		var safe: Rect2 = Rect2(DisplayServer.get_display_safe_area())
		safe.position -= origin
		var cutouts: Array[Rect2] = DisplayServer.get_display_cutouts()
		for index: int in cutouts.size():
			cutouts[index].position -= origin
		area = fit_safe_area(area, safe, cutouts)
	_safe_area.position = area.position
	_safe_area.size = area.size


static func fit_safe_area(bounds: Rect2, safe: Rect2, cutouts: Array[Rect2]) -> Rect2:
	var area: Rect2 = bounds.intersection(safe)
	if not area.has_area():
		area = bounds
	for cutout: Rect2 in cutouts:
		var overlap: Rect2 = area.intersection(cutout)
		if not overlap.has_area():
			continue
		# If the platform safe rect missed a cutout, trim it from the closest edge.
		var margins: Array[float] = [
			overlap.end.x - area.position.x, overlap.end.y - area.position.y,
			area.end.x - overlap.position.x, area.end.y - overlap.position.y,
		]
		match margins.find(margins.min()):
			0:
				area = area.grow_side(SIDE_LEFT, -margins[0])
			1:
				area = area.grow_side(SIDE_TOP, -margins[1])
			2:
				area = area.grow_side(SIDE_RIGHT, -margins[2])
			3:
				area = area.grow_side(SIDE_BOTTOM, -margins[3])
	return area
