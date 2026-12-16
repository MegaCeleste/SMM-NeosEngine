class_name NativePausePanel
extends NativePanel

signal resume_requested
signal restart_requested
signal settings_requested
signal leave_requested

const PAUSE_ICON_TEX: Texture2D = preload("res://ui/assets/common/btn_menu.svg")

var can_restart: bool = true
var can_leave: bool = true
var leave_key: StringName = &"pause.return_menu"


func header_icon() -> Texture2D:
	return PAUSE_ICON_TEX


func preferred_panel_size(available: Vector2) -> Vector2:
	var s: float = clampf(minf(available.x / 1152.0, available.y / 648.0), 0.85, 2.2)
	return Vector2(minf(400.0 * s, available.x - 24.0), minf(336.0 * s, available.y - 24.0))


func _ready() -> void:
	super._ready()
	localize_text(&"pause.title", heading("").set_text)
	var resume: Button = action(body, "", resume_requested.emit, true)
	localize_text(&"pause.continue", resume.set_text)
	resume.grab_focus()
	var restart: Button = action(body, "", restart_requested.emit)
	localize_text(&"pause.restart", restart.set_text)
	restart.disabled = not can_restart
	localize_text(&"settings.title", action(body, "", settings_requested.emit).set_text)
	var leave: Button = action(body, "", leave_requested.emit)
	localize_text(leave_key, leave.set_text)
	leave.disabled = not can_leave
	dismissed.connect(resume_requested.emit)
