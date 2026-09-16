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
# (the Instagram and Flickr links in the footer), so asset-loading attributes,
# CSS fetches and resource hints are each tested specifically.

if grep -rqE '(src|srcset|data-src)="https?://' public/ 2>/dev/null; then
  no "no external script, image or media sources"
else
  ok "no external script, image or media sources"
fi

# rel=canonical is metadata only — browsers never fetch it — and it must be
# an absolute URL by design, so exclude it; anything else absolute is a real
# outbound asset request.
if grep -rhoE '<link[^>]*>' public/ 2>/dev/null | grep -v 'rel="canonical"' | grep -qE 'href="https?://'; then
  no "no external stylesheets or fonts"
else
  ok "no external stylesheets or fonts"
fi

# the canonical link, when present, must point at our own site
if grep -rhoE '<link[^>]*rel="canonical"[^>]*>' public/ 2>/dev/null | grep -qvE 'href="https://www\.enricod\.it/'; then
  no "canonical links point at www.enricod.it"
else
  ok "canonical links point at www.enricod.it"
fi

# protocol-relative URLs inherit the page scheme and still leave the origin
if grep -rqE '(src|srcset|href)="//' public/ 2>/dev/null; then
  no "no protocol-relative asset URLs"
else
  ok "no protocol-relative asset URLs"
fi

# CSS can fetch across origins with no HTML attribute involved at all
if grep -rqE '@import[^;]*(https?:)?//|url\(\s*["'"'"']?\s*(https?:)?//' public/ 2>/dev/null; then
  no "no cross-origin CSS @import or url()"
else
  ok "no cross-origin CSS @import or url()"
fi

# a resource hint opens a connection to another host with no asset attached
if grep -rqE 'rel="(preconnect|dns-prefetch)"' public/ 2>/dev/null; then
  no "no preconnect or dns-prefetch hints"
else
  ok "no preconnect or dns-prefetch hints"
fi

have_file public/fonts/InterVariable.woff2 "Inter is self-hosted"
