---
id: FT-077
title: "Mes designs : image perso d'une carte, bibliothèque proposée d'un deck à l'autre"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-008, FT-009, FT-045, FT-064, FT-065]
evolves: "FT-009 (bande des impressions), FT-065 (répartition : un groupe peut porter un design), FT-045 (feuille mobile)"
created: 2026-11-03
updated: 2026-11-04
started: 2026-11-03
completed: 2026-11-04
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-077 : Mes designs — image perso d'une carte et bibliothèque

## Contexte

Demande utilisateur du 2026-11-03 : imprimer **ses propres designs** (alter,
art alternatif) à la place des impressions Scryfall, **sans réimporter
l'image à chaque deck** : une illustration posée sur une carte est proposée
ensuite, dans tout autre deck, parmi les impressions Scryfall de cette carte.

Maquette Claude Design du 2026-11-03 rangée dans `refs/designs-perso/`
(prompts `refs/proxyforge/PROMPT-CLAUDE-DESIGN-designs-perso.md` puis
`…-designs-perso-v2.md`). Arbitrages utilisateur du même jour :

- **Approche 1** (tout depuis l'Aperçu) ; l'approche 2 n'est pas retenue.
- Un design est rattaché à **la carte** (`oracleId` : toutes impressions,
  toutes langues), **proposé** dans la bande, jamais appliqué tout seul.
- Recto perso sans verso perso : la 2ᵉ face reste celle de l'impression
  Scryfall de la ligne.
- Suffixe de decklist `[perso: <nom>]` ; **desktop et mobile**.

**Découpage** : ce chantier couvre l'image perso d'une carte **existante**
(planches A1–A6, C, D2, mobile, composants). Les **cartes inventées**
(B1–B3 : `2 Dragon de Mateo [perso]`, tuile « Carte perso », ligne
introuvable → « Utiliser mon image ») et le bloc **Résolution de l'accueil**
(B2, D1) forment **FT-078**, qui réutilisera la bibliothèque et le stockage
posés ici.

Écart avec le script Python : aucun (pas d'Aperçu ni d'image locale dans le
script).

## Objectif

1. Domaine pur : bibliothèque de designs (modèle, index, recherche par carte,
   nom unique), suffixe `[perso: nom]` lu par le parseur et écrit par les
   réécritures, cadrage 63:88 (calcul du rectangle, résolution utile).
2. Données : stockage des designs hors cache (`<support>/designs/`), image
   cadrée enregistrée à l'import ; images de faces substituées dans le
   pipeline (upscale compris sur desktop, pas de mélange d'illustration).
3. Cubit : importer (choisir / déposer → cadrer → enregistrer et appliquer à
   n), appliquer un design proposé, revenir à Scryfall, renommer, remplacer,
   supprimer ; répartition mixte perso / Scryfall (FT-065).
4. UI desktop et mobile : tuile « Importer » et designs proposés dans la
   bande, dialogue (feuille) de cadrage, étiquette « Perso » dans la grille,
   indicateur de designs disponibles, dialogue « Mes designs », dépôt de
   fichiers (desktop), image manquante.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-077-mes-designs.md` | Source de vérité exécutable |
| 2 | Demande produit | échanges du 2026-11-03 | Arbitrages ci-dessus |
| 3 | UX / maquette | `refs/designs-perso/maquette/proxyforge-designs-perso.dc.html` | Approche 1 ; planches A1–A6, C, D2, mobile, composants |
| 4 | Précédents | FT-009, FT-045, FT-064, FT-065, FT-012 (dos perso : `pickImage`), FT-070 (JSON dans le dossier de support) | Composants et ports réutilisés |

## Référence design canonique

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Bande : tuile Importer, dépôt sur le panneau | desktop | A1a/A1b, F « Tuile Importer », « Zone de dépôt » | Tuile, états repos / survol avec fichier |
| Dépôt sur une tuile de grille | desktop | A1b, F « Zone de dépôt » | État « Déposer pour … » |
| Cadrage | desktop | A2 (paysage, image petite, double face), F « Cadre de cadrage » | Dialogue complet |
| Après application | desktop | A1-après, A5 | Étiquette Perso, « Revenir à Scryfall », message |
| Répartition mixte | desktop | A3 | Groupe perso + groupe Scryfall |
| Designs proposés d'un deck à l'autre | desktop | A4, A5, A6, F' | Ordre de la bande, séparateur, indicateur de grille |
| Bibliothèque « Mes designs » | desktop | C (vide, remplie, menu, confirmation) | Dialogue depuis l'en-tête |
| Image manquante (Aperçu) | desktop | D2 | Tuile et pied |
| Mobile | mobile | E (feuille avec Importer, choix Photos / Fichiers / Mes designs, cadrage au doigt), A4 dans la feuille | Feuilles et grille |

Hors de ce chantier : planches de l'approche 2, B1–B3 et D1 (→ FT-078).

## Contrat UI / copy / responsive

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|----------------------|-------|
| Bande des impressions | Tuile 1 : « **Importer une image** » / « **PNG ou JPEG, ou déposez-la ici** » | Importer → designs de la carte (plus récent d'abord) → séparateur vertical 1 `bd` → impressions Scryfall (ordre FT-065 inchangé) | `HorizontalStrip`, `PrintingTile` | mobile : « **Importer** » / « **Photos ou fichiers** » | Tuile Importer en pointillé `bd`, mêmes dimensions qu'une vignette |
| Tuile de design | étiquette « **Perso** » (`prbg`/`prt`, bas-gauche, place du cadre spécial) ; dessous : nom 13 `fg1`, dimensions mono 12 `fg4` (`1200 × 900`) | — | `PrintingTile` | — | Badge « Sélectionnée » et `×n` comme une impression ; infobulle « **Appliquer à 4 exemplaires** » (copy FT-065) |
| Dépôt sur le panneau | « **Déposez l'image : elle devient une impression de Lightning Bolt** » / « **PNG ou JPEG · cadrage à l'étape suivante si besoin** » | recouvre la bande | `DropTarget` | desktop seul | — |
| Dépôt sur une tuile | « **Déposer pour Lightning Bolt** » | sur la tuile | — | desktop seul | Ouvre le cadrage pour ce groupe, compteur = qté du groupe |
| Cadrage | titre « **Cadrer l'image** », sous-titre `bolt-alter.png · 1200 × 900` mono ; légendes « **Coupe — bord de la carte, 63 × 88 mm** », « **Marge de sécurité — gardez-y le texte** », « **Glisser pour déplacer · molette pour zoomer** » ; « **Zoom** » − % + ; « **Ajuster** » ; colonne « **Pour** » carte + code ; « **Nom dans Mes designs** » (champ) ; statut ; boutons « **Annuler** » · « **Enregistrer et appliquer à 4** » (n < N ou n = N : chiffre = n) | image à gauche, colonne à droite | `ForgeSecondaryButton` | mobile : feuille plein écran, « **Pincez pour zoomer · glissez pour déplacer** », bouton « **Utiliser** » | Cadre fixe 63:88, trait plein = coupe, pointillé = marge 3 mm, hors cadre assombri (`scrim`) |
| Statut du cadrage (correct) | « **Paysage recadré en 63:88 : 644 × 900 px utiles, environ 260 ppp.** » (+ desktop « **L'upscale ×2 fera le reste.** » quand l'upscale est actif) ; image déjà 63:88 : « **Déjà au format 63:88, 1000 ppp : rien à cadrer.** » | — | — | — | Icône `ok` |
| Statut du cadrage (petite) | « **Image petite : 500 × 700 px, environ 200 ppp. Conseillé : 744 × 1039 px (300 ppp) ou plus.** » + desktop « **L'upscale compense en partie ; vous pouvez l'utiliser quand même.** » / mobile « **Sans upscale sur mobile, elle sera floue à l'impression.** » | — | — | — | Icône `wa` ; jamais bloquant |
| Cadrage, double face | onglets « **Recto** » · « **Verso** » ; verso vide : « **Déposez le verso de Delver of Secrets** », « **Choisir un fichier…** », « **Facultatif. Sans verso perso, la 2ᵉ face reste celle de ISD 51 (Insectile Aberration).** » | — | — | — | — |
| Grille | tuile perso : à la place du code, « **Perso** » + nom du design (`Perso · Bolt alter`) | — | `CardTile` | mobile idem | Point `pr` « modifiée » conservé |
| Indicateur de designs | icône Mes designs + nombre mono après le code (`M11 149 ▣ 2`) ; infobulle « **2 designs perso pour cette carte — ouvrez-la pour les voir** » (singulier : « **1 design perso pour cette carte — ouvrez-la pour le voir** ») | — | — | mobile : sans infobulle | Absent si 0 design ou si un design est appliqué au groupe |
| En-tête du panneau | « **Revenir à Scryfall** » + code mono (`M11 149`) quand le groupe ouvert porte un design | à droite du compteur | `ForgeSecondaryButton` h 32 | mobile : sous la rangée « Appliquer à » | Remet l'impression de la ligne aux n exemplaires visés |
| Message | « **Bolt alter appliquée à 4 exemplaires · ajoutée à Mes designs** » (import) ; « **Bolt alter appliquée à 4 exemplaires** » (design proposé) + « **Annuler** » | bandeau FT-065 | `UndoBanner` | — | 6 s |
| En-tête de l'Aperçu | bouton « **Mes designs** » + nombre mono | à droite du nom de decklist | — | mobile : icône dans la barre | Ouvre le dialogue (desktop) / la feuille (mobile) |
| Dialogue Mes designs | titre « **Mes designs** » ; zone « **Déposez des images ici** » ; groupe « **Images de cartes** » (par carte : nom de carte, puis lignes) ; ligne : vignette, nom, méta (dimensions), usage « **Dans ce deck · ×4** » / « **Pas dans ce deck** », menu « **Renommer** » · « **Remplacer l'image…** » · « **Supprimer** » ; vide : « **Aucun design pour l'instant** » / « **Ouvrez une carte de l'Aperçu et choisissez « Importer une image ». Les images importées restent ici pour tous vos decks.** » | — | — | mobile : feuille | Le groupe « Cartes inventées » apparaît avec FT-078 |
| Suppression | « **Supprimer « Bolt alter » ?** » / « **Elle sert à 4 exemplaires de Lightning Bolt dans ce deck. Ils reviendront à l'impression Scryfall 2X2 117. L'image sera retirée de Mes designs pour tous les decks.** » · « **Annuler** » · « **Supprimer** » (`er`) | — | — | — | Sans usage dans le deck : pas de 2ᵉ phrase |
| Messages d'erreur | fichier refusé : « **Image illisible : choisissez un fichier PNG ou JPEG.** » ; écriture impossible : « **Impossible d'enregistrer l'image dans Mes designs.** » | bandeau FT-065 sans « Annuler » | `UndoBanner` | — | Copy hors maquette, fixée le 2026-11-04 |
| Importer (mobile) | feuille d'action : titre « **Image pour Lightning Bolt · PNG ou JPEG** », « **Photothèque** » · « **Choisir un fichier** » · « **Mes designs** » · « **Annuler** » | — | — | mobile seul | Photothèque = sélecteur d'images ; fichier = navigateur de fichiers |
| Image manquante | tuile : « **Image manquante** » / « **Déposez-la ici ou ouvrez la carte** » ; pied : « **1 image manquante — Forger utilisera 2X2 117** » | — | `CardTile` | mobile : tuile seule | Forger reste possible |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| Custom / Upload | anglicisme | Perso / Importer |
| Proxy (pour un design) | « Proxy » est un dos de carte (FT-030) | design, image |
| Dos | réservé au dos de carte | Verso pour la 2ᵉ face |
| Bibliothèque (titre) | le nom produit est « Mes designs » | Mes designs |

### Invariants de cohérence

- Sans aucun design en bibliothèque, l'Aperçu se comporte exactement comme
  aujourd'hui, à la tuile « Importer » près (tests FT-009 / FT-065 verts).
- Un design n'est **jamais** appliqué sans clic : charger une decklist sans
  `[perso: …]` ne change aucune ligne.
- Une image de design ne vit jamais sous le dossier de cache (« Vider le
  cache » ne la supprime pas).
- Les jetons (section Jetons) n'ont ni tuile Importer ni designs.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| Suffixe de ligne | `[perso: <nom>]` | parmi d'autres tags (`[Land]`, `*F*`), toute position dans la queue | capté (`DeckEntry.design`), retiré du nom ; nom comparé sans casse, espaces réduits | AC-1 |
| Suffixe | `[perso]` sans nom | | **réservé FT-078** ; ici ignoré comme un tag ordinaire | AC-1 |
| Suffixe | `[Perso: X]`, `[perso:X]` | casse, espace | équivalents | AC-1 |
| Suffixe | deux `[perso: …]` sur une ligne | | le dernier gagne | AC-1 |
| Ligne | `[perso: X]` sans `(SET) numéro` | `4 Lightning Bolt [perso: X]` | résolue par nom comme aujourd'hui, le design s'applique | AC-1, AC-4 |
| Ligne | section Jetons ou ligne paire `//` | | suffixe ignoré (jamais de design) | AC-1 |
| Design | nom | unique dans la bibliothèque, sans casse ; vide interdit ; `]` interdit | à l'import, défaut = nom du fichier sans extension, suffixé ` 2`, ` 3`… s'il est pris | AC-2 |
| Design | rattachement | `oracleId` + nom de carte (affichage) | proposé pour toute ligne de même `oracleId` | AC-2, AC-6 |
| Design | faces | recto obligatoire, verso facultatif | carte simple : verso ignoré ; DFC sans verso perso → 2ᵉ face Scryfall de la ligne | AC-4 |
| Résolution d'une ligne `[perso: X]` | X présent et même `oracleId` | | faces = images du design | AC-4 |
| | X absent de la bibliothèque | | **image manquante** : faces Scryfall de la ligne, signalée (D2) | AC-4, AC-8 |
| | X présent mais autre `oracleId` | | traité comme absent (image manquante) | AC-4 |
| Clé de groupe | groupe portant un design | | `CardKey('perso-<designId>')` ; `set`/`number` = impression de la ligne (verso, retour Scryfall) | AC-5 |
| Fusion (FT-065) | deux groupes, même design | | fusionnent (impression du groupe cible gardée) | AC-5 |
| Fusion | même impression, l'un perso l'autre non | | ne fusionnent pas | AC-5 |
| Image importée | format | PNG, JPEG | autre extension / illisible : refus avec message, rien d'enregistré | AC-3 |
| Image importée | rapport | 63:88 à ±0,5 % | pas de cadrage proposé par défaut (statut « rien à cadrer ») | AC-3 |
| Image importée | rapport | autre | cadre initial : plus grand 63:88 centré | AC-3 |
| Résolution utile | largeur px du cadre / (63 / 25,4) | < 600 px de large (≈ 240 ppp) | avertissement « Image petite » (qui conseille 744 × 1039, 300 ppp), jamais bloquant ; 644 px (260 ppp) = correct | AC-3 |
| Pipeline | upscale | desktop, moteur prêt | les faces perso sont upscalées comme les autres | AC-4 |
| Pipeline | mélange d'illustration (FT-063) | | jamais pour une face perso | AC-4 |
| ZIP | nom de fichier | design appliqué | qualificatif ` (perso <nom>)` toujours ajouté : `Lightning Bolt (perso Bolt alter) [1].png` | AC-4 |
| Decklist exportée | `printedDecklist` | groupe perso | `4 Lightning Bolt (2X2) 117 [perso: Bolt alter]` | AC-4 |
| Carte modifiée | composition `{clé → qté}` | | un design appliqué compte comme une modification | AC-5 |

## Persistance / offline

| Flux | Stockage | Succès | Échec | Notes |
|------|----------|--------|-------|-------|
| Index | `<support>/designs/index.json` (`.part` puis renommage, précédent FT-070) | liste `{id, name, oracleId, cardName, createdAt, front, back?}` | absent / illisible → bibliothèque vide, aucune erreur ; une entrée dont le fichier manque est ignorée | `<support>` = `getApplicationSupportDirectory()` |
| Images | `<support>/designs/<id>-front.png`, `<id>-back.png` (PNG du cadrage, pleine résolution du rectangle, sans rééchantillonnage) | — | écriture impossible → message « **Impossible d'enregistrer l'image dans Mes designs.** », rien n'est appliqué | `id` aléatoire stable ; « Remplacer l'image » change l'`id` des fichiers (contenu nouveau) |
| Cache d'upscale | clé de face `perso-<id>` | réutilisé tant que l'image ne change pas | — | Remplacer = nouvel `id` → nouvel upscale |
| Offline | — | les designs proposés s'affichent sans réseau ; l'import et le cadrage marchent hors ligne | bande Scryfall indisponible (FT-009) : la tuile Importer et les designs restent | — |

## Critères d'acceptation

- [x] AC-1 Parseur / réécriture (domaine) :
      - `4 Lightning Bolt (2X2) 117 [perso: Bolt alter]` → `DeckEntry`
        (`qty 4`, `name Lightning Bolt`, `2x2`, `117`, `design 'Bolt alter'`) ;
        `[Land] [perso: Bolt alter] *F*` capte le design et garde les autres
        tags à la réécriture ; `[Perso:Bolt alter]` équivalent ; deux
        suffixes → le dernier ; `[perso]` seul → `design null` ; section
        Jetons → `design null`.
      - `rewriteCardLines` avec groupes `[2 × 2X2 117 perso Bolt alter,
        2 × 2X2 117]` sur `4 Lightning Bolt (2X2) 117 [Land]` →
        `2 Lightning Bolt (2X2) 117 [Land] [perso: Bolt alter]` puis
        `2 Lightning Bolt (2X2) 117 [Land]` ; retirer le design enlève le
        suffixe et rien d'autre ; aller-retour → texte d'origine octet pour
        octet.
      - `rewriteDesignName(text, 'Bolt alter', 'Bolt alter v2')` ne touche que
        les suffixes de ce nom.
- [x] AC-2 Bibliothèque (domaine) : `DesignLibrary` ajoute (nom unique,
      ` 2` si pris, `]` refusé), renomme (refus si pris), supprime, liste
      pour un `oracleId` du plus récent au plus ancien, retrouve par nom sans
      casse.
- [x] AC-3 Cadrage (domaine) : `CropFrame.initial(1200 × 900)` = rectangle
      63:88 centré de 644 × 900 (gauche 278) ; `CropFrame.initial(2480 ×
      3464)` = image entière, `needsCrop` faux ; `ppi` = 260 pour 644 px, 202
      pour 500 px ; `isSmall` vrai sous 600 px ; zoom borné à [1, 8] autour
      du centre ; déplacement borné à l'image.
- [x] AC-4 Pipeline : un `ForgeRequest` dont le texte contient
      `[perso: Bolt alter]` (design présent, même `oracleId`) produit des
      faces lues depuis `<support>/designs/…` (aucun téléchargement pour le
      recto), upscalées sur desktop, sans mélange d'illustration ; DFC sans
      verso perso → verso Scryfall téléchargé ; design absent / autre
      `oracleId` → faces Scryfall, un avertissement « image manquante » ;
      ZIP `Lightning Bolt (perso Bolt alter) [1].png` ; decklist exportée
      avec le suffixe ; deux groupes perso + Scryfall de la même impression
      donnent deux jeux de fichiers distincts.
- [x] AC-5 Cubit, appliquer et répartir :
      - `importDesign(path)` sur `Lightning Bolt ×4` (compteur 4) → étape de
        cadrage dans l'état (`PreviewState.crop`), `confirmCrop(name)`
        enregistre via le port, applique aux 4, réécrit la ligne, `open` suit
        le groupe `perso-<id>`, message « Bolt alter appliquée à 4
        exemplaires · ajoutée à Mes designs » avec `undo` ; `cancelCrop` ne
        change rien.
      - compteur 2 → groupes `[perso×2, 2X2 117×2]` (A3) ;
        `selectDesign(design)` avec n = 2 → idem sans import.
      - `revertToScryfall()` sur le groupe perso ouvert → impression de la
        ligne pour n exemplaires (fusion avec le groupe Scryfall s'il
        existe) ; `modifiedCount` revient à 0 après un aller-retour.
      - Échec d'enregistrement → message d'erreur, état inchangé.
- [x] AC-6 Cubit, proposition : à `openPreview`, la bibliothèque est chargée ;
      `PreviewState.designsFor(oracleId)` donne les designs de la carte ;
      `designCount(card)` = 0 quand un design est appliqué au groupe ;
      ouvrir `Lightning Bolt (M11) 149` avec deux designs → aucune ligne
      réécrite, `M11 149` reste l'impression du groupe.
- [x] AC-7 Cubit, Mes designs : `renameDesign` réécrit les suffixes du deck
      ouvert et l'index ; `replaceDesignImage` passe par le cadrage et
      change l'`id` des fichiers ; `deleteDesign` sur un design utilisé
      remet les groupes concernés sur l'impression de leur ligne, retire le
      suffixe, supprime fichiers et entrée ; un design non utilisé est
      supprimé sans toucher au texte.
- [x] AC-8 Image manquante : decklist `4 Lightning Bolt (2X2) 117 [perso:
      Bolt alter]` sans design → tuile « Image manquante », pied « 1 image
      manquante — Forger utilisera 2X2 117 » ; déposer / importer une image
      sous ce nom rétablit le lien (le suffixe ne change pas).
- [x] AC-9 UI desktop : bande (Importer, designs proposés, séparateur,
      Scryfall), infobulle « Appliquer à n exemplaires », dialogue de cadrage
      (statuts, double face, bouton « Enregistrer et appliquer à n »),
      étiquette `Perso · Bolt alter` dans la grille, indicateur `▣ 2` +
      infobulle, « Revenir à Scryfall · M11 149 », dialogue Mes designs (vide,
      rempli, menu, confirmation), dépôt d'un fichier image sur le panneau et
      sur une tuile ; un fichier non image déposé est ignoré.
- [x] AC-10 UI mobile : tuile « Importer » en tête de la feuille, choix
      Photothèque / fichier / Mes designs, feuille de cadrage (« Utiliser »,
      statut mobile), designs proposés dans la feuille (A4), étiquette et
      indicateur dans la grille, feuille Mes designs.
- [x] AC-11 Pureté : `domain/` sans Flutter / `dart:io` / `http` ; aucun
      appel réseau hors Scryfall.

## Cible de convergence

### Architecture cible

```
domain/models/design.dart            Design {id, name, oracleId, cardName, createdAt, front, back?, dims}
domain/design_library.dart           DesignLibrary (pur) : add / rename / remove / forCard / byName
domain/crop_frame.dart               CropFrame (pur) : initial, zoom, pan, ppi, isSmall, needsCrop
domain/ports/design_store.dart       load / save(index) / writeImage(crop) / delete
domain/decklist_parser.dart          + capture [perso: nom] (DeckEntry.design)
domain/decklist_rewriter.dart        CardLine.design ; écrit / retire le suffixe ; rewriteDesignName
domain/decklist_export.dart          + suffixe pour les groupes perso
domain/forge_orchestrator.dart       substitution des faces (port DesignStore), pas de mélange
domain/zip_planner.dart              qualificatif (perso <nom>)
data/file_design_store.dart          <support>/designs/, JSON .part, PNG via `image`
presentation/cubit/forge_state       PreviewCard.design ; PreviewState.designs, crop, designsFor, designCount
presentation/cubit/forge_cubit       importDesign, confirmCrop, cancelCrop, selectDesign, revertToScryfall,
                                     renameDesign, replaceDesignImage, deleteDesign
presentation/widgets/                printings_panel (+ ImportTile, DesignTile), crop_dialog, designs_dialog,
                                     card_tile (étiquette Perso, indicateur, dépôt), preview header
presentation/mobile/                 printings_sheet, crop_sheet, designs_sheet, mobile_card_tile
app/composition_root, mobile_composition_root   FileDesignStore(<support>/designs)
```

Le pipeline relit le texte (FT-001) : le suffixe suffit, `ForgeRequest`
n'est pas étendu. Les vignettes `file:` passent par `FileImage` dans
`ThumbnailImage`.

### Reliquats / dépréciations

- Aucun : `rewriteDecklist` (FT-009) reste le chemin d'une carte non répartie
  sans design.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1 | domaine | `decklist_parser.dart`, `models/deck_entry.dart`, `decklist_rewriter.dart` | capture et écriture du suffixe |
| 2 | domaine | `models/design.dart`, `design_library.dart` (nouveaux) | bibliothèque |
| 3 | domaine | `crop_frame.dart` (nouveau) | cadrage |
| 4 | domaine / données | `forge_orchestrator.dart`, `ports/design_store.dart`, `zip_planner.dart`, `decklist_export.dart`, `data/file_design_store.dart` | pipeline |
| 5–8 | présentation | `cubit/forge_state.dart`, `cubit/forge_cubit.dart`, `card_split.dart` (clé de groupe) | état + actions |
| 9 | présentation | `printings_panel.dart`, `printing_tile.dart`, `card_tile.dart`, `preview_grid.dart`, `crop_dialog.dart`, `designs_dialog.dart`, `forge_page.dart`, `formats.dart`, `forge_keys.dart` | desktop |
| 10 | présentation | `printings_sheet.dart`, `crop_sheet.dart`, `designs_sheet.dart`, `mobile_card_tile.dart`, `mobile_preview_screen.dart`, `mobile_formats.dart`, `mobile_keys.dart` | mobile |
| 4 | app | `composition_root.dart`, `mobile_composition_root.dart` | câblage |

### Règles de calcul

```
CropFrame.initial(w, h):
  r = 63/88
  si |w/h − r| ≤ 0,5 % → (0, 0, w, h), needsCrop = faux
  sinon si w/h > r → largeur = round(h·r), hauteur = h, centré en x
  sinon             → largeur = w, hauteur = round(w/r), centré en y
décalage = plancher((W − w) / 2) ; ppi = round(largeur / (63 / 25,4)) ; isSmall = largeur < 600
zoom z ∈ [1, 8] : rectangle = round(initial / z), centre conservé puis borné dans l'image
needsCrop = rectangle ≠ image entière
designsFor(oracleId) = bibliothèque filtrée, createdAt décroissant
designCount(card) = card.design == null ? |designsFor(card.oracleId)| : 0
```

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Tags de fin de ligne | `decklist_parser.dart:35-40` (`trailingTags`, `stripTags`) | étendu (capture du suffixe perso) |
| Réécriture d'une ligne | `decklist_rewriter.dart:29-54` (`_rewriteLine`), `:74-126` (`rewriteCardLines`) | étendu (`CardLine.design`) |
| Répartition | `card_split.dart:36` (`CardSplit.move`), `forge_cubit.dart:1408-1583` | étendu (clé `perso-<id>`) |
| Bande / feuille | `printings_panel.dart`, `printings_sheet.dart`, `horizontal_strip.dart` | étendu |
| Message + Annuler | `undo_banner.dart` (FT-065) | tel quel |
| Choix d'image | `ports/pickers.dart:21-26` (`pickImage`, FT-012) | tel quel |
| Dépôt de fichier | `widgets/drop_zone.dart` (`desktop_drop`) | étendu (images, sans lecture texte) |
| JSON persistant | `token_print/data/json_token_print_prefs_store.dart` (FT-070) | même schéma `.part` |
| Faces / caches | `ports/image_cache.dart:7-9`, `image_cache_naming.dart:7-11` | aucun changement de port ; substitution dans l'orchestrateur |
| Décodage / recadrage | paquet `image` (déjà dépendance) | tel quel |
| Script Python | `refs/proxyforge/proxyforge.py` | aucun |

Aucune nouvelle dépendance.

## Scénarios BDD de cadrage

### Couche domaine

```gherkin
Feature: Custom design suffix in the decklist

  Scenario: AC-1 - A perso suffix is captured among other tags
    Given the line "4 Lightning Bolt (2X2) 117 [Land] [perso: Bolt alter] *F*"
    When I parse it
    Then the entry is 4 Lightning Bolt 2X2 117 with design "Bolt alter"

  Scenario: AC-1 - A mixed split writes one perso line and one Scryfall line
    Given the decklist line "4 Lightning Bolt (2X2) 117 [Land]"
    When I rewrite it with groups [2 x 2X2 117 design "Bolt alter", 2 x 2X2 117]
    Then the lines are "2 Lightning Bolt (2X2) 117 [Land] [perso: Bolt alter]" and "2 Lightning Bolt (2X2) 117 [Land]"

Feature: Design library

  Scenario: AC-2 - Designs are offered for every printing of the same card
    Given the library holds "Bolt alter" and "Bolt foil-look" for Lightning Bolt
    When I list designs for Lightning Bolt's oracle id
    Then I get "Bolt foil-look" then "Bolt alter"

Feature: Crop frame

  Scenario: AC-3 - A landscape image is cropped to 63:88
    Given an image of 1200 x 900 px
    When I compute the initial frame
    Then the frame is 645 x 900 px centered, about 260 ppi, not small

Feature: Forge with a custom design

  Scenario: AC-4 - A perso line prints the design instead of Scryfall
    Given the library holds "Bolt alter" for Lightning Bolt
    And the decklist "4 Lightning Bolt (2X2) 117 [perso: Bolt alter]"
    When I forge
    Then the front face is read from the designs folder and upscaled
    And no illustration blend runs for it
    And the ZIP holds "Lightning Bolt (perso Bolt alter) [1].png" to "[4].png"
```

### Couche présentation

```gherkin
Feature: Aperçu with Mes designs

  Scenario: AC-5 - Importing an image applies it to the chosen copies
    Given the Aperçu shows Lightning Bolt x4 with the counter at 2
    When I import "bolt-alter.png" and confirm the crop as "Bolt alter"
    Then the card shows groups "Perso · Bolt alter x2" and "2X2 117 x2"
    And the message reads "Bolt alter appliquée à 2 exemplaires · ajoutée à Mes designs"

  Scenario: AC-6 - A saved design is offered in another deck, not applied
    Given the library holds "Bolt alter" for Lightning Bolt
    And a decklist "4 Lightning Bolt (M11) 149"
    When I open Lightning Bolt
    Then the strip shows Importer, "Bolt alter", a separator, then Scryfall printings
    And M11 149 stays selected and the decklist is unchanged

  Scenario: AC-7 - Deleting a used design reverts its copies
    Given Lightning Bolt x4 uses "Bolt alter"
    When I delete "Bolt alter" and confirm
    Then Lightning Bolt x4 is back on 2X2 117 and the suffix is gone

  Scenario: AC-8 - A missing design keeps forging possible
    Given the decklist "4 Lightning Bolt (2X2) 117 [perso: Bolt alter]" and an empty library
    When the Aperçu opens
    Then the tile reads "Image manquante" and the footer "1 image manquante — Forger utilisera 2X2 117"
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `decklist_parser.dart`, `decklist_rewriter.dart` | domaine | `test/features/forge/domain/design_suffix_test.dart` | AC-1 |
| `design_library.dart` | domaine | `test/features/forge/domain/design_library_test.dart` | AC-2 |
| `crop_frame.dart` | domaine | `test/features/forge/domain/crop_frame_test.dart` | AC-3 |
| `forge_orchestrator.dart`, `zip_planner.dart`, `decklist_export.dart` | domaine | `test/features/forge/domain/forge_designs_test.dart` | AC-4 (store en mémoire, caches mockés) |
| `file_design_store.dart` | données | `test/features/forge/data/file_design_store_test.dart` | index `.part`, illisible → vide, fichier manquant ignoré |
| `forge_cubit.dart` | cubit | `test/features/forge/presentation/forge_cubit_designs_test.dart` | AC-5 à AC-8 |
| widgets desktop | widget | `test/features/forge/presentation/designs_widgets_test.dart` | AC-9 |
| widgets mobile | widget | `test/features/forge/presentation/mobile/mobile_designs_test.dart` | AC-10 |
| `domain/` | domaine | test de pureté existant | AC-11 |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| AC-1 | — | suffix ×2 | design_suffix_test | parser, rewriter | |
| AC-2 | — | library | design_library_test | design_library | |
| AC-3 | Cadrage | crop | crop_frame_test | crop_frame | |
| AC-4 | — | forge | forge_designs_test, file_design_store_test | orchestrateur, store | |
| AC-5–8 | Bande, Message, Image manquante | Aperçu ×4 | forge_cubit_designs_test | cubit | |
| AC-9 | tout le contrat desktop | — | designs_widgets_test | widgets | |
| AC-10 | variantes mobile | — | mobile_designs_test | mobile | |
| AC-11 | — | — | pureté | — | |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-11-04 | Vignettes par `NetworkImage` seulement | essai dans l'app : l'image d'un design restait grise (cadrage, bande, grille) — `NetworkImage` ne lit pas `file:` ; chargeur commun `cardThumbnail` (fichier local → `FileImage`), test de non-régression ; les tests widget injectaient une fausse vignette et ne le voyaient pas | Ports de vignette desktop / mobile |
| 2026-11-04 | Nouveau groupe après sa source (règle FT-065) | un groupe **perso** créé par répartition se place **avant** sa source (maquette A3 : `2 × Perso · Bolt alter` puis `2 × 2X2 117`) ; ligne de decklist idem | AC-5, `_applyDesign` |
| 2026-11-04 | Infobulle « Appliquer à 4 exemplaires » quand n = N | copy FT-065 conservée : « Appliquer à tous les exemplaires » à n = N, « Appliquer à n exemplaires » sinon | Contrat UI (tuile de design), test AC-9 |
| 2026-11-04 | Bouton « Mes designs » + nombre dans la barre de résumé | bouton **compact** (icône + nombre, libellé en infobulle) à droite de la barre : la barre garde sa largeur et sa méta FT-012 (le bouton complet la faisait déborder en 960 px) | Contrat UI (en-tête de l'Aperçu) |
| 2026-11-04 | Méta « n impressions » toujours visible dans l'en-tête du panneau | masquée quand le groupe ouvert porte un design : la place va à « Revenir à Scryfall · code » | Contrat UI (en-tête du panneau) |
| 2026-11-04 | Zone « Déposez des images ici » dans le dialogue Mes designs | non livrée : une image déposée hors d'une carte n'a pas d'`oracle_id` où se rattacher ; on dépose sur une tuile ou sur le panneau | Contrat UI (dialogue Mes designs), dette |
| 2026-11-04 | Mes designs mobile en feuille dédiée | même contenu que le dialogue desktop, présenté en feuille du bas (`DesignsDialog.showSheet`) | AC-10 |
| 2026-11-04 | « Remplacer l'image » garde le verso perso | le remplacement réécrit le recto (et le verso s'il est fourni) ; un verso perso non refourni est retiré | AC-7, `FileDesignStore.replaceImage` |
| 2026-11-04 | Seuil « Image petite » à 744 px (300 ppp) | 600 px (≈ 240 ppp) : la maquette A2 montre 260 ppp comme correct ; le message conseille toujours 744 × 1039 ; chiffres exacts 644 px (la maquette arrondit à 645) | Variantes, AC-3, Règles de calcul |
| 2026-11-03 | Un seul chantier A + B | FT-077 (image perso + bibliothèque) puis FT-078 (cartes inventées, résolution de l'accueil) | Contexte, Hors scope |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Accueil sans bloc Résolution (D1) : une image manquante ne se voit qu'à l'Aperçu | AC-8 | FT-078 | |
| Zone de dépôt du dialogue Mes designs (maquette C) | dépôt sur tuile / panneau (AC-9) | à revoir avec FT-078 (dépôt d'une carte inventée) | |
| Essai réel dans l'app (import, cadrage, Forger avec un design) | suite widget + build macOS | essai utilisateur sur macOS et sur appareil | |

## Validation finale / preuves

- [x] `dart format .` — 337 fichiers, 0 modifié
- [x] `flutter analyze` — No issues found!
- [x] `flutter test` — `+1016 -1` : seul échec `process_upscale_runner_test.dart: AC-7 - Kill`, intermittent préexistant (FT-059 → FT-076)
- [x] Design canonique figé (`refs/designs-perso/`)
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-11-04 | **GO** — 11/11 AC | aucun ; `AC-7 Kill` intermittent préexistant ; essai réel dans l'app à faire (dette) | `1ea12c4` (+ ce commit de clôture) ; `flutter build macos --debug` ✓ |

## Hors scope

Cartes inventées et suffixe `[perso]` seul, tuile « Carte perso », ligne
introuvable → « Utiliser mon image », bloc Résolution de l'accueil (FT-078) ;
jetons perso ; éditeur de carte ; partage ou synchronisation de la
bibliothèque entre appareils ; langue des cartes (chantier suivant) ; tri /
filtre de la grille.

## Artefacts temporaires

- `refs/designs-perso/` : maquette canonique, **conservée** après clôture.
- `plans/mes-designs/` : gitignored, jamais source de vérité.
