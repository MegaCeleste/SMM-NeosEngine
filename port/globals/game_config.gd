class_name GameConfig
extends RefCounted
## Persistent preferences and profile settings.

signal language_changed

var key_down: float = 0.0
var key_up: float = 0.0
var master_volume: float = 0.0
var touch_controls: float = 0.0
var controller: float = 0.0
var key_right: float = 0.0
var star_effect: float = 0.0
var hd: float = 0.0
var language: float = 0.0:
	set(value):
		if language != value:
			language = value
			language_changed.emit()
var key_left: float = 0.0
var character: float = 0.0
var key_run: float = 0.0
var my2: float = 0.0
var my3: float = 0.0
var my4: float = 0.0
var my5: float = 0.0
var my6: float = 0.0
var my7: float = 0.0
var name_user: String = ""
var name_users: String = ""
var key_pause: float = 0.0
var key_jump: float = 0.0
var key_spin_jump: float = 0.0
var shadows: float = 0.0
var show_fps: float = 0.0
var touch_layout: float = 0.0
var subpixels: bool = false
var vsync: float = 0.0
var window_scale: float = 0.0
var fullscreen: float = 0.0
var display_filter: float = 1.0
var profile_author: String = "":
	set(value):
		profile_author = value
		is_guest = false
var is_guest: bool = true


func legacy_profile_author() -> Variant:
	return 0.0 if is_guest else profile_author


func set_legacy_profile_author(value: Variant) -> void:
	var has_author: bool = value is String or value is StringName
	profile_author = str(value) if has_author else ""
	is_guest = not has_author
