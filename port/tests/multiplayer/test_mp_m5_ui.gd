extends Node

const SAMPLE_LEVEL_NAME: String = "m5-ui-smoke.smmne.json"

var _failures: int = 0
var _harness: MpTestHarness
var _lan_broadcaster: LanDiscovery
var _lan_listener: LanDiscovery


func _ready() -> void:
	GM.auto_tick = false
	get_window().size = Vector2i(1152, 648)
	NativeUI.enabled_for_tests = true
	G.config.language = float(Locale.ENGLISH)
	GM.game_start(A.rm_logo)
	GM.directory_create(G.editor.levels_directory)
	await _sync_frames()

	await _test_lobby_and_lan_browser()
	await _test_room_transfer_countdown_and_hud()
	await _test_non_freezing_pause_and_results()
	await _test_android_touch_and_safe_area()

	await _cleanup_all()
	print("M5 multiplayer UI tests: %d failed" % _failures)
	await GM._quit_for_test(1 if _failures > 0 else 0)


func _test_lobby_and_lan_browser() -> void:
	_check(NativeUI.show_multiplayer_lobby(), "show_multiplayer_lobby opens HdMpLobby")
	await _sync_frames()
	var lobby: HdMpLobby = _find_panel("HdMpLobby") as HdMpLobby
	_check(lobby != null and lobby.is_visible_in_tree(), "HdMpLobby is visible")
	if lobby == null:
		return

	_lan_broadcaster = LanDiscovery.new()
	_lan_listener = LanDiscovery.new()
	var d_port: int = 19325
	_check(_lan_listener.start_listening(d_port, "127.0.0.1") == OK, "LAN listener binds loopback port")
	var b_err: Error = _lan_broadcaster.start_broadcasting({
		"room_id": "m5_room_01",
		"room_name": "M5 Test Room",
		"player_count": 1,
		"max_players": 4,
		"game_mode": "smb1_versus",
		"level_title": "1-1 M5",
		"game_port": 19324,
		"is_dedicated": false,
		"host_name": "HostM5",
	}, d_port, "127.0.0.1", 0.05)
	_check(b_err == OK, "LAN broadcaster starts")

	for _i: int in 20:
		_lan_broadcaster.poll(0.05)
		_lan_listener.poll(0.05)
		if not _lan_listener.get_rooms().is_empty():
			break
		OS.delay_msec(5)
	lobby.set_lan_rooms(_lan_listener.get_rooms())
	await _sync_frames()
	var lan_list: VBoxContainer = lobby.find_child("LanListBox", true, false) as VBoxContainer
	_check(lan_list != null and lan_list.get_child_count() == 1, "LAN browser renders discovered room")

	# Direct connect validation
	(lobby.find_child("DirectConnectButton", true, false) as BaseButton).pressed.emit()
	await _sync_frames()
	(lobby.find_child("DirectAddressInput", true, false) as LineEdit).text = ""
	(lobby.find_child("DirectConfirmButton", true, false) as BaseButton).pressed.emit()
	await _sync_frames()
	var err_lbl: Label = lobby.find_child("DirectErrorLabel", true, false) as Label
	_check(err_lbl != null and err_lbl.visible, "Direct Connect validates empty server address")

	NativeUI.close_panels()
	_lan_broadcaster.dispose()
	_lan_broadcaster = null
	_lan_listener.dispose()
	_lan_listener = null
	await _sync_frames()


func _test_room_transfer_countdown_and_hud() -> void:
	_check(_prepare_sample_level(), "Prepared sample .smmne.json level for M5 room test")
	_harness = MpTestHarness.new()
	_check(_harness.start_listen_host(4, {"countdown_duration_sec": 0.25}) == OK, "Listen host starts")
	var client: NetSessionManager = _harness.add_client("GuestM5", 1)
	_check(
		_harness.wait_until(func() -> bool: return _harness.host.get_connected_player_count() == 2, 200),
		"Guest connects to listen host"
	)

	NativeUI.mp_controller.auto_poll = false
	NativeUI.mp_controller.attach_session(_harness.host, false)
	await _sync_frames()

	var room: HdMpRoom = _find_panel("HdMpRoom") as HdMpRoom
	_check(room != null and room.is_visible_in_tree(), "LOBBY attaches HdMpRoom")
	if room == null:
		return
	var slot1_name: Label = room.find_child("SlotCard1", true, false).find_child("SlotNameLabel", true, false) as Label
	_check(slot1_name != null and slot1_name.text.contains("GuestM5"), "Room slot card shows connected guest")

	# Host selects level and starts match
	var err_msg: String = _harness.host.select_level_file(G.editor.levels_directory, SAMPLE_LEVEL_NAME)
	_check(err_msg.is_empty(), "Host selects level file cleanly")
	await _sync_frames()
	var start_btn: Button = room.find_child("StartMatchButton", true, false) as Button
	_check(start_btn != null and not start_btn.disabled, "StartMatchButton enables once level is selected")
	_harness.host.auto_start_countdown = false
	start_btn.pressed.emit()
	var is_synced: Callable = func() -> bool:
		var s1: PeerSlot = _harness.host.get_slot(1)
		return s1 != null and s1.level_synced
	_check(_harness.wait_until(is_synced, 300), "Peer completes level transfer to 100%")
	await _sync_frames()

	_check(_harness.host.start_countdown() == OK, "Countdown starts")
	await _sync_frames()
	var cd: HdMpCountdown = NativeUI.hd_ui.get_multiplayer_overlay() as HdMpCountdown
	_check(cd != null and cd.is_visible_in_tree(), "HdMpCountdown mounts on Layer 18 during COUNTDOWN")
	if cd != null:
		var cd_num: Label = cd.find_child("CountdownNumberLabel", true, false) as Label
		_check(cd_num != null and cd_num.text == "1", "Countdown renders remaining digit")

	_check(
		_harness.wait_until(func() -> bool: return _harness.host.state == NetSessionManager.State.IN_MATCH, 200),
		"Countdown transitions to IN_MATCH"
	)
	await _sync_frames()
	var hud: HdMpHud = NativeUI.hd_ui.get_multiplayer_overlay() as HdMpHud
	_check(hud != null and hud.is_visible_in_tree(), "HdMpHud mounts on Layer 18 during IN_MATCH")
	if hud == null:
		return

	var rules: MatchRoomState = _harness.host.start_match_rules(MultiplayerRulesConfig.smb1_versus_default(), 300)
	rules.ownership.grant_key(0)
	rules.ownership.grant_key(0)
	rules.ownership.goal_qualified_slot = 0
	var ps0: PlayerSessionState = rules.get_player(0)
	ps0.lives_active = true
	ps0.lives_remaining = 5
	_harness.host.sync_match_hud_state()
	await _sync_frames()

	var slot0_chip: Control = hud.find_child("HudSlot0", true, false) as Control
	var key_box: Control = slot0_chip.find_child("KeyBox", true, false) as Control
	var flag_badge: Control = slot0_chip.find_child("BlackFlagBadge", true, false) as Control
	var lives_lbl: Label = slot0_chip.find_child("LivesLabel", true, false) as Label
	var lives_banner: Label = hud.find_child("LivesActiveBanner", true, false) as Label
	_check(key_box.visible and flag_badge.visible, "HUD shows slot keys and black flag badge")
	_check(lives_lbl.visible and lives_lbl.text.contains("5") and lives_banner.visible, "HUD shows active lives limit")

	# Off-screen pointers test: P0 inside screen, P1 far right off-screen
	hud.update_offscreen_pointers({0: Vector2(100.0, 100.0), 1: Vector2(900.0, 120.0)}, Vector2.ZERO, 0,
		_harness.host.build_match_hud_snapshot())
	var ptr0: Control = hud.find_child("OffscreenPointer0", true, false) as Control
	var ptr1: Control = hud.find_child("OffscreenPointer1", true, false) as Control
	_check(not ptr0.visible and ptr1.visible, "Off-screen pointer hides local player and shows off-screen opponent")

	# 5-locale live switching
	for lang_idx: int in 5:
		G.config.language = float(lang_idx)
		await _sync_frames()
		_check(not lives_banner.text.is_empty(), "HUD lives banner non-empty in locale %d" % lang_idx)
	G.config.language = float(Locale.ENGLISH)
	await _sync_frames()
	_check(client != null, "Client handle valid")


func _test_non_freezing_pause_and_results() -> void:
	var rules: MatchRoomState = _harness.host.match_rules
	var initial_ticks: int = rules.remaining_ticks
	GM.set_external_slot(1, true)
	var f1: PlayerInputFrame = PlayerInputFrame.new()
	f1.held = 1 << PlayerInputFrame.Action.RIGHT
	GM.submit_external_slot(1, f1.held)

	_check(NativeUI.show_multiplayer_pause(), "show_multiplayer_pause opens HdMpPause")
	await _sync_frames()
	var pause: HdMpPause = _find_panel("HdMpPause") as HdMpPause
	_check(pause != null and pause.is_visible_in_tree(), "HdMpPause is visible")
	GM.set_virtual_key_state(0, int(G.derecha), true)
	GM.tick()
	_check(not GM.keyboard_check(int(G.derecha)), "Opening HdMpPause blocks local player input")
	GM.set_virtual_key_state(0, int(G.derecha), false)
	_check(
		GM.slot_input_down(1, PlayerInputFrame.Action.RIGHT, 0),
		"Remote external slot input bypasses local modal block"
	)
	rules.step_tick()
	_check(rules.remaining_ticks == initial_ticks - 1, "World clock continues advancing while pause menu is open")

	if pause != null:
		(pause.find_child("VoteRestartButton", true, false) as BaseButton).pressed.emit()
		await _sync_frames()
		var vote_lbl: Label = pause.find_child("VoteStatusLabel", true, false) as Label
		_check(vote_lbl.text.contains("1 / 2"), "Vote Restart All shows 1 / 2 tally")
		(pause.find_child("RestartSelfButton", true, false) as BaseButton).pressed.emit()
		await _sync_frames()
		_check(not rules.restart_votes.has(0), "Restart Self withdraws prior global restart vote")

	# Goal adjudication -> POST_MATCH -> HdMpResults
	rules.submit_goal_touch(0, MultiplayerRulesConfig.EndPiece.FLAGPOLE_SMB1, false)
	rules.finalize_tick_goal_touches()
	rules.submit_goal_touch(1, MultiplayerRulesConfig.EndPiece.FLAGPOLE_SMB1, false)
	rules.finalize_tick_goal_touches()
	_harness.host.finish_match()
	await _sync_frames()
	var results: HdMpResults = _find_panel("HdMpResults") as HdMpResults
	_check(results != null and results.is_visible_in_tree(), "POST_MATCH opens HdMpResults")
	if results != null:
		var winner_lbl: Label = results.find_child("WinnerBannerLabel", true, false) as Label
		_check(winner_lbl != null and winner_lbl.text.contains("P1"), "Results banner names winning player")
		var rbox: VBoxContainer = results.find_child("RankingsBox", true, false) as VBoxContainer
		_check(rbox != null and rbox.get_child_count() == 2, "Results displays rankings for both players")
		(results.find_child("ReturnRoomButton", true, false) as BaseButton).pressed.emit()
		await _sync_frames()
		_check(_harness.host.state == NetSessionManager.State.LOBBY, "ReturnRoomButton transitions back to LOBBY")
	GM.set_external_slot(1, false)


func _test_android_touch_and_safe_area() -> void:
	_check(_harness.host.begin_level_transfer() == OK, "Re-enter transfer for touch test")
	_harness.host.auto_start_countdown = true
	_check(
		_harness.wait_until(func() -> bool: return _harness.host.state == NetSessionManager.State.IN_MATCH, 300),
		"Session enters IN_MATCH for touch test"
	)
	NativeUI.touch_for_tests = true
	await _sync_frames()
	var touch: TouchPlayControls = NativeUI.find_children("*", "TouchPlayControls", true, false)[0] as TouchPlayControls
	_check(touch != null and touch.visible, "TouchPlayControls visible during multiplayer match")
	var hud: HdMpHud = NativeUI.hd_ui.get_multiplayer_overlay() as HdMpHud
	if hud != null:
		hud.update_hud(_harness.host, _harness.host.build_match_hud_snapshot())
		await _sync_frames()
		var net_badge: Control = hud.find_child("NetworkBadge", true, false) as Control
		var pause_btn_ctrl: Control = touch.get_children().back() as Control
		_check(
			net_badge != null and pause_btn_ctrl != null
			and not net_badge.get_global_rect().intersects(pause_btn_ctrl.get_global_rect()),
			"HUD NetworkBadge clears Android TouchPlayControls pause button"
		)
	var bounds: Rect2 = Rect2(0, 0, 1152, 648)
	var cutout_safe: Rect2 = HdUiRoot.fit_safe_area(bounds, Rect2(36, 0, 1116, 648), [Rect2(0, 200, 36, 200)])
	_check(cutout_safe.position.x >= 36.0, "Safe area helper trims Android display cutout")
	NativeUI.touch_for_tests = false


func _prepare_sample_level() -> bool:
	var dir_path: String = GM._fix_path(G.editor.levels_directory)
	var src: String = ProjectSettings.globalize_path("res://").path_join("../docs/samples/3.5.1level1.swe")
	var res: LevelCodecV1.Result = LegacySweImporter.read(src, G.drez)
	if not res.succeeded():
		return false
	res.document["meta"]["title"] = "M5 Sample Course"
	return LevelCodecV1.write(dir_path.path_join(SAMPLE_LEVEL_NAME), res.document).is_empty()


func _find_panel(panel_type: String) -> Node:
	var matches: Array[Node] = NativeUI.find_children("*", panel_type, true, false)
	return matches[0] if not matches.is_empty() else null


func _cleanup_all() -> void:
	NativeUI.touch_for_tests = false
	NativeUI.close_panels()
	if NativeUI.mp_controller != null:
		NativeUI.mp_controller.reset_for_tests()
	if _harness != null:
		_harness.dispose()
		_harness = null
	if _lan_broadcaster != null:
		_lan_broadcaster.dispose()
		_lan_broadcaster = null
	if _lan_listener != null:
		_lan_listener.dispose()
		_lan_listener = null
	PlayerRegistry.reset_multiplayer_state()
	G.session.reset_player_states()
	await _sync_frames()


func _sync_frames() -> void:
	await get_tree().physics_frame
	await get_tree().process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: ", message)
