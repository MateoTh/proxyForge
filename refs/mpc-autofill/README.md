# refs/mpc-autofill — MPC Autofill dans le choix des arts

Export Claude Design reçu le 2026-12-22 (`~/Downloads/proxyforge-mpc-autofill.zip`,
empreinte SHA-256 commençant par `1f45c80c3bf0070c`).

C'est la **référence canonique** du chantier FT-138 pour la section « MPC
Autofill » du choix des arts. Elle complète `refs/choix-des-arts/`,
`refs/quantites-choix-des-arts/` et `refs/maquette/` sans les remplacer :
ailleurs que dans cette section, ces maquettes restent la référence. Là où elle
s'écarte de l'app (voir la spec, § Écarts avec la maquette), **la spec prime**.

| Fichier | Contenu |
|---------|---------|
| `proxyforge-mpc-autofill.html` | règles et écrans MP1 à MP16 |
| `proxyforge-mpc-autofill.md` | note d'interface (règles, textes, écrans, 12 suppositions) |
| `captures/` | une capture PNG par écran, en sombre, tirée de la page par Chrome sans tête, pour la comparaison avec l'app |

| Code | Écran |
|------|-------|
| MP1 | section repliée, à l'ouverture du panneau |
| MP2 | ouverte, recherche en cours |
| MP3 | les résultats |
| MP4 | deux filtres actifs, tri par définition |
| MP5 | fin des trente premières, « Afficher plus » |
| MP6 | image appliquée à l'exemplaire ouvert, « Aux 4 » au survol |
| MP7 | l'image dans « Déjà appliqués » |
| MP8, MP9 | aucune image pour la carte ; aucune avec ces filtres |
| MP10, MP11 | catalogue en panne ; une image en panne |
| MP12 | un jeton (Treasure) |
| MP13 à MP15 | téléphone : repliée, ouverte, catalogue en panne |
| MP16 | panneau fermé, légende de l'éventail |

## Écart avec l'export

Une seule retouche : les 19 images de `agrandir-img/` sont **identiques octet
pour octet** à celles de `refs/maquette/agrandir-img/` (vérifié le 2026-12-22) ;
la page les charge donc depuis `../maquette/agrandir-img/`. Le `.md` est copié
tel quel.

## L'ouvrir

Servir le dossier `refs/` (pas seulement `refs/mpc-autofill/`) :

```bash
python3 -m http.server 8797 --bind 127.0.0.1 --directory refs
```

puis ouvrir `http://localhost:8797/mpc-autofill/proxyforge-mpc-autofill.html`.
Les polices et quelques vignettes viennent du réseau, dans la maquette seulement.
Les images de la communauté y sont figurées par des cartes neutres et les noms
de créateurs sont inventés.
