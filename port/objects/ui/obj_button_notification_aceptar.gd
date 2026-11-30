extends "res://objects/ui/obj_button_parent.gd"

# Assigned by scr_toast in the caller instance, as in GML.
var texto = null
var ancho = null
var xx = null
var yy = null
var toast = null


# from objects/obj_button_notification_aceptar/Create_0.gml
func _create() -> void:
	super._create()


# from objects/obj_button_notification_aceptar/Alarm_0.gml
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
		var _with_target4 = A.obj_load_image
		var _other3: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target4):
			inst.instance_destroy()
		GM.other = _other3
		G.instance_deactivate = 1.0
		Scr.scr_toast(self, 1.0, Scr.scr_language(self, 92.0))


# from objects/obj_button_notification_aceptar/Other_10.gml
func _user_0() -> void:
	var failure: String = EditorLevelFiles.save(str(GM.instance_find(A.obj_input, 0).new_texto), true)
	if not failure.is_empty():
		for loading: GMObject in GM.with_list(A.obj_load_image):
			loading.instance_destroy()
		G.instance_deactivate = 1.0
		push_warning(failure)
		Scr.scr_toast(self, 1.0, Scr.scr_language(self, 103.0))
		return
	G.etiqueta1_temp = G.etiqueta1
	G.etiqueta2_temp = G.etiqueta2
	pass
	var _with_target20 = A.obj_load_image
	var _other19: GMObject = GM.other
	GM.other = self
	for inst in GM.with_list(_with_target20):
		inst.instance_destroy()
	GM.other = _other19
	Scr.scr_toast(self, 0.0, Scr.scr_language(self, 90.0))
	G.instance_deactivate = 1.0
	for _obj_write21 in GM.with_list(A.obj_editormanager):
		_obj_write21.expand_open = 0.0
	var _with_target23 = A.obj_window_alert
	var _other22: GMObject = GM.other
	GM.other = self
	for inst in GM.with_list(_with_target23):
		inst.instance_destroy()
	GM.other = _other22


# from objects/obj_button_notification_aceptar/Mouse_4.gml
func _mouse_4() -> void:
	if GM.instance_find(A.obj_input, 0).new_texto != "" and GM.instance_find(A.obj_input_desc, 0).new_texto != "":
		if G.etiqueta1 == -1.0 and G.etiqueta2 == -1.0:
			GM.audio_play_sound(A.snd_wrong, 0.0, false)
		elif not GM.instance_exists(A.obj_load_image):
			GM.audio_play_sound(A.snd_aceptar, 0.0, false)
			var title: String = str(GM.instance_find(A.obj_input, 0).new_texto)
			if GM.file_exists(G.directorio + title + LevelCodecV1.EXTENSION):
				Scr.scr_toast(self, 1.0, Scr.scr_language(self, 93.0))
			else:
				var _with_target25 = GM.instance_create((GM.camera_get_view_x(GM.view_get_camera(0)) + 357.0), (GM.camera_get_view_y(GM.view_get_camera(0)) + 192.0), A.obj_load_image)
				var _other24: GMObject = GM.other
				GM.other = self
				for inst in GM.with_list(_with_target25):
					inst.pos = 1.0
				GM.other = _other24
				G.instance_deactivate = 0.0
				alarm[0] = 12.0
	elif GM.instance_find(A.obj_input, 0).new_texto == "":
		GM.audio_play_sound(A.snd_wrong, 0.0, false)
		Scr.scr_toast(self, 1.0, Scr.scr_language(self, 94.0))
	elif GM.instance_find(A.obj_input_desc, 0).new_texto == "":
		GM.audio_play_sound(A.snd_wrong, 0.0, false)
		Scr.scr_toast(self, 1.0, Scr.scr_language(self, 200.0))
