# OpenWE Target Architecture

> Status: Active (Long-Term Independent Evolution)
> Engine: Godot 4.7.2 (`gl_compatibility` renderer, `physics_jitter_fix = 0.0`, nearest-neighbor default texture filter)
> Platforms: Windows Desktop (cross-platform desktop ready) + Android Mobile (first-class)
> Scope: Offline gameplay + level editor (no online backend or runtime external mod loader)

This document defines the target runtime architecture, module boundaries, data-driven content model, level serialization schema, and deterministic runtime contract for OpenWE after the completion of the initial GameMaker Studio (GMS 2023.11) to Godot 4.7.2 port. Historical porting decisions and batch logs are archived in [port-plan.md](port-plan.md).

---

## 1. Guiding Principles & Non-Goals

### Guiding Principles
1. **Preserve Deterministic Gameplay Feel**: Keep the fixed 60 Hz tick pipeline and custom integer-rounded pixel-collision engine (`GMCollision`) to guarantee frame-accurate platforming physics and collision parity.
2. **Strangler Fig Evolution**: Every architectural refactoring must keep the main branch compilable, playable, and green in CI at the end of each phase (see [evolution-roadmap.md](evolution-roadmap.md)).
3. **Composition Over Deep Inheritance**: Replace the monolithic 7-level `GM` inheritance chain with a thin compatibility facade backed by focused, decoupled subsystems.
4. **Zero Business Coupling in the Runtime Core**: `port/gm/` must never reference gameplay object IDs (`A.obj_*`), global gameplay flags (`G.*`), or room-specific logic (`rm_editor`).
5. **Dual-Platform Ergonomics**: Treat desktop keyboard/mouse and Android touch/safe-area layouts as equal first-class concerns across rendering, input, and UI.
6. **Data-Driven Extensibility**: Adding new enemies, blocks, items, hazards, or decorations must require registering declarative definitions rather than editing thousand-line switch statements across multiple files.

### Explicit Non-Goals
- **No Godot Physics Rewrite**: We will *not* migrate gameplay actors to `CharacterBody2D`, `Area2D`, or `move_and_slide()`. Existing pixel-offset queries (`collision_rectangle`, `place_meeting`) and closed-interval integer bounding boxes (`bbox_left`..`bbox_bottom`) remain the source of truth.
- **No Big-Bang Rewrite**: Legacy 1:1 ported objects (`787` files in `port/objects/`) remain operational while high-churn areas are incrementally migrated.
- **No Online Backend**: Online level sharing (`rm_course_world`), login, and Discord integrations remain stubbed/offline.
- **No External Runtime Mod Loader**: Extensibility targets in-repo contributors and cleanly structured content packages, not dynamic untrusted script/PCK mod loading at runtime.

---

## 2. Current Architecture Pain Points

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
        Col["CollisionWorld (GMCollision: Pixel AABB + 16px Grid)"]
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

`GM` (`port/gm/gm.gd`) becomes a thin `Node` autoload that constructs, wires, and delegates to dedicated `RefCounted` or child-`Node` subsystems:

| Subsystem | Responsibility | Extracted From |
|---|---|---|
| `RuntimeLoop` | Instance registry (`instances`, `_pools`, `_n_active`), 11-phase 60 Hz tick execution, room lifecycle (`room_goto`, `_switch_room`), activation/deactivation, path stepping, `GMObject` creation/destruction. | `gm.gd` |
| `CollisionWorld` | Spatial 16x16px uniform grid, integer closed-interval AABB computation, precise bitmask tests (`masks.bin`), query functions, and collision-pair dispatch helpers. | `gm_collision.gd`, `gm_sprite.gd` |
| `WorldRenderer` | `GMApplicationSurface` (`SubViewport`), `RenderingServer` world/GUI canvas items, draw state (`colour`, `alpha`, `font`, `align`), primitives, text, sprite drawing, and dynamic sprite captures. | `gm_draw.gd`, `gm_system.gd` |
| `LayerManager` | Room background layers, tiling/scrolling, and `layer_*` APIs. | `gm_layer.gd` |
| `SurfaceMaskPass` | Offscreen `MaskSurface` viewports, shader material cache, and segment pool (`_seg_pool`) for `sha_blendreplace`, `shd_shockwave`, `Shader3`, and blend modes. | `gm_system.gd` |
| `SpriteShadowPass` | Combined shadow canvas item pass and per-track offset transforms; driven purely by class/instance metadata rather than room/object hardcoding. | `gm_system.gd`, `gm_draw.gd`, `gm.gd` |
| `ParticleSystem` | Global particle systems, emitters, types, update step, and depth-sorted drawing. | `gm_particles.gd` |
| `PresentationController` | `frame_pre_draw` display interpolation, camera position smoothing, and desktop 16:9 letterbox / Android full-screen & safe-area output layout. | `gm.gd`, `gm_draw.gd` |
| `AudioManager` | `AudioStreamPlayer` lifecycle pool, stream caching, handle volume/pitch/pause management. | `gm_audio.gd` |
| `InputRouter` | Per-tick input latching, VK keycode mapping, pointer coordinate transformation (`_output_rect` aware), gamepad polling, and Android virtual touch controls. | `gm_input.gd`, `gm_system.gd` |

**Hard Ownership Rules**:
1. Subsystems communicate exclusively through explicit public methods or signals/callbacks; no subsystem reads or mutates `_`-prefixed fields of another subsystem.
2. Each subsystem owns its own RID/node cleanup (`dispose()` called from `GM._exit_tree()`), eliminating cross-layer cleanup in `gm.gd` and preventing shutdown ObjectDB leaks.
3. Legacy `GM.<gml_func>()` forwarding methods stay on `GM` as deprecated/compat wrappers until callers migrate, ensuring zero breakage during Strangler Fig refactoring.

---

## 4. Presentation & Business Decoupling

To eliminate all gameplay dependencies from `port/gm/`:

1. **Declarative Presentation Metadata on `GMClass` / `GMObject`**:
   - Replace `_RIGID_DRAW_OWNERS`, `_rigid_actor_draw()`, `_is_view_anchored_draw()`, and `prototype_actor` inference with explicit properties:
     - `PresentationMode` enum (`TICK_ONLY`, `RIGID_ACTOR`, `VIEW_ANCHORED`, `INTERPOLATED_ACTOR`).
     - `casts_sprite_shadow: bool` (already partially in `GMClass`, expanded to be controlled cleanly by class/gameplay policy instead of `_gameplay_sprite_shadows_enabled()` checking `A.rm_editor` and `manager.get("editor")`).
   - Objects declare their mode via class metadata or override hooks (`_get_presentation_mode()`), and `PresentationController` reads only those runtime-agnostic flags.
2. **Gameplay Presentation Adapter (`port/objects/core/gameplay_presentation.gd` or similar)**:
   - Gameplay-specific camera smoothing rules, Mario raw-draw subpixel exceptions (`obj_mario` / `obj_marioU` SMB swimming branch), and `obj_levelmanager` rounding residual live in gameplay-layer code that registers a presentation provider/target with `PresentationController` upon entering a level or playtest.
   - Rename all `prototype_*` symbols (`prototype_actor`, `_prototype_item`, `prototype_draw_count`, etc.) to production names (`tracked_actor`, `_actor_canvas_item`, `presentation_draw_count`, etc.).
3. **Room Hook Registration**:
   - Remove `preload("res://rooms/rm_editor.gd").install()` from `gm.gd`. Room initialization scripts register via a startup bootstrapper in `main.gd` or a generated room-registry module.

---

## 5. Hybrid World + Native `Control` UI & Cross-Platform Output

OpenWE adopts a **two-layer hybrid UI/rendering architecture** to preserve gameplay rendering fidelity while unlocking modern responsive UI and mobile ergonomics:

1. **World Layer (`RenderingServer` inside `SubViewport`)**:
   - All gameplay tiles, actors, backgrounds, particles, offscreen lighting masks (`obj_lighting`), and world shaders (`shd_shockwave`, `sha_blendreplace`) remain in `GMApplicationSurface` (`SubViewport`) driven by `WorldRenderer`.
   - **Desktop Output**: Maintains 16:9 aspect-ratio scaling (`384x216` logical baseline) centered with integer/crisp nearest-neighbor filtering inside `_output_rect`, preserving black letterboxing.
   - **Android Output**: Fills usable screen bounds while respecting `DisplayServer.get_display_cutouts()` / safe-area margins for interactive elements.
2. **UI & Menu Layer (Native Godot `Control` Nodes)**:
   - Legacy GMS GUI objects continue rendering on `GMGui` (`CanvasLayer` layer `10`) during transition.
   - New menus, settings screens, level browsers, modal dialogs, and modern editor tool panels are built as native Godot `Control` scenes mounted on a dedicated `CanvasLayer` (above `GMGui`, e.g., layer `20`).
3. **Unified Input Routing (`InputRouter`)**:
   - Godot `Control` nodes process `_gui_input` / focus / touch events first.
   - When a native `Control` consumes a mouse/touch event (or a modal panel is open), `InputRouter` suppresses forwarding that pointer press to legacy GMS `_mouse_*` handlers and `mouse_check_button*()` queries, preventing click-through onto editor tiles.
   - Android on-screen virtual controls (D-pad, jump, run/throw, spin, pause) become first-class `Control` widgets feeding `InputRouter` virtual button state directly (replacing the stubbed `virtual_key_add` / `virtual_key_delete` no-ops in `gm_system.gd`).

---

## 6. Data-Driven Content Model (`EntityRegistry` & `EntityDef`)

Phase 1 of content extensibility targets **placeable world entities** (enemies, items, blocks, gimmicks, hazards, decorations).

### The `EntityDef` Resource Contract

Each content entity is defined once via a typed `EntityDef extends Resource` (`.tres` or code-registered descriptor):

| Field | Type | Purpose |
|---|---|---|
| `id` | `StringName` | Stable canonical ID (e.g. `&"openwe:koopa_green"`). |
| `legacy_object_name` | `StringName` | Optional alias for `.swe` import & legacy code compatibility (e.g. `&"obj_koopa"`). |
| `category` | `EntityCategory` | Editor palette tab (`TERRAIN`, `BLOCKS`, `ITEMS`, `ENEMIES`, `BOSSES`, `GIMMICKS`, `DECORATIONS`, `AUDIO`). |
| `editor_icon` | `Texture2D` / sprite ref | Preview graphic and snap grid offset in editor palette & canvas. |
| `editable_props` | `Array[EntityPropDef]` | Declarative inspector options (e.g. `wings: bool`, `parachute: bool`, `direction: int`, `variant: int`, `has_key: bool`) replacing per-`_res` wheel/menu code. |
| `runtime_script` | `Script` | Gameplay `GMObject` subclass instantiated in play mode. |
| `presentation_mode` | `PresentationMode` | Declarative interpolation policy (`TICK_ONLY`, `RIGID_ACTOR`, etc.). |
| `casts_shadow` | `bool` | Whether gameplay sprite shadows apply. |
| `spawn_offset` | `Vector2` | Editor-grid to gameplay-origin offset (replacing ad-hoc offsets in `scr_edit_to_play.gd`). |

### What `EntityRegistry` Replaces
1. **Editor Placement**: A generic `EditorPlacementGhost` / `EditorItemNode` renders and edits any `EntityDef` from its `editable_props` instead of maintaining 173 individual `obj_*_res` scripts.
2. **Edit ↔ Play Transition**: `EntityRegistry.spawn_for_play(entity_id, pos, props)` replaces the giant hardcoded `if GM.instance_exists(A.obj_*_res)` chains in `scr_edit_to_play.gd` (1,280 lines) and `obj_editormanager.gd` (1,976 lines).
3. **Serialization**: `LevelCodecV1` serializes `{ "id": def.id, "x": x, "y": y, "props": props }` uniformly, eliminating `obj_button_save_changes.gd` / `obj_load_level.gd` per-object switch cases.

### Reserved Extension Seams (Post-Phase 1)
- **`ThemeDef` Seam**: Centralizes background layers, tileset mappings, music tracks, and night-mode shaders per biome (`ground`, `castle`, `underwater`, etc.) so new themes do not scatter conditionals across `scr_bg_*` and `obj_levelmanager`.
- **`PowerupDef` Seam**: Decouples powerup state constants, collision mask selection (`spr_smallmask` / `spr_bigmask`), sprite lookup tables, and ability components from `obj_mario.gd` (2,660 lines) and `obj_marioU.gd` (2,307 lines).

---

## 7. Level Format v1 & Legacy `.swe` Importer

Level I/O is moved out of `gm_system.gd` and UI button scripts into a dedicated `port/levels/` module:

### Plain-Text JSON Schema v1 (`*.openwe.json` or `*.json`)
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
    { "id": "openwe:koopa_green", "x": 320, "y": 336, "props": { "wings": true, "direction": -1 } }
  ],
  "links": [
    { "type": "door", "a": [400, 336], "b": [960, 208], "props": { "variant": "locked" } }
  ]
}
```
- **Migrations**: `LevelMigrations` upgrades future `schema_version: N -> N+1` deterministically on load.
- **No HMAC Lockout**: Plain JSON is git-diffable, human-inspectable, and supports arbitrary `props` per entity.

### `LegacySweImporter` (Read-Only)
- Isolates `LoadJSONFromFile` HMAC-SHA1 verification, base64 decoding, `SWE_SECTIONS`, `SWE_KEYS` (3.5.1 short-key translation), and legacy Spanish section parsing (`AJUSTES`, `SUELO`, `DECORACION`, `NIVEL`, `TUBERIAS`, `CANNON`, `PLATAFORMAS`, `PUERTAS`) into `port/levels/legacy_swe_importer.gd`.
- Converts `.swe` payloads in memory into Schema v1 dictionaries before passing them to the editor or play loader—fixing legacy conveyor (`obj_cinta_res` / `obj_cinta_on_res`) and slope (`obj_slopes` / `obj_ground_slope`) round-trip asymmetries when saved back to v1.
- Legacy `buffer_*` and `swe_load_json` wrappers on `GM` are removed once `obj_load_level`, `obj_load_guardabot`, and `obj_button_save_changes` migrate.

---

## 8. Directory Layout, Script Facade & Global State Governance

### Domain Directory Reorganization (`port/objects/` & `port/scripts/`)

Instead of flat 787-file and 241-file directories:

```text
port/
  gm/                 # Thin GM facade + composable runtime subsystems
  levels/             # LevelCodecV1, LevelMigrations, LegacySweImporter
  registry/           # EntityDef, EntityRegistry, content definitions
  globals/            # Typed state containers + legacy G bridge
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

- **Zero-Breakage Path Resolution**: `tools/gen_runtime.py` generates each object's relative script path into `tables/runtime.json`, so `GM._class_of(obj)` resolves `"res://objects/<domain>/obj_foo.gd"` transparently during incremental moves.
- **Breaking Up `scr.gd` Eager Preload**: Move reusable logic out of `port/scripts/*.gd` into typed domain utility classes (`PlayerSprites`, `LevelAudio`, `AutoTile`, `Locale`) so editing or parsing one script no longer forces `Scr` to preload all 240 scripts.

### Global State Governance (`port/globals/g.gd`)

Migrate the `270+` untyped/flat variables in `g.gd` into domain-scoped, strongly typed containers held by a `GameState` coordinator:
- **`GameConfig`**: Persistent user settings (`shadows`, keybindings, audio gain, locale, touch layout) synced with `ConfigFile`.
- **`LevelState`**: Current level metadata (`game_style`, `theme`, `night_mode`, `clear_condition`, liquid level, switches active).
- **`SessionState`**: Active run counters (`coins`, `lives`, `score`, `elapsed_ms`, `checkpoint`, `carried_item`).
- **`EditorState`**: Current brush, active palette category, zoom, playtest lock, undo/redo history.
- **`G` Legacy Bridge**: During transition, `G` exposes properties forwarding to these typed containers so unmigrated legacy scripts keep working without mass rewrites.

---

## 9. Deterministic Runtime Contract (Replacing `UNVERIFIED` U1–U24)

OpenWE no longer blocks on Windows GameMaker Studio experiments. The behaviors documented in `docs/port-plan.md` U1–U24 are promoted into **OpenWE's official deterministic runtime contract**, enforced by [test_main.gd](file:///c:/Working/openwe/port/tests/test_main.gd) and future behavioral tests:

| Contract ID | Formal OpenWE Runtime Guarantee | Implementation Owner |
|---|---|---|
| **RC-01 (Tick Order)** | Fixed 60 Hz step executes 11 phases in order: Input Latch → `xprevious`/Animation + Animation End → Begin Step → Alarm → KeyPress/Mouse → Step → Built-in Motion & Paths → Outside Room/View → Collision → End Step → Sweep/Camera Follow/Particle Update/Draw/Draw GUI. `room_goto` aborts remaining phases and executes a full step in the new room. | `RuntimeLoop` |
| **RC-02 (Instance Order & Creation)** | Within each phase, instances execute in ascending creation order (`_uid`). Instances spawned mid-phase skip the current phase (except Built-in Motion, and `Room Start` initialization where newly spawned loaders also receive `Room Start`). | `RuntimeLoop` |
| **RC-03 (AABB & Rounding)** | `gm_round` uses round-half-to-even (banker's rounding); bounding boxes use integer closed intervals (`right = round(left + xscale * width) - 1`). | `CollisionWorld` / `GMObject` |
| **RC-04 (Collision Dispatch)** | Overlapping collision pairs run `a -> b` then `b -> a` once per tick per pair. When an object defines handlers for both ancestor `X` and descendant `Y`, **only the most specific matching handler (`Y`) fires**. | `RuntimeLoop._phase_collision` |
| **RC-05 (Query Tie-Breaker & Masks)** | Multi-hit collision queries return the earliest-created matching active instance (`_uid`). Elliptical collision masks test pixel centers inside the inscribed ellipse; rotated rectangles fall back to AABB unless explicitly upgraded. | `CollisionWorld` |
| **RC-06 (Alarms & `other`)** | Only alarms with defined handlers tick down; `alarm[n] = 0` does not fire (fires when decrementing from `1` to `0`). `GM.other` defaults to `self` inside instance events unless overridden by `with` or collision dispatch. | `RuntimeLoop` |
| **RC-07 (Deterministic Clock & Arrays)** | `GM.current_time` derives deterministically from `tick_count * 1000.0 / 60.0` for gameplay oscillations; non-integer array indices floor toward zero. | `RuntimeLoop` |
| **RC-08 (Offscreen Masks)** | `MaskSurface` stores mask intensity and logical alpha in `R`/`G` channels so `bm_subtract` compositing behaves consistently in the `gl_compatibility` renderer. | `SurfaceMaskPass` |
