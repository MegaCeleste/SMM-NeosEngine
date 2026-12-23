"""Unit and integration tests for the self-hosted Course World backend."""

from __future__ import annotations

import json
from pathlib import Path
import tempfile
import threading
import unittest
from urllib.error import HTTPError
from urllib.request import Request, urlopen

from server.course_world.app import DEFAULT_SEED_DIR, create_server
from server.course_world.storage import ID_ALPHABET, format_display_id, normalize_id


def _make_sample_document(
    *,
    title: str = "Test Upload Course",
    author: str = "UnitTester",
    style: str = "smw",
    theme: str = "ground",
    difficulty: str = "normal",
    description: str = "Minimal valid Schema v1 course for tests.",
) -> dict:
    return {
        "schema_version": 1,
        "meta": {
            "title": title,
            "author": author,
            "description": description,
            "created_utc": "2026-12-22T12:00:00Z",
            "tags": [0, 5],
            "difficulty": difficulty,
        },
        "settings": {
            "game_style": style,
            "theme": theme,
            "night_mode": False,
            "time_limit": 300,
            "autoscroll_speed": 0,
            "width": 640,
            "start_ground_y": 352,
            "goal_pos": [480, 352],
            "water": {"level": 416, "limit": 416, "speed": 0.2},
            "clear_condition": None,
            "meteorites": False,
            "retile_ground": True,
        },
        "tiles": [{"x": x, "y": 352, "variant": 0} for x in range(112, 480, 16)],
        "entities": [
            {
                "id": "smmne:coin",
                "x": 240,
                "y": 304,
                "props": {"wings": False, "parachute": False},
            }
        ],
        "links": [],
    }


class CourseWorldServerTests(unittest.TestCase):
    def setUp(self) -> None:
        self._tmpdir = tempfile.TemporaryDirectory()
        self._db_path = Path(self._tmpdir.name) / "course_world.db"
        self._server = create_server(
            host="127.0.0.1",
            port=0,
            db_path=self._db_path,
            seed_dir=DEFAULT_SEED_DIR,
            max_level_bytes=4096,
            read_only=False,
        )
        host, port = self._server.server_address[:2]
        self._base_url = f"http://{host}:{port}"
        self._thread = threading.Thread(target=self._server.serve_forever, daemon=True)
        self._thread.start()

    def tearDown(self) -> None:
        self._server.shutdown()
        self._server.server_close()
        self._thread.join(timeout=5.0)
        self._tmpdir.cleanup()

    def _request_json(
        self,
        method: str,
        path: str,
        body: dict | bytes | None = None,
        headers: dict[str, str] | None = None,
    ) -> tuple[int, dict]:
        req_headers = dict(headers or {})
        data: bytes | None = None
        if isinstance(body, dict):
            data = json.dumps(body).encode("utf-8")
            req_headers.setdefault("Content-Type", "application/json")
        elif isinstance(body, bytes):
            data = body
            req_headers.setdefault("Content-Type", "application/json")
        req = Request(f"{self._base_url}{path}", data=data, method=method, headers=req_headers)
        try:
            with urlopen(req, timeout=5.0) as resp:
                return resp.status, json.loads(resp.read().decode("utf-8"))
        except HTTPError as err:
            with err:
                payload = json.loads(err.read().decode("utf-8"))
                return err.code, payload

    def test_seed_wal_and_idempotence(self) -> None:
        self.assertEqual(self._server.storage.journal_mode(), "wal")
        self.assertEqual(self._server.storage.count_courses(), 4)
        # Re-seeding a non-empty database must be a no-op.
        self.assertEqual(self._server.storage.seed_from_directory(DEFAULT_SEED_DIR), 0)
        self.assertEqual(self._server.storage.count_courses(), 4)

    def test_health_endpoint(self) -> None:
        status, data = self._request_json("GET", "/api/v1/health")
        self.assertEqual(status, 200)
        self.assertTrue(data["ok"])
        self.assertEqual(data["service"], "smmne-course-world")
        self.assertEqual(data["version"], 1)
        self.assertEqual(data["course_count"], 4)
        self.assertEqual(data["active_rooms"], 0)

    def test_list_courses_tabs_filters_and_pagination(self) -> None:
        status, pop = self._request_json("GET", "/api/v1/courses?tab=popular")
        self.assertEqual(status, 200)
        self.assertTrue(pop["ok"])
        self.assertEqual(pop["total"], 4)
        likes = [c["likes"] for c in pop["courses"]]
        self.assertEqual(likes, sorted(likes, reverse=True))

        status, newest = self._request_json("GET", "/api/v1/courses?tab=new")
        self.assertEqual(status, 200)
        self.assertEqual(newest["total"], 4)
        created = [c["created_utc"] for c in newest["courses"]]
        self.assertEqual(created, sorted(created, reverse=True))

        status, search = self._request_json("GET", "/api/v1/courses?tab=search&q=cavern")
        self.assertEqual(status, 200)
        self.assertEqual(search["total"], 1)
        self.assertEqual(search["courses"][0]["style"], "SMB3")

        status, by_id = self._request_json("GET", "/api/v1/courses?tab=search&q=smm001003")
        self.assertEqual(status, 200)
        self.assertEqual(by_id["total"], 1)
        self.assertEqual(by_id["courses"][0]["display_id"], "SMM-001-003")

        status, by_style = self._request_json("GET", "/api/v1/courses?style=nsmbu")
        self.assertEqual(status, 200)
        self.assertEqual(by_style["total"], 1)
        self.assertEqual(by_style["courses"][0]["theme"], "sky")

        status, by_diff = self._request_json("GET", "/api/v1/courses?difficulty=expert")
        self.assertEqual(status, 200)
        self.assertEqual(by_diff["total"], 1)
        self.assertEqual(by_diff["courses"][0]["style"], "SMW")

        status, page = self._request_json("GET", "/api/v1/courses?tab=new&limit=2&offset=1")
        self.assertEqual(status, 200)
        self.assertEqual(page["total"], 4)
        self.assertEqual(len(page["courses"]), 2)
        self.assertEqual(
            [c["course_id"] for c in page["courses"]],
            [c["course_id"] for c in newest["courses"][1:3]],
        )

        status, bad_limit = self._request_json("GET", "/api/v1/courses?limit=abc")
        self.assertEqual(status, 400)
        self.assertFalse(bad_limit["ok"])

    def test_lookup_normalization_and_404(self) -> None:
        self.assertEqual(normalize_id("smm-001 001"), "SMM001001")
        self.assertEqual(format_display_id("smm001001"), "SMM-001-001")

        for variant in ("SMM-001-001", "smm-001-001", "SMM001001", "smm%20001%20001"):
            status, data = self._request_json("GET", f"/api/v1/courses/{variant}")
            self.assertEqual(status, 200, f"failed for {variant}")
            self.assertTrue(data["ok"])
            self.assertEqual(data["course"]["course_id"], "SMM001001")
            self.assertEqual(data["course"]["display_id"], "SMM-001-001")

        status, missing = self._request_json("GET", "/api/v1/courses/NOPE99999")
        self.assertEqual(status, 404)
        self.assertFalse(missing["ok"])

    def test_download_and_play_increment_counter(self) -> None:
        status, before = self._request_json("GET", "/api/v1/courses/SMM-001-002")
        self.assertEqual(status, 200)
        initial_plays = before["course"]["plays"]

        status, dl = self._request_json("GET", "/api/v1/courses/smm-001-002/download")
        self.assertEqual(status, 200)
        self.assertTrue(dl["ok"])
        self.assertEqual(dl["course"]["plays"], initial_plays + 1)
        self.assertEqual(dl["document"]["schema_version"], 1)
        self.assertEqual(dl["document"]["settings"]["game_style"], "smb3")

        status, play = self._request_json("POST", "/api/v1/courses/SMM001002/play")
        self.assertEqual(status, 200)
        self.assertTrue(play["ok"])
        self.assertEqual(play["plays"], initial_plays + 2)

        status, missing = self._request_json("POST", "/api/v1/courses/MISSING99/play")
        self.assertEqual(status, 404)
        self.assertFalse(missing["ok"])

    def test_upload_validation_and_size_limit(self) -> None:
        # Wrapped upload payload.
        doc = _make_sample_document(title="Skyline Run", style="nsmbu", theme="sky")
        status, created = self._request_json("POST", "/api/v1/courses", {"document": doc})
        self.assertEqual(status, 201)
        self.assertTrue(created["ok"])
        cid = created["course"]["course_id"]
        self.assertEqual(len(cid), 9)
        for ch in cid:
            self.assertIn(ch, ID_ALPHABET)
        for forbidden in ("O", "I", "0", "1"):
            self.assertNotIn(forbidden, cid)

        # Uploaded course is immediately retrievable.
        status, fetched = self._request_json("GET", f"/api/v1/courses/{cid}/download")
        self.assertEqual(status, 200)
        self.assertEqual(fetched["course"]["title"], "Skyline Run")
        self.assertEqual(fetched["document"]["settings"]["theme"], "sky")

        # Raw Schema v1 document upload.
        raw_doc = _make_sample_document(title="Raw Upload", style="smb", theme="ground")
        status, raw_created = self._request_json("POST", "/api/v1/courses", raw_doc)
        self.assertEqual(status, 201)
        self.assertEqual(raw_created["course"]["title"], "Raw Upload")

        # Invalid schema_version -> 400.
        bad_doc = _make_sample_document()
        bad_doc["schema_version"] = 2
        status, err = self._request_json("POST", "/api/v1/courses", bad_doc)
        self.assertEqual(status, 400)
        self.assertFalse(err["ok"])

        # Malformed JSON -> 400.
        status, err = self._request_json("POST", "/api/v1/courses", b"{not-json")
        self.assertEqual(status, 400)
        self.assertFalse(err["ok"])

        # Oversized payload -> 413.
        oversized = _make_sample_document(title="Huge Course")
        oversized["tiles"] = [{"x": i * 16, "y": 352, "variant": 0} for i in range(250)]
        status, err = self._request_json("POST", "/api/v1/courses", oversized)
        self.assertEqual(status, 413)
        self.assertFalse(err["ok"])

    def test_read_only_rejects_uploads(self) -> None:
        ro_db = Path(self._tmpdir.name) / "ro.db"
        ro_server = create_server(
            host="127.0.0.1",
            port=0,
            db_path=ro_db,
            seed_dir=DEFAULT_SEED_DIR,
            read_only=True,
        )
        host, port = ro_server.server_address[:2]
        ro_thread = threading.Thread(target=ro_server.serve_forever, daemon=True)
        ro_thread.start()
        try:
            body = json.dumps(_make_sample_document()).encode("utf-8")
            req = Request(
                f"http://{host}:{port}/api/v1/courses",
                data=body,
                method="POST",
                headers={"Content-Type": "application/json"},
            )
            with self.assertRaises(HTTPError) as ctx:
                urlopen(req, timeout=5.0)
            self.assertEqual(ctx.exception.code, 403)
            with ctx.exception as err:
                payload = json.loads(err.read().decode("utf-8"))
            self.assertFalse(payload["ok"])
        finally:
            ro_server.shutdown()
            ro_server.server_close()
            ro_thread.join(timeout=5.0)

    def test_room_directory_lifecycle_filters_and_auth(self) -> None:
        # Register without host_address -> falls back to client IP.
        status, reg = self._request_json(
            "POST",
            "/api/v1/rooms",
            {
                "room_name": "Versus Lobby",
                "host_name": "MarioHost",
                "port": 17777,
                "mode": "versus",
                "max_players": 4,
                "player_count": 1,
                "course_id": "SMM-001-001",
                "course_title": "Mushroom Plains",
            },
        )
        self.assertEqual(status, 201)
        self.assertTrue(reg["ok"])
        secret = reg["host_secret"]
        room = reg["room"]
        code = room["room_code"]
        self.assertEqual(len(code), 6)
        self.assertEqual(room["display_code"], f"{code[:3]}-{code[3:]}")
        self.assertEqual(room["host_address"], "127.0.0.1")
        self.assertEqual(room["course_id"], "SMM-001-001")
        self.assertNotIn("host_secret", room)

        # Register a second full coop room.
        status, reg2 = self._request_json(
            "POST",
            "/api/v1/rooms",
            {
                "room_name": "Full Coop",
                "host_name": "LuigiHost",
                "host_address": "192.168.1.20",
                "port": 17778,
                "mode": "coop",
                "max_players": 2,
                "player_count": 2,
            },
        )
        self.assertEqual(status, 201)
        code2 = reg2["room"]["room_code"]
        secret2 = reg2["host_secret"]

        # /health reflects active rooms.
        status, health = self._request_json("GET", "/api/v1/health")
        self.assertEqual(status, 200)
        self.assertEqual(health["active_rooms"], 2)

        # Lookup normalizes hyphens and case.
        status, found = self._request_json("GET", f"/api/v1/rooms/{code[:3].lower()}-{code[3:].lower()}")
        self.assertEqual(status, 200)
        self.assertEqual(found["room"]["room_code"], code)

        # Filtering by mode and open_only.
        status, open_vs = self._request_json("GET", "/api/v1/rooms?mode=versus&open_only=1")
        self.assertEqual(status, 200)
        self.assertEqual(open_vs["total"], 1)
        self.assertEqual(open_vs["rooms"][0]["room_code"], code)

        status, open_coop = self._request_json("GET", "/api/v1/rooms?mode=coop&open_only=1")
        self.assertEqual(status, 200)
        self.assertEqual(open_coop["total"], 0)

        # Wrong secret rejected (403).
        status, bad_hb = self._request_json(
            "POST",
            f"/api/v1/rooms/{code}/heartbeat",
            {"host_secret": "wrong", "player_count": 2},
        )
        self.assertEqual(status, 403)
        self.assertFalse(bad_hb["ok"])

        # Valid heartbeat updates player count and state.
        status, ok_hb = self._request_json(
            "POST",
            f"/api/v1/rooms/{code}/heartbeat",
            {
                "host_secret": secret,
                "player_count": 3,
                "state": "in_match",
                "course_title": "Molten Fortress",
            },
        )
        self.assertEqual(status, 200)
        self.assertEqual(ok_hb["room"]["player_count"], 3)
        self.assertEqual(ok_hb["room"]["state"], "in_match")
        self.assertEqual(ok_hb["room"]["course_title"], "Molten Fortress")

        # Close rooms with proper auth (POST /close and DELETE).
        status, bad_close = self._request_json(
            "POST", f"/api/v1/rooms/{code}/close", {"host_secret": "bad"}
        )
        self.assertEqual(status, 403)
        self.assertFalse(bad_close["ok"])

        status, closed = self._request_json(
            "POST", f"/api/v1/rooms/{code}/close", {"host_secret": secret}
        )
        self.assertEqual(status, 200)
        self.assertTrue(closed["ok"])

        status, closed2 = self._request_json(
            "DELETE", f"/api/v1/rooms/{code2}?host_secret={secret2}"
        )
        self.assertEqual(status, 200)
        self.assertTrue(closed2["ok"])

        status, missing = self._request_json("GET", f"/api/v1/rooms/{code}")
        self.assertEqual(status, 404)
        self.assertFalse(missing["ok"])

        # TTL expiration purges stale rooms.
        self._server.storage.register_room(
            {"port": 19999, "mode": "versus", "host_address": "127.0.0.1"},
            ttl_sec=10.0,
            now_epoch=1000.0,
        )
        self.assertEqual(self._server.storage.count_active_rooms(now_epoch=1005.0), 1)
        self.assertEqual(self._server.storage.count_active_rooms(now_epoch=1015.0), 0)

    def test_read_only_rejects_room_registration(self) -> None:
        ro_db = Path(self._tmpdir.name) / "ro_rooms.db"
        ro_server = create_server(
            host="127.0.0.1",
            port=0,
            db_path=ro_db,
            seed_dir=DEFAULT_SEED_DIR,
            read_only=True,
        )
        host, port = ro_server.server_address[:2]
        ro_thread = threading.Thread(target=ro_server.serve_forever, daemon=True)
        ro_thread.start()
        try:
            body = json.dumps({"port": 17777, "mode": "versus"}).encode("utf-8")
            req = Request(
                f"http://{host}:{port}/api/v1/rooms",
                data=body,
                method="POST",
                headers={"Content-Type": "application/json"},
            )
            with self.assertRaises(HTTPError) as ctx:
                urlopen(req, timeout=5.0)
            self.assertEqual(ctx.exception.code, 403)
            with ctx.exception as err:
                payload = json.loads(err.read().decode("utf-8"))
            self.assertFalse(payload["ok"])
        finally:
            ro_server.shutdown()
            ro_server.server_close()
            ro_thread.join(timeout=5.0)


if __name__ == "__main__":
    unittest.main()
