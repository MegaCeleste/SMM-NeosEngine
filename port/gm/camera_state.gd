# gdlint:ignore=max-public-methods
class_name CameraState
extends RefCounted
## Stores logical view and camera state using the original floating-point precision.

const VIEW_W: float = 384.0
const VIEW_H: float = 216.0

var view_enabled: bool = false
var view_visible: Array[bool] = [false, false, false, false, false, false, false, false]
var view_camera: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7]
var room_width: float = VIEW_W
var room_height: float = VIEW_H
var _cam_x: Array[float] = []
var _cam_y: Array[float] = []
var _cam_w: Array[float] = []
var _cam_h: Array[float] = []
var _cam_angle: Array[float] = []
var _cam_target: Array = []
var _cam_bx: Array[float] = []
var _cam_by: Array[float] = []
var _cam_sx: Array[float] = []
var _cam_sy: Array[float] = []
var _view_xport: Array[float] = []
var _view_yport: Array[float] = []
var _view_wport: Array[float] = []
var _view_hport: Array[float] = []
var _view_surface_ids: Dictionary = {}


func _init() -> void:
	for i: int in 8:
		_cam_x.append(0.0)
		_cam_y.append(0.0)
		_cam_w.append(VIEW_W)
		_cam_h.append(VIEW_H)
		_cam_angle.append(0.0)
		_cam_target.append(GMCompatibility.noone)
		_cam_bx.append(0.0)
		_cam_by.append(0.0)
		_cam_sx.append(-1.0)
		_cam_sy.append(-1.0)
		_view_xport.append(0.0)
		_view_yport.append(0.0)
		_view_wport.append(VIEW_W)
		_view_hport.append(VIEW_H)


func view_get_camera(v: int) -> int:
	return view_camera[v]


func view_set_camera(v: int, cam: int) -> void:
	view_camera[v] = cam


func view_get_visible(v: int) -> bool:
	return view_visible[v]


func view_set_visible(v: int, vis: Variant) -> void:
	view_visible[v] = bool(vis)


func view_get_xport(v: int) -> float:
	return _view_xport[v]


func view_get_yport(v: int) -> float:
	return _view_yport[v]


func view_get_wport(v: int) -> float:
	return _view_wport[v]


func view_get_hport(v: int) -> float:
	return _view_hport[v]


func view_set_xport(v: int, val: float) -> void:
	_view_xport[v] = val


func view_set_yport(v: int, val: float) -> void:
	_view_yport[v] = val


func view_set_wport(v: int, val: float) -> void:
	_view_wport[v] = val


func view_set_hport(v: int, val: float) -> void:
	_view_hport[v] = val


func camera_get_view_x(cam: int) -> float:
	return _cam_x[cam]


func camera_get_view_y(cam: int) -> float:
	return _cam_y[cam]


func camera_get_view_width(cam: int) -> float:
	return _cam_w[cam]


func camera_get_view_height(cam: int) -> float:
	return _cam_h[cam]


func camera_get_view_angle(cam: int) -> float:
	return _cam_angle[cam]


func camera_get_view_target(cam: int) -> Variant:
	return _cam_target[cam]


func camera_get_view_border_x(cam: int) -> float:
	return _cam_bx[cam]


func camera_get_view_border_y(cam: int) -> float:
	return _cam_by[cam]


func camera_get_view_speed_x(cam: int) -> float:
	return _cam_sx[cam]


func camera_get_view_speed_y(cam: int) -> float:
	return _cam_sy[cam]


func camera_set_view_pos(cam: int, px: float, py: float) -> void:
	_cam_x[cam] = px
	_cam_y[cam] = py


func camera_set_view_size(cam: int, w: float, h: float) -> void:
	_cam_w[cam] = w
	_cam_h[cam] = h


func camera_set_view_angle(cam: int, a: float) -> void:
	_cam_angle[cam] = a


func camera_set_view_target(cam: int, target: Variant) -> void:
	_cam_target[cam] = target


func camera_set_view_border(cam: int, bx: float, by: float) -> void:
	_cam_bx[cam] = bx
	_cam_by[cam] = by


func camera_set_view_speed(cam: int, sx: float, sy: float) -> void:
	_cam_sx[cam] = sx
	_cam_sy[cam] = sy


func camera_follow_position(cam: int, tx: float, ty: float) -> Vector2:
	var w: float = _cam_w[cam]
	var h: float = _cam_h[cam]
	var vx: float = _cam_x[cam]
	var vy: float = _cam_y[cam]
	var nx: float = vx
	var ny: float = vy
	var bx: float = _cam_bx[cam]
	var by: float = _cam_by[cam]
	if 2.0 * bx >= w:
		nx = tx - w / 2.0
	elif tx - bx < vx:
		nx = tx - bx
	elif tx + bx > vx + w:
		nx = tx + bx - w
	if 2.0 * by >= h:
		ny = ty - h / 2.0
	elif ty - by < vy:
		ny = ty - by
	elif ty + by > vy + h:
		ny = ty + by - h
	nx = clampf(nx, 0.0, maxf(room_width - w, 0.0))
	ny = clampf(ny, 0.0, maxf(room_height - h, 0.0))
	var sx: float = _cam_sx[cam]
	var sy: float = _cam_sy[cam]
	if sx >= 0.0:
		nx = clampf(nx, vx - sx, vx + sx)
	if sy >= 0.0:
		ny = clampf(ny, vy - sy, vy + sy)
	return Vector2(nx, ny)


func camera_follow(cam: int, tx: float, ty: float) -> void:
	# Keep the logical camera's original double-precision arithmetic; the
	# Vector2-returning helper above is used only for presentation.
	var w: float = _cam_w[cam]
	var h: float = _cam_h[cam]
	var vx: float = _cam_x[cam]
	var vy: float = _cam_y[cam]
	var nx: float = vx
	var ny: float = vy
	var bx: float = _cam_bx[cam]
	var by: float = _cam_by[cam]
	if 2.0 * bx >= w:
		nx = tx - w / 2.0
	elif tx - bx < vx:
		nx = tx - bx
	elif tx + bx > vx + w:
		nx = tx + bx - w
	if 2.0 * by >= h:
		ny = ty - h / 2.0
	elif ty - by < vy:
		ny = ty - by
	elif ty + by > vy + h:
		ny = ty + by - h
	nx = clampf(nx, 0.0, maxf(room_width - w, 0.0))
	ny = clampf(ny, 0.0, maxf(room_height - h, 0.0))
	var sx: float = _cam_sx[cam]
	var sy: float = _cam_sy[cam]
	if sx >= 0.0:
		nx = clampf(nx, vx - sx, vx + sx)
	if sy >= 0.0:
		ny = clampf(ny, vy - sy, vy + sy)
	_cam_x[cam] = nx
	_cam_y[cam] = ny


func view_set_surface_id(view: int, surface: int) -> void:
	_view_surface_ids[view] = surface


func view_get_surface_id(view: int) -> int:
	return int(_view_surface_ids.get(view, -1))
