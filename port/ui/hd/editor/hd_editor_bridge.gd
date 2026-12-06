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
