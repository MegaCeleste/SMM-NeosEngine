"""Remove mechanical GML syntax from production Godot scripts."""

import argparse
from collections import Counter
import re

from gmlib import PORT

GDSCRIPT_TEXT = re.compile(
    r'""".*?"""|\'\'\'.*?\'\'\'|"(?:\\.|[^"\\\n])*"|\'(?:\\.|[^\'\\\n])*\'|#[^\n]*',
    re.DOTALL,
)
READERS = {"0": "x", "1": "y", "2": "width", "3": "height", "13": "port_width", "14": "port_height"}
WRITERS = {"2": "set_width", "3": "set_height"}
GET_VIEW = re.compile(rf"Scr\.__view_get\(self, \(int\(({'|'.join(READERS)})\) << int\(0\)\), 0\.0\)")
SET_VIEW = re.compile(rf"Scr\.__view_set\(self, \(int\(({'|'.join(WRITERS)})\) << int\(0\)\), 0\.0, ")
STYLE_NAMES = {"SMB", "SMB3", "SMW", "NSMBU", "SMB2"}
FLOAT = r"-?\d+\.0(?![\w.])"
STATE = r"\bG\.(apariencia|powerup)\b"
COMPARE = r"\s*(?:==|!=|<=|>=|<|>)\s*"
STATE_LITERAL = re.compile(rf"{STATE}(?:{COMPARE}|\s*=(?!=)\s*)({FLOAT})(?=\s*(?:$|[)\]:,]|(?:and|or)\b))")
STATE_MATCH = re.compile(rf"^(\t*)match {STATE}:\s*$")
FLOAT_PATTERN = re.compile(rf"^\s*{FLOAT}(?:\s*,\s*{FLOAT})*\s*:\s*$")
CORE = {"obj_" + name for name in ("physicsparent", "enemyparent", "blockparent", "holdparent",
                                    "mario", "levelmanager", "editormanager")}


def mask(text: str) -> str:
    return GDSCRIPT_TEXT.sub(lambda match: re.sub(r"[^\n]", " ", match[0]), text)


def double_parentheses(code: str) -> set[int]:
    """Drop one pair only when both pairs enclose the same single-line expression."""
    stack: list[int] = []
    redundant: set[int] = set()
    for index, char in enumerate(code):
        if char == "(":
            stack.append(index)
        elif char == ")" and stack:
            opening = stack.pop()
            if not stack or stack[-1] != opening - 1 or code[index + 1:index + 2] != ")":
                continue
            if opening in redundant or index in redundant:
                continue
            redundant.update((opening, index))
    return redundant


def edit_line(
    line: str, code: str, states: dict[str, dict[str, str]], clean_parentheses: bool, match_field: str | None,
) -> tuple[str, Counter[str]]:
    edits: list[tuple[int, int, str]] = []
    counts: Counter[str] = Counter()
    for pattern, methods, kind in ((GET_VIEW, READERS, "view_get"), (SET_VIEW, WRITERS, "view_set")):
        for match in pattern.finditer(code):
            method = methods[match[1]]
            args = "0)" if kind == "view_get" else "0, "
            edits.append((*match.span(), f"ViewGeometry.{method}({args}"))
            counts[kind] += 1

    def name_literal(start: int, end: int, field: str, value: str) -> None:
        constant = states[field].get(value)
        if constant is None:
            return
        edits.append((start, end, f"Scr.{constant}"))
        counts[field] += 1

    for match in STATE_LITERAL.finditer(code):
        name_literal(*match.span(2), *match.groups())
    if match_field is not None and FLOAT_PATTERN.fullmatch(code):
        for match in re.finditer(FLOAT, code):
            name_literal(*match.span(), match_field, match[0])

    for start, end, replacement in sorted(set(edits), reverse=True):
        line = line[:start] + replacement + line[end:]
        code = code[:start] + replacement + code[end:]
    if clean_parentheses:
        indices = double_parentheses(code)
        line = "".join(char for index, char in enumerate(line) if index not in indices)
        counts["parenthesis_pairs"] += len(indices) // 2
    return line, counts


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--apply", action="store_true", help="Write changes to the port")
    options = parser.parse_args()
    facade = (PORT / "scripts/scr.gd").read_text(encoding="utf-8")
    definitions = re.findall(r"^const (\w+): float = (-?\d+\.0)$", facade, re.M)
    states = {
        "apariencia": {value: name for name, value in definitions if name in STYLE_NAMES},
        "powerup": {value: name for name, value in definitions if name.startswith("cs_")},
    }
    totals = Counter()
    for path in sorted(PORT.rglob("*.gd")):
        folders = path.relative_to(PORT).parts[:-1]
        if folders[:1] == ("tests",) or any(part.startswith((".", "_draft")) for part in folders):
            continue
        original = path.read_bytes()
        source = original.decode("utf-8")
        lines = []
        match_scopes: list[tuple[int, str]] = []
        pairs = zip(source.splitlines(keepends=True), mask(source).splitlines(keepends=True), strict=True)
        for number, (line, code) in enumerate(pairs, start=1):
            depth = len(code) - len(code.lstrip("\t"))
            if code.strip():
                while match_scopes and depth <= match_scopes[-1][0]:
                    match_scopes.pop()
            match_field = match_scopes[-1][1] if match_scopes and depth == match_scopes[-1][0] + 1 else None
            if selector := STATE_MATCH.fullmatch(code):
                match_scopes.append((depth, selector[2]))
            edited, counts = edit_line(line, code, states, path.stem in CORE, match_field)
            if len(line.rstrip("\r\n")) <= 120 < len(edited.rstrip("\r\n")):
                totals["new_long_lines"] += 1
                print(f"{path.relative_to(PORT)}:{number}: {edited.strip()}")
            totals.update(counts)
            lines.append(edited)
        output = "".join(lines).encode("utf-8")
        if options.apply and output != original:
            path.write_bytes(output)
    for category, count in sorted(totals.items()):
        print(f"{category}: {count}")


if __name__ == "__main__":
    main()
