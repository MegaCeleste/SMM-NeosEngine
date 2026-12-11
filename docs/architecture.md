# SMMNE Target Architecture

> Status: Active (Long-Term Independent Evolution)
> Engine: Godot 4.7.2 (`gl_compatibility` renderer, `physics_jitter_fix = 0.0`, nearest-neighbor default texture filter)
> Platforms: Windows Desktop (cross-platform desktop ready) + Android Mobile (first-class)
> Scope: Offline gameplay + level editor + dual-role authoritative multiplayer (Listen Server + self-hosted Headless Dedicated Server; no mandatory official online backend or runtime external mod loader)

This document defines the target runtime architecture, module boundaries, data-driven content model, level serialization schema, and deterministic runtime contract for SMMNE after the completion of the initial GameMaker Studio (GMS 2023.11) to Godot 4.7.2 port. Historical porting decisions and batch logs are archived in [port-plan.md](port-plan.md).

---

## 1. Guiding Principles & Non-Goals

### Guiding Principles
1. **Preserve Deterministic Gameplay Feel**: Keep the fixed 60 Hz tick pipeline and custom integer-rounded pixel-collision engine (`CollisionWorld`) to guarantee frame-accurate platforming physics and collision parity.
2. **Strangler Fig Evolution**: Every architectural refactoring must keep the main branch compilable, playable, and green in CI at the end of each phase (see [evolution-roadmap.md](evolution-roadmap.md)).
3. **Composition Over Deep Inheritance**: Replace the monolithic 7-level `GM` inheritance chain with a thin compatibility facade backed by focused, decoupled subsystems.
4. **Zero Business Coupling in the Runtime Core**: `port/gm/` must never reference gameplay object IDs (`A.obj_*`), global gameplay flags (`G.*`), or room-specific logic (`rm_editor`).
5. **Dual-Platform Ergonomics**: Treat desktop keyboard/mouse and Android touch/safe-area layouts as equal first-class concerns across rendering, input, and UI.
6. **Data-Driven Extensibility**: Adding new enemies, blocks, items, hazards, or decorations must require registering declarative definitions rather than editing thousand-line switch statements across multiple files.

### Explicit Non-Goals
- **No Godot Physics Rewrite**: We will *not* migrate gameplay actors to `CharacterBody2D`, `Area2D`, or `move_and_slide()`. Existing pixel-offset queries (`collision_rectangle`, `place_meeting`) and closed-interval integer bounding boxes (`bbox_left`..`bbox_bottom`) remain the source of truth.
- **No Big-Bang Rewrite**: Legacy 1:1 ported objects (`787` files in `port/objects/`) remain operational while high-churn areas are incrementally migrated.
- **No Mandatory Official Online Backend**: Official-style online level sharing (`rm_course_world`), account login, and Discord integrations remain stubbed/offline; self-hosted/LAN dual-role authoritative multiplayer is specified separately in [docs/multiplayer/overview-and-roadmap.md](multiplayer/overview-and-roadmap.md).
- **No External Runtime Mod Loader**: Extensibility targets in-repo contributors and cleanly structured content packages, not dynamic untrusted script/PCK mod loading at runtime.

---

## 2. Pre-P1 Architecture Baseline

Measurements taken at the end of the porting phase (Batches 0–11b) highlight the structural bottlenecks blocking long-term maintenance and multi-contributor velocity:

1. **Monolithic 7-Level `GM` Inheritance Chain (~5,500 hand-written lines)**:
   `gm.gd` (1,755 lines) ← `gm_particles.gd` (427) ← `gm_input.gd` (364) ← `gm_audio.gd` (158) ← `gm_system.gd` (895) ← `gm_layer.gd` (486) ← `gm_draw.gd` (786) ← `gm_base.gd` (474).
   - Lower layers declare upper-layer fields and stub hooks (`gm_draw.gd` declares `_draw_sprite_shadows`, `_ordered_world`, `_prototype_capture_anchor`, `_sprite_shadow_target()`, `_app_surface_draw_on()`).
   - Top layers directly mutate ancestor private state (`gm.gd` modifies `_ci`, `_ci_root`, and clears `gm_audio.gd`'s `_players`/`_streams` in `_exit_tree()`).
   - `gm_system.gd` acts as a catch-all drawer mixing wall-clock date getters, window sizing, offscreen `MaskSurface` viewports, shader segment pools (`_seg_pool`), sprite shadow pass tracking (`_sprite_shadow_pass`), virtual key stubs, binary `buffer_*` helpers, file I/O, and `.swe` HMAC/key-translation tables.
2. **Gameplay Hardcoding Inside `port/gm/`**:
   - `gm.gd` maintains a 59-object hardcoded whitelist `_RIGID_DRAW_OWNERS`, checks `A.obj_levelmanager`, `A.obj_mario`, `A.obj_marioU`, `A.obj_angrysun`, `A.obj_chain_chomp_free`, `A.rm_editor`, reads gameplay properties (`manager.get("editor")`, `G.apariencia == 0.0 and float(inst.get("state")) == 3.0`), and directly calls `preload("res://rooms/rm_editor.gd").install()`.
   - Experimental naming (`prototype_actor`, `_prototype_item`, `_prototype_default_items`) remains embedded in production paths.
3. **Weak Cross-Object Typing & Flat Directory Layout**:
   - All `787` object scripts (`98,845` lines) sit flat in `port/objects/` without `class_name`; all `241` helper scripts (`18,554` lines) sit flat in `port/scripts/`, eagerly preloaded by `scr.gd` (`1,000` lines).
   - Cross-object access relies on `442` `.get("...")` calls, `329` `.set("...")` calls, `545` untyped `var x = null` declarations across `207` object files, and `gm_shell.gd` silently swallowing writes while returning `0.0` for undefined reads.
   - `port/globals/g.gd` holds `270+` untyped/flat global variables on autoload `G`.
4. **Triple-Duplicated Content Wiring & Asymmetric `.swe` Persistence**:
   - Adding a placeable object currently spans `obj_*_res` (derived from `obj_parent_resource.gd`), `scr_edit_to_play.gd` (1,280 lines), `obj_load_level.gd` (905 lines), and `obj_button_save_changes.gd` (351 lines), using eight hardcoded Spanish sections (`AJUSTES`, `SUELO`, `DECORACION`, `NIVEL`, `TUBERIAS`, `CANNON`, `PLATAFORMAS`, `PUERTAS`) with known save/load asymmetries (e.g., conveyors and slopes).

---

## 3. Target Runtime Architecture (`port/gm/` Composition)

### Target Module Topology

```mermaid
flowchart TD
    subgraph Entry["Entry & Public Facade"]
        GM["GM Autoload (Thin Compatibility Facade)"]
        UI["Native Godot Control UI / Editor Panels"]
        Reg["EntityRegistry & EntityDef (Data-Driven Registry)"]
    end

    subgraph Runtime["Composable Runtime Subsystems (port/gm/)"]
        Loop["RuntimeLoop (60Hz 11-Phase Tick / Pools / Paths)"]
        Col["CollisionWorld (Pixel AABB + 16px Grid)"]
        Render["WorldRenderer + LayerManager + SurfaceMaskPass + SpriteShadowPass + ParticleSystem"]
        Pres["PresentationController (Display Interpolation / Camera Smoothing / Viewport Layout)"]
        Audio["AudioManager"]
        Input["InputRouter (Desktop Keyboard/Mouse + First-Class Android Touch)"]
    end

    subgraph LevelIO["Level Codec Layer (Outside port/gm/)"]
        V1["LevelCodecV1 (Versioned Plain JSON Schema v1)"]
        Swe["LegacySweImporter (Read-Only Legacy & 3.5.1 .swe)"]
    end

    subgraph Game["Domain-Organized Gameplay & Typed State"]
        Objs["port/objects/{core,player,enemies,bosses,blocks,items,hazards,editor,ui,effects}/"]
        State["Typed State Containers (GameConfig / LevelState / SessionState / EditorState)"]
    end

    GM --> Loop
    GM --> Col
    GM --> Render
    GM --> Pres
    GM --> Audio
    GM --> Input
    Reg --> Objs
    Reg --> V1
    Swe --> V1
    UI --> Reg
    UI --> State
    Objs --> GM
    Objs --> State
```

### Subsystem Responsibilities & Ownership Rules

`GM` (`port/gm/gm.gd`) is a `Node` autoload that constructs and delegates to the runtime subsystems. Its compatibility methods retain the GML API used by the ported scripts.

| Subsystem | Responsibility | Implementation |
|---|---|---|
| `RuntimeLoop` | Instance registry, 11-phase 60 Hz tick, room and instance lifecycle, activation, and path effects during built-in motion. | `runtime_loop.gd`, `path_store.gd` |
| `CollisionWorld` | 16×16 spatial grid and collision queries over closed integer AABBs and precise sprite masks. | `collision_world.gd`, `gm_object.gd`, `gm_sprite.gd` |
| `WorldRenderer` | World and GUI canvas items, draw state, primitives, text, sprites, shaders, ordered material segments, and dynamic captures. | `world_renderer.gd`, `dynamic_sprites.gd` |
| `LayerManager` | Room backgrounds, tiling, scrolling, and the `layer_*` API. | `layer_manager.gd` |
| `SurfaceMaskPass` | Offscreen mask viewports, target segments, and materials for writing and compositing masks (RC-08). | `surface_mask_pass.gd` |
| `SpriteShadowPass` | Combined shadow canvas item and per-track transforms. | `sprite_shadow_pass.gd` |
| `ParticleSystem` | Global particle systems, emitters, types, tick-based updates, and depth-sorted drawing. | `particle_system.gd` |
| `PresentationController` | Tick draw capture, display interpolation at `frame_pre_draw`, camera smoothing, desktop 16:9 output, and Android fullscreen layout. | `presentation_controller.gd`, `camera_state.gd` |
| `AudioManager` | Playback handles, stream caching, gain, pitch, pause, and player cleanup. | `audio_manager.gd` |
| `InputRouter` | Tick input latches, virtual keycode translation, output-aware pointer mapping, and gamepad polling. | `input_router.gd` |

**Hard Ownership Rules**:
1. Subsystems communicate exclusively through explicit public methods or signals/callbacks; no subsystem reads or mutates `_`-prefixed fields of another subsystem.
2. Each subsystem owns its own RID/node cleanup (`dispose()` called from `GM._exit_tree()`), eliminating cross-layer cleanup in `gm.gd` and preventing shutdown ObjectDB leaks.
3. Legacy `GM.<gml_func>()` forwarding methods stay on `GM` as deprecated/compat wrappers until callers migrate, ensuring zero breakage during Strangler Fig refactoring.

---

## 4. Presentation & Business Decoupling

To eliminate all gameplay dependencies from `port/gm/`:

1. `GMClass` stores `PresentationMode` and `casts_sprite_shadow`. `GMObject` exposes these defaults through overridable presentation hooks. The controller reads the hooks when capturing each tick's Draw commands.
2. `port/gameplay/gameplay_bootstrap.gd` registers the object script loader, class draw policies, actor selection, and room-level shadow policy. Mario supplies the SMB swimming exception through its raw-position hook. The level manager supplies the camera rounding residual for the tick. The transition capture, HUD, cursor, and playtest button use view-anchored drawing.
3. **Room Hook Registration**:
   - `GameplayBootstrap` installs the editor room hooks after the runtime and game globals are ready. This applies to the main scene and standalone test scenes.

---

## 5. Hybrid World + Native `Control` UI & Cross-Platform Output

SMMNE adopts a **two-layer hybrid UI/rendering architecture** to preserve gameplay rendering fidelity while unlocking modern responsive UI and mobile ergonomics:

1. **World Layer (`RenderingServer` inside `SubViewport`)**:
   - All gameplay tiles, actors, backgrounds, particles, offscreen lighting masks (`obj_lighting`), and world shaders (`shd_shockwave`, `sha_blendreplace`) remain in `GMApplicationSurface` (`SubViewport`) driven by `WorldRenderer`.
   - **Desktop Output**: Maintains 16:9 aspect-ratio scaling (`384x216` logical baseline) centered with integer/crisp nearest-neighbor filtering inside `_output_rect`, preserving black letterboxing.
   - **Android Output**: Fills usable screen bounds while respecting `DisplayServer.get_display_cutouts()` / safe-area margins for interactive elements.
2. **UI & Menu Layer (Native Godot `Control` Nodes)**:
   - Legacy GMS GUI objects continue rendering on `GMGui` (`CanvasLayer` layer `10`) during transition.
   - `HdUiRoot` (layer `18`) mounts registered room overlays inside the Android safe area while native UI is enabled. Room controls can query `NativeUI.has_hd_room_overlay(room)` before drawing or handling legacy UI input.
   - `NativeUIShell` (layer `20`) owns modal panels and touch controls above room overlays.
3. **Unified Input Routing (`InputRouter`)**:
   - The layer-20 `NativeUIShell` mounts Settings, Pause, the Guardabot local level browser, and the entity inspector. It fits interactive controls inside the Android display safe area.
   - Real window input reaches `InputRouter` through `GM._unhandled_input()` after Control hit tests and focus handling. Direct `GM._input()` calls still feed the legacy test entry point. A release observed before GUI handling can clear a legacy held state without generating a legacy release event.
   - Opening a modal clears held and pending gameplay input. The runtime suppresses legacy mouse events and gameplay queries while the modal is open. Pause continues to use the gameplay pause controller and schedules UI actions on the next deterministic tick.
   - The Android controls track each touch index independently and map direction, run, jump, and spin through the current key bindings. Release, drag outside the controls, and focus loss clear the relevant virtual inputs.

---

## 6. Data-Driven Content Model (`EntityRegistry` & `EntityDef`)

Phase 1 of content extensibility targets **placeable world entities** (enemies, items, blocks, gimmicks, hazards, decorations).

### The `EntityDef` Resource Contract

Each content entity is defined once via a typed `EntityDef extends Resource` (`.tres` or code-registered descriptor):

| Field | Type | Purpose |
|---|---|---|
| `id` | `StringName` | Stable canonical ID (e.g. `&"smmne:koopa_green"`). |
| `legacy_object_name` | `StringName` | Optional alias for `.swe` import & legacy code compatibility (e.g. `&"obj_koopa"`). |
| `legacy_editor_object` | `StringName` | Optional editor object alias (e.g. `&"obj_koopa_res"`). |
| `category` | `EntityDef.Category` | Palette grouping (`TERRAIN`, `BLOCKS`, `ITEMS`, `ENEMIES`, `BOSSES`, `GIMMICKS`, `DECORATIONS`, `AUDIO`). |
| `display_name` | `String` | Human-readable entity name. |
| `editor_sprite` | `int` | Sprite resource ID for an editor preview. |
| `editable_props` | `Array[EntityPropDef]` | Declarative inspector options (e.g. `wings: bool`, `parachute: bool`, `direction: int`, `variant: int`, `has_key: bool`) replacing per-`_res` wheel/menu code. |
| `runtime_script` / `runtime_object_id` | `Script` / `int` | Runtime script or existing GM object ID used by the spawner. |
| `presentation_mode` | `GMClass.PresentationMode` | Declarative interpolation policy (`TICK_ONLY`, `RIGID_ACTOR`, etc.). |
| `casts_shadow` | `bool` | Whether gameplay sprite shadows apply. |
| `spawn_offset` | `Vector2` | Editor-grid to gameplay-origin offset (replacing ad-hoc offsets in `scr_edit_to_play.gd`). |

### P3 Integration

- `PilotEntities.register_all()` registers the Green Koopa, Question Block, and Conveyor at gameplay bootstrap. Bootstrap uses the runtime alias to apply their presentation and shadow policies.
- Existing palette tools place the pilot editor objects. With the brush cleared, select a registered object by clicking or tapping it. The native inspector uses `EntityDef.editable_props` to build controls and `read_editor_props()` and `apply_editor_props()` to keep the same editor values used by saves and playtest.
- The play converter calls `EntityRegistry.spawn_for_play()` through the editor bridge. Pilot objects keep their positions in the legacy creation order. New registered editor objects use the generic conversion and cleanup path.
- The level codec stores registered instances as `{ "id", "x", "y", "props" }`. Both source-format and 3.5.1 imports resolve editor aliases to canonical IDs. Unregistered instances use the legacy record format described below.

### P5 Legacy Migration

- `DefaultEntities.register_all()` loads the P3 pilots and the P5 domain definitions at bootstrap.
- `LegacyEntityDef` binds property definitions to existing editor and runtime members. Each migrated entity keeps its previous spawn position in the conversion order, and the registry records its runtime instance for playtest cleanup.
- Migrated launcher and Firebar records carry `"kind": "platform"` so the editor still reads and writes their legacy platform fields. Both legacy schema v1 IDs and `.swe` aliases resolve to the canonical ID within the corresponding section.

### Theme and Powerup Extensions
- **`ThemeDef` and `ThemeRegistry`** hold the canonical theme ID and legacy aliases, day and night audio and lighting, liquid surfaces, movement flags, and background setup and parallax. Level loading, the editor preview, collision components, and schema validation resolve the same definition. Existing style-specific background and music selectors are reused as callbacks.
- **`PowerupDef` and `PowerupRegistry`** map stable IDs to legacy player state codes. Player movement resolves collision masks, holding and blocks read capability flags, and contact damage uses the configured downgrade through the existing transformation alarms. Attack hooks run inside the existing 60 Hz player event. See the [content authoring guide](content-authoring.md#4-theme-and-powerup-extensions).

---

## 7. Level Format v1 & Legacy `.swe` Importer

P3 moves level I/O from `legacy_files.gd` and UI button scripts into a dedicated `port/levels/` module:

### Plain-Text JSON Schema v1 (`*.smmne.json` or `*.json`)
```json
{
  "schema_version": 1,
  "meta": {
    "title": "Sample Level",
    "author": "AuthorName",
    "created_utc": "2026-11-29T00:00:00Z",
    "tags": [0, 0],
    "description": ""
  },
  "settings": {
    "game_style": "smw",
    "theme": "ground",
    "night_mode": false,
    "time_limit": 300,
    "autoscroll_speed": 0,
    "width": 2400,
    "start_ground_y": 352,
    "goal_pos": [2240, 352],
    "water": { "level": 0, "limit": 0, "speed": 0.2 },
    "clear_condition": null,
    "meteorites": false
  },
  "tiles": [
    { "x": 0, "y": 352, "variant": 0 }
  ],
  "entities": [
    { "id": "smmne:koopa_green", "x": 320, "y": 336, "props": { "wings": true, "direction": -1 } }
  ],
  "links": [
    { "type": "door", "id": "smmne:key_door", "a": [400, 336], "b": [960, 208], "props": {} }
  ]
}
```
- **Migrations**: `LevelMigrations` upgrades future `schema_version: N -> N+1` deterministically on load.
- **Version checking**: `LevelMigrations` validates the version before record decoding. Version 1 is currently supported. Future upgrades belong at this boundary.
- **Plain JSON**: `LevelCodecV1` writes indented UTF-8 JSON with sorted keys. `meta` contains the title, author, tags, description, and available timestamps. The `date` and `time` fields preserve the legacy display values. New levels also carry `created_utc`.
- **Legacy records**: An unregistered entity uses a `legacy:<object_name>` ID, coordinates, a `kind`, and `props`. Kinds distinguish general entities, decorations, pipes, cannons, and platforms. Pipe warp coordinates and target properties live on the pipe record. Door pairs use `links` with two endpoints and a canonical door ID. The codec accepts old legacy door IDs and defaults a link without an ID to the standard door.
- **Tiles and extra worlds**: `tiles` stores terrain frames as `variant`. Slope tiles add a legacy object ID and retain their sprite and transform properties. The `legacy_worlds` extension preserves legacy top-level worlds such as `SUB1`, and `legacy_sections` and `legacy_settings_rows` carry additional source data.

### `LegacySweImporter` (Read-Only)
- `LegacySweImporter` verifies the original HMAC-SHA1, decodes Base64, and expands 3.5.1 short keys. `LegacyLevelData` normalizes the source sections to v1. `retile_ground` carries the 3.5.1 terrain compatibility decision through loading.
- The importer combines legacy slope subtype records with their terrain frames. Conveyor records retain size, speed and direction when these fields are present. Older saves that lack size or speed use the editor object's defaults.
- `LevelFiles` routes both formats for the editor and Guardabot. `EditorLevelFiles` saves the live editor as v1, retaining imported extensions. Saving changes to a `.swe` creates a sibling `.smmne.json` and updates the selected save path. Legacy `.openwe.json` files and `openwe:*` entity IDs are still read; `openwe:*` IDs are normalized to `smmne:*`.
- `LevelSceneRecords` bridges the v1 data to existing editor objects. `port/gm/` provides general file path functions, while the level module owns level persistence.

---

## 8. Directory Layout, Script Facade & Global State Governance

### Domain Directory Reorganization (`port/objects/` & `port/scripts/`)

P2 organizes the 787 object scripts and 240 legacy helper modules by domain. The layout below also shows the planned P3 and P4 modules.

```text
port/
  gm/                 # Thin GM facade + composable runtime subsystems
  net/                # Planned dual-role multiplayer subsystem (TransportAdapter, ENet, sync, level transfer; see docs/multiplayer/)
  levels/             # LevelCodecV1, LevelMigrations, LegacySweImporter
  registry/           # EntityDef, EntityRegistry, content definitions
  globals/            # Typed state containers + legacy G bridge
  localization/       # Offline catalogs and legacy text lookup
  objects/
    core/             # GMObject base extensions, PhysicsActor, EnemyBase, BlockBase, HoldableBase, PowerupBase, BossBase
    player/           # Player controller, movement/swim/climb components, Yoshi, shoes, Link
    enemies/          # Enemies grouped by behavior/theme
    bosses/           # Bowser, Boom Boom, Bowser Jr.
    blocks/           # Solid, bricks, ? blocks, note blocks, ON/OFF, P-Switch
    items/            # Powerups, coins, keys, projectiles
    hazards/          # Cannons, skewers, firebars, grinders, lava/water
    gimmicks/         # Doors, pipes, platforms, conveyors, goals, checkpoints
    decorations/      # Visual props, weather particle controllers, lighting
    editor/           # Editor manager, palette, inspector, legacy _res (gradually retired)
    ui/               # Menus, settings, pause, HUD, native Control scenes
    legacy/           # Low-churn untouched ported objects awaiting migration
  scripts/            # Split by domain; scr.gd retained only as shrinking compat facade
  rooms/              # Room scenes and registry hooks
  tests/              # Tiered automated tests + interactive play/shot harnesses
```

- `tools/gen_runtime.py` appends the relative script path to each object row in `tables/runtime.json`. The runtime reads the path through `GMClass` and delegates resource loading to the gameplay bootstrap. Object IDs, row offsets, and ancestry retain their existing meanings.
- `tools/gen_scr.py` scans the helper domains recursively. The generated `port/scripts/scr.gd` facade continues to preload the legacy modules and expose their existing APIs. New utilities live with their callers, such as the editor's view geometry helper in `port/gameplay/`.
- The seven core actor and manager types expose named methods for legacy user events. Their numbered overrides still dispatch through the compatibility API. See [user-events.md](user-events.md).

### Global State Governance (`port/globals/g.gd`)

The `G` autoload owns four typed state containers. New callers use the corresponding container directly.

- `G.config` (`GameConfig`) holds user preferences such as keybindings, locale, audio, character, shadows, and display settings. `GamePersistence` reads and writes the existing `ConfigFile` keys.
- `G.level` (`LevelState`) holds the current style, theme, night mode, timer, water motion, clear conditions, switches, checkpoint, and music overrides.
- `G.session` (`SessionState`) holds run counters, player and mount state, and game flow. Its score property uses the runtime counter shared with legacy callers.
- `G.editor` (`EditorState`) holds the selected resource, editor activity, local file paths, and Guardabot metadata.

The hand-maintained `G` properties forward legacy reads and writes to these containers. The bridge adapts mixed values such as numeric guest and unsaved-file sentinels, while the containers store strings and typed state. `tools/gen_g.py` prints historical inferred declarations for reference.

### Offline Localization

`port/localization/<language>.json` contains the legacy strings in ID order and a `text` dictionary for native UI keys. Add each new key to all five catalogs. Keep the numeric IDs stable. IDs 0–201 match the GameMaker strings, 202 is the SMMNE shadow label, and 203 is undefined.

Native panels use `Locale.tr_key(&"settings.shadows")` and refresh their labels when `GameConfig.language_changed` fires. The classic UI uses the same catalogs through `Scr.scr_language()` and `Locale.by_legacy_id()`. Missing translations fall back to English. The Windows and Android presets explicitly include the JSON catalogs.

---

## 9. Deterministic Runtime Contract (Replacing `UNVERIFIED` U1–U24)

SMMNE no longer blocks on Windows GameMaker Studio experiments. The behaviors documented in `docs/port-plan.md` U1–U24 are promoted into **SMMNE's official deterministic runtime contract**, enforced by [test_main.gd](file:///c:/Working/openwe/port/tests/test_main.gd) and future behavioral tests:

| Contract ID | Formal SMMNE Runtime Guarantee | Implementation Owner |
|---|---|---|
| **RC-01 (Tick Order)** | Fixed 60 Hz step executes 11 phases in order: Input Latch → `xprevious`/Animation + Animation End → Begin Step → Alarm → KeyPress/Mouse → Step → Built-in Motion & Paths → Outside Room/View → Collision → End Step → Sweep/Camera Follow/Particle Update/Draw/Draw GUI. `room_goto` aborts remaining phases and executes a full step in the new room. | `RuntimeLoop` |
| **RC-02 (Instance Order & Creation)** | Within each phase, instances execute in ascending creation order (`_uid`). Instances spawned mid-phase skip the current phase (except Built-in Motion, and `Room Start` initialization where newly spawned loaders also receive `Room Start`). | `RuntimeLoop` |
| **RC-03 (AABB & Rounding)** | `gm_round` uses round-half-to-even (banker's rounding); bounding boxes use integer closed intervals (`right = round(left + xscale * width) - 1`). | `CollisionWorld` / `GMObject` |
| **RC-04 (Collision Dispatch)** | Overlapping collision pairs run `a -> b` then `b -> a` once per tick per pair. When an object defines handlers for both ancestor `X` and descendant `Y`, **only the most specific matching handler (`Y`) fires**. | `RuntimeLoop._phase_collision` |
| **RC-05 (Query Tie-Breaker & Masks)** | Multi-hit collision queries return the earliest-created matching active instance (`_uid`). Elliptical collision masks test pixel centers inside the inscribed ellipse; rotated rectangles fall back to AABB unless explicitly upgraded. | `CollisionWorld` |
| **RC-06 (Alarms & `other`)** | Only alarms with defined handlers tick down; `alarm[n] = 0` does not fire (fires when decrementing from `1` to `0`). `GM.other` defaults to `self` inside instance events unless overridden by `with` or collision dispatch. | `RuntimeLoop` |
| **RC-07 (Deterministic Clock & Arrays)** | `GM.current_time` derives deterministically from `tick_count * 1000.0 / 60.0` for gameplay oscillations. Fractional array indices truncate toward zero. | `RuntimeLoop` |
| **RC-08 (Offscreen Masks)** | `MaskSurface` stores mask intensity and logical alpha in `R`/`G` channels so `bm_subtract` compositing behaves consistently in the `gl_compatibility` renderer. | `SurfaceMaskPass` |
