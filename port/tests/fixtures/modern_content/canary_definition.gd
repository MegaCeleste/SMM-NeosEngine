extends EntityDef
## Registers the fixture's assets before the editor and runtime can use it.

const ID: StringName = &"test:canary"
const SPRITE_ID: StringName = &"test:canary_walk"
const Actor = preload("canary_enemy.gd")


static func register_fixture() -> Error:
	var sprite: int = AssetRegistry.register_sprite_sheet(
		SPRITE_ID, "res://tests/fixtures/modern_content/canary.png", 2, Vector2.ZERO, Rect2i(), 8.0, true
	)
	var sound: int = AssetRegistry.register_sound(
		Actor.SOUND_ID, "res://tests/fixtures/modern_content/canary.wav", 0.5
	)
	if sprite < 0 or sound < 0:
		return ERR_CANT_OPEN
	var definition: EntityDef = new()
	definition.editor_sprite = sprite
	return EntityRegistry.register(definition)


func _init() -> void:
	id = ID
	display_name = "Canary"
	category = Category.ENEMIES
	runtime_script = Actor
	runtime_parent_id = A.obj_enemyparent
	editable_props = [EntityPropDef.float_prop(&"walk_speed", "Walk speed", 0.35, 0.0, 0.5)]
	presentation_mode = GMClass.PresentationMode.INTERPOLATED_ACTOR
	casts_shadow = false


func apply_runtime_props(inst: GMObject, props: Dictionary) -> void:
	var actor: Actor = inst as Actor
	actor.walk_speed = float(props["walk_speed"])
