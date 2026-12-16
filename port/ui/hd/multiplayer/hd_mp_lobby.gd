class_name HdMpLobby
extends NativePanel
## Full-viewport multiplayer hub: LAN room browser, Listen host setup, and Direct IP connect.

signal host_requested(config: Dictionary)
signal connect_requested(address: String, port: int, player_name: String, character_id: int)

var _lan_rooms: Array[Dictionary] = []
var _outer_margin: MarginContainer
var _main_vbox: VBoxContainer
var _top_header_bar: HBoxContainer
var _header_icon: TextureRect
var _cols: HBoxContainer
var _lan_panel: PanelContainer
var _lan_vbox: VBoxContainer
var _host_panel: PanelContainer
var _host_vbox: VBoxContainer
var _field_labels: Array[Label] = []
var _title_lbl: Label
var _subtitle_lbl: Label
var _back_btn: Button
var _direct_open_btn: Button
var _lan_header_lbl: Label
var _lan_refresh_btn: Button
var _lan_status_lbl: Label
var _lan_list_box: VBoxContainer
var _host_header_lbl: Label
var _player_name_lbl: Label
var _player_name_input: LineEdit
var _char_lbl: Label
var _char_option: OptionButton
var _room_name_lbl: Label
var _room_name_input: LineEdit
var _port_lbl: Label
var _port_input: LineEdit
var _max_players_lbl: Label
var _max_players_option: OptionButton
var _mode_lbl: Label
var _mode_option: OptionButton
var _lan_broadcast_check: CheckBox
var _host_btn: Button
var _direct_modal: PanelContainer
var _direct_vbox: VBoxContainer
var _direct_title_lbl: Label
var _direct_addr_lbl: Label
var _direct_addr_input: LineEdit
var _direct_port_lbl: Label
var _direct_port_input: LineEdit
var _direct_err_lbl: Label
var _direct_cancel_btn: Button
var _direct_confirm_btn: Button


func is_full_viewport() -> bool:
	return true


func _ready() -> void:
	super._ready()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_build_lobby_ui()
	resized.connect(_apply_responsive_layout)
	_refresh_lobby_locale()
	set_lan_rooms([])
	_host_btn.grab_focus()


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		accept_event()
		if _direct_modal != null and _direct_modal.visible:
			_close_direct_modal()
		else:
			dismissed.emit()


func set_lan_rooms(rooms: Array[Dictionary]) -> void:
	_lan_rooms = rooms.duplicate(true)
	_rebuild_lan_list()


func show_direct_connect_error(message: String) -> void:
	if _direct_err_lbl == null:
		return
	_direct_err_lbl.text = message
	_direct_err_lbl.visible = not message.is_empty()


func _refresh_locale() -> void:
	super._refresh_locale()
	_refresh_lobby_locale()


func _build_lobby_ui() -> void:
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = Color("#203a68")
	add_theme_stylebox_override("panel", bg)

	_outer_margin = MarginContainer.new()
	_outer_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_outer_margin)

	_main_vbox = VBoxContainer.new()
	_outer_margin.add_child(_main_vbox)

	_build_header(_main_vbox)
	_build_columns(_main_vbox)
	_build_direct_modal()


func _build_header(parent: VBoxContainer) -> void:
	_top_header_bar = HBoxContainer.new()
	parent.add_child(_top_header_bar)

	_header_icon = TextureRect.new()
	_header_icon.texture = HdMpStyle.TEX_NETWORK_PLAY
	_header_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_header_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_top_header_bar.add_child(_header_icon)

	var title_box: VBoxContainer = VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 2)
	_top_header_bar.add_child(title_box)

	_title_lbl = Label.new()
	_title_lbl.name = "LobbyTitleLabel"
	title_box.add_child(_title_lbl)

	_subtitle_lbl = Label.new()
	_subtitle_lbl.name = "LobbySubtitleLabel"
	title_box.add_child(_subtitle_lbl)

	_direct_open_btn = Button.new()
	_direct_open_btn.name = "DirectConnectButton"
	_direct_open_btn.pressed.connect(_open_direct_modal)
	_top_header_bar.add_child(_direct_open_btn)

	_back_btn = Button.new()
	_back_btn.name = "BackButton"
	_back_btn.pressed.connect(func() -> void: dismissed.emit())
	_top_header_bar.add_child(_back_btn)


func _build_columns(parent: VBoxContainer) -> void:
	_cols = HBoxContainer.new()
	_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(_cols)

	# Left column: LAN room browser
	_lan_panel = PanelContainer.new()
	_lan_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lan_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cols.add_child(_lan_panel)

	_lan_vbox = VBoxContainer.new()
	_lan_panel.add_child(_lan_vbox)

	var lan_top: HBoxContainer = HBoxContainer.new()
	lan_top.add_theme_constant_override("separation", 10)
	_lan_vbox.add_child(lan_top)

	_lan_header_lbl = Label.new()
	_lan_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lan_top.add_child(_lan_header_lbl)

	_lan_refresh_btn = Button.new()
	_lan_refresh_btn.name = "RefreshLanButton"
	_lan_refresh_btn.pressed.connect(_rebuild_lan_list)
	lan_top.add_child(_lan_refresh_btn)

	_lan_status_lbl = Label.new()
	_lan_status_lbl.name = "LanStatusLabel"
	_lan_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lan_vbox.add_child(_lan_status_lbl)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lan_vbox.add_child(scroll)

	_lan_list_box = VBoxContainer.new()
	_lan_list_box.name = "LanListBox"
	_lan_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lan_list_box.add_theme_constant_override("separation", 10)
	scroll.add_child(_lan_list_box)

	# Right column: Host setup
	_host_panel = PanelContainer.new()
	_host_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_host_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cols.add_child(_host_panel)

	var host_scroll: ScrollContainer = ScrollContainer.new()
	host_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_host_panel.add_child(host_scroll)

	_host_vbox = VBoxContainer.new()
	_host_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host_scroll.add_child(_host_vbox)

	_host_header_lbl = Label.new()
	_host_vbox.add_child(_host_header_lbl)

	_player_name_lbl = Label.new()
	_player_name_input = LineEdit.new()
	_player_name_input.name = "PlayerNameInput"
	_player_name_input.text = HdNavigation.profile_name()
	_add_field(_host_vbox, _player_name_lbl, _player_name_input)

	_room_name_lbl = Label.new()
	_room_name_input = LineEdit.new()
	_room_name_input.name = "RoomNameInput"
	_add_field(_host_vbox, _room_name_lbl, _room_name_input)

	_port_lbl = Label.new()
	_port_input = LineEdit.new()
	_port_input.name = "PortInput"
	_port_input.text = str(NetSessionManager.DEFAULT_PORT)
	_add_field(_host_vbox, _port_lbl, _port_input)

	_max_players_lbl = Label.new()
	_max_players_option = OptionButton.new()
	_max_players_option.name = "MaxPlayersOption"
	for count: int in [2, 3, 4]:
		_max_players_option.add_item(str(count), count)
	_max_players_option.selected = 2
	_add_field(_host_vbox, _max_players_lbl, _max_players_option)

	_mode_lbl = Label.new()
	_mode_option = OptionButton.new()
	_mode_option.name = "ModeOption"
	_mode_option.add_item("", 0)
	_mode_option.add_item("", 1)
	_add_field(_host_vbox, _mode_lbl, _mode_option)

	_lan_broadcast_check = CheckBox.new()
	_lan_broadcast_check.name = "LanBroadcastCheck"
	_lan_broadcast_check.button_pressed = true
	_host_vbox.add_child(_lan_broadcast_check)

	_host_btn = Button.new()
	_host_btn.name = "HostRoomButton"
	_host_btn.pressed.connect(_on_host_pressed)
	_host_vbox.add_child(_host_btn)


func _build_direct_modal() -> void:
	_direct_modal = PanelContainer.new()
	_direct_modal.name = "DirectConnectModal"
	_direct_modal.hide()
	add_child(_direct_modal)

	_direct_vbox = VBoxContainer.new()
	_direct_modal.add_child(_direct_vbox)

	_direct_title_lbl = Label.new()
	_direct_vbox.add_child(_direct_title_lbl)

	_direct_addr_lbl = Label.new()
	_direct_addr_input = LineEdit.new()
	_direct_addr_input.name = "DirectAddressInput"
	_direct_addr_input.text = "127.0.0.1"
	_add_field(_direct_vbox, _direct_addr_lbl, _direct_addr_input)

	_direct_port_lbl = Label.new()
	_direct_port_input = LineEdit.new()
	_direct_port_input.name = "DirectPortInput"
	_direct_port_input.text = str(NetSessionManager.DEFAULT_PORT)
	_add_field(_direct_vbox, _direct_port_lbl, _direct_port_input)

	_direct_err_lbl = Label.new()
	_direct_err_lbl.name = "DirectErrorLabel"
	_direct_err_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_direct_err_lbl.hide()
	_direct_vbox.add_child(_direct_err_lbl)

	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 12)
	_direct_vbox.add_child(row)

	_direct_cancel_btn = Button.new()
	_direct_cancel_btn.name = "DirectCancelButton"
	_direct_cancel_btn.pressed.connect(_close_direct_modal)
	row.add_child(_direct_cancel_btn)

	_direct_confirm_btn = Button.new()
	_direct_confirm_btn.name = "DirectConfirmButton"
	_direct_confirm_btn.pressed.connect(_on_direct_confirm)
	row.add_child(_direct_confirm_btn)


func _add_field(parent: VBoxContainer, label: Label, field: Control) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	row.add_child(field)
	parent.add_child(row)
	_field_labels.append(label)


func _refresh_lobby_locale() -> void:
	if _title_lbl == null:
		return
	_title_lbl.text = Locale.tr_key(&"mp.lobby.title")
	_subtitle_lbl.text = Locale.tr_key(&"mp.lobby.subtitle")
	_direct_open_btn.text = Locale.tr_key(&"mp.lobby.direct_connect")
	_back_btn.text = Locale.tr_key(&"common.back")

	_lan_header_lbl.text = Locale.tr_key(&"mp.lobby.tab_lan")
	_lan_refresh_btn.text = Locale.tr_key(&"mp.lobby.refresh")

	_host_header_lbl.text = Locale.tr_key(&"mp.lobby.tab_host")
	_player_name_lbl.text = Locale.tr_key(&"mp.lobby.player_name")
	_player_name_input.placeholder_text = Locale.tr_key(&"mp.lobby.player_name_placeholder")
	_room_name_lbl.text = Locale.tr_key(&"mp.lobby.room_name")
	_room_name_input.placeholder_text = Locale.tr_key(&"mp.lobby.room_name_placeholder")
	_port_lbl.text = Locale.tr_key(&"mp.lobby.port")
	_max_players_lbl.text = Locale.tr_key(&"mp.lobby.max_players")
	_mode_lbl.text = Locale.tr_key(&"mp.lobby.mode")
	_mode_option.set_item_text(0, Locale.tr_key(&"mp.mode.smb1_versus"))
	_mode_option.set_item_text(1, Locale.tr_key(&"mp.mode.online_coop"))
	_lan_broadcast_check.text = Locale.tr_key(&"mp.lobby.lan_broadcast")
	_host_btn.text = Locale.tr_key(&"mp.lobby.host_button")

	_direct_title_lbl.text = Locale.tr_key(&"mp.lobby.direct_title")
	_direct_addr_lbl.text = Locale.tr_key(&"mp.lobby.address")
	_direct_addr_input.placeholder_text = Locale.tr_key(&"mp.lobby.address_placeholder")
	_direct_port_lbl.text = Locale.tr_key(&"mp.lobby.port")
	_direct_cancel_btn.text = Locale.tr_key(&"common.cancel")
	_direct_confirm_btn.text = Locale.tr_key(&"mp.lobby.connect")

	_apply_responsive_layout()
	_rebuild_lan_list()


func _apply_responsive_layout() -> void:
	if _outer_margin == null:
		return
	var s: float = HdMpStyle.ui_scale(self)
	var font: Font = HdUiFonts.for_locale()
	var pad_h: int = HdMpStyle.px(32.0, s)
	var pad_v: int = HdMpStyle.px(22.0, s)
	_outer_margin.add_theme_constant_override("margin_left", pad_h)
	_outer_margin.add_theme_constant_override("margin_right", pad_h)
	_outer_margin.add_theme_constant_override("margin_top", pad_v)
	_outer_margin.add_theme_constant_override("margin_bottom", pad_v)
	_main_vbox.add_theme_constant_override("separation", HdMpStyle.px(16.0, s))
	_cols.add_theme_constant_override("separation", HdMpStyle.px(24.0, s))

	_top_header_bar.add_theme_constant_override("separation", HdMpStyle.px(16.0, s))
	_header_icon.custom_minimum_size = Vector2(116.0, 38.0) * s
	HdMpStyle.apply_font(_title_lbl, font, HdMpStyle.px(30.0, s), Color.WHITE)
	HdMpStyle.apply_font(_subtitle_lbl, font, HdMpStyle.px(16.0, s), Color("#dce8ff"))
	var hdr_btn_h: float = 46.0 * s
	_direct_open_btn.custom_minimum_size.x = 128.0 * s
	_back_btn.custom_minimum_size.x = 116.0 * s
	HdMpStyle.style_button(_direct_open_btn, false, font, HdMpStyle.px(18.0, s), hdr_btn_h)
	HdMpStyle.style_button(_back_btn, false, font, HdMpStyle.px(18.0, s), hdr_btn_h)

	var card_radius: int = HdMpStyle.px(16.0, s)
	var card_border: int = maxi(2, HdMpStyle.px(2.0, s))
	var card_pad_h: float = 22.0 * s
	var card_pad_v: float = 18.0 * s
	_lan_panel.add_theme_stylebox_override(
		"panel", HdMpStyle.card_style(Color("#f7f4e8"), Color("#d2cbb0"), card_radius, card_border, card_pad_h, card_pad_v)
	)
	_host_panel.add_theme_stylebox_override(
		"panel", HdMpStyle.card_style(Color("#fffdf5"), Color("#e0a800"), card_radius, card_border, card_pad_h, card_pad_v)
	)
	_lan_vbox.add_theme_constant_override("separation", HdMpStyle.px(12.0, s))
	_host_vbox.add_theme_constant_override("separation", HdMpStyle.px(14.0, s))

	HdMpStyle.apply_font(_lan_header_lbl, font, HdMpStyle.px(24.0, s))
	_lan_refresh_btn.custom_minimum_size.x = 96.0 * s
	HdMpStyle.style_button(_lan_refresh_btn, false, font, HdMpStyle.px(16.0, s), 40.0 * s)
	HdMpStyle.apply_font(_lan_status_lbl, font, HdMpStyle.px(17.0, s), Color("#6b4a42"))
	_lan_list_box.add_theme_constant_override("separation", HdMpStyle.px(12.0, s))

	HdMpStyle.apply_font(_host_header_lbl, font, HdMpStyle.px(24.0, s))
	var lbl_w: float = 156.0 * s
	var lbl_sz: int = HdMpStyle.px(18.0, s)
	for lbl: Label in _field_labels:
		lbl.custom_minimum_size.x = lbl_w
		HdMpStyle.apply_font(lbl, font, lbl_sz)

	var field_h: float = 44.0 * s
	var field_sz: int = HdMpStyle.px(18.0, s)
	for edit: LineEdit in [_player_name_input, _room_name_input, _port_input, _direct_addr_input, _direct_port_input]:
		HdMpStyle.style_line_edit(edit, font, field_sz, field_h)
	for opt: OptionButton in [_max_players_option, _mode_option]:
		HdMpStyle.style_option_button(opt, font, field_sz, field_h)

	HdMpStyle.style_checkbox(_lan_broadcast_check, font, HdMpStyle.px(18.0, s), 40.0 * s)
	HdMpStyle.style_button(_host_btn, true, font, HdMpStyle.px(21.0, s), 54.0 * s)

	# Direct connect modal sizing & typography
	_direct_modal.add_theme_stylebox_override(
		"panel", HdMpStyle.card_style(Color("#fffdf5"), HdUiFonts.MAROON, card_radius, maxi(3, HdMpStyle.px(3.0, s)), 24.0 * s, 20.0 * s)
	)
	_direct_vbox.add_theme_constant_override("separation", HdMpStyle.px(14.0, s))
	HdMpStyle.apply_font(_direct_title_lbl, font, HdMpStyle.px(24.0, s))
	_direct_addr_lbl.custom_minimum_size.x = 130.0 * s
	_direct_port_lbl.custom_minimum_size.x = 130.0 * s
	HdMpStyle.apply_font(_direct_err_lbl, font, HdMpStyle.px(16.0, s), Color("#c62828"))
	HdMpStyle.style_button(_direct_cancel_btn, false, font, HdMpStyle.px(17.0, s), 44.0 * s)
	HdMpStyle.style_button(_direct_confirm_btn, true, font, HdMpStyle.px(17.0, s), 44.0 * s)
	var modal_size: Vector2 = Vector2(
		minf(560.0 * s, maxf(380.0, size.x - 48.0)),
		minf(360.0 * s, maxf(260.0, size.y - 48.0)),
	)
	_direct_modal.size = modal_size
	_direct_modal.position = (size - modal_size) * 0.5


func _rebuild_lan_list() -> void:
	if _lan_list_box == null:
		return
	for child: Node in _lan_list_box.get_children():
		child.queue_free()
	var s: float = HdMpStyle.ui_scale(self)
	var font: Font = HdUiFonts.for_locale()
	if _lan_rooms.is_empty():
		_lan_status_lbl.text = Locale.tr_key(&"mp.lobby.lan_empty")
		return
	_lan_status_lbl.text = Locale.tr_key(&"mp.lobby.lan_scanning")
	for idx: int in _lan_rooms.size():
		var room: Dictionary = _lan_rooms[idx]
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override(
			"panel", HdMpStyle.card_style(Color.WHITE, Color("#c8bfa4"), HdMpStyle.px(12.0, s), 2, 18.0 * s, 14.0 * s)
		)
		_lan_list_box.add_child(card)
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", HdMpStyle.px(12.0, s))
		card.add_child(row)

		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", HdMpStyle.px(4.0, s))
		row.add_child(info)

		var title: Label = Label.new()
		var is_ded: bool = bool(room.get("is_dedicated", false))
		var kind_key: StringName = &"mp.lobby.lan_dedicated" if is_ded else &"mp.lobby.lan_listen"
		title.text = "%s [%s]" % [str(room.get("room_name", "Room")), Locale.tr_key(kind_key)]
		HdMpStyle.apply_font(title, font, HdMpStyle.px(20.0, s))
		info.add_child(title)

		var meta: Label = Label.new()
		var players_txt: String = Locale.tr_key(&"mp.lobby.lan_players") % [
			int(room.get("player_count", 0)), int(room.get("max_players", 4)),
		]
		var lvl: String = str(room.get("level_title", ""))
		var lvl_part: String = " · %s" % lvl if not lvl.is_empty() else ""
		meta.text = "%s · %s%s" % [players_txt, str(room.get("address", "")), lvl_part]
		HdMpStyle.apply_font(meta, font, HdMpStyle.px(16.0, s), Color("#6b4a42"))
		info.add_child(meta)

		var join_btn: Button = Button.new()
		join_btn.name = "JoinLanButton_%d" % idx
		join_btn.text = Locale.tr_key(&"mp.lobby.join")
		join_btn.custom_minimum_size.x = 104.0 * s
		HdMpStyle.style_button(join_btn, true, font, HdMpStyle.px(17.0, s), 44.0 * s)
		var addr: String = str(room.get("address", "127.0.0.1"))
		var port_num: int = int(room.get("game_port", NetSessionManager.DEFAULT_PORT))
		join_btn.pressed.connect(func() -> void:
			connect_requested.emit(addr, port_num, _player_name(), 0)
		)
		row.add_child(join_btn)


func _open_direct_modal() -> void:
	show_direct_connect_error("")
	_apply_responsive_layout()
	_direct_modal.show()
	_direct_addr_input.grab_focus()


func _close_direct_modal() -> void:
	_direct_modal.hide()
	_direct_open_btn.grab_focus()


func _on_host_pressed() -> void:
	var port_num: int = clampi(int(_port_input.text.strip_edges()), 1, 65535)
	if _port_input.text.strip_edges().is_empty() or not _port_input.text.strip_edges().is_valid_int():
		port_num = NetSessionManager.DEFAULT_PORT
	var rname: String = _room_name_input.text.strip_edges()
	if rname.is_empty():
		rname = Locale.tr_key(&"mp.lobby.room_name_placeholder")
	var profile_id: String = "online_coop" if _mode_option.selected == 1 else "smb1_versus"
	host_requested.emit({
		"room_name": rname,
		"port": port_num,
		"max_players": _max_players_option.get_selected_id(),
		"game_mode": profile_id,
		"rules_profile": profile_id,
		"host_name": _player_name(),
		"host_character": 0,
		"enable_lan_beacon": _lan_broadcast_check.button_pressed,
	})


func _on_direct_confirm() -> void:
	var addr: String = _direct_addr_input.text.strip_edges()
	if addr.is_empty():
		show_direct_connect_error(Locale.tr_key(&"mp.lobby.invalid_address"))
		return
	var port_text: String = _direct_port_input.text.strip_edges()
	if not port_text.is_valid_int():
		show_direct_connect_error(Locale.tr_key(&"mp.lobby.invalid_port"))
		return
	var port_num: int = int(port_text)
	if port_num < 1 or port_num > 65535:
		show_direct_connect_error(Locale.tr_key(&"mp.lobby.invalid_port"))
		return
	show_direct_connect_error("")
	connect_requested.emit(addr, port_num, _player_name(), 0)


func _player_name() -> String:
	var raw: String = _player_name_input.text.strip_edges()
	return raw if not raw.is_empty() else HdNavigation.profile_name()
