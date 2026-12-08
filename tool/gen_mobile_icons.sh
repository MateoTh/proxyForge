#!/usr/bin/env bash
# gen_mobile_icons.sh — régénère toutes les icônes d'application mobiles
# (FT-051) et web (EN-005) à partir de tool/gen_icon.swift. Chaque taille est **rendue**, pas
# rééchantillonnée : les petites tailles restent nettes.
#
# Usage : tool/gen_mobile_icons.sh   (depuis la racine du dépôt, sur macOS)
set -euo pipefail

cd "$(dirname "$0")/.."
GEN="swift tool/gen_icon.swift"

IOS="ios/Runner/Assets.xcassets/AppIcon.appiconset"
RES="android/app/src/main/res"

echo "== iOS (carré plein, sans alpha)"
# Tailles du catalogue : points × échelle.
while IFS=' ' read -r name size; do
  [ -z "$name" ] && continue
  $GEN "$IOS/$name" "$size" square
done <<'SIZES'
Icon-App-20x20@1x.png 20
Icon-App-20x20@2x.png 40
Icon-App-20x20@3x.png 60
Icon-App-29x29@1x.png 29
Icon-App-29x29@2x.png 58
Icon-App-29x29@3x.png 87
Icon-App-40x40@1x.png 40
Icon-App-40x40@2x.png 80
Icon-App-40x40@3x.png 120
Icon-App-60x60@2x.png 120
Icon-App-60x60@3x.png 180
Icon-App-76x76@1x.png 76
Icon-App-76x76@2x.png 152
Icon-App-83.5x83.5@2x.png 167
Icon-App-1024x1024@1x.png 1024
SIZES

echo "== Android (lanceur classique 48 dp, couches adaptatives 108 dp)"
# densité:facteur — mdpi = 1×.
for entry in mdpi:1 hdpi:1.5 xhdpi:2 xxhdpi:3 xxxhdpi:4; do
  density="${entry%%:*}"
  factor="${entry##*:}"
  dir="$RES/mipmap-$density"
  mkdir -p "$dir"
  legacy=$(awk "BEGIN{printf \"%d\", 48 * $factor + 0.5}")
  adaptive=$(awk "BEGIN{printf \"%d\", 108 * $factor + 0.5}")
  $GEN "$dir/ic_launcher.png" "$legacy" square
  $GEN "$dir/ic_launcher_foreground.png" "$adaptive" logo
  # Couche thématique (Android 13+) : même dessin, le système la reteinte.
  $GEN "$dir/ic_launcher_monochrome.png" "$adaptive" logo
done

echo "== Web (EN-005 : carré plein, comme iOS ; maskable = même dessin)"
for size in 192 512; do
  $GEN "web/icons/Icon-$size.png" "$size" square
  $GEN "web/icons/Icon-maskable-$size.png" "$size" square
done
$GEN "web/favicon.png" 32 square

echo "== macOS (inchangé, FT-042)"
for size in 16 32 64 128 256 512 1024; do
  $GEN "macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_$size.png" "$size"
done

echo "OK"
