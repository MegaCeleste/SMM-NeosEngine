# from objects/obj_door（第 7 批移植，已核对）
extends GMObject

var posx: float = 0.0
var posy: float = 0.0
var doorexit = null  ## obj_door_exit 实例（Create 里原版初值是数字 0）
var back = null
var time_blow: float = 0.0
var get_v: float = 0.0  # PORT: 原名 get（和 Object.get 撞名）；obj_door_exit 的 Alarm_0 也写它
var active_door_mario: GMObject = null
var active_player_slot: int = 0
var isolate_warp: bool = false


# from objects/obj_door/Create_0.gml
func _create() -> void:
	match G.apariencia:
		Scr.SMB:
			sprite_index = A.spr_SMB_door
		Scr.SMB3:
			sprite_index = A.spr_SMB3_door
		Scr.SMW:
			sprite_index = A.spr_door
		Scr.NSMBU:
			sprite_index = A.spr_NSMBU_door
	image_speed = 0.0
	posx = (x + 16.0)
	posy = y
	doorexit = 0.0  # PORT: 原版就是数字 0（不是 noone）；Alarm_2 在下一步就换成 obj_door_exit 实例，之前没人读它
	back = null  # GML: back = -4（第 15 条）
	time_blow = 0.0
	get_v = 0.0
	alarm[2] = 1.0


# from objects/obj_door/Step_0.gml
func _step() -> void:
	if get_v != 0.0 or not visible or not GM.instance_exists(A.obj_mario):
		return
	var triggering_player: PlayerBase = null
	for p: PlayerBase in PlayerRegistry.overlapping_players(bbox_left, bbox_top, bbox_right, bbox_bottom):
		if p.input_down(PlayerInputFrame.Action.UP) and p.state < 2.0 and p.inclown == 0.0 and y > (p.y + 10.0) and y < (p.y + 17.0) and p.x >= x and p.x <= (x + 16.0):
			triggering_player = p
			break
	if triggering_player != null:
		if PlayerRegistry.is_multi_player_active() and PlayerRegistry.warp_gate_handler.is_valid():
			var gate: Dictionary = PlayerRegistry.warp_gate_handler.call(
				triggering_player.player_slot, "door", "door_%d_%d" % [roundi(x), roundi(y)]
			)
			if not bool(gate.get("allowed", true)):
				return
		active_player_slot = triggering_player.player_slot
		isolate_warp = PlayerRegistry.is_multi_player_active()
		if not isolate_warp and GM.instance_exists(A.obj_levelmanager):
			time_blow = GM.instance_find(A.obj_levelmanager, 0).alarm[2]
			for inst in GM.with_list(A.obj_levelmanager):
				inst.alarm[2] = 0.0
		GM.audio_play_sound(Scr.scr_snd_door_open(self), 0.0, false)
		image_index = 0.0
		image_speed = 0.12
		G.session.push_active_player_slot(active_player_slot)
		active_door_mario = GM.instance_create(triggering_player.x, (y - 16.0), A.obj_doormario)
		G.session.pop_active_player_slot()
		if active_door_mario != null:
			active_door_mario.set("player_slot", active_player_slot)
			active_door_mario.set("direct", triggering_player.direct)
			active_door_mario.set("snow", triggering_player.snow)
			active_door_mario.set("helmet", triggering_player.helmet)
			active_door_mario.set("holding", triggering_player.holding)
		triggering_player.visible = false
		triggering_player.instance_destroy()
		if not isolate_warp and GM.instance_exists(A.obj_autoscroll):
			for inst in GM.with_list(A.obj_autoscroll):
				inst.hspeed = 0.0
		alarm[0] = 55.0


# from objects/obj_door/Alarm_0.gml
func _alarm_0() -> void:
	if is_instance_valid(active_door_mario) and not active_door_mario._destroyed:
		if not isolate_warp and GM.instance_exists(A.obj_levelmanager):
			for inst in GM.with_list(A.obj_levelmanager):
				inst.alarm[2] = self.time_blow
		for inst in GM.with_list(doorexit):
			inst.get_v = 1.0
			inst.alarm[3] = 40.0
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
		active_door_mario.instance_destroy()
		active_door_mario = null
		if not isolate_warp:
			for inst in GM.with_list(A.obj_levelmanager):
				inst.barrier = 1.0
				inst.alarm[6] = 2.0
			var _o: GMObject = GM.other
			GM.other = self
			for inst in GM.with_list(A.obj_persistent):
				inst.event_user(0)
			GM.other = _o
		alarm[1] = 15.0


# from objects/obj_door/Alarm_1.gml
func _alarm_1() -> void:
	if GM.instance_exists(doorexit):
		for inst in GM.with_list(doorexit):
			inst.image_index = 0.0
			match G.apariencia:
				Scr.SMB:
					inst.sprite_index = A.spr_SMB_door_close
				Scr.SMB3:
					inst.sprite_index = A.spr_SMB3_door_close
				Scr.SMW:
					inst.sprite_index = A.spr_door_close
				Scr.NSMBU:
					inst.sprite_index = A.spr_NSMBU_door_close
			inst.image_speed = 0.12


# from objects/obj_door/Alarm_2.gml
func _alarm_2() -> void:
	doorexit = GM.instance_create(posx, posy, A.obj_door_exit)
	doorexit.returndoor = self


# from objects/obj_door/Alarm_3.gml
func _alarm_3() -> void:
	get_v = 0.0


# from objects/obj_door/Other_7.gml
func _animation_end() -> void:
	if sprite_index == A.spr_door or sprite_index == A.spr_SMB3_door or sprite_index == A.spr_SMB_door or sprite_index == A.spr_NSMBU_door:
		image_speed = 0.0
		image_index = 2.0
	elif sprite_index == A.spr_door_close or sprite_index == A.spr_SMB3_door_close or sprite_index == A.spr_SMB_door_close or sprite_index == A.spr_NSMBU_door_close:
		match G.apariencia:
			Scr.SMB:
				sprite_index = A.spr_SMB_door
			Scr.SMB3:
				sprite_index = A.spr_SMB3_door
			Scr.SMW:
				sprite_index = A.spr_door
			Scr.NSMBU:
				sprite_index = A.spr_NSMBU_door
		image_speed = 0.0
		image_index = 0.0
		GM.audio_play_sound(Scr.scr_snd_door_close(self), 0.0, false)


# from objects/obj_door/Draw_0.gml
func _gm_draw() -> void:
	GM.draw_sprite(sprite_index, image_index, x, y)


func net_sync_enabled() -> bool:
	return true
