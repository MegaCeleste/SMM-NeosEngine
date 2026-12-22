class_name HdIntroScreen
extends Control
## Hi-DPI overlay for `A.rm_intro`, tracking the drop-in intro animation and welcome/login screen.

const CALENDAR_TEX: Texture2D = preload("res://ui/assets/intro/calendar.svg")
const PLAY_TEX: Texture2D = preload("res://ui/assets/intro/btn_play.svg")
const PLAY_HOVER_TEX: Texture2D = preload("res://ui/assets/intro/btn_play_hover.svg")
const GLOBE_TEX: Texture2D = preload("res://ui/assets/intro/btn_globe.svg")
const GLOBE_HOVER_TEX: Texture2D = preload("res://ui/assets/intro/btn_globe_hover.svg")
const SETTINGS_TEX: Texture2D = preload("res://ui/assets/intro/btn_settings.svg")
const SETTINGS_HOVER_TEX: Texture2D = preload("res://ui/assets/intro/btn_settings_hover.svg")
const FB_TEX: Texture2D = preload("res://ui/assets/intro/btn_link_facebook.svg")
const FB_HOVER_TEX: Texture2D = preload("res://ui/assets/intro/btn_link_facebook_hover.svg")
const DC_TEX: Texture2D = preload("res://ui/assets/intro/btn_link_discord.svg")
const DC_HOVER_TEX: Texture2D = preload("res://ui/assets/intro/btn_link_discord_hover.svg")
const YT_TEX: Texture2D = preload("res://ui/assets/intro/btn_link_youtube.svg")
const YT_HOVER_TEX: Texture2D = preload("res://ui/assets/intro/btn_link_youtube_hover.svg")
const WEB_TEX: Texture2D = preload("res://ui/assets/intro/btn_link_website.svg")
const WEB_HOVER_TEX: Texture2D = preload("res://ui/assets/intro/btn_link_website_hover.svg")

const URL_FACEBOOK: String = "https://www.facebook.com/groups/488458248636741/?ref=share"
const URL_DISCORD: String = "https://discord.gg/YwpyCfHgSr"
const URL_YOUTUBE: String = "https://youtube.com/@Andoyt951"
const URL_WEBSITE: String = "https://twitter.com/EngineKingdom"

var _logo: HdLogoView
var _calendar_row: HBoxContainer
var _calendar_icon: TextureRect
var _day_label: Label
var _skip_catcher: Control
var _login_layer: Control
var _globe_button: HdSvgButton
var _play_button: HdSvgButton
var _play_label: Label
var _settings_button: HdSvgButton
var _version_label: Label
var _notice_label: Label
var _action_row: HBoxContainer
var _social_row: HBoxContainer
var _last_canvas: Rect2
var _notice_tween: Tween


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	G.config.language_changed.connect(_refresh_localization)
	resized.connect(_layout_ui)
	_refresh_localization()
	_layout_ui()
	_sync_state()


func _exit_tree() -> void:
	if G.config.language_changed.is_connected(_refresh_localization):
		G.config.language_changed.disconnect(_refresh_localization)
	if _notice_tween != null:
		_notice_tween.kill()


func _process(_delta: float) -> void:
	var canvas: Rect2 = HdUiFonts.canvas_rect(self)
	if not canvas.is_equal_approx(_last_canvas):
		_layout_ui()
	_sync_state()


func _build_ui() -> void:
	_skip_catcher = Control.new()
	_skip_catcher.name = "SkipCatcher"
	_skip_catcher.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_skip_catcher.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skip_catcher.gui_input.connect(_on_skip_input)
	add_child(_skip_catcher)

	_logo = HdLogoView.new()
	_logo.name = "LogoView"
	add_child(_logo)

	_calendar_row = HBoxContainer.new()
	_calendar_row.name = "CalendarRow"
	_calendar_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_calendar_row.add_theme_constant_override("separation", 10)
	_calendar_row.hide()
	add_child(_calendar_row)

	_calendar_icon = TextureRect.new()
	_calendar_icon.texture = CALENDAR_TEX
	_calendar_icon.custom_minimum_size = Vector2(39.0, 33.0)
	_calendar_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_calendar_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_calendar_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_calendar_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_calendar_row.add_child(_calendar_icon)

	_day_label = Label.new()
	_day_label.add_theme_color_override("font_color", HdUiFonts.WHITE)
	_day_label.add_theme_color_override("font_shadow_color", HdUiFonts.SHADOW)
	_day_label.add_theme_constant_override("shadow_offset_y", 2)
	_day_label.add_theme_font_size_override("font_size", 22)
	_day_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_calendar_row.add_child(_day_label)

	_login_layer = Control.new()
	_login_layer.name = "LoginLayer"
	_login_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_login_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_login_layer.hide()
	add_child(_login_layer)

	_action_row = HBoxContainer.new()
	_action_row.name = "ActionRow"
	_action_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_action_row.add_theme_constant_override("separation", 14)
	_action_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_login_layer.add_child(_action_row)

	_globe_button = HdSvgButton.new()
	_globe_button.name = "GlobeButton"
	_globe_button.texture_normal = GLOBE_TEX
	_globe_button.texture_hover = GLOBE_HOVER_TEX
	_globe_button.hover_ring = null
	_globe_button.custom_minimum_size = Vector2(60.0, 60.0)
	_globe_button.modulate = Color.WHITE
	_globe_button.pressed.connect(_on_globe_pressed)
	_action_row.add_child(_globe_button)

	_play_button = HdSvgButton.new()
	_play_button.name = "PlayLoginButton"
	_play_button.texture_normal = PLAY_TEX
	_play_button.texture_hover = PLAY_HOVER_TEX
	_play_button.hover_ring = null
	_play_button.custom_minimum_size = Vector2(280.0, 60.0)
	_play_button.pressed.connect(_on_play_pressed)
	_action_row.add_child(_play_button)

	_play_label = Label.new()
	_play_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_play_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_play_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_play_label.add_theme_color_override("font_color", HdUiFonts.WHITE)
	_play_label.add_theme_font_size_override("font_size", 24)
	_play_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play_button.add_child(_play_label)

	_settings_button = HdSvgButton.new()
	_settings_button.name = "IntroSettingsButton"
	_settings_button.texture_normal = SETTINGS_TEX
	_settings_button.texture_hover = SETTINGS_HOVER_TEX
	_settings_button.hover_ring = null
	_settings_button.custom_minimum_size = Vector2(60.0, 60.0)
	_settings_button.pressed.connect(NativeUI.show_settings)
	_action_row.add_child(_settings_button)

	_notice_label = Label.new()
	_notice_label.name = "OfflineNotice"
	_notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice_label.add_theme_stylebox_override("normal", HdUiFonts.capsule_style(Color("#5d1c1c"), 10))
	_notice_label.add_theme_color_override("font_color", HdUiFonts.WHITE)
	_notice_label.hide()
	_login_layer.add_child(_notice_label)

	_version_label = Label.new()
	_version_label.name = "VersionLabel"
	_version_label.add_theme_stylebox_override("normal", HdUiFonts.capsule_style(HdUiFonts.CAPSULE_BACKGROUND, 12))
	_version_label.add_theme_color_override("font_color", HdUiFonts.WHITE)
	_version_label.add_theme_font_size_override("font_size", 16)
	_login_layer.add_child(_version_label)

	_social_row = HBoxContainer.new()
	_social_row.name = "SocialRow"
	_social_row.add_theme_constant_override("separation", 10)
	_social_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_login_layer.add_child(_social_row)

	_add_social("FacebookButton", FB_TEX, FB_HOVER_TEX, URL_FACEBOOK)
	_add_social("DiscordButton", DC_TEX, DC_HOVER_TEX, URL_DISCORD)
	_add_social("YouTubeButton", YT_TEX, YT_HOVER_TEX, URL_YOUTUBE)
	_add_social("WebsiteButton", WEB_TEX, WEB_HOVER_TEX, URL_WEBSITE)


func _add_social(btn_name: String, normal: Texture2D, hover_tex: Texture2D, url: String) -> void:
	var button: HdSvgButton = HdSvgButton.new()
	button.name = btn_name
	button.texture_normal = normal
	button.texture_hover = hover_tex
	button.hover_ring = null
	button.custom_minimum_size = Vector2(44.0, 44.0)
	button.pressed.connect(GM.url_open.bind(url))
	_social_row.add_child(button)


func _refresh_localization() -> void:
	var font: Font = HdUiFonts.for_locale()
	_play_label.text = str(Locale.by_legacy_id(11))
	_play_label.add_theme_font_override("font", font)
	_day_label.add_theme_font_override("font", font)
	_version_label.text = G.ver
	_version_label.add_theme_font_override("font", font)
	_notice_label.text = Locale.tr_key(&"title.offline_notice")
	_notice_label.add_theme_font_override("font", font)


func _layout_ui() -> void:
	var canvas: Rect2 = HdUiFonts.canvas_rect(self)
	_last_canvas = canvas
	var s: float = HdUiFonts.ui_scale(canvas)
	_logo.set_logo_scale(3.0 * s)

	_calendar_icon.custom_minimum_size = Vector2(39.0, 33.0) * s
	_day_label.add_theme_font_size_override("font_size", maxi(12, int(round(24.0 * s))))
	_calendar_row.add_theme_constant_override("separation", int(round(10.0 * s)))
	_calendar_row.position = canvas.position + Vector2(18.0, 14.0) * 3.0 * s

	var btn_side: float = 72.0 * s
	var play_w: float = 336.0 * s
	var gap: int = int(round(16.0 * s))
	_globe_button.custom_minimum_size = Vector2(btn_side, btn_side)
	_play_button.custom_minimum_size = Vector2(play_w, btn_side)
	_settings_button.custom_minimum_size = Vector2(btn_side, btn_side)
	_play_label.add_theme_font_size_override("font_size", maxi(14, int(round(28.0 * s))))
	_action_row.add_theme_constant_override("separation", gap)
	var row_w: float = btn_side * 2.0 + play_w + float(gap * 2)
	_action_row.size = Vector2(row_w, btn_side)
	_action_row.position = Vector2(canvas.position.x + (canvas.size.x - row_w) * 0.5, canvas.position.y + 395.0 * s)

	_notice_label.add_theme_font_size_override("font_size", maxi(12, int(round(16.0 * s))))
	_notice_label.size = Vector2(minf(520.0 * s, canvas.size.x - 48.0 * s), 36.0 * s)
	_notice_label.position = Vector2(
		canvas.position.x + (canvas.size.x - _notice_label.size.x) * 0.5,
		canvas.position.y + 492.0 * s,
	)

	var ver_font: int = maxi(12, int(round(18.0 * s)))
	_version_label.add_theme_font_size_override("font_size", ver_font)
	_version_label.add_theme_stylebox_override("normal",
		HdUiFonts.capsule_style(HdUiFonts.CAPSULE_BACKGROUND, int(round(12.0 * s)), 14.0 * s, 4.0 * s))
	_version_label.reset_size()
	_version_label.position = Vector2(canvas.position.x + 24.0 * s, canvas.end.y - _version_label.size.y - 18.0 * s)

	var social_side: float = 52.0 * s
	var social_gap: int = int(round(12.0 * s))
	_social_row.add_theme_constant_override("separation", social_gap)
	for child: Node in _social_row.get_children():
		var button: HdSvgButton = child as HdSvgButton
		if button != null:
			button.custom_minimum_size = Vector2(social_side, social_side)
	var social_w: float = social_side * 4.0 + float(social_gap * 3)
	_social_row.size = Vector2(social_w, social_side)
	_social_row.position = Vector2(canvas.end.x - social_w - 24.0 * s, canvas.end.y - social_side - 18.0 * s)


func _sync_state() -> void:
	var canvas: Rect2 = _last_canvas if _last_canvas.has_area() else HdUiFonts.canvas_rect(self)
	var s: float = HdUiFonts.ui_scale(canvas)
	var unit: float = _logo.get_logo_scale()
	var view_origin: Vector2 = Vector2(
		GM.camera_get_view_x(GM.view_get_camera(0)),
		GM.camera_get_view_y(GM.view_get_camera(0)),
	)
	var iname: bool = GM.instance_exists(A.obj_iname_control)
	var login: GMObject = GM.instance_find(A.obj_login_control, 0)
	var intro: GMObject = GM.instance_find(A.obj_intro_controller, 0)

	if iname:
		_logo.hide()
		_calendar_row.hide()
		_login_layer.hide()
		_skip_catcher.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return

	if login != null:
		_logo.show()
		_logo.set_dark_theme(true)
		_logo.position = Vector2(canvas.position.x + (canvas.size.x - _logo.size.x) * 0.5, canvas.position.y + 92.0 * s)
		_calendar_row.hide()
		_login_layer.show()
		_skip_catcher.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return

	_login_layer.hide()
	if intro != null:
		_logo.show()
		_logo.set_dark_theme(false)
		var rel_y: float = intro.y - view_origin.y + 27.0
		_logo.position = Vector2(canvas.position.x + (canvas.size.x - _logo.size.x) * 0.5, canvas.position.y + rel_y * unit)
		var show_date: bool = float(intro.get("date")) == 1.0
		_calendar_row.visible = show_date
		if show_date:
			_calendar_row.modulate.a = float(intro.get("alpha"))
			_day_label.text = str(intro.get("day"))
		_skip_catcher.mouse_filter = Control.MOUSE_FILTER_STOP if float(intro.get("omitir")) == 1.0 \
			else Control.MOUSE_FILTER_IGNORE
	else:
		_logo.hide()
		_calendar_row.hide()
		_skip_catcher.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _on_skip_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if (mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT) or (touch != null and touch.pressed):
		GM.run_at_next_tick(_skip_intro)


func _skip_intro() -> void:
	var intro: GMObject = GM.instance_find(A.obj_intro_controller, 0)
	if intro != null and float(intro.get("omitir")) == 1.0:
		intro.alarm[1] = 1.0


func _on_play_pressed() -> void:
	GM.run_at_next_tick(_activate_play)


func _activate_play() -> void:
	if G.config.is_guest:
		var vx: float = GM.camera_get_view_x(GM.view_get_camera(0))
		var vy: float = GM.camera_get_view_y(GM.view_get_camera(0))
		GM.instance_create(vx + 112.0, vy + 12.0, A.obj_iname_control)
	else:
		GM.room_goto(A.rm_title)


func _on_globe_pressed() -> void:
	GM.audio_play_sound(A.snd_aceptar, 0.0, false)
	NativeUI.open_course_world_from_intro("hub")


func _show_offline_notice() -> void:
	_notice_label.show()
	_notice_label.modulate.a = 1.0
	if _notice_tween != null:
		_notice_tween.kill()
	_notice_tween = create_tween()
	_notice_tween.tween_interval(1.8)
	_notice_tween.tween_property(_notice_label, "modulate:a", 0.0, 0.3)
	_notice_tween.tween_callback(_notice_label.hide)
