class_name ModernBlock
extends BlockBase
## Adapts bump and shatter events while keeping the solid block hierarchy.


func _create() -> void:
	super._create()
	_on_spawn()


func _step() -> void:
	super._step()
	if not _destroyed:
		_on_tick()


func _gm_draw() -> void:
	_on_draw()


func _destroy() -> void:
	_on_destroy()


func _user_0() -> void:
	var actor: GMObject = GM.other
	_on_bumped(vspeed > 0.0, actor if actor != self else null)


func _alarm_2() -> void:
	_on_shattered()
	super._alarm_2()


func _user_15() -> void:
	_on_shattered()
	super._user_15()


func _collision_obj_meteorites(other: GMObject) -> void:
	_on_shattered()
	super._collision_obj_meteorites(other)


func _collision_obj_meteorites_big(other: GMObject) -> void:
	_on_shattered()
	super._collision_obj_meteorites_big(other)


func _on_spawn() -> void:
	pass


func _on_tick() -> void:
	pass


func _on_draw() -> void:
	# Native sprites own their origin and frame timing.
	draw_self()


func _on_destroy() -> void:
	pass


## A null actor indicates a bump detected by the block itself.
func _on_bumped(_from_above: bool, _actor: GMObject) -> void:
	pass


## Runs before the classic shards, sound, and block removal.
func _on_shattered() -> void:
	pass
