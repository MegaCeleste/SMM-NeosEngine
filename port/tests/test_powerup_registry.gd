extends "res://tests/test_player.gd"

const CUSTOM_CODE: float = 500.0
const CUSTOM_ID: StringName = &"test_shell"
const Transform = preload("res://objects/player/obj_mario_transform2.gd")


func _ready() -> void:
	GM.auto_tick = false
	var codes: Array[float] = POWERUPS.duplicate()
	codes.append_array([Scr.cs_turnip, Scr.cs_boomerang])
	for code: float in codes:
		var definition: PowerupDef = PowerupRegistry.by_code(code)
		ok(definition != null and PowerupRegistry.by_id(definition.id) == definition, "Resolves code %s" % code)
	var custom: PowerupDef = PowerupDef.new(CUSTOM_ID, CUSTOM_CODE)
	custom.classic_mask = PowerupDef.Mask.SMALL
	custom.nsmbu_mask = PowerupDef.Mask.SMALL
	custom.can_hold = false
	custom.break_bricks = false
	custom.downgrade_code = Scr.cs_fire
	custom.attack_hook = _attack
	ok(PowerupRegistry.register(custom), "Registers a custom powerup")
	ok(not PowerupRegistry.register(PowerupDef.new(&"duplicate", CUSTOM_CODE)), "Rejects duplicate legacy code")
	for style: int in [int(Scr.SMW), int(Scr.NSMBU)]:
		_test_runtime(style)
		_test_transform_visuals(style)
	print("Powerup registry: %d checks, %d failed" % [_checks, _fails])
	await GM._quit_for_test(1 if _fails else 0)


func _test_runtime(style: int) -> void:
	var player: PlayerBase = _start(style) as PlayerBase
	if player == null:
		ok(false, "Style %d starts with a player" % style)
		return
	G.powerup = CUSTOM_CODE
	PlayerMovement.apply_mask(player, false, style == int(Scr.NSMBU))
	ok(player.mask_index == A.spr_smallmask, "Custom standing mask works in style %d" % style)
	ok(Scr.scr_canhold(player) == 0.0, "The holding query uses the custom capability")
	player.isduck = 0.0
	player.holding = 0.0
	player.disablecontrols = 0.0
	player.skidnow = 0.0
	player.walljump = 0.0
	player.stompstyle = 0.0
	player._alarm_10()
	ok(player.firing == 17.0, "The attack alarm dispatches the custom hook")
	player.invincible = 0.0
	player.modo_vuelo = 0.0
	player.helmet = 0.0
	player.take_contact_damage()
	var transform: Transform = GM.instance_find(A.obj_mario_transform2, 0) as Transform
	ok(transform != null and transform.damage_target == Scr.cs_fire, "Damage queues the configured downgrade")
	if transform == null:
		return
	ok(G.powerup == CUSTOM_CODE, "Damage retains the old form until the transformation alarm")
	transform._alarm_0()
	ok(G.powerup == Scr.cs_fire, "The transformation applies the registered downgrade")
	PlayerMovement.apply_mask(player, false, style == int(Scr.NSMBU))
	ok(player.mask_index == A.spr_bigmask, "The downgraded fire form uses its original standing mask")


func _attack(player: PlayerBase) -> bool:
	player.firing = 17.0
	return true


func _test_transform_visuals(style: int) -> void:
	var player: PlayerBase = _start(style) as PlayerBase
	if player == null:
		ok(false, "Style %d starts the transformation course" % style)
		return
	G.powerup = Scr.cs_small
	GM.tick()
	var growth_ticks: Array[int] = [6, 5, 5, 6, 6]
	var flash_ticks: Array[int] = [6, 7, 7, 7, 7]
	var ceiling: GMObject = GM.instance_create(player.x - 8.0, player.bbox_top - 16.0, A.obj_solid)
	_check_transform(player, A.obj_mushroom, Scr.cs_big, growth_ticks, true)
	ok(player.isduck == 1.0 and player.mask_index == A.spr_smallmask, "The low ceiling keeps Mario crouched")
	ceiling.instance_destroy()
	GM.tick()
	ok(player.isduck == 0.0 and player.mask_index == A.spr_bigmask, "Mario stands when the ceiling clears")
	_check_transform(player, A.obj_fireflower, Scr.cs_fire, flash_ticks)
	_check_transform(player, -1, Scr.cs_big, flash_ticks)
	_check_transform(player, -1, Scr.cs_small, flash_ticks)
	_check_transform(player, A.obj_fireflower, Scr.cs_fire, growth_ticks)


func _check_transform(
	player: PlayerBase, item: int, target: float, expected_ticks: Array[int], crouched: bool = false
) -> void:
	var source: PlayerBase.TransformVisual.Pose = player.capture_transform_pose()
	if item >= 0:
		var pickup: GMObject = GM.instance_create(player.x, player.y - 4.0, item)
		pickup.call(&"_collision_obj_mario", player)
	else:
		player.invincible = 0.0
		player.take_contact_damage()
	GM.tick()
	var visual: PlayerBase.TransformVisual = player.transform_visual
	ok(
		visual != null and G.powerup == target,
		"Item %d starts the target form %s on the first animation tick (current form %s)" % [item, target, G.powerup]
	)
	if visual == null:
		return
	ok(visual.source == source, "The flash retains the last drawn pose")
	ok(
		is_equal_approx(visual.target.foot_offset(), source.foot_offset()) and visual.target.scale.x == source.scale.x,
		"The target pose retains the foot anchor and facing"
	)
	if crouched:
		var duck_sprite: int = int(
			Scr.scr_NSMBU_crouch_idle(player) if G.apariencia == Scr.NSMBU else Scr.scr_marioduck(player)
		)
		ok(visual.target.sprite == duck_sprite, "Growth under a ceiling uses the target crouch sprite")
	var origin: Vector2 = Vector2(player.x, player.y)
	var phase_ticks: Array[int] = [0, 0, 0, 0, 0]
	for tick: int in expected_ticks.reduce(func(total: int, count: int) -> int: return total + count, 0):
		var phase: int = visual.phase_at(GM.tick_count)
		if player.transform_visual != visual or phase >= phase_ticks.size():
			break
		phase_ticks[phase] += 1
		if Vector2(player.x, player.y) != origin:
			ok(false, "The player must remain at the transformation origin")
			break
		GM.tick()
	ok(phase_ticks == expected_ticks, "Transformation phases last %s ticks" % [expected_ticks])
	ok(player.transform_visual == null and G.powerup == target, "The transformation resumes the target form")
