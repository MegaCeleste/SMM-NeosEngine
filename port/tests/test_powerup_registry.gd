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
