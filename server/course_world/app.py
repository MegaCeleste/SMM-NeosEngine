"""Zero-dependency Python 3 HTTP REST API v1 server for SMMNE Course World."""

from __future__ import annotations

import argparse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
from pathlib import Path
import sys
from typing import Any, Sequence
from urllib.parse import parse_qs, unquote, urlparse

try:
    from .storage import (
        CourseConflictError,
        CourseValidationError,
        CourseWorldStorage,
        DEFAULT_ROOM_TTL_SEC,
    )
except ImportError:
    from storage import (  # type: ignore[no-redef]
        CourseConflictError,
        CourseValidationError,
        CourseWorldStorage,
        DEFAULT_ROOM_TTL_SEC,
    )

REPO_ROOT = Path(__file__).resolve().parents[2]
DEFAULT_DB_PATH = Path(__file__).resolve().parent / "data" / "course_world.db"
DEFAULT_SEED_DIR = REPO_ROOT / "port" / "data" / "featured_courses"
DEFAULT_MAX_LEVEL_BYTES = 524288
MAX_ROOM_PAYLOAD_BYTES = 16384
SERVICE_NAME = "smmne-course-world"
API_VERSION = 1


class CourseWorldHTTPServer(ThreadingHTTPServer):
    """ThreadingHTTPServer holding shared CourseWorldStorage and configuration."""

    daemon_threads = True
    allow_reuse_address = True

    def __init__(
        self,
        server_address: tuple[str, int],
        handler_class: type[BaseHTTPRequestHandler],
        *,
        storage: CourseWorldStorage,
        max_level_bytes: int = DEFAULT_MAX_LEVEL_BYTES,
        read_only: bool = False,
        room_ttl_sec: float = DEFAULT_ROOM_TTL_SEC,
    ) -> None:
        self.storage = storage
        self.max_level_bytes = max(1, int(max_level_bytes))
        self.read_only = bool(read_only)
        self.room_ttl_sec = max(1.0, float(room_ttl_sec))
        super().__init__(server_address, handler_class)

    def server_close(self) -> None:
        try:
            super().server_close()
        finally:
            self.storage.close()


class CourseWorldRequestHandler(BaseHTTPRequestHandler):
    """HTTP request handler implementing Course World REST API v1."""

    protocol_version = "HTTP/1.1"
    server: CourseWorldHTTPServer

    def log_message(self, format: str, *args: Any) -> None:  # noqa: A002
        # Keep stdout clean for scripts/tests; write concise logs to stderr.
        sys.stderr.write(f"[course-world] {self.address_string()} - {format % args}\n")

    def _send_json(self, status_code: int, payload: dict[str, Any]) -> None:
        body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        self.send_response(status_code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Methods", "GET, POST, DELETE, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type")
        self.end_headers()
        self.wfile.write(body)

    def _send_error_json(self, status_code: int, message: str) -> None:
        self._send_json(status_code, {"ok": False, "error": message})

    def do_OPTIONS(self) -> None:  # noqa: N802
        self.send_response(204)
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Methods", "GET, POST, DELETE, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type")
        self.send_header("Content-Length", "0")
        self.end_headers()

    def _read_json_body(self, max_bytes: int) -> dict[str, Any] | None:
        raw_length = self.headers.get("Content-Length")
        if raw_length is None:
            self._send_error_json(400, "Missing Content-Length header.")
            return None
        try:
            content_length = int(raw_length)
        except ValueError:
            self._send_error_json(400, "Invalid Content-Length header.")
            return None
        if content_length < 0:
            self._send_error_json(400, "Invalid Content-Length header.")
            return None
        if content_length > max_bytes:
            self._send_error_json(
                413,
                f"Payload exceeds maximum allowed size of {max_bytes} bytes.",
            )
            return None
        raw_body = self.rfile.read(min(content_length, max_bytes + 1))
        if len(raw_body) > max_bytes:
            self._send_error_json(
                413,
                f"Payload exceeds maximum allowed size of {max_bytes} bytes.",
            )
            return None
        try:
            payload = json.loads(raw_body.decode("utf-8"))
        except (UnicodeDecodeError, json.JSONDecodeError) as exc:
            self._send_error_json(400, f"Invalid JSON payload: {exc}")
            return None
        if not isinstance(payload, dict):
            self._send_error_json(400, "Request body must be a JSON object.")
            return None
        return payload

    def _client_ip(self) -> str:
        forwarded = self.headers.get("X-Forwarded-For", "").strip()
        if forwarded:
            return forwarded.split(",")[0].strip()
        return str(self.client_address[0]) if self.client_address else ""

    def do_GET(self) -> None:  # noqa: N802
        parsed = urlparse(self.path)
        path = parsed.path.rstrip("/") or "/"

        if path == "/api/v1/health":
            self._send_json(
                200,
                {
                    "ok": True,
                    "service": SERVICE_NAME,
                    "version": API_VERSION,
                    "course_count": self.server.storage.count_courses(),
                    "active_rooms": self.server.storage.count_active_rooms(),
                },
            )
            return

        if path == "/api/v1/rooms":
            self._handle_list_rooms(parse_qs(parsed.query, keep_blank_values=False))
            return

        if path.startswith("/api/v1/rooms/"):
            rest = path[len("/api/v1/rooms/") :]
            parts = [unquote(part) for part in rest.split("/") if part]
            if len(parts) == 1:
                room = self.server.storage.get_room(parts[0])
                if room is None:
                    self._send_error_json(404, "Room not found.")
                    return
                self._send_json(200, {"ok": True, "room": room})
                return

        if path == "/api/v1/courses":
            self._handle_list_courses(parse_qs(parsed.query, keep_blank_values=False))
            return

        if path.startswith("/api/v1/courses/"):
            rest = path[len("/api/v1/courses/") :]
            parts = [unquote(part) for part in rest.split("/") if part]
            if len(parts) == 1:
                course = self.server.storage.get_course(parts[0])
                if course is None:
                    self._send_error_json(404, "Course not found.")
                    return
                self._send_json(200, {"ok": True, "course": course})
                return
            if len(parts) == 2 and parts[1] == "download":
                result = self.server.storage.download_course(parts[0])
                if result is None:
                    self._send_error_json(404, "Course not found.")
                    return
                summary, document = result
                self._send_json(
                    200,
                    {"ok": True, "course": summary, "document": document},
                )
                return

        self._send_error_json(404, "Endpoint not found.")

    def do_POST(self) -> None:  # noqa: N802
        parsed = urlparse(self.path)
        path = parsed.path.rstrip("/") or "/"

        if path == "/api/v1/courses":
            self._handle_upload_course()
            return

        if path == "/api/v1/rooms":
            self._handle_register_room()
            return

        if path.startswith("/api/v1/rooms/"):
            rest = path[len("/api/v1/rooms/") :]
            parts = [unquote(part) for part in rest.split("/") if part]
            if len(parts) == 2 and parts[1] == "heartbeat":
                self._handle_room_heartbeat(parts[0])
                return
            if len(parts) == 2 and parts[1] == "close":
                self._handle_room_close(parts[0])
                return

        if path.startswith("/api/v1/courses/"):
            rest = path[len("/api/v1/courses/") :]
            parts = [unquote(part) for part in rest.split("/") if part]
            if len(parts) == 2 and parts[1] == "play":
                plays = self.server.storage.record_play(parts[0])
                if plays is None:
                    self._send_error_json(404, "Course not found.")
                    return
                self._send_json(200, {"ok": True, "plays": plays})
                return

        self._send_error_json(404, "Endpoint not found.")

    def do_DELETE(self) -> None:  # noqa: N802
        parsed = urlparse(self.path)
        path = parsed.path.rstrip("/") or "/"
        if path.startswith("/api/v1/rooms/"):
            rest = path[len("/api/v1/rooms/") :]
            parts = [unquote(part) for part in rest.split("/") if part]
            if len(parts) == 1:
                self._handle_room_close(parts[0])
                return
        self._send_error_json(404, "Endpoint not found.")

    def _handle_list_rooms(self, params: dict[str, list[str]]) -> None:
        mode = params.get("mode", [""])[0]
        state = params.get("state", [""])[0]
        open_only_raw = params.get("open_only", ["0"])[0].strip().lower()
        has_open_slot = open_only_raw in ("1", "true", "yes")
        try:
            limit = int(params.get("limit", ["30"])[0])
        except ValueError:
            self._send_error_json(400, "limit must be an integer.")
            return
        if limit < 1:
            self._send_error_json(400, "limit must be >= 1.")
            return
        rooms, total = self.server.storage.list_rooms(
            mode=mode,
            state=state,
            has_open_slot=has_open_slot,
            limit=limit,
        )
        self._send_json(200, {"ok": True, "rooms": rooms, "total": total})

    def _handle_register_room(self) -> None:
        if self.server.read_only:
            self._send_error_json(403, "Server is running in read-only mode.")
            return
        payload = self._read_json_body(MAX_ROOM_PAYLOAD_BYTES)
        if payload is None:
            return
        try:
            room, host_secret = self.server.storage.register_room(
                payload,
                client_ip=self._client_ip(),
                ttl_sec=self.server.room_ttl_sec,
            )
        except CourseValidationError as exc:
            self._send_error_json(400, str(exc))
            return
        self._send_json(201, {"ok": True, "room": room, "host_secret": host_secret})

    def _handle_room_heartbeat(self, raw_code: str) -> None:
        payload = self._read_json_body(MAX_ROOM_PAYLOAD_BYTES)
        if payload is None:
            return
        host_secret = str(payload.get("host_secret", ""))
        try:
            room = self.server.storage.heartbeat_room(
                raw_code,
                host_secret,
                payload,
                ttl_sec=self.server.room_ttl_sec,
            )
        except KeyError:
            self._send_error_json(404, "Room not found.")
            return
        except PermissionError as exc:
            self._send_error_json(403, str(exc))
            return
        except CourseValidationError as exc:
            self._send_error_json(400, str(exc))
            return
        self._send_json(200, {"ok": True, "room": room})

    def _handle_room_close(self, raw_code: str) -> None:
        parsed = urlparse(self.path)
        query_params = parse_qs(parsed.query, keep_blank_values=False)
        host_secret = query_params.get("host_secret", [""])[0]
        raw_length = self.headers.get("Content-Length")
        if raw_length is not None:
            try:
                content_length = int(raw_length)
            except ValueError:
                self._send_error_json(400, "Invalid Content-Length header.")
                return
            if content_length > 0:
                payload = self._read_json_body(MAX_ROOM_PAYLOAD_BYTES)
                if payload is None:
                    return
                if "host_secret" in payload:
                    host_secret = str(payload.get("host_secret", ""))
        try:
            closed = self.server.storage.close_room(raw_code, host_secret)
        except PermissionError as exc:
            self._send_error_json(403, str(exc))
            return
        if not closed:
            self._send_error_json(404, "Room not found.")
            return
        self._send_json(200, {"ok": True})

    def _handle_list_courses(self, params: dict[str, list[str]]) -> None:
        tab = params.get("tab", ["popular"])[0]
        query = params.get("q", [""])[0]
        style = params.get("style", [""])[0]
        difficulty = params.get("difficulty", [""])[0]

        try:
            limit = int(params.get("limit", ["30"])[0])
            offset = int(params.get("offset", ["0"])[0])
        except ValueError:
            self._send_error_json(400, "limit and offset must be integers.")
            return

        if limit < 1 or offset < 0:
            self._send_error_json(400, "limit must be >= 1 and offset must be >= 0.")
            return

        courses, total = self.server.storage.list_courses(
            tab=tab,
            query=query,
            style=style,
            difficulty=difficulty,
            limit=limit,
            offset=offset,
        )
        self._send_json(200, {"ok": True, "courses": courses, "total": total})

    def _handle_upload_course(self) -> None:
        if self.server.read_only:
            self._send_error_json(403, "Server is running in read-only mode.")
            return

        raw_length = self.headers.get("Content-Length")
        if raw_length is None:
            self._send_error_json(400, "Missing Content-Length header.")
            return
        try:
            content_length = int(raw_length)
        except ValueError:
            self._send_error_json(400, "Invalid Content-Length header.")
            return
        if content_length < 0:
            self._send_error_json(400, "Invalid Content-Length header.")
            return
        if content_length > self.server.max_level_bytes:
            self._send_error_json(
                413,
                f"Payload exceeds maximum allowed size of {self.server.max_level_bytes} bytes.",
            )
            return

        raw_body = self.rfile.read(min(content_length, self.server.max_level_bytes + 1))
        if len(raw_body) > self.server.max_level_bytes:
            self._send_error_json(
                413,
                f"Payload exceeds maximum allowed size of {self.server.max_level_bytes} bytes.",
            )
            return

        try:
            payload = json.loads(raw_body.decode("utf-8"))
        except (UnicodeDecodeError, json.JSONDecodeError) as exc:
            self._send_error_json(400, f"Invalid JSON payload: {exc}")
            return

        if not isinstance(payload, dict):
            self._send_error_json(400, "Request body must be a JSON object.")
            return

        if "document" in payload:
            document = payload["document"]
            title = payload.get("title")
            author = payload.get("author")
            description = payload.get("description")
            difficulty = payload.get("difficulty")
            tags = payload.get("tags")
            course_id = payload.get("course_id")
        else:
            document = payload
            title = None
            author = None
            description = None
            difficulty = None
            tags = None
            course_id = None

        try:
            course = self.server.storage.insert_course(
                document,
                title=title,
                author=author,
                description=description,
                difficulty=difficulty,
                tags=tags,
                course_id=course_id,
            )
        except CourseValidationError as exc:
            self._send_error_json(400, str(exc))
            return
        except CourseConflictError as exc:
            self._send_error_json(409, str(exc))
            return

        self._send_json(201, {"ok": True, "course": course})


def create_server(
    host: str = "0.0.0.0",
    port: int = 8765,
    db_path: str | Path = DEFAULT_DB_PATH,
    seed_dir: str | Path | None = DEFAULT_SEED_DIR,
    max_level_bytes: int = DEFAULT_MAX_LEVEL_BYTES,
    read_only: bool = False,
    room_ttl_sec: float = DEFAULT_ROOM_TTL_SEC,
) -> CourseWorldHTTPServer:
    """Create and initialize a CourseWorldHTTPServer (supports ephemeral port 0)."""
    storage = CourseWorldStorage(db_path)
    try:
        if seed_dir is not None and str(seed_dir).strip() != "":
            storage.seed_from_directory(seed_dir)
        return CourseWorldHTTPServer(
            (host, int(port)),
            CourseWorldRequestHandler,
            storage=storage,
            max_level_bytes=max_level_bytes,
            read_only=read_only,
            room_ttl_sec=room_ttl_sec,
        )
    except Exception:
        storage.close()
        raise


def build_arg_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Run the self-hosted SMMNE Course World REST API v1 server."
    )
    parser.add_argument("--host", default="0.0.0.0", help="Bind address (default: 0.0.0.0)")
    parser.add_argument("--port", type=int, default=8765, help="Bind port (default: 8765)")
    parser.add_argument(
        "--db",
        default=str(DEFAULT_DB_PATH),
        help=f"SQLite database path (default: {DEFAULT_DB_PATH})",
    )
    parser.add_argument(
        "--seed-dir",
        default=str(DEFAULT_SEED_DIR),
        help=(
            "Directory of seed .smmne.json courses to import when DB is empty "
            f"(pass empty string to disable; default: {DEFAULT_SEED_DIR})"
        ),
    )
    parser.add_argument(
        "--max-level-bytes",
        type=int,
        default=DEFAULT_MAX_LEVEL_BYTES,
        help=f"Maximum POST upload size in bytes (default: {DEFAULT_MAX_LEVEL_BYTES})",
    )
    parser.add_argument(
        "--read-only",
        action="store_true",
        help="Disable POST /api/v1/courses uploads.",
    )
    return parser


def main(argv: Sequence[str] | None = None) -> int:
    args = build_arg_parser().parse_args(argv)
    seed_dir: str | None = args.seed_dir if args.seed_dir != "" else None
    server = create_server(
        host=args.host,
        port=args.port,
        db_path=args.db,
        seed_dir=seed_dir,
        max_level_bytes=args.max_level_bytes,
        read_only=args.read_only,
    )
    bind_host, bind_port = server.server_address[:2]
    print(
        f"SMMNE Course World API v1 listening on http://{bind_host}:{bind_port} "
        f"(courses={server.storage.count_courses()}, read_only={server.read_only})"
    )
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nShutting down Course World server...")
    finally:
        server.server_close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
