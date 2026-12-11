# SMMNE Multiplayer Overview & Phased Roadmap (`M0`–`M6`)

> Status: Active Specification (Pre-Implementation)
> Engine: Godot 4.7.2 (`gl_compatibility` renderer, 60 Hz deterministic `RuntimeLoop`)
> Platforms: Windows Desktop + Android Mobile (First-Class Cross-Play)
> Related: [architecture-and-protocol.md](architecture-and-protocol.md) | [gameplay-and-state-model.md](gameplay-and-state-model.md) | [ui-and-testing.md](ui-and-testing.md) | [../architecture.md](../architecture.md) | [../testing-and-ci.md](../testing-and-ci.md)

This document is the entry point and execution handbook for adding **dual-role authoritative multiplayer** to Super Mario Maker: Neos Engine (SMMNE). Each milestone (`M0`–`M6`) is scoped as an independent, verifiable work package that can be handed to a fresh development session without breaking single-player gameplay or CI.

---

## 1. Vision, Guiding Principles & Explicit Non-Goals

### Guiding Principles
1. **Dual-Role Authoritative Host**: One shared authoritative simulation codebase supports both a standalone **Headless Godot Dedicated Server** (primary mode for public/internet matches) and a local **Listen Server** (host client for LAN or direct-IP play).
2. **No Unbacked Raw UDP P2P**: Unbacked peer-to-peer lockstep fails frequently behind mobile/CGNAT (`NAT4`) networks, suffers from carrier UDP P2P QoS throttling, and stalls every player when one peer lags. SMMNE uses server-authoritative 60 Hz simulation with 20–30 Hz Area-of-Interest (AOI) binary delta snapshots (Unreliable Sequenced) and Reliable Ordered critical events.
3. **Zero Third-Party Native Plugins**: Core networking uses Godot 4.7's built-in `ENetMultiplayerPeer` and `PacketPeerUDP` behind a clean `TransportAdapter` interface, keeping Windows and Android exports plugin-free while leaving a drop-in seam for future Relay / EOS / WebRTC / Directory adapters.
4. **Phased Client Responsiveness**: Start with a clean thin-client + `PresentationController` remote interpolation loop (`M2`) to lock down correctness, then layer local player movement prediction and lightweight reconciliation (`M4`) over the same protocol.
5. **Preserve Single-Player Determinism (`RC-01`–`RC-08`)**: All existing single-player tests (`python tools/run_tests.py --tier 1` and `--tier 2`) must remain 100% green at the end of every milestone.
6. **Zero Business Logic in `port/gm/`**: All multiplayer networking, room state, and sync rules live in a new `port/net/` module. `port/gm/` exposes only generic, gameplay-agnostic hooks (multi-slot input, multi-actor presentation interpolation, and pluggable activation regions).
7. **Evidence-Tagged SMM2 Parity**: Behavioral rules derived from [SMM2联机机制规格-v0.4.md](../../reference/SMM2%E8%81%94%E6%9C%BA%E6%9C%BA%E5%88%B6%E8%A7%84%E6%A0%BC-v0.4.md) and [SMM2双机验收卡.md](../../reference/SMM2%E5%8F%8C%E6%9C%BA%E9%AA%8C%E6%94%B6%E5%8D%A1.md) are externalized in `MultiplayerRulesConfig` with explicit evidence tags (`CONFIRMED`, `OBSERVED`, `SMMNE_DEFAULT`). Never hardcode unverified frame counts as Nintendo-confirmed behavior.

### Explicit Non-Goals
- **No Godot Physics Rewrite**: Do not migrate gameplay actors to `CharacterBody2D` or `move_and_slide()`. `CollisionWorld` and closed integer AABBs remain the single source of truth.
- **No Level Format Changes**: Do not alter `.smmne.json` (Level Schema v1) or `LegacySweImporter`. Rooms transfer normalized Schema v1 JSON chunks directly.
- **No Mandatory Official Online Backend**: No global Nintendo-style account system, matchmaking service, or cloud course database is required to host or join matches.
- **No Rollback Netcode**: Full-world 60 Hz state snapshots across 787 `GMObject` scripts are out of scope; authoritative state sync with local player prediction is the chosen architecture.

---

## 2. Document Map

| Document | Responsibility | When to Read |
|---|---|---|
| [overview-and-roadmap.md](overview-and-roadmap.md) (this file) | Vision, non-goals, and `M0`–`M6` session-ready milestone packages | Starting any new multiplayer session or planning PR order |
| [architecture-and-protocol.md](architecture-and-protocol.md) | `port/net/` topology, `TransportAdapter`, ENet 5-channel layout, binary AOI delta snapshots, level chunk transfer, CLI & Android permissions | Implementing `M1`, `M2`, `M4`, or transport/server infrastructure |
| [gameplay-and-state-model.md](gameplay-and-state-model.md) | Breaking single-Mario assumptions (`port/objects/`, `port/globals/`), 3-layer authoritative state, `MultiplayerRulesConfig`, and Alea v0.4 rule matrix | Implementing `M0`, `M3`, or `M6` gameplay rules |
| [ui-and-testing.md](ui-and-testing.md) | `NativeUIShell` / `HdUiRoot` lobby & HUD flows, SVG/localization rules, multi-peer headless testing, and Alea scenario traceability matrix | Implementing `M3` tests, `M5` UI, or CI gates |
| [SMM2联机机制规格-v0.4.md](../../reference/SMM2%E8%81%94%E6%9C%BA%E6%9C%BA%E5%88%B6%E8%A7%84%E6%A0%BC-v0.4.md) & [SMM2双机验收卡.md](../../reference/SMM2%E5%8F%8C%E6%9C%BA%E9%AA%8C%E6%94%B6%E5%8D%A1.md) | Upstream behavioral research, evidence grading, and test scenarios (Chinese reference) | Auditing edge cases or updating evidence tags after console tests |

---

## 3. Phased Implementation Roadmap (`M0`–`M6`)

### Milestone Summary

| Milestone | Name | Primary Outcome | Dependencies | Parallelizability | Target Verification |
|---|---|---|---|---|---|
| **M0** | Single-Player Decoupling & Multi-Player Engine Prerequisites | Multiple players run simultaneously in one offline room without `G.session` or single-camera conflicts | Current `main` | High (3 streams) | Tier 0 + Tier 1 + local dual-input test |
| **M1** | Transport Layer, Dual-Role Session & Level Transfer | `port/net/` foundation, Headless Dedicated Server, Listen Server, LAN discovery, chunked v1 level transfer, Android permissions | `M0` (or parallel after `M0` interface freeze) | Medium (2 streams) | Tier 0 + Tier 1 + loopback handshake/transfer |
| **M2** | Authoritative Snapshot Sync Loop (Remote Interpolation) | Base-class `net_id`, 20–30 Hz AOI delta snapshots, reliable event channel, thin client + `PresentationController` interpolation | `M0` + `M1` | Medium (2 streams) | Tier 0 + Tier 1 + 2–4 peer sync smoke |
| **M3** | SMB1 Online Versus Ruleset & Alea Baseline | 3-layer state, `MultiplayerRulesConfig`, ?-block 4-tuple, stomp/steal, zone occupancy, exit protection, vote restart, goal adjudication | `M2` | High (by rule group) | Tier 1 + Tier 2 + full Alea SMB1 scenarios |
| **M4** | Local Player Prediction, Reconciliation & Weak-Network Hardening | Input ring buffer, local movement prediction + smooth/snap reconciliation, jitter buffer, reconnect, anti-cheat rate checks | `M2` (+ `M3` recommended) | Low–Medium | Tier 1 + Tier 2 + latency/loss injection |
| **M5** | Native HD Multiplayer UI & Android Ergonomics | Lobby, LAN/direct connect, room setup, countdown cage, multiplayer HUD, non-freezing pause/vote, 5-locale keys, Android safe-area | `M1` + `M3` | Medium (UI vs HUD) | Tier 1 + Tier 3 + `check_hd_ui_imports.py` + APK |
| **M6** | Post-MVP Expansion (SMB3 / SMW / NSMBU & Online Co-op) | Grab/throw/escape, Yoshi ownership, NSMBU multi-character visuals, Co-op shared goals, teammate/checkpoint respawn, Co-op timer reset | `M3` + `M5` | High (Style vs Co-op) | Tier 2 + Co-op & multi-style suites |

---

### M0 — Single-Player Decoupling & Multi-Player Engine Prerequisites (Offline Only)

- **Goal**: Remove hardcoded single-Mario assumptions from `port/gm/`, `port/globals/`, `port/objects/`, and `port/scripts/` so multiple `PlayerBase` instances can coexist and accept independent inputs in one room while single-player behavior remains unchanged.
- **Prerequisites**: Current `main` green on `python tools/run_tests.py --tier 1`.
- **Touched Directories/Files**:
  - `port/gm/input_router.gd`, `port/gm/presentation_controller.gd`, `port/gm/runtime_loop.gd` (generic hooks only)
  - `port/globals/session_state.gd`, `port/globals/g.gd`
  - `port/objects/core/obj_levelmanager.gd`, `port/objects/core/obj_persistent.gd`, `port/objects/core/obj_holdparent.gd`
  - `port/objects/player/*` (`obj_mario.gd`, `obj_deadmario.gd`, `obj_mario_transform2.gd`, `obj_invincibility.gd`, `obj_yoshi2.gd`, `obj_kuriboshoe.gd`, `obj_player_warp.gd`, `obj_player_goal_parent.gd`, `components/*.gd`)
  - `port/objects/gimmicks/` (`obj_door.gd`, `obj_door_lock.gd`, `obj_tuberia.gd`)
  - `port/scripts/player/scr_mario*.gd`, `port/registry/powerups/powerup_registry.gd`
- **Concrete Tasks**:
  1. Add `PlayerInputFrame` and per-slot (`player_slot: int`) input routing to `InputRouter`, keeping slot `0` bridged to legacy `GM.keyboard_check*()` calls.
  2. Extract per-player runtime state (`powerup`, `yoshi`, `ycolor`, `carrieditem`, `warp_*`, `keys`, `star`, `character`, `pmeter`, `life_gen`) into a `PlayerState` object owned by each `PlayerBase`, with a single-player compatibility bridge on `G.session`.
  3. Resolve the 8 single-player blockers documented in [gameplay-and-state-model.md](gameplay-and-state-model.md#1-breaking-single-player-assumptions-codebase-refactoring-map): remove multi-Mario destruction, replace single-camera deactivation with a pluggable activation-region hook, isolate transform/warp input locks from global `instance_deactivate_all`, bind `owner_player_id` on invincibility/mounts/holdables, and replace `GM.instance_find(A.obj_mario, 0)` in core classes with `PlayerRegistry` helpers.
  4. Add an offline dual-input headless test verifying two `PlayerBase` instances move, jump, collect powerups, and die/respawn independently.
- **Session Handoff Scope**: *"Implement M0 from `docs/multiplayer/overview-and-roadmap.md` and Section 1 of `docs/multiplayer/gameplay-and-state-model.md`. No networking code yet."*
- **Automated Acceptance Gates**:
  - `python tools/run_tests.py --tier 0` and `--tier 1` pass with zero `SCRIPT ERROR` or ObjectDB leaks.
  - New offline multi-player-instance test passes in Tier 1.
- **Explicit Non-Goals**: No `port/net/` code, no ENet peers, no multiplayer UI.

---

### M1 — Transport Layer, Dual-Role Session Lifecycle & Level Transfer (`port/net/`)

- **Goal**: Build the network foundation in `port/net/` supporting both a standalone Headless Dedicated Server and an in-process Listen Server host, plus LAN discovery, room lifecycle, and verified schema-v1 level chunk transfer.
- **Prerequisites**: `M0` (or parallel development against the frozen `port/net/` interfaces).
- **Touched Directories/Files**:
  - New `port/net/` module (`transport/`, `session/`, `level_transfer/`, `server/`)
  - `port/project.godot` (optional autoload registration or bootstrap wiring)
  - `port/export_presets.cfg` (Android network permissions)
- **Concrete Tasks**:
  1. Implement `TransportAdapter` and `EnetTransport` (`ENetMultiplayerPeer` with the 5 channels defined in [architecture-and-protocol.md](architecture-and-protocol.md#3-transport-layer--enet-multi-channel-design)).
  2. Implement `LanDiscovery` (UDP broadcast beacon + listener) and direct IP/port join.
  3. Implement `NetSessionManager` state machine (`IDLE`, `HOSTING`, `CONNECTING`, `LOBBY`, `TRANSFERRING_LEVEL`, `COUNTDOWN`, `IN_MATCH`, `POST_MATCH`, `RECONNECTING`).
  4. Implement Headless Dedicated Server entry scene and CLI parser (`--dedicated-server`, `--port`, `--max-players`, `--level-dir`, `--rules-profile`).
  5. Implement `LevelTransferManager`: normalize `.smmne.json` / `.swe` to v1 JSON, deflate/zstd compress, chunk over Channel 1, enforce size limits and Schema v1 validation, and cache by SHA-256 under `user://net_cache/levels/`.
  6. Enable Android `INTERNET`, `ACCESS_NETWORK_STATE`, `ACCESS_WIFI_STATE`, and `CHANGE_WIFI_MULTICAST_STATE` in `port/export_presets.cfg`.
- **Session Handoff Scope**: *"Implement M1 from `docs/multiplayer/overview-and-roadmap.md` and Sections 1–3, 6, 8 of `docs/multiplayer/architecture-and-protocol.md`."*
- **Automated Acceptance Gates**:
  - Loopback headless test: Dedicated/Listen host + 2–4 clients connect, exchange lobby state, transfer a `.smmne.json` level, verify SHA-256 cache hit on second round, and disconnect cleanly with zero ObjectDB leaks.
  - Tier 0 boundary lint confirms zero `port/net/` imports inside `port/gm/`.
- **Explicit Non-Goals**: No in-level gameplay entity synchronization or HUD yet.

---

### M2 — Authoritative Snapshot Sync Loop (Thin Client + Remote Interpolation)

- **Goal**: Achieve playable 2–4 player synchronized movement and world interaction across a network using server-authoritative 60 Hz ticks, 20–30 Hz AOI binary delta snapshots, and client remote interpolation.
- **Prerequisites**: `M0` + `M1`.
- **Touched Directories/Files**:
  - `port/net/sync/` (`net_entity_registry.gd`, `snapshot_codec.gd`, `aoi_filter.gd`, `world_sync_authority.gd`, `world_sync_client.gd`)
  - Base classes in `port/objects/core/` (`PlayerBase`, `EnemyBase`, `BlockBase`, `HoldableBase`) and `port/objects/gimmicks/`
  - `port/gm/presentation_controller.gd` (generic multi-actor interpolation track API)
- **Concrete Tasks**:
  1. Assign authoritative `net_id` and sync traits via core entity base classes and `EntityRegistry` without touching all 787 legacy scripts individually.
  2. Build compact binary delta `SnapshotCodec` (`PackedByteArray` / `StreamPeerBuffer`) and per-client `AoiFilter` (culling entities outside each player's logical viewport + margin).
  3. Wire Channel 3 input uplink (`PlayerInputFrame` sequence + bitmask) from clients to server `InputRouter` slots, and Channel 4 snapshots from server to clients.
  4. Wire Channel 2 reliable authoritative event broadcasts (spawn, despawn, block hit, sound/FX cues).
  5. Drive client-side remote entities and local player display through `PresentationController` interpolation tracks.
- **Session Handoff Scope**: *"Implement M2 from `docs/multiplayer/overview-and-roadmap.md` and Sections 4–5, 7 of `docs/multiplayer/architecture-and-protocol.md`."*
- **Automated Acceptance Gates**:
  - Headless 2–4 peer loopback test runs an SMB1 test level for 600+ ticks: clients send inputs, server advances 60 Hz simulation, clients receive AOI snapshots within bandwidth budget and match server player/enemy coordinates within interpolation tolerance.
- **Explicit Non-Goals**: No local client movement prediction (`M4`) and no full SMM2 Versus ruleset edge cases (`M3`).

---

### M3 — SMB1 Online Versus Ruleset & Alea Baseline

- **Goal**: Implement the 3-layer authoritative state model, `MultiplayerRulesConfig`, and all SMB1 Online Versus mechanics, verified against Alea's specification and test scenarios.
- **Prerequisites**: `M2`.
- **Touched Directories/Files**:
  - `port/net/rules/` (`multiplayer_rules_config.gd`, `match_room_state.gd`, `zone_occupancy_state.gd`, `ownership_registry.gd`, `question_block_ledger.gd`)
  - `port/objects/blocks/`, `port/objects/items/`, `port/objects/gimmicks/`, `port/objects/player/` (SMB1 interactions)
  - `port/tests/multiplayer/` (Alea scenario suite)
- **Concrete Tasks**:
  1. Implement `MultiplayerRulesConfig` with `CONFIRMED` / `OBSERVED` / `SMMNE_DEFAULT` metadata and configurable presets.
  2. Implement Layer 1 (`MatchRoomState`, `ZoneOccupancyState`): multi-player union activation, persistent `broken_tiles` vs zone-empty entity respawn, configurable switch scope (`ZONE_LOCAL` vs `GLOBAL_SHARED`), and Versus Vote-to-Restart (restarts layout **without** refilling remaining clock; excludes forfeited players; individual restart withdraws prior vote).
  3. Implement Layer 2 (`PlayerSessionState`) & Layer 3 (`OwnershipRegistry`): ?-block 4-tuple eligibility & steal/death recovery, item source lifecycle, SMB1 stomp/bounce & key/black-flag steal, pooled pink coins with last-collector key, unlocked doors allowing subsequent players, door/pipe exit protection mask (separate from damage blink & star), quit-triggered lives threshold, and `endPiece`-keyed goal adjudication + post-win window.
  4. Implement all Alea SMB1 headless test scenarios (`B-01`–`B-05`, `T-01`–`T-03`, `P-01`–`P-02`, `K-02`–`K-03`, `W-01`, `F-02`–`F-03`, plus v0.4 rules).
- **Session Handoff Scope**: *"Implement M3 from `docs/multiplayer/overview-and-roadmap.md`, Sections 2–3 of `docs/multiplayer/gameplay-and-state-model.md`, and Section 3 of `docs/multiplayer/ui-and-testing.md`."*
- **Automated Acceptance Gates**:
  - Full Alea SMB1 multiplayer test suite green in Tier 1/Tier 2; `python tools/run_tests.py --tier 2` green with zero regressions.
- **Explicit Non-Goals**: No SMB3/SMW/NSMBU grab/Yoshi (`M6`), no Online Co-op (`M6`), no HD lobby UI (`M5`).

---

### M4 — Local Player Prediction, Reconciliation & Weak-Network Hardening

- **Goal**: Give local players zero-latency input responsiveness over internet connections while keeping authoritative server state intact under latency, jitter, and packet loss.
- **Prerequisites**: `M2` (`M3` recommended so all SMB1 interactions are settled).
- **Touched Directories/Files**:
  - `port/net/sync/local_player_predictor.gd`, `port/net/sync/jitter_buffer.gd`
  - `port/net/session/` (reconnect grace window, player slot takeover/forfeit)
  - `port/tests/multiplayer/` (fault-injection tests)
- **Concrete Tasks**:
  1. Add client input sequence ring buffer and `ack_input_seq` echo in server snapshots.
  2. Implement local player movement prediction on client ticks and reconciliation (deadzone ignore, smooth visual error blend, hard snap on large desync or warp/death).
  3. Add adaptive jitter buffer for remote snapshot interpolation.
  4. Implement disconnect grace period, mid-match reconnect hydration, and server input rate-limiting / sanity bounds.
- **Session Handoff Scope**: *"Implement M4 from `docs/multiplayer/overview-and-roadmap.md` and Section 7 of `docs/multiplayer/architecture-and-protocol.md`."*
- **Automated Acceptance Gates**:
  - Headless fault-injection tests (simulated 120 ms RTT, 25 ms jitter, 5% packet loss) pass convergence and reconnect assertions without crashes or permanent desync.
- **Explicit Non-Goals**: No UI styling (`M5`).

---

### M5 — Native HD Multiplayer UI & Android Ergonomics

- **Goal**: Build responsive, controller/mouse/touch-ready multiplayer lobby, room setup, countdown, HUD, and post-match UI inside `NativeUIShell` / `HdUiRoot` for Windows and Android.
- **Prerequisites**: `M1` + `M3` (can run in parallel with `M4`).
- **Touched Directories/Files**:
  - `port/ui/hd/multiplayer/` (Lobby, Room Setup, Countdown, Multiplayer HUD, Vote Modal, Results)
  - `port/ui/assets/multiplayer/` (imported SVGs from `reference/SMM2-UI-SVG-34枚` & `reference/SMM2-无字控件-79枚`)
  - `port/ui/native_ui_shell.gd`, `port/localization/*.json` (all 5 catalogs)
- **Concrete Tasks**:
  1. Implement multiplayer entry, LAN room browser, direct IP/port modal, and Listen/Dedicated room setup screen (level picker, character slot, rules preset, transfer progress bar, ready state).
  2. Implement pre-match countdown cage, in-match Multiplayer HUD (top bar, off-screen player direction markers, ping/loss indicator), and non-freezing Pause menu ("Restart Self" + "Vote Restart All").
  3. Import required SVGs complying with `tools/check_hd_ui_imports.py` and add all UI keys to all 5 `port/localization/*.json` catalogs.
  4. Verify Android safe-area layout, `TouchPlayControls` coexistence, and Android `.pck`/`.apk` export.
- **Session Handoff Scope**: *"Implement M5 from `docs/multiplayer/overview-and-roadmap.md` and Section 1 of `docs/multiplayer/ui-and-testing.md`."*
- **Automated Acceptance Gates**:
  - `python tools/check_hd_ui_imports.py`, Tier 1 `test_native_ui` + multiplayer UI tests, Tier 3 layout checks, and Android `export-pack` verification pass.
- **Explicit Non-Goals**: No SMB3/SMW/NSMBU or Co-op mechanics (`M6`).

---

### M6 — Post-MVP Expansion (SMB3 / SMW / NSMBU & Online Co-op)

- **Goal**: Expand the validated SMB1 Versus foundation to all remaining game styles and Online Co-op.
- **Prerequisites**: `M3` + `M5`.
- **Touched Directories/Files**:
  - `port/objects/player/`, `port/scripts/player/scr_NSMBU_*.gd`, `port/net/rules/`
  - `port/tests/multiplayer/` (multi-style & Co-op suites)
- **Concrete Tasks**:
  1. Implement style-gated player grab, carry, throw, and left/right + jump struggle escape (SMB3 / SMW / NSMBU; explicitly disabled in SMB1).
  2. Implement Yoshi swallow, carry/spit, and mount ownership/knock-off rules.
  3. Implement NSMBU multi-character visual differentiation (palette tint shader + P1–P4 badges, or full Toad/Luigi sprite mappings in `scr_NSMBU_*.gd`).
  4. Implement Online Co-op ruleset: shared clear-condition progress (with per-player powerup/mount preservation), start/checkpoint/teammate respawn selector, and Co-op Vote-to-Restart (resets level timer per Nintendo 1.1.0).
- **Session Handoff Scope**: *"Implement M6 from `docs/multiplayer/overview-and-roadmap.md` and Section 4 of `docs/multiplayer/gameplay-and-state-model.md`."*
- **Automated Acceptance Gates**:
  - Tier 2 full headless matrix including multi-style grab/Yoshi and Online Co-op test suites green.

---

## 4. Cross-Milestone Invariants & Single-Player Zero-Regression Contract

Every PR across `M0`–`M6` must preserve:
1. **Single-Player Parity**: When no network session is active, `RuntimeLoop`, `InputRouter` (slot 0), `G.session` compat bridge, and `PresentationController` execute with identical `RC-01`–`RC-08` determinism.
2. **Tiered CI Gate**: Every PR passes `python tools/run_tests.py --tier 1` (and `--tier 2` at milestone close) with zero `SCRIPT ERROR`, `Parse Error`, or ObjectDB leak warnings.
3. **Clean Boundary**: `port/gm/` remains strictly free of `port/net/`, `A.obj_*`, `A.rm_*`, and `G.*` references.
