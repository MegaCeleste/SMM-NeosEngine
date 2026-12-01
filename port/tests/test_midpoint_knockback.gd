extends "res://tests/test_main.gd"

func _ready() -> void:
	GM.auto_tick = false
	_setup()
	_cur = "midpoint_knockback"
	_test_midpoint_knockback()
	print("midpoint tests: %d checks, %d failed" % [_checks, _fails])
	await GM._quit_for_test(1 if _fails else 0)


func _test_midpoint_knockback() -> void:
	var attacker: GMObject = _mk(o_mario, 100.0, 100.0, "attacker")
	attacker.image_xscale = 8.0
	for object_id: int in [A.obj_koopa, A.obj_bulletbill, A.obj_cannon_red]:
		for side: float in [-1.0, 1.0]:
			var target: GMObject = GM.instance_create(100.0, 100.0, object_id)
			var target_midpoint: float = (target.bbox_left + target.bbox_right) * 0.5
			var attack_midpoint: float = (attacker.bbox_left + attacker.bbox_right) * 0.5
			attacker.x += target_midpoint + 4.0 * side - attack_midpoint
			ok(attacker.bbox_left < target.bbox_left, "The wide attacker's left edge precedes either impact")
			var previous: GMObject = GM.other
			GM.other = attacker
			target.event_user(0)
			GM.other = previous
			var defeated: GMObject = GM.instance_find(A.obj_enemy_dead, 0)
			ok(defeated != null, "Object %d produces a knockback actor" % object_id)
			if defeated != null:
				eq(defeated.hspeed, -side, "Object %d knocks away from the attacker's center" % object_id)
				GM.instance_destroy(defeated)
