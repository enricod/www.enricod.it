contains public/index.html 'class="print"'        "homepage renders the framed print"
count_is public/index.html 'data-print-index="'  7 "homepage carries all 7 portfolio frames"
contains public/index.html 'data-print-index="0"' "first frame is index 0"
contains public/index.html 'srcset'               "responsive srcset is emitted"
matches  public/index.html 'width="[0-9]+"'       "intrinsic width is set (no layout shift)"
matches  public/index.html 'height="[0-9]+"'      "intrinsic height is set"
contains    public/index.html 'loading="eager"'      "the visible first print loads eagerly"
count_re_is public/index.html 'loading="lazy"' 6     "the six hidden prints stay lazy"

# manual advance only
lacks assets/js/viewer.js 'setInterval'   "homepage stepper does not autoplay"
lacks public/index.html   'data-autoplay' "no autoplay hook in the markup"

# never upscale: portfolio sources are 1280px wide, so no 1600w candidate
lacks public/index.html '1600w'                   "no upscaled 1600w candidate"
