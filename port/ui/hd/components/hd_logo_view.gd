class_name HdLogoView
extends Control
## The modular vector title logo, laid out on the legacy 384x216 grid so letters can fall one by one.

const LOGO_ORIGIN: Vector2 = Vector2(96.0, 27.0)
const LOGO_SIZE: Vector2 = Vector2(192.0, 72.0)
const TEXTURE_PATH: String = "res://ui/assets/logo/%s_%s.svg"
## Each row is the legacy animation slot, the glyph name and its legacy rectangle.
const PARTS: Array = [
	[11, "super", 89.0, 27.0, 73.0, 26.0],
	[10, "m", 96.0, 57.0, 19.0, 23.0],
	[9, "a", 119.0, 57.0, 15.0, 23.0],
	[8, "r", 138.0, 57.0, 15.0, 23.0],
	[7, "i", 157.0, 57.0, 4.0, 23.0],
	[6, "o", 165.0, 57.0, 21.0, 23.0],
	[5, "m", 195.0, 57.0, 19.0, 23.0],
	[4, "a", 218.0, 57.0, 15.0, 23.0],
	[3, "k", 237.0, 57.0, 15.0, 23.0],
	[2, "e", 256.0, 57.0, 13.0, 23.0],
	[1, "r", 273.0, 57.0, 15.0, 23.0],
	[0, "world_engine", 214.0, 85.0, 74.0, 14.0],
]

var _dark: bool = false
var _scale: float = 3.0
var _fall: Array = []
var _rects: Array[TextureRect] = []


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Array in PARTS:
		var rect: TextureRect = TextureRect.new()
		rect.name = "Part%d" % int(part[0])
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_SCALE
		rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(rect)
		_rects.append(rect)
	_refresh_textures()
	_layout()


## Dark backgrounds use the white lettering, light backgrounds use the black one.
func set_dark_theme(is_dark: bool) -> void:
	if _dark == is_dark:
		return
	_dark = is_dark
	_refresh_textures()


## Pixels per legacy unit. The view resizes itself to the logo bounds.
func set_logo_scale(value: float) -> void:
	_scale = maxf(value, 0.1)
	_layout()


func get_logo_scale() -> float:
	return _scale


## Offsets are the legacy per-slot vertical displacements from the title controller.
func set_fall_offsets(offsets: Array) -> void:
	_fall = offsets
	_layout()


func is_dark() -> bool:
	return _dark


func _refresh_textures() -> void:
	var tone: String = "white" if _dark else "black"
	var christmas: bool = GM.current_day == 24.0 and GM.current_month == 12.0
	for index: int in PARTS.size():
		var glyph: String = PARTS[index][1]
		if glyph == "super" and christmas:
			glyph = "super_christmas"
		_rects[index].texture = load(TEXTURE_PATH % [glyph, tone]) as Texture2D
		_rects[index].name = "Part%d" % int(PARTS[index][0])


func _layout() -> void:
	custom_minimum_size = LOGO_SIZE * _scale
	size = LOGO_SIZE * _scale
	for index: int in PARTS.size():
		var part: Array = PARTS[index]
		var slot: int = int(part[0])
		var drop: float = 0.0
		if slot < _fall.size():
			drop = float(_fall[slot])
		var rect: TextureRect = _rects[index]
		rect.position = (Vector2(part[2], part[3]) - LOGO_ORIGIN + Vector2(0.0, drop)) * _scale
		rect.size = Vector2(part[4], part[5]) * _scale
