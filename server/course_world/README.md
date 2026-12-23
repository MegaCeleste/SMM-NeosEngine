# SMMNE Self-Hosted Course World Server

A zero-dependency Python 3 REST API v1 backend (`http.server.ThreadingHTTPServer` + `sqlite3` in WAL mode) for **Super Mario Maker: Neos Engine (SMMNE)** Course World.

It automatically seeds the database from `port/data/featured_courses/` when started against an empty database, making local development and community self-hosting turnkey with no external packages required.

---

## Quick Start (Local)

Requires **Python 3.10+** (standard library only).

```powershell
python server/course_world/app.py
```

By default, the server listens on `http://0.0.0.0:8765`, stores data in `server/course_world/data/course_world.db` (SQLite WAL mode), and seeds the 4 featured courses from `port/data/featured_courses/`.

Check health:

```powershell
curl http://127.0.0.1:8765/api/v1/health
```

### CLI Options

| Flag | Default | Description |
|---|---|---|
| `--host` | `0.0.0.0` | Interface/address to bind. |
| `--port` | `8765` | TCP port to bind. |
| `--db` | `server/course_world/data/course_world.db` | SQLite database file path (parent directory is created automatically). |
| `--seed-dir` | `port/data/featured_courses` | Directory of `.smmne.json` courses imported when `courses` is empty. Pass `""` to disable seeding. |
| `--max-level-bytes` | `524288` | Maximum allowed JSON payload size (bytes) for `POST /api/v1/courses`. |
| `--read-only` | `false` | Reject `POST /api/v1/courses` uploads with HTTP `403`. |

Example read-only public mirror on localhost behind a reverse proxy:

```bash
python3 server/course_world/app.py --host 127.0.0.1 --port 8765 --read-only
```

---

## VPS Deployment Notes

### Quick One-Line Deploy (Ubuntu with `systemd`)

Run the idempotent deployment script on your Ubuntu server:

```bash
curl -fsSL https://raw.githubusercontent.com/MegaCeleste/SMM-NeosEngine/master/server/course_world/deploy_ubuntu.sh | sudo bash
```

Optional environment overrides: `REPO_URL`, `INSTALL_DIR` (`/opt/smmne`), `DB_PATH` (`/var/lib/smmne/course_world.db`), `HOST` (`0.0.0.0`), `PORT` (`8765`), and `READ_ONLY` (`0` or `1`). Re-running the command pulls the latest `master` and restarts `smmne-course-world`.

### 1. Manual `systemd` Service (`/etc/systemd/system/smmne-course-world.service`)

```ini
[Unit]
Description=SMMNE Course World API v1 Server
After=network.target

[Service]
Type=simple
User=smmne
WorkingDirectory=/opt/smmne
ExecStart=/usr/bin/python3 /opt/smmne/server/course_world/app.py \
  --host 127.0.0.1 \
  --port 8765 \
  --db /var/lib/smmne/course_world.db \
  --seed-dir /opt/smmne/port/data/featured_courses
Restart=on-failure
RestartSec=3

[Install]
WantedBy=multi-user.target
```

Enable and start:

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now smmne-course-world
```

### 2. Reverse Proxy (Caddy or Nginx)

Terminate HTTPS in front of `http://127.0.0.1:8765`. Example Caddyfile snippet:

```caddyfile
courses.example.com {
    reverse_proxy 127.0.0.1:8765
}
```

### 3. SQLite WAL Backups

Because the database runs in WAL mode, use SQLite's online backup command rather than copying the `.db` file alone while the server is active:

```bash
sqlite3 /var/lib/smmne/course_world.db ".backup '/var/backups/smmne_course_world.db'"
```

---

## REST API v1

All responses are UTF-8 JSON with `Cache-Control: no-store` and CORS headers enabled.

| Method | Endpoint | Description |
|---|---|---|
| `GET` | `/api/v1/health` | Liveness probe, course count, and active room count (`{ ok, service, version, course_count, active_rooms }`). |
| `GET` | `/api/v1/courses` | List/filter courses. Query params: `tab` (`popular` \| `new` \| `search`), `q`, `style` (`SMB` \| `SMB3` \| `SMW` \| `NSMBU`), `difficulty` (`easy` \| `normal` \| `expert` \| `super_expert`), `limit` (1–100, default `30`), `offset` (default `0`). |
| `GET` | `/api/v1/courses/{course_id}` | Look up a single course by normalized ID (case- and hyphen-insensitive). Returns `404` if missing. |
| `GET` | `/api/v1/courses/{course_id}/download` | Fetch full Schema v1 `document` and atomically increment `plays`. |
| `POST` | `/api/v1/courses/{course_id}/play` | Atomically increment `plays` and return `{ ok, plays }`. |
| `POST` | `/api/v1/courses` | Upload and validate a Schema v1 course (accepts either `{ "document": {...}, ... }` or a raw Schema v1 document). Returns `201`, `400` on invalid input, `403` when `--read-only`, `409` on duplicate ID, `413` if payload exceeds `--max-level-bytes`. |
| `GET` | `/api/v1/rooms` | List active multiplayer rooms in the directory. Query params: `mode` (`versus` \| `coop`), `state` (`lobby` \| `in_match`), `open_only` (`1` to filter open slots), `limit` (1–100, default `30`). |
| `POST` | `/api/v1/rooms` | Register a multiplayer room (`{ room_name, host_name, host_address?, port, mode, rules_profile?, max_players, player_count, state?, course_id?, course_title?, is_dedicated? }`). If `host_address` is omitted, the client IP is used. Returns `201 { ok, room, host_secret }`. Disabled (`403`) in `--read-only` mode. |
| `GET` | `/api/v1/rooms/{room_code}` | Look up an active room by normalized 6-char room code (case- and hyphen-insensitive). Returns `404` if missing or expired. |
| `POST` | `/api/v1/rooms/{room_code}/heartbeat` | Refresh room TTL and update `player_count`, `state`, `rules_profile`, `course_id`, or `course_title`. Requires matching `host_secret` (`403` otherwise). |
| `POST` | `/api/v1/rooms/{room_code}/close` | Close and remove a room immediately. Requires matching `host_secret` (`403` otherwise). |
| `DELETE` | `/api/v1/rooms/{room_code}` | Alias for closing a room (`host_secret` via query string or JSON body). |

### `CourseSummary` DTO

```json
{
  "course_id": "SMM001001",
  "display_id": "SMM-001-001",
  "title": "Mushroom Plains",
  "author": "SMMNE",
  "description": "Classic SMB starter course with gentle jumps and a flag sprint.",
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

### Reserved Database Tables

In addition to the active `courses` and `rooms` tables, `storage.py` initializes `makers` and `course_ratings` for future Course World milestones (`CW-6`).

---

## Running Tests

```powershell
python -m unittest server/course_world/test_server.py -v
```
