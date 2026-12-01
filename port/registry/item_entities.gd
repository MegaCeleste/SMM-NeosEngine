class_name ItemEntities
extends RefCounted

const Def = preload("res://registry/legacy_entity_def.gd")
const DOMAIN: EntityDef.Category = EntityDef.Category.ITEMS
const Props = preload("res://registry/legacy_entity_props.gd")
const RIGID: GMClass.PresentationMode = GMClass.PresentationMode.RIGID_ACTOR


static func definitions() -> Array[LegacyEntityDef]:
	return [
		Def.new("coin", "Coin", A.obj_coin_res, A.obj_coin, DOMAIN, Vector2(0, 0)).bind(
			[Props.wings(), Props.parachute()], RIGID
		),
		Def.new("pink_coin", "Pink Coin", A.obj_pink_coin_res, A.obj_pink_coin, DOMAIN, Vector2(0, 0)).bind([]),
		Def.new("ten_coin", "10-Coin", A.obj_coin10_res, A.obj_coin10, DOMAIN, Vector2(0, 0)).bind([]),
		Def.new("thirty_coin", "30-Coin", A.obj_coin30_res, A.obj_coin30, DOMAIN, Vector2(0, 0)).bind([]),
		Def.new("fifty_coin", "50-Coin", A.obj_coin50_res, A.obj_coin50, DOMAIN, Vector2(0, 0)).bind([]),
		Def.new("one_up", "1-Up Mushroom", A.obj_1up_res, A.obj_1up, DOMAIN, Vector2(0, 0)).bind(
			[Props.wings(), Props.parachute()], RIGID
		),
		Def.new("super_mushroom", "Super Mushroom", A.obj_mushroom_res, A.obj_mushroom, DOMAIN, Vector2(0, 0)).bind(
			[Props.wings(), Props.parachute()], RIGID
		),
		Def.new("fire_flower", "Fire Flower", A.obj_fireflower_res, A.obj_fireflower, DOMAIN, Vector2(0, 0)).bind(
			[Props.wings(), Props.parachute(), Props.progressive()], RIGID
		),
		Def.new("super_star", "Super Star", A.obj_star_res, A.obj_star, DOMAIN, Vector2(0, 0)).bind(
			[Props.wings(), Props.parachute()], RIGID
		),
		Def.new("spring", "Spring", A.obj_spring_res, A.obj_spring, DOMAIN, Vector2(0, 0)).bind([]),
		Def.new("p_switch", "P-Switch", A.obj_pswitch_res, A.obj_pswitch, DOMAIN, Vector2(0, 0)).bind(
			[Props.wings(), Props.ceiling()]
		),
		Def.new("pow_block", "POW Block", A.obj_pow_res, A.obj_block_pow_hold, DOMAIN, Vector2(0, 0)).bind([]),
		Def.new("key", "Key", A.obj_key_res, A.obj_key, DOMAIN, Vector2(0, 0)).bind([]),
		Def.new("buzzy_shellmet", "Buzzy Shellmet", A.obj_buzzy_shell_res, A.obj_shell_empty, DOMAIN, Vector2(8, 0)).bind([]),
		Def.new("spiny_shellmet", "Spiny Shellmet", A.obj_spiny_shell_res, A.obj_spiny_empty, DOMAIN, Vector2(8, 0)).bind([]),
	]
