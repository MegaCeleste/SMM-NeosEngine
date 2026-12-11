# SMMNE Multiplayer Gameplay Refactoring & State Model

> Status: Active Specification (Pre-Implementation)
> Scope: Breaking Single-Mario Assumptions (`M0`), Three-Layer Authoritative State Model (`M3`), Evidence-Tagged `MultiplayerRulesConfig`, and Post-MVP Style/Co-op Contracts (`M6`)
> Related: [overview-and-roadmap.md](overview-and-roadmap.md) | [architecture-and-protocol.md](architecture-and-protocol.md) | [ui-and-testing.md](ui-and-testing.md) | [SMM2联机机制规格-v0.4.md](../../reference/SMM2%E8%81%94%E6%9C%BA%E6%9C%BA%E5%88%B6%E8%A7%84%E6%A0%BC-v0.4.md)

---

## 1. Breaking Single-Player Assumptions (Codebase Refactoring Map)

Current gameplay code assumes a single Mario instance and global singleton state. `M0` resolves these assumptions cleanly while keeping single-player behavior 100% intact through compatibility bridges.

### 1.1 Multi-Slot Input Abstraction
- **Current State**:
  - `port/gm/input_router.gd` (`lines 32–55, 273–307`) tracks a single global `_physical_keys[256]` / `_virtual_counts[256]` / `_key_down/pressed/released[256]` state.
  - `port/objects/core/obj_persistent.gd` (`lines 224–334`) loops over up to 5 gamepads (`gp_count = 0..4`) but merges all of them into the same global key state (`G.arriba`, `G.abajo`, `G.izquierda`, `G.derecha`, `G.saltar`, `G.saltar_spin`, `G.lanzar_agarrar`).
  - `port/ui/touch_play_controls.gd` (`lines 47–88`) maps touch fingers to the same global keycodes.
- **Target Design**:
  - Introduce `PlayerInputFrame` (directional axes/buttons, `jump`, `spin_jump`, `run_grab`, `pause`, `seq`).
  - Expand `InputRouter` to hold `slot_frames: Array[PlayerInputFrame]` (`slots 0..3`).
  - Local keyboard/touch/gamepad `0` feeds slot `0`; network input packets (or local P2–P4 controllers) feed slots `1..3`.
  - `PlayerBase` and its components (`port/objects/player/components/*.gd`) query `player.input_down(action)` / `player.input_pressed(action)` / `player.input_released(action)` instead of global `GM.keyboard_check*(G.*)`.
  - Legacy `GM.keyboard_check*(G.*)` calls remain bridged to slot `0` for menus and single-player compatibility.

### 1.2 Global-to-Player State Extraction
Currently stored on `G.session` (`port/globals/session_state.gd`) and `G.config` (`port/globals/game_config.gd`) and read globally by `PowerupRegistry.current()`, `port/scripts/player/scr_mario*.gd`, and `obj_door_lock.gd`:

| Field(s) | Current Owner | Target Multiplayer Owner | Single-Player Compat |
|---|---|---|---|
| `powerup` | `G.session` (`G.powerup`) | `PlayerSessionState.powerup` | Slot `0` mirrors to `G.session.powerup` when offline |
| `yoshi`, `ycolor`, `carrieditem`, `carriedsprite`, `carritedsprite` | `G.session` | `PlayerSessionState` | Slot `0` mirrors to `G.session` |
| `warp_item`, `warp_x`, `warp_y` | `G.session` | `PlayerSessionState` | Slot `0` mirrors to `G.session` |
| `keys` | `G.session` (`G.keys`) + unused `obj_mario.keys` | `OwnershipRegistry` + `PlayerSessionState` | Synced from slot `0` |
| `dead_type`, `died`, `star`, `star_flash`, `reserveitem`, `shallihold`, `jump`, `key_br` | `G.session` | `PlayerSessionState` | Slot `0` mirrors to `G.session` |
| `character` (`G.jugador`) | `G.config` | `PlayerSessionState.character` | Slot `0` defaults from `G.config.character` |
| `pmeter` | `obj_levelmanager.gd` (`lines 544–657`) | `PlayerSessionState.pmeter` | Slot `0` mirrors to `LevelManager.pmeter` |

### 1.3 Resolving the 8 Single-Player Blockers

| # | Verified Blocker Location | Single-Player Behavior | `M0` / `M3` Multiplayer Fix |
|---|---|---|---|
| **1** | `port/objects/core/obj_levelmanager.gd:326–329` | Destroys any `obj_mario` when `instance_number(A.obj_mario) > 1` | Gate behind `not MultiplayerSession.is_multiplayer()` (or remove once `PlayerRegistry` manages spawns) |
| **2** | `port/objects/core/obj_levelmanager.gd:256–268` & `obj_autoscroll.gd:21–58` | Deactivates entities outside single `view_camera[0]` and clamps Mario to `camera_get_view_x(0)` | **Server**: replace with Union of Player Activation Windows (`RuntimeLoop` provider hook); **Client**: render local player camera independently without altering authoritative bounds |
| **3** | `port/objects/player/obj_deadmario.gd:11–92, 151–167, 170–452` | Halts music/clock, clears uncheckpointed pink coins, zeroes ~40 entity types, calls `Scr.scr_restart()` | Per-player death/respawn coroutine (`PlayerSessionState.life_gen += 1`); full-room restart only via Vote-to-Restart or final-life game over |
| **4** | `port/objects/player/obj_mario_transform2.gd:40–106, 238–331` | Freezes all `obj_mario`, calls `GM.instance_deactivate_all(true, self)`, mutates global `G.powerup` during blink | Lock **only** the transforming player's input & hitbox; world clock and other players continue running; blink uses per-player visual state |
| **5** | `port/objects/player/obj_invincibility.gd:78–87, 124–147` | Attaches only to `GM.instance_find(A.obj_mario, 0)` and sets `invincible = -1.0` on all Marios | Bind `owner_player_id` on `obj_invincibility`; player speed boost checks `player.has_star()` instead of `instance_number(A.obj_invincibility)` |
| **6** | `port/objects/core/obj_holdparent.gd`, `obj_yoshi2.gd`, `obj_kuriboshoe.gd` | Missing `owner_player_id`; uses `instance_find(A.obj_mario, 0)` and `with_list(A.obj_mario)` broadcasts | Store explicit `owner_player_id`; resolve interactions via the colliding/holding `PlayerBase` instance |
| **7** | `port/objects/gimmicks/obj_door.gd`, `obj_door_lock.gd`, `obj_tuberia.gd`, `obj_player_warp.gd`, `obj_player_goal_parent.gd`, `obj_persistent.gd:610–618` | Destroys **all** `obj_mario`, pauses `LevelClock` & autoscroll, calls `instance_deactivate_all` for 30 ticks; goal clears all enemies | Per-player warp state (`warp_phase`); only the warping player enters warp animation while world time ticks; goal uses `endPiece` adjudication |
| **8** | `port/objects/core/obj_levelmanager.gd:544–657` | `alarm[7..9]` computes `pmeter` for `instance_find(A.obj_mario, 0)` | Move P-Meter tick calculation into `PlayerMovement` / `PlayerBase` per player |

### 1.4 Systematic `obj_mario` Query Migration Helpers
Create a lightweight `PlayerRegistry` helper (`port/objects/player/player_registry.gd`) to replace the 4 legacy query patterns:
- `GM.instance_find(A.obj_mario, 0)` -> `PlayerRegistry.nearest_player(x, y)` (for enemy AI/homing) or `PlayerRegistry.by_slot(slot)` / `local_player()` (for camera/HUD).
- `for inst in GM.with_list(A.obj_mario):` -> explicit `PlayerRegistry.all_active_players()` only when intentionally global, never for single-player mutations.
- `GM.instance_exists(A.obj_mario)` -> `PlayerRegistry.any_alive()` or `MatchRoomState.is_world_clock_running()`.
- `place_meeting / collision_rectangle(..., A.obj_mario)` -> `PlayerRegistry.overlapping_players(bbox)` so two players standing at the same door, pipe, conveyor, or ?-block are both evaluated rather than only the lowest `_uid`.

---

## 2. Three-Layer Authoritative State Model

Following Section 8 of [SMM2联机机制规格-v0.4.md](../../reference/SMM2%E8%81%94%E6%9C%BA%E6%9C%BA%E5%88%B6%E8%A7%84%E6%A0%BC-v0.4.md), multiplayer simulation state is strictly divided into **three independent layers** (never collapsed into a single `is_multiplayer` boolean or single reset function):

### Layer 1: Room & Zone State (`MatchRoomState` & `ZoneOccupancyState`)
- **Match Lifecycle & Clock**: `phase` (`COUNTDOWN`, `PLAYING`, `POST_WIN_WINDOW`, `FINISHED`), `world_tick`, `remaining_ticks`.
- **Logical Zone Tracking (`zone_id`)**:
  - Note: In SMMNE, pipes (`obj_tuberia.gd`) and doors (`obj_door.gd`) currently teleport within one Godot room rather than calling `room_goto`. `ZoneOccupancyState` partitions the level by warp-target regions / sub-areas (`MAIN`, `SUB1`, etc.) and tracks `active_players_in_zone[zone_id]`.
- **Tile Destruction vs Entity Respawn (v0.4 Rule)**:
  - `broken_tiles: Dictionary` (keyed by tile coordinate): **persists across zone exits and scrolling**; cleared **only** on full-match Vote-to-Restart.
  - `zone_entities`: enemies/items that reset **only** when `active_players_in_zone[zone_id]` drops to `0` and a player later re-enters (when at least one player stays in the zone, defeated enemies/picked-up items do not respawn from another player's warp/respawn).
- **Switches (`ON/OFF` & `P-Switch`)**:
  - Track `onoff_state`, `pswitch_ticks_remaining`, and `switch_scope` (`ZONE_LOCAL` vs `GLOBAL_SHARED` via `MultiplayerRulesConfig`, keeping cross-zone propagation configurable until dual-console verified).
- **Vote-to-Restart State Machine (v0.4 Rule)**:
  - Tracks `active_voters` (excludes disconnected or forfeited players) and `votes_cast`.
  - Individual "Restart from Start" automatically **withdraws** the player's prior global restart vote.
  - **Mode Split**:
    - **Online Versus**: Full-room reset restarts layout and positions **without refilling the remaining match clock** (`OBSERVED` in v0.4).
    - **Online Co-op (`M6`)**: Full-room reset restores the full level timer (`CONFIRMED` Nintendo Ver. 1.1.0).

### Layer 2: Player & Life State (`PlayerSessionState`)
- **Identity & Vitals**: `player_id`, `slot_index (0..3)`, `character`, `life_gen: int` (incremented on every death), `powerup`, `mount` (`NONE`, `YOSHI`, `SHOE`, `DRY_BONES`), `zone_id`, `personal_checkpoint`.
- **Warp & Lock Separation**:
  - `warp_phase` (`NONE`, `ENTERING`, `TRAVELLING`, `EXITING`), `input_lock_mask`, `collision_mask`.
- **Separated Immunity Flags** (NEVER reuse `damage_blink` or `star` for exit protection):
  - `damage_blink_ticks: int`
  - `star_invincible_ticks: int`
  - `exit_protection_ticks: int`
  - `respawn_protection_ticks: int`
  - `coop_warp_protection_ticks: int` (`M6`)
- **Quit-Triggered Versus Lives (`v0.4` Rule)**:
  - Not hardcoded to 5 for all matches. Activated dynamically per `MultiplayerRulesConfig.lives_activation_rule` (e.g., `OBSERVED`: 5 lives enabled when 3–4p match drops to 2 active players, or 2p match drops to 1; coins and 1UPs do **not** increment this balance; when only 1 player remains, individual restart consumes 1 life and resets level layout).

### Layer 3: Independent Transferable Ownership (`OwnershipRegistry`)
- **Keys & Unlocked Doors**:
  - `key_owners: Array[int]` (list of `{ key_id, owner_slot, zone_id, bubble_state }`).
  - `unlocked_doors: Dictionary` (`door_id -> true`): once one player unlocks a standard key door, subsequent players may pass through (`OBSERVED` [J6]).
- **Pink Coins**: `pink_coins_collected_mask` is pooled across the match; the player who collects the **final** pink coin receives the spawned key (`OBSERVED` [E2][E6]).
- **Clear-Condition Ownership (Black Flag)**:
  - For count-based conditions (e.g., defeat N enemies / collect N coins), counts accumulate globally; the player reaching the threshold receives the transferable **black flag** (`goal_qualified_slot`).
  - For state/item conditions (e.g., reach goal as Fire Mario / holding item), eligibility is evaluated **per player in real time** and is lost immediately if the player loses that powerup or drops the item (`OBSERVED` [J1][J3]).

---

## 3. `MultiplayerRulesConfig` & Evidence Taxonomy

Every behavioral parameter in `port/net/rules/multiplayer_rules_config.gd` carries an explicit evidence tag:
- **`CONFIRMED`**: Explicitly documented by official Nintendo release notes / site.
- **`OBSERVED`**: Supported by player tests / Japanese wiki records; kept configurable pending dual-console verification.
- **`SMMNE_DEFAULT`**: Explicit engineering default where exact frame counts or tie-breakers are unverified.

| Rule Domain | Parameter / Behavior | Evidence Tag | MVP (`M3` SMB1 Versus) Specification |
|---|---|---|---|
| **?-Block Eligibility** | 4-Tuple Ledger: `activation`, `spawned_pickup`, `collected_by`, `eligible_player_life`, `source_block` | `OBSERVED` | A bumps -> B steals -> A may re-bump; if B steals second item, A has no third bump. Player death (`life_gen += 1`) restores personal eligibility. Prohibits naive `hitMask` or infinite restocking. |
| **Other Block / Loose Items** | Separate rules for Coin, 1UP, Star, Progressive Powerup, Vine, Spring, P-Switch, Enemy; split by source (`LOOSE`, `PIPE`, `BLOCK`, `BLASTER`, `MOUNT`) | `OBSERVED` / `SMMNE_DEFAULT` | Do not share one cooldown/quota across all item types or sources; loose items & mounts follow `source_respawn_policy`. |
| **Pipe Travel Time** | Online pipe traversal duration invariant to player powerup/state | `CONFIRMED` | Fixed canonical tick count per pipe direction regardless of Big/Small/Fire state (Nintendo 1.1.0). |
| **Exit & Respawn Protection** | `exit_protection_ticks` (~60 ticks / `1.0 s`) vs `respawn_protection_ticks` (~120 ticks / `2.0 s`) | `OBSERVED` / `SMMNE_DEFAULT` | Track start-point marker (`FIRST_CONTROLLABLE` default, configurable) and per-hazard bitmask (`ENEMY_BODY`, `PROJECTILE`, `SPIKE`, `LAVA`, `CRUSH`, `PLAYER_STOMP`). Default deny unverified immunities; blocked exits mark `EXIT_REJECTED`. |
| **SMB1 Player Interaction** | Stomp bounce & steal vs Grabbing | `OBSERVED` | Stomping from above bounces attacker and steals transferable keys / black flag. Normal player grabbing is **explicitly disabled in SMB1** (reserved for `M6` SMB3/SMW/NSMBU). |
| **Same-Tick Contention** | Tie-breaker for simultaneous block bump, pickup, key door, or goal touch | `OBSERVED` / `SMMNE_DEFAULT` | Server resolves deterministically by `tie_breaker_mode` (`ROOM_JOIN_ORDER` or `RANDOM_PER_MATCH`), never falsely claiming exact Nintendo priority tables. |
| **Goal Adjudication** | `endPiece`-keyed win & late-touch rules + post-win window (~240–300 ticks / `4–5 s`) | `OBSERVED` / `SMMNE_DEFAULT` | SMB1/NSMBU flagpoles allow `LATE_TOUCH_LOSES` within post-win window; SMB3/SMW/Axe use configured `endPiece` rule; lock doors/pipes after first win (`OBSERVED` [J2][J7]). |
| **Switch Scope** | `switch_scope` (`ZONE_LOCAL` vs `GLOBAL_SHARED`) | `SMMNE_DEFAULT` | Configurable until dual-console `SMM2双机验收卡.md` Card A verifies cross-zone ON/OFF and P-Switch collision behavior. |
| **Vote-to-Restart Clock** | Versus vs Co-op clock reset behavior | `OBSERVED` (Versus) / `CONFIRMED` (Co-op) | Versus keeps remaining clock; Co-op (`M6`) resets full level timer. |

---

## 4. Post-MVP Style & Co-op Extension Interfaces (`M6`)

To prevent `M3` from hardcoding SMB1-only assumptions:
1. **Abstract Grab / Throw / Struggle Interface (`PlayerHolding`)**:
   - Exposes `can_grab_player(style)`, `begin_player_grab()`, `release_throw(dir)`, and `apply_struggle_input(dir_flip, jump_pressed)`.
   - `MultiplayerRulesConfig.allow_player_grab` returns `false` for SMB1 and `true` for SMB3 / SMW / NSMBU.
2. **Mount Ownership (`obj_yoshi2.gd`, `obj_kuriboshoe.gd`)**:
   - `mount_owner_slot` and `swallow_player()` hooks are reserved on `PlayerSessionState` so Yoshi swallowing / key-removal rules slot cleanly into `M6`.
3. **NSMBU Multi-Character Visuals**:
   - `port/scripts/player/scr_NSMBU_idle.gd` (`lines 8–82`) currently comments out non-Mario character sprites and renders Mario only.
   - `M6` will pair a lightweight palette-swap shader + `P1–P4` overhead indicator (or complete Luigi/Toad/Toadette NSMBU sprite sheets) driven by `PlayerSessionState.character` and `slot_index`.
4. **Online Co-op Mode (`M6`)**:
   - `MultiplayerRulesConfig.mode == COOP` switches clear conditions to shared team completion, enables Start / Activated Checkpoint / Teammate respawn choices, and enables full timer reset on unanimous Vote-to-Restart.
