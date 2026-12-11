class_name MultiplayerRulesConfig
extends RefCounted
## Evidence-tagged multiplayer rules configuration for SMMNE.

enum EvidenceTag { CONFIRMED, OBSERVED, SMMNE_DEFAULT }
enum Mode { VERSUS, COOP }
enum SwitchScope { ZONE_LOCAL, GLOBAL_SHARED }
enum TieBreakerMode { ROOM_JOIN_ORDER, RANDOM_PER_MATCH }
enum ProtectionStartPoint { FIRST_APPEARANCE, FIRST_CONTROLLABLE, ANIMATION_END }
enum EndPiece { FLAGPOLE_SMB1, FLAGPOLE_NSMBU, GOAL_CARD_SMB3, GOAL_TAPE_SMW, CASTLE_AXE }
enum ItemSource { LOOSE, BLOCK, PIPE, BLASTER, MOUNT }
enum ItemKind {
	MUSHROOM,
	PROGRESSIVE_POWERUP,
	COIN,
	ONE_UP,
	STAR,
	VINE,
	SPRING,
	PSWITCH,
	ENEMY,
	KEY,
	PINK_COIN,
}

const HAZARD_NONE: int = 0
const HAZARD_ENEMY_BODY: int = 1 << 0
const HAZARD_PROJECTILE: int = 1 << 1
const HAZARD_SPIKE: int = 1 << 2
const HAZARD_LAVA: int = 1 << 3
const HAZARD_CRUSH: int = 1 << 4
const HAZARD_PLAYER_STOMP: int = 1 << 5

var mode: Mode = Mode.VERSUS
var game_style: float = Scr.SMB
var switch_scope: SwitchScope = SwitchScope.ZONE_LOCAL
var tie_breaker_mode: TieBreakerMode = TieBreakerMode.ROOM_JOIN_ORDER
var protection_start_point: ProtectionStartPoint = ProtectionStartPoint.FIRST_CONTROLLABLE
var exit_protection_ticks: int = 60
var respawn_protection_ticks: int = 120
var coop_warp_protection_ticks: int = 60
var exit_protection_hazard_mask: int = HAZARD_ENEMY_BODY | HAZARD_PROJECTILE
var respawn_protection_hazard_mask: int = HAZARD_ENEMY_BODY | HAZARD_PROJECTILE | HAZARD_SPIKE
var pipe_transit_ticks_vertical: int = 35
var pipe_transit_ticks_horizontal: int = 45
var post_win_window_ticks: int = 240
var lock_warps_after_first_win: bool = true
var vote_restart_resets_clock: bool = false
var quit_lives_enabled: bool = true
var quit_lives_initial: int = 5
var coins_and_1ups_grant_lives: bool = false
var solo_restart_consumes_life_and_resets: bool = true
var stomp_steals_all_keys: bool = false
var progressive_block_forces_flower: bool = false
var star_block_single_dispense: bool = true
var env_kill_awards_clear_condition: bool = false
var grab_struggle_flips_required: int = 4
var grab_struggle_requires_jump: bool = true
var grab_release_cooldown_ticks: int = 20
var grab_throw_speed_x: float = 3.8
var grab_throw_speed_y: float = -2.2
var allow_gentle_drop_in_coop: bool = true
var yoshi_swallow_steals_keys: bool = true
var yoshi_swallow_steals_black_flag: bool = false
var yoshi_swallow_spit_speed_x: float = 4.0
var yoshi_swallow_max_ticks: int = 180
var yoshi_swallow_struggle_flips: int = 3
var mount_knockoff_on_stomp: bool = true
var coop_stomp_steals_items: bool = false
var coop_warp_protection_hazard_mask: int = HAZARD_ENEMY_BODY | HAZARD_PROJECTILE
var source_respawn_policy: Dictionary = {
	ItemSource.LOOSE: {
		"respawns_on_zone_reenter": true,
		"respawns_in_place_ticks": 300,
		"evidence": EvidenceTag.OBSERVED,
	},
	ItemSource.BLOCK: {
		"respawns_on_zone_reenter": false,
		"respawns_in_place_ticks": 0,
		"evidence": EvidenceTag.OBSERVED,
	},
	ItemSource.PIPE: {
		"respawns_on_zone_reenter": true,
		"respawns_in_place_ticks": 180,
		"evidence": EvidenceTag.SMMNE_DEFAULT,
	},
	ItemSource.BLASTER: {
		"respawns_on_zone_reenter": true,
		"respawns_in_place_ticks": 180,
		"evidence": EvidenceTag.SMMNE_DEFAULT,
	},
	ItemSource.MOUNT: {
		"respawns_on_zone_reenter": true,
		"respawns_in_place_ticks": 300,
		"evidence": EvidenceTag.OBSERVED,
	},
}


static func smb1_versus_default() -> MultiplayerRulesConfig:
	return MultiplayerRulesConfig.new()


static func coop_default() -> MultiplayerRulesConfig:
	var cfg: MultiplayerRulesConfig = MultiplayerRulesConfig.new()
	cfg.mode = Mode.COOP
	cfg.vote_restart_resets_clock = true
	return cfg


static func from_profile(profile_id: String, style_override: float = -1.0) -> MultiplayerRulesConfig:
	var key: String = profile_id.strip_edges().to_lower()
	var is_coop: bool = key.ends_with("coop") or key == "online_coop"
	var cfg: MultiplayerRulesConfig = coop_default() if is_coop else smb1_versus_default()
	if key.begins_with("smb3"):
		cfg.game_style = Scr.SMB3
	elif key.begins_with("smw"):
		cfg.game_style = Scr.SMW
	elif key.begins_with("nsmbu"):
		cfg.game_style = Scr.NSMBU
	elif key.begins_with("smb1"):
		cfg.game_style = Scr.SMB
	elif style_override >= 0.0:
		cfg.game_style = style_override
	return cfg


func allow_player_grab(style: float = -1.0) -> bool:
	var target_style: float = game_style if style < 0.0 else style
	return target_style != Scr.SMB


func lives_activation_threshold(initial_player_count: int) -> int:
	if initial_player_count >= 3:
		return 2
	if initial_player_count == 2:
		return 1
	return 0


func end_piece_allows_late_touch_loses(piece: EndPiece) -> bool:
	return piece == EndPiece.FLAGPOLE_SMB1 or piece == EndPiece.FLAGPOLE_NSMBU


func pipe_transit_ticks(horizontal: bool) -> int:
	return pipe_transit_ticks_horizontal if horizontal else pipe_transit_ticks_vertical


func get_rule_metadata() -> Dictionary:
	return {
		"question_block_4tuple": {"evidence": EvidenceTag.OBSERVED, "source": "v0.3 [J1][E2][E3]"},
		"item_source_separation": {"evidence": EvidenceTag.OBSERVED, "source": "v0.3 [E2][E3]"},
		"pipe_transit_duration": {"evidence": EvidenceTag.CONFIRMED, "source": "Nintendo Ver. 1.1.0"},
		"exit_protection": {"evidence": EvidenceTag.OBSERVED, "source": "v0.3 [J2]"},
		"respawn_protection": {"evidence": EvidenceTag.OBSERVED, "source": "v0.3 [J2][J3]"},
		"smb1_stomp_steal": {"evidence": EvidenceTag.OBSERVED, "source": "v0.3 [E2][E5]"},
		"smb1_grab_disabled": {"evidence": EvidenceTag.OBSERVED, "source": "v0.3 [E1]"},
		"tie_breaker_mode": {"evidence": EvidenceTag.SMMNE_DEFAULT, "source": "v0.3 [J5]"},
		"goal_adjudication": {"evidence": EvidenceTag.OBSERVED, "source": "v0.3 [J2][J7]"},
		"switch_scope": {"evidence": EvidenceTag.SMMNE_DEFAULT, "source": "v0.4 Card A"},
		"vote_restart_clock": {
			"evidence": EvidenceTag.CONFIRMED if mode == Mode.COOP else EvidenceTag.OBSERVED,
			"source": "Nintendo Ver. 1.1.0 / v0.4",
		},
		"quit_triggered_lives": {"evidence": EvidenceTag.OBSERVED, "source": "v0.4"},
		"zone_vs_broken_tiles": {"evidence": EvidenceTag.OBSERVED, "source": "v0.4"},
		"player_grab_throw_struggle": {"evidence": EvidenceTag.OBSERVED, "source": "v0.3 [E1][E9]"},
		"yoshi_swallow_and_mounts": {"evidence": EvidenceTag.OBSERVED, "source": "v0.3 [E2][E7]"},
		"coop_shared_clear_and_respawn": {"evidence": EvidenceTag.OBSERVED, "source": "v0.3 [J1][J4] / F-03"},
	}
