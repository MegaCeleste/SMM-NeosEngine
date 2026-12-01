class_name NativeSettingsPanel
extends NativePanel
## Settings backed by the same persistent configuration as the classic UI.

const ACTION_KEYS: Array[StringName] = [
	&"settings.key_up", &"settings.key_down", &"settings.key_left", &"settings.key_right",
	&"settings.key_jump", &"settings.key_spin_jump", &"settings.key_run",
]

var _bindings: Array[Button] = []
var _binding: int = -1
var _language: OptionButton


func _ready() -> void:
	super._ready()
	localize_text(&"settings.title", heading("").set_text)
	var form: VBoxContainer = scrolling_form()
	_language = _choices(["Español", "English", "Português", "Italiano", "中文"], Locale.language_index())
	_language.item_selected.connect(_change_language)
	localize_text(&"settings.language", labeled_field(form, "", _language).set_text)
	var volume: HSlider = HSlider.new()
	volume.max_value = 1.0
	volume.step = 0.01
	volume.value = G.config.master_volume
	volume.value_changed.connect(_change_volume)
	localize_text(&"settings.master_volume", labeled_field(form, "", volume).set_text)
	var shadows: CheckButton = CheckButton.new()
	shadows.button_pressed = G.config.shadows == 1.0
	shadows.toggled.connect(_change_shadows)
	localize_text(&"settings.shadows", labeled_field(form, "", shadows).set_text)
	var character: OptionButton = _choices(["Mario", "Luigi", "Toad", "Toadette"], int(G.config.character))
	character.item_selected.connect(_change_character)
	localize_text(&"settings.character", labeled_field(form, "", character).set_text)
	var fullscreen: CheckButton = CheckButton.new()
	fullscreen.button_pressed = G.config.fullscreen == 1.0
	fullscreen.disabled = OS.has_feature("android")
	fullscreen.toggled.connect(_change_fullscreen)
	localize_text(&"settings.fullscreen", labeled_field(form, "", fullscreen).set_text)
	for index: int in ACTION_KEYS.size():
		var button: Button = Button.new()
		button.text = _key_label(_keys()[index])
		button.pressed.connect(_capture.bind(index))
		_bindings.append(button)
		localize_text(ACTION_KEYS[index], labeled_field(form, "", button).set_text)
	localize_text(&"common.done", action(body, "", dismissed.emit).set_text)
	_language.grab_focus()


func _refresh_locale() -> void:
	super._refresh_locale()
	_language.select(Locale.language_index())
	if _binding >= 0:
		_bindings[_binding].text = Locale.tr_key(&"settings.press_key")


func _choices(labels: Array[String], selected: int) -> OptionButton:
	var chooser: OptionButton = OptionButton.new()
	for label: String in labels:
		chooser.add_item(label)
	chooser.selected = clampi(selected, 0, labels.size() - 1)
	return chooser


func _change_language(value: int) -> void:
	G.config.language = float(value)
	_save()


func _change_volume(value: float) -> void:
	G.config.master_volume = value
	GM.audio_master_gain(value)
	_save()


func _change_shadows(value: bool) -> void:
	G.config.shadows = float(value)
	_save()


func _change_character(value: int) -> void:
	G.config.character = float(value)
	_save()


func _change_fullscreen(value: bool) -> void:
	G.config.fullscreen = float(value)
	GM.window_set_fullscreen(value)
	_save()


func _capture(index: int) -> void:
	if _binding != -1:
		_bindings[_binding].text = _key_label(_keys()[_binding])
	_binding = index
	_bindings[index].text = Locale.tr_key(&"settings.press_key")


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
	return [
		G.config.key_up, G.config.key_down, G.config.key_left, G.config.key_right,
		G.config.key_jump, G.config.key_spin_jump, G.config.key_run,
	]


func _assign_key(index: int, code: float) -> void:
	match index:
		0: G.config.key_up = code
		1: G.config.key_down = code
		2: G.config.key_left = code
		3: G.config.key_right = code
		4: G.config.key_jump = code
		5: G.config.key_spin_jump = code
		6: G.config.key_run = code


func _key_label(code: float) -> String:
	return str(Scr.key_to_string(null, code))


func _persistence() -> GamePersistence:
	return GM.instance_find(A.obj_persistent, 0) as GamePersistence


func _save() -> void:
	var persistent: GamePersistence = _persistence()
	if persistent != null:
		persistent.save_settings()
