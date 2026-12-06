extends Node
## 第 9 批：真实 rm_editor 的新建、摆放、试玩切换、保存、重载。

var _checks: int = 0
var _fails: int = 0


func ok(value: bool, message: String) -> void:
	_checks += 1
	if not value:
		_fails += 1
		printerr("FAIL ", message)


func ticks(count: int) -> void:
	for i: int in count:
		GM.tick()


func first(obj: int) -> Variant:
	return GM.instance_find(obj, 0)


func live_including_inactive(obj: int) -> bool:
	return GM.instances.any(func(inst: GMObject) -> bool: return not inst._destroyed and inst.object_index == obj)


func click_at(px: float, py: float) -> void:
	GM.mouse_override = Vector2((px - GM.camera_get_view_x(0)) * GM.VIEW_W / GM.camera_get_view_width(0), (py - GM.camera_get_view_y(0)) * GM.VIEW_H / GM.camera_get_view_height(0))
	var button: InputEventMouseButton = InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.pressed = true
	GM._input(button)
	GM.tick()
	button.pressed = false
	GM._input(button)
	GM.tick()


func test_save() -> void:
	# Populate every source section, including dedicated pipe/cannon/platform/door records.
	GM.instance_create(304.0, 352.0, A.obj_tuberia_res)
	GM.instance_create(352.0, 352.0, A.obj_cannon_res)
	GM.instance_create(432.0, 320.0, A.obj_semisolid_platform1)
	GM.instance_create(528.0, 352.0, A.obj_door_res)
	GM.instance_create(192.0, 352.0, A.obj_decoracion_1)
	_place_terrain_and_conveyors()
	# Actual save dialog and Alarm 0 path; fixed names only inside test user data.
	var button = GM.instance_create(213.0, 62.0, A.obj_button_save_load)
	button._mouse_4()
	ok(GM.instance_exists(A.obj_window_alert), "save opens in-game text fields")
	var input = first(A.obj_input)
	var desc = first(A.obj_input_desc)
	input.new_texto = "batch9-editor"
	input.can_write = 0.0
	desc.new_texto = "Editor roundtrip"
	desc.can_write = 0.0
	G.desc = desc.new_texto
	G.etiqueta1 = 0.0
	G.etiqueta2 = 1.0
	GM.directory_create(G.directorio)
	GM.file_delete(G.directorio + "batch9-editor.smmne.json")
	first(A.obj_button_notification_aceptar)._mouse_4()
	ticks(20)
	ok(GM.file_exists(G.directorio + "batch9-editor.smmne.json"), "save dialog writes a v1 level")
	ok(not GM.instance_exists(A.obj_window_alert), "successful save closes dialog")
	var path: String = GM._fix_path(G.directorio + "batch9-editor.smmne.json")
	var plain: String = FileAccess.get_file_as_string(path)
	ok(plain.begins_with("{\n") and plain.ends_with("}\n"), "saved file is readable JSON")
	var result: LevelCodecV1.Result = LevelCodecV1.read(path)
	ok(result.succeeded(), "saved JSON is accepted by the codec")
	if result.succeeded():
		ok(result.document["meta"]["description"] == "Editor roundtrip", "description saved")
		var sections: Dictionary = LegacyLevelData.to_sections(result.document)
		var placed: Array = sections["NIVEL"]
		ok(placed.any(func(row: Dictionary) -> bool: return row["object"] == "obj_goomba_res"), "enemy saved")
		for section: String in ["SUELO", "DECORACION", "TUBERIAS", "CANNON", "PLATAFORMAS", "PUERTAS"]:
			ok(not sections[section].is_empty(), section + " has records")
	# Exercise the overwrite button and its resource reactivation path.
	first(A.obj_goomba_res).x += 16.0
	GM.instance_create(198.0, GM.camera_get_view_y(0), A.obj_panel_save_load)
	ticks(15)
	var changes: GMObject = first(A.obj_button_save_changes)
	changes._mouse_4()
	ticks(20)
	result = LevelCodecV1.read(path)
	ok(result.succeeded(), "overwritten level is valid")
	if result.succeeded():
		var sections: Dictionary = LegacyLevelData.to_sections(result.document)
		var moved: Array = sections["NIVEL"].filter(
			func(row: Dictionary) -> bool: return row["object"] == "obj_goomba_res" and row["x_pos"] == 272.0
		)
		ok(moved.size() == 1, "save changes updates placed object")
		ok(not sections["PLATAFORMAS"].is_empty(), "overwrite retains offscreen platforms")
		ok(not sections["PUERTAS"].is_empty(), "overwrite retains offscreen doors")
	G.last_level = "batch9-editor.smmne.json"
	GM.room_goto(A.rm_editor)
	GM.tick()
	ticks(100)
	ok(GM.instance_exists(A.obj_goomba_res), "editor automatically reloads saved object")
	if first(A.obj_goomba_res) != null:
		ok(first(A.obj_goomba_res).x == 272.0, "reloaded object has saved coordinate")
	ok(not GM.instance_exists(A.obj_load_level), "room-start loader completes")
	ok(GM.room == A.rm_editor and first(A.obj_levelmanager).editor == 1.0, "reload remains in editor")
	_check_terrain_and_conveyors()
	# Exercise dedicated resource conversion after reloading, including offscreen instances.
	var play = first(A.obj_creator_jugar_editar)
	play._user_2()
	ticks(90)
	for obj: int in [A.obj_tuberia, A.obj_cannon, A.obj_modelsizable, A.obj_door]:
		ok(live_including_inactive(obj), "saved resource becomes runtime " + GM.object_get_name(obj))
	play._user_2()
	ticks(100)
	ok(first(A.obj_levelmanager).editor == 1.0, "dedicated resources return to editor")
	ok(not live_including_inactive(A.obj_modelsizable) and live_including_inactive(A.obj_semisolid_platform1), "return removes runtime platform and retains editable platform")


func _place_terrain_and_conveyors() -> void:
	var slope: GMObject = GM.instance_create(160.0, 384.0, A.obj_slopes)
	slope.image_index = 44.0
	var ground_slope: GMObject = GM.instance_create(176.0, 384.0, A.obj_ground_slope)
	ground_slope.image_index = 45.0
	ground_slope.s_scalex = 1.0
	ground_slope.s_scaley = 1.0
	var conveyor: GMObject = GM.instance_create(48.0, 336.0, A.obj_cinta_res)
	conveyor.size_x = 5.0
	conveyor.direct_t = 3.0
	conveyor.color = 1.0
	var switched: GMObject = GM.instance_create(384.0, 368.0, A.obj_cinta_on_res)
	switched.size_x = 4.0
	switched.direct_t = 1.0


func _check_terrain_and_conveyors() -> void:
	var slope: GMObject = first(A.obj_slopes)
	var ground_slope: GMObject = first(A.obj_ground_slope)
	ok(slope != null and slope.image_index == 44.0, "slope reloads with its own subtype and frame")
	ok(ground_slope != null and ground_slope.image_index == 45.0, "ground slope reloads with its subtype and frame")
	var conveyor: GMObject = first(A.obj_cinta_res)
	var switched: GMObject = first(A.obj_cinta_on_res)
	ok(conveyor != null and conveyor.size_x == 5.0, "conveyor width survives editor reload")
	ok(conveyor != null and conveyor.color == 1.0 and conveyor.direct_t == 3.0, "conveyor speed and direction survive")
	ok(switched != null and switched.size_x == 4.0 and switched.direct_t == 1.0, "switch conveyor survives")


func _test_legacy_overwrite() -> void:
	var source: String = ProjectSettings.globalize_path("res://").path_join("../docs/samples/3.5.1level1.swe")
	var directory: String = GM._fix_path(G.directorio)
	var legacy: String = "convert.swe"
	var original: String = directory.path_join(legacy)
	ok(DirAccess.copy_absolute(source, original) == OK, "legacy course copied to the editor directory")
	var imported: LevelCodecV1.Result = LevelFiles.read(directory, legacy, G.drez)
	ok(imported.succeeded(), "legacy course is readable")
	if not imported.succeeded():
		return
	G.my1 = imported.document["meta"]["author"]
	G.last_level = legacy
	GM.room_goto(A.rm_editor)
	ticks(100)
	ok(G.save_changes == legacy, "editor opens the legacy course")
	var button: GMObject = GM.instance_create(0.0, 0.0, A.obj_button_save_changes)
	button.event_user(0)
	ok(G.last_level == "convert.smmne.json" and G.save_changes == G.last_level, "overwrite switches to JSON")
	ok(FileAccess.get_sha256(original) == FileAccess.get_sha256(source), "overwrite preserves the legacy file")
	var converted: LevelCodecV1.Result = LevelFiles.read(directory, G.last_level, G.drez)
	ok(converted.succeeded(), "converted course is readable")
	if converted.succeeded():
		ok(converted.document["legacy_worlds"] == imported.document["legacy_worlds"], "conversion keeps subworlds")


func test_play() -> void:
	var button = first(A.obj_creator_jugar_editar)
	var palette: Array = GM.with_list(A.obj_card_item)
	ok(not palette.is_empty(), "editor creates item cards")
	palette.append_array([first(A.obj_card_block_sounds), first(A.obj_expand), first(A.obj_expand_paneles_top)])
	ok(palette.all(func(control: GMObject) -> bool: return control.visible), "palette starts visible")
	# Start play while the manually collapsed palette is sliding back in.
	var cursor = first(A.obj_cursor)
	cursor.anim_top = 34.0
	cursor.cont_panel_top = 2.0
	click_at(button.x + 10.0, button.y + 15.0)
	for frame: int in 10:
		if first(A.obj_levelmanager).editor == 0.0:
			break
		GM.tick()
	ok(first(A.obj_levelmanager).editor == 0.0, "click enters playtest")
	ok(GM.presentation.sprite_shadows_enabled(), "playtest enables gameplay sprite shadows")
	ok(palette.all(func(control: GMObject) -> bool: return not control.visible), "playtest hides the palette immediately")
	ticks(90)
	ok(first(A.obj_levelmanager).editor == 0.0, "play button enters gameplay")
	ok(GM.instance_exists(A.obj_mario), "play spawns Mario")
	ok(GM.instance_exists(A.obj_galoomba), "resource becomes runtime enemy")
	ok(cursor.anim_top == 34.0 and cursor.cont_panel_top == 3.0, "palette finishes closing during playtest")
	click_at(button.x + 10.0, button.y + 15.0)
	ticks(100)
	ok(first(A.obj_levelmanager).editor == 1.0, "play button returns to editor")
	ok(not GM.presentation.sprite_shadows_enabled(), "editor does not use gameplay sprite shadows")
	ok(GM.instance_exists(A.obj_mario_editor), "editor Mario restored")
	ok(GM.instance_exists(A.obj_goomba_res), "editable resource restored")
	ok(palette.all(func(control: GMObject) -> bool: return control.visible), "returning to edit restores the palette")
	ok(cursor.anim_top == 0.0 and cursor.cont_panel_top == 0.0, "the revealed palette settles at its exact endpoint")


func _test_playtest_spawn_platform() -> void:
	var marker: GMObject = first(A.obj_mario_editor)
	var start: Vector2 = Vector2(marker.x, marker.y)
	# Put the spawn beyond the starter terrain, in the empty part of the editor.
	marker.x = 192.0
	var toggle: EditorPlaytestToggle = first(A.obj_creator_jugar_editar) as EditorPlaytestToggle
	toggle._user_2()
	ticks(30)
	var platform: GMObject = first(A.obj_platform_help)
	var player: PlayerBase = first(A.obj_mario) as PlayerBase
	ok(platform != null and player != null, "an unsupported playtest spawn creates a safety platform")
	if platform != null and player != null:
		ok(platform.image_xscale == 3.0, "the spawn platform spans three tiles")
		ticks(30)
		ok(GM.instance_exists(A.obj_platform_help), "the spawn platform stays while Mario stands on it")
		player.x = platform.bbox_right + 16.0
		ticks(1)
		ok(not live_including_inactive(A.obj_platform_help), "the spawn platform disappears after Mario leaves")
	toggle.return_to_editor()
	ticks(100)
	marker = first(A.obj_mario_editor)
	if marker != null:
		marker.x = start.x
		marker.y = start.y


func test_compat() -> void:
	var old_style: float = G.apariencia
	G.apariencia = 1.0
	var resource = GM.instance_create(320.0, 352.0, A.obj_SMB2_mushroom_res)
	var same_reference: GMObject = resource
	var uid: int = resource._uid
	resource.wings = 1.0
	resource.key = 1.0
	resource.visible = false
	resource.mask_index = A.spr_square
	resource._step_end()
	ok(same_reference == resource and resource._uid == uid, "instance_change keeps reference and creation order")
	ok(resource.object_index == A.obj_mushroom_res, "instance_change switches object type")
	ok(resource.wings == 1.0 and resource.key == 1.0 and resource.x == 320.0, "instance_change preserves instance variables")
	ok(resource.visible == GM.classes[A.obj_mushroom_res].visible and resource.mask_index == GM.classes[A.obj_mushroom_res].mask, "instance_change copies new object mask and visibility")
	ok(GM.instance_find(A.obj_mushroom_res, 0) == resource and not GM.instance_exists(A.obj_SMB2_mushroom_res), "instance_change updates object pools")
	var phase_snapshot: Array[GMObject] = [resource]
	resource.instance_change(A.obj_load_image, false)
	GM.runtime._run_list(phase_snapshot, &"_step_end")
	ok(not resource.has_method(&"_step_end"), "phase snapshot skips an event removed by instance_change")
	GM.instance_destroy(resource)
	G.apariencia = old_style
	var path: int = GM.path_add()
	GM.path_add_point(path, 0.0, 0.0, 100.0)
	GM.path_add_point(path, 30.0, 40.0, 100.0)
	ok(GM.path_get_length(path) == 50.0 and GM.path_get_x(path, 0.5) == 15.0 and GM.path_get_y(path, 0.5) == 20.0, "dynamic rail path length and interpolation")


func _ready() -> void:
	GM.auto_tick = false
	GM._reset_for_test()
	GM.game_start(A.rm_logo)
	first(A.obj_persistent).alarm[4] = -1.0
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty():
		G.apariencia = float(clampi(int(args[0]), 0, 3))
	G.my1 = "editor-test"
	G.levelguardabot = ""
	GM.room_goto(A.rm_editor)
	GM.tick()
	ticks(100)
	ok(GM.room == A.rm_editor, "new level enters rm_editor")
	ok(GM.instance_exists(A.obj_editormanager), "editor manager exists")
	ok(first(A.obj_levelmanager) != null and first(A.obj_levelmanager).editor == 1.0, "editor mode active")
	ok(GM.instance_exists(A.obj_creation_preview), "resource preview exists")
	ok(not GM.instance_exists(A.obj_load_level), "new-level initialization completes")
	ok(first(A.obj_levelmanager).leveltime == 300.0, "new-level timer is 300")
	ok(GM.camera_get_view_y(0) == 216.0, "editor starts at room view y=216")
	ok(first(A.obj_mario_editor).y >= GM.camera_get_view_y(0) and first(A.obj_mario_editor).y < GM.camera_get_view_y(0) + GM.camera_get_view_height(0), "editor Mario starts inside the visible area")
	_test_playtest_spawn_platform()
	# Select a palette resource, then place through the global mouse event.
	G.select_resource = A.obj_goomba_res
	G.editor_activity = 1.0
	first(A.obj_editormanager).x = 192.0
	first(A.obj_editormanager).y = 324.0
	GM.camera_set_view_pos(0, 0.0, 216.0)
	# A floor beneath the test enemy keeps it alive during the play roundtrip.
	for px: int in range(128, 400, 16):
		GM.instance_create(float(px), 400.0, A.obj_ground)
	click_at(256.0, 384.0)
	ok(GM.instance_exists(A.obj_goomba_res), "mouse places resource")
	if GM.instance_exists(A.obj_goomba_res):
		test_play()
		test_save()
	test_compat()
	_test_legacy_overwrite()
	print("editor tests: %d checks, %d failed" % [_checks, _fails])
	GM._reset_for_test()
	await GM._quit_for_test(1 if _fails else 0)
