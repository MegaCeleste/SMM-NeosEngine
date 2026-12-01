class_name GMInputObserver
extends Node
## Observes releases before GUI dispatch so consumed releases can clear stale held state.

var _router: InputRouter


func _init(router: InputRouter) -> void:
	_router = router


func _input(event: InputEvent) -> void:
	_router.observe_release(event)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_router.clear_held_input()
