---
id: FT-070
title: "Mobile : écran d'accueil (Proxies d'un deck / Jetons thermiques) et retour depuis Repos"
status: done
priority: medium
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [EN-001, EN-003]
created: 2026-10-07
updated: 2026-10-07
started: 2026-10-07
completed: 2026-10-07
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-070 : Accueil mobile

## Contexte

Demande utilisateur du 2026-10-06 : l'impression thermique de jetons est une
**fonction de proxyforge**, pas une autre app ; il faut « un écran d'accueil
qui permet de se diriger vers la mise en place d'une decklist ou
l'impression thermique de token ». L'impression thermique étant **mobile
seule** (EN-002), l'accueil n'existe que sur mobile ; le desktop est
inchangé.

Maquette du 2026-10-07 (`refs/impression-thermique/proxyforge-mobile-jetons.html`),
rangée 1 : 1a / 1b / 1c Accueil, 1d Repos avec retour ; rangée 10 :
entrée d'accueil normale / appuyée.

Découpage arbitré le 2026-10-07 : FT-070 Accueil (rangée 1) → FT-071
recherche, aperçu, série (2–5) → FT-072 imprimante, impression, réglages
(6–8) → FT-073 pont depuis la decklist (9). L'entrée « Jetons thermiques »
ouvre ici une **coquille technique** (barre retour + titre), remplie par
FT-071.

La ligne « imprimante mémorisée » exige de **retenir l'imprimante d'un
lancement à l'autre** : l'app ne persiste encore aucun réglage. Arbitrage
du 2026-10-07 : un petit fichier JSON local, sans dépendance ajoutée.

Fidélité à `proxyforge.py` : sans objet.

## Objectif

Le mobile s'ouvre sur un Accueil à deux entrées ; « Proxies d'un deck »
mène au Repos existant, qui gagne un retour vers l'Accueil ; « Jetons
thermiques » mène à la coquille de la feature ; l'Accueil indique
l'imprimante associée, lue dans les préférences persistées.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-070-mobile-accueil.md` | Source de vérité exécutable |
| 2 | Demande produit | Échanges des 2026-10-06 / 07 | Intention |
| 3 | UX / maquette | `refs/impression-thermique/proxyforge-mobile-jetons.html` rangées 1 et 10 | Figée ci-dessous |
| 4 | Précédent | `MobileTopBar`, `MobileForgePage`, `refs/mobile/` | Composants et tokens |

## Référence design canonique (si UI)

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Accueil | 402 × 874 | `accueil-a` (clair), `accueil-b` (sombre), `accueil-c` (Pixel, aucune imprimante) | Tokens, dimensions, copy exacts |
| Repos avec retour | 402 × 874 | `repos-retour` (1d) | Barre seule ; le reste du Repos est inchangé |
| Entrée d'accueil | — | rangée 10, « Entrée d'accueil — normale · appuyée » | États |

## Contrat UI / copy / responsive (si UI)

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|----------------------|-------|
| Accueil — barre | marque 24 · « proxyforge » 17/600 · engrenage 44 × 44 `fg3` | `MobileTopBar` existante (52, `padding 0 6 0 16`, `gap 9`) | `MobileTopBar` | — | Engrenage → Réglages existants (`ForgeCubit.openSettings`) ; leur fermeture revient à l'Accueil |
| Accueil — corps | — | colonne `padding 16`, `gap 12` | — | — | — |
| Entrée « deck » | « Proxies d'un deck » 17/600 (`letter-spacing −.01em`) · « Decklist → PDF à imprimer » 13.5 `fg3` | carte `min-height 88`, `padding 16 10 16 16`, `gap 14`, bordure 1 `hl`, radius 12, fond `sf` ; pastille 44 × 44 radius 12 fond `prbg`, icône 22 `prt` (`ForgeIcons.fileText`) ; colonne `gap 3` ; chevron `fg4` | `MobileHomeEntry` | — | Tap → section deck (Repos) |
| Entrée « jetons » | « Jetons thermiques » · « Mini imprimante Bluetooth » | même carte, icône `ForgeIcons.printer`, **suivie dans la même bordure** d'une ligne d'état 40 (`padding 0 16`, `gap 8`, filet haut `hl`, 13 `fg3`) | `MobileHomeEntry` | — | Tap → section jetons |
| Ligne d'état — imprimante associée | pastille 8 `ok` · nom en mono 12.5/500 `fg2` · « · dernière utilisée » | — | — | — | `prefs.printer != null` |
| Ligne d'état — aucune | pastille 8 creuse (bordure 1.5 `bd`) · « Aucune imprimante associée » | — | — | — | `prefs.printer == null` |
| Entrée appuyée | — | fond `hl`, bordure `bd` | — | — | pendant l'appui |
| Repos (1d) | chevron gauche 44 × 44 `prt` · « Proxies d'un deck » 17/600 · engrenage | barre 52, `padding 0 6`, `gap 4` | `MobileTopBar(title:, onBack:)` | — | Retour → Accueil ; reste du Repos inchangé |
| Coquille Jetons thermiques | chevron gauche · « Jetons thermiques » | barre 52 seule, corps vide | `MobileTopBar` | — | **Technique, non produit** (remplacée par FT-071) ; retour → Accueil |
| Retour système Android | — | — | — | — | Sur Repos ou la coquille : revient à l'Accueil ; ailleurs : comportement actuel |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| « Imprimante thermique » comme titre d'entrée | maquette | « Jetons thermiques » |
| « Aucune imprimante » sur l'Accueil | maquette (la forme courte est celle du bandeau, FT-071) | « Aucune imprimante associée » |

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve |
|--------|--------------|--------|---------------------|--------|
| `TokenPrintPrefs` | `printer` | `SavedPrinter(id, name)` ou `null` | — | AC-1 |
| `TokenPrintPrefs` | `density` | `ThermalDensity`, défaut `normal` | — | AC-1 |
| Fichier | absent / illisible / JSON invalide / valeur inconnue | — | préférences par défaut, jamais d'erreur | AC-1 |
| `MobileSection` | `home`, `deck`, `tokens` | départ `home` | — | AC-3 |

## Critères d'acceptation

- [x] AC-1 Préférences (domaine + data) — `JsonTokenPrintPrefsStore`
  relit ce qu'il a écrit (`printer` id + nom, `density`) ; fichier absent,
  illisible, JSON invalide ou densité inconnue → `TokenPrintPrefs()` par
  défaut (aucune imprimante, `normal`) ; l'écriture passe par un `.part`
  renommé.
- [x] AC-2 Cubit — `TokenPrintCubit.start()` charge les préférences dans
  l'état (`prefsLoaded`).
- [x] AC-3 Accueil (présentation) — au lancement mobile, l'Accueil est
  affiché avec la copy et la géométrie du contrat ; ligne d'état
  « GB03 · dernière utilisée » avec imprimante, « Aucune imprimante
  associée » sinon ; « Proxies d'un deck » ouvre le Repos ; « Jetons
  thermiques » ouvre la coquille ; l'engrenage ouvre les Réglages, et leur
  fermeture rend l'Accueil.
- [x] AC-4 Repos avec retour — sur le Repos ouvert depuis l'Accueil, la
  barre montre le chevron et « Proxies d'un deck » ; le chevron, comme le
  retour système, rend l'Accueil ; la coquille Jetons thermiques fait de
  même.

## Spécification technique

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-1 | domaine | `token_print/domain/models/token_print_prefs.dart`, `ports/token_print_prefs_store.dart` | créer |
| AC-1 | data | `token_print/data/json_token_print_prefs_store.dart` | créer |
| AC-2 | présentation | `token_print/presentation/cubit/token_print_cubit.dart`, `token_print_state.dart` | créer |
| AC-3 | présentation | `lib/app/mobile_shell_page.dart`, `token_print/presentation/mobile/screens/mobile_welcome_screen.dart`, `…/widgets/mobile_home_entry.dart`, `token_print/presentation/mobile/token_print_formats.dart` | créer |
| AC-3 | app | `lib/main.dart`, `lib/app/mobile_composition_root.dart` | monter la coquille mobile, `buildTokenPrintCubit` |
| AC-4 | présentation | `forge/presentation/mobile/widgets/mobile_top_bar.dart`, `mobile_home_screen.dart`, `mobile_forge_page.dart` | `title` / `onBack` optionnels, `onHome` |

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé tel quel / étendu / aucun |
|-----------|-----------|--------------------------------------|
| Barre de titre | `MobileTopBar` (FT-044) | étendu (`title`, `onBack`) |
| Chevron retour 44 `prt` | `MobileTokensScreen` (FT-048) | même forme |
| Écriture `.part` + renommage | `DiskImageCache` | même forme |

## Scénarios BDD de cadrage

```gherkin
Feature: Accueil mobile

  Scenario: AC-3 - Arrivée
    Given l'app mobile vient de démarrer et GB03 est l'imprimante associée
    Then je vois « Proxies d'un deck », « Jetons thermiques » et « GB03 · dernière utilisée »

  Scenario: AC-4 - Aller-retour vers la decklist
    Given je suis sur l'Accueil
    When je touche « Proxies d'un deck » puis le chevron retour
    Then je reviens sur l'Accueil

  Scenario: AC-1 - Préférences illisibles
    Given le fichier de préférences contient du JSON invalide
    Then aucune imprimante n'est associée et la noirceur vaut « Normal »
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `json_token_print_prefs_store.dart` | data | `token_print/data/json_token_print_prefs_store_test.dart` | aller-retour, absent, invalide, densité inconnue |
| `token_print_cubit.dart` | présentation | `token_print/presentation/token_print_cubit_test.dart` | `start` charge |
| `mobile_shell_page.dart`, `mobile_welcome_screen.dart` | présentation | `test/app/mobile_shell_page_test.dart` | copy, géométrie, navigation, retour système, réglages |
| `mobile_top_bar.dart` | présentation | `test/app/mobile_shell_page_test.dart` | chevron + titre |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| AC-1 | — | préférences illisibles | store | domaine, data | — |
| AC-2 | — | — | cubit | cubit | — |
| AC-3 | Accueil | arrivée | shell | shell, accueil | capture simulateur iOS |
| AC-4 | Repos 1d | aller-retour | shell | barre, Repos | — |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| | | | |

## Validation finale

- [x] `flutter analyze` — `No issues found!`
- [x] `flutter test` — `+822 -1` ; seul échec `process_upscale_runner_test.dart:
  AC-7 - Kill`, préexistant (voir EN-002).
- [x] Docs synchronisées (`agents/architecture/overview.md`)
- [x] Simulateur iOS (iPhone 17) : Accueil (« Aucune imprimante associée »),
  « Proxies d'un deck » → Repos avec chevron, chevron → Accueil ; capture
  `refs/impression-thermique/preuve-ft070-accueil.png`.

### Verdicts QA

| Date | Verdict | Notes |
|------|---------|-------|
| 2026-10-07 | GO | 4/4 AC. Ligne d'état avec imprimante non vue sur appareil (aucune associée tant que FT-072 n'existe pas) ; couverte par les tests. |

## Hors scope

- Contenu de « Jetons thermiques » (FT-071), imprimante et réglages
  d'impression (FT-072), pont depuis la decklist (FT-073).
- Barre des écrans En cours / Terminé / Aperçu (inchangée).
- Desktop.
