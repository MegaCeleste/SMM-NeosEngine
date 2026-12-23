class_name HdMpRoom
extends NativePanel
## Full-viewport multiplayer room setup: 4 player slots, transfer progress, level & rules picker.

signal profile_changed(player_name: String, character_id: int, is_ready: bool)
signal level_selected(directory: String, filename: String)
signal rules_changed(profile: String)
signal start_match_requested
signal leave_room_requested

var _snapshot: Dictionary = {}
var _local_slot: int = -1
var _is_authority: bool = false
var _local_ready: bool = false
var _room_code: String = ""
var _level_entries: Array[Dictionary] = []

var _outer_margin: MarginContainer
var _root_vbox: VBoxContainer
var _top_header_bar: HBoxContainer
var _header_icon: TextureRect
var _cols: HBoxContainer
var _left_col: VBoxContainer
var _grid: GridContainer
var _local_bar: HBoxContainer
var _right_panel: PanelContainer
var _right_vbox: VBoxContainer

var _title_lbl: Label
var _room_code_lbl: Label
var _state_lbl: Label
var _leave_btn: Button
var _slot_cards: Array[Dictionary] = []
var _char_lbl: Label
var _char_option: OptionButton
var _ready_btn: Button
var _level_header_lbl: Label
var _level_refresh_btn: Button
var _selected_level_lbl: Label
var _level_list: ItemList
var _rules_lbl: Label
var _rules_option: OptionButton
var _status_lbl: Label
var _start_btn: Button


func is_full_viewport() -> bool:
	return true


func _ready() -> void:
	super._ready()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_build_room_ui()
	resized.connect(_apply_responsive_layout)
	_refresh_room_locale()
	reload_local_levels()
	if not _snapshot.is_empty():
		apply_lobby_snapshot(_snapshot, _local_slot, _is_authority)
	_ready_btn.grab_focus()


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		accept_event()
		leave_room_requested.emit()


func apply_lobby_snapshot(snapshot: Dictionary, local_slot: int, is_authority: bool) -> void:
	_snapshot = snapshot.duplicate(true)
	_local_slot = local_slot
	_is_authority = is_authority
	if _title_lbl == null:
		return
	var rname: String = str(snapshot.get("room_name", Locale.tr_key(&"mp.room.title")))
	_title_lbl.text = rname
	var st: int = int(snapshot.get("state", NetSessionManager.State.LOBBY))
	_state_lbl.text = (
		Locale.tr_key(&"mp.room.transferring") if st == NetSessionManager.State.TRANSFERRING_LEVEL
		else Locale.tr_key(&"mp.room.title")
	)
	var max_p: int = clampi(int(snapshot.get("max_players", 4)), 2, 4)
	var slots_raw: Variant = snapshot.get("slots", [])
	var slot_map: Dictionary = {}
	if slots_raw is Array:
		for entry: Variant in slots_raw:
			if entry is Dictionary:
				slot_map[int(entry.get("slot_index", -1))] = entry
	for i: int in 4:
		_update_slot_card(i, slot_map.get(i, {}), i >= max_p, st)
	_sync_local_controls(slot_map)
	_sync_authority_controls(snapshot, st)


func update_peer_progress(slot_index: int, progress: float) -> void:
	if slot_index < 0 or slot_index >= _slot_cards.size():
		return
	var card: Dictionary = _slot_cards[slot_index]
	var bar: ProgressBar = card["bar"] as ProgressBar
	var status: Label = card["progress_lbl"] as Label
	var pct: int = clampi(int(round(progress * 100.0)), 0, 100)
	bar.value = float(pct)
	bar.visible = true
	status.text = (
		Locale.tr_key(&"mp.room.synced") if pct >= 100
		else Locale.tr_key(&"mp.room.transfer_progress") % pct
	)


func reload_local_levels() -> void:
	if _level_list == null:
		return
	_level_list.clear()
	_level_entries.clear()
	var local_dir: String = G.editor.levels_directory
	for fname: String in LevelFiles.list(local_dir):
		_level_entries.append({"dir": local_dir, "file": fname})
		_level_list.add_item("%s (%s)" % [LevelFiles.title_of(fname), fname])
	var dl_dir: String = CourseWorldStore.downloaded_dir()
	var dl_tag: String = Locale.tr_key(&"mp.room.source_downloaded")
	for fname: String in CourseWorldStore.list_downloaded():
		var decoded: LevelCodecV1.Result = CourseWorldStore.read_downloaded(fname)
		var display_title: String = LevelFiles.title_of(fname)
		if decoded.succeeded():
			var meta: Dictionary = decoded.document.get("meta", {})
			var meta_title: String = str(meta.get("title", "")).strip_edges()
			if not meta_title.is_empty():
				display_title = meta_title
		_level_entries.append({"dir": dl_dir, "file": fname})
		_level_list.add_item("[%s] %s" % [dl_tag, display_title])
	if _level_entries.is_empty():
		_status_lbl.text = Locale.tr_key(&"mp.room.level_empty")


func set_room_code(code: String) -> void:
	_room_code = CourseWorldRoomDirectory.format_room_code(code)
	if _room_code_lbl == null:
		return
	_room_code_lbl.visible = not _room_code.is_empty()
	if not _room_code.is_empty():
		_room_code_lbl.text = Locale.tr_key(&"mp.room.room_code") % _room_code


func show_room_status(message: String) -> void:
	if _status_lbl != null:
		_status_lbl.text = message


func _refresh_locale() -> void:
	super._refresh_locale()
	_refresh_room_locale()
	if not _snapshot.is_empty():
		apply_lobby_snapshot(_snapshot, _local_slot, _is_authority)


func _build_room_ui() -> void:
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = Color("#1d335c")
	add_theme_stylebox_override("panel", bg)

	_outer_margin = MarginContainer.new()
	_outer_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_outer_margin)

	_root_vbox = VBoxContainer.new()
	_outer_margin.add_child(_root_vbox)

	_top_header_bar = HBoxContainer.new()
	_root_vbox.add_child(_top_header_bar)

	_header_icon = TextureRect.new()
	_header_icon.texture = HdMpStyle.TEX_ANTENNA
	_header_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_header_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_top_header_bar.add_child(_header_icon)

	_title_lbl = Label.new()
	_title_lbl.name = "RoomTitleLabel"
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top_header_bar.add_child(_title_lbl)

	_room_code_lbl = Label.new()
	_room_code_lbl.name = "RoomCodeLabel"
	_room_code_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_room_code_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_room_code_lbl.add_theme_stylebox_override(
		"normal", HdUiFonts.capsule_style(Color("#ffca28"), 10, 14.0, 5.0)
	)
	_room_code_lbl.visible = not _room_code.is_empty()
	_top_header_bar.add_child(_room_code_lbl)

	_state_lbl = Label.new()
	_state_lbl.name = "RoomStateLabel"
	_top_header_bar.add_child(_state_lbl)

	_leave_btn = Button.new()
	_leave_btn.name = "LeaveRoomButton"
	_leave_btn.pressed.connect(func() -> void: leave_room_requested.emit())
	_top_header_bar.add_child(_leave_btn)

	_cols = HBoxContainer.new()
	_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_vbox.add_child(_cols)

	# Left: 2x2 Player slots + local profile strip
	_left_col = VBoxContainer.new()
	_left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cols.add_child(_left_col)

	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left_col.add_child(_grid)

	for i: int in 4:
		_grid.add_child(_create_slot_card(i))

	_local_bar = HBoxContainer.new()
	_left_col.add_child(_local_bar)

	_ready_btn = Button.new()
	_ready_btn.name = "ReadyButton"
	_ready_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ready_btn.pressed.connect(_on_ready_toggled)
	_local_bar.add_child(_ready_btn)

	# Right: Authority course & rules picker
	_right_panel = PanelContainer.new()
	_right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cols.add_child(_right_panel)

	_right_vbox = VBoxContainer.new()
	_right_panel.add_child(_right_vbox)

	var lvl_top: HBoxContainer = HBoxContainer.new()
	lvl_top.add_theme_constant_override("separation", 10)
	_right_vbox.add_child(lvl_top)
	_level_header_lbl = Label.new()
	_level_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lvl_top.add_child(_level_header_lbl)
	_level_refresh_btn = Button.new()
	_level_refresh_btn.name = "RefreshLevelsButton"
	_level_refresh_btn.pressed.connect(reload_local_levels)
	lvl_top.add_child(_level_refresh_btn)

	_selected_level_lbl = Label.new()
	_selected_level_lbl.name = "SelectedLevelLabel"
	_selected_level_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_right_vbox.add_child(_selected_level_lbl)

	_level_list = ItemList.new()
	_level_list.name = "LevelList"
	_level_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_level_list.item_selected.connect(_on_level_item_selected)
	_right_vbox.add_child(_level_list)

	_rules_lbl = Label.new()
	_right_vbox.add_child(_rules_lbl)
	_rules_option = OptionButton.new()
	_rules_option.name = "RulesOption"
	_rules_option.add_item("", 0)
	_rules_option.add_item("", 1)
	_rules_option.item_selected.connect(func(idx: int) -> void:
		rules_changed.emit("online_coop" if idx == 1 else "smb1_versus")
	)
	_right_vbox.add_child(_rules_option)

	_status_lbl = Label.new()
	_status_lbl.name = "RoomStatusLabel"
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_right_vbox.add_child(_status_lbl)

	_start_btn = Button.new()
	_start_btn.name = "StartMatchButton"
	_start_btn.pressed.connect(func() -> void: start_match_requested.emit())
	_right_vbox.add_child(_start_btn)


func _create_slot_card(slot_index: int) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.name = "SlotCard%d" % slot_index
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	card.add_child(vbox)

	var top: HBoxContainer = HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	vbox.add_child(top)

	var icon: TextureRect = TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	top.add_child(icon)

	var name_lbl: Label = Label.new()
	name_lbl.name = "SlotNameLabel"
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name_lbl)

	var host_badge: Label = Label.new()
	host_badge.name = "HostBadge"
	top.add_child(host_badge)

	var meta_row: HBoxContainer = HBoxContainer.new()
	meta_row.add_theme_constant_override("separation", 10)
	vbox.add_child(meta_row)

	var char_lbl: Label = Label.new()
	char_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_row.add_child(char_lbl)

	var ping_lbl: Label = Label.new()
	meta_row.add_child(ping_lbl)

	var ready_icon: TextureRect = TextureRect.new()
	ready_icon.texture = HdMpStyle.TEX_READY
	ready_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ready_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	meta_row.add_child(ready_icon)

	var ready_lbl: Label = Label.new()
	meta_row.add_child(ready_lbl)

	var bar: ProgressBar = ProgressBar.new()
	bar.name = "TransferProgressBar"
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.show_percentage = false
	vbox.add_child(bar)

	var progress_lbl: Label = Label.new()
	vbox.add_child(progress_lbl)

	_slot_cards.append({
		"panel": card, "vbox": vbox, "icon": icon, "name_lbl": name_lbl, "host_badge": host_badge,
		"char_lbl": char_lbl, "ping_lbl": ping_lbl, "ready_icon": ready_icon,
		"ready_lbl": ready_lbl, "bar": bar, "progress_lbl": progress_lbl,
	})
	return card


func _update_slot_card(slot_index: int, data: Dictionary, locked: bool, session_state: int) -> void:
	var card: Dictionary = _slot_cards[slot_index]
	var panel: PanelContainer = card["panel"] as PanelContainer
	panel.visible = not locked
	if locked:
		return
	var occupied: bool = not data.is_empty()
	(card["icon"] as TextureRect).texture = HdMpStyle.slot_icon(slot_index, occupied)
	var name_lbl: Label = card["name_lbl"] as Label
	var host_badge: Label = card["host_badge"] as Label
	var char_lbl: Label = card["char_lbl"] as Label
	var ping_lbl: Label = card["ping_lbl"] as Label
	var ready_icon: TextureRect = card["ready_icon"] as TextureRect
	var ready_lbl: Label = card["ready_lbl"] as Label
	var bar: ProgressBar = card["bar"] as ProgressBar
	var progress_lbl: Label = card["progress_lbl"] as Label

	if not occupied:
		name_lbl.text = "P%d · %s" % [slot_index + 1, Locale.tr_key(&"mp.room.empty_slot")]
		host_badge.hide()
		char_lbl.text = ""
		ping_lbl.text = ""
		ready_icon.hide()
		ready_lbl.text = ""
		bar.hide()
		progress_lbl.text = ""
		return

	name_lbl.text = "P%d · %s" % [slot_index + 1, str(data.get("player_name", "Player"))]
	host_badge.visible = bool(data.get("is_host", false))
	host_badge.text = Locale.tr_key(&"mp.room.host_badge")
	char_lbl.text = HdMpStyle.character_name(int(data.get("character_id", slot_index)))
	ping_lbl.text = Locale.tr_key(&"mp.room.ping_ms") % int(data.get("rtt_ms", 0))
	var is_rdy: bool = bool(data.get("is_ready", false))
	ready_icon.visible = is_rdy
	ready_lbl.text = Locale.tr_key(&"mp.room.ready" if is_rdy else &"mp.room.not_ready")

	var synced: bool = bool(data.get("level_synced", false))
	var prog: float = float(data.get("level_progress", 0.0))
	if session_state == NetSessionManager.State.TRANSFERRING_LEVEL or synced or prog > 0.0:
		update_peer_progress(slot_index, 1.0 if synced else prog)
	else:
		bar.hide()
		progress_lbl.text = ""


func _sync_local_controls(slot_map: Dictionary) -> void:
	if _local_slot >= 0 and slot_map.has(_local_slot):
		var mine: Dictionary = slot_map[_local_slot]
		_local_ready = bool(mine.get("is_ready", false))
	_ready_btn.text = Locale.tr_key(&"mp.room.cancel_ready" if _local_ready else &"mp.room.toggle_ready")


func _sync_authority_controls(snapshot: Dictionary, st: int) -> void:
	var title: String = str(snapshot.get("level_title", ""))
	_selected_level_lbl.text = (
		Locale.tr_key(&"mp.room.level_select") % title if not title.is_empty()
		else Locale.tr_key(&"mp.room.level_none")
	)
	_level_list.visible = _is_authority
	_level_refresh_btn.visible = _is_authority
	var active_profile: String = str(snapshot.get("rules_profile", "smb1_versus")).to_lower()
	_rules_option.selected = 1 if active_profile.ends_with("coop") else 0
	_rules_option.disabled = not _is_authority or st != NetSessionManager.State.LOBBY
	_start_btn.visible = _is_authority
	_start_btn.disabled = (
		not _is_authority or st != NetSessionManager.State.LOBBY or str(snapshot.get("level_sha256", "")).is_empty()
	)
	if not _is_authority:
		_status_lbl.text = Locale.tr_key(&"mp.room.waiting_host")
	elif str(snapshot.get("level_sha256", "")).is_empty():
		_status_lbl.text = Locale.tr_key(&"mp.room.need_level")
	else:
		_status_lbl.text = ""


func _refresh_room_locale() -> void:
	if _title_lbl == null:
		return
	_leave_btn.text = Locale.tr_key(&"mp.room.leave")
	_level_header_lbl.text = Locale.tr_key(&"mp.room.level_section")
	_level_refresh_btn.text = Locale.tr_key(&"mp.room.level_refresh")
	_rules_lbl.text = Locale.tr_key(&"mp.room.rules_section")
	_rules_option.set_item_text(0, Locale.tr_key(&"mp.mode.smb1_versus"))
	_rules_option.set_item_text(1, Locale.tr_key(&"mp.mode.online_coop"))
	_start_btn.text = Locale.tr_key(&"mp.room.start_match")
	if _room_code_lbl != null and not _room_code.is_empty():
		_room_code_lbl.text = Locale.tr_key(&"mp.room.room_code") % _room_code
	_apply_responsive_layout()


func _apply_responsive_layout() -> void:
	if _outer_margin == null:
		return
	var s: float = HdMpStyle.ui_scale(self)
	var font: Font = HdUiFonts.for_locale()
	var pad_h: int = HdMpStyle.px(28.0, s)
	var pad_v: int = HdMpStyle.px(20.0, s)
	_outer_margin.add_theme_constant_override("margin_left", pad_h)
	_outer_margin.add_theme_constant_override("margin_right", pad_h)
	_outer_margin.add_theme_constant_override("margin_top", pad_v)
	_outer_margin.add_theme_constant_override("margin_bottom", pad_v)
	_root_vbox.add_theme_constant_override("separation", HdMpStyle.px(16.0, s))
	_cols.add_theme_constant_override("separation", HdMpStyle.px(20.0, s))
	_left_col.add_theme_constant_override("separation", HdMpStyle.px(14.0, s))
	_grid.add_theme_constant_override("h_separation", HdMpStyle.px(14.0, s))
	_grid.add_theme_constant_override("v_separation", HdMpStyle.px(14.0, s))
	_local_bar.add_theme_constant_override("separation", HdMpStyle.px(12.0, s))

	_top_header_bar.add_theme_constant_override("separation", HdMpStyle.px(14.0, s))
	_header_icon.custom_minimum_size = Vector2.ONE * (44.0 * s)
	HdMpStyle.apply_font(_title_lbl, font, HdMpStyle.px(30.0, s), Color.WHITE)
	if _room_code_lbl != null:
		HdMpStyle.apply_font(_room_code_lbl, font, HdMpStyle.px(17.0, s), Color("#4e2a00"))
	HdMpStyle.apply_font(_state_lbl, font, HdMpStyle.px(18.0, s), Color("#ffd54f"))
	_leave_btn.custom_minimum_size.x = 128.0 * s
	HdMpStyle.style_button(_leave_btn, false, font, HdMpStyle.px(18.0, s), 46.0 * s)

	HdMpStyle.style_button(_ready_btn, true, font, HdMpStyle.px(20.0, s), 48.0 * s)

	_right_panel.custom_minimum_size.x = minf(460.0 * s, maxf(320.0, size.x * 0.40))
	_right_panel.add_theme_stylebox_override(
		"panel",
		HdMpStyle.card_style(Color("#fffdf5"), Color("#e0a800"), HdMpStyle.px(16.0, s), maxi(2, HdMpStyle.px(2.0, s)), 20.0 * s, 16.0 * s),
	)
	_right_vbox.add_theme_constant_override("separation", HdMpStyle.px(12.0, s))
	HdMpStyle.apply_font(_level_header_lbl, font, HdMpStyle.px(22.0, s))
	_level_refresh_btn.custom_minimum_size.x = 92.0 * s
	HdMpStyle.style_button(_level_refresh_btn, false, font, HdMpStyle.px(16.0, s), 40.0 * s)
	HdMpStyle.apply_font(_selected_level_lbl, font, HdMpStyle.px(17.0, s), Color("#5d4037"))
	HdMpStyle.style_item_list(_level_list, font, HdMpStyle.px(17.0, s))
	HdMpStyle.apply_font(_rules_lbl, font, HdMpStyle.px(18.0, s))
	HdMpStyle.style_option_button(_rules_option, font, HdMpStyle.px(17.0, s), 44.0 * s)
	HdMpStyle.apply_font(_status_lbl, font, HdMpStyle.px(16.0, s), Color("#6b4a42"))
	HdMpStyle.style_button(_start_btn, true, font, HdMpStyle.px(21.0, s), 52.0 * s)

	for i: int in _slot_cards.size():
		var card: Dictionary = _slot_cards[i]
		var panel: PanelContainer = card["panel"] as PanelContainer
		panel.add_theme_stylebox_override(
			"panel",
			HdMpStyle.card_style(
				HdMpStyle.slot_tint(i),
				HdMpStyle.slot_color(i),
				HdMpStyle.px(14.0, s),
				maxi(2, HdMpStyle.px(2.0, s)),
				18.0 * s,
				14.0 * s,
			),
		)
		(card["vbox"] as VBoxContainer).add_theme_constant_override("separation", HdMpStyle.px(8.0, s))
		(card["icon"] as TextureRect).custom_minimum_size = Vector2.ONE * (48.0 * s)
		(card["ready_icon"] as TextureRect).custom_minimum_size = Vector2.ONE * (26.0 * s)
		(card["bar"] as ProgressBar).custom_minimum_size.y = 18.0 * s
		HdMpStyle.apply_font(card["name_lbl"] as Control, font, HdMpStyle.px(21.0, s))
		HdMpStyle.apply_font(card["host_badge"] as Control, font, HdMpStyle.px(15.0, s), Color("#c88400"))
		HdMpStyle.apply_font(card["char_lbl"] as Control, font, HdMpStyle.px(16.0, s), Color("#5d4037"))
		HdMpStyle.apply_font(card["ping_lbl"] as Control, font, HdMpStyle.px(16.0, s), Color("#5d4037"))
		HdMpStyle.apply_font(card["ready_lbl"] as Control, font, HdMpStyle.px(16.0, s), Color("#2e7d32"))
		HdMpStyle.apply_font(card["progress_lbl"] as Control, font, HdMpStyle.px(15.0, s), Color("#5d4037"))


func _on_local_char_selected(idx: int) -> void:
	var pname: String = HdNavigation.profile_name()
	if _local_slot >= 0:
		var raw_slots: Variant = _snapshot.get("slots", [])
		if raw_slots is Array:
			for s: Variant in raw_slots:
				if s is Dictionary and int(s.get("slot_index", -1)) == _local_slot:
					pname = str(s.get("player_name", pname))
	profile_changed.emit(pname, idx, _local_ready)


func _on_ready_toggled() -> void:
	_local_ready = not _local_ready
	_on_local_char_selected(0)


func _on_level_item_selected(idx: int) -> void:
	if idx >= 0 and idx < _level_entries.size():
		var entry: Dictionary = _level_entries[idx]
		level_selected.emit(str(entry.get("dir", "")), str(entry.get("file", "")))
