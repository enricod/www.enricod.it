for g in ethiopia mongolia padania; do
  have_file "content/galleries/$g/index.md" "$g bundle exists"
done

# counts must match the source exactly
n=$(ls content/galleries/ethiopia/*.jpg 2>/dev/null | wc -l)
[ "$n" -eq 21 ]  && ok "ethiopia has 21 images"  || no "ethiopia images (got $n, want 21)"
n=$(ls content/galleries/mongolia/*.jpg 2>/dev/null | wc -l)
[ "$n" -eq 105 ] && ok "mongolia has 105 images" || no "mongolia images (got $n, want 105)"
n=$(ls content/galleries/padania/*.jpg 2>/dev/null | wc -l)
[ "$n" -eq 8 ]   && ok "padania has 8 images"    || no "padania images (got $n, want 8)"

# front matter normalised
contains content/galleries/ethiopia/index.md "title: 'Ethiopia'"            "ethiopia title normalised"
contains content/galleries/mongolia/index.md "title: 'Mongolia'"            "mongolia title normalised"
contains content/galleries/padania/index.md  "title: 'Padania landscape'"   "padania title normalised"
contains content/galleries/ethiopia/index.md "cover: 5.jpg"           "ethiopia cover"
contains content/galleries/ethiopia/index.md "Economopulos"                 "ethiopia summary carried over verbatim"
contains content/galleries/ethiopia/index.md "Addis Abeba"            "ethiopia caption normalised from 'titolo'"
contains content/galleries/mongolia/index.md "cover: 20160709-IMG_2630-Modifica.jpg" "mongolia cover"
contains content/galleries/padania/index.md  "colata di cemento"      "padania summary carried over"
contains content/galleries/padania/index.md  "status: 'in progress'"        "padania status preserved"

# the empty placeholder entries must not survive
lacks content/galleries/mongolia/index.md "src: ''"  "mongolia has no empty placeholder resource"
lacks content/galleries/padania/index.md  "src: ''"  "padania has no empty placeholder resource"
