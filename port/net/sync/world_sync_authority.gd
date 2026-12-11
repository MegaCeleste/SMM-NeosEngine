class_name WorldSyncAuthority
extends RefCounted
## Transport-agnostic authority. Call after each completed 60 Hz simulation tick.

const Codec = preload("res://net/sync/snapshot_codec.gd")
const Registry = preload("res://net/sync/net_entity_registry.gd")
const Filter = preload("res://net/sync/aoi_filter.gd")
const HISTORY_LIMIT: int = 64
const EVENT_BLOCK_BUMP: int = 1
const EVENT_SOUND_CUE: int = 2
const EVENT_FX_CUE: int = 3
const EVENT_VOTE_RESTART: int = 10
const EVENT_OWNERSHIP_UPDATE: int = 11
const EVENT_GOAL_ADJUDICATION: int = 12
const EVENT_ENTITY_SPAWN: int = 250
const EVENT_ENTITY_DESPAWN: int = 251
const INPUT_RATE_PER_TICK: float = 1.5
const INPUT_BURST_CAPACITY: float = 8.0
const MAX_INPUT_SEQ_JUMP: int = 256
const MAX_CLIENT_TICK_JUMP: int = 600
const MAX_CLIENT_TICK_REWIND: int = 120

var registry: Registry = Registry.new()
var aoi: Filter = Filter.new()
var transport: TransportAdapter
var snapshot_rate: int = 20
var peers: Dictionary = {}
var _input_sink: Callable
var _slot_owner: Callable
var _last_centers: Dictionary = {}
var _bound_block_hook: Callable = Callable()


func _init(adapter: TransportAdapter, input_sink: Callable, rate: int = 20, slot_owner: Callable = Callable()) -> void:
	transport = adapter
	_input_sink = input_sink
	_slot_owner = slot_owner
	snapshot_rate = 30 if rate == 30 else 20
	transport.packet_received.connect(_receive)
	transport.peer_disconnected.connect(_disconnected)


func add_peer(peer_id: int, slot: int) -> void:
	if slot < 0 or slot > 3 or peer_id <= 1 or peers.has(peer_id):
		return
	for peer: Dictionary in peers.values():
		if int(peer.slot) == slot:
			return
	if _slot_owner.is_valid():
		_slot_owner.call(slot, true)
	peers[peer_id] = {
		"slot": slot,
		"seq": 0,
		"processed": 0,
		"ack": 0,
		"client_tick": 0,
		"last_sent_tick": 0,
		"tokens": INPUT_BURST_CAPACITY,
		"force_full": true,
		"history": {},
		"visible": {},
		"stats": {
			"accepted": 0,
			"rate_limited": 0,
			"stale": 0,
			"malformed": 0,
			"sanity_rejected": 0,
		},
	}


func _receive(peer_id: int, channel: int, packet: PackedByteArray) -> void:
	if channel != TransportAdapter.CHANNEL_INPUT or not peers.has(peer_id):
		return
	var peer: Dictionary = peers[peer_id]
	var stats: Dictionary = peer.stats
	if packet.size() != 13:
		stats["malformed"] = int(stats["malformed"]) + 1
		return
	if float(peer.tokens) < 1.0:
		stats["rate_limited"] = int(stats["rate_limited"]) + 1
		return
	var seq: int = packet.decode_u32(0)
	var client_tick: int = packet.decode_u32(4)
	var raw_mask: int = int(packet[8])
	var ack: int = packet.decode_u32(9)
	if seq == 0 or seq <= int(peer.seq):
		stats["stale"] = int(stats["stale"]) + 1
		return
	if int(peer.seq) > 0 and (seq - int(peer.seq)) > MAX_INPUT_SEQ_JUMP:
		stats["sanity_rejected"] = int(stats["sanity_rejected"]) + 1
		return
	if client_tick == 0:
		stats["sanity_rejected"] = int(stats["sanity_rejected"]) + 1
		return
	var prev_client_tick: int = int(peer.client_tick)
	if prev_client_tick > 0:
		if client_tick > prev_client_tick + MAX_CLIENT_TICK_JUMP:
			stats["sanity_rejected"] = int(stats["sanity_rejected"]) + 1
			return
		if client_tick + MAX_CLIENT_TICK_REWIND < prev_client_tick:
			stats["sanity_rejected"] = int(stats["sanity_rejected"]) + 1
			return
	if ack != 0 and ack > int(peer.last_sent_tick):
		stats["sanity_rejected"] = int(stats["sanity_rejected"]) + 1
		return
	peer.tokens = float(peer.tokens) - 1.0
	peer.seq = seq
	peer.client_tick = client_tick
	peer.ack = ack if peer.history.has(ack) else 0
	stats["accepted"] = int(stats["accepted"]) + 1
	if _input_sink.is_valid():
		_input_sink.call(int(peer.slot), raw_mask & PlayerInputFrame.ACTION_MASK)


func after_tick(tick: int, entities: Array[GMObject], centers: Dictionary,
		clock: int = 0, flags: int = 0) -> void:
	for peer: Dictionary in peers.values():
		peer.tokens = minf(INPUT_BURST_CAPACITY, float(peer.tokens) + INPUT_RATE_PER_TICK)
		peer.processed = peer.seq
	if tick <= 0 or tick % (60 / snapshot_rate) != 0:
		return
	var world: Dictionary = registry.capture(entities)
	for id: int in peers:
		var peer: Dictionary = peers[id]
		if not centers.has(id):
			continue
		var current: Dictionary = aoi.filter(id, centers[id], world)
		_send_lifecycle(id, peer, current, world)
		var history: Dictionary = peer.history
		var base: int = 0 if bool(peer.force_full) else (int(peer.ack) if history.has(peer.ack) else 0)
		var payload: PackedByteArray = Codec.encode(
			tick, base, peer.processed, clock, flags, current, history.get(base, {}), world)
		if payload.is_empty():
			continue
		if transport.send_packet(id, TransportAdapter.CHANNEL_SNAPSHOT, payload,
				TransportAdapter.TransferMode.UNRELIABLE_SEQUENCED) == OK:
			peer.force_full = false
			peer.last_sent_tick = tick
			history[tick] = current
			while history.size() > HISTORY_LIMIT:
				history.erase(history.keys()[0])


func force_full_snapshot(peer_id: int) -> void:
	if peers.has(peer_id):
		var peer: Dictionary = peers[peer_id]
		peer.force_full = true
		peer.ack = 0


func clear_slot_input(slot: int) -> void:
	if _input_sink.is_valid() and slot >= 0 and slot < InputRouter.SLOT_COUNT:
		_input_sink.call(slot, 0)


func get_peer_security_stats(peer_id: int) -> Dictionary:
	if not peers.has(peer_id):
		return {}
	return (peers[peer_id].stats as Dictionary).duplicate()


## Event schema and adjudication belong to the gameplay layer, not the transport.
func broadcast_event(kind: int, payload: PackedByteArray) -> void:
	if kind < 0 or kind >= EVENT_ENTITY_SPAWN or payload.size() > 4096:
		return
	var packet: PackedByteArray = PackedByteArray([kind])
	packet.append_array(payload)
	for id: int in peers:
		transport.send_packet(id, TransportAdapter.CHANNEL_EVENTS, packet,
				TransportAdapter.TransferMode.RELIABLE_ORDERED)


func broadcast_block_bump(block_net_id: int, instigator_slot: int, spawned_net_id: int = 0) -> void:
	var payload: PackedByteArray = PackedByteArray()
	payload.resize(9)
	payload.encode_u32(0, block_net_id)
	payload[4] = instigator_slot & 0xFF
	payload.encode_u32(5, spawned_net_id)
	broadcast_event(EVENT_BLOCK_BUMP, payload)


func broadcast_sound_cue(sound_id: int, pos: Vector2) -> void:
	var payload: PackedByteArray = PackedByteArray()
	payload.resize(12)
	payload.encode_s32(0, sound_id)
	payload.encode_s32(4, roundi(pos.x * 4.0))
	payload.encode_s32(8, roundi(pos.y * 4.0))
	broadcast_event(EVENT_SOUND_CUE, payload)


func broadcast_fx_cue(fx_kind: int, pos: Vector2, param: int = 0) -> void:
	var payload: PackedByteArray = PackedByteArray()
	payload.resize(12)
	payload.encode_u16(0, fx_kind & 0xFFFF)
	payload.encode_s32(2, roundi(pos.x * 4.0))
	payload.encode_s32(6, roundi(pos.y * 4.0))
	payload.encode_u16(10, param & 0xFFFF)
	broadcast_event(EVENT_FX_CUE, payload)


func broadcast_ownership_update(slot: int, key_count: int, black_flag_slot: int) -> void:
	var payload: PackedByteArray = PackedByteArray([slot & 0xFF, key_count & 0xFF, black_flag_slot & 0xFF])
	broadcast_event(EVENT_OWNERSHIP_UPDATE, payload)


func broadcast_goal_adjudication(slot: int, outcome: int, winner_slot: int) -> void:
	var payload: PackedByteArray = PackedByteArray([slot & 0xFF, outcome & 0xFF, winner_slot & 0xFF])
	broadcast_event(EVENT_GOAL_ADJUDICATION, payload)


func broadcast_vote_restart(yes_count: int, required_count: int, triggered: bool) -> void:
	var payload: PackedByteArray = PackedByteArray([yes_count & 0xFF, required_count & 0xFF, int(triggered)])
	broadcast_event(EVENT_VOTE_RESTART, payload)


static func decode_block_bump(payload: PackedByteArray) -> Dictionary:
	if payload.size() != 9:
		return {}
	return {
		"block_net_id": payload.decode_u32(0),
		"instigator_slot": int(payload[4]),
		"spawned_net_id": payload.decode_u32(5),
	}


static func decode_sound_cue(payload: PackedByteArray) -> Dictionary:
	if payload.size() != 12:
		return {}
	return {
		"sound_id": payload.decode_s32(0),
		"pos": Vector2(float(payload.decode_s32(4)), float(payload.decode_s32(8))) / 4.0,
	}


static func decode_fx_cue(payload: PackedByteArray) -> Dictionary:
	if payload.size() != 12:
		return {}
	return {
		"fx_kind": payload.decode_u16(0),
		"pos": Vector2(float(payload.decode_s32(2)), float(payload.decode_s32(6))) / 4.0,
		"param": payload.decode_u16(10),
	}


func bind_world_hooks() -> void:
	_bound_block_hook = _on_block_bumped
	BlockBase.on_block_bumped = _bound_block_hook


func unbind_world_hooks() -> void:
	if _bound_block_hook.is_valid() and BlockBase.on_block_bumped == _bound_block_hook:
		BlockBase.on_block_bumped = Callable()
	_bound_block_hook = Callable()


func _on_block_bumped(block: GMObject, instigator: GMObject) -> void:
	if not is_instance_valid(block) or block._destroyed:
		return
	var block_id: int = block.net_id if block.net_id > 0 else registry.register(block)
	if block_id <= 0:
		return
	var slot: int = instigator.player_slot if instigator is PlayerBase else 255
	broadcast_block_bump(block_id, slot, 0)


func collect_player_centers(slots: Array[PeerSlot], fallback: Vector2 = Vector2(192.0, 108.0)) -> Dictionary:
	var centers: Dictionary = {}
	for slot: PeerSlot in slots:
		if not slot.connected or slot.peer_id == TransportAdapter.SERVER_PEER_ID:
			continue
		var player: PlayerBase = PlayerRegistry.by_slot(slot.slot_index)
		if player != null and is_instance_valid(player):
			var center: Vector2 = Vector2(player.x, player.y)
			_last_centers[slot.peer_id] = center
			centers[slot.peer_id] = center
		else:
			centers[slot.peer_id] = _last_centers.get(slot.peer_id, fallback)
	return centers


func _disconnected(id: int, _reason: int) -> void:
	if peers.has(id) and _input_sink.is_valid():
		_input_sink.call(int(peers[id].slot), 0)
	if peers.has(id) and _slot_owner.is_valid():
		_slot_owner.call(int(peers[id].slot), false)
	peers.erase(id)
	_last_centers.erase(id)
	aoi.remove_peer(id)


func dispose() -> void:
	unbind_world_hooks()
	if transport != null:
		transport.packet_received.disconnect(_receive)
		transport.peer_disconnected.disconnect(_disconnected)
	for id: int in peers.keys():
		_disconnected(id, 0)
	_last_centers.clear()
	registry.dispose()
	aoi.dispose()
	transport = null
	_input_sink = Callable()
	_slot_owner = Callable()

## Update transport membership from the established session's authenticated slots.
func sync_session_slots(slots: Array[PeerSlot]) -> void:
	var active: Dictionary = {}
	for slot: PeerSlot in slots:
		if slot.connected and slot.peer_id != TransportAdapter.SERVER_PEER_ID:
			active[slot.peer_id] = slot.slot_index
	for id: int in peers.keys():
		if not active.has(id) or int(peers[id].slot) != int(active[id]):
			_disconnected(id, 0)
	for id: int in active:
		add_peer(id, active[id])

## Reliable lifecycle notifications are advisory; the snapshot remains the state source.
func _send_lifecycle(peer_id: int, peer: Dictionary, current: Dictionary, world: Dictionary) -> void:
	var previous: Dictionary = peer.visible
	for id: int in current:
		if not previous.has(id):
			var packet: PackedByteArray = PackedByteArray()
			packet.resize(7)
			packet[0] = EVENT_ENTITY_SPAWN
			packet.encode_u32(1, id)
			packet.encode_u16(5, int(current[id].type))
			transport.send_packet(peer_id, TransportAdapter.CHANNEL_EVENTS, packet,
				TransportAdapter.TransferMode.RELIABLE_ORDERED)
	for id: int in previous:
		if not current.has(id):
			var packet: PackedByteArray = PackedByteArray()
			packet.resize(6)
			packet[0] = EVENT_ENTITY_DESPAWN
			packet.encode_u32(1, id)
			packet[5] = 0 if world.has(id) else 1
			transport.send_packet(peer_id, TransportAdapter.CHANNEL_EVENTS, packet,
				TransportAdapter.TransferMode.RELIABLE_ORDERED)
	peer.visible = current
