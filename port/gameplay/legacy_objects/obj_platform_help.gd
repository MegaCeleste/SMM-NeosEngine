extends "res://objects/blocks/obj_solid.gd"

const TILE_SIZE: float = 16.0
const PLATFORM_TILES: int = 3
const GROUNDED_STATE_MAX: float = 1.0


func _create() -> void:
	image_index = 1.0 if G.apariencia == Scr.NSMBU else 0.0
	image_speed = 0.0
	image_xscale = float(PLATFORM_TILES)


func _step_end() -> void:
	var player: PlayerBase = GM.instance_find(A.obj_mario, 0) as PlayerBase
	if player == null or player.state > GROUNDED_STATE_MAX or y < GM.camera_get_view_y(GM.view_get_camera(0)):
		instance_destroy()
		return
	# Include the player's feet just above the solid platform's top edge.
	if collision_rectangle(bbox_left, bbox_top - 5.0, bbox_right, bbox_top + 4.0, player, false, false) == null:
		instance_destroy()


func _gm_draw() -> void:
	for tile: int in PLATFORM_TILES:
		GM.draw_sprite(sprite_index, image_index, x + float(tile) * TILE_SIZE, y)
