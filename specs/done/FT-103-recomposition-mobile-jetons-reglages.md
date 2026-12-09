---
id: FT-103
title: "Recomposition Forge, lot 7c — mobile : jetons du deck et Réglages"
status: done
priority: high
assigned_to: "Matéo"
assigned_agent: "Claude"
depends_on: [FT-102]
evolves: "FT-022, FT-047, FT-048, FT-049, FT-050, FT-055, FT-057, FT-058, FT-060, FT-079, FT-081, FT-099"
created: 2026-12-09
updated: 2026-12-09
started: 2026-12-09
completed: 2026-12-09
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-103 — Recomposition Forge, lot 7c : jetons du deck et Réglages mobiles

## Contexte

C'est le troisième des quatre lots mobiles (FT-101 à FT-104).

Il porte sur la page `forge-6-mobile.dc.html`, plans :
- **MB11** : jetons du deck, dans l'Aperçu ;
- **MB12** : Réglages.

Les plans sont en sombre et en clair, sur un téléphone de 390 × 844.

## Décisions de Matéo (2026-12-09)

- **Jetons (MB11)** : « **Les garder, comme desktop** ». Les jetons passent
  dans la grille de l'Aperçu, comme sur desktop (FT-099). L'écran Jetons à
  part (FT-049) et la ligne « Jetons » du Repos (gardée par FT-101)
  disparaissent. La maquette ne dessine ni le mode Simple face / Recto-verso
  ni le choix du dos : on les garde (segmenté, lien « Ajouter un dos » /
  « Changer le dos » sur la tuile, feuille du dos).
- **Couleur d'impression (MB12)** : « **Oui, préréglages seuls** ». Une
  ligne « Couleur d'impression » ouvre le choix Neutre, Lumineux ou Vif, sans
  curseurs ni planche couleur. Le réglage s'applique déjà aux PDF du mobile.

## Hiérarchie des sources

1. Décisions de Matéo ci-dessus et décisions livrées (règle 2), dont :
   - « le menu Papier reste, en tête du groupe » (FT-100) ;
   - la planche de calibrage (FT-057) ;
   - le mode Silhouette et ses rangées inertes (FT-081).
2. Maquette, plans MB11 et MB12.
3. Charte, `ForgeColors`, `ForgeSize`, et la section Jetons desktop
   recomposée en FT-099 (`TokenTile`, `QtyBadge`).
4. Comportements livrés pour tout état non dessiné (règle 1) :
   - détection des jetons en cours ;
   - jeton recto-verso (« Déjà recto-verso ») ;
   - feuille du dos (`BackPickerSheet`) ;
   - feuille des impressions d'un jeton ;
   - notes du groupe Impression ;
   - langue préférée absente (web étroit sans `onPreferredLanguage`).

## Périmètre

- **Dedans :**
  - `MobilePreviewScreen` : sous-titre, section Jetons en fin de grille,
    feuille du dos ;
  - `TokenTile` : variante tactile (compteur 36, case 44) ;
  - `MobileHomeScreen` : retrait de la ligne Jetons ;
  - `MobileForgePage` : retrait de l'écran Jetons, câblage des nouveaux
    réglages ;
  - `MobileSettingsScreen` : liste unique en trois groupes.
- **Cubit :** rien ne change (`setCutMarks`, `setColorPreset`,
  `toggleTile`, `setPairQty` existent).
- **Dehors :**
  - « Envoyer aux jetons thermiques » (MB11) : fonction nouvelle, règle 3 ;
  - « Proposer l'impression à la fin » (MB12) : impression directe mobile,
    règle 3 ;
  - jetons thermiques TH1 à TH5 (FT-104) ;
  - web large (lot 8).

## Contrat UI / copy / responsive

### MB11 — Jetons du deck

| Élément | Rendu |
|---|---|
| Barre | sous-titre « 18 cartes · 22 exemplaires · 2 jetons » : le nombre de jetons cochés (sans leurs exemplaires), rien sans jeton coché |
| Section | après les cartes, rangée entière de la grille, marges de la grille |
| En-tête | hauteur 48, filet bas `bd` : « Jetons » `body` gras ; méta `body` `fg3` qui prend la place (« 2 détectés · 2 à imprimer », en recto-verso la méta desktop des paires ; en détection « Détection… ») ; lien « Tout décocher » (« Tout cocher » si aucun n'est coché) `body` souligné, zone 44 |
| Mode | sous l'en-tête, à 12 : segmenté Simple face · Recto-verso (`MobileTabs`), caché pendant la détection |
| Grille | 2 colonnes, colonnes à 12, rangées à 14, marge haute 14 : `TokenTile` tactile |
| Tuile | image 63:88 ; case 18 en haut à gauche (zone 44) ; `QtyBadge` `×n` en haut à droite dès 2 ; nom `body` sur une ligne ; code mono `caption` `fg3` + point « modifiée » ; compteur `− n +` de 36 de haut, cases de 36 ; en recto-verso, lien « Ajouter un dos » / « Changer le dos » 44 de haut ; jeton décoché à 40 % |
| Aide | à 12 sous la grille, `caption` `fg3` : « Les jetons restent en anglais. Ajoutez les vôtres dans la decklist sous une ligne `// Jetons`. », le repère en mono |
| Feuille du dos | `BackPickerSheet` sur voile `scrim` (inchangée) |
| Pied | inchangé (aide + « Forger ») |

### MB12 — Réglages

| Élément | Rendu |
|---|---|
| Barre | `MobileTopBar` : hauteur 56, filet bas, chevron 44, « Réglages » `title` gras |
| Liste | une seule liste défilante, marges 0 / 16 / 16, plus d'onglets |
| Titre de groupe | `body` gras `fg1`, marge haute 16, sans capitales |
| Ligne | hauteur 50 au moins, filet bas `bd` : libellé `body` `fg1` ; valeur `body` `fg3` + chevron `fg3` ; toute la ligne ouvre sa feuille de choix |
| Impression | Papier (A4), Découpe (Massicot), Fond perdu (1 mm), Recto-verso (Bord long), Traits de coupe (Recto), Traits aux cartes (Droits), Dos de carte (Officiel) |
| Recto-verso | une ligne, valeur « Non », « Bord long » ou « Bord court », feuille à trois choix ; plus d'interrupteur ni de ligne « Sens de retournement » |
| Dos de carte | la ligne ouvre une feuille avec les tuiles du dos actuelles ; inerte et atténuée sans recto-verso |
| Silhouette | Fond perdu, Traits de coupe et Traits aux cartes inertes et atténués (FT-081) ; sans traits de coupe, Traits aux cartes aussi |
| Notes et calibrage | sous le groupe, `caption` `fg3` : notes actuelles (découpe, recto-verso, gabarits Silhouette), puis « Planche de calibrage » secondaire 44 et sa note |
| Cartes | Langue des cartes (Anglais) si la langue se règle ; Couleur d'impression (Neutre) |
| Fichiers | Enregistrer les PDF dans (valeur, sans chevron ni action) ; Images Scryfall (« 312 Mo ») qui ouvre une feuille avec le détail du cache et « Vider le cache » |
| Upscale | une ligne `caption` `fg3`, marge haute 12 : « Upscale indisponible sur mobile : il reste réservé à proxyforge Desktop. » |

### Copy figée

- « N cartes · M exemplaires · K jetons » (« 1 jeton ») ;
- « Jetons », « Tout décocher », « Tout cocher » ;
- « N détectés · K à imprimer » (copy desktop) ;
- « Simple face », « Recto-verso » ;
- « Ajouter un dos », « Changer le dos », « Déjà recto-verso » ;
- « Les jetons restent en anglais. Ajoutez les vôtres dans la decklist sous
  une ligne // Jetons. » ;
- « Réglages », « Impression », « Cartes », « Fichiers » ;
- « Papier », « Découpe », « Fond perdu », « Recto-verso », « Non »,
  « Bord long », « Bord court », « Traits de coupe », « Recto », « Aucun »,
  « Traits aux cartes », « Dos de carte » ;
- « Langue des cartes », « Couleur d'impression », « Neutre », « Lumineux »,
  « Vif » ;
- « Enregistrer les PDF dans », « Images Scryfall », « Vider le cache » ;
- « Upscale indisponible sur mobile : il reste réservé à proxyforge
  Desktop. »

### Copy interdite (mobile)

- « Forger N cartes + M jetons » ;
- « JETONS », « IMPRESSION », « IMAGE DU DOS », « FICHIERS », « CACHE »,
  « UPSCALE » ;
- « Deck », « Installation » (onglets) ;
- « Sens de retournement » ;
- « Langue préférée » ;
- « Envoyer aux jetons thermiques », « Proposer l'impression à la fin ».

## Invariants de cohérence

- Les actions restent : cocher, quantité, mode, dos, impressions d'un
  jeton, Forger, tous les réglages déjà présents, calibrage, vider le cache.
- Les jetons se pilotent comme sur desktop : `toggleTile`, `toggleToken`,
  `setPairQty`, `setAllTokens`, `setTokenDuplex`, `openBackPicker`,
  `setTokenBack`, `openCard`.
- La tuile tactile garde les clés `ForgeKeys` de la tuile desktop
  (`tokenCheckbox`, `tokenMinus`, `tokenPlus`, `tokenStepper`,
  `tokenBackAction`, `tokenImage`, `tokenQty`).
- Les clés de lignes restent : `settingsBack`, `rowPaper`, `rowBleed`,
  `rowCutLayout`, `rowCardMarks`, `rowLanguage`, `calibrationButton`,
  `clearCacheButton`, `backTile(p)`, `backTileNone`, `backTileCustom` et les
  clés d'options.
- `tokensCheckAll` (le lien « Tout décocher ») et `tokenModeTab(mode)`
  restent ; `tokenHeader` et `tokenHint` arrivent.
- Nouvelles clés de lignes : `rowDuplex`, `rowCutMarks`, `rowBack`,
  `rowColor`, `rowCache`, et les options `duplexOption`, `cutMarksOption`,
  `colorOption`.
- `rowTokens`, `settingsTab`, `duplexSwitch`, `rowDuplexEdge` et les clés de
  l'écran Jetons (`tokensBack`, `tokensForgeButton`, `tokenStyle`,
  `tokenBack`, `tokenCheck`, `tokenPlus`, `tokenMinus`) disparaissent.
- Le web étroit hérite des mêmes écrans. La feuille Recto-verso montre les
  trois choix, ce qui remplace le « bord court à l'activation » du web
  (FT-087).
- L'orange ne sert qu'à « Forger » et à la carte ou au jeton ouvert.

## Critères d'acceptation

- [x] AC-1 MB11 section :
      - sous-titre « … · 2 jetons » ;
      - section « Jetons » après les cartes, en-tête 48 avec méta et
        « Tout décocher » ;
      - segmenté Simple face · Recto-verso ;
      - aide `// Jetons` ;
      - pas d'écran Jetons ni de ligne Jetons au Repos.
- [x] AC-2 MB11 tuile :
      - case, `×n`, nom `body`, code mono ;
      - compteur 36 ; `−` et `+` appellent `setPairQty` ;
      - case : `toggleTile` (coché) ou `toggleToken` (décoché) ;
      - image : `openCard`, la feuille des impressions s'ouvre ;
      - en recto-verso, le lien du dos appelle `openBackPicker` et la
        feuille du dos s'affiche.
- [x] AC-3 MB12 liste :
      - barre 56, plus d'onglets ;
      - groupes « Impression », « Cartes », « Fichiers » en `body` gras ;
      - lignes de 50 au moins, valeur `fg3` + chevron ;
      - copy interdite absente.
- [x] AC-4 MB12 Impression :
      - ligne Recto-verso à trois choix (`setDuplex`) ;
      - Traits de coupe (`setCutMarks`) ;
      - Dos de carte ouvre la feuille des tuiles, inerte sans recto-verso ;
      - Silhouette rend les rangées concernées inertes ;
      - calibrage présent.
- [x] AC-5 MB12 Cartes et Fichiers :
      - Langue des cartes (`setPreferredLanguage`), absente sans
        `onPreferredLanguage` ;
      - Couleur d'impression à trois choix (`setColorPreset`) ;
      - Images Scryfall ouvre une feuille « Vider le cache »
        (`clearCache`) ;
      - note d'upscale sur une ligne.
- [x] AC-6 Non-régressions :
      - détection en cours ;
      - jeton déjà recto-verso ;
      - feuille des impressions d'un jeton ;
      - papier, fond perdu, découpe, traits aux cartes ;
      - dos personnalisé ;
      - web étroit.
- [x] AC-7 Garde-fous et captures :
      - fichiers recomposés dans `_recomposed` ;
      - captures MB11 et MB12, sombre et clair, dans
        `refs/maquette/qa/ft103/`.
- [x] AC-8 Qualité :
      - format sans changement ;
      - analyse au niveau de base, sans avertissement ;
      - suite verte (hors dette « Kill ») ;
      - builds macOS debug et web.

## Cible de convergence

Les captures de `tool/qa/ft103_mobile_jetons_reglages_captures_test.dart`
sont comparées aux plans : même structure, mêmes textes, mêmes tailles.

Écarts tolérés :
- les images des fixtures ;
- le segmenté et le lien du dos (décision de Matéo) ;
- la ligne Papier, les notes et le calibrage (décisions livrées) ;
- les deux fonctions hors périmètre.

## Arbitrages de l'agent (validés par Matéo le 2026-12-09, « go 7d »)

1. **Papier gardé** en tête du groupe Impression (décision FT-100), et la
   ligne Découpe ne montre que la découpe (« Massicot »), pas
   « Massicot · A4 ».
2. **Recto-verso sur une ligne** à trois choix (Non, Bord long, Bord
   court), comme la maquette : l'interrupteur et la ligne « Sens de
   retournement » disparaissent.
3. **Traits aux cartes gardés** sous Traits de coupe (non dessinés,
   règle 2) ; Traits de coupe arrive sur mobile, comme sur desktop.
4. **Dos de carte** : une ligne qui ouvre une feuille avec les tuiles
   actuelles, au lieu du groupe « Image du dos ».
5. **Notes et calibrage** gardés sous le groupe Impression (non dessinés,
   décisions livrées).
6. **Enregistrer les PDF dans** : ligne sans chevron, puisqu'elle n'ouvre
   rien.
7. **Images Scryfall** : la valeur montre la taille ; la ligne ouvre une
   feuille avec le détail et « Vider le cache ».
8. **Section Jetons** : `TokenTile` desktop en variante tactile, plutôt
   qu'une tuile mobile à part.
9. **Sous-titre** : « · K jetons » compte les jetons cochés, sans leurs
   exemplaires, comme la maquette (« 2 jetons » pour Treasure ×3 et
   Soldier).
10. **Hors lot** : « Envoyer aux jetons thermiques » et « Proposer
    l'impression à la fin », deux fonctions nouvelles (règle 3), à
    proposer en specs.

## Preuve du rouge (P3, 2026-12-09)

`test/features/forge/presentation/mobile/mobile_jetons_reglages_test.dart`
(1 test de copy, 15 d'écran) ne compile pas : `dart analyze` signale 30
erreurs, dont :
- le paramètre `tokens` de `mobilePreviewSubtitle` ;
- `mobileTokenHintText`, `mobileUpscaleLine`, `duplexValueLabel`,
  `cacheSizeValue` ;
- `MobileKeys.tokenHeader`, `tokenHint`, `rowDuplex`, `rowCutMarks`,
  `rowColor`, `rowCache`, `duplexOption`, `cutMarksOption`, `colorOption`.

Le garde-fou `forge_scale_guard_test.dart`, étendu à
`mobile_settings_screen.dart` et à la future `mobile_token_section.dart`,
échoue (`ForgeText.ui(17` hors échelle).

## Journal de pivot

| Date | Écart | Raison |
|---|---|---|
| 2026-12-09 | `TokenTile` prend `touch` : compteur 36 à cases de 36, case cliquable 44, lien du dos 40, légende `touchCaptionHeight` | Arbitrage 8 ; le desktop ne change pas. |
| 2026-12-09 | La section s'ouvre en Recto-verso quand c'est le mode du deck (défaut `tokenDuplex: true`), avec les liens du dos ; MB11 dessine le simple face | Comportement livré (règle 1), et décision de Matéo de garder le mode. |
| 2026-12-09 | La clé `rowBack` sert à la ligne Dos de carte des Réglages ; elle reste aussi sur la ligne Recto-verso du Repos web | Deux écrans qui ne coexistent jamais. |
| 2026-12-09 | La ligne Jetons disparaît aussi du Repos web (branche web de `MobileHomeScreen`) | L'écran Jetons n'existe plus ; elle aurait ouvert l'Aperçu. |
| 2026-12-09 | `MobileSettingsScreen` perd `duplexOn` : le bord court du web (FT-087) se choisit dans la feuille Recto-verso ; `mobile_web_test` resynchronisé | MB12, ligne à trois choix. |
| 2026-12-09 | `MobileTopBar` prend `backKey` (`settingsBack` dans les Réglages) | Garder la clé existante. |
| 2026-12-09 | `mobile_token_row.dart` ne garde que `TokenCounter` | Utilisé par les jetons thermiques (FT-104). |
| 2026-12-09 | Feuilles d'options (`showMobileOptionSheet`) inchangées ; les feuilles Dos de carte et Images Scryfall prennent le cadre de FT-102 | Feuille d'options non dessinée sur cette page. |
| 2026-12-09 | « Vider » devient « Vider le cache » | Le bouton est seul dans sa feuille. |
| 2026-12-09 | Retirés : `MobileTokensScreen`, `MobileTokenRow`, `mobile_tokens_test.dart`, les tests FT-050 de la ligne Jetons, `tokenBackLabel`, `creatorsLabel`, `forgeTokensLabel`, `forgeCountLabel`, `detectedCountLabel`, `tokensRowValueFor`, `tokensRowValue`, `rowTokensLabel`, `tokensTitle`, les titres en capitales, la copy de l'encart upscale, et les clés `rowTokens`, `settingsTab`, `duplexSwitch`, `rowDuplexEdge`, `duplexEdgeOption`, `tokensBack`, `tokensForgeButton`, `tokenStyle`, `tokenBack`, `tokenCheck`, `tokenPlus`, `tokenMinus` | Remplacés par la section et la liste ; les comportements sont couverts par `mobile_jetons_reglages_test.dart`. |
| 2026-12-09 | Analyse : 146, tout en `deprecated_member_use` | Un fichier en moins (écran Jetons) ; aucun avertissement. |

## Validation finale / preuves (QA, 2026-12-09)

- `mobile_jetons_reglages_test.dart` : 16 tests verts (AC-1 à AC-5).
- Tests mobiles resynchronisés : Réglages, langue, Repos, web étroit,
  copy.
- Suite : 1731 verts, 1 échec, la dette connue « AC-7 - Kill » (instable).
- Format sans changement.
- Analyse : 146, tout en `deprecated_member_use`, sans avertissement.
- Garde-fous verts : échelle (Réglages et section Jetons mobiles ajoutés)
  et jetons.
- Builds : macOS debug et web, OK.
- Captures : `tool/qa/ft103_mobile_jetons_reglages_captures_test.dart`, 4
  captures dans `refs/maquette/qa/ft103/` (MB11, MB12, sombre et clair,
  390 × 844 à ×2).
- Comparaison avec la maquette : même structure et mêmes textes. Écarts :
  - MB11 : le segmenté (décision de Matéo) ; la section ne monte pas en
    haut de l'écran, c'est la fin de la liste ; images des fixtures (les
    jetons montrent l'image de repli) ;
  - MB12 : ligne Papier, notes et calibrage (décisions livrées), qui
    poussent le groupe Fichiers sous le pli ; « Massicot » seul dans
    Découpe ; pas de « Proposer l'impression à la fin » (règle 3).
- Restent à vérifier : sur un vrai téléphone (compteur et cases au doigt,
  feuilles).
