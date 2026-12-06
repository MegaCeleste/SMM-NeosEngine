class_name HdCoursebotPreview
extends Control
## 16:9 course detail preview displaying localized tag stamp, date/time bar and badges.

const CLEAR_TEX: Texture2D = preload("res://ui/assets/coursebot/clear_condition.svg")
const BG_COLOR: Color = Color("#203452")
const STRIPE_COLOR: Color = Color("#182944")
const FOOTER_BG: Color = Color(0.06, 0.09, 0.14, 0.72)
const CHIP_BG: Color = Color(0.11, 0.14, 0.22, 0.85)

var tag_index: int = -1:
	set(value):
		tag_index = value
		queue_redraw()
var style_text: String = "SMW":
	set(value):
		style_text = value
		queue_redraw()
var theme_text: String = "Ground":
	set(value):
		theme_text = value
		queue_redraw()
var date_text: String = "":
	set(value):
		date_text = value
		queue_redraw()
var time_text: String = "":
	set(value):
		time_text = value
		queue_redraw()
var read_only_text: String = "":
	set(value):
		read_only_text = value
		queue_redraw()
var has_clear_condition: bool = false:
	set(value):
		has_clear_condition = value
		queue_redraw()
var ui_scale: float = 1.0:
	set(value):
		ui_scale = value
		queue_redraw()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var s: float = maxf(0.4, ui_scale)
	var rect: Rect2 = Rect2(Vector2.ZERO, size)
	if not rect.has_area():
		return
	draw_rect(rect, BG_COLOR, true)
	var stripe_h: float = maxf(2.0, 4.0 * s)
	var y: float = 0.0
	while y < rect.size.y:
		draw_rect(Rect2(0.0, y, rect.size.x, stripe_h * 0.5), STRIPE_COLOR, true)
		y += stripe_h

	var font: Font = HdUiFonts.for_locale()
	if tag_index >= 0 and tag_index < HdCoursebotStamps.TAG_COUNT:
		var sheet: Texture2D = HdCoursebotStamps.localized_sheet()
		var region: Rect2 = HdCoursebotStamps.region_for_tag(tag_index)
		if sheet != null and region.has_area():
			draw_texture_rect_region(sheet, rect, region)
	else:
		var center_font: int = maxi(14, int(round(22.0 * s)))
		var label: String = "%s · %s" % [style_text, theme_text]
		var mid: float = (rect.size.y + font.get_ascent(center_font) - font.get_descent(center_font)) * 0.5
		draw_string(font, Vector2(0.0, mid), label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x,
			center_font, Color("#d4e1f7"))

	if has_clear_condition:
		var icon_side: float = 24.0 * s
		draw_texture_rect(CLEAR_TEX, Rect2(Vector2(10.0, 10.0) * s, Vector2(icon_side, icon_side)), false)

	var chip_font: int = maxi(10, int(round(13.0 * s)))
	var chip_h: float = 24.0 * s
	var chip_text: String = "%s · %s" % [style_text, theme_text]
	if not read_only_text.is_empty():
		chip_text = "%s · %s" % [read_only_text, chip_text]
	var chip_w: float = minf(rect.size.x - 20.0 * s, font.get_string_size(chip_text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, chip_font).x + 18.0 * s)
	var chip_rect: Rect2 = Rect2(rect.size.x - chip_w - 8.0 * s, 8.0 * s, chip_w, chip_h)
	draw_rect(chip_rect, CHIP_BG, true)
	var chip_mid: float = (chip_h + font.get_ascent(chip_font) - font.get_descent(chip_font)) * 0.5
	var chip_color: Color = Color("#fdcb00") if not read_only_text.is_empty() else Color.WHITE
	draw_string(font, Vector2(chip_rect.position.x, chip_rect.position.y + chip_mid), chip_text,
		HORIZONTAL_ALIGNMENT_CENTER, chip_rect.size.x, chip_font, chip_color)

	if not date_text.is_empty() or not time_text.is_empty():
		var bar_h: float = 28.0 * s
		var bar_rect: Rect2 = Rect2(0.0, rect.size.y - bar_h, rect.size.x, bar_h)
		draw_rect(bar_rect, FOOTER_BG, true)
		var bar_font: int = maxi(11, int(round(15.0 * s)))
		var bar_mid: float = (bar_h + font.get_ascent(bar_font) - font.get_descent(bar_font)) * 0.5
		if not date_text.is_empty():
			draw_string(font, Vector2(10.0 * s, bar_rect.position.y + bar_mid), date_text,
				HORIZONTAL_ALIGNMENT_LEFT, rect.size.x * 0.6, bar_font, Color.WHITE)
		if not time_text.is_empty():
			draw_string(font, Vector2(rect.size.x * 0.4, bar_rect.position.y + bar_mid), time_text,
				HORIZONTAL_ALIGNMENT_RIGHT, rect.size.x * 0.6 - 10.0 * s, bar_font, Color.WHITE)

	draw_rect(rect, Color("#9c9faf"), false, maxf(1.5, 2.0 * s))
