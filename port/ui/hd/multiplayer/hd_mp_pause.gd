class_name HdMpPause
extends NativePanel
## Non-freezing Layer-20 multiplayer pause modal: Resume, Restart Self, Vote Restart All, Settings, Leave.

signal resume_requested
signal restart_self_requested
signal vote_restart_toggled(cast: bool)
signal settings_requested
signal leave_match_requested

var _notice_lbl: Label
var _resume_btn: Button
var _restart_self_btn: Button
var _vote_btn: Button
var _vote_status_lbl: Label
var _settings_btn: Button
var _leave_btn: Button

var _yes_count: int = 0
var _required_count: int = 1
var _local_voted: bool = false


func header_icon() -> Texture2D:
	return HdMpStyle.TEX_NETWORK_PLAY


func preferred_panel_size(available: Vector2) -> Vector2:
	var s: float = clampf(minf(available.x / 1152.0, available.y / 648.0), 0.85, 2.0)
	return Vector2(minf(440.0 * s, available.x - 24.0), minf(430.0 * s, available.y - 24.0))


func _ready() -> void:
	super._ready()
	localize_text(&"mp.pause.title", heading("").set_text)
	_notice_lbl = Label.new()
	_notice_lbl.name = "LiveNoticeLabel"
	_notice_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notice_lbl.add_theme_color_override("font_color", Color("#b24300"))
	body.add_child(_notice_lbl)
	localize_text(&"mp.pause.live_notice", _notice_lbl.set_text)

	_resume_btn = action(body, "", resume_requested.emit, true)
	_resume_btn.name = "ResumeButton"
	localize_text(&"mp.pause.resume", _resume_btn.set_text)
	_resume_btn.grab_focus()

	_restart_self_btn = action(body, "", restart_self_requested.emit)
	_restart_self_btn.name = "RestartSelfButton"
	localize_text(&"mp.pause.restart_self", _restart_self_btn.set_text)

	_vote_btn = action(body, "", _on_vote_pressed)
	_vote_btn.name = "VoteRestartButton"

	_vote_status_lbl = Label.new()
	_vote_status_lbl.name = "VoteStatusLabel"
	_vote_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(_vote_status_lbl)

	_settings_btn = action(body, "", settings_requested.emit)
	_settings_btn.name = "SettingsButton"
	localize_text(&"mp.pause.settings", _settings_btn.set_text)

	_leave_btn = action(body, "", leave_match_requested.emit)
	_leave_btn.name = "LeaveMatchButton"
	localize_text(&"mp.pause.leave_match", _leave_btn.set_text)

	dismissed.connect(resume_requested.emit)
	_refresh_vote_labels()


func update_vote_state(yes_count: int, required_count: int, local_voted: bool) -> void:
	_yes_count = maxi(0, yes_count)
	_required_count = maxi(1, required_count)
	_local_voted = local_voted
	_refresh_vote_labels()


func _refresh_locale() -> void:
	super._refresh_locale()
	_refresh_vote_labels()


func _refresh_vote_labels() -> void:
	if _vote_btn == null:
		return
	var font: Font = HdUiFonts.for_locale()
	_notice_lbl.add_theme_font_override("font", font)
	_vote_status_lbl.add_theme_font_override("font", font)
	var btn_key: StringName = &"mp.pause.vote_withdraw" if _local_voted else &"mp.pause.vote_restart_tally"
	_vote_btn.text = Locale.tr_key(btn_key) % [_yes_count, _required_count]
	if _yes_count >= _required_count and _required_count > 0:
		_vote_status_lbl.text = Locale.tr_key(&"mp.pause.vote_triggered")
	else:
		_vote_status_lbl.text = Locale.tr_key(&"mp.pause.vote_status") % [_yes_count, _required_count]


func _on_vote_pressed() -> void:
	vote_restart_toggled.emit(not _local_voted)
