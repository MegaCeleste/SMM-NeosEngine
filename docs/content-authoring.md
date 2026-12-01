# OpenWE Content Authoring Guide

> Status: Active
> Audience: Contributors adding new enemies, blocks, items, gimmicks, decorations, or preparing future themes/powerups.
> Related: [architecture.md](architecture.md) | [evolution-roadmap.md](evolution-roadmap.md) | [coding-standards.md](coding-standards.md)

This guide defines how new gameplay content is added cleanly—first covering the **P3 registry workflow** and then the **transitional rules for unmigrated content** so contributions today do not create future refactoring debt.

---

## 1. Golden Rules for Content PRs

1. **Never touch `port/gm/` to add an entity.** Do not add class names to `_RIGID_DRAW_OWNERS` or add `object_index == A.obj_*` checks inside the compatibility/runtime core.
2. **Do not grow legacy monoliths.** Do not add new `if instance_exists(...)` blocks to `scr_edit_to_play.gd`, `obj_load_level.gd`, `obj_button_save_changes.gd`, or `obj_editormanager.gd` outside the designated registry/transition adapter.
3. **Reuse core base classes.** Extend the domain parent (`PhysicsActor`, `EnemyBase`, `BlockBase`, `HoldableBase`, etc.) so gravity, solid/slope collisions, deactivation, and shadow/presentation metadata work out of the box.
4. **Ship a behavioral test.** Every new entity PR must include at least one automated test verifying real interaction (movement, stomp/damage, block hit, or editor round-trip)—not just `check_load` compilation.
5. **Design for both Desktop and Android.** Never bind entity interactions solely to right-click or hover-only tooltips that cannot be triggered via touch in the editor.

---

## 2. Registered Entities

P3 registers the Green Koopa, Question Block, and Conveyor in
[pilot_entities.gd](../port/registry/pilot_entities.gd). The registry handles their
identity, property normalization, level I/O, and runtime creation. Existing editor
objects and palette tools supply the editor interactions during the transition.

### 1. Define the Runtime Actor

Create a typed gameplay script in the appropriate domain. This example uses a
minimal actor to demonstrate the registry contract.

```gdscript
class_name WeightMarker
extends GMObject

var strength: float = 1.0
```

Keep actor events on the deterministic runtime. Use a domain parent such as
`EnemyBase` or `BlockBase` when the gameplay needs the parent's physics,
collision handling, or interaction behavior.

### 2. Define and Register the Entity

Subclass `EntityDef` to bind properties to the gameplay actor. Set
`runtime_object_id` for an existing GM object, or set `runtime_script` for a
script registered by the spawner. Set `runtime_parent_id` if the script needs
legacy parent-object queries.

```gdscript
class_name WeightMarkerDef
extends EntityDef


func _init() -> void:
	id = &"openwe:weight_marker"
	category = Category.GIMMICKS
	display_name = "Weight Marker"
	editor_sprite = A.spr_cinta_res
	runtime_script = WeightMarker
	spawn_offset = Vector2(8.0, 0.0)
	casts_shadow = false
	editable_props = [EntityPropDef.float_prop(&"strength", "Strength", 1.0, 0.0, 4.0)]


func apply_runtime_props(inst: GMObject, props: Dictionary) -> void:
	var marker: WeightMarker = inst as WeightMarker
	marker.strength = props["strength"]
```

Register the descriptor once during gameplay bootstrap with
`EntityRegistry.register(WeightMarkerDef.new())` and check for `OK`.
`EntityRegistry.serialize(&"openwe:weight_marker", position, props)`
creates a v1 entity record. `EntityRegistry.spawn_for_play()` applies the
offset, creates the actor, and applies normalized properties after its create event.

### 3. Bind Editor and Import Properties

For an entity placed through the current editor, set `legacy_editor_object`
to its object name. The object must descend from `obj_parent_resource`.
The existing palette controls still select the editor object. Override
`read_editor_props()` and `apply_editor_props()` when the editor object
owns typed property fields. Call the base methods to retain extension
properties. Set `legacy_object_name` to an existing runtime name for class
metadata and import lookup where applicable.

`EntityPropDef.bool_prop()`, `int_prop()`, `float_prop()`, and
`enum_prop()` define defaults and legal values. Supply the optional final
alias argument when the source file used a different key, as with
`parachute` and `paracaidas`. Each descriptor can choose a variant runtime
object by overriding `select_runtime_object()`. The Question Block uses
this for its multi-coin variant.

The save buttons, editor loader, and play conversion already call the
registry. Use the generic path for new objects. The three existing
pilots keep their original play conversion positions to preserve creation order.

### 4. Verify the Entity

Add coverage for non-default properties through the editor, playtest,
return to editing, v1 save, reload, and another playtest. If a legacy alias
exists, verify import also resolves the canonical ID and props. For visible
actors, check collision masks, the sprite origin, and whether the presentation
mode is suitable for the actor's draw code on desktop and Android.

---

## 3. Transitional Workflow for Unmigrated Entities

Use these guardrails when maintaining existing content before its P5 migration:

1. **Configure Presentation in Gameplay**: Set interpolation and shadow policy through the gameplay adapter or a descriptor.
2. **Keep Legacy Bindings Local**: Use typed code in the owning object and use the registered workflow for new entities.
3. **Avoid `scr.gd` & `g.gd` Bloat**: Put helper functions in a domain script (`class_name FooHelpers`) rather than adding global functions to `scr.gd` or flat fields to `g.gd`.
4. **Use Named Methods Internally**: Even if a legacy parent invokes `_user_0` / `_user_1`, implement the logic in a clean named method (`func _handle_stomp() -> void`) and delegate `_user_1()` to it.

---

## 4. Theme and Powerup Extensions

### Register a Theme

1. Create a `ThemeDef` with a unique lowercase ID and add it to `port/registry/themes/default_themes.gd`, or call `ThemeRegistry.register(definition)` during initialization before decoding levels. Use `aliases` only for accepted historical spellings.
2. Assign `music`, `night_music`, and `editor_music` selectors that accept a `GMObject` owner and return an audio asset ID. A shared selector may choose by style and mode. Set the optional ambience asset IDs to play a separate loop during gameplay.
3. Set `background` to a callback accepting a `GMObject` owner and an imported-editor flag. Set parallax factors by layer index, using `-1.0` to skip a layer. Describe liquid type and optional surface sprites per game style, full-room swimming, night movement flags, and overlay opacity on the definition.
4. Use the canonical ID in `settings.theme`. V1 accepts registered aliases and writes the canonical ID. The legacy bridge falls back to `ground` for unknown values. Use `legacy_tileset` to inherit a built-in terrain sprite set. Custom callbacks own background animation by default.

### Register a Powerup

1. Create a `PowerupDef` with a unique lowercase ID and finite legacy code. Add it to `port/registry/powerups/default_powerups.gd` or call `PowerupRegistry.register(definition)` before the player enters the form.
2. Select classic and NSMBU standing masks and their crouch sprite IDs. Configure brick breaking, crouching, and holding on the definition. Style and input gates still control when those actions are available.
3. Set `downgrade_code` to a registered target. The default transformation uses the existing power-down alarm sequence. Set `downgrade_sprite` when the transition needs a specific asset. Reserve the Link, SMB2, and cap damage modes for forms that use those special transitions.
4. Assign an optional `attack_hook(player: PlayerBase) -> bool`. Returning `true` consumes the regular attack action at its existing input alarm. Set up style-specific animation and pickup assets when authoring a playable form.

Run Tier 1 after registration changes. The registry suites exercise all built-in IDs and an independently registered theme and transformation.

---

## 5. Content PR Self-Check

- [ ] No changes inside `original/`, and no gameplay references inside `port/gm/`.
- [ ] All scripts strictly typed; zero `.get("...")` / `.set("...")` or untyped `= null` fields in new code.
- [ ] Presentation mode and sprite shadow behavior explicitly configured and visually checked.
- [ ] Behavioral test added and passing under `python tools/run_tests.py --tier 1` (and Tier 3 OpenGL check if custom draw is used).
- [ ] Works with both keyboard/mouse and Android touch controls.
