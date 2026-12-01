class_name BlockEntities
extends RefCounted

const Def = preload("res://registry/legacy_entity_def.gd")
const DOMAIN: EntityDef.Category = EntityDef.Category.BLOCKS
const Props = preload("res://registry/legacy_entity_props.gd")


static func definitions() -> Array[LegacyEntityDef]:
	return [
		BrickDef.new("brick", "Brick", A.obj_block_res, A.obj_flipblock, DOMAIN, Vector2(0, 0)).bind(
			[Props.wings(), Props.contents(), Props.progressive()]
		),
		ContentsBlockDef.new("note_block", "Note Block", A.obj_noteblock_res, A.obj_noteblock, DOMAIN, Vector2(0, 0)).bind(
			[Props.wings(), Props.contents()]
		),
		Def.new("music_block", "Music Block", A.obj_musicblock_res, A.obj_musicblock, DOMAIN, Vector2(0, 0)).bind(
			[Props.wings()]
		),
		Def.new("on_off_block", "ON/OFF Block", A.obj_onoffblock_res, A.obj_onoffblock, DOMAIN, Vector2(0, 0)).bind([]),
		Def.new(
			"on_off_platform", "ON/OFF Platform", A.obj_onoffplatform_res, A.obj_onoffplatform,
			DOMAIN, Vector2(0, 0)
		).bind(
			[]
		),
		Def.new(
			"blue_on_off_platform", "Blue ON/OFF Platform", A.obj_onoffplatform_blue_res, A.obj_onoffplatform_blue,
			DOMAIN, Vector2(0, 0)
		).bind(
			[]
		),
		Def.new("p_block", "P-Block", A.obj_pblock2_res, A.obj_pblock, DOMAIN, Vector2(0, 0)).bind([]),
		ContentsBlockDef.new(
			"hidden_block", "Hidden Block", A.obj_block_hidden_res, A.obj_block_hidden,
			DOMAIN, Vector2(0, 0)
		).bind(
			[Props.wings(), Props.contents(), Props.progressive()]
		),
	]


class BrickDef extends LegacyEntityDef:
	func select_runtime_object(props: Dictionary) -> int:
		match int(props["contents"]):
			0:
				return A.obj_flipblock
			-1:
				return A.obj_block_multicoin
		return A.obj_block

	func maps_runtime_property(inst: GMObject, property: EntityPropDef, _props: Dictionary) -> bool:
		if inst.object_index == A.obj_flipblock:
			return false
		return property.name == &"wings" or inst.object_index == A.obj_block

	func after_spawn(inst: GMObject, _props: Dictionary) -> void:
		if inst.object_index == A.obj_flipblock:
			return
		var night: bool = G.modo_noche == 1.0
		var dark: bool = G.bg_level == "castle" or (G.bg_level == "mountain" and night)
		var alternate: bool = G.bg_level in ["ghost", "underground"] or (night and not dark)
		match G.apariencia:
			Scr.SMB:
				inst.sprite_index = A.spr_SMB_qblock
				inst.image_speed = 0.0
				match G.bg_level:
					"snow":
						inst.image_index = 4.0 if night else 3.0
					"castle":
						inst.image_index = 2.0
					"ghost", "underground":
						inst.image_index = 1.0
					_:
						inst.image_index = 0.0
			Scr.SMB3:
				inst.sprite_index = A.spr_SMB3_qblock
				if dark:
					inst.sprite_index = A.spr_SMB3_qblock_dark
				elif alternate:
					inst.sprite_index = A.spr_SMB3_qblock_night
				inst.image_speed = 0.15
			Scr.SMW:
				inst.sprite_index = A.spr_flipblock
				inst.image_speed = 0.0
			Scr.NSMBU:
				inst.sprite_index = A.spr_NSMBU_block
				if dark:
					inst.sprite_index = A.spr_NSMBU_block_dark
				elif alternate:
					inst.sprite_index = A.spr_NSMBU_block_night
				inst.image_speed = 0.2


class ContentsBlockDef extends LegacyEntityDef:
	func maps_runtime_property(_inst: GMObject, property: EntityPropDef, props: Dictionary) -> bool:
		return property.name != &"contents" or int(props["contents"]) != 0
