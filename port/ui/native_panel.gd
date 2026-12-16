class_name NativePanel
extends PanelContainer
## Shared focusable layout for native screens with unified SMM2 modal skinning.

signal dismissed

const MODAL_CLOSE_TEX: Texture2D = preload("res://ui/assets/common/btn_close.svg")

var body: VBoxContainer
var _chrome_root: VBoxContainer
var _header_bar: PanelContainer
var _localized_text: Dictionary[Callable, StringName] = {}
var _styled_controls: Array[Control] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	if is_full_viewport():
		var skin: StyleBoxFlat = StyleBoxFlat.new()
		skin.bg_color = Color("#172338")
		skin.border_color = Color("#667c98")
		skin.set_border_width_all(1)
		skin.set_corner_radius_all(12)
		for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			skin.set_content_margin(side, 16)
		add_theme_stylebox_override("panel", skin)
		add_child(body)
	else:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var modal_skin: StyleBoxFlat = StyleBoxFlat.new()
		modal_skin.bg_color = Color("#fffbe6")
		modal_skin.border_color = Color("#fdcb00")
		modal_skin.set_border_width_all(4)
		modal_skin.set_corner_radius_all(18)
		modal_skin.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
		modal_skin.shadow_size = 14
		modal_skin.shadow_offset = Vector2(0.0, 6.0)
		for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			modal_skin.set_content_margin(side, 0)
		add_theme_stylebox_override("panel", modal_skin)

		_chrome_root = VBoxContainer.new()
		_chrome_root.add_theme_constant_override("separation", 0)
		add_child(_chrome_root)

		var body_margin: MarginContainer = MarginContainer.new()
		body_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
		body_margin.add_theme_constant_override("margin_left", 18)
		body_margin.add_theme_constant_override("margin_top", 14)
		body_margin.add_theme_constant_override("margin_right", 18)
		body_margin.add_theme_constant_override("margin_bottom", 18)
		_chrome_root.add_child(body_margin)
		body_margin.add_child(body)
	G.config.language_changed.connect(_refresh_locale)


func _exit_tree() -> void:
	if G.config.language_changed.is_connected(_refresh_locale):
		G.config.language_changed.disconnect(_refresh_locale)


func is_full_viewport() -> bool:
	return false


func preferred_panel_size(available: Vector2) -> Vector2:
	return Vector2(minf(560.0, available.x - 24.0), minf(520.0, available.y - 24.0))


func header_icon() -> Texture2D:
	return null


func heading(title: String) -> Label:
	var label: Label = Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", 24)
	if is_full_viewport():
		body.add_child(label)
		return label

	label.add_theme_color_override("font_color", HdUiFonts.MAROON)
	label.add_theme_font_override("font", HdUiFonts.for_locale())
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_styled_controls.append(label)

	if _header_bar != null:
		_header_bar.queue_free()
	_header_bar = PanelContainer.new()
	_header_bar.name = "ModalHeaderBar"
	var header_style: StyleBoxFlat = StyleBoxFlat.new()
	header_style.bg_color = Color("#fdcb00")
	header_style.border_color = Color("#e0a800")
	header_style.border_width_bottom = 3
	header_style.corner_radius_top_left = 14
	header_style.corner_radius_top_right = 14
	header_style.content_margin_left = 16.0
	header_style.content_margin_top = 10.0
	header_style.content_margin_right = 12.0
	header_style.content_margin_bottom = 10.0
	_header_bar.add_theme_stylebox_override("panel", header_style)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_header_bar.add_child(row)

	var icon_tex: Texture2D = header_icon()
	if icon_tex != null:
		var icon_rect: TextureRect = TextureRect.new()
		icon_rect.name = "ModalHeaderIcon"
		icon_rect.texture = icon_tex
		icon_rect.custom_minimum_size = Vector2(32.0, 32.0)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		row.add_child(icon_rect)

	row.add_child(label)

	var close_btn: HdSvgButton = HdSvgButton.new()
	close_btn.name = "ModalCloseButton"
	close_btn.texture_normal = MODAL_CLOSE_TEX
	close_btn.custom_minimum_size = Vector2(36.0, 36.0)
	close_btn.pressed.connect(dismissed.emit)
	row.add_child(close_btn)

	_chrome_root.add_child(_header_bar)
	_chrome_root.move_child(_header_bar, 0)
	return label


func action(parent: Control, title: String, callback: Callable, primary: bool = false) -> Button:
	var button: Button = Button.new()
	button.text = title
	button.custom_minimum_size.y = 44
	button.pressed.connect(callback)
	if not is_full_viewport():
		_apply_modal_button_style(button, primary)
		_styled_controls.append(button)
	parent.add_child(button)
	return button


func scrolling_form() -> VBoxContainer:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	body.add_child(scroll)
	var form: VBoxContainer = VBoxContainer.new()
	form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_theme_constant_override("separation", 8)
	scroll.add_child(form)
	return form


func labeled_field(parent: Control, title: String, field: Control, icon: Texture2D = null) -> Label:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var label: Label = Label.new()
	label.text = title
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	field.custom_minimum_size = Vector2(160, 40)

	if is_full_viewport():
		row.add_child(label)
		row.add_child(field)
		parent.add_child(row)
		return label

	label.add_theme_color_override("font_color", HdUiFonts.MAROON)
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_font_override("font", HdUiFonts.for_locale())
	_styled_controls.append(label)

	var card: PanelContainer = PanelContainer.new()
	var card_style: StyleBoxFlat = StyleBoxFlat.new()
	card_style.bg_color = Color.WHITE
	card_style.border_color = Color("#e7d9b5")
	card_style.set_border_width_all(2)
	card_style.set_corner_radius_all(12)
	card_style.content_margin_left = 12.0
	card_style.content_margin_top = 8.0
	card_style.content_margin_right = 12.0
	card_style.content_margin_bottom = 8.0
	card.add_theme_stylebox_override("panel", card_style)
	card.add_child(row)

	if icon != null:
		var icon_rect: TextureRect = TextureRect.new()
		icon_rect.texture = icon
		icon_rect.custom_minimum_size = Vector2(24.0, 24.0)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		row.add_child(icon_rect)

	row.add_child(label)
	_apply_modal_field_style(field)
	row.add_child(field)
	parent.add_child(card)
	return label


func _apply_modal_button_style(button: Button, primary: bool) -> void:
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_font_override("font", HdUiFonts.for_locale())
	for color_key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(color_key, HdUiFonts.MAROON)
	button.add_theme_color_override("font_disabled_color", Color("#9a8b78"))

	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = Color("#fdcb00") if primary else Color("#fffdf4")
	normal.border_color = Color("#c98f00") if primary else Color("#d9c598")
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(12)
	normal.content_margin_left = 14.0
	normal.content_margin_right = 14.0
	normal.content_margin_top = 6.0
	normal.content_margin_bottom = 6.0

	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#ffe047") if primary else Color("#fff0a8")
	hover.border_color = Color("#b57c00") if primary else Color("#fdcb00")

	var pressed: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("#f0c419")
	pressed.border_color = Color("#9b6a00")

	var disabled_style: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	disabled_style.bg_color = Color("#e9e3d2")
	disabled_style.border_color = Color("#d1c7b2")

	var focus_style: StyleBoxFlat = hover.duplicate() as StyleBoxFlat
	focus_style.border_color = Color("#ff8c00")
	focus_style.set_border_width_all(3)

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("disabled", disabled_style)
	button.add_theme_stylebox_override("focus", focus_style)


func _apply_modal_field_style(field: Control) -> void:
	if field is Button and not (field is CheckButton):
		_apply_modal_button_style(field as Button, false)
		(field as Button).add_theme_font_size_override("font_size", 15)
		_styled_controls.append(field)
	elif field is LineEdit:
		var line: LineEdit = field as LineEdit
		line.add_theme_font_size_override("font_size", 15)
		line.add_theme_font_override("font", HdUiFonts.for_locale())
		line.add_theme_color_override("font_color", HdUiFonts.MAROON)
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = Color("#fffdf4")
		box.border_color = Color("#d9c598")
		box.set_border_width_all(2)
		box.set_corner_radius_all(8)
		box.content_margin_left = 10.0
		box.content_margin_right = 10.0
		line.add_theme_stylebox_override("normal", box)
		_styled_controls.append(line)
	elif field is SpinBox:
		var spin: SpinBox = field as SpinBox
		var line_edit: LineEdit = spin.get_line_edit()
		if line_edit != null:
			_apply_modal_field_style(line_edit)
	elif field is HSlider:
		var slider: HSlider = field as HSlider
		var track: StyleBoxFlat = StyleBoxFlat.new()
		track.bg_color = Color("#e5d7b7")
		track.set_corner_radius_all(4)
		track.content_margin_top = 4.0
		track.content_margin_bottom = 4.0
		var fill: StyleBoxFlat = StyleBoxFlat.new()
		fill.bg_color = Color("#fdcb00")
		fill.set_corner_radius_all(4)
		slider.add_theme_stylebox_override("slider", track)
		slider.add_theme_stylebox_override("grabber_area", fill)
		slider.add_theme_stylebox_override("grabber_area_highlight", fill)


func localize_text(key: StringName, update: Callable) -> void:
	_localized_text[update] = key
	update.call(Locale.tr_key(key))


func _refresh_locale() -> void:
	for update: Callable in _localized_text:
		update.call(Locale.tr_key(_localized_text[update]))
	var locale_font: Font = HdUiFonts.for_locale()
	for ctrl: Control in _styled_controls:
		if is_instance_valid(ctrl):
			ctrl.add_theme_font_override("font", locale_font)


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		accept_event()
		dismissed.emit()
