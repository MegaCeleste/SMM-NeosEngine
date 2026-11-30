class_name PlayerDamage
extends RefCounted
## Fixed-tick temporary invincibility and its flashing alarms.


static func grant_protection(player: PlayerBase) -> void:
	if player.invincible != -1.0:
		player.invincible = 1.0
		player.alarm[1] = 1.0
		player.alarm[3] = 120.0


static func begin_flash(player: PlayerBase) -> void:
	if not GM.instance_exists(A.obj_mario_transform2):
		player.image_alpha = 0.0 if player.image_alpha == 1.0 else 1.0
	player.alarm[2] = 4.0


static func end_flash(player: PlayerBase) -> void:
	player.image_alpha = 1.0
	if player.invincible == 1.0:
		player.alarm[1] = 6.0


static func end_protection(player: PlayerBase) -> void:
	if not GM.instance_exists(A.obj_invincibility):
		player.invincible = 0.0
