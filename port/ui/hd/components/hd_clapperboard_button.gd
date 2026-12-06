class_name HdClapperboardButton
extends BaseButton
## A vector clapperboard card whose hinged arm lifts on hover and claps when pressed.

signal clapped

const BODY: Texture2D = preload("res://ui/assets/title/clapperboard.svg")
const ARM: Texture2D = preload("res://ui/assets/title/clapperboard_top.svg")
const HOVER_RING: Texture2D = preload("res://ui/assets/common/hover.svg")
const DESIGN_SIZE: Vector2 = Vector2(144.0, 126.0)
const HINGE: Vector2 = Vector2(3.0, 15.0)
const BODY_TEXT_AREA: Rect2 = Rect2(6.0, 34.0, 132.0, 80.0)
const HOVER_ANGLE: float = deg_to_rad(-9.0)
const CLAP_ANGLE: float = deg_to_rad(-24.0)
const RING_CORNER: float = 14.0

var label: String = "":
	set(value):
		label = value
		queue_redraw()
var animate_clap: bool = true
var play_sounds: bool = true

var _arm_angle: float = 0.0:
	set(value):
		_arm_angle = value
		queue_redraw()
var _visual_scale: float = 1.0:
	set(value):
		_visual_scale = value
		queue_redraw()
var _tween: Tween


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = false
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = DESIGN_SIZE
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	pressed.connect(_on_pressed)


func _exit_tree() -> void:
	if _tween != null:
		_tween.kill()


func _draw() -> void:
	var unit: float = minf(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y)
	var factor: float = unit * _visual_scale
	var origin: Vector2 = (size - DESIGN_SIZE * factor) * 0.5
	var pivot: Vector2 = origin + HINGE * factor
	var arm_rect: Rect2 = Rect2(Vector2(-HINGE.x, -HINGE.y) * factor, Vector2(144.0, 24.0) * factor)
	draw_set_transform(pivot, _arm_angle, Vector2.ONE)
	draw_texture_rect(ARM, arm_rect, false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_texture_rect(BODY, Rect2(origin, DESIGN_SIZE * factor), false)
	var text_rect: Rect2 = Rect2(origin + BODY_TEXT_AREA.position * factor, BODY_TEXT_AREA.size * factor)
	HdUiFonts.draw_shadowed(self, label, text_rect, int(round(28.0 * factor)), HdUiFonts.WHITE)
	if is_hovered():
		var card_rect: Rect2 = Rect2(origin + Vector2(3.0, 24.0) * factor, Vector2(138.0, 93.0) * factor)
		_draw_ring(card_rect, factor)


## Skip the animation and emit `clapped` right away.
func trigger_immediate() -> void:
	clapped.emit()


func _draw_ring(rect: Rect2, factor: float) -> void:
	var corners: Array[Vector2] = [
		rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y),
	]
	var extent: float = RING_CORNER * factor
	for index: int in corners.size():
		draw_set_transform(corners[index], float(index) * PI * 0.5, Vector2.ONE)
		draw_texture_rect(HOVER_RING, Rect2(Vector2.ZERO, Vector2.ONE * extent), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _on_hover(entered: bool) -> void:
	if entered and play_sounds and not disabled:
		GM.audio_play_sound(A.snd_pass_carditems, 0.0, false)
	if _tween != null and _tween.is_running() and button_pressed:
		return
	_restart_tween()
	var hovered: bool = is_hovered() and not disabled
	_tween.tween_property(self, "_visual_scale", 1.04 if hovered else 1.0, 0.14) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(self, "_arm_angle", HOVER_ANGLE if hovered else 0.0, 0.14)


func _on_pressed() -> void:
	if play_sounds:
		GM.audio_play_sound(A.snd_select_tile, 0.0, false)
	if not animate_clap:
		clapped.emit()
		return
	_restart_tween()
	_tween.tween_property(self, "_arm_angle", CLAP_ANGLE, 0.07)
	_tween.tween_property(self, "_arm_angle", 0.0, 0.07).set_trans(Tween.TRANS_BOUNCE)
	_tween.tween_callback(_finish_clap)


func _finish_clap() -> void:
	if play_sounds:
		GM.audio_play_sound(A.snd_play_start_create, 0.0, false)
	clapped.emit()


func _restart_tween() -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
