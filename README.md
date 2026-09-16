# www.enricod.it

Photographs by Enrico Donelli. A static site built with Hugo.

## Requirements

Hugo **extended** 0.146 or newer (`hugo version` must print `+extended`).
Nothing else — no Node, no PHP, no package manager.

Typeface: Inter v4.1 by Rasmus Andersson, SIL OFL 1.1 (`static/fonts/OFL.txt`).

## Working on it

```bash
hugo server      # http://localhost:1313, live reload
./test/run.sh    # clean build + assertions on the output
```

## Adding a gallery

Create `content/galleries/<name>/`, drop the photographs in at the largest
size you have, and add an `index.md`:

```yaml
---
title: Name
date: 2026-01-01
weight: 5
cover: one-of-the-photographs.jpg
summary: A sentence about the work.
resources:
  - src: some-photograph.jpg
    title: A caption
---
```

Hugo derives every thumbnail, `srcset` entry and WebP version at build
time. Never commit resized copies.

Photographs appear in filename order; the `resources:` list only attaches
captions, it does not reorder.

## Deploying

Shared hosting (TopHost), FTP over TLS — the build happens locally:

```bash
python3 deploy/ftp-deploy.py --dry-run   # show what it would do
python3 deploy/ftp-deploy.py             # publish
```

See [docs/DEPLOY.md](docs/DEPLOY.md).

## Documents

- [Design spec](docs/superpowers/specs/2026-09-16-hugo-rebuild-design.md)
- [Implementation plan](docs/superpowers/plans/2026-09-16-hugo-rebuild.md)
