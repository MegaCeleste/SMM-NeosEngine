class_name HdEditorOverlay
extends Control
## HD vector SMM2 editor overlay (left/right/top bars, popouts and playtest clapperboard).

const MAIN_MENU_SCENE: PackedScene = preload("res://ui/hd/screens/hd_main_menu.tscn")
const CATEGORY_WHEEL_SCENE: PackedScene = preload("res://ui/hd/editor/hd_category_wheel.tscn")

const LEFT_PANEL_TEX: Texture2D = preload("res://ui/assets/editor/left_panel/left_panel.svg")
const HANDLE_SIDE_TEX: Texture2D = preload("res://ui/assets/editor/panel_handle_side.svg")
const HANDLE_TOP_TEX: Texture2D = preload("res://ui/assets/editor/top_panel/panel_handle_top.svg")
const ERASE_BG_TEX: Texture2D = preload("res://ui/assets/editor/erase_bg.svg")
const MENU_TEX: Texture2D = preload("res://ui/assets/common/btn_menu.svg")
const POPOUT_CLOSE_TEX: Texture2D = preload("res://ui/assets/editor/btn_popout_close.svg")
const SQUARE_BTN_BG: Texture2D = preload("res://ui/assets/editor/btn_square.svg")
const SQUARE_BTN_BG_PRESSED: Texture2D = preload("res://ui/assets/editor/btn_square_pressed.svg")

const OBJECTS_TEX: Texture2D = preload("res://ui/assets/editor/top_panel/btn_objects.svg")
const OBJECTS_BLINK_TEX: Texture2D = preload("res://ui/assets/editor/top_panel/btn_objects_blink.svg")
const SOUNDS_TEX: Texture2D = preload("res://ui/assets/editor/top_panel/btn_sounds.svg")
const SOUNDS_OPEN_TEX: Texture2D = preload("res://ui/assets/editor/top_panel/btn_sounds_open.svg")
const PALETTE_TEX: Texture2D = preload("res://ui/assets/editor/top_panel/btn_palette.svg")

const STYLE_BTN_BG: Texture2D = preload("res://ui/assets/editor/left_panel/style_cards/btn.svg")
const STYLE_BTN_BG_PRESSED: Texture2D = preload("res://ui/assets/editor/left_panel/style_cards/btn_pressed.svg")
const SHORT_BTN_BG: Texture2D = preload("res://ui/assets/editor/left_panel/theme_cards/short/button.svg")
const SHORT_BTN_BG_PRESSED: Texture2D = preload("res://ui/assets/editor/left_panel/theme_cards/short/button_pressed.svg")

const LIQUID_WATER_TEX: Texture2D = preload("res://ui/assets/editor/left_panel/btn_water_level.svg")
const LIQUID_LAVA_TEX: Texture2D = preload("res://ui/assets/editor/left_panel/btn_lava_level.svg")
const LIQUID_POISON_TEX: Texture2D = preload("res://ui/assets/editor/left_panel/btn_poison_level.svg")
const LIQUID_NONE_TEX: Texture2D = preload("res://ui/assets/editor/left_panel/btn_no_level.svg")
const AUTOSCROLL_BTN_TEX: Texture2D = preload("res://ui/assets/editor/left_panel/btn_autoscroll_none.svg")
const METEOR_ON_TEX: Texture2D = preload("res://ui/assets/editor/left_panel/btn_meteorites_on.svg")
const METEOR_OFF_TEX: Texture2D = preload("res://ui/assets/editor/left_panel/btn_meteorites_off.svg")
const METEOR_NONE_TEX: Texture2D = preload("res://ui/assets/editor/left_panel/btn_meteorites_none.svg")
const TIME_BTN_TEX: Texture2D = preload("res://ui/assets/editor/left_panel/btn_time.svg")
const TIME_BTN_PRESSED_TEX: Texture2D = preload("res://ui/assets/editor/left_panel/btn_time_pressed.svg")
const CLEAR_BTN_TEX: Texture2D = preload("res://ui/assets/editor/left_panel/btn_clear_condition.svg")
const CLEAR_BTN_PRESSED_TEX: Texture2D = preload("res://ui/assets/editor/left_panel/btn_clear_condition_pressed.svg")
const MUSIC_ON_TEX: Texture2D = preload("res://ui/assets/editor/left_panel/btn_music.svg")
const MUSIC_OFF_TEX: Texture2D = preload("res://ui/assets/editor/left_panel/btn_music_off.svg")
const TRAIL_ON_TEX: Texture2D = preload("res://ui/assets/editor/left_panel/btn_trail_on.svg")
const TRAIL_OFF_TEX: Texture2D = preload("res://ui/assets/editor/left_panel/btn_trail_off.svg")

const COURSEBOT_TEX: Texture2D = preload("res://ui/assets/editor/right_panel/coursebot/btn_icon.svg")
const COURSEBOT_OPEN_TEX: Texture2D = preload("res://ui/assets/editor/right_panel/coursebot/btn_icon_open.svg")
const ERASER_TEX: Texture2D = preload("res://ui/assets/editor/right_panel/btn_eraser.svg")
const ERASER_DUCK_TEX: Texture2D = preload("res://ui/assets/editor/right_panel/btn_eraser_duck.svg")
const ERASER_JUMP_TEX: Texture2D = preload("res://ui/assets/editor/right_panel/btn_eraser_jump.svg")
const DOG_TEX: Texture2D = preload("res://ui/assets/editor/right_panel/btn_dog.svg")
const ROCKET_TEX: Texture2D = preload("res://ui/assets/editor/right_panel/btn_rocket.svg")

const ROCKET_HOLD_SECONDS: float = 1.32
const TOP_BAR_NORMAL_COLOR: Color = Color(0.75, 0.77, 0.80, 0.78)
const TOP_BAR_SOUND_COLOR: Color = Color("#6d5650")

var _tile_wipe: _TileWipeTransition
var _erase_bg_overlay: _EraseBorderOverlay
var _sound_mode_badge: Label
var _eraser_mode_badge: Label
var _top_bar: Panel
var _top_bar_style: StyleBoxFlat
var _left_bar: TextureRect
var _left_active_highlight: ColorRect
var _right_bar: Panel
var _right_active_highlight: ColorRect
var _top_handle: HdSvgButton
var _left_handle: HdSvgButton
var _right_handle: HdSvgButton

var _objects_btn: HdSvgButton
var _sounds_btn: HdSvgButton
var _palette_btn: HdSvgButton
var _quick_slots: Array[HdEditorQuickSlot] = []

var _style_btn: HdSvgButton
var _theme_btn: HdSvgButton
var _liquid_btn: HdSvgButton
var _autoscroll_btn: HdSvgButton
var _autoscroll_badge: Label
var _meteorites_btn: HdSvgButton
var _time_btn: HdSvgButton
var _time_digits: Array[TextureRect] = []
var _clear_btn: HdSvgButton
var _clear_badge: Label
var _music_btn: HdSvgButton
var _trail_btn: HdSvgButton

var _menu_btn: HdSvgButton
var _coursebot_btn: HdSvgButton
var _eraser_btn: HdSvgButton
var _dog_btn: HdSvgButton
var _rocket_btn: HdSvgButton
var _rocket_progress: ProgressBar

var _clapperboard: HdEditorClapperboard
var _liquid_close_btn: HdSvgButton
var _liquid_hint: Label
var _toast_label: Label
var _popouts: HdEditorPopouts
var _category_wheel: HdCategoryWheel
var _main_menu: HdMainMenu

var _style_textures: Dictionary[String, Texture2D] = {}
var _theme_short_textures: Dictionary[String, Texture2D] = {}
var _button_digits: Array[Texture2D] = []

var _top_collapsed: bool = false
var _left_collapsed: bool = false
var _right_collapsed: bool = false
var _bars_hidden_target: bool = false
var _clapper_hidden_target: bool = false
var _bars_reveal: float = 1.0
var _clapper_reveal: float = 1.0
var _top_slide: float = 0.0
var _left_slide: float = 0.0
var _right_slide: float = 0.0

var _rocket_holding: bool = false
var _rocket_elapsed: float = 0.0
var _eraser_anim_time: float = 0.0
var _last_canvas: Rect2 = Rect2()
var _bars_tween: Tween
var _toast_tween: Tween
var _paused_music_by_menu: bool = false
var _last_playtesting: bool = false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_load_textures()
	_build_ui()
	G.config.language_changed.connect(_refresh_localization)
	resized.connect(_layout_all)
	_refresh_localization()
	_sync_from_backend(0.0)
	_layout_all()


func _exit_tree() -> void:
	if G.config.language_changed.is_connected(_refresh_localization):
		G.config.language_changed.disconnect(_refresh_localization)
	_kill_tweens()
	if _tile_wipe != null:
		_tile_wipe.clear()
	if _rocket_holding:
		GM.audio_stop_sound(A.snd_rocket_count)
	if _paused_music_by_menu:
		GM.set_ui_modal_blocked(false)


func _process(delta: float) -> void:
	var canvas: Rect2 = HdUiFonts.canvas_rect(self)
	if not canvas.is_equal_approx(_last_canvas):
		_layout_all()
	_sync_from_backend(delta)
	_tick_rocket(delta)


func play_grid_wipe() -> void:
	# Tile-wipe transition on style/theme switch is temporarily disabled.
	return
	#if _tile_wipe == null or DisplayServer.get_name() == "headless":
	#	return
	#var canvas: Rect2 = HdUiFonts.canvas_rect(self)
	#if canvas.size.x < 16.0 or canvas.size.y < 16.0:
	#	return
	#var viewport: Viewport = get_viewport()
	#if viewport == null or viewport.get_texture() == null:
	#	return
	#var full_img: Image = viewport.get_texture().get_image()
	#if full_img == null or full_img.is_empty():
	#	return
	#var crop: Rect2i = Rect2i(Vector2i(canvas.position), Vector2i(canvas.size)).intersection(
	#	Rect2i(Vector2i.ZERO, full_img.get_size())
	#)
	#if crop.size.x < 16 or crop.size.y < 16:
	#	return
	#var cropped: Image = full_img.get_region(crop)
	#_tile_wipe.start(ImageTexture.create_from_image(cropped), canvas)


func _load_textures() -> void:
	for key: String in HdEditorBridge.STYLE_KEYS:
		_style_textures[key] = load("res://ui/assets/editor/left_panel/style_cards/%s.svg" % key) as Texture2D
	for key: String in [
		"overworld", "underground", "castle", "underwater", "mansion", "airship", "forest",
		"sky", "desert", "snow", "fall", "beach", "mountain", "volcano",
	]:
		_theme_short_textures[key] = load("res://ui/assets/editor/left_panel/theme_cards/short/%s.svg" % key) as Texture2D
	for i: int in 10:
		_button_digits.append(load("res://ui/assets/editor/left_panel/time/button_digits/%d.svg" % i) as Texture2D)


func _build_ui() -> void:
	_tile_wipe = _TileWipeTransition.new()
	_tile_wipe.name = "TileWipeTransition"
	_tile_wipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tile_wipe.hide()
	add_child(_tile_wipe)

	_erase_bg_overlay = _EraseBorderOverlay.new()
	_erase_bg_overlay.name = "EraseBgOverlay"
	_erase_bg_overlay.border_texture = ERASE_BG_TEX
	_erase_bg_overlay.modulate = Color.WHITE
	_erase_bg_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_erase_bg_overlay.hide()
	add_child(_erase_bg_overlay)

	_sound_mode_badge = _make_ear_tab("SoundModeBadge", TOP_BAR_SOUND_COLOR)
	add_child(_sound_mode_badge)

	_eraser_mode_badge = _make_ear_tab("EraserModeBadge", Color("#0b80e8"))
	add_child(_eraser_mode_badge)

	_build_top_bar()
	_build_left_bar()
	_build_right_bar()

	_clapperboard = HdEditorClapperboard.new()
	_clapperboard.name = "ClapperboardButton"
	_clapperboard.clapped.connect(_on_clapperboard_clapped)
	add_child(_clapperboard)

	_liquid_hint = Label.new()
	_liquid_hint.name = "LiquidModeHint"
	_liquid_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_liquid_hint.add_theme_stylebox_override("normal", HdUiFonts.capsule_style(HdUiFonts.CAPSULE_BACKGROUND, 12))
	_liquid_hint.add_theme_color_override("font_color", HdUiFonts.WHITE)
	_liquid_hint.hide()
	add_child(_liquid_hint)

	_liquid_close_btn = HdSvgButton.new()
	_liquid_close_btn.name = "LiquidCloseButton"
	_liquid_close_btn.texture_normal = POPOUT_CLOSE_TEX
	_liquid_close_btn.pressed.connect(HdEditorBridge.close_liquid_drag)
	_liquid_close_btn.hide()
	add_child(_liquid_close_btn)

	_popouts = HdEditorPopouts.new()
	_popouts.name = "EditorPopouts"
	_popouts.popout_closed.connect(func() -> void: _sync_from_backend(0.0))
	_popouts.status_toast.connect(_show_toast)
	# Tile-wipe transition on style/theme switch is temporarily disabled.
	#_popouts.visual_transition_requested.connect(play_grid_wipe)
	add_child(_popouts)

	_category_wheel = CATEGORY_WHEEL_SCENE.instantiate() as HdCategoryWheel
	_category_wheel.name = "CategoryWheel"
	add_child(_category_wheel)

	_toast_label = Label.new()
	_toast_label.name = "EditorToast"
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_stylebox_override("normal", HdUiFonts.capsule_style(Color(Color("#3b1a1a"), 0.92), 12))
	_toast_label.add_theme_color_override("font_color", HdUiFonts.WHITE)
	_toast_label.hide()
	add_child(_toast_label)


func _make_ear_tab(node_name: String, bg: Color) -> Label:
	var lbl: Label = Label.new()
	lbl.name = node_name
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = bg
	st.corner_radius_bottom_left = 10
	st.corner_radius_bottom_right = 10
	st.content_margin_left = 14.0
	st.content_margin_right = 14.0
	st.content_margin_top = 4.0
	st.content_margin_bottom = 6.0
	lbl.add_theme_stylebox_override("normal", st)
	lbl.add_theme_color_override("font_color", HdUiFonts.WHITE)
	lbl.hide()
	return lbl


func _build_top_bar() -> void:
	_top_bar = Panel.new()
	_top_bar.name = "TopBar"
	_top_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	_top_bar_style = StyleBoxFlat.new()
	_top_bar_style.bg_color = TOP_BAR_NORMAL_COLOR
	_top_bar_style.border_color = Color(1.0, 1.0, 1.0, 0.55)
	_top_bar_style.border_width_bottom = 2
	_top_bar.add_theme_stylebox_override("panel", _top_bar_style)
	add_child(_top_bar)

	# Single top-left mode toggle slot: ObjectsModeButton (parts mode) vs SoundsModeButton (sounds mode)
	_objects_btn = HdSvgButton.new()
	_objects_btn.name = "ObjectsModeButton"
	_objects_btn.texture_normal = OBJECTS_TEX
	_objects_btn.texture_hover = OBJECTS_BLINK_TEX
	_objects_btn.pressed.connect(func() -> void:
		_popouts.close_popout()
		HdEditorBridge.set_sound_mode(true)
	)
	_top_bar.add_child(_objects_btn)

	_sounds_btn = HdSvgButton.new()
	_sounds_btn.name = "SoundsModeButton"
	_sounds_btn.texture_normal = SOUNDS_OPEN_TEX
	_sounds_btn.texture_hover = SOUNDS_TEX
	_sounds_btn.pressed.connect(func() -> void:
		_popouts.close_popout()
		HdEditorBridge.set_sound_mode(false)
	)
	_sounds_btn.hide()
	_top_bar.add_child(_sounds_btn)

	for i: int in 12:
		var slot: HdEditorQuickSlot = HdEditorQuickSlot.new()
		slot.name = "QuickSlot%d" % i
		slot.slot_index = i
		slot.pressed.connect(func() -> void:
			_popouts.close_popout()
			HdEditorBridge.select_quick_slot(i)
		)
		_quick_slots.append(slot)
		_top_bar.add_child(slot)

	_palette_btn = HdSvgButton.new()
	_palette_btn.name = "PaletteButton"
	_palette_btn.texture_normal = PALETTE_TEX
	_palette_btn.pressed.connect(func() -> void:
		_popouts.close_popout()
		HdEditorBridge.open_palette_wheel()
	)
	_top_bar.add_child(_palette_btn)

	_top_handle = HdSvgButton.new()
	_top_handle.name = "TopCollapseHandle"
	_top_handle.texture_normal = HANDLE_TOP_TEX
	_top_handle.pressed.connect(func() -> void:
		_top_collapsed = not _top_collapsed
		_animate_collapse("_top_slide", 1.0 if _top_collapsed else 0.0)
	)
	add_child(_top_handle)


func _build_left_bar() -> void:
	_left_bar = TextureRect.new()
	_left_bar.name = "LeftBar"
	_left_bar.texture = LEFT_PANEL_TEX
	_left_bar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_left_bar.stretch_mode = TextureRect.STRETCH_SCALE
	_left_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_left_bar)

	_left_active_highlight = ColorRect.new()
	_left_active_highlight.name = "LeftActiveHighlight"
	_left_active_highlight.color = Color("#592522")
	_left_active_highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left_active_highlight.hide()
	_left_bar.add_child(_left_active_highlight)

	_style_btn = HdSvgButton.new()
	_style_btn.name = "StyleButton"
	_style_btn.texture_background = STYLE_BTN_BG
	_style_btn.texture_background_pressed = STYLE_BTN_BG_PRESSED
	_style_btn.pressed.connect(func() -> void: _popouts.open_popout("style", 0.22))
	_left_bar.add_child(_style_btn)

	_theme_btn = HdSvgButton.new()
	_theme_btn.name = "ThemeButton"
	_theme_btn.texture_background = SHORT_BTN_BG
	_theme_btn.texture_background_pressed = SHORT_BTN_BG_PRESSED
	_theme_btn.pressed.connect(func() -> void: _popouts.open_popout("theme", 0.34))
	_left_bar.add_child(_theme_btn)

	_liquid_btn = HdSvgButton.new()
	_liquid_btn.name = "LiquidButton"
	_liquid_btn.pressed.connect(func() -> void:
		_popouts.close_popout()
		HdEditorBridge.open_liquid_drag()
	)
	_left_bar.add_child(_liquid_btn)

	_autoscroll_btn = HdSvgButton.new()
	_autoscroll_btn.name = "AutoscrollButton"
	_autoscroll_btn.texture_background = SHORT_BTN_BG
	_autoscroll_btn.texture_background_pressed = SHORT_BTN_BG_PRESSED
	_autoscroll_btn.texture_normal = AUTOSCROLL_BTN_TEX
	_autoscroll_btn.pressed.connect(func() -> void: _popouts.open_popout("autoscroll", 0.45))
	_left_bar.add_child(_autoscroll_btn)

	_autoscroll_badge = Label.new()
	_autoscroll_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_autoscroll_badge.add_theme_color_override("font_color", HdUiFonts.MAROON)
	_autoscroll_btn.add_child(_autoscroll_badge)

	_meteorites_btn = HdSvgButton.new()
	_meteorites_btn.name = "MeteoritesButton"
	_meteorites_btn.pressed.connect(HdEditorBridge.toggle_meteorites)
	_left_bar.add_child(_meteorites_btn)

	_time_btn = HdSvgButton.new()
	_time_btn.name = "TimeButton"
	_time_btn.texture_normal = TIME_BTN_TEX
	_time_btn.texture_pressed = TIME_BTN_PRESSED_TEX
	_time_btn.pressed.connect(func() -> void: _popouts.open_popout("time", 0.56))
	_left_bar.add_child(_time_btn)

	for i: int in 3:
		var digit: TextureRect = TextureRect.new()
		digit.name = "TimeDigit%d" % i
		digit.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		digit.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		digit.modulate = Color("#1e1e1e")
		digit.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_time_digits.append(digit)
		_time_btn.add_child(digit)

	_clear_btn = HdSvgButton.new()
	_clear_btn.name = "ClearConditionButton"
	_clear_btn.texture_normal = CLEAR_BTN_TEX
	_clear_btn.texture_pressed = CLEAR_BTN_PRESSED_TEX
	_clear_btn.pressed.connect(func() -> void: _popouts.open_popout("clear_condition", 0.68))
	_left_bar.add_child(_clear_btn)

	_clear_badge = Label.new()
	_clear_badge.name = "ClearBadge"
	_clear_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clear_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clear_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_clear_badge.add_theme_stylebox_override("normal", HdUiFonts.capsule_style(Color.WHITE, 6, 8.0, 2.0))
	_clear_badge.add_theme_color_override("font_color", HdUiFonts.MAROON)
	_clear_badge.hide()
	_clear_btn.add_child(_clear_badge)

	_music_btn = HdSvgButton.new()
	_music_btn.name = "MusicButton"
	_music_btn.pressed.connect(HdEditorBridge.toggle_course_music)
	_left_bar.add_child(_music_btn)

	_trail_btn = HdSvgButton.new()
	_trail_btn.name = "TrailButton"
	_trail_btn.pressed.connect(HdEditorBridge.toggle_mario_trail)
	_left_bar.add_child(_trail_btn)

	_left_handle = HdSvgButton.new()
	_left_handle.name = "LeftCollapseHandle"
	_left_handle.texture_normal = HANDLE_SIDE_TEX
	_left_handle.pressed.connect(func() -> void:
		_left_collapsed = not _left_collapsed
		_animate_collapse("_left_slide", 1.0 if _left_collapsed else 0.0)
	)
	add_child(_left_handle)


func _build_right_bar() -> void:
	_right_bar = Panel.new()
	_right_bar.name = "RightBar"
	_right_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	var right_style: StyleBoxFlat = StyleBoxFlat.new()
	right_style.bg_color = TOP_BAR_NORMAL_COLOR
	right_style.border_color = Color(1.0, 1.0, 1.0, 0.55)
	right_style.border_width_left = 2
	_right_bar.add_theme_stylebox_override("panel", right_style)
	add_child(_right_bar)

	_right_active_highlight = ColorRect.new()
	_right_active_highlight.name = "RightActiveHighlight"
	_right_active_highlight.color = Color("#592522")
	_right_active_highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right_active_highlight.hide()
	_right_bar.add_child(_right_active_highlight)

	_menu_btn = HdSvgButton.new()
	_menu_btn.name = "MenuButton"
	_menu_btn.texture_normal = MENU_TEX
	_menu_btn.pressed.connect(_open_main_menu)
	_right_bar.add_child(_menu_btn)

	_coursebot_btn = HdSvgButton.new()
	_coursebot_btn.name = "CoursebotButton"
	_coursebot_btn.texture_background = SQUARE_BTN_BG
	_coursebot_btn.texture_background_pressed = SQUARE_BTN_BG_PRESSED
	_coursebot_btn.texture_normal = COURSEBOT_TEX
	_coursebot_btn.pressed.connect(func() -> void: _popouts.open_popout("coursebot", 0.30))
	_right_bar.add_child(_coursebot_btn)

	_eraser_btn = HdSvgButton.new()
	_eraser_btn.name = "EraserButton"
	_eraser_btn.texture_normal = ERASER_TEX
	_eraser_btn.pressed.connect(func() -> void:
		_popouts.close_popout()
		HdEditorBridge.toggle_eraser()
	)
	_right_bar.add_child(_eraser_btn)

	_dog_btn = HdSvgButton.new()
	_dog_btn.name = "UndoDogButton"
	_dog_btn.texture_normal = DOG_TEX
	_dog_btn.pressed.connect(func() -> void:
		GM.audio_play_sound(A.snd_wrong, 0.0, false)
		_show_toast(Locale.tr_key(&"editor.undo_unavailable"))
	)
	_right_bar.add_child(_dog_btn)

	_rocket_btn = HdSvgButton.new()
	_rocket_btn.name = "RocketButton"
	_rocket_btn.texture_normal = ROCKET_TEX
	_rocket_btn.button_down.connect(_on_rocket_down)
	_rocket_btn.button_up.connect(_on_rocket_up)
	_right_bar.add_child(_rocket_btn)

	_rocket_progress = ProgressBar.new()
	_rocket_progress.name = "RocketProgress"
	_rocket_progress.max_value = 1.0
	_rocket_progress.show_percentage = false
	_rocket_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rocket_progress.hide()
	_rocket_btn.add_child(_rocket_progress)

	_right_handle = HdSvgButton.new()
	_right_handle.name = "RightCollapseHandle"
	_right_handle.texture_normal = HANDLE_SIDE_TEX
	_right_handle.flip_h = true
	_right_handle.pressed.connect(func() -> void:
		_right_collapsed = not _right_collapsed
		_animate_collapse("_right_slide", 1.0 if _right_collapsed else 0.0)
	)
	add_child(_right_handle)


func _refresh_localization() -> void:
	var font: Font = HdUiFonts.for_locale()
	var playtesting: bool = HdEditorBridge.is_playtesting() or (HdEditorBridge.level_manager() == null and _last_playtesting)
	_clapperboard.label_text = Locale.tr_key(&"editor.edit" if playtesting else &"editor.play")
	_sound_mode_badge.text = Locale.tr_key(&"editor.sounds_mode")
	_sound_mode_badge.add_theme_font_override("font", font)
	_eraser_mode_badge.text = str(Locale.by_legacy_id(156))
	_eraser_mode_badge.add_theme_font_override("font", font)
	_liquid_hint.text = Locale.tr_key(&"editor.liquid_mode_hint")
	_liquid_hint.add_theme_font_override("font", font)
	_toast_label.add_theme_font_override("font", font)
	_autoscroll_badge.add_theme_font_override("font", font)
	_clear_badge.add_theme_font_override("font", font)
	_popouts.refresh_contents()
	if _category_wheel != null:
		_category_wheel.refresh_localization()


func _sync_from_backend(delta: float) -> void:
	var lm: GMObject = HdEditorBridge.level_manager()
	var editing: bool = lm != null and lm.editor == 1.0
	var playtesting: bool = (lm != null and lm.editor == 0.0) or (lm == null and _last_playtesting)
	if lm != null:
		_last_playtesting = playtesting
	var sound_mode: bool = HdEditorBridge.is_sound_mode()
	var eraser_on: bool = HdEditorBridge.is_eraser_active()
	var wheel_open: bool = HdEditorBridge.is_wheel_open()
	var liquid_open: bool = HdEditorBridge.is_liquid_drag_open()
	var zoom_active: bool = HdEditorBridge.is_zoom_active()

	var hide_bars: bool = (not editing) or playtesting or wheel_open or liquid_open or zoom_active
	var hide_clapper: bool = wheel_open or liquid_open or zoom_active
	if hide_bars != _bars_hidden_target or hide_clapper != _clapper_hidden_target:
		_bars_hidden_target = hide_bars
		_clapper_hidden_target = hide_clapper
		if hide_bars:
			_popouts.close_popout()
		_animate_visibility()

	_clapperboard.is_playtesting = playtesting
	_clapperboard.label_text = Locale.tr_key(&"editor.edit" if playtesting else &"editor.play")
	if _category_wheel != null:
		_category_wheel.sync_from_backend(editing and wheel_open)
	if lm == null:
		# Keep toolbar state frozen while obj_mario_transform2 temporarily deactivates instances.
		return

	_top_bar_style.bg_color = TOP_BAR_SOUND_COLOR if sound_mode else TOP_BAR_NORMAL_COLOR
	_erase_bg_overlay.visible = editing and eraser_on and not zoom_active
	_sound_mode_badge.visible = editing and sound_mode and not hide_bars
	_eraser_mode_badge.visible = editing and eraser_on and not sound_mode and not hide_bars
	_liquid_close_btn.visible = editing and liquid_open
	_liquid_hint.visible = editing and liquid_open

	var cards: Array[GMObject] = HdEditorBridge.quick_cards()
	for i: int in _quick_slots.size():
		if i < cards.size():
			_quick_slots[i].sync_from_legacy(cards[i])

	_objects_btn.visible = not sound_mode
	_sounds_btn.visible = sound_mode
	_palette_btn.visible = not sound_mode
	_palette_btn.disabled = sound_mode

	var is_night: bool = G.modo_noche == 1.0
	_style_btn.texture_normal = _style_textures.get(HdEditorBridge.current_style_key())
	var theme_key: String = HdEditorBridge.theme_asset_key(G.bg_level, is_night)
	_theme_btn.texture_normal = _theme_short_textures.get(theme_key)

	var liq: String = HdEditorBridge.liquid_kind()
	match liq:
		"water":
			_liquid_btn.texture_normal = LIQUID_WATER_TEX
			_liquid_btn.disabled = false
		"lava":
			_liquid_btn.texture_normal = LIQUID_LAVA_TEX
			_liquid_btn.disabled = false
		"poison":
			_liquid_btn.texture_normal = LIQUID_POISON_TEX
			_liquid_btn.disabled = false
		_:
			_liquid_btn.texture_normal = LIQUID_NONE_TEX
			_liquid_btn.disabled = true

	var auto_idx: int = clampi(int(G.autoavance), 0, 3)
	_autoscroll_badge.text = "" if auto_idx == 0 else str(auto_idx) + "x"

	if not HdEditorBridge.meteorites_available():
		_meteorites_btn.texture_normal = METEOR_NONE_TEX
		_meteorites_btn.disabled = true
	else:
		_meteorites_btn.disabled = false
		_meteorites_btn.texture_normal = METEOR_ON_TEX if G.meteoritos == 1.0 else METEOR_OFF_TEX

	var time_str: String = str(HdEditorBridge.current_time_limit())
	var pad_count: int = 3 - time_str.length()
	for i: int in 3:
		if i < pad_count:
			_time_digits[i].hide()
		else:
			_time_digits[i].show()
			_time_digits[i].texture = _button_digits[clampi(int(time_str[i - pad_count]), 0, 9)]

	var has_clear: bool = G.condiciones == 1.0
	_clear_badge.visible = has_clear
	if has_clear:
		_clear_badge.text = "ON"

	_music_btn.texture_normal = MUSIC_OFF_TEX if G.sounds_level == 1.0 else MUSIC_ON_TEX
	_trail_btn.texture_normal = TRAIL_ON_TEX if G.player_trail == 1.0 else TRAIL_OFF_TEX

	_coursebot_btn.texture_normal = COURSEBOT_OPEN_TEX if (_popouts.is_open() and _popouts.active_kind() == "coursebot") else COURSEBOT_TEX
	if eraser_on:
		_eraser_anim_time += delta
		var use_jump: bool = int(floor(_eraser_anim_time * 3.0)) % 2 == 1
		_eraser_btn.texture_normal = ERASER_JUMP_TEX if use_jump else ERASER_DUCK_TEX
	else:
		_eraser_anim_time = 0.0
		_eraser_btn.texture_normal = ERASER_TEX

	_update_active_highlights()


func _update_active_highlights() -> void:
	var s: float = HdUiFonts.ui_scale(_last_canvas)
	var kind: String = _popouts.active_kind() if _popouts.is_open() else ""
	_left_active_highlight.hide()
	_right_active_highlight.hide()
	if kind.is_empty():
		return
	var left_w: float = _left_bar.size.x
	match kind:
		"style":
			_left_active_highlight.position = Vector2(0.0, 8.0 * s)
			_left_active_highlight.size = Vector2(left_w, 76.0 * s)
			_left_active_highlight.show()
		"theme":
			_left_active_highlight.position = Vector2(0.0, 80.0 * s)
			_left_active_highlight.size = Vector2(left_w, 70.0 * s)
			_left_active_highlight.show()
		"autoscroll":
			_left_active_highlight.position = Vector2(0.0, 146.0 * s)
			_left_active_highlight.size = Vector2(left_w, 70.0 * s)
			_left_active_highlight.show()
		"time":
			_left_active_highlight.position = Vector2(0.0, 214.0 * s)
			_left_active_highlight.size = Vector2(left_w, 76.0 * s)
			_left_active_highlight.show()
		"clear_condition":
			_left_active_highlight.position = Vector2(0.0, 286.0 * s)
			_left_active_highlight.size = Vector2(left_w, 76.0 * s)
			_left_active_highlight.show()
		"coursebot":
			_right_active_highlight.position = Vector2(0.0, 86.0 * s)
			_right_active_highlight.size = Vector2(_right_bar.size.x, 78.0 * s)
			_right_active_highlight.show()


func _layout_all() -> void:
	var canvas: Rect2 = HdUiFonts.canvas_rect(self)
	_last_canvas = canvas
	var s: float = HdUiFonts.ui_scale(canvas)

	_erase_bg_overlay.position = canvas.position
	_erase_bg_overlay.size = canvas.size
	_erase_bg_overlay.corner_px = 24.0 * s

	# Top bar
	var top_h: float = 78.0 * s
	var top_y: float = canvas.position.y - top_h * ((1.0 - _bars_reveal) + _top_slide)
	_top_bar.position = Vector2(canvas.position.x, top_y)
	_top_bar.size = Vector2(canvas.size.x, top_h)
	_top_bar.visible = _bars_reveal > 0.02

	var mode_pos: Vector2 = Vector2(14.0, 4.0) * s
	var mode_size: Vector2 = Vector2(68.0, 70.0) * s
	_objects_btn.position = mode_pos
	_objects_btn.size = mode_size
	_sounds_btn.position = mode_pos
	_sounds_btn.size = mode_size

	var slots_left: float = 102.0 * s
	var slots_right: float = canvas.size.x - 98.0 * s
	var slot_step: float = (slots_right - slots_left) / 12.0
	var slot_w: float = minf(66.0 * s, slot_step - 6.0 * s)
	var slot_h: float = slot_w * (69.0 / 66.0)
	var slot_y: float = (top_h - slot_h) * 0.5
	for i: int in 12:
		_quick_slots[i].position = Vector2(slots_left + float(i) * slot_step + (slot_step - slot_w) * 0.5, slot_y)
		_quick_slots[i].size = Vector2(slot_w, slot_h)

	_palette_btn.position = Vector2(canvas.size.x - 84.0 * s, 4.0 * s)
	_palette_btn.size = Vector2(68.0, 70.0) * s

	_top_handle.position = Vector2(canvas.position.x + (canvas.size.x - 69.0 * s) * 0.5, top_y + top_h)
	_top_handle.size = Vector2(69.0, 15.0) * s
	_top_handle.visible = _bars_reveal > 0.02 and _top_collapsed

	# Left bar
	var left_w: float = 168.0 * s
	var left_h: float = 438.0 * s
	var left_x: float = canvas.position.x - left_w * ((1.0 - _bars_reveal) + _left_slide)
	var left_y: float = canvas.position.y + 82.0 * s
	_left_bar.position = Vector2(left_x, left_y)
	_left_bar.size = Vector2(left_w, left_h)
	_left_bar.visible = _bars_reveal > 0.02

	_style_btn.position = Vector2(18.0, 14.0) * s
	_style_btn.size = Vector2(126.0, 66.0) * s
	_theme_btn.position = Vector2(18.0, 86.0) * s
	_theme_btn.size = Vector2(57.0, 60.0) * s
	_liquid_btn.position = Vector2(87.0, 86.0) * s
	_liquid_btn.size = Vector2(57.0, 60.0) * s
	_autoscroll_btn.position = Vector2(18.0, 152.0) * s
	_autoscroll_btn.size = Vector2(57.0, 60.0) * s
	_autoscroll_badge.position = Vector2(30.0, 34.0) * s
	_autoscroll_badge.add_theme_font_size_override("font_size", maxi(10, int(round(13.0 * s))))
	_meteorites_btn.position = Vector2(87.0, 152.0) * s
	_meteorites_btn.size = Vector2(57.0, 60.0) * s
	_time_btn.position = Vector2(18.0, 220.0) * s
	_time_btn.size = Vector2(126.0, 66.0) * s
	for i: int in 3:
		_time_digits[i].position = Vector2(54.0 + float(i) * 20.0, 19.0) * s
		_time_digits[i].size = Vector2(17.0, 27.0) * s
	_clear_btn.position = Vector2(18.0, 292.0) * s
	_clear_btn.size = Vector2(126.0, 66.0) * s
	_clear_badge.position = Vector2(60.0, 18.0) * s
	_clear_badge.size = Vector2(56.0, 28.0) * s
	_clear_badge.add_theme_font_size_override("font_size", maxi(11, int(round(14.0 * s))))
	_music_btn.position = Vector2(18.0, 370.0) * s
	_music_btn.size = Vector2(57.0, 57.0) * s
	_trail_btn.position = Vector2(87.0, 370.0) * s
	_trail_btn.size = Vector2(54.0, 57.0) * s

	_left_handle.position = Vector2(left_x + left_w - 2.0 * s, left_y + (left_h - 69.0 * s) * 0.5)
	_left_handle.size = Vector2(15.0, 69.0) * s
	_left_handle.visible = _bars_reveal > 0.02 and _left_collapsed

	# Right bar (full height below TopBar, matching SMM2 reference)
	var right_w: float = 88.0 * s
	var right_h: float = canvas.size.y - top_h
	var right_x: float = canvas.end.x - right_w + right_w * ((1.0 - _bars_reveal) + _right_slide)
	var right_y: float = canvas.position.y + top_h
	_right_bar.position = Vector2(right_x, right_y)
	_right_bar.size = Vector2(right_w, right_h)
	_right_bar.visible = _bars_reveal > 0.02

	_menu_btn.position = Vector2(14.0, 14.0) * s
	_menu_btn.size = Vector2(60.0, 66.0) * s
	_coursebot_btn.position = Vector2(14.0, 92.0) * s
	_coursebot_btn.size = Vector2(60.0, 66.0) * s

	_rocket_btn.position = Vector2(14.0 * s, right_h - 80.0 * s)
	_rocket_btn.size = Vector2(60.0, 66.0) * s
	_rocket_progress.position = Vector2(4.0, 56.0) * s
	_rocket_progress.size = Vector2(52.0, 8.0) * s
	_dog_btn.position = Vector2(14.0 * s, right_h - 160.0 * s)
	_dog_btn.size = Vector2(60.0, 66.0) * s
	_eraser_btn.position = Vector2(12.5 * s, right_h - 252.0 * s)
	_eraser_btn.size = Vector2(63.0, 78.0) * s

	_right_handle.position = Vector2(right_x - 13.0 * s, right_y + (right_h - 69.0 * s) * 0.5)
	_right_handle.size = Vector2(15.0, 69.0) * s
	_right_handle.visible = _bars_reveal > 0.02 and _right_collapsed

	# Clapperboard
	var clap_size: Vector2 = Vector2(117.0, 93.0) * s
	var clap_y: float = canvas.end.y - clap_size.y - 10.0 * s + (clap_size.y + 20.0 * s) * (1.0 - _clapper_reveal)
	_clapperboard.position = Vector2(canvas.position.x + 18.0 * s, clap_y)
	_clapperboard.size = clap_size
	_clapperboard.visible = _clapper_reveal > 0.02

	# Liquid mode HUD + Ear tabs + Toast
	_liquid_close_btn.position = Vector2(canvas.end.x - 60.0 * s, canvas.position.y + 16.0 * s)
	_liquid_close_btn.size = Vector2(44.0, 44.0) * s
	_liquid_hint.add_theme_font_size_override("font_size", maxi(12, int(round(16.0 * s))))
	_liquid_hint.reset_size()
	_liquid_hint.position = Vector2(canvas.position.x + (canvas.size.x - _liquid_hint.size.x) * 0.5, canvas.position.y + 18.0 * s)

	_sound_mode_badge.add_theme_font_size_override("font_size", maxi(12, int(round(15.0 * s))))
	_sound_mode_badge.reset_size()
	_sound_mode_badge.position = Vector2(canvas.position.x + 178.0 * s, top_y + top_h)

	_eraser_mode_badge.add_theme_font_size_override("font_size", maxi(12, int(round(15.0 * s))))
	_eraser_mode_badge.reset_size()
	_eraser_mode_badge.position = Vector2(canvas.position.x + 178.0 * s, top_y + top_h)

	_toast_label.add_theme_font_size_override("font_size", maxi(12, int(round(15.0 * s))))
	_toast_label.reset_size()
	_toast_label.position = Vector2(canvas.position.x + (canvas.size.x - _toast_label.size.x) * 0.5, canvas.end.y - 54.0 * s)

	_update_active_highlights()
	if _category_wheel != null:
		_category_wheel.relayout()


func _on_clapperboard_clapped() -> void:
	_popouts.close_popout()
	HdEditorBridge.trigger_playtest_toggle()


func _on_rocket_down() -> void:
	if not HdEditorBridge.is_editing():
		return
	_rocket_holding = true
	_rocket_elapsed = 0.0
	_rocket_progress.value = 0.0
	_rocket_progress.show()
	GM.audio_play_sound(A.snd_rocket_count, 0.0, false)


func _on_rocket_up() -> void:
	if not _rocket_holding:
		return
	_rocket_holding = false
	_rocket_elapsed = 0.0
	_rocket_progress.hide()
	GM.audio_stop_sound(A.snd_rocket_count)


func _tick_rocket(delta: float) -> void:
	if not _rocket_holding:
		return
	_rocket_elapsed += delta
	_rocket_progress.value = clampf(_rocket_elapsed / ROCKET_HOLD_SECONDS, 0.0, 1.0)
	if _rocket_elapsed >= ROCKET_HOLD_SECONDS:
		_rocket_holding = false
		_rocket_elapsed = 0.0
		_rocket_progress.hide()
		GM.audio_stop_sound(A.snd_rocket_count)
		HdEditorBridge.clear_course_rocket()


func _open_main_menu() -> void:
	if _main_menu != null:
		return
	_popouts.close_popout()
	GM.audio_play_sound(A.snd_abrir_menu, 0.0, false)
	var creator: GMObject = HdEditorBridge.playtest_toggle()
	if creator != null and creator.music_editor != null:
		GM.audio_pause_sound(creator.music_editor)
		_paused_music_by_menu = true
	GM.set_ui_modal_blocked(true)
	_main_menu = MAIN_MENU_SCENE.instantiate() as HdMainMenu
	_main_menu.closed.connect(_on_main_menu_closed)
	add_child(_main_menu)


func _on_main_menu_closed() -> void:
	if _main_menu != null:
		_main_menu.queue_free()
		_main_menu = null
	GM.set_ui_modal_blocked(false)
	if _paused_music_by_menu:
		_paused_music_by_menu = false
		var creator: GMObject = HdEditorBridge.playtest_toggle()
		if GM.room == A.rm_editor and creator != null and creator.music_editor != null:
			GM.audio_resume_sound(creator.music_editor)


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
	_toast_tween.tween_interval(1.6)
	_toast_tween.tween_property(_toast_label, "modulate:a", 0.0, 0.3)
	_toast_tween.tween_callback(_toast_label.hide)


func _animate_visibility() -> void:
	_restart_bars_tween()
	_bars_tween.set_parallel(true)
	_bars_tween.tween_method(func(v: float) -> void:
		_bars_reveal = v
		_layout_all()
	, _bars_reveal, 0.0 if _bars_hidden_target else 1.0, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_bars_tween.tween_method(func(v: float) -> void:
		_clapper_reveal = v
		_layout_all()
	, _clapper_reveal, 0.0 if _clapper_hidden_target else 1.0, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _animate_collapse(prop: String, target: float) -> void:
	_restart_bars_tween()
	var start: float = _top_slide if prop == "_top_slide" else (_left_slide if prop == "_left_slide" else _right_slide)
	_bars_tween.tween_method(func(v: float) -> void:
		set(prop, v)
		_layout_all()
	, start, target, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _restart_bars_tween() -> void:
	if _bars_tween != null:
		_bars_tween.kill()
	_bars_tween = create_tween()


func _kill_tweens() -> void:
	if _bars_tween != null:
		_bars_tween.kill()
	if _toast_tween != null:
		_toast_tween.kill()


class _TileWipeTransition extends Control:
	const COLS: int = 16
	const ROWS: int = 9
	const DURATION: float = 0.42

	var _snapshot: ImageTexture = null
	var _elapsed: float = 0.0

	func start(tex: ImageTexture, canvas: Rect2) -> void:
		_snapshot = tex
		_elapsed = 0.0
		position = canvas.position
		size = canvas.size
		show()
		queue_redraw()

	func clear() -> void:
		_snapshot = null
		hide()

	func _process(delta: float) -> void:
		if not visible or _snapshot == null:
			return
		_elapsed += delta
		if _elapsed >= DURATION:
			clear()
			return
		queue_redraw()

	func _draw() -> void:
		if _snapshot == null:
			return
		var tex_size: Vector2 = _snapshot.get_size()
		var cell_dst: Vector2 = Vector2(size.x / float(COLS), size.y / float(ROWS))
		var cell_src: Vector2 = Vector2(tex_size.x / float(COLS), tex_size.y / float(ROWS))
		for row: int in ROWS:
			for col: int in COLS:
				var delay: float = float(col + row) / float(COLS + ROWS - 2) * (DURATION * 0.55)
				var local_t: float = clampf((_elapsed - delay) / (DURATION * 0.45), 0.0, 1.0)
				if local_t >= 1.0:
					continue
				var scale_x: float = 1.0 - local_t
				var dst_w: float = cell_dst.x * scale_x
				var dst_pos: Vector2 = Vector2(float(col) * cell_dst.x + (cell_dst.x - dst_w) * 0.5, float(row) * cell_dst.y)
				var src_rect: Rect2 = Rect2(Vector2(float(col), float(row)) * cell_src, cell_src)
				draw_texture_rect_region(_snapshot, Rect2(dst_pos, Vector2(dst_w, cell_dst.y)), src_rect)


class _EraseBorderOverlay extends Control:
	var border_texture: Texture2D = null:
		set(value):
			if border_texture != value:
				border_texture = value
				queue_redraw()
	var corner_px: float = 24.0:
		set(value):
			if not is_equal_approx(corner_px, value):
				corner_px = value
				queue_redraw()

	func _draw() -> void:
		if border_texture == null or size.x <= 1.0 or size.y <= 1.0:
			return
		var tex_size: Vector2 = border_texture.get_size()
		if tex_size.x < 4.0 or tex_size.y < 4.0:
			return
		var hw: float = tex_size.x * 0.5
		var hh: float = tex_size.y * 0.5
		var m: float = minf(corner_px, minf(size.x * 0.5, size.y * 0.5))
		var inner_w: float = maxf(0.0, size.x - m * 2.0)
		var inner_h: float = maxf(0.0, size.y - m * 2.0)

		# Corners only (keep center playfield 100% transparent)
		draw_texture_rect_region(border_texture, Rect2(0.0, 0.0, m, m), Rect2(0.0, 0.0, hw, hh))
		draw_texture_rect_region(border_texture, Rect2(size.x - m, 0.0, m, m), Rect2(hw, 0.0, hw, hh))
		draw_texture_rect_region(border_texture, Rect2(0.0, size.y - m, m, m), Rect2(0.0, hh, hw, hh))
		draw_texture_rect_region(border_texture, Rect2(size.x - m, size.y - m, m, m), Rect2(hw, hh, hw, hh))

		# Edge strips stretched between corners
		if inner_w > 0.0:
			draw_texture_rect_region(border_texture, Rect2(m, 0.0, inner_w, m), Rect2(hw - 1.0, 0.0, 2.0, hh))
			draw_texture_rect_region(border_texture, Rect2(m, size.y - m, inner_w, m), Rect2(hw - 1.0, hh, 2.0, hh))
		if inner_h > 0.0:
			draw_texture_rect_region(border_texture, Rect2(0.0, m, m, inner_h), Rect2(0.0, hh - 1.0, hw, 2.0))
			draw_texture_rect_region(border_texture, Rect2(size.x - m, m, m, inner_h), Rect2(hw, hh - 1.0, hw, 2.0))
