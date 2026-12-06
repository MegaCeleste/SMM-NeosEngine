extends GMObject


# from objects/obj_next_before/Create_0.gml
func _create() -> void:
	image_speed = 0.0
	image_index = 0.0


# from objects/obj_next_before/Step_0.gml
func _step() -> void:
	if NativeUI.has_hd_room_overlay(A.rm_editor):
		return
	if GM.keyboard_check_pressed(G.izquierda) and image_index == 0.0:
		_user_0()
	if GM.keyboard_check_pressed(G.derecha) and image_index == 1.0:
		_user_0()


# from objects/obj_next_before/Other_10.gml
func _user_0() -> void:
	var level: LevelManager = GM.instance_find(A.obj_levelmanager, 0) as LevelManager
	var panel: GMObject = GM.instance_find(A.obj_panel_expand, 0)
	if level == null or level.editor != 1.0 or panel == null:
		return
	var page: int = int(panel.value)
	var direction: int = -1 if image_index == 0.0 else 1
	var next_page: int = page + direction
	if next_page < 1 or next_page > EditorPalettePages.total_pages():
		return
	var sound: int = A.snd_page_enemies2 if direction < 0 else A.snd_page_enemies
	if EditorPalettePages.header_for_page(page) != EditorPalettePages.header_for_page(next_page):
		sound = A.snd_palette_page2
	GM.audio_stop_sound(sound)
	GM.audio_play_sound(sound, 0.0, false)
	EditorPalettePages.show_page(next_page)


# from objects/obj_next_before/Draw_0.gml
func _gm_draw() -> void:
	if NativeUI.has_hd_room_overlay(A.rm_editor):
		return
	if GM.instance_exists(A.obj_panel_expand):
		if image_index == 0.0:
			if GM.instance_find(A.obj_panel_expand, 0).value != 1.0:
				GM.draw_sprite_ext(sprite_index, image_index, x, y, image_xscale, image_yscale, image_angle, image_blend, image_alpha)
		elif GM.instance_find(A.obj_panel_expand, 0).value < EditorPalettePages.total_pages():
			GM.draw_sprite_ext(sprite_index, image_index, x, y, image_xscale, image_yscale, image_angle, image_blend, image_alpha)


# from objects/obj_next_before/Mouse_4.gml
func _mouse_4() -> void:
	_user_0()
