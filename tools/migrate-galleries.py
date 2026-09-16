#!/usr/bin/env python3
"""One-shot: photographs/galleries/*/gallery.json -> Hugo page bundles.

The three source JSON files disagree with each other:
  - ethiopia uses  titolo/desc   for per-image metadata
  - mongolia and padania use  caption/description
  - mongolia has no top-level desc
  - mongolia and padania carry one placeholder image entry of empty strings

Gallery titles are not derived from the raw JSON 'nome' field (which is inconsistent:
lowercase 'mongolia', parenthetical years, duplicative of the 'date' metadata). Instead,
titles are explicit in META. This normalises all schemas to a consistent front matter.
"""
import json
import shutil
from pathlib import Path

SRC = Path("photographs/galleries")
DST = Path("content/galleries")

# Ordering on /galleries/ and a date for each body of work.
# Reverse chronological, with the in-progress essay first.
META = {
    "padania":  {"weight": 10, "date": "2016-01-01", "title": "Padania landscape",
                 "status": "in progress"},
    "mongolia": {"weight": 20, "date": "2016-07-09", "title": "Mongolia"},
    "ethiopia": {"weight": 30, "date": "2014-11-01", "title": "Ethiopia"},
}


def yaml_str(s):
    """Quote a scalar for YAML, escaping embedded single quotes."""
    return "'" + str(s).replace("'", "''") + "'"


def caption_of(entry):
    """Per-image caption, whichever key this file happens to use."""
    for key in ("titolo", "caption", "title"):
        v = (entry.get(key) or "").strip()
        if v:
            return v
    return ""


def main():
    DST.mkdir(parents=True, exist_ok=True)

    (DST / "_index.md").write_text(
        "---\ntitle: Galleries\n---\n", encoding="utf-8"
    )

    for name, meta in META.items():
        src_dir = SRC / name
        data = json.loads((src_dir / "gallery.json").read_text(encoding="utf-8"))
        out_dir = DST / name
        out_dir.mkdir(parents=True, exist_ok=True)

        # images
        moved = 0
        for img in sorted((src_dir / "small").glob("*.jpg")):
            shutil.copy2(img, out_dir / img.name)
            moved += 1

        # per-image captions, skipping placeholder entries
        resources = []
        for entry in data.get("images", []):
            filename = (entry.get("filename") or "").strip()
            if not filename:
                continue
            cap = caption_of(entry)
            if not cap:
                continue
            if not (out_dir / filename).exists():
                print(f"  warning: {name}: caption for missing file {filename}")
                continue
            resources.append((filename, cap))

        lines = ["---"]
        lines.append(f"title: {yaml_str(meta['title'])}")
        lines.append(f"date: {meta['date']}")
        lines.append(f"weight: {meta['weight']}")
        lines.append(f"cover: {data['coverImage'].strip()}")
        if meta.get("status"):
            lines.append(f"status: {yaml_str(meta['status'])}")
        summary = (data.get("desc") or "").strip()
        if summary:
            lines.append(f"summary: {yaml_str(summary)}")
        if resources:
            lines.append("resources:")
            for filename, cap in resources:
                lines.append(f"  - src: {filename}")
                lines.append(f"    title: {yaml_str(cap)}")
        lines.append("---")
        (out_dir / "index.md").write_text("\n".join(lines) + "\n", encoding="utf-8")

        print(f"{name}: {moved} images, {len(resources)} captions")


if __name__ == "__main__":
    main()
