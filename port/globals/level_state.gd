class_name LevelState
extends RefCounted
## State owned by the current level, including its rules, switches, and checkpoint.

var game_style: float = 0.0
var autoscroll_speed: float = 0.0
var theme: String = ""
var bonus_music: float = 0.0
var boss_music: float = 0.0
var checkpoint: float = 0.0
var checkpoint_x: float = 0.0
var checkpoint_y: float = 0.0
var checkpoint_room: int = -4
var clear_condition_enabled: float = 0.0
var clear_condition_met: float = 0.0
var clear_condition_count: float = 0.0
var clear_condition_object: float = 0.0
var clear_condition_type: float = 0.0
var count_cull: float = 0.0
var cull_previous_x: float = 0.0
var cull_previous_y: float = 0.0
var dsm_entorno: Array = []
var ef_repeat: float = 0.0
var fade: float = 0.0
var instance_deactivate: float = 0.0
var level_music: int = -1
var mariostart: float = 0.0
var meteorites: float = 0.0
var minutos: float = 0.0
var night_mode: float = 0.0
var mondi: float = 0.0
var ms: float = 0.0
var ms_check: float = 0.0
var music_effect: float = 0.0
var n64_music: float = 0.0
var onoff: float = 0.0
var onoffblock: float = 0.0
var pblock: float = 0.0
var pink_coins: float = 0.0
var pink_coins_draw: float = 0.0
var pink_coins_total: float = 0.0
var pinkcoins_count: float = 0.0
var pswitch: float = 0.0
var sound_table: float = 0.0
var style_course: float = 0.0
var timer: float = 0.0
var water_speed: float = 0.0
var bonus_trigger_id: int = -1
var boss_trigger_id: int = -1
var pink_coin10_x: float = 0.0
var pink_coin10_y: float = 0.0
var pink_coin1_x: float = 0.0
var pink_coin1_y: float = 0.0
var pink_coin2_x: float = 0.0
var pink_coin2_y: float = 0.0
var pink_coin3_x: float = 0.0
var pink_coin3_y: float = 0.0
var pink_coin4_x: float = 0.0
var pink_coin4_y: float = 0.0
var pink_coin5_x: float = 0.0
var pink_coin5_y: float = 0.0
var pink_coin6_x: float = 0.0
var pink_coin6_y: float = 0.0
var pink_coin7_x: float = 0.0
var pink_coin7_y: float = 0.0
var pink_coin8_x: float = 0.0
var pink_coin8_y: float = 0.0
var pink_coin9_x: float = 0.0
var pink_coin9_y: float = 0.0

var bonus_trigger: GMObject:
	get: return _bonus_trigger.get_ref() as GMObject if _bonus_trigger != null else null
	set(value):
		_bonus_trigger = weakref(value) if value != null else null
		bonus_trigger_id = -1

var boss_trigger: GMObject:
	get: return _boss_trigger.get_ref() as GMObject if _boss_trigger != null else null
	set(value):
		_boss_trigger = weakref(value) if value != null else null
		boss_trigger_id = -1

var _bonus_trigger: WeakRef
var _boss_trigger: WeakRef
