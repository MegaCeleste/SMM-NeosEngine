extends GMObject

# Assigned by scr_toast in the caller instance, as in GML.
var texto = null
var ancho = null
var xx = null
var yy = null
var toast = null

var img_ground: float = 0.0
var img_pendiente1: float = 0.0
var img_block: float = 0.0
var img_rock: float = 0.0
var img_pinchos: float = 0.0
var img_donut: float = 0.0
var img_cloud: float = 0.0
var img_hidden_block: float = 0.0
var img_1up: float = 0.0
var img_billbanzai: float = 0.0
var img_bobomb: float = 0.0
var img_buzzy: float = 0.0
var img_buzzy_shell: float = 0.0
var img_muncher: float = 0.0
var img_chomp: float = 0.0
var img_bulletbill: float = 0.0
var img_cannon: float = 0.0
var img_pokey: float = 0.0
var s_music_editor = null
var limit_door_1: float = 0.0
var limit_door_2: float = 0.0
var limit_door_3: float = 0.0
var b_dec = null
var s_dec_hongo = null
var s_block_hidden = null
var s_puente = null
var img_cloud_block = null


# from objects/obj_load_level/Create_0.gml
func _create() -> void:
	G.powerup = Scr.cs_small
	img_ground = 72.0
	img_pendiente1 = 195.0
	img_block = 64.0
	img_rock = 17.0
	img_pinchos = 106.0
	img_donut = 53.0
	img_cloud = 103.0
	img_hidden_block = 11.0
	img_1up = 0.0
	img_billbanzai = 2.0
	img_bobomb = 25.0
	img_buzzy = 35.0
	img_buzzy_shell = 87.0
	img_muncher = 100.0
	img_chomp = 141.0
	img_bulletbill = 5.0
	img_cannon = 155.0
	img_pokey = 152.0
	s_music_editor = A.snd_editor_overworld
	limit_door_1 = 0.0
	limit_door_2 = 0.0
	limit_door_3 = 0.0


# from objects/obj_load_level/Other_4.gml
func _room_start() -> void:
	G.levelguardabot = G.last_level
	_user_0()


# from objects/obj_load_level/Other_10.gml
func _user_0() -> void:
	EditorLevelFiles.remember({})
	var result: LevelCodecV1.Result = LevelFiles.read(GM._fix_path(G.directorio), G.levelguardabot, G.drez)
	if not result.succeeded() or not GM.veq(G.my1, LegacyLevelData.to_settings(result.document)["user"]):
		if not G.levelguardabot.is_empty():
			Scr.scr_toast(self, 1.0, Scr.scr_language(self, 96.0))
		G.save_changes = 0.0
		for manager: LevelManager in GM.with_list(A.obj_levelmanager):
			manager.leveltime = 300.0
		_user_1()
		_user_2()
		instance_destroy()
		return
	var sections: Dictionary = LegacyLevelData.to_sections(result.document)
	var _map: Dictionary = sections["AJUSTES"][0]
	G.save_changes = G.levelguardabot
	G.last_level = G.levelguardabot
	G.apariencia = _map.get("apariencia")
	if G.apariencia > Scr.NSMBU or G.apariencia < Scr.SMB:
		G.apariencia = GM.choose(0.0, 1.0, 2.0, 3.0)
	G.bg_level = ThemeRegistry.canonical_id(_map.get("entorno"), &"ground")
	G.modo_noche = _map.get("modo_noche")
	if G.modo_noche != 0.0 and G.modo_noche != 1.0:
		G.modo_noche = 0.0
	if GM.instance_exists(A.obj_levelmanager):
		for _obj_write2 in GM.with_list(A.obj_levelmanager):
			_obj_write2.leveltime = _map.get("cronometro")
		if GM.instance_find(A.obj_levelmanager, 0).leveltime > 500.0 or GM.instance_find(A.obj_levelmanager, 0).leveltime < 10.0:
			for _obj_write3 in GM.with_list(A.obj_levelmanager):
				_obj_write3.leveltime = 300.0
	G.autoavance = _map.get("autoavance")
	if G.autoavance > 3.0 or G.autoavance < 0.0:
		G.autoavance = 0.0
	if GM.instance_exists(A.obj_ground2):
		for _obj_write4 in GM.with_list(A.obj_ground2):
			_obj_write4.y = _map.get("ground2")
		for _obj_write5 in GM.with_list(A.obj_ground2):
			_obj_write5.size_y = ((432.0 - GM.instance_find(A.obj_ground2, 0).y) / 16.0)
	if GM.instance_exists(A.obj_ground3):
		for _obj_write6 in GM.with_list(A.obj_ground3):
			_obj_write6.x = _map.get("ground3_x")
		for _obj_write7 in GM.with_list(A.obj_ground3):
			_obj_write7.y = _map.get("ground3_y")
		for _obj_write8 in GM.with_list(A.obj_ground3):
			_obj_write8.size_y = ((432.0 - GM.instance_find(A.obj_ground3, 0).y) / 16.0)
	GM.room_width = _map.get("size")
	if GM.room_width > 9216.0:
		GM.room_width = 9216.0
	if GM.room_width < 384.0:
		GM.room_width = 496.0
	if GM.instance_exists(A.obj_card_bout):
		for _obj_write9 in GM.with_list(A.obj_card_bout):
			_obj_write9.pos_y = _map.get("water_level")
		for _obj_write10 in GM.with_list(A.obj_card_bout):
			_obj_write10.pos_y_limit = _map.get("water_level_limit")
		G.water_speed = _map.get("water_level_speed")
		if not GM.eq(G.water_speed, 0.2) and not GM.eq(G.water_speed, 0.5) and not GM.eq(G.water_speed, 0.8):
			G.water_speed = 0.2
	G.etiqueta1_temp = _map.get("etiqueta1")
	G.etiqueta2_temp = _map.get("etiqueta2")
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
	_user_1()
	_user_2()
	var unplaced: Dictionary = LevelSceneRecords.place(sections, false)
	if result.document["settings"].get("retile_ground") == true:
		LevelSceneRecords.retile_ground()
	result.document["settings"].erase("retile_ground")
	EditorLevelFiles.remember(result.document, unplaced)
	instance_destroy()


# from objects/obj_load_level/Other_11.gml
func _user_1() -> void:
	Scr.__background_set(self, Scr.e__BG.Visible, 1.0, 0.0)
	Scr.__background_set(self, Scr.e__BG.Visible, 2.0, 0.0)
	Scr.__background_set(self, Scr.e__BG.Visible, 3.0, 0.0)
	Scr.__background_set(self, Scr.e__BG.Visible, 4.0, 0.0)
	Scr.__background_set(self, Scr.e__BG.Visible, 5.0, 0.0)
	Scr.__background_set(self, Scr.e__BG.Visible, 6.0, 0.0)
	Scr.__background_set(self, Scr.e__BG.Visible, 7.0, 0.0)
	Scr.__background_set(self, (int(7) << int(0)), 3.0, 0x000001)
	var theme: ThemeDef = ThemeRegistry.by_id(G.bg_level)
	if theme != null:
		LevelAudio.apply_theme(self, theme, true)
		s_music_editor = LevelAudio.editor_track(self, theme)
		var icons: Vector4i = theme.preview_icons
		if theme.imported_icons != Vector4i.ZERO:
			icons = theme.imported_icons
		b_dec = icons.x
		s_dec_hongo = icons.y
		s_block_hidden = icons.z
		s_puente = icons.w
	for _obj_write26 in GM.with_list(A.obj_levelmanager):
		_obj_write26.levelmusic_original = GM.instance_find(A.obj_levelmanager, 0).levelmusic
	if GM.instance_exists(A.obj_creator_jugar_editar) and GM.audio_is_playing(GM.instance_find(A.obj_creator_jugar_editar, 0).music_editor):
		GM.audio_stop_sound(GM.instance_find(A.obj_creator_jugar_editar, 0).music_editor)
	GM.audio_stop_sound(GM.instance_find(A.obj_levelmanager, 0).levelmusic)
	GM.audio_play_sound(s_music_editor, 99.0, true)
	if GM.instance_exists(A.obj_creator_jugar_editar):
		for _obj_write27 in GM.with_list(A.obj_creator_jugar_editar):
			_obj_write27.music_editor = s_music_editor
	LevelEnvironment.apply_liquid(ThemeRegistry.current())
	Scr.scr_create_bg_anim(self)


# from objects/obj_load_level/Other_12.gml
func _user_2() -> void:
	if G.bg_level == "snow" and G.modo_noche == 1.0:
		img_ground = 85.0
		img_pendiente1 = 208.0
		img_block = 68.0
		img_rock = 22.0
		img_pinchos = 109.0
		img_donut = 181.0
		img_cloud = 177.0
		img_pokey = 153.0
	elif G.bg_level == "snow":
		img_ground = 84.0
		img_pendiente1 = 207.0
		img_block = 67.0
		img_rock = 21.0
		img_pinchos = 108.0
		img_donut = 180.0
		img_cloud = 176.0
		img_pokey = 153.0
	elif G.bg_level == "desert":
		img_pendiente1 = 206.0
		img_ground = 83.0
	elif G.bg_level == "sky":
		img_ground = 82.0
		img_pendiente1 = 205.0
	elif G.bg_level == "beach":
		img_ground = 226.0
		img_pendiente1 = 195.0
	elif G.bg_level == "fall":
		img_ground = 227.0
		img_pendiente1 = 195.0
	elif G.bg_level == "forest":
		img_ground = 81.0
		img_pendiente1 = 204.0
		img_hidden_block = 10.0
	elif G.bg_level == "airship" and G.modo_noche == 1.0:
		img_ground = 80.0
		img_pendiente1 = 203.0
		if G.apariencia == Scr.SMB:
			img_rock = 19.0
	elif G.bg_level == "airship":
		img_ground = 79.0
		img_pendiente1 = 202.0
		if G.apariencia == Scr.SMB:
			img_rock = 19.0
	elif G.bg_level == "ghost":
		img_ground = 78.0
		img_pendiente1 = 201.0
		img_block = 65.0
		img_rock = 18.0
		img_hidden_block = 12.0
	elif G.bg_level == "underwater" and G.modo_noche == 1.0:
		img_ground = 77.0
		img_pendiente1 = 200.0
		img_rock = 20.0
		img_pinchos = 107.0
		img_cloud = 104.0
		img_hidden_block = 8.0
	elif G.bg_level == "underwater":
		img_ground = 76.0
		img_pendiente1 = 199.0
		img_rock = 20.0
		img_pinchos = 107.0
		img_cloud = 104.0
		img_hidden_block = 8.0
	elif G.bg_level == "castle" and G.modo_noche == 1.0:
		img_ground = 75.0
		img_pendiente1 = 198.0
		img_block = 66.0
		img_rock = 19.0
		img_donut = 179.0
		img_cloud = 175.0
		img_hidden_block = 12.0
	elif G.bg_level == "castle":
		img_ground = 74.0
		img_pendiente1 = 197.0
		img_block = 66.0
		img_rock = 19.0
		img_donut = 179.0
		img_cloud = 175.0
		img_hidden_block = 12.0
	elif G.bg_level == "mountain" and G.modo_noche == 1.0:
		img_ground = 229.0
		img_pendiente1 = 198.0
	elif G.bg_level == "mountain":
		img_ground = 228.0
		img_pendiente1 = 195.0
	elif G.bg_level == "underground":
		img_ground = 73.0
		img_pendiente1 = 196.0
		img_block = 65.0
		img_rock = 18.0
		img_hidden_block = 12.0
	elif G.bg_level == "ground":
		img_ground = 72.0
		img_pendiente1 = 195.0
	if G.modo_noche == 1.0 and G.bg_level == "ground":
		img_1up = 123.0
	if G.bg_level == "castle" or G.bg_level == "ghost" or G.bg_level == "underground" or G.modo_noche == 1.0:
		img_billbanzai = 3.0
		img_bobomb = 26.0
		img_buzzy = 36.0
		img_buzzy_shell = 88.0
		img_muncher = 101.0
		img_chomp = 142.0
		img_bulletbill = 6.0
		img_cannon = 156.0
	if G.bg_level == "ghost" or G.bg_level == "underground" or (G.modo_noche == 1.0 and G.bg_level != "snow" and G.bg_level != "castle"):
		img_cloud_block = 174.0
		img_donut = 178.0
	if G.modo_noche == 1.0 and G.bg_level != "underwater":
		img_hidden_block = 12.0
	if GM.instance_exists(A.obj_card_item):
		var _with_target49 = A.obj_card_item
		var _other48: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(_with_target49):
			if inst.obj == A.obj_ground:
				inst.obj_draw = self.img_ground
			if inst.obj == A.obj_slopes:
				inst.obj_draw = self.img_pendiente1
			elif inst.obj == A.obj_block_res:
				inst.obj_draw = self.img_block
			elif inst.obj == A.obj_rock_res:
				inst.obj_draw = self.img_rock
			elif inst.obj == A.obj_pinchos_res:
				inst.obj_draw = self.img_pinchos
			elif inst.obj == A.obj_billbanzai_res:
				inst.obj_draw = self.img_billbanzai
			elif inst.obj == A.obj_bobomb_res:
				inst.obj_draw = self.img_bobomb
			elif inst.obj == A.obj_buzzybeetle_res:
				inst.obj_draw = self.img_buzzy
			elif inst.obj == A.obj_buzzy_shell_res:
				inst.obj_draw = self.img_buzzy_shell
			elif inst.obj == A.obj_muncher_res:
				inst.obj_draw = self.img_muncher
			elif inst.obj == A.obj_chomp_res:
				inst.obj_draw = self.img_chomp
			elif inst.obj == A.obj_block_hidden_res:
				inst.obj_draw = self.img_hidden_block
			elif inst.obj == A.obj_nube_res:
				inst.obj_draw = self.img_cloud
			elif inst.obj == A.obj_1up_res:
				inst.obj_draw = self.img_1up
			elif inst.obj == A.obj_bullebill_base_res:
				inst.obj_draw = self.img_bulletbill
			elif inst.obj == A.obj_cannon_res:
				inst.obj_draw = self.img_cannon
			elif inst.obj == A.obj_pokey_res:
				inst.obj_draw = self.img_pokey
		GM.other = _other48
