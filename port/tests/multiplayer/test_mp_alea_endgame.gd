extends Node
## Alea M3 SMB1 vote restart, quit-triggered lives, checkpoints, and goal adjudication tests (v0.4, P-02, F-02).

var _failures: int = 0


func _ready() -> void:
	GM.auto_tick = false
	call_deferred("_run")


func _run() -> void:
	_test_v04_vote_restart_versus_vs_coop_and_individual_withdrawal()
	_test_v04_quit_triggered_lives_thresholds_and_solo_reset()
	_test_p02_f02_checkpoints_same_tick_goal_and_post_win_window()
	_test_f02_end_piece_matrix_and_fatal_same_tick()
	print("M3 Alea endgame tests: %d failed" % _failures)
	await GM._quit_for_test(1 if _failures > 0 else 0)


func _test_v04_vote_restart_versus_vs_coop_and_individual_withdrawal() -> void:
	# Versus: 300s -> 240s, unanimous vote resets layout WITHOUT refilling clock.
	var v_cfg: MultiplayerRulesConfig = MultiplayerRulesConfig.smb1_versus_default()
	var v_room: MatchRoomState = MatchRoomState.new(v_cfg)
	v_room.initialize_match([{"slot": 0, "join_order": 0}, {"slot": 1, "join_order": 1}], 300)
	for _i: int in 3600:
		v_room.step_tick()
	_check(v_room.remaining_ticks == 14400, "v0.4: Match clock ticked down to 240s (14400 ticks)")

	v_room.zones.record_broken_tile(Vector2i(10, 10), "brick")
	var v_vote1: Dictionary = v_room.cast_restart_vote(0)
	_check(not bool(v_vote1["triggered"]), "v0.4: Single vote does not trigger restart")

	# Individual restart withdraws prior global vote.
	v_room.request_individual_restart(0)
	var v_vote2: Dictionary = v_room.cast_restart_vote(1)
	_check(not bool(v_vote2["triggered"]),
		"v0.4: Individual restart withdrew A's vote, so B's vote alone does not trigger global restart")

	var v_vote3: Dictionary = v_room.cast_restart_vote(0)
	_check(bool(v_vote3["triggered"]) and not bool(v_vote3["clock_reset"]),
		"v0.4: Versus unanimous vote triggers full restart without resetting clock")
	_check(v_room.remaining_ticks == 14400, "v0.4: Versus clock preserved at 240s after vote restart")
	_check(not v_room.zones.is_tile_broken(Vector2i(10, 10)), "v0.4: Layout broken tiles cleared on restart")

	# Forfeited player excluded from vote denominator.
	var f_room: MatchRoomState = MatchRoomState.new(v_cfg)
	f_room.initialize_match(
		[{"slot": 0, "join_order": 0}, {"slot": 1, "join_order": 1}, {"slot": 2, "join_order": 2}], 300
	)
	f_room.on_player_leave_or_forfeit(2, true)
	f_room.cast_restart_vote(0)
	var f_vote: Dictionary = f_room.cast_restart_vote(1)
	_check(bool(f_vote["triggered"]), "v0.4: Forfeited player excluded from vote restart requirement")

	# Co-op: unanimous vote resets full level timer (Nintendo Ver. 1.1.0).
	var c_cfg: MultiplayerRulesConfig = MultiplayerRulesConfig.coop_default()
	var c_room: MatchRoomState = MatchRoomState.new(c_cfg)
	c_room.initialize_match([{"slot": 0, "join_order": 0}, {"slot": 1, "join_order": 1}], 300)
	for _i: int in 3600:
		c_room.step_tick()
	c_room.cast_restart_vote(0)
	var c_vote: Dictionary = c_room.cast_restart_vote(1)
	_check(bool(c_vote["triggered"]) and bool(c_vote["clock_reset"]),
		"v0.4 (Nintendo 1.1.0): Co-op vote restart resets clock")
	_check(c_room.remaining_ticks == 18000, "v0.4: Co-op clock restored to 300s")


func _test_v04_quit_triggered_lives_thresholds_and_solo_reset() -> void:
	var cfg: MultiplayerRulesConfig = MultiplayerRulesConfig.smb1_versus_default()

	# 4p match: no lives initially, still inactive at 3 players, activates 5 lives at 2 players.
	var r4: MatchRoomState = MatchRoomState.new(cfg)
	r4.initialize_match([
		{"slot": 0, "join_order": 0},
		{"slot": 1, "join_order": 1},
		{"slot": 2, "join_order": 2},
		{"slot": 3, "join_order": 3},
	], 300)
	_check(not r4.get_player(0).lives_active, "v0.4: 4p match starts without fixed 5-life limit")
	var l1: Dictionary = r4.on_player_leave_or_forfeit(3, true)
	_check(not bool(l1["lives_activated"]) and not r4.get_player(0).lives_active,
		"v0.4: 4p -> 3p does not activate quit-lives")
	var l2: Dictionary = r4.on_player_leave_or_forfeit(2, true)
	_check(bool(l2["lives_activated"]) and r4.get_player(0).lives_remaining == 5,
		"v0.4: 4p -> 2p activates 5 lives for remaining players")

	# Coins and 1UPs do not add to quit-lives balance.
	r4.record_coin_or_1up(0, false)
	r4.record_coin_or_1up(0, true)
	_check(r4.get_player(0).lives_remaining == 5, "v0.4: Coins and 1UPs do not increment quit-lives")

	# 2p match: activates 5 lives only when dropping to 1 player; solo restart deducts 1 life & resets layout.
	var r2: MatchRoomState = MatchRoomState.new(cfg)
	r2.initialize_match([{"slot": 0, "join_order": 0}, {"slot": 1, "join_order": 1}], 300)
	_check(not r2.get_player(0).lives_active, "v0.4: 2p match starts without lives")
	r2.on_player_leave_or_forfeit(1, true)
	_check(r2.get_player(0).lives_active and r2.get_player(0).lives_remaining == 5,
		"v0.4: 2p -> 1p activates 5 lives")
	r2.zones.record_broken_tile(Vector2i(5, 5), "brick")
	var solo_res: Dictionary = r2.request_individual_restart(0)
	_check(bool(solo_res["full_reset"]) and r2.get_player(0).lives_remaining == 4,
		"v0.4: Solo restart consumes 1 life and resets layout")
	_check(not r2.zones.is_tile_broken(Vector2i(5, 5)), "v0.4: Solo restart resets broken tiles")

	# 4 more deaths force forfeit.
	for _i: int in 4:
		r2.record_player_death(0, Vector2.ZERO)
	_check(r2.get_player(0).forfeited and r2.phase == MatchRoomState.Phase.FINISHED,
		"v0.4: Losing all 5 quit-lives forces forfeit and ends match")


func _test_p02_f02_checkpoints_same_tick_goal_and_post_win_window() -> void:
	var cfg: MultiplayerRulesConfig = MultiplayerRulesConfig.smb1_versus_default()
	var room: MatchRoomState = MatchRoomState.new(cfg)
	room.initialize_match([{"slot": 0, "join_order": 0}, {"slot": 1, "join_order": 1}], 300)

	# Personal checkpoint isolation.
	room.get_player(0).has_personal_checkpoint = true
	room.get_player(0).personal_checkpoint_pos = Vector2(512.0, 320.0)
	room.get_player(0).personal_checkpoint_zone = "SUB1"
	var b_restart: Dictionary = room.request_individual_restart(1)
	_check(str(b_restart["zone_id"]) == "MAIN", "P-02: B death/restart does not inherit A's checkpoint")
	var a_restart: Dictionary = room.request_individual_restart(0)
	_check(str(a_restart["zone_id"]) == "SUB1", "P-02: A respawns at A's personal checkpoint")

	# Same-tick goal touch deterministic tie-breaker & slot reversal.
	room.submit_goal_touch(1, MultiplayerRulesConfig.EndPiece.FLAGPOLE_SMB1, false)
	room.submit_goal_touch(0, MultiplayerRulesConfig.EndPiece.FLAGPOLE_SMB1, false)
	var tick_res: Dictionary = room.step_tick()
	var goals: Array = tick_res["resolved_goals"]
	_check(room.winner_slot == 0, "P-02/Card C: Same-tick flagpole touch picks slot 0 (join_order 0)")
	_check(goals.size() == 2 and int(goals[1]["outcome"]) == MatchRoomState.GoalOutcome.LATE_TOUCH_LOSES,
		"F-02: Non-winning same-tick flagpole touch marked LATE_TOUCH_LOSES")
	_check(room.warps_locked and room.phase == MatchRoomState.Phase.POST_WIN_WINDOW,
		"F-02: First win locks warps and opens POST_WIN_WINDOW")

	# Reversed join order flips winner.
	var rev_room: MatchRoomState = MatchRoomState.new(cfg)
	rev_room.initialize_match([{"slot": 0, "join_order": 1}, {"slot": 1, "join_order": 0}], 300)
	rev_room.submit_goal_touch(0, MultiplayerRulesConfig.EndPiece.FLAGPOLE_SMB1, false)
	rev_room.submit_goal_touch(1, MultiplayerRulesConfig.EndPiece.FLAGPOLE_SMB1, false)
	rev_room.step_tick()
	_check(rev_room.winner_slot == 1, "Card C: Reversing join_order flips same-tick goal winner to slot 1")

	# Post-win window expires -> FINISHED.
	for _i: int in cfg.post_win_window_ticks:
		room.step_tick()
	_check(room.phase == MatchRoomState.Phase.FINISHED, "F-02: POST_WIN_WINDOW transitions to FINISHED")


func _test_f02_end_piece_matrix_and_fatal_same_tick() -> void:
	var cfg: MultiplayerRulesConfig = MultiplayerRulesConfig.smb1_versus_default()
	var room: MatchRoomState = MatchRoomState.new(cfg)
	room.initialize_match([{"slot": 0, "join_order": 0}, {"slot": 1, "join_order": 1}], 300)

	# Fatal hazard on same tick denies goal touch.
	room.submit_goal_touch(0, MultiplayerRulesConfig.EndPiece.FLAGPOLE_SMB1, true)
	var res_fatal: Dictionary = room.step_tick()
	var outcomes: Array = res_fatal["resolved_goals"]
	_check(outcomes.size() == 1 and int(outcomes[0]["outcome"]) == MatchRoomState.GoalOutcome.DENIED_FATAL_SAME_TICK,
		"Card C: Simultaneous goal touch + fatal hazard denied")
	_check(room.winner_slot == -1, "Card C: Denied fatal touch does not crown winner")

	# EndPiece matrix: Castle Axe / Goal Card / Goal Tape settle immediately without LATE_TOUCH_LOSES.
	for piece: int in [
		MultiplayerRulesConfig.EndPiece.CASTLE_AXE,
		MultiplayerRulesConfig.EndPiece.GOAL_CARD_SMB3,
		MultiplayerRulesConfig.EndPiece.GOAL_TAPE_SMW,
	]:
		var ep_room: MatchRoomState = MatchRoomState.new(cfg)
		ep_room.initialize_match([{"slot": 0, "join_order": 0}, {"slot": 1, "join_order": 1}], 300)
		ep_room.submit_goal_touch(0, piece as MultiplayerRulesConfig.EndPiece, false)
		ep_room.step_tick()
		_check(ep_room.phase == MatchRoomState.Phase.FINISHED,
			"F-02: Non-flagpole endPiece (%d) settles immediately without late-touch window" % piece)


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: ", label)
