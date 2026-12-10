extends RefCounted
## A fixed-tick pose override drawn by the player at its normal depth.

const GROWTH_HEIGHTS: Array[float] = [24.0, 20.0, 26.0, 20.0, 28.0]
const GROWTH_PHASE_ENDS: Array[int] = [6, 11, 16, 22, 28]
const FLASH_PHASE_ENDS: Array[int] = [6, 13, 20, 27, 34]


var source: Pose
var target: Pose = Pose.new()
var growth: bool
var start_tick: int


func is_finished(tick: int) -> bool:
	var ends: Array[int] = GROWTH_PHASE_ENDS if growth else FLASH_PHASE_ENDS
	return tick - start_tick >= ends.back()


func phase_at(tick: int) -> int:
	var ends: Array[int] = GROWTH_PHASE_ENDS if growth else FLASH_PHASE_ENDS
	var elapsed: int = tick - start_tick
	for phase: int in ends.size():
		if elapsed < ends[phase]:
			return phase
	return ends.size()


func draw_at(origin: Vector2, phase: int) -> void:
	var pose: Pose = target if growth or phase % 2 == 0 else source
	var scale: Vector2 = pose.scale
	var offset: Vector2 = pose.offset
	if growth:
		scale.y *= GROWTH_HEIGHTS[phase] / GROWTH_HEIGHTS.back()
		offset.y += pose.sprite_foot() * (pose.scale.y - scale.y)
	var position: Vector2 = origin + offset
	GM.draw_sprite_ext(pose.sprite, pose.frame, position.x, position.y, scale.x, scale.y, 0.0, GM.c_white, 1.0)


class Pose:
	var sprite: int = -1
	var frame: float = 0.0
	var offset: Vector2 = Vector2.ZERO
	var scale: Vector2 = Vector2.ONE

	func set_from_draw(id: int, subimage: float, draw_offset: Vector2, draw_scale: Vector2) -> void:
		sprite = id
		frame = subimage
		offset = draw_offset
		scale = draw_scale

	func foot_offset() -> float:
		return offset.y + sprite_foot() * scale.y

	func sprite_foot() -> float:
		return GM.sprite_get_bbox_bottom(sprite) + 1.0 - GM.sprite_get_yoffset(sprite)
