extends Node
## Alea M3 SMB1 pink coins, keys, doors, black-flag conditions, and stomp-steal tests (P-01, K-02, K-03).

const Driver = preload("res://net/rules/multiplayer_match_driver.gd")

var _failures: int = 0


func _ready() -> void:
	GM.auto_tick = false
	call_deferred("_run")


func _run() -> void:
	_test_k02_pooled_pink_coins_and_clear_conditions()
	_test_k03_p01_stomp_steal_bubble_keys_and_unlocked_door()
	_test_smb1_grab_disabled_and_m6_styles_enabled()
	_test_live_world_stomp_and_key_door_hooks()
	print("M3 Alea ownership tests: %d failed" % _failures)
	await GM._quit_for_test(1 if _failures > 0 else 0)


func _test_k02_pooled_pink_coins_and_clear_conditions() -> void:
	var cfg: MultiplayerRulesConfig = MultiplayerRulesConfig.smb1_versus_default()
	var room: MatchRoomState = MatchRoomState.new(cfg)
	room.initialize_match([{"slot": 0, "join_order": 0}, {"slot": 1, "join_order": 1}], 300)

	# Pooled pink coins: A collects 1 & 2, B collects final 3rd -> B gets the key.
	room.ownership.configure_pink_coins(3)
	var p1: Dictionary = room.ownership.collect_pink_coin(0, 0)
	var p2: Dictionary = room.ownership.collect_pink_coin(1, 0)
	var p3: Dictionary = room.ownership.collect_pink_coin(2, 1)
	_check(int(p1["spawned_key_id"]) == 0 and int(p2["spawned_key_id"]) == 0,
		"K-02: Early pink coins do not spawn key")
	_check(int(p3["spawned_key_id"]) > 0 and int(p3["key_awarded_slot"]) == 1,
		"K-02: Final pink coin collector (B) receives the spawned key")
	_check(room.ownership.key_count_for_slot(0) == 0 and room.ownership.key_count_for_slot(1) == 1,
		"K-02: Key ownership reflects final pink coin collector")

	# Count-based clear condition (defeat 3 enemies): A kills 2, B kills 3rd -> B gets black flag.
	room.ownership.configure_count_condition(OwnershipRegistry.ClearConditionKind.COUNT_DEFEAT_ENEMIES, 3)
	room.ownership.record_condition_progress(1, 0, false, cfg)
	room.ownership.record_condition_progress(1, 0, false, cfg)
	var fin_cond: Dictionary = room.ownership.record_condition_progress(1, 1, false, cfg)
	_check(bool(fin_cond["awarded_now"]) and room.ownership.goal_qualified_slot == 1,
		"K-02: Global count completion awards transferable black flag to threshold achiever")

	# State-based condition (Fire Mario) evaluated in real time, lost immediately on powerdown.
	room.ownership.configure_state_condition(OwnershipRegistry.ClearConditionKind.STATE_POWERUP, Scr.cs_fire)
	var ps0: PlayerSessionState = room.get_player(0)
	ps0.powerup = Scr.cs_fire
	_check(room.ownership.is_slot_goal_qualified(0, ps0), "K-02: Fire Mario satisfies state clear condition")
	ps0.powerup = Scr.cs_big
	_check(not room.ownership.is_slot_goal_qualified(0, ps0),
		"K-02: Losing Fire form immediately revokes state clear condition")


func _test_k03_p01_stomp_steal_bubble_keys_and_unlocked_door() -> void:
	var cfg: MultiplayerRulesConfig = MultiplayerRulesConfig.smb1_versus_default()
	cfg.stomp_steals_all_keys = false
	var room: MatchRoomState = MatchRoomState.new(cfg)
	room.initialize_match([{"slot": 0, "join_order": 0}, {"slot": 1, "join_order": 1}], 300)
	room.ownership.configure_count_condition(OwnershipRegistry.ClearConditionKind.COUNT_DEFEAT_ENEMIES, 1)
	room.ownership.record_condition_progress(1, 0, false, cfg)
	room.ownership.grant_key(0)
	room.ownership.grant_key(0)

	# Side contact does NOT steal.
	var side_res: Dictionary = room.resolve_player_stomp(1, 0, false)
	_check(not bool(side_res["stomped"]), "P-01/K-03: Side contact does not trigger stomp steal")

	# Stomp from above bounces attacker and steals 1 key + black flag.
	var stomp_res: Dictionary = room.resolve_player_stomp(1, 0, true)
	_check(bool(stomp_res["stomped"]) and bool(stomp_res["bounced"]),
		"P-01: Stomp from above bounces attacker")
	_check((stomp_res["stolen_keys"] as Array).size() == 1 and bool(stomp_res["stole_black_flag"]),
		"K-03: Stomp steals key and black flag from victim")
	_check(room.ownership.key_count_for_slot(0) == 1 and room.ownership.key_count_for_slot(1) == 1,
		"K-03: Single-key theft leaves victim's second key")
	_check(room.ownership.goal_qualified_slot == 1, "K-03: Black flag transferred to attacker")

	# Death drops remaining key into bubble, reclaimable by owner or rival.
	var dropped: Array[int] = room.ownership.drop_keys_to_bubble(0, Vector2(100.0, 200.0), "MAIN")
	_check(dropped.size() == 1 and room.ownership.key_count_for_slot(0) == 0,
		"K-03: Death drops owned key into bubble")
	_check(room.ownership.claim_bubble_key(dropped[0], 0), "K-03: Original owner can reclaim bubble key")

	# Unlocked key door stays open for subsequent players without keys.
	var u1: Dictionary = room.ownership.try_unlock_door("kdoor_1", 1)
	_check(bool(u1["allowed"]) and bool(u1["unlocked_now"]), "K-03: B unlocks key door using 1 key")
	room.ownership.consume_key(0)  # A now has 0 keys.
	var u2: Dictionary = room.ownership.try_unlock_door("kdoor_1", 0)
	_check(bool(u2["allowed"]) and not bool(u2["unlocked_now"]),
		"K-03: Already-unlocked key door lets subsequent player pass without key")


func _test_smb1_grab_disabled_and_m6_styles_enabled() -> void:
	var cfg: MultiplayerRulesConfig = MultiplayerRulesConfig.smb1_versus_default()
	_check(not cfg.allow_player_grab(Scr.SMB), "P-01: SMB1 player grab disabled in rules")
	_check(not PlayerHolding.can_grab_player(Scr.SMB), "P-01: SMB1 player grab disabled in PlayerHolding")
	_check(cfg.allow_player_grab(Scr.SMB3) and cfg.allow_player_grab(Scr.SMW) and cfg.allow_player_grab(Scr.NSMBU),
		"M6 hook: SMB3/SMW/NSMBU styles retain grab eligibility")


func _test_live_world_stomp_and_key_door_hooks() -> void:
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
	G.apariencia = Scr.SMB
	var lm: LevelManager = GM.instance_create(0.0, 0.0, A.obj_levelmanager) as LevelManager
	lm.editor = 0.0
	for gx: int in range(0, 640, 16):
		GM.instance_create(float(gx), 352.0, A.obj_ground2)

	var cfg: MultiplayerRulesConfig = MultiplayerRulesConfig.smb1_versus_default()
	var room: MatchRoomState = MatchRoomState.new(cfg)
	room.initialize_match([{"slot": 0, "join_order": 0}, {"slot": 1, "join_order": 1}], 300)
	var driver: Driver = Driver.new()
	driver.bind_world_hooks(room)

	var p0: PlayerBase = PlayerRegistry.spawn_player(96.0, 320.0, 0, 0.0)
	var p1: PlayerBase = PlayerRegistry.spawn_player(96.0, 290.0, 1, 1.0)
	room.ownership.grant_key(0)
	G.session.state_for_slot(0).keys = 1.0
	GM.tick()

	p1.x = p0.x
	p1.y = p0.bbox_top - (p1.bbox_bottom - p1.y) + 2.0
	p1.vspeed = 2.0
	GM.tick()
	_check(room.ownership.key_count_for_slot(1) == 1 and room.ownership.key_count_for_slot(0) == 0,
		"Live SMB1 stomp transfers key from P0 to P1")
	_check(p1.vspeed < 0.0, "Live SMB1 stomp bounces attacker upward")

	driver.unbind_world_hooks()
	PlayerRegistry.reset_multiplayer_state()
	G.session.reset_player_states()
	GM._reset_for_test()


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: ", label)
