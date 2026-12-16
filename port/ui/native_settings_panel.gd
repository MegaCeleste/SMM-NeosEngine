class_name NativeSettingsPanel
extends NativePanel
## Settings panel styled 1:1 after SMM2 Options and backed by persistent config.

const ACTION_KEYS: Array[StringName] = [
	&"settings.key_up", &"settings.key_down", &"settings.key_left", &"settings.key_right",
	&"settings.key_jump", &"settings.key_spin_jump", &"settings.key_run",
]
const BADGE_TEX: Texture2D = preload("res://ui/assets/settings/settings_badge.svg")
const GLOBE_TEX: Texture2D = preload("res://ui/assets/settings/icon_globe.svg")
const ENABLED_TEX: Texture2D = preload("res://ui/assets/settings/icon_enabled.svg")
const DENIED_TEX: Texture2D = preload("res://ui/assets/settings/icon_denied.svg")
const UNLOCKED_TEX: Texture2D = preload("res://ui/assets/settings/icon_unlocked.svg")
const TOAD_BLUE_TEX: Texture2D = preload("res://ui/assets/settings/icon_toad_blue.svg")
const TOAD_PINK_TEX: Texture2D = preload("res://ui/assets/settings/icon_toad_pink.svg")
const JOYCON_TEX: Texture2D = preload("res://ui/assets/settings/icon_joycon.svg")
const DASH_JUMP_TEX: Texture2D = preload("res://ui/assets/settings/icon_dash_jump.svg")
const WARNING_TEX: Texture2D = preload("res://ui/assets/settings/btn_warning.svg")
const HELP_TEX: Texture2D = preload("res://ui/assets/settings/btn_help.svg")

const SMM2_GOLD: Color = Color("#f5c600")
const SMM2_GOLD_HOVER: Color = Color("#ffd524")
const SMM2_GOLD_PRESSED: Color = Color("#e0b200")
const SMM2_PANEL_BG: Color = Color("#d9d4c7")
const SMM2_CAPTION: Color = Color("#5f5649")
const SMM2_TEXT: Color = Color("#2c2419")

var _bindings: Array[Button] = []
var _binding: int = -1
var _language: OptionButton
var _header: _SettingsHeaderBar
var _header_margin: MarginContainer
var _header_hbox: HBoxContainer
var _header_icon: TextureRect
var _header_title: Label
var _body_margin: MarginContainer
var _columns: HBoxContainer
var _left_col: VBoxContainer
var _right_col: VBoxContainer
var _breathing_spacer: Control
var _shadows_btn: CheckButton
var _shadows_icon: TextureRect
var _fullscreen_btn: CheckButton
var _fullscreen_icon: TextureRect
var _touch_btn: Button
var _touch_icon: TextureRect
var _volume_label: Label
var _char_row: HBoxContainer
var _char_buttons: Array[_CharacterCardButton] = []
var _caption_labels: Array[Label] = []
var _row_metas: Array[Dictionary] = []
var _flat_controls: Array[Button] = []
var _footer: Control
var _tools_row: HBoxContainer
var _warning_btn: HdSvgButton
var _help_btn: HdSvgButton
var _hint_label: Label
var _hint_tween: Tween
var _done_button: Button
var _action_row_caption: Label
var _dpad_v_caption: Label
var _dpad_h_caption: Label
var _touch_caption: Label


func header_icon() -> Texture2D:
	return BADGE_TEX


func preferred_panel_size(available: Vector2) -> Vector2:
	var s: float = clampf(minf(available.x / 1152.0, available.y / 648.0), 0.75, 2.8)
	return Vector2(minf(available.x * 0.84, 960.0 * s), minf(available.y * 0.90, 600.0 * s))


func _ready() -> void:
	super._ready()
	_apply_smm2_window_chrome()
	_build_smm2_header()
	_build_smm2_columns()
	_build_smm2_footer()
	_refresh_toggle_states()
	_refresh_key_labels()
	_refresh_dynamic_captions()
	resized.connect(_apply_responsive_scale)
	_apply_responsive_scale()
	_language.grab_focus()


func _exit_tree() -> void:
	super._exit_tree()
	if _hint_tween != null:
		_hint_tween.kill()
		_hint_tween = null


func _apply_smm2_window_chrome() -> void:
	var panel_style: StyleBoxFlat = StyleBoxFlat.new()
	panel_style.bg_color = SMM2_PANEL_BG
	panel_style.set_corner_radius_all(6)
	panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.36)
	panel_style.shadow_size = 18
	panel_style.shadow_offset = Vector2(0.0, 8.0)
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		panel_style.set_content_margin(side, 0)
	add_theme_stylebox_override("panel", panel_style)

	if _chrome_root != null and _chrome_root.get_child_count() > 0:
		_body_margin = _chrome_root.get_child(0) as MarginContainer


func _build_smm2_header() -> void:
	_header = _SettingsHeaderBar.new()
	_header.name = "ModalHeaderBar"
	_header.custom_minimum_size = Vector2(0.0, 62.0)

	_header_margin = MarginContainer.new()
	_header_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_header.add_child(_header_margin)

	_header_hbox = HBoxContainer.new()
	_header_hbox.add_theme_constant_override("separation", 12)
	_header_margin.add_child(_header_hbox)

	_header_icon = TextureRect.new()
	_header_icon.name = "ModalHeaderIcon"
	_header_icon.texture = BADGE_TEX
	_header_icon.custom_minimum_size = Vector2(42.0, 42.0)
	_header_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_header_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_header_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_header_hbox.add_child(_header_icon)

	_header_title = Label.new()
	_header_title.add_theme_font_size_override("font_size", 26)
	_header_title.add_theme_color_override("font_color", Color.WHITE)
	_header_title.add_theme_color_override("font_shadow_color", Color(0.55, 0.38, 0.0, 0.45))
	_header_title.add_theme_constant_override("shadow_offset_y", 2)
	_header_title.add_theme_font_override("font", HdUiFonts.for_locale())
	_header_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	localize_text(&"settings.title", _header_title.set_text)
	_header_hbox.add_child(_header_title)

	_chrome_root.add_child(_header)
	_chrome_root.move_child(_header, 0)


func _build_smm2_columns() -> void:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	body.add_child(scroll)

	_columns = HBoxContainer.new()
	_columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_columns)

	_left_col = VBoxContainer.new()
	_left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_columns.add_child(_left_col)

	_right_col = VBoxContainer.new()
	_right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_columns.add_child(_right_col)

	# --- Left column (Language + breathing spacer + Shadows + Fullscreen + Master Volume) ---
	_language = _choices(["Español", "English", "Português", "Italiano", "中文"], Locale.language_index())
	_language.item_selected.connect(_change_language)
	_style_flat_white_button(_language)
	var lang_caption: Label = _make_smm2_row(_left_col, "", GLOBE_TEX, _language)
	localize_text(&"settings.language", lang_caption.set_text)

	_breathing_spacer = Control.new()
	_breathing_spacer.custom_minimum_size = Vector2(0.0, 44.0)
	_left_col.add_child(_breathing_spacer)

	_shadows_btn = CheckButton.new()
	_shadows_btn.button_pressed = G.config.shadows == 1.0
	_shadows_btn.toggled.connect(_change_shadows)
	_style_flat_check_button(_shadows_btn)
	var shadows_res: Dictionary = _make_smm2_row_with_icon(_left_col, "", ENABLED_TEX, _shadows_btn)
	_shadows_icon = shadows_res["icon"] as TextureRect
	localize_text(&"settings.shadows", (shadows_res["caption"] as Label).set_text)

	_fullscreen_btn = CheckButton.new()
	_fullscreen_btn.button_pressed = G.config.fullscreen == 1.0
	_fullscreen_btn.disabled = OS.has_feature("android")
	_fullscreen_btn.toggled.connect(_change_fullscreen)
	_style_flat_check_button(_fullscreen_btn)
	var fs_res: Dictionary = _make_smm2_row_with_icon(_left_col, "", UNLOCKED_TEX, _fullscreen_btn)
	_fullscreen_icon = fs_res["icon"] as TextureRect
	localize_text(&"settings.fullscreen", (fs_res["caption"] as Label).set_text)

	var vol_box: HBoxContainer = HBoxContainer.new()
	vol_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vol_box.add_theme_constant_override("separation", 10)
	var volume: HSlider = HSlider.new()
	volume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	volume.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	volume.max_value = 1.0
	volume.step = 0.01
	volume.value = G.config.master_volume
	volume.value_changed.connect(_change_volume)
	_style_smm2_slider(volume)
	vol_box.add_child(volume)

	_volume_label = Label.new()
	_volume_label.custom_minimum_size = Vector2(48.0, 0.0)
	_volume_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_volume_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_volume_label.add_theme_color_override("font_color", SMM2_TEXT)
	_volume_label.text = "%d%%" % int(round(G.config.master_volume * 100.0))
	vol_box.add_child(_volume_label)
	var vol_caption: Label = _make_smm2_row(_left_col, "", ENABLED_TEX, vol_box)
	localize_text(&"settings.master_volume", vol_caption.set_text)

	# --- Right column (Actions + Character cards + D-Pad Up/Down + Left/Right + Touch) ---
	_bindings.resize(ACTION_KEYS.size())

	var action_grid: HBoxContainer = HBoxContainer.new()
	action_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_grid.add_theme_constant_override("separation", 6)
	for index: int in [4, 5, 6]:
		action_grid.add_child(_make_key_button(index))
	_action_row_caption = _make_smm2_row(_right_col, "", DASH_JUMP_TEX, action_grid, true)

	var char_wrap: VBoxContainer = VBoxContainer.new()
	char_wrap.add_theme_constant_override("separation", 4)
	_right_col.add_child(char_wrap)
	var char_caption: Label = _make_caption_label("")
	localize_text(&"settings.character", char_caption.set_text)
	char_wrap.add_child(char_caption)

	_char_row = HBoxContainer.new()
	_char_row.add_theme_constant_override("separation", 10)
	char_wrap.add_child(_char_row)
	var selected_char: int = clampi(int(G.config.character), 0, 3)
	for i: int in 4:
		var card: _CharacterCardButton = _CharacterCardButton.new()
		card.name = "CharacterChoice%d" % i
		card.character_index = i
		card.selected_state = (i == selected_char)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0.0, 48.0)
		card.pressed.connect(_change_character.bind(i))
		_char_row.add_child(card)
		_char_buttons.append(card)

	var dpad_v_row: HBoxContainer = HBoxContainer.new()
	dpad_v_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dpad_v_row.add_theme_constant_override("separation", 6)
	for index: int in [0, 1]:
		dpad_v_row.add_child(_make_key_button(index))
	_dpad_v_caption = _make_smm2_row(_right_col, "", JOYCON_TEX, dpad_v_row)

	var dpad_h_row: HBoxContainer = HBoxContainer.new()
	dpad_h_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dpad_h_row.add_theme_constant_override("separation", 6)
	for index: int in [2, 3]:
		dpad_h_row.add_child(_make_key_button(index))
	_dpad_h_caption = _make_smm2_row(_right_col, "", JOYCON_TEX, dpad_h_row)

	_touch_btn = Button.new()
	_touch_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_touch_btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_touch_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_touch_btn.pressed.connect(_toggle_touch_controls)
	_style_flat_white_button(_touch_btn)
	var touch_res: Dictionary = _make_smm2_row_with_icon(_right_col, "", ENABLED_TEX, _touch_btn)
	_touch_icon = touch_res["icon"] as TextureRect
	_touch_caption = touch_res["caption"] as Label


func _build_smm2_footer() -> void:
	_hint_label = Label.new()
	_hint_label.name = "SettingsHintToast"
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.add_theme_color_override("font_color", SMM2_TEXT)
	_hint_label.add_theme_font_override("font", HdUiFonts.for_locale())
	_hint_label.hide()
	body.add_child(_hint_label)

	_footer = Control.new()
	_footer.custom_minimum_size = Vector2(0.0, 58.0)
	_footer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(_footer)

	_done_button = Button.new()
	_done_button.pressed.connect(dismissed.emit)
	_style_confirm_button(_done_button)
	localize_text(&"common.done", _done_button.set_text)
	_footer.add_child(_done_button)

	_tools_row = HBoxContainer.new()
	_footer.add_child(_tools_row)

	_warning_btn = HdSvgButton.new()
	_warning_btn.name = "WarningButton"
	_warning_btn.texture_normal = WARNING_TEX
	_warning_btn.pressed.connect(_show_hint.bind(true))
	_tools_row.add_child(_warning_btn)

	_help_btn = HdSvgButton.new()
	_help_btn.name = "HelpButton"
	_help_btn.texture_normal = HELP_TEX
	_help_btn.pressed.connect(_show_hint.bind(false))
	_tools_row.add_child(_help_btn)

	_footer.resized.connect(_layout_footer)


func _layout_footer() -> void:
	if _footer == null or _done_button == null or _tools_row == null:
		return
	_done_button.position = Vector2(
		(_footer.size.x - _done_button.size.x) * 0.5,
		(_footer.size.y - _done_button.size.y) * 0.5,
	)
	_tools_row.position = Vector2(
		_footer.size.x - _tools_row.size.x,
		(_footer.size.y - _tools_row.size.y) * 0.5,
	)


func _apply_responsive_scale() -> void:
	var s: float = clampf(minf(size.x / 960.0, size.y / 600.0), 0.78, 2.8)
	if _body_margin != null:
		var pad_h: int = int(round(36.0 * s))
		_body_margin.add_theme_constant_override("margin_left", pad_h)
		_body_margin.add_theme_constant_override("margin_right", pad_h)
		_body_margin.add_theme_constant_override("margin_top", int(round(16.0 * s)))
		_body_margin.add_theme_constant_override("margin_bottom", int(round(20.0 * s)))
	body.add_theme_constant_override("separation", int(round(12.0 * s)))

	if _header != null:
		_header.custom_minimum_size = Vector2(0.0, 64.0 * s)
	if _header_margin != null:
		var h_pad: int = int(round(24.0 * s))
		_header_margin.add_theme_constant_override("margin_left", h_pad)
		_header_margin.add_theme_constant_override("margin_right", h_pad)
	if _header_hbox != null:
		_header_hbox.add_theme_constant_override("separation", int(round(12.0 * s)))
	if _header_icon != null:
		_header_icon.custom_minimum_size = Vector2.ONE * (42.0 * s)
	if _header_title != null:
		_header_title.add_theme_font_size_override("font_size", maxi(16, int(round(26.0 * s))))

	if _columns != null:
		_columns.add_theme_constant_override("separation", int(round(34.0 * s)))
	if _left_col != null:
		_left_col.add_theme_constant_override("separation", int(round(12.0 * s)))
	if _right_col != null:
		_right_col.add_theme_constant_override("separation", int(round(12.0 * s)))
	if _breathing_spacer != null:
		_breathing_spacer.custom_minimum_size = Vector2(0.0, 44.0 * s)

	var cap_sz: int = maxi(12, int(round(15.0 * s)))
	for lbl: Label in _caption_labels:
		if is_instance_valid(lbl):
			lbl.add_theme_font_size_override("font_size", cap_sz)

	for meta: Dictionary in _row_metas:
		var tall: bool = bool(meta["tall"])
		var row_h: float = (72.0 if tall else 48.0) * s
		var card: PanelContainer = meta["card"] as PanelContainer
		var badge: PanelContainer = meta["badge"] as PanelContainer
		var icon_rect: TextureRect = meta["icon"] as TextureRect
		var right_pad: MarginContainer = meta["right_pad"] as MarginContainer
		if card != null:
			card.custom_minimum_size = Vector2(0.0, row_h)
		if badge != null:
			badge.custom_minimum_size = Vector2(62.0 * s, row_h)
		if icon_rect != null:
			icon_rect.custom_minimum_size = Vector2.ONE * ((42.0 if tall else 30.0) * s)
		if right_pad != null:
			right_pad.add_theme_constant_override("margin_left", int(round(12.0 * s)))
			right_pad.add_theme_constant_override("margin_right", int(round(10.0 * s)))

	var flat_sz: int = maxi(13, int(round(17.0 * s)))
	for btn: Button in _flat_controls:
		if is_instance_valid(btn):
			btn.add_theme_font_size_override("font_size", flat_sz)
	var key_sz: int = maxi(11, int(round(14.0 * s)))
	for key_btn: Button in _bindings:
		if is_instance_valid(key_btn):
			key_btn.add_theme_font_size_override("font_size", key_sz)
	if _volume_label != null:
		_volume_label.custom_minimum_size = Vector2(48.0 * s, 0.0)
		_volume_label.add_theme_font_size_override("font_size", maxi(13, int(round(16.0 * s))))

	if _char_row != null:
		_char_row.add_theme_constant_override("separation", int(round(10.0 * s)))
	for card_btn: _CharacterCardButton in _char_buttons:
		card_btn.custom_minimum_size = Vector2(0.0, 48.0 * s)

	if _hint_label != null:
		_hint_label.add_theme_font_size_override("font_size", maxi(12, int(round(15.0 * s))))
	if _footer != null:
		_footer.custom_minimum_size = Vector2(0.0, 62.0 * s)
	if _done_button != null:
		var done_sz: Vector2 = Vector2(350.0 * s, 56.0 * s)
		_done_button.custom_minimum_size = done_sz
		_done_button.size = done_sz
		_done_button.add_theme_font_size_override("font_size", maxi(16, int(round(25.0 * s))))
	var tool_sz: float = 54.0 * s
	var tool_gap: float = 12.0 * s
	if _tools_row != null:
		_tools_row.add_theme_constant_override("separation", int(round(tool_gap)))
		_tools_row.size = Vector2(tool_sz * 2.0 + tool_gap, tool_sz)
	if _warning_btn != null:
		_warning_btn.custom_minimum_size = Vector2.ONE * tool_sz
		_warning_btn.size = Vector2.ONE * tool_sz
	if _help_btn != null:
		_help_btn.custom_minimum_size = Vector2.ONE * tool_sz
		_help_btn.size = Vector2.ONE * tool_sz
	_layout_footer()


func _make_caption_label(text: String) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.add_theme_color_override("font_color", SMM2_CAPTION)
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_font_override("font", HdUiFonts.for_locale())
	_caption_labels.append(lbl)
	return lbl


func _make_smm2_row(parent: Control, title: String, icon_tex: Texture2D, content: Control, tall: bool = false) -> Label:
	var res: Dictionary = _make_smm2_row_with_icon(parent, title, icon_tex, content, tall)
	return res["caption"] as Label


func _make_smm2_row_with_icon(
	parent: Control,
	title: String,
	icon_tex: Texture2D,
	content: Control,
	tall: bool = false,
) -> Dictionary:
	var wrap: VBoxContainer = VBoxContainer.new()
	wrap.add_theme_constant_override("separation", 4)
	parent.add_child(wrap)

	var caption: Label = _make_caption_label(title)
	wrap.add_child(caption)

	var card: PanelContainer = PanelContainer.new()
	var row_h: float = 72.0 if tall else 48.0
	card.custom_minimum_size = Vector2(0.0, row_h)
	var card_style: StyleBoxFlat = StyleBoxFlat.new()
	card_style.bg_color = Color.WHITE
	card_style.set_corner_radius_all(10)
	card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.16)
	card_style.shadow_size = 4
	card_style.shadow_offset = Vector2(0.0, 2.0)
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		card_style.set_content_margin(side, 0)
	card.add_theme_stylebox_override("panel", card_style)
	wrap.add_child(card)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 0)
	card.add_child(hbox)

	var badge: PanelContainer = PanelContainer.new()
	badge.custom_minimum_size = Vector2(62.0, row_h)
	var badge_style: StyleBoxFlat = StyleBoxFlat.new()
	badge_style.bg_color = SMM2_GOLD
	badge_style.corner_radius_top_left = 10
	badge_style.corner_radius_bottom_left = 10
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		badge_style.set_content_margin(side, 6)
	badge.add_theme_stylebox_override("panel", badge_style)
	hbox.add_child(badge)

	var icon_rect: TextureRect = TextureRect.new()
	icon_rect.texture = icon_tex
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon_rect.custom_minimum_size = Vector2(42.0, 42.0) if tall else Vector2(30.0, 30.0)
	badge.add_child(icon_rect)

	var right_pad: MarginContainer = MarginContainer.new()
	right_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_pad.add_theme_constant_override("margin_left", 12)
	right_pad.add_theme_constant_override("margin_right", 10)
	right_pad.add_theme_constant_override("margin_top", 4)
	right_pad.add_theme_constant_override("margin_bottom", 4)
	hbox.add_child(right_pad)

	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_pad.add_child(content)

	_row_metas.append({
		"card": card,
		"badge": badge,
		"icon": icon_rect,
		"right_pad": right_pad,
		"tall": tall,
	})
	return {"caption": caption, "icon": icon_rect}


func _make_key_button(index: int) -> Button:
	var btn: Button = Button.new()
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	btn.clip_text = true
	btn.pressed.connect(_capture.bind(index))
	_style_key_chip_button(btn)
	_bindings[index] = btn
	return btn


func _style_flat_white_button(button: Button) -> void:
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_font_override("font", HdUiFonts.for_locale())
	for color_key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(color_key, SMM2_TEXT)
	button.add_theme_color_override("font_disabled_color", Color("#9a9285"))
	var empty: StyleBoxEmpty = StyleBoxEmpty.new()
	var focus_box: StyleBoxFlat = StyleBoxFlat.new()
	focus_box.bg_color = Color(1.0, 1.0, 1.0, 0.0)
	focus_box.border_color = Color(SMM2_GOLD, 0.55)
	focus_box.set_border_width_all(1)
	focus_box.set_corner_radius_all(6)
	button.add_theme_stylebox_override("normal", empty)
	button.add_theme_stylebox_override("hover", empty)
	button.add_theme_stylebox_override("pressed", empty)
	button.add_theme_stylebox_override("focus", focus_box)
	button.add_theme_stylebox_override("disabled", empty)
	_flat_controls.append(button)


func _style_flat_check_button(check: CheckButton) -> void:
	_style_flat_white_button(check)
	check.alignment = HORIZONTAL_ALIGNMENT_LEFT


func _style_key_chip_button(button: Button) -> void:
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_font_override("font", HdUiFonts.for_locale())
	for color_key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(color_key, SMM2_TEXT)
	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = Color("#f6f4ee")
	normal.border_color = Color("#e0d9c8")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(6)
	normal.content_margin_left = 6.0
	normal.content_margin_right = 6.0
	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#fff2b3")
	hover.border_color = SMM2_GOLD
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_stylebox_override("focus", hover)


func _style_smm2_slider(slider: HSlider) -> void:
	var track: StyleBoxFlat = StyleBoxFlat.new()
	track.bg_color = Color("#e2ddd0")
	track.set_corner_radius_all(4)
	track.content_margin_top = 4.0
	track.content_margin_bottom = 4.0
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = SMM2_GOLD
	fill.set_corner_radius_all(4)
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill)


func _style_confirm_button(button: Button) -> void:
	button.add_theme_font_size_override("font_size", 25)
	button.add_theme_font_override("font", HdUiFonts.for_locale())
	for color_key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(color_key, SMM2_TEXT)
	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = SMM2_GOLD
	normal.set_corner_radius_all(8)
	normal.shadow_color = Color(0.0, 0.0, 0.0, 0.2)
	normal.shadow_size = 4
	normal.shadow_offset = Vector2(0.0, 3.0)
	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = SMM2_GOLD_HOVER
	var pressed: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	pressed.bg_color = SMM2_GOLD_PRESSED
	var focus: StyleBoxFlat = hover.duplicate() as StyleBoxFlat
	focus.border_color = Color.WHITE
	focus.set_border_width_all(2)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", focus)


func _refresh_locale() -> void:
	super._refresh_locale()
	var locale_font: Font = HdUiFonts.for_locale()
	if _header_title != null:
		_header_title.add_theme_font_override("font", locale_font)
	if _done_button != null:
		_done_button.add_theme_font_override("font", locale_font)
	if _hint_label != null:
		_hint_label.add_theme_font_override("font", locale_font)
	for lbl: Label in _caption_labels:
		if is_instance_valid(lbl):
			lbl.add_theme_font_override("font", locale_font)
	if _language != null:
		_language.select(Locale.language_index())
		_language.add_theme_font_override("font", locale_font)
	_refresh_toggle_states()
	_refresh_key_labels()
	_refresh_dynamic_captions()


func _refresh_dynamic_captions() -> void:
	var zh: bool = Locale.language_index() == HdUiFonts.CHINESE_LANGUAGE
	if _action_row_caption != null:
		_action_row_caption.text = "玩家操作" if zh else "Player Controls"
	if _dpad_v_caption != null:
		_dpad_v_caption.text = "方向键（上 / 下）" if zh else "Direction (Up / Down)"
	if _dpad_h_caption != null:
		_dpad_h_caption.text = "方向键（左 / 右）" if zh else "Direction (Left / Right)"
	if _touch_caption != null:
		_touch_caption.text = "触控虚拟按键" if zh else "Touch Controls"


func _refresh_toggle_states() -> void:
	var zh: bool = Locale.language_index() == HdUiFonts.CHINESE_LANGUAGE
	var locale_font: Font = HdUiFonts.for_locale()
	if _shadows_btn != null:
		var on: bool = _shadows_btn.button_pressed
		_shadows_btn.text = ("开启" if on else "关闭") if zh else ("Allowed" if on else "Off")
		_shadows_btn.add_theme_font_override("font", locale_font)
		if _shadows_icon != null:
			_shadows_icon.texture = ENABLED_TEX if on else DENIED_TEX
	if _fullscreen_btn != null:
		var fs: bool = _fullscreen_btn.button_pressed
		_fullscreen_btn.text = ("开启" if fs else "关闭") if zh else ("Allowed" if fs else "Windowed")
		_fullscreen_btn.add_theme_font_override("font", locale_font)
		if _fullscreen_icon != null:
			_fullscreen_icon.texture = UNLOCKED_TEX if fs else DENIED_TEX
	if _touch_btn != null:
		var tc: bool = G.config.touch_controls == 1.0
		_touch_btn.text = ("接收" if tc else "不允许") if zh else ("Enabled" if tc else "Off")
		_touch_btn.add_theme_font_override("font", locale_font)
		if _touch_icon != null:
			_touch_icon.texture = ENABLED_TEX if tc else DENIED_TEX


func _refresh_key_labels() -> void:
	var locale_font: Font = HdUiFonts.for_locale()
	var keys: Array[float] = _keys()
	for i: int in _bindings.size():
		var btn: Button = _bindings[i]
		if btn == null:
			continue
		btn.add_theme_font_override("font", locale_font)
		if _binding == i:
			btn.text = Locale.tr_key(&"settings.press_key")
		else:
			btn.text = "%s: %s" % [_short_action_name(i), _key_label(keys[i])]


func _short_action_name(index: int) -> String:
	var full: String = Locale.tr_key(ACTION_KEYS[index])
	if full.begins_with("Key "):
		return full.substr(4)
	return full


func _choices(labels: Array[String], selected: int) -> OptionButton:
	var chooser: OptionButton = OptionButton.new()
	for label: String in labels:
		chooser.add_item(label)
	chooser.selected = clampi(selected, 0, labels.size() - 1)
	return chooser


func _change_language(value: int) -> void:
	G.config.language = float(value)
	_save()


func _change_volume(value: float) -> void:
	G.config.master_volume = value
	GM.audio_master_gain(value)
	if _volume_label != null:
		_volume_label.text = "%d%%" % int(round(value * 100.0))
	_save()


func _change_shadows(value: bool) -> void:
	G.config.shadows = float(value)
	_refresh_toggle_states()
	_save()


func _change_character(value: int) -> void:
	G.config.character = float(value)
	for i: int in _char_buttons.size():
		_char_buttons[i].selected_state = (i == value)
	_save()


func _change_fullscreen(value: bool) -> void:
	G.config.fullscreen = float(value)
	GM.window_set_fullscreen(value)
	_refresh_toggle_states()
	_save()


func _toggle_touch_controls() -> void:
	G.config.touch_controls = 0.0 if G.config.touch_controls == 1.0 else 1.0
	_refresh_toggle_states()
	_save()


func _show_hint(is_warning: bool) -> void:
	var zh: bool = Locale.language_index() == HdUiFonts.CHINESE_LANGUAGE
	if is_warning:
		_hint_label.text = "点击任意按键槽即可重新绑定键位（Esc 取消）。" if zh else "Click any key slot to rebind its control (Esc cancels)."
	else:
		_hint_label.text = "所有更改会自动保存，点击确认返回。" if zh else "All changes are saved automatically. Press Done to return."
	_hint_label.show()
	_hint_label.modulate.a = 1.0
	if _hint_tween != null:
		_hint_tween.kill()
	_hint_tween = create_tween()
	_hint_tween.tween_interval(2.0)
	_hint_tween.tween_property(_hint_label, "modulate:a", 0.0, 0.3)
	_hint_tween.tween_callback(_hint_label.hide)


func _capture(index: int) -> void:
	var prev: int = _binding
	_binding = index
	if prev >= 0 and prev < _bindings.size():
		_bindings[prev].text = "%s: %s" % [_short_action_name(prev), _key_label(_keys()[prev])]
	_bindings[index].text = Locale.tr_key(&"settings.press_key")


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _binding < 0 or not event is InputEventKey:
		return
	var key_event: InputEventKey = event
	get_viewport().set_input_as_handled()
	if not key_event.pressed or key_event.echo:
		return
	if key_event.keycode != KEY_ESCAPE:
		var code: int = InputRouter.legacy_keycode(key_event)
		if code == 0:
			return
		_assign_key(_binding, float(code))
		_save()
	var finished: int = _binding
	_binding = -1
	_bindings[finished].text = "%s: %s" % [_short_action_name(finished), _key_label(_keys()[finished])]


func _keys() -> Array[float]:
	return [
		G.config.key_up, G.config.key_down, G.config.key_left, G.config.key_right,
		G.config.key_jump, G.config.key_spin_jump, G.config.key_run,
	]


func _assign_key(index: int, code: float) -> void:
	match index:
		0: G.config.key_up = code
		1: G.config.key_down = code
		2: G.config.key_left = code
		3: G.config.key_right = code
		4: G.config.key_jump = code
		5: G.config.key_spin_jump = code
		6: G.config.key_run = code


func _key_label(code: float) -> String:
	return str(Scr.key_to_string(null, code))


func _persistence() -> GamePersistence:
	return GM.instance_find(A.obj_persistent, 0) as GamePersistence


func _save() -> void:
	var persistent: GamePersistence = _persistence()
	if persistent != null:
		persistent.save_settings()


class _SettingsHeaderBar extends Control:
	func _ready() -> void:
		clip_contents = true

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#f5c600"))
		var box_sz: float = maxf(24.0, size.y * 0.64)
		var step: float = box_sz * 1.85
		var y0: float = (size.y - box_sz) * 0.5
		var pattern_col: Color = Color("#f8d42e", 0.45)
		var x0: float = 18.0
		while x0 + box_sz <= size.x - 10.0:
			var box: Rect2 = Rect2(x0, y0, box_sz, box_sz)
			draw_rect(box, pattern_col, false, maxf(2.0, box_sz * 0.08))
			draw_circle(box.get_center(), box_sz * 0.20, pattern_col)
			x0 += step


class _CharacterCardButton extends Button:
	var character_index: int = 0:
		set(value):
			character_index = value
			queue_redraw()
	var selected_state: bool = false:
		set(value):
			if selected_state != value:
				selected_state = value
				queue_redraw()

	func _ready() -> void:
		focus_mode = Control.FOCUS_ALL
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var empty: StyleBoxEmpty = StyleBoxEmpty.new()
		for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
			add_theme_stylebox_override(state, empty)

	func _draw() -> void:
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color("#f5c600") if selected_state else (Color("#fff8d6") if is_hovered() else Color.WHITE)
		style.set_corner_radius_all(8)
		style.shadow_color = Color(0.0, 0.0, 0.0, 0.16)
		style.shadow_size = 3
		style.shadow_offset = Vector2(0.0, 2.0)
		draw_style_box(style, Rect2(Vector2.ZERO, size))

		var center: Vector2 = size * 0.5
		var unit: float = minf(size.x, size.y)
		var font: Font = HdUiFonts.LATIN_FONT
		var glyph_sz: int = maxi(14, int(round(unit * 0.40)))
		var r: float = unit * 0.30
		match character_index:
			0:
				var circle_col: Color = Color.WHITE if selected_state else Color("#e61c24")
				var glyph_col: Color = Color("#e61c24") if selected_state else Color.WHITE
				draw_circle(center, r, circle_col)
				draw_string(font, Vector2(0.0, center.y + float(glyph_sz) * 0.36), "M", HORIZONTAL_ALIGNMENT_CENTER, size.x, glyph_sz, glyph_col)
			1:
				if selected_state:
					draw_circle(center, r, Color.WHITE)
				draw_string(font, Vector2(0.0, center.y + float(glyph_sz) * 0.36), "L", HORIZONTAL_ALIGNMENT_CENTER, size.x, glyph_sz, Color("#00a642"))
			2:
				var icon_sz: Vector2 = Vector2.ONE * (unit * 0.66)
				draw_texture_rect(TOAD_BLUE_TEX, Rect2(center - icon_sz * 0.5, icon_sz), false)
			3:
				var icon_sz2: Vector2 = Vector2.ONE * (unit * 0.66)
				draw_texture_rect(TOAD_PINK_TEX, Rect2(center - icon_sz2 * 0.5, icon_sz2), false)
