---
id: FT-104
title: "Recomposition Forge, lot 7d — mobile : jetons thermiques"
status: done
priority: high
assigned_to: "Matéo"
assigned_agent: "Claude"
depends_on: [FT-103]
evolves: "FT-071, FT-072, FT-091"
created: 2026-12-09
updated: 2026-12-10
started: 2026-12-09
completed: 2026-12-10
sdd_pipeline: proxyforge-sdd
---

# FT-104 — Recomposition Forge, lot 7d : jetons thermiques

## Contexte

C'est le dernier des quatre lots mobiles (FT-101 à FT-104).

Il porte sur la page `forge-6-mobile.dc.html`, plans :
- **TH1** : série prête ;
- **TH2** : aperçu d'un ticket ;
- **TH3** : choix de l'imprimante ;
- **TH4** : impression en cours ;
- **TH5** : connexion perdue.

Les plans sont en sombre et en clair, sur un téléphone de 390 × 844. Les
tickets y sont figurés par des cadres en pointillé ; l'app garde le ticket
réel (`TicketPaper`).

## Décision de Matéo (2026-12-09)

« **ok pour fin de parcours** » : ce lot ne s'arrête pas pour validation.
Ses arbitrages sont présentés avec ceux du lot 8, à la fin.

## Hiérarchie des sources

1. Décisions livrées (règle 2) : copy au tutoiement des jetons thermiques,
   corbeille et balayage de la série (FT-071), « Imprimer maintenant »
   (FT-071), états de la feuille Imprimante (FT-072), pause et fin
   d'impression (FT-072).
2. Maquette, plans TH1 à TH5.
3. Charte, `ForgeColors`, `ForgeSize`, et les éléments mobiles recomposés
   en FT-101 à FT-103 (`MobileTopBar`, `MobileSheetHeader`, compteur géant
   de l'écran En cours).
4. Comportements livrés pour tout état non dessiné (règle 1) : série vide,
   recherche et résultats, bande, réglages d'impression, Bluetooth
   désactivé ou refusé, aucune imprimante, pause, impression terminée,
   autres échecs.

## Périmètre

- **Dedans :**
  - `MobileTokenPrintScreen` (série) : bandeau imprimante, champ, lignes,
    pied ;
  - `PrinterBand`, `SeriesRow`, `TokenSearchField`, `TokenCounter` ;
  - `TicketPreviewSheet` (TH2) ;
  - `PrinterPickerSheet` (TH3) ;
  - `MobilePrintScreen` (TH4, TH5, et la fin d'impression).
- **Cubit :** rien ne change.
- **Dehors :** résultats de recherche, bande (`MobileStripScreen`),
  réglages d'impression (non dessinés sur cette page), Accueil (FT-101).

## Contrat UI / copy / responsive

### TH1 — Série prête

| Élément | Rendu |
|---|---|
| Barre | `MobileTopBar` « Jetons thermiques », retour et engrenage (inchangés) |
| Bandeau | pleine largeur sous la barre, hauteur 52, fond `sf`, filet bas `bd`, marges 0 / 16 : icône imprimante (`ok` si connectée, `fg3` sinon), nom `body` gras, « connectée » `body` `fg3` ; sans imprimante « Aucune imprimante » `body` `fg3` ; lien « Changer » (« Choisir » sans imprimante) `body` souligné, zone 44 ; tout le bandeau ouvre la feuille Imprimante |
| Champ | marges 12 / 16 / 0, hauteur 44, fond `bg`, filet `bd` (`fg1` au focus), loupe `fg3`, « Nom du jeton » `body` `fg3` |
| Ligne | hauteur 72 au moins, filet bas `bd`, sans cadre de groupe : ticket 40 de large, nom `body` gras qui prend la place, compteur 36, corbeille 44 `fg3` |
| Pied | filet haut `bd`, fond `bg`, marges 12 / 16 : ligne « 5 jetons · 12 tickets » `body` gras + « ≈ 84 cm de papier » mono `caption` `fg3` ; puis « Voir la bande » secondaire 48 et « Imprimer » primaire 48, à parts égales ; série vide : pas de ligne de compte, boutons inertes |

### TH2 — Aperçu d'un ticket

| Élément | Rendu |
|---|---|
| Feuille | fond `sf`, filet haut 1 `fg1`, sans ombre ; poignée 36 × 4 `bd` ; en-tête `MobileSheetHeader` (nom `title` gras, × 44) |
| Ticket | `TicketPaper` de 220 de large, centré, marges 16, sur le fond de la feuille |
| Légende | `caption` `fg3`, centrée : « Ticket 48 × 67 mm, noir et blanc, affiché tel qu’imprimé. » |
| Quantité | « Quantité » `body` gras, compteur 44 à cases de 44 |
| Actions | « Ajouter à la série » primaire 48, puis « Imprimer maintenant » secondaire 48 |

### TH3 — Choix de l'imprimante

| Élément | Rendu |
|---|---|
| Feuille | cadre de TH2 ; en-tête « Imprimante » ; en recherche, ligne « Recherche en cours... » `caption` `fg3` avec son indicateur sous l'en-tête |
| Ligne | hauteur 60 au moins, marges 0 / 16, filet bas `bd` : nom `body` gras `fg1`, détail `caption` `fg3` ; chevron `fg3` si on peut la choisir |
| Détails | « Compatible · connectée », « Compatible », « Modèle non pris en charge » (nom `fg3`, ligne inerte) |
| Autres | ligne « Autres appareils » + « 3 appareils Bluetooth à proximité » et chevron ; dépliée, les appareils suivent en lignes inertes |
| Messages | Bluetooth désactivé ou refusé, aucune imprimante : inchangés, à l'échelle |

### TH4 — Impression en cours

| Élément | Rendu |
|---|---|
| Barre | `MobileTopBar` « Impression », sans retour ni engrenage |
| Compteur | marges 28 / 16 : « 5 / 12 » `display` `hero` + « jetons » `display` `screen`, sur la ligne de base |
| Barre de progression | 6 de haut, `sf2`, remplissage `pr` (en pause : `fg4`) |
| Ticket courant | « Treasure · 2 sur 4 » `body` gras |
| Aide | « Garde l’application ouverte pendant l’impression. » `body` `fg3` ; en pause, la note de pause en plus |
| Pied | « Annuler » secondaire 48 |

### TH5 — Connexion perdue (et fin d'impression)

| Élément | Rendu |
|---|---|
| Corps | marges 28 / 16, `spacing` 16 : icône 24 `er` (fin : `ok`), titre `display` `screen`, texte `body` `fg3` |
| Texte | « Impression arrêtée au jeton 5 / 12. Rapproche le téléphone de l’imprimante. La série est conservée : « Réessayer » reprend au premier jeton non imprimé. » |
| Pied | « Réessayer » primaire 48, « Retour à la série » secondaire 48 ; fin : « Imprimer à nouveau » et « Nouvelle série » |

### Copy figée

- « Jetons thermiques », « connectée », « Changer », « Choisir »,
  « Aucune imprimante », « Nom du jeton » ;
- « N jetons · M tickets », « ≈ N cm de papier », « Voir la bande »,
  « Imprimer » ;
- « Ticket 48 × 67 mm, noir et blanc, affiché tel qu’imprimé. »,
  « Quantité », « Ajouter à la série », « Imprimer maintenant » ;
- « Imprimante », « Compatible · connectée », « Compatible », « Modèle non
  pris en charge », « Autres appareils », « N appareils Bluetooth à
  proximité » ;
- « Impression », « N / M », « jetons », « Treasure · 2 sur 4 », « Garde
  l’application ouverte pendant l’impression. », « Annuler » ;
- « Connexion perdue avec GB03 », « Impression arrêtée au jeton N / M. »,
  « Réessayer », « Retour à la série ».

### Copy interdite

- « SÉRIE » ;
- « Imprimer la série — N jetons » ;
- « Impression — jeton N / M » ;
- « La liaison Bluetooth a été coupée ».

## Invariants de cohérence

- Les actions et les clés restent : `printerBand`, `searchField`,
  `seriesRow(i)`, `seriesTicket(i)`, `seriesMinus(i)`, `seriesPlus(i)`,
  `seriesRemove(i)`, `seriesSwipe(i)`, `stripButton`, `printSeries`,
  `paperLine`, `previewSheet`, `previewClose`, `previewTicket`,
  `previewMinus`, `previewPlus`, `previewAdd`, `previewPrintNow`,
  `previewRetry`, `pickerSheet`, `pickerClose`, `pickerAction`,
  `otherDevices`, `deviceRow(id)`, `printScreen`, `printCancel`,
  `printRetry`, `printBack`, `printAgain`, `printNewSeries`.
- `printTicket` disparaît (plus de ticket à l'écran d'impression).
- Nouvelles clés : `seriesCount` (ligne de compte), `printCounter`.
- Le ticket garde son papier blanc réel (liste B des jetons).
- L'orange ne sert qu'à « Imprimer », « Ajouter à la série », « Réessayer »,
  « Imprimer à nouveau » et à la barre de progression.

## Critères d'acceptation

- [x] AC-1 TH1 :
      - bandeau pleine largeur 52, « GB03 » gras, « connectée », « Changer » ;
      - champ 44 ;
      - lignes de 72 sans « ×n » ni code ;
      - pied à deux boutons et ligne de compte ;
      - copy interdite absente.
- [x] AC-2 TH2 :
      - feuille au filet `fg1`, en-tête 52 au nom ;
      - ticket 220, légende, compteur 44 ;
      - « Ajouter à la série » et « Imprimer maintenant ».
- [x] AC-3 TH3 :
      - lignes de 60 sans cadre, « Compatible · connectée » pour
        l'imprimante liée ;
      - « Autres appareils » et « N appareils Bluetooth à proximité ».
- [x] AC-4 TH4 : compteur « 5 / 12 » + « jetons », barre 6, « Treasure ·
      2 sur 4 », aide, « Annuler ».
- [x] AC-5 TH5 : titre `display`, texte avec la reprise, « Réessayer » et
      « Retour à la série ».
- [x] AC-6 Non-régressions : série vide, recherche, balayage, corbeille,
      pause, fin d'impression, messages Bluetooth, réglages d'impression,
      bande.
- [x] AC-7 Garde-fous et captures :
      - fichiers recomposés dans `_recomposed` ;
      - captures TH1 à TH5, sombre et clair, dans
        `refs/maquette/qa/ft104/`.
- [x] AC-8 Qualité : format, analyse au niveau de base sans avertissement,
      suite verte (hors « Kill »), builds macOS debug et web.

## Cible de convergence

Les captures de `tool/qa/ft104_jetons_thermiques_captures_test.dart` sont
comparées aux plans. Écarts tolérés : le ticket réel au lieu du cadre en
pointillé, les images des fixtures, les éléments gardés par la règle 2.

## Arbitrages de l'agent (validés par Matéo le 2026-12-10, « Non, clôture tout »)

1. **Tutoiement gardé** (« Garde l’application ouverte », « Rapproche le
   téléphone ») : toute la copy thermique livrée tutoie ; la maquette
   vouvoie.
2. **Corbeille gardée** au bout de chaque ligne, avec le balayage (FT-071,
   règle 2) ; la maquette n'en dessine pas.
3. **Ligne de série** sans « ×n » ni code, comme la maquette.
4. **Aperçu du ticket** sans la ligne de type ni « code · artiste » ;
   « Imprimer maintenant » gardé (règle 2).
5. **Feuille Imprimante** sans pastille Bluetooth ni force du signal ; le
   nom passe en `body` gras (plus en mono).
6. **Impression en cours** sans le ticket ni le nom de l'imprimante.
7. **Texte de connexion perdue** : la phrase sur la reprise est ajoutée
   (vraie : `retryPrint` reprend au ticket courant).
8. **Fin d'impression** (non dessinée) alignée sur TH5 : icône `ok`, titre
   `display`.
9. **Série vide** : pas de ligne de compte, boutons du pied inertes.
10. **« Imprimer »** sans compte ni icône dans le libellé ; le compte passe
    sur la ligne au-dessus.

## Preuve du rouge (P3, 2026-12-09)

`test/features/token_print/presentation/jetons_thermiques_test.dart` (1 test
de copy, 6 d'écran) ne compile pas : `dart analyze` signale 14 erreurs
(`changePrinterLabel`, `printLabel`, `ticketPreviewNote`,
`connectedDeviceLabel`, `nearbyDevicesLabel`, `printCounterValue`,
`printCounterUnit`, `TokenPrintKeys.seriesCount`,
`TokenPrintKeys.printCounter`).

Le garde-fou d'échelle, étendu aux huit fichiers du lot, échoue
(`ForgeText.ui(13` dans `mobile_token_print_screen.dart`).

## Journal de pivot

| Date | Écart | Raison |
|---|---|---|
| 2026-12-09 | Le bandeau reste masqué pendant une recherche affichée | FT-071 (règle 1) : les résultats remplacent bandeau, série et pied. |
| 2026-12-09 | `TokenCounter` prend `size` (36 ; 44 dans l'aperçu) et pose son filet par-dessus (`foregroundDecoration`) | Cases de 44 réelles ; le compteur sert aussi à la section Jetons mobile. |
| 2026-12-09 | `PrintSeriesFooter` : `tokens` et `onStrip` facultatifs ; l'écran Bande garde « Imprimer » seul | L'écran Bande (non dessiné ici) partage le pied. |
| 2026-12-09 | `PrinterPickerSheet` prend `connectedId` (imprimante associée et connectée) | « Compatible · connectée ». |
| 2026-12-09 | La fin d'impression garde son détail en `Text.rich` (nom d'imprimante en mono) | Une seule ligne de texte sous le titre. |
| 2026-12-09 | La pause passe en encart `sf2` au filet gauche `fg3` | Même forme que l'encart basse définition (FT-102). |
| 2026-12-09 | Retirés : `printSeriesLabel`, `printProgressLabel`, `seriesTitle`, la clé `printTicket`, le cadre de groupe de la série et des appareils, la pastille Bluetooth et la force du signal | Remplacés par le contrat TH1 à TH5. |
| 2026-12-09 | Tests FT-071 et FT-072 resynchronisés (champ 44, bandeau pleine largeur, « Imprimer », plus de « ×n », ticket 220, compteur d'impression, « 1 appareil Bluetooth à proximité ») | Nouveau contrat. |
| 2026-12-09 | Analyse : 148, tout en `deprecated_member_use` | Trois fichiers de plus qui importent `material.dart` (test, banc, écran). |

## Validation finale / preuves (QA, 2026-12-09)

- `jetons_thermiques_test.dart` : 7 tests verts (AC-1 à AC-5).
- Tests FT-071 et FT-072 resynchronisés, verts.
- Suite : 1738 verts, 1 échec, la dette connue « AC-7 - Kill » (instable).
- Format sans changement ; analyse 148, tout en `deprecated_member_use`,
  sans avertissement.
- Garde-fous verts : échelle (huit fichiers thermiques ajoutés) et jetons.
- Builds : macOS debug et web, OK.
- Captures : `tool/qa/ft104_jetons_thermiques_captures_test.dart`, 10
  captures dans `refs/maquette/qa/ft104/` (TH1 à TH5, sombre et clair,
  390 × 844 à ×2) ; avant/après comparé.
- Comparaison avec la maquette : même structure et mêmes textes. Écarts :
  - le ticket réel au lieu du cadre en pointillé (images des fixtures) ;
  - la corbeille des lignes et « Imprimer maintenant » (règle 2) ;
  - le tutoiement de la copy (règle 2) ;
  - TH4 montre le ticket courant des fixtures (« Soldier · 1 sur 3 »).
- Restent à vérifier : sur un vrai téléphone avec l'imprimante (aucun essai
  Bluetooth réel dans ce lot).
