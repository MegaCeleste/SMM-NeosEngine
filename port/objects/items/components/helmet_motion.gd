class_name HelmetMotion
extends RefCounted
## Applies the helmet's bob and fall rotation relative to its current wearer.


static func advance(helmet: WornHelmet) -> void:
	var player: PlayerBase = GM.instance_find(A.obj_mario, 0) as PlayerBase
	if player != null:
		_bob(helmet, player.state == 1.0, player.hspeed)
		var falling: bool = (
			helmet.place_free(helmet.x, helmet.y + 1.0) and player.vspeed > 0.0
			and player.stompstyle == 0.0 and player.state != 3.0
		)
		_tilt(helmet, falling, player.state != 1.0)
		return
	if helmet.fallow == A.obj_lighting:
		return
	var wearer: GMObject = GM.instance_find(helmet.fallow, 0)
	if wearer != null:
		_bob(helmet, wearer.hspeed != 0.0, wearer.hspeed)
		_tilt(helmet, wearer.vspeed > 0.0, wearer.hspeed == 0.0)


static func _bob(helmet: WornHelmet, moving: bool, horizontal_speed: float) -> void:
	if not moving:
		helmet.up = 0.0
	elif helmet.rot == 1.0:
		var amount: float = absf(horizontal_speed) + 1.0
		if helmet.up == 0.0:
			if helmet.rotacion > -10.0:
				helmet.rotacion -= amount
			else:
				helmet.up = 1.0
		elif helmet.up == 1.0:
			if helmet.rotacion < 10.0:
				helmet.rotacion += amount
			else:
				helmet.up = 0.0


static func _tilt(helmet: WornHelmet, falling: bool, upright: bool) -> void:
	if falling:
		if helmet.direct == 1.0:
			helmet.rotacion = helmet.rotacion + 2.25 if helmet.rotacion < 35.0 else 35.0
		else:
			helmet.rotacion = helmet.rotacion - 2.25 if helmet.rotacion > -35.0 else -35.0
	elif upright:
		if helmet.rotacion < 0.0:
			helmet.rotacion += 2.25
		elif helmet.rotacion > 0.0:
			helmet.rotacion -= 2.25
