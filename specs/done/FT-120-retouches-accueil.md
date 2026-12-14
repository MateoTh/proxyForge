---
id: FT-120
title: "Retouches de l'accueil : titre espacé, logo à l'accent du jeu, fenêtre desktop plus grande"
status: done
priority: medium
assigned_to: "Matéo"
assigned_agent: "Claude"
depends_on: [FT-114, FT-111]
evolves: "FT-114, FT-091"
created: 2026-12-11
updated: 2026-12-14
started: 2026-12-11
completed: 2026-12-14
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-120 — Retouches de l'accueil

## Contexte

Trois retouches d'affichage demandées par Matéo le 2026-12-11, traitées
dans une seule spec.

- **A. Titre de l'accueil.** Le titre tient sur trois lignes : « Vos
  proxies » / nom du jeu / « prêts à imprimer. ». Le haut des lettres du
  nom du jeu touche la ligne du dessus : le « é » de Pokémon contre le
  « p » de proxies, le point du i de Magic, le G de Yu-Gi-Oh!.
- **B. Logo.** Quand on change de jeu, le carré central du logo reste
  orange. Matéo veut qu'il prenne la couleur d'accent du jeu (bleu en
  Pokémon).
- **C. Fenêtre desktop.** Sous macOS, la fenêtre s'ouvre en 800 × 600 :
  la planche d'exemple, à droite de l'accueil, n'apparaît qu'à partir de
  960 de large (`WebHomeView` : `800 − 692 − 28 < 240`). Windows s'ouvre
  déjà en 1280 × 720, mais à (10, 10).

Exception de pipeline, accordée par Matéo le 2026-12-11 : FT-120 est la
troisième spec de `specs/active/`, à côté de FT-083 (build Windows) et de
FT-117 (One Piece, reporté).

### Constat chiffré (A, avant)

Mesure avec les vraies polices (`Big Shoulders Display` 800, interligne
0,92), sur la bande d'encre de chaque ligne, quelle que soit la position
horizontale. Écart = haut de l'encre de la ligne suivante − bas de
l'encre de la ligne courante ; négatif = les lignes se recouvrent.

| Corps | Jeu | Ligne 1 → 2 | Ligne 2 → 3 |
|---|---|---|---|
| 84 | Magic | −8 | −7 (le « g » descend dans « prêts ») |
| 84 | Pokémon, Lorcana | −8 | +5 |
| 84 | Yu-Gi-Oh!, Riftbound | −9 | +5 |
| 44 | Magic | −5 | −5 |
| 44 | les quatre autres | −5 | +2 |

Captures avant (corps 84 et 44, cinq jeux) : `refs/retouches-accueil/qa/avant/`.

## Décisions de Matéo (2026-12-11)

1. **FT-120 en troisième spec active** : exception accordée.
2. **Logo : dans l'app seulement.** Le carré central du logo affiché dans
   l'app (barre desktop et web, barre mobile) prend l'accent du jeu.
   L'icône d'application, le favicon et l'écran de chargement web restent
   orange.
3. **Fenêtre : 1280 × 720 à la première ouverture**, comme Windows
   (sa capture de référence, environ 1000 × 660, n'est plus la cible).
4. **Centrée à l'ouverture** et **elle retient sa dernière taille et sa
   place**, sous macOS et sous Windows.
5. **Pas de taille minimale** : la mise en page étroite reste accessible
   sur desktop.
6. **Windows codé à l'aveugle** : le code natif Windows est écrit sans
   être compilé sur le Mac ; il le sera au premier push autorisé par Matéo
   (workflow « Windows release »). AC-7 reste ouvert d'ici là.
7. **Spec validée** le 2026-12-11 (« Validée, vas-y »).

## Journal de pivot

| Date | Écart | Raison |
|---|---|---|
| 2026-12-11 | **Le logo suit l'accent du jeu.** Revient sur FT-114 (décision du 2026-12-10, « le logo reste orange `#FF8C1A` ») et sur la maquette `refs/multi-jeux/maquette` § 4 et § 6, qui disent la même chose. | Demande de Matéo du 2026-12-11. Portée limitée au logo affiché dans l'app (décision 2). |
| 2026-12-11 | **Espace entre les lignes du titre.** La maquette (A1–A5) et FT-114 gardent l'interligne `display` de 0,92 sans espace ; FT-120 ajoute 0,16 × le corps entre les lignes. | Demande de Matéo du 2026-12-11 : plus aucun chevauchement. |
| 2026-12-11 | L'espace est **arrondi au pixel** : 13 à 84, 7 à 44 (au lieu de 13,44 et 7,04). | Sinon, les positions de l'accueil téléphone tombent entre deux pixels (FT-089 AC-7 : bouton de 47,99999 au lieu de 48). |
| 2026-12-11 | **À 1280 × 800, l'accueil large dépasse un peu** (titre plus haut de 26) : la page vide défile de 5 px et la mention légale suit la colonne, 24 plus bas, au lieu d'être posée à 18 du bas ; avec une carte d'erreur, « Modifier la decklist » passe juste sous le pli (775–791 → 801–817). Tests FT-105 AC-2 et FT-107 AC-4 resynchronisés (mention à 24 sous la colonne ; lien amené à l'écran avant le tap). | Accepté par Matéo le 2026-12-11 (« On accepte »). À 1280 × 720, le lien était déjà sous le pli avant FT-120. |
| 2026-12-11 | `grand_ecran_test` (FT-111) charge les vraies polices. | En police de test, chaque glyphe fait la largeur du corps : le titre de 84 passe sur six lignes (489 de haut) et poussait la mention hors de la page à 1920 × 1080. |
| 2026-12-11 | **macOS : restauration d'état coupée** (`isRestorable = false`). | Essai réel : la fenêtre s'ouvrait bien en 1280 × 720 centrée, puis macOS la remplaçait, 3 s plus tard, par le cadre restauré de l'app installée (même identifiant, 1236 × 780). La sauvegarde automatique du cadre suffit pour retenir la fenêtre. |
| 2026-12-11 | **Windows : zone client de 1280 × 720** (au lieu d'une taille extérieure de 1280 × 720) ; place appliquée en deux passes ; contrôle « encore sur un écran » en coordonnées écran, avec 120 × 32 px visibles au moins ; clé effacée à la désinstallation. | Vérification indépendante du 2026-12-11 ; corrections demandées par Matéo (« Oui, corrige tout »). Avant : contenu d'environ 1264 × 681 (estimé) ; taille changée en passant sur un écran d'une autre échelle ; le contrôle d'écran confondait coordonnées d'espace de travail et coordonnées écran. |
| 2026-12-11 | La fenêtre macOS fait **1280 × 720 en tout** : avec la barre de titre transparente, le contenu Flutter occupe toute la fenêtre. | Constat à l'essai (cadre relevé : 1280 × 720). |

## Hiérarchie des sources

1. Les décisions de Matéo ci-dessus.
2. La maquette `refs/multi-jeux/maquette` (écrans A1 à A5) et le code
   livré (FT-111, FT-114), pour tout ce qui n'est pas cité ici.

## Référence design canonique

Pas de nouvelle maquette. La référence reste
`refs/multi-jeux/maquette/proxyforge-choix-du-jeu.html` (A1 à A5), avec
l'interprétation suivante, validée par Matéo le 2026-12-11 (« Oui, 0,16 ») :

- **A.** Même titre, mêmes corps (84 desktop et web large, 44 téléphone
  et web étroit), même interligne de 0,92 sur chaque ligne. Seul ajout :
  un espace de `0,16 × corps` entre deux lignes (13,4 à 84 ; 7 à 44).
  Le nom du jeu, son soulignement, son chevron et sa pastille de survol
  restent ensemble, à la même place les uns par rapport aux autres.
- **B.** Le logo garde sa géométrie (FT-091) : huit carrés à l'encre,
  celui du centre à l'accent `pr` du jeu et du thème. En Magic, c'est
  l'orange Forge `#FF8C1A` dans les deux thèmes : rien ne change.
- **C.** Aucun changement d'écran : la fenêtre est plus grande, la mise en
  page est celle de FT-111 à 1280 × 720.

Captures « essai » de l'interprétation A (avant le code) :
`refs/retouches-accueil/qa/essai/`.

## Contrat UI

### A. Titre

- Colonne de trois lignes, `spacing = 0,16 × size`.
- Style inchangé : `ForgeText.display(size)`, interligne 0,92 ; la
  troisième ligne en `prt`.
- Hauteur du titre : 231 → 258 à 84 ; 120 → 134 à 44.
- Inchangés : le soulignement du nom, le chevron (son bas reste à
  0,049 × corps au-dessus de la ligne de base), la liste des jeux, la
  bulle du premier lancement (ancrée sous le nom).
- Le style `ForgeText.display` n'est pas modifié : les autres titres de
  l'app ne bougent pas.

### B. Logo

| Jeu | Clair | Sombre |
|---|---|---|
| Magic | `#FF8C1A` | `#FF8C1A` |
| Pokémon | `#3B7BFF` | `#5AA9FF` |
| Lorcana | `#3FD6C6` | `#3FD6C6` |
| Yu-Gi-Oh! | `#B58CFF` | `#B58CFF` |
| Riftbound | `#FF7AC0` | `#FF7AC0` |

C'est le token `pr` du thème du jeu (`ForgeColors.forGame`). Le logo
change en même temps que le reste de l'app quand on change de jeu.
`ForgeColors.brand` reste l'orange des icônes (application, favicon,
chargement web), qui ne changent pas.

### C. Fenêtre

- **macOS** : zone de contenu de 1280 × 720 (la barre de titre est
  transparente, le contenu prend toute la fenêtre), centrée sur l'écran
  principal. Si l'écran est plus petit, la fenêtre est réduite à sa zone
  visible. À la fermeture, macOS retient la taille et la place (sauvegarde
  automatique du cadre de la fenêtre) ; à la réouverture, il les reprend.
- **Windows** : zone client de 1280 × 720 (unités logiques, mises à
  l'échelle du moniteur), comme le contenu sous macOS ; la fenêtre, barre
  de titre et bords compris, est donc un peu plus grande (jusqu'ici,
  1280 × 720 était sa taille extérieure). Elle est centrée dans la zone de
  travail du moniteur principal, réduite si elle est plus petite.
  - À la fermeture, la place et la taille sont écrites dans le registre de
    l'utilisateur (`HKEY_CURRENT_USER\Software\proxyforge`, valeur
    `WindowPlacement`).
  - À l'ouverture suivante, elles sont reprises si au moins 120 × 32 px de
    la fenêtre tombent encore dans la zone de travail d'un écran (de quoi
    saisir la barre de titre) ; sinon, la fenêtre est centrée.
  - Sur un écran d'une autre échelle que l'écran principal, la place est
    appliquée deux fois, pour que la mise à l'échelle de Windows ne change
    pas la taille retenue.
  - La désinstallation efface cette clé ; une mise à jour la garde.
- Fenêtre agrandie (plein écran) : pas retenue sous Windows (seule la
  taille normale l'est) ; sous macOS, comportement natif de la sauvegarde.

## Invariants

- Rien ne change sur les écrans autres que l'accueil, hormis la couleur du
  carré central du logo dans les barres.
- Les icônes d'application, le favicon et l'écran de chargement web ne
  changent pas.
- Aucune nouvelle dépendance.

## Critères d'acceptation

- [x] AC-1 Titre : pour chacun des cinq jeux du catalogue (Magic,
      Pokémon, Lorcana, Yu-Gi-Oh!, Riftbound), en corps 84 et 44, la
      bande d'encre de chaque ligne finit au moins 1 px au-dessus de
      celle de la ligne suivante (vraies polices).
- [x] AC-2 Titre : le chevron et le soulignement restent à la même place
      par rapport au nom du jeu (bas du chevron à 0,049 × corps au-dessus
      de la ligne de base, ± 0,5) ; la pastille de survol du nom ne
      recouvre pas l'encre des lignes 1 et 3.
- [x] AC-3 Logo : le carré central du logo de la barre desktop/web et de
      la barre mobile est l'accent `pr` du jeu courant, en clair et en
      sombre (tableau B) ; il change quand on change de jeu ; Magic reste
      `#FF8C1A`.
- [x] AC-4 Icônes : icône d'application, favicon et écran de chargement
      web inchangés (tests d'icônes existants verts, fichiers non
      modifiés).
- [x] AC-5 Accueil desktop à 1280 × 720 : pour chaque jeu, le titre, la
      carte decklist et la planche d'exemple sont visibles en entier, sans
      débordement.
- [x] AC-6 macOS : à la première ouverture (sans cadre retenu), contenu
      de 1280 × 720, centré ; après redimensionnement, déplacement et
      réouverture, même taille et même place. Preuve : lancement réel sur
      le Mac. Première ouverture et reprise d'un cadre retenu vérifiées
      par l'agent ; **essai de Matéo sur macOS validé le 2026-12-11**
      (« je valide pour mac » ; il a redimensionné la fenêtre à 1132 × 747,
      taille retenue).
- [ ] AC-7 Windows : à la première ouverture, zone client de 1280 × 720,
      centrée ;
      après redimensionnement, déplacement et réouverture, même taille et
      même place. Preuve : build CI vert, puis essai de Matéo sous Windows.
      *État à la clôture (2026-12-14), non coché* : build CI vert
      (exécution 48801023673) ; **non essayé sous Windows réel**.
- [x] AC-8 Qualité : format ; analyse sans nouvel avertissement ; suite
      verte (hors la dette connue « AC-7 - Kill ») ; build macOS debug.
- [x] AC-9 Captures avant / après, pour chaque jeu, desktop (84) et
      téléphone / web étroit (44), clair et sombre pour le logo, dans
      `refs/retouches-accueil/qa/`.

## Spécification technique

### Fichiers impactés

- `lib/features/forge/presentation/widgets/game_title.dart` : `spacing`
  de la colonne.
- `lib/features/forge/presentation/widgets/brand.dart` : accent par
  défaut = `ForgeColors.of(context).pr`.
- `lib/features/forge/presentation/theme/forge_colors.dart` : commentaire
  de `brand` (orange des icônes).
- `macos/Runner/Base.lproj/MainMenu.xib` : `contentRect` 1280 × 720.
- `macos/Runner/MainFlutterWindow.swift` : réduction à l'écran,
  centrage, restauration d'état coupée, `setFrameAutosaveName` et
  `setFrameUsingName`.
- `windows/runner/window_placement.{h,cpp}` (nouveaux) : zone client,
  centrage, réduction, sauvegarde et reprise du placement (registre).
- `windows/runner/main.cpp` (taille et origine), `flutter_window.cpp`
  (sauvegarde sur `WM_DESTROY`), `windows/runner/CMakeLists.txt` (source
  et `advapi32.lib`).
- `windows/installer/proxyforge.iss` : clé du registre effacée à la
  désinstallation.
- Tests :
  - `test/features/forge/presentation/widgets/game_title_spacing_test.dart`
    (AC-1, AC-2) ;
  - `test/features/forge/presentation/retouches_accueil_test.dart` (AC-3,
    AC-5) ;
  - `test/features/forge/presentation/theme/game_accent_test.dart` (le
    test FT-114 « the logo stays orange » est réécrit) ;
  - resynchronisés : `web/web_accueil_test.dart`, `desktop_home_test.dart`,
    `web/grand_ecran_test.dart` (voir le journal de pivot).
- Outil : `tool/qa/ft120_retouches_captures_test.dart` (captures AC-9).

### Ce qui n'est pas testable par `flutter test`

AC-6 et AC-7 touchent le code natif. AC-6 se prouve par un lancement réel
sur le Mac (taille et place relevées). AC-7 ne peut pas être compilé sur
le Mac : il le sera par le workflow « Windows release », qui ne part que
sur un push (accord de Matéo requis), puis essayé par Matéo.

## Scénarios BDD de cadrage

- **A** : Étant donné l'accueil en Pokémon, quand le titre s'affiche, le
  « é » de Pokémon ne touche plus le « p » de proxies (AC-1).
- **A** : Étant donné l'accueil en Magic, le « g » de Magic ne touche plus
  « prêts » (AC-1).
- **B** : Étant donné l'app en Magic, quand je choisis Pokémon, le carré
  central du logo passe de `#FF8C1A` à `#3B7BFF` (clair) (AC-3).
- **C** : Étant donné une première ouverture sur un Mac 13 pouces, la
  fenêtre fait 1280 × 720, centrée, et la planche 3 × 3 est visible
  (AC-5, AC-6).

## Hors scope

- Icône d'application, favicon, écran de chargement web (décision 2).
- Taille minimale de fenêtre (décision 5).
- Autres titres de l'app (`ForgeText.display` inchangé).

## Preuve du rouge (P3, commit 72708f0)

- `game_title_spacing_test.dart` : 20 tests, tous rouges sans le code
  (AC-1 : les 10 ; AC-2 : les 10, par la pastille ; la vérification du
  chevron, elle, passe déjà).
- `retouches_accueil_test.dart` : AC-3, 10 rouges (les 8 couples jeu ×
  thème hors Magic, la barre mobile, la barre desktop) ; Magic et l'orange
  des icônes verts ; AC-5 vert (garde-fou, 5 jeux).
- `game_accent_test.dart` : le test FT-114 « the logo stays orange » est
  réécrit (le logo suit le jeu) : rouge.
- Total sur les trois fichiers : 13 verts, 31 rouges.

## Validation finale / preuves (QA, 2026-12-11)

- `dart format lib test tool` : 0 fichier changé.
- `flutter analyze` : 175 remarques, toutes de niveau info ; 172 sur
  `main` (a31c4ed). Les 3 en plus sont `deprecated_member_use` sur
  l'import `material.dart` des trois nouveaux fichiers de test (même cas
  que FT-111).
- `flutter test` : `01:05 +2513: All tests passed!` (le test « AC-7 -
  Kill », en échec connu sur `main`, passe aussi cette fois).
- `flutter build macos --debug` : `✓ Built build/macos/Build/Products/Debug/proxyforge.app`.
- Titre, mesure après (vraies polices) : écart d'encre ≥ 4 px à 84 et
  ≥ 2 px à 44 pour les cinq jeux ; chevron et soulignement inchangés.
- AC-4 : aucun fichier de `web/`, `assets/`, `macos/Runner/Assets.xcassets`
  ni `windows/runner/resources` modifié ; `app_icon_test` vert.
- AC-6, essai réel sur le Mac de Matéo (écran 1512 × 982, zone visible
  1512 × 949), build debug lancé par son binaire, l'app installée restant
  ouverte :
  - sans cadre retenu : fenêtre de 1280 × 720 en (116, 91), centrée
    horizontalement ((1512 − 1280) / 2 = 116), stable après 3 s ;
  - cadre retenu écrit dans les préférences du conteneur dès l'ouverture
    (`NSWindow Frame ProxyforgeMainWindow = "116 171 1280 720 …"`) ;
  - cadre retenu de 1100 × 700 en (200, 150) : repris au lancement ;
  - non fait : redimensionner à la main (pas d'accès d'aide pour piloter
    la fenêtre) ni capture réelle (pas de droit d'enregistrement d'écran).
  - Les clés écrites par ces essais ont été effacées : le premier
    lancement de Matéo sera une vraie première ouverture.
- AC-7 : **ouvert**. Code Windows écrit sans compilation (le runner
  compile en `/W4 /WX`) ; à compiler par le workflow « Windows release »
  au premier push autorisé, puis à essayer par Matéo.
- AC-9 : captures dans `refs/retouches-accueil/qa/` :
  - `avant/` et `apres/` : `desktop-1280x720`, `desktop-800x600` et
    `etroit-390x844`, cinq jeux, clair et sombre (outil
    `tool/qa/ft120_retouches_captures_test.dart`) ;
  - `avant/title-*` et `essai/title-*` : le titre seul, corps 84 et 44.

### Vérification indépendante (2026-12-11)

Un agent de vérification, en lecture seule, a relancé l'analyse (175) et
la suite (2513 verts) et relu le diff, le code natif et les captures.
Rien de bloquant. Ses remarques ont été corrigées : risque Windows sur
deux écrans d'échelles différentes, contrôle d'écran approximatif, taille
Windows extérieure au lieu de la zone client, clé non effacée à la
désinstallation, liste des fichiers de la spec périmée, AC-6 cochée trop
tôt, soulignement non testé (ajouté à AC-2). Le code Windows corrigé n'est
toujours pas compilé.

### Verdict

**GO de Matéo sur macOS, web et mobile** (2026-12-11, « je valide
pour mac » puis « je valide tout ») : fenêtre macOS, titre et logo des
cinq jeux sur l'app macOS, le web (build release servi en local, large et
étroit, clair et sombre) et l'app iPhone (simulateur).

Reste **AC-7 (Windows)** : compilation par le workflow « Windows
release » au premier push autorisé, puis essai de Matéo (première
ouverture, redimensionner, quitter, rouvrir ; deux écrans d'échelles
différentes s'il en a). La spec reste dans `specs/active/` d'ici là.

Fusion dans `main` (5f6c382, `--no-ff`) et push sur `origin/main` le
2026-12-11, sur le mot de Matéo (« Fusionne et pousse »). Le push a
lancé « Windows release » sur `main` (exécution 48801023673, sans
Release ; le site web ne se republie que sur un tag `v…`) : **succès**
(moteur, puis build Windows ; Release sautée). Le code Windows compile
donc en `/W4 /WX`. Artefact `proxyforge-windows` (121,1 Mo) sur la page
de l'exécution. AC-7 : reste l'essai de Matéo sous Windows.

### Clôture (P7, 2026-12-14)

Spec rangée dans `specs/done/` sur décision de Matéo (2026-12-14) : le GO
du 2026-12-11 sur macOS, web et iPhone tient, et **AC-7 reste non coché,
non essayé sous Windows réel** (le code Windows compile, rien de plus n'est
prouvé). La retouche est en ligne depuis la v0.1.6 (la v0.1.5 ne la contient pas) ; l'essai de la fenêtre
sous Windows reste à faire par Matéo, hors de cette spec.
