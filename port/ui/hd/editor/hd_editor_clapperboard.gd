class_name HdEditorClapperboard
extends BaseButton
## Bottom-left editor clapperboard toggle with hinged top arm and play/edit state swap.

signal clapped

const PLAY_BODY: Texture2D = preload("res://ui/assets/editor/clapperboard/play.svg")
const EDIT_BODY: Texture2D = preload("res://ui/assets/editor/clapperboard/edit.svg")
const ARM_TEX: Texture2D = preload("res://ui/assets/editor/clapperboard/top.svg")
const HOVER_RING: Texture2D = preload("res://ui/assets/common/hover.svg")
const DESIGN_SIZE: Vector2 = Vector2(117.0, 93.0)
const HINGE: Vector2 = Vector2(3.0, 9.0)
const HOVER_ANGLE: float = deg_to_rad(-10.0)
const CLAP_ANGLE: float = deg_to_rad(-24.0)

var is_playtesting: bool = false:
	set(value):
		if is_playtesting != value:
			is_playtesting = value
			queue_redraw()
var label_text: String = "":
	set(value):
		if label_text != value:
			label_text = value
			queue_redraw()
var animate_clap: bool = true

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


func trigger_immediate() -> void:
	clapped.emit()


func _draw() -> void:
	var unit: float = minf(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y)
	var factor: float = unit * _visual_scale
	var origin: Vector2 = (size - DESIGN_SIZE * factor) * 0.5
	var pivot: Vector2 = origin + HINGE * factor
	draw_set_transform(pivot, _arm_angle, Vector2.ONE)
	draw_texture_rect(ARM_TEX, Rect2(Vector2(-3.0, -9.0) * factor, Vector2(117.0, 9.0) * factor), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var body_tex: Texture2D = EDIT_BODY if is_playtesting else PLAY_BODY
	var body_rect: Rect2 = Rect2(origin, DESIGN_SIZE * factor)
	draw_texture_rect(body_tex, body_rect, false)
	var text_rect: Rect2 = Rect2(
		body_rect.position + Vector2(8.0, 58.0) * factor,
		Vector2(101.0, 28.0) * factor
	)
	HdUiFonts.draw_shadowed(self, label_text, text_rect, maxi(12, int(round(20.0 * factor))), HdUiFonts.WHITE)
	if is_hovered() and not disabled:
		var corner: float = 13.0 * factor
		var hover_rect: Rect2 = Rect2(body_rect.position + Vector2(3.0, 9.0) * factor, Vector2(111.0, 84.0) * factor)
		var corners: Array[Vector2] = [
			hover_rect.position, Vector2(hover_rect.end.x, hover_rect.position.y),
			hover_rect.end, Vector2(hover_rect.position.x, hover_rect.end.y),
		]
		for index: int in corners.size():
			draw_set_transform(corners[index], float(index) * PI * 0.5, Vector2.ONE)
			draw_texture_rect(HOVER_RING, Rect2(Vector2.ZERO, Vector2.ONE * corner), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _on_hover(entered: bool) -> void:
	if entered and not disabled:
		GM.audio_play_sound(A.snd_pass_carditems, 0.0, false)
	if _tween != null and _tween.is_running() and button_pressed:
		return
	_restart_tween()
	var hovered: bool = is_hovered() and not disabled
	_tween.tween_property(self, "_visual_scale", 1.04 if hovered else 1.0, 0.14) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(self, "_arm_angle", HOVER_ANGLE if hovered else 0.0, 0.14)


func _on_pressed() -> void:
	GM.audio_play_sound(A.snd_select_tile, 0.0, false)
	if not animate_clap:
		clapped.emit()
		return
	_restart_tween()
	_tween.tween_property(self, "_arm_angle", CLAP_ANGLE, 0.06)
	_tween.tween_property(self, "_arm_angle", 0.0, 0.08).set_trans(Tween.TRANS_BOUNCE)
	_tween.tween_callback(func() -> void: clapped.emit())


func _restart_tween() -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
