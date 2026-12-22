---
id: EN-010
title: "Cubits séparés — sortir de ForgeCubit ce dont l'état est indépendant"
status: cancelled
priority: low
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [EN-008, EN-009]
created: 2026-12-22
updated: 2026-12-22
started:
completed: 2026-12-22
sdd_pipeline: proxyforge-sdd
phase: P1
---

# EN-010 : Cubits séparés (non retenu — variante C, décision de Matéo)

## Contexte

Lot 3 de la refonte de `ForgeCubit`. EN-008 et EN-009 ont rangé le code et
l'état par fichier, mais il reste **un** cubit et **un** `ForgeState` (22
champs, 21 dépendances au constructeur). Ce lot, lui, change des écrans, les
racines de composition et des tests : il n'est pas mécanique.

## Cadrage — ce que la mesure du couplage montre (2026-12-22)

Trois candidats avaient été cités. Mesure faite sur `cubit/parts/` :

| Candidat | Lit dans l'état commun | Écrit dans l'état commun | Écrans | Tests |
|----------|------------------------|--------------------------|--------|-------|
| Calibrage (`buildCalibrationSheet`, 30 lignes) | `settings`, le jeu, la langue | `calibration` seul | `settings_groups.dart`, `forge_page.dart`, `mobile_forge_page.dart`, `forge_keys.dart` | 26 fichiers pour calibrage et rendu réunis |
| Rendu (carte d'exemple, planche couleur, 219 lignes) | `input`, `preview`, `settings`, `engine`, le jeu | `renderSample`, `colorSheet` ; `emit` remet `renderSample` à zéro quand `input` change | les mêmes | les mêmes |
| Deck en ZIP (255 lignes) | `input`, `phase`, `preview` | `input`, `phase`, `preview`, plus `deckImport`, `importNotice`, `deckExport` ; appelle `loadFile`, `openPreview`, `selectGame`, `keepPrinting`, `_loadDesigns` | — | — |

Conclusions :

- **Deck en ZIP ne se sépare pas** : il pilote l'accueil et l'Aperçu. En
  faire un cubit obligerait à lui exposer la moitié de `ForgeCubit`. Écarté.
- **Calibrage et Rendu sont séparables** : ils ne font que lire l'état commun
  et n'écrivent que leurs trois champs. Un cubit à part devrait recevoir
  `ForgeCubit` (lecture de `state` et écoute de `stream` pour la remise à
  zéro de la carte d'exemple).
- **Gain réel, modeste** : `ForgeState` perd 3 champs sur 22, `ForgeCubit`
  perd 4 dépendances sur 21 (`pdfWriter`, `imageCache`, `sampleUpscaler`,
  `illustrationBlender` : seuls le calibrage et le rendu s'en servent) et environ 250
  lignes. En contrepartie : un second `BlocProvider` dans les trois racines
  (desktop, mobile, web), 4 fichiers d'interface et environ 26 fichiers de
  test à adapter.

## Variantes à arbitrer

| Variante | Contenu | Coût | Avis |
|----------|---------|------|------|
| A | `RenderCubit` : carte d'exemple, planche couleur **et** calibrage (les « planches d'essai » des Réglages) | 3 racines, 4 écrans, ~26 tests | cohérent, mais gain modeste |
| B | Calibrage seul dans un cubit | 3 racines, 2 écrans, ~10 tests | trop petit pour valoir un cubit |
| C | Ne rien séparer ; s'arrêter à EN-008 et EN-009 | aucun | **recommandé** tant qu'aucun chantier ne bute sur `ForgeCubit` |

Avis de l'agent : C. Le vrai problème (un fichier de 4 301 lignes, des
conflits de fusion) est réglé par les lots 1 et 2. La variante A se justifiera
si l'onglet Rendu grossit encore ; elle est alors prête à être reprise ici.

## Objectif

À écrire après l'arbitrage.

## Critères d'acceptation

À écrire après l'arbitrage. Pour la variante A, au minimum :

- [ ] AC-1 : `ForgeState` n'a plus `calibration`, `renderSample`, `colorSheet`.
- [ ] AC-2 : mêmes comportements à l'écran (Réglages desktop, mobile, web),
  prouvés par les tests existants adaptés 1:1, sans en affaiblir un seul.
- [ ] AC-3 : la carte d'exemple est toujours oubliée quand la decklist change.

## Journal de pivot

| Date | Décision | Impacts |
|------|----------|---------|
| 2026-12-22 | **Variante C retenue par Matéo** (« On s'arrête là ») : aucun cubit séparé, la refonte s'arrête à EN-008 et EN-009 | spec rangée dans `specs/done` sans code ; la variante A reste décrite ici si l'onglet Rendu grossit |
| 2026-12-22 | Deck en ZIP écarté du lot (trop couplé à l'accueil et à l'Aperçu) | contredit l'annonce initiale de trois candidats |

## Validation finale

### Verdicts QA

| Date | Verdict | Notes |
|------|---------|-------|
| | | |

## Hors scope

- Les gros fichiers d'interface (`settings_groups.dart`, `design_dialogs.dart`).
