have_file content/portfolio/index.md "portfolio bundle exists"

# Le foto della home sono quelle in content/portfolio/: quante sono non è
# fisso, ne basta almeno una. 40-home.sh legge lo stesso numero.
n=$(portfolio_count)
[ "$n" -ge 1 ] && ok "portfolio has images ($n)" || no "portfolio has no images"

# Senza una voce in resources: la didascalia in home sarebbe il nome del file.
for f in $(portfolio_images); do
  contains content/portfolio/index.md "src: $(basename "$f")" "caption for $(basename "$f")"
done

contains content/portfolio/index.md "render: never" "portfolio is headless"
missing_file public/portfolio/index.html "portfolio publishes no page"
