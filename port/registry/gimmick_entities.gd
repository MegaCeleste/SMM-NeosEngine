class_name GimmickEntities
extends RefCounted

const Prop = preload("res://registry/entity_prop_def.gd")
const Def = preload("res://registry/legacy_entity_def.gd")
const DOMAIN: EntityDef.Category = EntityDef.Category.GIMMICKS
const Props = preload("res://registry/legacy_entity_props.gd")
const RIGID: GMClass.PresentationMode = GMClass.PresentationMode.RIGID_ACTOR


static func definitions() -> Array[LegacyEntityDef]:
	return [
		Def.new("grinder", "Grinder", A.obj_grinder_res, A.obj_grinder, DOMAIN, Vector2(24, 24)).bind([], RIGID),
		Def.new("spikes", "Spikes", A.obj_pinchos_res, A.obj_pinchos, DOMAIN, Vector2(0, 0)).bind([]),
		PlatformDef.new("firebar", "Firebar", A.obj_firebar_res, A.obj_firebar, DOMAIN, Vector2(8, 8)).bind(
			[fireball_count(), reverse_spin(), start_angle()]
		),
		Def.new("icicle", "Icicle", A.obj_icicle_res, A.obj_icicle, DOMAIN, Vector2(8, 0)).bind([]),
		Def.new("falling_icicle", "Falling Icicle", A.obj_icicle2_res, A.obj_icicle2, DOMAIN, Vector2(8, 0)).bind([]),
		Def.new("mini_icicle", "Mini Icicle", A.obj_mini_icicle_res, A.obj_mini_icicle, DOMAIN, Vector2(8, 0)).bind([]),
		Def.new(
			"falling_mini_icicle", "Falling Mini Icicle", A.obj_mini_icicle2_res, A.obj_mini_icicle2,
			DOMAIN, Vector2(8, 0)
		).bind(
			[]
		),
		Def.new("swinging_claw", "Swinging Claw", A.obj_claw_res, A.obj_claw, DOMAIN, Vector2(8, 34)).bind([]),
		GateDef.new("one_way_gate", "One-Way Gate", A.obj_oneway_res, A.obj_onewaygate_right, DOMAIN, Vector2(0, 0)).bind(
			[Props.direction([1, 2, 3, 4], 1, []), Props.rotation([&"rotacion", &"rot_angle"])]
		),
		Def.new("on_off_conveyor", "ON/OFF Conveyor", A.obj_cinta_on_res, A.obj_cinta_switch, DOMAIN, Vector2(0, 0)).bind(
			[belt_width(), Props.direction([1, 3], 3, [&"direct_t"]), belt_speed()]
		),
		LauncherDef.new(
			"bullet_bill_launcher", "Bullet Bill Launcher", A.obj_bullebill_base_res, A.obj_bullebill_base,
			DOMAIN, Vector2(0, 0)
		).bind(
			[launcher_height(), launcher_contents()]
		),
		LauncherDef.new(
			"red_bullet_bill_launcher", "Red Bullet Bill Launcher", A.obj_bullebill_base_red_res, A.obj_bullebill_base_red,
			DOMAIN, Vector2(0, 0)
		).bind(
			[launcher_height(), launcher_contents()]
		),
		Def.new("bumper", "Bumper", A.obj_bumper_res, A.obj_bumper, DOMAIN, Vector2(24, 24)).bind([]),
		Def.new("checkpoint", "Checkpoint", A.obj_checkpoint_res, A.obj_checkpoint, DOMAIN, Vector2(0, 0)).bind(
			[Props.rotation([&"rotacion"]), Props.direction([1, 2, 3, 4], 1, []), Props.contents()]
		),
		Def.new("arrow_sign", "Arrow Sign", A.obj_arrow_res, A.obj_arrow, DOMAIN, Vector2(0, 0)).bind(
			[Props.rotation([&"rotacion"]), sign_direction()]
		),
		Def.new("whirlwind", "Whirlwind", A.obj_torbellino_res, A.obj_torbellino, DOMAIN, Vector2(0, 0)).bind([]),
	]


static func fireball_count() -> EntityPropDef:
	return Def.field(Prop.int_prop(&"fireballs", "Fireballs", 4, 1, 18, &"width"), [&"size_x"], [&"fireballs"])


static func reverse_spin() -> EntityPropDef:
	return Def.field(
		Prop.bool_prop(&"reverse_spin", "Reverse Spin", false, &"direct_t"), [&"direct_t"], [&"direct_t"]
	)


static func start_angle() -> EntityPropDef:
	return Def.field(
		Prop.float_prop(&"start_angle", "Start Angle", 0.0, 0.0, 360.0, &"color"), [&"color"], [&"direction"]
	)


static func belt_width() -> EntityPropDef:
	return Def.field(
		Prop.int_prop(&"width", "Width", 3, 3, 10), [&"size_x", &"image_xscale"], [&"size_x", &"image_xscale"]
	)


static func belt_speed() -> EntityPropDef:
	return Def.field(Prop.bool_prop(&"fast", "Fast", false, &"color"), [&"color"], [&"velocidad"])


static func launcher_height() -> EntityPropDef:
	return Def.field(
		Prop.int_prop(&"height", "Height", 2, 2, 14), [&"size_y", &"image_yscale"], [&"size_y", &"image_yscale"]
	)


static func launcher_contents() -> EntityPropDef:
	return Def.field(
		Prop.int_prop(&"contents", "Contents", 0, -2147483648, 2147483647, &"color"), [&"color"], [&"sprout"]
	)


static func sign_direction() -> EntityPropDef:
	return Props.direction([1, 2, 3, 4, 5, 6, 7, 8], 1, [])


class PlatformDef extends LegacyEntityDef:
	func bind(
		properties: Array[EntityPropDef], mode: GMClass.PresentationMode = GMClass.PresentationMode.TICK_ONLY
	) -> LegacyEntityDef:
		legacy_kind = "platform"
		return super(properties, mode)


class LauncherDef extends PlatformDef:
	const Launcher = preload("res://objects/hazards/obj_bullebill_base.gd")

	func read_editor_props(inst: GMObject) -> Dictionary:
		var props: Dictionary = super(inst)
		props["sprite"] = GM.sprite_get_name(inst.sprite_index)
		return props

	func after_spawn(inst: GMObject, props: Dictionary) -> void:
		var launcher: Launcher = inst as Launcher
		var sprite_name: Variant = props.get("sprite")
		var sprite_id: int = GM.asset_get_index(sprite_name) if sprite_name is String else -1
		launcher.sprite = sprite_id if sprite_id >= 0 else editor_sprite


class GateDef extends LegacyEntityDef:
	const OBJECTS: Array[int] = [
		A.obj_onewaygate_right, A.obj_onewaygate_top, A.obj_onewaygate_left, A.obj_onewaygate_bottom,
	]

	func select_runtime_object(props: Dictionary) -> int:
		return OBJECTS[int(props["direction"]) - 1]
