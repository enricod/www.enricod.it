# Rebuilding www.enricod.it on Hugo

**Date:** 2026-09-16
**Status:** Design approved, pending spec review

## Why

The site is a 2016-era PHP application: four `.php` scripts rendering Smarty 3.1.29
templates, with Bootstrap 3 and jQuery vendored through Bower. Every one of those
dependencies is end-of-life, and the design reads as its age. Both are worth fixing.

Two goals, in the owner's words: the stack is EOL, and it looks dated. Publishing
new galleries is *not* a pain point today, so this project builds no content
tooling — but it must not foreclose the web admin planned for the near future.

## Decisions

| Area | Decision |
|---|---|
| Generator | Hugo (extended), replacing PHP + Smarty entirely |
| Hosting | ~~Existing VPS, nginx~~ → hosting condiviso TopHost, FTP su TLS (vedi correzione in *Build and deploy*) |
| Visual direction | "Gallery White" — white ground, small letterspaced type, images given the room |
| Homepage | One centred print, not full-bleed, 3px dark frame, prev/next arrows in the white margin |
| Autoplay | Removed (currently 5s). Manual advance only |
| Gallery page | Justified rows preserving true aspect ratios; click opens the large view |
| Portfolio | Its own bundle with its own image files, independent of the galleries |
| Dependencies | None. No Bootstrap, no jQuery, no blueimp-gallery, no Bower |

### Why Hugo over Astro/Eleventy

Longevity and image processing. Hugo is a single static binary with no
`node_modules` tree to rot — the site went eight years untouched and must survive
the next such gap. Its build-time image pipeline generates every derivative from
one source file, which removes the duplicated `small/`+`thumbs/` trees and is
exactly what the future admin needs: accept an upload, rebuild, done.

### Why justified rows

The galleries are not uniform, which the current design hides:

| Gallery | Count | Landscape | Portrait | Square |
|---|---|---|---|---|
| ethiopia | 21 | 17 | 4 | — |
| mongolia | 105 | 98 | 7 | — |
| padania | 8 | — | — | 8 |

The current site crops all 134 to 250×250, which destroys the composition of the
11 portrait frames and is faithful to Padania's square format only by accident.
Justified rows keep every frame's true proportions, and scale from 8 images to 105
without changing character.

The layout needs no JavaScript. Hugo exposes `.Width`/`.Height` at build time, so
each row is laid out with CSS `flex-grow` proportional to aspect ratio: with
`flex-basis` and `flex-grow` both proportional to the aspect, every item in a row
scales by a common factor, and `aspect-ratio` on the `<img>` makes the heights
agree exactly. `.justified::after { flex-grow: 999999 }` stops the last row
stretching. No layout shift, no library.

## Content model

```
content/
├── _index.md                  # homepage
├── about.md
├── portfolio/
│   ├── index.md               # headless; the 7 homepage prints
│   └── 0010-….jpg …           # 7 images
└── galleries/
    ├── _index.md
    ├── ethiopia/
    │   ├── index.md
    │   └── 0.jpg 3.jpg 11.jpg …      (21)
    ├── mongolia/                      (105)
    └── padania/                       (8)
```

A gallery's `index.md` replaces its `gallery.json`:

```yaml
---
title: Ethiopia
date: 2014-11-01
weight: 20
cover: 5.jpg
summary: Workshop con Nikos Economopoulos in Etiopia. Dieci giorni fantastici.
resources:
  - src: 0.jpg
    title: Addis Abeba
  - src: 11.jpg
    title: Wedding in Harar
---
```

`nome` → `title`, `desc` → `summary`, `coverImage` → `cover`, `images[].titolo` →
per-resource `title`. Gains over the JSON: explicit ordering via `weight`, a date,
and optional rather than mandatory captions.

`content/portfolio/` is a **headless bundle** (`build: {render: never, list: never}`):
its images and captions are managed like any gallery, but Hugo publishes no page
for it.

**Known duplication, accepted deliberately.** The seven portfolio images are the
same frames as seven Mongolia images — all shot July 2016, and
`0040-20160709-IMG_2630-Modifica.jpg` is Mongolia's own `coverImage`. Referencing
them from the galleries instead would avoid storing them twice, but was rejected:
the homepage selection is its own artefact, must survive a gallery being
reorganised, and must be able to feature a frame belonging to no gallery. The cost
is that re-editing such a frame means replacing it in two places.

## Image pipeline

One source file per photograph, at the best resolution available. Hugo derives
thumbnails, the large view, `srcset` entries for high-density screens, and WebP
alongside JPEG. Derivatives are cached in `resources/_gen/`, so only the first
build is slow.

Sources to keep:

- ethiopia, mongolia — the existing `small/` set (1024px long edge). The 250×250
  `thumbs/` are strictly worse and fully reconstructible; they are deleted.
- padania — the existing ~1280px squares.
- portfolio — the existing 1280×853 files.

275 image files become 141 (134 gallery + 7 portfolio).

Disk barely moves: 43 MB → 40 MB, because the 250×250 thumbnails total only
3.1 MB against the 38 MB `small/` set. The reason to delete them is that they are
a second copy to keep in step with the first, not that they are large.
Project-wide the change is ~51 MB → ~41 MB, and most of that is Smarty (1.9 MB)
and Bower (4.9 MB) rather than photographs.

**Re-exported originals are a drop-in.** If the Lightroom masters are located
later, copying them over the files in the bundle and rebuilding is the entire
procedure — no template or front-matter changes. At the planned display size the
current sources are already adequate, so this is an improvement, not a
prerequisite.

## Pages and templates

| Page | URL | Content |
|---|---|---|
| Home | `/` | One centred print from `portfolio/`, arrows, caption, `NN / 07` counter |
| Galleries | `/galleries/` | Cover per gallery at true aspect, title, count |
| Gallery | `/galleries/<name>/` | Title, count, `summary`, justified rows |
| About | `/about/` | Bio, Instagram and Flickr links |

The large view is shared by the homepage and the gallery lightbox: the same
centred, hairline-framed component, arrows either side, Escape to close, arrow
keys to step. It is a small amount of vanilla JS, not a library.

Typography is Inter, **self-hosted** through Hugo Pipes rather than loaded from
Google Fonts — the current site makes a third-party request on every page view for
`Special Elite`, which is both a privacy leak and a render-blocking dependency on
someone else's CDN.

On phones the arrows move below the image and rows reflow; nothing is fixed-width.

## URLs

301 redirects in nginx, since the site has been indexed since 2016:

| Today | New |
|---|---|
| `/index.php` | `/` |
| `/galleries.php` | `/galleries/` |
| `/gallery.php?g=<name>` | `/galleries/<name>/` |
| `/about.php` | `/about/` |

The query-string case needs a `map $arg_g $gallery_redirect` block — nginx
`location` does not match query strings.

Direct links to image *files* under `/photographs/…` will 404. **Decided: no
rewrite.** These are hotlinks rather than pages, and are left to fall away.

## Build and deploy

> **Correzione, 2026-09-16 (dopo la prima pubblicazione).** Questa sezione è
> sbagliata e resta qui solo come registro della decisione presa.
>
> Era costruita sulla premessa di un "VPS che controllo", indicata durante il
> brainstorming. Il sito sta in realtà su **hosting condiviso TopHost**:
> `ftp.enricod.it` e `www.enricod.it` sono la stessa macchina
> (`w-06.th.seeweb.it`), la porta 22 è chiusa, non c'è shell. Niente di quanto
> descritto qui sotto è realizzabile: non si può installare Hugo sul server, non
> si può toccare nginx, non esiste un `git push` che ricostruisca il sito.
>
> La procedura reale è in **[docs/DEPLOY.md](../../DEPLOY.md)**: build in
> locale, caricamento via FTP su TLS con `deploy/ftp-deploy.py`, redirect in
> `.htaccess` invece che in `nginx.conf`.
>
> Conseguenza sull'interfaccia di amministrazione descritta più avanti: su
> questo hosting **non è realizzabile come progettata**, perché richiede Hugo
> sul server per ricostruire il sito dopo un caricamento. Servirebbe spostare
> il sito su una macchina con shell propria.

Hugo is installed **on the VPS**. A bare repo there takes a `git push`, and a
`post-receive` hook runs `hugo`, writing to the directory nginx serves. `git push`
is the whole deploy.

Building locally and `rsync`-ing `public/` would work today, but Hugo has to be on
the VPS eventually regardless — the admin cannot rebuild the site without it — so
it is installed once, now.

The photographs are committed to git. At ~40 MB this is unremarkable and keeps one
source of truth that is deployed and backed up by the same mechanism. If
everything is later re-exported at 2400px (~200 MB), moving images to `rsync` is a
contained change.

## The future admin (out of scope, not foreclosed)

Not built here. Recorded so this design doesn't block it.

Shape: a small authenticated service on the VPS that accepts uploads, writes them
into `content/galleries/<name>/`, updates `index.md`, commits, and runs `hugo`.
Because Hugo derives every size from the original, the admin never resizes
anything — it only writes files.

**Consequence to accept up front:** once galleries can be created through a
browser, the VPS becomes the source of truth for content, not the laptop. Having
the admin commit what it writes keeps a single history; the owner runs `git pull`
to bring browser-made changes down locally.

## Migration

1. **`git init`.** The project is not under version control today, and the whole
   deploy story depends on it. `.gitignore` covers `public/`, `resources/_gen/`
   and `.superpowers/`.
2. Scaffold the Hugo site; install Hugo on the VPS.
3. Move `photographs/galleries/<g>/small/*` into `content/galleries/<g>/`.
4. Convert each `gallery.json` to front matter. **The three files disagree and must
   be normalised:** ethiopia uses `titolo`/`desc` for per-image captions while
   mongolia and padania use `caption`/`description`; mongolia has no top-level
   `desc`. Mongolia's and padania's `images` arrays contain a single placeholder
   entry of empty strings, which is discarded.
5. Move `photographs/portfolio/*` into `content/portfolio/`. The `0010`–`0050`
   filename prefixes currently encode running order; that order moves into
   explicit `resources` front matter.
6. Build templates and CSS.
7. Add a favicon. **There is none** — the repo contains no `favicon.ico`,
   `header.tpl` points at `../../favicon.ico` (above the docroot), and the live
   site returns 404 for it.
8. nginx: new root, 301 map, post-receive hook.
9. Delete: `smarty-3.1.29/`, `bower_components/`, `templates_c/`, `cache/`,
   `plugins/`, `configs/`, `milestone/` (empty, world-writable `0777`), all four
   `.php` files, `bower.json`, `templates/`, and the 134 `thumbs/` files.

Analytics is **dropped, with no replacement.** The footer carries `UA-136127-1`, a
Universal Analytics property; UA stopped processing data in July 2023, so this has
collected nothing for three years. Decided: the new site ships with no analytics
at all. Combined with self-hosted fonts, this means the site makes **no
third-party requests whatsoever** — nothing to consent to, nothing to disclose,
and no cookie banner.

## Verification

- All four old URLs 301 to their new equivalents.
- All 134 photographs appear, none cropped: portraits render portrait, Padania's
  squares render square.
- Homepage steps through all 7 prints with arrows and arrow keys; does not autoplay.
- Lightbox opens, steps, closes on Escape.
- Page renders correctly at 400px wide with no horizontal scroll.
- No network requests to any third-party host.
- `hugo` completes without errors from a clean checkout with no cache.

## Open questions

1. **Autoplay** — removed on recommendation; not explicitly confirmed by the owner.
   One line to restore.
2. **Originals** — whether high-resolution masters exist is still unknown. Does not
   block any work.
