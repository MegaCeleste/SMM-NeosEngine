class_name HdCoursebotUploadModal
extends Control
## Modal dialog to clear-check and upload a local Schema v1 course to Course World.

signal clear_check_requested(filename: String)
signal upload_completed(filename: String, course_id: String)

const CLOSE_TEX: Texture2D = preload("res://ui/assets/common/btn_close.svg")
const CARD_CREAM: Color = Color("#fffdee")
const MAROON_TEXT: Color = Color("#5d1c1c")
const YELLOW_BTN: Color = Color("#ffcd00")
const YELLOW_HOVER: Color = Color("#ffe04d")
const YELLOW_SHADOW: Color = Color("#c89300")
const DIFF_KEYS: Array[String] = ["easy", "normal", "expert", "super_expert"]

var _card: Panel
var _title_lbl: Label
var _close_btn: HdSvgButton
var _name_label: Label
var _title_input: LineEdit
var _author_label: Label
var _author_input: LineEdit
var _desc_label: Label
var _desc_input: LineEdit
var _diff_label: Label
var _diff_option: OptionButton
var _tags_label: Label
var _tag1_option: OptionButton
var _tag2_option: OptionButton
var _clear_status_lbl: Label
var _clear_check_btn: Button
var _submit_btn: Button
var _status_lbl: Label

var _directory: String = ""
var _filename: String = ""
var _document: Dictionary = {}
var _uploading: bool = false


func _ready() -> void:
	name = "UploadModal"
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	refresh_localization()
	hide()


func open_for_course(directory: String, filename: String, document: Dictionary) -> void:
	_directory = directory
	_filename = filename
	_document = document.duplicate(true)
	_uploading = false

	var meta: Dictionary = _document.get("meta", {})
	_title_input.text = str(meta.get("title", LevelFiles.title_of(filename))).strip_edges()
	var author: String = str(meta.get("author", "")).strip_edges()
	if author.is_empty():
		author = _default_author()
	_author_input.text = author
	_desc_input.text = str(meta.get("description", "")).strip_edges()

	var diff_key: String = str(meta.get("difficulty", "normal")).strip_edges().to_lower()
	var diff_idx: int = maxi(0, DIFF_KEYS.find(diff_key))
	_diff_option.select(diff_idx)

	var tags: Array[int] = HdCoursebotStamps.tag_indices(meta)
	_tag1_option.select(tags[0] + 1 if tags[0] >= 0 else 0)
	_tag2_option.select(tags[1] + 1 if tags[1] >= 0 else 0)

	var existing_id: String = str(meta.get("course_world_id", "")).strip_edges()
	if existing_id.is_empty():
		_status_lbl.text = ""
		_status_lbl.hide()
	else:
		_status_lbl.text = existing_id
		_status_lbl.add_theme_color_override("font_color", Color("#4e566d"))
		_status_lbl.show()
	_refresh_clear_state()
	show()


func refresh_localization() -> void:
	var font: Font = HdUiFonts.for_locale()
	_title_lbl.text = Locale.tr_key(&"course_world.upload_modal_title")
	_name_label.text = Locale.tr_key(&"course_world.upload_title_label")
	_author_label.text = Locale.tr_key(&"course_world.upload_author_label")
	_desc_label.text = Locale.tr_key(&"course_world.upload_desc_label")
	_diff_label.text = Locale.tr_key(&"course_world.upload_difficulty_label")
	_tags_label.text = Locale.tr_key(&"course_world.upload_tags_label")
	_clear_check_btn.text = Locale.tr_key(&"course_world.clear_check_start")
	_submit_btn.text = Locale.tr_key(&"course_world.upload_submit")

	var diff_loc_keys: Array[StringName] = [
		&"course_world.endless_easy",
		&"course_world.endless_normal",
		&"course_world.endless_expert",
		&"course_world.endless_super_expert",
	]
	for idx: int in diff_loc_keys.size():
		_diff_option.set_item_text(idx, Locale.tr_key(diff_loc_keys[idx]))

	for opt: OptionButton in [_tag1_option, _tag2_option]:
		opt.set_item_text(0, "---")
		for tag_idx: int in HdCoursebotStamps.TAG_COUNT:
			opt.set_item_text(tag_idx + 1, HdCoursebotStamps.tag_label(tag_idx))

	for ctrl: Control in [
		_title_lbl, _name_label, _title_input, _author_label, _author_input,
		_desc_label, _desc_input, _diff_label, _diff_option, _tags_label,
		_tag1_option, _tag2_option, _clear_status_lbl, _clear_check_btn,
		_submit_btn, _status_lbl,
	]:
		ctrl.add_theme_font_override("font", font)
	if not _document.is_empty():
		_refresh_clear_state()


func relayout(canvas: Rect2, s: float) -> void:
	if not canvas.has_area():
		return
	var card_w: float = minf(660.0 * s, canvas.size.x - 48.0 * s)
	var card_h: float = minf(478.0 * s, canvas.size.y - 36.0 * s)
	_card.size = Vector2(card_w, card_h)
	_card.position = canvas.position + (canvas.size - _card.size) * 0.5

	var pad: float = 26.0 * s
	var inner_w: float = card_w - pad * 2.0
	var half_w: float = (inner_w - 14.0 * s) * 0.5
	var f_lbl: int = maxi(11, int(round(13.0 * s)))
	var f_inp: int = maxi(12, int(round(15.0 * s)))

	_title_lbl.position = Vector2(pad, 16.0 * s)
	_title_lbl.size = Vector2(inner_w - 48.0 * s, 34.0 * s)
	_title_lbl.add_theme_font_size_override("font_size", maxi(16, int(round(21.0 * s))))
	_close_btn.position = Vector2(card_w - 52.0 * s, 12.0 * s)
	_close_btn.size = Vector2(38.0, 38.0) * s

	var y: float = 60.0 * s
	_layout_pair(_name_label, _title_input, pad, y, half_w, s, f_lbl, f_inp)
	_layout_pair(_author_label, _author_input, pad + half_w + 14.0 * s, y, half_w, s, f_lbl, f_inp)
	y += 70.0 * s
	_layout_pair(_desc_label, _desc_input, pad, y, inner_w, s, f_lbl, f_inp)
	y += 70.0 * s
	_layout_pair(_diff_label, _diff_option, pad, y, half_w * 0.72, s, f_lbl, f_inp)

	var tag_x: float = pad + half_w * 0.72 + 14.0 * s
	var tags_total_w: float = card_w - pad - tag_x
	var tag_w: float = (tags_total_w - 10.0 * s) * 0.5
	_tags_label.position = Vector2(tag_x, y)
	_tags_label.size = Vector2(tags_total_w, 22.0 * s)
	_tags_label.add_theme_font_size_override("font_size", f_lbl)
	_tag1_option.position = Vector2(tag_x, y + 24.0 * s)
	_tag1_option.size = Vector2(tag_w, 38.0 * s)
	_tag1_option.add_theme_font_size_override("font_size", f_inp)
	_tag2_option.position = Vector2(tag_x + tag_w + 10.0 * s, y + 24.0 * s)
	_tag2_option.size = Vector2(tag_w, 38.0 * s)
	_tag2_option.add_theme_font_size_override("font_size", f_inp)

	y += 78.0 * s
	_clear_status_lbl.position = Vector2(pad, y)
	_clear_status_lbl.size = Vector2(inner_w, 38.0 * s)
	_clear_status_lbl.add_theme_font_size_override("font_size", f_inp)

	y += 48.0 * s
	_status_lbl.position = Vector2(pad, y)
	_status_lbl.size = Vector2(inner_w, 42.0 * s)
	_status_lbl.add_theme_font_size_override("font_size", maxi(11, int(round(14.0 * s))))

	var btn_y: float = card_h - 68.0 * s
	var btn_w: float = (inner_w - 14.0 * s) * 0.5
	_clear_check_btn.position = Vector2(pad, btn_y)
	_clear_check_btn.size = Vector2(btn_w, 46.0 * s)
	_clear_check_btn.add_theme_font_size_override("font_size", f_inp)
	_submit_btn.position = Vector2(pad + btn_w + 14.0 * s, btn_y)
	_submit_btn.size = Vector2(btn_w, 46.0 * s)
	_submit_btn.add_theme_font_size_override("font_size", f_inp)


func _layout_pair(
	lbl: Label, field: Control, x: float, y: float, w: float, s: float, f_lbl: int, f_inp: int
) -> void:
	lbl.position = Vector2(x, y)
	lbl.size = Vector2(w, 22.0 * s)
	lbl.add_theme_font_size_override("font_size", f_lbl)
	field.position = Vector2(x, y + 24.0 * s)
	field.size = Vector2(w, 38.0 * s)
	field.add_theme_font_size_override("font_size", f_inp)


func _build_ui() -> void:
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.03, 0.06, 0.12, 0.65)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)

	_card = Panel.new()
	var card_st: StyleBoxFlat = StyleBoxFlat.new()
	card_st.bg_color = CARD_CREAM
	card_st.border_color = YELLOW_BTN
	card_st.border_width_top = 8
	card_st.set_corner_radius_all(16)
	card_st.shadow_color = Color(0.0, 0.0, 0.0, 0.36)
	card_st.shadow_size = 14
	_card.add_theme_stylebox_override("panel", card_st)
	add_child(_card)

	_title_lbl = _make_label("UploadModalTitle")
	_close_btn = HdSvgButton.new()
	_close_btn.name = "UploadCloseButton"
	_close_btn.texture_normal = CLOSE_TEX
	_close_btn.pressed.connect(hide)
	_card.add_child(_close_btn)

	_name_label = _make_label("UploadTitleLabel")
	_title_input = _make_line_edit("UploadTitleInput", 64)
	_author_label = _make_label("UploadAuthorLabel")
	_author_input = _make_line_edit("UploadAuthorInput", 32)
	_desc_label = _make_label("UploadDescLabel")
	_desc_input = _make_line_edit("UploadDescInput", 256)

	_diff_label = _make_label("UploadDifficultyLabel")
	_diff_option = OptionButton.new()
	_diff_option.name = "UploadDifficultyOption"
	for _i: int in DIFF_KEYS.size():
		_diff_option.add_item("")
	_card.add_child(_diff_option)

	_tags_label = _make_label("UploadTagsLabel")
	_tag1_option = _make_tag_option("UploadTag1Option")
	_tag2_option = _make_tag_option("UploadTag2Option")

	_clear_status_lbl = Label.new()
	_clear_status_lbl.name = "UploadClearStatusLabel"
	_clear_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clear_status_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_card.add_child(_clear_status_lbl)

	_status_lbl = Label.new()
	_status_lbl.name = "UploadStatusLabel"
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_lbl.hide()
	_card.add_child(_status_lbl)

	_clear_check_btn = _make_white_button("UploadClearCheckButton")
	_clear_check_btn.pressed.connect(_on_clear_check_pressed)
	_card.add_child(_clear_check_btn)

	_submit_btn = _make_yellow_button("UploadSubmitButton")
	_submit_btn.pressed.connect(_on_submit_pressed)
	_card.add_child(_submit_btn)


func _refresh_clear_state() -> void:
	var cleared: bool = CourseClearCheck.is_cleared(_document)
	var bg: Color = Color("#138a72") if cleared else Color("#9e6210")
	var key: StringName = &"course_world.clear_check_done" if cleared else &"course_world.clear_check_needed"
	_clear_status_lbl.text = Locale.tr_key(key)
	_clear_status_lbl.add_theme_color_override("font_color", Color.WHITE)
	_clear_status_lbl.add_theme_stylebox_override("normal", HdUiFonts.capsule_style(bg, 10, 12.0, 6.0))
	_submit_btn.disabled = _uploading or not cleared


func _on_clear_check_pressed() -> void:
	if _filename.is_empty():
		return
	GM.audio_play_sound(A.snd_aceptar, 0.0, false)
	hide()
	clear_check_requested.emit(_filename)


func _on_submit_pressed() -> void:
	if _uploading or not CourseClearCheck.is_cleared(_document):
		return
	var title: String = _title_input.text.strip_edges()
	var author: String = _author_input.text.strip_edges()
	if author.is_empty():
		author = _default_author()
	var description: String = _desc_input.text.strip_edges()
	var diff_idx: int = clampi(_diff_option.selected, 0, DIFF_KEYS.size() - 1)
	var difficulty: String = DIFF_KEYS[diff_idx]
	var tags: Array[int] = [maxi(0, _tag1_option.selected - 1), maxi(0, _tag2_option.selected - 1)]
	var metadata: Dictionary = {
		"title": title if not title.is_empty() else LevelFiles.title_of(_filename),
		"author": author,
		"description": description,
		"difficulty": difficulty,
		"tags": tags,
	}

	_uploading = true
	_refresh_clear_state()
	_status_lbl.text = Locale.tr_key(&"course_world.uploading")
	_status_lbl.add_theme_color_override("font_color", MAROON_TEXT)
	_status_lbl.show()

	var res: CourseWorldService.ServiceResult = await CourseWorldService.active().upload_course_async(
		self, _document, metadata
	)
	if not is_inside_tree():
		return
	_uploading = false
	_refresh_clear_state()
	if res.ok and res.single_course != null:
		_persist_uploaded_meta(metadata, res.single_course.course_id)
		_status_lbl.text = res.message
		_status_lbl.add_theme_color_override("font_color", Color("#0b7a6b"))
		_status_lbl.show()
		upload_completed.emit(_filename, res.single_course.course_id)
	else:
		_status_lbl.text = res.message
		_status_lbl.add_theme_color_override("font_color", Color("#9e2424"))
		_status_lbl.show()


func _persist_uploaded_meta(metadata: Dictionary, course_id: String) -> void:
	var updated: Dictionary = _document.duplicate(true)
	var meta: Dictionary = (updated.get("meta", {}) as Dictionary).duplicate(true)
	meta["title"] = metadata["title"]
	meta["author"] = metadata["author"]
	meta["description"] = metadata["description"]
	meta["difficulty"] = metadata["difficulty"]
	meta["tags"] = metadata["tags"]
	meta["course_world_id"] = course_id
	updated["meta"] = meta
	var err: String = LevelCodecV1.write(_directory.path_join(_filename), updated)
	if err.is_empty():
		_document = updated
	else:
		push_warning("Could not update local uploaded metadata: %s" % err)


func _default_author() -> String:
	if not G.config.profile_author.strip_edges().is_empty():
		return G.config.profile_author.strip_edges()
	if not G.name_user.strip_edges().is_empty():
		return G.name_user.strip_edges()
	return "Maker"


func _make_label(node_name: String) -> Label:
	var lbl: Label = Label.new()
	lbl.name = node_name
	lbl.add_theme_color_override("font_color", MAROON_TEXT)
	_card.add_child(lbl)
	return lbl


func _make_line_edit(node_name: String, max_len: int) -> LineEdit:
	var edit: LineEdit = LineEdit.new()
	edit.name = node_name
	edit.max_length = max_len
	_card.add_child(edit)
	return edit


func _make_tag_option(node_name: String) -> OptionButton:
	var opt: OptionButton = OptionButton.new()
	opt.name = node_name
	for _i: int in HdCoursebotStamps.TAG_COUNT + 1:
		opt.add_item("")
	_card.add_child(opt)
	return opt


func _make_yellow_button(node_name: String) -> Button:
	var btn: Button = Button.new()
	btn.name = node_name
	btn.focus_mode = Control.FOCUS_NONE
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = YELLOW_BTN
	st.border_color = YELLOW_SHADOW
	st.border_width_bottom = 5
	st.set_corner_radius_all(12)
	var hov: StyleBoxFlat = st.duplicate() as StyleBoxFlat
	hov.bg_color = YELLOW_HOVER
	var prs: StyleBoxFlat = st.duplicate() as StyleBoxFlat
	prs.bg_color = YELLOW_SHADOW
	var dis: StyleBoxFlat = st.duplicate() as StyleBoxFlat
	dis.bg_color = Color("#dcd9ce")
	dis.border_color = Color("#bab5a4")
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_stylebox_override("disabled", dis)
	btn.add_theme_color_override("font_color", MAROON_TEXT)
	btn.add_theme_color_override("font_hover_color", MAROON_TEXT)
	btn.add_theme_color_override("font_pressed_color", MAROON_TEXT)
	btn.add_theme_color_override("font_disabled_color", Color("#7c776b"))
	return btn


func _make_white_button(node_name: String) -> Button:
	var btn: Button = Button.new()
	btn.name = node_name
	btn.focus_mode = Control.FOCUS_NONE
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color.WHITE
	st.border_color = Color("#cfc8b4")
	st.set_border_width_all(2)
	st.set_corner_radius_all(12)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", st)
	btn.add_theme_stylebox_override("pressed", st)
	btn.add_theme_color_override("font_color", MAROON_TEXT)
	btn.add_theme_color_override("font_hover_color", MAROON_TEXT)
	btn.add_theme_color_override("font_pressed_color", MAROON_TEXT)
	return btn
