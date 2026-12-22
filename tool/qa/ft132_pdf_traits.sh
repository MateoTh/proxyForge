#!/bin/sh
# FT-132 QA : rend les PDF de refs/reglages-refonte/pdf en images (Quick Look,
# macOS), puis découpe le coin haut-gauche de la première carte (traits) et
# une vignette de page (cartes à deux côtés). À lancer depuis la racine, après
# `flutter test tool/qa/ft132_pdf_traits_test.dart`.
set -e
dir=refs/reglages-refonte/pdf
tmp=$(mktemp -d)
for pdf in "$dir"/*.pdf; do
  name=$(basename "$pdf" .pdf)
  qlmanage -t -s 14032 -o "$tmp" "$pdf" >/dev/null 2>&1
  png="$tmp/$name.pdf.png"
  w=$(sips -g pixelWidth "$png" | awk '/pixelWidth/ {print $2}')
  # px par mm (A4 : 210 mm de large) ; coin de la carte (8,5 ; 14,5) mm.
  ppm=$(echo "$w / 210" | bc -l)
  x=$(printf '%.0f' "$(echo "4.5 * $ppm" | bc -l)")
  y=$(printf '%.0f' "$(echo "10.5 * $ppm" | bc -l)")
  s=$(printf '%.0f' "$(echo "11 * $ppm" | bc -l)")
  sips -c "$s" "$s" --cropOffset "$y" "$x" "$png" --out "$dir/$name-coin.png" >/dev/null
  sips -Z 700 "$png" --out "$dir/$name-page.png" >/dev/null
done
rm -rf "$tmp"
