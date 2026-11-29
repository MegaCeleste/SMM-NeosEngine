# OpenWE Coding & Readability Standards

> Status: Active
> Applies to: All new code, refactored modules, tests, tools, documentation, and PRs.
> Related: [architecture.md](architecture.md) | [evolution-roadmap.md](evolution-roadmap.md) | [content-authoring.md](content-authoring.md)

These standards guide OpenWE's transition from a 1:1 GameMaker port into a clean, statically typed, English-first Godot 4.7.2 codebase built for international open-source collaboration.

---

## 1. Language & Documentation Policy

- **English Everywhere for New Work**: All newly written code, `class_name` declarations, variable/method names, inline comments, docstrings, documentation, commit messages, and pull request descriptions MUST be written in clear, concise **English**.
- **Commit Messages**: Follow Conventional Commits (`feat:`, `fix:`, `refactor:`, `test:`, `docs:`, `chore:`), e.g., `refactor(gm): extract AudioManager from GM inheritance chain`.
- **Legacy Multilingual Identifiers**: Existing ported files contain Spanish/Italian names (`apariencia`, `paracaidas`, `modo_noche`, `velocidad`, `fallow_mario`) and `# from objects/.../*.gml` provenance headers. Do **not** randomly rename a legacy field in one file without migrating all `GM.with_list()` callers and `EntityRegistry` mappings (see Section 4).

---

## 2. GDScript 4 Static Typing Rules

Every new `.gd` file and every newly added/refactored function must satisfy Godot 4 strict static typing:

1. **Explicit Type Annotations Required**:
   - Declare types on all member variables, local variables, parameters, and return types (`func take_damage(amount: int) -> bool:`).
   - Do not leave untyped `var foo = null` placeholders in new code (the legacy codebase currently has `545` such declarations to simulate `variable_instance_exists`). Use typed fields with explicit sentinel values, typed nullable references (`var target: EnemyBase = null`), or explicit state enums.
2. **Ban New Dynamic String Lookups**:
   - Never add `.get("field_name")` or `.set("field_name", val)` on known object classes in new code (existing codebase has `442` `.get()` and `329` `.set()` calls).
   - Access typed properties and methods on `class_name` types instead. When migrating legacy callers, cast or accept the typed base class (`var enemy := inst as EnemyBase`).
3. **Ban Raw Floats for Booleans & Magic Numbers**:
   - In new code, use `bool` (`true`/`false`), never `0.0` / `1.0`.
   - Use `enum` or named `const` values instead of raw numeric constants (`GameStyle.SMW` instead of `2.0`, `Powerup.LINK` instead of `-85.0`).
   - Note: When maintaining *legacy* GML-derived arithmetic, remember GML used `float` for division (`/`). Keep explicit `float` casts where division precision matters, and use `int` for indices, enums, and counters.
4. **No `gm_shell.gd` Reliance**:
   - Never rely on `gm_shell.gd` silent `0.0` default reads or dynamic property swallowing for new features. Every gameplay property must be explicitly declared on its owning class.

---

## 3. Architectural Boundaries (Hard Rules)

1. **Zero Gameplay Imports in `port/gm/`**:
   - The compatibility/runtime layer (`port/gm/`) MUST NOT reference `A.obj_*`, `A.rm_*`, `G.*`, or specific gameplay classes (`obj_mario`, `obj_levelmanager`, etc.).
   - Never append to `_RIGID_DRAW_OWNERS` or add `object_index == A.obj_*` branches inside `port/gm/`. Use declarative presentation metadata on `GMObject` / `EntityDef` instead.
2. **Never Bypass the Deterministic Tick**:
   - Gameplay actors (`GMObject` subclasses) MUST NOT implement Godot's `_process()`, `_physics_process()`, or `Timer` / `AnimatedSprite2D` auto-playback. All gameplay simulation runs inside `GM`'s 60 Hz deterministic tick.
   - Native Godot `Control` UI scenes on the UI `CanvasLayer` *may* use Godot signals and `Control` input/layout callbacks, provided they respect `InputRouter` blocking rules.
3. **Avoid New `GM.other` Stack Juggling & Numeric `_user_n` Calls**:
   - New modules must pass explicit typed parameters (`attacker: PlayerBase`) instead of mutating `GM.other` or calling opaque `event_user(n)` / `_user_n()`.
   - When subclassing legacy parents (`obj_physicsparent`, `obj_enemyparent`, `obj_blockparent`, `obj_holdparent`), prefer calling documented wrapper methods once available (e.g., `apply_horizontal_collision()` instead of `_user_3()`), or clearly comment any required legacy `_user_n()` override.
4. **Do Not Expand `scr.gd` or `g.gd`**:
   - Do not add new standalone functions to `port/scripts/scr.gd` or new flat variables to `port/globals/g.gd`. Place new utilities in domain modules and new state in typed state containers (`GameConfig`, `LevelState`, `SessionState`, `EditorState`).

---

## 4. Legacy Coexistence & Boy Scout Rules

When modifying an untouched legacy file in `port/objects/` or `port/scripts/`:

- **Do not break implicit `with` / `GM.other` contracts**: Before renaming any legacy variable (`wings`, `paracaidas`, `direct`, `key`), grep the entire `port/` tree for `.get("...")`, `.set("...")`, `with_list`, and `scr_edit_to_play.gd` / `obj_load_level.gd` references.
- **Opportunistic Cleanup (Boy Scout Rule)**: When fixing a bug or editing a legacy method, clean up local mechanical noise in that block:
  - Replace `Scr.__view_get(self, (int(2) << int(0)), 0.0)` with named view/camera helpers.
  - Collapse redundant double parentheses `((...))` and break 300+ character boolean conditions into named local `var` booleans or helper predicates.
  - Cache repeated `GM.instance_find(A.obj_*, 0)` lookups in a typed local variable.
  - Replace bare `G.apariencia == ...` magic numbers with `Scr.SMB` / `Scr.SMB3` / `Scr.SMW` / `Scr.NSMBU` (or typed enums post-P2).
- **Document `_user_n` Methods at Base Classes**: Every legacy `_user_n()` implementation on a core parent class must carry a concise docstring explaining its contract, expected `GM.other` state (if any), and whether subclasses call `super()`.

---

## 5. Formatting, Complexity & Static Analysis

- **Indentation & Style**: Follow standard GDScript conventions (tabs for indentation, `snake_case` for functions/variables/files, `PascalCase` for classes/enums/nodes, `UPPER_SNAKE_CASE` for constants).
- **Line Length & Function Size**:
  - Keep new lines `<= 120` characters.
  - Keep new functions focused (`<= 50` lines preferred; use early returns instead of deep nesting).
  - Keep new files modular (`<= 400` lines soft target). Do not grow hotspot monoliths (`obj_mario.gd`, `obj_editormanager.gd`, `obj_levelmanager.gd`); extract new helpers/components instead.
- **Comments**: Explain *why* (invariants, edge cases, order dependencies), not *what*. Remove dead commented-out GML leftovers when touching a block.
- **Automated Checks**: All PRs must pass `check_load` (zero Godot parse/compile errors) and `gdlint` rules enforced in CI (see [testing-and-ci.md](testing-and-ci.md)).

---

## 6. Technical Debt Markers Policy

The legacy port contains explicit inline markers (`168` `ORIG-BUG`, `325` `PORT`, `47` `UNSURE`, `29` `UNVERIFIED`). Follow these rules going forward:

| Tag | Legacy Meaning | New Policy |
|---|---|---|
| `# ORIG-BUG:` | Original GMS bug faithfully copied during porting | **No longer frozen.** Clear logic bugs (dead code, typo variables, wrong targets, bbox self/other mixups, save asymmetries) SHOULD be fixed when touched—**provided you add a minimal behavioral regression test** proving the fix and preserving intended classic gameplay feel. Delete the tag once fixed; if an original quirk is intentionally kept as canon gameplay, rewrite the comment to explain the mechanic and remove `ORIG-BUG`. |
| `# UNSURE:` | Ambiguous GML intent | Resolve using [architecture.md](architecture.md) runtime contracts or gameplay tests, then remove the tag. Never introduce new `# UNSURE:` comments. |
| `# PORT:` | Intentional divergence from original GML | Keep only for non-obvious behavior deviations that affect compatibility (e.g., `.swe` auto-tiling); remove historical batch tags when code is refactored into native design. |
| `# UNVERIFIED:` | Unchecked against Windows GMS runner | Superseded by OpenWE's Deterministic Runtime Contract in [architecture.md](architecture.md). Do not add new `# UNVERIFIED:` tags; convert remaining ones to contract references (`# Contract: RC-04`). |
| `# TODO:` | Actionable follow-up | Must include a phase or issue reference (`# TODO(P3): migrate to EntityRegistry`). Unowned `# TODO:` comments are forbidden in new PRs. |
