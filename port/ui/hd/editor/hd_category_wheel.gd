class_name HdCategoryWheel
extends Control
## HD vector SMM2 radial category wheel integrated with EditorPalettePages and EntityRegistry.

const RING_SHADER: Shader = preload("res://ui/hd/editor/hd_palette_ring.gdshader")
const SECTOR_SHADER: Shader = preload("res://ui/hd/editor/hd_palette_sector.gdshader")

const RING_SHADOW_TEX: Texture2D = preload("res://ui/assets/editor/top_panel/palette/ring_shadow.svg")
const RING_7_TEX: Texture2D = preload("res://ui/assets/editor/top_panel/palette/ring_7.svg")
const RING_8_TEX: Texture2D = preload("res://ui/assets/editor/top_panel/palette/ring_8.svg")
const RING_10_TEX: Texture2D = preload("res://ui/assets/editor/top_panel/palette/ring_10.svg")

const SECTOR_7_TEX: Texture2D = preload("res://ui/assets/editor/top_panel/palette/sector_7.svg")
const SECTOR_8_TEX: Texture2D = preload("res://ui/assets/editor/top_panel/palette/sector_8.svg")
const SECTOR_10_TEX: Texture2D = preload("res://ui/assets/editor/top_panel/palette/sector_10.svg")

const ITEM_TEX: Texture2D = preload("res://ui/assets/editor/top_panel/palette/item.svg")
const NEXT_TEX: Texture2D = preload("res://ui/assets/editor/top_panel/palette/next.svg")
const CLOSE_TEX: Texture2D = preload("res://ui/assets/common/btn_close.svg")

const CATEGORY_ICONS: Array[Texture2D] = [
	preload("res://ui/assets/editor/top_panel/palette/category_terrain.svg"),
	preload("res://ui/assets/editor/top_panel/palette/category_items.svg"),
	preload("res://ui/assets/editor/top_panel/palette/category_enemies.svg"),
	preload("res://ui/assets/editor/top_panel/palette/category_gizmos.svg"),
]
const CATEGORY_LEGACY_IDS: Array[int] = [66, 67, 68, 69]

const CATEGORY_MAIN_COLORS: Array[Color] = [
	Color("#29b8e6"),
	Color("#e462d1"),
	Color("#59d438"),
	Color("#ffd41c"),
]
const CATEGORY_RING_COLORS: Array[Color] = [
	Color("#d3f0fa"),
	Color("#f9dff5"),
	Color("#dcf5d2"),
	Color("#fdf5cf"),
]
const CATEGORY_DASH_COLORS: Array[Color] = [
	Color("#94d9f1"),
	Color("#ebaaea"),
	Color("#9de186"),
	Color("#f3dc7b"),
]
const MAROON_DARK: Color = Color("#5d1c1c")
const ADJACENT_OFFSET_DESIGN: float = 342.0
const PAGE_ANIM_SECONDS: float = 0.24
const TABS_ANIM_SECONDS: float = 0.20

var _backdrop: ColorRect
var _top_bar: Panel
var _category_tabs: Array[_CategoryTab] = []
var _page_dots: _PageDots
var _close_btn: HdSvgButton

var _prev_btn: _AdjacentWheelButton
var _next_btn: _AdjacentWheelButton

var _ghost_wheel: Control
var _ghost_ring_shadow: TextureRect
var _ghost_ring_tex: TextureRect
var _ghost_ring_mat: ShaderMaterial
var _ghost_slots: Array[_WheelSlot] = []
var _ghost_center_preview: _PixelSpriteIcon

var _wheel_root: Control
var _ring_shadow: TextureRect
var _ring_tex: TextureRect
var _ring_mat: ShaderMaterial
var _sector_tex: TextureRect
var _sector_mat: ShaderMaterial
var _center_preview: _PixelSpriteIcon
var _slot_controls: Array[_WheelSlot] = []

var _was_open: bool = false
var _last_page: int = -1
var _last_header: int = -1
var _last_slot_count: int = 8
var _hovered_slot: int = -1
var _slot_cards: Dictionary[int, GMObject] = {}
var _last_canvas: Rect2 = Rect2()

var _snap_header: int = -1
var _snap_slot_count: int = 8
var _snap_slots: Array[Dictionary] = []
var _snap_center: Dictionary = {}

var _open_tween: Tween
var _page_tween: Tween
var _tabs_tween: Tween


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	G.config.language_changed.connect(_refresh_localization)
	resized.connect(_on_resized)
	_refresh_localization()
	_layout_all(true)
	hide()


func _exit_tree() -> void:
	if G.config.language_changed.is_connected(_refresh_localization):
		G.config.language_changed.disconnect(_refresh_localization)
	_kill_tweens()


func _process(_delta: float) -> void:
	if not visible:
		return
	var canvas: Rect2 = HdUiFonts.canvas_rect(self)
	if not canvas.is_equal_approx(_last_canvas):
		_layout_all(true)


func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.name = "WheelBackdrop"
	_backdrop.color = Color(0.20, 0.27, 0.39, 0.48)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.gui_input.connect(_on_backdrop_input)
	add_child(_backdrop)

	_top_bar = Panel.new()
	_top_bar.name = "WheelTopBar"
	_top_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	var top_style: StyleBoxFlat = StyleBoxFlat.new()
	top_style.bg_color = Color(0.84, 0.86, 0.90, 0.62)
	_top_bar.add_theme_stylebox_override("panel", top_style)
	add_child(_top_bar)

	for i: int in 4:
		var tab: _CategoryTab = _CategoryTab.new()
		tab.name = "CategoryTab%d" % i
		tab.header_index = i
		tab.icon_texture = CATEGORY_ICONS[i]
		tab.accent_color = CATEGORY_MAIN_COLORS[i]
		tab.pressed.connect(func() -> void: HdEditorBridge.wheel_select_category(i))
		_category_tabs.append(tab)
		_top_bar.add_child(tab)

	_page_dots = _PageDots.new()
	_page_dots.name = "PageDots"
	_page_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_child(_page_dots)

	_close_btn = HdSvgButton.new()
	_close_btn.name = "WheelCloseButton"
	_close_btn.texture_normal = CLOSE_TEX
	_close_btn.play_sounds = false
	_close_btn.pressed.connect(HdEditorBridge.wheel_close)
	_top_bar.add_child(_close_btn)

	_prev_btn = _AdjacentWheelButton.new()
	_prev_btn.name = "PrevPageButton"
	_prev_btn.is_next = false
	_prev_btn.ring_shader = RING_SHADER
	_prev_btn.ring_texture = RING_8_TEX
	_prev_btn.arrow_texture = NEXT_TEX
	_prev_btn.pressed.connect(func() -> void: HdEditorBridge.wheel_step_page(-1))
	add_child(_prev_btn)

	_next_btn = _AdjacentWheelButton.new()
	_next_btn.name = "NextPageButton"
	_next_btn.is_next = true
	_next_btn.ring_shader = RING_SHADER
	_next_btn.ring_texture = RING_8_TEX
	_next_btn.arrow_texture = NEXT_TEX
	_next_btn.pressed.connect(func() -> void: HdEditorBridge.wheel_step_page(1))
	add_child(_next_btn)

	_build_ghost_wheel()
	_build_main_wheel()


func _build_ghost_wheel() -> void:
	_ghost_wheel = Control.new()
	_ghost_wheel.name = "GhostWheel"
	_ghost_wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ghost_wheel.hide()
	add_child(_ghost_wheel)

	_ghost_ring_shadow = TextureRect.new()
	_ghost_ring_shadow.texture = RING_SHADOW_TEX
	_ghost_ring_shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ghost_ring_shadow.stretch_mode = TextureRect.STRETCH_SCALE
	_ghost_ring_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ghost_wheel.add_child(_ghost_ring_shadow)

	_ghost_ring_mat = ShaderMaterial.new()
	_ghost_ring_mat.shader = RING_SHADER
	_ghost_ring_tex = TextureRect.new()
	_ghost_ring_tex.texture = RING_8_TEX
	_ghost_ring_tex.material = _ghost_ring_mat
	_ghost_ring_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ghost_ring_tex.stretch_mode = TextureRect.STRETCH_SCALE
	_ghost_ring_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ghost_wheel.add_child(_ghost_ring_tex)

	for i: int in 10:
		var slot: _WheelSlot = _WheelSlot.new()
		slot.slot_value = i
		slot.frame_texture = ITEM_TEX
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ghost_slots.append(slot)
		_ghost_wheel.add_child(slot)

	_ghost_center_preview = _PixelSpriteIcon.new()
	_ghost_center_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ghost_center_preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ghost_wheel.add_child(_ghost_center_preview)


func _build_main_wheel() -> void:
	_wheel_root = Control.new()
	_wheel_root.name = "MainWheel"
	_wheel_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_wheel_root.gui_input.connect(_on_wheel_gui_input)
	_wheel_root.mouse_exited.connect(_on_wheel_mouse_exited)
	add_child(_wheel_root)

	_ring_shadow = TextureRect.new()
	_ring_shadow.name = "RingShadow"
	_ring_shadow.texture = RING_SHADOW_TEX
	_ring_shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ring_shadow.stretch_mode = TextureRect.STRETCH_SCALE
	_ring_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wheel_root.add_child(_ring_shadow)

	_ring_mat = ShaderMaterial.new()
	_ring_mat.shader = RING_SHADER
	_ring_tex = TextureRect.new()
	_ring_tex.name = "WheelRing"
	_ring_tex.texture = RING_8_TEX
	_ring_tex.material = _ring_mat
	_ring_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ring_tex.stretch_mode = TextureRect.STRETCH_SCALE
	_ring_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wheel_root.add_child(_ring_tex)

	_sector_mat = ShaderMaterial.new()
	_sector_mat.shader = SECTOR_SHADER
	_sector_tex = TextureRect.new()
	_sector_tex.name = "WheelSector"
	_sector_tex.texture = SECTOR_8_TEX
	_sector_tex.material = _sector_mat
	_sector_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sector_tex.stretch_mode = TextureRect.STRETCH_SCALE
	_sector_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sector_tex.hide()
	_wheel_root.add_child(_sector_tex)

	for i: int in 10:
		var slot: _WheelSlot = _WheelSlot.new()
		slot.name = "WheelSlot%d" % i
		slot.slot_value = i
		slot.frame_texture = ITEM_TEX
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_slot_controls.append(slot)
		_wheel_root.add_child(slot)

	_center_preview = _PixelSpriteIcon.new()
	_center_preview.name = "CenterPreviewIcon"
	_center_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center_preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_wheel_root.add_child(_center_preview)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var key_ev: InputEventKey = event as InputEventKey
		if key_ev.pressed and not key_ev.echo:
			if key_ev.keycode == KEY_ESCAPE:
				HdEditorBridge.wheel_close()
				accept_event()
			elif key_ev.keycode == KEY_LEFT:
				HdEditorBridge.wheel_step_page(-1)
				accept_event()
			elif key_ev.keycode == KEY_RIGHT:
				HdEditorBridge.wheel_step_page(1)
				accept_event()
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed:
			if mb.button_index == MOUSE_BUTTON_RIGHT:
				HdEditorBridge.wheel_close()
				accept_event()
			elif mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				HdEditorBridge.wheel_step_page(-1)
				accept_event()
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				HdEditorBridge.wheel_step_page(1)
				accept_event()


func sync_from_backend(wheel_open: bool) -> void:
	if not wheel_open:
		if _was_open:
			_was_open = false
			_last_page = -1
			_last_header = -1
			_hovered_slot = -1
			_slot_cards.clear()
			_snap_slots.clear()
			_snap_header = -1
			_kill_tweens()
			_ghost_wheel.hide()
			_wheel_root.scale = Vector2.ONE
			_wheel_root.modulate = Color.WHITE
			mouse_filter = Control.MOUSE_FILTER_IGNORE
			hide()
		return

	if not _was_open:
		_was_open = true
		mouse_filter = Control.MOUSE_FILTER_STOP
		show()
		_play_open_anim()

	var canvas: Rect2 = HdUiFonts.canvas_rect(self)
	if not canvas.is_equal_approx(_last_canvas):
		_layout_all(true)

	var panel: GMObject = HdEditorBridge.wheel_panel()
	var circle: GMObject = HdEditorBridge.wheel_circle()
	if panel == null:
		return

	var page: int = clampi(int(panel.value), 1, EditorPalettePages.total_pages())
	var header: int = clampi(int(panel.header), 0, 3)
	var cards: Array[GMObject] = HdEditorBridge.wheel_cards()
	var slot_count: int = HdEditorBridge.wheel_slot_count(circle, cards)

	var page_changed: bool = page != _last_page
	var header_changed: bool = header != _last_header
	var prev_page: int = _last_page
	var prev_header: int = _last_header

	if page_changed:
		_hovered_slot = -1

	_last_page = page
	_last_header = header
	_last_slot_count = slot_count

	_apply_category_theme(header, slot_count)
	_sync_header_and_adjacent(page, header, header_changed and prev_header >= 0)
	_sync_slots(cards, slot_count)
	_sync_center_preview(circle, cards)

	if page_changed and prev_page > 0 and _snap_header >= 0:
		_play_page_transition(1 if page > prev_page else -1)
	_capture_snapshot(header, slot_count, circle, cards)


func _apply_category_theme(header: int, slot_count: int) -> void:
	_ring_mat.set_shader_parameter("ring_color", CATEGORY_RING_COLORS[header])
	_ring_mat.set_shader_parameter("dash_color", CATEGORY_DASH_COLORS[header])
	_ring_mat.set_shader_parameter("center_color", Color.WHITE)
	_sector_mat.set_shader_parameter("sector_color", CATEGORY_MAIN_COLORS[header])
	_ring_tex.texture = _ring_texture_for_count(slot_count)
	_sector_tex.texture = _sector_texture_for_count(slot_count)


func _ring_texture_for_count(slot_count: int) -> Texture2D:
	match slot_count:
		7:
			return RING_7_TEX
		10:
			return RING_10_TEX
		_:
			return RING_8_TEX


func _sector_texture_for_count(slot_count: int) -> Texture2D:
	match slot_count:
		7:
			return SECTOR_7_TEX
		10:
			return SECTOR_10_TEX
		_:
			return SECTOR_8_TEX


func _sync_header_and_adjacent(page: int, header: int, animate_tabs: bool) -> void:
	var total_pages: int = EditorPalettePages.total_pages()
	for i: int in _category_tabs.size():
		_category_tabs[i].set_selected(i == header)

	var dot_info: Vector2i = EditorPalettePages.header_page_position(page)
	_page_dots.update_state(dot_info.x, dot_info.y, CATEGORY_MAIN_COLORS[header])

	var prev_was_visible: bool = _prev_btn.visible
	var next_was_visible: bool = _next_btn.visible

	if page > 1:
		var prev_header: int = EditorPalettePages.header_for_page(page - 1)
		_prev_btn.set_category_colors(CATEGORY_RING_COLORS[prev_header], CATEGORY_DASH_COLORS[prev_header])
		_prev_btn.show()
		if not prev_was_visible:
			_prev_btn.modulate.a = 0.0
	else:
		_prev_btn.hide()

	if page < total_pages:
		var next_header: int = EditorPalettePages.header_for_page(page + 1)
		_next_btn.set_category_colors(CATEGORY_RING_COLORS[next_header], CATEGORY_DASH_COLORS[next_header])
		_next_btn.show()
		if not next_was_visible:
			_next_btn.modulate.a = 0.0
	else:
		_next_btn.hide()

	_layout_header_tabs(animate_tabs)


func _sync_slots(cards: Array[GMObject], slot_count: int) -> void:
	_slot_cards.clear()
	for slot: _WheelSlot in _slot_controls:
		slot.hide()

	var s: float = HdUiFonts.ui_scale(_last_canvas)
	var center: Vector2 = Vector2(204.0, 204.0) * s
	var radius: float = 142.5 * s
	var slot_dim: float = (62.0 if slot_count == 10 else 66.0) * s

	for card: GMObject in cards:
		var idx: int = int(card.value)
		if idx < 0 or idx >= _slot_controls.size() or idx >= slot_count:
			continue
		_slot_cards[idx] = card
		var angle: float = -PI * 0.5 + float(idx) * (TAU / float(slot_count))
		var pos: Vector2 = center + Vector2(cos(angle), sin(angle)) * radius - Vector2.ONE * (slot_dim * 0.5)
		var slot: _WheelSlot = _slot_controls[idx]
		slot.position = pos
		slot.size = Vector2.ONE * slot_dim
		slot.sync_from_card(card, idx == _hovered_slot)
		slot.show()

	var active_card: GMObject = _slot_cards.get(_hovered_slot)
	if active_card != null and active_card.disabled == 0.0:
		_sector_tex.rotation = float(_hovered_slot) * (TAU / float(slot_count))
		_sector_tex.show()
	else:
		_sector_tex.hide()


func _sync_center_preview(circle: GMObject, cards: Array[GMObject]) -> void:
	var data: Dictionary = _resolve_center_preview_data(circle, cards)
	_center_preview.set_sprite(data["sprite_id"], data["frame_idx"], data["is_custom"], false)


func _resolve_center_preview_data(circle: GMObject, cards: Array[GMObject]) -> Dictionary:
	var preview_card: GMObject = _slot_cards.get(_hovered_slot)
	if preview_card == null and not cards.is_empty():
		preview_card = cards[0]

	var custom_spr: int = -1
	var spr_id: int = -1
	var frame_idx: int = 0
	var is_custom: bool = false

	if preview_card != null:
		is_custom = not preview_card.custom_entity_id.is_empty()
		if is_custom:
			custom_spr = int(preview_card.custom_sprite)
		elif circle != null:
			spr_id = int(circle.sprite_selected)
			frame_idx = int(preview_card.image_index)
	elif circle != null:
		custom_spr = int(circle.custom_preview_sprite)
		is_custom = custom_spr >= 0
		if not is_custom and circle.image_selected != null:
			spr_id = int(circle.sprite_selected)
			frame_idx = int(circle.image_selected)

	return {
		"sprite_id": custom_spr if is_custom else spr_id,
		"frame_idx": 0 if is_custom else frame_idx,
		"is_custom": is_custom,
	}


func _capture_snapshot(header: int, slot_count: int, circle: GMObject, cards: Array[GMObject]) -> void:
	_snap_header = header
	_snap_slot_count = slot_count
	_snap_slots.clear()
	for card: GMObject in cards:
		var idx: int = int(card.value)
		if idx < 0 or idx >= _ghost_slots.size() or idx >= slot_count:
			continue
		var is_custom: bool = not card.custom_entity_id.is_empty()
		_snap_slots.append({
			"idx": idx,
			"sprite_id": int(card.custom_sprite) if is_custom else int(card.sprite_index),
			"frame_idx": 0 if is_custom else int(card.image_index),
			"is_custom": is_custom,
			"disabled": card.disabled != 0.0,
		})
	_snap_center = _resolve_center_preview_data(circle, cards)


func _populate_ghost_from_snapshot() -> void:
	var header: int = clampi(_snap_header, 0, 3)
	var slot_count: int = _snap_slot_count
	_ghost_ring_mat.set_shader_parameter("ring_color", CATEGORY_RING_COLORS[header])
	_ghost_ring_mat.set_shader_parameter("dash_color", CATEGORY_DASH_COLORS[header])
	_ghost_ring_mat.set_shader_parameter("center_color", Color.WHITE)
	_ghost_ring_tex.texture = _ring_texture_for_count(slot_count)

	for slot: _WheelSlot in _ghost_slots:
		slot.hide()

	var s: float = HdUiFonts.ui_scale(_last_canvas)
	var center: Vector2 = Vector2(204.0, 204.0) * s
	var radius: float = 142.5 * s
	var slot_dim: float = (62.0 if slot_count == 10 else 66.0) * s

	for entry: Dictionary in _snap_slots:
		var idx: int = int(entry["idx"])
		var angle: float = -PI * 0.5 + float(idx) * (TAU / float(slot_count))
		var pos: Vector2 = center + Vector2(cos(angle), sin(angle)) * radius - Vector2.ONE * (slot_dim * 0.5)
		var slot: _WheelSlot = _ghost_slots[idx]
		slot.position = pos
		slot.size = Vector2.ONE * slot_dim
		slot.sync_raw(
			int(entry["sprite_id"]),
			int(entry["frame_idx"]),
			bool(entry["is_custom"]),
			bool(entry["disabled"]),
			false
		)
		slot.show()

	if not _snap_center.is_empty():
		_ghost_center_preview.set_sprite(
			int(_snap_center["sprite_id"]),
			int(_snap_center["frame_idx"]),
			bool(_snap_center["is_custom"]),
			false
		)


func refresh_localization() -> void:
	_refresh_localization()


func relayout() -> void:
	var canvas: Rect2 = HdUiFonts.canvas_rect(self)
	if not canvas.is_equal_approx(_last_canvas):
		_layout_all(true)


func _on_resized() -> void:
	_layout_all(true)


func _refresh_localization() -> void:
	var font: Font = HdUiFonts.for_locale()
	for i: int in _category_tabs.size():
		_category_tabs[i].set_label(str(Locale.by_legacy_id(CATEGORY_LEGACY_IDS[i])), font)
	_layout_header_tabs(false)


func _wheel_center_pos(canvas: Rect2, s: float) -> Vector2:
	var top_h: float = 98.0 * s
	return Vector2(
		canvas.position.x + canvas.size.x * 0.5,
		canvas.position.y + top_h + (canvas.size.y - top_h) * 0.50
	)


func _layout_all(snap_to_target: bool = false) -> void:
	if snap_to_target:
		if _page_tween != null:
			_page_tween.kill()
		if _tabs_tween != null:
			_tabs_tween.kill()
		_ghost_wheel.hide()
		_wheel_root.scale = Vector2.ONE
		_wheel_root.modulate = Color.WHITE

	var canvas: Rect2 = HdUiFonts.canvas_rect(self)
	_last_canvas = canvas
	var s: float = HdUiFonts.ui_scale(canvas)

	_backdrop.position = canvas.position
	_backdrop.size = canvas.size

	var top_h: float = 98.0 * s
	_top_bar.position = canvas.position
	_top_bar.size = Vector2(canvas.size.x, top_h)

	_close_btn.position = Vector2(canvas.size.x - 78.0 * s, 18.0 * s)
	_close_btn.size = Vector2(60.0, 60.0) * s
	_layout_header_tabs(false)

	var wheel_size: Vector2 = Vector2(408.0, 414.0) * s
	var wheel_center: Vector2 = _wheel_center_pos(canvas, s)
	var wheel_origin: Vector2 = wheel_center - wheel_size * 0.5

	_layout_wheel_contents(wheel_origin, wheel_size, s)

	var adj_size: Vector2 = Vector2(220.0, 224.0) * s
	var adj_offset: float = ADJACENT_OFFSET_DESIGN * s
	_prev_btn.position = Vector2(wheel_center.x - adj_offset, wheel_center.y) - adj_size * 0.5
	_prev_btn.size = adj_size
	_next_btn.position = Vector2(wheel_center.x + adj_offset, wheel_center.y) - adj_size * 0.5
	_next_btn.size = adj_size

	if not _slot_cards.is_empty():
		var cards: Array[GMObject] = []
		for key: int in _slot_cards.keys():
			cards.append(_slot_cards[key])
		_sync_slots(cards, _last_slot_count)


func _layout_wheel_contents(wheel_origin: Vector2, wheel_size: Vector2, s: float) -> void:
	_wheel_root.position = wheel_origin
	_wheel_root.size = wheel_size
	_wheel_root.pivot_offset = wheel_size * 0.5

	_ring_shadow.position = Vector2.ZERO
	_ring_shadow.size = wheel_size
	_ring_tex.position = Vector2.ZERO
	_ring_tex.size = wheel_size
	_sector_tex.position = Vector2.ZERO
	_sector_tex.size = Vector2(408.0, 408.0) * s
	_sector_tex.pivot_offset = Vector2(204.0, 204.0) * s

	var preview_dim: float = 88.0 * s
	_center_preview.position = Vector2(204.0, 204.0) * s - Vector2.ONE * (preview_dim * 0.5)
	_center_preview.size = Vector2.ONE * preview_dim

	_ghost_wheel.position = wheel_origin
	_ghost_wheel.size = wheel_size
	_ghost_wheel.pivot_offset = wheel_size * 0.5
	_ghost_ring_shadow.position = Vector2.ZERO
	_ghost_ring_shadow.size = wheel_size
	_ghost_ring_tex.position = Vector2.ZERO
	_ghost_ring_tex.size = wheel_size
	_ghost_center_preview.position = _center_preview.position
	_ghost_center_preview.size = _center_preview.size


func _layout_header_tabs(animate: bool) -> void:
	if _last_canvas.size.x <= 1.0:
		return
	var s: float = HdUiFonts.ui_scale(_last_canvas)
	var expanded_w: float = 340.0 * s
	var pill_h: float = 62.0 * s
	var circle_w: float = 62.0 * s
	var gap: float = 18.0 * s
	var total_w: float = expanded_w + circle_w * 3.0 + gap * 3.0
	var start_x: float = (_last_canvas.size.x - total_w) * 0.5 - 24.0 * s
	var tab_y: float = 14.0 * s
	var cur_x: float = maxf(24.0 * s, start_x)
	var selected_center_x: float = cur_x + expanded_w * 0.5

	var tab_targets: Array[Rect2] = []
	for i: int in _category_tabs.size():
		var tab: _CategoryTab = _category_tabs[i]
		var w: float = expanded_w if tab.selected else circle_w
		var target_rect: Rect2 = Rect2(cur_x, tab_y, w, pill_h + 6.0 * s)
		tab_targets.append(target_rect)
		if tab.selected:
			selected_center_x = cur_x + w * 0.5
		cur_x += w + gap

	var dots_size: Vector2 = Vector2(expanded_w, 16.0 * s)
	var dots_pos: Vector2 = Vector2(selected_center_x - expanded_w * 0.5, tab_y + pill_h + 7.0 * s)
	_page_dots.size = dots_size

	if not animate:
		if _tabs_tween != null:
			_tabs_tween.kill()
		for i: int in _category_tabs.size():
			_category_tabs[i].position = tab_targets[i].position
			_category_tabs[i].size = tab_targets[i].size
		_page_dots.position = dots_pos
		return

	if _tabs_tween != null:
		_tabs_tween.kill()
	_tabs_tween = create_tween()
	_tabs_tween.set_parallel(true)
	_tabs_tween.set_trans(Tween.TRANS_CUBIC)
	_tabs_tween.set_ease(Tween.EASE_OUT)
	for i: int in _category_tabs.size():
		var tab: _CategoryTab = _category_tabs[i]
		_tabs_tween.tween_property(tab, "position", tab_targets[i].position, TABS_ANIM_SECONDS)
		_tabs_tween.tween_property(tab, "size", tab_targets[i].size, TABS_ANIM_SECONDS)
	_tabs_tween.tween_property(_page_dots, "position", dots_pos, TABS_ANIM_SECONDS)


func _on_backdrop_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			HdEditorBridge.wheel_close()
			accept_event()


func _on_wheel_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		var slot: int = _hit_test_sector(mm.position)
		if slot != _hovered_slot:
			_hovered_slot = slot
			var card: GMObject = _slot_cards.get(slot)
			if card != null and card.disabled == 0.0:
				HdEditorBridge.wheel_hover_slot(slot)
			_refresh_hover_visuals()
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			var slot: int = _hit_test_sector(mb.position)
			if slot >= 0 and _slot_cards.has(slot):
				_hovered_slot = slot
				_refresh_hover_visuals()
				HdEditorBridge.wheel_pick_slot(slot)
				accept_event()


func _on_wheel_mouse_exited() -> void:
	if _hovered_slot != -1:
		_hovered_slot = -1
		_refresh_hover_visuals()


func _refresh_hover_visuals() -> void:
	for idx: int in _slot_cards.keys():
		var slot: _WheelSlot = _slot_controls[idx]
		slot.set_hovered(idx == _hovered_slot)
	var active_card: GMObject = _slot_cards.get(_hovered_slot)
	if active_card != null and active_card.disabled == 0.0:
		_sector_tex.rotation = float(_hovered_slot) * (TAU / float(_last_slot_count))
		_sector_tex.show()
	else:
		_sector_tex.hide()
	var cards: Array[GMObject] = []
	for key: int in _slot_cards.keys():
		cards.append(_slot_cards[key])
	_sync_center_preview(HdEditorBridge.wheel_circle(), cards)


func _hit_test_sector(local_pos: Vector2) -> int:
	var s: float = HdUiFonts.ui_scale(_last_canvas)
	var center: Vector2 = Vector2(204.0, 204.0) * s
	var delta: Vector2 = local_pos - center
	var dist: float = delta.length()
	if dist < 81.0 * s or dist > 206.0 * s:
		return -1
	var step: float = TAU / float(_last_slot_count)
	var cw_from_top: float = fposmod(atan2(delta.y, delta.x) + PI * 0.5, TAU)
	return int(floor(fposmod(cw_from_top + step * 0.5, TAU) / step)) % _last_slot_count


func _play_open_anim() -> void:
	if _open_tween != null:
		_open_tween.kill()
	_wheel_root.scale = Vector2(0.78, 0.78)
	_open_tween = create_tween()
	_open_tween.tween_property(_wheel_root, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _play_page_transition(direction: int) -> void:
	if _page_tween != null:
		_page_tween.kill()
	if _open_tween != null:
		_open_tween.kill()

	var s: float = HdUiFonts.ui_scale(_last_canvas)
	var wheel_size: Vector2 = Vector2(408.0, 414.0) * s
	var target_origin: Vector2 = _wheel_center_pos(_last_canvas, s) - wheel_size * 0.5
	var offset_x: float = float(direction) * ADJACENT_OFFSET_DESIGN * s

	_populate_ghost_from_snapshot()
	_ghost_wheel.position = target_origin
	_ghost_wheel.scale = Vector2.ONE
	_ghost_wheel.modulate = Color.WHITE
	_ghost_wheel.show()

	_wheel_root.position = target_origin + Vector2(offset_x, 0.0)
	_wheel_root.scale = Vector2(0.54, 0.54)
	_wheel_root.modulate = Color(0.86, 0.88, 0.90, 0.88)

	_page_tween = create_tween()
	_page_tween.set_parallel(true)
	_page_tween.set_trans(Tween.TRANS_CUBIC)
	_page_tween.set_ease(Tween.EASE_OUT)

	_page_tween.tween_property(_ghost_wheel, "position", target_origin - Vector2(offset_x, 0.0), PAGE_ANIM_SECONDS)
	_page_tween.tween_property(_ghost_wheel, "scale", Vector2(0.54, 0.54), PAGE_ANIM_SECONDS)
	_page_tween.tween_property(_ghost_wheel, "modulate", Color(0.76, 0.78, 0.82, 0.0), PAGE_ANIM_SECONDS)

	_page_tween.tween_property(_wheel_root, "position", target_origin, PAGE_ANIM_SECONDS)
	_page_tween.tween_property(_wheel_root, "scale", Vector2.ONE, PAGE_ANIM_SECONDS)
	_page_tween.tween_property(_wheel_root, "modulate", Color.WHITE, PAGE_ANIM_SECONDS)

	if _prev_btn.visible and _prev_btn.modulate.a < 0.99:
		_page_tween.tween_property(_prev_btn, "modulate:a", 1.0, PAGE_ANIM_SECONDS)
	if _next_btn.visible and _next_btn.modulate.a < 0.99:
		_page_tween.tween_property(_next_btn, "modulate:a", 1.0, PAGE_ANIM_SECONDS)

	_page_tween.chain().tween_callback(_ghost_wheel.hide)


func _kill_tweens() -> void:
	if _open_tween != null:
		_open_tween.kill()
	if _page_tween != null:
		_page_tween.kill()
	if _tabs_tween != null:
		_tabs_tween.kill()


class _CategoryTab extends BaseButton:
	var header_index: int = 0
	var selected: bool = false
	var icon_texture: Texture2D
	var accent_color: Color = Color.WHITE
	var _label_text: String = ""
	var _font: Font = HdUiFonts.LATIN_FONT

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_force_pass_scroll_events = false
		focus_mode = Control.FOCUS_NONE
		mouse_entered.connect(func() -> void:
			GM.audio_stop_sound(A.snd_panel_right_move)
			GM.audio_play_sound(A.snd_panel_right_move, 0.0, false)
			queue_redraw()
		)
		mouse_exited.connect(queue_redraw)
		resized.connect(queue_redraw)

	func set_selected(value: bool) -> void:
		if selected != value:
			selected = value
			queue_redraw()

	func set_label(text: String, font: Font) -> void:
		_label_text = text
		_font = font
		queue_redraw()

	func _draw() -> void:
		var h: float = maxf(12.0, size.y - 6.0)
		var shadow_offset: float = 5.0 * (h / 62.0)
		var radius: float = h * 0.5
		var body_rect: Rect2 = Rect2(0.0, 0.0, size.x, h)
		var shadow_rect: Rect2 = Rect2(0.0, shadow_offset, size.x, h)
		var shadow_col: Color = Color(0.0, 0.0, 0.0, 0.22)
		_draw_pill(shadow_rect, radius, shadow_col)
		var fill: Color = accent_color.lightened(0.08) if is_hovered() else accent_color
		_draw_pill(body_rect, radius, fill)

		if icon_texture != null:
			var icon_rect: Rect2 = Rect2(Vector2.ZERO, Vector2(h, h))
			draw_texture_rect(icon_texture, icon_rect, false)
		if selected and not _label_text.is_empty() and size.x > h * 1.8:
			var font_size: int = maxi(13, int(round(h * 0.37)))
			var text_x: float = h * 0.85
			var text_w: float = maxf(20.0, size.x - text_x - h * 0.35)
			var mid_y: float = (h + _font.get_ascent(font_size) - _font.get_descent(font_size)) * 0.5
			draw_string(_font, Vector2(text_x, mid_y), _label_text, HORIZONTAL_ALIGNMENT_CENTER, text_w, font_size, MAROON_DARK)

	func _draw_pill(rect: Rect2, radius: float, color: Color) -> void:
		if rect.size.x <= rect.size.y + 1.0:
			draw_circle(rect.get_center(), radius, color)
			return
		draw_circle(Vector2(rect.position.x + radius, rect.get_center().y), radius, color)
		draw_circle(Vector2(rect.end.x - radius, rect.get_center().y), radius, color)
		draw_rect(Rect2(rect.position.x + radius, rect.position.y, rect.size.x - radius * 2.0, rect.size.y), color)


class _PageDots extends Control:
	var _active_index: int = 0
	var _total_count: int = 1
	var _accent_color: Color = Color.WHITE

	func update_state(active_idx: int, total: int, accent: Color) -> void:
		if _active_index == active_idx and _total_count == total and _accent_color == accent:
			return
		_active_index = active_idx
		_total_count = maxi(1, total)
		_accent_color = accent
		queue_redraw()

	func _draw() -> void:
		if _total_count <= 1:
			return
		var r_active: float = maxf(3.5, size.y * 0.34)
		var r_idle: float = maxf(2.5, size.y * 0.24)
		var gap: float = r_active * 3.4
		var start_x: float = size.x * 0.5 - float(_total_count - 1) * gap * 0.5
		var cy: float = size.y * 0.5
		for i: int in _total_count:
			var is_curr: bool = i == _active_index
			var col: Color = _accent_color if is_curr else Color(0.28, 0.32, 0.38, 0.55)
			draw_circle(Vector2(start_x + float(i) * gap, cy), r_active if is_curr else r_idle, col)


class _AdjacentWheelButton extends BaseButton:
	var is_next: bool = true
	var ring_shader: Shader
	var ring_texture: Texture2D
	var arrow_texture: Texture2D
	var _ring_rect: TextureRect
	var _ring_mat: ShaderMaterial
	var _arrow_rect: TextureRect

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_force_pass_scroll_events = false
		focus_mode = Control.FOCUS_NONE

		_ring_mat = ShaderMaterial.new()
		_ring_mat.shader = ring_shader
		_ring_rect = TextureRect.new()
		_ring_rect.texture = ring_texture
		_ring_rect.material = _ring_mat
		_ring_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_ring_rect.stretch_mode = TextureRect.STRETCH_SCALE
		_ring_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_ring_rect.modulate = Color(0.76, 0.78, 0.82, 0.90)
		_ring_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_ring_rect)

		_arrow_rect = TextureRect.new()
		_arrow_rect.texture = arrow_texture
		_arrow_rect.flip_h = not is_next
		_arrow_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_arrow_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_arrow_rect.anchor_left = 0.28
		_arrow_rect.anchor_top = 0.28
		_arrow_rect.anchor_right = 0.72
		_arrow_rect.anchor_bottom = 0.72
		_arrow_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_arrow_rect)

		mouse_entered.connect(func() -> void:
			_ring_rect.modulate = Color(0.92, 0.94, 0.97, 0.96)
			GM.audio_play_sound(A.snd_pass_carditems, 0.0, false)
		)
		mouse_exited.connect(func() -> void:
			_ring_rect.modulate = Color(0.76, 0.78, 0.82, 0.90)
		)

	func set_category_colors(ring_col: Color, dash_col: Color) -> void:
		_ring_mat.set_shader_parameter("ring_color", ring_col)
		_ring_mat.set_shader_parameter("dash_color", dash_col)
		_ring_mat.set_shader_parameter("center_color", Color(0.88, 0.89, 0.92, 1.0))


class _PixelSpriteIcon extends Control:
	var _sprite_id: int = -1
	var _frame_idx: int = 0
	var _is_custom: bool = false
	var _is_disabled: bool = false

	func set_sprite(sprite_id: int, frame_idx: int, is_custom: bool, is_disabled: bool) -> void:
		if (
			_sprite_id == sprite_id
			and _frame_idx == frame_idx
			and _is_custom == is_custom
			and _is_disabled == is_disabled
		):
			return
		_sprite_id = sprite_id
		_frame_idx = frame_idx
		_is_custom = is_custom
		_is_disabled = is_disabled
		queue_redraw()

	func _draw() -> void:
		if _sprite_id < 0 or not GM.sprite_exists(_sprite_id):
			return
		var sprite: GMSprite = GM.sprites[_sprite_id]
		if sprite == null:
			return
		var tex: Texture2D = sprite.texture()
		if tex == null or sprite.width <= 0 or sprite.height <= 0:
			return
		var frame: int = clampi(_frame_idx, 0, maxi(0, sprite.frames - 1))
		var src_rect: Rect2
		var avail: Vector2
		var fit: float
		var dst_size: Vector2
		var center: Vector2 = size * 0.5
		if not _is_custom and sprite.width == 22 and sprite.height == 34:
			src_rect = Rect2(float(frame * 22), 6.0, 22.0, 22.0)
			avail = size * 0.80
			fit = minf(avail.x / 22.0, avail.y / 22.0)
			dst_size = Vector2(22.0, 22.0) * fit
		else:
			src_rect = Rect2(float(frame * sprite.width), 0.0, float(sprite.width), float(sprite.height))
			avail = size * 0.78
			fit = minf(avail.x / float(sprite.width), avail.y / float(sprite.height))
			dst_size = Vector2(float(sprite.width), float(sprite.height)) * fit
		var tint: Color = Color(0.55, 0.55, 0.55, 0.45) if _is_disabled else Color.WHITE
		draw_texture_rect_region(tex, Rect2(center - dst_size * 0.5, dst_size), src_rect, tint)


class _WheelSlot extends Control:
	var slot_value: int = 0
	var frame_texture: Texture2D
	var _frame_rect: TextureRect
	var _icon_layer: _PixelSpriteIcon
	var _hovered: bool = false
	var _disabled: bool = false

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_frame_rect = TextureRect.new()
		_frame_rect.name = "SlotFrame"
		_frame_rect.texture = frame_texture
		_frame_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_frame_rect.stretch_mode = TextureRect.STRETCH_SCALE
		_frame_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_frame_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_frame_rect)

		_icon_layer = _PixelSpriteIcon.new()
		_icon_layer.name = "IconLayer"
		_icon_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_icon_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_icon_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_icon_layer)

	func sync_from_card(card: GMObject, hovered: bool) -> void:
		var is_custom: bool = not card.custom_entity_id.is_empty()
		var spr_id: int = int(card.custom_sprite) if is_custom else int(card.sprite_index)
		var frame_idx: int = 0 if is_custom else int(card.image_index)
		sync_raw(spr_id, frame_idx, is_custom, card.disabled != 0.0, hovered)

	func sync_raw(spr_id: int, frame_idx: int, is_custom: bool, is_disabled: bool, hovered: bool) -> void:
		_disabled = is_disabled
		_hovered = hovered
		_icon_layer.set_sprite(spr_id, frame_idx, is_custom, _disabled)
		_frame_rect.modulate = Color(0.75, 0.75, 0.75, 0.60) if _disabled else Color.WHITE
		_update_scale()

	func set_hovered(hovered: bool) -> void:
		if _hovered != hovered:
			_hovered = hovered
			_update_scale()

	func _update_scale() -> void:
		pivot_offset = size * 0.5
		scale = Vector2(1.08, 1.08) if (_hovered and not _disabled) else Vector2.ONE
