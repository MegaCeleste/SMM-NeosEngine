# SMMNE Multiplayer Architecture & Binary Protocol

> Status: Active Specification (Pre-Implementation)
> Scope: Networking Topology, Module Boundaries, ENet Transport, AOI Delta Snapshots, Level Distribution, Prediction, Dedicated Server CLI & Android Permissions
> Related: [overview-and-roadmap.md](overview-and-roadmap.md) | [gameplay-and-state-model.md](gameplay-and-state-model.md) | [ui-and-testing.md](ui-and-testing.md) | [../architecture.md](../architecture.md) | [../coding-standards.md](../coding-standards.md)

---

## 1. Dual-Role Authoritative Runtime Topology

SMMNE runs **one shared authoritative simulation** across two host deployment modes:

```mermaid
flowchart TD
    subgraph UI["Native Control / HD UI (port/ui & port/ui/hd)"]
        Lobby["Lobby & Room Browser (LAN / Direct IP / Server)"]
        RoomUI["Room Setup, Level Picker, Ready & Vote UI"]
        HUD["Multiplayer HUD (Slots, Keys, Conditions, Timer, Ping)"]
    end

    subgraph Net["Multiplayer Subsystem (port/net)"]
        Session["NetSessionManager (Dedicated / Host / Client)"]
        Transport["TransportAdapter Interface"]
        ENet["EnetTransport (ENetMultiplayerPeer: 5 Channels)"]
        Future["Future Relay / EOS / Directory Adapter"]
        LevelDist["LevelTransferManager (Chunked v1 JSON + SHA-256)"]
        Sync["WorldSyncAuthority & WorldSyncClient (AOI Delta + Event RPC)"]
        Predict["LocalPlayerPredictor (M4: Input Buffer + Reconciliation)"]
        Rules["MultiplayerRulesConfig (CONFIRMED / OBSERVED / DEFAULT)"]
    end

    subgraph Core["Existing Runtime & Gameplay (port/gm & port/objects)"]
        Input["InputRouter (Multi-Slot Player Inputs)"]
        Loop["RuntimeLoop (60Hz Tick + Union Activation Hook)"]
        State["3-Layer State (Room/Zone + Per-Player + Ownership)"]
        Pres["PresentationController (Local Camera + Remote Interpolation)"]
    end

    UI --> Session
    Session --> Transport
    Transport --> ENet
    Transport -.-> Future
    Session --> LevelDist
    Session --> Sync
    Sync --> Rules
    Sync --> Predict
    Sync --> Input
    Sync --> Loop
    Sync --> State
    Predict --> Pres
    Sync --> Pres
```

### Runtime Role Comparison

| Role | Entry Mode | Authoritative 60 Hz `RuntimeLoop` | Rendering / Audio / `PresentationController` | Primary Use Case |
|---|---|---|---|---|
| **Dedicated Server** | Headless Godot (`--headless --dedicated-server`) | **Yes** (Full simulation, collision, rules, AOI broadcast) | **Disabled** (Headless; no viewport interpolation or client SFX) | Public / internet matches, community-hosted servers, mobile cross-play without CGNAT host issues |
| **Listen Server (Host)** | Normal game client hosting a room | **Yes** (Runs 60 Hz authority + reads local slot `0` input directly) | **Enabled** (Renders local host player camera + remote interpolation) | LAN play, direct IP/port sessions with friends |
| **Pure Client** | Normal game client joining a room | **No** (M2: remote snapshot interpolation only; M4: local player prediction + reconciliation) | **Enabled** (Renders local viewport + interpolated remote actors) | Joining any Dedicated or Listen Server |

---

## 2. Directory Layout & Hard Dependency Boundaries

### `port/net/` Layout

```text
port/
  net/
    transport/
      transport_adapter.gd        # Abstract peer transport contract + stats
      enet_transport.gd           # ENetMultiplayerPeer (5 channels) + PacketPeerUDP LAN discovery
      lan_discovery.gd            # UDP broadcast beacon & room list listener
    session/
      net_session_manager.gd      # Room lifecycle state machine (Host / Dedicated / Client)
      peer_slot.gd                # Connected peer metadata, slot index, RTT, reconnect token
    level_transfer/
      level_transfer_manager.gd   # v1 JSON normalization, compression, chunking, SHA-256 cache
    sync/
      net_entity_registry.gd      # Authoritative net_id assignment & base-class sync traits
      snapshot_codec.gd           # Bitmask binary delta encoder/decoder (StreamPeerBuffer)
      aoi_filter.gd               # Per-client viewport-based Area-of-Interest culling
      world_sync_authority.gd     # Server tick hook: collects deltas, dispatches AOI snapshots & events
      world_sync_client.gd        # Client tick hook: uploads inputs, applies snapshots/events
      local_player_predictor.gd   # M4: input ring buffer & reconciliation
      jitter_buffer.gd            # M4: adaptive remote snapshot buffer
    rules/
      multiplayer_rules_config.gd # Evidence-tagged tunable rules & mode presets
      match_room_state.gd         # Layer 1: room phase, clock, vote-to-restart
      zone_occupancy_state.gd     # Layer 1: main/sub-zone occupancy, broken tiles, switch scope
      ownership_registry.gd       # Layer 3: keys, unlocked doors, pink coins, black-flag ownership
      question_block_ledger.gd    # 4-tuple ?-block eligibility & item source tracking
    server/
      dedicated_server.tscn       # Headless dedicated server entry scene
      dedicated_server.gd         # CLI argument parser, room bootstrap, graceful shutdown
```

### Dependency & Lint Rules
Aligned with [coding-standards.md](../coding-standards.md) and `tools/gdscript_lint_baseline.json`:
1. **`port/gm/` remains 100% network- and gameplay-agnostic**: `port/gm/` MUST NEVER import `port/net/`, `A.obj_*`, `A.rm_*`, or `G.*`. Only generic engine hooks are permitted in `port/gm/`:
   - `InputRouter`: multi-slot `PlayerInputFrame` buffers (`slot 0..3`).
   - `PresentationController`: generic multi-actor interpolation track registration (`track_id` -> position/frame) without referencing player or enemy classes.
   - `RuntimeLoop`: an optional activation-region provider callback so `obj_levelmanager` / `port/net/` can supply a union of player viewports instead of hardcoding `view_camera[0]`.
2. **No new Godot `_process` / `_physics_process` on `port/objects/`**: All multiplayer tick hooks run deterministically via `RuntimeLoop` / `GameplayBootstrap` or explicit `port/net/` manager nodes.
3. **Explicit static typing**: All new GDScript files in `port/net/` must use explicit static typing, `class_name` declarations, and clean `dispose()` teardown to prevent ObjectDB leaks.

---

## 3. Transport Layer & ENet Multi-Channel Design

### `TransportAdapter` Contract
All session and sync code talks exclusively to `TransportAdapter` (never directly to `ENetMultiplayerPeer`), allowing a future Relay / EOS / WebRTC / Directory adapter to drop in without touching gameplay sync:
- **Lifecycle**: `host(port: int, max_clients: int) -> Error`, `connect_to(address: String, port: int) -> Error`, `disconnect_all() -> void`, `poll() -> void`.
- **Messaging**: `send_packet(peer_id: int, channel: int, payload: PackedByteArray, mode: TransferMode) -> Error`, `broadcast(channel: int, payload: PackedByteArray, mode: TransferMode, exclude_peer: int = -1) -> void`.
- **Signals**: `peer_connected(peer_id: int)`, `peer_disconnected(peer_id: int, reason: int)`, `packet_received(peer_id: int, channel: int, payload: PackedByteArray)`.
- **Diagnostics**: `get_peer_rtt_ms(peer_id: int) -> float`, `get_peer_packet_loss(peer_id: int) -> float`.

### ENet 5-Channel Allocation (`EnetTransport`)

| Channel | Traffic Type | ENet Transfer Mode | Frequency | Purpose |
|---|---|---|---|---|
| **0** | Session & Lobby Control | `RELIABLE_ORDERED` | Low / Event | Handshake, protocol version check, slot assignment, character pick, ready state, countdown start, ping/pong, disconnect reason |
| **1** | Level Chunk Transfer | `RELIABLE_ORDERED` | Pre-Match | Level SHA-256 manifest, cache query, compressed v1 JSON chunks, transfer ACK |
| **2** | Authoritative Gameplay Events | `RELIABLE_ORDERED` | Event-Driven | ?-block bump/claim, item pickup, stomp/steal, key/door unlock, ON/OFF & P-Switch toggle, warp transition, death/respawn, vote-to-restart, goal win |
| **3** | Client Input Uplink | `UNRELIABLE_SEQUENCED` | Up to 60 Hz (on change / heartbeat) | Compact `InputPacket` (`seq`, `client_tick`, `buttons_bitmask`, `ack_snapshot_tick`) |
| **4** | World AOI Snapshots | `UNRELIABLE_SEQUENCED` | 20–30 Hz (configurable) | Server tick, `ack_input_seq`, Spawn / Delta Update / Despawn entity records within client AOI |

> **Critical Rule**: High-frequency movement/position data (Channels 3 & 4) MUST use `UNRELIABLE_SEQUENCED` so stale dropped packets are discarded instead of causing TCP-style head-of-line stalling.

### LAN Discovery & Connection Parameters
- **LAN Broadcast (`LanDiscovery`)**: Listen Server / Dedicated Server optionally broadcasts a small UDP beacon every `1.0 s` on a dedicated discovery port (e.g., `game_port + 1`, default `7778`) containing `protocol_version`, `room_name`, `player_count`, `max_players`, `game_mode`, `level_title`, and `game_port`.
- **Timeouts & Reconnect Grace**: Heartbeat interval `1.0 s`; soft connection warning at `3.0 s`; peer drop at `10.0 s`; optional mid-match reconnect grace token (`30.0 s` configurable) allowing a dropped client to re-attach to their slot.
- **Bandwidth Budget Targets (4-player match)**:
  - Client Uplink: `< 3 KB/s`
  - Client Downlink: `< 15 KB/s` average in dense levels

---

## 4. Binary Delta Snapshot Protocol & AOI

### Static vs Dynamic Split
1. **Static Terrain Excluded**: Ground tiles (`obj_ground2`), static decorations, and initial level layout are loaded once by every client from the transferred Schema v1 JSON. They are **never** resent in per-tick snapshots.
2. **Authoritative `net_id` Registry (`NetEntityRegistry`)**:
   - Every synchronized dynamic entity receives a monotonically assigned `net_id: int` (`uint32` or `varint`) on the server.
   - Sync support is wired at core base classes (`PlayerBase`, `EnemyBase`, `BlockBase`, `HoldableBase`, plus registered gimmicks/projectiles) rather than modifying 787 legacy scripts individually.

### Snapshot Packet Layout (`Channel 4`)
Encoded via `StreamPeerBuffer` / `PackedByteArray` (no JSON per tick):

```text
[Header]
  u32 server_tick
  u32 base_snapshot_tick     # 0 for full baseline, else last ACKed snapshot tick
  u32 ack_input_seq          # Latest client input seq processed for this recipient
  u16 player_clock_tenths    # Authoritative remaining match time (0.1s resolution)
  u8  room_flags             # Match phase, ON/OFF state, P-Switch active bit

[Spawn List] (u16 count)
  u32 net_id
  u16 entity_type_id         # Canonical EntityRegistry / GMClass numeric ID
  s16 x_px, s16 y_px         # Integer pixel position (or 0.25px fixed-point s32)
  u16 initial_flags          # Facing, initial state/variant

[Delta Update List] (u16 count)
  u32 net_id
  u16 dirty_mask             # Bit 0: pos_x, Bit 1: pos_y, Bit 2: vel, Bit 3: sprite/frame,
                             # Bit 4: facing/scale, Bit 5: state_flags, Bit 6: player_extra
  ... (only fields whose bits are set in dirty_mask)

[Despawn List] (u16 count)
  u32 net_id
  u8  reason                 # 0 = left AOI, 1 = destroyed/consumed
```

### Per-Client Area-of-Interest (AOI) Culling
- The server tracks each player's logical viewport center `(cam_x, cam_y)` (using `384x216` logical baseline + safety margin, e.g. `±192 px` horizontal / `±128 px` vertical).
- `AoiFilter` tracks `visible_net_ids[peer_id]` per client:
  - Entities entering a client's AOI emit a **Spawn** record.
  - Entities staying inside emit **Delta Update** records only for fields changed since `base_snapshot_tick` (or quantized movement threshold).
  - Entities leaving AOI or destroyed on the server emit a **Despawn** record with `reason`.
  - Global HUD/ownership entities (e.g., player slots, key owners, black-flag owner) bypass spatial culling.

---

## 5. Authoritative Event Adjudication (`Channel 2`)

Contested same-tick interactions are resolved **exclusively on the server** and broadcast reliably on Channel 2:
- `EVT_BLOCK_BUMP` (`block_net_id`, `player_slot`, `spawned_pickup_net_id`, `eligibility_mask`)
- `EVT_PICKUP_CLAIM` (`pickup_net_id`, `collector_slot`, `new_powerup`)
- `EVT_PLAYER_STOMP_STEAL` (`attacker_slot`, `victim_slot`, `transferred_keys`, `transferred_black_flag`)
- `EVT_KEY_DOOR_UNLOCK` (`door_net_id`, `unlocker_slot`)
- `EVT_SWITCH_TOGGLE` (`switch_type`, `zone_id`, `new_state`, `timer_ticks`, `instigator_slot`)
- `EVT_WARP_TRANSITION` (`player_slot`, `warp_type`, `target_zone_id`, `exit_x`, `exit_y`, `exit_prot_ticks`)
- `EVT_PLAYER_DEATH_RESPAWN` (`player_slot`, `cause`, `respawn_x`, `respawn_y`, `lives_remaining`)
- `EVT_VOTE_RESTART` (`action`, `voter_slot`, `votes_bitmask`, `executed`)
- `EVT_MATCH_FINISH` (`winner_slot`, `end_piece`, `finish_tick`, `rankings`)

Clients may play immediate non-authoritative local audio/particle cues on predicted hits, but **ownership, damage, powerups, and victory are only committed upon receiving the authoritative event**.

---

## 6. Level Distribution & Security Contract

Levels are distributed purely as **Schema v1 JSON data**—no GDScript or `.pck` code is ever transferred or executed:
1. **Normalization**: Host/Server loads `.smmne.json` directly or converts legacy `.swe` in memory via `LegacySweImporter` into canonical Schema v1 JSON (`LevelCodecV1`), then computes `sha256` over the canonical UTF-8 bytes.
2. **Manifest & Cache Check**: Server sends `LEVEL_MANIFEST(sha256, uncompressed_bytes, compressed_bytes, chunk_count, title, style)` on Channel 1. If the client already has `user://net_cache/levels/<sha256>.smmne.json`, it replies `LEVEL_CACHED_OK` and skips download.
3. **Chunked Transfer**: Otherwise, the client requests chunks; the server streams compressed (`FileAccess.COMPRESSION_ZSTD` or `DEFLATE`) chunks (e.g. `16 KiB` each).
4. **Validation Guards**:
   - Reject manifests exceeding `MAX_COMPRESSED_BYTES` (default `2 MiB`) or `MAX_UNCOMPRESSED_BYTES` (default `8 MiB`).
   - Verify reassembled bytes match `sha256` before parsing JSON.
   - Validate via `LevelMigrations` / `LevelCodecV1` (`schema_version == 1`, valid settings/tiles/entities) before entering `COUNTDOWN`.

---

## 7. Client Interpolation (`M2`) & Local Prediction / Reconciliation (`M4`)

To avoid throwaway work between `M2` and `M4`, `WorldSyncClient` separates **Remote Actor Interpolation** from **Local Player Control**:

### Phase `M2` (Thin Client + Remote Interpolation)
- Client samples local keyboard/touch/gamepad into `PlayerInputFrame` and sends it on Channel 3 with monotonically increasing `seq`.
- Client does **not** run local physics simulation on `RuntimeLoop`; instead, `WorldSyncClient` receives Channel 4 snapshots, buffers `1–2` snapshot intervals, and updates `PresentationController` interpolation tracks for **all actors (including the local player)**.

### Phase `M4` (Local Player Prediction + Reconciliation)
- `LocalPlayerPredictor` keeps a ring buffer of the last `128` unacknowledged `(seq, PlayerInputFrame, predicted_pos, predicted_vel, predicted_flags)` entries.
- Local player `PlayerBase` runs deterministic `PlayerMovement` / collision locally against static terrain & known blocks for instant 0-latency feel.
- When a snapshot arrives with `ack_input_seq`:
  1. Discard buffered inputs `<= ack_input_seq`.
  2. Compare authoritative `(x, y, vx, vy)` at `ack_input_seq` against the client's recorded prediction at `ack_input_seq`:
     - **Error `<= 1.5 px` (deadzone)**: Accept without correction.
     - **Error `1.5 px .. 24.0 px`**: Re-simulate remaining unacknowledged inputs from authoritative state, and smoothly decay the visual offset via `PresentationController` over `4–6` render frames.
     - **Error `> 24.0 px` or warp/death/damage mismatch**: Hard-snap player state and re-simulate unacknowledged inputs.
- Remote players and server-driven enemies continue using `JitterBuffer` + `PresentationController` interpolation.

---

## 8. Dedicated Server CLI & Android Platform Requirements

### Dedicated Server CLI (`port/net/server/dedicated_server.gd`)
Launchable via:
```sh
godot --headless --path port res://net/server/dedicated_server.tscn -- --dedicated-server --port 7777 --max-players 4 --level-dir user://levels
```

| Flag | Default | Purpose |
|---|---|---|
| `--dedicated-server` | `false` | Enables headless server mode (disables UI/audio/render initialization) |
| `--port <int>` | `7777` | UDP ENet listening port (`port + 1` used if LAN beacon enabled) |
| `--max-players <int>` | `4` | Max players per room (`2..4`) |
| `--level-dir <path>` | `user://levels` | Directory of `.smmne.json` / `.swe` levels selectable by room host/vote |
| `--snapshot-rate <int>` | `20` | Authoritative snapshot broadcast rate (`20` or `30` Hz) |
| `--rules-profile <name>` | `smb1_versus` | Preset name loaded into `MultiplayerRulesConfig` |

### Android Export Permissions (`port/export_presets.cfg`)
Before testing or shipping `M1`+ on Android, `port/export_presets.cfg` MUST enable:
- `permissions/internet=true` (required for ENet UDP sockets)
- `permissions/access_network_state=true` (required for connectivity checks)
- `permissions/access_wifi_state=true` (required for LAN interface detection)
- `permissions/change_wifi_multicast_state=true` (required for LAN UDP broadcast discovery on Android devices)
- Retain `tests/*` exclusion in export filters and verify via `godot --headless --path port --export-pack Android`.
