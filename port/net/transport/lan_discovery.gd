class_name LanDiscovery
extends RefCounted
## UDP broadcast beacon and listener for local area network room discovery.

signal room_discovered(room: Dictionary)
signal room_expired(room_key: String)
signal rooms_changed(rooms: Array[Dictionary])

const BEACON_MAGIC: String = "SMMNE_LAN_V1"
const DEFAULT_DISCOVERY_PORT: int = 7778
const DEFAULT_BROADCAST_ADDRESS: String = "255.255.255.255"
const BEACON_INTERVAL_SEC: float = 1.0
const ROOM_EXPIRY_SEC: float = 4.0
const MAX_BEACON_BYTES: int = 1024

var _broadcaster: PacketPeerUDP = null
var _listener: PacketPeerUDP = null
var _beacon_payload: Dictionary = {}
var _beacon_interval_sec: float = BEACON_INTERVAL_SEC
var _beacon_elapsed: float = 0.0
var _room_expiry_sec: float = ROOM_EXPIRY_SEC
var _rooms: Dictionary[String, Dictionary] = {}


func start_broadcasting(
	beacon_info: Dictionary,
	discovery_port: int = DEFAULT_DISCOVERY_PORT,
	broadcast_address: String = DEFAULT_BROADCAST_ADDRESS,
	interval_sec: float = BEACON_INTERVAL_SEC
) -> Error:
	stop_broadcasting()
	if discovery_port < 1 or discovery_port > 65535:
		return ERR_INVALID_PARAMETER
	var target_ip: String = broadcast_address.strip_edges()
	if target_ip.is_empty():
		target_ip = DEFAULT_BROADCAST_ADDRESS
	var udp: PacketPeerUDP = PacketPeerUDP.new()
	udp.set_broadcast_enabled(true)
	var err: Error = udp.set_dest_address(target_ip, discovery_port)
	if err != OK:
		udp.close()
		return err
	_broadcaster = udp
	_beacon_interval_sec = maxf(0.1, interval_sec)
	_beacon_elapsed = 0.0
	_beacon_payload = _sanitize_beacon(beacon_info)
	return broadcast_now()


func update_beacon(updates: Dictionary) -> void:
	if _broadcaster == null:
		return
	var merged: Dictionary = _beacon_payload.duplicate()
	for key: String in updates:
		merged[key] = updates[key]
	_beacon_payload = _sanitize_beacon(merged)
	broadcast_now()


func broadcast_now() -> Error:
	if _broadcaster == null:
		return ERR_UNCONFIGURED
	var raw: PackedByteArray = JSON.stringify(_beacon_payload).to_utf8_buffer()
	if raw.size() > MAX_BEACON_BYTES:
		return ERR_INVALID_DATA
	return _broadcaster.put_packet(raw)


func stop_broadcasting() -> void:
	if _broadcaster != null:
		_broadcaster.close()
		_broadcaster = null
	_beacon_payload.clear()
	_beacon_elapsed = 0.0


func start_listening(discovery_port: int = DEFAULT_DISCOVERY_PORT, bind_address: String = "*") -> Error:
	stop_listening()
	if discovery_port < 1 or discovery_port > 65535:
		return ERR_INVALID_PARAMETER
	var udp: PacketPeerUDP = PacketPeerUDP.new()
	var err: Error = udp.bind(discovery_port, bind_address)
	if err != OK:
		udp.close()
		return err
	_listener = udp
	return OK


func stop_listening() -> void:
	if _listener != null:
		_listener.close()
		_listener = null
	if not _rooms.is_empty():
		_rooms.clear()
		rooms_changed.emit(get_rooms())


func set_room_expiry_sec(expiry_sec: float) -> void:
	_room_expiry_sec = maxf(0.5, expiry_sec)


func poll(delta: float) -> void:
	if _broadcaster != null:
		_beacon_elapsed += delta
		if _beacon_elapsed >= _beacon_interval_sec:
			_beacon_elapsed = 0.0
			broadcast_now()
	if _listener != null:
		_poll_listener()


func get_rooms() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for key: String in _rooms:
		result.append(_rooms[key].duplicate())
	return result


func is_broadcasting() -> bool:
	return _broadcaster != null


func is_listening() -> bool:
	return _listener != null


func dispose() -> void:
	stop_broadcasting()
	stop_listening()


func _poll_listener() -> void:
	var changed: bool = false
	var now_msec: int = Time.get_ticks_msec()
	while _listener != null and _listener.get_available_packet_count() > 0:
		var raw: PackedByteArray = _listener.get_packet()
		var sender_ip: String = _listener.get_packet_ip()
		if sender_ip.is_empty():
			sender_ip = "127.0.0.1"
		if raw.is_empty() or raw.size() > MAX_BEACON_BYTES:
			continue
		var parsed: Variant = JSON.parse_string(raw.get_string_from_utf8())
		if not parsed is Dictionary:
			continue
		var room: Dictionary = _parse_beacon(parsed, sender_ip, now_msec)
		if room.is_empty():
			continue
		var key: String = str(room["room_key"])
		_rooms[key] = room
		room_discovered.emit(room.duplicate())
		changed = true

	var expiry_msec: int = int(_room_expiry_sec * 1000.0)
	var expired_keys: Array[String] = []
	for key: String in _rooms:
		var last_seen: int = int(_rooms[key].get("last_seen_msec", 0))
		if now_msec - last_seen > expiry_msec:
			expired_keys.append(key)
	for key: String in expired_keys:
		_rooms.erase(key)
		room_expired.emit(key)
		changed = true
	if changed:
		rooms_changed.emit(get_rooms())


static func _sanitize_beacon(info: Dictionary) -> Dictionary:
	return {
		"magic": BEACON_MAGIC,
		"protocol_version": int(info.get("protocol_version", 1)),
		"room_id": str(info.get("room_id", "")).left(64),
		"room_name": str(info.get("room_name", "SMMNE Room")).left(48),
		"player_count": clampi(int(info.get("player_count", 0)), 0, 4),
		"max_players": clampi(int(info.get("max_players", 4)), 1, 4),
		"game_mode": str(info.get("game_mode", "smb1_versus")).left(32),
		"level_title": str(info.get("level_title", "")).left(64),
		"game_port": clampi(int(info.get("game_port", 7777)), 1, 65535),
		"is_dedicated": bool(info.get("is_dedicated", false)),
		"host_name": str(info.get("host_name", "")).left(24),
	}


static func _parse_beacon(data: Dictionary, sender_ip: String, now_msec: int) -> Dictionary:
	if str(data.get("magic", "")) != BEACON_MAGIC:
		return {}
	var game_port: int = int(data.get("game_port", 0))
	if game_port < 1 or game_port > 65535:
		return {}
	var max_players: int = int(data.get("max_players", 0))
	if max_players < 1 or max_players > 4:
		return {}
	var room_key: String = "%s:%d" % [sender_ip, game_port]
	return {
		"room_key": room_key,
		"address": sender_ip,
		"game_port": game_port,
		"protocol_version": int(data.get("protocol_version", 1)),
		"room_id": str(data.get("room_id", "")),
		"room_name": str(data.get("room_name", "SMMNE Room")),
		"player_count": clampi(int(data.get("player_count", 0)), 0, max_players),
		"max_players": max_players,
		"game_mode": str(data.get("game_mode", "smb1_versus")),
		"level_title": str(data.get("level_title", "")),
		"is_dedicated": bool(data.get("is_dedicated", false)),
		"host_name": str(data.get("host_name", "")).left(24),
		"last_seen_msec": now_msec,
	}
