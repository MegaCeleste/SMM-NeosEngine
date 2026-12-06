# SMMNE Legacy Freeze Policy

## Frozen zone

`port/objects/`, `port/scripts/`, and `port/tables/` form the legacy compatibility layer. Changes in these directories are limited to clear bug fixes, minimal bridge hooks, and migrations to `EntityRegistry`. New gameplay entities, `*_res.gd` scripts, and `scr.gd` helper functions are prohibited. Keep `original/` read-only as a historical reference.

The GDScript lint baseline records the pre-freeze script paths under `port/objects/` and `port/scripts/`. Lint rejects script paths absent from that list. Keep baseline entries tied to pre-freeze scripts. When retiring a frozen script, remove its baseline entry as part of the migration.

## Controlled bridge zone

`port/gm/`, `port/registry/`, `port/levels/`, `port/ui/`, and `port/gameplay/` contain shared runtime, registration, level, UI, and gameplay infrastructure. Keep bridge code generic. Define specific new entity IDs with their content and pass them through registry APIs or declarative metadata. Hardcoded IDs for new entities are prohibited in the bridge.

Place compatibility scripts bound to existing legacy object IDs under `port/gameplay/legacy_objects/`. The runtime table generator indexes these scripts by their asset-table names, and Tier 0 loads them.

## Modern content zone

`port/content/` is the home for new Godot content. The legacy object scan in `tools/gen_runtime.py` skips this directory and helper components alongside legacy objects.

- Run game logic on the deterministic runtime tick. `_process`, `_physics_process`, `Timer.new()`, and `AnimatedSprite2D.new()` are prohibited throughout the zone.
- Only adapter classes in `port/content/base/` may directly use `_user_<number>`, `event_user(...)`, or `GM.other`. Expose typed methods and arguments to the rest of the zone.
- Access global state through `G.config`, `G.level`, `G.session`, or `G.editor`. Give null-initialized variables an explicit type, for example `var target: GMObject = null`.

The modern boundary rules apply on every lint run, including for files with a matching baseline hash. Tier 0 runs lint and loads the scripts under `res://content` recursively when the directory exists.

See the [coding standards](coding-standards.md) and [testing guide](testing-and-ci.md).
