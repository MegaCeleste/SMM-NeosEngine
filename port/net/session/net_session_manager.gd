# gdlint:ignore=max-public-methods
class_name NetSessionManager
extends RefCounted
## Dual-role room lifecycle manager for Dedicated Server, Listen Server, and Client.

signal state_changed(old_state: State, new_state: State)
signal lobby_updated(snapshot: Dictionary)
signal peer_joined(slot: PeerSlot)
signal peer_left(slot_index: int, peer_id: int, reason: String)
signal connection_rejected(reason: String)
signal level_transfer_progress(peer_id: int, progress: float)
signal level_ready_for_match(sha256: String, document: Dictionary, from_cache: bool)
signal countdown_tick(remaining_sec: float)
signal match_started(level_sha256: String)
signal session_error(message: String)
signal peer_disconnected_grace(slot_index: int, peer_id: int, grace_sec: float)
signal peer_reconnected(slot: PeerSlot)
signal peer_forfeited(slot_index: int, reason: String)
signal match_reconnected(slot_index: int, hydration: Dictionary)
signal match_hud_updated(hud_state: Dictionary)
signal match_results_received(results: Dictionary)
signal match_restart_requested(kind: String, slot_index: int)
signal coop_respawn_requested(slot_index: int, option: int, teammate_slot: int, result: Dictionary)

enum Role {
	NONE,
	DEDICATED_SERVER,
	LISTEN_SERVER,
	CLIENT,
}

enum State {
	IDLE,
	HOSTING,
	CONNECTING,
	LOBBY,
	TRANSFERRING_LEVEL,
	COUNTDOWN,
	IN_MATCH,
	POST_MATCH,
	RECONNECTING,
}

enum ControlMsg {
	HELLO = 1,
	HELLO_ACK = 2,
	LOBBY_STATE = 3,
	CLIENT_UPDATE = 4,
	STATE_TRANSITION = 5,
	PING = 6,
	PONG = 7,
	DISCONNECT_NOTICE = 8,
	MATCH_ACTION = 9,
	MATCH_HUD_SYNC = 10,
}

const PROTOCOL_VERSION: int = 1
const DEFAULT_PORT: int = 7777
const DEFAULT_MAX_PLAYERS: int = 4
const HEARTBEAT_INTERVAL_SEC: float = 1.0
const SOFT_WARNING_TIMEOUT_SEC: float = 3.0
const PEER_DROP_TIMEOUT_SEC: float = 10.0
const RECONNECT_GRACE_SEC: float = 30.0
const DEFAULT_COUNTDOWN_SEC: float = 3.0
const REJECT_DISCONNECT_DELAY_MSEC: int = 80
const SyncAuthority = preload("res://net/sync/world_sync_authority.gd")
const SyncClient = preload("res://net/sync/world_sync_client.gd")
const MatchDriver = preload("res://net/rules/multiplayer_match_driver.gd")

var role: Role = Role.NONE
var state: State = State.IDLE
var transport: TransportAdapter = null
var level_transfer: LevelTransferManager = null
var lan_discovery: LanDiscovery = null
var sync_authority: SyncAuthority = null
var sync_client: SyncClient = null
var match_rules: MatchRoomState = null
var _match_driver: MatchDriver = null

var room_name: String = "SMMNE Room"
var game_mode: String = "smb1_versus"
var rules_profile: String = "smb1_versus"
var max_players: int = DEFAULT_MAX_PLAYERS
var listen_port: int = DEFAULT_PORT
var countdown_duration_sec: float = DEFAULT_COUNTDOWN_SEC
var countdown_remaining_sec: float = 0.0
var auto_start_countdown: bool = true
var reconnect_grace_sec: float = RECONNECT_GRACE_SEC

var local_slot_index: int = -1
var local_reconnect_token: String = ""
var protocol_version_override: int = PROTOCOL_VERSION
var last_match_hydration: Dictionary = {}
var last_match_results: Dictionary = {}
var client_hud_state: Dictionary = {}

var active_level_document: Dictionary = {}
var active_level_sha256: String = ""
var active_level_title: String = ""

var _slots: Array[PeerSlot] = []
var _peer_to_slot: Dictionary[int, int] = {}
var _pending_hello: Dictionary = {}
var _pending_kicks: Dictionary[int, int] = {}
var _heartbeat_elapsed: float = 0.0
var _room_id: String = ""
var _last_server_address: String = ""
var _last_server_port: int = 0
var _last_player_name: String = "Player"
var _last_character_id: int = 0
var _last_sync_controller: PresentationController = null
var _last_sync_rate: int = 20


func _init(custom_transport: TransportAdapter = null) -> void:
	transport = custom_transport if custom_transport != null else EnetTransport.new()
	level_transfer = LevelTransferManager.new(transport)
	lan_discovery = LanDiscovery.new()
	_connect_internal_signals()


func start_dedicated_server(config: Dictionary = {}) -> Error:
	stop("restarting")
	listen_port = clampi(int(config.get("port", DEFAULT_PORT)), 1, 65535)
	max_players = clampi(int(config.get("max_players", DEFAULT_MAX_PLAYERS)), 2, 4)
	room_name = str(config.get("room_name", "SMMNE Dedicated Server")).left(48)
	game_mode = str(config.get("game_mode", "smb1_versus")).left(32)
	rules_profile = str(config.get("rules_profile", "smb1_versus")).left(32)
	_room_id = Crypto.new().generate_random_bytes(8).hex_encode()
	role = Role.DEDICATED_SERVER
	_set_state(State.HOSTING)

	var err: Error = transport.host(listen_port, max_players)
	if err != OK:
		role = Role.NONE
		_set_state(State.IDLE)
		session_error.emit("Failed to bind dedicated server on port %d: %s" % [listen_port, error_string(err)])
		return err

	_init_empty_slots(max_players)
	_set_state(State.LOBBY)
	_maybe_start_lan_beacon(config, true)
	lobby_updated.emit(get_lobby_snapshot())
	return OK


func start_listen_server(config: Dictionary = {}) -> Error:
	stop("restarting")
	listen_port = clampi(int(config.get("port", DEFAULT_PORT)), 1, 65535)
	max_players = clampi(int(config.get("max_players", DEFAULT_MAX_PLAYERS)), 2, 4)
	room_name = str(config.get("room_name", "SMMNE Listen Room")).left(48)
	game_mode = str(config.get("game_mode", "smb1_versus")).left(32)
	rules_profile = str(config.get("rules_profile", "smb1_versus")).left(32)
	_room_id = Crypto.new().generate_random_bytes(8).hex_encode()
	role = Role.LISTEN_SERVER
	_set_state(State.HOSTING)

	var remote_capacity: int = maxi(1, max_players - 1)
	var err: Error = transport.host(listen_port, remote_capacity)
	if err != OK:
		role = Role.NONE
		_set_state(State.IDLE)
		session_error.emit("Failed to bind listen server on port %d: %s" % [listen_port, error_string(err)])
		return err

	_init_empty_slots(max_players)
	var host_slot: PeerSlot = PeerSlot.new()
	host_slot.peer_id = TransportAdapter.SERVER_PEER_ID
	host_slot.slot_index = 0
	host_slot.player_name = str(config.get("host_name", "Host")).left(24)
	host_slot.character_id = clampi(int(config.get("host_character", 0)), 0, 3)
	host_slot.is_host = true
	host_slot.is_ready = true
	host_slot.level_synced = true
	host_slot.level_progress = 1.0
	host_slot.connected = true
	host_slot.last_heartbeat_msec = Time.get_ticks_msec()
	_slots[0] = host_slot
	_peer_to_slot[TransportAdapter.SERVER_PEER_ID] = 0
	local_slot_index = 0
	assign_system_characters(false)

	_set_state(State.LOBBY)
	_maybe_start_lan_beacon(config, false)
	lobby_updated.emit(get_lobby_snapshot())
	return OK


func connect_to_server(
	address: String,
	port: int,
	player_name: String = "Player",
	character_id: int = 0,
	reconnect_token: String = ""
) -> Error:
	stop("reconnecting")
	_last_server_address = address
	_last_server_port = clampi(port, 1, 65535)
	_last_player_name = player_name.left(24)
	_last_character_id = clampi(character_id, 0, 3)
	role = Role.CLIENT
	listen_port = _last_server_port
	local_reconnect_token = reconnect_token
	_pending_hello = {
		"protocol_version": protocol_version_override,
		"player_name": _last_player_name,
		"character_id": _last_character_id,
		"reconnect_token": reconnect_token,
	}
	_set_state(State.RECONNECTING if not reconnect_token.is_empty() else State.CONNECTING)
	var err: Error = transport.connect_to(address, listen_port)
	if err != OK:
		role = Role.NONE
		_set_state(State.IDLE)
		session_error.emit("Failed to connect to %s:%d: %s" % [address, listen_port, error_string(err)])
		return err
	return OK


func reconnect_to_last_server() -> Error:
	if _last_server_address.is_empty() or _last_server_port <= 0 or local_reconnect_token.is_empty():
		return ERR_UNCONFIGURED
	var target_addr: String = _last_server_address
	var target_port: int = _last_server_port
	var target_name: String = _last_player_name
	var target_char: int = _last_character_id
	var token: String = local_reconnect_token
	return connect_to_server(target_addr, target_port, target_name, target_char, token)


func select_level_file(directory: String, filename: String, legacy_key: String = "") -> String:
	if not is_authority():
		return "Only host or dedicated server can select a level."
	var err_msg: String = level_transfer.prepare_level_file(directory, filename, legacy_key)
	if not err_msg.is_empty():
		return err_msg
	_on_hosted_level_prepared()
	return ""


func select_level_document(document: Dictionary, title_fallback: String = "") -> String:
	if not is_authority():
		return "Only host or dedicated server can select a level."
	var err_msg: String = level_transfer.prepare_level_document(document, title_fallback)
	if not err_msg.is_empty():
		return err_msg
	_on_hosted_level_prepared()
	return ""


func begin_level_transfer() -> Error:
	if role == Role.CLIENT and is_local_room_host():
		_send_control(TransportAdapter.SERVER_PEER_ID, ControlMsg.MATCH_ACTION, {"action": "host_start_match"})
		return OK
	if not is_authority():
		return ERR_UNAUTHORIZED
	if state != State.LOBBY:
		return ERR_INVALID_PARAMETER
	if not level_transfer.has_hosted_level():
		return ERR_UNCONFIGURED

	_set_state(State.TRANSFERRING_LEVEL)
	_broadcast_state_transition(State.TRANSFERRING_LEVEL)
	assign_system_characters(true)

	var remote_peers: PackedInt32Array = PackedInt32Array()
	for slot: PeerSlot in _slots:
		if slot == null or not slot.connected:
			continue
		if role == Role.LISTEN_SERVER and slot.slot_index == 0:
			slot.level_synced = true
			slot.level_progress = 1.0
			continue
		slot.level_synced = false
		slot.level_progress = 0.0
		remote_peers.append(slot.peer_id)
	_broadcast_lobby_state()

	if remote_peers.is_empty():
		_check_all_peers_level_ready()
		return OK
	level_transfer.send_manifest_to_peers(remote_peers)
	return OK


func start_countdown() -> Error:
	if not is_authority():
		return ERR_UNAUTHORIZED
	if state != State.TRANSFERRING_LEVEL and state != State.LOBBY:
		return ERR_INVALID_PARAMETER
	if state == State.LOBBY:
		assign_system_characters(true)
		_broadcast_lobby_state()
	countdown_remaining_sec = countdown_duration_sec
	_set_state(State.COUNTDOWN)
	_broadcast_state_transition(State.COUNTDOWN, {"countdown_sec": countdown_remaining_sec})
	if countdown_remaining_sec <= 0.0:
		_enter_in_match()
	return OK


func finish_match(summary: Dictionary = {}) -> void:
	if not is_authority() or state != State.IN_MATCH:
		return
	last_match_results = summary.duplicate(true) if not summary.is_empty() else build_match_results_summary()
	_set_state(State.POST_MATCH)
	_broadcast_state_transition(State.POST_MATCH, {"results": last_match_results})
	match_results_received.emit(last_match_results)


func set_rules_profile(profile: String, mode: String = "") -> void:
	if role == Role.CLIENT and is_local_room_host():
		_send_control(
			TransportAdapter.SERVER_PEER_ID,
			ControlMsg.MATCH_ACTION,
			{"action": "host_set_rules", "profile": profile.left(32), "mode": mode.left(32)}
		)
		return
	if not is_authority():
		return
	rules_profile = profile.left(32)
	if not mode.is_empty():
		game_mode = mode.left(32)
	_update_lan_beacon()
	_broadcast_lobby_state()


func rematch() -> Error:
	if role == Role.CLIENT and is_local_room_host():
		_send_control(TransportAdapter.SERVER_PEER_ID, ControlMsg.MATCH_ACTION, {"action": "host_rematch"})
		return OK
	if not is_authority():
		return ERR_UNAUTHORIZED
	if state != State.POST_MATCH:
		return ERR_INVALID_PARAMETER
	return_to_lobby()
	return begin_level_transfer()


func request_restart_self() -> Dictionary:
	if state != State.IN_MATCH:
		return {}
	if is_authority():
		if match_rules == null or local_slot_index < 0:
			return {}
		var res: Dictionary = match_rules.request_individual_restart(local_slot_index)
		sync_match_hud_state()
		if bool(res.get("full_reset", false)):
			match_restart_requested.emit("full", local_slot_index)
		elif bool(res.get("restarted", false)):
			match_restart_requested.emit("individual", local_slot_index)
		return res
	_send_control(TransportAdapter.SERVER_PEER_ID, ControlMsg.MATCH_ACTION, {"action": "restart_self"})
	return {"pending": true}


func toggle_vote_restart(cast: bool = true) -> Dictionary:
	if state != State.IN_MATCH:
		return {}
	if is_authority():
		if match_rules == null or local_slot_index < 0:
			return {}
		var res: Dictionary = {}
		if cast:
			res = match_rules.cast_restart_vote(local_slot_index)
		else:
			match_rules.withdraw_restart_vote(local_slot_index)
			res = {"triggered": false}
		sync_match_hud_state()
		if bool(res.get("triggered", false)):
			match_restart_requested.emit("full", local_slot_index)
		return res
	var action_name: String = "vote_restart" if cast else "withdraw_vote"
	_send_control(TransportAdapter.SERVER_PEER_ID, ControlMsg.MATCH_ACTION, {"action": action_name})
	return {"pending": true}


func build_match_hud_snapshot() -> Dictionary:
	if not is_authority() or match_rules == null:
		return client_hud_state.duplicate(true)
	var voted_slots: Array[int] = []
	var vote_yes: int = 0
	for s_key: Variant in match_rules.restart_votes:
		var slot_idx: int = int(s_key)
		if bool(match_rules.restart_votes[s_key]):
			var ps_vote: PlayerSessionState = match_rules.get_player(slot_idx)
			if ps_vote != null and ps_vote.connected and not ps_vote.forfeited:
				vote_yes += 1
				voted_slots.append(slot_idx)
	var slots_summary: Dictionary = {}
	for ps_key: Variant in match_rules.players:
		var ps: PlayerSessionState = match_rules.players[ps_key]
		if ps == null:
			continue
		slots_summary[str(ps.slot_index)] = {
			"keys": match_rules.ownership.key_count_for_slot(ps.slot_index),
			"lives_active": ps.lives_active,
			"lives_remaining": ps.lives_remaining,
			"forfeited": ps.forfeited,
			"connected": ps.connected,
		}
	return {
		"mode": "coop" if match_rules.rules.mode == MultiplayerRulesConfig.Mode.COOP else "versus",
		"remaining_ticks": match_rules.remaining_ticks,
		"vote_yes": vote_yes,
		"vote_required": match_rules.active_non_forfeited_count(),
		"voted_slots": voted_slots,
		"black_flag_slot": match_rules.ownership.goal_qualified_slot,
		"coop_checkpoint_active": match_rules.coop_checkpoint_active,
		"coop_condition_completed": match_rules.ownership.coop_condition_completed,
		"condition_kind": int(match_rules.ownership.condition_kind),
		"condition_current": match_rules.ownership.condition_current_count,
		"condition_target": match_rules.ownership.condition_target_count,
		"slots": slots_summary,
	}


func sync_match_hud_state() -> void:
	if not is_authority():
		return
	var hud: Dictionary = build_match_hud_snapshot()
	client_hud_state = hud
	match_hud_updated.emit(hud)
	_broadcast_control(ControlMsg.MATCH_HUD_SYNC, hud)


func build_match_results_summary() -> Dictionary:
	var summary: Dictionary = {
		"winner_slot": -1,
		"finish_records": [],
		"slots": {},
	}
	for slot: PeerSlot in _slots:
		if slot != null:
			summary["slots"][str(slot.slot_index)] = slot.to_public_dict()
	if match_rules == null:
		return summary
	summary["mode"] = "coop" if match_rules.rules.mode == MultiplayerRulesConfig.Mode.COOP else "versus"
	summary["coop_team_cleared"] = match_rules.coop_team_cleared
	summary["winner_slot"] = match_rules.winner_slot
	summary["finish_records"] = match_rules.finish_records.duplicate(true)
	for ps_key: Variant in match_rules.players:
		var ps: PlayerSessionState = match_rules.players[ps_key]
		if ps == null:
			continue
		var k: String = str(ps.slot_index)
		var slot_info: Dictionary = summary["slots"].get(k, {"slot_index": ps.slot_index})
		slot_info["keys"] = match_rules.ownership.key_count_for_slot(ps.slot_index)
		slot_info["lives_active"] = ps.lives_active
		slot_info["lives_remaining"] = ps.lives_remaining
		slot_info["forfeited"] = ps.forfeited
		summary["slots"][k] = slot_info
	return summary


func return_to_lobby() -> void:
	if role == Role.CLIENT and is_local_room_host():
		_send_control(TransportAdapter.SERVER_PEER_ID, ControlMsg.MATCH_ACTION, {"action": "host_return_lobby"})
		return
	if not is_authority():
		return
	if state != State.POST_MATCH and state != State.IN_MATCH and state != State.COUNTDOWN:
		return
	for slot: PeerSlot in _slots:
		if slot != null:
			slot.is_ready = (role == Role.LISTEN_SERVER and slot.slot_index == 0)
			slot.level_synced = (role == Role.LISTEN_SERVER and slot.slot_index == 0)
			slot.level_progress = 1.0 if slot.level_synced else 0.0
	_set_state(State.LOBBY)
	_broadcast_state_transition(State.LOBBY)
	_broadcast_lobby_state()


func update_local_profile(player_name: String, _character_id: int, is_ready: bool) -> void:
	var clean_name: String = player_name.left(24)
	if role == Role.LISTEN_SERVER and local_slot_index >= 0 and local_slot_index < _slots.size():
		var slot: PeerSlot = _slots[local_slot_index]
		if slot != null:
			slot.player_name = clean_name
			slot.is_ready = is_ready
			_broadcast_lobby_state()
	elif role == Role.CLIENT and transport.is_active():
		_send_control(
			TransportAdapter.SERVER_PEER_ID,
			ControlMsg.CLIENT_UPDATE,
			{
				"player_name": clean_name,
				"is_ready": is_ready,
			}
		)


func assign_system_characters(randomize_multi: bool = true) -> void:
	if not is_authority():
		return
	var connected: Array[PeerSlot] = []
	for slot: PeerSlot in _slots:
		if slot != null and slot.connected:
			connected.append(slot)
	if connected.is_empty():
		return
	connected.sort_custom(func(a: PeerSlot, b: PeerSlot) -> bool: return a.slot_index < b.slot_index)
	if connected.size() == 1:
		connected[0].character_id = 0
		return
	if connected.size() == 2:
		connected[0].character_id = 0
		connected[1].character_id = 1
		return
	var pool: Array[int] = [0, 1, 2, 3]
	if randomize_multi:
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.randomize()
		for i: int in range(pool.size() - 1, 0, -1):
			var j: int = rng.randi_range(0, i)
			var tmp: int = pool[i]
			pool[i] = pool[j]
			pool[j] = tmp
	for i: int in connected.size():
		connected[i].character_id = pool[i % pool.size()]


func poll(delta: float) -> void:
	if transport != null:
		transport.poll()
	if level_transfer != null:
		level_transfer.poll(delta)
	if lan_discovery != null:
		lan_discovery.poll(delta)

	if role == Role.NONE:
		return

	var now_msec: int = Time.get_ticks_msec()
	if is_authority():
		_process_pending_kicks(now_msec)
		_poll_server_heartbeats(delta, now_msec)
		if state == State.COUNTDOWN:
			countdown_remaining_sec = maxf(0.0, countdown_remaining_sec - delta)
			countdown_tick.emit(countdown_remaining_sec)
			if countdown_remaining_sec <= 0.0:
				_enter_in_match()
	elif role == Role.CLIENT:
		_poll_client_heartbeats(delta)
		if state == State.COUNTDOWN:
			countdown_remaining_sec = maxf(0.0, countdown_remaining_sec - delta)
			countdown_tick.emit(countdown_remaining_sec)


func is_authority() -> bool:
	return role == Role.DEDICATED_SERVER or role == Role.LISTEN_SERVER


func is_local_room_host() -> bool:
	if is_authority():
		return true
	if role == Role.CLIENT and local_slot_index >= 0:
		var slot: PeerSlot = get_slot(local_slot_index)
		return slot != null and slot.is_host
	return false


func get_slots() -> Array[PeerSlot]:
	var out: Array[PeerSlot] = []
	for slot: PeerSlot in _slots:
		if slot != null:
			out.append(slot)
	return out


func get_slot(slot_index: int) -> PeerSlot:
	if slot_index < 0 or slot_index >= _slots.size():
		return null
	return _slots[slot_index]


func get_connected_player_count() -> int:
	var count: int = 0
	for slot: PeerSlot in _slots:
		if slot != null and slot.connected:
			count += 1
	return count


func get_lobby_snapshot() -> Dictionary:
	var slot_dicts: Array[Dictionary] = []
	for slot: PeerSlot in _slots:
		if slot != null:
			slot_dicts.append(slot.to_public_dict())
	return {
		"protocol_version": PROTOCOL_VERSION,
		"room_id": _room_id,
		"room_name": room_name,
		"game_mode": game_mode,
		"rules_profile": rules_profile,
		"max_players": max_players,
		"state": state,
		"level_title": active_level_title,
		"level_sha256": active_level_sha256,
		"slots": slot_dicts,
	}


func stop(reason: String = "closed") -> void:
	stop_world_sync()
	if transport != null and transport.is_active():
		if is_authority():
			_broadcast_control(ControlMsg.DISCONNECT_NOTICE, {"reason": reason})
		else:
			_send_control(TransportAdapter.SERVER_PEER_ID, ControlMsg.DISCONNECT_NOTICE, {"reason": reason})
		transport.disconnect_all()
	if lan_discovery != null:
		lan_discovery.stop_broadcasting()
	if level_transfer != null:
		level_transfer.reset_incoming()
	_slots.clear()
	_peer_to_slot.clear()
	_pending_hello.clear()
	_pending_kicks.clear()
	local_slot_index = -1
	countdown_remaining_sec = 0.0
	_heartbeat_elapsed = 0.0
	role = Role.NONE
	if reason != "reconnecting":
		_last_sync_controller = null
	_set_state(State.IDLE)


func dispose() -> void:
	stop("disposed")
	_last_sync_controller = null
	if level_transfer != null:
		level_transfer.dispose()
		level_transfer = null
	if lan_discovery != null:
		lan_discovery.dispose()
		lan_discovery = null
	if transport != null:
		_disconnect_transport_signals()
		transport.dispose()
		transport = null


func _connect_internal_signals() -> void:
	if transport != null:
		if not transport.peer_connected.is_connected(_on_transport_peer_connected):
			transport.peer_connected.connect(_on_transport_peer_connected)
		if not transport.peer_disconnected.is_connected(_on_transport_peer_disconnected):
			transport.peer_disconnected.connect(_on_transport_peer_disconnected)
		if not transport.packet_received.is_connected(_on_transport_packet_received):
			transport.packet_received.connect(_on_transport_packet_received)
	if level_transfer != null:
		level_transfer.progress_changed.connect(_on_level_transfer_progress)
		level_transfer.peer_upload_progress.connect(_on_server_peer_upload_progress)
		level_transfer.level_ready.connect(_on_client_level_ready)
		level_transfer.peer_level_ready.connect(_on_server_peer_level_ready)
		level_transfer.transfer_failed.connect(_on_level_transfer_failed)


func _disconnect_transport_signals() -> void:
	if transport == null:
		return
	if transport.peer_connected.is_connected(_on_transport_peer_connected):
		transport.peer_connected.disconnect(_on_transport_peer_connected)
	if transport.peer_disconnected.is_connected(_on_transport_peer_disconnected):
		transport.peer_disconnected.disconnect(_on_transport_peer_disconnected)
	if transport.packet_received.is_connected(_on_transport_packet_received):
		transport.packet_received.disconnect(_on_transport_packet_received)


func _init_empty_slots(capacity: int) -> void:
	_slots.clear()
	_slots.resize(capacity)
	_peer_to_slot.clear()


func _set_state(next_state: State) -> void:
	if state == next_state:
		return
	var previous: State = state
	if previous == State.IN_MATCH and next_state != State.IN_MATCH:
		stop_world_sync()
	state = next_state
	state_changed.emit(previous, next_state)


func _maybe_start_lan_beacon(config: Dictionary, is_dedicated: bool) -> void:
	if not bool(config.get("enable_lan_beacon", false)):
		return
	var discovery_port: int = int(config.get("discovery_port", listen_port + 1))
	var broadcast_addr: String = str(config.get("broadcast_address", LanDiscovery.DEFAULT_BROADCAST_ADDRESS))
	var interval: float = float(config.get("beacon_interval_sec", LanDiscovery.BEACON_INTERVAL_SEC))
	lan_discovery.start_broadcasting(
		{
			"protocol_version": PROTOCOL_VERSION,
			"room_id": _room_id,
			"room_name": room_name,
			"player_count": get_connected_player_count(),
			"max_players": max_players,
			"game_mode": game_mode,
			"level_title": active_level_title,
			"game_port": listen_port,
			"is_dedicated": is_dedicated,
			"host_name": str(config.get("host_name", "Dedicated" if is_dedicated else "Host")).left(24),
		},
		discovery_port,
		broadcast_addr,
		interval
	)


func _update_lan_beacon() -> void:
	if lan_discovery == null or not lan_discovery.is_broadcasting():
		return
	lan_discovery.update_beacon({
		"player_count": get_connected_player_count(),
		"level_title": active_level_title,
		"game_mode": game_mode,
	})


func _on_hosted_level_prepared() -> void:
	active_level_document = level_transfer.get_hosted_document()
	active_level_sha256 = level_transfer.get_hosted_sha256()
	var meta: Dictionary = active_level_document.get("meta", {})
	active_level_title = str(meta.get("title", ""))
	for slot: PeerSlot in _slots:
		if slot == null:
			continue
		if role == Role.LISTEN_SERVER and slot.slot_index == 0:
			slot.level_synced = true
			slot.level_progress = 1.0
		else:
			slot.level_synced = false
			slot.level_progress = 0.0
	_update_lan_beacon()
	_broadcast_lobby_state()


func _on_transport_peer_connected(peer_id: int) -> void:
	if role == Role.CLIENT and peer_id == TransportAdapter.SERVER_PEER_ID:
		_send_control(TransportAdapter.SERVER_PEER_ID, ControlMsg.HELLO, _pending_hello)


func _on_transport_peer_disconnected(peer_id: int, _reason: int) -> void:
	_pending_kicks.erase(peer_id)
	if role == Role.CLIENT:
		if peer_id == TransportAdapter.SERVER_PEER_ID and state != State.IDLE:
			var was_in_match: bool = state in [State.TRANSFERRING_LEVEL, State.COUNTDOWN, State.IN_MATCH]
			local_slot_index = -1
			if not was_in_match:
				local_reconnect_token = ""
			_set_state(State.IDLE)
			peer_left.emit(-1, peer_id, "server_disconnected")
			if was_in_match:
				session_error.emit("Disconnected from server during match.")
		return

	if not _peer_to_slot.has(peer_id):
		return
	var slot_idx: int = _peer_to_slot[peer_id]
	_peer_to_slot.erase(peer_id)
	level_transfer.clear_peer_state(peer_id)
	var slot: PeerSlot = _slots[slot_idx]
	if slot == null:
		return
	var in_match_grace: bool = state in [State.TRANSFERRING_LEVEL, State.COUNTDOWN, State.IN_MATCH]
	if in_match_grace and not slot.reconnect_token.is_empty() and reconnect_grace_sec > 0.0:
		slot.connected = false
		slot.disconnected_at_msec = Time.get_ticks_msec()
		slot.peer_id = 0
		if sync_authority != null:
			sync_authority.clear_slot_input(slot_idx)
		if match_rules != null:
			var ps: PlayerSessionState = match_rules.get_player(slot_idx)
			if ps != null:
				ps.connected = false
		peer_left.emit(slot_idx, peer_id, "disconnected_grace")
		peer_disconnected_grace.emit(slot_idx, peer_id, reconnect_grace_sec)
		_update_lan_beacon()
		_broadcast_lobby_state()
		return
	forfeit_slot(slot_idx, "disconnected")


func forfeit_slot(slot_index: int, reason: String = "forfeited") -> void:
	if not is_authority() or slot_index < 0 or slot_index >= _slots.size():
		return
	var slot: PeerSlot = _slots[slot_index]
	if slot == null:
		return
	var peer_id: int = slot.peer_id
	var was_host: bool = slot.is_host
	_slots[slot_index] = null
	if peer_id > 0:
		_peer_to_slot.erase(peer_id)
		level_transfer.clear_peer_state(peer_id)
		if transport != null and transport.is_active():
			transport.disconnect_peer(peer_id, true)
	if sync_authority != null:
		sync_authority.clear_slot_input(slot_index)
	if match_rules != null:
		match_rules.on_player_leave_or_forfeit(slot_index, true)
	if was_host and role == Role.DEDICATED_SERVER:
		_promote_next_host()
	if state == State.LOBBY:
		assign_system_characters(false)
	peer_left.emit(slot_index, peer_id, reason)
	peer_forfeited.emit(slot_index, reason)
	_update_lan_beacon()
	_broadcast_lobby_state()


func _on_transport_packet_received(peer_id: int, channel: int, payload: PackedByteArray) -> void:
	match channel:
		TransportAdapter.CHANNEL_SESSION:
			_handle_session_packet(peer_id, payload)
		TransportAdapter.CHANNEL_LEVEL:
			level_transfer.handle_packet(peer_id, payload)
		_:
			pass


func _handle_session_packet(peer_id: int, payload: PackedByteArray) -> void:
	if payload.is_empty():
		return
	var msg_type: int = int(payload[0])
	var parsed: Variant = JSON.parse_string(payload.slice(1).get_string_from_utf8())
	if not parsed is Dictionary:
		return
	var data: Dictionary = parsed
	match msg_type:
		ControlMsg.HELLO:
			if is_authority():
				_handle_server_hello(peer_id, data)
		ControlMsg.HELLO_ACK:
			if role == Role.CLIENT:
				_handle_client_hello_ack(data)
		ControlMsg.LOBBY_STATE:
			if role == Role.CLIENT:
				_handle_client_lobby_state(data)
		ControlMsg.CLIENT_UPDATE:
			if is_authority():
				_handle_server_client_update(peer_id, data)
		ControlMsg.STATE_TRANSITION:
			if role == Role.CLIENT:
				_handle_client_state_transition(data)
		ControlMsg.PING:
			_send_control(peer_id, ControlMsg.PONG, {"t": int(data.get("t", 0))})
		ControlMsg.PONG:
			_handle_pong(peer_id)
		ControlMsg.DISCONNECT_NOTICE:
			if role == Role.CLIENT:
				connection_rejected.emit(str(data.get("reason", "disconnected")))
		ControlMsg.MATCH_ACTION:
			if is_authority():
				_handle_server_match_action(peer_id, data)
		ControlMsg.MATCH_HUD_SYNC:
			if role == Role.CLIENT:
				client_hud_state = data.duplicate(true)
				match_hud_updated.emit(client_hud_state)


func _handle_server_hello(peer_id: int, data: Dictionary) -> void:
	var client_proto: int = int(data.get("protocol_version", -1))
	if client_proto != PROTOCOL_VERSION:
		_reject_peer(peer_id, "protocol_version_mismatch")
		return
	var req_token: String = str(data.get("reconnect_token", ""))
	var slot_idx: int = -1
	if not req_token.is_empty():
		slot_idx = _find_reconnect_slot(req_token, Time.get_ticks_msec())
	if slot_idx == -1:
		if state != State.LOBBY:
			_reject_peer(peer_id, "match_already_in_progress")
			return
		slot_idx = _find_free_slot()
	if slot_idx == -1:
		_reject_peer(peer_id, "room_full")
		return

	var slot: PeerSlot = _slots[slot_idx]
	var is_reconnect: bool = slot != null
	if slot == null:
		slot = PeerSlot.new()
		slot.slot_index = slot_idx
		slot.reconnect_token = Crypto.new().generate_random_bytes(12).hex_encode()
		if role == Role.DEDICATED_SERVER and not _has_connected_host():
			slot.is_host = true
	slot.peer_id = peer_id
	slot.player_name = str(data.get("player_name", "Player %d" % (slot_idx + 1))).left(24)
	slot.character_id = clampi(int(data.get("character_id", slot_idx)), 0, 3)
	slot.connected = true
	slot.disconnected_at_msec = 0
	slot.last_heartbeat_msec = Time.get_ticks_msec()
	slot.connection_warning = false
	_slots[slot_idx] = slot
	_peer_to_slot[peer_id] = slot_idx
	if not is_reconnect and state == State.LOBBY:
		assign_system_characters(false)

	var ack_payload: Dictionary = {
		"accepted": true,
		"slot_index": slot_idx,
		"reconnect_token": slot.reconnect_token,
		"reconnected": is_reconnect,
		"lobby": get_lobby_snapshot(),
	}
	if is_reconnect and state == State.IN_MATCH:
		if match_rules != null:
			var ps: PlayerSessionState = match_rules.get_player(slot_idx)
			if ps != null:
				ps.connected = true
				ps.peer_id = peer_id
		if sync_authority != null:
			sync_authority.sync_session_slots(get_slots())
			sync_authority.force_full_snapshot(peer_id)
		ack_payload["hydration"] = _build_match_hydration(slot_idx)

	_send_control(peer_id, ControlMsg.HELLO_ACK, ack_payload)
	if is_reconnect:
		peer_reconnected.emit(slot)
	else:
		peer_joined.emit(slot)
	_update_lan_beacon()
	_broadcast_lobby_state()
	if state == State.TRANSFERRING_LEVEL and level_transfer.has_hosted_level():
		level_transfer.send_manifest_to_peer(peer_id)


func _reject_peer(peer_id: int, reason: String) -> void:
	_send_control(peer_id, ControlMsg.HELLO_ACK, {"accepted": false, "reason": reason})
	_pending_kicks[peer_id] = Time.get_ticks_msec() + REJECT_DISCONNECT_DELAY_MSEC


func _handle_client_hello_ack(data: Dictionary) -> void:
	if not bool(data.get("accepted", false)):
		var reason: String = str(data.get("reason", "rejected"))
		connection_rejected.emit(reason)
		stop(reason)
		return
	local_slot_index = int(data.get("slot_index", -1))
	local_reconnect_token = str(data.get("reconnect_token", ""))
	var lobby: Variant = data.get("lobby")
	if lobby is Dictionary:
		_apply_lobby_snapshot(lobby)
	var target_state: State = int(lobby.get("state", State.LOBBY)) as State if lobby is Dictionary else State.LOBBY
	_set_state(target_state)
	if bool(data.get("reconnected", false)):
		var raw_hydration: Variant = data.get("hydration", {})
		last_match_hydration = (raw_hydration as Dictionary).duplicate(true) if raw_hydration is Dictionary else {}
		if sync_client != null:
			sync_client.local_slot = local_slot_index
			sync_client.reset_for_reconnect()
		elif target_state == State.IN_MATCH and _last_sync_controller != null:
			start_world_sync(Callable(), Callable(), _last_sync_controller, _last_sync_rate)
		match_reconnected.emit(local_slot_index, last_match_hydration)


func _handle_client_lobby_state(data: Dictionary) -> void:
	_apply_lobby_snapshot(data)


func _handle_server_client_update(peer_id: int, data: Dictionary) -> void:
	if not _peer_to_slot.has(peer_id):
		return
	var slot: PeerSlot = _slots[_peer_to_slot[peer_id]]
	if slot == null:
		return
	if data.has("player_name"):
		slot.player_name = str(data["player_name"]).left(24)
	if data.has("is_ready"):
		slot.is_ready = bool(data["is_ready"])
	_broadcast_lobby_state()


func _handle_client_state_transition(data: Dictionary) -> void:
	var next_state: State = int(data.get("state", state)) as State
	if next_state == State.COUNTDOWN:
		countdown_remaining_sec = float(data.get("countdown_sec", countdown_duration_sec))
	elif next_state == State.POST_MATCH:
		var raw_res: Variant = data.get("results", {})
		last_match_results = (raw_res as Dictionary).duplicate(true) if raw_res is Dictionary else {}
	_set_state(next_state)
	if next_state == State.IN_MATCH:
		match_started.emit(active_level_sha256)
	elif next_state == State.POST_MATCH:
		match_results_received.emit(last_match_results)


func _handle_pong(peer_id: int) -> void:
	if not is_authority() or not _peer_to_slot.has(peer_id):
		return
	var slot: PeerSlot = _slots[_peer_to_slot[peer_id]]
	if slot != null:
		slot.last_heartbeat_msec = Time.get_ticks_msec()
		slot.connection_warning = false


func _apply_lobby_snapshot(snapshot: Dictionary) -> void:
	_room_id = str(snapshot.get("room_id", _room_id))
	room_name = str(snapshot.get("room_name", room_name))
	game_mode = str(snapshot.get("game_mode", game_mode))
	rules_profile = str(snapshot.get("rules_profile", rules_profile))
	max_players = clampi(int(snapshot.get("max_players", max_players)), 2, 4)
	active_level_title = str(snapshot.get("level_title", ""))
	active_level_sha256 = str(snapshot.get("level_sha256", ""))
	_slots.clear()
	_slots.resize(max_players)
	_peer_to_slot.clear()
	var slot_rows: Variant = snapshot.get("slots", [])
	if slot_rows is Array:
		for row: Variant in slot_rows:
			if not row is Dictionary:
				continue
			var slot: PeerSlot = PeerSlot.from_public_dict(row)
			if slot.slot_index >= 0 and slot.slot_index < _slots.size():
				_slots[slot.slot_index] = slot
				if slot.peer_id > 0:
					_peer_to_slot[slot.peer_id] = slot.slot_index
	lobby_updated.emit(get_lobby_snapshot())


func _broadcast_lobby_state() -> void:
	var snapshot: Dictionary = get_lobby_snapshot()
	lobby_updated.emit(snapshot)
	if is_authority():
		_broadcast_control(ControlMsg.LOBBY_STATE, snapshot)


func _broadcast_state_transition(next_state: State, extra: Dictionary = {}) -> void:
	var payload: Dictionary = extra.duplicate()
	payload["state"] = next_state
	_broadcast_control(ControlMsg.STATE_TRANSITION, payload)


func _send_control(peer_id: int, msg_type: int, data: Dictionary) -> Error:
	if transport == null or not transport.is_active():
		return ERR_UNCONFIGURED
	var payload: PackedByteArray = PackedByteArray([msg_type])
	payload.append_array(JSON.stringify(data).to_utf8_buffer())
	return transport.send_packet(
		peer_id,
		TransportAdapter.CHANNEL_SESSION,
		payload,
		TransportAdapter.TransferMode.RELIABLE_ORDERED
	)


func _broadcast_control(msg_type: int, data: Dictionary) -> void:
	if transport == null or not transport.is_active():
		return
	var payload: PackedByteArray = PackedByteArray([msg_type])
	payload.append_array(JSON.stringify(data).to_utf8_buffer())
	transport.broadcast(TransportAdapter.CHANNEL_SESSION, payload, TransportAdapter.TransferMode.RELIABLE_ORDERED)


func _on_level_transfer_progress(peer_id: int, received_chunks: int, total_chunks: int) -> void:
	var progress: float = float(received_chunks) / float(maxi(1, total_chunks))
	level_transfer_progress.emit(peer_id, progress)


func _on_server_peer_upload_progress(peer_id: int, sent_chunks: int, total_chunks: int) -> void:
	if not is_authority() or not _peer_to_slot.has(peer_id):
		return
	var slot: PeerSlot = _slots[_peer_to_slot[peer_id]]
	if slot == null:
		return
	slot.level_progress = clampf(float(sent_chunks) / float(maxi(1, total_chunks)), 0.0, 1.0)
	level_transfer_progress.emit(peer_id, slot.level_progress)
	_broadcast_lobby_state()


func _handle_server_match_action(peer_id: int, data: Dictionary) -> void:
	if not _peer_to_slot.has(peer_id):
		return
	var slot_idx: int = _peer_to_slot[peer_id]
	var slot: PeerSlot = get_slot(slot_idx)
	var action: String = str(data.get("action", ""))
	if role == Role.DEDICATED_SERVER and slot != null and slot.is_host:
		if action == "host_start_match":
			begin_level_transfer()
			return
		elif action == "host_rematch":
			rematch()
			return
		elif action == "host_return_lobby":
			return_to_lobby()
			return
		elif action == "host_set_rules":
			set_rules_profile(str(data.get("profile", "smb1_versus")), str(data.get("mode", "")))
			return
	if match_rules == null or state != State.IN_MATCH:
		return
	if action == "restart_self":
		var res: Dictionary = match_rules.request_individual_restart(slot_idx)
		sync_match_hud_state()
		if bool(res.get("full_reset", false)):
			match_restart_requested.emit("full", slot_idx)
		elif bool(res.get("restarted", false)):
			match_restart_requested.emit("individual", slot_idx)
	elif action == "vote_restart":
		var res: Dictionary = match_rules.cast_restart_vote(slot_idx)
		sync_match_hud_state()
		if bool(res.get("triggered", false)):
			match_restart_requested.emit("full", slot_idx)
	elif action == "withdraw_vote":
		match_rules.withdraw_restart_vote(slot_idx)
		sync_match_hud_state()
	elif action == "coop_respawn":
		var opt: MatchRoomState.CoopRespawnOption = clampi(
			int(data.get("option", MatchRoomState.CoopRespawnOption.START)), 0, 2
		) as MatchRoomState.CoopRespawnOption
		var mate: int = int(data.get("teammate_slot", -1))
		var res: Dictionary = match_rules.resolve_coop_respawn(slot_idx, opt, mate)
		sync_match_hud_state()
		coop_respawn_requested.emit(slot_idx, int(opt), mate, res)


func _on_client_level_ready(sha256: String, _cache_path: String, document: Dictionary, from_cache: bool) -> void:
	active_level_sha256 = sha256
	active_level_document = document
	level_ready_for_match.emit(sha256, document, from_cache)


func _on_server_peer_level_ready(peer_id: int, sha256: String, _from_cache: bool) -> void:
	if not is_authority() or sha256 != active_level_sha256:
		return
	if _peer_to_slot.has(peer_id):
		var slot: PeerSlot = _slots[_peer_to_slot[peer_id]]
		if slot != null:
			slot.level_synced = true
			slot.level_progress = 1.0
	_broadcast_lobby_state()
	_check_all_peers_level_ready()


func _on_level_transfer_failed(peer_id: int, reason: String) -> void:
	session_error.emit("Level transfer failed (peer %d): %s" % [peer_id, reason])


func _check_all_peers_level_ready() -> void:
	if not is_authority() or state != State.TRANSFERRING_LEVEL:
		return
	var connected_count: int = 0
	for slot: PeerSlot in _slots:
		if slot == null or not slot.connected:
			continue
		connected_count += 1
		if not slot.level_synced:
			return
	if connected_count == 0:
		return
	if auto_start_countdown:
		start_countdown()


func _enter_in_match() -> void:
	_set_state(State.IN_MATCH)
	_broadcast_state_transition(State.IN_MATCH)
	match_started.emit(active_level_sha256)


func _process_pending_kicks(now_msec: int) -> void:
	if _pending_kicks.is_empty():
		return
	var to_disconnect: Array[int] = []
	for peer_id: int in _pending_kicks:
		if now_msec >= _pending_kicks[peer_id]:
			to_disconnect.append(peer_id)
	for peer_id: int in to_disconnect:
		_pending_kicks.erase(peer_id)
		transport.disconnect_peer(peer_id, false)


func _poll_server_heartbeats(delta: float, now_msec: int) -> void:
	_heartbeat_elapsed += delta
	var send_ping: bool = _heartbeat_elapsed >= HEARTBEAT_INTERVAL_SEC
	if send_ping:
		_heartbeat_elapsed = 0.0
		_broadcast_control(ControlMsg.PING, {"t": now_msec})
	for slot: PeerSlot in _slots:
		if slot == null:
			continue
		if not slot.connected:
			if now_msec - slot.disconnected_at_msec > int(reconnect_grace_sec * 1000.0):
				forfeit_slot(slot.slot_index, "reconnect_grace_expired")
			continue
		if role == Role.LISTEN_SERVER and slot.slot_index == 0:
			continue
		slot.rtt_ms = transport.get_peer_rtt_ms(slot.peer_id)
		slot.packet_loss = transport.get_peer_packet_loss(slot.peer_id)
		var elapsed_msec: int = now_msec - slot.last_heartbeat_msec
		slot.connection_warning = elapsed_msec >= int(SOFT_WARNING_TIMEOUT_SEC * 1000.0)
		if elapsed_msec >= int(PEER_DROP_TIMEOUT_SEC * 1000.0):
			transport.disconnect_peer(slot.peer_id, true)
	if send_ping and state == State.LOBBY:
		_broadcast_lobby_state()


func _poll_client_heartbeats(delta: float) -> void:
	if state == State.IDLE or state == State.CONNECTING:
		return
	_heartbeat_elapsed += delta
	if _heartbeat_elapsed >= HEARTBEAT_INTERVAL_SEC:
		_heartbeat_elapsed = 0.0
		_send_control(TransportAdapter.SERVER_PEER_ID, ControlMsg.PING, {"t": Time.get_ticks_msec()})


func _find_free_slot() -> int:
	for i: int in _slots.size():
		if _slots[i] == null:
			return i
	return -1


func _find_reconnect_slot(token: String, now_msec: int) -> int:
	for i: int in _slots.size():
		var slot: PeerSlot = _slots[i]
		if slot != null and not slot.connected and slot.reconnect_token == token:
			if now_msec - slot.disconnected_at_msec <= int(reconnect_grace_sec * 1000.0):
				return i
	return -1


func _build_match_hydration(slot_idx: int) -> Dictionary:
	var hydration: Dictionary = {
		"slot_index": slot_idx,
		"server_tick": GM.tick_count,
		"level_sha256": active_level_sha256,
		"level_title": active_level_title,
	}
	if match_rules == null:
		return hydration
	var broken: Array[String] = []
	for coord_key: Variant in match_rules.zones.broken_tiles:
		if coord_key is Vector2i:
			var c: Vector2i = coord_key as Vector2i
			broken.append("%d,%d" % [c.x, c.y])
		else:
			broken.append(str(coord_key))
	var unlocked: Array[String] = []
	for door_id: Variant in match_rules.ownership.unlocked_doors:
		unlocked.append(str(door_id))
	var slots_summary: Dictionary = {}
	for ps_slot: Variant in match_rules.players:
		var ps: PlayerSessionState = match_rules.players[ps_slot]
		if ps == null:
			continue
		slots_summary[str(ps.slot_index)] = {
			"keys": match_rules.ownership.key_count_for_slot(ps.slot_index),
			"lives_active": ps.lives_active,
			"lives_remaining": ps.lives_remaining,
			"forfeited": ps.forfeited,
			"zone_id": ps.zone_id,
		}
	hydration["remaining_ticks"] = match_rules.remaining_ticks
	hydration["phase"] = match_rules.phase
	hydration["winner_slot"] = match_rules.winner_slot
	hydration["warps_locked"] = match_rules.warps_locked
	hydration["broken_tiles"] = broken
	hydration["unlocked_doors"] = unlocked
	hydration["onoff_state"] = match_rules.zones.get_onoff("MAIN", match_rules.rules)
	hydration["black_flag_slot"] = match_rules.ownership.goal_qualified_slot
	hydration["slots"] = slots_summary
	return hydration


func _has_connected_host() -> bool:
	for slot: PeerSlot in _slots:
		if slot != null and slot.connected and slot.is_host:
			return true
	return false


func _promote_next_host() -> void:
	for slot: PeerSlot in _slots:
		if slot != null and slot.connected:
			slot.is_host = true
			return

## The runtime starts synchronization after its level is initialized.
func start_world_sync(input_sink: Callable = Callable(), slot_owner: Callable = Callable(),
		controller: PresentationController = null, rate: int = 20) -> Error:
	if state != State.IN_MATCH:
		return ERR_UNCONFIGURED
	stop_world_sync()
	if is_authority():
		if not input_sink.is_valid():
			return ERR_INVALID_PARAMETER
		sync_authority = SyncAuthority.new(transport, input_sink, rate, slot_owner)
		sync_authority.sync_session_slots(get_slots())
	elif role == Role.CLIENT and controller != null:
		_last_sync_controller = controller
		_last_sync_rate = rate
		sync_client = SyncClient.new(transport, controller)
		sync_client.local_slot = local_slot_index
		if sync_client.jitter_buffer != null:
			sync_client.jitter_buffer.set_snapshot_rate(rate)
	else:
		return ERR_INVALID_PARAMETER
	return OK


func start_authority_runtime_sync(rate: int = 20) -> Error:
	var err: Error = start_world_sync(GM.submit_external_slot, GM.set_external_slot, null, rate)
	if err == OK and sync_authority != null:
		sync_authority.bind_world_hooks()
	return err


func step_authority_sync(tick: int, clock: int = 0, flags: int = 0) -> void:
	if sync_authority == null:
		return
	var centers: Dictionary = sync_authority.collect_player_centers(get_slots())
	advance_authority_sync(tick, GM.instances, centers, clock, flags)


func advance_authority_sync(tick: int, entities: Array[GMObject], centers: Dictionary,
		clock: int = 0, flags: int = 0) -> void:
	if sync_authority != null:
		sync_authority.sync_session_slots(get_slots())
		sync_authority.after_tick(tick, entities, centers, clock, flags)


func stop_world_sync() -> void:
	stop_match_rules()
	if sync_authority != null:
		sync_authority.dispose()
		sync_authority = null
	if sync_client != null:
		sync_client.dispose()
		sync_client = null


func request_coop_respawn(option: int, target_teammate_slot: int = -1) -> Dictionary:
	if state != State.IN_MATCH:
		return {}
	if is_authority():
		if match_rules == null or local_slot_index < 0:
			return {}
		var opt: MatchRoomState.CoopRespawnOption = clampi(option, 0, 2) as MatchRoomState.CoopRespawnOption
		var res: Dictionary = match_rules.resolve_coop_respawn(local_slot_index, opt, target_teammate_slot)
		sync_match_hud_state()
		coop_respawn_requested.emit(local_slot_index, int(opt), target_teammate_slot, res)
		return res
	_send_control(
		TransportAdapter.SERVER_PEER_ID,
		ControlMsg.MATCH_ACTION,
		{"action": "coop_respawn", "option": option, "teammate_slot": target_teammate_slot}
	)
	return {"pending": true}


func start_match_rules(config: MultiplayerRulesConfig = null, time_limit_sec: int = 300) -> MatchRoomState:
	stop_match_rules()
	var resolved_cfg: MultiplayerRulesConfig = (
		config if config != null else MultiplayerRulesConfig.from_profile(rules_profile, G.apariencia)
	)
	match_rules = MatchRoomState.new(resolved_cfg)
	var slot_configs: Array[Dictionary] = []
	for slot: PeerSlot in _slots:
		if slot != null and slot.connected:
			slot_configs.append({
				"slot": slot.slot_index,
				"peer_id": slot.peer_id,
				"join_order": slot.slot_index,
				"character": slot.character_id,
			})
	match_rules.initialize_match(slot_configs, time_limit_sec)
	if is_authority():
		_match_driver = MatchDriver.new()
		_match_driver.bind_world_hooks(match_rules, sync_authority)
	return match_rules


func rebind_match_driver() -> void:
	if not is_authority() or match_rules == null:
		return
	if _match_driver == null:
		_match_driver = MatchDriver.new()
	_match_driver.bind_world_hooks(match_rules, sync_authority)


func stop_match_rules() -> void:
	if _match_driver != null:
		_match_driver.unbind_world_hooks()
		_match_driver = null
	match_rules = null
