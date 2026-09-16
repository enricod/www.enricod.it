# Hugo Rebuild Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the PHP + Smarty site at www.enricod.it with a static Hugo site that keeps every photograph, respects every aspect ratio, and ships with no third-party requests.

**Architecture:** Hugo page bundles hold the photographs and their metadata; Hugo's build-time image pipeline derives every thumbnail and `srcset` entry from one source file per photograph. Layouts are hand-written (no theme). The gallery grid is pure CSS — `flex-grow` proportional to aspect ratio, using dimensions Hugo knows at build time — so there is no layout library and no layout shift. A shell test harness builds the site and asserts on the generated HTML.

**Tech Stack:** Hugo extended 0.162.1, Go templates, vanilla CSS and JS, Python 3 for one-shot content migration, bash for tests, nginx for serving.

**Spec:** `docs/superpowers/specs/2026-09-16-hugo-rebuild-design.md`

## Global Constraints

- Hugo **extended** required (WebP encoding). Developed against **0.162.1**. Minimum 0.146 — layouts use the post-0.146 lookup (`layouts/baseof.html`, not `layouts/_default/baseof.html`).
- **No third-party network requests in output.** No CDNs, no Google Fonts, no analytics. Verified by a test.
- **No JavaScript libraries.** Vanilla JS only. No Bootstrap, jQuery, or blueimp-gallery.
- **Never upscale.** No generated image may exceed its source width.
- Every gallery image keeps its true aspect ratio. Nothing is cropped to square.
- Homepage does **not** autoplay.
- `test/run.sh` must pass before every commit.
- The site must build from a clean checkout with no cache: `rm -rf public resources/_gen && hugo`.
- Source counts that must survive migration: **ethiopia 21, mongolia 105, padania 8, portfolio 7**.

## File Structure

```
hugo.toml                       site config
assets/css/site.css             all styling (one file — the site is four page types)
assets/js/viewer.js             framed-print viewer: homepage stepper + lightbox
static/fonts/                   self-hosted Inter (woff2)
static/favicon.svg              favicon (none exists today)
layouts/
  baseof.html                   shell: head, nav, footer
  home.html                     homepage — one centred print
  page.html                     generic page (About)
  section.html                  generic section
  galleries/section.html        /galleries/ — covers
  galleries/page.html           /galleries/<name>/ — justified rows
  partials/head.html            meta, css, fonts
  partials/nav.html             Work · Galleries · About
  partials/foot.html            footer + js
  partials/imageset.html        srcset builder, never upscales
  partials/print.html           the framed-print component (shared: home + lightbox)
content/
  _index.md                     homepage
  about.md
  portfolio/                    headless bundle, 7 images
  galleries/_index.md
  galleries/{ethiopia,mongolia,padania}/
tools/
  migrate-galleries.py          one-shot: gallery.json -> front matter
  migrate-portfolio.py          one-shot: portfolio -> headless bundle
test/
  run.sh                        build, then run every check
  lib.sh                        assert helpers
  checks/*.sh                   assertions, one file per area
deploy/
  nginx.conf                    server block + 301 map
  post-receive                  git hook: build on push
docs/DEPLOY.md                  how to set the VPS up
```

`tools/` scripts are one-shot migrations. They are committed (they document how the content was derived) but are not part of the build.

---

### Task 1: Test harness and Hugo skeleton

**Files:**
- Create: `test/run.sh`, `test/lib.sh`, `test/checks/10-build.sh`
- Create: `hugo.toml`, `layouts/baseof.html`, `layouts/home.html`, `content/_index.md`

**Interfaces:**
- Consumes: nothing.
- Produces: `test/run.sh` (exit 0 = all pass); `ok`, `no`, `have_file`, `contains`, `lacks`, `count_is` shell functions in `test/lib.sh`, used by every later task.

- [ ] **Step 1: Write the test harness**

`test/lib.sh`:

```bash
# Assertion helpers. Sourced by run.sh; sets FAILED=1 on any failure.
FAILED=0
ok(){ printf '  \033[32mok\033[0m    %s\n' "$1"; }
no(){ printf '  \033[31mFAIL\033[0m  %s\n' "$1"; FAILED=1; }

have_file(){ [ -f "$1" ] && ok "${2:-$1}" || no "${2:-$1} (missing: $1)"; }
missing_file(){ [ -f "$1" ] && no "${2:-no $1}" || ok "${2:-no $1}"; }
contains(){ grep -qF -- "$2" "$1" 2>/dev/null && ok "$3" || no "$3"; }
lacks(){ grep -qF -- "$2" "$1" 2>/dev/null && no "$3" || ok "$3"; }
matches(){ grep -qE -- "$2" "$1" 2>/dev/null && ok "$3" || no "$3"; }
count_is(){
  local n; n=$(grep -oF -- "$2" "$1" 2>/dev/null | wc -l)
  [ "$n" -eq "$3" ] && ok "$4 ($n)" || no "$4 (got $n, want $3)"
}
count_re_is(){
  local n; n=$(grep -oE -- "$2" "$1" 2>/dev/null | wc -l)
  [ "$n" -eq "$3" ] && ok "$4 ($n)" || no "$4 (got $n, want $3)"
}
```

`test/run.sh`:

```bash
#!/usr/bin/env bash
# Build the site from scratch, then assert on the generated output.
set -uo pipefail
cd "$(dirname "$0")/.."

echo "== building (clean)"
rm -rf public resources/_gen
if ! hugo --quiet --gc; then
  echo "BUILD FAILED"; exit 1
fi

source test/lib.sh
for f in test/checks/*.sh; do
  echo "== ${f##*/}"
  source "$f"
done

echo
[ "$FAILED" -eq 0 ] && echo "ALL PASS" || echo "FAILURES"
exit "$FAILED"
```

`test/checks/10-build.sh`:

```bash
have_file public/index.html          "homepage is generated"
contains  public/index.html "<title>" "homepage has a title"
```

- [ ] **Step 2: Run it to verify it fails**

```bash
chmod +x test/run.sh && ./test/run.sh
```

Expected: `BUILD FAILED` — there is no `hugo.toml` yet, so Hugo errors out.

- [ ] **Step 3: Create the minimal site**

`hugo.toml`:

```toml
baseURL = 'https://www.enricod.it/'
languageCode = 'en'
title = 'Enrico Donelli'
enableRobotsTXT = true
disableKinds = ['taxonomy', 'term', 'rss']

[params]
  description = 'Photographs by Enrico Donelli. Brescia, Italy.'

[imaging]
  quality = 82
  resampleFilter = 'Lanczos'
  [imaging.exif]
    disableDate = true
    disableLatLong = true

[markup.goldmark.renderer]
  unsafe = false
```

`layouts/baseof.html`:

```html
<!DOCTYPE html>
<html lang="en">
<head>{{ partial "head.html" . }}</head>
<body>
  {{ partial "nav.html" . }}
  {{ block "main" . }}{{ end }}
  {{ partial "foot.html" . }}
</body>
</html>
```

`layouts/home.html`:

```html
{{ define "main" }}<main id="home"></main>{{ end }}
```

`layouts/partials/head.html`, `nav.html`, `foot.html` — stubs for now, filled in Task 4:

```html
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{{ if .IsHome }}{{ site.Title }}{{ else }}{{ .Title }} — {{ site.Title }}{{ end }}</title>
```

(`nav.html` and `foot.html` may be empty files at this stage.)

`content/_index.md`:

```markdown
---
title: Enrico Donelli
---
```

- [ ] **Step 4: Run tests to verify they pass**

```bash
./test/run.sh
```

Expected: `ALL PASS`.

- [ ] **Step 5: Commit**

```bash
git add test hugo.toml layouts content
git commit -m "Add Hugo skeleton and shell test harness"
```

---

### Task 2: Migrate the galleries

Converts the three `gallery.json` files into Hugo front matter and moves the `small/` images into page bundles. The three JSON files disagree with each other, so the script must normalise them.

**Files:**
- Create: `tools/migrate-galleries.py`, `test/checks/20-content.sh`
- Create (by running the script): `content/galleries/_index.md`, `content/galleries/{ethiopia,mongolia,padania}/index.md` + images

**Interfaces:**
- Consumes: `test/lib.sh` helpers.
- Produces: gallery bundles whose `index.md` front matter has keys `title`, `date`, `weight`, `cover`, `summary`, and an optional `resources` list of `{src, title}`. Later tasks read exactly these keys.

**Source data quirks the script must handle:**
- ethiopia keys per image: `filename`, `titolo`, `desc`. mongolia and padania: `filename`, `caption`, `description`.
- mongolia has no top-level `desc`.
- mongolia and padania each carry one placeholder image entry whose `filename` is `""` — discard it.
- Image files come from `photographs/galleries/<g>/small/`. The `thumbs/` tree is not migrated.

- [ ] **Step 1: Write the failing checks**

`test/checks/20-content.sh`:

```bash
for g in ethiopia mongolia padania; do
  have_file "content/galleries/$g/index.md" "$g bundle exists"
done

# counts must match the source exactly
n=$(ls content/galleries/ethiopia/*.jpg 2>/dev/null | wc -l)
[ "$n" -eq 21 ]  && ok "ethiopia has 21 images"  || no "ethiopia images (got $n, want 21)"
n=$(ls content/galleries/mongolia/*.jpg 2>/dev/null | wc -l)
[ "$n" -eq 105 ] && ok "mongolia has 105 images" || no "mongolia images (got $n, want 105)"
n=$(ls content/galleries/padania/*.jpg 2>/dev/null | wc -l)
[ "$n" -eq 8 ]   && ok "padania has 8 images"    || no "padania images (got $n, want 8)"

# front matter normalised
contains content/galleries/ethiopia/index.md "title: Ethiopia"        "ethiopia title"
contains content/galleries/ethiopia/index.md "cover: 5.jpg"           "ethiopia cover"
contains content/galleries/ethiopia/index.md "Economopoulos"          "ethiopia summary carried over"
contains content/galleries/ethiopia/index.md "Addis Abeba"            "ethiopia caption normalised from 'titolo'"
contains content/galleries/mongolia/index.md "cover: 20160709-IMG_2630-Modifica.jpg" "mongolia cover"
contains content/galleries/padania/index.md  "colata di cemento"      "padania summary carried over"

# the empty placeholder entries must not survive
lacks content/galleries/mongolia/index.md "src: ''"  "mongolia has no empty placeholder resource"
lacks content/galleries/padania/index.md  "src: ''"  "padania has no empty placeholder resource"

# every gallery renders
for g in ethiopia mongolia padania; do
  have_file "public/galleries/$g/index.html" "$g page builds"
done
```

- [ ] **Step 2: Run to verify it fails**

```bash
./test/run.sh
```

Expected: FAIL — `ethiopia bundle exists (missing: content/galleries/ethiopia/index.md)` and the rest.

- [ ] **Step 3: Write the migration script**

`tools/migrate-galleries.py`:

```python
#!/usr/bin/env python3
"""One-shot: photographs/galleries/*/gallery.json -> Hugo page bundles.

The three source JSON files disagree with each other:
  - ethiopia uses  titolo/desc   for per-image metadata
  - mongolia and padania use  caption/description
  - mongolia has no top-level desc
  - mongolia and padania carry one placeholder image entry of empty strings
This normalises all of that.
"""
import json
import shutil
from pathlib import Path

SRC = Path("photographs/galleries")
DST = Path("content/galleries")

# Ordering on /galleries/ and a date for each body of work.
# Reverse chronological, with the in-progress essay first.
META = {
    "padania":  {"weight": 10, "date": "2016-01-01"},
    "mongolia": {"weight": 20, "date": "2016-07-09"},
    "ethiopia": {"weight": 30, "date": "2014-11-01"},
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
        lines.append(f"title: {yaml_str(data['nome'].strip())}")
        lines.append(f"date: {meta['date']}")
        lines.append(f"weight: {meta['weight']}")
        lines.append(f"cover: {data['coverImage'].strip()}")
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
```

- [ ] **Step 4: Run the migration**

```bash
python3 tools/migrate-galleries.py
```

Expected output:

```
padania: 8 images, 0 captions
mongolia: 105 images, 0 captions
ethiopia: 21 images, 2 captions
```

(Only Ethiopia has real captions — `Addis Abeba` and `wedding in Harar`. The other two files contain placeholder entries only.)

- [ ] **Step 5: Run tests to verify they pass**

```bash
./test/run.sh
```

Expected: `ALL PASS`.

- [ ] **Step 6: Commit**

```bash
git add tools/migrate-galleries.py test/checks/20-content.sh content/galleries
git commit -m "Migrate galleries to Hugo page bundles

Normalises the three gallery.json files, which disagreed: ethiopia used
titolo/desc for captions while mongolia and padania used
caption/description, mongolia had no top-level desc, and two of them
carried a placeholder image entry of empty strings."
```

---

### Task 3: Migrate the portfolio into a headless bundle

**Files:**
- Create: `tools/migrate-portfolio.py`, `test/checks/25-portfolio.sh`
- Create (by running the script): `content/portfolio/index.md` + 7 images

**Interfaces:**
- Consumes: `test/lib.sh`.
- Produces: `content/portfolio/` — a headless bundle reachable from templates as `site.GetPage "portfolio"`, its `.Resources.ByType "image"` ordered by the explicit `resources` list.

The seven files are named `0010-…` through `0050-…`; those prefixes encode the running order. The order moves into explicit front matter, and the prefixes are kept in the filenames (renaming buys nothing and breaks nothing).

Verified behaviour: with `_build: {render: never, list: never}` Hugo emits **no** `public/portfolio/index.html`, but still publishes the image files under `/portfolio/`. That is expected and harmless.

- [ ] **Step 1: Write the failing checks**

`test/checks/25-portfolio.sh`:

```bash
have_file content/portfolio/index.md "portfolio bundle exists"

n=$(ls content/portfolio/*.jpg 2>/dev/null | wc -l)
[ "$n" -eq 7 ] && ok "portfolio has 7 images" || no "portfolio images (got $n, want 7)"

contains content/portfolio/index.md "render: never" "portfolio is headless"
missing_file public/portfolio/index.html "portfolio publishes no page"
```

- [ ] **Step 2: Run to verify it fails**

```bash
./test/run.sh
```

Expected: FAIL — `portfolio bundle exists (missing: content/portfolio/index.md)`.

- [ ] **Step 3: Write the migration script**

`tools/migrate-portfolio.py`:

```python
#!/usr/bin/env python3
"""One-shot: photographs/portfolio/ -> a headless Hugo bundle.

The 0010-0050 filename prefixes encode the running order on the homepage.
That order becomes an explicit `resources` list so it no longer depends on
how the filesystem happens to sort.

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

    lines = ["---", "title: Portfolio", "_build:",
             "  render: never", "  list: never", "resources:"]
    for img in images:
        lines.append(f"  - src: {img.name}")
        lines.append(f"    title: '{CAPTION}'")
    lines.append("---")
    (DST / "index.md").write_text("\n".join(lines) + "\n", encoding="utf-8")

    print(f"portfolio: {len(images)} images")


if __name__ == "__main__":
    main()
```

- [ ] **Step 4: Run the migration**

```bash
python3 tools/migrate-portfolio.py
```

Expected: `portfolio: 7 images`.

- [ ] **Step 5: Run tests to verify they pass**

```bash
./test/run.sh
```

Expected: `ALL PASS`.

- [ ] **Step 6: Commit**

```bash
git add tools/migrate-portfolio.py test/checks/25-portfolio.sh content/portfolio
git commit -m "Migrate the homepage portfolio into a headless bundle"
```

---

### Task 4: Page shell — nav, self-hosted Inter, favicon

**Files:**
- Modify: `layouts/partials/head.html`, `layouts/partials/nav.html`, `layouts/partials/foot.html`
- Create: `assets/css/site.css`, `static/fonts/InterVariable.woff2`, `static/fonts/InterVariable-Italic.woff2`, `static/favicon.svg`, `content/about.md`, `layouts/page.html`
- Create: `test/checks/30-chrome.sh`, `test/checks/70-privacy.sh`

**Interfaces:**
- Consumes: `test/lib.sh`.
- Produces: CSS custom properties used by every later task — `--ink` (#141414), `--paper` (#fff), `--mute` (#9a9a9a), `--frame` (3px). Nav markup with exactly three links.

- [ ] **Step 1: Write the failing checks**

`test/checks/30-chrome.sh`:

```bash
contains public/index.html 'href="/galleries/"' "nav links to galleries"
contains public/index.html 'href="/about/"'     "nav links to about"
contains public/index.html 'href="/"'           "nav links home"
count_re_is public/index.html 'class="nav"' 1   "exactly one nav"
# the nav has exactly three items and Ethiopia is NOT one of them
lacks public/index.html '>Ethiopia<'            "no gallery name in the nav"
have_file public/favicon.svg                    "favicon exists"
contains public/index.html 'rel="icon"'         "favicon is linked"
have_file public/about/index.html               "about page builds"
contains public/about/index.html 'Brescia'      "about page has the bio"
```

`test/checks/70-privacy.sh`:

```bash
# No third-party requests anywhere in the generated site.
for host in fonts.googleapis.com fonts.gstatic.com google-analytics.com \
            googletagmanager.com cdnjs.cloudflare.com code.jquery.com \
            maxcdn.bootstrapcdn.com oss.maxcdn.com; do
  if grep -rqF "$host" public/ 2>/dev/null; then
    no "no requests to $host"
  else
    ok "no requests to $host"
  fi
done

# No externally-loaded assets. Only <a href> navigations may point off-site
# (the Instagram and Flickr links in the footer), so test src= and <link> only.
if grep -rqE 'src="https?://' public/ 2>/dev/null; then
  no "no external script or image sources"
else
  ok "no external script or image sources"
fi
if grep -rqE '<link[^>]+href="https?://' public/ 2>/dev/null; then
  no "no external stylesheets or fonts"
else
  ok "no external stylesheets or fonts"
fi

have_file public/fonts/InterVariable.woff2 "Inter is self-hosted"
```

- [ ] **Step 2: Run to verify it fails**

```bash
./test/run.sh
```

Expected: FAIL — `nav links to galleries`, `favicon exists`, `Inter is self-hosted`, and `about page builds`.

- [ ] **Step 3: Fetch the font**

Inter v4.1, pinned:

```bash
mkdir -p static/fonts
curl -sL -o /tmp/inter.zip \
  https://github.com/rsms/inter/releases/download/v4.1/Inter-4.1.zip
unzip -j -o /tmp/inter.zip \
  'web/InterVariable.woff2' 'web/InterVariable-Italic.woff2' -d static/fonts/
rm /tmp/inter.zip
ls -la static/fonts/
```

Expected: two `.woff2` files, roughly 300–400 KB each.

If the archive layout differs, list it with `unzip -l /tmp/inter.zip | grep woff2` and extract the two `InterVariable*` web fonts from wherever they sit.

- [ ] **Step 4: Write the shell**

`layouts/partials/head.html`:

```html
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{{ if .IsHome }}{{ site.Title }}{{ else }}{{ .Title }} — {{ site.Title }}{{ end }}</title>
<meta name="description" content="{{ with .Description }}{{ . }}{{ else }}{{ site.Params.description }}{{ end }}">
<link rel="icon" href="/favicon.svg" type="image/svg+xml">
<link rel="preload" href="/fonts/InterVariable.woff2" as="font" type="font/woff2" crossorigin>
{{ with resources.Get "css/site.css" | minify | fingerprint }}
<link rel="stylesheet" href="{{ .RelPermalink }}" integrity="{{ .Data.Integrity }}">
{{ end }}
```

`layouts/partials/nav.html`:

```html
<header class="bar">
  <a class="brand" href="/">Enrico Donelli</a>
  <nav class="nav">
    <a href="/"{{ if .IsHome }} class="on"{{ end }}>Work</a>
    <a href="/galleries/"{{ if hasPrefix .RelPermalink "/galleries" }} class="on"{{ end }}>Galleries</a>
    <a href="/about/"{{ if eq .RelPermalink "/about/" }} class="on"{{ end }}>About</a>
  </nav>
</header>
```

`layouts/partials/foot.html`:

```html
<footer class="foot">
  <span>Brescia, Italy</span>
  <a href="https://www.instagram.com/edonelli" rel="noopener me">Instagram</a>
  <a href="https://www.flickr.com/photos/enricod/" rel="noopener me">Flickr</a>
</footer>
{{ with resources.Get "js/viewer.js" | minify | fingerprint }}
<script src="{{ .RelPermalink }}" defer></script>
{{ end }}
```

The two social links are the only external URLs in the finished site, and they are `<a href>` navigations rather than asset requests — nothing is fetched from another host at page load. `70-privacy.sh` is written to allow exactly this.

`layouts/page.html`:

```html
{{ define "main" }}
<div class="head"><h1>{{ .Title }}</h1></div>
<div class="prose">{{ .Content }}</div>
{{ end }}
```

`content/about.md`:

```markdown
---
title: About
---

Enrico Donelli.

I live in Brescia, Italy. Father of three girls, passionate photographer.
```

`static/favicon.svg`:

```svg
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32">
  <rect width="32" height="32" fill="#fff"/>
  <rect x="5" y="8" width="22" height="16" fill="none" stroke="#141414" stroke-width="3"/>
</svg>
```

`assets/css/site.css` — the page shell. (Later tasks append; do not rewrite this file.)

```css
@font-face {
  font-family: 'InterVariable';
  font-style: normal;
  font-weight: 100 900;
  font-display: swap;
  src: url('/fonts/InterVariable.woff2') format('woff2');
}
@font-face {
  font-family: 'InterVariable';
  font-style: italic;
  font-weight: 100 900;
  font-display: swap;
  src: url('/fonts/InterVariable-Italic.woff2') format('woff2');
}

:root {
  --ink: #141414;
  --paper: #ffffff;
  --mute: #9a9a9a;
  --frame: 3px;
  --pad: 40px;
}

* { box-sizing: border-box; }
html, body { margin: 0; padding: 0; }
body {
  background: var(--paper);
  color: var(--ink);
  font-family: 'InterVariable', -apple-system, system-ui, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif;
  -webkit-font-smoothing: antialiased;
}

.bar {
  position: sticky; top: 0; z-index: 50; background: var(--paper);
  display: flex; justify-content: space-between; align-items: baseline;
  padding: 26px var(--pad) 22px;
}
.brand {
  font-size: 12px; letter-spacing: .26em; text-transform: uppercase;
  font-weight: 500; text-decoration: none; color: var(--ink);
}
.nav { display: flex; gap: 26px; }
.nav a {
  font-size: 10px; letter-spacing: .18em; text-transform: uppercase;
  text-decoration: none; color: var(--mute);
  padding-bottom: 2px; border-bottom: 1px solid transparent;
}
.nav a:hover { color: var(--ink); }
.nav a.on { color: var(--ink); border-bottom-color: var(--ink); }

.head { padding: 34px var(--pad) 0; }
.head h1 { margin: 0; font-size: 26px; font-weight: 400; letter-spacing: -.015em; }
.head .meta {
  margin-top: 9px; font-size: 10px; letter-spacing: .18em;
  text-transform: uppercase; color: var(--mute);
}
.head .intro {
  margin: 18px 0 0; max-width: 620px; font-size: 14px;
  line-height: 1.75; color: #4a4a4a; font-weight: 300;
}
.prose {
  padding: 28px var(--pad) 60px; max-width: 560px;
  font-size: 14px; line-height: 1.85; font-weight: 300; color: #3a3a3a;
}
.prose a { color: var(--ink); }

.foot {
  padding: 0 var(--pad) 34px; font-size: 9.5px; letter-spacing: .16em;
  text-transform: uppercase; color: var(--mute); display: flex; gap: 22px;
}
.foot a { color: var(--mute); text-decoration: none; }
.foot a:hover { color: var(--ink); }
```

Create an empty `assets/js/viewer.js` so the `foot.html` pipe resolves; it is written in Task 5.

- [ ] **Step 5: Run tests to verify they pass**

```bash
./test/run.sh
```

Expected: `ALL PASS`.

- [ ] **Step 6: Commit**

```bash
git add layouts assets static content/about.md test/checks
git commit -m "Add page shell: nav, self-hosted Inter, favicon

The site had no favicon at all (header.tpl pointed above the docroot and
the live site 404'd). Inter is vendored rather than loaded from Google
Fonts, so the site makes no third-party requests."
```

---

### Task 5: The framed print and the homepage

The centred, hairline-framed image is one component used in two places: the homepage stepper and the gallery lightbox. Build it once.

**Files:**
- Create: `layouts/partials/imageset.html`, `layouts/partials/print.html`
- Modify: `layouts/home.html`, `assets/css/site.css` (append), `assets/js/viewer.js`
- Create: `test/checks/40-home.sh`

**Interfaces:**
- Consumes: `content/portfolio/` from Task 3; CSS variables from Task 4.
- Produces:
  - `partials/imageset.html` — called as `{{ partial "imageset.html" (dict "img" $img "widths" (slice 600 1000 1600) "class" "x" "alt" "y" "sizes" "100vw") }}`. Emits one `<img>` with `srcset`/`sizes`/`width`/`height`, never exceeding source width.
  - `partials/print.html` — the framed figure. Called with `(dict "img" $img "caption" "…" "index" 0 "total" 7)`.
  - `viewer.js` — global `window.Viewer` with `.open(list, i)`; homepage stepper binds itself.

- [ ] **Step 1: Write the failing checks**

`test/checks/40-home.sh`:

```bash
contains public/index.html 'class="print"'        "homepage renders the framed print"
count_re_is public/index.html 'data-print-src'  7 "homepage carries all 7 portfolio frames"
contains public/index.html 'data-print-index="0"' "first frame is index 0"
contains public/index.html 'srcset'               "responsive srcset is emitted"
matches  public/index.html 'width="[0-9]+"'       "intrinsic width is set (no layout shift)"
matches  public/index.html 'height="[0-9]+"'      "intrinsic height is set"

# manual advance only
lacks public/index.html 'setInterval'             "homepage does not autoplay"
lacks public/index.html 'data-autoplay'           "no autoplay hook"

# never upscale: portfolio sources are 1280px wide, so no 1600w candidate
lacks public/index.html '1600w'                   "no upscaled 1600w candidate"
```

- [ ] **Step 2: Run to verify it fails**

```bash
./test/run.sh
```

Expected: FAIL — `homepage renders the framed print` and the rest.

- [ ] **Step 3: Write the image partial**

`layouts/partials/imageset.html`:

```go-html-template
{{- $img := .img -}}
{{- $widths := .widths | default (slice 600 1000 1600) -}}
{{- $alt := .alt | default "" -}}
{{- $class := .class | default "" -}}
{{- $sizes := .sizes | default "100vw" -}}
{{- $extra := .extra | default "" -}}

{{/* Never upscale: drop any candidate wider than the source. */}}
{{- $usable := slice -}}
{{- range $widths -}}
  {{- if le . $img.Width -}}{{- $usable = $usable | append . -}}{{- end -}}
{{- end -}}
{{- if not $usable -}}{{- $usable = slice $img.Width -}}{{- end -}}

{{- $set := slice -}}
{{- $fallback := "" -}}
{{- $fw := 0 -}}
{{- $fh := 0 -}}
{{- range $usable -}}
  {{- $r := $img.Resize (printf "%dx webp" .) -}}
  {{- $set = $set | append (printf "%s %dw" $r.RelPermalink $r.Width) -}}
  {{- $fallback = $r.RelPermalink -}}
  {{- $fw = $r.Width -}}
  {{- $fh = $r.Height -}}
{{- end -}}

<img src="{{ $fallback }}" srcset="{{ delimit $set ", " }}" sizes="{{ $sizes }}"
     width="{{ $fw }}" height="{{ $fh }}" alt="{{ $alt }}"
     {{ with $class }}class="{{ . }}"{{ end }} loading="lazy" decoding="async" {{ $extra | safeHTMLAttr }}>
```

- [ ] **Step 4: Write the print partial**

`layouts/partials/print.html`:

```go-html-template
{{- $img := .img -}}
{{- $caption := .caption | default "" -}}
{{- $index := .index | default 0 -}}
{{- $total := .total | default 0 -}}
<figure class="print" data-print-index="{{ $index }}" data-print-src="{{ $img.RelPermalink }}">
  {{ partial "imageset.html" (dict
      "img" $img
      "widths" (slice 600 1000 1600)
      "alt" ($caption | default "Photograph by Enrico Donelli")
      "sizes" "(max-width: 760px) 100vw, 880px") }}
  {{ with $caption }}<figcaption class="caption">{{ . }}</figcaption>{{ end }}
  {{ if $total }}<div class="counter">{{ printf "%02d" (add $index 1) }} / {{ printf "%02d" $total }}</div>{{ end }}
</figure>
```

- [ ] **Step 5: Write the homepage**

`layouts/home.html`:

```go-html-template
{{ define "main" }}
{{ $portfolio := site.GetPage "portfolio" }}
{{ $images := $portfolio.Resources.ByType "image" }}
<main class="stage" id="stage">
  <button class="arrow" type="button" data-step="-1" aria-label="Previous photograph">&lsaquo;</button>
  <div class="prints">
    {{ range $i, $img := $images }}
    <div class="slide{{ if eq $i 0 }} on{{ end }}" data-slide="{{ $i }}">
      {{ partial "print.html" (dict "img" $img "caption" $img.Title "index" $i "total" (len $images)) }}
    </div>
    {{ end }}
  </div>
  <button class="arrow" type="button" data-step="1" aria-label="Next photograph">&rsaquo;</button>
</main>
{{ end }}
```

- [ ] **Step 6: Append the CSS**

Append to `assets/css/site.css`:

```css
.stage {
  display: flex; align-items: center; justify-content: center; gap: 34px;
  padding: 30px var(--pad) 0; min-height: calc(100vh - 230px);
}
.prints { max-width: 880px; width: 100%; position: relative; }
.slide { display: none; }
.slide.on { display: block; }

.arrow {
  flex: none; background: none; border: none; cursor: pointer; padding: 14px 6px;
  font-size: 38px; line-height: 1; font-weight: 300; color: var(--ink);
  font-family: inherit; opacity: .75; transition: opacity .15s;
}
.arrow:hover, .arrow:focus-visible { opacity: 1; }

.print { margin: 0; }
.print img {
  width: 100%; height: auto; display: block;
  border: var(--frame) solid var(--ink);
}
.caption {
  margin-top: 16px; text-align: center; font-size: 10px;
  letter-spacing: .18em; text-transform: uppercase; color: var(--mute);
}
.counter {
  margin-top: 6px; text-align: center; font-size: 10px; letter-spacing: .2em;
  color: var(--mute); font-variant-numeric: tabular-nums;
}
```

- [ ] **Step 7: Write the viewer**

`assets/js/viewer.js`:

```javascript
/* Framed-print viewer: the homepage stepper and the gallery lightbox.
   No autoplay — the photograph moves only when the visitor asks. */
(function () {
  'use strict';

  function stepper(root) {
    var slides = root.querySelectorAll('[data-slide]');
    if (!slides.length) return;
    var i = 0;

    function show(n) {
      i = (n + slides.length) % slides.length;
      for (var k = 0; k < slides.length; k++) {
        slides[k].classList.toggle('on', k === i);
      }
    }

    root.querySelectorAll('[data-step]').forEach(function (btn) {
      btn.addEventListener('click', function () {
        show(i + parseInt(btn.getAttribute('data-step'), 10));
      });
    });

    document.addEventListener('keydown', function (e) {
      if (document.querySelector('.lightbox.on')) return;
      if (e.key === 'ArrowLeft') show(i - 1);
      if (e.key === 'ArrowRight') show(i + 1);
    });
  }

  var stage = document.getElementById('stage');
  if (stage) stepper(stage);
})();
```

- [ ] **Step 8: Run tests to verify they pass**

```bash
./test/run.sh
```

Expected: `ALL PASS`. If `no upscaled 1600w candidate` fails, the portfolio sources are wider than assumed — check with `identify` or re-read their dimensions; the partial is correct, the assertion's assumption is not.

- [ ] **Step 9: Commit**

```bash
git add layouts assets test/checks/40-home.sh
git commit -m "Add the framed print component and the homepage

One centred print, manual advance only. The 5s autoplay of the old
carousel is deliberately not carried over."
```

---

### Task 6: The galleries index

**Files:**
- Create: `layouts/galleries/section.html`, `test/checks/50-galleries.sh`
- Modify: `assets/css/site.css` (append)

**Interfaces:**
- Consumes: gallery front matter `title`, `cover`, `weight` from Task 2; `imageset.html` from Task 5.
- Produces: `/galleries/` listing. Each cover carries a `--ar` CSS custom property holding its true aspect ratio.

- [ ] **Step 1: Write the failing checks**

`test/checks/50-galleries.sh`:

```bash
have_file public/galleries/index.html "galleries page builds"
count_re_is public/galleries/index.html 'class="cover"' 3 "three galleries listed"
contains public/galleries/index.html 'Ethiopia'  "ethiopia listed"
contains public/galleries/index.html 'Mongolia'  "mongolia listed"
contains public/galleries/index.html 'Padania'   "padania listed"
contains public/galleries/index.html '21 photographs'  "ethiopia count shown"
contains public/galleries/index.html '105 photographs' "mongolia count shown"
contains public/galleries/index.html '8 photographs'   "padania count shown"
matches  public/galleries/index.html '--ar:0\.9[0-9]' "padania cover keeps its square ratio"
matches  public/galleries/index.html '--ar:1\.[45]'   "landscape covers keep their 3:2 ratio"
```

- [ ] **Step 2: Run to verify it fails**

```bash
./test/run.sh
```

Expected: FAIL — `galleries page builds (missing: public/galleries/index.html)`.

- [ ] **Step 3: Write the section template**

`layouts/galleries/section.html`:

Bind each page to an explicit variable rather than relying on `.` or `$` — inside
`{{ with $cover }}` the dot becomes the *image*, and `$` is the template's root
context, not the ranged page. Both are easy to get subtly wrong here.

```go-html-template
{{ define "main" }}
<div class="head">
  <h1>{{ .Title }}</h1>
  <div class="meta">{{ len .Pages }} bodies of work</div>
</div>
<div class="covers">
  {{ range $page := .Pages.ByWeight }}
    {{ $cover := $page.Resources.GetMatch $page.Params.cover }}
    {{ if $cover }}
      {{ $ar := div (float $cover.Width) (float $cover.Height) }}
      <a class="cover" href="{{ $page.RelPermalink }}" style="--ar:{{ printf "%.4f" $ar }}">
        {{ partial "imageset.html" (dict
            "img" $cover "widths" (slice 400 800 1200)
            "alt" (printf "%s — cover" $page.Title)
            "sizes" "(max-width: 760px) 100vw, 400px") }}
        <div class="t">{{ $page.Title }}</div>
        <div class="n">{{ len ($page.Resources.ByType "image") }} photographs</div>
      </a>
    {{ else }}
      {{ errorf "gallery %q: cover %q not found" $page.Title $page.Params.cover }}
    {{ end }}
  {{ end }}
</div>
{{ end }}
```

The `errorf` turns a bad `cover:` value into a build failure rather than a silently missing cover.

- [ ] **Step 4: Append the CSS**

```css
.covers {
  display: flex; flex-wrap: wrap; gap: 26px;
  padding: 28px var(--pad) 60px; align-items: flex-start;
}
.cover {
  flex: var(--ar) 1 calc(var(--ar) * 230px);
  text-decoration: none; color: var(--ink);
}
.cover img {
  width: 100%; height: auto; aspect-ratio: var(--ar);
  object-fit: cover; display: block; border: 2px solid var(--ink);
}
.cover .t { margin-top: 12px; font-size: 12px; }
.cover .n {
  margin-top: 4px; font-size: 9.5px; letter-spacing: .18em;
  text-transform: uppercase; color: var(--mute);
}
```

- [ ] **Step 5: Run tests to verify they pass**

```bash
./test/run.sh
```

Expected: `ALL PASS`.

- [ ] **Step 6: Commit**

```bash
git add layouts/galleries assets/css/site.css test/checks/50-galleries.sh
git commit -m "Add the galleries index, covers at their true aspect ratio"
```

---

### Task 7: The gallery page — justified rows and the lightbox

**Files:**
- Create: `layouts/galleries/page.html`, `test/checks/60-gallery.sh`
- Modify: `assets/css/site.css` (append), `assets/js/viewer.js` (extend)

**Interfaces:**
- Consumes: gallery bundles (Task 2), `imageset.html` (Task 5), stepper CSS classes (Task 5).
- Produces: `/galleries/<name>/` with a `.justified` container; each `<a>` carries `--ar` and `data-full` (the large derivative's URL) and `data-caption`.

**How the justified layout works (no JavaScript):** each item gets `flex-basis` *and* `flex-grow` proportional to its aspect ratio, so every item in a row scales by one common factor; `aspect-ratio: var(--ar)` on the `<img>` then makes all heights in that row agree exactly. `.justified::after { flex-grow: 999999 }` absorbs the slack so the final row does not stretch.

- [ ] **Step 1: Write the failing checks**

`test/checks/60-gallery.sh`:

```bash
for g in ethiopia mongolia padania; do
  have_file "public/galleries/$g/index.html" "$g page builds"
done

count_re_is public/galleries/ethiopia/index.html 'class="tile"' 21  "ethiopia shows all 21"
count_re_is public/galleries/mongolia/index.html 'class="tile"' 105 "mongolia shows all 105"
count_re_is public/galleries/padania/index.html  'class="tile"' 8   "padania shows all 8"

contains public/galleries/ethiopia/index.html 'Economopoulos' "ethiopia summary rendered"
contains public/galleries/padania/index.html  'cemento'       "padania summary rendered"

# aspect ratios preserved, not cropped square
matches public/galleries/ethiopia/index.html '--ar:0\.6[0-9]' "ethiopia portraits stay portrait"
matches public/galleries/ethiopia/index.html '--ar:1\.[45]'   "ethiopia landscapes stay landscape"
matches public/galleries/padania/index.html  '--ar:0\.9[0-9]' "padania stays square"

# lightbox wiring
contains public/galleries/ethiopia/index.html 'data-full'  "tiles carry a full-size URL"
have_file public/galleries/ethiopia/index.html
lacks public/galleries/ethiopia/index.html 'blueimp'       "no blueimp-gallery"
lacks public/galleries/ethiopia/index.html 'jquery'        "no jQuery"
```

- [ ] **Step 2: Run to verify it fails**

```bash
./test/run.sh
```

Expected: FAIL — `ethiopia shows all 21 (got 0, want 21)`.

- [ ] **Step 3: Write the gallery template**

`layouts/galleries/page.html`:

```go-html-template
{{ define "main" }}
{{ $images := .Resources.ByType "image" }}
<div class="head">
  <a class="back" href="/galleries/">&larr; Galleries</a>
  <h1>{{ .Title }}</h1>
  <div class="meta">{{ len $images }} photographs{{ with .Date }}{{ if not .IsZero }} — {{ .Format "2006" }}{{ end }}{{ end }}</div>
  {{ with .Params.summary }}<p class="intro">{{ . }}</p>{{ end }}
</div>

<div class="justified" id="grid">
  {{ range $i, $img := $images }}
    {{ $ar := div (float $img.Width) (float $img.Height) }}
    {{ $full := $img.Resize (printf "%dx webp" (cond (gt $img.Width 1400) 1400 $img.Width)) }}
    {{/* Captions are optional; fall back to the gallery title so alt is never empty. */}}
    {{ $alt := $img.Title }}
    {{ if not $alt }}{{ $alt = $.Title }}{{ end }}
    <a class="tile" href="{{ $full.RelPermalink }}"
       style="--ar:{{ printf "%.4f" $ar }}"
       data-index="{{ $i }}"
       data-full="{{ $full.RelPermalink }}"
       data-caption="{{ $alt }}">
      {{ partial "imageset.html" (dict
          "img" $img "widths" (slice 300 600 900)
          "alt" $alt
          "sizes" "(max-width: 760px) 45vw, 300px") }}
    </a>
  {{ end }}
</div>

<div class="lightbox" id="lightbox" role="dialog" aria-modal="true" aria-label="Photograph">
  <button class="lb-close" type="button" aria-label="Close">&times;</button>
  <button class="arrow" type="button" data-lb="-1" aria-label="Previous photograph">&lsaquo;</button>
  <figure class="print">
    <img id="lb-img" src="" alt="Photograph">
    <figcaption class="caption" id="lb-cap"></figcaption>
    <div class="counter" id="lb-num"></div>
  </figure>
  <button class="arrow" type="button" data-lb="1" aria-label="Next photograph">&rsaquo;</button>
</div>
{{ end }}
```

- [ ] **Step 4: Append the CSS**

```css
.back {
  display: inline-block; margin-bottom: 16px; font-size: 9.5px;
  letter-spacing: .18em; text-transform: uppercase;
  color: var(--mute); text-decoration: none;
}
.back:hover { color: var(--ink); }

.justified { display: flex; flex-wrap: wrap; gap: 10px; padding: 28px var(--pad) 60px; }
.justified::after { content: ''; flex-grow: 999999; }
.tile { flex: var(--ar) 1 calc(var(--ar) * 190px); display: block; cursor: pointer; }
.tile img {
  width: 100%; height: auto; aspect-ratio: var(--ar);
  object-fit: cover; display: block; border: 2px solid var(--ink);
}

.lightbox {
  position: fixed; inset: 0; background: rgba(255, 255, 255, .985); z-index: 100;
  display: none; align-items: center; justify-content: center; gap: 34px; padding: 40px;
}
.lightbox.on { display: flex; }
.lightbox .print { max-width: min(1000px, 88vw); }
.lightbox img { max-height: 76vh; width: auto; max-width: 100%; margin: 0 auto; }
.lb-close {
  position: absolute; top: 24px; right: 36px; background: none; border: none;
  cursor: pointer; font-size: 26px; font-weight: 300; color: var(--ink);
  font-family: inherit; opacity: .7;
}
.lb-close:hover { opacity: 1; }
```

- [ ] **Step 5: Extend the viewer**

Insert before the closing `})();` of `assets/js/viewer.js`, replacing the trailing `var stage = …` lines so both features initialise:

```javascript
  function lightbox() {
    var grid = document.getElementById('grid');
    var box = document.getElementById('lightbox');
    if (!grid || !box) return;

    var tiles = [].slice.call(grid.querySelectorAll('.tile'));
    var img = document.getElementById('lb-img');
    var cap = document.getElementById('lb-cap');
    var num = document.getElementById('lb-num');
    var i = 0;

    function pad(n) { return (n < 10 ? '0' : '') + n; }

    function paint() {
      var t = tiles[i];
      img.src = t.getAttribute('data-full');
      img.alt = t.getAttribute('data-caption') || '';
      cap.textContent = t.getAttribute('data-caption') || '';
      num.textContent = pad(i + 1) + ' / ' + pad(tiles.length);
    }
    function open(n) { i = n; paint(); box.classList.add('on'); }
    function close() { box.classList.remove('on'); }
    function move(d) { i = (i + d + tiles.length) % tiles.length; paint(); }

    tiles.forEach(function (t, n) {
      t.addEventListener('click', function (e) { e.preventDefault(); open(n); });
    });
    box.querySelectorAll('[data-lb]').forEach(function (b) {
      b.addEventListener('click', function () {
        move(parseInt(b.getAttribute('data-lb'), 10));
      });
    });
    box.querySelector('.lb-close').addEventListener('click', close);
    box.addEventListener('click', function (e) { if (e.target === box) close(); });

    document.addEventListener('keydown', function (e) {
      if (!box.classList.contains('on')) return;
      if (e.key === 'Escape') close();
      if (e.key === 'ArrowLeft') move(-1);
      if (e.key === 'ArrowRight') move(1);
    });
  }

  var stage = document.getElementById('stage');
  if (stage) stepper(stage);
  lightbox();
```

- [ ] **Step 6: Run tests to verify they pass**

```bash
./test/run.sh
```

Expected: `ALL PASS`. The first run generates derivatives for all 141 images and will take a while; later runs reuse `resources/_gen`.

- [ ] **Step 7: Commit**

```bash
git add layouts/galleries/page.html assets test/checks/60-gallery.sh
git commit -m "Add gallery pages: justified rows and a vanilla-JS lightbox

Every frame keeps its true aspect ratio. The old site cropped all 134
images to 250x250, which flattened the 11 portrait frames and Padania's
square format."
```

---

### Task 8: Responsive layout and accessibility

**Files:**
- Modify: `assets/css/site.css` (append), `layouts/partials/head.html`
- Create: `layouts/404.html`, `test/checks/65-a11y.sh`

**Interfaces:**
- Consumes: everything above.
- Produces: no new interfaces.

- [ ] **Step 1: Write the failing checks**

`test/checks/65-a11y.sh`:

```bash
# alt text must be meaningful, never a bare filename
if grep -oE 'alt="[^"]*"' public/galleries/ethiopia/index.html | grep -qE 'alt="[^"]*\.jpg"'; then
  no "alt text is not a filename"
else
  ok "alt text is not a filename"
fi
if grep -q 'alt=""' public/galleries/ethiopia/index.html; then
  no "no empty alt text in galleries"
else
  ok "no empty alt text in galleries"
fi

contains public/index.html 'aria-label="Previous photograph"' "arrows are labelled"
have_file public/404.html "404 page exists"
contains public/index.html 'lang="en"' "page declares a language"
contains assets/css/site.css '@media' "responsive rules present"
```

- [ ] **Step 2: Run to verify it fails**

```bash
./test/run.sh
```

Expected: FAIL — `404 page exists` and `responsive rules present`.

- [ ] **Step 3: Append the responsive CSS**

```css
@media (max-width: 760px) {
  :root { --pad: 20px; }
  .bar { flex-direction: column; gap: 12px; align-items: flex-start; padding: 18px var(--pad) 14px; }
  .stage { flex-direction: column; gap: 14px; padding: 20px var(--pad) 0; min-height: 0; }
  .stage .arrow { font-size: 30px; }
  .prints { order: -1; }
  .justified { gap: 6px; }
  .tile { flex: var(--ar) 1 calc(var(--ar) * 120px); }
  .lightbox { flex-direction: column; gap: 14px; padding: 20px; }
  .lightbox img { max-height: 62vh; }
}

@media (prefers-reduced-motion: reduce) {
  * { transition: none !important; }
}

.arrow:focus-visible, .nav a:focus-visible, .tile:focus-visible {
  outline: 2px solid var(--ink); outline-offset: 3px;
}
```

On a phone the arrows fall below the image because `.prints` is pulled to the top of the column with `order: -1`.

- [ ] **Step 4: Add the 404 page**

`layouts/404.html`:

```html
{{ define "main" }}
<div class="head">
  <h1>Not found</h1>
  <div class="meta">That page is not here</div>
</div>
<div class="prose">
  <p><a href="/">Back to the photographs</a></p>
</div>
{{ end }}
```

- [ ] **Step 5: Run tests to verify they pass**

```bash
./test/run.sh
```

Expected: `ALL PASS`.

- [ ] **Step 6: Manual check at phone width**

```bash
hugo server --bind 0.0.0.0 --port 1313
```

Open `http://localhost:1313` and narrow the window to ~400px. Confirm: no horizontal scrollbar on any of the four page types; the homepage arrows sit below the print; gallery rows reflow. Stop the server with Ctrl-C.

- [ ] **Step 7: Commit**

```bash
git add assets/css/site.css layouts/404.html test/checks/65-a11y.sh
git commit -m "Add responsive layout, focus styles and a 404 page"
```

---

### Task 9: nginx configuration and the deploy hook

Nothing here can be tested from the repository, so the checks are static lints over the config text, and `docs/DEPLOY.md` carries the commands to run on the VPS.

**Files:**
- Create: `deploy/nginx.conf`, `deploy/post-receive`, `docs/DEPLOY.md`, `test/checks/80-deploy.sh`

**Interfaces:**
- Consumes: nothing from earlier tasks.
- Produces: no runtime interfaces.

- [ ] **Step 1: Write the failing checks**

`test/checks/80-deploy.sh`:

```bash
have_file deploy/nginx.conf   "nginx config committed"
have_file deploy/post-receive "post-receive hook committed"
have_file docs/DEPLOY.md      "deploy runbook committed"

# every old URL is redirected
contains deploy/nginx.conf '/index.php'     "index.php redirected"
contains deploy/nginx.conf '/galleries.php' "galleries.php redirected"
contains deploy/nginx.conf '/about.php'     "about.php redirected"
contains deploy/nginx.conf 'arg_g'          "gallery.php query string handled"

# every gallery is in the redirect map
for g in ethiopia mongolia padania; do
  contains deploy/nginx.conf "$g" "$g is in the redirect map"
done

contains deploy/post-receive 'hugo' "hook builds the site"
```

- [ ] **Step 2: Run to verify it fails**

```bash
./test/run.sh
```

Expected: FAIL — `nginx config committed (missing: deploy/nginx.conf)`.

- [ ] **Step 3: Write the nginx config**

`deploy/nginx.conf`:

```nginx
# www.enricod.it — static Hugo output.
# The map must sit at http{} level, outside the server block.

map $arg_g $old_gallery {
    default   "";
    ethiopia  "/galleries/ethiopia/";
    mongolia  "/galleries/mongolia/";
    padania   "/galleries/padania/";
}

server {
    listen 443 ssl http2;
    listen [::]:443 ssl http2;
    server_name www.enricod.it enricod.it;

    root /var/www/enricod/public;
    index index.html;

    # --- 301s from the PHP site (live since 2016) ---
    location = /index.php     { return 301 /; }
    location = /galleries.php { return 301 /galleries/; }
    location = /about.php     { return 301 /about/; }

    location = /gallery.php {
        if ($old_gallery != "") { return 301 $old_gallery; }
        return 301 /galleries/;
    }

    # Old image hotlinks under /photographs/ are deliberately left to 404.

    location / {
        try_files $uri $uri/ =404;
    }

    error_page 404 /404.html;

    # Fingerprinted CSS/JS and content-hashed images may be cached hard.
    location ~* \.(css|js|woff2)$ { expires 1y; add_header Cache-Control "public, immutable"; }
    location ~* \.(jpg|jpeg|png|webp|svg)$ { expires 30d; add_header Cache-Control "public"; }

    # TLS directives (certbot-managed) go here.
}
```

- [ ] **Step 4: Write the post-receive hook**

`deploy/post-receive`:

```bash
#!/usr/bin/env bash
# Build the site on push. Install as hooks/post-receive in the bare repo.
set -euo pipefail

WORKTREE=/var/www/enricod
GITDIR=/srv/git/enricod.git
BRANCH=main

while read -r _old _new ref; do
  [ "$ref" = "refs/heads/$BRANCH" ] || continue

  echo "-- checking out $BRANCH"
  git --work-tree="$WORKTREE" --git-dir="$GITDIR" checkout -f "$BRANCH"

  echo "-- building"
  cd "$WORKTREE"
  hugo --quiet --gc --minify

  echo "-- done: $(date -Is)"
done
```

- [ ] **Step 5: Write the runbook**

`docs/DEPLOY.md`:

````markdown
# Deploying www.enricod.it

The site is static. A push to the VPS triggers a Hugo build; nginx serves
the result. Nothing runs at request time.

## One-time setup on the VPS

Install Hugo **extended** (WebP encoding is required):

```bash
hugo version   # must print "+extended"
```

Fedora/RHEL: `dnf install hugo`. Debian/Ubuntu: the distribution package is
often too old — take the `_extended_` `.deb` from
https://github.com/gohugoio/hugo/releases and pin the version.

Create the bare repo and the working tree:

```bash
sudo mkdir -p /srv/git/enricod.git /var/www/enricod
sudo chown -R "$USER" /srv/git/enricod.git /var/www/enricod
git init --bare /srv/git/enricod.git
cp deploy/post-receive /srv/git/enricod.git/hooks/post-receive
chmod +x /srv/git/enricod.git/hooks/post-receive
```

nginx: copy the `map` block from `deploy/nginx.conf` into `http{}` (usually
`/etc/nginx/nginx.conf` or a file in `conf.d/`), and the `server` block into
the site config. Point `root` at `/var/www/enricod/public`. Then:

```bash
sudo nginx -t && sudo systemctl reload nginx
```

## Deploying

From the laptop, once:

```bash
git remote add vps <user>@<host>:/srv/git/enricod.git
```

Then every deploy is:

```bash
git push vps main
```

## Verifying a deploy

```bash
for u in /index.php /galleries.php /about.php "/gallery.php?g=ethiopia"; do
  printf '%-28s ' "$u"
  curl -sI -o /dev/null -w '%{http_code} -> %{redirect_url}\n' "https://www.enricod.it$u"
done
```

All four must return `301` to the new paths.

## When the web admin arrives

The admin will write into `content/galleries/<name>/` on the VPS, commit,
and run `hugo`. At that point **the VPS working tree becomes the source of
truth for content** — pull it down with `git pull vps main` before editing
content locally.
````

- [ ] **Step 6: Run tests to verify they pass**

```bash
chmod +x deploy/post-receive
./test/run.sh
```

Expected: `ALL PASS`.

- [ ] **Step 7: Commit**

```bash
git add deploy docs/DEPLOY.md test/checks/80-deploy.sh
git commit -m "Add nginx config, post-receive deploy hook and runbook"
```

---

### Task 10: Remove the old site

Done last, so the PHP site stays available as a reference throughout. Commit `98f0091` keeps it recoverable regardless.

**Files:**
- Delete: `about.php`, `galleries.php`, `gallery.php`, `index.php`, `_galleries.inc.php`, `_smarty.inc.php`, `bower.json`, `smarty-3.1.29/`, `bower_components/`, `templates/`, `templates_c/`, `cache/`, `plugins/`, `configs/`, `milestone/`, `photographs/`
- Create: `test/checks/90-clean.sh`, `README.md` (rewrite)

**Interfaces:**
- Consumes: everything. This task must not change any generated output.

**Before deleting `photographs/`:** every image must already be inside `content/`. Tasks 2 and 3 *copied* rather than moved, so the originals are still there — that is what makes this step safe, and what makes the count check below meaningful.

- [ ] **Step 1: Write the failing checks**

`test/checks/90-clean.sh`:

```bash
n=$(ls -1 ./*.php 2>/dev/null | wc -l)
[ "$n" -eq 0 ] && ok "no PHP entry points remain" || no "PHP files remain ($n)"

for d in smarty-3.1.29 bower_components templates templates_c cache plugins configs milestone photographs; do
  [ -d "$d" ] && no "$d removed" || ok "$d removed"
done

missing_file bower.json "bower.json removed"

# content survived the deletion
n=$(find content -name '*.jpg' | wc -l)
[ "$n" -eq 141 ] && ok "all 141 photographs live in content/" || no "photographs in content/ (got $n, want 141)"
```

- [ ] **Step 2: Run to verify it fails**

```bash
./test/run.sh
```

Expected: FAIL — `PHP files remain (4)`, `smarty-3.1.29 removed`, and so on.

- [ ] **Step 3: Confirm nothing is lost before deleting**

```bash
echo "in content/: $(find content -name '*.jpg' | wc -l)   (expect 141)"
echo "in photographs/ (sources): $(find photographs -path '*/small/*.jpg' -o -path 'photographs/portfolio/*.jpg' | wc -l)   (expect 141)"
```

Both must print 141. **If they do not, stop** — Task 2 or 3 did not migrate everything, and deleting `photographs/` would lose photographs.

- [ ] **Step 4: Delete**

```bash
git rm -r -q --cached smarty-3.1.29 bower_components templates templates_c \
  cache plugins configs photographs
rm -rf smarty-3.1.29 bower_components templates templates_c cache plugins \
  configs photographs milestone
git rm -q about.php galleries.php gallery.php index.php \
  _galleries.inc.php _smarty.inc.php bower.json
```

(`milestone/` is empty, so git never tracked it; remove it from disk only. It was world-writable, `0777`.)

- [ ] **Step 5: Rewrite the README**

`README.md`:

```markdown
# www.enricod.it

Photographs by Enrico Donelli. A static site built with Hugo.

## Requirements

Hugo **extended** 0.146 or newer (`hugo version` must print `+extended`).
Nothing else — no Node, no PHP, no package manager.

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

## Deploying

`git push vps main`. See [docs/DEPLOY.md](docs/DEPLOY.md).

## Documents

- [Design spec](docs/superpowers/specs/2026-09-16-hugo-rebuild-design.md)
- [Implementation plan](docs/superpowers/plans/2026-09-16-hugo-rebuild.md)
```

- [ ] **Step 6: Run tests to verify they pass**

```bash
./test/run.sh
```

Expected: `ALL PASS` — including every check from Tasks 1–9, proving the deletion changed no output.

- [ ] **Step 7: Commit**

```bash
git add -A
git commit -m "Remove the PHP site

Deletes Smarty 3.1.29, bower_components, the PHP entry points, the Smarty
templates and compiled caches, and photographs/ (all 141 images now live
in content/ as page bundles).

The site as it ran since 2017 remains at 98f0091."
```

---

## Self-Review

**Spec coverage.** Every section of the spec maps to a task: content model → 2, 3; image pipeline → 5, 7; pages and templates → 4, 5, 6, 7; typography self-hosted → 4; URLs → 9; build and deploy → 9; migration → 2, 3, 10; verification → the check files; analytics dropped and no third-party requests → 4 (`70-privacy.sh`) and 10.

**Deliberately out of scope.** The web admin (spec records its shape and its one consequence). Re-exported high-resolution originals — drop-in later, no task needed.

**Known open question.** Autoplay is omitted per the spec. If the owner asks for it back, it is one `setInterval` in `viewer.js` plus deleting two assertions in `40-home.sh`.

**Type consistency.** `imageset.html` takes `img`, `widths`, `alt`, `class`, `sizes`, `extra` and is called with that shape in Tasks 5, 6, 7. `print.html` takes `img`, `caption`, `index`, `total`. CSS variables `--ink`, `--paper`, `--mute`, `--frame`, `--pad`, `--ar` are defined in Task 4 and used consistently after. `.tile`, `.cover`, `.print`, `.slide`, `.justified` are each introduced once and asserted by the matching check file.

**Counts used throughout:** ethiopia 21, mongolia 105, padania 8, portfolio 7, total 141.
