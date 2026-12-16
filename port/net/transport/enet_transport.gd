class_name EnetTransport
extends TransportAdapter
## ENetMultiplayerPeer transport supporting 5 logical channels without SceneTree binding.

var _peer: ENetMultiplayerPeer = null
var _is_server: bool = false
var _active: bool = false
var _bound_port: int = 0
var _connected_peers: Dictionary[int, bool] = {}
var _bytes_sent: int = 0
var _bytes_received: int = 0


func host(port: int, max_clients: int) -> Error:
	disconnect_all()
	if port < 1 or port > 65535 or max_clients < 1:
		return ERR_INVALID_PARAMETER
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var err: Error = peer.create_server(port, max_clients, CHANNEL_COUNT)
	if err != OK:
		return err
	_peer = peer
	_is_server = true
	_active = true
	_bound_port = port
	_connect_peer_signals()
	return OK


func connect_to(address: String, port: int) -> Error:
	disconnect_all()
	if address.strip_edges().is_empty() or port < 1 or port > 65535:
		return ERR_INVALID_PARAMETER
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var err: Error = peer.create_client(address.strip_edges(), port, CHANNEL_COUNT)
	if err != OK:
		return err
	_peer = peer
	_is_server = false
	_active = true
	_bound_port = port
	_connect_peer_signals()
	return OK


func disconnect_peer(peer_id: int, force: bool = false) -> void:
	if _peer == null or not _connected_peers.has(peer_id):
		return
	_peer.disconnect_peer(peer_id, force)


func disconnect_all() -> void:
	if _peer != null:
		if _peer.peer_connected.is_connected(_on_peer_connected):
			_peer.peer_connected.disconnect(_on_peer_connected)
		if _peer.peer_disconnected.is_connected(_on_peer_disconnected):
			_peer.peer_disconnected.disconnect(_on_peer_disconnected)
		_peer.close()
		_peer = null
	_connected_peers.clear()
	_is_server = false
	_active = false
	_bound_port = 0


func poll() -> void:
	if _peer == null:
		return
	if _peer.get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED:
		_peer.poll()
	if _peer == null:
		return
	if _peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
		# Failed connections may close without a peer_disconnected signal.
		var notify_client: bool = not _is_server and _active
		disconnect_all()
		if notify_client:
			peer_disconnected.emit(SERVER_PEER_ID, DISCONNECT_TIMEOUT)
		return
	while _peer != null and _peer.get_available_packet_count() > 0:
		var sender_id: int = _peer.get_packet_peer()
		var channel: int = _peer.get_packet_channel()
		var payload: PackedByteArray = _peer.get_packet()
		_bytes_received += payload.size()
		packet_received.emit(sender_id, channel, payload)


func send_packet(peer_id: int, channel: int, payload: PackedByteArray, mode: TransferMode) -> Error:
	if _peer == null or not _active:
		return ERR_UNCONFIGURED
	if channel < 0 or channel >= CHANNEL_COUNT:
		return ERR_INVALID_PARAMETER
	if _peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return ERR_CONNECTION_ERROR
	_peer.transfer_channel = channel
	_peer.transfer_mode = _to_godot_transfer_mode(mode)
	_peer.set_target_peer(peer_id)
	var err: Error = _peer.put_packet(payload)
	if err == OK:
		_bytes_sent += payload.size()
	return err


func broadcast(channel: int, payload: PackedByteArray, mode: TransferMode, exclude_peer: int = -1) -> void:
	if _peer == null or not _active:
		return
	if _is_server:
		for peer_id: int in _connected_peers.keys():
			if peer_id != exclude_peer:
				send_packet(peer_id, channel, payload, mode)
	elif SERVER_PEER_ID != exclude_peer and _connected_peers.has(SERVER_PEER_ID):
		send_packet(SERVER_PEER_ID, channel, payload, mode)


func is_server() -> bool:
	return _is_server


func is_active() -> bool:
	return _active


func get_local_peer_id() -> int:
	if _peer == null:
		return 0
	return _peer.get_unique_id()


func get_connected_peers() -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for peer_id: int in _connected_peers.keys():
		out.append(peer_id)
	return out


func get_peer_rtt_ms(peer_id: int) -> float:
	if _peer == null or not _connected_peers.has(peer_id):
		return 0.0
	var enet_peer: ENetPacketPeer = _peer.get_peer(peer_id)
	if enet_peer == null:
		return 0.0
	return float(enet_peer.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))


func get_peer_packet_loss(peer_id: int) -> float:
	if _peer == null or not _connected_peers.has(peer_id):
		return 0.0
	var enet_peer: ENetPacketPeer = _peer.get_peer(peer_id)
	if enet_peer == null:
		return 0.0
	var raw_loss: float = float(enet_peer.get_statistic(ENetPacketPeer.PEER_PACKET_LOSS))
	return raw_loss / float(ENetPacketPeer.PACKET_LOSS_SCALE)


func get_bytes_sent() -> int:
	return _bytes_sent


func get_bytes_received() -> int:
	return _bytes_received


func get_bound_port() -> int:
	return _bound_port


func dispose() -> void:
	disconnect_all()


func _connect_peer_signals() -> void:
	if _peer == null:
		return
	if not _peer.peer_connected.is_connected(_on_peer_connected):
		_peer.peer_connected.connect(_on_peer_connected)
	if not _peer.peer_disconnected.is_connected(_on_peer_disconnected):
		_peer.peer_disconnected.connect(_on_peer_disconnected)


func _on_peer_connected(peer_id: int) -> void:
	_connected_peers[peer_id] = true
	peer_connected.emit(peer_id)


func _on_peer_disconnected(peer_id: int) -> void:
	_connected_peers.erase(peer_id)
	if not _is_server:
		_active = false
	peer_disconnected.emit(peer_id, DISCONNECT_NORMAL)


static func _to_godot_transfer_mode(mode: TransferMode) -> MultiplayerPeer.TransferMode:
	match mode:
		TransferMode.RELIABLE_ORDERED:
			return MultiplayerPeer.TRANSFER_MODE_RELIABLE
		TransferMode.UNRELIABLE_SEQUENCED:
			return MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED
		_:
			return MultiplayerPeer.TRANSFER_MODE_UNRELIABLE
