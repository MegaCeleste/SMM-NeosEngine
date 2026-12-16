extends "res://objects/core/obj_physicsparent.gd"

var sequence: float = 0.0
var modo_lava: float = 0.0
var wings: float = 0.0
var wings_anim: float = 0.0
var progresivo: float = 0.0
var sprite_wings: float = 0.0
var net_pickup_id: int = 0
var net_source_block: String = ""
var _mp_collected: bool = false


# from objects/obj_powerupparent/Create_0.gml
func _create() -> void:
	image_speed = 0.15
	sequence = 0.0
	swimming = 0.0
	modo_lava = 0.0
	direct = -1.0
	wings = 0.0
	wings_anim = 0.0
	paracaidas = 0.0
	progresivo = 0.0
	match G.apariencia:
		Scr.SMB:
			sprite_wings = A.spr_SMB_wings_16x16
		Scr.SMB3:
			sprite_wings = A.spr_SMB3_wings2
		Scr.SMW:
			sprite_wings = A.spr_wings_items
		Scr.NSMBU:
			sprite_wings = A.spr_NSMBU_wings_items
	alarm[10] = 4.0


# from objects/obj_powerupparent/Destroy_0.gml
func _destroy() -> void:
	if (
		not _mp_collected
		and net_pickup_id > 0
		and PlayerRegistry.is_multi_player_active()
		and PlayerRegistry.powerup_despawn_handler.is_valid()
	):
		PlayerRegistry.powerup_despawn_handler.call(self)
	if wings == 1.0:
		for inst in GM.with_list(GM.instance_create((x + 17.0), (y + 8.0), A.obj_wings_dead)):
			inst.set("direct", -1.0)
		for inst in GM.with_list(GM.instance_create((x - 3.0), (y + 8.0), A.obj_wings_dead)):
			inst.sprite_index = A.spr_wings_dead2
			inst.set("direct", -1.0)


# from objects/obj_powerupparent/Step_0.gml
func _step() -> void:
	if ThemeRegistry.float_physics() or (GM.instance_exists(A.obj_lava_water) and y > (GM.instance_find(A.obj_lava_water, 0).y + 16.0) and ThemeRegistry.has_water_surface()):
		swimming = 1.0
	else:
		swimming = 0.0
	if (GM.instance_exists(A.obj_lava_water) and y > GM.instance_find(A.obj_lava_water, 0).y and G.bg_level == "castle") or (GM.instance_exists(A.obj_lava_water) and y > GM.instance_find(A.obj_lava_water, 0).y and G.bg_level == "forest" and G.modo_noche == 1.0) or (GM.instance_exists(A.obj_lava_water) and y > GM.instance_find(A.obj_lava_water, 0).y and G.bg_level == "mountain" and G.modo_noche == 1.0):
		for inst in GM.with_list(GM.instance_create(x, y, A.obj_smoke)):
			inst.depth = -10.0
		instance_destroy()
	if progresivo == 1.0 and Scr.outside_view(self) == 0.0:  # !outside_view()，返回值只有 1/0
		if G.powerup == Scr.cs_small:
			for inst in GM.with_list(GM.instance_create(x, y, A.obj_mushroom)):
				inst.wings = wings
				inst.paracaidas = paracaidas
			instance_destroy()
	if (wings == 0.0 or paracaidas == 1.0) and object_index != A.obj_propellershroom:
		_user_3()
		_user_4()
	if paracaidas == 1.0:
		if x > (xstart + 16.0):
			if hspeed < -0.5:
				hspeed = -0.5
			else:
				hspeed -= 0.015
		elif x < (xstart - 16.0):
			if hspeed > 0.5:
				hspeed = 0.5
			else:
				hspeed += 0.015
		if gravity == 0.0:
			GM.instance_create((x + 8.0), y, A.obj_paracaidas_go)
			paracaidas = 0.0
			ystart = (y - 32.0)
			y += 1.0
			hspeed = 0.0
			alarm[10] = 10.0
	if wings == 1.0 and paracaidas == 0.0:
		if not GM.instance_exists(A.obj_deadmario):
			if G.apariencia == Scr.NSMBU:
				wings_anim += 0.5
			else:
				wings_anim += 0.12
		if y > (ystart + 16.0):
			if vspeed < -0.5:
				vspeed = -0.5
			else:
				vspeed -= 0.085
		elif y < (ystart - 16.0):
			if vspeed > 0.5:
				vspeed = 0.5
			else:
				vspeed += 0.085


# from objects/obj_powerupparent/Alarm_10.gml
func _alarm_10() -> void:
	if wings == 1.0 and paracaidas == 0.0:
		hspeed = (0.5 * direct)
		vspeed = -0.5
	elif paracaidas == 1.0:
		hspeed = -0.6


# from objects/obj_powerupparent/Collision_obj_blockparent.gml
func _collision_obj_blockparent(other: GMObject) -> void:
	if other.vspeed < 0.0 and other.y < (other.ystart - 2.0) and bbox_bottom < (other.yprevious + 5.0) and vspeed >= 0.0:
		if collision_rectangle(bbox_left, (bbox_top - 1.0), bbox_right, bbox_top, A.obj_solid, true, false) != null or collision_rectangle(bbox_left, (bbox_top - 1.0), bbox_right, bbox_top, A.obj_physicssolid, true, false) != null or collision_rectangle(bbox_left, (bbox_top - 1.0), bbox_right, bbox_top, A.obj_bullebill_base, true, false) != null or collision_rectangle(bbox_left, (bbox_top - 1.0), bbox_right, bbox_top, A.obj_onewaygate_bottom, true, false) != null:
			GM.instance_create(x, y, A.obj_smoke)
			instance_destroy()
		elif ThemeRegistry.float_physics():
			vspeed = -1.8
		else:
			vspeed = -3.0
	elif other.vspeed > 0.0 and bbox_top > (other.y + 15.0) and vspeed == 0.0 and gravity == 0.0:
		GM.instance_create(x, y, A.obj_smoke)
		instance_destroy()


func _can_mp_collect(other: GMObject) -> bool:
	if PlayerRegistry.is_multi_player_active():
		if other is PlayerBase and (other as PlayerBase)._has_active_transform():
			return false
		return true
	return not (GM.instance_exists(A.obj_mario_transform2) or GM.instance_exists(A.obj_frozenmario))


func _begin_mp_collect(other: GMObject) -> int:
	if not PlayerRegistry.is_multi_player_active():
		return -1
	var target_slot: int = (other as PlayerBase).player_slot if other is PlayerBase else 0
	G.session.push_active_player_slot(target_slot)
	return target_slot


func _notify_mp_powerup_collected(other: GMObject) -> void:
	_mp_collected = true
	if PlayerRegistry.is_multi_player_active() and PlayerRegistry.powerup_collect_handler.is_valid() and other is PlayerBase:
		PlayerRegistry.powerup_collect_handler.call(self, other as PlayerBase)


func _end_mp_collect(other: GMObject, pushed_slot: int, notify_collect: bool = true) -> void:
	if pushed_slot >= 0:
		for inst in GM.with_list(A.obj_mario_transform2):
			if int(inst.get("owner_slot")) == 0 and pushed_slot > 0:
				inst.set("owner_slot", pushed_slot)
		G.session.pop_active_player_slot()
	if notify_collect:
		_notify_mp_powerup_collected(other)


# from objects/obj_powerupparent/Collision_obj_mario.gml
func _collision_obj_mario(other: GMObject) -> void:
	var o = other
	if not _can_mp_collect(other):
		return
	var pushed_slot: int = _begin_mp_collect(other)
	if G.powerup == Scr.cs_small and (collision_rectangle(other.bbox_left, (other.bbox_top - 16.0), other.bbox_right, other.bbox_top, A.obj_solid, true, false) != null or collision_rectangle(other.bbox_left, (other.bbox_top - 16.0), other.bbox_right, other.bbox_top, A.obj_hurtsolid2, true, false) != null or collision_rectangle(other.bbox_left, (other.bbox_top - 16.0), other.bbox_right, other.bbox_top, A.obj_solidphy, true, false) != null or collision_rectangle(other.bbox_left, (other.bbox_top - 16.0), other.bbox_right, other.bbox_top, A.obj_bullebill_base, true, false) != null):
		if o.holding == 2.0 and (G.apariencia == Scr.SMW or G.apariencia == Scr.SMB2):
			o.isduck = 1.0
			o.isduckhold = 1.0
		else:
			o.isduck = 1.0
	var _o: GMObject = GM.other
	GM.other = self
	for inst in GM.with_list(GM.instance_create(x, y, A.obj_score)):
		inst.event_user(3)
	GM.other = _o
	if G.apariencia == Scr.NSMBU:
		for inst in GM.with_list(GM.instance_create((x + 8.0), y, A.obj_smoke)):
			inst.sprite_index = A.spr_NSMBU_effect_powerup
			inst.image_speed = 0.25
			inst.depth = -10.0
	if G.powerup != Scr.scr_sprite_get_constant(self, sprite_index):
		other.vspeed = 0.0
		other.gravity = 0.0
		if G.powerup == Scr.cs_small:
			if GM.instance_exists(A.obj_mario):
				for inst in GM.with_list(GM.instance_create(0.0, 0.0, A.obj_mario_transform2)):
					inst.set("c_powerup", 1.0)
					inst.set("sprite_powerup", sprite_index)
				if object_index == A.obj_superflower:
					GM.audio_stop_sound(A.snd_SMB_powerup_superflower)
					GM.audio_play_sound(A.snd_SMB_powerup_superflower, 0.0, false)
				elif object_index == A.obj_megamushroom:
					GM.audio_stop_sound(A.snd_SMB_powerup_supermushroom)
					GM.audio_play_sound(A.snd_SMB_powerup_supermushroom, 0.0, false)
				else:
					GM.audio_stop_sound(Scr.scr_snd_powerup(self))
					GM.audio_play_sound(Scr.scr_snd_powerup(self), 0.0, false)
		elif G.powerup == Scr.cs_hero:
			if GM.instance_exists(A.obj_mario):
				if GM.instance_exists(A.obj_cap_mario):
					for inst in GM.with_list(A.obj_cap_mario):
						inst.set("cap_invisible", 1.0)
						inst.visible = false
				for inst in GM.with_list(GM.instance_create(0.0, 0.0, A.obj_mario_transform2)):
					inst.set("c_powerup", 1.0)
					inst.set("cap", 2.0)
					inst.set("sprite_powerup", sprite_index)
				GM.audio_stop_sound(Scr.scr_snd_powerup(self))
				GM.audio_play_sound(Scr.scr_snd_powerup(self), 0.0, false)
		else:
			if G.powerup == Scr.cs_superball or G.powerup == Scr.cs_link:
				for inst in GM.with_list(A.obj_levelmanager):
					inst.mchange = 3.0
			if GM.instance_exists(A.obj_mario):
				for inst in GM.with_list(GM.instance_create(0.0, 0.0, A.obj_mario_transform2)):
					inst.set("c_powerup", 1.0)
					inst.set("sprite_powerup", sprite_index)
				if object_index == A.obj_megamushroom:
					GM.audio_stop_sound(A.snd_SMB_powerup_supermushroom)
					GM.audio_play_sound(A.snd_SMB_powerup_supermushroom, 0.0, false)
				else:
					GM.audio_stop_sound(Scr.scr_snd_powerup(self))
					GM.audio_play_sound(Scr.scr_snd_powerup(self), 0.0, false)
	elif G.apariencia == Scr.NSMBU:
		GM.audio_stop_sound(A.snd_NSMBU_powerup_second)
		GM.audio_play_sound(A.snd_NSMBU_powerup_second, 0.0, false)
	else:
		GM.audio_stop_sound(Scr.scr_snd_powerup(self))
		GM.audio_play_sound(Scr.scr_snd_powerup(self), 0.0, false)
	_end_mp_collect(other, pushed_slot, true)
	instance_destroy()


# from objects/obj_powerupparent/Other_13.gml
func _user_3() -> void:
	var col_one_left
	var col_one_right
	if (hspeed > 0.0 and collision_rectangle(bbox_right, (bbox_top + 1.0), (bbox_right + 1.0), (bbox_bottom - 4.0), A.obj_solid, false, false) != null) or (hspeed < 0.0 and collision_rectangle((bbox_left - 1.0), (bbox_top + 1.0), bbox_left, (bbox_bottom - 4.0), A.obj_solid, false, false) != null) or (hspeed > 0.0 and collision_rectangle(bbox_right, (bbox_top + 1.0), (bbox_right + 1.0), (bbox_bottom - 4.0), A.obj_solidphy, false, false) != null) or (hspeed < 0.0 and collision_rectangle((bbox_left - 1.0), (bbox_top + 1.0), bbox_left, (bbox_bottom - 4.0), A.obj_solidphy, false, false) != null) or (hspeed > 0.0 and collision_rectangle(bbox_right, (bbox_top + 1.0), (bbox_right + 1.0), (bbox_bottom - 4.0), A.obj_physicssolid, false, false) != null) or (hspeed < 0.0 and collision_rectangle((bbox_left - 1.0), (bbox_top + 1.0), bbox_left, (bbox_bottom - 4.0), A.obj_physicssolid, false, false) != null) or (hspeed > 0.0 and collision_rectangle(bbox_right, (bbox_top + 1.0), (bbox_right + 1.0), (bbox_bottom - 4.0), A.obj_bullebill_base, false, false) != null) or (hspeed < 0.0 and collision_rectangle((bbox_left - 1.0), (bbox_top + 1.0), bbox_left, (bbox_bottom - 4.0), A.obj_bullebill_base, false, false) != null) or (hspeed > 0.0 and collision_rectangle(bbox_right, (bbox_top + 1.0), (bbox_right + 1.0), (bbox_bottom - 4.0), A.obj_enemyparent_held, false, false) != null) or (hspeed < 0.0 and collision_rectangle((bbox_left - 1.0), (bbox_top + 1.0), bbox_left, (bbox_bottom - 4.0), A.obj_enemyparent_held, false, false) != null) or (hspeed > 0.0 and collision_rectangle(bbox_right, (bbox_top + 1.0), (bbox_right + 1.0), (bbox_bottom - 4.0), A.obj_onewaygate_left, false, false) != null) or (hspeed < 0.0 and collision_rectangle((bbox_left - 1.0), (bbox_top + 1.0), bbox_left, (bbox_bottom - 4.0), A.obj_onewaygate_right, false, false) != null):
		col_one_left = collision_rectangle(bbox_right, (bbox_top + 1.0), (bbox_right + 1.0), (bbox_bottom - 4.0), A.obj_onewaygate_left, false, false)
		col_one_right = collision_rectangle((bbox_left - 1.0), (bbox_top + 1.0), bbox_left, (bbox_bottom - 4.0), A.obj_onewaygate_right, false, false)
		var _o: GMObject = GM.other
		GM.other = self
		if hspeed > 0.0 and col_one_left != null:
			for inst in GM.with_list(col_one_left):
				inst.set("rot", 1.0)
				inst.event_user(0)
		if hspeed < 0.0 and col_one_right != null:
			for inst in GM.with_list(col_one_right):
				inst.set("rot", 1.0)
				inst.event_user(0)
		GM.other = _o
		if object_index == A.obj_fireflower or object_index == A.obj_superflower:
			hspeed = 0.0
		else:
			hspeed = (-hspeed)
		while collision_rectangle(bbox_right, (bbox_top + 4.0), bbox_right, (bbox_bottom - 4.0), A.obj_solid, true, false) != null:
			x -= 1.0
		while collision_rectangle(bbox_left, (bbox_top + 4.0), bbox_left, (bbox_bottom - 4.0), A.obj_solid, true, false) != null:
			x += 1.0
		while collision_rectangle(bbox_right, (bbox_top + 4.0), bbox_right, (bbox_bottom - 4.0), A.obj_physicssolid, true, false) != null:
			x -= 1.0
		while collision_rectangle(bbox_left, (bbox_top + 4.0), bbox_left, (bbox_bottom - 4.0), A.obj_physicssolid, true, false) != null:
			x += 1.0
		while collision_rectangle(bbox_right, (bbox_top + 4.0), bbox_right, (bbox_bottom - 4.0), A.obj_solidphy, true, false) != null:
			x -= 1.0
		while collision_rectangle(bbox_left, (bbox_top + 4.0), bbox_left, (bbox_bottom - 4.0), A.obj_solidphy, true, false) != null:
			x += 1.0
		while collision_rectangle(bbox_right, (bbox_top + 4.0), bbox_right, (bbox_bottom - 4.0), A.obj_bullebill_base, true, false) != null:
			x -= 1.0
		while collision_rectangle(bbox_left, (bbox_top + 4.0), bbox_left, (bbox_bottom - 4.0), A.obj_bullebill_base, true, false) != null:
			x += 1.0
		while collision_rectangle(bbox_right, (bbox_top + 4.0), bbox_right, (bbox_bottom - 4.0), A.obj_onewaygate_left, true, false) != null:
			x -= 1.0
		while collision_rectangle(bbox_left, (bbox_top + 4.0), bbox_left, (bbox_bottom - 4.0), A.obj_onewaygate_right, true, false) != null:
			x += 1.0


# from objects/obj_powerupparent/Draw_0.gml
func _gm_draw() -> void:
	GM.draw_sprite_ext(sprite_index, image_index, GM.gm_round(x), y, 1.0, 1.0, 0.0, GM.c_white, 1.0)
	if wings == 1.0:
		if G.apariencia > Scr.SMB3 or object_index == A.obj_megamushroom:
			GM.draw_sprite(int(sprite_wings), wings_anim, x, y)
		else:
			GM.draw_sprite(int(sprite_wings), wings_anim, (x + 8.0), y)
	if paracaidas == 1.0:
		if object_index == A.obj_megamushroom:
			GM.draw_sprite_ext(A.spr_paracaidas, G.apariencia, x, (y - 16.0), 1.0, 1.0, image_angle, GM.c_white, 1.0)
		else:
			GM.draw_sprite_ext(A.spr_paracaidas, G.apariencia, (x + 8.0), y, 1.0, 1.0, image_angle, GM.c_white, 1.0)


func net_sync_enabled() -> bool:
	return true
