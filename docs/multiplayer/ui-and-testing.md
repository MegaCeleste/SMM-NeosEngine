# SMMNE Multiplayer UI & Automated Verification

> Status: Active Specification (Pre-Implementation)
> Scope: `NativeUIShell` / `HdUiRoot` Screen Flows, SVG/Localization Rules, Multi-Peer Headless Testing, and Alea Scenario Traceability Matrix
> Related: [overview-and-roadmap.md](overview-and-roadmap.md) | [architecture-and-protocol.md](architecture-and-protocol.md) | [gameplay-and-state-model.md](gameplay-and-state-model.md) | [../testing-and-ci.md](../testing-and-ci.md)

---

## 1. Native Control & HD UI Integration (`M5`)

### Architectural Placement
All multiplayer menus, overlays, and HUD elements live in `port/ui/hd/multiplayer/` and mount through the existing hybrid UI shell ([native_ui_shell.gd](../../port/ui/native_ui_shell.gd)):
- **Layer 18 (`HdUiRoot`)**: Room-level lobbies, setup screens, and non-blocking multiplayer HUD overlays.
- **Layer 20 (`NativeUIShell`)**: Modal dialogs (Direct IP Connect, Vote-to-Restart confirmation, Non-Freezing Pause Menu) and Android `TouchPlayControls` inside the DisplayServer safe area.
- **Input Priority**: Opening a modal calls `InputRouter` modal suppression for the local player only; **unlike single-player pause, opening the multiplayer pause menu MUST NOT pause the world clock or freeze remote players**.

### Screen Flow & Components
1. **Multiplayer Hub (`hd_mp_lobby.tscn`)**:
   - **Host Room (Listen Server)**: Room name, port (default `7777`), max players (`2–4`), LAN broadcast toggle.
   - **LAN Room Browser**: Live list populated by `LanDiscovery` beacons (room name, host, players `N/4`, mode, level title, ping).
   - **Direct Connect**: Address + port input for Headless Dedicated Servers or direct IP matches.
2. **Room Setup (`hd_mp_room.tscn`)**:
   - 4 player slots showing connected player name, character (`Mario`, `Luigi`, `Toad`, `Toadette`), ping, and Ready badge.
   - Host / Dedicated Server level selector reusing `LevelFiles` (`.smmne.json` and `.swe`), showing `LevelTransferManager` chunk progress bar per peer.
   - Mode & Rules selector (`SMB1 Versus` in `M3`; `Co-op` & style expansions in `M6`).
3. **Pre-Match Countdown Cage (`hd_mp_countdown.tscn`)**:
   - Brief pre-match preview card showing level title, clear condition, player slots, and `3-2-1-GO` lock release.
4. **In-Match Multiplayer HUD (`hd_mp_hud.tscn`)**:
   - **Top Strip**: Per-player mini slot cards (character icon, `P1–P4` color tag, key count, black-flag indicator, remaining lives when quit-threshold active), shared match timer, and compact ping/loss badge.
   - **Off-Screen Pointers**: Directional edge indicators for off-screen opponents (color-coded `P1–P4`, showing distance or key/black-flag badge).
   - **Pause & Vote Overlay**: Provides `Resume`, `Restart Self` (withdraws any prior global restart vote), `Vote Restart All` (shows live vote tally `X/Y`), and `Leave Match`.
5. **Post-Match Results (`hd_mp_results.tscn`)**:
   - Winner / rankings (`endPiece` finish order or late-touch status), match stats, and `Return to Room` / `Rematch`.

### SVG Asset & Localization Compliance
- **SVG Imports**: Reference icons in `reference/SMM2-UI-SVG-34枚/` and `reference/SMM2-无字控件-79枚/` imported into `port/ui/assets/multiplayer/` MUST satisfy `tools/check_hd_ui_imports.py` (SVG scale `>= 2.0`, shared assets `4.0`, mipmaps enabled, committed `.svg.import` sidecars).
- **Offline Localization**: Every new UI string key (e.g., `mp.lobby.host`, `mp.hud.vote_restart`, `mp.hud.lives_active`) MUST be added to **all five** `port/localization/<language>.json` catalogs and read via `Locale.tr_key()`, updating live on `GameConfig.language_changed`.

---

## 2. Multi-Peer Headless Automated Testing Architecture

Multiplayer tests plug directly into SMMNE's 4-tier test pyramid ([testing-and-ci.md](../testing-and-ci.md)) and `tools/run_tests.py`:

| Tier | Scope | Multiplayer Additions | Gate Trigger |
|---|---|---|---|
| **Tier 0** | Static & Parse | `check_load.tscn` compiles `port/net/` and `port/tests/multiplayer/`; `gdlint` (120-char limit); boundary check forbidding `port/net/` inside `port/gm/`; `check_hd_ui_imports.py`; 5-locale key parity | Every edit & PR |
| **Tier 1** | Fast Core Regression | `test_mp_m0_dual_input.tscn` (offline 2-player co-existence); `test_mp_transfer.tscn` (in-process ENet handshake + `.smmne.json` chunk transfer + SHA-256 cache hit); `test_mp_sync_smoke.tscn` (loopback Server + 2 Clients 600-tick sync) | Every PR (required CI) |
| **Tier 2** | Full Headless Matrix | Dedicated Server + 2–4 Client multi-process integration; `test_mp_alea_blocks.tscn`, `test_mp_alea_warps.tscn`, `test_mp_alea_ownership.tscn`, `test_mp_alea_endgame.tscn`; `M4` fault-injection suite (120 ms RTT, 25 ms jitter, 5% packet loss, reconnect) | Merge to `main`, nightly, milestone sign-off |
| **Tier 3** | Real Renderer & Platform | Visual interpolation smoothness (`M2`/`M4`); `hd_mp_*` layout on desktop 16:9 & Android safe-area; `godot --headless --path port --export-pack Android` verifying network permissions & `tests/*` exclusion | UI/Render/Android PRs & release |

### Loopback Test Harness (`port/tests/multiplayer/mp_test_harness.gd`)
- Creates an authoritative host (`Listen` or `Dedicated` mode) and `N` client instances bound to `127.0.0.1` on ephemeral test ports inside a single headless process (for Tier 1 speed) or via `tools/run_tests.py` multi-process orchestration (for Tier 2).
- Supports deterministic tick stepping (`step_network_ticks(n)`), synthetic `InputPacket` injection per player slot, and optional simulated packet delay/jitter/drop in `TransportAdapter`.
- All multiplayer test scenes MUST tear down ENet peers cleanly and exit through `GM._quit_for_test()` with **zero ObjectDB leak warnings**.

---

## 3. Traceability Matrix to Alea Verification Scripts

Every scenario from [SMM2联机机制规格-v0.4.md](../../reference/SMM2%E8%81%94%E6%9C%BA%E6%9C%BA%E5%88%B6%E8%A7%84%E6%A0%BC-v0.4.md) and [SMM2双机验收卡.md](../../reference/SMM2%E5%8F%8C%E6%9C%BA%E9%AA%8C%E6%94%B6%E5%8D%A1.md) maps to an automated headless test suite:

| Alea Scenario ID | Description & Core Assertions | Target Test Suite (`port/tests/multiplayer/`) | Milestone |
|---|---|---|---|
| **v0.4 Vote Restart** | Versus unanimous vote restarts layout **without refilling clock**; Co-op resets clock; forfeited players excluded; individual restart withdraws prior vote | `test_mp_alea_endgame.tscn` | `M3` (Versus) / `M6` (Co-op) |
| **v0.4 Zone vs Tile** | Enemy defeated in sub-zone respawns only after all players leave and re-enter; broken terrain bricks stay broken until full-match Vote-to-Restart | `test_mp_alea_warps.tscn` | `M3` |
| **v0.4 Quit Lives** | Quit-triggered 5-life limit activates only at configured remaining-player threshold (not fixed for all matches); coins/1UP do not add lives; solo restart deducts 1 life & resets | `test_mp_alea_endgame.tscn` | `M3` |
| **B-01 / B-03** | ?-Block 4-tuple: A bumps -> B steals -> A re-bumps -> B steals hits cap (no 3rd bump); death (`life_gen += 1`) restores eligibility; same-tick bump deterministic tie-breaker | `test_mp_alea_blocks.tscn` | `M3` |
| **B-02 / B-04 / B-05** | Source separation (loose vs block vs pipe vs blaster vs mount); shell repeated hits; uncollected despawn vs zone leave vs full reset | `test_mp_alea_blocks.tscn` | `M3` |
| **T-01 / T-03 (Card B)** | Door/pipe equal transit time; exit protection (`exit_protection_ticks`) separated from damage blink & star; hazard mask checks (enemy, projectile, spike, lava, crush); world clock continues during warp/transform | `test_mp_alea_warps.tscn` | `M3` |
| **T-02 / W-01 (Card A)** | Player A warps while B stays in zone (B not pulled); ON/OFF & P-Switch respect configurable `switch_scope` (`ZONE_LOCAL` vs `GLOBAL_SHARED`); single-player death/checkpoint does not reset bricks | `test_mp_alea_warps.tscn` | `M3` |
| **P-01 / K-02 / K-03** | Pooled pink coins award key to last collector; count clear condition awards black flag; SMB1 stomp steals key/black flag; unlocked key door stays open for others; SMB1 grab disabled | `test_mp_alea_ownership.tscn` | `M3` |
| **P-02 / F-02 (Card C)** | Checkpoint vs death vs goal; same-tick goal tie-breaker & room-slot reversal check; SMB1 flagpole late-touch loses within post-win window; post-win door/pipe lockout | `test_mp_alea_endgame.tscn` | `M3` |
| **F-03 (Co-op)** | Co-op start / checkpoint / teammate respawn options and full-timer reset on unanimous Vote-to-Restart | `test_mp_coop_flow.tscn` | `M6` |
| **M6 Style Grab/Yoshi** | SMB3/SMW/NSMBU grab, throw, left/right + jump struggle escape, Yoshi swallow & key theft | `test_mp_style_interactions.tscn` | `M6` |
