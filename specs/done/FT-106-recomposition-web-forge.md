---
id: FT-106
title: "Recomposition Forge, lot 8b — web : forge, résultat, réglages, Aperçu"
status: done
priority: high
assigned_to: "Matéo"
assigned_agent: "Claude"
depends_on: [FT-105]
evolves: "EN-005, FT-086, FT-088, FT-096, FT-097, FT-098, FT-100"
created: 2026-12-10
updated: 2026-12-10
started: 2026-12-10
completed: 2026-12-10
sdd_pipeline: proxyforge-sdd
---

# FT-106 — Recomposition Forge, lot 8b : forge, résultat et réglages web

## Contexte

C'est la seconde moitié du lot 8 (page `forge-7-web.dc.html`). FT-105 a
recomposé les accueils. Restent ces plans :
- **W5** : En cours ;
- **W6** : Terminé ;
- **W7** : Réglages, onglet « Ce navigateur ».

La note de la maquette ajoute : « L’écran “Changer les artworks” est celui
du desktop (page 3). »

Aujourd'hui, sur le web (≥ 720 px), En cours, Terminé et l'Aperçu gardent
l'ancienne mise en page : barre « Decklist collée », liste d'étapes, carte
du PDF au fond vert, Aperçu à l'ancienne. Le desktop a été recomposé par
FT-096 (En cours), FT-097 (Terminé), FT-098 (Aperçu) et FT-100 (Réglages).

La maquette dit : « Quatre étapes, sans upscale. Les traits orange de
l’accueil restent derrière la grille et les planches. À la fin, le PDF se
télécharge ; un rappel d’impression remplace “Révéler dans le Finder”. »
Pour les Réglages : « Deck et Rendu comme sur desktop (sans upscale) ;
l’onglet Installation devient “Ce navigateur” : pas de dossier de sortie,
images gardées le temps de la visite. »

## Décision de Matéo (2026-12-09)

« **ok pour fin de parcours** » : pas d'arrêt pour validation. Les
arbitrages sont présentés avec ceux de FT-104 et FT-105.

## Hiérarchie des sources

1. Décisions livrées (règle 2) :
   - le web n'a pas d'upscale (EN-005, FT-088 : pas d'avertissement
     d'upscale) ;
   - « Révéler » télécharge, « Ouvrir » ouvre un onglet (EN-005) ;
   - deux PDF (recto-verso scindé, FT-054) se téléchargent ensemble
     (`downloadPdfs`, FT-086) ;
   - la planche de calibrage (FT-057) ;
   - « À propos » et les licences (FT-036).
2. Maquette, plans W5 à W7, et la note sur l'Aperçu.
3. Les écrans desktop recomposés : `RunningView`, `DoneView`, `PreviewView`,
   `SettingsPanel`.
4. Comportements livrés pour tout état non dessiné (règle 1) : erreur
   bloquante du web, pause, deux PDF, avertissements dépliés.

## Périmètre

- **Dedans :**
  - `ForgePage` : sur le web, En cours, Terminé et l'Aperçu passent par
    les vues desktop ; les traits restent derrière en En cours et Terminé ;
  - `RunningView`, `DoneView`, `SettingsPanel` : une variante web
    (`isWeb`).
- **Cubit :** rien ne change.
- **Dehors :**
  - phase Erreur du web ;
  - écrans mobiles du web ;
  - deux fonctions nouvelles de la maquette (règle 3, specs à part) :
    « Télécharger en .txt » (W6) et « Rétablir les réglages par défaut »
    (W7).

## Contrat UI / copy / responsive

Fenêtre de 1280 × 800 ; barre et traits de FT-105.

### Cadre commun (W5, W6)

- Le contenu tient dans une colonne de 1000 au plus, centrée, marges 16 /
  20 / 28 (haut, côtés, bas).
- Les traits (`webStrokes`, FT-105) restent posés sous la barre et le
  contenu.

### W5 — En cours

Composition de `RunningView`, avec ces différences sur le web :
- pas de ligne de nom de fichier au-dessus du compteur ;
- compteur « 11 / 19 images », barre 6, puis les étapes, numérotées
  **par position** : 01 Lecture de la decklist, 02 Résolution Scryfall,
  03 Téléchargement, 04 Mise en page du PDF (pas de 05) ;
- détail du téléchargement en cours : « 11 / 19 images » ;
- sous les étapes, la note « Gardez cet onglet ouvert : tout se passe dans
  votre navigateur. » (clé `webRunNote`), `body` `fg3` ;
- « Annuler » en bas de la colonne ;
- à droite, la grille de cinq colonnes, comme sur desktop.

### W6 — Terminé

Composition de `DoneView`, avec ces différences sur le web :
- Les actions d'en-tête :
  - « Télécharger le PDF » (primaire, clé `revealAll`). Avec deux PDF :
    « Télécharger les PDF ». Elle appelle `downloadPdfs`.
  - « Ouvrir dans un onglet » (secondaire, clé `webOpenInTab`) ; elle
    appelle `openPdfAt(0)`.
  - « Nouvelle decklist ».
- Plus de « Révéler dans le Finder ».
- Ligne de l'artwork changé et « Copier la decklist », inchangées.
- Sous les planches, le rappel d'impression (clé `webPrintReminder`) :
  - fond `sf`, filet gauche 3 `fg3`, 42 au moins, marges 0 / 12 ;
  - « Imprimez à **100 %**, sans mise à l’échelle ; recto-verso sur le bord
    long. Premier tirage ? Imprimez d’abord la planche de calibrage
    (Réglages). »
  - Le segment recto-verso suit les réglages : « ; recto-verso sur le bord
    long », « ; recto-verso sur le bord court », ou rien (recto seul).
- Puis la barre des avertissements, inchangée (sans l'avertissement
  d'upscale, FT-088).

### W7 — Réglages, onglet « Ce navigateur »

Panneau desktop (480, en-tête 56, segmenté), avec ces différences sur le
web :
- Le troisième onglet s'appelle « Ce navigateur » (`installation`).
- **Deck** : comme sur desktop, sans la planche de calibrage (elle passe
  dans « Ce navigateur »).
- **Rendu** : comme sur desktop, sans le groupe « Upscale de
  l'illustration ».
- **Ce navigateur**, de haut en bas, séparés par des filets :
  1. « Images » (titre). Puis une ligne : « Gardées le temps de la
     visite » (`body`) au-dessus de « 19 images · 14 Mo » (`caption`
     `fg3`), et « Vider le cache » à droite.
  2. « Réglages » (titre), puis « Vos réglages et vos designs perso sont
     gardés dans ce navigateur. Rien n’est envoyé ailleurs : seul Scryfall
     est contacté. » (`body` `fg3`).
  3. « Sur le web » (titre), puis « Pas d’upscale ni de dossier de
     sortie : les cartes sont imprimées en 745 × 1040 et le PDF se
     télécharge. L’upscale ×2 à ×4 se fait sur proxyforge Desktop. »
  4. « Planche de calibrage » et sa note (FT-057).
  5. « À propos » et « Licences » (FT-036, règle 2).
- Plus de « Dossier de sortie », ni de « Moteur d’upscale », ni du chemin
  du cache.

### Aperçu sur le web

`PreviewView` (FT-098), comme sur desktop. Le panneau des impressions se
pose au-dessus de son pied.

### Copy figée

| Clé / fonction | Texte |
|---|---|
| `webRunNote` | `Gardez cet onglet ouvert : tout se passe dans votre navigateur.` |
| `webDownloadPdfLabel(1)` / `(2)` | `Télécharger le PDF` / `Télécharger les PDF` |
| `webOpenInTabLabel` | `Ouvrir dans un onglet` |
| `webPrintReminderLead` + `webPrintReminderStrong` | `Imprimez à ` + `100 %` |
| `webPrintReminderTail(Duplex.longEdge)` | `, sans mise à l’échelle ; recto-verso sur le bord long. Premier tirage ? Imprimez d’abord la planche de calibrage (Réglages).` |
| `webPrintReminderTail(Duplex.off)` | `, sans mise à l’échelle. Premier tirage ? Imprimez d’abord la planche de calibrage (Réglages).` |
| `webBrowserTabLabel` | `Ce navigateur` |
| `webImagesTitle`, `webImagesKept` | `Images`, `Gardées le temps de la visite` |
| `webCacheLine(19, 14000000)` | `19 images · ` + `formatBytes(14000000)` |
| `webSettingsKeptTitle`, `webSettingsKept` | `Réglages`, `Vos réglages et vos designs perso sont gardés dans ce navigateur. Rien n’est envoyé ailleurs : seul Scryfall est contacté.` |
| `webOnWebTitle`, `webOnWebNote` | `Sur le web`, `Pas d’upscale ni de dossier de sortie : les cartes sont imprimées en 745 × 1040 et le PDF se télécharge. L’upscale ×2 à ×4 se fait sur proxyforge Desktop.` |

### Copy interdite (web)

« Decklist collée » (barre de résumé), « 5 » ou « 05 » comme numéro
d'étape, « Upscale », « Révéler », « Ouvrir le PDF », « Copier la decklist
actualisée », « Installation », « Dossier de sortie », « Moteur
d’upscale ».

## Invariants de cohérence

- Le desktop ne change pas : mêmes écrans, mêmes textes, même numérotation.
- Les clés restent : `runCounter`, `runBar`, `runLeft`, `runStep(step)`,
  `cancelButton`, `revealAll`, `newDecklist`, `copyDecklist`,
  `doneWarningsBar`, `settingsTab(tab)`, `calibrationButton`.
- Nouvelles clés : `webRunNote`, `webOpenInTab`, `webPrintReminder`.
- L'orange ne sert qu'à « Télécharger le PDF », à l'étape en cours, à la
  barre et aux traits.

## Critères d'acceptation

- [x] AC-1 W5 :
      - `RunningView` dans la colonne de 1000 centrée ;
      - pas de nom de fichier ; compteur « 11 / 19 images » ;
      - étapes 01 à 04, détail « 11 / 19 images » ;
      - note de l'onglet, « Annuler » ;
      - traits présents.
- [x] AC-2 W6 :
      - `DoneView` centrée, « Terminé », « 3 planches » ;
      - « Télécharger le PDF » appelle le téléchargement, « Ouvrir dans un
        onglet » ouvre le PDF ;
      - plus de « Révéler » ;
      - rappel d'impression selon le recto-verso ;
      - deux PDF : « Télécharger les PDF » ;
      - traits présents.
- [x] AC-3 W7 :
      - onglets « Deck », « Rendu », « Ce navigateur » ;
      - « Ce navigateur » : images et cache, réglages gardés, « Sur le
        web », calibrage, « À propos » ;
      - ni dossier de sortie ni moteur ;
      - Deck sans calibrage, Rendu sans upscale de l'illustration ;
      - desktop inchangé (« Installation »).
- [x] AC-4 Aperçu web : `PreviewView`.
- [x] AC-5 Non-régressions :
      - erreur bloquante du web ;
      - « Réglages » ouverts depuis En cours, Terminé et l'Aperçu (FT-089) ;
      - écrans desktop En cours, Terminé, Aperçu et Réglages.
- [x] AC-6 Garde-fous et captures : W5 à W7 et l'Aperçu web, sombre et
      clair, dans `refs/maquette/qa/ft106/`.
- [x] AC-7 Qualité : format, analyse au niveau de base sans avertissement,
      suite verte (hors « Kill »), builds macOS debug et web.

## Cible de convergence

Les captures de `tool/qa/ft105_web_captures_test.dart`, avec
`OUT=refs/maquette/qa/ft106`, sont comparées aux plans. Écarts tolérés :
les images du banc, et les éléments gardés par la règle 2.

## Arbitrages de l'agent (validés par Matéo le 2026-12-10, « Non, clôture tout »)

1. **« Télécharger en .txt »** (W6) non fait : c'est une fonction nouvelle
   (règle 3), à proposer en spec à part. « Copier la decklist » reste.
2. **« Rétablir les réglages par défaut »** (W7) non fait, pour la même
   raison ; la section « Réglages » garde son texte, sans bouton.
3. **Planche de calibrage** déplacée de Deck vers « Ce navigateur » sur le
   web, comme W7. Elle n'est pas dessinée deux fois.
4. **« À propos » et « Licences »** gardés en bas de « Ce navigateur »
   (règle 2, attributions légales) ; W7 ne les dessine pas.
5. **Upscale de l'illustration** retiré du Rendu web, plutôt que grisé.
6. **Deux PDF** : « Télécharger les PDF » les télécharge tous ; « Ouvrir
   dans un onglet » ouvre le premier.
7. **Détail du téléchargement** sur le web : « 11 / 19 images », comme W5,
   au lieu des images en cache du desktop.
8. **Aperçu web** = Aperçu desktop (note de la maquette), à la place de
   l'ancienne mise en page web.

## Preuve du rouge (P3, 2026-12-10)

`test/features/forge/presentation/web/web_forge_test.dart` (1 test de copy,
10 d'écran) ne compile pas : `dart analyze` signale 40 erreurs (la copy
`webRunNote`, `webDownloadPdfLabel`, `webOpenInTabLabel`,
`webPrintReminder*`, `webBrowserTabLabel`, `webImages*`, `webCacheLine`,
`webSettingsKept*`, `webOnWeb*`, et les clés `webRunNote`, `webOpenInTab`,
`webPrintReminder`).

## Journal de pivot

| Date | Écart | Raison |
|---|---|---|
| 2026-12-10 | En-tête de Terminé web en `Wrap` : les trois boutons passent sous le titre faute de place. Le desktop garde sa ligne. | À 960 de large, la ligne débordait de 94 px. |
| 2026-12-10 | `SuccessBanner`, `StepList` et `RunSummaryBar` retirées, avec l'ancienne mise en page web de `_content`. | Plus utilisées nulle part. Leurs tests sont retirés : FT-012 C3, FT-054 AC-5 ×2, FT-052 AC-1, EN-005 AC-8 ×2. Ces comportements sont couverts par `done_view_test` et `web_forge_test`. |
| 2026-12-10 | La barre « design introuvable » s'affiche aussi sur le web : le test FT-099 « Web keeps Forger utilisera » est inversé. | L'Aperçu web est celui du desktop (note de la maquette, arbitrage 8). |
| 2026-12-10 | Test de la règle de l'orange (FT-091 AC-6) : `StepList` remplacée par `RunStepRow`. Couleurs alignées sur FT-096 : chargeur `prt`, étape à venir `fg3`, cercle `bd`. | Le widget testé n'existe plus. |
| 2026-12-10 | Tests resynchronisés : FT-096 AC-8, FT-097 AC-8, FT-098 AC-1/AC-9, FT-095 AC-5/AC-6, EN-005 « tout télécharger », FT-088 AC-2. | Le web passe par les vues desktop. |
| 2026-12-10 | Analyse : 144 au lieu de 146. | Deux `deprecated_member_use` partis avec les fichiers retirés. |
| 2026-12-10 | « Decklist collée » reste dans la barre de l'Aperçu web : l'interdiction ne vaut que pour En cours et Terminé. | C'est le libellé de l'Aperçu desktop, que le web reprend (arbitrage 8). |
| 2026-12-10 | Ligne « Terminé » à sa largeur. | Vu sur la capture W6 : les boutons passaient sous le titre alors que la place suffisait. |

## Validation finale / preuves (QA, 2026-12-10)

- `web_forge_test.dart` : 10 tests verts (AC-1 à AC-4).
- Tests resynchronisés, verts : FT-088, FT-091 AC-6, FT-095, FT-096, FT-097,
  FT-098, FT-099 et EN-005.
- Suite : 1727 verts, 1 échec, la dette connue « AC-7 - Kill ».
- Format sans changement.
- Analyse : 145 avertissements, tous `deprecated_member_use` : 144 dans
  `lib` et `test`, plus le banc ; aucun nouvel avertissement d'un autre type.
- Builds : web et macOS debug, OK.
- Captures : `tool/qa/ft106_web_captures_test.dart` produit 12 captures dans
  `refs/maquette/qa/ft106/`, sombre et clair :
  - W5 En cours ;
  - W6 Terminé ;
  - W7 Réglages, onglets Deck, Rendu et Ce navigateur ;
  - Aperçu web.
- Comparaison avec la maquette : même structure et mêmes textes. Écarts :
  - les images du banc ;
  - « 15 Mo » au lieu de « 14 Mo » : valeur de la donnée du banc ;
  - « À propos » en bas de « Ce navigateur » (arbitrage 4) ;
  - pas de « Télécharger en .txt » ni de « Rétablir les réglages par
    défaut » (arbitrages 1 et 2).
- Reste à vérifier dans un vrai navigateur, sur le site publié :
  - le téléchargement ;
  - l'onglet ouvert.
