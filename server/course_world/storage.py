"""SQLite (WAL) storage layer for the self-hosted SMMNE Course World backend."""

from __future__ import annotations

from datetime import datetime, timezone
import hashlib
import json
import math
from pathlib import Path
import re
import secrets
import sqlite3
import threading
import time
from typing import Any

ID_ALPHABET = "23456789ABCDEFGHJKLMNPQRSTUVWXYZ"
VALID_ROOM_MODES = ("versus", "coop")
VALID_ROOM_STATES = ("lobby", "in_match")
DEFAULT_ROOM_TTL_SEC = 90.0
VALID_STYLES = ("SMB", "SMB3", "SMW", "NSMBU")
VALID_DIFFICULTIES = ("easy", "normal", "expert", "super_expert")
VALID_THEMES = (
    "ground",
    "underground",
    "underwater",
    "castle",
    "desert",
    "sky",
    "airship",
    "forest",
    "ghost",
    "snow",
    "fall",
    "beach",
    "mountain",
)
VALID_TABS = ("popular", "new", "search")

_ID_FILTER_RE = re.compile(r"[^0-9A-Za-z]+")


class CourseValidationError(ValueError):
    """Raised when a submitted course document or metadata payload is invalid."""


class CourseConflictError(ValueError):
    """Raised when inserting a course whose normalized ID already exists."""


def _is_finite_number(value: Any) -> bool:
    return (
        isinstance(value, (int, float))
        and not isinstance(value, bool)
        and math.isfinite(float(value))
    )


def _is_position(value: Any) -> bool:
    return (
        isinstance(value, list)
        and len(value) == 2
        and _is_finite_number(value[0])
        and _is_finite_number(value[1])
    )


def normalize_id(raw_id: str) -> str:
    """Strip non-alphanumeric characters (hyphens, spaces, etc.) and uppercase."""
    if not isinstance(raw_id, str):
        return ""
    return _ID_FILTER_RE.sub("", raw_id).upper()


def format_display_id(normalized_id: str) -> str:
    """Format a normalized ID into XXX-XXX-XXX for 9-character course IDs."""
    clean = normalize_id(normalized_id)
    if len(clean) == 9:
        return f"{clean[0:3]}-{clean[3:6]}-{clean[6:9]}"
    if len(clean) > 3 and len(clean) % 3 == 0:
        return "-".join(clean[i : i + 3] for i in range(0, len(clean), 3))
    return clean


def generate_course_id() -> str:
    """Generate a readable 9-character course ID excluding O, I, 0, and 1."""
    return "".join(secrets.choice(ID_ALPHABET) for _ in range(9))


def generate_room_code() -> str:
    """Generate a readable 6-character room code excluding O, I, 0, and 1."""
    return "".join(secrets.choice(ID_ALPHABET) for _ in range(6))


def format_room_code(raw_code: str) -> str:
    """Format a normalized room code into XXX-XXX for 6-character codes."""
    clean = normalize_id(raw_code)
    if len(clean) == 6:
        return f"{clean[0:3]}-{clean[3:6]}"
    return format_display_id(clean)


def _clean_client_ip(raw_ip: str) -> str:
    text = str(raw_ip or "").strip()
    if text.startswith("::ffff:"):
        text = text[len("::ffff:") :]
    return text


def _row_to_room_summary(row: sqlite3.Row) -> dict[str, Any]:
    return {
        "room_code": str(row["room_code"]),
        "display_code": str(row["display_code"]),
        "room_name": str(row["room_name"]),
        "host_name": str(row["host_name"]),
        "host_address": str(row["host_address"]),
        "port": int(row["port"]),
        "mode": str(row["mode"]),
        "rules_profile": str(row["rules_profile"]),
        "max_players": int(row["max_players"]),
        "player_count": int(row["player_count"]),
        "state": str(row["state"]),
        "course_id": str(row["course_id"]),
        "course_title": str(row["course_title"]),
        "is_dedicated": bool(row["is_dedicated"]),
        "updated_epoch": float(row["updated_epoch"]),
        "expires_epoch": float(row["expires_epoch"]),
    }


def _utc_now_iso() -> str:
    return datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def _compute_clear_rate(plays: int, clears: int) -> float:
    if plays <= 0:
        return 0.0
    rate = (float(clears) / float(plays)) * 100.0
    return round(min(max(rate, 0.0), 100.0), 2)


def _validate_record(section: str, record: Any) -> tuple[bool, str]:
    if not isinstance(record, dict):
        return False, f"Invalid record in {section}: expected an object."
    props = record.get("props", {})
    if not isinstance(props, dict):
        return False, f"Invalid record in {section}: props must be an object."
    if section == "links":
        if not isinstance(record.get("type"), str):
            return False, "Invalid record in links: type must be a string."
        if not _is_position(record.get("a")) or not _is_position(record.get("b")):
            return False, "Invalid record in links: a and b must be [x, y] number pairs."
        return True, ""
    if not _is_finite_number(record.get("x")) or not _is_finite_number(record.get("y")):
        return False, f"Invalid record in {section}: x and y must be finite numbers."
    if section == "entities":
        entity_id = record.get("id")
        if not isinstance(entity_id, str) or not entity_id.strip():
            return False, "Invalid record in entities: id must be a non-empty string."
        return True, ""
    if not _is_finite_number(record.get("variant", 0)):
        return False, "Invalid record in tiles: variant must be a finite number."
    return True, ""


def validate_level_document(document: Any) -> tuple[bool, str]:
    """Validate a plain-text SMMNE Schema v1 level JSON document."""
    if not isinstance(document, dict):
        return False, "A level document must be a JSON object."

    version = document.get("schema_version")
    if isinstance(version, bool) or not isinstance(version, int) or version != 1:
        return False, "schema_version must be integer 1."

    for field in ("meta", "settings"):
        if not isinstance(document.get(field), dict):
            return False, f"{field} must be an object."

    for field in ("tiles", "entities", "links"):
        items = document.get(field)
        if not isinstance(items, list):
            return False, f"{field} must be an array."
        for item in items:
            ok, error = _validate_record(field, item)
            if not ok:
                return False, error

    settings = document["settings"]
    if "theme" in settings:
        theme = str(settings["theme"]).strip().lower()
        if theme not in VALID_THEMES:
            return False, f"Unknown level theme: {settings['theme']!r}."

    if "game_style" in settings:
        style = str(settings["game_style"]).strip().upper()
        if style not in VALID_STYLES:
            return False, f"Unknown game_style: {settings['game_style']!r}."

    return True, ""


def _normalize_tags(raw_tags: Any) -> list[int]:
    if not isinstance(raw_tags, list):
        return [0, 0]
    tags: list[int] = []
    for item in raw_tags[:2]:
        if isinstance(item, bool):
            tags.append(0)
        elif isinstance(item, (int, float)) and math.isfinite(float(item)):
            tags.append(int(item))
        else:
            tags.append(0)
    while len(tags) < 2:
        tags.append(0)
    return tags


def _normalize_non_negative_int(value: Any, default: int = 0) -> int:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        return default
    if not math.isfinite(float(value)):
        return default
    return max(0, int(value))


def _row_to_summary(row: sqlite3.Row) -> dict[str, Any]:
    plays = int(row["plays"])
    clears = int(row["clears"])
    try:
        tags = json.loads(row["tags_json"])
        if not isinstance(tags, list):
            tags = []
    except json.JSONDecodeError:
        tags = []
    return {
        "course_id": str(row["course_id"]),
        "display_id": str(row["display_id"]),
        "title": str(row["title"]),
        "author": str(row["author"]),
        "description": str(row["description"]),
        "style": str(row["style"]),
        "theme": str(row["theme"]),
        "difficulty": str(row["difficulty"]),
        "tags": tags,
        "clear_rate": _compute_clear_rate(plays, clears),
        "likes": int(row["likes"]),
        "plays": plays,
        "clears": clears,
        "world_record_ms": int(row["world_record_ms"]),
        "created_utc": str(row["created_utc"]),
        "sha256": str(row["sha256"]),
    }


class CourseWorldStorage:
    """Thread-safe SQLite (WAL) store for Course World metadata and documents."""

    def __init__(self, db_path: str | Path) -> None:
        self._lock = threading.RLock()
        db_str = str(db_path)
        self._db_path = db_str
        if db_str != ":memory:":
            Path(db_str).parent.mkdir(parents=True, exist_ok=True)
        self._conn = sqlite3.connect(db_str, check_same_thread=False)
        self._conn.row_factory = sqlite3.Row
        with self._lock:
            self._conn.execute("PRAGMA journal_mode=WAL;")
            self._conn.execute("PRAGMA synchronous=NORMAL;")
            self._conn.execute("PRAGMA foreign_keys=ON;")
            self._conn.execute("PRAGMA busy_timeout=5000;")
            self._init_schema()

    def _init_schema(self) -> None:
        with self._conn:
            self._conn.executescript(
                """
                CREATE TABLE IF NOT EXISTS courses (
                    course_id TEXT PRIMARY KEY,
                    display_id TEXT NOT NULL,
                    title TEXT NOT NULL,
                    author TEXT NOT NULL,
                    description TEXT NOT NULL DEFAULT '',
                    style TEXT NOT NULL,
                    theme TEXT NOT NULL,
                    difficulty TEXT NOT NULL,
                    tags_json TEXT NOT NULL DEFAULT '[]',
                    likes INTEGER NOT NULL DEFAULT 0,
                    plays INTEGER NOT NULL DEFAULT 0,
                    clears INTEGER NOT NULL DEFAULT 0,
                    world_record_ms INTEGER NOT NULL DEFAULT 0,
                    sha256 TEXT NOT NULL,
                    document_json TEXT NOT NULL,
                    created_utc TEXT NOT NULL
                );

                CREATE INDEX IF NOT EXISTS idx_courses_popular
                    ON courses (likes DESC, plays DESC, created_utc DESC);
                CREATE INDEX IF NOT EXISTS idx_courses_new
                    ON courses (created_utc DESC, course_id DESC);
                CREATE INDEX IF NOT EXISTS idx_courses_style
                    ON courses (style);
                CREATE INDEX IF NOT EXISTS idx_courses_difficulty
                    ON courses (difficulty);

                CREATE TABLE IF NOT EXISTS makers (
                    maker_id TEXT PRIMARY KEY,
                    name TEXT NOT NULL,
                    points INTEGER NOT NULL DEFAULT 0,
                    clears INTEGER NOT NULL DEFAULT 0,
                    versus_wins INTEGER NOT NULL DEFAULT 0
                );

                CREATE TABLE IF NOT EXISTS course_ratings (
                    course_id TEXT NOT NULL,
                    maker_id TEXT NOT NULL,
                    rating INTEGER NOT NULL,
                    created_utc TEXT NOT NULL,
                    PRIMARY KEY (course_id, maker_id),
                    FOREIGN KEY (course_id) REFERENCES courses (course_id) ON DELETE CASCADE
                );

                CREATE TABLE IF NOT EXISTS rooms (
                    room_code TEXT PRIMARY KEY,
                    display_code TEXT NOT NULL,
                    room_name TEXT NOT NULL,
                    host_name TEXT NOT NULL,
                    host_address TEXT NOT NULL,
                    port INTEGER NOT NULL,
                    mode TEXT NOT NULL,
                    rules_profile TEXT NOT NULL,
                    max_players INTEGER NOT NULL,
                    player_count INTEGER NOT NULL,
                    state TEXT NOT NULL,
                    course_id TEXT NOT NULL DEFAULT '',
                    course_title TEXT NOT NULL DEFAULT '',
                    is_dedicated INTEGER NOT NULL DEFAULT 0,
                    host_secret TEXT NOT NULL,
                    updated_epoch REAL NOT NULL,
                    expires_epoch REAL NOT NULL
                );

                CREATE INDEX IF NOT EXISTS idx_rooms_expires
                    ON rooms (expires_epoch);
                CREATE INDEX IF NOT EXISTS idx_rooms_mode_state
                    ON rooms (mode, state, expires_epoch);
                """
            )

    def close(self) -> None:
        with self._lock:
            self._conn.close()

    def journal_mode(self) -> str:
        with self._lock:
            row = self._conn.execute("PRAGMA journal_mode;").fetchone()
            return str(row[0]).lower() if row is not None else ""

    def count_courses(self) -> int:
        with self._lock:
            row = self._conn.execute("SELECT COUNT(*) FROM courses;").fetchone()
            return int(row[0]) if row is not None else 0

    def seed_from_directory(self, seed_dir: str | Path) -> int:
        """Import seed .smmne.json courses when the courses table is empty."""
        directory = Path(seed_dir)
        if not directory.is_dir():
            return 0
        with self._lock:
            if self.count_courses() > 0:
                return 0
            files = sorted(directory.glob("*.smmne.json"))
            if not files:
                files = sorted(directory.glob("*.json"))
            imported = 0
            for path in files:
                document = json.loads(path.read_text(encoding="utf-8"))
                meta = document.get("meta", {}) if isinstance(document, dict) else {}
                raw_id = meta.get("course_world_id")
                likes = _normalize_non_negative_int(meta.get("likes", 0))
                plays = _normalize_non_negative_int(meta.get("plays", 0))
                clears = _normalize_non_negative_int(meta.get("clears", 0))
                world_record_ms = _normalize_non_negative_int(meta.get("world_record_ms", 0))
                self.insert_course(
                    document,
                    course_id=str(raw_id) if raw_id else None,
                    likes=likes,
                    plays=plays,
                    clears=clears,
                    world_record_ms=world_record_ms,
                )
                imported += 1
            return imported

    def insert_course(
        self,
        document: dict[str, Any],
        *,
        title: str | None = None,
        author: str | None = None,
        description: str | None = None,
        difficulty: str | None = None,
        tags: list[int] | None = None,
        course_id: str | None = None,
        likes: int = 0,
        plays: int = 0,
        clears: int = 0,
        world_record_ms: int = 0,
        created_utc: str | None = None,
    ) -> dict[str, Any]:
        """Validate, normalize, and persist a Schema v1 course document."""
        ok, error = validate_level_document(document)
        if not ok:
            raise CourseValidationError(error)

        meta = document["meta"]
        settings = document["settings"]

        resolved_title = str(
            title if title is not None else meta.get("title", "Untitled Course")
        ).strip()
        if not resolved_title:
            raise CourseValidationError("Course title must not be empty.")
        resolved_title = resolved_title[:64]

        resolved_author = str(
            author if author is not None else meta.get("author", "Unknown")
        ).strip()
        if not resolved_author:
            resolved_author = "Unknown"
        resolved_author = resolved_author[:32]

        resolved_description = str(
            description if description is not None else meta.get("description", "")
        ).strip()[:256]

        style = str(settings.get("game_style", "SMW")).strip().upper()
        if style not in VALID_STYLES:
            raise CourseValidationError(f"Unsupported game_style: {style!r}.")

        theme = str(settings.get("theme", "ground")).strip().lower()
        if theme not in VALID_THEMES:
            raise CourseValidationError(f"Unsupported theme: {theme!r}.")

        resolved_difficulty = str(
            difficulty if difficulty is not None else meta.get("difficulty", "normal")
        ).strip().lower()
        if resolved_difficulty not in VALID_DIFFICULTIES:
            resolved_difficulty = "normal"

        resolved_tags = _normalize_tags(tags if tags is not None else meta.get("tags", [0, 0]))
        resolved_created = str(
            created_utc if created_utc is not None else meta.get("created_utc", "")
        ).strip()
        if not resolved_created:
            resolved_created = _utc_now_iso()

        canonical_json = json.dumps(
            document, sort_keys=True, separators=(",", ":"), ensure_ascii=False
        )
        digest = hashlib.sha256(canonical_json.encode("utf-8")).hexdigest()

        with self._lock:
            if course_id is not None:
                norm_id = normalize_id(course_id)
                if len(norm_id) < 6 or len(norm_id) > 12:
                    raise CourseValidationError("course_id must be 6 to 12 alphanumeric characters.")
            else:
                norm_id = self._generate_unique_id()

            display_id = format_display_id(norm_id)
            try:
                with self._conn:
                    self._conn.execute(
                        """
                        INSERT INTO courses (
                            course_id, display_id, title, author, description,
                            style, theme, difficulty, tags_json,
                            likes, plays, clears, world_record_ms,
                            sha256, document_json, created_utc
                        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
                        """,
                        (
                            norm_id,
                            display_id,
                            resolved_title,
                            resolved_author,
                            resolved_description,
                            style,
                            theme,
                            resolved_difficulty,
                            json.dumps(resolved_tags),
                            max(0, int(likes)),
                            max(0, int(plays)),
                            max(0, int(clears)),
                            max(0, int(world_record_ms)),
                            digest,
                            canonical_json,
                            resolved_created,
                        ),
                    )
            except sqlite3.IntegrityError as exc:
                raise CourseConflictError(f"Course ID already exists: {display_id}") from exc

            row = self._conn.execute(
                "SELECT * FROM courses WHERE course_id = ?;", (norm_id,)
            ).fetchone()
            assert row is not None
            return _row_to_summary(row)

    def _generate_unique_id(self) -> str:
        for _ in range(32):
            candidate = generate_course_id()
            exists = self._conn.execute(
                "SELECT 1 FROM courses WHERE course_id = ?;", (candidate,)
            ).fetchone()
            if exists is None:
                return candidate
        raise RuntimeError("Failed to generate a unique course ID.")

    def list_courses(
        self,
        tab: str = "popular",
        query: str = "",
        style: str = "",
        difficulty: str = "",
        limit: int = 30,
        offset: int = 0,
    ) -> tuple[list[dict[str, Any]], int]:
        """Return filtered, sorted course summaries and the total match count."""
        tab_key = tab.strip().lower() if isinstance(tab, str) else "popular"
        if tab_key not in VALID_TABS:
            tab_key = "popular"

        where_clauses: list[str] = []
        params: list[Any] = []

        style_filter = style.strip().upper() if isinstance(style, str) else ""
        if style_filter and style_filter != "ANY":
            where_clauses.append("UPPER(style) = ?")
            params.append(style_filter)

        diff_filter = difficulty.strip().lower() if isinstance(difficulty, str) else ""
        if diff_filter and diff_filter != "any":
            where_clauses.append("LOWER(difficulty) = ?")
            params.append(diff_filter)

        query_text = query.strip() if isinstance(query, str) else ""
        if query_text:
            like_text = f"%{query_text.lower()}%"
            norm_query = normalize_id(query_text)
            if norm_query:
                where_clauses.append(
                    "(LOWER(title) LIKE ? OR LOWER(author) LIKE ? OR LOWER(description) LIKE ? "
                    "OR course_id LIKE ? OR LOWER(display_id) LIKE ?)"
                )
                params.extend([like_text, like_text, like_text, f"%{norm_query}%", like_text])
            else:
                where_clauses.append(
                    "(LOWER(title) LIKE ? OR LOWER(author) LIKE ? OR LOWER(description) LIKE ?)"
                )
                params.extend([like_text, like_text, like_text])

        where_sql = f"WHERE {' AND '.join(where_clauses)}" if where_clauses else ""

        if tab_key == "new":
            order_sql = "ORDER BY created_utc DESC, course_id DESC"
        elif tab_key == "search":
            order_sql = "ORDER BY likes DESC, created_utc DESC, course_id ASC"
        else:
            order_sql = "ORDER BY likes DESC, plays DESC, created_utc DESC, course_id ASC"

        safe_limit = min(max(int(limit), 1), 100)
        safe_offset = max(int(offset), 0)

        with self._lock:
            total_row = self._conn.execute(
                f"SELECT COUNT(*) FROM courses {where_sql};", params
            ).fetchone()
            total = int(total_row[0]) if total_row is not None else 0

            rows = self._conn.execute(
                f"SELECT * FROM courses {where_sql} {order_sql} LIMIT ? OFFSET ?;",
                [*params, safe_limit, safe_offset],
            ).fetchall()
            return [_row_to_summary(row) for row in rows], total

    def get_course(self, raw_id: str) -> dict[str, Any] | None:
        """Look up a course summary by case- and hyphen-insensitive ID."""
        norm_id = normalize_id(raw_id)
        if not norm_id:
            return None
        with self._lock:
            row = self._conn.execute(
                "SELECT * FROM courses WHERE course_id = ?;", (norm_id,)
            ).fetchone()
            return _row_to_summary(row) if row is not None else None

    def download_course(self, raw_id: str) -> tuple[dict[str, Any], dict[str, Any]] | None:
        """Atomically increment plays and return (summary, document)."""
        norm_id = normalize_id(raw_id)
        if not norm_id:
            return None
        with self._lock:
            with self._conn:
                cursor = self._conn.execute(
                    "UPDATE courses SET plays = plays + 1 WHERE course_id = ?;",
                    (norm_id,),
                )
                if cursor.rowcount == 0:
                    return None
                row = self._conn.execute(
                    "SELECT * FROM courses WHERE course_id = ?;", (norm_id,)
                ).fetchone()
            if row is None:
                return None
            document = json.loads(row["document_json"])
            return _row_to_summary(row), document

    def record_play(self, raw_id: str) -> int | None:
        """Atomically increment plays for a course and return the updated count."""
        norm_id = normalize_id(raw_id)
        if not norm_id:
            return None
        with self._lock:
            with self._conn:
                cursor = self._conn.execute(
                    "UPDATE courses SET plays = plays + 1 WHERE course_id = ?;",
                    (norm_id,),
                )
                if cursor.rowcount == 0:
                    return None
                row = self._conn.execute(
                    "SELECT plays FROM courses WHERE course_id = ?;", (norm_id,)
                ).fetchone()
            return int(row["plays"]) if row is not None else None

    def _generate_unique_room_code(self) -> str:
        for _ in range(32):
            candidate = generate_room_code()
            exists = self._conn.execute(
                "SELECT 1 FROM rooms WHERE room_code = ?;", (candidate,)
            ).fetchone()
            if exists is None:
                return candidate
        raise RuntimeError("Failed to generate a unique room code.")

    def purge_expired_rooms(self, now_epoch: float | None = None) -> int:
        """Delete expired room directory entries and return the deleted count."""
        now = time.time() if now_epoch is None else float(now_epoch)
        with self._lock:
            with self._conn:
                cursor = self._conn.execute(
                    "DELETE FROM rooms WHERE expires_epoch <= ?;", (now,)
                )
                return int(cursor.rowcount)

    def count_active_rooms(self, now_epoch: float | None = None) -> int:
        """Purge expired entries and return the count of currently active rooms."""
        now = time.time() if now_epoch is None else float(now_epoch)
        with self._lock:
            self.purge_expired_rooms(now)
            row = self._conn.execute("SELECT COUNT(*) FROM rooms;").fetchone()
            return int(row[0]) if row is not None else 0

    def register_room(
        self,
        payload: dict[str, Any],
        *,
        client_ip: str = "",
        ttl_sec: float = DEFAULT_ROOM_TTL_SEC,
        now_epoch: float | None = None,
    ) -> tuple[dict[str, Any], str]:
        """Validate and register a multiplayer room in the directory."""
        if not isinstance(payload, dict):
            raise CourseValidationError("Room payload must be a JSON object.")

        mode = str(payload.get("mode", "versus")).strip().lower()
        if mode not in VALID_ROOM_MODES:
            raise CourseValidationError(f"Unsupported room mode: {mode!r}.")

        raw_port = payload.get("port")
        if isinstance(raw_port, bool) or not isinstance(raw_port, (int, float)):
            raise CourseValidationError("port must be an integer between 1 and 65535.")
        port = int(raw_port)
        if port < 1 or port > 65535:
            raise CourseValidationError("port must be between 1 and 65535.")

        raw_max = payload.get("max_players", 4)
        if isinstance(raw_max, bool) or not isinstance(raw_max, (int, float)):
            raise CourseValidationError("max_players must be an integer between 2 and 4.")
        max_players = int(raw_max)
        if max_players < 2 or max_players > 4:
            raise CourseValidationError("max_players must be between 2 and 4.")

        raw_count = payload.get("player_count", 1)
        if isinstance(raw_count, bool) or not isinstance(raw_count, (int, float)):
            raise CourseValidationError("player_count must be an integer.")
        player_count = int(raw_count)
        if player_count < 1 or player_count > max_players:
            raise CourseValidationError(
                f"player_count must be between 1 and {max_players}."
            )

        host_address = str(payload.get("host_address", "")).strip()
        if not host_address:
            host_address = _clean_client_ip(client_ip)
        if not host_address:
            raise CourseValidationError("host_address is required.")
        host_address = host_address[:128]

        state = str(payload.get("state", "lobby")).strip().lower()
        if state not in VALID_ROOM_STATES:
            state = "lobby"

        room_name = str(payload.get("room_name", "SMMNE Room")).strip()[:48] or "SMMNE Room"
        host_name = str(payload.get("host_name", "Host")).strip()[:32] or "Host"
        default_profile = "online_coop" if mode == "coop" else "smb1_versus"
        rules_profile = str(payload.get("rules_profile", default_profile)).strip()[:32] or default_profile
        course_id = format_display_id(str(payload.get("course_id", ""))) if payload.get("course_id") else ""
        course_title = str(payload.get("course_title", "")).strip()[:64]
        is_dedicated = 1 if bool(payload.get("is_dedicated", False)) else 0

        now = time.time() if now_epoch is None else float(now_epoch)
        expires = now + max(1.0, float(ttl_sec))
        host_secret = secrets.token_hex(16)

        with self._lock:
            self.purge_expired_rooms(now)
            room_code = self._generate_unique_room_code()
            display_code = format_room_code(room_code)
            with self._conn:
                self._conn.execute(
                    """
                    INSERT INTO rooms (
                        room_code, display_code, room_name, host_name,
                        host_address, port, mode, rules_profile,
                        max_players, player_count, state,
                        course_id, course_title, is_dedicated,
                        host_secret, updated_epoch, expires_epoch
                    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
                    """,
                    (
                        room_code,
                        display_code,
                        room_name,
                        host_name,
                        host_address,
                        port,
                        mode,
                        rules_profile,
                        max_players,
                        player_count,
                        state,
                        course_id,
                        course_title,
                        is_dedicated,
                        host_secret,
                        now,
                        expires,
                    ),
                )
            row = self._conn.execute(
                "SELECT * FROM rooms WHERE room_code = ?;", (room_code,)
            ).fetchone()
            assert row is not None
            return _row_to_room_summary(row), host_secret

    def list_rooms(
        self,
        *,
        mode: str = "",
        state: str = "",
        has_open_slot: bool = False,
        limit: int = 30,
        now_epoch: float | None = None,
    ) -> tuple[list[dict[str, Any]], int]:
        """List active rooms filtered by mode, state, and slot availability."""
        now = time.time() if now_epoch is None else float(now_epoch)
        where_clauses: list[str] = ["expires_epoch > ?"]
        params: list[Any] = [now]

        mode_filter = mode.strip().lower() if isinstance(mode, str) else ""
        if mode_filter and mode_filter != "any":
            where_clauses.append("mode = ?")
            params.append(mode_filter)

        state_filter = state.strip().lower() if isinstance(state, str) else ""
        if state_filter and state_filter != "any":
            where_clauses.append("state = ?")
            params.append(state_filter)

        if has_open_slot:
            where_clauses.append("player_count < max_players")

        where_sql = f"WHERE {' AND '.join(where_clauses)}"
        safe_limit = min(max(int(limit), 1), 100)

        with self._lock:
            self.purge_expired_rooms(now)
            total_row = self._conn.execute(
                f"SELECT COUNT(*) FROM rooms {where_sql};", params
            ).fetchone()
            total = int(total_row[0]) if total_row is not None else 0
            rows = self._conn.execute(
                f"SELECT * FROM rooms {where_sql} "
                "ORDER BY player_count DESC, updated_epoch DESC LIMIT ?;",
                [*params, safe_limit],
            ).fetchall()
            return [_row_to_room_summary(row) for row in rows], total

    def get_room(
        self, raw_code: str, *, now_epoch: float | None = None
    ) -> dict[str, Any] | None:
        """Look up an active room by normalized room code."""
        norm_code = normalize_id(raw_code)
        if not norm_code:
            return None
        now = time.time() if now_epoch is None else float(now_epoch)
        with self._lock:
            self.purge_expired_rooms(now)
            row = self._conn.execute(
                "SELECT * FROM rooms WHERE room_code = ?;", (norm_code,)
            ).fetchone()
            return _row_to_room_summary(row) if row is not None else None

    def heartbeat_room(
        self,
        raw_code: str,
        host_secret: str,
        updates: dict[str, Any] | None = None,
        *,
        ttl_sec: float = DEFAULT_ROOM_TTL_SEC,
        now_epoch: float | None = None,
    ) -> dict[str, Any]:
        """Refresh a room TTL and optionally update count, state, or course metadata."""
        norm_code = normalize_id(raw_code)
        if not norm_code:
            raise KeyError("Room not found.")
        now = time.time() if now_epoch is None else float(now_epoch)
        payload = updates if isinstance(updates, dict) else {}

        with self._lock:
            self.purge_expired_rooms(now)
            row = self._conn.execute(
                "SELECT * FROM rooms WHERE room_code = ?;", (norm_code,)
            ).fetchone()
            if row is None:
                raise KeyError("Room not found.")
            if not host_secret or not secrets.compare_digest(
                str(row["host_secret"]), str(host_secret)
            ):
                raise PermissionError("Invalid host_secret.")

            max_players = int(row["max_players"])
            player_count = int(row["player_count"])
            if "player_count" in payload:
                raw_count = payload["player_count"]
                if isinstance(raw_count, bool) or not isinstance(raw_count, (int, float)):
                    raise CourseValidationError("player_count must be an integer.")
                player_count = max(1, min(max_players, int(raw_count)))

            state = str(row["state"])
            if "state" in payload:
                cand_state = str(payload["state"]).strip().lower()
                if cand_state in VALID_ROOM_STATES:
                    state = cand_state

            rules_profile = str(row["rules_profile"])
            if "rules_profile" in payload and str(payload["rules_profile"]).strip():
                rules_profile = str(payload["rules_profile"]).strip()[:32]

            course_id = str(row["course_id"])
            if "course_id" in payload:
                raw_cid = str(payload["course_id"]).strip()
                course_id = format_display_id(raw_cid) if raw_cid else ""

            course_title = str(row["course_title"])
            if "course_title" in payload:
                course_title = str(payload["course_title"]).strip()[:64]

            expires = now + max(1.0, float(ttl_sec))
            with self._conn:
                self._conn.execute(
                    """
                    UPDATE rooms
                    SET player_count = ?, state = ?, rules_profile = ?,
                        course_id = ?, course_title = ?,
                        updated_epoch = ?, expires_epoch = ?
                    WHERE room_code = ?;
                    """,
                    (
                        player_count,
                        state,
                        rules_profile,
                        course_id,
                        course_title,
                        now,
                        expires,
                        norm_code,
                    ),
                )
            updated = self._conn.execute(
                "SELECT * FROM rooms WHERE room_code = ?;", (norm_code,)
            ).fetchone()
            assert updated is not None
            return _row_to_room_summary(updated)

    def close_room(
        self,
        raw_code: str,
        host_secret: str,
        *,
        now_epoch: float | None = None,
    ) -> bool:
        """Remove a room from the directory when authorized with host_secret."""
        norm_code = normalize_id(raw_code)
        if not norm_code:
            return False
        now = time.time() if now_epoch is None else float(now_epoch)
        with self._lock:
            self.purge_expired_rooms(now)
            row = self._conn.execute(
                "SELECT host_secret FROM rooms WHERE room_code = ?;", (norm_code,)
            ).fetchone()
            if row is None:
                return False
            if not host_secret or not secrets.compare_digest(
                str(row["host_secret"]), str(host_secret)
            ):
                raise PermissionError("Invalid host_secret.")
            with self._conn:
                self._conn.execute(
                    "DELETE FROM rooms WHERE room_code = ?;", (norm_code,)
                )
            return True
