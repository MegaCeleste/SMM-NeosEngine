class_name HdCoursebotActionButton
extends Button
## SMM2-styled rounded action button extending Button for test and accessibility parity.

const HOVER_RING: Texture2D = preload("res://ui/assets/common/hover.svg")
const BG_NORMAL: Color = Color("#ffffff")
const BG_HOVER: Color = Color("#f7f9ff")
const BG_PRESSED: Color = Color("#e3e8f5")
const BG_DISABLED: Color = Color("#d9dce6")
const BORDER_COLOR: Color = Color("#b2b7c8")
const SHADOW_COLOR: Color = Color(0.0, 0.0, 0.0, 0.16)
const TEXT_COLOR: Color = Color("#363b4f")

@export var icon_texture: Texture2D
@export var icon_only: bool = false
@export var ui_scale: float = 1.0:
	set(value):
		ui_scale = value
		queue_redraw()
@export var play_sounds: bool = true

var _empty_style: StyleBoxEmpty
var _bounce: Tween
var _visual_scale: float = 1.0:
	set(value):
		_visual_scale = value
		queue_redraw()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	flat = true
	_empty_style = StyleBoxEmpty.new()
	for style_name: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(style_name, _empty_style)
	for color_name: String in ["font_color", "font_hover_color", "font_pressed_color",
			"font_disabled_color", "font_focus_color"]:
		add_theme_color_override(color_name, Color(0.0, 0.0, 0.0, 0.0))
	mouse_entered.connect(_on_hover)
	mouse_exited.connect(_animate)
	button_down.connect(_animate)
	button_up.connect(_animate)
	pressed.connect(_on_pressed)


func _exit_tree() -> void:
	if _bounce != null:
		_bounce.kill()
		_bounce = null


func _draw() -> void:
	var s: float = maxf(0.4, ui_scale)
	var scale_mult: float = _visual_scale if not disabled else 1.0
	var rect_size: Vector2 = size * scale_mult
	var origin: Vector2 = (size - rect_size) * 0.5
	var rect: Rect2 = Rect2(origin, rect_size)
	var radius: float = minf(10.0 * s, minf(rect.size.x, rect.size.y) * 0.35)

	var shadow_rect: Rect2 = Rect2(rect.position + Vector2(0.0, 3.0 * s), rect.size)
	_draw_rounded_box(shadow_rect, SHADOW_COLOR, Color(0, 0, 0, 0), radius, 0.0)

	var fill: Color = BG_NORMAL
	if disabled:
		fill = BG_DISABLED
	elif get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED]:
		fill = BG_PRESSED
	elif is_hovered():
		fill = BG_HOVER
	_draw_rounded_box(rect, fill, BORDER_COLOR, radius, maxf(1.0, 1.5 * s))

	var alpha: float = 0.45 if disabled else 1.0
	if icon_texture != null:
		var tex_size: Vector2 = icon_texture.get_size()
		var max_icon: float = minf(rect.size.y * 0.56, 26.0 * s)
		var aspect: float = tex_size.x / maxf(1.0, tex_size.y)
		var icon_size: Vector2 = Vector2(max_icon * aspect, max_icon)
		if icon_size.x > max_icon * 1.2:
			icon_size = Vector2(max_icon * 1.2, (max_icon * 1.2) / maxf(0.1, aspect))
		var icon_pos: Vector2
		if icon_only:
			icon_pos = rect.position + (rect.size - icon_size) * 0.5
		else:
			icon_pos = Vector2(rect.position.x + 14.0 * s, rect.position.y + (rect.size.y - icon_size.y) * 0.5)
		draw_texture_rect(icon_texture, Rect2(icon_pos, icon_size), false, Color(1.0, 1.0, 1.0, alpha))

	if not icon_only and not text.is_empty():
		var font: Font = HdUiFonts.for_locale()
		var font_size: int = maxi(11, int(round(19.0 * s)))
		var left_pad: float = 42.0 * s if icon_texture != null else 10.0 * s
		var text_rect: Rect2 = Rect2(
			rect.position.x + left_pad,
			rect.position.y,
			maxf(12.0, rect.size.x - left_pad - 10.0 * s),
			rect.size.y,
		)
		var middle: float = (text_rect.size.y + font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
		var text_col: Color = Color(TEXT_COLOR.r, TEXT_COLOR.g, TEXT_COLOR.b, alpha)
		draw_string(font, Vector2(text_rect.position.x, text_rect.position.y + middle), text,
			HORIZONTAL_ALIGNMENT_CENTER, text_rect.size.x, font_size, text_col, TextServer.OVERRUN_TRIM_ELLIPSIS)

	if is_hovered() and not disabled:
		_draw_hover_ring(rect, s)


func _draw_rounded_box(rect: Rect2, bg: Color, border: Color, radius: float, border_w: float) -> void:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(int(round(border_w)))
	style.set_corner_radius_all(int(round(radius)))
	draw_style_box(style, rect)


func _draw_hover_ring(rect: Rect2, s: float) -> void:
	var corners: Array[Vector2] = [
		rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y),
	]
	var extent: float = minf(14.0 * s, minf(rect.size.x, rect.size.y) * 0.45)
	for index: int in corners.size():
		draw_set_transform(corners[index], float(index) * PI * 0.5, Vector2.ONE)
		draw_texture_rect(HOVER_RING, Rect2(Vector2.ZERO, Vector2.ONE * extent), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _animate() -> void:
	if _bounce != null:
		_bounce.kill()
	var target: float = 1.0
	if get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED]:
		target = 0.96
	elif is_hovered():
		target = 1.03
	_bounce = create_tween()
	_bounce.tween_property(self, "_visual_scale", target, 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_hover() -> void:
	if disabled:
		return
	if play_sounds:
		GM.audio_play_sound(A.snd_pass_carditems, 0.0, false)
	_animate()


func _on_pressed() -> void:
	if play_sounds:
		GM.audio_play_sound(A.snd_select_tile, 0.0, false)
