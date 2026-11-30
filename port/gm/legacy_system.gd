class_name LegacySystem
extends RefCounted


const OS_WINDOWS: int = 0
const OS_ANDROID: int = 4
const OS_TYPE: int = OS_WINDOWS
const OS_PERMISSION_DENIED: int = 0
const OS_PERMISSION_GRANTED: int = 1

const TM_SLEEP: int = 0
const TM_COUNTVSYNCS: int = 1

var _timing_method: int = TM_COUNTVSYNCS
var _sleep_margin: float = 10.0

var score: float = 0.0
var lives: float = -1.0
var health: float = 100.0

var current_year: float:
	get:
		return float(Time.get_datetime_dict_from_system()["year"])
var current_month: float:
	get:
		return float(Time.get_datetime_dict_from_system()["month"])
var current_day: float:
	get:
		return float(Time.get_datetime_dict_from_system()["day"])
var current_weekday: float:
	get:
		if weekday_override >= 0:
			return float(weekday_override)
		return float(Time.get_datetime_dict_from_system()["weekday"])
var current_hour: float:
	get:
		return float(Time.get_datetime_dict_from_system()["hour"])
var current_minute: float:
	get:
		return float(Time.get_datetime_dict_from_system()["minute"])
var current_second: float:
	get:
		return float(Time.get_datetime_dict_from_system()["second"])

var weekday_override: int = -1

func is_headless() -> bool:
	return DisplayServer.get_name() == "headless"


func gml_release_mode(_enable: Variant) -> void:
	pass


func math_set_epsilon(e: float) -> void:
	if not is_equal_approx(e, GMCompatibility.EPSILON):
		push_warning("GM.math_set_epsilon(%s): GM.eq uses a fixed epsilon of %s" % [e, GMCompatibility.EPSILON])


func url_open(url: String) -> void:
	if not is_headless():
		OS.shell_open(url)


func os_get_language() -> String:
	return OS.get_locale_language()


func array_length_1d(a: Variant) -> float:
	return float((a as Array).size()) if a is Array else 0.0


func array_length(a: Variant) -> float:
	return array_length_1d(a)


func aset(a: Array, i: float, v: Variant) -> void:
	var k: int = int(i)
	if k >= a.size():
		var old: int = a.size()
		a.resize(k + 1)
		for j: int in range(old, k):
			a[j] = 0.0
	a[k] = v


func veq(a: Variant, b: Variant) -> bool:
	var na: bool = a is int or a is float or a is bool
	var nb: bool = b is int or b is float or b is bool
	if na and nb:
		return absf(float(a) - float(b)) <= GMCompatibility.EPSILON
	if na != nb:
		return false
	if typeof(a) != typeof(b) and not (a is String or a is StringName) :
		return false
	return a == b


func window_set_size(w: float, h: float) -> void:
	if is_headless():
		return
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		return
	DisplayServer.window_set_size(Vector2i(int(w), int(h)))


## Prefer a larger native-pixel window while staying within the usable desktop.
## The original requested size remains the minimum on sufficiently large screens.
func window_set_game_size(w: float, h: float) -> void:
	if is_headless() or w <= 0.0 or h <= 0.0:
		return
	var screen: int = DisplayServer.window_get_current_screen()
	var usable: Vector2i = DisplayServer.screen_get_usable_rect(screen).size
	var scale: float = minf(2.0, minf(float(usable.x) * 0.95 / w, float(usable.y) * 0.95 / h))
	window_set_size(w * scale, h * scale)


func window_get_width() -> float:
	return float(DisplayServer.window_get_size().x)


func window_get_height() -> float:
	return float(DisplayServer.window_get_size().y)


func window_center() -> void:
	if is_headless() or DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		return
	var scr: int = DisplayServer.window_get_current_screen()
	var area: Rect2i = DisplayServer.screen_get_usable_rect(scr)
	var sz: Vector2i = DisplayServer.window_get_size()
	DisplayServer.window_set_position(area.position + (area.size - sz) / 2)


func display_reset(_aa: float, _vsync: Variant) -> void:
	pass


func display_get_width() -> float:
	return float(DisplayServer.screen_get_size().x)


func display_get_height() -> float:
	return float(DisplayServer.screen_get_size().y)


func display_set_timing_method(m: float) -> void:
	_timing_method = int(m)
	if is_headless():
		return
	var mode: DisplayServer.VSyncMode = (
		DisplayServer.VSYNC_ENABLED if _timing_method == TM_COUNTVSYNCS else DisplayServer.VSYNC_DISABLED
	)
	DisplayServer.window_set_vsync_mode(mode)


func display_get_timing_method() -> int:
	return _timing_method


func display_set_sleep_margin(v: float) -> void:
	_sleep_margin = v


func display_get_sleep_margin() -> float:
	return _sleep_margin
