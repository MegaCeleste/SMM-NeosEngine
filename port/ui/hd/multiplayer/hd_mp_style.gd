class_name HdMpStyle
extends RefCounted
## Shared palette, icon lookup, and responsive StyleBox helpers for multiplayer HD UI.

const SLOT_COLORS: Array[Color] = [
	Color("#e53935"),
	Color("#2e9d48"),
	Color("#1e88e5"),
	Color("#e04084"),
]
const SLOT_BG_TINTS: Array[Color] = [
	Color("#fff1f0"),
	Color("#eefbf2"),
	Color("#edf6ff"),
	Color("#fff0f7"),
]

const TEX_P1: Texture2D = preload("res://ui/assets/multiplayer/player_p1.svg")
const TEX_P2: Texture2D = preload("res://ui/assets/multiplayer/player_p2.svg")
const TEX_P3: Texture2D = preload("res://ui/assets/multiplayer/player_p3.svg")
const TEX_P4: Texture2D = preload("res://ui/assets/multiplayer/player_p4.svg")
const TEX_EMPTY: Texture2D = preload("res://ui/assets/multiplayer/player_empty.svg")
const TEX_NETWORK_PLAY: Texture2D = preload("res://ui/assets/multiplayer/network_play.svg")
const TEX_ANTENNA: Texture2D = preload("res://ui/assets/multiplayer/network_antenna.svg")
const TEX_FLAG_BADGE: Texture2D = preload("res://ui/assets/multiplayer/flag_badge.svg")
const TEX_GOAL_FLAG: Texture2D = preload("res://ui/assets/multiplayer/goal_flag.svg")
const TEX_VERSUS: Texture2D = preload("res://ui/assets/multiplayer/versus_icon.svg")
const TEX_COOP: Texture2D = preload("res://ui/assets/multiplayer/coop_icon.svg")
const TEX_TIMER: Texture2D = preload("res://ui/assets/multiplayer/timer_icon.svg")
const TEX_READY: Texture2D = preload("res://ui/assets/multiplayer/ready_check.svg")
const TEX_WARNING: Texture2D = preload("res://ui/assets/multiplayer/warning_icon.svg")
const TEX_KEY: Texture2D = preload("res://ui/assets/multiplayer/key_unlocked.svg")

const CHAR_KEYS: Array[StringName] = [
	&"mp.char.mario",
	&"mp.char.luigi",
	&"mp.char.toad",
	&"mp.char.toadette",
]


static func ui_scale(ctrl: Control) -> float:
	var sz: Vector2 = ctrl.size
	if sz.x <= 10.0 or sz.y <= 10.0:
		sz = ctrl.get_viewport_rect().size
	if sz.x <= 10.0 or sz.y <= 10.0:
		return 1.0
	return clampf(minf(sz.x / 1152.0, sz.y / 648.0), 0.85, 2.5)


static func px(base: float, s: float) -> int:
	return maxi(1, int(round(base * s)))


static func slot_color(slot_index: int) -> Color:
	return SLOT_COLORS[clampi(slot_index, 0, SLOT_COLORS.size() - 1)]


static func slot_tint(slot_index: int) -> Color:
	return SLOT_BG_TINTS[clampi(slot_index, 0, SLOT_BG_TINTS.size() - 1)]


static func slot_icon(slot_index: int, occupied: bool = true) -> Texture2D:
	if not occupied:
		return TEX_EMPTY
	match clampi(slot_index, 0, 3):
		0:
			return TEX_P1
		1:
			return TEX_P2
		2:
			return TEX_P3
		_:
			return TEX_P4


static func character_name(character_id: int) -> String:
	var idx: int = clampi(character_id, 0, CHAR_KEYS.size() - 1)
	return Locale.tr_key(CHAR_KEYS[idx])


static func card_style(
	bg: Color,
	border: Color,
	radius: int = 14,
	border_w: int = 2,
	pad_h: float = 16.0,
	pad_v: float = 12.0,
) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(border_w)
	box.border_width_bottom = maxi(border_w + 2, 4)
	box.set_corner_radius_all(radius)
	box.content_margin_left = pad_h
	box.content_margin_right = pad_h
	box.content_margin_top = pad_v
	box.content_margin_bottom = pad_v
	return box


static func style_button(
	btn: Button,
	primary: bool,
	font: Font,
	font_size: int,
	min_h: float = 0.0,
) -> void:
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_override("font", font)
	btn.add_theme_font_size_override("font_size", font_size)
	var bg: Color = Color("#fdcb00") if primary else Color("#fffdf5")
	var hov: Color = Color("#ffe04b") if primary else Color("#fff4c7")
	var prs: Color = Color("#e0a800") if primary else Color("#f0dfa6")
	var brd: Color = Color("#c88400") if primary else Color("#8a4b44")
	var normal: StyleBoxFlat = card_style(bg, brd, 12, 2, 16.0, 10.0)
	var hover: StyleBoxFlat = card_style(hov, brd, 12, 2, 16.0, 10.0)
	var pressed: StyleBoxFlat = card_style(prs, brd, 12, 2, 16.0, 10.0)
	var focus_box: StyleBoxFlat = card_style(hov, Color("#ff6d00"), 12, 3, 16.0, 10.0)
	var dis: StyleBoxFlat = card_style(Color("#e7e1d3"), Color("#bfb7a4"), 12, 2, 16.0, 10.0)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", focus_box)
	btn.add_theme_stylebox_override("disabled", dis)
	btn.add_theme_color_override("font_color", HdUiFonts.MAROON)
	btn.add_theme_color_override("font_hover_color", HdUiFonts.MAROON)
	btn.add_theme_color_override("font_pressed_color", HdUiFonts.MAROON)
	btn.add_theme_color_override("font_focus_color", HdUiFonts.MAROON)
	btn.add_theme_color_override("font_disabled_color", Color("#8d8374"))
	if min_h > 0.0:
		btn.custom_minimum_size.y = min_h


static func style_line_edit(edit: LineEdit, font: Font, font_size: int, min_h: float) -> void:
	edit.add_theme_font_override("font", font)
	edit.add_theme_font_size_override("font_size", font_size)
	edit.add_theme_color_override("font_color", HdUiFonts.MAROON)
	edit.add_theme_color_override("font_placeholder_color", Color("#968675"))
	edit.add_theme_color_override("caret_color", HdUiFonts.MAROON)
	var normal: StyleBoxFlat = _input_box(Color.WHITE, Color("#c9bc9c"), 2)
	var focus_box: StyleBoxFlat = _input_box(Color.WHITE, Color("#f5b800"), 3)
	var readonly_box: StyleBoxFlat = _input_box(Color("#f3efe2"), Color("#c9bc9c"), 2)
	edit.add_theme_stylebox_override("normal", normal)
	edit.add_theme_stylebox_override("focus", focus_box)
	edit.add_theme_stylebox_override("read_only", readonly_box)
	edit.custom_minimum_size.y = min_h


static func style_option_button(opt: OptionButton, font: Font, font_size: int, min_h: float) -> void:
	opt.add_theme_font_override("font", font)
	opt.add_theme_font_size_override("font_size", font_size)
	opt.add_theme_color_override("font_color", HdUiFonts.MAROON)
	opt.add_theme_color_override("font_hover_color", HdUiFonts.MAROON)
	opt.add_theme_color_override("font_pressed_color", HdUiFonts.MAROON)
	opt.add_theme_color_override("font_focus_color", HdUiFonts.MAROON)
	opt.add_theme_color_override("font_disabled_color", Color("#8d8374"))
	var normal: StyleBoxFlat = _input_box(Color.WHITE, Color("#c9bc9c"), 2)
	var hover: StyleBoxFlat = _input_box(Color("#fff7d6"), Color("#c9bc9c"), 2)
	var pressed: StyleBoxFlat = _input_box(Color("#ffefb0"), Color("#c88400"), 2)
	var focus_box: StyleBoxFlat = _input_box(Color("#fff7d6"), Color("#f5b800"), 3)
	var dis: StyleBoxFlat = _input_box(Color("#ece7db"), Color("#c9bc9c"), 2)
	opt.add_theme_stylebox_override("normal", normal)
	opt.add_theme_stylebox_override("hover", hover)
	opt.add_theme_stylebox_override("pressed", pressed)
	opt.add_theme_stylebox_override("focus", focus_box)
	opt.add_theme_stylebox_override("disabled", dis)
	var popup: PopupMenu = opt.get_popup()
	if popup != null:
		popup.add_theme_font_override("font", font)
		popup.add_theme_font_size_override("font_size", font_size)
	opt.custom_minimum_size.y = min_h


static func style_checkbox(cb: CheckBox, font: Font, font_size: int, min_h: float = 0.0) -> void:
	cb.add_theme_font_override("font", font)
	cb.add_theme_font_size_override("font_size", font_size)
	for color_key: String in [
		"font_color",
		"font_pressed_color",
		"font_hover_color",
		"font_hover_pressed_color",
		"font_focus_color",
		"font_disabled_color",
	]:
		cb.add_theme_color_override(color_key, HdUiFonts.MAROON)
	if min_h > 0.0:
		cb.custom_minimum_size.y = min_h


static func style_item_list(list: ItemList, font: Font, font_size: int) -> void:
	list.add_theme_font_override("font", font)
	list.add_theme_font_size_override("font_size", font_size)
	list.add_theme_color_override("font_color", HdUiFonts.MAROON)
	list.add_theme_color_override("font_selected_color", HdUiFonts.MAROON)
	list.add_theme_color_override("font_hovered_color", HdUiFonts.MAROON)
	var bg: StyleBoxFlat = _input_box(Color.WHITE, Color("#c9bc9c"), 2)
	bg.content_margin_left = 10.0
	bg.content_margin_right = 10.0
	bg.content_margin_top = 8.0
	bg.content_margin_bottom = 8.0
	var sel: StyleBoxFlat = StyleBoxFlat.new()
	sel.bg_color = Color("#ffe066")
	sel.set_corner_radius_all(6)
	list.add_theme_stylebox_override("panel", bg)
	list.add_theme_stylebox_override("selected", sel)
	list.add_theme_stylebox_override("selected_focus", sel)


static func _input_box(bg: Color, border: Color, border_w: int) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(border_w)
	box.set_corner_radius_all(10)
	box.content_margin_left = 14.0
	box.content_margin_right = 14.0
	box.content_margin_top = 6.0
	box.content_margin_bottom = 6.0
	return box


static func apply_font(control: Control, font: Font, font_size: int, color: Color = HdUiFonts.MAROON) -> void:
	control.add_theme_font_override("font", font)
	control.add_theme_font_size_override("font_size", font_size)
	if control is Label:
		control.add_theme_color_override("font_color", color)
