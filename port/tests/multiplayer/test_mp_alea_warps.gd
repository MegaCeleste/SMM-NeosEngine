extends Node
## Alea M3 SMB1 warps, exit protection, zone vs broken tiles, and switch scope tests (v0.4, T-01..T-03, W-01).

const Driver = preload("res://net/rules/multiplayer_match_driver.gd")

var _failures: int = 0


func _ready() -> void:
	GM.auto_tick = false
	call_deferred("_run")


func _run() -> void:
	_test_v04_zone_occupancy_vs_broken_tiles()
	_test_t01_t03_exit_protection_and_hazard_masks()
	_test_t01_live_pipe_transit_invariant_to_powerup()
	_test_w01_live_switch_scope_zone_local_vs_global()
	print("M3 Alea warps tests: %d failed" % _failures)
	await GM._quit_for_test(1 if _failures > 0 else 0)


func _test_v04_zone_occupancy_vs_broken_tiles() -> void:
	var cfg: MultiplayerRulesConfig = MultiplayerRulesConfig.smb1_versus_default()
	var room: MatchRoomState = MatchRoomState.new(cfg)
	room.initialize_match([{"slot": 0, "join_order": 0}, {"slot": 1, "join_order": 1}], 300)
	room.zones.register_zone_entity(
		"sub1_bobomb", "SUB1", MultiplayerRulesConfig.ItemSource.LOOSE, MultiplayerRulesConfig.ItemKind.ENEMY, true
	)
	room.zones.set_player_zone(0, "SUB1")
	room.zones.set_player_zone(1, "SUB1")
	room.zones.record_broken_tile(Vector2i(40, 20), "brick")
	room.zones.set_entity_state("sub1_bobomb", ZoneOccupancyState.EntityState.DEFEATED)

	# A leaves SUB1 while B remains -> A returns: enemy stays defeated, brick stays broken.
	room.zones.set_player_zone(0, "MAIN")
	var ret1: Dictionary = room.zones.set_player_zone(0, "SUB1")
	_check(not bool(ret1["reentered_empty_zone"]), "v0.4: SUB1 was not emptied while B stayed")
	_check(room.zones.get_entity_state("sub1_bobomb") == ZoneOccupancyState.EntityState.DEFEATED,
		"v0.4: Defeated enemy does not respawn while B stays in zone")
	_check(room.zones.is_tile_broken(Vector2i(40, 20)), "v0.4: Broken brick stays broken")

	# Both A and B leave SUB1 -> A re-enters: enemy respawns, broken brick STAYS broken.
	room.zones.set_player_zone(0, "MAIN")
	room.zones.set_player_zone(1, "MAIN")
	var ret2: Dictionary = room.zones.set_player_zone(0, "SUB1")
	_check(bool(ret2["reentered_empty_zone"]), "v0.4: SUB1 emptied then re-entered")
	_check(room.zones.get_entity_state("sub1_bobomb") == ZoneOccupancyState.EntityState.ALIVE,
		"v0.4: Defeated enemy respawns after all players leave and re-enter")
	_check(room.zones.is_tile_broken(Vector2i(40, 20)),
		"v0.4: Broken terrain tile NEVER respawns on zone re-entry")

	# Unanimous Vote-to-Restart resets broken tiles too.
	room.cast_restart_vote(0)
	room.cast_restart_vote(1)
	_check(not room.zones.is_tile_broken(Vector2i(40, 20)),
		"v0.4: Broken terrain tile resets only on full-match Vote-to-Restart")


func _test_t01_t03_exit_protection_and_hazard_masks() -> void:
	var cfg: MultiplayerRulesConfig = MultiplayerRulesConfig.smb1_versus_default()
	var room: MatchRoomState = MatchRoomState.new(cfg)
	room.initialize_match([{"slot": 0, "join_order": 0}, {"slot": 1, "join_order": 1}], 300)
	var ps0: PlayerSessionState = room.get_player(0)

	# Exit protection is independent of damage blink and star.
	room.begin_player_warp(0, "pipe", false)
	_check(room.remaining_ticks == 18000, "T-03: Clock starts at 18000")
	for _i: int in 10:
		room.step_tick()
	_check(room.remaining_ticks == 17990, "T-03: World clock keeps ticking during player warp")

	# Blocked exit marks EXIT_REJECTED without counting as protection failure.
	var blocked_res: Dictionary = room.complete_player_warp(0, "SUB1", true)
	_check(str(blocked_res["status"]) == "EXIT_REJECTED", "Card B: Blocked exit records EXIT_REJECTED")
	_check(ps0.exit_protection_ticks == 0, "Card B: Rejected exit does not consume exit protection")

	# Successful exit grants exit_protection_ticks, blocking ENEMY_BODY & PROJECTILE but NOT unverified LAVA/SPIKE.
	room.complete_player_warp(0, "SUB1", false)
	_check(ps0.exit_protection_ticks == cfg.exit_protection_ticks, "T-01: Exit protection granted")
	_check(ps0.damage_blink_ticks == 0 and ps0.star_invincible_ticks == 0,
		"T-01: Exit protection is separate from damage_blink and star")
	_check(bool(ps0.evaluate_hazard(MultiplayerRulesConfig.HAZARD_ENEMY_BODY, cfg)["blocked"]),
		"Card B: Exit protection blocks enemy body")
	_check(bool(ps0.evaluate_hazard(MultiplayerRulesConfig.HAZARD_PROJECTILE, cfg)["blocked"]),
		"Card B: Exit protection blocks projectile")
	_check(not bool(ps0.evaluate_hazard(MultiplayerRulesConfig.HAZARD_LAVA, cfg)["blocked"]),
		"Card B: Exit protection does not blindly exempt lava")
	_check(not bool(ps0.evaluate_hazard(MultiplayerRulesConfig.HAZARD_SPIKE, cfg)["blocked"]),
		"Card B: Exit protection default-denies unverified spike immunity")

	# Respawn protection (~2s) is separate and blocks spikes too, while still fatal on lava/crush.
	ps0.exit_protection_ticks = 0
	ps0.grant_respawn_protection(cfg)
	_check(ps0.respawn_protection_ticks == cfg.respawn_protection_ticks, "T-01: Respawn protection is ~2.0s")
	_check(bool(ps0.evaluate_hazard(MultiplayerRulesConfig.HAZARD_SPIKE, cfg)["blocked"]),
		"Card B: Respawn protection blocks spike")
	_check(not bool(ps0.evaluate_hazard(MultiplayerRulesConfig.HAZARD_CRUSH, cfg)["blocked"]),
		"Card B: Respawn protection does not block crush")


func _test_t01_live_pipe_transit_invariant_to_powerup() -> void:
	var small_ticks: int = _measure_pipe_transit_ticks(Scr.cs_small)
	var big_ticks: int = _measure_pipe_transit_ticks(Scr.cs_big)
	_check(small_ticks > 0 and small_ticks == big_ticks,
		"T-01 (Nintendo 1.1.0): Pipe transit duration invariant to powerup (%d == %d)" % [small_ticks, big_ticks])


func _measure_pipe_transit_ticks(powerup_code: float) -> int:
	G.session.reset_player_states()
	PlayerRegistry.reset_multiplayer_state()
	PlayerRegistry.multi_player_mode = true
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

	var p0: PlayerBase = PlayerRegistry.spawn_player(96.0, 320.0, 0, 0.0)
	G.session.state_for_slot(0).powerup = powerup_code
	var p1: PlayerBase = PlayerRegistry.spawn_player(220.0, 320.0, 1, 1.0)
	var pipe: GMObject = GM.instance_create(80.0, 320.0, A.obj_tuberia)
	pipe.set("warp", 1.0)
	pipe.set("direct_t", 0.0)
	pipe.set("m_posx", 96.0)
	pipe.set("m_posy", 320.0)
	pipe.set("w_x_pos", 320.0)
	pipe.set("w_y_pos", 320.0)
	pipe.set("w_posx", 336.0)
	pipe.set("w_posy", 320.0)
	pipe.set("w_direct", 0.0)
	GM.tick()

	p0.x = 96.0
	p0.y = 324.0
	GM.submit_slot_input(0, 1 << PlayerInputFrame.Action.DOWN)
	var ticks: int = 0
	var p1_x_before: float = p1.x
	for t: int in 140:
		GM.submit_slot_input(1, 1 << PlayerInputFrame.Action.RIGHT)
		GM.tick()
		ticks = t + 1
		if t == 2:
			GM.submit_slot_input(0, 0)
		var exited: PlayerBase = PlayerRegistry.by_slot(0)
		if exited != null and exited.x >= 300.0:
			break
	_check(p1.x > p1_x_before + 10.0, "T-02: Other player moves freely while P0 warps")
	PlayerRegistry.reset_multiplayer_state()
	G.session.reset_player_states()
	GM._reset_for_test()
	return ticks


func _test_w01_live_switch_scope_zone_local_vs_global() -> void:
	for scope: int in [
		MultiplayerRulesConfig.SwitchScope.ZONE_LOCAL,
		MultiplayerRulesConfig.SwitchScope.GLOBAL_SHARED,
	]:
		G.session.reset_player_states()
		PlayerRegistry.reset_multiplayer_state()
		GM.room_goto(A.rm_template)
		GM.tick()
		GM.room_width = 1600.0
		GM.room_height = 432.0
		if not GM.instance_exists(A.obj_persistent):
			GM.instance_create(0.0, 0.0, A.obj_persistent)
		for s: GMObject in GM.with_list(A.obj_mariostart):
			s.instance_destroy()
		G.apariencia = Scr.SMB
		var lm: LevelManager = GM.instance_create(0.0, 0.0, A.obj_levelmanager) as LevelManager
		lm.editor = 0.0

		var cfg: MultiplayerRulesConfig = MultiplayerRulesConfig.smb1_versus_default()
		cfg.switch_scope = scope as MultiplayerRulesConfig.SwitchScope
		var room: MatchRoomState = MatchRoomState.new(cfg)
		room.initialize_match([{"slot": 0, "join_order": 0}, {"slot": 1, "join_order": 1}], 300)
		room.zones.register_zone_region("MAIN", Rect2(0.0, 0.0, 600.0, 432.0))
		room.zones.register_zone_region("SUB1", Rect2(600.0, 0.0, 1000.0, 432.0))
		var driver: Driver = Driver.new()
		driver.bind_world_hooks(room)

		var sw_main: GMObject = GM.instance_create(128.0, 272.0, A.obj_onoffblock)
		var plat_main: GMObject = GM.instance_create(160.0, 320.0, A.obj_onoffplatform)
		var plat_sub1: GMObject = GM.instance_create(800.0, 320.0, A.obj_onoffplatform)
		for gx: int in range(96, 224, 16):
			GM.instance_create(float(gx), 352.0, A.obj_ground2)
		for gx: int in range(736, 864, 16):
			GM.instance_create(float(gx), 352.0, A.obj_ground2)
		PlayerRegistry.spawn_player(160.0, 320.0, 0, 0.0)
		PlayerRegistry.spawn_player(800.0, 320.0, 1, 1.0)
		GM.tick()
		_check(not is_same(plat_main.get("mysolid"), A.obj_lighting), "W-01: MAIN ON/OFF platform starts solid")
		_check(not is_same(plat_sub1.get("mysolid"), A.obj_lighting), "W-01: SUB1 ON/OFF platform starts solid")

		sw_main.event_user(0)
		GM.tick()
		_check(is_same(plat_main.get("mysolid"), A.obj_lighting),
			"W-01 positive control: MAIN platform becomes non-solid after toggle")
		if scope == MultiplayerRulesConfig.SwitchScope.ZONE_LOCAL:
			_check(not is_same(plat_sub1.get("mysolid"), A.obj_lighting),
				"W-01 ZONE_LOCAL: SUB1 platform stays solid when MAIN toggles")
		else:
			_check(is_same(plat_sub1.get("mysolid"), A.obj_lighting),
				"W-01 GLOBAL_SHARED: SUB1 platform turns non-solid when MAIN toggles")

		driver.unbind_world_hooks()
		PlayerRegistry.reset_multiplayer_state()
		G.session.reset_player_states()
		GM._reset_for_test()


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: ", label)
