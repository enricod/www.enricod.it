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
