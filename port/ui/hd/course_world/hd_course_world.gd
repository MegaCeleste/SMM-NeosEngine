class_name HdCourseWorld
extends NativePanel
## SMM2-style Course World starry hub, ID lookup, Maker profile and mode sub-views.

signal play_local_course(filename: String)
signal play_downloaded_course(filename: String)
signal play_course_document(document: Dictionary, title_hint: String)
signal host_course_multiplayer(document: Dictionary, title: String, course_id: String, mode: String)
signal create_multiplayer_room(mode: String, max_players: int)
signal join_multiplayer_room(address: String, port: int, room_code: String)
signal settings_requested

const MENU_TEX: Texture2D = preload("res://ui/assets/common/btn_menu.svg")
const BACK_TEX: Texture2D = preload("res://ui/assets/course_world/btn_world_back.svg")
const CLOSE_TEX: Texture2D = preload("res://ui/assets/common/btn_close.svg")

const ICON_COURSES: Texture2D = preload("res://ui/assets/course_world/icon_courses.svg")
const ICON_LEADERBOARD: Texture2D = preload("res://ui/assets/course_world/icon_leaderboard.svg")
const ICON_MULTIPLAYER: Texture2D = preload("res://ui/assets/course_world/icon_multiplayer.svg")
const ICON_ENDLESS: Texture2D = preload("res://ui/assets/course_world/icon_endless.svg")

const MAIN_MENU_SCENE: PackedScene = preload("res://ui/hd/screens/hd_main_menu.tscn")

const COLOR_COURSES: Color = Color("#22b29b")
const COLOR_LEADERBOARDS: Color = Color("#8e5bf5")
const COLOR_MULTIPLAYER: Color = Color("#e8870b")
const COLOR_ENDLESS: Color = Color("#e2406d")

var _empty_panel_style: StyleBoxEmpty
var _backdrop: _SpaceBackdrop
var _hub_root: Control
var _courses_card: _HubModeCard
var _leaderboards_card: _HubModeCard
var _multiplayer_card: _HubModeCard
var _endless_card: _HubModeCard
var _world_title: Label
var _back_btn: HdSvgButton

var _sub_views: HdCourseWorldViews
var _menu_btn: HdSvgButton
var _status_btn: Button
var _server_modal: HdCourseWorldServerModal
var _main_menu: HdMainMenu

var _toast_label: Label
var _toast_tween: Tween
var _last_canvas: Rect2 = Rect2()
var _initial_section: String = "hub"


func _ready() -> void:
	super._ready()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_STOP
	_empty_panel_style = StyleBoxEmpty.new()
	add_theme_stylebox_override("panel", _empty_panel_style)
	if body != null:
		body.hide()
	_build_ui()
	G.config.language_changed.connect(_refresh_localization)
	G.config.course_world_url_changed.connect(_update_server_status_pill)
	resized.connect(_layout_all)
	_refresh_localization()
	_layout_all()
	_update_server_status_pill()
	if _initial_section != "hub":
		open_section(_initial_section)
	if CourseWorldService.active() is HttpCourseWorldService:
		call_deferred("_probe_server_health")


func _exit_tree() -> void:
	super._exit_tree()
	if G.config.language_changed.is_connected(_refresh_localization):
		G.config.language_changed.disconnect(_refresh_localization)
	if G.config.course_world_url_changed.is_connected(_update_server_status_pill):
		G.config.course_world_url_changed.disconnect(_update_server_status_pill)
	if _toast_tween != null:
		_toast_tween.kill()


func _process(_delta: float) -> void:
	var canvas: Rect2 = HdUiFonts.canvas_rect(self)
	if not canvas.is_equal_approx(_last_canvas):
		_layout_all()


func is_full_viewport() -> bool:
	return true


func open_initial_section(section: String) -> void:
	_initial_section = section
	if is_node_ready() and section != "hub":
		open_section(section)


func open_section(section: String) -> void:
	if section == "hub" or section.is_empty():
		_sub_views.close_view()
		_hub_root.show()
		_back_btn.show()
	else:
		_hub_root.hide()
		_back_btn.hide()
		_sub_views.open_section(section)


func current_section() -> String:
	if _sub_views != null and _sub_views.visible:
		return _sub_views.active_section()
	return "hub"


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		accept_event()
		_handle_cancel()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_handle_cancel()


func _handle_cancel() -> void:
	if _server_modal != null and _server_modal.visible:
		_server_modal.hide()
	elif _main_menu != null:
		_close_main_menu()
	elif _sub_views.visible:
		if _sub_views.handle_cancel():
			return
		open_section("hub")
	else:
		GM.audio_play_sound(A.snd_back, 0.0, false)
		dismissed.emit()


func _build_ui() -> void:
	var root_layer: Control = Control.new()
	root_layer.name = "CourseWorldRoot"
	root_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root_layer)

	_backdrop = _SpaceBackdrop.new()
	_backdrop.name = "SpaceBackdrop"
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_layer.add_child(_backdrop)

	_hub_root = Control.new()
	_hub_root.name = "HubRoot"
	_hub_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hub_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_layer.add_child(_hub_root)

	_courses_card = _HubModeCard.new()
	_courses_card.name = "CoursesCard"
	_courses_card.accent_color = COLOR_COURSES
	_courses_card.icon_texture = ICON_COURSES
	_courses_card.pressed.connect(func() -> void: open_section("courses"))
	_hub_root.add_child(_courses_card)

	_leaderboards_card = _HubModeCard.new()
	_leaderboards_card.name = "LeaderboardsCard"
	_leaderboards_card.accent_color = COLOR_LEADERBOARDS
	_leaderboards_card.icon_texture = ICON_LEADERBOARD
	_leaderboards_card.pressed.connect(func() -> void: open_section("leaderboards"))
	_hub_root.add_child(_leaderboards_card)

	_world_title = Label.new()
	_world_title.name = "WorldTitleLabel"
	_world_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_world_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_world_title.add_theme_color_override("font_color", Color.WHITE)
	_world_title.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.45))
	_world_title.add_theme_constant_override("shadow_offset_y", 2)
	_hub_root.add_child(_world_title)

	_multiplayer_card = _HubModeCard.new()
	_multiplayer_card.name = "MultiplayerCard"
	_multiplayer_card.accent_color = COLOR_MULTIPLAYER
	_multiplayer_card.icon_texture = ICON_MULTIPLAYER
	_multiplayer_card.pressed.connect(func() -> void: open_section("multiplayer"))
	_hub_root.add_child(_multiplayer_card)

	_endless_card = _HubModeCard.new()
	_endless_card.name = "EndlessCard"
	_endless_card.accent_color = COLOR_ENDLESS
	_endless_card.icon_texture = ICON_ENDLESS
	_endless_card.pressed.connect(func() -> void: open_section("endless"))
	_hub_root.add_child(_endless_card)

	_back_btn = HdSvgButton.new()
	_back_btn.name = "BackButton"
	_back_btn.texture_normal = BACK_TEX
	_back_btn.hover_ring = null
	_back_btn.pressed.connect(func() -> void:
		GM.audio_play_sound(A.snd_back, 0.0, false)
		dismissed.emit()
	)
	_hub_root.add_child(_back_btn)

	_sub_views = HdCourseWorldViews.new()
	_sub_views.name = "CourseWorldViews"
	_sub_views.back_requested.connect(func() -> void: open_section("hub"))
	_sub_views.play_local_course.connect(func(fname: String) -> void: play_local_course.emit(fname))
	_sub_views.play_downloaded_course.connect(func(fname: String) -> void: play_downloaded_course.emit(fname))
	_sub_views.play_course_document.connect(
		func(doc: Dictionary, title_hint: String) -> void: play_course_document.emit(doc, title_hint)
	)
	_sub_views.host_course_multiplayer.connect(
		func(doc: Dictionary, title: String, cid: String, mode: String) -> void:
			host_course_multiplayer.emit(doc, title, cid, mode)
	)
	_sub_views.create_multiplayer_room.connect(
		func(mode: String, max_p: int) -> void: create_multiplayer_room.emit(mode, max_p)
	)
	_sub_views.join_multiplayer_room.connect(
		func(addr: String, port: int, code: String) -> void: join_multiplayer_room.emit(addr, port, code)
	)
	_sub_views.connection_state_changed.connect(_update_server_status_pill)
	_sub_views.status_notice.connect(_show_toast)
	root_layer.add_child(_sub_views)

	_status_btn = Button.new()
	_status_btn.name = "ServerStatusButton"
	_status_btn.focus_mode = Control.FOCUS_NONE
	_status_btn.pressed.connect(func() -> void:
		GM.audio_play_sound(A.snd_panel_open, 0.0, false)
		_server_modal.open_modal()
	)
	root_layer.add_child(_status_btn)

	_menu_btn = HdSvgButton.new()
	_menu_btn.name = "MenuButton"
	_menu_btn.texture_normal = MENU_TEX
	_menu_btn.pressed.connect(_open_main_menu)
	root_layer.add_child(_menu_btn)

	_server_modal = HdCourseWorldServerModal.new()
	_server_modal.server_saved.connect(_on_server_saved)
	_server_modal.connection_tested.connect(func(_ok: bool) -> void: _update_server_status_pill())
	root_layer.add_child(_server_modal)

	_toast_label = Label.new()
	_toast_label.name = "StatusToast"
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_stylebox_override("normal", HdUiFonts.capsule_style(Color("#5d1c1c"), 10, 18.0, 8.0))
	_toast_label.add_theme_color_override("font_color", Color.WHITE)
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_label.hide()
	root_layer.add_child(_toast_label)


func _refresh_localization() -> void:
	var font: Font = HdUiFonts.for_locale()
	_courses_card.set_caption(Locale.tr_key(&"course_world.courses"), font)
	_leaderboards_card.set_caption(Locale.tr_key(&"course_world.leaderboards"), font)
	_multiplayer_card.set_caption(Locale.tr_key(&"course_world.multiplayer"), font)
	_endless_card.set_caption(Locale.tr_key(&"course_world.endless"), font)
	_world_title.text = Locale.tr_key(&"course_world.title")
	_world_title.add_theme_font_override("font", font)
	_status_btn.add_theme_font_override("font", font)
	_toast_label.add_theme_font_override("font", font)
	_update_server_status_pill()

	if _sub_views != null:
		_sub_views.refresh_localization()
	if _server_modal != null:
		_server_modal.refresh_localization()


func _layout_all() -> void:
	var canvas: Rect2 = HdUiFonts.canvas_rect(self)
	_last_canvas = canvas
	var s: float = HdUiFonts.ui_scale(canvas)

	_menu_btn.position = Vector2(canvas.end.x - 74.0 * s, canvas.position.y + 14.0 * s)
	_menu_btn.size = Vector2(56.0, 62.0) * s

	_status_btn.add_theme_font_size_override("font_size", maxi(11, int(round(13.0 * s))))
	_status_btn.reset_size()
	var status_h: float = 34.0 * s
	var status_w: float = maxf(132.0 * s, _status_btn.get_combined_minimum_size().x)
	_status_btn.size = Vector2(status_w, status_h)
	_status_btn.position = Vector2(
		_menu_btn.position.x - status_w - 14.0 * s,
		canvas.position.y + (76.0 * s - status_h) * 0.5,
	)

	var back_size: Vector2 = Vector2(68.0, 68.0) * s
	_back_btn.position = Vector2(canvas.position.x + 24.0 * s, canvas.end.y - back_size.y - 22.0 * s)
	_back_btn.size = back_size

	var card_w: float = 386.0 * s
	var card_h: float = 108.0 * s
	var col_gap: float = 18.0 * s
	var total_grid_w: float = card_w * 2.0 + col_gap
	var grid_x: float = canvas.position.x + (canvas.size.x - total_grid_w) * 0.5
	var row1_y: float = canvas.position.y + 114.0 * s
	var row2_y: float = canvas.position.y + 346.0 * s

	_courses_card.position = Vector2(grid_x, row1_y)
	_courses_card.size = Vector2(card_w, card_h)
	_leaderboards_card.position = Vector2(grid_x + card_w + col_gap, row1_y)
	_leaderboards_card.size = Vector2(card_w, card_h)

	var mid_cx: float = grid_x + total_grid_w * 0.5
	var mid_cy: float = (row1_y + card_h + row2_y) * 0.5
	_world_title.add_theme_font_size_override("font_size", maxi(18, int(round(30.0 * s))))
	_world_title.size = Vector2(380.0 * s, 46.0 * s)
	_world_title.position = Vector2(mid_cx - _world_title.size.x * 0.5, mid_cy - _world_title.size.y * 0.5)

	_multiplayer_card.position = Vector2(grid_x, row2_y)
	_multiplayer_card.size = Vector2(card_w, card_h)
	_endless_card.position = Vector2(grid_x + card_w + col_gap, row2_y)
	_endless_card.size = Vector2(card_w, card_h)

	_sub_views.relayout(canvas, s)
	if _server_modal != null:
		_server_modal.relayout(canvas, s)

	_toast_label.add_theme_font_size_override("font_size", maxi(12, int(round(16.0 * s))))
	_toast_label.reset_size()
	_toast_label.position = Vector2(
		canvas.position.x + (canvas.size.x - _toast_label.size.x) * 0.5,
		canvas.end.y - 58.0 * s
	)


func _update_server_status_pill() -> void:
	if _status_btn == null:
		return
	var svc: CourseWorldService = CourseWorldService.active()
	var online: bool = svc.is_online()
	_status_btn.text = Locale.tr_key(&"course_world.status_online") if online \
		else Locale.tr_key(&"course_world.status_offline_featured")
	var bg: Color = Color("#138a72") if online else Color("#8f5a12")
	var pill_st: StyleBoxFlat = HdUiFonts.capsule_style(bg, 14, 14.0, 5.0)
	var hov_st: StyleBoxFlat = pill_st.duplicate() as StyleBoxFlat
	hov_st.bg_color = bg.lightened(0.12)
	_status_btn.add_theme_stylebox_override("normal", pill_st)
	_status_btn.add_theme_stylebox_override("hover", hov_st)
	_status_btn.add_theme_stylebox_override("pressed", pill_st)
	_status_btn.add_theme_color_override("font_color", Color.WHITE)
	_status_btn.add_theme_color_override("font_hover_color", Color.WHITE)
	_status_btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	if _last_canvas.has_area():
		var s: float = HdUiFonts.ui_scale(_last_canvas)
		var status_h: float = 34.0 * s
		var status_w: float = maxf(132.0 * s, _status_btn.get_combined_minimum_size().x)
		_status_btn.size = Vector2(status_w, status_h)
		_status_btn.position = Vector2(
			_menu_btn.position.x - status_w - 14.0 * s,
			_last_canvas.position.y + (76.0 * s - status_h) * 0.5,
		)


func _probe_server_health() -> void:
	if not is_inside_tree():
		return
	await CourseWorldService.active().check_health_async(self)
	if not is_inside_tree():
		return
	_update_server_status_pill()


func _on_server_saved(_new_url: String) -> void:
	_show_toast(Locale.tr_key(&"course_world.server_saved"))
	await _probe_server_health()
	if not is_inside_tree():
		return
	if _sub_views != null and _sub_views.active_section() == "courses":
		_sub_views.reload_active_courses()


func _open_main_menu() -> void:
	if _main_menu != null:
		return
	GM.audio_play_sound(A.snd_abrir_menu, 0.0, false)
	_main_menu = MAIN_MENU_SCENE.instantiate() as HdMainMenu
	_main_menu.closed.connect(_close_main_menu)
	add_child(_main_menu)


func _close_main_menu() -> void:
	if _main_menu == null:
		return
	_main_menu.queue_free()
	_main_menu = null


func _show_toast(message: String) -> void:
	if message.is_empty():
		return
	_toast_label.text = message
	_toast_label.modulate.a = 1.0
	_toast_label.show()
	_layout_all()
	if _toast_tween != null:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.8)
	_toast_tween.tween_property(_toast_label, "modulate:a", 0.0, 0.3)
	_toast_tween.tween_callback(_toast_label.hide)


class _SpaceBackdrop extends Control:
	func _draw() -> void:
		if size.x <= 1.0 or size.y <= 1.0:
			return
		# Vertical deep-space gradient (#08163e -> #0d2b5b -> #0b405f)
		var grad_pts: PackedVector2Array = PackedVector2Array([
			Vector2(0.0, 0.0),
			Vector2(size.x, 0.0),
			Vector2(size.x, size.y),
			Vector2(0.0, size.y),
		])
		var grad_cols: PackedColorArray = PackedColorArray([
			Color("#08163e"),
			Color("#091e4a"),
			Color("#0b405f"),
			Color("#0d2b5b"),
		])
		draw_polygon(grad_pts, grad_cols)

		# Soft nebula waves
		draw_circle(Vector2(size.x * 0.22, size.y * 0.56), size.x * 0.36, Color(0.11, 0.28, 0.56, 0.24))
		draw_circle(Vector2(size.x * 0.78, size.y * 0.38), size.x * 0.32, Color(0.14, 0.32, 0.60, 0.22))

		# Upper-left purple planet and right ringed planet
		var purple_c: Vector2 = Vector2(size.x * 0.30, size.y * 0.19)
		var purple_r: float = size.y * 0.072
		draw_circle(purple_c, purple_r, Color("#44358c"))
		draw_circle(purple_c - Vector2(purple_r * 0.22, purple_r * 0.22), purple_r * 0.65, Color(0.45, 0.38, 0.80, 0.25))

		var saturn_c: Vector2 = Vector2(size.x * 0.80, size.y * 0.36)
		var saturn_r: float = size.y * 0.13
		draw_circle(saturn_c, saturn_r, Color(0.09, 0.36, 0.62, 0.75))
		draw_arc(saturn_c, saturn_r * 1.45, -0.25, PI + 0.25, 42, Color(0.38, 0.76, 0.95, 0.38), maxf(4.0, size.y * 0.02))

		# Lower-left soft cyan planet
		draw_circle(Vector2(size.x * 0.14, size.y * 0.72), size.y * 0.22, Color(0.09, 0.31, 0.56, 0.48))


class _HubModeCard extends BaseButton:
	var accent_color: Color = Color.WHITE
	var icon_texture: Texture2D
	var _caption: String = ""
	var _font: Font = HdUiFonts.LATIN_FONT
	var _scale_tween: Tween
	var _visual_scale: float = 1.0:
		set(value):
			_visual_scale = value
			queue_redraw()

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		mouse_filter = Control.MOUSE_FILTER_STOP
		focus_mode = Control.FOCUS_NONE
		mouse_entered.connect(func() -> void:
			GM.audio_play_sound(A.snd_pass_carditems, 0.0, false)
			_tween_scale(1.03)
		)
		mouse_exited.connect(func() -> void: _tween_scale(1.0))
		pressed.connect(func() -> void: GM.audio_play_sound(A.snd_select_tile, 0.0, false))

	func _exit_tree() -> void:
		if _scale_tween != null:
			_scale_tween.kill()

	func set_caption(text: String, font: Font) -> void:
		_caption = text
		_font = font
		queue_redraw()

	func _tween_scale(target: float) -> void:
		if _scale_tween != null:
			_scale_tween.kill()
		_scale_tween = create_tween()
		_scale_tween.tween_property(self, "_visual_scale", target, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func _draw() -> void:
		var draw_size: Vector2 = size * _visual_scale
		var origin: Vector2 = (size - draw_size) * 0.5
		var radius: float = clampf(draw_size.y * 0.12, 8.0, 18.0)

		# Multi-layer soft drop shadow
		_draw_rounded_rect(Rect2(origin + Vector2(0.0, 7.0), draw_size), radius, Color(0.0, 0.0, 0.0, 0.18))
		_draw_rounded_rect(Rect2(origin + Vector2(0.0, 4.0), draw_size), radius, Color(0.0, 0.0, 0.0, 0.24))

		var body_col: Color = accent_color.lightened(0.08) if is_hovered() else accent_color
		_draw_rounded_rect(Rect2(origin, draw_size), radius, body_col)
		# Subtle inner top highlight
		var hi_rect: Rect2 = Rect2(origin + Vector2(4.0, 2.0), Vector2(draw_size.x - 8.0, 4.0))
		_draw_rounded_rect(hi_rect, 2.0, Color(1.0, 1.0, 1.0, 0.18))

		if is_hovered():
			_draw_rounded_rect_outline(Rect2(origin, draw_size), radius, Color(1.0, 1.0, 1.0, 0.72), 2.5)

		if icon_texture != null:
			var tex_sz: Vector2 = icon_texture.get_size()
			var max_w: float = draw_size.x * 0.72
			var max_h: float = draw_size.y * 0.42
			var fit: float = minf(max_w / maxf(1.0, tex_sz.x), max_h / maxf(1.0, tex_sz.y))
			var icon_w: float = tex_sz.x * fit
			var icon_h: float = tex_sz.y * fit
			var icon_pos: Vector2 = Vector2(
				origin.x + (draw_size.x - icon_w) * 0.5,
				origin.y + draw_size.y * 0.14 + (max_h - icon_h) * 0.5
			)
			draw_texture_rect(icon_texture, Rect2(icon_pos, Vector2(icon_w, icon_h)), false)

		if not _caption.is_empty():
			var font_size: int = maxi(14, int(round(draw_size.y * 0.24)))
			var baseline: float = origin.y + draw_size.y * 0.81
			draw_string(_font, Vector2(origin.x + 12.0, baseline), _caption, HORIZONTAL_ALIGNMENT_CENTER, draw_size.x - 24.0, font_size, Color.WHITE)

	func _draw_rounded_rect(rect: Rect2, r: float, color: Color) -> void:
		var pts: PackedVector2Array = PackedVector2Array()
		for corner: Array in [
			[rect.position + Vector2(r, r), PI, PI * 1.5],
			[Vector2(rect.end.x - r, rect.position.y + r), PI * 1.5, TAU],
			[rect.end - Vector2(r, r), 0.0, PI * 0.5],
			[Vector2(rect.position.x + r, rect.end.y - r), PI * 0.5, PI],
		]:
			var c: Vector2 = corner[0]
			var a0: float = corner[1]
			var a1: float = corner[2]
			for step: int in 7:
				var a: float = lerpf(a0, a1, float(step) / 6.0)
				pts.append(c + Vector2(cos(a), sin(a)) * r)
		draw_colored_polygon(pts, color)

	func _draw_rounded_rect_outline(rect: Rect2, r: float, color: Color, width: float) -> void:
		var pts: PackedVector2Array = PackedVector2Array()
		for corner: Array in [
			[rect.position + Vector2(r, r), PI, PI * 1.5],
			[Vector2(rect.end.x - r, rect.position.y + r), PI * 1.5, TAU],
			[rect.end - Vector2(r, r), 0.0, PI * 0.5],
			[Vector2(rect.position.x + r, rect.end.y - r), PI * 0.5, PI],
		]:
			var c: Vector2 = corner[0]
			var a0: float = corner[1]
			var a1: float = corner[2]
			for step: int in 7:
				var a: float = lerpf(a0, a1, float(step) / 6.0)
				pts.append(c + Vector2(cos(a), sin(a)) * r)
		pts.append(pts[0])
		draw_polyline(pts, color, width, true)
