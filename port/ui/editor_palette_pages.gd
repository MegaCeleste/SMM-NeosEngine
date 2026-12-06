class_name EditorPalettePages
extends RefCounted
## Extends the existing wheel with pages for registered entities that use a shared marker.

const Circle = preload("res://objects/editor/obj_panel_circle.gd")
const WheelCard = preload("res://objects/editor/obj_card_circle.gd")
const WheelPanel = preload("res://objects/ui/obj_panel_expand.gd")
const Header = preload("res://objects/editor/obj_header.gd")

const LEGACY_PAGE_COUNTS: Array[int] = [2, 1, 6, 5]
const SLOT_OFFSETS: Array[Vector2] = [
	Vector2(-11, -67), Vector2(25, -53), Vector2(39, -17), Vector2(25, 17),
	Vector2(-11, 31), Vector2(-47, 17), Vector2(-61, -17), Vector2(-47, -53),
]
const SLOT_MASKS: Array[int] = [
	A.spr_circle_mask_1, A.spr_circle_mask_2, A.spr_circle_mask_3, A.spr_circle_mask_4,
	A.spr_circle_mask_5, A.spr_circle_mask_6, A.spr_circle_mask_7, A.spr_circle_mask_8,
]
const HEADER_CATEGORIES: Array[Array] = [
	[EntityDef.Category.TERRAIN, EntityDef.Category.BLOCKS],
	[EntityDef.Category.ITEMS],
	[EntityDef.Category.ENEMIES, EntityDef.Category.BOSSES],
	[EntityDef.Category.GIMMICKS, EntityDef.Category.DECORATIONS, EntityDef.Category.AUDIO],
]
const ICON_SIZE: float = 20.0
const ICON_CENTER: Vector2 = Vector2(11, 17)


class Page:
	var header: int
	var legacy_event: int = -1
	var entities: Array[EntityDef] = []

	func _init(category_header: int) -> void:
		header = category_header


static var _cached_pages: Array[Page] = []
static var _definition_count: int = -1


static func total_pages() -> int:
	return _pages().size()


static func header_start_page(header_index: int) -> int:
	var pages: Array[Page] = _pages()
	for index: int in pages.size():
		if pages[index].header == header_index:
			return index + 1
	return 1


static func header_for_page(page_1based: int) -> int:
	var pages: Array[Page] = _pages()
	return pages[clampi(page_1based, 1, pages.size()) - 1].header


static func pages_in_header(header_index: int) -> Array[int]:
	var result: Array[int] = []
	var pages: Array[Page] = _pages()
	for index: int in pages.size():
		if pages[index].header == header_index:
			result.append(index + 1)
	return result


static func header_page_position(page_1based: int) -> Vector2i:
	var pages: Array[Page] = _pages()
	if pages.is_empty():
		return Vector2i(0, 1)
	var clamped: int = clampi(page_1based, 1, pages.size())
	var header: int = pages[clamped - 1].header
	var group: Array[int] = pages_in_header(header)
	var local_idx: int = maxi(0, group.find(clamped))
	return Vector2i(local_idx, maxi(1, group.size()))


static func populate_circle(circle: GMObject, page_1based: int) -> void:
	var wheel: Circle = circle as Circle
	var pages: Array[Page] = _pages()
	var page_index: int = clampi(page_1based, 1, pages.size()) - 1
	var page: Page = pages[page_index]
	if page.legacy_event >= 0:
		# The original page builders own their cards, layout, and style variants.
		wheel.event_user(page.legacy_event)
	else:
		_populate_registered(wheel, page)
	# Legacy page builders write legacy indices. Keep the visible state in wheel order.
	var panel: WheelPanel = GM.instance_find(A.obj_panel_expand, 0) as WheelPanel
	panel.value = float(page_index + 1)
	panel.header = float(page.header)
	var header: Header = GM.instance_find(A.obj_header, 0) as Header
	header.page = float(page_index)
	wheel.ready_v = 1.0


static func show_page(page_1based: int) -> void:
	for instance: GMObject in GM.with_list(A.obj_panel_circle):
		instance.instance_destroy()
	var view: int = GM.view_get_camera(0)
	var circle: GMObject = GM.instance_create(
		GM.camera_get_view_x(view) + 192.0, GM.camera_get_view_y(view) + 125.0, A.obj_panel_circle
	)
	populate_circle(circle, page_1based)
	for header: GMObject in GM.with_list(A.obj_header):
		header.alarm[0] = 1.0
	for button: GMObject in GM.with_list(A.obj_btn_header_parent):
		button.alarm[0] = 1.0


static func preview_sprite(definition: EntityDef) -> int:
	if definition != null and GM.sprite_exists(definition.editor_sprite):
		return definition.editor_sprite
	return A.spr_cursor_square


static func draw_card_icon(sprite: int, x: float, y: float) -> void:
	var size: Vector2 = Vector2(GM.sprite_get_width(sprite), GM.sprite_get_height(sprite))
	var scale_factor: float = minf(1.0, ICON_SIZE / maxf(size.x, size.y))
	var origin: Vector2 = Vector2(GM.sprite_get_xoffset(sprite), GM.sprite_get_yoffset(sprite))
	var position: Vector2 = Vector2(x, y) + ICON_CENTER + (origin - size * 0.5) * scale_factor
	GM.draw_sprite_ext(sprite, 0.0, position.x, position.y, scale_factor, scale_factor, 0.0, GM.c_white, 1.0)


static func _pages() -> Array[Page]:
	var count: int = EntityRegistry.definition_count()
	if count == _definition_count:
		return _cached_pages
	var pages: Array[Page] = []
	var legacy_event: int = 0
	for header: int in LEGACY_PAGE_COUNTS.size():
		for legacy_page: int in LEGACY_PAGE_COUNTS[header]:
			var page: Page = Page.new(header)
			page.legacy_event = legacy_event
			pages.append(page)
			legacy_event += 1
		var custom_page: Page = null
		for category: EntityDef.Category in HEADER_CATEGORIES[header]:
			for definition: EntityDef in EntityRegistry.by_category(category):
				if not definition.legacy_editor_object.is_empty():
					continue
				if custom_page == null or custom_page.entities.size() == SLOT_OFFSETS.size():
					custom_page = Page.new(header)
					pages.append(custom_page)
				custom_page.entities.append(definition)
	_cached_pages = pages
	_definition_count = count
	return _cached_pages


static func _populate_registered(wheel: Circle, page: Page) -> void:
	wheel.type = float(page.header)
	wheel.sprite_index = A.spr_panel_circle
	wheel.image_index = float(page.header)
	wheel.custom_preview_sprite = preview_sprite(page.entities[0])
	for slot: int in page.entities.size():
		var definition: EntityDef = page.entities[slot]
		var position: Vector2 = Vector2(wheel.x, wheel.y) + SLOT_OFFSETS[slot]
		var card: WheelCard = GM.instance_create(position.x, position.y, A.obj_card_circle) as WheelCard
		card.value = float(slot)
		card.mask_index = SLOT_MASKS[slot]
		card.obj = EntityRegistry.editor_marker_object_id()
		card.custom_entity_id = definition.id
		card.custom_sprite = preview_sprite(definition)
