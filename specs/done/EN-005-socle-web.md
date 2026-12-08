---
id: EN-005
title: "Socle web — proxyforge dans le navigateur, sans upscale, fichiers virtuels, publication GitHub Pages"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [EN-001, EN-004, FT-083]
created: 2026-12-08
updated: 2026-12-08
started: 2026-12-08
completed: 2026-12-08
sdd_pipeline: proxyforge-sdd
phase: P7
---

# EN-005 : Socle web

## Contexte

Retour du premier essai Windows (FT-083, v0.1.0) : la personne visée ne peut
rien installer sur son poste professionnel, qui est verrouillé. Installer un
logiciel freine beaucoup d'utilisateurs. L'utilisateur veut une version qui
s'ouvre dans un navigateur, quitte à renoncer à l'upscale.

**Pas de serveur applicatif.** L'app compilée pour le web tourne entièrement
dans le navigateur, servie comme un site statique. Un serveur qui calcule
(upscale CPU / GPU, PDF côté serveur) est écarté pour trois raisons :
- coût d'exploitation et de protection contre les abus ;
- tous les utilisateurs passeraient par une seule IP chez Scryfall, qui limite
  le débit ;
- le seul gain serait l'upscale.

En statique, chaque navigateur interroge Scryfall avec sa propre IP, comme
l'app desktop.

### Spike du 2026-12-08 (worktree `en/socle-web` ; code du spike dans `refs/socle-web/spike/`, purgé à la clôture P7, voir l'historique git avant la clôture)

**Compilation.** `flutter create --platforms=web` puis `flutter build web` :
- l'app **compile sans modifier le code** ;
- les imports `dart:io` passent à la compilation ;
- mais l'app plante au démarrage, parce que `getApplicationCacheDirectory()`,
  `File`, `Isolate.run` et `Platform` ne fonctionnent pas dans un navigateur.

**CORS.**
- `api.scryfall.com` et `cards.scryfall.io` répondent
  `Access-Control-Allow-Origin: *`.
- Le POST `/cards/collection` envoie `Content-Type: application/json`, ce qui
  déclenche une requête préliminaire. Elle répond 200, avec des en-têtes
  autorisés qui incluent `Content-Type` et `User-Agent`.
- `gatherer.wizards.com` ne renvoie aucun en-tête CORS : il est
  **inaccessible** depuis un navigateur.

**Coût du traitement d'image.** On mesure `flattenBytes` : aplatissement des
PNG Scryfall 745 × 1040 en JPEG sur la couleur de bord. C'est le gros du
calcul de l'écrivain PDF (FT-011). Échantillon : 20 cartes `set:neo`, soit
31,4 Mo de PNG.

| Où | Par carte | Pire carte |
|----|-----------|------------|
| Natif Mac, AOT, un seul fil | 170 ms | 193 ms |
| Chrome, dart2js | 256 ms | 309 ms |
| Chrome, dart2wasm (un seul fil, sans COOP/COEP) | 221 ms | 418 ms |

Ce que ça implique :
- Le navigateur ne traite qu'une carte à la fois, sans isolate, alors que
  l'app native en traite 4 (`NativePdfWriter.concurrency`).
- Pour environ 70 images uniques (deck de 100 cartes), il faut compter près
  de 18 s, contre environ 4 s en natif.
- L'interface se fige environ 0,25 s par carte.
- Sans cache disque, un deck complet retélécharge environ 150 Mo à chaque
  visite.

### Arbitrages utilisateur du 2026-12-08

| Sujet | Décision |
|-------|----------|
| Images hors anglais | **Scryfall seul** sur le web, sans relais Gatherer. La règle « seul service réseau : Scryfall » tient. FT-082 reste actif sur desktop et mobile |
| Fluidité | Calcul en arrière-plan (web workers) **reporté** à un chantier à part. Le socle traite les images une par une et rend la main à l'interface entre deux |
| Persistance | **Réglages et Mes designs** conservés dans le navigateur. Images Scryfall et sorties : seulement pendant la visite |
| Publication | **GitHub Pages**, construit par GitHub Actions comme FT-083. Premier déploiement seulement avec le feu vert de l'utilisateur |
| Polices | **Embarquées pour le web**. Sans polices système, Flutter web télécharge ses polices de repli depuis `fonts.gstatic.com`. On embarque une mono libre (OFL), **sur le web seulement**, et au besoin une police de symboles. Le desktop garde Menlo / Consolas (décision du 2026-09-07 inchangée hors web) |

### Précédent

Le précédent est EN-001, le socle mobile : une deuxième racine de
composition, sans upscale, avec les mêmes domaine, pipeline et Cubit. Le web
en ajoute une troisième.

La différence tient au disque. Le web n'en a pas, alors que tous les ports
d'I/O parlent en **chemins** : `CachedImage.path`, `ZipEntry.sourcePath`,
`PrintSlot.imagePath`, `PdfWriter.write(pdfPath:)`, `DesignSource.path`…
Plutôt que de réécrire les ports, le socle fournit un **système de fichiers
virtuel en mémoire** (`VirtualFiles`). Les chemins restent des chemins, et
seuls les adaptateurs changent.

Ce qui ne change pas : le domaine, le pipeline (`ForgeOrchestrator`) et
`ForgeCubit`. Les écrans desktop ne changent que pour ce que listent AC-7 et
AC-8.

`proxyforge.py` ne connaît pas le web. Les écarts sont consignés ici :
- pas d'upscale ;
- pas de Gatherer ;
- téléchargement au lieu d'un dossier de sortie.

## Objectif

Une app qui démarre dans Chrome, Edge, Firefox et Safari récents sur
ordinateur, avec l'interface desktop existante. Elle doit :
- charger une decklist, par collage, sélection ou glisser-déposer ;
- la résoudre sur Scryfall et afficher l'Aperçu ;
- produire le PDF et le ZIP, sans upscale, et les remettre en
  **téléchargement** ;
- conserver les réglages et Mes designs d'une visite à l'autre ;
- n'appeler **aucun autre service** que Scryfall et sa propre origine.

Le build est publiable sur GitHub Pages par un workflow manuel. Aucune
régression desktop ni mobile.

## Variantes de domaine (arbitrées)

| Variante | Valeurs | Arbitrage |
|----------|---------|-----------|
| Racine de l'app | `desktop`, `mobile`, `web` | `web` **prime** sur la plateforme. Sur le web, `defaultTargetPlatform` vaut l'OS du visiteur : sans cette priorité, un navigateur Android monterait la racine mobile et planterait |
| Zone d'un chemin virtuel | `/support/` (persistée), `/cache/` (visite), `/out/` (visite, vidée à chaque run) | Seule `/support/` est recopiée dans IndexedDB. Un chemin hors de ces trois racines est refusé (`ArgumentError`). Chemins manipulés avec `p.posix` (dans le navigateur, `package:path` est en style URL) |
| Compilation | dart2js, dart2wasm | **dart2js seul** : pris par tous les navigateurs récents, et le gain wasm mesuré est faible (≈ 14 %). Wasm hors scope |
| Source des images localisées | Scryfall, Gatherer | Web : **Scryfall seul** (`scans: null`). Desktop et mobile inchangés |
| Navigateur de téléphone | — | Hors scope : la racine web monte l'interface desktop telle quelle. Repris par FT-086 |

## Critères d'acceptation

- [x] **AC-1 — Plateforme web.**
  - **Génération.** `web/` est généré par
    `flutter create --platforms=web --project-name proxyforge .`.
    - `web/index.html` porte `<title>proxyforge</title>` et la description
      « Proxies Magic imprimables depuis une decklist ».
    - `web/manifest.json` porte `name` et `short_name` = `proxyforge`.
    - Les icônes générées sont remplacées par l'icône de l'app.
    - Aucun fichier existant n'est modifié par la génération, sinon il est
      reverté. Seul `.metadata` gagne la plateforme web.
  - **Build.** `flutter build web --release --no-web-resources-cdn` réussit :
    CanvasKit est servi par le site, pas par `gstatic.com`.

- [x] **AC-2 — Choix de la racine.**
  - `enum AppRoot { desktop, mobile, web }` et
    `AppRoot appRootFor({required bool isWeb, required TargetPlatform platform})`
    vivent dans `lib/app/platform.dart`, pur.
  - Règle :
    - `isWeb` vrai → `web`, quelle que soit la plateforme ;
    - sinon `mobile` si `isMobilePlatform(platform)` ;
    - sinon `desktop`.
  - `main()` l'appelle avec `kIsWeb`. Sur `web`, elle appelle
    `buildWebForgeCubit(browser: createBrowserBindings())`, puis monte
    `ProxyforgeApp(cubit: …, home: …)` avec l'interface desktop (AC-7) :
    `DroppedFileScope(resolve: webDropResolver(files), child:
    ForgePage(thumbnailImage: webThumbnail(files)))`.
    - Depuis FT-086, `home: webHome(files)` monte cette page à 720 px de
      large et plus, les écrans mobiles en dessous.
  - Les branches desktop et mobile de `main()` sont inchangées.

- [x] **AC-3 — Fichiers virtuels.**
  - **API.** `VirtualFiles` (`lib/features/forge/data/web/virtual_files.dart`,
    sans `dart:io` ni `dart:js_interop`) range des octets par chemin POSIX
    absolu normalisé (`p.posix.normalize`) :
    - `read(path) → Uint8List` rend **l'instance stockée**, pour que
      `MemoryImage` la compare par identité ; elle lève
      `VirtualFileNotFound(path)` si le chemin est absent ;
    - `write(path, bytes)`, `exists(path)`, `length(path)`, `delete(path)` ;
    - `list(prefix)` : chemins sous un dossier, triés ;
    - `deleteUnder(prefix)`.
  - **Persistance.**
    - Les écritures et suppressions sous `/support/` sont transmises à un
      `PersistentBlobs` injecté : `Future<Map<String, Uint8List>> loadAll()`,
      `Future<void> put(key, bytes)`, `Future<void> remove(key)`.
    - `VirtualFiles.open(blobs)` recharge `/support/` au démarrage.
  - **Erreurs.**
    - Un chemin hors de `/support/`, `/cache/` et `/out/` lève `ArgumentError`.
    - Un échec de `PersistentBlobs.put` ne perd pas le fichier en mémoire, et
      `write` le remonte (`Future` en erreur).
    - **Persistance au mieux (QA, 2026-12-08).** La racine web enveloppe
      IndexedDB dans `BestEffortBlobs` (`data/web/best_effort_blobs.dart`) :
      - un chargement refusé (données de site bloquées, navigation privée
        stricte) rend un `/support/` vide et passe en mode dégradé, sans
        plus tenter d'écrire : l'app démarre aux défauts web ;
      - un `put` ou un `remove` en échec est journalisé, pas remonté : aucun
        appelant (images choisies, Mes designs, réglages) n'échoue, et le
        fichier reste pour la visite.

- [x] **AC-4 — Cœur PDF partagé, sans `dart:io`.**
  - **Code partagé.**
    - `PdfFile` écrit dans un `void Function(List<int>) add`, et non plus dans
      un `IOSink`.
    - Le corps de `NativePdfWriter.write` (images, pages, police, catalogue,
      trailer) passe dans une fonction partagée sans `dart:io` :
      `writePdfDocument({plan, add, flatten, concurrency, quality, onProgress})`.
      Les images sont traitées par paquets de `concurrency`, et les numéros
      d'objet sont attribués dans l'ordre des clés, comme aujourd'hui.
    - `NativePdfWriter` garde son contrat : 4 en vol, isolate, `.part` puis
      renommage.
  - **Parité.** Pour un même plan et les mêmes images, `NativePdfWriter`
    (`concurrency: 4`) et `WebPdfWriter` (`concurrency: 1`) produisent des PDF
    **identiques à l'octet près**.
    - Les images de test sont générées dans le test : `test/fixtures/` n'en
      contient pas.
    - Le test tourne en VM : il prouve que le code est partagé, pas la sortie
      de dart2js, que couvre AC-10.
  - **Téléchargement d'image.**
    - Le code est extrait de `DiskImageCache` dans `ScryfallImageDownloader` :
      throttle `ScryfallThrottle`, 3 tentatives, reprise sur 5xx, délai
      dépassé et erreur réseau, rejet 4xx.
    - Les deux caches s'en servent.
    - Les erreurs de transport sont reconnues sans le type `SocketException`
      (`http.ClientException` et toute autre exception du client).
  - **ZIP non partagé** : `ArchiveZipWriter` reste tel quel. Sa sortie native
    est donc inchangée. Il diffuse depuis le disque et écrit date et droits
    des fichiers, que `VirtualFiles` n'a pas. Le ZIP web est décrit en AC-5.

- [x] **AC-5 — Adaptateurs web.** Ils vivent dans
  `lib/features/forge/data/web/`, reposent sur `VirtualFiles` et n'utilisent
  pas `dart:io`.
  - **`WebImageCache`** (`ImageCache` + `CacheInspector`) :
    - télécharge par `ScryfallImageDownloader` vers
      `/cache/scryfall/<cacheFileName>` ;
    - sert le fichier s'il existe et n'est pas vide ;
    - `stats()` compte les `.png` de ce dossier, avec
      `path = '/cache/scryfall'` ; `clear()` les supprime.
  - **`WebPdfWriter`** :
    - appelle `writePdfDocument` avec `concurrency: 1` ;
    - sa fonction `flatten` lit dans `VirtualFiles`, puis appelle
      `flattenBytes` sur le fil principal, après
      `await Future<void>.delayed(Duration.zero)` ;
    - `onProgress` est appelé après chaque image ;
    - le résultat va dans `pdfPath`, et `PdfResult.bytes` vaut la longueur
      écrite.
  - **`WebZipWriter`** :
    - construit l'archive en mémoire avec `ZipEncoder` d'`archive`, sans
      compression (`store`) comme le natif ;
    - date de chaque entrée fixée à l'heure du run ;
    - le ZIP web contient les images brutes, sans upscale.
    - Preuve : mêmes noms d'entrée, dans le même ordre et avec les mêmes
      octets que le ZIP natif pour les mêmes entrées. Ce n'est pas une
      identité à l'octet de l'archive.
  - **`WebTextWriter`** écrit dans `VirtualFiles`.
  - **`WebSettingsStore`** :
    - utilise `SettingsCodec` (EN-004) sur `/support/settings.json` ;
    - un fichier absent ou illisible donne `null` ;
    - un dos perso dont l'image a disparu est retiré, comme le fait
      `JsonSettingsStore` (`backImagePath: null` quand `backPreset` est nul et
      le fichier absent).
  - **`WebDesignStore`** reprend le contrat de `FileDesignStore` sous
    `/support/designs/`.
    - **Code partagé** : la lecture et l'écriture d'`index.json` et le
      recadrage (octets → PNG recadré) sont extraits de `FileDesignStore` dans
      du code commun, sans duplication.
    - **Décodage** : `measure` et `add` décodent depuis les octets
      (`img.decodeImage`), pas avec `decodeImageFile`.
    - **Fil principal** : sur le web, le recadrage d'une grande photo y
      tourne, ce qui fige l'interface pendant la durée relevée en AC-10. C'est
      accepté pour le socle.
    - **Image disparue** : un design dont l'image n'existe plus est écarté au
      chargement.
  - **`WebBackImageStore`** copie le dos intégré depuis `rootBundle` vers
    `/cache/backs/<preset.fileName>` au premier usage, avec la même règle de
    taille que `AssetBackImageStore`.
  - **`WebDecklistPicker`** : `file_picker`, octets lus par
    `PlatformFile.readAsBytes()` (`withData` est déprécié en 12.3) → texte
    UTF-8, BOM retiré. Une annulation donne `null`.
  - **`WebPathPicker`** :
    - `pickDirectory()` → `null` ;
    - `pickImage()` → `file_picker` (octets lus), écriture dans
      `/support/picked/<horodatage>/<nom>`, puis renvoie ce chemin.
  - **`BrowserFileRevealer`** (`FileRevealer`) repose sur un `BrowserFiles`
    injecté :
    - `reveal(path)` d'un fichier → **téléchargement** sous son nom ;
    - `open(path)` d'un PDF → **nouvel onglet** (visionneuse du navigateur) ;
      si `openInTab` renvoie `false` (fenêtre bloquée), repli sur le
      téléchargement ;
    - un dossier ou un chemin absent → rien.
    - L'URL `blob:` est révoquée 60 s après sa création.

- [x] **AC-6 — Racine web.**
  - **Point d'entrée.** `buildWebForgeCubit({required BrowserBindings browser})`
    vit dans `lib/app/web_composition_root.dart`. Elle rend le cubit et les
    `VirtualFiles` qu'utilise `ForgePage(thumbnailImage:)`.
  - **Liaisons navigateur.** `BrowserBindings` regroupe les implémentations
    navigateur, écrites en `dart:js_interop` (SDK, **aucune dépendance
    ajoutée**) derrière un import conditionnel :
    - `PersistentBlobs` sur **IndexedDB**, base `proxyforge`, magasin
      `support` ;
    - `BrowserFiles` : `download(name, bytes, mime)` par Blob et ancre, et
      `openInTab(bytes, mime) → bool`.
  - **Câblage.**
    - Repris du desktop : Scryfall, résolveur, jetons, localiseur avec
      `scans: null`.
    - Adaptateurs web d'AC-5.
    - `EngineLocator` → `NoEngineLocator`.
    - `UpscaleRunner` et `WorkspaceFactory` → `Unsupported*` (EN-001).
    - `UpscaleCache` → `UnsupportedUpscaleCache` : `lookup` renvoie `null`,
      `store` lève `UnsupportedError`.
    - `illustrationBlender` / `blender` à `null` (pas de mélange, comme sur
      mobile) ; `pruneExcept` n'est pas appelé ; `sharer: null`.
    - Pipeline enveloppé par `ClearingPipeline` : vide `/out/` au début de
      chaque `run`.
  - **Réglages.**
    - `initialSettings` = `webInitialSettings()` (`lib/app/web_defaults.dart`,
      pur) : défauts desktop, avec `outputDir: '/out'` et
      `skipUpscale: true`.
    - Le store est enveloppé par `EnforcedSettingsStore`, comme sur mobile :
      `outputDir: '/out'` et `skipUpscale: true` sont imposés après lecture.
    - Avant `cubit.start()`, la racine lit elle-même les réglages, puis purge
      `/support/picked/` de tout fichier autre que
      `settings.print.backImagePath`.
  - **User-Agent.** `HttpScryfallGateway` et `ScryfallImageDownloader`
    acceptent `sendUserAgent: false` sur le web : le navigateur refuse cet
    en-tête et envoie le sien. `Accept` est gardé.

- [x] **AC-7 — Images locales, polices et glisser-déposer.**
  - **Images locales.** `ForgePage(thumbnailImage:)` existe déjà : vignettes de
    tuile, Mes designs, dialogues de recadrage. Sur le web, la racine passe
    `webThumbnail(files)` : `file:` → `MemoryImage(files.read(path))`, et
    toute autre URL → `NetworkImage`.
    - L'image de dos perso du panneau Réglages (`settings_panel.dart`,
      `Image.file`) passe par ce même `thumbnailImage`, avec
      `Uri.file(path)`.
    - `card_tile.dart` et `settings_panel.dart` n'importent plus `dart:io`.
      `cardThumbnail` reste le défaut desktop et mobile.
  - **Polices.**
    - Une police mono libre (OFL, par exemple JetBrains Mono, licence dans
      `assets/fonts/`) est embarquée. Sur le web, `forgeMonoFamily` la désigne.
      Hors web : Menlo, puis Consolas.
    - Si l'essai d'AC-10 montre des glyphes demandés à `fonts.gstatic.com`
      (flèches, ✕, ⧉…), une police de symboles OFL est embarquée en repli.
  - **Glisser-déposer.**
    - `DesignDropTarget` teste l'extension sur `file.name`. Sur le web, le
      `path` est une URL `blob:`.
    - Quand le chemin n'est pas un fichier local (web), il lit
      `readAsBytes()`, écrit dans `/support/picked/`, puis enchaîne comme
      aujourd'hui.
    - Le dépôt de decklist (`drop_zone.dart`, `readAsString`) marche tel quel.

- [x] **AC-8 — Textes.**
  - `revealLabel(platform, isWeb:)` donne **`Télécharger`** sur le web.
  - Les trois boutons « Révéler » de `success_banner.dart` (deux fichiers,
    PDF scindé) donnent aussi **`Télécharger`** sur le web.
  - Ce sont les seuls textes changés.
  - **Comportement (QA, 2026-12-08).** À plusieurs PDF (C4), le primaire
    « Télécharger » du web (`ForgeKeys.revealAll`) télécharge **toutes** les
    sorties : le ZIP s'il existe, puis chaque PDF à pages
    (`ForgeCubit.downloadOutputs`, `SuccessBanner.onDownloadAll`). Le desktop
    révèle toujours le dossier (`reveal`).
  - Le desktop est inchangé : « Révéler dans l’Explorateur » sous Windows,
    « Révéler dans le Finder » ailleurs, « Révéler » dans le bandeau.

- [x] **AC-9 — Publication GitHub Pages.**
  - **Workflow** `.github/workflows/web-pages.yml` :
    - déclencheur `workflow_dispatch` **seul**, lancé depuis `main`
      (l'environnement `github-pages` n'accepte que la branche par défaut) ;
    - Flutter `3.50.0` stable, comme `windows-release.yml` ;
    - build :
      `flutter build web --release --no-web-resources-cdn --base-href /proxyForge/`
      (casse du dépôt `MateoTh/proxyForge`) ;
    - publication : `actions/upload-pages-artifact` (`path: build/web`) puis
      `actions/deploy-pages` (`id: deployment`) ;
    - permissions `contents: read`, `pages: write` et `id-token: write` ;
    - `concurrency: pages` ;
    - environnement `github-pages`, avec
      `url: ${{ steps.deployment.outputs.page_url }}`.
  - **README** : il donne l'adresse et le prérequis, à régler par
    l'utilisateur (Settings → Pages → Source : GitHub Actions). Le dépôt est
    public.
  - **Accord** : la fusion dans `main`, le push et le premier lancement
    attendent tous l'accord explicite de l'utilisateur.

- [x] **AC-10 — Essai de bout en bout local.** Le build release (AC-1) est
  servi en local et ouvert dans Chrome, dans le panneau navigateur.
  1. Coller `refs/proxyforge/deck-test.txt`, lancer, ouvrir l'Aperçu, changer
     une impression, produire le PDF et le ZIP.
  2. Le PDF téléchargé s'ouvre avec le nombre de pages du plan, et le ZIP
     contient les images.
  3. Relever le temps de génération du PDF et la pire saccade de l'interface.
  4. Ajouter un design depuis un fichier et relever la durée du recadrage.
  5. Changer le papier, recharger la page : le papier et le design sont
     toujours là.
  6. Les requêtes réseau ne vont qu'à l'origine locale, à `api.scryfall.com`
     et à `cards.scryfall.io` (aucun `gstatic.com`).
  7. La console ne montre aucune erreur non gérée.

- [x] **AC-11 — Zéro régression.**
  - Vérifications vertes :
    - `flutter analyze` propre ;
    - `flutter test` vert ;
    - `dart format --set-exit-if-changed .` propre ;
    - `domain_purity_test` inchangé ;
    - `flutter build macos` réussit.
  - Le desktop et le mobile ne changent que pour les extractions d'AC-4 et
    d'AC-5 (sorties natives identiques), le seam d'AC-7 et la famille mono
    choisie selon `kIsWeb`.

## Scénarios BDD de cadrage

```gherkin
Feature: proxyforge runs in a browser without installation

  Scenario: AC-2 - The web root wins over the visitor's platform
    Given the app is compiled for the web
    When it starts on a browser whose platform is android
    Then the web root is chosen and the desktop page is shown

  Scenario: AC-2 - Native platforms keep their root
    Given the app is not compiled for the web
    When it starts on macos, then on iOS
    Then the desktop root, then the mobile root is chosen

  Scenario: AC-3 - Support files survive a new visit
    Given a support file was written in a previous visit
    When the virtual files are opened again from the persistent store
    Then the file is readable, and cache and output files are gone

  Scenario: AC-3 - A path outside the three zones is refused
    When a file is written at "/tmp/x"
    Then the write is refused

  Scenario: AC-3 - A failed persistent write keeps the file for the visit
    Given the persistent store rejects writes
    When a support file is written
    Then the write reports the failure and the file is still readable

  Scenario: AC-4 - Native and web writers produce the same PDF
    Given a print plan over three generated images, one with transparent corners
    When the native writer and the web writer write it
    Then both PDF files are byte-identical

  Scenario: AC-4 - A transient Scryfall failure is retried
    Given the image server answers 503 then 200
    When an image is fetched
    Then it is stored after the second attempt

  Scenario: AC-5 - The web cache serves a downloaded image
    Given an image was fetched once
    When it is fetched again
    Then it comes from the cache without a request

  Scenario: AC-5 - The web ZIP holds the same entries as the native one
    Given three entries
    When the web writer and the native writer write them
    Then both archives list the same names in the same order with the same bytes

  Scenario: AC-5 - A custom back whose image is gone is dropped
    Given saved settings with a custom back that no longer exists
    When the settings are loaded
    Then the back image path is empty

  Scenario: AC-5 - A design is kept across visits
    Given I added a design from a picked image
    When the store is reloaded over the same persistent blobs
    Then the design and its cropped image are listed

  Scenario: AC-5 - Revealing a file downloads it
    When the revealer reveals "/out/deck.pdf"
    Then the browser downloads "deck.pdf" with its bytes

  Scenario: AC-5 - A blocked tab falls back to a download
    Given the browser blocks new tabs
    When the revealer opens "/out/deck.pdf"
    Then the browser downloads "deck.pdf"

  Scenario: AC-6 - Saved settings cannot turn upscale on or move the output
    Given saved settings with upscale on and an output folder "/Users/x"
    When the web root starts
    Then upscale is skipped and the output folder is "/out"

  Scenario: AC-6 - Old picked images are purged at start
    Given two picked images, one of them is the custom back
    When the web root starts
    Then only the custom back remains

  Scenario: AC-6 - Each run starts with an empty output folder
    Given an output file from a previous run
    When a new run starts
    Then the previous output file is gone

  Scenario: AC-6 - The browser never sends a User-Agent header
    Given the gateway is built with sendUserAgent false
    When it looks up a collection of cards
    Then the request has an Accept header and no User-Agent header

  Scenario: AC-7 - A local design thumbnail is read from virtual files
    Given a design image at "/support/designs/a.png"
    When its tile is shown on the web
    Then the image comes from memory

  Scenario: AC-7 - Dropping a design image without a file path
    Given a dropped file "art.jpg" whose path is a blob URL
    When it is dropped on the design target
    Then its bytes are written under "/support/picked/" and the design flow continues

  Scenario: AC-8 - Reveal buttons read "Télécharger" on the web
    When the success banner is shown on the web
    Then every reveal button reads "Télécharger"
```

## Contrat UI / copy (resynchronisé en QA)

Pas de nouvel écran : l'interface desktop est reprise telle quelle (AC-7).
Seule copy changée, sur le web :

| Écran | Libellé desktop | Libellé web | Comportement web |
|-------|-----------------|-------------|------------------|
| Bandeau de fin, primaire | « Révéler dans le Finder » / « … l’Explorateur » | « Télécharger » | Un fichier : le télécharge. Plusieurs PDF (C4) : télécharge toutes les sorties |
| Bandeau de fin, lignes ZIP et PDF | « Révéler » | « Télécharger » | Télécharge ce fichier |
| « Ouvrir le PDF » | inchangé | inchangé | Onglet, repli sur le téléchargement |

Source : AC-8 et le journal de pivot (extrapolation, pas de maquette).

## Spécification technique

### Fichiers impactés

| AC | Zone | Fichier | Action |
|----|------|---------|--------|
| AC-1 | Plateforme | `web/**`, `.metadata` | Générés ; titre, description, manifeste, icônes |
| AC-2 | App | `lib/app/platform.dart`, `lib/main.dart` | `AppRoot`, `appRootFor`, branche web |
| AC-3 | Data web | `data/web/virtual_files.dart`, `data/web/best_effort_blobs.dart` | Nouveaux : `VirtualFiles`, `PersistentBlobs`, `VirtualFileNotFound` ; persistance au mieux (QA) |
| AC-4 | Data | `data/pdf/pdf_file.dart`, `data/pdf/native_pdf_writer.dart`, `data/pdf/pdf_document.dart` | `add` au lieu d'`IOSink` ; extraction de `writePdfDocument` |
| AC-4 | Data | `data/disk_image_cache.dart`, `data/scryfall_image_downloader.dart` | Extraction du téléchargement |
| AC-5 | Data | `data/file_design_store.dart`, `data/design_codec.dart` | Extraction de l'index et du recadrage |
| AC-5 | Data web | `data/web/web_image_cache.dart`, `web_pdf_writer.dart`, `web_zip_writer.dart`, `web_text_writer.dart`, `web_settings_store.dart`, `web_design_store.dart`, `web_back_image_store.dart`, `web_pickers.dart`, `browser_file_revealer.dart` | Nouveaux |
| AC-6 | Data web | `data/web/browser_bindings.dart`, `browser_bindings_web.dart`, `browser_bindings_stub.dart` | Nouveaux : import conditionnel, IndexedDB, Blob |
| AC-6 | Data | `data/unsupported_upscale.dart`, `data/web/clearing_pipeline.dart` | `UnsupportedUpscaleCache` ; nouveau décorateur |
| AC-6 | Data | `data/http_scryfall_gateway.dart` | `sendUserAgent` |
| AC-6 | App | `lib/app/web_composition_root.dart`, `lib/app/web_defaults.dart` | Nouveaux |
| AC-7 | App | `lib/app/web_thumbnail.dart`, `lib/app/web_drop_resolver.dart` | Nouveaux : vignettes `file:` en mémoire, dépôt par octets |
| AC-7 | Présentation | `widgets/card_tile.dart`, `widgets/local_file_image.dart` (`_io`, `_web`), `widgets/settings_panel.dart`, `widgets/design_tiles.dart` | Seam `thumbnailImage` étendu ; `FileImage` hors des widgets ; dépôt par octets |
| AC-7 | Thème, assets | `theme/forge_theme.dart`, `assets/fonts/`, `pubspec.yaml` (section `fonts`) | Mono embarquée pour le web ; police de symboles si besoin |
| AC-8 | Présentation | `formats.dart`, `widgets/success_banner.dart`, `forge_keys.dart`, `forge_page.dart`, `cubit/forge_cubit.dart` | Libellés web ; « Télécharger » tout (QA) |
| AC-9 | CI | `.github/workflows/web-pages.yml`, `README.md` | Nouveaux / section web |

### API figée (P3)

Elle est figée par les tests rouges du 2026-12-08. P5 l'implémente telle
quelle ; tout écart passe par le journal de pivot.

```dart
// lib/app/platform.dart
enum AppRoot { desktop, mobile, web }
AppRoot appRootFor({required bool isWeb, required TargetPlatform platform});

// lib/features/forge/data/web/virtual_files.dart
abstract interface class PersistentBlobs {
  Future<Map<String, Uint8List>> loadAll();
  Future<void> put(String key, Uint8List bytes); // clé = chemin complet
  Future<void> remove(String key);
}
class VirtualFileNotFound implements Exception { final String path; }
class VirtualFiles {
  static Future<VirtualFiles> open(PersistentBlobs blobs);
  Uint8List read(String path);          // instance stockée
  Future<void> write(String path, List<int> bytes);
  bool exists(String path);
  int length(String path);
  Future<void> delete(String path);
  List<String> list(String dir);        // triés, sous dir/ seulement
  Future<void> deleteUnder(String dir);
}

// lib/features/forge/data/web/browser_bindings.dart (import conditionnel)
abstract interface class BrowserFiles {
  void download(String name, Uint8List bytes, String mime);
  bool openInTab(Uint8List bytes, String mime); // false : bloqué
}
class BrowserBindings {
  const BrowserBindings({required PersistentBlobs blobs, required BrowserFiles files});
}
BrowserBindings createBrowserBindings(); // IndexedDB + Blob ; stub VM : UnsupportedError

// lib/features/forge/data/scryfall_image_downloader.dart
ScryfallImageDownloader({required http.Client client, Clock clock, Delay delay,
    bool sendUserAgent = true});
Future<List<int>> download(Uri url);
// HttpScryfallGateway(..., bool sendUserAgent = true)

// lib/features/forge/data/web/
WebImageCache({required VirtualFiles files, required ScryfallImageDownloader downloader}); // ImageCache + CacheInspector
WebPdfWriter({required VirtualFiles files, int quality = 92});                            // PdfWriter
WebZipWriter({required VirtualFiles files, DateTime Function() clock = DateTime.now});    // ZipWriter
WebTextWriter({required VirtualFiles files});                                             // TextWriter
WebSettingsStore(VirtualFiles files);                                                     // SettingsStore
WebDesignStore(VirtualFiles files, {String Function()? newId, DateTime Function()? clock}); // DesignStore
WebBackImageStore({required VirtualFiles files, required AssetBundle bundle});            // BackImageStore
class PickedBytes { const PickedBytes({required String name, required Uint8List bytes}); }
typedef PickBytes = Future<PickedBytes?> Function(List<String> extensions); // défaut : file_picker, PlatformFile.readAsBytes
WebDecklistPicker({PickBytes pick});                     // DecklistPicker, extensions ['txt']
WebPathPicker(VirtualFiles files, {PickBytes pick, DateTime Function() clock}); // ['png', 'jpg', 'jpeg']
BrowserFileRevealer({required VirtualFiles files, required BrowserFiles browser}); // FileRevealer
ClearingPipeline({required ForgePipeline inner, required VirtualFiles files});     // ForgePipeline

// lib/app/web_defaults.dart
ForgeSettings webInitialSettings();
ForgeSettings enforceWebSettings(ForgeSettings s);

// lib/app/web_composition_root.dart
class WebRoot { final ForgeCubit cubit; final VirtualFiles files; }
Future<WebRoot> buildWebForgeCubit({required BrowserBindings browser,
    http.Client? client, AssetBundle? bundle});

// lib/app/web_thumbnail.dart, lib/app/web_drop_resolver.dart
ThumbnailImage webThumbnail(VirtualFiles files);
DroppedFileResolver webDropResolver(VirtualFiles files, {DateTime Function() clock});

// presentation
typedef DroppedFileResolver = Future<String?> Function(DropItem file); // design_tiles.dart
class DroppedFileScope extends InheritedWidget { DroppedFileResolver resolve; }
String revealLabel(TargetPlatform platform, {bool isWeb = false});      // formats.dart
SuccessBanner(..., bool isWeb = kIsWeb);
String forgeMonoFamilyFor({required bool isWeb});                       // forge_theme.dart
```

Noms dans `/support/picked/` : `<millisecondes depuis l'époque>/<nom>` (le nom
d'origine reste le dernier segment : l'import de design le propose comme nom).
Types MIME : `.pdf` → `application/pdf`, `.zip` → `application/zip`,
`.txt` → `text/plain`, autre → `application/octet-stream`.

### Points d'attention

- **Tests et `dart:js_interop`.** Les tests VM ne peuvent pas importer
  `dart:js_interop`.
  - Seul `browser_bindings_web.dart` touche au navigateur, choisi par
    `if (dart.library.js_interop)`. Le stub VM lève `UnsupportedError`.
  - Les tests navigateur, dans `test/web/`, portent `@TestOn('browser')` :
    `flutter test` en VM les ignore.
- **Racine web en VM.** Elle est testée avec des `BrowserBindings` factices.
- **`main.dart`.** Il importe les racines natives (path_provider,
  flutter_reactive_ble). Elles compilent sur le web (spike) et ne sont jamais
  appelées par la branche web.
- **Bloqueur de fenêtres.**
  - « Ouvrir le PDF » part d'un clic.
  - Les planches couleur et de calibrage ouvrent leur PDF après un travail
    asynchrone, hors du délai d'activation du clic (environ 1 s sous Safari).
    Le repli sur le téléchargement couvre ce cas.
- **Mémoire.** Pas de plafond pendant la visite : environ 150 Mo de PNG pour
  un deck de 100 cartes, plus le ZIP en mémoire. C'est acceptable sur
  ordinateur.
  - « Vider le cache » libère `/cache/scryfall/`.
  - `/out/` est vidé à chaque run.

## Tests / preuves

| AC | Preuve | Commande / artefact |
|----|--------|---------------------|
| AC-1 | Lecture de `web/index.html` et `web/manifest.json` (titre, description, noms) ; icônes web = logo ; build release | `test/app/platform_files_test.dart`, `test/app/app_icon_test.dart` (+ cas web) ; `flutter build web --release --no-web-resources-cdn` collé |
| AC-2 | `appRootFor` sur 6 plateformes × `isWeb` | `test/app/platform_test.dart` |
| AC-3 | Scénarios AC-3 ; normalisation, `list`, `deleteUnder`, instance rendue par `read` ; persistance au mieux (chargement refusé, écriture en échec, racine qui démarre, image choisie gardée) | `test/features/forge/data/web/virtual_files_test.dart`, `best_effort_blobs_test.dart`, `test/app/web_composition_root_test.dart` (+2) |
| AC-4 | Parité PDF ; reprises et rejets du téléchargement (`MockClient`), toute exception de transport = erreur réseau ; suites existantes de `NativePdfWriter`, `DiskImageCache` et `FileDesignStore` vertes, sans les affaiblir | `test/features/forge/data/pdf/pdf_parity_test.dart`, `test/features/forge/data/scryfall_image_downloader_test.dart` |
| AC-5 | Sur `VirtualFiles` + `MemoryBlobs` (`test/support/web_fakes.dart`) : cache, stats et vidage ; progression PDF ; entrées ZIP ; réglages illisibles et dos disparu ; designs (ajout, recadrage, renommage, suppression, image disparue) ; dos copié une fois ; pickers avec `file_picker` simulé ; révélateur avec `BrowserFiles` factice | `test/features/forge/data/web/{web_image_cache,web_writers,web_stores,web_io}_test.dart`, `pdf_parity_test.dart` (progression) |
| AC-6 | `webInitialSettings()` ; racine avec liaisons factices (réglages imposés, purge, premier lancement) ; `/out/` vidé par `ClearingPipeline` (`web_io_test.dart`) ; pas de `User-Agent` ; aller-retour IndexedDB réel | `test/app/web_defaults_test.dart`, `test/app/web_composition_root_test.dart`, `http_scryfall_gateway_test.dart` (+1) ; `flutter test --platform chrome test/web/` collé |
| AC-7 | Vignette `file:` et dos perso via `thumbnailImage` ; dépôt sans chemin (scope, extension lue sur le nom, défaut desktop) ; résolveur web ; famille mono selon le web | `test/features/forge/presentation/web_seams_test.dart` |
| AC-8 | `revealLabel` desktop et web ; bandeau de fin sur les cinq cas, autant de « Télécharger » que de « Révéler » sur desktop ; primaire C4 : tout télécharger sur le web, révéler sur desktop, branché sur `downloadOutputs` (ZIP puis PDF à pages) | `test/features/forge/presentation/web_seams_test.dart` (+3), `forge_cubit_download_test.dart` (+2) |
| AC-9 | Relecture du workflow : déclencheur, `base-href`, CDN coupé, permissions, environnement. Run vert et adresse servie, **après accord** | § Verdicts QA |
| AC-10 | Captures, durées, liste des domaines contactés | § Verdicts QA |
| AC-11 | Sorties collées | `flutter analyze`, `flutter test`, `dart format --set-exit-if-changed .`, `flutter build macos` |

## Journal de pivot

| Date | Décision | Impacts |
|------|----------|---------|
| 2026-12-08 | Site statique, pas de serveur applicatif | Pas d'upscale sur le web ; chaque visiteur interroge Scryfall avec sa propre IP |
| 2026-12-08 | Système de fichiers virtuel plutôt que des ports en octets | Ports, domaine, pipeline et Cubit inchangés ; adaptateurs web dédiés ; cœurs PDF, téléchargement et Mes designs extraits pour être partagés |
| 2026-12-08 | ZIP non partagé entre natif et web | Le natif garde son écriture en flux, avec dates et droits des fichiers ; le web construit en mémoire. Parité vérifiée sur les entrées, pas à l'octet |
| 2026-12-08 | Gatherer désactivé sur le web (pas de CORS, pas de relais) | Images hors anglais servies par Scryfall sur le web, souvent floues ; écart à FT-082 limité à cette plateforme |
| 2026-12-08 | Calcul sur le fil principal, une image à la fois | Interface saccadée pendant la génération (≈ 0,25 s par carte) et pendant le recadrage d'un design ; web workers renvoyés à un chantier mesuré |
| 2026-12-08 | Aucun appel hors Scryfall et sa propre origine | CanvasKit servi par le site (`--no-web-resources-cdn`) ; mono embarquée sur le web, et police de symboles si besoin : retour sur la décision du 2026-09-07, pour le web seulement |
| 2026-12-08 | `dart:js_interop` du SDK, pas de package `web` ni `shared_preferences` | Aucune dépendance ajoutée ; un peu de code de liaison IndexedDB et Blob à écrire |
| 2026-12-08 | dart2js seul | Wasm hors scope (gain ≈ 14 % mesuré, compatibilité des plugins non vérifiée) |
| 2026-12-08 | « Révéler » devient « Télécharger » sur le web ; « Ouvrir » ouvre un onglet | Seuls textes changés du socle (extrapolation, pas de maquette) ; le reste de l'interface desktop est repris tel quel |
| 2026-12-08 | Bizarreries connues de l'interface sur le web, acceptées pour le socle | Indicateur « Moteur d'upscale indisponible », réglages d'upscale inopérants, ligne « Dossier de sortie » (`/out`, bouton sans effet), chemin du cache, licence d'upscayl-bin listée alors que le web ne l'embarque pas ; à traiter dans un FT web avec maquette |
| 2026-12-08 | P5 : images choisies rangées sous `/support/picked/<ms>/<nom>` (et non `<ms>-<nom>`) | L'essai réel proposait « 1796744705446-mon-design » comme nom de design ; le nom d'origine reste le dernier segment. API figée et deux tests mis à jour |
| 2026-12-08 | P5 : deux tests rouges comparaient des records contenant des listes (identité, pas contenu) ; un test de dépôt utilisait `DropItemFile(name:)`, que `XFile` ignore en VM | Comparaisons sur le contenu ; doublure `_BrowserDrop` qui rend le nom et les octets comme un navigateur. Assertions inchangées sur le fond |
| 2026-12-08 | P5 : `file_picker` 12.3 déprécie `withData` | Octets lus par `PlatformFile.readAsBytes()` |
| 2026-12-08 | QA : persistance IndexedDB **au mieux** (`BestEffortBlobs`) plutôt qu'un échec remonté à chaque appelant | Sans IndexedDB (poste verrouillé, données de site bloquées), l'app démarre et fonctionne le temps de la visite, sans rien conserver ni prévenir (pas de maquette pour un avertissement). Écritures en échec journalisées |
| 2026-12-08 | QA : le primaire « Télécharger » à plusieurs PDF télécharge toutes les sorties | Il ne prenait que le ZIP ou le premier PDF (`revealPath`) ; desktop inchangé |
| 2026-12-08 | QA : `onblocked` d'IndexedDB n'est plus un échec, et chaque rappel vérifie `isCompleted` | Plus de double complétion quand `success` suit `blocked` |
| 2026-12-08 | Coexiste avec FT-083 dans `specs/active/` | FT-083 attend ses essais Windows (AC-3, lancement) ; même cas que FT-084 |

## Validation finale

- [x] `flutter analyze`
- [x] `flutter test` (VM) et `flutter test --platform chrome test/web/`
- [x] `dart format --set-exit-if-changed .`
- [x] `flutter build web --release --no-web-resources-cdn` et `flutter build macos`
- [x] Essai de bout en bout dans Chrome (AC-10)
- [x] `agents/architecture/overview.md` : section Web ; README : section web
- [x] Publication GitHub Pages (AC-9), après accord

### Preuves P5 (2026-12-08, arbre de travail, en attente de QA)

- `dart format --set-exit-if-changed .` : 418 fichiers, 0 changé.
- `flutter analyze` : 109 infos, toutes `deprecated_member_use`
  (`package:flutter/material.dart`, SDK), aucune erreur ni avertissement.
- `flutter test` : **+1368**, aucun échec (AC-7 Kill passé ce coup-ci).
- `flutter test --platform chrome test/web/` : +1 (IndexedDB réelle).
- `flutter build web --release --no-web-resources-cdn` et
  `flutter build macos` (65,5 Mo) : OK.
- **Essai de bout en bout (AC-10)**, Chrome du panneau navigateur, build
  release servi en local :
  1. `deck-test.txt` collé, Aperçu : 100 cartes, 32 jetons résolus, images
     affichées ; Clackbridge Troll passé en ELD 353 ★ (« 1 carte modifiée »).
  2. Sortie « Les deux », papier A4, Forger : 118 images téléchargées,
     ZIP de 135 fichiers (139,5 Mo, en-tête `PK`, 135 entrées lues dans le
     répertoire central), `decklist-recto-verso.pdf` (4 pages = 2 feuilles
     recto-verso, 12,2 Mo, ouvert en onglet) et `decklist-recto.pdf`
     (11 pages, 28,6 Mo).
  3. Durée du clic « Forger » au Terminé : ≈ 55 s (résolution,
     téléchargement de 118 images, ZIP et PDF) ; 119 tâches longues, pire
     saccade de l'interface 757 ms.
  4. Design déposé (PNG 630 × 880) : boîte de recadrage depuis les fichiers
     virtuels, enregistré et appliqué ; recadrage 278 ms sur le fil
     principal.
  5. Rechargement : papier A4, sortie « Les deux » et le design (Mes designs
     : 1) toujours là.
  6. Domaines contactés : l'origine locale, `api.scryfall.com`,
     `cards.scryfall.io` ; aucune requête `gstatic` ni `gatherer`.
  7. Console : aucune erreur nouvelle (la seule, d'un chargement antérieur
     au correctif, venait du spike).
- Libellés « Télécharger » visibles au Terminé.
- AC-9 (publication) : workflow écrit et relu, **non exécuté** (fusion,
  push et lancement attendent l'accord).

### Verdicts QA

| Date | Verdict | Notes |
|------|---------|-------|
| 2026-12-08 | **GO** (11/11 AC) — AC-9 prouvé sur `bd48651` | Accord de l'utilisateur (« Oui, publier ») : `en/socle-web` avancé sur `main` (9c680d6 → bd48651) et poussé ; Pages réglé par l'utilisateur sur « GitHub Actions » ; run `workflow_dispatch` 48130821998 sur `main` vert (build 1 min 31 s, deploy 17 s). Site https://mateoth.github.io/proxyForge/ : `index.html`, `main.dart.js`, `canvaskit.wasm`, JetBrains Mono et manifeste en 200, `<base href="/proxyForge/">`, titre et description conformes. Essai sur le site publié (panneau étroit, écrans mobiles) : 2 cartes forgées, `decklist.pdf` 2 pages A3 recto-verso, vignettes rendues, « Télécharger le PDF » ; hôtes contactés : `mateoth.github.io`, `api.scryfall.com`, `cards.scryfall.io` ; aucune requête en erreur |
| 2026-12-08 | **GO** (10/11 AC) — HEAD `19b7fcb` ; format 0 changé (427 fichiers) ; `flutter analyze` 111 infos, toutes `deprecated_member_use` du SDK ; `flutter test` +1401 (un premier passage : `process_upscale_runner_test` « AC-7 - Kill » en échec, test instable connu, fichier et SUT intouchés par la branche, vert seul et au passage suivant) ; Chrome +1 ; `flutter build web` et `flutter build macos` OK | Constats 1 à 3 et mineurs corrigés (`19b7fcb`, +11 tests) ; essai : Terminé desktop à deux PDF, « Télécharger » → `decklist-recto-verso.pdf` puis `decklist-recto.pdf`. **AC-9 non prouvé** : run du workflow et adresse servie attendent l'accord de publication (fusion dans `main`, push, Pages en « GitHub Actions »). Couverture partielle acceptée : branche web de `main()` et Blob réel prouvés par l'essai seul (AC-2, AC-5) ; branchement de `ClearingPipeline` vérifié à la lecture. Plusieurs onglets et Firefox / Safari : hors scope consigné |
| 2026-12-08 | **NEEDS_WORK** — HEAD `b42c9fd` ; `dart format` 0 changé, `flutter analyze` 111 infos SDK, `flutter test` +1390, Chrome +1 | Revue adverse indépendante. Bloquants : (1) IndexedDB refusée (données de site bloquées, poste verrouillé) → `VirtualFiles.open` lève, page blanche ; (2) échec de `put` → `storePicked` lève, choix d'image sans effet ni erreur gérée (contredit AC-3 « chaque appelant le traite ») ; (3) Terminé desktop à deux PDF sans ZIP (défaut web) : « Télécharger » ne télécharge que le premier. Mineurs : `onblocked` puis `onsuccess` complète deux fois ; table des fichiers (`data/web/clearing_pipeline.dart`, fichiers absents) et AC-2 non resynchronisés après FT-086 ; pas de section Contrat UI pour la copy « Télécharger ». Notés : plusieurs onglets écrasent `/support/` (dernier écrit gagne) ; Firefox et Safari non essayés |

## Hors scope

- **Écrans web adaptés**, dans un FT avec maquette (design-freeze) :
  - masquer l'upscale et le « Dossier de sortie » ;
  - remplacer l'indicateur moteur ;
  - texte du Terminé, mention « téléchargé ».
- Calcul en arrière-plan (web workers), wasm, multi-thread (COOP/COEP).
- Relais Gatherer, images Scryfall conservées d'une visite à l'autre, mode
  hors ligne / PWA, domaine personnalisé.
- Navigateurs de téléphone : repris par FT-086 (écrans mobiles sous 720 px).
- Plusieurs onglets ouverts en même temps : chacun charge `/support/` une
  fois et réécrit ses fichiers en entier (`settings.json`,
  `designs/index.json`) ; le dernier qui écrit gagne, un design ajouté dans
  un autre onglet peut disparaître de l'index (constat QA, accepté).
- Firefox et Safari : visés par l'Objectif, non essayés (QA : Chrome seul).
- Glisser-déposer de plusieurs fichiers.
- Upscale dans le navigateur (WebGPU, ONNX) : à étudier à part si demandé.
- Impression thermique BLE (mobile seul).
