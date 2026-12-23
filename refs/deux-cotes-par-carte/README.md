# refs/deux-cotes-par-carte — cartes à deux côtés, carte par carte

Export Claude Design reçu le 2026-12-22 à 15 h 06
(`~/Downloads/proxyforge-deux-cotes.zip` : `proxyforge-deux-cotes.html`,
`proxyforge-deux-cotes.md`, `agrandir-img/`), **deuxième version**, écrans
**DC1 à DC14** (la première s'arrêtait à DC11). Importé le 2026-12-22 pour
FT-139.

C'est la **référence canonique** de FT-139. Elle complète
`refs/quantites-choix-des-arts/` (compteur « Exemplaires », variante B),
`refs/choix-des-arts/` (panneau, éventail) et `refs/maquette/` (charte
Forge) sans les remplacer.

| Code | Écran |
|------|-------|
| DC1, DC1c | 1 280 px : le menu à sa valeur par défaut (sombre et clair) |
| DC2 | Le menu ouvert, quatre valeurs |
| DC3 | Exception choisie : « Avant » |
| DC4 | Carte à un seul côté : pas de menu |
| DC5, DC6 | Grille : « Avant seul », « Arrière seul » |
| DC7, DC8 | Réglage du deck sur « Avant », exception « Les deux » : menu, grille |
| DC9, DC10, DC11 | Téléphone : la feuille, le menu ouvert, la grille |
| DC12, DC13 | 960 px : le menu seul avec son pictogramme, le menu ouvert |
| DC14 | La ligne des filtres à 1 280, 960, 880 et 740 px |

## L'ouvrir

Servir le dossier `refs/` (la page charge ses images depuis
`../maquette/agrandir-img/`) :

```bash
python3 -I -m http.server 8790 --directory refs
```

puis `http://localhost:8790/deux-cotes-par-carte/proxyforge-deux-cotes.html`.
Les polices viennent de `fonts.googleapis.com` et des vignettes de
`api.scryfall.com`, **dans la maquette seulement**.

## Écarts avec l'export

- **Images** : les 18 images de `agrandir-img/` sont identiques octet pour
  octet à celles de `refs/maquette/agrandir-img/` (vérifié avec `cmp`). Elles
  ne sont pas dupliquées : les 333 chemins `./agrandir-img/…` ont été
  réécrits en `../maquette/agrandir-img/…`. Aucun autre changement.
- Le `.md` est repris tel quel.

Les écarts entre la maquette et l'app sont dans la spec FT-139.
