class_name MultiplayerMatchRuntime
extends RefCounted
## Orchestrates live multiplayer match execution for Listen Server, Dedicated Server, and Client.

const LoadGuardabot = preload("res://objects/ui/obj_load_guardabot.gd")

var session: NetSessionManager = null
var is_headless: bool = false
var snapshot_rate: int = 30
var enable_client_prediction: bool = false
var level_loaded: bool = false
var spawn_origin: Vector2 = Vector2(64.0, 320.0)

var _saved_auto_tick: bool = true
var _took_tick_control: bool = false
var _client_tick: int = 0
var _hud_sync_counter: int = 0
var _level_time_sec: int = 300
var _input_blocked_provider: Callable = Callable()


func _init(
	target_session: NetSessionManager = null,
	headless_mode: bool = false,
	rate: int = 30
) -> void:
	is_headless = headless_mode
	snapshot_rate = 30 if rate == 30 else 20
	if target_session != null:
		attach(target_session)


func set_input_blocked_provider(provider: Callable) -> void:
	_input_blocked_provider = provider


func attach(target_session: NetSessionManager) -> void:
	if session == target_session:
		return
	dispose()
	session = target_session
	if session == null:
		return
	if not session.state_changed.is_connected(_on_state_changed):
		session.state_changed.connect(_on_state_changed)
	if not session.match_restart_requested.is_connected(_on_match_restart_requested):
		session.match_restart_requested.connect(_on_match_restart_requested)
	if not session.coop_respawn_requested.is_connected(_on_coop_respawn_requested):
		session.coop_respawn_requested.connect(_on_coop_respawn_requested)
	if session.state == NetSessionManager.State.COUNTDOWN or session.state == NetSessionManager.State.IN_MATCH:
		_on_state_changed(NetSessionManager.State.IDLE, session.state)


func dispose() -> void:
	_disconnect_client_events()
	if session != null:
		if session.state_changed.is_connected(_on_state_changed):
			session.state_changed.disconnect(_on_state_changed)
		if session.match_restart_requested.is_connected(_on_match_restart_requested):
			session.match_restart_requested.disconnect(_on_match_restart_requested)
		if session.coop_respawn_requested.is_connected(_on_coop_respawn_requested):
			session.coop_respawn_requested.disconnect(_on_coop_respawn_requested)
	teardown_to_singleplayer()
	session = null
	_input_blocked_provider = Callable()


func step(delta: float) -> void:
	if session == null or session.state != NetSessionManager.State.IN_MATCH or not level_loaded:
		return
	if session.is_authority():
		_step_authority()
	elif session.role == NetSessionManager.Role.CLIENT:
		_step_client(delta)


func _step_authority() -> void:
	if session.sync_authority == null:
		return
	GM.tick()
	if session.match_rules != null:
		session.match_rules.step_tick()
		if (
			session.match_rules.phase == MatchRoomState.Phase.POST_WIN_WINDOW
			and _has_no_active_or_transitional_players()
		):
			session.match_rules.post_win_ticks_remaining = 0
			session.match_rules.phase = MatchRoomState.Phase.FINISHED
		G.timer = float(ceili(float(session.match_rules.remaining_ticks) / 60.0))
		var clock_tenths: int = maxi(0, int(round(float(session.match_rules.remaining_ticks) / 6.0)))
		var room_flags: int = (
			int(session.match_rules.warps_locked)
			| (int(session.match_rules.phase == MatchRoomState.Phase.POST_WIN_WINDOW) << 1)
		)
		session.step_authority_sync(GM.tick_count, clock_tenths, room_flags)
		_hud_sync_counter += 1
		if _hud_sync_counter >= 10:
			_hud_sync_counter = 0
			session.sync_match_hud_state()
		if session.match_rules.phase == MatchRoomState.Phase.FINISHED:
			session.sync_match_hud_state()
			session.finish_match()
	else:
		session.step_authority_sync(GM.tick_count)


func _has_no_active_or_transitional_players() -> bool:
	if PlayerRegistry.count() > 0:
		return false
	for cls_id: int in [
		A.obj_deadmario,
		A.obj_doormario,
		A.obj_doormario_exit,
		A.obj_player_warp,
		A.obj_mario_pballon,
	]:
		if GM.instance_exists(cls_id):
			return false
	return true


func _step_client(delta: float) -> void:
	if session.sync_client == null:
		return
	_client_tick += 1
	# The client presents snapshots without running the simulation's input phase.
	GM._input_begin_step()
	var persistent: GamePersistence = GM.instance_find(A.obj_persistent, 0) as GamePersistence
	if persistent != null:
		persistent.update_controller_input()
	var blocked: bool = _input_blocked_provider.is_valid() and bool(_input_blocked_provider.call())
	var mask: int = 0 if blocked else WorldSyncClient.sample_local_input_mask()
	var frame: PlayerInputFrame = PlayerInputFrame.new()
	frame.held = mask
	session.sync_client.send_input(frame, _client_tick)
	session.sync_client.present(delta, false)
	if session.sync_client.latest_tick > 0:
		G.timer = float(ceili(float(session.sync_client.clock_tenths) / 10.0))
	var view_cam: int = GM.view_get_camera(0)
	if session.sync_client.has_camera_position:
		var cam: Vector2 = session.sync_client.camera_position
		GM.camera_set_view_pos(view_cam, cam.x, cam.y)
		if GM.instance_exists(A.obj_levelmanager):
			var lm: LevelManager = GM.instance_find(A.obj_levelmanager, 0) as LevelManager
			if lm != null:
				lm.x = cam.x + CameraState.VIEW_W * 0.5
				lm.y = cam.y + CameraState.VIEW_H * 0.5
				lm.scroll_parallax_backgrounds()
	_advance_client_visual_animations(delta)
	if not is_headless and GM.presentation != null:
		GM.presentation.actor_tracks_overlay_enabled = true
		GM.presentation.actor_tracks_render_tick = session.sync_client.get_render_tick()
		GM.runtime.draw_frame()


func _advance_client_visual_animations(delta: float) -> void:
	var step_scale: float = clampf(delta * 60.0, 0.0, 4.0)
	if step_scale <= 0.0:
		return
	if GM.instance_exists(A.obj_levelmanager):
		var lm: LevelManager = GM.instance_find(A.obj_levelmanager, 0) as LevelManager
		if lm != null:
			lm.banim += (0.2 if G.apariencia == Scr.NSMBU else 0.15) * step_scale
			lm.banim2 += (0.2 if G.apariencia == Scr.NSMBU else 0.1) * step_scale
			lm.banim3 += 0.1 * step_scale
			lm.anim += (1.0 / 7.0) * step_scale
	for inst: GMObject in GM.with_list(A.obj_cinta):
		if inst.visible:
			var vel: float = float(inst.get("velocidad")) if inst.get("velocidad") != null else 0.0
			var dir_t: float = float(inst.get("direct_t")) if inst.get("direct_t") != null else 0.0
			var spd: float = (2.0 if vel != 0.0 else 1.0) * (-1.0 if dir_t == 1.0 else 1.0)
			inst.image_index += spd * 0.25 * step_scale


func _on_state_changed(_old_state: NetSessionManager.State, new_state: NetSessionManager.State) -> void:
	if session == null:
		return
	match new_state:
		NetSessionManager.State.COUNTDOWN:
			_prepare_world_for_match()
		NetSessionManager.State.IN_MATCH:
			if not level_loaded:
				_prepare_world_for_match()
			if not level_loaded:
				return
			if session.is_authority():
				_start_authority_match()
			elif session.role == NetSessionManager.Role.CLIENT:
				_start_client_match()
		NetSessionManager.State.POST_MATCH:
			_disconnect_client_events()
			PlayerRegistry.respawn_handler = Callable()
		NetSessionManager.State.LOBBY, NetSessionManager.State.TRANSFERRING_LEVEL:
			_reset_match_world_state()
		NetSessionManager.State.IDLE:
			teardown_to_singleplayer()


func _prepare_world_for_match() -> void:
	if session == null or session.active_level_document.is_empty():
		return
	if not _load_level_into_room(session.active_level_document):
		return
	if session.is_authority():
		_prepare_authority_world()
	elif session.role == NetSessionManager.Role.CLIENT:
		_prepare_client_world()


func _load_level_into_room(document: Dictionary) -> bool:
	if document.is_empty():
		return false
	if not _took_tick_control:
		_saved_auto_tick = GM.auto_tick
		_took_tick_control = true
	GM.auto_tick = false
	GM.audio_stop_all()
	if not GM.instance_exists(A.obj_persistent):
		GM.instance_create(0.0, 0.0, A.obj_persistent)
	var persistent: GamePersistence = GM.instance_find(A.obj_persistent, 0) as GamePersistence
	# The countdown replaces the single-player fade and its simulation alarms.
	persistent.skip_next_room_fade = GM.room >= 0
	G.level.checkpoint_room = -4
	G.session.guardabot_level = 1.0
	G.editor.guardabot_play_mode = 0.0
	G.session.reset_player_states()
	LoadGuardabot.pending_document = document.duplicate(true)
	GM.room_goto(A.rm_guardabot_play)
	GM.tick()
	for intro: GMObject in GM.with_list(A.obj_mariostart):
		intro.instance_destroy()
	for intro_m: GMObject in GM.with_list(A.obj_mariostart_m):
		intro_m.instance_destroy()
	GM.instance_activate_all()
	if GM.instance_exists(A.obj_ground2):
		var g2: GMObject = GM.instance_find(A.obj_ground2, 0)
		spawn_origin = Vector2(g2.x + 64.0, g2.y - 32.0)
	elif GM.instance_exists(A.obj_mario):
		var m0: GMObject = GM.instance_find(A.obj_mario, 0)
		spawn_origin = Vector2(m0.x, m0.y)
	else:
		spawn_origin = Vector2(64.0, 320.0)
	_level_time_sec = clampi(int(round(G.timer)), 10, 500)
	level_loaded = true
	return true


func _prepare_authority_world() -> void:
	PlayerRegistry.multi_player_mode = true
	_destroy_all_players()
	for slot_idx: int in InputRouter.SLOT_COUNT:
		GM.set_external_slot(slot_idx, false)
		GM.submit_external_slot(slot_idx, 0)
	var max_x: float = maxf(24.0, GM.room_width - 16.0)
	for slot: PeerSlot in session.get_slots():
		if slot == null or not slot.connected:
			continue
		var px: float = clampf(spawn_origin.x + float(slot.slot_index) * 18.0, 8.0, max_x)
		PlayerRegistry.spawn_player(px, spawn_origin.y, slot.slot_index, float(slot.character_id))
		var is_remote_or_dedicated: bool = (
			session.role == NetSessionManager.Role.DEDICATED_SERVER
			or slot.peer_id != TransportAdapter.SERVER_PEER_ID
		)
		if is_remote_or_dedicated:
			GM.set_external_slot(slot.slot_index, true)
	_snap_camera_to_origin()
	if not is_headless:
		GM.runtime.draw_frame()


func _prepare_client_world() -> void:
	PlayerRegistry.multi_player_mode = true
	_destroy_all_players()
	for scroller: GMObject in GM.with_list(A.obj_autoscroll):
		scroller.instance_destroy()
	for inst: GMObject in GM.runtime.instances:
		if NetEntityRegistry.is_syncable_entity(inst):
			inst.visible = false
	GM.camera_set_view_target(GM.view_get_camera(0), GM.noone)
	if GM.presentation != null:
		GM.presentation.clear_tracking()
		GM.presentation.clear_actor_tracks()
		GM.presentation.actor_tracks_overlay_enabled = not is_headless
		GM.presentation.actor_tracks_render_tick = -1.0
	_snap_camera_to_origin()
	if not is_headless:
		GM.runtime.draw_frame()


func _start_authority_match() -> void:
	session.start_authority_runtime_sync(snapshot_rate)
	session.start_match_rules(null, _level_time_sec)
	PlayerRegistry.respawn_handler = _on_authority_respawn
	_hud_sync_counter = 0
	session.sync_match_hud_state()


func _start_client_match() -> void:
	_client_tick = 0
	if GM.presentation == null:
		return
	session.start_world_sync(Callable(), Callable(), GM.presentation, snapshot_rate)
	if session.sync_client != null:
		if enable_client_prediction:
			session.sync_client.enable_local_prediction(true)
		else:
			session.sync_client.disable_local_prediction()
		if not session.sync_client.authoritative_event.is_connected(_on_client_authoritative_event):
			session.sync_client.authoritative_event.connect(_on_client_authoritative_event)


func _on_authority_respawn(slot: int, _fallback_x: float, _fallback_y: float) -> void:
	if session == null or session.match_rules == null:
		return
	var ps: PlayerSessionState = session.match_rules.get_player(slot)
	if ps == null or ps.forfeited or not ps.connected:
		return
	var pos: Vector2 = _resolve_respawn_pos(ps, slot)
	PlayerRegistry.spawn_player(pos.x, pos.y, slot, float(ps.character))
	ps.alive = true


func _on_match_restart_requested(kind: String, slot_index: int) -> void:
	if session == null or not session.is_authority() or session.state != NetSessionManager.State.IN_MATCH:
		return
	if kind == "individual":
		var existing: PlayerBase = PlayerRegistry.by_slot(slot_index)
		if existing != null and not existing._destroyed:
			existing.instance_destroy()
		var ps: PlayerSessionState = session.match_rules.get_player(slot_index) if session.match_rules != null else null
		if ps != null and not ps.forfeited and ps.connected:
			var pos: Vector2 = _resolve_respawn_pos(ps, slot_index)
			PlayerRegistry.spawn_player(pos.x, pos.y, slot_index, float(ps.character))
			ps.alive = true
	elif kind == "full":
		var saved_rules: MatchRoomState = session.match_rules
		if not _load_level_into_room(session.active_level_document):
			return
		_prepare_authority_world()
		session.match_rules = saved_rules
		PlayerRegistry.respawn_handler = _on_authority_respawn
		session.rebind_match_driver()
		if session.sync_authority != null:
			session.sync_authority.sync_session_slots(session.get_slots())
			for slot: PeerSlot in session.get_slots():
				if slot != null and slot.connected and slot.peer_id > TransportAdapter.SERVER_PEER_ID:
					session.sync_authority.force_full_snapshot(slot.peer_id)
		session.sync_match_hud_state()


func _on_coop_respawn_requested(slot_index: int, _option: int, _teammate_slot: int, result: Dictionary) -> void:
	if session == null or not session.is_authority() or not bool(result.get("respawned", false)):
		return
	var existing: PlayerBase = PlayerRegistry.by_slot(slot_index)
	if existing != null and not existing._destroyed:
		existing.instance_destroy()
	var ps: PlayerSessionState = session.match_rules.get_player(slot_index) if session.match_rules != null else null
	if ps == null:
		return
	var pos: Vector2 = result.get("position", spawn_origin) as Vector2
	if pos == Vector2.ZERO:
		pos = _resolve_respawn_pos(ps, slot_index)
	PlayerRegistry.spawn_player(pos.x, pos.y, slot_index, float(ps.character))
	ps.alive = true


func _on_client_authoritative_event(kind: int, payload: PackedByteArray) -> void:
	if kind == WorldSyncAuthority.EVENT_SOUND_CUE:
		var decoded: Dictionary = WorldSyncAuthority.decode_sound_cue(payload)
		var snd_id: int = int(decoded.get("sound_id", -1))
		if snd_id >= 0:
			GM.audio_play_sound(snd_id, 0.0, false)


func _resolve_respawn_pos(ps: PlayerSessionState, slot: int) -> Vector2:
	if ps.has_personal_checkpoint:
		return ps.personal_checkpoint_pos + Vector2(0.0, -16.0)
	if (
		session.match_rules != null
		and session.match_rules.rules.mode == MultiplayerRulesConfig.Mode.COOP
		and session.match_rules.coop_checkpoint_active
	):
		return session.match_rules.coop_checkpoint_pos + Vector2(float(slot) * 8.0, -16.0)
	var max_x: float = maxf(24.0, GM.room_width - 16.0)
	return Vector2(clampf(spawn_origin.x + float(slot) * 18.0, 8.0, max_x), spawn_origin.y)


func _destroy_all_players() -> void:
	for inst: GMObject in GM.with_list(A.obj_mario):
		if not inst._destroyed:
			inst.instance_destroy()
	for inst: GMObject in GM.with_list(A.obj_marioU):
		if not inst._destroyed:
			inst.instance_destroy()


func _snap_camera_to_origin() -> void:
	var max_x: float = maxf(0.0, GM.room_width - CameraState.VIEW_W)
	var max_y: float = maxf(0.0, GM.room_height - CameraState.VIEW_H)
	var cam_pos: Vector2 = Vector2(
		clampf(spawn_origin.x - CameraState.VIEW_W * 0.5, 0.0, max_x),
		clampf(spawn_origin.y - CameraState.VIEW_H * 0.5, 0.0, max_y)
	)
	var view_cam: int = GM.view_get_camera(0)
	GM.camera_set_view_pos(view_cam, cam_pos.x, cam_pos.y)
	if GM.instance_exists(A.obj_levelmanager):
		var lm: LevelManager = GM.instance_find(A.obj_levelmanager, 0) as LevelManager
		if lm != null:
			lm.x = spawn_origin.x
			lm.y = spawn_origin.y
			lm.scroll_parallax_backgrounds()


func _disconnect_client_events() -> void:
	if session != null and session.sync_client != null:
		if session.sync_client.authoritative_event.is_connected(_on_client_authoritative_event):
			session.sync_client.authoritative_event.disconnect(_on_client_authoritative_event)


func _reset_match_world_state() -> void:
	_disconnect_client_events()
	level_loaded = false
	_hud_sync_counter = 0
	_client_tick = 0
	if GM.presentation != null:
		GM.presentation.clear_actor_tracks()
	PlayerRegistry.reset_multiplayer_state()
	for slot_idx: int in InputRouter.SLOT_COUNT:
		GM.set_external_slot(slot_idx, false)
		GM.submit_external_slot(slot_idx, 0)


func teardown_to_singleplayer() -> void:
	_reset_match_world_state()
	G.session.reset_player_states()
	if not is_headless and _took_tick_control:
		GM.auto_tick = _saved_auto_tick
		_took_tick_control = false
		if GM.room == A.rm_guardabot_play:
			GM.room_goto(A.rm_title)
