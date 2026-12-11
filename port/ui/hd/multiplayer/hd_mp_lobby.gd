class_name HdMpLobby
extends NativePanel
## Full-viewport multiplayer hub: LAN room browser, Listen host setup, and Direct IP connect.

signal host_requested(config: Dictionary)
signal connect_requested(address: String, port: int, player_name: String, character_id: int)

var _lan_rooms: Array[Dictionary] = []
var _main_vbox: VBoxContainer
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

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)

	_main_vbox = VBoxContainer.new()
	_main_vbox.add_theme_constant_override("separation", 12)
	margin.add_child(_main_vbox)

	_build_header(_main_vbox)
	_build_columns(_main_vbox)
	_build_direct_modal()


func _build_header(parent: VBoxContainer) -> void:
	var bar: HBoxContainer = HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	parent.add_child(bar)

	var icon: TextureRect = TextureRect.new()
	icon.texture = HdMpStyle.TEX_NETWORK_PLAY
	icon.custom_minimum_size = Vector2(40.0, 40.0)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bar.add_child(icon)

	var title_box: VBoxContainer = VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(title_box)

	_title_lbl = Label.new()
	_title_lbl.name = "LobbyTitleLabel"
	title_box.add_child(_title_lbl)

	_subtitle_lbl = Label.new()
	_subtitle_lbl.name = "LobbySubtitleLabel"
	title_box.add_child(_subtitle_lbl)

	_direct_open_btn = Button.new()
	_direct_open_btn.name = "DirectConnectButton"
	_direct_open_btn.pressed.connect(_open_direct_modal)
	bar.add_child(_direct_open_btn)

	_back_btn = Button.new()
	_back_btn.name = "BackButton"
	_back_btn.pressed.connect(func() -> void: dismissed.emit())
	bar.add_child(_back_btn)


func _build_columns(parent: VBoxContainer) -> void:
	var cols: HBoxContainer = HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 16)
	parent.add_child(cols)

	# Left column: LAN room browser
	var lan_panel: PanelContainer = PanelContainer.new()
	lan_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lan_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lan_panel.add_theme_stylebox_override("panel", HdMpStyle.card_style(Color("#f7f4e8"), Color("#d2cbb0"), 16, 2))
	cols.add_child(lan_panel)

	var lan_vbox: VBoxContainer = VBoxContainer.new()
	lan_vbox.add_theme_constant_override("separation", 8)
	lan_panel.add_child(lan_vbox)

	var lan_top: HBoxContainer = HBoxContainer.new()
	lan_top.add_theme_constant_override("separation", 8)
	lan_vbox.add_child(lan_top)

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
	lan_vbox.add_child(_lan_status_lbl)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lan_vbox.add_child(scroll)

	_lan_list_box = VBoxContainer.new()
	_lan_list_box.name = "LanListBox"
	_lan_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lan_list_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_lan_list_box)

	# Right column: Host setup
	var host_panel: PanelContainer = PanelContainer.new()
	host_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host_panel.add_theme_stylebox_override("panel", HdMpStyle.card_style(Color("#fffdf5"), Color("#e0a800"), 16, 2))
	cols.add_child(host_panel)

	var host_scroll: ScrollContainer = ScrollContainer.new()
	host_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host_panel.add_child(host_scroll)

	var host_vbox: VBoxContainer = VBoxContainer.new()
	host_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host_vbox.add_theme_constant_override("separation", 8)
	host_scroll.add_child(host_vbox)

	_host_header_lbl = Label.new()
	host_vbox.add_child(_host_header_lbl)

	_player_name_lbl = Label.new()
	_player_name_input = LineEdit.new()
	_player_name_input.name = "PlayerNameInput"
	_player_name_input.text = HdNavigation.profile_name()
	_add_field(host_vbox, _player_name_lbl, _player_name_input)

	_char_lbl = Label.new()
	_char_option = OptionButton.new()
	_char_option.name = "CharacterOption"
	for i: int in 4:
		_char_option.add_item("", i)
	_char_option.selected = clampi(int(G.config.character), 0, 3)
	_add_field(host_vbox, _char_lbl, _char_option)

	_room_name_lbl = Label.new()
	_room_name_input = LineEdit.new()
	_room_name_input.name = "RoomNameInput"
	_add_field(host_vbox, _room_name_lbl, _room_name_input)

	_port_lbl = Label.new()
	_port_input = LineEdit.new()
	_port_input.name = "PortInput"
	_port_input.text = str(NetSessionManager.DEFAULT_PORT)
	_add_field(host_vbox, _port_lbl, _port_input)

	_max_players_lbl = Label.new()
	_max_players_option = OptionButton.new()
	_max_players_option.name = "MaxPlayersOption"
	for count: int in [2, 3, 4]:
		_max_players_option.add_item(str(count), count)
	_max_players_option.selected = 2
	_add_field(host_vbox, _max_players_lbl, _max_players_option)

	_mode_lbl = Label.new()
	_mode_option = OptionButton.new()
	_mode_option.name = "ModeOption"
	_mode_option.add_item("", 0)
	_mode_option.add_item("", 1)
	_add_field(host_vbox, _mode_lbl, _mode_option)

	_lan_broadcast_check = CheckBox.new()
	_lan_broadcast_check.name = "LanBroadcastCheck"
	_lan_broadcast_check.button_pressed = true
	host_vbox.add_child(_lan_broadcast_check)

	_host_btn = Button.new()
	_host_btn.name = "HostRoomButton"
	_host_btn.pressed.connect(_on_host_pressed)
	host_vbox.add_child(_host_btn)


func _build_direct_modal() -> void:
	_direct_modal = PanelContainer.new()
	_direct_modal.name = "DirectConnectModal"
	_direct_modal.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_direct_modal.custom_minimum_size = Vector2(420.0, 290.0)
	_direct_modal.add_theme_stylebox_override("panel", HdMpStyle.card_style(Color("#fffdf5"), HdUiFonts.MAROON, 16, 3))
	_direct_modal.hide()
	add_child(_direct_modal)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	_direct_modal.add_child(vbox)

	_direct_title_lbl = Label.new()
	vbox.add_child(_direct_title_lbl)

	_direct_addr_lbl = Label.new()
	_direct_addr_input = LineEdit.new()
	_direct_addr_input.name = "DirectAddressInput"
	_direct_addr_input.text = "127.0.0.1"
	_add_field(vbox, _direct_addr_lbl, _direct_addr_input)

	_direct_port_lbl = Label.new()
	_direct_port_input = LineEdit.new()
	_direct_port_input.name = "DirectPortInput"
	_direct_port_input.text = str(NetSessionManager.DEFAULT_PORT)
	_add_field(vbox, _direct_port_lbl, _direct_port_input)

	_direct_err_lbl = Label.new()
	_direct_err_lbl.name = "DirectErrorLabel"
	_direct_err_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_direct_err_lbl.hide()
	vbox.add_child(_direct_err_lbl)

	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 10)
	vbox.add_child(row)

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
	row.add_theme_constant_override("separation", 10)
	label.custom_minimum_size = Vector2(130.0, 0.0)
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	row.add_child(field)
	parent.add_child(row)


func _refresh_lobby_locale() -> void:
	if _title_lbl == null:
		return
	var font: Font = HdUiFonts.for_locale()
	_title_lbl.text = Locale.tr_key(&"mp.lobby.title")
	HdMpStyle.apply_font(_title_lbl, font, 24, Color.WHITE)
	_subtitle_lbl.text = Locale.tr_key(&"mp.lobby.subtitle")
	HdMpStyle.apply_font(_subtitle_lbl, font, 14, Color("#dce8ff"))
	_direct_open_btn.text = Locale.tr_key(&"mp.lobby.direct_connect")
	HdMpStyle.style_button(_direct_open_btn, false, font, 15)
	_back_btn.text = Locale.tr_key(&"common.back")
	HdMpStyle.style_button(_back_btn, false, font, 15)

	_lan_header_lbl.text = Locale.tr_key(&"mp.lobby.tab_lan")
	HdMpStyle.apply_font(_lan_header_lbl, font, 19)
	_lan_refresh_btn.text = Locale.tr_key(&"mp.lobby.refresh")
	HdMpStyle.style_button(_lan_refresh_btn, false, font, 14)
	HdMpStyle.apply_font(_lan_status_lbl, font, 14, Color("#6b4a42"))

	_host_header_lbl.text = Locale.tr_key(&"mp.lobby.tab_host")
	HdMpStyle.apply_font(_host_header_lbl, font, 19)
	_player_name_lbl.text = Locale.tr_key(&"mp.lobby.player_name")
	_player_name_input.placeholder_text = Locale.tr_key(&"mp.lobby.player_name_placeholder")
	_char_lbl.text = Locale.tr_key(&"mp.lobby.character")
	for i: int in 4:
		_char_option.set_item_text(i, HdMpStyle.character_name(i))
	_room_name_lbl.text = Locale.tr_key(&"mp.lobby.room_name")
	_room_name_input.placeholder_text = Locale.tr_key(&"mp.lobby.room_name_placeholder")
	_port_lbl.text = Locale.tr_key(&"mp.lobby.port")
	_max_players_lbl.text = Locale.tr_key(&"mp.lobby.max_players")
	_mode_lbl.text = Locale.tr_key(&"mp.lobby.mode")
	_mode_option.set_item_text(0, Locale.tr_key(&"mp.mode.smb1_versus"))
	_mode_option.set_item_text(1, Locale.tr_key(&"mp.mode.online_coop"))
	_lan_broadcast_check.text = Locale.tr_key(&"mp.lobby.lan_broadcast")
	_lan_broadcast_check.add_theme_font_override("font", font)
	_lan_broadcast_check.add_theme_color_override("font_color", HdUiFonts.MAROON)
	_host_btn.text = Locale.tr_key(&"mp.lobby.host_button")
	HdMpStyle.style_button(_host_btn, true, font, 16)

	for lbl: Label in [_player_name_lbl, _char_lbl, _room_name_lbl, _port_lbl, _max_players_lbl, _mode_lbl]:
		HdMpStyle.apply_font(lbl, font, 14)
	for ctrl: Control in [
		_player_name_input, _char_option, _room_name_input, _port_input, _max_players_option, _mode_option,
	]:
		ctrl.add_theme_font_override("font", font)

	_direct_title_lbl.text = Locale.tr_key(&"mp.lobby.direct_title")
	HdMpStyle.apply_font(_direct_title_lbl, font, 20)
	_direct_addr_lbl.text = Locale.tr_key(&"mp.lobby.address")
	_direct_addr_input.placeholder_text = Locale.tr_key(&"mp.lobby.address_placeholder")
	_direct_port_lbl.text = Locale.tr_key(&"mp.lobby.port")
	HdMpStyle.apply_font(_direct_addr_lbl, font, 14)
	HdMpStyle.apply_font(_direct_port_lbl, font, 14)
	HdMpStyle.apply_font(_direct_err_lbl, font, 13, Color("#c62828"))
	_direct_cancel_btn.text = Locale.tr_key(&"common.cancel")
	HdMpStyle.style_button(_direct_cancel_btn, false, font, 14)
	_direct_confirm_btn.text = Locale.tr_key(&"mp.lobby.connect")
	HdMpStyle.style_button(_direct_confirm_btn, true, font, 14)
	_rebuild_lan_list()


func _rebuild_lan_list() -> void:
	if _lan_list_box == null:
		return
	for child: Node in _lan_list_box.get_children():
		child.queue_free()
	var font: Font = HdUiFonts.for_locale()
	if _lan_rooms.is_empty():
		_lan_status_lbl.text = Locale.tr_key(&"mp.lobby.lan_empty")
		return
	_lan_status_lbl.text = Locale.tr_key(&"mp.lobby.lan_scanning")
	for idx: int in _lan_rooms.size():
		var room: Dictionary = _lan_rooms[idx]
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", HdMpStyle.card_style(Color.WHITE, Color("#c8bfa4"), 10, 1))
		_lan_list_box.add_child(card)
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)

		var title: Label = Label.new()
		var is_ded: bool = bool(room.get("is_dedicated", false))
		var kind_key: StringName = &"mp.lobby.lan_dedicated" if is_ded else &"mp.lobby.lan_listen"
		title.text = "%s [%s]" % [str(room.get("room_name", "Room")), Locale.tr_key(kind_key)]
		HdMpStyle.apply_font(title, font, 15)
		info.add_child(title)

		var meta: Label = Label.new()
		var players_txt: String = Locale.tr_key(&"mp.lobby.lan_players") % [
			int(room.get("player_count", 0)), int(room.get("max_players", 4)),
		]
		var lvl: String = str(room.get("level_title", ""))
		var lvl_part: String = " · %s" % lvl if not lvl.is_empty() else ""
		meta.text = "%s · %s%s" % [players_txt, str(room.get("address", "")), lvl_part]
		HdMpStyle.apply_font(meta, font, 13, Color("#6b4a42"))
		info.add_child(meta)

		var join_btn: Button = Button.new()
		join_btn.name = "JoinLanButton_%d" % idx
		join_btn.text = Locale.tr_key(&"mp.lobby.join")
		HdMpStyle.style_button(join_btn, true, font, 14)
		var addr: String = str(room.get("address", "127.0.0.1"))
		var port_num: int = int(room.get("game_port", NetSessionManager.DEFAULT_PORT))
		join_btn.pressed.connect(func() -> void:
			connect_requested.emit(addr, port_num, _player_name(), _char_option.selected)
		)
		row.add_child(join_btn)


func _open_direct_modal() -> void:
	show_direct_connect_error("")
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
		"host_character": _char_option.selected,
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
	connect_requested.emit(addr, port_num, _player_name(), _char_option.selected)


func _player_name() -> String:
	var raw: String = _player_name_input.text.strip_edges()
	return raw if not raw.is_empty() else HdNavigation.profile_name()
