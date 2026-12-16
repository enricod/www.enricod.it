# Assertion helpers. Sourced by run.sh; sets FAILED=1 on any failure.
FAILED=0
ok(){ printf '  \033[32mok\033[0m    %s\n' "$1"; }
no(){ printf '  \033[31mFAIL\033[0m  %s\n' "$1"; FAILED=1; }

have_file(){ [ -f "$1" ] && ok "${2:-$1}" || no "${2:-no $1} (missing: $1)"; }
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

# Le foto del portfolio (la home). Stessi formati che Hugo tratta come immagini.
portfolio_images(){ ls content/portfolio/*.jpg content/portfolio/*.jpeg content/portfolio/*.png content/portfolio/*.webp 2>/dev/null; }
portfolio_count(){ portfolio_images | wc -l; }

# Le gallerie: ogni cartella in content/galleries/ con un index.md.
galleries(){ for d in content/galleries/*/; do [ -f "$d/index.md" ] && basename "$d"; done; }
gallery_images(){ ls content/galleries/"$1"/*.jpg content/galleries/"$1"/*.jpeg content/galleries/"$1"/*.png content/galleries/"$1"/*.webp 2>/dev/null; }
gallery_count(){ gallery_images "$1" | wc -l; }
