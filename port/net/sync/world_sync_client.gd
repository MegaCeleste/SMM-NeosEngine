class_name WorldSyncClient
extends RefCounted
## Thin client: reconstruct acknowledged baselines and feed presentation-only tracks.

signal entity_added(id: int, state: Dictionary)
signal entity_removed(id: int, reason: int)
signal snapshot_applied(tick: int)
signal actor_presented(id: int, sample: Dictionary)
signal authoritative_event(kind: int, payload: PackedByteArray)
signal local_reconciled(result: Dictionary)

const Codec = preload("res://net/sync/snapshot_codec.gd")
const Predictor = preload("res://net/sync/local_player_predictor.gd")
const HISTORY_LIMIT: int = 64

var transport: TransportAdapter
var presentation: PresentationController
var jitter_buffer: JitterBuffer = JitterBuffer.new(20)
var predictor: Predictor = null
var states: Dictionary = {}
var latest_tick: int = 0
var ack_input_seq: int = 0
var clock_tenths: int = 0
var room_flags: int = 0
var local_slot: int = -1
var local_player_net_id: int = 0
var camera_position: Vector2 = Vector2.ZERO
var _history: Dictionary = {}
var _seq: int = 0
var _render_tick: float = -1.0


func _init(adapter: TransportAdapter, controller: PresentationController) -> void:
	transport = adapter
	presentation = controller
	transport.packet_received.connect(_receive)


func enable_local_prediction(use_world_collision: bool = false, custom_step: Callable = Callable()) -> Predictor:
	if predictor == null:
		predictor = Predictor.new()
	predictor.use_world_collision = use_world_collision
	predictor.custom_step_fn = custom_step
	if local_player_net_id > 0 and states.has(local_player_net_id):
		var st: Dictionary = states[local_player_net_id]
		predictor.seed_from_authoritative(
			Vector2(st.x, st.y) / 4.0,
			Vector2(st.vx, st.vy) / 16.0,
			int(st.flags),
			int(st.extra),
			ack_input_seq
		)
	return predictor


func disable_local_prediction() -> void:
	if local_player_net_id > 0 and presentation != null:
		presentation.clear_actor_track_override(local_player_net_id)
		presentation.set_actor_track_offset(local_player_net_id, Vector2.ZERO, 1)
	if predictor != null:
		predictor.dispose()
		predictor = null


func send_input(frame: PlayerInputFrame, client_tick: int) -> Error:
	_seq += 1
	var mask: int = frame.held & PlayerInputFrame.ACTION_MASK
	var packet: PackedByteArray = PackedByteArray()
	packet.resize(13)
	packet.encode_u32(0, _seq)
	packet.encode_u32(4, client_tick)
	packet[8] = mask
	packet.encode_u32(9, latest_tick)
	var err: Error = transport.send_packet(TransportAdapter.SERVER_PEER_ID, TransportAdapter.CHANNEL_INPUT,
		packet, TransportAdapter.TransferMode.UNRELIABLE_SEQUENCED)
	if predictor != null and predictor.initialized and local_player_net_id > 0 and states.has(local_player_net_id):
		var predicted: Predictor.State = predictor.predict_input(_seq, client_tick, mask)
		var st: Dictionary = states[local_player_net_id]
		var sx: float = float(absi(int(st.sx))) / 256.0 * float(predicted.facing)
		var visual: Dictionary = _player_visual_params(int(st.type), int(st.extra))
		if presentation != null:
			presentation.set_actor_track_override(
				local_player_net_id,
				predicted.position,
				int(st.sprite),
				float(st.frame) / 16.0,
				Vector2(sx, float(st.sy) / 256.0),
				(int(predicted.flags) & 1) != 0,
				visual["tint_primary"] as Color,
				visual["tint_secondary"] as Color,
				float(visual["tint_strength"]),
				visual["badge_color"] as Color
			)
	return err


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
				if predictor != null:
					predictor.reset()
			entity_removed.emit(id, int(decoded.reasons.get(id, 0)))
	for id: int in next:
		var state: Dictionary = next[id]
		if not states.has(id):
			entity_added.emit(id, state.duplicate())
		if local_slot >= 0 and (int(state.type) == A.obj_mario or int(state.type) == A.obj_marioU):
			var info: Dictionary = Codec.decode_player_extra(int(state.extra))
			if int(info.slot) == local_slot:
				local_player_net_id = id
		var visual: Dictionary = _player_visual_params(int(state.type), int(state.extra))
		presentation.push_actor_sample(
			id,
			decoded.tick,
			Vector2(state.x, state.y) / 4.0,
			state.sprite,
			float(state.frame) / 16.0,
			Vector2(float(state.sx) / 256.0, float(state.sy) / 256.0),
			(int(state.flags) & 1) != 0,
			visual["tint_primary"] as Color,
			visual["tint_secondary"] as Color,
			float(visual["tint_strength"]),
			visual["badge_color"] as Color
		)
	states = next
	latest_tick = decoded.tick
	if jitter_buffer != null:
		jitter_buffer.push_snapshot(latest_tick)
		_render_tick = jitter_buffer.render_tick
	elif _render_tick < 0.0:
		_render_tick = float(latest_tick) - 6.0
	ack_input_seq = decoded.ack
	clock_tenths = decoded.clock
	room_flags = decoded.flags
	if predictor != null and local_player_net_id > 0 and states.has(local_player_net_id):
		var local_st: Dictionary = states[local_player_net_id]
		var auth_pos: Vector2 = Vector2(local_st.x, local_st.y) / 4.0
		var auth_vel: Vector2 = Vector2(local_st.vx, local_st.vy) / 16.0
		var rec: Dictionary = predictor.reconcile(
			ack_input_seq,
			auth_pos,
			auth_vel,
			int(local_st.flags),
			int(local_st.extra),
			presentation,
			local_player_net_id
		)
		var sx: float = float(absi(int(local_st.sx))) / 256.0 * float(predictor.current_state.facing)
		var local_vis: Dictionary = _player_visual_params(int(local_st.type), int(local_st.extra))
		if presentation != null:
			presentation.set_actor_track_override(
				local_player_net_id,
				predictor.current_state.position,
				int(local_st.sprite),
				float(local_st.frame) / 16.0,
				Vector2(sx, float(local_st.sy) / 256.0),
				(int(predictor.current_state.flags) & 1) != 0,
				local_vis["tint_primary"] as Color,
				local_vis["tint_secondary"] as Color,
				float(local_vis["tint_strength"]),
				local_vis["badge_color"] as Color
			)
		local_reconciled.emit(rec)
	_history[latest_tick] = states.duplicate(true)
	while _history.size() > HISTORY_LIMIT:
		_history.erase(_history.keys()[0])
	snapshot_applied.emit(latest_tick)
	return true


func reset_for_reconnect() -> void:
	for id: int in states:
		if presentation != null:
			presentation.remove_actor_track(id)
		entity_removed.emit(id, 1)
	states.clear()
	_history.clear()
	latest_tick = 0
	ack_input_seq = 0
	clock_tenths = 0
	room_flags = 0
	local_player_net_id = 0
	_render_tick = -1.0
	if jitter_buffer != null:
		jitter_buffer.reset()
	if predictor != null:
		predictor.reset()


func dispose() -> void:
	if transport != null:
		transport.packet_received.disconnect(_receive)
	for id: int in states:
		if presentation != null:
			presentation.remove_actor_track(id)
		entity_removed.emit(id, 1)
	states.clear()
	_history.clear()
	if jitter_buffer != null:
		jitter_buffer.dispose()
		jitter_buffer = null
	if predictor != null:
		predictor.dispose()
		predictor = null
	transport = null
	presentation = null

## Advance a presentation-only clock up to two snapshot intervals behind authority.
func present(delta: float, render_to_presentation: bool = false) -> void:
	if latest_tick == 0:
		return
	var dt: float = maxf(delta, 0.0)
	if jitter_buffer != null:
		_render_tick = jitter_buffer.advance(dt)
	else:
		_render_tick = minf(_render_tick + dt * 60.0, float(latest_tick))
		_render_tick = maxf(_render_tick, float(latest_tick) - 6.0)
	if presentation != null:
		presentation.step_actor_track_offsets(dt * 60.0)
	if predictor != null:
		predictor.step_visual_decay(dt * 60.0)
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
			camera_position = cam_pos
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


static func _player_visual_params(obj_type: int, extra: int) -> Dictionary:
	if obj_type != A.obj_mario and obj_type != A.obj_marioU:
		return {
			"tint_primary": Color.WHITE,
			"tint_secondary": Color.WHITE,
			"tint_strength": 0.0,
			"badge_color": Color.TRANSPARENT,
		}
	var info: Dictionary = Codec.decode_player_extra(extra)
	var slot_idx: int = int(info.get("slot", 0))
	var char_id: int = int(info.get("character", slot_idx))
	var badge: Dictionary = NsmbuCharacterVisuals.badge_for_slot(slot_idx)
	var pal: Dictionary = NsmbuCharacterVisuals.palette_for_character(char_id)
	var strength: float = float(pal.get("strength", 0.0)) if obj_type == A.obj_marioU else 0.0
	return {
		"tint_primary": pal.get("primary", Color.WHITE) as Color,
		"tint_secondary": pal.get("secondary", Color.WHITE) as Color,
		"tint_strength": strength,
		"badge_color": badge.get("color", Color.TRANSPARENT) as Color,
	}
