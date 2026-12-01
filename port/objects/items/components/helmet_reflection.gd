class_name HelmetReflection
extends RefCounted
## Resolves simple helmet contacts and builds the visual ejection on damage.

const DefeatedActor = preload("res://objects/enemies/obj_enemy_dead.gd")

const CLASSIC_SPRITES: Array[int] = [
	A.spr_SMB_helmet_small, A.spr_SMB_helmet_big, A.spr_SMB3_helmet_small, A.spr_SMB3_helmet_big,
]


static func detach(helmet: WornHelmet) -> void:
	GM.audio_stop_sound(A.snd_helmet_remove)
	GM.audio_play_sound(A.snd_helmet_remove, 0.0, false)
	var debris: DefeatedActor = GM.instance_create(helmet.x, helmet.y, A.obj_enemy_dead) as DefeatedActor
	helmet.imdead = debris
	debris.girar = 1.0
	debris.sprite_index = helmet.sprite_index
	debris.image_index = helmet.image_index
	debris.direct = helmet.direct
	if G.apariencia != Scr.SMW and helmet.sprite_index in CLASSIC_SPRITES:
		debris.image_index = 1.0 if uses_dark_palette() else 0.0
	var player: PlayerBase = GM.instance_find(A.obj_mario, 0) as PlayerBase
	if player != null:
		_emit_sideways(debris, helmet, player)
	helmet.instance_destroy()


static func uses_dark_palette() -> bool:
	return G.bg_level in ["castle", "ghost", "underground"] or G.modo_noche == 1.0


static func _emit_sideways(debris: DefeatedActor, helmet: WornHelmet, player: PlayerBase) -> void:
	if player.hspeed != 0.0:
		debris.hspeed = signf(player.hspeed)
		return
	# The legacy comparison weights the left edge more than the right edge.
	var player_edge: float = player.bbox_left + player.bbox_right / 2.0
	var helmet_edge: float = helmet.bbox_left + helmet.bbox_right / 2.0
	if player_edge != helmet_edge:
		debris.hspeed = signf(helmet_edge - player_edge)
