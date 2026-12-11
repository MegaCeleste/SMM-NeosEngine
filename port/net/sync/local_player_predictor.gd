# gdlint:ignore=max-public-methods
class_name LocalPlayerPredictor
extends RefCounted
## Client-side local player movement predictor with 128-entry input ring buffer and reconciliation.

const RING_BUFFER_CAPACITY: int = 128
const DEADZONE_PX: float = 1.5
const HARD_SNAP_PX: float = 24.0
const WARP_JUMP_PX: float = 48.0
const DEFAULT_SMOOTH_FRAMES: int = 5

const WALK_MAX_SPEED: float = 1.3
const RUN_MAX_SPEED: float = 3.0
const ACCEL: float = 0.06
const REVERSE_BONUS: float = 0.10
const GROUND_FRICTION: float = 0.06
const JUMP_SPEED_NORMAL: float = -4.0
const JUMP_SPEED_FAST: float = -4.3
const GRAVITY_HOLD: float = 0.18
const GRAVITY_FALL: float = 0.32
const MAX_FALL_SPEED: float = 4.0

enum ReconcileMode {
	NONE,
	DEADZONE_IGNORED,
	SMOOTH_BLEND,
	HARD_SNAP,
	STATE_MISMATCH_SNAP,
}


class State extends RefCounted:
	var position: Vector2 = Vector2.ZERO
	var velocity: Vector2 = Vector2.ZERO
	var facing: int = 1
	var flags: int = 1
	var extra: int = 0
	var grounded: bool = true
	var prev_jump_down: bool = false

	func clone() -> State:
		var copy: State = State.new()
		copy.position = position
		copy.velocity = velocity
		copy.facing = facing
		copy.flags = flags
		copy.extra = extra
		copy.grounded = grounded
		copy.prev_jump_down = prev_jump_down
		return copy


class InputRecord extends RefCounted:
	var seq: int = 0
	var client_tick: int = 0
	var mask: int = 0
	var predicted_pos: Vector2 = Vector2.ZERO
	var predicted_vel: Vector2 = Vector2.ZERO
	var predicted_flags: int = 1
	var predicted_extra: int = 0


var initialized: bool = false
var current_state: State = State.new()
var last_authoritative_pos: Vector2 = Vector2.ZERO
var last_authoritative_extra: int = 0
var last_authoritative_flags: int = 1
var last_ack_seq: int = 0
var last_reconcile_mode: ReconcileMode = ReconcileMode.NONE
var last_error_px: float = 0.0
var visual_offset: Vector2 = Vector2.ZERO
var smooth_frames: int = DEFAULT_SMOOTH_FRAMES
var use_world_collision: bool = false
var custom_step_fn: Callable = Callable()

var total_reconciliations: int = 0
var deadzone_hits: int = 0
var smooth_blends: int = 0
var hard_snaps: int = 0
var state_mismatch_snaps: int = 0
var replayed_inputs: int = 0

var _ring: Array[InputRecord] = []
var _visual_step: Vector2 = Vector2.ZERO
var _visual_frames_remaining: int = 0


func seed_from_authoritative(
	pos: Vector2,
	vel: Vector2,
	flags: int,
	extra: int,
	ack_seq: int = 0
) -> void:
	initialized = true
	current_state.position = pos
	current_state.velocity = vel
	current_state.flags = flags
	current_state.extra = extra
	current_state.grounded = absf(vel.y) < 0.001
	var decoded: Dictionary = SnapshotCodec.decode_player_extra(extra)
	current_state.facing = int(decoded.get("facing", 1))
	last_authoritative_pos = pos
	last_authoritative_flags = flags
	last_authoritative_extra = extra
	last_ack_seq = ack_seq
	_ring.clear()
	visual_offset = Vector2.ZERO
	_visual_step = Vector2.ZERO
	_visual_frames_remaining = 0


func predict_input(seq: int, client_tick: int, action_mask: int) -> State:
	var clean_mask: int = action_mask & PlayerInputFrame.ACTION_MASK
	_step_state(current_state, clean_mask)
	var rec: InputRecord = InputRecord.new()
	rec.seq = seq
	rec.client_tick = client_tick
	rec.mask = clean_mask
	rec.predicted_pos = current_state.position
	rec.predicted_vel = current_state.velocity
	rec.predicted_flags = current_state.flags
	rec.predicted_extra = current_state.extra
	_ring.append(rec)
	while _ring.size() > RING_BUFFER_CAPACITY:
		_ring.pop_front()
	return current_state.clone()


func reconcile(
	ack_seq: int,
	auth_pos: Vector2,
	auth_vel: Vector2,
	auth_flags: int,
	auth_extra: int,
	presentation: PresentationController = null,
	track_id: int = 0
) -> Dictionary:
	if not initialized:
		seed_from_authoritative(auth_pos, auth_vel, auth_flags, auth_extra, ack_seq)
		last_reconcile_mode = ReconcileMode.HARD_SNAP
		last_error_px = 0.0
		return {"mode": last_reconcile_mode, "error_px": 0.0, "replayed": 0}

	var recorded: InputRecord = null
	var pending: Array[InputRecord] = []
	for rec: InputRecord in _ring:
		if rec.seq == ack_seq:
			recorded = rec
		elif rec.seq > ack_seq:
			pending.append(rec)
	_ring = pending

	var state_mismatch: bool = _detect_state_mismatch(auth_pos, auth_flags, auth_extra)
	var error_px: float = (
		auth_pos.distance_to(recorded.predicted_pos)
		if recorded != null
		else auth_pos.distance_to(current_state.position)
	)
	var mode: ReconcileMode = ReconcileMode.DEADZONE_IGNORED
	var replayed: int = 0

	if state_mismatch:
		mode = ReconcileMode.STATE_MISMATCH_SNAP
		state_mismatch_snaps += 1
		var is_dead: bool = (auth_flags & 1) == 0
		var is_warp: bool = auth_pos.distance_to(last_authoritative_pos) >= WARP_JUMP_PX
		_apply_authoritative_state(auth_pos, auth_vel, auth_flags, auth_extra)
		_clear_visual_offset(presentation, track_id)
		if is_dead or is_warp:
			_ring.clear()
		else:
			replayed = _replay_pending(_ring)
	elif recorded == null or error_px > HARD_SNAP_PX:
		mode = ReconcileMode.HARD_SNAP
		hard_snaps += 1
		_apply_authoritative_state(auth_pos, auth_vel, auth_flags, auth_extra)
		_clear_visual_offset(presentation, track_id)
		replayed = _replay_pending(_ring)
	elif error_px <= DEADZONE_PX:
		mode = ReconcileMode.DEADZONE_IGNORED
		deadzone_hits += 1
	else:
		mode = ReconcileMode.SMOOTH_BLEND
		smooth_blends += 1
		var active_offset: Vector2 = (
			presentation.get_actor_track_offset(track_id)
			if presentation != null and track_id > 0
			else visual_offset
		)
		var prev_visual: Vector2 = current_state.position + active_offset
		_apply_authoritative_state(auth_pos, auth_vel, auth_flags, auth_extra)
		replayed = _replay_pending(_ring)
		var blend_offset: Vector2 = (prev_visual - current_state.position).limit_length(HARD_SNAP_PX)
		_set_visual_offset(blend_offset, presentation, track_id)

	last_authoritative_pos = auth_pos
	last_authoritative_flags = auth_flags
	last_authoritative_extra = auth_extra
	last_ack_seq = ack_seq
	last_reconcile_mode = mode
	last_error_px = error_px
	total_reconciliations += 1
	replayed_inputs += replayed
	return {"mode": mode, "error_px": error_px, "replayed": replayed}


func step_visual_decay(frames: float = 1.0) -> void:
	if _visual_frames_remaining <= 0 or frames <= 0.0:
		return
	var next_offset: Vector2 = visual_offset - _visual_step * frames
	var next_remaining: float = float(_visual_frames_remaining) - frames
	if next_remaining <= 0.0 or next_offset.dot(visual_offset) <= 0.0:
		visual_offset = Vector2.ZERO
		_visual_step = Vector2.ZERO
		_visual_frames_remaining = 0
	else:
		visual_offset = next_offset
		_visual_frames_remaining = ceili(next_remaining)


func get_buffered_count() -> int:
	return _ring.size()


func get_buffered_seqs() -> PackedInt32Array:
	var seqs: PackedInt32Array = PackedInt32Array()
	for rec: InputRecord in _ring:
		seqs.append(rec.seq)
	return seqs


func get_display_position() -> Vector2:
	return current_state.position + visual_offset


func get_stats() -> Dictionary:
	return {
		"initialized": initialized,
		"buffered": _ring.size(),
		"last_ack_seq": last_ack_seq,
		"last_reconcile_mode": last_reconcile_mode,
		"last_error_px": last_error_px,
		"total_reconciliations": total_reconciliations,
		"deadzone_hits": deadzone_hits,
		"smooth_blends": smooth_blends,
		"hard_snaps": hard_snaps,
		"state_mismatch_snaps": state_mismatch_snaps,
		"replayed_inputs": replayed_inputs,
	}


func reset() -> void:
	initialized = false
	current_state = State.new()
	last_authoritative_pos = Vector2.ZERO
	last_authoritative_extra = 0
	last_authoritative_flags = 1
	last_ack_seq = 0
	last_reconcile_mode = ReconcileMode.NONE
	last_error_px = 0.0
	visual_offset = Vector2.ZERO
	_visual_step = Vector2.ZERO
	_visual_frames_remaining = 0
	_ring.clear()


func dispose() -> void:
	reset()
	custom_step_fn = Callable()


func _detect_state_mismatch(auth_pos: Vector2, auth_flags: int, auth_extra: int) -> bool:
	if (auth_flags & 1) != (last_authoritative_flags & 1):
		return true
	if auth_pos.distance_to(last_authoritative_pos) >= WARP_JUMP_PX:
		return true
	var prev_info: Dictionary = SnapshotCodec.decode_player_extra(last_authoritative_extra)
	var next_info: Dictionary = SnapshotCodec.decode_player_extra(auth_extra)
	return int(prev_info.get("powerup", 0)) != int(next_info.get("powerup", 0))


func _apply_authoritative_state(pos: Vector2, vel: Vector2, flags: int, extra: int) -> void:
	current_state.position = pos
	current_state.velocity = vel
	current_state.flags = flags
	current_state.extra = extra
	current_state.grounded = absf(vel.y) < 0.001
	var info: Dictionary = SnapshotCodec.decode_player_extra(extra)
	current_state.facing = int(info.get("facing", current_state.facing))


func _replay_pending(pending: Array[InputRecord]) -> int:
	var count: int = 0
	for rec: InputRecord in pending:
		_step_state(current_state, rec.mask)
		rec.predicted_pos = current_state.position
		rec.predicted_vel = current_state.velocity
		rec.predicted_flags = current_state.flags
		rec.predicted_extra = current_state.extra
		count += 1
	return count


func _set_visual_offset(offset: Vector2, presentation: PresentationController, track_id: int) -> void:
	var frames: int = clampi(smooth_frames, 1, 12)
	visual_offset = offset
	if offset.length_squared() <= 0.0001:
		_visual_step = Vector2.ZERO
		_visual_frames_remaining = 0
	else:
		_visual_step = offset / float(frames)
		_visual_frames_remaining = frames
	if presentation != null and track_id > 0:
		presentation.set_actor_track_offset(track_id, offset, frames)


func _clear_visual_offset(presentation: PresentationController, track_id: int) -> void:
	visual_offset = Vector2.ZERO
	_visual_step = Vector2.ZERO
	_visual_frames_remaining = 0
	if presentation != null and track_id > 0:
		presentation.set_actor_track_offset(track_id, Vector2.ZERO, 1)


func _step_state(s: State, mask: int) -> void:
	if custom_step_fn.is_valid():
		custom_step_fn.call(s, mask)
		return
	_default_step(s, mask)


func _default_step(s: State, mask: int) -> void:
	var move_left: bool = (mask & (1 << PlayerInputFrame.Action.LEFT)) != 0
	var move_right: bool = (mask & (1 << PlayerInputFrame.Action.RIGHT)) != 0
	var jump_down: bool = (mask & (1 << PlayerInputFrame.Action.JUMP)) != 0
	var run_down: bool = (mask & (1 << PlayerInputFrame.Action.RUN_GRAB)) != 0
	var info: Dictionary = SnapshotCodec.decode_player_extra(s.extra)
	var star_bonus: float = 1.0 if bool(info.get("has_star", false)) else 0.0
	var max_hspeed: float = (RUN_MAX_SPEED if run_down else WALK_MAX_SPEED) + star_bonus

	var dir: float = 0.0
	if move_right and not move_left:
		dir = 1.0
	elif move_left and not move_right:
		dir = -1.0

	if dir != 0.0:
		s.facing = 1 if dir > 0.0 else -1
		var signed_speed: float = s.velocity.x * dir
		if signed_speed < max_hspeed:
			if signed_speed < 0.0:
				s.velocity.x += dir * REVERSE_BONUS
			s.velocity.x += dir * ACCEL
		if absf(s.velocity.x) > max_hspeed:
			s.velocity.x = signf(s.velocity.x) * maxf(max_hspeed, absf(s.velocity.x) - 0.025)
	else:
		if absf(s.velocity.x) <= GROUND_FRICTION:
			s.velocity.x = 0.0
		else:
			s.velocity.x -= signf(s.velocity.x) * GROUND_FRICTION

	var jump_pressed: bool = jump_down and not s.prev_jump_down
	s.prev_jump_down = jump_down
	if jump_pressed and s.grounded:
		s.velocity.y = JUMP_SPEED_FAST if absf(s.velocity.x) > 2.8 else JUMP_SPEED_NORMAL
		s.grounded = false

	if not s.grounded:
		var grav: float = GRAVITY_HOLD if (s.velocity.y < 0.0 and jump_down) else GRAVITY_FALL
		s.velocity.y = minf(MAX_FALL_SPEED, s.velocity.y + grav)

	var next_pos: Vector2 = s.position + s.velocity
	if use_world_collision and GM.col != null:
		next_pos = _resolve_static_world_collision(s, next_pos)
	s.position = next_pos


func _resolve_static_world_collision(s: State, target_pos: Vector2) -> Vector2:
	var px: float = target_pos.x
	var py: float = target_pos.y
	if GM.col.rectangle(null, px - 6.0, py + 16.0, px + 6.0, py + 30.0, A.obj_solid, true, false) != null:
		px = s.position.x
		s.velocity.x = 0.0
	if s.velocity.y >= 0.0:
		var floor_hit: GMObject = GM.col.rectangle(
			null, px - 5.0, py + 31.0, px + 5.0, py + 33.0, A.obj_solid, true, false
		)
		if floor_hit == null:
			floor_hit = GM.col.rectangle(
				null, px - 5.0, py + 31.0, px + 5.0, py + 33.0, A.obj_solidtop, false, false
			)
		if floor_hit != null:
			py = floor_hit.y - 32.0
			s.velocity.y = 0.0
			s.grounded = true
		else:
			s.grounded = false
	elif GM.col.rectangle(null, px - 5.0, py + 15.0, px + 5.0, py + 17.0, A.obj_solid, true, false) != null:
		py = s.position.y
		s.velocity.y = 0.0
	return Vector2(px, py)
