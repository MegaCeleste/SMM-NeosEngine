# SMMNE Testing Strategy & CI Gates

> Status: Active
> Engine: Godot 4.7.2 (`--headless` for Tiers 0–2; OpenGL `gl_compatibility` for Tier 3)
> Related: [evolution-roadmap.md](evolution-roadmap.md) | [coding-standards.md](coding-standards.md)

SMMNE's headless test runner and CI use the same cumulative test tiers. The real
renderer and Android checks remain a separate platform tier.

---

## 1. The 4-Tier Test Pyramid

| Tier | Purpose | Included Suites (`port/tests/`) | Target Runtime | Run Trigger |
|---|---|---|---|---|
| **Tier 0: Static & Parse** | Catch syntax/type/boundary violations before running gameplay | `check_load.tscn` (all `objects/` + `scripts/`), `gdlint`, architectural boundary lint (no `A.obj_*`/`G.*` in `port/gm/` post-P1) | < 15 sec | Every local edit & every PR |
| **Tier 1: Fast Core Regression** | Verify deterministic runtime contracts, persistence, and core gameplay mechanics | `test_main.tscn`, `test_boot.tscn`, `test_level.tscn`, `test_boss_damage.tscn`, `test_output_layout.tscn`, `test_interpolation_logic.tscn`, `test_settings.tscn`, `test_settings_ui.tscn`, `test_level_codec.tscn`, `test_entity_registry.tscn`, player behavior checks, `test_native_ui.tscn` | Machine dependent | Every PR (required CI check) |
| **Tier 2: Full Headless Matrix** | Exhaustive smoke + behavioral coverage across all entities, styles, and editor flows | `test_player.tscn`, `test_items.tscn`, `test_enemies.tscn`, `test_bosses.tscn`, `test_specials.tscn`, `test_editor.tscn`, `test_editor_resources.tscn`, `test_batch10_flow.tscn`, `test_batch11.tscn`, `test_guardabot_capacity.tscn`, `test_guest.tscn`, `test_pause.tscn`, `test_end_screens.tscn`, `test_gb_detail.tscn` | 3–8 min | Merge to `main`, release tags, nightly, & P1–P4 phase sign-off |
| **Tier 3: Real Renderer & Platform** | Verify OpenGL pixels, shadows, shaders, display interpolation, and Android builds | `test_interpolation_render.tscn`, `test_render_output.tscn`, `shot_*.tscn` visual diffs, plus Android APK export & touch-control verification | Manual / GPU runner | Rendering/UI/Android changes & pre-release |

---

## 2. Unified Test Runner

Use Python 3.10 or newer and install the pinned lint dependency before running a tier:

```sh
python -m pip install -r tools/requirements-lint.txt
python tools/run_tests.py --tier 0
python tools/run_tests.py --tier 1
python tools/run_tests.py --tier 2
python tools/run_tests.py --suite test_enemies
```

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
- The runner imports resources on a fresh checkout. Pass `--import` after changing imported
  assets or to force a refresh. Each Godot process has an isolated user data directory.
- Each suite has a timeout. A nonzero exit code, script or parse error, failed load or
  assertion, or a shutdown leak fails the run. The runner prints per-suite timings and
  includes the relevant output when a check fails. Windows allows extra time for
  script loading in `check_load` and the core suites.
- Tier 2 runs up to four independent suites in parallel, including separate enemy
  group processes. The larger `other` group has a 15-minute timeout.
  The single-suite command runs all five groups across all four styles in one
  process with a 30-minute timeout.

### HD UI imports and input

Import SVGs under `port/ui/assets/` as Texture2D resources. Set SVG scale to at
least 2.0, enable mipmap generation, and commit the generated `.svg.import`
sidecars. The shared SVGs use scale 4.0. Tier 0 checks these settings with
`tools/check_hd_ui_imports.py`.

Tier 1 runs `test_hd_ui_shell` to verify room gating, safe-area layout, and pointer
routing through the actual viewport. Clicks and scrolls over buttons stay in the
native UI, and clicks in open areas reach the legacy tick.

### GDScript lint baseline

Tier 0 runs gdtoolkit's `gdlint` rules with the repository's 120-character line limit.
The checked-in `tools/gdscript_lint_baseline.json` records existing counts per file and
rule. The checker reuses results when source hashes match and checks changed and new
files against their allowances. Boundary allowances also identify the legacy reference
or callback. The checker enforces the `port/gm/` gameplay boundary on every run,
including files with matching hashes. New engine-managed ticks in `port/objects/`
also fail the check. Reduce baseline allowances as legacy violations are fixed.

Run the Tier 3 scenes with a graphical Godot process. The interpolation scene accepts a
style number from 0 to 3. Run the windowed output scene with `--resolution 768x432`
for its pixel assertion. Pass `-- fullscreen` to check the native desktop window
mode and rendered letterbox. Tier 1 also checks Android's wide fullscreen layout and
pointer mapping with simulated display dimensions.

For Android packaging, run `godot --headless --path port --export-pack Android openwe.pck`
and check that the pack contains `res://ui/` resources and excludes `res://tests/`.
With the matching Android templates and SDK configured, use
`godot --headless --path port --export-debug Android openwe.apk` for the device build.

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
   - Check source and short-key import parity, v1 round trips, retained subworld data, slopes and conveyors, and rejection of tampered or unsupported input.
5. **Editor & `EntityRegistry` Round-Trip (`test_entity_registry.tscn` and `test_editor.tscn`, P3)**:
   - Place pilots in the editor, check runtime properties in playtest, return to edit, save, reload, and play again. Verify legacy pilot aliases and a custom definition through the same registry paths.
   - Verify that the editor can save changes to an imported level without changing the original file. Guardabot suites cover mixed-format lists, capacity, v1 details, play, and deletion.
6. **Native `Control` UI & Input Routing (`port/tests/test_native_ui.gd`, P4)**:
   - Push viewport events to exercise Control hit testing, modal keyboard and pointer blocking, and multi-finger virtual keys. Exercise settings persistence, Guardabot formats, pause and resume, and registry property edits through playtest and v1 saving.
   - Run `python tools/run_tests.py --suite test_native_ui` for the native flow. The suite enables native UI and touch explicitly and uses the runner's isolated user directory.

---

## 4. Shutdown Leak & Hang Remediation (P0 Gate)

Headless suites that create runtime state exit through `GM._quit_for_test()`. It resets
instances and temporary mask surfaces, then stops audio and allows Godot's mixer and
scene tree to release pending playback and node references. The game uses the same audio
drain on normal shutdown. Scene tree ownership releases render viewports, and the
runtime frees its canvas item RIDs in the exit chain.

The enemy and item suites give Godot a frame between entity batches to drain queued
deletions. Each batch still advances its simulation by the existing manual tick counts.

---

## 5. GitHub Actions CI

The [CI workflow](../.github/workflows/ci.yml) runs Tier 0 and Tier 1 on every PR.
Tier 2 runs after those tiers pass on pushes to `master` or `main`, version tags,
nightly runs, and PRs with the `full-test` label. Both jobs use Ubuntu, a
checksum-verified Godot 4.7.2 binary, and an explicit resource import. The
setup action caches the verified engine and export template archive. Android
export verification belongs to the P4 platform job.

---

## 6. Pull Request Review Checklist

Every PR targeting `main` must confirm:
- [ ] **Scope & Layering**: No edits in `original/`; no gameplay logic leaked into `port/gm/`.
- [ ] **Coding Standards**: New code is English-first, statically typed, free of `.get("...")`/`.set("...")` on known classes, free of untyped `= null` fields and magic floats.
- [ ] **Tests**: `python tools/run_tests.py --tier 1` passes locally; Tier 2 and/or Tier 3 run when touching core runtime, rendering, editor, or broad entity behavior; new features/bugfixes include behavioral assertions.
- [ ] **Clean Exit**: Zero `SCRIPT ERROR`, `Parse Error`, or ObjectDB leak warnings in Godot output.
- [ ] **Docs Sync**: Architectural or contract changes update [architecture.md](architecture.md), [evolution-roadmap.md](evolution-roadmap.md), or [content-authoring.md](content-authoring.md) in the same PR.
- [ ] **Clean tree**: Keep generated conversion drafts, build output, and personal diagnostics out of the project tree. Use ignored `scratch/` to retain local artifacts. Clear `port/_draft/` after using the legacy conversion tools.
