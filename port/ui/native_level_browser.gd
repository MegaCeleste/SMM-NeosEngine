class_name NativeLevelBrowser
extends NativePanel
## SMM2-style Coursebot local level browser with animated head, stamp cards and detail view.

signal open_level(filename: String, editing: bool, directory: String)
signal clear_check_requested(filename: String)
signal settings_requested

const BG_TEX: Texture2D = preload("res://ui/assets/coursebot/background.svg")
const WINDOW_TEX: Texture2D = preload("res://ui/assets/coursebot/window.svg")
const WINDOW_BG_TEX: Texture2D = preload("res://ui/assets/coursebot/window_background.svg")
const MENU_TEX: Texture2D = preload("res://ui/assets/common/btn_menu.svg")
const CLOSE_TEX: Texture2D = preload("res://ui/assets/common/btn_close.svg")
const PLAY_TEX: Texture2D = preload("res://ui/assets/coursebot/play.svg")
const EDIT_TEX: Texture2D = preload("res://ui/assets/coursebot/edit.svg")
const UPLOAD_TEX: Texture2D = preload("res://ui/assets/course_world/icon_courses.svg")
const DELETE_TEX: Texture2D = preload("res://ui/assets/coursebot/delete.svg")
const USER_TEX: Texture2D = preload("res://ui/assets/coursebot/user.svg")
const TAG_TEX: Texture2D = preload("res://ui/assets/coursebot/tag.svg")
const CLEAR_TEX: Texture2D = preload("res://ui/assets/coursebot/clear_condition.svg")
const MAIN_MENU_SCENE: PackedScene = preload("res://ui/hd/screens/hd_main_menu.tscn")

const GRID_COLUMNS: int = 3
const MIN_DISPLAY_SLOTS: int = 9
const TAB_ACTIVE_BG: Color = Color("#3a557c")
const TAB_INACTIVE_BG: Color = Color("#c7cbdd")
const TAB_ACTIVE_FG: Color = Color.WHITE
const TAB_INACTIVE_FG: Color = Color("#3a4663")

var _files: ItemList
var _details: Label
var _play: HdCoursebotActionButton
var _edit: HdCoursebotActionButton
var _upload: HdCoursebotActionButton
var _delete: HdCoursebotActionButton
var _upload_modal: HdCoursebotUploadModal
var _confirmation: ConfirmationDialog

var _active_tab: String = "local"
var _names: Array[String] = []
var _metadata_cache: Dictionary[String, Dictionary] = {}
var _selected_index: int = -1
var _selected_file: String = ""
var _pending_delete: String = ""
var _selection: LevelCodecV1.Result
var _delete_error: String = ""

var _root_empty_style: StyleBoxEmpty
var _viewport_root: Control
var _stage: Control
var _cave_matte: ColorRect
var _bg_rect: TextureRect
var _head: HdCoursebotHead
var _menu_button: HdSvgButton
var _window_frame: HdNinePatch
var _window_bg: TextureRect
var _tab_local_btn: Button
var _tab_downloaded_btn: Button
var _tab_local_style: StyleBoxFlat
var _tab_downloaded_style: StyleBoxFlat
var _grid_view: Control
var _scroll: ScrollContainer
var _grid_margin: MarginContainer
var _card_grid: GridContainer
var _cards: Array[HdCoursebotCard] = []
var _empty_label: Label
var _detail_view: PanelContainer
var _detail_bg_style: StyleBoxFlat
var _detail_header: PanelContainer
var _detail_header_style: StyleBoxFlat
var _detail_title: Label
var _detail_close: HdSvgButton
var _preview: HdCoursebotPreview
var _author_icon: TextureRect
var _author_label: Label
var _tag_icon: TextureRect
var _tag_label: Label
var _clear_icon: TextureRect
var _clear_label: Label
var _desc_panel: PanelContainer
var _desc_style: StyleBoxFlat
var _main_menu: HdMainMenu

var _last_canvas: Rect2


func _ready() -> void:
	super._ready()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_root_empty_style = StyleBoxEmpty.new()
	add_theme_stylebox_override("panel", _root_empty_style)
	body.hide()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_hidden_test_bridge()
	_build_coursebot_ui()
	_build_confirmation()
	resized.connect(_layout_ui)
	refresh()
	_refresh_locale()
	_layout_ui()


func _exit_tree() -> void:
	super._exit_tree()


func _process(_delta: float) -> void:
	var canvas: Rect2 = HdUiFonts.canvas_rect(self)
	if not canvas.is_equal_approx(_last_canvas):
		_layout_ui()


func is_full_viewport() -> bool:
	return true


func active_tab() -> String:
	return _active_tab


func _build_hidden_test_bridge() -> void:
	_files = ItemList.new()
	_files.name = "HiddenLevelList"
	_files.visible = false
	_files.focus_mode = Control.FOCUS_NONE
	_files.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_files.item_selected.connect(_select)
	_files.item_activated.connect(_play_selected)
	add_child(_files)


func _build_confirmation() -> void:
	_confirmation = ConfirmationDialog.new()
	localize_text(&"browser.delete_title", _confirmation.set_title)
	localize_text(&"browser.delete", _confirmation.set_ok_button_text)
	localize_text(&"common.cancel", _confirmation.set_cancel_button_text)
	_confirmation.confirmed.connect(_delete_level)
	add_child(_confirmation)


func _build_coursebot_ui() -> void:
	_viewport_root = Control.new()
	_viewport_root.name = "ViewportRoot"
	_viewport_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_viewport_root)

	_cave_matte = ColorRect.new()
	_cave_matte.color = Color("#1b1712")
	_cave_matte.mouse_filter = Control.MOUSE_FILTER_STOP
	_cave_matte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_viewport_root.add_child(_cave_matte)

	_stage = Control.new()
	_stage.name = "CoursebotStage"
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_viewport_root.add_child(_stage)

	_bg_rect = TextureRect.new()
	_bg_rect.texture = BG_TEX
	_bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_bg_rect)

	_window_bg = TextureRect.new()
	_window_bg.texture = WINDOW_BG_TEX
	_window_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_window_bg.stretch_mode = TextureRect.STRETCH_TILE
	_window_bg.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_window_bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_stage.add_child(_window_bg)

	_window_frame = HdNinePatch.new()
	_window_frame.name = "WindowFrame"
	_window_frame.texture = WINDOW_TEX
	var margin: int = int(round(WINDOW_TEX.get_size().x * 18.0 / 42.0))
	_window_frame.patch_margin_left = margin
	_window_frame.patch_margin_top = margin
	_window_frame.patch_margin_right = margin
	_window_frame.patch_margin_bottom = margin
	_window_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_window_frame)

	_head = HdCoursebotHead.new()
	_head.name = "CoursebotHead"
	_stage.add_child(_head)

	_menu_button = HdSvgButton.new()
	_menu_button.name = "MenuButton"
	_menu_button.texture_normal = MENU_TEX
	_menu_button.pressed.connect(_open_main_menu)
	_stage.add_child(_menu_button)

	_tab_local_style = StyleBoxFlat.new()
	_tab_downloaded_style = StyleBoxFlat.new()

	_tab_local_btn = _make_tab_button("LocalTab", _tab_local_style, TAB_ACTIVE_FG, _on_local_tab_pressed)
	_stage.add_child(_tab_local_btn)
	_tab_downloaded_btn = _make_tab_button("DownloadedTab", _tab_downloaded_style,
		TAB_INACTIVE_FG, _on_downloaded_tab_pressed)
	_stage.add_child(_tab_downloaded_btn)
	_apply_tab_styles()

	_build_grid_view()
	_build_detail_view()
	_upload_modal = HdCoursebotUploadModal.new()
	_upload_modal.clear_check_requested.connect(func(fname: String) -> void: clear_check_requested.emit(fname))
	_upload_modal.upload_completed.connect(_on_upload_completed)
	_stage.add_child(_upload_modal)


func _make_tab_button(tab_name: String, style: StyleBoxFlat, col: Color, callback: Callable) -> Button:
	var btn: Button = Button.new()
	btn.name = tab_name
	btn.focus_mode = Control.FOCUS_NONE
	for key: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		btn.add_theme_stylebox_override(key, style)
	for ckey: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		btn.add_theme_color_override(ckey, col)
	btn.pressed.connect(callback)
	return btn


func _build_grid_view() -> void:
	_grid_view = Control.new()
	_grid_view.name = "GridView"
	_grid_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_grid_view)

	_scroll = ScrollContainer.new()
	_scroll.name = "CardScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_grid_view.add_child(_scroll)

	_grid_margin = MarginContainer.new()
	_grid_margin.name = "CardGridMargin"
	_grid_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_grid_margin)

	_card_grid = GridContainer.new()
	_card_grid.name = "CardGrid"
	_card_grid.columns = GRID_COLUMNS
	_card_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid_margin.add_child(_card_grid)

	_empty_label = Label.new()
	_empty_label.name = "EmptyLabel"
	_empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_empty_label.add_theme_stylebox_override("normal", HdUiFonts.capsule_style(Color(0.08, 0.14, 0.24, 0.86), 12))
	_empty_label.add_theme_color_override("font_color", Color.WHITE)
	_empty_label.hide()
	_grid_view.add_child(_empty_label)


func _build_detail_view() -> void:
	_detail_view = PanelContainer.new()
	_detail_view.name = "DetailView"
	_detail_view.mouse_filter = Control.MOUSE_FILTER_STOP
	_detail_bg_style = StyleBoxFlat.new()
	_detail_bg_style.bg_color = Color("#e4e7f0")
	_detail_view.add_theme_stylebox_override("panel", _detail_bg_style)
	_detail_view.hide()
	_stage.add_child(_detail_view)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.name = "DetailLayout"
	vbox.add_theme_constant_override("separation", 0)
	_detail_view.add_child(vbox)

	_detail_header = PanelContainer.new()
	_detail_header_style = StyleBoxFlat.new()
	_detail_header_style.bg_color = Color("#71b288")
	_detail_header_style.content_margin_left = 18.0
	_detail_header_style.content_margin_right = 12.0
	_detail_header_style.content_margin_top = 6.0
	_detail_header_style.content_margin_bottom = 6.0
	_detail_header.add_theme_stylebox_override("panel", _detail_header_style)
	vbox.add_child(_detail_header)

	var header_row: HBoxContainer = HBoxContainer.new()
	_detail_header.add_child(header_row)

	_detail_title = Label.new()
	_detail_title.name = "DetailTitle"
	_detail_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_detail_title.add_theme_color_override("font_color", Color("#1e2b3a"))
	_detail_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	header_row.add_child(_detail_title)

	_detail_close = HdSvgButton.new()
	_detail_close.name = "DetailCloseButton"
	_detail_close.texture_normal = CLOSE_TEX
	_detail_close.pressed.connect(_close_detail)
	header_row.add_child(_detail_close)

	var content_margin: MarginContainer = MarginContainer.new()
	content_margin.name = "DetailContentMargin"
	content_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(content_margin)

	var content_col: VBoxContainer = VBoxContainer.new()
	content_col.name = "DetailContentCol"
	content_margin.add_child(content_col)

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.name = "DetailTopRow"
	content_col.add_child(top_row)

	_preview = HdCoursebotPreview.new()
	_preview.name = "DetailPreview"
	top_row.add_child(_preview)

	var right_col: VBoxContainer = VBoxContainer.new()
	right_col.name = "DetailRightCol"
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(right_col)

	var meta_box: VBoxContainer = VBoxContainer.new()
	meta_box.name = "DetailMetaBox"
	right_col.add_child(meta_box)

	var author_row: HBoxContainer = _make_meta_row(USER_TEX)
	_author_icon = author_row.get_child(0) as TextureRect
	_author_label = author_row.get_child(1) as Label
	meta_box.add_child(author_row)

	var tag_row: HBoxContainer = _make_meta_row(TAG_TEX)
	_tag_icon = tag_row.get_child(0) as TextureRect
	_tag_label = tag_row.get_child(1) as Label
	meta_box.add_child(tag_row)

	var clear_row: HBoxContainer = _make_meta_row(CLEAR_TEX)
	_clear_icon = clear_row.get_child(0) as TextureRect
	_clear_label = clear_row.get_child(1) as Label
	meta_box.add_child(clear_row)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.name = "DetailEditRow"
	right_col.add_child(btn_row)

	_edit = HdCoursebotActionButton.new()
	_edit.name = "EditButton"
	_edit.icon_texture = EDIT_TEX
	_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_edit.pressed.connect(func() -> void: _open(true))
	btn_row.add_child(_edit)

	_upload = HdCoursebotActionButton.new()
	_upload.name = "UploadButton"
	_upload.icon_texture = UPLOAD_TEX
	_upload.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_upload.pressed.connect(_open_upload_modal)
	btn_row.add_child(_upload)

	_delete = HdCoursebotActionButton.new()
	_delete.name = "DeleteButton"
	_delete.icon_texture = DELETE_TEX
	_delete.pressed.connect(_confirm_delete)
	btn_row.add_child(_delete)

	_desc_panel = PanelContainer.new()
	_desc_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_desc_style = StyleBoxFlat.new()
	_desc_style.bg_color = Color("#f2f4fa")
	_desc_style.border_color = Color("#c8cddb")
	_desc_style.set_border_width_all(1)
	_desc_style.set_corner_radius_all(8)
	_desc_panel.add_theme_stylebox_override("panel", _desc_style)
	content_col.add_child(_desc_panel)

	_details = Label.new()
	_details.name = "DetailDescription"
	_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_details.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_details.add_theme_color_override("font_color", Color("#3a4359"))
	_desc_panel.add_child(_details)

	_play = HdCoursebotActionButton.new()
	_play.name = "PlayButton"
	_play.icon_texture = PLAY_TEX
	_play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_play.pressed.connect(func() -> void: _open(false))
	content_col.add_child(_play)


func _make_meta_row(icon_tex: Texture2D) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	var icon: TextureRect = TextureRect.new()
	icon.texture = icon_tex
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	row.add_child(icon)
	var label: Label = Label.new()
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_color_override("font_color", Color("#394257"))
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(label)
	return row


func refresh() -> void:
	_files.clear()
	_metadata_cache.clear()
	_names = CourseWorldStore.list_downloaded() if _is_downloaded_tab() else LevelFiles.list(_directory())
	for filename: String in _names:
		_files.add_item(_file_label(filename))
		_metadata_cache[filename] = _read_card_summary(filename)
	_rebuild_cards()
	if _names.is_empty():
		_selected_index = -1
		_selected_file = ""
		_selection = null
		_delete_error = ""
		_close_detail(false)
		_update_actions(false)
		_update_details()
	else:
		var idx: int = clampi(_selected_index if _selected_index >= 0 else 0, 0, _names.size() - 1)
		_files.select(idx)
		_select(idx)
	_empty_label.text = _empty_text()
	_empty_label.visible = _names.is_empty()
	_empty_label.reset_size()
	_empty_label.position = (_grid_view.size - _empty_label.size) * 0.5


func _read_card_summary(filename: String) -> Dictionary:
	var result: LevelCodecV1.Result = LevelFiles.read(_directory(), filename, G.editor.drez)
	if not result.succeeded():
		return {
			"title": LevelFiles.title_of(filename),
			"tag_index": -1,
			"style": "SMW",
			"theme": "Ground",
			"has_clear": false,
			"read_only": _is_legacy(filename),
		}
	var meta: Dictionary = result.document.get("meta", {})
	var settings: Dictionary = result.document.get("settings", {})
	var title: String = str(meta.get("title", "")).strip_edges()
	if title.is_empty():
		title = LevelFiles.title_of(filename)
	return {
		"title": title,
		"tag_index": HdCoursebotStamps.primary_tag(meta),
		"style": HdCoursebotStamps.style_label(settings),
		"theme": HdCoursebotStamps.theme_label(settings),
		"has_clear": settings.get("clear_condition") is Dictionary,
		"read_only": _is_legacy(filename),
	}


func _rebuild_cards() -> void:
	for card: HdCoursebotCard in _cards:
		_card_grid.remove_child(card)
		card.queue_free()
	_cards.clear()

	var readonly_tag: String = ".swe · %s" % Locale.tr_key(&"browser.read_only")
	for index: int in _names.size():
		var filename: String = _names[index]
		var info: Dictionary = _metadata_cache.get(filename, {})
		var card: HdCoursebotCard = HdCoursebotCard.new()
		card.name = "CourseCard_%d" % index
		card.course_title = str(info.get("title", LevelFiles.title_of(filename)))
		card.tag_index = int(info.get("tag_index", -1))
		card.style_badge = str(info.get("style", "SMW"))
		card.theme_badge = str(info.get("theme", "Ground"))
		card.has_clear_condition = bool(info.get("has_clear", false))
		card.read_only_badge = readonly_tag if bool(info.get("read_only", false)) else ""
		card.pressed.connect(_on_card_pressed.bind(index))
		_card_grid.add_child(card)
		_cards.append(card)

	var total_slots: int = maxi(MIN_DISPLAY_SLOTS, int(ceil(float(_names.size()) / float(GRID_COLUMNS))) * GRID_COLUMNS)
	for slot_idx: int in range(_names.size(), total_slots):
		var empty_card: HdCoursebotCard = HdCoursebotCard.new()
		empty_card.name = "EmptySlot_%d" % slot_idx
		empty_card.is_empty_slot = true
		_card_grid.add_child(empty_card)
		_cards.append(empty_card)

	_apply_card_sizes()


func _on_card_pressed(index: int) -> void:
	_files.select(index)
	_select(index)
	_open_detail()


func _select(index: int) -> void:
	if index < 0 or index >= _names.size():
		return
	_selected_index = index
	_selected_file = _names[index]
	_selection = LevelFiles.read(_directory(), _selected_file, G.editor.drez)
	_delete_error = ""
	for i: int in _names.size():
		if i < _cards.size():
			_cards[i].is_selected = (i == index)
	_update_actions(_selection.succeeded())
	_update_details()


func _open_detail() -> void:
	if _selected_file.is_empty():
		return
	_detail_view.show()
	_head.set_cover_closed(true, true)
	_head.play_confirm_reaction()


func _close_detail(animate_head: bool = true) -> void:
	_detail_view.hide()
	_head.set_cover_closed(false, animate_head)


func _update_details() -> void:
	if not _delete_error.is_empty():
		_details.text = Locale.tr_key(&"browser.delete_error") % _delete_error
		return
	if _selection == null:
		_details.text = _empty_text()
		_detail_title.text = ""
		_author_label.text = ""
		_tag_label.text = "---"
		_clear_label.text = ""
		return
	if not _selection.succeeded():
		_details.text = Locale.tr_key(&"browser.read_error") % _selection.error
		return

	var meta: Dictionary = _selection.document.get("meta", {})
	var settings: Dictionary = _selection.document.get("settings", {})
	var title: String = str(meta.get("title", LevelFiles.title_of(_selected_file)))
	var readonly_suffix: String = ("  [.swe · %s]" % Locale.tr_key(&"browser.read_only")) \
		if _is_legacy(_selected_file) else ""
	_detail_title.text = "● %s%s" % [title, readonly_suffix]

	var author: String = str(meta.get("author", "")).strip_edges()
	if author.is_empty():
		author = Locale.tr_key(&"browser.unknown_author")
	_author_label.text = author

	var tags: Array[int] = HdCoursebotStamps.tag_indices(meta)
	_tag_label.text = "%s / %s" % [HdCoursebotStamps.tag_label(tags[0]), HdCoursebotStamps.tag_label(tags[1])]
	_clear_label.text = HdCoursebotStamps.clear_condition_text(settings)

	var desc: String = str(meta.get("description", "")).strip_edges()
	if desc.is_empty():
		desc = str(Locale.by_legacy_id(190))
	_details.text = desc

	_preview.tag_index = HdCoursebotStamps.primary_tag(meta)
	_preview.style_text = HdCoursebotStamps.style_label(settings)
	_preview.theme_text = HdCoursebotStamps.theme_label(settings)
	_preview.date_text = str(meta.get("date", ""))
	_preview.time_text = str(meta.get("time", ""))
	_preview.has_clear_condition = settings.get("clear_condition") is Dictionary
	_preview.read_only_text = (".swe · %s" % Locale.tr_key(&"browser.read_only")) if _is_legacy(_selected_file) else ""


func _file_label(filename: String) -> String:
	var format: String = LevelCodecV1.EXTENSION
	if _is_legacy(filename):
		format = ".swe · %s" % Locale.tr_key(&"browser.read_only")
	elif filename.to_lower().ends_with(LevelCodecV1.LEGACY_JSON_EXTENSION):
		format = LevelCodecV1.LEGACY_JSON_EXTENSION
	return "%s [%s]" % [LevelFiles.title_of(filename), format]


func _refresh_locale() -> void:
	super._refresh_locale()
	var font: Font = HdUiFonts.for_locale()
	var selected: int = _selected_index
	for index: int in _names.size():
		_files.set_item_text(index, _file_label(_names[index]))
	if selected >= 0 and selected < _names.size():
		_files.select(selected)

	_head.set_prompt(str(Locale.by_legacy_id(157)))
	_tab_local_btn.text = Locale.tr_key(&"browser.tab_local")
	_tab_downloaded_btn.text = Locale.tr_key(&"browser.tab_downloaded")
	_empty_label.text = _empty_text()
	_play.text = Locale.tr_key(&"browser.play")
	_upload.text = Locale.tr_key(&"browser.upload")
	_delete.text = Locale.tr_key(&"browser.delete")

	var readonly_tag: String = ".swe · %s" % Locale.tr_key(&"browser.read_only")
	for index: int in _names.size():
		if index < _cards.size():
			_cards[index].read_only_badge = readonly_tag if _is_legacy(_names[index]) else ""
			_cards[index].queue_redraw()

	_tab_local_btn.add_theme_font_override("font", font)
	_tab_downloaded_btn.add_theme_font_override("font", font)
	_empty_label.add_theme_font_override("font", font)
	_detail_title.add_theme_font_override("font", font)
	_author_label.add_theme_font_override("font", font)
	_tag_label.add_theme_font_override("font", font)
	_clear_label.add_theme_font_override("font", font)
	_details.add_theme_font_override("font", font)

	_update_actions(_selection != null and _selection.succeeded())
	_update_details()
	_preview.queue_redraw()
	if not _pending_delete.is_empty():
		_update_delete_prompt()
	if _upload_modal != null:
		_upload_modal.refresh_localization()
	_layout_ui()


func _update_actions(playable: bool) -> void:
	var in_downloaded: bool = _is_downloaded_tab()
	var is_local_legacy: bool = not in_downloaded and _is_legacy(_selected_file)
	_play.disabled = not playable
	_edit.disabled = not playable or in_downloaded
	_edit.text = Locale.tr_key(&"browser.import" if is_local_legacy else &"browser.edit")
	_upload.disabled = not playable or in_downloaded or is_local_legacy
	_delete.disabled = _selected_file.is_empty() or is_local_legacy


func open_upload_for_file(filename: String) -> void:
	if _active_tab != "local":
		_active_tab = "local"
		_apply_tab_styles()
	refresh()
	var idx: int = _names.find(filename)
	if idx < 0:
		return
	_files.select(idx)
	_select(idx)
	_open_detail()
	_open_upload_modal()


func _open_upload_modal() -> void:
	if _upload.disabled or _selection == null or not _selection.succeeded() or _upload_modal == null:
		return
	GM.audio_play_sound(A.snd_panel_open, 0.0, false)
	_upload_modal.open_for_course(_directory(), _selected_file, _selection.document)
	if _last_canvas.has_area():
		_upload_modal.relayout(_last_canvas, HdUiFonts.ui_scale(_last_canvas))


func _on_upload_completed(filename: String, _course_id: String) -> void:
	if filename == _selected_file and _selected_index >= 0:
		_metadata_cache[filename] = _read_card_summary(filename)
		_select(_selected_index)


func _open(editing: bool) -> void:
	if editing and _is_downloaded_tab():
		return
	if not _play.disabled:
		var target_dir: String = CourseWorldStore.downloaded_dir() if _is_downloaded_tab() else ""
		open_level.emit(_selected_file, editing, target_dir)


func _play_selected(index: int) -> void:
	_select(index)
	_open(false)


func _confirm_delete() -> void:
	_pending_delete = _selected_file
	_update_delete_prompt()
	_confirmation.popup_centered()


func _update_delete_prompt() -> void:
	var info: Dictionary = _metadata_cache.get(_pending_delete, {})
	var title: String = str(info.get("title", "")).strip_edges()
	if title.is_empty():
		title = LevelFiles.title_of(_pending_delete)
	_confirmation.dialog_text = Locale.tr_key(&"browser.delete_prompt") % title


func _delete_level() -> void:
	var filename: String = _pending_delete
	_pending_delete = ""
	if filename.is_empty() or (not _is_downloaded_tab() and _is_legacy(filename)):
		return
	var failure: Error = (
		CourseWorldStore.remove_downloaded(filename)
		if _is_downloaded_tab()
		else LevelFiles.remove(_directory(), filename)
	)
	refresh()
	if failure != OK:
		_delete_error = error_string(failure)
		_update_details()


func _is_downloaded_tab() -> bool:
	return _active_tab == "downloaded"


func _empty_text() -> String:
	return Locale.tr_key(&"course_world.empty_downloaded" if _is_downloaded_tab() else &"browser.empty")


func _set_tab_button_colors(btn: Button, color: Color) -> void:
	for ckey: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		btn.add_theme_color_override(ckey, color)


func _apply_tab_styles() -> void:
	var in_downloaded: bool = _is_downloaded_tab()
	_tab_local_style.bg_color = TAB_INACTIVE_BG if in_downloaded else TAB_ACTIVE_BG
	_tab_downloaded_style.bg_color = TAB_ACTIVE_BG if in_downloaded else TAB_INACTIVE_BG
	_set_tab_button_colors(_tab_local_btn, TAB_INACTIVE_FG if in_downloaded else TAB_ACTIVE_FG)
	_set_tab_button_colors(_tab_downloaded_btn, TAB_ACTIVE_FG if in_downloaded else TAB_INACTIVE_FG)


func _switch_tab(tab_name: String) -> void:
	GM.audio_play_sound(A.snd_select_tile, 0.0, false)
	if _active_tab == tab_name:
		if _detail_view.visible:
			_close_detail()
		return
	_active_tab = tab_name
	_selected_index = -1
	_close_detail()
	_apply_tab_styles()
	refresh()
	_layout_ui()


func _on_local_tab_pressed() -> void:
	_switch_tab("local")


func _on_downloaded_tab_pressed() -> void:
	_switch_tab("downloaded")


func _open_main_menu() -> void:
	if _main_menu != null:
		return
	_main_menu = MAIN_MENU_SCENE.instantiate() as HdMainMenu
	_main_menu.closed.connect(_close_main_menu)
	add_child(_main_menu)


func _close_main_menu() -> void:
	if _main_menu == null:
		return
	_main_menu.queue_free()
	_main_menu = null


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		accept_event()
		if _upload_modal != null and _upload_modal.visible:
			_upload_modal.hide()
		elif _main_menu != null:
			_close_main_menu()
		elif _detail_view.visible:
			_close_detail()
		else:
			dismissed.emit()


func _layout_ui() -> void:
	if _stage == null:
		return
	var canvas: Rect2 = HdUiFonts.canvas_rect(self)
	if not canvas.has_area():
		return
	_last_canvas = canvas
	var s: float = HdUiFonts.ui_scale(canvas)

	_stage.position = canvas.position
	_stage.size = canvas.size
	_bg_rect.position = Vector2.ZERO
	_bg_rect.size = canvas.size

	_head.apply_scale(s)
	_head.position = Vector2((canvas.size.x - _head.size.x) * 0.5, 2.0 * s)

	var menu_size: Vector2 = Vector2(54.0, 60.0) * s
	_menu_button.size = menu_size
	_menu_button.position = Vector2(canvas.size.x - menu_size.x - 16.0 * s, 12.0 * s)

	var win_w: float = 976.0 * s
	var win_h: float = 556.0 * s
	var win_pos: Vector2 = Vector2((canvas.size.x - win_w) * 0.5, 72.0 * s)
	var border: float = 18.0 * s

	var tex_scale: float = WINDOW_TEX.get_size().x / 42.0
	var frame_ratio: float = s / maxf(0.1, tex_scale)
	_window_frame.position = win_pos
	_window_frame.scale = Vector2.ONE * frame_ratio
	_window_frame.size = Vector2(win_w, win_h) / frame_ratio

	var inner_pos: Vector2 = win_pos + Vector2(border, border)
	var inner_size: Vector2 = Vector2(win_w - border * 2.0, win_h - border * 2.0)
	_window_bg.position = inner_pos
	_window_bg.size = inner_size

	var tab_h: float = 50.0 * s
	var tab_w: float = inner_size.x * 0.5
	var tab_font: int = maxi(12, int(round(20.0 * s)))
	_tab_local_btn.position = inner_pos
	_tab_local_btn.size = Vector2(tab_w, tab_h)
	_tab_local_btn.add_theme_font_size_override("font_size", tab_font)
	_tab_downloaded_btn.position = Vector2(inner_pos.x + tab_w, inner_pos.y)
	_tab_downloaded_btn.size = Vector2(tab_w, tab_h)
	_tab_downloaded_btn.add_theme_font_size_override("font_size", tab_font)

	var content_pos: Vector2 = Vector2(inner_pos.x, inner_pos.y + tab_h)
	var content_size: Vector2 = Vector2(inner_size.x, inner_size.y - tab_h)
	var grid_pad_x: float = 16.0 * s
	var grid_pad_y: float = 12.0 * s
	_grid_view.position = content_pos + Vector2(grid_pad_x, grid_pad_y)
	_grid_view.size = content_size - Vector2(grid_pad_x * 2.0, grid_pad_y * 2.0)
	var scroll_pad: int = int(round(8.0 * s))
	for side: String in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		_grid_margin.add_theme_constant_override(side, scroll_pad)
	_card_grid.add_theme_constant_override("h_separation", int(round(16.0 * s)))
	_card_grid.add_theme_constant_override("v_separation", int(round(14.0 * s)))
	_apply_card_sizes()

	_empty_label.add_theme_font_size_override("font_size", maxi(13, int(round(20.0 * s))))
	_empty_label.reset_size()
	_empty_label.position = (_grid_view.size - _empty_label.size) * 0.5

	_detail_view.position = content_pos
	_detail_view.size = content_size
	_layout_detail(s, content_size)
	if _upload_modal != null:
		_upload_modal.relayout(canvas, s)


func _layout_detail(s: float, content_size: Vector2) -> void:
	_detail_header_style.content_margin_left = 18.0 * s
	_detail_header_style.content_margin_right = 12.0 * s
	_detail_header_style.content_margin_top = 6.0 * s
	_detail_header_style.content_margin_bottom = 6.0 * s
	_detail_title.add_theme_font_size_override("font_size", maxi(13, int(round(20.0 * s))))
	_detail_close.custom_minimum_size = Vector2(36.0, 36.0) * s

	var margin_node: MarginContainer = _detail_view.get_node("DetailLayout/DetailContentMargin") as MarginContainer
	margin_node.add_theme_constant_override("margin_left", int(round(22.0 * s)))
	margin_node.add_theme_constant_override("margin_right", int(round(22.0 * s)))
	margin_node.add_theme_constant_override("margin_top", int(round(16.0 * s)))
	margin_node.add_theme_constant_override("margin_bottom", int(round(18.0 * s)))

	var content_col: VBoxContainer = margin_node.get_node("DetailContentCol") as VBoxContainer
	content_col.add_theme_constant_override("separation", int(round(12.0 * s)))

	var top_row: HBoxContainer = content_col.get_node("DetailTopRow") as HBoxContainer
	top_row.add_theme_constant_override("separation", int(round(20.0 * s)))

	var preview_w: float = minf(384.0 * s, content_size.x * 0.43)
	var preview_h: float = preview_w * (9.0 / 16.0)
	_preview.ui_scale = s
	_preview.custom_minimum_size = Vector2(preview_w, preview_h)

	var right_col: VBoxContainer = top_row.get_node("DetailRightCol") as VBoxContainer
	right_col.add_theme_constant_override("separation", int(round(10.0 * s)))
	var meta_box: VBoxContainer = right_col.get_node("DetailMetaBox") as VBoxContainer
	meta_box.add_theme_constant_override("separation", int(round(6.0 * s)))

	var icon_sz: Vector2 = Vector2(22.0, 22.0) * s
	var meta_font: int = maxi(12, int(round(16.0 * s)))
	for icon: TextureRect in [_author_icon, _tag_icon, _clear_icon]:
		icon.custom_minimum_size = icon_sz
	for label: Label in [_author_label, _tag_label, _clear_label]:
		label.add_theme_font_size_override("font_size", meta_font)

	var edit_row: HBoxContainer = right_col.get_node("DetailEditRow") as HBoxContainer
	edit_row.add_theme_constant_override("separation", int(round(10.0 * s)))
	_edit.ui_scale = s
	_edit.custom_minimum_size = Vector2(130.0 * s, 48.0 * s)
	_upload.ui_scale = s
	_upload.custom_minimum_size = Vector2(130.0 * s, 48.0 * s)
	_delete.ui_scale = s
	_delete.custom_minimum_size = Vector2(106.0 * s, 48.0 * s)

	_desc_style.set_corner_radius_all(int(round(8.0 * s)))
	_desc_style.content_margin_left = 14.0 * s
	_desc_style.content_margin_right = 14.0 * s
	_desc_style.content_margin_top = 10.0 * s
	_desc_style.content_margin_bottom = 10.0 * s
	_details.add_theme_font_size_override("font_size", maxi(12, int(round(16.0 * s))))

	_play.ui_scale = s
	_play.custom_minimum_size = Vector2(240.0 * s, 52.0 * s)


func _apply_card_sizes() -> void:
	if _cards.is_empty():
		return
	var canvas: Rect2 = _last_canvas if _last_canvas.has_area() else HdUiFonts.canvas_rect(self)
	var s: float = HdUiFonts.ui_scale(canvas)
	var card_size: Vector2 = Vector2(280.0, 134.0) * s
	for card: HdCoursebotCard in _cards:
		card.custom_minimum_size = card_size


func _directory() -> String:
	if _is_downloaded_tab():
		return CourseWorldStore.downloaded_dir()
	return GM._fix_path(G.editor.levels_directory)


func _is_legacy(filename: String) -> bool:
	return filename.to_lower().ends_with(LegacySweImporter.EXTENSION)
