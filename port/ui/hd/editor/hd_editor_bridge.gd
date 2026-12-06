class_name HdEditorBridge
extends RefCounted
## Deterministic bridge between HD editor controls and legacy rm_editor state objects.

const STYLE_KEYS: Array[String] = ["smb", "smb3", "smw", "nsmbu"]
const THEME_ORDER: Array[String] = [
	"ground", "underground", "castle", "underwater", "ghost", "airship", "forest",
	"sky", "desert", "snow", "fall", "beach", "mountain",
]


static func level_manager() -> GMObject:
	return GM.instance_find(A.obj_levelmanager, 0) if GM.instance_exists(A.obj_levelmanager) else null


static func editor_manager() -> GMObject:
	return GM.instance_find(A.obj_editormanager, 0) if GM.instance_exists(A.obj_editormanager) else null


static func playtest_toggle() -> GMObject:
	return GM.instance_find(A.obj_creator_jugar_editar, 0) if GM.instance_exists(A.obj_creator_jugar_editar) else null


static func eraser() -> GMObject:
	return GM.instance_find(A.obj_erase, 0) if GM.instance_exists(A.obj_erase) else null


static func sound_toggle() -> GMObject:
	return GM.instance_find(A.obj_card_block_sounds, 0) if GM.instance_exists(A.obj_card_block_sounds) else null


static func liquid_button() -> GMObject:
	return GM.instance_find(A.obj_card_bout, 0) if GM.instance_exists(A.obj_card_bout) else null


static func quick_cards() -> Array[GMObject]:
	var cards: Array[GMObject] = []
	for inst: GMObject in GM.with_list(A.obj_card_item):
		cards.append(inst)
	cards.sort_custom(func(a: GMObject, b: GMObject) -> bool:
		return int(a.value) < int(b.value)
	)
	return cards


static func is_editing() -> bool:
	var manager: GMObject = level_manager()
	return manager != null and manager.editor == 1.0


static func is_playtesting() -> bool:
	var manager: GMObject = level_manager()
	return manager != null and manager.editor == 0.0


static func is_sound_mode() -> bool:
	var manager: GMObject = level_manager()
	return manager != null and manager.editor_sonidos == 1.0


static func is_eraser_active() -> bool:
	var inst: GMObject = eraser()
	return inst != null and inst.active == 1.0


static func is_wheel_open() -> bool:
	return GM.instance_exists(A.obj_panel_expand)


static func is_liquid_drag_open() -> bool:
	return GM.instance_exists(A.obj_water_level_control)


static func is_zoom_active() -> bool:
	var manager: GMObject = editor_manager()
	return manager != null and manager.zoom != 0.0


static func current_style_key() -> String:
	var idx: int = clampi(int(G.apariencia), 0, STYLE_KEYS.size() - 1)
	return STYLE_KEYS[idx]


static func theme_asset_key(theme_id: String, night: bool) -> String:
	match theme_id:
		"ground":
			return "overworld"
		"ghost":
			return "mansion"
		"mountain":
			return "volcano" if night else "mountain"
		_:
			return theme_id


static func liquid_kind() -> String:
	match G.bg_level:
		"forest":
			return "poison" if G.modo_noche == 1.0 else "water"
		"beach":
			return "water"
		"castle":
			return "lava"
		"mountain":
			return "lava" if G.modo_noche == 1.0 else ""
		_:
			return ""


static func meteorites_available() -> bool:
	return G.bg_level == "mountain" and G.modo_noche == 1.0


static func clear_condition_water_available() -> bool:
	return G.bg_level == "forest" or G.bg_level == "beach"


static func current_time_limit() -> int:
	var manager: GMObject = level_manager()
	if manager == null:
		return 300
	return clampi(int(round(manager.leveltime)), 10, 500)


static func set_game_style(style_index: int) -> void:
	var target: int = clampi(style_index, 0, 3)
	GM.run_at_next_tick(func() -> void:
		if not is_editing():
			return
		if int(G.apariencia) == target:
			GM.audio_play_sound(A.snd_wrong, 0.0, false)
			return
		var card: GMObject = GM.instance_create(-10000.0, -10000.0, A.obj_card_logo)
		card.visible = false
		card.apariencia = float(target)
		card.image_index = float(target)
		card._mouse_4()
		card.instance_destroy()
		var mgr: GMObject = editor_manager()
		if mgr != null:
			mgr.alarm[0] = -1.0
			mgr.expand_open = 0.0
	)


static func set_theme(theme_id: String) -> void:
	GM.run_at_next_tick(func() -> void:
		if not is_editing():
			return
		var card: GMObject = GM.instance_create(-10000.0, -10000.0, A.obj_bg1)
		card.visible = false
		card.bg_s = theme_id
		card._mouse_4()
		card.instance_destroy()
		var mgr: GMObject = editor_manager()
		if mgr != null:
			mgr.alarm[0] = -1.0
			mgr.expand_open = 0.0
	)


static func toggle_day_night() -> void:
	GM.run_at_next_tick(func() -> void:
		if not is_editing():
			return
		var toggle: GMObject = GM.instance_create(-10000.0, -10000.0, A.obj_night_change)
		toggle.visible = false
		toggle._mouse_7()
		toggle.instance_destroy()
	)


static func adjust_time(delta: int) -> void:
	GM.run_at_next_tick(func() -> void:
		var manager: GMObject = level_manager()
		if manager == null or not is_editing():
			return
		var next_val: float = clampf(manager.leveltime + float(delta), 10.0, 500.0)
		if not is_equal_approx(next_val, manager.leveltime):
			manager.leveltime = next_val
			GM.audio_play_sound(A.snd_timeup if delta > 0 else A.snd_timedown, 0.0, false)
		else:
			GM.audio_play_sound(A.snd_wrong, 0.0, false)
	)


static func set_autoscroll(speed_index: int) -> void:
	var target: float = float(clampi(speed_index, 0, 3))
	GM.run_at_next_tick(func() -> void:
		if not is_editing():
			return
		if is_equal_approx(G.autoavance, target):
			GM.audio_play_sound(A.snd_wrong, 0.0, false)
			return
		G.autoavance = target
		GM.audio_play_sound(A.snd_aceptar, 0.0, false)
	)


static func open_liquid_drag() -> void:
	GM.run_at_next_tick(func() -> void:
		if not is_editing() or liquid_kind().is_empty():
			GM.audio_play_sound(A.snd_wrong, 0.0, false)
			return
		if is_eraser_active():
			eraser()._user_0()
		var bout: GMObject = liquid_button()
		if bout != null:
			bout._mouse_4()
	)


static func close_liquid_drag() -> void:
	GM.run_at_next_tick(func() -> void:
		if GM.instance_exists(A.obj_bt_close_water):
			GM.instance_find(A.obj_bt_close_water, 0)._mouse_4()
	)


static func toggle_meteorites() -> void:
	GM.run_at_next_tick(func() -> void:
		if not is_editing() or not meteorites_available():
			GM.audio_play_sound(A.snd_wrong, 0.0, false)
			return
		GM.audio_play_sound(A.snd_panel_open, 0.0, false)
		G.meteoritos = 0.0 if G.meteoritos == 1.0 else 1.0
	)


static func set_clear_condition(count_index: int) -> void:
	var target: int = clampi(count_index, 0, 3)
	if target == 2 and not clear_condition_water_available():
		target = 0
	GM.run_at_next_tick(func() -> void:
		if not is_editing():
			return
		G.condiciones = 1.0
		G.condiciones_type = 0.0
		G.condiciones_object = 0.0
		G.condiciones_count = float(target)
		GM.audio_play_sound(A.snd_aceptar, 0.0, false)
	)


static func clear_clear_condition() -> void:
	GM.run_at_next_tick(func() -> void:
		if not is_editing():
			return
		G.condiciones = 0.0
		G.condiciones_clear = 0.0
		G.condiciones_type = 0.0
		G.condiciones_count = 0.0
		GM.audio_play_sound(A.snd_panel_close, 0.0, false)
	)


static func toggle_mario_trail() -> void:
	GM.run_at_next_tick(func() -> void:
		if not is_editing():
			return
		if G.player_trail == 1.0:
			G.player_trail = 0.0
			GM.audio_play_sound(A.snd_colocar_objectos, 0.0, false)
		else:
			G.player_trail = 1.0
			GM.audio_play_sound(A.snd_add_trayectory, 0.0, false)
	)


static func toggle_course_music() -> void:
	GM.run_at_next_tick(func() -> void:
		if not is_editing():
			return
		if G.sounds_level == 1.0:
			G.sounds_level = 0.0
			GM.audio_play_sound(A.snd_colocar_objectos, 0.0, false)
		else:
			G.sounds_level = 1.0
			GM.audio_play_sound(A.snd_add_trayectory, 0.0, false)
	)


static func toggle_eraser() -> void:
	GM.run_at_next_tick(func() -> void:
		if not is_editing():
			return
		var inst: GMObject = eraser()
		if inst != null:
			inst._user_0()
	)


static func clear_course_rocket() -> void:
	GM.run_at_next_tick(func() -> void:
		if not is_editing() or not GM.instance_exists(A.obj_card_rocket):
			return
		GM.audio_play_sound(A.snd_rocket_go, 0.0, false)
		GM.instance_find(A.obj_card_rocket, 0)._alarm_0()
	)


static func save_course(title: String, description: String, tag1: int, tag2: int, first_save: bool, on_done: Callable) -> void:
	GM.run_at_next_tick(func() -> void:
		G.instance_deactivate = 0.0
		GM.instance_activate_object(A.obj_parent_save)
		GM.instance_activate_object(A.obj_parent_sound_o)
		GM.instance_activate_object(A.obj_ground)
		GM.instance_activate_object(A.obj_slopes)
		var err: String = ""
		var blocked_start: bool = GM.instance_exists(A.obj_arrow_lock) and GM.instance_find(A.obj_arrow_lock, 0).visible
		if not GM.instance_exists(A.obj_parent_resource):
			err = Locale.tr_key(&"editor.save_error_no_objects")
		elif blocked_start:
			err = Locale.tr_key(&"editor.save_error_blocked_start")
		elif first_save:
			var trimmed_title: String = title.strip_edges()
			var trimmed_desc: String = description.strip_edges()
			if trimmed_title.is_empty() or trimmed_desc.is_empty() or tag1 < 0:
				err = Locale.tr_key(&"editor.save_error_empty")
			else:
				G.editor.description = trimmed_desc
				G.editor.tag_one = float(tag1)
				G.editor.tag_two = float(tag2)
				err = EditorLevelFiles.save(trimmed_title, true)
				if err.is_empty():
					G.editor.loaded_tag_one = G.editor.tag_one
					G.editor.loaded_tag_two = G.editor.tag_two
		else:
			err = EditorLevelFiles.save(str(G.save_changes), false)
		G.instance_deactivate = 1.0
		if err.is_empty():
			GM.audio_play_sound(A.snd_aceptar, 0.0, false)
		else:
			GM.audio_play_sound(A.snd_wrong, 0.0, false)
		if on_done.is_valid():
			on_done.call(err)
	)


static func open_coursebot_load() -> void:
	GM.run_at_next_tick(func() -> void:
		HdNavigation.stop_menu_music()
		G.editor.opened_from_editor = 1.0
		GM.room_goto(A.rm_guardabot)
	)


static func select_quick_slot(slot_index: int) -> void:
	GM.run_at_next_tick(func() -> void:
		if not is_editing():
			return
		var cards: Array[GMObject] = quick_cards()
		if slot_index < 0 or slot_index >= cards.size():
			return
		if is_eraser_active():
			eraser()._user_0()
		cards[slot_index]._mouse_4()
	)


static func open_palette_wheel() -> void:
	GM.run_at_next_tick(func() -> void:
		if not is_editing() or is_sound_mode():
			GM.audio_play_sound(A.snd_wrong, 0.0, false)
			return
		if is_eraser_active():
			eraser()._user_0()
		if GM.instance_exists(A.obj_expand):
			GM.instance_find(A.obj_expand, 0)._mouse_4()
	)


static func set_sound_mode(enable_sounds: bool) -> void:
	GM.run_at_next_tick(func() -> void:
		if not is_editing():
			return
		var toggle: GMObject = sound_toggle()
		if toggle == null:
			return
		var target: float = 1.0 if enable_sounds else 0.0
		if toggle.modo_sonidos == target:
			return
		if is_eraser_active():
			eraser()._user_0()
		toggle._mouse_4()
	)


static func trigger_playtest_toggle() -> void:
	GM.run_at_next_tick(func() -> void:
		var toggle: GMObject = playtest_toggle()
		if toggle == null:
			return
		var mgr: GMObject = editor_manager()
		if mgr != null and (mgr.expand_open != 0.0 or mgr.zoom != 0.0):
			GM.audio_play_sound(A.snd_wrong, 0.0, false)
			return
		if G.play_lock != 0.0:
			GM.audio_play_sound(A.snd_wrong, 0.0, false)
			return
		toggle.event_user(2)
	)


static func wheel_panel() -> GMObject:
	return GM.instance_find(A.obj_panel_expand, 0) if GM.instance_exists(A.obj_panel_expand) else null


static func wheel_circle() -> GMObject:
	return GM.instance_find(A.obj_panel_circle, 0) if GM.instance_exists(A.obj_panel_circle) else null


static func wheel_cards() -> Array[GMObject]:
	var cards: Array[GMObject] = []
	for inst: GMObject in GM.with_list(A.obj_card_circle):
		cards.append(inst)
	cards.sort_custom(func(a: GMObject, b: GMObject) -> bool:
		return int(a.value) < int(b.value)
	)
	return cards


static func wheel_slot_count(circle: GMObject, cards: Array[GMObject]) -> int:
	if circle != null and int(circle.sprite_index) == A.spr_panel_circle_7:
		return 7
	for card: GMObject in cards:
		if int(card.value) >= 8:
			return 10
	if cards.size() > 8:
		return 10
	return 8


static func wheel_select_category(header_index: int) -> void:
	var target_header: int = clampi(header_index, 0, 3)
	GM.run_at_next_tick(func() -> void:
		if not is_editing() or not is_wheel_open():
			return
		var target_page: int = EditorPalettePages.header_start_page(target_header)
		EditorPalettePages.show_page(target_page)
		GM.audio_stop_sound(A.snd_palette_page2)
		GM.audio_play_sound(A.snd_palette_page2, 0.0, false)
	)


static func wheel_step_page(delta: int) -> void:
	GM.run_at_next_tick(func() -> void:
		var panel: GMObject = wheel_panel()
		if not is_editing() or panel == null:
			return
		var page: int = int(panel.value)
		var next_page: int = page + delta
		if next_page < 1 or next_page > EditorPalettePages.total_pages():
			return
		var sound: int = A.snd_page_enemies2 if delta < 0 else A.snd_page_enemies
		if EditorPalettePages.header_for_page(page) != EditorPalettePages.header_for_page(next_page):
			sound = A.snd_palette_page2
		GM.audio_stop_sound(sound)
		GM.audio_play_sound(sound, 0.0, false)
		EditorPalettePages.show_page(next_page)
	)


static func wheel_pick_slot(slot_value: int) -> void:
	GM.run_at_next_tick(func() -> void:
		if not is_editing() or not is_wheel_open():
			return
		for card: GMObject in wheel_cards():
			if int(card.value) == slot_value:
				card._mouse_4()
				return
	)


static func wheel_hover_slot(slot_value: int) -> void:
	GM.run_at_next_tick(func() -> void:
		if not is_editing() or not is_wheel_open():
			return
		for card: GMObject in wheel_cards():
			if int(card.value) == slot_value:
				if card.disabled == 0.0:
					card._user_0()
					var circle: GMObject = wheel_circle()
					if circle != null:
						circle.image_selected = card.image_index
						circle.custom_preview_sprite = card.custom_sprite
				return
	)


static func wheel_close() -> void:
	GM.run_at_next_tick(func() -> void:
		if not is_editing() or not is_wheel_open():
			return
		if GM.instance_exists(A.obj_button_close):
			GM.instance_find(A.obj_button_close, 0)._mouse_4()
			return
		GM.audio_play_sound(A.snd_close_palette2, 0.0, false)
		for inst: GMObject in GM.with_list(A.obj_cursor):
			if inst.cont_panel_right == 3.0:
				inst.cont_panel_right = 2.0
			if inst.cont_panel_left == 3.0:
				inst.cont_panel_left = 2.0
			if inst.cont_panel_top == 3.0:
				inst.cont_panel_top = 2.0
			inst.cont_panel_creator = 2.0
		for inst: GMObject in GM.with_list(A.obj_expand):
			inst.visible = true
		for inst: GMObject in GM.with_list(A.obj_panel_expand):
			inst.instance_destroy()
		for mgr: GMObject in GM.with_list(A.obj_editormanager):
			mgr.alarm[0] = 15.0
	)


static func card_display_name(card: GMObject) -> String:
	if card == null:
		return ""
	if not card.custom_entity_id.is_empty():
		var custom_def: EntityDef = EntityRegistry.by_id(card.custom_entity_id)
		if custom_def != null and not custom_def.display_name.is_empty():
			return custom_def.display_name
		return _prettify_object_name(String(card.custom_entity_id))
	var panel: GMObject = wheel_panel()
	if (
		card.disabled == 1.0
		and int(card.obj) == A.obj_ground
		and panel != null
		and int(card.image_index) != int(panel.img_ground)
	):
		return ""
	var obj_id: int = int(card.obj)
	if not GM.object_exists(obj_id):
		return ""
	var obj_name: String = GM.object_get_name(obj_id)
	var def: EntityDef = EntityRegistry.by_editor_object(StringName(obj_name))
	if def != null and not def.display_name.is_empty():
		return def.display_name
	return _prettify_object_name(obj_name)


static func _prettify_object_name(raw_name: String) -> String:
	var text: String = raw_name
	if text.contains(":"):
		text = text.get_slice(":", 1)
	if text.begins_with("obj_"):
		text = text.substr(4)
	if text.ends_with("_res"):
		text = text.substr(0, text.length() - 4)
	text = text.replace("_", " ").strip_edges()
	return text.capitalize() if not text.is_empty() else ""
