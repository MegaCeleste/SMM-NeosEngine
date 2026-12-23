# SMMNE Course World Implementation Plan (`CW-0`–`CW-5`)

> **Status**: Active (`CW-0`–`CW-5` Completed; `CW-6` Future)
> **Engine**: Godot 4.7.2 (`gl_compatibility` renderer, 60 Hz deterministic `RuntimeLoop`)
> **Platforms**: Windows Desktop + Android Mobile (First-Class Cross-Play)
> **Related**: [architecture.md](architecture.md) | [hd-ui-plan.md](hd-ui-plan.md) | [level-format.md](level-format.md) | [testing-and-ci.md](testing-and-ci.md) | [multiplayer/overview-and-roadmap.md](multiplayer/overview-and-roadmap.md)

---

## 1. Vision, Scope & Guiding Principles

SMMNE already has an SMM2-style HD Course World UI shell ([hd_course_world.gd](../port/ui/hd/course_world/hd_course_world.gd), [hd_course_world_views.gd](../port/ui/hd/course_world/hd_course_world_views.gd)) and a pluggable [course_world_service.gd](../port/ui/hd/course_world/course_world_service.gd) boundary, which currently returns `course_world.backend_pending` for all online tabs.

This plan turns Course World into an immediately playable, self-hostable feature across four incremental, session-sized milestones (**`CW-0`–`CW-3`**), with a clear path to future expansion (**`CW-4`–`CW-6`**).

### Guiding Principles
1. **Zero-Dependency Self-Hosted Backend**: `server/course_world/` uses only the Python 3 standard library (`http.server.ThreadingHTTPServer` + `sqlite3` in WAL mode), making local testing and community VPS hosting effortless.
2. **Direct Entry Without Login Barriers**: Players can jump straight into Course World from the Intro globe button (`HdIntroScreen`), Title screen (`HdTitleScreen`), or Main Menu (`HdMainMenu`) using their local profile nickname—no mandatory account registration or OAuth flow.
3. **Graceful Offline Featured Fallback**: If the configured server (`G.config.course_world_url`, default `http://127.0.0.1:8765`) is unreachable or unstarted, `HttpCourseWorldService` falls back cleanly to built-in playable featured courses (`port/data/featured_courses/`) instead of showing dead-end error screens, while displaying a clear Online / Offline Featured status pill and an editable Server Settings modal.
4. **Strict Architectural & Schema Boundaries**:
   - Zero Course World or HTTP logic inside `port/gm/`.
   - Every downloaded level passes `LevelCodecV1.validate()` before saving to `user://downloaded_levels/` via `CourseWorldStore`.
   - Keep all existing synchronous `CourseWorldService` methods and `MockCourseWorldService` intact so [test_hd_course_world.gd](../port/tests/test_hd_course_world.gd) remains 100% green.
   - Zero ObjectDB or RID leaks from `HTTPRequest` lifecycles in headless tests.

---

## 2. System Architecture & Backend Contract

### End-to-End Topology

```mermaid
flowchart LR
    subgraph Entry["Direct Entry (No Login Required)"]
        Intro["HdIntroScreen GlobeButton"]
        Title["HdTitleScreen -> Course World"]
        Menu["HdMainMenu -> Course World"]
    end

    subgraph Client["Godot Client (port/)"]
        CW["HdCourseWorld + HdCourseWorldViews\n(Async Loading, Status Pill, Server Modal)"]
        Svc["HttpCourseWorldService\n(HTTPRequest + Timeout Fallback)"]
        Feat["FeaturedCourseCatalog\n(res://data/featured_courses/)"]
        Store["CourseWorldStore\n(user://downloaded_levels/)"]
        CB["NativeLevelBrowser\n(My Courses / Downloaded Courses)"]
        Play["rm_guardabot_play + obj_load_guardabot\n(Restart-Safe Directory & Doc Context)"]
    end

    subgraph Server["Self-Hosted Backend (server/course_world/)"]
        API["app.py (ThreadingHTTPServer)\nREST API v1"]
        DB["storage.py (SQLite WAL)\ncourses + seed auto-import"]
    end

    Intro --> CW
    Title --> CW
    Menu --> CW
    CW --> Svc
    Svc -- "Online HTTP" --> API --> DB
    Svc -- "Offline Fallback" --> Feat
    Svc -- "LevelCodecV1.validate -> write" --> Store
    Store --> CB
    CW -- "Direct Play / Download" --> Play
    CB -- "Downloaded Tab -> Play" --> Play
```

### REST API v1 Contract (`server/course_world/app.py`)

| Endpoint | Method | Purpose | Response Payload |
|---|---|---|---|
| `/api/v1/health` | `GET` | Server liveness, catalog & active room counts | `{ "ok": true, "service": "smmne-course-world", "version": 1, "course_count": int, "active_rooms": int }` |
| `/api/v1/courses` | `GET` | List/filter courses (`tab=popular\|new\|search`, `q`, `style`, `difficulty`, `limit=30`, `offset=0`) | `{ "ok": true, "courses": [CourseSummary...], "total": int }` |
| `/api/v1/courses/{course_id}` | `GET` | Exact lookup by normalized ID (case- & hyphen-insensitive) | `{ "ok": true, "course": CourseSummary }` or `404` |
| `/api/v1/courses/{course_id}/download` | `GET` | Fetch full Schema v1 document & increment `plays` | `{ "ok": true, "course": CourseSummary, "document": {...} }` |
| `/api/v1/courses/{course_id}/play` | `POST` | Record play attempt | `{ "ok": true, "plays": int }` |
| `/api/v1/courses` | `POST` | Upload validated Schema v1 course (max-bytes capped, disableable via `--read-only`) | `{ "ok": true, "course": CourseSummary }` |
| `/api/v1/rooms` | `GET` | List active multiplayer rooms (`mode`, `state`, `open_only`, `limit`) | `{ "ok": true, "rooms": [RoomSummary...], "total": int }` |
| `/api/v1/rooms` | `POST` | Register a multiplayer room (`host_secret` returned to host; TTL-expiring) | `{ "ok": true, "room": RoomSummary, "host_secret": "..." }` |
| `/api/v1/rooms/{room_code}` | `GET` | Lookup active room by normalized 6-char room code | `{ "ok": true, "room": RoomSummary }` or `404` |
| `/api/v1/rooms/{room_code}/heartbeat` | `POST` | Refresh TTL and update player count / state / active course (requires `host_secret`) | `{ "ok": true, "room": RoomSummary }` |
| `/api/v1/rooms/{room_code}/close` / `DELETE` | `POST` / `DELETE` | Unregister room immediately (requires `host_secret`) | `{ "ok": true }` |

#### `CourseSummary` JSON DTO
```json
{
  "course_id": "SMM001001",
  "display_id": "SMM-001-001",
  "title": "Mushroom Plains",
  "author": "SMMNE",
  "description": "Classic SMB1 starter course.",
  "style": "SMB",
  "theme": "ground",
  "difficulty": "easy",
  "tags": [0, 5],
  "clear_rate": 72.5,
  "likes": 120,
  "plays": 340,
  "clears": 246,
  "world_record_ms": 0,
  "created_utc": "2026-12-16T00:00:00Z",
  "sha256": "..."
}
```

### SQLite Schema (`server/course_world/storage.py`)
- **`courses` (active)**: `course_id TEXT PRIMARY KEY`, `display_id TEXT NOT NULL`, `title TEXT NOT NULL`, `author TEXT NOT NULL`, `description TEXT NOT NULL DEFAULT ''`, `style TEXT NOT NULL`, `theme TEXT NOT NULL`, `difficulty TEXT NOT NULL`, `tags_json TEXT NOT NULL DEFAULT '[]'`, `likes INTEGER NOT NULL DEFAULT 0`, `plays INTEGER NOT NULL DEFAULT 0`, `clears INTEGER NOT NULL DEFAULT 0`, `world_record_ms INTEGER NOT NULL DEFAULT 0`, `sha256 TEXT NOT NULL`, `document_json TEXT NOT NULL`, `created_utc TEXT NOT NULL`.
- **Reserved tables for future phases**: `makers` (`maker_id`, `name`, `points`, `clears`, `versus_wins`) and `course_ratings` (`course_id`, `maker_id`, `rating`, `created_utc`).

---

## 3. Phased Roadmap Summary (`CW-0`–`CW-4` + Future)

| Phase | Name | Status | Primary Outcome | Dependencies | Target Verification |
|---|---|---|---|---|---|
| **CW-0** | Self-Hosted Backend & Seed/Featured Courses | **Completed** | Python HTTP + SQLite server and 4 playable Schema v1 featured courses | `master` | `unittest` (`test_server.py`) |
| **CW-1** | Download Store, Restart-Safe Play & Config Persistence | **Completed** | `CourseWorldStore`, `FeaturedCourseCatalog`, `course_world_url` persistence, restart-safe `obj_load_guardabot` | `CW-0` | `test_settings`, `test_level_codec`, `test_main` |
| **CW-2** | Async Godot Client, Direct Entry & Play/Download Flow | **Completed** | `HttpCourseWorldService`, Intro globe direct entry, server settings modal, async browse/ID/download/play, 5-locale keys | `CW-0` + `CW-1` | `test_localization`, `test_hd_title_menu`, `test_hd_course_world`, `test_course_world_http` |
| **CW-3** | Coursebot Downloaded Tab & Tier-1 CI Gate | **Completed** | Working Coursebot `DownloadedTab` + `test_course_world_http` registered in Tier 1 + Android pack export | `CW-1` + `CW-2` | `test_hd_coursebot`, `test_native_ui`, Tier 1, Android `.pck` |
| **CW-4** | Coursebot Upload & Clear Check | **Completed** | Clear-check hash verification, Coursebot `UploadButton` + `HdCoursebotUploadModal`, `POST /api/v1/courses` client upload | `CW-3` | `test_localization`, `test_hd_coursebot`, `test_course_world_http`, `test_course_world_upload` |
| **CW-5** | Course World Network Play Integration | **Completed** | Room Directory API v1, `CourseWorldRoomDirectory`, Course Detail MP host, room-code join/quick-match, downloaded courses in `HdMpRoom` | `CW-3` | `test_server.py`, `test_hd_course_world`, `test_course_world_http`, `test_mp_m5_ui`, `test_course_world_multiplayer` |
| **CW-6** *(Future)* | Endless Challenge, Leaderboards & Ratings | Planned | Endless run loop, Maker leaderboards, Like/Boo ratings, clear-rate reporting | `CW-3` | Endless + leaderboard tests |

---

## 4. Detailed Phase Specifications

### `CW-0` — Self-Hosted Course World Backend & Seed/Featured Courses

- **Goal**: Build the standalone Python 3 HTTP + SQLite Course World server and author 4 valid, playable Schema v1 courses shared by both the server seed loader and client offline featured catalog.
- **Prerequisites**: None (independent of Godot UI changes).
- **Touched Files**:
  - **[NEW]** `server/course_world/storage.py`
  - **[NEW]** `server/course_world/app.py`
  - **[NEW]** `server/course_world/README.md`
  - **[NEW]** `server/course_world/test_server.py`
  - **[NEW]** `port/data/featured_courses/` (`smm_001_001.smmne.json`, `smm_001_002.smmne.json`, `smm_001_003.smmne.json`, `smm_001_004.smmne.json` covering `SMB` ground, `SMB3` underground, `SMW` ground/castle, `NSMBU` sky)
  - **[MODIFY]** `port/export_presets.cfg` (add `data/featured_courses/*.json` to `include_filter` for both Windows and Android presets)
- **Concrete Tasks**:
  1. Author 4 valid Schema v1 `.smmne.json` courses in `port/data/featured_courses/` with valid start ground, goal/axe/flagpole, terrain tiles, and metadata (`meta.title`, `meta.author`, `meta.description`, `meta.tags`, `meta.difficulty`, `meta.course_world_id`).
  2. Implement `CourseWorldStorage` in `server/course_world/storage.py`:
     - Initialize SQLite in `WAL` mode with `courses`, `makers`, and `course_ratings` tables.
     - `seed_from_directory(seed_dir)` imports `.smmne.json` files when `courses` is empty.
     - `normalize_id(raw_id)` strips hyphens/spaces and uppercases; `generate_course_id()` produces readable 9-char IDs excluding `O`, `I`, `0`, `1`.
     - `list_courses(tab, query, style, difficulty, limit, offset)`, `get_course(raw_id)`, `download_course(raw_id)` (atomically increments `plays`), and `insert_course(...)`.
  3. Implement `server/course_world/app.py` using `ThreadingHTTPServer`:
     - Support `--host` (default `0.0.0.0`), `--port` (default `8765`), `--db` (default `server/course_world/data/course_world.db`), `--seed-dir` (default `port/data/featured_courses`), `--max-level-bytes` (default `524288`), and `--read-only`.
     - Expose `create_server(host, port, db_path, seed_dir, ...)` so tests can bind ephemeral port `127.0.0.1:0`.
  4. Write `server/course_world/README.md` documenting local run, VPS deployment, and REST API v1.
  5. Write `server/course_world/test_server.py` covering seeding, `/health`, `/courses` (`popular`, `new`, `search`, style/difficulty filters), `/courses/{id}` normalization, `/download` play counter increment, and `POST /api/v1/courses` validation + oversized payload rejection.
- **Acceptance Gates**:
  ```powershell
  python -m unittest server/course_world/test_server.py -v
  ```
- **Explicit Non-Goals**: No Godot client edits, no authentication tokens, no rate-limiting middleware beyond payload size caps.

---

### `CW-1` — Download Store, Restart-Safe Playback & Config Persistence

- **Goal**: Establish local downloaded-course storage (`user://downloaded_levels/`), offline featured catalog loading, persistent `course_world_url` settings, and restart-safe playback in `rm_guardabot_play`.
- **Prerequisites**: `CW-0` (`port/data/featured_courses/` exists).
- **Touched Files**:
  - **[NEW]** `port/levels/course_world_store.gd` (`CourseWorldStore`)
  - **[NEW]** `port/ui/hd/course_world/featured_course_catalog.gd` (`FeaturedCourseCatalog`)
  - **[MODIFY]** `port/globals/game_config.gd`
  - **[MODIFY]** `port/objects/core/obj_persistent.gd`
  - **[MODIFY]** `port/objects/ui/obj_load_guardabot.gd`
  - **[MODIFY]** `port/objects/ui/obj_menu_pausa.gd`
- **Key Pitfall — `GM.room_restart()` Consumes One-Shot `pending_document`**:
  - `Scr.scr_restart()` calls `GM.room_restart()`, which re-runs `obj_load_guardabot._user_1()`.
  - `obj_load_guardabot.pending_document` is intentionally cleared on first read for multiplayer matches. Reusing it for Course World or downloaded levels would break player death respawn, checkpoint respawn, and pause-menu Restart!
  - **Fix**: Add `static var active_play_directory: String = ""` and `static var active_play_document: Dictionary = {}` to `obj_load_guardabot.gd`. Keep `pending_document` untouched for `MultiplayerMatchRuntime`. Clear `active_play_*` only in `obj_menu_pausa.leave_level()` and `obj_persistent._room_start()` when entering rooms other than `A.rm_guardabot_play`.
- **Concrete Tasks**:
  1. Implement `CourseWorldStore` (`user://downloaded_levels/`): `downloaded_dir()`, `normalize_id()`, `format_display_id()`, `filename_for_id()`, `save_downloaded(course_id, document, meta_overrides)` (validates with `LevelCodecV1.validate()`, writes atomically with `LevelCodecV1.write()`), `list_downloaded()`, `find_downloaded_filename()`, `read_downloaded()`, `remove_downloaded()`.
  2. Implement `FeaturedCourseCatalog` reading `res://data/featured_courses/*.smmne.json` into `CourseWorldService.CourseSummary` entries and providing document lookup by ID.
  3. Add `DEFAULT_COURSE_WORLD_URL := "http://127.0.0.1:8765"`, `course_world_url`, and `course_world_url_changed` to `GameConfig`; persist `course_world_url` in `GamePersistence.save_settings()` / `_load_settings()`.
  4. Update `obj_load_guardabot.gd` to read from `active_play_document` or `active_play_directory` when set, falling back to `G.directorio` otherwise.
- **Acceptance Gates**:
  ```powershell
  python tools/run_tests.py --suite test_settings
  python tools/run_tests.py --suite test_level_codec
  python tools/run_tests.py --suite test_main
  ```
- **Explicit Non-Goals**: No HTTP networking code or Course World UI changes yet.

---

### `CW-2` — Async Godot HTTP Client, Direct Entry & Course World Play/Download Flow

- **Goal**: Wire `HttpCourseWorldService` into `HdCourseWorld`, enable login-free direct entry from the Intro globe button, add the server status pill & configuration modal, and complete the browse / filter / ID-lookup / download / play loop across all 5 locales.
- **Prerequisites**: `CW-0` + `CW-1`.
- **Touched Files**:
  - **[MODIFY]** `port/ui/hd/course_world/course_world_service.gd`
  - **[NEW]** `port/ui/hd/course_world/http_course_world_service.gd`
  - **[MODIFY]** `port/ui/hd/screens/hd_intro_screen.gd`
  - **[MODIFY]** `port/ui/native_ui_shell.gd`
  - **[MODIFY]** `port/ui/hd/course_world/hd_course_world.gd`
  - **[MODIFY]** `port/ui/hd/course_world/hd_course_world_views.gd`
  - **[MODIFY]** `port/localization/{en,zh_CN,es,it,pt}.json`
  - **[NEW]** `port/tests/test_course_world_http.gd` + `port/tests/test_course_world_http.tscn`
- **Key Pitfalls**:
  1. **Zero ObjectDB Leaks from `HTTPRequest`**: Mount each short-lived `HTTPRequest` as a child of the caller `host: Node` with `timeout = 5.0`, and always `queue_free()` it on completion, timeout, or `_exit_tree()`.
  2. **Preserve `MockCourseWorldService` Compatibility**: Keep all synchronous methods on `CourseWorldService` untouched; add `*_async(host: Node, ...)` methods whose default base implementation delegates to the sync methods so `test_hd_course_world.gd` passes without breaking mock tests.
  3. **Race Conditions on Tab Switching**: Use a monotonic `_courses_req_seq: int` counter in `HdCourseWorldViews` to discard stale async responses.
  4. **Preserve Existing Test Node Names**: Keep all node names and omitted-node invariants asserted by `test_hd_course_world.gd`.
- **Concrete Tasks**:
  1. Extend `CourseWorldService.CourseSummary` (`description`, `tags`, `world_record_ms`, `downloaded_filename`, `document`), add `*_async` methods, default `active()` to `HttpCourseWorldService`, and merge `CourseWorldStore` + `G.directorio` in `_fetch_local_courses()`.
  2. Implement `HttpCourseWorldService`: reads `OS.get_environment("SMMNE_COURSE_WORLD_URL")` or `G.config.course_world_url`, parses REST v1 JSON, falls back to `FeaturedCourseCatalog` when offline/unreachable, and validates & saves downloads via `CourseWorldStore`.
  3. Update `HdIntroScreen`: restore `GlobeButton` opacity to `1.0` and call `NativeUI.open_course_world_from_intro("hub")`.
  4. Update `NativeUIShell`: support pending Course World open after `A.rm_title` loads, `play_course_world_level(...)` (setting `active_play_directory` / `active_play_document` and returning to Course World on exit), and `play_course_document` signal from `HdCourseWorld`.
  5. Update `HdCourseWorld` & `HdCourseWorldViews`:
     - Add top status pill (Online / Offline Featured) opening a Server Settings modal (URL `LineEdit`, Test Connection, Save, Reset Default).
     - Upgrade `_reload_courses()` to async with loading indicator and `_courses_req_seq` guard.
     - Support keyword search and 6–11 char normalized Course ID lookup inside the search/filter flow.
     - Wire card & detail "Play" (immediate play, fetching remote doc if needed) and "Download" (validate + save to `CourseWorldStore` + refresh badge + toast).
  6. Add all new localization keys to all 5 JSON catalogs (`en`, `zh_CN`, `es`, `it`, `pt`).
  7. Add `port/tests/test_course_world_http.gd` covering offline featured fallback, live HTTP server E2E (via `SMMNE_COURSE_WORLD_URL` or `G.config.course_world_url`), download persistence, direct play + restart, and zero ObjectDB leaks.
- **Acceptance Gates**:
  ```powershell
  python tools/run_tests.py --suite test_localization
  python tools/run_tests.py --suite test_hd_title_menu
  python tools/run_tests.py --suite test_hd_course_world
  python tools/run_tests.py --suite test_course_world_http
  ```
- **Explicit Non-Goals**: No Coursebot `DownloadedTab` changes (`CW-3`), no course upload (`CW-4`), no Endless/Leaderboard backend endpoints (`CW-5`/`CW-6`).

---

### `CW-3` — Coursebot "Downloaded Courses" Tab & Tier-1 CI Registration

- **Goal**: Enable the "Downloaded Courses" tab in `NativeLevelBrowser` (Coursebot) so downloaded Course World levels can be browsed, played, and deleted locally, and register `test_course_world_http` in Tier 1 CI.
- **Prerequisites**: `CW-1` + `CW-2`.
- **Touched Files**:
  - **[MODIFY]** `port/ui/native_level_browser.gd`
  - **[MODIFY]** `port/ui/native_ui_shell.gd`
  - **[MODIFY]** `tools/run_tests.py`
  - **[MODIFY]** `port/tests/test_hd_coursebot.gd` (add DownloadedTab assertions)
- **Concrete Tasks**:
  1. Add `_active_tab: String = "local"` (default `"local"` to preserve `test_hd_coursebot.gd` & `test_native_ui.gd` expectations).
  2. Switch `_directory()` between `GM._fix_path(G.editor.levels_directory)` and `CourseWorldStore.downloaded_dir()`, update tab visual styles on click, call `refresh()`, and close any open detail view.
  3. In `"downloaded"` mode: disable `EditButton` (read-only), allow `PlayButton` (passing `CourseWorldStore.downloaded_dir()` to `NativeUIShell`) and `DeleteButton` (removing from `user://downloaded_levels/`).
  4. Register `Suite("test_course_world_http", 180)` in `tools/run_tests.py` Tier 1 (self-contained using offline fallback + optional loopback HTTP mock/server).
- **Acceptance Gates**:
  ```powershell
  python tools/run_tests.py --suite test_hd_coursebot
  python tools/run_tests.py --suite test_native_ui
  python tools/run_tests.py --suite test_hd_course_world
  python tools/run_tests.py --suite test_course_world_http
  godot --headless --path port --export-pack Android openwe.pck
  ```

---

### `CW-4` — Coursebot Upload & Clear Check

- **Goal**: Allow creators to clear-check and upload their local Schema v1 (`.smmne.json`) courses from Coursebot (`NativeLevelBrowser` `LocalTab`) to `POST /api/v1/courses` without login barriers, using their local profile nickname as the default author.
- **Prerequisites**: `CW-0`–`CW-3` completed.
- **Touched Files**:
  - **[NEW]** `port/levels/course_clear_check.gd` (`CourseClearCheck`)
  - **[MODIFY]** `port/objects/player/obj_player_goal_parent.gd`
  - **[MODIFY]** `port/ui/hd/course_world/course_world_service.gd`
  - **[MODIFY]** `port/ui/hd/course_world/http_course_world_service.gd`
  - **[NEW]** `port/ui/hd/components/hd_coursebot_upload_modal.gd` (`HdCoursebotUploadModal`)
  - **[MODIFY]** `port/ui/native_level_browser.gd`
  - **[MODIFY]** `port/ui/native_ui_shell.gd`
  - **[MODIFY]** `port/localization/{en,zh_CN,es,it,pt}.json`
  - **[MODIFY]** `tools/run_tests.py` (register `test_course_world_upload` in Tier 1)
  - **[NEW]** `port/tests/test_course_world_upload.gd` + `port/tests/test_course_world_upload.tscn`
- **Tamper-Resistant Clear Check Design**:
  1. **Canonical Content Hash**: Implement `CourseClearCheck` (`port/levels/course_clear_check.gd`) computing a deterministic SHA-256 over the playable sections (`schema_version`, `settings`, `tiles`, `entities`, `links` — excluding `meta`) using canonical sorted JSON.
  2. **Natural Edit Invalidation**: Store the verified hash in `meta.clear_check_sha256`. Any edit and save that modifies playable geometry, entities, links, or settings automatically invalidates the previous clear check without fragile flag resets.
  3. **Clear Check Run Flow**: Launching `NativeUIShell.start_clear_check_play(filename)` plays the local `.smmne.json` course in `A.rm_guardabot_play` from the start (no checkpoint shortcut). When the player reaches the goal (`obj_player_goal_parent._create()` when `not PlayerRegistry.is_multi_player_active()`), notify `NativeUI` to compute and persist `meta.clear_check_sha256` into the local `.smmne.json` and return to Coursebot with the Upload modal ready for submission.
- **Concrete Tasks**:
  1. Implement `CourseClearCheck` with `content_sha256(document: Dictionary) -> String`, `is_cleared(document: Dictionary) -> bool`, `mark_cleared(document: Dictionary) -> Dictionary`, and `clear_badge_text(document: Dictionary) -> String`.
  2. Wire goal completion in `obj_player_goal_parent._create()` (single-player only) to notify `NativeUI.on_local_course_cleared()`.
  3. Extend `CourseWorldService` with `upload_course_async(host: Node, document: Dictionary, metadata: Dictionary = {}) -> ServiceResult` (default base implementation returns `backend_pending`).
  4. Implement `POST /api/v1/courses` in `HttpCourseWorldService` using the short-lived `HTTPRequest` lifecycle pattern (`timeout = 5.0`, cleanup on completion/timeout/`_exit_tree()`), mapping `201` (success + returned `CourseSummary`), `400` (validation error), `403` (server read-only), `409` (duplicate ID), `413` (payload too large), and network timeout cleanly with zero ObjectDB leaks.
  5. Add `UploadButton` in `NativeLevelBrowser` detail view: visible and enabled only on `LocalTab` for non-legacy `.smmne.json` courses; hidden/disabled in `DownloadedTab` and for `.swe` files.
  6. Add `HdCoursebotUploadModal` (`port/ui/hd/components/hd_coursebot_upload_modal.gd`) supporting title, author (defaulting to local profile nickname), description, difficulty, tag selection, clear-check trigger/status badge, submit button, and displaying the returned `XXX-XXX-XXX` Course ID (also persisted locally into `meta.course_world_id`).
  7. Add all new localization keys to all 5 JSON catalogs (`en`, `zh_CN`, `es`, `it`, `pt`).
  8. Add `port/tests/test_course_world_upload.{gd,tscn}` covering clear-check hash invalidation on edit, clear-check completion persistence, live loopback HTTP `POST /api/v1/courses` upload (`201`, `403` read-only, `413` oversized), and zero ObjectDB leaks; register it in `tools/run_tests.py` Tier 1.
- **Acceptance Gates**:
  ```powershell
  python tools/run_tests.py --suite test_localization
  python tools/run_tests.py --suite test_hd_coursebot
  python tools/run_tests.py --suite test_course_world_http
  python tools/run_tests.py --suite test_course_world_upload
  ```
- **Explicit Non-Goals**: No user account/OAuth system, no server-side replay verification, no Course World Multiplayer room integration (`CW-5`), no Endless/Leaderboards/Ratings (`CW-6`).

---

## 5. Future Expansion Roadmap (Post-`CW-5`)

- **`CW-5` *(Completed)*** — **Course World Network Play Integration**:
  - Backend Room Directory API v1 (`GET/POST /api/v1/rooms`, `GET /api/v1/rooms/{code}`, `POST .../heartbeat`, `POST .../close`, `DELETE /api/v1/rooms/{code}`) in `server/course_world/storage.py` & `app.py` with `host_secret` authorization and automatic TTL expiration.
  - Client `CourseWorldRoomDirectory` (`port/ui/hd/course_world/course_world_room_directory.gd`) keeping `CourseWorldService` within the `gdlint` 20 public-method ceiling.
  - `HdCourseWorldViews` / `HdCourseWorld` / `NativeUIShell` / `MpUiController` / `HdMpRoom` wiring: `DetailMultiplayerButton` hosts a Listen Server pre-loaded with that course, `CreateRoomButton` registers a public room code displayed in `HdMpRoom`, `JoinRoomButton` looks up a normalized code and connects via ENet, `VersusModeButton` / `CoopModeButton` perform quick-match with automatic public room fallback, and `HdMpRoom` lists both local and downloaded Course World courses.
  - Verified with `server/course_world/test_server.py`, `test_localization`, `test_hd_course_world`, `test_course_world_http`, `test_mp_m5_ui`, and `test_course_world_multiplayer` (registered in `tools/run_tests.py` Tier 1).
- **`CW-6` — Endless Challenge, Leaderboards & Ratings**: Add Endless Challenge run state & course queue endpoint, Maker Points / Clears / Versus leaderboards, Like/Boo ratings, and clear-rate / world-record reporting.

---

## 6. Per-Session Handoff Prompts

Use these self-contained prompts to execute each phase in a dedicated fresh session:

- **Phase `CW-0`**:
  > *"Follow `docs/course-world-plan.md` to implement Phase `CW-0` (Self-Hosted Course World Backend & Seed/Featured Courses): create `server/course_world/` (`storage.py`, `app.py`, `README.md`, `test_server.py`), 4 playable Schema v1 courses under `port/data/featured_courses/`, and update `port/export_presets.cfg`. Verify with `python -m unittest server/course_world/test_server.py -v`."*
- **Phase `CW-1`**:
  > *"Follow `docs/course-world-plan.md` to implement Phase `CW-1` (Download Store, Restart-Safe Playback & Config Persistence): add `CourseWorldStore` and `FeaturedCourseCatalog`, persist `course_world_url` in `GameConfig` / `GamePersistence`, and add `active_play_directory` / `active_play_document` restart-safe handling to `obj_load_guardabot.gd` and `obj_menu_pausa.gd`. Verify with `test_settings`, `test_level_codec`, and `test_main`."*
- **Phase `CW-2`**:
  > *"Follow `docs/course-world-plan.md` to implement Phase `CW-2` (Async Godot HTTP Client, Direct Entry & Course World Play/Download Flow): add `HttpCourseWorldService`, wire `HdIntroScreen` `GlobeButton` direct entry, add server status/config modal and async browse/ID/download/play to `HdCourseWorld` & `HdCourseWorldViews`, update all 5 localization catalogs, and add `test_course_world_http`. Verify with `test_localization`, `test_hd_title_menu`, `test_hd_course_world`, and `test_course_world_http`."*
- **Phase `CW-3`** *(Completed)*:
  > *"Follow `docs/course-world-plan.md` to implement Phase `CW-3` (Coursebot Downloaded Courses Tab & Tier-1 CI Registration): enable `LocalTab` / `DownloadedTab` switching in `NativeLevelBrowser`, wire downloaded-directory play in `NativeUIShell`, register `test_course_world_http` in `tools/run_tests.py` Tier 1, and verify with `test_hd_coursebot`, `test_native_ui`, `test_hd_course_world`, `test_course_world_http`, and Android `.pck` export."*
- **Phase `CW-4`** *(Completed)*:
  > *"Follow `docs/course-world-plan.md` to implement Phase `CW-4` (Coursebot Upload & Clear Check): add `CourseClearCheck` (`port/levels/course_clear_check.gd`) using canonical playable-content SHA-256 verification, wire single-player goal completion in `obj_player_goal_parent.gd`, add `upload_course_async` (`POST /api/v1/courses`) to `CourseWorldService` / `HttpCourseWorldService`, add Coursebot `UploadButton` and `HdCoursebotUploadModal`, update all 5 localization catalogs, and add `test_course_world_upload` (registered in `tools/run_tests.py` Tier 1). Verify with `test_localization`, `test_hd_coursebot`, `test_course_world_http`, and `test_course_world_upload`."*
