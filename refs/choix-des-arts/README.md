# refs/choix-des-arts — refonte du choix des arts dans l'Aperçu

Export Claude Design du 2026-12-14 (`~/Downloads/proxyforge-refonte-arts.zip`,
avec `~/Downloads/proxyforge-refonte-arts.md`, identique à celui du ZIP).
Prompt d'origine : coffre, `notes/prompt-claude-design-choix-des-arts.md`
(validé par Matéo le 2026-12-13). Claude Design a proposé plusieurs
approches ; Matéo a retenu **l'éventail** (2026-12-14), la seule que dessine
cette page.

C'est la **référence canonique** du chantier « choix des arts » (FT-122 et
suivantes). Elle complète `refs/maquette/` sans la remplacer : sur les écrans
qu'elle redessine, elle fait foi ; ailleurs, la maquette Forge reste la
référence.

| Fichier | Contenu |
|---------|---------|
| `proxyforge-refonte-arts.html` | règles, **prototype cliquable** (1280 × 720), écrans A à K en sombre puis clair |
| `proxyforge-refonte-arts.md` | spécification d'interface (règles, éventail, panneau, mobile, libellés, cas limites) |

| Code | Écran |
|------|-------|
| A, B, C | grille au repos, un exemplaire ouvert, un art différent pour cet exemplaire |
| D1–D3 | « Appliquer aux 11 exemplaires » : avant (survol, « Aux 11 »), pendant, après (« Annuler ») |
| E1, E2 | « Déjà appliqués » : deuxième exemplaire ouvert, trois arts (4 + 3 + 4) |
| F1–F3, F5, F6 | filtres : repos, liste des extensions, liste des artistes, trois filtres combinés, aucun résultat (pas de F4) |
| G1 | chargement des impressions (pas de G2 : la liste longue n'est pas dessinée) |
| R2–R4 | catégories repliées |
| H1–H6 | cas limites : un exemplaire, double face, design perso, langues différentes, impressions indisponibles, jeton en trois exemplaires |
| IB, IF | Pokémon : un exemplaire ouvert, filtre « Extension » |
| JA–JF2 | mobile 390 × 844 : grille, exemplaire ouvert, déjà appliqués, repli, filtre, aucun résultat, après « Appliquer aux 11 » |
| K | composants, sombre et clair |

## L'ouvrir

Servir le dossier `refs/` (pas seulement `refs/choix-des-arts/`) : la page
charge ses images depuis `../maquette/agrandir-img/`.

```bash
python3 -m http.server 8784 --directory refs
```

puis `http://localhost:8784/choix-des-arts/proxyforge-refonte-arts.html`.
Les polices viennent d'un CDN et les vignettes de Plains de
`api.scryfall.com`, **dans la maquette seulement** ; sans réseau, une teinte
et le code les remplacent.

## Écarts avec l'export

- **Images** : les 24 images de `agrandir-img/` de l'export sont identiques
  octet pour octet à celles de `refs/maquette/agrandir-img/` (vérifié le
  2026-12-14). Elles ne sont pas dupliquées : les 1 007 chemins
  `agrandir-img/…` et `./agrandir-img/…` de la page ont été réécrits en
  `../maquette/agrandir-img/…`. Aucun autre changement dans le HTML.
- Le `.md` est repris tel quel.

## Ce qui fait foi

- Le source HTML (dimensions, copy) et le `.md` ; le **prototype** pour le
  comportement.
- Le thème reste celui de `refs/maquette/forge-1-charte.dc.html` : la page
  n'ajoute ni couleur ni taille.
- Non branchés dans le prototype (leur comportement actuel reste, habillé par
  la page) : Exporter, Retour, Forger, la langue, « Importer une image », le
  verso des doubles faces, la vue grande carte.
- Limites écrites par Claude Design (fin du `.md`) : douze Plains tiennent
  lieu de liste complète, longue liste d'extensions fictive au-delà de DSK,
  BLB et OTJ, données Pokémon fictives ; à 800 × 600 le panneau cache presque
  tout l'éventail ; sur téléphone, une carte seule avant un éventail laisse
  une case vide. Elles se tranchent dans la spec.
