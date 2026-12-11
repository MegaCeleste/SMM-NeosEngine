# from objects/obj_door_lock（第 7 批移植，已核对）
extends GMObject

var s_doorlock_anim: float = 0.0
var s_doorlock_unlock: float = 0.0
var s_doorlock_unlock_close: float = 0.0
var posx: float = 0.0
var posy: float = 0.0
var lock: float = 0.0
var doorexit = null  ## obj_door_lock_exit 实例（Create 里原版初值是数字 0）
var rotacion: float = 0.0
var rot: float = 0.0
var up: float = 0.0
var rot_angle: float = 0.0
var back = null
var get_v: float = 0.0  # PORT: 原名 get（和 Object.get 撞名）；obj_door_lock_exit 的 Alarm_0 也写它
var time_blow: float = 0.0
var active_door_mario: GMObject = null
var active_player_slot: int = 0
var isolate_warp: bool = false


# from objects/obj_door_lock/Create_0.gml
func _create() -> void:
	match G.apariencia:
		Scr.SMB:
			s_doorlock_anim = A.spr_SMB_doorlock_anim
			s_doorlock_unlock = A.spr_SMB_doorlock_unlock
			s_doorlock_unlock_close = A.spr_SMB_doorlock_unlock_close
		Scr.SMB3:
			s_doorlock_anim = A.spr_SMB3_doorlock_anim
			s_doorlock_unlock = A.spr_SMB3_doorlock_unlock
			s_doorlock_unlock_close = A.spr_SMB3_doorlock_unlock_close
		Scr.SMW:
			s_doorlock_anim = A.spr_doorlock_anim
			s_doorlock_unlock = A.spr_doorlock_unlock
			s_doorlock_unlock_close = A.spr_doorlock_unlock_close
		Scr.NSMBU:
			s_doorlock_anim = A.spr_NSMBU_doorlock_anim
			s_doorlock_unlock = A.spr_NSMBU_doorlock_unlock
			s_doorlock_unlock_close = A.spr_NSMBU_doorlock_unlock_close
	image_speed = 0.0
	image_index = 0.0
	posx = (x + 16.0)
	posy = y
	lock = 1.0
	doorexit = 0.0  # PORT: 原版就是数字 0（不是 noone）；Alarm_2 在下一步就换成实例，之前没人读它
	rotacion = 0.0
	rot = 0.0
	up = 0.0
	rot_angle = 0.0
	back = null  # GML: back = -4（第 15 条）
	get_v = 0.0
	time_blow = 0.0
	alarm[2] = 1.0


# from objects/obj_door_lock/Step_0.gml
func _step() -> void:
	if lock == 1.0:
		sprite_index = s_doorlock_anim
		image_index = 0.0
	elif sprite_index != s_doorlock_unlock_close and sprite_index != s_doorlock_anim:
		sprite_index = s_doorlock_unlock
	if rot == 1.0:
		if up == 0.0:
			if rotacion > (rot_angle - 5.0):
				rotacion -= 1.0
			else:
				up = 1.0
		if up == 1.0:
			if rotacion < (rot_angle + 5.0):
				rotacion += 1.0
			else:
				up = 2.0
		elif up == 2.0:
			if rotacion > rot_angle:
				rotacion -= 1.0
			else:
				up = 0.0
				rot = 0.0
	else:
		rotacion = rot_angle
	if get_v == 0.0 and visible and GM.instance_exists(A.obj_mario):
		if lock == 1.0 and PlayerRegistry.is_multi_player_active() and PlayerRegistry.warp_gate_handler.is_valid():
			var door_key: String = "door_lock_%d_%d" % [roundi(x), roundi(y)]
			for p: PlayerBase in PlayerRegistry.overlapping_players(bbox_left, bbox_top, bbox_right, bbox_bottom):
				if p.input_down(PlayerInputFrame.Action.UP) and p.player_state.keys == 0.0:
					var gate_chk: Dictionary = PlayerRegistry.warp_gate_handler.call(
						p.player_slot, "door_lock", door_key
					)
					if bool(gate_chk.get("already_unlocked", false)):
						lock = 0.0
						sprite_index = s_doorlock_unlock
						break
		var locked_tap_player: PlayerBase = null
		var unlock_player: PlayerBase = null
		var open_player: PlayerBase = null
		for p: PlayerBase in PlayerRegistry.overlapping_players(bbox_left, bbox_top, bbox_right, bbox_bottom):
			if not (y > (p.y + 10.0) and y < (p.y + 17.0) and p.x >= x and p.x <= (x + 16.0)):
				continue
			if lock == 1.0 and p.input_pressed(PlayerInputFrame.Action.UP) and p.player_state.keys == 0.0 and p.state < 2.0 and p.inclown == 0.0:
				locked_tap_player = p
				break
			elif lock == 1.0 and p.input_down(PlayerInputFrame.Action.UP) and p.player_state.keys > 0.0 and p.state != 2.0:
				unlock_player = p
				break
			elif lock == 0.0 and sprite_index == s_doorlock_unlock and p.input_down(PlayerInputFrame.Action.UP) and p.state != 2.0:
				open_player = p
				break
		if locked_tap_player != null:
			rot = 1.0
			if G.apariencia == Scr.NSMBU:
				if not GM.audio_is_playing(A.snd_NSMBU_doorlock):
					GM.audio_play_sound(A.snd_NSMBU_doorlock, 0.0, false)
			elif not GM.audio_is_playing(A.snd_oneway):
				GM.audio_play_sound(A.snd_oneway, 0.0, false)
		elif unlock_player != null:
			if PlayerRegistry.is_multi_player_active() and PlayerRegistry.warp_gate_handler.is_valid():
				var gate_u: Dictionary = PlayerRegistry.warp_gate_handler.call(
					unlock_player.player_slot, "door_lock", "door_lock_%d_%d" % [roundi(x), roundi(y)]
				)
				if not bool(gate_u.get("allowed", true)):
					return
			active_player_slot = unlock_player.player_slot
			isolate_warp = PlayerRegistry.is_multi_player_active()
			if not isolate_warp and GM.instance_exists(A.obj_levelmanager):
				time_blow = GM.instance_find(A.obj_levelmanager, 0).alarm[2]
				for inst in GM.with_list(A.obj_levelmanager):
					inst.alarm[2] = 0.0
			lock = 0.0
			if unlock_player.player_state.keys == 1.0:
				unlock_player.player_state.keys = 0.0
				if GM.instance_exists(A.obj_key_fallow):
					for inst in GM.with_list(A.obj_key_fallow):
						inst.instance_destroy()
			elif unlock_player.player_state.keys > 1.0:
				unlock_player.player_state.keys -= 1.0
				if GM.instance_exists(A.obj_key_fallow):
					for inst in GM.with_list(A.obj_key_fallow):
						inst.followers -= 1.0
			for inst in GM.with_list(GM.instance_create(x, y, A.obj_smoke)):
				if G.apariencia != Scr.SMW:
					inst.sprite_index = A.spr_SMB3_sparkles_door
				else:
					inst.sprite_index = A.spr_sparkles_door
				inst.image_speed = 0.3
				inst.depth = (self.depth - 1.0)
			for inst in GM.with_list(GM.instance_create(x, y, A.obj_smoke)):
				match G.apariencia:
					Scr.SMB:
						inst.sprite_index = A.spr_SMB_doorlock_anim_key
					Scr.SMB3:
						inst.sprite_index = A.spr_SMB3_doorlock_anim_key
					Scr.SMW:
						inst.sprite_index = A.spr_doorlock_anim_key
					Scr.NSMBU:
						inst.sprite_index = A.spr_NSMBU_doorlock_anim_key
				inst.image_speed = 0.3
				inst.depth = -10.0
			match G.apariencia:
				Scr.SMB:
					GM.audio_play_sound(A.snd_SMB3_doorlock_open, 0.0, false)
				Scr.SMB3:
					GM.audio_play_sound(A.snd_SMB3_doorlock_open, 0.0, false)
				Scr.SMW:
					GM.audio_play_sound(A.snd_doorlock_open, 0.0, false)
				Scr.NSMBU:
					GM.audio_play_sound(A.snd_NSMBU_doorlock_open, 0.0, false)
			image_index = 0.0
			image_speed = 0.3
			for inst in GM.with_list(doorexit):
				for inst2 in GM.with_list(GM.instance_create(inst.x, inst.y, A.obj_smoke)):
					if G.apariencia != Scr.SMW:
						inst2.sprite_index = A.spr_SMB3_sparkles_door
					else:
						inst2.sprite_index = A.spr_sparkles_door
					inst2.image_speed = 0.3
				inst.lock = 0.0
				inst.sprite_index = inst.s_doorlock_unlock
				inst.image_speed = 0.0
				inst.image_index = 0.0
			G.session.push_active_player_slot(active_player_slot)
			active_door_mario = GM.instance_create(unlock_player.x, (y - 16.0), A.obj_doormario)
			G.session.pop_active_player_slot()
			if active_door_mario != null:
				active_door_mario.set("player_slot", active_player_slot)
				active_door_mario.set("direct", unlock_player.direct)
				active_door_mario.set("snow", unlock_player.snow)
				active_door_mario.set("helmet", unlock_player.helmet)
				active_door_mario.set("holding", unlock_player.holding)
			unlock_player.visible = false
			unlock_player.instance_destroy()
			if not isolate_warp and GM.instance_exists(A.obj_autoscroll):
				for inst in GM.with_list(A.obj_autoscroll):
					inst.hspeed = 0.0
		elif open_player != null:
			if PlayerRegistry.is_multi_player_active() and PlayerRegistry.warp_gate_handler.is_valid():
				var gate_o: Dictionary = PlayerRegistry.warp_gate_handler.call(
					open_player.player_slot, "door_lock", "door_lock_%d_%d" % [roundi(x), roundi(y)]
				)
				if not bool(gate_o.get("allowed", true)):
					return
			active_player_slot = open_player.player_slot
			isolate_warp = PlayerRegistry.is_multi_player_active()
			if not isolate_warp and GM.instance_exists(A.obj_levelmanager):
				time_blow = GM.instance_find(A.obj_levelmanager, 0).alarm[2]
				for inst in GM.with_list(A.obj_levelmanager):
					inst.alarm[2] = 0.0
			GM.audio_play_sound(Scr.scr_snd_door_open(self), 0.0, false)
			image_index = 0.0
			image_speed = 0.12
			G.session.push_active_player_slot(active_player_slot)
			active_door_mario = GM.instance_create(open_player.x, (y - 16.0), A.obj_doormario)
			G.session.pop_active_player_slot()
			if active_door_mario != null:
				active_door_mario.set("player_slot", active_player_slot)
				active_door_mario.set("direct", open_player.direct)
				active_door_mario.set("snow", open_player.snow)
				active_door_mario.set("helmet", open_player.helmet)
				active_door_mario.set("holding", open_player.holding)
			open_player.visible = false
			open_player.instance_destroy()
			if not isolate_warp and GM.instance_exists(A.obj_autoscroll):
				for inst in GM.with_list(A.obj_autoscroll):
					inst.hspeed = 0.0
			alarm[0] = 55.0


# from objects/obj_door_lock/Alarm_0.gml
func _alarm_0() -> void:
	if is_instance_valid(active_door_mario) and not active_door_mario._destroyed:
		if not isolate_warp and GM.instance_exists(A.obj_levelmanager):
			for inst in GM.with_list(A.obj_levelmanager):
				inst.alarm[2] = self.time_blow
		for inst in GM.with_list(doorexit):
			inst.get_v = 1.0
			inst.alarm[4] = 40.0
		if not isolate_warp:
			for inst in GM.with_list(GM.instance_create((doorexit.x + 8.0), doorexit.y, A.obj_curtainin)):
				inst.fallow = 1.0
			if GM.instance_exists(A.obj_autoscroll):
				for inst in GM.with_list(A.obj_autoscroll):
					if self.doorexit.x < 192.0:
						inst.x = 192.0
					else:
						inst.x = self.doorexit.x
					inst.hspeed = inst.velocidad
		image_index = 0.0
		image_speed = 0.0
		G.session.push_active_player_slot(active_player_slot)
		var exit_mario: GMObject = GM.instance_create((doorexit.x + 8.0), (doorexit.y - 16.0), A.obj_doormario_exit)
		G.session.pop_active_player_slot()
		if exit_mario != null:
			exit_mario.set("player_slot", active_player_slot)
			exit_mario.set("direct", 1.0)
			exit_mario.set("helmet", active_door_mario.get("helmet"))
			exit_mario.set("holding", active_door_mario.get("holding"))
			exit_mario.set("myitem", active_door_mario.get("myitem"))
		if not isolate_warp:
			for inst in GM.with_list(A.obj_levelmanager):
				inst.barrier = 1.0
				inst.alarm[6] = 2.0
		active_door_mario.instance_destroy()
		active_door_mario = null
		if not isolate_warp:
			var _o: GMObject = GM.other
			GM.other = self
			for inst in GM.with_list(A.obj_persistent):
				inst.event_user(0)
			GM.other = _o
		alarm[1] = 15.0


# from objects/obj_door_lock/Alarm_1.gml
func _alarm_1() -> void:
	if GM.instance_exists(doorexit):
		for inst in GM.with_list(doorexit):
			inst.image_index = 0.0
			inst.sprite_index = inst.s_doorlock_unlock_close
			inst.image_speed = 0.12


# from objects/obj_door_lock/Alarm_2.gml
func _alarm_2() -> void:
	doorexit = GM.instance_create(posx, posy, A.obj_door_lock_exit)
	doorexit.returndoor = self


# from objects/obj_door_lock/Alarm_3.gml
func _alarm_3() -> void:
	GM.audio_play_sound(Scr.scr_snd_door_open(self), 0.0, false)
	image_speed = 0.12
	alarm[0] = 55.0


# from objects/obj_door_lock/Alarm_4.gml
func _alarm_4() -> void:
	get_v = 0.0


# from objects/obj_door_lock/Other_7.gml
func _animation_end() -> void:
	if sprite_index == s_doorlock_anim:
		sprite_index = s_doorlock_unlock
		image_index = 0.0
		image_speed = 0.0
		alarm[3] = 20.0
	elif sprite_index == s_doorlock_unlock:
		image_speed = 0.0
		image_index = 2.0
	elif sprite_index == s_doorlock_unlock_close:
		sprite_index = s_doorlock_unlock
		image_speed = 0.0
		image_index = 0.0
		GM.audio_play_sound(Scr.scr_snd_door_close(self), 0.0, false)


# from objects/obj_door_lock/Draw_0.gml
func _gm_draw() -> void:
	if sprite_index == s_doorlock_anim:
		GM.draw_sprite_ext(sprite_index, image_index, (x + 8.0), y, 1.0, 1.0, rotacion, GM.c_white, 1.0)
	else:
		GM.draw_sprite(sprite_index, image_index, x, y)


func net_sync_enabled() -> bool:
	return true
