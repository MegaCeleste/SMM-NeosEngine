class_name ModernActor
extends GMObject
## Deterministic lifecycle and native assets for actors without a legacy parent.

enum GameStyle { SMB, SMB3, SMW, NSMBU, SMB2 }

var velocity: Vector2:
	get:
		return Vector2(hspeed, vspeed)
	set(value):
		hspeed = value.x
		vspeed = value.y

var facing: int:
	get:
		return -1 if image_xscale < 0.0 else 1
	set(value):
		image_xscale = absf(image_xscale) * (-1.0 if value < 0 else 1.0)


func game_style() -> GameStyle:
	return int(G.level.game_style) as GameStyle


func is_night_mode() -> bool:
	return ThemeRegistry.is_night()


func current_theme() -> ThemeDef:
	return ThemeRegistry.current()


func play_sound(id: StringName, loop: bool = false) -> int:
	var sound: int = AssetRegistry.sound_id(id)
	return GM.audio_play_sound(sound, 0.0, loop) if sound >= 0 else -1


## An empty collision ID uses the sprite's own mask. An unknown ID leaves both unchanged.
func set_modern_sprite(id: StringName, collision_id: StringName = &"") -> bool:
	var sprite: int = AssetRegistry.sprite_id(id)
	var mask: int = AssetRegistry.sprite_id(collision_id) if not collision_id.is_empty() else -1
	if sprite < 0 or (not collision_id.is_empty() and mask < 0):
		return false
	sprite_index = sprite
	mask_index = mask
	image_index = 0.0
	image_speed = 1.0
	return true


## Replace the pending timer, in logic ticks. A nonpositive delay cancels it.
func schedule_timer(ticks: int) -> void:
	alarm[0] = float(ticks) if ticks > 0 else -1.0


func _create() -> void:
	_on_spawn()


func _step() -> void:
	_on_tick()


func _gm_draw() -> void:
	_on_draw()


func _destroy() -> void:
	_on_destroy()


func _alarm_0() -> void:
	_on_timer()


func _on_spawn() -> void:
	pass


func _on_tick() -> void:
	pass


func _on_draw() -> void:
	draw_self()


func _on_destroy() -> void:
	pass


func _on_timer() -> void:
	pass
