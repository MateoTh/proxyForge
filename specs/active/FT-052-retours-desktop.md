---
id: FT-052
title: "Retours desktop : « Copier la decklist actualisée » à Terminé, et un seul trait de coupe, hors de la carte"
status: done
priority: medium
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-002, FT-012, FT-013, FT-049]
evolves: "FT-012 (bannière Terminé), FT-013 (traits de coin)"
created: 2026-09-12
updated: 2026-09-12
started: 2026-09-12
completed: 2026-09-12
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-052 : Retours desktop

## Contexte

Deux retours de l'utilisateur du 2026-09-12, sur la version **desktop** et
sur le **PDF** :

1. **Copie de la decklist actualisée.** FT-049 a ajouté sur mobile un bouton
   « Copier la decklist actualisée » (écran Terminé) : il met dans le
   presse-papiers la decklist d'entrée **réécrite** avec les impressions
   choisies à l'Aperçu (`rewriteDecklist`, FT-009). Le desktop n'a pas cette
   option : il écrit bien un `<base>.decklist.txt` à côté des sorties
   (FT-019), mais ce fichier est une **autre** liste (noms canoniques
   Scryfall, cartes résolues seulement, commentaires et sections perdus) et il
   faut aller le chercher dans le dossier de sortie.

2. **Traits de coupe doublés.** Capture d'écran de l'utilisateur (PDF généré,
   fond perdu 1 mm, cartes à bordure noire) : chaque trait de coin apparaît
   comme **deux filets blancs parallèles à égale distance du bord fini**,
   séparés par un vide. C'est le halo de FT-013 : le trait est tracé
   **centré** sur le bord de la carte, en blanc 0,75 pt puis en noir 0,25 pt
   par-dessus ; sur un fond perdu noir, le cœur noir se confond avec le fond
   et seules les deux joues blanches du halo restent visibles (0,25 pt
   chacune, centres à 0,5 pt d'écart). Conséquence : le filet **intérieur**
   mord sur le contenu de la carte, et la lame semble devoir passer entre les
   deux. Demande : **ne garder que le filet extérieur**.

Le point 2 est un défaut de **rendu**, pas de géométrie : l'emplacement et la
longueur des traits (2,5 mm le long des bords, FT-013) ne changent pas, seule
leur position **perpendiculaire** au bord change — le trait passe entièrement
dans le fond perdu, du bord fini vers l'extérieur.

## Objectif

- Desktop : un bouton « Copier la decklist actualisée » dans la bannière
  Terminé, même copy et même effet que le mobile.
- PDF : à chaque coin, **un seul** filet visible, entièrement **hors** du
  format fini — donc emporté par la coupe, quelle que soit la couleur de
  bordure.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-052-…` | Source de vérité exécutable |
| 2 | Demande produit | Retours utilisateur du 2026-09-12 (dont capture du PDF) | Intention |
| 3 | Précédent produit | FT-049 (bouton mobile), FT-013 (traits de coin) | Copy et géométrie déjà figées |
| 4 | UX / maquette | `refs/forge-ui/maquette/proxyforge.dc.html` planche 3 « Terminé » | Composants et tokens figés |

## Référence design canonique (si UI)

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Terminé — bannière de succès | 1100 × 760 | `refs/forge-ui/maquette/proxyforge.dc.html`, planche 3 (bannière `okbg` / `ok`, rangée de boutons à droite) | Un bouton **secondaire existant** de plus dans la rangée ; aucune dimension, couleur ni composant nouveau |

Le bouton n'existe pas dans la maquette desktop : il est **dérivé** d'un
composant figé (`ForgeSecondaryButton`, hauteur 36, padding 14, déjà utilisé
par « Nouvelle decklist ») et sa copy vient du contrat UI **déjà figé en
FT-049** pour le mobile. Aucun dessin nouveau.

Il occupe une **ligne à lui** dans la bannière plutôt que la rangée d'actions :
à trois boutons, la rangée déborde au format de la maquette (960 px), le cas
C2 (« Révéler dans le Finder ») en tête. Les rangées maquettées C1 / C2 / C3
sont donc inchangées et la bannière gagne 48 px de hauteur.

## Contrat UI / copy / responsive (si UI)

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|------------------------|-------|
| Terminé — bannière | « Copier la decklist actualisée » | **Ligne propre**, sous les rangées maquettées, bouton aligné à droite ; identique dans les trois cas C1 (ZIP + PDF), C2 (ZIP seul) et C3 (PDF seul), dont les rangées restent **intactes** | `ForgeSecondaryButton` (36 / 14) | — | Toujours actif : la decklist saisie existe dès qu'un run a abouti |
| Terminé — confirmation | « Decklist copiée » | `SnackBar` 2 s | `ScaffoldMessenger` de la page | — | Même copy et même durée que le mobile (FT-049) |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| « Copier la decklist » | Perd ce qui fait la valeur : les impressions **actualisées** à l'Aperçu | « Copier la decklist actualisée » |
| « Exporter la decklist » | Confusion avec le fichier `<base>.decklist.txt` de FT-019, qui est une autre liste | idem |

## Invariants de cohérence (si UI)

- La copy des deux plateformes vient d'**une seule** constante partagée
  (`formats.dart`) : elles ne peuvent plus diverger.
- Le texte copié est `state.input.text`, exactement ce que le mobile copie et
  ce que le champ decklist affiche — pas le fichier de FT-019.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `CutSegment` | `outward` | `null` | Trait **centré** sur sa ligne (traits de marge FT-010, trait central FT-016) | AC-4 |
| `CutSegment` | `outward` | normale unitaire | Trait décalé **du côté opposé à la carte** ; seul usage : les traits de coin | AC-3, AC-4 |
| Trait de coin | bord haut / bas | | `outward` = `(0, -1)` / `(0, 1)` | AC-3 |
| Trait de coin | bord gauche / droit | | `outward` = `(-1, 0)` / `(1, 0)` | AC-3 |
| `Bleed` | 0 mm | | Deux cartes contiguës partagent le segment : il reste **dédoublonné** (première occurrence, donc la normale de la carte rencontrée en premier) et déborde de 0,18 mm sur la voisine, que la coupe emporte | AC-3 |
| `BorderColor` | noire / sombre | fond perdu foncé | Le filet **blanc** est le trait visible | AC-4 |
| `BorderColor` | blanche | fond perdu clair | Le filet **noir** est le trait visible | AC-4 |
| Bannière Terminé | C1 / C2 / C3 | | Le bouton de copie est présent dans les trois cas | AC-1 |

## Persistance / offline (si applicable)

`N/A` — le presse-papiers est celui du système ; rien n'est écrit sur disque.

## Style des traits de coin (décision de rendu)

Repère : `d` = distance en points **vers l'extérieur** depuis le bord fini de
la carte, le long de la normale `outward`.

| Passe | Gris | Largeur | Décalage du segment | Bande couverte |
|-------|------|---------|---------------------|----------------|
| 1 | `1 G` (blanc) | 0,5 pt | +0,25 pt | `d ∈ [0 ; 0,5]` |
| 2 | `0 G` (noir) | 0,25 pt | +0,125 pt | `d ∈ [0 ; 0,25]` |

Les deux bandes ont donc leur **bord intérieur exactement sur le bord fini**.
Après la passe 2, il reste visible : du blanc sur `[0,25 ; 0,5]` et du noir
sur `[0 ; 0,25]`. Sur un fond perdu foncé, l'œil ne voit que le blanc ; sur un
fond perdu clair, que le noir. **Un seul filet de 0,25 pt (0,088 mm) dans les
deux cas, entièrement hors du format fini**, à moins de 0,18 mm du bord.

Les traits de marge (FT-010) ne changent pas : ils courent dans la marge de la
feuille, sur du papier blanc, en noir 0,25 pt centré sur le bord de carte.

## Critères d'acceptation

- [x] AC-1 Bannière Terminé : dans les trois cas (ZIP + PDF, ZIP seul, PDF seul), un bouton secondaire « Copier la decklist actualisée » occupe une ligne propre sous les rangées maquettées, aligné à droite sur « Nouvelle decklist » ; un clic met `state.input.text` dans le presse-papiers et affiche un `SnackBar` « Decklist copiée ».
- [x] AC-2 Le texte copié est la decklist **réécrite** : après un changement d'impression à l'Aperçu puis un run, le presse-papiers contient la ligne `(SET) numéro` actualisée (et non le `<base>.decklist.txt` de FT-019, inchangé).
- [x] AC-3 Planificateur : chaque trait de coin porte la normale extérieure de son bord (`(0,-1)` en haut, `(0,1)` en bas, `(-1,0)` à gauche, `(1,0)` à droite) ; les traits de marge et le trait central de demi-feuille gardent `outward == null` ; le nombre de traits et leurs extrémités sont **inchangés** (A4 1 mm, 4 cartes → 32 ; A4 0 mm, 3 cartes → 20).
- [x] AC-4 Writer : les traits de coin sont tracés en `1 G` / `0.500 w` décalés de 0,25 pt vers l'extérieur, puis en `0 G` / `0.250 w` décalés de 0,125 pt ; aucun tracé ne passe **sur** le bord fini ni à l'intérieur de la carte ; les traits de marge restent `0 G` / `0.250 w` sans décalage.
- [x] AC-5 PDF réel régénéré et rendu : à chaque coin, **un seul** filet, dans le fond perdu, du côté extérieur du bord fini.
- [x] AC-6 `dart format` sans diff, `flutter analyze` propre, `flutter test` vert.

## Cible de convergence

### Architecture cible

- `formats.dart` porte la copy partagée (`copyDecklistLabel`,
  `decklistCopiedLabel`) ; `mobile_formats.dart` ne la redéfinit plus.
- `CutSegment` porte une normale extérieure optionnelle ; le writer est le
  seul à savoir la convertir en décalage de points.

### Reliquats / dépréciations

- Aucun. `<base>.decklist.txt` (FT-019) reste écrit tel quel.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-1/2 | Présentation | `lib/features/forge/presentation/formats.dart` | Accueille `copyDecklistLabel` / `decklistCopiedLabel` |
| AC-1/2 | Présentation | `lib/features/forge/presentation/mobile/mobile_formats.dart` | Retire les deux constantes (déplacées) |
| AC-1/2 | Présentation mobile | `lib/features/forge/presentation/mobile/screens/mobile_done_screen.dart` | Importe la copy partagée |
| AC-1/2 | Présentation | `lib/features/forge/presentation/widgets/success_banner.dart` | Bouton + copie presse-papiers + `SnackBar` |
| AC-1 | Présentation | `lib/features/forge/presentation/forge_keys.dart` | `copyDecklist` |
| AC-1 | Présentation | `lib/features/forge/presentation/forge_page.dart` | Passe le texte à la bannière |
| AC-3 | Domaine | `lib/features/forge/domain/models/print_plan.dart` | `CutSegment.outward` |
| AC-3 | Domaine | `lib/features/forge/domain/print_planner.dart` | Normales des traits de coin |
| AC-4 | Data | `lib/features/forge/data/pdf/native_pdf_writer.dart` | Décalage et largeurs des passes |

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|------------------------------|----------------------------------------|
| Copie presse-papiers + confirmation | `mobile_done_screen.dart` `_copyDecklist` (FT-049) | Réutilisé tel quel (même appel, même copy) |
| Bouton secondaire de la bannière | `success_banner.dart` `_newDecklistButton` | Réutilisé tel quel |
| Réécriture de la decklist | `decklist_rewriter.dart` via `ForgeCubit.selectVariant` (FT-009) | Aucun changement : la source du texte existe déjà |
| Halo blanc puis cœur noir | `native_pdf_writer.dart` `_stroke` (FT-013) | Étendu d'un décalage perpendiculaire |

## Scénarios BDD de cadrage

### Couche présentation (desktop)

```gherkin
Feature: Terminé — copier la decklist actualisée

  Scenario: AC-1 - The banner offers the copy button in every outcome shape
    Given phase done with a ZIP and a PDF
    Then a secondary button "Copier la decklist actualisée" sits before "Nouvelle decklist"
    And the same button is there with a ZIP only, and with a PDF only

  Scenario: AC-1 - Copying confirms
    Given phase done
    When the user clicks "Copier la decklist actualisée"
    Then the clipboard holds the decklist text
    And a snack bar reads "Decklist copiée"

  Scenario: AC-2 - The copied text carries the printings picked in Aperçu
    Given a pasted decklist "1 Sol Ring"
    And the user picked the (C21) 263 printing in Aperçu
    When the run finishes and the user copies the decklist
    Then the clipboard holds "1 Sol Ring (C21) 263"
```

### Couche domaine

```gherkin
Feature: Traits de coupe — un seul filet, hors du format fini

  Scenario: AC-3 - Corner marks carry the outward normal of their edge
    Given an A4 plan with 1 mm bleed and 4 cards
    Then the 32 corner marks are unchanged in place and length
    And the mark along a card top edge points outward (0, -1)
    And the mark along a card right edge points outward (1, 0)

  Scenario: AC-3 - Margin marks stay centred
    Then every cut mark of the margins has no outward normal

  Scenario: AC-4 - The writer draws one line, outside the card
    Given a page with corner marks
    Then the white pass is 0.500 w offset 0.25 pt outward
    And the black pass is 0.250 w offset 0.125 pt outward
    And no stroke sits on the finished edge itself
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `success_banner.dart` | Widget | `test/features/forge/presentation/forge_page_test.dart` (groupe FT-052) | AC-1 ×3, AC-2 ×1 |
| `print_planner.dart`, `print_plan.dart` | Pur | `test/features/forge/domain/print_planner_test.dart` (groupe FT-052) | AC-3 ×2 |
| `native_pdf_writer.dart` | Pur | `test/features/forge/data/pdf/native_pdf_writer_test.dart` | AC-4 ×1 |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| AC-1 | Bannière | Terminé ×2 | `forge_page_test` | `success_banner.dart` | `flutter test` |
| AC-2 | — | Terminé ×1 | idem | `forge_page_test` | idem |
| AC-3 | — | Traits ×2 | `print_planner_test` | `print_planner.dart` | idem |
| AC-4 | — | Traits ×1 | `native_pdf_writer_test` | `native_pdf_writer.dart` | idem |
| AC-5 | — | — | — | — | PDF réel rendu |
| AC-6 | — | — | tous | — | `analyze`, `format` |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-09-12 | Bouton de copie dans la rangée d'actions de la bannière (entre le primaire et « Nouvelle decklist ») | Ligne propre sous les rangées maquettées : à trois boutons la rangée déborde à 960 px (cas C2) | Contrat UI, AC-1, tests |
| 2026-09-12 | FT-013 : trait de coin **centré** sur le bord fini (halo blanc 0,75 pt / cœur noir 0,25 pt) — deux filets visibles sur fond perdu foncé, dont un sur la carte | Trait entièrement **extérieur** au bord fini (blanc 0,5 pt décalé de 0,25 pt, noir 0,25 pt décalé de 0,125 pt) : un seul filet visible, dans la chute | AC-3, AC-4, writer, planificateur |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| À 0 mm de fond perdu, le filet déborde de 0,18 mm sur la carte voisine | La coupe passe exactement là ; à 0 mm, aucune chute n'existe par construction | Sans objet tant que le fond perdu reste réglable | — |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] PDF réel rendu
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-12 | **GO** | Aucun — 6/6 ACs, 497 tests verts (+4), analyze propre, PDF réels régénérés et rendus à 12×. Conséquence à connaître (voulue) : la bannière Terminé gagne une ligne (48 px), les rangées maquettées C1 / C2 / C3 sont intactes. | `d103e2e` |

```
$ dart format .
Formatted 217 files (0 changed) in 0.81 seconds.

$ flutter analyze
No issues found! (ran in 4.0s)

$ flutter test
00:10 +497: All tests passed!
```

PDF réels (`plans/pdf-writer/real_pdf.dart`, 27 cartes du cache) : `a3-both`
régénéré (A3 paysage, deux demi-feuilles de 3 × 3, fond perdu 1 mm) et rendu
par PDFKit à 12× sur deux zones.

- Jonction intérieure de quatre cartes à bordure noire : **un seul** filet
  blanc par coin, dans la gouttière, le long du bord fini — plus aucune paire
  de filets encadrant le bord, plus aucune encre sur l'image.
- Coin extérieur du bloc : les traits de marge noirs arrivent du bord de la
  feuille jusqu'au fond perdu, et le L blanc les prolonge, aligné à 0,09 mm
  près (le décalage de la passe blanche).

Suite : 493 → 497 tests (+2 bannière, +1 planificateur, +1 writer).

## Hors scope

- Longueur, couleur ou épaisseur des traits réglables ; repères Silhouette.
- Format Moxfield / Archidekt de la decklist copiée.
- Copie de la decklist depuis l'Aperçu (seule la bannière Terminé est visée).
- Questions ouvertes mobiles (repères de coupe dans les Réglages, nommage des
  dos, loupe, licences) : inchangées.

## Artefacts temporaires

- Capture d'écran du PDF fournie par l'utilisateur : non versionnée (le
  constat est retranscrit dans § Contexte).
