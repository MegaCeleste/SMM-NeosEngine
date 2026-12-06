class_name EditorState
extends RefCounted
## Editor tools, local file paths, and Guardabot selection metadata.

signal selected_entity_changed(entity_id: StringName)

var author: String = ""
var billbanzai: float = 0.0
var bobomb: float = 0.0
var bocina: float = 0.0
var bombilla: float = 0.0
var boospinning: float = 0.0
var bowser: float = 0.0
var brothers: float = 0.0
var bulletbill_base: float = 0.0
var buzzy: float = 0.0
var cannon: float = 0.0
var cheepcheep: float = 0.0
var chomp: float = 0.0
var cintas: float = 0.0
var clown: float = 0.0
var challenge_completed: float = 0.0
var completed_levels: float = 0.0
var cursor: float = 0.0:
	set(value):
		cursor = value
		if cursor == 2.0 and not selected_entity_id.is_empty():
			selected_resource = A.obj_resource_empty
var cursor_draw: float = 0.0
var data: Array = []
var description: String = ""
var descver: String = ""
var difficulty: float = 0.0
var difficultyd: float = 0.0
var levels_directory: String = ""
var door: float = 0.0
var drez: String = ""
var editor_activity: float = 0.0
var editor_lock: float = 0.0
var entorno: String = ""
var estalactita: float = 0.0
var etiq_nm: String = ""
var tag_one: float = 0.0
var loaded_tag_one: float = 0.0
var tag_two: float = 0.0
var loaded_tag_two: float = 0.0
var floruga: float = 0.0
var flower: float = 0.0
var fuegos: float = 0.0
var gato: float = 0.0
var goomba: float = 0.0
var grrrol: float = 0.0
var hammerbro: float = 0.0
var hardness: String = ""
var hongo_e: float = 0.0
var icecoin: float = 0.0
var challenge_id: float = 0.0
var intentos: String = ""
var key_h: String = ""
var koopa: float = 0.0
var last_level: String = ""
var lava_lift: float = 0.0
var level_group: float = 0.0
var level_id: String = ""
var level_like: float = 0.0
var level_name: String = ""
var guardabot_filename: String = ""
var challenge_liked: float = 0.0
var map_consult: float = 0.0
var mushroom_platform: float = 0.0
var guardabot_play_mode: float = 0.0
var nota: float = 0.0
var noteblock: float = 0.0
var number_like: float = 0.0
var pages_nm: float = 0.0
var pipetype: float = 0.0
var plant: float = 0.0
var platform: float = 0.0
var powerup_editor: float = 0.0
var opened_from_editor: float = 0.0
var resource_block: float = 0.0
var resource_create: float = 0.0
var resource_move: float = 0.0
var risas: float = 0.0
var save_filename: String = ""
var scroll_perc: float = 0.0
var selected_resource: int = 0:
	set(value):
		selected_resource = value
		selected_entity_id = &""
var selected_entity_id: StringName = &"":
	set(value):
		if selected_entity_id != value:
			selected_entity_id = value
			selected_entity_changed.emit(value)
var semisolid_platform: float = 0.0
var serpentina: float = 0.0
var size: float = 0.0
var smb2mush: float = 0.0
var sound_selection: float = 0.0
var soplete: float = 0.0
var soplete_fire: float = 0.0
var spiketop: float = 0.0
var spiny: float = 0.0
var spring: float = 0.0
var starcoin: float = 0.0
var tabvalue: float = 0.0
var tag1_pub: String = ""
var tag2_pub: String = ""
var tuberia: float = 0.0
var type_consult: float = 0.0
var user_gb: String = ""
var verpub: float = 0.0
var yoshi_egg: float = 0.0
