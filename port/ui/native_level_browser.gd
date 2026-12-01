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


func _ready() -> void:
	super._ready()
	heading("Guardabot · Local levels")
	_files = ItemList.new()
	_files.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_files.item_selected.connect(_select)
	_files.item_activated.connect(_play_selected)
	body.add_child(_files)
	_details = RichTextLabel.new()
	_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_details.custom_minimum_size.y = 72
	body.add_child(_details)
	var actions: HBoxContainer = HBoxContainer.new()
	body.add_child(actions)
	_play = action(actions, "Play", func() -> void: _open(false))
	_edit = action(actions, "Edit", func() -> void: _open(true))
	_delete = action(actions, "Delete", _confirm_delete)
	action(actions, "Settings", settings_requested.emit)
	action(actions, "Back", dismissed.emit)
	_confirmation = ConfirmationDialog.new()
	_confirmation.title = "Delete level"
	_confirmation.confirmed.connect(_delete_level)
	add_child(_confirmation)
	refresh()


func refresh() -> void:
	_files.clear()
	_names = LevelFiles.list(_directory())
	for filename: String in _names:
		var format: String = ".swe · read-only" if _is_legacy(filename) else ".openwe.json"
		_files.add_item("%s [%s]" % [LevelFiles.title_of(filename), format])
	if _names.is_empty():
		_details.text = "No local levels"
		_selected_file = ""
		_update_actions(false)
	else:
		_files.select(0)
		_select(0)
	_files.grab_focus()


func _select(index: int) -> void:
	_selected_file = _names[index]
	var result: LevelCodecV1.Result = LevelFiles.read(_directory(), _selected_file, G.editor.drez)
	_update_actions(result.succeeded())
	if not result.succeeded():
		_details.text = result.error
		return
	var meta: Dictionary = result.document["meta"]
	var author: Variant = meta.get("author", "")
	var description: String = str(meta.get("description", ""))
	var title: String = str(meta.get("title", LevelFiles.title_of(_selected_file)))
	_details.text = "%s\nAuthor: %s\n%s" % [title, author if str(author) != "" else "Unknown", description]


func _update_actions(playable: bool) -> void:
	_play.disabled = not playable
	_edit.disabled = not playable
	_edit.text = "Import to editor" if _is_legacy(_selected_file) else "Edit"
	_delete.disabled = _selected_file.is_empty() or _is_legacy(_selected_file)


func _open(editing: bool) -> void:
	if not _play.disabled:
		open_level.emit(_selected_file, editing)


func _play_selected(index: int) -> void:
	_select(index)
	_open(false)


func _confirm_delete() -> void:
	_pending_delete = _selected_file
	_confirmation.dialog_text = "Delete “%s”?" % LevelFiles.title_of(_pending_delete)
	_confirmation.popup_centered()


func _delete_level() -> void:
	var filename: String = _pending_delete
	_pending_delete = ""
	if filename.is_empty() or _is_legacy(filename):
		return
	var failure: Error = LevelFiles.remove(_directory(), filename)
	refresh()
	if failure != OK:
		_details.text = "Could not delete the level. %s" % error_string(failure)


func _directory() -> String:
	return GM._fix_path(G.editor.levels_directory)


func _is_legacy(filename: String) -> bool:
	return filename.to_lower().ends_with(LegacySweImporter.EXTENSION)
