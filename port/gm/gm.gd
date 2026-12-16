extends Node
## Compatibility API for legacy objects and scripts.

# Preserve the public GML constant spellings.
# gdlint:disable=constant-name
const AUDIO_DRAIN_MS: int = 150
const tm_countvsyncs: int = LegacySystem.TM_COUNTVSYNCS
const application_surface: int = WorldRenderer.APPLICATION_SURFACE
const VIEW_W: float = WorldRenderer.VIEW_W
const VIEW_H: float = WorldRenderer.VIEW_H
const OUTPUT_SCALE: float = WorldRenderer.OUTPUT_SCALE
const SPRITE_SHADOW_OFFSET: Vector2 = SpriteShadowPass.SPRITE_SHADOW_OFFSET
const SPRITE_SHADOW_OPACITY: float = SpriteShadowPass.SPRITE_SHADOW_OPACITY
const bm_normal: int = WorldRenderer.BM_NORMAL
const bm_add: int = WorldRenderer.BM_ADD
const bm_max: int = WorldRenderer.BM_MAX
const bm_subtract: int = WorldRenderer.BM_SUBTRACT
const layerelementtype_undefined: int = LayerManager.LAYERELEMENTTYPE_UNDEFINED
const layerelementtype_background: int = LayerManager.LAYERELEMENTTYPE_BACKGROUND
const layerelementtype_instance: int = LayerManager.LAYERELEMENTTYPE_INSTANCE
const layerelementtype_oldtilemap: int = LayerManager.LAYERELEMENTTYPE_OLDTILEMAP
const layerelementtype_sprite: int = LayerManager.LAYERELEMENTTYPE_SPRITE
const layerelementtype_tilemap: int = LayerManager.LAYERELEMENTTYPE_TILEMAP
const layerelementtype_particlesystem: int = LayerManager.LAYERELEMENTTYPE_PARTICLESYSTEM
const layerelementtype_tile: int = LayerManager.LAYERELEMENTTYPE_TILE
const layerelementtype_sequence: int = LayerManager.LAYERELEMENTTYPE_SEQUENCE
const os_windows: int = LegacySystem.OS_WINDOWS
const os_android: int = LegacySystem.OS_ANDROID
const os_type: int = LegacySystem.OS_TYPE
const os_permission_denied: int = LegacySystem.OS_PERMISSION_DENIED
const os_permission_granted: int = LegacySystem.OS_PERMISSION_GRANTED
const tm_sleep: int = LegacySystem.TM_SLEEP
const FIRST_HANDLE: int = AudioManager.FIRST_HANDLE
const gp_face1: int = InputRouter.GP_FACE1
const gp_face2: int = InputRouter.GP_FACE2
const gp_face3: int = InputRouter.GP_FACE3
const gp_face4: int = InputRouter.GP_FACE4
const gp_shoulderl: int = InputRouter.GP_SHOULDERL
const gp_shoulderr: int = InputRouter.GP_SHOULDERR
const gp_shoulderlb: int = InputRouter.GP_SHOULDERLB
const gp_shoulderrb: int = InputRouter.GP_SHOULDERRB
const gp_select: int = InputRouter.GP_SELECT
const gp_start: int = InputRouter.GP_START
const gp_stickl: int = InputRouter.GP_STICKL
const gp_stickr: int = InputRouter.GP_STICKR
const gp_padu: int = InputRouter.GP_PADU
const gp_padd: int = InputRouter.GP_PADD
const gp_padl: int = InputRouter.GP_PADL
const gp_padr: int = InputRouter.GP_PADR
const gp_axislh: int = InputRouter.GP_AXISLH
const gp_axislv: int = InputRouter.GP_AXISLV
const gp_axisrh: int = InputRouter.GP_AXISRH
const gp_axisrv: int = InputRouter.GP_AXISRV
const ps_shape_rectangle: int = ParticleSystem.PS_SHAPE_RECTANGLE
const ps_shape_ellipse: int = ParticleSystem.PS_SHAPE_ELLIPSE
const ps_shape_diamond: int = ParticleSystem.PS_SHAPE_DIAMOND
const ps_shape_line: int = ParticleSystem.PS_SHAPE_LINE
const ps_distr_linear: int = ParticleSystem.PS_DISTR_LINEAR
const ps_distr_gaussian: int = ParticleSystem.PS_DISTR_GAUSSIAN
const ps_distr_invgaussian: int = ParticleSystem.PS_DISTR_INVGAUSSIAN
const path_action_stop: int = PathStore.PATH_ACTION_STOP
const path_action_restart: int = PathStore.PATH_ACTION_RESTART
const path_action_continue: int = PathStore.PATH_ACTION_CONTINUE
const path_action_reverse: int = PathStore.PATH_ACTION_REVERSE
const noone: int = GMCompatibility.noone
const all: int = GMCompatibility.all
const room_speed: float = GMCompatibility.room_speed
const EPSILON: float = GMCompatibility.EPSILON
const c_white: int = GMCompatibility.c_white
const c_black: int = GMCompatibility.c_black
const c_red: int = GMCompatibility.c_red
const c_green: int = GMCompatibility.c_green
const c_lime: int = GMCompatibility.c_lime
const c_blue: int = GMCompatibility.c_blue
const c_yellow: int = GMCompatibility.c_yellow
const c_orange: int = GMCompatibility.c_orange
const c_aqua: int = GMCompatibility.c_aqua
const c_fuchsia: int = GMCompatibility.c_fuchsia
const c_gray: int = GMCompatibility.c_gray
const c_grey: int = GMCompatibility.c_grey
const c_dkgray: int = GMCompatibility.c_dkgray
const c_ltgray: int = GMCompatibility.c_ltgray
const c_silver: int = GMCompatibility.c_silver
const c_maroon: int = GMCompatibility.c_maroon
const c_navy: int = GMCompatibility.c_navy
const c_olive: int = GMCompatibility.c_olive
const c_purple: int = GMCompatibility.c_purple
const c_teal: int = GMCompatibility.c_teal
const fa_left: int = GMCompatibility.fa_left
const fa_center: int = GMCompatibility.fa_center
const fa_right: int = GMCompatibility.fa_right
const fa_top: int = GMCompatibility.fa_top
const fa_middle: int = GMCompatibility.fa_middle
const fa_bottom: int = GMCompatibility.fa_bottom
const mb_any: int = GMCompatibility.mb_any
const mb_none: int = GMCompatibility.mb_none
const mb_left: int = GMCompatibility.mb_left
const mb_right: int = GMCompatibility.mb_right
const mb_middle: int = GMCompatibility.mb_middle
const vk_nokey: int = GMCompatibility.vk_nokey
const vk_anykey: int = GMCompatibility.vk_anykey
const vk_backspace: int = GMCompatibility.vk_backspace
const vk_tab: int = GMCompatibility.vk_tab
const vk_enter: int = GMCompatibility.vk_enter
const vk_return: int = GMCompatibility.vk_return
const vk_shift: int = GMCompatibility.vk_shift
const vk_control: int = GMCompatibility.vk_control
const vk_alt: int = GMCompatibility.vk_alt
const vk_pause: int = GMCompatibility.vk_pause
const vk_escape: int = GMCompatibility.vk_escape
const vk_space: int = GMCompatibility.vk_space
const vk_pageup: int = GMCompatibility.vk_pageup
const vk_pagedown: int = GMCompatibility.vk_pagedown
const vk_end: int = GMCompatibility.vk_end
const vk_home: int = GMCompatibility.vk_home
const vk_left: int = GMCompatibility.vk_left
const vk_up: int = GMCompatibility.vk_up
const vk_right: int = GMCompatibility.vk_right
const vk_down: int = GMCompatibility.vk_down
const vk_printscreen: int = GMCompatibility.vk_printscreen
const vk_insert: int = GMCompatibility.vk_insert
const vk_delete: int = GMCompatibility.vk_delete
const vk_numpad0: int = GMCompatibility.vk_numpad0
const vk_multiply: int = GMCompatibility.vk_multiply
const vk_add: int = GMCompatibility.vk_add
const vk_subtract: int = GMCompatibility.vk_subtract
const vk_decimal: int = GMCompatibility.vk_decimal
const vk_divide: int = GMCompatibility.vk_divide
const vk_f1: int = GMCompatibility.vk_f1
const vk_f2: int = GMCompatibility.vk_f2
const vk_f3: int = GMCompatibility.vk_f3
const vk_f4: int = GMCompatibility.vk_f4
const vk_f5: int = GMCompatibility.vk_f5
const vk_f6: int = GMCompatibility.vk_f6
const vk_f7: int = GMCompatibility.vk_f7
const vk_f8: int = GMCompatibility.vk_f8
const vk_f9: int = GMCompatibility.vk_f9
const vk_f10: int = GMCompatibility.vk_f10
const vk_f11: int = GMCompatibility.vk_f11
const vk_f12: int = GMCompatibility.vk_f12
const vk_lshift: int = GMCompatibility.vk_lshift
const vk_rshift: int = GMCompatibility.vk_rshift
const vk_lcontrol: int = GMCompatibility.vk_lcontrol
const vk_rcontrol: int = GMCompatibility.vk_rcontrol
const vk_lalt: int = GMCompatibility.vk_lalt
const vk_ralt: int = GMCompatibility.vk_ralt
const USER_EVENT_NAMES: Array[StringName] = GMCompatibility.USER_EVENT_NAMES
const ALARM_NAMES: Array[StringName] = GMCompatibility.ALARM_NAMES
# gdlint:enable=constant-name

var keyboard_lastkey: int:
	get:
		return _input_router.keyboard_lastkey
	set(value):
		_input_router.keyboard_lastkey = value
var keyboard_key: int:
	get:
		return _input_router.keyboard_key
	set(value):
		_input_router.keyboard_key = value
var keyboard_string: String:
	get:
		return _input_router.keyboard_string
	set(value):
		_input_router.keyboard_string = value
var mouse_override: Variant:
	get:
		return _input_router.mouse_override
	set(value):
		_input_router.mouse_override = value
var mouse_x: float:
	get:
		return runtime.mouse_x()
var mouse_y: float:
	get:
		return runtime.mouse_y()
var renderer: WorldRenderer = WorldRenderer.new()
var col: CollisionWorld = CollisionWorld.new()
var runtime: RuntimeLoop = RuntimeLoop.new()
var presentation: PresentationController = PresentationController.new()
var auto_tick: bool = true
var fps: float = 60.0
var view_enabled: bool:
	get:
		return renderer.camera.view_enabled
	set(value):
		renderer.camera.view_enabled = value
var view_visible: Array[bool]:
	get:
		return renderer.camera.view_visible
	set(value):
		renderer.camera.view_visible = value
var view_camera: Array[int]:
	get:
		return renderer.camera.view_camera
	set(value):
		renderer.camera.view_camera = value
var room_width: float:
	get:
		return renderer.camera.room_width
	set(value):
		renderer.camera.room_width = value
var room_height: float:
	get:
		return renderer.camera.room_height
	set(value):
		renderer.camera.room_height = value
var working_directory: String:
	get:
		return _legacy_files.working_directory
	set(value):
		_legacy_files.working_directory = value
var score: float:
	get:
		return _legacy_system.score
	set(value):
		_legacy_system.score = value
var lives: float:
	get:
		return _legacy_system.lives
	set(value):
		_legacy_system.lives = value
var health: float:
	get:
		return _legacy_system.health
	set(value):
		_legacy_system.health = value
var weekday_override: int:
	get:
		return _legacy_system.weekday_override
	set(value):
		_legacy_system.weekday_override = value
var current_year: float:
	get:
		return _legacy_system.current_year
var current_month: float:
	get:
		return _legacy_system.current_month
var current_day: float:
	get:
		return _legacy_system.current_day
var current_weekday: float:
	get:
		return _legacy_system.current_weekday
var current_hour: float:
	get:
		return _legacy_system.current_hour
var current_minute: float:
	get:
		return _legacy_system.current_minute
var current_second: float:
	get:
		return _legacy_system.current_second
var sprites: Array[GMSprite]:
	get:
		return _compatibility.sprites
	set(value):
		_compatibility.sprites = value
var sprite_name_to_id: Dictionary:
	get:
		return _compatibility.sprite_name_to_id
	set(value):
		_compatibility.sprite_name_to_id = value
var classes: Array[GMClass]:
	get:
		return _compatibility.classes
	set(value):
		_compatibility.classes = value
var obj_name_to_id: Dictionary:
	get:
		return _compatibility.obj_name_to_id
	set(value):
		_compatibility.obj_name_to_id = value
var sound_defs: Array:
	get:
		return _compatibility.sound_defs
	set(value):
		_compatibility.sound_defs = value
var sound_name_to_id: Dictionary:
	get:
		return _compatibility.sound_name_to_id
	set(value):
		_compatibility.sound_name_to_id = value
var room_defs: Array:
	get:
		return _compatibility.room_defs
	set(value):
		_compatibility.room_defs = value
var room_name_to_id: Dictionary:
	get:
		return _compatibility.room_name_to_id
	set(value):
		_compatibility.room_name_to_id = value
var other: GMObject:
	get:
		return runtime.other
	set(value):
		runtime.other = value
var tick_count: int:
	get:
		return runtime.tick_count
	set(value):
		runtime.tick_count = value
var current_time: float:
	get:
		return runtime.current_time
	set(value):
		runtime.current_time = value
var room: int:
	get:
		return runtime.room
	set(value):
		runtime.room = value
var room_persistent: bool:
	get:
		return runtime.room_persistent
	set(value):
		runtime.room_persistent = value
var room_code: Dictionary:
	get:
		return runtime.room_code
	set(value):
		runtime.room_code = value
var room_inst_code: Dictionary:
	get:
		return runtime.room_inst_code
	set(value):
		runtime.room_inst_code = value
var room_setup: Dictionary:
	get:
		return runtime.room_setup
	set(value):
		runtime.room_setup = value
var instances: Array[GMObject]:
	get:
		return runtime.instances
	set(value):
		runtime.instances = value
var interpolation_auto: bool:
	get:
		return presentation.interpolation_auto
	set(value):
		presentation.interpolation_auto = value
var interpolation_profile: bool:
	get:
		return presentation.interpolation_profile
	set(value):
		presentation.interpolation_profile = value
var interpolation_camera_smoothing: bool:
	get:
		return presentation.interpolation_camera_smoothing
	set(value):
		presentation.interpolation_camera_smoothing = value
var _compatibility: GMCompatibility = GMCompatibility.new()
var _layer_manager: LayerManager = LayerManager.new()
var _legacy_system: LegacySystem = LegacySystem.new()
var _legacy_files: LegacyFiles = LegacyFiles.new()
var _shutting_down: bool = false
var _audio: AudioManager = AudioManager.new()
var _surface_masks: SurfaceMaskPass = SurfaceMaskPass.new()
var _sprite_shadows: SpriteShadowPass = SpriteShadowPass.new()
var _input_router: InputRouter = InputRouter.new()
var _particles: ParticleSystem = ParticleSystem.new()
var _tick_actions: Array[Callable] = []


func _ready() -> void:
	process_physics_priority = -1000
	get_tree().auto_accept_quit = false
	_compatibility.load_tables()
	renderer.initialize(self, _compatibility, _surface_masks, _sprite_shadows)
	_layer_manager.initialize(_compatibility, renderer)
	_audio.initialize(self, sound_defs)
	_particles.initialize(_compatibility, renderer.draw_sprite_ext)
	presentation.initialize(get_tree(), renderer, _layer_manager, _particles, _compatibility)
	set_process_input(false)
	_input_router.initialize(get_viewport(), presentation.output_to_view)
	var observer: GMInputObserver = GMInputObserver.new(_input_router)
	add_child(observer)
	runtime.initialize(
		self, _compatibility, col, _input_router, _particles, _layer_manager, renderer,
		presentation, quit_cleanly
	)
	col.initialize(runtime.instances, _compatibility)
	GMObject.COL = col


func _physics_process(_delta: float) -> void:
	if auto_tick:
		if presentation.interpolation_auto:
			presentation.update_interpolation_target()
		var start_us: int = presentation.begin_tick_profile()
		tick()
		presentation.end_tick_profile(start_us)
		fps = Engine.get_frames_per_second()


func run_at_next_tick(action: Callable) -> void:
	_tick_actions.append(action)


func tick() -> void:
	var actions: Array[Callable] = _tick_actions
	_tick_actions = []
	for action: Callable in actions:
		if action.is_valid():
			action.call()
	runtime.tick(auto_tick)


func _reset_for_test() -> void:
	_tick_actions.clear()
	_input_router.clear_held_input()
	_audio.audio_stop_all()
	runtime.reset_for_test()


func _quit_for_test(exit_code: int) -> void:
	_reset_for_test()
	await quit_cleanly(exit_code)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_cleanly()


func quit_cleanly(exit_code: int = 0) -> void:
	if _shutting_down:
		return
	_shutting_down = true
	auto_tick = false
	_audio.dispose()
	# The mixer uses wall time. The first scene frame can include test setup time.
	var tree: SceneTree = get_tree()
	var deadline: int = Time.get_ticks_msec() + AUDIO_DRAIN_MS
	while Time.get_ticks_msec() < deadline:
		await tree.process_frame
	await tree.process_frame
	tree.quit(exit_code)


func _exit_tree() -> void:
	presentation.dispose()
	runtime.dispose()
	col.dispose()
	GMObject.COL = null
	_audio.dispose()
	_input_router.dispose()
	_particles.dispose()
	_layer_manager.dispose()
	_surface_masks.dispose()
	_sprite_shadows.dispose()
	renderer.dispose()


## Compatibility entry point for callers that inject an event directly.
func _input(event: InputEvent) -> void:
	_input_router.handle_event(event)


func _unhandled_input(event: InputEvent) -> void:
	_input_router.handle_event(event)


func set_ui_modal_blocked(blocked: bool) -> void:
	_input_router.set_ui_modal_blocked(blocked)


func set_virtual_key_state(source: int, key: int, pressed: bool) -> void:
	_input_router.set_virtual_key_state(source, key, pressed)


func submit_slot_input(slot: int, mask: int) -> void:
	_input_router.submit_slot_input(slot, mask)


func slot_input_down(slot: int, action: PlayerInputFrame.Action, legacy_key: int) -> bool:
	return _input_router.slot_input_down(slot, action, legacy_key)


func slot_input_pressed(slot: int, action: PlayerInputFrame.Action, legacy_key: int) -> bool:
	return _input_router.slot_input_pressed(slot, action, legacy_key)


func slot_input_released(slot: int, action: PlayerInputFrame.Action, legacy_key: int) -> bool:
	return _input_router.slot_input_released(slot, action, legacy_key)


func _input_begin_step() -> void:
	_input_router.begin_step()


func _output_to_view(pos: Vector2) -> Vector2:
	return presentation.output_to_view(pos)


func audio_play_sound(snd: int, _priority: float, loop: Variant) -> int:
	return _audio.audio_play_sound(snd, _priority, loop)


func audio_stop_sound(id: int) -> void:
	_audio.audio_stop_sound(id)


func audio_stop_all() -> void:
	_audio.audio_stop_all()


func audio_stop_loops() -> void:
	_audio.audio_stop_loops()


func audio_is_playing(id: int) -> bool:
	return _audio.audio_is_playing(id)


func audio_is_paused(id: int) -> bool:
	return _audio.audio_is_paused(id)


func audio_pause_sound(id: int) -> void:
	_audio.audio_pause_sound(id)


func audio_resume_sound(id: int) -> void:
	_audio.audio_resume_sound(id)


func audio_sound_pitch(id: int, pitch: float) -> void:
	_audio.audio_sound_pitch(id, pitch)


func audio_sound_gain(id: int, gain: float, _time_ms: float) -> void:
	_audio.audio_sound_gain(id, gain, _time_ms)


func audio_master_gain(gain: float) -> void:
	_audio.audio_master_gain(gain)


func audio_sound_set_track_position(id: int, seconds: float) -> void:
	_audio.audio_sound_set_track_position(id, seconds)


func keyboard_check(vk: int) -> bool:
	return _input_router.keyboard_check(vk)


func keyboard_check_pressed(vk: int) -> bool:
	return _input_router.keyboard_check_pressed(vk)


func keyboard_check_released(vk: int) -> bool:
	return _input_router.keyboard_check_released(vk)


func keyboard_key_press(vk: int) -> void:
	_input_router.keyboard_key_press(vk)


func keyboard_key_release(vk: int) -> void:
	_input_router.keyboard_key_release(vk)


func keyboard_clear(vk: int) -> void:
	_input_router.keyboard_clear(vk)


func mouse_check_button(b: int) -> bool:
	return _input_router.mouse_check_button(b)


func mouse_check_button_pressed(b: int) -> bool:
	return _input_router.mouse_check_button_pressed(b)


func mouse_check_button_released(b: int) -> bool:
	return _input_router.mouse_check_button_released(b)


func mouse_wheel_up() -> bool:
	return _input_router.mouse_wheel_up()


func mouse_wheel_down() -> bool:
	return _input_router.mouse_wheel_down()


func gamepad_is_connected(device: int) -> bool:
	return _input_router.gamepad_is_connected(device)


func gamepad_button_check(device: int, gp: int) -> bool:
	return _input_router.gamepad_button_check(device, gp)


func gamepad_button_check_pressed(device: int, gp: int) -> bool:
	return _input_router.gamepad_button_check_pressed(device, gp)


func gamepad_button_check_released(device: int, gp: int) -> bool:
	return _input_router.gamepad_button_check_released(device, gp)


func gamepad_axis_value(device: int, axis: int) -> float:
	return _input_router.gamepad_axis_value(device, axis)


func window_set_fullscreen(full: Variant) -> void:
	_input_router.window_set_fullscreen(full)


func window_get_fullscreen() -> bool:
	return _input_router.window_get_fullscreen()


func part_system_create() -> int:
	return _particles.part_system_create()


func part_system_exists(ind: float) -> bool:
	return _particles.part_system_exists(ind)


func part_system_destroy(ind: float) -> void:
	_particles.part_system_destroy(ind)


func part_system_depth(ind: float, d: float) -> void:
	_particles.part_system_depth(ind, d)


func part_system_automatic_update(ind: float, on: Variant) -> void:
	_particles.part_system_automatic_update(ind, on)


func part_system_automatic_draw(ind: float, on: Variant) -> void:
	_particles.part_system_automatic_draw(ind, on)


func part_system_clear(ind: float) -> void:
	_particles.part_system_clear(ind)


func part_particles_clear(ind: float) -> void:
	_particles.part_particles_clear(ind)


func part_particles_count(ind: float) -> float:
	return _particles.part_particles_count(ind)


func part_system_update(ind: float) -> void:
	_particles.part_system_update(ind)


func part_type_create() -> int:
	return _particles.part_type_create()


func part_type_exists(ind: float) -> bool:
	return _particles.part_type_exists(ind)


func part_type_destroy(ind: float) -> void:
	_particles.part_type_destroy(ind)


func part_type_sprite(ind: float, spr: int, animat: Variant, stretch: Variant, rand: Variant) -> void:
	_particles.part_type_sprite(ind, spr, animat, stretch, rand)


func part_type_size(ind: float, size_min: float, size_max: float, size_incr: float, size_wiggle: float) -> void:
	_particles.part_type_size(ind, size_min, size_max, size_incr, size_wiggle)


func part_type_life(ind: float, life_min: float, life_max: float) -> void:
	_particles.part_type_life(ind, life_min, life_max)


func part_type_alpha1(ind: float, a: float) -> void:
	_particles.part_type_alpha1(ind, a)


func part_type_colour1(ind: float, col: int) -> void:
	_particles.part_type_colour1(ind, col)


func part_type_color1(ind: float, col: int) -> void:
	_particles.part_type_color1(ind, col)


func part_type_speed(ind: float, speed_min: float, speed_max: float, speed_incr: float, speed_wiggle: float) -> void:
	_particles.part_type_speed(ind, speed_min, speed_max, speed_incr, speed_wiggle)


func part_type_direction(ind: float, dir_min: float, dir_max: float, dir_incr: float, dir_wiggle: float) -> void:
	_particles.part_type_direction(ind, dir_min, dir_max, dir_incr, dir_wiggle)


func part_emitter_create(ps_ind: float) -> int:
	return _particles.part_emitter_create(ps_ind)


func part_emitter_exists(ps_ind: float, ind: float) -> bool:
	return _particles.part_emitter_exists(ps_ind, ind)


func part_emitter_destroy(ps_ind: float, ind: float) -> void:
	_particles.part_emitter_destroy(ps_ind, ind)


func part_emitter_destroy_all(ps_ind: float) -> void:
	_particles.part_emitter_destroy_all(ps_ind)


func part_emitter_region(
		ps_ind: float,
		ind: float,
		xmin: float,
		xmax: float,
		ymin: float,
		ymax: float,
		shape: int,
		distr: int
) -> void:
	_particles.part_emitter_region(ps_ind, ind, xmin, xmax, ymin, ymax, shape, distr)


func part_emitter_stream(ps_ind: float, ind: float, ptype: float, number: float) -> void:
	_particles.part_emitter_stream(ps_ind, ind, ptype, number)


func part_emitter_burst(ps_ind: float, ind: float, ptype: float, number: float) -> void:
	_particles.part_emitter_burst(ps_ind, ind, ptype, number)


func part_particles_create(ps_ind: float, px: float, py: float, ptype: float, number: float) -> void:
	_particles.part_particles_create(ps_ind, px, py, ptype, number)


func draw_set_colour(col: int) -> void:
	renderer.draw_set_colour(col)


func draw_set_color(col: int) -> void:
	renderer.draw_set_color(col)


func draw_get_colour() -> int:
	return renderer.draw_get_colour()


func draw_set_alpha(a: float) -> void:
	renderer.draw_set_alpha(a)


func draw_get_alpha() -> float:
	return renderer.draw_get_alpha()


func draw_set_font(font: int) -> void:
	renderer.draw_set_font(font)


func draw_set_halign(h: int) -> void:
	renderer.draw_set_halign(h)


func draw_set_valign(v: int) -> void:
	renderer.draw_set_valign(v)


func draw_set_circle_precision(p: float) -> void:
	renderer.draw_set_circle_precision(p)


func draw_sprite(spr: int, subimg: float, px: float, py: float) -> void:
	renderer.draw_sprite(spr, subimg, px, py)


func draw_sprite_ext(
		spr: int,
		subimg: float,
		px: float,
		py: float,
		xs: float,
		ys: float,
		rot: float,
		col: int,
		alpha: float
) -> void:
	renderer.draw_sprite_ext(spr, subimg, px, py, xs, ys, rot, col, alpha)


func draw_sprite_part(
		spr: int,
		subimg: float,
		left: float,
		top: float,
		w: float,
		h: float,
		px: float,
		py: float
) -> void:
	renderer.draw_sprite_part(spr, subimg, left, top, w, h, px, py)


# gdlint:ignore=function-arguments-number
func draw_sprite_part_ext(
		spr: int,
		subimg: float,
		left: float,
		top: float,
		w: float,
		h: float,
		px: float,
		py: float,
		xs: float,
		ys: float,
		col: int,
		alpha: float
) -> void:
	renderer.draw_sprite_part_ext(spr, subimg, left, top, w, h, px, py, xs, ys, col, alpha)


func draw_sprite_stretched(spr: int, subimg: float, px: float, py: float, w: float, h: float) -> void:
	renderer.draw_sprite_stretched(spr, subimg, px, py, w, h)


func draw_sprite_stretched_ext(
		spr: int,
		subimg: float,
		px: float,
		py: float,
		w: float,
		h: float,
		col: int,
		alpha: float
) -> void:
	renderer.draw_sprite_stretched_ext(spr, subimg, px, py, w, h, col, alpha)


func sprite_get_width(spr: int) -> float:
	return renderer.sprite_get_width(spr)


func sprite_get_height(spr: int) -> float:
	return renderer.sprite_get_height(spr)


func sprite_get_xoffset(spr: int) -> float:
	return renderer.sprite_get_xoffset(spr)


func sprite_get_yoffset(spr: int) -> float:
	return renderer.sprite_get_yoffset(spr)


func sprite_get_number(spr: int) -> float:
	return renderer.sprite_get_number(spr)


func sprite_get_bbox_left(spr: int) -> float:
	return renderer.sprite_get_bbox_left(spr)


func sprite_get_bbox_right(spr: int) -> float:
	return renderer.sprite_get_bbox_right(spr)


func sprite_get_bbox_top(spr: int) -> float:
	return renderer.sprite_get_bbox_top(spr)


func sprite_get_bbox_bottom(spr: int) -> float:
	return renderer.sprite_get_bbox_bottom(spr)


func sprite_get_name(spr: int) -> String:
	return renderer.sprite_get_name(spr)


func sprite_exists(spr: int) -> bool:
	return renderer.sprite_exists(spr)


func draw_rectangle(x1: float, y1: float, x2: float, y2: float, outline: bool) -> void:
	renderer.draw_rectangle(x1, y1, x2, y2, outline)


func draw_rectangle_colour(
		x1: float,
		y1: float,
		x2: float,
		y2: float,
		c1: int,
		_c2: int,
		_c3: int,
		_c4: int,
		outline: bool
) -> void:
	renderer.draw_rectangle_colour(x1, y1, x2, y2, c1, _c2, _c3, _c4, outline)


func draw_circle(px: float, py: float, r: float, outline: bool) -> void:
	renderer.draw_circle(px, py, r, outline)


func draw_circle_colour(px: float, py: float, r: float, c1: int, _c2: int, outline: bool) -> void:
	renderer.draw_circle_colour(px, py, r, c1, _c2, outline)


func draw_line(x1: float, y1: float, x2: float, y2: float) -> void:
	renderer.draw_line(x1, y1, x2, y2)


func draw_clear(col: int) -> void:
	renderer.draw_clear(col)


func draw_clear_alpha(col: int, alpha: float) -> void:
	renderer.draw_clear_alpha(col, alpha)


func font_add(
		file_name: String,
		size: float,
		_bold: Variant,
		_italic: Variant,
		_first: float,
		_last: float,
		latin_font: Font = null,
		latin_size: int = 0
) -> int:
	return renderer.font_add(file_name, size, _bold, _italic, _first, _last, latin_font, latin_size)


func font_add_sprite_ext(spr: int, string_map: String, prop: Variant, sep: float) -> int:
	return renderer.font_add_sprite_ext(spr, string_map, prop, sep)


func string_width(v: Variant) -> float:
	return renderer.string_width(v)


func string_height(v: Variant) -> float:
	return renderer.string_height(v)


func draw_text(px: float, py: float, v: Variant) -> void:
	renderer.draw_text(px, py, v)


func draw_text_colour(px: float, py: float, v: Variant, c1: int, _c2: int, _c3: int, _c4: int, alpha: float) -> void:
	renderer.draw_text_colour(px, py, v, c1, _c2, _c3, _c4, alpha)


func draw_text_color(px: float, py: float, v: Variant, c1: int, c2: int, c3: int, c4: int, alpha: float) -> void:
	renderer.draw_text_color(px, py, v, c1, c2, c3, c4, alpha)


func draw_text_transformed(px: float, py: float, v: Variant, xs: float, ys: float, angle: float) -> void:
	renderer.draw_text_transformed(px, py, v, xs, ys, angle)


# gdlint:ignore=function-arguments-number
func draw_text_ext_transformed_colour(
		px: float,
		py: float,
		v: Variant,
		sep: float,
		_w: float,
		xs: float,
		ys: float,
		angle: float,
		c1: int,
		_c2: int,
		_c3: int,
		_c4: int,
		alpha: float
) -> void:
	renderer.draw_text_ext_transformed_colour(px, py, v, sep, _w, xs, ys, angle, c1, _c2, _c3, _c4, alpha)


func view_get_camera(v: int) -> int:
	return renderer.camera.view_get_camera(v)


func view_set_camera(v: int, cam: int) -> void:
	renderer.camera.view_set_camera(v, cam)


func view_get_visible(v: int) -> bool:
	return renderer.camera.view_get_visible(v)


func view_set_visible(v: int, vis: Variant) -> void:
	renderer.camera.view_set_visible(v, vis)


func view_get_xport(v: int) -> float:
	return renderer.camera.view_get_xport(v)


func view_get_yport(v: int) -> float:
	return renderer.camera.view_get_yport(v)


func view_get_wport(v: int) -> float:
	return renderer.camera.view_get_wport(v)


func view_get_hport(v: int) -> float:
	return renderer.camera.view_get_hport(v)


func view_set_xport(v: int, val: float) -> void:
	renderer.camera.view_set_xport(v, val)


func view_set_yport(v: int, val: float) -> void:
	renderer.camera.view_set_yport(v, val)


func view_set_wport(v: int, val: float) -> void:
	renderer.camera.view_set_wport(v, val)


func view_set_hport(v: int, val: float) -> void:
	renderer.camera.view_set_hport(v, val)


func camera_get_view_x(cam: int) -> float:
	return renderer.camera.camera_get_view_x(cam)


func camera_get_view_y(cam: int) -> float:
	return renderer.camera.camera_get_view_y(cam)


func camera_get_view_width(cam: int) -> float:
	return renderer.camera.camera_get_view_width(cam)


func camera_get_view_height(cam: int) -> float:
	return renderer.camera.camera_get_view_height(cam)


func camera_get_view_angle(cam: int) -> float:
	return renderer.camera.camera_get_view_angle(cam)


func camera_get_view_target(cam: int) -> Variant:
	return renderer.camera.camera_get_view_target(cam)


func camera_get_view_border_x(cam: int) -> float:
	return renderer.camera.camera_get_view_border_x(cam)


func camera_get_view_border_y(cam: int) -> float:
	return renderer.camera.camera_get_view_border_y(cam)


func camera_get_view_speed_x(cam: int) -> float:
	return renderer.camera.camera_get_view_speed_x(cam)


func camera_get_view_speed_y(cam: int) -> float:
	return renderer.camera.camera_get_view_speed_y(cam)


func camera_set_view_pos(cam: int, px: float, py: float) -> void:
	renderer.camera.camera_set_view_pos(cam, px, py)


func camera_set_view_size(cam: int, w: float, h: float) -> void:
	renderer.camera.camera_set_view_size(cam, w, h)


func camera_set_view_angle(cam: int, a: float) -> void:
	renderer.camera.camera_set_view_angle(cam, a)


func camera_set_view_target(cam: int, target: Variant) -> void:
	renderer.camera.camera_set_view_target(cam, target)


func camera_set_view_border(cam: int, bx: float, by: float) -> void:
	renderer.camera.camera_set_view_border(cam, bx, by)


func camera_set_view_speed(cam: int, sx: float, sy: float) -> void:
	renderer.camera.camera_set_view_speed(cam, sx, sy)


func window_set_size(w: float, h: float) -> void:
	_legacy_system.window_set_size(w, h)


func window_set_game_size(w: float, h: float) -> void:
	_legacy_system.window_set_game_size(w, h)


func window_get_width() -> float:
	return _legacy_system.window_get_width()


func window_get_height() -> float:
	return _legacy_system.window_get_height()


func window_center() -> void:
	_legacy_system.window_center()


func display_reset(_aa: float, _vsync: Variant) -> void:
	_legacy_system.display_reset(_aa, _vsync)


func display_get_width() -> float:
	return _legacy_system.display_get_width()


func display_get_height() -> float:
	return _legacy_system.display_get_height()


func display_set_gui_size(w: float, h: float) -> void:
	renderer.display_set_gui_size(w, h)


func display_get_gui_width() -> float:
	return renderer.display_get_gui_width()


func display_get_gui_height() -> float:
	return renderer.display_get_gui_height()


func display_set_timing_method(m: float) -> void:
	_legacy_system.display_set_timing_method(m)


func display_get_timing_method() -> int:
	return _legacy_system.display_get_timing_method()


func display_set_sleep_margin(v: float) -> void:
	_legacy_system.display_set_sleep_margin(v)


func display_get_sleep_margin() -> float:
	return _legacy_system.display_get_sleep_margin()


func application_surface_draw_enable(on: Variant) -> void:
	renderer.application_surface_draw_enable(on)


func surface_resize(surf: float, w: float, h: float) -> void:
	renderer.surface_resize(surf, w, h)


func gpu_set_blendenable(on: Variant) -> void:
	renderer.gpu_set_blendenable(on)


func gpu_get_blendenable() -> bool:
	return renderer.gpu_get_blendenable()


func gpu_set_blendmode(mode: float) -> void:
	renderer.gpu_set_blendmode(mode)


func gpu_get_blendmode() -> int:
	return renderer.gpu_get_blendmode()


func sprite_create_from_surface(
		surf: float,
		px: float,
		py: float,
		w: float,
		h: float,
		_removeback: Variant,
		_smooth: Variant,
		xo: float,
		yo: float
) -> int:
	return renderer.sprite_create_from_surface(surf, px, py, w, h, _removeback, _smooth, xo, yo)


func sprite_delete(spr: float) -> void:
	renderer.dynamic_sprites.sprite_delete(spr)


func shader_get_uniform(sh: float, uniform: String) -> int:
	return renderer.shader_get_uniform(sh, uniform)


func shader_set(sh: float) -> void:
	renderer.shader_set(sh)


func shader_reset() -> void:
	renderer.shader_reset()


func set_palette_tint(primary: Color, secondary: Color, strength: float) -> void:
	renderer.set_palette_tint(primary, secondary, strength)


func reset_palette_tint() -> void:
	renderer.reset_palette_tint()


func shader_is_compiled(sh: float) -> bool:
	return renderer.shader_is_compiled(sh)


func surface_create(w: float, h: float) -> int:
	return renderer.surface_create(w, h)


func surface_get_width(surf: float) -> float:
	return renderer.surface_get_width(surf)


func surface_get_height(surf: float) -> float:
	return renderer.surface_get_height(surf)


func surface_exists(surf: float) -> bool:
	return renderer.surface_exists(surf)


func surface_free(surf: float) -> void:
	renderer.surface_free(surf)


func surface_set_target(surf: float) -> void:
	renderer.surface_set_target(surf)


func surface_reset_target() -> void:
	renderer.surface_reset_target()


func draw_surface_stretched(surf: float, px: float, py: float, w: float, h: float) -> void:
	renderer.draw_surface_stretched(surf, px, py, w, h)


func draw_surface_stretched_ext(surf: float, px: float, py: float, w: float, h: float, col: int, alpha: float) -> void:
	renderer.draw_surface_stretched_ext(surf, px, py, w, h, col, alpha)


func draw_surface(surf: float, px: float, py: float) -> void:
	renderer.draw_surface(surf, px, py)


func view_set_surface_id(view: int, surface: int) -> void:
	renderer.camera.view_set_surface_id(view, surface)


func view_get_surface_id(view: int) -> int:
	return renderer.camera.view_get_surface_id(view)



func layer_get_all() -> Array:
	return _layer_manager.layer_get_all()


func layer_get_id(layer_name: String) -> int:
	return _layer_manager.layer_get_id(layer_name)


func layer_exists(id: Variant) -> bool:
	return _layer_manager.layer_exists(id)


func layer_get_name(id: Variant) -> String:
	return _layer_manager.layer_get_name(id)


func layer_create(d: float, layer_name: String = "") -> int:
	return _layer_manager.layer_create(d, layer_name)


func layer_destroy(id: Variant) -> void:
	_layer_manager.layer_destroy(id)


func layer_depth(id: Variant, d: float) -> void:
	_layer_manager.layer_depth(id, d)


func layer_get_depth(id: Variant) -> float:
	return _layer_manager.layer_get_depth(id)


func layer_set_visible(id: Variant, vis: Variant) -> void:
	_layer_manager.layer_set_visible(id, vis)


func layer_get_visible(id: Variant) -> bool:
	return _layer_manager.layer_get_visible(id)


func layer_x(id: Variant, v: float) -> void:
	_layer_manager.layer_x(id, v)


func layer_y(id: Variant, v: float) -> void:
	_layer_manager.layer_y(id, v)


func layer_get_x(id: Variant) -> float:
	return _layer_manager.layer_get_x(id)


func layer_get_y(id: Variant) -> float:
	return _layer_manager.layer_get_y(id)


func layer_hspeed(id: Variant, v: float) -> void:
	_layer_manager.layer_hspeed(id, v)


func layer_vspeed(id: Variant, v: float) -> void:
	_layer_manager.layer_vspeed(id, v)


func layer_get_hspeed(id: Variant) -> float:
	return _layer_manager.layer_get_hspeed(id)


func layer_get_vspeed(id: Variant) -> float:
	return _layer_manager.layer_get_vspeed(id)


func layer_get_all_elements(id: Variant) -> Array:
	return _layer_manager.layer_get_all_elements(id)


func layer_get_element_type(el: Variant) -> int:
	return _layer_manager.layer_get_element_type(el)


func layer_sprite_exists(_id: Variant, _el: Variant) -> bool:
	return _layer_manager.layer_sprite_exists(_id, _el)


func layer_background_create(id: Variant, spr: float) -> int:
	return _layer_manager.layer_background_create(id, spr)


func layer_background_get_id(id: Variant) -> int:
	return _layer_manager.layer_background_get_id(id)


func layer_background_exists(id: Variant, el: Variant) -> bool:
	return _layer_manager.layer_background_exists(id, el)


func layer_background_change(el: Variant, spr: float) -> void:
	_layer_manager.layer_background_change(el, spr)


func layer_background_get_sprite(el: Variant) -> int:
	return _layer_manager.layer_background_get_sprite(el)


func layer_background_get_index(el: Variant) -> float:
	return _layer_manager.layer_background_get_index(el)


func layer_background_visible(el: Variant, v: Variant) -> void:
	_layer_manager.layer_background_visible(el, v)


func layer_background_get_visible(el: Variant) -> bool:
	return _layer_manager.layer_background_get_visible(el)


func layer_background_htiled(el: Variant, v: Variant) -> void:
	_layer_manager.layer_background_htiled(el, v)


func layer_background_get_htiled(el: Variant) -> bool:
	return _layer_manager.layer_background_get_htiled(el)


func layer_background_vtiled(el: Variant, v: Variant) -> void:
	_layer_manager.layer_background_vtiled(el, v)


func layer_background_get_vtiled(el: Variant) -> bool:
	return _layer_manager.layer_background_get_vtiled(el)


func layer_background_stretch(el: Variant, v: Variant) -> void:
	_layer_manager.layer_background_stretch(el, v)


func layer_background_get_stretch(el: Variant) -> bool:
	return _layer_manager.layer_background_get_stretch(el)


func layer_background_xscale(el: Variant, v: float) -> void:
	_layer_manager.layer_background_xscale(el, v)


func layer_background_get_xscale(el: Variant) -> float:
	return _layer_manager.layer_background_get_xscale(el)


func layer_background_yscale(el: Variant, v: float) -> void:
	_layer_manager.layer_background_yscale(el, v)


func layer_background_get_yscale(el: Variant) -> float:
	return _layer_manager.layer_background_get_yscale(el)


func layer_background_blend(el: Variant, col: float) -> void:
	_layer_manager.layer_background_blend(el, col)


func layer_background_get_blend(el: Variant) -> int:
	return _layer_manager.layer_background_get_blend(el)


func layer_background_alpha(el: Variant, a: float) -> void:
	_layer_manager.layer_background_alpha(el, a)


func layer_background_get_alpha(el: Variant) -> float:
	return _layer_manager.layer_background_get_alpha(el)


func layer_background_index(el: Variant, v: float) -> void:
	_layer_manager.layer_background_index(el, v)


func layer_background_speed(el: Variant, v: float) -> void:
	_layer_manager.layer_background_speed(el, v)



func gml_release_mode(_enable: Variant) -> void:
	_legacy_system.gml_release_mode(_enable)


func math_set_epsilon(e: float) -> void:
	_legacy_system.math_set_epsilon(e)


func url_open(url: String) -> void:
	_legacy_system.url_open(url)


func os_get_language() -> String:
	return _legacy_system.os_get_language()


func array_length_1d(a: Variant) -> float:
	return _legacy_system.array_length_1d(a)


func array_length(a: Variant) -> float:
	return _legacy_system.array_length(a)


func aset(a: Array, i: float, v: Variant) -> void:
	_legacy_system.aset(a, i, v)


func veq(a: Variant, b: Variant) -> bool:
	return _legacy_system.veq(a, b)



func _fix_path(p: String) -> String:
	return _legacy_files._fix_path(p)


func file_exists(p: String) -> bool:
	return _legacy_files.file_exists(p)


func directory_exists(p: String) -> bool:
	return _legacy_files.directory_exists(p)


func directory_create(p: String) -> void:
	_legacy_files.directory_create(p)


func file_delete(filename: String) -> bool:
	return _legacy_files.file_delete(filename)



func virtual_key_add(_px: float, _py: float, _w: float, _h: float, _key: float) -> int:
	return _input_router.virtual_key_add(_px, _py, _w, _h, _key)


func virtual_key_delete(_id: Variant) -> void:
	_input_router.virtual_key_delete(_id)


func shader_set_uniform_f(handle: float, ...values: Array) -> void:
	renderer.shader_set_uniform_f(handle, values)


func _headless() -> bool:
	return _legacy_system.is_headless()


func output_rect() -> Rect2:
	return renderer.output_rect


func track_actor(actor: GMObject) -> void:
	presentation.track_actor(actor)


func register_sprite(
	asset_name: String, texture_path: String, frames: int = 1, origin: Vector2 = Vector2.ZERO,
	bbox: Rect2i = Rect2i(), fps: float = 10.0, precise_mask: bool = false,
) -> int:
	return _compatibility.register_sprite(asset_name, texture_path, frames, origin, bbox, fps, precise_mask)


func register_sound(asset_name: String, audio_path: String, volume: float = 1.0) -> int:
	return _compatibility.register_sound(asset_name, audio_path, volume)


func register_object(
		obj_name: String,
		script: GDScript,
		parent: int = -1,
		sprite: int = -1,
		mask: int = -1,
		obj_depth: float = 0.0
) -> int:
	return runtime.register_object(obj_name, script, parent, sprite, mask, obj_depth)


func object_get_name(obj: int) -> String:
	return runtime.object_get_name(obj)


func object_get_parent(obj: int) -> int:
	return runtime.object_get_parent(obj)


func object_is_ancestor(obj: int, par: int) -> bool:
	return runtime.object_is_ancestor(obj, par)


func object_exists(obj: int) -> bool:
	return runtime.object_exists(obj)


func object_get_depth(obj: int) -> float:
	return runtime.object_get_depth(obj)


func asset_get_index(asset_name: String) -> int:
	return runtime.asset_get_index(asset_name)


func instance_create(px: float, py: float, obj: int) -> GMObject:
	return runtime.instance_create(px, py, obj)


func instance_create_depth(px: float, py: float, obj_depth: float, obj: int) -> GMObject:
	return runtime.instance_create_depth(px, py, obj_depth, obj)


func instance_change_inst(inst: GMObject, obj: int, perform_events: bool) -> void:
	runtime.instance_change_inst(inst, obj, perform_events)


func instance_destroy(target: Variant, execute_event: bool = true) -> void:
	runtime.instance_destroy(target, execute_event)


func instance_exists(obj: Variant) -> bool:
	return runtime.instance_exists(obj)


func instance_number(obj: int) -> int:
	return runtime.instance_number(obj)


func instance_find(obj: int, n: int) -> GMObject:
	return runtime.instance_find(obj, n)


func with_list(obj: Variant) -> Array:
	return runtime.with_list(obj)


func instance_furthest(px: float, py: float, obj: Variant) -> GMObject:
	return runtime.instance_furthest(px, py, obj)


func instance_nearest(px: float, py: float, obj: Variant) -> GMObject:
	return runtime.instance_nearest(px, py, obj)


func variable_instance_exists(inst: Variant, var_name: String) -> bool:
	return runtime.variable_instance_exists(inst, var_name)


func show_debug_message(v: Variant) -> void:
	runtime.show_debug_message(v)


func instance_deactivate_object(obj: Variant) -> void:
	runtime.instance_deactivate_object(obj)


func instance_activate_object(obj: Variant) -> void:
	runtime.instance_activate_object(obj)


func instance_deactivate_all(notme: bool, me: GMObject) -> void:
	runtime.instance_deactivate_all(notme, me)


func instance_activate_all() -> void:
	runtime.instance_activate_all()


func instance_activate_region(left: float, top: float, w: float, h: float, inside: bool) -> void:
	runtime.instance_activate_region(left, top, w, h, inside)


func instance_deactivate_region(
		left: float,
		top: float,
		w: float,
		h: float,
		inside: bool,
		notme: bool,
		me: GMObject
) -> void:
	runtime.instance_deactivate_region(left, top, w, h, inside, notme, me)


func path_get_length(path: int) -> float:
	return runtime.paths.path_get_length(path)


func path_get_x(path: int, t: float) -> float:
	return runtime.paths.path_get_x(path, t)


func path_get_y(path: int, t: float) -> float:
	return runtime.paths.path_get_y(path, t)


func path_exists(path: int) -> bool:
	return runtime.paths.path_exists(path)


func path_add() -> int:
	return runtime.paths.path_add()


func path_add_point(path: int, px: float, py: float, point_speed: float) -> void:
	runtime.paths.path_add_point(path, px, py, point_speed)


func path_start_inst(inst: GMObject, path: int, spd: float, endaction: int, absolute: bool) -> void:
	runtime.paths.path_start_inst(inst, path, spd, endaction, absolute)


func room_goto(r: int) -> void:
	runtime.room_goto(r)


func room_goto_next() -> void:
	runtime.room_goto_next()


func room_restart() -> void:
	runtime.room_restart()


func room_exists(r: int) -> bool:
	return runtime.room_exists(r)


func room_get_name(r: int) -> String:
	return runtime.room_get_name(r)


func game_end() -> void:
	runtime.game_end()


func game_start(first_room: int) -> void:
	runtime.game_start(first_room)


func truthy(v: Variant) -> bool:
	return _compatibility.truthy(v)


func gm_round(a: float) -> float:
	return _compatibility.gm_round(a)


func gm_sign(v: float) -> float:
	return _compatibility.gm_sign(v)


func frac(v: float) -> float:
	return _compatibility.frac(v)


func gm_div(a: float, b: float) -> float:
	return _compatibility.gm_div(a, b)


func gm_mod(a: float, b: float) -> float:
	return _compatibility.gm_mod(a, b)


func eq(a: float, b: float) -> bool:
	return _compatibility.eq(a, b)


func lengthdir_x(len: float, dir: float) -> float:
	return _compatibility.lengthdir_x(len, dir)


func lengthdir_y(len: float, dir: float) -> float:
	return _compatibility.lengthdir_y(len, dir)


func point_direction(x1: float, y1: float, x2: float, y2: float) -> float:
	return _compatibility.point_direction(x1, y1, x2, y2)


func point_distance(x1: float, y1: float, x2: float, y2: float) -> float:
	return _compatibility.point_distance(x1, y1, x2, y2)


func angle_difference(src: float, dest: float) -> float:
	return _compatibility.angle_difference(src, dest)


func point_in_rectangle(px: float, py: float, x1: float, y1: float, x2: float, y2: float) -> bool:
	return _compatibility.point_in_rectangle(px, py, x1, y1, x2, y2)


func point_in_circle(px: float, py: float, cx: float, cy: float, rad: float) -> bool:
	return _compatibility.point_in_circle(px, py, cx, cy, rad)


func randomise() -> void:
	_compatibility.randomise()


func random_set_seed(seed_value: int) -> void:
	_compatibility.random_set_seed(seed_value)


func random(v: float) -> float:
	return _compatibility.random(v)


func random_range(a: float, b: float) -> float:
	return _compatibility.random_range(a, b)


func irandom(v: float) -> float:
	return _compatibility.irandom(v)


func irandom_range(a: float, b: float) -> float:
	return _compatibility.irandom_range(a, b)


func string(v: Variant) -> String:
	return _compatibility.string(v)


func real(v: Variant) -> float:
	return _compatibility.real(v)


func string_length(s: String) -> float:
	return _compatibility.string_length(s)


func string_byte_length(s: String) -> float:
	return _compatibility.string_byte_length(s)


func string_copy(s: String, index: float, count: float) -> String:
	return _compatibility.string_copy(s, index, count)


func string_char_at(s: String, index: float) -> String:
	return _compatibility.string_char_at(s, index)


func string_pos(substr: String, s: String) -> float:
	return _compatibility.string_pos(substr, s)


func string_count(substr: String, s: String) -> float:
	return _compatibility.string_count(substr, s)


func string_replace_all(s: String, substr: String, newstr: String) -> String:
	return _compatibility.string_replace_all(s, substr, newstr)


func string_insert(substr: String, s: String, index: float) -> String:
	return _compatibility.string_insert(substr, s, index)


func string_delete(s: String, index: float, count: float) -> String:
	return _compatibility.string_delete(s, index, count)


func string_repeat(s: String, count: float) -> String:
	return _compatibility.string_repeat(s, count)


func string_format(val: float, total: float, dec: float) -> String:
	return _compatibility.string_format(val, total, dec)


func string_hash_to_newline(v: Variant) -> String:
	return _compatibility.string_hash_to_newline(v)


func ord(s: String) -> float:
	return _compatibility.ord(s)


func chr(v: float) -> String:
	return _compatibility.chr(v)


func make_colour_rgb(r: float, g: float, b: float) -> int:
	return _compatibility.make_colour_rgb(r, g, b)


func make_color_rgb(r: float, g: float, b: float) -> int:
	return _compatibility.make_color_rgb(r, g, b)


func gm_color(col: int, alpha: float = 1.0) -> Color:
	return _compatibility.gm_color(col, alpha)


func choose(...args: Array) -> Variant:
	return _compatibility.callv(&"choose", args)


func median(...args: Array) -> float:
	return _compatibility.callv(&"median", args)

func set_external_slot(slot: int, enabled: bool) -> void:
	_input_router.set_external_slot(slot, enabled)


func submit_external_slot(slot: int, mask: int) -> void:
	_input_router.submit_external_slot(slot, mask)
