class_name NsmbuCharacterVisuals
extends RefCounted
## Character palette tinting and P1-P4 overhead badge helpers for multiplayer readability.

const SLOT_BADGE_COLORS: Array[Color] = [
	Color("#e53935"),
	Color("#2e9d48"),
	Color("#1e88e5"),
	Color("#e04084"),
]

const CHARACTER_PALETTES: Array[Dictionary] = [
	{
		"name": "Mario",
		"primary": Color("#e53935"),
		"secondary": Color("#1e40af"),
		"strength": 0.0,
	},
	{
		"name": "Luigi",
		"primary": Color("#2e9d48"),
		"secondary": Color("#1b3f8b"),
		"strength": 0.92,
	},
	{
		"name": "Toad",
		"primary": Color("#1e88e5"),
		"secondary": Color("#f5f5f5"),
		"strength": 0.92,
	},
	{
		"name": "Toadette",
		"primary": Color("#e04084"),
		"secondary": Color("#ffd54f"),
		"strength": 0.92,
	},
]


static func palette_for_character(character_id: int) -> Dictionary:
	var idx: int = clampi(character_id, 0, CHARACTER_PALETTES.size() - 1)
	return (CHARACTER_PALETTES[idx] as Dictionary).duplicate()


static func badge_for_slot(slot_index: int) -> Dictionary:
	var clamped: int = clampi(slot_index, 0, SLOT_BADGE_COLORS.size() - 1)
	return {
		"slot": clamped,
		"label": "P%d" % (clamped + 1),
		"color": SLOT_BADGE_COLORS[clamped],
	}


static func apply_character_tint(character_id: int) -> bool:
	var pal: Dictionary = palette_for_character(character_id)
	var strength: float = float(pal.get("strength", 0.0))
	if strength <= 0.001:
		return false
	GM.set_palette_tint(
		pal.get("primary", Color.WHITE) as Color,
		pal.get("secondary", Color.WHITE) as Color,
		strength
	)
	return true


static func draw_overhead_badge(center_x: float, top_y: float, slot_index: int) -> void:
	var badge: Dictionary = badge_for_slot(slot_index)
	var col: Color = badge.get("color", Color.WHITE) as Color
	var bx: float = roundf(center_x) - 5.0
	var by: float = roundf(top_y) - 6.0
	GM.renderer.draw_solid_rect(Rect2(bx - 1.0, by - 1.0, 12.0, 6.0), Color(0.06, 0.08, 0.12, 0.9))
	GM.renderer.draw_solid_rect(Rect2(bx, by, 10.0, 4.0), col)
