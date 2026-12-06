class_name HdEditorPopouts
extends Control
## Manages 1:1 SMM2-style light-grey popout panels for style, theme, timer, autoscroll, clear condition and Coursebot.

signal popout_closed
signal status_toast(message: String)
signal visual_transition_requested

const CLOSE_TEX: Texture2D = preload("res://ui/assets/editor/btn_popout_close.svg")
const STYLE_BTN_BG: Texture2D = preload("res://ui/assets/editor/left_panel/style_cards/btn.svg")
const STYLE_BTN_BG_PRESSED: Texture2D = preload("res://ui/assets/editor/left_panel/style_cards/btn_pressed.svg")
const LONG_BTN_BG: Texture2D = preload("res://ui/assets/editor/left_panel/theme_cards/long/button.png")
const LONG_BTN_BG_PRESSED: Texture2D = preload("res://ui/assets/editor/left_panel/theme_cards/long/button_pressed.png")
const TIME_ARROW_TEX: Texture2D = preload("res://ui/assets/editor/left_panel/time/arrow.svg")
const TIME_STAND_TEX: Texture2D = preload("res://ui/assets/editor/left_panel/time/stand.svg")
const TIME_SQUAT_TEX: Texture2D = preload("res://ui/assets/editor/left_panel/time/squat.svg")
const DAY_TEX: Texture2D = preload("res://ui/assets/editor/left_panel/btn_day.png")
const NIGHT_TEX: Texture2D = preload("res://ui/assets/editor/left_panel/btn_night.png")
const SAVE_TEX: Texture2D = preload("res://ui/assets/editor/right_panel/coursebot/btn_save.svg")
const SAVE_DISABLED_TEX: Texture2D = preload("res://ui/assets/editor/right_panel/coursebot/btn_save_disabled.svg")
const LOAD_TEX: Texture2D = preload("res://ui/assets/editor/right_panel/coursebot/btn_load.svg")

const STYLE_TEXTURES: Array[Texture2D] = [
	preload("res://ui/assets/editor/left_panel/style_cards/smb.svg"),
	preload("res://ui/assets/editor/left_panel/style_cards/smb3.svg"),
	preload("res://ui/assets/editor/left_panel/style_cards/smw.svg"),
	preload("res://ui/assets/editor/left_panel/style_cards/nsmbu.svg"),
]
const AUTOSCROLL_TEXTURES: Array[Texture2D] = [
	preload("res://ui/assets/editor/left_panel/autoscroll/none.svg"),
	preload("res://ui/assets/editor/left_panel/autoscroll/slow.svg"),
	preload("res://ui/assets/editor/left_panel/autoscroll/normal.svg"),
	preload("res://ui/assets/editor/left_panel/autoscroll/fast.svg"),
]

const COLOR_POPOUT_BG: Color = Color("#e3e3e3")
const COLOR_HEADER_BG: Color = Color("#796662")
const COLOR_CONNECTOR: Color = Color("#592522")
const COLOR_CLEAR_BODY: Color = Color("#8c7470")

var _backdrop: ColorRect
var _card: Panel
var _header_bar: PanelContainer
var _header_day_night_box: HBoxContainer
var _header_day_night_btn: HdSvgButton
var _header_day_night_lbl: Label
var _title_label: Label
var _close_btn: HdSvgButton
var _body_margin: MarginContainer
var _body: Control

var _active_kind: String = ""
var _anchor_y_norm: float = 0.3
var _last_canvas: Rect2 = Rect2()
var _squat_timer: float = 0.0
var _time_preview: int = 300
var _pending_clear_idx: int = 0
var _save_dialog_open: bool = false
var _load_confirm_open: bool = false
var _selected_tags: Array[int] = [0]
var _title_input: LineEdit
var _desc_input: LineEdit
var _save_error_label: Label
var _tag_buttons: Array[Button] = []
var _slide_tween: Tween

var _panel_digits: Array[Texture2D] = []
var _theme_long_textures: Dictionary[String, Texture2D] = {}


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_load_digit_and_theme_textures()
	_build_shell()
	hide()


func _exit_tree() -> void:
	if _slide_tween != null:
		_slide_tween.kill()
	if _save_dialog_open:
		GM.set_ui_modal_blocked(false)


func _process(delta: float) -> void:
	if not visible:
		return
	if _squat_timer > 0.0:
		_squat_timer = maxf(0.0, _squat_timer - delta)
		if _squat_timer == 0.0 and _active_kind == "time":
			_rebuild_body()
	var canvas: Rect2 = HdUiFonts.canvas_rect(self)
	if not canvas.is_equal_approx(_last_canvas):
		_layout_popout(canvas)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close_popout()


func open_popout(kind: String, anchor_y_norm: float = 0.3) -> void:
	if visible and _active_kind == kind and not _save_dialog_open and not _load_confirm_open:
		close_popout()
		return
	_active_kind = kind
	_anchor_y_norm = anchor_y_norm
	_save_dialog_open = false
	_load_confirm_open = false
	GM.set_ui_modal_blocked(false)
	_time_preview = HdEditorBridge.current_time_limit()
	_pending_clear_idx = clampi(int(G.condiciones_count), 0, 3)
	if _pending_clear_idx == 2 and not HdEditorBridge.clear_condition_water_available():
		_pending_clear_idx = 0
	show()
	_rebuild_body()
	_layout_popout(HdUiFonts.canvas_rect(self))
	_play_open_slide()


func close_popout() -> void:
	if not visible:
		return
	if _slide_tween != null:
		_slide_tween.kill()
	if _save_dialog_open:
		_save_dialog_open = false
		GM.set_ui_modal_blocked(false)
	_load_confirm_open = false
	_active_kind = ""
	hide()
	popout_closed.emit()


func is_open() -> bool:
	return visible


func active_kind() -> String:
	return _active_kind


func refresh_contents() -> void:
	if visible:
		_rebuild_body()
		_layout_popout(HdUiFonts.canvas_rect(self))


func _load_digit_and_theme_textures() -> void:
	for i: int in 10:
		_panel_digits.append(load("res://ui/assets/editor/left_panel/time/panel_digits/%d.svg" % i) as Texture2D)
	for key: String in [
		"overworld", "underground", "castle", "underwater", "mansion", "airship", "forest",
		"sky", "desert", "snow", "fall", "beach", "mountain", "volcano",
	]:
		_theme_long_textures[key] = load("res://ui/assets/editor/left_panel/theme_cards/long/%s.png" % key) as Texture2D


func _build_shell() -> void:
	_backdrop = ColorRect.new()
	_backdrop.name = "PopoutBackdrop"
	_backdrop.color = Color(0.0, 0.0, 0.0, 0.0)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.gui_input.connect(_on_backdrop_input)
	add_child(_backdrop)

	_card = Panel.new()
	_card.name = "PopoutCard"
	_card.clip_contents = true
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	var card_style: StyleBoxFlat = StyleBoxFlat.new()
	card_style.bg_color = COLOR_POPOUT_BG
	card_style.set_corner_radius_all(4)
	card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.28)
	card_style.shadow_size = 10
	card_style.shadow_offset = Vector2(0.0, 4.0)
	_card.add_theme_stylebox_override("panel", card_style)
	add_child(_card)

	var root_box: VBoxContainer = VBoxContainer.new()
	root_box.name = "RootBox"
	root_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_box.add_theme_constant_override("separation", 0)
	_card.add_child(root_box)

	_header_bar = PanelContainer.new()
	_header_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var header_style: StyleBoxFlat = StyleBoxFlat.new()
	header_style.bg_color = COLOR_HEADER_BG
	header_style.content_margin_left = 10.0
	header_style.content_margin_right = 4.0
	header_style.content_margin_top = 4.0
	header_style.content_margin_bottom = 4.0
	_header_bar.add_theme_stylebox_override("panel", header_style)
	root_box.add_child(_header_bar)

	var header_row: HBoxContainer = HBoxContainer.new()
	header_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_header_bar.add_child(header_row)

	_header_day_night_box = HBoxContainer.new()
	_header_day_night_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	_header_day_night_box.add_theme_constant_override("separation", 6)
	_header_day_night_box.hide()
	header_row.add_child(_header_day_night_box)

	_header_day_night_btn = HdSvgButton.new()
	_header_day_night_btn.name = "DayNightButton"
	_header_day_night_btn.pressed.connect(func() -> void:
		visual_transition_requested.emit()
		HdEditorBridge.toggle_day_night()
		GM.run_at_next_tick(func() -> void:
			if visible and _active_kind == "theme":
				_rebuild_body()
		)
	)
	_header_day_night_box.add_child(_header_day_night_btn)

	_header_day_night_lbl = Label.new()
	_header_day_night_lbl.name = "DayNightLabel"
	_header_day_night_lbl.add_theme_color_override("font_color", HdUiFonts.WHITE)
	_header_day_night_box.add_child(_header_day_night_lbl)

	_title_label = Label.new()
	_title_label.name = "PopoutTitle"
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_label.add_theme_color_override("font_color", HdUiFonts.WHITE)
	header_row.add_child(_title_label)

	_close_btn = HdSvgButton.new()
	_close_btn.name = "PopoutCloseButton"
	_close_btn.texture_normal = CLOSE_TEX
	_close_btn.pressed.connect(close_popout)
	header_row.add_child(_close_btn)

	_body_margin = MarginContainer.new()
	_body_margin.name = "PopoutBodyMargin"
	_body_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_margin.clip_contents = true
	_body_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_box.add_child(_body_margin)

	_body = Control.new()
	_body.name = "PopoutBody"
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body_margin.add_child(_body)


func _on_backdrop_input(event: InputEvent) -> void:
	var btn: InputEventMouseButton = event as InputEventMouseButton
	if btn != null and btn.pressed and btn.button_index == MOUSE_BUTTON_LEFT:
		GM.audio_play_sound(A.snd_panel_close, 0.0, false)
		close_popout()


func _rebuild_body() -> void:
	for child: Node in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	_tag_buttons.clear()
	_title_input = null
	_desc_input = null
	_save_error_label = null

	var font: Font = HdUiFonts.for_locale()
	var s: float = HdUiFonts.ui_scale(HdUiFonts.canvas_rect(self))
	_title_label.add_theme_font_override("font", font)
	_title_label.add_theme_font_size_override("font_size", maxi(13, int(round(18.0 * s))))

	var is_theme: bool = _active_kind == "theme"
	_header_day_night_box.visible = is_theme
	if is_theme:
		var is_night: bool = G.modo_noche == 1.0
		_header_day_night_btn.texture_normal = NIGHT_TEX if is_night else DAY_TEX
		_header_day_night_btn.custom_minimum_size = Vector2(32.0, 32.0) * s
		_header_day_night_lbl.text = Locale.tr_key(&"editor.night" if is_night else &"editor.day")
		_header_day_night_lbl.add_theme_font_override("font", font)
		_header_day_night_lbl.add_theme_font_size_override("font_size", maxi(11, int(round(14.0 * s))))

	var pad: int = int(round(12.0 * s))
	_body_margin.add_theme_constant_override("margin_left", pad)
	_body_margin.add_theme_constant_override("margin_right", pad)
	_body_margin.add_theme_constant_override("margin_top", pad)
	_body_margin.add_theme_constant_override("margin_bottom", pad)

	match _active_kind:
		"style":
			_title_label.text = str(Locale.by_legacy_id(80))
			_build_style_body(s)
		"theme":
			_title_label.text = str(Locale.by_legacy_id(81))
			_build_theme_body(s)
		"time":
			_title_label.text = str(Locale.by_legacy_id(83))
			_build_time_body(font, s)
		"autoscroll":
			_title_label.text = str(Locale.by_legacy_id(82))
			_build_autoscroll_body(font, s)
		"clear_condition":
			_title_label.text = str(Locale.by_legacy_id(84))
			_build_clear_condition_body(font, s)
		"coursebot":
			_title_label.text = str(Locale.by_legacy_id(85))
			if _save_dialog_open:
				_build_save_dialog_body(font, s)
			elif _load_confirm_open:
				_build_load_confirm_body(font, s)
			else:
				_build_coursebot_body(font, s)


func _build_style_body(s: float) -> void:
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_body.add_child(center)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", int(round(14.0 * s)))
	grid.add_theme_constant_override("v_separation", int(round(12.0 * s)))
	center.add_child(grid)

	var current_style: int = int(G.apariencia)
	for index: int in STYLE_TEXTURES.size():
		var selected: bool = index == current_style
		var btn: HdSvgButton = HdSvgButton.new()
		btn.name = "StyleCard%d" % index
		btn.texture_background = STYLE_BTN_BG_PRESSED if selected else STYLE_BTN_BG
		btn.texture_background_hover = STYLE_BTN_BG_PRESSED
		btn.texture_background_pressed = STYLE_BTN_BG_PRESSED
		btn.texture_normal = STYLE_TEXTURES[index]
		btn.custom_minimum_size = Vector2(150.0, 79.0) * s
		btn.pressed.connect(func() -> void:
			visual_transition_requested.emit()
			HdEditorBridge.set_game_style(index)
			close_popout()
		)
		grid.add_child(btn)


func _build_theme_body(s: float) -> void:
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_body.add_child(center)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", int(round(10.0 * s)))
	grid.add_theme_constant_override("v_separation", int(round(8.0 * s)))
	center.add_child(grid)

	var is_night: bool = G.modo_noche == 1.0
	for theme_id: String in HdEditorBridge.THEME_ORDER:
		var asset_key: String = HdEditorBridge.theme_asset_key(theme_id, is_night)
		var tex: Texture2D = _theme_long_textures.get(asset_key)
		var selected: bool = G.bg_level == theme_id
		var btn: HdSvgButton = HdSvgButton.new()
		btn.name = "ThemeCard_%s" % theme_id
		btn.texture_background = LONG_BTN_BG_PRESSED if selected else LONG_BTN_BG
		btn.texture_background_hover = LONG_BTN_BG_PRESSED
		btn.texture_background_pressed = LONG_BTN_BG_PRESSED
		btn.texture_normal = tex
		btn.custom_minimum_size = Vector2(117.0, 66.0) * s
		btn.pressed.connect(func() -> void:
			visual_transition_requested.emit()
			HdEditorBridge.set_theme(theme_id)
			close_popout()
		)
		grid.add_child(btn)
		btn.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func _build_time_body(font: Font, s: float) -> void:
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_body.add_child(center)

	var dial_col: VBoxContainer = VBoxContainer.new()
	dial_col.alignment = BoxContainer.ALIGNMENT_CENTER
	dial_col.add_theme_constant_override("separation", int(round(8.0 * s)))
	center.add_child(dial_col)

	var mascot: TextureRect = TextureRect.new()
	mascot.texture = TIME_SQUAT_TEX if _squat_timer > 0.0 else TIME_STAND_TEX
	mascot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mascot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mascot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mascot.custom_minimum_size = Vector2(48.0, 84.0) * s
	dial_col.add_child(mascot)

	var up_btn: HdSvgButton = HdSvgButton.new()
	up_btn.name = "TimeUpButton"
	up_btn.texture_normal = TIME_ARROW_TEX
	up_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	up_btn.custom_minimum_size = Vector2(44.0, 38.0) * s
	up_btn.pressed.connect(func() -> void:
		_time_preview = clampi(_time_preview + 10, 10, 500)
		_squat_timer = 0.16
		HdEditorBridge.adjust_time(10)
		_rebuild_body()
	)
	dial_col.add_child(up_btn)

	var digits_row: HBoxContainer = HBoxContainer.new()
	digits_row.alignment = BoxContainer.ALIGNMENT_CENTER
	digits_row.add_theme_constant_override("separation", int(round(4.0 * s)))
	dial_col.add_child(digits_row)

	var text_digits: String = str(clampi(_time_preview, 10, 500))
	for i: int in text_digits.length():
		var d_idx: int = clampi(int(text_digits[i]), 0, 9)
		var digit_rect: TextureRect = TextureRect.new()
		digit_rect.name = "TimePanelDigit%d" % i
		digit_rect.texture = _panel_digits[d_idx]
		digit_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		digit_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		digit_rect.custom_minimum_size = Vector2(28.0, 42.0) * s
		digits_row.add_child(digit_rect)

	var down_btn: HdSvgButton = HdSvgButton.new()
	down_btn.name = "TimeDownButton"
	down_btn.texture_normal = TIME_ARROW_TEX
	down_btn.flip_v = true
	down_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	down_btn.custom_minimum_size = Vector2(44.0, 38.0) * s
	down_btn.pressed.connect(func() -> void:
		_time_preview = clampi(_time_preview - 10, 10, 500)
		_squat_timer = 0.16
		HdEditorBridge.adjust_time(-10)
		_rebuild_body()
	)
	dial_col.add_child(down_btn)

	var ok_btn: Button = _make_pill_ok_button("TimeOkButton", Locale.tr_key(&"editor.clear_ok"), font, s, close_popout)
	ok_btn.custom_minimum_size = Vector2(130.0, 38.0) * s
	ok_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	dial_col.add_child(ok_btn)


func _build_autoscroll_body(font: Font, s: float) -> void:
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", int(round(8.0 * s)))
	_body.add_child(vbox)

	var current_speed: int = clampi(int(G.autoavance), 0, 3)
	for i: int in 4:
		var row_btn: Button = Button.new()
		row_btn.name = "AutoscrollOption%d" % i
		row_btn.custom_minimum_size = Vector2(280.0, 48.0) * s
		row_btn.mouse_filter = Control.MOUSE_FILTER_STOP
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color("#fde8a8") if i == current_speed else Color.WHITE
		style.border_color = COLOR_CONNECTOR if i == current_speed else Color("#c2b8b0")
		style.set_border_width_all(3 if i == current_speed else 1)
		style.set_corner_radius_all(8)
		row_btn.add_theme_stylebox_override("normal", style)
		row_btn.add_theme_stylebox_override("hover", style)
		row_btn.add_theme_stylebox_override("pressed", style)
		row_btn.pressed.connect(func() -> void:
			HdEditorBridge.set_autoscroll(i)
			close_popout()
		)
		vbox.add_child(row_btn)

		var row_content: HBoxContainer = HBoxContainer.new()
		row_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_content.add_theme_constant_override("separation", int(round(8.0 * s)))
		row_btn.add_child(row_content)

		var icon: _AutoscrollStripIcon = _AutoscrollStripIcon.new()
		icon.strip_texture = AUTOSCROLL_TEXTURES[i]
		icon.split_half = (i == 1)
		icon.custom_minimum_size = Vector2(116.0, 42.0) * s
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_content.add_child(icon)

		var lbl: Label = Label.new()
		lbl.text = str(Locale.by_legacy_id(39 + i))
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_override("font", font)
		lbl.add_theme_font_size_override("font_size", maxi(13, int(round(17.0 * s))))
		lbl.add_theme_color_override("font_color", HdUiFonts.MAROON)
		row_content.add_child(lbl)


func _build_clear_condition_body(font: Font, s: float) -> void:
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", int(round(10.0 * s)))
	_body.add_child(vbox)

	var active_text: String = str(Locale.by_legacy_id(165))
	if G.condiciones == 1.0:
		active_text = str(Locale.by_legacy_id(46 + clampi(int(G.condiciones_count), 0, 3))).replace("#", " ")

	var status_row: HBoxContainer = HBoxContainer.new()
	status_row.alignment = BoxContainer.ALIGNMENT_CENTER
	status_row.add_theme_constant_override("separation", int(round(20.0 * s)))
	vbox.add_child(status_row)

	var status_key: Label = Label.new()
	status_key.text = Locale.tr_key(&"editor.clear_current")
	status_key.add_theme_font_override("font", font)
	status_key.add_theme_font_size_override("font_size", maxi(12, int(round(14.0 * s))))
	status_key.add_theme_color_override("font_color", Color("#55504d"))
	status_row.add_child(status_key)

	var status_val: Label = Label.new()
	status_val.text = active_text
	status_val.add_theme_font_override("font", font)
	status_val.add_theme_font_size_override("font_size", maxi(12, int(round(14.0 * s))))
	status_val.add_theme_color_override("font_color", Color("#332f2d"))
	status_row.add_child(status_val)

	# 4 SMM2 tabs row: Actions (active), Parts (disabled), Status (disabled), Delete
	var tabs_row: HBoxContainer = HBoxContainer.new()
	tabs_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs_row.add_theme_constant_override("separation", int(round(6.0 * s)))
	vbox.add_child(tabs_row)

	tabs_row.add_child(_make_clear_tab(str(Locale.by_legacy_id(43)), true, false, font, s, Callable()))
	tabs_row.add_child(_make_clear_tab(str(Locale.by_legacy_id(44)), false, true, font, s, Callable()))
	tabs_row.add_child(_make_clear_tab(str(Locale.by_legacy_id(45)), false, true, font, s, Callable()))

	var del_btn: Button = _make_clear_tab(Locale.tr_key(&"editor.clear_delete"), false, G.condiciones == 0.0, font, s, func() -> void:
		HdEditorBridge.clear_clear_condition()
		close_popout()
	)
	del_btn.name = "ClearConditionDeleteButton"
	tabs_row.add_child(del_btn)

	# Warm brown-grey selector panel matching SMM2 left-card / right-description layout
	var selector_panel: PanelContainer = PanelContainer.new()
	selector_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sp_style: StyleBoxFlat = StyleBoxFlat.new()
	sp_style.bg_color = COLOR_CLEAR_BODY
	sp_style.set_corner_radius_all(6)
	sp_style.set_content_margin_all(14.0 * s)
	selector_panel.add_theme_stylebox_override("panel", sp_style)
	vbox.add_child(selector_panel)

	var split_row: HBoxContainer = HBoxContainer.new()
	split_row.add_theme_constant_override("separation", int(round(18.0 * s)))
	selector_panel.add_child(split_row)

	# Left column: up arrow, preview badge, down arrow, plus 4 compact option pills
	var left_col: VBoxContainer = VBoxContainer.new()
	left_col.alignment = BoxContainer.ALIGNMENT_CENTER
	left_col.add_theme_constant_override("separation", int(round(6.0 * s)))
	split_row.add_child(left_col)

	var prev_btn: HdSvgButton = HdSvgButton.new()
	prev_btn.name = "PrevConditionButton"
	prev_btn.texture_normal = TIME_ARROW_TEX
	prev_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	prev_btn.custom_minimum_size = Vector2(36.0, 28.0) * s
	prev_btn.pressed.connect(func() -> void: _step_clear_condition(-1))
	left_col.add_child(prev_btn)

	var preview_card: PanelContainer = PanelContainer.new()
	preview_card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	preview_card.custom_minimum_size = Vector2(88.0, 88.0) * s
	var pc_style: StyleBoxFlat = StyleBoxFlat.new()
	pc_style.bg_color = Color("#58b0f0")
	pc_style.border_color = Color.WHITE
	pc_style.set_border_width_all(3)
	pc_style.set_corner_radius_all(10)
	preview_card.add_theme_stylebox_override("panel", pc_style)
	left_col.add_child(preview_card)

	var preview_num: Label = Label.new()
	preview_num.text = "#%d" % (_pending_clear_idx + 1)
	preview_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	preview_num.add_theme_font_override("font", font)
	preview_num.add_theme_font_size_override("font_size", maxi(18, int(round(26.0 * s))))
	preview_num.add_theme_color_override("font_color", HdUiFonts.WHITE)
	preview_card.add_child(preview_num)

	var next_btn: HdSvgButton = HdSvgButton.new()
	next_btn.name = "NextConditionButton"
	next_btn.texture_normal = TIME_ARROW_TEX
	next_btn.flip_v = true
	next_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	next_btn.custom_minimum_size = Vector2(36.0, 28.0) * s
	next_btn.pressed.connect(func() -> void: _step_clear_condition(1))
	left_col.add_child(next_btn)

	var dots_row: HBoxContainer = HBoxContainer.new()
	dots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dots_row.add_theme_constant_override("separation", int(round(4.0 * s)))
	left_col.add_child(dots_row)

	for i: int in 4:
		var allowed: bool = i != 2 or HdEditorBridge.clear_condition_water_available()
		var dot_btn: Button = Button.new()
		dot_btn.name = "ClearConditionOption%d" % i
		dot_btn.disabled = not allowed
		dot_btn.text = str(i + 1)
		dot_btn.custom_minimum_size = Vector2(26.0, 24.0) * s
		dot_btn.add_theme_font_override("font", font)
		dot_btn.add_theme_font_size_override("font_size", maxi(10, int(round(12.0 * s))))
		dot_btn.add_theme_color_override("font_color", HdUiFonts.MAROON if _pending_clear_idx == i else HdUiFonts.WHITE)
		var dt_style: StyleBoxFlat = StyleBoxFlat.new()
		dt_style.bg_color = Color.WHITE if _pending_clear_idx == i else Color("#6e5955")
		dt_style.set_corner_radius_all(6)
		dot_btn.add_theme_stylebox_override("normal", dt_style)
		dot_btn.add_theme_stylebox_override("hover", dt_style)
		dot_btn.pressed.connect(func() -> void:
			_pending_clear_idx = i
			_rebuild_body()
		)
		dots_row.add_child(dot_btn)

	# Right column: large centered description + white pill OK button
	var right_col: VBoxContainer = VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.alignment = BoxContainer.ALIGNMENT_CENTER
	right_col.add_theme_constant_override("separation", int(round(18.0 * s)))
	split_row.add_child(right_col)

	var desc_lbl: Label = Label.new()
	desc_lbl.name = "ClearConditionDescription"
	desc_lbl.text = str(Locale.by_legacy_id(46 + _pending_clear_idx)).replace("#", "\n")
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.add_theme_font_override("font", font)
	desc_lbl.add_theme_font_size_override("font_size", maxi(14, int(round(19.0 * s))))
	desc_lbl.add_theme_color_override("font_color", HdUiFonts.WHITE)
	right_col.add_child(desc_lbl)

	var ok_btn: Button = _make_pill_ok_button("ClearConditionOkButton", Locale.tr_key(&"editor.clear_ok"), font, s, func() -> void:
		HdEditorBridge.set_clear_condition(_pending_clear_idx)
		close_popout()
	)
	ok_btn.custom_minimum_size = Vector2(150.0, 40.0) * s
	ok_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	right_col.add_child(ok_btn)


func _step_clear_condition(step: int) -> void:
	var next_idx: int = (_pending_clear_idx + step + 4) % 4
	if next_idx == 2 and not HdEditorBridge.clear_condition_water_available():
		next_idx = (next_idx + step + 4) % 4
	_pending_clear_idx = next_idx
	_rebuild_body()


func _make_pill_ok_button(node_name: String, caption: String, font: Font, s: float, callback: Callable) -> Button:
	var btn: Button = Button.new()
	btn.name = node_name
	btn.text = caption
	btn.add_theme_font_override("font", font)
	btn.add_theme_font_size_override("font_size", maxi(13, int(round(16.0 * s))))
	btn.add_theme_color_override("font_color", HdUiFonts.MAROON)
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color.WHITE
	st.set_corner_radius_all(18)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", st)
	btn.add_theme_stylebox_override("pressed", st)
	btn.pressed.connect(callback)
	return btn


func _make_clear_tab(caption: String, active_tab: bool, is_disabled: bool, font: Font, s: float, callback: Callable) -> Button:
	var btn: Button = Button.new()
	btn.text = caption
	btn.disabled = is_disabled
	btn.custom_minimum_size = Vector2(126.0, 32.0) * s
	btn.add_theme_font_override("font", font)
	btn.add_theme_font_size_override("font_size", maxi(11, int(round(14.0 * s))))
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = COLOR_CONNECTOR if active_tab else (Color("#cfcfcf") if is_disabled else Color.WHITE)
	st.set_corner_radius_all(6)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", st)
	btn.add_theme_stylebox_override("disabled", st)
	btn.add_theme_color_override("font_color", HdUiFonts.WHITE if active_tab else HdUiFonts.MAROON)
	btn.add_theme_color_override("font_disabled_color", Color("#9a9a9a"))
	if callback.is_valid():
		btn.pressed.connect(callback)
	return btn


func _build_coursebot_body(font: Font, s: float) -> void:
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", int(round(10.0 * s)))
	_body.add_child(vbox)

	var has_existing: bool = not G.editor.save_filename.is_empty()

	var save_new: HdSvgButton = HdSvgButton.new()
	save_new.name = "SaveAsNewButton"
	save_new.texture_normal = SAVE_TEX
	save_new.custom_minimum_size = Vector2(360.0, 102.0) * s
	save_new.pressed.connect(func() -> void:
		_save_dialog_open = true
		GM.set_ui_modal_blocked(true)
		_rebuild_body()
		_layout_popout(HdUiFonts.canvas_rect(self))
	)
	_attach_coursebot_caption(save_new, Locale.tr_key(&"editor.save_new"), font, s, Color("#c73d47"), true)
	vbox.add_child(save_new)

	var save_changes: HdSvgButton = HdSvgButton.new()
	save_changes.name = "SaveChangesButton"
	save_changes.texture_normal = SAVE_TEX if has_existing else SAVE_DISABLED_TEX
	save_changes.disabled = not has_existing
	save_changes.custom_minimum_size = Vector2(360.0, 74.0) * s
	save_changes.pressed.connect(func() -> void:
		HdEditorBridge.save_course("", "", -1, -1, false, func(err: String) -> void:
			if err.is_empty():
				status_toast.emit(str(Locale.by_legacy_id(95)))
				close_popout()
			else:
				status_toast.emit(err)
		)
	)
	_attach_coursebot_caption(save_changes, Locale.tr_key(&"editor.save_changes"), font, s, Color("#c73d47") if has_existing else Color("#8f8f8f"), true)
	vbox.add_child(save_changes)

	var load_btn: HdSvgButton = HdSvgButton.new()
	load_btn.name = "LoadCourseButton"
	load_btn.texture_normal = LOAD_TEX
	load_btn.custom_minimum_size = Vector2(360.0, 54.0) * s
	load_btn.pressed.connect(func() -> void:
		_load_confirm_open = true
		_rebuild_body()
		_layout_popout(HdUiFonts.canvas_rect(self))
	)
	_attach_coursebot_caption(load_btn, Locale.tr_key(&"editor.load_course"), font, s, Color("#3e98ba"), false)
	vbox.add_child(load_btn)


func _build_load_confirm_body(font: Font, s: float) -> void:
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", int(round(16.0 * s)))
	_body.add_child(vbox)

	var msg: Label = Label.new()
	msg.text = Locale.tr_key(&"editor.load_confirm")
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.add_theme_font_override("font", font)
	msg.add_theme_font_size_override("font_size", maxi(13, int(round(16.0 * s))))
	msg.add_theme_color_override("font_color", HdUiFonts.MAROON)
	vbox.add_child(msg)

	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", int(round(16.0 * s)))
	vbox.add_child(row)

	var cancel_btn: Button = Button.new()
	cancel_btn.name = "LoadCancelButton"
	cancel_btn.text = Locale.tr_key(&"editor.cancel")
	cancel_btn.custom_minimum_size = Vector2(110.0, 38.0) * s
	cancel_btn.add_theme_font_override("font", font)
	cancel_btn.pressed.connect(func() -> void:
		_load_confirm_open = false
		_rebuild_body()
		_layout_popout(HdUiFonts.canvas_rect(self))
	)
	row.add_child(cancel_btn)

	var ok_btn: Button = Button.new()
	ok_btn.name = "LoadConfirmButton"
	ok_btn.text = Locale.tr_key(&"editor.confirm")
	ok_btn.custom_minimum_size = Vector2(110.0, 38.0) * s
	ok_btn.add_theme_font_override("font", font)
	ok_btn.pressed.connect(func() -> void:
		close_popout()
		HdEditorBridge.open_coursebot_load()
	)
	row.add_child(ok_btn)


func _build_save_dialog_body(font: Font, s: float) -> void:
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", int(round(8.0 * s)))
	_body.add_child(vbox)

	_title_input = LineEdit.new()
	_title_input.name = "SaveTitleInput"
	_title_input.placeholder_text = Locale.tr_key(&"editor.save_title_placeholder")
	_title_input.add_theme_font_override("font", font)
	_title_input.add_theme_font_size_override("font_size", maxi(12, int(round(15.0 * s))))
	vbox.add_child(_title_input)

	_desc_input = LineEdit.new()
	_desc_input.name = "SaveDescInput"
	_desc_input.placeholder_text = Locale.tr_key(&"editor.save_desc_placeholder")
	_desc_input.text = G.editor.description
	_desc_input.add_theme_font_override("font", font)
	_desc_input.add_theme_font_size_override("font_size", maxi(12, int(round(14.0 * s))))
	vbox.add_child(_desc_input)

	var tag_hint: Label = Label.new()
	tag_hint.text = Locale.tr_key(&"editor.save_tags_hint")
	tag_hint.add_theme_font_override("font", font)
	tag_hint.add_theme_font_size_override("font_size", maxi(11, int(round(13.0 * s))))
	tag_hint.add_theme_color_override("font_color", HdUiFonts.MAROON)
	vbox.add_child(tag_hint)

	var tag_grid: GridContainer = GridContainer.new()
	tag_grid.columns = 3
	tag_grid.add_theme_constant_override("h_separation", int(round(6.0 * s)))
	tag_grid.add_theme_constant_override("v_separation", int(round(6.0 * s)))
	vbox.add_child(tag_grid)

	for tag_idx: int in 15:
		var t_btn: Button = Button.new()
		t_btn.name = "SaveTag%d" % tag_idx
		t_btn.toggle_mode = true
		t_btn.button_pressed = tag_idx in _selected_tags
		t_btn.text = HdCoursebotStamps.tag_label(tag_idx)
		t_btn.add_theme_font_override("font", font)
		t_btn.add_theme_font_size_override("font_size", maxi(10, int(round(12.0 * s))))
		t_btn.pressed.connect(_on_tag_toggled.bind(tag_idx))
		_tag_buttons.append(t_btn)
		tag_grid.add_child(t_btn)

	_save_error_label = Label.new()
	_save_error_label.name = "SaveErrorLabel"
	_save_error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_save_error_label.add_theme_font_override("font", font)
	_save_error_label.add_theme_font_size_override("font_size", maxi(11, int(round(13.0 * s))))
	_save_error_label.add_theme_color_override("font_color", Color("#b42020"))
	vbox.add_child(_save_error_label)

	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", int(round(10.0 * s)))
	vbox.add_child(row)

	var cancel_btn: Button = Button.new()
	cancel_btn.name = "SaveCancelButton"
	cancel_btn.text = Locale.tr_key(&"editor.cancel")
	cancel_btn.custom_minimum_size = Vector2(96.0, 34.0) * s
	cancel_btn.add_theme_font_override("font", font)
	cancel_btn.pressed.connect(func() -> void:
		_save_dialog_open = false
		GM.set_ui_modal_blocked(false)
		_rebuild_body()
		_layout_popout(HdUiFonts.canvas_rect(self))
	)
	row.add_child(cancel_btn)

	var confirm_btn: Button = Button.new()
	confirm_btn.name = "SaveConfirmButton"
	confirm_btn.text = Locale.tr_key(&"editor.confirm")
	confirm_btn.custom_minimum_size = Vector2(96.0, 34.0) * s
	confirm_btn.add_theme_font_override("font", font)
	confirm_btn.pressed.connect(_on_save_confirm)
	row.add_child(confirm_btn)


func _on_tag_toggled(tag_idx: int) -> void:
	if tag_idx in _selected_tags:
		_selected_tags.erase(tag_idx)
	else:
		if _selected_tags.size() >= 2:
			_selected_tags.pop_front()
		_selected_tags.append(tag_idx)
	for i: int in _tag_buttons.size():
		_tag_buttons[i].set_pressed_no_signal(i in _selected_tags)


func _on_save_confirm() -> void:
	var title_text: String = _title_input.text if _title_input != null else ""
	var desc_text: String = _desc_input.text if _desc_input != null else ""
	var tag1: int = _selected_tags[0] if _selected_tags.size() >= 1 else -1
	var tag2: int = _selected_tags[1] if _selected_tags.size() >= 2 else -1
	HdEditorBridge.save_course(title_text, desc_text, tag1, tag2, true, func(err: String) -> void:
		if err.is_empty():
			status_toast.emit(str(Locale.by_legacy_id(90)))
			close_popout()
		elif is_instance_valid(_save_error_label):
			_save_error_label.text = err
	)


func _attach_coursebot_caption(parent_btn: Control, caption: String, font: Font, s: float, color: Color, has_thumbnail: bool) -> void:
	var lbl: Label = Label.new()
	lbl.text = caption
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl.offset_left = 32.0 * s
	lbl.offset_right = -160.0 * s if has_thumbnail else -20.0 * s
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", font)
	lbl.add_theme_font_size_override("font_size", maxi(13, int(round(17.0 * s))))
	lbl.add_theme_color_override("font_color", color)
	parent_btn.add_child(lbl)


func _layout_popout(canvas: Rect2) -> void:
	_last_canvas = canvas
	if not visible:
		return
	var s: float = HdUiFonts.ui_scale(canvas)
	var card_size: Vector2 = Vector2(392.0, 280.0) * s
	var is_right_side: bool = _active_kind == "coursebot"
	match _active_kind:
		"style":
			card_size = Vector2(392.0, 280.0) * s
		"theme":
			card_size = Vector2(416.0, 452.0) * s
		"time":
			card_size = Vector2(270.0, 356.0) * s
		"autoscroll":
			card_size = Vector2(330.0, 286.0) * s
		"clear_condition":
			card_size = Vector2(640.0, 384.0) * s
		"coursebot":
			card_size = Vector2(440.0, 390.0) * s if _save_dialog_open else Vector2(410.0, 326.0) * s
	card_size.x = minf(card_size.x, canvas.size.x - 190.0 * s)
	card_size.y = minf(card_size.y, canvas.size.y - 96.0 * s)

	var top_limit: float = canvas.position.y + 82.0 * s
	var bottom_limit: float = canvas.end.y - 12.0 * s - card_size.y
	var anchor_y: float = canvas.position.y + canvas.size.y * _anchor_y_norm - card_size.y * 0.35
	var pos_y: float = clampf(anchor_y, top_limit, maxf(top_limit, bottom_limit))
	if _active_kind in ["style", "theme"]:
		pos_y = top_limit
	elif _active_kind == "coursebot":
		pos_y = canvas.position.y + 150.0 * s
	var pos_x: float = (canvas.end.x - 88.0 * s - card_size.x) if is_right_side else (canvas.position.x + 168.0 * s)

	_card.position = Vector2(pos_x, pos_y)
	_card.size = card_size
	_close_btn.custom_minimum_size = Vector2(36.0, 36.0) * s


func _play_open_slide() -> void:
	if _slide_tween != null:
		_slide_tween.kill()
	var s: float = HdUiFonts.ui_scale(_last_canvas)
	var target_x: float = _card.position.x
	var offset: float = 28.0 * s if _active_kind == "coursebot" else -28.0 * s
	_card.position.x = target_x + offset
	_card.modulate.a = 0.0
	_slide_tween = create_tween()
	_slide_tween.set_parallel(true)
	_slide_tween.tween_property(_card, "position:x", target_x, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_slide_tween.tween_property(_card, "modulate:a", 1.0, 0.12)


class _AutoscrollStripIcon extends Control:
	var strip_texture: Texture2D = null
	var split_half: bool = false

	func _draw() -> void:
		if strip_texture == null:
			return
		var tex_size: Vector2 = strip_texture.get_size()
		var src_h: float = tex_size.y * 0.5 if split_half else tex_size.y
		var src_rect: Rect2 = Rect2(0.0, 0.0, tex_size.x, src_h)
		var fit: float = minf(size.x / tex_size.x, size.y / src_h)
		var dst_size: Vector2 = Vector2(tex_size.x, src_h) * fit
		var dst_pos: Vector2 = (size - dst_size) * 0.5
		draw_texture_rect_region(strip_texture, Rect2(dst_pos, dst_size), src_rect)
