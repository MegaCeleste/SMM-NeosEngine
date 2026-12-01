class_name NativePanel
extends PanelContainer
## Shared focusable layout for native screens.

signal dismissed

var body: VBoxContainer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var skin: StyleBoxFlat = StyleBoxFlat.new()
	skin.bg_color = Color("#172338")
	skin.border_color = Color("#667c98")
	skin.set_border_width_all(1)
	skin.set_corner_radius_all(12)
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		skin.set_content_margin(side, 16)
	add_theme_stylebox_override("panel", skin)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	add_child(body)


func heading(title: String) -> void:
	var label: Label = Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", 24)
	body.add_child(label)


func action(parent: Control, title: String, callback: Callable) -> Button:
	var button: Button = Button.new()
	button.text = title
	button.custom_minimum_size.y = 42
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func scrolling_form() -> VBoxContainer:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	body.add_child(scroll)
	var form: VBoxContainer = VBoxContainer.new()
	form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_theme_constant_override("separation", 8)
	scroll.add_child(form)
	return form


func labeled_field(parent: Control, title: String, field: Control) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	var label: Label = Label.new()
	label.text = title
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	field.custom_minimum_size = Vector2(154, 40)
	row.add_child(field)
	parent.add_child(row)


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		accept_event()
		dismissed.emit()
