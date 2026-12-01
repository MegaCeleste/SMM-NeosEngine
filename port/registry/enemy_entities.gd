class_name EnemyEntities
extends RefCounted

const Def = preload("res://registry/legacy_entity_def.gd")
const Prop = preload("res://registry/entity_prop_def.gd")
const DOMAIN: EntityDef.Category = EntityDef.Category.ENEMIES
const Props = preload("res://registry/legacy_entity_props.gd")
const RIGID: GMClass.PresentationMode = GMClass.PresentationMode.RIGID_ACTOR


static func definitions() -> Array[LegacyEntityDef]:
	return [
		Def.new("galoomba", "Galoomba", A.obj_goomba_res, A.obj_galoomba, DOMAIN, Vector2(8, 0)).bind(
			[Props.wings(), Props.parachute(), Props.carried_key()], RIGID
		),
		Def.new("goombrat", "Goombrat", A.obj_goombrat_res, A.obj_galoomba2, DOMAIN, Vector2(8, 0)).bind(
			[Props.wings(), Props.parachute(), Props.carried_key()], RIGID
		),
		Def.new("koopa_red", "Red Koopa", A.obj_koopa_red_res, A.obj_koopa_red, DOMAIN, Vector2(8, 0)).bind(
			[Props.wings(), Props.parachute(), Props.carried_key()], RIGID
		),
		Def.new("big_koopa_red", "Big Red Koopa", A.obj_koopa_red_b_res, A.obj_koopa_red_b, DOMAIN, Vector2(16, 16)).bind(
			[Props.wings(), Props.parachute(), Props.carried_key()], RIGID
		),
		Def.new("buzzy_beetle", "Buzzy Beetle", A.obj_buzzybeetle_res, A.obj_buzzybeetle, DOMAIN, Vector2(8, 0)).bind(
			[Props.wings(), Props.parachute(), Props.ceiling()], RIGID
		),
		BigBuzzyDef.new(
			"big_buzzy_beetle", "Big Buzzy Beetle", A.obj_buzzybeetle_b_res, A.obj_buzzybeetle_b,
			DOMAIN, Vector2(16, 16)
		).bind(
			[Props.wings(), Props.parachute(), Props.ceiling()], RIGID
		),
		SpinyDef.new("spiny", "Spiny", A.obj_spiny_res, A.obj_spiny, DOMAIN, Vector2(8, 0)).bind(
			[Props.wings(), Props.ceiling()], RIGID
		),
		Def.new("bob_omb", "Bob-omb", A.obj_bobomb_res, A.obj_bobomb, DOMAIN, Vector2(8, 0)).bind(
			[Props.wings(), Props.parachute()], RIGID
		),
		Def.new("lit_bob_omb", "Lit Bob-omb", A.obj_bobomb_ready_res, A.obj_bobomb_ready, DOMAIN, Vector2(8, 0)).bind(
			[Props.wings(), Props.parachute()], RIGID
		),
		Def.new("dry_bones", "Dry Bones", A.obj_drybones_res, A.obj_drybones, DOMAIN, Vector2(8, 0)).bind(
			[Props.wings(), Props.parachute()], RIGID
		),
		BooDef.new("boo", "Boo", A.obj_boo_res, A.obj_boo, DOMAIN, Vector2(8, 8)).bind([Props.wings(), boo_form()], RIGID),
		Def.new("cheep_cheep", "Cheep Cheep", A.obj_cheepcheep_res, A.obj_cheepcheep, DOMAIN, Vector2(8, 0)).bind(
			[Props.wings(), Props.parachute(), water_mode()], RIGID
		),
		Def.new(
			"green_cheep_cheep", "Green Cheep Cheep", A.obj_cheepcheep2_res, A.obj_cheepcheep2,
			DOMAIN, Vector2(8, 0)
		).bind(
			[Props.wings(), Props.parachute(), water_mode()], RIGID
		),
		Def.new("piranha_plant", "Jumping Piranha Plant", A.obj_pplant_res, A.obj_jumppiranha, DOMAIN, Vector2(8, 0)).bind(
			[Props.wings(), Props.parachute(), plant_orientation(true)], RIGID
		),
		Def.new(
			"big_piranha_plant", "Big Piranha Plant", A.obj_big_pplant_res, A.obj_big_pplant,
			DOMAIN, Vector2(27, 24)
		).bind(
			[Props.wings(), Props.parachute(), plant_orientation(false)], RIGID
		),
		Def.new("thwomp", "Thwomp", A.obj_thwomp_res, A.obj_thwomp, DOMAIN, Vector2(16, 16)).bind(
			[Props.wings(), Props.parachute(), Props.direction([1, 2, 3], 1, [&"direct_t"])], RIGID
		),
		Def.new("hammer_bro", "Hammer Bro", A.obj_hammerbro_res, A.obj_hammerbro, DOMAIN, Vector2(8, 0)).bind(
			[Props.wings()], RIGID
		),
		Def.new("magikoopa", "Magikoopa", A.obj_magikoopa_res, A.obj_magikoopa, DOMAIN, Vector2(8, 0)).bind([], RIGID),
		Def.new("lakitu", "Lakitu", A.obj_lakitu_res, A.obj_lakitu, DOMAIN, Vector2(8, 16)).bind(
			[Props.wings(), Props.parachute(), Props.contents()], RIGID
		),
		Def.new("banzai_bill", "Banzai Bill", A.obj_billbanzai_res, A.obj_banzaibill, DOMAIN, Vector2(0, 0)).bind(
			[Props.rotation([&"rotacion"]), Props.direction([1, 2, 3, 4], 1, [&"direct_t"]), facing()], RIGID
		),
		Def.new("blooper", "Blooper", A.obj_blooper_res, A.obj_blooper, DOMAIN, Vector2(8, 0)).bind([], RIGID),
	]


static func boo_form() -> EntityPropDef:
	return Def.field(Prop.enum_prop(&"form", "Form", [0, 1, 2], 0, &"inup"), [&"inup"], [&"inup"], true)


static func water_mode() -> EntityPropDef:
	return Def.field(
		Prop.bool_prop(&"water_mode", "Water Mode", false, &"modo_water"), [&"modo_water"], [&"modo_water"], true
	)


static func plant_orientation(editor_derived: bool) -> EntityPropDef:
	return Def.field(
		Prop.enum_prop(&"orientation", "Orientation", [0, 1, 2, 3], 0, &"inup"), [&"inup"], [&"inup"], editor_derived
	)


static func facing() -> EntityPropDef:
	return Def.field(Prop.enum_prop(&"facing", "Facing", [-1, 1], 1, &"s_scaley"), [&"s_scaley"], [&"direct"])


class BigBuzzyDef extends LegacyEntityDef:
	func maps_runtime_property(_inst: GMObject, property: EntityPropDef, props: Dictionary) -> bool:
		return property.name != &"parachute" or not bool(props["ceiling"])


class SpinyDef extends LegacyEntityDef:
	func after_spawn(inst: GMObject, props: Dictionary) -> void:
		if not bool(props["wings"]):
			return
		if G.apariencia == Scr.NSMBU:
			inst.image_index = 1.0
		else:
			inst.sprite_index = A.spr_spiny_wings
			inst.image_index = G.apariencia
		inst.image_speed = 0.0


class BooDef extends LegacyEntityDef:
	func maps_runtime_property(_inst: GMObject, property: EntityPropDef, props: Dictionary) -> bool:
		return (property.name == &"wings") == (int(props["form"]) == 0)

	func after_spawn(inst: GMObject, props: Dictionary) -> void:
		if int(props["form"]) == 0:
			return
		if G.apariencia == Scr.NSMBU:
			inst.sprite_index = A.spr_NSMBU_boo_stretch
		else:
			inst.sprite_index = A.spr_boo_stretch
			inst.image_index = G.apariencia
