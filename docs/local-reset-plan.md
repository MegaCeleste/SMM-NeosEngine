# SMMNE Local Reset & Legacy Freeze Plan (Phases R0–R5)

> **Status**: Active (Phased Execution Plan)
> **Engine**: Godot 4.7.2 (`gl_compatibility` renderer)
> **Related**: [architecture.md](architecture.md) | [evolution-roadmap.md](evolution-roadmap.md) | [content-authoring.md](content-authoring.md) | [coding-standards.md](coding-standards.md) | [testing-and-ci.md](testing-and-ci.md)

---

## 1. Purpose & Rationale

SMMNE has completed its GameMaker Studio to Godot 4.7.2 port and established a modular `port/gm/` runtime, plain-text JSON Schema v1 levels, `EntityRegistry` / `ThemeRegistry` / `PowerupRegistry`, and a 4-tier automated test suite. However, **purely manual (non-AI) content authoring** still hits four practical bottlenecks:

1. **No enforced boundary between modern and legacy code**: `tools/gen_runtime.py` requires every script under `port/objects/` to exist in `tables/asset_names.json`, and legacy lint allowances obscure new technical debt.
2. **No native asset registration API**: Adding new multi-frame sprites, precise alpha collision masks, or audio still requires editing `port/tables/*.json` and regenerating tables.
3. **Editor placement depends on legacy `obj_*_res` scripts**: New `EntityDef` entries without a `legacy_editor_object` cannot be selected, previewed, placed, dragged, erased, inspected, or round-tripped cleanly in JSON v1.
4. **Legacy gameplay contracts leak into new actors**: Inheriting directly from `EnemyBase` or `BlockBase` exposes `_user_0`–`_user_15`, `GM.other`, Spanish/Italian field names, float booleans, and `EditorPlaytest.activate_actors()` hard overrides.

Rather than a high-risk big-bang rewrite—which would discard deterministic 60 Hz platforming physics, 170+ existing classic entities, and `.swe` / JSON v1 compatibility—this plan applies **Local Reset + Legacy Freeze**:

- **Freeze** the 787 legacy object scripts, 240 legacy helper scripts, and `port/tables/` as a stable compatibility core (bug fixes only; no new feature growth).
- **Reset** only the human-facing content pipeline (`port/content/`, asset registration, generic editor placeholder, native palette, and typed modern base classes) across five small, independently verifiable phases (**R0–R4**) plus an optional on-demand phase (**R5**).

---

## 2. Target Topology

```mermaid
flowchart LR
    subgraph Modern["Modern Content Zone (Pure Godot / English / Typed)"]
        Assets["port/content/assets/\nNative PNG / OGG / WAV"]
        Base["port/content/base/\nModernActor / ModernEnemy\nModernBlock / ModernGimmick / ModernItem"]
        Defs["port/content/{enemies,blocks,items,gimmicks,themes,powerups}/\nHuman-Authored Content"]
        Palette["Existing Editor Wheel + NativeEntityInspector\nDynamic Category Pages via EditorPalettePages"]
    end

    subgraph Bridge["Thin Bridge Layer (Built in R1–R3)"]
        AssetReg["AssetRegistry\nDynamic Sprite / Mask / Sound Registration"]
        EntReg["EntityRegistry\nEntityDef + RegisteredEditorMarker"]
        LevelIO["LevelCodecV1 + LevelSceneRecords"]
    end

    subgraph Frozen["Frozen Legacy Zone (Bug Fixes Only)"]
        LegacyObj["port/objects/ (787 legacy objects)\nport/scripts/ (240 legacy scripts)\nport/tables/"]
        Runtime["port/gm/ (Deterministic 60Hz Runtime)"]
    end

    Assets --> AssetReg
    Defs --> Base
    Defs --> EntReg
    Palette --> EntReg
    Base --> Runtime
    Base -.compatible collision hierarchy.-> LegacyObj
    EntReg --> LevelIO
    AssetReg --> Runtime
    LegacyObj --> Runtime
```

---

## 3. Confirmed Decisions

The following UX/scope decisions are locked in:

1. **Phase R3 Editor Catalog — Reuse & Dynamically Extend the Existing Category Wheel**:
   - Keep the existing in-editor category wheel (`obj_panel_expand`, `obj_panel_circle`, `obj_card_circle`, `obj_next_before`, `obj_header`, and the top `obj_card_item` quick bar) as-is visually and ergonomically—**do not build a separate duplicate Godot `Control` palette window**.
   - Instead, insert a small `EditorPalettePages` adapter so newly registered `EntityDef` items (without `legacy_editor_object`) automatically append dynamic 8-slot pages inside their matching category (Terrain/Blocks, Items, Enemies/Bosses, Gimmicks/Decorations) without editing the 965-line legacy wheel or `spr_cards_*` atlases.
2. **Phase R4 Canary Sample Entity — Test Fixture & Copy-Paste Template Only**:
   - Place the end-to-end sample entity under `port/tests/` so it validates the full pipeline and serves as a copy-paste template for manual authoring without appearing in the production editor catalog.

---

## 4. Phase Overview

| Phase | Name | Primary Outcome | Est. Sessions | Prerequisites |
|---|---|---|---|---|
| **R0** | Legacy Freeze Line & Modern Zone Guardrails | `port/content/` root, `docs/legacy-freeze-policy.md`, strict `lint_gdscript.py` rules, `check_load.gd` scan | 1 | None |
| **R1** | Native Asset Dynamic Registration Pipeline | `GM.register_sprite()` / `GM.register_sound()`, `AssetRegistry`, runtime alpha bit-mask builder | 1 | R0 |
| **R2** | Generic Editor Placeholder (`RegisteredEditorMarker`) | Zero-`_res` entity placement, drag/erase, inspector editing, playtest spawn/cleanup, JSON v1 round-trip | 1 | R1 |
| **R3** | Dynamic Category Wheel Integration | `EditorPalettePages` adapter appending dynamic 8-slot pages to existing category wheel, custom sprite cards, cursor preview & placement | 1 | R2 |
| **R4** | Modern Content Base Library & E2E Canary | `port/content/base/` typed classes, playtest activation hook fix, `port/tests/` canary template & docs update | 1–2 | R1 + R2 (+ R3) |
| **R5** | *(On-Demand)* Player Consolidation & Legacy `_res` Burn-Down | Merge `obj_mario.gd` / `obj_marioU.gd` shared state machine; incrementally migrate remaining ~110 `_res` entities | Multi-session | R4 |

---

## 5. Detailed Phase Specifications

### Phase R0 — Legacy Freeze Line & Modern Zone Guardrails

**Goal**: Physically isolate modern content from legacy GMS artifacts and enforce zero-tolerance static rules before writing new gameplay code.

#### Changes
- **[NEW] `docs/legacy-freeze-policy.md`**:
  - **Frozen Zone** (`port/objects/`, `port/scripts/`, `port/tables/`): Allowed only for clear bug fixes, minimal bridge hooks, or `EntityRegistry` migrations. Adding new gameplay entities, `*_res.gd` files, or `scr.gd` helper functions is prohibited.
  - **Controlled Bridge Zone** (`port/gm/`, `port/registry/`, `port/levels/`, `port/ui/`, `port/gameplay/`): Hosts generic runtime/registry/UI infrastructure only; must never hardcode new specific entity IDs.
  - **Modern Content Zone** (`port/content/`): Placed outside `port/objects/` so `tools/gen_runtime.py` (which enforces that every `.gd` under `port/objects/` exists in `tables/asset_names.json`) does not block new native scripts.
- **[MODIFY] `port/tests/check_load.gd`**:
  - Include `"res://content"` (when the directory exists) in the recursive script compilation check.
- **[MODIFY] `tools/lint_gdscript.py`**:
  - Add zero-baseline-exemption boundary rules for `port/content/`:
    - Ban `_process`, `_physics_process`, `Timer.new()`, and `AnimatedSprite2D.new()`.
    - Ban direct `_user_\d+`, `event_user(`, and `GM.other` references outside `port/content/base/` adapter classes.
    - Ban legacy flat `G.<field>` globals (require `G.config`, `G.level`, `G.session`, `G.editor`) and untyped `var x = null` declarations.
  - Guard `port/objects/` and `port/scripts/` against adding new unregistered `.gd` files outside the baseline.

#### Acceptance Criteria
- `python tools/run_tests.py --tier 0` exits `0`.
- An intentional rule violation placed temporarily in `port/content/` is caught and rejected by `tools/lint_gdscript.py`.

---

### Phase R1 — Native Asset Dynamic Registration Pipeline (Sprite & Audio)

**Goal**: Allow new content to register `.png` sprite sheets (single-frame or multi-frame, with optional precise alpha masks) and `.ogg` / `.wav` / `.mp3` audio directly from `res://content/assets/` at runtime without touching `port/tables/*.json`.

#### Changes
- **[MODIFY] `port/gm/gm_sprite.gd`**:
  - Add `var texture_path: String = ""`; update `texture()` to load `texture_path` first when non-empty before falling back to `"res://assets/sprites/%s.png" % name`.
  - Add `static func build_precise_masks(img: Image, frames: int, width: int, height: int, bl: int, bt: int, br: int, bb: int, alpha_tolerance: int = 0) -> Array[PackedByteArray]` to pack bitmasks directly from `Image` alpha channels without `masks.bin`.
- **[MODIFY] `port/gm/gm_compatibility.gd` & `port/gm/audio_manager.gd` & `port/gm/gm.gd`**:
  - Add idempotent `register_sprite(...) -> int` and `register_sound(...) -> int` on `GMCompatibility`, forwarded via thin compatibility methods on `GM`. Re-registering an existing name returns the existing ID (safe across test resets).
  - Normalize `"res://"` prefixes in `AudioManager._stream_for()`.
  - Ensure `DynamicSprites.dispose()` only frees `__dynamic_*` captures and `RuntimeLoop.reset_for_test()` preserves statically registered custom sprites and sounds.
- **[NEW] `port/registry/asset_registry.gd`**:
  - Typed public API for content authors:
    - `AssetRegistry.register_sprite_sheet(id: StringName, texture_path: String, frames: int = 1, origin: Vector2 = Vector2.ZERO, bbox: Rect2i = Rect2i(), fps: float = 10.0, precise_mask: bool = false) -> int`
    - `AssetRegistry.register_sound(id: StringName, audio_path: String, volume: float = 1.0) -> int`
    - `AssetRegistry.sprite_id(id: StringName) -> int` / `AssetRegistry.sound_id(id: StringName) -> int`
- **[NEW] `port/tests/test_native_assets.gd` + `.tscn`** (registered in Tier 1 of `tools/run_tests.py`).

#### Acceptance Criteria
- `python tools/run_tests.py --tier 1` passes, verifying multi-frame sprite metrics, precise mask hit/miss queries, audio registration/playback, and registration idempotency.
- `godot --headless --path port --export-pack Android openwe.pck` includes `res://content/assets/` resources cleanly.

---

### Phase R2 — Generic Editor Placeholder Entity (`RegisteredEditorMarker`)

**Goal**: Enable any new `EntityDef` without a `legacy_editor_object` to be placed, dragged, erased, inspected, playtested, and saved/reloaded in JSON v1 via a single shared placeholder object.

#### Changes
- **[NEW] `port/registry/registered_editor_marker.gd`**:
  - Extends `res://objects/ui/obj_parent_resource.gd` and is registered once as `"smmne:editor_marker"` with parent `A.obj_parent_resource`, inheriting editor grid alignment, overlap checks, drag-move, and eraser deletion.
  - Holds `var entity_id: StringName = &""`, configures `sprite_index` and `EntityDef.EDITOR_PROPS` via `configure(definition, props)`, and delegates `_gm_draw()` to `definition.draw_editor_preview(self)` (with default sprite fallback).
- **[MODIFY] `port/registry/entity_registry.gd` & `port/registry/entity_def.gd`**:
  - Add `editor_marker_object_id() -> int` and `by_editor_instance(inst: GMObject) -> EntityDef`.
  - Extend `spawn_remaining_editor_entities()` to hide each `RegisteredEditorMarker`, call `spawn_for_play()`, tag runtime instances with `PLAYTEST_INSTANCE`, and restore marker visibility in `cleanup_playtest()`.
  - Add optional `draw_editor_preview(inst: GMObject) -> void` hook on `EntityDef`.
- **[MODIFY] `port/levels/level_scene_records.gd` & `port/levels/legacy_level_data.gd`**:
  - Save `RegisteredEditorMarker` records cleanly as canonical `{ "id", "x", "y", "props" }` without legacy Spanish fields.
  - Load v1 entities that have no `legacy_editor_object` into `RegisteredEditorMarker` instances; retain unknown `smmne:*` IDs safely in `EditorLevelFiles._unplaced`.
- **[MODIFY] `port/objects/editor/components/editor_brush.gd`, `port/ui/native_ui_shell.gd`, `port/ui/native_entity_inspector.gd`, & `port/registry/entity_prop_def.gd`**:
  - Resolve clicked editor instances via `EntityRegistry.by_editor_instance()`.
  - Add optional `option_labels: PackedStringArray` for human-readable enum dropdowns and `Kind.STRING` support in `NativeEntityInspector`.
- **[NEW] `port/tests/test_generic_editor_entity.gd` + `.tscn`** (registered in Tier 1).

#### Acceptance Criteria
- `python tools/run_tests.py --tier 1` and `--tier 2` pass with zero regressions and zero ObjectDB/RID leaks.
- A zero-`_res` test entity completes placement → inspector edit → playtest → return to editor → save `.smmne.json` → clear → reload round-trip.

---

### Phase R3 — Dynamic Category Wheel Integration

**Goal**: Make any newly registered `EntityDef` (without a `legacy_editor_object`) automatically appear inside the existing editor category wheel and top quick-bar—requiring zero edits to `obj_panel_circle.gd`'s legacy pages or `spr_cards_*` sprite atlases, while keeping the exact existing UI and paging experience.

#### Changes
- **[MODIFY] `port/globals/editor_state.gd`**:
  - Add `var selected_entity_id: StringName = &""` and `signal selected_entity_changed(entity_id: StringName)`; clear it automatically when selecting legacy cards, clearing the brush, or activating the eraser.
- **[NEW] `port/objects/editor/components/editor_palette_pages.gd`** (`class_name EditorPalettePages`):
  - Maps the 4 existing editor headers (`0` Terrain/Blocks, `1` Items, `2` Enemies/Bosses, `3` Gimmicks/Decorations) to an ordered page list:
    - Preserves all 14 built-in legacy pages in order (dispatching to existing `obj_panel_circle._user_0`–`_user_13`).
    - Appends dynamic 8-slot pages (using the existing `spr_panel_circle` 8-slot layout and `spr_circle_mask_1..8`) at the end of each matching category whenever custom `EntityDef` entries without `legacy_editor_object` are registered.
  - Exposes `total_pages() -> int`, `header_start_page(header_index: int) -> int`, `header_for_page(page_1based: int) -> int`, and `populate_circle(circle: GMObject, page_1based: int) -> void`.
- **[MODIFY] `port/objects/editor/obj_panel_circle.gd`, `port/objects/editor/obj_card_circle.gd`, `port/objects/ui/obj_next_before.gd`, `port/objects/editor/obj_card_item.gd`, & category header jump buttons (`obj_btn_header_1..4`)**:
  - Replace hardcoded `14.0` page limits and fixed header-jump page numbers with `EditorPalettePages.total_pages()` / `header_start_page()`.
  - Add optional `var custom_entity_id: StringName = &""` and `var custom_sprite: int = -1` on `obj_card_circle` and `obj_card_item` (plus center preview sprite override on `obj_panel_circle`):
    - When `custom_entity_id` is non-empty, draw `custom_sprite` frame 0 directly instead of indexing `spr_cards_*`.
    - Clicking a custom `obj_card_circle` shifts it into the top `obj_card_item` bar just like legacy items (preserving `custom_entity_id` and `custom_sprite`) and sets `G.editor.selected_entity_id = custom_entity_id` and `G.select_resource = EntityRegistry.editor_marker_object_id()`.
    - Clicking a custom `obj_card_item` restores `G.editor.selected_entity_id` and marker selection; clicking a legacy `obj_card_item` clears `G.editor.selected_entity_id`.
- **[MODIFY] `port/objects/editor/obj_cursor.gd`, `port/objects/editor/components/editor_brush.gd`, & `port/objects/editor/obj_creation_preview.gd`**:
  - Show `EntityDef.editor_sprite` in `obj_creation_preview` when `G.editor.selected_entity_id` is active, and call `marker.configure(def)` in `obj_cursor._user_1()` upon placement.

#### Acceptance Criteria
- Tier 1 tests verify: with zero custom entities registered, wheel page count stays `14` and all legacy header jumps are unchanged; with custom entities registered in a category, dynamic pages appear in that category, clicking a dynamic wheel card updates the top quick bar, and clicking the canvas places a configured `RegisteredEditorMarker`.
- Manual desktop & Android check confirms wheel paging, icon rendering, quick-bar switching, placement, and inspector editing all feel native to the existing editor.

---

### Phase R4 — Modern Content Base Library (`port/content/base/`) & End-to-End Canary

**Goal**: Hide all remaining legacy event protocols (`_user_n`, `GM.other`, Spanish fields, float booleans) behind typed English base classes and prove the complete manual authoring workflow end-to-end.

#### Changes
- **[NEW] `port/content/base/`**:
  - `modern_actor.gd` (`class_name ModernActor extends GMObject`): `velocity: Vector2`, `facing: int`, `game_style()`, `is_night_mode()`, `current_theme()`, `play_sound()`, `set_modern_sprite()`, `schedule_timer()`, and clean lifecycle hooks (`_on_spawn()`, `_on_tick()`, `_on_draw()`, `_on_destroy()`).
  - `modern_enemy.gd` (`class_name ModernEnemy extends EnemyBase`): typed `turns_at_ledges`, `StompBehavior` enum, `step_standard_physics()`, `_on_stomped(player: PlayerBase)`, and `_on_defeated(source: GMObject)` (captures `GM.other` internally).
  - `modern_block.gd` (`class_name ModernBlock extends BlockBase`): `_on_bumped(from_above: bool, actor: GMObject)` and `_on_shattered()`.
  - `modern_gimmick.gd` (`class_name ModernGimmick extends ModernActor`) and `modern_item.gd` (`class_name ModernItem extends "res://objects/core/obj_powerupparent.gd"`).
- **[MODIFY] `port/objects/editor/components/editor_playtest.gd`**:
  - In `activate_actors()`, check `if inst.has_method(&"_on_playtest_activate"):` and delegate instead of unconditionally overwriting `image_speed = 0.15` and `alarm[10] = 1.0` on all `A.obj_enemyparent` instances.
- **[NEW] `port/content/content_bootstrap.gd` & [MODIFY] `port/gameplay/gameplay_bootstrap.gd`**:
  - Call `ContentBootstrap.register_all()` at startup so all modern assets and entities register in one clean entry point.
- **[NEW] End-to-End Canary Fixture (`port/tests/`) + [MODIFY] `docs/content-authoring.md`**:
  - Build one complete test-only canary entity under `port/tests/` (PNG sprite sheet + sound + `ModernEnemy`/`ModernBlock` script + `EntityDef` + behavioral test) with **zero edits** to `port/objects/`, `port/scripts/`, or `port/tables/*.json`. It is registered only inside its test suite so it never appears in the production editor catalog, while serving as a copy-paste template for human authors.
  - Document the finalized 4-step manual authoring workflow in `docs/content-authoring.md`.

#### Acceptance Criteria
- `python tools/run_tests.py --tier 0`, `--tier 1`, and `--tier 2` all pass.
- Manual editor → playtest → save `.smmne.json` → reload verification passes for the canary entity.

---

### Phase R5 — *(On-Demand)* Player Controller Consolidation & Legacy `_res` Burn-Down

Execute only when major player-movement/complex-powerup expansion or further legacy cleanup becomes a priority:

1. **R5-A (Player State Machine Consolidation)**: Unify `port/objects/player/obj_mario.gd` (2,390 lines) and `port/objects/player/obj_marioU.gd` (2,155 lines) behind a single shared state machine parameterized by style profiles.
2. **R5-B (Remaining `_res` Migration)**: Incrementally migrate the remaining ~110 legacy `_res` objects into `EntityRegistry` so their properties are editable via `NativeEntityInspector` and stored canonically in JSON v1.

#### Implementation

- `PlayerBase` owns the shared controller. The NSMBU object selects the NSMBU profile and retains its existing object ID. The profiles share event routing, landing and side collisions, bounce initialization, and drawing. They retain distinct movement rules, abilities, and animation choices.
- `LegacyPlacementEntities` assigns canonical IDs to 104 legacy placements. Saved entity properties use typed registry bindings, and door pairs use canonical IDs in the JSON v1 `links` array. Existing `.swe` and JSON v1 aliases resolve through the same definitions.
- Legacy objects still own ordered playtest conversion and geometry editing on the canvas. The inspector opens after a stationary click or tap, allowing the canvas to handle drags. Door exits and pipe endpoints remain part of their corresponding placement.

---

## 6. Verification Checklist (Every Phase)

- **Tier 0** (after every edit): `python tools/run_tests.py --tier 0`
- **Tier 1** (at end of every phase): `python tools/run_tests.py --tier 1`
- **Tier 2** (at R2 and R4 milestones): `python tools/run_tests.py --tier 2`
- **Android Pack Check** (at R1 and R3): `godot --headless --path port --export-pack Android openwe.pck`

---

## 7. Per-Session Handoff Prompts

Use these prompts when starting a new conversation for each phase:

- **Phase R0**: `"Follow docs/local-reset-plan.md to execute Phase R0 (Legacy Freeze Line & Modern Zone Guardrails), then verify with Tier 0."`
- **Phase R1**: `"Follow docs/local-reset-plan.md to execute Phase R1 (Native Asset Dynamic Registration Pipeline), then verify with Tier 0, Tier 1, and Android pack export."`
- **Phase R2**: `"Follow docs/local-reset-plan.md to execute Phase R2 (Generic Editor Placeholder RegisteredEditorMarker & JSON v1 round-trip), then verify with Tier 1 and Tier 2."`
- **Phase R3**: `"Follow docs/local-reset-plan.md to execute Phase R3 (Dynamic Category Wheel Integration & cursor placement), then verify with Tier 1."`
- **Phase R4**: `"Follow docs/local-reset-plan.md to execute Phase R4 (Modern Content Base Library & E2E Canary), then verify with Tier 0, Tier 1, and Tier 2."`
