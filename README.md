# Super Mario Maker: Neos Engine (SMMNE)

**Version 0.1.0** — an offline platformer and level-maker engine built on **Godot 4.7.2**.

SMMNE is the continuation of OpenWE, the Godot port of Super Mario Maker: World Engine (SMM:WE, GameMaker Studio 2023.11).
The initial 1:1 port is complete and the project now evolves independently for international open-source collaboration.

## Highlights

- Deterministic 60 Hz gameplay tick with a pixel-accurate custom collision core.
- Composition-based runtime (`port/gm/`) with no gameplay hardcoding.
- Versioned plain-text level format (`.smmne.json`, Schema v1) with read-only import of legacy `.swe` and `.openwe.json` levels.
- Data-driven content: `EntityRegistry`, `ThemeRegistry`, and `PowerupRegistry`.
- Native `Control` UI shell and Android touch controls.
- Offline localization catalogs for five languages (Spanish, English, Portuguese, Italian, Simplified Chinese).
- First-class platforms: Windows Desktop and Android (offline gameplay and the level editor).

## Repository layout

| Path | Purpose |
|---|---|
| `port/` | The Godot 4.7.2 project (all gameplay, editor, UI, and tests). |
| `original/` | Read-only historical GameMaker reference. Never modified. |
| `tools/` | Test runner, linter, and code generators. |
| `docs/` | Architecture, roadmap, coding standards, content authoring, and testing guides. |

## Running the tests

Install the lint dependency once, then run the cumulative test tiers:

```
pip install -r tools/requirements-lint.txt
python tools/run_tests.py --tier 1
```

Set `GODOT_BIN` or pass `--godot` when Godot 4.7.2 is not on `PATH`. See [docs/testing-and-ci.md](docs/testing-and-ci.md).

## Documentation

- [AGENTS.md](AGENTS.md) — engineering rules and the documentation map.
- [docs/architecture.md](docs/architecture.md) — runtime architecture and the deterministic runtime contract.
- [docs/evolution-roadmap.md](docs/evolution-roadmap.md) — the P0–P5 evolution roadmap.
- [docs/coding-standards.md](docs/coding-standards.md) — GDScript standards.
- [docs/content-authoring.md](docs/content-authoring.md) — adding enemies, blocks, items, gimmicks, themes, and powerups.
- [docs/testing-and-ci.md](docs/testing-and-ci.md) — test tiers and CI gates.

## License

Licensed under **AGPL-3.0**. See [port/LICENSE](port/LICENSE).
Thanks to the original SMM:WE authors and the OpenWE contributors.
