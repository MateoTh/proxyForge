# proxyforge

Decklist Magic (`.txt`) → images de cartes Scryfall, upscalées par le moteur
**embarqué** `upscayl-bin` (AGPL-3.0, helper d'upscale à jour ; modèles
Real-ESRGAN BSD-3), puis
deux sorties au choix : un **ZIP** prêt à importer dans
[Proxxied](https://proxxied.com) et/ou un **PDF imprimable** mis en page par
l'application (A4 / A3 / Letter / Tabloid, fond perdu, recto-verso, traits de
coupe). Avant de forger, un écran **Aperçu** permet de choisir l'artwork de
chaque carte parmi ses impressions, et de régler les **jetons** que le deck
crée (détectés via Scryfall, imprimés recto-verso deux par carte, dos au
choix, section `// Jetons` dans la decklist). Application desktop Flutter,
macOS + Windows.

Portage du script Python `refs/proxyforge/proxyforge.py` (spécification de
référence du pipeline decklist → ZIP). Brief : `refs/proxyforge/PORTAGE.md`.
Décisions produit et faits figés : `agents/architecture/overview.md`. Specs
réalisées : `specs/done/` (EN-000, FT-001 … FT-024).

Lancer : `tool/fetch_engine.sh` une fois (moteur d'upscale, 76 Mo, sous
`third_party/engine/`, non versionné), puis `flutter run -d macos` (ou
`-d windows`). Sans le moteur, l'upscale est indisponible (PDF depuis les
images Scryfall brutes). Tests : `flutter test`.

Régénérer les icônes d'app (macOS, iOS, Android) : `tool/gen_mobile_icons.sh`.
Une seule icône : `swift tool/gen_icon.swift <sortie.png> [taille] [squircle|square|logo]`
(`squircle` = macOS, `square` = iOS et lanceur Android, `logo` = couches
adaptatives Android sur fond transparent).
produit le master ; les 7 tailles du catalogue
(`macos/Runner/Assets.xcassets/AppIcon.appiconset/`) se déclinent par `sips -z`.

Construire un `.dmg` distribuable (macOS) : `bash tool/package_macos.sh` →
`build/dist/proxyforge-<version>.dmg` (build release + moteur embarqué). Le
`.dmg` est **non signé** (bêta) : au premier lancement, clic droit sur l'app →
Ouvrir. Signature / notarisation : Phase 3.1 (`refs/desktop-release/PLAN.md`).

Agents : lire [CLAUDE.md](CLAUDE.md) puis [AGENTS.md](AGENTS.md).
