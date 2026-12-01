# from scripts/draw_sprite_custom_origin/draw_sprite_custom_origin.gml
# 第 3 批移植，已核对。
extends RefCounted


# from scripts/draw_sprite_custom_origin/draw_sprite_custom_origin.gml
static func draw_sprite_custom_origin(me: GMObject, argument0 = null, argument1 = null, argument2 = null, argument3 = null, argument4 = null, argument5 = null, argument6 = null, argument7 = null, argument8 = null, argument9 = null, argument10 = null) -> void:
	# If not necessary to build the matrix, draw normally
	if argument8 == 0.0 and argument6 == 1.0 and argument7 == 1.0:
		GM.draw_sprite_ext(int(argument0), float(argument1), float(argument2), float(argument3), float(argument6), float(argument7), float(argument8), int(argument9), float(argument10))
	# Otherwise, draw from the given axis
	else:
		# Compose the pivot translation with scale and rotation using the caller's sprite origin.
		var xo: float = GM.sprite_get_xoffset(me.sprite_index)
		var yo: float = GM.sprite_get_yoffset(me.sprite_index)
		var pivot: Vector2 = Vector2(float(argument2) - xo + float(argument4), float(argument3) - yo + float(argument5))
		var rot: float = float(argument8) * float(argument6)
		var sxy: Vector2 = Vector2(float(argument6), float(argument7))
		var local: Vector2 = Vector2(xo - float(argument4), yo - float(argument5))
		var p: Vector2 = pivot + (local * sxy).rotated(-deg_to_rad(rot))
		GM.draw_sprite_ext(int(argument0), float(argument1), p.x, p.y, sxy.x, sxy.y, rot, int(argument9), float(argument10))
