class_name HdEditorQuickSlot
extends BaseButton
## HD quick-bar slot rendering a vector card frame with a crisp pixel-art sprite icon inside.

const CARD_NORMAL: Texture2D = preload("res://ui/assets/editor/top_panel/btn_card.svg")
const CARD_PRESSED: Texture2D = preload("res://ui/assets/editor/top_panel/btn_card_pressed.svg")
const CARD_DISABLED: Texture2D = preload("res://ui/assets/editor/top_panel/btn_card_disabled.svg")
const CARD_TOP: Texture2D = preload("res://ui/assets/editor/top_panel/card_top.svg")
const HOVER_RING: Texture2D = preload("res://ui/assets/common/hover.svg")

const CATEGORY_COLORS: Array[Color] = [
	Color("#17b7e5"), # Terrain / Blocks
	Color("#e04fb8"), # Items
	Color("#53c430"), # Enemies
	Color("#f5b800"), # Gizmos
	Color("#9074f0"), # Extra sound category
]

var slot_index: int = 0
var active_slot: bool = false
var limit_disabled: bool = false
var category_color_index: int = 0
var sprite_id: int = -1
var sprite_frame: int = 0
var is_custom_sprite: bool = false

var _icon_layer: Control
var _visual_scale: float = 1.0:
	set(value):
		_visual_scale = value
		queue_redraw()
		if _icon_layer != null:
			_icon_layer.queue_redraw()
var _tween: Tween


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = false
	focus_mode = Control.FOCUS_ALL
	_icon_layer = _QuickSlotIcon.new()
	_icon_layer.name = "IconLayer"
	_icon_layer.owner_slot = self
	_icon_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icon_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_icon_layer)
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	button_down.connect(_on_press.bind(true))
	button_up.connect(_on_press.bind(false))


func _exit_tree() -> void:
	if _tween != null:
		_tween.kill()


func sync_from_legacy(card: GMObject) -> void:
	if card == null:
		return
	var next_active: bool = card.active == 1.0
	var next_disabled: bool = card.disabled == 1.0
	var next_cat: int = clampi(int(card.bg_color), 0, CATEGORY_COLORS.size() - 1)
	var next_custom: bool = card.is_custom_card()
	var next_sprite: int = int(card.custom_sprite) if next_custom else int(card.sprite_card)
	var next_frame: int = 0 if next_custom else int(card.obj_draw)
	if (
		next_active == active_slot and next_disabled == limit_disabled
		and next_cat == category_color_index and next_sprite == sprite_id
		and next_frame == sprite_frame and next_custom == is_custom_sprite
	):
		return
	active_slot = next_active
	limit_disabled = next_disabled
	disabled = next_disabled
	category_color_index = next_cat
	is_custom_sprite = next_custom
	sprite_id = next_sprite
	sprite_frame = next_frame
	queue_redraw()
	if _icon_layer != null:
		_icon_layer.queue_redraw()


func _draw() -> void:
	var frame_tex: Texture2D = CARD_NORMAL
	if limit_disabled:
		frame_tex = CARD_DISABLED
	elif active_slot or button_pressed:
		frame_tex = CARD_PRESSED
	var draw_size: Vector2 = size * _visual_scale
	var origin: Vector2 = (size - draw_size) * 0.5
	draw_texture_rect(frame_tex, Rect2(origin, draw_size), false)
	var top_h: float = draw_size.y * (6.0 / 69.0)
	var top_color: Color = CATEGORY_COLORS[clampi(category_color_index, 0, CATEGORY_COLORS.size() - 1)]
	draw_texture_rect(CARD_TOP, Rect2(origin, Vector2(draw_size.x, top_h)), false, top_color)
	if is_hovered() and not disabled:
		var corner: float = clampf(draw_size.x * 0.2, 8.0, 18.0)
		var rect: Rect2 = Rect2(origin, draw_size)
		var corners: Array[Vector2] = [
			rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y),
		]
		for index: int in corners.size():
			draw_set_transform(corners[index], float(index) * PI * 0.5, Vector2.ONE)
			draw_texture_rect(HOVER_RING, Rect2(Vector2.ZERO, Vector2.ONE * corner), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _on_hover(entered: bool) -> void:
	if entered and not disabled:
		GM.audio_play_sound(A.snd_pass_carditems, 0.0, false)
	if not button_pressed:
		_animate_scale(1.05 if (is_hovered() and not disabled) else 1.0)


func _on_press(is_down: bool) -> void:
	if disabled:
		return
	_animate_scale(0.94 if is_down else (1.05 if is_hovered() else 1.0))


func _animate_scale(target: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "_visual_scale", target, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


class _QuickSlotIcon extends Control:
	var owner_slot: HdEditorQuickSlot = null

	func _draw() -> void:
		if owner_slot == null or owner_slot.sprite_id < 0 or not GM.sprite_exists(owner_slot.sprite_id):
			return
		var sprite: GMSprite = GM.sprites[owner_slot.sprite_id]
		if sprite == null:
			return
		var tex: Texture2D = sprite.texture()
		if tex == null or sprite.width <= 0 or sprite.height <= 0:
			return
		var frame_idx: int = clampi(owner_slot.sprite_frame, 0, maxi(0, sprite.frames - 1))
		var src_rect: Rect2
		var avail: Vector2
		var fit: float
		var dst_size: Vector2
		var center: Vector2 = Vector2(size.x * 0.5, size.y * (34.0 / 69.0))
		if not owner_slot.is_custom_sprite and sprite.width == 22 and sprite.height == 34:
			# Legacy card sprites (22x34) pad transparent margins around a 22x22 icon region at y=6..28.
			src_rect = Rect2(float(frame_idx * 22), 6.0, 22.0, 22.0)
			avail = Vector2(size.x * (58.0 / 66.0), size.y * (56.0 / 69.0))
			fit = minf(avail.x / 22.0, avail.y / 22.0) * owner_slot._visual_scale
			dst_size = Vector2(22.0, 22.0) * fit
		else:
			src_rect = Rect2(
				float(frame_idx * sprite.width), 0.0, float(sprite.width), float(sprite.height)
			)
			avail = Vector2(size.x * 0.78, size.y * 0.72)
			fit = minf(avail.x / float(sprite.width), avail.y / float(sprite.height)) * owner_slot._visual_scale
			dst_size = Vector2(float(sprite.width), float(sprite.height)) * fit
		var tint: Color = Color(1.0, 1.0, 1.0, 0.45) if owner_slot.limit_disabled else Color.WHITE
		draw_texture_rect_region(tex, Rect2(center - dst_size * 0.5, dst_size), src_rect, tint)
