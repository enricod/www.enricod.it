have_file content/portfolio/index.md "portfolio bundle exists"

n=$(ls content/portfolio/*.jpg 2>/dev/null | wc -l)
[ "$n" -eq 7 ] && ok "portfolio has 7 images" || no "portfolio images (got $n, want 7)"

contains content/portfolio/index.md "render: never" "portfolio is headless"
missing_file public/portfolio/index.html "portfolio publishes no page"
