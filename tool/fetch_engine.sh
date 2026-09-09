#!/usr/bin/env bash
# Récupère le moteur d'upscale embarqué (FT-031) : realesrgan-ncnn-vulkan
# (MIT, build officiel 20220424, universel macOS + Windows) et les modèles
# Real-ESRGAN (BSD-3). Dépose tout sous third_party/engine/ (gitignored) ;
# les builds macOS / Windows copient ce dossier dans l'application.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DEST="$ROOT/third_party/engine"
BASE="https://github.com/xinntao/Real-ESRGAN/releases/download/v0.2.5.0"
MAC_ZIP="realesrgan-ncnn-vulkan-20220424-macos.zip"
WIN_ZIP="realesrgan-ncnn-vulkan-20220424-windows.zip"
MAC_SHA="e0ad05580abfeb25f8d8fb55aaf7bedf552c375b5b4d9bd3c8d59764d2cc333a"
WIN_SHA="abc02804e17982a3be33675e4d471e91ea374e65b70167abc09e31acb412802d"
LICENSE_URL="https://raw.githubusercontent.com/xinntao/Real-ESRGAN-ncnn-vulkan/master/LICENSE"
MODELS_LICENSE_URL="https://raw.githubusercontent.com/xinntao/Real-ESRGAN/master/LICENSE"

if [ -x "$DEST/macos/realesrgan-ncnn-vulkan" ] && [ -f "$DEST/windows/realesrgan-ncnn-vulkan.exe" ] \
   && [ -f "$DEST/models/realesrgan-x4plus.bin" ] && [ "${FORCE:-0}" != "1" ]; then
  echo "moteur déjà présent dans $DEST (FORCE=1 pour retélécharger)"
  exit 0
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

fetch() { # url sha dest
  curl -sSL -o "$3" "$1"
  echo "$2  $3" | shasum -a 256 -c - >/dev/null || { echo "empreinte SHA-256 inattendue pour $1" >&2; exit 1; }
}

echo "téléchargement du build macOS…";   fetch "$BASE/$MAC_ZIP" "$MAC_SHA" "$TMP/mac.zip"
echo "téléchargement du build Windows…"; fetch "$BASE/$WIN_ZIP" "$WIN_SHA" "$TMP/win.zip"
unzip -q -o "$TMP/mac.zip" -d "$TMP/mac"
unzip -q -o "$TMP/win.zip" -d "$TMP/win"

rm -rf "$DEST"
mkdir -p "$DEST/macos" "$DEST/windows" "$DEST/models" "$DEST/licenses"
cp "$TMP/mac/realesrgan-ncnn-vulkan" "$DEST/macos/"
chmod +x "$DEST/macos/realesrgan-ncnn-vulkan"
cp "$TMP/win/realesrgan-ncnn-vulkan.exe" "$TMP/win/vcomp140.dll" "$DEST/windows/"
# Modèles retenus : realesrgan-x4plus (qualité, défaut), realesrgan-x4plus-anime
# (3× plus rapide), realesr-animevideov3-x2/x3/x4 (natifs, légers).
cp "$TMP/mac/models/"*.param "$TMP/mac/models/"*.bin "$DEST/models/"
curl -sSL -o "$DEST/licenses/LICENSE-realesrgan-ncnn-vulkan.txt" "$LICENSE_URL"
curl -sSL -o "$DEST/licenses/LICENSE-Real-ESRGAN-models.txt" "$MODELS_LICENSE_URL"
cat > "$DEST/VERSION" <<V
realesrgan-ncnn-vulkan 20220424 (Real-ESRGAN v0.2.5.0) — MIT ; modèles Real-ESRGAN — BSD-3
macos.zip sha256 $MAC_SHA
windows.zip sha256 $WIN_SHA
V
echo "moteur déposé dans $DEST :"
du -sh "$DEST"/* | sed 's/^/  /'
