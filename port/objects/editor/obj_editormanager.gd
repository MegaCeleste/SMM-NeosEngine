class_name EditorManager
extends GMObject

const ViewGeometry = preload("res://gameplay/view_geometry.gd")

var can_move: float = 0.0
var velocidad: float = 0.0
var move_velocity: float = 0.0
var expand_open: float = 0.0
var anim_goma: float = 0.0
var card1: float = 0.0
var card2: float = 0.0
var card3: float = 0.0
var card4: float = 0.0
var card5: float = 0.0
var card6: float = 0.0
var card7: float = 0.0
var card8: float = 0.0
var card9: float = 0.0
var card10: float = 0.0
var card11: float = 0.0
var card12: float = 0.0
var card1_s: float = 0.0
var card2_s: float = 0.0
var card3_s: float = 0.0
var zoom: float = 0.0
var OW: float = 0.0
var OH: float = 0.0
var panel_circle: Variant = null
var door_symbol_1: float = 0.0
var door_symbol_2: float = 0.0
var door_symbol_3: float = 0.0
var door_symbol_4: float = 0.0
var door_p_symbol_1: float = 0.0
var door_p_symbol_2: float = 0.0
var door_p_symbol_3: float = 0.0
var door_p_symbol_4: float = 0.0
var door_l_symbol_1: float = 0.0
var door_l_symbol_2: float = 0.0
var door_l_symbol_3: float = 0.0
var door_l_symbol_4: float = 0.0


# from objects/obj_editormanager/Create_0.gml
func _create() -> void:
	GM.instance_create((GM.camera_get_view_x(GM.view_get_camera(0)) + 346.0), (GM.camera_get_view_x(GM.view_get_camera(0)) + 100.0), A.obj_expand_panels)
	GM.instance_create((GM.camera_get_view_x(GM.view_get_camera(0)) + 58.0), (GM.camera_get_view_x(GM.view_get_camera(0)) + 100.0), A.obj_expand_panels_left)
	GM.instance_create((GM.camera_get_view_x(GM.view_get_camera(0)) + 181.0), (GM.camera_get_view_x(GM.view_get_camera(0)) + 34.0), A.obj_expand_paneles_top)
	can_move = 0.0
	var _with_target2 = A.obj_levelmanager
	var _other1: GMObject = GM.other
	GM.other = self
	for inst in GM.with_list(_with_target2):
		inst.alarm[2] = -1.0
	GM.other = _other1
	GM.camera_set_view_target(GM.view_get_camera(0), self)
	G.modojuego = 0.0
	velocidad = 4.0
	move_velocity = 0.0
	expand_open = 0.0
	anim_goma = 0.0
	card1 = 0.0
	card2 = 0.0
	card3 = 0.0
	card4 = 0.0
	card5 = 0.0
	card6 = 0.0
	card7 = 0.0
	card8 = 0.0
	card9 = 0.0
	card10 = 0.0
	card11 = 0.0
	card12 = 0.0
	card1_s = 0.0
	card2_s = 0.0
	card3_s = 0.0
	GM.audio_stop_sound(A.snd_music_ground)
	G.timer = 0.0
	G.mariostart = 0.0
	G.carrieditem = -4.0
	G.carriedsprite = -4.0
	G.shallihold = 0.0
	G.pswitch = 0.0
	G.star = 0.0
	G.onoffblock = 0.0
	G.died = 0.0
	zoom = 0.0
	OW = GM.camera_get_view_width(GM.view_get_camera(0))
	OH = GM.camera_get_view_height(GM.view_get_camera(0))
	panel_circle = 0.0
	door_symbol_1 = 0.0
	door_symbol_2 = 0.0
	door_symbol_3 = 0.0
	door_symbol_4 = 0.0
	door_p_symbol_1 = 0.0
	door_p_symbol_2 = 0.0
	door_p_symbol_3 = 0.0
	door_p_symbol_4 = 0.0
	door_l_symbol_1 = 0.0
	door_l_symbol_2 = 0.0
	door_l_symbol_3 = 0.0
	door_l_symbol_4 = 0.0
	alarm[2] = 1.0


# from objects/obj_editormanager/Step_1.gml
func _step_begin() -> void:
	_sync_hd_legacy_hud()
	if G.instance_deactivate == 0.0:
		if GM.instance_find(A.obj_levelmanager, 0).editor == 0.0:
			GM.instance_activate_object(A.obj_levelmanager)
		GM.instance_activate_object(A.obj_player_trail)
		GM.instance_activate_object(A.obj_solidtop)
		GM.instance_activate_object(A.obj_deactivation)
		GM.instance_activate_object(A.obj_parent_save)
		GM.instance_activate_object(A.obj_parent_sound_o)
	EditorCamera.advance_zoom(self)


func _step_end() -> void:
	_sync_hd_legacy_hud()


func _sync_hd_legacy_hud() -> void:
	if not NativeUI.has_hd_room_overlay(A.rm_editor):
		return
	var legacy_hud_objects: Array[int] = [
		A.obj_panel_left, A.obj_expand_panels, A.obj_expand_panels_left, A.obj_expand_paneles_top,
		A.obj_logo_game, A.obj_card_bg, A.obj_card_autoavance, A.obj_panel_time,
		A.obj_card_condiciones, A.obj_card_bout, A.obj_button_meteoritos, A.obj_button_sdog,
		A.obj_button_trail, A.obj_card_item, A.obj_card_block_sounds, A.obj_expand,
		A.obj_menu_editor, A.obj_robot, A.obj_erase, A.obj_dog, A.obj_card_rocket,
		A.obj_creator_jugar_editar, A.obj_bt_close_water, A.obj_modo_sonidos_control,
	]
	for object_id: int in legacy_hud_objects:
		for inst: GMObject in GM.with_list(object_id):
			inst.x = -10000.0
			inst.y = -10000.0
			inst.visible = false


# from objects/obj_editormanager/Step_0.gml
func _step() -> void:
	if GM.instance_find(A.obj_levelmanager, 0).editor == 1.0 and GM.instance_exists(A.obj_mario_editor):
		GM.camera_set_view_target(GM.view_get_camera(0), self)
		if GM.instance_exists(A.obj_levelmanager):
			var _with_target8 = A.obj_levelmanager
			var _other7: GMObject = GM.other
			GM.other = self
			for inst in GM.with_list(_with_target8):
				inst.x = self.x
				inst.y = self.y
				inst.fallow_mario = 1.0
				inst.fallw = 1.0
			GM.other = _other7
		if GM.instance_find(A.obj_cursor, 0).move_view == 1.0:
			if GM.mouse_x > ((GM.camera_get_view_x(GM.view_get_camera(0)) + GM.camera_get_view_width(GM.view_get_camera(0))) - 80.0):
				hspeed = 4.0
			elif GM.mouse_x < (GM.camera_get_view_x(GM.view_get_camera(0)) + 80.0):
				hspeed = -4.0
			else:
				hspeed = 0.0
			if GM.mouse_y < (GM.camera_get_view_y(GM.view_get_camera(0)) + 48.0):
				vspeed = -4.0
			elif GM.mouse_y > ((GM.camera_get_view_y(GM.view_get_camera(0)) + GM.camera_get_view_height(GM.view_get_camera(0))) - 48.0):
				vspeed = 4.0
			else:
				vspeed = 0.0
		if (GM.instance_find(A.obj_editormanager, 0).expand_open == 0.0 or GM.instance_find(A.obj_levelmanager, 0).editor_water == 1.0) and GM.instance_exists(A.obj_mario_editor) and (not GM.instance_exists(A.obj_ventana_water)):
			if GM.keyboard_check(G.lanzar_agarrar):
				move_velocity = 8.0
			else:
				move_velocity = 0.0
			if GM.keyboard_check(G.arriba) and (not GM.keyboard_check(G.abajo)) and GM.instance_find(A.obj_mario_editor, 0).y < (GM.camera_get_view_y(GM.view_get_camera(0)) + 48.0):
				vspeed = (-4.0 - move_velocity)
			elif GM.keyboard_check(G.abajo) and (not GM.keyboard_check(G.arriba)) and GM.instance_find(A.obj_mario_editor, 0).y > ((GM.camera_get_view_y(GM.view_get_camera(0)) + GM.camera_get_view_height(GM.view_get_camera(0))) - 48.0):
				vspeed = (4.0 + move_velocity)
			else:
				vspeed = 0.0
				var _with_target10 = A.obj_mario_editor
				var _other9: GMObject = GM.other
				GM.other = self
				for inst in GM.with_list(_with_target10):
					inst.vspeed = 0.0
				GM.other = _other9
			if GM.keyboard_check(G.derecha) and (not GM.keyboard_check(G.izquierda)) and GM.instance_find(A.obj_mario_editor, 0).x > (GM.camera_get_view_x(GM.view_get_camera(0)) + 80.0):
				hspeed = (4.0 + move_velocity)
			elif GM.keyboard_check(G.izquierda) and (not GM.keyboard_check(G.derecha)) and GM.instance_find(A.obj_mario_editor, 0).x < ((GM.camera_get_view_x(GM.view_get_camera(0)) + GM.camera_get_view_width(GM.view_get_camera(0))) - 80.0):
				hspeed = (-4.0 - move_velocity)
			else:
				hspeed = 0.0
				var _with_target12 = A.obj_mario_editor
				var _other11: GMObject = GM.other
				GM.other = self
				for inst in GM.with_list(_with_target12):
					inst.hspeed = 0.0
				GM.other = _other11
	else:
		GM.camera_set_view_target(GM.view_get_camera(0), A.obj_levelmanager)
	if GM.keyboard_check_pressed(GM.vk_space) and GM.instance_find(A.obj_persistent, 0).modo_android == 0.0 and GM.instance_find(A.obj_levelmanager, 0).editor_water == 0.0 and GM.instance_find(A.obj_levelmanager, 0).editor == 1.0 and GM.instance_find(A.obj_editormanager, 0).expand_open == 0.0 and (not GM.instance_exists(A.obj_panelparent)) and (not GM.instance_exists(A.obj_ventana)) and GM.room_width >= 768.0 and (not place_meeting(GM.mouse_x, GM.mouse_y, A.obj_dog)) and (not place_meeting(GM.mouse_x, GM.mouse_y, A.obj_creator_jugar_editar)):
		if zoom == 0.0:
			G.play_lock = 1.0
			zoom = 1.0
			var _with_target14 = A.obj_cursor
			var _other13: GMObject = GM.other
			GM.other = self
			for inst in GM.with_list(_with_target14):
				inst.anim_right = 0.0
				inst.anim_left = 0.0
				inst.anim_top = 0.0
				inst.cont_panel_right = 0.0
				inst.cont_panel_left = 0.0
				inst.cont_panel_top = 0.0
				inst.event_user(3)
			GM.other = _other13
		elif zoom == 2.0:
			zoom = 3.0
			if GM.instance_exists(A.obj_zoomclose):
				var _with_target16 = A.obj_zoomclose
				var _other15: GMObject = GM.other
				GM.other = self
				for inst in GM.with_list(_with_target16):
					inst.instance_destroy()
				GM.other = _other15
	if GM.instance_exists(A.obj_erase):
		if GM.instance_find(A.obj_erase, 0).active == 1.0:
			anim_goma += 0.1
		else:
			anim_goma = 0.0


# from objects/obj_editormanager/Alarm_0.gml
func _alarm_0() -> void:
	if not GM.instance_exists(A.obj_panel_save_load):
		for _obj_write17 in GM.with_list(A.obj_editormanager):
			_obj_write17.expand_open = 0.0


# from objects/obj_editormanager/Alarm_1.gml
func _alarm_1() -> void:
	var rastro  # 局部变量提升（GML 的 var 是函数作用域）
	if GM.instance_find(A.obj_levelmanager, 0).editor == 0.0:
		if GM.instance_exists(A.obj_yoshi2) and GM.instance_exists(A.obj_mario):
			if GM.instance_number(A.obj_player_trail) > 30:
				var _with_target19 = GM.instance_furthest(GM.instance_find(A.obj_mario, 0).x, GM.instance_find(A.obj_mario, 0).y, A.obj_player_trail)
				var _other18: GMObject = GM.other
				GM.other = self
				for inst in GM.with_list(_with_target19):
					inst.instance_destroy()
				GM.other = _other18
			if (GM.instance_find(A.obj_yoshi2, 0).visible == true and (absf(GM.instance_find(A.obj_mario, 0).hspeed) > 0.5 or absf(GM.instance_find(A.obj_mario, 0).vspeed) > 0.25)) or (GM.instance_find(A.obj_yoshi2, 0).visible == true and GM.instance_exists(A.obj_clown) and GM.instance_find(A.obj_clown, 0).inmario == 1.0 and ((absf(GM.instance_find(A.obj_clown, 0).hspeed) > 0.5) or (absf(GM.instance_find(A.obj_clown, 0).vspeed) > 0.25))):
				var _with_target21 = GM.instance_create(GM.instance_find(A.obj_mario, 0).x, GM.instance_find(A.obj_mario, 0).y, A.obj_player_trail)
				var _other20: GMObject = GM.other
				GM.other = self
				for inst in GM.with_list(_with_target21):
					inst.sprite_index = GM.instance_find(A.obj_yoshi2, 0).sprite_index
					inst.image_index = GM.instance_find(A.obj_yoshi2, 0).image_index
					inst.image_xscale = GM.instance_find(A.obj_yoshi2, 0).direct
					inst.y_draw = (inst.y + 16.0)
					inst.image_speed = 0.0
					inst.sprite_m_yoshi = GM.instance_find(A.obj_yoshi2, 0).sprite_mario
					inst.index_m_yoshi = GM.instance_find(A.obj_yoshi2, 0).index_mario
					inst.x_m_yoshi = GM.instance_find(A.obj_yoshi2, 0).x_mario
					inst.y_m_yoshi = GM.instance_find(A.obj_yoshi2, 0).y_mario
					if GM.instance_exists(A.obj_cap_mario) and GM.instance_find(A.obj_cap_mario, 0).visible == true:
						inst.sprite_capa = GM.instance_find(A.obj_cap_mario, 0).sprite_index
						inst.index_capa = GM.instance_find(A.obj_cap_mario, 0).image_index
						inst.direct_capa = GM.instance_find(A.obj_cap_mario, 0).direct
						inst.depth_cap = 1.0
				GM.other = _other20
		elif GM.instance_exists(A.obj_kuriboshoe) and GM.instance_exists(A.obj_mario):
			if GM.instance_number(A.obj_player_trail) > 30:
				var _with_target23 = GM.instance_furthest(GM.instance_find(A.obj_mario, 0).x, GM.instance_find(A.obj_mario, 0).y, A.obj_player_trail)
				var _other22: GMObject = GM.other
				GM.other = self
				for inst in GM.with_list(_with_target23):
					inst.instance_destroy()
				GM.other = _other22
			if (GM.instance_find(A.obj_kuriboshoe, 0).visible == true and (absf(GM.instance_find(A.obj_mario, 0).hspeed) > 0.5 or absf(GM.instance_find(A.obj_mario, 0).vspeed) > 0.25)) or (GM.instance_find(A.obj_kuriboshoe, 0).visible == true and GM.instance_exists(A.obj_clown) and GM.instance_find(A.obj_clown, 0).inmario == 1.0 and ((absf(GM.instance_find(A.obj_clown, 0).hspeed) > 0.5) or (absf(GM.instance_find(A.obj_clown, 0).vspeed) > 0.25))):
				var _with_target25 = GM.instance_create(GM.instance_find(A.obj_mario, 0).x, GM.instance_find(A.obj_mario, 0).y, A.obj_player_trail)
				var _other24: GMObject = GM.other
				GM.other = self
				for inst in GM.with_list(_with_target25):
					inst.drybones = 1.0
					inst.sprite_index = GM.instance_find(A.obj_kuriboshoe, 0).sprite_index
					inst.image_index = GM.instance_find(A.obj_kuriboshoe, 0).image_index
					inst.image_xscale = GM.instance_find(A.obj_mario, 0).direct
					inst.y_draw = ((inst.y + 16.0) - GM.instance_find(A.obj_kuriboshoe, 0).offset)
					inst.image_speed = 0.0
					inst.sprite_m_yoshi = GM.instance_find(A.obj_kuriboshoe, 0).m_sprite
					inst.index_m_yoshi = GM.instance_find(A.obj_kuriboshoe, 0).m_subimagen
					inst.x_m_yoshi = GM.instance_find(A.obj_kuriboshoe, 0).x
					if G.powerup == Scr.cs_mega:
						inst.y_m_yoshi = ((GM.instance_find(A.obj_kuriboshoe, 0).y - 32.0) - GM.instance_find(A.obj_kuriboshoe, 0).offset)
					else:
						inst.y_m_yoshi = ((GM.instance_find(A.obj_kuriboshoe, 0).y - 16.0) - GM.instance_find(A.obj_kuriboshoe, 0).offset)
				GM.other = _other24
		elif GM.instance_exists(A.obj_kuribo_drybones) and GM.instance_exists(A.obj_mario):
			if GM.instance_number(A.obj_player_trail) > 30:
				var _with_target27 = GM.instance_furthest(GM.instance_find(A.obj_mario, 0).x, GM.instance_find(A.obj_mario, 0).y, A.obj_player_trail)
				var _other26: GMObject = GM.other
				GM.other = self
				for inst in GM.with_list(_with_target27):
					inst.instance_destroy()
				GM.other = _other26
			if (GM.instance_find(A.obj_kuribo_drybones, 0).visible == true and (absf(GM.instance_find(A.obj_mario, 0).hspeed) > 0.5 or absf(GM.instance_find(A.obj_mario, 0).vspeed) > 0.25)) or (GM.instance_find(A.obj_kuribo_drybones, 0).visible == true and GM.instance_exists(A.obj_clown) and GM.instance_find(A.obj_clown, 0).inmario == 1.0 and ((absf(GM.instance_find(A.obj_clown, 0).hspeed) > 0.5) or (absf(GM.instance_find(A.obj_clown, 0).vspeed) > 0.25))):
				var _with_target29 = GM.instance_create(GM.instance_find(A.obj_mario, 0).x, GM.instance_find(A.obj_mario, 0).y, A.obj_player_trail)
				var _other28: GMObject = GM.other
				GM.other = self
				for inst in GM.with_list(_with_target29):
					inst.drybones = 1.0
					inst.sprite_index = GM.instance_find(A.obj_kuribo_drybones, 0).sprite_index
					inst.image_index = GM.instance_find(A.obj_kuribo_drybones, 0).image_index
					inst.image_xscale = GM.instance_find(A.obj_mario, 0).direct
					inst.y_draw = ((inst.y + 16.0) - GM.instance_find(A.obj_kuribo_drybones, 0).offset)
					inst.image_speed = 0.0
					inst.sprite_m_yoshi = GM.instance_find(A.obj_kuribo_drybones, 0).m_sprite
					inst.index_m_yoshi = GM.instance_find(A.obj_kuribo_drybones, 0).m_subimagen
					inst.x_m_yoshi = GM.instance_find(A.obj_kuribo_drybones, 0).x
					if G.powerup == Scr.cs_mega:
						inst.y_m_yoshi = ((GM.instance_find(A.obj_kuribo_drybones, 0).y - 32.0) - GM.instance_find(A.obj_kuribo_drybones, 0).offset)
					else:
						inst.y_m_yoshi = ((GM.instance_find(A.obj_kuribo_drybones, 0).y - 16.0) - GM.instance_find(A.obj_kuribo_drybones, 0).offset)
					if GM.instance_exists(A.obj_cap_mario) and GM.instance_find(A.obj_cap_mario, 0).visible == true:
						inst.sprite_capa = GM.instance_find(A.obj_cap_mario, 0).sprite_index
						inst.index_capa = GM.instance_find(A.obj_cap_mario, 0).image_index
						inst.direct_capa = GM.instance_find(A.obj_cap_mario, 0).direct
				GM.other = _other28
		elif GM.instance_exists(A.obj_mario_pballon) and GM.instance_exists(A.obj_mario):
			if GM.instance_number(A.obj_player_trail) > 30:
				var _with_target31 = GM.instance_furthest(GM.instance_find(A.obj_mario_pballon, 0).x, GM.instance_find(A.obj_mario_pballon, 0).y, A.obj_player_trail)
				var _other30: GMObject = GM.other
				GM.other = self
				for inst in GM.with_list(_with_target31):
					inst.instance_destroy()
				GM.other = _other30
			if GM.instance_find(A.obj_mario_pballon, 0).visible == true and (absf(GM.instance_find(A.obj_mario_pballon, 0).hspeed) > 0.5 or absf(GM.instance_find(A.obj_mario_pballon, 0).vspeed) > 0.25):
				var _with_target33 = GM.instance_create(GM.instance_find(A.obj_mario_pballon, 0).x, GM.instance_find(A.obj_mario_pballon, 0).y, A.obj_player_trail)
				var _other32: GMObject = GM.other
				GM.other = self
				for inst in GM.with_list(_with_target33):
					inst.sprite_index = GM.instance_find(A.obj_mario_pballon, 0).sprite_index
					inst.image_index = GM.instance_find(A.obj_mario_pballon, 0).image_index
					inst.image_angle = GM.instance_find(A.obj_mario_pballon, 0).image_angle
					inst.image_speed = 0.0
				GM.other = _other32
		elif GM.instance_exists(A.obj_mario) and (GM.instance_exists(A.obj_link_atack) or GM.instance_exists(A.obj_link_dash_atack) or GM.instance_exists(A.obj_link_down_atack)):
			if GM.instance_exists(A.obj_link_atack):
				rastro = A.obj_link_atack
			elif GM.instance_exists(A.obj_link_dash_atack):
				rastro = A.obj_link_dash_atack
			elif GM.instance_exists(A.obj_link_down_atack):
				rastro = A.obj_link_down_atack
			if GM.instance_number(A.obj_player_trail) > 30:
				var _with_target35 = GM.instance_furthest(GM.instance_find(A.obj_mario, 0).x, GM.instance_find(A.obj_mario, 0).y, A.obj_player_trail)
				var _other34: GMObject = GM.other
				GM.other = self
				for inst in GM.with_list(_with_target35):
					inst.instance_destroy()
				GM.other = _other34
			if absf(GM.instance_find(A.obj_mario, 0).hspeed) > 0.5 or absf(GM.instance_find(A.obj_mario, 0).vspeed) > 0.25:
				var ras = GM.instance_create(GM.instance_find(A.obj_mario, 0).x, GM.instance_find(A.obj_mario, 0).y, A.obj_player_trail)
				var _with_target37 = ras
				var _other36: GMObject = GM.other
				GM.other = self
				for inst in GM.with_list(_with_target37):
					inst.image_xscale = GM.instance_find(A.obj_mario, 0).direct
					inst.image_speed = 0.0
				GM.other = _other36
				ras.sprite_index = GM.instance_find(int(rastro), 0).sprite_index
				ras.image_index = GM.instance_find(int(rastro), 0).image_index
		elif GM.instance_exists(A.obj_mario):
			if GM.instance_number(A.obj_player_trail) > 30:
				var _with_target39 = GM.instance_furthest(GM.instance_find(A.obj_mario, 0).x, GM.instance_find(A.obj_mario, 0).y, A.obj_player_trail)
				var _other38: GMObject = GM.other
				GM.other = self
				for inst in GM.with_list(_with_target39):
					inst.instance_destroy()
				GM.other = _other38
			if (GM.instance_find(A.obj_mario, 0).visible == true and (absf(GM.instance_find(A.obj_mario, 0).hspeed) > 0.5 or absf(GM.instance_find(A.obj_mario, 0).vspeed) > 0.25)) or (GM.instance_find(A.obj_mario, 0).visible == true and GM.instance_exists(A.obj_clown) and GM.instance_find(A.obj_clown, 0).inmario == 1.0 and ((absf(GM.instance_find(A.obj_clown, 0).hspeed) > 0.5) or (absf(GM.instance_find(A.obj_clown, 0).vspeed) > 0.25))):
				var _with_target41 = GM.instance_create(GM.instance_find(A.obj_mario, 0).x, GM.instance_find(A.obj_mario, 0).y, A.obj_player_trail)
				var _other40: GMObject = GM.other
				GM.other = self
				for inst in GM.with_list(_with_target41):
					inst.sprite_index = GM.instance_find(A.obj_mario, 0).sprite_index
					inst.image_index = GM.instance_find(A.obj_mario, 0).image_index
					inst.image_xscale = GM.instance_find(A.obj_mario, 0).direct
					inst.image_speed = 0.0
					if GM.instance_exists(A.obj_cap_mario) and GM.instance_find(A.obj_cap_mario, 0).visible == true:
						inst.sprite_capa = GM.instance_find(A.obj_cap_mario, 0).sprite_index
						inst.index_capa = GM.instance_find(A.obj_cap_mario, 0).image_index
						inst.direct_capa = GM.instance_find(A.obj_cap_mario, 0).direct
				GM.other = _other40
		if G.powerup == Scr.cs_pballoon:
			alarm[1] = 30.0
		else:
			alarm[1] = 10.0
	else:
		alarm[1] = -1.0


# from objects/obj_editormanager/Alarm_2.gml
func _alarm_2() -> void:
	if G.instance_deactivate == 1.0:
		if GM.instance_find(A.obj_levelmanager, 0).editor == 0.0:
			GM.instance_deactivate_object(A.obj_ground2)
			GM.instance_deactivate_object(A.obj_solidtop)
			GM.instance_activate_region((GM.camera_get_view_x(GM.view_get_camera(0)) - 128.0), -96.0, ((GM.camera_get_view_width(GM.view_get_camera(0)) + 128.0) + 128.0), (GM.room_height + 192.0), true)
			GM.instance_deactivate_object(A.obj_deactivation)
			GM.instance_activate_region((GM.camera_get_view_x(GM.view_get_camera(0)) - 128.0), -96.0, ((GM.camera_get_view_width(GM.view_get_camera(0)) + 128.0) + 128.0), (GM.room_height + 192.0), true)
			GM.instance_deactivate_object(A.obj_modelbgo)
			GM.instance_deactivate_object(A.obj_parent_sound_o)
			GM.instance_activate_region((GM.camera_get_view_x(GM.view_get_camera(0)) - 32.0), (GM.camera_get_view_y(GM.view_get_camera(0)) - 32.0), ((GM.camera_get_view_width(GM.view_get_camera(0)) + 32.0) + 32.0), ((GM.camera_get_view_height(GM.view_get_camera(0)) + 32.0) + 32.0), true)
			GM.instance_deactivate_object(A.obj_parent_save)
		else:
			var _with_target43 = A.obj_parent_save
			var _other42: GMObject = GM.other
			GM.other = self
			for inst in GM.with_list(_with_target43):
				if inst.exception == 0.0:
					if GM.object_is_ancestor(inst.object_index, A.obj_parent_resource):
						if inst.drag == 0.0:
							GM.instance_deactivate_object(inst)
					else:
						GM.instance_deactivate_object(inst)
			GM.other = _other42
			GM.instance_deactivate_object(A.obj_ground)
			GM.instance_deactivate_object(A.obj_slopes)
			GM.instance_deactivate_object(A.obj_ground2)
			GM.instance_activate_region((GM.camera_get_view_x(GM.view_get_camera(0)) - 32.0), (GM.camera_get_view_y(GM.view_get_camera(0)) - 32.0), ((GM.camera_get_view_width(GM.view_get_camera(0)) + 32.0) + 32.0), ((GM.camera_get_view_height(GM.view_get_camera(0)) + 32.0) + 32.0), true)
	alarm[2] = 2.0


# from objects/obj_editormanager/Other_10.gml
## Freezes moving and animated objects in the editor preview.
## Preserves incoming GM.other. There are no overrides.
func _user_0() -> void:
	if GM.instance_exists(A.obj_physicsparent):
		var _with_target45 = A.obj_physicsparent
		var _other44: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target45):
			inst.speed = 0.0
			inst.gravity = 0.0
			inst.image_speed = 0.0
		GM.other = _other44
	if GM.instance_exists(A.obj_holdparent):
		var _with_target47 = A.obj_holdparent
		var _other46: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target47):
			inst.speed = 0.0
			inst.gravity = 0.0
			inst.image_speed = 0.0
		GM.other = _other46
	if GM.instance_exists(A.obj_spike):
		var _with_target49 = A.obj_spike
		var _other48: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target49):
			inst.speed = 0.0
			inst.gravity = 0.0
			inst.image_speed = 0.0
			inst.alarm[10] = -1.0
			inst.alarm[0] = -1.0
		GM.other = _other48
	if GM.instance_exists(A.obj_key_appear):
		var _with_target51 = A.obj_key_appear
		var _other50: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target51):
			inst.image_speed = 0.0
			inst.speed = 0.0
			inst.alarm[1] = -1.0
		GM.other = _other50
	if GM.instance_exists(A.obj_magikoopa):
		var _with_target53 = A.obj_magikoopa
		var _other52: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target53):
			inst.speed = 0.0
			inst.gravity = 0.0
			inst.image_speed = 0.0
		GM.other = _other52
	if GM.instance_exists(A.obj_boomboom):
		var _with_target55 = A.obj_boomboom
		var _other54: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target55):
			inst.speed = 0.0
			inst.gravity = 0.0
			inst.image_speed = 0.0
		GM.other = _other54
	if GM.instance_exists(A.obj_icecoin):
		var _with_target57 = A.obj_icecoin
		var _other56: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target57):
			inst.image_speed = 0.0
			inst.image_index = 0.0
		GM.other = _other56
	if GM.instance_exists(A.obj_pink_coin):
		var _with_target59 = A.obj_pink_coin
		var _other58: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target59):
			inst.image_speed = 0.0
			inst.image_index = 0.0
			inst.alarm[0] = -1.0
		GM.other = _other58
	if GM.instance_exists(A.obj_key):
		var _with_target61 = A.obj_key
		var _other60: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target61):
			inst.speed = 0.0
			inst.image_index = 0.0
			inst.image_speed = 0.0
		GM.other = _other60
	if GM.instance_exists(A.obj_egg):
		var _with_target63 = A.obj_egg
		var _other62: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target63):
			inst.speed = 0.0
			inst.image_speed = 0.0
			inst.gravity = 0.0
			inst.image_index = 0.0
			inst.alarm[2] = -1.0
			inst.alarm[10] = -1.0
		GM.other = _other62
	if GM.instance_exists(A.obj_cheepcheep):
		var _with_target65 = A.obj_cheepcheep
		var _other64: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target65):
			inst.speed = 0.0
			inst.image_speed = 0.0
			inst.gravity = 0.0
			inst.image_index = 0.0
			inst.alarm[1] = -1.0
		GM.other = _other64
	if GM.instance_exists(A.obj_cheepcheep2):
		var _with_target67 = A.obj_cheepcheep
		var _other66: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target67):
			inst.speed = 0.0
			inst.image_speed = 0.0
			inst.gravity = 0.0
			inst.image_index = 0.0
			inst.alarm[1] = -1.0
		GM.other = _other66
	if GM.instance_exists(A.obj_chain_chomp_free):
		var _with_target69 = A.obj_chain_chomp_free
		var _other68: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target69):
			inst.speed = 0.0
			inst.gravity = 0.0
			inst.image_speed = 0.0
			inst.fallow_chomp = 0.0
			inst.alarm[10] = -1.0
		GM.other = _other68
	if GM.instance_exists(A.obj_1up):
		var _with_target71 = A.obj_1up
		var _other70: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target71):
			inst.speed = 0.0
			inst.gravity = 0.0
			inst.image_speed = 0.0
			inst.alarm[10] = -1.0
		GM.other = _other70
	if GM.instance_exists(A.obj_torbellino):
		var _with_target73 = A.obj_torbellino
		var _other72: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target73):
			inst.image_speed = 0.0
			inst.image_index = 0.0
			inst.speed = 0.0
			inst.gravity = 0.0
			inst.alarm[0] = -1.0
			inst.alarm[10] = -1.0
		GM.other = _other72
	if GM.instance_exists(A.obj_bullebill_base):
		var _with_target75 = A.obj_bullebill_base
		var _other74: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target75):
			inst.image_speed = 0.0
			inst.speed = 0.0
			inst.gravity = 0.0
			inst.alarm[0] = -1.0
		GM.other = _other74
	if GM.instance_exists(A.obj_galoomba):
		var _with_target77 = A.obj_galoomba
		var _other76: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target77):
			inst.speed = 0.0
			inst.gravity = 0.0
			inst.image_speed = 0.0
			inst.alarm[0] = -1.0
		GM.other = _other76
	if GM.instance_exists(A.obj_plant_fire):
		var _with_target79 = A.obj_plant_fire
		var _other78: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target79):
			inst.speed = 0.0
			inst.gravity = 0.0
			inst.image_speed = 0.0
			inst.alarm[0] = -1.0
			inst.alarm[2] = -1.0
		GM.other = _other78
	if GM.instance_exists(A.obj_jumppiranha):
		var _with_target81 = A.obj_jumppiranha
		var _other80: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target81):
			inst.speed = 0.0
			inst.gravity = 0.0
			inst.image_speed = 0.0
			inst.alarm[0] = -1.0
		GM.other = _other80
	if GM.instance_exists(A.obj_hammerbro):
		var _with_target83 = A.obj_hammerbro
		var _other82: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target83):
			inst.speed = 0.0
			inst.gravity = 0.0
			inst.alarm[0] = -1.0
			inst.alarm[1] = -1.0
			inst.alarm[2] = -1.0
			inst.image_speed = 0.0
		GM.other = _other82
	if GM.instance_exists(A.obj_firebro):
		var _with_target85 = A.obj_firebro
		var _other84: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target85):
			inst.speed = 0.0
			inst.gravity = 0.0
			inst.alarm[0] = -1.0
			inst.alarm[1] = -1.0
			inst.alarm[2] = -1.0
			inst.image_speed = 0.0
		GM.other = _other84
	if GM.instance_exists(A.obj_sledgebro):
		var _with_target87 = A.obj_sledgebro
		var _other86: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target87):
			inst.speed = 0.0
			inst.gravity = 0.0
			inst.alarm[0] = -1.0
			inst.alarm[1] = -1.0
			inst.alarm[3] = -1.0
			inst.image_speed = 0.0
		GM.other = _other86
	if GM.instance_exists(A.obj_bobomb_ready):
		var _with_target89 = A.obj_bobomb_ready
		var _other88: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target89):
			inst.speed = 0.0
			inst.gravity = 0.0
			inst.image_speed = 0.0
			inst.alarm[1] = -1.0
		GM.other = _other88
	if GM.instance_exists(A.obj_banzaibill):
		var _with_target91 = A.obj_banzaibill
		var _other90: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target91):
			inst.speed = 0.0
			inst.gravity = 0.0
			inst.alarm[10] = -1.0
		GM.other = _other90
	if GM.instance_exists(A.obj_smoke):
		var _with_target93 = A.obj_smoke
		var _other92: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target93):
			inst.image_speed = 0.0
		GM.other = _other92
	if GM.instance_exists(A.obj_rotten_signal):
		var _with_target95 = A.obj_rotten_signal
		var _other94: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target95):
			inst.vspeed = 0.0
			inst.image_speed = 0.0
		GM.other = _other94
	if GM.instance_exists(A.obj_blockparent):
		var _with_target97 = A.obj_blockparent
		var _other96: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target97):
			inst.image_speed = 0.0
			inst.speed = 0.0
		GM.other = _other96
	if GM.instance_exists(A.obj_cap):
		var _with_target99 = A.obj_cap
		var _other98: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target99):
			inst.speed = 0.0
			inst.image_speed = 0.0
			inst.alarm[0] = -1.0
		GM.other = _other98
	if GM.instance_exists(A.obj_coin):
		var _with_target101 = A.obj_coin
		var _other100: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target101):
			inst.image_speed = 0.0
			inst.image_index = 0.0
			inst.speed = 0.0
		GM.other = _other100
	if GM.instance_exists(A.obj_coin10):
		var _with_target103 = A.obj_coin10
		var _other102: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target103):
			inst.image_speed = 0.0
		GM.other = _other102
	if GM.instance_exists(A.obj_drybones):
		var _with_target105 = A.obj_drybones
		var _other104: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target105):
			inst.speed = 0.0
			inst.gravity = 0.0
			inst.image_speed = 0.0
			inst.alarm[0] = -1.0
		GM.other = _other104
	if GM.instance_exists(A.obj_clown):
		var _with_target107 = A.obj_clown
		var _other106: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target107):
			inst.image_speed = 0.0
			inst.alarm[0] = -1.0
		GM.other = _other106
	if GM.instance_exists(A.obj_bumper):
		var _with_target109 = A.obj_bumper
		var _other108: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target109):
			inst.alarm[0] = -1.0
		GM.other = _other108
	if GM.instance_exists(A.obj_checkpoint):
		var _with_target111 = A.obj_checkpoint
		var _other110: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target111):
			inst.image_speed = 0.0
		GM.other = _other110
	if GM.instance_exists(A.obj_pinchos):
		var _with_target113 = A.obj_pinchos
		var _other112: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target113):
			inst.image_speed = 0.0
		GM.other = _other112
	if GM.instance_exists(A.obj_cinta):
		var _with_target115 = A.obj_cinta
		var _other114: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target115):
			inst.speed = 0.0
			inst.gravity = 0.0
			inst.image_speed = 0.0
		GM.other = _other114
	if GM.instance_exists(A.obj_meteorites):
		var _with_target117 = A.obj_meteorites
		var _other116: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target117):
			inst.speed = 0.0
			inst.gravity = 0.0
			inst.alarm[0] = -1.0
			inst.image_speed = 0.0
		GM.other = _other116
	if GM.instance_exists(A.obj_meteorites_big):
		var _with_target119 = A.obj_meteorites_big
		var _other118: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target119):
			inst.speed = 0.0
			inst.gravity = 0.0
			inst.alarm[0] = -1.0
			inst.image_speed = 0.0
		GM.other = _other118


# from objects/obj_editormanager/Other_12.gml
## Reactivates instances and restores movement or alarms for playtest.
## Preserves incoming GM.other. There are no overrides.
func _user_2() -> void:
	EditorPlaytest.activate_actors(self)


# from objects/obj_editormanager/Other_13.gml
## Removes transient playtest actors and restores the editor preview.
## Preserves incoming GM.other. There are no overrides.
func _user_3() -> void:
	EditorPlaytest.restore_preview(self)


# from objects/obj_editormanager/Draw_0.gml
func _gm_draw() -> void:
	if NativeUI.has_hd_room_overlay(A.rm_editor):
		return
	var offsetx
	if GM.instance_exists(A.obj_erase):
		if GM.instance_find(A.obj_erase, 0).active == 1.0 and zoom == 0.0:
			GM.draw_sprite(A.spr_bg_goma_de_borrar, anim_goma, GM.camera_get_view_x(GM.view_get_camera(0)), GM.camera_get_view_y(GM.view_get_camera(0)))
	GM.draw_sprite_ext(A.spr_panel_right, 0.0, (((GM.camera_get_view_x(GM.view_get_camera(0)) + GM.camera_get_view_width(GM.view_get_camera(0))) - 35.0) + GM.instance_find(A.obj_cursor, 0).anim_right), GM.camera_get_view_y(GM.view_get_camera(0)), 1.0, 1.0, 0.0, GM.c_white, 1.0)
	GM.draw_sprite_ext(A.spr_banner, 0.0, GM.camera_get_view_x(GM.view_get_camera(0)), (GM.camera_get_view_y(GM.view_get_camera(0)) - GM.instance_find(A.obj_cursor, 0).anim_top), 1.0, 1.0, 0.0, GM.c_white, 1.0)
	if GM.instance_exists(A.obj_erase) and GM.instance_find(A.obj_erase, 0).active == 1.0 and zoom == 0.0:
		if G.idioma == 1.0:
			offsetx = GM.string_width(Scr.scr_language(self, 156.0))
		elif G.idioma == 2.0:
			offsetx = (GM.string_width(Scr.scr_language(self, 156.0)) - 23.0)
		elif G.idioma == 3.0:
			offsetx = 16.0
		elif G.idioma == 4.0:
			offsetx = (GM.string_width(Scr.scr_language(self, 156.0)) - 12.0)
		else:
			offsetx = 0.0
		GM.draw_sprite(A.spr_minitabs_en, 3.0, ((GM.camera_get_view_x(GM.view_get_camera(0)) + 60.0) - GM.instance_find(A.obj_cursor, 0).anim_left), ((GM.camera_get_view_y(GM.view_get_camera(0)) + 34.0) - GM.instance_find(A.obj_cursor, 0).anim_top))
		GM.draw_set_font(G.font_google)
		GM.draw_set_color(GM.c_white)
		GM.draw_set_halign(GM.fa_left)
		GM.draw_text(((GM.camera_get_view_x(GM.view_get_camera(0)) + 27.0) + GM.sprite_get_width(A.spr_minitabs_en) / 2.0 + offsetx - GM.instance_find(A.obj_cursor, 0).anim_left), ((GM.camera_get_view_y(GM.view_get_camera(0)) + 33.0) - GM.instance_find(A.obj_cursor, 0).anim_top), Scr.scr_language(self, 156.0))
	GM.draw_set_halign(GM.fa_left)


## Reactivates instances and restores movement or alarms for playtest.
func activate_playtest_actors() -> void:
	_user_2()


## Removes transient playtest actors and restores the editor preview.
func restore_editor_preview() -> void:
	_user_3()
