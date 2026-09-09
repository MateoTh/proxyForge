---
id: FT-027
title: "Échap ferme le panneau ouvert (impressions, choix du dos, Réglages)"
status: approved
priority: medium
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-009, FT-022]
evolves: "FT-009 (panneau d'impressions), FT-022 (panneau du dos), FT-002 (Réglages)"
created: 2026-09-09
updated: 2026-09-09
started: 2026-09-09
completed:
sdd_pipeline: proxyforge-sdd
phase: P2
---

# FT-027 : Échap ferme le panneau ouvert

## Contexte

Demande utilisateur du 2026-09-09 : dans la sélection des éditions, Échap doit
fermer le panneau. Étendu aux deux autres panneaux superposés (choix du dos,
Réglages) pour une règle unique. Chantier niveau 1 : aucun nouvel écran, la
maquette est inchangée.

## Variantes de domaine

| État | Échap | Preuve |
|------|-------|--------|
| Aperçu, panneau « Choisir le dos » ouvert | `closeBackPicker` | AC-1 |
| Aperçu, panneau d'impressions ouvert | `closeCard` | AC-1 |
| Réglages ouverts (toute phase) | `closeSettings` | AC-1 |
| Réglages **et** un panneau d'Aperçu | les Réglages d'abord (ils recouvrent l'écran) | AC-1 |
| Rien d'ouvert | rien | AC-1 |
| Focus dans le champ decklist | Échap remonte au raccourci de la page | AC-1 |

## Critères d'acceptation

- [ ] AC-1 `ForgePage` : Échap appelle exactement la méthode du tableau, une fois ; sans panneau, aucun appel.

## Validation finale / preuves

- [ ] `dart format .` / `flutter analyze` / `flutter test`
- [ ] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| | | | |
