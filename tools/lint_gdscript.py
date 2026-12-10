"""Check GDScript style against the baseline and enforce runtime boundaries."""

import argparse
from collections import Counter
from hashlib import sha256
import json
from pathlib import Path
import re
import sys

from gdtoolkit.linter import DEFAULT_CONFIG, lint_code
from gdtoolkit.linter.problem import Problem
from lark.exceptions import UnexpectedInput


ROOT = Path(__file__).resolve().parents[1]
PORT = ROOT / "port"
BASELINE = Path(__file__).with_name("gdscript_lint_baseline.json")
CONFIG = {**DEFAULT_CONFIG, "max-line-length": 120}
COMMENTS_AND_STRINGS = re.compile(
    r"\"{3}[\s\S]*?\"{3}|'{3}[\s\S]*?'{3}|\"(?:\\.|[^\"\\\n])*\"|'(?:\\.|[^'\\\n])*'|#[^\n]*"
)
GAMEPLAY_REFERENCE = re.compile(r"\b(?:A\s*\.\s*(?:obj|rm)_\w+|G\s*\.\s*\w+)\b")
GAMEPLAY_CLASS = re.compile(r"\b\w+\b")
CLASS_NAME = re.compile(r"(?m)^class_name[ \t]+(\w+)")
GAMEPLAY_PATH = re.compile(r"res://(?:objects|rooms)/[^'\"]*")
NET_PATH = re.compile(r"res://net/[^'\"]*")
ENGINE_CONSTRUCTOR = r"\b(Timer|AnimatedSprite2D)\s*\.\s*new\s*\("
ENGINE_TICK = re.compile(
    r"(?m)^[ \t]*func\s+(_(?:physics_)?process)\s*\(|" + ENGINE_CONSTRUCTOR
)
FROZEN_ZONES = {"objects", "scripts"}
MODERN_ENGINE_TICK = re.compile(r"\b_(?:physics_)?process\b|" + ENGINE_CONSTRUCTOR)
MODERN_LEGACY_EVENT = re.compile(r"\b(?:_user_\d+\b|event_user\s*\(|GM\s*\.\s*other\b)")
MODERN_GLOBAL = re.compile(r"\bG\s*\.\s*(\w+)")
MODERN_GLOBAL_DOMAINS = {"config", "level", "session", "editor"}
MODERN_UNTYPED_NULL = re.compile(r"\bvar\s+\w+\s*(?::\s*)?=\s*null\b(?=[ \t]*(?:[;\n]|$))")


def boundary_problems(
    path: Path,
    source: str,
    gameplay_classes: set[str],
    net_classes: set[str] | None = None,
) -> list[Problem]:
    location = path.relative_to(PORT).parts
    net_set = net_classes or set()
    problems = []

    def report(rule: str, token: str, offset: int) -> None:
        problems.append(Problem(rule, token, source.count("\n", 0, offset) + 1, 1))

    def mask(match: re.Match) -> str:
        if location[0] == "gm" and not match[0].startswith("#"):
            for hit in GAMEPLAY_PATH.finditer(match[0]):
                report("runtime-gameplay-path", hit[0], match.start() + hit.start())
            for hit in NET_PATH.finditer(match[0]):
                report("runtime-net-path", hit[0], match.start() + hit.start())
            inner = match[0][1:-1]
            if inner in gameplay_classes:
                report("runtime-gameplay-name", inner, match.start())
            if inner in net_set:
                report("runtime-net-name", inner, match.start())
        return re.sub(r"[^\n]", " ", match[0])

    if location[0] not in ("gm", "objects", "content"):
        return problems
    code = COMMENTS_AND_STRINGS.sub(mask, source)
    if location[0] == "gm":
        for hit in GAMEPLAY_REFERENCE.finditer(code):
            report("runtime-gameplay-reference", re.sub(r"\s+", "", hit[0]), hit.start())
        if path.name != "a.gd":
            for hit in GAMEPLAY_CLASS.finditer(GAMEPLAY_REFERENCE.sub(mask, code)):
                if hit[0] in gameplay_classes:
                    report("runtime-gameplay-class", hit[0], hit.start())
                if hit[0] in net_set:
                    report("runtime-net-class", hit[0], hit.start())
    elif location[0] == "objects":
        for hit in ENGINE_TICK.finditer(code):
            report("actor-engine-tick", hit[1] or hit[2], hit.start())
    else:
        for hit in MODERN_ENGINE_TICK.finditer(code):
            report("modern-engine-tick", re.sub(r"\s+", "", hit[0]), hit.start())
        if location[:2] != ("content", "base"):
            for hit in MODERN_LEGACY_EVENT.finditer(code):
                report("modern-legacy-event", re.sub(r"\s+", "", hit[0]), hit.start())
        for hit in MODERN_GLOBAL.finditer(code):
            if hit[1] not in MODERN_GLOBAL_DOMAINS:
                report("modern-flat-global", f"G.{hit[1]}", hit.start())
        for hit in MODERN_UNTYPED_NULL.finditer(code):
            report("modern-untyped-null", "Declare an explicit type for null initialization", hit.start())
    return problems


def problem_key(problem: Problem) -> str:
    if problem.name.startswith(("runtime-gameplay-", "runtime-net-", "actor-engine-")):
        return f"{problem.name}: {problem.description}"
    return problem.name


def save_baseline(entries: dict) -> None:
    lines = [
        f"  {json.dumps(path)}: {json.dumps(entry, sort_keys=True, separators=(',', ':'))}"
        for path, entry in entries.items()
    ]
    BASELINE.write_text("{\n" + ",\n".join(lines) + "\n}\n", encoding="utf-8")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--initialize-baseline", action="store_true", help="Create the one-time P0 baseline")
    options = parser.parse_args()
    if options.initialize_baseline and BASELINE.exists():
        parser.error("The baseline already exists. Review and update existing entries directly.")
    baseline = {} if options.initialize_baseline else json.loads(BASELINE.read_text(encoding="utf-8"))
    entries = {}
    checked = 0
    errors = 0
    paths = []
    for path in sorted(PORT.rglob("*.gd")):
        directories = path.relative_to(PORT).parts[:-1]
        if directories and directories[0] not in FROZEN_ZONES | {"content"} and any(
            part.startswith((".", "_draft")) for part in directories
        ):
            continue
        paths.append(path)
    object_paths = [path for path in paths if path.relative_to(PORT).parts[0] == "objects"]
    gameplay_classes = {path.stem for path in object_paths}
    for path in object_paths:
        if declaration := CLASS_NAME.search(path.read_text(encoding="utf-8")):
            gameplay_classes.add(declaration[1])
    net_paths = [path for path in paths if path.relative_to(PORT).parts[0] == "net"]
    net_classes = {path.stem for path in net_paths}
    for path in net_paths:
        if declaration := CLASS_NAME.search(path.read_text(encoding="utf-8")):
            net_classes.add(declaration[1])
    for path in paths:
        name = path.relative_to(ROOT).as_posix()
        zone = path.relative_to(PORT).parts[0]
        if zone in FROZEN_ZONES and name not in baseline and not options.initialize_baseline:
            print(f"{name}:1: New script in a frozen directory. Use port/content/ or a bridge directory"
                  " (legacy-freeze-new-script)", file=sys.stderr)
            errors += 1
        source = path.read_text(encoding="utf-8")
        digest = sha256(source.encode("utf-8")).hexdigest()
        known = baseline.get(name, {})
        # Enforce hard boundaries before consulting hashes or baseline allowances.
        boundaries = boundary_problems(path, source, gameplay_classes, net_classes) if zone in ("gm", "content") else []
        for problem in boundaries:
            print(f"{name}:{problem.line}: {problem.description} ({problem.name})", file=sys.stderr)
            errors += 1
        if known.get("sha256") == digest:
            continue
        checked += 1
        try:
            problems = lint_code(source, CONFIG)
        except UnexpectedInput as error:
            problems = [Problem("gdtoolkit-parse", str(error).splitlines()[0], error.line, error.column)]
        if zone == "objects":
            problems.extend(boundary_problems(path, source, gameplay_classes))
        entries[name] = {"sha256": digest, "counts": dict(Counter(map(problem_key, problems)))}
        if options.initialize_baseline:
            continue
        remaining = Counter(known.get("counts", {}))
        for problem in problems:
            key = problem_key(problem)
            if remaining[key] > 0 and key != "gdtoolkit-parse":
                remaining[key] -= 1
                continue
            print(f"{name}:{problem.line}: {problem.description} ({problem.name})", file=sys.stderr)
            errors += 1
    if options.initialize_baseline and not errors:
        save_baseline(entries)
    print(f"GDScript lint: {checked} files checked, {errors} new violations")
    return int(errors > 0)


if __name__ == "__main__":
    sys.exit(main())
