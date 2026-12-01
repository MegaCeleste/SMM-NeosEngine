class_name PowerupDef
extends RefCounted
## Collision and ability policy for a legacy player transformation code.

enum Mask { SMALL, BIG, MEGA }
enum Damage { TRANSFORM, FATAL, LINK, SMB2, CAP }
enum Attack { NONE, FIREBALL, CAP, ICEBALL, SUPERBALL, TAIL, SWORD, HAMMER, FLIGHT }

const SMB2_CODE: float = -80.0
const PIT_ESCAPE_CODE: float = 24.0
const LEGACY_SLIDE_CODE: float = -37.0

var id: StringName
var legacy_code: float
var classic_mask: Mask = Mask.BIG
var nsmbu_mask: Mask = Mask.BIG
var crouch_sprite: int = A.spr_smallmask
var nsmbu_crouch_sprite: int = A.spr_smallmask
var blue_yoshi_mask: bool = false
var break_bricks: bool = true
var classic_flip_blocks: bool = true
var break_on_contact: bool = false
var can_crouch: bool = true
var can_hold: bool = true
var can_pull: bool = false
var ignores_ice: bool = false
var attack: Attack = Attack.NONE
## Called with the player on its existing attack alarm. Return true to consume the action.
var attack_hook: Callable
var damage: Damage = Damage.TRANSFORM
var downgrade_code: float = Scr.cs_big
var reset_music_on_damage: bool = false
var downgrade_sprite: int = -1


func _init(powerup_id: StringName = &"", code: float = Scr.cs_big) -> void:
	id = powerup_id
	legacy_code = code


func try_attack(player: PlayerBase) -> bool:
	return attack_hook.is_valid() and attack_hook.call(player) == true
