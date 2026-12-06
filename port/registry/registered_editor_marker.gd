class_name RegisteredEditorMarker
extends "res://objects/ui/obj_parent_resource.gd"
## Shared editor representation for definitions without a legacy resource object.

var entity_id: StringName = &""
var in_playtest: bool = false
var was_visible_before_playtest: bool = true


func configure(definition: EntityDef, props: Dictionary = {}) -> void:
	entity_id = definition.id
	sprite_index = definition.editor_sprite if GM.sprite_exists(definition.editor_sprite) else A.spr_cursor_square
	definition.apply_editor_props(self, definition.normalize_props(props))


func _draw_editor_sprite() -> void:
	var definition: EntityDef = EntityRegistry.by_editor_instance(self)
	if definition == null:
		draw_default_preview()
	else:
		definition.draw_editor_preview(self)


func draw_default_preview() -> void:
	super._draw_editor_sprite()
