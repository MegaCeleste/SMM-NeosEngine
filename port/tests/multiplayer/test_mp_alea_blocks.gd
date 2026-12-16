extends Node
## Alea M3 SMB1 ?-block 4-tuple eligibility, item source separation, and despawn tests (B-01..B-05).

const Driver = preload("res://net/rules/multiplayer_match_driver.gd")

var _failures: int = 0


func _ready() -> void:
	GM.auto_tick = false
	call_deferred("_run")


func _run() -> void:
	_test_b01_b03_mushroom_4tuple_and_death_recovery()
	_test_b03_same_tick_tie_breaker_and_slot_reversal()
	_test_b04_external_shell_force_and_despawn_recovery()
	_test_b02_b05_item_source_separation_and_lifecycles()
	_test_live_world_block_and_powerup_hooks()
	print("M3 Alea blocks tests: %d failed" % _failures)
	await GM._quit_for_test(1 if _failures > 0 else 0)


func _test_b01_b03_mushroom_4tuple_and_death_recovery() -> void:
	var cfg: MultiplayerRulesConfig = MultiplayerRulesConfig.smb1_versus_default()
	var room: MatchRoomState = MatchRoomState.new(cfg)
	room.initialize_match([{"slot": 0, "join_order": 0}, {"slot": 1, "join_order": 1}], 300)
	room.blocks.register_block("q_mush", MultiplayerRulesConfig.ItemKind.MUSHROOM, 2)

	# A bumps -> spawns pickup #1.
	var r1: Dictionary = room.blocks.try_activate_block("q_mush", 0, 0, 10, cfg)
	_check(bool(r1["dispensed"]), "B-01: A first bump dispenses mushroom #1")
	var p1_id: int = int(r1["pickup_id"])

	# While #1 is still on the field, A cannot dispense another.
	var r_field: Dictionary = room.blocks.try_activate_block("q_mush", 0, 0, 12, cfg)
	_check(not bool(r_field["dispensed"]) and str(r_field["reason"]) == "active_pickup_on_field",
		"B-03: Block refuses restock while spawned pickup is still active")

	# B steals pickup #1 -> A has not collected yet, so A can re-bump for #2.
	room.blocks.record_pickup_collected(p1_id, 1, 0)
	var r2: Dictionary = room.blocks.try_activate_block("q_mush", 0, 0, 20, cfg)
	_check(bool(r2["dispensed"]), "B-01/B-03: After B steals #1, A can re-bump for #2")
	var p2_id: int = int(r2["pickup_id"])

	# B steals #2 too (2-player cap reached) -> A has NO 3rd bump.
	room.blocks.record_pickup_collected(p2_id, 1, 0)
	var r3: Dictionary = room.blocks.try_activate_block("q_mush", 0, 0, 30, cfg)
	_check(not bool(r3["dispensed"]) and bool(r3["show_empty"]),
		"B-01/B-03: After B steals #2, A has no 3rd bump and block is empty")

	# Separate block where A collects #1 and takes non-fatal damage (life_gen still 0) -> A cannot re-bump.
	room.blocks.register_block("q_self", MultiplayerRulesConfig.ItemKind.MUSHROOM, 2)
	var rs1: Dictionary = room.blocks.try_activate_block("q_self", 0, 0, 40, cfg)
	room.blocks.record_pickup_collected(int(rs1["pickup_id"]), 0, 0)
	var rs2: Dictionary = room.blocks.try_activate_block("q_self", 0, 0, 50, cfg)
	_check(not bool(rs2["dispensed"]) and str(rs2["reason"]) == "already_collected_this_life",
		"B-03: A taking damage without dying does not restore eligibility")

	# A dies (life_gen becomes 1) -> personal eligibility restored once for new life.
	var death_res: Dictionary = room.record_player_death(0, Vector2(64.0, 320.0))
	_check(int(death_res["life_gen"]) == 1, "B-03: A death increments life_gen to 1")
	var r_after_death: Dictionary = room.blocks.try_activate_block("q_mush", 0, 1, 60, cfg)
	_check(bool(r_after_death["dispensed"]), "B-03: A death restores personal ?-block eligibility")
	room.blocks.record_pickup_collected(int(r_after_death["pickup_id"]), 0, 1)
	var r_no_inf: Dictionary = room.blocks.try_activate_block("q_mush", 0, 1, 70, cfg)
	_check(not bool(r_no_inf["dispensed"]), "B-03: No infinite restocking after post-death collection")


func _test_b03_same_tick_tie_breaker_and_slot_reversal() -> void:
	var cfg: MultiplayerRulesConfig = MultiplayerRulesConfig.smb1_versus_default()
	var r_ab: MatchRoomState = MatchRoomState.new(cfg)
	r_ab.initialize_match([{"slot": 0, "join_order": 0}, {"slot": 1, "join_order": 1}], 300)
	r_ab.blocks.register_block("q_tie", MultiplayerRulesConfig.ItemKind.MUSHROOM, 2)
	var res_ab: Dictionary = r_ab.resolve_same_tick_block_bumps("q_tie", [1, 0], 100)
	_check(int(res_ab["winner_slot"]) == 0, "B-03: Same-tick bump picks lowest join_order (slot 0)")

	var r_ba: MatchRoomState = MatchRoomState.new(cfg)
	r_ba.initialize_match([{"slot": 0, "join_order": 1}, {"slot": 1, "join_order": 0}], 300)
	r_ba.blocks.register_block("q_tie", MultiplayerRulesConfig.ItemKind.MUSHROOM, 2)
	var res_ba: Dictionary = r_ba.resolve_same_tick_block_bumps("q_tie", [0, 1], 100)
	_check(int(res_ba["winner_slot"]) == 1, "B-03: Reversing join_order flips same-tick winner to slot 1")


func _test_b04_external_shell_force_and_despawn_recovery() -> void:
	var cfg: MultiplayerRulesConfig = MultiplayerRulesConfig.smb1_versus_default()
	for p_count: int in [2, 3, 4]:
		var room: MatchRoomState = MatchRoomState.new(cfg)
		var cfgs: Array[Dictionary] = []
		for i: int in p_count:
			cfgs.append({"slot": i, "join_order": i})
		room.initialize_match(cfgs, 300)
		room.blocks.register_block("q_shell", MultiplayerRulesConfig.ItemKind.MUSHROOM, p_count)
		var dispensed_count: int = 0
		for attempt: int in p_count + 2:
			var r: Dictionary = room.blocks.try_activate_block("q_shell", -1, 0, 10 + attempt, cfg, true)
			if bool(r["dispensed"]):
				dispensed_count += 1
				# Simulate spawned item falling into pit / despawning.
				room.blocks.record_pickup_despawned(int(r["pickup_id"]), "pit")
		_check(dispensed_count == p_count,
			"B-04: External shell hits in %dp room dispense exact cap (%d)" % [p_count, dispensed_count])


func _test_b02_b05_item_source_separation_and_lifecycles() -> void:
	var cfg: MultiplayerRulesConfig = MultiplayerRulesConfig.smb1_versus_default()
	var room: MatchRoomState = MatchRoomState.new(cfg)
	room.initialize_match([{"slot": 0, "join_order": 0}, {"slot": 1, "join_order": 1}], 300)

	# Star and Coin blocks do not share Mushroom multi-dispense quota.
	room.blocks.register_block("q_coin", MultiplayerRulesConfig.ItemKind.COIN, 2)
	room.blocks.register_block("q_star", MultiplayerRulesConfig.ItemKind.STAR, 2)
	var c1: Dictionary = room.blocks.try_activate_block("q_coin", 0, 0, 5, cfg)
	var c2: Dictionary = room.blocks.try_activate_block("q_coin", 1, 0, 6, cfg)
	_check(bool(c1["dispensed"]) and not bool(c2["dispensed"]), "B-02: Coin block dispenses once")
	var s1: Dictionary = room.blocks.try_activate_block("q_star", 0, 0, 7, cfg)
	var s2: Dictionary = room.blocks.try_activate_block("q_star", 1, 0, 8, cfg)
	_check(bool(s1["dispensed"]) and not bool(s2["dispensed"]), "B-02: Star block single-dispense separate from mushroom")

	# Loose mushroom vs P-Switch source lifecycle.
	var loose_policy: Dictionary = cfg.source_respawn_policy[MultiplayerRulesConfig.ItemSource.LOOSE]
	room.zones.register_zone_entity(
		"loose_mush_1",
		"SUB1",
		MultiplayerRulesConfig.ItemSource.LOOSE,
		MultiplayerRulesConfig.ItemKind.MUSHROOM,
		bool(loose_policy["respawns_on_zone_reenter"]),
		int(loose_policy["respawns_in_place_ticks"])
	)
	room.zones.register_zone_entity(
		"pswitch_1",
		"SUB1",
		MultiplayerRulesConfig.ItemSource.LOOSE,
		MultiplayerRulesConfig.ItemKind.PSWITCH,
		false,
		0
	)
	room.zones.set_player_zone(0, "SUB1")
	room.zones.set_entity_state("loose_mush_1", ZoneOccupancyState.EntityState.DESPAWNED)
	room.zones.set_entity_state("pswitch_1", ZoneOccupancyState.EntityState.CONSUMED)
	# Both players leave SUB1 -> A re-enters SUB1.
	room.zones.set_player_zone(0, "MAIN")
	var reenter: Dictionary = room.zones.set_player_zone(0, "SUB1")
	_check(bool(reenter["reentered_empty_zone"]), "B-05: SUB1 re-entry after empty detected")
	_check(room.zones.get_entity_state("loose_mush_1") == ZoneOccupancyState.EntityState.ALIVE,
		"B-05: Loose powerup respawns on zone re-entry")
	_check(room.zones.get_entity_state("pswitch_1") == ZoneOccupancyState.EntityState.CONSUMED,
		"B-05: Consumed P-Switch stays consumed until full match reset")
	room.execute_full_match_restart(true)
	_check(room.zones.get_entity_state("pswitch_1") == ZoneOccupancyState.EntityState.ALIVE,
		"B-05: Full match restart restores consumed P-Switch")


func _test_live_world_block_and_powerup_hooks() -> void:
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
	var p1: PlayerBase = PlayerRegistry.spawn_player(160.0, 320.0, 1, 1.0)
	var blk: BlockBase = GM.instance_create(96.0, 272.0, A.obj_block) as BlockBase
	blk.set("sprout", 1.0)
	_step_ticks(3)

	var prev_other: GMObject = GM.other
	GM.other = p0
	blk.bump_from_below()
	GM.other = prev_other
	_step_ticks(45)

	var mush: GMObject = GM.instance_find(A.obj_mushroom, 0)
	_check(mush != null and int(mush.get("net_pickup_id")) > 0,
		"Live ?-block sprouts tagged obj_mushroom with net_pickup_id")

	# While P1's mushroom #1 is still on the field, P1 cannot bump again, but P2 CAN bump for mushroom #2.
	prev_other = GM.other
	GM.other = p0
	blk.bump_from_below()
	GM.other = prev_other
	_step_ticks(2)
	_check(int(GM.instance_number(A.obj_mushroom)) == 1,
		"P1 cannot double-bump while P1's own mushroom is still on field")

	prev_other = GM.other
	GM.other = p1
	blk.bump_from_below()
	GM.other = prev_other
	_step_ticks(45)
	_check(int(GM.instance_number(A.obj_mushroom)) == 2,
		"P2 can bump and sprout mushroom #2 even while P1's mushroom is on field")

	if mush != null and not mush._destroyed:
		mush.x = p1.x
		mush.y = p1.y
		_step_ticks(3)
	_check(blk.sprite_index == A.spr_SMB_block, "Live ?-block remains bumpable after B steals first mushroom")

	# Destroying remaining mushrooms releases active pickup tracking cleanly.
	for rem_mush: GMObject in GM.with_list(A.obj_mushroom):
		rem_mush.instance_destroy()
	var blk_id: String = "blk_%d_%d" % [roundi(blk.xstart), roundi(blk.ystart)]
	_check(int(room.blocks.blocks[blk_id]["active_pickup_id"]) == 0,
		"Destroying dispensed mushroom releases active_pickup tracking")

	driver.unbind_world_hooks()
	PlayerRegistry.reset_multiplayer_state()
	G.session.reset_player_states()
	GM._reset_for_test()


func _step_ticks(count: int) -> void:
	for _i: int in count:
		GM.tick()


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: ", label)
