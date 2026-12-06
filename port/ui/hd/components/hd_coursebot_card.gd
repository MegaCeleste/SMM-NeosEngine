class_name HdCoursebotCard
extends BaseButton
## SMM2 Coursebot grid card displaying a localized tag stamp or course badge and title.

const CARD_TEX: Texture2D = preload("res://ui/assets/coursebot/card.svg")
const CLEAR_TEX: Texture2D = preload("res://ui/assets/coursebot/clear_condition.svg")
const HOVER_RING: Texture2D = preload("res://ui/assets/common/hover.svg")
const DESIGN_SIZE: Vector2 = Vector2(300.0, 144.0)
const SCREEN_AREA: Rect2 = Rect2(9.0, 9.0, 282.0, 84.0)
const TITLE_AREA: Rect2 = Rect2(14.0, 99.0, 272.0, 36.0)
const TITLE_COLOR: Color = Color("#3c4463")
const READONLY_BG: Color = Color(0.11, 0.14, 0.22, 0.88)
const RING_CORNER_SIZE: float = 16.0

var is_empty_slot: bool = false:
	set(value):
		is_empty_slot = value
		disabled = is_empty_slot
		focus_mode = Control.FOCUS_NONE if is_empty_slot else Control.FOCUS_ALL
		mouse_filter = Control.MOUSE_FILTER_IGNORE if is_empty_slot else Control.MOUSE_FILTER_STOP
		queue_redraw()
var is_selected: bool = false:
	set(value):
		is_selected = value
		queue_redraw()
var course_title: String = "":
	set(value):
		course_title = value
		queue_redraw()
var tag_index: int = -1:
	set(value):
		tag_index = value
		queue_redraw()
var style_badge: String = "":
	set(value):
		style_badge = value
		queue_redraw()
var theme_badge: String = "":
	set(value):
		theme_badge = value
		queue_redraw()
var read_only_badge: String = "":
	set(value):
		read_only_badge = value
		queue_redraw()
var has_clear_condition: bool = false:
	set(value):
		has_clear_condition = value
		queue_redraw()
var play_sounds: bool = true

var _visual_scale: float = 1.0:
	set(value):
		_visual_scale = value
		queue_redraw()
var _bounce: Tween


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE if is_empty_slot else Control.MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = true
	focus_mode = Control.FOCUS_NONE if is_empty_slot else Control.FOCUS_ALL
	custom_minimum_size = DESIGN_SIZE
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
	var unit: float = minf(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y)
	var scale_mult: float = _visual_scale if (not is_empty_slot and not disabled) else 1.0
	var factor: float = unit * scale_mult
	var card_size: Vector2 = DESIGN_SIZE * factor
	var origin: Vector2 = (size - card_size) * 0.5
	var card_rect: Rect2 = Rect2(origin, card_size)

	draw_texture_rect(CARD_TEX, card_rect, false)
	if is_empty_slot:
		return

	var screen_rect: Rect2 = Rect2(origin + SCREEN_AREA.position * factor, SCREEN_AREA.size * factor)
	var font: Font = HdUiFonts.for_locale()
	if tag_index >= 0 and tag_index < HdCoursebotStamps.TAG_COUNT:
		var sheet: Texture2D = HdCoursebotStamps.localized_sheet()
		var region: Rect2 = HdCoursebotStamps.region_for_tag(tag_index)
		if sheet != null and region.has_area():
			var stamp_h: float = screen_rect.size.y
			var stamp_w: float = stamp_h * (region.size.x / region.size.y)
			if stamp_w > screen_rect.size.x:
				stamp_w = screen_rect.size.x
				stamp_h = stamp_w * (region.size.y / region.size.x)
			var stamp_pos: Vector2 = screen_rect.position + (screen_rect.size - Vector2(stamp_w, stamp_h)) * 0.5
			draw_texture_rect_region(sheet, Rect2(stamp_pos, Vector2(stamp_w, stamp_h)), region)
	else:
		var badge_text: String = style_badge if theme_badge.is_empty() else "%s · %s" % [style_badge, theme_badge]
		var badge_size: int = maxi(10, int(round(16.0 * factor)))
		var badge_mid: float = (screen_rect.size.y + font.get_ascent(badge_size) - font.get_descent(badge_size)) * 0.5
		draw_string(font, Vector2(screen_rect.position.x, screen_rect.position.y + badge_mid), badge_text,
			HORIZONTAL_ALIGNMENT_CENTER, screen_rect.size.x, badge_size, Color("#cfd7ea"))

	if has_clear_condition:
		var icon_side: float = 18.0 * factor
		draw_texture_rect(CLEAR_TEX, Rect2(screen_rect.position + Vector2(6.0, 6.0) * factor,
			Vector2(icon_side, icon_side)), false)

	if not read_only_badge.is_empty():
		var pill_font: int = maxi(9, int(round(11.0 * factor)))
		var pill_w: float = minf(screen_rect.size.x * 0.65, 118.0 * factor)
		var pill_h: float = 20.0 * factor
		var pill_rect: Rect2 = Rect2(
			Vector2(screen_rect.end.x - pill_w - 5.0 * factor, screen_rect.position.y + 5.0 * factor),
			Vector2(pill_w, pill_h),
		)
		draw_rect(pill_rect, READONLY_BG, true)
		var pill_mid: float = (pill_h + font.get_ascent(pill_font) - font.get_descent(pill_font)) * 0.5
		draw_string(font, Vector2(pill_rect.position.x, pill_rect.position.y + pill_mid), read_only_badge,
			HORIZONTAL_ALIGNMENT_CENTER, pill_rect.size.x, pill_font, Color("#fdcb00"))

	var title_rect: Rect2 = Rect2(origin + TITLE_AREA.position * factor, TITLE_AREA.size * factor)
	var title_size: int = maxi(11, int(round(19.0 * factor)))
	var title_mid: float = (title_rect.size.y + font.get_ascent(title_size) - font.get_descent(title_size)) * 0.5
	draw_string(font, Vector2(title_rect.position.x, title_rect.position.y + title_mid), course_title,
		HORIZONTAL_ALIGNMENT_CENTER, title_rect.size.x, title_size, TITLE_COLOR, TextServer.OVERRUN_TRIM_ELLIPSIS)

	if is_hovered() and not disabled:
		_draw_hover_ring(card_rect, factor)


func _draw_hover_ring(rect: Rect2, factor: float) -> void:
	var corners: Array[Vector2] = [
		rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y),
	]
	var extent: float = minf(RING_CORNER_SIZE * factor, minf(rect.size.x, rect.size.y) * 0.5)
	for index: int in corners.size():
		draw_set_transform(corners[index], float(index) * PI * 0.5, Vector2.ONE)
		draw_texture_rect(HOVER_RING, Rect2(Vector2.ZERO, Vector2.ONE * extent), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _animate() -> void:
	if is_empty_slot:
		return
	if _bounce != null:
		_bounce.kill()
	var target: float = 1.0
	if get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED]:
		target = 0.97
	elif is_hovered():
		target = 1.03
	_bounce = create_tween()
	_bounce.tween_property(self, "_visual_scale", target, 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_hover() -> void:
	if is_empty_slot or disabled:
		return
	if play_sounds:
		GM.audio_play_sound(A.snd_pass_carditems, 0.0, false)
	_animate()


func _on_pressed() -> void:
	if play_sounds and not is_empty_slot:
		GM.audio_play_sound(A.snd_select_tile, 0.0, false)
