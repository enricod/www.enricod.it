n=$(portfolio_count)
contains public/index.html 'class="print"'        "homepage renders the framed print"
count_is public/index.html 'data-print-index="'  "$n" "homepage carries every portfolio frame"
contains public/index.html 'data-print-index="0"' "first frame is index 0"
contains public/index.html 'srcset'               "responsive srcset is emitted"
matches  public/index.html 'width="[0-9]+"'       "intrinsic width is set (no layout shift)"
matches  public/index.html 'height="[0-9]+"'      "intrinsic height is set"
contains    public/index.html 'loading="eager"'      "the visible first print loads eagerly"
count_re_is public/index.html 'loading="lazy"' "$((n - 1))" "the hidden prints stay lazy"

# manual advance only
lacks assets/js/viewer.js 'setInterval'   "homepage stepper does not autoplay"
lacks public/index.html   'data-autoplay' "no autoplay hook in the markup"

# never upscale: a 1600w candidate may appear only if some source is at
# least 1600px wide.
widest=0
for f in $(portfolio_images); do
  w=$(file -b "$f" | grep -oE ', [0-9]+x[0-9]+' | tail -1 | grep -oE '[0-9]+' | head -1)
  [ "${w:-0}" -gt "$widest" ] && widest=$w
done
if [ "$widest" -lt 1600 ]; then
  lacks public/index.html '1600w' "no upscaled 1600w candidate (widest source ${widest}px)"
else
  ok "1600w candidate allowed (widest source ${widest}px)"
fi
