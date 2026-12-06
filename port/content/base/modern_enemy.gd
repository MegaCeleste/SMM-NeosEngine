class_name ModernEnemy
extends EnemyBase
## Adapts the classic collision hierarchy to typed enemy hooks.

enum StompBehavior { NORMAL = 0, IGNORE_PLAYER = -1 }

var turns_at_ledges: bool = false
var stomp_behavior: StompBehavior = StompBehavior.NORMAL:
	set(value):
		stomp_behavior = value
		stomp = float(value)
var velocity: Vector2:
	get:
		return Vector2(hspeed, vspeed)
	set(value):
		hspeed = value.x
		vspeed = value.y
var facing: int:
	get:
		return -1 if float(direct) < 0.0 else 1
	set(value):
		direct = -1.0 if value < 0 else 1.0


func _create() -> void:
	# The legacy create event resets the entire enemy pool. Initialize only this actor.
	hardness = 0.0
	stomp = float(stomp_behavior)
	innave = 0.0
	dead_h = 0.0
	modo_lava = 0.0
	swimming = 0.0
	apilar = 0.0
	facing = -1
	wings = 0.0
	paracaidas = 0.0
	key = 0.0
	_on_spawn()


func _step() -> void:
	_on_tick()


## Advance classic enemy collisions and movement once, from the Step event.
func step_standard_physics() -> void:
	super._step()
	if not _destroyed and turns_at_ledges:
		turn_at_platform_edge()
		if not is_zero_approx(hspeed):
			facing = 1 if hspeed > 0.0 else -1


func _gm_draw() -> void:
	_on_draw()


func _destroy() -> void:
	_on_destroy()


func _user_1() -> void:
	var player: PlayerBase = GM.other as PlayerBase
	if player != null:
		_on_stomped(player)


func _user_0() -> void:
	var source: GMObject = GM.other
	_on_defeated(source if source != self else null)


func _on_spawn() -> void:
	pass


## Properties from the descriptor are available after spawn, including in this hook.
func _on_playtest_activate() -> void:
	pass


func _on_tick() -> void:
	step_standard_physics()


func _on_draw() -> void:
	super._gm_draw()


func _on_destroy() -> void:
	pass


func _on_stomped(player: PlayerBase) -> void:
	_on_defeated(player)


## A null source indicates self-context defeat, such as getting crushed.
func _on_defeated(source: GMObject) -> void:
	var previous: GMObject = GM.other
	GM.other = source if is_instance_valid(source) else self
	super._user_0()
	GM.other = previous
