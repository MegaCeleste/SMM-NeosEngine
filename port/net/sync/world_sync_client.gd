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
const HISTORY_LIMIT: int = 96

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
var has_camera_position: bool = false
var player_slots_to_net_id: Dictionary[int, int] = {}
var _camera_follow_net_id: int = 0
var _history: Dictionary = {}
var _seq: int = 0
var _render_tick: float = -1.0
var _prev_snapshot_tick: int = 0
var _entity_last_push_tick: Dictionary[int, int] = {}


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
		var visual: Dictionary = _actor_visual_params(int(st.type), int(st.extra), int(st.flags))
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
				visual["badge_color"] as Color,
				float(visual["depth"]),
				float(visual["alpha"]),
				float(visual["angle"]),
				visual["draw_offset"] as Vector2,
				int(visual["strip_count"]),
				float(visual["strip_step"]),
				bool(visual["foot_anchor"]),
				bool(visual["casts_shadow"])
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
			_entity_last_push_tick.erase(id)
			for slot_key: int in player_slots_to_net_id.keys():
				if player_slots_to_net_id[slot_key] == id:
					player_slots_to_net_id.erase(slot_key)
			if id == local_player_net_id:
				local_player_net_id = 0
				if predictor != null:
					predictor.reset()
			if id == _camera_follow_net_id:
				_camera_follow_net_id = 0
			entity_removed.emit(id, int(decoded.reasons.get(id, 0)))
	for id: int in next:
		var state: Dictionary = next[id]
		var obj_type: int = int(state.type)
		var is_new: bool = not states.has(id)
		if is_new:
			entity_added.emit(id, state.duplicate())
		elif is_same(state, states[id]):
			continue
		var is_player_actor: bool = (obj_type == A.obj_mario or obj_type == A.obj_marioU)
		var player_slot_id: int = -1
		if is_player_actor:
			var p_info: Dictionary = Codec.decode_player_extra(int(state.extra))
			player_slot_id = int(p_info.slot)
			player_slots_to_net_id[player_slot_id] = id
		if local_slot >= 0:
			if is_player_actor:
				if player_slot_id == local_slot:
					local_player_net_id = id
					_camera_follow_net_id = id
			elif _is_local_transitional_player_type(obj_type):
				var t_info: Dictionary = Codec.decode_player_extra(int(state.extra))
				if int(t_info.slot) == local_slot and local_player_net_id == 0:
					_camera_follow_net_id = id
		if not is_new and _prev_snapshot_tick > 0 and int(_entity_last_push_tick.get(id, 0)) < _prev_snapshot_tick:
			presentation.touch_actor_sample(id, _prev_snapshot_tick)
		var visual: Dictionary = _actor_visual_params(obj_type, int(state.extra), int(state.flags))
		presentation.push_actor_sample(
			id,
			decoded.tick,
			Vector2(state.x, state.y) / 4.0,
			state.sprite,
			float(state.frame) / 16.0,
			Vector2(float(state.sx) / 256.0, float(state.sy) / 256.0),
			bool(visual["visible"]),
			visual
		)
		_entity_last_push_tick[id] = decoded.tick
	_prev_snapshot_tick = latest_tick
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
		var local_vis: Dictionary = _actor_visual_params(int(local_st.type), int(local_st.extra), int(local_st.flags))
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
				local_vis["badge_color"] as Color,
				float(local_vis["depth"]),
				float(local_vis["alpha"]),
				float(local_vis["angle"]),
				local_vis["draw_offset"] as Vector2,
				int(local_vis["strip_count"]),
				float(local_vis["strip_step"]),
				bool(local_vis["foot_anchor"]),
				bool(local_vis["casts_shadow"])
			)
		local_reconciled.emit(rec)
	_history[latest_tick] = states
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
	player_slots_to_net_id.clear()
	_entity_last_push_tick.clear()
	_prev_snapshot_tick = 0
	latest_tick = 0
	ack_input_seq = 0
	clock_tenths = 0
	room_flags = 0
	local_player_net_id = 0
	_camera_follow_net_id = 0
	has_camera_position = false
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
	player_slots_to_net_id.clear()
	_entity_last_push_tick.clear()
	_prev_snapshot_tick = 0
	if jitter_buffer != null:
		jitter_buffer.dispose()
		jitter_buffer = null
	if predictor != null:
		predictor.dispose()
		predictor = null
	transport = null
	presentation = null

func get_render_tick() -> float:
	return _render_tick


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
	var focus_id: int = local_player_net_id if local_player_net_id > 0 else _camera_follow_net_id
	var max_x: float = maxf(0.0, GM.room_width - CameraState.VIEW_W)
	var max_y: float = maxf(0.0, GM.room_height - CameraState.VIEW_H)
	if actor_presented.has_connections():
		for id: int in states:
			var sample: Dictionary = presentation.sample_actor_track(id, _render_tick)
			if id == focus_id and not sample.is_empty():
				var pos: Vector2 = sample.position as Vector2
				cam_pos = Vector2(
					clampf(pos.x - CameraState.VIEW_W * 0.5, 0.0, max_x),
					clampf(pos.y - CameraState.VIEW_H * 0.5, 0.0, max_y)
				)
				camera_position = cam_pos
				has_camera_position = true
			actor_presented.emit(id, sample)
	elif focus_id > 0 and states.has(focus_id) and presentation != null:
		var focus_sample: Dictionary = presentation.sample_actor_track(focus_id, _render_tick)
		if not focus_sample.is_empty():
			var pos: Vector2 = focus_sample.position as Vector2
			cam_pos = Vector2(
				clampf(pos.x - CameraState.VIEW_W * 0.5, 0.0, max_x),
				clampf(pos.y - CameraState.VIEW_H * 0.5, 0.0, max_y)
			)
			camera_position = cam_pos
			has_camera_position = true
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


static func _is_local_transitional_player_type(obj_type: int) -> bool:
	if (
		obj_type == A.obj_deadmario
		or obj_type == A.obj_doormario
		or obj_type == A.obj_doormario_exit
		or obj_type == A.obj_player_warp
		or obj_type == A.obj_mario_pballon
		or obj_type == A.obj_player_goal_parent
	):
		return true
	return GM.object_exists(obj_type) and GM.object_is_ancestor(obj_type, A.obj_player_goal_parent)


static func _actor_visual_params(obj_type: int, extra: int, flags: int) -> Dictionary:
	var vis: Dictionary = _player_visual_params(obj_type, extra)
	var decoded_flags: Dictionary = NetEntityRegistry.decode_visual_flags(flags)
	vis["visible"] = bool(decoded_flags["visible"])
	vis["alpha"] = float(decoded_flags["alpha"])
	vis["angle"] = float(decoded_flags["angle"])
	vis["depth"] = GM.object_get_depth(obj_type) if GM.object_exists(obj_type) else 0.0
	vis["draw_offset"] = (
		Vector2(0.0, 1.0)
		if (
			obj_type == A.obj_mario
			or obj_type == A.obj_marioU
			or obj_type == A.obj_doormario
			or obj_type == A.obj_doormario_exit
		)
		else Vector2.ZERO
	)
	if obj_type == A.obj_plataforma or obj_type == A.obj_plataforma_blue:
		vis["strip_count"] = clampi(extra, 1, 32)
		vis["strip_step"] = 16.0
	else:
		vis["strip_count"] = 1
		vis["strip_step"] = 16.0
	vis["foot_anchor"] = (obj_type == A.obj_mario or obj_type == A.obj_marioU)
	vis["casts_shadow"] = GM.classes[obj_type].casts_sprite_shadow if GM.object_exists(obj_type) else true
	return vis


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
	var pal: Dictionary = NsmbuCharacterVisuals.palette_for_character(char_id)
	var strength: float = float(pal.get("strength", 0.0)) if obj_type == A.obj_marioU else 0.0
	return {
		"tint_primary": pal.get("primary", Color.WHITE) as Color,
		"tint_secondary": pal.get("secondary", Color.WHITE) as Color,
		"tint_strength": strength,
		"badge_color": Color.TRANSPARENT,
	}
