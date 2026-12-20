---
id: FT-129
title: "Le logo de la barre (desktop et web large) ramène à l'accueil"
status: approved
priority: medium
assigned_to: "Matéo"
assigned_agent: "claude"
depends_on: [FT-089, FT-097, FT-107, FT-111, FT-128]
evolves: "FT-089 / FT-107 (barre web et desktop : la marque devient un bouton hors de l'accueil)"
created: 2026-12-20
updated: 2026-12-20
started: 2026-12-20
completed:
sdd_pipeline: proxyforge-sdd
phase: P6
---

# FT-129 : Le logo ramène à l'accueil

> **Arbitrages de Matéo du 2026-12-20** (questions posées avant la spec,
> recommandation retenue à chaque fois) : voir « Décisions ». La spec
> transcrit ces arbitrages ; Matéo n'en a pas relu le texte (à relire
> avec l'essai réel). Branche
> `ft/icone-accueil` (worktree `../proxyforge-icone-accueil`, depuis `main`
> d5085b1). Chantier niveau 2 court : spec → tests rouges → code → QA →
> essai réel de Matéo. Pas de fusion dans `main`, pas de push, pas de tag
> sans son mot.

## Contexte

Demande de Matéo (2026-12-16) : « Rendre l'icône (en haut à gauche)
cliquable pour pouvoir retourner au home à tout moment. »

Constat sur `main` d5085b1 (2026-12-20) :

- La marque (logo `ProxyforgeMark` 28 + « proxyforge ») est dans
  `WebAppBar`, utilisée par le **web large** (≥ 720 px) **et le desktop**
  (FT-107 : la barre web remplace la barre de titre). Elle est visible à
  toutes les phases.
- Sur **téléphone et web étroit** (`MobileTopBar`), le logo n'apparaît que
  sur la barre « marque », c'est-à-dire sur l'accueil lui-même (Accueil
  natif, Repos du web étroit) ; les autres écrans portent un titre et, au
  besoin, un chevron retour. Ajouter le logo à ces barres changerait leur
  mise en page (design-freeze) : hors scope.
- Les choix de l'Aperçu (arts, designs perso, langues) sont écrits dans la
  decklist au fil de l'eau (`rewriteDecklist`, `rewriteCardLines`) :
  quitter l'Aperçu par « Retour » (`closePreview`) ne perd rien.
- « Modifier la decklist » à Terminé (`editDecklist`, FT-097) revient au
  Repos en gardant la decklist, focus dans le champ.
- Le changement d'étape est animé (FT-128, MA13, `PhaseMotion`) : il suit
  `ForgeState.phase`, donc tout retour qui change la phase passe par la
  même transition.

## Décisions de Matéo (2026-12-20, à ne pas rouvrir)

| # | Question | Décision |
|---|----------|----------|
| D1 | FT-128 encore dans `specs/active` | Close et rangée dans `specs/done` (6b4ed6b) |
| D2 | Plateformes | **Desktop + web large** (la barre commune) ; logo **et** mot « proxyforge » forment un seul bouton. Téléphone et web étroit inchangés |
| D3 | Depuis l'Aperçu | **Retour direct**, même effet que « Retour », pas de dialogue |
| D4 | Pendant une forge | **Clic inactif** (bouton désactivé, comme « Réglages ») ; « Annuler » reste le seul arrêt |
| D5 | Depuis Terminé | **Même effet que « Modifier la decklist »** (decklist gardée, focus dans le champ) |
| D6 | Depuis l'accueil (Repos, Erreur) | **Pas un bouton** : ni curseur main, ni focus, ni bouton lu |
| D7 | Réglages ouverts, grande carte, cadrage | Réglages ouverts : le clic les **ferme et ramène à l'accueil** ; sous la grande carte ou le cadrage : **désactivé**, comme « Réglages » |
| D8 | Survol et focus | Survol : **curseur main seul**, aucun effet visuel. Focus clavier : le surlignage des boutons de la barre (`hl` à 50 %, celui de « Réglages »), rien à la souris |

## Objectif

Depuis l'Aperçu ou Terminé, sur desktop et web large, un clic (ou Entrée /
Espace au clavier) sur la marque de la barre ramène à l'accueil, sans rien
perdre de la decklist, avec la transition MA13. Rien ne bouge à l'écran.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-129-logo-accueil.md` | Source de vérité exécutable |
| 2 | Demande produit | Matéo, 2026-12-16 ; arbitrages D1–D8 du 2026-12-20 | Intention |
| 3 | UX / maquette | `refs/maquette/forge-7-web.dc.html` (barre W1–W8), FT-107, FT-111 | Inchangée : aucun pixel ne bouge |

## Référence design canonique

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Barre web / desktop | ≥ 720 px, desktop | `refs/maquette/forge-7-web.dc.html` (barre de 64, logo 28 + « proxyforge » `title` gras), telle que livrée par FT-105 / FT-107 / FT-111 | Aucune modification visuelle ; seuls le comportement, le curseur, le focus clavier et la sémantique s'ajoutent |

Aucun écran nouveau, aucun dialogue, aucun élément visuel nouveau. Le seul
rendu ajouté est le surlignage de focus clavier, déjà celui des boutons de
la même barre (D8).

## Contrat UI / copy / responsive

| Flux / écran | Copy figée | Comportement | Composants partagés | Variantes | Notes |
|--------------|------------|--------------|---------------------|-----------|-------|
| Barre, Aperçu et Terminé | Libellé lu (lecteur d'écran) : **« Revenir à l'accueil »** — constante `homeButtonLabel` de `web/web_formats.dart` | Marque = un bouton (`ForgeKeys.webHome`) ; clic, Entrée, Espace → accueil | `WebAppBar`, `ForgeCubit.goHome` | desktop, web ≥ 720 | Zone cliquable : logo + espace + mot, 44 de haut centrée dans la barre de 64 (la mise en page de la marque ne change pas) |
| Barre, En cours ; Aperçu sous grande carte ou cadrage | — | Bouton **désactivé** : lu « Revenir à l'accueil », désactivé ; pas de curseur main ; pas de focus | idem | idem | Comme « Réglages » |
| Barre, Repos et Erreur | — | Marque **non interactive** (comme avant FT-129) | `WebAppBar` | idem | D6 |
| Téléphone, web < 720 | — | Inchangé | `MobileTopBar` non touchée | — | D2 |

**Texte nouveau à retrouver** (chantier « langue d'affichage » à suivre) :
une seule chaîne, `homeButtonLabel = 'Revenir à l'accueil'`, dans
`lib/features/forge/presentation/web/web_formats.dart`, à côté de
`windowsDownloadLabel`. Aucun autre texte.

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| Infobulle sur le logo | Élément visuel nouveau (design-freeze) | Aucune infobulle |
| « Accueil », « Home » | Moins clair à l'écoute | « Revenir à l'accueil » |

## Invariants de cohérence

- I1 : position et taille du logo et du mot « proxyforge » identiques, que
  la marque soit un bouton ou non, à toutes les phases (mesuré au pixel).
- I2 : aucun effet au survol (ni couleur, ni fond, ni mouvement) ; le
  curseur main seul signale le bouton.
- I3 : un retour à l'accueil par le logo produit exactement l'état du
  geste de l'écran équivalent (« Retour » à l'Aperçu, « Modifier la
  decklist » à Terminé), Réglages fermés en plus.
- I4 : le retour change `phase` : la transition MA13 (et « moins de
  mouvement ») s'applique sans code d'animation nouveau.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `ForgeState` | `phase` | `idle`, `failed` | Pas de bouton ; `goHome` sans effet | AC-5 |
| | | `running` | Bouton désactivé ; `goHome` sans effet | AC-6 |
| | | `preview` | Comme `closePreview` | AC-3 |
| | | `done` | Comme `editDecklist` (+ focus du champ) | AC-4 |
| `PreviewState` | `zoom`, `crop` | non nuls | Bouton désactivé ; `goHome` sans effet | AC-8 |
| `ForgeState` | `settingsOpen` | vrai (Aperçu, Terminé) | Réglages fermés, puis retour | AC-7 |
| Plateforme | web < 720, téléphone | — | Inchangé | AC-9 |

`ForgeState.canGoHome` porte la règle (vrai en `preview` sans grande carte
ni cadrage, et en `done`) ; `ForgeCubit.goHome()` l'applique.

## Persistance / offline

`N/A` : aucune donnée nouvelle ; les Réglages sont déjà enregistrés au fil
de l'eau.

## Critères d'acceptation

- [x] AC-1 : En Aperçu et à Terminé (desktop et web large), la marque est
  un bouton `ForgeKeys.webHome` : lu « Revenir à l'accueil » (bouton,
  activé), curseur main au survol, focusable au clavier, activé par
  Entrée et Espace ; zone de 44 de haut au moins.
- [x] AC-2 : I1 et I2 — mise en page de la marque inchangée à toutes les
  phases ; aucun effet au survol ; le focus clavier montre le surlignage
  `hl` à 50 %.
- [x] AC-3 : Depuis l'Aperçu, le clic ramène au Repos avec la decklist
  réécrite (mêmes champs que `closePreview`), l'accueil s'affiche.
- [x] AC-4 : Depuis Terminé, le clic ramène au Repos avec la decklist
  (mêmes champs que `editDecklist`), le champ decklist reçoit le focus.
- [x] AC-5 : Au Repos et en Erreur, la marque n'est pas un bouton (aucun
  `webHome`, aucun nœud bouton « Revenir à l'accueil »), même Réglages
  ouverts ; `goHome` n'émet rien.
- [x] AC-6 : En cours, le bouton est désactivé ; un clic ne change rien
  (le run continue) ; `goHome` n'émet rien.
- [x] AC-7 : Réglages ouverts en Aperçu ou à Terminé, le clic ferme les
  Réglages et ramène au Repos.
- [x] AC-8 : En Aperçu sous la grande carte ou le cadrage, le bouton est
  désactivé et `goHome` n'émet rien.
- [x] AC-9 : Téléphone et web étroit : aucun bouton `webHome`, barres
  inchangées.
- [x] AC-10 : Copy : `homeButtonLabel == 'Revenir à l'accueil'`, seul
  texte nouveau.

## Cible de convergence

- `WebAppBar` reçoit `onHome` (`VoidCallback?`) et `homeEnabled` : marque
  nue si `onHome` est nul et le bouton non demandé ; sinon un bouton sans
  fond ni filet, overlay `hl` à 50 % au focus seulement.
- `ForgePage` passe `onHome` hors de l'accueil, actif si
  `state.canGoHome`, et remet le focus dans le champ à l'arrivée depuis
  Terminé (même code que « Modifier la decklist »).
- Pas de reliquat.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-3–8 | État / Cubit | `presentation/cubit/forge_state.dart`, `forge_cubit.dart` | `canGoHome`, `goHome()` |
| AC-1, 2, 5, 6, 8 | Widget | `presentation/web/web_app_bar.dart` | Marque bouton / désactivée / nue |
| AC-4, 5 | Page | `presentation/forge_page.dart` | Branchement, focus du champ |
| AC-1, 10 | Copy | `presentation/web/web_formats.dart` | `homeButtonLabel` |
| AC-1 | Clés | `presentation/forge_keys.dart` | `webHome` |

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé |
|-----------|-----------|-----------|
| Retour depuis l'Aperçu | `ForgeCubit.closePreview` | Tel quel |
| Retour depuis Terminé + focus | `ForgeCubit.editDecklist`, `forge_page.dart` (`onEditDecklist`) | Tel quel |
| Désactivation pendant le run / grande carte / cadrage | `_webSettings` de `forge_page.dart` | Même règle |
| Surlignage de focus | `ForgeSecondaryButton.flat` (`hl` à 50 %) | Même couleur, au focus seul |
| Transition | `PhaseMotion` (FT-128 MA13) | Inchangée |

## Scénarios BDD de cadrage

### Cubit

```gherkin
Feature: ForgeCubit.goHome

  Scenario: AC-3 - Depuis l'Aperçu
    Given une decklist en Aperçu dont un art a été changé
    When goHome
    Then phase = idle, preview nul, la decklist réécrite est gardée

  Scenario: AC-4 - Depuis Terminé
    Given une forge terminée
    When goHome
    Then phase = idle, outcome nul, la decklist est gardée

  Scenario: AC-7 - Réglages ouverts
    Given l'Aperçu avec les Réglages ouverts
    When goHome
    Then settingsOpen = faux et phase = idle

  Scenario Outline: AC-5, AC-6, AC-8 - Sans effet
    Given l'état <état>
    When goHome
    Then aucun état n'est émis
    Examples: idle | failed | running | preview + zoom | preview + crop
```

### Barre

```gherkin
Feature: La marque de la barre

  Scenario: AC-1 - Bouton en Aperçu
    Given le desktop en Aperçu
    Then un bouton « Revenir à l'accueil » activé et focusable, curseur main
    When j'appuie sur Entrée après lui avoir donné le focus
    Then l'accueil s'affiche

  Scenario: AC-2 - Mise en page inchangée
    Given la barre au Repos, puis en Aperçu
    Then le logo et le mot ont les mêmes rectangles

  Scenario: AC-4 - Focus après Terminé
    Given le desktop à Terminé
    When je clique sur la marque
    Then l'accueil s'affiche et le champ decklist a le focus

  Scenario: AC-5 - Accueil
    Given le Repos ou l'Erreur, Réglages ouverts ou non
    Then aucun bouton webHome

  Scenario: AC-6 - En cours
    Given une forge en cours
    Then le bouton est désactivé ; un clic laisse la forge en cours

  Scenario: AC-9 - Web étroit
    Given le web à 390 px en Aperçu
    Then aucun bouton webHome
```

## Tests requis

| Fichier lib | Couche | Fichier de test | Cas minimum |
|-------------|--------|-----------------|-------------|
| `forge_cubit.dart`, `forge_state.dart` | Cubit | `test/features/forge/presentation/cubit/forge_cubit_go_home_test.dart` | AC-3 à AC-8 |
| `web_app_bar.dart`, `forge_page.dart` | Widget | `test/features/forge/presentation/web/logo_accueil_test.dart` | AC-1, 2, 4, 5, 6, 7, 8, 9, 10 |

## Matrice AC → BDD → tests → code → preuves

| AC | Scénarios | Tests | Code | Preuves |
|----|-----------|-------|------|---------|
| AC-1 | Bouton en Aperçu | `logo_accueil_test` | `web_app_bar.dart` | QA |
| AC-2 | Mise en page | `logo_accueil_test` | `web_app_bar.dart` | QA |
| AC-3 | Depuis l'Aperçu | `forge_cubit_go_home_test`, `logo_accueil_test` | `forge_cubit.dart` | QA |
| AC-4 | Depuis Terminé, focus | les deux | `forge_cubit.dart`, `forge_page.dart` | QA |
| AC-5 | Accueil | les deux | `forge_page.dart` | QA |
| AC-6 | En cours | les deux | `forge_state.dart` | QA |
| AC-7 | Réglages ouverts | les deux | `forge_cubit.dart` | QA |
| AC-8 | Grande carte, cadrage | les deux | `forge_state.dart` | QA |
| AC-9 | Web étroit | `logo_accueil_test` | — | QA |
| AC-10 | Copy | `logo_accueil_test` | `web_formats.dart` | QA |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts |
|------|---------------------|-------------------|---------|
| 2026-12-20 | Brief : « logo introuvable sur desktop » | Il y est, par `WebAppBar` (FT-107) | Desktop dans le scope (D2) |
| 2026-12-20 | FT-129 pris en parallèle par la spec langue d'affichage (`ft/langue-affichage`, c6d4509) | **Décision de Matéo** (« Langue passe en FT-130 ») : FT-129 reste à cette spec, la langue devient FT-130 ; décision transmise à la session du chantier langue | Rien à changer ici ; à la fusion, conflit sur `specs/done/FT-128-micro-animations.md` (rangée sur les deux branches) |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| — | | | |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design canonique : inchangé (`refs/maquette/forge-7-web.dc.html`)
- [x] QA exécutée
- [x] Essai réel de Matéo sur macOS (GO, 2026-12-20) ; web large essayé par l'agent seulement ; Windows au prochain build

### Preuves (2026-12-20, HEAD a40ea02)

```
$ dart format .
Formatted 704 files (2 changed)   # tool/qa/ft128_l2|l3_frames_test.dart, hors FT-129 : remis tels quels
$ flutter analyze
211 issues found.   # 0 error, 0 warning ; main d5085b1 : 210 (+1 : import material.dart déprécié du nouveau test, comme tous les tests de widgets)
$ flutter test test/features/forge/presentation/web/logo_accueil_test.dart test/features/forge/presentation/cubit/forge_cubit_go_home_test.dart
00:06 +37: All tests passed!
$ flutter test
02:00 +2991 -1: Some tests failed.   # AC-7 Kill de process_upscale_runner, rouge aussi sur main d5085b1 (vérifié ce jour), sans lien
$ flutter build web
✓ Built build/web
```

Essai dans le navigateur intégré (build web servi en local, 1280 × 800,
decklist d'exemple, Scryfall réel) : Aperçu ouvert, marque à la même
place, aucun effet au survol, curseur `pointer` ; clic → accueil, decklist
gardée ; Tab → surlignage de focus sur la marque, Entrée → accueil.
L'app macOS n'a pas été lancée (essai de Matéo).

Écart technique relevé : le curseur par défaut d'`InkWell` reste la
flèche sur desktop ; le curseur main est posé explicitement (AC-1).

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-12-20 | **en attente de l'essai réel** : AC-1 à AC-10 verts en test, web large essayé dans le navigateur | essai de Matéo sur macOS et web large ; Windows au prochain build ; relecture du texte de la spec | a40ea02 |
| 2026-12-20 | **GO de Matéo** (« GO, c'est bon ») après son essai de l'app macOS (build debug de 495cc77, moteur compris) | web large non essayé par Matéo (essayé par l'agent) ; Windows au prochain build | 495cc77 |

## Hors scope

- Le logo sur téléphone et web étroit, ou tout ajout de logo aux barres
  qui n'en ont pas.
- Un dialogue de confirmation, une infobulle, un effet de survol.
- Un raccourci clavier global « accueil ».
- Les écrans du flux Jetons thermiques (mobile seul).

## Artefacts temporaires

- `plans/icone-accueil/` : gitignored.
