class_name TransportAdapter
extends RefCounted
## Abstract peer transport contract decoupled from underlying ENet/relay backends.

signal peer_connected(peer_id: int)
signal peer_disconnected(peer_id: int, reason: int)
signal packet_received(peer_id: int, channel: int, payload: PackedByteArray)

enum TransferMode {
	RELIABLE_ORDERED,
	UNRELIABLE_SEQUENCED,
	UNRELIABLE,
}

const CHANNEL_SESSION: int = 0
const CHANNEL_LEVEL: int = 1
const CHANNEL_EVENTS: int = 2
const CHANNEL_INPUT: int = 3
const CHANNEL_SNAPSHOT: int = 4
const CHANNEL_COUNT: int = 5

const SERVER_PEER_ID: int = 1
const DISCONNECT_NORMAL: int = 0
const DISCONNECT_TIMEOUT: int = 1
const DISCONNECT_KICKED: int = 2
const DISCONNECT_PROTOCOL_MISMATCH: int = 3


func host(_port: int, _max_clients: int) -> Error:
	push_error("TransportAdapter.host() must be implemented by subclass.")
	return ERR_UNAVAILABLE


func connect_to(_address: String, _port: int) -> Error:
	push_error("TransportAdapter.connect_to() must be implemented by subclass.")
	return ERR_UNAVAILABLE


func disconnect_peer(_peer_id: int, _force: bool = false) -> void:
	pass


func disconnect_all() -> void:
	pass


func poll() -> void:
	pass


func send_packet(_peer_id: int, _channel: int, _payload: PackedByteArray, _mode: TransferMode) -> Error:
	push_error("TransportAdapter.send_packet() must be implemented by subclass.")
	return ERR_UNAVAILABLE


func broadcast(_channel: int, _payload: PackedByteArray, _mode: TransferMode, _exclude_peer: int = -1) -> void:
	pass


func is_server() -> bool:
	return false


func is_active() -> bool:
	return false


func get_local_peer_id() -> int:
	return 0


func get_connected_peers() -> PackedInt32Array:
	return PackedInt32Array()


func get_peer_rtt_ms(_peer_id: int) -> float:
	return 0.0


func get_peer_packet_loss(_peer_id: int) -> float:
	return 0.0


func get_bytes_sent() -> int:
	return 0


func get_bytes_received() -> int:
	return 0


func dispose() -> void:
	disconnect_all()
