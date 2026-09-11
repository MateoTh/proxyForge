---
id: FT-043
title: "Réglage « Ne pas upscaler » — case persistante dans Réglages, raison distincte du warning"
status: done
priority: medium
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-032, FT-014]
evolves: "FT-032 (Réglages v2), FT-014 (progression upscale), FT-018 (skip par échec/indisponibilité)"
created: 2026-09-11
updated: 2026-09-11
started: 2026-09-11
completed: 2026-09-11
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-043 : Réglage « Ne pas upscaler »

## Contexte

Demande utilisateur du 2026-09-11 : pouvoir générer le PDF/ZIP **sans
upscale**, par choix, pas seulement en secours. Aujourd'hui,
`ForgeSettings.skipUpscale` existe déjà et le pipeline le respecte
(`forge_orchestrator.dart:384`), mais il n'est exposé que par
`ForgeCubit.continueWithoutUpscale()` — un lien texte à sens unique dans
`EngineIndicator`, visible **seulement** quand le moteur est indisponible
(`EngineUnavailable`). Aucun moyen de l'activer volontairement quand le
moteur est prêt, ni de revenir en arrière une fois activé.

Autre défaut découvert en creusant : `_upscale()` émet toujours
`UpscaleSkipped(reason: UpscaleSkipReason.notInstalled)` quand
`skipUpscale == true`, y compris si le moteur est en réalité prêt — le
panneau d'avertissements afficherait alors « Moteur d'upscale indisponible »
à un utilisateur qui a pourtant délibérément choisi de l'ignorer. Nouvelle
raison distincte requise.

## Objectif

Une case à cocher persistante dans Réglages → Installation → « Moteur
d'upscale », visible que le moteur soit prêt ou non, qui pilote
`skipUpscale` dans les deux sens ; un message d'avertissement correct quand
le skip vient d'un choix utilisateur plutôt que d'une indisponibilité.

## Référence design canonique (si UI)

Pas de nouvelle maquette Claude Design (décision utilisateur du
2026-09-11, voir Journal de pivot) : réutilisation à l'identique du visuel
de case à cocher déjà figé pour les jetons (`refs/jetons/`,
`token_section.dart` classe privée `_Checkbox` — case 18×18, radius 4,
`--pr` cochée + coche blanche 12, `--sf`/`--hl` sinon), extrait en widget
partagé pour être réutilisé dans une ligne de réglage standard (case +
libellé, sans le habillage 32×32 spécifique au coin de tuile).

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|--------------------|-----------------|
| Réglages → Installation → Moteur d'upscale | 960×680 | `refs/jetons/` (case à cocher), gabarit `_Group`/`_Note` existant de `refs/reglages-v2/` | Réutilisation exacte des tokens de couleur, radius et icône ; nouvelle ligne (case + libellé + aide), pas de nouveau composant visuel |

## Contrat UI / copy / responsive (si UI)

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|----------------------|----------------|----------------------|------------------------|-------|
| Réglages → Installation → Moteur d'upscale | Case : « Ne pas upscaler ». Aide (13, `--fg3`) : « Les cartes sont utilisées telles quelles, sans passer par le moteur d'upscale. » | Statut existant (icône + libellé + chemin) puis, en dessous, la case + son aide | `_Group`, `_Note`, case à cocher partagée (extraite de `token_section.dart`) | Panneau fixe 480 px, pas de variante | Case toujours activable, que le moteur soit prêt ou non — indépendante du statut affiché au-dessus |
| Aperçu / bannière d'avertissements → section « Upscale ignoré » | Nouveau corps (raison utilisateur) : « Upscale désactivé dans les réglages, le ZIP contient les images brutes » + dimension mono existante | Section inchangée (`_Section` titre « Upscale ignoré ») | `_Section`, `Text.rich` existants | — | Le titre de section reste « Upscale ignoré » dans les trois cas (échec / indisponible / choisi) ; seul le corps change |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|------------------------|----------|--------------------|
| « Moteur d'upscale indisponible » comme raison quand `skipUpscale` vient d'un choix utilisateur | Faux et alarmant si le moteur est en réalité prêt | « Upscale désactivé dans les réglages » |

## Invariants de cohérence (si UI)

- La case reflète toujours `settings.skipUpscale` (y compris si activé via
  l'ancien lien « Continuer sans upscale » de la bannière moteur).
- Le lien « Continuer sans upscale » de `EngineIndicator` (visible
  seulement moteur indisponible) reste un raccourci vers le même réglage,
  pas un état séparé.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|----------------------|----------------|
| `UpscaleSkipReason` | nouveau cas | `skippedByUser` | émis quand `settings.skipUpscale == true`, prioritaire sur les autres causes (même si le moteur est par ailleurs indisponible) | AC-2 |
| `UpscaleSkipReason` | cas existants | `notInstalled` / `failed` | inchangés : émis seulement quand `skipUpscale == false` et que le moteur est indisponible / a échoué | AC-2 |
| `ForgeSettings.skipUpscale` | bool | — | aucun reset automatique (inchangé, dette déjà connue et assumée) | AC-1 |

## Critères d'acceptation

- [x] AC-1 : `ForgeCubit.setSkipUpscale(bool)` bascule `settings.skipUpscale` dans les deux sens ; `continueWithoutUpscale()` reste équivalent à `setSkipUpscale(true)` (test existant `forge_cubit_test.dart` « AC-2 - Missing Upscayl blocks Forger… » inchangé).
- [x] AC-2 : `_upscale()` émet `UpscaleSkipped(reason: UpscaleSkipReason.skippedByUser)` dès que `settings.skipUpscale == true`, y compris moteur prêt + modèle connu ; sans `skipUpscale`, les raisons `notInstalled` / `failed` sont inchangées.
- [x] AC-3 : `upscaleSkippedLead(UpscaleSkipReason.skippedByUser)` renvoie le texte figé ci-dessus ; le panneau d'avertissements l'affiche sans changement de structure (section « Upscale ignoré » inchangée).
- [x] AC-4 : la case « Ne pas upscaler » apparaît dans Réglages → Installation → Moteur d'upscale, cochée/décochée selon `settings.skipUpscale`, activable même moteur prêt ; son aide est affichée en dessous.
- [x] AC-5 : le visuel de case à cocher extrait en widget partagé rend un pixel identique dans `token_section.dart` (tests jetons existants inchangés) et dans la nouvelle ligne de Réglages.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-1 | Présentation (Cubit) | `lib/features/forge/presentation/cubit/forge_cubit.dart` | Ajouter `setSkipUpscale(bool)` ; `continueWithoutUpscale()` délègue |
| AC-2 | Domaine | `lib/features/forge/domain/pipeline/forge_event.dart` | Ajouter `UpscaleSkipReason.skippedByUser` |
| AC-2 | Domaine | `lib/features/forge/domain/forge_orchestrator.dart` | `_upscale()` : choisir la raison selon `skipUpscale` avant les autres causes |
| AC-3 | Présentation (copy) | `lib/features/forge/presentation/formats.dart` | Nouveau cas dans `upscaleSkippedLead` ; nouvelles constantes `skipUpscaleLabel` / `skipUpscaleHelp` |
| AC-4 | Présentation (widget) | `lib/features/forge/presentation/widgets/settings_panel.dart` | Nouvelle ligne case + aide dans `_installation()` ; nouveau callback `onSkipUpscale` |
| AC-4 | Présentation (widget) | `lib/features/forge/presentation/forge_page.dart` | Câbler `onSkipUpscale: cubit.setSkipUpscale` |
| AC-4 | Présentation (clés) | `lib/features/forge/presentation/forge_keys.dart` | `static const settingsSkipUpscale = Key('forge.settings.skipUpscale')` |
| AC-5 | Présentation (widget partagé) | `lib/features/forge/presentation/widgets/forge_checkbox.dart` (nouveau) | Extraire le rendu case 18×18 (couleurs/radius/icône) en widget public |
| AC-5 | Présentation (widget) | `lib/features/forge/presentation/widgets/token_section.dart` | `_Checkbox` interne utilise le widget partagé, conserve son enrobage 32×32 |

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|------------------------------|----------------------------------------|
| Visuel case à cocher | `token_section.dart:556-593` (`_Checkbox`) | Étendu : rendu visuel extrait tel quel, enrobage 32×32 laissé en place pour les jetons, nouvel enrobage « ligne de réglage » pour Réglages |
| Gabarit ligne de réglage + aide | `settings_panel.dart` (`_Group`, `_Note`, ex. section « Sortie ») | Réutilisé tel quel |
| Bascule de réglage bool | `ForgeCubit.setSuffix` / `onDuplex` (pattern `emit(state.copyWith(settings: state.settings.copyWith(...)))`) | Réutilisé tel quel |

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|------------------------|-----------------|--------------------|-----------------|
| `forge_cubit.dart` | Cubit (`bloc_test`) | `test/features/forge/presentation/cubit/forge_cubit_test.dart` | AC-1 : `setSkipUpscale(true)` puis `(false)` bascule `settings.skipUpscale` dans les deux sens |
| `forge_orchestrator.dart` | Domaine | `test/features/forge/domain/forge_orchestrator_test.dart` | AC-2 : cas table existant `skipUpscale` → attend désormais `skippedByUser` ; nouveau cas moteur prêt + `skipUpscale: true` → `skippedByUser` |
| `formats.dart` | Unitaire | `test/features/forge/presentation/formats_test.dart` | AC-3 : `upscaleSkippedLead(skippedByUser)` |
| `settings_panel.dart`, `forge_page.dart` | Widget | `test/features/forge/presentation/forge_page_test.dart` | AC-4 : case visible et cliquable moteur prêt et indisponible, reflète l'état, bascule le réglage ; AC-3 mapping des raisons étendu au nouveau cas |
| `token_section.dart` | Widget (non-régression) | `test/features/forge/presentation/widgets/token_section_test.dart` (si existant) ou `forge_page_test.dart` | AC-5 : rendu jetons inchangé après extraction |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|------------------------|------------------------|-----------------------------|
| 2026-09-11 | Design freeze strict : toute UI nouvelle exige un export Claude Design figé dans la spec | Pour cet ajout ponctuel (une case + une aide, gabarits déjà figés), réutilisation directe du visuel de case à cocher existant sans nouvel export ; validé explicitement par l'utilisateur (choix « Pivot rapide ») | `settings_panel.dart`, nouveau widget partagé de case à cocher |
| 2026-09-11 | `UpscaleSkipReason` à deux cas (`notInstalled`, `failed`) suffisait tant que `skipUpscale` n'était qu'un secours | Ajout de `skippedByUser`, prioritaire, pour ne pas afficher un warning d'indisponibilité quand l'utilisateur a choisi | `forge_orchestrator.dart`, `formats.dart`, tests existants sur le cas `skipUpscale` du tableau `forge_orchestrator_test.dart` |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|---------------------------|--------------------|--------------|
| `skipUpscale` ne se réinitialise jamais automatiquement (reste vrai tant que l'utilisateur ne le décoche pas, y compris entre deux forges) | Comportement déjà existant avant cette feature (`continueWithoutUpscale`), assumé identique pour la case | Réinitialiser au chargement de decklist si jugé surprenant à l'usage réel | — |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design canonique figé ou `N/A` — voir Journal de pivot (réutilisation sans nouvel export)
- [x] QA exécutée (revue directe de l'implémentation, pas d'agent QA séparé pour ce chantier)

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|----------------------|-------------------|
| 2026-09-11 | GO | aucun — 5/5 AC, 369 tests verts (+5 depuis le rouge), analyze clean, build macOS vert (codes de sortie 0/0/0/0) ; non vérifié visuellement dans l'app (pas d'outil de capture macOS disponible dans cette session, seulement les tests de widget) | `015ce0b` |

### Preuves collées

```
$ dart format . ; echo $?
Formatted 159 files (3 changed) in 0.47 seconds.
0
$ flutter analyze ; echo $?
No issues found! (ran in 4.7s)
0
$ flutter test --timeout 60s ; echo $?
00:08 +369: All tests passed!
0
$ flutter build macos --debug ; echo $?
✓ Built build/macos/Build/Products/Debug/proxyforge.app
0
```

Rouge attesté avant le correctif : 204 tests verts, 4 fichiers de test ne
compilant pas faute de `setSkipUpscale`, `UpscaleSkipReason.skippedByUser`
et `ForgeKeys.settingsSkipUpscale` (erreurs de compilation ciblées, aucune
autre régression).

## Hors scope

Réinitialisation automatique de `skipUpscale` ; unification du lien
« Continuer sans upscale » de la bannière moteur avec la nouvelle case (les
deux pilotent le même réglage mais restent deux points d'entrée UI
distincts) ; réglage équivalent pour un upscale forcé même sans decklist.

## Artefacts temporaires

- `refs/skip-upscale-setting/` : aucun prévu (pas de nouvel export)
- `plans/skip-upscale-setting/` : gitignored, jamais source de vérité
