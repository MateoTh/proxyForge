# proxyforge

Decklist Magic (`.txt`) → images de cartes Scryfall, upscalées par le moteur
**embarqué** `realesrgan-ncnn-vulkan` (MIT, modèles Real-ESRGAN BSD-3) — ou
par [Upscayl](https://upscayl.org) s'il est installé —, puis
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
`-d windows`). Sans le moteur, l'app se rabat sur un Upscayl installé.
Tests : `flutter test`.

Agents : lire [CLAUDE.md](CLAUDE.md) puis [AGENTS.md](AGENTS.md).
