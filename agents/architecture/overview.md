---
type: architecture
area: architecture
tags: [clean-architecture, feature-first, bloc, desktop]
---

# Architecture — proxyforge

## Vue d'ensemble

Application desktop Flutter (macOS + Windows), mono-fenêtre. Un pipeline
déterministe en cinq étapes, porté depuis `refs/proxyforge/proxyforge.py` :

1. parse la decklist
2. résout les cartes uniques via Scryfall (`/cards/collection`, lots de 75)
3. télécharge les PNG avec cache disque permanent
4. upscale chaque image **unique** une seule fois via `upscayl-bin`
5. duplique selon les quantités et met le PDF en page (le script zippait ;
   la sortie ZIP est retirée depuis FT-095)

L'UI est un formulaire qui lance le pipeline et affiche sa progression.

## Couches

```
lib/
├── app/                 # bootstrap MaterialApp + theme ; TROIS racines de
│                        # composition : composition_root.dart (desktop),
│                        # mobile_composition_root.dart (iOS / Android, EN-001)
│                        # et web_composition_root.dart (navigateur, EN-005),
│                        # choisies dans main.dart par appRootFor() (le web prime)
├── core/                # vide — ne pas remplir « pour plus tard »
└── features/
    └── forge/
        ├── domain/      # pur : modèles, parser, nommage, ForgeEvent (contrat
        │                #       pipeline → UI), ports abstraits ; game/ : la
        │                #       notion de jeu (EN-006)
        ├── data/        # I/O : révélation (Process), pickers (file_picker),
        │                #       magic/ : tout Scryfall et Gatherer (EN-006),
        │                #       pokemon/ : export PTCGL et TCGdex (FT-112),
        │                #       IoFileProbe (détection Upscayl),
        │                #       HttpScryfallGateway + DiskImageCache (ScryfallThrottle
        │                #       partagé : UA, 120 ms, reprise) ;
        │                #       NativePdfWriter, ProcessUpscaleRunner
        │                #       (Process.start + kill), TempWorkspace (raw/, upscaled/)
        └── presentation/# ForgePage (Repos, En cours, Terminé, Erreur, Aperçu) + widgets
                         # + ForgeCubit (run, réglages, Aperçu) + theme (ForgeColors)
                         #   ForgeCubit : un mixin par domaine sous cubit/parts/
                         #   (EN-008) ; la couture entre blocs est dans _ForgeCubitBase
                         #   ForgeState : un fichier par modèle sous cubit/state/,
                         #   réexportés par forge_state.dart (EN-009)
                         # + mobile/ : pages iPhone / Android (maquette refs/maquette/, page 6),
                         #   même Cubit, même thème
    └── update/          # FT-115 : recherche de mise à jour (desktop Windows) —
                         # AppVersion, UpdateChecker, GithubReleaseSource,
                         # update.json (version ignorée), ProcessUrlOpener,
                         # UpdateCubit (lancement + 24 h), UpdateBanner ;
                         # branchée par updateHome() dans main.dart
```

## Jeux (EN-006)

Le pipeline ne connaît que l'interface `Game` (`domain/game/game.dart`). Elle
regroupe :
- l'identifiant `GameId` (`magic`, `pokemon`) ;
- le nom et l'hôte de la source, cités dans l'erreur réseau ;
- le `CardFormat` (largeur, hauteur, coin ; Magic 63 × 88, 2,7 mm ;
  Pokémon 63 × 88, 2,5 mm) ;
- le parser (`DeckParser`), le résolveur (`CardResolver`) et les impressions
  (`PrintingsGateway`) ;
- les jetons (`TokenSupport`, nul si le jeu n'en a pas) ;
- les langues (`CardLocalizer`, nul pour l'anglais seul) et les images d'une
  autre source (`ScanSource`) ;
- l'espace de noms du cache (nul pour Magic, qui garde ses clés) ;
- un `EdgeColorSampler`, qui lit la couleur du fond perdu sur l'image
  téléchargée quand la source ne la donne pas (FT-112, Pokémon).

La zone d'illustration et la couleur du fond perdu arrivent avec chaque
carte résolue, sauf si le jeu a un `EdgeColorSampler`. `DeckParser` sait
aussi écrire une impression dans le format du jeu (` (SET) 123` pour Magic,
` SET 123` pour Pokémon) : le choix d'un artwork et la decklist imprimée en
dépendent (FT-112).

Magic est construit par `magicGame()` (`data/magic/magic_game.dart`). Tout
ce qui est propre à Scryfall et Gatherer vit sous `data/magic/` : mapper,
faces, résolveurs, gateways, `LanguageLocalizer`, `ScryfallPrinting`,
`ScryfallIllustration`. Les trois racines de composition obtiennent le jeu
par un `GameCatalog`. Les widgets lisent le format par `CardFormatScope`,
posé au-dessus du navigateur.

Gardes (`test/architecture/pipeline_imports_test.dart`) :
- l'orchestrateur, le cubit et l'état n'importent rien de `scryfall_*`,
  `gatherer_*` ou `http_*` ;
- le domaine n'importe pas la couche data ;
- aucun port ne rend de `Map` JSON brut.

Un jeu factice au format 59 × 86 traverse tout le pipeline en test.
`token_print` reste Magic.

Magic a en plus un catalogue d'arts de la communauté, `Game.mpc` (FT-138, MPC
Autofill) : `HttpMpcCatalog` cherche, `MpcImageStore` garde les images coupées,
`bindMpc` lie les lignes `[mpc: …]` après la langue et les designs. Il est nul
sur le site, dans la version de store et pour les autres jeux : la section
n'existe pas, la carte montre et imprime son impression, la ligne garde ses arts
(`PreviewCard.keptMpc`) et un avertissement les compte.

Pokémon (FT-112) est construit par `pokemonGame()`
(`data/pokemon/pokemon_game.dart`) :
- `PokemonDecklistParser` lit l'export Pokémon TCG Live ;
- `TcgdexSource` assure résolution, impressions et langues sur un
  `TcgdexGateway` (`HttpTcgdexGateway`, `api.tcgdex.net`) ;
- une carte sans image prend la même carte ailleurs ;
- Pokémon TCG Pocket est exclu ;
- six langues ;
- cache `tcgdex` ;
- fond perdu par `ImageEdgeSampler`.

Lorcana (FT-116) est construit par `lorcanaGame()`
(`data/lorcana/lorcana_game.dart`) :
- `LorcanaDecklistParser` lit l'export texte de dreamborn.ink ; une
  impression choisie s'écrit ` #9-53` ;
- `LorcanaSource` assure résolution, impressions et langues sur un
  `LorcanaGateway`, qui rend **toutes les cartes d'une langue** : aucune
  requête par carte ;
- deux passerelles, choisies par la racine : `LorcanaJsonGateway` sur desktop
  et mobile (index gardé sur disque hors du cache d'images, revalidé par
  `metadata.json` ; images Ravensburger), `DreambornGateway` sur le web ;
- quatre langues (en, fr, de, it) ; cache `lorcana` ; fond perdu noir.

Le jeu courant (FT-114) est tenu par le Cubit :
- `ForgeCubit.selectGame` change de jeu à chaud, à partir du `GameCatalog`
  des racines ;
- le catalogue construit chaque jeu une seule fois ;
- le choix est enregistré dans `ForgeSettings.game` ;
- le run reçoit le jeu courant par `ForgeRequest.game`.

## Impression de jetons, thermique BLE (EN-002, mobile)

Feature `lib/features/token_print/`, sans écran pour l'instant (FT à venir,
maquette d'abord). Chaîne : `TokenSearch` (domaine, `/cards/search
unique=art` via `HttpScryfallGateway.searchTokens`, un candidat par face à
`art_crop`, nom exact d'abord) → `HttpArtFetcher` → `ImageTicketComposer`
(data, `image` : ticket au format carte **384 × 536 points** = 48 × 67 mm
(EN-003) — nom, illustration recadrée au centre qui prend la hauteur
restante (120 points au moins), contraste étiré (`autoLevels`) puis tramage
Atkinson, ligne de type, texte de règles (`ticketRules`, `{T}` → `(T)`), F/E ;
polices bitmap ASCII via `ticketText` ; `stackTickets` enchaîne une série,
3 mm et un pointillé entre deux) → `CatPrinterProtocol`
(domaine pur : trames `51 78 … crc8 FF`, famille GB / MX) →
`ThermalPrintJob` (paquets de MTU − 3, pause `AE` respectée, progression) →
port `PrinterLink`, adaptateur `ReactiveBlePrinterLink`
(`flutter_reactive_ble`, BSD-3 — **pas** `flutter_blue_plus`, dont la 2.x
envoie une télémétrie à la compilation). Codé **sans l'appareil** :
énergie, cadence, ordre des bits et famille sont provisoires
(`refs/impression-thermique/PROTOCOLE.md` § À vérifier).

## Web (EN-005, FT-086, FT-087, FT-089)

**Site statique, sans serveur.** `flutter build web --release
--no-web-resources-cdn` : l'interface desktop (`ForgePage`) tourne dans le
navigateur, **sans upscale**. Chaque visiteur interroge Scryfall avec sa
propre IP ; Gatherer est coupé (pas de CORS, `scans: null`).

**Fichiers virtuels.** Les ports parlent en chemins ; sur le web, ils
pointent dans `VirtualFiles` (`data/web/`), un système de fichiers en
mémoire à trois zones :
- `/support/` (réglages, Mes designs, images choisies) recopié dans IndexedDB
  (`PersistentBlobs`, base `proxyforge`, magasin `support`) ;
- `/cache/` (images Scryfall, dos intégrés) et `/out/` (sorties, vidées à
  chaque run par `ClearingPipeline`) : le temps de la visite.

Adaptateurs `Web*` sur ces fichiers ; cœurs partagés sans `dart:io` avec le
natif : `writePdfDocument` (`data/pdf/pdf_document.dart`, PDF identique à
l'octet), `ScryfallImageDownloader`, `DesignStoreCore` (`data/design_codec.dart`),
`readSettingsJson`.

**Navigateur.** `browser_bindings.dart` (import conditionnel,
`dart:js_interop`, aucune dépendance) : IndexedDB et Blob. « Révéler »
télécharge (« Télécharger »), « Ouvrir » ouvre le PDF dans un onglet (repli
sur le téléchargement). Vignettes `file:` → `webThumbnail` (`MemoryImage` sur
l'instance stockée) ; dépôt d'image → `DroppedFileScope` + `webDropResolver`
(octets rangés dans `/support/picked/<ms>/<nom>`). Polices embarquées
partout depuis FT-091 (Archivo, Martian Mono, Big Shoulders Display). Calcul d'image sur le fil
principal, une image à la fois (≈ 0,25 s par carte, interface saccadée).

**Fenêtre étroite (FT-086).** L'accueil web est `webHome(files)`
(`lib/app/web_home.dart`) : un `WebLayoutSwitch` monte les écrans mobiles
(`MobileForgePage`, sans Accueil ni impression thermique) sous 720 px de
large, la page desktop au-delà, réévalué au redimensionnement — même
`ForgeCubit`, donc rien n'est perdu. Le Terminé mobile y télécharge
(`isWeb`, `ForgeCubit.downloadPdfs` → `FileRevealer.reveal`) ; vignettes des
pages par `WebPageRenderer` (`dart:ui`, décodage par le navigateur, même
géométrie que `renderPageBytes`).

**Accueil web (FT-089).** `ForgePage(isWeb: true)` remplace `BrandBar` par
`WebAppBar` (`presentation/web/`, « Réglages » ; plus de « Comment ça marche » depuis FT-094) dans
toutes les phases, et délègue la phase idle à `WebHomeView` : accroche, carte
decklist (dépôt `.txt`, « Essayer avec un exemple »), vitrine (`WebShowcase`,
URL fixes `cards.scryfall.io`), étapes, mention ; avec une decklist, « Vos
cartes » (`WebYourCards` : 500 ms après la frappe, puis une image
`api.scryfall.com` toutes les 120 ms, pas de `/cards/named`). Copie et
fonctions pures dans `web_formats.dart`. Sous 720 px, `MobileHomeScreen(isWeb)`
porte le décor, l'exemple, la feuille `WebHowSheet` et les vignettes ; le
natif ne change pas. Après un changement de phase, la page web reprend le
focus s'il est tombé sur la portée de la route (raccourci Échap).
**Chargement** : `#pf-boot` en HTML / CSS pur dans `web/index.html`, retiré
par `web/flutter_bootstrap.js` à l'événement `flutter-first-frame` ; message
d'échec si `load` est rejeté ou si un `<script>` ne se charge pas.

**Publication.** `.github/workflows/web-pages.yml`, déclenchement manuel
depuis `main`, GitHub Pages (`/proxyForge/`).

## Mobile (EN-001, branche `ft/mobile`)

**Accueil (FT-070).** Le mobile monte `MobileShellPage` (`lib/app/`) : un
Accueil à deux entrées, « Proxies d'un deck » (la `MobileForgePage`
existante, dont le Repos gagne un chevron retour) et « Jetons thermiques »
(feature `token_print`, `TokenPrintCubit`). L'Accueil n'a pas de réglages
(FT-073) : chaque section a les siens. L'imprimante associée et la noirceur sont
les **seuls réglages persistés** de l'app : `token_print.json` dans le
dossier de support (`JsonTokenPrintPrefsStore`).

**Jetons thermiques (FT-071).** `TokenPrintPage` : recherche Scryfall à la
validation, grille d'illustrations, aperçu du ticket réel (feuille en
`Stack`, comme `PrintingsSheet`), série en mémoire (`SeriesItem` garde le
bitmap composé, clé `set-numéro-nom`), bande empilée. La composition du
ticket et l'encodage PNG passent par `Isolate.run`.

**Imprimante et impression (FT-072).** Le `TokenPrintCubit` **garde la
liaison BLE** (reconnexion à l'entrée de l'écran, bandeau « connectée »,
impressions successives) : `ThermalPrintJob` ne ferme plus la connexion
(écart à EN-002), signale pause / reprise et s'annule sans erreur tardive.
La progression « jeton k / n » et la reprise après échec viennent de
`SeriesLayout.ticketAt(octets envoyés)`. Annuler envoie
`CatPrinterProtocol.abortTail`. Accès Bluetooth : port `BluetoothAccess`,
adaptateur `PermissionHandlerBluetoothAccess` (`permission_handler`, MIT,
Android 12+ ; iOS laisse CoreBluetooth demander, état via
`flutter_reactive_ble`). Connexion par `connectToAdvertisingDevice` (iOS ne
connaît un identifiant qu'après un scan). Adaptateurs natifs non testés
sans l'appareil.

Même base de code pour iOS et Android. **Pas d'upscale** (le moteur ne tourne
pas sur un téléphone) : la racine mobile force `skipUpscale`
(`UpscaleSkipReason.skippedByUser`, FT-043), déclare le moteur indisponible
(`NoEngineLocator`) et câble des ports d'upscale qui lèvent s'ils sont
atteints (`UnsupportedUpscaleRunner`, `UnsupportedWorkspaceFactory`).
**PDF seul** (pas de ZIP Proxxied), papier **A4** par défaut, sortie dans les
Documents de l'app (`UIFileSharingEnabled` : visibles dans Fichiers). Le PDF
et la **decklist réécrite** (impressions choisies à l'Aperçu) se partagent
via la feuille système : port `Sharer`, adaptateur `SharePlusSharer`
(`share_plus`, seule dépendance ajoutée — pas de `printing`). Le
`ForgeCubit` est partagé ; `sharePdf()` / `shareDecklist()` sont des no-op
sans port (desktop).

**Pas de travail en arrière-plan** (corrigé le 2026-09-11) : EN-001 / FT-046
avaient gardé la copy « la forge continue en arrière-plan » en la lisant
« dans l'app ». C'est faux : iOS suspend l'app une trentaine de secondes
après son passage en arrière-plan, et Android la suspend aussi sans service
au premier plan — le pipeline s'arrête dans les deux cas. L'écran En cours
dit donc « Gardez l'application ouverte jusqu'à la fin de la forge ».
Une notification de progression exigerait un foreground service (Android) et
une Live Activity (iOS, sans résoudre la suspension) : **non retenu**.

Clean Architecture **légère** : pas de use cases génériques, pas de repos
abstraits « au cas où ». Les ports du domaine sont ceux dont l'orchestrateur a
besoin, pas plus.

## Décisions produit (pivots consignés)

- **2026-09-08 — étape Aperçu.** Le brief voulait un pipeline « sans décision
  intermédiaire ». Décision : l'utilisateur peut **choisir l'artwork** de
  chaque carte dans une étape **Aperçu, avant Forger** ; le pipeline reste
  d'un seul tenant. Le choix **réécrit la ligne de decklist** (`(CMR) 136` →
  `(CMM) 641`) : rien ne change en aval, et le choix est visible et
  persistant dans le texte. La **langue** d'impression n'est pas choisissable
  (le format de decklist et `/cards/collection` ne la portent pas) — chantier
  ultérieur. Livré : FT-008 (domaine) + FT-009 (écran).
- **2026-09-08 — mise en page interne (PDF).** Le brief supposait Proxxied
  pour la mise en page (pas d'API, versos appariés à la main). Décision :
  proxyforge produit **son propre PDF imprimable**, le ZIP Proxxied reste un
  export parmi deux (`OutputKind`, défaut « les deux »). Arbitrages figés :
  carte 63 × 88 mm ; papier A4 / A3 / Letter / Tabloid, **grille calculée**
  (orientation qui place le plus de cartes ; A3 = deux A4 côte à côte, 2 × (3 × 3) = 18, trait central pour l'imprimeur — FT-016) ; fond
  perdu réglable 0–3 mm rendu par la couleur de bordure Scryfall sous
  l'image ; recto-verso désactivé / bord long / bord court, pages
  entrelacées, verso miroir **autour de la charnière physique** (l'axe dépend
  de l'orientation de la feuille — FT-055), images de dos tournées de 180° quand elle est horizontale (FT-056) ; dos = image de l'utilisateur sinon vide ;
  traits de coupe au recto / aucun (jamais au verso d'une feuille de cartes —
  FT-081), plus les repères d'angle de la feuille au recto et une planche de
  calibrage à la demande (FT-057), seule à porter des traits au verso. Dépendance **`image` seule**
  (écrivain PDF maison, pas de package `pdf`). Référence mesurée :
  `refs/print-layout/`. Livré : FT-010 (moteur pur), FT-011 (écrivain PDF
  maison, `image` seule, JPEG q92 en isolates, `ForgeOutcome{zip, pdf}`) ;
  FT-012 (UI : Réglages Sortie + Impression, étape « Fichiers de sortie »,
  Terminé à deux fichiers, « Ouvrir le PDF », image de dos ; maquette
  `refs/impression/`) ; FT-013 (traits de coupe aux coins de chaque carte,
  demande utilisateur du 2026-09-08) ; FT-052 (le trait de coin passe hors du
  format fini — un seul filet visible, retour utilisateur du 2026-09-12).
  Chantier PDF **complet**.

- **2026-12-09 — identité Forge (FT-091).** Le design system FT-038
  (Inter, accent violet `#7C5CF0`, neutres gris-bleu, rayons libres) cède la
  place à la direction Forge (charte : `refs/maquette/`, page 1 ; logo :
  `refs/theme-forge/logo/`) :
  - polices **embarquées sur toutes les plateformes** : Archivo 400 / 700
    (interface), Martian Mono en `wdth` 75 (decklist, détails), Big Shoulders
    Display 800 (`ForgeText.display`), avec leurs OFL dans
    `proxyforgeLicenses` ;
  - `ForgeColors` encre / papier / orange `#FF8C1A` dans les deux thèmes
    (+ `onAccent`, `onError`, `paper`, `ink`, `pln`) ; `ThemeData` explicite,
    **sans graine** ;
  - trois rayons, `ForgeRadius` 0 / 4 / 999, une seule ombre
    (`ForgeShadow`, pour ce qui flotte) ; plus d'anneaux, des filets `bd` ;
  - **orange réservé** au bouton principal, à l'étape en cours, à la carte
    ouverte et à la progression ; sélections, liens, focus et contrôles à
    l'encre (`fg1`). Les fichiers autorisés à référencer `pr` / `prt` /
    `prbg` (liste A), à poser une couleur littérale (liste B) ou un cercle
    (liste C) sont figés par `forge_tokens_guard_test` ;
  - logo 3 × 3 calé au pixel (`ProxyforgeMark`, centre orange), logotype
    Archivo 700, écran de chargement web et manifeste assortis.
  Recomposition des écrans : FT-092 ; icônes d'application : FT-093.
- **2026-12-09 — une seule sortie : le PDF (FT-095).** La maquette unique
  `refs/maquette/` (page 0, « Décisions ») abandonne le ZIP d'images pour
  Proxxied. Le choix « Sortie » et le suffixe du verso quittent les Réglages ;
  la cinquième étape s'appelle « Mise en page du PDF ». Les réglages
  enregistrés par une version précédente se relisent, leurs clés `output` et
  `backSuffix` sont ignorées.

## Faits figés

- **Domaine sans I/O** : `domain/` n'importe ni Flutter, ni `dart:io`, ni
  `http`. Testable par `dart test` avec des fixtures JSON.
- **Clé d'unicité** d'une carte : `set-numero` (ou `name-<slug>` en fallback),
  cf. `Entry.key` dans le script. Résolution, cache, upscale et mise en page raisonnent
  tous sur cette clé — le cache est indexé par **clé + face**
  (`<clé>[-back].png`), jamais par nom : deux impressions homonymes ne se
  télescopent pas (correction du script).
- **Cache permanent** sous `getApplicationCacheDirectory()/scryfall`
  (`path_provider`), écriture `.part` puis renommage, fichier vide = miss.
- **Une seule sortie : le PDF** (FT-095). Un emplacement par exemplaire
  physique, quantités **fusionnées par clé** ; la decklist imprimée
  `<base>.decklist.txt` est écrite juste avant. Plus d'archive ni de suffixe
  de verso.
- **Le champ `layout` décide** du nombre de faces, pas la présence de
  `card_faces` (cf. `extract_faces`).
- **L'upscale échoue en douceur** : images brutes + avertissement, jamais un
  échec du pipeline. Un seul appel `upscayl-bin -i raw -o upscaled …` pour
  tout le lot, dans un dossier de travail temporaire toujours supprimé. Sa
  **progression** se lit sur stderr (`NN.NN%` par image, `Upscayled
  Successfully!`) → `UpscaleProgress(done, total, fraction)` (FT-014). Les
  sorties sont **déposées dans un cache persistant** par **version de moteur**
  (FT-035), modèle et facteur (FT-018) : un run suivant n'upscale que les
  images manquantes ; changer de binaire périme les images des versions
  précédentes (dossiers purgés au démarrage, `pruneExcept`).
- **Jetons** (FT-020) : `all_parts` Scryfall porte les jetons créés
  (`component: token`) et, en `combo_piece`, les emblèmes et donjons — mêlés à
  la carte elle-même, ses versions Alchemy et les checklists. `TokenDetector`
  garde jetons + `Emblem…` + `Dungeon…` ; `ScryfallTokenResolver` les résout
  par `id` et **dédoublonne par `oracle_id`** (un seul Trésor). La nature
  (`CardKind`) vient de `set_type: token` ou d'un layout de jeton, puis de
  `type_line` ; un donjon est `layout: normal`.
- **La decklist reste la source de vérité des jetons** (FT-021) : une
  section `// Jetons` (ou `// Tokens`) est **autoritaire**, même vide ; sans
  section, Forger ajoute les jetons détectés, un exemplaire chacun, après les
  cartes. `<base>.decklist.txt` réécrit cette section : ré-importé, il fige
  le choix. Les extras (`CardKind.isExtra`) s'impriment après les cartes.
- **Jetons recto-verso** (FT-023) : un exemplaire peut porter **deux jetons
  différents** (`2 Treasure (TAFR) 15 // Soldier (TMKC) 3`) ; `mergedCopies`
  remplace `mergedQuantities` pour le PDF, le ZIP et l'export ; `pairTokens`
  apparie automatiquement (jamais le même jeton des deux côtés, jamais deux
  jetons d'une même carte créatrice, emblèmes / donjons / double face à part),
  les pins de l'utilisateur d'abord. Le dos d'une paire garde le nom du recto
  + suffixe dans le ZIP (appariement Proxxied).
- **Annulation** : `ForgeOrchestrator` est un `StreamController` (pas un
  `async*`) pour pouvoir tuer le processus d'upscale sur `onCancel`.
- **Moteur d'upscale embarqué, seule source** (FT-031/FT-033/FT-034) :
  `upscayl-bin` (AGPL-3.0, ncnn récent, universel — le binaire Real-ESRGAN
  MIT de 2022 corrompait les images sur Apple Silicon, FT-034), helper appelé
  en sous-processus (agrégation, offre de source dans `licenses/NOTICE`) +
  modèles Real-ESRGAN (BSD-3) dans `Contents/Helpers` / `Contents/Resources/engine`
  (macOS) ou `engine\` (Windows), récupérés par `tool/fetch_engine.sh`
  (SHA-256 figées) ; `EngineDetector` le trouve dans le bundle (`EngineReady`)
  ou le déclare indisponible (`EngineUnavailable`), `realesrgan-x4plus` par
  défaut ; progression sans ligne de succès → une image comptée quand le
  pourcentage redescend. **La détection d'Upscayl (installation, PATH,
  override) est supprimée** (FT-032).
- (historique) **Upscayl (l'application) n'est pas embarqué** (AGPL ; téléchargement à la demande
  écarté aussi). `UpscaylResolver` (domaine, pur) : candidats par OS
  (`/Applications`, `~/Applications`, `%PROGRAMFILES%`, `%LOCALAPPDATA%`),
  repli `PATH`, override `.app` ou binaire, modèles `.param` listés
  dynamiquement. Le domaine parle du système via `HostOs` + `FileProbe`.
- **Progression** : l'orchestrateur émet un flux d'événements typés
  (`ForgeEvent`) ; le Cubit les projette en état UI. Le domaine ne dépend
  que de ports (`CardResolver`, `ImageCache`, `WorkspaceFactory`,
  `UpscaleRunner`, `PdfWriter`) — tout le pipeline est testé sans réseau, sans
  disque et sans GPU.

## Dépendances

`presentation → domain ← data`

## State management

`flutter_bloc` : un `ForgeCubit` pour la page. États immuables via Equatable.

## Réseau

Magic : Scryfall (`api.scryfall.com`, `cards.scryfall.io`), et Gatherer pour
les images hors anglais (FT-082, desktop et mobile). TCGdex
(`api.tcgdex.net`, `assets.tcgdex.net`) est accordé pour Pokémon (FT-112),
pas encore appelé. Lorcana (FT-116) : `lorcanajson.org` et
`api.lorcana.ravensburger.com` sur desktop et mobile, `dreamborn.ink` et
`cdn.dreamborn.ink` sur le web, jamais l'inverse. User-Agent
explicite, 120 ms entre requêtes, timeout 30 s, 3 tentatives sur réseau / 5xx,
aucune sur 4xx (`HttpScryfallGateway`). L'appariement requête ↔ réponse se
fait **par identifiant**, jamais par position (`data` omet les `not_found`).
Entitlement macOS `network.client`. Rien d'autre sans spec. Web (EN-005) :
même règle — pas de User-Agent (le navigateur refuse l'en-tête), CanvasKit et
polices servis par le site (`--no-web-resources-cdn`, aucune requête
`gstatic.com`), Gatherer coupé.

**Exception FT-115** (validée par Matéo le 2026-12-10) : l'app desktop
**Windows** envoie un GET anonyme à
`api.github.com/repos/MateoTh/proxyForge/releases/latest` au lancement puis
toutes les 24 h (timeout 10 s, échec silencieux), pour la recherche de
mise à jour et rien d'autre. Ni macOS (sauf l'option d'essai
`PROXYFORGE_FORCE_UPDATE_CHECK`), ni web, ni mobile.

**Exception FT-135** (accordée par Matéo le 2026-12-22) : sur clic
« Mettre à jour », la version **installée** sous Windows télécharge
l'installeur de la version trouvée (`browser_download_url` de la Release,
https sur `github.com`, puis l'hôte de fichiers où GitHub redirige), vérifie
sa taille et son SHA-256 (champ `digest` de la même réponse
`releases/latest`), le lance en silencieux (`/VERYSILENT … /RELAUNCH=1`) et
se ferme ; l'installeur relance l'app. Fichiers dans `<support>/updates/`,
état dans `update.json` (`pending`, `attempts`). La version `.zip` portable
(sans `unins000.exe`) garde le lien de FT-115.

## Specs SoT

Les lignes ci-dessous citent la maquette de chaque chantier à sa date. Depuis
le 2026-12-09, toutes ces pages sont remplacées par `refs/maquette/` (charte
Forge, huit pages) : la table de correspondance est dans
`refs/maquette/README.md`.

| Zone | Spec |
|------|------|
| Recomposition Forge, lot 4 : **écran Terminé desktop** (`DoneView` : statut, « N planches », ligne fichier, « Révéler dans le Finder » en primaire, « Nouvelle decklist » ; « Copier la decklist » toujours là avec la phrase des artworks changés — `ForgeState.changedArtworks`, retenu à « Forger » depuis l'Aperçu — et un toast ; planches recto remplies depuis `PdfOutcome.plan`, clic pour ouvrir le PDF ; avertissements en barre repliée, rangées dépliées et « Modifier la decklist » — `ForgeCubit.editDecklist` ; web large garde `SuccessBanner` / `WarningsPanel`) | FT-097 — captures `refs/maquette/qa/ft097/` |
| Recomposition Forge, lot 3 : **écran En cours desktop** (`RunningView` : compteur géant de l'étape active et sa barre, cinq étapes en lignes, grille des images ajustée par `fitRunGrid` ; `RunProgress` / `RunImage` dans `ForgeState.run` ; événements `DownloadStarted`, `DownloadProgress.path`, `ResolveCompleted.found`, `UpscaleStarted.ready`, `UpscaleImagesReady` — sorties du moteur relevées sur le disque, rien d'estimé ; « Lecture de la decklist » ; web large et mobile gardent `StepList` / `MobileStepList`) | FT-096 |
| Recomposition Forge, lot 2 : **retrait de la sortie ZIP** (`OutputKind`, `backSuffix`, `ZipWriter` / `ZipPlanner` / `zip_naming`, événements `Zip*`, `ArchiveZipWriter`, `WebZipWriter` supprimés ; `ForgeStep.pdf` « Mise en page du PDF » ; Réglages sans « Sortie » ni « Format de la face arrière » ; bannière Terminé C3 / C4 ; `SettingsCodec` ignore `output` et `backSuffix` des anciens fichiers ; `archive` hors dépendances directes). Les lignes FT-006, FT-011, FT-012 et FT-053 ci-dessous décrivent l'état d'avant | FT-095 — maquette `refs/maquette/` page 0 (« Décisions ») ; captures `refs/maquette/qa/ft095/` |
| Recomposition Forge, lot 1 : socle (`ForgeSize` 12 / 14 / 20 / 44 / 96, boutons `.screen` 40 et `.flat` 32, `SheetView` — planche vide des réglages en cours, `SheetDrawing` par découpe —, `InlineNotice`) et Repos desktop (`ReposView` : decklist 452 à gauche, planche à droite ; `decklistDraft` lu à chaque saisie, messages sous le champ, « Changer les artworks » ; phases `idle` et `failed` hors web) ; `SettingsRow`, `EngineIndicator`, `setModel` supprimés ; pas de cellule orange sur la planche (décision du 2026-12-09) | FT-092 — maquette `refs/maquette/` page 2 (R1, R2, X1) et page 1 (F, K, TY) ; captures `refs/maquette/qa/ft092/` |
| Bootstrap, dépendances arbitrées | EN-000 |
| Socle web : racine web, fichiers virtuels, adaptateurs `Web*`, cœurs partagés PDF / téléchargement / Mes designs, IndexedDB et Blob, « Télécharger », GitHub Pages | EN-005 |
| Web étroit : écrans mobiles sous 720 px (`WebLayoutSwitch`, `webHome`), Terminé « Télécharger le PDF » (`downloadPdfs`), vignettes `WebPageRenderer` | FT-086 — maquette `refs/mobile/` |
| Défauts web et desktop : A4 sans recto-verso (`desktopInitialSettings`), interrupteur Recto-verso du web en bord court (`MobileSettingsScreen.duplexOn`) | FT-087 — aucune nouvelle UI |
| Web sans avertissement d'upscale : `ForgePage(isWeb)` masque l'indicateur moteur, `ForgeWarnings.withoutUpscale` au Terminé | FT-088 — retrait seulement |
| Accueil web : `WebAppBar`, `WebHomeView` (A1 / A3 / A4), `WebShowcase`, `WebYourCards`, `MobileHomeScreen(isWeb)` + `WebHowSheet`, écran de chargement `#pf-boot` + `flutter_bootstrap.js` | FT-089 — maquette `refs/web-accueil/` |
| Barre web sans « Comment ça marche » (marque + Réglages) ; la ligne de l'accueil téléphone et sa feuille A2b restent | FT-094 — retrait seulement |
| Identité Forge : polices embarquées, `ForgeColors`, `forgeTheme` explicite, `ForgeRadius` / `ForgeShadow`, orange réservé (listes A / B / C), logo `ProxyforgeMark` | FT-091 — maquette `refs/theme-forge/` |
| Domaine : parsing decklist, `CardKey`, extraction des faces | FT-001 |
| Écran unique (5 états + Réglages), tokens, `ForgeCubit`, contrat `ForgeEvent`, ports | FT-002 — maquette `refs/forge-ui/` |
| Détection Upscayl (`UpscaylResolver` pur + `IoFileProbe`) | FT-005 |
| Résolution Scryfall (`ScryfallResolver` pur + `HttpScryfallGateway`) | FT-003 |
| Cache disque + téléchargement (`DiskImageCache`, clé + face) | FT-004 |
| ZIP + nommage (`ZipPlanner` pur + `ArchiveZipWriter`) | FT-006 |
| Orchestrateur (`ForgeOrchestrator` pur) + upscale (`ProcessUpscaleRunner`, `TempWorkspace`) | FT-007 |
| Catalogue des impressions (`PrintingCatalog` pur, `HttpScryfallGateway.printings`), réécriture de decklist | FT-008 |
| Écran Aperçu (grille, panneau d'impressions, réécriture de la decklist) | FT-009 — maquette `refs/apercu/` ; impressions au clic, anglais d'abord (Forest : 865 variantes, 13 s) |
| Mise en page d'impression (`PrintPlanner` pur, `PrintSettings`, `PrintPlan` en mm, `BorderColor`, `mergedQuantities`) | FT-010 — anatomie Proxxied `refs/print-layout/` |
| Écrivain PDF (`PdfWriter` port, `NativePdfWriter` + `PdfFile` + `flattenToJpeg` sous `data/pdf/`), sorties ZIP/PDF de l'orchestrateur, `PdfStarted/PdfProgress/PdfCompleted`, Terminé multi-sorties | FT-011 |
| UI d'impression (Réglages Sortie + Impression, `ForgeSegmented`, indication calculée, étape « Fichiers de sortie », bannière C1/C2/C3, `FileRevealer.open`, `PathPicker.pickImage`) | FT-012 — maquette `refs/impression/` |
| Traits de coupe aux coins de chaque carte (`PrintPage.cornerMarks`, halo blanc + noir) | FT-013 |
| Sortie **PDF seule par défaut** (`ForgeSettings.output = OutputKind.pdf`) ; copy du groupe Sortie sans service tiers (« ZIP d'images ») | FT-053 |
| Trait de coin **hors du format fini** (`CutSegment.outward`, halo 0,5 pt décalé de 0,25 pt puis cœur 0,25 pt décalé de 0,125 pt : un seul filet visible, emporté par la coupe) ; bannière Terminé « Copier la decklist actualisée » sur sa propre ligne, copy partagée avec le mobile dans `formats.dart` | FT-052 |
| Progression de l'upscale (`UpscaleProcess.progress`, stderr parsé, `UpscaleProgress`, compteur + barre par carte) | FT-014 |
| Planches recto-verso minimales (DFC regroupées, page verso seulement si nécessaire, `duplexPageCount` / `duplexPages`, détail « recto-verso p. 1–N ») | FT-015 |
| **Deux PDF** quand le plan porte les deux sections (`PdfDocumentKind`, `PrintDocument`, `PrintPlan.documents` / `uniqueImageCount`, `<base>-recto-verso.pdf` + `<base>-recto.pdf`, `PdfCompleted.documents`, `ForgeOutcome.pdfs`, bannière C4 avec « Ouvrir » par fichier, Terminé mobile à une carte et une section Aperçu par fichier, `Sharer.shareFiles`) | FT-054 |
| Axe du miroir recto-verso = **charnière physique** (`FlipHinge`, `PrintPlanner.hinge` : paysage → bord long = haut/bas donc miroir des lignes, portrait → l'inverse ; la page des rectos ne bouge jamais) ; sens choisi dans les Réglages (segmenté desktop, rangée « Sens de retournement » mobile) ; note d'impression calculée (`duplexFlipPhrase`) | FT-055 — annule FT-040 |
| Images de dos **tournées de 180°** quand la charnière est horizontale (`FlipHinge.rotatesBacks`, `PrintSlot.upsideDown`, matrice `cm` inversée dans le PDF, `copyRotate` des vignettes) : le pilote pose le verso à l'endroit dans la vue retournée, donc un dos à l'endroit dans le fichier sortait tête-bêche ; placement FT-055 conservé | FT-056 — infirme le pivot « rotation non retenue » de FT-055 |
| **Repères d'angle** aux quatre coins de la feuille, quel que soit le réglage `Traits de coupe` — au recto des feuilles de cartes et sur les deux faces de la planche de calibrage depuis FT-081 (`PrintPlanner.registrationMarks`, injectés par `_page`) : l'imprimeur découpe un angle et mesure le décalage recto-verso ; jeu invariant par les deux charnières. **Planche de calibrage** (`PrintPlanner.calibrationPlan`, `calibrationFileName`, `ForgeCubit.buildCalibrationSheet`, `CalibrationStatus`, port `PdfWriter` sur le Cubit, `joinOutputPath` partagé) : une feuille recto-verso sans carte, aux cotes et traits du projet, ouverte (desktop) ou partagée (mobile) ; bouton « Planche de calibrage » dans le groupe Impression des deux écrans Réglages | FT-057 |
| **Découpe Massicot / Presse** (`CutLayout`, `PrintSettings.cutLayout`, `PageGrid.rowGap`) : Presse = 2 bandes de 4 cartes debout jointives par A4/Letter paysage (A3/Tabloid portrait = deux demi-feuilles empilées, 16), gouttière verticale, calage horizontal à 10 mm du bord de chaque bande, trait milieu A3 en pointillés (`CutSegment.dashed`), pas de traits de coin ; charnière FT-055 recalculée sur cette grille ; rangée « Découpe » dans les deux Réglages (`setCutLayout`) | FT-058 |
| **Traits aux cartes** Aucun / Droits / Arrondis (`CardMarks`, `PrintSettings.cardMarks`, défaut Droits) dans **les deux** découpes (Presse n'impose plus « aucun ») ; Arrondis = quart de cercle de 2,7 mm (`CornerArc`, `PrintPage.cornerArcs`, `PrintPlanner.cardCornerRadius`, rayon mesuré sur Scryfall) + amorces de 1,5 mm dans `cornerMarks`, tracé en Bézier avec le halo FT-052 ; rangée « Traits aux cartes » desktop (grisée sans traits de coupe) et mobile (`setCardMarks`) | FT-059 |
| **Découpe Silhouette** (`CutLayout.silhouette`, `SilhouetteLayout` : cotes de Silhouette Card Maker au commit `0da09b7`) : 4 × 2 paysage par A4 / Letter, cartes à 1,25 mm, fond perdu fixe 0,625 mm, bloc centré ; A3 / Tabloid portrait = deux demi-feuilles empilées (16), séparées par deux amorces de 5 mm ; 3 repères pleins au recto de chaque (demi-)feuille (`PrintPage.registrationFills`, noir plein dans le PDF) et le nom du gabarit `a4-standard-v5` / `letter-standard-v6` (`PageText` « Gabarit Silhouette … · feuille n [haut / bas] ») ; ni traits de marge, ni traits aux cartes, ni repères FT-057 ; planche de calibrage aux contours des cartes ; rangées Fond perdu / Traits grisées (desktop) ou inertes (mobile). **Traits de coupe** réduits à Recto / Aucun, versos de cartes vierges dans toutes les découpes | FT-081 |
| **Couleur d'impression** Neutre / Lumineux / Vif / Personnalisé (`ColorPreset`, `ColorCorrection` pur dans `domain/color_correction.dart` : courbe γ = 100 / (100 + t) sur les tons moyens puis vibrance, noir et blanc fixes ; `PrintSettings.colorPreset` + `customMidtones` / `customVibrance`, défaut Neutre) appliquée à **toutes** les images du PDF et à leur fond perdu (`PrintSlot.color`, clé d'image `(chemin, rgb, correction)`, `flattenBytes(color:)` — JPEG passé tel quel en Neutre, donc PDF identique à l'octet) ; ZIP jamais corrigé. **Onglet Rendu** desktop (`SettingsTab.render`, point sur l'onglet hors défaut), carte d'exemple résolue à la demande (`ForgeCubit.loadRenderSample`, `RenderSampleState`, port `ImageCache` sur le Cubit), vignettes `CorrectedImage` (Avant / Après, Aperçu avec l'interrupteur `PreviewState.printColors`). **Planche couleur** (`PrintPlanner.colorSheetPlan`, `colorSheetFileName`, `buildColorSheet`, `ColorSheetStatus`) : textes positionnés `PrintPage.texts` en WinAnsi. Mobile : pas d'onglet Rendu, Neutre | FT-060 |
| **Planche couleur 3 × 3** : page portrait au format du papier, la carte d'exemple 9 fois en taille réelle — upscale `Sans` · `×2` · `×4` en lignes (`ColorSheetRow`, ligne vide + raison si l'upscale est désactivé / indisponible / impossible), couleur `Neutre` · `Lumineux` · `Vif` (ou `Actuel` en Personnalisé) en colonnes ; upscales d'une seule carte à la demande par `SampleUpscaler` (séquence cache → espace de travail → moteur → cache de `ForgeOrchestrator._upscale`), repris ensuite par la forge ; `ColorSheetRunning.upscaling` pour la légende | FT-061 |
| **Couleur v2** : la courbe des tons moyens s'applique à la **luminance** par un facteur commun aux trois canaux, plafonné à `255 / max` (appliquée canal par canal, elle délavait) ; préréglages Lumineux (15, 15) et Vif (15, 40), vibrance jusqu'à +80 % ; Neutre inchangé | FT-062 |
| Feuille coupée en deux (`PaperSize.half`, `PageGrid.split`, A3 = deux A4, Tabloid = deux Letter, trait central) | FT-016 |
| Conseil de remplissage (`SheetFill`, `PrintPlan.fill`, `ForgeWarnings.sheetFill`, section « Dernière feuille incomplète ») | FT-017 |
| Cache persistant des images upscalées (`UpscaleCache`, `DiskUpscaleCache` par version-moteur/modèle/facteur + `pruneExcept`, `CompositeCacheInspector`) | FT-018, FT-035 |
| Decklist imprimée (`printedDecklist` pur, `TextWriter` / `IoTextWriter`, `<base>.decklist.txt`) | FT-019 |
| Détection et résolution des jetons (`CardKind`, `RelatedPart`, `ScryfallCardMapper`, `TokenDetector`, port `TokenResolver` / `ScryfallTokenResolver`, `IdIdentifier`) | FT-020 — fixtures `parts_*.json`, `collection_tokens.json` |
| Jetons dans le pipeline (section `// Jetons` du parser — `DeckSection`, `hasTokenSection` —, détection automatique à l'étape 2 bis de l'orchestrateur, `ResolveCompleted.tokenCount`, cartes avant extras au `PrintPlanner`, section `// Jetons` de `printedDecklist`) | FT-021 |
| Jetons à l'Aperçu (`writeTokenSection`, `PreviewToken`, `PreviewState.tokens`, détection après les cartes, actions qui réécrivent la section, remplissage ; UI : `TokenSection` / `TokenTile` / `BackPickerPanel`, résumé « · N jetons ») | FT-022 — maquette `refs/jetons/` |
| Jetons recto-verso (`CardRef`, `DeckEntry.back`, ligne paire `A (SET) n // B (SET) n`, `mergedCopies`, `pairTokens` auto + pins, `TokenDetector.creators`, dos d'une paire au PDF / ZIP / export, appariement automatique à Forger) | FT-023 — prompt `refs/proxyforge/PROMPT-CLAUDE-DESIGN-jetons-recto-verso.md` |
| Réglages v2 (`SettingsPanel` 480, onglets `SettingsTab` Deck · Installation, `_Group` en capitales, `printNote` / `backNote`, ligne Dos de carte avec `BackPreset` et image personnalisée, `ForgeSegmented(equal)`) | FT-032 — maquette `refs/reglages-v2/` |
| Dos de carte intégrés (`BackPreset`, `PrintSettings.backPreset`, port `BackImageStore` / `AssetBackImageStore` → `<cache>/backs/`, `chooseBackPreset` ; `assets/backs/*.jpg` 1490 × 2080 ; FT-114 : `classic` = « Officiel », le dos du jeu courant via `assetFor(game)`, `pokemon.jpg` 745 × 1040 de Bulbagarden Archives, coins remplis du bleu du cadre, remplacé par le Cubit au changement de jeu) — UI à venir avec Réglages v2 | FT-030 — prompt `refs/proxyforge/PROMPT-CLAUDE-DESIGN-reglages-v2.md` |
| Moteur d'upscale embarqué (`bundledEngine`, comptage sur pourcentage descendant, phase Xcode « Embed upscale engine », install CMake, `tool/fetch_engine.sh`) | FT-031 |
| Binaire du moteur : `upscayl-bin` (AGPL, ncnn récent) au lieu du Real-ESRGAN MIT 2022 qui corrompait les images | FT-034 |
| Retrait de la détection d'Upscayl (`EngineStatus`/`EngineDetector`/`EngineLocator`, suppression override/PATH/installations, `EngineIndicator`, champ `engine`) | FT-033 |
| Zones de clic élargies sur la tuile de jeton (case 32 × 32 depuis le coin, `−` / `+` jusqu'aux bords, pastille en `IgnorePointer`) | FT-029 |
| Place de la barre d'avertissements réservée à l'Aperçu (`WarningsBar.collapsedHeight`) : le conseil de remplissage ne fait plus sauter les tuiles | FT-028 |
| Échap ferme le panneau superposé (Réglages > choix du dos > impressions, `CallbackShortcuts` sur `ForgePage`) | FT-027 |
| Suffixes d'export tolérés par le parser (`trailingTags` : catégorie Archidekt `[Ramp]`, drapeau Moxfield `*F*`), conservés à la réécriture | FT-026 — fixture `test/fixtures/decklists/archidekt.txt` |
| Tuile paire retournable (`TokenTile` : vignette fixe, retournement au clic, impressions de la face affichée ; planche A2 abandonnée) | FT-025 |
| Paires à l'Aperçu (`PreviewState.tokenDuplex / tokenPins / tokenPairings / backChoices`, `PreviewToken.creators`, relecture d'une section avec paires, `setTokenDuplex`, `setTokenBack`, `setPairQty`, `toggleTile`, lignes « A // B » écrites) | FT-024 — UI dans FT-022 |
| Socle mobile (`ios/`, `android/`, `isMobilePlatform`, `mobileInitialSettings`, `buildMobileForgeCubit`, port `Sharer` / `SharePlusSharer`, `NoEngineLocator`, `UnsupportedUpscaleRunner`, `MobilePathPicker`, `NoopFileRevealer`, `ForgeCubit.sharePdf / shareDecklist`, shell `MobileForgePage`) | EN-001 — maquette `refs/mobile/` (écrans dans FT-044 → FT-048) |
| Mobile — Repos, En cours, Erreur bloquante (`MobileForgePage` aiguillée par `ForgePhase`, `MobileHomeScreen` / `MobileRunningScreen`, composants `mobile/widgets/`, `mobile_formats.dart` : `mobileStepTitle`, `runSummaryDetail`, `bandDetail`, `outputRowValue`, `backRowValue` ; Forger de Repos → `openPreview`, étape upscale masquée) | FT-044 — maquette `refs/mobile/` rangées 1, 4, 6, 10 |
| Mobile — Aperçu (`MobilePreviewScreen` : grille 2 colonnes `MobileCardTile`, feuille `PrintingsSheet` / `MobileVariantTile` superposée quand `preview.open` est non nul, choix immédiat par `selectVariant`, bouton « Conserver / Utiliser <code> » qui ferme ; copy `previewSubtitle`, `forgeCountLabel`, `previewHint`, `sheetMeta`, `sheetButtonLabel` ; loupe non rendue) | FT-045 — maquette `refs/mobile/` rangées 2, 3 |
| Mobile — Terminé (`MobileDoneScreen` : carte de succès `pdfSummary`, section « APERÇU » avec `PageThumbnail` par page rendue par le port `PageRenderer` / `ImagePageRenderer` (`image`, isolate, cœur pur `renderPageBytes`) depuis `PdfOutcome.plan` ← `PdfCompleted.plan` (hors égalité), `MobileWarningsCard` sur `mobileWarnings` (sans upscale), actions `sharePdf` / `shareDecklist` / `newDecklist` ; pas d'« Imprimer ») | FT-046 — maquette `refs/mobile/` rangée 5 |
| Mobile — Réglages (`MobileSettingsScreen` plein écran quand `settingsOpen`, onglets `MobileTabs`, Impression : Papier / Fond perdu via `showMobileOptionSheet`, `MobileSwitchRow` recto-verso (on = bord long), Image du dos `BackTile` (presets, Aucune, Personnalisée ; inerte sans recto-verso), Fichiers informatif `outputDirLabel`, Cache `cacheSummary` + Vider, Upscale indisponible ; sans ZIP / suffixe / impression directe ; repères de coupe et nommage des dos **à arbitrer**) | FT-047 — maquette `refs/mobile/` rangées 7, 8 |
| Mobile — Jetons (`PreviewState.tokensOpen`, `openPreview({tokens})`, `openTokens` / `closeTokens` ; `MobileTokensScreen` : aperçu estompé des cartes, `MobileTokenRow` + `TokenCounter` sur `toggleToken` / `setTokenQty` / `setAllTokens`, pied `forgeTokensLabel` ; ligne Jetons de Repos `tokensRowValueFor` ; paires recto-verso **non exposées**, appariement automatique conservé) | FT-048 — maquette `refs/mobile/` rangée 9 |
| Mobile — retours v1 (Repos : « Visualiser les cartes » → `openPreview`, « Forger » → `forge` ; écran Jetons autonome : `MobileTabs<TokenMode>` → `setTokenDuplex`, vignette → `openCard`, lien `tokenBackLabel` → `openBackPicker`, `BackPickerSheet` → `setTokenBack` ; Terminé : « Copier la decklist actualisée » (`Clipboard.setData(input.text)`) ; tuile de grille sans coche) | FT-049 — composition des composants de `refs/mobile/` |
| Mobile — retours v2 (`MobileNavRow` grisée quand `onTap == null` — tout en `fg4`, état visible dérivé du cliquable ; `mobileInitialSettings` pose `Duplex.off`, le desktop garde bord long) | FT-050 |
| Icônes d'application mobiles (`tool/gen_icon.swift` à trois modes — `squircle` macOS, `square` iOS / lanceur Android, `logo` couches adaptatives ; `tool/gen_mobile_icons.sh` régénère les 37 PNG ; icône adaptative Android + couche monochrome) | FT-051 |
| **Icônes d'application Forge** (`tool/gen_icon.swift` à six modes — `macos` tuile d'encre sur la grille d'Apple, `windows` calé au pixel, `square` sans alpha (iOS, lanceur Android, PWA), `maskable` 52 %, `foreground` et `monochrome` à centre évidé — et `--ico` ; `tool/gen_icons.sh` remplace `gen_mobile_icons.sh` et régénère toutes les cibles, dont la première icône Windows `app_icon.ico` ; écrans de lancement iOS `LaunchBackground` et Android `launch_background` clair / sombre) | FT-093 — logo `refs/theme-forge/logo/` (géométrie normative ; comparer aux SVG, les PNG exportés ont perdu la tuile) |
| **Verso d'une double face dans l'Aperçu** (`ScryfallCardMapper.backThumbnailOf` : `normal` de la 2ᵉ face quand la racine n'a pas d'image ; `ResolvedCard` / `Printing` / `PreviewCard.backThumbnailUrl`, suivi par `withPrinting`) ; badge ⧉ cliquable sur `CardTile` (infobulle « Voir le verso / le recto », fond `pr` retourné) et ajouté sur `MobileCardTile` ; retournement local à la tuile, remis au recto au changement d'impression | FT-064 |
| **Répartition des exemplaires** (`CardSplit.move` / `regroup`, `rewriteCardLines` purs ; `PreviewCard.groupId` = `oracle_id`, `lineKeys`, `onOwnLine`, `mergedWith` ; `PreviewState.applyCount` / `applyTo`, `originals` (composition au chargement → `modifiedCount` par carte), `undo` (`PreviewUndo`) ; `ForgeCubit.setApplyCount`, `selectVariant` à n exemplaires (n = N : chemin FT-009), `regroupOpen`, `undoPreview`, `dismissUndo`) ; grille en rangées (`PreviewGrid.items`) avec `CardGroupFrame` / `MobileCardGroupFrame` (pleine largeur), compteur « Appliquer à [n] sur N », `×n` et séparateur dans la bande, « Tout regrouper », `UndoBanner` 6 s partagé | FT-065 — maquette `refs/exemplaires/` |
| **Mes designs** (suffixe `[perso: <nom>]` : `DeckEntry.design` / `designId`, `printKey`, `rewriteCardLines` + `CardLine.design`, `rewriteDesignName` ; `DesignLibrary`, `CropFrame` 63:88, `bindDesigns` purs ; port `DesignStore` → `FileDesignStore` dans `<support>/designs/` hors cache ; pipeline : faces `file:` non téléchargées, clé `perso-<id>`, pas de mélange, ZIP `(perso <nom>)` ; Cubit `importDesign` / `confirmCrop` / `selectDesign` / `revertToScryfall` / `renameDesign` / `replaceDesignImage` / `deleteDesign`, `PreviewState.designs` / `crop` / `notice` ; bande Importer + designs proposés, `CropDialog` / `MobileCropSheet`, `DesignsDialog`, dépôt `desktop_drop` sur tuile et panneau) | FT-077 — maquette `refs/designs-perso/` |
| **Langue des cartes** (`CardLanguage` ; suffixe `[xx]` : `DeckEntry.lang` / `resolvedLang`, clé `<impression>~<code>`, `CardLine.lang` ; `effectiveLanguage`, `wantedLocalizations`, `bindLanguages` purs, `LanguageLocalizer` sur le port `LocalizedCardGateway` (`/cards/{set}/{num}/{lang}`, 404 = repli `LanguageFallback`) ; `ResolvedCard.lang` / `printedName` / `lowRes` ; pipeline avant `bindDesigns`, ZIP qualifié `(SET n XX)`, export `[xx]` imprimé ; `ForgeSettings.preferredLanguage` (codec EN-004) ; Cubit `setPreferredLanguage` (re-résolution sans réécrire la decklist, `PreviewUndo.languageApplied`), `showFallbacks` ; tuiles FR / EN ambre / basse déf., `FallbacksList`) | FT-079 — maquette `refs/langue/` |
| **Langue par carte** (port `PrintingsGateway` : `printLanguages` — `set:X cn:N lang:any` filtré au numéro exact — et `printingsIn` — `oracleid:X lang:xx` ; `printLanguagesOf` / `PrintLanguage` ; `PrintingCatalog.build(localized:)`, `ArtworkVariant.shown` ; `PreviewState.printLanguages` / `printLanguagesFailed` / `languagePrintings` (mémos de session), `openLanguage`, `inLanguage`, `alternativeFor` ; `PreviewCard.variantKey` (la bande compare l'impression, toutes langues) ; Cubit `setGroupLanguage` (`[xx]` sur le groupe ouvert, `null` = retrait, fusion FT-065), `retryLanguages` ; desktop `LanguageSelector` (menu, compact selon la largeur mesurée), repères `FR` / « pas en FR » et basse déf. dans `PrintingTile`, note « seule langue » ; mobile : ligne « Langue », liste, encart « Imprimer en anglais ») | FT-080 — maquette `refs/langue/` (1C–1F, G3) |
| **Images Gatherer** (toute carte hors anglais ; `gatherer_naming` pur : `gathererSlug`, `gathererLocale` (10 langues, `ko-ko`), `gathererPage` ; port `ScanSource.scan(twoSided:)` → `Scan(front, back)` ; `HttpGathererScans` : page `gatherer.wizards.com/{SET}/{locale}/{n}/{slug}`, recto `og:image`, verso `cardBackImage`, titre contrôlé contre le nom imprimé (une face), largeur ≥ 500 px lue par `webpSize` (`Range: bytes=0-63`), mémo de session, `ScryfallThrottle` ; `LanguageLocalizer(scans:)` → `ResolvedCard.withScan`, double face = recto + verso Gatherer ou tout Scryfall ; `CardFace.source` → clé `<clé>@gatherer` (cache brut, upscale, mélange) ; `DiskImageCache` WebP → PNG en isolate ; Aperçu : `localize(withScans: false)` puis vérification en arrière-plan (`PreviewState.sharp`, bande ≤ 30), « basse déf. » retiré, vignettes restées Scryfall ; toute erreur = repli Scryfall) | FT-082 — aucune nouvelle UI |
| **Voir une carte en grand** (desktop ; `CardDetails` : noms et artistes de face, édition, année, cadre, lus par `ScryfallCardMapper.detailsOf` ; `Printing.faces` / `details`, `FaceExtractor.isTwoSided` ; `PrintingStrip` pur : ordre de la bande et langue montrée, partagés par le panneau et la vue ; `PreviewCard.large` / `largeOf` / `details` dans les huit copieurs, scan Gatherer gardé (`PreviewState.scans`) ; face affichée dans l'état (`PreviewState.flipped`, `toggleFace`, pivot de FT-064) ; `ZoomSession` (`cards` / `printings`), `zoomStops`, `zoomPrintings`, fermée quand sa clé disparaît, hors annulation ; Cubit `openZoom`, `openZoomPrinting`, `zoomStep`, `zoomFace`, `closeZoom`, `useZoomedPrinting`, `changeZoomedPrinting` ; `ZoomButton` au survol (tuile, bande), `CardZoomView` superposée : image png / Gatherer / design, chargement flouté, échec, couleurs d'impression, mise à l'échelle d'un seul facteur, ← → ↑ ↓ Entrée Échap, Tab piégé, focus rendu à la page ; ni Espace ni infobulle) | FT-084 — maquette `refs/agrandir/` (approche 2) |
| **Recherche de mise à jour** (desktop Windows ; `AppVersion` pur — `v` et `+build` acceptés, comparaison numérique ; `UpdateChecker` ; port `ReleaseSource` → `GithubReleaseSource` (`releases/latest`, pré-version / brouillon / statut ≠ 200 / JSON inattendu / hors ligne / délai → rien) ; port `DismissedVersionStore` → `JsonDismissedVersionStore` `<support>/update.json` ; port `UrlOpener` → `ProcessUrlOpener` (`rundll32 url.dll,FileProtocolHandler`) ; `UpdateCubit` au lancement puis toutes les 24 h ; `UpdateBanner` h 40 avec `InlineNotice` et croix « Ignorer cette version » ; `updateHome()` sur la seule racine desktop) | FT-115 — sans maquette (`InlineNotice`) |
| **Réglages persistés** (`SettingsCodec` pur, port `SettingsStore` → `JsonSettingsStore` `<support>/settings.json`, `EnforcedSettingsStore` mobile ; lecture au `start` avant le moteur, dos intégré re-matérialisé ; écriture dans `ForgeCubit.onChange`) | EN-004 |
