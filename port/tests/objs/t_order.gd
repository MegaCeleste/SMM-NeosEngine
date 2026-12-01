extends "res://tests/objs/t_base.gd"

var alarm_other_is_self: bool = false
var nested_other_is_self: bool = false


func _create() -> void:
	rec("create")


func _step_begin() -> void:
	rec("begin")


func _alarm_0() -> void:
	alarm_other_is_self = GM.other == self
	rec("alarm0")


func _step() -> void:
	_user_0()
	rec("step x=%s xprev=%s" % [GM.string(x), GM.string(xprevious)])


func _user_0() -> void:
	nested_other_is_self = GM.other == self


func _step_end() -> void:
	rec("end x=%s" % GM.string(x))


func _animation_end() -> void:
	rec("animend")


func _path_end() -> void:
	rec("path end x=%s" % GM.string(x))


func _destroy() -> void:
	rec("destroy")
