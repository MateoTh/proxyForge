---
id: FT-108
title: "Design web sur l'app mobile : écran decklist (W8)"
status: done
priority: high
assigned_to: "Matéo"
assigned_agent: "Claude"
depends_on: [FT-107]
evolves: "FT-070, FT-101, FT-105"
created: 2026-12-10
updated: 2026-12-10
started: 2026-12-10
completed: 2026-12-10
sdd_pipeline: proxyforge-sdd
---

# FT-108 — Design web sur l'app mobile : écran decklist

## Contexte

Matéo veut le design web sur toutes les plateformes. Le desktop est fait
(FT-107). Reste l'app mobile (iOS, Android).

L'app mobile a deux écrans d'entrée :
- l'**Accueil de l'app** (FT-070), qui oriente vers « Proxies d'un deck »
  ou les jetons thermiques ;
- l'**écran decklist** (FT-101, MB2). Il contient :
  - un champ qui prend la place libre ;
  - une ligne compteur avec « Coller » et « Effacer » ;
  - une ligne pour les lignes non reconnues ;
  - les puces de réglages (Papier, Découpe, Recto-verso…) ;
  - la note sur l'upscale ;
  - en pied, « Changer les artworks » et « Forger ».

Le web sur téléphone a déjà son accueil recomposé (FT-105, plan W8) :
- titre en 44, fin en orange ;
- accroche ;
- carte decklist : champ de 118, ligne d'état, liens « Choisir un
  fichier… » et « Essayer un exemple » ;
- « Changer les artworks » et « Forger » en 48 ;
- la planche en décor ;
- la mention courte ;
- les traits à partir de y = 160.

Les autres écrans mobiles sont déjà communs à l'app et au web étroit
(FT-086, FT-101 à FT-104) : Aperçu, En cours, Terminé, Réglages, jetons.

## Décisions de Matéo (2026-12-10)

1. L'**écran decklist** (« Proxies d'un deck ») prend le design W8.
   L'Accueil de l'app garde le sien.
2. « **Coller** » (presse-papiers) remplace « Essayer un exemple » dans les
   liens de la carte. Les liens deviennent « Choisir un fichier… » et
   « Coller ».
3. Les **puces de réglages** sont retirées. Les Réglages s'ouvrent par le
   bouton de la barre, comme sur le web.
4. La **note sur l'upscale** est retirée. Le mobile ne montre ni upscale ni
   mention d'upscale ; l'information reste dans les Réglages.

## Hiérarchie des sources

1. Les décisions ci-dessus.
2. Plan W8 et son code (`MobileHomeScreen._web`, FT-105).
3. Comportements mobiles livrés (règle 2) :
   - la barre avec retour vers l'Accueil (« Proxies d'un deck », FT-070) ;
   - « Coller » (presse-papiers vide : rien) ;
   - « Effacer » ;
   - la ligne des lignes non reconnues ;
   - la carte d'erreur et « Réessayer » ;
   - le retour système vers l'Accueil.

## Périmètre

- **Dedans** : `MobileHomeScreen` dans l'app. La branche `_app` est remplacée
  par la composition W8, avec les variantes de l'app.
- **Dehors** :
  - l'Accueil de l'app ;
  - Aperçu, En cours, Terminé, Réglages, jetons thermiques ;
  - le web étroit, qui ne change pas.
- **Cubit** : rien ne change, sauf `pickFile` sur mobile s'il n'est pas déjà
  branché (à vérifier en P3).

## Contrat UI / copy

Téléphone de référence : 390 × 844 (et 375 × 667, petit écran).

- **Barre** : `MobileTopBar` de l'app, avec le chevron et « Proxies d'un
  deck » (FT-070), et « Réglages ».
- **Traits** : ceux de W8, sous le contenu, à partir de y = 160.
- **Titre et accroche** : comme W8 (titre en 44, fin en orange, accroche en
  `body` `fg3`).
- **Carte decklist** : comme W8.
  - Champ de 118, texte en mono `caption`, exemple du téléphone en
    placeholder.
  - Ligne d'état :
    - avec une decklist : le compte, plus « Effacer » ;
    - avec l'exemple : comme W8 ;
    - vide : pas de ligne.
  - Liens (44 de haut) : « Choisir un fichier… » à gauche, « Coller » à
    droite (clé `pasteButton`).
- **Sous la carte** :
  - avec des lignes non reconnues : la ligne actuelle (icône `wa`,
    « Ligne 20 non reconnue » ou « 3 lignes non reconnues ») ;
  - en Erreur : la carte d'erreur à la place.
- **Boutons** : « Changer les artworks » (48) et « Forger » (48), comme W8.
  Actifs avec une carte reconnue.
- **Planche** en décor (250 de large), puis la mention courte.
- **Retirés de l'app** :
  - le champ qui prend la place libre ;
  - la ligne compteur ;
  - les puces de réglages ;
  - la note sur l'upscale ;
  - « Essayer un exemple ».

### Copy interdite (app mobile, écran decklist)

« Essayer un exemple », « L'upscale ×2 à ×4 se fait sur proxyforge
Desktop », « Impression en 745 × 1040 ».

## Invariants

- Clés gardées : `MobileKeys.decklistField`, `pasteButton`,
  `previewCardsButton`, `forgeButton`, `webSheet`, `webStrokes`,
  `webChooseFile`, `webHeroTitle`.
- Le web étroit ne change pas : il garde « Essayer un exemple » et pas de
  « Coller ».
- Rien sur l'upscale dans l'app mobile.

## Critères d'acceptation

- [x] AC-1 Écran decklist de l'app (390 × 844) :
      - barre avec chevron et « Proxies d'un deck » ;
      - titre, accroche, carte ;
      - liens « Choisir un fichier… » et « Coller » ;
      - boutons de 48, planche, mention, traits ;
      - pas de puces, de note sur l'upscale, ni d'« Essayer un exemple ».
- [x] AC-2 « Coller » :
      - le presse-papiers remplace la decklist ;
      - un presse-papiers vide ne fait rien ;
      - « Effacer » vide la decklist ;
      - « Choisir un fichier… » appelle `pickFile`.
- [x] AC-3 Decklist collée :
      - compte sur la ligne d'état ;
      - lignes non reconnues sous la carte ;
      - planche avec les cartes (impression indiquée, sinon la première) ;
      - boutons actifs.
- [x] AC-4 Erreur : carte d'erreur sous la carte, « Réessayer » et
      « Modifier la decklist ».
- [x] AC-5 375 × 667 : rien ne déborde ; la page défile.
- [x] AC-6 Non-régressions :
      - web étroit (W8 inchangé) ;
      - retour vers l'Accueil (chevron et retour système) ;
      - Réglages par la barre ;
      - Aperçu.
- [x] AC-7 Captures : écran vide, collé, erreur, en 390 × 844 et
      375 × 667, sombre et clair, dans `refs/maquette/qa/ft108/`.
- [x] AC-8 Qualité :
      - format ;
      - analyse au niveau de base sans nouvel avertissement ;
      - suite verte (hors « Kill ») ;
      - build iOS simulateur ou Android si l'outil est là, sinon macOS
        debug et web.

## Arbitrages de l'agent (validés par Matéo le 2026-12-10, « Oui, clôture et spec »)

1. **« Effacer »** gardé sur la ligne d'état d'une decklist collée (règle
   2) ; W8 ne le montre qu'avec l'exemple.
2. **Lignes non reconnues** sous la carte, comme sur le desktop (FT-107) ;
   W8 n'en dessine pas.
3. **Boutons actifs avec une carte reconnue**, comme sur le web. L'app se
   contentait d'une decklist non vide.
4. **Champ de 118** au lieu du champ qui prenait la place libre : la page
   défile, comme W8.

## Preuve du rouge (P3)

`test/features/forge/presentation/mobile/mobile_decklist_w8_test.dart`
(15 tests ; clé `MobileKeys.unrecognizedLine` ajoutée pour compiler).
Échouent avant le code :
- AC-1 (sombre et clair) : pas de titre W8 dans l'app ;
- AC-2 « Choisir un fichier… » : pas de lien dans l'app ;
- AC-3 compte et ligne non reconnue ;
- AC-4 Erreur ;
- AC-5 vide, collée, erreur (pas de mention à faire défiler).

Passent déjà (comportements gardés) :
- Coller et presse-papiers vide ;
- Effacer ;
- boutons inactifs sans carte reconnue ;
- le web étroit (AC-6).

`pickFile` est déjà branché sur mobile (`MobileForgePage`).

## Journal de pivot

| Date | Écart | Raison |
|---|---|---|
| 2026-12-10 | La ligne des lignes non reconnues a un fond `bg` à la largeur du texte. | Sur les captures, les traits barraient le texte (les boutons ont déjà ce fond). |
| 2026-12-10 | Code retiré : `MobileDecklistField`, la ligne compteur, les puces (`mobileSettingsChips`, `MobileKeys.settingsChips`), la note upscale (`mobileUpscaleNote*`), `clearDecklistLabel`, `noCardRecognizedLabel`. | Plus aucun usage après W8 ; tests de copy retirés avec eux. |
| 2026-12-10 | Tests resynchronisés : FT-044 (Repos, lignes de réglage, Erreur avec `ensureVisible`), FT-101 MB2, FT-089 AC-7 (l'app native a maintenant W8). | La page défile ; la carte d'erreur peut être sous le pli. |

## Validation finale / preuves (QA, 2026-12-10)

- `mobile_decklist_w8_test.dart` : 15 tests verts (AC-1 à AC-6).
- Tests mobiles resynchronisés et verts (148 dans `test/.../mobile`).
- Suite complète : 1739 verts, 1 échec, la dette connue « AC-7 - Kill »
  (passée à un premier tour).
- Format sans changement. Analyse : 147, tous `deprecated_member_use` ;
  le +1 est l'import `material.dart` du nouveau banc, comme les autres
  bancs.
- Builds : web OK, iOS simulateur OK.
- Captures (`tool/qa/ft108_mobile_decklist_captures_test.dart`) : 16 dans
  `refs/maquette/qa/ft108/`, sans débordement :
  - vide, collée, collée en bas de page, Erreur ;
  - en 390 × 844 et 375 × 667, sombre et clair.
- Comparaison avec W8 : même composition. Écarts voulus :
  - « Coller » à la place de l'exemple ;
  - « Effacer » sur la ligne d'état ;
  - la ligne non reconnue sous la carte.
- Comme sur le web (W8, FT-105), les traits passent derrière la mention
  courte en bas de page.
- Non vérifié : l'app sur un vrai téléphone, et le sélecteur de fichier
  iOS ou Android.
