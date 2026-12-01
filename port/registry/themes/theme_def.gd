class_name ThemeDef
extends RefCounted
## Presentation and fixed-tick environment rules for one level theme.

enum Liquid { NONE, WATER, LAVA, POISON }

var id: StringName
var aliases: Array[StringName] = []
var music: Callable
var night_music: Callable
var editor_music: Callable
var imported_music: Callable
var day_ambience: int = -1
var night_ambience: int = -1
var day_liquid: Liquid = Liquid.NONE
var night_liquid: Liquid = Liquid.NONE
var day_full_swim: bool = false
var night_full_swim: bool = false
var late_surface_entry: bool = true
var night_low_gravity: bool = false
var day_float_physics: bool = false
var night_float_physics: bool = false
var night_slippery: bool = false
var snow_landing: bool = false
var day_darkness: float = 0.0
var night_darkness: float = 0.0
var liquid_gates_clear_condition: bool = false
var background: Callable
var legacy_tileset: StringName = &"ground"
var legacy_background_animation: bool = false
var preview_icons: Vector4i = Vector4i(39, 69, 7, 94)
var imported_icons: Vector4i = Vector4i.ZERO
var day_parallax: Array[float] = []
var night_parallax: Array[float] = []
var smw_parallax: bool = true
var day_drift: Vector3 = Vector3.ZERO
var night_drift: Vector3 = Vector3.ZERO
var day_single_layer_in_play: bool = false
var night_single_layer_in_play: bool = false
var surface_sprites: Array[int] = []
var night_surface_sprites: Array[int] = []
var preserve_night_surface: bool = false
var ignore_bottom_boundary: bool = false


func _init(theme_id: StringName = &"") -> void:
	id = theme_id


func liquid_at(night: bool) -> Liquid:
	return night_liquid if night else day_liquid


func full_swim_at(night: bool) -> bool:
	return night_full_swim if night else day_full_swim


func darkness_at(night: bool) -> float:
	return night_darkness if night else day_darkness
