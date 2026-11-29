# OpenWE Testing Strategy & CI Gates

> Status: Active
> Engine: Godot 4.7.2 (`--headless` for Tiers 0–2; OpenGL `gl_compatibility` for Tier 3)
> Related: [evolution-roadmap.md](evolution-roadmap.md) | [coding-standards.md](coding-standards.md)

OpenWE already has `40+` test, screenshot, and interactive playtest scripts in `port/tests/` (`4,483` lines total), including `224` deterministic runtime assertions in `test_main.tscn`. However, there is currently no unified master runner, many batch suites only check "no `SCRIPT ERROR`", and shutdown diagnostics (ObjectDB resource-leak messages and occasional `test_enemies` hang on exit) block clean automation.

This document defines the target **4-tier test pyramid**, the **unified runner (`tools/run_tests.py`)**, the **behavioral test upgrade plan**, and **GitHub Actions CI gates**.

---

## 1. The 4-Tier Test Pyramid

| Tier | Purpose | Included Suites (`port/tests/`) | Target Runtime | Run Trigger |
|---|---|---|---|---|
| **Tier 0: Static & Parse** | Catch syntax/type/boundary violations before running gameplay | `check_load.tscn` (all `objects/` + `scripts/`), `gdlint`, architectural boundary lint (no `A.obj_*`/`G.*` in `port/gm/` post-P1) | < 15 sec | Every local edit & every PR |
| **Tier 1: Fast Core Regression** | Verify deterministic runtime contracts, persistence, and core gameplay mechanics | `test_main.tscn`, `test_boot.tscn`, `test_level.tscn`, `test_boss_damage.tscn`, `test_output_layout.tscn`, `test_interpolation_logic.tscn`, `test_settings.tscn`, `test_settings_ui.tscn`, plus future `LevelCodecV1` & `LegacySweImporter` unit tests | < 60 sec | Every PR (required CI check) |
| **Tier 2: Full Headless Matrix** | Exhaustive smoke + behavioral coverage across all entities, styles, and editor flows | `test_player.tscn`, `test_items.tscn`, `test_enemies.tscn`, `test_bosses.tscn`, `test_specials.tscn`, `test_editor.tscn`, `test_editor_resources.tscn`, `test_batch10_flow.tscn`, `test_batch11.tscn`, `test_guardabot_capacity.tscn`, `test_guest.tscn`, `test_pause.tscn`, `test_end_screens.tscn`, `test_gb_detail.tscn` | 3–8 min | Merge to `main`, release tags, nightly, & P1–P4 phase sign-off |
| **Tier 3: Real Renderer & Platform** | Verify OpenGL pixels, shadows, shaders, display interpolation, and Android builds | `test_interpolation_render.tscn`, `test_render_output.tscn`, `shot_*.tscn` visual diffs, plus Android APK export & touch-control verification | Manual / GPU runner | Rendering/UI/Android changes & pre-release |

---

## 2. Unified Test Runner Blueprint (`tools/run_tests.py`)

Create `tools/run_tests.py` in Phase **P0** so contributors and CI execute the exact same pipeline locally and remotely:

- **Godot Binary Resolution**:
  1. `--godot <path>` CLI argument
  2. `GODOT_BIN` environment variable
  3. `godot` on `PATH`
  4. Windows fallback recorded during porting (`C:\!application\tools\Godot\Godot_v4.7.2-stable_win64.exe`)
- **Required CLI Surface**:
  - `python tools/run_tests.py --tier 0` — run `check_load.tscn` + static lints.
  - `python tools/run_tests.py --tier 1` — run Tier 0 + fast headless unit/core scenes.
  - `python tools/run_tests.py --tier 2` — run Tier 1 + full headless matrix (including per-group `test_enemies.tscn` invocations with bounded per-suite timeout).
  - `python tools/run_tests.py --suite test_level` — run a single named suite for fast iteration.
- **Pass/Fail Enforcement**:
  - Require process exit code `0`.
  - Scrape stdout/stderr and fail immediately if any `SCRIPT ERROR`, `Parse Error`, `LOAD-FAILED`, `FAIL [`, or `ERROR: Pages in use exist at exit` / ObjectDB leak warning appears (once P0 leak remediation is complete).
  - Print a clear per-suite timing and pass/fail summary table.

---

## 3. Upgrading Smoke Tests to Behavioral Assertions

Batch 3–7 suites (`test_player.tscn`, `test_items.tscn`, `test_enemies.tscn`, `test_specials.tscn`) primarily verify that variants run for N ticks without crashing or throwing `SCRIPT ERROR`. Before deep refactoring in P2–P4, prioritize upgrading six high-risk subsystems to **real state & behavioral assertions**:

1. **Collision & Physics Edge Cases (`test_main.tscn` expansion)**:
   - One-way platforms, slopes (`obj_slopeparent`), conveyor carry edges, and `GM.eq` float-epsilon transitions.
2. **Player Movement & Powerup State Machine (`test_player.tscn`)**:
   - Verify actual position/velocity/mask changes for jump, variable jump release, spin jump, ducking under low ceilings, swimming entry/exit, climbing, and damage/invincibility state transitions across SMB/SMB3/SMW/NSMBU.
3. **Entity Interactions (`test_items.tscn`, `test_enemies.tscn`, `test_specials.tscn`)**:
   - Assert outcomes: ?-block spawns mushroom/coin, Koopa stomp spawns shell and beach koopa, kicked shell defeats downstream enemy, P-Switch swaps coins/flipblocks, doors/pipes teleport Mario to target exit.
4. **Level Codec & Legacy `.swe` Round-Trip (`port/tests/test_level_codec.gd`, P3)**:
   - Verify lossless Schema v1 save → load; verify 3.5.1 and source `.swe` import parity, explicitly asserting that conveyors (`obj_cinta_*`) and slopes (`obj_slopes`) survive import → save v1 → reload intact.
5. **Editor & `EntityRegistry` Round-Trip (`test_editor.tscn` expansion, P3–P4)**:
   - Place entity with custom properties → enter playtest → verify spawned runtime state matches → exit playtest → save level → reload level → verify editor items restored accurately.
6. **Native `Control` UI & Input Routing (`port/tests/test_ui_input.gd`, P4)**:
   - Assert that clicking/tapping an open `Control` modal or settings panel updates UI state *without* triggering underlying GMS `_mouse_*` world placement, and verify Android virtual touch inputs drive `InputRouter` identically to keyboard checks.

---

## 4. Shutdown Leak & Hang Remediation (P0 Gate)

Current batch notes record two recurring exit-time diagnostics that must be eliminated in **P0** so CI can treat stderr leaks as hard failures:

1. **Audio & ObjectDB Shutdown Leaks**:
   - Ensure all active `AudioStreamPlayer` instances, cached `AudioStream` duplicates, `SubViewport`s (`MaskSurface`, `GMApplicationSurface`), and `RenderingServer` RIDs (`_prototype_*`, `_seg_pool`, `_sprite_shadow_pass`, `_ci_world`, `_ci_gui`, `_ci_app`) are stopped and freed deterministically in subsystem `dispose()` methods before scene tree teardown.
   - Ensure test harnesses call `GM._reset_for_test()` and await frame teardown cleanly without leaving orphaned nodes in `GMInstances`.
2. **`test_enemies.tscn` Full-Run Shutdown Hang**:
   - Profile why running all enemy groups back-to-back stalls during exit cleanup (likely accumulated active audio/instance nodes or unawaited cleanup across 2,000+ reset cycles). Fix root cause or split clean per-group reset inside `test_enemies.gd` / `tools/run_tests.py` so the full suite exits reliably with code `0`.

---

## 5. GitHub Actions CI Blueprint (`.github/workflows/ci.yml`)

```yaml
# Target CI workflow structure (implemented in P0)
name: CI
on:
  pull_request:
  push:
    branches: [main]

jobs:
  tier0-and-tier1:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: Setup Godot 4.7.2 Headless
        # Download official Godot 4.7.2 Linux x86_64 binary + export templates (cached)
      - name: Import Godot Resources
        run: godot --headless --path port --import --quit
      - name: Run Tier 0 + Tier 1 Tests & Lints
        run: python tools/run_tests.py --tier 1

  tier2-matrix:
    if: github.event_name == 'push' || contains(github.event.pull_request.labels.*.name, 'full-test')
    runs-on: ubuntu-latest
    needs: tier0-and-tier1
    steps:
      - uses: actions/checkout@v4
      # Setup cached Godot 4.7.2
      - name: Run Tier 2 Full Headless Matrix
        run: python tools/run_tests.py --tier 2
```

*(Note: Once P4 stabilizes Android UI/touch, add an `android-export-check` job running `godot --headless --path port --export-debug "Android"` on `main` / release PRs.)*

---

## 6. Pull Request Review Checklist

Every PR targeting `main` must confirm:
- [ ] **Scope & Layering**: No edits in `original/`; no gameplay logic leaked into `port/gm/`.
- [ ] **Coding Standards**: New code is English-first, statically typed, free of `.get("...")`/`.set("...")` on known classes, free of untyped `= null` fields and magic floats.
- [ ] **Tests**: `python tools/run_tests.py --tier 1` passes locally; Tier 2 and/or Tier 3 run when touching core runtime, rendering, editor, or broad entity behavior; new features/bugfixes include behavioral assertions.
- [ ] **Clean Exit**: Zero `SCRIPT ERROR`, `Parse Error`, or ObjectDB leak warnings in Godot output.
- [ ] **Docs Sync**: Architectural or contract changes update [architecture.md](architecture.md), [evolution-roadmap.md](evolution-roadmap.md), or [content-authoring.md](content-authoring.md) in the same PR.
