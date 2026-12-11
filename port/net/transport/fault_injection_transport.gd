# gdlint:ignore=max-public-methods
class_name FaultInjectionTransport
extends TransportAdapter
## Deterministic virtual-time loopback transport with latency, jitter, packet loss, and partition injection.

var peer_id: int = SERVER_PEER_ID
var one_way_latency_ms: float = 0.0
var jitter_ms: float = 0.0
var packet_loss_rate: float = 0.0
var reliable_retransmit_ms: float = 80.0
var partitioned: bool = false

var dropped_packets: int = 0
var delayed_packets: int = 0

var _is_server: bool = false
var _active: bool = false
var _routes: Dictionary = {}
var _queue: Array[Dictionary] = []
var _clock_ms: float = 0.0
var _bytes_sent: int = 0
var _bytes_received: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _send_seq_by_channel: Dictionary = {}
var _recv_unreliable_seq: Dictionary = {}
var _recv_reliable_next_seq: Dictionary = {}
var _recv_reliable_hold: Dictionary = {}


func _init(local_id: int = SERVER_PEER_ID, as_server: bool = false, seed_val: int = 12345) -> void:
	peer_id = local_id
	_is_server = as_server
	_active = true
	_rng.seed = seed_val


func configure_impairment(
	rtt_ms: float,
	jitter_ms_total: float,
	loss_rate: float,
	seed_val: int = 12345
) -> void:
	one_way_latency_ms = maxf(0.0, rtt_ms * 0.5)
	jitter_ms = maxf(0.0, jitter_ms_total * 0.5)
	packet_loss_rate = clampf(loss_rate, 0.0, 1.0)
	_rng.seed = seed_val


func link_peer(remote_id: int, target: FaultInjectionTransport) -> void:
	if target == null:
		return
	_routes[remote_id] = target


func unlink_peer(remote_id: int, emit_disconnect: bool = true) -> void:
	if _routes.has(remote_id):
		_routes.erase(remote_id)
		if emit_disconnect:
			peer_disconnected.emit(remote_id, DISCONNECT_NORMAL)


func advance(delta: float) -> void:
	_clock_ms += maxf(delta, 0.0) * 1000.0
	poll()


func host(_port: int, _max_clients: int) -> Error:
	_is_server = true
	_active = true
	return OK


func connect_to(_address: String, _port: int) -> Error:
	_is_server = false
	_active = true
	return OK


func disconnect_peer(target_peer_id: int, _force: bool = false) -> void:
	unlink_peer(target_peer_id, true)


func disconnect_all() -> void:
	for remote_id: int in _routes.keys():
		_routes.erase(remote_id)
	_queue.clear()
	_send_seq_by_channel.clear()
	_recv_unreliable_seq.clear()
	_recv_reliable_next_seq.clear()
	_recv_reliable_hold.clear()
	_active = false


func poll() -> void:
	if not _active or _queue.is_empty():
		return
	var ready: Array[Dictionary] = []
	var remaining: Array[Dictionary] = []
	for pkt: Dictionary in _queue:
		if float(pkt["deliver_ms"]) <= _clock_ms:
			ready.append(pkt)
		else:
			remaining.append(pkt)
	_queue = remaining
	ready.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if is_equal_approx(float(a["deliver_ms"]), float(b["deliver_ms"])):
			return int(a["seq"]) < int(b["seq"])
		return float(a["deliver_ms"]) < float(b["deliver_ms"])
	)
	for pkt: Dictionary in ready:
		_deliver_to_self(pkt)


func send_packet(
	target_peer_id: int,
	channel: int,
	payload: PackedByteArray,
	mode: TransferMode
) -> Error:
	if not _active:
		return ERR_UNCONFIGURED
	if channel < 0 or channel >= CHANNEL_COUNT:
		return ERR_INVALID_PARAMETER
	var target: FaultInjectionTransport = _routes.get(target_peer_id) as FaultInjectionTransport
	if target == null or not target._active:
		return ERR_CONNECTION_ERROR
	_bytes_sent += payload.size()
	if partitioned or target.partitioned:
		dropped_packets += 1
		return OK

	var seq_key: Vector2i = Vector2i(target_peer_id, channel)
	var seq: int = int(_send_seq_by_channel.get(seq_key, 0)) + 1
	_send_seq_by_channel[seq_key] = seq

	var lost: bool = packet_loss_rate > 0.0 and _rng.randf() < packet_loss_rate
	if lost and mode != TransferMode.RELIABLE_ORDERED:
		dropped_packets += 1
		return OK

	var jitter_offset: float = _rng.randf_range(-jitter_ms, jitter_ms) if jitter_ms > 0.0 else 0.0
	var delay_ms: float = maxf(0.0, one_way_latency_ms + jitter_offset)
	if lost and mode == TransferMode.RELIABLE_ORDERED:
		delay_ms += reliable_retransmit_ms
	if delay_ms > 0.0:
		delayed_packets += 1

	target._enqueue_packet({
		"sender_id": peer_id,
		"channel": channel,
		"mode": mode,
		"seq": seq,
		"payload": payload.duplicate(),
		"deliver_ms": target._clock_ms + delay_ms,
	})
	return OK


func broadcast(
	channel: int,
	payload: PackedByteArray,
	mode: TransferMode,
	exclude_peer: int = -1
) -> void:
	for remote_id: int in _routes.keys():
		if int(remote_id) != exclude_peer:
			send_packet(int(remote_id), channel, payload, mode)


func is_server() -> bool:
	return _is_server


func is_active() -> bool:
	return _active


func get_local_peer_id() -> int:
	return peer_id


func get_connected_peers() -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for remote_id: int in _routes.keys():
		out.append(int(remote_id))
	return out


func get_peer_rtt_ms(_target_peer_id: int) -> float:
	return one_way_latency_ms * 2.0


func get_peer_packet_loss(_target_peer_id: int) -> float:
	return packet_loss_rate


func get_bytes_sent() -> int:
	return _bytes_sent


func get_bytes_received() -> int:
	return _bytes_received


func dispose() -> void:
	disconnect_all()


func _enqueue_packet(pkt: Dictionary) -> void:
	_queue.append(pkt)


func _deliver_to_self(pkt: Dictionary) -> void:
	var sender_id: int = int(pkt["sender_id"])
	var channel: int = int(pkt["channel"])
	var mode: int = int(pkt["mode"])
	var seq: int = int(pkt["seq"])
	var payload: PackedByteArray = pkt["payload"] as PackedByteArray
	var key: Vector2i = Vector2i(sender_id, channel)

	if mode == TransferMode.UNRELIABLE_SEQUENCED:
		var last_seq: int = int(_recv_unreliable_seq.get(key, 0))
		if seq <= last_seq:
			dropped_packets += 1
			return
		_recv_unreliable_seq[key] = seq
		_bytes_received += payload.size()
		packet_received.emit(sender_id, channel, payload)
		return

	if mode == TransferMode.RELIABLE_ORDERED:
		var next_expected: int = int(_recv_reliable_next_seq.get(key, 1))
		var held: Dictionary = _recv_reliable_hold.get(key, {})
		held[seq] = payload
		while held.has(next_expected):
			var ready_payload: PackedByteArray = held[next_expected] as PackedByteArray
			held.erase(next_expected)
			next_expected += 1
			_bytes_received += ready_payload.size()
			packet_received.emit(sender_id, channel, ready_payload)
		_recv_reliable_next_seq[key] = next_expected
		_recv_reliable_hold[key] = held
		return

	_bytes_received += payload.size()
	packet_received.emit(sender_id, channel, payload)
