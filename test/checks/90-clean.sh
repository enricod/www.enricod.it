n=$(ls -1 ./*.php 2>/dev/null | wc -l)
[ "$n" -eq 0 ] && ok "no PHP entry points remain" || no "PHP files remain ($n)"

for d in smarty-3.1.29 bower_components templates templates_c cache plugins configs milestone photographs css fonts img; do
  [ -d "$d" ] && no "$d removed" || ok "$d removed"
done

missing_file bower.json "bower.json removed"

# content survived the deletion: the migration brought 141 photographs.
# Almeno 141, non esattamente: aggiungerne di nuove è normale.
n=$(find content -name '*.jpg' | wc -l)
[ "$n" -ge 141 ] && ok "the 141 migrated photographs live in content/ ($n)" || no "photographs in content/ (got $n, want at least 141)"
