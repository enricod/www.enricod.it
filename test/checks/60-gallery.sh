for g in ethiopia mongolia padania; do
  have_file "public/galleries/$g/index.html" "$g page builds"
done

count_re_is public/galleries/ethiopia/index.html 'class="tile"' 21  "ethiopia shows all 21"
count_re_is public/galleries/mongolia/index.html 'class="tile"' 105 "mongolia shows all 105"
count_re_is public/galleries/padania/index.html  'class="tile"' 8   "padania shows all 8"

contains public/galleries/ethiopia/index.html 'Economopulos' "ethiopia summary rendered"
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

# Ruling 2: meta line prefers a gallery's status over its year
contains public/galleries/padania/index.html  "8 photographs — in progress" "padania meta shows its status, not a year"
contains public/galleries/ethiopia/index.html "21 photographs — 2014"       "ethiopia meta shows its year"

# caption/alt fallback: never leak a raw filename
lacks    public/galleries/mongolia/index.html 'data-caption="20160'   "captions are never raw filenames"
lacks    public/galleries/mongolia/index.html 'alt="20160'            "alt text is never a raw filename"
contains public/galleries/mongolia/index.html 'photograph 1 of 105'   "uncaptioned images get a positional alt"
contains public/galleries/ethiopia/index.html 'alt="Addis Abeba"'     "an explicit caption still wins"
contains public/galleries/ethiopia/index.html 'data-caption="wedding in Harar"' "explicit captions reach the lightbox"
