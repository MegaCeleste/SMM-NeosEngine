class_name HdTitleScreen
extends Control
## Replicates the three SMM2 title screens (Standby, Make/Play, Play Modes) over the live demo course.

enum View { STANDBY, CHOICE, PLAY_MODES }

const MENU_TEX: Texture2D = preload("res://ui/assets/common/btn_menu.svg")
const BACK_TEX: Texture2D = preload("res://ui/assets/title/btn_back.svg")
const ENDLESS_TEX: Texture2D = preload("res://ui/assets/main_menu/btn_endless.svg")
const ENDLESS_PRESSED_TEX: Texture2D = preload("res://ui/assets/main_menu/btn_endless_pressed.svg")
const ONLINE_TEX: Texture2D = preload("res://ui/assets/main_menu/btn_online.svg")
const ONLINE_PRESSED_TEX: Texture2D = preload("res://ui/assets/main_menu/btn_online_pressed.svg")
const COURSEBOT_TEX: Texture2D = preload("res://ui/assets/main_menu/btn_coursebot.svg")
const COURSEBOT_PRESSED_TEX: Texture2D = preload("res://ui/assets/main_menu/btn_coursebot_pressed.svg")
const MAIN_MENU_SCENE: PackedScene = preload("res://ui/hd/screens/hd_main_menu.tscn")

var _view: int = View.STANDBY
var _transitioning_editor: bool = false
var _logo: HdLogoView
var _menu_button: HdSvgButton
var _start_button: HdSvgButton
var _choice_row: HBoxContainer
var _make_button: HdClapperboardButton
var _play_button: HdClapperboardButton
var _play_modes_box: VBoxContainer
var _endless_button: HdModeCardButton
var _online_button: HdModeCardButton
var _coursebot_button: HdModeCardButton
var _back_button: HdSvgButton
var _author_label: Label
var _copyright_label: Label
var _version_label: Label
var _notice_label: Label
var _main_menu: HdMainMenu
var _last_canvas: Rect2
var _pulse_tween: Tween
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
	_set_view(View.STANDBY)
	_sync_controller()


func _exit_tree() -> void:
	if G.config.language_changed.is_connected(_refresh_localization):
		G.config.language_changed.disconnect(_refresh_localization)
	_kill_tweens()


func _process(_delta: float) -> void:
	var canvas: Rect2 = HdUiFonts.canvas_rect(self)
	if not canvas.is_equal_approx(_last_canvas):
		_layout_ui()
	_sync_controller()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _transitioning_editor or _main_menu != null:
		return
	if event.is_action_pressed("ui_cancel") and _view != View.STANDBY:
		get_viewport().set_input_as_handled()
		_on_back_pressed()
	elif event.is_action_pressed("ui_accept") and _view == View.STANDBY:
		get_viewport().set_input_as_handled()
		_on_start_pressed()


## Returns the active sub-view (`View.STANDBY`, `View.CHOICE`, or `View.PLAY_MODES`).
func current_view() -> int:
	return _view


func open_main_menu() -> void:
	if _main_menu != null or _transitioning_editor:
		return
	_main_menu = MAIN_MENU_SCENE.instantiate() as HdMainMenu
	_main_menu.closed.connect(_close_main_menu)
	add_child(_main_menu)


func _build_ui() -> void:
	_logo = HdLogoView.new()
	_logo.name = "LogoView"
	add_child(_logo)

	_menu_button = HdSvgButton.new()
	_menu_button.name = "MenuButton"
	_menu_button.texture_normal = MENU_TEX
	_menu_button.custom_minimum_size = Vector2(60.0, 66.0)
	_menu_button.pressed.connect(open_main_menu)
	add_child(_menu_button)

	_start_button = HdSvgButton.new()
	_start_button.name = "StartButton"
	_start_button.hover_ring = null
	_start_button.custom_minimum_size = Vector2(330.0, 42.0)
	_start_button.pressed.connect(_on_start_pressed)
	add_child(_start_button)

	_choice_row = HBoxContainer.new()
	_choice_row.name = "ChoiceRow"
	_choice_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_choice_row.add_theme_constant_override("separation", 38)
	_choice_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_choice_row)

	_make_button = HdClapperboardButton.new()
	_make_button.name = "MakeButton"
	_make_button.custom_minimum_size = Vector2(144.0, 126.0)
	_make_button.clapped.connect(_on_make_clapped)
	_choice_row.add_child(_make_button)

	_play_button = HdClapperboardButton.new()
	_play_button.name = "PlayButton"
	_play_button.custom_minimum_size = Vector2(144.0, 126.0)
	_play_button.clapped.connect(_on_play_clapped)
	_choice_row.add_child(_play_button)

	_play_modes_box = VBoxContainer.new()
	_play_modes_box.name = "PlayModesBox"
	_play_modes_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_play_modes_box.add_theme_constant_override("separation", 10)
	_play_modes_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_play_modes_box)

	_endless_button = _make_mode_card("EndlessButton", ENDLESS_TEX, ENDLESS_PRESSED_TEX, _on_endless_pressed)
	_play_modes_box.add_child(_endless_button)

	_online_button = _make_mode_card("OnlineButton", ONLINE_TEX, ONLINE_PRESSED_TEX, _on_course_world_pressed)
	_play_modes_box.add_child(_online_button)

	_coursebot_button = _make_mode_card("CoursebotButton", COURSEBOT_TEX, COURSEBOT_PRESSED_TEX, _on_coursebot_pressed)
	_play_modes_box.add_child(_coursebot_button)

	_back_button = HdSvgButton.new()
	_back_button.name = "BackButton"
	_back_button.texture_normal = BACK_TEX
	_back_button.hover_ring = null
	_back_button.custom_minimum_size = Vector2(64.0, 64.0)
	_back_button.pressed.connect(_on_back_pressed)
	add_child(_back_button)

	_author_label = Label.new()
	_author_label.name = "AuthorLabel"
	_author_label.add_theme_stylebox_override("normal", HdUiFonts.capsule_style(HdUiFonts.CAPSULE_BACKGROUND, 8))
	_author_label.add_theme_color_override("font_color", HdUiFonts.WHITE)
	_author_label.add_theme_font_size_override("font_size", 16)
	add_child(_author_label)

	_copyright_label = Label.new()
	_copyright_label.name = "CopyrightLabel"
	_copyright_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_copyright_label.add_theme_color_override("font_color", HdUiFonts.WHITE)
	_copyright_label.add_theme_color_override("font_shadow_color", HdUiFonts.SHADOW)
	_copyright_label.add_theme_constant_override("shadow_offset_y", 2)
	_copyright_label.add_theme_font_size_override("font_size", 16)
	add_child(_copyright_label)

	_version_label = Label.new()
	_version_label.name = "VersionLabel"
	_version_label.add_theme_stylebox_override("normal", HdUiFonts.capsule_style(HdUiFonts.CAPSULE_BACKGROUND, 8))
	_version_label.add_theme_color_override("font_color", HdUiFonts.WHITE)
	_version_label.add_theme_font_size_override("font_size", 16)
	add_child(_version_label)

	_notice_label = Label.new()
	_notice_label.name = "OfflineNotice"
	_notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice_label.add_theme_stylebox_override("normal", HdUiFonts.capsule_style(Color("#5d1c1c"), 10))
	_notice_label.add_theme_color_override("font_color", HdUiFonts.WHITE)
	_notice_label.hide()
	add_child(_notice_label)


func _make_mode_card(btn_name: String, normal: Texture2D, pressed_tex: Texture2D, callback: Callable) -> HdModeCardButton:
	var card: HdModeCardButton = HdModeCardButton.new()
	card.name = btn_name
	card.texture_normal = normal
	card.texture_pressed = pressed_tex
	card.custom_minimum_size = Vector2(460.0, 88.0)
	card.pressed.connect(callback)
	return card


func _refresh_localization() -> void:
	var font: Font = HdUiFonts.for_locale()
	_start_button.texture_normal = HdLocaleAssets.texture("title", "start_btn")
	_make_button.label = Locale.tr_key(&"title.make")
	_play_button.label = Locale.tr_key(&"title.play")
	_endless_button.caption = str(Locale.by_legacy_id(13))
	_endless_button.badge = ""
	_online_button.caption = str(Locale.by_legacy_id(14))
	_online_button.badge = ""
	_coursebot_button.caption = str(Locale.by_legacy_id(15))
	_author_label.text = HdNavigation.profile_name()
	_author_label.add_theme_font_override("font", font)
	_copyright_label.text = G.ctor
	_copyright_label.add_theme_font_override("font", font)
	_version_label.text = G.ver
	_version_label.add_theme_font_override("font", font)
	_notice_label.text = Locale.tr_key(&"title.offline_notice")
	_notice_label.add_theme_font_override("font", font)
	_layout_ui()


func _layout_ui() -> void:
	var canvas: Rect2 = HdUiFonts.canvas_rect(self)
	_last_canvas = canvas
	var s: float = HdUiFonts.ui_scale(canvas)
	_logo.set_logo_scale(3.0 * s)
	_logo.position = Vector2(canvas.position.x + (canvas.size.x - _logo.size.x) * 0.5, canvas.position.y + 82.0 * s)

	var menu_size: Vector2 = Vector2(56.0, 62.0) * s
	_menu_button.position = Vector2(canvas.end.x - menu_size.x - 18.0 * s, canvas.position.y + 16.0 * s)
	_menu_button.size = menu_size

	var start_size: Vector2 = Vector2(330.0, 42.0) * s
	_start_button.size = start_size
	_start_button.position = Vector2(
		canvas.position.x + (canvas.size.x - start_size.x) * 0.5,
		canvas.position.y + 532.0 * s,
	)

	var clap_size: Vector2 = Vector2(168.0, 147.0) * s
	var clap_gap: int = int(round(48.0 * s))
	_make_button.custom_minimum_size = clap_size
	_play_button.custom_minimum_size = clap_size
	_choice_row.add_theme_constant_override("separation", clap_gap)
	var choice_w: float = clap_size.x * 2.0 + float(clap_gap)
	_choice_row.size = Vector2(choice_w, clap_size.y)
	_choice_row.position = Vector2(
		canvas.position.x + (canvas.size.x - choice_w) * 0.5,
		canvas.position.y + 356.0 * s,
	)

	var card_size: Vector2 = Vector2(486.0, 93.0) * s
	var mode_gap: int = int(round(10.0 * s))
	_play_modes_box.add_theme_constant_override("separation", mode_gap)
	for card: HdModeCardButton in [_endless_button, _online_button, _coursebot_button]:
		card.custom_minimum_size = card_size
	var modes_h: float = card_size.y * 3.0 + float(mode_gap * 2)
	_play_modes_box.size = Vector2(card_size.x, modes_h)
	_play_modes_box.position = Vector2(
		canvas.position.x + (canvas.size.x - card_size.x) * 0.5,
		canvas.position.y + 292.0 * s,
	)

	var back_size: Vector2 = Vector2(68.0, 68.0) * s
	_back_button.size = back_size
	_back_button.position = Vector2(canvas.position.x + 24.0 * s, canvas.end.y - back_size.y - 22.0 * s)

	var footer_font: int = maxi(12, int(round(18.0 * s)))
	var pad_h: float = 14.0 * s
	var pad_v: float = 4.0 * s
	var radius: int = int(round(8.0 * s))
	_author_label.add_theme_font_size_override("font_size", footer_font)
	_author_label.add_theme_stylebox_override("normal",
		HdUiFonts.capsule_style(HdUiFonts.CAPSULE_BACKGROUND, radius, pad_h, pad_v))
	_author_label.reset_size()
	_author_label.position = Vector2(canvas.position.x + 22.0 * s, canvas.end.y - _author_label.size.y - 16.0 * s)

	_copyright_label.add_theme_font_size_override("font_size", footer_font)
	_copyright_label.add_theme_constant_override("shadow_offset_y", maxi(1, int(round(2.0 * s))))
	_copyright_label.size = Vector2(320.0 * s, 30.0 * s)
	_copyright_label.position = Vector2(
		canvas.position.x + (canvas.size.x - _copyright_label.size.x) * 0.5,
		canvas.end.y - _copyright_label.size.y - 12.0 * s,
	)

	_version_label.add_theme_font_size_override("font_size", footer_font)
	_version_label.add_theme_stylebox_override("normal",
		HdUiFonts.capsule_style(HdUiFonts.CAPSULE_BACKGROUND, radius, pad_h, pad_v))
	_version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_version_label.size = Vector2(116.0 * s, 32.0 * s)
	_version_label.position = Vector2(canvas.end.x - _version_label.size.x - 22.0 * s,
		canvas.end.y - _version_label.size.y - 14.0 * s)

	_notice_label.add_theme_font_size_override("font_size", maxi(12, int(round(16.0 * s))))
	_notice_label.size = Vector2(minf(520.0 * s, canvas.size.x - 48.0 * s), 36.0 * s)
	_notice_label.position = Vector2(
		canvas.position.x + (canvas.size.x - _notice_label.size.x) * 0.5,
		canvas.end.y - 96.0 * s,
	)


func _set_view(next_view: int) -> void:
	_view = next_view
	_start_button.visible = _view == View.STANDBY and not _transitioning_editor
	_choice_row.visible = _view == View.CHOICE and not _transitioning_editor
	_play_modes_box.visible = _view == View.PLAY_MODES and not _transitioning_editor
	_back_button.visible = _view != View.STANDBY and not _transitioning_editor
	_author_label.visible = _view == View.STANDBY and not _transitioning_editor
	_menu_button.visible = not _transitioning_editor
	_update_pulse()
	if _view == View.STANDBY:
		_start_button.grab_focus()


func _update_pulse() -> void:
	if _pulse_tween != null:
		_pulse_tween.kill()
		_pulse_tween = null
	_start_button.scale = Vector2.ONE
	if not _start_button.visible:
		return
	_start_button.pivot_offset = _start_button.size * 0.5
	_pulse_tween = create_tween()
	_pulse_tween.set_loops()
	_pulse_tween.tween_interval(2.4)
	_pulse_tween.tween_property(_start_button, "scale", Vector2(1.04, 1.04), 0.16)
	_pulse_tween.tween_property(_start_button, "scale", Vector2.ONE, 0.16)


func _sync_controller() -> void:
	var ctrl: GMObject = GM.instance_find(A.obj_title_controller, 0)
	if ctrl == null:
		return
	_logo.set_dark_theme(float(ctrl.get("dark")) == 1.0)
	var anim: Variant = ctrl.get("anim")
	if anim is Array:
		_logo.set_fall_offsets(anim)


func _on_start_pressed() -> void:
	GM.audio_play_sound(A.snd_back, 0.0, false)
	_set_view(View.CHOICE)


func _on_back_pressed() -> void:
	GM.audio_play_sound(A.snd_back, 0.0, false)
	if _view == View.PLAY_MODES:
		_set_view(View.CHOICE)
	else:
		_set_view(View.STANDBY)


func _on_play_clapped() -> void:
	_set_view(View.PLAY_MODES)


func _on_make_clapped() -> void:
	if _transitioning_editor:
		return
	_transitioning_editor = true
	_set_view(View.CHOICE)
	GM.run_at_next_tick(_begin_editor_transition)


func _begin_editor_transition() -> void:
	HdNavigation.stop_menu_music()
	GM.audio_play_sound(A.snd_caidas_letras, 0.0, false)
	var ctrl: GMObject = GM.instance_find(A.obj_title_controller, 0)
	if ctrl != null:
		ctrl.set("ready_v", 1.0)


func _on_coursebot_pressed() -> void:
	GM.audio_play_sound(A.snd_modo_historia, 0.0, false)
	HdNavigation.go_to_room(A.rm_guardabot)


func _on_course_world_pressed() -> void:
	GM.audio_play_sound(A.snd_modo_historia, 0.0, false)
	NativeUI.show_course_world("hub")


func _on_endless_pressed() -> void:
	GM.audio_play_sound(A.snd_modo_historia, 0.0, false)
	NativeUI.show_course_world("endless")


func _close_main_menu() -> void:
	if _main_menu == null:
		return
	_main_menu.queue_free()
	_main_menu = null
	_menu_button.grab_focus()


func _show_offline_notice() -> void:
	_notice_label.show()
	_notice_label.modulate.a = 1.0
	if _notice_tween != null:
		_notice_tween.kill()
	_notice_tween = create_tween()
	_notice_tween.tween_interval(1.8)
	_notice_tween.tween_property(_notice_label, "modulate:a", 0.0, 0.3)
	_notice_tween.tween_callback(_notice_label.hide)


func _kill_tweens() -> void:
	if _pulse_tween != null:
		_pulse_tween.kill()
	if _notice_tween != null:
		_notice_tween.kill()
