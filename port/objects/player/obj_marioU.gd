extends "res://objects/player/obj_mario.gd"
## Keeps the NSMBU object identity used by legacy levels and collisions.


func _controller_profile() -> ControllerProfile:
	return ControllerProfile.NSMBU
