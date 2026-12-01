class_name NativePausePanel
extends NativePanel

signal resume_requested
signal restart_requested
signal settings_requested
signal leave_requested

var can_restart: bool = true
var can_leave: bool = true
var leave_label: String = "Return to main menu"


func _ready() -> void:
	super._ready()
	heading("Paused")
	action(body, "Continue", resume_requested.emit).grab_focus()
	action(body, "Restart", restart_requested.emit).disabled = not can_restart
	action(body, "Settings", settings_requested.emit)
	action(body, leave_label, leave_requested.emit).disabled = not can_leave
	dismissed.connect(resume_requested.emit)
