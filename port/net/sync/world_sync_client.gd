class_name WorldSyncClient
extends RefCounted
## Thin client: reconstruct acknowledged baselines and feed presentation-only tracks.

signal entity_added(id: int, state: Dictionary)
signal entity_removed(id: int, reason: int)
signal snapshot_applied(tick: int)
signal actor_presented(id: int, sample: Dictionary)
signal authoritative_event(kind: int, payload: PackedByteArray)

const Codec = preload("res://net/sync/snapshot_codec.gd")
const HISTORY_LIMIT: int = 64

var transport: TransportAdapter
var presentation: PresentationController
var states: Dictionary = {}
var latest_tick: int = 0
var ack_input_seq: int = 0
var clock_tenths: int = 0
var room_flags: int = 0
var local_slot: int = -1
var local_player_net_id: int = 0
var _history: Dictionary = {}
var _seq: int = 0
var _render_tick: float = -1.0


func _init(adapter: TransportAdapter, controller: PresentationController) -> void:
	transport = adapter
	presentation = controller
	transport.packet_received.connect(_receive)


func send_input(frame: PlayerInputFrame, client_tick: int) -> Error:
	_seq += 1
	var packet: PackedByteArray = PackedByteArray()
	packet.resize(13)
	packet.encode_u32(0, _seq)
	packet.encode_u32(4, client_tick)
	packet[8] = frame.held & PlayerInputFrame.ACTION_MASK
	packet.encode_u32(9, latest_tick)
	return transport.send_packet(TransportAdapter.SERVER_PEER_ID, TransportAdapter.CHANNEL_INPUT,
		packet, TransportAdapter.TransferMode.UNRELIABLE_SEQUENCED)


func _receive(peer_id: int, channel: int, packet: PackedByteArray) -> void:
	if peer_id != TransportAdapter.SERVER_PEER_ID:
		return
	if channel == TransportAdapter.CHANNEL_EVENTS:
		if packet.size() > 0 and packet.size() <= 4097:
			authoritative_event.emit(int(packet[0]), packet.slice(1))
	elif channel == TransportAdapter.CHANNEL_SNAPSHOT:
		apply_snapshot(packet)


func apply_snapshot(packet: PackedByteArray) -> bool:
	var decoded: Dictionary = Codec.decode(packet, _history)
	if decoded.is_empty() or int(decoded.tick) <= latest_tick:
		return false
	var next: Dictionary = decoded.states
	for id: int in states:
		if not next.has(id):
			presentation.remove_actor_track(id)
			if id == local_player_net_id:
				local_player_net_id = 0
			entity_removed.emit(id, int(decoded.reasons.get(id, 0)))
	for id: int in next:
		var state: Dictionary = next[id]
		if not states.has(id):
			entity_added.emit(id, state.duplicate())
		if local_slot >= 0 and (int(state.type) == A.obj_mario or int(state.type) == A.obj_marioU):
			var info: Dictionary = Codec.decode_player_extra(int(state.extra))
			if int(info.slot) == local_slot:
				local_player_net_id = id
		presentation.push_actor_sample(
			id,
			decoded.tick,
			Vector2(state.x, state.y) / 4.0,
			state.sprite,
			float(state.frame) / 16.0,
			Vector2(float(state.sx) / 256.0, float(state.sy) / 256.0),
			(int(state.flags) & 1) != 0
		)
	states = next
	latest_tick = decoded.tick
	if _render_tick < 0.0:
		_render_tick = float(latest_tick) - 6.0
	ack_input_seq = decoded.ack
	clock_tenths = decoded.clock
	room_flags = decoded.flags
	_history[latest_tick] = states.duplicate(true)
	while _history.size() > HISTORY_LIMIT:
		_history.erase(_history.keys()[0])
	snapshot_applied.emit(latest_tick)
	return true


func dispose() -> void:
	if transport != null:
		transport.packet_received.disconnect(_receive)
	for id: int in states:
		presentation.remove_actor_track(id)
		entity_removed.emit(id, 1)
	states.clear()
	_history.clear()
	transport = null
	presentation = null

## Advance a presentation-only clock up to two snapshot intervals behind authority.
func present(delta: float, render_to_presentation: bool = false) -> void:
	if latest_tick == 0:
		return
	_render_tick = minf(_render_tick + maxf(delta, 0.0) * 60.0, float(latest_tick))
	_render_tick = maxf(_render_tick, float(latest_tick) - 6.0)
	var cam_pos: Vector2 = Vector2.INF
	for id: int in states:
		var sample: Dictionary = presentation.sample_actor_track(id, _render_tick)
		if id == local_player_net_id and not sample.is_empty():
			var pos: Vector2 = sample.position as Vector2
			var max_x: float = maxf(0.0, GM.room_width - CameraState.VIEW_W)
			var max_y: float = maxf(0.0, GM.room_height - CameraState.VIEW_H)
			cam_pos = Vector2(
				clampf(pos.x - CameraState.VIEW_W * 0.5, 0.0, max_x),
				clampf(pos.y - CameraState.VIEW_H * 0.5, 0.0, max_y)
			)
		actor_presented.emit(id, sample)
	if render_to_presentation and presentation != null:
		presentation.present_actor_tracks(_render_tick, cam_pos)


static func sample_local_input_mask() -> int:
	var mask: int = 0
	if GM.keyboard_check(int(G.izquierda)):
		mask |= 1 << PlayerInputFrame.Action.LEFT
	if GM.keyboard_check(int(G.derecha)):
		mask |= 1 << PlayerInputFrame.Action.RIGHT
	if GM.keyboard_check(int(G.arriba)):
		mask |= 1 << PlayerInputFrame.Action.UP
	if GM.keyboard_check(int(G.abajo)):
		mask |= 1 << PlayerInputFrame.Action.DOWN
	if GM.keyboard_check(int(G.saltar)):
		mask |= 1 << PlayerInputFrame.Action.JUMP
	if GM.keyboard_check(int(G.saltar_spin)):
		mask |= 1 << PlayerInputFrame.Action.SECONDARY_JUMP
	if GM.keyboard_check(int(G.lanzar_agarrar)):
		mask |= 1 << PlayerInputFrame.Action.RUN_GRAB
	return mask
