class_name HdCourseWorldViews
extends Control
## SMM2-faithful sub-views for Course World: Courses, Leaderboards, Network Play and Endless Challenge.

signal back_requested
signal play_local_course(filename: String)
signal play_downloaded_course(filename: String)
signal play_course_document(document: Dictionary, title_hint: String)
signal host_course_multiplayer(document: Dictionary, title: String, course_id: String, mode: String)
signal create_multiplayer_room(mode: String, max_players: int)
signal join_multiplayer_room(address: String, port: int, room_code: String)
signal connection_state_changed
signal status_notice(message: String)
signal avatar_requested

const BACK_TEX: Texture2D = preload("res://ui/assets/course_world/btn_world_back.svg")
const CLOSE_TEX: Texture2D = preload("res://ui/assets/common/btn_close.svg")
const ICON_COURSES: Texture2D = preload("res://ui/assets/course_world/icon_courses.svg")
const ICON_LEADERBOARD: Texture2D = preload("res://ui/assets/course_world/icon_leaderboard.svg")
const ICON_MULTIPLAYER: Texture2D = preload("res://ui/assets/course_world/icon_multiplayer.svg")
const ICON_ENDLESS: Texture2D = preload("res://ui/assets/course_world/icon_endless.svg")
const ICON_ANTENNA: Texture2D = preload("res://ui/assets/course_world/icon_antenna.svg")
const ICON_SEARCH: Texture2D = preload("res://ui/assets/course_world/icon_search_id.svg")
const MII_AVATAR_TEX: Texture2D = preload("res://ui/assets/course_world/mii_avatar.svg")
const TILE_AVATAR_TEX: Texture2D = preload("res://ui/assets/course_world/tile_avatar_empty.svg")
const BTN_SIDE_SEARCH_TEX: Texture2D = preload("res://ui/assets/course_world/btn_side_search.svg")
const BTN_SIDE_REFRESH_TEX: Texture2D = preload("res://ui/assets/course_world/btn_side_refresh.svg")
const ICON_REFRESH_TEX: Texture2D = preload("res://ui/assets/course_world/icon_browser_refresh.svg")
const ICON_HEART_TEX: Texture2D = preload("res://ui/assets/course_world/icon_like_heart.svg")
const ICON_FOOTPRINTS_TEX: Texture2D = preload("res://ui/assets/course_world/icon_footprints.svg")
const ICON_CLEAR_FLAG_TEX: Texture2D = preload("res://ui/assets/course_world/icon_clear_flag.svg")
const ICON_TAG_TEX: Texture2D = preload("res://ui/assets/course_world/icon_course_tag.svg")
const STICKER_CLEAR_TEX: Texture2D = preload("res://ui/assets/course_world/sticker_clear_flag.svg")
const ICON_PLAY_TEX: Texture2D = preload("res://ui/assets/course_world/icon_play_clapperboard.svg")
const ICON_DOWNLOAD_TEX: Texture2D = preload("res://ui/assets/course_world/icon_download_robot.svg")
const ICON_MP_GROUP_TEX: Texture2D = preload("res://ui/assets/course_world/icon_mp_group.svg")
const ICON_RECORD_TIMER_TEX: Texture2D = preload("res://ui/assets/course_world/icon_record_timer.svg")
const ICON_COOP_TEX: Texture2D = preload("res://ui/assets/course_world/icon_coop.svg")
const ICON_VERSUS_TEX: Texture2D = preload("res://ui/assets/course_world/icon_versus.svg")
const BG_RANK_SLOT_TEX: Texture2D = preload("res://ui/assets/course_world/bg_versus_rank_slot.svg")
const BTN_MP_TABLE_TEX: Texture2D = preload("res://ui/assets/course_world/btn_mp_table.svg")
const BTN_MP_CHAT_TEX: Texture2D = preload("res://ui/assets/course_world/btn_mp_chat.svg")
const BTN_MP_HELP_TEX: Texture2D = preload("res://ui/assets/course_world/btn_mp_help.svg")
const ICON_GOAL_FLAG_TEX: Texture2D = preload("res://ui/assets/course_world/icon_goal_flag.svg")

const HEADER_BG: Color = Color("#0f1f4d")
const BG_COURSES: Color = Color("#0c9c8c")
const BG_LEADERBOARDS: Color = Color("#6f5cb8")
const BG_MULTIPLAYER: Color = Color("#cf780a")
const BG_ENDLESS: Color = Color("#8f1e1e")

const TAB_COURSES_IDLE: Color = Color("#b5eae2")
const TAB_COURSES_TEXT: Color = Color("#00685b")
const TAB_LB_IDLE: Color = Color("#dfd8f5")
const TAB_LB_TEXT: Color = Color("#453482")
const TAB_ENDLESS_IDLE: Color = Color("#eb6969")
const TAB_ENDLESS_ACTIVE: Color = Color("#962929")
const TAB_ENDLESS_TEXT: Color = Color("#611414")

const CARD_CREAM: Color = Color("#fffdee")
const MAROON_TEXT: Color = Color("#5d1c1c")
const YELLOW_BTN: Color = Color("#ffcd00")
const YELLOW_HOVER: Color = Color("#ffe04d")
const YELLOW_SHADOW: Color = Color("#c89300")

const ENDLESS_CARD_COLORS: Dictionary[String, Color] = {
	"easy": Color("#29a89a"),
	"normal": Color("#8c2424"),
	"expert": Color("#a88e50"),
	"super_expert": Color("#5e508c"),
}
const ENDLESS_LIVES: Dictionary[String, int] = {
	"easy": 5,
	"normal": 15,
	"expert": 5,
	"super_expert": 5,
}
const STYLE_BADGE_COLORS: Dictionary[String, Color] = {
	"SMB": Color("#d94b2b"),
	"SMB3": Color("#e58a24"),
	"SMW": Color("#289c56"),
	"NSMBU": Color("#2389d6"),
}

var _active_section: String = ""
var _last_canvas: Rect2 = Rect2()
var _last_scale: float = 1.0

var _bg_rect: ColorRect
var _header_bar: Panel
var _header_style: StyleBoxFlat
var _header_icon: TextureRect
var _header_title: Label
var _back_btn: HdSvgButton

# Courses view
var _courses_view: Control
var _courses_tab_btns: Dictionary[String, Button] = {}
var _courses_active_tab: String = "popular"
var _courses_filter_open_btn: Button
var _courses_filter_label: Label
var _course_refresh_btn: Button
var _course_scroll: ScrollContainer
var _course_list_box: VBoxContainer
var _course_empty_label: Label
var _courses_filter_modal: Control
var _courses_filter_card: Panel
var _course_search_input: LineEdit
var _course_style_filter: OptionButton
var _course_diff_filter: OptionButton
var _course_filter_ok_btn: Button
var _course_filter_close_btn: HdSvgButton
var _course_detail_modal: Control
var _course_detail_card: Panel
var _course_detail_close_btn: HdSvgButton
var _course_detail_style_lbl: Label
var _course_detail_title_lbl: Label
var _course_detail_id_lbl: Label
var _course_detail_author_lbl: Label
var _course_detail_desc_lbl: Label
var _course_detail_likes_lbl: Label
var _course_detail_plays_lbl: Label
var _course_detail_clear_lbl: Label
var _course_detail_record_lbl: Label
var _course_detail_play_btn: Button
var _course_detail_mp_btn: Button
var _course_detail_dl_btn: Button
var _detail_course: CourseWorldService.CourseSummary
var _courses_req_seq: int = 0
var _course_action_busy: bool = false
var _room_directory: CourseWorldRoomDirectory = CourseWorldRoomDirectory.new()
var _mp_action_busy: bool = false

# Leaderboards view
var _leaderboards_view: Control
var _lb_tab_btns: Dictionary[String, Button] = {}
var _lb_active_tab: String = "maker_points"
var _lb_refresh_btn: Button
var _lb_scroll: ScrollContainer
var _lb_list_box: VBoxContainer
var _lb_empty_label: Label

# Multiplayer view
var _multiplayer_view: Control
var _mp_goal_decor: TextureRect
var _mp_global_title: Label
var _coop_btn: Button
var _coop_icon_rect: TextureRect
var _coop_sub_label: Label
var _versus_btn: Button
var _versus_icon_rect: TextureRect
var _versus_rank_slot: TextureRect
var _versus_rank_badge: Label
var _mp_table_btn: HdSvgButton
var _mp_chat_btn: HdSvgButton
var _mp_help_btn: HdSvgButton
var _open_lan_lobby_btn: Button
var _mp_friends_panel: Panel
var _mp_friends_title: Label
var _room_mode_option: OptionButton
var _room_players_option: OptionButton
var _create_room_btn: Button
var _room_code_input: LineEdit
var _join_room_btn: Button
var _mp_status_label: Label

# Endless view
var _endless_view: Control
var _endless_tabs: Dictionary[String, Button] = {}
var _endless_active_diff: String = "easy"
var _endless_stage_panel: Panel
var _endless_stage_style: StyleBoxFlat
var _endless_lives_label: Label
var _endless_best_label: Label
var _endless_map: _EndlessRouteCanvas
var _endless_start_btn: Button
var _endless_cards_compat: Dictionary[String, String] = {
	"EndlessCardEasy": "easy",
	"EndlessCardNormal": "normal",
	"EndlessCardExpert": "expert",
	"EndlessCardSuperExpert": "super_expert",
}


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	refresh_localization()
	hide()


func open_section(section: String) -> void:
	_active_section = section
	_courses_view.visible = section == "courses"
	_leaderboards_view.visible = section == "leaderboards"
	_multiplayer_view.visible = section == "multiplayer"
	_endless_view.visible = section == "endless"
	_courses_filter_modal.hide()
	_course_detail_modal.hide()
	show()
	_update_section_theme()
	refresh_localization()
	if _last_canvas.has_area():
		relayout(_last_canvas, _last_scale)
	if section == "courses":
		_reload_courses()
	elif section == "leaderboards":
		_reload_leaderboards()
	elif section == "endless":
		_select_endless_difficulty(_endless_active_diff)


func active_section() -> String:
	return _active_section


func reload_active_courses() -> void:
	if _active_section == "courses":
		_reload_courses()


func handle_cancel() -> bool:
	if _course_detail_modal != null and _course_detail_modal.visible:
		_course_detail_modal.hide()
		return true
	if _courses_filter_modal != null and _courses_filter_modal.visible:
		_courses_filter_modal.hide()
		return true
	return false


func close_view() -> void:
	_courses_filter_modal.hide()
	_course_detail_modal.hide()
	_active_section = ""
	hide()


func relayout(canvas: Rect2, s: float) -> void:
	_last_canvas = canvas
	_last_scale = s
	if not canvas.has_area():
		return

	_bg_rect.position = Vector2.ZERO
	_bg_rect.size = size

	var top_h: float = 76.0 * s
	_header_bar.position = canvas.position
	_header_bar.size = Vector2(canvas.size.x, top_h)

	_header_icon.position = Vector2(24.0 * s, (top_h - 40.0 * s) * 0.5)
	_header_icon.size = Vector2(40.0, 40.0) * s
	_header_title.position = Vector2(76.0 * s, 0.0)
	_header_title.size = Vector2(canvas.size.x - 176.0 * s, top_h)
	_header_title.add_theme_font_size_override("font_size", maxi(18, int(round(26.0 * s))))

	var back_size: Vector2 = Vector2(68.0, 68.0) * s
	_back_btn.position = Vector2(canvas.position.x + 24.0 * s, canvas.end.y - back_size.y - 22.0 * s)
	_back_btn.size = back_size

	var body_pos: Vector2 = Vector2(canvas.position.x, canvas.position.y + top_h)
	var body_size: Vector2 = Vector2(canvas.size.x, canvas.size.y - top_h)
	for view: Control in [_courses_view, _leaderboards_view, _multiplayer_view, _endless_view]:
		view.position = body_pos
		view.size = body_size

	_layout_courses(body_size, s)
	_layout_leaderboards(body_size, s)
	_layout_multiplayer(body_size, s)
	_layout_endless(body_size, s)
	_layout_filter_modal(canvas, s)
	_layout_detail_modal(canvas, s)


func refresh_localization() -> void:
	var font: Font = HdUiFonts.for_locale()
	_header_title.add_theme_font_override("font", font)
	_update_section_theme()

	_courses_tab_btns["popular"].text = Locale.tr_key(&"course_world.tab_popular")
	_courses_tab_btns["new"].text = Locale.tr_key(&"course_world.tab_new")
	_courses_tab_btns["search"].text = Locale.tr_key(&"course_world.tab_search")
	_courses_tab_btns["downloaded"].text = Locale.tr_key(&"course_world.tab_downloaded")
	for btn: Button in _courses_tab_btns.values():
		btn.add_theme_font_override("font", font)

	_courses_filter_label.text = Locale.tr_key(&"course_world.id_lookup")
	_courses_filter_label.add_theme_font_override("font", font)
	_course_search_input.placeholder_text = Locale.tr_key(&"course_world.search_placeholder")
	_course_search_input.add_theme_font_override("font", font)
	_course_style_filter.set_item_text(0, Locale.tr_key(&"course_world.style_any"))
	_course_diff_filter.set_item_text(0, Locale.tr_key(&"course_world.difficulty_any"))
	_course_diff_filter.set_item_text(1, Locale.tr_key(&"course_world.endless_easy"))
	_course_diff_filter.set_item_text(2, Locale.tr_key(&"course_world.endless_normal"))
	_course_diff_filter.set_item_text(3, Locale.tr_key(&"course_world.endless_expert"))
	_course_diff_filter.set_item_text(4, Locale.tr_key(&"course_world.endless_super_expert"))
	_course_filter_ok_btn.text = "OK"
	_course_filter_ok_btn.add_theme_font_override("font", font)
	_course_empty_label.add_theme_font_override("font", font)

	_course_detail_style_lbl.add_theme_font_override("font", font)
	_course_detail_title_lbl.add_theme_font_override("font", font)
	_course_detail_id_lbl.add_theme_font_override("font", font)
	_course_detail_author_lbl.add_theme_font_override("font", font)
	_course_detail_desc_lbl.add_theme_font_override("font", font)
	_course_detail_likes_lbl.add_theme_font_override("font", font)
	_course_detail_plays_lbl.add_theme_font_override("font", font)
	_course_detail_clear_lbl.add_theme_font_override("font", font)
	_course_detail_record_lbl.add_theme_font_override("font", font)
	_course_detail_play_btn.text = Locale.tr_key(&"course_world.play_now")
	_course_detail_play_btn.add_theme_font_override("font", font)
	_course_detail_mp_btn.text = Locale.tr_key(&"course_world.multiplayer")
	_course_detail_mp_btn.add_theme_font_override("font", font)
	_course_detail_dl_btn.add_theme_font_override("font", font)
	_refresh_detail_buttons()

	_lb_tab_btns["maker_points"].text = Locale.tr_key(&"course_world.lb_maker_points")
	_lb_tab_btns["clears"].text = Locale.tr_key(&"course_world.lb_clears")
	_lb_tab_btns["versus"].text = Locale.tr_key(&"course_world.lb_versus")
	for btn: Button in _lb_tab_btns.values():
		btn.add_theme_font_override("font", font)
	_lb_refresh_btn.text = Locale.tr_key(&"course_world.refresh")
	_lb_refresh_btn.add_theme_font_override("font", font)
	_lb_empty_label.text = Locale.tr_key(&"course_world.empty_leaderboard")
	_lb_empty_label.add_theme_font_override("font", font)

	_mp_global_title.text = Locale.tr_key(&"course_world.multiplayer")
	_mp_global_title.add_theme_font_override("font", font)
	var coop_title: Label = _coop_btn.get_node("TitleLabel") as Label
	coop_title.text = Locale.tr_key(&"course_world.mp_coop")
	coop_title.add_theme_font_override("font", font)
	_coop_sub_label.text = Locale.tr_key(&"course_world.mp_coop_desc")
	_coop_sub_label.add_theme_font_override("font", font)
	var vs_title: Label = _versus_btn.get_node("TitleLabel") as Label
	vs_title.text = Locale.tr_key(&"course_world.mp_versus")
	vs_title.add_theme_font_override("font", font)
	_versus_rank_badge.add_theme_font_override("font", font)
	_mp_friends_title.text = Locale.tr_key(&"course_world.mp_friends")
	_mp_friends_title.add_theme_font_override("font", font)
	_room_mode_option.set_item_text(0, Locale.tr_key(&"course_world.mp_versus"))
	_room_mode_option.set_item_text(1, Locale.tr_key(&"course_world.mp_coop"))
	_room_players_option.set_item_text(0, Locale.tr_key(&"course_world.mp_max_players") % 2)
	_room_players_option.set_item_text(1, Locale.tr_key(&"course_world.mp_max_players") % 3)
	_room_players_option.set_item_text(2, Locale.tr_key(&"course_world.mp_max_players") % 4)
	_create_room_btn.text = Locale.tr_key(&"course_world.mp_create_room")
	_create_room_btn.add_theme_font_override("font", font)
	_room_code_input.placeholder_text = Locale.tr_key(&"course_world.mp_room_code_placeholder")
	_room_code_input.add_theme_font_override("font", font)
	_join_room_btn.text = Locale.tr_key(&"course_world.mp_join_room")
	_join_room_btn.add_theme_font_override("font", font)
	_open_lan_lobby_btn.text = Locale.tr_key(&"course_world.mp_lan_lobby")
	_open_lan_lobby_btn.add_theme_font_override("font", font)
	_mp_status_label.add_theme_font_override("font", font)

	_endless_tabs["easy"].text = Locale.tr_key(&"course_world.endless_easy")
	_endless_tabs["normal"].text = Locale.tr_key(&"course_world.endless_normal")
	_endless_tabs["expert"].text = Locale.tr_key(&"course_world.endless_expert")
	_endless_tabs["super_expert"].text = Locale.tr_key(&"course_world.endless_super_expert")
	for btn: Button in _endless_tabs.values():
		btn.add_theme_font_override("font", font)
	_endless_start_btn.text = Locale.tr_key(&"course_world.endless_start")
	_endless_start_btn.add_theme_font_override("font", font)
	_endless_lives_label.add_theme_font_override("font", font)
	_endless_best_label.add_theme_font_override("font", font)
	_update_endless_labels()


func _build_ui() -> void:
	_bg_rect = ColorRect.new()
	_bg_rect.name = "SubViewBackdrop"
	_bg_rect.color = BG_COURSES
	add_child(_bg_rect)

	_header_bar = Panel.new()
	_header_bar.name = "SubViewHeader"
	_header_style = StyleBoxFlat.new()
	_header_style.bg_color = HEADER_BG
	_header_bar.add_theme_stylebox_override("panel", _header_style)
	add_child(_header_bar)

	_header_icon = TextureRect.new()
	_header_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_header_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_header_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header_bar.add_child(_header_icon)

	_header_title = Label.new()
	_header_title.name = "SubViewTitle"
	_header_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_header_title.add_theme_color_override("font_color", Color.WHITE)
	_header_bar.add_child(_header_title)

	_build_courses_view()
	_build_leaderboards_view()
	_build_multiplayer_view()
	_build_endless_view()
	_build_courses_filter_modal()
	_build_course_detail_modal()

	_back_btn = HdSvgButton.new()
	_back_btn.name = "SubViewBackButton"
	_back_btn.texture_normal = BACK_TEX
	_back_btn.hover_ring = null
	_back_btn.pressed.connect(func() -> void:
		GM.audio_play_sound(A.snd_back, 0.0, false)
		back_requested.emit()
	)
	add_child(_back_btn)


func _build_courses_view() -> void:
	_courses_view = Control.new()
	_courses_view.name = "CoursesView"
	add_child(_courses_view)

	var specs: Array[Array] = [
		["popular", "CoursesTabPopular"],
		["new", "CoursesTabNew"],
		["search", "CoursesTabSearch"],
		["downloaded", "CoursesTabDownloaded"],
	]
	for spec: Array in specs:
		var tab_id: String = spec[0]
		var btn: Button = _make_folder_tab(spec[1])
		btn.pressed.connect(func() -> void:
			GM.audio_play_sound(A.snd_select_tile, 0.0, false)
			_courses_active_tab = tab_id
			_reload_courses()
		)
		_courses_tab_btns[tab_id] = btn
		_courses_view.add_child(btn)

	_courses_filter_open_btn = _make_svg_side_button("CoursesFilterButton", BTN_SIDE_SEARCH_TEX)
	_courses_filter_label = Label.new()
	_courses_filter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_courses_filter_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_courses_filter_label.add_theme_color_override("font_color", Color("#9bf5ee"))
	_courses_filter_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_courses_filter_open_btn.add_child(_courses_filter_label)
	_courses_filter_open_btn.pressed.connect(func() -> void:
		GM.audio_play_sound(A.snd_panel_open, 0.0, false)
		_courses_filter_modal.show()
	)
	_courses_view.add_child(_courses_filter_open_btn)

	_course_refresh_btn = _make_svg_side_button("CoursesRefreshButton", BTN_SIDE_REFRESH_TEX)
	_course_refresh_btn.pressed.connect(func() -> void:
		GM.audio_play_sound(A.snd_select_tile, 0.0, false)
		_reload_courses()
	)
	_courses_view.add_child(_course_refresh_btn)

	_course_scroll = ScrollContainer.new()
	_course_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_courses_view.add_child(_course_scroll)

	_course_list_box = VBoxContainer.new()
	_course_list_box.name = "CourseListBox"
	_course_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_course_list_box.add_theme_constant_override("separation", 12)
	_course_scroll.add_child(_course_list_box)

	_course_empty_label = Label.new()
	_course_empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_course_empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_course_empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_course_empty_label.add_theme_color_override("font_color", Color.WHITE)
	_courses_view.add_child(_course_empty_label)


func _build_courses_filter_modal() -> void:
	_courses_filter_modal = Control.new()
	_courses_filter_modal.name = "CoursesFilterModal"
	_courses_filter_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	_courses_filter_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_courses_filter_modal.hide()
	add_child(_courses_filter_modal)

	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.03, 0.06, 0.12, 0.62)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_courses_filter_modal.add_child(shade)

	_courses_filter_card = Panel.new()
	var card_style: StyleBoxFlat = StyleBoxFlat.new()
	card_style.bg_color = CARD_CREAM
	card_style.border_color = Color("#d8b030")
	card_style.border_width_top = 8
	card_style.set_corner_radius_all(16)
	_courses_filter_card.add_theme_stylebox_override("panel", card_style)
	_courses_filter_modal.add_child(_courses_filter_card)

	_course_filter_close_btn = HdSvgButton.new()
	_course_filter_close_btn.texture_normal = CLOSE_TEX
	_course_filter_close_btn.pressed.connect(_courses_filter_modal.hide)
	_courses_filter_card.add_child(_course_filter_close_btn)

	_course_search_input = LineEdit.new()
	_course_search_input.name = "CourseSearchInput"
	_course_search_input.text_submitted.connect(func(_t: String) -> void:
		_courses_filter_modal.hide()
		_reload_courses()
	)
	_courses_filter_card.add_child(_course_search_input)

	_course_style_filter = OptionButton.new()
	_course_style_filter.name = "CourseStyleFilter"
	for item: String in ["Any", "SMB", "SMB3", "SMW", "NSMBU"]:
		_course_style_filter.add_item(item)
	_courses_filter_card.add_child(_course_style_filter)

	_course_diff_filter = OptionButton.new()
	_course_diff_filter.name = "CourseDifficultyFilter"
	for _i: int in 5:
		_course_diff_filter.add_item("")
	_courses_filter_card.add_child(_course_diff_filter)

	_course_filter_ok_btn = _make_yellow_button("CourseFilterOkButton")
	_course_filter_ok_btn.pressed.connect(func() -> void:
		GM.audio_play_sound(A.snd_aceptar, 0.0, false)
		_courses_filter_modal.hide()
		_reload_courses()
	)
	_courses_filter_card.add_child(_course_filter_ok_btn)


func _build_course_detail_modal() -> void:
	_course_detail_modal = Control.new()
	_course_detail_modal.name = "CourseDetailModal"
	_course_detail_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	_course_detail_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_course_detail_modal.hide()
	add_child(_course_detail_modal)

	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.03, 0.06, 0.12, 0.65)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_course_detail_modal.add_child(shade)

	_course_detail_card = Panel.new()
	var card_style: StyleBoxFlat = StyleBoxFlat.new()
	card_style.bg_color = CARD_CREAM
	card_style.border_color = YELLOW_BTN
	card_style.border_width_top = 8
	card_style.set_corner_radius_all(18)
	card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.36)
	card_style.shadow_size = 14
	_course_detail_card.add_theme_stylebox_override("panel", card_style)
	_course_detail_modal.add_child(_course_detail_card)

	_course_detail_style_lbl = Label.new()
	_course_detail_style_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_course_detail_style_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_course_detail_style_lbl.add_theme_color_override("font_color", Color.WHITE)
	_course_detail_card.add_child(_course_detail_style_lbl)

	_course_detail_title_lbl = Label.new()
	_course_detail_title_lbl.add_theme_color_override("font_color", MAROON_TEXT)
	_course_detail_card.add_child(_course_detail_title_lbl)

	_course_detail_id_lbl = Label.new()
	_course_detail_id_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_course_detail_id_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_course_detail_id_lbl.add_theme_color_override("font_color", MAROON_TEXT)
	_course_detail_id_lbl.add_theme_stylebox_override("normal", HdUiFonts.capsule_style(Color("#eee8cf"), 8, 12.0, 4.0))
	_course_detail_card.add_child(_course_detail_id_lbl)

	_course_detail_close_btn = HdSvgButton.new()
	_course_detail_close_btn.name = "CourseDetailCloseButton"
	_course_detail_close_btn.texture_normal = CLOSE_TEX
	_course_detail_close_btn.pressed.connect(_course_detail_modal.hide)
	_course_detail_card.add_child(_course_detail_close_btn)

	var avatar_box: TextureRect = TextureRect.new()
	avatar_box.name = "DetailAvatarFrame"
	avatar_box.texture = TILE_AVATAR_TEX
	avatar_box.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar_box.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	avatar_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_course_detail_card.add_child(avatar_box)

	var avatar_mii: TextureRect = TextureRect.new()
	avatar_mii.name = "DetailAvatarMii"
	avatar_mii.texture = MII_AVATAR_TEX
	avatar_mii.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar_mii.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	avatar_mii.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	avatar_mii.offset_left = 6.0
	avatar_mii.offset_top = 6.0
	avatar_mii.offset_right = -6.0
	avatar_mii.offset_bottom = -6.0
	avatar_mii.mouse_filter = Control.MOUSE_FILTER_IGNORE
	avatar_box.add_child(avatar_mii)

	_course_detail_author_lbl = Label.new()
	_course_detail_author_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_course_detail_author_lbl.add_theme_color_override("font_color", MAROON_TEXT)
	_course_detail_card.add_child(_course_detail_author_lbl)

	_course_detail_desc_lbl = Label.new()
	_course_detail_desc_lbl.name = "DetailDescriptionLabel"
	_course_detail_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_course_detail_desc_lbl.add_theme_color_override("font_color", Color("#7d4f43"))
	_course_detail_card.add_child(_course_detail_desc_lbl)

	var stat_strip: Panel = Panel.new()
	stat_strip.name = "DetailStatStrip"
	var strip_st: StyleBoxFlat = StyleBoxFlat.new()
	strip_st.bg_color = Color("#eee8cf")
	strip_st.set_corner_radius_all(12)
	stat_strip.add_theme_stylebox_override("panel", strip_st)
	_course_detail_card.add_child(stat_strip)

	var hstats: HBoxContainer = HBoxContainer.new()
	hstats.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hstats.alignment = BoxContainer.ALIGNMENT_CENTER
	hstats.add_theme_constant_override("separation", 20)
	stat_strip.add_child(hstats)

	_course_detail_likes_lbl = _add_stat_chip(hstats, ICON_HEART_TEX)
	_course_detail_plays_lbl = _add_stat_chip(hstats, ICON_FOOTPRINTS_TEX)
	_course_detail_clear_lbl = _add_stat_chip(hstats, ICON_CLEAR_FLAG_TEX)
	_course_detail_record_lbl = _add_stat_chip(hstats, ICON_RECORD_TIMER_TEX)

	_course_detail_play_btn = _make_yellow_button("DetailPlayButton")
	_course_detail_play_btn.icon = ICON_PLAY_TEX
	_course_detail_play_btn.expand_icon = true
	_course_detail_play_btn.pressed.connect(func() -> void: _play_course(_detail_course))
	_course_detail_card.add_child(_course_detail_play_btn)

	_course_detail_mp_btn = _make_yellow_button("DetailMultiplayerButton")
	_course_detail_mp_btn.icon = ICON_MP_GROUP_TEX
	_course_detail_mp_btn.expand_icon = true
	_course_detail_mp_btn.pressed.connect(func() -> void: _host_detail_course_multiplayer())
	_course_detail_card.add_child(_course_detail_mp_btn)

	_course_detail_dl_btn = _make_pill_white_button("DetailDownloadButton")
	_course_detail_dl_btn.icon = ICON_DOWNLOAD_TEX
	_course_detail_dl_btn.expand_icon = true
	_course_detail_dl_btn.pressed.connect(func() -> void: _download_course(_detail_course))
	_course_detail_card.add_child(_course_detail_dl_btn)


func _build_leaderboards_view() -> void:
	_leaderboards_view = Control.new()
	_leaderboards_view.name = "LeaderboardsView"
	add_child(_leaderboards_view)

	var specs: Array[Array] = [
		["maker_points", "LbTabPoints"],
		["clears", "LbTabClears"],
		["versus", "LbTabVersus"],
	]
	for spec: Array in specs:
		var tab_id: String = spec[0]
		var btn: Button = _make_folder_tab(spec[1])
		btn.pressed.connect(func() -> void:
			GM.audio_play_sound(A.snd_select_tile, 0.0, false)
			_lb_active_tab = tab_id
			_reload_leaderboards()
		)
		_lb_tab_btns[tab_id] = btn
		_leaderboards_view.add_child(btn)

	_lb_refresh_btn = _make_side_tool_button("LbRefreshButton", ICON_REFRESH_TEX)
	_lb_refresh_btn.pressed.connect(func() -> void:
		GM.audio_play_sound(A.snd_select_tile, 0.0, false)
		_reload_leaderboards()
	)
	_leaderboards_view.add_child(_lb_refresh_btn)

	_lb_scroll = ScrollContainer.new()
	_lb_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_leaderboards_view.add_child(_lb_scroll)

	_lb_list_box = VBoxContainer.new()
	_lb_list_box.name = "LeaderboardListBox"
	_lb_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lb_list_box.add_theme_constant_override("separation", 10)
	_lb_scroll.add_child(_lb_list_box)

	_lb_empty_label = Label.new()
	_lb_empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lb_empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lb_empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lb_empty_label.add_theme_color_override("font_color", Color.WHITE)
	_leaderboards_view.add_child(_lb_empty_label)


func _build_multiplayer_view() -> void:
	_multiplayer_view = Control.new()
	_multiplayer_view.name = "MultiplayerView"
	add_child(_multiplayer_view)

	_mp_goal_decor = TextureRect.new()
	_mp_goal_decor.texture = ICON_GOAL_FLAG_TEX
	_mp_goal_decor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mp_goal_decor.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_mp_goal_decor.modulate = Color(1.0, 1.0, 1.0, 0.38)
	_mp_goal_decor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_multiplayer_view.add_child(_mp_goal_decor)

	_mp_global_title = Label.new()
	_mp_global_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mp_global_title.add_theme_color_override("font_color", Color.WHITE)
	_multiplayer_view.add_child(_mp_global_title)

	_coop_btn = _make_yellow_button("CoopModeButton")
	_coop_btn.pressed.connect(func() -> void: _on_queue_match("coop"))
	_multiplayer_view.add_child(_coop_btn)

	_coop_icon_rect = TextureRect.new()
	_coop_icon_rect.texture = ICON_COOP_TEX
	_coop_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_coop_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_coop_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coop_btn.add_child(_coop_icon_rect)

	var coop_title: Label = Label.new()
	coop_title.name = "TitleLabel"
	coop_title.add_theme_color_override("font_color", MAROON_TEXT)
	coop_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coop_btn.add_child(coop_title)

	_coop_sub_label = Label.new()
	_coop_sub_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_coop_sub_label.add_theme_color_override("font_color", Color("#7c3e18"))
	_coop_sub_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coop_btn.add_child(_coop_sub_label)

	_versus_btn = _make_yellow_button("VersusModeButton")
	_versus_btn.pressed.connect(func() -> void: _on_queue_match("versus"))
	_multiplayer_view.add_child(_versus_btn)

	_versus_icon_rect = TextureRect.new()
	_versus_icon_rect.texture = ICON_VERSUS_TEX
	_versus_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_versus_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_versus_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_versus_btn.add_child(_versus_icon_rect)

	var vs_title: Label = Label.new()
	vs_title.name = "TitleLabel"
	vs_title.add_theme_color_override("font_color", MAROON_TEXT)
	vs_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_versus_btn.add_child(vs_title)

	_versus_rank_slot = TextureRect.new()
	_versus_rank_slot.texture = BG_RANK_SLOT_TEX
	_versus_rank_slot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_versus_rank_slot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_versus_rank_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_versus_btn.add_child(_versus_rank_slot)

	_versus_rank_badge = Label.new()
	_versus_rank_badge.text = "D"
	_versus_rank_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_versus_rank_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_versus_rank_badge.add_theme_color_override("font_color", MAROON_TEXT)
	_versus_rank_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_versus_rank_slot.add_child(_versus_rank_badge)

	_mp_table_btn = HdSvgButton.new()
	_mp_table_btn.name = "MpTableButton"
	_mp_table_btn.texture_normal = BTN_MP_TABLE_TEX
	_mp_table_btn.hover_ring = null
	_mp_table_btn.pressed.connect(func() -> void:
		_lb_active_tab = "versus"
		open_section("leaderboards")
	)
	_multiplayer_view.add_child(_mp_table_btn)

	_mp_chat_btn = HdSvgButton.new()
	_mp_chat_btn.name = "MpChatButton"
	_mp_chat_btn.texture_normal = BTN_MP_CHAT_TEX
	_mp_chat_btn.hover_ring = null
	_mp_chat_btn.pressed.connect(func() -> void: status_notice.emit(Locale.tr_key(&"course_world.backend_pending")))
	_multiplayer_view.add_child(_mp_chat_btn)

	_mp_help_btn = HdSvgButton.new()
	_mp_help_btn.name = "MpHelpButton"
	_mp_help_btn.texture_normal = BTN_MP_HELP_TEX
	_mp_help_btn.hover_ring = null
	_mp_help_btn.pressed.connect(func() -> void: status_notice.emit(Locale.tr_key(&"course_world.mp_versus_desc")))
	_multiplayer_view.add_child(_mp_help_btn)

	_open_lan_lobby_btn = _make_yellow_button("OpenLanLobbyButton")
	_open_lan_lobby_btn.icon = ICON_MP_GROUP_TEX
	_open_lan_lobby_btn.expand_icon = true
	_open_lan_lobby_btn.pressed.connect(func() -> void:
		NativeUI.close_panels()
		NativeUI.show_multiplayer_lobby()
	)
	_multiplayer_view.add_child(_open_lan_lobby_btn)

	_mp_friends_panel = Panel.new()
	var friends_st: StyleBoxFlat = StyleBoxFlat.new()
	friends_st.bg_color = Color(0.45, 0.22, 0.02, 0.35)
	friends_st.set_corner_radius_all(18)
	_mp_friends_panel.add_theme_stylebox_override("panel", friends_st)
	_multiplayer_view.add_child(_mp_friends_panel)

	_mp_friends_title = Label.new()
	_mp_friends_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mp_friends_title.add_theme_color_override("font_color", Color.WHITE)
	_multiplayer_view.add_child(_mp_friends_title)

	_room_mode_option = OptionButton.new()
	_room_mode_option.name = "RoomModeOption"
	_room_mode_option.add_item("Versus")
	_room_mode_option.add_item("Co-op")
	_multiplayer_view.add_child(_room_mode_option)

	_room_players_option = OptionButton.new()
	_room_players_option.name = "RoomPlayersOption"
	_room_players_option.add_item("2")
	_room_players_option.add_item("3")
	_room_players_option.add_item("4")
	_room_players_option.select(2)
	_multiplayer_view.add_child(_room_players_option)

	_create_room_btn = _make_yellow_button("CreateRoomButton")
	_create_room_btn.pressed.connect(_on_create_room)
	_multiplayer_view.add_child(_create_room_btn)

	_room_code_input = LineEdit.new()
	_room_code_input.name = "RoomCodeInput"
	_multiplayer_view.add_child(_room_code_input)

	_join_room_btn = _make_yellow_button("JoinRoomButton")
	_join_room_btn.pressed.connect(_on_join_room)
	_multiplayer_view.add_child(_join_room_btn)

	_mp_status_label = Label.new()
	_mp_status_label.name = "MultiplayerStatusLabel"
	_mp_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mp_status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_mp_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mp_status_label.add_theme_color_override("font_color", MAROON_TEXT)
	_mp_status_label.add_theme_stylebox_override("normal", HdUiFonts.capsule_style(CARD_CREAM, 12, 16.0, 10.0))
	_mp_status_label.hide()
	_multiplayer_view.add_child(_mp_status_label)


func _build_endless_view() -> void:
	_endless_view = Control.new()
	_endless_view.name = "EndlessView"
	add_child(_endless_view)

	var specs: Array[Array] = [
		["easy", "EndlessCardEasy"],
		["normal", "EndlessCardNormal"],
		["expert", "EndlessCardExpert"],
		["super_expert", "EndlessCardSuperExpert"],
	]
	for spec: Array in specs:
		var diff_id: String = spec[0]
		var tab: Button = _make_folder_tab(spec[1])
		tab.pressed.connect(func() -> void:
			GM.audio_play_sound(A.snd_select_tile, 0.0, false)
			_select_endless_difficulty(diff_id)
		)
		_endless_tabs[diff_id] = tab
		_endless_view.add_child(tab)

	_endless_stage_panel = Panel.new()
	_endless_stage_panel.name = "EndlessStagePanel"
	_endless_stage_style = StyleBoxFlat.new()
	_endless_stage_style.bg_color = ENDLESS_CARD_COLORS["easy"]
	_endless_stage_style.set_corner_radius_all(18)
	_endless_stage_panel.add_theme_stylebox_override("panel", _endless_stage_style)
	_endless_view.add_child(_endless_stage_panel)

	_endless_lives_label = Label.new()
	_endless_lives_label.add_theme_color_override("font_color", Color.WHITE)
	_endless_stage_panel.add_child(_endless_lives_label)

	_endless_best_label = Label.new()
	_endless_best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_endless_best_label.add_theme_color_override("font_color", Color.WHITE)
	_endless_best_label.add_theme_stylebox_override(
		"normal", HdUiFonts.capsule_style(Color(0.0, 0.0, 0.0, 0.25), 14, 14.0, 4.0)
	)
	_endless_stage_panel.add_child(_endless_best_label)

	_endless_map = _EndlessRouteCanvas.new()
	_endless_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_endless_stage_panel.add_child(_endless_map)

	_endless_start_btn = _make_yellow_button("EndlessStartButton")
	_endless_start_btn.icon = ICON_PLAY_TEX
	_endless_start_btn.expand_icon = true
	_endless_start_btn.pressed.connect(func() -> void:
		var res: CourseWorldService.ServiceResult = CourseWorldService.active().start_endless(_endless_active_diff)
		status_notice.emit(res.message)
	)
	_endless_stage_panel.add_child(_endless_start_btn)


func _make_svg_side_button(node_name: String, bg_tex: Texture2D) -> Button:
	var btn: Button = Button.new()
	btn.name = node_name
	btn.focus_mode = Control.FOCUS_NONE
	var empty_st: StyleBoxEmpty = StyleBoxEmpty.new()
	btn.add_theme_stylebox_override("normal", empty_st)
	btn.add_theme_stylebox_override("hover", empty_st)
	btn.add_theme_stylebox_override("pressed", empty_st)
	var tex_rect: TextureRect = TextureRect.new()
	tex_rect.texture = bg_tex
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(tex_rect)
	return btn


func _add_stat_chip(parent: Control, icon_tex: Texture2D) -> Label:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	var icon_r: TextureRect = TextureRect.new()
	icon_r.texture = icon_tex
	icon_r.custom_minimum_size = Vector2(20.0, 20.0)
	icon_r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon_r)
	var lbl: Label = Label.new()
	lbl.add_theme_color_override("font_color", MAROON_TEXT)
	row.add_child(lbl)
	return lbl


func _make_folder_tab(node_name: String) -> Button:
	var btn: Button = Button.new()
	btn.name = node_name
	btn.focus_mode = Control.FOCUS_NONE
	return btn


func _make_side_tool_button(node_name: String, icon_tex: Texture2D) -> Button:
	var btn: Button = Button.new()
	btn.name = node_name
	btn.focus_mode = Control.FOCUS_NONE
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color(1.0, 1.0, 1.0, 0.26)
	st.set_corner_radius_all(14)
	var hov: StyleBoxFlat = st.duplicate() as StyleBoxFlat
	hov.bg_color = Color(1.0, 1.0, 1.0, 0.38)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", st)
	btn.add_theme_color_override("font_color", Color.WHITE)
	if icon_tex != null:
		btn.icon = icon_tex
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		btn.expand_icon = true
	return btn


func _make_yellow_button(node_name: String) -> Button:
	var btn: Button = Button.new()
	btn.name = node_name
	btn.focus_mode = Control.FOCUS_NONE
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = YELLOW_BTN
	st.border_color = YELLOW_SHADOW
	st.border_width_bottom = 5
	st.set_corner_radius_all(14)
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


func _apply_folder_tab_style(btn: Button, active: bool, active_bg: Color, idle_bg: Color, idle_text: Color) -> void:
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = active_bg if active else idle_bg
	st.corner_radius_top_left = 12
	st.corner_radius_top_right = 12
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", st)
	btn.add_theme_stylebox_override("pressed", st)
	var col: Color = Color.WHITE if active else idle_text
	btn.add_theme_color_override("font_color", col)
	btn.add_theme_color_override("font_hover_color", col)
	btn.add_theme_color_override("font_pressed_color", col)


func _update_section_theme() -> void:
	match _active_section:
		"courses":
			_bg_rect.color = BG_COURSES
			_header_icon.texture = ICON_COURSES
			_header_title.text = Locale.tr_key(&"course_world.courses")
		"leaderboards":
			_bg_rect.color = BG_LEADERBOARDS
			_header_icon.texture = ICON_LEADERBOARD
			_header_title.text = Locale.tr_key(&"course_world.leaderboards")
		"multiplayer":
			_bg_rect.color = BG_MULTIPLAYER
			_header_icon.texture = ICON_ANTENNA
			_header_title.text = Locale.tr_key(&"course_world.multiplayer")
		"endless":
			_bg_rect.color = BG_ENDLESS
			_header_icon.texture = ICON_ENDLESS
			_header_title.text = Locale.tr_key(&"course_world.endless")


func _select_endless_difficulty(diff_id: String) -> void:
	_endless_active_diff = diff_id
	_endless_stage_style.bg_color = ENDLESS_CARD_COLORS.get(diff_id, ENDLESS_CARD_COLORS["easy"])
	for key: String in _endless_tabs:
		_apply_folder_tab_style(
			_endless_tabs[key], key == diff_id, TAB_ENDLESS_ACTIVE, TAB_ENDLESS_IDLE, TAB_ENDLESS_TEXT
		)
	_update_endless_labels()


func _update_endless_labels() -> void:
	var lives: int = ENDLESS_LIVES.get(_endless_active_diff, 5)
	_endless_lives_label.text = Locale.tr_key(&"course_world.endless_lives") % lives
	_endless_best_label.text = Locale.tr_key(&"course_world.endless_best") % 0


func _reload_courses() -> void:
	_courses_req_seq += 1
	var req_seq: int = _courses_req_seq
	for child: Node in _course_list_box.get_children():
		_course_list_box.remove_child(child)
		child.queue_free()

	for tab_id: String in _courses_tab_btns:
		_apply_folder_tab_style(
			_courses_tab_btns[tab_id], tab_id == _courses_active_tab, BG_COURSES, TAB_COURSES_IDLE, TAB_COURSES_TEXT
		)

	var raw_query: String = _course_search_input.text.strip_edges()
	var style_idx: int = _course_style_filter.selected
	var style_val: String = "" if style_idx <= 0 else _course_style_filter.get_item_text(style_idx)
	var diff_keys: Array[String] = ["", "easy", "normal", "expert", "super_expert"]
	var diff_val: String = diff_keys[clampi(_course_diff_filter.selected, 0, diff_keys.size() - 1)]

	_course_empty_label.text = Locale.tr_key(&"course_world.loading")
	_course_empty_label.show()

	var service: CourseWorldService = CourseWorldService.active()
	var res: CourseWorldService.ServiceResult
	if _courses_active_tab != "downloaded" and _is_course_id_query(raw_query):
		var lookup_res: CourseWorldService.ServiceResult = await service.lookup_id_async(self, raw_query)
		if not is_inside_tree() or req_seq != _courses_req_seq:
			return
		if lookup_res.ok and lookup_res.single_course != null:
			res = CourseWorldService.ServiceResult.new()
			res.ok = true
			res.offline = lookup_res.offline
			res.message = lookup_res.message
			res.courses.append(lookup_res.single_course)
		elif not raw_query.contains("-"):
			res = await service.fetch_courses_async(
				self, _courses_active_tab, raw_query, style_val, diff_val
			)
		else:
			res = lookup_res
	else:
		res = await service.fetch_courses_async(
			self, _courses_active_tab, raw_query, style_val, diff_val
		)
	if not is_inside_tree() or req_seq != _courses_req_seq:
		return
	connection_state_changed.emit()

	if res.courses.is_empty():
		_course_empty_label.text = res.message if not res.message.is_empty() else (
			Locale.tr_key(&"course_world.empty_downloaded") if _courses_active_tab == "downloaded"
			else Locale.tr_key(&"course_world.empty_courses")
		)
		_course_empty_label.show()
		return

	_course_empty_label.hide()
	var font: Font = HdUiFonts.for_locale()
	var s: float = maxf(0.5, _last_scale)
	for course: CourseWorldService.CourseSummary in res.courses:
		var card: PanelContainer = PanelContainer.new()
		card.custom_minimum_size = Vector2(0.0, 128.0 * s)
		var card_st: StyleBoxFlat = StyleBoxFlat.new()
		card_st.bg_color = CARD_CREAM
		card_st.border_color = Color("#d8d2bc")
		card_st.border_width_bottom = 4
		card_st.set_corner_radius_all(14)
		card_st.content_margin_left = 12.0 * s
		card_st.content_margin_right = 14.0 * s
		card_st.content_margin_top = 10.0 * s
		card_st.content_margin_bottom = 10.0 * s
		card.add_theme_stylebox_override("panel", card_st)
		_course_list_box.add_child(card)

		var hbox: HBoxContainer = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", int(round(14.0 * s)))
		card.add_child(hbox)

		# Left column: Style banner stacked above 16:9 stylized preview frame
		var thumb_col: VBoxContainer = VBoxContainer.new()
		thumb_col.custom_minimum_size = Vector2(146.0 * s, 0.0)
		thumb_col.add_theme_constant_override("separation", int(round(4.0 * s)))
		hbox.add_child(thumb_col)

		var badge: Label = Label.new()
		badge.text = course.style
		badge.custom_minimum_size = Vector2(0.0, 24.0 * s)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.add_theme_font_override("font", font)
		badge.add_theme_font_size_override("font_size", maxi(11, int(round(13.0 * s))))
		badge.add_theme_color_override("font_color", Color.WHITE)
		badge.add_theme_stylebox_override(
			"normal", HdUiFonts.capsule_style(STYLE_BADGE_COLORS.get(course.style, BG_COURSES), 6, 6.0, 2.0)
		)
		thumb_col.add_child(badge)

		var preview: Panel = Panel.new()
		preview.custom_minimum_size = Vector2(146.0 * s, 74.0 * s)
		var prev_st: StyleBoxFlat = StyleBoxFlat.new()
		prev_st.bg_color = Color("#eee8cf")
		prev_st.set_corner_radius_all(8)
		preview.add_theme_stylebox_override("panel", prev_st)
		thumb_col.add_child(preview)

		var wm: TextureRect = TextureRect.new()
		wm.texture = ICON_COURSES
		wm.modulate = Color(0.55, 0.45, 0.35, 0.24)
		wm.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		wm.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		wm.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		wm.custom_minimum_size = Vector2(40.0 * s, 40.0 * s)
		wm.position = Vector2(53.0 * s, 17.0 * s)
		wm.size = Vector2(40.0 * s, 40.0 * s)
		preview.add_child(wm)

		if course.downloaded:
			var clear_stk: TextureRect = TextureRect.new()
			clear_stk.texture = STICKER_CLEAR_TEX
			clear_stk.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			clear_stk.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			clear_stk.position = Vector2(6.0 * s, 6.0 * s)
			clear_stk.size = Vector2(22.0 * s, 26.0 * s)
			preview.add_child(clear_stk)

		# Center column: Title, Author row with Mii avatar, SVG stats row
		var text_col: VBoxContainer = VBoxContainer.new()
		text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_col.alignment = BoxContainer.ALIGNMENT_CENTER
		text_col.add_theme_constant_override("separation", int(round(6.0 * s)))
		hbox.add_child(text_col)

		var title_lbl: Label = Label.new()
		title_lbl.text = course.title
		title_lbl.add_theme_font_override("font", font)
		title_lbl.add_theme_font_size_override("font_size", maxi(15, int(round(19.0 * s))))
		title_lbl.add_theme_color_override("font_color", MAROON_TEXT)
		text_col.add_child(title_lbl)

		var author_row: HBoxContainer = HBoxContainer.new()
		author_row.add_theme_constant_override("separation", int(round(8.0 * s)))
		text_col.add_child(author_row)

		var mini_av: TextureRect = TextureRect.new()
		mini_av.texture = MII_AVATAR_TEX
		mini_av.custom_minimum_size = Vector2(20.0 * s, 24.0 * s)
		mini_av.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mini_av.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		author_row.add_child(mini_av)

		var author_lbl: Label = Label.new()
		author_lbl.text = course.author
		author_lbl.add_theme_font_override("font", font)
		author_lbl.add_theme_font_size_override("font_size", maxi(12, int(round(14.0 * s))))
		author_lbl.add_theme_color_override("font_color", Color("#7d4f43"))
		author_row.add_child(author_lbl)

		var stats_row: HBoxContainer = HBoxContainer.new()
		stats_row.add_theme_constant_override("separation", int(round(14.0 * s)))
		text_col.add_child(stats_row)
		_append_inline_stat(stats_row, ICON_HEART_TEX, str(course.likes), font, s)
		_append_inline_stat(stats_row, ICON_FOOTPRINTS_TEX, str(course.plays), font, s)
		_append_inline_stat(stats_row, ICON_CLEAR_FLAG_TEX, "%.1f%%" % course.clear_rate, font, s)
		_append_inline_stat(stats_row, ICON_TAG_TEX, course.difficulty.capitalize(), font, s)

		# Right column: Play + Download + Course ID/Details
		var action_col: VBoxContainer = VBoxContainer.new()
		action_col.alignment = BoxContainer.ALIGNMENT_CENTER
		action_col.add_theme_constant_override("separation", int(round(5.0 * s)))
		hbox.add_child(action_col)

		var picked: CourseWorldService.CourseSummary = course
		var play_btn: Button = _make_yellow_button("CourseActionButton")
		play_btn.text = Locale.tr_key(&"course_world.play_now")
		play_btn.icon = ICON_PLAY_TEX
		play_btn.expand_icon = true
		play_btn.pressed.connect(func() -> void: _play_course(picked))
		play_btn.custom_minimum_size = Vector2(138.0 * s, 38.0 * s)
		play_btn.add_theme_font_override("font", font)
		play_btn.add_theme_font_size_override("font_size", maxi(12, int(round(14.0 * s))))
		action_col.add_child(play_btn)

		if course.local_filename.is_empty():
			var dl_btn: Button = _make_pill_white_button("CourseDownloadButton")
			var is_saved: bool = not course.downloaded_filename.is_empty() or course.downloaded
			dl_btn.text = Locale.tr_key(&"course_world.downloaded_badge") if is_saved \
				else Locale.tr_key(&"course_world.download")
			dl_btn.icon = ICON_DOWNLOAD_TEX
			dl_btn.expand_icon = true
			dl_btn.disabled = is_saved
			dl_btn.pressed.connect(func() -> void: _download_course(picked))
			dl_btn.custom_minimum_size = Vector2(138.0 * s, 30.0 * s)
			dl_btn.add_theme_font_override("font", font)
			dl_btn.add_theme_font_size_override("font_size", maxi(11, int(round(12.0 * s))))
			action_col.add_child(dl_btn)

		var detail_btn: Button = _make_pill_white_button("CourseDetailButton")
		detail_btn.text = course.course_id if not course.course_id.is_empty() else "ID"
		detail_btn.custom_minimum_size = Vector2(138.0 * s, 28.0 * s)
		detail_btn.add_theme_font_override("font", font)
		detail_btn.add_theme_font_size_override("font_size", maxi(11, int(round(12.0 * s))))
		detail_btn.pressed.connect(func() -> void: _open_course_detail(picked))
		action_col.add_child(detail_btn)


func _append_inline_stat(parent: Control, icon_tex: Texture2D, text_val: String, font: Font, s: float) -> void:
	var item: HBoxContainer = HBoxContainer.new()
	item.add_theme_constant_override("separation", int(round(4.0 * s)))
	parent.add_child(item)
	var ic: TextureRect = TextureRect.new()
	ic.texture = icon_tex
	ic.custom_minimum_size = Vector2(16.0 * s, 16.0 * s)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	item.add_child(ic)
	var lbl: Label = Label.new()
	lbl.text = text_val
	lbl.add_theme_font_override("font", font)
	lbl.add_theme_font_size_override("font_size", maxi(11, int(round(13.0 * s))))
	lbl.add_theme_color_override("font_color", MAROON_TEXT)
	item.add_child(lbl)


func _open_course_detail(course: CourseWorldService.CourseSummary) -> void:
	if course == null:
		return
	GM.audio_play_sound(A.snd_panel_open, 0.0, false)
	_detail_course = course
	_course_detail_style_lbl.text = course.style
	_course_detail_style_lbl.add_theme_stylebox_override(
		"normal", HdUiFonts.capsule_style(STYLE_BADGE_COLORS.get(course.style, BG_COURSES), 8, 10.0, 4.0)
	)
	_course_detail_title_lbl.text = course.title
	_course_detail_id_lbl.text = course.course_id
	_course_detail_author_lbl.text = course.author
	_course_detail_desc_lbl.text = course.description
	_course_detail_desc_lbl.visible = not course.description.is_empty()
	_course_detail_likes_lbl.text = str(course.likes)
	_course_detail_plays_lbl.text = str(course.plays)
	_course_detail_clear_lbl.text = "%.1f%%" % course.clear_rate
	_course_detail_record_lbl.text = _format_record_ms(course.world_record_ms)
	_refresh_detail_buttons()
	_course_detail_modal.show()


func _refresh_detail_buttons() -> void:
	if _course_detail_play_btn == null or _course_detail_dl_btn == null:
		return
	_course_detail_play_btn.visible = true
	if _detail_course == null or not _detail_course.local_filename.is_empty():
		_course_detail_dl_btn.visible = false
		return
	_course_detail_dl_btn.visible = true
	var is_saved: bool = not _detail_course.downloaded_filename.is_empty() or _detail_course.downloaded
	_course_detail_dl_btn.disabled = is_saved
	_course_detail_dl_btn.text = Locale.tr_key(&"course_world.downloaded_badge") if is_saved \
		else Locale.tr_key(&"course_world.download")


func _play_course(course: CourseWorldService.CourseSummary) -> void:
	if course == null or _course_action_busy:
		return
	if not course.downloaded_filename.is_empty():
		_course_detail_modal.hide()
		play_downloaded_course.emit(course.downloaded_filename)
		return
	if not course.local_filename.is_empty():
		_course_detail_modal.hide()
		play_local_course.emit(course.local_filename)
		return

	_course_action_busy = true
	status_notice.emit(Locale.tr_key(&"course_world.loading"))
	var res: CourseWorldService.ServiceResult = await CourseWorldService.active().fetch_course_document_async(
		self, course
	)
	_course_action_busy = false
	if not is_inside_tree():
		return
	connection_state_changed.emit()
	if res.ok and res.single_course != null and not res.single_course.document.is_empty():
		_course_detail_modal.hide()
		play_course_document.emit(res.single_course.document, course.title)
	elif not res.message.is_empty():
		status_notice.emit(res.message)


func _download_course(course: CourseWorldService.CourseSummary) -> void:
	if course == null or _course_action_busy:
		return
	_course_action_busy = true
	status_notice.emit(Locale.tr_key(&"course_world.downloading"))
	var dl: CourseWorldService.ServiceResult = await CourseWorldService.active().download_course_async(
		self, course
	)
	_course_action_busy = false
	if not is_inside_tree():
		return
	connection_state_changed.emit()
	if dl.ok and dl.single_course != null:
		course.downloaded = true
		course.downloaded_filename = dl.single_course.downloaded_filename
		if not dl.message.is_empty():
			status_notice.emit(dl.message)
		if _detail_course == course:
			_refresh_detail_buttons()
		_reload_courses()
	elif not dl.message.is_empty():
		status_notice.emit(dl.message)


func _is_course_id_query(raw_text: String) -> bool:
	var trimmed: String = raw_text.strip_edges()
	if trimmed.is_empty():
		return false
	var has_digit_or_hyphen: bool = false
	for i: int in trimmed.length():
		var ch: String = trimmed[i].to_upper()
		var is_alnum: bool = (ch >= "0" and ch <= "9") or (ch >= "A" and ch <= "Z")
		if ch >= "0" and ch <= "9":
			has_digit_or_hyphen = true
		elif ch == "-":
			has_digit_or_hyphen = true
		elif ch != " " and not is_alnum:
			return false
	var norm: String = CourseWorldService.normalize_id(trimmed)
	return has_digit_or_hyphen and norm.length() >= 6 and norm.length() <= 11


func _format_record_ms(record_ms: int) -> String:
	if record_ms <= 0:
		return "--:--"
	var total_sec: int = int(record_ms / 1000)
	var mins: int = int(total_sec / 60)
	var secs: int = total_sec % 60
	var ms: int = record_ms % 1000
	return "%02d:%02d.%03d" % [mins, secs, ms]


func _make_pill_white_button(node_name: String) -> Button:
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


func _reload_leaderboards() -> void:
	for child: Node in _lb_list_box.get_children():
		child.queue_free()

	for tab_id: String in _lb_tab_btns:
		_apply_folder_tab_style(
			_lb_tab_btns[tab_id], tab_id == _lb_active_tab, BG_LEADERBOARDS, TAB_LB_IDLE, TAB_LB_TEXT
		)

	var res: CourseWorldService.ServiceResult = CourseWorldService.active().fetch_leaderboard(_lb_active_tab)
	if res.makers.is_empty():
		_lb_empty_label.text = res.message if not res.message.is_empty() else Locale.tr_key(&"course_world.empty_leaderboard")
		_lb_empty_label.show()
		return

	_lb_empty_label.hide()
	var font: Font = HdUiFonts.for_locale()
	var s: float = maxf(0.5, _last_scale)
	for entry: CourseWorldService.MakerEntry in res.makers:
		var row: PanelContainer = PanelContainer.new()
		row.custom_minimum_size = Vector2(0.0, 68.0 * s)
		var row_st: StyleBoxFlat = StyleBoxFlat.new()
		row_st.bg_color = CARD_CREAM
		row_st.border_color = Color("#d8d2bc")
		row_st.border_width_bottom = 3
		row_st.set_corner_radius_all(12)
		row_st.content_margin_left = 14.0 * s
		row_st.content_margin_right = 18.0 * s
		row_st.content_margin_top = 8.0 * s
		row_st.content_margin_bottom = 8.0 * s
		row.add_theme_stylebox_override("panel", row_st)
		_lb_list_box.add_child(row)

		var hbox: HBoxContainer = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", int(round(14.0 * s)))
		row.add_child(hbox)

		var medal_col: Color = Color("#e0a81b") if entry.rank == 1 else (
			Color("#95a2b3") if entry.rank == 2 else (Color("#b86b35") if entry.rank == 3 else BG_LEADERBOARDS)
		)
		var rank_lbl: Label = Label.new()
		rank_lbl.text = "#%d" % entry.rank
		rank_lbl.custom_minimum_size = Vector2(54.0 * s, 38.0 * s)
		rank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rank_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rank_lbl.add_theme_font_override("font", font)
		rank_lbl.add_theme_font_size_override("font_size", maxi(14, int(round(17.0 * s))))
		rank_lbl.add_theme_color_override("font_color", Color.WHITE)
		rank_lbl.add_theme_stylebox_override("normal", HdUiFonts.capsule_style(medal_col, 10, 6.0, 2.0))
		hbox.add_child(rank_lbl)

		var av_wrap: TextureRect = TextureRect.new()
		av_wrap.texture = TILE_AVATAR_TEX
		av_wrap.custom_minimum_size = Vector2(46.0 * s, 46.0 * s)
		av_wrap.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		av_wrap.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hbox.add_child(av_wrap)

		var av_mii: TextureRect = TextureRect.new()
		av_mii.texture = MII_AVATAR_TEX
		av_mii.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		av_mii.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		av_mii.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		av_mii.offset_left = 4.0 * s
		av_mii.offset_top = 4.0 * s
		av_mii.offset_right = -4.0 * s
		av_mii.offset_bottom = -4.0 * s
		av_wrap.add_child(av_mii)

		var name_lbl: Label = Label.new()
		name_lbl.text = entry.name
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_override("font", font)
		name_lbl.add_theme_font_size_override("font_size", maxi(15, int(round(18.0 * s))))
		name_lbl.add_theme_color_override("font_color", MAROON_TEXT)
		hbox.add_child(name_lbl)

		var metric: int = entry.points if _lb_active_tab == "maker_points" else (
			entry.clears if _lb_active_tab == "clears" else entry.versus_wins
		)
		var score_lbl: Label = Label.new()
		score_lbl.text = str(metric)
		score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		score_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		score_lbl.add_theme_font_override("font", font)
		score_lbl.add_theme_font_size_override("font_size", maxi(15, int(round(19.0 * s))))
		score_lbl.add_theme_color_override("font_color", MAROON_TEXT)
		hbox.add_child(score_lbl)


func _host_detail_course_multiplayer() -> void:
	if not (CourseWorldService.active() is HttpCourseWorldService):
		var mock_res: CourseWorldService.ServiceResult = CourseWorldService.active().request_matchmaking("versus")
		status_notice.emit(mock_res.message)
		return
	if _detail_course == null or _course_action_busy:
		return
	_course_action_busy = true
	status_notice.emit(Locale.tr_key(&"course_world.mp_hosting_room"))
	var res: CourseWorldService.ServiceResult = await CourseWorldService.active().fetch_course_document_async(
		self, _detail_course
	)
	_course_action_busy = false
	if not is_inside_tree():
		return
	connection_state_changed.emit()
	if res.ok and res.single_course != null and not res.single_course.document.is_empty():
		var target_title: String = _detail_course.title
		var target_id: String = _detail_course.course_id
		var target_doc: Dictionary = res.single_course.document
		_course_detail_modal.hide()
		host_course_multiplayer.emit(target_doc, target_title, target_id, "versus")
	elif not res.message.is_empty():
		status_notice.emit(res.message)


func _on_queue_match(mode: String) -> void:
	if not (CourseWorldService.active() is HttpCourseWorldService):
		var mock_res: CourseWorldService.ServiceResult = CourseWorldService.active().request_matchmaking(mode)
		_show_mp_status(mock_res)
		return
	if _mp_action_busy:
		return
	_mp_action_busy = true
	_mp_status_label.text = Locale.tr_key(&"course_world.mp_searching")
	_mp_status_label.show()
	var dir_res: CourseWorldRoomDirectory.DirectoryResult = await _room_directory.find_quick_match_async(
		self, mode
	)
	_mp_action_busy = false
	if not is_inside_tree():
		return
	if dir_res.ok and dir_res.room != null:
		_mp_status_label.text = Locale.tr_key(&"course_world.mp_joining_room") % dir_res.room.room_code
		join_multiplayer_room.emit(dir_res.room.host_address, dir_res.room.port, dir_res.room.room_code)
	elif dir_res.ok:
		_mp_status_label.text = Locale.tr_key(&"course_world.mp_quick_hosting")
		status_notice.emit(_mp_status_label.text)
		create_multiplayer_room.emit(mode, 4)
	else:
		_mp_status_label.text = dir_res.message
		if not dir_res.message.is_empty():
			status_notice.emit(dir_res.message)


func _on_create_room() -> void:
	var mode: String = "versus" if _room_mode_option.selected == 0 else "coop"
	var max_p: int = _room_players_option.selected + 2
	if not (CourseWorldService.active() is HttpCourseWorldService):
		var mock_res: CourseWorldService.ServiceResult = CourseWorldService.active().create_friend_room(mode, max_p)
		_show_mp_status(mock_res)
		return
	_mp_status_label.text = Locale.tr_key(&"course_world.mp_hosting_room")
	_mp_status_label.show()
	create_multiplayer_room.emit(mode, max_p)


func _on_join_room() -> void:
	var raw_code: String = _room_code_input.text
	if not (CourseWorldService.active() is HttpCourseWorldService):
		var mock_res: CourseWorldService.ServiceResult = CourseWorldService.active().join_friend_room(raw_code)
		_show_mp_status(mock_res)
		return
	if _mp_action_busy:
		return
	if CourseWorldService.normalize_id(raw_code).length() < 4:
		_mp_status_label.text = Locale.tr_key(&"course_world.id_invalid")
		_mp_status_label.show()
		status_notice.emit(_mp_status_label.text)
		return
	_mp_action_busy = true
	_mp_status_label.text = Locale.tr_key(&"course_world.mp_searching")
	_mp_status_label.show()
	var dir_res: CourseWorldRoomDirectory.DirectoryResult = await _room_directory.lookup_room_async(
		self, raw_code
	)
	_mp_action_busy = false
	if not is_inside_tree():
		return
	if dir_res.ok and dir_res.room != null:
		_mp_status_label.text = Locale.tr_key(&"course_world.mp_joining_room") % dir_res.room.room_code
		join_multiplayer_room.emit(dir_res.room.host_address, dir_res.room.port, dir_res.room.room_code)
	else:
		_mp_status_label.text = dir_res.message
		if not dir_res.message.is_empty():
			status_notice.emit(dir_res.message)


func _show_mp_status(res: CourseWorldService.ServiceResult) -> void:
	if res.room != null and not res.room.room_code.is_empty():
		_mp_status_label.text = "%s [%s] (%d/%d) %s" % [
			res.room.mode.capitalize(),
			res.room.room_code,
			res.room.player_count,
			res.room.max_players,
			res.room.status_text,
		]
	else:
		_mp_status_label.text = res.message
	_mp_status_label.show()
	if not res.message.is_empty():
		status_notice.emit(res.message)


func _layout_courses(body_size: Vector2, s: float) -> void:
	var tab_ids: Array[String] = ["popular", "new", "search", "downloaded"]
	var tab_h: float = 48.0 * s
	var tab_w: float = (body_size.x - 40.0 * s) / 4.0
	for i: int in tab_ids.size():
		var btn: Button = _courses_tab_btns[tab_ids[i]]
		btn.position = Vector2(12.0 * s + float(i) * (tab_w + 5.0 * s), 10.0 * s)
		btn.size = Vector2(tab_w, tab_h)
		btn.add_theme_font_size_override("font_size", maxi(13, int(round(16.0 * s))))

	var side_w: float = 104.0 * s
	var tool_y: float = tab_h + 36.0 * s
	_courses_filter_open_btn.position = Vector2(0.0, tool_y)
	_courses_filter_open_btn.size = Vector2(side_w, 86.0 * s)
	_courses_filter_label.position = Vector2(4.0 * s, 54.0 * s)
	_courses_filter_label.size = Vector2(side_w - 10.0 * s, 26.0 * s)
	_courses_filter_label.add_theme_font_size_override("font_size", maxi(11, int(round(13.0 * s))))

	_course_refresh_btn.position = Vector2(0.0, tool_y + 100.0 * s)
	_course_refresh_btn.size = Vector2(side_w, 48.0 * s)

	var list_x: float = side_w + 26.0 * s
	var list_y: float = tab_h + 26.0 * s
	var list_rect: Rect2 = Rect2(list_x, list_y, maxf(240.0 * s, body_size.x - list_x - 24.0 * s), body_size.y - list_y - 20.0 * s)
	_course_scroll.position = list_rect.position
	_course_scroll.size = list_rect.size
	_course_empty_label.position = list_rect.position
	_course_empty_label.size = list_rect.size
	_course_empty_label.add_theme_font_size_override("font_size", maxi(15, int(round(20.0 * s))))


func _layout_leaderboards(body_size: Vector2, s: float) -> void:
	var ids: Array[String] = ["maker_points", "clears", "versus"]
	var tab_h: float = 48.0 * s
	var tab_w: float = (body_size.x - 40.0 * s) / 3.0
	for i: int in ids.size():
		var btn: Button = _lb_tab_btns[ids[i]]
		btn.position = Vector2(12.0 * s + float(i) * (tab_w + 8.0 * s), 10.0 * s)
		btn.size = Vector2(tab_w, tab_h)
		btn.add_theme_font_size_override("font_size", maxi(13, int(round(16.0 * s))))

	var side_x: float = 20.0 * s
	var side_w: float = 98.0 * s
	_lb_refresh_btn.position = Vector2(side_x, tab_h + 36.0 * s)
	_lb_refresh_btn.size = Vector2(side_w, 72.0 * s)
	_lb_refresh_btn.add_theme_font_size_override("font_size", maxi(12, int(round(14.0 * s))))

	var list_x: float = side_x + side_w + 22.0 * s
	var list_y: float = tab_h + 26.0 * s
	var list_rect: Rect2 = Rect2(list_x, list_y, maxf(240.0 * s, body_size.x - list_x - 24.0 * s), body_size.y - list_y - 20.0 * s)
	_lb_scroll.position = list_rect.position
	_lb_scroll.size = list_rect.size
	_lb_empty_label.position = list_rect.position
	_lb_empty_label.size = list_rect.size
	_lb_empty_label.add_theme_font_size_override("font_size", maxi(15, int(round(20.0 * s))))


func _layout_multiplayer(body_size: Vector2, s: float) -> void:
	_mp_goal_decor.position = Vector2(body_size.x - 106.0 * s, body_size.y - 196.0 * s)
	_mp_goal_decor.size = Vector2(96.0, 174.0) * s

	var pad_x: float = 112.0 * s
	var col_w: float = (body_size.x - pad_x * 2.0 - 28.0 * s) * 0.5
	var y0: float = 24.0 * s

	_mp_global_title.position = Vector2(pad_x, y0)
	_mp_global_title.size = Vector2(body_size.x - pad_x * 2.0, 32.0 * s)
	_mp_global_title.add_theme_font_size_override("font_size", maxi(16, int(round(22.0 * s))))

	var card_y: float = y0 + 44.0 * s
	var card_h: float = 98.0 * s
	_coop_btn.position = Vector2(pad_x, card_y)
	_coop_btn.size = Vector2(col_w, card_h)
	_coop_icon_rect.position = Vector2(18.0 * s, (card_h - 46.0 * s) * 0.5)
	_coop_icon_rect.size = Vector2(46.0, 46.0) * s
	var coop_title: Label = _coop_btn.get_node("TitleLabel") as Label
	coop_title.position = Vector2(76.0 * s, 14.0 * s)
	coop_title.size = Vector2(col_w - 90.0 * s, 32.0 * s)
	coop_title.add_theme_font_size_override("font_size", maxi(15, int(round(20.0 * s))))
	_coop_sub_label.position = Vector2(76.0 * s, 46.0 * s)
	_coop_sub_label.size = Vector2(col_w - 92.0 * s, 44.0 * s)
	_coop_sub_label.add_theme_font_size_override("font_size", maxi(10, int(round(12.0 * s))))

	_versus_btn.position = Vector2(pad_x + col_w + 28.0 * s, card_y)
	_versus_btn.size = Vector2(col_w, card_h)
	_versus_icon_rect.position = Vector2(18.0 * s, (card_h - 42.0 * s) * 0.5)
	_versus_icon_rect.size = Vector2(54.0, 42.0) * s
	var vs_title: Label = _versus_btn.get_node("TitleLabel") as Label
	vs_title.position = Vector2(82.0 * s, (card_h - 36.0 * s) * 0.5)
	vs_title.size = Vector2(col_w - 178.0 * s, 36.0 * s)
	vs_title.add_theme_font_size_override("font_size", maxi(15, int(round(20.0 * s))))
	var slot_w: float = 84.0 * s
	_versus_rank_slot.position = Vector2(col_w - slot_w, 0.0)
	_versus_rank_slot.size = Vector2(slot_w, card_h - 5.0)
	_versus_rank_badge.position = Vector2(0.0, 4.0 * s)
	_versus_rank_badge.size = Vector2(slot_w, card_h - 28.0 * s)
	_versus_rank_badge.add_theme_font_size_override("font_size", maxi(18, int(round(26.0 * s))))

	var util_y: float = card_y + card_h + 14.0 * s
	var util_sz: Vector2 = Vector2(52.0, 52.0) * s
	_mp_table_btn.position = Vector2(pad_x, util_y)
	_mp_table_btn.size = util_sz
	_mp_chat_btn.position = Vector2(pad_x + 64.0 * s, util_y)
	_mp_chat_btn.size = util_sz
	_mp_help_btn.position = Vector2(pad_x + 128.0 * s, util_y)
	_mp_help_btn.size = util_sz

	var inner_w: float = body_size.x - pad_x * 2.0
	_open_lan_lobby_btn.position = Vector2(pad_x + inner_w - 240.0 * s, util_y)
	_open_lan_lobby_btn.size = Vector2(240.0 * s, util_sz.y)
	_open_lan_lobby_btn.add_theme_font_size_override("font_size", maxi(13, int(round(16.0 * s))))

	var friends_y: float = util_y + 64.0 * s
	_mp_friends_panel.position = Vector2(pad_x - 16.0 * s, friends_y - 10.0 * s)
	_mp_friends_panel.size = Vector2(inner_w + 32.0 * s, body_size.y - friends_y - 6.0 * s)

	_mp_friends_title.position = Vector2(pad_x, friends_y)
	_mp_friends_title.size = Vector2(inner_w, 32.0 * s)
	_mp_friends_title.add_theme_font_size_override("font_size", maxi(16, int(round(21.0 * s))))

	var row1_y: float = friends_y + 40.0 * s
	var row_h: float = 48.0 * s
	var opt_w: float = (inner_w - 220.0 * s) * 0.5
	_room_mode_option.position = Vector2(pad_x, row1_y)
	_room_mode_option.size = Vector2(opt_w, row_h)
	_room_players_option.position = Vector2(pad_x + opt_w + 14.0 * s, row1_y)
	_room_players_option.size = Vector2(opt_w, row_h)
	_create_room_btn.position = Vector2(pad_x + inner_w - 192.0 * s, row1_y)
	_create_room_btn.size = Vector2(192.0 * s, row_h)
	_create_room_btn.add_theme_font_size_override("font_size", maxi(13, int(round(17.0 * s))))

	var row2_y: float = row1_y + row_h + 14.0 * s
	_room_code_input.position = Vector2(pad_x, row2_y)
	_room_code_input.size = Vector2(inner_w - 206.0 * s, row_h)
	_room_code_input.add_theme_font_size_override("font_size", maxi(13, int(round(17.0 * s))))
	_join_room_btn.position = Vector2(pad_x + inner_w - 192.0 * s, row2_y)
	_join_room_btn.size = Vector2(192.0 * s, row_h)
	_join_room_btn.add_theme_font_size_override("font_size", maxi(13, int(round(17.0 * s))))

	_mp_status_label.position = Vector2(pad_x, row2_y + row_h + 12.0 * s)
	_mp_status_label.size = Vector2(inner_w, 50.0 * s)
	_mp_status_label.add_theme_font_size_override("font_size", maxi(13, int(round(16.0 * s))))


func _layout_endless(body_size: Vector2, s: float) -> void:
	var diffs: Array[String] = ["easy", "normal", "expert", "super_expert"]
	var tab_h: float = 48.0 * s
	var tab_w: float = (body_size.x - 40.0 * s) / 4.0
	for i: int in diffs.size():
		var btn: Button = _endless_tabs[diffs[i]]
		btn.position = Vector2(12.0 * s + float(i) * (tab_w + 5.0 * s), 10.0 * s)
		btn.size = Vector2(tab_w, tab_h)
		btn.add_theme_font_size_override("font_size", maxi(13, int(round(16.0 * s))))

	var card_pos: Vector2 = Vector2(118.0 * s, tab_h + 26.0 * s)
	var card_size: Vector2 = Vector2(body_size.x - 166.0 * s, body_size.y - tab_h - 62.0 * s)
	_endless_stage_panel.position = card_pos
	_endless_stage_panel.size = card_size

	_endless_lives_label.position = Vector2(28.0 * s, 20.0 * s)
	_endless_lives_label.size = Vector2(280.0 * s, 36.0 * s)
	_endless_lives_label.add_theme_font_size_override("font_size", maxi(15, int(round(22.0 * s))))

	_endless_best_label.position = Vector2(card_size.x - 240.0 * s, 18.0 * s)
	_endless_best_label.size = Vector2(216.0 * s, 38.0 * s)
	_endless_best_label.add_theme_font_size_override("font_size", maxi(13, int(round(17.0 * s))))

	_endless_map.position = Vector2(24.0 * s, 64.0 * s)
	_endless_map.size = Vector2(card_size.x - 48.0 * s, card_size.y - 146.0 * s)

	_endless_start_btn.position = Vector2(card_size.x - 236.0 * s, card_size.y - 72.0 * s)
	_endless_start_btn.size = Vector2(204.0 * s, 52.0 * s)
	_endless_start_btn.add_theme_font_size_override("font_size", maxi(15, int(round(19.0 * s))))


func _layout_filter_modal(canvas: Rect2, s: float) -> void:
	var card_size: Vector2 = Vector2(minf(520.0 * s, canvas.size.x - 48.0 * s), 330.0 * s)
	_courses_filter_card.size = card_size
	_courses_filter_card.position = canvas.position + (canvas.size - card_size) * 0.5

	_course_filter_close_btn.position = Vector2(card_size.x - 54.0 * s, 14.0 * s)
	_course_filter_close_btn.size = Vector2(40.0, 40.0) * s
	_course_search_input.position = Vector2(28.0 * s, 68.0 * s)
	_course_search_input.size = Vector2(card_size.x - 56.0 * s, 44.0 * s)
	_course_style_filter.position = Vector2(28.0 * s, 128.0 * s)
	_course_style_filter.size = Vector2(card_size.x - 56.0 * s, 44.0 * s)
	_course_diff_filter.position = Vector2(28.0 * s, 188.0 * s)
	_course_diff_filter.size = Vector2(card_size.x - 56.0 * s, 44.0 * s)
	_course_filter_ok_btn.position = Vector2((card_size.x - 180.0 * s) * 0.5, card_size.y - 70.0 * s)
	_course_filter_ok_btn.size = Vector2(180.0 * s, 48.0 * s)
	_course_filter_ok_btn.add_theme_font_size_override("font_size", maxi(15, int(round(19.0 * s))))


func _layout_detail_modal(canvas: Rect2, s: float) -> void:
	var card_size: Vector2 = Vector2(minf(680.0 * s, canvas.size.x - 48.0 * s), 392.0 * s)
	_course_detail_card.size = card_size
	_course_detail_card.position = canvas.position + (canvas.size - card_size) * 0.5

	_course_detail_style_lbl.position = Vector2(24.0 * s, 22.0 * s)
	_course_detail_style_lbl.size = Vector2(78.0 * s, 32.0 * s)
	_course_detail_style_lbl.add_theme_font_size_override("font_size", maxi(12, int(round(15.0 * s))))

	_course_detail_title_lbl.position = Vector2(114.0 * s, 18.0 * s)
	_course_detail_title_lbl.size = Vector2(card_size.x - 180.0 * s, 40.0 * s)
	_course_detail_title_lbl.add_theme_font_size_override("font_size", maxi(17, int(round(23.0 * s))))

	_course_detail_close_btn.position = Vector2(card_size.x - 54.0 * s, 14.0 * s)
	_course_detail_close_btn.size = Vector2(40.0, 40.0) * s

	var av_node: Control = _course_detail_card.get_node("DetailAvatarFrame") as Control
	av_node.position = Vector2(26.0 * s, 74.0 * s)
	av_node.size = Vector2(56.0, 56.0) * s

	_course_detail_author_lbl.position = Vector2(94.0 * s, 74.0 * s)
	_course_detail_author_lbl.size = Vector2(card_size.x - 280.0 * s, 56.0 * s)
	_course_detail_author_lbl.add_theme_font_size_override("font_size", maxi(14, int(round(18.0 * s))))

	_course_detail_id_lbl.position = Vector2(card_size.x - 180.0 * s, 84.0 * s)
	_course_detail_id_lbl.size = Vector2(154.0 * s, 34.0 * s)
	_course_detail_id_lbl.add_theme_font_size_override("font_size", maxi(12, int(round(14.0 * s))))

	_course_detail_desc_lbl.position = Vector2(26.0 * s, 138.0 * s)
	_course_detail_desc_lbl.size = Vector2(card_size.x - 52.0 * s, 42.0 * s)
	_course_detail_desc_lbl.add_theme_font_size_override("font_size", maxi(11, int(round(13.0 * s))))

	var strip: Control = _course_detail_card.get_node("DetailStatStrip") as Control
	strip.position = Vector2(24.0 * s, 190.0 * s)
	strip.size = Vector2(card_size.x - 48.0 * s, 64.0 * s)
	for lbl: Label in [
		_course_detail_likes_lbl, _course_detail_plays_lbl, _course_detail_clear_lbl, _course_detail_record_lbl
	]:
		lbl.add_theme_font_size_override("font_size", maxi(13, int(round(16.0 * s))))

	var btn_y: float = card_size.y - 80.0 * s
	var gap: float = 12.0 * s
	var btn_w: float = (card_size.x - 48.0 * s - gap * 2.0) / 3.0
	_course_detail_play_btn.position = Vector2(24.0 * s, btn_y)
	_course_detail_play_btn.size = Vector2(btn_w, 52.0 * s)
	_course_detail_play_btn.add_theme_font_size_override("font_size", maxi(13, int(round(17.0 * s))))

	_course_detail_dl_btn.position = Vector2(24.0 * s + btn_w + gap, btn_y)
	_course_detail_dl_btn.size = Vector2(btn_w, 52.0 * s)
	_course_detail_dl_btn.add_theme_font_size_override("font_size", maxi(13, int(round(17.0 * s))))

	_course_detail_mp_btn.position = Vector2(24.0 * s + (btn_w + gap) * 2.0, btn_y)
	_course_detail_mp_btn.size = Vector2(btn_w, 52.0 * s)
	_course_detail_mp_btn.add_theme_font_size_override("font_size", maxi(13, int(round(17.0 * s))))


class _EndlessRouteCanvas extends Control:
	func _draw() -> void:
		if size.x < 40.0 or size.y < 40.0:
			return
		var line_col: Color = Color(1.0, 1.0, 1.0, 0.34)
		var stroke: float = maxf(3.0, size.y * 0.025)
		var y1: float = size.y * 0.25
		var y2: float = size.y * 0.56
		var y3: float = size.y * 0.85
		var pts: PackedVector2Array = PackedVector2Array([
			Vector2(size.x * 0.14, y3),
			Vector2(size.x * 0.78, y3),
			Vector2(size.x * 0.84, (y2 + y3) * 0.5),
			Vector2(size.x * 0.78, y2),
			Vector2(size.x * 0.24, y2),
			Vector2(size.x * 0.18, (y1 + y2) * 0.5),
			Vector2(size.x * 0.24, y1),
			Vector2(size.x * 0.80, y1),
		])
		draw_polyline(pts, line_col, stroke, true)

		# Starting castle icon (SMM2 castle SVG)
		var castle_sz: float = size.y * 0.34
		draw_texture_rect(
			ICON_COURSES,
			Rect2(Vector2(size.x * 0.06, y3 - castle_sz * 0.75), Vector2(castle_sz, castle_sz)),
			false,
			Color(1.0, 0.96, 0.86, 0.92)
		)

		# Goal flag icon at end of route
		var flag_h: float = size.y * 0.32
		var flag_w: float = flag_h * 0.57
		draw_texture_rect(
			ICON_GOAL_FLAG_TEX,
			Rect2(Vector2(size.x * 0.82, y1 - flag_h * 0.72), Vector2(flag_w, flag_h)),
			false
		)

		# Route course dots
		var dot_r: float = maxf(6.0, size.y * 0.042)
		for px_ratio: float in [0.32, 0.48, 0.64, 0.76]:
			draw_circle(Vector2(size.x * px_ratio, y1), dot_r, Color("#62d4ff"))
			draw_circle(Vector2(size.x * px_ratio, y1), dot_r * 0.55, Color.WHITE)
		for px_ratio: float in [0.34, 0.50, 0.66]:
			draw_circle(Vector2(size.x * px_ratio, y2), dot_r, Color(1.0, 1.0, 1.0, 0.48))
