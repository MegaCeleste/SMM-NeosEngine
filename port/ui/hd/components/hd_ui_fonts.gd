class_name HdUiFonts
extends RefCounted
## Shared typography and palette for the vector title and menu screens.

const LATIN_FONT: Font = preload("res://assets/fonts/MARIOMAKER.otf")
const CJK_FONT: Font = preload("res://assets/fonts/fontcjk.ttf")
const CHINESE_LANGUAGE: int = 4
const MAROON: Color = Color("#590f10")
const YELLOW: Color = Color("#fdcb00")
const WHITE: Color = Color.WHITE
const SHADOW: Color = Color(0.0, 0.0, 0.0, 0.45)
const CAPSULE_BACKGROUND: Color = Color(0.2, 0.22, 0.26, 0.72)


## The active locale decides whether glyphs come from the Latin or the CJK font.
static func for_locale() -> Font:
	return CJK_FONT if Locale.language_index() == CHINESE_LANGUAGE else LATIN_FONT


## Each call returns a new style owned by the caller.
static func capsule_style(background: Color, radius: int = 14, pad_h: float = 14.0, pad_v: float = 4.0) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = background
	style.set_corner_radius_all(radius)
	style.content_margin_left = pad_h
	style.content_margin_right = pad_h
	style.content_margin_top = pad_v
	style.content_margin_bottom = pad_v
	return style


## Returns the 16:9 game canvas bounds in `control`'s local coordinates.
static func canvas_rect(control: Control) -> Rect2:
	var bounds: Rect2 = Rect2(Vector2.ZERO, control.size)
	if not bounds.has_area():
		return bounds
	var output: Rect2 = GM.output_rect()
	if not output.has_area():
		return bounds
	var local_output: Rect2 = Rect2(output.position - control.global_position, output.size)
	var clipped: Rect2 = bounds.intersection(local_output)
	return clipped if clipped.has_area() else bounds


## Uniform scale factor relative to the 1152x648 (384x216 * 3) vector design grid.
static func ui_scale(rect: Rect2) -> float:
	return clampf(minf(rect.size.x / 1152.0, rect.size.y / 648.0), 0.4, 4.0)


## Draw centered text with a soft drop shadow so it stays readable over the live demo course.
static func draw_shadowed(canvas: CanvasItem, text: String, rect: Rect2, size: int, color: Color) -> void:
	var font: Font = for_locale()
	var middle: float = (rect.size.y + font.get_ascent(size) - font.get_descent(size)) * 0.5
	var origin: Vector2 = Vector2(rect.position.x, rect.position.y + middle)
	var align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
	canvas.draw_string(font, origin + Vector2(0.0, 2.0), text, align, rect.size.x, size, SHADOW)
	canvas.draw_string(font, origin, text, align, rect.size.x, size, color)
