"""Validate the Godot texture import settings for HD UI SVGs."""

from pathlib import Path
import re


ASSETS = Path(__file__).resolve().parents[1] / "port" / "ui" / "assets"


def main() -> int:
    invalid = []
    assets = sorted(ASSETS.rglob("*.svg"))
    for asset in assets:
        sidecar = asset.with_suffix(".svg.import")
        if not sidecar.is_file():
            invalid.append(f"{asset.relative_to(ASSETS)} has no .import file")
            continue
        settings = sidecar.read_text(encoding="utf-8")
        scale = re.search(r"^svg/scale=(\d+(?:\.\d+)?)$", settings, re.MULTILINE)
        if (
            not re.search(r'^importer="texture"$', settings, re.MULTILINE)
            or scale is None
            or float(scale[1]) < 2.0
            or not re.search(r"^mipmaps/generate=true$", settings, re.MULTILINE)
        ):
            invalid.append(f"{sidecar.relative_to(ASSETS)} needs the Texture importer, SVG scale >= 2.0, and mipmaps")
    if not assets:
        invalid.append("No HD UI SVG assets found")
    if invalid:
        print("\n".join(invalid))
        return 1
    print(f"HD UI SVG imports: {len(assets)} passed")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
