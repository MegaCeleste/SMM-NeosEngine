# Super Mario Maker: Neos Engine (SMMNE) Repository Guide & Engineering Rules

Super Mario Maker: Neos Engine (SMMNE, formerly OpenWE) has completed its initial 1:1 port from GameMaker Studio (GMS 2023.11) to **Godot 4.7.2** and is now in **independent long-term evolution** for international open-source collaboration.

## 1. Core Project Rules

1. **`original/` is strictly read-only**: Keep the original GMS project untouched as historical behavioral reference only.
2. **`port/` is the Godot 4.7.2 project**: All GDScript code must use explicit static typing. Both **Windows Desktop** (cross-platform ready) and **Android Mobile** are first-class platforms; scope covers offline gameplay, the level editor, and dual-role authoritative multiplayer (Listen Server and self-hosted Headless Dedicated Server; no mandatory official online backend).
3. **English for all new work**: All newly written code, identifiers, comments, documentation, commit messages, and PR descriptions must be written in clear English.
4. **Run targeted Godot checks for the active change**: After completing any code batch or refactoring step, run only the targeted `godot --headless` test suites and lint checks directly relevant to your changes; avoid running unrelated, low-ROI regression suites or full test tiers unless explicitly requested or strictly required for release/global verification. On Windows, the local binary path documented during porting is `C:\!application\tools\Godot\Godot_v4.7.2-stable_win64.exe` (or set `GODOT_BIN`).
5. **Do not guess on ambiguous requirements**: Before changing core deterministic runtime contracts or unclarified original-vs-intended gameplay behavior, check existing docs/tests first and ask the maintainer when uncertain.

## 2. Documentation Map

Read the relevant specification before modifying code:

- [docs/architecture.md](docs/architecture.md) — Target subsystem composition, presentation/UI boundaries, `EntityRegistry`, Level Schema v1, directory layout, and Deterministic Runtime Contract (`RC-01`–`RC-08`).
- [docs/evolution-roadmap.md](docs/evolution-roadmap.md) — Phased Strangler Fig refactoring plan (`P0`–`P5`), acceptance gates, and multi-contributor parallelization boundaries.
- [docs/coding-standards.md](docs/coding-standards.md) — GDScript static typing rules, architectural boundaries (no gameplay hardcoding in `port/gm/`), legacy coexistence, and `ORIG-BUG` / `UNSURE` debt policy.
- [docs/content-authoring.md](docs/content-authoring.md) — How to add new enemies, blocks, items, and gimmicks cleanly (both post-P3 `EntityRegistry` and transitional Pre-P3 guardrails).
- [docs/testing-and-ci.md](docs/testing-and-ci.md) — 4-tier test pyramid, unified runner blueprint, behavioral test priorities, shutdown leak remediation, and GitHub Actions CI gates.
- [docs/multiplayer/overview-and-roadmap.md](docs/multiplayer/overview-and-roadmap.md) — Dual-role authoritative multiplayer overview, `M0`–`M6` phased implementation roadmap, and index to protocol, gameplay state model, and UI/testing specifications.
- [docs/course-world-plan.md](docs/course-world-plan.md) — Phased Course World implementation plan (`CW-0`–`CW-3` + future `CW-4`–`CW-6`), self-hosted HTTP/SQLite backend contract, offline featured fallback, and per-session handoff prompts.
- [docs/port-plan.md](docs/port-plan.md) — **Archived** historical GMS → Godot porting plan and batch log (retained in Chinese for historical reference; superseded for ongoing development by the documents above).

## 3. Model & Session Handoff Guidance

- If an issue remains unresolved after repeated attempts, or if another model is better suited for the task or an independent review, proactively suggest switching models with a concise summary of the reason, handoff scope, and verified evidence (never assume automatic model switching).
- When conversation context grows too long or compaction starts losing key details, proactively suggest starting a fresh session and summarize current progress, touched files, verification results, and open questions for handoff.
- Continue making progress on independent work whenever possible rather than interrupting unnecessarily, while still pausing to ask the maintainer before guessing on ambiguous specifications.
