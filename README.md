# proxyforge

Decklist Magic (`.txt`) → images de cartes Scryfall, upscalées par le moteur
**embarqué** `upscayl-bin` (AGPL-3.0, helper d'upscale à jour ; modèles
Real-ESRGAN BSD-3), puis
mises en page par l'application dans un **PDF imprimable** (A4 / A3 / Letter / Tabloid, fond perdu, recto-verso, traits de
coupe). Avant de forger, un écran **Aperçu** permet de choisir l'artwork de
chaque carte parmi ses impressions, et de régler les **jetons** que le deck
crée (détectés via Scryfall, imprimés recto-verso deux par carte, dos au
choix, section `// Jetons` dans la decklist). Application desktop Flutter,
macOS + Windows.

Portage du script Python `refs/proxyforge/proxyforge.py` (spécification de
référence du pipeline decklist → images ; son étape ZIP n'est plus portée,
FT-095). Brief : `refs/proxyforge/PORTAGE.md`.
Décisions produit et faits figés : `agents/architecture/overview.md`. Specs
réalisées : `specs/done/` (EN-000, FT-001 … FT-024).

Lancer : `tool/fetch_engine.sh` une fois (moteur d'upscale, 76 Mo, sous
`third_party/engine/`, non versionné), puis `flutter run -d macos` (ou
`-d windows`). Sans le moteur, l'upscale est indisponible (PDF depuis les
images Scryfall brutes). Tests : `flutter test`.

Régénérer les icônes d'app (macOS, Windows `.ico`, iOS, Android, web) :
`tool/gen_icons.sh` (logo Forge, `refs/theme-forge/logo/`, FT-093).
Une seule icône : `swift tool/gen_icon.swift <sortie.png> <taille> <mode>`, avec
`macos`, `windows` (16, 24, 32, 48, 256), `square` (iOS, lanceur Android, PWA),
`maskable`, `foreground` ou `monochrome` (couches adaptatives Android).
Assembler un `.ico` : `swift tool/gen_icon.swift --ico <sortie.ico> <png>…`.
produit le master ; les 7 tailles du catalogue
(`macos/Runner/Assets.xcassets/AppIcon.appiconset/`) se déclinent par `sips -z`.

Construire un `.dmg` distribuable (macOS) : `bash tool/package_macos.sh` →
`build/dist/proxyforge-<version>.dmg` (build release + moteur embarqué). Le
`.dmg` est **non signé** (bêta) : au premier lancement, clic droit sur l'app →
Ouvrir. Signature / notarisation : Phase 3.1 (`refs/desktop-release/PLAN.md`).

Construire pour Windows **sans PC Windows** : le workflow GitHub Actions
`.github/workflows/windows-release.yml` compile sur un runner Windows (FT-083).

- Lancement manuel (Actions → « Windows release » → Run workflow) → artefact
  `proxyforge-windows` à télécharger.
- Tag `v<version>` (= `version` de `pubspec.yaml`, sans `+N`) poussé →
  version GitHub (marquée « latest ») avec `proxyforge-<version>-windows-setup.exe`
  (installeur par utilisateur, sans admin), `proxyforge-<version>-windows.zip`
  (portable, à extraire avant de lancer) et `proxyforge-windows-setup.exe`
  (le même installeur sous un nom fixe : le bouton « Version Windows » du web
  pointe sur `releases/latest/download/proxyforge-windows-setup.exe`, FT-110).

Sur une machine Windows (VS « Développement Desktop en C++ » + Flutter) :
`bash tool/fetch_engine.sh` puis `pwsh tool/package_windows.ps1` → mêmes
fichiers sous `build/dist/` (installeur seulement si Inno Setup 6 est installé).
Le runtime MSVC (`msvcp140`, `vcruntime140*`, `vcomp140` du moteur) est
embarqué. **Non signé** (bêta) : SmartScreen affiche « Windows a protégé votre
ordinateur » → Informations complémentaires → Exécuter quand même (signature :
Phase 3.2).

Builds **mobiles** (iOS, Android) : `flutter build ipa` ou `flutter build apk`
pour une app installée à la main. Pour une build **destinée à un store**
(App Store, Google Play), ajouter `--dart-define=PROXYFORGE_STORE=true`
(`flutter build ipa --dart-define=PROXYFORGE_STORE=true`,
`flutter build appbundle --dart-define=PROXYFORGE_STORE=true`) : Riftbound n'y
est pas inscrit (FT-119 — Riot n'autorise pas son contenu dans une app publiée
sur un store sans licence écrite). Sans ce réglage, Riftbound est inscrit.

Catalogue Riftbound embarqué (`assets/riftbound/catalog.json`, FT-119) : à
régénérer à chaque extension par `dart run tool/riftbound/gen_catalog.dart`
(une requête à la galerie officielle, une à l'index DotGG), puis `flutter test`.

Version **web**, sans installation (EN-005) : la même interface desktop dans
le navigateur, **sans upscale**, images Scryfall seulement (Gatherer refuse
les navigateurs), sorties **téléchargées**, réglages et Mes designs gardés dans
le navigateur (IndexedDB). Aucun serveur : site statique. Sur un téléphone
(fenêtre de moins de 720 px), ce sont les écrans de l'app mobile (FT-086).
L'accueil web (FT-089) guide la première visite : « Essayer avec un exemple »,
aperçu des cartes de la decklist au fil de la frappe, les trois étapes
(« Comment ça marche » sur téléphone),
et un écran de chargement pendant le démarrage.

- En local : `flutter build web --release --no-web-resources-cdn` puis servir
  `build/web/` (par exemple `python3 -m http.server -d build/web 8080`).
- Publication : workflow `.github/workflows/web-pages.yml`, lancé à la main
  depuis `main` (Actions → « Web (GitHub Pages) » → Run workflow), une fois
  réglé Settings → Pages → Source : **GitHub Actions**. Adresse :
  <https://mateoth.github.io/proxyForge/>.

Agents : lire [CLAUDE.md](CLAUDE.md) puis [AGENTS.md](AGENTS.md).
