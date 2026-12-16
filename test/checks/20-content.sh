for g in ethiopia mongolia padania; do
  have_file "content/galleries/$g/index.md" "$g bundle exists"
done

# Ogni galleria ha almeno una foto. Il numero non è fisso: i test che
# seguono confrontano il sito generato con le foto presenti nelle cartelle.
for g in $(galleries); do
  n=$(gallery_count "$g")
  [ "$n" -ge 1 ] && ok "$g has images ($n)" || no "$g has no images"
done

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
