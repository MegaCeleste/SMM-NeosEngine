class_name AssetRegistry
extends RefCounted
## Registers imported Godot resources after GM initializes its compatibility tables.


## Frames are equal-sized and arranged horizontally. An empty bbox uses the full frame.
## The first successful registration owns the name. Invalid input returns -1.
static func register_sprite_sheet(
	id: StringName, texture_path: String, frames: int = 1, origin: Vector2 = Vector2.ZERO,
	bbox: Rect2i = Rect2i(), fps: float = 10.0, precise_mask: bool = false,
) -> int:
	return GM.register_sprite(String(id), texture_path, frames, origin, bbox, fps, precise_mask)


## Volume is linear gain. The first successful registration owns the name.
## Invalid input returns -1.
static func register_sound(id: StringName, audio_path: String, volume: float = 1.0) -> int:
	return GM.register_sound(String(id), audio_path, volume)


static func sprite_id(id: StringName) -> int:
	return int(GM.sprite_name_to_id.get(String(id), -1))


static func sound_id(id: StringName) -> int:
	return int(GM.sound_name_to_id.get(String(id), -1))
