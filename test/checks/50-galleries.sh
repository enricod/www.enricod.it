have_file public/galleries/index.html "galleries page builds"
count_re_is public/galleries/index.html 'class="cover"' "$(galleries | wc -l)" "every gallery listed"
contains public/galleries/index.html 'Ethiopia'  "ethiopia listed"
contains public/galleries/index.html 'Mongolia'  "mongolia listed"
contains public/galleries/index.html 'Padania'   "padania listed"
for g in $(galleries); do
  n=$(gallery_count "$g")
  contains public/galleries/index.html "$n photographs" "$g count shown ($n)"
done
matches  public/galleries/index.html '--ar:0\.9[0-9]' "padania cover keeps its square ratio"
matches  public/galleries/index.html '--ar:1\.[45]'   "landscape covers keep their 3:2 ratio"
