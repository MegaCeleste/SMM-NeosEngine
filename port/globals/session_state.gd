class_name SessionState
extends RefCounted
## Run counters, player state, and game flow.

const PLAYER_SLOT_COUNT: int = 4

var player_states: Array[PlayerState] = [
	PlayerState.new(), PlayerState.new(), PlayerState.new(), PlayerState.new(),
]
var _active_slot_stack: Array[int] = []

## The primary player's state is the single source of truth for slot-zero legacy accessors.
var primary_player: PlayerState:
	get: return player_states[0]

var active_player_slot: int:
	get: return _active_slot_stack[_active_slot_stack.size() - 1] if not _active_slot_stack.is_empty() else 0

var active_player: PlayerState:
	get: return state_for_slot(active_player_slot)


func state_for_slot(slot: int) -> PlayerState:
	return player_states[clampi(slot, 0, PLAYER_SLOT_COUNT - 1)]


func push_active_player_slot(slot: int) -> void:
	_active_slot_stack.append(clampi(slot, 0, PLAYER_SLOT_COUNT - 1))


func pop_active_player_slot() -> void:
	if not _active_slot_stack.is_empty():
		_active_slot_stack.pop_back()


func clear_active_player_stack() -> void:
	_active_slot_stack.clear()


func has_active_slot() -> bool:
	return not _active_slot_stack.is_empty()


func has_active_player_override() -> bool:
	return not _active_slot_stack.is_empty() and active_player_slot > 0


func reset_player_states() -> void:
	for i: int in PLAYER_SLOT_COUNT:
		player_states[i] = PlayerState.new()
	_active_slot_stack.clear()

var challenge_mode_two: float = 0.0
var argument_relative: bool = false
var object_depths: Array = []
var object_id_to_depth: Array = []
var object_names: Array = []
var particle_emitters: Array = []
var particle_system: float = 0.0
var particle_types: Array = []
var big_digits: int = -1
var card: Array = []
var card_score: float = 0.0
var carrieditem: float:
	get: return active_player.carrieditem
	set(value): active_player.carrieditem = value
var carriedsprite: float:
	get: return active_player.carriedsprite
	set(value): active_player.carriedsprite = value
var carritedsprite: float:
	get: return active_player.carritedsprite
	set(value): active_player.carritedsprite = value
var clear: float = 0.0
var coin10: float = 0.0
var coins: float = 0.0
var cooldown: float = 0.0
var ctor: String = ""
var dead_type: float:
	get: return active_player.dead_type
	set(value): active_player.dead_type = value
var died: float:
	get: return active_player.died
	set(value): active_player.died = value
var discord_initialized: bool = false
var challenge_mode: float = 0.0
var font_google: int = -1
var font_google_legacy: int = -1
var foo: float = 0.0
var gh: float = 0.0
var gw: float = 0.0
var hen_mushroom: float = 0.0
var init_challenge_mode: float = 0.0
var inventory: Array = []
var jump: float:
	get: return active_player.jump
	set(value): active_player.jump = value
var key_br: float:
	get: return active_player.key_br
	set(value): active_player.key_br = value
var keymod: float = 0.0
var keys: float:
	get: return active_player.keys
	set(value): active_player.keys = value
var guardabot_level: float = 0.0
var liveleves: float = 0.0
var lives: float = 0.0
var modojuego: float = 0.0
var n64: float = 0.0
var nrecord: float = 0.0
var numbers_lives: int = -1
var palaceblue: float = 0.0
var palacegreen: float = 0.0
var palacered: float = 0.0
var palaceyellow: float = 0.0
var play: float = 0.0
var play_lock: float = 0.0
var played_levels: Array = []
var player_trail: float = 0.0
var postchange: float = 0.0
var post_level: float = 0.0
var postx: float = 0.0
var posty: float = 0.0
var powerup: float:
	get: return active_player.powerup
	set(value): active_player.powerup = value
var pp: float = 0.0
var record: float = 0.0
var reserveitem: float:
	get: return active_player.reserveitem
	set(value): active_player.reserveitem = value
var shallihold: float:
	get: return active_player.shallihold
	set(value): active_player.shallihold = value
var spacekey: float = 0.0
var ss: float = 0.0
var star: float:
	get: return active_player.star
	set(value): active_player.star = value
var star_flash: float:
	get: return active_player.star_flash
	set(value): active_player.star_flash = value
var time_digits: int = -1
var time_digits_white: int = -1
var ubsi: float = 0.0
var uhh: float = 0.0
var ver: String = ""
var warp_item: float:
	get: return active_player.warp_item
	set(value): active_player.warp_item = value
var warp_x: float:
	get: return active_player.warp_x
	set(value): active_player.warp_x = value
var warp_y: float:
	get: return active_player.warp_y
	set(value): active_player.warp_y = value
var wdigits: int = -1
var nsmbu_digits_font: int = -1
var nsmbu_points_font: int = -1
var smb_digits_font: int = -1
var smb2_digits_font: int = -1
var smb3_digits_font: int = -1
var world: float = 0.0
var ycolor: float:
	get: return active_player.ycolor
	set(value): active_player.ycolor = value
var yoshi: float:
	get: return active_player.yoshi
	set(value): active_player.yoshi = value

## The compatibility runtime owns the built-in GameMaker score counter.
var score: float:
	get: return GM.score
	set(value): GM.score = value
