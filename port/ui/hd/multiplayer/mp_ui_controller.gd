class_name MpUiController
extends Node
## Coordinates multiplayer HD screens, Layer-18 overlays, LAN discovery, and NetSessionManager state.

const LOBBY_SCENE_PATH: String = "res://ui/hd/multiplayer/hd_mp_lobby.tscn"
const ROOM_SCENE_PATH: String = "res://ui/hd/multiplayer/hd_mp_room.tscn"
const COUNTDOWN_SCENE_PATH: String = "res://ui/hd/multiplayer/hd_mp_countdown.tscn"
const HUD_SCENE_PATH: String = "res://ui/hd/multiplayer/hd_mp_hud.tscn"
const PAUSE_SCENE_PATH: String = "res://ui/hd/multiplayer/hd_mp_pause.tscn"
const RESULTS_SCENE_PATH: String = "res://ui/hd/multiplayer/hd_mp_results.tscn"

var session: NetSessionManager
var lan_browser: LanDiscovery
var match_runtime: MultiplayerMatchRuntime
var auto_poll: bool = true
var auto_drive_runtime: bool = true

var _shell: CanvasLayer
var _owns_session: bool = false
var _lobby_panel: NativePanel
var _room_panel: NativePanel
var _pause_panel: NativePanel
var _results_panel: NativePanel
var _countdown_overlay: Control
var _hud_overlay: Control


func setup(shell: CanvasLayer) -> void:
	_shell = shell


func _physics_process(delta: float) -> void:
	if lan_browser != null and lan_browser.is_listening():
		lan_browser.poll(delta)
	if session != null and auto_poll:
		session.poll(delta)
		if match_runtime != null and auto_drive_runtime:
			match_runtime.step(delta)
	if _hud_overlay != null and is_instance_valid(_hud_overlay) and session != null:
		if session.state == NetSessionManager.State.IN_MATCH:
			_refresh_hud()


func attach_session(target: NetSessionManager, owned: bool = false) -> void:
	if session == target:
		return
	_detach_session()
	session = target
	_owns_session = owned
	if session == null:
		return
	session.state_changed.connect(_on_session_state_changed)
	session.lobby_updated.connect(_on_lobby_updated)
	session.level_transfer_progress.connect(_on_level_transfer_progress)
	session.countdown_tick.connect(_on_countdown_tick)
	session.match_hud_updated.connect(_on_match_hud_updated)
	session.match_results_received.connect(_on_match_results_received)
	session.connection_rejected.connect(_on_connection_rejected)
	session.session_error.connect(_on_session_error)
	match_runtime = MultiplayerMatchRuntime.new(session, false, 30)
	match_runtime.set_input_blocked_provider(func() -> bool:
		return (_pause_panel != null and is_instance_valid(_pause_panel)) or (
			_shell != null and (_shell.get("_settings") != null or _shell.get("_panel") != null)
		)
	)
	_sync_for_state(session.state)


func is_match_active() -> bool:
	return session != null and session.state in [
		NetSessionManager.State.COUNTDOWN,
		NetSessionManager.State.IN_MATCH,
	]


func has_active_ui_session() -> bool:
	return (
		session != null
		and session.role != NetSessionManager.Role.NONE
		and (match_runtime == null or not match_runtime.is_headless)
	)


func open_lobby() -> NativePanel:
	if _shell == null:
		return null
	_ensure_lan_browser()
	var scene: PackedScene = load(LOBBY_SCENE_PATH) as PackedScene
	var panel: NativePanel = scene.instantiate() as NativePanel
	panel.connect("host_requested", _on_host_requested)
	panel.connect("connect_requested", _on_connect_requested)
	panel.dismissed.connect(_on_lobby_dismissed)
	panel.call("set_lan_rooms", lan_browser.get_rooms())
	_lobby_panel = panel
	return panel


func open_room() -> NativePanel:
	var scene: PackedScene = load(ROOM_SCENE_PATH) as PackedScene
	var panel: NativePanel = scene.instantiate() as NativePanel
	panel.connect("profile_changed", _on_room_profile_changed)
	panel.connect("level_selected", _on_room_level_selected)
	panel.connect("rules_changed", _on_room_rules_changed)
	panel.connect("start_match_requested", _on_room_start_requested)
	panel.connect("leave_room_requested", _on_room_leave_requested)
	_room_panel = panel
	if session != null:
		panel.call("apply_lobby_snapshot", session.get_lobby_snapshot(), session.local_slot_index, session.is_local_room_host())
	return panel


func open_pause() -> NativePanel:
	var scene: PackedScene = load(PAUSE_SCENE_PATH) as PackedScene
	var panel: NativePanel = scene.instantiate() as NativePanel
	panel.connect("resume_requested", _on_pause_resume)
	panel.connect("restart_self_requested", _on_pause_restart_self)
	panel.connect("vote_restart_toggled", _on_pause_vote_toggled)
	panel.connect("settings_requested", func() -> void: _shell.call("show_settings"))
	panel.connect("leave_match_requested", _on_pause_leave_match)
	_pause_panel = panel
	_sync_pause_votes()
	return panel


func open_results(results: Dictionary = {}) -> NativePanel:
	var scene: PackedScene = load(RESULTS_SCENE_PATH) as PackedScene
	var panel: NativePanel = scene.instantiate() as NativePanel
	panel.connect("return_room_requested", _on_results_return_room)
	panel.connect("rematch_requested", _on_results_rematch)
	panel.connect("leave_requested", _on_results_leave)
	_results_panel = panel
	var data: Dictionary = results
	if data.is_empty() and session != null:
		data = (
			session.last_match_results if not session.last_match_results.is_empty()
			else session.build_match_results_summary()
		)
	var is_auth: bool = session != null and session.is_local_room_host()
	panel.call("set_results", data, is_auth)
	return panel


func clear_overlays() -> void:
	_countdown_overlay = null
	_hud_overlay = null
	if _shell != null and _shell.hd_ui != null:
		_shell.hd_ui.clear_multiplayer_overlay()


func reset_for_tests() -> void:
	clear_overlays()
	_lobby_panel = null
	_room_panel = null
	_pause_panel = null
	_results_panel = null
	if lan_browser != null:
		lan_browser.dispose()
		lan_browser = null
	_detach_session()


func _ensure_lan_browser() -> void:
	if lan_browser == null:
		lan_browser = LanDiscovery.new()
		lan_browser.rooms_changed.connect(_on_lan_rooms_changed)
	if not lan_browser.is_listening():
		lan_browser.start_listening(NetSessionManager.DEFAULT_PORT + 1)


func _stop_lan_browser() -> void:
	if lan_browser != null:
		lan_browser.stop_listening()


func _ensure_session_owned() -> void:
	if session == null:
		attach_session(NetSessionManager.new(), true)


func _detach_session() -> void:
	if match_runtime != null:
		match_runtime.dispose()
		match_runtime = null
	if session == null:
		return
	if session.state_changed.is_connected(_on_session_state_changed):
		session.state_changed.disconnect(_on_session_state_changed)
	if session.lobby_updated.is_connected(_on_lobby_updated):
		session.lobby_updated.disconnect(_on_lobby_updated)
	if session.level_transfer_progress.is_connected(_on_level_transfer_progress):
		session.level_transfer_progress.disconnect(_on_level_transfer_progress)
	if session.countdown_tick.is_connected(_on_countdown_tick):
		session.countdown_tick.disconnect(_on_countdown_tick)
	if session.match_hud_updated.is_connected(_on_match_hud_updated):
		session.match_hud_updated.disconnect(_on_match_hud_updated)
	if session.match_results_received.is_connected(_on_match_results_received):
		session.match_results_received.disconnect(_on_match_results_received)
	if session.connection_rejected.is_connected(_on_connection_rejected):
		session.connection_rejected.disconnect(_on_connection_rejected)
	if session.session_error.is_connected(_on_session_error):
		session.session_error.disconnect(_on_session_error)
	if _owns_session:
		session.dispose()
	session = null
	_owns_session = false


func _on_lan_rooms_changed(rooms: Array[Dictionary]) -> void:
	if _lobby_panel != null and is_instance_valid(_lobby_panel):
		_lobby_panel.set_lan_rooms(rooms)


func _on_host_requested(config: Dictionary) -> void:
	_ensure_session_owned()
	_stop_lan_browser()
	var err: Error = session.start_listen_server(config)
	if err == OK:
		_shell.close_panels()
		_shell.show_multiplayer_room()


func _on_connect_requested(address: String, port: int, player_name: String, character_id: int) -> void:
	_ensure_session_owned()
	_stop_lan_browser()
	var err: Error = session.connect_to_server(address, port, player_name, character_id)
	if err != OK and _lobby_panel != null and is_instance_valid(_lobby_panel):
		_lobby_panel.show_direct_connect_error(error_string(err))


func _on_lobby_dismissed() -> void:
	_stop_lan_browser()
	_lobby_panel = null
	_shell.close_panels()


func _on_room_profile_changed(player_name: String, character_id: int, is_ready: bool) -> void:
	if session != null:
		session.update_local_profile(player_name, character_id, is_ready)


func _on_room_level_selected(directory: String, filename: String) -> void:
	if session == null:
		return
	var err_msg: String = session.select_level_file(directory, filename)
	if not err_msg.is_empty() and _room_panel != null and is_instance_valid(_room_panel):
		_room_panel.show_room_status(err_msg)


func _on_room_rules_changed(profile: String) -> void:
	if session != null:
		session.set_rules_profile(profile)


func _on_room_start_requested() -> void:
	if session == null:
		return
	var err: Error = session.begin_level_transfer()
	if err != OK and _room_panel != null and is_instance_valid(_room_panel):
		_room_panel.show_room_status(Locale.tr_key(&"mp.room.need_level"))


func _on_room_leave_requested() -> void:
	if session != null:
		session.stop("left_room")
	_room_panel = null
	_shell.close_panels()
	_shell.show_multiplayer_lobby()


func _on_pause_resume() -> void:
	_pause_panel = null
	_shell.close_panels()


func _on_pause_restart_self() -> void:
	if session != null:
		session.request_restart_self()
	_pause_panel = null
	_shell.close_panels()


func _on_pause_vote_toggled(cast: bool) -> void:
	if session != null:
		session.toggle_vote_restart(cast)
	_sync_pause_votes()


func _on_pause_leave_match() -> void:
	_pause_panel = null
	if session != null:
		session.stop("left_match")
	clear_overlays()
	_shell.close_panels()


func _on_results_return_room() -> void:
	if session != null and session.is_local_room_host():
		session.return_to_lobby()


func _on_results_rematch() -> void:
	if session != null and session.is_local_room_host():
		session.rematch()


func _on_results_leave() -> void:
	if session != null:
		session.stop("left_results")
	clear_overlays()
	_shell.close_panels()


func _on_session_state_changed(_old_state: NetSessionManager.State, new_state: NetSessionManager.State) -> void:
	_sync_for_state(new_state)


func _sync_for_state(new_state: NetSessionManager.State) -> void:
	if _shell == null:
		return
	match new_state:
		NetSessionManager.State.LOBBY, NetSessionManager.State.TRANSFERRING_LEVEL:
			clear_overlays()
			if _room_panel == null or not is_instance_valid(_room_panel):
				_shell.close_panels()
				_shell.show_multiplayer_room()
			elif session != null:
				_room_panel.apply_lobby_snapshot(
					session.get_lobby_snapshot(), session.local_slot_index, session.is_local_room_host()
				)
		NetSessionManager.State.COUNTDOWN:
			_shell.close_panels()
			_mount_countdown()
		NetSessionManager.State.IN_MATCH:
			_shell.close_panels()
			_mount_hud()
		NetSessionManager.State.POST_MATCH:
			clear_overlays()
			_shell.close_panels()
			_shell.show_multiplayer_results(session.last_match_results if session != null else {})
		NetSessionManager.State.IDLE:
			clear_overlays()


func _mount_countdown() -> void:
	var scene: PackedScene = load(COUNTDOWN_SCENE_PATH) as PackedScene
	var cd: Control = scene.instantiate() as Control
	_countdown_overlay = cd
	_hud_overlay = null
	_shell.hd_ui.set_multiplayer_overlay(cd)
	if session != null:
		var snap: Dictionary = session.get_lobby_snapshot()
		var slots_raw: Variant = snap.get("slots", [])
		var slots: Array[Dictionary] = []
		if slots_raw is Array:
			for row: Variant in slots_raw:
				if row is Dictionary:
					slots.append(row)
		cd.call("configure", session.active_level_title, "", slots)
		cd.call("set_remaining_seconds", session.countdown_remaining_sec)


func _mount_hud() -> void:
	var scene: PackedScene = load(HUD_SCENE_PATH) as PackedScene
	var hud: Control = scene.instantiate() as Control
	_hud_overlay = hud
	_countdown_overlay = null
	_shell.hd_ui.set_multiplayer_overlay(hud)
	_refresh_hud()


func _refresh_hud() -> void:
	if _hud_overlay == null or not is_instance_valid(_hud_overlay) or session == null:
		return
	var hud_state: Dictionary = session.build_match_hud_snapshot()
	_hud_overlay.update_hud(session, hud_state)
	var positions: Dictionary = _hud_overlay.collect_actor_positions(session)
	var cam_origin: Vector2 = _hud_overlay.collect_camera_origin(session)
	_hud_overlay.update_offscreen_pointers(positions, cam_origin, session.local_slot_index, hud_state)


func _sync_pause_votes() -> void:
	if _pause_panel == null or not is_instance_valid(_pause_panel) or session == null:
		return
	var hud_state: Dictionary = session.build_match_hud_snapshot()
	var voted_slots: Variant = hud_state.get("voted_slots", [])
	var local_voted: bool = voted_slots is Array and session.local_slot_index in (voted_slots as Array)
	_pause_panel.update_vote_state(
		int(hud_state.get("vote_yes", 0)),
		maxi(1, int(hud_state.get("vote_required", 1))),
		local_voted
	)


func _on_lobby_updated(snapshot: Dictionary) -> void:
	if _room_panel != null and is_instance_valid(_room_panel) and session != null:
		_room_panel.apply_lobby_snapshot(snapshot, session.local_slot_index, session.is_local_room_host())


func _on_level_transfer_progress(peer_id: int, progress: float) -> void:
	if _room_panel == null or not is_instance_valid(_room_panel) or session == null:
		return
	if session.is_authority():
		for slot: PeerSlot in session.get_slots():
			if slot != null and slot.peer_id == peer_id:
				_room_panel.update_peer_progress(slot.slot_index, progress)
	elif session.local_slot_index >= 0:
		_room_panel.update_peer_progress(session.local_slot_index, progress)


func _on_countdown_tick(remaining_sec: float) -> void:
	if _countdown_overlay != null and is_instance_valid(_countdown_overlay):
		_countdown_overlay.set_remaining_seconds(remaining_sec)


func _on_match_hud_updated(_hud_state: Dictionary) -> void:
	_refresh_hud()
	_sync_pause_votes()


func _on_match_results_received(results: Dictionary) -> void:
	if _results_panel != null and is_instance_valid(_results_panel) and session != null:
		_results_panel.set_results(results, session.is_local_room_host())


func _on_connection_rejected(reason: String) -> void:
	if _lobby_panel != null and is_instance_valid(_lobby_panel):
		_lobby_panel.show_direct_connect_error(reason)


func _on_session_error(message: String) -> void:
	if _lobby_panel != null and is_instance_valid(_lobby_panel):
		_lobby_panel.show_direct_connect_error(message)
	elif _room_panel != null and is_instance_valid(_room_panel):
		_room_panel.show_room_status(message)
