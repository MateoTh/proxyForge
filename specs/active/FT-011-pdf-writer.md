---
id: FT-011
title: "Écrivain PDF maison — PdfWriter, aplatissement PNG → JPEG en isolates, sorties ZIP / PDF / les deux, Terminé à deux fichiers"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-010, FT-007]
evolves: "FT-002 (contrat ForgeEvent, ForgeOutcome)"
created: 2026-09-08
updated: 2026-09-08
started: 2026-09-08
completed: 2026-09-08
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-011 : Écrivain PDF maison

## Contexte

FT-010 a livré le plan de mise en page pur (`PrintPlan` en mm). Ce chantier
l'écrit sur disque : un PDF imprimable, produit par Forger **à côté** du ZIP
Proxxied selon `ForgeSettings.output` (défaut « les deux »).

Décision utilisateur du 2026-09-08 : dépendance **`image` seule** (ajoutée ici,
`^4.9.2`), **pas** de package `pdf` — un PDF fait d'images JPEG, de traits et
d'un libellé tient en quelques centaines de lignes bien spécifiées et
s'écrit en flux. Mesures du 2026-09-08 (`image`, cette machine) : image brute
745 × 1040 → 0,23 s ; upscalée ×4 2980 × 4160 → 3,5 s sur un cœur, **0,85 s
effectif avec 4 isolates** ; JPEG q92 = 0,44 Mo (brute) / 2,9 Mo (×4). Un deck
de 60 cartes uniques upscalées ×4 se convertit en ~50 s, sous le temps de
l'upscale lui-même.

L'UI n'est **pas** redessinée ici (FT-012, maquette requise) : la progression
de conversion s'affiche dans le **détail** de l'étape « Construction du ZIP »
existante, et la bannière Terminé continue de montrer le ZIP ; le PDF est à
côté dans le dossier révélé.

## Objectif

`ForgeOrchestrator` produit, après l'upscale, le ZIP et/ou le PDF selon
`output` ; `NativePdfWriter` (données) écrit le PDF depuis un `PrintPlan` :
images aplaties sur leur couleur de fond perdu et encodées en JPEG q92, un
objet image par couple (chemin, couleur), rectangles de fond perdu, traits de
coupe, libellé « Verso » ; `ForgeCubit` passe à Terminé quand **toutes** les
sorties attendues sont arrivées et expose `ForgeOutcome.zip` / `.pdf`.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec | `specs/done/FT-011-pdf-writer.md` | Source de vérité |
| 2 | Décision produit | échange du 2026-09-08 (image seule, PDF maison, sortie réglable) | Intention |
| 3 | UX / maquette | `N/A` ici (FT-012) ; FT-002 pour l'écran existant | aucun nouvel état visuel |
| 4 | Ref de chantier | `refs/print-layout/proxxied-a3-anatomie.md` (structure du PDF Proxxied : DCTDecode, objets images partagés, Helvetica 12 pt) | |
| 4 | Norme | PDF 1.4 (ISO 32000-1) : `/XObject /Image /DCTDecode`, base-14 Helvetica, xref classique | |

## Référence design canonique / Contrat UI

`N/A` — aucun nouvel écran. Copy ajoutée dans un emplacement existant (détail
mono de l'étape 5) : `PDF · 12 / 60 images`. Bannière Terminé : inchangée
quand un ZIP existe ; **sans ZIP** (sortie PDF seule, non sélectionnable avant
FT-012) elle montre `<base>.pdf — N pages, X Mo` en attendant la maquette —
consigné en dette.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve |
|--------|--------------|--------|---------------------|--------|
| `OutputKind` | `both` | défaut | ZIP **puis** PDF (le ZIP est rapide, l'utilisateur le voit arriver) ; événements `ZipStarted, ZipCompleted, PdfStarted, PdfProgress×n, PdfCompleted` | AC-1 |
| `OutputKind` | `zip` | | aucun événement Pdf, `PdfWriter` jamais appelé | AC-1 |
| `OutputKind` | `pdf` | | aucun événement Zip, `ZipWriter` jamais appelé ; dernier événement `PdfCompleted` | AC-1 |
| PDF | chemin | `<outputDir>/<zipBaseName>.pdf` | à côté du ZIP, même base ; écrase | AC-1 |
| PDF | plan | `PrintPlanner.plan(entries, resolved, images, settings.print)` | mêmes images que le ZIP (upscalées ou brutes) | AC-1 |
| PDF | plan sans page (aucune carte avec image) | | **pas de fichier** ; `PdfCompleted(pageCount 0, bytes 0)` ; writer non appelé (un PDF vide n'imprime rien ; le ZIP vide existe par symétrie avec le script) | AC-1 |
| `PdfProgress` | `done`, `total` | | relayé depuis le writer : `total` = images uniques à convertir, `done` après chaque image écrite | AC-1, AC-4 |
| Échec | exception du writer (disque, image illisible) | | `Failed(OutputWriteFailed(path: pdfPath, reason))` — dur, comme le ZIP ; le ZIP déjà écrit reste sur disque | AC-1 |
| Annulation | pendant le PDF | | plus aucun événement ; le writer termine sa conversion en cours (pas de jeton d'annulation, comme le ZIP) — dette | AC-1 |
| Image source | PNG (RGBA ou RGB, 8 ou 16 bits) | | décodée, **aplatie sur `bleedColor`** (coins arrondis transparents → couleur de bordure), JPEG **q92** | AC-2 |
| Image source | JPEG | | **passée telle quelle** (pas de ré-encodage ; dimensions lues dans l'en-tête) — cas de l'image de dos choisie par l'utilisateur | AC-2 |
| Image source | illisible / absente | | `FormatException` / `FileSystemException` → échec du PDF, `.part` supprimé | AC-2, AC-3 |
| Conversion | exécution | `Isolate.run`, **4** en vol | dans l'ordre de première apparition, écriture séquentielle | AC-2 |
| Objet image | clé | `(imagePath, bleedColor)` | une seule occurrence par clé, référencée par chaque emplacement ; JPEG conservé en mémoire seulement le temps de l'écrire | AC-3 |
| Page | `MediaBox` | `[0 0 W H]` en pt = mm × 72 / 25.4, y renversé (`y_pdf = (pageHeight − y − h) × k`) | | AC-3 |
| Emplacement | `imagePath == null` | | rien n'est dessiné | AC-3 |
| Emplacement | fond perdu > 0 | | rectangle `tile` rempli de `bleedColor` (`rg … re f`) **sous** l'image `card` | AC-3 |
| Emplacement | fond perdu == 0 | | pas de rectangle | AC-3 |
| Trait | style | `0 G 0.25 w`, `m … l S` | | AC-3 |
| Libellé | `page.label != null` | Helvetica base-14 (`/Type1 /BaseFont /Helvetica`, pas de fonte embarquée), **9 pt**, centré sous la **première colonne** (aucun trait vertical n'y passe), à mi-hauteur de la marge basse | AC-3 |
| Fichier | écriture | en flux dans `<pdf>.part` puis renommage ; `xref` classique, `trailer`, `startxref`, `%%EOF` ; en-tête `%PDF-1.4` + ligne binaire | AC-3 |
| `ForgeOutcome` | forme | `zip: ZipOutcome?`, `pdf: PdfOutcome?` | l'un au moins non nul à Terminé ; `revealPath` = ZIP sinon PDF | AC-4, AC-5 |
| `ForgeCubit` | Terminé | quand toutes les sorties attendues (`settings.output` **au lancement**) sont arrivées | `ZipCompleted` seul ne termine plus si un PDF est attendu | AC-4 |
| `ForgeCubit` | étape 5 | `ZipStarted`/`PdfStarted` → active ; `PdfProgress` → détail `PDF · d / t images` ; dernière sortie → done | | AC-4 |
| Bannière Terminé | ZIP présent | | inchangée (nom, fichiers, poids, Révéler → ZIP) | AC-5 |
| Bannière Terminé | ZIP absent (PDF seul) | | `<base>.pdf — N pages, X Mo`, Révéler → PDF ; provisoire jusqu'à FT-012 | AC-5 |

## Persistance / offline

`N/A` — fichiers de sortie seulement.

## Critères d'acceptation

- [x] AC-1 Orchestrateur : `both` → `…, ZipStarted, ZipCompleted, PdfStarted, PdfProgress, PdfCompleted`, writer appelé avec `/out/deck.pdf` et un plan dont la grille vient de `settings.print` (défaut A3 → 6 × 3 paysage) et dont le premier emplacement pointe l'image upscalée ; `zip` → aucun événement Pdf ; `pdf` → aucun événement Zip et `ZipWriter` non appelé ; échec du writer → `Failed(OutputWriteFailed('/out/deck.pdf'))` ; aucune carte résolue → `PdfCompleted(pageCount 0, bytes 0)` sans appel au writer.
- [x] AC-2 Aplatissement : un PNG RGBA 4 × 4 au coin transparent devient un JPEG de mêmes dimensions dont le coin est la couleur de fond (noir → composantes < 40, blanc → > 215) et le centre reste rouge ; un JPEG est rendu octet pour octet ; un fichier non image lève `FormatException`.
- [x] AC-3 Writer : sur un plan de 2 pages (recto 3 emplacements, verso : un dos DFC, un dos par défaut JPEG, un vide) à 1 mm : fichier `%PDF-1.4` … `%%EOF`, 2 objets `/Type /Page`, autant d'objets `/Subtype /Image … /DCTDecode` que de couples (chemin, couleur) distincts, autant de `Do` et de `re f` que d'emplacements non vides, un seul `(Verso) Tj`, table `xref` dont chaque décalage tombe sur `N 0 obj` ; `onProgress` appelé `total` fois ; réécriture sur un fichier existant ; à 0 mm aucun `re f` ; image illisible → exception et pas de `.part` résiduel.
- [x] AC-4 Cubit : `both` → après `ZipCompleted` la phase reste `running` et l'étape 5 active ; `PdfProgress(3, 60)` → détail `PDF · 3 / 60 images` ; `PdfCompleted` → `done`, `outcome.zip` et `outcome.pdf` renseignés, étape 5 done ; réglage `zip` → `done` dès `ZipCompleted`, `outcome.pdf` nul.
- [x] AC-5 Bannière : avec ZIP, rendu identique (nom du ZIP, fichiers, poids) ; sans ZIP, nom du PDF et pages.
- [x] AC-6 Pureté : `domain/` sans `image`, `dart:io`, Flutter (garde) — `image` n'est importé que sous `data/pdf/`.

## Cible de convergence

### Architecture cible

```
lib/features/forge/
├── domain/
│   ├── models/pdf_result.dart            # PdfResult{path, pageCount, bytes}
│   ├── ports/pdf_writer.dart             # PdfWriter.write({pdfPath, plan, onProgress})
│   ├── pipeline/forge_event.dart         # + PdfStarted, PdfProgress, PdfCompleted
│   └── forge_orchestrator.dart           # + pdfWriter, printPlanner ; étape 5 = sorties selon output
├── data/pdf/
│   ├── jpeg_flattener.dart               # flattenToJpeg(path, rgb) en Isolate.run
│   ├── pdf_file.dart                     # objets, flux, xref, trailer (bas niveau, en flux)
│   └── native_pdf_writer.dart            # implements PdfWriter
├── presentation/
│   ├── cubit/forge_state.dart            # ForgeOutcome{zip, pdf}, ZipOutcome, PdfOutcome
│   ├── cubit/forge_cubit.dart            # sorties attendues, PdfProgress, Terminé
│   ├── formats.dart                      # pdfDetail
│   └── widgets/success_banner.dart       # lit outcome.zip ?? outcome.pdf
└── app/composition_root.dart             # NativePdfWriter
```

### Reliquats / dépréciations

- `ForgeOutcome(zipPath, fileCount, bytes)` remplacé par la forme à deux sorties (FT-002 évolué).

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1 | domaine | `forge_orchestrator.dart`, `pipeline/forge_event.dart`, `ports/pdf_writer.dart`, `models/pdf_result.dart` | étendre / créer |
| 2 | données | `data/pdf/jpeg_flattener.dart` | créer |
| 3 | données | `data/pdf/pdf_file.dart`, `data/pdf/native_pdf_writer.dart` | créer |
| 4 | présentation | `cubit/forge_state.dart`, `cubit/forge_cubit.dart`, `formats.dart` | étendre |
| 5 | présentation | `widgets/success_banner.dart`, `forge_page.dart` | adapter |
| 1 | app | `composition_root.dart`, `pubspec.yaml` (`image`) | câbler |

### Structure du PDF écrit

```
%PDF-1.4
%âãÏÓ
<images>   N 0 obj << /Type /XObject /Subtype /Image /Width w /Height h
                      /ColorSpace /DeviceRGB /BitsPerComponent 8
                      /Filter /DCTDecode /Length L >> stream … endstream endobj
<par page> C 0 obj << /Length L >> stream
             [fond perdu]  r g b rg  x y w h re f
             [image]       q  w 0 0 h x y cm  /ImN Do  Q
             [traits]      0 G 0.25 w  x1 y1 m x2 y2 l S …
             [libellé]     BT /F1 9 Tf x y Td (Verso) Tj ET
           endstream endobj
           P 0 obj << /Type /Page /Parent 2 0 R /MediaBox [0 0 W H]
                      /Resources << /XObject << /ImN N 0 R … >> /Font << /F1 3 0 R >> >>
                      /Contents C 0 R >> endobj
3 0 obj << /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>
2 0 obj << /Type /Pages /Kids [P 0 R …] /Count n >>
1 0 obj << /Type /Catalog /Pages 2 0 R >>
xref … trailer << /Size … /Root 1 0 R >> startxref … %%EOF
```

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Écriture atomique `.part` + renommage | `DiskImageCache` (FT-004) | même geste |
| Étape de sortie, `OutputWriteFailed`, chemin `<outputDir>/<base>.<ext>` | `ForgeOrchestrator` étape 5 ZIP (FT-007) | étendu (deux sorties) |
| Progression relayée en événements | `ResolveProgress` via `onProgress` (FT-003/FT-007) | même patron pour `PdfProgress` |
| Étape 5 du Cubit, `_step`, `_refreshCache` | `ForgeCubit` (FT-002/FT-007) | étendu |
| Structure PDF | PDF Proxxied mesuré (`refs/print-layout/`) : DCTDecode, objets images partagés, Helvetica | reprise |
| Script | `refs/proxyforge/proxyforge.py` | **aucun précédent** (pas de PDF dans le script) |

## Scénarios BDD de cadrage

```gherkin
Feature: Outputs
  Scenario: AC-1 - Both outputs, ZIP first
    Given the default settings (output both) and a resolved Bolt with an upscaled image
    When the run completes
    Then the events end with ZipStarted, ZipCompleted, PdfStarted, PdfProgress, PdfCompleted
    And the pdf writer received /out/deck.pdf and a 6×3 landscape A3 plan whose first slot is /work/upscaled/2ed-162.png
  Scenario: AC-1 - PDF only skips the ZIP
    Then no Zip event is emitted and the zip writer is never called
  Scenario: AC-1 - Writer failure fails the run
    Then the last event is Failed(OutputWriteFailed('/out/deck.pdf'))
  Scenario: AC-1 - Nothing to print
    Given every card is not found
    Then PdfCompleted(pageCount 0, bytes 0) and the writer is not called

Feature: Flatten
  Scenario: AC-2 - Transparent corners take the bleed colour
    Given a 4×4 RGBA PNG, red with a transparent top-left pixel
    Then flattened on black the corner is dark and the centre is red; on white the corner is light
  Scenario: AC-2 - JPEG passthrough
    Then the returned bytes are the source bytes

Feature: NativePdfWriter
  Scenario: AC-3 - Structure of a two-page duplex PDF
    Then 2 pages, one image object per (path, colour), one Do per filled slot, one (Verso) Tj, valid xref offsets

Feature: ForgeCubit outputs
  Scenario: AC-4 - Done only when every expected output arrived
    Given output both
    When ZipCompleted arrives Then phase is still running
    When PdfProgress(3, 60) arrives Then step 5 detail is "PDF · 3 / 60 images"
    When PdfCompleted arrives Then phase is done with zip and pdf outcomes
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `forge_orchestrator.dart` | domaine | `forge_orchestrator_test.dart` (+ `FakePdfWriter` dans `orchestrator_fakes.dart`) | AC-1 ×5 |
| `data/pdf/jpeg_flattener.dart` | données | `test/features/forge/data/pdf/jpeg_flattener_test.dart` | AC-2 ×3 |
| `data/pdf/native_pdf_writer.dart`, `pdf_file.dart` | données | `test/features/forge/data/pdf/native_pdf_writer_test.dart` | AC-3 ×3 |
| `forge_cubit.dart`, `forge_state.dart` | Cubit | `forge_cubit_test.dart` | AC-4 ×2 |
| `success_banner.dart` | widget | `forge_page_test.dart` | AC-5 ×2 |
| `domain/**` | garde | `domain_purity_test.dart` (+ `package:image/`) | AC-6 |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests | Code | Preuves |
|----|------------|---------------|-------|------|---------|
| 1 | — | Outputs ×4 | `forge_orchestrator_test` | orchestrateur, événements, port | QA GO |
| 2 | — | Flatten ×2 | `jpeg_flattener_test` | `jpeg_flattener.dart` | QA GO |
| 3 | — | Writer ×1 | `native_pdf_writer_test` | `pdf_file.dart`, `native_pdf_writer.dart` | QA GO |
| 4 | détail étape 5 | Cubit ×1 | `forge_cubit_test` | Cubit, state, formats | QA GO |
| 5 | bannière (FT-002) | — | `forge_page_test` | `success_banner.dart` | QA GO |
| 6 | — | garde | `domain_purity_test` | — | QA GO |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|------------------|------------------------|
| 2026-09-08 | FT-002 : `ZipCompleted` termine le run | Terminé quand toutes les sorties attendues sont arrivées ; `ForgeOutcome{zip, pdf}` | Cubit, state, bannière, tests FT-002 |
| 2026-09-08 | Mémoire : libellé centré en pied de page (Proxxied) | centré sous la **première colonne** : le centre de page peut tomber entre deux traits de coupe à 2 mm d'écart | writer |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Bannière Terminé sans ZIP (PDF seul) non maquettée | rendu provisoire `<base>.pdf — N pages, X Mo` ; état non atteignable avant FT-012 | FT-012 (écran Terminé à deux fichiers, maquette) | |
| Titre de l'étape 5 « Construction du ZIP » même en PDF seul | détail `PDF · d / t images` | FT-012 (copy figée par maquette) | |
| Annulation pendant le PDF : la conversion en cours va au bout | événements coupés par `_cancelled` | jeton d'annulation dans `PdfWriter.write` si gênant | |
| Fond perdu plat sous les cartes `borderless` | FT-010 AC-6 | extension des pixels de bord (`image` dispo) | |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design canonique figé ou `N/A`
- [x] QA exécutée (dont un PDF réel écrit depuis le cache Scryfall et rendu page par page)

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-08 | GO | aucun — 6/6 ACs, 208 tests verts (+13 : 5 orchestrateur, 3 aplatisseur, 3 writer, 3 Cubit ; bannière et garde étendues), build macOS vert, deux PDF réels rendus et relus par pypdf | `7d01b91` |

### Preuves collées

```
$ dart format .
Formatted 120 files (0 changed) in 0.32 seconds.
$ flutter analyze
No issues found! (ran in 3.4s)
$ flutter test
00:04 +208: All tests passed!
$ flutter build macos --debug
✓ Built build/macos/Build/Products/Debug/proxyforge.app
```

Run réel (script jetable `plans/pdf-writer/real_pdf.dart`, 22 cartes du cache
Scryfall dont 3 DFC, quantités 1–2 → 27 exemplaires, images brutes 745 × 1040) :

```
a3-duplex  : 6×3 landscape, 27 cartes, 4 pages, 9.5 Mo,  906 ms, progression 25/25
a4-simplex : 3×3 portrait,  27 cartes, 4 pages, 9.5 Mo,  828 ms, progression 25/25
pypdf      : 4 pages, MediaBox 1190.55 × 841.89 pt (A3 paysage), 25 objets image
             distincts pour 54 emplacements — lecture sans erreur
```

Rendu PDFKit des pages (vérifié à l'œil) : fond perdu noir de 1 mm entre les
tuiles, blanc autour de la carte déclarée `white` ; page verso = miroir **en
lignes** (bord long en paysage), dos des DFC sous leurs rectos, emplacements
sans dos laissés blancs, traits aux bords de carte dans les marges seulement,
« Verso » sous la première colonne ; A4 simple face : recto/verso adjacents, un
trait par frontière à 0 mm.

**Fait pour FT-012** : la conversion est loin d'être le goulot (0,9 s pour 25
images brutes ; ~50 s attendus pour 60 images upscalées ×4) — l'étape 5 peut
garder une progression simple.

## Hors scope

- **FT-012 — UI** : Réglages (sortie, papier, fond perdu, recto-verso, traits, image de dos, « N × M = K cartes par page »), écran Terminé à deux fichiers, étape 5 renommée ; **maquette requise**.
- Aperçu de la première page ; jeton d'annulation du writer ; PDF/A ; métadonnées (`/Info`).

## Artefacts temporaires

- `plans/pdf-writer/` : gitignored.
