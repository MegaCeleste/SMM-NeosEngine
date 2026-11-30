extends RefCounted
## Resolves legacy view slots to camera geometry in room coordinates.


static func x(view_index: int) -> float:
	return GM.camera_get_view_x(GM.view_get_camera(view_index))


static func y(view_index: int) -> float:
	return GM.camera_get_view_y(GM.view_get_camera(view_index))


static func width(view_index: int) -> float:
	return GM.camera_get_view_width(GM.view_get_camera(view_index))


static func height(view_index: int) -> float:
	return GM.camera_get_view_height(GM.view_get_camera(view_index))


static func port_width(view_index: int) -> float:
	return GM.view_get_wport(view_index)


static func port_height(view_index: int) -> float:
	return GM.view_get_hport(view_index)


static func set_width(view_index: int, value: float) -> float:
	var camera: int = GM.view_get_camera(view_index)
	GM.camera_set_view_size(camera, value, GM.camera_get_view_height(camera))
	return width(view_index)


static func set_height(view_index: int, value: float) -> float:
	var camera: int = GM.view_get_camera(view_index)
	GM.camera_set_view_size(camera, GM.camera_get_view_width(camera), value)
	return height(view_index)
