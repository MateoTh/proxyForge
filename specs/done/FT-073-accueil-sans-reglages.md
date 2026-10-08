---
id: FT-073
title: "Mobile : l'Accueil n'a plus d'engrenage (réglages par section)"
status: done
priority: medium
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-070, FT-072]
evolves: "FT-070 (barre de l'Accueil)"
created: 2026-10-08
updated: 2026-10-08
started: 2026-10-08
completed: 2026-10-08
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-073 : Accueil sans réglages

## Contexte

Retour utilisateur du 2026-10-08 : « quand je clique sur les paramètres dans
la page [d'accueil], je tombe sur ceux des proxies […] alors que je ne
devrais pas avoir de paramètres dans la page d'accueil ; si je rentre dans
les proxies j'ai leurs paramètres et si je rentre sur l'imprimante les
paramètres de l'imprimante. »

L'engrenage de l'Accueil venait de la maquette (rangée 1, FT-070). Les deux
sections ont déjà le leur : Repos « Proxies d'un deck » → Réglages de la
forge ; « Jetons thermiques » → Réglages d'impression (FT-072). Seul
l'engrenage de l'Accueil disparaît.

Le pont depuis la decklist, annoncé « FT-073 » dans FT-070 / FT-072, prend
le numéro suivant (FT-074).

Fidélité à `proxyforge.py` : sans objet.

## Contrat UI / copy / responsive (si UI)

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|----------------------|-------|
| Accueil — barre | marque 24 · « proxyforge » | 52, `padding 0 6 0 16` ; **sans engrenage** | `MobileTopBar(showSettings: false)` | — | **écart à la maquette** 1a–1c, décision utilisateur |

## Critères d'acceptation

- [x] AC-1 — l'Accueil n'affiche pas d'engrenage ; le Repos ouvert depuis
  l'Accueil garde le sien (Réglages de la forge) et « Jetons thermiques »
  le sien (Réglages d'impression).

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-10-08 | Engrenage de l'Accueil → Réglages de la forge (FT-070, maquette 1a–1c) | Pas d'engrenage sur l'Accueil | `mobile_welcome_screen.dart`, `mobile_shell_page.dart`, test FT-070 AC-3 |

## Validation finale

- [x] `flutter analyze` — `No issues found!`
- [x] `flutter test` — `+905 -1` ; seul échec `AC-7 - Kill`, intermittent
  préexistant.
- [x] Simulateur iOS : Accueil sans engrenage.

### Verdicts QA

| Date | Verdict | Notes |
|------|---------|-------|
| 2026-10-08 | GO | 1/1 AC. |
