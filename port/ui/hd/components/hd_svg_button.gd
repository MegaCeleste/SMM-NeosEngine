class_name HdSvgButton
extends BaseButton
## Texture states and animation for a native button with a fixed pointer hit area.

const DEFAULT_HOVER_RING: Texture2D = preload("res://ui/assets/common/hover.svg")
const RING_CORNER_SIZE: float = 18.0

@export var texture_normal: Texture2D
@export var texture_hover: Texture2D
@export var texture_pressed: Texture2D
@export var texture_disabled: Texture2D
@export var hover_ring: Texture2D = DEFAULT_HOVER_RING
@export var play_sounds: bool = true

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
	if texture != null:
		draw_texture_rect(texture, visual_rect, false)
	if hover_ring != null and not disabled and (is_hovered() or has_focus()):
		_draw_hover_ring(visual_rect)


func _draw_hover_ring(rect: Rect2) -> void:
	var corners: Array[Vector2] = [
		rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y),
	]
	var extent: float = minf(RING_CORNER_SIZE, minf(rect.size.x, rect.size.y) * 0.5)
	for index: int in corners.size():
		draw_set_transform(corners[index], float(index) * PI * 0.5)
		draw_texture_rect(hover_ring, Rect2(Vector2.ZERO, Vector2.ONE * extent), false)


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
