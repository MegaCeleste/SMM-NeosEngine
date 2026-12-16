class_name HdMainMenu
extends Control
## SMM2-style slide-out main menu drawer with localized banners, mode cards and info sheets.

signal closed

const CLOSE_TEX: Texture2D = preload("res://ui/assets/common/btn_close.svg")
const EDITOR_TEX: Texture2D = preload("res://ui/assets/main_menu/btn_editor.svg")
const EDITOR_PRESSED_TEX: Texture2D = preload("res://ui/assets/main_menu/btn_editor_pressed.svg")
const COURSEBOT_TEX: Texture2D = preload("res://ui/assets/main_menu/btn_coursebot.svg")
const COURSEBOT_PRESSED_TEX: Texture2D = preload("res://ui/assets/main_menu/btn_coursebot_pressed.svg")
const ONLINE_TEX: Texture2D = preload("res://ui/assets/main_menu/btn_online.svg")
const ONLINE_PRESSED_TEX: Texture2D = preload("res://ui/assets/main_menu/btn_online_pressed.svg")
const ENDLESS_TEX: Texture2D = preload("res://ui/assets/main_menu/btn_endless.svg")
const ENDLESS_PRESSED_TEX: Texture2D = preload("res://ui/assets/main_menu/btn_endless_pressed.svg")
const MINI_SETTINGS_TEX: Texture2D = preload("res://ui/assets/main_menu/btn_mini_settings.svg")
const MINI_TITLE_TEX: Texture2D = preload("res://ui/assets/main_menu/btn_mini_title.svg")
const MINI_DISCLAIMER_TEX: Texture2D = preload("res://ui/assets/main_menu/btn_mini_disclaimer.svg")
const MINI_HELP_TEX: Texture2D = preload("res://ui/assets/main_menu/btn_mini_help.svg")
const MINI_LOGOUT_TEX: Texture2D = preload("res://ui/assets/main_menu/btn_mini_logout.svg")

var _backdrop: ColorRect
var _drawer: PanelContainer
var _title_banner: TextureRect
var _close_button: HdSvgButton
var _editor_card: HdModeCardButton
var _coursebot_card: HdModeCardButton
var _online_card: HdModeCardButton
var _endless_card: HdModeCardButton
var _settings_mini: HdSvgButton
var _title_mini: HdSvgButton
var _disclaimer_mini: HdSvgButton
var _help_mini: HdSvgButton
var _logout_mini: HdSvgButton
var _notice_label: Label
var _info_panel: PanelContainer
var _info_title: Label
var _info_body: Label
var _info_close: Button
var _info_mode: String = ""
var _drawer_style: StyleBoxFlat
var _drawer_box: VBoxContainer
var _mini_row: HBoxContainer
var _last_canvas: Rect2
var _slide_tween: Tween
var _notice_tween: Tween


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	G.config.language_changed.connect(_refresh_localization)
	resized.connect(_layout_drawer)
	_refresh_localization()
	_layout_drawer()
	_play_open_animation()


func _process(_delta: float) -> void:
	var canvas: Rect2 = HdUiFonts.canvas_rect(self)
	if not canvas.is_equal_approx(_last_canvas):
		_layout_drawer()


func _exit_tree() -> void:
	if G.config.language_changed.is_connected(_refresh_localization):
		G.config.language_changed.disconnect(_refresh_localization)
	_kill_tweens()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _info_panel.visible:
			_close_info()
		else:
			_dismiss()


func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.color = Color(0.04, 0.05, 0.09, 0.54)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.gui_input.connect(_on_backdrop_input)
	add_child(_backdrop)

	_drawer = PanelContainer.new()
	_drawer.mouse_filter = Control.MOUSE_FILTER_STOP
	_drawer_style = StyleBoxFlat.new()
	_drawer_style.bg_color = HdUiFonts.YELLOW
	_drawer_style.corner_radius_top_left = 20
	_drawer_style.corner_radius_bottom_left = 20
	_drawer.add_theme_stylebox_override("panel", _drawer_style)
	add_child(_drawer)

	_drawer_box = VBoxContainer.new()
	_drawer.add_child(_drawer_box)

	var header: HBoxContainer = HBoxContainer.new()
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	_drawer_box.add_child(header)

	_title_banner = TextureRect.new()
	_title_banner.name = "TitleBanner"
	_title_banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_title_banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_title_banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_banner.custom_minimum_size = Vector2(220.0, 42.0)
	_title_banner.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	header.add_child(_title_banner)

	_close_button = HdSvgButton.new()
	_close_button.name = "CloseButton"
	_close_button.texture_normal = CLOSE_TEX
	_close_button.custom_minimum_size = Vector2(46.0, 50.0)
	_close_button.pressed.connect(_dismiss)
	header.add_child(_close_button)

	_editor_card = _make_card("EditorCard", EDITOR_TEX, EDITOR_PRESSED_TEX, _on_editor_pressed)
	_editor_card.disabled = GM.room == A.rm_editor
	_drawer_box.add_child(_editor_card)

	_coursebot_card = _make_card("CoursebotCard", COURSEBOT_TEX, COURSEBOT_PRESSED_TEX, _on_coursebot_pressed)
	_coursebot_card.disabled = GM.room == A.rm_guardabot
	_drawer_box.add_child(_coursebot_card)

	_online_card = _make_card("OnlineCard", ONLINE_TEX, ONLINE_PRESSED_TEX, _on_online_pressed)
	_drawer_box.add_child(_online_card)

	_endless_card = _make_card("EndlessCard", ENDLESS_TEX, ENDLESS_PRESSED_TEX, _on_endless_pressed)
	_drawer_box.add_child(_endless_card)

	_notice_label = Label.new()
	_notice_label.name = "OfflineNotice"
	_notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice_label.add_theme_stylebox_override("normal", HdUiFonts.capsule_style(Color("#5d1c1c"), 10))
	_notice_label.add_theme_color_override("font_color", HdUiFonts.WHITE)
	_notice_label.hide()
	_drawer_box.add_child(_notice_label)

	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drawer_box.add_child(spacer)

	_mini_row = HBoxContainer.new()
	_mini_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mini_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_drawer_box.add_child(_mini_row)

	_settings_mini = _make_mini("SettingsMiniButton", MINI_SETTINGS_TEX, _on_settings_pressed)
	_mini_row.add_child(_settings_mini)
	_title_mini = _make_mini("TitleMiniButton", MINI_TITLE_TEX, _on_title_pressed)
	_mini_row.add_child(_title_mini)
	_disclaimer_mini = _make_mini("DisclaimerMiniButton", MINI_DISCLAIMER_TEX, _toggle_info.bind("disclaimer"))
	_mini_row.add_child(_disclaimer_mini)
	_help_mini = _make_mini("HelpMiniButton", MINI_HELP_TEX, _toggle_info.bind("help"))
	_mini_row.add_child(_help_mini)
	_logout_mini = _make_mini("LogoutMiniButton", MINI_LOGOUT_TEX, _show_offline_notice)
	_logout_mini.modulate = Color(1.0, 1.0, 1.0, 0.55)
	_mini_row.add_child(_logout_mini)

	_build_info_sheet()


func _build_info_sheet() -> void:
	_info_panel = PanelContainer.new()
	_info_panel.name = "InfoSheet"
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("#fffdf5")
	style.border_color = HdUiFonts.MAROON
	style.set_border_width_all(3)
	style.set_corner_radius_all(16)
	style.content_margin_left = 22.0
	style.content_margin_right = 22.0
	style.content_margin_top = 18.0
	style.content_margin_bottom = 18.0
	_info_panel.add_theme_stylebox_override("panel", style)
	_info_panel.hide()
	add_child(_info_panel)

	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_info_panel.add_child(box)

	_info_title = Label.new()
	_info_title.add_theme_color_override("font_color", HdUiFonts.MAROON)
	_info_title.add_theme_font_size_override("font_size", 22)
	box.add_child(_info_title)

	_info_body = Label.new()
	_info_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_info_body.add_theme_color_override("font_color", Color("#2f2323"))
	_info_body.add_theme_font_size_override("font_size", 16)
	box.add_child(_info_body)

	_info_close = Button.new()
	_info_close.custom_minimum_size = Vector2(120.0, 38.0)
	_info_close.size_flags_horizontal = Control.SIZE_SHRINK_END
	_info_close.pressed.connect(_close_info)
	box.add_child(_info_close)


func _make_card(card_name: String, normal: Texture2D, pressed_tex: Texture2D, callback: Callable) -> HdModeCardButton:
	var card: HdModeCardButton = HdModeCardButton.new()
	card.name = card_name
	card.texture_normal = normal
	card.texture_pressed = pressed_tex
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	card.pressed.connect(callback)
	return card


func _make_mini(btn_name: String, tex: Texture2D, callback: Callable) -> HdSvgButton:
	var button: HdSvgButton = HdSvgButton.new()
	button.name = btn_name
	button.texture_normal = tex
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(callback)
	return button


func _refresh_localization() -> void:
	var font: Font = HdUiFonts.for_locale()
	_title_banner.texture = HdLocaleAssets.texture("main_menu", "title")
	_editor_card.caption = str(Locale.by_legacy_id(12))
	_coursebot_card.caption = str(Locale.by_legacy_id(15))
	_online_card.caption = str(Locale.by_legacy_id(14))
	_online_card.badge = ""
	_endless_card.caption = str(Locale.by_legacy_id(13))
	_endless_card.badge = ""
	_notice_label.text = Locale.tr_key(&"title.offline_notice")
	_notice_label.add_theme_font_override("font", font)
	_notice_label.add_theme_font_size_override("font_size", 14)
	_info_title.add_theme_font_override("font", font)
	_info_body.add_theme_font_override("font", font)
	_info_close.text = Locale.tr_key(&"main_menu.close")
	_info_close.add_theme_font_override("font", font)
	if _info_panel.visible:
		_populate_info(_info_mode)


func _layout_drawer() -> void:
	var canvas: Rect2 = HdUiFonts.canvas_rect(self)
	_last_canvas = canvas
	var s: float = HdUiFonts.ui_scale(canvas)
	var drawer_w: float = 520.0 * s
	var pad_x: float = 26.0 * s
	var pad_y: float = 18.0 * s
	_drawer_style.content_margin_left = pad_x
	_drawer_style.content_margin_right = pad_x
	_drawer_style.content_margin_top = pad_y
	_drawer_style.content_margin_bottom = pad_y
	_drawer_style.corner_radius_top_left = int(round(20.0 * s))
	_drawer_style.corner_radius_bottom_left = int(round(20.0 * s))
	_drawer_box.add_theme_constant_override("separation", int(round(12.0 * s)))
	_drawer.position = Vector2(canvas.end.x - drawer_w, canvas.position.y)
	_drawer.size = Vector2(drawer_w, canvas.size.y)

	_title_banner.custom_minimum_size = Vector2(260.0, 44.0) * s
	_close_button.custom_minimum_size = Vector2(48.0, 52.0) * s

	var card_w: float = drawer_w - pad_x * 2.0
	var card_h: float = card_w * (93.0 / 486.0)
	for card: HdModeCardButton in [_editor_card, _coursebot_card, _online_card, _endless_card]:
		card.custom_minimum_size = Vector2(card_w, card_h)

	_mini_row.add_theme_constant_override("separation", int(round(18.0 * s)))
	for mini: HdSvgButton in [_settings_mini, _title_mini, _disclaimer_mini, _help_mini, _logout_mini]:
		mini.custom_minimum_size = Vector2(64.0, 71.0) * s

	_notice_label.add_theme_font_size_override("font_size", maxi(11, int(round(14.0 * s))))
	var info_size: Vector2 = Vector2(minf(460.0 * s, canvas.size.x - 48.0 * s), minf(300.0 * s, canvas.size.y - 48.0 * s))
	_info_panel.size = info_size
	_info_panel.position = canvas.position + (canvas.size - info_size) * 0.5


func _play_open_animation() -> void:
	var target_x: float = _drawer.position.x
	_drawer.position.x = _last_canvas.end.x
	_backdrop.modulate.a = 0.0
	if _slide_tween != null:
		_slide_tween.kill()
	_slide_tween = create_tween()
	_slide_tween.set_parallel(true)
	_slide_tween.tween_property(_drawer, "position:x", target_x, 0.18) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_slide_tween.tween_property(_backdrop, "modulate:a", 1.0, 0.15)


func _on_backdrop_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		_dismiss()


func _on_editor_pressed() -> void:
	_dismiss()
	HdNavigation.go_to_room(A.rm_editor)


func _on_coursebot_pressed() -> void:
	var from_editor: bool = GM.room == A.rm_editor
	_dismiss()
	if from_editor:
		G.editor.opened_from_editor = 1.0
	HdNavigation.go_to_room(A.rm_guardabot)


func _on_settings_pressed() -> void:
	_dismiss()
	NativeUI.show_settings()


func _on_online_pressed() -> void:
	_dismiss()
	NativeUI.show_course_world("hub")


func _on_endless_pressed() -> void:
	_dismiss()
	NativeUI.show_course_world("endless")


func _on_title_pressed() -> void:
	var from_editor: bool = GM.room == A.rm_editor
	_dismiss()
	if GM.room != A.rm_title:
		if from_editor:
			HdNavigation.stop_menu_music()
			GM.run_at_next_tick(func() -> void:
				var reset_owner: GMObject = GM.instance_find(A.obj_creator_jugar_editar, 0)
				if reset_owner == null:
					reset_owner = GM.instance_find(A.obj_persistent, 0)
				if reset_owner != null:
					Scr.scr_init_globals(reset_owner)
				GM.room_goto(A.rm_title)
			)
		else:
			HdNavigation.go_to_room(A.rm_title)


func _toggle_info(mode: String) -> void:
	if _info_panel.visible and _info_mode == mode:
		_close_info()
		return
	_info_mode = mode
	_populate_info(mode)
	_info_panel.show()
	_info_close.grab_focus()


func _populate_info(mode: String) -> void:
	if mode == "disclaimer":
		_info_title.text = Locale.tr_key(&"main_menu.disclaimer_title")
		_info_body.text = str(Locale.by_legacy_id(1)).replace("#", "\n")
	else:
		_info_title.text = Locale.tr_key(&"main_menu.help_title")
		_info_body.text = Locale.tr_key(&"main_menu.help_body")


func _close_info() -> void:
	_info_panel.hide()
	_info_mode = ""


func _show_offline_notice() -> void:
	_notice_label.show()
	_notice_label.modulate.a = 1.0
	if _notice_tween != null:
		_notice_tween.kill()
	_notice_tween = create_tween()
	_notice_tween.tween_interval(1.8)
	_notice_tween.tween_property(_notice_label, "modulate:a", 0.0, 0.3)
	_notice_tween.tween_callback(_notice_label.hide)


func _dismiss() -> void:
	GM.audio_play_sound(A.snd_back, 0.0, false)
	closed.emit()


func _kill_tweens() -> void:
	if _slide_tween != null:
		_slide_tween.kill()
	if _notice_tween != null:
		_notice_tween.kill()
