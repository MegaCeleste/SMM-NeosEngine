class_name NativeEntityInspector
extends NativePanel
## Builds fields from the registered entity definition and writes through its editor adapter.

const WRENCH_TEX: Texture2D = preload("res://ui/assets/settings/icon_wrench.svg")

var _target: GMObject
var _definition: EntityDef
var _values: Dictionary = {}


func header_icon() -> Texture2D:
	return WRENCH_TEX


func preferred_panel_size(available: Vector2) -> Vector2:
	var s: float = clampf(minf(available.x / 1152.0, available.y / 648.0), 0.85, 2.2)
	return Vector2(minf(460.0 * s, available.x - 24.0), minf(440.0 * s, available.y - 24.0))


func set_entity(target: GMObject, definition: EntityDef) -> void:
	_target = target
	_definition = definition


func _ready() -> void:
	super._ready()
	heading(_definition.display_name)
	_values = _definition.normalize_props(_definition.read_editor_props(_target))
	var form: VBoxContainer = scrolling_form()
	for property: EntityPropDef in _definition.editable_props:
		var field: Control = _make_field(property)
		field.name = String(property.name)
		labeled_field(form, property.label, field)
	var done_btn: Button = action(body, "", dismissed.emit, true)
	localize_text(&"common.done", done_btn.set_text)
	done_btn.grab_focus()


func _make_field(property: EntityPropDef) -> Control:
	var value: Variant = _values[String(property.name)]
	match property.kind:
		EntityPropDef.Kind.BOOL:
			var check: CheckButton = CheckButton.new()
			check.button_pressed = bool(value)
			check.toggled.connect(_update.bind(property))
			return check
		EntityPropDef.Kind.ENUM:
			var choices: OptionButton = OptionButton.new()
			for index: int in property.options.size():
				var title: String = str(property.options[index])
				if index < property.option_labels.size() and not property.option_labels[index].is_empty():
					title = property.option_labels[index]
				choices.add_item(title)
			choices.selected = property.options.find(int(value))
			choices.item_selected.connect(_update_option.bind(property))
			return choices
		EntityPropDef.Kind.STRING:
			var text_field: LineEdit = LineEdit.new()
			text_field.text = String(value)
			text_field.text_changed.connect(_update.bind(property))
			return text_field
	var input: SpinBox = SpinBox.new()
	input.min_value = property.minimum
	input.max_value = property.maximum
	input.step = 1.0 if property.kind == EntityPropDef.Kind.INT else 0.01
	input.value = float(value)
	input.value_changed.connect(_update.bind(property))
	return input


func _update_option(index: int, property: EntityPropDef) -> void:
	_update(property.options[index], property)


func _update(value: Variant, property: EntityPropDef) -> void:
	if not is_instance_valid(_target) or _target._destroyed:
		dismissed.emit()
		return
	_values[String(property.name)] = property.normalize(value)
	_definition.apply_editor_props(_target, _values)
