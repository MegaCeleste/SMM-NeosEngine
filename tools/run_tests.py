"""Run OpenWE's cumulative headless test tiers or a single suite."""

import argparse
from collections import deque
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass
import os
from pathlib import Path
from queue import Empty, Queue
import re
import shutil
import subprocess
import sys
import tempfile
from threading import Thread
from time import monotonic
from typing import Callable, TextIO


ROOT = Path(__file__).resolve().parents[1]
PORT = ROOT / "port"
WINDOWS_GODOT = Path(r"C:\!application\tools\Godot\Godot_v4.7.2-stable_win64.exe")
CHECK_LOAD_TIMEOUT = 600 if os.name == "nt" else 180
CORE_SUITE_TIMEOUT = 180 if os.name == "nt" else 60
ENEMY_OTHER_TIMEOUT = 900
FAILURE = re.compile(
    r"SCRIPT ERROR|Parse Error|LOAD-FAILED|^\s*FAIL(?:[:\s]|$)|"
    r"Pages in use exist at exit|ObjectDB.*leak|resources? still in use at exit|"
    r"RID.*(?:leak|allocations? of type)"
)


@dataclass(frozen=True)
class Suite:
    name: str
    timeout: int = 60
    args: tuple[str, ...] = ()
    scene_path: str = ""

    @property
    def label(self) -> str:
        return " ".join((self.name, *self.args))


TIERS = (
    (Suite("check_load", CHECK_LOAD_TIMEOUT),),
    tuple(Suite(name, CORE_SUITE_TIMEOUT) for name in (
        "test_main", "test_track5b_entities", "test_midpoint_knockback", "test_boot", "test_level", "test_boss_damage",
        "test_output_layout", "test_interpolation_logic", "test_settings", "test_settings_ui",
        "test_level_codec", "test_global_state", "test_local_player_slots", "test_m0_multiplayer_prereqs",
        "test_mp_transfer", "test_mp_sync_smoke", "test_localization",
        "test_theme_registry", "test_powerup_registry", "test_native_assets", "test_generic_editor_entity",
        "test_modern_content",
    )) + (
        Suite("test_entity_registry", 180),
        Suite("test_player", 180, ("behavior",)),
        Suite("test_native_ui", 180),
        Suite("test_hd_ui_shell", 180),
        Suite("test_hd_title_menu", 180),
        Suite("test_hd_coursebot", 180),
        Suite("test_hd_editor_overlay", 180),
        Suite("test_hd_category_wheel", 180),
        Suite("test_hd_course_world", 180),
        Suite("test_course_world_http", 180),
        Suite("test_course_world_upload", 180),
        Suite("test_course_world_multiplayer", 180),
        Suite("test_hd_ui_polish", 180),
        Suite("test_mp_m5_ui", 180, scene_path="multiplayer/test_mp_m5_ui"),
        Suite("test_mp_runtime_e2e", 180, scene_path="multiplayer/test_mp_runtime_e2e"),
    ),
    (
        Suite("test_specials", 900),
        Suite("test_items", 900),
        Suite("test_enemies", ENEMY_OTHER_TIMEOUT, ("other",)),
        Suite("test_player", 300),
        *(Suite("test_enemies", 600, (group,)) for group in ("land", "castle", "airship", "water")),
        Suite("test_bosses", 180),
        *(Suite(name, 180) for name in (
            "test_editor", "test_editor_resources", "test_batch10_flow", "test_batch11",
            "test_guardabot_capacity", "test_guest", "test_pause", "test_end_screens", "test_gb_detail",
        )),
        *(Suite(name, 180, scene_path=f"multiplayer/{name}") for name in (
            "test_mp_alea_blocks", "test_mp_alea_warps", "test_mp_alea_ownership", "test_mp_alea_endgame",
            "test_mp_m4_weak_net", "test_mp_style_interactions", "test_mp_coop_flow",
        )),
    ),
)
SUITES = {suite.name: suite for tier in TIERS for suite in tier}
SUITES["test_enemies"] = Suite("test_enemies", 1800)


def resolve_godot(explicit: str | None) -> Path:
    override = explicit or os.environ.get("GODOT_BIN")
    candidate = override or shutil.which("godot")
    if candidate is None and os.name == "nt":
        candidate = str(WINDOWS_GODOT)
    if candidate is None:
        raise ValueError("Godot was not found. Use --godot or set GODOT_BIN.")
    path = Path(shutil.which(candidate) or candidate).resolve()
    if not path.is_file():
        raise ValueError(f"Godot executable does not exist: {path}")
    # The Windows console launcher starts a second process that would outlive a timeout.
    if os.name == "nt" and path.stem.endswith("_console"):
        engine = path.with_stem(path.stem.removesuffix("_console"))
        if engine.is_file():
            return engine
    return path


def read_output(stream: TextIO, lines: Queue[str | None]) -> None:
    try:
        for line in stream:
            lines.put(line)
    finally:
        lines.put(None)


def run_command(command: list[str], timeout: int, env: dict[str, str], scan: bool = True) -> str:
    """Return an empty string on success, or a failure reason and log tail."""
    deadline = monotonic() + timeout
    tail: deque[str] = deque(maxlen=60)
    lines: Queue[str | None] = Queue()
    result = ""
    try:
        with subprocess.Popen(
            command, cwd=ROOT, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
            text=True, encoding="utf-8", errors="replace",
        ) as process:
            reader = Thread(target=read_output, args=(process.stdout, lines), daemon=True)
            reader.start()
            try:
                while True:
                    remaining = deadline - monotonic()
                    if remaining <= 0:
                        raise Empty
                    line = lines.get(timeout=remaining)
                    if line is None:
                        break
                    tail.append(line)
                    if scan and FAILURE.search(line):
                        result = f"Failure in Godot log: {line.strip()}"
                        break
                if not result:
                    code = process.wait(timeout=max(0, deadline - monotonic()))
                    if code:
                        result = f"Exit code {code}"
            except (Empty, subprocess.TimeoutExpired):
                result = f"Timed out after {timeout}s"
            finally:
                if process.poll() is None:
                    process.kill()
                process.wait()
                reader.join()
                while not lines.empty():
                    line = lines.get_nowait()
                    if line is not None:
                        tail.append(line)
    except OSError as error:
        return str(error)
    return f"{result}\n{''.join(tail)}".rstrip() if result else ""


def run_godot(godot: Path, args: list[str], timeout: int) -> str:
    command = [str(godot), "--headless", "--path", str(PORT), *args]
    with tempfile.TemporaryDirectory(prefix="openwe-tests-") as data:
        env = dict(os.environ, APPDATA=data, LOCALAPPDATA=data, XDG_DATA_HOME=data, XDG_CONFIG_HOME=data)
        return run_command(command, timeout, env)


def run_suite(godot: Path, suite: Suite) -> str:
    rel_scene = suite.scene_path or suite.name
    args = [f"res://tests/{rel_scene}.tscn"]
    if suite.args:
        args.extend(("--", *suite.args))
    return run_godot(godot, args, suite.timeout)


def run_check(label: str, check: Callable[[], str]) -> tuple[str, float, bool]:
    print(f"Running {label}", flush=True)
    start = monotonic()
    failure = check()
    if failure:
        print(f"{label}: {failure}", file=sys.stderr, flush=True)
    return label, monotonic() - start, not failure


def print_results(results: list[tuple[str, float, bool]]) -> int:
    print(f"\n{'Suite':<27} {'Seconds':>8}  Result")
    for label, duration, passed in results:
        print(f"{label:<27} {duration:8.2f}  {'PASS' if passed else 'FAIL'}")
    return int(not all(passed for _, _, passed in results))


def run_checks(godot: Path, tier: int | None, name: str | None, refresh_import: bool) -> int:
    results = []
    if refresh_import or not (PORT / ".godot/global_script_class_cache.cfg").is_file():
        results.append(run_check("import", lambda: run_godot(godot, ["--import", "--quit"], 900)))
        if not results[-1][2]:
            return print_results(results)

    def check_suite(suite: Suite) -> tuple[str, float, bool]:
        return run_check(suite.label, lambda: run_suite(godot, suite))

    if tier is None:
        results.append(check_suite(SUITES[name]))
    else:
        results.append(run_check("gdscript lint", lambda: run_command(
            [sys.executable, str(ROOT / "tools/lint_gdscript.py")], 180, dict(os.environ), scan=False,
        )))
        results.append(run_check("HD UI SVG imports", lambda: run_command(
            [sys.executable, str(ROOT / "tools/check_hd_ui_imports.py")], 30, dict(os.environ), scan=False,
        )))
        for group in TIERS[:min(tier + 1, 2)]:
            results.extend(map(check_suite, group))
        if tier == 2:
            # Each process reads the imported project and writes to its own user data directory.
            with ThreadPoolExecutor(max_workers=min(4, os.cpu_count() or 1)) as pool:
                results.extend(pool.map(check_suite, TIERS[2]))
    return print_results(results)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    selection = parser.add_mutually_exclusive_group(required=True)
    selection.add_argument("--tier", type=int, choices=range(len(TIERS)))
    selection.add_argument("--suite", choices=sorted(SUITES))
    parser.add_argument("--godot", help="Godot executable (overrides GODOT_BIN)")
    parser.add_argument("--import", dest="refresh_import", action="store_true", help="Refresh imported assets first")
    options = parser.parse_args()
    try:
        godot = resolve_godot(options.godot)
    except ValueError as error:
        parser.error(str(error))

    return run_checks(godot, options.tier, options.suite, options.refresh_import)


if __name__ == "__main__":
    sys.exit(main())
