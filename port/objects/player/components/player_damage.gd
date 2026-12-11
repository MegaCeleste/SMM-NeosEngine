class_name PlayerDamage
extends RefCounted
## Fixed-tick temporary invincibility and its flashing alarms.


const Transform = preload("res://objects/player/obj_mario_transform2.gd")
const MUSHROOMS: Dictionary[float, int] = {
	Scr.SMB: A.spr_SMB_mushroom,
	Scr.SMB3: A.spr_SMB3_mushroom,
	Scr.SMW: A.spr_mushroom,
	Scr.NSMBU: A.spr_NSMBU_mushroom,
}


static func grant_protection(player: PlayerBase) -> void:
	if player.invincible != -1.0:
		player.invincible = 1.0
		player.alarm[1] = 1.0
		player.alarm[3] = 120.0


static func begin_flash(player: PlayerBase) -> void:
	var transforming: bool = false
	for inst: GMObject in GM.with_list(A.obj_mario_transform2):
		if int(inst.get("owner_slot")) == player.player_slot:
			transforming = true
			break
	if not transforming:
		player.image_alpha = 0.0 if player.image_alpha == 1.0 else 1.0
	player.alarm[2] = 4.0


static func end_flash(player: PlayerBase) -> void:
	player.image_alpha = 1.0
	if player.invincible == 1.0:
		player.alarm[1] = 6.0


static func end_protection(player: PlayerBase) -> void:
	if not player.has_star():
		player.invincible = 0.0

static func start_powerdown(player: PlayerBase, definition: PowerupDef) -> void:
	if definition.reset_music_on_damage:
		for level: LevelManager in GM.with_list(A.obj_levelmanager):
			level.mchange = 3.0
		G.ef_repeat = 1.0
	GM.audio_play_sound(Scr.scr_snd_powerdown(player), 0.0, false)
	var transform: Transform = GM.instance_create(0.0, 0.0, A.obj_mario_transform2) as Transform
	transform.bind_player(player)
	transform.c_powerup = 1.0
	transform.powerdown = 1.0
	transform.damage_target = definition.downgrade_code
	if definition.downgrade_code == Scr.cs_small:
		transform.small = 2.0
	elif definition.downgrade_sprite >= 0:
		transform.sprite_powerup = definition.downgrade_sprite
	else:
		transform.sprite_powerup = MUSHROOMS.get(G.apariencia)
