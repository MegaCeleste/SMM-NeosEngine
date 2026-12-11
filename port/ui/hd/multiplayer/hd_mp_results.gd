class_name HdMpResults
extends NativePanel
## Full-viewport post-match results screen: winner banner, rankings, Return to Room, Rematch, Leave.

signal return_room_requested
signal rematch_requested
signal leave_requested

var _results: Dictionary = {}
var _is_authority: bool = false

var _title_lbl: Label
var _winner_lbl: Label
var _rankings_box: VBoxContainer
var _waiting_lbl: Label
var _return_btn: Button
var _rematch_btn: Button
var _leave_btn: Button


func is_full_viewport() -> bool:
	return true


func _ready() -> void:
	super._ready()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_build_results_ui()
	_refresh_results_locale()
	if not _results.is_empty():
		set_results(_results, _is_authority)


func set_results(results: Dictionary, is_authority: bool) -> void:
	_results = results.duplicate(true)
	_is_authority = is_authority
	if _winner_lbl == null:
		return
	var font: Font = HdUiFonts.for_locale()
	var winner_slot: int = int(results.get("winner_slot", -1))
	var slots_meta: Dictionary = results.get("slots", {})
	if bool(results.get("coop_team_cleared", false)):
		_winner_lbl.text = Locale.tr_key(&"mp.results.coop_clear_banner")
	elif winner_slot >= 0:
		var w_info: Dictionary = slots_meta.get(str(winner_slot), {})
		var w_name: String = "P%d %s" % [winner_slot + 1, str(w_info.get("player_name", "Player"))]
		_winner_lbl.text = Locale.tr_key(&"mp.results.winner_banner") % w_name
	else:
		_winner_lbl.text = Locale.tr_key(&"mp.results.draw_banner")

	for child: Node in _rankings_box.get_children():
		child.queue_free()

	var ordered_rows: Array[Dictionary] = _build_ordered_rows(results)
	for rank_idx: int in ordered_rows.size():
		var row_data: Dictionary = ordered_rows[rank_idx]
		var slot_idx: int = int(row_data.get("slot", 0))
		var card: PanelContainer = PanelContainer.new()
		card.name = "ResultRow%d" % rank_idx
		card.add_theme_stylebox_override(
			"panel", HdMpStyle.card_style(HdMpStyle.slot_tint(slot_idx), HdMpStyle.slot_color(slot_idx), 12, 2)
		)
		_rankings_box.add_child(card)
		var hbox: HBoxContainer = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 12)
		card.add_child(hbox)

		var rank_lbl: Label = Label.new()
		rank_lbl.text = Locale.tr_key(&"mp.results.rank") % (rank_idx + 1)
		rank_lbl.custom_minimum_size = Vector2(72.0, 0.0)
		HdMpStyle.apply_font(rank_lbl, font, 18)
		hbox.add_child(rank_lbl)

		var icon: TextureRect = TextureRect.new()
		icon.texture = HdMpStyle.slot_icon(slot_idx, true)
		icon.custom_minimum_size = Vector2(30.0, 30.0)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hbox.add_child(icon)

		var name_lbl: Label = Label.new()
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.text = "P%d · %s" % [slot_idx + 1, str(row_data.get("player_name", "Player"))]
		HdMpStyle.apply_font(name_lbl, font, 16)
		hbox.add_child(name_lbl)

		var stats_lbl: Label = Label.new()
		stats_lbl.text = Locale.tr_key(&"mp.results.stats") % int(row_data.get("keys", 0))
		HdMpStyle.apply_font(stats_lbl, font, 14, Color("#5d4037"))
		hbox.add_child(stats_lbl)

		var outcome_lbl: Label = Label.new()
		outcome_lbl.name = "OutcomeLabel"
		outcome_lbl.text = _outcome_text(int(row_data.get("outcome", -1)), bool(row_data.get("forfeited", false)))
		HdMpStyle.apply_font(outcome_lbl, font, 15, Color("#b24300"))
		hbox.add_child(outcome_lbl)

	_return_btn.disabled = not _is_authority
	_rematch_btn.disabled = not _is_authority
	_waiting_lbl.visible = not _is_authority
	if _is_authority:
		_rematch_btn.grab_focus()
	else:
		_leave_btn.grab_focus()


func _refresh_locale() -> void:
	super._refresh_locale()
	_refresh_results_locale()
	if not _results.is_empty():
		set_results(_results, _is_authority)


func _build_results_ui() -> void:
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = Color("#1d335c")
	add_theme_stylebox_override("panel", bg)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	margin.add_child(vbox)

	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	vbox.add_child(header)

	var flag: TextureRect = TextureRect.new()
	flag.texture = HdMpStyle.TEX_GOAL_FLAG
	flag.custom_minimum_size = Vector2(40.0, 40.0)
	flag.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	flag.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	header.add_child(flag)

	_title_lbl = Label.new()
	_title_lbl.name = "ResultsTitleLabel"
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title_lbl)

	var banner_panel: PanelContainer = PanelContainer.new()
	banner_panel.add_theme_stylebox_override(
		"panel", HdMpStyle.card_style(Color("#fff4c7"), Color("#fdcb00"), 14, 3)
	)
	vbox.add_child(banner_panel)
	_winner_lbl = Label.new()
	_winner_lbl.name = "WinnerBannerLabel"
	_winner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_panel.add_child(_winner_lbl)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	_rankings_box = VBoxContainer.new()
	_rankings_box.name = "RankingsBox"
	_rankings_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rankings_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_rankings_box)

	_waiting_lbl = Label.new()
	_waiting_lbl.name = "WaitingHostLabel"
	_waiting_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_waiting_lbl)

	var footer: HBoxContainer = HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.add_theme_constant_override("separation", 12)
	vbox.add_child(footer)

	_leave_btn = Button.new()
	_leave_btn.name = "LeaveResultsButton"
	_leave_btn.pressed.connect(func() -> void: leave_requested.emit())
	footer.add_child(_leave_btn)

	_return_btn = Button.new()
	_return_btn.name = "ReturnRoomButton"
	_return_btn.pressed.connect(func() -> void: return_room_requested.emit())
	footer.add_child(_return_btn)

	_rematch_btn = Button.new()
	_rematch_btn.name = "RematchButton"
	_rematch_btn.pressed.connect(func() -> void: rematch_requested.emit())
	footer.add_child(_rematch_btn)


func _refresh_results_locale() -> void:
	if _title_lbl == null:
		return
	var font: Font = HdUiFonts.for_locale()
	_title_lbl.text = Locale.tr_key(&"mp.results.title")
	HdMpStyle.apply_font(_title_lbl, font, 26, Color.WHITE)
	HdMpStyle.apply_font(_winner_lbl, font, 22)
	_waiting_lbl.text = Locale.tr_key(&"mp.results.waiting_host_rematch")
	HdMpStyle.apply_font(_waiting_lbl, font, 14, Color("#ffd54f"))
	_leave_btn.text = Locale.tr_key(&"mp.results.leave")
	HdMpStyle.style_button(_leave_btn, false, font, 15)
	_return_btn.text = Locale.tr_key(&"mp.results.return_room")
	HdMpStyle.style_button(_return_btn, false, font, 15)
	_rematch_btn.text = Locale.tr_key(&"mp.results.rematch")
	HdMpStyle.style_button(_rematch_btn, true, font, 15)


func _build_ordered_rows(results: Dictionary) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var seen: Dictionary = {}
	var slots_meta: Dictionary = results.get("slots", {})
	var records: Variant = results.get("finish_records", [])
	if records is Array:
		for rec: Variant in records:
			if not rec is Dictionary:
				continue
			var s_idx: int = int(rec.get("slot", -1))
			if s_idx < 0 or seen.has(s_idx):
				continue
			seen[s_idx] = true
			var s_info: Dictionary = slots_meta.get(str(s_idx), {})
			rows.append({
				"slot": s_idx,
				"player_name": s_info.get("player_name", "Player %d" % (s_idx + 1)),
				"keys": int(s_info.get("keys", 0)),
				"forfeited": bool(s_info.get("forfeited", false)),
				"outcome": int(rec.get("outcome", -1)),
			})
	for key: Variant in slots_meta:
		var s_idx: int = int(key)
		if seen.has(s_idx):
			continue
		var s_info: Dictionary = slots_meta[key]
		rows.append({
			"slot": s_idx,
			"player_name": s_info.get("player_name", "Player %d" % (s_idx + 1)),
			"keys": int(s_info.get("keys", 0)),
			"forfeited": bool(s_info.get("forfeited", false)),
			"outcome": -1,
		})
	return rows


func _outcome_text(outcome: int, forfeited: bool) -> String:
	if forfeited:
		return Locale.tr_key(&"mp.results.outcome_forfeited")
	match outcome:
		MatchRoomState.GoalOutcome.WINNER:
			return Locale.tr_key(&"mp.results.outcome_winner")
		MatchRoomState.GoalOutcome.LATE_TOUCH_LOSES:
			return Locale.tr_key(&"mp.results.outcome_late_touch")
		MatchRoomState.GoalOutcome.EARLY_SETTLEMENT:
			return Locale.tr_key(&"mp.results.outcome_early")
		MatchRoomState.GoalOutcome.COOP_CLEAR:
			return Locale.tr_key(&"mp.results.outcome_coop_clear")
		_:
			return Locale.tr_key(&"mp.results.outcome_dnf")
