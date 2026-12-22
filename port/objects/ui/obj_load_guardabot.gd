# from objects/obj_load_guardabot/（第 3 批移植）
extends GMObject

static var pending_document: Dictionary = {}
static var active_play_directory: String = ""
static var active_play_document: Dictionary = {}

var no_pausar: float = 0.0
var pos_y = null
var pos_y_limit = null
var water_speed: float = 0.0
var limit_door_1: float = 0.0
var limit_door_2: float = 0.0
var limit_door_3: float = 0.0
var url: String = ""
var entorno: Array = []


static func clear_active_play() -> void:
	active_play_directory = ""
	active_play_document = {}


# from objects/obj_load_guardabot/Create_0.gml
func _create() -> void:
	no_pausar = 0.0
	pos_y = 0.0
	pos_y_limit = 0.0
	water_speed = 0.0
	limit_door_1 = 0.0
	limit_door_2 = 0.0
	limit_door_3 = 0.0
	url = ""
	GM.aset(entorno, 0, "ground")
	GM.aset(entorno, 1, "underground")
	GM.aset(entorno, 2, "underwater")
	GM.aset(entorno, 3, "castle")
	GM.aset(entorno, 4, "desert")
	GM.aset(entorno, 5, "sky")
	GM.aset(entorno, 6, "airship")
	GM.aset(entorno, 7, "forest")
	GM.aset(entorno, 8, "ghost")
	GM.aset(entorno, 9, "snow")
	GM.aset(entorno, 10, "fall")
	GM.aset(entorno, 11, "beach")
	GM.aset(entorno, 12, "mountain")


# from objects/obj_load_guardabot/Destroy_0.gml
func _destroy() -> void:
	if G.checkpointroom == -4.0 or G.pink_coins == G.pink_coins_total:
		G.pink_coins_total = GM.instance_number(A.obj_pink_coin)


# from objects/obj_load_guardabot/Other_4.gml
func _room_start() -> void:
	G.instance_deactivate = 0.0
	if GM.room == A.rm_title:
		G.levelguardabot = G.last_level
	if G.nm_play == 0.0:
		_user_1()
	else:
		_user_4()


# from objects/obj_load_guardabot/Other_11.gml
func _user_1() -> void:
	if not pending_document.is_empty():
		var doc: Dictionary = pending_document.duplicate(true)
		pending_document = {}
		apply_level_document(doc, false)
		return
	if GM.room == A.rm_guardabot_play and not active_play_document.is_empty():
		apply_level_document(active_play_document.duplicate(true), false)
		return
	if G.levelguardabot != "":
		var use_active_dir: bool = GM.room == A.rm_guardabot_play and not active_play_directory.is_empty()
		var directory: String = GM._fix_path(active_play_directory if use_active_dir else G.directorio)
		if FileAccess.file_exists(directory.path_join(G.levelguardabot)):
			var result: LevelCodecV1.Result = LevelFiles.read(directory, G.levelguardabot, G.drez)
			if not result.succeeded():
				push_warning(result.error)
				GM.room_goto(A.rm_guardabot)
				return
			apply_level_document(result.document, not use_active_dir)
		elif GM.room == A.rm_title:
			_user_5()
	elif GM.room == A.rm_title:
		_user_5()


func apply_level_document(document: Dictionary, from_local_file: bool = true) -> void:
	var mario_u: int
	var sections: Dictionary = LegacyLevelData.to_sections(document)
	var _map: Dictionary = sections["AJUSTES"][0]
	if from_local_file and GM.veq(G.my1, _map.get("user")):
		G.save_changes = G.levelguardabot
		G.last_level = G.levelguardabot
	G.apariencia = _map.get("apariencia")
	if G.apariencia > Scr.NSMBU or G.apariencia < Scr.SMB:
		G.apariencia = GM.choose(0.0, 1.0, 2.0, 3.0)
	G.bg_level = ThemeRegistry.canonical_id(_map.get("entorno"), &"ground")
	G.modo_noche = _map.get("modo_noche")
	if G.modo_noche != 0.0 and G.modo_noche != 1.0:
		G.modo_noche = 0.0
	G.timer = _map.get("cronometro")
	if G.timer > 500.0 or G.timer < 10.0:
		G.timer = 300.0
	if GM.instance_exists(A.obj_levelmanager):
		var _o1: GMObject = GM.other  # with 块体里调用了 event_user（§3.3 第 17 条）
		GM.other = self
		for inst in GM.with_list(A.obj_levelmanager):
			if not GM.instance_exists(A.obj_mariostart):
				inst.event_user(5)
			inst.alarm[2] = 1.0
			if G.checkpointroom != -4.0:
				inst.f_mario = 0.0
		GM.other = _o1
	G.autoavance = _map.get("autoavance")
	if G.autoavance > 3.0 or G.autoavance < 0.0:
		G.autoavance = 0.0
	G.condiciones = _map.get("condiciones")
	G.condiciones_type = _map.get("condiciones_type")
	G.condiciones_object = _map.get("condiciones_object")
	G.condiciones_count = _map.get("condiciones_count")
	if G.condiciones != 0.0 and G.condiciones != 1.0:
		G.condiciones = 0.0
	if G.condiciones_type != 0.0 or G.condiciones_object != 0.0:
		G.condiciones_type = 0.0
		G.condiciones_object = 0.0
	if G.condiciones_count > 3.0 or G.condiciones_count < 0.0:
		G.condiciones_count = 0.0
	if _map.has("ds_s"):
		G.sounds_level = _map.get("ds_s")
	if G.sounds_level != 0.0 and G.sounds_level != 1.0:
		G.sounds_level = 0.0
	if _map.has("meteorites"):
		G.meteoritos = _map.get("meteorites")
	if G.meteoritos != 0.0 and G.meteoritos != 1.0:
		G.meteoritos = 0.0
	if _map.has("description"):
		G.desc = _map.get("description")
	if GM.instance_exists(A.obj_ground2):
		for inst in GM.with_list(A.obj_ground2):
			inst.y = _map.get("ground2")
		for inst in GM.with_list(A.obj_ground2):
			inst.size_y = ((432.0 - GM.instance_find(A.obj_ground2, 0).y) / 16.0)
	if GM.instance_exists(A.obj_ground3):
		for inst in GM.with_list(A.obj_ground3):
			inst.x = _map.get("ground3_x")
		for inst in GM.with_list(A.obj_ground3):
			inst.y = _map.get("ground3_y")
		for inst in GM.with_list(A.obj_ground3):
			inst.size_y = ((432.0 - GM.instance_find(A.obj_ground3, 0).y) / 16.0)
	GM.room_width = _map.get("size")
	if GM.room_width > 9216.0:
		GM.room_width = 9216.0
	if GM.room_width < 384.0:
		GM.room_width = 496.0
	pos_y = _map.get("water_level")
	pos_y_limit = _map.get("water_level_limit")
	G.water_speed = _map.get("water_level_speed")
	if not GM.eq(G.water_speed, 0.2) and not GM.eq(G.water_speed, 0.5) and not GM.eq(G.water_speed, 0.8):
		G.water_speed = 0.2
	_user_2()
	LevelSceneRecords.place(sections, true)
	if GM.instance_exists(A.obj_parent_resource):
		# Check for items and enemies above the camera
		var no_instances_above_camera = true
		for inst in GM.with_list(A.obj_parent_resource):
			if inst.y < (GM.instance_find(A.obj_levelmanager, 0) as LevelManager).cam_top - 8.0:
				no_instances_above_camera = false
				break
		if no_instances_above_camera:
			for inst in GM.with_list(A.obj_levelmanager):
				inst.camlock = 1.0
		else:
			for inst in GM.with_list(A.obj_levelmanager):
				inst.camlock = 0.0
	if GM.instance_find(A.obj_ground2, 0).y < ((GM.instance_find(A.obj_levelmanager, 0) as LevelManager).cam_top - 8.0) or GM.instance_find(A.obj_ground3, 0).y < ((GM.instance_find(A.obj_levelmanager, 0) as LevelManager).cam_top - 8.0):
		for inst in GM.with_list(A.obj_levelmanager):
			inst.camlock = 0.0
	if document.get("settings", {}).get("retile_ground") == true:
		LevelSceneRecords.retile_ground()
	Scr.scr_edit_to_play(self)
	if GM.instance_exists(A.obj_parent_resource):
		for inst in GM.with_list(A.obj_parent_resource):
			inst.instance_destroy()
	if G.apariencia == Scr.NSMBU:
		mario_u = A.obj_marioU
		for inst in GM.with_list(A.obj_mario):
			if inst.object_index != A.obj_marioU:
				GM.instance_create(inst.x, inst.y, A.obj_marioU)
				inst.instance_destroy()
	else:
		mario_u = A.obj_mario
	if GM.instance_exists(mario_u):
		if G.checkpointroom == -4.0:
			if GM.instance_exists(A.obj_ground2):
				for inst in GM.with_list(mario_u):
					inst.x = (GM.instance_find(A.obj_ground2, 0).x + 64.0)
				for inst in GM.with_list(mario_u):
					inst.y = (GM.instance_find(A.obj_ground2, 0).y - 32.0)
				for inst in GM.with_list(A.obj_levelmanager):
					inst.x = (GM.instance_find(A.obj_ground2, 0).x + 64.0)
					inst.y = GM.instance_find(A.obj_ground2, 0).y
					inst.speed = 0.0
					inst.fallow_mario = 0.0
		elif GM.room == G.checkpointroom:
			for inst in GM.with_list(mario_u):
				inst.x = G.checkpoint_x
			for inst in GM.with_list(mario_u):
				inst.y = (G.checkpoint_y - 16.0)
			for inst in GM.with_list(A.obj_levelmanager):
				inst.x = G.checkpoint_x
				inst.y = (G.checkpoint_y + 16.0)
				inst.speed = 0.0
				inst.fallow_mario = 0.0
	if G.autoavance != 0.0:
		if GM.room == G.checkpointroom:
			match G.autoavance:
				1.0:
					for inst in GM.with_list(GM.instance_create(G.checkpoint_x, G.checkpoint_y, A.obj_autoscroll)):
						inst.set("velocidad", 0.5)
						inst.set("follow_y", 1.0)
				2.0:
					for inst in GM.with_list(GM.instance_create(G.checkpoint_x, G.checkpoint_y, A.obj_autoscroll)):
						inst.set("velocidad", 1.0)
						inst.set("follow_y", 1.0)
				3.0:
					for inst in GM.with_list(GM.instance_create(G.checkpoint_x, G.checkpoint_y, A.obj_autoscroll)):
						inst.set("velocidad", 1.5)
						inst.set("follow_y", 1.0)
		else:
			match G.autoavance:
				1.0:
					for inst in GM.with_list(GM.instance_create((GM.camera_get_view_x(GM.view_get_camera(0)) + 192.0), (GM.room_height - 108.0), A.obj_autoscroll)):
						inst.set("velocidad", 0.5)
				2.0:
					for inst in GM.with_list(GM.instance_create((GM.camera_get_view_x(GM.view_get_camera(0)) + 192.0), (GM.room_height - 108.0), A.obj_autoscroll)):
						inst.set("velocidad", 1.0)
				3.0:
					for inst in GM.with_list(GM.instance_create((GM.camera_get_view_x(GM.view_get_camera(0)) + 192.0), (GM.room_height - 108.0), A.obj_autoscroll)):
						inst.set("velocidad", 1.5)
	if G.bg_level == "airship" and G.modo_noche == 1.0 and G.apariencia != Scr.SMB and not GM.instance_exists(A.obj_rainmaker):
		GM.instance_create(0.0, 0.0, A.obj_rainmaker)
	if G.bg_level == "snow" and not GM.instance_exists(A.obj_snowmaker):
		GM.instance_create(0.0, 0.0, A.obj_snowmaker)
	if G.bg_level == "fall" and not GM.instance_exists(A.obj_leafmaker):
		GM.instance_create(0.0, 0.0, A.obj_leafmaker)
	if G.bg_level == "castle" and G.apariencia == Scr.NSMBU and not GM.instance_exists(A.obj_firemaker):
		GM.instance_create(0.0, 0.0, A.obj_firemaker)
	if G.bg_level == "mountain" and G.apariencia == Scr.NSMBU and G.modo_noche == 1.0 and not GM.instance_exists(A.obj_firemaker):
		GM.instance_create(0.0, 0.0, A.obj_firemaker)
	if G.condiciones == 1.0 and G.condiciones_type == 0.0:
		G.condiciones_clear = 1.0
		for inst in GM.with_list(A.obj_alert_condicion):
			inst.instance_destroy()
		for inst in GM.with_list(GM.instance_create((GM.camera_get_view_x(GM.view_get_camera(0)) + 54.0), (GM.camera_get_view_y(GM.view_get_camera(0)) + 43.0), A.obj_alert_condicion)):
			inst.set("start", 1.0)
	# switch global.bg_level：case "airship" 末尾没有 break，落入 case "sky"（没有 default）
	if G.bg_level == "airship":
		if G.apariencia == Scr.NSMBU:
			if G.modo_noche == 1.0:
				Scr.__background_set(self, Scr.e__BG.HSpeed, 1.0, -0.1)
				Scr.__background_set(self, Scr.e__BG.HSpeed, 2.0, -0.2)
				Scr.__background_set(self, Scr.e__BG.HSpeed, 3.0, -0.3)
				Scr.__background_set(self, Scr.e__BG.HSpeed, 4.0, -0.4)
				Scr.__background_set(self, Scr.e__BG.HSpeed, 5.0, -0.5)
				Scr.__background_set(self, Scr.e__BG.HSpeed, 7.0, -0.6)
		elif G.apariencia != Scr.NSMBU:
			if G.modo_noche == 0.0:
				Scr.__background_set(self, Scr.e__BG.HSpeed, 0.0, -0.3)
			else:
				Scr.__background_set(self, Scr.e__BG.HSpeed, 0.0, -1.0)
	if G.bg_level == "airship" or G.bg_level == "sky":
		if G.apariencia == Scr.NSMBU:
			Scr.__background_set(self, Scr.e__BG.HSpeed, 1.0, -0.1)
			Scr.__background_set(self, Scr.e__BG.HSpeed, 2.0, -0.2)
			Scr.__background_set(self, Scr.e__BG.HSpeed, 3.0, -0.3)
			Scr.__background_set(self, Scr.e__BG.HSpeed, 4.0, -0.4)
			Scr.__background_set(self, Scr.e__BG.HSpeed, 5.0, -0.5)
			Scr.__background_set(self, Scr.e__BG.HSpeed, 7.0, -0.6)
		elif G.modo_noche == 0.0:
			Scr.__background_set(self, Scr.e__BG.HSpeed, 0.0, -0.2)
	G.instance_deactivate = 1.0
	instance_destroy()


# from objects/obj_load_guardabot/Other_12.gml
func _user_2() -> void:
	Scr.__background_set(self, Scr.e__BG.Visible, 1.0, 0.0)
	Scr.__background_set(self, Scr.e__BG.Visible, 2.0, 0.0)
	Scr.__background_set(self, Scr.e__BG.Visible, 3.0, 0.0)
	Scr.__background_set(self, Scr.e__BG.Visible, 4.0, 0.0)
	Scr.__background_set(self, Scr.e__BG.Visible, 5.0, 0.0)
	Scr.__background_set(self, Scr.e__BG.Visible, 6.0, 0.0)
	Scr.__background_set(self, Scr.e__BG.Visible, 7.0, 0.0)
	Scr.__background_set(self, Scr.e__BG.HTiled, 3.0, 0x000001)
	var theme: ThemeDef = ThemeRegistry.by_id(G.bg_level)
	if theme != null:
		LevelAudio.apply_theme(self, theme, false)
	for inst in GM.with_list(A.obj_levelmanager):
		inst.levelmusic_original = (GM.instance_find(A.obj_levelmanager, 0) as LevelManager).levelmusic
	if GM.room == A.rm_title:
		if (G.bg_level != "mountain") and (G.modo_noche == 1.0):
			for inst in GM.with_list(A.obj_levelmanager):
				inst.levelmusic = A.snd_titlemusic_night
		elif G.apariencia == Scr.NSMBU:
			for inst in GM.with_list(A.obj_levelmanager):
				inst.levelmusic = A.snd_titlemusic_modern
		elif G.apariencia == Scr.SMW:
			for inst in GM.with_list(A.obj_levelmanager):
				inst.levelmusic = A.snd_titlemusic_smw
		else:
			for inst in GM.with_list(A.obj_levelmanager):
				inst.levelmusic = A.snd_titlemusic
	LevelEnvironment.apply_liquid(ThemeRegistry.current(), Vector2(pos_y, pos_y_limit))
	Scr.scr_create_bg_anim(self)


# from objects/obj_load_guardabot/Other_13.gml
func _user_3() -> void:
	if G.apariencia == Scr.SMB:
		if GM.instance_exists(A.obj_ground3):
			if G.bg_level == "castle":
				GM.instance_create((GM.instance_find(A.obj_ground3, 0).x + 16.0), (GM.instance_find(A.obj_ground3, 0).y - 16.0), A.obj_axe_smw)
			elif G.bg_level != "castle":
				GM.instance_create((GM.instance_find(A.obj_ground3, 0).x + 4.0), (GM.instance_find(A.obj_ground3, 0).y - 176.0), A.obj_flagpole)
				GM.instance_create((GM.instance_find(A.obj_ground3, 0).x + 80.0), (GM.instance_find(A.obj_ground3, 0).y - 48.0), A.obj_SMB_castle)
	elif G.apariencia == Scr.SMB3:
		if GM.instance_exists(A.obj_ground3):
			if G.bg_level == "castle":
				GM.instance_create((GM.instance_find(A.obj_ground3, 0).x + 16.0), (GM.instance_find(A.obj_ground3, 0).y - 16.0), A.obj_axe_smw)
			elif (G.bg_level != "castle") and (not GM.instance_exists(A.obj_goalcard)):
				GM.instance_create(GM.instance_find(A.obj_ground3, 0).x, (GM.instance_find(A.obj_ground3, 0).y - 64.0), A.obj_goalcard)
	elif G.apariencia == Scr.SMW:
		if GM.instance_exists(A.obj_ground3):
			if G.bg_level == "castle":
				GM.instance_create((GM.instance_find(A.obj_ground3, 0).x + 16.0), (GM.instance_find(A.obj_ground3, 0).y - 16.0), A.obj_axe_smw)
			elif G.bg_level != "castle":
				GM.instance_create(GM.instance_find(A.obj_ground3, 0).x, (GM.instance_find(A.obj_ground3, 0).y - 137.0), A.obj_goalgate)
	elif G.apariencia == Scr.NSMBU:
		if GM.instance_exists(A.obj_ground3):
			if G.bg_level == "castle":
				GM.instance_create((GM.instance_find(A.obj_ground3, 0).x + 16.0), (GM.instance_find(A.obj_ground3, 0).y - 16.0), A.obj_axe_smw)
			elif G.bg_level != "castle":
				GM.instance_create((GM.instance_find(A.obj_ground3, 0).x + 8.0), (GM.instance_find(A.obj_ground3, 0).y - 170.0), A.obj_flagpole)
				GM.instance_create((GM.instance_find(A.obj_ground3, 0).x + 80.0), (GM.instance_find(A.obj_ground3, 0).y - 48.0), A.obj_SMB_castle)


# from objects/obj_load_guardabot/Other_14.gml
func _user_4() -> void:
	pass


# from objects/obj_load_guardabot/Other_15.gml
func _user_5() -> void:
	G.apariencia = GM.irandom_range(0.0, 3.0)
	G.bg_level = entorno[GM.irandom_range(0.0, 11.0)]
	G.modo_noche = GM.irandom_range(0.0, 1.0)
	if G.apariencia == Scr.NSMBU:
		for inst in GM.with_list(A.obj_mario):
			GM.instance_create(inst.x, inst.y, A.obj_marioU)
			inst.instance_destroy()
	pos_y = (GM.room_height - 16.0)
	pos_y_limit = pos_y
	G.timer = 300.0
	_user_2()
	_user_3()
