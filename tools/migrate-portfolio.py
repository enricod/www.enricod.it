#!/usr/bin/env python3
"""One-shot: photographs/portfolio/ -> a headless Hugo bundle.

The 0010-0050 filename prefixes encode the running order on the homepage.
Hugo orders page resources by filename, so those prefixes determine the
running order; the explicit `resources` list only attaches captions, it
does not reorder anything.

These seven frames are also present in the mongolia gallery. Storing them
twice is deliberate: the homepage selection is its own artefact and must
survive a gallery being reorganised. See the design spec.
"""
import shutil
from pathlib import Path

SRC = Path("photographs/portfolio")
DST = Path("content/portfolio")

CAPTION = "Mongolia, 2016"


def main():
    DST.mkdir(parents=True, exist_ok=True)

    images = sorted(SRC.glob("*.jpg"))
    for img in images:
        shutil.copy2(img, DST / img.name)

    lines = ["---", "title: Portfolio", "build:",
             "  render: never", "  list: never", "resources:"]
    for img in images:
        lines.append(f"  - src: {img.name}")
        lines.append(f"    title: '{CAPTION}'")
    lines.append("---")
    (DST / "index.md").write_text("\n".join(lines) + "\n", encoding="utf-8")

    print(f"portfolio: {len(images)} images")


if __name__ == "__main__":
    main()
