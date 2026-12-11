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


static func card_style(bg: Color, border: Color, radius: int = 14, border_w: int = 2) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(border_w)
	box.border_width_bottom = maxi(border_w + 2, 4)
	box.set_corner_radius_all(radius)
	box.content_margin_left = 14.0
	box.content_margin_right = 14.0
	box.content_margin_top = 10.0
	box.content_margin_bottom = 10.0
	return box


static func style_button(btn: Button, primary: bool, font: Font, font_size: int) -> void:
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_override("font", font)
	btn.add_theme_font_size_override("font_size", font_size)
	var bg: Color = Color("#fdcb00") if primary else Color("#fffdf5")
	var hov: Color = Color("#ffe04b") if primary else Color("#fff4c7")
	var prs: Color = Color("#e0a800") if primary else Color("#f0dfa6")
	var brd: Color = Color("#c88400") if primary else Color("#8a4b44")
	var normal: StyleBoxFlat = card_style(bg, brd, 12, 2)
	var hover: StyleBoxFlat = card_style(hov, brd, 12, 2)
	var pressed: StyleBoxFlat = card_style(prs, brd, 12, 2)
	var focus_box: StyleBoxFlat = card_style(hov, Color("#ff6d00"), 12, 3)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", focus_box)
	btn.add_theme_color_override("font_color", HdUiFonts.MAROON)
	btn.add_theme_color_override("font_hover_color", HdUiFonts.MAROON)
	btn.add_theme_color_override("font_pressed_color", HdUiFonts.MAROON)
	btn.add_theme_color_override("font_focus_color", HdUiFonts.MAROON)


static func apply_font(control: Control, font: Font, font_size: int, color: Color = HdUiFonts.MAROON) -> void:
	control.add_theme_font_override("font", font)
	control.add_theme_font_size_override("font_size", font_size)
	if control is Label:
		control.add_theme_color_override("font_color", color)
