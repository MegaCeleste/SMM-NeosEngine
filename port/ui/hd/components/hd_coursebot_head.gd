class_name HdCoursebotHead
extends Control
## Animated SMM2 Coursebot head with eye glint, speaker bounce and shutter cover.

const BODY_TEX: Texture2D = preload("res://ui/assets/coursebot/head/body.svg")
const COVER_TEX: Texture2D = preload("res://ui/assets/coursebot/head/cover.svg")
const EYE_TEX: Texture2D = preload("res://ui/assets/coursebot/head/eye.svg")
const SHINE_TEX: Texture2D = preload("res://ui/assets/coursebot/head/shine.svg")
const SHINE_MASK_TEX: Texture2D = preload("res://ui/assets/coursebot/head/shine_mask.svg")
const SPEAKER_TEX: Texture2D = preload("res://ui/assets/coursebot/head/speaker.svg")

const DESIGN_SIZE: Vector2 = Vector2(588.0, 84.0)
const BODY_RECT: Rect2 = Rect2(57.0, 18.0, 474.0, 66.0)
const SCREEN_RECT: Rect2 = Rect2(66.0, 27.0, 456.0, 48.0)
const LEFT_SPEAKER_RECT: Rect2 = Rect2(0.0, 19.0, 57.0, 63.0)
const RIGHT_SPEAKER_RECT: Rect2 = Rect2(531.0, 19.0, 57.0, 63.0)
const LEFT_EYE_RECT: Rect2 = Rect2(246.0, 0.0, 36.0, 36.0)
const RIGHT_EYE_RECT: Rect2 = Rect2(306.0, 0.0, 36.0, 36.0)
const PROMPT_COLOR: Color = Color("#d8f078")

var _prompt: String = ""
var _scale_factor: float = 1.0
var _cover_closed: bool = false
var _cover_progress: float = 0.0:
	set(value):
		_cover_progress = clampf(value, 0.0, 1.0)
		_update_shutter_layout()
var _shine_timer: float = 0.0
var _speaker_kick: float = 0.0:
	set(value):
		_speaker_kick = value
		queue_redraw()
var _eye_pulse: float = 1.0:
	set(value):
		_eye_pulse = value
		queue_redraw()

var _screen_clip: Control
var _prompt_label: Label
var _top_cover: TextureRect
var _bottom_cover: TextureRect
var _cover_tween: Tween
var _react_tween: Tween


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = DESIGN_SIZE

	_screen_clip = Control.new()
	_screen_clip.name = "ScreenClip"
	_screen_clip.clip_contents = true
	_screen_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_screen_clip)

	_prompt_label = Label.new()
	_prompt_label.name = "PromptLabel"
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_color_override("font_color", PROMPT_COLOR)
	_prompt_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.55))
	_prompt_label.add_theme_constant_override("shadow_offset_y", 2)
	_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen_clip.add_child(_prompt_label)

	_top_cover = _make_cover("TopCover")
	_bottom_cover = _make_cover("BottomCover")
	_screen_clip.add_child(_top_cover)
	_screen_clip.add_child(_bottom_cover)

	apply_scale(1.0)
	_update_shutter_layout()


func _exit_tree() -> void:
	_kill_tweens()


func _process(delta: float) -> void:
	_shine_timer = fmod(_shine_timer + delta, 3.6)
	queue_redraw()


func _make_cover(cover_name: String) -> TextureRect:
	var rect: TextureRect = TextureRect.new()
	rect.name = cover_name
	rect.texture = COVER_TEX
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


func set_prompt(text: String) -> void:
	_prompt = text
	if _prompt_label != null:
		_prompt_label.text = _prompt
		_prompt_label.add_theme_font_override("font", HdUiFonts.for_locale())


func set_cover_closed(closed: bool, animate: bool = true) -> void:
	_cover_closed = closed
	var target: float = 1.0 if closed else 0.0
	if _cover_tween != null:
		_cover_tween.kill()
		_cover_tween = null
	if not animate or not is_inside_tree():
		_cover_progress = target
		return
	_cover_tween = create_tween()
	_cover_tween.tween_property(self, "_cover_progress", target, 0.16) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func is_cover_closed() -> bool:
	return _cover_closed


func play_confirm_reaction() -> void:
	if not is_inside_tree():
		return
	if _react_tween != null:
		_react_tween.kill()
	_react_tween = create_tween()
	_react_tween.tween_property(self, "_speaker_kick", 4.0, 0.07) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_react_tween.parallel().tween_property(self, "_eye_pulse", 1.12, 0.07)
	_react_tween.tween_property(self, "_speaker_kick", 0.0, 0.14) \
		.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_react_tween.parallel().tween_property(self, "_eye_pulse", 1.0, 0.14)


func apply_scale(s: float) -> void:
	_scale_factor = s
	custom_minimum_size = DESIGN_SIZE * s
	size = custom_minimum_size
	if _screen_clip != null:
		_screen_clip.position = SCREEN_RECT.position * s
		_screen_clip.size = SCREEN_RECT.size * s
	if _prompt_label != null:
		_prompt_label.position = Vector2.ZERO
		_prompt_label.size = SCREEN_RECT.size * s
		_prompt_label.add_theme_font_override("font", HdUiFonts.for_locale())
		_prompt_label.add_theme_font_size_override("font_size", maxi(12, int(round(24.0 * s))))
		_prompt_label.add_theme_constant_override("shadow_offset_y", maxi(1, int(round(2.0 * s))))
	_update_shutter_layout()
	queue_redraw()


func _update_shutter_layout() -> void:
	if _top_cover == null or _bottom_cover == null:
		return
	var s: float = _scale_factor
	var half_h: float = 24.0 * s
	var screen_w: float = SCREEN_RECT.size.x * s
	var screen_h: float = SCREEN_RECT.size.y * s
	_top_cover.size = Vector2(screen_w, half_h)
	_bottom_cover.size = Vector2(screen_w, half_h)
	_top_cover.position = Vector2(0.0, lerpf(-half_h, 0.0, _cover_progress))
	_bottom_cover.position = Vector2(0.0, lerpf(screen_h, half_h, _cover_progress))


func _draw() -> void:
	var s: float = _scale_factor
	var kick: float = _speaker_kick * s
	var left_rect: Rect2 = Rect2(
		LEFT_SPEAKER_RECT.position * s + Vector2(-kick, 0.0),
		LEFT_SPEAKER_RECT.size * s,
	)
	var right_rect: Rect2 = Rect2(
		RIGHT_SPEAKER_RECT.position * s + Vector2(kick, 0.0),
		RIGHT_SPEAKER_RECT.size * s,
	)
	draw_texture_rect(SPEAKER_TEX, Rect2(Vector2(left_rect.end.x, left_rect.position.y),
		Vector2(-left_rect.size.x, left_rect.size.y)), false)
	draw_texture_rect(SPEAKER_TEX, right_rect, false)
	draw_texture_rect(BODY_TEX, Rect2(BODY_RECT.position * s, BODY_RECT.size * s), false)

	_draw_eye(LEFT_EYE_RECT, s)
	_draw_eye(RIGHT_EYE_RECT, s)


func _draw_eye(base_rect: Rect2, s: float) -> void:
	var scaled_size: Vector2 = base_rect.size * s * _eye_pulse
	var center: Vector2 = base_rect.get_center() * s
	var eye_rect: Rect2 = Rect2(center - scaled_size * 0.5, scaled_size)
	draw_texture_rect(EYE_TEX, eye_rect, false)
	var glint_alpha: float = 0.0
	if _shine_timer < 0.7:
		glint_alpha = sin((_shine_timer / 0.7) * PI)
	if glint_alpha > 0.02:
		var inner_size: Vector2 = scaled_size * 0.64
		var inner_rect: Rect2 = Rect2(center - inner_size * 0.5, inner_size)
		draw_texture_rect(SHINE_TEX, inner_rect, false, Color(1.0, 1.0, 1.0, glint_alpha * 0.85))
		draw_texture_rect(SHINE_MASK_TEX, inner_rect, false, Color(1.0, 1.0, 0.8, glint_alpha * 0.18))


func _kill_tweens() -> void:
	if _cover_tween != null:
		_cover_tween.kill()
		_cover_tween = null
	if _react_tween != null:
		_react_tween.kill()
		_react_tween = null
