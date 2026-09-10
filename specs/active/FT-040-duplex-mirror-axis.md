---
id: FT-040
title: "Recto-verso : axe du miroir indépendant de l'orientation de la page — Bord long = livre (colonnes), court = calendrier (lignes)"
status: active
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-010, FT-016]
evolves: "FT-010 (miroir duplex), FT-012 / FT-032 (aide du réglage)"
created: 2026-09-10
updated: 2026-09-10
started: 2026-09-10
completed: ""
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-040 : Axe du miroir recto-verso indépendant de l'orientation

## Contexte

Impression réelle du 2026-09-10 (`~/Downloads/A3 Thebault Matéo (1).pdf`,
12 pages, A3 1 mm → paysage 6 × 3, Bord long, dos « Proxy ») chez un
imprimeur, recto-verso laissé au réglage par défaut du copieur : le verso de
la **dernière** position de la planche 1 (Hydroelectric Specimen, bas droite)
s'est retrouvé derrière la **première** (Blech, Loafing Pest, haut gauche).

FT-010 faisait dépendre l'axe du miroir de l'orientation : « bord long » d'une
page paysage = bord haut/bas → pliage calendrier → miroir **en lignes** (c'est
la convention IPP / macOS pour une imprimante de bureau). Or un copieur en mode
par défaut (« livre » : recto et verso de même sens haut-bas) retourne la
feuille autour de l'axe **vertical de l'image**, quelle que soit sa forme →
miroir **en colonnes**. C'est aussi ce que fait Proxxied (A3 portrait, colonnes)
et ce que l'utilisateur observe. Les deux réglages ne diffèrent que d'une
rotation de 180° du verso : le choix se fait donc par rapport à l'**image**,
jamais par rapport à la feuille.

Décision du 2026-09-10 : l'axe ne dépend plus de l'orientation. **Bord long**
= la feuille se tourne **comme un livre** → miroir en colonnes ; **court** =
**comme un calendrier** → miroir en lignes. Les libellés du segmenté restent
ceux de la maquette (« Bord long » / « court ») ; l'aide dit ce que l'on
observe, au lieu de « le pli de votre imprimante ».

## Variantes

| Réglage | Orientation | Avant (FT-010) | Après | Preuve |
|---------|-------------|----------------|-------|--------|
| `longEdge` | portrait (A4 1 mm, 3 × 3) | colonnes `(columns − 1 − c, r)` | **inchangé** : colonnes | AC-1 |
| `longEdge` | paysage (A4 3 mm 4 × 2, A3 1 mm 6 × 3) | lignes | **colonnes** | AC-1 |
| `shortEdge` | portrait | lignes | **inchangé** : lignes | AC-1 |
| `shortEdge` | paysage | colonnes | **lignes** `(c, rows − 1 − r)` | AC-1 |
| Aide (segmenté v1, `duplexHelp`) | | « Bord long / court : le pli de votre imprimante en recto-verso. » | « Bord long : la feuille se tourne comme un livre ; court : comme un calendrier. » | AC-2 |
| Note Réglages v2 (`printNote`) | | « Bord long : le pli de votre imprimante » | « Bord long : la feuille se tourne comme un livre » / « Bord court : … comme un calendrier » | AC-2 |

## Critères d'acceptation

- [ ] AC-1 Planificateur : A4 3 mm (paysage 4 × 2) bord long, DFC au 1ᵉʳ rang → verso en (c = **3**, r = 0) ; bord court → (c = 0, r = **1**) ; A3 1 mm (paysage 6 × 3) bord long, Bolt puis DFC → dos par défaut en (**5**, 0), verso de la DFC en (**4**, 0). A4 1 mm portrait inchangé (bord long → (2, 0), bord court → (0, 2)).
- [ ] AC-2 Copy : `duplexHelp` et `printNote` portent les nouvelles phrases ; le panneau Réglages (onglet Deck) les affiche.

## Écarts consignés

| Date | Point | Décision | Type |
|------|-------|----------|------|
| 2026-09-10 | Aide « le pli de votre imprimante » (maquette FT-012, reprise FT-032) | remplacée par la description observable livre / calendrier ; libellés du segmenté inchangés | copy |

## Hors périmètre

Page portrait avec contenu tourné (lèverait toute ambiguïté de pilote, mais le
PDF s'afficherait de côté) ; renommer les segments « Livre / Calendrier »
(maquette) ; planche de calibrage.

## Validation finale / preuves

- [ ] `dart format .` / `flutter analyze` / `flutter test` (codes de sortie vérifiés)
- [ ] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|

### Preuves collées
