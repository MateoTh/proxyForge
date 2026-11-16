---
id: FT-081
title: "Découpe Silhouette : planches aux repères Silhouette Card Maker (A4 / Letter, 4 × 2) ; aucun trait au verso des feuilles de cartes"
status: done
priority: medium
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-057, FT-058]
evolves: "FT-010, FT-013, FT-052 (repères Silhouette, hors scope jusqu'ici) ; FT-010 / FT-052 / FT-057 (traits au verso retirés)"
created: 2026-11-06
updated: 2026-11-16
started: 2026-11-06
completed: 2026-11-16
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-081 : Découpe Silhouette

## Contexte

L'utilisateur a acheté une **Silhouette Cameo 5 Alpha** pour découper ses
proxies à la machine (impression puis découpe guidée par repères). Le projet
open source [Silhouette Card Maker](https://github.com/Alan-Cha/silhouette-card-maker)
(SCM, MIT, Alan Cha) publie une **spécification destinée aux générateurs de
PDF tiers** (`SPECIFICATION.md`, cotes de référence dans
`assets/layouts.json`) et des **gabarits de découpe `.studio3`** prêts à
ouvrir dans Silhouette Studio.

Les `.studio3` sont un format fermé : SCM les produit en pilotant
l'interface de Silhouette Studio sous Windows (`dxf_to_studio3.py`,
pyautogui). Proxyforge ne peut donc pas les générer. Il produit **le PDF**
conforme à la spec SCM ; l'utilisateur ouvre le gabarit SCM correspondant.

Analyse de l'outil SCM (dépôt cloné le 2026-11-06, commit `0da09b7` du
2026-10-12) : utiliser SCM seul obligerait à exporter le ZIP, trier les
fichiers, lancer Python, et perdrait le recto-verso, les jetons, les cartes
double face, la couleur d'impression et la résolution native des images
(SCM rastérise à 300 ppi). Décision utilisateur du 2026-11-06 : intégrer la
mise en page dans proxyforge, garder SCM pour les gabarits.

Aujourd'hui, la grille A4 (3 × 3, tuiles jointives, marges 7,5 / 13,5 mm)
empiète sur la zone des repères Silhouette, et les repères d'angle FT-057
(traits jusqu'aux bords de la feuille) brouilleraient le capteur.

**Écart avec `proxyforge.py`** : aucun. Le script ne produit pas de PDF ;
la mise en page imprimable est propre au portage (FT-010).

## Objectif

Une troisième valeur de **Découpe**, « Silhouette », qui produit des
planches compatibles au millimètre avec les gabarits SCM `a4-standard-v5`
et `letter-standard-v6` : 8 cartes en 4 × 2 paysage, espacées de 1,25 mm,
centrées, 3 repères Silhouette au recto, nom du gabarit imprimé en marge,
sur desktop et mobile.

L'utilisateur imprime sur **A3** (moins cher) ; l'imprimeur coupe la feuille
en deux et ce sont les **deux A4** qui sont plastifiées puis découpées à la
machine. Sur A3 (et Tabloid), la feuille porte donc **deux mises en page
Silhouette A4 (Letter) empilées**, chacune avec ses repères et son texte,
et un repère de coupe au milieu pour l'imprimeur — le modèle des
demi-feuilles de FT-016.

**Aucun trait au verso d'une feuille de cartes, quelle que soit la
découpe** (décision utilisateur du 2026-11-06) : les options « Verso » et
« Les deux » de Traits de coupe disparaissent, les pages verso ne portent
plus ni traits de marge, ni traits aux cartes, ni repères d'angle FT-057, ni
amorces. Seule la **planche de calibrage** garde des traits au verso : c'est
là qu'on mesure le décalage recto / verso.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-081-decoupe-silhouette.md` | Source de vérité exécutable |
| 2 | Demande produit | Arbitrages utilisateur du 2026-11-06 (4 × 2 seul ; A4 + Letter ; desktop + mobile ; nom du gabarit imprimé + lien, aucun fichier tiers embarqué ; A3 / Tabloid = deux A4 / Letter empilées, coupées par l'imprimeur, amorces de 5 mm ; jamais de trait au verso d'une feuille de cartes, toutes découpes ; planche de calibrage toujours recto + verso) | Intention |
| 3 | Spécification SCM | `SPECIFICATION.md`, `assets/layouts.json`, `page_manager.py` (`generate_layout`, `generate_reg_mark`), `utilities.py` (`template_name`, `add_front_back_pages`) au commit `0da09b7` | Cotes : **le code prime sur le texte** quand ils divergent (voir § Variantes, carré) |
| 4 | UX / maquette | `refs/reglages-v2/maquette/proxyforge-reglages-v2.dc.html`, `refs/mobile/proxyforge-mobile.html` | Aucun écran nouveau (motif FT-058) |

## Référence design canonique (si UI)

Aucun écran nouveau : un segment de plus dans la rangée « Découpe » (FT-058)
et l'état grisé déjà utilisé (`_greyed`, FT-059 ; `Opacity` mobile, dos de
carte).

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Réglages · Deck · Impression | desktop | `refs/reglages-v2/maquette/proxyforge-reglages-v2.dc.html` | `ForgeSegmented<CutLayout>` à 3 valeurs, `Tooltip` par segment, `_greyed` sur Fond perdu / Traits de coupe / Traits aux cartes, `_Note` |
| Réglages mobile · IMPRESSION | mobile | `refs/mobile/proxyforge-mobile.html` | `MobileNavRow` + `showMobileOptionSheet` (3 options), `Opacity` + `IgnorePointer` sur Fond perdu / Traits aux cartes, note du groupe |

## Contrat UI / copy / responsive (si UI)

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|----------------------|-------|
| Desktop Découpe | Segments **« Massicot »** / **« Presse »** / **« Silhouette »** | Inchangé (après Fond perdu) | `ForgeSegmented`, `Tooltip` | — | Ordre = `CutLayout.values` |
| Desktop tooltip Silhouette | « Repères Silhouette, 4 × 2 par A4 ou Letter. La machine découpe avec le gabarit SCM. » | Survol du segment | `Tooltip` | — | Les deux autres tooltips inchangés |
| Desktop `gridIndication` | A4 / Letter : `4 × 2 → 8 cartes par feuille · paysage` ; A3 / Tabloid : `2 × (4 × 2) → 16 cartes par feuille · portrait` | Sous Découpe | `gridIndication(print)` | — | Formule existante (FT-016) |
| Desktop Traits de coupe | Segments **« Recto »** / **« Aucun »** (2 valeurs au lieu de 4) | Inchangé | `ForgeSegmented<CutMarks>` | — | Toutes découpes |
| Desktop rangées grisées | Fond perdu, Traits de coupe, Traits aux cartes grisées en Silhouette | Ordre inchangé | `_greyed` | — | Valeurs conservées, non modifiées |
| Desktop note du groupe (Massicot, Presse) | `<duplexPart> · <cutPart> · Repères d’angle au recto.` ; `<cutPart>` = « Recto : on découpe côté image. » ou « Aucun trait de coupe. » ; sans recto-verso : phrase existante | Dernière ligne du groupe | `printNote(print)` | — | `registrationMarksNote` devient « Repères d’angle au recto. » |
| Desktop note du groupe (Silhouette) | `<duplexPart> · Silhouette : repères au recto, gabarit <nom>.studio3 (Silhouette Card Maker), machine « Cameo 5 » dans Studio.` ; sans recto-verso : `Silhouette : repères au recto, gabarit <nom>.studio3 (Silhouette Card Maker), machine « Cameo 5 » dans Studio.` | Dernière ligne du groupe | `printNote(print)` | — | `<nom>` = `a4-standard-v5` ou `letter-standard-v6` ; remplace la partie traits et `registrationMarksNote` |
| Desktop note de lien | `Gabarits : github.com/Alan-Cha/silhouette-card-maker, dossier cutting_templates.` | Sous la note du groupe, en Silhouette seulement | `_Note` | — | Texte simple, pas de lien cliquable (aucune ouverture d'URL dans l'app) |
| Mobile Découpe | Feuille « Découpe », options Massicot / Presse / Silhouette ; valeur de la rangée = libellé | Inchangé | `MobileNavRow`, `SheetOption` | — | `MobileKeys.cutLayoutOption(silhouette)` |
| Mobile rangées grisées | Fond perdu, Traits aux cartes : `Opacity` 0,5 et `IgnorePointer` en Silhouette | Ordre inchangé | `MobileNavRow` | — | Même opacité que le bloc dos de carte |
| Mobile note du groupe | Tooltip Silhouette, puis `duplexNote`, puis la note de lien | Fin du groupe | note existante | — | Motif FT-058 |
| PDF, recto | A4 / Letter : `Gabarit Silhouette <nom>.studio3 · feuille <n>` ; A3 / Tabloid, une ligne par demi-feuille : `… · feuille <n> haut` et `… · feuille <n> bas` | Marge basse de chaque (demi-)feuille, centré | `PageText` | — | Helvetica 7 pt, noir ; `<n>` = rang de la feuille imprimée, à partir de 1 |
| Cubit | `setCutLayout` (existant) | — | `ForgeCubit` | desktop + mobile | Aucune règle croisée : tous les papiers acceptent Silhouette |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| Cameo / Cameo 5 Alpha (segment) | Toutes les Silhouette lisent ces repères ; la machine se choisit dans Studio | Silhouette |
| Print & cut, registration (UI) | Anglais, jargon | Repères |
| SCM (seul, sans nom complet) | Sigle opaque | Silhouette Card Maker (note) ; « gabarit SCM » toléré dans le tooltip, après le nom complet de la note |
| Plotter, traceur | Ne désigne pas l'usage | Silhouette |
| Verso, Les deux (Traits de coupe) | Option retirée | Recto, Aucun |
| Repères d’angle sur les deux faces | Faux depuis FT-081 | Repères d’angle au recto. |

## Invariants de cohérence (si UI)

- En Silhouette, les rangées grisées gardent leur valeur : revenir à Massicot
  ou Presse retrouve l'état d'avant.
- La grille annoncée (`gridIndication`) est celle que le PDF produit.
- Le nom de gabarit de la note du groupe est celui imprimé sur les rectos.
- Le groupe Impression reste entièrement grisé en sortie ZIP seule (FT-032).

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `PrintSettings` | `CutLayout` | `guillotine` | Inchangé | `print_planner_test` (existant) |
| `PrintSettings` | `CutLayout` | `press` | Inchangé | `print_planner_test` (existant) |
| `PrintSettings` | `CutLayout` | `silhouette` (nouveau) | Grille, repères et texte SCM (AC-1 à AC-6) | AC-1 à AC-6 |
| `PrintSettings` | `PaperSize` (Silhouette) | `a4` | Paysage 297 × 210, 4 × 2, gabarit `a4-standard-v5`, repère L de 9,4 mm | AC-1, AC-2 |
| `PrintSettings` | `PaperSize` (Silhouette) | `letter` | Paysage 279,4 × 215,9, 4 × 2, gabarit `letter-standard-v6`, repère L de 8,04 mm | AC-1, AC-2 |
| `PrintSettings` | `PaperSize` (Silhouette) | `a3`, `tabloid` | Feuille **portrait** = deux demi-feuilles A4 / Letter **paysage empilées** (`SheetSplit.horizontal`, FT-016), chacune mise en page Silhouette avec ses repères et son texte ; repère de coupe au milieu ; gabarit de la demi-feuille. L'A3 entier n'est jamais découpé à la machine | AC-1, AC-2, AC-3, AC-7 |
| `PrintSettings` | `Bleed` (Silhouette) | `none`, `mm1`, `mm2`, `mm3` | **Ignoré** : fond perdu fixe de 0,625 mm (moitié de l'écart SCM de 1,25 mm) ; la valeur réglée est conservée | AC-1 |
| `PrintSettings` | `CutMarks` | `front` | Traits au recto des feuilles de cartes (Massicot, Presse) ; recto seul en simple face | AC-11 |
| `PrintSettings` | `CutMarks` | `none` | Aucun trait de marge ni trait aux cartes ; repères d'angle FT-057 au recto conservés | AC-11 |
| `PrintSettings` | `CutMarks` | `back`, `both` | **Supprimées** de l'enum (décision du 2026-11-06). Un `settings.json` qui les contient est relu en `front` (règle `pick` : valeur inconnue → défaut) : les traits restent, au recto | AC-12 |
| `PrintSettings` | `CutMarks` (Silhouette) | `front`, `none` | **Ignoré** : aucun trait de marge ; la valeur réglée est conservée | AC-2 |
| `PrintSettings` | `CardMarks` (Silhouette) | `none`, `straight`, `rounded` | **Ignoré** : aucun trait aux cartes | AC-2 |
| `PrintSettings` | `Duplex` (Silhouette) | `off` | Toutes les pages sont des rectos : repères et texte sur chacune | AC-2, AC-3 |
| `PrintSettings` | `Duplex` (Silhouette) | `longEdge`, `shortEdge` | Miroir inchangé (FT-055 / FT-056 / FT-015), sur la feuille entière pour A3 / Tabloid (FT-016 : l'imprimante retourne la feuille d'un bloc) ; repères et texte sur les rectos seulement ; planches simple face de fin = rectos | AC-4 |
| `PageGrid` | `SheetSplit` (Silhouette) | `none` | A4 / Letter | AC-1 |
| `PageGrid` | `SheetSplit` (Silhouette) | `horizontal` | A3 / Tabloid : demi-feuilles empilées | AC-1, AC-7 |
| `PageGrid` | `SheetSplit` (Silhouette) | `vertical` | **Jamais produit** : une demi-feuille Silhouette est paysage, deux paysages ne tiennent que l'un sur l'autre | AC-1 |
| `PrintPage` | `PageSide` | `front` | Repères Silhouette + texte du gabarit | AC-2, AC-3 |
| `PrintPage` | `PageSide` | `back` (feuille de cartes) | **Aucun trait, toutes découpes** : ni traits de marge, ni traits aux cartes, ni repères FT-057, ni amorces, ni repères Silhouette ; étiquette « Verso » inchangée | AC-4, AC-11 |
| `PrintPage` | `PageSide` | `back` (planche de calibrage) | Traits conservés : repères FT-057 (Massicot, Presse), contours des cartes (Silhouette) | AC-6, AC-11 |
| Repères FT-057 | `registrationMarks` | — | **Absents** en Silhouette (traits jusqu'aux bords : brouillent le capteur) ; en Massicot / Presse, **au recto seulement** des feuilles de cartes, sur les deux faces de la planche de calibrage | AC-2, AC-11 |
| Repère de coupe du milieu | A3 / Tabloid (Silhouette) | — | Deux **amorces** de 5 mm sur la ligne de coupe, une à chaque bord de la feuille (x ∈ [0, 5] et [W − 5, W]), au lieu du trait plein de FT-016 : si la coupe de l'imprimeur dévie, un trait plein resterait en bord de l'A4, à 9,5 mm des repères, et risquerait de tromper le capteur. Les amorces s'arrêtent 4,5 mm avant le premier repère | AC-2 |
| Motif SCM | 3 repères | THREE | Seul motif produit : carré en haut à gauche, L en bas à gauche et en haut à droite | AC-2 |
| Motif SCM | 4 repères | FOUR | **Exclu** : la doc SCM recommande aux possesseurs de Cameo 5 Alpha de choisir la machine « Cameo 5 » dans Studio et de garder 3 repères (« most Cameo 5 Alpha users still prefer the old registration marks ») ; tous les gabarits SCM utilisent 3 repères | — |
| Variante SCM | `default` / `borderless` | `default` | Seule produite (repères à 10 mm) | AC-1 |
| Variante SCM | `borderless` (3 × 3) | — | **Exclue**, spec ultérieure | — |
| Carré SCM | position | code vs texte | Le texte de la spec SCM dit « centre à 10 mm du bord » ; le code (`generate_reg_mark`) pose le **coin** du carré de 5 mm à (10, 10) avec un contour de 1 mm. **Le code prime** : carré plein de 9,5 à 15,5 mm sur chaque axe | AC-2 |
| Planche de calibrage | `CutLayout` | `silhouette` | Recto : repères, texte, contours des cartes ; verso : contours des cartes (AC-6) | AC-6 |
| `OutputKind` | `zip` | — | Inchangé : pas de PDF, groupe grisé | (existant) |
| Plateforme | desktop / mobile | les deux | Même domaine ; mobile : option de la feuille Découpe | AC-8, AC-9 |

## Géométrie de référence (dérivée de SCM `0da09b7`)

Repère : mm, origine en haut à gauche de la page **paysage**, y vers le bas
(convention `PrintPlanner`). SCM est en y vers le haut et en pixels à
300 ppi ; ses arrondis au pixel (≤ 0,085 mm) sont absorbés par la tolérance
des tests (± 0,1 mm contre les valeurs SCM, exact contre les formules
ci-dessous).

**Grille** (`generate_layout`, `compute_card_positions`) : cartes 63 × 88
debout, écart de 1,25 mm (`CARD_DISTANCE`), bloc centré sur la page. Dans
`PageGrid` : `bleed = 0,625`, tuile = 64,25 × 89,25, tuiles jointives,
`origin = ((W − 4 × 64,25) / 2, (H − 2 × 89,25) / 2)`.

| Papier | Page W × H | origin (x, y) tuile | 1re carte (x, y) | Gabarit | L (`registration.length`) |
|--------|------------|---------------------|------------------|---------|---------------------------|
| A4 | 297 × 210 | (20, 15,75) | (20,625, 16,375) | `a4-standard-v5.studio3` | 9,4 |
| Letter | 279,4 × 215,9 | (11,2, 18,7) | (11,825, 19,325) | `letter-standard-v6.studio3` | 8,04 |

**Repères** (`generate_reg_mark`, motif THREE ; `inset` i = 10, épaisseur
e = 1, longueur L par papier). Traits matplotlib de 1 mm à extrémités
« projecting » : chaque branche est un rectangle plein noir.

| Repère | Rectangles pleins (x0, y0) → (x1, y1) |
|--------|----------------------------------------|
| Carré, haut gauche | (i − e/2, i − e/2) → (i + 5 + e/2, i + 5 + e/2) = (9,5, 9,5) → (15,5, 15,5) |
| L, bas gauche | horizontale (i − e/2, H − i − e/2) → (i + L, H − i + e/2) ; verticale (i − e/2, H − i − L) → (i + e/2, H − i + e/2) |
| L, haut droite | horizontale (W − i − L, i − e/2) → (W − i + e/2, i + e/2) ; verticale (W − i − e/2, i − e/2) → (W − i + e/2, i + L) |

Aucun repère en bas à droite (motif THREE).

**Demi-feuilles** (A3 / Tabloid) : feuille portrait, la demi-feuille du haut
occupe y ∈ [0, H/2], celle du bas y ∈ [H/2, H] (H/2 = hauteur de l'A4 /
Letter paysage). Chaque demi-feuille reprend exactement la grille, les
repères et le texte de son petit papier, décalés de 0 ou H/2 en y.

| Papier | Feuille W × H | Demi-feuille | Cartes | Gabarit de chaque moitié | Amorces du milieu |
|--------|---------------|--------------|--------|--------------------------|-------------------|
| A3 | 297 × 420 | A4 paysage 297 × 210 | 16 | `a4-standard-v5.studio3` | y = 210, x ∈ [0, 5] et [292, 297] |
| Tabloid | 279,4 × 431,8 | Letter paysage 279,4 × 215,9 | 16 | `letter-standard-v6.studio3` | y = 215,9, x ∈ [0, 5] et [274,4, 279,4] |

La précision de la coupe de l'imprimeur ne joue pas sur la découpe : la
machine se cale sur les repères, pas sur le bord du papier. Elle déplace
seulement les repères de quelques dixièmes par rapport au bord, ce que la
recherche des repères par Studio tolère (à confirmer par AC-10).

**Texte du gabarit** : ligne de base à `H − 7`, centré en `W / 2`,
Helvetica 7 pt. SCM le pose sur le petit côté opposé au carré ; proxyforge
le centre dans la marge basse (pas de texte tourné dans le writer). La
seule marque basse est le L de gauche, qui s'arrête à x = 19,4 (A4) : le
texte, centré à 148,5 mm et long d'environ 80 mm, en reste à plus de 85 mm.

## Persistance / offline (si applicable)

| Flux | Stockage | Succès | Échec | Notes |
|------|----------|--------|-------|-------|
| Réglage Découpe | `settings.json` (EN-004, `SettingsCodec`) | `cutLayout: "silhouette"` relu tel quel, quel que soit le papier | Valeur inconnue → défaut (règle `pick` existante) | Aucune combinaison invalide |

## Critères d'acceptation

- [x] AC-1 : `PrintPlanner.grid(paper, bleed, layout: silhouette)` rend, **quel que soit `bleed`**, `bleed = 0,625`, tuiles 64,25 × 89,25 jointives, cartes espacées de 1,25 mm : pour A4 et Letter, une grille paysage 4 × 2 à l'`origin` du tableau de géométrie (`SheetSplit.none`) ; pour A3 et Tabloid, une feuille portrait `SheetSplit.horizontal` de deux blocs 4 × 2 (16 cartes), chaque bloc à l'`origin` de son petit papier dans sa demi-feuille.
- [x] AC-2 : en Silhouette, chaque page recto porte les **5 rectangles pleins** des 3 repères (tableau de géométrie) **par (demi-)feuille** — 5 en A4 / Letter, 10 en A3 / Tabloid — dans un nouveau champ `PrintPage.registrationFills`. `cutMarks` ne contient que les 2 amorces du milieu en A3 / Tabloid, rien en A4 / Letter (ni traits de marge ni repères FT-057) ; `cornerMarks` et `cornerArcs` vides ; quels que soient `cutMarks`, `cardMarks` et `bleed`. Aucun rectangle de repère ne recouvre une tuile.
- [x] AC-3 : chaque page recto porte un `PageText` par (demi-)feuille, ligne de base à 7 mm du bas de la (demi-)feuille, centré, 7 pt : `Gabarit Silhouette <nom>.studio3 · feuille <n>` en A4 / Letter, `… · feuille <n> haut` et `… · feuille <n> bas` en A3 / Tabloid ; `<n>` = rang de la feuille imprimée (1, 2, …), `<nom>` = gabarit du petit papier.
- [x] AC-4 : recto-verso en Silhouette : pages verso miroir selon FT-055 / FT-056 (paysage bord long → lignes miroir, dos tournés de 180°), sans repère ni texte de gabarit, étiquette « Verso » inchangée ; sans image de dos, ordre et planches simple face de fin selon FT-015, ces dernières avec repères et texte.
- [x] AC-5 : `NativePdfWriter` peint chaque `registrationFills` en rectangle plein noir (`0 g … f`, isolé dans `q … Q`) et le texte du gabarit ; une page sans `registrationFills` est identique octet pour octet à avant.
- [x] AC-6 : `calibrationPlan` en Silhouette : 2 pages ; recto = repères + texte `Gabarit Silhouette <nom>.studio3 · calibrage` + contour de chaque carte (4 `CutSegment` par carte, sans doublon) ; verso = contours seulement, aux places miroir (même charnière qu'AC-4 ; recto-verso désactivé → charnière du bord long). A3 / Tabloid : par demi-feuille, `… · calibrage haut` / `… · calibrage bas`, amorces au recto seulement (recto 64 contours + 2 amorces, verso 64 contours).
- [x] AC-7 : A3 en recto-verso bord long (feuille portrait → charnière verticale, FT-055) : chaque dos reste dans la demi-feuille de son recto (colonnes miroir, lignes inchangées) ; codec : `silhouette` aller-retour sur A4 et sur A3 ; `setCutLayout(silhouette)` ne change aucun autre réglage.
- [x] AC-8 : desktop : segment « Silhouette » avec son tooltip ; en Silhouette, rangées Fond perdu, Traits de coupe, Traits aux cartes grisées (valeurs inchangées), `gridIndication` du contrat UI (A4 et A3), note du groupe et note de lien du contrat UI.
- [x] AC-9 : mobile : option « Silhouette » dans la feuille Découpe, rangées Fond perdu et Traits aux cartes à opacité 0,5 et inertes, note du groupe du contrat UI.
- [x] AC-11 : toutes découpes, feuilles de cartes : aucune page verso ne porte de `cutMarks`, `cornerMarks`, `cornerArcs` ni `registrationFills` ; en Massicot / Presse, les rectos portent les traits selon `CutMarks` (`front` / `none`) et les repères FT-057. La planche de calibrage Massicot / Presse garde les repères FT-057 sur ses deux pages, et ses traits de marge au recto selon `CutMarks`.
- [x] AC-12 : `CutMarks` n'a plus que `front` et `none` ; le codec relit `back` et `both` en `front` ; le segment desktop « Traits de coupe » affiche Recto / Aucun ; `printNote` et `cutMarksHelp` ne parlent plus du verso.
- [ ] AC-10 (essai réel, utilisateur ; reporté en dette à la clôture du 2026-11-16) : un PDF A3 Silhouette imprimé à 100 % puis coupé en deux par l'imprimeur donne deux A4 qui se découpent sur la Cameo 5 Alpha (machine « Cameo 5 » dans Studio) avec `a4-standard-v5.studio3` : lecture des repères réussie, coupe à moins de 0,5 mm du bord des cartes.

## Cible de convergence

### Architecture cible

- `CutLayout.silhouette` est une découpe comme les autres : le planificateur
  la porte de bout en bout ; les vues ne calculent rien.
- Les constantes SCM (écart, inset, épaisseur, longueurs, noms de gabarit)
  vivent ensemble dans le domaine (`silhouette_layout.dart`), avec la
  référence du commit SCM.

### Reliquats / dépréciations

- `PageText` et `PageSwatch` disent « aucun sur un tirage » : la doc de
  `PrintPage.texts` est corrigée (texte du gabarit en Silhouette).

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-1 à AC-6 | Domaine | `lib/features/forge/domain/models/print_settings.dart` | `CutLayout.silhouette` |
| AC-1 à AC-3 | Domaine | `lib/features/forge/domain/silhouette_layout.dart` | Nouveau : constantes SCM, `templateName(paper)`, `registrationFills(grid)` |
| AC-1 à AC-4, AC-6, AC-7 | Domaine | `lib/features/forge/domain/print_planner.dart` | `_silhouetteGrid` (bloc A4 / Letter, empilé en A3 / Tabloid comme `_pressGrid`) ; `plan` / `calibrationPlan` / `_page` : pas de traits ni FT-057 en Silhouette, amorces du milieu, repères et texte par demi-feuille sur les rectos |
| AC-2, AC-5 | Domaine | `lib/features/forge/domain/models/print_plan.dart` | `PrintPage.registrationFills` (`List<RectMm>`), `withSlots`, `props` ; doc `texts` |
| AC-5 | Data | `lib/features/forge/data/pdf/native_pdf_writer.dart` | Peinture des `registrationFills` |
| AC-11, AC-12 | Domaine | `lib/features/forge/domain/models/print_settings.dart` | `CutMarks` réduit à `front`, `none` ; `onBack` supprimé |
| AC-11 | Domaine | `lib/features/forge/domain/print_planner.dart` | `_duplex` : versos sans traits ; `_page` / `_withRegistration` : repères FT-057 au recto des feuilles de cartes ; `calibrationPlan` : repères FT-057 sur les deux pages |
| AC-8, AC-9, AC-12 | Présentation | `lib/features/forge/presentation/formats.dart` | Libellé, tooltip, `printNote`, note de lien, note mobile ; `cutMarksLabel`, `cutMarksHelp`, `registrationMarksNote` |
| AC-8 | Présentation | `lib/features/forge/presentation/widgets/settings_panel.dart` | `_greyed` des trois rangées, note de lien |
| AC-9 | Présentation | `lib/features/forge/presentation/mobile/screens/mobile_settings_screen.dart` | `Opacity` des deux rangées, note |

Vignettes (`image_page_renderer.dart`, FT-046) : **inchangées** ; elles ne
dessinent aucun trait aujourd'hui, elles ne dessinent pas non plus les
repères.

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Découpe à grille imposée | `print_planner.dart` `_pressGrid` / `_pressBlock` (FT-058, l. 184-230) | Étendu : grille 4 × 2 paysage fixe, centrée sur les deux axes ; A3 / Tabloid = deux blocs empilés, exactement comme `_pressGrid` |
| Demi-feuilles coupées par l'imprimeur | FT-016 (`SheetSplit.horizontal`, trait central de `_cutMarks` l. 913-919) | Étendu : trait central remplacé par deux amorces de 5 mm |
| Valeur de `CutLayout` dans l'UI | FT-058 (segment desktop, feuille mobile) | Tel quel |
| Rangée grisée selon un autre réglage | `settings_panel.dart` `_greyed` (FT-059, l. 322) ; mobile `Opacity` (l. 326) | Tel quel |
| Miroir recto-verso | `print_planner.dart` `_duplex` (FT-055 / FT-056 / FT-015) | Tel quel |
| Rectangle plein dans le PDF | `native_pdf_writer.dart` pastilles (FT-066, l. 213-229) | Étendu : noir, champ dédié |
| Texte sur page | `PageText` (FT-060) | Tel quel |
| Planche de calibrage | `calibrationPlan` (FT-057) | Étendu |
| Script de référence `proxyforge.py` | aucun (pas de PDF dans le script) | — |

## Scénarios BDD de cadrage

### Couche domaine

```gherkin
Feature: PrintPlanner — découpe Silhouette

  Scenario: AC-1 - Grille A4 Silhouette
    Given le papier A4, la découpe Silhouette et un fond perdu de 3 mm
    When je calcule la grille
    Then elle est paysage, 4 colonnes × 2 lignes, fond perdu 0,625 mm
    And la première tuile est en (20 ; 15,75), la première carte en (20,625 ; 16,375)
    And deux cartes voisines sont à 1,25 mm l'une de l'autre

  Scenario: AC-1 - Grille Letter Silhouette
    Given le papier Letter et la découpe Silhouette
    When je calcule la grille
    Then la première tuile est en (11,2 ; 18,7)

  Scenario: AC-1 - A3 = deux A4 empilées
    Given le papier A3 et la découpe Silhouette
    When je calcule la grille
    Then elle est portrait, coupée à l'horizontale, 4 colonnes × 4 lignes en deux blocs de 4 × 2
    And la première carte du bloc du bas est en (20,625 ; 226,375)

  Scenario: AC-2 - A3 : repères et amorces
    Given un deck de 16 cartes, A3, Silhouette, recto-verso désactivé
    When je planifie l'impression
    Then la page porte 10 rectangles de repère, ceux du bas décalés de 210 mm
    And ses seuls traits sont deux amorces en y = 210, x de 0 à 5 et de 292 à 297

  Scenario: AC-3 - A3 : un texte par demi-feuille
    Given un deck de 16 cartes, A3, Silhouette, recto-verso désactivé
    When je planifie l'impression
    Then la page porte « Gabarit Silhouette a4-standard-v5.studio3 · feuille 1 haut » et « … · feuille 1 bas »

  Scenario: AC-2 - Repères au recto, aucun trait
    Given un deck de 10 cartes, A4, Silhouette, traits « Recto », traits aux cartes « Arrondis », recto-verso désactivé
    When je planifie l'impression
    Then chaque page porte les 5 rectangles des repères A4
    And aucune page ne porte de trait de marge, de repère FT-057, de trait ou d'arc de coin
    And aucun rectangle de repère ne recouvre une tuile

  Scenario: AC-3 - Nom du gabarit
    Given un deck de 10 cartes, A4, Silhouette, recto-verso désactivé
    When je planifie l'impression
    Then la page 1 porte « Gabarit Silhouette a4-standard-v5.studio3 · feuille 1 »
    And la page 2 porte « … · feuille 2 »

  Scenario: AC-4 - Recto-verso bord long
    Given un deck de 8 cartes avec une image de dos, A4, Silhouette, bord long
    When je planifie l'impression
    Then la page verso n'a ni repère ni texte de gabarit et s'intitule « Verso »
    And le dos de la carte (c, r) est en (c, 1 − r), tourné de 180°

  Scenario: AC-7 - A3 recto-verso bord long
    Given un deck de 16 cartes avec une image de dos, A3, Silhouette, bord long
    When je planifie l'impression
    Then le dos de la carte (c, r) est en (3 − c, r), non tourné
    And chaque dos est dans la même demi-feuille que son recto

  Scenario: AC-6 - Planche de calibrage Silhouette
    Given A4 et la découpe Silhouette
    When je produis la planche de calibrage
    Then le recto porte les repères, « Gabarit Silhouette a4-standard-v5.studio3 · calibrage » et 32 segments de contour
    And le verso porte 32 segments de contour et aucun repère

Feature: PrintPlanner — aucun trait au verso

  Scenario Outline: AC-11 - Versos vierges
    Given un deck de 12 cartes avec une image de dos, A3, découpe <découpe>, traits « Recto », traits aux cartes « Droits », bord long
    When je planifie l'impression
    Then chaque page verso n'a ni trait de marge, ni trait ou arc de coin, ni repère
    And chaque page recto porte les traits de sa découpe et ses repères

    Examples:
      | découpe    |
      | Massicot   |
      | Presse     |
      | Silhouette |

  Scenario: AC-11 - La planche de calibrage garde ses repères au verso
    Given A4, Massicot, traits « Recto »
    When je produis la planche de calibrage
    Then le recto porte les traits de marge et les repères d'angle
    And le verso porte les repères d'angle et aucun trait de marge

  Scenario: AC-12 - Ancien réglage « Les deux »
    Given un fichier { cutMarks: "both" }
    When je le relis
    Then les traits de coupe sont « Recto »

Feature: NativePdfWriter — repères Silhouette

  Scenario: AC-5 - Rectangles pleins
    Given une page avec deux registrationFills
    When j'écris le PDF
    Then le flux de la page contient deux rectangles « re » suivis de « f », en noir, dans q … Q

  Scenario: AC-5 - Rien ne change sans repère
    Given une page sans registrationFills
    When j'écris le PDF
    Then les octets sont identiques à ceux produits avant FT-081

Feature: SettingsCodec — découpe Silhouette

  Scenario: AC-7 - Aller-retour
    Given des réglages A4 Silhouette
    When je les encode puis les relis
    Then la découpe est Silhouette

  Scenario: AC-7 - Aller-retour sur A3
    Given des réglages A3 Silhouette
    When je les encode puis les relis
    Then le papier est A3 et la découpe Silhouette
```

### Couche présentation

```gherkin
Feature: ForgeCubit — découpe Silhouette

  Scenario: AC-7 - Rien d'autre ne change
    Given le papier A3, un fond perdu de 2 mm et les traits « Aucun »
    When je choisis la découpe Silhouette
    Then un seul état est émis : découpe Silhouette, papier A3, fond perdu 2 mm, traits « Aucun »

Feature: Réglages desktop — Silhouette

  Scenario: AC-8 - Segment et rangées grisées
    Given les réglages en A4, Massicot
    When je touche le segment « Silhouette »
    Then la grille affichée est « 4 × 2 → 8 cartes par feuille · paysage »
    And Fond perdu, Traits de coupe et Traits aux cartes sont grisées
    And la note du groupe nomme « a4-standard-v5.studio3 » et la note de lien est visible

  Scenario: AC-8 - Retour à Massicot
    Given les réglages en Silhouette avec un fond perdu de 2 mm réglé avant
    When je touche « Massicot »
    Then le fond perdu affiché est 2 et les rangées ne sont plus grisées

Feature: Réglages mobile — Silhouette

  Scenario: AC-9 - Option et rangées inertes
    Given les réglages mobile en A4
    When j'ouvre Découpe et choisis « Silhouette »
    Then la rangée Découpe affiche « Silhouette »
    And Fond perdu et Traits aux cartes sont à opacité 0,5 et n'ouvrent pas de feuille
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `print_planner.dart`, `silhouette_layout.dart` | Domaine | `test/features/forge/domain/print_planner_silhouette_test.dart` | AC-1 (A4, Letter, A3, Tabloid, 4 fonds perdus), AC-2 (4 papiers, recouvrement, amorces), AC-3 (A4, A3), AC-4 (bord long, bord court, sans dos), AC-6 (A4, A3), AC-7 (A3 bord long) |
| `silhouette_layout.dart` | Domaine | idem | Valeurs SCM figées : noms de gabarit, longueurs 9,4 / 8,04, rectangles exacts |
| `native_pdf_writer.dart` | Data | `test/features/forge/data/pdf/native_pdf_writer_test.dart` | AC-5 (rectangles, non-régression octets) |
| `settings_codec.dart` (inchangé) | Domaine | `test/features/forge/domain/settings_codec_test.dart` | AC-7 (aller-retour A4 et A3), AC-12 (`back`, `both` → `front`) |
| `print_planner.dart` | Domaine | `test/features/forge/domain/print_planner_test.dart` | AC-11 : 3 découpes × recto-verso, calibrage ; **tests existants sur `CutMarks.back` / `both` réécrits** (pivot consigné) |
| `forge_cubit.dart` (inchangé) | Présentation | `test/features/forge/presentation/cubit/forge_cubit_test.dart` | AC-7 (un seul état émis, autres réglages intacts) |
| `formats.dart` | Présentation | `test/features/forge/presentation/formats_test.dart` | Libellé, tooltip, `printNote` (avec / sans recto-verso, A4 / Letter), `gridIndication` |
| `settings_panel.dart` | Présentation | `test/features/forge/presentation/forge_page_test.dart` | AC-8 (2 scénarios) |
| `mobile_settings_screen.dart` | Présentation | `test/features/forge/presentation/mobile/mobile_settings_test.dart` | AC-9 |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| AC-1 | `gridIndication` | Grille A4, Letter, A3 refusé | `print_planner_silhouette_test` | `print_planner.dart`, `silhouette_layout.dart` | `flutter test` vert (1114) |
| AC-2 | — | Repères au recto, aucun trait | idem | `print_planner.dart`, `print_plan.dart` | `flutter test` vert (1114) |
| AC-3 | PDF recto | Nom du gabarit | idem | `print_planner.dart` | `flutter test` vert (1114) |
| AC-4 | — | Recto-verso bord long | idem | `print_planner.dart` | `flutter test` vert (1114) |
| AC-5 | — | Rectangles pleins ; rien ne change | `native_pdf_writer_test` | `native_pdf_writer.dart` | `flutter test` vert (1114) |
| AC-6 | — | Planche de calibrage | `print_planner_silhouette_test` | `print_planner.dart` | `flutter test` vert (1114) |
| AC-7 | Cubit | A3 recto-verso bord long ; rien d'autre ne change ; aller-retour A4 / A3 | `print_planner_silhouette_test`, `forge_cubit_test`, `settings_codec_test` | `print_planner.dart` | `flutter test` vert (1114) |
| AC-8 | Desktop | Segment et rangées grisées ; retour à Massicot | `forge_page_test`, `formats_test` | `settings_panel.dart`, `formats.dart` | `flutter test` vert (1114) |
| AC-9 | Mobile | Option et rangées inertes | `mobile_settings_test` | `mobile_settings_screen.dart` | `flutter test` vert (1114) |
| AC-11 | — | Versos vierges ; calibrage | `print_planner_test`, `print_planner_silhouette_test` | `print_planner.dart` | `flutter test` vert (1114) |
| AC-12 | Desktop Traits de coupe | Ancien réglage « Les deux » | `settings_codec_test`, `formats_test`, `print_settings_test` | `print_settings.dart`, `formats.dart` | `flutter test` vert (1114) |
| AC-10 | — | — | essai réel | — | compte rendu utilisateur |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-11-06 | « Repères Silhouette » hors scope (FT-010 l. 334, FT-013 l. 123, FT-052 l. 305) | Planches compatibles SCM, 4 × 2, A4 / Letter (FT-081) | Ces specs restent en `done/` telles quelles ; celle-ci fait foi |
| 2026-11-06 | Utiliser SCM seul (export ZIP → `create_pdf.py`) | Mise en page dans proxyforge, gabarits SCM | § Contexte |
| 2026-11-06 | Traits au verso possibles (`CutMarks.back` / `both`, FT-010, FT-052) ; repères d'angle FT-057 « sur les deux faces » de toutes les pages | Jamais de trait au verso d'une feuille de cartes, toutes découpes ; repères FT-057 au recto, et sur les deux faces de la seule planche de calibrage | Variantes `CutMarks`, `PageSide` ; AC-11, AC-12 ; tests existants réécrits |
| 2026-11-06 | A3 / Tabloid exclus, Cubit qui bascule le papier ou la découpe | A3 / Tabloid = deux A4 / Letter Silhouette empilées (l'imprimeur coupe), aucune règle croisée | § Objectif, Variantes, Géométrie, AC-1 à AC-3, AC-7, AC-10 |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Conformité aux `.studio3` non vérifiable automatiquement (format fermé) | Cotes reprises du code SCM et figées par tests ; AC-10 essai réel | Spec suivante si l'essai révèle un écart | |
| AC-10 non attesté : essai réel sur la Cameo 5 Alpha (A3 coupé en deux, `a4-standard-v5.studio3`) | GO AC-1 à AC-9, AC-11, AC-12 ; PDF A3 réel vérifié en rendu | essai utilisateur ; écart éventuel → spec suivante | |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design canonique figé ou `N/A` (aucun écran nouveau, maquettes existantes citées)
- [x] QA exécutée (AC-10, essai réel sur la Cameo, reste à faire par l'utilisateur)

Preuves du 2026-11-09, HEAD `1a1c456` + overview d'architecture :

```text
$ dart format .
Formatted 357 files (0 changed) in 2.68 seconds.
$ flutter analyze
No issues found! (ran in 10.3s)
$ flutter test
00:36 +1114: All tests passed!
$ flutter test test/features/forge/domain/print_planner_silhouette_test.dart
00:00 +22: All tests passed!
```

- Suite : +1114 −0 sur ce passage. `AC-7 - Kill`
  (`process_upscale_runner_test`) a échoué sur un passage précédent et
  échoue aussi sans les changements de `lib/` (vérifié par `git stash`) :
  intermittent préexistant, comme dans les QA de FT-069 et FT-079.
- PDF réel (`plans/pdf-writer/real_pdf.dart`, cache Scryfall, A3
  Silhouette) rendu en PNG : carré en haut à gauche, L en bas à gauche et
  en haut à droite de chaque demi-feuille, amorces aux bords de la ligne de
  coupe, « Gabarit Silhouette a4-standard-v5.studio3 · feuille 1 haut / bas ».
- Écarts consignés : l'empreinte du PDF de référence FT-060
  (`color_pdf_test`) est relevée à nouveau, 7929 → 7633 octets : les 8
  repères d'angle FT-057 du verso disparaissent (8 traits de 37 octets),
  rien d'autre. Avec deux PDF (FT-054), la numérotation « feuille n » suit
  le tirage entier : le fichier `-recto` commence à la feuille qui suit la
  section recto-verso. Script jetable `plans/pdf-writer/real_pdf.dart`
  (gitignored) : la variante `CutMarks.both` remplacée par
  `a3-silhouette`.

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-11-09 | GO (AC-1 à AC-9, AC-11, AC-12) | AC-10 : essai réel sur la Cameo 5 Alpha avec `a4-standard-v5.studio3`, à faire par l'utilisateur ; spec laissée dans `active/` jusque-là | `1a1c456` |
| 2026-11-16 | **Clôture** sur décision utilisateur, AC-10 reporté en dette (essai réel à faire) | aucun ; la langue par carte (FT-080) enchaîne | `bf3b36f` |

## Hors scope

- Variante 3 × 3 « borderless » (9 cartes en A4, astuce du papier agrandi
  de 13 mm dans Studio) : spec ultérieure.
- Découpe d'une feuille A3 ou Tabloid entière à la machine (tapis 12 × 24,
  gabarit `a3-standard`) ; autres formats de cartes que 63 × 88.
- Motif à 4 repères de la Cameo 5 Alpha.
- Carte laissée vide près du repère bas gauche (`--skip` de SCM) ; correction
  de décalage du verso (`offset_pdf.py`) ; découpe côté verso.
- Gabarits `.studio3` embarqués ou copiés à côté du PDF ; ouverture d'URL
  depuis l'app.
- Repères dessinés dans les vignettes de l'Aperçu.

## Artefacts temporaires

- `refs/silhouette/` : non créé (aucun support de chantier).
- `plans/silhouette/` : gitignored, jamais source de vérité.
