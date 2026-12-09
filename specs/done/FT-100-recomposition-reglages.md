---
id: FT-100
title: "Recomposition Forge, lot 6 — Réglages desktop"
status: done
priority: high
assigned_to: "Matéo"
assigned_agent: "Claude"
depends_on: [FT-099]
evolves: "FT-032, FT-036, FT-043, FT-055, FT-057, FT-059, FT-060, FT-063, FT-079, FT-081"
created: 2026-12-09
updated: 2026-12-09
started: 2026-12-09
completed: 2026-12-09
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-100 — Recomposition Forge, lot 6 : Réglages desktop

## Contexte

Lot 6 de la maquette `refs/maquette/`. Page
`forge-5-desktop-reglages.dc.html`, plans **S1** (Deck, Massicot), **S2**
(Deck, Silhouette, cartes en français), **S3** (Rendu par défaut), **S4**
(Rendu, couleur personnalisée), **S5** (Installation), sombre et clair.
Le panneau `SettingsPanel` (480 px à droite, voile sur l'écran) garde ses
trois onglets et toutes ses actions. Seuls la mise en page, la typographie
et la copy suivent la maquette.

## Décisions de Matéo (2026-12-09)

- Papier : « **Garder le menu** ». La ligne « Papier » ouvre le groupe
  Impression, au style de la maquette. Le moteur ne change pas.
- Notes : « **Garder celles qui informent** ». Restent :
  - le bord de retournement du recto-verso (FT-055) ;
  - les consignes et gabarits Silhouette (FT-081) ;
  - l'état des planches (écriture, écrite, impossible) ;
  - « Upscale désactivé dans Installation. » ;
  - « N cartes en upscale complet ».

  Partent les phrases fixes que la maquette ne dessine pas : aide « Ne pas
  upscaler », note de langue, note du dos, phrase « Désactivé : le verso
  occupe l'emplacement suivant. », phrase des traits et repères du
  recto-verso.
- Paire Avant / Après : « **La garder** ». Elle reste sous « Couleur
  d'impression », au style de la charte. L'aperçu Original / Rendu de S3 est
  une fonction nouvelle (règle 3) et aura sa spec.
- Pages imprimées S6 et S7 : « **Hors lot, spec à part** ».

## Hiérarchie des sources

1. Décisions de Matéo ci-dessus et décisions livrées (règle 2).
2. Maquette, plans S1 à S5.
3. Charte `refs/maquette/forge-1-charte.dc.html`, `ForgeColors`,
   `ForgeSize`.
4. Comportements livrés pour tout état non dessiné (règle 1).

## Périmètre

- **Dedans (desktop et web large, widget partagé) :**
  - le panneau : en-tête, onglets ;
  - l'onglet Deck : Impression, Dos de carte, Langue des cartes, planche de
    calibrage ;
  - l'onglet Rendu : illustration, couleur, planche couleur ;
  - l'onglet Installation : dossier, moteur, cache, À propos ;
  - `ForgeSlider`, restylé.
- **Cubit :** rien ne change.
- **Dehors :**
  - le mobile (lot 7), qui garde `MobileSettingsScreen` et
    `calibrationNote` ;
  - les Réglages propres au web (lot 8) ;
  - les PDF de test S6 et S7 (décision) ;
  - l'aperçu Original / Rendu (règle 3) ;
  - le groupe « Designs perso » de S5 (règle 3, arbitrage 3) ;
  - les dos « Officiel / PROXY / NOT FOR SALE » de S1 (règle 2, arbitrage
    2) ;
  - les traits de coupe « Verso / Les deux » (FT-081, règle 2).

## Contrat UI / copy / responsive

Panneau de 480 de large, fond `sf`, filet gauche `bd`, ombre Forge (inchangé).

### Commun

| Élément | Rendu |
|---|---|
| En-tête | hauteur 56, marges 24 / 10, filet bas `bd` : « Réglages » `title` gras `fg1`, croix 32 `fg1` |
| Onglets | marges 14 / 24, filet bas `bd` ; `ForgeSegmented` égal, pleine largeur ; point sur Rendu (inchangé) |
| Corps | marges 16 / 24, `spacing` 10, défile si besoin |
| Titre de groupe | `body` gras `fg1`, casse normale (plus de majuscules 11 `fg4`) |
| Ligne | libellé `body` `fg3` à gauche, contrôle à droite (segmenté 32) |
| Séparateur | 1 px `bd`, 2 de marge verticale |
| Note | `caption` `fg3`, interligne 1,5 |
| Bouton de planche | secondaire 32 (`.flat`), sans icône, suivi de sa phrase `caption` `fg3` sur la même ligne |
| Grisé | opacité 0,45, inerte (inchangé) |

### Deck (S1, S2)

Ordre :

1. Le groupe **Impression**, qui contient dans l'ordre :
   - Papier (menu, décision) ;
   - Découpe ;
   - Fond perdu ;
   - la ligne de grille ;
   - Recto-verso ;
   - Traits de coupe ;
   - Traits aux cartes ;
   - la note.
2. Séparateur.
3. **Dos de carte**.
4. Séparateur.
5. **Langue des cartes**.
6. Séparateur.
7. **Planche de calibrage**.

| Élément | Rendu |
|---|---|
| Papier | menu 130 × 32 (champ `.fld` : fond `sf`, filet `bd`, chevron `fg3`), valeur `body` |
| Découpe | « Massicot · Presse · Silhouette », marges 10 |
| Fond perdu | « 0 · 1 · 2 · 3 mm », marges 12 ; grisé en Silhouette (FT-081) |
| Ligne de grille | mono `caption` `fg3`, alignée à droite, collée à Fond perdu : « A4 portrait · 3 × 3 → 9 cartes par feuille » ; feuille coupée : « A3 portrait · 2 × (3 × 3) → 18 cartes par feuille » |
| Recto-verso | « Désactivé · Bord long · Bord court » |
| Traits de coupe | « Recto · Aucun » ; grisé en Silhouette |
| Traits aux cartes | « Aucun · Droits · Arrondis » ; grisé en Silhouette ou sans traits |
| Note | phrase du retournement (FT-055) ; en Silhouette, consignes et gabarits (FT-081) ; rien d'autre |
| Dos de carte | titre ; cases de 72 (`spacing` 14) : vignette 48 × 67 au rayon de carte, libellé `caption` dessous (`fg1` gras si choisi, sinon `fg3`) ; choisi : filet 2 `fg1` à 2 px autour ; « Personnalisée… » : tirets 1 `fg3`, « + » `fg3` ; groupe grisé sans recto-verso (inchangé) ; nom du fichier perso + croix (inchangé) |
| Langue des cartes | une ligne : « Langue des cartes » `body` gras `fg1`, menu 200 × 32 à droite (nom de la langue, chevron) ; le menu ouvert garde le code et « par défaut » |
| Planche de calibrage | bouton « Planche de calibrage » + « Vérifie l'échelle à 100 % et l'alignement recto-verso. » ; pendant l'écriture et après : l'état FT-057 à la place de la phrase |

### Rendu (S3, S4)

| Élément | Rendu |
|---|---|
| Illustration | ligne titre « Upscale de l'illustration » gras + valeur « 100 % » mono `caption` à droite ; curseur pleine largeur ; « Texte seul » / « Toute la carte » `caption` `fg3` ; note FT-063 (ou « Upscale désactivé dans Installation. ») ; « N cartes en upscale complet » ; grisé sans upscale (inchangé) |
| Couleur | ligne titre « Couleur d'impression » gras + résumé mono `caption` `fg3` à droite, **toujours** (« 0 · 0 % », « +15 · +25 % ») ; segmenté égal « Neutre · Lumineux · Vif · Personnalisé » |
| Personnalisé | pour chaque réglage : ligne « Tons moyens » `body` `fg3` + valeur mono `caption` `fg1` à droite (« +15 », « +25 % »), puis le curseur |
| Note de couleur | sous le segmenté, sauf en Personnalisé (S4) |
| Avant / Après | la paire (décision), sous la note ou les curseurs |
| Planche couleur | bouton « Planche couleur » + « Imprimez, plastifiez, comparez, puis choisissez ci-dessus. » ; sans deck, en écriture ou écrite : l'état FT-060 à la place |

Curseur (`ForgeSlider`) : piste 2 (`fg1` remplie, `bd` vide), poignée
carrée 16 `paper` à filet 2 `fg1`, hauteur 20. Le libellé et la valeur
passent au-dessus (ligne titre), plus à gauche et à droite.

### Installation (S5)

| Élément | Rendu |
|---|---|
| Dossier de sortie | titre ; ligne : champ (mono `caption`, chemin ou « Aucun chemin ») + « Modifier… » secondaire 32 avec icône dossier |
| Moteur d'upscale | titre ; icône ok + « Intégré à l'application » `body` ; nom du modèle mono `caption` `fg3` (« realesrgan-x4plus ») ; indisponible : icône alerte + « Moteur d'upscale indisponible » `er` ; case « Ne pas upscaler » (FT-043, règle 2), sans son aide |
| Cache des images | titre « Cache des images » ; chemin mono `caption` puis « 1,3 Go · 412 images » `caption` `fg3`, « Vider le cache » secondaire 32 à droite |
| À propos | titre ; nom et version mono `caption` ; copyright, attributions, source du moteur `caption` ; « Licences » secondaire 32 (FT-036, obligation légale, règle 2) |

### Copy figée

« Réglages », « Deck », « Rendu », « Installation », « Impression »,
« Papier », « Découpe », « Fond perdu », « A4 portrait · 3 × 3 → 9 cartes
par feuille », « Recto-verso », « Désactivé », « Bord long », « Bord
court », « Traits de coupe », « Traits aux cartes », « Dos de carte »,
« Langue des cartes », « Planche de calibrage », « Vérifie l'échelle à
100 % et l'alignement recto-verso. », « Upscale de l'illustration »,
« Texte seul », « Toute la carte », « Couleur d'impression », « Tons
moyens », « Vibrance », « Planche couleur », « Imprimez, plastifiez,
comparez, puis choisissez ci-dessus. », « Dossier de sortie »,
« Modifier… », « Moteur d'upscale », « Intégré à l'application », « Ne
pas upscaler », « Cache des images », « Vider le cache », « À propos »,
« Licences ».

### Copy interdite (panneau desktop)

- « Détecté automatiquement » ;
- « Langue préférée » (comme libellé de ligne) ;
- la note de langue (« S'applique aux cartes… ») ;
- « Les cartes sont utilisées telles quelles… » ;
- « Désactivé : le verso occupe l'emplacement suivant. » ;
- « Dos … sur tous les versos vides. » ;
- « Repères d'angle au recto. » ;
- « Feuille d'essai recto-verso, sans carte… » ;
- « court » seul ;
- les titres en majuscules (« IMPRESSION ») ;
- « Cache » seul comme titre.

## Invariants de cohérence

- Toutes les actions et clés existantes sont conservées : `paperMenu`,
  `languageMenu`, `backNone`, `backPreset`, `backImageButton`,
  `backImageClear`, `calibrationButton`, `colorSheetButton`,
  `illustrationUpscale`, `colorMidtones`, `colorVibrance`,
  `settingsSkipUpscale`, `settingsClose`, `settingsTabDot`.
- Les grisés FT-081 (Silhouette), FT-059 (sans traits), FT-063 (sans
  upscale) et du dos (sans recto-verso) sont inchangés.
- L'orange (`pr`) n'apparaît pas dans le panneau.
- Le mobile ne change pas : `calibrationNote`, `duplexLabel` du mobile et
  `gridIndication` gardent leur texte s'ils y servent.

## Critères d'acceptation

- [x] AC-1 Commun :
      - en-tête 56, « Réglages » en `title` gras ;
      - titres de groupe en `body` gras, casse normale ;
      - lignes libellé `body` `fg3` ;
      - séparateurs ;
      - `ForgeSize` partout (garde-fou).
- [x] AC-2 Deck :
      - ordre Impression (Papier, Découpe, Fond perdu, ligne de grille,
        Recto-verso, Traits de coupe, Traits aux cartes, note), puis Dos de
        carte, Langue des cartes, planche de calibrage ;
      - ligne de grille « A4 portrait · 3 × 3 → 9 cartes par feuille » ;
      - « Bord court » ;
      - copy interdite absente.
- [x] AC-3 Notes du Deck :
      - recto-verso actif → phrase du retournement ;
      - Silhouette → consignes et gabarits, Fond perdu, traits et traits aux
        cartes grisés ;
      - recto-verso désactivé → pas de note.
- [x] AC-4 Dos de carte :
      - cases 72, vignettes 48 × 67, libellé dessous, filet 2 du choisi ;
      - « Personnalisée… » en tirets ;
      - les actions sont inchangées (aucun, préréglage, image, croix).
- [x] AC-5 Langue des cartes : une ligne, libellé gras, menu de 200 qui
      change la langue préférée.
- [x] AC-6 Planches : bouton secondaire et phrase sur une ligne, et l'état
      remplace la phrase (calibrage en écriture et écrit ; planche couleur
      sans deck, en écriture et écrite).
- [x] AC-7 Rendu :
      - illustration : valeur en titre, curseur, bornes, notes ;
      - couleur : résumé toujours affiché ;
      - Personnalisé : libellé et valeur au-dessus de chaque curseur, et le
        curseur appelle son action ;
      - pas de note de couleur en Personnalisé ;
      - paire Avant / Après conservée.
- [x] AC-8 Installation :
      - dossier dans un champ + « Modifier… » ;
      - « Intégré à l'application » + modèle ;
      - indisponible ;
      - « Ne pas upscaler » sans aide ;
      - « Cache des images » ;
      - À propos et « Licences » conservés.
- [x] AC-9 Non-régressions :
      - mobile (`mobile_settings_test`) ;
      - web (Réglages web) ;
      - FT-055, FT-057, FT-059, FT-060, FT-063, FT-079 et FT-081.
- [x] AC-10 Garde-fous et captures :
      - `settings_panel.dart` dans `_recomposed` (journal : le curseur n'a
    plus de texte) ;
      - captures S1 à S5, sombre et clair, dans `refs/maquette/qa/ft100/`.
- [x] AC-11 Qualité :
      - format sans changement ;
      - analyse au niveau de base ;
      - suite verte (hors dette « Kill ») ;
      - builds macOS debug et web.

## Cible de convergence

Les captures de `tool/qa/ft100_reglages_captures_test.dart` sont comparées
aux plans S1 à S5 : même structure, mêmes textes, mêmes tailles.

Écarts tolérés :
- les lignes gardées par décision (Papier, Traits aux cartes, case « Ne pas
  upscaler », À propos) ;
- les dos de l'app ;
- la paire Avant / Après ;
- la ligne de grille calculée (S2 dessine une Silhouette « A3 · 2 × (2 ×
  4) » que l'app ne produit pas).

## Arbitrages de l'agent (validés par Matéo le 2026-12-09)

1. **Silhouette** (S2) : la maquette ne grise rien et dessine une grille A3
   en bandes. On garde FT-081 : la grille est calculée, et Fond perdu,
   traits et traits aux cartes sont grisés.
2. **Dos de carte** : la maquette dessine « Officiel · PROXY · NOT FOR
   SALE · Image… ». On garde « Aucune · Classique · Classique uni · Proxy ·
   Personnalisée… » (règle 2), au gabarit de la maquette.
3. **Groupe « Designs perso »** de S5 (« 3 images, copiées dans
   l'application » + « Mes designs ») : hors lot. Aujourd'hui Mes designs
   ne se charge et ne se gère que dans l'Aperçu. L'ouvrir depuis les
   Réglages sans deck est une fonction nouvelle (règle 3).
4. **Traits de coupe** : « Recto · Aucun » (FT-081, jamais au verso) au
   lieu des quatre choix de la maquette.
5. **Moteur** : le chemin du binaire n'est plus affiché ; le nom du modèle
   le remplace (S5).
6. **Le Deck défile** : Papier, Traits aux cartes et la note (décisions)
   ajoutent trois lignes ; Langue des cartes et la planche de calibrage
   passent sous le pli à 680 (S1 tient sans défiler).
7. **Couleur** : le segment choisi garde sa largeur (coche + « Personnalisé »)
   au lieu de quatre parts égales, sinon « Personnalisé » est coupé.

## Preuve du rouge (P3, 2026-12-09)

`test/features/forge/presentation/settings_view_test.dart` (3 tests de
copy, 14 d'écran) ne compile pas : `dart analyze` signale cinq symboles
absents (`gridSlug`, `settingsPrintNote`, `calibrationInlineHelp`,
`calibrationInlineNote`, `cacheGroupTitle`, renommé `cacheImagesTitle` en P5). Le garde-fou
`forge_scale_guard_test.dart`, étendu à `settings_panel.dart` et
`forge_slider.dart`, échoue (« 16 hors échelle »).

## Journal de pivot

| Date | Écart | Raison |
|---|---|---|
| 2026-12-09 | `cacheImagesTitle` au lieu de `cacheGroupTitle` | le mobile a déjà `cacheGroupTitle` (« CACHE ») : le nom ambigu cassait l'écran mobile |
| 2026-12-09 | `forge_slider.dart` hors de `_recomposed` | le curseur n'a plus de texte (libellé et valeur posés par le panneau) ; le garde-fou exige au moins un texte |
| 2026-12-09 | Filet du dos choisi en bordure à 2 px (padding 4) plutôt qu'en anneau d'ombre | garde-fou FT-091 : pas d'anneau `BoxShadow` à `spreadRadius` |
| 2026-12-09 | `ForgeSegmented` inchangé (13 gras, coche sur le choisi) | widget partagé par cinq écrans recomposés ; S1 dessine 14 sans coche — à trancher pour tous les lots ensemble |
| 2026-12-09 | Libellé des cases du dos jusqu'à 100 de large (déborde de 14 de chaque côté) | « Personnalisée… » ne tient pas en 72 |
| 2026-12-09 | Segmenté de couleur sans parts égales | coche + « Personnalisé » coupés en quatre parts ; arbitrage 7 |
| 2026-12-09 | Banc FT-100 : vignette « Après » mise en cache avant de monter la page | `CorrectedImage` se calcule hors de l'horloge factice ; sans ça la capture ne finit pas |
| 2026-12-09 | Tests resynchronisés : `forge_page_test` (titres en casse normale, ligne de grille, « Bord court », notes du dos et de l'aide « Ne pas upscaler » absentes, modèle au lieu de « Détecté automatiquement »), `language_widgets_test` (ligne « Langue des cartes », sans note), `forge_page_render_test` (résumé en Personnalisé), `forge_page_illustration_test`, `forge_accent_rule_test` (curseur sans libellé) | copy et mise en page figées par la spec |

## Validation finale / preuves

- Tests FT-100 : `settings_view_test.dart`, 17 tests verts (3 de copy, 14
  d'écran).
- Suite : `flutter test` → « +1728 -1 », le seul échec est la dette connue
  « AC-7 - Kill » (`process_upscale_runner_test.dart`).
- Format : « Formatted 467 files (0 changed) ».
- Analyse : « 145 issues found », toutes `deprecated_member_use` (143 + le
  test FT-100 et le banc de captures, qui importent material).
- Builds : `flutter build macos --debug` et `flutter build web` OK.
- Captures (`tool/qa/ft100_reglages_captures_test.dart`, 960 × 680, polices
  embarquées) : `refs/maquette/qa/ft100/{s1-deck-massicot,s1b-deck-bas,
  s2-deck-silhouette-fr,s2b-deck-silhouette-fr-bas,s3-rendu,s4-rendu-perso,
  s5-installation}-{dark,light}.png`, comparées aux plans S1 à S5 :
  structure, textes et tailles conformes ; écarts des décisions et des
  arbitrages seulement.

| Date | Verdict | Par | Réserves |
|---|---|---|---|
| 2026-12-09 | **GO** (AC-1 à AC-11) | agent | Fenêtre réelle non vue |

### Clôture (P7, 2026-12-09)

Matéo a validé les sept arbitrages (« Oui, lot 7 »). Lot suivant : lot 7,
mobile. Non fusionné dans main : la branche `ft/maquette-forge` porte les
lots à la suite.
