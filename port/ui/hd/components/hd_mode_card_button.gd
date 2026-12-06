class_name HdModeCardButton
extends HdSvgButton
## A 486x93 menu card rendered with preserved aspect ratio, centered caption and optional offline badge.

const DESIGN_SIZE: Vector2 = Vector2(486.0, 93.0)
const TEXT_AREA_FULL: Rect2 = Rect2(92.0, 6.0, 376.0, 75.0)
const TEXT_AREA_WITH_BADGE: Rect2 = Rect2(92.0, 6.0, 294.0, 75.0)
const BADGE_AREA: Rect2 = Rect2(390.0, 26.0, 84.0, 34.0)
const BADGE_COLOR: Color = Color("#8a8a99")

var caption: String = "":
	set(value):
		caption = value
		queue_redraw()
var badge: String = "":
	set(value):
		badge = value
		queue_redraw()
## A muted card stays clickable but looks unavailable.
var muted: bool = false:
	set(value):
		muted = value
		modulate = Color(1.0, 1.0, 1.0, 0.62) if muted else Color.WHITE

var _badge_style: StyleBoxFlat


func _ready() -> void:
	super._ready()
	custom_minimum_size = DESIGN_SIZE * 0.5
	_badge_style = HdUiFonts.capsule_style(BADGE_COLOR, 15, 8.0, 2.0)


func _draw() -> void:
	var unit: float = minf(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y) * (_visual_scale if not disabled else 1.0)
	var card_size: Vector2 = DESIGN_SIZE * unit
	var origin: Vector2 = (size - card_size) * 0.5
	var card_rect: Rect2 = Rect2(origin, card_size)

	var texture: Texture2D = texture_normal
	var mode: DrawMode = get_draw_mode()
	if mode == DRAW_DISABLED and texture_disabled != null:
		texture = texture_disabled
	elif mode in [DRAW_PRESSED, DRAW_HOVER_PRESSED] and texture_pressed != null:
		texture = texture_pressed
	elif mode == DRAW_HOVER and texture_hover != null:
		texture = texture_hover
	if texture != null:
		draw_texture_rect(texture, card_rect, false)

	var pressed_look: bool = mode in [DRAW_PRESSED, DRAW_HOVER_PRESSED]
	var color: Color = HdUiFonts.YELLOW if pressed_look else HdUiFonts.MAROON
	var font: Font = HdUiFonts.for_locale()
	var font_size: int = maxi(10, int(round(30.0 * unit)))
	var source_area: Rect2 = TEXT_AREA_FULL if badge.is_empty() else TEXT_AREA_WITH_BADGE
	var area: Rect2 = Rect2(origin + source_area.position * unit, source_area.size * unit)
	var middle: float = (area.size.y + font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	draw_string(font, Vector2(area.position.x, area.position.y + middle), caption,
		HORIZONTAL_ALIGNMENT_CENTER, area.size.x, font_size, color)

	if not badge.is_empty():
		var pill: Rect2 = Rect2(origin + BADGE_AREA.position * unit, BADGE_AREA.size * unit)
		_badge_style.set_corner_radius_all(int(pill.size.y * 0.5))
		draw_style_box(_badge_style, pill)
		var small: int = maxi(8, int(round(16.0 * unit)))
		var small_middle: float = (pill.size.y + font.get_ascent(small) - font.get_descent(small)) * 0.5
		draw_string(font, Vector2(pill.position.x, pill.position.y + small_middle), badge,
			HORIZONTAL_ALIGNMENT_CENTER, pill.size.x, small, HdUiFonts.WHITE)

	if hover_ring != null and not disabled and (is_hovered() or has_focus()):
		var extent: float = minf(RING_CORNER_SIZE * unit, minf(card_rect.size.x, card_rect.size.y) * 0.5)
		var corners: Array[Vector2] = [
			card_rect.position, Vector2(card_rect.end.x, card_rect.position.y),
			card_rect.end, Vector2(card_rect.position.x, card_rect.end.y),
		]
		for index: int in corners.size():
			draw_set_transform(corners[index], float(index) * PI * 0.5, Vector2.ONE)
			draw_texture_rect(hover_ring, Rect2(Vector2.ZERO, Vector2.ONE * extent), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
