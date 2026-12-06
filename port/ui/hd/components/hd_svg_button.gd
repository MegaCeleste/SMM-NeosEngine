class_name HdSvgButton
extends BaseButton
## Texture states and animation for a native button with a fixed pointer hit area.

const DEFAULT_HOVER_RING: Texture2D = preload("res://ui/assets/common/hover.svg")
const RING_CORNER_SIZE: float = 18.0

@export var texture_normal: Texture2D:
	set(value):
		if texture_normal != value:
			texture_normal = value
			queue_redraw()
@export var texture_hover: Texture2D:
	set(value):
		if texture_hover != value:
			texture_hover = value
			queue_redraw()
@export var texture_pressed: Texture2D:
	set(value):
		if texture_pressed != value:
			texture_pressed = value
			queue_redraw()
@export var texture_disabled: Texture2D:
	set(value):
		if texture_disabled != value:
			texture_disabled = value
			queue_redraw()
@export var texture_background: Texture2D:
	set(value):
		if texture_background != value:
			texture_background = value
			queue_redraw()
@export var texture_background_hover: Texture2D:
	set(value):
		if texture_background_hover != value:
			texture_background_hover = value
			queue_redraw()
@export var texture_background_pressed: Texture2D:
	set(value):
		if texture_background_pressed != value:
			texture_background_pressed = value
			queue_redraw()
@export var hover_ring: Texture2D = DEFAULT_HOVER_RING
@export var play_sounds: bool = true
@export var flip_h: bool = false:
	set(value):
		if flip_h != value:
			flip_h = value
			queue_redraw()
@export var flip_v: bool = false:
	set(value):
		if flip_v != value:
			flip_v = value
			queue_redraw()

var _bounce: Tween
var _visual_scale: float = 1.0:
	set(value):
		_visual_scale = value
		queue_redraw()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = false
	focus_mode = Control.FOCUS_ALL
	mouse_entered.connect(_on_hover)
	mouse_exited.connect(_animate)
	button_down.connect(_animate)
	button_up.connect(_animate)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	pressed.connect(_on_pressed)


func _exit_tree() -> void:
	if _bounce != null:
		_bounce.kill()


func _draw() -> void:
	var texture: Texture2D = texture_normal
	match get_draw_mode():
		DRAW_DISABLED:
			if texture_disabled != null:
				texture = texture_disabled
		DRAW_PRESSED, DRAW_HOVER_PRESSED:
			if texture_pressed != null:
				texture = texture_pressed
		DRAW_HOVER:
			if texture_hover != null:
				texture = texture_hover
	var visual_size: Vector2 = size * (_visual_scale if not disabled else 1.0)
	var visual_rect: Rect2 = Rect2((size - visual_size) * 0.5, visual_size)
	var is_pressed: bool = get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED]
	var bg_tex: Texture2D = texture_background
	if is_pressed and texture_background_pressed != null:
		bg_tex = texture_background_pressed
	elif is_hovered() and not disabled and texture_background_hover != null:
		bg_tex = texture_background_hover
	if bg_tex != null:
		draw_texture_rect(bg_tex, visual_rect, false)
	if texture != null:
		if flip_h or flip_v:
			draw_set_transform(
				visual_rect.get_center(),
				0.0,
				Vector2(-1.0 if flip_h else 1.0, -1.0 if flip_v else 1.0)
			)
			draw_texture_rect(texture, Rect2(-visual_rect.size * 0.5, visual_rect.size), false)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_texture_rect(texture, visual_rect, false)
	if hover_ring != null and not disabled and is_hovered():
		_draw_hover_ring(visual_rect)


func _draw_hover_ring(rect: Rect2) -> void:
	var corners: Array[Vector2] = [
		rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y),
	]
	var extent: float = minf(RING_CORNER_SIZE, minf(rect.size.x, rect.size.y) * 0.5)
	for index: int in corners.size():
		draw_set_transform(corners[index], float(index) * PI * 0.5)
		draw_texture_rect(hover_ring, Rect2(Vector2.ZERO, Vector2.ONE * extent), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _animate() -> void:
	if _bounce != null:
		_bounce.kill()
	var target: float = 1.0
	if get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED]:
		target = 0.96
	elif is_hovered():
		target = 1.04
	_bounce = create_tween()
	_bounce.tween_property(self, "_visual_scale", target, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_hover() -> void:
	if play_sounds and not disabled:
		GM.audio_play_sound(A.snd_pass_carditems, 0.0, false)
	_animate()


func _on_pressed() -> void:
	if play_sounds:
		GM.audio_play_sound(A.snd_select_tile, 0.0, false)
