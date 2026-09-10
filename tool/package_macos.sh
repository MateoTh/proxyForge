#!/usr/bin/env bash
#
# package_macos.sh — construit proxyforge en release et produit un .dmg
# distribuable (FT-037). NON SIGNÉ : bêta ; Gatekeeper demandera un clic droit →
# Ouvrir au premier lancement (la signature/notarisation est la Phase 3.1).
#
# Sans dépendance externe : utilise hdiutil (natif macOS). Idempotent.
#
# Usage :  bash tool/package_macos.sh
# Sortie :  build/dist/proxyforge-<version>.dmg
#
set -euo pipefail

cd "$(dirname "$0")/.."
ROOT="$(pwd)"

# 1. Le moteur d'upscale doit être présent (sinon l'app sortirait sans upscale).
if [ ! -x "third_party/engine/macos/upscayl-bin" ]; then
  echo "erreur : moteur d'upscale absent (third_party/engine/macos/upscayl-bin)." >&2
  echo "        Lancez d'abord : tool/fetch_engine.sh" >&2
  exit 1
fi

# 2. Version depuis pubspec (source unique), sans le numéro de build (+N).
VERSION="$(sed -n 's/^version: *\([^+]*\).*/\1/p' pubspec.yaml | tr -d '[:space:]')"
if [ -z "$VERSION" ]; then
  echo "erreur : version introuvable dans pubspec.yaml" >&2
  exit 1
fi

# 3. Build release (déclenche la build phase qui embarque le moteur + licences).
echo "→ flutter build macos --release (version $VERSION)"
flutter build macos --release

APP="build/macos/Build/Products/Release/proxyforge.app"
if [ ! -d "$APP" ]; then
  echo "erreur : app release introuvable ($APP)" >&2
  exit 1
fi

# 4. Vérifications de contenu (garde-fous : moteur + assets de licence).
for path in \
  "Contents/Helpers/upscayl-bin" \
  "Contents/Resources/engine/models" \
  "Contents/Frameworks/App.framework/Versions/A/Resources/flutter_assets/assets/licenses/NOTICE.txt"
do
  if [ ! -e "$APP/$path" ]; then
    echo "erreur : élément attendu absent du bundle : $path" >&2
    exit 1
  fi
done

# 5. Assemblage du .dmg via un dossier de staging (app + lien /Applications).
OUT="build/dist"
mkdir -p "$OUT"
DMG="$OUT/proxyforge-$VERSION.dmg"
rm -f "$DMG"

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"

echo "→ hdiutil create $DMG"
hdiutil create \
  -volname "proxyforge $VERSION" \
  -srcfolder "$STAGE" \
  -fs HFS+ \
  -format UDZO \
  -ov \
  "$DMG" >/dev/null

echo "OK → $ROOT/$DMG"
echo "   (non signé : au premier lancement, clic droit sur l'app → Ouvrir)"
