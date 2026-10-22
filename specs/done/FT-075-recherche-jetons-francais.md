---
id: FT-075
title: "Jetons thermiques : chercher un jeton par son nom français"
status: done
priority: medium
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-071]
evolves: "EN-002 AC-1 / AC-2 (recherche de jetons)"
created: 2026-10-22
updated: 2026-10-22
started: 2026-10-22
completed: 2026-10-22
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-075 : Recherche de jetons en français

## Contexte

Demande utilisateur du 2026-10-22 : « ça serait bien qu'on puisse taper en
français les noms des tokens, en plus de l'anglais ».

Constat (requêtes Scryfall du 2026-10-22) : la recherche Scryfall connaît
les noms imprimés français des **cartes** (`Foudre lang:fr` → Lightning
Bolt) mais **aucune impression française de jeton** (`lang:fr t:token` → 0
résultat). Scryfall ne peut donc pas traduire « Trésor » ou « Gobelin ».

Les jetons portent presque tous le nom de leurs **sous-types**, et les cartes
françaises traduisent ces sous-types dans leur ligne de type imprimée, dans
le même ordre que l'anglais, reliés par « et » :
`Creature — Human Warrior` ↔ `Créature : humain et guerrier`. Un
dictionnaire sous-type français → anglais se **génère** donc depuis
Scryfall (prototype : 173 des 214 sous-types de jetons traduits ; manquants :
types rares, Universes Beyond, et quelques récents sans impression
française — Blood, Map, Powerstone, Incubator, Servo, Spawn, Scion…).

Arbitrages du 2026-10-22 : le **ticket reste en anglais** (nom, type, règles
de Scryfall) — le français ne sert qu'à trouver ; à faire maintenant.

Pas de traduction écrite à la main : une traduction absente du dictionnaire
reste cherchable en anglais (aucun risque de terme officiel inexact).

Fidélité à `proxyforge.py` : sans objet.

## Objectif

Taper « trésor », « gobelin », « guerrier elfe » ou « Saprobionte » trouve
les mêmes jetons que « treasure », « goblin », « elf warrior » ou
« saproling » ; l'anglais marche comme avant.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve |
|--------|--------------|--------|---------------------|--------|
| Requête | casse, accents, tirets | « Trésor », « tresor », « TRÉSOR » | identiques (minuscules, sans accents) | AC-1 |
| Requête | termes | mots français (simples ou composés, ex. « chauve-souris », « peuple fée ») | le plus long terme connu d'abord | AC-1 |
| Requête | mot inconnu | ex. « treasure », « marit » | gardé tel quel (anglais, nom propre) | AC-1 |
| Requête | ordre | « guerrier elfe » / « elfe guerrier » | indifférent : un filtre `name:` par mot | AC-2 |
| Requête | rien de traduit | « goblin » | requête d'avant, inchangée (`name:"goblin"`) | AC-2 |
| Classement | nom exact | mêmes mots que la requête traduite, ordre libre | passe devant | AC-1 |
| Dictionnaire | absent / illisible | — | recherche anglaise seule, sans erreur | AC-3 |

## Critères d'acceptation

- [x] AC-1 Traduction (domaine) — `TokenNameTranslator.translate(q)` rend
  les mots anglais : « Trésor » → `[treasure]`, « guerrier elfe » →
  `[warrior, elf]`, « chauve-souris » → `[bat]`, « peuple fée » →
  `[faerie]`, « goblin » → `null` (rien de traduit) ; `TokenSearch` classe
  devant les noms faits exactement de ces mots.
- [x] AC-2 Requête (data) — avec une traduction,
  `searchTokens` envoie `(t:token or t:emblem) name:"warrior" name:"elf"` ;
  sans traduction, la requête d'EN-002 est inchangée.
- [x] AC-3 Dictionnaire (data) — `assets/token_names_fr.json` (généré par
  `tool/gen_token_names_fr.py`, horodaté) est chargé au démarrage ; absent ou
  illisible → dictionnaire vide.
- [x] AC-4 Écran — l'indice du champ reste « Nom du jeton » ; « Aucun jeton
  nommé “…” » affiche la saisie d'origine ; le texte d'aide « Les noms de
  jetons sont en anglais, comme sur Scryfall. » devient faux et passe à
  « Cherche en français ou en anglais. » (**écart à la maquette** 3e).

## Spécification technique

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-1 | domaine | `token_print/domain/token_name_translator.dart`, `token_search.dart` | créer / modifier |
| AC-2 | domaine + data | `ports/token_search_gateway.dart` (`searchTokens(name, {words})`), `forge/data/http_scryfall_gateway.dart` | modifier |
| AC-3 | data / outil | `tool/gen_token_names_fr.py`, `assets/token_names_fr.json`, `pubspec.yaml`, `mobile_composition_root.dart` | créer / modifier |
| AC-4 | présentation | `token_print_formats.dart` | copy |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-10-22 | « Les noms de jetons sont en anglais, comme sur Scryfall. » (maquette 3e) | « Cherche en français ou en anglais. » | copy de l'état « Aucun résultat » |

## Validation finale

- [x] `flutter analyze` — `No issues found!`
- [x] `flutter test` — `+924 -1` ; seul échec `AC-7 - Kill`, intermittent
  préexistant. Fichiers `token_print` + `app` + gateway : `+222`, verts.
- [x] Dictionnaire : 132 termes, 41 sous-types sans impression française ;
  le générateur, relancé, redonne le même fichier (pauses sur 429).
- [ ] Vérifié sur le OnePlus 9 (« trésor », « guerrier elfe ») — téléphone
  débranché au moment de la clôture, à faire au prochain branchement.

### Verdicts QA

| Date | Verdict | Notes |
|------|---------|-------|
| 2026-10-22 | GO | 4/4 AC. Réserve : essai sur l'appareil à faire. Scryfall a limité les requêtes du prototype (429) : l'outil espace désormais ses appels de 600 ms et attend sur 429. |

## Hors scope

- Ticket en français (décision utilisateur : anglais).
- Traductions manuelles des sous-types manquants.
- Noms propres de jetons (Marit Lage, The Atropal…) : déjà en anglais.
