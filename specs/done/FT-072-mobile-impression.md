---
id: FT-072
title: "Mobile : jetons thermiques — choix de l'imprimante, impression, réglages d'impression"
status: done
priority: medium
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-071, EN-002]
evolves: "EN-002 (AC-6 : la connexion n'est plus fermée par l'envoi)"
created: 2026-10-08
updated: 2026-10-08
started: 2026-10-08
completed: 2026-10-08
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-072 : Imprimante, impression, réglages

## Contexte

Troisième spec d'écrans du chantier thermique : rangées 6 à 8 de
`refs/impression-thermique/proxyforge-mobile-jetons.html`, plus le
bandeau « connectée » (rangée 2) et les actions laissées inertes par FT-071
(« Imprimer la série », « Imprimer maintenant », bandeau « Choisir »,
engrenage).

**Toujours sans l'appareil** (pas encore reçu) : l'adaptateur BLE
(`ReactiveBlePrinterLink`) et celui des autorisations restent des
passe-plats non testés ; tout le reste est testé avec des doublures.

Arbitrages du 2026-10-07 (proposés à l'utilisateur, sans objection) :
« Réessayer » reprend au jeton en cours d'envoi au moment de l'échec ;
« Annuler » arrête l'envoi puis termine proprement (fin de treillis +
avance) ; « Imprimer maintenant » n'affecte pas la série ; dépendance
**`permission_handler`** (MIT, vérifiée : aucun appel réseau) pour
l'autorisation Android 12+ et « Ouvrir les réglages ».

Fidélité à `proxyforge.py` : sans objet.

## Objectif

Choisir une imprimante BLE compatible, la retenir, s'y reconnecter en
entrant sur l'écran, imprimer une série ou un jeton avec la progression par
jeton, gérer la pause, l'annulation, les échecs et la reprise ; régler la
noirceur et oublier l'imprimante.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-072-mobile-impression.md` | Source de vérité exécutable |
| 2 | Demande produit | Échanges des 2026-10-06 → 08 | Intention |
| 3 | UX / maquette | rangées 2 (bandeau), 6, 7, 8, 10 | Figée ci-dessous |
| 4 | Précédent | `ThermalPrintJob`, `CatPrinterProtocol` (EN-002), `MobileRunningScreen`, `ForgeSegmented` | Moteur et composants |

## Référence design canonique (si UI)

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Choix de l'imprimante | 402 × 874 | `imprimante-a/b/c`, `imprimante-d/e/f` (6) | Tokens, dimensions, copy |
| Impression | 402 × 874 | `impression-a…f`, `erreurs-impression` (7) | idem |
| Réglages d'impression | 402 × 874 | `reglages-impression-a/b/c` (8) | idem |
| Bandeau connectée | 402 × 874 | `serie-vide-a` (2) | idem |

## Contrat UI / copy / responsive (si UI)

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|----------------------|-------|
| Bandeau — connectée | nom mono 14/500 + « connectée » 15 · pastille 8 `ok` · chevron | 52, icône imprimante 18 `fg3` | `PrinterBand` | — | **seulement liaison établie** ; sinon « Aucune imprimante · Choisir » (FT-071) ; tap → feuille Imprimante |
| Feuille Imprimante | « Imprimante » 17/600 · « Recherche en cours... » 13 `fg3` + spinner `prt` · croix 44 | voile `scrim`, feuille `sf` radius 20, poignée ; en-tête `min-height 56`, `padding 4 8 4 20`, `gap 10` ; corps `padding 4 16 16`, `gap 8` | `PrinterPickerSheet` | — | « Recherche en cours... » pendant le scan seulement |
| Appareil compatible | nom mono 15/500 · « Compatible » 13 `ok` · signal 18 `fg3` · chevron | groupe bordure `hl` radius 12 ; ligne `min-height 64`, `padding 10 12 10 14`, `gap 12` ; pastille 36 radius 10 `prbg` / icône BT 18 `prt` | `PrinterDeviceRow` | — | tap → associe, connecte, ferme |
| Appareil non pris en charge | nom mono 15/500 `fg3` · « Modèle non pris en charge » 13 `fg3` | même ligne, pastille `hl` / `fg3`, opacité .5, sans chevron | `PrinterDeviceRow` | — | inerte |
| Autres appareils | « Autres appareils » 14 `fg3` · « (n) » mono 12 `fg4` · chevron (droite / bas) | groupe à part, en-tête 48 `padding 0 12 0 16` ; lignes 52 opacité .5, nom mono 15 `fg3` | `ExpansionTile`-like | — | `PrinterFamily.unknown` ; repliés par défaut ; masqués s'il n'y en a pas |
| Bluetooth désactivé | « Active le Bluetooth pour trouver l'imprimante » · « La recherche reprend dès que le Bluetooth est activé. » | pastille 56 `hl`, icône 28 ; `padding 20 32 28`, `gap 12` ; titre 16/600, texte 14 `fg3` `max-width 290` | `PrinterPickerMessage` | — | la recherche reprend quand l'état redevient prêt |
| Autorisation refusée | « proxyforge n'a pas accès au Bluetooth » · « Autorise l'accès au Bluetooth dans les réglages du téléphone. » · « Ouvrir les réglages » (44, `pr`) | idem | idem | — | → réglages de l'app |
| Aucune imprimante trouvée | « Aucune imprimante trouvée » · « Allume l'imprimante et rapproche-la. » · « Relancer » | idem | idem | — | fin du scan sans appareil compatible ni non pris en charge |
| Impression — barre | « Impression » 17/600 | 52, `padding 0 16`, sans retour | — | — | — |
| En cours | ticket 132 de large (PNG du jeton en cours) · « Impression — jeton 5 / 12 » 20/600 · « Treasure · 2 sur 4 » 14 `fg3` · barre 4 radius plein `pr` sur `hl` · icône BT 16 + nom mono 13/500 `fg3` | colonne centrée `gap 20`, `padding 0 32` ; note « Garde l'application ouverte pendant l'impression. » 13 `fg4` + icône info ; pied « Annuler » (44, secondaire) | `MobilePrintScreen` | — | jeton k / n = ticket en cours d'envoi |
| Pause | encart « L'imprimante a demandé une pause... L'impression reprend automatiquement. » 13.5 `fg3`, icône pause 18, bordure `hl` radius 12 `padding 12 14` | sous le nom ; barre `fg4` | — | — | — |
| Terminé | pastille 64 `okbg` / coche 28 `ok` · « 12 jetons imprimés » 20/600 · « 5 jetons distincts · ≈ 84 cm · GB03 » 14 `fg3` (nom mono 13) | centré `gap 14`, `padding 0 32 48` ; pied « Imprimer à nouveau » (48, icône refaire) + « Nouvelle série » (44) | — | — | singulier : « 1 jeton imprimé », « 1 jeton distinct » ; Nouvelle série → vide la série ; Imprimer à nouveau → même liste |
| Erreur | pastille 64 `erbg` / icône 28 `er` · titre 20/600 · texte 14 `fg3` `max-width 300` · pied « Réessayer » (48) + « Retour à la série » (44) | idem | — | — | voir table des échecs ; Réessayer → reprend au jeton k |
| Réglages d'impression | barre chevron · « Réglages d'impression » | colonne `padding 8 16 16`, `gap 20` ; sections titre 13/600 `fg3` capitales `gap 8` | `MobileTopBar` | — | ouverts par l'engrenage de Jetons thermiques |
| Noirceur | « Léger · Normal · Foncé » (40, bordure `bd` radius 10, choisi `prbg` / `prt` + coche) · « À ajuster selon le papier. » 12.5 `fg4` | — | segmenté | — | persistée (`TokenPrintPrefs.density`) |
| Imprimante associée | nom mono 15/500 · « Dernière utilisée » 12.5 `fg3` · « Connectée » 13 `fg3` + pastille `ok` · « Oublier cette imprimante » 15 `er` (52) | groupe bordure `hl` ; ligne `min-height 60` `padding 10 16` | — | — | « Connectée » seulement liaison établie ; Oublier → déconnecte, efface ; aucune : « Aucune imprimante associée » + « Choisir » (52) → feuille |
| Papier | « Ticket de 48 × 67 mm · environ 140 jetons par rouleau de 10 m. » 13.5 `fg3` (mesure mono 12.5) | encart bordure `hl` `padding 12 16`, icône info | — | — | — |
| Retour système | — | — | — | — | feuille ouverte → la ferme ; réglages → les ferme ; impression en cours → rien ; terminé / erreur → série |

### Échecs d'impression (7g)

| Cause | Titre | Texte |
|-------|-------|-------|
| `disconnected`, `writeFailed` | « Connexion perdue avec GB03 » | « La liaison Bluetooth a été coupée au jeton 5 / 12. Rapproche le téléphone de l'imprimante. » |
| `stalled` | « L'imprimante ne répond plus » | « GB03 est restée en pause plus de 15 s. Vérifie le papier et le capot. » |
| `connectFailed` | « Impossible de se connecter à GB03 » | « L'imprimante est peut-être éteinte ou déjà connectée à un autre téléphone. » |

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve |
|--------|--------------|--------|---------------------|--------|
| `BluetoothAvailability` | `ready`, `off`, `denied`, `unsupported` | — | `off` → 6d ; `denied` → 6e ; `unsupported` traité comme `denied` sans bouton | AC-1 |
| Appareils | `PrinterFamily` | `catGbMx` / `unsupported` / `unknown` | compatible / non pris en charge / autres | AC-1 |
| `PrinterLinkStatus` | `none`, `connecting`, `connected` | — | bandeau « connectée » au seul `connected` | AC-2 |
| `PrintRunStatus` | `running`, `paused`, `done`, `failed`, `cancelled` | — | `cancelled` → retour à la série | AC-3 |
| Reprise | jeton | indice du ticket dont les lignes étaient en cours d'envoi | réimprimé en entier | AC-4 |
| Annulation | fin | `CatPrinterProtocol.abortTail` (treillis fin, vitesse, avance) | au mieux, erreurs ignorées | AC-3 |
| Envoi | connexion | **n'est plus fermée** par `ThermalPrintJob` (le Cubit la garde) | **écart à EN-002 AC-6** | AC-5 |

## Critères d'acceptation

- [x] AC-1 Choix de l'imprimante (Cubit) — `openPrinterPicker()` demande
  l'accès Bluetooth ; `off` / `denied` donnent l'état correspondant ;
  `ready` lance le scan et classe les appareils (compatibles, non pris en
  charge, autres) ; fin du scan sans imprimante → `notFound` ;
  `rescan()` relance ; `chooseDevice(compatible)` enregistre l'imprimante
  (préférences), se connecte, ferme la feuille ; un appareil non pris en
  charge est refusé ; `openBluetoothSettings()` ouvre les réglages.
- [x] AC-2 Liaison (Cubit) — `enterTokens()` reconnecte l'imprimante
  associée (`connecting` → `connected`, ou `none` si échec) ; une
  déconnexion repasse à `none` ; `forgetPrinter()` déconnecte et efface ;
  `setDensity()` persiste ; `close()` déconnecte.
- [x] AC-3 Impression (Cubit) — `printSeries()` (et `printNow()` pour
  l'aperçu, sans toucher la série) : sans imprimante associée → ouvre la
  feuille ; sinon se connecte au besoin, encode la bande à la noirceur
  choisie, envoie, et expose jeton k / n, nom, exemplaire « 2 sur 4 »,
  fraction, pause / reprise, `done` ; `cancelPrint()` stoppe et envoie la
  fin propre.
- [x] AC-4 Échecs et reprise (Cubit) — `connectFailed`, `disconnected`,
  `writeFailed`, `stalled` → `failed` avec la cause et le jeton k ;
  `retryPrint()` renvoie la bande à partir du jeton k ; `closePrint()`
  revient à la série ; `printAgain()` relance la même liste ; `newSeries()`
  vide la série.
- [x] AC-5 Moteur (domaine) — `ThermalPrintJob` émet `PrintPaused` /
  `PrintResumed` et **ne ferme plus** la connexion ;
  `CatPrinterProtocol.rowFrameLength`, `headerLength`, `abortTail` ;
  `SeriesLayout.ticketAt(octetsEnvoyés)` donne l'indice du ticket en cours.
- [x] AC-6 Écrans — copy, géométrie et états du contrat : bandeau connectée,
  feuille Imprimante (6a–f), impression (7a–g), réglages (8a–c) ; retour
  système ; thème sombre.
- [x] AC-7 Plateformes — dépendance `permission_handler` ; adaptateur
  `PermissionHandlerBluetoothAccess` (Android 12+ : `bluetoothScan` +
  `bluetoothConnect` ; avant : localisation ; iOS : état CoreBluetooth via
  `flutter_reactive_ble`) ; `ReactiveBlePrinterLink.connect` passe par
  `connectToAdvertisingDevice` (iOS ne connaît pas un identifiant sans
  scan) ; build iOS simulateur et APK.

## Spécification technique

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-1–4 | présentation | `token_print/presentation/cubit/token_print_cubit.dart`, `token_print_state.dart` | étendre |
| AC-1 | domaine | `token_print/domain/ports/bluetooth_access.dart` | créer |
| AC-5 | domaine | `thermal_print_job.dart`, `models/print_event.dart`, `cat_printer_protocol.dart`, `series_layout.dart` | modifier / créer |
| AC-6 | présentation | `…/widgets/{printer_band,printer_picker_sheet,printer_device_row}.dart`, `…/screens/{mobile_print_screen,mobile_print_settings_screen}.dart`, `token_print_page.dart`, formats, clés | créer / modifier |
| AC-7 | data | `token_print/data/permission_handler_bluetooth_access.dart`, `reactive_ble_printer_link.dart` ; `pubspec.yaml` ; `mobile_composition_root.dart`, `mobile_shell_page.dart` | créer / modifier |

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé tel quel / étendu / aucun |
|-----------|-----------|--------------------------------------|
| Envoi BLE, contrôle de flux | `ThermalPrintJob` (EN-002) | étendu |
| Feuille en `Stack` | `TicketPreviewSheet` (FT-071) | même forme |
| Message centré | `TokenSearchMessage` (FT-071) | même forme |
| Note « Garde l'application ouverte » | `MobileRunningScreen` | même intention, copy de la maquette |

## Scénarios BDD de cadrage

```gherkin
Feature: Impression thermique

  Scenario: AC-1 - Associer une imprimante
    Given le Bluetooth est prêt et GB03 annonce le service ae30
    When j'ouvre la feuille Imprimante et touche GB03
    Then GB03 est associée, connectée, et le bandeau dit "GB03 connectée"

  Scenario: AC-3 - Imprimer une série
    Given une série Treasure ×2 et GB03 connectée
    When je touche "Imprimer la série — 2 jetons"
    Then je vois "Impression — jeton 1 / 2" puis "2 jetons imprimés"

  Scenario: AC-4 - Reprise après déconnexion
    Given la liaison tombe pendant le jeton 2 / 3
    When je touche "Réessayer"
    Then l'envoi reprend au jeton 2
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `thermal_print_job.dart`, `series_layout.dart`, `cat_printer_protocol.dart` | domaine | `thermal_print_job_test.dart`, `series_layout_test.dart`, `cat_printer_protocol_test.dart` | pause / reprise, connexion ouverte, indices, fin propre |
| `token_print_cubit.dart` | présentation | `token_print_cubit_printing_test.dart` | AC-1 à AC-4 |
| écrans | présentation | `mobile_print_flow_test.dart` | AC-6 |

Dette explicite : `PermissionHandlerBluetoothAccess` et
`ReactiveBlePrinterLink` (passe-plats natifs) non testés sans appareil.

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| AC-1 | feuille | associer | cubit | cubit | — |
| AC-2 | bandeau, réglages | associer | cubit | cubit | — |
| AC-3 | impression | série | cubit | cubit | — |
| AC-4 | erreurs | reprise | cubit | cubit | — |
| AC-5 | — | — | domaine | domaine | — |
| AC-6 | tout | tout | écrans | widgets | captures simulateur (sans imprimante : feuille vide / Bluetooth) |
| AC-7 | — | — | — | data | builds |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-10-08 | EN-002 AC-6 : l'envoi ferme toujours la connexion | le Cubit garde la liaison (bandeau « connectée », reprise, impressions successives) | test EN-002 AC-6 mis à jour |
| 2026-10-08 | — | Imprimante associée mais non joignable : le bandeau montre « Aucune imprimante · Choisir » (la maquette n'a pas d'état « associée, non connectée ») ; l'impression tente la connexion et échoue en « Impossible de se connecter » | contrat UI |
| 2026-10-08 | — | État `PickerStatus.unsupported` (pas de Bluetooth, ex. simulateur) : message « pas d'accès » sans bouton, comme prévu par la table des variantes | AC-1, AC-6 |
| 2026-10-08 | — | iOS : pas de demande via `permission_handler` (macro désactivée, projet en Swift Package Manager) ; l'autorisation est demandée par CoreBluetooth au premier scan et lue via `flutter_reactive_ble` | AC-7 |

## Validation finale

- [x] `flutter analyze` — `No issues found!`
- [x] `flutter test` — `+905 -1` ; seul échec `process_upscale_runner_test.dart:
  AC-7 - Kill`, intermittent préexistant. Fichiers `token_print` + `app` :
  `+194`, verts sur trois passages consécutifs.
- [x] Builds : `flutter build ios --simulator --debug`, `flutter build apk
  --debug`, `flutter build macos --debug`.
- [x] Docs synchronisées (`agents/architecture/overview.md`, `PROTOCOLE.md`)
- [x] Simulateur iOS (sans Bluetooth) : la chaîne native démarre sans
  plantage ; feuille Imprimante → « proxyforge n'a pas accès au Bluetooth »
  sans bouton ; réglages d'impression ; captures
  `refs/impression-thermique/preuve-ft072-{imprimante-sans-bluetooth,reglages}.png`.
  Corrigés en route : annuler pendant une pause laissait le délai de pause
  lever une erreur après coup (`ThermalPrintJob` réécrit avec annulation
  explicite) ; « Relancer » et « Annuler » attendaient une annulation de flux
  inutile ; note « Papier » mal coupée.

### Verdicts QA

| Date | Verdict | Notes |
|------|---------|-------|
| 2026-10-08 | GO | 7/7 AC. Réserve assumée : scan, connexion, autorisations et envoi réels non vérifiés sans l'imprimante (pas reçue) ni Bluetooth sur le simulateur. |

## Hors scope

- Lecture de l'état de l'appareil (papier, batterie, surchauffe).
- Impression en arrière-plan (l'app doit rester ouverte, comme la forge).
- Pont depuis la decklist (FT-073).
