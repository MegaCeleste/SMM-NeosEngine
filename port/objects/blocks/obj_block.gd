extends "res://objects/core/obj_blockparent.gd"

var sprout: float = 0.0
var progresivo: float = 0.0
var new_index: float = 0.0
var _mp_block_denied: bool = false
var _mp_pickup_id: int = 0
var _mp_block_id: String = ""
var _mp_show_empty: bool = true
var _mp_instigator_slot: int = -1


# from objects/obj_block/Create_0.gml
func _create() -> void:
	match G.apariencia:
		Scr.SMB:
			if G.bg_level == "snow" and G.modo_noche == 1.0:
				sprite_index = A.spr_SMB_block_ice
			elif G.bg_level == "snow":
				sprite_index = A.spr_SMB_block_snow
			elif G.bg_level == "castle":
				sprite_index = A.spr_SMB_block_dark
			elif (G.bg_level == "mountain") and (G.modo_noche == 1.0):
				sprite_index = A.spr_SMB_block
			elif G.bg_level == "ghost" or G.bg_level == "underground" or G.modo_noche == 1.0:
				sprite_index = A.spr_SMB_block_night
			else:
				sprite_index = A.spr_SMB_block
		Scr.SMB3:
			if G.bg_level == "snow" and G.modo_noche == 1.0:
				sprite_index = A.spr_SMB3_blocks_ice
			elif G.bg_level == "castle":
				sprite_index = A.spr_SMB3_block_dark
			elif (G.bg_level == "mountain") and (G.modo_noche == 1.0):
				sprite_index = A.spr_SMB3_block_dark
			elif G.bg_level == "ghost" or G.bg_level == "underground" or G.modo_noche == 1.0:
				sprite_index = A.spr_SMB3_block_night
			else:
				sprite_index = A.spr_SMB3_block
		Scr.NSMBU:
			if G.bg_level == "castle":
				sprite_index = A.spr_NSMBU_qblock_dark
			elif (G.bg_level == "mountain") and (G.modo_noche == 1.0):
				sprite_index = A.spr_NSMBU_qblock_dark
			elif (G.bg_level != "mountain") and (G.bg_level == "ghost" or G.bg_level == "underground" or G.modo_noche == 1.0):
				sprite_index = A.spr_NSMBU_qblock_night
			else:
				sprite_index = A.spr_NSMBU_qblock
	if G.apariencia == Scr.NSMBU:
		image_speed = 0.2
	else:
		image_speed = 0.15
	sprout = -1.0
	progresivo = 0.0
	ready_v = 0.0
	wings = 0.0
	new_index = 0.2
	wings_anim = 0.0
	downwards = 0.0
	s_scalex = 1.0
	s_scaley = 1.0
	expand = 0.0
	expand2 = 0.0
	expand3 = 0.0
	if G.apariencia == Scr.SMB:
		sprite_wings = A.spr_SMB_wings_16x16
	elif G.apariencia == Scr.SMB3:
		sprite_wings = A.spr_SMB3_wings2
	else:
		sprite_wings = A.spr_wings_items
	alarm[10] = 4.0


# from objects/obj_block/Alarm_1.gml
func _alarm_1() -> void:
	vspeed = 0.0
	y = ystart
	if _mp_block_denied:
		_mp_block_denied = false
		ready_v = 0.0
		return
	if sprout != -1.0:
		var spawned_sprout: GMObject = null
		if progresivo == 1.0:
			var pushed_slot: bool = false
			if PlayerRegistry.is_multi_player_active() and _mp_instigator_slot >= 0:
				G.session.push_active_player_slot(_mp_instigator_slot)
				pushed_slot = true
			var keep_mushroom_only: bool = not PowerupRegistry.current().break_bricks
			if pushed_slot:
				G.session.pop_active_player_slot()
			if keep_mushroom_only:
				for inst in GM.with_list(GM.instance_create(x, y, A.obj_powerupsprout)):
					inst.sprite_index = Scr.scr_constant_get_sprite(inst, 1.0)
					inst.downwards = downwards
					inst.wings = wings
					inst.s_sprout = 1.0
					spawned_sprout = inst
			else:
				for inst in GM.with_list(GM.instance_create(x, y, A.obj_powerupsprout)):
					inst.sprite_index = Scr.scr_constant_get_sprite(inst, sprout)
					inst.downwards = downwards
					inst.wings = wings
					inst.s_sprout = sprout
					spawned_sprout = inst
		else:
			for inst in GM.with_list(GM.instance_create(x, y, A.obj_powerupsprout)):
				inst.sprite_index = Scr.scr_constant_get_sprite(inst, sprout)
				inst.downwards = downwards
				inst.wings = wings
				inst.s_sprout = sprout
				spawned_sprout = inst
		if spawned_sprout != null and _mp_pickup_id > 0:
			spawned_sprout.set("net_pickup_id", _mp_pickup_id)
			spawned_sprout.set("net_source_block", _mp_block_id)
			_mp_pickup_id = 0
	if PlayerRegistry.is_multi_player_active() and not _mp_show_empty:
		ready_v = 0.0
		return
	match G.apariencia:
		Scr.SMB:
			sprite_index = A.spr_SMB_empty_block
			image_speed = 0.0
			match G.bg_level:
				"snow":
					if G.modo_noche == 1.0:
						image_index = 4.0
					else:
						image_index = 3.0
				"castle":
					image_index = 2.0
				"mountain":
					if G.modo_noche == 1.0:
						image_index = 0.0
					else:
						image_index = 0.0
				"ghost":
					image_index = 1.0
				"underground":
					image_index = 1.0
				_:
					if G.modo_noche == 1.0:
						image_index = 1.0
					else:
						image_index = 0.0
		Scr.SMB3:
			sprite_index = A.spr_SMB3_empty_block
			image_speed = 0.0
			match G.bg_level:
				"snow":
					if G.modo_noche == 1.0:
						image_index = 3.0
					else:
						image_index = 0.0
				"castle":
					image_index = 2.0
				"ghost":
					image_index = 1.0
				"underground":
					image_index = 1.0
				"mountain":
					if G.modo_noche == 1.0:
						image_index = 2.0
					else:
						image_index = 0.0
				_:
					if G.modo_noche == 1.0:
						image_index = 1.0
					else:
						image_index = 0.0
		Scr.SMW:
			sprite_index = A.spr_qblock_empty
		Scr.NSMBU:
			sprite_index = A.spr_NSMBU_qblock_empty
			image_speed = 0.0
			match G.bg_level:
				"castle":
					image_index = 2.0
				"ghost":
					image_index = 1.0
				"underground":
					image_index = 1.0
				"mountain":
					if G.modo_noche == 1.0:
						image_index = 2.0
					else:
						image_index = 0.0
				_:
					if G.modo_noche == 1.0:
						image_index = 1.0
					else:
						image_index = 0.0


# from objects/obj_block/Other_10.gml
func _user_0() -> void:
	_mp_block_denied = false
	_mp_pickup_id = 0
	_mp_show_empty = true
	_mp_instigator_slot = GM.other.player_slot if GM.other is PlayerBase else -1
	if PlayerRegistry.is_multi_player_active() and PlayerRegistry.block_dispense_handler.is_valid():
		var res: Dictionary = PlayerRegistry.block_dispense_handler.call(self, GM.other)
		_mp_show_empty = bool(res.get("show_empty", true))
		_mp_pickup_id = int(res.get("pickup_id", 0))
		_mp_block_id = str(res.get("block_id", ""))
		if not bool(res.get("dispensed", true)):
			_mp_block_denied = true
			return
	if sprout == -1.0:
		for inst in GM.with_list(GM.instance_create(x, y, A.obj_blockcoin)):
			inst.downwards = downwards


# from objects/obj_block/Draw_0.gml
func _gm_draw() -> void:
	var anim
	if image_speed == 0.0:
		anim = image_index
	else:
		var lm = GM.instance_find(A.obj_levelmanager, 0)
		anim = lm.banim
	Scr.draw_sprite_custom_origin(self, sprite_index, anim, x, y, 8.0, 16.0, s_scalex, s_scaley, 0.0, GM.c_white, 1.0)
