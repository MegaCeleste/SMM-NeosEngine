class_name PlayerSessionState
extends RefCounted
## Layer 2 per-player session state with separated warp locks and immunity timers.

enum MountType { NONE, YOSHI, SHOE, DRY_BONES }
enum WarpPhase { NONE, ENTERING, TRAVELLING, EXITING, EXIT_REJECTED }

const LOCK_NONE: int = 0
const LOCK_TRANSFORM: int = 1 << 0
const LOCK_WARP: int = 1 << 1
const LOCK_COUNTDOWN: int = 1 << 2
const LOCK_POST_WIN: int = 1 << 3
const LOCK_GRABBED: int = 1 << 4
const LOCK_SWALLOWED: int = 1 << 5

var slot_index: int = 0
var peer_id: int = 0
var join_order: int = 0
var character: int = 0
var life_gen: int = 0
var powerup: float = Scr.cs_small
var mount: MountType = MountType.NONE
var zone_id: String = "MAIN"
var connected: bool = true
var forfeited: bool = false
var alive: bool = true

var has_personal_checkpoint: bool = false
var personal_checkpoint_pos: Vector2 = Vector2.ZERO
var personal_checkpoint_zone: String = "MAIN"

var warp_phase: WarpPhase = WarpPhase.NONE
var warp_kind: String = ""
var warp_ticks_remaining: int = 0
var input_lock_mask: int = LOCK_NONE
var collision_mask: int = 0xFF

# Separated immunity timers; never conflate exit protection with damage blink or star.
var damage_blink_ticks: int = 0
var star_invincible_ticks: int = 0
var exit_protection_ticks: int = 0
var respawn_protection_ticks: int = 0
var coop_warp_protection_ticks: int = 0
var pending_exit_protection: bool = false

var lives_active: bool = false
var lives_remaining: int = -1

# M6 extension hooks.
var mount_owner_slot: int = -1
var grabbed_by_slot: int = -1
var holding_player_slot: int = -1
var held_item_kind: String = ""
var grab_struggle_flips: int = 0
var grab_struggle_last_dir: int = 0
var grab_cooldown_ticks: int = 0
var swallowed_by_yoshi_slot: int = -1
var yoshi_swallowed_slot: int = -1
var yoshi_swallow_ticks: int = 0


func step_tick() -> void:
	if damage_blink_ticks > 0:
		damage_blink_ticks -= 1
	if star_invincible_ticks > 0:
		star_invincible_ticks -= 1
	if exit_protection_ticks > 0:
		exit_protection_ticks -= 1
	if respawn_protection_ticks > 0:
		respawn_protection_ticks -= 1
	if coop_warp_protection_ticks > 0:
		coop_warp_protection_ticks -= 1
	if warp_ticks_remaining > 0:
		warp_ticks_remaining -= 1
	if grab_cooldown_ticks > 0:
		grab_cooldown_ticks -= 1
	if yoshi_swallow_ticks > 0:
		yoshi_swallow_ticks -= 1


func grant_exit_protection(
	rules: MultiplayerRulesConfig,
	trigger_point: MultiplayerRulesConfig.ProtectionStartPoint,
) -> void:
	if trigger_point == rules.protection_start_point:
		exit_protection_ticks = rules.exit_protection_ticks
		pending_exit_protection = false
	elif trigger_point < rules.protection_start_point:
		pending_exit_protection = true


func grant_respawn_protection(rules: MultiplayerRulesConfig) -> void:
	respawn_protection_ticks = rules.respawn_protection_ticks


func grant_coop_warp_protection(rules: MultiplayerRulesConfig) -> void:
	coop_warp_protection_ticks = rules.coop_warp_protection_ticks


func evaluate_hazard(hazard_bit: int, rules: MultiplayerRulesConfig) -> Dictionary:
	if star_invincible_ticks > 0 and hazard_bit != MultiplayerRulesConfig.HAZARD_LAVA:
		if hazard_bit != MultiplayerRulesConfig.HAZARD_CRUSH:
			return {"blocked": true, "reason": "star"}
	if damage_blink_ticks > 0:
		var fatal_unblocked: bool = (
			hazard_bit == MultiplayerRulesConfig.HAZARD_LAVA
			or hazard_bit == MultiplayerRulesConfig.HAZARD_CRUSH
		)
		if not fatal_unblocked:
			return {"blocked": true, "reason": "damage_blink"}
	if respawn_protection_ticks > 0 and (rules.respawn_protection_hazard_mask & hazard_bit) != 0:
		return {"blocked": true, "reason": "respawn_protection"}
	if coop_warp_protection_ticks > 0 and (rules.coop_warp_protection_hazard_mask & hazard_bit) != 0:
		return {"blocked": true, "reason": "coop_warp_protection"}
	if exit_protection_ticks > 0 and (rules.exit_protection_hazard_mask & hazard_bit) != 0:
		return {"blocked": true, "reason": "exit_protection"}
	return {"blocked": false, "reason": "vulnerable"}


func reset_for_full_match(spawn_zone: String = "MAIN") -> void:
	powerup = Scr.cs_small
	mount = MountType.NONE
	zone_id = spawn_zone
	alive = not forfeited
	has_personal_checkpoint = false
	personal_checkpoint_pos = Vector2.ZERO
	personal_checkpoint_zone = spawn_zone
	warp_phase = WarpPhase.NONE
	warp_kind = ""
	warp_ticks_remaining = 0
	input_lock_mask = LOCK_NONE
	collision_mask = 0xFF
	damage_blink_ticks = 0
	star_invincible_ticks = 0
	exit_protection_ticks = 0
	respawn_protection_ticks = 0
	coop_warp_protection_ticks = 0
	pending_exit_protection = false
	mount_owner_slot = -1
	grabbed_by_slot = -1
	holding_player_slot = -1
	held_item_kind = ""
	grab_struggle_flips = 0
	grab_struggle_last_dir = 0
	grab_cooldown_ticks = 0
	swallowed_by_yoshi_slot = -1
	yoshi_swallowed_slot = -1
	yoshi_swallow_ticks = 0
