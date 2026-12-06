extends Node

const SPRITE_ID: StringName = &"test:native_sprite"
const SOUND_ID: StringName = &"test:native_sound"
const FIXTURES: String = "res://tests/fixtures/native_assets/"
const SHEET: String = FIXTURES + "strip.png"
const SOUND: String = FIXTURES + "tone.wav"

var _failures: int = 0


func _ready() -> void:
	GM.auto_tick = false
	var sprite: int = _test_sprite()
	var sound: int = _test_audio()
	_test_reset(sprite, sound)
	print("Native asset tests: %d failed" % _failures)
	await GM._quit_for_test(1 if _failures else 0)


func _test_sprite() -> int:
	_check(AssetRegistry.sprite_id(SPRITE_ID) == -1, "Unknown sprite IDs return -1.")
	_check(AssetRegistry.register_sprite_sheet(SPRITE_ID, SHEET, 5) == -1, "Reject uneven frames.")
	_check(
		AssetRegistry.register_sprite_sheet(SPRITE_ID, SHEET, 2, Vector2.ZERO, Rect2i(11, 0, 2, 1)) == -1,
		"Reject bounds that extend beyond a frame."
	)
	_check(AssetRegistry.sprite_id(SPRITE_ID) == -1, "Failed registrations leave the name available.")
	var id: int = AssetRegistry.register_sprite_sheet(SPRITE_ID, SHEET, 2, Vector2(2, 1), Rect2i(1, 1, 10, 2), 12, true)
	_check(GM.sprite_exists(id), "Imported PNG sheet registers.")
	if not GM.sprite_exists(id):
		return id
	var sprite: GMSprite = GM.sprites[id]
	_check(AssetRegistry.sprite_id(SPRITE_ID) == id, "Sprite name resolves through the asset registry.")
	_check(GM.asset_get_index(String(SPRITE_ID)) == id, "Sprite name resolves through GM.")
	_check(AssetRegistry.register_sprite_sheet(SPRITE_ID, "") == id, "Duplicate sprite registration reuses the ID.")
	_check(
		GM.sprite_get_width(id) == 12 and GM.sprite_get_height(id) == 4 and GM.sprite_get_number(id) == 2,
		"Sprite metrics describe each frame."
	)
	_check(sprite.texture().resource_path == SHEET, "Sprite retains the imported texture.")
	_check(sprite.xo == 2.0 and sprite.yo == 1.0, "Sprite origin is stored in pixels.")
	_check(sprite.bl == 1 and sprite.bt == 1 and sprite.br == 10 and sprite.bb == 2, "Bounds are inclusive.")
	_check(is_equal_approx(sprite.tick_speed, 0.2), "Animation advances at the specified FPS.")
	_check(sprite.masks.size() == 2 and sprite.mask_stride == 2, "Each frame has a padded bit mask.")
	var actor_id: int = GM.register_object(
		"test:native_asset_actor", preload("res://tests/test_registry_actor.gd"), -1, id
	)
	var actor: GMObject = GM.instance_create(100, 100, actor_id)
	_check(actor.collision_point(99, 100, actor_id, true, false) == actor, "Frame zero hits an opaque pixel.")
	_check(actor.collision_point(107, 101, actor_id, true, false) == null, "Frame zero misses a transparent pixel.")
	actor.image_index = 1.0
	_check(actor.collision_point(99, 100, actor_id, true, false) == null, "Frame one has a different mask.")
	_check(
		actor.collision_point(107, 101, actor_id, true, false) == actor,
		"Frame one hits a translucent pixel in the second mask byte."
	)
	actor.image_index = 0.0
	_check(
		actor.collision_point(98, 100, actor_id, true, false) == null,
		"Opaque pixels outside the bounds do not collide."
	)
	var masks: Array[PackedByteArray] = GMSprite.build_precise_masks(
		sprite.texture().get_image(), 2, 12, 4, 1, 1, 10, 2, 128
	)
	_check(masks.size() == 2 and masks[1][3] == 0, "Alpha at the tolerance is excluded.")
	return id


func _test_audio() -> int:
	_check(AssetRegistry.sound_id(SOUND_ID) == -1, "Unknown sound IDs return -1.")
	_check(AssetRegistry.register_sound(SOUND_ID, SHEET) == -1, "Reject non-audio resources.")
	var id: int = AssetRegistry.register_sound(SOUND_ID, SOUND, 0.5)
	_check(id >= 0 and AssetRegistry.sound_id(SOUND_ID) == id, "Imported WAV registers and resolves.")
	_check(GM.asset_get_index(String(SOUND_ID)) == id, "Sound name resolves through GM.")
	_check(AssetRegistry.register_sound(SOUND_ID, "") == id, "Duplicate sound registration reuses the ID.")
	_play_and_check(id, false)
	for extension: String in ["ogg", "mp3"]:
		var path: String = (FIXTURES + "tone." + extension).trim_prefix("res://")
		var other_id: int = AssetRegistry.register_sound(StringName("test:native_" + extension), path)
		_check(other_id >= 0, "Imported %s registers from a project-relative path." % extension)
		_play_and_check(other_id, true)
	return id


func _play_and_check(id: int, loop: bool) -> void:
	var handle: int = GM.audio_play_sound(id, 0.0, loop)
	_check(handle >= GM.FIRST_HANDLE and GM.audio_is_playing(handle), "Registered sound plays.")
	GM.audio_stop_sound(handle)
	_check(not GM.audio_is_playing(handle), "Registered sound can be stopped.")


func _test_reset(sprite: int, sound: int) -> void:
	var image: Image = Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	var capture: int = GM.renderer.dynamic_sprites.add_dynamic_sprite(image, 0.0, 0.0)
	var single: int = AssetRegistry.register_sprite_sheet(&"test:native_single", FIXTURES + "strip.png")
	_check(GM.sprite_exists(capture), "Screenshot sprite exists before reset.")
	GM._reset_for_test()
	_check(not GM.sprite_exists(capture), "Reset discards screenshot sprites.")
	_check(GM.sprite_exists(sprite) and GM.sprite_exists(single), "Reset retains sprites on both sides of a capture ID.")
	_check(
		GM.sprite_get_number(single) == 1 and GM.sprite_get_bbox_right(single) == 23,
		"The default single frame uses the entire sheet."
	)
	_check(AssetRegistry.register_sprite_sheet(SPRITE_ID, SHEET) == sprite, "Sprite registration remains idempotent.")
	_check(AssetRegistry.register_sound(SOUND_ID, SOUND) == sound, "Sound registration remains idempotent.")
	_play_and_check(sound, true)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: " + message)
