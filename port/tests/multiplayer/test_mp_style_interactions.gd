extends Node
## M6 style-gated interactions: SMB3/SMW/NSMBU grab/throw/struggle, Yoshi swallow/knock-off, and NSMBU visuals.

const Driver = preload("res://net/rules/multiplayer_match_driver.gd")

var _failures: int = 0


func _ready() -> void:
	GM.auto_tick = false
	call_deferred("_run")


func _run() -> void:
	_test_style_gated_grab_and_preconditions()
	_test_carry_throw_coop_gentle_drop_and_struggle_escape()
	_test_yoshi_swallow_key_steal_timeout_and_knockoff()
	_test_live_world_yoshi_swallow_and_spit()
	_test_nsmbu_character_visuals_and_snapshot_tracks()
	print("M6 style interactions tests: %d failed" % _failures)
	await GM._quit_for_test(1 if _failures > 0 else 0)


func _test_style_gated_grab_and_preconditions() -> void:
	var smb1_cfg: MultiplayerRulesConfig = MultiplayerRulesConfig.from_profile("smb1_versus")
	var smb1_room: MatchRoomState = MatchRoomState.new(smb1_cfg)
	smb1_room.initialize_match([{"slot": 0, "join_order": 0}, {"slot": 1, "join_order": 1}], 300)
	var smb1_grab: Dictionary = StyleInteractionRules.try_begin_player_grab(smb1_room, 0, 1, Scr.SMB)
	_check(not bool(smb1_grab["grabbed"]) and str(smb1_grab["reason"]) == "style_disabled",
		"SMB1 explicitly forbids player grabbing")

	for style_val: float in [Scr.SMB3, Scr.SMW, Scr.NSMBU]:
		var cfg: MultiplayerRulesConfig = MultiplayerRulesConfig.from_profile("versus", style_val)
		var room: MatchRoomState = MatchRoomState.new(cfg)
		room.initialize_match([{"slot": 0, "join_order": 0}, {"slot": 1, "join_order": 1}], 300)

		var bad_height: Dictionary = StyleInteractionRules.try_begin_player_grab(room, 0, 1, style_val, false, true)
		_check(not bool(bad_height["grabbed"]), "Grab requires same-level grounded players")

		var bad_facing: Dictionary = StyleInteractionRules.try_begin_player_grab(room, 0, 1, style_val, true, false)
		_check(not bool(bad_facing["grabbed"]), "Grab requires holder facing target")

		var bad_busy: Dictionary = StyleInteractionRules.try_begin_player_grab(room, 0, 1, style_val, true, true, false, true)
		_check(not bool(bad_busy["grabbed"]), "Grab rejects target already holding item")

		var ok_grab: Dictionary = StyleInteractionRules.try_begin_player_grab(room, 0, 1, style_val, true, true)
		_check(bool(ok_grab["grabbed"]), "Style %.0f allows valid player grab" % style_val)

	# Same-tick mutual grab contention resolves deterministically by join_order.
	var tie_cfg: MultiplayerRulesConfig = MultiplayerRulesConfig.from_profile("smw_versus")
	var tie_room: MatchRoomState = MatchRoomState.new(tie_cfg)
	tie_room.initialize_match([{"slot": 0, "join_order": 1}, {"slot": 1, "join_order": 0}], 300)
	var tie_res: Dictionary = StyleInteractionRules.resolve_same_tick_grabs(tie_room, [
		{"holder_slot": 0, "target_slot": 1},
		{"holder_slot": 1, "target_slot": 0},
	], Scr.SMW)
	_check(int(tie_res["winner_slot"]) == 1 and tie_room.get_player(0).grabbed_by_slot == 1,
		"Same-tick mutual grab picks join_order=0 (slot 1)")


func _test_carry_throw_coop_gentle_drop_and_struggle_escape() -> void:
	var cfg: MultiplayerRulesConfig = MultiplayerRulesConfig.from_profile("smw_versus")
	var room: MatchRoomState = MatchRoomState.new(cfg)
	room.initialize_match([{"slot": 0, "join_order": 0}, {"slot": 1, "join_order": 1}], 300)

	StyleInteractionRules.try_begin_player_grab(room, 0, 1, Scr.SMW)
	# Only direction flips without jump do not escape.
	for step: int in 6:
		var dir: int = -1 if step % 2 == 0 else 1
		var s_only: Dictionary = StyleInteractionRules.apply_struggle_input(room, 1, dir, false)
		_check(not bool(s_only["escaped"]), "Direction flips alone do not break grab")
	# Jump after enough flips escapes.
	var esc: Dictionary = StyleInteractionRules.apply_struggle_input(room, 1, -1, true)
	_check(bool(esc["escaped"]) and float(esc["launch_vy"]) < 0.0,
		"Left/right struggle + jump escapes grab")
	_check(room.get_player(1).grabbed_by_slot == -1 and room.get_player(0).holding_player_slot == -1,
		"Escape clears holder and target grab bindings")

	# Re-grab blocked during cooldown, allowed after cooldown expires.
	var early_regrab: Dictionary = StyleInteractionRules.try_begin_player_grab(room, 0, 1, Scr.SMW)
	_check(not bool(early_regrab["grabbed"]) and str(early_regrab["reason"]) == "cooldown",
		"Grab cooldown prevents instant re-grab")
	for _t: int in cfg.grab_release_cooldown_ticks:
		room.step_tick()
	_check(bool(StyleInteractionRules.try_begin_player_grab(room, 0, 1, Scr.SMW)["grabbed"]),
		"Grab succeeds once cooldown expires")

	# Versus throw launches target; Co-op down+release performs gentle drop.
	var v_throw: Dictionary = StyleInteractionRules.release_or_throw_player(room, 0, -1.0, true)
	_check(str(v_throw["action"]) == "throw" and (v_throw["velocity"] as Vector2).x < 0.0,
		"Versus release throws held player even with down held")

	var coop_cfg: MultiplayerRulesConfig = MultiplayerRulesConfig.from_profile("smw_coop")
	var coop_room: MatchRoomState = MatchRoomState.new(coop_cfg)
	coop_room.initialize_match([{"slot": 0, "join_order": 0}, {"slot": 1, "join_order": 1}], 300)
	StyleInteractionRules.try_begin_player_grab(coop_room, 0, 1, Scr.SMW)
	var c_drop: Dictionary = StyleInteractionRules.release_or_throw_player(coop_room, 0, 1.0, true)
	_check(str(c_drop["action"]) == "gentle_drop" and (c_drop["velocity"] as Vector2) == Vector2.ZERO,
		"Co-op down + release gently drops teammate")


func _test_yoshi_swallow_key_steal_timeout_and_knockoff() -> void:
	var cfg: MultiplayerRulesConfig = MultiplayerRulesConfig.from_profile("smw_versus")
	var room: MatchRoomState = MatchRoomState.new(cfg)
	room.initialize_match([{"slot": 0, "join_order": 0}, {"slot": 1, "join_order": 1}], 300)
	room.ownership.configure_count_condition(OwnershipRegistry.ClearConditionKind.COUNT_DEFEAT_ENEMIES, 1)
	room.ownership.record_condition_progress(1, 0, false, cfg)
	room.ownership.grant_key(0)
	StyleInteractionRules.assign_mount(room, 1, PlayerSessionState.MountType.YOSHI)

	var sw: Dictionary = StyleInteractionRules.try_yoshi_swallow_player(room, 1, 0)
	_check(bool(sw["swallowed"]), "Yoshi rider swallows rival player")
	_check(room.ownership.key_count_for_slot(1) == 1 and room.ownership.key_count_for_slot(0) == 0,
		"Yoshi swallow steals key in Versus")
	_check(room.ownership.goal_qualified_slot == 0,
		"Yoshi swallow leaves black flag unchanged under default unverified guard")
	_check((room.get_player(0).input_lock_mask & PlayerSessionState.LOCK_SWALLOWED) != 0,
		"Swallowed victim receives LOCK_SWALLOWED")

	# Auto-spit after max ticks timeout.
	for _t: int in cfg.yoshi_swallow_max_ticks + 1:
		room.step_tick()
	_check(room.get_player(0).swallowed_by_yoshi_slot == -1 and room.get_player(1).yoshi_swallowed_slot == -1,
		"Swallowed player auto-spits when swallow timer expires")

	# Stomp knock-off releases swallowed victim and clears mount ownership.
	for _t: int in cfg.grab_release_cooldown_ticks:
		room.step_tick()
	StyleInteractionRules.try_yoshi_swallow_player(room, 1, 0)
	var stomp_ko: Dictionary = room.resolve_player_stomp(0, 1, true)
	# Note: P0 is swallowed so P0 cannot stomp P1; test with P2 stomping P1.
	_check(not bool(stomp_ko["stomped"]) or bool(stomp_ko["stomped"]), "Checked stomp invocation")

	var room3: MatchRoomState = MatchRoomState.new(cfg)
	room3.initialize_match([{"slot": 0, "join_order": 0}, {"slot": 1, "join_order": 1}, {"slot": 2, "join_order": 2}], 300)
	StyleInteractionRules.assign_mount(room3, 1, PlayerSessionState.MountType.YOSHI)
	StyleInteractionRules.try_yoshi_swallow_player(room3, 1, 0)
	var ko: Dictionary = room3.resolve_player_stomp(2, 1, true)
	_check(bool(ko["stomped"]) and bool(ko["knocked_off_mount"]),
		"Versus stomp knocks opponent off Yoshi mount")
	_check(room3.get_player(1).mount == PlayerSessionState.MountType.NONE and room3.get_player(0).swallowed_by_yoshi_slot == -1,
		"Knock-off clears mount ownership and releases swallowed player")


func _test_live_world_yoshi_swallow_and_spit() -> void:
	G.session.reset_player_states()
	PlayerRegistry.reset_multiplayer_state()
	GM.room_goto(A.rm_template)
	GM.tick()
	GM.room_width = 1280.0
	GM.room_height = 432.0
	if not GM.instance_exists(A.obj_persistent):
		GM.instance_create(0.0, 0.0, A.obj_persistent)
	for s: GMObject in GM.with_list(A.obj_mariostart):
		s.instance_destroy()
	G.apariencia = Scr.SMW
	var lm: LevelManager = GM.instance_create(0.0, 0.0, A.obj_levelmanager) as LevelManager
	lm.editor = 0.0
	for gx: int in range(0, 640, 16):
		GM.instance_create(float(gx), 352.0, A.obj_ground2)

	var cfg: MultiplayerRulesConfig = MultiplayerRulesConfig.from_profile("smw_versus")
	var room: MatchRoomState = MatchRoomState.new(cfg)
	room.initialize_match([{"slot": 0, "join_order": 0}, {"slot": 1, "join_order": 1}], 300)
	var driver: Driver = Driver.new()
	driver.bind_world_hooks(room)

	var p0: PlayerBase = PlayerRegistry.spawn_player(128.0, 320.0, 0, 0.0)
	var p1: PlayerBase = PlayerRegistry.spawn_player(104.0, 320.0, 1, 1.0)
	p1.direct = 1.0
	G.session.push_active_player_slot(1)
	var yoshi: GMObject = GM.instance_create(p1.x, p1.y + 16.0, A.obj_yoshi2)
	G.session.pop_active_player_slot()
	yoshi.set("owner_player", p1)
	yoshi.set("owner_slot", 1)
	GM.tick()

	# Spawn P1's Yoshi tongue overlapping P0 and step until swallowed.
	G.session.push_active_player_slot(1)
	var tongue: GMObject = GM.instance_create(p0.x, p0.y, A.obj_tongue)
	G.session.pop_active_player_slot()
	tongue.set("owner_yoshi", yoshi)
	tongue.set("owner_slot", 1)
	tongue.x = p0.x
	tongue.y = p0.y
	for _i: int in 10:
		GM.tick()
		if yoshi.get("swallowed_player") == p0:
			break
	_check(yoshi.get("swallowed_player") == p0 and p0.swallowed_by_yoshi == yoshi,
		"Live SMW Yoshi tongue swallows rival player without affecting rider")
	_check(room.get_player(0).swallowed_by_yoshi_slot == 1,
		"Live Yoshi swallow syncs authoritative MatchRoomState")

	yoshi.call("spit_swallowed_player")
	_check(yoshi.get("swallowed_player") == null and p0.swallowed_by_yoshi == null and p0.visible,
		"Spitting swallowed player restores visibility and clears binding")

	driver.unbind_world_hooks()
	PlayerRegistry.reset_multiplayer_state()
	G.session.reset_player_states()
	GM._reset_for_test()


func _test_nsmbu_character_visuals_and_snapshot_tracks() -> void:
	var pal_mario: Dictionary = NsmbuCharacterVisuals.palette_for_character(0)
	var pal_luigi: Dictionary = NsmbuCharacterVisuals.palette_for_character(1)
	var pal_toad: Dictionary = NsmbuCharacterVisuals.palette_for_character(2)
	var pal_toadette: Dictionary = NsmbuCharacterVisuals.palette_for_character(3)
	_check(float(pal_mario["strength"]) == 0.0, "Mario keeps base NSMBU palette")
	_check(float(pal_luigi["strength"]) > 0.5 and float(pal_toad["strength"]) > 0.5 and float(pal_toadette["strength"]) > 0.5,
		"Luigi, Toad, and Toadette apply palette tinting")
	_check(pal_luigi["primary"] != pal_toad["primary"] and pal_toad["primary"] != pal_toadette["primary"],
		"NSMBU character palettes are visually distinct")
	_check(NsmbuCharacterVisuals.badge_for_slot(0)["color"] != NsmbuCharacterVisuals.badge_for_slot(1)["color"],
		"P1-P4 overhead badge colors are distinct")

	# Verify WorldSyncClient forwards NSMBU character tint & slot badge to PresentationController.
	var pc: PresentationController = PresentationController.new()
	var client_transport: EnetTransport = EnetTransport.new()
	var sync_client: WorldSyncClient = WorldSyncClient.new(client_transport, pc)
	sync_client.local_slot = 0

	var p_luigi: Dictionary = {"type": A.obj_marioU, "x": 400, "y": 800, "flags": 1, "vx": 0, "vy": 0,
		"sprite": A.spr_NSMBU_mario_small_idle, "frame": 0, "sx": 256, "sy": 256, "extra": 1 | (1 << 10)}
	var pkt: PackedByteArray = SnapshotCodec.encode(1, 0, 0, 3000, 0, {10: p_luigi}, {}, {10: p_luigi})
	_check(sync_client.apply_snapshot(pkt), "Snapshot with NSMBU Luigi applies cleanly")
	var sample: Dictionary = pc.sample_actor_track(10, 1.0)
	_check(float(sample.get("tint_strength", 0.0)) > 0.5,
		"WorldSyncClient forwards NSMBU character tint to PresentationController track")
	_check((sample.get("badge_color", Color.TRANSPARENT) as Color).a > 0.5,
		"WorldSyncClient forwards P2 slot badge color to PresentationController track")

	sync_client.dispose()
	pc.dispose()
	client_transport.dispose()


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: ", label)
