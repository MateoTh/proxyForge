---
id: FT-086
title: "Web étroit — les écrans mobiles dans le navigateur d'un téléphone"
status: in_progress
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [EN-005, FT-044, FT-046, FT-047, FT-049]
evolves: "EN-005"
created: 2026-12-08
updated: 2026-12-08
started: 2026-12-08
completed:
sdd_pipeline: proxyforge-sdd
phase: P6
---

# FT-086 : Web étroit — les écrans mobiles dans le navigateur d'un téléphone

## Contexte

EN-005 monte l'interface desktop telle quelle dans le navigateur et met les
navigateurs de téléphone hors scope. Premier essai de l'utilisateur
(2026-12-08), fenêtre étroite : la rangée « Échelle · Modèle · Réglages… »
ne passe pas à la ligne. Elle déborde, et le bouton **Réglages… sort de
l'écran**. Le reste de la page desktop est aussi à l'étroit (Aperçu,
panneau Réglages superposé).

L'app mobile a déjà ses écrans, maquettés et livrés (FT-044 à FT-050) :
Repos, Aperçu, Jetons, En cours, Terminé, Réglages plein écran. Ils sont
branchés sur le **même `ForgeCubit`** que le desktop.

**Arbitrage utilisateur (2026-12-08).** Sous une largeur seuil, le web
affiche les écrans mobiles. Le retour à la ligne de la rangée desktop est
écarté.

## Objectif

Dans une fenêtre étroite (téléphone, ou fenêtre réduite), le visiteur
retrouve l'app mobile :
- coller une decklist ;
- ouvrir l'Aperçu, changer une impression, ajouter un design ;
- ouvrir les Réglages ;
- forger, voir les vignettes des pages et **télécharger** le PDF.

Au-delà du seuil, la page desktop d'EN-005 reste inchangée. Passer d'une
largeur à l'autre ne perd rien de ce qui est saisi. Aucune régression
desktop ni mobile natif.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-086-web-ecrans-mobiles.md` | Source de vérité exécutable |
| 2 | Demande produit | Arbitrage du 2026-12-08 (ci-dessus) | Écrans mobiles, pas de retour à la ligne |
| 3 | UX / maquette | `refs/mobile/proxyforge-mobile.html` (FT-044 et suivants) | Figée, déjà implémentée ; reprise telle quelle |
| 4 | Socle | `specs/active/EN-005-socle-web.md` | Racine web, fichiers virtuels, téléchargements |

## Référence design canonique

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Repos, Aperçu, Jetons, En cours, Terminé, Réglages | largeur < 720 px | `refs/mobile/proxyforge-mobile.html`, tel qu'implémenté par `MobileForgePage` | Repris sans changement, sauf le bouton principal du Terminé (copy ci-dessous) |
| Page desktop | largeur ≥ 720 px | EN-005 (interface desktop) | Inchangée |

Aucune nouvelle maquette : seuls le libellé et l'icône du bouton principal du
Terminé changent. C'est une extrapolation du « Révéler → Télécharger »
d'EN-005 (AC-8), consignée au journal de pivot.

## Contrat UI / copy / responsive

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|----------------------|-------|
| Choix de l'interface | — | — | `MobileForgePage`, `ForgePage` | Largeur du viewport < **720** px → écrans mobiles ; sinon page desktop. Réévalué à chaque redimensionnement | Même `ForgeCubit` : decklist, Aperçu, réglages et résultat conservés au changement |
| Repos (web étroit) | Ceux de FT-044 | Ceux de FT-044 | `MobileHomeScreen` | — | **Pas de chevron retour** (pas d'Accueil, `onHome: null`) : la barre montre la marque et « proxyforge » |
| Terminé (web étroit) | « **Télécharger le PDF** » (un fichier) ; « **Télécharger les PDF** » (deux fichiers, FT-054) | Ceux de FT-046 | `MobileDoneScreen`, `MobilePrimaryButton` | — | Icône `Icons.file_download_outlined` au lieu de `ios_share_outlined`. « Copier la decklist » et « Nouvelle decklist » inchangés |
| Terminé (mobile natif) | « Partager le PDF » / « Partager les PDF » | — | — | — | Inchangé |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| « Partager le PDF » sur le web | Le web n'a pas de feuille de partage branchée : le bouton télécharge | « Télécharger le PDF » |
| « Partager les PDF » sur le web | Idem | « Télécharger les PDF » |

## Invariants de cohérence

- Un seul `ForgeCubit` par visite, quelle que soit l'interface affichée.
- Une interface ne garde aucun état métier qui lui soit propre : le texte de
  la decklist, l'Aperçu ouvert, les réglages ouverts et le résultat vivent
  dans `ForgeState`.
- Le web étroit n'expose ni l'Accueil ni l'impression thermique (BLE, mobile
  natif seul, FT-070 et suivants).
- La ligne « Jetons » de FT-048 (jetons en cartes proxy, dans le PDF) reste
  disponible : elle ne dépend que de Scryfall.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| Largeur du viewport | `width` | < 720 | Écrans mobiles | `web_layout_test.dart` |
| Largeur du viewport | `width` | ≥ 720 | Page desktop d'EN-005 | `web_layout_test.dart` |
| Résultat d'un run | `outcome.pdfs` | 0, 1 ou 2 PDF, pages > 0 ou non | Le bouton télécharge chaque PDF qui a des pages ; désactivé s'il n'y en a aucun (comme FT-046) | `forge_cubit_download_test.dart`, `web_layout_test.dart` |
| Réglage de sortie | `output` | `zip` ou `both`, choisi dans l'interface large | Le ZIP est produit mais l'écran mobile ne le propose pas (il ne connaît que le PDF) : limite acceptée, le défaut web est `pdf` | Registre des dettes |
| Orientation d'un téléphone | paysage, > 720 px | — | Page desktop. Accepté : rare pour cet usage | — |

## Persistance / offline

`N/A` : rien de nouveau. Les réglages et Mes designs persistent comme dans
EN-005 (`/support/`, IndexedDB).

## Critères d'acceptation

- [x] **AC-1 — Choix de l'interface selon la largeur.**
  - Sur le web, l'accueil de l'app est un `WebLayoutSwitch` :
    - sous 720 px de large, il monte `MobileForgePage` ;
    - à 720 px et plus, il monte la page desktop d'EN-005, c'est-à-dire
      `DroppedFileScope` + `ForgePage(thumbnailImage: webThumbnail(files))`.
  - Le choix suit les redimensionnements (`LayoutBuilder`, contraintes de
    l'accueil).
  - Les deux interfaces lisent le même `ForgeCubit`. Après un passage
    étroit → large → étroit, la decklist saisie, l'Aperçu ouvert et le
    résultat d'un run sont toujours là.
  - Le desktop natif et le mobile natif ne passent pas par ce widget.

- [x] **AC-2 — Écrans mobiles sur le web.** `MobileForgePage` est monté avec :
  - `thumbnailImage: webThumbnail(files)` (EN-005 AC-7) pour les vignettes
    de l'Aperçu, des Jetons et des feuilles d'impressions et de designs ;
  - `pageRenderer: WebPageRenderer(files)` (AC-4) ;
  - `onHome: null` : pas de chevron, pas d'Accueil ni de jetons thermiques ;
  - `isWeb: true` (AC-3).
  - Les sélections d'images (design, dos perso) passent par le
    `WebPathPicker` d'EN-005, sans changement. Le choix « depuis la
    galerie » et « depuis les fichiers » ouvrent le même sélecteur du
    navigateur.

- [x] **AC-3 — Terminé : télécharger le PDF.**
  - `MobileDoneScreen` reçoit `isWeb` (défaut `kIsWeb`) :
    - libellés « Télécharger le PDF » / « Télécharger les PDF » ;
    - icône `Icons.file_download_outlined` ;
    - `onPressed` appelle `onDownloadPdf` au lieu de `onSharePdf`.
  - Nouvelle méthode `ForgeCubit.downloadPdfs()` : pour chaque PDF du
    résultat qui a au moins une page, dans l'ordre du résultat (recto-verso
    puis recto, FT-054), `FileRevealer.reveal(path)`. Sur le web, `reveal`
    télécharge (EN-005 AC-5).
    - Sans PDF utile, elle ne fait rien.
    - `sharePdf()` est inchangée : elle reste sans effet sans partageur.
  - Sur mobile natif, `isWeb` vaut `false` : « Partager… » et `sharePdf()`
    restent inchangés.

- [x] **AC-4 — Vignettes des pages sur le web.**
  - `WebPageRenderer implements PageRenderer` compose une page du plan avec
    `dart:ui` (`instantiateImageCodec` avec `targetWidth`, `Canvas`,
    `Picture.toImage`, PNG). Il lit les images dans `VirtualFiles`.
    - Le navigateur décode les images : pas de `package:image` sur le fil
      principal.
    - `ImagePageRenderer` (`dart:io`, `Isolate`) n'est pas utilisable sur le
      web.
  - Géométrie identique à `renderPageBytes` :
    - fond blanc ;
    - tuile de fond perdu à la couleur de bordure quand `bleed > 0` ;
    - rectangle de la carte rempli de cette couleur, puis l'image
      redimensionnée dans `card` ;
    - tournée de 180° si `upsideDown` (FT-056) ;
    - emplacement sans image non dessiné.
  - Une image absente lève `VirtualFileNotFound`. La vignette reste alors
    un squelette (comportement de `PageThumbnail` sur erreur, inchangé).

- [x] **AC-5 — Zéro régression.**
  - `flutter analyze` propre, `flutter test` vert,
    `dart format --set-exit-if-changed .` propre.
  - `flutter build web --release --no-web-resources-cdn` et
    `flutter build macos` réussissent.
  - Les tests existants de `MobileDoneScreen`, `MobileForgePage` et du
    partage (FT-046 AC-3) passent sans être modifiés, hors ajout du
    paramètre `onDownloadPdf` requis par le constructeur.

- [x] **AC-6 — Essai réel.** Build release servi en local, panneau navigateur
  en préréglage mobile (375 × 812) :
  1. Le Repos mobile s'affiche ; l'engrenage ouvre les Réglages plein écran,
     le retour les ferme.
  2. Coller `refs/proxyforge/deck-test.txt`, « Visualiser les cartes »,
     changer une impression, revenir, Forger.
  3. Au Terminé, les vignettes des pages s'affichent ; relever la pire
     saccade de l'interface pendant leur rendu.
  4. « Télécharger les PDF » télécharge les deux fichiers (recto-verso par
     défaut sur le web).
  5. Passer en préréglage desktop : la page desktop montre le même résultat.
     Revenir en mobile : le Terminé est toujours là.
  6. La console ne montre aucune erreur non gérée ; les requêtes vont
     seulement à l'origine locale et à Scryfall.

## Cible de convergence

### Architecture cible

- `lib/app/web_layout_switch.dart` : `WebLayoutSwitch({required Widget
  wide, required Widget narrow, double breakpoint = 720})`, un
  `LayoutBuilder` sans état.
- `lib/main.dart`, branche web : `home: WebLayoutSwitch(wide: …desktop…,
  narrow: MobileForgePage(...))`.
- `lib/features/forge/data/web/web_page_renderer.dart` : le rendu `dart:ui`.
- `ForgeCubit.downloadPdfs()`.

### Reliquats / dépréciations

- Aucun.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-1 | App | `lib/app/web_layout_switch.dart`, `lib/app/web_home.dart` | Nouveaux |
| AC-1, AC-2 | App | `lib/main.dart` | Branche web : `WebLayoutSwitch` |
| AC-2 | Présentation | `lib/features/forge/presentation/mobile/mobile_forge_page.dart` | Paramètre `isWeb` (défaut `kIsWeb`), transmis au Terminé avec `onDownloadPdf: cubit.downloadPdfs` |
| AC-3 | Présentation | `lib/features/forge/presentation/mobile/screens/mobile_done_screen.dart` | `isWeb`, `onDownloadPdf`, libellés et icône |
| AC-3 | Présentation | `lib/features/forge/presentation/mobile/mobile_formats.dart` | `downloadPdfLabel`, `downloadPdfsLabel` |
| AC-3 | Cubit | `lib/features/forge/presentation/cubit/forge_cubit.dart` | `downloadPdfs()` |
| AC-4 | Data web | `lib/features/forge/data/web/web_page_renderer.dart` | Nouveau |
| — | Docs | `agents/architecture/overview.md`, README (section web) | Mention du web étroit |
| — | Spec | `specs/active/EN-005-socle-web.md` | Hors scope « Navigateurs de téléphone » → renvoi vers FT-086 |

### API figée (P3)

```dart
// lib/app/web_layout_switch.dart
const double webNarrowBreakpoint = 720;

class WebLayoutSwitch extends StatelessWidget {
  const WebLayoutSwitch({
    super.key,
    required this.wide,
    required this.narrow,
    this.breakpoint = webNarrowBreakpoint,
  });
  final Widget wide;
  final Widget narrow;
  final double breakpoint; // largeur < breakpoint → narrow
}

// lib/app/web_home.dart — accueil web, extrait de main.dart pour être testé
Widget webHome(VirtualFiles files);
// = WebLayoutSwitch(
//     wide: DroppedFileScope(
//       resolve: webDropResolver(files),
//       child: ForgePage(thumbnailImage: webThumbnail(files)),
//     ),
//     narrow: MobileForgePage(
//       thumbnailImage: webThumbnail(files),
//       pageRenderer: WebPageRenderer(files),
//       isWeb: true,
//     ),
//   )

// lib/features/forge/data/web/web_page_renderer.dart
class WebPageRenderer implements PageRenderer {
  WebPageRenderer(this._files);
  @override
  Future<Uint8List> render(PrintPlan plan, int page, {required int widthPx});
  // PNG ; image absente → VirtualFileNotFound
}

// MobileForgePage : nouveau paramètre
final bool isWeb; // défaut kIsWeb ; transmis au Terminé

// MobileDoneScreen : nouveaux paramètres
final bool isWeb;                  // défaut kIsWeb
final VoidCallback onDownloadPdf;  // requis ; appelé à la place d'onSharePdf si isWeb

// mobile_formats.dart
const String downloadPdfLabel = 'Télécharger le PDF';
const String downloadPdfsLabel = 'Télécharger les PDF';

// ForgeCubit
Future<void> downloadPdfs(); // FileRevealer.reveal sur chaque PDF à pages, dans l'ordre
```

- Le bouton du Terminé garde la clé `MobileKeys.sharePdfButton` dans les deux
  cas : les tests existants de FT-046 la visent.
- `main.dart`, branche web : `home: webHome(web.files)`.

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé tel quel / étendu / aucun |
|-----------|-----------|--------------------------------------|
| Écrans mobiles | `MobileForgePage` (FT-044 à FT-050) | Tel quel, deux paramètres ajoutés |
| Vignettes injectées | `ThumbnailImage`, `webThumbnail` (EN-005 AC-7) | Tel quel |
| Téléchargement | `BrowserFileRevealer.reveal` (EN-005 AC-5) | Tel quel |
| « Télécharger » au lieu de « Révéler » | `revealLabel(isWeb)`, `SuccessBanner.isWeb` (EN-005 AC-8) | Étendu au Terminé mobile |
| Composition d'une page | `renderPageBytes` (`image_page_renderer.dart`) | Géométrie reprise, moteur de dessin `dart:ui` |

## Scénarios BDD de cadrage

### Couche présentation

```gherkin
Feature: WebLayoutSwitch

  Scenario: AC-1 - A narrow viewport shows the mobile screens
    Given a WebLayoutSwitch 400 px wide
    Then the narrow child is shown and the wide child is not

  Scenario: AC-1 - A wide viewport shows the desktop page
    Given a WebLayoutSwitch 1200 px wide
    Then the wide child is shown and the narrow child is not

  Scenario: AC-1 - The breakpoint itself is wide
    Given a WebLayoutSwitch exactly 720 px wide
    Then the wide child is shown

  Scenario: AC-1 - Resizing swaps the interface and keeps the cubit state
    Given the web home with a pasted decklist, 400 px wide
    When the viewport grows to 1200 px then shrinks to 400 px
    Then the desktop page, then the mobile Repos is shown
    And the decklist text is unchanged in both

Feature: MobileForgePage on the web

  Scenario: AC-2 - No way back to a home screen
    Given the web home 400 px wide
    Then the Repos top bar has no back chevron

  Scenario: AC-2 - The narrow page is wired for the web
    Given the web home 400 px wide and a design image in VirtualFiles
    Then MobileForgePage has isWeb true, no onHome and a WebPageRenderer
    And its thumbnail for the design's file: URL is the stored MemoryImage

Feature: MobileDoneScreen on the web

  Scenario: AC-3 - One PDF reads "Télécharger le PDF"
    Given a done state with one PDF of 3 pages and isWeb true
    Then the main button reads "Télécharger le PDF" with the download icon

  Scenario: AC-3 - Two PDFs read "Télécharger les PDF"
    Given a done state with a duplex PDF and a front-only PDF and isWeb true
    Then the main button reads "Télécharger les PDF"

  Scenario: AC-3 - The web button downloads, it does not share
    Given a done state with one PDF and isWeb true
    When the main button is tapped
    Then onDownloadPdf is called once and onSharePdf is not

  Scenario: AC-3 - Native mobile keeps "Partager"
    Given a done state with one PDF and isWeb false
    Then the main button reads "Partager le PDF"
    And tapping it calls onSharePdf

  Scenario: AC-3 - No page, no download
    Given a done state whose PDFs have 0 pages and isWeb true
    Then the main button is disabled
```

### Couche Cubit

```gherkin
Feature: ForgeCubit.downloadPdfs

  Scenario: AC-3 - Each PDF with pages is revealed, in order
    Given a result with a duplex PDF (2 pages) then a front PDF (5 pages)
    When downloadPdfs is called
    Then the revealer receives the duplex path, then the front path

  Scenario: AC-3 - Empty PDFs are skipped
    Given a result with a duplex PDF (0 pages) and a front PDF (4 pages)
    When downloadPdfs is called
    Then the revealer receives only the front path

  Scenario: AC-3 - Nothing to download
    Given no result
    When downloadPdfs is called
    Then the revealer is not called
```

### Couche data web

```gherkin
Feature: WebPageRenderer

  Scenario: AC-4 - Same layout as renderPageBytes
    Given a one-page plan with two cards, 3 mm of bleed and one upside-down slot
    And their PNG images in VirtualFiles
    When the page is rendered 300 px wide
    Then the PNG is 300 px wide with the paper ratio
    And the colour at the centre of each bleed tile, each card and an empty
      slot matches renderPageBytes on the same plan

  Scenario: AC-4 - A missing image fails the page
    Given a plan whose image is not in VirtualFiles
    When the page is rendered
    Then VirtualFileNotFound is thrown
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `web_layout_switch.dart`, `web_home.dart`, `main.dart` | Widget | `test/app/web_layout_test.dart` | AC-1 : seuil, 400 / 1200 / 720 / 719 px, accueil étroit et large, redimensionnement ; AC-2 : câblage de la page étroite (vignettes, rendu, `isWeb`, pas d'Accueil) |
| `mobile_done_screen.dart`, `mobile_formats.dart` | Widget | `test/features/forge/presentation/mobile/mobile_web_test.dart` | 5 scénarios AC-3 |
| `forge_cubit.dart` | Cubit | `test/features/forge/presentation/cubit/forge_cubit_download_test.dart` | 3 scénarios AC-3 + partageur jamais appelé |
| `web_page_renderer.dart` | Data (VM, `tester.runAsync`) | `test/features/forge/data/web/web_page_renderer_test.dart` | 2 scénarios AC-4 (13 points comparés à `renderPageBytes`, tolérance 8 par canal) + type |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| AC-1 | Choix de l'interface | WebLayoutSwitch (4) | — | `web_layout_switch.dart`, `main.dart` | `web_layout_test.dart` |
| AC-2 | Repos web étroit | MobileForgePage on the web (2) | — | `web_home.dart`, `mobile_forge_page.dart` | `web_layout_test.dart` |
| AC-3 | Terminé web étroit | MobileDoneScreen on the web (5) | downloadPdfs (3) | `mobile_done_screen.dart`, `mobile_formats.dart`, `forge_cubit.dart` | `mobile_web_test.dart`, `forge_cubit_download_test.dart` |
| AC-4 | — | WebPageRenderer (2) | — | `web_page_renderer.dart` | `web_page_renderer_test.dart` |
| AC-5 | — | — | Suites existantes | — | Sorties collées |
| AC-6 | Tous | — | — | — | Captures, saccade relevée, § Verdicts QA |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-12-08 | EN-005 : navigateurs de téléphone hors scope, interface desktop partout | Écrans mobiles sous 720 px, choix réévalué au redimensionnement | EN-005 Hors scope renvoie vers FT-086 |
| 2026-12-08 | Retour à la ligne de la rangée « Échelle · Modèle · Réglages… » | Écarté par l'utilisateur : la page desktop reste à l'étroit sur téléphone | — |
| 2026-12-08 | Feuille de partage du navigateur (Web Share API) au Terminé | Téléchargement, comme le reste du web (EN-005) | Libellés « Télécharger… » ; Web Share possible plus tard |
| 2026-12-08 | QA : `WebPageRenderer` laissait l'enregistrement ouvert si une image manquait | `endRecording()` et `dispose()` dans un `finally` | — |
| 2026-12-08 | `ImagePageRenderer` (`dart:io`, isolate) ou `renderPageBytes` sur le fil principal | Rendu `dart:ui` : décodage par le navigateur, pas de saccade de plusieurs secondes par page | Géométrie vérifiée contre `renderPageBytes` |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Le ZIP produit (sortie `zip` ou `both` réglée dans l'interface large) n'est pas proposé par le Terminé mobile | Défaut web `pdf` (FT-053) ; l'interface large le télécharge | FT web avec maquette (EN-005 Hors scope) | |
| Deux PDF : Chrome peut demander d'autoriser les téléchargements multiples | Essai AC-6 | À revoir si gênant (un seul PDF, ou Web Share) | |
| Une boîte de dialogue ou une feuille ouverte (Mes designs, impressions, options) reste par-dessus l'autre interface quand la largeur passe le seuil (rotation d'un téléphone, fenêtre redimensionnée) : ce sont des routes du `Navigator` | Constat QA ; elles restent utilisables, branchées sur le même `ForgeCubit` | Les fermer au changement d'interface si c'est gênant | |

## Validation finale / preuves

- [x] `dart format --set-exit-if-changed .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] `flutter build web --release --no-web-resources-cdn` et `flutter build macos`
- [x] Design canonique figé : `refs/mobile/proxyforge-mobile.html` (existant)
- [x] Essai réel (AC-6)
- [x] `agents/architecture/overview.md` (section Web, table des chantiers) et README
- [x] QA exécutée (GO, `19b7fcb`)

### Preuves P5 (2026-12-08, arbre de travail, en attente de QA)

- `dart format --set-exit-if-changed .` : 425 fichiers, 0 changé.
- `flutter analyze` : 111 infos, toutes `deprecated_member_use`
  (`package:flutter/material.dart`, SDK ; +2 = les imports des deux nouveaux
  fichiers de test), aucune erreur ni avertissement.
- `flutter test` : **+1390**, aucun échec (dont les 22 cas de FT-086 ; les
  tests existants de FT-046 sont passés sans modification).
- `flutter build web --release --no-web-resources-cdn` et
  `flutter build macos` (65,5 Mo) : OK.
- **Essai réel (AC-6)**, Chrome du panneau navigateur, préréglage mobile
  375 × 812, build release servi en local :
  1. Repos mobile affiché (marque + « proxyforge », pas de chevron) ;
     l'engrenage ouvre les Réglages plein écran (Deck / Installation), le
     retour les ferme.
  2. `deck-test.txt` saisi, « Visualiser les cartes » : 83 cartes uniques,
     100 au total, images affichées ; Clackbridge Troll passé en PELD 84s
     (« 1 carte modifiée ») ; « Forger 100 cartes » : écran En cours
     (étapes, 118 images téléchargées, construction du PDF).
  3. Terminé (≈ 48 s après le clic, papier A3 recto-verso réglé par
     l'utilisateur) : `decklist-recto-verso.pdf` (2 pages, 12 Mo) et
     `decklist-recto.pdf` (6 pages, 29 Mo), vignettes des 8 pages rendues.
     Rendu des vignettes : tâches longues de 80 à 121 ms ; pire saccade du
     run 306 ms (construction du PDF, comportement d'EN-005).
  4. « Télécharger les PDF » (icône téléchargement) : deux téléchargements,
     `decklist-recto-verso.pdf` puis `decklist-recto.pdf` (relevés en
     interceptant `HTMLAnchorElement.click` le temps de l'essai, page
     rechargée ensuite).
  5. Viewport passé à 1280 × 800 : page desktop, même résultat (deux PDF,
     « Télécharger ») ; retour à 375 × 812 : Terminé mobile intact.
  6. Hôtes contactés : `localhost:8772`, `api.scryfall.com` (9),
     `cards.scryfall.io` (129). Seul 404 : la recherche des langues de
     PELD 84s, réponse normale de Scryfall sans autre langue (FT-079).
     Console : aucune erreur de ce chargement (une erreur relevée vient d'un
     chargement antérieur).
- Remarque : le Repos mobile affiche « Impression en 745×1040 — l'upscale ×2
  à ×4 se fait sur proxyforge Desktop » ; texte du mobile, juste sur le web
  aussi. Non modifié.

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-12-08 | **GO** — 6/6 AC, essai réel conforme ; format 0 changé (427 fichiers) ; `flutter analyze` 111 infos, toutes `deprecated_member_use` du SDK ; `flutter test` +1401 (un premier passage : `process_upscale_runner_test` « AC-7 - Kill » en échec, test instable connu, fichier et SUT intouchés par la branche, vert seul et au passage suivant) ; Chrome +1 ; `flutter build web` et `flutter build macos` OK | Aucun ; constats corrigés (`19b7fcb`). Dettes au registre : ZIP non proposé par le Terminé mobile, téléchargements multiples, routes ouvertes au passage du seuil | `19b7fcb` |
| 2026-12-08 | **NEEDS_WORK** — 6/6 AC dans le code, essai réel conforme ; suite verte (+1390) | Bloquants hérités d'EN-005 (page blanche sans IndexedDB, échec de persistance des images choisies). Propres : `WebPageRenderer` ne termine pas l'enregistrement si une image manque (fuite CanvasKit) ; une boîte de dialogue ou une feuille ouverte reste par-dessus l'autre interface au passage du seuil (à consigner) | `b42c9fd` |

## Hors scope

- Accueil et impression thermique BLE sur le web.
- Web Share API, installation en PWA, mode hors ligne.
- Adapter la page desktop aux largeurs intermédiaires (retour à la ligne de
  la rangée « Échelle · Modèle · Réglages… »).
- Écrans web adaptés (upscale masqué, indicateur moteur) : FT web avec
  maquette, comme EN-005.
- Collage depuis le presse-papiers sous Firefox, qui ne permet pas à une page
  de lire le presse-papiers : le visiteur colle dans le champ.

## Artefacts temporaires

- Aucun : la maquette citée est celle de FT-044 (`refs/mobile/`).
