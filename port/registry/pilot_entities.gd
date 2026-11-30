class_name PilotEntities
extends RefCounted
## Descriptors for the existing objects migrated in P3.

const EditorResource = preload("res://objects/ui/obj_parent_resource.gd")
const Koopa = preload("res://objects/enemies/obj_koopa.gd")
const QuestionBlock = preload("res://objects/blocks/obj_block.gd")
const Conveyor = preload("res://objects/gimmicks/obj_cinta.gd")
const ConveyorEditor = preload("res://objects/editor/obj_cinta_res.gd")


static func register_all() -> void:
	for definition: EntityDef in [KoopaDef.new(), QuestionBlockDef.new(), ConveyorDef.new()]:
		var status: Error = EntityRegistry.register(definition)
		if status != OK:
			push_error("Could not register %s: %s" % [definition.id, error_string(status)])


class KoopaDef extends EntityDef:
	func _init() -> void:
		id = &"openwe:koopa_green"
		legacy_object_name = &"obj_koopa"
		legacy_editor_object = &"obj_koopa_res"
		category = Category.ENEMIES
		display_name = "Green Koopa"
		editor_sprite = A.spr_koopa_res
		spawn_offset = Vector2(8.0, 0.0)
		runtime_object_id = A.obj_koopa
		presentation_mode = GMClass.PresentationMode.RIGID_ACTOR
		editable_props = [
			EntityPropDef.bool_prop(&"wings", "Wings", false),
			EntityPropDef.bool_prop(&"parachute", "Parachute", false, &"paracaidas"),
			EntityPropDef.bool_prop(&"has_key", "Carries a Key", false, &"key"),
			EntityPropDef.enum_prop(&"direction", "Direction", [-1, 1], -1),
		]
		uses_legacy_spawn_slot = true

	func read_editor_props(inst: GMObject) -> Dictionary:
		var koopa: EditorResource = inst as EditorResource
		var props: Dictionary = super(inst)
		props.merge({"wings": koopa.wings, "parachute": koopa.paracaidas, "has_key": koopa.key}, true)
		return props

	func apply_editor_props(inst: GMObject, props: Dictionary) -> void:
		super(inst, props)
		var koopa: EditorResource = inst as EditorResource
		koopa.wings = float(props["wings"])
		koopa.paracaidas = float(props["parachute"])
		koopa.key = float(props["has_key"])

	func apply_runtime_props(inst: GMObject, props: Dictionary) -> void:
		var koopa: Koopa = inst as Koopa
		koopa.wings = float(props["wings"])
		koopa.paracaidas = float(props["parachute"])
		koopa.key = float(props["has_key"])
		koopa.direct = float(props["direction"])


class QuestionBlockDef extends EntityDef:
	func _init() -> void:
		id = &"openwe:question_block"
		legacy_object_name = &"obj_block"
		legacy_editor_object = &"obj_qblock_res"
		category = Category.BLOCKS
		display_name = "Question Block"
		editor_sprite = A.spr_qblock
		runtime_object_id = A.obj_block
		editable_props = [
			EntityPropDef.int_prop(&"contents", "Contents", 0, -2147483648, 2147483647, &"sprout"),
			EntityPropDef.bool_prop(&"progressive", "Progressive Item", false, &"progresivo"),
			EntityPropDef.bool_prop(&"wings", "Wings", false),
		]
		uses_legacy_spawn_slot = true

	func read_editor_props(inst: GMObject) -> Dictionary:
		var block: EditorResource = inst as EditorResource
		var props: Dictionary = super(inst)
		props.merge({"contents": block.sprout, "progressive": block.progresivo, "wings": block.wings}, true)
		return props

	func apply_editor_props(inst: GMObject, props: Dictionary) -> void:
		super(inst, props)
		var block: EditorResource = inst as EditorResource
		block.sprout = float(props["contents"])
		block.progresivo = float(props["progressive"])
		block.wings = float(props["wings"])

	func select_runtime_object(props: Dictionary) -> int:
		return A.obj_block_multicoin if props["contents"] == -1 else runtime_object_id

	func apply_runtime_props(inst: GMObject, props: Dictionary) -> void:
		var block: BlockBase = inst as BlockBase
		block.wings = float(props["wings"])
		if props["contents"] != 0 and inst is QuestionBlock:
			var question: QuestionBlock = inst as QuestionBlock
			question.sprout = float(props["contents"])
			question.progresivo = float(props["progressive"])


class ConveyorDef extends EntityDef:
	func _init() -> void:
		id = &"openwe:conveyor"
		legacy_object_name = &"obj_cinta"
		legacy_editor_object = &"obj_cinta_res"
		category = Category.GIMMICKS
		display_name = "Conveyor"
		editor_sprite = A.spr_cinta_res
		runtime_object_id = A.obj_cinta
		editable_props = [
			EntityPropDef.int_prop(&"width", "Width", 3, 3, 9),
			EntityPropDef.enum_prop(&"direction", "Direction", [1, 3], 3, &"direct_t"),
			EntityPropDef.bool_prop(&"fast", "Fast", false, &"color"),
		]
		uses_legacy_spawn_slot = true

	func read_editor_props(inst: GMObject) -> Dictionary:
		var belt: ConveyorEditor = inst as ConveyorEditor
		var props: Dictionary = super(inst)
		props.merge({"width": belt.size_x, "direction": belt.direct_t, "fast": belt.color}, true)
		return props

	func apply_editor_props(inst: GMObject, props: Dictionary) -> void:
		super(inst, props)
		var belt: ConveyorEditor = inst as ConveyorEditor
		belt.size_x = float(props["width"])
		belt.direct_t = float(props["direction"])
		belt.color = float(props["fast"])

	func apply_runtime_props(inst: GMObject, props: Dictionary) -> void:
		var belt: Conveyor = inst as Conveyor
		belt.size_x = float(props["width"])
		belt.direct_t = float(props["direction"])
		belt.velocidad = float(props["fast"])
		belt.image_xscale = belt.size_x
