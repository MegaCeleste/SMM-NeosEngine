class_name PlayerBase
extends GMObject

const InputAction = PlayerInputFrame.Action
const STOMP_SQUASH_DURATION: int = 9

enum ControllerProfile { CLASSIC, NSMBU }

const TransformVisual = preload("res://gameplay/player_transform_visual.gd")
const GROWTH_CEILING_TYPES: Array[int] = [
	A.obj_solid, A.obj_physicssolid, A.obj_solidphy, A.obj_hurtsolid2,
	A.obj_bullebill_base, A.obj_onewaygate_bottom,
]

## Slot zero preserves the legacy session bridge. Additional actors read their slot state.
var player_slot: int = 0
var player_state: PlayerState:
	get: return G.session.state_for_slot(player_slot)

var transform_visual: TransformVisual
var held_player: PlayerBase = null
var grabbed_by_player: PlayerBase = null
var swallowed_by_yoshi: GMObject = null
var grab_cooldown: int = 0
var stomp_squash_ticks: int = 0
var struggle_flips: int = 0
var struggle_last_dir: int = 0

var pmeter: Variant = null
var jumping: Variant = null  # Written by the spring collision event.
var canjump: float = 0.0
var invincible: float = 0.0
var disablecontrols: float = 0.0
var skidnow: Variant = null
var direct: Variant = null
var state: Variant = null
var jumpnow: float = 0.0
var hitpoint: float = 0.0
var isduck: float = 0.0
var isduckhold: float = 0.0
var holding: float = 0.0
var stompstyle: float = 0.0
var helice_fly: float = 0.0
var inclown: float = 0.0
var isup: float = 0.0
var isuphold: float = 0.0
var gp_limit: float = 0.0
var isflashing: float = 0.0
var blend_star: Variant = null
var link_transform: float = 0.0
var dash_atack: float = 0.0
var dash_cont: float = 0.0
var down_atack: float = 0.0
var down_cont: float = 0.0
var arrow: float = 0.0
var arrow_ready: Variant = null
var direct_turn: float = 0.0
var yview: Variant = null
var camera_jump: float = 0.0
var x_speed: float = 0.0
var boostme: float = 0.0
var flashAlpha: float = 0.0
var speed_cinta: float = 0.0
var helice_fly_temp: float = 0.0
var jump_loaded: float = 0.0
var airspin: float = 0.0
var airspin_count: float = 0.0
var groundpount: float = 0.0
var jump_type: Variant = null
var platform_m: float = 0.0
var canhang: float = 0.0
var canturn: float = 0.0
var enable_gravity: float = 0.0
var disablegrav: float = 0.0
var ygrav: float = 0.0
var mario_index: String = ""
var keys: float = 0.0
var shake: float = 0.0
var stuntime: float = 0.0
var snow: float = 0.0
var turning: float = 0.0
var fly_cap: float = 0.0
var modo_vuelo: float = 0.0
var canfly: float = 0.0
var fly_high: float = 0.0
var helmet: float = 0.0
var s_hen: float = 0.0
var isswim: float = 0.0
var new_swim: float = 0.0
var isswimhold: float = 0.0
var netsmack: float = 0.0
var iamkicking: float = 0.0
var isslip: float = 0.0
var isfloating: float = 0.0
var floatnow: float = 0.0
var powerupfly: float = 0.0
var walljump: float = 0.0
var squirrelpropel: float = 0.0
var arcon_slide: float = 0.0
var doublejump: float = 0.0
var squirrel_fly: float = 0.0
var firing: float = 0.0
var caped: float = 0.0
var wiggle: float = 0.0
var swimtype: float = 0.0
var noisy: float = 0.0
var statedelay: float = 0.0
var can_break_block: float = 0.0
var frog_jump: float = 0.0
var flag: Variant = null
var conveyor_first_col: Variant = null
var disable_doublejump: float = 0.0
var hspeedmax: Variant = null
var pow: HoldableBase = null
var pswitch: HoldableBase = null
var conveyor: GMObject = null
var player_on_conveyor: GMObject = null
var solid_col: GMObject = null
var solid_col_2: GMObject = null
var imdead: GMObject = null
var col_enemigos: EnemyBase = null
var enemigo: EnemyBase = null
var hold: GMObject = null
var nube: GMObject = null
var suelo_nieve: GMObject = null
var start_nieve: GMObject = null
var goal_nieve: GMObject = null
var c_nube: GMObject = null
var c_enemy: GMObject = null
var disablecontrol: Variant = null
var jumpnow_temp: Variant = null
var sprite_cond: Variant = null
var triple_jump: Variant = null
var triple_count: Variant = null

var groundpount_cancelled: float = 0.0
var time_groundpount: float = 0.0
var smoke_cinta: float = 0.0
var crouch_temp: float = 0.0
var slide: float = 0.0
var walljump_ex: float = 0.0
var skid_nsmbu: float = 0.0
var idle_start: float = 0.0
var triple_number: float = 0.0
var steps_count: float = 0.0
var step_inter: float = 0.0
var polvo: float = 0.0
var flip: float = 0.0
var flip_count: float = 0.0
var helice_temp: float = 0.0
var helice_cont: float = 0.0
var color: Array = []
var jump_number: Variant = null

var _last_drawn_pose: TransformVisual.Pose = TransformVisual.Pose.new()
var _growth_needs_headroom: bool = false


func _init() -> void:
	_has_actor_context = true


func _enter_actor_context() -> void:
	G.session.push_active_player_slot(player_slot)


func _exit_actor_context() -> void:
	G.session.pop_active_player_slot()


func set_player_slot(slot: int) -> void:
	player_slot = clampi(slot, 0, SessionState.PLAYER_SLOT_COUNT - 1)
	pmeter = player_state.pmeter
	_enter_actor_context()
	sprite_index = Scr.scr_NSMBU_idle(self, isswim) if _controller_profile() == ControllerProfile.NSMBU else Scr.scr_marioidle(self)
	PlayerMovement.apply_mask(self, isduck == 1.0, false)
	_exit_actor_context()


func _owned_star() -> GMObject:
	for inst: GMObject in GM.with_list(A.obj_invincibility):
		if int(inst.get("owner_slot")) == player_slot:
			return inst
	return null


func has_star() -> bool:
	return _owned_star() != null


func _owned_transform() -> GMObject:
	for inst: GMObject in GM.with_list(A.obj_mario_transform2):
		if int(inst.get("owner_slot")) == player_slot:
			return inst
	return null


func _has_active_transform() -> bool:
	return _owned_transform() != null


func _has_active_death() -> bool:
	for inst: GMObject in GM.with_list(A.obj_deadmario):
		if int(inst.get("owner_slot")) == player_slot:
			return true
	return false


# from objects/obj_mario/Create_0.gml
func _create() -> void:
	# / @description It's a me, Mario!
	sprite_index = Scr.scr_marioidle(self)
	pmeter = 0.0
	canjump = 1.0
	PlayerMovement.apply_mask(self, false, false, false)
	if G.powerup == Scr.cs_hero and (not GM.instance_exists(A.obj_cap_mario)):
		for inst in GM.with_list(GM.instance_create(x, y, A.obj_cap_mario)):
			inst.set("cap_invisible", 0.0)
			inst.visible = true
	if G.powerup == Scr.cs_pballoon and (not GM.instance_exists(A.obj_mario_pballon)):
		for inst in GM.with_list(GM.instance_create(x, (y + 20.0), A.obj_mario_pballon)):
			inst.visible = true
	var _lm: LevelManager = GM.instance_find(A.obj_levelmanager, 0) as LevelManager
	if GM.instance_exists(A.obj_levelmanager) and _lm.fallow_mario == 0.0 and (_lm.camlock == 0.0 or (_lm.camlock == 1.0 and _lm.y < 216.0)):
		for inst in GM.with_list(A.obj_levelmanager):
			inst.y = (y + 32.0)
	link_transform = 0.0
	dash_atack = 0.0
	dash_cont = 0.0
	down_atack = 0.0
	down_cont = 0.0
	arrow = 0.0
	arrow_ready = 0.0
	direct_turn = 1.0
	yview = (y + 32.0)
	camera_jump = 0.0
	x_speed = 0.0
	boostme = 0.0
	blend_star = GM.c_white
	flashAlpha = 1.0
	speed_cinta = 0.0
	helice_fly = 0.0
	helice_fly_temp = 0.0
	jump_loaded = 0.0
	airspin = 0.0
	airspin_count = 0.0
	groundpount = 0.0
	gp_limit = 0.0
	jump_type = 0.0
	platform_m = 0.0
	inclown = 0.0
	canhang = 0.0
	canturn = 0.0
	enable_gravity = 1.0
	disablegrav = 0.0
	ygrav = 1.0
	mario_index = "walk"
	keys = 0.0
	shake = 0.0
	stuntime = 0.0
	snow = 0.0
	# Mario's current state
	# 0: Stand, 1: Walk, 2: Jump, 3: Climb 4: Wall Climb/Jump
	state = 0.0
	# Mario's direction
	# -1: Left, 1: Right
	direct = 1.0
	# Whether Mario is holding something
	# 0: Nothing, 1: Overhead, 2: On Front 3: Can't Hold Stuff
	holding = 0.0
	turning = 0.0
	fly_cap = 0.0
	modo_vuelo = 0.0
	canfly = 0.0
	fly_high = 3.0
	helmet = 0.0
	# Variable jump state
	# 0: Can Jump, 1: Variable Jump, 2: No Variable Jump
	jumpnow = 0.0
	s_hen = 0.0
	# Is Mario skidding?
	skidnow = 0.0
	# Is Mario swimming?
	isswim = 0.0
	new_swim = 0.0
	isswimhold = 0.0
	# Is Mario ducking?
	isduck = 0.0
	isduckhold = 0.0
	isup = 0.0
	isuphold = 0.0
	# Is Mario invincible?
	# 0: Normal, 1: Invincible, -1: Phase through
	invincible = 0.0
	# Is Mario smacking a net?
	netsmack = 0.0
	# Is Mario kicking something?
	iamkicking = 0.0
	# Is Mario spin jumping?
	stompstyle = 0.0
	# Is Mario on a slippery surface?
	isslip = 0.0
	# Is Mario's controls disabled?
	disablecontrols = 0.0
	# Is carrot/bee Mario floating?
	isfloating = 0.0
	# Is the float sound effect playing?
	floatnow = 0.0
	# How much longer can bee/crown Mario fly/float?
	powerupfly = 0.0
	# Did Mario wall jump?
	walljump = 0.0
	# Did squirrel Mario propel upwards yet?
	squirrelpropel = 0.0
	arcon_slide = 0.0
	# Did Mario double jump?
	doublejump = 0.0
	squirrel_fly = 0.0
	# Is Mario firing a projectile?
	firing = 0.0
	caped = 0.0
	# Is leaf/tanooki Mario wiggling his tail?
	wiggle = 0.0
	# What direction is frog/penguin Mario swimming in?
	swimtype = 0.0
	noisy = 0.0
	# Is Mario flashing?
	isflashing = 0.0
	# How many consecutive stomps has Mario made?
	hitpoint = 0.0
	# State delay variable
	statedelay = 0.0
	# Can Mario break a block?
	can_break_block = 0.0
	frog_jump = 0.0
	flag = 0.0
	conveyor_first_col = false
	disable_doublejump = 0.0
	# Handles Mario's skid smoke
	alarm[5] = 8.0
	# Handles Mario's underwater bubbles
	alarm[9] = 24.0 + GM.random(96.0)
	if _controller_profile() == ControllerProfile.NSMBU:
		_initialize_nsmbu()


func _initialize_nsmbu() -> void:
	groundpount_cancelled = 0.0
	time_groundpount = 0.0
	smoke_cinta = 0.0
	direct_turn = 1.0
	crouch_temp = 0.0
	slide = 0.0
	jumpnow_temp = 0.0
	walljump_ex = 0.0
	isflashing = 0.0
	skid_nsmbu = 0.0
	idle_start = 0.0
	triple_jump = 0.0
	triple_count = 0.0
	triple_number = 33.0
	steps_count = 0.0
	step_inter = 0.0
	blend_star = GM.c_white
	flashAlpha = 1.0
	polvo = 0.0
	flip = 0.0
	flip_count = 0.0
	helice_temp = 0.0
	helice_cont = 0.0
	flag = 0.0
	disable_doublejump = 0.0
	GM.aset(color, 0, GM.make_colour_rgb(255.0, 255.0, 72.0))
	GM.aset(color, 1, GM.make_colour_rgb(254.0, 138.0, 139.0))
	GM.aset(color, 2, GM.make_colour_rgb(102.0, 245.0, 157.0))


# from objects/obj_mario/Destroy_0.gml
func _destroy() -> void:
	PlayerHolding.release_all_for(self)
	stop_player_sounds()
	if GM.instance_exists(A.obj_shake_mario):
		for inst in GM.with_list(A.obj_shake_mario):
			inst.instance_destroy()


# from objects/obj_mario/Step_0.gml
func _step() -> void:
	if transform_visual != null:
		return
	if grab_cooldown > 0:
		grab_cooldown -= 1
	if stomp_squash_ticks > 0:
		stomp_squash_ticks -= 1
	if grabbed_by_player != null:
		if not is_instance_valid(grabbed_by_player) or grabbed_by_player._destroyed:
			grabbed_by_player = null
		else:
			return
	if swallowed_by_yoshi != null:
		if not is_instance_valid(swallowed_by_yoshi) or swallowed_by_yoshi._destroyed:
			swallowed_by_yoshi = null
			visible = true
		else:
			return
	var nsmbu_profile: bool = _controller_profile() == ControllerProfile.NSMBU
	if not nsmbu_profile and G.pp != 0.0:
		return
	if nsmbu_profile:
		if flashAlpha > 0.0:
			flashAlpha -= 0.03
		PlayerMovement.update_surface(self, 5.0, PowerupRegistry.current().ignores_ice)
		if walljump == 0.0 and GM.audio_is_playing(A.snd_NSMBU_desllizarse_walljump):
			GM.audio_stop_sound(A.snd_NSMBU_desllizarse_walljump)
	else:
		PlayerMovement.update_surface(self, 3.0, false)
	if boostme > 0.0:
		boostme -= 1.0
		if absf(hspeed) < hspeedmax:
			boostme = 0.0
	_resolve_landing(nsmbu_profile)
	if int(state) == 3:
		step_climbing()
	elif isswim != 0.0:
		step_swimming()
	elif int(state) == 4 and not nsmbu_profile:
		step_wall_movement()
	else:
		step_land_movement()
	if nsmbu_profile:
		_finish_nsmbu_step()
	else:
		_finish_classic_step()
	if _growth_needs_headroom:
		_growth_needs_headroom = _growth_ceiling_blocked()
		if _growth_needs_headroom:
			isduck = 1.0
	if PlayerRegistry.is_multi_player_active():
		_step_multiplayer_player_interactions()
	if PlayerRegistry.is_multi_player_active() and PlayerRegistry.player_stomp_handler.is_valid():
		_check_multiplayer_player_stomp()


func _resolve_landing(nsmbu_profile: bool) -> void:
	if vspeed >= 0.0:
		var solidtop: GMObject = collision_rectangle(
			bbox_left, bbox_bottom, bbox_right, (bbox_bottom + vspeed), A.obj_solidtop, false, false
		)
		var solidphy: GMObject = collision_rectangle(
			bbox_left, bbox_bottom, bbox_right, (bbox_bottom + vspeed), A.obj_physicssolid, false, false
		)
		var b_drybones: GMObject = collision_rectangle(
			bbox_left, bbox_bottom, bbox_right, (bbox_bottom + vspeed), A.obj_lava_water_drybones, false, false
		)
		if solidtop != null and bbox_bottom < (solidtop.yprevious + 5.0) and (collision_rectangle(bbox_left, (bbox_top + 4.0), bbox_right, (solidtop.y - 1.0), A.obj_solid, true, false) == null):
			if not nsmbu_profile:
				if sprite_index == Scr.scr_mario_cap_fly_decender(self) and image_index == 2.0:
					apply_heavy_landing()
				if collision_rectangle(bbox_left, (bbox_bottom + 2.0), bbox_right, ((bbox_bottom + vspeed) + 2.0), A.obj_rockparent, false, false) != null or collision_rectangle(bbox_left, (bbox_bottom + 2.0), bbox_right, ((bbox_bottom + vspeed) + 2.0), A.obj_blockparent, false, false) != null or collision_rectangle(bbox_left, (bbox_bottom + 2.0), bbox_right, ((bbox_bottom + vspeed) + 2.0), A.obj_block_pow_hold, false, false) != null:
					if jumpnow != 0.0 and can_break_block == 0.0 and vspeed > 0.0:
						can_break_block = 1.0
					if can_break_block == 2.0:
						can_break_block = 0.0
				elif can_break_block == 2.0:
					can_break_block = 0.0
			y = (solidtop.y - 32.0)
			vspeed = 0.0
			gravity = 0.0
			reset_landing_state()
		if solidphy != null and bbox_bottom < (solidphy.yprevious + 5.0) and (collision_rectangle(bbox_left, (bbox_top + 4.0), bbox_right, (solidphy.y - 1.0), A.obj_solid, true, false) == null):
			if not nsmbu_profile and sprite_index == Scr.scr_mario_cap_fly_decender(self) and image_index == 2.0:
				apply_heavy_landing()
			y = (solidphy.y - 32.0)
			vspeed = 0.0
			gravity = 0.0
			reset_landing_state()
		if b_drybones != null and bbox_bottom < (b_drybones.yprevious + 5.0) and (collision_rectangle(bbox_left, (bbox_top + 4.0), bbox_right, (b_drybones.y - 1.0), A.obj_solid, true, false) == null) and _can_land_on_liquid_platform(nsmbu_profile):
			y = (b_drybones.y - 32.0)
			vspeed = 0.0
			gravity = 0.0
			reset_landing_state()
		if not nsmbu_profile:
			var solid_enemy: EnemyBase = collision_rectangle(
				bbox_left, bbox_bottom, bbox_right, (bbox_bottom + vspeed), A.obj_enemyparent, false, false
			) as EnemyBase
			if solid_enemy != null and ((G.powerup == PowerupDef.SMB2_CODE) and ((bbox_bottom < (solid_enemy.yprevious + 5.0)) and ((solid_enemy.stomp != 1.0) and ((solid_enemy.stomp != 2.0) and (solid_enemy.stomp != 5.0))))):
				y = ceilf((solid_enemy.bbox_top - 32.0) - solid_enemy.vspeed)
				vspeed = 0.0
				gravity = 0.0
				jumpnow = 0.0
				hitpoint = 0.0
	if stuntime > 0.0:
		stuntime -= 1.0
		if stuntime == 0.0:
			if nsmbu_profile:
				groundpount = 0.0
				disablecontrols = 0.0
			else:
				shake = 0.0
				disablecontrols = 0.0
				if GM.instance_exists(A.obj_shake_mario):
					GM.instance_destroy(A.obj_shake_mario)


func _can_land_on_liquid_platform(nsmbu_profile: bool) -> bool:
	if GM.instance_exists(A.obj_kuribo_drybones):
		return true
	if nsmbu_profile:
		return G.powerup == Scr.cs_penguin and slide == 1.0
	return (
		G.powerup == Scr.cs_frog
		and float(pmeter) > 5.0
		and holding == 2.0
	)


func _resolve_side_collisions(nsmbu_profile: bool) -> void:
	if collision_rectangle(bbox_right, (bbox_top + 4.0), (bbox_right + 1.0), (bbox_bottom - 1.0), A.obj_solid, true, false) != null:
		if hspeed > 0.0:
			hspeed = 0.0
		while collision_rectangle(bbox_right, (bbox_top + 4.0), bbox_right, (bbox_bottom - 1.0), A.obj_solid, true, false) != null and (collision_point(x, (bbox_top + 4.0), A.obj_solid, false, false) == null) and (nsmbu_profile or inclown != 2.0):
			x -= 1.0
		if collision_rectangle((bbox_left + 4.0), (bbox_top + 4.0), (bbox_right + 1.0), bbox_bottom, A.obj_pinchos, false, false) != null:
			take_contact_damage()
	elif collision_rectangle((bbox_left - 1.0), (bbox_top + 4.0), bbox_left, (bbox_bottom - 1.0), A.obj_solid, true, false) != null:
		if hspeed < 0.0:
			hspeed = 0.0
		while collision_rectangle(bbox_left, (bbox_top + 4.0), bbox_left, (bbox_bottom - 1.0), A.obj_solid, true, false) != null and (collision_point(x, (bbox_top + 4.0), A.obj_solid, false, false) == null) and (nsmbu_profile or inclown != 2.0):
			x += 1.0
		if collision_rectangle((bbox_left - 1.0), (bbox_top + 4.0), (bbox_right - 4.0), bbox_bottom, A.obj_pinchos, false, false) != null:
			take_contact_damage()
	if collision_rectangle(bbox_right, (bbox_top + 4.0), (bbox_right + 1.0), (bbox_bottom - 1.0), A.obj_physicssolid, true, false) != null:
		if hspeed > 0.0:
			hspeed = 0.0
		if (collision_rectangle((bbox_left - 1.0), (bbox_top + 4.0), bbox_left, (bbox_bottom - 1.0), A.obj_physicssolid, true, false) == null) and (collision_rectangle((bbox_left - 1.0), (bbox_top + 4.0), bbox_left, (bbox_bottom - 1.0), A.obj_solid, true, false) == null) and (collision_rectangle((bbox_left - 1.0), (bbox_top + 4.0), bbox_left, (bbox_bottom - 1.0), A.obj_bullebill_base, true, false) == null) and (nsmbu_profile or inclown != 2.0):
			while collision_rectangle(bbox_right, (bbox_top + 4.0), bbox_right, (bbox_bottom - 1.0), A.obj_physicssolid, true, false) != null and (collision_point(x, (bbox_top + 4.0), A.obj_physicssolid, false, false) == null):
				x -= 1.0
		if collision_rectangle((bbox_left + 4.0), (bbox_top + 4.0), (bbox_right + 1.0), bbox_bottom, A.obj_muncher, false, false) != null:
			take_contact_damage()
	elif collision_rectangle((bbox_left - 1.0), (bbox_top + 4.0), bbox_left, (bbox_bottom - 1.0), A.obj_physicssolid, true, false) != null:
		if hspeed < 0.0:
			hspeed = 0.0
		if (collision_rectangle(bbox_right, (bbox_top + 4.0), (bbox_right + 1.0), (bbox_bottom - 1.0), A.obj_physicssolid, true, false) == null) and (collision_rectangle(bbox_right, (bbox_top + 4.0), (bbox_right + 1.0), (bbox_bottom - 1.0), A.obj_solid, true, false) == null) and (collision_rectangle(bbox_right, (bbox_top + 4.0), (bbox_right + 1.0), (bbox_bottom - 1.0), A.obj_bullebill_base, true, false) == null) and (nsmbu_profile or inclown != 2.0):
			while collision_rectangle(bbox_left, (bbox_top + 4.0), (bbox_left + 1.0), (bbox_bottom - 1.0), A.obj_physicssolid, true, false) != null and (collision_point(x, (bbox_top + 4.0), A.obj_physicssolid, false, false) == null):
				x += 1.0
		if collision_rectangle((bbox_left - 1.0), (bbox_top + 4.0), (bbox_right - 4.0), bbox_bottom, A.obj_muncher, false, false) != null:
			take_contact_damage()
	if collision_rectangle(bbox_right, (bbox_top + 4.0), (bbox_right + 1.0), (bbox_bottom - 1.0), A.obj_bullebill_base, true, false) != null:
		if hspeed > 0.0:
			hspeed = 0.0
		if (collision_rectangle((bbox_left - 1.0), (bbox_top + 4.0), bbox_left, (bbox_bottom - 1.0), A.obj_physicssolid, true, false) == null) and (collision_rectangle((bbox_left - 1.0), (bbox_top + 4.0), bbox_left, (bbox_bottom - 1.0), A.obj_solid, true, false) == null) and (collision_rectangle((bbox_left - 1.0), (bbox_top + 4.0), bbox_left, (bbox_bottom - 1.0), A.obj_bullebill_base, true, false) == null) and (nsmbu_profile or inclown != 2.0):
			while collision_rectangle(bbox_right, (bbox_top + 4.0), bbox_right, (bbox_bottom - 1.0), A.obj_bullebill_base, true, false) != null and (collision_point(x, (bbox_top + 4.0), A.obj_bullebill_base, false, false) == null):
				x -= 1.0
	elif collision_rectangle((bbox_left - 1.0), (bbox_top + 4.0), bbox_left, (bbox_bottom - 1.0), A.obj_bullebill_base, true, false) != null:
		if hspeed < 0.0:
			hspeed = 0.0
		if (collision_rectangle(bbox_right, (bbox_top + 4.0), (bbox_right + 1.0), (bbox_bottom - 1.0), A.obj_physicssolid, true, false) == null) and (collision_rectangle(bbox_right, (bbox_top + 4.0), (bbox_right + 1.0), (bbox_bottom - 1.0), A.obj_solid, true, false) == null) and (collision_rectangle(bbox_right, (bbox_top + 4.0), (bbox_right + 1.0), (bbox_bottom - 1.0), A.obj_bullebill_base, true, false) == null) and (nsmbu_profile or inclown != 2.0):
			while collision_rectangle(bbox_left, (bbox_top + 4.0), bbox_left, (bbox_bottom - 1.0), A.obj_bullebill_base, true, false) != null and (collision_point(x, (bbox_top + 4.0), A.obj_solidphy, false, false) == null):
				x += 1.0


func _finish_classic_step() -> void:
	_resolve_side_collisions(false)
	var col_one_right: GMObject = collision_rectangle(
		(bbox_left - 1.0), (bbox_top + 4.0), bbox_left, (bbox_bottom - 1.0), A.obj_onewaygate_right, true, false
	)
	var col_one_left: GMObject = collision_rectangle(
		bbox_right, (bbox_top + 4.0), (bbox_right + 1.0), (bbox_bottom - 1.0), A.obj_onewaygate_left, true, false
	)
	if col_one_right != null:
		if hspeed < 0.0:
			hspeed = 0.0
			var _o1: GMObject = GM.other
			GM.other = self
			for inst in GM.with_list(col_one_right):
				inst.rot = 1.0
				inst.event_user(0)
			GM.other = _o1
		while collision_rectangle(bbox_left, (bbox_top + 4.0), bbox_left, (bbox_bottom - 1.0), A.obj_onewaygate_right, true, false) != null and (collision_point(x, (bbox_top + 4.0), A.obj_onewaygate_right, false, false) == null):
			x += 1.0
	if col_one_left != null:
		if hspeed > 0.0:
			hspeed = 0.0
			var _o2: GMObject = GM.other
			GM.other = self
			for inst in GM.with_list(col_one_left):
				inst.rot = 1.0
				inst.event_user(0)
			GM.other = _o2
		while collision_rectangle(bbox_right, (bbox_top + 4.0), bbox_right, (bbox_bottom - 1.0), A.obj_onewaygate_left, true, false) != null and (collision_point(x, (bbox_top + 4.0), A.obj_onewaygate_left, false, false) == null):
			x -= 1.0
	PlayerHolding.check_overhead(self)
	var one_2: GMObject = collision_rectangle(
		bbox_left, bbox_top, bbox_right, bbox_top, A.obj_onewaygate_bottom, true, false
	)
	if vspeed < 0.0 and (collision_rectangle(bbox_left, (bbox_top - 1.0), bbox_right, bbox_top, A.obj_solid, true, false) != null or collision_rectangle(bbox_left, (bbox_top - 1.0), bbox_right, bbox_top, A.obj_physicssolid, true, false) != null or collision_rectangle(bbox_left, (bbox_top - 1.0), bbox_right, bbox_top, A.obj_bullebill_base, true, false) != null or (pswitch != null and pswitch.held == 0.0 and (pswitch.y + 16.0) < bbox_top) or (one_2 != null and (bbox_top + 5.0) >= one_2.bbox_bottom)):
		var block_col: BlockBase = collision_rectangle(
			bbox_left, (bbox_top - 1.0), bbox_right, bbox_top + 4.0, A.obj_blockparent, false, false
		) as BlockBase
		var rock_parent: GMObject = collision_rectangle(
			bbox_left, (bbox_top - 2.0), bbox_right, bbox_top, A.obj_rockparent, true, false
		)
		if state > 1.0 and canjump == 1.0:
			while collision_rectangle(bbox_left, (bbox_top), bbox_right, (bbox_top), A.obj_solid, true, false) != null:
				y += 1.0
		vspeed = 0.0
		if helmet == 0.0 and (collision_rectangle(bbox_left, (bbox_top - 1.0), bbox_right, (bbox_bottom - 2.0), A.obj_pinchos, false, false) != null or collision_rectangle(bbox_left, (bbox_top - 1.0), bbox_right, (bbox_bottom - 2.0), A.obj_muncher, false, false) != null):
			take_contact_damage()
		var col_one_bottom: GMObject = collision_rectangle(
			bbox_left, (bbox_top - 2.0), bbox_right, bbox_top, A.obj_onewaygate_bottom, true, false
		)
		if col_one_bottom != null:
			var _o5: GMObject = GM.other
			GM.other = self
			for inst in GM.with_list(col_one_bottom):
				inst.rot = 1.0
				inst.event_user(0)
			GM.other = _o5
		elif not GM.audio_is_playing(Scr.scr_snd_bump(self)):
			GM.audio_stop_sound(Scr.scr_jump(self))
			GM.audio_play_sound(Scr.scr_snd_bump(self), 0.0, false)
		if GM.instance_exists(A.obj_helmet_spiny) and rock_parent != null and rock_parent.vspeed == 0.0:
			for inst in GM.with_list(rock_parent):
				inst.alarm[0] = 1.0
		if (GM.instance_exists(A.obj_helmet_spiny) or PowerupRegistry.current().break_on_contact) and block_col != null and block_col.vspeed == 0.0 and block_col.object_index != A.obj_onoffblock and block_col.object_index != A.obj_noteblock and block_col.object_index != A.obj_musicblock and block_col.object_index != A.obj_noteblock_s:
			for inst in GM.with_list(block_col):
				inst.alarm[2] = 1.0
		if block_col != null and block_col.vspeed == 0.0 and block_col.object_index == A.obj_flipblock and G.apariencia != Scr.SMW and (PowerupRegistry.current().classic_flip_blocks or GM.instance_exists(A.obj_helmet)):
			for inst in GM.with_list(block_col):
				inst.alarm[2] = 1.0
		elif block_col != null and block_col.object_index == A.obj_onoffblock and block_col.ready_v == 0.0:
			var _o6: GMObject = GM.other
			GM.other = self
			for inst in GM.with_list(block_col):
				inst.event_user(1)
			GM.other = _o6
		elif block_col != null and block_col.object_index == A.obj_block_gold and block_col.ready_v == 0.0:
			var _o7: GMObject = GM.other
			GM.other = self
			for inst in GM.with_list(block_col):
				if self.helmet == 0.0:
					inst.set("brick_helmet", GM.instance_create(GM.instance_find(A.obj_mario, 0).x, (GM.instance_find(A.obj_mario, 0).y + 8.0), A.obj_brickhelmet))
					inst.get("brick_helmet").set("limit_coins", (inst.get("limit_coins") + 100.0))
					for inst2 in GM.with_list(A.obj_mario):
						inst2.helmet = 1.0
					inst.instance_destroy()
				else:
					inst.set("ready_v", 1.0)
					inst.vspeed = -2.0
					inst.alarm[0] = 4.0
					inst.event_user(0)
			GM.other = _o7
		elif block_col != null and (not PowerupRegistry.current().break_on_contact or block_col.object_index == A.obj_noteblock or block_col.object_index == A.obj_musicblock or block_col.object_index == A.obj_noteblock_s):
			if block_col.ready_v == 0.0:
				var _o8: GMObject = GM.other
				GM.other = self
				for inst in GM.with_list(block_col):
					if inst.object_index != A.obj_noteblock and inst.object_index != A.obj_musicblock:
						inst.set("expand", 1.0)
					inst.set("ready_v", 1.0)
					inst.vspeed = -2.0
					if inst.object_index == A.obj_noteblock or inst.object_index == A.obj_musicblock or inst.object_index == A.obj_noteblock_s:
						inst.alarm[0] = 7.0
					else:
						inst.alarm[0] = 4.0
					inst.event_user(0)
				GM.other = _o8
		if noisy == 0.0 and state < 3.0 and vspeed < 0.0:
			jumpnow = 2.0
			GM.audio_stop_sound(Scr.scr_snd_bump(self))
			GM.audio_stop_sound(Scr.scr_jump(self))
			GM.audio_play_sound(Scr.scr_snd_bump(self), 0.0, false)
	if state < 3.0:
		if state != 2.0 and disablecontrols == 0.0:
			if PowerupRegistry.current().can_crouch and input_down(InputAction.DOWN) and (holding == 0.0 or holding == 3.0) and noisy == 0.0 and down_atack == 0.0 and dash_atack == 0.0 and arrow == 0.0:
				isduck = 1.0
				if G.powerup == Scr.cs_link and G.yoshi == 0.0 and (not GM.instance_exists(A.obj_shield_right)) and (not GM.instance_exists(A.obj_shield_left)):
					GM.audio_stop_sound(A.snd_SMB_link_guard)
					GM.audio_play_sound(A.snd_SMB_link_guard, 0.0, false)
					if direct == 1.0:
						GM.instance_create(x, y, A.obj_shield_right)
					else:
						GM.instance_create(x, y, A.obj_shield_left)
			elif PowerupRegistry.current().can_crouch and input_down(InputAction.DOWN) and holding == 2.0 and noisy == 0.0 and G.apariencia == Scr.SMW:
				isduck = 1.0
				isduckhold = 1.0
			elif input_down(InputAction.DOWN) and ((holding == 1.0) and ((noisy == 0.0) and (G.powerup == PowerupDef.SMB2_CODE))):
				isduck = 1.0
				isduckhold = 1.0
			elif PowerupRegistry.current().can_crouch and input_down(InputAction.DOWN) and (((holding == 0.0) or (holding == 3.0)) and ((noisy == 0.0) and ((G.apariencia == Scr.SMW) or (G.powerup == PowerupDef.SMB2_CODE)))):
				isduck = 1.0
			elif (not input_down(InputAction.DOWN)) and (collision_rectangle(bbox_left, (bbox_top - 6.0), bbox_right, bbox_top, A.obj_solid, true, false) != null or collision_rectangle(bbox_left, (bbox_top - 6.0), bbox_right, bbox_top, A.obj_physicssolid, true, false) != null or collision_rectangle(bbox_left, (bbox_top - 6.0), bbox_right, bbox_top, A.obj_bullebill_base, true, false) != null or collision_rectangle(bbox_left, (bbox_top - 16.0), bbox_right, bbox_top, A.obj_onewaygate_bottom, true, false) != null) and G.powerup != Scr.cs_small and G.powerup != Scr.cs_link and isduck == 1.0:
				isduck = 1.0
			else:
				isduck = 0.0
				isduckhold = 0.0
			if input_down(InputAction.UP) and holding < 3.0 and noisy == 0.0 and G.apariencia == Scr.SMW:
				isup = 1.0
				if holding == 2.0:
					isuphold = 1.0
			elif not input_down(InputAction.UP):
				isup = 0.0
				isuphold = 0.0
		elif state == 2.0 and disablecontrols == 0.0:
			if (not input_down(InputAction.DOWN)) and isduck == 1.0 and (collision_rectangle(bbox_left, (bbox_top - 6.0), bbox_right, bbox_top, A.obj_solid, true, false) == null) and (collision_rectangle(bbox_left, (bbox_top - 6.0), bbox_right, bbox_top, A.obj_bullebill_base, true, false) == null) and (collision_rectangle(bbox_left, (bbox_top - 12.0), bbox_right, bbox_top, A.obj_solidphy, true, false) == null) and (collision_rectangle(bbox_left, (bbox_top - 16.0), bbox_right, bbox_top, A.obj_onewaygate_bottom, true, false) == null) and vspeed > 0.0:
				isduck = 0.0
				isduckhold = 0.0
			elif isduck == 1.0 and holding == 2.0 and noisy == 0.0 and G.apariencia == Scr.SMW:
				isduckhold = 1.0
		if input_pressed(InputAction.RUN_GRAB) and GM.instance_exists(A.obj_levelmanager) and (GM.instance_find(A.obj_levelmanager, 0) as LevelManager).barrier == 0.0:
			alarm[10] = 1.0
	else:
		isduck = 0.0
	PlayerSwimming.enter_classic(self)
	match G.bg_level:
		"underwater":
			var _lm1: GMObject = GM.instance_find(A.obj_levelmanager, 0)
			if GM.instance_exists(A.obj_levelmanager) and _lm1.get("camlock") == 1.0:
				if y < (GM.camera_get_view_y(GM.view_get_camera(0)) - 16.0):
					y = (GM.camera_get_view_y(GM.view_get_camera(0)) - 16.0)
			elif y < -16.0:
				y = -16.0
		"castle":
			var _lm2: GMObject = GM.instance_find(A.obj_levelmanager, 0)
			if G.modo_noche == 1.0 and GM.instance_exists(A.obj_levelmanager) and _lm2.get("camlock") == 1.0:
				if y < (GM.camera_get_view_y(GM.view_get_camera(0)) - 16.0):
					y = (GM.camera_get_view_y(GM.view_get_camera(0)) - 16.0)
			elif y < -16.0:
				y = -16.0
		_:
			var _lm3: GMObject = GM.instance_find(A.obj_levelmanager, 0)
			if GM.instance_exists(A.obj_mario_pballon) and GM.instance_exists(A.obj_levelmanager) and _lm3.get("camlock") == 1.0:
				if GM.instance_find(A.obj_mario_pballon, 0).y < GM.camera_get_view_y(GM.view_get_camera(0)):
					for inst in GM.with_list(A.obj_mario_pballon):
						inst.y = GM.camera_get_view_y(GM.view_get_camera(0))
				# break (end of switch)
	if y < -96.0:
		y = -96.0
	elif ((bbox_top - 32.0) > GM.room_height) and not ThemeRegistry.current().ignore_bottom_boundary:
		if (G.powerup == PowerupDef.PIT_ESCAPE_CODE) and (doublejump != -1.0):
			doublejump = -1.0
			vspeed = -4.5
			y -= 8.0
			jumpnow = 1.0
			GM.audio_play_sound(A.snd_jump, 0.0, false)
			GM.audio_play_sound(A.snd_stomp, 0.0, false)
		else:
			for inst in GM.with_list(GM.instance_create(x, (GM.room_height - 32.0), A.obj_deadmario)):
				inst.visible = false
			instance_destroy()
	elif PlayerSwimming.touches_hazard(self):
		GM.instance_create(x, y, A.obj_deadmario)
		instance_destroy()
	PlayerSwimming.enter_after_hazard_checks(self)
	PlayerMovement.carry_on_conveyor(self, A.obj_mario)


func _finish_nsmbu_step() -> void:
	if new_swim == 0.0 and GM.audio_is_playing(A.snd_NSMBU_swim2):
		GM.audio_stop_sound(A.snd_NSMBU_swim2)
	_resolve_side_collisions(true)
	var col_one_right: GMObject = collision_rectangle(
		(bbox_left - 1.0), (bbox_top + 4.0), bbox_left, (bbox_bottom - 1.0), A.obj_onewaygate_right, true, false
	)
	var col_one_left: GMObject = collision_rectangle(
		bbox_right, (bbox_top + 4.0), (bbox_right + 1.0), (bbox_bottom - 1.0), A.obj_onewaygate_left, true, false
	)
	if col_one_right != null:
		if hspeed < 0.0:
			hspeed = 0.0
			var _o1: GMObject = GM.other
			GM.other = self
			for inst in GM.with_list(col_one_right):
				inst.rot = 1.0
				inst.event_user(0)
			GM.other = _o1
		while collision_rectangle(bbox_left, (bbox_top + 4.0), bbox_left, (bbox_bottom - 1.0), A.obj_onewaygate_right, true, false) != null and (collision_point(x, (bbox_top + 4.0), A.obj_onewaygate_right, false, false) == null):
			x += 1.0
	elif col_one_left != null:
		if hspeed > 0.0:
			hspeed = 0.0
			var _o2: GMObject = GM.other
			GM.other = self
			for inst in GM.with_list(col_one_left):
				inst.rot = 1.0
				inst.event_user(0)
			GM.other = _o2
		while collision_rectangle(bbox_right, (bbox_top + 4.0), bbox_right, (bbox_bottom - 1.0), A.obj_onewaygate_left, true, false) != null and (collision_point(x, (bbox_top + 4.0), A.obj_onewaygate_left, false, false) == null):
			x -= 1.0
	PlayerHolding.check_overhead(self)
	var one_2: GMObject = collision_rectangle(
		bbox_left, bbox_top, bbox_right, bbox_top, A.obj_onewaygate_bottom, true, false
	)
	# If moving upwards
	if vspeed < 0.0 and (collision_rectangle(bbox_left, (bbox_top - 1.0), bbox_right, bbox_top, A.obj_solid, true, false) != null or collision_rectangle(bbox_left, (bbox_top - 1.0), bbox_right, bbox_top, A.obj_physicssolid, true, false) != null or collision_rectangle(bbox_left, (bbox_top - 1.0), bbox_right, bbox_top, A.obj_bullebill_base, true, false) != null or (pswitch != null and pswitch.held == 0.0 and (pswitch.y + 16.0) < bbox_top) or (one_2 != null and (bbox_top + 5.0) >= one_2.bbox_bottom)):
		# Prevent the player from getting stuck on a ceiling when jumping/climbing
		if state > 1.0 and canjump == 1.0:
			while collision_rectangle(bbox_left, (bbox_top + 1.0), bbox_right, (bbox_top + 1.0), A.obj_solid, true, false) != null:
				y += 1.0
		vspeed = 0.0
		if helmet == 0.0 and (collision_rectangle(bbox_left, (bbox_top - 1.0), bbox_right, (bbox_bottom - 2.0), A.obj_pinchos, false, false) != null or collision_rectangle(bbox_left, (bbox_top - 1.0), bbox_right, (bbox_bottom - 2.0), A.obj_muncher, false, false) != null):
			take_contact_damage()
		var col_one_bottom: GMObject = collision_rectangle(
			bbox_left, (bbox_top - 2.0), bbox_right, bbox_top, A.obj_onewaygate_bottom, true, false
		)
		if col_one_bottom != null:
			var _o5: GMObject = GM.other
			GM.other = self
			for inst in GM.with_list(col_one_bottom):
				inst.rot = 1.0
				inst.event_user(0)
			GM.other = _o5
		elif not GM.audio_is_playing(Scr.scr_snd_bump(self)):
			GM.audio_stop_sound(Scr.scr_jump(self))
			GM.audio_play_sound(Scr.scr_snd_bump(self), 0.0, false)
		var block_col: BlockBase = collision_rectangle(
			bbox_left, (bbox_top - 2.0), bbox_right, bbox_top, A.obj_blockparent, false, false
		) as BlockBase
		var rock_parent: GMObject = collision_rectangle(
			bbox_left, (bbox_top - 2.0), bbox_right, bbox_top, A.obj_rockparent, true, false
		)
		if GM.instance_exists(A.obj_helmet_spiny) and rock_parent != null and rock_parent.vspeed == 0.0:
			for inst in GM.with_list(rock_parent):
				inst.alarm[0] = 1.0
		if (GM.instance_exists(A.obj_helmet_spiny) or PowerupRegistry.current().break_on_contact) and block_col != null and block_col.vspeed == 0.0 and block_col.object_index != A.obj_onoffblock and block_col.object_index != A.obj_noteblock and block_col.object_index != A.obj_musicblock and block_col.object_index != A.obj_noteblock_s:
			for inst in GM.with_list(block_col):
				inst.alarm[2] = 1.0
		if block_col != null and block_col.vspeed == 0.0 and block_col.object_index == A.obj_flipblock and G.apariencia != Scr.SMW and (PowerupRegistry.current().break_bricks or GM.instance_exists(A.obj_helmet)):
			for inst in GM.with_list(block_col):
				inst.alarm[2] = 1.0
		elif block_col != null and block_col.object_index == A.obj_onoffblock and block_col.ready_v == 0.0:
			var _o6: GMObject = GM.other
			GM.other = self
			for inst in GM.with_list(block_col):
				inst.event_user(1)
			GM.other = _o6
		elif block_col != null:
			if block_col.ready_v == 0.0:
				var _o7: GMObject = GM.other
				GM.other = self
				for inst in GM.with_list(block_col):
					if inst.object_index != A.obj_noteblock and inst.object_index != A.obj_musicblock:
						inst.set("expand", 1.0)
					inst.set("ready_v", 1.0)
					inst.vspeed = -2.0
					if inst.object_index == A.obj_noteblock or inst.object_index == A.obj_musicblock or inst.object_index == A.obj_noteblock_s:
						inst.alarm[0] = 7.0
					else:
						inst.alarm[0] = 4.0
					inst.event_user(0)
				GM.other = _o7
		# If penguin Mario is not swimming, and Mario is not climbing or wall climbing
		if noisy == 0.0 and state < 3.0 and vspeed < 0.0:
			# Stop variable jumping
			jumpnow = 2.0
			# Bump sound
			GM.audio_stop_sound(Scr.scr_snd_bump(self))
			GM.audio_stop_sound(Scr.scr_jump(self))
			GM.audio_play_sound(Scr.scr_snd_bump(self), 0.0, false)
	if state < 3.0:
		if state != 2.0 and disablecontrols == 0.0:
			if G.powerup == Scr.cs_penguin and isswim == 1.0:
				isduck = 0.0
			elif PowerupRegistry.current().can_crouch and input_down(InputAction.DOWN) and (holding == 0.0 or holding == 3.0) and noisy == 0.0:
				if gravity == 0.0 and isduck == 0.0:
					GM.audio_stop_sound(A.snd_NSMBU_duck)
					GM.audio_play_sound(A.snd_NSMBU_duck, 0.0, false)
				isduck = 1.0
			elif (not input_down(InputAction.DOWN)) and (collision_rectangle(bbox_left, (bbox_top - 6.0), bbox_right, bbox_top, A.obj_solid, true, false) != null or collision_rectangle(bbox_left, (bbox_top - 6.0), bbox_right, bbox_top, A.obj_bullebill_base, true, false) != null or collision_rectangle(bbox_left, (bbox_top - 12.0), bbox_right, bbox_top, A.obj_physicssolid, true, false) != null or collision_rectangle(bbox_left, (bbox_top - 16.0), bbox_right, bbox_top, A.obj_onewaygate_bottom, true, false) != null) and G.powerup != Scr.cs_small and isduck == 1.0:
				isduck = 1.0
			else:
				isduck = 0.0
		elif state == 2.0 and disablecontrols == 0.0:
			if (not input_down(InputAction.DOWN)) and isduck == 1.0 and (collision_rectangle(bbox_left, (bbox_top - 6.0), bbox_right, bbox_top, A.obj_solid, true, false) == null) and (collision_rectangle(bbox_left, (bbox_top - 6.0), bbox_right, bbox_top, A.obj_bullebill_base, true, false) == null) and (collision_rectangle(bbox_left, (bbox_top - 12.0), bbox_right, bbox_top, A.obj_physicssolid, true, false) == null) and (collision_rectangle(bbox_left, (bbox_top - 12.0), bbox_right, bbox_top, A.obj_solidphy, true, false) == null) and (collision_rectangle(bbox_left, (bbox_top - 16.0), bbox_right, bbox_top, A.obj_onewaygate_bottom, true, false) == null) and place_free(x, (y + 1.0)) and vspeed > 0.0:
				jump_type = 1.0
				sprite_index = Scr.scr_NSMBU_jump1(self)
				image_speed = 0.0
				image_index = 19.0
				isduck = 0.0
		if input_pressed(InputAction.RUN_GRAB) and GM.instance_exists(A.obj_levelmanager) and (GM.instance_find(A.obj_levelmanager, 0) as LevelManager).barrier == 0.0:
			alarm[10] = 1.0
	else:
		isduck = 0.0
	PlayerSwimming.enter_nsmbu(self)
	match G.bg_level:
		"underwater":
			var _lm1: GMObject = GM.instance_find(A.obj_levelmanager, 0)
			if GM.instance_exists(A.obj_levelmanager) and _lm1.get("camlock") == 1.0:
				if y < (GM.camera_get_view_y(GM.view_get_camera(0)) - 16.0):
					y = (GM.camera_get_view_y(GM.view_get_camera(0)) - 16.0)
			elif y < -16.0:
				y = -16.0
		"castle":
			var _lm2: GMObject = GM.instance_find(A.obj_levelmanager, 0)
			if G.modo_noche == 1.0 and GM.instance_exists(A.obj_levelmanager) and _lm2.get("camlock") == 1.0:
				if y < (GM.camera_get_view_y(GM.view_get_camera(0)) - 16.0):
					y = (GM.camera_get_view_y(GM.view_get_camera(0)) - 16.0)
			elif y < -16.0:
				y = -16.0
		_:
			var _lm3: GMObject = GM.instance_find(A.obj_levelmanager, 0)
			if GM.instance_exists(A.obj_mario_pballon) and GM.instance_exists(A.obj_levelmanager) and _lm3.get("camlock") == 1.0:
				if GM.instance_find(A.obj_mario_pballon, 0).y < GM.camera_get_view_y(GM.view_get_camera(0)):
					for inst in GM.with_list(A.obj_mario_pballon):
						inst.y = GM.camera_get_view_y(GM.view_get_camera(0))
				# break (end of switch)
	if y < -96.0:
		y = -96.0
	elif ((bbox_top - 32.0) > GM.room_height) and not ThemeRegistry.current().ignore_bottom_boundary:
		if (G.powerup == PowerupDef.PIT_ESCAPE_CODE) and (doublejump != -1.0):
			doublejump = -1.0
			vspeed = -4.5
			y -= 8.0
			jumpnow = 1.0
			GM.audio_play_sound(A.snd_jump, 0.0, false)
			GM.audio_play_sound(A.snd_stomp, 0.0, false)
		else:
			for inst in GM.with_list(GM.instance_create(x, (GM.room_height - 32.0), A.obj_deadmario)):
				inst.visible = false
			instance_destroy()
	elif PlayerSwimming.touches_hazard(self):
		var liquid: ThemeDef.Liquid = ThemeRegistry.current().liquid_at(ThemeRegistry.is_night())
		G.dead_type = 1.0 if liquid == ThemeDef.Liquid.POISON else 2.0
		GM.instance_create(x, y, A.obj_deadmario)
		instance_destroy()
	PlayerSwimming.enter_after_hazard_checks(self)
	PlayerMovement.carry_on_conveyor(self, A.obj_marioU)


# from objects/obj_mario/Step_2.gml
func _step_end() -> void:
	if transform_visual != null:
		return
	if PlayerRegistry.is_multi_player_active():
		_resolve_multiplayer_player_push()
	if _controller_profile() == ControllerProfile.NSMBU:
		_step_end_nsmbu()
	else:
		_step_end_classic()


func _step_end_classic() -> void:
	var spd_i: float
	# / @description Handles Mario's sprites
	if G.pp == 0.0:
		pmeter = player_state.pmeter
		if frog_jump != 0.0 and state != 1.0:
			frog_jump = 0.0
		if G.powerup == Scr.cs_frog and isswim == 1.0:
			isduck = 0.0
		if link_transform == 1.0:
			sprite_index = A.spr_SMB_link_transform
			image_speed = 0.15
			return
		if isduck == 0.0:
			PlayerMovement.apply_mask(self, false, false)
			if G.powerup == Scr.cs_fire or G.powerup == Scr.cs_superball or G.powerup == Scr.cs_hammer:
				if firing > 0.0:
					firing -= 1.0
			else:
				firing = 0.0
			if G.powerup == Scr.cs_racoon:
				if state == 2.0:
					if wiggle > 1.0:
						wiggle -= 1.0
					if wiggle > 12.0:
						image_index = 3.0
					elif wiggle > 8.0:
						image_index = 2.0
					elif wiggle > 4.0:
						image_index = 1.0
					elif wiggle > 1.0:
						image_index = 2.0
					elif wiggle == 1.0:
						image_index = 1.0
				else:
					wiggle = 0.0
			else:
				wiggle = 0.0
			if holding == 0.0:
				# Skid when moving and facing in opposite directions
				if state < 2.0 and pmeter > 5.0 and G.powerup != Scr.cs_frog and ((direct == 1.0 and hspeed < 0.0 and input_down(InputAction.RIGHT)) or (direct == -1.0 and hspeed > 0.0 and input_down(InputAction.LEFT))):
					sprite_index = Scr.scr_marioskid(self)
					image_speed = 0.0
					image_index = 0.0
					if skidnow == 0.0:
						skidnow = 1.0
						if G.apariencia != Scr.SMB:
							GM.audio_play_sound(Scr.scr_snd_skid(self), 1.0, true)
				elif state == 0.0:
					if caped > 0.0:
						if _has_active_transform():
							image_speed = 0.0
						else:
							image_speed = 0.3
						sprite_index = Scr.scr_mariowarp(self)
					elif firing > 0.0:
						image_speed = 0.0
						if firing < 6.0 and firing > 3.0:
							image_index = 1.0
						else:
							image_index = 0.0
							sprite_index = Scr.scr_marioshoot(self)
					elif _has_active_transform():
						if G.powerup != Scr.cs_frog and skidnow == 1.0:
							sprite_index = Scr.scr_marioskid(self)
							GM.audio_stop_sound(Scr.scr_snd_skid(self))
						elif _owned_transform().get("m_hspeed") != 0.0:
							sprite_index = Scr.scr_mariowalk(self)
						else:
							sprite_index = Scr.scr_marioidle(self)
					elif arrow > 0.0:
						sprite_index = A.spr_SMB_link_arrow_idle
						image_speed = 0.0
						image_index = (arrow - 1.0)
					elif G.powerup == Scr.cs_frog and isswim == 1.0:
						sprite_index = Scr.scr_marioswim_idle(self)
						image_speed = 0.15
					else:
						sprite_index = Scr.scr_marioidle(self)
						image_speed = 0.0
						if isup == 1.0:
							sprite_index = Scr.scr_marioup(self)
				elif state == 1.0:
					if caped > 0.0:
						if _has_active_transform():
							image_speed = 0.0
						else:
							image_speed = 0.3
						sprite_index = Scr.scr_mariowarp(self)
					elif firing > 0.0:
						image_speed = 0.0
						if firing < 6.0 and firing > 3.0:
							image_index = 1.0
						else:
							image_index = 0.0
							sprite_index = Scr.scr_marioshoot(self)
					elif _has_active_transform():
						if skidnow == 1.0:
							sprite_index = Scr.scr_marioskid(self)
							image_speed = 0.0
							image_index = 0.0
							GM.audio_stop_sound(Scr.scr_snd_skid(self))
						else:
							image_speed = 0.0
							if pmeter < 6.0:
								sprite_index = Scr.scr_mariowalk(self)
							elif G.apariencia == Scr.SMB:
								sprite_index = Scr.scr_mariowalk(self)
							else:
								sprite_index = Scr.scr_mariorun(self)
					elif G.powerup == Scr.cs_frog:
						if isswim == 1.0:
							sprite_index = Scr.scr_marioswim(self)
							if G.key_br == 1.0:
								image_speed = (0.1 + (0.1 * G.key_br))
							else:
								image_speed = (0.1 + (0.1 * float(input_down(InputAction.RUN_GRAB))))
						else:
							if frog_jump == 0.0:
								GM.audio_stop_sound(A.snd_SMB_smalljump)
								GM.audio_play_sound(A.snd_SMB_smalljump, 0.0, false)
								frog_jump = 1.0
							if frog_jump == 1.0 and image_index >= 3.75:
								frog_jump = 0.0
							sprite_index = Scr.scr_mariowalk(self)
							image_speed = absf(hspeed / 10.0)
					elif arrow > 0.0:
						sprite_index = Scr.scr_link_arrow_walk(self, arrow)
						image_speed = 0.15
					else:
						if absf(hspeed / 5.0) > 0.3:
							spd_i = 0.3
						else:
							spd_i = absf(hspeed / 5.0)
						image_speed = spd_i
						if pmeter < 6.0 or G.apariencia == Scr.SMB:
							sprite_index = Scr.scr_mariowalk(self)
						else:
							sprite_index = Scr.scr_mariorun(self)
				elif state == 2.0:
					if isswim == 1.0:
						if caped > 0.0:
							if _has_active_transform():
								image_speed = 0.0
							else:
								image_speed = 0.3
							sprite_index = Scr.scr_mariowarp(self)
						elif firing > 0.0:
							image_speed = 0.0
							if firing < 6.0 and firing > 3.0:
								image_index = 1.0
							else:
								image_index = 0.0
								sprite_index = Scr.scr_marioshoot(self)
						elif G.powerup == Scr.cs_frog:
							if swimtype == 0.0:
								if hspeed == 0.0:
									sprite_index = Scr.scr_marioswim_idle(self)
									image_speed = 0.15
								else:
									sprite_index = Scr.scr_marioswim(self)
									if G.key_br == 1.0:
										image_speed = (0.1 + (0.1 * G.key_br))
									else:
										image_speed = (0.1 + (0.1 * float(input_down(InputAction.RUN_GRAB))))
							elif swimtype == 1.0:
								if x != xprevious or y != yprevious:
									sprite_index = Scr.scr_marioswim2(self)
									if G.key_br == 1.0:
										image_speed = (0.1 + (0.1 * G.key_br))
									else:
										image_speed = (0.1 + (0.1 * float(input_down(InputAction.RUN_GRAB))))
								else:
									sprite_index = Scr.scr_marioswim_idle(self)
									image_speed = 0.15
							elif swimtype == 2.0:
								if x != xprevious or y != yprevious:
									sprite_index = Scr.scr_marioswim3(self)
									if G.key_br == 1.0:
										image_speed = (0.1 + (0.1 * G.key_br))
									else:
										image_speed = (0.1 + (0.1 * float(input_down(InputAction.RUN_GRAB))))
								else:
									sprite_index = Scr.scr_marioswim_idle(self)
									image_speed = 0.15
						elif noisy == 0.0:
							if G.powerup == Scr.cs_link and arrow > 0.0:
								if sprite_index == Scr.scr_link_arrow_swim(self, arrow):
									if image_index >= 2.85:
										sprite_index = Scr.scr_link_arrow_jump(self, arrow)
										image_index = 0.0
									else:
										image_speed = 0.15
								else:
									sprite_index = Scr.scr_link_arrow_jump(self, arrow)
									image_speed = 0.15
							elif sprite_index == Scr.scr_marioswim(self):
								if (G.powerup == Scr.cs_link and image_index >= 2.85) or (G.apariencia == Scr.SMB and image_index >= 4.75) or (G.apariencia != Scr.SMB and image_index >= 2.85):
									sprite_index = Scr.scr_marioswimhold(self)
									image_index = 0.0
								elif G.apariencia == Scr.SMB and G.powerup != Scr.cs_link:
									image_speed = 0.25
								else:
									image_speed = 0.15
							else:
								sprite_index = Scr.scr_marioswimhold(self)
								image_speed = 0.15
					elif stompstyle == 1.0:
						if _has_active_transform():
							image_speed = 0.0
						else:
							image_speed = 0.4
						sprite_index = Scr.scr_mariowarp(self)
					elif caped > 0.0:
						if _has_active_transform():
							image_speed = 0.0
						else:
							image_speed = 0.3
						sprite_index = Scr.scr_mariowarp(self)
					elif firing > 0.0:
						image_speed = 0.0
						if firing < 6.0 and firing > 3.0:
							image_index = 1.0
						else:
							image_index = 0.0
						sprite_index = Scr.scr_marioshoot(self)
					elif modo_vuelo == 1.0:
						if place_free(x, (y + 1.0)) and vspeed > 0.0:
							if sprite_index != Scr.scr_mario_cap_fly_acender(self) and sprite_index != Scr.scr_mario_cap_fly_decender(self) and sprite_index != Scr.scr_mario_cap_fly_acender_decender(self):
								sprite_index = Scr.scr_mario_cap_fly(self)
								image_speed = 0.2
						elif sprite_index != Scr.scr_mario_cap_fly_acender(self):
							sprite_index = Scr.scr_mario_cap_fly(self)
							image_speed = 0.0
					elif pmeter < 6.0:
						if (
							G.apariencia == Scr.SMB3
							and G.powerup != Scr.cs_frog
							and G.powerup != Scr.cs_small
							and has_star()
						):
							sprite_index = Scr.scr_mariojumpstar(self)
							image_speed = 0.4
						elif arrow > 0.0:
							sprite_index = Scr.scr_link_arrow_jump(self, arrow)
							image_speed = 0.0
							if vspeed > 0.0 or collision_rectangle(bbox_left, (bbox_top + 4.0), bbox_right, (bbox_bottom - 1.0), A.obj_bortice, false, false) != null:
								image_index = 1.0
							else:
								image_index = 0.0
						else:
							sprite_index = Scr.scr_mariojump(self)
							if G.powerup == Scr.cs_hen:
								image_speed = 0.2
							if G.powerup != Scr.cs_racoon:
								if vspeed > 0.0 or collision_rectangle(bbox_left, (bbox_top + 4.0), bbox_right, (bbox_bottom - 1.0), A.obj_bortice, false, false) != null:
									if G.powerup == Scr.cs_hen and (collision_rectangle(bbox_left, (bbox_top + 4.0), bbox_right, (bbox_bottom - 1.0), A.obj_bortice, false, false) == null) and jumpnow != 0.0 and s_hen == 1.0:
										GM.audio_play_sound(A.snd_SMB_hen_jump_fall, 0.0, false)
										s_hen = 0.0
										sprite_index = Scr.scr_mariodrop(self)
									elif G.apariencia == Scr.SMB and jumpnow == 0.0:
										sprite_index = Scr.scr_mariowalk(self)
										image_index = 0.0
									else:
										sprite_index = Scr.scr_mariodrop(self)
							elif wiggle == 0.0:
								image_speed = 0.0
								if (place_free(x, (y + 1.0)) and vspeed > 0.0) or collision_rectangle(bbox_left, (bbox_top + 4.0), bbox_right, (bbox_bottom - 1.0), A.obj_bortice, false, false) != null:
									image_index = 3.0
								else:
									image_index = 0.0
					elif G.apariencia == Scr.SMB3 and G.powerup != Scr.cs_small and G.powerup != Scr.cs_racoon and G.powerup != Scr.cs_frog and has_star():
						sprite_index = Scr.scr_mariojumpstar(self)
						image_speed = 0.4
					elif collision_rectangle(bbox_left, (bbox_top + 4.0), bbox_right, (bbox_bottom - 1.0), A.obj_bortice, false, false) != null:
						if G.apariencia == Scr.SMB and jumpnow == 0.0:
							sprite_index = Scr.scr_mariowalk(self)
							image_index = 0.0
						else:
							sprite_index = Scr.scr_mariodrop(self)
					else:
						if G.apariencia == Scr.SMB:
							if (place_free(x, (y + 1.0)) and vspeed > 0.0) or collision_rectangle(bbox_left, (bbox_top + 4.0), bbox_right, (bbox_bottom - 1.0), A.obj_bortice, false, false) != null:
								if G.powerup == Scr.cs_hen and (collision_rectangle(bbox_left, (bbox_top + 4.0), bbox_right, (bbox_bottom - 1.0), A.obj_bortice, false, false) == null) and jumpnow != 0.0 and s_hen == 1.0:
									GM.audio_play_sound(A.snd_SMB_hen_jump_fall, 0.0, false)
									s_hen = 0.0
									sprite_index = Scr.scr_mariodrop(self)
								else:
									sprite_index = Scr.scr_mariodrop(self)
							else:
								sprite_index = Scr.scr_mariojump(self)
								if G.powerup == Scr.cs_hen:
									image_speed = 0.2
						elif G.powerup == Scr.cs_frog:
							if (place_free(x, (y + 1.0)) and vspeed > 0.0) or collision_rectangle(bbox_left, (bbox_top + 4.0), bbox_right, (bbox_bottom - 1.0), A.obj_bortice, false, false) != null:
								sprite_index = Scr.scr_mariodrop(self)
							else:
								sprite_index = Scr.scr_mariojump(self)
						else:
							sprite_index = Scr.scr_mariorunjump(self)
						if G.powerup == Scr.cs_racoon:
							if wiggle == 0.0:
								image_speed = 0.0
								if (place_free(x, (y + 1.0)) and vspeed > 0.0) or collision_rectangle(bbox_left, (bbox_top + 4.0), bbox_right, (bbox_bottom - 1.0), A.obj_bortice, false, false) != null:
									image_index = 0.0
								else:
									image_index = 2.0
			else:
				if state == 0.0:
					if G.powerup == Scr.cs_frog and isswim == 1.0:
						sprite_index = Scr.scr_marioswim_hold_idle(self)
						image_speed = 0.15
					else:
						image_speed = 0.0
						image_index = 0.99
				if state == 1.0:
					if turning == 0.0:
						if absf(hspeed / 5.0) > 0.3:
							spd_i = 0.3
						else:
							spd_i = absf(hspeed / 5.0)
						image_speed = spd_i
					else:
						image_speed = 0.0
						image_index = 1.0
				if state == 2.0:
					if turning == 0.0:
						if G.powerup == Scr.cs_frog and isswim == 1.0:
							if swimtype == 0.0:
								if hspeed == 0.0:
									sprite_index = Scr.scr_marioswim_hold_idle(self)
									image_speed = 0.15
								else:
									sprite_index = Scr.scr_marioswimhold(self)
									if G.key_br == 1.0:
										image_speed = (0.1 + (0.1 * G.key_br))
									else:
										image_speed = (0.1 + (0.1 * float(input_down(InputAction.RUN_GRAB))))
							elif swimtype == 1.0:
								if x != xprevious or y != yprevious:
									sprite_index = Scr.scr_marioswimhold(self)
									if G.key_br == 1.0:
										image_speed = (0.1 + (0.1 * G.key_br))
									else:
										image_speed = (0.1 + (0.1 * float(input_down(InputAction.RUN_GRAB))))
								else:
									sprite_index = Scr.scr_marioswim_hold_idle(self)
									image_speed = 0.15
							elif swimtype == 2.0:
								if x != xprevious or y != yprevious:
									sprite_index = Scr.scr_marioswimhold(self)
									if G.key_br == 1.0:
										image_speed = (0.1 + (0.1 * G.key_br))
									else:
										image_speed = (0.1 + (0.1 * float(input_down(InputAction.RUN_GRAB))))
								else:
									sprite_index = Scr.scr_marioswim_hold_idle(self)
									image_speed = 0.15
						elif isswim == 1.0 and (holding == 2.0 or holding == 1.0):
							image_speed = 0.0
							if vspeed > 0.0:
								image_speed = 0.16
							else:
								image_index = 0.0
						elif holding == 2.0 and stompstyle == 1.0 and isswim == 0.0:
							image_speed = 0.4
						else:
							image_speed = 0.0
							if G.powerup == Scr.cs_link:
								if vspeed > 0.0 or collision_rectangle(bbox_left, (bbox_top + 4.0), bbox_right, (bbox_bottom - 1.0), A.obj_bortice, false, false) != null:
									image_index = 1.0
								else:
									image_index = 0.0
							elif G.powerup != Scr.cs_racoon:
								if G.powerup != Scr.cs_small and G.apariencia == Scr.SMB3:
									image_index = 2.0
								else:
									image_index = 1.0
							elif wiggle == 0.0:
								if vspeed > 0.0 or collision_rectangle(bbox_left, (bbox_top + 4.0), bbox_right, (bbox_bottom - 1.0), A.obj_bortice, false, false) != null:
									image_index = 2.0
								else:
									image_index = 1.0
					else:
						image_speed = 0.0
						image_index = 1.0
				if turning == 1.0:
					sprite_index = Scr.scr_mariowarp(self)
				elif holding == 2.0 and isswim == 1.0 and gravity != 0.0 and G.powerup == Scr.cs_link:
					sprite_index = A.spr_SMB_link_hold_swim
				elif holding == 2.0 and isswim == 1.0 and gravity != 0.0 and G.powerup != Scr.cs_frog:
					sprite_index = Scr.scr_marioswimhold(self)
				elif holding == 2.0 and stompstyle == 1.0 and isswim == 0.0:
					sprite_index = Scr.scr_mariowarp(self)
				elif holding == 1.0 or holding == 2.0:
					if G.apariencia == Scr.SMB3 and G.powerup == Scr.cs_racoon and vspeed != 0.0:
						sprite_index = Scr.scr_mariojumphold(self)
					elif G.powerup == Scr.cs_frog and isswim == 0.0:
						if pmeter > 5.0 and state < 2.0:
							sprite_index = Scr.scr_mariorun(self)
						else:
							sprite_index = Scr.scr_mariohold(self)
					elif G.powerup == Scr.cs_frog and isswim == 1.0 and state == 1.0:
						sprite_index = Scr.scr_marioswimhold(self)
					elif G.powerup == Scr.cs_link and state == 2.0:
						sprite_index = A.spr_SMB_link_hold_jump
					elif G.powerup != Scr.cs_frog:
						sprite_index = Scr.scr_mariohold(self)
					if isuphold == 1.0 and jumpnow == 0.0 and state == 0.0:
						sprite_index = Scr.scr_mariouphold(self)
			if state == 3.0:
				sprite_index = Scr.scr_marioclimb(self)
				if G.apariencia < Scr.SMW:
					if speed == 0.0:
						image_speed = 0.0
					else:
						image_speed = 0.15
				elif G.apariencia == Scr.SMW:
					if speed == 0.0:
						image_speed = 0.0
						image_index = 2.0
					else:
						image_speed = 0.25
						if image_index > 1.8:
							image_index = 0.0
			elif state == 4.0:
				sprite_index = Scr.scr_marioskid(self)
				if skidnow == 0.0 and G.apariencia != Scr.SMB:
					skidnow = 1.0
					GM.audio_play_sound(Scr.scr_snd_skid(self), 1.0, true)
			if (
				iamkicking == 1.0
				and stompstyle == 0.0
				and (G.apariencia != Scr.SMB or G.powerup == Scr.cs_link or G.powerup == PowerupDef.SMB2_CODE)
			):
				if G.powerup == Scr.cs_frog and isswim == 1.0:
					pass
				else:
					sprite_index = Scr.scr_mariokick(self)
		elif isduck == 1.0:
			PlayerMovement.apply_mask(self, true, false)
			if sprite_index != A.spr_SMB_link_shield:
				if input_down(InputAction.RIGHT) and (not input_down(InputAction.LEFT)) and disablecontrols == 0.0 and (G.apariencia != Scr.SMB or (G.apariencia == Scr.SMB and vspeed == 0.0) or (G.powerup == PowerupDef.SMB2_CODE)):
					direct = 1.0
				elif input_down(InputAction.LEFT) and (not input_down(InputAction.RIGHT)) and disablecontrols == 0.0 and (G.apariencia != Scr.SMB or (G.apariencia == Scr.SMB and vspeed == 0.0) or (G.powerup == PowerupDef.SMB2_CODE)):
					direct = -1.0
			if G.powerup == Scr.cs_racoon:
				if state == 2.0:
					if wiggle > 1.0:
						wiggle -= 1.0
					if wiggle > 12.0:
						image_index = 3.0
					elif wiggle > 8.0:
						image_index = 2.0
					elif wiggle > 4.0:
						image_index = 1.0
					elif wiggle > 1.0:
						image_index = 2.0
					elif wiggle == 1.0:
						image_index = 1.0
				else:
					wiggle = 0.0
			else:
				wiggle = 0.0
			if isduckhold == 1.0:
				sprite_index = Scr.scr_marioduckhold(self)
				if jump_loaded == 60.0:
					image_speed = 0.3
				else:
					image_speed = 0.0
					image_index = 0.0
			else:
				sprite_index = Scr.scr_marioduck(self)
				if wiggle == 0.0:
					if (place_free(x, (y + 1.0)) and vspeed > 0.0 and G.powerup == Scr.cs_racoon) or (collision_rectangle(bbox_left, (bbox_top + 4.0), bbox_right, (bbox_bottom - 1.0), A.obj_bortice, false, false) != null and G.powerup == Scr.cs_racoon):
						image_index = 2.0
					elif jump_loaded == 60.0:
						image_speed = 0.3
					else:
						image_speed = 0.0
						image_index = 0.0
		if sprite_index != Scr.scr_marioskid(self) and skidnow == 1.0 and (not _has_active_transform()):
			GM.audio_stop_sound(Scr.scr_snd_skid(self))
			skidnow = 0.0


func _step_end_nsmbu() -> void:
	var acrh: float
	var crh_f: float
	var wkhm: float
	pmeter = player_state.pmeter
	if airspin > 1.0 and (not _has_active_transform()):
		if airspin >= 11.7:
			airspin = 0.0
		else:
			airspin += 0.9
	if isswim == 0.0 and GM.audio_is_playing(A.snd_NSMBU_swim2):
		GM.audio_stop_sound(A.snd_NSMBU_swim2)
	if triple_jump > 0.0 and state == 2.0 and jumpnow == 0.0:
		triple_jump = 0.0
	_user_9()
	if iamkicking == 1.0 and stompstyle == 0.0 and isduck == 0.0:
		sprite_index = Scr.scr_NSMBU_kick(self, isswim)
		if image_index > (image_number - 1.0):
			if state == 2.0 and isswim == 0.0:
				sprite_index = Scr.scr_NSMBU_jump2(self)
				image_speed = 0.0
				image_index = 34.0
				jump_type = 2.0
			iamkicking = 0.0
		else:
			image_speed = 0.8
	elif isduck == 0.0:
		PlayerMovement.apply_mask(self, false, true)
		if G.powerup == Scr.cs_fire or G.powerup == Scr.cs_penguin:
			if firing > 0.0:
				firing -= 1.0
		else:
			firing = 0.0
		if holding == 0.0:
			if state < 2.0 and isswim == 0.0 and pmeter > 5.0 and ((direct == 1.0 and hspeed < 0.0 and input_down(InputAction.RIGHT)) or (direct == -1.0 and hspeed > 0.0 and input_down(InputAction.LEFT))):
				sprite_index = Scr.scr_NSMBU_skid(self)
				image_speed = 0.0
				if direct == 1.0:
					image_index = 1.0
				else:
					image_index = 0.0
				if skidnow == 0.0:
					skidnow = 1.0
					skid_nsmbu = 1.0
					GM.audio_play_sound(Scr.scr_snd_skid(self), 1.0, true)
			elif skidnow == 1.0 and state < 2.0 and direct == 1.0 and hspeed > 0.0 and input_down(InputAction.RIGHT):
				if sprite_index != Scr.scr_NSMBU_skid_right(self) and (not _has_active_transform()):
					image_index = 0.0
					GM.audio_stop_sound(Scr.scr_snd_skid(self))
				sprite_index = Scr.scr_NSMBU_skid_right(self)
				if image_index < 6.0:
					image_speed = 0.6
				else:
					sprite_index = Scr.scr_NSMBU_runmax(self)
					image_index = 0.0
					hspeed = 2.1
					if GM.instance_exists(A.obj_levelmanager):
						for inst in GM.with_list(A.obj_levelmanager):
							inst.pmeter = 6.0
					skidnow = 0.0
			elif skidnow == 1.0 and state < 2.0 and direct == -1.0 and hspeed < 0.0 and input_down(InputAction.LEFT):
				if sprite_index != Scr.scr_NSMBU_skid_left(self) and (not _has_active_transform()):
					image_index = 0.0
					GM.audio_stop_sound(Scr.scr_snd_skid(self))
				sprite_index = Scr.scr_NSMBU_skid_left(self)
				if image_index < 6.0:
					image_speed = 0.6
				else:
					sprite_index = Scr.scr_NSMBU_runmax(self)
					image_index = 0.0
					hspeed = -2.1
					if GM.instance_exists(A.obj_levelmanager):
						for inst in GM.with_list(A.obj_levelmanager):
							inst.pmeter = 6.0
					skidnow = 0.0
			elif state == 0.0:
				if inclown == 2.0:
					if isswim == 1.0:
						sprite_index = Scr.scr_NSMBU_swim_fall(self)
						image_speed = 0.5
					else:
						# animacion de claw mario caught
						sprite_index = Scr.scr_NSMBU_jump1(self)
						image_speed = 0.0
						image_index = 34.0
				elif stuntime > 0.0:
					sprite_index = Scr.scr_NSMBU_stun(self)
					image_speed = 0.4
				elif groundpount > 1.0:
					if groundpount > 6.0:
						if input_down(InputAction.DOWN):
							sprite_index = Scr.scr_NSMBU_crouch_idle(self)
							image_index = 0.0
							groundpount = 0.0
							disablecontrols = 0.0
						else:
							if sprite_index != Scr.scr_NSMBU_standup(self) and (not _has_active_transform()):
								image_index = 0.0
							sprite_index = Scr.scr_NSMBU_standup(self)
							if image_index < 14.0:
								image_speed = 0.6
							else:
								sprite_index = Scr.scr_NSMBU_idle(self, isswim)
								image_index = 0.0
								groundpount = 0.0
								disablecontrols = 0.0
					else:
						sprite_index = Scr.scr_NSMBU_groundpound_stop(self)
						image_speed = 0.0
						match G.powerup:
							Scr.cs_small:
								image_index = 0.0
							Scr.cs_big:
								image_index = 1.0
							Scr.cs_fire:
								image_index = 2.0
							Scr.cs_helice:
								image_index = 3.0
							Scr.cs_arcon:
								image_index = 4.0
							Scr.cs_penguin:
								image_index = 5.0
						if groundpount == 2.0:
							for inst in GM.with_list(GM.instance_create(x, y, A.obj_smoke)):
								inst.sprite_index = A.spr_NSMBU_smoke_groundpound
								inst.direct = 1.0
								inst.image_speed = 0.5
								inst.depth = -10.0
							for inst in GM.with_list(GM.instance_create(x, y, A.obj_smoke)):
								inst.sprite_index = A.spr_NSMBU_smoke_groundpound
								inst.direct = -1.0
								inst.image_speed = 0.5
								inst.depth = -10.0
							GM.audio_play_sound(A.snd_NSMBU_groundpount_stop, 0.0, false)
							groundpount = 3.0
						if not GM.instance_exists(A.obj_groundpount):
							if input_down(InputAction.DOWN):
								groundpount += 0.3
							else:
								groundpount += 1.0
				elif firing > 0.0:
					sprite_index = Scr.scr_marioshoot(self)
					if firing == 19.0:
						image_index = 0.0
					if image_index >= 13.0:
						firing = 0.0
					image_speed = 0.7
				elif isswim == 1.0:
					if G.powerup == Scr.cs_penguin:
						if sprite_index == A.spr_NSMBU_mario_penguin_swim:
							if image_index >= 15.5:
								sprite_index = A.spr_NSMBU_mario_penguin_swim_idle
								image_index = 0.0
							else:
								image_speed = 0.5
						else:
							sprite_index = A.spr_NSMBU_mario_penguin_swim_idle
							if hspeed == 0.0:
								image_speed = 0.5
							else:
								image_speed = 1.0
					elif new_swim == 1.0:
						sprite_index = Scr.scr_NSMBU_swim2(self)
						image_speed = 1.0
					elif sprite_index != Scr.scr_NSMBU_idle(self, isswim) and sprite_index != Scr.scr_NSMBU_ground_idle(self):
						sprite_index = Scr.scr_NSMBU_ground_idle(self)
						image_index = 0.0
					elif sprite_index == Scr.scr_NSMBU_ground_idle(self):
						if image_index >= 10.5:
							sprite_index = Scr.scr_NSMBU_idle(self, isswim)
							image_index = 0.0
						else:
							image_speed = 0.5
					else:
						sprite_index = Scr.scr_NSMBU_idle(self, isswim)
						image_speed = 0.5
				else:
					if flip > 6.0:
						if flip == 7.0:
							sprite_index = Scr.scr_NSMBU_flip_start(self)
							if image_index >= 4.5:
								flip = 8.0
							else:
								image_speed = 0.5
						else:
							sprite_index = Scr.scr_NSMBU_flip(self)
							image_speed = 0.3
					elif sprite_index == Scr.scr_NSMBU_ground_idle(self):
						if image_index >= 10.5:
							sprite_index = Scr.scr_NSMBU_idle(self, isswim)
						else:
							image_speed = 0.5
					elif sprite_index == Scr.scr_NSMBU_walkhome(self):
						if G.jugador == 0.0:
							wkhm = 9.0
						else:
							wkhm = 6.0
						if image_index >= wkhm:
							sprite_index = Scr.scr_NSMBU_idle(self, isswim)
						else:
							image_speed = 1.0
					elif sprite_index == Scr.scr_NSMBU_idle(self, isswim):
						sprite_index = Scr.scr_NSMBU_idle(self, isswim)
						image_speed = 0.3
					elif sprite_index == Scr.scr_NSMBU_acrouch(self):
						if G.jugador == 0.0:
							acrh = 10.0
						else:
							acrh = 6.0
						if image_index >= acrh:
							sprite_index = Scr.scr_NSMBU_idle(self, isswim)
							crouch_temp = 0.0
						else:
							image_speed = 1.0
					elif crouch_temp == 1.0:
						sprite_index = Scr.scr_NSMBU_acrouch(self)
						image_index = 0.0
					elif sprite_index == Scr.scr_NSMBU_walk(self, 0.0):
						sprite_index = Scr.scr_NSMBU_walkhome(self)
						image_index = 0.0
					else:
						if jumpnow_temp == 0.0:
							image_index = 5.0
						else:
							GM.audio_play_sound(A.snd_NSMBU_standup, 0.0, false)
							jumpnow_temp = 0.0
							image_index = 0.0
						sprite_index = Scr.scr_NSMBU_ground_idle(self)
					if isswim == 0.0 and inclown == 0.0 and G.powerup != Scr.cs_penguin and G.jugador == 0.0 and flip < 7.0:
						if flip < 6.0:
							flip += 0.01
						else:
							flip = 7.0
							image_index = 0.0
			elif state == 1.0:
				flip = 0.0
				jumpnow_temp = 0.0
				crouch_temp = 0.0
				if firing > 0.0:
					sprite_index = Scr.scr_marioshoot(self)
					if firing == 19.0:
						image_index = 0.0
					if image_index >= 9.0:
						firing = 0.0
					image_speed = 0.7
				elif isswim == 1.0:
					if G.powerup == Scr.cs_penguin:
						if sprite_index == A.spr_NSMBU_mario_penguin_swim:
							if image_index >= 15.5:
								sprite_index = A.spr_NSMBU_mario_penguin_swim_idle
								image_index = 0.0
							else:
								image_speed = 0.5
						else:
							sprite_index = A.spr_NSMBU_mario_penguin_swim_idle
							if hspeed == 0.0:
								image_speed = 0.5
							else:
								image_speed = 1.0
					elif new_swim == 1.0:
						sprite_index = Scr.scr_NSMBU_swim2(self)
						image_speed = 1.0
					else:
						sprite_index = Scr.scr_NSMBU_walk(self, isswim)
						image_speed = 0.5
				elif pmeter < 6.0:
					var star_boost: int = 1 if has_star() else 0
					if absf(hspeed) <= (1.4 + absf(float(star_boost))):
						if sprite_index == Scr.scr_NSMBU_skid_right(self) or sprite_index == Scr.scr_NSMBU_skid_left(self):
							if image_index < 6.0:
								image_speed = 0.5
							else:
								sprite_index = Scr.scr_NSMBU_walk(self, isswim)
								image_speed = 1.0
						else:
							sprite_index = Scr.scr_NSMBU_walk(self, isswim)
							if absf(hspeed) == (1.4 + absf(float(star_boost))):
								image_speed = (1.5 + (0.5 * snow))
							else:
								image_speed = (1.0 + (0.5 * snow))
					else:
						sprite_index = Scr.scr_NSMBU_run(self)
						image_speed = (1.0 + (0.5 * snow))
				else:
					if polvo < 5.0:
						polvo += 1.0
					else:
						if hspeed > 0.0:
							GM.instance_create((x - 20.0), (y + 18.0), A.obj_smoke_steps)
						elif hspeed < 0.0:
							GM.instance_create((x + 4.0), (y + 18.0), A.obj_smoke_steps)
						polvo = 0.0
					sprite_index = Scr.scr_NSMBU_runmax(self)
					image_speed = (0.8 + (0.2 * snow))
			elif state == 2.0:
				flip = 0.0
				crouch_temp = 0.0
				if isswim == 1.0:
					if noisy == 0.0:
						if G.powerup == Scr.cs_penguin:
							if firing > 0.0:
								sprite_index = A.spr_NSMBU_mario_penguin_swim_shoot
								if firing == 19.0:
									image_index = 0.0
								if image_index >= 11.0:
									firing = 0.0
								image_speed = 0.7
							elif sprite_index == A.spr_NSMBU_mario_penguin_swim:
								if image_index >= 15.5:
									sprite_index = A.spr_NSMBU_mario_penguin_swim_idle
									image_index = 0.0
								else:
									image_speed = 0.5
							else:
								sprite_index = A.spr_NSMBU_mario_penguin_swim_idle
								if hspeed == 0.0:
									image_speed = 0.5
								else:
									image_speed = 1.0
						elif firing > 0.0:
							sprite_index = Scr.scr_marioshoot(self)
							if firing == 19.0:
								image_index = 0.0
							if image_index >= 9.0:
								firing = 0.0
							image_speed = 0.7
						elif new_swim == 1.0:
							sprite_index = Scr.scr_NSMBU_swim2(self)
							image_speed = 1.0
						elif sprite_index == Scr.scr_NSMBU_swim(self):
							if image_index > (image_number - 1.0):
								sprite_index = Scr.scr_NSMBU_swim_fall(self)
								image_index = 0.0
							else:
								if image_speed > 0.5:
									image_speed -= 0.05
								else:
									image_speed = 0.5
								if input_down(InputAction.JUMP) and image_index > 7.0 and image_index < 8.0:
									new_swim = 1.0
									GM.audio_play_sound(A.snd_NSMBU_swim2, 1.0, true)
						else:
							sprite_index = Scr.scr_NSMBU_swim_fall(self)
							image_speed = 0.5
				elif helice_fly > 0.0 and helice_fly < 5.0:
					match helice_fly:
						1.0:
							if _has_active_transform():
								sprite_index = A.spr_NSMBU_mario_helice_transform
								image_speed = 0.0
								match G.powerup:
									Scr.cs_helice:
										image_index = 0.0
									Scr.cs_big:
										image_index = 1.0
							else:
								sprite_index = A.spr_NSMBU_mario_helice_fly
								if ThemeRegistry.low_gravity():
									image_speed = 0.6
								else:
									image_speed = 0.9
								if vspeed > 1.0 and fly_cap == 0.0:
									helice_fly = 2.0
						2.0:
							if _has_active_transform():
								sprite_index = A.spr_NSMBU_mario_helice_transform
								image_speed = 0.0
								match G.powerup:
									Scr.cs_helice:
										image_index = 2.0
									Scr.cs_big:
										image_index = 3.0
							elif sprite_index == A.spr_NSMBU_mario_helice_drill_spin:
								sprite_index = A.spr_NSMBU_mario_helice_drill_spin_end
								image_index = 0.0
							elif sprite_index == A.spr_NSMBU_mario_helice_drill_spin_end:
								if image_index >= 24.0:
									sprite_index = A.spr_NSMBU_mario_helice_fall
									image_index = 0.0
								image_speed = 1.0
							else:
								sprite_index = A.spr_NSMBU_mario_helice_fall
								image_speed = 0.8
						3.0:
							if _has_active_transform():
								sprite_index = A.spr_NSMBU_mario_helice_transform
								image_speed = 0.0
								match G.powerup:
									Scr.cs_helice:
										image_index = 0.0
									Scr.cs_big:
										image_index = 1.0
							else:
								sprite_index = A.spr_NSMBU_mario_helice_down_spin
								if image_index >= 22.5:
									if helice_fly_temp == 1.0:
										helice_fly_temp = 0.0
										helice_fly = 2.0
									else:
										helice_fly_temp += 1.0
								elif helice_fly_temp == 0.0:
									image_speed = 1.5
								else:
									image_speed = 1.0
						4.0:
							sprite_index = Scr.scr_NSMBU_drill_spin(self)
							image_speed = 1.0
				elif doublejump != 0.0 and G.powerup == Scr.cs_arcon:
					if doublejump == 1.0:
						sprite_index = A.spr_NSMBU_mario_arcon_doblejump
						if image_index >= 39.5:
							sprite_index = A.spr_NSMBU_mario_arcon_fly_d
							image_index = 0.0
							doublejump = 2.0
						else:
							image_speed = 0.5
					elif airspin == 1.0:
						if sprite_index != Scr.scr_NSMBU_airspin1(self) and (not _has_active_transform()):
							image_index = 0.0
						sprite_index = Scr.scr_NSMBU_airspin1(self)
						if not _has_active_transform():
							airspin_count += 0.7
						if airspin_count < 11.9:
							image_speed = 0.7
						else:
							image_index = 10.0
							airspin = 2.0
							airspin_count = 0.0
					else:
						sprite_index = A.spr_NSMBU_mario_arcon_fly_d
						image_speed = 0.5
				elif walljump == 1.0 and stompstyle == 0.0:
					if G.powerup == Scr.cs_arcon:
						image_speed = 0.25
						if direct == 1.0:
							sprite_index = A.spr_NSMBU_mario_arcon_wallslide_r
						else:
							sprite_index = A.spr_NSMBU_mario_arcon_wallslide_l
					else:
						sprite_index = Scr.scr_NSMBU_wall_slide(self)
						image_speed = 0.0
						if direct == 1.0:
							image_index = 0.0
						else:
							image_index = 1.0
				elif groundpount != 0.0:
					# Keep the classic ground-pound animation update for every active frame.
					if true:
						sprite_index = Scr.scr_NSMBU_groundpound(self)
						if image_index >= 10.2:
							if time_groundpount > 3.0:
								if groundpount_cancelled == 1.0:
									sprite_index = Scr.scr_NSMBU_groundpound_canceled(self)
									image_speed = 0.6
									image_index = 0.0
									groundpount = 0.0
									groundpount_cancelled = 0.0
									disablecontrols = 0.0
								else:
									image_speed = 0.0
									image_index = 10.2
									if groundpount != 2.0:
										groundpount = 2.0
										if not GM.instance_exists(A.obj_groundpount):
											GM.instance_create(x, (y + 20.0), A.obj_groundpount)
										vspeed = 1.0
								time_groundpount = 0.0
							else:
								time_groundpount += 1.0
								image_speed = 0.0
								image_index = 10.2
						else:
							image_speed = 0.8
				elif triple_jump > 1.0:
					if triple_jump == 2.0:
						if sprite_index != Scr.scr_NSMBU_triple_jump0(self) and sprite_index != Scr.scr_NSMBU_triple_jump1(self) and sprite_index != Scr.scr_NSMBU_triple_jump3(self) and sprite_index != Scr.scr_NSMBU_airspin1(self):
							var triple_2: float = GM.choose(1.0, 0.0, 1.0, 1.0, 0.0, 2.0)
							triple_number = 33.0
							image_index = 0.0
							match float(triple_2):
								0.0:
									sprite_index = Scr.scr_NSMBU_triple_jump0(self)
								1.0:
									sprite_index = Scr.scr_NSMBU_triple_jump1(self)
								2.0:
									sprite_index = Scr.scr_NSMBU_triple_jump3(self)
					else:
						if sprite_index != Scr.scr_NSMBU_triple_jump2(self) and sprite_index != Scr.scr_NSMBU_airspin1(self) and (not _has_active_transform()):
							sprite_index = Scr.scr_NSMBU_triple_jump2(self)
							image_index = 0.0
						triple_number = 35.0
					if image_index < triple_number:
						image_speed = 0.5
					else:
						image_speed = 0.0
						image_index = triple_number
					if airspin == 1.0:
						if image_speed == 0.0 and image_index == triple_number:
							sprite_index = Scr.scr_NSMBU_airspin1(self)
							image_index = 0.0
							image_speed = 0.7
						if not _has_active_transform():
							airspin_count += 0.7
						if airspin_count >= 11.9:
							if triple_jump == 2.0:
								if sprite_index == Scr.scr_NSMBU_airspin1(self):
									sprite_index = Scr.scr_NSMBU_triple_jump1(self)
									image_speed = 0.0
									image_index = triple_number
							elif sprite_index == Scr.scr_NSMBU_airspin1(self):
								sprite_index = Scr.scr_NSMBU_triple_jump2(self)
								image_index = triple_number
							airspin = 2.0
							airspin_count = 0.0
				elif has_star() and stompstyle == 0.0:
					sprite_index = Scr.scr_NSMBU_jump_star(self)
					image_speed = 1.0
					if airspin == 1.0:
						if not _has_active_transform():
							airspin_count += 0.7
						if airspin_count >= 11.9:
							airspin = 2.0
							airspin_count = 0.0
				elif airspin == 1.0:
					if sprite_index != Scr.scr_NSMBU_airspin1(self) and (not _has_active_transform()):
						image_index = 0.0
					sprite_index = Scr.scr_NSMBU_airspin1(self)
					if not _has_active_transform():
						airspin_count += 0.7
					if airspin_count < 11.9:
						image_speed = 0.7
					else:
						if vspeed < 0.0:
							image_index = 17.0
						elif vspeed > 0.0:
							image_index = 34.0
						sprite_index = Scr.scr_NSMBU_jump1(self)
						jump_type = 1.0
						image_speed = 0.0
						airspin = 2.0
						airspin_count = 0.0
				elif stompstyle == 1.0:
					if sprite_index != Scr.scr_NSMBU_spinjump(self) and (not _has_active_transform()):
						image_index = 0.0
					sprite_index = Scr.scr_NSMBU_spinjump(self)
					image_speed = 0.8
				elif firing > 0.0:
					sprite_index = Scr.scr_marioshoot(self)
					if firing == 19.0:
						image_index = 0.0
					if image_index >= 11.0:
						firing = 0.0
						sprite_index = Scr.scr_NSMBU_jump1(self)
						image_index = 27.0
					image_speed = 0.7
				elif sprite_index == Scr.scr_NSMBU_groundpound_canceled(self):
					if image_index >= 4.5:
						sprite_index = Scr.scr_NSMBU_jump2(self)
						image_speed = 0.0
						image_index = 34.5
						jump_type = 2.0
					else:
						image_speed = 0.3
				elif inclown == 1.0:
					sprite_index = Scr.scr_NSMBU_idle(self, isswim)
					image_speed = 0.3
				elif inclown == 0.0 and vspeed > 0.0 or collision_rectangle(bbox_left, (bbox_top + 4.0), bbox_right, (bbox_bottom - 1.0), A.obj_bortice, false, false) != null:
					if G.powerup == Scr.cs_arcon and input_down(InputAction.JUMP) and holding == 0.0 and stompstyle == 0.0 and airspin == 0.0 and walljump == 0.0 and isduck == 0.0 and vspeed > 0.0:
						# switch sprite_index（default 里 if 块末尾的 break 只是跳出 switch，后面没有语句，改写成 if/elif 等价）
						if sprite_index == A.spr_NSMBU_mario_arcon_fly_turn:
							if direct_turn == 1.0:
								if image_index <= 1.0:
									sprite_index = A.spr_NSMBU_mario_arcon_fly
									image_index = 0.0
								else:
									image_speed = -0.5
							elif image_index >= 15.5:
								sprite_index = A.spr_NSMBU_mario_arcon_fly
								image_index = 0.0
								direct = (-direct)
							else:
								image_speed = 0.5
						elif sprite_index == A.spr_NSMBU_mario_arcon_fly:
							image_speed = 0.5
						else:
							if sprite_index != Scr.scr_arcon_fly_start(self):
								image_index = 0.0
							sprite_index = Scr.scr_arcon_fly_start(self)
							if image_index >= 11.5:
								sprite_index = Scr.scr_arcon_fly(self)
								image_index = 0.0
							else:
								image_speed = 0.5
						jumpnow = 0.0
					elif sprite_index == A.spr_NSMBU_mario_arcon_fly or sprite_index == A.spr_NSMBU_mario_arcon_fly_start:
						sprite_index = A.spr_NSMBU_mario_arcon_fly_fall
						image_index = 0.0
					elif sprite_index == A.spr_NSMBU_mario_arcon_fly_fall:
						if image_index >= 17.5:
							image_speed = 0.0
							image_index = 17.5
						else:
							image_speed = 0.5
					else:
						if (jumpnow == 0.0 and jumpnow_temp == 0.0) or skidnow == 1.0:
							image_index = 23.0
							jumpnow_temp = 1.0
							jump_type = 1.0
						match float(jump_type):
							1.0:
								sprite_index = Scr.scr_NSMBU_jump1(self)
							2.0:
								sprite_index = Scr.scr_NSMBU_jump2(self)
							3.0:
								sprite_index = Scr.scr_NSMBU_jump3(self)
						if image_index >= 34.5:
							image_speed = 0.0
							image_index = 34.5
						else:
							image_speed = 0.5
				else:
					if jump_type == 0.0:
						jump_type = GM.choose(1.0, 2.0, 3.0)
					match float(jump_type):
						1.0:
							if sprite_index != Scr.scr_NSMBU_jump1(self) and (not _has_active_transform()):
								image_index = 0.0
							sprite_index = Scr.scr_NSMBU_jump1(self)
						2.0:
							if sprite_index != Scr.scr_NSMBU_jump2(self) and (not _has_active_transform()):
								image_index = 0.0
							sprite_index = Scr.scr_NSMBU_jump2(self)
						3.0:
							if sprite_index != Scr.scr_NSMBU_jump3(self) and (not _has_active_transform()):
								image_index = 0.0
							sprite_index = Scr.scr_NSMBU_jump3(self)
					if image_index >= 18.5:
						image_speed = 0.0
						image_index = 18.5
					else:
						image_speed = 0.5
		else:
			flip = 0.0
			crouch_temp = 0.0
			if state == 0.0:
				if isswim == 1.0:
					if sprite_index != Scr.scr_NSMBU_swim_hold(self) and (not _has_active_transform()):
						image_index = 0.0
					sprite_index = Scr.scr_NSMBU_swim_hold(self)
					image_speed = 0.5
				elif sprite_index != Scr.scr_NSMBU_hold(self) and sprite_index != Scr.scr_NSMBU_hold_ground(self):
					if sprite_index != Scr.scr_NSMBU_hold_jump(self) and sprite_index != Scr.scr_NSMBU_hold_spinjump(self):
						image_index = 7.0
					else:
						image_index = 0.0
						if gravity == 0.0:
							if not GM.audio_is_playing(A.snd_NSMBU_standup):
								GM.audio_play_sound(A.snd_NSMBU_standup, 0.0, false)
					sprite_index = Scr.scr_NSMBU_hold_ground(self)
				elif sprite_index == Scr.scr_NSMBU_hold_ground(self):
					if image_index >= 10.5:
						sprite_index = Scr.scr_NSMBU_hold(self)
					else:
						image_speed = 0.5
				else:
					if sprite_index != Scr.scr_NSMBU_hold(self):
						sprite_index = Scr.scr_NSMBU_hold(self)
						image_index = 0.0
					image_speed = 0.3
			if state == 1.0:
				flip = 0.0
				jumpnow_temp = 0.0
				if isswim == 1.0:
					if sprite_index != Scr.scr_NSMBU_swim_hold(self) and (not _has_active_transform()):
						image_index = 0.0
					sprite_index = Scr.scr_NSMBU_swim_hold(self)
					image_speed = 0.5
				else:
					if sprite_index != Scr.scr_NSMBU_walkhold(self) and (not _has_active_transform()):
						image_index = 0.0
					sprite_index = Scr.scr_NSMBU_walkhold(self)
					if pmeter < 6.0:
						if ThemeRegistry.is_night() and ThemeRegistry.current().night_slippery:
							if GM.eq(absf(hspeed), 1.4):
								image_speed = 1.5
							else:
								image_speed = 1.1
						elif GM.eq(absf(hspeed), 1.4):
							image_speed = 1.0
						else:
							image_speed = 0.6
					else:
						image_speed = 1.5
			if state == 2.0:
				if isswim == 1.0:
					if sprite_index != Scr.scr_NSMBU_swim_hold(self) and (not _has_active_transform()):
						image_index = 0.0
					sprite_index = Scr.scr_NSMBU_swim_hold(self)
					image_speed = 0.5
				elif G.powerup == Scr.cs_arcon and input_down(InputAction.JUMP) and stompstyle == 0.0 and airspin == 0.0 and walljump == 0.0 and isduck == 0.0 and vspeed > 0.0:
					if sprite_index == A.spr_NSMBU_mario_arcon_flyhold:
						image_speed = 0.5
					else:
						if sprite_index != Scr.scr_arcon_fly_start(self):
							image_index = 0.0
						sprite_index = Scr.scr_arcon_fly_start(self)
						if image_index >= 11.5:
							sprite_index = Scr.scr_arcon_fly(self)
							image_index = 0.0
						else:
							image_speed = 0.5
					jumpnow = 0.0
				elif helice_fly > 0.0 and helice_fly < 5.0:
					match helice_fly:
						1.0:
							if _has_active_transform():
								sprite_index = A.spr_NSMBU_mario_helice_transform
								image_speed = 0.0
								match G.powerup:
									Scr.cs_helice:
										image_index = 0.0
									Scr.cs_big:
										image_index = 1.0
							else:
								sprite_index = A.spr_NSMBU_mario_helice_hold_fly
								image_speed = 0.5
								if vspeed > 0.5 and fly_cap == 0.0:
									helice_fly = 2.0
						2.0:
							if _has_active_transform():
								sprite_index = A.spr_NSMBU_mario_helice_transform
								image_speed = 0.0
								match G.powerup:
									Scr.cs_helice:
										image_index = 2.0
									Scr.cs_big:
										image_index = 3.0
							else:
								if sprite_index != A.spr_NSMBU_mario_helice_fall_hold:
									image_index = 0.0
								sprite_index = A.spr_NSMBU_mario_helice_fall_hold
								image_speed = 1.0
						3.0:
							if _has_active_transform():
								sprite_index = A.spr_NSMBU_mario_helice_transform
								image_speed = 0.0
								match G.powerup:
									Scr.cs_helice:
										image_index = 0.0
									Scr.cs_big:
										image_index = 1.0
							else:
								sprite_index = A.spr_NSMBU_mario_helice_down_spin_hold
								if image_index >= 23.0:
									helice_fly = 2.0
								else:
									image_speed = 1.0
						4.0:
							sprite_index = Scr.scr_NSMBU_drill_spin(self)
							image_speed = 1.0
				elif airspin == 1.0:
					if sprite_index != Scr.scr_NSMBU_hold_airspin(self) and (not _has_active_transform()):
						image_index = 0.0
					sprite_index = Scr.scr_NSMBU_hold_airspin(self)
					if not _has_active_transform():
						airspin_count += 0.7
					if airspin_count < 11.9:
						image_speed = 0.7
					else:
						jump_type = 3.0
						sprite_index = Scr.scr_NSMBU_hold_jump(self)
						image_speed = 0.0
						image_index = 22.0
						airspin = 2.0
						airspin_count = 0.0
				elif stompstyle == 1.0:
					if sprite_index != Scr.scr_NSMBU_hold_spinjump(self) and (not _has_active_transform()):
						image_index = 0.0
					sprite_index = Scr.scr_NSMBU_hold_spinjump(self)
					image_speed = 0.7
				else:
					if sprite_index != Scr.scr_NSMBU_hold_jump(self) and (not _has_active_transform()):
						image_index = 0.0
					sprite_index = Scr.scr_NSMBU_hold_jump(self)
					if image_index < 22.0:
						image_speed = 0.6
					else:
						image_speed = 0.0
						image_index = 22.0
		if state == 3.0:
			flip = 0.0
			jumpnow_temp = 0.0
			crouch_temp = 0.0
			if sprite_index == Scr.scr_marioclimb(self):
				if speed == 0.0:
					image_speed = 0.0
					image_index = 0.0
					if GM.audio_is_playing(A.snd_NSMBU_vine_up):
						GM.audio_stop_sound(A.snd_NSMBU_vine_up)
				else:
					if input_down(InputAction.RUN_GRAB):
						image_speed = 0.6
					else:
						image_speed = 0.5
					if not GM.audio_is_playing(A.snd_NSMBU_vine_up):
						GM.audio_play_sound(A.snd_NSMBU_vine_up, 1.0, true)
			elif sprite_index == Scr.scr_NSMBU_marioclimb_start(self):
				if image_index >= 3.5:
					sprite_index = Scr.scr_marioclimb(self)
					image_index = 0.0
				else:
					image_speed = 0.5
			else:
				if G.powerup == Scr.cs_arcon:
					sprite_index = Scr.scr_marioclimb(self)
				else:
					sprite_index = Scr.scr_NSMBU_marioclimb_start(self)
				image_index = 0.0
	elif isduck == 1.0:
		flip = 0.0
		jumpnow_temp = 0.0
		PlayerMovement.apply_mask(self, true, true)
		if airspin == 1.0:
			if slide == 1.0:
				if sprite_index != A.spr_NSMBU_mario_penguin_slide_airspin and (not _has_active_transform()):
					image_index = 0.0
				sprite_index = A.spr_NSMBU_mario_penguin_slide_airspin
			else:
				if sprite_index != Scr.scr_NSMBU_spincrouch(self) and (not _has_active_transform()):
					image_index = 0.0
				sprite_index = Scr.scr_NSMBU_spincrouch(self)
			if not _has_active_transform():
				airspin_count += 0.7
			if airspin_count < 11.9:
				image_speed = 0.7
			else:
				if slide == 1.0:
					sprite_index = A.spr_NSMBU_mario_penguin_slide_jump
				else:
					sprite_index = Scr.scr_NSMBU_crouch_jump(self)
				image_index = 22.0
				image_speed = 0.5
				airspin = 2.0
				airspin_count = 0.0
		elif state == 2.0:
			if slide == 1.0:
				if sprite_index != A.spr_NSMBU_mario_penguin_slide_jump and (not _has_active_transform()):
					image_index = 0.0
				sprite_index = A.spr_NSMBU_mario_penguin_slide_jump
				if image_index < 33.0:
					image_speed = 0.5
				else:
					image_speed = 0.0
					image_index = 33.0
			else:
				if sprite_index != Scr.scr_NSMBU_crouch_jump(self) and (not _has_active_transform()):
					image_index = 0.0
				sprite_index = Scr.scr_NSMBU_crouch_jump(self)
				if image_index < 25.0:
					image_speed = 0.5
				else:
					image_speed = 0.0
					image_index = 25.0
		else:
			if slide == 1.0:
				if sprite_index == A.spr_NSMBU_mario_penguin_slide or sprite_index == A.spr_NSMBU_mario_penguin_slide_jump:
					sprite_index = A.spr_NSMBU_mario_penguin_slide
					image_speed = 0.5
				else:
					sprite_index = A.spr_NSMBU_mario_penguin_slide_start
					if image_index >= 5.5:
						sprite_index = A.spr_NSMBU_mario_penguin_slide
						image_index = 0.0
					else:
						image_speed = 0.5
			elif sprite_index == Scr.scr_NSMBU_crouch_jump(self):
				sprite_index = Scr.scr_NSMBU_crouch_fall(self)
				image_index = 0.0
			elif sprite_index == Scr.scr_NSMBU_crouch_fall(self):
				if G.jugador == 0.0:
					crh_f = 7.0
				else:
					crh_f = 9.0
				if image_index < crh_f:
					image_speed = 0.5
				else:
					sprite_index = Scr.scr_NSMBU_crouch_idle(self)
					image_index = 0.0
					image_speed = 0.5
			elif sprite_index == Scr.scr_NSMBU_crouch_idle(self):
				image_speed = 0.5
			elif sprite_index == Scr.scr_NSMBU_crouch(self):
				if image_index >= 2.5:
					sprite_index = Scr.scr_NSMBU_crouch_idle(self)
				else:
					image_speed = 0.5
			elif sprite_index == Scr.scr_NSMBU_acrouch(self):
				if image_index <= 1.0:
					sprite_index = Scr.scr_NSMBU_crouch_idle(self)
				else:
					image_speed = -1.0
			else:
				sprite_index = Scr.scr_NSMBU_crouch(self)
				image_index = 0.0
				crouch_temp = 1.0
			if input_down(InputAction.RIGHT) and (not input_down(InputAction.LEFT)) and disablecontrols == 0.0:
				direct = 1.0
			elif input_down(InputAction.LEFT) and (not input_down(InputAction.RIGHT)) and disablecontrols == 0.0:
				direct = -1.0
	if (sprite_index != Scr.scr_NSMBU_skid(self) and sprite_index != Scr.scr_NSMBU_skid_right(self) and sprite_index != Scr.scr_NSMBU_skid_left(self) and skidnow == 1.0 and (not _has_active_transform())) or (state > 1.0 and skidnow == 1.0):
		GM.audio_stop_sound(Scr.scr_snd_skid(self))
		skidnow = 0.0
	if GM.audio_is_playing(Scr.scr_snd_skid(self)) and skidnow == 0.0:
		GM.audio_stop_sound(Scr.scr_snd_skid(self))
	if sprite_index != Scr.scr_marioclimb(self) and sprite_index != Scr.scr_NSMBU_marioclimb_start(self) and GM.audio_is_playing(A.snd_NSMBU_vine_up) and (not _has_active_transform()):
		GM.audio_stop_sound(A.snd_NSMBU_vine_up)
		skidnow = 0.0


# from objects/obj_mario/Alarm_0.gml
func _alarm_0() -> void:
	# / @description camera_jump holding variable
	camera_jump = 0.0


# from objects/obj_mario/Alarm_1.gml
func _alarm_1() -> void:
	PlayerDamage.begin_flash(self)


# from objects/obj_mario/Alarm_2.gml
func _alarm_2() -> void:
	PlayerDamage.end_flash(self)


# from objects/obj_mario/Alarm_3.gml
func _alarm_3() -> void:
	PlayerDamage.end_protection(self)


# from objects/obj_mario/Alarm_4.gml
func _alarm_4() -> void:
	if _controller_profile() == ControllerProfile.NSMBU:
		walljump_ex = 0.0
		return
	# / @description End Mario's net smack
	netsmack = 0.0
	can_break_block = 2.0


# from objects/obj_mario/Alarm_5.gml
func _alarm_5() -> void:
	# / @description Create Mario's skid smoke
	if skidnow == 1.0 and G.apariencia != Scr.SMB:
		if (direct == 1.0 and state != 4.0) or (direct == -1.0 and state == 4.0):
			for inst in GM.with_list(GM.instance_create((x + 1.0), (y + 24.0), A.obj_smoke)):
				inst.sprite_index = A.spr_skidsmoke
				inst.depth = -6.0
		else:
			for inst in GM.with_list(GM.instance_create((x - 8.0), (y + 24.0), A.obj_smoke)):
				inst.sprite_index = A.spr_skidsmoke
				inst.depth = -6.0
	alarm[5] = 8.0


# from objects/obj_mario/Alarm_6.gml
func _alarm_6() -> void:
	# / @description Finish Mario's kicking animation
	if G.apariencia != Scr.NSMBU:
		iamkicking = 0.0
	canhang = 2.0


# from objects/obj_mario/Alarm_7.gml
func _alarm_7() -> void:
	var o_fire  # 局部变量提升（GML 的 var 是函数作用域）
	# / @description Create Mario's first spin jump projectile
	if holding == 0.0:
		if G.powerup == Scr.cs_fire and GM.instance_number(A.obj_fireball) < 2:
			if GM.instance_exists(A.obj_brickhelmet):
				o_fire = A.obj_fireball_b
			else:
				o_fire = A.obj_fireball
			for inst in GM.with_list(GM.instance_create((x + (8.0 * direct)), (y + 12.0), o_fire)):
				inst.hspeed = 4.5
		elif G.powerup == Scr.cs_penguin and GM.instance_number(A.obj_snowball) < 2:
			for inst in GM.with_list(GM.instance_create((x + (8.0 * direct)), (y + 12.0), A.obj_snowball)):
				inst.hspeed = 2.6
	if stompstyle == 1.0:
		alarm[8] = 10.0


# from objects/obj_mario/Alarm_8.gml
func _alarm_8() -> void:
	var o_fire  # 局部变量提升（GML 的 var 是函数作用域）
	# / @description Create Mario's second spin jump projectile
	if holding == 0.0:
		if G.powerup == Scr.cs_fire and GM.instance_number(A.obj_fireball) < 2:
			if GM.instance_exists(A.obj_brickhelmet):
				o_fire = A.obj_fireball_b
			else:
				o_fire = A.obj_fireball
			for inst in GM.with_list(GM.instance_create((x + (8.0 * direct)), (y + 12.0), o_fire)):
				inst.hspeed = -4.5
		elif G.powerup == Scr.cs_penguin and GM.instance_number(A.obj_snowball) < 2:
			for inst in GM.with_list(GM.instance_create((x + (8.0 * direct)), (y + 12.0), A.obj_snowball)):
				inst.hspeed = -2.6


# from objects/obj_mario/Alarm_9.gml
func _alarm_9() -> void:
	# / @description Create Mario's underwater bubble effect
	alarm[9] = (45.0 + GM.random_range(-15.0, 15.0))
	if isswim == 1.0:
		GM.instance_create(x, bbox_top, A.obj_bubble)


# from objects/obj_mario/Alarm_10.gml
func _alarm_10() -> void:
	var clown_col  # 局部变量提升（GML 的 var 是函数作用域）
	var hammer  # 局部变量提升（GML 的 var 是函数作用域）
	var o_fire  # 局部变量提升（GML 的 var 是函数作用域）
	# / @description Handles powerup specific projectiles, tail spinning, and statue morphing
	if disablecontrols == 0.0 and (holding == 0.0 or (holding == 3.0 and G.yoshi == 2.0)) and skidnow == 0.0 and walljump == 0.0 and stompstyle == 0.0:
		if isduck == 0.0:
			var definition: PowerupDef = PowerupRegistry.current()
			if definition.try_attack(self):
				return
			if definition.attack == PowerupDef.Attack.CAP and G.yoshi == 0.0:
				clown_col = collision_rectangle(bbox_left, (bbox_top + 4.0), bbox_right, (bbox_bottom - 1.0), A.obj_clown, false, false)
				if clown_col != null and clown_col.get("inmario") == 1.0:
					return
				else:
					GM.audio_stop_sound(A.snd_spin)
					GM.audio_play_sound(A.snd_spin, 0.0, false)
					caped = 1.0
					alarm[11] = 25.0
			elif definition.attack == PowerupDef.Attack.FIREBALL:
				if GM.instance_number(A.obj_fireball) < 2:
					clown_col = collision_rectangle(bbox_left, (bbox_top + 4.0), bbox_right, (bbox_bottom - 1.0), A.obj_clown_fire, false, false)
					if clown_col != null and clown_col.get("inmario") == 1.0:
						return
					else:
						if GM.instance_exists(A.obj_brickhelmet):
							o_fire = A.obj_fireball_b
						else:
							o_fire = A.obj_fireball
						if G.apariencia == Scr.NSMBU:
							firing = 20.0
						else:
							firing = 9.0
						if G.apariencia == Scr.SMB:
							for inst in GM.with_list(GM.instance_create((x + (8.0 * direct)), (y + 12.0), o_fire)):
								inst.hspeed = (3.0 * self.direct)
						else:
							for inst in GM.with_list(GM.instance_create((x + (14.0 * direct)), (y + 12.0), o_fire)):
								inst.hspeed = (3.0 * self.direct)
				elif stompstyle == 1.0:
					alarm[10] = 4.0
			elif definition.attack == PowerupDef.Attack.ICEBALL:
				if GM.instance_number(A.obj_snowball) < 2:
					clown_col = collision_rectangle(bbox_left, (bbox_top + 4.0), bbox_right, (bbox_bottom - 1.0), A.obj_clown_fire, false, false)
					if clown_col != null and clown_col.get("inmario") == 1.0:
						return
					else:
						firing = 20.0
						for inst in GM.with_list(GM.instance_create((x + (14.0 * direct)), (y + 12.0), A.obj_snowball)):
							inst.hspeed = (2.6 * self.direct)
				elif stompstyle == 1.0:
					alarm[10] = 4.0
			elif definition.attack == PowerupDef.Attack.SUPERBALL and GM.instance_number(A.obj_superball) < 1:
				clown_col = collision_rectangle(bbox_left, (bbox_top + 4.0), bbox_right, (bbox_bottom - 1.0), A.obj_clown_fire, false, false)
				if clown_col != null and clown_col.get("inmario") == 1.0:
					return
				else:
					firing = 9.0
					if isswim == 0.0:
						for inst in GM.with_list(GM.instance_create(x, (y + 12.0), A.obj_superball)):
							inst.hspeed = (4.5 * self.direct)
					else:
						for inst in GM.with_list(GM.instance_create(x, (y + 12.0), A.obj_superball)):
							inst.hspeed = (3.0 * self.direct)
			elif definition.attack == PowerupDef.Attack.TAIL and sprite_index != Scr.scr_mariojumpstar(self) and (not GM.instance_exists(A.obj_spinner)) and G.yoshi == 0.0:
				clown_col = collision_rectangle(bbox_left, (bbox_top + 4.0), bbox_right, (bbox_bottom - 1.0), A.obj_clown, false, false)
				if clown_col != null and clown_col.get("inmario") == 1.0:
					return
				else:
					GM.instance_create(x, y, A.obj_spinner)
			elif definition.attack == PowerupDef.Attack.SWORD and (not GM.instance_exists(A.obj_link_atack)) and G.yoshi == 0.0 and down_atack == 0.0 and arrow == 0.0:
				clown_col = collision_rectangle(bbox_left, (bbox_top + 4.0), bbox_right, (bbox_bottom - 1.0), A.obj_clown, false, false)
				if clown_col != null and clown_col.get("inmario") == 1.0:
					return
				else:
					for inst in GM.with_list(GM.instance_create(x, y, A.obj_link_atack)):
						if self.direct == -1.0:
							inst.mask_index = A.spr_SMB_link_atack_mask
			elif definition.attack == PowerupDef.Attack.HAMMER and sprite_index != Scr.scr_mariojumpstar(self):
				clown_col = collision_rectangle(bbox_left, (bbox_top + 4.0), bbox_right, (bbox_bottom - 1.0), A.obj_clown_fire, false, false)
				if clown_col != null and clown_col.get("inmario") == 1.0:
					return
				elif GM.instance_number(A.obj_hammer) < 2:
					firing = 9.0
					if GM.instance_exists(A.obj_brickhelmet):
						hammer = A.obj_hammer_b
					else:
						hammer = A.obj_hammer
					for inst in GM.with_list(GM.instance_create((x + (14.0 * direct)), (y + 12.0), hammer)):
						inst.hspeed = ((absf(self.hspeed) + 1.5) * self.direct)


# from objects/obj_mario/Alarm_11.gml
func _alarm_11() -> void:
	if _controller_profile() == ControllerProfile.NSMBU:
		# / @description Allow walljump
		walljump = 0.0
		return
	# / @description Set Cap sprite
	turning = 0.0
	caped = 0.0
	if G.powerup != Scr.cs_hero:
		return
	if G.powerup == Scr.cs_hero and state == 2.0 and GM.instance_exists(A.obj_cap_mario):
		for inst in GM.with_list(A.obj_cap_mario):
			inst.sprite_index = A.spr_cap_fall
	elif G.powerup == Scr.cs_hero and state == 1.0 and GM.instance_exists(A.obj_cap_mario) and hspeed != 0.0:
		for inst in GM.with_list(A.obj_cap_mario):
			inst.sprite_index = A.spr_cap_run
	elif G.powerup == Scr.cs_hero and state == 1.0 and GM.instance_exists(A.obj_cap_mario) and hspeed == 0.0:
		for inst in GM.with_list(A.obj_cap_mario):
			inst.sprite_index = A.spr_cap_start_stay
		for inst in GM.with_list(A.obj_cap_mario):
			inst.image_speed = 0.1


# from objects/obj_mario/Other_5.gml
func _room_end() -> void:
	# / @description Execute destroy event
	instance_destroy()


# from objects/obj_mario/Other_7.gml
func _animation_end() -> void:
	if G.powerup != Scr.cs_hero:
		return
	if sprite_index == Scr.scr_mario_cap_fly(self):
		image_speed = 0.0
		image_index = 2.0
	elif sprite_index == Scr.scr_mario_cap_fly_acender(self):
		if fly_high == 6.0:
			vspeed = -4.8
			fly_high = 3.0
		elif fly_high == 3.0:
			vspeed = -2.8
		jumpnow = 1.0
		GM.audio_play_sound(A.snd_mariocap_rise, 0.0, false)
		sprite_index = Scr.scr_mario_cap_fly(self)
	elif sprite_index == Scr.scr_mario_cap_fly_decender(self):
		image_speed = 0.0
		image_index = 2.0
	elif sprite_index == Scr.scr_mario_cap_fly_acender_decender(self):
		sprite_index = Scr.scr_mario_cap_fly_acender(self)


# from objects/obj_mario/Other_10.gml
## Applies player damage, transformations, and temporary protection.
## Preserves incoming GM.other. A full replacement may omit super.
func _user_0() -> void:
	var yoshi  # 局部变量提升（GML 的 var 是函数作用域）
	var yoshis  # 局部变量提升（GML 的 var 是函数作用域）
	# / @description Hurt Mario
	# If Mario is not invincible
	if PlayerRegistry.is_multi_player_active() and PlayerRegistry.damage_filter_handler.is_valid():
		var hazard_bit: int = 1
		if GM.other != null:
			var other_idx: int = GM.other.object_index
			if other_idx == A.obj_fireball or other_idx == A.obj_hammer or other_idx == A.obj_link_arrow:
				hazard_bit = 2
			elif other_idx == A.obj_pinchos:
				hazard_bit = 4
		if bool(PlayerRegistry.damage_filter_handler.call(self, hazard_bit)):
			return
	if invincible == 0.0:
		if G.yoshi > 0.0:
			if G.yoshi == 1.0:
				grant_temporary_invincibility()
				if GM.instance_exists(A.obj_yoshi_red):
					yoshi = A.obj_yoshi_red
				elif GM.instance_exists(A.obj_yoshi_blue):
					yoshi = A.obj_yoshi_blue
				elif GM.instance_exists(A.obj_yoshi2):
					yoshi = A.obj_yoshi2
				if GM.instance_exists(yoshi):
					if yoshi == A.obj_yoshi_red:
						yoshis = A.obj_yoshi_runaway_red
					elif yoshi == A.obj_yoshi_blue:
						yoshis = A.obj_yoshi_runaway_blue
					elif yoshi == A.obj_yoshi2:
						yoshis = A.obj_yoshi_runaway
					var yoshi_i: GMObject = GM.instance_find(yoshi, 0)  # yoshi holds an object index: yoshi.x reads the first instance
					var yoshi_r: GMObject = GM.instance_create(yoshi_i.x, yoshi_i.y, yoshis)
					if yoshi_i.get("mouthholder") != null:
						yoshi_r.set("mouthholder", yoshi_i.get("mouthholder"))
						yoshi_r.set("mouthsprite", yoshi_i.get("mouthsprite"))
					for inst in GM.with_list(yoshi):
						inst.instance_destroy()
					vspeed = -3.5
					hspeed = 0.0
			elif G.yoshi == 2.0:
				grant_temporary_invincibility()
				var _o1: GMObject = GM.other
				GM.other = self
				for inst in GM.with_list(A.obj_kuriboshoe):
					inst.event_user(5)
				GM.other = _o1
			G.yoshi = 0.0
			holding = 0.0
			visible = true
			fly_cap = 0.0
			canfly = 0.0
			Scr.scr_lose_condition(self)
		elif modo_vuelo == 0.0 and (not _has_active_death()) and (not _has_active_transform()):
			if helmet == 0.0:
				var definition: PowerupDef = PowerupRegistry.current()
				match definition.damage:
					PowerupDef.Damage.FATAL:
						visible = false
						GM.instance_create(x, y, A.obj_deadmario)
						instance_destroy()
					PowerupDef.Damage.LINK:
						GM.audio_play_sound(A.snd_SMB_link_powerdown, 0.0, false)
						G.powerup = definition.downgrade_code
						for inst: LevelManager in GM.with_list(A.obj_levelmanager):
							inst.mchange = 3.0
						G.ef_repeat = 1.0
						holding = 0.0
						down_atack = 0.0
						down_cont = 0.0
						arrow = 0.0
						arrow_ready = 0.0
						dash_atack = 0.0
						dash_cont = 0.0
						grant_temporary_invincibility()
						imdead = GM.instance_create(x, (y + 3.0), A.obj_enemy_dead)
						imdead.set("girar", 1.0)
						imdead.sprite_index = A.spr_link_deads
						imdead.hspeed = (-(1.0 * direct))
						Scr.scr_lose_condition(self)
					PowerupDef.Damage.SMB2:
						GM.audio_play_sound(A.snd_SMB_link_powerdown, 0.0, false)
						G.powerup = definition.downgrade_code
						for inst: LevelManager in GM.with_list(A.obj_levelmanager):
							inst.mchange = 3.0
						G.ef_repeat = 1.0
						holding = 0.0
						grant_temporary_invincibility()
					PowerupDef.Damage.CAP:
						GM.audio_play_sound(Scr.scr_snd_powerdown(self), 0.0, false)
						G.powerup = definition.downgrade_code
						if GM.instance_exists(A.obj_cap_mario):
							for inst in GM.with_list(A.obj_cap_mario):
								inst.set("cap_invisible", 1.0)
								inst.visible = false
						for inst in GM.with_list(GM.instance_create(0.0, 0.0, A.obj_mario_transform2)):
							inst.set("cap", 2.0)
							inst.set("powerdown", 1.0)
					_:
						PlayerDamage.start_powerdown(self, definition)
				Scr.scr_lose_condition(self)
				fly_cap = 0.0
				canfly = 0.0
			else:
				grant_temporary_invincibility()
				helmet = 0.0
				if GM.instance_exists(A.obj_brickhelmet):
					var _o2: GMObject = GM.other
					GM.other = self
					for inst in GM.with_list(A.obj_brickhelmet):
						inst.event_user(5)
					GM.other = _o2
				else:
					var _o3: GMObject = GM.other
					GM.other = self
					for inst in GM.with_list(A.obj_helmet):
						inst.event_user(5)
					GM.other = _o3
				Scr.scr_lose_condition(self)
		else:
			grant_temporary_invincibility()
			GM.audio_play_sound(A.snd_mariocap_out, 0.0, false)
			modo_vuelo = 0.0
			stompstyle = 1.0
			fly_cap = 0.0
			canfly = 0.0


# from objects/obj_mario/Other_11.gml
## Applies the player's bounce after a stomp.
## GM.other is unused. The NSMBU variant replaces this event without super.
func _user_1() -> void:
	# / @description Make Mario bounce off of something
	if state != 3.0:
		if input_down(InputAction.JUMP) or input_down(InputAction.SECONDARY_JUMP):
			jumpnow = 1.0
		else:
			jumpnow = 2.0
		state = 2.0
		yview = (y + 32.0)
		camera_jump = 1.0
		alarm[0] = 4.0
		if _controller_profile() == ControllerProfile.NSMBU:
			_bounce_nsmbu()
		else:
			_bounce_classic()


func _bounce_classic() -> void:
	alarm[4] = 15.0
	if (collision_rectangle(bbox_left, (bbox_top - 4.0), bbox_right, bbox_top, A.obj_solid, true, false) == null) and (collision_rectangle(bbox_left, (bbox_top - 4.0), bbox_right, bbox_top, A.obj_hurtsolid2, true, false) == null) and (collision_rectangle(bbox_left, (bbox_top - 4.0), bbox_right, bbox_top, A.obj_solidphy, true, false) == null) and (collision_rectangle(bbox_left, (bbox_top - 4.0), bbox_right, bbox_top, A.obj_bullebill_base, true, false) == null):
		if ThemeRegistry.low_gravity():
			vspeed = -2.675
		else:
			vspeed = (-(4.225 - (2.55 * isswim)))
		y -= 1.0
	if float(pmeter) > 5.0 and G.powerup == Scr.cs_racoon:
		if player_slot == 0:
			for inst in GM.with_list(A.obj_levelmanager):
				inst.alarm[8] = 300.0
	if stompstyle == 1.0:
		alarm[7] = 5.0


func _bounce_nsmbu() -> void:
	airspin = 0.0
	airspin_count = 0.0
	if pmeter >= 6.0 and absf(hspeed) > (2.5 * float(1 + (1 if has_star() else 0))) and isduck == 0.0 and holding == 0.0 and stompstyle == 0.0:
		if triple_jump == 3.0:
			triple_jump = 0.0
		else:
			triple_jump += 1.0
		triple_count = 0.0
	else:
		triple_jump = 0.0
	if triple_jump == 2.0:
		GM.audio_play_sound(A.snd_NSMBU_triplejump_0, 0.0, false)
		triple_number = 33.0
	elif triple_jump == 3.0:
		GM.audio_play_sound(GM.choose(A.snd_NSMBU_triplejump_1, A.snd_NSMBU_triplejump_2, A.snd_NSMBU_triplejump_3), 0.0, false)
		triple_number = 35.0
	if (collision_rectangle(bbox_left, (bbox_top - 4.0), bbox_right, bbox_top, A.obj_solid, true, false) == null) and (collision_rectangle(bbox_left, (bbox_top - 4.0), bbox_right, bbox_top, A.obj_physicssolid, true, false) == null) and (collision_rectangle(bbox_left, (bbox_top - 1.0), bbox_right, bbox_top, A.obj_onewaygate_bottom, true, false) == null) and (collision_rectangle(bbox_left, (bbox_top - 4.0), bbox_right, bbox_top, A.obj_solid, true, false) == null) and (collision_rectangle(bbox_left, (bbox_top - 4.0), bbox_right, bbox_top, A.obj_bullebill_base, true, false) == null):
		if ThemeRegistry.low_gravity():
			vspeed = -2.675
		else:
			vspeed = (-((4.225 - (2.55 * isswim))))
		y -= 1.0
	if stompstyle == 1.0:
		alarm[7] = 5.0
	if sprite_index == Scr.scr_NSMBU_jump1(self) or sprite_index == Scr.scr_NSMBU_jump2(self) or sprite_index == Scr.scr_NSMBU_jump3(self) or holding == 2.0:
		image_index = 0.0
	airspin = 0.0
	airspin_count = 0.0
	groundpount = 0.0
	doublejump = 0.0
	walljump = 0.0
	if helice_fly > 0.0:
		helice_fly = 5.0


# from objects/obj_mario/Other_12.gml
## Advances the player's land movement state.
## Preserves the collision context shared by the player and the movement components.
func _user_2() -> void:
	if _controller_profile() == ControllerProfile.NSMBU:
		_land_movement_nsmbu()
	else:
		_land_movement_classic()


func _land_movement_classic() -> void:
	var posy: float
	# / @description Mario's default step event
	col_enemigos = collision_rectangle(
		bbox_left, (bbox_bottom + 1.0), bbox_right, (bbox_bottom + 1.0), A.obj_enemyparent, false, false
	) as EnemyBase
	if gravity == 0.0 and (collision_rectangle(bbox_left, (bbox_bottom + 1.0), bbox_right, (bbox_bottom - 1.0), A.obj_solidtop, false, false) != null or (collision_rectangle(bbox_left, bbox_bottom + 1.0, bbox_right, bbox_bottom + 1.5, A.obj_slopeparent, true, false) != null) or collision_rectangle(bbox_left, (bbox_bottom + 1.0), bbox_right, (bbox_bottom + 1.0), A.obj_physicssolid, false, false) != null or (collision_rectangle(bbox_left, (bbox_bottom + 1.0), bbox_right, (bbox_bottom + 1.0), A.obj_lava_water_drybones, false, false) != null and (GM.instance_exists(A.obj_kuribo_drybones) or (G.powerup == Scr.cs_frog and float(pmeter) > 5.0 and holding == 2.0)) or (col_enemigos != null and ((G.powerup == PowerupDef.SMB2_CODE) and ((col_enemigos.stomp != 1.0) and ((col_enemigos.stomp != 2.0) and (col_enemigos.stomp != 5.0))))))):
		if vspeed >= 0.0 and (not _has_active_transform()):
			statedelay = 0.0
			if hspeed == 0.0:
				state = 0.0
			else:
				state = 1.0
			yview = (y + 32.0)
			if G.yoshi == 0.0 and (collision_rectangle((bbox_left + 3.0), (bbox_bottom + 1.0), (bbox_right - 3.0), (bbox_bottom + 1.0), A.obj_modelsizable, false, false) == null) and (collision_rectangle((bbox_left + 3.0), (bbox_bottom + 1.0), (bbox_right - 3.0), (bbox_bottom + 1.0), A.obj_modelsolid, false, false) == null) and (collision_rectangle((bbox_left + 3.0), (bbox_bottom + 1.0), (bbox_right - 3.0), (bbox_bottom + 1.0), A.obj_rockparent, false, false) == null) and (collision_rectangle(bbox_left, (bbox_top + 8.0), bbox_right, (bbox_bottom + 1.0), A.obj_pinchos, false, false) != null or collision_rectangle(bbox_left, (bbox_top + 8.0), bbox_right, (bbox_bottom + 1.0), A.obj_muncher, false, false) != null):
				take_contact_damage()
		elif vspeed < 0.0:
			state = 2.0
	else:
		statedelay += 1.0
		if statedelay > 4.0:
			state = 2.0
	if down_atack == 0.0 and disablecontrols == 2.0:
		disablecontrols = 0.0
	if down_atack == 1.0:
		vspeed = 0.0
		gravity = 0.0
	elif down_atack == 2.0:
		if vspeed > 6.0:
			vspeed = 6.0
	elif vspeed > 4.0:
		vspeed = 4.0
	if G.powerup == PowerupDef.SMB2_CODE and state == 0.0:
		if input_down(InputAction.DOWN):
			if jump_loaded < 60.0:
				jump_loaded += 1.0
			else:
				jump_loaded = 60.0
		else:
			jump_loaded = 0.0
	else:
		jump_loaded = 0.0
	if (Scr.scr_canpull(self) > 0.5 and ((not GM.instance_exists(A.obj_puller)) and (holding == 0.0))):
		enemigo = collision_rectangle(
			bbox_left, bbox_bottom, bbox_right, (bbox_bottom + 1.0), A.obj_enemyparent, false, false
		) as EnemyBase
		hold = collision_rectangle(bbox_left, bbox_bottom, bbox_right, (bbox_bottom + 1.0), A.obj_holdparent, false, false)
		nube = collision_rectangle(bbox_left, bbox_bottom, bbox_right, (bbox_bottom + 1.0), A.obj_nube, false, false)
		suelo_nieve = collision_rectangle(bbox_left, bbox_bottom, bbox_right, (bbox_bottom + 1.0), A.obj_modelsolid, false, false)
		start_nieve = collision_rectangle(bbox_left, bbox_bottom, bbox_right, (bbox_bottom + 1.0), A.obj_ground2, false, false)
		goal_nieve = collision_rectangle(bbox_left, bbox_bottom, bbox_right, (bbox_bottom + 1.0), A.obj_ground3, false, false)
		if nube != null:
			speed = 0.0
			GM.audio_play_sound(A.snd_SMB2_get, 0.0, false)
			c_nube = GM.instance_create(x, y, A.obj_puller)
			c_nube.set("cloud", 1.0)
			c_nube.set("obj", nube)
		elif enemigo != null and ((enemigo.hardness < 99.0) or (enemigo.object_index == A.obj_banzaibill)):
			speed = 0.0
			GM.audio_play_sound(A.snd_SMB2_get, 0.0, false)
			c_enemy = GM.instance_create(x, y, A.obj_puller)
			c_enemy.set("enemy", 1.0)
			c_enemy.set("obj", enemigo)
		elif hold != null and ((hold.object_index != A.obj_pswitch) and (hold.object_index != A.obj_spring)):
			speed = 0.0
			GM.audio_play_sound(A.snd_SMB2_get, 0.0, false)
			c_enemy = GM.instance_create(x, y, A.obj_puller)
			c_enemy.set("held", 1.0)
			c_enemy.set("obj", hold)
		elif ThemeRegistry.current().snow_landing:
			if suelo_nieve != null or (start_nieve != null or goal_nieve != null):
				speed = 0.0
				GM.audio_play_sound(A.snd_SMB2_get, 0.0, false)
				for inst in GM.with_list(GM.instance_create(x, y, A.obj_puller)):
					inst.set("snowball", 1.0)
	var star_count: int = 1 if has_star() else 0
	if input_down(InputAction.RUN_GRAB) or G.key_br == 1.0:
		if (G.powerup == Scr.cs_frog and holding == 0.0) or arrow > 0.0:
			hspeedmax = (1.3 + absf(float(star_count)))
		else:
			hspeedmax = (3.0 + absf(float(star_count)))
	elif (G.powerup == Scr.cs_frog and holding == 0.0) or arrow > 0.0:
		hspeedmax = (1.0 + absf(float(star_count)))
	else:
		hspeedmax = (1.3 + absf(float(star_count)))
	if input_pressed(InputAction.JUMP) and disablecontrols == 0.0 and jumpnow == 0.0 and state < 2.0 and (sprite_index != A.spr_SMB_link_shield or G.yoshi > 0.0):
		if absf(hspeed) > 2.8:
			if ThemeRegistry.low_gravity():
				if G.powerup == Scr.cs_hen:
					vspeed = -3.8
				else:
					vspeed = -3.3
			elif G.powerup == Scr.cs_hen:
				vspeed = -4.8
			else:
				vspeed = -4.3
		elif ThemeRegistry.low_gravity():
			if G.powerup == Scr.cs_hen:
				if GM.gm_round(hspeed / 2.0) == 0.0:
					vspeed = -3.45
				else:
					vspeed = -3.55
			elif jump_loaded == 60.0:
				vspeed = -3.6
			elif GM.gm_round(hspeed / 2.0) == 0.0:
				vspeed = -2.85
			else:
				vspeed = -2.95
		elif G.powerup == Scr.cs_hen:
			if GM.gm_round(hspeed / 2.0) == 0.0:
				vspeed = -4.45
			else:
				vspeed = -4.55
		elif jump_loaded == 60.0:
			vspeed = -4.5
		elif GM.gm_round(hspeed / 2.0) == 0.0:
			vspeed = -3.95
		else:
			vspeed = -4.05
		GM.audio_play_sound(Scr.scr_jump(self), 0.0, false)
		jumpnow = 1.0
		s_hen = 1.0
		state = 2.0
	if (input_pressed(InputAction.SECONDARY_JUMP) and G.apariencia == Scr.SMW and disablecontrols == 0.0 and holding == 0.0 and isduck == 0.0 and jumpnow == 0.0 and state < 2.0) or (input_pressed(InputAction.SECONDARY_JUMP) and (G.apariencia == Scr.SMW or G.apariencia == Scr.NSMBU) and disablecontrols == 0.0 and holding == 3.0 and isduck == 0.0 and G.yoshi > 0.0 and vspeed == 0.0 and jumpnow == 0.0 and state < 2.0):
		image_index = 0.0
		if absf(hspeed) > 2.8:
			if ThemeRegistry.low_gravity():
				vspeed = -2.3
			else:
				vspeed = -3.3
		elif ThemeRegistry.low_gravity():
			if GM.gm_round(hspeed / 2.0) == 0.0:
				vspeed = -2.3
			else:
				vspeed = -2.3
		elif GM.gm_round(hspeed / 2.0) == 0.0:
			vspeed = -3.3
		else:
			vspeed = -3.3
		jumpnow = 1.0
		s_hen = 1.0
		state = 2.0
		isduck = 0.0
		y -= 1.0
		stompstyle = 1.0
		GM.audio_play_sound(Scr.scr_snd_spinjump(self), 0.0, false)
		alarm[7] = 10.0
		if G.yoshi == 2.0:
			G.yoshi = 0.0
			holding = 0.0
			if GM.instance_exists(A.obj_kuriboshoe):
				var _o1: GMObject = GM.other
				GM.other = self
				for inst in GM.with_list(A.obj_kuriboshoe):
					inst.event_user(0)
				GM.other = _o1
		elif G.yoshi > 0.0:
			G.yoshi = 0.0
			holding = 0.0
			if direct > 0.0:
				hspeed = -1.2
			else:
				hspeed = 1.2
			if GM.instance_exists(A.obj_yoshi2):
				var _o2: GMObject = GM.other
				GM.other = self
				for inst in GM.with_list(A.obj_yoshi2):
					inst.event_user(1)
				GM.other = _o2
	elif (input_pressed(InputAction.SECONDARY_JUMP) and disablecontrols == 0.0 and holding == 2.0 and jumpnow == 0.0 and state < 2.0) or (input_pressed(InputAction.SECONDARY_JUMP) and disablecontrols == 0.0 and holding == 3.0 and G.yoshi > 0.0 and vspeed != 0.0 and G.apariencia == Scr.SMW and state == 2.0) or (input_pressed(InputAction.SECONDARY_JUMP) and disablecontrols == 0.0 and holding == 3.0 and G.yoshi > 0.0 and G.apariencia != Scr.SMW) or (input_pressed(InputAction.SECONDARY_JUMP) and disablecontrols == 0.0 and jumpnow == 0.0 and state < 2.0 and G.apariencia != Scr.SMW and G.powerup != Scr.cs_link):
		if absf(hspeed) > 2.8:
			if ThemeRegistry.low_gravity():
				if G.powerup == Scr.cs_hen:
					vspeed = -3.8
				else:
					vspeed = -3.3
			elif G.powerup == Scr.cs_hen:
				vspeed = -4.8
			else:
				vspeed = -4.3
		elif ThemeRegistry.low_gravity():
			if G.powerup == Scr.cs_hen:
				if GM.gm_round(hspeed / 2.0) == 0.0:
					vspeed = -3.45
				else:
					vspeed = -3.55
			elif GM.gm_round(hspeed / 2.0) == 0.0:
				vspeed = -2.85
			else:
				vspeed = -2.95
		elif G.powerup == Scr.cs_hen:
			if GM.gm_round(hspeed / 2.0) == 0.0:
				vspeed = -4.45
			else:
				vspeed = -4.55
		elif GM.gm_round(hspeed / 2.0) == 0.0:
			vspeed = -3.95
		else:
			vspeed = -4.05
		GM.audio_play_sound(Scr.scr_jump(self), 0.0, false)
		jumpnow = 1.0
		s_hen = 1.0
		state = 2.0
		if G.yoshi > 0.0:
			G.yoshi = 0.0
			holding = 0.0
			if GM.instance_exists(A.obj_yoshi2):
				var _o3: GMObject = GM.other
				GM.other = self
				for inst in GM.with_list(A.obj_yoshi2):
					inst.event_user(1)
				GM.other = _o3
			if GM.instance_exists(A.obj_kuriboshoe):
				stompstyle = 0.0
				var _o4: GMObject = GM.other
				GM.other = self
				for inst in GM.with_list(A.obj_kuriboshoe):
					inst.event_user(0)
				GM.other = _o4
	PlayerMovement.check_jump_release(self)
	if isduck == 1.0 and state != 2.0:
		if snow == 1.0:
			if hspeed > 0.0:
				hspeed -= 0.01
			if hspeed < 0.0:
				hspeed += 0.01
			if absf(hspeed) < 0.01:
				hspeed = 0.0
		else:
			if hspeed > 0.0:
				hspeed -= 0.05
			if hspeed < 0.0:
				hspeed += 0.05
			if absf(hspeed) < 0.05:
				hspeed = 0.0
	else:
		if input_down(InputAction.RIGHT) and (not input_down(InputAction.LEFT)) and disablecontrols == 0.0 and modo_vuelo == 0.0 and dash_atack == 0.0:
			if holding == 2.0 and direct != 1.0 and stompstyle == 0.0 and G.apariencia == Scr.SMW:
				turning = 1.0
				alarm[11] = 7.0
			PlayerMovement.accelerate(self, 1.0, 0.07)
			if modo_vuelo == 0.0 and arrow == 0.0 and (G.apariencia != Scr.SMB or inclown == 2.0 or (G.apariencia == Scr.SMB and state != 2.0) or (G.powerup == PowerupDef.SMB2_CODE)):
				direct = 1.0
			direct_turn = 1.0
		elif input_down(InputAction.LEFT) and (not input_down(InputAction.RIGHT)) and disablecontrols == 0.0 and modo_vuelo == 0.0 and dash_atack == 0.0:
			if holding == 2.0 and direct != -1.0 and stompstyle == 0.0 and G.apariencia == Scr.SMW:
				turning = 1.0
				alarm[11] = 7.0
			PlayerMovement.accelerate(self, -1.0, 0.07)
			if modo_vuelo == 0.0 and arrow == 0.0 and direct_turn != 1.0 and (G.apariencia != Scr.SMB or inclown == 2.0 or (G.apariencia == Scr.SMB and state != 2.0) or (G.powerup == PowerupDef.SMB2_CODE)):
				direct = -1.0
			direct_turn = -1.0
		elif state != 2.0:
			PlayerMovement.friction(self, 0.005 if snow == 1.0 else 0.05)
		PlayerMovement.limit_ground_speed(self)
	if state == 2.0 or statedelay > 0.0:
		if ThemeRegistry.low_gravity():
			if G.powerup == Scr.cs_racoon:
				if ygrav == 1.0:
					gravity = 0.04
				elif pmeter > 5.0:
					gravity = 0.0
				else:
					gravity = 0.02
			else:
				gravity = 0.05
			if down_atack == 2.0:
				if vspeed > 4.0:
					vspeed = 4.0
			elif vspeed > 2.0:
				vspeed = 2.0
		elif vspeed > -1.0 or jumpnow != 1.0:
			if G.powerup == Scr.cs_racoon:
				if ygrav == 1.0:
					gravity = 0.2
				elif pmeter > 5.0:
					gravity = 0.0
				else:
					gravity = 0.15
			elif down_atack == 2.0:
				gravity = 0.6
			else:
				gravity = 0.3
			if jumpnow == 1.0:
				jumpnow = 2.0
		elif ygrav == 1.0:
			gravity = 0.1
		elif down_atack == 2.0:
			gravity = 0.2
		else:
			gravity = 0.1
		if G.powerup == Scr.cs_hero:
			if (input_down(InputAction.JUMP) and sprite_index != A.spr_mario_cap_fly_decender and sprite_index != A.spr_luigi_cap_fly_decender and sprite_index != A.spr_toad_cap_fly_decender and sprite_index != A.spr_toadette_cap_fly_decender and vspeed > 0.0) or (input_down(InputAction.SECONDARY_JUMP) and sprite_index != A.spr_mario_cap_fly_decender and sprite_index != A.spr_luigi_cap_fly_decender and sprite_index != A.spr_toad_cap_fly_decender and sprite_index != A.spr_toadette_cap_fly_decender and place_free(x, (y + 1.0)) and vspeed > 0.0):
				gravity /= 2.0
				if vspeed > 1.0:
					vspeed = 1.0
	PlayerClimbing.attach_classic(self, true)
	#
	# if (keyboard_check_pressed(global.abajo) && disablecontrols == 0 && holding == 0 && global.apariencia != 0)
	# {
	#    if ((global.powerup == -37 || global.powerup == -38) && state == 1)
	#    {
	#        with (instance_create(x, y, obj_slider))
	#            event_user(0)
	#    }
	#    else if (collision_point(bbox_right, (bbox_bottom + 1), obj_slopeparent, 1, 0) or collision_point(bbox_left, (bbox_bottom + 1), obj_slopeparent, 1, 0))
	#        instance_create(x, y, obj_slider)
	# }
	if stompstyle == 1.0:
		if state != 2.0:
			stompstyle = 0.0
	if G.powerup == Scr.cs_racoon:
		if disablegrav > 0.0:
			if state != 2.0:
				disablegrav = 0.0
			else:
				ygrav = 0.0
				disablegrav -= 1.0
		else:
			ygrav = 1.0
	else:
		disablegrav = 0.0
	if G.powerup == Scr.cs_link:
		if input_down(InputAction.RUN_GRAB):
			if input_pressed(InputAction.DOWN) and disablecontrols == 0.0 and holding == 0.0 and G.yoshi == 0.0 and inclown == 0.0 and state == 0.0 and arrow == 0.0 and down_atack == 0.0 and dash_atack == 0.0:
				dash_atack = 1.0
		if dash_atack == 1.0:
			isduck = 0.0
			hspeed = 0.0
			dash_cont += 1.0
			if not GM.instance_exists(A.obj_link_dash_atack):
				for inst in GM.with_list(GM.instance_create(x, y, A.obj_link_dash_atack)):
					if self.direct == -1.0:
						inst.mask_index = A.spr_SMB_link_atack_mask
			if dash_cont == 40.0:
				GM.audio_play_sound(A.snd_SMB_link_charge, 0.0, false)
				if not GM.instance_exists(A.obj_effect_link):
					for inst in GM.with_list(GM.instance_create(x, (y + 16.0), A.obj_effect_link)):
						inst.set("arrow", 0.0)
			if dash_cont > 50.0:
				dash_atack = 2.0
		elif dash_atack == 2.0:
			isduck = 0.0
			if hspeed > 0.0 and hspeed > hspeedmax:
				hspeed = hspeedmax
			elif hspeed < 0.0 and hspeed < (-hspeedmax):
				hspeed = (-hspeedmax)
			else:
				hspeed += (0.25 * direct)
		if input_pressed(InputAction.DOWN) and disablecontrols == 0.0 and (not place_meeting(x, y, A.obj_bortice)) and isduck == 0.0 and holding == 0.0 and G.yoshi == 0.0 and inclown == 0.0 and state == 2.0 and down_atack == 0.0 and dash_atack == 0.0 and arrow == 0.0:
			image_index = 0.0
			down_atack = 1.0
			hspeed = 0.0
			vspeed = 0.0
			disablecontrols = 2.0
			GM.audio_play_sound(A.snd_SMB_link_sword, 0.0, false)
			if not GM.instance_exists(A.obj_link_dash_atack):
				GM.instance_create(x, y, A.obj_link_down_atack)
		if input_pressed(InputAction.UP) and disablecontrols == 2.0 and state == 2.0 and down_atack != 0.0:
			down_atack = 0.0
			down_cont = 0.0
			disablecontrols = 0.0
		if down_atack == 1.0:
			down_cont += 1.0
			if down_cont > 20.0:
				down_atack = 2.0
				down_cont = 0.0
				vspeed = 1.5
		if input_down(InputAction.RUN_GRAB):
			if input_pressed(InputAction.UP) and (not GM.instance_exists(A.obj_link_bomb)) and (not place_meeting(x, y, A.obj_door)) and (not place_meeting(x, y, A.obj_door_exit)) and (not place_meeting(x, y, A.obj_door_switch)) and (not place_meeting(x, y, A.obj_door_switch_exit)) and (not place_meeting(x, y, A.obj_door_lock)) and (not place_meeting(x, y, A.obj_door_lock_exit)) and disablecontrols == 0.0 and isduck == 0.0 and state < 3.0 and holding == 0.0 and G.yoshi == 0.0 and inclown != 1.0 and down_atack == 0.0 and dash_atack == 0.0 and arrow == 0.0:
				GM.audio_play_sound(A.snd_SMB_link_pull, 0.0, false)
				holding = 2.0
				GM.instance_create(x, (y + 1.0), A.obj_link_bomb)
		if input_down(InputAction.SECONDARY_JUMP) and GM.instance_number(A.obj_link_arrow) < 2 and disablecontrols == 0.0 and isduck == 0.0 and holding == 0.0 and G.yoshi == 0.0 and inclown != 1.0 and down_atack == 0.0 and dash_atack == 0.0 and arrow == 0.0:
			arrow = 2.0
			GM.instance_create(x, y, A.obj_link_arrow_anim)
		if arrow > 0.0 and arrow_ready == 1.0:
			if input_pressed(InputAction.UP) and (not input_down(InputAction.DOWN)):
				if arrow > 1.0:
					arrow -= 1.0
			elif input_pressed(InputAction.DOWN) and (not input_down(InputAction.UP)):
				if arrow < 3.0:
					arrow += 1.0
	if arrow > 0.0 and (input_released(InputAction.SECONDARY_JUMP) or state > 2.0 or G.powerup != Scr.cs_link):
		if arrow_ready == 1.0:
			match arrow:
				1.0:
					posy = 20.0
				2.0:
					posy = 23.0
				3.0:
					posy = 25.0
			for inst in GM.with_list(GM.instance_create((x + (6.0 * direct)), (y + posy), A.obj_link_arrow)):
				inst.set("direct", self.direct)
				inst.set("type", self.arrow)
		arrow = 0.0
		arrow_ready = 0.0
	if dash_atack > 0.0 and (input_released(InputAction.RUN_GRAB) or state > 2.0 or G.powerup != Scr.cs_link):
		dash_atack = 0.0
		dash_cont = 0.0
	if G.apariencia == Scr.SMB and G.powerup != Scr.cs_link and holding != 0.0:
		holding = 0.0
	if state == 2.0 and isduck == 0.0 and disablecontrols == 0.0:
		if input_down(InputAction.JUMP) and (not input_down(InputAction.SECONDARY_JUMP)) and G.powerup == Scr.cs_hero and pmeter > 5.0 and stompstyle == 0.0 and canfly == 0.0:
			vspeed = -3.5
			fly_cap += 2.0
			if fly_cap > 145.0:
				canfly = 1.0
				jumpnow = 2.0
				fly_cap = 0.0
				for inst: LevelManager in GM.with_list(A.obj_levelmanager):
					inst.pmeter = 0.0
					inst.alarm[7] = 15.0
				if input_down(InputAction.RUN_GRAB) and holding == 0.0:
					modo_vuelo = 1.0
					vspeed = 0.4
			jumpnow = 1.0
		if input_released(InputAction.JUMP) and G.powerup == Scr.cs_hero and pmeter > 5.0 and canfly == 0.0:
			for inst: LevelManager in GM.with_list(A.obj_levelmanager):
				inst.pmeter = 0.0
				inst.alarm[7] = 15.0
			canfly = 1.0
			jumpnow = 2.0
			fly_cap = 0.0
			if input_down(InputAction.RUN_GRAB) and holding == 0.0:
				modo_vuelo = 1.0
		if vspeed < 0.0 and collision_rectangle((bbox_left - 3.0), bbox_top, (bbox_right + 3.0), bbox_top, A.obj_solid, true, false) != null and G.powerup == Scr.cs_hero and pmeter > 5.0 and canfly == 0.0 and stompstyle == 0.0:
			for inst: LevelManager in GM.with_list(A.obj_levelmanager):
				inst.pmeter = 0.0
				inst.alarm[7] = 15.0
			canfly = 1.0
			jumpnow = 2.0
			fly_cap = 0.0
			if input_down(InputAction.RUN_GRAB) and holding == 0.0:
				modo_vuelo = 1.0
		if input_released(InputAction.RUN_GRAB) and G.powerup == Scr.cs_hero and modo_vuelo == 1.0 and canfly == 1.0:
			modo_vuelo = 0.0
		if input_down(InputAction.RUN_GRAB) and G.powerup == Scr.cs_hero and modo_vuelo == 1.0 and canfly == 1.0:
			if (input_pressed(InputAction.LEFT) and direct == 1.0) or (input_pressed(InputAction.RIGHT) and direct == -1.0):
				vspeed = 3.0
				if sprite_index == A.spr_mario_cap_fly or sprite_index == A.spr_luigi_cap_fly or sprite_index == A.spr_toad_cap_fly or sprite_index == A.spr_toadette_cap_fly:
					if image_index > (image_number - 2.0):
						image_index = 0.0
						image_speed = 0.15
						sprite_index = Scr.scr_mario_cap_fly_acender(self)
			if (input_down(InputAction.RIGHT) and (not input_down(InputAction.LEFT)) and direct == 1.0) or (input_down(InputAction.LEFT) and (not input_down(InputAction.RIGHT)) and direct == -1.0):
				if sprite_index == A.spr_mario_cap_fly or sprite_index == A.spr_luigi_cap_fly or sprite_index == A.spr_toad_cap_fly or sprite_index == A.spr_toadette_cap_fly:
					if image_index > (image_number - 1.0):
						image_index = 0.0
						image_speed = 0.18
						sprite_index = Scr.scr_mario_cap_fly_decender(self)
			if (input_released(InputAction.RIGHT) and direct == 1.0) or (input_released(InputAction.LEFT) and direct == -1.0):
				if sprite_index == A.spr_mario_cap_fly_decender or sprite_index == A.spr_luigi_cap_fly_decender or sprite_index == A.spr_toad_cap_fly_decender or sprite_index == A.spr_toadette_cap_fly_decender:
					if image_index == 2.0:
						image_index = 0.0
						image_speed = 0.2
						sprite_index = Scr.scr_mario_cap_fly_acender_decender(self)
						fly_high = 6.0
					else:
						image_index = 0.0
						image_speed = 0.15
						sprite_index = Scr.scr_mario_cap_fly_acender(self)
		if input_down(InputAction.SECONDARY_JUMP) and (not input_down(InputAction.JUMP)) and G.powerup == Scr.cs_hero and pmeter > 5.0 and canfly == 0.0:
			vspeed = -3.5
			fly_cap += 2.0
			if fly_cap > 145.0:
				canfly = 1.0
				jumpnow = 2.0
				fly_cap = 0.0
			jumpnow = 1.0
		if input_released(InputAction.SECONDARY_JUMP) and G.powerup == Scr.cs_hero and pmeter > 5.0 and canfly == 1.0:
			jumpnow = 2.0
			fly_cap = 0.0
		elif input_released(InputAction.SECONDARY_JUMP) and G.powerup == Scr.cs_hero and pmeter > 5.0 and canfly == 0.0:
			canfly = 1.0
			jumpnow = 2.0
			fly_cap = 0.0
	if state == 2.0 and stompstyle == 0.0 and disablecontrols == 0.0 and (G.yoshi == 0.0 or G.yoshi == 2.0):
		if G.powerup == Scr.cs_racoon and input_pressed(InputAction.JUMP) and jumpnow != 1.0 and wiggle < 12.0 and sprite_index != Scr.scr_mariojumpstar(self):
			if not GM.audio_is_playing(A.snd_atack_leaf):
				GM.audio_play_sound(A.snd_atack_leaf, 0.0, false)
			wiggle = 16.0
			disablegrav = 8.0
			if pmeter > 5.0:
				vspeed = -1.5
			elif vspeed < 0.0:
				vspeed = maxf((vspeed + 0.05), 0.0)
			else:
				vspeed = 0.0


func _land_movement_nsmbu() -> void:
	if gravity == 0.0 and (collision_rectangle(bbox_left, (bbox_bottom + 1.0), bbox_right, (bbox_bottom + 1.0), A.obj_solidtop, false, false) != null or collision_rectangle(bbox_left, (bbox_bottom + 1.0), bbox_right, (bbox_bottom + 1.0), A.obj_physicssolid, false, false) != null or (collision_rectangle(bbox_left, (bbox_bottom + 1.0), bbox_right, (bbox_bottom + 1.0), A.obj_lava_water_drybones, false, false) != null and (GM.instance_exists(A.obj_kuribo_drybones) or (G.powerup == Scr.cs_penguin and slide == 1.0)))):
		if vspeed >= 0.0 and (not _has_active_transform()):
			statedelay = 0.0
			if hspeed == 0.0:
				state = 0.0
			else:
				state = 1.0
			yview = (y + 32.0)
			if G.yoshi == 0.0 and (collision_rectangle((bbox_left + 3.0), (bbox_bottom + 1.0), (bbox_right - 3.0), (bbox_bottom + 1.0), A.obj_modelsizable, false, false) == null) and (collision_rectangle((bbox_left + 3.0), (bbox_bottom + 1.0), (bbox_right - 3.0), (bbox_bottom + 1.0), A.obj_modelsolid, false, false) == null) and (collision_rectangle((bbox_left + 3.0), (bbox_bottom + 1.0), (bbox_right - 3.0), (bbox_bottom + 1.0), A.obj_rockparent, false, false) == null) and (collision_rectangle(bbox_left, (bbox_top + 8.0), bbox_right, (bbox_bottom + 1.0), A.obj_pinchos, false, false) != null or collision_rectangle(bbox_left, (bbox_top + 8.0), bbox_right, (bbox_bottom + 1.0), A.obj_muncher, false, false) != null):
				take_contact_damage()
		elif vspeed < 0.0:
			state = 2.0
		if groundpount == 1.0:
			groundpount = 0.0
		if triple_jump != 0.0:
			triple_count += 1.0
			if triple_count > 6.0:
				triple_jump = 0.0
				triple_count = 0.0
	else:
		statedelay += 1.0
		if statedelay > 4.0:
			state = 2.0
	if groundpount == 0.0 and disablecontrols == 2.0:
		disablecontrols = 0.0
	if groundpount == 1.0:
		vspeed = 0.0
		gravity = 0.0
	elif groundpount == 2.0:
		if vspeed > 6.0:
			vspeed = 6.0
	elif vspeed > 4.0:
		vspeed = 4.0
	if gp_limit > 0.0:
		gp_limit -= 1.0
	if input_pressed(InputAction.DOWN) and (helice_fly == 0.0 or helice_fly == 5.0) and G.apariencia == Scr.NSMBU and disablecontrols == 0.0 and (not place_meeting(x, y, A.obj_bortice)) and state == 2.0 and isduck == 0.0 and holding == 0.0 and iamkicking == 0.0 and G.yoshi == 0.0 and inclown == 0.0 and airspin != 1.0 and groundpount == 0.0 and gp_limit == 0.0 and walljump == 0.0 and stompstyle == 0.0 and doublejump == 0.0:
		image_index = 0.0
		groundpount = 1.0
		airspin = 0.0
		doublejump = 0.0
		triple_jump = 0.0
		triple_count = 0.0
		hspeed = 0.0
		disablecontrols = 2.0
		GM.audio_play_sound(A.snd_NSMBU_groundpound, 0.0, false)
	if input_pressed(InputAction.UP) and G.apariencia == Scr.NSMBU and disablecontrols == 2.0 and state == 2.0 and groundpount != 0.0 and stompstyle == 0.0:
		if groundpount == 1.0:
			groundpount_cancelled = 1.0
		else:
			sprite_index = Scr.scr_NSMBU_groundpound_canceled(self)
			image_speed = 0.6
			image_index = 0.0
			groundpount = 0.0
			disablecontrols = 0.0
		gp_limit = 25.0
	var star_count_n: int = 1 if has_star() else 0
	if input_down(InputAction.RUN_GRAB) or G.key_br == 1.0:
		if helice_fly > 0.0 and helice_fly < 5.0:
			hspeedmax = (1.0 + absf(float(star_count_n)))
		else:
			hspeedmax = (3.0 + absf(float(star_count_n)))
	elif helice_fly > 0.0 and helice_fly < 5.0:
		hspeedmax = (1.0 + absf(float(star_count_n)))
	else:
		hspeedmax = (1.3 + absf(float(star_count_n)))
	if input_pressed(InputAction.JUMP) and disablecontrols == 0.0 and jumpnow == 0.0 and state < 2.0:
		var has_owned_star: bool = star_count_n > 0
		if pmeter >= 6.0 and ((has_owned_star and absf(hspeed) > 3.5) or ((not has_owned_star) and absf(hspeed) > 2.5)) and isduck == 0.0 and holding == 0.0:
			if triple_jump == 3.0:
				triple_jump = 0.0
			else:
				triple_jump += 1.0
			triple_count = 0.0
		else:
			triple_jump = 0.0
		if triple_jump == 3.0:
			if ThemeRegistry.low_gravity():
				vspeed = -3.65
			else:
				vspeed = -4.65
		elif absf(hspeed) > 2.8:
			if ThemeRegistry.low_gravity():
				vspeed = -3.3
			else:
				vspeed = -4.3
		elif ThemeRegistry.low_gravity():
			if GM.gm_round((hspeed / 2.0)) == 0.0:
				vspeed = -2.85
			else:
				vspeed = -2.95
		elif GM.gm_round((hspeed / 2.0)) == 0.0:
			vspeed = -3.95
		else:
			vspeed = -4.05
		GM.audio_play_sound(Scr.scr_jump(self), 0.0, false)
		if triple_jump == 2.0:
			GM.audio_play_sound(A.snd_NSMBU_triplejump_0, 0.0, false)
			for inst in GM.with_list(GM.instance_create(x, (y + 32.0), A.obj_smoke)):
				inst.sprite_index = A.spr_NSMBU_smoke_triplejump
		elif triple_jump == 3.0:
			for inst in GM.with_list(GM.instance_create(x, (y + 32.0), A.obj_smoke)):
				inst.sprite_index = A.spr_NSMBU_smoke_triplejump
			GM.audio_play_sound(GM.choose(A.snd_NSMBU_triplejump_1, A.snd_NSMBU_triplejump_2, A.snd_NSMBU_triplejump_3), 0.0, false)
		jumpnow = 1.0
		state = 2.0
		gp_limit = 8.0
	if (input_pressed(InputAction.SECONDARY_JUMP) and disablecontrols == 0.0 and holding < 3.0 and isduck == 0.0 and jumpnow == 0.0 and state < 2.0 and G.powerup != Scr.cs_helice) or (input_pressed(InputAction.SECONDARY_JUMP) and disablecontrols == 0.0 and holding == 3.0 and isduck == 0.0 and G.yoshi > 0.0 and vspeed == 0.0 and jumpnow == 0.0 and state < 2.0):
		triple_jump = 0.0
		triple_count = 0.0
		image_index = 0.0
		if ThemeRegistry.low_gravity():
			if G.powerup == Scr.cs_arcon:
				vspeed = -3.625
			else:
				vspeed = -2.3
		elif G.powerup == Scr.cs_arcon:
			vspeed = -4.625
		else:
			vspeed = -3.3
		jumpnow = 1.0
		state = 2.0
		isduck = 0.0
		y -= 1.0
		stompstyle = 1.0
		GM.audio_play_sound(Scr.scr_snd_spinjump(self), 0.0, false)
		alarm[7] = 10.0
		if G.yoshi == 2.0:
			G.yoshi = 0.0
			holding = 0.0
			if GM.instance_exists(A.obj_kuriboshoe):
				var _o9: GMObject = GM.other
				GM.other = self
				for inst in GM.with_list(A.obj_kuriboshoe):
					inst.event_user(0)
				GM.other = _o9
		elif G.yoshi > 0.0:
			G.yoshi = 0.0
			holding = 0.0
			if direct > 0.0:
				hspeed = -1.2
			else:
				hspeed = 1.2
			if GM.instance_exists(A.obj_yoshi2):
				var _o10: GMObject = GM.other
				GM.other = self
				for inst in GM.with_list(A.obj_yoshi2):
					inst.event_user(1)
				GM.other = _o10
	elif (input_pressed(InputAction.JUMP) and disablecontrols == 0.0 and holding == 3.0 and jumpnow == 0.0 and state < 2.0) or (input_pressed(InputAction.SECONDARY_JUMP) and disablecontrols == 0.0 and holding == 3.0 and state == 2.0 and G.yoshi > 0.0 and vspeed != 0.0):
		var has_owned_star_mount: bool = has_star()
		if pmeter >= 6.0 and ((has_owned_star_mount and absf(hspeed) > 3.5) or ((not has_owned_star_mount) and absf(hspeed) > 2.5)) and isduck == 0.0 and holding == 0.0:
			if triple_jump == 3.0:
				triple_jump = 0.0
			else:
				triple_jump += 1.0
			triple_count = 0.0
		else:
			triple_jump = 0.0
		if triple_jump == 3.0:
			if ThemeRegistry.low_gravity():
				vspeed = -3.65
			else:
				vspeed = -4.65
		elif absf(hspeed) > 2.8:
			if ThemeRegistry.low_gravity():
				vspeed = -3.3
			else:
				vspeed = -4.3
		elif ThemeRegistry.low_gravity():
			if GM.gm_round((hspeed / 2.0)) == 0.0:
				vspeed = -2.85
			else:
				vspeed = -2.95
		elif GM.gm_round((hspeed / 2.0)) == 0.0:
			vspeed = -3.95
		else:
			vspeed = -4.05
		GM.audio_play_sound(Scr.scr_jump(self), 0.0, false)
		if triple_jump == 2.0:
			GM.audio_play_sound(A.snd_NSMBU_triplejump_0, 0.0, false)
		elif triple_jump == 3.0:
			GM.audio_play_sound(GM.choose(A.snd_NSMBU_triplejump_1, A.snd_NSMBU_triplejump_2, A.snd_NSMBU_triplejump_3), 0.0, false)
		if state == 2.0:
			if G.yoshi == 2.0:
				G.yoshi = 0.0
				holding = 0.0
				if GM.instance_exists(A.obj_kuriboshoe):
					var _o11: GMObject = GM.other
					GM.other = self
					for inst in GM.with_list(A.obj_kuriboshoe):
						inst.event_user(0)
					GM.other = _o11
			elif G.yoshi > 0.0:
				G.yoshi = 0.0
				holding = 0.0
				if direct > 0.0:
					hspeed = -1.2
				else:
					hspeed = 1.2
				if GM.instance_exists(A.obj_yoshi2):
					var _o12: GMObject = GM.other
					GM.other = self
					for inst in GM.with_list(A.obj_yoshi2):
						inst.event_user(1)
					GM.other = _o12
		jumpnow = 1.0
		state = 2.0
		gp_limit = 8.0
	if input_pressed(InputAction.DOWN) and disablecontrols == 0.0 and G.powerup == Scr.cs_penguin and holding == 0.0 and pmeter > 5.0 and hspeed != 0.0 and state < 2.0 and slide == 0.0:
		slide = 1.0
		image_index = 0.0
		hspeed += (0.5 * direct)
		GM.audio_play_sound(A.snd_NSMBU_penguin_slide, 0.0, false)
		if not GM.instance_exists(A.obj_penguin_attack):
			GM.instance_create((x + 5.0), (y + 12.0), A.obj_penguin_attack)
	if slide == 1.0 and (input_released(InputAction.DOWN) or hspeed == 0.0):
		slide = 2.0
	if slide > 1.0:
		slide += 1.0
		if slide > 10.0:
			slide = 0.0
	if input_pressed(InputAction.SECONDARY_JUMP) and disablecontrols == 0.0 and G.powerup == Scr.cs_helice and G.yoshi == 0.0 and isduck == 0.0 and walljump == 0.0 and holding != 3.0 and inclown == 0.0 and (helice_fly == 0.0 or helice_fly == 2.0):
		triple_jump = 0.0
		triple_count = 0.0
		image_index = 0.0
		if helice_fly == 0.0:
			vspeed = -1.0
			helice_fly = 1.0
			fly_cap = 1.0
			jumpnow = 1.0
			state = 2.0
			isduck = 0.0
			y -= 1.0
			GM.audio_play_sound(A.snd_NSMBU_helice, 0.0, false)
			GM.audio_play_sound(A.snd_NSMBU_helice_voice, 0.0, false)
		elif helice_fly == 2.0 or (helice_fly == 3.0 and helice_fly_temp == 1.0):
			helice_fly = 3.0
			GM.audio_play_sound(A.snd_NSMBU_helice_down_spin, 0.0, false)
	if fly_cap > 0.0:
		if fly_cap > 48.0:
			fly_cap = 0.0
		else:
			if ThemeRegistry.low_gravity():
				if fly_cap > 36.0 and vspeed < 0.0:
					vspeed += 0.05
				elif vspeed < -2.8:
					vspeed = -2.8
				else:
					vspeed -= 0.5
			elif fly_cap > 38.0 and vspeed < 0.0:
				vspeed += 0.05
			elif vspeed < -3.2:
				vspeed = -3.2
			else:
				vspeed -= 0.5
			fly_cap += 1.0
			jumpnow = 1.0
	if input_down(InputAction.DOWN) and G.powerup == Scr.cs_helice and ((helice_fly > 1.0 and helice_fly != 5.0) or (helice_fly == 1.0 and fly_cap > 15.0)):
		if helice_fly != 4.0:
			GM.audio_stop_sound(A.snd_NSMBU_helice_drill_spin)
			GM.audio_play_sound(A.snd_NSMBU_helice_drill_spin, 0.0, false)
		if helice_fly == 1.0:
			vspeed = 0.5
			fly_cap = 0.0
		helice_fly = 4.0
	elif vspeed > 0.5 and helice_fly == 4.0 and G.powerup == Scr.cs_helice:
		helice_fly = 2.0
	# Retain the classic glide sound timing across propeller-fall animation variants.
	if image_index > 9.0 and helice_fly == 2.0 and (not GM.audio_is_playing(A.snd_NSMBU_helice_planear)):
		GM.audio_play_sound(A.snd_NSMBU_helice_planear, 1.0, true)
	elif helice_fly != 2.0 and GM.audio_is_playing(A.snd_NSMBU_helice_planear):
		GM.audio_stop_sound(A.snd_NSMBU_helice_planear)
	if G.powerup == Scr.cs_arcon and sprite_index == A.spr_NSMBU_mario_arcon_fly_d and (not GM.audio_is_playing(A.snd_NSMBU_squirrel_plan)):
		GM.audio_play_sound(A.snd_NSMBU_squirrel_plan, 1.0, true)
	elif sprite_index != A.spr_NSMBU_mario_arcon_fly_d and sprite_index != A.spr_NSMBU_mario_arcon_airspin and GM.audio_is_playing(A.snd_NSMBU_squirrel_plan):
		GM.audio_stop_sound(A.snd_NSMBU_squirrel_plan)
	if input_pressed(InputAction.SECONDARY_JUMP) and G.apariencia == Scr.NSMBU and disablecontrols == 0.0 and state == 2.0 and G.yoshi == 0.0 and airspin == 0.0 and walljump != 1.0 and inclown == 0.0 and groundpount != 1.0 and stompstyle == 0.0 and (G.powerup != Scr.cs_arcon or doublejump == 2.0 or holding == 2.0) and (G.powerup != Scr.cs_helice or helice_fly == 5.0):
		if triple_jump == 0.0:
			image_index = 0.0
		airspin = 1.0
		groundpount = 0.0
		gp_limit = 0.0
		GM.audio_play_sound(A.snd_NSMBU_airspin, 0.0, false)
	PlayerMovement.check_jump_release(self)
	if isduck == 1.0 and state != 2.0:
		if slide == 1.0:
			if hspeed > 0.0:
				hspeed -= 0.005
			if hspeed < 0.0:
				hspeed += 0.005
			if absf(hspeed) < 0.005:
				hspeed = 0.0
		elif snow == 1.0:
			if hspeed > 0.0:
				hspeed -= 0.02
			if hspeed < 0.0:
				hspeed += 0.02
			if absf(hspeed) < 0.02:
				hspeed = 0.0
		else:
			if hspeed > 0.0:
				hspeed -= 0.05
			if hspeed < 0.0:
				hspeed += 0.05
			if absf(hspeed) < 0.05:
				hspeed = 0.0
	else:
		if input_down(InputAction.RIGHT) and (not input_down(InputAction.LEFT)) and disablecontrols == 0.0 and (walljump_ex == 0.0 or (walljump_ex == 1.0 and hspeed > 0.0)):
			if (sprite_index == A.spr_NSMBU_mario_arcon_fly_start or sprite_index == A.spr_NSMBU_mario_arcon_fly) and direct == -1.0:
				sprite_index = A.spr_NSMBU_mario_arcon_fly_turn
				image_index = 15.0
			PlayerMovement.accelerate(self, 1.0, 0.075)
			if walljump == 0.0:
				direct = 1.0
			direct_turn = 1.0
		elif input_down(InputAction.LEFT) and (not input_down(InputAction.RIGHT)) and disablecontrols == 0.0 and (walljump_ex == 0.0 or (walljump_ex == 1.0 and hspeed < 0.0)):
			if (sprite_index == A.spr_NSMBU_mario_arcon_fly_start or sprite_index == A.spr_NSMBU_mario_arcon_fly) and direct == 1.0:
				sprite_index = A.spr_NSMBU_mario_arcon_fly_turn
				image_index = 0.0
			PlayerMovement.accelerate(self, -1.0, 0.075)
			if walljump == 0.0 and sprite_index != A.spr_NSMBU_mario_arcon_fly_turn:
				direct = -1.0
			direct_turn = -1.0
		elif state != 2.0 or (G.powerup == Scr.cs_helice and helice_fly > 0.0 and helice_fly < 5.0):
			PlayerMovement.friction(self, 0.005 if snow == 1.0 else 0.05)
		PlayerMovement.limit_ground_speed(self)
	if state == 2.0 or statedelay > 0.0:
		if pmeter < 6.0 and triple_jump != 0.0:
			triple_jump = 0.0
		if vspeed > 0.0 and isduck == 0.0 and groundpount == 0.0 and walljump == 0.0 and (helice_fly == 0.0 or helice_fly == 5.0) and holding == 0.0 and G.yoshi == 0.0:
			if input_down(InputAction.RIGHT) and direct == 1.0:
				if collision_line(bbox_right, (bbox_top + 4.0), (bbox_right + 2.0), (bbox_bottom - 4.0), A.obj_solid, false, true) != null or collision_line(bbox_right, (bbox_top + 4.0), (bbox_right + 2.0), (bbox_bottom - 4.0), A.obj_physicssolid, false, true) != null or collision_line(bbox_right, (bbox_top + 4.0), (bbox_right + 2.0), (bbox_bottom - 4.0), A.obj_bullebill_base, false, true) != null or collision_line(bbox_right, (bbox_top + 4.0), (bbox_right + 2.0), (bbox_bottom - 4.0), A.obj_onewaygate_left, false, true) != null:
					walljump = 1.0
					airspin = 0.0
					airspin_count = 0.0
					jump_number = 1.0
					triple_jump = 0.0
					triple_count = 0.0
					if doublejump == 1.0 or doublejump == 2.0:
						disable_doublejump = 1.0
					doublejump = 0.0
					if G.powerup != Scr.cs_arcon:
						GM.audio_play_sound(A.snd_NSMBU_desllizarse_walljump, 1.0, true)
				else:
					walljump = 0.0
					arcon_slide = 0.0
			elif input_down(InputAction.LEFT) and direct == -1.0:
				if collision_line((bbox_left - 1.0), (bbox_top + 4.0), bbox_left, (bbox_bottom - 4.0), A.obj_solid, false, true) != null or collision_line((bbox_left - 1.0), (bbox_top + 4.0), bbox_left, (bbox_bottom - 4.0), A.obj_physicssolid, false, true) != null or collision_line((bbox_left - 1.0), (bbox_top + 4.0), bbox_left, (bbox_bottom - 4.0), A.obj_bullebill_base, false, true) != null or collision_line((bbox_left - 1.0), (bbox_top + 4.0), bbox_left, (bbox_bottom - 4.0), A.obj_onewaygate_right, false, true) != null:
					walljump = 1.0
					airspin = 0.0
					airspin_count = 0.0
					jump_number = 1.0
					triple_jump = 0.0
					triple_count = 0.0
					if doublejump == 1.0 or doublejump == 2.0:
						disable_doublejump = 1.0
					doublejump = 0.0
					if G.powerup != Scr.cs_arcon:
						GM.audio_play_sound(A.snd_NSMBU_desllizarse_walljump, 1.0, true)
				else:
					walljump = 0.0
					arcon_slide = 0.0
					GM.audio_stop_sound(A.snd_NSMBU_desllizarse_walljump)
			else:
				walljump = 0.0
				arcon_slide = 0.0
				GM.audio_stop_sound(A.snd_NSMBU_desllizarse_walljump)
		if walljump == 1.0:
			if state < 2.0 or isswim == 1.0:
				walljump = 0.0
			if (direct < 0.0 and (collision_line((bbox_left - 1.0), (bbox_top + 4.0), bbox_left, (bbox_bottom - 1.0), A.obj_solid, false, true) == null) and (collision_line((bbox_left - 1.0), (bbox_top + 4.0), bbox_left, (bbox_bottom - 1.0), A.obj_physicssolid, false, true) == null) and (collision_line((bbox_left - 1.0), (bbox_top + 4.0), bbox_left, (bbox_bottom - 1.0), A.obj_bullebill_base, false, true) == null) and (collision_line((bbox_left - 1.0), (bbox_top + 4.0), bbox_left, (bbox_bottom - 1.0), A.obj_onewaygate_right, false, true) == null)) or (direct > 0.0 and (collision_line(bbox_right, (bbox_top + 4.0), (bbox_right + 2.0), (bbox_bottom - 1.0), A.obj_solid, false, true) == null) and (collision_line(bbox_right, (bbox_top + 4.0), (bbox_right + 2.0), (bbox_bottom - 1.0), A.obj_physicssolid, false, true) == null) and (collision_line(bbox_right, (bbox_top + 4.0), (bbox_right + 2.0), (bbox_bottom - 1.0), A.obj_bullebill_base, false, true) == null) and (collision_line(bbox_right, (bbox_top + 4.0), (bbox_right + 2.0), (bbox_bottom - 1.0), A.obj_onewaygate_left, false, true) == null)):
				walljump = 0.0
				if state == 2.0:
					image_index = 23.0
				GM.audio_stop_sound(A.snd_NSMBU_desllizarse_walljump)
			if stompstyle == 0.0:
				if G.powerup == Scr.cs_arcon and arcon_slide < 120.0:
					gravity = 0.0
					vspeed = 0.0
					arcon_slide += 1.0
				else:
					if ThemeRegistry.low_gravity():
						gravity = 0.1
						if vspeed > 1.0:
							vspeed = 1.0
					else:
						gravity = 0.2
						if vspeed > 1.6:
							vspeed = 1.6
					if polvo < 6.0:
						polvo += 1.0
					else:
						if direct == 1.0:
							for inst in GM.with_list(GM.instance_create(x, y, A.obj_smoke)):
								inst.image_speed = 0.8
						else:
							for inst in GM.with_list(GM.instance_create((x - 16.0), y, A.obj_smoke)):
								inst.image_speed = 0.8
						polvo = 0.0
			if input_pressed(InputAction.JUMP):
				if ThemeRegistry.low_gravity():
					vspeed = -2.625
				else:
					vspeed = -3.625
				jumpnow = 1.0
				stompstyle = 0.0
				image_index = 0.0
				walljump_ex = 1.0
				alarm[4] = 20.0
				alarm[11] = 10.0
				if direct > 0.0:
					hspeed = -2.625
					walljump = 2.0
					direct = -1.0
					GM.audio_play_sound(GM.choose(A.snd_NSMBU_walljump1, A.snd_NSMBU_walljump2), 1.0, false)
					for inst in GM.with_list(GM.instance_create(bbox_right, y, A.obj_smoke)):
						inst.sprite_index = A.spr_NSMBU_smoke_wall
						inst.direct = -1.0
				elif direct < 0.0:
					hspeed = 2.625
					walljump = 2.0
					direct = 1.0
					GM.audio_play_sound(GM.choose(A.snd_NSMBU_walljump1, A.snd_NSMBU_walljump2), 1.0, false)
					for inst in GM.with_list(GM.instance_create(bbox_left, y, A.obj_smoke)):
						inst.sprite_index = A.spr_NSMBU_smoke_wall
						inst.direct = 1.0
			elif input_pressed(InputAction.SECONDARY_JUMP):
				if ThemeRegistry.low_gravity():
					vspeed = -2.625
				else:
					vspeed = -3.625
				jumpnow = 1.0
				stompstyle = 1.0
				walljump_ex = 1.0
				alarm[4] = 20.0
				alarm[11] = 20.0
				if direct > 0.0:
					hspeed = -2.625
					walljump = 2.0
					direct = -1.0
					GM.audio_play_sound(A.snd_NSMBU_spinjump, 1.0, false)
					for inst in GM.with_list(GM.instance_create(bbox_right, y, A.obj_smoke)):
						inst.sprite_index = A.spr_NSMBU_smoke_wall
						inst.direct = -1.0
				elif direct < 0.0:
					hspeed = 2.625
					walljump = 2.0
					direct = 1.0
					GM.audio_play_sound(A.snd_NSMBU_spinjump, 1.0, false)
					for inst in GM.with_list(GM.instance_create(bbox_left, y, A.obj_smoke)):
						inst.sprite_index = A.spr_NSMBU_smoke_wall
						inst.direct = 1.0
		else:
			if ThemeRegistry.low_gravity():
				gravity = 0.05
				if airspin == 1.0 and vspeed > 0.0:
					gravity = 0.05
					if vspeed > 0.2:
						vspeed = 0.2
				elif groundpount == 2.0:
					if vspeed > 4.0:
						vspeed = 4.0
				elif helice_fly > 1.0 and helice_fly < 5.0:
					match helice_fly:
						2.0:
							if helice_temp == 0.0:
								gravity = 0.1
								if vspeed > 0.4:
									vspeed = 0.4
								if helice_cont == 9.0:
									helice_temp = 1.0
								else:
									helice_cont += 0.5
							else:
								gravity = 0.1
								if vspeed > 0.6:
									vspeed = 0.6
								if helice_cont == 0.0:
									helice_temp = 0.0
								else:
									helice_cont -= 0.5
						3.0:
							gravity = 0.05
							if vspeed > 0.4:
								vspeed = 0.4
						4.0:
							gravity = 0.6
							if vspeed > 4.0:
								vspeed = 4.0
				elif vspeed > 2.0:
					vspeed = 2.0
			elif vspeed > -1.0 or jumpnow != 1.0:
				if helice_fly > 1.0 and helice_fly < 5.0:
					match helice_fly:
						2.0:
							if helice_temp == 0.0:
								gravity = 0.1
								if vspeed > 0.8:
									vspeed = 0.8
								if helice_cont == 9.0:
									helice_temp = 1.0
								else:
									helice_cont += 0.5
							else:
								gravity = 0.1
								if vspeed > 1.2:
									vspeed = 1.2
								if helice_cont == 0.0:
									helice_temp = 0.0
								else:
									helice_cont -= 0.5
						3.0:
							gravity = 0.05
							if vspeed > 0.8:
								vspeed = 0.8
						4.0:
							gravity = 0.6
							if vspeed > 6.0:
								vspeed = 6.0
				elif airspin == 1.0 and vspeed > 0.0:
					gravity = 0.05
					if vspeed > 0.5:
						vspeed = 0.5
				elif groundpount == 2.0:
					gravity = 0.6
				else:
					gravity = 0.3
				if jumpnow == 1.0:
					jumpnow = 2.0
			elif airspin == 1.0 and vspeed > 0.0:
				gravity = 0.05
				if vspeed > 0.5:
					vspeed = 0.5
			elif groundpount == 2.0:
				gravity = 0.2
			else:
				gravity = 0.1
			if G.powerup == Scr.cs_arcon:
				if doublejump > 0.0 or (input_down(InputAction.JUMP) and vspeed > 0.0 and (holding == 0.0 or holding == 2.0) and stompstyle == 0.0 and airspin == 0.0 and isduck == 0.0 and groundpount == 0.0 and walljump == 0.0):
					gravity /= 2.0
					if vspeed > 0.8:
						vspeed = 0.8
					triple_jump = 0.0
					triple_count = 0.0
	if G.powerup == Scr.cs_arcon and input_pressed(InputAction.SECONDARY_JUMP) and (not GM.instance_exists(A.obj_kuribo_drybones)) and disablecontrols == 0.0 and groundpount == 0.0 and doublejump == 0.0 and holding == 0.0 and inclown == 0.0 and stompstyle == 0.0 and airspin == 0.0 and walljump == 0.0 and holding != 3.0 and isduck == 0.0 and disable_doublejump == 0.0:
		doublejump = 1.0
		GM.audio_play_sound(A.snd_NSMBU_squirrel_imp, 0.0, false)
		for inst in GM.with_list(GM.instance_create(x, (y + 32.0), A.obj_smoke)):
			inst.sprite_index = A.spr_smoke_doublejump
			inst.direct = self.direct
			inst.image_speed = 0.5
		squirrel_fly = 1.0
		vspeed = 0.0
		hspeed = (1.0 * direct)
		image_index = 0.0
	if squirrel_fly > 0.0:
		if squirrel_fly > 8.0:
			squirrel_fly = 0.0
		else:
			if ThemeRegistry.low_gravity():
				if squirrel_fly > 3.0 and vspeed < 0.0:
					vspeed += 0.15
				elif vspeed < -2.4:
					vspeed = -2.4
				else:
					vspeed -= 1.0
			elif squirrel_fly > 4.0 and vspeed < 0.0:
				vspeed += 0.05
			elif vspeed < -3.0:
				vspeed = -3.0
			else:
				vspeed -= 1.0
			squirrel_fly += 1.0
			jumpnow = 1.0
	PlayerClimbing.attach_nsmbu(self, true)
	if stompstyle == 1.0:
		if state != 2.0:
			stompstyle = 0.0


# from objects/obj_mario/Other_13.gml
## Advances the player's swimming state.
## Preserves the collision context shared by the player and the movement components.
func _user_3() -> void:
	if _controller_profile() == ControllerProfile.NSMBU:
		_swimming_nsmbu()
	else:
		_swimming_classic()


func _swimming_classic() -> void:
	var posy: float
	# / @description Mario's swimming step event
	col_enemigos = collision_rectangle(
		bbox_left, (bbox_bottom + 1.0), bbox_right, (bbox_bottom + 1.0), A.obj_enemyparent, false, false
	) as EnemyBase
	if (Scr.scr_canpull(self) > 0.5 and ((not GM.instance_exists(A.obj_puller)) and (holding == 0.0))):
		enemigo = collision_rectangle(
			bbox_left, bbox_bottom, bbox_right, (bbox_bottom + 1.0), A.obj_enemyparent, false, false
		) as EnemyBase
		hold = collision_rectangle(bbox_left, bbox_bottom, bbox_right, (bbox_bottom + 1.0), A.obj_holdparent, false, false)
		nube = collision_rectangle(bbox_left, bbox_bottom, bbox_right, (bbox_bottom + 1.0), A.obj_nube, false, false)
		if nube != null:
			GM.audio_play_sound(A.snd_SMB2_get, 0.0, false)
			c_nube = GM.instance_create(x, y, A.obj_puller)
			c_nube.set("cloud", 1.0)
			c_nube.set("obj", nube)
		elif enemigo != null and ((enemigo.hardness < 99.0) or (enemigo.object_index == A.obj_banzaibill)):
			GM.audio_play_sound(A.snd_SMB2_get, 0.0, false)
			c_enemy = GM.instance_create(x, y, A.obj_puller)
			c_enemy.set("enemy", 1.0)
			c_enemy.set("obj", enemigo)
		elif hold != null and ((hold.object_index != A.obj_pswitch) and (hold.object_index != A.obj_spring)):
			GM.audio_play_sound(A.snd_SMB2_get, 0.0, false)
			c_enemy = GM.instance_create(x, y, A.obj_puller)
			c_enemy.set("held", 1.0)
			c_enemy.set("obj", hold)
		elif ThemeRegistry.current().snow_landing:
			GM.audio_play_sound(A.snd_SMB2_get, 0.0, false)
			for inst in GM.with_list(GM.instance_create(x, y, A.obj_puller)):
				inst.set("snowball", 1.0)
	if gravity == 0.0 and collision_rectangle(bbox_left, (bbox_bottom + 1.0), bbox_right, (bbox_bottom + 1.0), A.obj_solidtop, false, false) != null or (collision_rectangle(bbox_left, bbox_bottom + 1.0, bbox_right, bbox_bottom + 1.5, A.obj_slopeparent, true, false) != null) or (col_enemigos != null and ((G.powerup == PowerupDef.SMB2_CODE) and ((col_enemigos.stomp != 1.0) and ((col_enemigos.stomp != 2.0) and (col_enemigos.stomp != 5.0))))):
		if vspeed >= 0.0 and (not _has_active_transform()):
			statedelay = 0.0
			if hspeed == 0.0:
				state = 0.0
			else:
				state = 1.0
			if G.yoshi == 0.0 and (collision_rectangle((bbox_left + 3.0), (bbox_bottom + 1.0), (bbox_right - 3.0), (bbox_bottom + 1.0), A.obj_modelsizable, false, false) == null) and (collision_rectangle((bbox_left + 3.0), (bbox_bottom + 1.0), (bbox_right - 3.0), (bbox_bottom + 1.0), A.obj_modelsolid, false, false) == null) and (collision_rectangle((bbox_left + 3.0), (bbox_bottom + 1.0), (bbox_right - 3.0), (bbox_bottom + 1.0), A.obj_rockparent, false, false) == null) and (collision_rectangle(bbox_left, (bbox_top + 8.0), bbox_right, (bbox_bottom + 1.0), A.obj_pinchos, false, false) != null or collision_rectangle(bbox_left, (bbox_top + 8.0), bbox_right, (bbox_bottom + 1.0), A.obj_muncher, false, false) != null):
				take_contact_damage()
		elif vspeed < 0.0:
			state = 2.0
		if groundpount == 1.0:
			groundpount = 0.0
		if down_atack == 0.0 and disablecontrols == 2.0:
			disablecontrols = 0.0
	else:
		statedelay += 1.0
		if statedelay > 4.0:
			state = 2.0
		gravity = 0.03
	if G.powerup == Scr.cs_frog:
		gravity = 0.0
		if input_down(InputAction.RUN_GRAB) or G.key_br == 1.0:
			hspeedmax = 2.0
		else:
			hspeedmax = 1.0
		if input_down(InputAction.LEFT) and isduck == 0.0 and (not input_down(InputAction.RIGHT)):
			hspeed += -0.2
			direct = -1.0
			swimtype = 0.0
			if image_index > 1.0 and image_index < 1.5:
				GM.audio_stop_sound(Scr.scr_swim(self))
				GM.audio_play_sound(Scr.scr_swim(self), 0.0, false)
		elif input_down(InputAction.RIGHT) and isduck == 0.0 and (not input_down(InputAction.LEFT)):
			hspeed += 0.2
			direct = 1.0
			swimtype = 0.0
			if image_index > 1.0 and image_index < 1.5:
				GM.audio_stop_sound(Scr.scr_swim(self))
				GM.audio_play_sound(Scr.scr_swim(self), 0.0, false)
		else:
			hspeed = (maxf(0.0, (absf(hspeed) - 0.2)) * GM.gm_sign(hspeed))
			if hspeed < 0.2 and hspeed > -0.2:
				hspeed = 0.0
		if input_down(InputAction.UP):
			vspeed += -0.2
			if hspeed == 0.0:
				swimtype = 1.0
			if image_index > 1.0 and image_index < 1.5:
				GM.audio_stop_sound(Scr.scr_swim(self))
				GM.audio_play_sound(Scr.scr_swim(self), 0.0, false)
		elif input_down(InputAction.DOWN):
			if hspeed == 0.0:
				swimtype = 2.0
			if collision_rectangle(bbox_left, bbox_bottom, bbox_right, (bbox_bottom + 1.0), A.obj_solidtop, false, false) != null or collision_rectangle(bbox_left, bbox_bottom, bbox_right, (bbox_bottom + 1.0), A.obj_slopeparent, true, false) != null:
				vspeed = 0.0
			else:
				vspeed += 0.2
			if image_index > 1.0 and image_index < 1.5:
				GM.audio_stop_sound(Scr.scr_swim(self))
				GM.audio_play_sound(Scr.scr_swim(self), 0.0, false)
		else:
			vspeed = (maxf(0.0, (absf(vspeed) - 0.2)) * GM.gm_sign(vspeed))
			if vspeed < 0.2 and vspeed > -0.2:
				vspeed = 0.0
		if input_pressed(InputAction.SECONDARY_JUMP) and disablecontrols == 0.0 and holding == 3.0 and G.yoshi > 0.0:
			vspeed = -2.0
			GM.audio_play_sound(Scr.scr_swim(self), 0.0, false)
			state = 2.0
			isduck = 0.0
			G.yoshi = 0.0
			holding = 0.0
			if GM.instance_exists(A.obj_kuriboshoe):
				var _o1: GMObject = GM.other
				GM.other = self
				for inst in GM.with_list(A.obj_kuriboshoe):
					inst.event_user(0)
				GM.other = _o1
		if hspeed > hspeedmax:
			hspeed = hspeedmax
		if hspeed < (-hspeedmax):
			hspeed = (-hspeedmax)
		if vspeed > hspeedmax:
			vspeed = hspeedmax
		if vspeed < (-hspeedmax):
			vspeed = (-hspeedmax)
	else:
		if holding == 0.0 or holding == 3.0:
			if vspeed > 1.0:
				vspeed = 1.0
			if vspeed < -1.5:
				vspeed = -1.5
			if input_pressed(InputAction.JUMP) and disablecontrols == 0.0:
				if state < 2.0:
					vspeed = -1.0
				elif vspeed > 0.0:
					vspeed = (-(vspeed + 0.18))
				else:
					vspeed -= 0.6
				if G.powerup == Scr.cs_link and arrow > 0.0:
					if sprite_index != Scr.scr_link_arrow_swim(self, arrow):
						image_index = 0.0
					sprite_index = Scr.scr_link_arrow_swim(self, arrow)
				else:
					if sprite_index != Scr.scr_marioswim(self):
						image_index = 0.0
					sprite_index = Scr.scr_marioswim(self)
				GM.audio_stop_sound(Scr.scr_swim(self))
				GM.audio_play_sound(Scr.scr_swim(self), 0.0, false)
				state = 2.0
				isduck = 0.0
				isduckhold = 0.0
			if input_released(InputAction.JUMP) and new_swim == 1.0:
				new_swim = 0.0
				sprite_index = Scr.scr_NSMBU_swim(self)
				image_index = 8.0
			if input_pressed(InputAction.SECONDARY_JUMP) and disablecontrols == 0.0 and holding == 3.0 and G.yoshi > 0.0:
				vspeed = -1.0
				GM.audio_stop_sound(Scr.scr_swim(self))
				GM.audio_play_sound(Scr.scr_swim(self), 0.0, false)
				state = 2.0
				isduck = 0.0
				isduckhold = 0.0
				G.yoshi = 0.0
				holding = 0.0
				if GM.instance_exists(A.obj_yoshi2):
					var _o2: GMObject = GM.other
					GM.other = self
					for inst in GM.with_list(A.obj_yoshi2):
						inst.event_user(1)
					GM.other = _o2
				if GM.instance_exists(A.obj_kuriboshoe):
					stompstyle = 0.0
					var _o3: GMObject = GM.other
					GM.other = self
					for inst in GM.with_list(A.obj_kuriboshoe):
						inst.event_user(0)
					GM.other = _o3
			if input_down(InputAction.RIGHT) and (not input_down(InputAction.LEFT)) and disablecontrols == 0.0 and (isduck == 0.0 or state == 2.0):
				hspeed += 0.05
				direct = 1.0
			elif input_down(InputAction.LEFT) and (not input_down(InputAction.RIGHT)) and disablecontrols == 0.0 and (isduck == 0.0 or state == 2.0):
				hspeed -= 0.05
				direct = -1.0
			else:
				if hspeed > 0.0:
					hspeed -= 0.05
				if hspeed < 0.0:
					hspeed += 0.05
				if absf(hspeed) < 0.05:
					hspeed = 0.0
			if G.powerup == Scr.cs_link:
				if input_down(InputAction.RUN_GRAB):
					if input_pressed(InputAction.UP) and (not GM.instance_exists(A.obj_link_bomb)) and (not place_meeting(x, y, A.obj_door)) and (not place_meeting(x, y, A.obj_door_exit)) and (not place_meeting(x, y, A.obj_door_switch)) and (not place_meeting(x, y, A.obj_door_switch_exit)) and (not place_meeting(x, y, A.obj_door_lock)) and (not place_meeting(x, y, A.obj_door_lock_exit)) and disablecontrols == 0.0 and isduck == 0.0 and holding == 0.0 and state < 3.0 and G.yoshi == 0.0 and inclown != 1.0 and down_atack == 0.0 and dash_atack == 0.0 and arrow == 0.0:
						GM.audio_play_sound(A.snd_SMB_link_pull, 0.0, false)
						holding = 2.0
						GM.instance_create(x, (y + 1.0), A.obj_link_bomb)
				if input_down(InputAction.SECONDARY_JUMP) and GM.instance_number(A.obj_link_arrow) < 2 and disablecontrols == 0.0 and isduck == 0.0 and holding == 0.0 and G.yoshi == 0.0 and inclown != 1.0 and down_atack == 0.0 and dash_atack == 0.0 and arrow == 0.0:
					arrow = 2.0
					GM.instance_create(x, y, A.obj_link_arrow_anim)
				if arrow > 0.0 and arrow_ready == 1.0:
					if input_pressed(InputAction.UP) and (not input_down(InputAction.DOWN)):
						if arrow > 1.0:
							arrow -= 1.0
					elif input_pressed(InputAction.DOWN) and (not input_down(InputAction.UP)):
						if arrow < 3.0:
							arrow += 1.0
				if arrow > 0.0 and (input_released(InputAction.SECONDARY_JUMP) or state == 4.0 or G.powerup != Scr.cs_link):
					if arrow_ready == 1.0:
						match arrow:
							1.0:
								posy = 20.0
							2.0:
								posy = 23.0
							3.0:
								posy = 25.0
						for inst in GM.with_list(GM.instance_create((x + (6.0 * direct)), (y + posy), A.obj_link_arrow)):
							inst.set("direct", self.direct)
							inst.set("type", self.arrow)
					arrow = 0.0
					arrow_ready = 0.0
		else:
			vspeed -= 0.5
			if vspeed < -1.0:
				vspeed = -1.0
			if vspeed > 1.0:
				vspeed = 1.0
			if input_pressed(InputAction.DOWN) and disablecontrols == 0.0:
				GM.audio_stop_sound(Scr.scr_swim(self))
				GM.audio_play_sound(Scr.scr_swim(self), 0.0, false)
			if input_down(InputAction.DOWN) and disablecontrols == 0.0:
				if vspeed < 0.0:
					vspeed = ((-vspeed) + 0.18)
				else:
					vspeed += 0.6
			if input_down(InputAction.RIGHT) and (not input_down(InputAction.LEFT)) and disablecontrols == 0.0 and (isduck == 0.0 or state == 2.0):
				hspeed += 0.05
				direct = 1.0
			elif input_down(InputAction.LEFT) and (not input_down(InputAction.RIGHT)) and disablecontrols == 0.0 and (isduck == 0.0 or state == 2.0):
				hspeed -= 0.05
				direct = -1.0
			elif direct == 1.0:
				hspeed += 0.05
				if hspeed > 0.5:
					hspeed = 0.5
			else:
				hspeed -= 0.05
				if hspeed < -0.5:
					hspeed = -0.5
		if state == 2.0:
			if hspeed > 1.0:
				hspeed = 1.0
			if hspeed < -1.0:
				hspeed = -1.0
		else:
			if hspeed > 0.5:
				hspeed = 0.5
			if hspeed < -0.5:
				hspeed = -0.5
	if noisy == 1.0:
		noisy = 0.0
		GM.audio_stop_sound(Scr.scr_swim(self))
	PlayerClimbing.attach_classic(self, false)
	PlayerSwimming.leave_surface(self)
	if G.yoshi != 2.0:
		stompstyle = 0.0


func _swimming_nsmbu() -> void:
	if gravity == 0.0 and collision_rectangle(bbox_left, (bbox_bottom + 1.0), bbox_right, (bbox_bottom + 1.0), A.obj_solidtop, false, false) != null:
		if vspeed >= 0.0 and (not _has_active_transform()):
			statedelay = 0.0
			if hspeed == 0.0:
				state = 0.0
			else:
				state = 1.0
			if G.yoshi == 0.0 and (collision_rectangle((bbox_left + 3.0), (bbox_bottom + 1.0), (bbox_right - 3.0), (bbox_bottom + 1.0), A.obj_modelsizable, false, false) == null) and (collision_rectangle((bbox_left + 3.0), (bbox_bottom + 1.0), (bbox_right - 3.0), (bbox_bottom + 1.0), A.obj_modelsolid, false, false) == null) and (collision_rectangle((bbox_left + 3.0), (bbox_bottom + 1.0), (bbox_right - 3.0), (bbox_bottom + 1.0), A.obj_rockparent, false, false) == null) and (collision_rectangle(bbox_left, (bbox_top + 8.0), bbox_right, (bbox_bottom + 1.0), A.obj_pinchos, false, false) != null or collision_rectangle(bbox_left, (bbox_top + 8.0), bbox_right, (bbox_bottom + 1.0), A.obj_muncher, false, false) != null):
				take_contact_damage()
		elif vspeed < 0.0:
			state = 2.0
		if groundpount == 1.0:
			groundpount = 0.0
	else:
		statedelay += 1.0
		if statedelay > 4.0:
			state = 2.0
		gravity = 0.03
	flip = 0.0
	helice_fly = 0.0
	if GM.audio_is_playing(A.snd_NSMBU_helice_planear):
		GM.audio_stop_sound(A.snd_NSMBU_helice_planear)
	if G.powerup == Scr.cs_penguin:
		gravity = 0.0
		if hspeedmax > 1.0:
			hspeedmax -= 0.005
		else:
			hspeedmax = 1.0
		if input_pressed(InputAction.JUMP) and disablecontrols == 0.0:
			match swimtype:
				0.0:
					hspeed = (3.0 * direct)
				1.0:
					vspeed = -3.0
					hspeed = 0.0
				2.0:
					vspeed = 3.0
					hspeed = 0.0
			if sprite_index != A.spr_NSMBU_mario_penguin_swim or (sprite_index == A.spr_NSMBU_mario_penguin_swim and image_index > (image_number - 4.0)):
				image_index = 0.0
			sprite_index = A.spr_NSMBU_mario_penguin_swim
			image_speed = 0.5
			GM.audio_stop_sound(Scr.scr_swim(self))
			GM.audio_play_sound(Scr.scr_swim(self), 0.0, false)
			state = 2.0
			isduck = 0.0
			isduckhold = 0.0
			new_swim = 0.0
			hspeedmax = 2.0
		if input_down(InputAction.LEFT) and isduck == 0.0 and (not input_down(InputAction.RIGHT)):
			hspeed += -0.2
			direct = -1.0
			swimtype = 0.0
		elif input_down(InputAction.RIGHT) and isduck == 0.0 and (not input_down(InputAction.LEFT)):
			hspeed += 0.2
			direct = 1.0
			swimtype = 0.0
		else:
			if hspeed > 0.0:
				hspeed -= 0.04
			elif hspeed < 0.0:
				hspeed += 0.04
			if absf(hspeed) < 0.04:
				hspeed = 0.0
		if input_down(InputAction.UP):
			vspeed += -0.2
			swimtype = 1.0
		elif input_down(InputAction.DOWN):
			swimtype = 2.0
			if collision_rectangle(bbox_left, bbox_bottom, bbox_right, (bbox_bottom + 1.0), A.obj_solidtop, false, false) != null:
				vspeed = 0.0
			else:
				vspeed += 0.2
		else:
			if vspeed > 0.0:
				vspeed -= 0.04
			elif vspeed < 0.0:
				vspeed += 0.04
			if absf(vspeed) < 0.04:
				vspeed = 0.0
		if input_pressed(InputAction.SECONDARY_JUMP) and disablecontrols == 0.0 and holding == 3.0 and G.yoshi > 0.0:
			vspeed = -2.0
			GM.audio_play_sound(Scr.scr_swim(self), 0.0, false)
			state = 2.0
			isduck = 0.0
			G.yoshi = 0.0
			holding = 0.0
			if GM.instance_exists(A.obj_kuriboshoe):
				var _o13: GMObject = GM.other
				GM.other = self
				for inst in GM.with_list(A.obj_kuriboshoe):
					inst.event_user(0)
				GM.other = _o13
		if hspeed > hspeedmax:
			hspeed = hspeedmax
		if hspeed < (-hspeedmax):
			hspeed = (-hspeedmax)
		if vspeed > hspeedmax:
			vspeed = hspeedmax
		if vspeed < (-hspeedmax):
			vspeed = (-hspeedmax)
	else:
		if holding == 0.0 or holding == 3.0:
			if new_swim == 1.0:
				if vspeed > 0.5:
					vspeed = 0.5
			elif vspeed > 1.0:
				vspeed = 1.0
			if vspeed < -1.5:
				vspeed = -1.5
			if input_pressed(InputAction.JUMP) and disablecontrols == 0.0:
				if state < 2.0:
					vspeed = -1.0
				elif vspeed > 0.0:
					vspeed = (-((vspeed + 0.18)))
				else:
					vspeed -= 0.6
				if sprite_index != Scr.scr_NSMBU_swim(self) or (sprite_index == Scr.scr_NSMBU_swim(self) and image_index > (image_number - 4.0)):
					image_index = 0.0
				sprite_index = Scr.scr_NSMBU_swim(self)
				image_speed = 0.9
				GM.audio_stop_sound(Scr.scr_swim(self))
				GM.audio_play_sound(Scr.scr_swim(self), 0.0, false)
				state = 2.0
				isduck = 0.0
				isduckhold = 0.0
				new_swim = 0.0
			if input_released(InputAction.JUMP) and new_swim == 1.0:
				new_swim = 0.0
				sprite_index = Scr.scr_NSMBU_swim(self)
				image_index = 8.0
			if input_pressed(InputAction.SECONDARY_JUMP) and disablecontrols == 0.0 and holding == 3.0 and G.yoshi > 0.0:
				vspeed = -1.0
				GM.audio_stop_sound(Scr.scr_swim(self))
				GM.audio_play_sound(Scr.scr_swim(self), 0.0, false)
				state = 2.0
				isduck = 0.0
				isduckhold = 0.0
				G.yoshi = 0.0
				holding = 0.0
				if GM.instance_exists(A.obj_yoshi2):
					var _o14: GMObject = GM.other
					GM.other = self
					for inst in GM.with_list(A.obj_yoshi2):
						inst.event_user(1)
					GM.other = _o14
				if GM.instance_exists(A.obj_kuriboshoe):
					stompstyle = 0.0
					var _o15: GMObject = GM.other
					GM.other = self
					for inst in GM.with_list(A.obj_kuriboshoe):
						inst.event_user(0)
					GM.other = _o15
			if input_down(InputAction.RIGHT) and (not input_down(InputAction.LEFT)) and disablecontrols == 0.0 and (isduck == 0.0 or state == 2.0):
				hspeed += 0.05
				direct = 1.0
			elif input_down(InputAction.LEFT) and (not input_down(InputAction.RIGHT)) and disablecontrols == 0.0 and (isduck == 0.0 or state == 2.0):
				hspeed -= 0.05
				direct = -1.0
			else:
				if hspeed > 0.0:
					hspeed -= 0.05
				if hspeed < 0.0:
					hspeed += 0.05
				if absf(hspeed) < 0.05:
					hspeed = 0.0
		else:
			vspeed -= 0.5
			if vspeed < -1.0:
				vspeed = -1.0
			if vspeed > 1.0:
				vspeed = 1.0
			if input_pressed(InputAction.DOWN) and disablecontrols == 0.0:
				GM.audio_stop_sound(Scr.scr_swim(self))
				GM.audio_play_sound(Scr.scr_swim(self), 0.0, false)
			if input_down(InputAction.DOWN) and disablecontrols == 0.0:
				vspeed = 1.0
			if input_down(InputAction.RIGHT) and (not input_down(InputAction.LEFT)) and disablecontrols == 0.0 and (isduck == 0.0 or state == 2.0):
				hspeed += 0.05
				direct = 1.0
			elif input_down(InputAction.LEFT) and (not input_down(InputAction.RIGHT)) and disablecontrols == 0.0 and (isduck == 0.0 or state == 2.0):
				hspeed -= 0.05
				direct = -1.0
			elif direct == 1.0:
				hspeed += 0.05
				if hspeed > 0.5:
					hspeed = 0.5
			else:
				hspeed -= 0.05
				if hspeed < -0.5:
					hspeed = -0.5
		if state == 2.0:
			if hspeed > 1.0:
				hspeed = 1.0
			if hspeed < -1.0:
				hspeed = -1.0
		else:
			if hspeed > 0.5:
				hspeed = 0.5
			if hspeed < -0.5:
				hspeed = -0.5
		if noisy == 1.0:
			noisy = 0.0
			GM.audio_stop_sound(Scr.scr_swim(self))
	PlayerClimbing.attach_nsmbu(self, false)
	PlayerSwimming.leave_surface(self)
	if G.yoshi != 2.0:
		stompstyle = 0.0


# from objects/obj_mario/Other_14.gml
## Advances climbing on vines and other climbable objects.
## GM.other is unused. Call super only to retain the base climbing behavior.
func _user_4() -> void:
	PlayerClimbing.advance(self)


# from objects/obj_mario/Other_15.gml
## Advances the wall-climb and wall-jump state.
## GM.other is unused. Call super only to retain the base wall behavior.
func _user_5() -> void:
	# / @description Mario's wall climbing + wall jumping step event
	# If Mario reaches the floor
	if collision_rectangle(bbox_left, bbox_bottom + 1.0, bbox_right, bbox_bottom + 1.5, A.obj_solidtop, false, false) != null or collision_rectangle(bbox_left, bbox_bottom + 1.0, bbox_right, bbox_bottom + 1.5, A.obj_slopeparent, true, false) != null:
		# Switch to the jump state
		state = 2.0
		# Disable variable jumping
		jumpnow = 0.0
		# Do not execute the rest of this event
		return


# from objects/obj_mario/Other_16.gml
## Enables temporary invincibility and schedules flashing and recovery.
## GM.other is unused. Call super to retain the default timers.
func _user_6() -> void:
	PlayerDamage.grant_protection(self)


# from objects/obj_mario/Other_17.gml
## Starts the player's kick animation.
## GM.other is unused. Call super to retain the default animation timing.
func _user_7() -> void:
	# / @description Make Mario kick something
	# Mario is now kicking
	iamkicking = 1.0
	# Set image_index to 0
	image_index = 0.0
	# Finish kicking animation
	if G.apariencia != Scr.NSMBU:
		alarm[6] = 16.0


# from objects/obj_mario/Other_18.gml
## Applies the heavy landing's shake and effects on grounded enemies.
## Preserves incoming GM.other. Call super to retain the base landing effects.
func _user_8() -> void:
	GM.audio_play_sound(A.snd_thwomp_original, 0.0, false)
	if GM.instance_exists(A.obj_levelmanager):
		for inst in GM.with_list(A.obj_levelmanager):
			inst.alarm[11] = 1.0
	if GM.instance_exists(A.obj_enemyparent):
		var _o1: GMObject = GM.other
		GM.other = self
		for inst: EnemyBase in GM.with_list(A.obj_enemyparent):
			if inst.vspeed == 0.0 and inst.hardness < 99.0 and inst.object_index != A.obj_grinder and inst.x < (GM.camera_get_view_x(GM.view_get_camera(0)) + 404.0) and inst.x > (GM.camera_get_view_x(GM.view_get_camera(0)) - 20.0) and inst.y > (GM.camera_get_view_y(GM.view_get_camera(0)) - 20.0) and inst.y < (GM.camera_get_view_y(GM.view_get_camera(0)) + 236.0):
				inst.dead_h = 1.0
				inst.defeat_from_contact()
		GM.other = _o1
	if GM.instance_exists(A.obj_boomboom):
		var _o2: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(A.obj_boomboom):
			if inst.vspeed == 0.0 and inst.x < (GM.camera_get_view_x(GM.view_get_camera(0)) + 404.0) and inst.x > (GM.camera_get_view_x(GM.view_get_camera(0)) - 20.0) and inst.y > (GM.camera_get_view_y(GM.view_get_camera(0)) - 20.0) and inst.y < (GM.camera_get_view_y(GM.view_get_camera(0)) + 236.0):
				inst.set("dead_h", 1.0)
				inst.event_user(0)
		GM.other = _o2
	if GM.instance_exists(A.obj_muncher):
		var _o3: GMObject = GM.other
		GM.other = self
		for inst in GM.with_list(A.obj_muncher):
			if inst.vspeed == 0.0 and inst.x < (GM.camera_get_view_x(GM.view_get_camera(0)) + 404.0) and inst.x > (GM.camera_get_view_x(GM.view_get_camera(0)) - 20.0) and inst.y > (GM.camera_get_view_y(GM.view_get_camera(0)) - 20.0) and inst.y < (GM.camera_get_view_y(GM.view_get_camera(0)) + 236.0):
				inst.set("dead_h", 1.0)
				inst.event_user(0)
		GM.other = _o3


# from objects/obj_mario/Other_24.gml
## Stops movement and power-up sounds during player teardown.
## GM.other is unused. Call super to retain base sound cleanup.
func _user_14() -> void:
	# / @description Stop these sounds from playing
	if skidnow == 1.0:
		GM.audio_stop_sound(Scr.scr_snd_skid(self))
	if noisy == 1.0:
		GM.audio_stop_sound(Scr.scr_swim(self))
	GM.audio_stop_sound(A.snd_NSMBU_desllizarse_walljump)
	GM.audio_stop_sound(A.snd_NSMBU_helice_planear)
	GM.audio_stop_sound(A.snd_NSMBU_squirrel_plan)
	GM.audio_stop_sound(A.snd_NSMBU_vine_up)


# from objects/obj_mario/Other_25.gml
## Resets the player's flight, spin, and jump state on landing.
## GM.other is unused. Call super to retain the base reset.
func _user_15() -> void:
	# / @description Reset some variables
	modo_vuelo = 0.0
	stompstyle = 0.0
	airspin = 0.0
	airspin_count = 0.0
	helice_fly = 0.0
	helice_fly_temp = 0.0
	if jumpnow != 0.0:
		jumpnow_temp = 1.0
	jumpnow = 0.0
	doublejump = 0.0
	arcon_slide = 0.0
	squirrel_fly = 0.0
	down_atack = 0.0
	down_cont = 0.0
	hitpoint = 0.0
	canfly = 0.0
	walljump = 0.0
	jump_type = 0.0
	disable_doublejump = 0.0


func _growth_ceiling_blocked() -> bool:
	var standing_top: float = GM.gm_round(
		y + GM.sprite_get_bbox_top(A.spr_bigmask) - GM.sprite_get_yoffset(A.spr_bigmask)
	)
	if standing_top >= bbox_top:
		return false
	for ceiling_type: int in GROWTH_CEILING_TYPES:
		if collision_rectangle(bbox_left, standing_top, bbox_right, bbox_top - 1.0, ceiling_type, true, true):
			return true
	return false


## Resolve the new form after its powerup code has been applied.
func begin_transform_visual(source: TransformVisual.Pose, growth: bool) -> bool:
	var nsmbu: bool = _controller_profile() == ControllerProfile.NSMBU
	var blocked: bool = growth and _growth_ceiling_blocked()
	var crouched: bool = G.powerup != Scr.cs_small and (isduck == 1.0 or blocked)
	var sprite: Variant
	if nsmbu:
		sprite = Scr.scr_NSMBU_crouch_idle(self) if crouched else Scr.scr_NSMBU_idle(self, isswim)
	else:
		sprite = Scr.scr_marioduck(self) if crouched else Scr.scr_marioidle(self)
	if sprite == null or not GM.sprite_exists(int(sprite)):
		return false
	transform_visual = TransformVisual.new()
	transform_visual.source = source
	transform_visual.growth = growth
	transform_visual.start_tick = GM.tick_count
	var target: TransformVisual.Pose = transform_visual.target
	target.set_from_draw(int(sprite), 0.0, source.offset, Vector2(source.scale.x, 1.0))
	target.offset.y += source.foot_offset() - target.foot_offset()
	_growth_needs_headroom = blocked
	isduck = 1.0 if crouched else 0.0
	PlayerMovement.apply_mask(self, crouched, nsmbu)
	vspeed = 0.0
	return true


func capture_transform_pose() -> TransformVisual.Pose:
	if _last_drawn_pose.sprite >= 0:
		return _last_drawn_pose
	var pose: TransformVisual.Pose = TransformVisual.Pose.new()
	pose.set_from_draw(sprite_index, image_index, Vector2(shake, 1.0), Vector2(float(direct), 1.0))
	return pose


# from objects/obj_mario/Draw_0.gml
func _gm_draw() -> void:
	var origin: Vector2 = Vector2(GM.gm_round(x), GM.gm_round(y))
	if transform_visual != null:
		transform_visual.draw_at(origin, transform_visual.phase_at(GM.tick_count))
		return
	var draw_x: float = GM.gm_round(x) + shake
	var draw_y: float = GM.gm_round(y) + 1.0
	var base_scale: Vector2 = _presentation_scale_base()
	var scale_x: float = base_scale.x
	var scale_y: float = base_scale.y
	if _controller_profile() != ControllerProfile.NSMBU and state == 3.0 and G.apariencia == Scr.SMB:
		draw_x = x - 6.0 * direct
		draw_y = y + 1.0
	var squash: Vector2 = _stomp_squash_scale()
	if squash != Vector2.ONE:
		scale_x *= squash.x
		scale_y *= squash.y
		var foot: float = GM.sprite_get_bbox_bottom(sprite_index) + 1.0 - GM.sprite_get_yoffset(sprite_index)
		draw_y += foot * (1.0 - squash.y)
	_last_drawn_pose.set_from_draw(
		sprite_index, image_index, Vector2(draw_x, draw_y) - origin, Vector2(scale_x, scale_y)
	)
	var nsmbu_tinted: bool = false
	if _controller_profile() == ControllerProfile.NSMBU:
		nsmbu_tinted = NsmbuCharacterVisuals.apply_character_tint(int(player_state.character))
	GM.draw_sprite_ext(sprite_index, image_index, draw_x, draw_y, scale_x, scale_y, 0.0, GM.c_white, image_alpha)
	if nsmbu_tinted:
		GM.reset_palette_tint()
	var star_inst: GMObject = _owned_star()
	if star_inst != null and G.effect_star == 1.0:
		GM.shader_set(A.sha_blendreplace)
		var flash_alpha: float = star_inst.get("flashAlpha")
		GM.draw_sprite_ext(sprite_index, image_index, draw_x, draw_y, scale_x, scale_y, 0.0, blend_star, flash_alpha)
		GM.shader_reset()
	if helice_fly == 4.0:
		GM.draw_sprite(A.spr_NSMBU_mario_helice_remolino, image_index, x, (y + 1.0))
	if G.condiciones == 1.0 and G.condiciones_clear == 1.0:
		var badge_offset: float
		if G.powerup == Scr.cs_small or G.powerup == Scr.cs_link:
			badge_offset = 1.0
		else:
			badge_offset = 11.0
		if G.apariencia > Scr.SMB3:
			sprite_cond = A.spr_condicion_obtenida
		else:
			sprite_cond = A.spr_SMB3_condicion_obtenida
		GM.draw_sprite(sprite_cond, G.jugador, (x - 19.0), (y - badge_offset))


func _user_9() -> void:
	if _controller_profile() != ControllerProfile.NSMBU:
		return
	var steps_sound: float
	if isswim == 0.0 and state == 1.0 and isduck == 0.0 and skidnow == 0.0:
		if pmeter > 6.0:
			steps_sound = 9.0
		elif absf(hspeed) <= 1.0:
			steps_sound = 16.0
		elif absf(hspeed) <= 1.6:
			steps_sound = 12.0
		elif absf(hspeed) > 1.6:
			steps_sound = 12.0
		if steps_count > 0.0:
			steps_count -= 1.0
			return
		if G.powerup == Scr.cs_penguin:
			if step_inter == 0.0:
				GM.audio_play_sound(A.snd_NSMBU_step_penguin1, 0.0, false)
			else:
				GM.audio_play_sound(A.snd_NSMBU_step_penguin2, 0.0, false)
		else:
			var c_model: GMObject = collision_rectangle(
				bbox_left, bbox_bottom, bbox_right, (bbox_bottom + 1.0), A.obj_modelsolid, false, false
			)
			var c_start_goal: GMObject = collision_rectangle(
				bbox_left, bbox_bottom, bbox_right, (bbox_bottom + 1.0), A.obj_groundparent, false, false
			)
			if G.bg_level == "ground" or G.bg_level == "forest" or G.bg_level == "beach" or G.bg_level == "fall" or ThemeRegistry.current().snow_landing or G.bg_level == "sky":
				if c_model != null or c_start_goal != null:
					Scr.scr_step_sounds(self, 0.0, step_inter)
				else:
					Scr.scr_step_sounds(self, 1.0, step_inter)
			elif G.bg_level == "airship":
				if c_start_goal != null:
					Scr.scr_step_sounds(self, 0.0, step_inter)
				elif c_model != null:
					Scr.scr_step_sounds(self, 2.0, step_inter)
				else:
					Scr.scr_step_sounds(self, 1.0, step_inter)
			else:
				Scr.scr_step_sounds(self, 1.0, step_inter)
		if step_inter == 0.0:
			step_inter = 1.0
		else:
			step_inter = 0.0
		steps_count = steps_sound
	else:
		steps_count = 0.0
		step_inter = 0.0


func _controller_profile() -> ControllerProfile:
	return ControllerProfile.CLASSIC


func _uses_raw_presentation_position() -> bool:
	return _controller_profile() == ControllerProfile.CLASSIC and G.apariencia == Scr.SMB and float(state) == 3.0


func _holds_presentation_camera() -> bool:
	return transform_visual != null


## Applies player damage, transformations, and temporary protection.
func take_contact_damage() -> void:
	_user_0()


## Applies the player's bounce after a stomp.
func bounce_after_stomp() -> void:
	_user_1()


## Advances the player's land movement state.
func step_land_movement() -> void:
	_user_2()


## Advances the player's swimming state.
func step_swimming() -> void:
	_user_3()


## Advances climbing on vines and other climbable objects.
func step_climbing() -> void:
	_user_4()


## Advances the wall-climb and wall-jump state.
func step_wall_movement() -> void:
	_user_5()


## Enables temporary invincibility and schedules flashing and recovery.
func grant_temporary_invincibility() -> void:
	_user_6()


## Starts the player's kick animation.
func play_kick_animation() -> void:
	_user_7()


## Applies the heavy landing's shake and effects on grounded enemies.
func apply_heavy_landing() -> void:
	_user_8()


## Stops movement and power-up sounds during player teardown.
func stop_player_sounds() -> void:
	_user_14()


## Resets the player's flight, spin, and jump state on landing.
func reset_landing_state() -> void:
	_user_15()


func _check_multiplayer_player_stomp() -> void:
	if vspeed <= 0.0 or _has_active_death() or _has_active_transform():
		return
	for other_p: PlayerBase in PlayerRegistry.overlapping_players(bbox_left, bbox_bottom - 4.0, bbox_right, bbox_bottom + 2.0):
		if other_p == self or other_p.player_slot == player_slot:
			continue
		if bbox_bottom <= other_p.bbox_top + 10.0:
			if bool(PlayerRegistry.player_stomp_handler.call(self, other_p)):
				other_p.trigger_stomp_squash()
				var stomp_snd: int = int(Scr.scr_snd_stomp(self))
				if stomp_snd >= 0:
					GM.audio_play_sound(stomp_snd, 0.0, false)
				_knockoff_player_mount(other_p)
				bounce_after_stomp()
				vspeed = -3.5
				y = other_p.bbox_top - (bbox_bottom - y) - 1.0
				break


func _step_multiplayer_player_interactions() -> void:
	if held_player != null:
		PlayerHolding.step_held_player(self)
		return
	if G.apariencia == Scr.SMB or disablecontrols != 0.0 or holding != 0.0:
		return
	if not (input_down(InputAction.RUN_GRAB) and input_pressed(InputAction.SECONDARY_JUMP)):
		return
	for other_p: PlayerBase in PlayerRegistry.overlapping_players(
		bbox_left - 6.0, bbox_top, bbox_right + 6.0, bbox_bottom
	):
		if other_p == self or other_p.player_slot == player_slot:
			continue
		if PlayerHolding.begin_player_grab(self, other_p, G.apariencia):
			break


func _knockoff_player_mount(target: PlayerBase) -> void:
	if target == null:
		return
	for yoshi_inst: GMObject in GM.with_list(A.obj_yoshi2):
		if int(yoshi_inst.get("owner_slot")) == target.player_slot:
			yoshi_inst.event_user(1)
			return
	for shoe_inst: GMObject in GM.with_list(A.obj_kuriboshoe):
		if int(shoe_inst.get("owner_slot")) == target.player_slot:
			shoe_inst.event_user(0)
			return


func _can_push_collide_with(other_p: PlayerBase) -> bool:
	if other_p == null or other_p == self or other_p._destroyed or not other_p._active:
		return false
	if not visible or not other_p.visible:
		return false
	if state == 3.0 or other_p.state == 3.0:
		return false
	if grabbed_by_player != null or other_p.grabbed_by_player != null:
		return false
	if swallowed_by_yoshi != null or other_p.swallowed_by_yoshi != null:
		return false
	if held_player == other_p or other_p.held_player == self:
		return false
	if _has_active_death() or other_p._has_active_death():
		return false
	if _has_active_transform() or other_p._has_active_transform():
		return false
	if invincible != 0.0 or isflashing != 0.0 or other_p.invincible != 0.0 or other_p.isflashing != 0.0:
		return false
	return true


func _is_horizontal_solid_blocked(target: PlayerBase, test_x: float) -> bool:
	var prev_x: float = target.x
	target.x = test_x
	target._bb_dirty = true
	if target._bb_dirty:
		target._bb_update()
	var top_y: float = target.bbox_top + 4.0
	var bot_y: float = target.bbox_bottom - 1.0
	var blocked: bool = (
		target.collision_rectangle(target.bbox_left, top_y, target.bbox_right, bot_y, A.obj_solid, true, false) != null
		or target.collision_rectangle(target.bbox_left, top_y, target.bbox_right, bot_y, A.obj_physicssolid, true, false) != null
		or target.collision_rectangle(target.bbox_left, top_y, target.bbox_right, bot_y, A.obj_bullebill_base, true, false) != null
	)
	target.x = prev_x
	target._bb_dirty = true
	return blocked


func _try_move_horizontal_safe(target: PlayerBase, dx: float) -> float:
	if absf(dx) <= 0.001:
		return 0.0
	var min_x: float = 5.0
	var max_x: float = maxf(5.0, GM.room_width - 5.0)
	var start_x: float = target.x
	var remaining: float = dx
	var step_dir: float = 1.0 if dx > 0.0 else -1.0
	while absf(remaining) > 0.001:
		var step: float = step_dir * minf(1.0, absf(remaining))
		var next_x: float = clampf(target.x + step, min_x, max_x)
		if absf(next_x - target.x) <= 0.0001 or _is_horizontal_solid_blocked(target, next_x):
			break
		target.x = next_x
		target._bb_dirty = true
		remaining -= step
	return target.x - start_x


func _continuous_horizontal_bounds() -> Vector2:
	var ix: int = mask_index if mask_index >= 0 else sprite_index
	if ix < 0 or ix >= GM.sprites.size() or image_angle != 0.0:
		return Vector2(bbox_left, bbox_right + 1.0)
	var spr: GMSprite = GM.sprites[ix]
	var a: float = x + image_xscale * float(spr.bl - spr.xo)
	var b: float = x + image_xscale * float(spr.br + 1 - spr.xo)
	return Vector2(minf(a, b), maxf(a, b))


func _resolve_multiplayer_player_push() -> void:
	if _bb_dirty:
		_bb_update()
	for other_p: PlayerBase in PlayerRegistry.overlapping_players(bbox_left - 1.0, bbox_top, bbox_right + 1.0, bbox_bottom):
		if not _can_push_collide_with(other_p):
			continue
		if _bb_dirty:
			_bb_update()
		if other_p._bb_dirty:
			other_p._bb_update()
		# Bounding boxes are integer-rounded for GMS collision compatibility;
		# use continuous sprite extents so pushed actors move smoothly each tick.
		var self_bounds: Vector2 = _continuous_horizontal_bounds()
		var other_bounds: Vector2 = other_p._continuous_horizontal_bounds()
		var overlap_x: float = minf(self_bounds.y, other_bounds.y) - maxf(self_bounds.x, other_bounds.x)
		var overlap_y: float = minf(bbox_bottom, other_p.bbox_bottom) - maxf(bbox_top, other_p.bbox_top)
		if overlap_x <= 0.0 or overlap_y <= 6.0:
			continue
		var self_cx: float = (self_bounds.x + self_bounds.y) * 0.5
		var other_cx: float = (other_bounds.x + other_bounds.y) * 0.5
		var push_dir: float = 1.0 if other_cx > self_cx else (-1.0 if other_cx < self_cx else (1.0 if other_p.player_slot > player_slot else -1.0))
		var sep: float = minf(overlap_x, 4.0)
		var actively_pushing: bool = hspeed * push_dir > 0.15 and (hspeed - other_p.hspeed) * push_dir > 0.05
		var other_pushing_back: bool = other_p.hspeed * (-push_dir) > 0.05
		if actively_pushing and not other_pushing_back:
			# Direct separation only: the pusher advances into contact every tick,
			# so moving the victim by the overlap keeps both velocities steady.
			var moved_other: float = _try_move_horizontal_safe(other_p, push_dir * sep)
			var rem: float = maxf(0.0, sep - absf(moved_other))
			if rem > 0.001:
				_try_move_horizontal_safe(self, -push_dir * rem)
			if absf(moved_other) <= 0.001:
				hspeed = 0.0
		elif player_slot < other_p.player_slot:
			var half_sep: float = sep * 0.5
			var moved_a: float = _try_move_horizontal_safe(self, -push_dir * half_sep)
			var moved_b: float = _try_move_horizontal_safe(other_p, push_dir * half_sep)
			var rem_a: float = half_sep - absf(moved_a)
			var rem_b: float = half_sep - absf(moved_b)
			if rem_a > 0.001:
				_try_move_horizontal_safe(other_p, push_dir * rem_a)
			if rem_b > 0.001:
				_try_move_horizontal_safe(self, -push_dir * rem_b)
			if actively_pushing and other_pushing_back:
				var avg_spd: float = (hspeed + other_p.hspeed) * 0.5
				hspeed = avg_spd
				other_p.hspeed = avg_spd


func _legacy_input_key(action: PlayerInputFrame.Action) -> int:
	match action:
		InputAction.LEFT: return int(G.izquierda)
		InputAction.RIGHT: return int(G.derecha)
		InputAction.UP: return int(G.arriba)
		InputAction.DOWN: return int(G.abajo)
		InputAction.JUMP: return int(G.saltar)
		InputAction.SECONDARY_JUMP: return int(G.saltar_spin)
		InputAction.RUN_GRAB: return int(G.lanzar_agarrar)
	return int(G.config.key_pause)


func input_down(action: PlayerInputFrame.Action) -> bool:
	return GM.slot_input_down(player_slot, action, _legacy_input_key(action))


func input_pressed(action: PlayerInputFrame.Action) -> bool:
	return GM.slot_input_pressed(player_slot, action, _legacy_input_key(action))


func input_released(action: PlayerInputFrame.Action) -> bool:
	return GM.slot_input_released(player_slot, action, _legacy_input_key(action))


func net_sync_enabled() -> bool:
	return true


func net_sync_global() -> bool:
	return true


func trigger_stomp_squash() -> void:
	stomp_squash_ticks = STOMP_SQUASH_DURATION


func _stomp_squash_scale() -> Vector2:
	if stomp_squash_ticks <= 0:
		return Vector2.ONE
	var t: float = float(STOMP_SQUASH_DURATION - stomp_squash_ticks) / float(STOMP_SQUASH_DURATION)
	if t < 0.28:
		var k: float = t / 0.28
		return Vector2(lerpf(1.0, 1.09, k), lerpf(1.0, 0.82, k))
	if t < 0.8:
		var k: float = (t - 0.28) / 0.52
		return Vector2(lerpf(1.09, 0.99, k), lerpf(0.82, 1.02, k))
	var k: float = (t - 0.8) / 0.2
	return Vector2(lerpf(0.99, 1.0, k), lerpf(1.02, 1.0, k))


func _presentation_scale_base() -> Vector2:
	var scale_x: float = direct
	var scale_y: float = 1.0
	if _controller_profile() == ControllerProfile.NSMBU:
		if stompstyle == 1.0 or (helice_fly > 0.0 and helice_fly < 5.0):
			scale_x = 1.0
	elif state == 3.0 and G.apariencia == Scr.SMB:
		scale_y = image_yscale
	return Vector2(scale_x, scale_y)


func net_sync_scale_x() -> float:
	return _presentation_scale_base().x * _stomp_squash_scale().x


func net_sync_scale_y() -> float:
	return _presentation_scale_base().y * _stomp_squash_scale().y


func net_sync_extra() -> int:
	var packed: int = player_slot & 0x3
	packed |= (int(player_state.powerup) & 0xFF) << 2
	packed |= (int(player_state.character) & 0xF) << 10
	packed |= (int(state) & 0xF) << 14
	if direct < 0.0:
		packed |= 1 << 18
	if has_star():
		packed |= 1 << 19
	return packed
