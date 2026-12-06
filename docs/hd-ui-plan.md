# SMMNE HD Vector UI Plan (SMM2 1:1 Visual Replication, Phases UI-0–UI-5)

> **Status**: Active (Phased Execution Plan)
> **Engine**: Godot 4.7.2 (`gl_compatibility` renderer)
> **Source Assets (User-Provided Local Directory)**: `C:\Working\GodotWE\textures\ui\` (copied incrementally per phase into `port/ui/assets/`)
> **Related**: [architecture.md](architecture.md) | [local-reset-plan.md](local-reset-plan.md) | [legacy-freeze-policy.md](legacy-freeze-policy.md) | [testing-and-ci.md](testing-and-ci.md)

---

## 1. Purpose & Context

SMMNE's gameplay simulation renders into a crisp `384×216` pixel-art viewport (`GMApplicationSurface`), while its native UI layer (`NativeUIShell` on `CanvasLayer 20`) runs at the full native window/device resolution. Currently, most menus, Coursebot visuals, and editor toolbars/wheels still draw legacy `384×216` pixel sprites, which appear blocky on modern 1080p/2K desktop displays and mobile screens.

Using the user-provided SVG UI asset library in `C:\Working\GodotWE\textures\ui\`, this plan replicates the Super Mario Maker 2 (SMM2) visual layout, hierarchy, and tactile animations 1:1 in native high-DPI Godot `Control` scenes across six incremental phases (**UI-0–UI-5**), without disturbing deterministic 60 Hz gameplay or breaking headless regression tests.

> [!NOTE]
> **Asset Licensing Responsibility**: Assets copied from `C:\Working\GodotWE\textures\ui\` into `port/ui/assets/` must comply with their original license or local-use terms if the repository or builds are distributed publicly.

---

## 2. Core Architectural Principles & Key Pitfalls

1. **High-Resolution Native Rendering (Never Downscale into `384×216`)**:
   - Gameplay tiles, actors, backgrounds, particles, and lighting stay inside `GMApplicationSurface` (`384×216`, `TEXTURE_FILTER_NEAREST`).
   - All HD SVG UI mounts as Godot native `Control` scenes on dedicated high-DPI layers:
     - `CanvasLayer 18` (`HdUiRoot`): persistent room UIs (Title/Intro/Main Menu overlays, Editor toolbars, Clapperboard, HD Category Wheel, and optional HD HUD elements).
     - `CanvasLayer 20` (`NativeUIShell`): modal panels and overlays (Coursebot Browser, Settings, Pause, Entity Inspector, HD Touch Controls).
2. **Global `NEAREST` Filter Pitfall (`port/project.godot` line 39)**:
   - `port/project.godot` sets `textures/canvas_textures/default_texture_filter=0` (`NEAREST`) globally for pixel art.
   - Every HD UI root control **MUST** explicitly set `texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS` (or `TEXTURE_FILTER_LINEAR`), and imported `.svg` files **MUST** use high `svg/scale` (e.g., `2.0`–`4.0` matching target 1080p/2K density) with mipmaps enabled so vector curves stay razor-sharp across resolutions and hover/press tween scales.
3. **Zero Regression for Headless Legacy Tests**:
   - Gate HD UI activation via `NativeUI.uses_native_ui()` (`GM.auto_tick or enabled_for_tests`).
   - Existing headless regression suites (`GM.auto_tick = false`) keep exercising legacy flows untouched, while live desktop/Android play and dedicated HD UI suites run the full HD SVG UI.
4. **Legacy Freeze & Thin Backend Bridge**:
   - Keep all new HD UI code under `port/ui/hd/` and copied assets under `port/ui/assets/`.
   - Drive existing typed state containers (`G.config`, `G.level`, `G.editor`, `G.session`), `LevelFiles`, `EditorLevelFiles`, `ThemeRegistry`, `EntityRegistry`, and `EditorPalettePages` via deterministic `GM.run_at_next_tick(...)` callbacks.
   - Hide overlapping legacy `384×216` UI objects only when HD UI is active for that room, preventing duplicate visuals and double clicks.
5. **Input Isolation**:
   - Interactive HD UI panels use `Control.MOUSE_FILTER_STOP`; open canvas areas use `Control.MOUSE_FILTER_IGNORE` so clicks on editor toolbars never bleed through to `EditorBrush`, while open-canvas placement, dragging, erasing, and entity inspection work identically.
6. **Parts Icons Hybrid Rule**:
   - `C:\Working\GodotWE\textures\ui\editor\parts\` only covers ~60 SMW sprites. Matching authentic SMM2 aesthetics, all frames, rings, cards, and panels use HD SVG, while item thumbnails inside quick-bar slots and wheel cards render existing 4-style pixel sprites (plus R1–R4 native registered entity sprites) with crisp `TEXTURE_FILTER_NEAREST`.
7. **Known Minor Asset Gaps**:
   - `left_panel/autoscroll/` only includes `none.svg` and `slow.svg` (medium/fast icons will be authored to match in UI-3).
   - Settings and Pause panels have no dedicated background SVGs in the source pack and will reuse `editor/window.svg`, `btn_square*.svg`, and `btn_close.svg`.

---

## 3. Target Layer Topology

```mermaid
flowchart TD
    subgraph L0["Layer 0: GMApplicationSurface (384x216, NEAREST)"]
        World["Deterministic Gameplay World\n(Tiles, Actors, Lighting, Particles)"]
    end

    subgraph L10["Layer 10: GMGui"]
        LegacyGui["Legacy GUI Fallback\n(Hidden per-room when HD UI is active)"]
    end

    subgraph L18["Layer 18: HdUiRoot (LINEAR_WITH_MIPMAPS)"]
        TitleMenu["Title / Intro / Main Menu (UI-1)"]
        EditorBars["Editor Left / Right / Top Bars + Clapperboard (UI-3)"]
        EditorWheel["Editor HD Vector Category Wheel (UI-4)"]
    end

    subgraph L20["Layer 20: NativeUIShell (LINEAR_WITH_MIPMAPS)"]
        Coursebot["HD Coursebot Level Browser (UI-2)"]
        Modals["Settings / Pause / Entity Inspector (UI-5)"]
        Touch["HD Touch Controls (UI-5)"]
    end

    World --> L10
    L10 --> L18
    L18 --> L20
```

---

## 4. Phase Overview

| Phase | Name | Primary Outcome | Est. Sessions | Prerequisites |
|---|---|---|---|---|
| **UI-0** | SVG Asset Pipeline, Hi-DPI Root & Shared Components | `HdUiRoot` (`CanvasLayer 18`), `HdSvgButton` / `HdNinePatch` helpers, SVG import preset (`svg/scale`, mipmaps), room-gating & legacy visibility bridge | 1 | None |
| **UI-1** | Title Screen, Intro & Main Menu 1:1 Replication | HD vector Logo, Clapperboard Start, Intro & Main Menu (`A.rm_intro`, `A.rm_title`) with multi-language assets (`*_zh.svg`) | 1–2 | UI-0 |
| **UI-2** | Coursebot Local Level Browser 1:1 Replication | Upgrade `NativeLevelBrowser` (`A.rm_guardabot` / modal) with animated Coursebot head, HD cards, action buttons, and localized tag stamps (`sheet_zh.png`) | 1–2 | UI-0 |
| **UI-3** | Editor Left/Right/Top Bars & Clapperboard Toggle | HD vector Left Panel (styles, 13 themes, day/night, time dial, autoscroll, water/lava/poison, meteorites, clear condition, trail), Right Panel (undo dog, eraser, rocket, save/load), Top Quick Bar, and Clapperboard | 2 | UI-0 |
| **UI-4** | Editor HD Vector Category Wheel | 1:1 `ring_7/8/10` + `sector_7/8/10` radial wheel integrated with `EditorPalettePages` and `EntityRegistry` dynamic pages | 1–2 | UI-3 |
| **UI-5** | HD Touch Controls, Modal Skinning & Gameplay HUD | Skin `TouchPlayControls` with `sm4j` SVGs, unify Settings/Pause/Inspector with `editor/window.svg` & `btn_square*.svg`, polish crisp gameplay HUD | 1–2 | UI-0 + UI-2 |

---

## 5. Detailed Phase Specifications

### Phase UI-0 — SVG Asset Pipeline, Hi-DPI Root & Shared Components

**Goal**: Establish the shared high-DPI rendering layer (`CanvasLayer 18`), SVG import conventions, reusable animated vector button/panel primitives, and clean room-level legacy-hiding hooks before migrating any individual screen.

#### Assets to Copy
- `C:\Working\GodotWE\textures\ui\btn_close.svg`, `btn_menu.svg`, `btn_mask_circular.svg`, `btn_mask_generic.svg`, `hover.svg` → `port/ui/assets/common/`

#### Changes
- **[NEW] `port/ui/hd/hd_ui_root.gd` + `.tscn`** (mounted as child of `NativeUI` or dedicated `CanvasLayer 18` autoload/sibling):
  - Explicitly sets `texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS` on its root `Control`.
  - Watches `GM.room` and `NativeUI.uses_native_ui()` to mount/unmount the active room's HD overlay (`A.rm_intro`, `A.rm_title`, `A.rm_editor`, `A.rm_guardabot_play`).
  - Respects `DisplayServer.get_display_cutouts()` safe-area margins for Android devices.
- **[NEW] `port/ui/hd/components/hd_svg_button.gd`**:
  - Reusable `TextureButton` / `Control` wrapper supporting normal/hover/pressed/disabled SVG textures, hover ring (`hover.svg`), subtle scale-bounce tween, click/hover SFX (`A.snd_select_tile`, `A.snd_pass_carditems`), and `MOUSE_FILTER_STOP`.
- **[NEW] `port/ui/hd/hd_asset_import_check.gd`** (or editor/CI helper):
  - Enforces `.import` defaults for `port/ui/assets/**/*.svg` (`svg/scale >= 2.0` or `4.0`, mipmaps/linear filter compatible).
- **[NEW] `port/tests/test_hd_ui_shell.gd` + `.tscn`** (Tier 1):
  - Verifies `HdUiRoot` initializes cleanly, sets `LINEAR_WITH_MIPMAPS`, stays inactive when `uses_native_ui()` is false, and consumes pointer events on buttons without leaking to `GM.mouse_*`.

#### Acceptance Criteria
- `python tools/run_tests.py --tier 0` and `--tier 1` pass.
- Android `.pck` export includes `res://ui/assets/common/`.

---

### Phase UI-1 — Title Screen, Intro & Main Menu 1:1 Replication

**Goal**: Replicate the SMM2-style Title Clapperboard, Intro, and Main Menu screens (`A.rm_intro`, `A.rm_title`) in crisp vector SVG with full localization support.

#### Assets to Copy
- `C:\Working\GodotWE\textures\ui\logo\*` → `port/ui/assets/logo/`
- `C:\Working\GodotWE\textures\ui\title\*` → `port/ui/assets/title/`
- `C:\Working\GodotWE\textures\ui\intro\*` → `port/ui/assets/intro/`
- `C:\Working\GodotWE\textures\ui\main_menu\*` → `port/ui/assets/main_menu/`

#### Changes
- **[NEW] `port/ui/hd/screens/hd_title_screen.gd` + `.tscn`**:
  - Renders the vector modular logo (`super_*.svg`, `world_engine_*.svg`, individual letter SVGs), animated `clapperboard.svg` / `clapperboard_top.svg`, and localized `start_btn*.svg` (selecting `start_btn_zh.svg` when `G.config.locale` is Chinese, etc.).
- **[NEW] `port/ui/hd/screens/hd_main_menu.gd` + `.tscn`**:
  - Renders localized `title*.svg` (`title_zh.svg`, etc.), the 4 primary mode cards (`btn_editor*.svg`, `btn_coursebot*.svg`, `btn_endless*.svg`, `btn_online*.svg` with pressed states), and bottom mini-buttons (`btn_mini_settings.svg`, `btn_mini_help.svg`, `btn_mini_disclaimer.svg`, `btn_mini_title.svg`, `btn_mini_logout.svg`, `btn_profile.svg`).
  - Bridges actions cleanly via `GM.run_at_next_tick(...)` to open `A.rm_editor`, `NativeUI.show_library()`, `NativeUI.show_settings()`, or existing offline stubs.
- **[MODIFY] Legacy title/intro visibility guard** (minimal hook in `obj_play_screen.gd`, `obj_editor_screen.gd`, `obj_title_controller.gd`, etc.):
  - Suppress legacy `384×216` button drawing and mouse handling when `HdUiRoot` is active for `A.rm_intro` / `A.rm_title`.

#### Acceptance Criteria
- Tier 1 test verifies `HdUiRoot` mounts Title/Main Menu, triggers Editor / Coursebot / Settings transitions, and refreshes localized SVGs on `GameConfig.language_changed`.
- Manual visual check against SMM2 reference screenshots (desktop 16:9 + Android safe area).

---

### Phase UI-2 — Coursebot Local Level Browser 1:1 Replication

**Goal**: Upgrade `NativeLevelBrowser` (`NativeUIShell` Layer 20) into a 1:1 Coursebot experience with animated robot head, vector course cards, and localized tag stamps.

#### Assets to Copy
- `C:\Working\GodotWE\textures\ui\coursebot\*` (including `head/*` and `tag_stamps/*`) → `port/ui/assets/coursebot/`

#### Changes
- **[NEW] `port/ui/hd/components/hd_coursebot_head.gd`**:
  - Animates `body.svg`, `cover.svg`, `eye.svg`, `shine.svg` + `shine_mask.svg`, and `speaker.svg` (idle blink/shine and confirmation reaction).
- **[MODIFY] `port/ui/native_level_browser.gd` + `.tscn` (or split helper `port/ui/hd/screens/hd_coursebot_browser.gd`)**:
  - Replaces plain `ItemList` + generic `Button` rows with `background.svg`, `window.svg`, `window_background.svg`, scrollable grid of `card.svg` course cards, `play.svg`, `edit.svg`, `delete.svg`, `export.svg`, `tag.svg`, `clear_condition.svg`, and `user.svg`.
  - Maps level `meta.tags` to localized tag stamps (`tag_stamps/sheet_zh.png`, `sheet.png`, etc., via existing `.tres` regions).
  - Preserves all existing `LevelFiles` read/write/delete, `.swe` read-only badge, and `test_native_ui.gd` test hooks.

#### Acceptance Criteria
- `test_native_ui` and `test_guardabot_capacity` / `test_gb_detail` pass under Tier 1 & Tier 2.
- Manual visual check confirms Coursebot head animation, card selection, play/edit/delete flows, and Chinese tag stamps render crisply.

---

### Phase UI-3 — Editor Left/Right/Top Bars & Clapperboard Playtest Toggle

**Goal**: Replace all legacy `384×216` editor outer bars, course-settings popouts, and the playtest clapperboard with crisp HD vector panels while preserving 100% of existing editor mechanics.

#### Assets to Copy
- `C:\Working\GodotWE\textures\ui\editor\*.svg` → `port/ui/assets/editor/`
- `C:\Working\GodotWE\textures\ui\editor\clapperboard\*` → `port/ui/assets/editor/clapperboard/`
- `C:\Working\GodotWE\textures\ui\editor\left_panel\*` → `port/ui/assets/editor/left_panel/`
- `C:\Working\GodotWE\textures\ui\editor\right_panel\*` → `port/ui/assets/editor/right_panel/`
- `C:\Working\GodotWE\textures\ui\editor\popout\*` → `port/ui/assets/editor/popout/`
- `C:\Working\GodotWE\textures\ui\editor\top_panel\*.svg` → `port/ui/assets/editor/top_panel/`

#### Changes
- **[NEW] `port/ui/hd/editor/hd_editor_overlay.gd` + `.tscn`** (mounted on `HdUiRoot` during `A.rm_editor`):
  - **Left Panel (`left_panel.svg`)**: Game style selector (`smb.svg`, `smb3.svg`, `smw.svg`, `nsmbu.svg`, `sm3dw.svg`), 13 theme cards (`theme_cards/short/*.svg` & `long/*.png`), day/night toggle, time-limit popout using `time/button_digits/*.svg` & `panel_digits/*.svg`, autoscroll selector (`none.svg`, `slow.svg`, plus authored matching medium/fast SVGs), liquid level (`btn_water_level.svg`, `btn_lava_level.svg`, `btn_poison_level.svg`), meteorites, clear condition, trail, and music toggle.
  - **Right Panel**: Undo Dog (`btn_dog.svg`), Eraser (`btn_eraser*.svg` + `erase_bg.svg` tint when active), Rocket reset (`btn_rocket.svg`), Coursebot save/load/open (`coursebot/*.svg`).
  - **Top Quick Bar**: 12 `btn_card*.svg` + `card_top.svg` slots synced with `obj_card_item` / `G.select_resource` / `G.editor.selected_entity_id`; slot icons render pixel sprites (`TEXTURE_FILTER_NEAREST`) inside crisp SVG frames (`TEXTURE_FILTER_LINEAR_WITH_MIPMAPS`). Includes `btn_palette.svg`, `btn_objects*.svg`, and `btn_sounds*.svg`.
  - **Clapperboard Playtest Toggle**: Bottom-left `clapperboard/play.svg`, `edit.svg`, `top.svg` with clap animation triggering `EditorPlaytestToggle` (`obj_creator_jugar_editar`) on the next deterministic tick; slides/hides toolbars smoothly during playtest just like SMM2.
- **[MODIFY] Legacy editor HUD visibility guards** (`obj_panel_left.gd`, `obj_card_item.gd`, `obj_expand_panels*.gd`, `obj_creator_jugar_editar.gd`, `obj_editormanager.gd` draw):
  - When `HdUiRoot` editor overlay is active, suppress legacy pixel HUD drawing and legacy HUD mouse hits while keeping `EditorBrush` canvas placement, `RegisteredEditorMarker` dragging, and `NativeEntityInspector` clicking fully operational.

#### Acceptance Criteria
- Tier 1 + Tier 2 (`test_editor`, `test_editor_resources`, `test_modern_content`, `test_native_ui`) pass.
- Manual check verifies style switching, all 13 themes, day/night toggle, time edit, undo, erase, save/load, and playtest clapperboard animation.

---

### Phase UI-4 — Editor HD Vector Category Wheel

**Goal**: Replicate the SMM2 radial category wheel in crisp HD vector SVG using `ring_7/8/10.svg` and `sector_7/8/10.svg`, directly wired to `EditorPalettePages` and `EntityRegistry`.

#### Assets to Copy
- `C:\Working\GodotWE\textures\ui\editor\top_panel\palette\*` → `port/ui/assets/editor/top_panel/palette/`

#### Changes
- **[NEW] `port/ui/hd/editor/hd_category_wheel.gd` + `.tscn`**:
  - Replaces legacy `obj_panel_circle` / `obj_card_circle` / `obj_header` / `obj_next_before` visuals when `HdUiRoot` is active.
  - Dynamically selects `ring_7.svg` / `ring_8.svg` / `ring_10.svg` and matching `sector_*.svg` highlight wedges based on slot count (`8` slots for dynamic `EditorPalettePages` pages; `7` or `10` where legacy pages use those layouts).
  - Draws 4 category tabs (`category_terrain.svg`, `category_items.svg`, `category_enemies.svg`, `category_gizmos.svg`), `next.svg` page arrows, and crisp pixel thumbnails (`TEXTURE_FILTER_NEAREST`) inside each `item.svg` slot—automatically surfacing all new R1–R4 `EntityDef` items.
  - Clicking a wheel item pushes it into the HD Top Quick Bar and sets `G.select_resource` / `G.editor.selected_entity_id` identically to Phase R3.

#### Acceptance Criteria
- Tier 1 (`test_modern_content`, `test_native_ui`) and Tier 2 (`test_editor`) pass.
- Manual check confirms radial hover highlight, page flipping, category jumping, and placing both legacy and new `RegisteredEditorMarker` entities from the HD wheel.

---

### Phase UI-5 — HD Touch Controls, Modal Panel Skinning & Gameplay HUD Polish

**Goal**: Complete visual consistency across the entire application by skinning mobile touch controls, Settings/Pause/Inspector modals, and gameplay HUD elements.

#### Assets to Copy
- `C:\Working\GodotWE\textures\ui\controls\sm4j\*` → `port/ui/assets/controls/sm4j/`
- `C:\Working\GodotWE\textures\ui\hud\*` → `port/ui/assets/hud/`

#### Changes
- **[MODIFY] `port/ui/touch_play_controls.gd`**:
  - Upgrade action buttons (`Run`, `Jump`, `Spin`, `Pause`) to use `sm4j/*.svg` textures with pressed states and clean directional pad styling while preserving multi-touch index tracking and `InputRouter` bindings.
- **[MODIFY] `port/ui/native_panel.gd`, `native_settings_panel.gd`, `native_pause_panel.gd`, `native_entity_inspector.gd`**:
  - Skin shared `NativePanel` frames, close buttons, and action buttons with `editor/window.svg` (9-patch), `btn_close.svg`, and `btn_square*.svg` for a unified SMM2 aesthetic.
- **[NEW] `port/ui/hd/hud/hd_gameplay_hud.gd` + `.tscn`** (optional crisp HUD overlay during playtest / Guardabot play):
  - Displays crisp score/coin/timer/clear-condition indicators on `HdUiRoot` synchronized with `G.session` / `LevelManager` without altering `384×216` gameplay rendering.

#### Acceptance Criteria
- `python tools/run_tests.py --tier 0`, `--tier 1`, and `--tier 2` pass.
- `godot --headless --path port --export-pack Android openwe.pck` succeeds and includes `res://ui/assets/`.
- Manual check on desktop (windowed/fullscreen) and simulated Android safe-area touch mode.

---

## 6. Verification Plan & Per-Session Handoff Prompts

### Standard Verification Commands
- **Every phase**:
  ```powershell
  python tools/run_tests.py --tier 0
  python tools/run_tests.py --tier 1
  ```
- **After UI-3, UI-4, and UI-5**:
  ```powershell
  python tools/run_tests.py --tier 2
  godot --headless --path port --export-pack Android openwe.pck
  ```

### Per-Session Handoff Prompts
- **Phase UI-0**: `"Follow docs/hd-ui-plan.md to execute Phase UI-0 (SVG Asset Pipeline, Hi-DPI Root & Shared Components), then verify with Tier 0 and Tier 1."`
- **Phase UI-1**: `"Follow docs/hd-ui-plan.md to execute Phase UI-1 (Title Screen, Intro & Main Menu 1:1 Replication), then verify with Tier 1."`
- **Phase UI-2**: `"Follow docs/hd-ui-plan.md to execute Phase UI-2 (Coursebot Local Level Browser 1:1 Replication), then verify with Tier 1."`
- **Phase UI-3**: `"Follow docs/hd-ui-plan.md to execute Phase UI-3 (Editor Left/Right/Top Bars & Clapperboard Toggle), then verify with Tier 1 and Tier 2."`
- **Phase UI-4**: `"Follow docs/hd-ui-plan.md to execute Phase UI-4 (Editor HD Vector Category Wheel), then verify with Tier 1 and Tier 2."`
- **Phase UI-5**: `"Follow docs/hd-ui-plan.md to execute Phase UI-5 (HD Touch Controls, Modal Skinning & Gameplay HUD Polish), then verify with Tier 1, Tier 2, and Android pack export."`
