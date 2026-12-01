class_name NativePausePanel
extends NativePanel

signal resume_requested
signal restart_requested
signal settings_requested
signal leave_requested

var can_restart: bool = true
var can_leave: bool = true
var leave_key: StringName = &"pause.return_menu"


func _ready() -> void:
	super._ready()
	localize_text(&"pause.title", heading("").set_text)
	var resume: Button = action(body, "", resume_requested.emit)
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
