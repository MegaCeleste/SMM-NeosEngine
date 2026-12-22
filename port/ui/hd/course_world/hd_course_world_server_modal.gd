class_name HdCourseWorldServerModal
extends Control
## Modal dialog to view, test, reset, and save the Course World server URL.

signal server_saved(new_url: String)
signal connection_tested(online: bool)

const CLOSE_TEX: Texture2D = preload("res://ui/assets/common/btn_close.svg")
const CARD_CREAM: Color = Color("#fffdee")
const MAROON_TEXT: Color = Color("#5d1c1c")
const YELLOW_BTN: Color = Color("#ffcd00")
const YELLOW_HOVER: Color = Color("#ffe04d")
const YELLOW_SHADOW: Color = Color("#c89300")

var _card: Panel
var _title_lbl: Label
var _close_btn: HdSvgButton
var _url_label: Label
var _url_input: LineEdit
var _status_label: Label
var _test_btn: Button
var _reset_btn: Button
var _save_btn: Button
var _testing: bool = false


func _ready() -> void:
	name = "ServerSettingsModal"
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	refresh_localization()
	hide()


func open_modal() -> void:
	_url_input.text = CourseWorldService.active().server_url()
	_status_label.text = ""
	_status_label.hide()
	_testing = false
	_test_btn.disabled = false
	show()


func refresh_localization() -> void:
	var font: Font = HdUiFonts.for_locale()
	_title_lbl.text = Locale.tr_key(&"course_world.server_modal_title")
	_title_lbl.add_theme_font_override("font", font)
	_url_label.text = Locale.tr_key(&"course_world.server_url_label")
	_url_label.add_theme_font_override("font", font)
	_url_input.add_theme_font_override("font", font)
	_status_label.add_theme_font_override("font", font)
	_test_btn.text = Locale.tr_key(&"course_world.server_test")
	_test_btn.add_theme_font_override("font", font)
	_reset_btn.text = Locale.tr_key(&"course_world.server_reset")
	_reset_btn.add_theme_font_override("font", font)
	_save_btn.text = Locale.tr_key(&"course_world.server_save")
	_save_btn.add_theme_font_override("font", font)


func relayout(canvas: Rect2, s: float) -> void:
	if not canvas.has_area():
		return
	var card_size: Vector2 = Vector2(minf(580.0 * s, canvas.size.x - 48.0 * s), 310.0 * s)
	_card.size = card_size
	_card.position = canvas.position + (canvas.size - card_size) * 0.5

	_title_lbl.position = Vector2(28.0 * s, 20.0 * s)
	_title_lbl.size = Vector2(card_size.x - 96.0 * s, 38.0 * s)
	_title_lbl.add_theme_font_size_override("font_size", maxi(16, int(round(22.0 * s))))

	_close_btn.position = Vector2(card_size.x - 54.0 * s, 14.0 * s)
	_close_btn.size = Vector2(40.0, 40.0) * s

	_url_label.position = Vector2(28.0 * s, 72.0 * s)
	_url_label.size = Vector2(card_size.x - 56.0 * s, 28.0 * s)
	_url_label.add_theme_font_size_override("font_size", maxi(12, int(round(15.0 * s))))

	_url_input.position = Vector2(28.0 * s, 102.0 * s)
	_url_input.size = Vector2(card_size.x - 56.0 * s, 44.0 * s)
	_url_input.add_theme_font_size_override("font_size", maxi(13, int(round(16.0 * s))))

	_status_label.position = Vector2(28.0 * s, 156.0 * s)
	_status_label.size = Vector2(card_size.x - 56.0 * s, 54.0 * s)
	_status_label.add_theme_font_size_override("font_size", maxi(12, int(round(14.0 * s))))

	var btn_y: float = card_size.y - 72.0 * s
	var gap: float = 12.0 * s
	var btn_w: float = (card_size.x - 56.0 * s - gap * 2.0) / 3.0
	var btn_h: float = 48.0 * s
	_test_btn.position = Vector2(28.0 * s, btn_y)
	_test_btn.size = Vector2(btn_w, btn_h)
	_test_btn.add_theme_font_size_override("font_size", maxi(12, int(round(15.0 * s))))

	_reset_btn.position = Vector2(28.0 * s + btn_w + gap, btn_y)
	_reset_btn.size = Vector2(btn_w, btn_h)
	_reset_btn.add_theme_font_size_override("font_size", maxi(12, int(round(15.0 * s))))

	_save_btn.position = Vector2(28.0 * s + (btn_w + gap) * 2.0, btn_y)
	_save_btn.size = Vector2(btn_w, btn_h)
	_save_btn.add_theme_font_size_override("font_size", maxi(13, int(round(16.0 * s))))


func _build_ui() -> void:
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.03, 0.06, 0.12, 0.65)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)

	_card = Panel.new()
	var card_style: StyleBoxFlat = StyleBoxFlat.new()
	card_style.bg_color = CARD_CREAM
	card_style.border_color = YELLOW_BTN
	card_style.border_width_top = 8
	card_style.set_corner_radius_all(16)
	card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.36)
	card_style.shadow_size = 14
	_card.add_theme_stylebox_override("panel", card_style)
	add_child(_card)

	_title_lbl = Label.new()
	_title_lbl.add_theme_color_override("font_color", MAROON_TEXT)
	_card.add_child(_title_lbl)

	_close_btn = HdSvgButton.new()
	_close_btn.name = "ServerSettingsCloseButton"
	_close_btn.texture_normal = CLOSE_TEX
	_close_btn.pressed.connect(hide)
	_card.add_child(_close_btn)

	_url_label = Label.new()
	_url_label.add_theme_color_override("font_color", MAROON_TEXT)
	_card.add_child(_url_label)

	_url_input = LineEdit.new()
	_url_input.name = "ServerUrlInput"
	_url_input.placeholder_text = GameConfig.DEFAULT_COURSE_WORLD_URL
	_url_input.text_submitted.connect(func(_t: String) -> void: _on_save_pressed())
	_card.add_child(_url_input)

	_status_label = Label.new()
	_status_label.name = "ServerTestStatusLabel"
	_status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_color_override("font_color", MAROON_TEXT)
	_status_label.hide()
	_card.add_child(_status_label)

	_test_btn = _make_white_button("ServerTestButton")
	_test_btn.pressed.connect(_on_test_pressed)
	_card.add_child(_test_btn)

	_reset_btn = _make_white_button("ServerResetButton")
	_reset_btn.pressed.connect(_on_reset_pressed)
	_card.add_child(_reset_btn)

	_save_btn = _make_yellow_button("ServerSaveButton")
	_save_btn.pressed.connect(_on_save_pressed)
	_card.add_child(_save_btn)


func _on_test_pressed() -> void:
	if _testing:
		return
	_testing = true
	_test_btn.disabled = true
	_status_label.text = Locale.tr_key(&"course_world.server_testing")
	_status_label.add_theme_color_override("font_color", MAROON_TEXT)
	_status_label.show()

	var res: CourseWorldService.ServiceResult = await CourseWorldService.active().check_health_async(
		self, _url_input.text
	)
	if not is_inside_tree():
		return
	_testing = false
	_test_btn.disabled = false
	_status_label.text = res.message
	_status_label.add_theme_color_override("font_color", Color("#0b7a6b") if res.ok else Color("#9e2424"))
	_status_label.show()
	connection_tested.emit(res.ok)


func _on_reset_pressed() -> void:
	GM.audio_play_sound(A.snd_select_tile, 0.0, false)
	_url_input.text = GameConfig.DEFAULT_COURSE_WORLD_URL
	_status_label.text = ""
	_status_label.hide()


func _on_save_pressed() -> void:
	GM.audio_play_sound(A.snd_aceptar, 0.0, false)
	G.config.course_world_url = _url_input.text
	var persistent: GamePersistence = GM.instance_find(A.obj_persistent, 0) as GamePersistence
	if persistent != null:
		persistent.save_settings()
	hide()
	server_saved.emit(G.config.course_world_url)


func _make_yellow_button(node_name: String) -> Button:
	var btn: Button = Button.new()
	btn.name = node_name
	btn.focus_mode = Control.FOCUS_NONE
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = YELLOW_BTN
	st.border_color = YELLOW_SHADOW
	st.border_width_bottom = 5
	st.set_corner_radius_all(12)
	var hov: StyleBoxFlat = st.duplicate() as StyleBoxFlat
	hov.bg_color = YELLOW_HOVER
	var prs: StyleBoxFlat = st.duplicate() as StyleBoxFlat
	prs.bg_color = YELLOW_SHADOW
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_color_override("font_color", MAROON_TEXT)
	btn.add_theme_color_override("font_hover_color", MAROON_TEXT)
	btn.add_theme_color_override("font_pressed_color", MAROON_TEXT)
	return btn


func _make_white_button(node_name: String) -> Button:
	var btn: Button = Button.new()
	btn.name = node_name
	btn.focus_mode = Control.FOCUS_NONE
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color.WHITE
	st.border_color = Color("#cfc8b4")
	st.set_border_width_all(2)
	st.set_corner_radius_all(12)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", st)
	btn.add_theme_stylebox_override("pressed", st)
	btn.add_theme_color_override("font_color", MAROON_TEXT)
	btn.add_theme_color_override("font_hover_color", MAROON_TEXT)
	btn.add_theme_color_override("font_pressed_color", MAROON_TEXT)
	return btn
