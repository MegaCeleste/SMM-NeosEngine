extends GMObject

# Assigned by scr_toast in the caller instance, as in GML.
var texto = null
var ancho = null
var xx = null
var yy = null
var toast = null

var effect_hover: float = 0.0
var anim: float = 0.0
var press: float = 0.0


# from objects/obj_button_save_changes/Create_0.gml
func _create() -> void:
	image_speed = 0.0
	if GM.veq(G.save_changes, 0.0):
		image_index = 0.0
	else:
		image_index = 1.0
	effect_hover = 0.0
	anim = 0.0
	press = 1.0


# from objects/obj_button_save_changes/Alarm_0.gml
func _alarm_0() -> void:
	if GM.instance_exists(A.obj_parent_resource):
		if GM.instance_exists(A.obj_arrow_lock) and GM.instance_find(A.obj_arrow_lock, 0).visible == true:
			var _with_target2 = A.obj_load_image
			var _other1: GMObject = GM.other
			GM.other = self
			for inst in GM.with_list(_with_target2):
				inst.instance_destroy()
			GM.other = _other1
			G.instance_deactivate = 1.0
			Scr.scr_toast(self, 1.0, Scr.scr_language(self, 91.0))
		else:
			_user_0()
	else:
		G.instance_deactivate = 1.0
		var _with_target4 = A.obj_load_image
		var _other3: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target4):
			inst.instance_destroy()
		GM.other = _other3
		Scr.scr_toast(self, 1.0, Scr.scr_language(self, 92.0))


# from objects/obj_button_save_changes/Other_10.gml
func _user_0() -> void:
	var failure: String = EditorLevelFiles.save(str(G.save_changes), false)
	if not failure.is_empty():
		for loading: GMObject in GM.with_list(A.obj_load_image):
			loading.instance_destroy()
		press = 1.0
		G.instance_deactivate = 1.0
		push_warning(failure)
		Scr.scr_toast(self, 1.0, Scr.scr_language(self, 103.0))
		return
	pass
	var _with_target20 = A.obj_load_image
	var _other19: GMObject = GM.other
	GM.other = self
	for inst in GM.with_list(_with_target20):
		inst.instance_destroy()
	GM.other = _other19
	Scr.scr_toast(self, 0.0, Scr.scr_language(self, 95.0))
	G.instance_deactivate = 1.0
	for _obj_write21 in GM.with_list(A.obj_editormanager):
		_obj_write21.expand_open = 0.0
	if GM.instance_exists(A.obj_panel_save_load):
		var _with_target23 = A.obj_panel_save_load
		var _other22: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target23):
			inst.event_user(0)
		GM.other = _other22
	if GM.instance_exists(A.obj_robot):
		var _with_target25 = A.obj_robot
		var _other24: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target25):
			inst.active = 0.0
			inst.canpress = 0.0
		GM.other = _other24


# from objects/obj_button_save_changes/Draw_0.gml
func _gm_draw() -> void:
	var c_color
	var ypos
	if image_index == 0.0:
		c_color = GM.make_color_rgb(145.0, 145.0, 145.0)
	else:
		c_color = GM.make_color_rgb(199.0, 61.0, 71.0)
	if G.idioma == 1.0:
		ypos = 7.0
	else:
		ypos = 0.0
	draw_self()
	if effect_hover == 1.0:
		anim += 0.3
		Scr.scr_anim_hover(self, x, y, anim, 2.0)
	GM.draw_set_font(G.font_google)
	GM.draw_set_color(c_color)
	GM.draw_set_halign(GM.fa_left)
	GM.draw_set_valign(GM.fa_top)
	GM.draw_text(x + 15.0, y + 4.0 + ypos, GM.string_hash_to_newline(Scr.scr_language(self, 105.0)))
	GM.draw_set_halign(GM.fa_left)
	GM.draw_set_valign(GM.fa_left)


# from objects/obj_button_save_changes/Mouse_4.gml
func _mouse_4() -> void:
	if image_index == 1.0 and not GM.veq(G.save_changes, 0.0) and press == 1.0 and GM.instance_exists(A.obj_panel_save_load):
		GM.audio_play_sound(A.snd_select_guardabot, 0.0, false)
		if GM.instance_exists(A.obj_robot):
			var _with_target27 = A.obj_robot
			var _other26: GMObject = GM.other
			GM.other = self
			for inst in GM.with_list(_with_target27):
				inst.canpress = 1.0
			GM.other = _other26
		GM.instance_create((GM.camera_get_view_x(GM.view_get_camera(0)) + 338.0), (GM.camera_get_view_y(GM.view_get_camera(0)) + 198.0), A.obj_load_image)
		G.instance_deactivate = 0.0
		press = 0.0
		alarm[0] = 12.0


# from objects/obj_button_save_changes/Mouse_10.gml
func _mouse_10() -> void:
	if image_index == 1.0:
		if effect_hover == 0.0:
			GM.audio_stop_sound(A.snd_panel_right_move)
			GM.audio_play_sound(A.snd_panel_right_move, 0.0, false)
		effect_hover = 1.0


# from objects/obj_button_save_changes/Mouse_11.gml
func _mouse_11() -> void:
	effect_hover = 0.0
