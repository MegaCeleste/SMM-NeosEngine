extends GMObject

var right: float = 0.0
var left: float = 0.0
var stagetwo: float = 0.0
var goal: float = 0.0  # PORT: 原版在 Create 里没赋值，由 scr_sidefade 在 instance_create 之后写入（room 编号）


# from objects/obj_sidefade/Create_0.gml
func _create() -> void:
	right = 0.0
	left = 0.0
	stagetwo = 0.0


# from objects/obj_sidefade/Draw_0.gml
func _gm_draw() -> void:
	const OVERSCAN: float = 50.0
	var camera: int = GM.view_get_camera(0)
	var view_x: float = GM.camera_get_view_x(camera)
	var view_y: float = GM.camera_get_view_y(camera)
	var view_bottom: float = view_y + GM.camera_get_view_height(camera)
	var travel: float = GM.camera_get_view_width(camera) + OVERSCAN
	GM.draw_set_color(GM.c_black)
	GM.draw_rectangle(view_x + left, view_y, view_x + right, view_bottom, false)
	right += 15.0
	left += (15.0 * stagetwo)
	if right > travel and stagetwo <= 0.5:
		stagetwo = 1.0
		GM.room_goto(int(goal))
	if left > travel:
		instance_destroy()
