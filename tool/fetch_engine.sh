#!/usr/bin/env bash
# Récupère le moteur d'upscale embarqué (FT-034) : upscayl-bin (AGPL-3.0,
# build 20251207, ncnn récent, universel macOS + autonome Windows) et les
# modèles Real-ESRGAN (BSD-3). Dépose tout sous third_party/engine/
# (gitignored) ; les builds macOS / Windows copient ce dossier dans l'app.
#
# upscayl-bin est distribué comme HELPER séparé, appelé en sous-processus
# (agrégation) : sa source reste disponible (URL ci-dessous + ce script), sa
# licence AGPL est embarquée dans le bundle (licenses/), cf. NOTICE.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DEST="$ROOT/third_party/engine"

UP_TAG="20251207-174704"
UP_BASE="https://github.com/upscayl/upscayl-ncnn/releases/download/$UP_TAG"
UP_MAC_ZIP="upscayl-bin-$UP_TAG-macos.zip"
UP_WIN_ZIP="upscayl-bin-$UP_TAG-windows.zip"
UP_MAC_SHA="277419791281a56eae0c739c70120b974d7267cf7c2de8e86dc09798d4b314db"
UP_WIN_SHA="1f0f65c5d2ade866555e2ac467d35952c35a47080a4060fe56a1ab028f67258a"
UP_SRC="https://github.com/upscayl/upscayl-ncnn/tree/$UP_TAG"

# Modèles Real-ESRGAN (BSD-3), depuis le build officiel xinntao.
MODELS_BASE="https://github.com/xinntao/Real-ESRGAN/releases/download/v0.2.5.0"
MODELS_ZIP="realesrgan-ncnn-vulkan-20220424-macos.zip"
MODELS_SHA="e0ad05580abfeb25f8d8fb55aaf7bedf552c375b5b4d9bd3c8d59764d2cc333a"
MODELS_LICENSE="https://raw.githubusercontent.com/xinntao/Real-ESRGAN/master/LICENSE"

if [ -x "$DEST/macos/upscayl-bin" ] && [ -f "$DEST/windows/upscayl-bin.exe" ] \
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

echo "téléchargement d'upscayl-bin (macOS)…";   fetch "$UP_BASE/$UP_MAC_ZIP" "$UP_MAC_SHA" "$TMP/up-mac.zip"
echo "téléchargement d'upscayl-bin (Windows)…"; fetch "$UP_BASE/$UP_WIN_ZIP" "$UP_WIN_SHA" "$TMP/up-win.zip"
echo "téléchargement des modèles Real-ESRGAN…"; fetch "$MODELS_BASE/$MODELS_ZIP" "$MODELS_SHA" "$TMP/models.zip"
unzip -q -o "$TMP/up-mac.zip" -d "$TMP/up-mac"
unzip -q -o "$TMP/up-win.zip" -d "$TMP/up-win"
unzip -q -o "$TMP/models.zip" -d "$TMP/models"

MAC_BIN="$(find "$TMP/up-mac" -name upscayl-bin -type f | head -1)"
WIN_BIN="$(find "$TMP/up-win" -name upscayl-bin.exe -type f | head -1)"
MODELS_DIR="$(dirname "$(find "$TMP/models" -name 'realesrgan-x4plus.param' | head -1)")"

rm -rf "$DEST"
mkdir -p "$DEST/macos" "$DEST/windows" "$DEST/models" "$DEST/licenses"
cp "$MAC_BIN" "$DEST/macos/upscayl-bin"; chmod +x "$DEST/macos/upscayl-bin"
cp "$WIN_BIN" "$DEST/windows/upscayl-bin.exe"
cp "$MODELS_DIR/"*.param "$MODELS_DIR/"*.bin "$DEST/models/"
cp "$(find "$TMP/up-mac" -name LICENSE -type f | head -1)" "$DEST/licenses/LICENSE-upscayl-bin-AGPL-3.0.txt"
curl -sSL -o "$DEST/licenses/LICENSE-Real-ESRGAN-models-BSD-3.txt" "$MODELS_LICENSE"
cat > "$DEST/licenses/NOTICE.txt" <<NOTICE
proxyforge embarque, comme composants séparés appelés en sous-processus :

- upscayl-bin ($UP_TAG) — moteur d'upscale, licence AGPL-3.0.
  Code source : $UP_SRC
  (récupéré par tool/fetch_engine.sh ; empreintes SHA-256 figées dans ce script).
  Licence complète : LICENSE-upscayl-bin-AGPL-3.0.txt

- Modèles Real-ESRGAN — licence BSD-3-Clause.
  LICENSE-Real-ESRGAN-models-BSD-3.txt

proxyforge invoque upscayl-bin comme exécutable indépendant (agrégation) et
reste sous sa propre licence.
NOTICE
cat > "$DEST/VERSION" <<V
upscayl-bin $UP_TAG (AGPL-3.0, ncnn récent) — helper d'upscale
modèles Real-ESRGAN (BSD-3, build xinntao 20220424)
upscayl macos.zip sha256 $UP_MAC_SHA
upscayl windows.zip sha256 $UP_WIN_SHA
models.zip sha256 $MODELS_SHA
V
echo "moteur déposé dans $DEST :"
du -sh "$DEST"/* | sed 's/^/  /'
file "$DEST/macos/upscayl-bin" | sed 's/^/  /'
