---
id: EN-002
title: "Moteur d'impression de jetons sur mini imprimante thermique BLE"
status: done
priority: medium
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [EN-001, FT-048]
created: 2026-10-06
updated: 2026-10-06
started: 2026-10-06
completed: 2026-10-06
sdd_pipeline: proxyforge-sdd
phase: P7
---

# EN-002 : Moteur d'impression de jetons (thermique BLE)

## Contexte

Demande utilisateur du 2026-10-06 : « on tape le nom du token, on exporte
son art via Scryfall et on l'imprime en Bluetooth ». Appareil acheté :
mini imprimante thermique générique (203 dpi, papier 57 mm, 384 points
utiles), **pas encore reçue**. Arbitrages du même jour :

- on code **à l'aveugle**, sans appareil ; seul l'adaptateur Bluetooth (et
  peut-être le protocole) sera ajusté à réception ;
- dépendance **`flutter_reactive_ble`** (BSD-3, iOS + Android) validée (hors
  EN-000 — accord explicite du 2026-10-06, voir journal de pivot), avec les
  autorisations Bluetooth iOS et Android ;
- **mobile seul** (iOS + Android) ;
- ticket = **mini-carte** composée par l'app : illustration tramée, nom,
  ligne de type, force / endurance.

Découpage : cet enabler livre le moteur **sans écran** (recherche, ticket,
tramage, protocole, envoi, transport BLE derrière un port). L'écran viendra
dans une FT séparée, une fois sa maquette figée (design freeze).

Fidélité à `proxyforge.py` : sans objet (fonction absente du script).

Protocole et risques : `refs/impression-thermique/PROTOCOLE.md`.

## Objectif

Depuis un nom de jeton, obtenir les illustrations candidates (Scryfall),
composer un ticket noir et blanc de 384 points de large, l'encoder dans le
protocole « cat printer » et l'envoyer à une imprimante BLE avec contrôle de
flux et progression — chaque maillon testé sans réseau ni appareil, sauf
l'adaptateur `flutter_reactive_ble`, fin et non testé (dette explicite).

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve |
|--------|--------------|--------|---------------------|--------|
| Recherche | requête | vide / blancs | `[]` sans appel réseau | AC-1 |
| Recherche | portée | `(t:token or t:emblem) name:"<q>"`, `unique=art` | **première page seule** (≤ 175) | AC-1, AC-2 |
| Recherche | 404 `not_found` | — | `[]` (pas une erreur) | AC-2 |
| Recherche | ordre | — | noms **égaux** à la requête (casse ignorée) d'abord, puis ordre Scryfall (stable) | AC-1 |
| Carte | `layout` | `token`, `emblem`, autre à `image_uris` | un candidat, champs de la carte | AC-1 |
| Carte | `layout` | `double_faced_token` (et toute carte à `card_faces` porteuses d'`image_uris`) | **un candidat par face** | AC-1 |
| Carte | sans `art_crop` | — | ignorée | AC-1 |
| Carte | `power` / `toughness` | absents (Trésor, emblème) | pas de ligne F/E | AC-1, AC-4 |
| Texte du ticket | caractères | `—` `–` → `-`, `’` → `'`, lettres accentuées → base, hors ASCII imprimable → `?` | polices bitmap ASCII | AC-3 |
| Tramage | `DitherMode` | `atkinson` (défaut), `floydSteinberg`, `threshold` | noir si luminance < 128 au seuil | AC-3 |
| Densité | `ThermalDensity` | `light` 8000, `normal` 12000 (défaut), `dark` 16000 | énergie `AF`, valeurs **provisoires** | AC-5 |
| Famille | `PrinterFamily` | `catGbMx` | service `ae30` annoncé, ou nom connu (GB01…YT01) | AC-7 |
| Famille | `PrinterFamily` | `unsupported` | nom commençant par `MXW` (autre protocole) | AC-7 |
| Famille | `PrinterFamily` | `unknown` | ni l'un ni l'autre | AC-7 |
| Flux | notification `AE` | `10` / `00` | pause / reprise de l'envoi | AC-6 |
| Flux | pause > 15 s | — | échec `PrinterFailureReason.stalled` | AC-6 |
| Lien | déconnexion / écriture refusée | — | échec `disconnected` / `writeFailed` | AC-6 |

## Critères d'acceptation

- [x] AC-1 Recherche (domaine) — `TokenSearch.search(q)` renvoie des
  `TokenArt` (nom, ligne de type, F/E éventuelles, set, numéro, artiste,
  URL `art_crop`) selon les variantes ci-dessus : une requête vide n'appelle
  pas le port ; Goblin passe devant Goblin Army pour « goblin » ; un jeton
  double face donne deux candidats ; une carte sans `art_crop` est ignorée.
- [x] AC-2 Recherche (data) — `HttpScryfallGateway.searchTokens(q)` appelle
  `GET /cards/search` avec `q=(t:token or t:emblem) name:"<q>"`,
  `unique=art`, `order=released`, `dir=desc`, User-Agent et cadence
  partagés (`ScryfallThrottle`) ; 404 → `[]` ; autre 4xx → `ScryfallError` ;
  guillemets de la requête retirés.
- [x] AC-3 Tramage et texte (domaine) — `dither(luma, w, h, mode)` produit
  un `MonoBitmap` : blanc pur → aucun point, noir pur → tous les points, gris
  50 % → entre 40 et 60 % de points (Floyd-Steinberg), Atkinson plus clair
  que Floyd-Steinberg sur gris clair (200) ; `ticketText` translittère selon la
  table.
- [x] AC-4 Ticket (data) — `ImageTicketComposer.compose(art, bytes)` rend un
  `MonoBitmap` de **384** points de large : cadre de 2 points noir,
  illustration tramée pleine largeur intérieure (364 points, rapport
  conservé), nom en grand (48 px, repli 24 px puis troncature `...`), ligne de
  type (24 px, repli 14 px puis troncature), F/E à droite en 48 px si
  présentes — sans F/E le ticket est plus court ; illustration illisible →
  `TicketFailure`.
- [x] AC-5 Protocole (domaine) — `CatPrinterProtocol` : trame
  `51 78 cmd 00 len_lo len_hi data crc8 FF`, CRC-8 (poly `0x07`) égal aux six
  vecteurs de `PROTOCOLE.md` ; `encode(bitmap, settings)` émet la séquence
  de `PROTOCOLE.md` (une trame `A2` de 48 octets par ligne, bit 0 = pixel de
  gauche, 1 = noir ; énergie selon la densité ; avance finale, 80 points par
  défaut) ; un bitmap d'une autre largeur que 384 est refusé.
- [x] AC-6 Envoi (domaine) — `ThermalPrintJob.run(bytes, connexion)` découpe
  en paquets de `connexion.maxChunk` octets, attend `chunkDelay` (horloge
  injectée) entre deux, émet `PrintProgress(envoyés, total)` puis
  `PrintCompleted` ; une notification pause suspend l'envoi jusqu'à la
  reprise ; pause > 15 s → `PrinterFailure(stalled)` ; erreur d'écriture →
  `writeFailed` ; déconnexion → `disconnected` ; la connexion est toujours
  fermée.
- [x] AC-7 Famille (domaine) — `PrinterFamily.classify(nom, services)` selon
  la table des variantes (casse ignorée sur le nom et les UUID, forme
  courte `ae30` ou longue acceptées).
- [x] AC-8 Plateformes — dépendance `flutter_reactive_ble` déclarée ;
  `ios/Runner/Info.plist` porte `NSBluetoothAlwaysUsageDescription` ;
  `android/app/src/main/AndroidManifest.xml` déclare `BLUETOOTH_SCAN`
  (`neverForLocation`), `BLUETOOTH_CONNECT`, et `BLUETOOTH`,
  `BLUETOOTH_ADMIN`, `ACCESS_FINE_LOCATION` limités à `maxSdkVersion 30`.
  L'adaptateur `ReactiveBlePrinterLink` implémente le port `PrinterLink`
  (scan, connexion, MTU, écriture sans réponse sur `ae01`, notifications
  `ae02`).

## Spécification technique

Nouvelle feature `lib/features/token_print/` (feature-first). Le domaine
n'importe ni Flutter, ni `dart:io`, ni `http`, ni `image`.

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-1 | domaine | `token_print/domain/models/token_art.dart`, `token_search.dart`, `ports/token_search_gateway.dart` | créer |
| AC-2 | data | `forge/data/http_scryfall_gateway.dart` | implémente `TokenSearchGateway` |
| AC-3 | domaine | `token_print/domain/models/mono_bitmap.dart`, `dither.dart`, `ticket_text.dart` | créer |
| AC-4 | data | `token_print/data/image_ticket_composer.dart`, `http_art_fetcher.dart`, `domain/ports/art_fetcher.dart`, `domain/ports/ticket_composer.dart` | créer |
| AC-5 | domaine | `token_print/domain/cat_printer_protocol.dart`, `models/thermal_settings.dart` | créer |
| AC-6 | domaine | `token_print/domain/thermal_print_job.dart`, `ports/printer_link.dart`, `models/print_event.dart` | créer |
| AC-7 | domaine | `token_print/domain/printer_family.dart` | créer |
| AC-8 | data / plateformes | `token_print/data/reactive_ble_printer_link.dart`, `pubspec.yaml`, `Info.plist`, `AndroidManifest.xml` | créer / modifier |

Câblage dans `mobile_composition_root.dart` : **reporté à la FT écran**
(aucun consommateur dans cet enabler).

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé tel quel / étendu / aucun |
|-----------|-----------|--------------------------------------|
| Appels Scryfall (UA, cadence, reprises) | `HttpScryfallGateway` + `ScryfallThrottle` | étendu (`searchTokens`) |
| Ports bruts JSON, mapping dans le domaine | `ScryfallGateway` / `ScryfallCardMapper` | même forme |
| Fixtures Scryfall enregistrées | `test/fixtures/scryfall/` | étendu (`tokens/`) |
| Horloge injectée | `Delay` de `scryfall_throttle.dart` | même forme |

## Scénarios BDD de cadrage

```gherkin
Feature: Impression de jetons, moteur

  Scenario: AC-1 - Recherche classée
    Given Scryfall renvoie Goblin Army puis Goblin
    When je cherche "goblin"
    Then Goblin passe devant Goblin Army

  Scenario: AC-1 - Jeton double face
    Given le jeton Saproling // Insect
    When je cherche "insect"
    Then j'obtiens deux candidats, Saproling et Insect

  Scenario: AC-2 - Aucun résultat
    Given Scryfall répond 404 not_found
    When je cherche "zzzz"
    Then j'obtiens une liste vide, sans erreur

  Scenario: AC-4 - Ticket d'un Goblin 1/1
    Given l'illustration d'un Goblin 1/1
    When je compose le ticket
    Then il fait 384 points de large, cadré, avec "1/1" en bas à droite

  Scenario: AC-5 - Trame conforme
    Given la commande avance papier de 48 points
    Then la trame vaut 51 78 A1 00 02 00 30 00 F9 FF

  Scenario: AC-6 - Pause de l'imprimante
    Given un envoi en cours
    When l'imprimante notifie la pause
    Then plus aucun paquet ne part jusqu'à la reprise
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `token_search.dart` | domaine | `token_print/domain/token_search_test.dart` | vide, classement, double face, sans art |
| `http_scryfall_gateway.dart` | data | `forge/data/http_scryfall_gateway_tokens_test.dart` | requête, 404, 4xx |
| `dither.dart`, `ticket_text.dart` | domaine | `token_print/domain/dither_test.dart`, `ticket_text_test.dart` | blanc, noir, gris, table |
| `image_ticket_composer.dart` | data | `token_print/data/image_ticket_composer_test.dart` | largeur, cadre, F/E, repli, illisible |
| `cat_printer_protocol.dart` | domaine | `token_print/domain/cat_printer_protocol_test.dart` | CRC, trames, séquence, bits |
| `thermal_print_job.dart` | domaine | `token_print/domain/thermal_print_job_test.dart` | paquets, progression, pause, échecs |
| `printer_family.dart` | domaine | `token_print/domain/printer_family_test.dart` | table |
| plateformes | app | `test/app/platform_files_test.dart` | autorisations |

Dette explicite : `reactive_ble_printer_link.dart` et
`http_art_fetcher.dart` (passe-plats d'I/O) sans test unitaire ;
vérification sur appareil à réception.

## Matrice AC → BDD → unitaires → code → preuves

| AC | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|---------------|-----------------|------|---------|
| AC-1 | recherche, double face | token_search | domaine | — |
| AC-2 | aucun résultat | gateway tokens | data | — |
| AC-3 | — | dither, ticket_text | domaine | — |
| AC-4 | ticket Goblin | composer | data | PNG d'aperçu sous `refs/impression-thermique/` |
| AC-5 | trame | protocole | domaine | vecteurs CRC |
| AC-6 | pause | job | domaine | — |
| AC-7 | — | famille | domaine | — |
| AC-8 | — | platform_files | plateformes | `flutter analyze` |

## Journal de pivot

| Date | Décision | Impacts |
|------|----------|---------|
| 2026-10-06 | `flutter_blue_plus` (accord initial, présenté à tort comme BSD-3) abandonné : la 2.x est sous licence maison (payante en usage commercial) et **envoie une télémétrie à la compilation** — contraire à « Scryfall seul ». Remplacé par `flutter_reactive_ble` (BSD-3), accord du 2026-10-06 | AC-8, adaptateur `ReactiveBlePrinterLink` |
| 2026-10-06 | `compileSdk` Android porté à ≥ 37 (exigence AAR de `reactive_ble_mobile`) | `android/app/build.gradle.kts`, minSdk inchangé |
| 2026-10-06 | Codé sans l'appareil ; énergie, cadence, ordre des bits et famille **provisoires** | à reprendre à réception (`PROTOCOLE.md` § À vérifier) |

## Validation finale

- [x] `flutter analyze` — `No issues found!`
- [x] `flutter test` — `+785 -1` ; seul échec `process_upscale_runner_test.dart:
  AC-7 - Kill` (timeout 30 s), **préexistant** : il échoue aussi sans les
  changements d'EN-002 (vérifié par `git stash`), déjà signalé en FT-069.
  Fichiers EN-002 seuls : `+63`, tous verts.
- [x] Builds : `flutter build macos --debug`, `flutter build ios --simulator
  --debug`, `flutter build apk --debug` (après `compileSdk ≥ 37`).
- [x] Docs synchronisées (`agents/architecture/overview.md`)
- [x] Preuve AC-4 : aperçus réels (Scryfall) `refs/impression-thermique/
  apercu-goblin.png`, `apercu-treasure.png`, `apercu-elf-warrior.png`.

### Verdicts QA

| Date | Verdict | Notes |
|------|---------|-------|
| 2026-10-06 | GO | 8/8 AC. Réserve assumée : sans appareil, `ReactiveBlePrinterLink` et les valeurs provisoires (énergie, cadence, ordre des bits, famille) restent à valider à réception — `PROTOCOLE.md` § À vérifier. |

## Hors scope

- L'écran (saisie, choix de l'illustration, aperçu, choix de l'imprimante,
  impression) : FT suivante, maquette d'abord.
- Texte de règles sur le ticket, symboles de mana.
- Lecture de l'état de l'appareil (papier, batterie, surchauffe).
- Protocoles MXW01, Phomemo / ESC-POS.
- Desktop (macOS, Windows).
- Demande d'autorisation Bluetooth **à l'exécution** (Android 12+ :
  `flutter_reactive_ble` ne la fait pas ; iOS la fait au premier scan) :
  FT écran, moyen à arbitrer (canal natif ou dépendance).
