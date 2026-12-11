class_name HdMpCountdown
extends Control
## Layer-18 pre-match countdown cage showing course title, clear condition, players, and 3-2-1-GO.

var _card: PanelContainer
var _header_lbl: Label
var _level_lbl: Label
var _clear_lbl: Label
var _slots_row: HBoxContainer
var _count_lbl: Label
var _last_step: int = -99
var _pop_tween: Tween


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	G.config.language_changed.connect(_refresh_locale)
	_refresh_locale()


func _exit_tree() -> void:
	if G.config.language_changed.is_connected(_refresh_locale):
		G.config.language_changed.disconnect(_refresh_locale)
	if _pop_tween != null and _pop_tween.is_valid():
		_pop_tween.kill()


func configure(level_title: String, clear_condition_text: String, slots: Array[Dictionary]) -> void:
	if _level_lbl == null:
		return
	_level_lbl.text = level_title if not level_title.is_empty() else Locale.tr_key(&"mp.room.level_none")
	var cond: String = (
		clear_condition_text if not clear_condition_text.is_empty()
		else Locale.tr_key(&"mp.countdown.clear_default")
	)
	_clear_lbl.text = Locale.tr_key(&"mp.countdown.clear_condition") % cond
	for child: Node in _slots_row.get_children():
		child.queue_free()
	var font: Font = HdUiFonts.for_locale()
	for slot_dict: Dictionary in slots:
		var idx: int = int(slot_dict.get("slot_index", 0))
		var chip: PanelContainer = PanelContainer.new()
		chip.name = "CountdownSlot%d" % idx
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_theme_stylebox_override(
			"panel", HdMpStyle.card_style(HdMpStyle.slot_tint(idx), HdMpStyle.slot_color(idx), 10, 2)
		)
		var hbox: HBoxContainer = HBoxContainer.new()
		hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_theme_constant_override("separation", 6)
		chip.add_child(hbox)
		var icon: TextureRect = TextureRect.new()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.texture = HdMpStyle.slot_icon(idx, true)
		icon.custom_minimum_size = Vector2(24.0, 24.0)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hbox.add_child(icon)
		var lbl: Label = Label.new()
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.text = "P%d %s" % [idx + 1, str(slot_dict.get("player_name", "Player"))]
		HdMpStyle.apply_font(lbl, font, 14)
		hbox.add_child(lbl)
		_slots_row.add_child(chip)


func set_remaining_seconds(sec: float) -> void:
	if _count_lbl == null:
		return
	var step: int = ceili(maxf(0.0, sec))
	var display: String = Locale.tr_key(&"mp.countdown.go") if step <= 0 else str(step)
	_count_lbl.text = display
	if step != _last_step:
		_last_step = step
		_animate_pop()


func _build_ui() -> void:
	_card = PanelContainer.new()
	_card.name = "CountdownCard"
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_card.custom_minimum_size = Vector2(560.0, 260.0)
	_card.add_theme_stylebox_override("panel", HdMpStyle.card_style(Color(1.0, 0.99, 0.94, 0.96), HdUiFonts.MAROON, 18, 3))
	add_child(_card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 10)
	_card.add_child(vbox)

	_header_lbl = Label.new()
	_header_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_header_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_header_lbl)

	_level_lbl = Label.new()
	_level_lbl.name = "LevelTitleLabel"
	_level_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_level_lbl)

	_clear_lbl = Label.new()
	_clear_lbl.name = "ClearConditionLabel"
	_clear_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clear_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_clear_lbl)

	_slots_row = HBoxContainer.new()
	_slots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_slots_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slots_row.add_theme_constant_override("separation", 8)
	vbox.add_child(_slots_row)

	_count_lbl = Label.new()
	_count_lbl.name = "CountdownNumberLabel"
	_count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_count_lbl.pivot_offset = Vector2(120.0, 32.0)
	vbox.add_child(_count_lbl)


func _animate_pop() -> void:
	if _pop_tween != null and _pop_tween.is_valid():
		_pop_tween.kill()
	_count_lbl.scale = Vector2(1.25, 1.25)
	_pop_tween = create_tween()
	_pop_tween.tween_property(_count_lbl, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)


func _refresh_locale() -> void:
	if _header_lbl == null:
		return
	var font: Font = HdUiFonts.for_locale()
	_header_lbl.text = Locale.tr_key(&"mp.countdown.title")
	HdMpStyle.apply_font(_header_lbl, font, 16, Color("#7d4f43"))
	HdMpStyle.apply_font(_level_lbl, font, 24)
	HdMpStyle.apply_font(_clear_lbl, font, 15, Color("#b24300"))
	HdMpStyle.apply_font(_count_lbl, font, 52, Color("#e53935"))
