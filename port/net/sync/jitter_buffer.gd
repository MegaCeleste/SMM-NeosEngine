class_name JitterBuffer
extends RefCounted
## Adaptive jitter buffer for smooth remote actor interpolation under network jitter and packet loss.

const TICK_RATE: float = 60.0
const MIN_DELAY_TICKS: float = 3.0
const MAX_DELAY_TICKS: float = 18.0
const JITTER_ALPHA: float = 0.125
const LOSS_ALPHA: float = 0.1
const JITTER_MULTIPLIER: float = 2.0
const CATCHUP_GAIN: float = 0.08
const MIN_PLAYBACK_RATE: float = 0.85
const MAX_PLAYBACK_RATE: float = 1.15
const HARD_RESYNC_TICKS: float = 20.0

var snapshot_rate: int = 20
var latest_server_tick: int = 0
var render_tick: float = -1.0
var target_delay_ticks: float = 4.5
var jitter_sec: float = 0.0
var estimated_loss_rate: float = 0.0
var underrun_count: int = 0
var gap_count: int = 0
var packets_received: int = 0

var _last_arrival_sec: float = -1.0
var _last_server_tick: int = 0
var _clock_sec: float = 0.0


func _init(rate: int = 20) -> void:
	set_snapshot_rate(rate)


func set_snapshot_rate(rate: int) -> void:
	snapshot_rate = 30 if rate == 30 else 20
	target_delay_ticks = _base_delay_ticks()


func push_snapshot(server_tick: int, arrival_sec: float = -1.0) -> bool:
	if server_tick <= 0 or server_tick <= latest_server_tick:
		return false

	var now_sec: float = _clock_sec if arrival_sec < 0.0 else arrival_sec
	var interval_ticks: float = TICK_RATE / float(snapshot_rate)
	packets_received += 1

	if _last_server_tick > 0 and _last_arrival_sec >= 0.0:
		var tick_delta: int = server_tick - _last_server_tick
		var expected_dt: float = float(tick_delta) / TICK_RATE
		var actual_dt: float = maxf(0.0, now_sec - _last_arrival_sec)
		var transit_delta: float = absf(actual_dt - expected_dt)
		jitter_sec += (transit_delta - jitter_sec) * JITTER_ALPHA

		var expected_intervals: int = maxi(1, roundi(float(tick_delta) / interval_ticks))
		var missed: int = maxi(0, expected_intervals - 1)
		if missed > 0:
			gap_count += missed
		var sample_loss: float = clampf(float(missed) / float(expected_intervals), 0.0, 1.0)
		estimated_loss_rate += (sample_loss - estimated_loss_rate) * LOSS_ALPHA

	_last_server_tick = server_tick
	_last_arrival_sec = now_sec
	latest_server_tick = server_tick

	var jitter_ticks: float = jitter_sec * TICK_RATE * JITTER_MULTIPLIER
	var loss_ticks: float = interval_ticks if estimated_loss_rate > 0.02 else 0.0
	target_delay_ticks = clampf(
		_base_delay_ticks() + jitter_ticks + loss_ticks,
		MIN_DELAY_TICKS,
		MAX_DELAY_TICKS
	)

	if render_tick < 0.0:
		render_tick = maxf(0.0, float(latest_server_tick) - target_delay_ticks)
	return true


func advance(delta: float) -> float:
	var dt: float = maxf(delta, 0.0)
	_clock_sec += dt
	if latest_server_tick <= 0:
		return render_tick

	var target_render: float = maxf(0.0, float(latest_server_tick) - target_delay_ticks)
	if render_tick < 0.0:
		render_tick = target_render
		return render_tick

	var drift: float = target_render - render_tick
	if absf(drift) >= HARD_RESYNC_TICKS:
		render_tick = target_render
	else:
		var rate: float = clampf(1.0 + drift * CATCHUP_GAIN, MIN_PLAYBACK_RATE, MAX_PLAYBACK_RATE)
		render_tick += dt * TICK_RATE * rate

	if render_tick > float(latest_server_tick):
		render_tick = float(latest_server_tick)
		underrun_count += 1
	return render_tick


func get_jitter_ms() -> float:
	return jitter_sec * 1000.0


func get_stats() -> Dictionary:
	return {
		"snapshot_rate": snapshot_rate,
		"latest_server_tick": latest_server_tick,
		"render_tick": render_tick,
		"target_delay_ticks": target_delay_ticks,
		"jitter_ms": get_jitter_ms(),
		"estimated_loss_rate": estimated_loss_rate,
		"underrun_count": underrun_count,
		"gap_count": gap_count,
		"packets_received": packets_received,
	}


func reset() -> void:
	latest_server_tick = 0
	render_tick = -1.0
	jitter_sec = 0.0
	estimated_loss_rate = 0.0
	underrun_count = 0
	gap_count = 0
	packets_received = 0
	_last_arrival_sec = -1.0
	_last_server_tick = 0
	_clock_sec = 0.0
	target_delay_ticks = _base_delay_ticks()


func dispose() -> void:
	reset()


func _base_delay_ticks() -> float:
	return 4.5 if snapshot_rate == 20 else 3.0
