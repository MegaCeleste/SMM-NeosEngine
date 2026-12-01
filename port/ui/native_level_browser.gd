class_name NativeLevelBrowser
extends NativePanel
## Opens local levels through the shared v1 and legacy readers.

signal open_level(filename: String, editing: bool)
signal settings_requested

var _files: ItemList
var _details: RichTextLabel
var _play: Button
var _edit: Button
var _delete: Button
var _confirmation: ConfirmationDialog
var _names: Array[String] = []
var _selected_file: String = ""
var _pending_delete: String = ""
var _selection: LevelCodecV1.Result
var _delete_error: String = ""


func _ready() -> void:
	super._ready()
	localize_text(&"browser.title", heading("").set_text)
	_files = ItemList.new()
	_files.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_files.item_selected.connect(_select)
	_files.item_activated.connect(_play_selected)
	body.add_child(_files)
	_details = RichTextLabel.new()
	_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_details.custom_minimum_size.y = 72
	body.add_child(_details)
	var actions: HFlowContainer = HFlowContainer.new()
	body.add_child(actions)
	_play = action(actions, "", func() -> void: _open(false))
	localize_text(&"browser.play", _play.set_text)
	_edit = action(actions, "", func() -> void: _open(true))
	_delete = action(actions, "", _confirm_delete)
	localize_text(&"browser.delete", _delete.set_text)
	localize_text(&"settings.title", action(actions, "", settings_requested.emit).set_text)
	localize_text(&"common.back", action(actions, "", dismissed.emit).set_text)
	_confirmation = ConfirmationDialog.new()
	localize_text(&"browser.delete_title", _confirmation.set_title)
	localize_text(&"browser.delete", _confirmation.set_ok_button_text)
	localize_text(&"common.cancel", _confirmation.set_cancel_button_text)
	_confirmation.confirmed.connect(_delete_level)
	add_child(_confirmation)
	refresh()


func refresh() -> void:
	_files.clear()
	_names = LevelFiles.list(_directory())
	for filename: String in _names:
		_files.add_item(_file_label(filename))
	if _names.is_empty():
		_selected_file = ""
		_selection = null
		_delete_error = ""
		_update_actions(false)
		_update_details()
	else:
		_files.select(0)
		_select(0)
	_files.grab_focus()


func _select(index: int) -> void:
	_selected_file = _names[index]
	_selection = LevelFiles.read(_directory(), _selected_file, G.editor.drez)
	_delete_error = ""
	_update_actions(_selection.succeeded())
	_update_details()


func _update_details() -> void:
	if not _delete_error.is_empty():
		_details.text = Locale.tr_key(&"browser.delete_error") % _delete_error
		return
	if _selection == null:
		_details.text = Locale.tr_key(&"browser.empty")
		return
	if not _selection.succeeded():
		_details.text = Locale.tr_key(&"browser.read_error") % _selection.error
		return
	var meta: Dictionary = _selection.document["meta"]
	var author: String = str(meta.get("author", ""))
	if author.is_empty():
		author = Locale.tr_key(&"browser.unknown_author")
	var description: String = str(meta.get("description", ""))
	var title: String = str(meta.get("title", LevelFiles.title_of(_selected_file)))
	_details.text = "%s\n%s\n%s" % [title, Locale.tr_key(&"browser.author") % author, description]


func _file_label(filename: String) -> String:
	var format: String = LevelCodecV1.EXTENSION
	if _is_legacy(filename):
		format = ".swe · %s" % Locale.tr_key(&"browser.read_only")
	elif filename.to_lower().ends_with(LevelCodecV1.LEGACY_JSON_EXTENSION):
		format = LevelCodecV1.LEGACY_JSON_EXTENSION
	return "%s [%s]" % [LevelFiles.title_of(filename), format]


func _refresh_locale() -> void:
	super._refresh_locale()
	for index: int in _names.size():
		_files.set_item_text(index, _file_label(_names[index]))
	_update_actions(_selection != null and _selection.succeeded())
	_update_details()
	if not _pending_delete.is_empty():
		_update_delete_prompt()


func _update_actions(playable: bool) -> void:
	_play.disabled = not playable
	_edit.disabled = not playable
	_edit.text = Locale.tr_key(&"browser.import" if _is_legacy(_selected_file) else &"browser.edit")
	_delete.disabled = _selected_file.is_empty() or _is_legacy(_selected_file)


func _open(editing: bool) -> void:
	if not _play.disabled:
		open_level.emit(_selected_file, editing)


func _play_selected(index: int) -> void:
	_select(index)
	_open(false)


func _confirm_delete() -> void:
	_pending_delete = _selected_file
	_update_delete_prompt()
	_confirmation.popup_centered()


func _update_delete_prompt() -> void:
	_confirmation.dialog_text = Locale.tr_key(&"browser.delete_prompt") % LevelFiles.title_of(_pending_delete)


func _delete_level() -> void:
	var filename: String = _pending_delete
	_pending_delete = ""
	if filename.is_empty() or _is_legacy(filename):
		return
	var failure: Error = LevelFiles.remove(_directory(), filename)
	refresh()
	if failure != OK:
		_delete_error = error_string(failure)
		_update_details()


func _directory() -> String:
	return GM._fix_path(G.editor.levels_directory)


func _is_legacy(filename: String) -> bool:
	return filename.to_lower().ends_with(LegacySweImporter.EXTENSION)
