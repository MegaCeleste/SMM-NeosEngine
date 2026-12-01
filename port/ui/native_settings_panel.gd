class_name NativeSettingsPanel
extends NativePanel
## Settings backed by the same persistent configuration as the classic UI.

const ACTION_NAMES: Array[String] = ["Up", "Down", "Left", "Right", "Jump", "Spin jump", "Run / grab"]

var _bindings: Array[Button] = []
var _binding: int = -1


func _ready() -> void:
	super._ready()
	heading("Settings")
	var form: VBoxContainer = scrolling_form()
	var language: OptionButton = _choices(["Español", "English", "Português", "Italiano", "中文"], int(G.idioma))
	language.item_selected.connect(_change_language)
	labeled_field(form, "Language", language)
	var volume: HSlider = HSlider.new()
	volume.max_value = 1.0
	volume.step = 0.01
	volume.value = G.audiomaster
	volume.value_changed.connect(_change_volume)
	labeled_field(form, "Master volume", volume)
	var shadows: CheckButton = CheckButton.new()
	shadows.button_pressed = G.shadows == 1.0
	shadows.toggled.connect(_change_shadows)
	labeled_field(form, "Shadows", shadows)
	var character: OptionButton = _choices(["Mario", "Luigi", "Toad", "Toadette"], int(G.jugador))
	character.item_selected.connect(_change_character)
	labeled_field(form, "Character", character)
	var fullscreen: CheckButton = CheckButton.new()
	var persistent: GamePersistence = _persistence()
	fullscreen.button_pressed = persistent != null and persistent.fullscreen == 1.0
	fullscreen.disabled = OS.has_feature("android")
	fullscreen.toggled.connect(_change_fullscreen)
	labeled_field(form, "Fullscreen", fullscreen)
	for index: int in ACTION_NAMES.size():
		var button: Button = Button.new()
		button.text = _key_label(_keys()[index])
		button.pressed.connect(_capture.bind(index))
		_bindings.append(button)
		labeled_field(form, ACTION_NAMES[index], button)
	action(body, "Done", dismissed.emit)
	language.grab_focus()


func _choices(labels: Array[String], selected: int) -> OptionButton:
	var chooser: OptionButton = OptionButton.new()
	for label: String in labels:
		chooser.add_item(label)
	chooser.selected = clampi(selected, 0, labels.size() - 1)
	return chooser


func _change_language(value: int) -> void:
	G.idioma = float(value)
	_save()


func _change_volume(value: float) -> void:
	G.audiomaster = value
	GM.audio_master_gain(value)
	_save()


func _change_shadows(value: bool) -> void:
	G.shadows = float(value)
	_save()


func _change_character(value: int) -> void:
	G.jugador = float(value)
	_save()


func _change_fullscreen(value: bool) -> void:
	var persistent: GamePersistence = _persistence()
	if persistent != null:
		persistent.fullscreen = float(value)
	GM.window_set_fullscreen(value)
	_save()


func _capture(index: int) -> void:
	if _binding != -1:
		_bindings[_binding].text = _key_label(_keys()[_binding])
	_binding = index
	_bindings[index].text = "Press a key"


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _binding < 0 or not event is InputEventKey:
		return
	var key_event: InputEventKey = event
	get_viewport().set_input_as_handled()
	if not key_event.pressed or key_event.echo:
		return
	if key_event.keycode != KEY_ESCAPE:
		var code: int = InputRouter.legacy_keycode(key_event)
		if code == 0:
			return
		_assign_key(_binding, float(code))
		_save()
	_bindings[_binding].text = _key_label(_keys()[_binding])
	_binding = -1


func _keys() -> Array[float]:
	return [G.arriba, G.abajo, G.izquierda, G.derecha, G.saltar, G.saltar_spin, G.lanzar_agarrar]


func _assign_key(index: int, code: float) -> void:
	match index:
		0: G.arriba = code
		1: G.abajo = code
		2: G.izquierda = code
		3: G.derecha = code
		4: G.saltar = code
		5: G.saltar_spin = code
		6: G.lanzar_agarrar = code


func _key_label(code: float) -> String:
	return str(Scr.key_to_string(null, code))


func _persistence() -> GamePersistence:
	return GM.instance_find(A.obj_persistent, 0) as GamePersistence


func _save() -> void:
	var persistent: GamePersistence = _persistence()
	if persistent != null:
		persistent.save_settings()
