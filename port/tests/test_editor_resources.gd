extends "res://tests/test_editor.gd"
## Create/Step/Draw smoke coverage for every editor resource in all four styles.


func _ready() -> void:
	GM.auto_tick = false
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tables/objects.json"))["objects"]
	var names: Array[String] = []
	for name: String in table:
		if table[name]["folder"] in ["Objects/Editor Res Objects", "Objects/Editor Res Sounds Effects"] or name == "obj_link_res":
			names.append(name)
	names.sort()
	for style: int in 4:
		GM._reset_for_test()
		GM.random_set_seed(9)
		GM.game_start(A.rm_logo)
		first(A.obj_persistent).alarm[4] = -1.0
		G.apariencia = float(style)
		G.last_level = ""
		G.levelguardabot = ""
		GM.room_goto(A.rm_editor)
		GM.tick()
		ticks(100)
		first(A.obj_editormanager).x = 192.0
		first(A.obj_editormanager).y = 324.0
		GM.camera_set_view_pos(0, 0.0, 216.0)
		G.instance_deactivate = 0.0
		if style == Scr.SMW:
			_test_transformed_cards()
			_test_theme_and_hidden_block_preview()
		for name: String in names:
			print("RESOURCE ", style, " ", name)
			var uid: int = GM.runtime._next_uid
			var obj: GMObject = GM.instance_create(256.0, 320.0, GM.asset_get_index(name))
			ok(obj != null, "%s/%d created" % [name, style])
			ticks(3)
			ok(GM.room == A.rm_editor, "%s/%d stays in editor" % [name, style])
			for inst: GMObject in GM.instances.duplicate():
				if inst._uid >= uid and not inst._destroyed:
					GM.instance_destroy(inst)
			GM.runtime._sweep()
		print("RESOURCE STYLE COMPLETE ", style)
	GM._reset_for_test()
	print("editor resource tests: %d checks, %d failed" % [_checks, _fails])
	await GM._quit_for_test(1 if _fails else 0)


func _test_transformed_cards() -> void:
	var card: GMObject = GM.instance_create(256.0, 320.0, A.obj_card_item)
	card.obj = A.obj_boomerangbro_res
	var bro: GMObject = GM.instance_create(256.0, 320.0, A.obj_boomerangbro_res)
	bro.transform = 2.0
	bro.event_user(1)
	ok(GM.instance_exists(A.obj_icebro_res), "The editor transformation creates an Ice Bro")
	ok(card.obj == A.obj_icebro_res, "The transformed palette card places Ice Bros")
	GM.instance_destroy(A.obj_icebro_res)
	var green_egg: GMObject = GM.instance_create(256.0, 320.0, A.obj_egg_res)
	green_egg.paracaidas = 1.0
	green_egg.event_user(1)
	var red_egg: GMObject = GM.instance_find(A.obj_egg_red_res, 0)
	ok(red_egg != null and red_egg.paracaidas == 1.0, "Changing to a red egg preserves the parachute")
	if red_egg != null:
		red_egg.event_user(1)
	green_egg = GM.instance_find(A.obj_egg_res, 0)
	ok(green_egg != null and green_egg.paracaidas == 1.0, "Changing back preserves the parachute")
	GM.instance_destroy(green_egg)
	var level_manager: LevelManager = GM.instance_find(A.obj_levelmanager, 0) as LevelManager
	level_manager.editor_sonidos = 0.0
	for i: int in range(11):
		GM.instance_create(256.0 + 16.0 * i, 320.0, A.obj_tuberia_res)
	card.obj = A.obj_tuberia_res
	card.call("_step")
	ok(card.disabled == 1.0, "Eleven pipes disable the pipe card")
	card.obj = A.obj_door_lock_res
	card.call("_step")
	ok(card.disabled == 0.0, "The pipe limit leaves the locked-door card available")
	GM.instance_destroy(A.obj_tuberia_res)
	GM.instance_destroy(card)


func _test_theme_and_hidden_block_preview() -> void:
	var mechakoopa: GMObject = GM.instance_create(256.0, 320.0, A.obj_mechakoopa_res)
	mechakoopa.event_user(1)
	ok(GM.instance_exists(mechakoopa), "Mechakoopa's unused transform leaves it on the canvas")
	ok(not GM.instance_exists(A.obj_bobomb_ready_res), "Mechakoopa cannot become a lit Bob-omb")
	GM.instance_destroy(mechakoopa)
	var card: GMObject = GM.instance_create(256.0, 320.0, A.obj_card_item)
	card.obj = A.obj_nube_res
	var toggle: GMObject = GM.instance_create(256.0, 320.0, A.obj_night_change)
	var theme: String = G.bg_level
	var night: float = G.modo_noche
	G.bg_level = "snow"
	G.modo_noche = 0.0
	toggle.event_user(2)
	ok(card.obj_draw == 176.0, "The daytime snow palette sets the snow cloud preview")
	G.bg_level = "underwater"
	toggle.event_user(2)
	ok(card.obj_draw == 104.0, "The daytime underwater palette replaces the previous cloud preview")
	G.bg_level = theme
	G.modo_noche = night
	toggle.event_user(2)
	GM.instance_destroy(card)
	GM.instance_destroy(toggle)
	var block: GMObject = GM.instance_create(256.0, 320.0, A.obj_block_hidden_res)
	var item: GMObject = GM.instance_create(256.0, 320.0, A.obj_mushroom_res)
	block.drag = 0.0
	item.drag = 0.0
	item.wings = 1.0
	block.call("_collision_obj_parent_resource", item)
	ok(block.wings == 1.0 and not GM.instance_exists(item), "Hidden blocks copy wings from the inserted resource")
	GM.instance_destroy(block)
