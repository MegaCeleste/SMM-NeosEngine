# SMMNE Content Authoring Guide

> Status: Active
> Audience: Contributors adding new enemies, blocks, items, gimmicks, decorations, or preparing future themes/powerups.
> Related: [architecture.md](architecture.md) | [evolution-roadmap.md](evolution-roadmap.md) | [coding-standards.md](coding-standards.md)

This guide covers native content authoring and maintenance of existing legacy entities.

---

## 1. Golden Rules for Content PRs

1. **Never touch `port/gm/` to add an entity.** Do not add class names to `_RIGID_DRAW_OWNERS` or add `object_index == A.obj_*` checks inside the compatibility/runtime core.
2. **Do not grow legacy monoliths.** Do not add new `if instance_exists(...)` blocks to `scr_edit_to_play.gd`, `obj_load_level.gd`, `obj_button_save_changes.gd`, or `obj_editormanager.gd` outside the designated registry/transition adapter.
3. **Use the modern base library.** Choose the actor that provides the gameplay and collision behavior the entity needs.
4. **Ship a behavioral test.** Every new entity PR must include at least one automated test verifying real interaction (movement, stomp/damage, block hit, or editor round-trip)—not just `check_load` compilation.
5. **Design for both Desktop and Android.** Never bind entity interactions solely to right-click or hover-only tooltips that cannot be triggered via touch in the editor.

---

## 2. Author a Native Entity in Four Steps

The test-only [Canary fixture](../port/tests/fixtures/modern_content/) contains
a complete enemy script, definition, two-frame PNG strip, and WAV sound to copy.
Use an ID in your own namespace for shipped content.

### 1. Add and Register the Assets

Place PNG sprite sheets and WAV, OGG, or MP3 audio under `port/content/assets/`.
Place frames left to right at equal widths. Import the files in Godot before
running the project. In the content module's registration function, call
`AssetRegistry.register_sprite_sheet()` with the frame count, origin in pixels,
bounds relative to each frame, and frames per second. An empty `Rect2i()` uses
the whole frame. Enable `precise_mask` to derive each frame's collision mask
from its alpha channel. Use `AssetRegistry.register_sound()` for the audio.
Check both returned IDs before registering the entity. A negative ID indicates
failed asset registration.

### 2. Implement the Actor

Choose a base from [port/content/base](../port/content/base/) and place the
script in a matching content directory such as `port/content/enemies/`.

| Base | Hooks and behavior |
| --- | --- |
| `ModernActor` / `ModernGimmick` | Spawn, tick, draw, destroy, and timer hooks. `velocity` is in pixels per logic tick. `schedule_timer(ticks)` replaces the pending timer and calls `_on_timer()` after the requested ticks. |
| `ModernEnemy` | Classic movement and collision, with optional ledge turns. Override `_on_stomped(player)` or `_on_defeated(source)`. The default normal stomp defeats the enemy. Call `super._on_tick()` once to retain standard movement when adding custom tick logic. |
| `ModernBlock` | Classic solid block behavior and native sprite drawing. Override `_on_bumped(from_above, actor)` or `_on_shattered()` for custom responses. |
| `ModernItem` | Classic item movement and a typed `_on_player_contact(player)` hook. Override the hook to implement the pickup effect and decide when to remove the item. |

The deterministic runtime drives the hooks. `ModernActor` and
`ModernGimmick` expose `game_style()`, `is_night_mode()`, `current_theme()`,
`set_modern_sprite()`, and `play_sound()`. The specialized classes inherit their
respective collision parents. For enemy movement and animation at editor
playtest start, use `_on_playtest_activate()`. The descriptor applies placement
properties after `_on_spawn()` and before activation, so read those properties
in activation or during ticks. Defeat and bump sources can be null when there
is no separate attacker.

### 3. Register the Entity Definition

Give the `EntityDef` a namespaced `id`, a `display_name`, a `category`, the
registered `editor_sprite`, and a `runtime_script`. Use `runtime_parent_id`
to match legacy collision queries where needed. For example, a
`ModernEnemy` uses `A.obj_enemyparent`. Set the presentation and shadow policy
on the descriptor.

Declare inspector fields with `EntityPropDef` and copy normalized placement
properties into the typed actor in `apply_runtime_props()`. Register the
definition with `EntityRegistry.register()` and check for `OK`. Add the content
module's registration call to [ContentBootstrap](../port/content/content_bootstrap.gd)
so the shipped game runs it at startup.

Leave `legacy_editor_object` empty for native content. The category wheel appends
the new card in its category and the shared editor marker handles placement,
preview, inspector editing, playtest spawning, and canonical JSON v1 records.

### 4. Verify the Editor and Gameplay Flow

Add a behavioral suite to Tier 1 and run `python tools/run_tests.py --tier 1`.
Verify placement from the category wheel, an inspector edit, playtest and
return to edit mode, and a save and reload that preserve the position and
edited property. Check a real interaction with the actor during play.

To try the Canary in the desktop editor, run the test scene with the normal
renderer using the Godot 4.7.2 binary.

```sh
godot --path port res://tests/test_modern_content.tscn -- --manual
```

Open the enemy category and advance to its last page. Select Canary, place it
on the canvas above the ground, and edit its walk speed in the inspector.
Start and stop playtest, save to a new level, then reopen that level from
Guardabot and inspect the placed Canary again. The automated variant is
`python tools/run_tests.py --suite test_modern_content --import`. The Canary
registers only when this test scene runs.

## 3. Transitional Workflow for Unmigrated Entities

For a legacy migration, set `legacy_editor_object` to the existing editor
object name and `legacy_object_name` to the runtime name. Use
[LegacyEntityDef](../port/registry/legacy_entity_def.gd) to bind legacy fields
and import aliases. Mark properties computed by the editor as editor-derived.
Preserve platform record metadata and the registry spawn call's position in the
legacy conversion order.

Follow these guardrails when maintaining unmigrated content.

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
