extends ModernEnemy
## Example of an enemy with a native sprite, configurable motion, and a custom defeat.

const SOUND_ID: StringName = &"test:canary_chirp"
const PLAYTEST_ANIMATION_RATE: float = 0.85

var walk_speed: float = 0.35:
	set(value):
		walk_speed = value
		velocity = Vector2(float(facing) * value, velocity.y)
var activation_count: int = 0
var stomped_by: PlayerBase = null
var defeat_sound: int = -1


func _on_spawn() -> void:
	turns_at_ledges = true


func _on_playtest_activate() -> void:
	activation_count += 1
	image_speed = PLAYTEST_ANIMATION_RATE


func _on_stomped(player: PlayerBase) -> void:
	stomped_by = player
	super._on_stomped(player)


func _on_defeated(_source: GMObject) -> void:
	defeat_sound = GM.audio_play_sound(AssetRegistry.sound_id(SOUND_ID), 0.0, false)
	instance_destroy()
