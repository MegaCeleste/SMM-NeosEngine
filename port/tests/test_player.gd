extends Node
## 第 4 批：玩家冒烟测试。四种画风 × 各 powerup 各跑一段固定的按键序列（走、跳、蹲、发射、旋转跳、上）。
## 运行：godot --headless --path port res://tests/test_player.tscn [-- 画风编号…] 2>&1 | tee log
## 这个测试主要靠日志判断：每一轮先打印一行 "== RUN style=… powerup=… =="，
## 之后到下一行 "== RUN" 之前出现的 "SCRIPT ERROR" 就属于这一轮（tools/triage_player_log.py 汇总）。
## 原版里并不是每个 powerup 在每种画风下都存在，不存在的组合报错不算移植错误，要对照原脚本分辨。

const POWERUPS: Array[float] = [0.0, 1.0, 2.0, 3.0, 24.0, -29.0, -30.0, -37.0, -38.0, -39.0, -43.0, -46.0, -50.0, -77.0, -78.0, -80.0, -82.0, -85.0]
## 额外场景：骑耀西、穿鞋（把对应 object 放到 Mario 脚下）
const RIDES: Array[String] = ["obj_yoshi2", "obj_yoshi_red", "obj_yoshi_blue", "obj_kuriboshoe", "obj_kuriboshoe2", "obj_kuribo_drybones"]

var _fails: int = 0
var _checks: int = 0


func ok(cond: bool, msg: String) -> void:
	_checks += 1
	if not cond:
		_fails += 1
		printerr("FAIL ", msg)


func _find(obj: int) -> GMObject:
	for inst: GMObject in GM.instances:
		if not inst._destroyed and inst._isa[obj] != 0:
			return inst
	return null


## Convert the sample to v1 so each style can be tested with the same level geometry.
func _make_level(style: int) -> String:
	var src: String = ProjectSettings.globalize_path("res://").path_join("../docs/samples/3.5.1level1.swe")
	var result: LevelCodecV1.Result = LegacySweImporter.read(src, G.drez)
	if not result.succeeded():
		push_error(result.error)
		return ""
	result.document["settings"]["game_style"] = LegacyLevelData.STYLES[style]
	var filename: String = "t4_style%d%s" % [style, LevelCodecV1.EXTENSION]
	GM.directory_create(G.directorio)
	var failure: String = LevelCodecV1.write(GM._fix_path(G.directorio + filename), result.document)
	if not failure.is_empty():
		push_error(failure)
		return ""
	return filename


func _start(style: int) -> GMObject:
	GM._reset_for_test()
	GM.random_set_seed(1)
	GM.game_start(A.rm_logo)
	G.levelguardabot = _make_level(style)
	G.nm_play = 0.0
	GM.room_goto(A.rm_guardabot_play)
	GM.tick()
	var p: GMObject = GM.instance_find(A.obj_persistent, 0)
	if p != null:
		p.alarm[4] = -1.0
	var m: GMObject = _find(A.obj_mario)
	if m == null:
		return null
	var n: int = 0
	while n < 400 and not m._active:
		GM.tick()
		n += 1
	for i: int in 20:
		GM.tick()
	return _find(A.obj_mario)


func _hold(vk: float, n: int) -> void:
	GM.keyboard_key_press(int(vk))
	for i: int in n:
		GM.tick()
	GM.keyboard_key_release(int(vk))


func _play() -> void:
	_hold(G.derecha, 40)
	_hold(G.saltar, 20)
	for i: int in 50:
		GM.tick()
	_hold(G.abajo, 20)
	_hold(G.lanzar_agarrar, 4)
	for i: int in 10:
		GM.tick()
	_hold(G.lanzar_agarrar, 4)
	GM.keyboard_key_press(int(G.izquierda))
	_hold(G.lanzar_agarrar, 40)
	GM.keyboard_key_release(int(G.izquierda))
	_hold(G.saltar_spin, 20)
	for i: int in 50:
		GM.tick()
	_hold(G.arriba, 10)
	GM.keyboard_key_press(int(G.derecha))
	_hold(G.saltar, 30)
	_hold(G.abajo, 30)
	GM.keyboard_key_release(int(G.derecha))
	for i: int in 40:
		GM.tick()


func _alive_msg() -> String:
	var m: GMObject = _find(A.obj_mario)
	if m == null:
		return "mario=none dead=%s" % (_find(A.obj_deadmario) != null)
	return "mario=%s pos=(%s,%s) state=%s spr=%s powerup=%s" % [GM.object_get_name(m.object_index), m.x, m.y, m.get("state"), GM.sprite_get_name(m.sprite_index) if m.sprite_index >= 0 else "-1", G.powerup]


func _ground_behavior(style: int) -> void:
	var player: PlayerBase = _start(style) as PlayerBase
	if player == null:
		ok(false, "style %d starts with an active player" % style)
		return
	G.powerup = Scr.cs_big
	GM.tick()
	var start_x: float = player.x
	GM.keyboard_key_press(int(G.derecha))
	for i: int in 4:
		GM.tick()
	var walking_speed: float = player.hspeed
	var walking_limit: float = player.hspeedmax
	ok(player.x > start_x and walking_speed > 0.0, "style %d walks right" % style)
	_hold(G.lanzar_agarrar, 4)
	GM.keyboard_key_release(int(G.derecha))
	ok(
		player.hspeed > walking_speed and player.hspeedmax > walking_limit,
		"style %d accelerates with a higher run limit" % style
	)

	player = _start(style) as PlayerBase
	if player == null:
		return
	G.powerup = Scr.cs_big
	_hold(G.abajo, 2)
	ok(player.isduck == 1.0, "style %d ducks while down is held" % style)
	GM.tick()
	ok(player.isduck == 0.0, "style %d stands after releasing down" % style)
	var grounded_y: float = player.y
	_hold(G.saltar, 3)
	ok(player.state == 2.0 and player.vspeed < 0.0 and player.y < grounded_y, "style %d jumps" % style)


func _water_and_vine_behavior(style: int) -> void:
	var player: PlayerBase = _start(style) as PlayerBase
	if player == null:
		return
	G.bg_level = "underwater"
	player.y -= 48.0
	GM.tick()
	ok(player.isswim == 1.0, "style %d enters water" % style)
	_hold(G.saltar, 2)
	ok(player.vspeed < 0.0, "style %d swims upward with jump" % style)

	player = _start(style) as PlayerBase
	if player == null:
		return
	for segment: int in 4:
		var vine: GMObject = GM.instance_create(player.x - 8.0, player.y + 8.0 - segment * 16.0, A.obj_vine_green)
		vine.image_index = 1.0
	var base_y: float = player.y
	_hold(G.arriba, 8)
	ok(player.state == 3.0 and player.y < base_y, "style %d moves upward on a vine" % style)
	_hold(G.saltar, 1)
	ok(player.state == 2.0 and player.vspeed < 0.0, "style %d jumps off a vine" % style)


func _hold_and_damage_behavior(style: int) -> void:
	var player: PlayerBase = _start(style) as PlayerBase
	if player == null:
		return
	G.powerup = Scr.cs_big
	GM.tick()
	player.direct = 1.0
	var item: HoldableBase = GM.instance_create(player.bbox_right + 3.0, player.y + 12.0, A.obj_pswitch) as HoldableBase
	_hold(G.lanzar_agarrar, 2)
	if style == int(Scr.SMB):
		ok(item.held == 0.0 and player.holding == 0.0, "SMB leaves ordinary carryable items on the ground")
	else:
		ok(item.held == 1.0 and player.holding == 2.0, "style %d picks up the switch" % style)
		GM.tick()
		ok(item.held == 0.0 and player.holding == 0.0 and item.hspeed > 0.0, "style %d throws forward" % style)

	player = _start(style) as PlayerBase
	if player == null:
		return
	G.powerup = Scr.cs_big
	GM.tick()
	player.take_contact_damage()
	ok(GM.instance_exists(A.obj_mario_transform2), "style %d starts the damage transformation" % style)
	for i: int in 80:
		if not GM.instance_exists(A.obj_mario_transform2):
			break
		GM.tick()
	ok(G.powerup == Scr.cs_small and player.invincible == 1.0, "style %d powers down with protection" % style)
	GM.tick()
	ok(player.image_alpha == 0.0, "style %d blinks after damage" % style)
	player.take_contact_damage()
	ok(not player._destroyed, "style %d ignores contact during temporary protection" % style)
	for i: int in 125:
		GM.tick()
	ok(player.invincible == 0.0 and player.image_alpha == 1.0, "style %d ends protection and blinking" % style)


func _ready() -> void:
	GM.auto_tick = false
	var styles: Array[int] = []
	var behavior_only: bool = false
	for a: String in OS.get_cmdline_user_args():
		if a == "behavior":
			behavior_only = true
		else:
			styles.append(int(a))
	if styles.is_empty():
		styles = [0, 1, 2, 3]
	for style: int in styles:
		_ground_behavior(style)
		_water_and_vine_behavior(style)
		_hold_and_damage_behavior(style)
		if behavior_only:
			continue
		for pw: float in POWERUPS:
			print("== RUN style=%d powerup=%s ==" % [style, pw])
			var m: GMObject = _start(style)
			ok(m != null, "style %d：载入后有 obj_mario" % style)
			if m == null:
				continue
			ok((m.object_index == A.obj_marioU) == (style == 3), "style %d：玩家 object 是 %s" % [style, GM.object_get_name(m.object_index)])
			G.powerup = pw
			# 原版并不是每个 powerup 在每种画风下都有：站立 sprite 查不到的组合跳过
			var idle: Variant = Scr.scr_NSMBU_ground_idle(m) if style == 3 else Scr.scr_marioidle(m)
			if idle == null:
				print("   skip: 该画风没有这个 powerup")
				continue
			_play()
			print("   end: ", _alive_msg())
			ok(GM.room == A.rm_guardabot_play, "style %d powerup %s：还在关卡里" % [style, pw])
		for ride: String in RIDES:
			# 原版：耀西只在 SMW 画风存在（obj_yoshi2/Create_0 开头自毁）；鞋只有 SMB、SMB3 的 sprite（scr_mario_shoe）
			if ride.begins_with("obj_yoshi") and style != 2:
				continue
			if ride.begins_with("obj_kuriboshoe") and style > 1:
				continue
			print("== RUN style=%d ride=%s ==" % [style, ride])
			var m2: GMObject = _start(style)
			if m2 == null:
				continue
			G.powerup = 1.0
			var r: GMObject = GM.instance_create(m2.x, m2.y - 8.0, GM.asset_get_index(ride))
			m2.y -= 40.0
			m2.vspeed = 1.0
			for i: int in 60:
				GM.tick()
			print("   mounted: yoshi=%s ride_alive=%s" % [G.yoshi, is_instance_valid(r) and not r._destroyed])
			ok(G.yoshi != 0.0, "style %d ride %s：骑上了（G.yoshi=%s）" % [style, ride, G.yoshi])
			_play()
			print("   end: ", _alive_msg())
			ok(GM.room == A.rm_guardabot_play, "style %d ride %s：还在关卡里" % [style, ride])
	print("player tests: %d checks, %d failed" % [_checks, _fails])
	await GM._quit_for_test(1 if _fails > 0 else 0)
