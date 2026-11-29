# OpenWE Content Authoring Guide

> Status: Active
> Audience: Contributors adding new enemies, blocks, items, gimmicks, decorations, or preparing future themes/powerups.
> Related: [architecture.md](architecture.md) | [evolution-roadmap.md](evolution-roadmap.md) | [coding-standards.md](coding-standards.md)

This guide defines how new gameplay content is added cleanly—first covering the **target data-driven workflow (Phase P3+)** and then the **transitional rules (Pre-P3)** so contributions today do not create future refactoring debt.

---

## 1. Golden Rules for Content PRs

1. **Never touch `port/gm/` to add an entity.** Do not add class names to `_RIGID_DRAW_OWNERS` or add `object_index == A.obj_*` checks inside the compatibility/runtime core.
2. **Do not grow legacy monoliths.** Do not add new `if instance_exists(...)` blocks to `scr_edit_to_play.gd`, `obj_load_level.gd`, `obj_button_save_changes.gd`, or `obj_editormanager.gd` outside the designated registry/transition adapter.
3. **Reuse core base classes.** Extend the domain parent (`PhysicsActor`, `EnemyBase`, `BlockBase`, `HoldableBase`, etc.) so gravity, solid/slope collisions, deactivation, and shadow/presentation metadata work out of the box.
4. **Ship a behavioral test.** Every new entity PR must include at least one automated test verifying real interaction (movement, stomp/damage, block hit, or editor round-trip)—not just `check_load` compilation.
5. **Design for both Desktop and Android.** Never bind entity interactions solely to right-click or hover-only tooltips that cannot be triggered via touch in the editor.

---

## 2. Target Workflow (Post-P3 `EntityRegistry`)

Once Phase P3 lands `EntityRegistry` and `LevelCodecV1`, adding a new placeable entity (enemy, block, gimmick, item, or decoration) requires **four self-contained steps**:

### Step 1: Define the `EntityDef` Descriptor

Create a declarative `EntityDef` entry (e.g., `port/registry/entities/koopa_spike.tres` or a typed registration module) specifying editor metadata, editable inspector properties, and runtime behavior in one place:

```gdscript
# Example conceptual EntityDef registration (post-P3)
static func build_def() -> EntityDef:
	var def := EntityDef.new()
	def.id = &"openwe:spike_koopa"
	def.category = EntityDef.Category.ENEMIES
	def.display_name = "Spike Koopa"
	def.editor_sprite = A.spr_SMW_koopa # or dedicated Texture2D
	def.spawn_offset = Vector2(0.0, 0.0)
	def.runtime_script = preload("res://objects/enemies/spike_koopa.gd")
	def.presentation_mode = GMClass.PresentationMode.RIGID_ACTOR
	def.casts_shadow = true
	def.editable_props = [
		EntityPropDef.bool_prop(&"wings", "Wings", false),
		EntityPropDef.enum_prop(&"direction", "Direction", [-1, 1], -1),
	]
	return def
```

Because `EntityRegistry` drives the editor palette, inspector, playtest spawner, and `LevelCodecV1` JSON serializer automatically:
- No `obj_*_res` wrapper class is needed.
- No edits to `scr_edit_to_play.gd`, `obj_load_level.gd`, or `obj_button_save_changes.gd` are needed.

### Step 2: Implement the Typed Runtime Script

Place the script under the appropriate domain folder (e.g., `port/objects/enemies/spike_koopa.gd`) and write strictly typed GDScript following [coding-standards.md](coding-standards.md):

```gdscript
class_name SpikeKoopa
extends EnemyBase

@export var wings: bool = false
@export var direction: int = -1

func _create() -> void:
	super._create()
	sprite_index = A.spr_SMW_koopa
	hspeed = 0.5 * float(direction)

func _step() -> void:
	update_swimming_state()
	apply_enemy_separation()
	apply_horizontal_collision()
	apply_vertical_collision()
	if hspeed > 0.0:
		direction = 1
	elif hspeed < 0.0:
		direction = -1

func on_stomped(player: PlayerBase) -> void:
	player.bounce_from_stomp(self)
	if wings:
		wings = false
		return
	spawn_defeated_effect()
	instance_destroy()
```

**Key Authoring Rules**:
- Declare every configurable property explicitly as a typed variable (`bool`, `int`, `float`, `StringName`)—never untyped `= null`.
- Use `GM.eq(a, b)` when comparing accumulated fractional velocities (`hspeed`, `vspeed`) against float thresholds (per GML epsilon semantics).
- Do not override Godot's `_process` or `_physics_process`; stay inside `_create`, `_step`, `_step_begin`, `_step_end`, `_gm_draw`, etc.
- If implementing custom `_gm_draw()`, ensure all draw coordinates are relative to `(x, y)` if using `PresentationMode.RIGID_ACTOR`; otherwise mark `PresentationMode.TICK_ONLY` or `VIEW_ANCHORED`.

### Step 3: Register Assets & Collision Masks

- Place raw textures/audio in `port/assets/` following existing naming conventions (`spr_<style>_<name>.png`, `snd_<name>.ogg`).
- Verify sprite origin (`xo`, `yo`), bounding box (`bl`, `bt`, `br`, `bb`), and collision mask type:
  - Prefer `COL_AABB` (rectangle) for simple enemies/blocks.
  - Use `COL_PRECISE` only when slope or irregular pixel hitboxes are genuinely required (see `tools/gen_masks.py`).
- Verify `cull_r` and sprite shadow behavior if the entity uses custom drawing.

### Step 4: Add Behavioral Tests

Add a focused test under `port/tests/` (see [testing-and-ci.md](testing-and-ci.md)) covering:
1. Spawning via `EntityRegistry` with custom `props` (e.g., `wings = true`, `direction = 1`).
2. Core gameplay interaction (e.g., player stomps winged enemy → wings stripped; second stomp → defeated; player bounces).
3. Schema v1 save → load round-trip preserving `id` and `props`.

---

## 3. Transitional Workflow (Pre-P3)

Until Phase P3 (`EntityRegistry` + `LevelCodecV1`) is complete, follow these guardrails when prototyping or adding content:

1. **No `gm.gd` Edits**: If an entity needs smooth display interpolation or shadow exclusion, configure it via `GMClass` metadata / gameplay adapter (available after P1), **never** by editing `_RIGID_DRAW_OWNERS` in `gm.gd`.
2. **Isolate New Code**: Write the runtime entity in clean, statically typed GDScript in its own file; keep any unavoidable glue into `scr_edit_to_play.gd` or legacy `_res` objects to a 1–3 line adapter call with `# TODO(P3): migrate to EntityRegistry`.
3. **Avoid `scr.gd` & `g.gd` Bloat**: Put helper functions in a domain script (`class_name FooHelpers`) rather than adding global functions to `scr.gd` or flat fields to `g.gd`.
4. **Use Named Methods Internally**: Even if a legacy parent invokes `_user_0` / `_user_1`, implement the logic in a clean named method (`func _handle_stomp() -> void`) and delegate `_user_1()` to it.

---

## 4. Reserved Extension Points (Future Phases)

The architecture reserves clean seams for two major future content types (out of scope for Phase 1 `EntityRegistry`, targeted for P5+):

- **New Themes / Biomes (`ThemeDef`)**:
  - Do not hardcode new biome names into `scr_bg_*` or `obj_levelmanager.gd` switch chains.
  - Future themes will define background layers, parallax speeds, tileset sprite sets, liquid types (water/lava/poison), night-mode lighting parameters, and music tracks inside a `ThemeDef` resource.
- **New Player Powerups (`PowerupDef`)**:
  - Do not add branches directly inside the `2,660`-line `obj_mario.gd` / `2,307`-line `obj_marioU.gd` step monoliths.
  - After P4 modularizes player components, new powerups will plug into a `PowerupDef` descriptor (hitbox mask, sprite table, and modular ability component hooks for ground/air/swim actions).

---

## 5. Content PR Self-Check

- [ ] No changes inside `original/`, and no gameplay references inside `port/gm/`.
- [ ] All scripts strictly typed; zero `.get("...")` / `.set("...")` or untyped `= null` fields in new code.
- [ ] Presentation mode and sprite shadow behavior explicitly configured and visually checked.
- [ ] Behavioral test added and passing under `python tools/run_tests.py --tier 1` (and Tier 3 OpenGL check if custom draw is used).
- [ ] Works with both keyboard/mouse and Android touch controls.
