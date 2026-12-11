extends Node
## M4 local prediction, reconciliation, jitter buffer, rate limiting, and reconnect tests.

const Authority = preload("res://net/sync/world_sync_authority.gd")
const Client = preload("res://net/sync/world_sync_client.gd")
const Predictor = preload("res://net/sync/local_player_predictor.gd")

var _failures: int = 0


func _ready() -> void:
	GM.auto_tick = false
	call_deferred("_run")


func _run() -> void:
	_test_predictor_ring_buffer_and_reconciliation()
	_test_adaptive_jitter_buffer()
	_test_authority_rate_limiting_and_sanity_bounds()
	_test_weak_network_convergence_smb1()
	_test_disconnect_grace_reconnect_hydration_and_forfeit()
	print("M4 weak-network & prediction tests: %d failed" % _failures)
	await GM._quit_for_test(1 if _failures > 0 else 0)


func _test_predictor_ring_buffer_and_reconciliation() -> void:
	var ctrl: PresentationController = PresentationController.new()
	var pred: Predictor = Predictor.new()
	pred.seed_from_authoritative(Vector2(100.0, 320.0), Vector2.ZERO, 1, 0, 0)

	var move_right: int = (1 << PlayerInputFrame.Action.RIGHT) | (1 << PlayerInputFrame.Action.RUN_GRAB)
	for i: int in range(1, 136):
		pred.predict_input(i, i, move_right)
	_check(pred.get_buffered_count() == Predictor.RING_BUFFER_CAPACITY, "Ring buffer caps at 128 entries")
	var seqs: PackedInt32Array = pred.get_buffered_seqs()
	_check(seqs.size() == 128 and seqs[0] == 8 and seqs[127] == 135, "Ring buffer evicts oldest sequences")

	# 1. Deadzone ignore (<= 1.5 px error)
	var before_deadzone: Vector2 = pred.current_state.position
	# Re-seed a fresh predictor to test exact error bands deterministically.
	pred.reset()
	pred.seed_from_authoritative(Vector2(100.0, 320.0), Vector2.ZERO, 1, 0, 0)
	var rec_pos_at_3: Vector2 = Vector2.ZERO
	for s: int in range(1, 7):
		var st: Predictor.State = pred.predict_input(s, s, move_right)
		if s == 3:
			rec_pos_at_3 = st.position
	before_deadzone = pred.current_state.position
	var dz_res: Dictionary = pred.reconcile(
		3, rec_pos_at_3 + Vector2(1.0, 0.0), Vector2(0.18, 0.0), 1, 0, ctrl, 42
	)
	_check(int(dz_res["mode"]) == Predictor.ReconcileMode.DEADZONE_IGNORED, "Error <= 1.5 px ignored by deadzone")
	_check(pred.current_state.position.is_equal_approx(before_deadzone), "Deadzone leaves predicted state untouched")

	# 2. Smooth blend (1.5 px .. 24.0 px) with PresentationController offset decay
	pred.reset()
	pred.seed_from_authoritative(Vector2(100.0, 320.0), Vector2.ZERO, 1, 0, 0)
	var rec_pos_at_4: Vector2 = Vector2.ZERO
	for s: int in range(1, 7):
		var st: Predictor.State = pred.predict_input(s, s, move_right)
		if s == 4:
			rec_pos_at_4 = st.position
	ctrl.set_actor_track_override(42, pred.current_state.position, 1, 0.0)
	var smooth_res: Dictionary = pred.reconcile(
		4, rec_pos_at_4 + Vector2(-8.0, 0.0), Vector2(0.24, 0.0), 1, 0, ctrl, 42
	)
	_check(int(smooth_res["mode"]) == Predictor.ReconcileMode.SMOOTH_BLEND, "Error 8 px triggers SMOOTH_BLEND")
	var initial_offset: Vector2 = ctrl.get_actor_track_offset(42)
	_check(initial_offset.length() > 1.0, "SMOOTH_BLEND applies non-zero visual offset")
	for _f: int in pred.smooth_frames:
		ctrl.step_actor_track_offsets(1.0)
	_check(ctrl.get_actor_track_offset(42).is_equal_approx(Vector2.ZERO), "Visual offset decays cleanly to zero")

	# 3. Hard snap (> 24.0 px)
	pred.reset()
	pred.seed_from_authoritative(Vector2(100.0, 320.0), Vector2.ZERO, 1, 0, 0)
	var rec_pos_at_2: Vector2 = Vector2.ZERO
	for s: int in range(1, 6):
		var st: Predictor.State = pred.predict_input(s, s, move_right)
		if s == 2:
			rec_pos_at_2 = st.position
	var snap_res: Dictionary = pred.reconcile(
		2, rec_pos_at_2 + Vector2(36.0, 0.0), Vector2.ZERO, 1, 0, ctrl, 42
	)
	_check(int(snap_res["mode"]) == Predictor.ReconcileMode.HARD_SNAP, "Error > 24 px triggers HARD_SNAP")
	_check(ctrl.get_actor_track_offset(42).is_equal_approx(Vector2.ZERO), "HARD_SNAP clears visual offset")

	# 4. State mismatch snap (death / warp)
	var mismatch_res: Dictionary = pred.reconcile(
		4, Vector2(600.0, 120.0), Vector2.ZERO, 0, 0, ctrl, 42
	)
	_check(
		int(mismatch_res["mode"]) == Predictor.ReconcileMode.STATE_MISMATCH_SNAP,
		"Death/warp triggers STATE_MISMATCH_SNAP"
	)
	_check(pred.get_buffered_count() == 0, "Death/warp clears unacknowledged input ring")

	pred.dispose()
	ctrl.dispose()


func _test_adaptive_jitter_buffer() -> void:
	var jb_clean: JitterBuffer = JitterBuffer.new(20)
	var jb_noisy: JitterBuffer = JitterBuffer.new(20)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4242

	var prev_render: float = -1.0
	var monotonic_ok: bool = true
	var bounded_ok: bool = true
	var t_sec: float = 0.0
	for tick: int in range(1, 301):
		t_sec += 1.0 / 60.0
		if tick % 3 == 0:
			jb_clean.push_snapshot(tick, t_sec)
			if tick % 30 != 0:
				var jitter_sec: float = rng.randf_range(-0.025, 0.025)
				jb_noisy.push_snapshot(tick, maxf(0.0, t_sec + jitter_sec))
		jb_clean.advance(1.0 / 60.0)
		var r: float = jb_noisy.advance(1.0 / 60.0)
		if r >= 0.0:
			if prev_render >= 0.0 and r + 0.001 < prev_render:
				monotonic_ok = false
			if r > float(jb_noisy.latest_server_tick) + 0.001:
				bounded_ok = false
			prev_render = r

	_check(monotonic_ok, "JitterBuffer render_tick remains monotonic under 25 ms jitter + packet loss")
	_check(bounded_ok, "JitterBuffer render_tick never exceeds latest_server_tick")
	_check(jb_noisy.gap_count > 0 and jb_noisy.get_jitter_ms() > 0.0, "JitterBuffer detects gaps and jitter")
	_check(
		jb_noisy.target_delay_ticks > jb_clean.target_delay_ticks,
		"JitterBuffer expands target delay under jitter & loss (noisy=%.2f > clean=%.2f)"
		% [jb_noisy.target_delay_ticks, jb_clean.target_delay_ticks]
	)

	# Hard resync check on large drift
	jb_noisy.push_snapshot(600, t_sec + 5.0)
	var jumped: float = jb_noisy.advance(1.0 / 60.0)
	_check(
		absf((float(jb_noisy.latest_server_tick) - jb_noisy.target_delay_ticks) - jumped) < 2.0,
		"JitterBuffer hard-resyncs on large tick jump"
	)

	jb_clean.dispose()
	jb_noisy.dispose()


func _test_authority_rate_limiting_and_sanity_bounds() -> void:
	var server_tx: FaultInjectionTransport = FaultInjectionTransport.new(1, true, 100)
	var client_tx: FaultInjectionTransport = FaultInjectionTransport.new(2, false, 101)
	server_tx.link_peer(2, client_tx)
	client_tx.link_peer(1, server_tx)

	var accepted_masks: Array[int] = []
	var authority: Authority = Authority.new(
		server_tx,
		func(_slot: int, mask: int) -> void: accepted_masks.append(mask)
	)
	authority.add_peer(2, 0)

	# 1. Burst flood: 20 packets in 0 ticks -> burst capacity (8) accepted, remaining 12 rate-limited
	for seq: int in range(1, 21):
		var pkt: PackedByteArray = _make_input_packet(seq, seq, 1 << PlayerInputFrame.Action.RIGHT, 0)
		client_tx.send_packet(1, TransportAdapter.CHANNEL_INPUT, pkt, TransportAdapter.TransferMode.UNRELIABLE_SEQUENCED)
	server_tx.poll()

	var stats: Dictionary = authority.get_peer_security_stats(2)
	_check(int(stats["accepted"]) == 8, "Burst capacity allows 8 inputs before rate limiting")
	_check(int(stats["rate_limited"]) == 12, "Excess burst inputs are rate-limited")

	# Refill token bucket over 3 ticks
	var dummy_entities: Array[GMObject] = []
	for tick: int in range(1, 4):
		authority.after_tick(tick, dummy_entities, {2: Vector2.ZERO})

	# 2. Malformed, stale, huge seq jump, bad client_tick jump, future ack
	client_tx.send_packet(
		1, TransportAdapter.CHANNEL_INPUT, PackedByteArray([1, 2, 3, 4, 5]),
		TransportAdapter.TransferMode.UNRELIABLE_SEQUENCED
	)
	client_tx.send_packet(
		1, TransportAdapter.CHANNEL_INPUT, _make_input_packet(8, 8, 0, 0),
		TransportAdapter.TransferMode.UNRELIABLE_SEQUENCED
	)
	client_tx.send_packet(
		1, TransportAdapter.CHANNEL_INPUT, _make_input_packet(10000, 10, 0, 0),
		TransportAdapter.TransferMode.UNRELIABLE_SEQUENCED
	)
	client_tx.send_packet(
		1, TransportAdapter.CHANNEL_INPUT, _make_input_packet(9, 2500, 0, 0),
		TransportAdapter.TransferMode.UNRELIABLE_SEQUENCED
	)
	client_tx.send_packet(
		1, TransportAdapter.CHANNEL_INPUT, _make_input_packet(9, 10, 0, 99999),
		TransportAdapter.TransferMode.UNRELIABLE_SEQUENCED
	)
	server_tx.poll()

	stats = authority.get_peer_security_stats(2)
	_check(int(stats["malformed"]) == 1, "Authority rejects malformed input packet")
	_check(int(stats["stale"]) == 1, "Authority rejects stale/duplicate input seq")
	_check(int(stats["sanity_rejected"]) == 3, "Authority rejects seq jump, tick jump, and future ack")

	# 3. Valid recovery input succeeds cleanly
	client_tx.send_packet(
		1, TransportAdapter.CHANNEL_INPUT, _make_input_packet(9, 10, 1 << PlayerInputFrame.Action.LEFT, 3),
		TransportAdapter.TransferMode.UNRELIABLE_SEQUENCED
	)
	server_tx.poll()
	stats = authority.get_peer_security_stats(2)
	_check(int(stats["accepted"]) == 9 and accepted_masks.back() == (1 << PlayerInputFrame.Action.LEFT),
		"Authority resumes accepting valid inputs after rejections")

	authority.dispose()
	client_tx.dispose()
	server_tx.dispose()


func _test_weak_network_convergence_smb1() -> void:
	_setup_smb1_world()
	for gx: int in range(0, 2400, 16):
		GM.instance_create(float(gx), 352.0, A.obj_solid)
	for px: int in range(448, 592, 16):
		GM.instance_create(float(px), 160.0, A.obj_solid)
	for wy: int in [128, 144]:
		GM.instance_create(448.0, float(wy), A.obj_solid)
		GM.instance_create(576.0, float(wy), A.obj_solid)

	var p0: PlayerBase = PlayerRegistry.spawn_player(96.0, 320.0, 0, 0.0)
	var p1: PlayerBase = PlayerRegistry.spawn_player(160.0, 320.0, 1, 1.0)
	var near_enemy: GMObject = GM.instance_create(512.0, 144.0, A.obj_galoomba)
	GM.tick()

	var server_tx: FaultInjectionTransport = FaultInjectionTransport.new(1, true, 777)
	var c0_tx: FaultInjectionTransport = FaultInjectionTransport.new(2, false, 778)
	var c1_tx: FaultInjectionTransport = FaultInjectionTransport.new(3, false, 779)

	# 120 ms RTT, 25 ms jitter, 5% packet loss on impaired links
	server_tx.configure_impairment(120.0, 25.0, 0.05, 777)
	c0_tx.configure_impairment(120.0, 25.0, 0.05, 778)
	c1_tx.configure_impairment(60.0, 10.0, 0.02, 779)
	server_tx.link_peer(2, c0_tx)
	server_tx.link_peer(3, c1_tx)
	c0_tx.link_peer(1, server_tx)
	c1_tx.link_peer(1, server_tx)

	GM.set_external_slot(0, true)
	GM.set_external_slot(1, true)
	var authority: Authority = Authority.new(server_tx, GM.submit_external_slot, 20, GM.set_external_slot)
	authority.add_peer(2, 0)
	authority.add_peer(3, 1)

	var ctrl0: PresentationController = PresentationController.new()
	var ctrl1: PresentationController = PresentationController.new()
	var client0: Client = Client.new(c0_tx, ctrl0)
	var client1: Client = Client.new(c1_tx, ctrl1)
	client0.local_slot = 0
	client1.local_slot = 1
	var pred0: Predictor = client0.enable_local_prediction(true)

	var frame_right: PlayerInputFrame = PlayerInputFrame.new()
	frame_right.submit((1 << PlayerInputFrame.Action.RIGHT) | (1 << PlayerInputFrame.Action.RUN_GRAB))
	frame_right.latch()
	var frame_left: PlayerInputFrame = PlayerInputFrame.new()
	frame_left.submit(1 << PlayerInputFrame.Action.LEFT)
	frame_left.latch()
	var frame_idle: PlayerInputFrame = PlayerInputFrame.new()
	frame_idle.latch()

	# Warm up until client0 receives initial baseline and seeds local predictor
	for step_i: int in range(1, 35):
		client0.send_input(frame_idle, step_i)
		client1.send_input(frame_idle, step_i)
		server_tx.advance(1.0 / 60.0)
		GM.tick()
		authority.after_tick(GM.tick_count, GM.instances, {2: Vector2(p0.x, p0.y), 3: Vector2(p1.x, p1.y)})
		c0_tx.advance(1.0 / 60.0)
		c1_tx.advance(1.0 / 60.0)
		client0.present(1.0 / 60.0)
		client1.present(1.0 / 60.0)

	_check(client0.local_player_net_id == p0.net_id and pred0.initialized,
		"Client 0 initializes local predictor from baseline snapshot")

	# Verify zero-latency local movement on input send before server reply arrives
	var pre_input_sample: Dictionary = ctrl0.sample_actor_track(p0.net_id, client0._render_tick)
	for k: int in range(35, 45):
		client0.send_input(frame_right, k)
	var immediate_sample: Dictionary = ctrl0.sample_actor_track(p0.net_id, client0._render_tick)
	_check(
		(immediate_sample.get("position", Vector2.ZERO) as Vector2).x
		> (pre_input_sample.get("position", Vector2.ZERO) as Vector2).x + 1.0,
		"Local prediction moves display position immediately without waiting for RTT"
	)

	# Continue impaired weak-network simulation for 420+ ticks, then settle for 60 ticks
	for step_i: int in range(45, 470):
		var f0: PlayerInputFrame = frame_right if step_i < 390 else frame_idle
		var f1: PlayerInputFrame = frame_left if (step_i >= 60 and step_i < 320) else frame_idle
		client0.send_input(f0, step_i)
		client1.send_input(f1, step_i)
		server_tx.advance(1.0 / 60.0)
		GM.tick()
		authority.after_tick(GM.tick_count, GM.instances, {2: Vector2(p0.x, p0.y), 3: Vector2(p1.x, p1.y)})
		c0_tx.advance(1.0 / 60.0)
		c1_tx.advance(1.0 / 60.0)
		client0.present(1.0 / 60.0)
		client1.present(1.0 / 60.0)

	_check(is_instance_valid(p0) and is_instance_valid(p1) and is_instance_valid(near_enemy),
		"Actors survive 470-tick impaired simulation without crash")
	_check(pred0.total_reconciliations > 10, "Local predictor performs ongoing reconciliations")
	_check(c0_tx.dropped_packets > 0 or server_tx.dropped_packets > 0,
		"FaultInjectionTransport dropped impaired packets during test")

	var local_sample: Dictionary = ctrl0.sample_actor_track(p0.net_id, client0._render_tick)
	var local_disp: Vector2 = local_sample.get("position", Vector2.ZERO) as Vector2
	_check(
		local_disp.distance_to(Vector2(p0.x, p0.y)) < 2.0,
		"Local predicted player converges within 2.0 px of authority (err=%.2f)"
		% local_disp.distance_to(Vector2(p0.x, p0.y))
	)

	var remote_p1_sample: Dictionary = ctrl0.sample_actor_track(p1.net_id, client0._render_tick)
	var remote_p1_disp: Vector2 = remote_p1_sample.get("position", Vector2.ZERO) as Vector2
	_check(
		remote_p1_disp.distance_to(Vector2(p1.x, p1.y)) < 4.0,
		"Remote player converges within 4.0 px via JitterBuffer (err=%.2f)"
		% remote_p1_disp.distance_to(Vector2(p1.x, p1.y))
	)

	client0.dispose()
	client1.dispose()
	ctrl0.dispose()
	ctrl1.dispose()
	authority.dispose()
	c0_tx.dispose()
	c1_tx.dispose()
	server_tx.dispose()
	PlayerRegistry.reset_multiplayer_state()
	G.session.reset_player_states()
	GM._reset_for_test()


func _test_disconnect_grace_reconnect_hydration_and_forfeit() -> void:
	var harness: MpTestHarness = MpTestHarness.new()
	var host_err: Error = harness.start_dedicated_host(4, {
		"room_name": "M4 Reconnect Room",
		"countdown_duration_sec": 0.0,
	})
	_check(host_err == OK, "Dedicated host binds for M4 reconnect test")
	if host_err != OK:
		harness.dispose()
		return

	var c0: NetSessionManager = harness.add_client("Mario", 0)
	var c1: NetSessionManager = harness.add_client("Luigi", 1)
	var joined: bool = harness.wait_until(func() -> bool:
		return (
			harness.host.get_connected_player_count() == 2
			and c0.state == NetSessionManager.State.LOBBY
			and c1.state == NetSessionManager.State.LOBBY
		)
	)
	_check(joined, "2 clients connect to Dedicated Server")
	if not joined:
		harness.dispose()
		return

	var level_doc: Dictionary = {
		"schema_version": 1,
		"meta": {"title": "M4 Reconnect Course", "author": "Test", "description": "Reconnect hydration"},
		"settings": {"theme": "ground", "game_style": "smb", "time_limit": 300},
		"tiles": [],
		"entities": [],
		"links": [],
	}
	_check(harness.host.select_level_document(level_doc).is_empty(), "Host prepares reconnect test level")
	_check(harness.host.begin_level_transfer() == OK, "Host starts level transfer")
	var in_match: bool = harness.wait_until(func() -> bool:
		return (
			harness.host.state == NetSessionManager.State.IN_MATCH
			and c0.state == NetSessionManager.State.IN_MATCH
			and c1.state == NetSessionManager.State.IN_MATCH
		)
	, 400)
	_check(in_match, "Both clients reach IN_MATCH")

	_setup_smb1_world()
	GM.instance_create(0.0, 352.0, A.obj_ground2)
	var p0: PlayerBase = PlayerRegistry.spawn_player(96.0, 320.0, 0, 0.0)
	var p1: PlayerBase = PlayerRegistry.spawn_player(160.0, 320.0, 1, 1.0)
	GM.tick()

	_check(harness.host.start_authority_runtime_sync(20) == OK, "Authority starts runtime sync")
	var match_rules: MatchRoomState = harness.host.start_match_rules(MultiplayerRulesConfig.smb1_versus_default(), 300)
	match_rules.zones.record_broken_tile(Vector2i(5, 10), "brick")
	match_rules.ownership.grant_key(0, "MAIN")
	match_rules.ownership.try_unlock_door("door_1", 0)
	for _t: int in 12:
		match_rules.step_tick()

	var ctrl0: PresentationController = PresentationController.new()
	var ctrl1: PresentationController = PresentationController.new()
	c0.start_world_sync(Callable(), Callable(), ctrl0, 20)
	c1.start_world_sync(Callable(), Callable(), ctrl1, 20)

	for _step: int in 10:
		GM.tick()
		harness.host.step_authority_sync(GM.tick_count)
		harness.step_network(1)

	var grace_slots: Array[int] = []
	var reconnected_slots: Array[int] = []
	var forfeited_slots: Array[int] = []
	var hydration_events: Array[Dictionary] = []
	harness.host.peer_disconnected_grace.connect(
		func(slot_idx: int, _peer_id: int, _sec: float) -> void: grace_slots.append(slot_idx)
	)
	harness.host.peer_reconnected.connect(
		func(slot: PeerSlot) -> void: reconnected_slots.append(slot.slot_index)
	)
	harness.host.peer_forfeited.connect(
		func(slot_idx: int, _reason: String) -> void: forfeited_slots.append(slot_idx)
	)
	c1.match_reconnected.connect(
		func(_slot_idx: int, hydration: Dictionary) -> void: hydration_events.append(hydration)
	)

	# 1. Disconnect client 1 and verify grace window preserves slot without forfeiting
	var saved_token: String = c1.local_reconnect_token
	_check(not saved_token.is_empty(), "Client 1 holds valid reconnect token")
	c1.transport.disconnect_all()
	var entered_grace: bool = harness.wait_until(func() -> bool:
		return grace_slots.size() == 1
	, 200)
	_check(entered_grace, "Authority detects client 1 disconnect and enters grace window")
	var grace_slot: PeerSlot = harness.host.get_slot(1)
	_check(grace_slot != null and not grace_slot.connected, "Grace slot preserved in disconnected state")
	_check(not match_rules.get_player(1).forfeited and not match_rules.get_player(0).lives_active,
		"Grace window does not prematurely forfeit slot or trigger quit-lives")

	# 2. Reconnect client 1 with token and verify hydration + full snapshot resync
	_check(c1.reconnect_to_last_server() == OK, "Client 1 initiates reconnect using stored token")
	var did_reconnect: bool = harness.wait_until(func() -> bool:
		return (
			reconnected_slots.size() == 1
			and hydration_events.size() == 1
			and c1.state == NetSessionManager.State.IN_MATCH
		)
	, 300)
	_check(did_reconnect, "Client 1 reconnects mid-match to preserved slot 1")
	if did_reconnect:
		var hyd: Dictionary = hydration_events[0]
		var broken_list: Array = hyd.get("broken_tiles", [])
		var door_list: Array = hyd.get("unlocked_doors", [])
		_check(broken_list.has("5,10"), "Reconnect hydration includes broken_tiles state")
		_check(door_list.has("door_1"), "Reconnect hydration includes unlocked_doors state")
		_check(int(hyd.get("remaining_ticks", 0)) == match_rules.remaining_ticks,
			"Reconnect hydration includes authoritative match clock")

	for _step: int in 12:
		GM.tick()
		harness.host.step_authority_sync(GM.tick_count)
		harness.step_network(1)
	_check(c1.sync_client.states.has(p0.net_id) and c1.sync_client.states.has(p1.net_id),
		"Reconnected client 1 receives full snapshot resync")

	# 3. Expire reconnect grace window and verify forfeit + 2p->1p quit-lives activation
	harness.host.reconnect_grace_sec = 0.15
	c1.transport.disconnect_all()
	var grace2: bool = harness.wait_until(func() -> bool:
		return grace_slots.size() == 2
	, 200)
	_check(grace2, "Second disconnect enters short grace window")
	var expired: bool = false
	for _w: int in 60:
		harness.step_network(1)
		OS.delay_msec(10)
		if forfeited_slots.size() == 1:
			expired = true
			break
	_check(expired, "Expired reconnect grace window forfeits slot 1")
	_check(harness.host.get_slot(1) == null, "Forfeited slot 1 is released")
	_check(match_rules.get_player(1).forfeited, "MatchRoomState marks slot 1 forfeited")
	_check(match_rules.get_player(0).lives_active and match_rules.get_player(0).lives_remaining == 5,
		"2p -> 1p forfeit activates 5 quit-lives for remaining player")

	ctrl0.dispose()
	ctrl1.dispose()
	harness.dispose()
	PlayerRegistry.reset_multiplayer_state()
	G.session.reset_player_states()
	GM._reset_for_test()


func _setup_smb1_world() -> void:
	G.session.reset_player_states()
	PlayerRegistry.reset_multiplayer_state()
	PlayerRegistry.multi_player_mode = true
	GM.room_goto(A.rm_template)
	GM.tick()
	GM.room_width = 2560.0
	GM.room_height = 432.0
	if not GM.instance_exists(A.obj_persistent):
		GM.instance_create(0.0, 0.0, A.obj_persistent)
	for start_inst: GMObject in GM.with_list(A.obj_mariostart):
		start_inst.instance_destroy()
	G.apariencia = Scr.SMB
	G.bg_level = "ground"
	G.config.character = 0.0
	var lm: LevelManager = GM.instance_find(A.obj_levelmanager, 0) as LevelManager
	if lm == null:
		lm = GM.instance_create(0.0, 0.0, A.obj_levelmanager) as LevelManager
	lm.editor = 0.0
	G.timer = 300.0
	lm.alarm[2] = 60.0


static func _make_input_packet(seq: int, client_tick: int, mask: int, ack: int) -> PackedByteArray:
	var pkt: PackedByteArray = PackedByteArray()
	pkt.resize(13)
	pkt.encode_u32(0, seq)
	pkt.encode_u32(4, client_tick)
	pkt[8] = mask & PlayerInputFrame.ACTION_MASK
	pkt.encode_u32(9, ack)
	return pkt


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL: ", label)
