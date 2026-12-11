extends Node
## M6 Online Co-op tests (F-03): shared clear conditions, Start/Checkpoint/Teammate respawn, timer reset, and UI.

var _failures: int = 0
var _harness: MpTestHarness = null


func _ready() -> void:
	GM.auto_tick = false
	get_window().size = Vector2i(1152, 648)
	NativeUI.enabled_for_tests = true
	G.config.language = float(Locale.ENGLISH)
	call_deferred("_run")


func _run() -> void:
	_test_coop_shared_count_vs_personal_state_conditions()
	_test_coop_stomp_no_steal_and_team_goal_clear()
	_test_coop_respawn_selector_protection_and_team_wipe()
	_test_coop_vote_restart_timer_reset()
	await _test_coop_ui_unlock_and_loopback_session()
	await _cleanup_all()
	print("M6 Online Co-op tests: %d failed" % _failures)
	await GM._quit_for_test(1 if _failures > 0 else 0)


func _test_coop_shared_count_vs_personal_state_conditions() -> void:
	var cfg: MultiplayerRulesConfig = MultiplayerRulesConfig.from_profile("online_coop")
	var room: MatchRoomState = MatchRoomState.new(cfg)
	room.initialize_match([{"slot": 0, "join_order": 0}, {"slot": 1, "join_order": 1}], 300)

	# Shared count condition: P0 defeats 2, P1 defeats 1 -> team completes condition.
	room.ownership.configure_count_condition(OwnershipRegistry.ClearConditionKind.COUNT_DEFEAT_ENEMIES, 3)
	room.ownership.record_condition_progress(2, 0, false, cfg)
	_check(not room.ownership.is_slot_goal_qualified(0, room.get_player(0), cfg),
		"Co-op count condition requires full target before qualifying")
	var done: Dictionary = room.ownership.record_condition_progress(1, 1, false, cfg)
	_check(bool(done["coop_completed"]) and room.ownership.is_slot_goal_qualified(0, room.get_player(0), cfg)
		and room.ownership.is_slot_goal_qualified(1, room.get_player(1), cfg),
		"Co-op count condition qualifies all teammates once shared target is met")

	# P0 dying does not revoke completed shared count condition.
	room.record_player_death(0, Vector2(64.0, 200.0))
	_check(room.ownership.is_slot_goal_qualified(1, room.get_player(1), cfg),
		"Co-op count condition remains complete after one player dies")

	# Personal state condition (Fire Mario / Yoshi mount) remains strictly per player.
	room.ownership.configure_state_condition(OwnershipRegistry.ClearConditionKind.STATE_POWERUP, Scr.cs_fire)
	room.get_player(0).powerup = Scr.cs_fire
	room.get_player(1).powerup = Scr.cs_big
	_check(room.ownership.is_slot_goal_qualified(0, room.get_player(0), cfg)
		and not room.ownership.is_slot_goal_qualified(1, room.get_player(1), cfg),
		"Co-op powerup clear condition is evaluated individually per player")
	room.get_player(0).powerup = Scr.cs_small
	_check(not room.ownership.is_slot_goal_qualified(0, room.get_player(0), cfg),
		"Losing powerup immediately revokes personal clear condition in Co-op")

	room.ownership.configure_mount_condition(PlayerSessionState.MountType.YOSHI)
	StyleInteractionRules.assign_mount(room, 1, PlayerSessionState.MountType.YOSHI)
	_check(room.ownership.is_slot_goal_qualified(1, room.get_player(1), cfg)
		and not room.ownership.is_slot_goal_qualified(0, room.get_player(0), cfg),
		"Co-op Yoshi mount condition requires personal mount")


func _test_coop_stomp_no_steal_and_team_goal_clear() -> void:
	var cfg: MultiplayerRulesConfig = MultiplayerRulesConfig.from_profile("smw_coop")
	var room: MatchRoomState = MatchRoomState.new(cfg)
	room.initialize_match([{"slot": 0, "join_order": 0}, {"slot": 1, "join_order": 1}], 300)
	room.ownership.grant_key(0)
	StyleInteractionRules.assign_mount(room, 0, PlayerSessionState.MountType.YOSHI)

	var stomp: Dictionary = room.resolve_player_stomp(1, 0, true)
	_check(bool(stomp["stomped"]) and bool(stomp["bounced"]) and (stomp["stolen_keys"] as Array).is_empty(),
		"Co-op stomp bounces attacker without stealing teammate keys")
	_check(room.get_player(0).mount == PlayerSessionState.MountType.YOSHI,
		"Co-op stomp does not knock teammate off Yoshi")

	room.submit_goal_touch(1, MultiplayerRulesConfig.EndPiece.FLAGPOLE_SMB1, false)
	var res: Dictionary = room.step_tick()
	var goals: Array = res["resolved_goals"]
	_check(room.coop_team_cleared and room.phase == MatchRoomState.Phase.FINISHED,
		"Co-op goal touch clears the match for the whole team")
	_check(goals.size() == 1 and int(goals[0]["outcome"]) == MatchRoomState.GoalOutcome.COOP_CLEAR,
		"Co-op goal touch records GoalOutcome.COOP_CLEAR without LATE_TOUCH_LOSES")


func _test_coop_respawn_selector_protection_and_team_wipe() -> void:
	var cfg: MultiplayerRulesConfig = MultiplayerRulesConfig.from_profile("online_coop")
	var room: MatchRoomState = MatchRoomState.new(cfg)
	room.zones.register_zone_region("MAIN", Rect2(0, 0, 2000, 432))
	room.zones.register_zone_region("SUB1", Rect2(2000, 0, 2000, 432))
	room.initialize_match([{"slot": 0, "join_order": 0}, {"slot": 1, "join_order": 1}], 300)

	# P0 activates shared checkpoint; P1 enters SUB1; P0 breaks a brick and dies.
	room.activate_checkpoint(0, Vector2(400.0, 320.0))
	room.zones.set_player_zone(1, "SUB1")
	room.get_player(1).zone_id = "SUB1"
	room.zones.record_broken_tile(Vector2i(12, 20), "brick")
	var death0: Dictionary = room.record_player_death(0, Vector2(200.0, 320.0))
	_check(not bool(death0["team_wipe"]), "Single death in 2p Co-op is not a team wipe")

	var opts: Array[Dictionary] = room.get_coop_respawn_options(0, {1: Vector2(2300.0, 280.0)})
	_check(opts.size() == 3, "F-03: Respawn selector lists Start, Shared Checkpoint, and alive Teammate")

	# P0 chooses Teammate respawn to P1 in SUB1 -> gets separated coop_warp_protection_ticks.
	var r_mate: Dictionary = room.resolve_coop_respawn(
		0, MatchRoomState.CoopRespawnOption.TEAMMATE, 1, Vector2(64.0, 320.0), {1: Vector2(2300.0, 280.0)}
	)
	_check(bool(r_mate["respawned"]) and str(r_mate["zone_id"]) == "SUB1",
		"F-03: Teammate respawn moves player to teammate's sub-zone")
	var ps0: PlayerSessionState = room.get_player(0)
	_check(ps0.coop_warp_protection_ticks == cfg.coop_warp_protection_ticks
		and ps0.damage_blink_ticks == 0 and ps0.star_invincible_ticks == 0,
		"F-03: Teammate respawn grants dedicated coop_warp_protection_ticks")
	_check(bool(ps0.evaluate_hazard(MultiplayerRulesConfig.HAZARD_ENEMY_BODY, cfg)["blocked"]),
		"Co-op warp protection blocks enemy contact hazard")
	_check(room.zones.is_tile_broken(Vector2i(12, 20)),
		"Broken terrain bricks persist across Co-op teammate respawn")

	# Teammate dies while P0 is dead -> fallback to shared checkpoint & team wipe recovery.
	room.record_player_death(0, Vector2(2300.0, 280.0))
	var death1: Dictionary = room.record_player_death(1, Vector2(2300.0, 280.0))
	_check(bool(death1["team_wipe"]), "F-03: Both players dead triggers Co-op team wipe")
	var fallback_res: Dictionary = room.resolve_coop_respawn(
		0, MatchRoomState.CoopRespawnOption.TEAMMATE, 1, Vector2(64.0, 320.0)
	)
	_check(bool(fallback_res["fallback"])
		and int(fallback_res["option"]) == MatchRoomState.CoopRespawnOption.CHECKPOINT,
		"Unavailable teammate gracefully falls back to shared checkpoint")

	room.record_player_death(0, Vector2(400.0, 320.0))
	var wipe_res: Dictionary = room.resolve_coop_team_wipe(Vector2(64.0, 320.0))
	_check((wipe_res["respawned_slots"] as Array).size() == 2
		and room.get_player(0).alive and room.get_player(1).alive,
		"Team wipe respawns all players together at shared checkpoint")


func _test_coop_vote_restart_timer_reset() -> void:
	var cfg: MultiplayerRulesConfig = MultiplayerRulesConfig.from_profile("online_coop")
	var room: MatchRoomState = MatchRoomState.new(cfg)
	room.initialize_match([{"slot": 0, "join_order": 0}, {"slot": 1, "join_order": 1}], 300)
	room.activate_checkpoint(0, Vector2(400.0, 320.0))
	room.zones.record_broken_tile(Vector2i(8, 8), "brick")
	for _i: int in 3600:
		room.step_tick()
	_check(room.remaining_ticks == 14400, "Co-op clock ticks down to 240s")

	room.cast_restart_vote(0)
	var v_res: Dictionary = room.cast_restart_vote(1)
	_check(bool(v_res["triggered"]) and bool(v_res["clock_reset"]),
		"F-03 (Nintendo 1.1.0): Co-op unanimous vote restart resets full timer")
	_check(room.remaining_ticks == 18000 and not room.coop_checkpoint_active
		and not room.zones.is_tile_broken(Vector2i(8, 8)),
		"Co-op vote restart restores 300s clock and clears checkpoints and broken tiles")


func _test_coop_ui_unlock_and_loopback_session() -> void:
	GM.game_start(A.rm_logo)
	await get_tree().physics_frame
	await get_tree().process_frame

	_check(NativeUI.show_multiplayer_lobby(), "Lobby opens for Co-op UI verification")
	await get_tree().physics_frame
	var lobby: HdMpLobby = NativeUI.find_children("*", "HdMpLobby", true, false)[0] as HdMpLobby
	var mode_opt: OptionButton = lobby.find_child("ModeOption", true, false) as OptionButton
	_check(mode_opt != null and not mode_opt.is_item_disabled(1),
		"M6 unlocks Online Co-op option in HdMpLobby")
	NativeUI.close_panels()

	_harness = MpTestHarness.new()
	_check(_harness.start_listen_host(2, {"game_mode": "online_coop", "rules_profile": "online_coop"}) == OK,
		"Co-op listen host starts")
	_harness.add_client("CoopMate", 1)
	_check(_harness.wait_until(func() -> bool: return _harness.host.get_connected_player_count() == 2, 200),
		"Co-op client connects to listen host")

	NativeUI.mp_controller.auto_poll = false
	NativeUI.mp_controller.attach_session(_harness.host, false)
	await get_tree().physics_frame
	var room_ui: HdMpRoom = NativeUI.find_children("*", "HdMpRoom", true, false)[0] as HdMpRoom
	var rules_opt: OptionButton = room_ui.find_child("RulesOption", true, false) as OptionButton
	_check(rules_opt != null and not rules_opt.is_item_disabled(1) and rules_opt.selected == 1,
		"M6 unlocks and selects Online Co-op in HdMpRoom")

	var rules: MatchRoomState = _harness.host.start_match_rules(null, 300)
	_check(rules.rules.mode == MultiplayerRulesConfig.Mode.COOP,
		"NetSessionManager.start_match_rules resolves online_coop profile to Mode.COOP")

	rules.submit_goal_touch(0, MultiplayerRulesConfig.EndPiece.FLAGPOLE_SMB1, false)
	rules.step_tick()
	var summary: Dictionary = _harness.host.build_match_results_summary()
	_check(bool(summary.get("coop_team_cleared", false)),
		"Results summary reports coop_team_cleared")


func _cleanup_all() -> void:
	NativeUI.close_panels()
	if NativeUI.mp_controller != null:
		NativeUI.mp_controller.reset_for_tests()
	if _harness != null:
		_harness.dispose()
		_harness = null
	PlayerRegistry.reset_multiplayer_state()
	G.session.reset_player_states()
	await get_tree().physics_frame
	await get_tree().process_frame


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: ", label)
