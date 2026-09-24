---
id: FT-060
title: "Couleur d'impression : onglet Rendu, correction tons moyens + vibrance, Planche couleur"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-011, FT-032, FT-054, FT-057]
evolves: "FT-011 (écrivain PDF / aplatissement JPEG), FT-032 (Réglages v2 : onglets), FT-057 (action PDF directe du panneau)"
created: 2026-09-25
updated: 2026-09-25
started: 2026-09-25
completed: 2026-09-25
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-060 : Couleur d'impression

## Contexte

Retour utilisateur du 2026-09-24 : les cartes imprimées sortent **sombres et
ternes**, plus encore après plastification. On peut monter la saturation dans
le pilote de l'imprimante, mais ce réglage n'est ni reproductible (il dépend
du poste et du pilote) ni visible avant d'imprimer. On corrige donc dans le
PDF, avant l'imprimante :

- **tons moyens** éclaircis par une courbe gamma, avec le noir et le blanc
  fixes (le texte reste noir, le blanc reste blanc) ;
- **vibrance** : les couleurs ternes gagnent plus que les couleurs déjà vives,
  qui sortiraient de toute façon du gamut de l'imprimante.

Ce chantier est le premier de deux. La maquette `refs/rendu/` couvre aussi
l'**upscale de l'illustration** (curseur 0–100 %, loupe, badge « cadre non
reconnu », bande Upscale de la planche) : c'est **FT-061**, qui suivra.

La règle de l'utilisateur est posée d'emblée : **rien ne disparaît**. Tous les
réglages existants restent à leur place, et la valeur par défaut du nouveau
réglage (`Neutre`) produit **exactement le même PDF qu'avant**.

Fidélité à `proxyforge.py` : le script de référence ne met rien en page et ne
touche pas aux couleurs (ZIP d'images upscalées pour Proxxied). Aucun écart à
consigner : la correction ne touche que le PDF, le ZIP reste celui du script.

## Objectif

1. Un réglage `Couleur d'impression` (`Neutre` · `Lumineux` · `Vif` ·
   `Personnalisé`) dans un nouvel onglet `Rendu` du panneau Réglages desktop,
   appliqué à **toutes les images du PDF** (cartes, jetons, dos) et à leur fond
   perdu.
2. Une **Planche couleur** : une page PDF qui imprime la même carte avec
   chaque correction, pour choisir après impression et plastification.
3. Dans l'Aperçu, un interrupteur qui montre les vignettes en couleurs
   d'impression.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-060-couleur-impression.md` | Source de vérité exécutable |
| 2 | Demande produit | Échanges du 2026-09-24 et 2026-09-25 (impressions sombres, plastification, « ce que je fais actuellement reste possible ») | Intention |
| 3 | UX / maquette | `refs/rendu/maquette/proxyforge-rendu.dc.html` | Figée ci-dessous ; les parties Upscale relèvent de FT-061 |
| 4 | Prompts design | `refs/proxyforge/PROMPT-CLAUDE-DESIGN-rendu.md` | Historique des deux tours |

## Arbitrages utilisateur (2026-09-25)

| Question | Décision | Conséquence |
|----------|----------|-------------|
| Les réglages actuels ? | **Tous restent**, défauts inchangés | `Neutre` = PDF identique à l'octet près (AC-4) |
| Où ranger le réglage ? | 3ᵉ onglet `Rendu`, entre `Deck` et `Installation` (maquette) | Deck et Installation ne bougent pas |
| Planche de calibrage FT-057 ? | **Inchangée** ; planche couleur **séparée** | Nouveau bouton dans l'onglet Rendu |
| Orientation de la planche couleur ? | **Toujours paysage**, au format `Papier` du deck | 4 cartes 63 × 88 tiennent sur A4, Letter, A3, Tabloid |
| ZIP ? | **Couleurs d'origine** | La correction ne touche que le PDF |
| Mobile ? | **Hors scope** (pas de maquette) | Le mobile reste en `Neutre`, sans onglet Rendu |

## Référence design canonique (si UI)

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Réglages · onglet Rendu, groupe Couleur | desktop 960 × 680 | `refs/rendu/maquette/proxyforge-rendu.dc.html` — A1a/b, A2a/b, A3a/b, Ba/b, F1a/b, F2a/b, E | Groupe `COULEUR D'IMPRESSION`, bouton `Planche couleur`, onglet avec point, grisés. **Pas** le groupe `UPSCALE DE L'ILLUSTRATION` (FT-061) |
| Page de la Planche couleur | PDF | même fichier — C | Bande `COULEUR D'IMPRESSION`, en-tête, pied. **Pas** la bande Upscale (FT-061) |
| Aperçu des cartes | desktop | même fichier — Da/Db | Interrupteur `Couleurs d'impression`, ligne de pied. **Pas** le badge « cadre non reconnu » (FT-061) |

Écarts maquette ↔ spec relevés à l'import :

- La maquette montre `realesrgan-x4plus` et « Moteur d'upscale intégré » sur
  l'écran principal : c'est l'état actuel de l'app, rien à changer.
- F2 (« deck chargé, pas encore forgé ») : pour l'onglet Rendu de FT-060, un
  deck est « chargé » dès que la decklist (fichier ou texte collé) contient
  au moins une ligne reconnue. La carte d'exemple est résolue à la demande
  (§ Variantes). La loupe « Après la première forge » relève de FT-061.
- États non dessinés, dérivés de motifs existants : **chargement** de la
  carte d'exemple (squelette `Skeleton`, même taille que la paire de
  vignettes) et **échec** de sa résolution (emplacement vide F1 avec la
  phrase `Aperçu indisponible : aucune carte du deck n’a pu être chargée.`).

## Contrat UI / copy / responsive (si UI)

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|----------------------|-------|
| Réglages · onglets | `Deck` · `Rendu` · `Installation` | segmenté pleine largeur, dans cet ordre | `ForgeSegmented` (étendu : point `--pr` 6 px après le libellé) | desktop seul | Point sur `Rendu` si `colorPreset != neutral` (FT-061 ajoutera l'illustration < 100 %) ; visible depuis les trois onglets |
| Rendu · groupe Couleur | Titre `COULEUR D'IMPRESSION` ; valeurs mono à droite du titre : `0 · 0 %` (Neutre), `+15 · +10 %` (Lumineux), `+15 · +25 %` (Vif), rien en Personnalisé | titre · segmenté `Neutre` · `Lumineux` · `Vif` · `Personnalisé` · [Personnalisé : curseurs `Tons moyens` (`+20`) et `Vibrance` (`+15 %`)] · paire de vignettes `Avant` / `Après` + note à droite | `ForgeSegmented`, curseur (nouveau, maquette E), `_Note` | — | Note : Neutre → `Couleurs telles quelles.` ; sinon → `Corrige les impressions sombres. N’ajoutez pas de correction de couleur dans le pilote de l’imprimante : les deux s’additionneraient.` ; Sortie = ZIP → groupe grisé 0,45 et note `Le ZIP garde les couleurs d’origine.` |
| Rendu · vignettes | `Avant` / `Après` sous chaque vignette | deux vignettes 63:88 de la carte d'exemple, `Après` corrigée | `CardTile`-like, `ThumbnailImage` | — | Sans deck : emplacement vide (cadre pointillé `--bd`, icône image `--fg4`, `Chargez un deck pour voir l'aperçu.`) ; chargement : `Skeleton` ; échec : emplacement vide + `Aperçu indisponible : aucune carte du deck n’a pu être chargée.` |
| Rendu · Planche couleur | Bouton `Planche couleur` (icône imprimante) ; légende au repos `Imprimez, plastifiez, comparez, puis choisissez ci-dessus.` | après le groupe Couleur, séparé par un filet | `ForgeSecondaryButton`, légende 13 `--fg3` | — | Grisé sans deck, légende `Chargez un deck : la planche utilise sa première carte.` ; grisé en ZIP seul, légende au repos. Légende d'état après appui : `Écriture de la planche…` · `Planche écrite : <nom de fichier>` · `Planche impossible : <raison>` (phrases de `calibrationNote`, FT-057) |
| Page Planche couleur | En-tête : `proxyforge — Planche couleur` · `<Nom> · <SET> <numéro>` · à droite `<Papier> paysage · imprimer à 100 %, sans mise à l'échelle` ; section `COULEUR D'IMPRESSION — même carte, taille réelle 63 × 88 mm` ; étiquettes `Neutre 0 · 0 %`, `Lumineux +15 · +10 %`, `Vif +15 · +25 %`, `Actuel +<t> · +<v> %` ; pied `Plastifiez avant de comparer : la plastification assombrit les tons moyens.` | en-tête · bande Couleur · pied | — | papier du deck, paysage | `Actuel` seulement si Personnalisé ; ni repère d'angle, ni trait de coupe, ni fond perdu |
| Aperçu · en-tête | Interrupteur `Couleurs d'impression` | à droite de `RunSummaryBar`, après le résumé | interrupteur (nouveau, maquette E) | desktop | Masqué si Neutre. Désactivé par défaut |
| Aperçu · pied | `Vignettes en couleurs d'impression` + mono `<Préréglage> · +<t> · +<v> %` | ligne au-dessus de `Retour` / `Forger` | — | desktop | Seulement si l'interrupteur est actif |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| `Saturation` | la correction n'est pas une saturation uniforme ; « saturation » laisse croire que les couleurs vives vont encore monter | `Vibrance` |
| `Luminosité` | une luminosité décale aussi le noir ; ici le noir et le blanc sont fixes | `Tons moyens` |
| `Planche de test`, `Page couleur` | cohérence avec `Planche de calibrage` (FT-057) | `Planche couleur` |

## Invariants de cohérence (si UI)

- Une seule définition du calcul : `ColorCorrection` (domaine, pur). Le PDF,
  le fond perdu, la planche couleur et les vignettes corrigées l'appliquent
  tous à l'identique ; aucun rendu ne réimplémente la courbe.
- `Neutre` est l'identité exacte : aucun pixel, aucun octet ne change.
- Le ZIP ne voit jamais la correction.
- Le mobile construit ses réglages sans correction (`Neutre`) et n'affiche
  pas l'onglet Rendu.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `ColorPreset` | `neutral` | défaut | identité : `(0, 0)` ; le JPEG source passe tel quel dans le PDF | AC-1, AC-4 |
| `ColorPreset` | `bright` | Lumineux | `(15, 10)` | AC-1 |
| `ColorPreset` | `vivid` | Vif | `(15, 25)` | AC-1 |
| `ColorPreset` | `custom` | Personnalisé | `(midtones, vibrance)` réglés ; au **premier** passage en Personnalisé (curseurs encore à 0 · 0), les curseurs partent des valeurs du préréglage affiché ; ensuite ils gardent leurs valeurs, même en repassant par un préréglage | AC-2 |
| `ColorCorrection` | `midtones` | 0 → 30, pas 5 | γ = 100 / (100 + t) ; hors bornes → borné | AC-1 |
| `ColorCorrection` | `vibrance` | 0 → 40, pas 5 (%) | v = vibrance / 100 | AC-1 |
| Pixel | noir `(0,0,0)` / blanc `(255,255,255)` / gris `r=g=b` | — | inchangés par la vibrance ; noir et blanc fixes par la courbe ; un gris reste gris | AC-1 |
| Pixel | couleur pure (`min = 0`, s = 1) | — | vibrance sans effet (k = 1) | AC-1 |
| Source d'image | JPEG | Neutre | passe tel quel (FT-011, inchangé) | AC-4 |
| Source d'image | JPEG | ≠ Neutre | décodé, corrigé, réencodé JPEG q92 | AC-3 |
| Source d'image | PNG avec alpha | toute | aplati sur le fond perdu **corrigé**, puis corrigé | AC-3 |
| Fond perdu | `BorderColor.rgb` | ≠ Neutre | la couleur du rectangle de fond perdu passe par la même correction que l'image | AC-3 |
| Image du PDF | carte, jeton, dos intégré, dos personnalisé | — | toutes corrigées | AC-3 |
| `OutputKind` | ZIP seul | — | aucun PDF : groupe Couleur et bouton grisés ; ZIP inchangé | AC-7 |
| `OutputKind` | PDF / Les deux | — | PDF corrigé, ZIP (si produit) inchangé | AC-3 |
| Carte d'exemple | decklist absente | — | aucune résolution ; emplacement vide ; planche grisée | AC-6 |
| Carte d'exemple | decklist présente | — | les 5 premières entrées reconnues sont résolues en un appel ; la première **non extra** (`!kind.isExtra`) avec une face avant est retenue | AC-5 |
| Carte d'exemple | aucune carte retenue / `ScryfallError` | — | état d'échec, emplacement vide avec la phrase d'échec ; bouton actif (un appui relance la résolution, puis `Planche impossible : <raison>` si elle échoue encore) | AC-5, AC-6 |
| Carte d'exemple | decklist modifiée | — | carte oubliée, re-résolue à la prochaine ouverture de l'onglet Rendu | AC-5 |
| Planche couleur | image de la carte | — | image brute Scryfall (`ImageCache.fetch`, face avant). L'image upscalée arrive avec FT-061 | AC-8 |
| Planche couleur | `colorPreset` ≠ `custom` | — | 3 cartes (`Neutre`, `Lumineux`, `Vif`) | AC-8 |
| Planche couleur | `colorPreset == custom` | — | 4 cartes (+ `Actuel`) | AC-8 |
| Planche couleur | `PaperSize` | a4, a3, letter, tabloid | page = papier en **paysage** (`largeur = max`, `hauteur = min`) ; cartes 63 × 88 centrées en bloc ; espace = `min(10, (largeur − 14 − n × 63) / (n − 1))` mm | AC-8 |
| Texte PDF | caractère hors Latin-1 | — | encodé en WinAnsi (`—` → `\227`, `’` → `\222`, `“ ”` → `\223 \224`, `…` → `\205`) ; tout autre caractère hors WinAnsi → `?` | AC-9 |
| Plateforme | mobile | — | pas d'onglet Rendu ; `MobileTabs` liste `deck`, `installation` explicitement ; `colorPreset` reste `neutral` | AC-11 |

### Le calcul (référence)

Pour chaque canal `c ∈ {r, g, b}` (0–255) :

1. **Courbe** : `c₁ = round(255 × (c / 255)^γ)`, γ = 100 / (100 + t). Table de
   256 entrées.
2. **Vibrance** sur `(r₁, g₁, b₁)` : `max`, `min` ; si `max = 0`, inchangé.
   Sinon `s = (max − min) / max`, `k = 1 + v × (1 − s)`,
   `L = 0,2126 r₁ + 0,7152 g₁ + 0,0722 b₁`,
   `c₂ = clamp(round(L + (c₁ − L) × k), 0, 255)`.

Valeurs de contrôle (tests AC-1) :

| t · v | Entrée | Sortie |
|-------|--------|--------|
| 15 · 0 | 0, 64, 128, 192, 255 (table) | 0, 77, 140, 199, 255 |
| 30 · 0 | 0, 64, 128, 192, 255 (table) | 0, 88, 150, 205, 255 |
| 15 · 25 | (128, 128, 128) | (140, 140, 140) |
| 15 · 25 | (160, 100, 80) | (176, 112, 89) |
| 0 · 25 | (160, 100, 80) | (166, 99, 76) |
| 15 · 10 | (160, 100, 80) | (173, 112, 91) |
| 20 · 15 | (160, 100, 80) | (177, 116, 94) |
| 0 · 40 | (255, 0, 0) | (255, 0, 0) |
| 15 · 25 | (0, 0, 0) / (255, 255, 255) | inchangés |
| 0 · 0 | tout pixel | inchangé |

## Persistance / offline (si applicable)

`N/A` pour le réglage : comme tous les réglages de l'app (FT-002), il vit en
mémoire pour la session. La sauvegarde des réglages entre deux lancements est
hors scope.

| Flux | Stockage | Succès | Échec | Notes |
|------|----------|--------|-------|-------|
| Carte d'exemple | réseau Scryfall (résolution) | carte retenue | état d'échec, emplacement vide | une résolution par decklist ; hors ligne = échec |
| Planche couleur | image brute : cache disque Scryfall (`ImageCache`) ; PDF : dossier de sortie, `proxyforge-planche-couleur.pdf`, écrasé à chaque appui | `Planche écrite : …` puis ouverture | `Planche impossible : <raison>`, rien n'est ouvert | même geste que FT-057 |

## Critères d'acceptation

- [x] AC-1 Calcul (domaine) — `ColorCorrection(midtones, vibrance)` applique
  la courbe puis la vibrance selon § Le calcul ; les valeurs de contrôle sont
  exactes ; `ColorCorrection.neutral` est l'identité sur tout pixel ;
  `ColorPreset.values` rend `(0,0)`, `(15,10)`, `(15,25)` et la valeur réglée
  pour `custom`. Le domaine expose la table (`lut`) et une fonction pure
  `applyRgb(Uint8List rgba ou rgb)` sans dépendre de `package:image`.
- [x] AC-2 Réglages (domaine) — `PrintSettings` gagne `colorPreset` (défaut
  `neutral`), `customMidtones`, `customVibrance` (défaut 0 · 0) et
  `colorCorrection` (dérivée). Passer en `custom` depuis un préréglage copie
  ses valeurs dans `custom*`. Les deux valeurs sont bornées et arrondies au pas
  de 5.
- [x] AC-3 PDF (data) — `PrintSlot` porte `color: ColorCorrection` (défaut
  neutre) ; `PrintPlanner.plan` y copie `settings.colorCorrection` pour toute
  case avec image (cartes, jetons, dos). `NativePdfWriter` indexe ses images
  par `(chemin, rgb, correction)`, passe la correction à l'aplatissement et
  corrige la couleur du rectangle de fond perdu. Une source JPEG corrigée est
  décodée, corrigée et réencodée ; un PNG avec alpha est aplati sur le fond
  perdu corrigé.
- [x] AC-4 Neutre (data) — avec `Neutre`, le PDF d'un plan de référence
  (fixtures JPEG + PNG alpha, bordures noire et dorée, un jeton, un dos) est
  **identique octet pour octet** au PDF du HEAD de départ : son empreinte
  FNV-1a 64 bits (+ taille), relevée avant toute modification de `lib/` (P3) et figée dans le
  test, ne change pas. Les flux JPEG embarqués sont les octets source.
- [x] AC-5 Carte d'exemple (Cubit) — `loadRenderSample()` : sans decklist,
  état `none` sans appel réseau ; sinon `loading`, résolution des 5 premières
  entrées reconnues, puis `ready(sample)` avec la première carte non extra,
  ou `failed(raison)`. Un second appel pour la même decklist ne relance rien ;
  une decklist modifiée remet l'état à `none`.
- [x] AC-6 Onglet Rendu (desktop) — le panneau montre `Deck` · `Rendu` ·
  `Installation` ; Deck et Installation sont inchangés (mêmes lignes, mêmes
  clés). L'onglet Rendu porte le groupe Couleur selon le contrat UI, avec le
  point sur l'onglet si ≠ Neutre, les curseurs en Personnalisé, les vignettes
  `Avant` / `Après` (l'`Après` passe par la correction), les états sans deck,
  chargement et échec. Ouvrir l'onglet appelle `loadRenderSample()`.
- [x] AC-7 Grisés (desktop) — Sortie = ZIP seul : groupe Couleur et bouton
  `Planche couleur` grisés 0,45, note `Le ZIP garde les couleurs d’origine.`,
  interactions coupées. Sans deck : bouton grisé, légende `Chargez un deck :
  la planche utilise sa première carte.`
- [x] AC-8 Planche couleur (domaine) — `PrintPlanner.colorSheetPlan(paper,
  sample, corrections)` rend une page paysage au format du papier, sans trait
  ni fond perdu, avec 3 cases 63 × 88 (`Neutre`, `Lumineux`, `Vif`) ou 4
  (`+ Actuel` en Personnalisé), centrées en bloc, espace selon § Variantes,
  chaque case avec sa `ColorCorrection`, et les textes de l'en-tête, des
  étiquettes et du pied. A4 4 cartes : page 297 × 210, espace 10 mm.
  Letter 4 cartes : espace ≈ 4,47 mm.
- [x] AC-9 Textes PDF (data) — `PrintPage.texts` (position mm, corps pt,
  chaîne) est écrit en Helvetica WinAnsi ; `—`, `’`, `·`, `×`, `é` sortent
  avec leur code WinAnsi ; un caractère hors WinAnsi devient `?` sans lever.
  L'étiquette `Verso` existante (FT-015) n'est pas modifiée.
- [x] AC-10 Planche couleur (Cubit) — `buildColorSheet()` : ignore l'appui
  pendant une écriture ; sinon `ColorSheetRunning`, charge la carte d'exemple
  si besoin, récupère son image brute (`ImageCache.fetch`), écrit
  `<dossier de sortie>/proxyforge-planche-couleur.pdf` par `PdfWriter` avec le
  plan de `colorSheetPlan`, émet `ColorSheetReady(chemin)` et ouvre le fichier
  (`FileRevealer.open`). Toute erreur → `ColorSheetFailed(raison)`, rien
  n'est ouvert.
- [x] AC-11 Mobile — l'écran Réglages mobile montre toujours `Deck` ·
  `Installation` seulement ; les réglages mobiles restent en `Neutre`.
- [x] AC-12 Aperçu (desktop) — si ≠ Neutre, l'en-tête de l'Aperçu porte
  l'interrupteur `Couleurs d'impression` (désactivé par défaut) ; actif, les
  vignettes de la grille des cartes et de la section Jetons passent par la
  correction et le pied affiche `Vignettes en couleurs d'impression` +
  `<Préréglage> · +t · +v %`. Neutre : ni interrupteur ni pied. Les panneaux
  Impressions et Dos ne sont pas corrigés.

## Cible de convergence

### Architecture cible

- **Domaine** : `domain/color_correction.dart` (nouveau, pur) :
  `ColorPreset`, `ColorCorrection` (`lut`, `applyRgb`, `applyRgbInt` pour une
  couleur `0xRRGGBB`, `neutral`, `isNeutral`). `PrintSettings` porte le
  préréglage et les valeurs custom. `PrintSlot.color`, `PrintPage.texts`
  (`PageText`). `PrintPlanner.colorSheetPlan` et `colorSheetFileName`.
  `RenderSample` (modèle : clé, nom, code, vignette, face avant, bordure).
- **Data** : `jpeg_flattener.dart` — `flattenBytes(bytes, rgb, {quality,
  color})` : court-circuit JPEG seulement si `color.isNeutral` ; la correction
  s'applique sur le buffer RGB en place par `ColorCorrection.applyRgb`.
  `NativePdfWriter` : clé d'image `(chemin, rgb, correction)`, fond perdu
  corrigé, écriture de `texts` en WinAnsi.
- **Présentation** : `SettingsTab.render` (entre `deck` et `installation`),
  groupe Couleur dans `settings_panel.dart`, `ForgeSegmented` avec point
  optionnel par valeur, curseur `ForgeSlider`, interrupteur `ForgeSwitch`,
  `CorrectedImage` (`ImageProvider` qui décode l'image source via `dart:ui`,
  applique `applyRgb` sur le RGBA et reconstruit l'image). `ForgeCubit` :
  `setColorPreset`, `setCustomMidtones`, `setCustomVibrance`,
  `loadRenderSample`, `buildColorSheet`, `togglePreviewPrintColors` ;
  états `RenderSampleState`, `ColorSheetStatus`, `PreviewState.printColors`.
- **App** : le Cubit reçoit `ImageCache` (déjà construit pour le pipeline)
  dans les deux racines de composition.

### Reliquats / dépréciations

- La clé d'image `(chemin, rgb)` de `NativePdfWriter` et de
  `PrintPlan.uniqueImageCount` devient `(chemin, rgb, correction)` : aucune
  différence en Neutre.
- `MobileTabs` ne lit plus `SettingsTab.values` mais une liste explicite.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-1 | domaine | `lib/features/forge/domain/color_correction.dart` | **nouveau** |
| AC-2 | domaine | `lib/features/forge/domain/models/print_settings.dart` | `colorPreset`, `customMidtones`, `customVibrance`, `colorCorrection` |
| AC-3, AC-8, AC-9 | domaine | `lib/features/forge/domain/models/print_plan.dart` | `PrintSlot.color`, `PageText`, `PrintPage.texts`, clé unique à 3 champs |
| AC-3, AC-8 | domaine | `lib/features/forge/domain/print_planner.dart` | `color` sur les cases, `colorSheetPlan`, `colorSheetFileName` |
| AC-5 | domaine | `lib/features/forge/domain/models/render_sample.dart` | **nouveau** |
| AC-3, AC-4 | data | `lib/features/forge/data/pdf/jpeg_flattener.dart` | paramètre `color`, court-circuit JPEG conditionnel |
| AC-3, AC-4, AC-9 | data | `lib/features/forge/data/pdf/native_pdf_writer.dart` | clé à 3 champs, fond perdu corrigé, `texts` WinAnsi |
| AC-5, AC-10, AC-12 | présentation | `lib/features/forge/presentation/cubit/forge_state.dart` | `SettingsTab.render`, `RenderSampleState`, `ColorSheetStatus`, `PreviewState.printColors` |
| AC-2, AC-5, AC-10, AC-12 | présentation | `lib/features/forge/presentation/cubit/forge_cubit.dart` | setters, `loadRenderSample`, `buildColorSheet`, `togglePreviewPrintColors`, port `ImageCache` |
| AC-6, AC-7 | présentation | `lib/features/forge/presentation/widgets/settings_panel.dart` | onglet Rendu, groupe Couleur, bouton + légende |
| AC-6 | présentation | `lib/features/forge/presentation/widgets/forge_segmented.dart` | point optionnel par valeur |
| AC-6 | présentation | `lib/features/forge/presentation/widgets/forge_slider.dart` | **nouveau** (maquette E) |
| AC-12 | présentation | `lib/features/forge/presentation/widgets/forge_switch.dart` | **nouveau** (maquette E) |
| AC-6, AC-12 | présentation | `lib/features/forge/presentation/widgets/corrected_image.dart` | **nouveau** |
| AC-12 | présentation | `lib/features/forge/presentation/widgets/run_summary.dart`, `preview_grid.dart`, `token_section.dart` | interrupteur, vignettes corrigées |
| AC-6 … AC-12 | présentation | `lib/features/forge/presentation/formats.dart` | copy du contrat UI, `settingsTabLabel(render)` |
| AC-6 | présentation | `lib/features/forge/presentation/forge_keys.dart` | clés `renderTab`, `colorPreset`, `colorMidtones`, `colorVibrance`, `colorSheetButton`, `previewPrintColors` |
| AC-6, AC-10 | présentation | `lib/features/forge/presentation/forge_page.dart` | câblage |
| AC-11 | présentation | `lib/features/forge/presentation/mobile/screens/mobile_settings_screen.dart` | onglets explicites |
| AC-10 | app | `lib/app/composition_root.dart`, `lib/app/mobile_composition_root.dart` | `ImageCache` passé au Cubit |

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Aplatissement pixel par pixel dans un isolate | `jpeg_flattener.dart:26-78` (FT-011) | étendu (correction, court-circuit conditionnel) |
| Images uniques d'un plan | `native_pdf_writer.dart:106-143`, `print_plan.dart:355` | étendu (clé à 3 champs) |
| Texte Helvetica WinAnsi dans le PDF | `native_pdf_writer.dart:194-206` (étiquette `Verso`, FT-015) | étendu (textes positionnés, encodage WinAnsi) |
| Cases à positions explicites | `PrintSlot.tile` / `card` (`print_plan.dart:190`) | tel quel |
| Action PDF directe du panneau + légende d'état | `forge_cubit.dart:1136` `buildCalibrationSheet`, `formats.dart:214-230` (FT-057) | étendu (même geste, autre plan) |
| Nom de fichier + dossier de sortie | `output_path.dart` `joinOutputPath`, `PrintPlanner.calibrationFileName` (FT-057) | tel quel |
| Onglets du panneau | `settings_panel.dart:111-130`, `SettingsTab` (FT-032) | étendu (3ᵉ valeur) |
| Groupe grisé en ZIP seul | `settings_panel.dart` `_greyed` (FT-032) | tel quel |
| Vignette réseau injectable | `ThumbnailImage` (`card_tile.dart:9`), `fakeThumbnail` (`test/support/images.dart`) | tel quel (enveloppé par `CorrectedImage`) |
| Résolution Scryfall | `CardResolver.resolve` (`forge_cubit.dart:569`) | tel quel (5 entrées) |
| Image brute d'une face | `ImageCache.fetch` (`disk_image_cache.dart:38`) | tel quel |
| Squelette de chargement | `widgets/skeleton.dart` | tel quel |
| Couleur d'impression | `proxyforge.py` — aucun (le script ne touche pas aux couleurs) | aucun précédent |

## Scénarios BDD de cadrage

### Couche domaine

```gherkin
Feature: ColorCorrection — tons moyens et vibrance

  Scenario: AC-1 - Neutre ne change aucun pixel
    Given la correction Neutre
    When je corrige n'importe quel pixel
    Then il est inchangé

  Scenario: AC-1 - La courbe éclaircit les tons moyens, noir et blanc fixes
    Given des tons moyens à +15
    When je lis la table aux entrées 0, 64, 128, 192 et 255
    Then j'obtiens 0, 77, 140, 199 et 255

  Scenario: AC-1 - La vibrance épargne les gris et les couleurs pures
    Given la correction Vif
    When je corrige un gris moyen
    Then il reste gris
    And un rouge pur à tons moyens nuls reste rouge pur

  Scenario: AC-1 - Valeur de contrôle Vif
    Given la correction Vif
    When je corrige (160, 100, 80)
    Then j'obtiens (176, 112, 89)

Feature: PrintSettings — préréglage de couleur

  Scenario: AC-2 - Personnalisé part du préréglage affiché
    Given le préréglage Vif
    When je passe en Personnalisé
    Then les tons moyens valent 15 et la vibrance 25

Feature: PrintPlanner — couleur des cases et planche couleur

  Scenario: AC-3 - Chaque image porte la correction réglée
    Given un deck avec des cartes, un jeton et un dos, et la correction Lumineux
    When je planifie l'impression
    Then chaque case avec image porte la correction Lumineux

  Scenario: AC-8 - Trois cartes hors Personnalisé
    Given le papier A4 et le préréglage Vif
    When je demande la planche couleur
    Then la page mesure 297 × 210 mm
    And elle porte trois cases 63 × 88 : Neutre, Lumineux et Vif
    And aucune case ne porte de fond perdu ni de trait

  Scenario: AC-8 - Quatre cartes en Personnalisé
    Given le papier Letter et Personnalisé à +20 · +15 %
    When je demande la planche couleur
    Then la page est en paysage
    And elle porte quatre cases dont la dernière est étiquetée "Actuel +20 · +15 %"
    And les cases tiennent dans la page avec au moins 7 mm de marge
```

### Couche data

```gherkin
Feature: NativePdfWriter — images corrigées

  Scenario: AC-4 - Neutre écrit le même PDF qu'avant
    Given un plan avec des sources JPEG et PNG, en Neutre
    When j'écris le PDF
    Then il est identique octet pour octet au PDF écrit sans correction

  Scenario: AC-3 - Un JPEG corrigé est réencodé
    Given un plan dont une case JPEG porte la correction Vif
    When j'écris le PDF
    Then l'image embarquée n'est pas le JPEG source
    And ses pixels décodés sont ceux de la source corrigée

  Scenario: AC-3 - Le fond perdu suit la correction
    Given une case à bordure dorée corrigée en Lumineux
    When j'écris le PDF
    Then le rectangle de fond perdu porte la couleur dorée corrigée

  Scenario: AC-9 - Textes WinAnsi
    Given une page avec le texte "proxyforge — Planche couleur · Nadier’s"
    When j'écris le PDF
    Then le flux contient les codes WinAnsi du tiret cadratin et de l'apostrophe
    And un caractère hors WinAnsi est écrit "?"
```

### Couche présentation

```gherkin
Feature: ForgeCubit — carte d'exemple et planche couleur

  Scenario: AC-5 - Pas de decklist, pas de réseau
    Given aucune decklist
    When l'onglet Rendu demande la carte d'exemple
    Then l'état reste "aucune" et le résolveur n'est pas appelé

  Scenario: AC-5 - La première carte non extra est retenue
    Given une decklist qui commence par un jeton puis Kambal
    When l'onglet Rendu demande la carte d'exemple
    Then l'état passe par "chargement" puis "prête" avec Kambal

  Scenario: AC-10 - Écriture puis ouverture
    Given une carte d'exemple prête et le préréglage Vif
    When je demande la planche couleur
    Then l'état passe par "en cours" puis "écrite"
    And le PDF est écrit sous "proxyforge-planche-couleur.pdf" dans le dossier de sortie
    And le fichier est ouvert

  Scenario: AC-10 - Échec
    Given une image introuvable
    When je demande la planche couleur
    Then l'état porte l'échec et sa raison
    And rien n'est ouvert

Feature: Réglages desktop — onglet Rendu

  Scenario: AC-6 - Trois onglets, Deck et Installation inchangés
    Given le panneau Réglages ouvert
    Then les onglets sont Deck, Rendu et Installation
    And l'onglet Deck montre les mêmes lignes qu'avant

  Scenario: AC-6 - Point sur l'onglet hors Neutre
    Given le préréglage Lumineux
    Then l'onglet Rendu porte un point

  Scenario: AC-7 - Sortie ZIP seule
    Given la sortie ZIP seule
    When j'ouvre l'onglet Rendu
    Then le groupe Couleur est grisé avec la note "Le ZIP garde les couleurs d’origine."
    And le bouton Planche couleur est inactif

Feature: Aperçu desktop — couleurs d'impression

  Scenario: AC-12 - Interrupteur masqué en Neutre
    Given le préréglage Neutre
    When j'ouvre l'Aperçu
    Then l'interrupteur "Couleurs d'impression" est absent

  Scenario: AC-12 - Vignettes corrigées
    Given le préréglage Vif et l'Aperçu ouvert
    When j'active "Couleurs d'impression"
    Then les vignettes de la grille passent par la correction
    And le pied affiche "Vignettes en couleurs d'impression" et "Vif · +15 · +25 %"

Feature: Réglages mobile

  Scenario: AC-11 - Pas d'onglet Rendu
    Given l'écran Réglages mobile
    Then les onglets sont Deck et Installation
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `color_correction.dart` | domaine | `test/features/forge/domain/color_correction_test.dart` | table de contrôle, identité, noir/blanc/gris, couleur pure, bornes |
| `print_settings.dart` | domaine | `test/features/forge/domain/models/print_settings_test.dart` | défaut Neutre, passage en custom, bornes et pas |
| `print_planner.dart` | domaine | `test/features/forge/domain/print_planner_test.dart` | `color` sur toutes les cases image, `colorSheetPlan` × 4 papiers × 3/4 cartes, textes |
| `jpeg_flattener.dart` | data | `test/features/forge/data/pdf/jpeg_flattener_test.dart` | JPEG neutre passe tel quel, JPEG corrigé réencodé, PNG alpha sur fond corrigé |
| `native_pdf_writer.dart` | data | `test/features/forge/data/pdf/native_pdf_writer_test.dart` | Neutre octet-identique, fond perdu corrigé, clé à 3 champs, textes WinAnsi |
| `forge_cubit.dart` | présentation | `test/features/forge/presentation/cubit/forge_cubit_color_test.dart` | setters, `loadRenderSample` (none / ready / failed / mémo / invalidation), `buildColorSheet` (succès, échec, double appui), interrupteur Aperçu |
| `settings_panel.dart`, `forge_page.dart` | présentation | `test/features/forge/presentation/forge_page_render_test.dart` | onglets, Deck inchangé, point, curseurs, grisés, emplacements vides, bouton |
| `run_summary.dart`, `preview_grid.dart` | présentation | `test/features/forge/presentation/forge_page_render_test.dart` | interrupteur, pied, vignettes corrigées |
| `mobile_settings_screen.dart` | présentation | `test/features/forge/presentation/mobile/mobile_settings_test.dart` | deux onglets |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| AC-1 | — | ColorCorrection × 4 | `color_correction_test` | `color_correction.dart` | — |
| AC-2 | Personnalisé | PrintSettings | `print_settings_test` | `print_settings.dart` | — |
| AC-3 | — | PrintPlanner AC-3, Writer AC-3 × 2 | `print_planner_test`, `jpeg_flattener_test`, `native_pdf_writer_test` | planner, flattener, writer | — |
| AC-4 | — | Writer AC-4 | `native_pdf_writer_test` | writer, flattener | — |
| AC-5 | vignettes | Cubit AC-5 × 2 | `forge_cubit_color_test` | cubit, state | — |
| AC-6 | onglets, groupe Couleur | Réglages AC-6 × 2 | `forge_page_render_test` | panel, segmented, slider, corrected_image | — |
| AC-7 | grisés | Réglages AC-7 | `forge_page_render_test` | panel | — |
| AC-8 | page planche | PrintPlanner AC-8 × 2 | `print_planner_test` | planner | — |
| AC-9 | page planche | Writer AC-9 | `native_pdf_writer_test` | writer | — |
| AC-10 | bouton + légende | Cubit AC-10 × 2 | `forge_cubit_color_test` | cubit | — |
| AC-11 | — | Mobile AC-11 | `mobile_settings_test` | mobile_settings_screen | — |
| AC-12 | Aperçu | Aperçu AC-12 × 2 | `forge_page_render_test` | run_summary, preview_grid, token_section | — |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-09-25 | Planche couleur ajoutée à la Planche de calibrage (maquette tour 1) | Planche couleur séparée, calibrage FT-057 inchangé | Maquette tour 2 |
| 2026-09-25 | Planche couleur au format et à l'orientation du deck | Toujours en paysage | § Variantes, AC-8 |
| 2026-09-25 | Passage en Personnalisé toujours depuis le préréglage affiché (contradictoire avec « valeurs gardées ») | Seulement au premier passage (curseurs à 0 · 0) ; ensuite les curseurs gardent leurs valeurs | § Variantes, AC-2 |
| 2026-09-25 | Segmenté Couleur à parts égales | Le segment choisi garde sa largeur (coche + « Personnalisé » tronqué sinon) | Contrat UI |
| 2026-09-25 | Textes de la planche avec apostrophe droite | Apostrophe typographique `’` comme le reste de l'app, écrite en WinAnsi `\222` | AC-8, AC-9 |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Test d'impression réel (couleur perçue après plastification) | valeurs de contrôle du calcul + planche couleur générée et rendue | l'utilisateur imprime la planche et ajuste les préréglages si besoin | |
| Texte aligné à droite de la planche : largeur Helvetica approchée (`0,52 × corps × longueur`, comme l'étiquette `Verso`) | le texte tombe quelques mm avant le bord du bloc de cartes | métriques Helvetica réelles si l'écart gêne | |

## Validation finale / preuves

- [x] `dart format .` — 234 fichiers, 0 modifié
- [x] `flutter analyze` — No issues found!
- [x] `flutter test` — `+630 -1` : seul échec `process_upscale_runner_test.dart: AC-7 - Kill`, instable et **préexistant** (échoue aussi sur l'arbre sans les changements de FT-060, déjà relevé à la QA de FT-059), hors périmètre
- [x] Design canonique figé : `refs/rendu/maquette/proxyforge-rendu.dc.html`
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-25 | **GO** — 12/12 AC | aucun (AC-7 Kill du lanceur d'upscale instable, hors périmètre) | `489a5b0` |

Preuves complémentaires (hors suite) : planche couleur réelle écrite avec
l'image Scryfall de Kambal (OTJ 211), A4 Personnalisé et Letter Vif, rendue
en PNG — 4 cartes en taille réelle, textes WinAnsi (`—`, `’`, `·`, `×`, `é`)
lisibles, Lumineux / Vif / Actuel visiblement plus clairs ; capture de
l'onglet Rendu (clair Vif, sombre Personnalisé) conforme à A2a / A3b.

## Hors scope

- **FT-061** : upscale de l'illustration (curseur, loupe, badge « cadre non
  reconnu », ligne `n cartes en upscale complet`, bande Upscale de la planche,
  upscale d'une carte à la demande, choix de la première carte au cadre
  reconnu).
- Mobile (onglet Rendu, correction sur mobile) : pas de maquette.
- Sauvegarde des réglages entre deux lancements.
- Profils ICC, correction par carte.
- Correction des vignettes des panneaux Impressions et Dos.

## Artefacts temporaires

- `refs/rendu/` : maquette canonique, **reste** jusqu'à remplacement (partagée
  avec FT-061).
- `plans/rendu-couleur/` : gitignored, jamais source de vérité.
