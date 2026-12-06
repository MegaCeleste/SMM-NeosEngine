class_name LegacyPlacementEntities
extends RefCounted
## Gives the remaining legacy editor objects stable schema IDs and typed inspector fields.
## The original ordered conversion owns actors with scripted, linked, or multi-object placement.

const Prop = preload("res://registry/entity_prop_def.gd")
const Props = preload("res://registry/legacy_entity_props.gd")
const CATEGORY = EntityDef.Category


static func definitions() -> Array[LegacyEntityDef]:
	return [
		_placement(A.obj_angrysun_res, "angry_sun", "Angry Sun", CATEGORY.ENEMIES),
		_placement(A.obj_rocangrejo_res, "sidestepper", "Sidestepper", CATEGORY.ENEMIES),
		_placement(A.obj_mechakoopa_res, "mechakoopa", "Mechakoopa", CATEGORY.ENEMIES),
		_placement(A.obj_bonybeetle_res, "bony_beetle", "Bony Beetle", CATEGORY.ENEMIES),
		_placement(A.obj_bonybeetle_b_res, "big_bony_beetle", "Big Bony Beetle", CATEGORY.ENEMIES),
		_placement(A.obj_ninji_res, "ninji", "Ninji", CATEGORY.ENEMIES),
		_placement(A.obj_cooligan_res, "cooligan", "Cooligan", CATEGORY.ENEMIES),
		_placement(A.obj_foo_res, "foo", "Foo", CATEGORY.ENEMIES),
		_placement(A.obj_goomba_b_res, "big_goomba", "Big Goomba", CATEGORY.ENEMIES, enemy_props()),
		_placement(A.obj_goombrat_b_res, "big_goombrat", "Big Goombrat", CATEGORY.ENEMIES, enemy_props()),
		_placement(A.obj_waddlewing_res, "waddlewing", "Waddlewing", CATEGORY.ENEMIES, enemy_props()),
		_placement(A.obj_koopa_b_res, "big_koopa", "Big Koopa Troopa", CATEGORY.ENEMIES, enemy_props()),
		_placement(A.obj_floruga_res, "wiggler", "Wiggler", CATEGORY.ENEMIES),
		_placement(A.obj_floruga_angry_res, "angry_wiggler", "Angry Wiggler", CATEGORY.ENEMIES),
		_placement(A.obj_icebro_res, "ice_bro", "Ice Bro", CATEGORY.ENEMIES, [Props.wings()]),
		_placement(A.obj_boomerangbro_res, "boomerang_bro", "Boomerang Bro", CATEGORY.ENEMIES, [Props.wings()]),
		_placement(A.obj_firebro_res, "fire_bro", "Fire Bro", CATEGORY.ENEMIES, [Props.wings()]),
		_placement(A.obj_sledgebro_res, "sledge_bro", "Sledge Bro", CATEGORY.ENEMIES, winged_props()),
		_placement(A.obj_charginchuck_res, "chargin_chuck", "Chargin' Chuck", CATEGORY.ENEMIES, winged_props()),
		_placement(A.obj_monty_res, "monty_mole", "Monty Mole", CATEGORY.ENEMIES, winged_props()),
		_placement(A.obj_rocky_res, "rocky_wrench", "Rocky Wrench", CATEGORY.ENEMIES),
		_placement(A.obj_chomp_res, "chain_chomp", "Chain Chomp", CATEGORY.ENEMIES),
		_placement(A.obj_chomp_b_res, "big_chain_chomp", "Big Chain Chomp", CATEGORY.ENEMIES),
		_placement(
			A.obj_big_pplant_b_res, "giant_piranha_plant", "Giant Piranha Plant", CATEGORY.ENEMIES,
			[Props.wings(), Props.parachute(), Props.ceiling()]
		),
		_placement(A.obj_plant_fire_res, "fire_piranha_plant", "Fire Piranha Plant", CATEGORY.ENEMIES, winged_props()),
		_placement(A.obj_spike_res, "spike", "Spike", CATEGORY.ENEMIES, winged_props()),
		_placement(A.obj_muncher_res, "muncher", "Muncher", CATEGORY.ENEMIES),
		_placement(A.obj_muncher_b_res, "big_muncher", "Big Muncher", CATEGORY.ENEMIES),
		_placement(
			A.obj_thwomp_b_res, "big_thwomp", "Big Thwomp", CATEGORY.ENEMIES,
			[Props.wings(), Props.parachute(), facing([1, 2, 3], 1), rotation()]
		),
		_placement(A.obj_podoboo_res, "lava_bubble", "Lava Bubble", CATEGORY.ENEMIES),
		_placement(A.obj_podoboo_b_res, "big_lava_bubble", "Big Lava Bubble", CATEGORY.ENEMIES),
		_placement(
			A.obj_billbanzai_red_res, "red_banzai_bill", "Red Banzai Bill", CATEGORY.ENEMIES,
			[facing([1, 2, 3, 4], 1), rotation(), vertical_scale()]
		),
		_placement(A.obj_fishbone_res, "fish_bone", "Fish Bone", CATEGORY.ENEMIES),
		_placement(A.obj_boomboom_res, "boom_boom", "Boom Boom", CATEGORY.BOSSES, [Props.carried_key()]),
		_placement(A.obj_boomboom_b_res, "big_boom_boom", "Big Boom Boom", CATEGORY.BOSSES, [Props.carried_key()]),
		_placement(A.obj_bowser_res, "bowser", "Bowser", CATEGORY.BOSSES, [Props.carried_key()]),
		_placement(A.obj_bowserjr_res, "bowser_jr", "Bowser Jr.", CATEGORY.BOSSES, enemy_props()),
		_placement(A.obj_ludwig_res, "ludwig", "Ludwig", CATEGORY.BOSSES),
		_placement(A.obj_shell_drybones_res, "dry_bones_shell", "Dry Bones Shell", CATEGORY.ITEMS),
		_placement(A.obj_icecoin_res, "frozen_coin", "Frozen Coin", CATEGORY.ITEMS, [Props.wings()]),
		_placement(A.obj_egg_res, "yoshi_egg", "Yoshi Egg", CATEGORY.ITEMS, winged_props()),
		_placement(A.obj_egg_red_res, "red_yoshi_egg", "Red Yoshi Egg", CATEGORY.ITEMS, winged_props()),
		_placement(A.obj_SMB2_mushroom_res, "smb2_mushroom", "SMB2 Mushroom", CATEGORY.ITEMS, winged_props()),
		_placement(A.obj_link_res, "master_sword", "Master Sword", CATEGORY.ITEMS, winged_props()),
		_placement(A.obj_hen_mushroom_res, "style_power_up", "Style Power-Up", CATEGORY.ITEMS, powerup_props()),
		_placement(A.obj_superflower_res, "style_flower", "Style Flower", CATEGORY.ITEMS, powerup_props()),
		_placement(A.obj_frogsuit_res, "style_suit", "Style Suit", CATEGORY.ITEMS, powerup_props()),
		_placement(A.obj_cap_res, "style_flight_power_up", "Style Flight Power-Up", CATEGORY.ITEMS, powerup_props()),
		_placement(A.obj_rock_res, "hard_block", "Hard Block", CATEGORY.BLOCKS, [Props.wings()]),
		_placement(A.obj_ice_res, "ice_block", "Ice Block", CATEGORY.BLOCKS),
		_placement(A.obj_pblock_res, "inverse_p_block", "Inverse P-Block", CATEGORY.BLOCKS),
		_placement(A.obj_donut_res, "donut_block", "Donut Block", CATEGORY.BLOCKS, [Props.wings()]),
		_placement(A.obj_nube_res, "cloud_block", "Cloud Block", CATEGORY.BLOCKS),
		_placement(A.obj_noteblock_s_res, "solid_note_block", "Solid Note Block", CATEGORY.BLOCKS),
		_placement(A.obj_block_gold_res, "gold_block", "Gold Block", CATEGORY.BLOCKS),
		_placement(A.obj_skewer_res, "skewer", "Skewer", CATEGORY.GIMMICKS, [facing([1, 2, 3, 4], 1), rotation()]),
		_placement(A.obj_rails_res, "track", "Track", CATEGORY.GIMMICKS, [Props.contents()]),
		_placement(A.obj_pipebase_res, "pipe_base", "Pipe Base", CATEGORY.GIMMICKS),
		_placement(
			A.obj_soplete_res, "burner", "Burner", CATEGORY.GIMMICKS,
			[facing([0, 1, 2, 3], 0), rotation(), inverted_burner()]
		),
		_placement(A.obj_bouncycloud_res, "bouncy_cloud", "Bouncy Cloud", CATEGORY.GIMMICKS),
		_placement(A.obj_lava_lift_res, "lava_lift", "Lava Lift", CATEGORY.GIMMICKS),
		_placement(A.obj_fast_lava_lift_res, "fast_lava_lift", "Fast Lava Lift", CATEGORY.GIMMICKS),
		_placement(A.obj_spike_ball_res, "spike_ball", "Spike Ball", CATEGORY.GIMMICKS, [Props.parachute()]),
		_placement(A.obj_spike_ball_b_res, "big_spike_ball", "Big Spike Ball", CATEGORY.GIMMICKS, [Props.parachute()]),
		_placement(A.obj_grrrol_res, "grrrol", "Grrrol", CATEGORY.GIMMICKS, rolling_props()),
		_placement(A.obj_grrrol_new_res, "small_grrrol", "Small Grrrol", CATEGORY.GIMMICKS, rolling_props()),
		_placement(A.obj_grrrol_b_res, "big_grrrol", "Big Grrrol", CATEGORY.GIMMICKS, rolling_props()),
		_placement(A.obj_clown_res, "junior_clown_car", "Junior Clown Car", CATEGORY.GIMMICKS),
		_placement(A.obj_clown_fire_res, "fire_junior_clown_car", "Fire Junior Clown Car", CATEGORY.GIMMICKS),
		_placement(A.obj_spring_land_res, "sideways_spring", "Sideways Spring", CATEGORY.GIMMICKS),
		_placement(A.obj_ubsi_snd_res, "oops_sound", "Oops Sound", CATEGORY.AUDIO),
		_placement(A.obj_ahh_snd_res, "scream_sound", "Scream Sound", CATEGORY.AUDIO),
		_placement(A.obj_risas_snd_res, "laughter_sound", "Laughter Sound", CATEGORY.AUDIO),
		_placement(A.obj_bebe_snd_res, "baby_sound", "Baby Sound", CATEGORY.AUDIO),
		_placement(A.obj_serpentina_snd_res, "party_popper_sound", "Party Popper Sound", CATEGORY.AUDIO),
		_placement(A.obj_aplausos_snd_res, "applause_sound", "Applause Sound", CATEGORY.AUDIO),
		_placement(A.obj_auh_snd_res, "pain_sound", "Pain Sound", CATEGORY.AUDIO),
		_placement(A.obj_uhh_snd_res, "surprise_sound", "Surprise Sound", CATEGORY.AUDIO),
		_placement(A.obj_bocina_snd_res, "horn_sound", "Horn Sound", CATEGORY.AUDIO),
		_placement(A.obj_cerdito_snd_res, "pig_sound", "Pig Sound", CATEGORY.AUDIO),
		_placement(A.obj_bombilla_snd_res, "light_bulb_sound", "Light Bulb Sound", CATEGORY.AUDIO),
		_placement(A.obj_error_snd_res, "error_sound", "Error Sound", CATEGORY.AUDIO),
		_placement(A.obj_nota_musical_snd_res, "musical_note_sound", "Musical Note Sound", CATEGORY.AUDIO),
		_placement(A.obj_remolino_snd_res, "swirl_sound", "Swirl Sound", CATEGORY.AUDIO),
		_placement(A.obj_fuegos_snd_res, "fireworks_sound", "Fireworks Sound", CATEGORY.AUDIO),
		_placement(A.obj_destello_snd_res, "flash_sound", "Flash Sound", CATEGORY.AUDIO),
		_placement(A.obj_golpe_gato_snd_res, "cat_sound", "Cat Sound", CATEGORY.AUDIO),
		_placement(A.obj_chisporreteo_snd_res, "crackle_sound", "Crackle Sound", CATEGORY.AUDIO),
		_placement(A.obj_n64_snd_res, "n64_music", "Nintendo 64 Music", CATEGORY.AUDIO),
		_placement(A.obj_bonus_snd_res, "bonus_music", "Bonus Music", CATEGORY.AUDIO),
		_placement(A.obj_boss_snd_res, "boss_music", "Boss Music", CATEGORY.AUDIO),
		_placement(
			A.obj_semisolid_platform1, "semisolid_platform", "Semisolid Platform", CATEGORY.TERRAIN,
			[width(3, 21), height(3, 3, 27, false), palette()], "platform"
		),
		_placement(
			A.obj_mushroom_platform_res, "mushroom_platform", "Mushroom Platform", CATEGORY.TERRAIN,
			[width(3, 21), height(3, 3, 27), palette()], "platform"
		),
		_placement(A.obj_puente_res, "bridge", "Bridge", CATEGORY.TERRAIN, [width(3, 21)], "platform"),
		_placement(A.obj_vine_res, "vine", "Vine", CATEGORY.TERRAIN, [height(3, 3, 21)], "platform"),
		_placement(
			A.obj_platform_res, "lift", "Lift", CATEGORY.GIMMICKS,
			[width(4, 21), Props.wings(), facing([0, 1, 2, 3], 0)], "platform"
		),
		_placement(
			A.obj_platform_blue_res, "falling_lift", "Falling Lift", CATEGORY.GIMMICKS,
			[width(4, 21)], "platform"
		),
		_placement(
			A.obj_pokey_res, "pokey", "Pokey", CATEGORY.ENEMIES, [height(4, 2, 8)], "platform"
		),
		_placement(A.obj_tuberia_res, "pipe", "Pipe", CATEGORY.GIMMICKS, [palette()], "pipe"),
		_placement(A.obj_cannon_res, "cannon", "Cannon", CATEGORY.GIMMICKS, cannon_props(), "cannon"),
		_placement(A.obj_cannon_red_res, "red_cannon", "Red Cannon", CATEGORY.GIMMICKS, cannon_props(), "cannon"),
		_placement(A.obj_door_res, "door", "Door", CATEGORY.GIMMICKS, [], "door"),
		_placement(A.obj_door_switch_res, "p_door", "P Door", CATEGORY.GIMMICKS, [], "door"),
		_placement(A.obj_door_lock_res, "key_door", "Key Door", CATEGORY.GIMMICKS, [], "door"),
	]


static func _placement(
	editor_id: int, key: String, title: String, category: EntityDef.Category,
	properties: Array[EntityPropDef] = [], kind: String = "entity"
) -> LegacyEntityDef:
	var definition: PlacementDef = PlacementDef.new(key, title, editor_id, -1, category, Vector2.ZERO)
	definition.legacy_kind = kind
	definition.inspect_on_release = true
	var bindings: Array[EntityPropDef] = properties.duplicate()
	if kind == "entity":
		_add_standard_fields(bindings)
	return definition.bind(bindings)


static func _add_standard_fields(bindings: Array[EntityPropDef]) -> void:
	var fallback: Array[EntityPropDef] = [
		Props.contents(), Props.progressive(), Props.wings(), rotation(), Props.parachute(), Props.carried_key(),
		_float_field(&"direction", "Direction", &"direct_t"),
		_float_field(&"ceiling", "Ceiling", &"inup"),
		_float_field(&"water_mode", "Water Mode", &"modo_water"),
		_float_field(&"vertical_scale", "Vertical Scale", &"s_scaley"),
	]
	for binding: EntityPropDef in fallback:
		var legacy_field: StringName = binding.editor_fields[0]
		if not bindings.any(func(prop: EntityPropDef) -> bool: return prop.editor_fields[0] == legacy_field):
			binding.editor_derived = true
			bindings.append(binding)


static func _float_field(key: StringName, label: String, legacy_field: StringName) -> EntityPropDef:
	return LegacyEntityDef.field(
		Prop.float_prop(key, label, 0.0, -2147483648.0, 2147483647.0, legacy_field), [legacy_field], []
	)


static func enemy_props() -> Array[EntityPropDef]:
	return [Props.wings(), Props.parachute(), Props.carried_key()]


static func winged_props() -> Array[EntityPropDef]:
	return [Props.wings(), Props.parachute()]


static func powerup_props() -> Array[EntityPropDef]:
	return [Props.wings(), Props.parachute(), Props.progressive()]


static func rolling_props() -> Array[EntityPropDef]:
	return [facing([2, 3], 2), rotation(270.0)]


static func facing(choices: Array[int], fallback: int) -> EntityPropDef:
	return Props.direction(choices, fallback, [])


static func rotation(fallback: float = 0.0) -> EntityPropDef:
	return LegacyEntityDef.field(
		Prop.float_prop(&"rotation", "Rotation", fallback, -360.0, 360.0, &"rotacion"), [&"rotacion"], []
	)


static func vertical_scale() -> EntityPropDef:
	return LegacyEntityDef.field(
		Prop.enum_prop(&"vertical_scale", "Vertical Scale", [-1, 1], 1, &"s_scaley"), [&"s_scaley"], []
	)


static func inverted_burner() -> EntityPropDef:
	return LegacyEntityDef.field(Prop.bool_prop(&"inverted", "Inverted", false, &"sprout"), [&"sprout"], [])


static func width(fallback: int, maximum: int) -> EntityPropDef:
	return LegacyEntityDef.field(
		Prop.int_prop(&"width", "Width", fallback, 3, maximum), [&"size_x", &"image_xscale"], []
	)


static func height(fallback: int, minimum: int, maximum: int, resize_mask: bool = true) -> EntityPropDef:
	var fields: Array[StringName] = [&"size_y"]
	if resize_mask:
		fields.append(&"image_yscale")
	return LegacyEntityDef.field(Prop.int_prop(&"height", "Height", fallback, minimum, maximum), fields, [])


static func palette() -> EntityPropDef:
	return LegacyEntityDef.field(Prop.int_prop(&"color", "Color", 0, 0, 3), [&"color"], [])


static func cannon_props() -> Array[EntityPropDef]:
	return [
		LegacyEntityDef.field(Prop.int_prop(&"aim", "Aim", 0, 0, 7, &"direct"), [&"direct"], []),
	]


class PlacementDef extends LegacyEntityDef:
	func normalize_props(input: Dictionary) -> Dictionary:
		var props: Dictionary = super(input)
		# Sparse legacy rows inherit the placed object's own defaults.
		for property: EntityPropDef in property_definitions():
			var key: String = String(property.name)
			if not input.has(key):
				props.erase(key)
		return props
