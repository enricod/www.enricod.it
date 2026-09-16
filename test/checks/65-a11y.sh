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

# Ruling 1: static assertions standing in for a browser check at phone width.
contains assets/css/site.css '@media (max-width: 760px)'  "narrow-viewport rules exist"
contains public/index.html   'width=device-width'         "viewport meta is present"
contains assets/css/site.css 'flex-wrap: wrap'            "the gallery grid wraps rather than overflowing"
contains assets/css/site.css 'calc(var(--ar) * 140px)'    "galleries-index covers are tuned for narrow viewports"
if grep -oE 'min-width: *[0-9]+px' assets/css/site.css | grep -oE '[0-9]+' | awk '$1 > 400 {found=1} END {exit !found}'; then
  no "no min-width wider than a 400px viewport"
else
  ok "no min-width wider than a 400px viewport"
fi

# Ruling 2: widen caption/alt coverage beyond ethiopia to padania and mongolia.
for g in ethiopia mongolia padania; do
  if grep -oE 'alt="[^"]*"' "public/galleries/$g/index.html" | grep -qE 'alt="[^"]*\.jpg"'; then
    no "$g: no alt text is a raw filename"
  else
    ok "$g: no alt text is a raw filename"
  fi
  if grep -q 'data-caption="[^"]*\.jpg"' "public/galleries/$g/index.html"; then
    no "$g: no caption is a raw filename"
  else
    ok "$g: no caption is a raw filename"
  fi
done
contains public/galleries/padania/index.html 'photograph 1 of 8' "padania uncaptioned tiles get a positional alt"
