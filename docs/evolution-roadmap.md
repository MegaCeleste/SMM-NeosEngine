# OpenWE Evolution Roadmap (P0–P5)

> Status: Active
> Strategy: **Strangler Fig Incremental Refactoring** — every phase must leave `main` compilable, playable, and green across all automated checks.
> Target Architecture: [architecture.md](architecture.md)

This roadmap translates the architectural bottlenecks identified in OpenWE (`787` flat object scripts, `241` scripts preloaded by `scr.gd`, 7-level `GM` inheritance chain, `442` `.get()` / `329` `.set()` dynamic lookups, `168` `ORIG-BUG` markers, and `.swe` format constraints) into six concrete, low-risk phases.

---

## Phase Overview

| Phase | Name | Primary Outcome | Priority | Risk | Parallelizability |
|---|---|---|---|---|---|
| **P0** | Verification Spine, CI & Hygiene | One-command tiered runner, GitHub Actions CI, clean shutdown | **Critical** | Low | High (3 streams) |
| **P1** | Runtime Core Decomposition & Presentation Cleanup | Composable `port/gm/` subsystems, zero business hardcoding in `GM` | **Critical** | Medium | Medium (2–3 streams) |
| **P2** | Domain Layout, Mechanical De-Noising & Core Typing | Domain folders, cleaner syntax, typed base classes | High | Low–Medium | High (4+ streams) |
| **P3** | Level Format v1 & `EntityRegistry` | Plain JSON v1 codec, read-only `.swe` importer, data-driven entities | High | Medium | Medium (2–3 streams) |
| **P4** | Hotspot Refactoring & Native `Control` UI Track | Modular Mario/Editor/LevelManager, native `Control` UI & Android touch | Medium–High | Medium–High | Medium (3 streams) |
| **P5** | Debt Burn-Down & Ongoing Content Expansion | `ORIG-BUG` / `UNSURE` burn-down, `g.gd` split, `ThemeDef`/`PowerupDef` | Ongoing | Low–Medium | Very High (per-entity) |

---

## P0 — Verification Spine, CI & Hygiene

### Goal
Establish a fast, deterministic, automated safety net before touching runtime architecture or business logic, and remove transition-era clutter.

### Prerequisites
None (starts immediately on current `main`).

### Scope & Concrete Tasks
1. **Unified Tiered Test Runner (`tools/run_tests.py`)**:
   - Wrap existing scenes in `port/tests/` into Tier 0 (`check_load`), Tier 1 (fast core regression), and Tier 2 (full headless matrix) with non-zero exit propagation and `SCRIPT ERROR` / `Parse Error` log scanning (see [testing-and-ci.md](testing-and-ci.md)).
2. **Shutdown Leak & Hang Remediation**:
   - Fix ObjectDB resource-leak warnings reported on exit (especially audio/RID cleanup across `GM._exit_tree()` and test teardown).
   - Diagnose and eliminate the shutdown hang observed when running the full `test_enemies.tscn` suite across all styles.
3. **GitHub Actions CI & Linting (`.github/workflows/ci.yml`)**:
   - Add Linux headless Godot 4.7.2 CI running Tier 0 + Tier 1 on every PR, plus GDScript formatting/lint baseline checks (`gdlint` + custom boundary rules).
4. **Repository Hygiene**:
   - Remove or clean stale transition comments in `port/gm/gm_layer.gd` (e.g., outdated "第 3 批处理" notes) and `port/gm/gm_system.gd` ("第 9 批再看").
   - Clean up local untracked/ignored `port/_draft/` artifacts (`679` files) once confirmed unneeded, and document the clean-tree expectation.

### Parallel Workstreams
- **Stream A**: `tools/run_tests.py` + `.github/workflows/ci.yml`.
- **Stream B**: Shutdown ObjectDB leak + `test_enemies.tscn` hang root-cause fix.
- **Stream C**: Stale comment cleanup and lint baseline setup.

### Automated Acceptance Criteria
- `python tools/run_tests.py --tier 0` and `--tier 1` pass with exit code `0` and zero `SCRIPT ERROR` / leak warnings.
- `test_enemies.tscn` full run exits cleanly with code `0` within bounded timeout.
- CI workflow passes on a clean PR branch.

### Explicit Non-Goals
- Do *not* refactor `GM` inheritance, move `port/objects/` files, or alter gameplay logic in P0.

---

## P1 — Runtime Core Decomposition & Presentation Cleanup

### Goal
Break the 7-level `GM` inheritance monolith into composable subsystems, move all gameplay object hardcoding out of `port/gm/`, and finish Batch 9a presentation cleanup.

### Prerequisites
P0 verification spine green.

### Scope & Concrete Tasks
1. **Decompose `port/gm/` into Composable Subsystems**:
   - Extract `SurfaceMaskPass`, `SpriteShadowPass`, `WorldRenderer`, `LayerManager`, `AudioManager`, `InputRouter`, `PresentationController`, `ParticleSystem`, and `RuntimeLoop` out of `gm.gd`, `gm_system.gd` (895 lines), `gm_draw.gd`, `gm_layer.gd`, `gm_audio.gd`, `gm_input.gd`, `gm_particles.gd`, and `gm_base.gd`.
   - Keep `GM` as a thin compatibility facade delegating to subsystems without breaking existing `GM.*` call sites.
   - Ensure each subsystem owns its own RID/node disposal via `dispose()`.
2. **Strip Business Hardcoding from `port/gm/`**:
   - Remove `_RIGID_DRAW_OWNERS` (59-object array), `_rigid_actor_draw()`, `_is_view_anchored_draw()`, `_gameplay_sprite_shadows_enabled()`, and `obj_mario`/`obj_marioU`/`obj_levelmanager` special checks from `gm.gd`.
   - Replace them with declarative presentation metadata on `GMClass`/`GMObject` and a gameplay-side presentation adapter.
   - Remove `preload("res://rooms/rm_editor.gd").install()` from `gm.gd._ready()` in favor of a room bootstrap hook.
   - Rename all `prototype_*` variables/methods in `gm.gd` and `gm_draw.gd` to stable production names.
3. **Close Batch 9a Smoothness & Viewport Acceptance**:
   - Audit remaining custom-draw objects, held items, chains, and particles for interpolation compatibility; verify desktop 16:9 windowed/fullscreen and Android aspect scaling.

### Parallel Workstreams
- **Stream A**: Extract `AudioManager`, `InputRouter`, `ParticleSystem` (minimal inter-dependencies).
- **Stream B**: Extract `WorldRenderer`, `LayerManager`, `SurfaceMaskPass`, `SpriteShadowPass`.
- **Stream C**: Extract `PresentationController` + move `_RIGID_DRAW_OWNERS` / Mario / LevelManager presentation hooks to gameplay layer.

### Automated Acceptance Criteria
- Tier 0 + Tier 1 + Tier 2 (`test_main`, `test_boot`, `test_level`, `test_player`, `test_items`, `test_enemies`, `test_bosses`, `test_specials`, `test_editor`, `test_batch10_flow`, `test_batch11`) all pass with exit code `0`.
- Tier 3 OpenGL checks (`test_interpolation_render.tscn`, `test_render_output.tscn`) pass.
- Static lint rule confirms zero `A.obj_*`, `A.rm_*`, or `G.*` references inside `port/gm/`.

### Explicit Non-Goals
- Do *not* change the 60 Hz tick phase sequence or `GMCollision` bounding-box semantics.
- Do *not* reorganize `port/objects/` directories or build `EntityRegistry` yet.

---

## P2 — Domain Directory Layout, Mechanical De-Noising & Core Typing

### Goal
Eliminate flat-directory merge friction, remove high-noise GML decompilation artifacts, and introduce strong typing to the core object hierarchy.

### Prerequisites
P1 merged and green.

### Scope & Concrete Tasks
1. **Domain Directory Reorganization**:
   - Update `tools/gen_runtime.py` so `tables/runtime.json` stores each object's relative script path (`objects/<domain>/obj_foo.gd`), allowing `GM._class_of()` to load scripts from domain folders (`core/`, `player/`, `enemies/`, `bosses/`, `blocks/`, `items/`, `hazards/`, `gimmicks/`, `decorations/`, `editor/`, `ui/`, `legacy/`).
   - Move `787` files in `port/objects/` and split `port/scripts/` utilities into domain subdirectories; stop adding new functions to `scr.gd`.
2. **Scripted Mechanical De-Noising (Safe AST/Regex Passes)**:
   - Replace `Scr.__view_get(self, (int(N) << int(0)), 0.0)` / `__view_set` bitshift noise with named camera helpers.
   - Replace raw float magic numbers for styles/powerups (`G.apariencia == 3.0`, `G.powerup == -85.0`) with existing `Scr.NSMBU` / `Scr.cs_link` (or typed enum) constants.
   - Clean up redundant outer parentheses `((...))` and duplicate `GM.instance_find(...)` calls in hotspot files.
3. **Core Base Class Typing & Event Documentation**:
   - Add `class_name` and typed APIs/documented named methods to the 7 foundational classes:
     - `obj_physicsparent` (`PhysicsActor`)
     - `obj_enemyparent` (`EnemyBase`)
     - `obj_blockparent` (`BlockBase`)
     - `obj_holdparent` (`HoldableBase`)
     - `obj_mario` (`PlayerBase`)
     - `obj_levelmanager` (`LevelManager`)
     - `obj_editormanager` (`EditorManager`)
   - Document every `_user_0`–`_user_15` contract in code comments and introduce typed wrapper methods so new code never calls `event_user(n)` directly.
   - Burn down the highest-frequency `.get("...")` (`442` total) and `.set("...")` (`329` total) calls targeting those 7 classes.

### Parallel Workstreams
High parallelism by domain folder:
- **Stream A**: `tools/gen_runtime.py` path-index support + directory migration script.
- **Stream B**: Core base class typing (`core/`, `player/`).
- **Stream C**: Mechanical de-noising pass on `enemies/` + `bosses/`.
- **Stream D**: Mechanical de-noising pass on `blocks/` + `items/` + `gimmicks/`.

### Automated Acceptance Criteria
- Full Tier 0–2 suite green after directory move and after each de-noising batch.
- `check_load` verifies all `787+` object scripts and `240+` helper scripts compile cleanly.
- Measured drop in `.get()` / `.set()` counts on core classes and zero regression in `test_level` / `test_boss_damage` / `test_editor`.

### Implementation

P2 stores relative object script paths in the runtime index and verifies the complete script tree recursively. The view, literal, and parenthesis rewrites are reproducible with `python tools/denoise_gdscript.py --apply`. Core classes retain nullable legacy state where the runtime observes its presence. The [user-event contracts](user-events.md) describe the named dispatch methods and their inherited behavior.

### Explicit Non-Goals
- Do *not* rewrite all `787` legacy objects' Spanish field names globally; touch only core base classes and hotspots here.

---

## P3 — Level Format v1 & `EntityRegistry`

### Goal
Unlock low-cost content authoring and future-proof level persistence by replacing `.swe`-coupled serialization and triple-duplicated `_res` wiring with Schema v1 and `EntityRegistry`.

### Prerequisites
P1 + P2 (core base classes and domain paths ready).

### Scope & Concrete Tasks
1. **Level Format v1 (`port/levels/`)**:
   - Implement `LevelCodecV1` (plain JSON `schema_version: 1`) and `LevelMigrations`.
   - Extract `SWE_SECTIONS`, `SWE_KEYS`, and HMAC/base64 decoding from `legacy_files.gd` into the read-only `LegacySweImporter` for Schema v1.
   - Fix legacy conveyor (`obj_cinta_res`/`obj_cinta_on_res`) and slope (`obj_slopes`/`obj_ground_slope`) round-trip asymmetries when saving as v1.
   - Remove `swe_load_json` and `buffer_*` from the compatibility API once `obj_load_level`, `obj_load_guardabot`, and `obj_button_save_changes` use `LevelCodecV1` / `LegacySweImporter`.
2. **Data-Driven `EntityDef` & `EntityRegistry` (`port/registry/`)**:
   - Implement `EntityDef`, `EntityPropDef`, and `EntityRegistry` supporting palette metadata, inspector property UI descriptors, playtest spawning, and Schema v1 serialization.
   - Migrate a **pilot slice of 3–5 representative entities** (e.g. a standard enemy `obj_koopa`, a winged/variant block, a sloped/sized gimmick) end-to-end through `EntityRegistry`, proving editor placement → playtest → save v1 → reload → `.swe` import without touching `scr_edit_to_play.gd` or `obj_load_level.gd`.

### Parallel Workstreams
- **Stream A**: `LevelCodecV1` + `LegacySweImporter` + round-trip unit tests.
- **Stream B**: `EntityDef` / `EntityRegistry` core + editor/playtest adapter integration.

### P3 Implementation

The editor and Guardabot share `LevelFiles` for plaintext `.openwe.json`
and `.json` levels and read-only `.swe` import. New saves use
`.openwe.json`. When the editor saves changes to a legacy file, it writes a
new JSON sibling and switches the active filename. The import records retain
unmigrated objects, linked doors, pipes and their warp targets, and additional
legacy worlds. Conveyor sizes and slope identities survive the editor round trip.

`EntityPropDef`, `EntityDef`, and `EntityRegistry` provide property
normalization, v1 records, and runtime creation. `PilotEntities` registers
`openwe:koopa_green`, `openwe:question_block`, and `openwe:conveyor`.
Their existing palette entries and editor controls remain in use. The
generic editor binding supports further registered definitions, with broader
palette and inspector work in P4 and legacy migration in P5.

### Automated Acceptance Criteria
- Unit tests verify: Schema v1 save/reload lossless round-trip, 3.5.1 + source `.swe` import parity (including conveyors & slopes), and pilot entities completing full editor→play→save→reload flow.
- All Tier 0–2 tests green; no remaining `.swe` logic inside `port/gm/`.

### Explicit Non-Goals
- Do *not* force-migrate all `173` legacy `_res` objects in P3; migrate incrementally in P5 while requiring all *new* entities to use `EntityRegistry`.

---

## P4 — Hotspot Refactoring & Native `Control` UI Track

### Goal
Break down the remaining thousand-line gameplay/editor monoliths and establish Godot native `Control` UI + first-class Android touch support.

### Prerequisites
P2 + P3.

### Scope & Concrete Tasks
1. **Player Modularization (`obj_mario.gd` 2,660 lines + `obj_marioU.gd` 2,307 lines)**:
   - Extract shared movement, swimming, climbing, holding, and damage/invincibility components into `port/objects/player/components/`, eliminating copy-pasted logic between `obj_mario` and `obj_marioU`.
2. **Manager & Complex Item Modularization**:
   - Split `obj_editormanager.gd` (1,976 lines) into camera controller, selection/brush tool, and playtest-switch coordinator.
   - Split `obj_levelmanager.gd` (1,223 lines) into camera follower, music/ambience controller, timer/conditions tracker, and HUD data provider.
   - Split `obj_helmet.gd` (1,119 lines) and `obj_claw.gd` (945 lines) shared sub-behaviors.
3. **Native `Control` UI & Android First-Class Experience**:
   - Build a `Control`-based UI shell (`CanvasLayer` layer `20`) with explicit input-consumption priority in `InputRouter`.
   - Migrate high-friction UI flows (Settings, Pause, Guardabot local level browser, new `EntityDef` property inspector) to native `Control` scenes supporting mouse, keyboard/gamepad focus, and Android touch/safe areas.
   - Implement real Android virtual touch controls backed by `InputRouter` and verify Android export build.

### Parallel Workstreams
- **Stream A**: `obj_mario` / `obj_marioU` component extraction.
- **Stream B**: `obj_editormanager` + `obj_levelmanager` modularization.
- **Stream C**: Native `Control` UI framework + Android touch controls & export verification.

### Automated Acceptance Criteria
- Behavioral tests cover Mario ground/swim/climb/powerup transitions, editor round-trip, settings persistence, and input blocking when `Control` menus are open.
- Tier 0–3 passes, plus Android preset export succeeds without resource/script errors.

### P4 Implementation

- Shared player components handle surface probes, conveyor travel, acceleration, climbing, water transitions, overhead carryable-item contacts, and temporary invincibility. The two player scripts keep the style-specific movement and presentation events.
- Editor components own camera zoom, brush checks, and playtest activation and cleanup. Level-manager components own camera target selection and bounds, audio mixing, the timer, clear-condition tracking, and HUD drawing. Helmet motion and detachment and the claw chain solver run through typed components on the same gameplay tick.
- The native UI shell provides Settings, Pause, Guardabot, the registry inspector, and Android controls. Existing editor palettes continue to place objects. The local browser reads v1 and legacy levels through the same readers as gameplay. The editor writes imported levels as v1.

### Explicit Non-Goals
- Do *not* rewrite every legacy menu button at once; migrate menus screen-by-screen using the hybrid UI bridge.

---

## P5 — Debt Burn-Down & Ongoing Content Expansion

### Goal
Systematically eliminate remaining technical debt while shipping new community-facing content through `EntityRegistry`.

### Prerequisites
P3 + P4 foundations established.

### Scope & Concrete Tasks
1. **Track 5B: Technical Debt Burn-Down (complete)**
   - Resolve the 13 `UNVERIFIED`, 2 `TODO`, and 47 `UNSURE` markers in GDScript using contract references, documented legacy behavior, and focused fixes.
   - Resolve all 168 `ORIG-BUG` markers, including the 49 hitbox midpoint sites. The [Track 5B inventory](track-5b-original-bug-inventory.md) records the resolution for each baseline location.
2. **Track 5A-1: Global State Governance (complete)**
   - `G` forwards legacy properties to `GameConfig`, `LevelState`, `SessionState`, and `EditorState`. The Tier 1 state test covers bidirectional access and legacy sentinels.
3. **Track 5A-2: Localization Tables (complete)**
   - Five offline JSON catalogs drive native Settings, Pause, and Guardabot. The classic numeric lookup remains compatible and Tier 1 checks every legacy string, catalog keys, fallback, and live panel updates.
4. **Track 5C: Incremental `_res` Migration**
   - The first three batches register 21 enemies, 23 blocks and items, and 16 gimmicks and hazards.
   - Continue migrating legacy editor objects in domain batches, retaining their spawn order and import aliases.
5. **Track 5D: Activate Theme and Powerup Extensions**
   - 5D-1 registers all 13 built-in themes and routes level audio, background setup, parallax, lighting, liquid, and player movement queries through the theme definitions.
   - 5D-2 registers legacy player forms and pilots data-driven masks, capabilities, attack dispatch, and damage downgrades in both player controllers.
   - Tier 1 exercises custom registrations through the same runtime and level codec paths used by built-in content.

### Parallel Workstreams
Maximum parallelism: individual contributors or AI agents can independently claim single `EntityDef` migrations, `ORIG-BUG` fixes, or `g.gd` domain splits with minimal merge conflicts.

---

## Multi-Contributor Parallelization & Ownership Matrix

| Area / Path | Primary Owner Stream | Safe to Run Concurrently With | Avoid Editing Simultaneously |
|---|---|---|---|
| `tools/` & `.github/` | Tooling / CI | Any `docs/`, `port/tests/` | `tools/gen_runtime.py` during directory moves |
| `port/gm/` | Runtime Core | `port/levels/`, `port/tests/` (new tests) | Other `port/gm/` subsystem extractions in P1 |
| `port/levels/` | Persistence | `port/gm/` (after P1), `port/registry/` | `obj_load_level.gd` / `obj_button_save_changes.gd` |
| `port/registry/` | Content Platform | `port/levels/`, `port/objects/enemies/` | `obj_editormanager.gd` UI wiring |
| `port/objects/<domain>/` | Feature Contributors | Any other `<domain>/` folder | Shared parent class in `port/objects/core/` |
| `port/objects/ui/` (`Control`) | UI / Android | `port/objects/enemies/`, `port/levels/` | `gm_input.gd` / `InputRouter` pointer hooks |
