class_name HdNinePatch
extends NinePatchRect
## Panel chrome with native stretch margins and an opt-in pass-through mouse filter.


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = false
