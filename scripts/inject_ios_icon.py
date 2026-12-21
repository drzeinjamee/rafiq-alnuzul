#!/usr/bin/env python3
"""Inject the app icon into the generated iOS AppIcon set.

Usage:
    python3 scripts/inject_ios_icon.py <master-icon-1024.png> <AppIcon.appiconset dir>

The platform folders (ios/) are generated at build time by `flutter create`,
so the icon cannot live in the repo's ios/ folder. This script reads the
generated Contents.json, and for every entry that names a file it renders that
exact file at the exact pixel size (size x scale) from the master 1024x1024
icon. If the set has no 1024 marketing entry, one is added.

Resizing uses Pillow when importable and falls back to macOS `sips`
(always present on Codemagic Mac build machines), so the build has no
pip dependency.
"""

import json
import subprocess
import sys
from pathlib import Path


def pixel_size(entry):
    w_pt = float(entry["size"].split("x")[0])
    scale = float(entry.get("scale", "1x").rstrip("x"))
    return int(round(w_pt * scale))


def resize_with_pil(master: Path, dest: Path, px: int) -> bool:
    try:
        from PIL import Image
    except ImportError:
        return False
    with Image.open(master) as im:
        im = im.convert("RGB")
        im.resize((px, px), Image.LANCZOS).save(dest, "PNG")
    return True


def resize_with_sips(master: Path, dest: Path, px: int) -> bool:
    result = subprocess.run(
        ["sips", "-z", str(px), str(px), str(master), "--out", str(dest)],
        capture_output=True,
    )
    return result.returncode == 0 and dest.exists()


def main() -> int:
    if len(sys.argv) != 3:
        print(__doc__)
        return 2
    master = Path(sys.argv[1])
    iconset = Path(sys.argv[2])
    contents_path = iconset / "Contents.json"
    if not master.exists():
        print(f"master icon not found: {master}")
        return 1
    if not contents_path.exists():
        print(f"Contents.json not found: {contents_path}")
        return 1

    contents = json.loads(contents_path.read_text())
    images = contents.setdefault("images", [])

    # Guarantee a 1024x1024 marketing icon entry exists.
    if not any(pixel_size(e) == 1024 and "filename" in e for e in images if "size" in e):
        images.append(
            {
                "filename": "Icon-App-1024x1024@1x.png",
                "idiom": "universal",
                "platform": "ios",
                "scale": "1x",
                "size": "1024x1024",
            }
        )

    made = []
    for entry in images:
        filename = entry.get("filename")
        if not filename or "size" not in entry:
            continue
        px = pixel_size(entry)
        dest = iconset / filename
        if resize_with_pil(master, dest, px) or resize_with_sips(master, dest, px):
            made.append(f"{filename} ({px}px)")
        else:
            print(f"FAILED to render {filename} at {px}px (no PIL, no sips)")
            return 1

    contents_path.write_text(json.dumps(contents, indent=2))
    print(f"icon injected: {len(made)} files -> {', '.join(made)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
