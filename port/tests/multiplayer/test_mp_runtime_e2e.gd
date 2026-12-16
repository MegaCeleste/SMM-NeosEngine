extends Node
## End-to-end runtime verification for Listen Server, Pure Client, and Dedicated Server orchestration.

const Harness = preload("res://tests/multiplayer/mp_test_harness.gd")

var _failures: int = 0
var _checks: int = 0


func _ready() -> void:
	GM.auto_tick = false
	GM._reset_for_test()
	_test_listen_server_authority_e2e()
	_test_client_static_world_overlay_e2e()
	_test_dedicated_server_auto_start_e2e()
	_test_system_character_assignment_and_sprites()
	_test_player_horizontal_push_collision()
	_test_audio_loops_and_particle_reuse()
	await _test_flagpole_goal_completion_without_freeze()
	GM._reset_for_test()
	PlayerRegistry.reset_multiplayer_state()
	print("Multiplayer runtime E2E tests: %d checks, %d failed" % [_checks, _failures])
	await GM._quit_for_test(1 if _failures > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	_checks += 1
	if not cond:
		_failures += 1
		printerr("FAIL: ", msg)


func _sample_level_dir_and_file() -> Array[String]:
	var sample_dir: String = ProjectSettings.globalize_path("res://").path_join("../docs/samples").simplify_path()
	return [sample_dir, "3.5.1level1.swe"]


func _test_listen_server_authority_e2e() -> void:
	var harness: Harness = Harness.new()
	_check(harness.start_listen_host(4, {"host_name": "Host"}) == OK, "Listen host starts on loopback")
	var client: NetSessionManager = harness.add_client("Guest", 1)
	var joined: bool = harness.wait_until(func() -> bool:
		return (
			harness.host.get_connected_player_count() == 2
			and client.state == NetSessionManager.State.LOBBY
		)
	)
	_check(joined, "Guest connects and enters lobby")

	var host_runtime: MultiplayerMatchRuntime = MultiplayerMatchRuntime.new(harness.host, true, 20)
	var sample_info: Array[String] = _sample_level_dir_and_file()
	var err_msg: String = harness.host.select_level_file(sample_info[0], sample_info[1])
	_check(err_msg.is_empty(), "Listen host prepares sample level: %s" % err_msg)
	_check(harness.host.begin_level_transfer() == OK, "Listen host begins level transfer")

	var started: bool = harness.wait_until(func() -> bool:
		return (
			harness.host.state == NetSessionManager.State.IN_MATCH
			and client.state == NetSessionManager.State.IN_MATCH
		)
	)
	_check(started, "Host and guest complete transfer and countdown into IN_MATCH")

	_check(GM.room == A.rm_guardabot_play, "Authority enters rm_guardabot_play")
	_check(not GM.instance_exists(A.obj_mariostart), "Single-player mariostart card removed")
	_check(PlayerRegistry.multi_player_mode, "PlayerRegistry.multi_player_mode enabled")
	var p0: PlayerBase = PlayerRegistry.by_slot(0)
	var p1: PlayerBase = PlayerRegistry.by_slot(1)
	_check(p0 != null and p1 != null, "Both P0 and P1 spawn into level")
	_check(harness.host.sync_authority != null and harness.host.match_rules != null, "Authority sync & rules active")

	client.start_world_sync(Callable(), Callable(), GM.presentation, 20)
	var start_x1: float = p1.x if p1 != null else 0.0
	var move_right: PlayerInputFrame = PlayerInputFrame.new()
	move_right.held = 1 << PlayerInputFrame.Action.RIGHT
	for step_idx: int in range(1, 50):
		client.sync_client.send_input(move_right, step_idx)
		harness.step_network(1)
		host_runtime.step(1.0 / 60.0)
		harness.step_network(1)
		OS.delay_msec(2)

	p1 = PlayerRegistry.by_slot(1)
	_check(p1 != null and p1.x > start_x1 + 10.0, "Remote P1 moves right under ENet client input")
	_check(client.sync_client.latest_tick > 0, "Client receives authoritative snapshots")
	_check(client.sync_client.local_player_net_id > 0, "Client tracks its own local player net_id")

	# Individual restart respawns P0
	if p0 != null:
		p0.x += 48.0
	var restart_res: Dictionary = harness.host.request_restart_self()
	_check(bool(restart_res.get("restarted", false)), "Host individual restart succeeds")
	p0 = PlayerRegistry.by_slot(0)
	_check(p0 != null and p0.x <= host_runtime.spawn_origin.x + 8.0, "P0 respawns near spawn origin")

	# Finishing match rules automatically transitions both host and client to POST_MATCH
	harness.host.match_rules.phase = MatchRoomState.Phase.FINISHED
	host_runtime.step(1.0 / 60.0)
	var finished: bool = harness.wait_until(func() -> bool:
		return (
			harness.host.state == NetSessionManager.State.POST_MATCH
			and client.state == NetSessionManager.State.POST_MATCH
		)
	)
	_check(finished, "Finished rules transition both peers to POST_MATCH")
	_check(not client.last_match_results.is_empty(), "Client receives match results summary")

	# Rematch returns cleanly to IN_MATCH
	_check(harness.host.rematch() == OK, "Host triggers rematch")
	var restarted: bool = harness.wait_until(func() -> bool:
		return (
			harness.host.state == NetSessionManager.State.IN_MATCH
			and client.state == NetSessionManager.State.IN_MATCH
		)
	)
	_check(restarted, "Rematch re-enters IN_MATCH")

	var disconnects: Array[int] = []
	client.transport.peer_disconnected.connect(func(id: int, _reason: int) -> void: disconnects.append(id))
	harness.host.transport.disconnect_peer(harness.host.get_slot(1).peer_id)
	_check(harness.wait_until(func() -> bool: return client.state == NetSessionManager.State.IDLE),
		"Disconnect returns the client to idle")
	harness.step_network(10)
	_check(not client.transport.is_active() and disconnects == [TransportAdapter.SERVER_PEER_ID],
		"Polling after disconnect stays inactive and emits only one notification")
	host_runtime.dispose()
	harness.dispose()
	_check(not PlayerRegistry.multi_player_mode, "Teardown resets multi_player_mode")


func _test_client_static_world_overlay_e2e() -> void:
	GM._reset_for_test()
	var sample_info: Array[String] = _sample_level_dir_and_file()
	var loaded: LevelCodecV1.Result = LevelFiles.read(
		sample_info[0], sample_info[1], LevelTransferManager.DEFAULT_LEGACY_SWE_KEY
	)
	_check(loaded.succeeded(), "Sample level loads for client overlay test")

	var client: NetSessionManager = NetSessionManager.new()
	client.role = NetSessionManager.Role.CLIENT
	client.local_slot_index = 1
	# Enter from a live room so the outgoing transition runs, as it does in the lobby.
	GM.instance_create(0.0, 0.0, A.obj_persistent)
	GM.room_goto(A.rm_title)
	GM.tick()
	client.active_level_document = loaded.document
	var runtime: MultiplayerMatchRuntime = MultiplayerMatchRuntime.new(client, false, 20)

	client._set_state(NetSessionManager.State.COUNTDOWN)
	_check(GM.room == A.rm_guardabot_play, "Client loads static world during COUNTDOWN")
	_check(PlayerRegistry.count() == 0, "Client destroys local simulation players")
	var persistent: GamePersistence = GM.instance_find(A.obj_persistent, 0) as GamePersistence
	_check(persistent.mode == 0.0 and persistent.alarm[0] < 0, "No frozen outgoing room fade")
	_check(not GM.sprite_exists(persistent.back), "No previous room screenshot over client terrain")
	var ground: GMObject = GM.instance_find(A.obj_ground2, 0)
	_check(ground.sprite_index == Scr.scr_tiles_ground_start(ground), "Start terrain uses transferred style")

	var hidden_syncable_count: int = 0
	for inst: GMObject in GM.runtime.instances:
		if NetEntityRegistry.is_syncable_entity(inst) and not inst.visible:
			hidden_syncable_count += 1
	_check(hidden_syncable_count > 0, "Client hides syncable simulation entities")
	_check(GM.instance_exists(A.obj_ground2), "Client retains static ground geometry for rendering & prediction")
	_check(GM.camera_get_view_target(GM.view_get_camera(0)) == GM.noone, "Client clears levelmanager view target lock")

	var pipe_inst: GMObject = GM.instance_create(160.0, 288.0, A.obj_tuberia)
	var coin_inst: GMObject = GM.instance_create(200.0, 256.0, A.obj_coin)
	var onoff_plat: GMObject = GM.instance_create(240.0, 256.0, A.obj_onoffplatform)
	_check(not NetEntityRegistry.is_syncable_entity(pipe_inst), "Static multi-part pipe stays client-rendered")
	_check(NetEntityRegistry.is_syncable_entity(coin_inst), "Dynamic coin is network-syncable")
	_check(NetEntityRegistry.is_syncable_entity(onoff_plat), "Dynamic ON/OFF platform is network-syncable")
	coin_inst.image_alpha = 1.0
	coin_inst.image_angle = 0.0
	_check(NetEntityRegistry.encode_visual_flags(coin_inst) == 1, "Default opaque unrotated entity encodes flags == 1")
	coin_inst.image_alpha = 0.5
	coin_inst.image_angle = 90.0
	var decoded_vis: Dictionary = NetEntityRegistry.decode_visual_flags(NetEntityRegistry.encode_visual_flags(coin_inst))
	_check(
		bool(decoded_vis["visible"])
		and absf(float(decoded_vis["alpha"]) - 0.5) < 0.08
		and absf(float(decoded_vis["angle"]) - 90.0) < 6.0,
		"Visual flags round-trip alpha and angle"
	)
	pipe_inst.instance_destroy()
	coin_inst.instance_destroy()
	onoff_plat.instance_destroy()

	client._set_state(NetSessionManager.State.IN_MATCH)
	_check(client.sync_client != null and client.sync_client.predictor == null,
		"Client disables simplified prediction by default to match authority")

	var encoded: PackedByteArray = SnapshotCodec.encode(
		60,
		0,
		1,
		1800,
		0,
		{
			101: {
				"type": A.obj_mario,
				"x": roundi((runtime.spawn_origin.x + 320.0) * 4.0),
				"y": roundi(runtime.spawn_origin.y * 4.0),
				"vx": 0,
				"vy": 0,
				"sprite": A.spr_SMB_mario_small_idle,
				"frame": 0,
				"sx": 256,
				"sy": 256,
				"flags": 1,
				"extra": 1 | (1 << 10),
				"global": true,
			}
		},
		{},
		{}
	)
	_check(client.sync_client.apply_snapshot(encoded), "Client applies synthetic snapshot")
	var key: InputEventKey = InputEventKey.new()
	var saved_right: float = G.derecha
	G.derecha = KEY_D
	key.keycode = KEY_D
	key.pressed = true
	GM._unhandled_input(key)
	var frozen_tick: int = GM.tick_count
	runtime.step(1.0 / 60.0)
	_check(GM.keyboard_check(KEY_D), "Client latches movement without a simulation tick")
	_check(GM.camera_get_view_x(GM.view_get_camera(0)) > 10.0,
		"Client camera follows P2 snapshot position after draw_frame()")
	key.pressed = false
	GM._unhandled_input(key)
	GM.set_virtual_key_state(77, int(G.saltar), true)
	runtime.step(1.0 / 60.0)
	_check(not GM.keyboard_check(KEY_D) and GM.keyboard_check(int(G.saltar)), "Release and touch jump latch")
	GM.set_virtual_key_state(77, int(G.saltar), false)
	runtime.step(1.0 / 60.0)
	_check(not GM.keyboard_check(int(G.saltar)) and GM.tick_count == frozen_tick, "Client world remains static")
	G.derecha = saved_right
	_check(GM.presentation.actor_tracks_overlay_enabled, "Presentation overlay enabled after client step")
	_check(GM.presentation.actor_tracks_render_tick >= 0.0, "Presentation overlay render tick populated")

	runtime.dispose()
	client.dispose()
	_check(not GM.presentation.actor_tracks_overlay_enabled, "Overlay disabled after client runtime teardown")
	_check(not PlayerRegistry.multi_player_mode, "multi_player_mode cleared after client teardown")


func _test_dedicated_server_auto_start_e2e() -> void:
	GM._reset_for_test()
	var harness: Harness = Harness.new()
	_check(harness.start_dedicated_host(4) == OK, "Dedicated server binds loopback port")
	var runtime: MultiplayerMatchRuntime = MultiplayerMatchRuntime.new(harness.host, true, 20)
	var sample_info: Array[String] = _sample_level_dir_and_file()
	_check(harness.host.select_level_file(sample_info[0], sample_info[1]).is_empty(), "Dedicated server loads level")

	var c0: NetSessionManager = harness.add_client("P1", 0)
	var c1: NetSessionManager = harness.add_client("P2", 1)
	var joined: bool = harness.wait_until(func() -> bool:
		return (
			harness.host.get_connected_player_count() == 2
			and c0.state == NetSessionManager.State.LOBBY
			and c1.state == NetSessionManager.State.LOBBY
		)
	)
	_check(joined, "Both dedicated server clients enter lobby")
	_check(c0.is_local_room_host(), "First dedicated server peer promoted to room host")
	c0.update_local_profile("P1", 0, true)
	c1.update_local_profile("P2", 1, true)
	var ready_peers: bool = harness.wait_until(func() -> bool:
		return (
			harness.host.get_slot(0) != null
			and harness.host.get_slot(0).is_ready
			and harness.host.get_slot(1) != null
			and harness.host.get_slot(1).is_ready
		)
	)
	_check(ready_peers, "Both dedicated clients mark ready")
	# Host client initiates match via host_start_match forwarding
	_check(c0.begin_level_transfer() == OK, "Promoted host client triggers dedicated match start")
	var started: bool = harness.wait_until(func() -> bool:
		return (
			harness.host.state == NetSessionManager.State.IN_MATCH
			and c0.state == NetSessionManager.State.IN_MATCH
			and c1.state == NetSessionManager.State.IN_MATCH
		)
	)
	_check(started, "Dedicated server and both clients reach IN_MATCH")
	_check(PlayerRegistry.count() == 2, "Dedicated server spawns both players")

	runtime.dispose()
	harness.dispose()


func _test_system_character_assignment_and_sprites() -> void:
	GM._reset_for_test()
	var saved_cfg_char: float = G.config.character
	G.config.character = 2.0  # Simulate user single-player config set to Toad.
	var harness: Harness = Harness.new()
	_check(harness.start_listen_host(4, {"host_name": "Host", "host_character": 2}) == OK,
		"Char test listen host starts")
	var c1: NetSessionManager = harness.add_client("P2", 2)
	_check(harness.wait_until(func() -> bool:
		return harness.host.get_connected_player_count() == 2 and c1.state == NetSessionManager.State.LOBBY
	), "P2 joins for 2p character assignment test")

	var runtime: MultiplayerMatchRuntime = MultiplayerMatchRuntime.new(harness.host, true, 30)
	var sample_info: Array[String] = _sample_level_dir_and_file()
	_check(harness.host.select_level_file(sample_info[0], sample_info[1]).is_empty(), "Load level for char test")
	_check(harness.host.begin_level_transfer() == OK, "Start transfer for char test")
	_check(harness.wait_until(func() -> bool: return harness.host.state == NetSessionManager.State.IN_MATCH),
		"2p match reaches IN_MATCH")
	_check(harness.host.get_slot(0).character_id == 0 and harness.host.get_slot(1).character_id == 1,
		"2p match forces Mario (0) and Luigi (1) regardless of Toad config")
	var p0: PlayerBase = PlayerRegistry.by_slot(0)
	var p1: PlayerBase = PlayerRegistry.by_slot(1)
	_check(p0 != null and p1 != null and p0.sprite_index != p1.sprite_index,
		"Spawned 2p players use distinct Mario and Luigi sprites")
	_check(p0.sprite_index != A.spr_SMB_toad_small_idle and p1.sprite_index != A.spr_SMB_toad_small_idle,
		"Neither 2p player renders Toad sprite")

	# Verify 3p and 4p unique random character assignment.
	harness.host.return_to_lobby()
	var c2: NetSessionManager = harness.add_client("P3", 0)
	var c3: NetSessionManager = harness.add_client("P4", 0)
	_check(harness.wait_until(func() -> bool: return harness.host.get_connected_player_count() == 4),
		"4 players connected for unique assignment check")
	harness.host.assign_system_characters(true)
	var assigned: Array[int] = []
	for i: int in 4:
		var cid: int = harness.host.get_slot(i).character_id
		if not assigned.has(cid):
			assigned.append(cid)
	_check(assigned.size() == 4, "4p match assigns 4 unique characters without duplicates")
	_check(c2 != null and c3 != null, "4p clients valid")

	runtime.dispose()
	harness.dispose()
	G.config.character = saved_cfg_char


func _test_player_horizontal_push_collision() -> void:
	GM._reset_for_test()
	PlayerRegistry.reset_multiplayer_state()
	GM.room_goto(A.rm_template)
	GM.tick()
	GM.room_width = 640.0
	GM.room_height = 432.0
	if not GM.instance_exists(A.obj_persistent):
		GM.instance_create(0.0, 0.0, A.obj_persistent)
	for s: GMObject in GM.with_list(A.obj_mariostart):
		s.instance_destroy()
	G.apariencia = Scr.SMB
	var lm: LevelManager = GM.instance_create(0.0, 0.0, A.obj_levelmanager) as LevelManager
	lm.editor = 0.0
	for gx: int in range(0, 640, 16):
		GM.instance_create(float(gx), 352.0, A.obj_ground2)

	PlayerRegistry.multi_player_mode = true
	var p0: PlayerBase = PlayerRegistry.spawn_player(100.0, 320.0, 0, 0.0)
	var p1: PlayerBase = PlayerRegistry.spawn_player(124.0, 320.0, 1, 1.0)
	var init_p1_x: float = p1.x
	GM.set_external_slot(0, true)
	GM.set_external_slot(1, true)
	GM.submit_external_slot(0, 1 << PlayerInputFrame.Action.RIGHT)
	GM.submit_external_slot(1, 0)
	var push_distances: Array[float] = []
	for tick_idx: int in 40:
		GM.tick()
		if tick_idx >= 25:
			push_distances.append(p1.x - p0.x)
	_check(p1.x > init_p1_x + 4.0 and p0.x < p1.x,
		"Running P1 pushes stationary P2 rightward without passing through")
	_check(
		push_distances.max() - push_distances.min() <= 0.05 and push_distances.min() >= 8.0,
		"Pushed player separation stays constant without tick jitter"
	)

	p1.trigger_stomp_squash()
	GM.tick()
	_check(
		p1.net_sync_scale_x() > 1.0 and p1.net_sync_scale_y() < 0.99,
		"Stomp squash scales the synced player sprite"
	)
	var presentation: PresentationController = GM.presentation
	var track_id: int = 99001
	var sprite_id: int = p1.sprite_index if p1.sprite_index >= 0 else 0
	var sample_visual: Dictionary = {"depth": p1.depth, "foot_anchor": true, "casts_shadow": true}
	var player_position: Vector2 = Vector2(p1.x, p1.y)
	presentation.remove_actor_track(track_id)
	presentation.push_actor_sample(
		track_id, 0, player_position, sprite_id, 0.0, Vector2(1.0, 1.0), true, sample_visual
	)
	presentation.push_actor_sample(
		track_id, 1, player_position, sprite_id, 0.0, Vector2(1.0, 0.82), true, sample_visual
	)
	var mid_sample: Dictionary = presentation.sample_actor_track(track_id, 0.5)
	var mid_scale: Vector2 = mid_sample.get("scale", Vector2.ZERO) as Vector2
	_check(
		is_equal_approx(mid_scale.x, 1.0) and absf(mid_scale.y - 0.91) < 0.001,
		"Stomp squash scale interpolates smoothly between samples"
	)
	var no_shadow_visual: Dictionary = sample_visual.duplicate()
	no_shadow_visual["depth"] = -9999.0
	no_shadow_visual["casts_shadow"] = false
	presentation.remove_actor_track(track_id)
	presentation.push_actor_sample(track_id, 2, player_position, sprite_id, 0.0, Vector2.ONE, true, no_shadow_visual)
	_check(
		not bool(presentation.sample_actor_track(track_id, 2.0).get("casts_shadow", true)),
		"Actor track sample preserves the casts_shadow flag"
	)
	G.shadows = 1.0
	GM._sprite_shadows.dispose()
	presentation.actor_tracks_overlay_enabled = true
	presentation.actor_tracks_render_tick = 2.0
	GM.runtime.draw_frame()
	_check(
		GM._sprite_shadows._sprite_shadow_pass.is_valid(),
		"Overlay-only depth initializes the sprite shadow pass"
	)
	presentation.clear_actor_tracks()

	# Place solid wall directly ahead of P2 and ensure P1 cannot push P2 inside the wall.
	var wall_x: float = ceilf((p1.x + 24.0) / 16.0) * 16.0
	GM.instance_create(wall_x, 336.0, A.obj_solid)
	GM.instance_create(wall_x, 320.0, A.obj_solid)
	for _i: int in 35:
		GM.tick()
	_check(p1.x < wall_x and p0.x < p1.x, "P1 cannot push P2 into solid wall or pass through")
	GM.set_external_slot(0, false)
	GM.set_external_slot(1, false)
	PlayerRegistry.reset_multiplayer_state()
	GM._reset_for_test()


func _test_audio_loops_and_particle_reuse() -> void:
	GM._reset_for_test()
	PlayerRegistry.reset_multiplayer_state()
	var loop_handle: int = GM.audio_play_sound(A.snd_SMB_music_ground, 1.0, true)
	var one_shot: int = GM.audio_play_sound(A.snd_stomp, 0.0, false)
	_check(GM.audio_is_playing(A.snd_SMB_music_ground), "Sound index finds playing loop")
	GM.audio_stop_loops()
	_check(not GM.audio_is_playing(loop_handle), "Stopping loops releases looping handles")
	_check(GM.audio_is_playing(one_shot), "Stopping loops preserves one-shot handles")
	GM.audio_stop_all()
	_check(GM._audio._players.is_empty() and GM._audio._handles_by_sound.is_empty(),
		"Stopping all audio clears players and sound index")

	GM.room_goto(A.rm_template)
	GM.tick()
	if not GM.instance_exists(A.obj_persistent):
		GM.instance_create(0.0, 0.0, A.obj_persistent)
	var room_loop: int = GM.audio_play_sound(A.snd_SMB_music_ground, 1.0, true)
	var room_one_shot: int = GM.audio_play_sound(A.snd_stomp, 0.0, false)
	GM.room_goto(A.rm_template)
	GM.tick()
	_check(not GM.audio_is_playing(room_loop), "Room transition releases old room looping handles")
	_check(GM.audio_is_playing(room_one_shot), "Room transition preserves one-shot handles")
	GM.audio_stop_all()

	for i: int in 100:
		var system_id: int = GM.part_system_create()
		var type_id: int = GM.part_type_create()
		if i == 0:
			_check(system_id == 0 and type_id == 0, "First particle system and type use index zero")
		GM.part_system_destroy(system_id)
		GM.part_type_destroy(type_id)
	_check(GM._particles._part_systems.size() <= 1 and GM._particles._part_types.size() <= 1,
		"Particle system and type arrays reuse destroyed slots")
	GM._reset_for_test()


func _test_flagpole_goal_completion_without_freeze() -> void:
	GM._reset_for_test()
	PlayerRegistry.reset_multiplayer_state()
	var saved_test_flag: bool = NativeUI.enabled_for_tests
	NativeUI.enabled_for_tests = false
	GM.auto_tick = true

	var harness: Harness = Harness.new()
	_check(harness.start_listen_host(2, {"host_name": "Host", "countdown_duration_sec": 0.1}) == OK,
		"Flagpole test host starts")
	var client: NetSessionManager = harness.add_client("Guest", 1)
	_check(harness.wait_until(func() -> bool:
		return harness.host.get_connected_player_count() == 2 and client.state == NetSessionManager.State.LOBBY
	), "Guest joins flagpole test")

	NativeUI.mp_controller.auto_poll = false
	NativeUI.mp_controller.auto_drive_runtime = false
	NativeUI.mp_controller.attach_session(harness.host, false)

	var sample_info: Array[String] = _sample_level_dir_and_file()
	_check(harness.host.select_level_file(sample_info[0], sample_info[1]).is_empty(), "Load level for flagpole test")
	_check(harness.host.begin_level_transfer() == OK, "Begin transfer for flagpole test")
	_check(harness.wait_until(func() -> bool: return harness.host.state == NetSessionManager.State.IN_MATCH),
		"Flagpole test enters IN_MATCH")
	_check(NativeUI.uses_native_ui(), "NativeUI.uses_native_ui() remains true during live multiplayer match")

	GM.instance_activate_all()
	var flagpole: GMObject = GM.instance_find(A.obj_flagpole, 0)
	if flagpole == null:
		flagpole = GM.instance_create(200.0, 224.0, A.obj_flagpole)
	var p0: PlayerBase = PlayerRegistry.by_slot(0)
	var p1: PlayerBase = PlayerRegistry.by_slot(1)
	_check(flagpole != null and p0 != null and p1 != null, "Flagpole and players exist")
	if flagpole != null and p0 != null and p1 != null:
		p0.x = flagpole.x
		p0.y = flagpole.y + 64.0
		p1.x = flagpole.x
		p1.y = flagpole.y + 64.0
		for _i: int in 10:
			NativeUI.mp_controller.match_runtime.step(1.0 / 60.0)
			harness.step_network(2)
			if harness.host.state == NetSessionManager.State.POST_MATCH:
				break
	_check(harness.host.state == NetSessionManager.State.POST_MATCH,
		"Touching flagpole completes match to POST_MATCH without freezing")
	await get_tree().process_frame
	var results_panel: Node = NativeUI.find_child("HdMpResults", true, false)
	_check(results_panel != null and (results_panel as Control).visible,
		"HdMpResults opens visibly after flagpole win even with enabled_for_tests = false")

	NativeUI.mp_controller.reset_for_tests()
	NativeUI.mp_controller.auto_poll = true
	NativeUI.mp_controller.auto_drive_runtime = true
	NativeUI.close_panels()
	NativeUI.enabled_for_tests = saved_test_flag
	GM.auto_tick = false
	harness.dispose()
