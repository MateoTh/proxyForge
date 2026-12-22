# refs/quantites-choix-des-arts — quantités et retrait dans le choix des arts

Export Claude Design reçu le 2026-12-21 (`~/Downloads/proxyforge-quantites.zip` :
`proxyforge-quantites.html`, `proxyforge-quantites.md`, `agrandir-img/`).
Importé le 2026-12-21 pour FT-134.

C'est la **référence canonique** de FT-134. Elle complète
`refs/choix-des-arts/` (éventail, panneau en catégories, FT-122 à FT-126) et
`refs/maquette/` (charte Forge) sans les remplacer : sur les écrans qu'elle
redessine, elle fait foi ; ailleurs, les deux autres restent la référence.

## Ce qui est retenu (décisions de Matéo, 2026-12-21)

- **Variante B** : la grille ne change pas ; le compteur « Exemplaires » et
  « Retirer du deck » sont dans le panneau de la carte ouverte. Écrans
  **QB1 à QB9**.
- **Variante A écartée** (compteur sur l'éventail, QA1 à QA9) : ses écrans
  restent dans la page mais ne font pas foi.
- **QC1 écarté** (ajout d'une carte absente du deck par recherche) : ce sera
  une évolution à part, sur la page d'accueil.

| Fichier | Contenu |
|---------|---------|
| `proxyforge-quantites.html` | règles communes, variante A (QA1–QA9), variante B (QB1–QB9), QC1, en sombre puis clair |
| `proxyforge-quantites.md` | note d'interface de Claude Design (règles, deux variantes, point 3, suppositions à vérifier) |

| Code | Écran (variante B) |
|------|--------------------|
| QB1 | Desktop, carte à un exemplaire : « − » grisé, « Retirer du deck » (sombre et clair) |
| QB2 | Desktop, carte à quatre exemplaires |
| QB3 | Desktop, après « + » : cinq exemplaires, le nouveau est ouvert |
| QB4 | Desktop, carte à deux côtés |
| QB5 | Desktop, carte retirée et toast « … retirée du deck · Annuler » |
| QB6 | Téléphone, quatre exemplaires |
| QB7 | Téléphone, un exemplaire, deux côtés |
| QB8 | Web étroit, après « + » |
| QB9 | Téléphone, carte retirée |

## L'ouvrir

Servir le dossier `refs/` (pas seulement ce dossier) : la page charge ses
images depuis `../maquette/agrandir-img/`.

```bash
python3 -I -m http.server 8790 --directory refs
```

puis `http://localhost:8790/quantites-choix-des-arts/proxyforge-quantites.html`.
Les polices viennent de `fonts.googleapis.com` et quatre vignettes de
`api.scryfall.com`, **dans la maquette seulement**.

## Écarts avec l'export

- **Images** : les 24 images de `agrandir-img/` de l'export sont identiques
  octet pour octet à celles de `refs/maquette/agrandir-img/` (vérifié le
  2026-12-21 avec `diff -rq`). Elles ne sont pas dupliquées : les 482 chemins
  `./agrandir-img/…` de la page ont été réécrits en
  `../maquette/agrandir-img/…`. Aucun autre changement dans le HTML.
- Le `.md` est repris tel quel (il parle encore de deux décisions à prendre :
  elles sont prises, voir plus haut).

## Ce qui fait foi

- Le source HTML (dimensions, copy) des écrans QB et le `.md` (règles
  communes, variante B, suppositions à vérifier).
- Le thème reste celui de `refs/maquette/forge-1-charte.dc.html`.
- Ce que la maquette ne dessine pas et que l'app a déjà (case « Pleine
  illustration » des filtres, Langue dans la feuille du téléphone, « Copier
  la decklist ») reste tel qu'aujourd'hui : voir la spec FT-134.
